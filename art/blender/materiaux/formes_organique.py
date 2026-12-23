"""Formes organiques des matériaux (drops de monstres et de faune). Voir docs/materiaux/BRIEF.md.

Repère local de toutes les formes : x = droite de l'icône, z = haut, -y = vers la caméra. L'objet est ensuite
tourné d'un bloc pour faire face à la caméra de trois quarts.
Parties : A = matière principale, B = secondaire, C = accent (lumineux si `lueur`), D = détails sombres.
"""
import math

from mathutils import Matrix, Vector

from base import forme

FACE = 0.55  # angle qui ramène le plan x/z face à la caméra
TAU = math.tau
V = Vector


def organique(nom):
    def deco(f):
        def construire(o, p):
            f(o, p)
            m = Matrix.Rotation(FACE, 3, "Z")
            for bm, *_ in o.parties.values():
                for v in bm.verts:
                    v.co = m @ v.co
        forme(nom)(construire)
        return f
    return deco


# ------------------------------------------------------------------ outils
def teinte(c, k):
    """k < 1 assombrit, k > 1 éclaircit vers le blanc."""
    if k <= 1:
        return tuple(int(v * k) for v in c)
    return tuple(int(v + (255 - v) * min(1, k - 1)) for v in c)


def A(o, p, fini="satin", lisse=True):
    return o.bm("A", p.c[0], p.fini or fini, lisse)


def B(o, p, fini="satin", lisse=True, k=1.0):
    return o.bm("B", teinte(p.c[1], k), fini, lisse)


def C(o, p, fini="satin", lisse=True, k=1.0):
    return o.bm("C", teinte(p.c[2], k), "lueur" if p.lueur else fini, lisse)


def D(o, p, fini="satin", lisse=True, k=0.3):
    return o.bm("D", teinte(p.c[1], k), fini, lisse)


def lerp(a, b, t):
    return a + (b - a) * t


def bez(*pts, n=12):
    """Courbe de Bézier de degré quelconque, n segments."""
    res = []
    for i in range(n + 1):
        t = i / n
        q = [V(x) for x in pts]
        while len(q) > 1:
            q = [a.lerp(b, t) for a, b in zip(q, q[1:])]
        res.append(q[0])
    return res


def sur(pts, t):
    """Point et tangente à l'abscisse t (0-1) d'une ligne brisée."""
    i = min(int(t * (len(pts) - 1)), len(pts) - 2)
    f = t * (len(pts) - 1) - i
    a, b = V(pts[i]), V(pts[i + 1])
    return a.lerp(b, f), (b - a).normalized()


def pointe(o, bm, base, direction, r, long, cotes=6):
    b, d = V(base), V(direction).normalized()
    return o.tube(bm, [b, b + d * long * 0.5, b + d * long], lambda t: r * (1 - t ** 1.4), cotes)


def tore(bm, centre, R, r, normale=(0, 0, 1), n=14, cotes=6, ry=1.0):
    """Anneau fermé ; ry < 1 l'aplatit en ellipse."""
    c, nz = V(centre), V(normale).normalized()
    u = nz.orthogonal().normalized()
    w = nz.cross(u)
    an = []
    for i in range(n):
        a = i / n * TAU
        dr = u * math.cos(a) + w * math.sin(a) * ry
        d = dr.normalized()
        an.append([bm.verts.new(c + dr * R + (d * math.cos(b) + nz * math.sin(b)) * r)
                   for b in (k / cotes * TAU for k in range(cotes))])
    for i in range(n):
        a, b = an[i], an[(i + 1) % n]
        for k in range(cotes):
            bm.faces.new((a[k], a[(k + 1) % cotes], b[(k + 1) % cotes], b[k]))
    return [v for x in an for v in x]


def oriente(verts, centre, axe):
    """Fait pointer l'axe Z de sommets construits à l'origine vers `axe`, puis les déplace en `centre`."""
    q = V((0, 0, 1)).rotation_difference(V(axe).normalized())
    c = V(centre)
    for v in verts:
        v.co = c + q @ v.co
    return verts


def goutte(o, bm, centre, r, axe=(0, 0, 1), cotes=8):
    vs = o.tour(bm, [(0, -r), (r * 0.75, -r * 0.65), (r, 0), (r * 0.65, r * 0.75), (r * 0.25, r * 1.5), (0, r * 2.1)],
                cotes)
    return oriente(vs, centre, axe)


def disque(o, bm, centre, r, h, axe=(0, -1, 0), cotes=12):
    """Lentille bombée (iris, tache, ventouse)."""
    vs = o.tour(bm, [(r, 0), (r * 0.82, h * 0.7), (r * 0.45, h), (0, h * 1.08)], cotes)
    return oriente(vs, centre, axe)


def voile(bm, f, nu, nv, ep=0.05, garde=None):
    """Surface f(u, v) épaissie le long de sa normale. ep nombre ou ep(u, v). garde(i, j) = case conservée."""
    pts = [[V(f(i / nu, j / nv)) for j in range(nv + 1)] for i in range(nu + 1)]
    av, ar = [], []
    for i in range(nu + 1):
        la, lb = [], []
        for j in range(nv + 1):
            du = pts[min(i + 1, nu)][j] - pts[max(i - 1, 0)][j]
            dv = pts[i][min(j + 1, nv)] - pts[i][max(j - 1, 0)]
            n = du.cross(dv)
            if n.length < 1e-6:
                n = V((0, -1, 0))
            n.normalize()
            e = (ep(i / nu, j / nv) if callable(ep) else ep) / 2
            la.append(bm.verts.new(pts[i][j] + n * e))
            lb.append(bm.verts.new(pts[i][j] - n * e))
        av.append(la)
        ar.append(lb)
    cases = {(i, j) for i in range(nu) for j in range(nv) if garde is None or garde(i, j)}
    for i, j in cases:
        q = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
        bm.faces.new([av[a][b] for a, b in q])
        bm.faces.new([ar[a][b] for a, b in reversed(q)])
        for k, vois in enumerate(((i, j - 1), (i + 1, j), (i, j + 1), (i - 1, j))):
            if vois not in cases:
                (a, b), (c, d) = q[k], q[(k + 1) % 4]
                bm.faces.new((av[c][d], av[a][b], ar[a][b], ar[c][d]))
    for g in (av, ar):
        for ligne in g:
            for v in ligne:
                if not v.link_faces:
                    bm.verts.remove(v)


def lame(o, bm, contour, ep, y=0.0, bombe=None):
    """Plaque dans le plan x/z, contour [(x, z)], épaisseur vers la caméra ; bombe(x, z) = relief."""
    vs = o.plaque(bm, contour, ep, bombe)
    for v in vs:
        v.co = V((v.co.x, y - v.co.z, v.co.y))
    return vs


def couronne_poils(o, p, bm, centre, axe, rayon, long, n, r=0.07):
    """Collerette de mèches (poils, racines, lambeaux propres)."""
    a = V(axe).normalized()
    u = a.orthogonal().normalized()
    w = a.cross(u)
    for i in range(n):
        ang = i / n * TAU + p.u(-0.2, 0.2)
        d = u * math.cos(ang) + w * math.sin(ang)
        pointe(o, bm, V(centre) + d * rayon * 0.75, d * p.u(0.25, 0.55) + a, r, long * p.u(0.7, 1.2), 5)


def stries(o, bm, pts, rayon, n, r=0.02, debut=0.12, fin=0.6, aplat=1.0):
    """Anneaux en relief le long d'un tube."""
    for i in range(n):
        t = lerp(debut, fin, i / max(1, n - 1))
        c, tg = sur(pts, t)
        tore(bm, c, rayon(t) * (1 + aplat) / 2, r, tg, 10, 4)


# ------------------------------------------------------------------ dents, griffes, cornes
def _dent(o, p, bm, base, coude, bout, r, aplat=0.8, n=12, cotes=8):
    pts = bez(base, coude, bout, n=n)
    rayon = lambda t: r * (1 - t ** 1.7)
    o.tube(bm, pts, rayon, cotes, aplat)
    return pts, rayon


@organique("croc")
def croc(o, p):
    a, gencive = A(o, p, "brillant"), B(o, p, "satin")
    acc = C(o, p, "satin")
    L, r = 2.0 * p.long, 0.36 * p.epais
    v = p.variante
    if v == 1:  # canine courbe avec sa racine de gencive
        pts, ray = _dent(o, p, a, (-0.35, 0, 0), (-0.3, 0, L * 0.7), (0.65, 0, L), r)
        o.boule(gencive, (-0.36, 0, 0), (r * 1.45, r * 1.25, r * 0.85), 0.14, 3, p.u(0, 9))
        for i in range(3):
            x = -0.36 + (i - 1) * r * 0.9
            pointe(o, gencive, (x, 0, -0.1), ((i - 1) * 0.35, 0, -1), r * 0.55, 0.45 + 0.1 * (i == 1))
        stries(o, acc, pts, ray, 1 + int(p.detail * 3), 0.028, 0.2, 0.42, 0.8)
    elif v == 2:  # deux crocs sur un fragment de mâchoire
        o.tube(gencive, bez((-0.85, 0, 0.1), (0, 0, -0.18), (0.85, 0, 0.1), n=8),
               lambda t: r * (0.65 + 0.35 * math.sin(t * math.pi)), 8, 0.9)
        for s, h in ((-0.48, 1.0), (0.45, 0.78)):
            pts, ray = _dent(o, p, a, (s, 0, 0.12), (s - 0.08, 0, L * h * 0.62), (s + 0.34, 0, L * h * 0.82), r * 0.8, 0.8, 10)
            tore(acc, (s, 0, 0.3), r * 0.8, 0.055, (0, 0, 1), 12, 5, 0.8)
        for i in range(2 + int(p.detail * 3)):
            pointe(o, a, (lerp(-0.15, 0.15, i / 4) , -0.05, 0.08), (p.u(-0.2, 0.2), 0, 1), r * 0.25, p.u(0.3, 0.42))
    elif v == 3:  # crochet de serpent, fin et très arqué, avec goutte de venin
        pts, ray = _dent(o, p, a, (-0.5, 0, L * 0.9), (0.95, 0, L * 1.0), (0.35, 0, 0.1), r * 0.92, 0.85, 14)
        o.boule(gencive, (-0.55, 0, L * 0.9), (r * 1.1, r * 0.9, r * 0.95), 0.18, 3, p.u(0, 9))
        pointe(o, gencive, (-0.6, 0, L * 0.9), (-1, 0, 0.45), r * 0.55, 0.5)
        goutte(o, acc, (0.35, -0.02, -0.22), 0.13 * p.epais)
        for i in range(int(p.detail * 3)):
            goutte(o, acc, (0.35 + p.u(-0.22, 0.22), 0, -0.55 - 0.2 * i), 0.055)
        stries(o, gencive, pts, ray, 2, 0.022, 0.1, 0.2, 0.85)
    else:  # dent de requin : triangle à bords finement dentelés, racine à deux lobes
        n = 9 + int(p.detail * 7)
        w, h = 0.8 * p.epais, 1.55 * p.long

        def bord(s, i):
            t = i / n
            return (s * (w * (1 - t ** 1.35) + (0.018 if i % 2 else -0.01)) + 0.45 * t * t, 0.3 + h * t)
        contour = [bord(1, i) for i in range(n)] + [(0.45, 0.3 + h)] + [bord(-1, i) for i in reversed(range(n))]
        lame(o, a, contour, 0.14, 0.07, lambda x, z: 0.12 * max(0, 1 - abs(x - 0.45 * ((z - 0.3) / h) ** 2) / w))
        racine = [(-w * 1.1, -0.35), (-w * 0.7, -0.45), (-w * 0.25, 0.0), (0, 0.08), (w * 0.25, 0.0), (w * 0.7, -0.45),
                  (w * 1.1, -0.35), (w * 1.08, 0.38), (0, 0.55), (-w * 1.08, 0.38)]
        lame(o, gencive, racine, 0.28, 0.14)
        o.tube(acc, bez((-w * 0.95, -0.17, 0.34), (0, -0.21, 0.7), (w * 0.95, -0.17, 0.34), n=12), 0.05, 8)
        for s in (-1, 1):
            pointe(o, a, (s * w * 0.95, -0.02, 0.45), (s * 0.55, 0, 1), 0.15, 0.45, 8)


@organique("griffe")
def griffe(o, p):
    corne, peau = A(o, p, "brillant"), B(o, p, "satin")
    acc = C(o, p, "satin")
    L, r, v = 1.8 * p.long, 0.3 * p.epais, p.variante
    if v == 1:  # grande griffe en crochet, collerette de poils
        pts, ray = _dent(o, p, corne, (-0.5, 0, 0.1), (0.1, 0, L), (0.85, 0, L * 0.45), r, 0.6, 14)
        o.boule(peau, (-0.53, 0, 0.0), (r * 1.3, r * 1.1, r * 1.2), 0.1, 3, p.u(0, 9))
        couronne_poils(o, p, peau, (-0.48, 0, 0.02), (0.3, 0, 0.9), r * 1.1, 0.42, 9 + int(p.detail * 7), 0.09)
        o.tube(acc, [q + V((0, -ray(i / 14) * 0.62, 0.0)) for i, q in enumerate(pts)][1:-3], 0.035, 5)
    elif v == 2:  # trois griffes sur un bout de patte
        o.boule(peau, (-0.45, 0, 0.15), (0.55, 0.42, 0.45), 0.08, 3, p.u(0, 9))
        for i, (dz, h) in enumerate(((0.52, 1.0), (0.12, 1.1), (-0.25, 0.85))):
            z = 0.15 + dz
            o.tube(peau, [(-0.5, 0, 0.15), (0.0, 0, z)], lambda t: r * (1.0 - 0.3 * t), 8)
            _dent(o, p, corne, (-0.02, 0, z), (0.6 * p.long * h, 0, z + 0.32), (0.85 * p.long * h, 0, z - 0.42),
                  r * 0.62, 0.65, 10)
            tore(acc, (0.01, 0, z), r * 0.66, 0.045, (1, 0, 0.1), 10, 5)
        couronne_poils(o, p, peau, (-0.8, 0, 0.05), (-1, 0, -0.3), 0.3, 0.5, 6 + int(p.detail * 6), 0.1)
    elif v == 3:  # faux : longue lame plate
        pts = bez((-0.6, 0, 0.0), (-0.75, 0, L * 1.05), (0.95, 0, L * 0.85), n=14)
        o.tube(corne, pts, lambda t: r * 1.35 * (1 - t ** 1.5), 8, 0.32)
        o.tube(peau, [(-0.54, 0, -0.45), (-0.6, 0, 0.12)], lambda t: r * (0.85 + 0.3 * t), 8)
        for i in range(int(p.detail * 4)):
            c, tg = sur(pts, 0.28 + 0.14 * i)
            pointe(o, peau, c + V((0, -r * 0.4, 0)), V((-tg.z, 0, tg.x)) - tg * 0.5, 0.06, 0.2, 4)
        for z in (-0.38, -0.2, -0.02)[:2 + int(p.detail > 0.4)]:
            tore(acc, (-0.57, 0, z), r * 1.1, 0.06, (0, 0, 1), 12, 5)
        o.tube(acc, [q + V((0.03, -r * 0.45 * (1 - i / 14), -0.05)) for i, q in enumerate(pts)][2:-2], 0.035, 5)
    else:  # griffe d'ours montée en pendentif sur lien
        pts, ray = _dent(o, p, corne, (0.05, 0, L * 0.72), (0.65, 0, L * 0.35), (-0.3, 0, -0.1), r * 1.05, 0.75, 13)
        for k in range(3):
            tore(acc, (0.03 - k * 0.0, 0, L * 0.72 - 0.02 - k * 0.11), r * 1.03, 0.065, (-0.35, 0, 1), 14, 5, 0.8)
        o.tube(peau, bez((0.05, 0, L * 0.74), (-1.15, 0, L * 1.45), (0.1, 0, L * 1.35), (1.2, 0, L * 1.3),
                         (0.12, 0, L * 0.74), n=22), 0.055, 6)
        for i in range(1 + int(p.detail * 2)):
            for s in (-1, 1):
                o.boule(acc, (0.05 + s * (0.42 + 0.14 * i), 0, L * (1.0 + 0.09 * i)), 0.11, 0, 2)


@organique("dard")
def dard(o, p):
    corps, pic = A(o, p, "satin"), B(o, p, "brillant")
    acc = C(o, p, "gelee")
    L, e, v = p.long, p.epais, p.variante
    if v == 1:  # telson de scorpion
        o.tube(corps, bez((-1.0, 0, -0.1), (-0.85, 0, 0.35), (-0.45, 0, 0.35), n=6), lambda t: 0.2 * e, 8)
        for i in range(3):
            c, tg = sur(bez((-1.0, 0, -0.1), (-0.85, 0, 0.35), (-0.45, 0, 0.35), n=6), i / 3 + 0.08)
            tore(pic, c, 0.2 * e, 0.045, tg, 10, 5)
        o.boule(corps, (-0.02, 0, 0.45), (0.58, 0.45 * e, 0.45 * e), 0.02, 3)
        pts = bez((0.4, 0, 0.55), (1.2 * L, 0, 0.95), (0.65 * L, 0, 1.6 * L), n=12)
        o.tube(pic, pts, lambda t: 0.2 * e * (1 - t ** 1.3), 8)
        goutte(o, acc, (0.65 * L - 0.05, 0, 1.6 * L + 0.05), 0.11, (0.6, 0, -1))
        for i in range(2 + int(p.detail * 3)):
            disque(o, acc, (-0.3 + 0.2 * i, -0.43 * e, 0.5 + 0.06 * math.sin(i * 2)), 0.085, 0.06)
    elif v == 2:  # aiguillon d'abeille géante avec son sac
        o.tube(acc, bez((-0.95, 0, -0.45), (-0.75, 0, 0.3), (0.05, 0, 0.82), n=12),
               lambda t: e * (0.55 * math.sin(math.pi * min(0.94, t * 0.82 + 0.1)) + 0.04), 12)
        d = V((0.85, 0, 0.53))
        base = V((-0.02, 0, 0.78))
        pointe(o, pic, base, d, 0.17 * e, 1.6 * L, 8)
        for i in range(2 + int(p.detail * 3)):
            q = base + d * (0.45 + 0.22 * i) * L
            for s in (-1, 1):
                pointe(o, pic, q, -d + V((-0.53, 0, 0.85)) * s, 0.07, 0.28)
        sac = bez((-0.95, 0, -0.45), (-0.75, 0, 0.3), (0.05, 0, 0.82), n=12)
        for t in (0.22, 0.46, 0.7):
            c, tg = sur(sac, t)
            tore(corps, c, e * (0.55 * math.sin(math.pi * (t * 0.82 + 0.1)) + 0.03), 0.085, tg, 16, 5)
    elif v == 3:  # harpon barbelé de raie
        n = 4 + int(p.detail * 4)
        axe = V((0.55, 0, 1)).normalized()
        nrm = V((1, 0, -0.55)).normalized()
        base = V((-0.55, 0, 0))
        o.tube(pic, [base, base + axe * 2.1 * L], lambda t: 0.17 * e * (1 - t ** 3), 8, 0.6)
        for i in range(n):
            q = base + axe * lerp(0.6, 1.75, i / n) * L
            for s in (-1, 1):
                pointe(o, pic, q + nrm * s * 0.08, nrm * s * 0.8 - axe, 0.085 * e, 0.38)
        o.tube(corps, [base - axe * 0.35, base + axe * 0.45], lambda t: 0.27 * e * (1 - 0.25 * t), 10)
        for i in range(3):
            tore(acc, base + axe * (-0.22 + 0.22 * i), 0.26 * e, 0.05, axe, 14, 5)
    else:  # faisceau de trois aiguilles liées
        for i, (dx, h) in enumerate(((-0.5, 0.85), (0.02, 1.0), (0.52, 0.9))):
            bas = V((-dx * 0.5, (i % 2) * 0.1, -0.1))
            haut = V((dx * 1.25, (i % 2) * 0.1, 2.0 * L * h))
            o.tube(pic, [bas, bas.lerp(haut, 0.55), haut], lambda t: 0.13 * e * (1 - t ** 2.2), 8)
            goutte(o, acc, haut + V((0, 0, 0.02)), 0.075)
            o.boule(corps, bas, 0.19 * e, 0.08, 2, i)
        for k in range(3 + int(p.detail * 2)):
            tore(corps, (0, 0.04, 0.42 * L + k * 0.09), 0.27 * e, 0.052, (0.04, 0, 1), 14, 5, 0.7)


def _annelee(o, p, bm, pts, rayon, n, cotes=10):
    """Corne à bourrelets : rayon modulé par des crêtes."""
    fin = []
    for i in range(len(pts) - 1):
        fin += [V(pts[i]), V(pts[i]).lerp(V(pts[i + 1]), 0.5)]
    fin.append(V(pts[-1]))
    o.tube(bm, fin, lambda t: rayon(t) * (1 + 0.09 * p.detail * (math.sin(t * n * TAU) ** 2) * (t < 0.7)), cotes)


@organique("corne")
def corne(o, p):
    a, b = A(o, p, "satin"), B(o, p, "mat")
    acc = C(o, p, "brillant")
    L, e, v = p.long, p.epais, p.variante
    r = 0.36 * e
    if v == 1:  # corne de taureau
        pts = bez((-0.8, 0, 0.1), (0.75, 0, 0.0), (0.6 * L, 0, 1.6 * L), n=14)
        _annelee(o, p, a, pts, lambda t: r * (1 - t ** 1.5), 9)
        c, tg = sur(pts, 0.03)
        o.tube(b, [c - tg * 0.22, c + tg * 0.12], r * 1.18, 12)
        for t in (0.2, 0.27):
            c, tg = sur(pts, t)
            tore(acc, c, r * (1 - t ** 1.5) * 1.03, 0.04, tg, 14, 5)
    elif v == 2:  # corne de bélier en spirale
        pts = []
        for i in range(25):
            t = i / 24
            ang = math.radians(-70) + t * TAU * (0.85 + 0.35 * L)
            R = lerp(0.95, 0.25, t)
            pts.append(V((-R * math.cos(ang), -0.5 * t, 1.0 - R * math.sin(ang) * -1)))
        _annelee(o, p, a, pts, lambda t: r * 1.08 * (1 - t ** 1.8), 12)
        c, tg = sur(pts, 0.0)
        o.boule(b, c, r * 1.2, 0.2, 3, p.u(0, 9))
        c, tg = sur(pts, 0.12)
        tore(acc, c, r * 1.06, 0.05, tg, 14, 5)
    elif v == 3:  # corne droite torsadée
        h = 2.3 * L
        axe = lambda t: V((-0.4 + 0.8 * t, 0, h * t))
        o.tube(a, [axe(i / 12) for i in range(13)], lambda t: 0.27 * e * (1 - t) + 0.012, 10)
        for k in range(2):
            helice = []
            for i in range(37):
                t = i / 36 * 0.92
                ang = t * TAU * (3 + 2 * p.detail) + k * math.pi
                rr = 0.27 * e * (1 - t) + 0.012
                helice.append(axe(t) + V((math.cos(ang) * rr, math.sin(ang) * rr, 0)))
            o.tube(acc, helice, lambda t: 0.055 * e * (1 - 0.8 * t), 5)
        o.tour(b, [(0.36 * e, -0.2), (0.4 * e, -0.08), (0.3 * e, 0.06), (0.24 * e, 0.1)], 12, (-0.4, 0, 0))
    else:  # deux petites cornes de démon sur un os frontal
        o.boule(b, (0, 0, 0.12), (0.82, 0.42, 0.34), 0.1, 3, p.u(0, 9))
        for s in (-1, 1):
            pts = bez((s * 0.4, 0, 0.15), (s * 1.15, 0, 0.55), (s * 0.55 * L, -0.1, 1.55 * L), n=12)
            _annelee(o, p, a, pts, lambda t: 0.27 * e * (1 - t ** 1.4), 7, 8)
            c, tg = sur(pts, 0.14)
            tore(acc, c, 0.27 * e, 0.045, tg, 12, 5)
        o.cristal(acc, (0, -0.34, 0.14), (0, -1, 0.5), 0.12, 0.26, 6)


def _bois_branche(o, p, bm, pts, r0, r1, cotes=7):
    o.tube(bm, pts, lambda t: lerp(r0, r1, t), cotes)


