"""Éléments de construction du domaine val_daube_nature : maçonnerie pierre à pierre, charpente, toits, objets de halte."""
from val_daube_nature_socle import *  # noqa: F401,F403


def droit(a, b):
    """Repère de mur droit : f(s, d, z), s le long de a -> b, d vers l'extérieur (droite de a -> b)."""
    a, b = Vector((*a, 0)), Vector((*b, 0))
    t = (b - a).normalized()
    n = t.cross(Vector((0, 0, 1)))
    f = lambda s, d, z: a + t * s + n * d + Vector((0, 0, z))  # noqa: E731
    f.L = (b - a).length
    return f


def rond(c, r, a0=0.0, a1=TAU, fruit=None):
    """Mur courbe de rayon r (d vers l'extérieur) ; fruit(z) = surépaisseur du pied."""
    def f(s, d, z):
        a = a0 + s / r
        q = r + d + (fruit(z) if fruit else 0)
        return Vector((c[0] + q * math.cos(a), c[1] + q * math.sin(a), z))
    f.L = r * abs(a1 - a0)
    return f


def mur(M, f, H, ep, garde=None, coeur="RockB", pierres=("Stone", "Stone", "RockB"), rang=(1.7, 2.3), long_=(2.2, 4.6), saillie=(0.05, 0.4),
        faces=(1, -1), z0=0.0, pas=1.5, densite=1.0, ferme=False, rng=None):
    """Mur de pierres posées une à une sur un cœur de mortier. garde(s, z) -> faux là où le mur manque (ruine, baie)."""
    rng = rng or M.rng
    L = f.L
    garde = garde or (lambda s, z: True)
    ns, nz = max(2, round(L / pas)), max(2, round((H - z0) / pas))
    P = np.array([[f(L * i / ns, -0.12, z0 + (H - z0) * j / nz) for i in range(ns + 1)] for j in range(nz + 1)])
    masque = np.array([[not garde(L * (i + 0.5) / ns, z0 + (H - z0) * (j + 0.5) / nz) for i in range(ns)] for j in range(nz)])
    if not masque.all():
        M.met(coeur, coque(P, ep - 0.24, masque))
    for face in faces:
        z = z0
        d0 = 0 if face > 0 else -ep
        while z < H - 0.3:
            h = min(rng.uniform(*rang), H - z)
            s = 0.0 if ferme else -rng.uniform(0, 0.6)
            while s < L - 0.2:
                l = rng.uniform(*long_)
                a, b = max(s, 0), min(s + l, L)
                s += l
                if b - a < 0.5 or rng.random() > densite or not garde((a + b) / 2, z + h * 0.5) or not garde((a + b) / 2, z + h * 0.85):
                    continue
                e, j, bi = rng.uniform(*saillie), 0.07, 0.22
                q = [(a + j, z + j), (b - j, z + j), (b - j, z + h - j), (a + j, z + h - j)]
                q = [(x + rng.uniform(-.06, .06), y + rng.uniform(-.06, .06)) for x, y in q]
                cs, cz = (a + b) / 2, z + h / 2
                fond = [f(x, d0 - 0.3 * face, y) for x, y in q]
                bas = [f(x, d0 + max(0.0, e - bi * 0.6) * face, y) for x, y in q]
                ht = [f(x + (bi if x < cs else -bi), d0 + e * face, y + (bi if y < cz else -bi)) for x, y in q]
                F = [(8, 9, 10, 11)] + [(i, (i + 1) % 4, (i + 1) % 4 + 4, i + 4) for i in range(4)] + [(i + 4, (i + 1) % 4 + 4, (i + 1) % 4 + 8, i + 8) for i in range(4)]
                if face < 0:
                    F = [x[::-1] for x in F]
                M.met(rng.choice(pierres), Maille([tuple(v) for v in fond + bas + ht], F))
            z += h


def crete(rng, L, haut, amp, sd, ech=6.0):
    """Ligne de ruine : hauteur du mur selon s ; haut = [(s, z)]."""
    X, Z = zip(*haut)

    def h(s):
        return np.interp(s, X, Z) + amp * float(bruit([[s, sd * 3.1, 0]], ech, sd, 3)[0])
    return h


