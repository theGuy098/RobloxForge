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
        faces=(1, -1), z0=0.0, pas=1.5, densite=1.0, ferme=False, rng=None, reste=0.3, coupes=(), coupes_z=()):
    """Mur de pierres posées une à une sur un cœur de mortier. garde(s, z) -> faux là où le mur manque (ruine, baie)."""
    rng = rng or M.rng
    L = f.L
    garde = garde or (lambda s, z: True)
    ns, nz = max(2, round(L / pas)), max(2, round((H - z0) / pas))
    S, Z = np.linspace(0, L, ns + 1), np.linspace(z0, H, nz + 1)
    for t, cs_ in ((S, coupes), (Z, coupes_z)):      # le bord des baies tombe pile sur la grille
        for c in cs_:
            t[1 + np.abs(t[1:-1] - c).argmin()] = c
    P = np.array([[f(a, -0.12, b) for a in S] for b in Z])
    masque = np.array([[not garde((a + a1) / 2, (b + b1) / 2) for a, a1 in zip(S, S[1:])] for b, b1 in zip(Z, Z[1:])])
    if not masque.all():
        m = coque(P, ep - 0.24, masque)
        M.met(coeur, m.alleger(max(160, m.triangles() * reste)))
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
                zm = z + h * 0.5                 # la pierre s'arrête au bord d'une baie, elle ne la bouche pas
                while b - a > 0.7 and not garde(b - 0.1, zm):
                    b -= 0.3
                while b - a > 0.7 and not garde(a + 0.1, zm):
                    a += 0.3
                e, j, bi = rng.uniform(*saillie), 0.07, 0.22
                q = [(a + j, z + j), (b - j, z + j), (b - j, z + h - j), (a + j, z + h - j)]
                q = [(x + rng.uniform(-.06, .06), y + rng.uniform(-.06, .06)) for x, y in q]
                cs, cz = (a + b) / 2, z + h / 2
                fond = [f(x, d0 - 0.3 * face, y) for x, y in q]
                ht = [f(x + (bi if x < cs else -bi), d0 + e * face, y + (bi if y < cz else -bi)) for x, y in q]
                F = [(4, 5, 6, 7)] + [(i, (i + 1) % 4, (i + 1) % 4 + 4, i + 4) for i in range(4)]
                if face < 0:                  # vue du dedans : pierre fermée, pour que son sens soit sûr
                    F = [x[::-1] for x in F] + [(0, 1, 2, 3)]
                M.met(rng.choice(pierres(cs, cz) if callable(pierres) else pierres), Maille([tuple(v) for v in fond + ht], F))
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


def dallage(M, piece, inside, x0, y0, x1, y1, z, rng, t=(2.0, 4.0), ep=0.5, jeu=0.18, ferme=False):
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
                m = pave(rng, l - 0.12, h - 0.12, ep, 0.1, 0.02) if ferme else boite((l - 0.12, h - 0.12, ep), 0.1)
                if not ferme:                 # dessous jamais vu : retiré ; ferme=True pour un étage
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


def petite_feuille(e):
    """Feuille de lierre en losange plié, deux faces (4 triangles)."""
    V = [(0, 0, 0), (e * 0.4, e * 0.46, e * 0.12), (e, 0, -e * 0.08), (e * 0.4, -e * 0.46, e * 0.12)]
    return deux_faces(V, [(0, 2, 1), (0, 3, 2)])


def grimpe(M, piece, bvh, pieds, haut, rng, n=6, t=(0.32, 0.5), tige=None, dense=7, large=1.0):
    """Lierre qui pousse : des tiges partent du pied, suivent la surface et portent leurs feuilles serrées (plus petites en haut).
    Feuilles de 0,2 à 0,5 stud : règle du créateur."""
    a, b = Vector(pieds[0]), Vector(pieds[1])
    for k in range(n):
        p = a.lerp(b, (k + rng.random()) / n)
        h1 = haut * rng.uniform(0.35, 1.0) * (0.55 + 0.45 * math.sin(math.pi * (k + 0.5) / n))
        dx, pts, z = rng.uniform(-.3, .3), [], 0.0
        dehors = None                    # direction du dehors, lissée : les joints entre les pierres n'attirent pas la tige
        while z < h1:
            if dehors is None:
                h, no, _, d = bvh.find_nearest(p)
                if h is None or d > 4:
                    break
                dehors = (p - h) if (p - h).length > 0.05 else no
                dehors = Vector((dehors.x, dehors.y, 0)).normalized()
            h, no, _, d = bvh.ray_cast(p + dehors * 2.0, -dehors, 4.5)
            if h is None:
                break
            if no.dot(dehors) > 0.6:
                dehors = (dehors * 0.6 + Vector((no.x, no.y, 0)) * 0.4).normalized()
            no = dehors
            q = h + no * 0.1
            pts.append(tuple(q))
            u = z / h1
            r = no.to_track_quat("Z", "Y").to_matrix().to_4x4()
            for _k in range(max(1, round(dense * (1.15 - u) + rng.uniform(-.4, .4)))):
                e = rng.uniform(*t) * (1.0 - 0.35 * u)
                et = large * (1.1 - 0.8 * u)
                m = Matrix.Translation(q + no * rng.uniform(0.02, 0.16) + r.to_3x3() @ Vector((rng.uniform(-et, et), rng.uniform(-.45, .45), 0))) @ r
                M.met(piece, petite_feuille(e).va(m @ Euler((rng.uniform(-.2, .2), rng.uniform(0, .4), -math.pi / 2 + rng.uniform(-.9, .9))).to_matrix().to_4x4()))
            lat = no.cross(Vector((0, 0, 1)))
            dx = 0.75 * dx + rng.uniform(-.35, .35)
            if lat.length > 0.3:
                p = h + lat.normalized() * dx + Vector((0, 0, 0.85))
            else:
                p = h - Vector((no.x, no.y, 0)) * 0 + Vector((0, 0, 0.85))
            z += 0.85
        if tige and len(pts) > 2:
            M.met(tige, tube(pts[::2] + [pts[-1]], 0.09, 3, False))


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
        m = pave(rng, q * rng.uniform(1.1, 1.9), q, q * rng.uniform(0.6, 0.9), 0.22, 0.14) if taille and rng.random() < 0.7 else roche(rng, q * 0.7, 0.75, 1, 0.3)
        m.place((0, 0, 0), rng.uniform(0, 6), rng.uniform(-.7, .7), rng.uniform(-.5, .5))
        m.V[:, 2] += zz - m.V[:, 2].min() - q * 0.18
        m.V[:, :2] += (c[0] + math.cos(a) * d, c[1] + math.sin(a) * d)
        M.met(rng.choice(pieces), m.couper(z))