@organique("ramure")
def ramure(o, p):
    a, b = A(o, p, "satin"), B(o, p, "mat")
    acc = C(o, p, "satin")
    L, e, v = p.long, p.epais, p.variante

    def merrain(s, x0, n):
        pts = bez((x0, 0, 0), (x0 + s * 0.85, 0, 0.35), (x0 + s * 1.0, 0, 1.3 * L), (x0 + s * 0.55, 0, 1.9 * L), n=10)
        o.tube(a, pts, lambda t: lerp(0.15 * e, 0.035, t), 8)
        for i in range(n):
            t = 0.18 + 0.62 * i / max(1, n - 1)
            c, tg = sur(pts, t)
            bout = c + V((-s * 0.3 * (1 - t * 0.4), -0.06, 0.55 - 0.15 * t))
            _bois_branche(o, p, a, bez(c, c + V((-s * 0.32, 0, 0.08)), bout, n=5), lerp(0.11 * e, 0.06, t), 0.008)
        tore(acc, (x0 + s * 0.05, 0, 0.09), 0.16 * e, 0.065, (s * 0.7, 0, 0.7), 12, 5)

    n = 2 + int(p.detail * 2.4)
    if v == 1:  # un bois de cerf
        merrain(1, -0.45, n + 1)
        o.boule(b, (-0.46, 0, -0.04), 0.2 * e, 0.22, 3, p.u(0, 9))
    elif v == 2:  # palme d'élan
        def palme(u, w):
            ang = lerp(math.radians(15), math.radians(125), w)
            dents = 1 + 0.45 * u ** 4 * (abs(math.sin(w * math.pi * (n + 1))) - 0.55)
            r = u * 1.55 * L * dents
            return (-0.5 + math.cos(ang) * r, -0.12 * math.sin(u * math.pi), 0.45 + math.sin(ang) * r * 0.95)
        voile(a, lambda u, w: palme(0.12 + 0.88 * u, w), 7, 6 * (n + 1), lambda u, w: 0.17 * e * (1 - 0.5 * u))
        o.tube(a, bez((-0.85, 0, -0.35), (-0.75, 0, 0.25), (-0.4, 0, 0.62), n=8), lambda t: 0.17 * e, 9)
        o.boule(b, (-0.86, 0, -0.38), 0.23 * e, 0.22, 3, p.u(0, 9))
        for k in (-0.35, 0, 0.35):
            o.tube(acc, [V(palme(u, 0.5 + k)) + V((0, -0.09 * e * (1 - 0.5 * u), 0)) for u in (0.15, 0.4, 0.62, 0.8)],
                   lambda t: 0.035 * (1 - 0.7 * t), 5)
        _bois_branche(o, p, a, bez((-0.66, 0, 0.2), (0.0, 0, 0.0), (0.25, -0.1, 0.45), n=6), 0.1, 0.01)
    elif v == 3:  # paire de bois sur la calotte
        merrain(1, 0.24, n)
        merrain(-1, -0.24, n)
        o.boule(b, (0, 0, -0.06), (0.52, 0.34, 0.3), 0.1, 3, p.u(0, 9))
        pointe(o, b, (0, -0.1, -0.15), (0, -0.3, -1), 0.2, 0.5)
    else:  # bois ramifié en velours, façon corail
        def rameau(base, direction, long, r, prof):
            bout = base + direction * long
            o.tube(a, [base, base.lerp(bout, 0.5) + V((p.u(-0.1, 0.1), p.u(-0.08, 0.08), 0.04)), bout],
                   lambda t: r * (1 - 0.35 * t), 6)
            if prof == 0:
                o.boule(acc, bout, max(0.06, r * 0.95), 0, 2)
                return
            for s in (-1, 1):
                d = Matrix.Rotation(s * p.u(0.4, 0.7), 3, "Y") @ direction
                rameau(bout, d, long * 0.74, r * 0.66, prof - 1)
        prof = 2 + int(p.detail > 0.6)
        rameau(V((0, 0, 0)), V((-0.18, 0, 1)).normalized(), 0.72 * L, 0.2 * e, prof)
        rameau(V((0.02, 0, 0.3)), V((0.95, 0, 0.55)).normalized(), 0.45 * L, 0.11 * e, 1)
        o.tour(b, [(0, -0.2), (0.28 * e, -0.14), (0.3 * e, 0.02), (0.18 * e, 0.12), (0, 0.14)], 12)


@organique("defense")
def defense(o, p):
    ivoire, b = A(o, p, "brillant"), B(o, p, "satin")
    acc = C(o, p, "metal")
    L, e, v = p.long, p.epais, p.variante

    def dent(pts, r, bagues=(), bout=1.6):
        o.tube(ivoire, pts, lambda t: r * (1 - t ** bout), 10)
        for t in bagues:
            c, tg = sur(pts, t)
            tore(acc, c, r * (1 - t ** bout) * 1.04, 0.055, tg, 14, 5)
        for i in range(int(p.detail * 3)):
            tt = lambda j: 0.3 + 0.12 * i + 0.09 * j
            o.tube(b, [sur(pts, tt(j))[0] + V((0, -r * (1 - tt(j) ** bout) * 0.97, 0.03 * (i - 1))) for j in range(4)],
                   lambda t: 0.018 * math.sin(math.pi * (0.1 + 0.8 * t)), 4)

    if v == 1:  # grande défense d'éléphant cerclée
        pts = bez((-0.9, 0, 1.3 * L), (-0.8, 0, -0.15), (0.3, 0, -0.1), (1.0, 0, 0.9), n=16)
        dent(pts, 0.3 * e, (0.13, 0.22))
        c, tg = sur(pts, 0.0)
        o.tube(acc, [c - tg * 0.14, c + tg * 0.08], 0.33 * e, 14)
    elif v == 2:  # boutoir de sanglier, très courbé, avec sa gencive
        pts = bez((-0.25, 0, 0.0), (1.25 * L, 0, 0.15), (0.85 * L, 0, 1.5), (-0.1, 0, 1.55), n=16)
        dent(pts, 0.34 * e, (), 1.4)
        o.boule(b, (-0.36, 0, 0.0), (0.42 * e, 0.38 * e, 0.36 * e), 0.2, 3, p.u(0, 9))
        for t in (0.09, 0.15):
            c, tg = sur(pts, t)
            tore(acc, c, 0.34 * e, 0.05, tg, 14, 5)
    elif v == 3:  # deux défenses croisées et liées
        for s in (-1, 1):
            pts = bez((-s * 0.75, s * 0.08, 0), (s * 0.3, s * 0.08, 0.35), (s * 0.95, s * 0.08, 1.7 * L), n=14)
            dent(pts, 0.21 * e, (0.04,))
        for k in range(4):
            tore(b, (0.0, 0, 0.3 + 0.075 * k), 0.29 * e, 0.052, (0, 0, 1), 14, 5, 0.85)
        o.tube(b, bez((0.05, -0.28 * e, 0.34), (0.3, -0.35, 0.1), (0.2, -0.3, -0.15), n=6), 0.045, 5)
    else:  # défense de morse droite à monture métallique
        pts = bez((-0.45, 0, 1.75 * L), (0.25, 0, 1.0 * L), (0.3, 0, -0.1), n=14)
        dent(pts, 0.28 * e, (), 2.2)
        c, tg = sur(pts, 0.04)
        oriente(o.tour(acc, [(0.3 * e, -0.14), (0.36 * e, -0.1), (0.31 * e, 0.0), (0.33 * e, 0.12), (0.37 * e, 0.16),
                             (0.29 * e, 0.2)], 14), c, tg)
        tore(acc, c - tg * 0.3, 0.17, 0.045, (0, 1, 0), 14, 5)
        for i in range(5):
            a_ = i / 5 * TAU + 0.6
            o.boule(b, c + V((0.36 * e * math.cos(a_), 0.36 * e * math.sin(a_), 0.03)), 0.06, 0, 2)


# ------------------------------------------------------------------ os
def _os(o, p, bm, a, b, r, bouts=(True, True), sub=2):
    """Os long de a vers b : fût cintré et épiphyses à deux condyles."""
    a, b = V(a), V(b)
    d = (b - a).normalized()
    n = d.cross(V((0, 1, 0))).normalized()
    o.tube(bm, [a, a.lerp(b, 0.2), a.lerp(b, 0.5), a.lerp(b, 0.8), b],
           lambda t: r * (0.62 + 0.55 * abs(2 * t - 1) ** 2.5), 10)
    for q, s, oui in ((a, -1, bouts[0]), (b, 1, bouts[1])):
        if oui:
            for k in (-1, 1):
                o.boule(bm, q + n * k * r * 0.78 + d * s * r * 0.22, r * 0.95, 0.04, sub)


@organique("os_long")
def os_long(o, p):
    os_, b = A(o, p, "satin"), B(o, p, "mat")
    acc = C(o, p, "satin")
    L, e, v = p.long, p.epais, p.variante
    r = 0.22 * e
    if v == 1:  # fémur entier
        _os(o, p, os_, (-0.75 * L, 0, 0), (0.75 * L, 0, 1.45 * L), r * 1.15, sub=3)
        o.tube(acc, [(-0.12, -r * 0.7, 0.62 * L), (0.05, -r * 0.75, 0.73 * L), (0.02, -r * 0.7, 0.9 * L)], 0.022, 4)
        for i in range(int(p.detail * 3)):
            o.tube(b, [(-0.4 + 0.3 * i, -r * 0.74, 0.3 + 0.27 * i), (-0.25 + 0.3 * i, -r * 0.72, 0.34 + 0.29 * i)], 0.02, 4)
    elif v == 2:  # os brisé montrant la moelle
        a_, c = V((-0.65, 0, 0)), V((0.45, 0, 1.15 * L))
        _os(o, p, os_, a_, c, r * 1.25, (True, False), 3)
        d = (c - a_).normalized()
        u, w = d.orthogonal().normalized(), d.cross(d.orthogonal().normalized())
        for i in range(7):
            ang = i / 7 * TAU
            q = c + (u * math.cos(ang) + w * math.sin(ang)) * r * 0.62
            pointe(o, os_, q - d * 0.08, d + V((p.u(-0.15, 0.15), 0, p.u(-0.15, 0.15))), r * 0.5, p.u(0.22, 0.55), 5)
        o.tube(acc, [c - d * 0.1, c + d * 0.14], r * 0.55, 10)
        for i in range(2 + int(p.detail * 3)):
            pointe(o, os_, (0.45 + 0.17 * i, p.u(-0.2, 0.2), -0.1), (p.u(-1, 1), 0, 1), 0.09, p.u(0.2, 0.45), 4)
    elif v == 3:  # deux os en croix noués
        for s in (-1, 1):
            _os(o, p, os_, (-s * 0.7 * L, s * 0.12, 0), (s * 0.7 * L, s * 0.12, 1.45), r * 0.85)
        for k in range(3):
            tore(b, (0, 0, 0.62 + k * 0.1), r * 1.45, 0.06, (0, 0, 1), 14, 5, 0.9)
        o.boule(acc, (0, -r * 1.55, 0.73), 0.13, 0.05, 2)
        for i in range(int(p.detail * 3)):
            x = -0.45 + 0.4 * i
            o.tube(b, [(x * L, -r * 0.9, 0.73 + x * 0.95), ((x + 0.13) * L, -r * 0.92, 0.79 + (x + 0.13) * 0.9)], 0.022, 4)
    else:  # fagot de trois os
        for i, (dx, dz) in enumerate(((-0.42, 0.0), (0.0, 0.14), (0.42, 0.03))):
            _os(o, p, os_, (dx * 1.15, i % 2 * 0.15, dz), (dx * 0.55, i % 2 * 0.15, 1.7 * L + dz), r * 0.68)
        for z in (0.5 * L, 1.15 * L):
            for k in range(2):
                tore(b, (0, 0.05, z + k * 0.1), 0.43, 0.06, (0, 0, 1), 11, 4, 0.6)
            o.boule(acc, (0.05, -0.3, z + 0.05), 0.085, 0, 2)
        for i in range(int(p.detail * 2)):
            o.tube(b, [(-0.04, -r * 0.62, 0.78 * L + 0.14 * i), (0.07, -r * 0.6, 0.88 * L + 0.14 * i)], 0.025, 4)


def _orbite(o, p, c, r, axe=(0, -1, 0)):
    """Orbite creuse : bourrelet, fond sombre et braise éventuelle."""
    n = V(axe).normalized()
    disque(o, D(o, p, "mat", k=0.18), c, r, r * 0.25, n, 12)
    tore(A(o, p), V(c) + n * r * 0.18, r * 1.04, r * 0.2, n, 12, 4)
    if p.lueur:
        o.boule(C(o, p), V(c) + n * r * 0.3, r * 0.42, 0, 2)


@organique("crane")
def crane(o, p):
    os_, dent = A(o, p, "satin"), B(o, p, "satin")
    L, e, v = p.long, p.epais, p.variante
    if v == 1:  # crâne humanoïde
        o.boule(os_, (0, 0.1, 1.05), (0.72 * e, 0.7, 0.68 * L), 0.02, 3)
        o.boule(os_, (0, -0.14, 0.6), (0.52 * e, 0.45, 0.36), 0.03, 3)
        for s in (-1, 1):
            _orbite(o, p, (s * 0.29 * e, -0.54, 0.92), 0.2)
            o.boule(os_, (s * 0.46 * e, -0.34, 0.66), (0.17, 0.18, 0.12), 0, 2)
        lame(o, D(o, p, "mat", k=0.18), [(0, 0.73), (-0.09, 0.53), (0, 0.57), (0.09, 0.53)], 0.05, -0.59)
        o.tube(dent, bez((-0.45 * e, -0.1, 0.22), (0, -0.78, 0.04), (0.45 * e, -0.1, 0.22), n=10), 0.11, 7)
        for i in range(7):
            x = (i - 3) * 0.11 * e
            y = -0.5 + abs(i - 3) ** 2 * 0.023
            o.boite(dent, (x, y - 0.02, 0.36), (0.095, 0.11, 0.17))
        pts = [(-0.25, -0.6, 1.55), (-0.1, -0.64, 1.38), (-0.18, -0.67, 1.24), (-0.05, -0.66, 1.15)]
        o.tube(D(o, p, "mat", k=0.18), pts[:2 + int(p.detail * 2)], 0.018, 4)
    elif v == 2:  # crâne de fauve à long museau
        o.boule(os_, (-0.5, 0, 0.9), (0.58, 0.55 * e, 0.52), 0.03, 3)
        o.tube(os_, bez((-0.3, 0, 0.95), (0.35, 0, 0.82), (1.05 * L, 0, 0.66), n=8), lambda t: (0.38 - 0.17 * t) * e, 10)
        o.tube(os_, bez((-0.55, -0.3, 0.52), (-0.1, -0.2, 0.0), (0.95 * L, -0.12, 0.15), n=8), lambda t: (0.15 - 0.06 * t) * e, 7)
        _orbite(o, p, (-0.33, -0.53 * e, 0.98), 0.19)
        o.tube(os_, bez((-0.85, -0.45 * e, 0.8), (-0.4, -0.66 * e, 0.62), (0.05, -0.38 * e, 0.75), n=8), 0.085, 6)
        disque(o, D(o, p, "mat", k=0.18), (1.04 * L, -0.1 * e, 0.7), 0.1, 0.03, (0.5, -1, 0.2))
        for x, h in ((0.82, 0.42), (0.55, 0.2), (0.35, 0.19), (0.15, 0.17)):
            pointe(o, dent, (x * L, -0.2 * e, 0.68 - (0.1 if h > 0.3 else 0.12)), (0.1, -0.1, -1), 0.085 if h > 0.3 else 0.06, h)
        for x, h in ((0.68, 0.34), (0.42, 0.17), (0.22, 0.16)):
            pointe(o, dent, (x * L, -0.2 * e, 0.2), (0, -0.1, 1), 0.075 if h > 0.3 else 0.055, h)
        for s in (-1, 1):
            pointe(o, os_, (-0.72, s * 0.3, 1.27), (-0.5, s * 0.2, 1), 0.16, 0.42 + 0.2 * p.detail)
    elif v == 3:  # crâne cornu (bovin)
        o.boule(os_, (0, 0, 1.15), (0.55 * e, 0.42, 0.45), 0.03, 3)
        o.tube(os_, [(0, -0.05, 1.05), (0, -0.2, 0.55), (0, -0.3, 0.05)], lambda t: (0.4 - 0.2 * t) * e, 10, 0.75)
        for s in (-1, 1):
            _orbite(o, p, (s * 0.33 * e, -0.4, 1.1), 0.17, (s * 0.45, -1, 0))
            disque(o, D(o, p, "mat", k=0.18), (s * 0.08, -0.45, 0.18), 0.06, 0.02, (s * 0.2, -1, 0))
            pts = bez((s * 0.4, 0, 1.4), (s * 1.3 * L, 0, 1.25), (s * 1.2 * L, -0.1, 2.0 * L), n=10)
            o.tube(dent, pts, lambda t: 0.22 * e * (1 - t ** 1.5), 8)
            tore(dent, (s * 0.5, 0, 1.4), 0.21 * e, 0.05, (s, 0, -0.1), 12, 5)
        o.tube(os_, [(0, -0.4, 1.42), (0, -0.52, 0.8), (0, -0.52, 0.35)], 0.045, 5)
        for i in range(int(p.detail * 3)):
            o.tube(D(o, p, "mat", k=0.18), [(0.02, -0.43, 1.55 - 0.16 * i), (-0.08 + 0.16 * (i % 2), -0.47, 1.43 - 0.16 * i)], 0.016, 4)
    else:  # crâne d'oiseau à long bec
        o.boule(os_, (-0.55, 0, 0.95), (0.55, 0.45 * e, 0.52), 0.02, 3)
        _orbite(o, p, (-0.42, -0.46 * e, 1.0), 0.26)
        o.tube(dent, bez((-0.15, 0, 1.12), (0.75 * L, 0, 1.1), (1.35 * L, 0, 0.35), n=12),
               lambda t: 0.27 * e * (1 - t ** 1.2) + 0.01, 8, 0.75)
        o.tube(dent, bez((-0.35, 0, 0.62), (0.4 * L, 0, 0.4), (1.12 * L, 0, 0.36), n=10),
               lambda t: 0.13 * e * (1 - t) + 0.01, 7, 0.75)
        disque(o, D(o, p, "mat", k=0.18), (0.18, -0.19 * e, 1.02), 0.09, 0.03)
        for i in range(3 + int(p.detail * 3)):
            o.boule(os_, (-1.0 - 0.02 * i, 0, 0.72 - 0.16 * i), (0.14 - 0.008 * i, 0.17, 0.09), 0.08, 2, i)


def _vertebre(o, p, bm, acc, c, axe, r, epine, c_=12):
    """Une vertèbre : corps en bobine, arc, apophyses."""
    c, d = V(c), V(axe).normalized()
    n = V((0, 1, 0)).cross(d).normalized()  # « dos » dans le plan de l'icône
    if n.z < 0 and abs(n.z) > 0.2:
        n = -n
    oriente(o.tour(bm, [(r * 0.95, -r * 0.5), (r * 1.05, -r * 0.38), (r * 0.68, 0), (r * 1.05, r * 0.38),
                        (r * 0.95, r * 0.5)], c_), c, d)
    tore(acc, c + d * r * 0.52, r * 0.55, r * 0.12, d, c_, 4)
    arc = c + n * r * 1.25
    tore(bm, arc, r * 0.52, r * 0.22, d, c_, 4)
    pointe(o, bm, arc + n * r * 0.55, n - d * 0.35, r * 0.4, r * epine, 5)
    for s in (-1, 1):
        dirn = V((0, s, 0)) * 0.8 + n * 0.35 - d * 0.1
        o.tube(bm, [arc, arc + dirn * r * 0.9, arc + dirn * r * 1.5], lambda t: r * (0.28 - 0.14 * t), 5)


@organique("vertebre")
def vertebre(o, p):
    os_, moelle = A(o, p, "satin"), B(o, p, "mat")
    acc = C(o, p, "satin")
    L, e, v = p.long, p.epais, p.variante
    if v == 1:  # grosse vertèbre seule, de trois quarts face
        oriente(o.tour(os_, [(0, -0.28), (0.5 * e, -0.3), (0.55 * e, -0.2), (0.42 * e, 0), (0.55 * e, 0.2),
                             (0.5 * e, 0.3), (0, 0.28)], 16), (0, 0, 0.4), (0, -1, 0.15))
        tore(os_, (0, 0, 1.12), 0.36, 0.16 * e, (0, 1, 0), 16, 8)
        disque(o, moelle, (0, -0.29, 0.4), 0.27 * e, 0.09)
        o.boule(acc, (0, -0.4, 0.4), 0.11, 0, 2)
        pointe(o, os_, (0, 0, 1.45), (0, -0.1, 1), 0.2 * e, 0.75 * L, 8)
        for s in (-1, 1):
            o.tube(os_, bez((s * 0.38, 0, 1.0), (s * 0.8, 0, 0.95), (s * 1.15 * L, 0, 1.22), n=6), lambda t: e * (0.18 - 0.08 * t), 8)
            o.boule(moelle, (s * 1.15 * L, 0, 1.22), 0.12 * e, 0.05, 2)
            pointe(o, os_, (s * 0.3, 0, 1.35), (s * 0.6, -0.2, 1), 0.11 * e, 0.3 + 0.3 * p.detail)
    elif v in (2, 4):
        n = (3 if v == 2 else 4) + int(p.detail > 0.6)
        if v == 2:  # tronçon de colonne
            pts = bez((-0.75 * L, 0, 0), (0.0, 0, 0.45), (0.65 * L, 0, 1.35), n=20)
        else:  # bout de queue qui s'affine en arc
            pts = bez((-0.9, 0, 0.1), (-0.75, 0, 1.5), (0.45, 0, 1.55), (1.0 * L, 0, 0.6), n=14)
        for i in range(n):
            t = i / (n - 1)
            c, tg = sur(pts, t)
            k = 1 - (0.55 * t if v == 4 else 0.18 * t)
            _vertebre(o, p, os_, moelle, c, tg, (0.33 if v == 2 else 0.37) * e * k, 1.0, 8)
        o.tube(acc, pts, (0.07 if v == 2 else 0.045) * e, 5)
        if v == 4:
            c, tg = sur(pts, 1.0)
            pointe(o, os_, c, tg, 0.13 * e, 0.4, 7)
    else:  # vertèbre dorsale : corps face à nous, haute épine en lame, ailes tombantes
        oriente(o.tour(os_, [(0, -0.26), (0.46 * e, -0.28), (0.5 * e, -0.16), (0.38 * e, 0), (0.5 * e, 0.16),
                             (0.46 * e, 0.28), (0, 0.26)], 14), (0, 0, 0), (0, -1, 0.15))
        disque(o, moelle, (0, -0.28, 0.0), 0.25 * e, 0.09)
        tore(os_, (0, 0, 0.62), 0.3, 0.14 * e, (0, 1, 0), 14, 6)
        pts = bez((0, 0, 0.9), (0.0, 0, 1.55), (0.55, 0, 2.2 * L), n=10)
        o.tube(os_, pts, lambda t: 0.34 * e * (1 - 0.65 * t), 10, 0.5)
        o.boule(os_, pts[-1], 0.17 * e, 0.06, 2)
        for i in range(2 + int(p.detail * 2)):
            c, tg = sur(pts, 0.18 + 0.2 * i)
            tore(acc, c, 0.33 * e * (1 - 0.65 * (0.18 + 0.2 * i)), 0.04, tg, 12, 4, 0.55)
        for s_ in (-1, 1):
            aile = bez((s_ * 0.3, 0, 0.55), (s_ * 1.2, 0, 0.75), (s_ * 1.05 * L, 0, -0.45), n=8)
            o.tube(os_, aile, lambda t: 0.19 * e * (1 - 0.85 * t), 8, 0.6)
            o.boule(moelle, sur(aile, 0.45)[0], 0.1, 0, 2)


@organique("cote")
def cote(o, p):
    os_, lien = A(o, p, "satin"), B(o, p, "mat")
    acc = C(o, p, "satin")
    L, e, v = p.long, p.epais, p.variante

    def arc(a, b, c, r, y=0.0):
        pts = bez((a[0], y, a[1]), (b[0], y, b[1]), (c[0], y, c[1]), n=11)
        o.tube(os_, pts, lambda t: r * (1.0 - 0.45 * t), 7, 0.6)
        return pts

    if v == 1:  # une côte courbe avec sa tête articulaire
        pts = arc((-0.75, 0), (-0.55, 2.2 * L), (0.9, 1.15), 0.23 * e)
        o.boule(os_, (-0.76, 0, -0.02), 0.27 * e, 0.06, 3)
        o.boule(os_, (-0.55, 0, 0.14), 0.18 * e, 0.06, 2)
        c, tg = sur(pts, 1.0)
        o.boule(acc, c, 0.15 * e, 0.05, 2)
        for i in range(int(p.detail * 4)):
            c, tg = sur(pts, 0.3 + 0.13 * i)
            tore(lien, c, 0.17 * e, 0.025, tg, 10, 4, 0.65)
    elif v == 2:  # pan de cage thoracique
        o.tube(lien, [(-0.02, 0, 0.0), (0, 0, 1.65)], lambda t: 0.14 * e, 8, 0.6)
        n = 3 + int(p.detail > 0.5)
        for i in range(n):
            z = 0.2 + 1.35 * i / (n - 1)
            w = (0.75 + 0.3 * math.sin(math.pi * (i + 0.6) / n)) * L
            for s in (-1, 1):
                arc((s * 0.05, z), (s * w * 1.15, z + 0.55), (s * w, z - 0.28), 0.11 * e)
            o.boule(acc, (0, -0.12 * e, z), 0.09, 0, 2)
    elif v == 3:  # deux côtes liées
        arc((-0.8, 0), (-0.8, 1.9 * L), (0.75, 1.45), 0.19 * e, -0.1)
        arc((-0.3, -0.05), (-0.05, 1.35 * L), (0.95, 0.65), 0.17 * e, 0.1)
        o.boule(os_, (-0.8, -0.1, 0), 0.22 * e, 0.05, 3)
        o.boule(os_, (-0.3, 0.1, -0.05), 0.2 * e, 0.05, 3)
        for k in range(4):
            tore(lien, (-0.55 + 0.02 * k, 0, 0.48 + 0.08 * k), 0.34, 0.055, (0.25, 0, 1), 14, 5, 0.6)
        o.boule(acc, (-0.48, -0.3, 0.6), 0.1, 0, 2)
        for i in range(int(p.detail * 3)):
            o.tube(lien, [(-0.48 + 0.3 * i, -0.24, (1.02 + 0.1 * i) * L), (-0.37 + 0.3 * i, -0.22, (1.12 + 0.07 * i) * L)], 0.024, 4)
    else:  # grosse côte cassée
        pts = bez((-0.8, 0, 0), (-0.75, 0, 1.7 * L), (0.55, 0, 1.55 * L), n=12)
        o.tube(os_, pts, lambda t: 0.3 * e * (1 - 0.2 * t), 9, 0.65)
        c, tg = sur(pts, 1.0)
        for i in range(6):
            q = c + V((p.u(-0.05, 0.05), p.u(-0.12, 0.12), (i - 2.5) * 0.07 * e))
            pointe(o, os_, q - tg * 0.1, tg + V((0, 0, p.u(-0.2, 0.2))), 0.1 * e, p.u(0.2, 0.55), 5)
        o.boule(acc, c, (0.08, 0.13 * e, 0.17 * e), 0.1, 2)
        o.boule(os_, (-0.8, 0, 0), 0.34 * e, 0.07, 3)
        for t in (0.2, 0.27):
            c, tg = sur(pts, t)
            tore(lien, c, 0.26 * e, 0.06, tg, 12, 5, 0.7)
        for i in range(1 + int(p.detail * 3)):
            pointe(o, os_, (0.6 + 0.2 * i, 0, 0.1), (p.u(-1, 1), 0, 1), 0.1, p.u(0.22, 0.45), 4)