def claveaux(M, piece, f, sc, zc, r, e, ep, n=9, a0=0.0, a1=math.pi, saillie=0.35, rng=None, epais=None):
    """Arc de pierres taillées autour d'une baie, dans le plan du mur f. e = épaisseur de l'arc."""
    rng = rng or M.rng
    for i in range(n):
        u, v = a0 + (a1 - a0) * i / n + 0.012, a0 + (a1 - a0) * (i + 1) / n - 0.012
        s = saillie + rng.uniform(-0.08, 0.14) + (0.25 if i == n // 2 else 0)
        rr = r + e * rng.uniform(0.94, 1.08) * (1.12 if i == n // 2 else 1)
        p = [(r, u), (rr, u), (rr, v), (r, v)]
        V = [f(sc + q * math.cos(a), d, zc + q * math.sin(a)) for d in (s, -(epais or ep) - s) for q, a in p]
        F = [(0, 1, 2, 3), (7, 6, 5, 4)] + [(i_, i_ + 4, (i_ + 1) % 4 + 4, (i_ + 1) % 4) for i_ in range(4)]
        m = Maille([tuple(x) for x in V], F)
        m = orienter(m)
        M.met(piece, m)


def orienter(m):
    """Retourne une petite maille convexe dont les faces regarderaient l'intérieur."""
    c = m.V.mean(0)
    F = []
    for f in m.F:
        a, b, d = m.V[f[0]], m.V[f[1]], m.V[f[2]]
        F.append(f if np.dot(np.cross(b - a, d - a), m.V[list(f)].mean(0) - c) >= 0 else f[::-1])
    m.F = F
    return m


def bloc(rng, l, w, h, biseau=0.25, jeu=0.12):
    m = boite((l, w, h), biseau)
    m.V += np.array([[rng.uniform(-jeu, jeu) for _ in range(3)] for _ in m.V])
    return m


def dallage(M, piece, inside, x0, y0, x1, y1, z, rng, t=(2.0, 4.0), ep=0.5, jeu=0.18):
    """Dalles irrégulières posées en rangs ; inside(x, y) filtre ; z = nombre ou fonction."""
    y = y0
    while y < y1:
        h = min(rng.uniform(*t), y1 - y)
        x = x0 - rng.uniform(0, 1.5)
        while x < x1:
            l = rng.uniform(*t) * 1.2
            cx, cy = x + l / 2, y + h / 2
            if inside(cx, cy):
                zz = z(cx, cy) if callable(z) else z
                m = boite((l - 0.12, h - 0.12, ep), 0.1)
                m.F = [f for f in m.F if m.V[list(f)][:, 2].max() > -ep / 2 + 0.11]
                M.met(piece if isinstance(piece, str) else rng.choice(piece), m.place((cx, cy, zz - ep / 2 + rng.uniform(-jeu, jeu) * 0.5), rng.uniform(-.015, .015), rng.uniform(-.02, .02), rng.uniform(-.02, .02)))
            x += l
        y += h


def plancher(M, piece, a, b, larg, z, rng, l=1.15, ep=0.35, manque=0.0, inside=None, brule=None):
    """Planches jointives, posées en travers de a -> b."""
    a, b = Vector((*a, 0)), Vector((*b, 0))
    d = (b - a)
    n = int(d.length / l)
    r = math.atan2(d.y, d.x)
    for i in range(n):
        p = a + d * ((i + 0.5) / n)
        if rng.random() < manque or (inside and not inside(p.x, p.y)):
            continue
        w = larg * rng.uniform(0.96, 1.03)
        M.met(piece, planche(rng, w, d.length / n - 0.07, ep).place((p.x, p.y, z + rng.uniform(-.05, .05)), r + math.pi / 2 + rng.uniform(-.012, .012)))


def bardeaux(M, pieces, a, b, c, rng, rang=1.5, larg=(0.9, 1.7), ep=0.22, garde=None, saillie=0.35, courbe=0.0):
    """Pan de toit en bardeaux : a, b = égout (gauche, droite vu de dehors), c = point du faîtage au-dessus de a. garde(u, v)."""
    a, b, c = Vector(a), Vector(b), Vector(c)
    U, W = b - a, c - a
    L, H = U.length, W.length
    n = U.cross(W).normalized()
    nr = max(1, int(H / rang))
    for j in range(nr + 1):
        v0 = j / (nr + 0.15)
        x = -rng.uniform(0, 1)
        while x < L:
            l = rng.uniform(*larg)
            x0, x1 = max(x, 0), min(x + l, L)
            x += l
            if x1 - x0 < 0.25 or (garde and not garde((x0 + x1) / 2 / L, v0)):
                continue
            k = rang * 1.35 * rng.uniform(0.9, 1.12)
            v1 = min(1.0, v0 + k / H)
            bas = v0 - saillie * rng.uniform(0.2, 1.0) / H

            def q(xx, v, e):
                return a + U * (xx / L) + W * v + n * (e - courbe * math.sin(math.pi * min(max(v, 0), 1)))
            g = 0.05
            V = [q(x0 + g, bas, 0.02), q(x1 - g, bas, 0.02), q(x1 - g, bas, ep * 1.5), q(x0 + g, bas, ep * 1.5), q(x1 - g, v1, 0.06), q(x0 + g, v1, 0.06)]
            M.met(rng.choice(pieces), Maille([tuple(p) for p in V], [(0, 1, 2, 3), (3, 2, 4, 5), (0, 3, 5), (1, 4, 2)]))


def lierre(M, piece, bvh, depart, haut, rng, n=26, larg=5.0, t=(0.7, 1.4)):
    """Lierre : feuilles plaquées sur une surface, denses au pied, qui s'effilent vers le haut."""
    for _ in range(n):
        v = rng.random() ** 1.5
        p = Vector(depart) + Vector((rng.gauss(0, 1) * larg * 0.5 * (1 - 0.7 * v), rng.gauss(0, 1) * larg * 0.5 * (1 - 0.7 * v), v * haut))
        h, no, _, d = bvh.find_nearest(p)
        if h is None or d > larg:
            continue
        r = no.to_track_quat("Z", "Y").to_matrix().to_4x4()
        for _k in range(3):
            q = rng.uniform(*t)
            M.met(piece, feuille(q, q * 0.75, 0.15, 0.1).va(Matrix.Translation(h + no * rng.uniform(0.1, 0.35) + Vector((rng.uniform(-.6, .6), rng.uniform(-.6, .6), rng.uniform(-.7, .7)))) @ r
                                                             @ Euler((rng.uniform(-.3, .3), rng.uniform(-.1, .5), -math.pi / 2 + rng.uniform(-1, 1))).to_matrix().to_4x4()))


def touffe(M, piece, p, rng, n=6, h=(1.2, 2.6), w=0.22, r=0.5):
    for _ in range(n):
        M.met(piece, brin(rng.uniform(*h), w * rng.uniform(0.7, 1.3), rng.uniform(0.15, 0.7), 2).place((p[0] + rng.gauss(0, r), p[1] + rng.gauss(0, r), p[2]), rng.uniform(0, TAU)))


def fleur(M, tige, petale, p, rng, h=1.6, r=0.32, n=5, coeur=None):
    x, y, z = p
    dx, dy = rng.uniform(-.3, .3), rng.uniform(-.3, .3)
    M.met(tige, brin(h, 0.1, 0.12, 2).place(p, math.atan2(dy, dx)))
    c = Vector((x, y, z + h * 0.97))
    for i in range(n):
        M.met(petale, feuille(r, r * 0.8, 0.1, -0.2).place(c, TAU * i / n, 0, -0.25))
    if coeur:
        M.met(coeur, tour([(r * 0.3, 0), (r * 0.22, r * 0.25), (0.01, r * 0.3)], 5).place(c))


def eboulis(M, pieces, c, r, n, rng, t=(0.8, 2.6), taille=True, z=0.0):
    """Tas de pierres de taille et de moellons tombés."""
    for _ in range(n):
        a, d = rng.uniform(0, TAU), abs(rng.gauss(0, 0.5)) * r
        q = rng.uniform(*t) * (1.1 - 0.4 * min(1, d / r))
        zz = z + max(0, (1 - d / (r * 0.8))) * r * 0.22
        m = bloc(rng, q * rng.uniform(1.1, 1.9), q, q * rng.uniform(0.6, 0.9), 0.2) if taille and rng.random() < 0.7 else roche(rng, q * 0.7, 0.75, 1, 0.3)
        m.place((0, 0, 0), rng.uniform(0, 6), rng.uniform(-.7, .7), rng.uniform(-.5, .5))
        m.V[:, 2] += zz - m.V[:, 2].min() - q * 0.18
        m.V[:, :2] += (c[0] + math.cos(a) * d, c[1] + math.sin(a) * d)
        M.met(rng.choice(pieces), m.couper(z))


def lanterne(M, c, s=1.0, bois="Trim", lueur="Glow", chaine=0.0, papier=False):
    """Lanterne de fer à quatre montants cintrés, toit à pans, anneau. c = centre de la flamme."""
    m = Maille(np.zeros((0, 3)), [])
    m.plus(tour([(0.62, -1.05), (0.75, -0.95), (0.7, -0.82), (0.5, -0.78)], 6), tour([(0.86, 0.72), (0.8, 0.84), (0.42, 1.12), (0.2, 1.22), (0.16, 1.4), (0.01, 1.42)], 6))
    for i in range(6):
        a = TAU * i / 6
        m.plus(tube([(0.6 * math.cos(a), 0.6 * math.sin(a), -0.85), (0.72 * math.cos(a), 0.72 * math.sin(a), 0), (0.68 * math.cos(a), 0.68 * math.sin(a), 0.78)], 0.055, 4, False))
    m.plus(tube([(0.22 * math.cos(a), 0, 1.6 + 0.22 * math.sin(a)) for a in np.linspace(0, TAU, 9)], 0.05, 4, False))
    if chaine:
        m.plus(tube([(0, 0, 1.8), (0, 0, 1.8 + chaine / s)], 0.06, 4, False))
    M.met(bois, m.place(c, 0.3, e=s))
    M.met(lueur, tour([(0.3, -0.75), (0.46, -0.4), (0.5, 0.1), (0.36, 0.55), (0.01, 0.7)], 8).place(c, e=s))


def cloche(M, piece, c, r, h, ep=0.09, n=28, bandes=True, battant="Trim"):
    """Cloche tournée ; c = point d'accroche (haut du cerveau)."""
    pr = [(1.0, 0), (1.02, 0.03), (0.93, 0.10), (0.80, 0.22), (0.70, 0.40), (0.63, 0.60), (0.585, 0.78), (0.55, 0.87), (0.44, 0.955), (0.2, 1.0), (0.01, 1.0)]
    ext = []
    for i, (a, z) in enumerate(pr):
        ext.append((a, z))
        if bandes and z in (0.10, 0.60, 0.78):
            ext += [(a + 0.03, z + 0.008), (a + 0.03, z + 0.03), (a - 0.012, z + 0.038)]
    inte = [(0.01, 0.92), (0.42, 0.88), (0.52, 0.78), (0.60, 0.5), (0.72, 0.24), (0.88, 0.06), (1 - ep * 0.5, 0)]
    prof = [(a * r, z * h - h) for a, z in inte] + [(a * r, z * h - h) for a, z in ext]
    M.met(piece, tour(prof, n).place(c))
    for i in range(3):       # anses
        a = TAU * i / 3
        M.met(piece, tube([(r * 0.28 * math.cos(a), r * 0.28 * math.sin(a), 0), (r * 0.3 * math.cos(a), r * 0.3 * math.sin(a), r * 0.2), (0, 0, r * 0.34)], r * 0.06, 6).place(c))
    M.met(battant, tube([(0, 0, -0.12 * h), (0, 0, -0.85 * h)], r * 0.045, 6).place(c))
    M.met(battant, tour([(0.01, -r * 0.2), (r * 0.12, -r * 0.14), (r * 0.15, 0), (r * 0.09, r * 0.13), (0.01, r * 0.15)], 10).place((c[0], c[1], c[2] - 0.93 * h)))


def corde(pts, r=0.09, n=5):
    return tube(pts, r, n)


def pend(a, b, creux, n=9):
    """Points d'une corde qui pend entre a et b."""
    a, b = Vector(a), Vector(b)
    return [tuple(a.lerp(b, i / n) - Vector((0, 0, creux * 4 * (i / n) * (1 - i / n)))) for i in range(n + 1)]


def tonneau(M, p, rng, h=3.2, r=1.25, bois="Wood", fer="Trim"):
    M.met(bois, tour([(r * 0.84, 0), (r * 0.97, h * 0.25), (r, h * 0.5), (r * 0.97, h * 0.75), (r * 0.84, h), (r * 0.76, h), (r * 0.76, h - 0.2), (0.01, h - 0.2)], 14).place(p, rng.uniform(0, 1)))
    for z in (0.12, 0.33, 0.68, 0.88):
        q = r * (1.0 - 0.62 * (z - 0.5) ** 2) * 1.015
        M.met(fer, tour([(q, z * h - 0.11), (q + 0.05, z * h - 0.09), (q + 0.05, z * h + 0.09), (q, z * h + 0.11)], 14).place(p))


def caisse(M, p, rng, t=(3, 2.4, 2.2), rz=0.0, bois="Wood", couvercle=True):
    l, w, h = t
    m = Maille(np.zeros((0, 3)), [])
    n = 3
    for i in range(n):
        z = h * (i + 0.5) / n
        for s in (-1, 1):
            m.plus(planche(rng, l, h / n - 0.06, 0.16).place((0, s * w / 2, z), rx=math.pi / 2), planche(rng, w, h / n - 0.06, 0.16).place((s * l / 2, 0, z), math.pi / 2, math.pi / 2))
        if couvercle:
            m.plus(planche(rng, l + 0.2, w / n - 0.05, 0.18).place((0, w * ((i + 0.5) / n - 0.5), h)))
    for x in (-1, 1):
        for y in (-1, 1):
            m.plus(boite((0.32, 0.32, h + 0.05)).place((x * (l / 2 - 0.05), y * (w / 2 - 0.05), h / 2)))
    M.met(bois, m.place(p, rz))


def banc(M, a, b, rng, h=1.7, bois="Wood", p=1.5):
    a, b = Vector((*a, 0)), Vector((*b, 0))
    d, r = b - a, math.atan2((b - a).y, (b - a).x)
    c = (a + b) / 2
    for s in (-1, 1):
        M.met(bois, planche(rng, d.length, p / 2 - 0.05, 0.28, 0.06).va(Matrix.Translation(c) @ Matrix.Rotation(r, 4, "Z") @ Matrix.Translation((0, s * p / 4, h))))
        M.met(bois, boite((0.4, p * 0.85, h - 0.1), 0.08).va(Matrix.Translation(c) @ Matrix.Rotation(r, 4, "Z") @ Matrix.Translation((s * d.length * 0.36, 0, h / 2 - 0.1))))


def feu_de_camp(M, p, rng, pierre="Stone", bois="Wood", lueur="Glow", r=2.2):
    for i in range(9):
        a = TAU * i / 9 + rng.uniform(-.1, .1)
        M.met(pierre, roche(rng, rng.uniform(0.55, 0.8), 0.8, 1).place((p[0] + r * math.cos(a), p[1] + r * math.sin(a), p[2] + 0.25), a))
    for i in range(5):
        a = TAU * i / 5 + 0.3
        M.met(bois, rondin(rng, (p[0] + 1.5 * math.cos(a), p[1] + 1.5 * math.sin(a), p[2] + 0.15), (p[0] - 0.2 * math.cos(a), p[1] - 0.2 * math.sin(a), p[2] + 1.4), 0.24, 0.16, 6, 3))
    for i in range(4):
        a = TAU * i / 4
        M.met(lueur, brin(rng.uniform(1.2, 2.0), 0.7, 0.15, 3).place((p[0] + 0.3 * math.cos(a), p[1] + 0.3 * math.sin(a), p[2] + 0.4), a + 2))


def drapeau(M, piece, p, l, h, rng, rz=0.0, usure=0.5, n=14):
    """Étoffe effilochée qui flotte vers +X (double face)."""
    nv = 8
    u, v = np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, nv))
    P = np.stack([u * l, 0.9 * np.sin(u * 7 + v * 1.4) * u, -v * h + 0.5 * np.sin(u * 5) * u - 0.6 * u * u], 2)
    b = bruit(np.stack([u.ravel() * 5, v.ravel() * 4, 0 * u.ravel()], 1), 0.7, rng.randrange(99)).reshape(u.shape)[:-1, :-1]
    m = grille_maille(P)
    k = (u[:-1, :-1] + usure * 0.35 * b < 1 - 0.25 * usure).ravel()
    m.F = [f for f, o in zip(m.F, k) if o]
    m = compacter(m)
    m.F += [f[::-1] for f in m.F]
    M.met(piece, m.place(p, rz))


def plafonner(M, max_=9700):
    for p, l in M.g.items():
        n = sum(m.triangles() for m in l)
        if n > max_:
            print(f"  {M.nom}/{p} : {n} triangles, allégé à {max_}")
            t = Maille(np.zeros((0, 3)), []).plus(*l)
            M.g[p] = [t.alleger(max_)]