def eboulis_solide(M, pieces, c, r, n, rng, t=(0.8, 2.6), z=0.0, mini=1.5):
    """Éboulis dont les grosses pierres arrêtent le joueur."""
    avant = {p: len(l) for p, l in M.g.items()}
    eboulis(M, pieces, c, r, n, rng, t, True, z)
    for p in set(pieces):
        for m in M.g.get(p, [])[avant.get(p, 0):]:
            if len(m.V) and np.sort(np.ptp(m.V, axis=0))[1] > mini:
                q, tt = autour(m)
                M.colm(q, [v * 0.88 for v in tt])


def col_mur(M, f, ep, s0, s1, z0, haut, n, retrait=0.0, dehors=0.0):
    """Boîtes d'un mur entre s0 et s1, en n pans ; haut = nombre ou fonction de s (crête d'une ruine)."""
    for i in range(n):
        a, b = s0 + (s1 - s0) * i / n, s0 + (s1 - s0) * (i + 1) / n
        h = float(np.mean([haut(a + (b - a) * k / 4) for k in range(5)])) - retrait if callable(haut) else haut
        if h - z0 < 0.6:
            continue
        p, q = f(a, dehors, 0), f(b, dehors, 0)
        p2, q2 = f(a, -ep, 0), f(b, -ep, 0)
        d = q - p
        larg = max(d.length, (q2 - p2).length)
        c = (p + q + p2 + q2) / 4
        M.col((c.x, c.y, (z0 + h) / 2), (larg, ((p + q) / 2 - (p2 + q2) / 2).length, h - z0), math.atan2(d.y, d.x))


def col_ruine(M, f, ep, haut, z0=0.0, baies=(), pas=4.5, retrait=0.3):
    """Collisions d'un mur droit ruiné ; haut(s) = crête ; baies = [(centre, demi-largeur, bas, haut)] laissées vides."""
    bords = sorted({0.0, f.L} | {min(max(c + k * w, 0), f.L) for c, w, _, _ in baies for k in (-1, 1)})
    for a, b in zip(bords, bords[1:]):
        if b - a < 0.2:
            continue
        n = max(1, round((b - a) / pas))
        baie = [q for q in baies if q[0] - q[1] < (a + b) / 2 < q[0] + q[1]]
        if not baie:
            col_mur(M, f, ep, a, b, z0, haut, n, retrait, 0.2)
            continue
        _, _, bas, sommet = baie[0]
        if bas > z0 + 0.4:
            col_mur(M, f, ep, a, b, z0, lambda s, bas=bas: min(bas, haut(s)), 1, 0.0, 0.2)
        col_mur(M, f, ep, a, b, sommet, haut, 1, retrait, 0.2)


def etoffe(M, piece, f, l, h, rng, ep=0.1, n=9, nv=14, usure=0.6):
    """Bannière pendue : f(u, v) -> point (u, v de 0 à 1, v vers le bas), bord bas déchiré, deux faces et une épaisseur."""
    P = np.array([[tuple(f(i / (n - 1), j / (nv - 1))) for i in range(n)] for j in range(nv)])
    k = rng.randrange(99)
    ma = np.array([[(j + 0.5) / (nv - 1) > 1 - usure * (0.25 + 0.35 * float(bruit([[i * 1.0, k, 0]], 1.6)[0])) for i in range(n - 1)] for j in range(nv - 1)])
    M.met(piece, coque(P, ep, np.logical_or.accumulate(ma, axis=0)))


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
    k = np.logical_and.accumulate(u[:-1, :-1] + usure * 0.35 * b < 1 - 0.25 * usure, axis=1).ravel()   # jamais de lambeau détaché
    m.F = [f for f, o in zip(m.F, k) if o]
    m = compacter(m)
    # une seule nappe : `etancher` lui donne son envers à l'export
    M.met(piece, m.place(p, rz))


def plafonner(M, max_=9700):
    for p, l in M.g.items():
        n = sum(m.triangles() for m in l)
        if n > max_:
            print(f"  {M.nom}/{p} : {n} triangles, allégé à {max_}")
            t = Maille(np.zeros((0, 3)), []).plus(*l)
            M.g[p] = [t.alleger(max_)]