@organique("mandibule")
def mandibule(o, p):
    a, b = A(o, p, "brillant"), B(o, p, "satin")
    acc = C(o, p, "satin")
    L, e, v = p.long, p.epais, p.variante

    def crochet(pts, r, dents, s, aplat=0.6):
        o.tube(a, pts, lambda t: r * (1 - t ** 2), 8, aplat)
        for i in range(dents):
            t = 0.25 + 0.5 * i / max(1, dents - 1)
            c, tg = sur(pts, t)
            dedans = tg.cross(V((0, s, 0))).normalized()
            pointe(o, acc, c + dedans * r * (1 - t ** 2) * 0.7, dedans + tg * 0.4, 0.085 * e, 0.3, 5)

    if v == 1:  # paire de mandibules d'insecte
        for s in (-1, 1):
            pts = bez((s * 0.32, 0, 0.12), (s * 1.35, 0, 0.7), (s * 0.85, 0, 1.75 * L), (s * 0.08, 0, 1.55 * L), n=14)
            crochet(pts, 0.24 * e, 2 + int(p.detail * 3), s)
        o.boule(b, (0, 0, 0.02), (0.68, 0.42, 0.34 * e), 0.1, 3, p.u(0, 9))
        for s in (-1, 1):
            o.boule(acc, (s * 0.2, -0.38, 0.04), 0.11, 0, 2)
    elif v == 2:  # mâchoire inférieure de mammifère
        for s, y in ((-1, 0), (1, 0)):
            pts = bez((s * 0.95, 0.1, 1.35 * L), (s * 0.95, 0, 0.0), (0, -0.25, 0.05), n=12)
            o.tube(b, pts, lambda t: 0.19 * e * (1 - 0.15 * t), 8, 0.7)
            o.boule(b, (s * 0.95, 0.1, 1.37 * L), 0.2 * e, 0.08, 2)
            pointe(o, b, (s * 0.92, 0.08, 1.05 * L), (-s * 0.6, 0, 1), 0.13, 0.42)
            for i in range(3 + int(p.detail * 2)):
                t = 0.42 + 0.5 * i / 5
                c, tg = sur(pts, t)
                h = 0.42 if i == 4 else 0.27
                pointe(o, a, c + V((-s * 0.04, -0.03, 0.12 * e)), (-s * 0.25, -0.1, 1), 0.095, h, 6)
        for s in (-1, 1):
            pointe(o, a, (s * 0.2, -0.24, 0.18), (s * 0.15, -0.1, 1), 0.12, 0.55 * L, 7)
        o.boule(acc, (0, -0.4, 0.04), (0.16, 0.08, 0.13), 0, 2)
    elif v == 3:  # une grande mandibule hérissée
        pts = bez((-0.65, 0, 0.1), (-1.1, 0, 1.55 * L), (0.35, 0, 2.0 * L), (0.95, 0, 1.0 * L), n=16)
        crochet(pts, 0.38 * e, 4 + int(p.detail * 3), 1, 0.5)
        o.boule(b, (-0.65, 0, 0.0), (0.45 * e, 0.34, 0.36), 0.12, 3, p.u(0, 9))
        tore(acc, (-0.68, 0, 0.3), 0.37 * e, 0.07, (-0.2, 0, 1), 14, 5, 0.6)
        pointe(o, b, (-0.75, 0, -0.1), (-0.3, 0, -1), 0.2, 0.45)
    else:  # pinces fourchues de lucane
        for s in (-1, 1):
            pts = bez((s * 0.25, 0, 0.1), (s * 0.95, 0, 0.6), (s * 0.75, 0, 1.45 * L), (s * 0.22, 0, 2.1 * L), n=14)
            o.tube(a, pts, lambda t: 0.19 * e * (1 - 0.8 * t), 8, 0.65)
            for t, lg in ((0.55, 0.55), (0.8, 0.32)):
                c, tg = sur(pts, t)
                pointe(o, a, c, (-s, 0, 0.45), 0.1 * e, lg, 6)
            c, tg = sur(pts, 1.0)
            pointe(o, a, c - tg * 0.05, (s * 0.5, 0, 1), 0.06, 0.3, 5)
        o.boule(b, (0, 0, -0.06), (0.55, 0.36, 0.33 * e), 0.05, 3)
        o.tube(acc, [(0, -0.34, -0.34), (0, -0.4, 0.2)], 0.04, 5)
        for i in range(2 + int(p.detail * 2)):
            o.tube(acc, bez((-0.45, -0.25, -0.2 + 0.11 * i), (0, -0.47, -0.16 + 0.11 * i), (0.45, -0.25, -0.2 + 0.11 * i), n=6), 0.02, 4)


# ------------------------------------------------------------------ carapaces et peaux
def _pince(o, p, bm, base, angle, taille, ouv, gros, fin):
    """Pince : paume renflée, doigt fixe et doigt mobile, ouverts dans le plan de l'icône."""
    base = V(base)
    R = Matrix.Rotation(-angle, 3, "Y")
    P = lambda x, z: base + R @ V((x, 0, z)) * taille
    paume = o.boule(bm, (0, 0, 0), 1.0, 0.03, 3)
    for q in paume:
        x, y, z = q.co
        q.co = base + R @ V((x * (0.4 + 0.07 * z) * gros, y * 0.27 * gros, z * 0.72 + 0.55)) * taille
    dents = B(o, p, "brillant")
    for s, haut in ((-1, 2.3), (1, 2.05)):
        pts = bez(P(s * 0.2 * gros, 1.0), P(s * (0.55 + ouv) * gros, 1.7), P(s * (0.05 + ouv * 0.4), haut * fin), n=10)
        o.tube(bm, pts, lambda t: 0.25 * gros * taille * (1 - t ** 1.6), 9, 0.65)
        o.tube(dents, pts[6:], lambda t: 0.1 * gros * taille * (1 - t), 7, 0.9)
        for i in range(2 + int(p.detail * 3)):
            c, tg = sur(pts, 0.2 + 0.13 * i)
            d = R @ V((-s, -0.1, 0.25))
            pointe(o, dents, c + d * 0.15 * gros * taille * (1 - 0.1 * i), d, 0.06 * taille, 0.16 * taille, 5)
    return P


@organique("pince")
def pince(o, p):
    a, b = A(o, p, "satin"), B(o, p, "brillant")
    acc = C(o, p, "satin")
    L, e, v = p.long, p.epais, p.variante
    if v == 1:  # pince de crabe
        P = _pince(o, p, a, (0, 0, 0), 0.25, 1.0, 0.3, 1.15 * e, L)
        o.tube(a, [P(-0.5, -0.55), P(-0.05, 0.05)], lambda t: 0.27 * e, 10)
        tore(acc, P(-0.1, 0.0), 0.3 * e, 0.08, P(0.45, 0.55) - P(0, 0), 14, 6)
        for i in range(3):
            o.boule(acc, P(-0.15 + 0.17 * i, 0.55 - 0.05 * i) + V((0, -0.33 * e, 0)), 0.075, 0, 2)
    elif v == 2:  # longue pince de homard, segmentée
        P = _pince(o, p, a, (0.35, 0, 0.7), 0.6, 1.0, 0.12, 0.85 * e, L * 1.15)
        o.tube(a, [P(0, -0.05), P(-0.15, -0.5)], lambda t: 0.2 * e, 8)
        o.tube(a, [P(-0.15, -0.55), V((-0.9, 0, -0.1))], lambda t: 0.17 * e * (1 + 0.4 * math.sin(t * math.pi)), 8)
        for q in (P(0, -0.02), P(-0.17, -0.55), V((-0.9, 0, -0.1))):
            o.boule(acc, q, 0.21 * e, 0, 2)
    elif v == 3:  # pince de scorpion, fine, sur son bras coudé
        P = _pince(o, p, a, (0.3, 0, 0.55), 0.55, 0.9, 0.05, 0.7 * e, L * 1.3)
        o.tube(a, [P(0, 0.05), V((-0.35, 0, -0.1)), V((-1.15, 0, 0.45))], lambda t: 0.14 * e, 8)
        for q in (P(0, 0), V((-0.35, 0, -0.1)), V((-1.15, 0, 0.45))):
            o.boule(acc, q, 0.19 * e, 0.04, 2)
    else:  # énorme pince en massue et petit doigt
        P = _pince(o, p, a, (0, 0, 0), -0.55, 1.15, 0.55, 1.35 * e, L * 0.9)
        o.tube(a, [P(0.45, -0.3), P(0.05, 0.1)], lambda t: 0.3 * e, 10)
        for i in range(5):
            a_ = math.radians(175 + 22 * i)
            pointe(o, acc, P(0.66 * math.cos(a_) * e, 0.55 + 0.56 * math.sin(a_)), (math.cos(a_), 0, math.sin(a_)), 0.11, 0.3)


def _dome(o, bm, rx, rz, ry, ca, cz, nu=18, nv=6, bord=None):
    """Carapace bombée vue de face : ellipse (x, z) dont le centre avance vers la caméra."""
    def f(u, v):
        a = u * TAU
        r = v if v > 0 else 0.02
        k = bord(a) if bord else 1
        return (math.cos(a) * r * rx * k, -ry * math.sqrt(max(0, 1 - r * r)), cz + math.sin(a) * r * rz * k)
    voile(bm, f, nu, nv, 0.08)
    return lambda x, z: V((x, -ry * math.sqrt(max(0, 1 - (x / rx) ** 2 - ((z - cz) / rz) ** 2)) - 0.05, z))


@organique("carapace")
def carapace(o, p):
    a, b = A(o, p, "satin"), B(o, p, "brillant")
    acc = C(o, p, "satin")
    L, e, v = p.long, p.epais, p.variante
    if v == 1:  # dossière de tortue à écussons
        rz, ry = 0.95 * L, 0.5 * e
        surf = _dome(o, a, 0.85, rz, ry, 0, 0)
        tore(b, (0, -0.02, 0), 0.87, 0.1 * e, (0, 1, 0), 24, 6, rz / 0.87)
        hexa = [(0.34 * math.cos(i / 6 * TAU), 0.34 * math.sin(i / 6 * TAU) * rz) for i in range(6)]
        o.tube(acc, [surf(*hexa[i % 6]) for i in range(7)], 0.035, 5)
        for i, (x, z) in enumerate(hexa):
            o.tube(acc, [surf(x, z), surf(x * 1.65, z * 1.65), surf(x * 2.35, z * 2.35 * 0.98)], 0.032, 5)
        for i in range(int(p.detail * 4) + 1):
            x, z = p.u(-0.5, 0.5), p.u(-0.6, 0.6) * rz
            disque(o, b, surf(x, z) + V((0, 0.02, 0)), 0.09, 0.05)
    elif v == 2:  # élytres de scarabée entrouverts
        for s in (-1, 1):
            def f(u, v_, s=s):
                t = u
                large = 0.66 * e * math.sin(math.pi * (0.1 + 0.88 * t)) ** 0.7
                x = s * (0.05 + large * v_ + 0.3 * (1 - t) ** 2)
                return (x, -0.42 * math.sin(math.pi * (0.15 + 0.7 * v_)), (t - 0.5) * 2.0 * L)
            voile(a, f, 10, 6, 0.08)
            for k in range(2 + int(p.detail * 2)):
                w = (k + 1) / (3 + int(p.detail * 2))
                o.tube(acc, [V(f(i / 10, w)) + V((0, -0.06, 0)) for i in (1, 3, 5, 7, 9)], lambda t: 0.028 * math.sin(math.pi * (0.1 + 0.8 * t)), 4)
            o.tube(b, [V(f(i / 10, 0)) + V((0, -0.03, 0)) for i in range(11)], 0.045, 5)
        o.boule(b, (0, -0.1, 1.08 * L), (0.55 * e, 0.3, 0.24), 0.05, 3)
        for s in (-1, 1):
            o.tube(b, bez((s * 0.25, -0.15, 1.2 * L), (s * 0.35, -0.2, 1.55 * L), (s * 0.75, -0.2, 1.45 * L), n=6), 0.05, 5)
    elif v == 3:  # carapace hérissée de pointes
        surf = _dome(o, a, 0.95 * L, 0.8, 0.5 * e, 0, 0, bord=lambda a_: 1 + 0.07 * math.cos(a_ * 9))
        n = 7 + int(p.detail * 4)
        for i in range(n):
            a_ = i / n * TAU
            d = V((math.cos(a_) * L, -0.15, math.sin(a_)))
            pointe(o, b, (math.cos(a_) * 0.88 * L, -0.1, math.sin(a_) * 0.72), d, 0.14, 0.45, 7)
        for x, z in ((0, 0), (-0.42, 0.25), (0.42, 0.25), (-0.3, -0.33), (0.3, -0.33)):
            q = surf(x * L, z)
            pointe(o, acc, q + V((0, 0.08, 0)), (x * 0.9, -0.6, z * 0.9 + 0.5), 0.15, 0.5, 7)
    else:  # carapace annelée de tatou : deux boucliers et des bandes serrées
        rx, rz, ry = 1.15 * L, 0.9, 0.55 * e

        def f(u, v_):
            a_ = math.pi * u
            x = -math.cos(a_) * rx
            h = math.sin(a_) * rz + 0.06
            return (x, -ry * math.sin(a_) ** 0.5 * math.sin(math.pi * (0.12 + 0.76 * v_)), h * v_)
        voile(a, f, 16, 5, 0.09)
        n = 4 + int(p.detail * 3)
        for i in range(n):
            u = 0.27 + 0.46 * i / (n - 1)
            o.tube(acc, [V(f(u, k / 6)) + V((0, -0.06, 0)) for k in range(7)], 0.038, 4)
        for u in (0.04, 0.19, 0.81, 0.96):
            o.tube(b, [V(f(u, k / 6)) + V((0, -0.06, 0)) for k in range(7)], 0.07, 5)
            for k in (2, 4):
                o.boule(b, V(f((u + 0.1) if u < 0.5 else (u - 0.1), k / 5.5)) + V((0, -0.07, 0)), 0.08, 0, 1)
        o.tube(b, [V(f(i / 16, 0.0)) for i in range(17)], 0.075, 5)
        o.tube(b, [V(f(i / 16, 1.0)) for i in range(17)], 0.055, 4)


def _ecu(o, p, bm, lisere, nerf, c, l, h, angle=0.0, y=0.0, bombe=0.18):
    """Écaille en écu, pointe en haut, avec liseré et carène."""
    c = V(c)
    R = Matrix.Rotation(angle, 3, "Y")
    P = lambda x, z, dy=0.0: c + R @ V((x, y + dy, z))

    def large(t):
        return l * (math.sin(math.pi * (0.12 + 0.55 * t * 1.55)) if t < 0.55 else (1 - t) / 0.45 * 0.93 + 0.02)

    def f(u, v_):
        x = (v_ * 2 - 1) * large(u)
        return P(x, u * h, -bombe * (1 - (v_ * 2 - 1) ** 2) * math.sin(math.pi * (0.1 + 0.8 * u)))
    voile(bm, f, 6, 4, 0.07)
    o.tube(lisere, [V(f(i / 6, 0)) for i in range(7)] + [V(f(i / 6, 1)) for i in range(6, -1, -1)], 0.04, 4)
    o.tube(nerf, [V(f(i / 8, 0.5)) + R @ V((0, -0.05, 0)) for i in range(1, 6)],
           lambda t: 0.055 * math.sin(math.pi * (0.1 + 0.8 * t)), 4)


@organique("ecaille")
def ecaille(o, p):
    a, b = A(o, p, "brillant"), B(o, p, "brillant")
    acc = C(o, p, "satin")
    L, e, v = p.long, p.epais, p.variante
    if v == 1:  # grande écaille seule
        _ecu(o, p, a, b, acc, (0, 0, 0), 0.75 * e, 1.9 * L, 0.2, bombe=0.3)
        for k in range(1 + int(p.detail * 3)):
            for s in (-1, 1):
                z = (0.35 + 0.28 * k) * L
                o.tube(acc, bez((s * 0.05, -0.34, z), (s * 0.28 * e, -0.28, z + 0.08), (s * 0.45 * e, -0.14, z + 0.28), n=5),
                       lambda t: 0.028 * (1 - 0.6 * t), 4)
    elif v == 2:  # trois écailles en éventail
        for i, ang in enumerate((-0.6, 0.6, 0.0)):
            _ecu(o, p, a, b, acc, (ang * 0.25, 0, 0), 0.48 * e, (1.7 if i == 2 else 1.4) * L, ang, -0.12 * i)
        o.boule(b, (0, -0.35, 0.08), 0.22, 0.08, 2)
        for i in range(int(p.detail * 4)):
            z = (0.55 + 0.2 * i) * L
            o.tube(acc, [(-0.14, -0.34, z), (0.02 * i, -0.36, z + 0.13)], 0.026, 4)
    elif v == 3:  # rangée imbriquée de cuir de dragon
        rangs = [(3, 1.0), (2, 0.55), (1, 0.1)] if p.detail > 0.6 else [(2, 0.65), (3, 0.0)]
        i = 0
        for n, z in rangs:
            for k in range(n):
                _ecu(o, p, a, b, acc, ((k - (n - 1) / 2) * 0.66 * e, 0, z * L), 0.35 * e, 0.95 * L, 0, -0.1 * (1 - z) * 2, 0.14)
                i += 1
    else:  # éclat d'écaille en carène, épais
        o.cristal(a, (0, 0, 0), (0.25, 0, 1), 0.5 * e, 2.1 * L, 5, 0.55)
        o.boule(b, (0, 0, 0.02), (0.62 * e, 0.45 * e, 0.24), 0.16, 3, p.u(0, 9))
        for i in range(2 + int(p.detail * 3)):
            o.cristal(a, (-0.55 + 0.27 * i, -0.3, 0), (-0.3 + 0.18 * i, -0.3, 1), 0.11, p.u(0.35, 0.6), 4, 0.5)
        for s, h in ((-1, 1.2), (1, 0.85)):
            o.cristal(b, (s * 0.3, -0.12, 0), (s * 0.55, -0.1, 1), 0.25 * e, h * L, 4, 0.5)
        o.tube(acc, [(0, -0.56 * e, 0.3), (0.2, -0.57 * e, 1.1 * L), (0.5 * L * 0.95, -0.02, 1.95 * L)], lambda t: 0.05 * (1 - 0.7 * t), 4)
        tore(acc, (0.05, 0, 0.18), 0.5 * e, 0.06, (0.25, 0, 1), 10, 4)


PEAU_BETE = [(0, 1.0), (0.22, 0.97), (0.3, 0.72), (0.55, 0.72), (0.98, 1.0), (1.05, 0.78), (0.68, 0.45), (0.6, 0.0),
             (0.7, -0.45), (1.02, -0.74), (0.85, -0.98), (0.48, -0.68), (0.18, -0.72), (0.09, -1.15), (0, -1.18)]


def _contour_bete(p, sx, sz, cz, irreg):
    droit = [(x, z) for x, z in PEAU_BETE]
    pts = droit + [(-x, z) for x, z in reversed(droit[1:-1])]
    return [(x * sx * (1 + p.u(-irreg, irreg)), cz + z * sz * (1 + p.u(-irreg, irreg))) for x, z in pts]


@organique("peau")
def peau(o, p):
    a, b = A(o, p, "mat"), B(o, p, "mat")
    acc = C(o, p, "satin")
    L, e, v = p.long, p.epais, p.variante
    if v == 1:  # peau étalée
        c = _contour_bete(p, 0.85, 1.0 * L, 1.0 * L, 0.05 * p.detail)
        lame(o, b, c, 0.09 * e, 0.06)
        dedans = [(x * 0.82, L + (z - L) * 0.82) for x, z in c]
        lame(o, a, dedans, 0.09 * e, -0.05)
        for i in range(0, len(c), 3):
            x, z = c[i]
            o.boule(acc, (x * 0.91, -0.09, L + (z - L) * 0.91), 0.05, 0, 2)
        for i in range(2 + int(p.detail * 4)):
            x, z = p.u(-0.35, 0.35), L + p.u(-0.5, 0.5) * L
            disque(o, b, (x, -0.05 - 0.09 * e, z), p.u(0.08, 0.17), 0.02)
    elif v == 2:  # peaux pliées et empilées, sanglées
        z = 0.0
        for i in range(3):
            w = (1.0 - 0.1 * i) * L
            h = 0.27 * e
            o.boite(a if i != 1 else b, (p.u(-0.06, 0.06), 0, z + h / 2), (1.9 * w, 1.1, h), 0.11, (0, p.u(-0.03, 0.03), p.u(-0.08, 0.08)))
            o.tube(b if i != 1 else a, [(-0.9 * w, -0.57, z + h * 0.55), (0, -0.6, z + h * 0.45), (0.9 * w, -0.57, z + h * 0.55)], 0.035, 5)
            z += h
        for x in (-0.35, 0.35):
            o.tube(acc, [(x, -0.62, 0), (x, -0.62, z + 0.05), (x, 0.6, z + 0.05), (x, 0.6, 0)], 0.07, 6, 0.6)
        tore(acc, (0, -0.08, z + 0.18), 0.19, 0.055, (0, 1, 0.3), 12, 5)
        for i in range(int(p.detail * 7)):
            o.boule(acc, (-0.72 * L + 0.24 * i * L, -0.6, z - 0.1 * e), 0.05, 0, 1)
        for s in (-1, 1):
            pointe(o, a, (s * 0.95 * L, 0, 0.12), (s, -0.3, -0.25), 0.2, 0.4)
    elif v == 3:  # peau tendue sur un cadre de bois
        w, h = 0.95, 1.05 * L
        for q, r_ in (((-w, -0.2), (-w * 0.9, 2 * h + 0.2)), ((w, -0.2), (w * 0.9, 2 * h + 0.2)),
                      ((-w - 0.25, 0.08), (w + 0.25, 0.1)), ((-w - 0.2, 2 * h - 0.1), (w + 0.2, 2 * h - 0.05))):
            o.tube(b, [(q[0], 0.08, q[1]), (r_[0], 0.08, r_[1])], 0.085 * e, 7)
        c = _contour_bete(p, 0.66, 0.73 * L, h, 0.06 * p.detail)
        lame(o, a, c, 0.06 * e, 0.0)
        for i in (4, 5, 9, 10, 1):
            for j in (i, len(c) - i):
                x, z = c[j % len(c)]
                but = V((math.copysign(w * 0.93, x), 0.06, z + (0.28 if z > h else -0.25)))
                if i == 1:
                    but = V((x * 2, 0.06, 2 * h - 0.09))
                o.tube(acc, [(x * 0.95, -0.04, z), but], 0.022, 4)
    else:  # mue de serpent en boucles, à motifs
        pts = []
        for i in range(29):
            t = i / 28
            ang = t * TAU * 1.75 - 0.6
            R = lerp(1.0, 0.45, t)
            pts.append(V((R * math.cos(ang) * L, -0.45 * t, R * math.sin(ang) * 0.85 + 0.5 * t)))
        o.tube(a, pts, lambda t: 0.21 * e * (1 - 0.6 * t) + 0.015, 9, 0.6)
        for i in range(7 + int(p.detail * 6)):
            t = (i + 0.5) / (8 + int(p.detail * 6))
            c, tg = sur(pts, t)
            disque(o, b, c + V((0, -0.11 * e * (1 - 0.6 * t) - 0.02, 0)), 0.14 * e * (1 - 0.5 * t), 0.04, (0, -1, 0), 4)
        c, tg = sur(pts, 0.0)
        for i in range(5):
            pointe(o, acc, c + V((p.u(-0.1, 0.1), 0, 0.0)), -tg + V((p.u(-0.5, 0.5), 0, 0)), 0.07, p.u(0.2, 0.4), 4)


def _rouleau(o, p, peau_, bord, centre, r, long, e, spires=2.3):
    """Rouleau couché le long de x (très légèrement de biais), la spirale visible au bout droit."""
    c = V(centre)
    n = 18

    def pt(u, v_):
        t = v_
        ang = -math.pi / 2 - (1 - t) * spires * TAU
        rr = r * lerp(0.3, 1.0, t)
        return c + V(((u - 0.5) * long, math.cos(ang) * rr, math.sin(ang) * rr))
    voile(peau_, pt, 1, n, 0.08 * e)
    for u in (0.0, 1.0):
        o.tube(bord, [pt(u, i / n) for i in range(n + 1)], 0.035 * e, 4)
    o.tube(peau_, [c + V((-long * 0.47, 0, 0)), c + V((long * 0.47, 0, 0))], r * 0.55, 12)


def _biais(o, angle, centre=(0, 0, 0)):
    """Tourne tout ce qui est construit autour de l'axe vertical, pour montrer le bout d'un rouleau."""
    m = Matrix.Rotation(angle, 3, "Z")
    for bm, *_ in o.parties.values():
        for q in bm.verts:
            q.co = m @ q.co


@organique("cuir_roule")
def cuir_roule(o, p):
    a, b = A(o, p, "satin"), B(o, p, "mat")
    acc = C(o, p, "satin")
    L, e, v = p.long, p.epais, p.variante
    if v == 1:  # un rouleau lié
        _rouleau(o, p, a, b, (0, 0, 0.6), 0.6, 1.9 * L, e)
        for x in (-0.45 * L, 0.35 * L):
            tore(acc, (x, 0, 0.6), 0.66, 0.06 * e, (1, 0, 0), 18, 5)
        o.boule(acc, (-0.45 * L, -0.68, 0.62), 0.12, 0.1, 2)
        for i in range(int(p.detail * 6)):
            o.boule(b, (-0.25 * L + 0.11 * i * L, -0.59, 0.66), 0.045, 0, 1)
        for s in (-1, 1):
            o.tube(acc, bez((-0.45 * L, -0.7, 0.6), (-0.45 * L + s * 0.25, -0.85, 0.4), (-0.45 * L + s * 0.3, -0.8, 0.05), n=6), 0.045, 5)
        _biais(o, -0.95)
    elif v == 2:  # pyramide de trois rouleaux
        for x, z in ((-0.5, 0.45), (0.5, 0.45), (0.0, 1.27)):
            _rouleau(o, p, a if z < 1 else b, b if z < 1 else a, (0, x, z), 0.45, 1.7 * L, e, 2.0)
        for x in (-0.4 * L, 0.4 * L):
            o.tube(acc, [(x, y, z) for y, z in ((-1.0, 0.45), (-0.85, 0.85), (-0.35, 1.7), (0, 1.79), (0.35, 1.7),
                                                 (0.85, 0.85), (1.0, 0.45), (0.5, -0.02), (-0.5, -0.02), (-1.0, 0.45))], 0.05, 5)
        for i in range(int(p.detail * 6)):
            o.boule(acc, (-0.25 * L + 0.1 * i * L, -0.92, 0.5), 0.045, 0, 1)
        _biais(o, -0.85)
    elif v == 3:  # rouleau à moitié déroulé
        _rouleau(o, p, a, b, (0, 0.4, 0.55), 0.55, 1.6 * L, e)

        def pan(u, v_):
            y = lerp(0.4, -1.5, v_)
            z = 0.02 + 0.1 * math.sin(v_ * math.pi * 2.5) * v_
            return ((u - 0.5) * 1.6 * L * (1 - 0.06 * math.sin(v_ * 7)), y, z)
        voile(a, pan, 3, 10, 0.07 * e)
        for u in (0.07, 0.93):
            o.tube(acc, [V(pan(u, i / 10)) + V((0, 0, 0.07)) for i in range(1, 11)], 0.025, 4)
        for i in range(3 + int(p.detail * 4)):
            q = V(pan((i + 0.5) / (3 + int(p.detail * 4)), 1.0))
            pointe(o, b, q, (p.u(-0.3, 0.3), -1, 0), 0.08, p.u(0.15, 0.3), 4)
        _biais(o, -0.65)
    else:  # rouleau debout sanglé, boucle métallique
        _rouleau(o, p, a, b, (0, 0, 0), 0.55, 1.75 * L, e)
        for q in [v_ for bm in (a, b) for v_ in bm.verts]:
            x, y, z = q.co
            q.co = V((-z, y, x + 0.9 * L))
        for z in (0.45 * L, 1.35 * L):
            tore(acc, (0, 0, z), 0.62, 0.09, (0, 0, 1), 18, 4)
            tore(b, (0, -0.68, z), 0.14, 0.04, (0, 1, 0), 4, 5)
        o.tube(acc, bez((-0.55, -0.25, 1.35 * L), (-1.25, -0.2, 1.1 * L), (-0.56, -0.28, 0.45 * L), n=10), 0.07, 6, 0.6)
        for i in range(int(p.detail * 6)):
            o.boule(b, (0.12, -0.57, (0.62 + 0.11 * i) * L), 0.045, 0, 1)


def _meche(o, bm, base, direction, r, long, courbe=(0, 0, 0), cotes=4, aplat=0.6):
    b, d = V(base), V(direction).normalized()
    pts = bez(b, b + d * long * 0.55, b + d * long + V(courbe), n=3)
    o.tube(bm, pts, lambda t: r * (1 - t ** 1.6), cotes, aplat)


@organique("fourrure")
def fourrure(o, p):
    a, b = A(o, p, "mat"), B(o, p, "mat")
    acc = C(o, p, "mat")
    L, e, v = p.long, p.epais, p.variante
    dense = int(p.detail * 8)
    if v == 1:  # pelisse étalée à longs poils
        c = _contour_bete(p, 0.8, 0.95 * L, 1.0 * L, 0.04)
        lame(o, a, c, 0.16 * e, 0.08)
        for i, (x, z) in enumerate(c):
            x2, z2 = c[(i + 1) % len(c)]
            for k in ((0.0, 0.5) if i % 2 == 0 else (0.0,)):
                q = V((lerp(x, x2, k), 0, lerp(z, z2, k)))
                _meche(o, b if (i + int(k * 2)) % 2 else a, q * 0.93 + V((0, 0, L * 0.07)),
                       (q.x * 0.6, -0.1, (q.z - L) * 0.5 - 0.5), 0.11 * e, 0.32)
        for i in range(10 + dense):
            x, z = p.u(-0.45, 0.45), L + p.u(-0.6, 0.6) * L
            _meche(o, acc if i % 3 == 0 else b, (x, -0.06 - 0.1 * e, z), (p.u(-0.2, 0.2), -0.25, -1), 0.1, p.u(0.3, 0.45))
    elif v == 2:  # touffe de poils liée
        n = 17 + dense
        for i in range(n):
            a_ = i * 2.39996
            r = math.sqrt((i + 0.5) / n)
            d = V((math.cos(a_) * r * 0.75, math.sin(a_) * r * 0.55, 1))
            _meche(o, (a, a, b, acc)[i % 4], (d.x * 0.15, d.y * 0.15, 0.55), d, 0.2 * e, p.u(1.1, 1.6) * L, (d.x * 0.45, 0, -0.1), 6)
            if i % 2 == 0:
                _meche(o, a, (d.x * 0.1, d.y * 0.1, 0.5), (d.x * 0.6, d.y * 0.6, -1), 0.1 * e, 0.55)
        for k in range(3):
            tore(acc if p.lueur else b, (0, 0, 0.42 + 0.11 * k), 0.29, 0.065, (0, 0, 1), 14, 5)
    elif v == 3:  # fourrures pliées en pile
        z = 0.0
        for i in range(3):
            w = (1.0 - 0.13 * i) * L
            bm = (a, b, a)[i]
            o.boite(bm, (0, 0, z + 0.19 * e), (1.8 * w, 1.0, 0.36 * e), 0.14, (0, p.u(-0.04, 0.04), p.u(-0.1, 0.1)))
            for k in range(11 + dense // 2):
                x = lerp(-0.85, 0.85, k / (10 + dense // 2)) * w
                _meche(o, bm, (x, -0.45, z + 0.22 * e), (p.u(-0.2, 0.2), -0.45, -0.8), 0.13 * e, p.u(0.25, 0.4))
            z += 0.36 * e
        for k in range(9):
            _meche(o, acc, (lerp(-0.5, 0.5, k / 8) * L, -0.15, z - 0.05), (p.u(-0.3, 0.3), -0.3, 1), 0.12, p.u(0.22, 0.42))
    else:  # peau rayée roulée, poils au bout
        o.tube(a, [(-0.95 * L, 0, 0.2), (0.95 * L, 0, 1.05)], lambda t: 0.56 * e * (1 + 0.04 * math.sin(t * 17)), 14)
        axe = V((1.9 * L, 0, 0.85)).normalized()
        for i in range(3 + int(p.detail * 2)):
            c = V((-0.95 * L, 0, 0.2)).lerp(V((0.95 * L, 0, 1.05)), (i + 0.7) / (4.4 + int(p.detail * 2)))
            tore(b, c, 0.56 * e, 0.075, axe, 16, 4)
        for s, c in ((-1, V((-0.95 * L, 0, 0.2))), (1, V((0.95 * L, 0, 1.05)))):
            u = axe.orthogonal().normalized()
            for k in range(14):
                ang = k / 14 * TAU
                d = u * math.cos(ang) + axe.cross(u) * math.sin(ang)
                _meche(o, a if k % 2 else b, c + d * 0.42 * e, axe * s + d * 0.5, 0.14 * e, p.u(0.28, 0.45))
        tore(acc, V((0, 0, 0.625)), 0.62 * e, 0.07, axe, 18, 5)


@organique("queue")
def queue(o, p):
    a, b = A(o, p, "mat"), B(o, p, "mat")
    acc = C(o, p, "satin")
    L, e, v = p.long, p.epais, p.variante
    if v == 1:  # queue touffue de renard
        pts = bez((-0.85, 0, 0.1), (0.75, 0, -0.1), (0.95 * L, 0, 1.1), (0.05, 0, 1.75 * L), n=16)
        ray = lambda t: e * (0.13 + 0.42 * math.sin(math.pi * min(1, t * 0.95)) ** 1.2) * (1 - 0.35 * t)
        o.tube(a, pts[:13], lambda t: ray(t * 0.75), 12)
        o.tube(b, pts[12:], lambda t: ray(0.75 + 0.25 * t) * (1 - t ** 3), 12)
        for i in range(12 + int(p.detail * 10)):
            t = p.u(0.15, 0.7)
            c, tg = sur(pts, t)
            n = tg.cross(V((0, 1, 0))) * (1 if i % 2 else -1)
            _meche(o, a, c + n * ray(t) * 0.75, n * 0.55 + tg, 0.13 * e, 0.38)
        for i in range(5):
            _meche(o, b, pts[12] + V((p.u(-0.2, 0.2), -0.1, 0)), (p.u(-0.7, 0.2), -0.1, 1), 0.13 * e, 0.45)
        tore(acc, pts[1], ray(0.08) * 1.08, 0.075, pts[2] - pts[0], 14, 5)
    elif v == 2:  # queue écailleuse hérissée
        pts = bez((-0.9, 0, 0.35), (0.1, 0, -0.5), (1.5 * L, 0, 0.5), (0.25, 0, 1.75 * L), n=18)
        ray = lambda t: 0.34 * e * (1 - t) + 0.025
        o.tube(a, pts, ray, 10)
        for i in range(7 + int(p.detail * 4)):
            t = 0.06 + 0.85 * i / (7 + int(p.detail * 4))
            c, tg = sur(pts, t)
            n = V((0, 1, 0)).cross(tg)
            if n.dot(c - V((0, 0, 0.8))) < 0:
                n = -n
            pointe(o, acc, c + n * ray(t) * 0.8, n + tg * 0.6, ray(t) * 0.42, ray(t) * 1.35 + 0.08, 5)
            tore(b, c, ray(t), 0.028, tg, 10, 4)
        o.boule(b, pts[0], ray(0) * 1.08, 0.18, 2, p.u(0, 9))
    elif v == 3:  # queue articulée de scorpion
        pts = bez((-0.9, 0, 0.1), (0.9, 0, -0.1), (1.15 * L, 0, 1.55), (0.0, 0, 1.75 * L), n=20)
        n = 6
        o.tube(b, pts, lambda t: 0.16 * e, 7)
        for i in range(int(p.detail * 6)):
            c, tg = sur(pts, 0.08 + 0.14 * i)
            pointe(o, b, c + V((0, -0.24 * e, 0)), V((-tg.z, -0.6, tg.x)), 0.05, 0.28, 4)
        for i in range(n):
            c, tg = sur(pts, 0.02 + 0.84 * i / (n - 0.5))
            r = 0.3 * e * (1 - 0.06 * i)
            oriente(o.tour(a, [(0, -r * 1.2), (r * 0.7, -r), (r, -r * 0.2), (r * 0.95, r * 0.6), (r * 0.55, r), (0, r * 1.05)], 10), c, tg)
        c, tg = sur(pts, 1.0)
        o.boule(a, c, 0.34 * e, 0, 3)
        o.tube(acc, bez(c + V((-0.2, 0, 0.1)), c + V((-0.75, 0, 0.05)), c + V((-0.72, 0, -0.65)), n=8), lambda t: 0.15 * e * (1 - t), 8)
    else:  # longue queue fine à toupet
        pts = bez((-0.8, 0, 0.05), (1.3, 0, 0.1), (-1.0, 0, 1.45), (0.5, 0, 1.55 * L), n=22)
        o.tube(a, pts, lambda t: 0.17 * e * (1 - 0.45 * t), 9)
        c, tg = sur(pts, 1.0)
        for i in range(12 + int(p.detail * 8)):
            d = tg + V((p.u(-0.6, 0.6), p.u(-0.45, 0.45), p.u(-0.6, 0.6)))
            _meche(o, b if i % 3 else acc, c - tg * 0.08, d, 0.14 * e, p.u(0.45, 0.75))
        o.boule(b, pts[0], 0.24 * e, 0.2, 2, p.u(0, 9))


@organique("criniere")
def criniere(o, p):
    a, b = A(o, p, "satin"), B(o, p, "satin")
    acc = C(o, p, "satin")
    L, e, v = p.long, p.epais, p.variante
    plus = int(p.detail * 7)
    if v == 1:  # mèche flottante nouée
        n = 10 + int(p.detail * 5)
        for i in range(n):
            t = i / (n - 1) - 0.5
            base = V((-0.75 + t * 0.15, p.u(-0.12, 0.12), 1.55 * L + t * 0.2))
            pts = bez(base, base + V((0.9 + t * 0.4, 0, 0.45 - t * 0.5)), V((0.1 - t, p.u(-0.2, 0.2), 0.45 - t * 0.3)),
                      V((1.0 - t * 0.6 + p.u(-0.15, 0.15), 0, p.u(-0.1, 0.25) - t * 0.7)), n=9)
            o.tube((a, a, b)[i % 3], pts, lambda s: 0.13 * e * (1 - s ** 2) + 0.004, 5, 0.6)
        o.boule(b, (-0.8, 0, 1.55 * L), 0.24 * e, 0.12, 2, p.u(0, 9))
        for k in range(2):
            tore(acc, (-0.63 + k * 0.1, 0, 1.64 * L + k * 0.035), 0.24 * e, 0.06, (1, 0, 0.35), 14, 5)
    elif v == 2:  # pan de crinière sur sa bande de peau
        arc = bez((-1.0, 0, 0.7), (-0.3, 0, 2.0 * L), (1.0, 0, 1.3), n=12)
        o.tube(b, arc, lambda t: 0.14 * e * (0.6 + 0.4 * math.sin(t * math.pi)), 8)
        n = 13 + int(p.detail * 6)
        for i in range(n):
            c, tg = sur(arc, (i + 0.5) / n)
            fin = c + V((p.u(-0.15, 0.45), p.u(-0.2, 0.0), -p.u(0.8, 1.3) * L))
            o.tube((a, a, b if i % 2 else acc)[i % 3], bez(c, c + V((0.35, -0.3, 0.05)), fin, n=7),
                   lambda s: 0.14 * e * (1 - s ** 2) + 0.004, 5, 0.55)
    elif v == 3:  # tresse de crin
        h = 2.1 * L
        for k in range(3):
            pts = []
            for i in range(25):
                t = i / 24
                ang = t * TAU * (2.3 + p.detail) + k * TAU / 3
                amp = 0.28 * e * (1 - 0.45 * t)
                pts.append(V((math.sin(ang) * amp + 0.15 * math.sin(t * 2.5), math.sin(2 * ang) * amp * 0.45, h * (1 - t) + 0.45)))
            o.tube((a, b, a)[k], pts, lambda t: 0.19 * e * (1 - 0.4 * t), 6)
        bas = V((0.15 * math.sin(2.5), 0, 0.45))
        for i in range(11):
            _meche(o, a if i % 2 else b, bas, (p.u(-0.45, 0.45), p.u(-0.3, 0.3), -1), 0.09 * e, p.u(0.45, 0.75))
        for c in (bas, V((0, 0, h + 0.4))):
            tore(acc, c, 0.2 * e, 0.085, (0, 0, 1), 14, 5)
        o.tube(acc, bez((-0.1, 0, h + 0.45), (0, 0, h + 0.95), (0.1, 0, h + 0.45), n=8), 0.05, 5)
    else:  # crête dressée en brosse
        arc = bez((-1.0, 0, 0.0), (0.0, 0, 0.75), (1.0 * L, 0, 0.1), n=12)
        o.tube(b, arc, lambda t: 0.15 * e, 8)
        n = 13 + plus
        for i in range(n):
            t = (i + 0.5) / n
            c, tg = sur(arc, t)
            h = (0.55 + 0.75 * math.sin(math.pi * min(1, t * 1.15))) * p.u(0.85, 1.15)
            d = V((lerp(-0.55, 0.65, t), 0, 1))
            _meche(o, a, c, d, 0.19 * e, h, (0.25, 0, -0.05), 6, 0.5)
            if i % 3 == 1:
                _meche(o, acc, c + V((0, -0.12, 0)), d, 0.09 * e, h * 0.85, (0.2, 0, 0), 5)


def _plume(o, p, vane, tige, marque, base, angle, long, large, y=0.0, oeil=False, crans=0):
    """Plume : rachis et deux vexilles, pointe en haut, inclinée de `angle`."""
    base = V(base)
    R = Matrix.Rotation(angle, 3, "Y")

    def axe(t):
        return base + R @ V((0.16 * long * t * t, y, t * long))

    entailles = [(p.u(0.25, 0.8), p.rng.choice((-1, 1))) for _ in range(crans)]

    def cote_(s):
        def f(u, v_):
            t = 0.16 + 0.84 * u
            w = large * math.sin(math.pi * min(0.99, u * 0.86 + 0.07)) ** 0.6
            for c, sc in entailles:
                if sc == s and abs(u - c) < 0.07:
                    w *= 0.45
            c0 = axe(t)
            return c0 + R @ V((s * w * v_, -0.04 * v_, v_ * 0.28 * long * 0.45 * (1 - u * 0.6)))
        return f
    for s in (-1, 1):
        voile(vane, cote_(s), 10, 2, 0.035)
    o.tube(tige, [axe(i / 8 * 0.97) + R @ V((0, -0.045, 0)) for i in range(9)], lambda t: 0.055 * (1 - 0.8 * t), 5)
    if oeil:
        c = axe(0.74) + R @ V((0.0, -0.08, 0.08))
        disque(o, marque, c, large * 0.58, 0.04, (0, -1, 0), 14)
        disque(o, tige, c + V((0, -0.05, -0.02)), large * 0.29, 0.04, (0, -1, 0), 10)
    else:
        for i, s in ((8, -1), (8, 1), (10, -1), (10, 1)):
            f = cote_(s)
            o.tube(marque, [V(f(i / 12, k)) + V((0, -0.05, 0)) for k in (0.1, 0.55, 0.95)], 0.032, 4)


@organique("plume")
def plume(o, p):
    a, b = A(o, p, "satin"), B(o, p, "satin")
    acc = C(o, p, "satin")
    L, e, v = p.long, p.epais, p.variante
    crans = int(p.detail * 4)
    if v == 1:
        _plume(o, p, a, b, acc, (-0.45, 0, 0), 0.42, 2.2 * L, 0.42 * e, crans=crans)
    elif v == 2:  # trois plumes nouées
        for i, (ang, lg) in enumerate(((-0.55, 1.7), (0.7, 1.55), (0.08, 2.0))):
            _plume(o, p, a if i != 1 else b, b if i != 1 else a, acc, (0, 0, 0), ang, lg * L, 0.3 * e, -0.07 * i, crans=crans // 2)
        for k in range(3):
            tore(acc, (0, -0.07, 0.22 + 0.09 * k), 0.13, 0.05, (0, 0, 1), 10, 4)
        o.tube(acc, bez((0.1, -0.22, 0.25), (0.45, -0.25, 0.2), (0.4, -0.25, -0.25), n=6), 0.035, 5)
    elif v == 3:  # plume à ocelle
        _plume(o, p, a, b, acc, (-0.3, 0, 0), 0.22, 2.15 * L, 0.56 * e, oeil=True)
        for i in range(6 + int(p.detail * 6)):
            s = 1 if i % 2 else -1
            z = (0.3 + 0.07 * i) * L
            _meche(o, a, (-0.28 + 0.03 * i, 0, z), (s, 0, 0.8), 0.03, p.u(0.4, 0.65), (0, 0, -0.15), 4)
    else:  # duvet en panache recourbé
        pts = bez((-0.4, 0, 0), (-0.45, 0, 1.6 * L), (0.55, 0, 1.95 * L), (0.95, 0, 1.15 * L), n=16)
        o.tube(b, pts, lambda t: 0.07 * e * (1 - 0.75 * t), 7)
        n = 13 + int(p.detail * 6)
        for i in range(n):
            c, tg = sur(pts, 0.17 + 0.83 * i / n)
            nrm = V((0, 1, 0)).cross(tg)
            for s in (-1, 1):
                _meche(o, a if (i + s) % 4 else acc, c, nrm * s + tg * 0.75, 0.13 * e,
                       (0.3 + 0.35 * math.sin(math.pi * (i + 1) / (n + 1))), (0, 0, -0.2), 4, 0.35)


@organique("plaque_chitine")
def plaque_chitine(o, p):
    a, b = A(o, p, "brillant"), B(o, p, "satin")
    acc = C(o, p, "satin")
    L, e, v = p.long, p.epais, p.variante

    def arceau(z, w, h, y, bm=None, pointes=True):
        """Segment de cuirasse : bande bombée à bord inférieur festonné."""
        def f(u, t):
            x = (t * 2 - 1) * w
            k = 1 - (t * 2 - 1) ** 2
            return (x, y - 0.45 * e * math.sqrt(max(0, k)), z + h * u - 0.28 * k * (1 - u * 0.4))
        voile(bm or a, f, 3, 10, 0.1 * e)
        o.tube(b, [V(f(0, i / 12)) for i in range(13)], 0.05 * e, 4)
        if pointes:
            for t in (0.02, 0.98):
                q = V(f(0.3, t))
                pointe(o, b, q, ((t - 0.5) * 2, -0.2, -0.45), 0.11, 0.32)

    if v == 1:  # pile de plaques imbriquées
        n = 3 + int(p.detail * 2)
        for i in range(n):
            arceau(i * 0.36 * L, 0.95 * (1 - 0.08 * abs(i - n / 2)), 0.5 * L, -i * 0.04)
            o.boule(acc, (0, -0.46 * e - i * 0.04 - 0.07, i * 0.36 * L + 0.02), 0.08, 0, 1)
    elif v == 2:  # plaque hexagonale carénée à épine
        h = 1.0 * L
        hexa = [(0, 0), (0.85, 0.45 * h), (0.8, 1.45 * h), (0, 2.0 * h), (-0.8, 1.45 * h), (-0.85, 0.45 * h)]
        bombe = lambda x, z: 0.3 * e * max(0, 1 - (x / 0.85) ** 2) * (0.4 + 0.6 * math.sin(math.pi * z / (2 * h)))
        lame(o, b, hexa, 0.12 * e, 0.1)
        lame(o, a, [(x * 0.8, h + (z - h) * 0.8) for x, z in hexa], 0.13 * e, -0.02)
        o.tube(acc, [(0, -0.14 * e - 0.04, 0.3 * h), (0, -0.2 * e - 0.05, h), (0, -0.14 * e - 0.04, 1.7 * h)], 0.06, 5)
        pointe(o, b, (0, -0.15, h), (0, -1, 0.75), 0.2 * e, 0.6 + 0.2 * p.detail, 7)
        for x, z in hexa:
            o.boule(acc, (x * 0.9, -0.02, h + (z - h) * 0.9), 0.07, 0, 2)
        for i in range(int(p.detail * 4)):
            s = -1 if i % 2 else 1
            o.tube(b, [(s * 0.15, -0.13 - 0.03, h + (i - 1.5) * 0.2), (s * 0.52, -0.05 - 0.02, h + (i - 1.5) * 0.27)], 0.025, 4)
    elif v == 3:  # abdomen segmenté qui s'affine
        n = 4 + int(p.detail * 2)
        pts = bez((-0.65, 0, 1.75 * L), (0.25, 0, 1.2 * L), (0.3, 0, 0.0), n=20)
        for i in range(n):
            c, tg = sur(pts, i / n)
            d = sur(pts, (i + 1) / n)[0] - c
            r = 0.62 * e * (1 - 0.6 * i / n)
            o.tube(a, [c, c + d * 0.55, c + d * 1.08], lambda t: r * (0.82 + 0.3 * t) * (1 - 0.35 * t * t * t), 12, 0.75)
            tore(b, c + d * 0.8, r * 0.92, 0.055, tg, 14, 4, 0.75)
            o.boule(acc, c + d * 0.45 + V((0, -r * 0.8, 0)), 0.075, 0, 2)
        c, tg = sur(pts, 1.0)
        pointe(o, b, c - tg * 0.05, tg, 0.16 * e, 0.45)
    else:  # deux éclats croisés
        for s, y, h in ((-1, 0.12, 2.1), (1, -0.12, 1.75)):
            contour = [(-0.2, 0), (0.35, 0.1), (0.5, 0.8), (0.28, 0.95), (0.46, 1.25), (0.05, h), (-0.34, 1.15), (-0.18, 0.95), (-0.42, 0.6)]
            R = Matrix.Rotation(s * 0.55, 3, "Y")
            vs = lame(o, a if s < 0 else b, [(x * e * 1.15, z * L) for x, z in contour], 0.16 * e, y)
            for q in vs:
                q.co = R @ q.co
            o.tube(acc, [R @ V((x, y - 0.19 * e, z * L)) for x, z in ((0.02, 0.15), (0.12, 0.8), (0.04, h * 0.88))], 0.045, 5)
        for k in range(3):
            tore(b if p.detail < 0.5 else acc, (0, 0, 0.22 + 0.09 * k), 0.34, 0.055, (0, 0, 1), 14, 4, 0.7)
        for i in range(int(p.detail * 4)):
            s_ = 1 if i % 2 else -1
            pointe(o, b, (s_ * (0.3 + 0.12 * i), 0, (0.6 + 0.16 * i) * L), (s_, -0.2, 0.6), 0.09, 0.28, 4)


# ------------------------------------------------------------------ ailes
def _aile_chauve(o, p, a, b, acc, racine, s, L, e, n, troue=False, y=0.0):
    """Aile membraneuse : bras, doigts et toile festonnée. s = côté (1 vers la droite)."""
    r0 = V(racine)
    P = lambda x, z, dy=0.0: r0 + V((s * x, y + dy, z))
    poignet = P(0.65, 1.3 * L)
    bouts = [P(1.95, 1.7 * L), P(2.0, 0.75 * L), P(1.55, 0.05), P(0.8, -0.25), P(0.15, -0.1)][5 - n - 1:]
    bouts = [P(1.95, 1.7 * L)] + ([P(2.05, 0.8 * L)] if n >= 3 else []) + [P(1.55, 0.05)] + ([P(0.85, -0.3)] if n >= 4 else []) + [P(0.1, -0.05)]
    for k, (d0, d1) in enumerate(zip(bouts, bouts[1:])):
        def f(u, v_, d0=d0, d1=d1, k=k):
            bord = d0.lerp(d1, v_)
            bord = bord.lerp(poignet, 0.24 * math.sin(math.pi * v_))
            q = poignet.lerp(bord, max(u, 0.03))
            return q + V((0, 0.06 + 0.1 * math.sin(math.pi * v_) * u, 0))
        garde = None
        if troue:
            trou = {(p.rng.randrange(2, 5), p.rng.randrange(1, 4)) for _ in range(2)}
            garde = lambda i, j, t=trou: (i, j) not in t
        voile(a, f, 6, 5, 0.04, garde)
    o.tube(b, [P(0, 0), P(0.25, 0.8 * L), poignet], lambda t: e * (0.17 - 0.05 * t), 8)
    for i, q in enumerate(bouts[:-1]):
        o.tube(b, [poignet, poignet.lerp(q, 0.5) + V((0, 0, 0.1 if i == 0 else 0.04)), q], lambda t: e * (0.1 - 0.08 * t), 6)
        pointe(o, acc, q, q - poignet, 0.05 * e, 0.18, 4)
    pointe(o, acc, poignet, (-s * 0.3, -0.2, 1), 0.11 * e, 0.45)
    o.boule(b, poignet, 0.13 * e, 0, 2)


@organique("aile_membrane")
def aile_membrane(o, p):
    a, b = A(o, p, "satin"), B(o, p, "satin")
    acc = C(o, p, "brillant")
    L, e, v = p.long, p.epais, p.variante
    if v == 1:  # aile de chauve-souris
        _aile_chauve(o, p, a, b, acc, (-1.0, 0, 0), 1, L, e, 3)
        for i in range(int(p.detail * 5)):
            o.boule(acc, (-0.94 + 0.09 * i, -0.13 * e, (0.22 + 0.2 * i) * L), 0.05, 0, 1)
    elif v == 2:  # aile de dragon à quatre doigts et nervures
        _aile_chauve(o, p, a, b, acc, (-1.0, 0, 0), 1, L * 1.1, e * 1.35, 4)
        for i in range(3):
            pointe(o, acc, (-0.92 + 0.1 * i, -0.05, 0.3 + 0.3 * i), (-1, -0.1, 0.35), 0.09, 0.3 + 0.1 * p.detail)
    elif v == 3:  # paire d'ailes dressées
        for s in (-1, 1):
            _aile_chauve(o, p, a, b, acc, (s * 0.12, 0, 0), s, L * 1.15, e * 0.85, 2)
        o.boule(b, (0, -0.05, -0.02), (0.28 * e, 0.22, 0.34), 0.08, 3)
        for i in range(int(p.detail * 4)):
            for s in (-1, 1):
                o.boule(acc, (s * (0.22 + 0.11 * i), -0.1, (0.3 + 0.25 * i) * L * 1.15), 0.055, 0, 1)
    else:  # aile en lambeaux
        _aile_chauve(o, p, a, b, acc, (-1.0, 0, 0), 1, L, e, 3, troue=True)
        for i in range(3 + int(p.detail * 3)):
            x = -0.7 + 0.35 * i
            _meche(o, a, (x, 0.05, 0.15 + 0.05 * i), (p.u(-0.3, 0.3), 0, -1), 0.09, p.u(0.3, 0.7))
        o.boule(b, (-1.0, 0, 0.0), 0.22 * e, 0.3, 2, p.u(0, 9))


def _aile_ins(o, p, memb, nerv, base, angle, long, large, y=0.0, forme_="ovale", nv=4):
    """Aile d'insecte partant de `base` dans la direction `angle` (0 = à droite, pi/2 = en haut)."""
    base = V(base)
    d = V((math.cos(angle), 0, math.sin(angle)))
    n = V((-d.z, 0, d.x))
    if n.z < 0:
        n = -n

    def pt(t, k):  # k de -1 (bord arrière) à 1 (bord d'attaque)
        w = large * math.sin(math.pi * min(0.985, t * 0.93 + 0.035)) ** 0.7
        if forme_ == "large":
            w *= 0.35 + 0.9 * t
        return base + d * t * long + n * (k * w + 0.12 * large * math.sin(math.pi * t)) + V((0, y, 0))
    voile(memb, lambda u, v_: pt(u, v_ * 2 - 1), 10, 3, 0.03)
    o.tube(nerv, [pt(i / 10, 1) for i in range(11)] + [pt(i / 10, -1) for i in range(9, -1, -1)], 0.033, 4)
    devant = V((0, -0.04, 0))
    for k in (0.45, -0.1, -0.6)[:nv - 1]:
        o.tube(nerv, [pt(t, k * min(1, t * 2.2)) + devant for t in (0.0, 0.25, 0.5, 0.72, 0.93)], lambda t: 0.028 * (1 - 0.6 * t), 4)
    for i in range(1 + int(p.detail * (2 if nv < 4 else 3))):
        t = 0.3 + 0.17 * i
        o.tube(nerv, [pt(t - 0.06, -0.95) + devant, pt(t, -0.1) + devant, pt(t + 0.05, 0.95) + devant], 0.018, 3)
    return pt


@organique("aile_insecte")
def aile_insecte(o, p):
    memb, nerv = A(o, p, "gelee"), B(o, p, "satin", k=0.7)
    acc = C(o, p, "satin")
    L, e, v = p.long, p.epais, p.variante
    if v == 1:  # une grande aile de libellule
        pt = _aile_ins(o, p, memb, nerv, (-0.8, 0, 0), 0.75, 2.4 * L, 0.42 * e)
        disque(o, acc, pt(0.8, 0.55) + V((0, -0.03, 0)), 0.13 * e, 0.03, (0, -1, 0), 8)
        o.boule(nerv, (-0.83, 0, -0.03), 0.16 * e, 0.15, 2)
    elif v == 2:  # paire d'ailes de mouche
        for s in (-1, 1):
            pt = _aile_ins(o, p, memb, nerv, (s * 0.1, 0, 0), math.pi / 2 - s * 0.62, 1.9 * L, 0.45 * e, forme_="large", nv=4)
            disque(o, acc, pt(0.5, 0.45) + V((0, -0.03, 0)), 0.09, 0.03, (0, -1, 0), 8)
        o.boule(nerv, (0, -0.05, 0), (0.26 * e, 0.22, 0.3), 0.05, 3)
    elif v == 3:  # aile de papillon à ocelles
        ailes = A(o, p)
        h = _aile_ins(o, p, ailes, nerv, (-0.75, 0, 0.55), 0.65, 2.05 * L, 0.68 * e, forme_="large")
        bas = _aile_ins(o, p, ailes, nerv, (-0.75, 0.06, 0.5), -0.55, 1.35 * L, 0.55 * e, forme_="large")
        for q, r_ in ((h(0.68, 0.0), 0.3), (bas(0.66, 0.0), 0.22)):
            disque(o, acc, q + V((0, -0.07, 0)), r_ * e, 0.04, (0, -1, 0), 14)
            disque(o, nerv, q + V((0, -0.12, 0)), r_ * 0.5 * e, 0.03, (0, -1, 0), 10)
        for i in range(3 + int(p.detail * 3)):
            disque(o, acc, h(0.9, -0.6 + 0.24 * i) + V((0, -0.07, 0)), 0.065, 0.02, (0, -1, 0), 6)
        o.tube(nerv, [(-0.8, 0, 0.1), (-0.75, -0.08, 0.55), (-0.82, 0, 0.95)], lambda t: 0.12 * e * math.sin(0.2 + 2.7 * t) + 0.02, 7)
    else:  # quatre ailes en croix
        for s in (-1, 1):
            _aile_ins(o, p, memb, nerv, (s * 0.08, 0, 1.0), math.pi / 2 - s * 1.12, 1.55 * L, 0.27 * e, nv=2)
            _aile_ins(o, p, memb, nerv, (s * 0.08, 0.05, 0.85), math.pi / 2 - s * 2.05, 1.3 * L, 0.24 * e, nv=2)
        o.tube(acc, [(0, -0.05, 1.3), (0, -0.08, 0.9), (0, -0.05, -0.2)], lambda t: 0.17 * e * (1 - 0.75 * t), 9)
        o.boule(nerv, (0, -0.05, 1.42), 0.2 * e, 0, 2)


# ------------------------------------------------------------------ organes
def _oeil(o, p, blanc, iris, noir, c, r, fente=False, regard=(0.15, -1, 0.12)):
    c, d = V(c), V(regard).normalized()
    o.boule(blanc, c, r, 0, 3 if r > 0.55 else 2)
    q = V((0, -1, 0)).rotation_difference(d)
    P = lambda x, z, av: c + q @ V((x * r, -av * r, z * r))
    disque(o, iris, c + d * r * 0.82, r * 0.6, r * 0.27, d, 12)
    pup = o.boule(noir, (0, 0, 0), 1.0, 0, 2)
    for v_ in pup:
        x, y, z = v_.co
        v_.co = P(x * (0.1 if fente else 0.27), z * (0.48 if fente else 0.27), 1.1 + (-y) * 0.06)
    o.boule(A(o, p) if p.lueur else blanc, P(-0.18, 0.2, 1.17), r * 0.085, 0, 1)


@organique("oeil")
def oeil(o, p):
    blanc = o.bm("A", teinte(p.c[0], 1.55), "brillant")
    iris, noir = C(o, p, "brillant"), D(o, p, "brillant", k=0.22)
    chair = B(o, p, "satin")
    L, e, v = p.long, p.epais, p.variante
    veines = 3 + int(p.detail * 4)
    if v == 1:  # œil arraché avec son nerf
        _oeil(o, p, blanc, iris, noir, (0, 0, 1.1), 0.8 * e)
        o.tube(chair, bez((0.15, 0.55 * e, 0.8), (0.3, 0.35, -0.1), (-0.5, 0, 0.25), (-0.95 * L, 0, -0.1), n=12),
               lambda t: 0.24 * e * (1 - 0.6 * t), 9)
        for i in range(veines):
            a_ = math.radians(150 + 250 * i / veines)
            pts = []
            for k in range(4):
                th = 1.45 - 0.29 * k
                q = V((math.cos(a_ + 0.13 * (k % 2)) * math.sin(th), -math.cos(th), math.sin(a_ + 0.13 * (k % 2)) * math.sin(th)))
                pts.append(V((0, 0, 1.1)) + q * 0.81 * e)
            o.tube(chair, pts, lambda t: 0.028 * (1 - 0.75 * t), 4)
    elif v == 2:  # grappe de trois yeux d'araignée
        for x, z, r_ in ((-0.48, 0.55, 0.48), (0.5, 0.52, 0.4), (0.05, 1.28, 0.6)):
            _oeil(o, p, blanc, iris, noir, (x, 0, z * L), r_ * e, regard=(x * 0.3, -1, 0.1))
        o.boule(chair, (0, 0.32, 0.72 * L), (0.82, 0.3, 0.72 * L), 0.14, 2, p.u(0, 9))
        for i in range(veines):
            x = p.u(-0.7, 0.7)
            _meche(o, chair, (x, 0.2, 0.25), (x, 0, -1), 0.08, p.u(0.25, 0.55))
    elif v == 3:  # œil reptilien entre ses paupières
        r = 0.72 * e
        _oeil(o, p, blanc, iris, noir, (0, 0, 0.9), r, True, (0, -1, 0.05))
        for s in (-1, 1):
            bord = bez((-1.2 * L, 0, 0.9), (-0.5, -r * 1.25, 0.9 + s * r * 1.05), (0.5, -r * 1.25, 0.9 + s * r * 1.05), (1.2 * L, 0, 0.9), n=14)
            o.tube(chair, bord, lambda t: 0.08 + 0.2 * e * math.sin(math.pi * t), 9)
            for i in range(3 + int(p.detail * 4)):
                c, tg = sur(bord, (i + 1) / (4 + int(p.detail * 4)))
                pointe(o, chair, c + V((0, -0.02, s * 0.15)), (c.x * 0.3, -0.15, s), 0.09, 0.28)
    else:  # œil à facettes d'insecte sur son pédoncule
        yeux = o.bm("C", teinte(p.c[2], 1.0), "lueur" if p.lueur else "brillant")
        facettes = o.bm("A", teinte(p.c[0], 1.0), "brillant")
        o.boule(yeux, (0.05, 0, 1.25 * L), (0.78 * e, 0.66 * e, 0.88), 0, 3)
        n = 30 + int(p.detail * 14)
        for i in range(n):
            z = 1 - 2 * (i + 0.5) / n
            a_ = i * 2.39996
            q = V((math.cos(a_) * math.sqrt(1 - z * z), math.sin(a_) * math.sqrt(1 - z * z), z))
            if q.y < 0.35:
                pos = V((0.05 + q.x * 0.78 * e, q.y * 0.66 * e, 1.25 * L + q.z * 0.88))
                nrm = V((q.x / (0.78 * e), q.y / (0.66 * e), q.z / 0.88))
                disque(o, facettes, pos, 0.12, 0.045, nrm, 6)
        o.tube(chair, [(-0.6, 0.2, -0.1), (-0.35, 0.1, 0.45), (0, 0.05, 0.75 * L)], lambda t: 0.2 * e + 0.16 * t * t, 10)
        tore(chair, (0.02, 0.1, 0.58 * L), 0.42 * e, 0.1, (0.25, 0, 1), 16, 6)


@organique("coeur")
def coeur(o, p):
    a, b = A(o, p, "satin"), B(o, p, "satin")
    acc = C(o, p, "brillant")
    L, e, v = p.long, p.epais, p.variante

    def corps(bm, c, k, lisse_=True, sub=3, bosse=0.0):
        vs = o.boule(bm, (0, 0, 0), 1.0, bosse, sub, p.u(0, 9))
        for q in vs:
            x, y, z = q.co
            pince_ = 1 - 0.74 * max(0, -z) ** 1.2
            creux = 1 - 0.42 * max(0, z) * math.exp(-(x * x) * 14)
            q.co = V(c) + V((x * 0.82 * e * pince_ - 0.18 * max(0, -z) ** 2, y * 0.6 * e * pince_, z * 0.85 * L * creux)) * k

    def aorte(bm, base, bout, r, vers):
        pts = bez(base, (base[0], base[1], bout[2] + 0.2), bout, n=8)
        o.tube(bm, pts, lambda t: r * (1 - 0.15 * t), 8, bouts=False)
        tg = (pts[-1] - pts[-2]).normalized()
        tore(vers, pts[-1], r * 0.85, r * 0.26, tg, 10, 4)

    if v == 1:  # cœur anatomique
        corps(a, (0, 0, 0.9), 1.0)
        aorte(b, (0.05, 0, 1.45), (-0.75, 0, 1.95 * L), 0.22 * e, b)
        aorte(b, (0.2, 0.05, 1.45), (0.65, 0, 2.15 * L), 0.19 * e, b)
        o.tube(b, [(-0.45, 0.05, 1.3), (-0.55, 0.05, 1.9)], 0.13 * e, 10)
        for s in (0, 1):
            pts = [V((0.05, -0.58 * e, 1.45)), V((-0.12, -0.63 * e, 1.05)), V((0.02 + s * 0.25, -0.55 * e, 0.62)), V((-0.2 + s * 0.3, -0.32 * e, 0.28))]
            o.tube(acc, pts, lambda t: 0.06 * (1 - 0.7 * t), 5)
        for i in range(int(p.detail * 4)):
            s = -1 if i % 2 else 1
            z = 1.25 - 0.17 * i
            o.tube(acc, [(-0.06, -0.62 * e, z), (s * 0.25, -0.58 * e, z - 0.04), (s * 0.45, -0.47 * e, z + 0.05)], lambda t: 0.035 * (1 - 0.7 * t), 4)
    elif v == 2:  # cœur pétrifié à facettes, fendu de veines
        pierre = o.bm("A", p.c[0], p.fini or "brillant", False)
        avant = len(pierre.verts)
        corps(pierre, (0, 0, 0.85), 1.05, False, 2, 0.06)
        pierre.verts.ensure_lookup_table()
        for q in list(pierre.verts)[avant:]:
            q.co.x *= 0.82
            q.co.z = 0.85 + (q.co.z - 0.85) * 1.18
        for q in ((0.05, 0, 1.55), (-0.45, 0, 1.4)):
            o.cristal(b, q, (q[0], 0, 1), 0.2 * e, 0.65 * L, 6, 0.4)
        for x, z, dx in ((0.5, 1.45, 0.8), (-0.62, 1.05, -1.0), (0.66, 0.8, 1.0), (-0.3, 0.3, -0.8), (0.35, 0.45, 0.8), (-0.2, 1.6, -0.3)):
            o.cristal(b, (x * e * 0.9, -0.1, z), (dx, -0.25, 0.7), 0.1, p.u(0.35, 0.55), 5, 0.5)
        fentes = [[(0.1, 1.55), (-0.1, 1.2), (0.12, 0.95), (-0.08, 0.6), (-0.15, 0.25)], [(-0.1, 1.2), (-0.45, 1.05), (-0.6, 0.8)],
                  [(0.12, 0.95), (0.45, 1.05), (0.62, 1.3)], [(-0.08, 0.6), (0.3, 0.55), (0.42, 0.35)]]
        for i, f in enumerate(fentes[:2 + int(p.detail * 2.4)]):
            o.tube(acc, [(x * e, -0.63 * e * math.sqrt(max(0.12, 1 - (x / 0.85) ** 2 - ((z - 0.85) / 1.0) ** 2)), 0.85 + (z - 0.85) * L) for x, z in f],
                   0.045, 4)
    elif v == 3:  # cœur allongé aux nombreux vaisseaux
        corps(a, (0, 0, 0.8), 0.85, True, 3, 0.05)
        n = 4 + int(p.detail * 1.9)
        for i in range(n):
            x = lerp(-0.45, 0.45, i / (n - 1))
            aorte(b, (x * 0.6, 0, 1.3), (x * 2.0, (i % 2) * 0.15, (1.9 + 0.35 * (i % 2)) * L), 0.12 * e, acc)
        for z in (0.95, 0.65):
            w = (1 - 0.62 * max(0, -(z - 0.8) / 0.72) ** 1.3) * 0.72
            tore(acc, (-0.02, 0, z), w * e, 0.055, (0.3, 0, 1), 16, 4, 0.73)
    else:  # deux cœurs jumelés
        corps(a, (-0.52 * e, 0, 0.75), 0.82)
        corps(a, (0.55 * e, -0.15, 1.05), 0.62, True, 3)
        o.tube(b, bez((-0.45, 0, 1.3), (-0.3, 0, 2.3 * L), (0.6, -0.1, 2.0 * L), (0.55, -0.15, 1.5), n=12), lambda t: 0.17 * e, 9)
        aorte(b, (-0.7, 0, 1.3), (-1.3, 0, 1.75), 0.15 * e, acc)
        aorte(b, (0.75, -0.1, 1.5), (1.25, -0.1, 1.9), 0.11 * e, acc)
        o.tube(acc, [(-0.4, -0.55 * e, 1.25), (-0.62, -0.57 * e, 0.8), (-0.55, -0.4 * e, 0.25)], lambda t: 0.055 * (1 - 0.7 * t), 5)
        for i in range(int(p.detail * 4)):
            x, z = (0.25 + 0.16 * i) * e, 1.3 - 0.12 * i
            o.tube(acc, [(x, -0.55 * e, z), (x + 0.12, -0.55 * e, z - 0.1), (x + 0.12, -0.5 * e, z - 0.26)], lambda t: 0.035 * (1 - 0.6 * t), 4)


@organique("glande")
def glande(o, p):
    a, b = A(o, p, "gelee"), B(o, p, "satin")
    acc = C(o, p, "brillant")
    L, e, v = p.long, p.epais, p.variante
    if v == 1:  # sac bosselé et son canal
        o.boule(a, (0, 0, 0.75), (0.78 * e, 0.65 * e, 0.72), 0.12, 3, p.u(0, 9))
        pts = bez((0.2, 0, 1.35), (0.35, 0, 1.75 * L), (0.95, 0, 1.65 * L), n=8)
        o.tube(b, pts, lambda t: 0.2 * e * (1 - 0.45 * t), 9)
        tore(b, pts[-1], 0.11 * e, 0.05, pts[-1] - pts[-2], 10, 5)
        tore(b, (0.18, 0, 1.38), 0.24 * e, 0.075, (0.2, 0, 1), 12, 5)
        for i in range(4 + int(p.detail * 5)):
            x, z = p.u(-0.45, 0.45), p.u(0.35, 1.1)
            o.boule(acc, (x * e, -0.6 * e * math.sqrt(max(0.2, 1 - x * x * 2 - (z - 0.75) ** 2 * 2)), z), p.u(0.07, 0.14), 0, 2)
    elif v == 2:  # grappe de lobules
        n = 9 + int(p.detail * 5)
        for i in range(n):
            t = i / (n - 1)
            a_ = i * 2.39996
            r = 0.62 * math.sin(math.pi * (0.12 + 0.78 * t))
            c = V((math.cos(a_) * r, math.sin(a_) * r * 0.7, 1.55 * L * t))
            o.boule(a if i % 4 else acc, c, 0.31 * e * (0.8 + 0.35 * math.sin(math.pi * t)), 0.04, 2 if i % 7 else 3, i)
        o.tube(b, [(0, 0, 0.1), (0.05, 0, 1.55 * L), (0.35, 0, 1.95 * L)], lambda t: 0.14 * e, 8)
    elif v == 3:  # glande en haricot, striée
        pts = bez((-0.55, 0, 0.1), (-1.0 * L, 0, 1.35), (0.0, 0, 2.05 * L), (0.75, 0, 1.45), n=12)
        ray = lambda t: 0.52 * e * math.sin(math.pi * (0.1 + 0.8 * t)) ** 0.7
        o.tube(a, pts, ray, 12, 0.75)
        for i in range(3 + int(p.detail * 2)):
            t = 0.15 + 0.7 * i / (2 + int(p.detail * 2))
            c, tg = sur(pts, t)
            tore(acc, c, ray(t) * 0.89, 0.04, tg, 16, 4, 0.78)
        c, tg = sur(pts, 0.5)
        dedans = V((tg.z, 0, -tg.x))
        hile = c + dedans * ray(0.5) * 0.8
        for dz in (-0.12, 0.12):
            o.tube(b, bez(hile + V((0, 0, dz)), hile + V((0.45, 0, dz)), hile + V((0.55, 0, dz * 4 - 0.4)), n=8), lambda t: 0.1 * e * (1 - 0.4 * t), 7)
        o.boule(b, hile, 0.2 * e, 0.1, 2)
    else:  # glande qui perle
        o.tour(a, [(0, 0.45), (0.5 * e, 0.55), (0.75 * e, 0.95), (0.62 * e, 1.4), (0.3 * e, 1.7 * L), (0.14, 1.95 * L), (0, 2.0 * L)], 14)
        tore(b, (0, 0, 1.68 * L), 0.33 * e, 0.09, (0, 0, 1), 14, 6)
        for k in range(3 + int(p.detail * 3)):
            a_ = -math.pi / 2 + (k - 1.5) * 0.55
            o.tube(b, [(math.cos(a_) * r_ * e, math.sin(a_) * r_ * e, z) for r_, z in ((0.34, 1.68 * L), (0.66, 1.3), (0.77, 0.95), (0.55, 0.62))],
                   lambda t: 0.055 * (1 - 0.7 * t), 5)
        goutte(o, acc, (0, 0, 0.15), 0.21)
        o.tube(acc, [(0, 0, 0.5), (0, 0, 0.3)], 0.05, 6)


@organique("poche_venin")
def poche_venin(o, p):
    sac, lien = A(o, p, "gelee"), B(o, p, "mat")
    venin = C(o, p, "gelee", k=1.0)
    L, e, v = p.long, p.epais, p.variante
    goutte_n = 1 + int(p.detail * 3)

    def bulbe(cx, cz, k, col=None):
        o.tour(col or sac, [(0, cz - 0.62 * k), (0.48 * k * e, cz - 0.52 * k), (0.72 * k * e, cz - 0.08 * k), (0.6 * k * e, cz + 0.32 * k),
                            (0.28 * k * e, cz + 0.6 * k * L), (0.14 * k, cz + 0.82 * k * L), (0, cz + 0.84 * k * L)], 14, (cx, 0, 0))

    def noeud(cx, z, r):
        for i in range(2):
            tore(lien, (cx, 0, z + i * 0.09), r, 0.055, (0, 0, 1), 12, 5)
        for s in (-1, 1):
            o.tube(lien, bez((cx, -r, z + 0.05), (cx + s * 0.3, -r - 0.15, z + 0.15), (cx + s * 0.38, -r - 0.1, z - 0.3), n=5), 0.042, 5)

    if v == 1:  # poche nouée qui goutte
        bulbe(0, 0.95, 1.0)
        noeud(0, 0.95 + 0.63 * L, 0.21)
        disque(o, venin, (0, -0.68 * e, 0.8), 0.33 * e, 0.1)
        for i in range(goutte_n):
            goutte(o, venin, (0.1 + 0.3 * i, -0.3, 0.02 - 0.0 * i), 0.14 - 0.025 * i)
    elif v == 2:  # poches jumelles et crochet
        for x, z, k in ((-0.72, 0.8, 0.9), (0.72, 0.68, 0.76)):
            vs = o.tour(sac, [(0, z - 0.85 * k), (0.42 * k * e, z - 0.72 * k), (0.6 * k * e, z - 0.25 * k), (0.46 * k * e, z + 0.22 * k),
                              (0.2 * k * e, z + 0.52 * k * L), (0.12 * k, z + 0.72 * k * L), (0, z + 0.74 * k * L)], 14, (x, 0, 0))
            noeud(x, z + k * 0.56 * L, 0.18 * k)
        o.tube(lien, bez((-0.72, 0, 0.8 + 0.68 * L), (-0.4, 0, 0.8 + 1.8 * L), (0.4, 0, 0.7 + 1.7 * L), (0.72, 0, 0.68 + 0.58 * L), n=12), lambda t: 0.09 * e, 7)
        pointe(o, venin, (0, -0.05, 0.75 + 1.3 * L), (0.1, -0.2, -1), 0.17, 0.9)
        for i in range(1 + int(p.detail * 2.4)):
            goutte(o, venin, (0.1 - 0.2 * i, -0.2, 0.2 + 0.05 * i), 0.12 - 0.02 * i)
    elif v == 3:  # ampoule veinée
        bulbe(0, 0.8, 1.05)
        for k in range(5 + int(p.detail * 3)):
            a_ = k / (5 + int(p.detail * 3)) * TAU
            o.tube(lien, [(math.cos(a_ + w) * r_ * 1.08 * e, math.sin(a_ + w) * r_ * 1.08 * e, z)
                          for r_, z, w in ((0.15, 0.8 + 0.86 * L, 0), (0.3, 0.8 + 0.62 * L, 0.1), (0.64, 1.14, -0.05), (0.76, 0.72, 0.18), (0.55, 0.3, 0.05))],
                   lambda t: 0.055 * (1 - 0.75 * t), 4)
        tore(venin, (0, 0, 0.8 + 0.86 * L), 0.15, 0.08, (0, 0, 1), 12, 6)
        goutte(o, venin, (0, 0, 0.8 + 1.2 * L), 0.13, (0, 0, -1))
    else:  # poche posée dans sa flaque
        vs = o.tour(venin, [(1.05 * L, 0), (0.95 * L, 0.07), (0.5, 0.11), (0, 0.12)], 16)
        for q in vs:
            k = 1 + 0.22 * math.sin(math.atan2(q.co.y, q.co.x) * 5 + 1)
            q.co = V((q.co.x * k, q.co.y * k * 0.75, q.co.z))
        pts = bez((-0.35, 0, 0.55), (0.45, 0, 0.6), (0.55, 0, 1.3 * L), (-0.15, 0, 1.75 * L), n=12)
        o.tube(sac, pts, lambda t: 0.62 * e * math.sin(math.pi * (0.16 + 0.72 * t)) ** 1.6 + 0.05, 14)
        c, tg = sur(pts, 0.92)
        noeud_c = c
        tore(lien, noeud_c, 0.19, 0.075, tg, 12, 5)
        for i in range(goutte_n + 1):
            goutte(o, venin, (-0.7 + 0.45 * i, -0.65, 0.2), 0.1)


@organique("langue")
def langue(o, p):
    a, b = A(o, p, "brillant"), B(o, p, "satin")
    acc = C(o, p, "brillant")
    L, e, v = p.long, p.epais, p.variante

    def racine(c, r):
        o.boule(b, c, (r, r * 0.85, r * 0.7), 0.2, 3, p.u(0, 9))

    if v == 1:  # langue fourchue de serpent
        pts = bez((-0.7, 0, 0), (0.45, 0, 0.2), (-0.55, 0, 0.95 * L), (0.0, 0, 1.45 * L), n=14)
        o.tube(a, pts, lambda t: 0.25 * e * (1 - 0.35 * t), 9, 0.55)
        bout = pts[-1]
        for s in (-1, 1):
            q = bez(bout - V((0, 0, 0.08)), bout + V((s * 0.25, 0, 0.35 * L)), bout + V((s * 0.75, 0, 0.6 * L)), n=8)
            o.tube(a, q, lambda t: 0.15 * e * (1 - t) + 0.008, 8, 0.55)
        o.tube(acc, [q + V((0, -0.14 * e * (1 - 0.3 * i / 14), 0)) for i, q in enumerate(pts)][1:], lambda t: 0.035, 4)
        racine((-0.72, 0, -0.02), 0.4 * e)
        for i in range(int(p.detail * 7)):
            c, tg = sur(pts, 0.2 + 0.11 * i)
            o.boule(b, c + V((0.1 * e * (-1) ** i, -0.17 * e, 0)), 0.04, 0, 1)
    elif v == 2:  # grosse langue pendante à bout retroussé
        pts = bez((-0.35, 0.25, 1.9 * L), (0.0, -0.2, 0.9 * L), (-0.25, -0.35, -0.2), (0.85, -0.45, 0.35), n=16)
        ray = lambda t: e * (0.27 + 0.15 * math.sin(math.pi * t) - 0.3 * t ** 5)
        o.tube(a, pts, ray, 12, 0.45)
        o.tube(acc, [q + V((0.0, -ray(i / 16) * 0.82 - 0.02, 0)) for i, q in enumerate(pts)][1:14], lambda t: 0.042, 5)
        racine((-0.38, 0.25, 1.93 * L), 0.34 * e)
        for i in range(int(p.detail * 5)):
            c, tg = sur(pts, p.u(0.2, 0.75))
            o.boule(b, c + V((p.u(-0.25, 0.25), -0.2 * e, 0)), 0.06, 0, 2)
    elif v == 3:  # langue de crapaud à massue gluante
        pts = bez((-0.95, 0, 0.0), (-0.15, 0, 0.15), (-1.0, 0, 1.55), (0.45 * L, 0, 1.45 * L), n=18)
        o.tube(a, pts, lambda t: 0.16 * e + 0.05 * (1 - t), 9, 0.7)
        c, tg = sur(pts, 1.0)
        o.boule(acc, c + tg * 0.3, (0.46 * e, 0.4 * e, 0.4 * e), 0.14, 3, p.u(0, 9))
        for i in range(2 + int(p.detail * 3)):
            x = 0.15 * i - 0.1
            goutte(o, acc, c + V((x, -0.1, -0.55 - 0.2 * (i % 2))), 0.08)
        racine((-0.95, 0, -0.02), 0.38 * e)
    else:  # langue râpeuse hérissée
        pts = bez((-0.8, 0, 0), (-0.6, 0, 1.45 * L), (0.55, 0, 1.6 * L), (0.95, 0, 0.95 * L), n=14)
        ray = lambda t: e * 0.42 * (1 - 0.8 * t ** 2.5)
        o.tube(a, pts, ray, 10, 0.55)
        n = 6 + int(p.detail * 4)
        for i in range(n):
            t = 0.12 + 0.75 * i / n
            c, tg = sur(pts, t)
            nrm = V((-tg.z, 0, tg.x))
            if nrm.z < 0:
                nrm = -nrm
            for s in (-1, 1):
                pointe(o, acc, c + nrm * ray(t) * 0.75 + V((0, s * ray(t) * 0.3, 0)), nrm - tg * 0.7 + V((0, s * 0.5, 0)), 0.065 * e, 0.3, 5)
        racine((-0.8, 0, -0.02), 0.46 * e)


def _tentacule(o, p, chair, vent, pts, r, n, cote_=1, barbes=None):
    ray = lambda t: r * (1 - t) ** 0.85 + 0.025
    o.tube(chair, pts, ray, 8)
    for i in range(n):
        t = 0.05 + 0.82 * i / n
        c, tg = sur(pts, t)
        nrm = V((-tg.z, 0, tg.x)) * cote_
        d = (nrm * 0.65 + V((0, -0.75, 0))).normalized()
        q = c + d * ray(t) * 0.97
        tore(vent, q, ray(t) * 0.36, ray(t) * 0.14, d, 7, 4)
        if barbes is not None and i % 2 == 0:
            pointe(o, barbes, c - nrm * ray(t) * 0.8, -nrm + tg * 0.6, ray(t) * 0.3, ray(t) * 1.2 + 0.05, 5)


@organique("tentacule")
def tentacule(o, p):
    a, b = A(o, p, "brillant"), B(o, p, "satin")
    acc = C(o, p, "satin")
    L, e, v = p.long, p.epais, p.variante
    n = 7 + int(p.detail * 4)

    def moignon(c, r):
        o.boule(b, c, (r, r, r * 0.6), 0.12, 3, p.u(0, 9))

    if v == 1:  # tentacule enroulé au bout
        pts = bez((-0.8, 0, 0), (-0.65, 0, 1.9 * L), (0.9, 0, 2.2 * L), (0.95, 0, 1.1 * L), n=14)
        c0 = V((0.55, 0, 1.1 * L))
        pts += [c0 + V((math.cos(a_) * R, 0, math.sin(a_) * R)) for a_, R in
                ((-0.7, 0.39), (-1.5, 0.36), (-2.4, 0.32), (-3.3, 0.26), (-4.2, 0.2), (-5.0, 0.13))]
        _tentacule(o, p, a, acc, pts, 0.34 * e, n + 1, 1)
        moignon((-0.8, 0, 0), 0.4 * e)
    elif v == 2:  # ondulation en S
        pts = bez((-0.75, 0, 0), (1.55, 0, 0.45), (-1.55, 0, 1.45 * L), (0.75, 0, 2.0 * L), n=20)
        _tentacule(o, p, a, acc, pts, 0.36 * e, n, -1)
        moignon((-0.75, 0, -0.02), 0.44 * e)
    elif v == 3:  # trois tentacules partant d'un même pied
        for i, (bout, ctl) in enumerate((((-1.25, 1.3), (-0.2, 1.3)), ((0.15, 2.0), (-0.45, 1.2)), ((1.25, 1.1), (0.4, 1.6)))):
            pts = bez((i * 0.1 - 0.1, 0.05 * i, 0.1), (ctl[0], 0, ctl[1] * L), (bout[0] * 0.9, 0, (bout[1] + 0.55) * L), (bout[0], 0, bout[1] * L), n=12)
            _tentacule(o, p, a, acc, pts, 0.24 * e, 4 + int(p.detail * 2), 1 if i == 2 else -1)
        o.boule(b, (0, 0, 0.05), (0.55 * e, 0.45, 0.35), 0.15, 2, p.u(0, 9))
    else:  # spirale barbelée
        pts = []
        for i in range(27):
            t = i / 26
            ang = -math.pi / 2 + t * TAU * 1.45
            R = lerp(1.0, 0.2, t)
            pts.append(V((R * math.cos(ang) * L, 0, 1.0 + R * math.sin(ang))))
        _tentacule(o, p, a, acc, pts, 0.28 * e, n, 1, barbes=b)
        moignon(pts[0], 0.33 * e)


# ------------------------------------------------------------------ oeufs et gelées
def _oeuf_profil(cz, r, h):
    return [(0, cz), (r * 0.6, cz + h * 0.06), (r * 0.93, cz + h * 0.22), (r, cz + h * 0.42), (r * 0.86, cz + h * 0.66),
            (r * 0.58, cz + h * 0.87), (r * 0.28, cz + h * 0.97), (0, cz + h)]


def _r_oeuf(t, r):
    """Rayon de l'œuf à la hauteur relative t."""
    pts = [(0, 0), (0.06, 0.6), (0.22, 0.93), (0.42, 1.0), (0.66, 0.86), (0.87, 0.58), (0.97, 0.28), (1.0, 0)]
    for (a, ra), (b, rb) in zip(pts, pts[1:]):
        if t <= b:
            return lerp(ra, rb, (t - a) / (b - a)) * r
    return 0


def _taches(o, p, bm, c, r, h, n, taille, cotes=8):
    for _ in range(n):
        t, ang = p.u(0.2, 0.82), -math.pi / 2 + p.u(-1.3, 1.3)
        rr = _r_oeuf(t, r)
        pos = V(c) + V((math.cos(ang) * rr, math.sin(ang) * rr, t * h))
        disque(o, bm, pos - V((math.cos(ang), math.sin(ang), 0)) * 0.025, p.u(0.5, 1.3) * taille, 0.045,
               (math.cos(ang), math.sin(ang), (t - 0.42) * 1.2), cotes)


@organique("oeuf")
def oeuf(o, p):
    coq, nid = A(o, p, "satin"), B(o, p, "mat")
    acc = C(o, p, "satin")
    L, e, v = p.long, p.epais, p.variante
    r, h = 0.62 * e, 1.6 * L

    def brindilles(R, z):
        for i in range(10 + int(p.detail * 5)):
            a0 = p.u(0, TAU)
            pts = [V((math.cos(a0 + k * 0.45) * R * p.u(0.92, 1.1), math.sin(a0 + k * 0.45) * R * p.u(0.92, 1.1), z + p.u(-0.1, 0.12))) for k in range(5)]
            o.tube(nid, pts, lambda t: 0.055 * (1 - 0.5 * t), 4)
        tore(nid, (0, 0, z - 0.03), R * 0.97, 0.12, (0, 0, 1), 20, 5)

    if v == 1:  # œuf moucheté dans son nid
        o.tour(coq, _oeuf_profil(0.1, r, h), 18)
        _taches(o, p, acc, (0, 0, 0.1), r, h, 7 + int(p.detail * 8), 0.085)
        brindilles(r + 0.14, 0.22)
    elif v == 2:  # ponte de trois œufs
        r2 = 0.34 + 0.12 * e
        for x, y, k, kh in ((-0.68, -0.15, 0.85, 1.0), (0.68, -0.2, 0.75, 1.0), (0.0, 0.3, 1.0, 1.25)):
            o.tour(coq, _oeuf_profil(0.05, r2 * k, h * k * kh), 14, (x, y, 0))
            _taches(o, p, acc, (x, y, 0.05), r2 * k, h * k * kh, 2 + int(p.detail * 2), 0.075, 6)
        brindilles(1.05, 0.12)
    elif v == 3:  # œuf de dragon écailleux
        o.tour(coq, _oeuf_profil(0.2, r, h), 14)
        for j, t in enumerate((0.24, 0.39, 0.54, 0.69, 0.83)):
            for k in range(7):
                ang = -math.pi / 2 + (k - 3 + 0.5 * (j % 2)) * 0.5
                rr = _r_oeuf(t, r)
                d = V((math.cos(ang), math.sin(ang), 0))
                o.tube(acc if j % 2 else nid, [V((0, 0, 0.2 + t * h - 0.06)) + d * rr * 1.0, V((0, 0, 0.2 + t * h + 0.08)) + d * (rr + 0.05),
                                             V((0, 0, 0.2 + t * h + 0.2)) + d * (rr * 0.92)], lambda s: 0.15 * e * (1 - s) * (0.6 + rr), 4, 0.5)
        for i in range(8):
            a_ = i / 8 * TAU
            pointe(o, nid, (math.cos(a_) * r * 0.7, math.sin(a_) * r * 0.7, 0.2), (math.cos(a_), math.sin(a_), 0.35), 0.15, 0.55)
        o.tour(nid, [(0, 0), (r * 0.95, 0.02), (r * 0.7, 0.3), (0, 0.32)], 12)
        for i in range(int(p.detail * 6)):
            a_ = i / 6 * TAU
            pointe(o, nid, (math.cos(a_) * r * 0.3, math.sin(a_) * r * 0.3, 0.2 + h * 0.93), (math.cos(a_), math.sin(a_), 1.3), 0.07, 0.3, 4)
    else:  # œuf éclos à demi, lueur intérieure
        n = 16

        def dent(k):
            return 0.56 + (0.09 if k % 2 else -0.06) + p.u(-0.03, 0.03)
        cuts = [dent(k) for k in range(n)]

        def coque(u, v_):
            k = int(round(u * n)) % n
            t = v_ * cuts[k]
            a_ = u * TAU
            return (math.cos(a_) * _r_oeuf(t, r), math.sin(a_) * _r_oeuf(t, r), 0.08 + t * h)
        voile(coq, coque, n, 6, 0.06)
        o.boule(acc, (0, 0, 0.08 + 0.45 * h), (r * 0.72, r * 0.72, h * 0.2), 0.05, 3)
        chapeau = []
        for k in range(12):
            a_ = k / 12 * TAU
            chapeau.append(o.tube(coq, [(0, 0, 0)], 0) if False else None)
        vs = o.tour(coq, [(r * 0.74, -0.04), (r * 0.66, 0.1), (r * 0.45, 0.26), (r * 0.22, 0.34), (0, 0.36)], 12)
        for i, q in enumerate(vs[:12]):
            q.co.z += 0.1 if i % 2 else -0.08
        R = Matrix.Rotation(0.55, 3, "Y")
        for q in vs:
            q.co = R @ q.co + V((0.38, 0, 0.08 + 0.92 * h))
        brindilles(r + 0.15, 0.2)


@organique("gelee")
def gelee(o, p):
    gel, coeur_ = A(o, p, "gelee"), B(o, p, "satin")
    acc = C(o, p, "brillant")
    L, e, v = p.long, p.epais, p.variante
    bulles = 3 + int(p.detail * 6)

    def reflets(c, rx, rz, n):
        for _ in range(n):
            x, z = p.u(-0.6, 0.6), p.u(-0.5, 0.6)
            y = -math.sqrt(max(0.05, 1 - x * x - z * z))
            o.boule(acc, V(c) + V((x * rx, y * rx * 0.9, z * rz)), p.u(0.055, 0.12), 0, 2)

    if v == 1:  # dôme gluant qui s'étale
        vs = o.tour(gel, [(0, 0), (1.15, 0.0), (1.1, 0.14), (0.82, 0.3), (0.76, 0.65 * L), (0.58, 1.05 * L), (0.3, 1.3 * L), (0, 1.38 * L)], 20)
        for q in vs:
            a_ = math.atan2(q.co.y, q.co.x)
            bas = max(0, 1 - q.co.z / 0.4)
            k = e * (1 + 0.24 * bas * math.sin(a_ * 6 + 0.5))
            q.co = V((q.co.x * k, q.co.y * k, q.co.z))
        o.boule(coeur_, (0.1, -0.45 * e, 0.6 * L), 0.27, 0.12, 3, p.u(0, 9))
        reflets((0, 0, 0.6 * L), 0.82 * e, 0.62 * L, bulles)
    elif v == 2:  # cube de gelée affaissé
        vs = o.boite(gel, (0, 0, 0.72 * L), (1.5 * e, 1.3 * e, 1.3 * L), 0.28, (0, 0, -0.45))
        for q in vs:
            k = 1 + 0.18 * max(0, 1 - q.co.z / (0.9 * L))
            q.co = V((q.co.x * k + 0.1 * (q.co.z / L) ** 2, q.co.y * k, q.co.z))
        o.boite(coeur_, (0.05, -0.62 * e, 0.68 * L), (0.5, 0.25, 0.48), 0.1, (0.2, 0.35, -0.45))
        for i in range(bulles):
            x, z = p.u(-0.5, 0.5), p.u(0.25, 1.1)
            o.boule(acc, (x * e - 0.25, -0.78 * e, z * L), p.u(0.05, 0.11), 0, 2)
        for x in (-0.95, 1.0):
            goutte(o, gel, (x * e, -0.5, 0.14), 0.15)
    elif v == 3:  # grosse larme de gelée et gouttelettes
        o.tour(gel, [(0, 0), (0.55 * e, 0.07), (0.8 * e, 0.45), (0.7 * e, 0.9), (0.38 * e, 1.35 * L), (0.14, 1.75 * L), (0, 2.0 * L)], 18)
        o.boule(coeur_, (0, -0.62 * e, 0.55), 0.24, 0.1, 3, p.u(0, 9))
        for x, z, r_ in ((-1.0, 0.25, 0.22), (0.98, 0.18, 0.17), (0.82, 1.2, 0.11), (-0.8, 1.35, 0.09), (-1.2, 0.8, 0.06))[:2 + int(p.detail * 3)]:
            goutte(o, gel, (x * e, -0.1, z), r_)
        o.tube(acc, [(-0.55 * e, -0.55 * e, 0.45), (-0.55 * e, -0.55 * e, 0.8), (-0.36 * e, -0.45 * e, 1.15)], lambda t: 0.07 * math.sin(0.3 + 2.5 * t), 6)
    else:  # empilement de globules
        for i, (x, z, r_) in enumerate(((-0.45, 0.45, 0.55), (0.55, 0.38, 0.45), (0.08, 1.08 * L, 0.48), (-0.3, 1.65 * L, 0.27))):
            o.boule(gel, (x, -0.08 * i, z), (r_ * e, r_ * e, r_ * 0.88), 0.05, 3 if r_ > 0.47 else 2, i)
            o.boule(coeur_, (x + 0.05, -0.08 * i - r_ * e * 0.9, z), r_ * 0.27, 0.1, 2, i)
            o.boule(acc, (x - r_ * 0.4 * e, -0.08 * i - r_ * e * 0.82, z + r_ * 0.42), r_ * 0.14, 0, 1)
        for i in range(bulles // 2):
            goutte(o, gel, (p.u(-1.1, 1.1), -0.6, 0.1), p.u(0.08, 0.13))


@organique("noyau")
def noyau(o, p):
    a = A(o, p)
    acc = C(o, p, "brillant")
    b = B(o, p, "satin")
    L, e, v = p.long, p.epais, p.variante
    if v == 1:  # noyau dans sa coque translucide
        coque = o.bm("D", teinte(p.c[0], 1.25), "verre")
        o.boule(coque, (0, 0, 1.0), (0.95 * e, 0.95 * e, 0.95 * L), 0.03, 3, p.u(0, 9))
        o.boule(a, (0.05, -0.35, 0.95), 0.52, 0.12, 3, p.u(0, 9))
        o.boule(acc, (0.05, -0.8, 1.0), 0.24, 0.05, 2)
        for i in range(4 + int(p.detail * 6)):
            a_ = i * 2.39996
            r = p.u(0.55, 0.78)
            o.boule(acc if i % 2 else b, (math.cos(a_) * r * e, -0.5 * e, 1.0 + math.sin(a_) * r * L), p.u(0.06, 0.12), 0, 1)
        for i in range(5):
            a_ = i / 5 * TAU + 0.3
            o.tube(b, [(0.05, -0.35, 0.95), (0.55 * math.cos(a_) * e, -0.25, 0.95 + 0.55 * math.sin(a_) * L), (0.92 * math.cos(a_ + 0.35) * e, 0, 1.0 + 0.92 * math.sin(a_ + 0.35) * L)],
                   lambda t: 0.07 * (1 - 0.6 * t), 5)
    elif v == 2:  # noyau taillé ceint d'un anneau
        dur = o.bm("A", p.c[0], p.fini or "brillant", False)
        o.boule(dur, (0, 0, 1.0), (0.68 * e, 0.68 * e, 0.68 * L), 0.0, 2)
        o.boule(acc, (0, -0.6 * e, 1.0), 0.25, 0, 2)
        tore(acc, (0, -0.66 * e, 1.0), 0.31, 0.05, (0, -1, 0), 14, 5)
        axe = V((0.25, -0.45, 1)).normalized()
        tore(b, (0, 0, 1.0), 1.12 * e, 0.09, axe, 28, 6)
        u = axe.orthogonal().normalized()
        for i in range(3 + int(p.detail * 3)):
            a_ = i / (3 + int(p.detail * 3)) * TAU + 0.4
            d = u * math.cos(a_) + axe.cross(u) * math.sin(a_)
            o.boule(acc, V((0, 0, 1.0)) + d * 1.12 * e, 0.12, 0, 2)
    elif v == 3:  # noyau enserré par des vrilles
        o.boule(a, (0, 0, 1.15 * L), 0.62 * e, 0.06, 3, p.u(0, 9))
        n = 4 + int(p.detail * 2)
        for i in range(n):
            a_ = i / n * TAU + 0.5
            c, s = math.cos(a_), math.sin(a_)
            pts = bez((c * 0.2, s * 0.2, 0), (c * 1.3 * e, s * 1.3 * e, 0.55), (c * 0.9 * e, s * 0.9 * e, 2.0 * L), (c * 0.2, s * 0.2, 1.9 * L), n=10)
            o.tube(b, pts, lambda t: 0.15 * (1 - 0.85 * t) + 0.01, 6)
        o.boule(acc, (0, -0.6 * e, 1.15 * L), 0.2, 0, 2)
        o.tour(b, [(0, -0.12), (0.42, -0.05), (0.3, 0.14), (0, 0.18)], 12)
    else:  # noyau fendu en deux, cœur à nu
        for s in (-1, 1):
            R = Matrix.Rotation(s * 0.3, 3, "Y")
            vs = o.boule(a, (0, 0, 0), 1.0, 0.0, 3)
            for q in vs:
                x, y, z = q.co
                if x * s < 0.12:
                    x = 0.12 * s
                q.co = R @ V((x * 0.75 * e + s * 0.22, y * 0.72 * e, z * 0.85 * L)) + V((0, 0, 0.9))
            tore(b, R @ V((s * 0.32, 0, 0)) + V((0, 0, 0.9)), 0.7, 0.07, R @ V((1, 0, 0)), 18, 4, L / 0.85)
        o.cristal(acc, (0, -0.05, 0.45), (0, 0, 1), 0.21, 0.95 * L, 6, 0.4)
        o.cristal(acc, (0, -0.05, 0.65), (0, 0, -1), 0.21, 0.5, 6, 0.6)
        for i in range(3 + int(p.detail * 4)):
            o.boule(acc, (p.u(-0.3, 0.3), p.u(-0.4, -0.1), p.u(1.6, 2.1) * L), p.u(0.05, 0.09), 0, 1)


def _galet(o, bm, centre, contour, ep, ventre=0.0):
    """Pièce de chair épaisse : contour [(x, z)] étoilé autour de son centre, bords arrondis."""
    cx = sum(x for x, _ in contour) / len(contour)
    cz = sum(z for _, z in contour) / len(contour)
    c = V(centre)
    anneaux = []
    for k, y in ((0.82, -0.5), (0.97, -0.34), (1.0, 0.0), (0.97, 0.34), (0.82, 0.5)):
        anneaux.append([bm.verts.new(c + V((cx + (x - cx) * k, y * ep, cz + (z - cz) * k))) for x, z in contour])
    n = len(contour)
    for a, b in zip(anneaux, anneaux[1:]):
        for i in range(n):
            bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
    for an, s in ((anneaux[0], -1), (anneaux[-1], 1)):
        m = bm.verts.new(c + V((cx, s * (0.5 * ep + ventre), cz)))
        for i in range(n):
            bm.faces.new((an[i], an[(i + 1) % n], m))
    return [v for a in anneaux for v in a]


def _lisse(ctrl, n=4):
    """Contour fermé adouci (Catmull-Rom)."""
    res, m = [], len(ctrl)
    for i in range(m):
        p0, p1, p2, p3 = (V((*ctrl[(i + k - 1) % m], 0)) for k in range(4))
        for j in range(n):
            t = j / n
            q = 0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3)
            res.append((q.x, q.y))
    return res


@organique("viande")
def viande(o, p):
    chair = A(o, p, "satin")
    gras = B(o, p, "satin", k=1.45)
    acc = C(o, p, "satin")
    L, e, v = p.long, p.epais, p.variante
    if v == 1:  # pavé avec sa bordure de gras et son os
        c = _lisse([(-0.95, 0.4), (-0.75, 1.35), (0.05, 1.65), (0.95, 1.25), (1.05, 0.45), (0.3, 0.02), (-0.35, 0.3)])
        c = [(x * L, z) for x, z in c]
        _galet(o, chair, (0, 0, 0), c, 0.5 * e, 0.03)
        haut = [(x, -0.04, z) for x, z in c[5:17]]
        o.tube(gras, haut, lambda t: e * 0.085 * (0.25 + math.sin(math.pi * t)), 8)
        o.boule(gras, (-0.28 * L, -0.27 * e, 0.82), (0.23, 0.1, 0.2), 0.1, 2)
        o.boule(chair, (-0.28 * L, -0.37 * e, 0.82), (0.09, 0.05, 0.08), 0, 2)
        for i in range(2 + int(p.detail * 4)):
            x, z = p.u(-0.05, 0.6) * L, p.u(0.45, 1.25)
            o.tube(acc, bez((x, -0.3 * e, z), (x + p.u(0, 0.25), -0.32 * e, z + p.u(-0.2, 0.2)), (x + p.u(0.2, 0.4), -0.29 * e, z + p.u(-0.2, 0.2)), n=5),
                   lambda t: 0.03 * math.sin(0.3 + 2.5 * t), 4)
    elif v == 2:  # gigot avec manche en os
        pts = bez((0.55, 0, 1.3), (-0.1, 0, 0.9), (-0.55, 0, 0.45), n=10)
        o.tube(chair, pts, lambda t: e * (0.1 + 0.62 * math.sin(math.pi * min(0.98, 0.86 * (1 - t) ** 0.8 + 0.07))), 14)
        os_ = o.bm("B", teinte(p.c[1], 1.75), "satin")
        _os(o, p, os_, (-0.5, 0, 0.5), (-1.05 * L, 0, -0.05 * L), 0.14, (True, False))
        _os(o, p, os_, (-0.5, 0, 0.5), (-1.15 * L, 0, -0.12 * L), 0.14, (False, True), 3)
        c, tg = sur(pts, 0.93)
        tore(acc, c, 0.27 * e, 0.09, tg, 16, 5)
        for i in range(3 + int(p.detail * 3)):
            x, z = -0.35 + 0.2 * i, 0.55 + 0.17 * i
            for s in (-1, 1):
                o.tube(acc, [(x - 0.14, -0.6 * e, z - 0.14 * s), (x, -0.64 * e, z), (x + 0.14, -0.6 * e, z + 0.14 * s)], lambda t: 0.028, 4)
    elif v == 3:  # rôti ficelé
        a_, b_ = V((-0.95 * L, 0, 0.4)), V((0.95 * L, 0, 1.05))
        axe = (b_ - a_).normalized()
        o.tube(chair, [a_, a_.lerp(b_, 0.08), a_.lerp(b_, 0.5), a_.lerp(b_, 0.92), b_],
               lambda t: e * (0.58 - 0.2 * abs(2 * t - 1) ** 3), 14)
        n = 3 + int(p.detail * 2.5)
        for i in range(n):
            t = 0.17 + 0.66 * i / (n - 1)
            tore(acc, a_.lerp(b_, t), e * (0.585 - 0.2 * abs(2 * t - 1) ** 3), 0.042, axe, 18, 4)
        o.tube(acc, [a_.lerp(b_, t) + V((0, -0.6 * e, 0.05)) for t in (0.14, 0.4, 0.6, 0.86)], 0.035, 4)
        for q, s in ((a_, -1), (b_, 1)):
            disque(o, gras, q, 0.34 * e, 0.06, axe * s, 14)
            o.tube(chair, [q + axe * s * 0.1 + V((math.cos(t) * t * 0.04, -math.sin(t) * t * 0.04, math.sin(t + 1) * t * 0.0)) for t in (0, 1.5, 3, 4.5, 6)], 0.035, 4)
        tore(gras, (b_.x + 0.02, 0, b_.z + 0.01), 0.23 * e, 0.035, axe, 14, 4)
    else:  # carré de côtes
        n = 4 + int(p.detail * 2)
        larg = 1.8 * L
        _galet(o, chair, (0, 0, 0), _lisse([(-larg / 2, 0.15), (-larg / 2, 0.95), (0, 1.1), (larg / 2, 0.9), (larg / 2, 0.1), (0, 0.0)]), 0.55 * e, 0.05)
        o.tube(gras, bez((-larg / 2, -0.05, 0.93), (0, -0.05, 1.22), (larg / 2, -0.05, 0.88), n=10), 0.16 * e, 8)
        for i in range(n):
            x = lerp(-larg / 2 + 0.22, larg / 2 - 0.22, i / (n - 1))
            o.tube(gras, [(x, 0, 0.95), (x + 0.08, 0, 1.45), (x + 0.22, 0, 1.85)], lambda t: 0.085 * e, 7)
            o.boule(gras, (x + 0.23, 0, 1.9), (0.14 * e, 0.12, 0.11), 0.05, 2)
            o.tube(acc, [(x - 0.08, -0.33 * e, 0.3), (x, -0.34 * e, 0.6), (x + 0.04, -0.3 * e, 0.88)], lambda t: 0.035 * math.sin(0.3 + 2.5 * t), 4)


@organique("foie")
def foie(o, p):
    a, b = A(o, p, "brillant"), B(o, p, "brillant")
    acc = C(o, p, "brillant")
    L, e, v = p.long, p.epais, p.variante

    def lobe(bm, ctrl, c=(0, 0, 0), ep=0.45):
        _galet(o, bm, c, _lisse(ctrl), ep * e, 0.12 * e)

    def vaisseaux(base, fins, y):
        for x, z in fins:
            o.tube(b, [(base[0], y, base[1]), ((base[0] + x) / 2 + 0.06, y - 0.04, (base[1] + z) / 2), (x, y + 0.03, z)],
                   lambda t: 0.06 * (1 - 0.75 * t), 5)

    if v == 1:  # deux lobes
        lobe(a, [(-1.25 * L, 0.55), (-0.85 * L, 1.45), (0.0, 1.6), (0.28, 1.0), (0.1, 0.3), (-0.6 * L, 0.05)], ep=0.55)
        lobe(a, [(0.22, 0.75), (0.34, 1.45), (0.95 * L, 1.35), (1.2 * L, 0.85), (0.75 * L, 0.45)], ep=0.4)
        o.tube(b, [(0.2, 0, 1.75), (0.22, -0.1, 1.25), (0.3, -0.12, 0.7)], lambda t: 0.11 * e * (1 - 0.3 * t), 8)
        vaisseaux((0.22, 1.2), [(-0.55, 1.05), (-0.45, 0.65), (0.8, 1.05)][:1 + int(p.detail * 2.4)], -0.39 * e)
        disque(o, acc, (-0.72 * L, -0.4 * e, 1.05), 0.12, 0.04)
    elif v == 2:  # avec sa vésicule
        lobe(a, [(-1.15, 0.95), (-0.65, 1.75 * L), (0.55, 1.8 * L), (1.15, 1.25), (0.5, 0.75), (0.0, 0.95), (-0.55, 0.45)], ep=0.55)
        o.tour(acc, [(0, 0.0), (0.25 * e, 0.07), (0.34 * e, 0.3), (0.2 * e, 0.6), (0.09, 0.82), (0, 0.85)], 14, (0.05, -0.28, 0.1))
        o.tube(b, [(0.05, -0.28, 0.93), (0.15, -0.38 * e, 1.2), (-0.05, -0.4 * e, 1.6)], lambda t: 0.075, 7)
        vaisseaux((0.0, 1.45), [(-0.75, 1.25), (0.7, 1.45), (-0.45, 0.85), (0.6, 1.1)][:2 + int(p.detail * 2.4)], -0.41 * e)
    elif v == 3:  # trois lobes superposés
        lobe(a, [(-0.75, 1.0), (-0.55, 2.0 * L), (0.25, 2.1 * L), (0.55, 1.4), (0.05, 0.85)], (0, 0.12, 0), 0.4)
        lobe(a, [(-1.15 * L, 0.3), (-0.95 * L, 1.05), (-0.2, 1.15), (0.1, 0.55), (-0.45, 0.0)], (0, -0.12, 0), 0.45)
        lobe(a, [(0.05, 0.5), (0.35, 1.2), (1.05 * L, 1.1), (1.2 * L, 0.4), (0.55, 0.0)], (0, -0.16, 0), 0.42)
        o.tube(b, [(0, -0.45, 0.15), (0.0, -0.48, 0.8), (-0.15, -0.3, 1.5)], lambda t: 0.1 * (1 - 0.4 * t), 7)
        vaisseaux((0.0, 0.75), [(-0.7, 0.6), (0.72, 0.65), (-0.25, 1.5)], -0.48 * e)
        for i in range(2 + int(p.detail * 4)):
            disque(o, acc, (-0.72 + 0.28 * i, -0.4 * e - 0.02, 0.35 + 0.12 * (i % 2)), 0.06, 0.03, (0, -1, 0), 8)
    else:  # foie allongé, ficelé pour la conservation
        lobe(a, [(-0.65, 0.3), (-0.75, 1.2), (-0.35, 2.15 * L), (0.35, 2.0 * L), (0.5, 1.2), (0.7, 0.45), (0.0, 0.0)], ep=0.55)
        for z in (0.55, 1.25 * L):
            tore(acc, (-0.08, 0, z), 0.66, 0.055, (0.1, 0, 1), 22, 5, 0.55 * e)
        o.tube(acc, [(-0.08, -0.38 * e - 0.02, 0.55), (-0.1, -0.42 * e - 0.02, 1.25 * L), (-0.05, -0.1, 2.1 * L)], 0.045, 5)
        tore(acc, (-0.05, -0.05, 2.25 * L), 0.17, 0.045, (0, 1, 0), 12, 5)
        vaisseaux((-0.05, 0.9), [(-0.45, 1.1), (0.3, 0.55), (0.2, 1.65)][:1 + int(p.detail * 2.4)], -0.44 * e)


@organique("patte")
def patte(o, p):
    peau_, dur = A(o, p, "satin"), B(o, p, "satin")
    acc = C(o, p, "brillant")
    L, e, v = p.long, p.epais, p.variante

    def membre(bm, pts, rayons, joints=True):
        for (a_, b_), (r0, r1) in zip(zip(pts, pts[1:]), zip(rayons, rayons[1:])):
            o.tube(bm, [a_, V(a_).lerp(V(b_), 0.5), b_], lambda t: e * (lerp(r0, r1, t) + 0.04 * math.sin(math.pi * t)), 9)
        if joints:
            for q, r in zip(pts[1:-1], rayons[1:-1]):
                o.boule(bm, q, e * r * 1.12, 0, 2)

    if v == 1:  # cuisse de grenouille
        membre(peau_, [(-0.75, 0, 1.75 * L), (0.55, 0, 1.05 * L), (-0.45, 0, 0.3)], [0.34, 0.2, 0.09])
        for x, z in ((0.35, 0.12), (0.55, -0.12), (0.2, -0.3), (0.75, 0.2))[:3 + int(p.detail > 0.5)]:
            fin = V((x + 0.1, 0, z))
            o.tube(peau_, [(-0.45, 0, 0.3), fin], lambda t: 0.075 * e * (1 - 0.3 * t), 6)
            o.boule(acc, fin, 0.11 * e, 0, 2)
        voile(dur, lambda u, v_: V((-0.45, 0.02, 0.3)).lerp(V((0.45, 0.02, 0.12)).lerp(V((0.3, 0.02, -0.28)), v_), 0.15 + 0.75 * u), 3, 3, 0.04)
        o.boule(dur, (-0.78, 0, 1.78 * L), 0.3 * e, 0.12, 3, p.u(0, 9))
        for i in range(2 + int(p.detail * 3)):
            disque(o, dur, (-0.45 + 0.2 * i, -0.3 * e, 1.6 * L - 0.12 * i), 0.08, 0.05)
    elif v == 2:  # serre d'oiseau
        membre(peau_, [(-0.15, 0, 2.0 * L), (0.0, 0, 0.6)], [0.19, 0.15])
        for i in range(4 + int(p.detail * 2)):
            z = lerp(0.75, 1.7 * L, i / (3 + int(p.detail * 2)))
            tore(dur, (lerp(0, -0.15, (z - 0.6) / (2 * L - 0.6)), 0, z), 0.18 * e, 0.035, (0, 0, 1), 8, 4)
        for dx, dy in ((-0.85, -0.3), (0.05, -0.85), (0.9, -0.2), (-0.35, 0.65)):
            coude = V((dx * 0.65, dy * 0.6, 0.45))
            bout = V((dx, dy, 0.14))
            membre(peau_, [(0, 0, 0.6), coude, bout], [0.14, 0.12, 0.09])
            o.tube(acc, bez(bout, bout + V((dx * 0.35, dy * 0.35, 0.08)), bout + V((dx * 0.36, dy * 0.36, -0.35)), n=6), lambda t: 0.1 * e * (1 - t), 7)
        for i in range(9):
            a_ = i / 9 * TAU
            _meche(o, dur, (-0.15 + 0.12 * math.cos(a_), 0.12 * math.sin(a_), 2.0 * L), (math.cos(a_) * 0.5, math.sin(a_) * 0.5, -0.45), 0.13 * e, 0.55)
    elif v == 3:  # patte d'insecte articulée
        pts = [V((-1.0, 0, 0.75)), V((-0.25, 0, 1.85 * L)), V((0.45, 0, 0.6)), V((0.8, 0, 0.12)), V((1.15, 0, 0.0))]
        membre(peau_, pts, [0.24, 0.13, 0.09, 0.06, 0.04], False)
        for q, r in zip(pts[:-1], (0.26, 0.18, 0.13, 0.085)):
            o.boule(dur, q, r * e, 0, 2)
        for s in (-1, 1):
            o.tube(acc, [pts[-1], pts[-1] + V((0.16, s * 0.12, 0.02)), pts[-1] + V((0.2, s * 0.17, -0.16))], lambda t: 0.04 * (1 - t), 5)
        for i in range(4 + int(p.detail * 5)):
            t = (i + 0.5) / (5 + int(p.detail * 5))
            c = pts[1].lerp(pts[2], t)
            pointe(o, dur, c, (0.9, -0.2, 0.55), 0.045, 0.3, 4)
        for i in range(3):
            c = pts[0].lerp(pts[1], 0.3 + 0.22 * i)
            tore(acc, c, e * lerp(0.24, 0.13, 0.3 + 0.22 * i) * 1.02, 0.035, pts[1] - pts[0], 12, 4)
    else:  # patte de bête à coussinets, présentée de face
        o.tube(peau_, [(-0.3, 0.25, 2.0 * L), (-0.05, 0.1, 1.3 * L), (0, -0.05, 0.65)], lambda t: e * (0.38 + 0.1 * t), 12)
        o.boule(peau_, (0, -0.08, 0.55), (0.72 * e, 0.45, 0.55), 0.04, 3)
        for i, (x, z) in enumerate(((-0.55, 0.3), (-0.2, 0.08), (0.2, 0.08), (0.55, 0.3))):
            o.boule(peau_, (x * e, -0.22, z), (0.23 * e, 0.3, 0.25), 0, 2)
            disque(o, dur, (x * e, -0.51, z + 0.01), 0.13 * e, 0.07)
            pointe(o, acc, (x * e * 1.04, -0.38, z - 0.17), (x * 0.2, -0.5, -1), 0.075, 0.32, 6)
        disque(o, dur, (0, -0.5, 0.62), 0.29 * e, 0.11)
        couronne_poils(o, p, peau_, (-0.3, 0.25, 2.0 * L), (-0.25, 0.15, 1), 0.36 * e, 0.4, 9 + int(p.detail * 7), 0.11)


def _mandibule_bec(o, bm, pts, ry, rz, n=12):
    """Demi-bec : section elliptique variable, pointue au bout. ry(t), rz(t)."""
    an = []
    for i, c in enumerate(pts):
        t = i / (len(pts) - 1)
        tg = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        haut = V((-tg.z, 0, tg.x))
        if haut.z < 0:
            haut = -haut
        if i == len(pts) - 1:
            an.append([bm.verts.new(c)])
        else:
            an.append([bm.verts.new(c + V((0, math.cos(a) * ry(t), 0)) + haut * math.sin(a) * rz(t)) for a in (k / n * TAU for k in range(n))])
    for a, b in zip(an, an[1:]):
        for k in range(n):
            q = list(dict.fromkeys([a[k % len(a)], a[(k + 1) % len(a)], b[(k + 1) % len(b)], b[k % len(b)]]))
            if len(q) > 2:
                bm.faces.new(q)
    bm.faces.new(an[0])


@organique("bec")
def bec(o, p):
    corne_, b = A(o, p, "brillant"), B(o, p, "satin")
    acc = C(o, p, "satin")
    L, e, v = p.long, p.epais, p.variante

    def demi(bm, pts, haut, larg, expo=0.8):
        _mandibule_bec(o, bm, pts, lambda t: larg * e * (1 - t) ** expo + 0.02, lambda t: haut * e * (1 - t) ** expo + 0.015)

    def base_coupee(c, rz, axe=(1, 0, 0.1)):
        """Cire et collerette de peau à la racine du bec."""
        oriente(o.tour(b, [(0, -0.22), (rz * 0.8, -0.2), (rz, -0.05), (rz * 0.95, 0.12), (0, 0.14)], 14), c, axe)
        tore(acc, V(c) + V(axe).normalized() * 0.12, rz * 0.98, 0.055, axe, 16, 4, 0.75)
        for i in range(4 + int(p.detail * 6)):
            a_ = lerp(1.5, 4.8, i / (3 + int(p.detail * 6)))
            _meche(o, b, V(c) + V((-0.1, math.sin(a_ * 3) * 0.15, math.sin(a_) * rz * 0.8)), (-1, 0, math.sin(a_)), 0.12 * e, p.u(0.25, 0.45))

    sombre = D(o, p, "brillant", k=0.55)
    if v == 1:  # bec crochu de rapace
        haut = bez((-0.65, 0, 1.15), (0.45 * L, 0, 1.85), (1.25 * L, 0, 1.25), (0.8 * L, 0, -0.05), n=16)
        demi(corne_, haut, 0.45, 0.36, 0.6)
        demi(sombre, bez((-0.6, 0, 0.52), (-0.05, 0, 0.08), (0.55 * L, 0, 0.18), n=10), 0.18, 0.27, 0.6)
        o.tube(acc, bez((-0.6, -0.34 * e, 0.82), (0.25 * L, -0.34 * e, 1.02), (0.85 * L, -0.08, 0.55), n=10), lambda t: 0.06 * (1 - 0.6 * t), 5)
        disque(o, sombre, (-0.22, -0.34 * e, 1.3), 0.11, 0.05)
        base_coupee((-0.72, 0, 0.92), 0.52)
    elif v == 2:  # long bec droit d'échassier
        demi(corne_, [V((-0.7, 0, 0.62)).lerp(V((1.15 * L, 0, 1.85 * L)), i / 8) for i in range(9)], 0.22, 0.2, 0.7)
        demi(sombre, [V((-0.62, 0, 0.18)).lerp(V((1.1 * L, 0, 1.0 * L)), i / 8) for i in range(9)], 0.12, 0.15, 0.7)
        o.tube(acc, [(-0.55, -0.2 * e, 0.55), (0.2 * L, -0.14 * e, 1.08 * L), (0.8 * L, -0.06, 1.55 * L)], lambda t: 0.04 * (1 - 0.6 * t), 5)
        o.tube(sombre, [(-0.45, -0.2 * e, 0.82), (-0.05, -0.17 * e, 1.1)], 0.035, 5)
        base_coupee((-0.78, 0, 0.45), 0.45, (1, 0, 0.55))
    elif v == 3:  # gros bec de toucan
        demi(corne_, bez((-0.55, 0, 1.15), (0.55 * L, 0, 1.9), (1.5 * L, 0, 1.3), (1.35 * L, 0, 0.45), n=14), 0.55, 0.36, 0.45)
        demi(sombre, bez((-0.5, 0, 0.38), (0.45 * L, 0, 0.02), (1.15 * L, 0, 0.3), n=10), 0.24, 0.27, 0.5)
        o.tube(acc, bez((-0.5, -0.33 * e, 0.7), (0.55 * L, -0.34 * e, 1.1), (1.34 * L, -0.05, 0.47), n=12), lambda t: 0.065 * (1 - 0.5 * t), 5)
        for i in range(2 + int(p.detail * 2)):
            x = 0.05 + 0.27 * i
            o.tube(sombre, [(x * L, -0.34 * e, 1.12), ((x + 0.12) * L, -0.28 * e, 1.55 - 0.05 * i)], lambda t: 0.05, 5)
        base_coupee((-0.65, 0, 0.82), 0.6)
    else:  # bec corné de calmar : deux crochets emboîtés
        demi(corne_, bez((-0.55, 0, 0.55), (-0.75, 0, 2.0 * L), (0.5, 0, 2.0 * L), (0.45, 0, 0.85), n=14), 0.36, 0.45, 0.75)
        demi(corne_, bez((0.75, 0, 0.45), (0.85, 0, -0.35), (-0.25, 0, -0.1), (-0.05, 0, 0.95), n=12), 0.26, 0.42, 0.8)
        o.boule(b, (0.02, 0.18, 0.58), (0.72 * e, 0.45, 0.38), 0.18, 3, p.u(0, 9))
        tore(acc, (-0.53, 0, 0.72), 0.38 * e, 0.065, (0, 0, 1), 14, 5, 1.2)
        for i in range(3 + int(p.detail * 4)):
            goutte(o, acc, (-0.5 + 0.2 * i, -0.4, 0.3 + 0.06 * (i % 2)), 0.07)


def _spirale(o, p, coq, sillon, c, tours, R0, r0, avance, n=40, cotes=11, fin=0.04):
    """Coquille en spirale logarithmique dans le plan de l'icône."""
    c = V(c)
    pts, rays = [], []
    for i in range(n + 1):
        t = i / n
        a = -t * tours * TAU
        k = (1 - t) * (1 - fin) + fin
        pts.append(c + V((math.cos(a) * R0 * k, -avance * t, math.sin(a) * R0 * k)))
        rays.append(r0 * k)
    o.tube(coq, pts, lambda t: rays[min(n, int(round(t * n)))], cotes)
    o.tube(sillon, [q + V((0, -rays[i] * 0.96, 0)) for i, q in enumerate(pts)], lambda t: rays[min(n, int(round(t * n)))] * 0.14, 4)
    return pts, rays


@organique("coquillage")
def coquillage(o, p):
    coq, b = A(o, p, "brillant"), B(o, p, "satin")
    acc = C(o, p, "brillant")
    L, e, v = p.long, p.epais, p.variante

    def eventail(bm, cotes_bm, cz, R, h, creux, y=0.0, cotes=True):
        n = 7 + int(p.detail * 2)

        def f(u, v_):
            a = math.pi / 2 + (v_ - 0.5) * 2.15
            fest = 1 + 0.07 * abs(math.sin(v_ * math.pi * n)) * u
            return (math.cos(a) * u * R * fest, y - creux * math.sin(math.pi * u * 0.85) * math.sin(math.pi * (0.08 + 0.84 * v_)),
                    cz + math.sin(a) * u * h * fest)
        voile(bm, lambda u, v_: f(0.08 + 0.92 * u, v_), 4, n * 2, 0.07)
        if cotes:
            for i in range(n):
                v_ = (i + 0.5) / n
                o.tube(cotes_bm, [V(f(u, v_)) + V((0, -0.05, 0)) for u in (0.12, 0.4, 0.65, 0.85, 1.0)], lambda t: 0.018 + 0.045 * t, 4)

    if v == 1:  # conque spiralée à ouverture évasée
        pts = [V((-0.7, 0, -0.05)), V((-0.35, 0, 0.3)), V((-0.05, 0, 0.75))]
        o.tube(coq, [V((-1.0, 0, -0.3))] + pts + [V((0.3, 0, 1.15)), V((0.55, 0, 1.5 * L)), V((0.75, 0, 1.95 * L))],
               lambda t: e * (0.04 + 0.62 * math.sin(math.pi * min(1, t * 0.98)) ** 1.6 * (1 - 0.3 * t)), 14)
        axe = V((0.7, 0, 1)).normalized()
        for i, (q, r) in enumerate((((-0.25, 0, 0.4), 0.5), ((0.1, 0, 0.9), 0.55), ((0.38, 0, 1.3 * L), 0.36), ((0.6, 0, 1.65 * L), 0.2))):
            tore(b, q, r * e, 0.055, axe, 18, 4)
            for a_ in (-2.3, -1.2, 1.2 + i):
                d = V((math.cos(a_) * 0.8, math.sin(a_) * 0.8, -math.cos(a_) * 0.55)).normalized()
                pointe(o, coq, V(q) + d * r * e * 0.85, d + axe * 0.4, 0.11 * e, 0.3 + 0.15 * p.detail, 5)
        disque(o, acc, (-0.32, -0.5 * e, 0.45), 0.32 * e, 0.07, (0.3, -1, -0.2), 14)
        tore(b, (-0.32, -0.56 * e, 0.45), 0.34 * e, 0.075, (0.3, -1, -0.2), 16, 5, 1.3)
    elif v == 2:  # coquille Saint-Jacques
        eventail(coq, b, 0.1, 1.1, 1.65 * L, 0.45 * e)
        for s in (-1, 1):
            lame(o, b, [(0, 0.0), (s * 0.55, 0.0), (s * 0.45, 0.36), (0, 0.3)], 0.12, 0.05)
        o.boule(acc, (0, -0.08, 0.16), (0.2, 0.16, 0.16), 0, 2)
    elif v == 3:  # escargot à spirale de face
        _spirale(o, p, coq, b, (0, 0, 1.05), 2.5 + p.detail, 0.72 * L, 0.52 * e, 0.3, 36, 10, 0.1)
        o.tube(coq, [(0.72 * L, 0, 1.05), (0.82 * L, 0, 0.55), (0.62 * L, -0.1, 0.12)], lambda t: e * (0.52 - 0.12 * t), 12)
        tore(acc, (0.62 * L, -0.11, 0.1), 0.38 * e, 0.09, (0.2, 0.1, 1), 16, 5)
    else:  # palourde entrouverte avec sa perle
        eventail(coq, b, 0.3, 1.15 * L, 1.45, 0.4 * e, 0.3)

        def bas(u, v_):
            a = -math.pi / 2 + (v_ - 0.5) * math.pi * 1.9
            r = 0.05 + 0.95 * u
            fest = 1 + 0.06 * abs(math.sin(v_ * math.pi * 10)) * u
            return (math.cos(a) * r * 1.15 * L * fest, 0.3 + math.sin(a) * r * 1.0 * fest, 0.3 * e * (r * r - 0.6) + 0.1)
        voile(coq, bas, 4, 16, 0.08)
        for i in range(9):
            v_ = (i + 0.5) / 9
            o.tube(b, [V(bas(u, v_)) + V((0, 0, -0.05)) for u in (0.4, 0.75, 1.0)], lambda t: 0.03 + 0.03 * t, 4)
        o.boule(acc, (0, -0.25, 0.36), 0.3, 0, 3)


def _perle(o, bm, c, r, sub=3, bosse=0.0, graine=0.0):
    return o.boule(bm, c, r, bosse, sub, graine)


@organique("perle")
def perle(o, p):
    nacre = o.bm("A", p.c[0], "lueur" if p.lueur else (p.fini or "brillant"))
    coq = B(o, p, "brillant")
    acc = o.bm("C", p.c[2], "brillant")
    L, e, v = p.long, p.epais, p.variante

    def coupe(R, cz, n=20):
        def f(u, v_):
            a = v_ * TAU
            r = 0.05 + 0.95 * u
            fest = 1 + 0.08 * abs(math.sin(a * 6)) * u
            return (math.cos(a) * r * R * fest * L, math.sin(a) * r * R * fest * 0.8, cz + 0.45 * R * r * r)
        voile(coq, f, 4, n, 0.1)
        for k in range(8):
            v_ = k / 8 + 0.02
            o.tube(acc, [V(f(u, v_)) + V((0, 0, -0.06)) for u in (0.2, 0.6, 0.98)], 0.035, 4)

    if v == 1:  # grosse perle sur son lit de nacre
        coupe(1.05, 0.05)
        _perle(o, nacre, (0, 0, 0.8), 0.62 * e)
        o.boule(o.bm("C", p.c[2], "brillant"), (-0.25 * e, -0.55 * e, 1.05), 0.075, 0, 1)
        for i in range(int(p.detail * 6)):
            a_ = -2.6 + 0.42 * i
            o.boule(nacre, (math.cos(a_) * 0.82 * L, math.sin(a_) * 0.64, 0.4), 0.09, 0, 1)
    elif v == 2:  # trio de perles
        for x, y, z, r in ((-0.55, 0, 0.45, 0.46), (0.55, -0.05, 0.4, 0.4), (0.05, 0.1, 1.08, 0.52)):
            _perle(o, nacre, (x, y, z * (0.75 + 0.25 * L)), r * e)
            o.boule(acc, (x - 0.2 * r, y - r * e * 0.92, z * (0.75 + 0.25 * L) + 0.35 * r), r * 0.11, 0, 1)
        for i in range(3 + int(p.detail * 4)):
            o.boule(coq, (-0.9 + 0.3 * i, -0.45, 0.08), 0.1, 0.1, 2, i)
    elif v == 3:  # perle baroque dans une valve dressée
        def valve(u, v_):
            a = math.pi / 2 + (v_ - 0.5) * 2.5
            fest = 1 + 0.08 * abs(math.sin(v_ * math.pi * 9)) * u
            return (math.cos(a) * u * 1.15 * fest, 0.45 - 0.35 * u * u, 0.15 + math.sin(a) * u * 1.75 * L * fest)
        voile(coq, lambda u, v_: valve(0.06 + 0.94 * u, v_), 5, 18, 0.09)
        for i in range(7):
            o.tube(acc, [V(valve(u, (i + 0.5) / 7)) + V((0, -0.07, 0)) for u in (0.15, 0.55, 0.95)], 0.035, 4)
        vs = _perle(o, nacre, (0.0, 0.0, 0.68), 0.55 * e, 3, 0.2, p.u(0, 9))
        for q in vs:
            q.co.z = 0.68 + (q.co.z - 0.68) * 1.15
        _perle(o, nacre, (0.38, -0.18, 0.34), 0.22 * e, 2)
        for i in range(int(p.detail * 5)):
            o.boule(nacre, (-0.75 + 0.2 * i, -0.2 - 0.04 * i, 0.22 - 0.02 * i), 0.085, 0, 1)
    else:  # collier de perles
        n = 13 + int(p.detail * 5)
        for i in range(n):
            a_ = i / n * TAU - math.pi / 2
            r = 0.17 * e * (1 + 0.55 * max(0, -math.sin(a_)) ** 2)
            _perle(o, nacre, (math.cos(a_) * 0.95, 0, 1.1 + math.sin(a_) * 1.0 * L), r, 2)
        o.tube(coq, [(math.cos(a_) * 0.95, 0.03, 1.1 + math.sin(a_) * L) for a_ in (k / 24 * TAU for k in range(25))], 0.04, 4)
        tore(acc, (0, 0, 1.1 - L), 0.13, 0.05, (0, 1, 0), 10, 5)
        goutte(o, acc, (0, -0.05, 1.1 - L - 0.45), 0.2, (0, 0, 1))


def _fil(o, bm, centre, rayon_z, h0, h1, tours, r, n=None, phase=0.0, cotes=5):
    """Fil enroulé en hélice autour de l'axe z. rayon_z(z)."""
    c = V(centre)
    n = n or int(tours * 14)
    pts = []
    for i in range(n + 1):
        t = i / n
        a = t * tours * TAU + phase
        z = lerp(h0, h1, t)
        pts.append(c + V((math.cos(a) * rayon_z(z), math.sin(a) * rayon_z(z), z)))
    o.tube(bm, pts, r, cotes)


@organique("soie_bobine")
def soie_bobine(o, p):
    soie, bois = A(o, p, "brillant"), B(o, p, "satin")
    acc = C(o, p, "brillant")
    L, e, v = p.long, p.epais, p.variante
    if v == 1:  # bobine à joues de bois
        h = 1.4 * L
        for z0 in (0.0, h + 0.2):
            o.tour(bois, [(0, z0), (0.78, z0), (0.84, z0 + 0.06), (0.84, z0 + 0.14), (0.78, z0 + 0.2), (0, z0 + 0.2)], 18)
        o.tour(soie, [(0.3, 0.2), (0.6 * e, 0.24), (0.67 * e, h / 2 + 0.2), (0.6 * e, h + 0.16), (0.3, h + 0.2)], 18)
        for k in range(3 + int(p.detail * 4)):
            z = lerp(0.32, h + 0.08, k / (2 + int(p.detail * 4)))
            tore(acc, (0, 0, z), e * (0.605 + 0.07 * math.sin(math.pi * (z - 0.2) / h)), 0.025, (0.05 * (k % 2), 0.05, 1), 20, 3)
        o.tube(acc, bez((0.3, -0.62 * e, h * 0.6), (1.2, -0.6, h * 0.5), (0.7, -0.6, -0.1), (1.35, -0.4, 0.05), n=12), 0.035, 4)
        o.boule(acc, (0, 0, h + 0.44), 0.11, 0, 2)
    elif v == 2:  # cône de filature
        h = 1.75 * L
        o.tour(soie, [(0.3, 0.18), (0.78 * e, 0.24), (0.75 * e, 0.45), (0.4 * e, h), (0.14, h + 0.06)], 18)
        o.tour(bois, [(0, 0), (0.86 * e, 0.0), (0.86 * e, 0.16), (0.2, 0.2), (0.17, h + 0.35), (0, h + 0.38)], 16)
        for k in range(2):
            _fil(o, acc, (0, 0, 0), lambda z: e * lerp(0.77, 0.42, (z - 0.3) / (h - 0.3)), 0.3, h - 0.05, 2.5 + p.detail * 2, 0.025, 44, k * math.pi, 3)
        o.tube(acc, [(0.0, -0.45 * e, h * 0.85), (0.55, -0.55, h * 0.6), (1.0, -0.5, 0.1)], 0.035, 4)
    elif v == 3:  # écheveau torsadé
        for k in range(3):
            pts = []
            for i in range(21):
                t = i / 20
                a = t * TAU * 1.25 + k * TAU / 3
                amp = 0.34 * e * math.sin(math.pi * (0.08 + 0.84 * t))
                pts.append(V((-0.75 + 1.5 * t + math.cos(a) * amp * 0.7, math.sin(a) * amp, 0.25 + (1.55 * L) * t - math.cos(a) * amp * 0.6)))
            o.tube(soie if k else acc, pts, lambda t: e * (0.18 + 0.17 * math.sin(math.pi * t)), 8)
        axe = V((1.5, 0, 1.55 * L)).normalized()
        for t in (0.04, 0.96):
            c = V((-0.75 + 1.5 * t, 0, 0.25 + 1.55 * L * t))
            tore(bois, c, 0.3 * e, 0.09, axe, 14, 5)
        for i in range(int(p.detail * 4)):
            c = V((-0.45 + 0.35 * i, -0.4 * e, 0.55 + 0.36 * i * L))
            o.tube(soie, bez(c, c + V((0.3, -0.15, -0.05)), c + V((0.15, -0.1, -0.45)), n=5), 0.028, 3)
    else:  # pelote piquée d'une aiguille
        o.boule(soie, (0, 0, 0.8), (0.75 * e, 0.75 * e, 0.73), 0.0, 3)
        for k in range(5 + int(p.detail * 3)):
            axe = V((p.u(-1, 1), p.u(-1, 0.2), p.u(-1, 1))).normalized()
            tore(soie if k % 3 else acc, (0, 0, 0.8), 0.75 * e, 0.038, axe, 18, 3, 0.99)
        o.tube(bois, [(-1.05 * L, -0.35, 0.2), (0.0, -0.55 * e, 1.0), (1.05 * L, -0.35, 1.75)], 0.05, 6)
        o.boule(bois, (1.08 * L, -0.35, 1.78), 0.13, 0, 2)
        o.tube(acc, bez((0.5, -0.5, 0.35), (1.25, -0.5, 0.2), (0.5, -0.6, -0.05), (1.2, -0.5, -0.05), n=12), 0.035, 4)


@organique("cocon")
def cocon(o, p):
    soie, b = A(o, p, "satin"), B(o, p, "mat")
    acc = C(o, p, "brillant")
    L, e, v = p.long, p.epais, p.variante

    def corps(c, r, h, n_fils, bm_fil=None):
        c = V(c)
        ray = lambda z: max(0.03, r * math.sin(math.pi * min(0.995, max(0.005, z / h))) ** 0.65)
        o.tour(soie, [(0 if t in (0, 1) else ray(t * h), t * h) for t in (0, 0.06, 0.18, 0.34, 0.5, 0.66, 0.82, 0.94, 1)], 12, c)
        for k in range(n_fils):
            z = h * (0.14 + 0.72 * (k + 0.5) / n_fils)
            incl = V((p.u(-0.35, 0.35), p.u(-0.35, 0.35), 1)).normalized()
            tore(bm_fil or b, c + V((0, 0, z)), ray(z) * 1.03, 0.03, incl, 12, 3)

    n = 4 + int(p.detail * 5)
    if v == 1:  # cocon posé, ceint de fils
        h = 2.0 * L
        corps((0, 0, 0), 0.62 * e, h, n)
        o.tube(b, [(0, 0, h - 0.03), (0.15, 0, h + 0.25), (0.45, 0, h + 0.3)], lambda t: 0.06 * (1 - 0.6 * t), 5)
        for i in range(5):
            a_ = i / 5 * TAU
            o.tube(b, [(math.cos(a_) * 0.25, math.sin(a_) * 0.25, 0.2), (math.cos(a_) * 0.95, math.sin(a_) * 0.95, -0.03)], lambda t: 0.055 * (1 - 0.6 * t), 4)
        disque(o, acc, (0.05, -0.6 * e, h * 0.52), 0.17, 0.06)
    elif v == 2:  # suspendu à sa branche
        o.tube(b, [(-1.2, 0, 2.05), (-0.3, 0, 2.25), (0.5, 0, 2.15), (1.2, 0, 2.4)], lambda t: 0.13 - 0.05 * t, 8)
        o.tube(b, [(0.5, 0, 2.15), (0.85, 0, 1.85)], lambda t: 0.06 * (1 - 0.7 * t), 5)
        corps((0, 0, 1.85 - 1.55 * L), 0.55 * e, 1.55 * L, n)
        o.tube(soie, [(0, 0, 1.8), (-0.02, 0, 2.22)], lambda t: 0.09 - 0.03 * t, 7)
        tore(soie, (-0.02, 0, 2.21), 0.12, 0.05, (1, 0, 0.2), 12, 5)
        for x in (-0.85, 0.75):
            disque(o, acc, (x, -0.1, 2.2 + 0.03 * x), 0.13, 0.04, (0, -1, 0.3), 8)
    elif v == 3:  # grappe de trois cocons
        corps((-0.55, -0.05, 0.05), 0.42 * e, 1.3 * L, 2 + int(p.detail > 0.5))
        corps((0.55, -0.12, 0.0), 0.36 * e, 1.1 * L, 2 + int(p.detail > 0.5))
        corps((0.05, 0.3, 0.2), 0.47 * e, 1.7 * L, 2 + int(p.detail > 0.5))
        for a_, z in ((-0.55, 1.3 * L), (0.55, 1.1 * L), (0.05, 1.9 * L)):
            o.tube(acc, [(a_, 0, z - 0.05), (a_ * 0.5 + 0.02, 0.05, 2.25 * L)], 0.025, 3)
        tore(b, (0.02, 0.05, 2.25 * L), 0.13, 0.05, (0, 1, 0), 10, 4)
        o.tube(b, [(-1.05, -0.2, 0.05), (0, -0.55, 0.0), (1.0, -0.2, 0.08)], 0.07, 5)
    else:  # cocon éclos, fendu et luisant
        h = 1.95 * L
        r = 0.7 * e
        ray = lambda t: r * math.sin(math.pi * min(0.98, max(0.04, t * 0.92 + 0.04))) ** 0.65

        def coque(u, v_):
            fente = 0.9 * max(0, (v_ - 0.3) / 0.7) ** 0.7 + 0.001
            a = -math.pi / 2 + fente + u * (TAU - 2 * fente)
            dent = 0.05 * math.sin(v_ * 26) if u in (0.0, 1.0) else 0
            return (math.cos(a) * (ray(v_) + dent), math.sin(a) * (ray(v_) + dent), v_ * h)
        voile(soie, coque, 14, 10, 0.07)
        for u in (0.0, 1.0):
            o.tube(b, [coque(u, 0.3 + 0.07 * i) for i in range(11)], 0.055, 4)
        o.boule(acc, (0, -0.08, h * 0.5), (r * 0.52, r * 0.52, h * 0.24), 0.08, 3, p.u(0, 9))
        for k in range(n // 2 + 1):
            z = h * (0.08 + 0.05 * k)
            tore(b, (0, 0, z), ray(z / h) * 1.04, 0.03, (p.u(-0.15, 0.15), p.u(-0.15, 0.15), 1), 16, 3)


def _nageoire(o, p, memb, rayons, base_a, base_b, bords, n_rayons, ep=0.06, epines=None):
    """Voilure tendue entre une base (segment) et un bord (liste de points), soutenue par des rayons."""
    base_a, base_b = V(base_a), V(base_b)
    bords = [V(q) for q in bords]

    def bord(t):
        return sur(bords, min(0.999, t))[0]

    def f(u, v_):
        q = base_a.lerp(base_b, v_)
        fest = 1 - 0.12 * abs(math.sin(v_ * math.pi * (n_rayons - 1)))
        return q.lerp(bord(v_), u * fest)
    voile(memb, f, 6, (n_rayons - 1) * 3, ep)
    for i in range(n_rayons):
        t = i / (n_rayons - 1)
        pts = [f(u, t) + V((0, -ep * 0.6, 0)) for u in (0.0, 0.35, 0.7, 1.0)]
        o.tube(rayons, pts, lambda s: 0.065 * (1 - 0.7 * s), 5)
        if epines is not None:
            pointe(o, epines, bord(t), bord(t) - base_a.lerp(base_b, t), 0.045, 0.3, 4)


@organique("nageoire")
def nageoire(o, p):
    a, b = A(o, p, "satin"), B(o, p, "satin")
    acc = C(o, p, "brillant")
    L, e, v = p.long, p.epais, p.variante
    n = 6 + int(p.detail * 4)
    if v == 1:  # aileron de requin
        contour = [(-1.05, 0)] + [(q.x, q.z) for q in bez((-1.05, 0, 0), (-0.45, 0, 1.3 * L), (0.95, 0, 1.95 * L), n=18)][1:] + \
                  [(q.x, q.z) for q in bez((0.95, 0, 1.95 * L), (0.35, 0, 1.0), (0.85, 0, 0.0), n=18)][1:]
        lame(o, a, contour, 0.2 * e, 0.1)
        o.tube(b, bez((-1.2, 0, 0.0), (0, 0, -0.16), (1.0, 0, 0.0), n=10), lambda t: 0.19 * e * (0.6 + math.sin(math.pi * t) * 0.6), 9)
        for i in range(3):
            x = -0.45 + 0.2 * i
            o.tube(acc, [(x, -0.12 * e - 0.03, 0.32), (x + 0.17, -0.12 * e - 0.03, 0.75)], lambda t: 0.045 * math.sin(0.3 + 2.5 * t), 5)
        for i in range(int(p.detail * 4)):
            o.tube(b, [(0.1 + 0.08 * i, -0.11 * e - 0.02, 0.45 + 0.28 * i), (0.48 + 0.05 * i, -0.11 * e - 0.02, 0.62 + 0.27 * i)], 0.02, 4)
    elif v == 2:  # éventail épineux
        bords = [(math.cos(a_) * 1.35, 0, 0.1 + math.sin(a_) * 1.55 * L) for a_ in (math.radians(165 - 150 * i / 12) for i in range(13))]
        _nageoire(o, p, a, b, (-0.3, 0, 0), (0.3, 0, 0), bords, n, 0.06 * e, acc)
        o.boule(b, (0, 0, 0.0), (0.48, 0.24 * e, 0.24), 0.1, 3, p.u(0, 9))
    elif v == 3:  # caudale fourchue
        bords = [(-1.25, 0, 2.0 * L), (-0.55, 0, 1.55 * L), (0.0, 0, 0.95 * L), (0.55, 0, 1.55 * L), (1.25, 0, 2.0 * L)]
        _nageoire(o, p, a, b, (-0.34, 0, 0.45), (0.34, 0, 0.45), bords, max(7, n | 1), 0.08 * e)
        o.tube(b, [(0.15, 0, -0.35), (0, 0, 0.1), (0, 0, 0.55)], lambda t: e * (0.34 - 0.1 * math.sin(math.pi * t)), 12, 0.6)
        for i in range(3):
            tore(acc, (0.05, 0, 0.05 + 0.17 * i), 0.3 * e, 0.035, (0, 0, 1), 14, 4, 0.62)
    else:  # longue pectorale
        bords = [V(q) for q in bez((-0.75, 0, 0.55), (-0.2, 0, 1.75), (1.35 * L, 0, 1.6 * L), n=8)] + \
                [V(q) for q in bez((1.35 * L, 0, 1.6 * L), (0.85 * L, 0, 0.35), (-0.45, 0, -0.1), n=8)][1:]
        _nageoire(o, p, a, b, (-0.85, 0, 0.4), (-0.6, 0, 0.0), bords, n, 0.07 * e)
        o.boule(b, (-0.82, 0, 0.15), (0.3 * e, 0.24 * e, 0.42), 0.08, 3, p.u(0, 9))
        for x, z in ((0.0, 0.65), (0.4, 0.95), (0.75, 1.25)):
            disque(o, acc, (x * L, -0.07, z * (0.5 + 0.5 * L)), 0.09 * e, 0.04, (0, -1, 0), 10)


def _sabot(o, p, corne_, c, k, fendu=True, h=1.0):
    """Sabot : un ou deux onglons évasés vers le bas, pince vers la caméra."""
    c = V(c)
    for s in ((-1, 1) if fendu else (0,)):
        anneaux = []
        for r, z, av in ((0.0, 0.0, 0.0), (1.0, 0.0, 0.0), (1.02, 0.1, 0.0), (0.82, 0.45, 0.05), (0.7, 0.72, 0.1), (0.0, 0.74, 0.1)):
            anneaux.append((r, z * h * k, av * k))
        vs = o.tour(corne_, [(r, z) for r, z, _ in anneaux], 16)
        for q in vs:
            x, y, z = q.co
            av = lerp(0, 0.1, min(1, z / (0.74 * h * k))) * k
            y2 = y * (0.62 if y < 0 else 0.5)
            if y < 0:
                y2 *= 1 + 0.18 * (1 - z / (0.74 * h * k))
            if fendu:
                x2 = x * 0.36
                if x * s < 0:
                    x2 = x * 0.1
                x2 += s * 0.3
                y2 *= 1 - 0.18 * max(0, -x * s)
            else:
                x2 = x * 0.68
            q.co = c + V((x2 * k, y2 * k + av, z))


@organique("sabot")
def sabot(o, p):
    corne_, poil = A(o, p, "brillant"), B(o, p, "mat")
    acc = C(o, p, "metal")
    L, e, v = p.long, p.epais, p.variante
    n = 10 + int(p.detail * 8)

    def jambe(c, k, h, r=0.42):
        c = V(c)
        o.tube(poil, [c, c + V((0.03, 0.08, h * 0.5)), c + V((0.1, 0.15, h))], lambda t: e * k * r * (1 - 0.12 * math.sin(math.pi * t)), 12)
        for i in range(n):
            a_ = i / n * TAU
            _meche(o, poil, c + V((math.cos(a_) * r * k * e * 0.85, math.sin(a_) * r * k * e * 0.85, 0.2 * k)),
                   (math.cos(a_) * 0.5, math.sin(a_) * 0.5, -1), 0.13 * k, p.u(0.32, 0.55) * k)

    def stries_corne(c, k, x, rx):
        for i in range(2 + int(p.detail * 2)):
            z = c[2] + k * (0.14 + 0.13 * i)
            o.tube(poil, [(c[0] + x * k + rx * k * math.sin(a_), c[1] - k * (0.66 - 0.55 * (z - c[2]) / k * 0.5) * math.cos(a_), z) for a_ in (-1.1, -0.55, 0, 0.55, 1.1)], 0.016, 3)

    if v == 1:  # sabot fendu avec sa cheville
        _sabot(o, p, corne_, (0, 0, 0), 1.25 * e, True, L)
        jambe((0, 0.1, 0.8 * e * L), 1.15, 1.0 * L, 0.48)
        o.tube(acc, [(0, -0.72 * e, 0.03), (0, -0.58 * e, 0.4 * e * L)], 0.03, 4)
    elif v == 2:  # sabot de cheval et son fer
        _sabot(o, p, corne_, (0, 0, 0.14), 1.2 * e, False, 1.25 * L)
        jambe((0, 0.1, 0.14 + 1.05 * e * L), 0.98, 0.85)
        fer = []
        for i in range(17):
            a_ = math.radians(125 + 290 * i / 16)
            fer.append((math.cos(a_) * 0.86 * e, math.sin(a_) * 0.72 * e - 0.02, 0.09))
        o.tube(acc, fer, 0.11, 6, 0.9)
        for i in (3, 5, 7, 9, 11, 13):
            o.boule(acc, V(fer[i]) * 1.0 + V((math.cos(math.radians(125 + 290 * i / 16)) * 0.1, math.sin(math.radians(125 + 290 * i / 16)) * 0.1, 0.01)), 0.05, 0, 1)
    elif v == 3:  # paire de sabots liés
        for s in (-1, 1):
            c = (s * 0.68, -0.06 * s, 0)
            _sabot(o, p, corne_, c, 0.9 * e, True, L)
            o.tube(poil, [(s * 0.68, 0.05, 0.6 * e * L), (s * 0.35, 0.1, 1.2 * L), (s * 0.04, 0.1, 1.65 * L)], lambda t: 0.3 * e * (1 - 0.45 * t), 10)
            for i in range(n // 2 + 2):
                a_ = i / (n // 2 + 2) * TAU
                _meche(o, poil, (s * 0.68 + math.cos(a_) * 0.27 * e, math.sin(a_) * 0.27 * e, 0.72 * e * L), (math.cos(a_) * 0.6, math.sin(a_) * 0.6, -1), 0.11, 0.35)
        for k in range(2):
            tore(acc, (0, 0.1, 1.55 * L + 0.13 * k), 0.27, 0.07, (0, 0, 1), 14, 5)
        tore(acc, (0, 0.1, 1.96 * L), 0.19, 0.05, (0, 1, 0), 12, 4)
    else:  # sabot tranché net, monté en trophée
        _sabot(o, p, corne_, (0, 0, 0.3), 1.2 * e, True, L)
        o.tube(poil, [(0, 0.1, 0.3 + 0.82 * e * L), (0.02, 0.15, 0.3 + 1.35 * e * L)], lambda t: 0.4 * e * (1 - 0.1 * t), 14)
        z = 0.3 + 1.35 * e * L
        tore(acc, (0.02, 0.15, z), 0.38 * e, 0.09, (0, 0, 1), 18, 5)
        o.tour(acc, [(0.3 * e, z), (0.18, z + 0.16), (0, z + 0.2)], 14, (0.02, 0.15, 0))
        tore(acc, (0.02, 0.15, z + 0.34), 0.17, 0.045, (0, 1, 0), 12, 4)
        o.tour(poil, [(0, 0.0), (1.05, 0.0), (1.1, 0.14), (0.95, 0.29), (0, 0.3)], 18)
        couronne_poils(o, p, poil, (0, 0.1, 0.3 + 0.85 * e * L), (0, 0, -1), 0.42 * e, 0.4, n, 0.1)
