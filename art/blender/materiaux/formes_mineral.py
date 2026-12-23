"""Formes minérales : minéraux, métaux, objets brisés, essences (39 formes, 4 variantes chacune).

Conventions : couleurs p.c = principale, secondaire, accent. `lueur` allume une partie précise de chaque forme.
Les objets « de face » sont dessinés dans le plan XZ (face vers -Y) puis tournés vers la caméra par `vers_camera`.
"""
import math

from mathutils import Matrix, Vector

from base import Objet, forme

TAU = math.tau
CAM = 0.55  # angle (radians) qui tourne une face -Y vers la caméra


# ------------------------------------------------------------------ outils

def V(x, y, z):
    return Vector((x, y, z))


def var(p):
    return (p.variante - 1) % 4


def clair(rgb, k=0.3):
    return tuple(int(v + (255 - v) * k) for v in rgb)


def sombre(rgb, k=0.3):
    return tuple(int(v * (1 - k)) for v in rgb)


def lum(o, p, partie, rgb, fini="satin", lisse=True):
    """Partie qui s'allume quand le matériau a `lueur`."""
    return o.bm(partie, rgb, "lueur" if p.lueur else fini, lisse)


def nb(p, a, b):
    """Nombre d'éléments selon le détail."""
    return int(round(a + (b - a) * p.detail))


def vers_camera(o, angle=CAM):
    m = Matrix.Rotation(angle, 4, "Z")
    for bm, *_ in o.parties.values():
        for v in bm.verts:
            v.co = m @ v.co


def etirer(o, sx=1.0, sy=1.0, sz=1.0):
    for bm, *_ in o.parties.values():
        for v in bm.verts:
            v.co = V(v.co.x * sx, v.co.y * sy, v.co.z * sz)


def pencher(verts, rx=0.0, ry=0.0, rz=0.0, pos=(0, 0, 0), ech=1.0, pivot=(0, 0, 0)):
    Objet.transformer(verts, pos, (rx, ry, rz), ech, pivot)
    return verts


def tore(bm, R, r, n=24, m=6, centre=(0, 0, 0), rot=(0, 0, 0), ech=(1, 1, 1), arc=TAU, debut=0.0):
    """Anneau (ou arc) autour de Z puis orienté par rot."""
    ferme = arc >= TAU - 1e-3
    nn = n if ferme else n + 1
    an = []
    for i in range(nn):
        a = debut + arc * i / n
        an.append([bm.verts.new(((R + r * math.cos(b)) * math.cos(a), (R + r * math.cos(b)) * math.sin(a),
                                 r * math.sin(b))) for b in (k / m * TAU for k in range(m))])
    for i in range(n):
        a, b = an[i], an[(i + 1) % nn]
        for k in range(m):
            bm.faces.new((a[k], b[k], b[(k + 1) % m], a[(k + 1) % m]))
    if not ferme:
        bm.faces.new(an[0])
        bm.faces.new(list(reversed(an[-1])))
    vs = [v for a in an for v in a]
    Objet.transformer(vs, centre, rot, ech)
    return vs


def debout(bm, contour, ep, y=0.0, bombe=None):
    """Plaque verticale : contour [(x, z)], centrée en profondeur sur y. bombe(x, z) = relief vers la caméra."""
    vs = Objet.plaque(bm, contour, ep, bombe)
    for v in vs:
        v.co = V(v.co.x, y + ep / 2 - v.co.z, v.co.y)
    return vs


def disque(n, rx, rz=None, cx=0.0, cz=0.0, a0=0.0):
    rz = rx if rz is None else rz
    return [(cx + rx * math.cos(a0 + i / n * TAU), cz + rz * math.sin(a0 + i / n * TAU)) for i in range(n)]


def etoile(n, r1, r2, cx=0.0, cz=0.0):
    return [(cx + (r1 if i % 2 == 0 else r2) * math.cos(math.pi / 2 + i * math.pi / n),
             cz + (r1 if i % 2 == 0 else r2) * math.sin(math.pi / 2 + i * math.pi / n)) for i in range(2 * n)]


def roche(p, bm, centre, rayon, bosse=0.18, coupes=7, sub=3, graine=None):
    """Caillou à facettes franches : icosphère cabossée puis rabotée par des plans."""
    r = rayon if isinstance(rayon, (tuple, list)) else (rayon,) * 3
    vs = Objet.boule(bm, (0, 0, 0), 1.0, bosse, sub, p.u(0, 40) if graine is None else graine, 1.7)
    for _ in range(coupes):
        n = V(p.u(-1, 1), p.u(-1, 1), p.u(-0.7, 1)).normalized()
        d = p.u(0.68, 0.9)
        for v in vs:
            e = v.co.dot(n) - d
            if e > 0:
                v.co -= n * e
    for v in vs:
        v.co = V(*centre) + V(v.co.x * r[0], v.co.y * r[1], v.co.z * r[2])
    return vs


def bille(bm, centre, rayon, sub=2):
    return Objet.boule(bm, centre, rayon, 0, sub)


def cyl(bm, a, b, r, cotes=8, r2=None):
    r2 = r if r2 is None else r2
    return Objet.tube(bm, [a, b], lambda t: r if t < 0.5 else r2, cotes)


def boite(bm, c, t, b=0.0, rot=(0, 0, 0)):
    return Objet.boite(bm, c, t, b, rot)


def trait(bm, pts, r, cotes=4):
    return Objet.tube(bm, pts, r, cotes)


def courbe(f, n):
    return [V(*f(i / n)) for i in range(n + 1)]


def bezier(a, b, c, n=8):
    a, b, c = V(*a), V(*b), V(*c)
    return [a * (1 - t) ** 2 + b * 2 * t * (1 - t) + c * t * t for t in (i / n for i in range(n + 1))]


def flamme(bm, base, h, r, courbure=0.2, cotes=6):
    b = V(*base)
    pts = [b + V(math.sin(t * 3.2) * courbure * t * h, 0, t * h) for t in (i / 5 for i in range(6))]
    return Objet.tube(bm, pts, lambda t: r * (math.sin(math.pi * (0.18 + 0.82 * t)) if t < 1 else 0), cotes)


def goutte(bm, centre, r, h=2.4, cotes=14):
    """Larme : bas rond, pointe en haut ; hauteur totale h * r."""
    profil = [(0, 0)]
    for i in range(1, 6):
        a = -math.pi / 2 + i / 5 * math.pi / 2
        profil.append((r * math.cos(a), r + r * math.sin(a)))
    for t in (0.2, 0.4, 0.6, 0.8):
        profil.append((r * (1 - t) ** 1.25, r + (h - 1) * r * t))
    profil.append((0, h * r))
    return Objet.tour(bm, profil, cotes, centre)


def etincelle(bm, centre, t):
    """Éclat à quatre branches, face à la caméra."""
    c = V(*centre)
    d, h = V(math.cos(CAM), math.sin(CAM), 0), V(0, 0, 1)
    for a, l in ((d, t * 0.6), (-d, t * 0.6), (h, t), (-h, t)):
        Objet.tube(bm, [c, c + a * l], lambda u: t * 0.13 * (1 - u), 4)


# ------------------------------------------------------------------ minéraux et métaux

@forme("minerai")
def minerai(o, p):
    v = var(p)
    r = o.bm("A", p.c[1], "mat", False)
    m = lum(o, p, "B", p.c[0], "metal", False)
    e = lum(o, p, "C", clair(p.c[2]), "brillant", False)
    ep, lo = p.epais, p.long
    if v == 0:  # bloc à pépites
        centres = [((0, 0, 0.6), (0.85 * lo, 0.7 * ep, 0.66))]
        roche(p, r, *centres[0])
        for i in range(nb(p, 5, 12)):
            a, h = -2.3 + i * 2.39996 % 3.6, p.u(-0.1, 0.9)
            d = V(math.cos(a) * math.cos(h), math.sin(a) * math.cos(h), math.sin(h))
            pos = V(d.x * 0.72 * lo, d.y * 0.6 * ep, 0.6 + d.z * 0.56)
            roche(p, m, pos, p.u(0.17, 0.3), 0.3, 5, 2)
            if i % 2 == 0:
                bille(e, pos + d * 0.2, 0.06, 1)
    elif v == 1:  # éperon dressé à filons
        def larg(t):
            return 0.55 * (1 - 0.55 * t ** 2)
        roche(p, r, (0, 0, 0.95), (0.6 * lo, 0.45 * ep, 1.1), 0.14, 9)
        def devant(x, z):
            q = 1 - (x / (0.6 * lo)) ** 2 - ((z - 0.95) / 1.1) ** 2
            return -0.43 * ep * math.sqrt(max(0.06, q))
        for x0, z0, x1, z1 in ((-0.42, 0.35, 0.3, 1.15), (0.3, 1.15, -0.05, 1.8), (0.3, 1.15, 0.5, 1.3))[:nb(p, 2, 3)]:
            pts = []
            for i in range(6):
                t = i / 5
                x = (x0 + (x1 - x0) * t) * lo + (0.09 if i % 2 else -0.05)
                z = z0 + (z1 - z0) * t
                pts.append(V(x, devant(x, z), z))
            Objet.tube(m, pts, lambda t: 0.06 + 0.06 * math.sin(math.pi * t), 5)
        for i, (x, z, t) in enumerate(((0.3, 1.15, 0.25), (-0.4, 0.4, 0.18), (-0.05, 1.75, 0.15), (0.45, 0.55, 0.14),
                                       (-0.3, 1.25, 0.12))[:nb(p, 3, 5)]):
            roche(p, m if i < 3 else e, (x * lo, devant(x * lo, z), z), t, 0.3, 5, 2)
        roche(p, r, (0.55 * lo, -0.1, 0.22), 0.32)
        roche(p, m, (-0.55 * lo, -0.25, 0.2), 0.22 * ep, 0.3, 5, 2)
    elif v == 2:  # tas de fragments
        places = [(-0.52, 0.05, 0.34, 0.46), (0.48, 0.12, 0.36, 0.5), (0.0, -0.36, 0.26, 0.36),
                  (0.0, 0.15, 0.82, 0.48), (0.72, -0.4, 0.17, 0.22)]
        for i, (x, y, z, t) in enumerate(places[:nb(p, 4, 5)]):
            c = V(x * lo, y, z * ep)
            roche(p, r, c, (t, t, t * 0.85 * ep), 0.2, 8, 2)
            for k in range(2 if i < 4 else 1):
                d = V((-0.55, 0.45)[k] + p.u(-0.2, 0.2), -0.75, (0.5, -0.05)[k] + p.u(0, 0.3)).normalized()
                q = c + V(d.x * t, d.y * t, d.z * t * ep) * 0.72
                roche(p, m, q, t * (0.46, 0.34)[k], 0.3, 5, 2)
                if k == 0:
                    bille(e, q + d * t * 0.42, 0.05, 1)
        for i in range(nb(p, 1, 4)):
            etincelle(e, (p.u(-0.8, 0.8) * lo, -0.7, p.u(0.5, 1.1)), 0.14)
    else:  # gangue et cubes métalliques
        roche(p, r, (0, 0.05, 0.32), (0.95 * lo, 0.75 * ep, 0.4), 0.15, 6)
        cubes = [(0, -0.05, 0.95, 0.62), (-0.52, 0, 0.7, 0.42), (0.52, -0.15, 0.66, 0.4), (0.3, 0.3, 1.2, 0.34),
                 (-0.25, -0.45, 0.6, 0.28), (-0.4, 0.3, 1.1, 0.26), (0.65, 0.25, 0.75, 0.24)]
        for i, (x, y, z, t) in enumerate(cubes[:nb(p, 4, 7)]):
            boite(m if i % 3 != 2 else e, (x * lo, y, z), (t, t, t * ep), t * 0.06,
                  (p.u(-0.5, 0.5), p.u(-0.5, 0.5), p.u(0, 1.5)))


def _lingot_un(bm, mb, p, centre, L, l, h, rz=0.0, poincon=True):
    """Lingot à flancs inclinés, avec poinçon en relief."""
    vs = boite(bm, (0, 0, 0), (L, l, h))
    for q in vs:
        if q.co.z > 0:
            q.co.x *= 0.8
            q.co.y *= 0.68
    aretes = list({a for q in vs for a in q.link_edges})
    import bmesh
    vs = bmesh.ops.bevel(bm, geom=aretes, offset=h * 0.12, segments=3, affect="EDGES")["verts"]
    pencher(vs, rz=rz, pos=centre)
    if poincon:
        m = Matrix.Rotation(rz, 4, "Z")
        c = V(*centre)
        z = h / 2 + 0.015
        r = l * 0.2
        los = [(r * 1.3, 0), (0, r), (-r * 1.3, 0), (0, -r)]
        trait(mb, [c + m @ V(x, y, z) for x, y in los + los[:1]], h * 0.09)
        for k in range(nb(p, 0, 3)):
            for s in (-1, 1):
                x = s * (r * 1.7 + k * r * 0.4)
                trait(mb, [c + m @ V(x, -r * 0.7, z), c + m @ V(x, r * 0.7, z)], h * 0.07)


@forme("lingot")
def lingot(o, p):
    v = var(p)
    a = o.bm("A", p.c[0], "metal", True)
    b = lum(o, p, "B", clair(p.c[2], 0.2), "metal", False)
    L, h = 1.7 * p.long, 0.5 * p.epais
    l = 0.8
    if v == 0:  # un gros lingot, dressé en appui sur un second bout de métal
        _lingot_un(a, b, p, (0, 0, h / 2), L, l, h * 1.1, -0.45)
    elif v == 1:  # pile de trois
        for c in ((0, -0.43, h / 2), (0, 0.43, h / 2)):
            _lingot_un(a, b, p, c, L, l, h, 0.0, False)
        _lingot_un(a, b, p, (0, 0, h * 1.52), L, l, h, p.u(-0.12, 0.12))
        vers_camera(o, -0.45)
    elif v == 2:  # pain rond coulé
        R = 0.8
        H = 0.5 * p.epais
        vs = Objet.tour(a, [(0, 0), (R * 0.86, 0), (R, H * 0.35), (R * 0.82, H), (R * 0.7, H * 1.02),
                            (R * 0.62, H * 0.86), (0, H * 0.86)], 24)
        etirer(o, p.long, 1, 1)
        tore(b, R * 0.3, 0.05, 20, 4, (0, 0, H * 0.88), ech=(p.long, 1, 1))
        for i in range(nb(p, 3, 8)):
            t = i / nb(p, 3, 8) * TAU
            trait(b, [V(math.cos(t) * R * 0.36 * p.long, math.sin(t) * R * 0.36, H * 0.88),
                      V(math.cos(t) * R * 0.55 * p.long, math.sin(t) * R * 0.55, H * 0.88)], 0.035)
        pencher([q for q in vs], 0)
        # une goutte de coulée à côté
        roche(p, b, (0.75 * p.long, -0.65, 0.14), 0.2, 0.2, 2, 2)
    else:  # barreaux croisés liés d'un feuillard
        T, H = 0.36 * p.epais, 0.34 * p.epais
        for (x, y, z, rz) in ((0, -0.28, H / 2, 0.0), (0, 0.28, H / 2, 0.0), (0, -0.28, H * 1.55, 0),
                              (0, 0.28, H * 1.55, 0)):
            boite(a, (x + p.u(-0.06, 0.06), y, z), (L * 1.1, 0.48, H), H * 0.14, (0, 0, rz))
        for x in [-0.42 * p.long, 0.42 * p.long][:2]:
            boite(b, (x, 0, H * 1.06), (0.16 + 0.04 * T, 1.1, H * 2.16), 0.04)
        for i in range(nb(p, 0, 3)):
            boite(b, (-0.14 + i * 0.14, 0, H * 2.08), (0.05, 0.6, 0.05))
        vers_camera(o, -0.55)


@forme("poudre_tas")
def poudre_tas(o, p):
    v = var(p)
    a = lum(o, p, "A", p.c[0], "mat", False)
    g = lum(o, p, "B", clair(p.c[2], 0.15), "brillant", False)
    s = o.bm("C", p.c[1], "satin", True)
    R, H = 0.85 * p.long, 0.7 * p.epais

    def tas(cx, cy, z, r, h):
        vs = Objet.tour(a, [(0, z), (r, z), (r * 0.82, z + h * 0.18), (r * 0.52, z + h * 0.52),
                            (r * 0.24, z + h * 0.84), (0, z + h)], 22, (cx, cy, 0))
        Objet.bruit(vs, 0.055, 5.0, p.u(0, 9))
        for _ in range(int(nb(p, 14, 34) * min(1.0, r / R + 0.1))):
            t, d = p.u(0, TAU), p.u(0.1, 1.08)
            hz = z + h * max(0, (1 - d)) ** 0.85 + 0.02
            roche(p, g, (cx + math.cos(t) * d * r, cy + math.sin(t) * d * r, hz), p.u(0.025, 0.06), 0.3, 2, 1)

    if v == 0:  # cône et petite pelle
        tas(0, 0, 0, R, H * 1.15)
        vs = []
        pts = [(0.35, -0.75, 0.1), (0.85, -0.62, 0.16), (1.2, -0.52, 0.34)]
        trait(s, [V(*q) for q in pts], 0.075, 8)
        vs = Objet.boule(s, (0, 0, 0), (0.28, 0.2, 0.09), 0, 2)
        pencher(vs, rz=0.25, pos=(0.2, -0.8, 0.09))
        bille(a, (0.18, -0.8, 0.17), (0.18, 0.13, 0.08), 2)
    elif v == 1:  # sur un papier plié aux coins relevés
        Objet.nappe(s, lambda u, w: ((u - 0.5) * 2.3 * p.long, (w - 0.5) * 2.0,
                                     0.3 * ((u - 0.5) ** 2 + (w - 0.5) ** 2) ** 1.6 * 4), 6, 6, 0.035)
        tas(0, 0, 0.04, R * 0.82, H)
        tas(0.55 * p.long, -0.45, 0.05, R * 0.26, H * 0.3)
    elif v == 2:  # bol et cuillère
        h = 0.55
        Objet.tour(s, [(0, 0), (R * 0.55, 0), (R * 0.95, h * 0.6), (R * 1.02, h), (R * 0.9, h * 1.02),
                       (R * 0.82, h * 0.75), (0, h * 0.45)], 24)
        tas(0, 0, h * 0.7, R * 0.9, H * 0.85)
        trait(s, [V(0.2, -0.15, h + H * 0.35), V(0.65, -0.35, h + H * 0.8), V(1.0, -0.5, h + H * 1.15)], 0.07, 8)
    else:  # bourse couchée d'où la poudre s'échappe
        vs = Objet.tour(s, [(0, -0.05), (0.42, 0), (0.55, 0.3), (0.48, 0.68), (0.25, 0.95), (0.23, 1.05),
                            (0.34, 1.2), (0.29, 1.22), (0.17, 1.06)], 16)
        pencher(vs, ry=1.85, pos=(-0.95, 0.15, 0.6), ech=(1, p.epais ** 0.3, 1))
        tore(g, 0.25, 0.045, 16, 4, (0.02, 0.15, 0.3), (0, 1.85, 0))
        tas(0.48 * p.long, -0.12, 0, R * 0.68, H * 0.85)
        for i in range(nb(p, 2, 5)):
            roche(p, a, (0.05 + i * 0.11, -0.05 - i * 0.02, 0.12), 0.13 - i * 0.012, 0.3, 2, 2)


@forme("pierre_bloc")
def pierre_bloc(o, p):
    v = var(p)
    a = o.bm("A", p.c[0], "mat", False)
    b = o.bm("B", p.c[1], "mat", False)
    c = lum(o, p, "C", p.c[2], "satin", False)
    lo, ep = p.long, p.epais

    def bloc(bm, centre, taille, rz=0.0, casse=0.07):
        vs = Objet.boule(bm, (0, 0, 0), 1.0, 0, 3)
        for q in vs:
            d = q.co.normalized()
            k = max(abs(d.x), abs(d.y), abs(d.z))
            d = V(*(max(-0.93, min(0.93, c / k * 1.12)) for c in d))
            q.co = V(d.x * taille[0], d.y * taille[1], d.z * taille[2]) / 1.86
        Objet.bruit(vs, casse, 2.4, p.u(0, 30))
        pencher(vs, rz=rz, pos=centre)

    def veine(z, x0, x1, y, r=0.035):
        pts = [V(x0 + (x1 - x0) * t, y - p.u(0, 0.025), z + p.u(-0.09, 0.09)) for t in (0, 0.25, 0.5, 0.75, 1)]
        Objet.tube(c, pts, lambda t: r * (0.4 + math.sin(math.pi * t)), 4)

    if v == 0:  # moellon taillé, marques de ciseau
        L, l, h = 1.45 * lo, 1.0 * ep, 0.95
        bloc(a, (0, 0, h / 2), (L, l, h))
        for i in range(nb(p, 2, 6)):
            x = -L * 0.35 + i * L * 0.13
            trait(b, [V(x, -l / 2 - 0.02, h * 0.3), V(x + 0.14, -l / 2 - 0.02, h * 0.55)], 0.028)
        veine(h * 0.75, -L * 0.45, L * 0.45, -l / 2 - 0.03)
        roche(p, b, (L * 0.45, -l * 0.62, 0.14), 0.2)
        roche(p, a, (L * 0.15, -l * 0.7, 0.09), 0.12, 0.3, 3, 2)
        vers_camera(o, 0.12)
    elif v == 1:  # rocher arrondi à strates
        g = p.u(0, 10)
        H, R = 1.5 * ep ** 0.5, 0.88
        niveaux = (0.0, 0.2, 0.36, 0.48, 0.66, 0.76, 0.9, 1.0)
        for i, (t0, t1) in enumerate(zip(niveaux, niveaux[1:])):
            prof = []
            for t in (t0, (t0 + t1) / 2, t1):
                prof.append((R * math.sqrt(max(0.04, 1 - (t * 1.7 - 0.75) ** 2)), t * H))
            vs = Objet.tour((a, b, a, c, a, b, a)[i], [(0, prof[0][1])] + prof + [(0, prof[-1][1])], 18)
            Objet.bruit(vs, 0.1, 1.5, g)
            for q in vs:
                q.co.x = q.co.x * lo + q.co.z * 0.12
                q.co.y *= 0.8
        roche(p, b, (0.75 * lo, -0.55, 0.16), 0.22)
    elif v == 2:  # dalles empilées
        z = 0
        for i in range(nb(p, 3, 4)):
            h = 0.32 * ep
            L = (1.6 - i * 0.2) * lo
            bloc(a if i % 2 == 0 else b, (p.u(-0.1, 0.1), p.u(-0.06, 0.06), z + h / 2), (L, 1.0 - i * 0.1, h),
                 p.u(-0.25, 0.25), 0.05)
            z += h * 1.02
        veine(z - 0.16 * ep, -0.4 * lo, 0.4 * lo, -0.42)
        veine(0.16 * ep, -0.65 * lo, 0.65 * lo, -0.55)
    else:  # orgues hexagonales
        places = [(0, 0, 1.6), (-0.46, 0.04, 1.05), (0.45, 0.1, 1.25), (-0.2, -0.42, 0.72), (0.27, -0.38, 0.46),
                  (0.08, 0.44, 1.35), (-0.62, -0.36, 0.38)]
        for i, (x, y, h) in enumerate(places[:nb(p, 5, 7)]):
            h *= lo
            x, y = x * ep, y * ep
            bm = a if i % 3 != 1 else b
            Objet.tour(bm, [(0, 0), (0.27 * ep, 0), (0.27 * ep, h - 0.05), (0.24 * ep, h), (0, h + p.u(-0.02, 0.05))],
                       6, (x, y, 0))
            Objet.tour(c, [(0.15 * ep, h + 0.005), (0.14 * ep, h + 0.055), (0, h + 0.07)], 6, (x, y, 0))


def _gemme_brute_piece(p, bm, base, d, r, h, cotes=6):
    """Prisme brut irrégulier à sommet tronqué."""
    d = V(*d).normalized()
    u = d.orthogonal().normalized()
    w = d.cross(u)
    an = []
    for t, k in ((0, 0.75), (0.45, 1.05), (0.8, 0.82), (1.0, 0.3)):
        an.append([bm.verts.new(V(*base) + d * (h * t + p.u(-0.07, 0.07) * h) +
                                (u * math.cos(i / cotes * TAU) + w * math.sin(i / cotes * TAU)) *
                                r * k * p.u(0.8, 1.2)) for i in range(cotes)])
    for a, b in zip(an, an[1:]):
        for i in range(cotes):
            bm.faces.new((a[i], a[(i + 1) % cotes], b[(i + 1) % cotes], b[i]))
    bm.faces.new(an[-1])
    bm.faces.new(list(reversed(an[0])))


@forme("gemme_brute")
def gemme_brute(o, p):
    v = var(p)
    g = lum(o, p, "A", p.c[0], "brillant", False)
    g2 = o.bm("B", clair(p.c[0], 0.45), "brillant", False)
    r = o.bm("C", p.c[1], "mat", False)
    lo, ep = p.long, p.epais
    if v == 0:  # grosse gemme brute sur sa gangue
        roche(p, r, (0, 0, 0.2), (0.75, 0.62, 0.28))
        roche(p, g, (0, -0.02, 0.9), (0.58 * ep, 0.52 * ep, 0.75 * lo), 0.22, 13, 3)
        for i in range(nb(p, 2, 6)):
            a = i * 2.4 - 1.9
            _gemme_brute_piece(p, g2, (math.cos(a) * 0.45, math.sin(a) * 0.4, 0.22),
                               (math.cos(a) * 0.6, math.sin(a) * 0.6, 1), 0.13 * ep, 0.42)
    elif v == 1:  # longue pierre inclinée et satellites
        _gemme_brute_piece(p, g, (-0.3, 0, 0.1), (0.55, -0.1, 1), 0.42 * ep, 1.7 * lo, 6)
        _gemme_brute_piece(p, g2, (0.35, -0.2, 0.05), (0.8, -0.3, 0.55), 0.24 * ep, 0.85 * lo, 5)
        for i in range(nb(p, 1, 4)):
            x, y = ((-0.6, -0.3), (0.05, -0.55), (-0.7, 0.25), (0.6, 0.3))[i]
            roche(p, g2 if i % 2 else g, (x, y, 0.13), 0.17, 0.25, 6, 2)
        roche(p, r, (-0.2, 0.05, 0.1), (0.6, 0.5, 0.2))
    elif v == 2:  # demi-géode ouverte vers la caméra
        def coque(bm, R, prof, ep2):
            Objet.tour(bm, [(0, -prof), (R * 0.65, -prof * 0.75), (R * 0.95, -prof * 0.25), (R, 0.02), (R - ep2, 0.02),
                            (R * 0.6, -prof * 0.45), (0, -prof * 0.62)], 20)
        coque(r, 0.95, 0.75 * ep, 0.17)
        bas = list(r.verts)
        Objet.bruit(bas, 0.07, 2.8, p.u(0, 9))
        tore(g2, 0.77, 0.06, 24, 5, (0, 0, 0.0))
        for i in range(nb(p, 9, 15)):
            t = i * 2.39996
            d = 0.66 * math.sqrt((i + 0.3) / nb(p, 9, 15))
            base = (d * math.cos(t), d * math.sin(t), -0.46 * ep * (1 - d * d) - 0.05)
            Objet.cristal(g if i % 3 else g2, base, (-math.cos(t) * d * 0.55, -math.sin(t) * d * 0.55, 1),
                          p.u(0.13, 0.2) * (1.15 - d * 0.5), p.u(0.45, 0.75) * (1.1 - d * 0.6), 5, 0.4)
        tore(r, 0.93, 0.075, 24, 4, (0, 0, 0.0))
        m = Matrix.Rotation(CAM, 4, "Z") @ Matrix.Rotation(1.0, 4, "X")
        for bm, *_ in o.parties.values():
            for q in bm.verts:
                q.co = m @ V(q.co.x * lo, q.co.y, q.co.z)
        roche(p, r, (0.55, 0.05, -0.72), 0.3)
    else:  # nodule fendu d'où jaillissent des facettes
        roche(p, r, (0, 0.1, 0.52), (0.82 * lo, 0.66, 0.56), 0.18, 8)
        dirs = [(-0.1, -0.5, 1), (0.65, -0.6, 0.55), (-0.75, -0.45, 0.6), (0.3, -0.15, 1), (-0.5, 0.1, 1),
                (0.85, 0.05, 0.4), (0.1, -0.95, 0.3)]
        for i, d in enumerate(dirs[:nb(p, 4, 7)]):
            d = V(*d).normalized()
            _gemme_brute_piece(p, g if i % 3 != 2 else g2, V(0, 0.05, 0.55) + V(d.x * 0.35 * lo, d.y * 0.3, d.z * 0.3),
                               d, (0.26 if i < 2 else 0.19) * ep, 0.62 if i < 2 else 0.46)


def _taille(bm, bm2, contour, h_couronne, h_pavillon, table=0.56):
    """Gemme facettée : contour [(x, y)] ; les facettes alternent entre deux teintes."""
    n = len(contour)

    def anneau(k, z, decal=False):
        pts = contour
        if decal:
            pts = [((contour[i][0] + contour[(i + 1) % n][0]) / 2, (contour[i][1] + contour[(i + 1) % n][1]) / 2)
                   for i in range(n)]
        return [V(x * k, y * k, z) for x, y in pts]

    def face(q, i):
        cible = bm if i % 2 == 0 else bm2
        cible.faces.new([cible.verts.new(x) for x in q])

    g, m, t = anneau(1, 0), anneau(0.82, h_couronne * 0.62, True), anneau(table, h_couronne)
    for i in range(n):
        j = (i + 1) % n
        face((g[i], g[j], m[i]), 0)
        face((g[j], m[j], m[i]), 1)
        face((m[i], m[j], t[j]), 0)
        face((m[i], t[j], t[i]), 1)
    face(t, 0)
    pointe = V(0, 0, -h_pavillon)
    bas = anneau(0.5, -h_pavillon * 0.62, True)
    for i in range(n):
        j = (i + 1) % n
        face((g[j], g[i], bas[i]), i)
        face((bas[i], pointe, bas[j]), i + 1)
        face((bas[i], bas[j], g[j]), i + 1)


@forme("gemme_taillee")
def gemme_taillee(o, p):
    v = var(p)
    a = lum(o, p, "A", p.c[0], "brillant", False)
    b = o.bm("B", clair(p.c[0], 0.38), "brillant", False)
    s = o.bm("C", (255, 252, 240), "lueur", False)
    lo, ep = p.long, p.epais
    n = nb(p, 8, 12)
    if v == 0:  # brillant rond
        c = [(math.cos(i / n * TAU) * lo ** 0.5, math.sin(i / n * TAU) / lo ** 0.5) for i in range(n)]
    elif v == 1:  # taille émeraude
        w, h, k = 0.72, 1.15 * lo, 0.3
        c = [(w - k, -h), (w, -h + k), (w, h - k), (w - k, h), (-w + k, h), (-w, h - k), (-w, -h + k), (-w + k, -h)]
    elif v == 2:  # poire
        c = []
        m = 14
        for i in range(m):
            t = i / m * TAU + math.pi / 2
            x, y = math.cos(t), math.sin(t)
            pointe = max(0, y) ** 6
            c.append((x * 0.82 * (1 - 0.3 * pointe), y * (1 + pointe * 0.75 * lo) if y > 0 else y * 0.82))
    else:  # trillion (triangle bombé)
        c = []
        for i in range(3):
            a0, a1 = V(math.cos(math.pi / 2 + i * TAU / 3), math.sin(math.pi / 2 + i * TAU / 3), 0), \
                V(math.cos(math.pi / 2 + (i + 1) * TAU / 3), math.sin(math.pi / 2 + (i + 1) * TAU / 3), 0)
            for k in range(4):
                q = a0.lerp(a1, k / 4) * (1.15 + 0.18 * math.sin(math.pi * k / 4))
                c.append((q.x, q.y * (lo if q.y > 0 else 1)))
    _taille(a, b, c, 0.4 * ep, 0.7 * ep, 0.54 + 0.1 * (1 - p.detail))
    m = Matrix.Rotation(CAM * 0.8, 4, "Z") @ Matrix.Rotation(1.02, 4, "X") @ Matrix.Rotation((-0.35, 0.5, -0.4, 0)[v],
                                                                                              4, "Z")
    for bm, *_ in o.parties.values():
        for q in bm.verts:
            q.co = m @ q.co
    for i in range(nb(p, 1, 3)):
        av = set(a.verts), set(b.verts)
        _taille(a if i % 2 else b, b if i % 2 else a, [(math.cos(k / 6 * TAU), math.sin(k / 6 * TAU)) for k in range(6)],
                0.4, 0.6)
        neufs = [q for bm, anciens in zip((a, b), av) for q in bm.verts if q not in anciens]
        pencher(neufs, rx=0.75 - i * 0.2, rz=CAM + i, pos=((0.95, -0.95, 1.05)[i], (-0.35, -0.3, 0.1)[i],
                                                          (-0.85, -0.8, 0.25)[i]), ech=(0.27, 0.22, 0.17)[i])
    etincelle(s, (-0.5, -0.95, 0.42), 0.24)
    for i in range(nb(p, 0, 2)):
        etincelle(s, ((0.65, -0.75, -0.35), (0.45, -0.3, 0.8))[i], 0.14)


@forme("cristal")
def cristal(o, p):
    v = var(p)
    a = lum(o, p, "A", p.c[0], "brillant", False)
    b = o.bm("B", clair(p.c[0], 0.4), "brillant", False)
    r = o.bm("C", p.c[1], "mat", False)
    lo, ep = p.long, p.epais
    cr = Objet.cristal
    if v == 0:  # amas sur socle
        roche(p, r, (0, 0, 0.15), (0.82, 0.68, 0.25))
        cr(a, (0, 0.05, 0.15), (0.06, 0, 1), 0.27 * ep, 1.75 * lo)
        dirs = [(-0.55, -0.15, 1), (0.6, -0.1, 1), (0.1, -0.65, 1), (-0.2, 0.6, 1), (0.95, -0.4, 0.7),
                (-0.95, -0.35, 0.65), (0.5, 0.6, 0.9), (-0.4, -0.8, 0.6)]
        for i, d in enumerate(dirs[:nb(p, 3, 8)]):
            d = V(*d).normalized()
            cr(b if i % 2 == 0 else a, (d.x * 0.28, d.y * 0.25, 0.15), d, (0.19 if i < 3 else 0.13) * ep,
               (1.1 if i < 2 else 0.75) * lo)
    elif v == 1:  # grand cristal à deux pointes, penché, entouré d'éclats
        axe = V(0.3, -0.05, 1).normalized()
        L = 2.2 * lo
        c = V(0, 0, 1.15 * lo)
        Objet.tube(a, [c - axe * L / 2, c - axe * L * 0.24, c, c + axe * L * 0.24, c + axe * L / 2],
                   lambda t: 0 if t < 0.1 or t > 0.9 else 0.42 * ep, 6)
        for i in range(nb(p, 2, 6)):
            t = i * 2.3 + 0.4
            d = V(math.cos(t), math.sin(t) * 0.7, p.u(-0.4, 0.5)).normalized()
            q = c + V(d.x * 0.82, d.y * 0.82, d.z * 1.0)
            Objet.tube(b, [q - axe * 0.2, q, q + axe * 0.24], lambda s: 0.11 * ep if 0.2 < s < 0.8 else 0, 5)
        tore(r, 0.6 * ep, 0.035, 26, 4, (c.x, c.y, c.z - 0.1), (0.25, 0.2, 0))
    elif v == 2:  # éventail d'aiguilles
        roche(p, r, (0, 0, 0.14), (0.62, 0.45, 0.24))
        n = nb(p, 8, 17)
        for i in range(n):
            t = -1.25 + 2.5 * i / (n - 1) + p.u(-0.05, 0.05)
            d = (math.sin(t), p.u(-0.22, 0.12) * math.cos(t), math.cos(t))
            cr(a if i % 2 else b, (math.sin(t) * 0.2, p.u(-0.1, 0.1), 0.18), d, 0.085 * ep,
               (1.15 + 0.55 * math.cos(t) + p.u(-0.2, 0.2)) * lo, 5, 0.22)
        for i in range(nb(p, 2, 5)):
            cr(a, ((i - 2) * 0.17, -0.3, 0.12), ((i - 2) * 0.25, -0.6, 0.7), 0.07 * ep, 0.55, 5)
    else:  # deux cristaux croisés
        cr(a, (-0.55, 0.05, 0.1), (0.5, 0, 1), 0.3 * ep, 2.0 * lo)
        cr(b, (0.55, -0.12, 0.1), (-0.58, -0.05, 1), 0.24 * ep, 1.75 * lo)
        roche(p, r, (0, 0, 0.12), (0.85, 0.5, 0.24))
        for i in range(nb(p, 2, 7)):
            x = p.u(-0.7, 0.7)
            cr(a if i % 2 else b, (x, p.u(-0.4, -0.2), 0.15), (x * 0.7, -0.5, 1), 0.085 * ep, p.u(0.35, 0.6), 5)


# ------------------------------------------------------------------ runes, golems, braises, urnes

def _glyphe(bm, p, cx, cz, t, y, r=0.035, genre=None):
    """Rune tracée en traits anguleux dans le plan XZ (profondeur y, éventuellement fonction de x, z)."""
    modeles = [
        [[(0, -1), (0, 1)], [(0, 1), (0.6, 0.4), (0, 0)], [(0, 0), (0.6, -0.8)]],
        [[(-0.6, -1), (0, 1), (0.6, -1)], [(-0.35, -0.2), (0.35, -0.2)], [(0, -0.2), (0, -1)]],
        [[(0, -1), (0, 1)], [(-0.6, 1), (0, 0.35), (0.6, 1)], [(-0.4, -0.65), (0.4, -0.35)]],
        [[(-0.5, -1), (-0.5, 1), (0.5, 0.2), (-0.5, -0.1)], [(0.5, -1), (0.5, -0.3)]],
        [[(0, 1), (0.65, 0), (0, -1), (-0.65, 0), (0, 1)], [(0, 0.4), (0, -0.4)]],
    ]
    fy = y if callable(y) else (lambda x, z: y)
    for ligne in modeles[p.rng.randrange(5) if genre is None else genre]:
        pts = [(cx + x * t, cz + z * t) for x, z in ligne]
        for (x0, z0), (x1, z1) in zip(pts, pts[1:]):
            Objet.tube(bm, [V(x0, fy(x0, z0), z0), V(x1, fy(x1, z1), z1)], r, 4)


@forme("eclat_rune")
def eclat_rune(o, p):
    v = var(p)
    a = o.bm("A", p.c[0], "mat", False)
    b = o.bm("B", sombre(p.c[0], 0.35), "mat", False)
    g = lum(o, p, "C", clair(p.c[2], 0.1), "brillant", False)
    lo, ep = p.long, p.epais
    e = 0.3 * ep
    face = -e / 2 - 0.02
    if v == 0:  # éclat pointu à grande rune
        c = [(-0.42, 0), (0.45, 0.08), (0.7, 0.75), (0.5, 1.05), (0.62, 1.3), (0.15, 2.1 * lo), (-0.2, 1.55),
             (-0.58, 1.25), (-0.5, 0.85), (-0.72, 0.55)]
        debout(a, c, e)
        debout(b, [(x * 0.8 + 0.12, z * 0.82 + 0.12) for x, z in c], e * 0.8, e * 0.55)
        _glyphe(g, p, 0, 0.82, 0.38, face, 0.055)
        for i in range(nb(p, 0, 4)):
            x, z = ((-0.3, 0.25), (0.28, 0.3), (0.05, 1.48), (-0.18, 1.35))[i]
            boite(g, (x, face, z), (0.1, 0.06, 0.1), 0, (0, 0.78, 0))
        roche(p, b, (0.5, -0.2, 0.12), 0.18)
        roche(p, a, (-0.55, -0.15, 0.1), 0.14, 0.3, 3, 2)
    elif v == 1:  # galet runique gravé
        R = 0.82
        vs = Objet.boule(a, (0, 0, R * lo), (R, 0.34 * ep, R * lo), 0.07, 3, p.u(0, 9))
        for q in vs:
            if q.co.y < -0.24 * ep:
                q.co.y = -0.24 * ep
        y = -0.24 * ep - 0.02
        _glyphe(g, p, 0, R * lo, 0.34 * min(1, lo), y, 0.058)
        tore(b, 0.54, 0.035, 28, 4, (0, y + 0.015, R * lo), (math.pi / 2, 0, 0), (1, lo, 1))
        for i in range(nb(p, 0, 8)):
            t = i / max(1, nb(p, 0, 8)) * TAU
            bille(b, (math.cos(t) * 0.66, y + 0.04, R * lo + math.sin(t) * 0.66 * lo), 0.045, 1)
    elif v == 2:  # tablette brisée couverte de signes
        h = 1.75 * lo
        c = [(-0.7, 0), (0.7, 0), (0.72, h * 0.56), (0.42, h * 0.62), (0.5, h * 0.76), (0.1, h * 0.8),
             (0.14, h), (-0.45, h * 1.04), (-0.72, h * 0.9)]
        debout(a, c, e)
        boite(b, (0, 0, 0.08), (1.62, e * 1.7, 0.17), 0.04)
        n = nb(p, 2, 4)
        for i in range(n):
            z = 0.36 + i * (h * 0.66 / n)
            for j in range(3):
                _glyphe(g, p, -0.4 + j * 0.4, z, min(0.13, h * 0.27 / n), face, 0.028)
        _glyphe(g, p, -0.3, h * 0.85, 0.13, face, 0.03)
        fr = debout(a, [(-0.25, -0.2), (0.22, -0.16), (0.02, 0.24)], e * 0.8)
        pencher(fr, ry=0.6, pos=(0.85, -0.4, 0.18))
    else:  # trois éclats en lévitation autour d'un signe
        def eclat(bm, cx, cz, w, h, inc, y):
            vs = Objet.tube(bm, [V(0, 0, -h), V(0, 0, -h * 0.2), V(0, 0, h * 0.35), V(0, 0, h)],
                            lambda t: 0 if t < 0.1 or t > 0.9 else w * (1.0 if t < 0.5 else 0.85), 5, max(0.25, 0.5 * ep))
            pencher(vs, ry=inc, pos=(cx, y, cz))
        eclat(a, 0, 1.05, 0.55, 1.1 * lo, 0.12, 0.12)
        eclat(b, -0.78, 0.85, 0.24, 0.6 * lo, -0.4, -0.05)
        eclat(a, 0.76, 1.3, 0.2, 0.52 * lo, 0.5, -0.05)
        _glyphe(g, p, 0.02, 1.05, 0.33, -0.55 * ep * 0.65 - 0.1, 0.055)
        for i in range(nb(p, 2, 8)):
            t = i * 2.4
            bille(g, (math.cos(t) * 0.7, -0.15, 1.05 + math.sin(t) * 0.95), p.u(0.035, 0.07), 1)
    vers_camera(o, CAM * 0.75)


@forme("fragment_golem")
def fragment_golem(o, p):
    v = var(p)
    a = o.bm("A", p.c[0], "mat", False)
    b = o.bm("B", p.c[1], "mat", False)
    g = lum(o, p, "C", clair(p.c[2], 0.1), "brillant", False)
    mo = o.bm("D", sombre(p.c[2], 0.35), "mat", False)
    lo, ep = p.long, p.epais

    def pierre(bm, c, t, rz=0.0, ry=0.0):
        vs = boite(bm, (0, 0, 0), t, min(t) * 0.2)
        Objet.bruit(vs, min(t) * 0.09, 3.0, p.u(0, 30))
        pencher(vs, ry=ry, rz=rz, pos=c)

    def mousse(c, n, r):
        for _ in range(n):
            bille(mo, V(*c) + V(p.u(-r, r), p.u(-r, r) * 0.6, p.u(-0.03, 0.04)), (0.13, 0.11, 0.06), 2)

    if v == 0:  # main de pierre dressée
        pierre(a, (0, 0, 0.82), (0.95, 0.5 * ep, 0.85))
        pierre(b, (-0.03, 0, 0.18), (0.66, 0.48 * ep, 0.38))
        for i in range(4):
            x = -0.36 + i * 0.245
            h = (0.34, 0.44, 0.46, 0.36)[i] * lo
            pierre(a, (x, 0, 1.28 + h / 2), (0.22, 0.34 * ep, h), 0, (i - 1.5) * 0.04)
            pierre(b, (x + (i - 1.5) * 0.025, -0.08, 1.3 + h + 0.15), (0.21, 0.3 * ep, 0.3), 0, (i - 1.5) * 0.08)
            bille(g, (x, -0.2 * ep, 1.28), 0.055, 1)
        pierre(a, (-0.62, -0.05, 0.85), (0.3, 0.34 * ep, 0.5 * lo), 0, -0.7)
        pierre(b, (-0.84, -0.1, 1.23), (0.23, 0.29 * ep, 0.34), 0, -0.25)
        _glyphe(g, p, 0, 0.84, 0.24, -0.27 * ep - 0.02, 0.05)
        mousse((0.3, -0.1, 0.4), nb(p, 0, 5), 0.2)
    elif v == 1:  # torse fendu à cœur luisant
        for c, t, ry in (((-0.52, 0, 0.62), (0.6, 0.66, 1.15), -0.14), ((0.52, 0, 0.66), (0.62, 0.66, 1.05), 0.17),
                         ((0, 0.14, 0.2), (0.85, 0.55, 0.38), 0), ((-0.05, 0.08, 1.33), (0.95, 0.6, 0.36), 0.08)):
            pierre(a if c[2] > 0.5 and c[0] else b, (c[0], c[1], c[2] * lo), (t[0], t[1] * ep, t[2] * lo), 0, ry)
        _taille(g, g, disque(7, 0.34), 0.2, 0.25)
        for q in list(g.verts):
            q.co = V(q.co.x, -q.co.z - 0.12, q.co.y + 0.72 * lo)
        for i in range(nb(p, 3, 7)):
            t = i / nb(p, 3, 7) * TAU + 0.3
            trait(g, [V(math.cos(t) * 0.2, -0.2, 0.72 * lo + math.sin(t) * 0.2),
                      V(math.cos(t + 0.3) * 0.36, -0.2, 0.72 * lo + math.sin(t + 0.3) * 0.38),
                      V(math.cos(t) * 0.55, -0.34 * ep, 0.72 * lo + math.sin(t) * 0.55)], 0.03)
        mousse((-0.3, 0, 1.55 * lo), nb(p, 2, 7), 0.3)
    elif v == 2:  # tête de golem brisée
        h = lo ** 0.6
        roche(p, a, (0, 0.05, 0.92 * h), (0.82, 0.68 * ep, 0.78 * h), 0.12, 6, 2 + (p.detail > 2))
        roche(p, b, (0, -0.12, 0.36 * h), (0.62, 0.62 * ep, 0.34), 0.12, 7, 2)
        yf = -0.66 * ep
        for s in (-1, 1):
            pierre(b, (s * 0.33, yf, 1.17 * h), (0.6, 0.3, 0.24), 0, s * -0.22)
            boite(mo, (s * 0.3, yf + 0.02, 0.95 * h), (0.36, 0.1, 0.22), 0.04)
            if s < 0:
                bille(g, (s * 0.3, yf - 0.04, 0.95 * h), (0.13, 0.08, 0.085), 2)
            pierre(a, (s * 0.77, 0, 0.82 * h), (0.24, 0.42, 0.45), 0, s * 0.12)
        pierre(a, (0.0, yf - 0.03, 0.8 * h), (0.24, 0.24, 0.45), 0, 0)
        for i in range(4):
            boite(mo, (-0.3 + i * 0.2, yf - 0.04, 0.44 * h), (0.055, 0.1, 0.19))
        for i in range(nb(p, 2, 4)):
            pierre(b, (0.18 + i * 0.15, -0.05 + p.u(-0.1, 0.2), 1.62 * h - i * 0.13), (0.26, 0.4, 0.3), p.u(-1, 1),
                   p.u(-0.6, 0.6))
        mousse((-0.4, -0.15, 1.6 * h), nb(p, 2, 3), 0.14)
        _glyphe(g, p, -0.08, 1.45 * h, 0.11, -0.62 * ep, 0.032)
        roche(p, a, (0.8, -0.45, 0.14), 0.19, 0.2, 6, 2)
    else:  # articulation : blocs flottants liés par l'énergie
        pierre(a, (0, 0, 0.36), (0.92, 0.78 * ep, 0.62), 0.15, 0.05)
        pierre(b, (0.02, 0, 0.74), (0.62, 0.52 * ep, 0.2), 0.3)
        z = 1.1 + 0.45 * lo
        pierre(a, (0.12, 0, z), (0.78, 0.72 * ep, 0.62 * lo), -0.2, -0.18)
        pierre(b, (0.2, 0, z + 0.4 * lo), (0.9, 0.82 * ep, 0.22), -0.2, -0.18)
        bille(g, (0.04, 0, (0.84 + z - 0.3 * lo) / 2), 0.22, 2)
        for i in range(nb(p, 2, 5)):
            t = i * 2.2 - 2.0
            trait(g, [V(math.cos(t) * 0.22, math.sin(t) * 0.2, 0.82),
                      V(math.cos(t + 0.6) * 0.4, math.sin(t + 0.6) * 0.35, (0.82 + z - 0.3 * lo) / 2),
                      V(0.1 + math.cos(t) * 0.22, math.sin(t) * 0.2, z - 0.3 * lo)], 0.028)
        _glyphe(g, p, -0.05, 0.36, 0.16, -0.4 * ep - 0.05, 0.036)
        mousse((-0.25, -0.1, 0.68), nb(p, 1, 4), 0.14)
    vers_camera(o, CAM * 0.6)


@forme("braise")
def braise(o, p):
    v = var(p)
    n_ = o.bm("A", sombre(p.c[1], 0.45), "mat", False)
    f = lum(o, p, "B", p.c[0], "satin", True)
    f2 = lum(o, p, "C", p.c[2], "satin", True)
    lo, ep = p.long, p.epais

    def charbon(c, r, fissures=2):
        r = V(*(r if isinstance(r, tuple) else (r, r, r)))
        c = V(*c)
        g = p.u(0, 20)
        roche(p, n_, c, tuple(r), 0.2, 6, 3 if r.x > 0.5 else 2, g)
        for _ in range(fissures):
            t = p.u(-2.6, -0.3)
            h = p.u(-0.1, 0.9)
            pts = []
            for i in range(5):
                d = V(math.cos(t) * math.cos(h), math.sin(t) * math.cos(h), math.sin(h))
                pts.append(c + V(d.x * r.x, d.y * r.y, d.z * r.z) * 0.88)
                t += p.u(-0.35, 0.55)
                h += p.u(-0.4, 0.2)
            Objet.tube(f, pts, lambda t: 0.015 + 0.045 * math.sin(math.pi * t), 4)

    if v == 0:  # tas de charbons et flammèches
        for (x, y, z, r) in ((-0.55, 0, 0.28, 0.42), (0.5, 0.05, 0.3, 0.45), (0.0, -0.4, 0.22, 0.34),
                             (0.02, 0.15, 0.62, 0.42)):
            charbon((x * lo, y, z), (r, r, r * ep), nb(p, 2, 4))
        for i in range(nb(p, 2, 5)):
            x = (-0.1, 0.3, -0.42, 0.55, 0.05)[i]
            flamme(f2 if i % 2 == 0 else f, (x * lo, 0.05, 0.75 - abs(x) * 0.4), (0.85 - abs(x) * 0.6) * ep, 0.15,
                   p.u(-0.3, 0.3))
        for i in range(nb(p, 2, 8)):
            roche(p, f2, (p.u(-0.9, 0.9) * lo, p.u(-0.7, -0.4), 0.07), p.u(0.06, 0.11), 0.3, 2, 1)
    elif v == 1:  # un gros tison fendu
        charbon((0, 0, 0.78 * lo), (0.72 * ep, 0.6 * ep, 0.82 * lo), nb(p, 6, 10))
        for t, z in ((-1.6, 0.5), (-0.7, 1.0), (-2.4, 1.05)):
            roche(p, f2, (math.cos(t) * 0.55 * ep, math.sin(t) * 0.46 * ep, z * lo), 0.16, 0.3, 4, 2)
        flamme(f2, (0.05, 0, 1.35 * lo), 0.75, 0.24, 0.25)
        flamme(f, (-0.3, -0.05, 1.3 * lo), 0.45, 0.15, -0.3)
        charbon((0.75, -0.25, 0.18), 0.24, 1)
    elif v == 2:  # braisero de fer
        h = 0.55
        fer = o.bm("D", (62, 60, 66), "metal", True)
        Objet.tour(fer, [(0, h * 0.4), (0.5, h * 0.45), (0.9 * lo, h * 0.95), (0.98 * lo, h * 1.28), (0.86 * lo, h * 1.3),
                         (0.78 * lo, h * 1.0), (0, h * 0.85)], 14)
        for i in range(3):
            t = i / 3 * TAU - 1.3
            trait(fer, [V(math.cos(t) * 0.55, math.sin(t) * 0.55, h * 0.6), V(math.cos(t) * 0.62, math.sin(t) * 0.62, 0.3),
                        V(math.cos(t) * 0.85, math.sin(t) * 0.85, 0)], 0.085, 6)
        for (x, y, r) in ((-0.42, 0, 0.3), (0.4, -0.08, 0.32), (0.0, -0.4, 0.27), (0, 0.3, 0.34), (0, -0.02, 0.36)):
            charbon((x * lo, y, h * 1.22 + (0.18 if x == 0 and y > -0.1 else 0)), (r, r, r * 0.8), 2)
        for i in range(nb(p, 3, 6)):
            x = (0, -0.35, 0.36, -0.15, 0.2, 0.55)[i]
            flamme(f2 if i % 2 == 0 else f, (x * lo, 0.1 - abs(x) * 0.2, h * 1.35), (1.05 - abs(x)) * ep, 0.17,
                   p.u(-0.3, 0.3))
    else:  # bûches calcinées croisées
        def buche(a, b, r):
            a, b = V(*a), V(*b)
            vs = Objet.tube(n_, [a.lerp(b, i / 5) for i in range(6)], lambda t: r * p.u(0.88, 1.12), 8)
            Objet.bruit(vs, 0.035, 5.0)
            for bout, s in ((a, -1), (b, 1)):
                d = (b - a).normalized() * s
                Objet.tube(f, [bout, bout + d * 0.04], lambda t: r * 0.72, 8)
                Objet.tube(f2, [bout + d * 0.04, bout + d * 0.06], lambda t: r * 0.36, 8)
            for i in range(nb(p, 2, 3)):
                q = a.lerp(b, (i + 0.5) / nb(p, 2, 3))
                tore(f, r * 1.0, 0.025, 10, 3, q, (0, math.pi / 2, math.atan2((b - a).y, (b - a).x)),
                     arc=2.6, debut=p.u(1.5, 2.2))
        buche((-0.95 * lo, -0.35, 0.23), (0.9 * lo, 0.15, 0.3), 0.23 * ep)
        buche((-0.75 * lo, 0.45, 0.22), (0.7 * lo, -0.5, 0.62), 0.2 * ep)
        for i, x in enumerate((-0.05, 0.3, -0.35)[:nb(p, 2, 3)]):
            flamme(f2 if i % 2 == 0 else f, (x, 0, 0.55), (1.05, 0.7, 0.6)[i], 0.2, p.u(-0.3, 0.3))
        for i in range(nb(p, 3, 5)):
            charbon((p.u(-0.8, 0.8), p.u(-0.65, -0.4), 0.09), p.u(0.09, 0.14), 1)


@forme("cendre_urne")
def cendre_urne(o, p):
    v = var(p)
    a = o.bm("A", p.c[0], "satin", True)
    b = o.bm("B", p.c[1], "satin", True)
    c = o.bm("C", (158, 152, 148), "mat", False)
    g = lum(o, p, "D", p.c[2], "metal", True)
    ep, lo = p.epais, p.long
    w = 0.66 * ep

    def cendres(x, y, z, r, h):
        vs = Objet.tour(c, [(0, z), (r, z), (r * 0.6, z + h * 0.55), (0, z + h)], 16, (x, y, 0))
        Objet.bruit(vs, 0.045, 6.0)
        for _ in range(nb(p, 2, 9)):
            roche(p, c, (x + p.u(-r, r) * 0.6, y + p.u(-r, r) * 0.6, z + h * 0.45), p.u(0.04, 0.08), 0.3, 2, 1)

    if v == 0:  # urne à couvercle
        h = 1.45 * lo
        Objet.tour(a, [(0, 0), (w * 0.58, 0), (w * 0.5, h * 0.08), (w * 0.62, h * 0.16), (w, h * 0.42),
                       (w * 1.02, h * 0.62), (w * 0.72, h * 0.8), (w * 0.5, h * 0.84), (w * 0.58, h * 0.88),
                       (0, h * 0.88)], 20)
        Objet.tour(b, [(w * 0.64, h * 0.875), (w * 0.62, h * 0.93), (w * 0.34, h * 1.03), (w * 0.1, h * 1.06),
                       (w * 0.08, h * 1.1), (0, h * 1.1)], 20)
        bille(g, (0, 0, h * 1.17), 0.11)
        for z, r in ((h * 0.42, w * 1.0), (h * 0.66, w * 0.99), (h * 0.14, w * 0.62))[:nb(p, 2, 3)]:
            tore(g, r + 0.01, 0.04, 24, 4, (0, 0, z))
        for i in range(nb(p, 3, 7)):
            t = -2.6 + i * 2.2 / (nb(p, 3, 7) - 1)
            r = w * 1.05
            boite(g, (math.cos(t) * r, math.sin(t) * r, h * 0.54), (0.11, 0.11, 0.11), 0.01, (0.78, 0, t))
        cendres(w * 1.1, -0.45, 0, 0.26, 0.17)
    elif v == 1:  # amphore ouverte à deux anses
        h = 1.6 * lo
        Objet.tour(a, [(0, 0), (w * 0.45, 0), (w * 0.4, h * 0.05), (w * 0.95, h * 0.35), (w * 0.9, h * 0.55),
                       (w * 0.42, h * 0.74), (w * 0.4, h * 0.86), (w * 0.62, h), (w * 0.5, h * 1.0), (w * 0.3, h * 0.87),
                       (0, h * 0.84)], 20)
        for s in (-1, 1):
            trait(b, bezier((s * w * 0.55, 0, h * 0.96), (s * w * 1.5, 0, h * 0.95), (s * w * 0.82, 0, h * 0.58), 8),
                  0.085, 6)
        tore(b, w * 0.57, 0.055, 20, 5, (0, 0, h * 0.99))
        tore(g, w * 0.93, 0.045, 20, 4, (0, 0, h * 0.47))
        tore(g, w * 0.77, 0.035, 20, 4, (0, 0, h * 0.23))
        cendres(0, 0, h * 0.9, w * 0.46, 0.28)
        for i in range(nb(p, 3, 6)):
            _glyphe(g, p, -0.3 + i * 0.6 / (nb(p, 3, 6) - 1), h * 0.355, 0.06,
                    lambda x, z: -math.sqrt(max(0.01, (w * 0.97) ** 2 - x * x)), 0.022)
        vers_camera(o, 0.3)
    elif v == 2:  # coffret reliquaire entrouvert
        L, l, h = 1.45 * lo, 0.9 * ep, 0.75
        boite(a, (0, 0, h / 2 + 0.12), (L, l, h), 0.06)
        for x in (-1, 1):
            for y in (-1, 1):
                boite(g, (x * L / 2, y * l / 2, 0.1), (0.2, 0.2, 0.2), 0.05)
                boite(g, (x * L / 2, y * l / 2, h / 2 + 0.12), (0.09, 0.09, h), 0.02)
        boite(g, (0, -l / 2 - 0.01, h + 0.06), (L, 0.05, 0.09))
        cendres(0, -0.02, h + 0.05, min(L, l) * 0.48, 0.32)
        vs = boite(b, (0, 0, 0), (L * 1.04, l * 1.04, 0.22), 0.07)
        vs += boite(b, (0, 0, 0.14), (L * 0.7, l * 0.62, 0.14), 0.05)
        pencher(vs, rx=-1.05, pos=(0, l / 2 + 0.12, h + 0.52))
        _glyphe(g, p, 0, h * 0.55, 0.17, -l / 2 - 0.03, 0.035, 4)
        for i in range(nb(p, 0, 3)):
            for s in (-1, 1):
                bille(g, (s * (0.32 + i * 0.13) * lo, -l / 2 - 0.02, h * 0.55), 0.045, 1)
    else:  # urne renversée qui répand ses cendres
        h = 1.3 * lo
        vs = []
        for bm, prof in ((a, [(0, 0), (w * 0.6, 0), (w * 0.95, h * 0.35), (w * 0.82, h * 0.7), (w * 0.45, h * 0.88),
                              (w * 0.62, h), (w * 0.45, h * 0.97), (0, h * 0.9)]),
                         (g, [(w * 0.93, h * 0.3), (w * 1.02, h * 0.36), (w * 0.95, h * 0.43)]),
                         (b, [(w * 0.5, h * 0.95), (w * 0.67, h * 1.01), (w * 0.5, h * 1.02)])):
            vs += Objet.tour(bm, prof, 20)
        pencher(vs, ry=1.85, pos=(-h * 0.92, 0.1, w * 1.1))
        cendres(0.45, -0.05, 0, 0.62 * ep, 0.36)
        bille(c, (0.08, 0.04, 0.32), (0.22, 0.2, 0.14), 2)
        lid = Objet.tour(b, [(0, 0), (w * 0.6, 0.02), (w * 0.3, 0.2), (0.1, 0.22), (0.12, 0.32), (0, 0.34)], 16)
        pencher(lid, rx=1.1, pos=(0.5, -0.78, 0.33))


# ------------------------------------------------------------------ textiles

@forme("bobine_fil")
def bobine_fil(o, p):
    v = var(p)
    fil = lum(o, p, "A", p.c[0], "satin", True)
    fil2 = o.bm("B", clair(p.c[0], 0.22), "satin", True)
    bois = o.bm("C", (156, 112, 70) if v != 3 else p.c[1], "satin", True)
    d = o.bm("D", p.c[2], "metal", True)
    lo, ep = p.long, p.epais

    def bobine(h, r, joue):
        Objet.tour(bois, [(0, 0), (joue * 0.93, 0), (joue, 0.07), (joue * 0.93, 0.16), (r * 0.6, 0.18),
                          (r * 0.6, h - 0.18), (joue * 0.93, h - 0.16), (joue, h - 0.07), (joue * 0.93, h),
                          (0, h)], 20)
        Objet.tour(fil, [(r * 0.8, 0.17), (r, 0.26), (r * 1.04, h / 2), (r, h - 0.26), (r * 0.8, h - 0.17)], 20)
        n = nb(p, 4, 7)
        for i in range(n):
            z = 0.25 + (h - 0.5) * i / (n - 1)
            tore(fil2, r * (1.0 + 0.04 * math.sin(math.pi * i / (n - 1))), 0.026, 16, 3, (0, 0, z),
                 (p.u(-0.05, 0.05), p.u(-0.05, 0.05), 0))
        tore(bois, joue * 0.25, 0.04, 16, 4, (0, 0, h))

    if v == 0:  # bobine debout, brin libre et aiguille plantée
        h, r = 1.5 * lo, 0.52 * ep
        bobine(h, r, r + 0.2)
        trait(fil, [V(0.1, -r, h * 0.62), V(0.55, -r - 0.18, h * 0.3), V(0.75, -r - 0.1, 0.03), V(1.1, -r - 0.2, 0.03)],
              0.028)
        trait(d, [V(-r * 0.2, -r * 0.9, h * 0.4), V(-r - 0.45, -r - 0.25, h * 0.92)], 0.032, 6)
        tore(d, 0.08, 0.025, 12, 4, (-r - 0.49, -r - 0.27, h * 0.95), (math.pi / 2, 0.7, 0.3))
    elif v == 1:  # bobine couchée en diagonale
        h, r = 1.55 * lo, 0.55 * ep
        bobine(h, r, r + 0.22)
        m = Matrix.Rotation(-0.35, 4, "Z") @ Matrix.Rotation(math.pi / 2 - 0.16, 4, "Y")
        for bm, *_ in o.parties.values():
            for q in bm.verts:
                q.co = m @ q.co
        trait(fil, bezier((0.8 * lo, -r, 0.1), (0.4, -r - 0.8, -r - 0.2), (-0.5, -r - 0.45, -r - 0.15), 9), 0.035)
    elif v == 2:  # écheveau torsadé
        h = 1.9 * lo
        for k in range(nb(p, 6, 9)):
            a0 = k / nb(p, 6, 9) * TAU

            def brin(t, a0=a0):
                r = (0.14 + 0.36 * math.sin(math.pi * t) ** 0.6) * ep
                t2 = a0 + t * 3.6
                return (math.cos(t2) * r + (t - 0.5) * 0.7, math.sin(t2) * r, 0.1 + t * h)
            Objet.tube(fil if k % 2 == 0 else fil2, courbe(brin, 14),
                       lambda t: (0.06 + 0.075 * math.sin(math.pi * t)) * ep ** 0.5, 5)
        for t in (0.04, 0.96):
            tore(d, 0.18 * ep, 0.075, 12, 4, ((t - 0.5) * 0.7, 0, 0.1 + t * h), (0, 0.33, 0))
        boite(bois, (0.02, -0.52 * ep, 0.1 + h * 0.5), (0.55, 0.07, 0.36), 0.03, (0, -0.35, 0))
    else:  # pelote et aiguilles
        R = 0.7
        bille(fil, (0, 0, R), R * 0.93, 3)
        for k in range(nb(p, 7, 11)):
            tore(fil if k % 3 else fil2, R * 0.95, 0.045, 16, 3, (0, 0, R), (p.u(-1.4, 1.4), p.u(-1.4, 1.4), p.u(0, 3)))
        for s in (-1, 1):
            a, b = V(s * 0.75 * lo, -0.35, 0.2), V(-s * 0.75 * lo, 0.1, 1.75 * lo)
            trait(bois, [a, b], 0.05 * ep, 7)
            bille(d, b, 0.11, 2)
        trait(fil2, bezier((0.3, -0.65, 0.55), (0.6, -1.1, -0.1), (1.25, -0.55, 0.05), 9), 0.04)


def _rouleau(bm, bord, centre, L, R, tours=2.6):
    """Rouleau couché selon X : cylindre + spirale en relief aux deux bouts."""
    c = V(*centre)
    Objet.tube(bm, [c + V(-L / 2, 0, 0), c + V(-L * 0.46, 0, 0), c + V(0, 0, 0), c + V(L * 0.46, 0, 0),
                    c + V(L / 2, 0, 0)], lambda t: R * 0.95 if t in (0, 1) else R, 14)
    for s in (-1, 1):
        pts = []
        for i in range(21):
            t = i / 20
            a = t * tours * TAU
            r = R * (0.1 + 0.82 * t)
            pts.append(c + V(s * (L / 2 + 0.015), math.cos(a) * r, math.sin(a) * r))
        Objet.tube(bord, pts, R * 0.065, 3)


@forme("rouleau_tissu")
def rouleau_tissu(o, p):
    v = var(p)
    a = o.bm("A", p.c[0], "mat", True)
    b = o.bm("B", p.c[1], "mat", True)
    c = lum(o, p, "C", p.c[2], "satin", True)
    lo, ep = p.long, p.epais

    def lisere(f, u0, n=14, r=0.035):
        trait(c, [V(*f(u0, i / n)) + V(0, 0, 0.06) for i in range(n + 1)], r)

    if v == 0:  # rouleau à pan drapé
        R, L = 0.45 * ep, 1.7 * lo
        _rouleau(a, b, (0, 0.25, R + 0.04), L, R)

        def pan(u, w):
            x = (u - 0.5) * L * 0.94
            t = w * 1.0
            y = 0.25 - R * math.sin(min(t, 0.5) * math.pi) - max(0, t - 0.5) * 1.5
            z = R + 0.04 + R * math.cos(min(t, 0.5) * math.pi) * 1.04 - max(0, t - 0.5) * 0.02
            if t > 0.5:
                z = 0.04 + 0.05 * math.sin(u * 11) * (t - 0.5)
                y = 0.25 - R - (t - 0.5) * 1.3
            elif t > 0.34:
                z = (R + 0.04) * (1 - (t - 0.34) / 0.16) + 0.04 * (t - 0.34) / 0.16 if t > 0.4 else z
            return (x, y, z)
        Objet.nappe(a, pan, 8, 12, 0.04)
        for i, u in enumerate((0.08, 0.92, 0.17, 0.83)[:nb(p, 2, 4)]):
            lisere(pan, u)
        for s in (-0.22, 0.22):
            tore(c, R + 0.02, 0.045, 16, 3, (s * L, 0.25, R + 0.04), (0, math.pi / 2, 0))
    elif v == 1:  # pile pliée
        z = 0
        for i in range(nb(p, 3, 5)):
            h = 0.3 * ep
            bm = (a, b, c)[i % 3]
            dx = p.u(-0.09, 0.09)
            boite(bm, (dx, 0.04, z + h / 2), (1.5 * lo, 1.0, h * 0.82), h * 0.3)
            Objet.tube(bm, [V(dx - 0.75 * lo, -0.45, z + h / 2), V(dx + 0.75 * lo, -0.45, z + h / 2)], h * 0.5, 10)
            z += h
        boite(c if (nb(p, 3, 5) - 1) % 3 != 2 else b, (0.3 * lo, 0, z / 2), (0.16, 1.14, z + 0.05), 0.03)
        for s in (-1, 1):
            trait(c, bezier((0.3 * lo, -0.1, z + 0.04), (0.3 * lo + s * 0.4, -0.2, z + 0.4), (0.3 * lo + s * 0.05, -0.1,
                                                                                              z + 0.06), 8), 0.05)
    elif v == 2:  # trois rouleaux en pyramide
        R, L = 0.38 * ep, 1.6 * lo
        for bm, bd, pos in ((a, b, (0, -R, R)), (b, a, (0.05, R * 1.05, R)), (c, a, (-0.04, 0, R * 2.72))):
            _rouleau(bm, bd, pos, L * p.u(0.92, 1.05), R)
        for x in (-0.28 * L, 0.28 * L)[:nb(p, 1, 2)]:
            tour = [V(x, -R * 2.04, R), V(x, -R * 1.7, R * 1.9), V(x, -R * 0.9, R * 3.5), V(x, 0, R * 3.78),
                    V(x, R * 0.9, R * 3.5), V(x, R * 1.75, R * 1.9), V(x, R * 2.1, R), V(x, R * 1.3, 0.03),
                    V(x, -R * 1.3, 0.03), V(x, -R * 2.04, R)]
            trait(b if x < 0 else b, tour, 0.045, 5)
        vers_camera(o, -0.25)
    else:  # étoffe qui se déroule en vague depuis un tube dressé
        R, H = 0.34 * ep, 1.7 * lo
        Objet.tour(a, [(0, 0.1), (R, 0.1), (R * 1.02, H / 2), (R, H), (0, H)], 18, (-0.6, 0.1, 0))
        Objet.tour(b, [(0.1, H - 0.02), (0.13, H + 0.22), (0.2, H + 0.3), (0, H + 0.34)], 10, (-0.6, 0.1, 0))
        Objet.tour(b, [(0, 0), (0.2, 0), (0.13, 0.11)], 10, (-0.6, 0.1, 0))

        def pan(u, w):
            x = -0.6 + u * 1.65
            y = 0.1 - R - 0.02 - 0.25 * math.sin(u * 7.5) * u - u * 0.15
            z = 0.1 + w * (H - 0.1) * (1 - u * 0.55) + 0.05 * math.sin(u * 9 + w * 3) * u
            return (x, y, z)
        Objet.nappe(a, lambda u, w: (pan(u, w)[0], pan(u, w)[1] - 0.001, pan(u, w)[2]), 14, 5, 0.035)
        for w in (0.1, 0.9, 0.22, 0.78)[:nb(p, 2, 4)]:
            trait(c, [V(*pan(i / 14, w)) + V(0, -0.04, 0) for i in range(15)], 0.035)
        for i in range(nb(p, 3, 8)):
            q = V(*pan((i + 0.5) / nb(p, 3, 8), 0.5)) + V(0, -0.045, 0)
            boite(c, q, (0.1, 0.04, 0.1), 0, (0, 0.78, 0))
        vers_camera(o, 0.25)


@forme("haillon")
def haillon(o, p):
    v = var(p)
    a = o.bm("A", p.c[0], "mat", False)
    b = o.bm("B", p.c[1], "mat", False)
    c = lum(o, p, "C", p.c[2], "satin", True)
    lo, ep = p.long, p.epais
    g = p.u(0, 6)

    def dents(u, n=9):
        t = (u * n + g) % 1
        return abs(t - 0.5) * 2 * (0.6 + 0.4 * math.sin(u * 23 + g))

    def lambeau(bm, x0, largeur, z0, h, y, ondule=0.11, nu=12, nv=6, trou=True):
        def f(u, w):
            bas = z0 - h + dents(u) * h * (0.18 + 0.2 * p.detail)
            z = bas + (z0 - bas) * w
            x = x0 + (u - 0.5) * largeur * (1 - 0.18 * (1 - w) * 0 + 0.25 * (1 - w) - 0.1)
            return (x, y + math.sin(u * 13 + g) * ondule * (1.15 - w), z)
        Objet.nappe(bm, f, nu, nv, 0.035)
        return f

    def piece(f, u, w, t=0.22):
        q = V(*f(u, w)) + V(0, -0.075, 0)
        boite(b, q, (t, 0.04, t * 0.9), 0.01, (0, p.u(-0.4, 0.4), 0))
        for s in (-1, 1):
            trait(c, [q + V(s * t * 0.62, -0.03, -0.04), q + V(s * t * 0.34, -0.03, 0.03)], 0.02)

    if v == 0:  # loque pendue à une tringle
        W, H = 1.35, 1.75 * lo
        bois = o.bm("D", (110, 78, 50), "mat", True)
        trait(bois, [V(-W * 0.68, 0, H), V(W * 0.68, 0, H)], 0.09 * ep, 8)
        for s in (-1, 1):
            bille(bois, (s * W * 0.7, 0, H), 0.13 * ep, 2)
        f = lambeau(a, 0, W, H - 0.02, H * 0.98, -0.1 * ep, 0.14 * ep)
        for i in range(4):
            tore(c, 0.11 * ep, 0.035, 12, 4, (-W * 0.36 + i * W * 0.24, 0, H), (0, math.pi / 2, 0))
        for i in range(nb(p, 1, 3)):
            piece(f, (0.3, 0.7, 0.55)[i], (0.55, 0.38, 0.8)[i], 0.3)
    elif v == 1:  # tas de chiffons
        def tas(bm, centre, rx, ry, h, ph):
            def f(u, w):
                t = u * TAU
                r = w * (1 + 0.22 * math.sin(t * 5 + ph) + 0.16 * math.sin(t * 9 + ph * 2))
                z = h * max(0, 1 - w ** 1.6) * (0.75 + 0.35 * math.sin(t * 3 + ph + w * 5)) + 0.02
                return (centre[0] + math.cos(t) * rx * r, centre[1] + math.sin(t) * ry * r, centre[2] + z)
            Objet.nappe(bm, f, 20, 4, 0.05 * ep)
            return f
        fa = tas(a, (0, 0, 0), 0.95 * lo, 0.8, 0.5 * ep, g)
        tas(b, (-0.25 * lo, 0.1, 0.22 * ep), 0.55 * lo, 0.5, 0.4 * ep, g + 2)
        for i, (bm, y, z) in enumerate(((a, -0.05, 0.55), (b, -0.45, 0.32))):
            pts = [V((-0.55 + k * 0.22) * lo + i * 0.2, y + 0.16 * math.sin(k * 1.9 + i), z * ep + 0.14 * math.sin(k * 1.3))
                   for k in range(6)]
            Objet.tube(bm if i else a, pts, lambda t: 0.06 + 0.12 * math.sin(math.pi * t), 6, 0.6)
        piece(fa, 0.73, 0.62, 0.28)
        piece(fa, 0.86, 0.5, 0.2)
        for i in range(nb(p, 2, 5)):
            t = -2.6 + i * 0.55
            q = V(math.cos(t) * 0.6 * lo, math.sin(t) * 0.5, 0.45 * ep)
            trait(c, [q, q * 1.5 - V(0, 0, 0.3), q * 2.0 - V(0, 0, 0.7)], 0.035)
    elif v == 2:  # capuche en lambeaux
        H = 1.2 * lo

        def f(u, w):
            t = -0.55 + u * (math.pi + 1.1)
            bas = dents(u, 11) * 0.3 * (0.5 + p.detail)
            if w < 0.55:
                k = w / 0.55
                r = 1.0 - 0.45 * k
                z = bas * (1 - k) + k * H * 0.75
            else:
                k = (w - 0.55) / 0.45
                r = 0.55 + 0.12 * math.sin(k * math.pi) - 0.5 * k * k
                z = H * 0.75 + k * H * 0.75
            y = math.sin(t) * r * 0.7 * ep + (w ** 3) * 0.35
            return (math.cos(t) * r * (1 + 0.05 * math.sin(u * 30)), y, z)
        Objet.nappe(a, f, 18, 12, 0.05)
        trait(c, [V(*f(0, i / 12)) for i in range(13)], 0.045, 5)
        trait(c, [V(*f(1, i / 12)) for i in range(13)], 0.045, 5)
        bille(b, (0, 0.2, H * 0.95), (0.36, 0.2, 0.38), 2)
        for i in range(nb(p, 1, 3)):
            q = V(*f((0.12, 0.9, 0.82)[i], (0.3, 0.35, 0.6)[i]))
            boite(b, q * 1.03, (0.2, 0.2, 0.2), 0.02, (0.6, 0.5, 0.4))
        m = Matrix.Rotation(-0.2, 4, "Z")
        for bm, *_ in o.parties.values():
            for q in bm.verts:
                q.co = m @ q.co
    else:  # bannière déchirée sur sa hampe
        H = 2.2 * lo
        bois = o.bm("D", (110, 78, 50), "mat", True)
        trait(bois, [V(-0.62, 0.05, 0), V(-0.62, 0.05, H)], 0.08 * ep, 8)
        Objet.tour(c, [(0, H), (0.15, H + 0.12), (0.06, H + 0.2), (0, H + 0.42)], 8, (-0.62, 0.05, 0))

        def f(u, w):
            x = -0.58 + u * (1.5 - (1 - w) * 0.4) * (1 - 0.25 * dents(w, 6) * u ** 3)
            z = H - 0.1 - (1 - w) * 1.35 - u * 0.25 + 0.3 * u * dents(u, 4) * (1 - w)
            return (x, 0.05 + math.sin(u * 7 + w) * 0.17 * u * ep, z)
        Objet.nappe(a, f, 14, 8, 0.04)
        trait(c, [V(*f(i / 14, 0.97)) + V(0, -0.05, 0) for i in range(15)], 0.04)
        for i in range(nb(p, 1, 3)):
            piece(f, (0.45, 0.72, 0.25)[i], (0.6, 0.45, 0.28)[i], 0.26)
        tore(b, 0.11 * ep, 0.04, 12, 4, (-0.62, 0.05, H - 0.14))
        tore(b, 0.11 * ep, 0.04, 12, 4, (-0.62, 0.05, H - 1.45))
    vers_camera(o, CAM * 0.5)


# ------------------------------------------------------------------ armes et objets de métal

def _lame(bm, gauche, droite, ep, y=0.0):
    """Lame à arête centrale : listes [(x, z)] des deux tranchants, de bas en haut, même longueur."""
    n = len(gauche)
    an = []
    for (xg, zg), (xd, zd) in zip(gauche, droite):
        mx, mz = (xg + xd) / 2, (zg + zd) / 2
        an.append([bm.verts.new((xg, y, zg)), bm.verts.new((mx, y - ep / 2, mz)), bm.verts.new((xd, y, zd)),
                   bm.verts.new((mx, y + ep / 2, mz))])
    for a, b in zip(an, an[1:]):
        for k in range(4):
            bm.faces.new((a[k], a[(k + 1) % 4], b[(k + 1) % 4], b[k]))
    bm.faces.new(an[-1])
    bm.faces.new(list(reversed(an[0])))
    assert n > 1


def _poignee(cuir, garde, pommeau, x, z0, l, w, ep, courbe_garde=0.12):
    """Poignée verticale de z0 à z0 + l, garde au sommet."""
    trait(cuir, [V(x, 0, z0), V(x, 0, z0 + l)], 0.095 * ep, 8)
    for i in range(5):
        tore(garde, 0.098 * ep, 0.018, 10, 3, (x, 0, z0 + l * (0.14 + i * 0.18)), (0, 0.3, 0))
    bille(pommeau, (x, 0, z0 - 0.07), 0.16 * ep, 2)
    trait(garde, bezier((x - w / 2, 0, z0 + l + courbe_garde), (x, 0, z0 + l - courbe_garde * 0.6),
                        (x + w / 2, 0, z0 + l + courbe_garde), 8), 0.095 * ep, 8)
    for s in (-1, 1):
        bille(pommeau, (x + s * w / 2, 0, z0 + l + courbe_garde), 0.1 * ep, 1)


@forme("lame_brisee")
def lame_brisee(o, p):
    v = var(p)
    fer = o.bm("A", p.c[0], "metal", False)
    cuir = o.bm("B", p.c[1], "satin", True)
    laiton = o.bm("C", p.c[2], "metal", True)
    fil = lum(o, p, "D", clair(p.c[2], 0.3), "metal", False)
    lo, ep = p.long, p.epais
    w = 0.25 * ep

    def pointe_tombee(x, z, ang, h, larg):
        n = len(fer.verts)
        _lame(fer, [(-larg, 0), (-larg * 0.95, h * 0.55), (-0.01, h)],
              [(larg, h * 0.22), (larg * 0.95, h * 0.62), (0.01, h)], 0.11)
        fer.verts.ensure_lookup_table()
        pencher([fer.verts[i] for i in range(n, len(fer.verts))], ry=ang, pos=(x, -0.2, z))

    def encoches(pts):
        for i, (x, z) in enumerate(pts[:nb(p, 0, len(pts))]):
            trait(cuir, [V(x, -0.085, z), V(x + 0.12, -0.02, z + 0.09)], 0.022)

    if v == 0:  # épée droite cassée, pointe au sol
        z = 0.82
        H = 1.05 * lo
        _lame(fer, [(-w, z), (-w * 0.95, z + H * 0.6), (-w * 0.92, z + H * 0.8), (-w * 0.55, z + H * 0.72)],
              [(w, z), (w * 0.95, z + H * 0.6), (w * 0.92, z + H * 1.05), (w * 0.3, z + H * 0.98)], 0.16)
        _poignee(cuir, laiton, laiton, 0, 0.08, 0.66, 0.95, ep)
        trait(fil, [V(0, -0.095, z + 0.06), V(0, -0.095, z + H * 0.66)], 0.028)
        for i in range(nb(p, 0, 3)):
            boite(fil, (0, -0.095, z + 0.2 + i * 0.2), (0.11, 0.04, 0.11), 0, (0, 0.78, 0))
        pointe_tombee(0.78, 0.05, 0.55, 0.85 * lo, w * 0.9)
        encoches([(-w, z + 0.3), (w * 0.7, z + 0.55), (-w, z + 0.6)])
    elif v == 1:  # sabre courbe
        z = 0.85
        H = 1.35 * lo

        def cx(t):
            return -0.55 * t * t
        g = [(cx(t) - w * 0.9, z + H * t) for t in (0, 0.25, 0.5, 0.75)] + [(cx(0.8) - w * 0.2, z + H * 0.73),
                                                                           (cx(0.9) - w * 0.6, z + H * 0.9)]
        d = [(cx(t) + w, z + H * t) for t in (0, 0.25, 0.5, 0.75)] + [(cx(0.92) + w, z + H * 0.92),
                                                                     (cx(1) + w * 0.4, z + H * 1.05)]
        _lame(fer, g, d, 0.14)
        trait(fil, [V(cx(t) + w * 0.35, -0.08, z + H * t) for t in (0.04, 0.2, 0.4, 0.6)], 0.026)
        _poignee(cuir, laiton, laiton, 0.02, 0.1, 0.66, 0.55, ep, 0.06)
        trait(laiton, bezier((0.28, -0.02, 0.8), (0.62, -0.05, 0.45), (0.1, 0, 0.08), 10), 0.05 * ep, 6)
        pointe_tombee(-1.05, 0.1, -0.75, 0.75, w * 0.85)
    elif v == 2:  # deux dagues : lame en dents de scie
        z = 0.75
        H = 0.9 * lo
        w2 = 0.34 * ep
        g = [(-w2 * 0.6, z), (-w2, z + H * 0.3), (-w2 * 0.9, z + H * 0.62), (-w2 * 0.55, z + H * 0.5),
             (-w2 * 0.2, z + H * 0.85)]
        d = [(w2 * 0.6, z), (w2, z + H * 0.3), (w2 * 0.85, z + H * 0.7), (w2 * 0.35, z + H * 0.66),
             (w2 * 0.25, z + H * 0.95)]
        _lame(fer, g, d, 0.19)
        _poignee(cuir, laiton, laiton, 0, 0.1, 0.55, 0.8, ep * 1.1, -0.14)
        trait(fil, [V(0, -0.11, z + 0.08), V(0, -0.11, z + H * 0.45)], 0.03)
        bille(fil, (0, -0.12, 0.68), 0.09, 2)
        for i, (x, zz, a, h) in enumerate(((0.55, 0.9, 0.5, 0.6), (-0.65, 0.05, -1.3, 0.42), (0.85, 0.1, 1.2, 0.32),
                                            (0.45, 1.8, 0.9, 0.22))[:nb(p, 2, 4)]):
            pointe_tombee(x, zz, a, h * lo, w2 * (0.7 if i == 0 else 0.4))
    else:  # fer de hache fêlé sur manche rompu
        H = 1.75 * lo
        trait(cuir, [V(0, 0, 0), V(0.01, 0, H * 0.5), V(0, 0, H)], 0.12 * ep, 8)
        for k, (dx, h) in enumerate(((-0.07, 0.24), (0.06, 0.34), (0.0, 0.14))):
            Objet.tube(cuir, [V(dx, 0, H), V(dx * 1.3, 0, H + h)], lambda t: 0.05 * ep * (1 - t), 5)
        zc = H - 0.4
        c = [(-0.1, zc - 0.24), (-0.5, zc - 0.34), (-0.95 * ep, zc - 0.62), (-1.15 * ep, zc - 0.25),
             (-1.2 * ep, zc + 0.1), (-0.9 * ep, zc + 0.2), (-1.08 * ep, zc + 0.34), (-0.92 * ep, zc + 0.6),
             (-0.5, zc + 0.32), (-0.1, zc + 0.24)]
        debout(fer, c, 0.17)
        debout(fer, [(0.1, zc - 0.2), (0.5, zc - 0.06), (0.5, zc + 0.08), (0.1, zc + 0.2)], 0.15)
        boite(laiton, (0, 0, zc), (0.34 * ep, 0.34, 0.6), 0.05)
        trait(fil, [V(x * 0.96, -0.1, z) for x, z in c[2:5]], 0.035)
        trait(fil, [V(x * 0.96, -0.1, z) for x, z in c[5:8]], 0.035)
        trait(cuir, [V(-0.9 * ep, -0.095, zc + 0.17), V(-0.62, -0.095, zc - 0.02), V(-0.55, -0.095, zc + 0.08),
                     V(-0.33, -0.095, zc - 0.1)], 0.026)
        for i in range(nb(p, 2, 6)):
            tore(cuir, 0.12 * ep, 0.035, 12, 4, (0, 0, 0.18 + i * 0.12))
        pointe_tombee(-0.75, 0.05, -1.1, 0.45, 0.2)
    vers_camera(o, CAM * 0.6)


@forme("pointe_lance")
def pointe_lance(o, p):
    v = var(p)
    fer = o.bm("A", p.c[0], "metal" if v != 3 else "brillant", False)
    bois = o.bm("B", p.c[1], "mat", True)
    lien = o.bm("C", sombre(p.c[2], 0.15), "satin", True)
    g = lum(o, p, "D", clair(p.c[2], 0.25), "metal", False)
    lo, ep = p.long, p.epais

    def hampe(h, r=0.11):
        trait(bois, [V(0, 0, 0.12), V(0.015, 0, h * 0.5), V(0, 0, h)], r * ep, 8)
        for i, (dx, l) in enumerate(((-0.05, 0.26), (0.05, 0.16), (0.0, 0.33))):
            Objet.tube(bois, [V(dx, 0.01 * i, 0.14), V(dx * 1.5, 0, 0.14 - l)], lambda t: r * ep * 0.45 * (1 - t), 5)

    def douille(z0, z1, r=0.16):
        Objet.tour(fer, [(0, z0), (r * ep, z0), (r * ep * 0.72, z1), (0, z1)], 10)
        tore(g, r * ep, 0.035, 14, 4, (0, 0, z0 + 0.03))

    def liens(z, n, r):
        for i in range(n):
            tore(lien, r * ep, 0.032, 12, 4, (0, 0, z + i * 0.07), (p.u(-0.1, 0.1), p.u(-0.1, 0.1), 0))

    if v == 0:  # feuille de laurier
        hampe(0.75)
        douille(0.55, 1.05)
        H = 1.45 * lo
        z = 1.0
        prof = ((0, 0.1), (0.14, 0.33), (0.32, 0.42), (0.55, 0.34), (0.78, 0.19), (1.0, 0.006))
        _lame(fer, [(-w * ep, z + H * t) for t, w in prof], [(w * ep, z + H * t) for t, w in prof], 0.2)
        trait(g, [V(0, -0.11, z + 0.08), V(0, -0.11, z + H * 0.35), V(0, -0.065, z + H * 0.72)], 0.035)
        liens(0.4, nb(p, 2, 5), 0.13)
    elif v == 1:  # pertuisane à ailerons
        hampe(0.8)
        douille(0.6, 1.1)
        H = 1.45 * lo
        z = 1.05
        prof = ((0, 0.16), (0.22, 0.17), (0.6, 0.2), (0.8, 0.14), (1.0, 0.006))
        _lame(fer, [(-w * ep, z + H * t) for t, w in prof], [(w * ep, z + H * t) for t, w in prof], 0.17)
        for s in (-1, 1):
            c = [(s * 0.1, z), (s * 0.5 * ep, z - 0.05), (s * 0.78 * ep, z + 0.45), (s * 0.52 * ep, z + 0.3),
                 (s * 0.44 * ep, z + 0.52), (s * 0.3 * ep, z + 0.24), (s * 0.1, z + 0.3)]
            debout(fer, c if s > 0 else list(reversed(c)), 0.11)
            bille(g, (s * 0.3 * ep, -0.07, z + 0.12), 0.06, 1)
        trait(g, [V(0, -0.095, z + 0.05), V(0, -0.1, z + H * 0.6)], 0.035)
        for i in range(nb(p, 6, 12)):
            t = i / nb(p, 6, 12) * TAU
            trait(lien, [V(math.cos(t) * 0.13, math.sin(t) * 0.13, 0.62), V(math.cos(t) * 0.24, math.sin(t) * 0.24, 0.45),
                         V(math.cos(t) * 0.27, math.sin(t) * 0.27, 0.22)], 0.035)
    elif v == 2:  # harpon barbelé
        hampe(0.75, 0.1)
        douille(0.55, 1.0, 0.15)
        H = 1.5 * lo
        trait(fer, [V(0, 0, 0.95), V(0, 0, 0.95 + H * 0.75)], 0.09 * ep, 6)
        z = 0.95 + H * 0.62
        debout(fer, [(-0.3 * ep, z), (0, z + 0.13), (0.3 * ep, z), (0, z + H * 0.45)], 0.15)
        for i in range(nb(p, 2, 4)):
            s = 1 if i % 2 == 0 else -1
            zz = z - i * 0.27 * lo
            c = [(s * 0.05, zz), (s * 0.45 * ep, zz - 0.24), (s * 0.27 * ep, zz + 0.1), (s * 0.05, zz + 0.3)]
            debout(fer, c if s > 0 else list(reversed(c)), 0.1)
        trait(g, [V(0, -0.085, z + 0.14), V(0, -0.085, z + H * 0.3)], 0.03)
        trait(lien, bezier((0.1, -0.1, 0.9), (0.75, -0.2, 0.75), (0.45, -0.25, 0.1), 10), 0.045, 6)
        tore(lien, 0.17, 0.045, 16, 5, (0.45, -0.25, 0.05))
        tore(g, 0.11 * ep, 0.04, 14, 4, (0.13, -0.08, 0.9), (math.pi / 2, 0, 0))
    else:  # silex taillé ligaturé
        hampe(1.0, 0.12)
        H = 1.55 * lo
        z = 0.92
        n = nb(p, 6, 11)
        gauche, droite = [], []
        for i in range(n):
            t = i / (n - 1)
            w = 0.4 * ep * math.sin(math.pi * (0.16 + 0.84 * t ** 0.8)) ** 1.2 + 0.008
            gauche.append((-w * (1 + (i % 2) * 0.16 * (t < 0.95)), z + H * t))
            droite.append((w * (1 + ((i + 1) % 2) * 0.16 * (t < 0.95)), z + H * t + 0.02))
        _lame(fer, gauche, droite, 0.25)
        liens(0.78, nb(p, 5, 7), 0.15)
        for s in (-1, 1):
            trait(lien, [V(-s * 0.16, -0.15, 0.86), V(s * 0.2 * ep, -0.14, 1.22)], 0.04, 5)
        # plumes pendantes
        for i in range(nb(p, 1, 3)):
            x = 0.2 + i * 0.13
            trait(lien, [V(0.13, -0.05, 0.82), V(x, -0.1, 0.62)], 0.016)
            vs = Objet.boule(g, (0, 0, 0), (0.08, 0.025, 0.24), 0, 2)
            pencher(vs, ry=-0.3 - i * 0.15, pos=(x + 0.07, -0.11, 0.4))
    m = Matrix.Rotation(CAM * 0.6, 4, "Z") @ Matrix.Rotation(0.3, 4, "Y")
    for bm, *_ in o.parties.values():
        for q in bm.verts:
            q.co = m @ q.co


@forme("insigne")
def insigne(o, p):
    v = var(p)
    m1 = o.bm("A", p.c[0], "metal", False)
    m2 = o.bm("B", p.c[1], "satin", False)
    g = lum(o, p, "C", p.c[2], "brillant", False)
    lo, ep = p.long, p.epais
    e = 0.17 * ep

    def cabochon(x, z, r, y):
        Objet.boule(g, (x, y, z), (r, r * 0.6, r), 0, 2)
        tore(m1, r * 1.08, r * 0.2, 14, 4, (x, y, z), (math.pi / 2, 0, 0))

    if v == 0:  # médaille à ruban
        R = 0.6
        debout(m1, disque(24, R, cz=R), e)
        tore(m1, R * 0.86, 0.065 * ep, 28, 5, (0, -e / 2, R), (math.pi / 2, 0, 0))
        debout(m2, etoile(5, R * 0.62, R * 0.27, 0, R), 0.07, -e / 2 - 0.03)
        cabochon(0, R, R * 0.2, -e / 2 - 0.08)
        for i in range(nb(p, 6, 16)):
            t = i / nb(p, 6, 16) * TAU
            bille(m1, (math.cos(t) * R * 0.71, -e / 2 - 0.01, R + math.sin(t) * R * 0.71), 0.035, 1)
        tore(m1, 0.14, 0.045, 14, 5, (0, 0, R * 2 + 0.09), (math.pi / 2, 0, 0))
        H = 0.85 * lo
        for s in (-1, 1):
            c = [(s * 0.02, R * 2 + 0.14), (s * 0.24, R * 2 + 0.1), (s * 0.62, R * 2 + 0.1 + H), (s * 0.2, R * 2 + 0.1 + H)]
            debout(m2, c if s > 0 else list(reversed(c)), 0.07, 0.02 * s)
            trait(g, [V(s * 0.12, -0.06, R * 2 + 0.14), V(s * 0.4, -0.06, R * 2 + 0.1 + H)], 0.035)
        boite(m1, (0, 0, R * 2 + 0.14 + H), (1.34, 0.16, 0.14), 0.04)
    elif v == 1:  # écusson
        h = 1.6 * lo

        def ecu(k):
            return [(x * k, h / 2 + (z - h / 2) * k) for x, z in
                    ((0, 0), (0.42, 0.22 * h), (0.68, 0.52 * h), (0.72, h), (0.36, h * 0.93), (0, h * 1.05),
                     (-0.36, h * 0.93), (-0.72, h), (-0.68, 0.52 * h), (-0.42, 0.22 * h))]
        debout(m1, ecu(1.0), e)
        debout(m2, ecu(0.8), 0.08, -e / 2 - 0.02)
        y = -e / 2 - 0.09
        for dz in (0.0, -0.3, 0.3)[:nb(p, 1, 3)]:
            z = h * 0.57 + dz * lo
            trait(m1, [V(-0.4, y, z - 0.2), V(0, y, z + 0.04), V(0.4, y, z - 0.2)], 0.065 * ep, 6)
        cabochon(0, h * 0.82, 0.15, y)
        for x, z in ((-0.6, h * 0.91), (0.6, h * 0.91), (0, 0.1), (-0.55, h * 0.45), (0.55, h * 0.45)):
            bille(m1, (x, -e / 2 - 0.03, z), 0.06, 1)
    elif v == 2:  # plaque en étoile d'un ordre
        R = 0.95
        n = nb(p, 6, 10)
        debout(m1, etoile(n, R, R * 0.55 * ep ** 0.5, 0, R), 0.12)
        debout(m1, etoile(n, R * 0.72, R * 0.45, 0, R), 0.1, -0.09)
        for i in range(n):
            t = math.pi / 2 + i / n * TAU
            trait(m2, [V(0, -0.15, R), V(math.cos(t) * R * 0.82, -0.075, R + math.sin(t) * R * 0.82 * lo)], 0.026)
            bille(m1, (math.cos(t) * R, 0, R + math.sin(t) * R), 0.075, 1)
        debout(m2, disque(20, 0.42, cz=R), 0.14, -0.15)
        tore(m1, 0.42, 0.06, 24, 5, (0, -0.22, R), (math.pi / 2, 0, 0))
        cabochon(0, R, 0.21, -0.26)
        etirer(o, 1, 1, lo ** 0.6)
    else:  # insigne ailé
        z = 0.7
        for s in (-1, 1):
            for i in range(nb(p, 3, 5)):
                h = z + 0.42 - i * 0.22
                L = (1.3 - i * 0.2) * lo
                c = [(s * 0.2, h - 0.2), (s * (0.2 + L * 0.7), h - 0.02), (s * (0.2 + L), h + 0.3),
                     (s * (0.2 + L * 0.62), h + 0.2), (s * 0.2, h + 0.06)]
                debout(m1 if i % 2 == 0 else m2, c if s > 0 else list(reversed(c)), e * 0.8, i * 0.012)
        debout(m2, [(0, z - 0.72), (0.4, z - 0.22), (0.36, z + 0.5), (0, z + 0.7), (-0.36, z + 0.5), (-0.4, z - 0.22)],
               e, -0.07)
        trait(m1, [V(x, -0.07 - e / 2, zz) for x, zz in
                   ((0, z - 0.68), (0.37, z - 0.21), (0.33, z + 0.48), (0, z + 0.66), (-0.33, z + 0.48),
                    (-0.37, z - 0.21), (0, z - 0.68))], 0.055 * ep, 6)
        cabochon(0, z + 0.04, 0.2, -0.1 - e / 2)
        debout(m1, [(-0.28, z + 0.72), (0.28, z + 0.72), (0.34, z + 1.08), (0.14, z + 0.9), (0, z + 1.14),
                    (-0.14, z + 0.9), (-0.34, z + 1.08)], 0.12, -0.05)
    vers_camera(o, CAM * 0.65)


def _piece(bm, c, rx=0.0, ry=0.0, r=0.17):
    vs = Objet.tour(bm, [(0, -0.028), (r, -0.028), (r, 0.028), (0, 0.033)], 8)
    pencher(vs, rx=rx, ry=ry, pos=c)


@forme("bourse")
def bourse(o, p):
    v = var(p)
    a = o.bm("A", p.c[0], "mat", True)
    b = o.bm("B", p.c[1], "satin", True)
    orr = lum(o, p, "C", p.c[2], "metal", False)
    lo, ep = p.long, p.epais

    def sac(c, w, h, ouvert=False, plis=8):
        prof = [(0, 0), (w * 0.72, 0.02), (w, h * 0.22), (w * 0.93, h * 0.45), (w * 0.62, h * 0.65),
                (w * 0.34, h * 0.76), (w * 0.34, h * 0.8)]
        prof += [(w * 0.62, h), (w * 0.5, h * 0.99), (w * 0.28, h * 0.82)] if ouvert else \
            [(w * 0.56, h * 0.96), (w * 0.42, h * 0.98), (w * 0.16, h * 0.87), (0, h * 0.9)]
        vs = Objet.tour(a, prof, plis * 3, c)
        for q in vs:
            d = V(q.co.x - c[0], q.co.y - c[1], 0)
            k = (q.co.z - c[2]) / h
            f = 1 + (0.14 if k > 0.6 else 0.035) * math.sin(math.atan2(d.y, d.x) * plis)
            q.co.x, q.co.y = c[0] + d.x * f, c[1] + d.y * f
        tore(b, w * 0.37, 0.05, 20, 5, (c[0], c[1], c[2] + h * 0.775))
        for s in (-1, 1):
            q = V(c[0] + s * w * 0.12, c[1] - w * 0.36, c[2] + h * 0.775)
            fin = V(c[0] + s * w * 0.55, c[1] - w * 1.02, c[2] + h * 0.34)
            trait(b, [q, V(c[0] + s * w * 0.42, c[1] - w * 0.78, c[2] + h * 0.68), fin], 0.035, 5)
            bille(orr, fin, 0.08, 1)

    def semis(n, x, y, rx, ry, z=0.04):
        for i in range(n):
            _piece(orr, (x + p.u(-rx, rx), y + p.u(-ry, ry), z + (i % 3) * 0.05), p.u(-0.3, 0.3), p.u(-0.3, 0.3))

    if v == 0:  # bourse ventrue fermée
        sac((0, 0, 0), 0.78 * ep, 1.6 * lo)
        debout(orr, disque(14, 0.2, cz=0.5 * lo), 0.08, -0.8 * ep)
        tore(b, 0.14, 0.03, 16, 4, (0, -0.8 * ep - 0.05, 0.5 * lo), (math.pi / 2, 0, 0))
        semis(nb(p, 2, 7), 0.5 * ep, -0.75 * ep, 0.35, 0.2)
    elif v == 1:  # ouverte, pièces débordantes
        w, h = 0.75 * ep, 1.35 * lo
        sac((-0.15, 0.1, 0), w, h, True)
        for i in range(nb(p, 8, 18)):
            t, d = p.u(0, TAU), p.u(0, w * 0.42)
            _piece(orr, (-0.15 + math.cos(t) * d, 0.1 + math.sin(t) * d, h * 0.88 + p.u(0, 0.18) - d * 0.3),
                   p.u(-0.7, 0.7), p.u(-0.7, 0.7))
        semis(nb(p, 4, 7), 0.6 * ep, -0.55, 0.3, 0.3)
        _piece(orr, (0.95 * ep, -0.55, 0.19), 1.35, 0, 0.2)
    elif v == 2:  # sacoche de ceinture à rabat
        L, H, P = 1.35 * lo, 1.1, 0.5 * ep
        boite(a, (0, 0, H / 2), (L, P, H), 0.18)
        rabat = [(-L / 2 - 0.04, H + 0.02), (-L / 2 - 0.04, H * 0.55), (-L * 0.25, H * 0.4), (0, H * 0.34),
                 (L * 0.25, H * 0.4), (L / 2 + 0.04, H * 0.55), (L / 2 + 0.04, H + 0.02)]
        debout(b, rabat, 0.11, -P / 2 - 0.04)
        boite(b, (0, -0.02, H + 0.02), (L + 0.08, P + 0.1, 0.12), 0.05)
        for s in (-1, 1):
            tore(b, 0.2, 0.055, 16, 5, (s * L * 0.3, 0.06, H + 0.13), (math.pi / 2, 0, 0), arc=math.pi)
        boite(a, (0, -P / 2 - 0.12, H * 0.36), (0.17, 0.05, 0.42), 0.02)
        tore(orr, 0.14, 0.038, 4, 6, (0, -P / 2 - 0.17, H * 0.42), (math.pi / 2, 0, 0))
        bille(orr, (0, -P / 2 - 0.16, H * 0.42), 0.05, 1)
        for i in range(nb(p, 6, 16)):
            t = i / (nb(p, 6, 16) - 1)
            x = -L / 2 + 0.08 + t * (L - 0.16)
            bille(orr, (x, -P / 2 - 0.1, H * 0.4 + 0.19 * H * abs(t - 0.5) * 2), 0.028, 1)
        semis(nb(p, 0, 4), 0.55, -0.55, 0.25, 0.12)
        vers_camera(o, 0.2)
    else:  # deux bourses et une pile de pièces
        sac((-0.45, 0.2, 0), 0.6 * ep, 1.5 * lo, False, 6)
        sac((0.55, -0.1, 0), 0.45 * ep, 0.95 * lo, False, 6)
        for k, (x, y, n) in enumerate(((0.05, -0.68, nb(p, 4, 7)), (0.48, -0.75, nb(p, 2, 4)), (-0.34, -0.72, 2))):
            for i in range(n):
                _piece(orr, (x + p.u(-0.03, 0.03), y + p.u(-0.03, 0.03), 0.03 + i * 0.062), 0, 0, 0.19)


@forme("parchemin")
def parchemin(o, p):
    v = var(p)
    a = o.bm("A", p.c[0], "mat", True)
    bord = o.bm("B", sombre(p.c[0], 0.28), "mat", True)
    r = o.bm("C", p.c[1], "satin", True)
    g = lum(o, p, "D", p.c[2], "satin", False)
    lo, ep = p.long, p.epais

    def sceau(x, y, z, R=0.2):
        vs = debout(r, disque(12, R, cz=0), 0.09, 0)
        Objet.bruit(vs, 0.03, 6.0)
        pencher(vs, pos=(x, y, z))
        debout(g, etoile(4 if p.detail < 0.5 else 6, R * 0.62, R * 0.26, x, z), 0.05, y - 0.06)

    def ecriture(n, x0, x1, z0, pas, y):
        for i in range(n):
            x = x0
            while x < x1 - 0.1:
                l = min(p.u(0.1, 0.34), x1 - x)
                z = z0 - i * pas
                trait(bord, [V(x, y(x, z), z), V(x + l, y(x + l, z), z + p.u(-0.015, 0.015))], 0.017, 3)
                x += l + 0.07

    if v == 0:  # rouleau cacheté
        R, L = 0.3 * ep, 1.9 * lo
        _rouleau(a, bord, (0, 0, 0), L, R, 2.2)
        tore(r, R + 0.015, 0.06, 22, 5, (0, 0, 0), (0, math.pi / 2, 0))
        for s in (-1, 1):
            debout(r, [(s * 0.02, -R), (s * 0.14, -R), (s * 0.34, -R - 0.55), (s * 0.2, -R - 0.45),
                       (s * 0.14, -R - 0.6)][::s], 0.05, -R * 0.75)
        sceau(0, -R - 0.1, -0.08, 0.24)
        for s in (-1, 1):
            tore(g, R + 0.005, 0.03, 20, 4, (s * L * 0.38, 0, 0), (0, math.pi / 2, 0))
        m = Matrix.Rotation(0.1, 4, "Z") @ Matrix.Rotation(-0.55, 4, "Y")
        for bm, *_ in o.parties.values():
            for q in bm.verts:
                q.co = m @ q.co
    elif v == 1:  # déroulé, couvert d'écriture
        W, H = 1.3, 1.5 * lo

        def yf(x, z):
            return 0.1 * math.sin((z / H) * math.pi * 1.4) - 0.075

        def f(u, w):
            bord_ = 0.035 * math.sin(w * 19) * (1 if u in (0, 1) else 0)
            x = (u - 0.5) * W + bord_
            z = w * H
            return (x, yf(x, z) + 0.07, z)
        Objet.nappe(a, f, 4, 12, 0.02)
        for vs, z in ((a, H), (a, 0)):
            _rouleau(a, bord, (0, yf(0, z) + 0.02 + 0.0, z), W * 1.12, 0.15 * ep, 1.6)
            for s in (-1, 1):
                trait(bord, [V(s * W * 0.56, yf(0, z) + 0.02, z), V(s * W * 0.72, yf(0, z) + 0.02, z)], 0.06, 8)
                bille(r, (s * W * 0.74, yf(0, z) + 0.02, z), 0.1 * ep, 2 if s < 0 else 1)
        n = nb(p, 4, 6)
        ecriture(n, -0.48, 0.5, H * 0.78, H * 0.5 / n, lambda x, z: yf(x, z) + 0.035)
        _glyphe(g, p, -0.34, H * 0.23, 0.13, lambda x, z: yf(x, z) + 0.02, 0.03, 4)
        sceau(0.34, yf(0.3, H * 0.2) + 0.02, H * 0.2, 0.17)
    elif v == 2:  # lettre pliée au sceau
        W, H = 1.7 * lo, 1.1
        boite(a, (0, 0, H / 2), (W, 0.14 * ep, H), 0.03)
        y = -0.07 * ep - 0.02
        debout(a, [(-W / 2, H), (0, H * 0.42), (W / 2, H)], 0.05, y)
        for s in (-1, 1):
            trait(bord, [V(s * W / 2, y - 0.04, H - 0.01), V(0, y - 0.04, H * 0.42)], 0.02)
            trait(bord, [V(s * W / 2, y, 0.02), V(s * 0.05, y, H * 0.47)], 0.018)
        sceau(0, y - 0.07, H * 0.45, 0.27)
        ecriture(nb(p, 1, 2), -W * 0.3, W * 0.3, H * 0.19, 0.11, lambda x, z: y)
        for s in (-1, 1):
            trait(r, [V(s * 0.12, y - 0.03, H * 0.34), V(s * 0.45, y - 0.08, 0.05), V(s * 0.6, y - 0.1, -0.15)], 0.05, 5)
        vers_camera(o, CAM * 0.7)
    else:  # fagot de rouleaux
        R, L = 0.27 * ep, 1.7 * lo
        for x, y, z in ((-R * 1.05, 0, R), (R * 1.05, 0, R), (0, 0, R * 2.8))[:]:
            _rouleau(a, bord, (p.u(-0.07, 0.07), x, z), L * p.u(0.9, 1.05), R, 2.0)
        if p.detail > 0.6:
            _rouleau(a, bord, (0.1, -R * 3.1, R), L * 0.9, R, 2.0)
        for x in (-0.22 * L, 0.22 * L)[:nb(p, 1, 2)]:
            trait(r, [V(x, -R * 2.1, R), V(x, -R * 1.25, R * 2.7), V(x, 0, R * 3.88), V(x, R * 1.25, R * 2.7),
                      V(x, R * 2.1, R), V(x, R, 0.02), V(x, -R, 0.02), V(x, -R * 2.1, R)], 0.06, 5)
        sceau(-0.22 * L, -R * 2.2, R * 1.35, 0.2)
        vers_camera(o, -0.3)


@forme("talisman")
def talisman(o, p):
    v = var(p)
    a = o.bm("A", p.c[0], "metal" if v < 2 else "satin", False)
    c = o.bm("B", p.c[1], "satin", True)
    g = lum(o, p, "C", p.c[2], "brillant", False)
    d = o.bm("D", (226, 214, 186), "satin", True)
    lo, ep = p.long, p.epais
    e = 0.19 * ep

    def cordon(z, w=0.75, h=1.0):
        for s in (-1, 1):
            trait(c, bezier((0, 0.03, z), (s * w * 0.9, 0.05, z + h * 0.35), (s * 0.04, 0.08, z + h), 10), 0.04, 5)
        tore(a, 0.12, 0.045, 14, 5, (0, 0, z), (math.pi / 2, 0, 0))

    def plumes(x, z, n):
        for i in range(n):
            vs = Objet.boule(d, (0, 0, 0), (0.09, 0.03, 0.3 * lo), 0, 2)
            pencher(vs, ry=(i - (n - 1) / 2) * -0.4, pos=(x + (i - (n - 1) / 2) * 0.16, 0, z - 0.22))
            trait(c, [V(x, 0, z + 0.18), V(x + (i - (n - 1) / 2) * 0.16, -0.03, z - 0.3)], 0.018)

    if v == 0:  # disque gravé à pierre centrale
        R = 0.62
        debout(a, disque(20, R, R * lo, cz=R * lo), e)
        tore(a, R * 0.93, 0.085 * ep, 28, 6, (0, 0, R * lo), (math.pi / 2, 0, 0), (1, lo, 1))
        Objet.boule(g, (0, -e / 2, R * lo), (0.22, 0.13, 0.22), 0, 2)
        tore(c, 0.25, 0.045, 18, 5, (0, -e / 2, R * lo), (math.pi / 2, 0, 0))
        n = nb(p, 4, 9)
        for i in range(n):
            t = i / n * TAU + 0.2
            _glyphe(g, p, math.cos(t) * R * 0.66, R * lo + math.sin(t) * R * 0.66 * lo, 0.075, -e / 2 - 0.015, 0.02)
        cordon(R * lo * 2 + 0.13, 0.7, 0.85)
        plumes(0, -0.08, 3)
    elif v == 1:  # triangle à l'œil
        H = 1.45 * lo
        tri = [(-0.85, 0), (0.85, 0), (0, H)]
        debout(a, tri, e)
        trait(a, [V(x, -e / 2, z) for x, z in tri + tri[:1]], 0.085 * ep, 6)
        z = H * 0.34
        oeil = [(-0.42, z), (-0.2, z + 0.18), (0, z + 0.23), (0.2, z + 0.18), (0.42, z), (0.2, z - 0.18),
                (0, z - 0.23), (-0.2, z - 0.18)]
        debout(d, oeil, 0.07, -e / 2 - 0.025)
        Objet.boule(g, (0, -e / 2 - 0.06, z), (0.16, 0.09, 0.16), 0, 2)
        bille(c, (0, -e / 2 - 0.15, z), 0.065, 1)
        trait(c, [V(x, -e / 2 - 0.07, zz) for x, zz in oeil + oeil[:1]], 0.035)
        for i in range(nb(p, 3, 7)):
            t = math.pi * (0.2 + 0.6 * i / (nb(p, 3, 7) - 1))
            trait(g, [V(math.cos(t) * 0.3, -e / 2 - 0.02, z + math.sin(t) * 0.3),
                      V(math.cos(t) * 0.4, -e / 2 - 0.02, z + math.sin(t) * 0.43)], 0.022)
        cordon(H + 0.1, 0.65, 0.8)
        for x in (-0.82, 0.82):
            bille(g, (x, -0.05, -0.02), 0.12, 1)
    elif v == 2:  # plaquette votive à gland
        W, H = 0.9, 1.45 * lo
        zb = 0.6
        plaque = [(-W / 2, zb), (W / 2, zb), (W / 2, zb + H * 0.84), (W * 0.28, zb + H), (-W * 0.28, zb + H),
                  (-W / 2, zb + H * 0.84)]
        debout(a, plaque, e * 0.8)
        trait(c, [V(x * 0.84, -e / 2, zb + H / 2 + (z - zb - H / 2) * 0.88) for x, z in plaque + plaque[:1]], 0.035)
        n = nb(p, 2, 4)
        for i in range(n):
            _glyphe(g, p, 0, zb + H * 0.72 - i * H * 0.55 / max(1, n - 1), min(0.17, H * 0.25 / n), -e / 2 - 0.02, 0.035)
        cordon(zb + H + 0.04, 0.6, 0.65)
        bille(c, (0, 0, zb - 0.12), 0.14 * ep, 2)
        for i in range(nb(p, 7, 14)):
            t = i / nb(p, 7, 14) * TAU
            trait(c, [V(math.cos(t) * 0.07, math.sin(t) * 0.07, zb - 0.18), V(math.cos(t) * 0.17, math.sin(t) * 0.15, 0.02)],
                  0.03)
        trait(c, [V(0, 0, zb - 0.1), V(0, 0, zb)], 0.035)
    else:  # collier-fétiche : crocs, perles et pierre
        def fil_(t):
            a_ = math.pi * (1 + t)
            return (math.cos(a_) * 0.95, 0.0, 1.5 + math.sin(a_) * 0.95 * lo)
        trait(c, courbe(fil_, 20), 0.04, 5)
        for s in (-1, 1):
            trait(c, [V(*fil_(0 if s < 0 else 1)), V(s * 0.45, 0, 2.05), V(0, 0, 2.15)], 0.04, 5)
        n = nb(p, 4, 7)
        for i in range(n):
            t = 0.12 + 0.76 * i / (n - 1)
            q = V(*fil_(t))
            bille(a if i % 2 else c, q, 0.13 * ep, 1)
            if abs(t - 0.5) > 0.08:
                dirz = V((t - 0.5) * 0.45, -0.04, -0.55)
                Objet.tube(d, bezier(q + V(0, -0.04, -0.06), q + dirz * 0.6, q + dirz + V((0.5 - t) * 0.5, 0, 0), 6),
                           lambda u: 0.11 * ep * (1 - u), 7)
        z = 1.5 - 0.95 * lo
        _taille(g, g, disque(6, 0.3 * ep, a0=math.pi / 2), 0.14, 0.16)
        for q in list(g.verts):
            q.co = V(q.co.x, -q.co.z - 0.02, q.co.y * 1.3 + z - 0.34)
        tore(a, 0.13, 0.05, 14, 5, (0, -0.02, z - 0.02), (math.pi / 2, 0, 0))
    vers_camera(o, CAM * 0.65)


@forme("anneau")
def anneau(o, p):
    v = var(p)
    m1 = o.bm("A", p.c[0], "metal", True)
    m2 = o.bm("B", sombre(p.c[1], 0.0), "metal", True)
    g = lum(o, p, "C", p.c[2], "brillant", False)
    lo, ep = p.long, p.epais
    R, r = 0.72, 0.135 * ep
    vert = (math.pi / 2, 0, 0)

    if v == 0:  # solitaire à grosse pierre
        tore(m1, R, r, 36, 8, (0, 0, R), vert)
        zt = 2 * R + 0.02
        Objet.tour(m1, [(0, zt - 0.1), (0.2, zt - 0.08), (0.36 * lo, zt + 0.17), (0.3 * lo, zt + 0.19), (0, zt + 0.1)], 12)
        _taille(g, g, disque(8, 0.4 * lo), 0.2 * lo, 0.2)
        for q in list(g.verts):
            q.co.z += zt + 0.3
        for i in range(4):
            t = i * math.pi / 2 + math.pi / 4
            trait(m2, [V(math.cos(t) * 0.22, math.sin(t) * 0.22, zt), V(math.cos(t) * 0.46 * lo, math.sin(t) * 0.46 * lo, zt + 0.28),
                       V(math.cos(t) * 0.34 * lo, math.sin(t) * 0.34 * lo, zt + 0.44)], 0.055, 6)
        for i in range(nb(p, 2, 6)):
            for s in (-1, 1):
                t = math.pi / 2 - s * (0.38 + i * 0.19)
                bille(g, (math.cos(t) * R, -r * 0.95, R + math.sin(t) * R), 0.055 * ep, 1)
    elif v == 1:  # chevalière
        tore(m1, R, r * 1.15, 36, 8, (0, 0, R), vert, (1, 1, 1.25))
        zt = 2 * R + 0.08
        c = disque(8, 0.52 * lo, 0.46, a0=math.pi / 8)
        vs = Objet.plaque(m1, c, 0.3)
        for q in vs:
            if q.co.z < 0.15:
                q.co.x *= 0.75
                q.co.y *= 0.65
            q.co.z += zt - 0.22
        trait(m2, [V(x * 0.84, y * 0.84, zt + 0.09) for x, y in c + c[:1]], 0.045, 6)
        vs = Objet.plaque(g, [(x, y) for x, y in etoile(nb(p, 4, 7), 0.3, 0.12)], 0.06)
        for q in vs:
            q.co.z += zt + 0.07
        for s in (-1, 1):
            tore(m2, r * 1.22, 0.035, 14, 4, (s * R * 0.87, 0, R + R * 0.5), (0, s * 1.0, 0))
            bille(g, (s * R * 0.7, -r * 1.2, R + R * 0.7), 0.075, 1)
        etirer(o, 1, 1, 1)
        for bm, *_ in o.parties.values():
            for q in bm.verts:
                q.co = Matrix.Rotation(0.42, 3, "X") @ q.co
    elif v == 2:  # torsade à deux métaux
        tours = nb(p, 3, 5)

        def brin(phase):
            pts = []
            for i in range(tours * 6 + 1):
                t = i / (tours * 6) * TAU
                a = t * tours + phase
                rr = R + math.cos(a) * r * 0.95
                pts.append(V(math.cos(t) * rr, math.sin(a) * r * 1.1 * lo, math.sin(t) * rr + R))
            return pts
        Objet.tube(m1, brin(0), r * 0.78, 4, bouts=False)
        Objet.tube(m2, brin(math.pi), r * 0.78, 4, bouts=False)
        for s in (-1, 1):
            tore(m1, R + s * r * 1.75, 0.045, 28, 3, (0, 0, R), vert)
        _taille(g, g, disque(6, 0.27), 0.14, 0.15)
        for q in list(g.verts):
            q.co = V(q.co.x, -q.co.z - 0.05, q.co.y + 2 * R + 0.12)
        tore(m1, 0.28, 0.07, 16, 5, (0, -0.02, 2 * R + 0.12), vert)
    else:  # trois anneaux entrelacés
        tore(m1, R * 0.78, r, 30, 7, (-0.55 * lo, 0.0, R * 0.95), (math.pi / 2 - 0.15, 0, 0.35))
        tore(m2, R * 0.78, r, 30, 7, (0.05, 0, R * 1.0), (math.pi / 2 - 1.1, 0.2, -0.4))
        tore(m1, R * 0.78, r, 30, 7, (0.62 * lo, 0, R * 0.93), (math.pi / 2 - 0.1, 0, -0.3))
        for x, z in ((-0.72 * lo, R * 1.73), (0.78 * lo, R * 1.7)):
            _taille(g, g, disque(6, 0.17), 0.09, 0.1)
            g.verts.ensure_lookup_table()
        g.verts.ensure_lookup_table()
        n = len(g.verts) // 2
        vs = list(g.verts)
        pencher(vs[:n], rx=0.8, pos=(-0.7 * lo, -0.05, R * 1.77))
        pencher(vs[n:], rx=0.8, pos=(0.76 * lo, -0.05, R * 1.75))
        for i in range(nb(p, 0, 7)):
            t = math.pi * (1.2 + i * 0.1)
            bille(g, (-0.55 * lo + math.cos(t) * R * 0.78, -0.2, R * 0.95 + math.sin(t) * R * 0.78), 0.05, 1)
    vers_camera(o, CAM * (0.35 if v < 2 else 0.6))


@forme("chaine")
def chaine(o, p):
    v = var(p)
    fer = o.bm("A", p.c[0], "metal", True)
    fer2 = o.bm("B", p.c[1], "metal", True)
    g = lum(o, p, "C", p.c[2], "metal", True)
    lo, ep = p.long, p.epais
    R, r = 0.2, 0.082 * ep

    def maillons(pts, bm_a, bm_b, ech=1.0):
        """Maillons ovales le long d'une ligne, alternativement à plat et de champ."""
        long_ = [0]
        for a, b in zip(pts, pts[1:]):
            long_.append(long_[-1] + (b - a).length)
        pas = R * 1.95 * ech
        n = int(long_[-1] / pas) + 1
        j = 0
        for i in range(n):
            s = i * long_[-1] / max(1, n - 1)
            while j < len(pts) - 2 and long_[j + 1] < s:
                j += 1
            axe = (pts[j + 1] - pts[j]).normalized()
            q = pts[j] + axe * (s - long_[j])
            cote = axe.cross(V(0.45, -0.75, 0.5)).normalized()
            if i % 2:
                cote = axe.cross(cote).normalized()
            m = Matrix((axe, cote, axe.cross(cote))).transposed()
            vs = tore(bm_a if i % 2 == 0 else bm_b, R * ech, r * ech, 10, 4, ech=(1.45, 0.95, 1))
            for w in vs:
                w.co = m @ w.co + q

    def manille(c, rz=0.0):
        tore(g, 0.3, 0.09 * ep, 18, 6, c, (math.pi / 2, 0, rz))
        boite(g, (c[0], c[1], c[2] - 0.3), (0.34, 0.24, 0.16), 0.04)

    if v == 0:  # chaîne en S entre deux anneaux
        def f(t):
            return ((t - 0.5) * 2.2 * lo, 0.45 * math.sin(t * TAU), 0.3 + t * 1.6 + 0.2 * math.sin(t * TAU))
        maillons(courbe(f, 30), fer, fer2, 1.1)
        for t, s in ((0, -1), (1, 1)):
            q = V(*f(t))
            tore(g, 0.33, 0.1 * ep, 20, 6, (q.x + s * 0.3, q.y, q.z + s * 0.1), (math.pi / 2, 0, -0.3))
    elif v == 1:  # enroulée en tas, un bout redressé
        def f(t):
            a = t * TAU * 1.35 + 2.2
            rr = 1.05 - 0.45 * t
            return (math.cos(a) * rr * lo, math.sin(a) * rr, 0.1 + t * 0.5)
        pts = courbe(f, 60)
        fin = pts[-1]
        pts += bezier(tuple(fin), (fin.x * 0.3, fin.y * 0.3, 1.4), (0.15, -0.3, 1.75), 10)[1:]
        maillons(pts, fer, fer2, 1.6)
        tore(g, 0.26, 0.095 * ep, 18, 6, (0.2, -0.32, 1.95), (math.pi / 2, 0, CAM))
        for i in range(nb(p, 0, 2)):
            tore(g, R * 1.3, r * 1.3, 10, 4, (p.u(-0.9, 0.9), -1.1 - p.u(0, 0.15), 0.07), (0, 0, p.u(0, 3)), (1.45, 0.95, 1))
    elif v == 2:  # fers et leur chaîne
        def fer_(cx, cz, rz):
            vs = []
            vs += tore(fer, 0.42, 0.13 * ep, 18, 5, ech=(1, 1, 1.6))
            vs += boite(g, (0.45, 0, 0), (0.22, 0.2, 0.36), 0.04)
            vs += boite(g, (-0.45, 0, 0), (0.16, 0.26, 0.3), 0.04)
            for i in range(nb(p, 4, 8)):
                t = i / nb(p, 4, 8) * TAU + 0.3
                vs += bille(g, (math.cos(t) * 0.54, math.sin(t) * 0.54, 0), 0.055, 1)
            pencher(vs, rx=0.75, rz=rz, pos=(cx, 0, cz))
        fer_(-0.95 * lo, 0.55, -1.2)
        fer_(0.95 * lo, 0.55, 1.2)
        maillons(bezier((-0.9 * lo, 0.1, 0.95), (0, -0.2, 2.45 * lo), (0.9 * lo, 0.1, 0.95), 24), fer2, fer, 1.15)
    else:  # chaîne pendante à crochet
        H = 2.3 * lo
        tore(g, 0.3, 0.09 * ep, 18, 6, (0, 0, H + 0.25), (math.pi / 2, 0, 0.3))
        maillons([V(0, 0, H), V(0.02, 0, H * 0.6), V(0, 0, 0.95)], fer, fer2, 1.2)
        boite(g, (0, 0, 0.82), (0.3, 0.22, 0.26), 0.05)
        Objet.tube(fer2, [V(0, 0, 0.75), V(0, 0, 0.45), V(0.12, 0, 0.18), V(0.38, 0, 0.1), V(0.58, 0, 0.25),
                          V(0.6, 0, 0.5), V(0.55, 0, 0.66)],
                   lambda t: 0.14 * ep * (1 - 0.9 * max(0, t - 0.55) / 0.45), 8)
        maillons(bezier((0.0, -0.05, H + 0.1), (0.85, -0.1, H * 0.7), (0.65, -0.1, H * 0.35), 14), fer2, fer, 0.85)
        for i in range(nb(p, 0, 3)):
            tore(g, 0.14, 0.03, 12, 4, (0, 0, 0.86 + i * 0.001 + (i - 1) * 0.08), (0, 0, 0), (1.25, 1, 1))
        for bm, *_ in o.parties.values():
            for q in bm.verts:
                q.co = Matrix.Rotation(0.5, 3, "Y") @ q.co


# ------------------------------------------------------------------ verrerie, masques, lanternes, clefs, livres

def _verre(o, p, rgb):
    return o.bm("V", rgb, "verre", True)


def _rempli(liq, verre, prof, niveau, cotes=20, cx=0.0):
    """Récipient plein jusqu'à `niveau` : couleur franche en bas (liquide vu à travers), verre au-dessus."""
    bas, haut = [prof[0]], []
    for (r0, z0), (r1, z1) in zip(prof, prof[1:]):
        if z1 <= niveau:
            bas.append((r1, z1))
        elif z0 < niveau:
            q = (r0 + (r1 - r0) * (niveau - z0) / (z1 - z0), niveau)
            bas.append(q)
            haut += [q, (r1, z1)]
        else:
            haut.append((r1, z1))
    Objet.tour(liq, bas + [(0, niveau)], cotes, (cx, 0, 0))
    Objet.tour(verre, haut, cotes, (cx, 0, 0))


@forme("fiole")
def fiole(o, p):
    v = var(p)
    liq = lum(o, p, "A", p.c[0], "brillant", True)
    liege = o.bm("B", (166, 122, 78), "mat", True)
    m = o.bm("C", p.c[1] if v != 2 else p.c[2], "metal" if v != 2 else "satin", True)
    verre = _verre(o, p, (150, 188, 205))
    lo, ep = p.long, p.epais

    def bouchon(z, r, cx=0.0):
        Objet.tour(liege, [(0, z - 0.1), (r * 0.82, z - 0.08), (r * 1.1, z + 0.17), (r * 0.95, z + 0.23),
                           (0, z + 0.23)], 12, (cx, 0, 0))

    def bulles(n, x, z0, z1, r):
        for _ in range(n):
            bille(liq, (x + p.u(-r, r), p.u(-r, r), p.u(z0, z1)), p.u(0.035, 0.075), 1)

    if v == 0:  # fiole ronde
        R = 0.75 * ep
        h = 0.55 * lo
        prof = [(0, 0), (R * 0.5, 0), (R * 0.87, R * 0.25), (R, R * 0.7), (R * 0.9, R * 1.12), (R * 0.56, R * 1.42),
                (R * 0.27, R * 1.54), (R * 0.27, R * 1.54 + h), (R * 0.36, R * 1.58 + h), (R * 0.3, R * 1.66 + h)]
        _rempli(liq, verre, prof, R * 1.05)
        bouchon(R * 1.66 + h, R * 0.27)
        tore(m, R * 0.29, 0.05, 18, 5, (0, 0, R * 1.54 + h * 0.85))
        tore(m, R * 0.29, 0.04, 18, 5, (0, 0, R * 1.58))
        bulles(nb(p, 2, 7), 0, R * 1.08, R * 1.3, R * 0.3)
        tore(liege, R * 1.02, 0.035, 28, 4, (0, 0, R * 0.7))
        trait(liege, [V(0, -R * 0.33, R * 1.54 + h * 0.8), V(0.3, -R * 0.75, R * 1.45), V(0.4, -R * 0.93, R * 1.05)], 0.022)
        boite(m, (0.42, -R * 0.95, R * 0.9), (0.24, 0.05, 0.3), 0.02, (0, -0.25, 0.4))
    elif v == 1:  # éprouvette effilée dans son support
        r = 0.27 * ep
        H = 2.0 * lo
        prof = [(0, 0.12), (r * 0.7, 0.18), (r, 0.42), (r, H), (r * 1.25, H + 0.06), (r * 1.05, H + 0.1)]
        _rempli(liq, verre, prof, H * 0.66, 16)
        bouchon(H + 0.1, r)
        for z in (0.55, H * 0.82):
            tore(m, r + 0.045, 0.05, 20, 5, (0, 0, z))
        for s in (-1, 1):
            trait(m, [V(s * (r + 0.07), 0, H * 0.82), V(s * (r + 0.22), 0, H * 0.45), V(s * (r + 0.07), 0, 0.55),
                      V(s * (r + 0.3), -0.05 * s, 0)], 0.05, 6)
        trait(m, [V(0, r + 0.07, 0.55), V(0, r + 0.42, 0)], 0.05, 6)
        bulles(nb(p, 3, 9), 0, H * 0.25, H * 0.66, r * 0.55)
    elif v == 2:  # erlenmeyer à étiquette
        R = 0.8 * ep
        h = 1.0 * lo
        prof = [(0, 0), (R * 0.9, 0), (R, 0.1), (R * 0.88, 0.27), (R * 0.27, h + 0.18), (R * 0.25, h + 0.6),
                (R * 0.34, h + 0.66)]
        nivo = h * 0.6
        _rempli(liq, verre, prof, nivo, 22)
        bouchon(h + 0.66, R * 0.27)
        tore(m, R * 0.35, 0.04, 18, 5, (0, 0, h + 0.66))

        def etiq(u, w):
            t = -math.pi / 2 - CAM * 0.1 + (u - 0.5) * 1.3
            z = 0.3 + w * h * 0.34
            r = R * (0.88 - 0.61 * (z - 0.27) / (h - 0.09)) + 0.035
            return (math.cos(t) * r, math.sin(t) * r, z)
        Objet.nappe(m, etiq, 8, 3, 0.01)
        x, y, z = etiq(0.5, 0.5)
        _glyphe(liege, p, x, z, 0.1, y - 0.03, 0.024, 4)
        bulles(nb(p, 2, 6), 0, nivo, nivo + 0.3, R * 0.25)
    else:  # flacon de parfum facetté à bouchon taillé
        w = 0.72 * ep
        h = 1.0 * lo
        prof = [(0, 0), (w * 0.72, 0), (w, h * 0.3), (w * 0.82, h * 0.82), (w * 0.24, h), (w * 0.2, h + 0.3),
                (w * 0.3, h + 0.34)]
        _rempli(liq, verre, prof, h * 0.66, 6)
        tore(m, w * 0.27, 0.06, 6, 6, (0, 0, h + 0.3))
        tore(m, w * 1.0, 0.04, 6, 5, (0, 0, h * 0.3))
        for i in range(6):
            t = i / 6 * TAU
            trait(m, [V(math.cos(t) * r, math.sin(t) * r, z) for r, z in prof[1:5]], 0.028)
        bille(liege, (0, 0, h + 0.36), w * 0.18, 1)
        _taille(m, liq, disque(6, w * 0.38), 0.2, 0.22)
        for q in list(m.verts)[-0:]:
            pass
        # bouchon-gemme posé au-dessus
        top = [q for q in m.verts if abs(q.co.z) < 0.23 and q.co.xy.length <= w * 0.39]
        top += [q for q in liq.verts if abs(q.co.z) < 0.23 and q.co.xy.length <= w * 0.39 and q.co.z < 0.0601]
        for q in top:
            q.co.z += h + 0.62


@forme("bocal")
def bocal(o, p):
    v = var(p)
    a = lum(o, p, "A", p.c[0], "brillant", True)
    c = o.bm("B", p.c[1], "satin", True)
    d = o.bm("C", p.c[2], "satin", True)
    verre = _verre(o, p, (96, 132, 152))
    lo, ep = p.long, p.epais
    R = 0.66 * ep
    H = 1.35 * lo

    def paroi(r, h, cotes=20):
        Objet.tour(verre, [(0, 0), (r * 0.9, 0), (r, 0.12), (r, h * 0.82), (r * 0.74, h * 0.94), (r * 0.74, h),
                           (r * 0.82, h + 0.04)], cotes)

    if v == 0:  # bocal de billes, couvercle vissé
        paroi(R, H)
        k = 0
        for couche in range(nb(p, 3, 4)):
            z = 0.21 + couche * 0.29
            if z > H * 0.78:
                break
            for i in range(5):
                t = i / 5 * TAU + couche * 0.6
                bille(a if i % 3 else d, (math.cos(t) * (R - 0.23), math.sin(t) * (R - 0.23), z + p.u(-0.04, 0.04)),
                      0.185, 2 if math.sin(t) < 0 else 1)
        Objet.tour(c, [(R * 0.84, H), (R * 0.86, H + 0.2), (R * 0.78, H + 0.24), (0, H + 0.26)], 20)
        for z in (H + 0.04, H + 0.1, H + 0.16):
            tore(c, R * 0.86, 0.022, 18, 3, (0, 0, z))
    elif v == 1:  # coiffé d'un tissu ficelé
        _rempli(a, verre, [(0, 0), (R * 0.9, 0), (R, 0.12), (R, H * 0.82), (R * 0.74, H * 0.94), (R * 0.74, H),
                           (R * 0.82, H + 0.04)], H * 0.68)
        n = 36
        vs = Objet.tour(c, [(R * 1.12, H - 0.22), (R * 0.82, H + 0.02), (R * 0.85, H + 0.1), (R * 0.5, H + 0.27),
                            (0, H + 0.3)], n)
        for q in vs[:n]:
            t = math.atan2(q.co.y, q.co.x)
            k = 1 + 0.12 * math.sin(t * 9)
            q.co.x *= k
            q.co.y *= k
            q.co.z += 0.07 * math.cos(t * 9)
        tore(d, R * 0.84, 0.045, 28, 5, (0, 0, H + 0.02))
        for s in (-1, 1):
            tore(d, 0.11, 0.028, 12, 4, (s * 0.13, -R * 0.93, H + 0.02), (math.pi / 2, s * 0.4, 0), (1.3, 0.8, 1))
            trait(d, [V(0, -R * 0.92, H), V(s * 0.17, -R * 1.02, H - 0.32)], 0.027)
        boite(d, (0, -R - 0.02, H * 0.4), (R * 0.95, 0.05, H * 0.26), 0.01)
        _glyphe(c, p, 0, H * 0.4, H * 0.085, -R - 0.05, 0.028, 4)
    elif v == 2:  # grand bocal à étrier contenant un spécimen
        paroi(R * 1.05, H * 1.1)
        h = H * 1.1
        Objet.tour(verre, [(R * 0.82, h + 0.03), (R * 0.82, h + 0.14), (R * 0.45, h + 0.24), (0, h + 0.25)], 20)
        for z in (h, h - 0.14):
            tore(c, R * 0.82, 0.045, 24, 5, (0, 0, z))
        trait(c, [V(-R * 0.84, 0, h - 0.1), V(-R * 0.9, 0, h + 0.18), V(0, 0, h + 0.33), V(R * 0.9, 0, h + 0.18),
                  V(R * 0.84, 0, h - 0.1)], 0.045, 6)

        def ver(t):
            a_ = t * TAU * 1.6
            r = R * 0.5 * (1 - t * 0.55)
            return (math.cos(a_) * r, math.sin(a_) * r, 0.22 + t * h * 0.6)
        Objet.tube(a, courbe(ver, 26), lambda t: 0.17 * ep * (0.25 + 0.75 * math.sin(math.pi * min(0.9, t * 0.8 + 0.2))), 8)
        fin = V(*ver(1))
        bille(a, fin, 0.2 * ep, 2)
        for s in (-1, 1):
            bille(d, fin + V(s * 0.1, -0.18 * ep, 0.04), 0.055, 1)
        for _ in range(nb(p, 2, 8)):
            bille(d, (p.u(-0.3, 0.3), p.u(-0.3, 0.3), p.u(h * 0.6, h * 0.88)), p.u(0.03, 0.06), 1)
    else:  # lucioles en bocal, couvercle percé et anse
        paroi(R, H, 8)
        for _ in range(nb(p, 6, 14)):
            t, r = p.u(0, TAU), p.u(0.05, R - 0.2)
            q = V(math.cos(t) * r, math.sin(t) * r, p.u(0.3, H * 0.8))
            bille(a, q, 0.085, 1)
            for s in (-1, 1):
                vs = Objet.boule(d, (0, 0, 0), (0.09, 0.015, 0.04), 0, 1)
                pencher(vs, ry=s * 0.5, pos=q + V(s * 0.1, 0.02, 0.07))
        for z in (0.1, H * 0.82):
            tore(c, R * 1.0, 0.045, 8, 5, (0, 0, z))
        for i in range(8):
            t = i / 8 * TAU
            trait(c, [V(math.cos(t) * R * 1.01, math.sin(t) * R * 1.01, z) for z in (0.1, H * 0.82)], 0.028)
        Objet.tour(c, [(R * 0.86, H), (R * 0.86, H + 0.18), (0, H + 0.22)], 8)
        tore(c, R * 0.8, 0.035, 20, 4, (0, 0, H + 0.17), (math.pi / 2, 0, 0.2), arc=math.pi)
        for i in range(5):
            bille(d, (math.cos(i * 1.4) * 0.3, math.sin(i * 1.4) * 0.3, H + 0.22), 0.05, 1)
        Objet.tour(d, [(0, 0.04), (R * 0.82, 0.05), (R * 0.5, 0.17), (0, 0.2)], 8)


def _coque(bm, contour_larg, z0, z1, prof, trous=(), nu=12, nv=13, ep=0.07, relief=None):
    """Masque bombé : demi-coque face à -Y, largeur contour_larg(w), trous elliptiques [(x, z, rx, rz)]."""
    def pt(u, w, dy):
        z = z0 + (z1 - z0) * w
        lw = contour_larg(w)
        a = (u - 0.5) * 2
        x = a * lw
        y = -prof * math.cos(a * 1.25) * (0.7 + 0.3 * math.sin(math.pi * w))
        if relief:
            y -= relief(x, z)
        return V(x, y + dy, z)

    def dans_trou(x, z):
        return any(((x - tx) / rx) ** 2 + ((z - tz) / rz) ** 2 < 1 for tx, tz, rx, rz in trous)
    faces = set()
    for i in range(nu):
        for j in range(nv):
            c = pt((i + 0.5) / nu, (j + 0.5) / nv, 0)
            if not dans_trou(c.x, c.z):
                faces.add((i, j))
    av, ar = {}, {}

    def s(d, i, j, dy):
        if (i, j) not in d:
            q = pt(i / nu, j / nv, dy)
            # recale les bords des trous sur l'ellipse
            for tx, tz, rx, rz in trous:
                k = math.hypot((q.x - tx) / rx, (q.z - tz) / rz)
                if 0.01 < k < 1.22:
                    u2 = 0.5 + (tx + (q.x - tx) / k) / contour_larg(j / nv) / 2
                    q = pt(u2, (tz + (q.z - tz) / k - z0) / (z1 - z0), dy)
            d[(i, j)] = bm.verts.new(q)
        return d[(i, j)]
    for i, j in faces:
        coins = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
        bm.faces.new([s(av, a, b, 0) for a, b in coins])
        bm.faces.new([s(ar, a, b, ep) for a, b in reversed(coins)])
        for (e, voisin) in enumerate(((i, j - 1), (i + 1, j), (i, j + 1), (i - 1, j))):
            if voisin not in faces:
                a, b = coins[e], coins[(e + 1) % 4]
                bm.faces.new((s(ar, *a, ep), s(ar, *b, ep), s(av, *b, 0), s(av, *a, 0)))
    return pt


def _cercle_trou(bm, pt, z0, z1, larg, trou, r=0.04):
    """Cerne un trou du masque d'un bourrelet."""
    tx, tz, rx, rz = trou
    pts = []
    for i in range(17):
        a = i / 16 * TAU
        x, z = tx + math.cos(a) * rx, tz + math.sin(a) * rz
        w = (z - z0) / (z1 - z0)
        pts.append(pt(0.5 + x / larg(w) / 2, w, -0.015))
    Objet.tube(bm, pts, r, 4)


@forme("masque")
def masque(o, p):
    v = var(p)
    a = o.bm("A", p.c[0], "satin", True)
    b = o.bm("B", p.c[1], "satin", True)
    g = lum(o, p, "C", p.c[2], "metal", True)
    n_ = o.bm("D", sombre(p.c[1], 0.65), "mat", True)
    lo, ep = p.long, p.epais
    H = 1.8 * lo

    def larg_ovale(w):
        return 0.72 * ep * max(0.12, math.sin(math.pi * (0.08 + 0.84 * w))) ** 0.65 * (0.82 + 0.25 * w)

    def pose(pt, x, z, larg, z0, z1, dy=-0.02):
        w = (z - z0) / (z1 - z0)
        return pt(0.5 + x / larg(w) / 2, w, dy)

    def nez(pt, larg, z0, z1, h):
        pts = [pose(pt, 0, z, larg, z0, z1, -0.0) - V(0, k, 0) for z, k in
               ((h * 0.66, 0.0), (h * 0.52, 0.07), (h * 0.41, 0.17), (h * 0.37, 0.03))]
        Objet.tube(a, pts, lambda t: 0.04 + 0.07 * t, 8)

    def rivets(pt, larg, n):
        for i in range(n):
            t = i / n * TAU
            w = 0.5 + 0.43 * math.sin(t)
            u = 0.5 + 0.42 * math.cos(t)
            bille(g, pt(u, w, -0.03), 0.05, 1)

    if v == 0:  # masque de cérémonie
        trous = [(-0.29 * ep, H * 0.62, 0.19 * ep, 0.11), (0.29 * ep, H * 0.62, 0.19 * ep, 0.11)]
        pt = _coque(a, larg_ovale, 0, H, 0.42, trous)
        for t in trous:
            _cercle_trou(n_, pt, 0, H, larg_ovale, t, 0.05)
            _cercle_trou(g, pt, 0, H, larg_ovale, (t[0], t[1], t[2] * 1.4, t[3] * 1.65), 0.028)
        nez(pt, larg_ovale, 0, H, H)
        bouche = [pose(pt, x, H * 0.2 + z, larg_ovale, 0, H, -0.03) for x, z in
                  ((-0.26, 0.05), (-0.1, -0.02), (0, 0.02), (0.1, -0.02), (0.26, 0.05))]
        trait(b, bouche, 0.055, 6)
        for i in range(nb(p, 3, 7)):
            x = (i - (nb(p, 3, 7) - 1) / 2) * 0.13
            trait(g, [pose(pt, x * 0.45, H * 0.72, larg_ovale, 0, H), pose(pt, x * 1.2, H * (0.92 - abs(x) * 0.12),
                                                                              larg_ovale, 0, H)], 0.032)
        bille(g, pose(pt, 0, H * 0.73, larg_ovale, 0, H, -0.05), 0.085, 2)
        for s in (-1, 1):
            trait(b, [pose(pt, s * 0.27 * ep, H * 0.53, larg_ovale, 0, H), pose(pt, s * 0.32 * ep, H * 0.42, larg_ovale,
                                                                                    0, H),
                      pose(pt, s * 0.36 * ep, H * 0.28, larg_ovale, 0, H)], 0.04)
    elif v == 1:  # démon cornu
        def larg(w):
            return (0.3 + 0.5 * math.sin(math.pi * min(1, w * 0.62 + 0.08))) * ep
        h = H * 0.85
        trous = [(-0.3 * ep, h * 0.63, 0.2 * ep, 0.1), (0.3 * ep, h * 0.63, 0.2 * ep, 0.1),
                 (0, h * 0.24, 0.36 * ep, 0.11)]
        pt = _coque(a, larg, 0, h, 0.45, trous)
        for t in trous:
            _cercle_trou(n_, pt, 0, h, larg, t, 0.055)
        nez(pt, larg, 0, h, h)
        for s in (-1, 1):
            Objet.tube(b, bezier((s * 0.45 * ep, -0.2, h * 0.82), (s * 1.25 * ep, -0.25, h * 0.98),
                                 (s * 0.92 * ep, -0.15, h * 1.5), 10), lambda t: 0.19 * (1 - t) ** 0.8, 9)
            trait(b, [pose(pt, s * 0.08, h * 0.71, larg, 0, h, -0.07), pose(pt, s * 0.3 * ep, h * 0.76, larg, 0, h, -0.09),
                      pose(pt, s * 0.52 * ep, h * 0.83, larg, 0, h, -0.06)], 0.075, 6)
            for x, sens, L in ((0.22, -1, 0.17), (0.08, -1, 0.09), (0.19, 1, 0.14)):
                q = pose(pt, s * x * ep, h * (0.24 - sens * 0.055), larg, 0, h, -0.04)
                Objet.tube(g, [q, q + V(0, -0.03, sens * L)], lambda t: 0.055 * (1 - t), 6)
        _taille(g, g, disque(4, 0.1, 0.17, a0=math.pi / 2), 0.05, 0.02)
        for q in list(g.verts):
            if q.co.length < 0.19:
                q.co = V(q.co.x, -q.co.z, q.co.y) + pose(pt, 0, h * 0.82, larg, 0, h, -0.04)
    elif v == 2:  # bec de médecin de peste
        def larg(w):
            return 0.66 * ep * max(0.15, math.sin(math.pi * (0.12 + 0.78 * w))) ** 0.6
        h = H * 0.75
        trous = [(-0.3 * ep, h * 0.66, 0.2, 0.19), (0.3 * ep, h * 0.66, 0.2, 0.19)]
        pt = _coque(a, larg, 0, h, 0.34, trous, 11, 11)
        for t in trous:
            _cercle_trou(g, pt, 0, h, larg, t, 0.07)
            q = pose(pt, t[0], t[1], larg, 0, h, 0.04)
            Objet.boule(n_, q, (0.2, 0.05, 0.19), 0, 2)
        L = 1.1 * lo
        bec = bezier((0, -0.32, h * 0.47), (0, -0.32 - L * 0.75, h * 0.52), (0, -0.3 - L, h * -0.02), 12)
        Objet.tube(b, bec, lambda t: 0.3 * ep * (1 - t) ** 0.75, 8)
        trait(n_, [q + V(0, 0, 0.3 * ep * (1 - i / 12) ** 0.75) for i, q in enumerate(bec)], 0.03)
        for i in range(nb(p, 2, 4)):
            tore(g, 0.3 * ep * (1 - (i + 1) / 12) ** 0.75 + 0.012, 0.028, 10, 4, bec[i + 1],
                 (math.pi / 2 + 0.12 * i, 0, 0))
        rivets(pt, larg, nb(p, 6, 8))
        for s in (-1, 1):
            trait(n_, [V(s * 0.6 * ep, -0.05, h * 0.66), V(s * 0.85 * ep, 0.35, h * 0.72)], 0.055)
        m = Matrix.Rotation(-0.45, 4, "Z")
        for bm, *_ in o.parties.values():
            for q in bm.verts:
                q.co = m @ q.co
    else:  # demi-masque de théâtre brisé
        trous = [(-0.29 * ep, H * 0.62, 0.19 * ep, 0.13), (0.29 * ep, H * 0.62, 0.19 * ep, 0.13),
                 (0, H * 0.24, 0.3 * ep, 0.13)]
        pt = _coque(a, larg_ovale, 0, H, 0.42, trous)
        # la partie basse droite manque : on retire les sommets au-delà d'une ligne brisée
        import bmesh
        perdus = [q for q in a.verts
                  if q.co.x > 0.12 + 0.55 * max(0, q.co.z / H - 0.15) + 0.08 * math.sin(q.co.z * 14)
                  and q.co.z < H * 0.55]
        bmesh.ops.delete(a, geom=perdus, context="VERTS")
        for t in trous[:2]:
            _cercle_trou(n_, pt, 0, H, larg_ovale, t, 0.055)
        _cercle_trou(b, pt, 0, H, larg_ovale, (-0.02, H * 0.24, 0.27 * ep, 0.13), 0.05)
        nez(pt, larg_ovale, 0, H, H)
        for s in (-1, 1):
            trait(b, [pose(pt, s * 0.08, H * 0.75, larg_ovale, 0, H, -0.04),
                      pose(pt, s * 0.3 * ep, H * 0.8, larg_ovale, 0, H, -0.05),
                      pose(pt, s * 0.5 * ep, H * 0.72, larg_ovale, 0, H, -0.03)], 0.06, 6)
        fel = [(0.12, H * 0.96), (0.02, H * 0.87), (0.13, H * 0.79), (0.03, H * 0.7), (0.07, H * 0.6)]
        trait(n_, [pose(pt, x, z, larg_ovale, 0, H) for x, z in fel], 0.026)
        rivets(pt, larg_ovale, nb(p, 0, 6) * 2)
        frag = debout(a, [(-0.2, -0.18), (0.24, -0.08), (0.14, 0.2), (-0.12, 0.14)], 0.09)
        pencher(frag, ry=0.6, pos=(0.75, -0.4, 0.2))
    vers_camera(o, CAM * 0.55)


@forme("lanterne")
def lanterne(o, p):
    v = var(p)
    fer = o.bm("A", p.c[0], "metal" if v != 1 else "satin", False)
    fl = o.bm("B", clair(p.c[2], 0.15), "lueur", True)
    verre = lum(o, p, "C", p.c[2], "verre" if v != 1 else "satin", True)
    d = o.bm("D", p.c[1], "satin", True)
    lo, ep = p.long, p.epais

    def flamme_(z, r=0.15, h=0.45, x=0.0):
        flamme(fl, (x, 0, z), h, r, 0.12, 8)

    def montants(n, r, z0, z1, e=0.05, a0=0.0):
        for i in range(n):
            t = a0 + i / n * TAU
            trait(fer, [V(math.cos(t) * r, math.sin(t) * r, z0), V(math.cos(t) * r, math.sin(t) * r, z1)], e, 4)

    if v == 0:  # falot carré
        w, H = 0.52 * ep, 1.15 * lo
        z0 = 0.26
        boite(fer, (0, 0, 0.18), (w * 2.3, w * 2.3, 0.16), 0.04)
        for x in (-1, 1):
            for y in (-1, 1):
                boite(fer, (x * w, y * w, 0.05), (0.18, 0.18, 0.12), 0.04)
        montants(4, w * 1.414 * 0.96, z0, z0 + H, 0.075, math.pi / 4)
        Objet.tour(verre, [(w * 1.22, z0), (w * 1.22, z0 + H)], 4) if False else None
        for x, y in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            boite(verre, (x * w * 0.93, y * w * 0.93, z0 + H / 2), (0.02 if x else w * 1.8, 0.02 if y else w * 1.8, H))
        for x in (-1, 1):
            trait(fer, [V(x * 0.0, -w * 0.97, z0 + H * 0.5 - 0.0), V(x * w * 0.9, -w * 0.97, z0 + H * 0.5)], 0.02) if p.detail > 0.6 else None
        boite(fer, (0, 0, z0 + H + 0.06), (w * 2.35, w * 2.35, 0.14), 0.04)
        vs = Objet.tour(fer, [(w * 1.6, z0 + H + 0.12), (w * 0.5, z0 + H + 0.55), (w * 0.28, z0 + H + 0.62),
                              (0, z0 + H + 0.62)], 4)
        pencher(vs, rz=math.pi / 4)
        boite(fer, (0, 0, z0 + H + 0.67), (0.24, 0.24, 0.14), 0.04)
        tore(d, 0.3, 0.05, 20, 5, (0, 0, z0 + H + 0.98), (math.pi / 2, 0, 0.3))
        Objet.tour(d, [(0, z0), (0.16, z0), (0.15, z0 + 0.3), (0, z0 + 0.32)], 10)
        flamme_(z0 + 0.34, 0.17, 0.55)
    elif v == 1:  # lampion de papier
        R, H = 0.75 * ep, 1.3 * lo
        z0 = 0.55
        prof = [(R * 0.45, z0)] + [(R * (0.45 + 0.55 * math.sin(math.pi * i / 10) ** 0.6), z0 + H * i / 10)
                                   for i in range(1, 10)] + [(R * 0.45, z0 + H)]
        Objet.tour(verre, prof, 20)
        for r, z in prof[1:-1:2]:
            tore(d, r + 0.004, 0.012 + 0.014 * p.detail, 20, 3, (0, 0, z))
        for z, s in ((z0, -1), (z0 + H, 1)):
            Objet.tour(fer, [(0, z - 0.09), (R * 0.52, z - 0.09), (R * 0.52, z + 0.09), (0, z + 0.09)], 16)
        tore(fer, 0.2, 0.035, 16, 4, (0, 0, z0 + H + 0.22), (math.pi / 2, 0, 0.2))
        trait(fer, [V(0, 0, z0 + H + 0.4), V(0, 0, z0 + H + 0.75)], 0.03)
        bille(d, (0, 0, z0 - 0.19), 0.12, 2)
        for i in range(nb(p, 8, 14)):
            t = i / nb(p, 8, 14) * TAU
            trait(d, [V(math.cos(t) * 0.06, math.sin(t) * 0.06, z0 - 0.24),
                      V(math.cos(t) * 0.15, math.sin(t) * 0.15, 0.0)], 0.028)
        _glyphe(fer, p, 0, z0 + H / 2, 0.24, -R - 0.02, 0.045)
    elif v == 2:  # hexagonale à dôme, suspendue
        R, H = 0.62 * ep, 1.1 * lo
        z0 = 0.5
        Objet.tour(fer, [(0, 0.05), (0.09, 0.12), (0.06, 0.24), (R * 0.45, 0.3), (R * 1.08, z0), (R * 1.08, z0 + 0.09),
                         (0, z0 + 0.09)], 6)
        Objet.tour(verre, [(R * 0.82, z0 + 0.08), (R, z0 + H)], 6)
        for i in range(6):
            t = i / 6 * TAU
            trait(fer, [V(math.cos(t) * R * 0.86, math.sin(t) * R * 0.86, z0 + 0.06),
                        V(math.cos(t) * R * 1.03, math.sin(t) * R * 1.03, z0 + H)], 0.05, 4)
            if p.detail > 0.45:
                trait(d, [V(math.cos(t) * R * 1.3, math.sin(t) * R * 1.3, z0 + H + 0.06),
                          V(math.cos(t) * R * 1.32, math.sin(t) * R * 1.32, z0 + H - 0.2)], 0.02)
                bille(d, (math.cos(t) * R * 1.32, math.sin(t) * R * 1.32, z0 + H - 0.24), 0.06, 1)
        Objet.tour(fer, [(0, z0 + H), (R * 1.35, z0 + H), (R * 1.3, z0 + H + 0.1), (R * 0.75, z0 + H + 0.38),
                         (R * 0.2, z0 + H + 0.52), (0.07, z0 + H + 0.62), (0, z0 + H + 0.62)], 6)
        tore(d, 0.14, 0.035, 14, 4, (0, 0, z0 + H + 0.74), (math.pi / 2, 0, 0.3))
        trait(d, [V(0, 0, z0 + H + 0.9), V(0, 0, z0 + H + 1.3)], 0.03)
        Objet.tour(d, [(0, z0 + 0.09), (0.19, z0 + 0.1), (0.13, z0 + 0.25), (0, z0 + 0.25)], 10)
        flamme_(z0 + 0.27, 0.19, 0.62)
    else:  # lanterne au bout d'une crosse
        H = 2.3 * lo
        trait(d, [V(-0.62, 0, 0), V(-0.6, 0, H * 0.6), V(-0.56, 0, H), V(-0.32, 0, H + 0.28), V(0.08, 0, H + 0.3),
                  V(0.3, 0, H + 0.1), V(0.3, 0, H - 0.08)], 0.085 * ep, 8)
        for i in range(nb(p, 2, 6)):
            tore(fer, 0.095 * ep, 0.03, 10, 4, (-0.615, 0, 0.3 + i * 0.13))
        R = 0.42 * ep
        c = (0.3, 0, H - 0.95)
        tore(fer, 0.09, 0.03, 12, 4, (0.3, 0, H - 0.13), (math.pi / 2, 0, 0))
        Objet.tour(fer, [(0, c[2] + 0.66), (R * 0.95, c[2] + 0.45), (R * 0.8, c[2] + 0.38), (0, c[2] + 0.38)], 12, (0.3, 0, 0))
        trait(fer, [V(0.3, 0, c[2] + 0.62), V(0.3, 0, H - 0.2)], 0.035)
        bille(verre, c, R, 3)
        for t in (0, math.pi / 2):
            tore(fer, R + 0.015, 0.035, 20, 3, c, (math.pi / 2, 0, t + CAM + 0.75))
        tore(fer, R + 0.015, 0.04, 20, 3, c)
        Objet.tour(fer, [(0, c[2] - R - 0.2), (0.07, c[2] - R - 0.1), (R * 0.55, c[2] - R + 0.04), (0, c[2] - R + 0.08)],
                   10, (0.3, 0, 0))
        flamme(fl, (0.3, 0, c[2] - R * 0.62), R * 1.45, R * 0.42, 0.14, 8)


@forme("clef")
def clef(o, p):
    v = var(p)
    m = o.bm("A", p.c[0], "metal", True)
    m2 = o.bm("B", p.c[1], "metal", True)
    g = lum(o, p, "C", p.c[2], "brillant", False)
    lo, ep = p.long, p.epais
    face = (math.pi / 2, 0, 0)

    def tige(z0, z1, x=0.0, y=0.0, r=0.115, bm=None, dents=2, sens=1):
        bm = m if bm is None else bm
        trait(bm, [V(x, y, z0), V(x, y, z1)], r * ep, 6 if v == 3 else 8)
        bille(bm, (x, y, z0), r * ep * 1.25, 1 if z0 < 0 else 2)
        for i in range(dents):
            z = z0 + 0.14 + i * 0.22
            L = (0.42, 0.28, 0.36, 0.22)[(i + var(p)) % 4] * ep
            boite(bm, (x + sens * (r * ep + L / 2 - 0.02), y, z), (L, r * 1.5, 0.14), 0.025)
        for z in (z1 - 0.08, z1 - 0.22)[:1 if v == 3 else 2]:
            tore(m2, r * ep * 1.25, 0.04, 10, 4, (x, y, z))

    if v == 0:  # anneau ouvragé à trèfles
        H = 1.5 * lo
        tige(0, H, dents=nb(p, 2, 4))
        z = H + 0.45
        tore(m, 0.45, 0.095 * ep, 24, 6, (0, 0, z), face)
        for a in (math.pi / 2, 0, math.pi):
            tore(m2, 0.19, 0.065 * ep, 14, 5, (math.cos(a) * 0.62, 0, z + math.sin(a) * 0.62), face)
        _taille(g, g, disque(8, 0.24), 0.13, 0.13)
        for q in list(g.verts):
            q.co = V(q.co.x, -q.co.z, q.co.y + z)
        for a in (0.785, 2.356, 3.927, 5.498):
            trait(m2, [V(math.cos(a) * 0.22, 0, z + math.sin(a) * 0.22), V(math.cos(a) * 0.42, 0, z + math.sin(a) * 0.42)],
                  0.04, 6)
    elif v == 1:  # tête de mort
        H = 1.45 * lo
        tige(0, H, dents=nb(p, 2, 3), r=0.13)
        z = H + 0.42
        Objet.boule(m, (0, 0, z + 0.08), (0.46, 0.34 * ep, 0.44), 0, 3)
        boite(m, (0, -0.02, z - 0.31), (0.46, 0.4 * ep, 0.28), 0.09)
        for s in (-1, 1):
            Objet.boule(m2, (s * 0.18, -0.32 * ep, z + 0.02), (0.135, 0.07, 0.14), 0, 2)
            bille(g, (s * 0.18, -0.37 * ep, z + 0.01), 0.065, 1)
            trait(m2, bezier((s * 0.35, 0, z + 0.3), (s * 0.85, 0, z + 0.45), (s * 0.72, 0, z + 0.85), 9), 0.085, 7)
        debout(m2, [(0, z - 0.09), (0.07, z - 0.21), (-0.07, z - 0.21)], 0.06, -0.33 * ep)
        for i in range(5):
            boite(m2, (-0.16 + i * 0.08, -0.22 * ep - 0.01, z - 0.36), (0.025, 0.06, 0.15))
    elif v == 2:  # clef-engrenage
        H = 1.45 * lo
        tige(0, H, dents=0, r=0.12)
        for i, (w, h) in enumerate(((0.62, 0.55), )):
            c = [(0.08, 0.08), (w * ep, 0.08), (w * ep, 0.24), (0.36 * ep, 0.24), (0.36 * ep, 0.34), (w * ep, 0.34),
                 (w * ep, h), (0.08, h)]
            debout(m, c, 0.14)
        z = H + 0.5
        n = nb(p, 8, 14)
        c = []
        for i in range(n):
            for k, r in ((0.0, 0.5), (0.18, 0.68), (0.5, 0.68), (0.68, 0.5)):
                a = (i + k) / n * TAU
                c.append((math.cos(a) * r, z + math.sin(a) * r))
        debout(m2, c, 0.15)
        tore(m, 0.37, 0.085, 24, 6, (0, -0.08, z), face)
        for i in range(3):
            a = i / 3 * TAU + math.pi / 2
            trait(m, [V(0, -0.11, z), V(math.cos(a) * 0.36, -0.11, z + math.sin(a) * 0.36)], 0.055, 6)
        Objet.boule(g, (0, -0.14, z), (0.15, 0.1, 0.15), 0, 2)
    else:  # trousseau
        z = 1.85
        tore(m2, 0.45, 0.075 * ep, 18, 4, (0, 0, z), face)
        n = nb(p, 3, 4)
        for i in range(n):
            ang = -0.62 + 1.24 * i / (n - 1)
            av = len(m.verts), len(m2.verts), len(g.verts)
            L = (1.25, 1.55, 1.1, 0.95)[i] * lo
            bm = m if i % 2 == 0 else m2
            tige(-L, -0.35, r=0.075, bm=bm, dents=2, sens=1 if i < n / 2 else -1)
            if i % 3 == 0:
                tore(bm, 0.2, 0.07 * ep, 12, 5, (0, 0, -0.16), face)
            elif i % 3 == 1:
                tore(bm, 0.22, 0.07 * ep, 4, 5, (0, 0, -0.14), face)
                bille(g, (0, 0, -0.14), 0.11, 1)
            else:
                for dx, dz in ((0, -0.05), (-0.13, -0.24), (0.13, -0.24)):
                    tore(bm, 0.1, 0.05 * ep, 8, 4, (dx, 0, dz), face)
            rot = Matrix.Rotation(-ang, 4, "Y")
            for k, b_ in enumerate((m, m2, g)):
                for q in list(b_.verts)[av[k]:]:
                    q.co = rot @ q.co + V(math.sin(ang) * 0.45, (i - n / 2) * 0.09, z - math.cos(ang) * 0.45)
        return vers_camera(o, CAM * 0.6)
    m_ = Matrix.Rotation(CAM * 0.6, 4, "Z") @ Matrix.Rotation(0.5, 4, "Y")
    for bm, *_ in o.parties.values():
        for q in bm.verts:
            q.co = m_ @ q.co


@forme("livre")
def livre(o, p):
    v = var(p)
    cuir = o.bm("A", p.c[0], "satin", False)
    pages = o.bm("B", (232, 220, 188), "mat", False)
    metal = o.bm("C", p.c[2], "metal", False)
    g = lum(o, p, "D", p.c[1], "brillant", False)
    lo, ep = p.long, p.epais

    def volume(w, e, h, z=0.0, coins=True, dos=True):
        """Tome debout : largeur w (X), épaisseur e (Y), hauteur h ; dos à gauche, plat face à -Y."""
        t = 0.09
        for s in (-1, 1):
            boite(cuir, (0, s * e / 2, z + h / 2), (w, t, h), 0.03)
        Objet.tube(cuir, [V(-w / 2 + 0.02, 0, z), V(-w / 2 + 0.02, 0, z + h)], e / 2 + t / 2, 12, 0.6)
        boite(pages, (0.02, 0, z + h / 2), (w - 0.1, e - t * 0.8, h - 0.11), 0.01)
        for k in range(nb(p, 2, 5)):
            y = -e / 2 + (k + 1) * e / (nb(p, 2, 5) + 1)
            trait(cuir, [V(w / 2 - 0.035, y, z + 0.08), V(w / 2 - 0.035, y, z + h - 0.08)], 0.008, 3)
        if dos:
            for zz in (0.18, 0.5, 0.82):
                Objet.tube(metal, [V(-w / 2 + 0.01, 0, z + h * zz - 0.04), V(-w / 2 + 0.01, 0, z + h * zz + 0.04)],
                           e / 2 + t / 2 + 0.03, 12, 0.64)
        if coins:
            y = -e / 2 - t / 2
            for sx in (-1, 1):
                for sz in (0, 1):
                    cx, cz = sx * w / 2, z + sz * h
                    dz = 0.28 if sz == 0 else -0.28
                    c = [(cx, cz), (cx - sx * 0.3, cz), (cx, cz + dz)]
                    if (sx > 0) == (sz == 1):
                        c.reverse()
                    debout(metal, c, 0.06, y)

    if v == 0:  # grimoire debout à fermoirs
        w, e, h = 1.25, 0.45 * ep, 1.65 * lo
        volume(w, e, h)
        y = -e / 2 - 0.07
        tore(metal, 0.3, 0.05, 24, 5, (0, y, h * 0.55), (math.pi / 2, 0, 0))
        _taille(g, g, disque(8, 0.21), 0.12, 0.05)
        for q in list(g.verts):
            q.co = V(q.co.x, -q.co.z + y, q.co.y + h * 0.55)
        for zz in (0.28, 0.72):
            boite(metal, (w / 2 - 0.1, y + 0.01, h * zz), (0.36, 0.07, 0.14), 0.025)
            boite(metal, (w / 2 + 0.05, 0, h * zz), (0.07, e + 0.18, 0.13), 0.02)
        _glyphe(g, p, 0, h * 0.2, 0.11, y, 0.028, 4)
        vers_camera(o, CAM * 0.35)
    elif v == 1:  # livre ouvert
        L = 1.05 * lo

        def page(s, dz, courb, larg=1.0, prof=1.45):
            def f(u, w):
                x = s * u * L * larg
                z = 0.12 + dz + courb * math.sin(math.pi * min(1, u * 1.15)) + u * 0.12
                return (x, (w - 0.5) * prof, z)
            return f
        for s in (-1, 1):
            Objet.nappe(cuir, page(s, -0.1, 0.0, 1.08, 1.6), 6, 2, 0.08) if s > 0 else \
                Objet.nappe(cuir, lambda u, w: page(-1, -0.1, 0.0, 1.08, 1.6)(1 - u, w), 6, 2, 0.08)
            for k in range(3):
                f = page(s, k * 0.06 * ep, 0.14 + k * 0.02, 1.0 - k * 0.012, 1.42)
                if s > 0:
                    Objet.nappe(pages, f, 8, 2, 0.05 * ep)
                else:
                    Objet.nappe(pages, lambda u, w, f=f: f(1 - u, w), 8, 2, 0.05 * ep)
            f = page(s, 0.12 * ep + 0.05 * ep, 0.18, 0.99, 1.42)
            n = nb(p, 4, 8)
            for i in range(n):
                w = 0.82 - i * 0.62 / n
                u1 = p.u(0.7, 0.88)
                if not (s > 0 and i >= n // 2):
                    trait(cuir, [V(*f(0.14 + (u1 - 0.14) * k / 5, w)) + V(0, 0, 0.022) for k in range(6)], 0.014, 3)
            if s > 0:
                c = V(*f(0.55, 0.3)) + V(0, 0, 0.02)
                tore(g, 0.23, 0.022, 20, 3, c, (0, -0.12, 0))
                for i in range(5):
                    a, b = i * TAU * 2 / 5, (i + 1) * TAU * 2 / 5
                    trait(g, [c + V(math.cos(a) * 0.22, math.sin(a) * 0.22, 0),
                              c + V(math.cos(b) * 0.22, math.sin(b) * 0.22, 0)], 0.018, 3)
            for y in (-0.75, 0.75):
                boite(metal, (s * L * 1.04, y, 0.12), (0.2, 0.2, 0.13), 0.03)
        trait(g, [V(0, -0.6, 0.34), V(0.05, -0.74, 0.3), V(0.14, -0.95, 0.0), V(0.2, -1.05, -0.1)], 0.045, 5)
        vers_camera(o, 0.25)
        for bm, *_ in o.parties.values():
            for q in bm.verts:
                q.co = Matrix.Rotation(0.35, 3, "X") @ q.co
    elif v == 2:  # pile de trois tomes
        z = 0
        couvertures = (cuir, g, cuir)
        for i in range(3):
            w, h, e = (1.5 - i * 0.18) * lo, (1.05 - i * 0.1), (0.36 - i * 0.03) * ep
            cv = couvertures[i]
            av = {id(b): len(b.verts) for b in (cuir, pages, metal, g)}
            t = 0.08
            for s in (-1, 1):
                boite(cv, (0, 0, s * e / 2), (w, h, t), 0.025)
            Objet.tube(cv, [V(-w / 2, -h / 2 + 0.0, 0), V(-w / 2, h / 2, 0)], e / 2 + t / 2, 10, 1.0)
            boite(pages, (0.03, 0, 0), (w - 0.1, h - 0.1, e - t * 0.7), 0.01)
            for x in (-w * 0.28, w * 0.2):
                boite(metal, (x, -h / 2 - 0.005, 0), (0.09, 0.03, e + t + 0.03))
                boite(metal, (x, 0, e / 2 + t / 2), (0.09, h + 0.02, 0.03))
            rot = Matrix.Rotation((0.08, -0.3, 0.2)[i], 4, "Z")
            for b in (cuir, pages, metal, g):
                for q in list(b.verts)[av[id(b)]:]:
                    q.co = rot @ q.co + V(0, 0, z + e / 2 + t / 2)
            z += e + t + 0.01
        _taille(metal, metal, disque(6, 0.19), 0.12, 0.02)
        for q in list(metal.verts)[-120:]:
            if q.co.xy.length < 0.2 and q.co.z < 0.13 and q.co.z > -0.03:
                q.co.z += z
        for i in range(nb(p, 0, 3)):
            tore(metal, 0.1, 0.022, 12, 3, (0.38 + i * 0.05, -0.25 + i * 0.22, z), (0, 0, 0))
    else:  # grimoire scellé par une chaîne
        w, e, h = 1.3, 0.55 * ep, 1.6 * lo
        volume(w, e, h, coins=True)
        y = -e / 2 - 0.1
        n = 7
        for (a, b) in (((-w / 2, h * 0.92), (w / 2, h * 0.12)), ((-w / 2, h * 0.12), (w / 2, h * 0.92))):
            a, b = V(a[0], y, a[1]), V(b[0], y, b[1])
            for i in range(n):
                q = a.lerp(b, (i + 0.5) / n)
                ang = math.atan2((b - a).z, (b - a).x)
                tore(metal, 0.085, 0.03, 8, 4, q, (math.pi / 2 if i % 2 == 0 else 0.25, -ang if i % 2 == 0 else 0, ang if i % 2 else 0),
                     (1.45, 0.9, 1))
        boite(metal, (0, y - 0.05, h * 0.52), (0.44, 0.14, 0.4), 0.07)
        tore(metal, 0.14, 0.045, 16, 5, (0, y - 0.05, h * 0.52 + 0.22), (math.pi / 2, 0, 0), arc=math.pi)
        bille(g, (0, y - 0.12, h * 0.54), 0.09, 2)
        boite(g, (0, y - 0.11, h * 0.47), (0.055, 0.05, 0.12))
        debout(g, [(0.12, -0.3), (0.2, -0.22), (0.28, -0.3), (0.3, 0.1), (0.14, 0.1)], 0.05, 0.02)
        vers_camera(o, CAM * 0.35)


def _roue(bm, centre, r, n, e, moyeu=None, angle=0.0, trou=0.0, manque=()):
    """Roue dentée dans le plan XZ (face -Y)."""
    cx, cz = centre[0], centre[2]
    y = centre[1]
    ri = r * 0.8
    outer, inner = [], []
    for i in range(n):
        for k, rr in ((0.0, ri), (0.17, r), (0.48, r), (0.66, ri)):
            a = angle + (i + k) / n * TAU
            if i in manque and rr == r:
                rr = ri * (0.92 if k < 0.3 else 1.02)
            outer.append((cx + math.cos(a) * rr, cz + math.sin(a) * rr))
            h = trou or r * 0.6
            inner.append((cx + math.cos(a) * h, cz + math.sin(a) * h))
    m = len(outer)

    def anneau(pts, yy):
        return [bm.verts.new((x, yy, z)) for x, z in pts]
    of, ob = anneau(outer, y - e / 2), anneau(outer, y + e / 2)
    nf, nb_ = anneau(inner, y - e / 2), anneau(inner, y + e / 2)
    for i in range(m):
        j = (i + 1) % m
        bm.faces.new((of[i], of[j], nf[j], nf[i]))
        bm.faces.new((ob[j], ob[i], nb_[i], nb_[j]))
        bm.faces.new((of[j], of[i], ob[i], ob[j]))
        bm.faces.new((nf[i], nf[j], nb_[j], nb_[i]))


@forme("engrenage")
def engrenage(o, p):
    v = var(p)
    a = o.bm("A", p.c[0], "metal", False)
    b = o.bm("B", p.c[1], "metal", False)
    g = lum(o, p, "C", p.c[2], "metal", True)
    lo, ep = p.long, p.epais
    e = 0.28 * ep
    face = (math.pi / 2, 0, 0)

    def roue(bm, c, r, n, rayons, angle=0.0, manque=(), bm_r=None):
        _roue(bm, c, r, n, e, angle=angle, manque=manque)
        bm_r = bm_r or b
        for i in range(rayons):
            t = angle + i / rayons * TAU + 0.3
            trait(bm_r, [V(c[0], c[1], c[2]), V(c[0] + math.cos(t) * r * 0.64, c[1], c[2] + math.sin(t) * r * 0.64)],
                  r * 0.085, 6)
        tore(bm_r, r * 0.22, r * 0.085, 12, 5, (c[0], c[1] - e * 0.3, c[2]), face)
        vs = bille(g, (c[0], c[1] - e * 0.45, c[2]), r * 0.14, 2)
        tore(g, r * 0.68, r * 0.028, 20, 3, (c[0], c[1] - e / 2, c[2]), face)

    if v == 0:  # grande roue à rayons
        r = 1.0
        roue(a, (0, 0, r), r, nb(p, 10, 16), nb(p, 3, 6))
        for i in range(nb(p, 3, 6)):
            t = i / nb(p, 3, 6) * TAU + 0.3 + TAU / nb(p, 3, 6) / 2
            bille(g, (math.cos(t) * r * 0.7, -e / 2, r + math.sin(t) * r * 0.7), 0.055, 1)
        etirer(o, lo ** 0.5, 1, lo ** -0.5)
    elif v == 1:  # deux roues en prise
        roue(a, (-0.28, 0, 0.82), 0.82 * lo ** 0.5, nb(p, 10, 14), 4)
        roue(b, (0.68 * lo ** 0.5, -0.12, 1.68), 0.52, nb(p, 7, 9), 3, 0.2, bm_r=a)
        trait(g, [V(-0.28, -e, 0.82), V(-0.28, e, 0.82)], 0.07, 8)
    elif v == 2:  # pignon étagé sur son axe, à plat incliné
        _roue(a, (0, 0, 0), 0.95, nb(p, 12, 18), e, trou=0.3)
        _roue(b, (0, -e * 0.95, 0), 0.56 * lo, nb(p, 8, 11), e * 0.9, angle=0.15, trou=0.22)
        trait(g, [V(0, e * 1.1, 0), V(0, -e * 2.6 * lo, 0)], 0.19, 10)
        tore(g, 0.33, 0.065, 20, 5, (0, -e * 1.5, 0), face)
        for i in range(nb(p, 4, 8)):
            t = i / nb(p, 4, 8) * TAU
            bille(g, (math.cos(t) * 0.62, -e * 0.55, math.sin(t) * 0.62), 0.065, 1)
        m = Matrix.Rotation(CAM * 0.8, 4, "Z") @ Matrix.Rotation(-0.55, 4, "X")
        for bm, *_ in o.parties.values():
            for q in bm.verts:
                q.co = m @ q.co
        return
    else:  # roue brisée, dents manquantes, éclat au sol
        r = 1.0
        n = nb(p, 9, 14)
        roue(a, (0, 0, r), r, n, 4, manque=(1, 2))
        import bmesh
        perdus = [q for q in a.verts if 0.15 < math.atan2(q.co.z - r, q.co.x) < 1.1]
        bmesh.ops.delete(a, geom=perdus, context="VERTS")
        frag = debout(a, [(-0.3, -0.12), (0.2, -0.2), (0.34, 0.06), (0.16, 0.05), (0.12, 0.22), (-0.08, 0.2),
                          (-0.12, 0.04), (-0.24, 0.1)], e)
        pencher(frag, ry=0.5, pos=(1.05 * lo, -0.35, 0.3))
        trait(b, [V(0.12, -e * 0.6, r + 0.4), V(0.3, -e * 0.6, r + 0.22), V(0.22, -e * 0.6, r + 0.05)], 0.025)
        trait(g, [V(0, -e * 0.9, r), V(0, e * 1.3, r)], 0.09, 8)
    vers_camera(o, CAM * 0.7)


# ------------------------------------------------------------------ essences

@forme("essence_orbe")
def essence_orbe(o, p):
    v = var(p)
    coeur = o.bm("A", clair(p.c[0], 0.35), "lueur" if p.lueur else "brillant", True)
    voile = o.bm("B", p.c[0], "verre", True)
    m = o.bm("C", p.c[1], "metal", True)
    g = lum(o, p, "D", clair(p.c[2], 0.2), "brillant", True)
    lo, ep = p.long, p.epais

    def orbe(c, r):
        gros = r > 0.5
        Objet.boule(coeur, c, r * 0.62, 0.08, 2, p.u(0, 9))
        bille(voile, c, r, 3 if gros else 2)
        c = V(*c)
        bille(g, c + V(-r * 0.3, -r * 0.86, r * 0.42), r * 0.13, 1)

    def volute(bm, f, r, n=14):
        Objet.tube(bm, courbe(f, n), lambda t: r * math.sin(math.pi * (0.06 + 0.9 * t)), 5)

    if v == 0:  # orbe cerclée d'anneaux
        z = 1.1
        orbe((0, 0, z), 0.66 * ep)
        tore(m, 0.95 * lo, 0.055, 40, 5, (0, 0, z), (0.4, 0.45, 0))
        if p.detail > 0.35:
            tore(m, 0.9 * lo, 0.04, 40, 5, (0, 0, z), (1.35, -0.6, 0.4))
        for i in range(nb(p, 3, 7)):
            t = i / nb(p, 3, 7) * TAU + 0.7
            rot = Matrix.Rotation(0.45, 3, "Y") @ Matrix.Rotation(0.4, 3, "X")
            bille(g, V(0, 0, z) + rot @ V(math.cos(t) * 0.95 * lo, math.sin(t) * 0.95 * lo, 0), 0.105, 1)
    elif v == 1:  # orbe d'où montent des volutes
        orbe((0, 0, 0.75), 0.7 * ep)
        n = nb(p, 3, 5)
        for i in range(n):
            a0 = i / n * TAU

            def f(t, a0=a0, k=1 + 0.25 * (i % 2)):
                r = 0.82 * ep * (1 - 0.6 * t) + 0.1 * math.sin(t * 9)
                a = a0 + t * 2.8
                return (math.cos(a) * r, math.sin(a) * r, 0.25 + t * 2.0 * lo * k)
            volute(g if i % 2 else coeur, f, 0.12)
    elif v == 2:  # grappe d'orbes
        orbe((0, 0, 0.95), 0.68 * ep)
        sat = [(-0.95, -0.15, 0.45, 0.33), (0.98, -0.2, 1.35, 0.3), (0.6, -0.35, 0.3, 0.22), (-0.62, 0, 1.78, 0.2),
               (0.25, 0, 2.02, 0.13)]
        for x, y, z, r in sat[:nb(p, 3, 4)]:
            x *= lo
            z = 0.95 + (z - 0.95) * lo
            orbe((x, y, z), r)
            volute(g, lambda t: (x * t * 0.85, y * t + 0.3 * math.sin(math.pi * t), 0.95 + (z - 0.95) * t ** 1.6), 0.055, 8)
    else:  # orbe tenue par trois griffes sur un socle
        z = 1.45 * lo
        Objet.tour(m, [(0, 0), (0.7, 0), (0.72, 0.13), (0.45, 0.2), (0.22, 0.34), (0.2, z - 0.8), (0.36, z - 0.66),
                       (0, z - 0.62)], 12)
        orbe((0, 0, z), 0.66 * ep)
        for i in range(3):
            a = i / 3 * TAU - 1.0
            r = 0.66 * ep
            d = V(math.cos(a), math.sin(a), 0)
            Objet.tube(m, [V(0, 0, z - 0.72), d * r * 0.85 + V(0, 0, z - r * 0.75), d * (r + 0.1) + V(0, 0, z - 0.05),
                           d * (r + 0.05) + V(0, 0, z + r * 0.45), d * r * 0.7 + V(0, 0, z + r * 0.82)],
                       lambda t: 0.11 * (1 - t * 0.85), 7)
        for i in range(nb(p, 0, 6)):
            a = i * 2.3
            bille(g, (math.cos(a) * 0.6, math.sin(a) * 0.6, 0.19), 0.07, 1)
        tore(g, 0.22, 0.05, 16, 5, (0, 0, 0.36))


@forme("coeur_elementaire")
def coeur_elementaire(o, p):
    v = var(p)
    n_ = lum(o, p, "A", p.c[0], "brillant", False)
    cage = o.bm("B", p.c[1], "satin", False)
    g = o.bm("C", clair(p.c[2], 0.15), "lueur" if p.lueur else "brillant", False)
    lo, ep = p.long, p.epais

    def gemme(bm, c, rx, rz, cotes=7):
        c = V(*c)
        Objet.tour(bm, [(0, -rz), (rx * 0.75, -rz * 0.45), (rx, 0.05), (rx * 0.7, rz * 0.55), (0, rz)], cotes, c)

    def eclat(bm, c, d, r, L):
        c, d = V(*c), V(*d).normalized()
        Objet.tube(bm, [c - d * L / 2, c - d * L * 0.2, c, c + d * L / 2], lambda t: 0 if t < 0.1 or t > 0.9 else r, 5)

    if v == 0:  # noyau à éclats en orbite
        z = 1.15 * lo
        gemme(n_, (0, 0, z), 0.55 * ep, 0.95 * lo)
        tore(g, 0.6 * ep, 0.045, 28, 4, (0, 0, z + 0.03), (0.22, -0.25, 0))
        n = nb(p, 5, 9)
        for i in range(n):
            a = i / n * TAU + 0.35
            d = V(math.cos(a), math.sin(a) * 0.75, p.u(-0.5, 0.5))
            q = V(math.cos(a) * 0.98, math.sin(a) * 0.82, z + math.sin(a * 2) * 0.35 + p.u(-0.2, 0.2))
            eclat(cage if i % 2 == 0 else g, q, (d.x * 0.35, d.y * 0.35, 1), 0.13, p.u(0.4, 0.62))
    elif v == 1:  # cœur fendu de veines ardentes
        def forme_coeur(x, z):
            return x, z
        h = 1.5 * lo
        lobes = []
        for s in (-1, 1):
            vs = Objet.boule(n_, (0, 0, 0), (0.52, 0.46 * ep, 0.62), 0.04, 3, s * 3.0)
            pencher(vs, ry=s * 0.45, pos=(s * 0.34, 0, h * 0.8))
            lobes += vs
        vs = Objet.tour(n_, [(0, -0.2), (0.24, 0.12), (0.6, 0.62), (0.68, 0.9), (0.4, 1.1), (0, 1.15)], 14)
        pencher(vs, ry=0.06, ech=(1, 0.66 * ep, h / 1.5))
        for x0, x1, x2 in ((-0.45, -0.1, 0.05), (0.42, 0.18, 0.05), (-0.05, -0.2, -0.05)):
            pts = [V(x0, -0.42 * ep, h * 0.95), V(x1 + 0.05, -0.55 * ep, h * 0.73), V(x1 - 0.1, -0.53 * ep, h * 0.56),
                   V(x2, -0.42 * ep, h * 0.3)]
            Objet.tube(g, pts, lambda t: 0.055 * (1 - t * 0.6), 5)
        for x, r, hh in ((-0.35, 0.16, 0.45), (0.12, 0.2, 0.55), (0.5, 0.11, 0.3)):
            Objet.tube(cage, [V(x * 0.9, 0.05, h * 1.0), V(x, 0.05, h + hh * 0.6), V(x * 1.35, 0, h + hh)],
                       r * ep, 8)
            tore(g, r * ep * 1.02, 0.035, 14, 4, (x * 1.35, 0, h + hh), (0, x * 0.5, 0))
        for i in range(nb(p, 2, 7)):
            t = -2.9 + i * 0.42
            bille(g, (math.cos(t) * 0.95, math.sin(t) * 0.55, h * (0.3 + 0.09 * (i % 3))), 0.045, 1)
    elif v == 2:  # cage de plaques autour d'une lumière
        z = 1.1
        bille(g, (0, 0, z), 0.46 * ep, 2)
        gemme(n_, (0, 0, z), 0.3, 1.15 * lo, 6)
        n = nb(p, 3, 5)
        for i in range(n):
            a0 = i / n * TAU + 0.25

            def f(u, w, a0=a0):
                a = a0 + (u - 0.5) * (TAU / n) * 0.66 * (1 - abs(w - 0.5) * 0.8) + (w - 0.5) * 0.7
                lat = (w - 0.5) * 2.5
                r = 0.82 + 0.06 * math.sin(u * 9 + w * 7)
                return (math.cos(a) * math.cos(lat) * r, math.sin(a) * math.cos(lat) * r, z + math.sin(lat) * r * lo)
            Objet.nappe(cage, f, 5, 8, 0.07)
            trait(n_, [V(*f(0.5, w / 6)) * 1.0 + V(math.cos(a0) * 0.06, math.sin(a0) * 0.06, 0) for w in range(1, 6)], 0.035)
        for s in (-1, 1):
            gemme(n_, (0, 0, z + s * 1.12 * lo), 0.17, 0.2)
    else:  # étoile hérissée de pointes
        z = 1.1
        bille(cage, (0, 0, z), 0.48 * ep, 2)
        dirs = [(0, 0, 1), (0, 0, -1), (1, 0.15, 0.05), (-1, -0.1, 0.05), (0.55, -0.4, 0.75), (-0.6, -0.3, 0.72),
                (0.62, -0.3, -0.7), (-0.55, -0.4, -0.72), (0.1, 0.9, 0.3), (-0.2, 0.75, -0.55)]
        for i, d in enumerate(dirs[:nb(p, 6, 10)]):
            d = V(*d).normalized()
            L = (1.25 if i < 4 else 0.92) * (lo if i < 2 else 1)
            Objet.tube(n_, [V(0, 0, z) + d * 0.3, V(0, 0, z) + d * 0.6, V(0, 0, z) + d * L],
                       lambda t: (0.2 * ep if t < 0.3 else (0.17 * ep if t < 0.8 else 0)), 5)
            tore_c = V(0, 0, z) + d * 0.55 * ep
            ax = V(0, 0, 1).rotation_difference(d).to_euler()
            tore(cage, 0.2 * ep, 0.045, 10, 4, tore_c, (ax.x, ax.y, ax.z))
        for q, r in (((0, -0.5 * ep, z), 0.23), ):
            Objet.boule(g, q, (r, r * 0.55, r), 0, 2)
        tore(g, 0.29, 0.04, 20, 4, (0, -0.47 * ep, z), (math.pi / 2, 0, 0))


@forme("ectoplasme")
def ectoplasme(o, p):
    v = var(p)
    corps = o.bm("A", p.c[0], "gelee", True)
    coeur = lum(o, p, "B", clair(p.c[0], 0.35), "brillant", True)
    n_ = o.bm("C", p.c[1], "satin", True)
    g = lum(o, p, "D", clair(p.c[2], 0.3), "brillant", True)
    lo, ep = p.long, p.epais

    def ruban(bm, pts, r, cotes=9):
        Objet.tube(bm, pts, lambda t: r * (1 - t) ** 0.8, cotes)

    def yeux(c, e, r):
        for s in (-1, 1):
            q = V(*c) + V(s * e, 0, 0)
            Objet.boule(n_, q, (r, r * 0.6, r * 1.45), 0, 2)
            bille(g, q + V(0, -r * 0.6, r * 0.35), r * 0.3, 1)

    def bulles(n, x, z0, z1, r0=0.06, r1=0.14):
        for i in range(n):
            bille(g if i % 3 == 0 else coeur, (p.u(-x, x), p.u(-0.55, 0.1), p.u(z0, z1)), p.u(r0, r1), 2 if i < 3 else 1)

    if v == 0:  # feu follet à longue queue
        Objet.boule(corps, (-0.15, 0, 1.4), (0.66 * ep, 0.55 * ep, 0.62), 0.07, 3, p.u(0, 9))
        ruban(corps, bezier((-0.1, 0, 1.2), (0.0, 0, 0.3 - 0.2 * lo), (1.15 * lo, -0.1, 0.35), 11), 0.56 * ep, 10)
        ruban(corps, bezier((0.2, 0, 1.65), (0.75, 0, 1.55), (1.0 * lo, 0, 2.0), 10), 0.22 * ep)
        ruban(corps, bezier((-0.35, 0, 1.75), (-0.2, 0, 2.2), (0.3, 0, 2.35), 10), 0.2 * ep)
        Objet.boule(coeur, (-0.1, 0.05, 1.25), 0.27 * ep, 0.2, 2, p.u(0, 9))
        yeux((-0.25, -0.56 * ep, 1.48), 0.2, 0.09)
        Objet.boule(n_, (-0.24, -0.55 * ep, 1.2), (0.09, 0.05, 0.11), 0, 2)
        bulles(nb(p, 2, 8), 1.0, 0.5, 2.0)
    elif v == 1:  # flaque bouillonnante
        def f(u, w):
            a = u * TAU
            r = w * (1 + 0.22 * math.sin(a * 3 + 1) + 0.1 * math.sin(a * 7))
            return (math.cos(a) * r * 1.1 * lo, math.sin(a) * r * 0.82, 0.2 * ep * (1 - w ** 4))
        Objet.nappe(corps, f, 20, 3, 0.04)
        for x, y, z, r in ((0, 0.05, 0.38, 0.5), (-0.55, -0.15, 0.24, 0.27), (0.6, 0.05, 0.27, 0.32)):
            Objet.boule(corps, (x * lo, y, z), (r, r, r * 0.95 * ep), 0.06, 3 if r > 0.4 else 2, p.u(0, 9))
        ruban(corps, [V(0.02, 0, 0.55), V(-0.06, 0, 0.95 * ep + 0.1), V(0.1, 0, 1.25 * ep + 0.15),
                      V(0.3, 0, 1.3 * ep + 0.12)], 0.25, 10)
        bille(coeur, (0, 0.05, 0.4), 0.24, 2)
        for i in range(nb(p, 3, 8)):
            t = i * 2.3
            r = 0.14 - 0.008 * i
            bille(coeur if i % 2 else g, (math.cos(t) * (0.3 + 0.08 * i) * lo, math.sin(t) * 0.45 - 0.15,
                                          0.8 + 0.14 * i if i < 5 else 0.25), r, 2)
        yeux((-0.02, -0.46, 0.52), 0.17, 0.075)
    elif v == 2:  # masse flottante aux coulures
        c = V(0, 0, 1.45)
        vs = Objet.boule(corps, c, (0.82 * lo ** 0.5, 0.66 * ep, 0.62), 0.2, 3, p.u(0, 9))
        for i in range(nb(p, 3, 6)):
            x = -0.55 + i * 1.15 / max(1, nb(p, 3, 6) - 1)
            L = (0.95, 0.6, 1.2, 0.75, 1.05, 0.5)[i] * lo
            y = -0.12 + 0.1 * (i % 2)
            Objet.tube(corps, [V(x, y, 1.15), V(x * 1.03, y, 1.1 - L * 0.55), V(x * 1.06, y, 1.05 - L)],
                       lambda t: 0.19 * ep * (1 - 0.72 * math.sin(math.pi * min(1, t * 1.1)) ** 0.5 if t < 0.85 else 0.6), 9)
            bille(corps, (x * 1.06, y, 1.05 - L), 0.11 * ep, 2)
        Objet.boule(coeur, c, 0.34, 0.25, 2, p.u(0, 9))
        yeux((-0.02, -0.63 * ep, 1.55), 0.24, 0.1)
        trait(n_, bezier((-0.22, -0.63 * ep, 1.25), (0, -0.68 * ep, 1.14), (0.22, -0.63 * ep, 1.27), 8), 0.035, 5)
        bulles(nb(p, 2, 6), 0.9, 2.05, 2.4)
    else:  # tourbillon de tentacules spectraux
        n = nb(p, 3, 5)
        for i in range(n):
            a0 = i / n * TAU

            def f(t, a0=a0):
                a = a0 + t * 4.2
                r = 0.18 + 0.85 * t ** 0.8 * ep ** 0.5
                return (math.cos(a) * r, math.sin(a) * r, 0.2 + 1.65 * lo * t ** 1.15)
            Objet.tube(corps, courbe(f, 13), lambda t: 0.3 * ep * math.sin(math.pi * (0.2 + 0.78 * t)), 7)
            trait(coeur, courbe(lambda t: f(t * 0.8), 9), 0.045, 4)
            bille(g, f(1.0), 0.09, 1)
        bille(coeur, (0, 0, 0.45), 0.34, 2)
        Objet.tour(n_, [(0, 0), (0.22, 0.02), (0.12, 0.14), (0, 0.18)], 10)


@forme("larme")
def larme(o, p):
    v = var(p)
    a = lum(o, p, "A", p.c[0], "brillant", True)
    voile = o.bm("B", clair(p.c[0], 0.45), "gelee", True)
    m = o.bm("C", p.c[1], "metal", True)
    g = o.bm("D", clair(p.c[2], 0.6), "lueur" if p.lueur else "brillant", True)
    lo, ep = p.long, p.epais

    def reflet(c, r):
        c = V(*c)
        vs = Objet.boule(g, (0, 0, 0), (r * 0.13, r * 0.07, r * 0.3), 0, 2)
        pencher(vs, ry=0.4, rz=CAM * 0.5, pos=c + V(-r * 0.28, -r * 0.93, r * 1.22))
        bille(g, c + V(-r * 0.42, -r * 0.82, r * 0.8), r * 0.08, 1)

    def larme_(bm, c, r, h, penche=0.0):
        vs = goutte(bm, (0, 0, 0), r, h)
        for q in vs:
            t = q.co.z / (h * r)
            q.co.x += penche * r * t ** 2.2
        pencher(vs, pos=c)

    if v == 0:  # grande larme unique, ondes à ses pieds
        r, h = 0.62 * ep, 2.0 + 1.0 * lo
        larme_(a, (0, 0, 0.14), r, h, 0.45)
        reflet((0, 0, 0.14), r)
        for i in range(nb(p, 1, 3)):
            tore(voile, r * (0.9 + i * 0.33), 0.06 - i * 0.012, 32, 5, (0, 0, 0.06))
        for i in range(nb(p, 0, 4)):
            etincelle(g, (((-0.85, 0, 1.5), (0.85, -0.2, 0.9), (0.6, 0, 1.9), (-0.7, -0.4, 0.55))[i]), 0.15)
    elif v == 1:  # trois gouttes en chute
        r = 0.44 * ep
        for (x, y, z, k, pe) in ((-0.42, 0, 0.1, 1.15, -0.4), (0.55, -0.1, 0.72, 0.85, 0.35), (-0.15, 0, 1.62, 0.6, -0.3)):
            larme_(a, (x * lo, y, z), r * k, 2.2 + 0.5 * lo, pe)
            reflet((x * lo, y, z), r * k)
        for i in range(nb(p, 2, 7)):
            bille(voile, (((0.3, -0.2, 0.15), (0.72, 0, 0.4), (-0.85, 0, 1.3), (0.45, 0, 1.85), (0.1, -0.3, 0.3),
                           (-0.65, 0, 1.75), (0.95, 0, 1.45))[i]), p.u(0.08, 0.13), 2)
    elif v == 2:  # larme sertie en pendentif
        r, h = 0.58 * ep, 2.0 + 0.9 * lo
        larme_(a, (0, 0, 0.1), r, h)
        top = 0.1 + h * r
        Objet.tour(m, [(r * 0.33, top - r * 0.42), (r * 0.3, top - r * 0.25), (0.12, top + 0.04), (0.08, top + 0.1),
                       (0, top + 0.12)], 12)
        tore(m, 0.14, 0.045, 16, 5, (0, 0, top + 0.24), (math.pi / 2, 0, 0.3))
        for s in (-1, 1):
            trait(m, [V(s * r * 0.3, -0.05, top - r * 0.35), V(s * r * 0.93, -r * 0.18, r * 1.25), V(s * r * 0.55, -r * 0.7, r * 0.36),
                      V(0, -r * 0.55, 0.08)], 0.045, 6)
            trait(m, bezier((0, 0, top + 0.34), (s * 0.55, 0.05, top + 0.45), (s * 0.75, 0.1, top + 0.95), 9), 0.028, 4)
        bille(m, (0, 0, 0.0), 0.12, 2)
        reflet((0, 0, 0.1), r)
        for i in range(nb(p, 0, 5)):
            t = math.pi * (0.15 + i * 0.175)
            bille(g, (math.cos(t) * 0.26, -0.1, top + math.sin(t) * 0.12 - 0.02), 0.045, 1)
    else:  # goutte qui éclabousse en couronne
        r = 0.4 * ep
        Objet.tour(a, [(0, 0), (0.95, 0.02), (0.9, 0.12), (0, 0.16)], 28)
        n = nb(p, 7, 9)
        for i in range(n):
            t = i / n * TAU
            d = V(math.cos(t), math.sin(t), 0)
            hh = (0.55 if i % 2 == 0 else 0.34) * lo
            Objet.tube(a, [d * 0.56 + V(0, 0, 0.08), d * 0.76 + V(0, 0, hh * 0.65), d * 0.92 + V(0, 0, hh)],
                       lambda u: 0.14 - 0.11 * u, 7)
            bille(a, d * 0.95 + V(0, 0, hh + 0.05), 0.075, 1)
        tore(voile, 1.12, 0.05, 28, 4, (0, 0, 0.05))
        z = 0.65 + 0.35 * lo
        larme_(a, (0, 0, z), r, 2.6)
        reflet((0, 0, z), r)
        bille(voile, (0, 0, 0.35), 0.14, 2)


# ------------------------------------------------------------------ équipement brisé

@forme("couronne_brisee")
def couronne_brisee(o, p):
    v = var(p)
    a = o.bm("A", p.c[0], "metal", False)
    b = o.bm("B", p.c[1], "satin", True)
    g = lum(o, p, "C", p.c[2], "brillant", False)
    lo, ep = p.long, p.epais
    R = 0.85

    def bandeau(bm, a0, a1, z0, z1, pointes=None, r=R, n=24, e=0.09):
        """Secteur de couronne ; pointes(t) = hauteur ajoutée au bord haut."""
        an = []
        for i in range(n + 1):
            t = a0 + (a1 - a0) * i / n
            h = z1 + (pointes(t) if pointes else 0)
            casse = 0.0
            if i in (0, n):
                h = z0 + (h - z0) * 0.55
            c, s = math.cos(t), math.sin(t)
            an.append([bm.verts.new((c * rr, s * rr, z)) for rr, z in
                       ((r - e, z0), (r + e * 0.3, z0 + casse), (r * 1.06 + e * 0.3 * 0, h), (r * 1.06 - e, h))])
        for x, y in zip(an, an[1:]):
            for k in range(4):
                bm.faces.new((x[k], y[k], y[(k + 1) % 4], x[(k + 1) % 4]))
        bm.faces.new(list(reversed(an[0])))
        bm.faces.new(an[-1])

    def pic(n, h, fin=2.0):
        def f(t):
            u = (t / TAU * n) % 1
            return h * max(0, 1 - abs(u - 0.5) * fin)
        return f

    def joyaux(a0, a1, n, z, r=0.13, rr=R):
        for i in range(n):
            t = a0 + (a1 - a0) * (i + 0.5) / n
            q = V(math.cos(t) * (rr + 0.08), math.sin(t) * (rr + 0.08), z)
            vs = Objet.boule(g, (0, 0, 0), (r * 0.6, r, r * 1.2), 0, 1)
            pencher(vs, rz=t, pos=q)

    trou = (-1.55 + CAM, -0.85 + CAM)  # brèche tournée vers la caméra
    if v == 0:  # couronne à pointes, brèche béante
        h = 0.62 * lo
        n = nb(p, 6, 10)
        a0, a1 = trou[1], trou[0] + TAU
        pas = TAU / n
        bandeau(a, a0, a1, 0, 0.4 * ep, pic(n, h, 1.9), n=40)
        for i in range(n):
            t = (i + 0.5) * pas
            if (t - a0) % TAU < a1 - a0:
                bille(a, (math.cos(t) * R * 1.07, math.sin(t) * R * 1.07, 0.4 * ep + h + 0.08), 0.1, 1)
        tore(a, R + 0.03, 0.065, 30, 5, (0, 0, 0.07), arc=a1 - a0, debut=a0)
        joyaux(a0, a1, nb(p, 4, 7), 0.22 * ep + 0.03)
        fr = debout(a, [(-0.3, -0.18), (0.3, -0.18), (0.22, 0.12), (0, 0.45 * lo), (-0.14, 0.04)], 0.14)
        pencher(fr, rx=-0.5, rz=CAM, pos=(0.62, -1.05, 0.2))
    elif v == 1:  # couronne fermée dont une arche a cédé
        Objet.tour(b, [(0, 0.3), (R * 0.88, 0.32), (R * 0.62, 0.55), (R * 0.3, 0.68), (0, 0.72)], 20)
        bandeau(a, 0, TAU - 0.001, 0, 0.36, pic(8, 0.24, 1.6), n=40)
        tore(a, R + 0.03, 0.075, 36, 6, (0, 0, 0.06))
        top = V(0, 0, 1.55 * lo)
        for i in range(4):
            t = i * math.pi / 2 + CAM + 0.75 - math.pi / 2
            d = V(math.cos(t), math.sin(t), 0)
            pts = [d * R * 1.02 + V(0, 0, 0.36), d * R * 1.08 + V(0, 0, 1.05 * lo), d * R * 0.55 + V(0, 0, 1.62 * lo), top]
            if i == 1:
                pts = pts[:2] + [d * R * 0.95 + V(0, 0, 1.22 * lo), d * R * 1.2 + V(0, 0, 1.2 * lo)]
            Objet.tube(a, pts, 0.085 * ep, 6)
            for k in (1,):
                bille(g, pts[k] + d * 0.08, 0.085, 1)
        bille(a, top + V(0, 0, 0.1), 0.17, 2)
        for s, z in ((0.34, 0), (0, 0.2)):
            trait(a, [top + V(0, 0, 0.2 + z), top + V(0, 0, 0.55 - z)], 0.05) if s == 0 else \
                trait(a, [top + V(-s * 0.55, -s * 0.33, 0.38), top + V(s * 0.55, s * 0.33, 0.38)], 0.05)
        joyaux(0, TAU, nb(p, 6, 10), 0.2)
    elif v == 2:  # diadème fendu en deux
        def diademe(bm_, t0, t1):
            def haut(t):
                d = abs(math.atan2(math.sin(t + math.pi / 2 - CAM), math.cos(t + math.pi / 2 - CAM)))
                return 0.85 * lo * max(0, 1 - d / 1.4) ** 1.4 + 0.18 * max(0, math.cos(t * 12)) * (d < 1.6)
            bandeau(bm_, t0, t1, 0, 0.2 * ep, haut, n=28)
            tore(b, R + 0.02, 0.06, 22, 5, (0, 0, 0.04), arc=t1 - t0, debut=t0)
        c = -math.pi / 2 + CAM
        diademe(a, c + 0.3, c + 2.7)
        av = len(a.verts), len(b.verts), len(g.verts)
        diademe(a, c - 2.7, c - 0.0)
        for t in (c - 0.55, c + 0.62):
            q = V(math.cos(t), math.sin(t), 0)
            Objet.boule(g, q * (R + 0.1) + V(0, 0, 0.42), (0.14, 0.14, 0.19), 0, 2)
            tore(a, 0.18, 0.04, 14, 4, q * (R + 0.09) + V(0, 0, 0.42), (math.pi / 2, 0, t + math.pi / 2), (1, 1, 1.0))
        for k, bm_ in enumerate((a, b, g)):
            for q in list(bm_.verts)[av[k]:]:
                if math.atan2(math.sin(math.atan2(q.co.y, q.co.x) - c), math.cos(math.atan2(q.co.y, q.co.x) - c)) < 0.05:
                    q.co += V(-0.2, -0.16, -0.02)
        joyaux(c + 0.9, c + 2.4, nb(p, 2, 4), 0.18, 0.09)
    else:  # couronne penchée aux fleurons, profondément fêlée
        def fleurons(t):
            u = (t / TAU * 6) % 1
            d = abs(u - 0.5)
            return 0.52 * lo if d < 0.07 else (0.3 * lo if d < 0.22 else (0.05 if d < 0.34 else 0))
        a0, a1 = trou[1] - 0.3, trou[0] + TAU - 0.3 + 0.55
        bandeau(a, a0, a1, 0, 0.55 * ep, fleurons, n=48)
        for z in (0.06, 0.5 * ep):
            tore(a, R * (1 + z * 0.04) + 0.04, 0.055, 26, 4, (0, 0, z), arc=a1 - a0, debut=a0)
        for i in range(6):
            t = (i + 0.5) / 6 * TAU
            if (t - a0) % TAU < a1 - a0:
                bille(g, (math.cos(t) * R * 1.07, math.sin(t) * R * 1.07, 0.55 * ep + 0.62 * lo), 0.1, 2)
        joyaux(a0, a1, nb(p, 4, 8), 0.28 * ep, 0.14)
        t = a0 + 0.95
        c, s = math.cos(t) * (R + 0.11), math.sin(t) * (R + 0.11)
        trait(b, [V(c, s, 0.03), V(c - 0.06, s - 0.05, 0.25), V(c + 0.05, s + 0.03, 0.38), V(c - 0.02, s, 0.6)], 0.028)
        Objet.tour(b, [(R * 0.86, 0.05), (R * 0.83, 0.1)], 24)
    if v != 1:
        for bm, *_ in o.parties.values():
            for q in bm.verts:
                q.co = Matrix.Rotation(0.14, 3, "Y") @ (Matrix.Rotation(0.12, 3, "X") @ q.co)


@forme("casque_brise")
def casque_brise(o, p):
    v = var(p)
    a = o.bm("A", p.c[0], "metal", True)
    b = o.bm("B", p.c[1], "metal", False)
    c = lum(o, p, "C", p.c[2], "metal", True)
    n_ = o.bm("D", (34, 28, 30), "mat", True)
    lo, ep = p.long, p.epais

    def dome(prof, cotes=24, entaille=None):
        vs = Objet.tour(a, prof, cotes)
        return vs

    def percer(cond):
        import bmesh
        perdus = [q for q in a.verts if cond(q.co)]
        bmesh.ops.delete(a, geom=perdus, context="VERTS")

    def felure(pts):
        trait(n_, [V(*q) for q in pts], 0.035, 4)

    def surf(R, H, t, k, z0):
        """Point d'un dôme elliptique : azimut t, latitude k."""
        return V(math.cos(t) * math.cos(k) * R, math.sin(t) * math.cos(k) * R, z0 + math.sin(k) * H)

    R = 0.8
    dev = -math.pi / 2 + CAM * 0.6

    def calotte(z0, H, r=R, jupe=0.0):
        prof = [(0, z0 + H * 0.3), (r * 0.9, z0), (r * (1 + jupe), z0)] + \
               [(r * math.cos(i / 8 * math.pi / 2), z0 + 0.04 + H * math.sin(i / 8 * math.pi / 2)) for i in range(8)] + \
               [(0, z0 + H + 0.04)]
        Objet.tour(a, prof, 20)

    def breche(z0, H, t0, k0, taille=1.0):
        """Éclat manquant figuré par un polygone sombre plaqué sur le dôme, bordé d'arêtes."""
        forme_ = [(-0.35, 0.02), (-0.12, 0.12), (-0.05, 0.34), (0.1, 0.14), (0.34, 0.2), (0.18, -0.05),
                  (0.26, -0.3), (0.02, -0.14), (-0.2, -0.26), (-0.14, -0.05)]
        c0 = surf(R * 1.025, H * 1.025, t0, k0, z0 + 0.04)
        pts = [surf(R * 1.025, H * 1.025, t0 + x * taille, k0 + y * taille, z0 + 0.04) for x, y in forme_]
        vc = n_.verts.new(surf(R * 1.04, H * 1.04, t0, k0, z0 + 0.04))
        vs = [n_.verts.new(q) for q in pts]
        for i in range(len(vs)):
            n_.faces.new((vc, vs[i], vs[(i + 1) % len(vs)]))
        trait(b, pts + pts[:1], 0.03, 4)

    if v == 0:  # casque rond à nasal
        H = 0.95 * lo
        calotte(0.45, H)
        tore(b, R + 0.02, 0.09 * ep, 32, 6, (0, 0, 0.47))
        for t in (dev, dev + math.pi / 2, dev - math.pi / 2, dev + math.pi):
            trait(b, [surf(R * 1.02, H * 1.02, t, i / 6 * math.pi / 2, 0.49) for i in range(7)], 0.06 * ep, 4)
        bille(c, (0, 0, 0.45 + H + 0.12), 0.13, 2)
        nasal = debout(b, [(-0.08, 0.0), (0.08, 0.0), (0.14, 0.62), (-0.14, 0.62)], 0.09)
        pencher(nasal, rz=dev + math.pi / 2, pos=(math.cos(dev) * (R + 0.06), math.sin(dev) * (R + 0.06), 0.0))
        for i in range(nb(p, 8, 16)):
            t = i / nb(p, 8, 16) * TAU + dev
            bille(c, (math.cos(t) * (R + 0.11), math.sin(t) * (R + 0.11), 0.47), 0.05, 1)
        breche(0.45, H, dev + 0.72, 0.55, 1.1)
    elif v == 1:  # heaume fermé
        H = 1.45 * lo
        Objet.tour(a, [(0, 0.2), (R * 0.82, 0.05), (R * 0.86, 0), (R * 0.9, H * 0.55), (R * 0.88, H), (R * 0.6, H + 0.24),
                       (0, H + 0.34)], 24)
        zf = H * 0.66
        for s in (-1, 1):
            tore(n_, R * 0.9, 0.055 * ep, 10, 4, (0, 0, zf), arc=0.62, debut=dev + (0.1 if s > 0 else -0.72))
        for z in (zf - 0.11, zf + 0.11):
            tore(b, R * 0.905, 0.04, 20, 4, (0, 0, z), arc=1.6, debut=dev - 0.8)
        d = V(math.cos(dev), math.sin(dev), 0)
        trait(b, [d * R * 0.88 + V(0, 0, 0.05), d * R * 0.93 + V(0, 0, zf), d * R * 0.9 + V(0, 0, H), d * R * 0.6 + V(0, 0, H + 0.27),
                  V(0, 0, H + 0.36)], 0.075 * ep, 4)
        for i in range(nb(p, 4, 10)):
            t = dev + (0.24 + (i % 5) * 0.13) * (1 if i < 5 else -1)
            bille(n_, (math.cos(t) * R * 0.87, math.sin(t) * R * 0.87, H * (0.38 - 0.1 * ((i % 5) % 2))), 0.042, 1)
        tore(c, R * 0.875, 0.06, 32, 5, (0, 0, 0.05))
        tore(c, R * 0.895, 0.05, 32, 5, (0, 0, H * 0.94))
        felure([(math.cos(dev + 0.75) * R * 0.93, math.sin(dev + 0.75) * R * 0.93, z) if i % 2 == 0 else
                (math.cos(dev + 0.62) * R * 0.93, math.sin(dev + 0.62) * R * 0.93, z)
                for i, z in enumerate((H * 1.02, H * 0.86, H * 0.74, H * 0.56, H * 0.44))])
    elif v == 2:  # casque à cornes, l'une brisée
        H = 0.9 * lo
        calotte(0.35, H)
        tore(b, R + 0.02, 0.11 * ep, 24, 5, (0, 0, 0.38))
        trait(b, [surf(R * 1.02, H * 1.02, dev, i / 6 * math.pi / 2, 0.39) for i in range(7)] +
              [surf(R * 1.02, H * 1.02, dev + math.pi, i / 6 * math.pi / 2, 0.39) for i in range(5, -1, -1)], 0.07, 4)
        droite = V(math.cos(dev + math.pi / 2), math.sin(dev + math.pi / 2), 0)
        for s in (-1, 1):
            d = droite * s
            pied = d * R * 0.85 + V(0, 0, 0.75)
            pts = bezier(tuple(pied), tuple(d * R * 1.75 + V(0, 0, 0.82)), tuple(d * R * 1.55 + V(0, 0, 1.75 * lo)), 10)
            if s < 0:
                Objet.tube(c, pts, lambda t: 0.23 * ep * (1 - t) ** 0.75, 8)
            else:
                Objet.tube(c, pts[:6], lambda t: 0.23 * ep * (1 - t * 0.45), 8)
                for k in range(4):
                    ax = (pts[5] - pts[4]).normalized()
                    u = ax.orthogonal().normalized()
                    w = ax.cross(u)
                    base = pts[5] + (u * math.cos(k * 1.57) + w * math.sin(k * 1.57)) * 0.07
                    Objet.tube(c, [base, base + ax * (0.22 if k % 2 else 0.11)], lambda t: 0.055 * (1 - t), 4)
            tore(b, 0.24 * ep, 0.065, 12, 4, pied + d * 0.1, (0, math.pi / 2 - 0.15, math.atan2(d.y, d.x)))
        # lunettes de protection
        for s in (-1, 1):
            q = surf(R * 1.07, H, dev + s * 0.3, 0.02, 0.36)
            tore(b, 0.19, 0.055, 12, 4, q, (math.pi / 2, 0, dev + math.pi / 2 + s * 0.3))
        breche(0.35, H, dev + 0.55, 0.7, 0.85)
        for i in range(nb(p, 8, 14)):
            t = i / nb(p, 8, 14) * TAU + dev + 0.15
            bille(c, (math.cos(t) * (R + 0.13), math.sin(t) * (R + 0.13), 0.38), 0.05, 1)
    else:  # chapeau de fer à large bord ébréché
        H = 0.9 * lo
        z0 = 0.3
        Objet.tour(a, [(0, z0 + 0.3), (R * 0.75, z0), (R * 1.36, z0 - 0.22), (R * 1.4, z0 - 0.15), (R * 0.82, z0 + 0.12),
                       (R * 0.74, z0 + H * 0.6), (R * 0.45, z0 + H * 0.95), (0, z0 + H)], 32)
        import bmesh
        perdus = [q for q in a.verts
                  if q.co.xy.length > R * 1.2 and abs(math.atan2(q.co.y, q.co.x) - (dev + 0.55)) < 0.3]
        for q in perdus:
            k = 1 - abs(math.atan2(q.co.y, q.co.x) - (dev + 0.55)) / 0.3
            q.co.x *= 1 - 0.32 * k
            q.co.y *= 1 - 0.32 * k
            q.co.z += 0.12 * k
        tore(b, R * 0.82, 0.09 * ep, 32, 6, (0, 0, z0 + 0.14))
        trait(c, [V(math.cos(t) * R * (math.cos(k) * 0.8 if k > 0 else 0.8), 0, 0) for t, k in ((0, 0), (0, 0))], 0.001) if False else None
        crete = [V(math.cos(dev) * R * 0.82 * math.cos(k), math.sin(dev) * R * 0.82 * math.cos(k),
                   z0 + 0.12 + (H - 0.08) * math.sin(k)) for k in (0.1, 0.45, 0.8, 1.15, math.pi / 2)]
        crete += [V(-q.x, -q.y, q.z) for q in reversed(crete[:-1])]
        trait(c, crete, 0.085 * ep, 6)
        for i in range(nb(p, 8, 16)):
            t = i / nb(p, 8, 16) * TAU
            bille(c, (math.cos(t) * (R * 0.82 + 0.09), math.sin(t) * (R * 0.82 + 0.09), z0 + 0.14), 0.045, 1)
        felure([(math.cos(dev - 0.6) * r, math.sin(dev - 0.6) * r, z) for r, z in
                ((R * 0.78, z0 + H * 0.55), (R * 0.84, z0 + 0.3), (R * 0.95, z0 + 0.1), (R * 1.36, z0 - 0.11))])


@forme("bouclier_brise")
def bouclier_brise(o, p):
    v = var(p)
    a = o.bm("A", p.c[0], "satin", False)
    b = o.bm("B", p.c[1], "metal", False)
    c = lum(o, p, "C", p.c[2], "metal", False)
    n_ = o.bm("D", sombre(p.c[0], 0.6), "mat", False)
    lo, ep = p.long, p.epais
    e = 0.14 * ep

    def bord(pts, ferme=False, r=0.075):
        q = [V(x, -e / 2, z) for x, z in pts]
        if ferme:
            q += q[:1]
        trait(b, q, r * ep, 6)

    def felure(pts, r=0.03):
        trait(n_, [V(x, -e / 2 - 0.02, z) for x, z in pts], r, 4)

    def rivets(pts):
        for x, z in pts:
            bille(b, (x, -e / 2 - 0.05, z), 0.065, 1)

    if v == 0:  # rondache de bois, quartier arraché
        R = 1.0
        contour = []
        n = 36
        for i in range(n):
            t = i / n * TAU
            if 0.3 < t < 1.6:
                continue
            contour.append((math.cos(t) * R, R + math.sin(t) * R))
        casse = [(math.cos(0.3) * R, R + math.sin(0.3) * R), (0.55, R + 0.3), (0.62, R + 0.55), (0.3, R + 0.42),
                 (0.3, R + 0.75), (math.cos(1.6) * R, R + math.sin(1.6) * R)]
        arc = [(math.cos(t) * R, R + math.sin(t) * R) for t in (1.6 + i * (TAU + 0.3 - 1.6) / 26 for i in range(27))]
        debout(a, arc + casse[1:-1], e)
        bord(arc)
        Objet.boule(c, (0, -e / 2, R), (0.34, 0.22, 0.34), 0, 2)
        tore(b, 0.37, 0.055, 24, 5, (0, -e / 2 - 0.02, R), (math.pi / 2, 0, 0))
        for x in (-0.66, -0.33, 0.0, 0.33, 0.66)[:nb(p, 3, 5)]:
            h = math.sqrt(R * R - x * x) * 0.92
            felure([(x, R - h), (x, R + (h if x < 0.1 else 0.1))], 0.022)
        rivets([(math.cos(t) * R * 0.83, R + math.sin(t) * R * 0.83) for t in (2.0, 2.75, 3.5, 4.25, 5.0, 5.75)])
        for x, z, rot in ((0.82, 0.14, 0.6), (1.1, 0.3, -0.3)):
            fr = debout(a, [(-0.1, -0.3), (0.12, -0.2), (0.06, 0.34), (-0.08, 0.14)], e * 0.8)
            pencher(fr, ry=rot, pos=(x, -0.25, z + 0.1))
    elif v == 1:  # écu fendu en deux
        h = 2.0 * lo
        gauche = [(0.04, 0), (-0.5, 0.35), (-0.82, h * 0.55), (-0.85, h), (-0.4, h * 0.96), (0.1, h * 1.02),
                  (-0.08, h * 0.76), (0.12, h * 0.6), (-0.1, h * 0.4), (0.1, h * 0.22)]
        droite = [(0.04, 0), (0.1, h * 0.22), (-0.1, h * 0.4), (0.12, h * 0.6), (-0.08, h * 0.76), (0.1, h * 1.02),
                  (0.45, h * 0.96), (0.85, h), (0.82, h * 0.55), (0.5, 0.35)]
        av = []
        for i, (poly, dx, rot) in enumerate(((gauche, -0.07, -0.03), (droite, 0.2, 0.13))):
            avant = [len(x.verts) for x in (a, b, c)]
            debout(a, poly, e)
            tour = poly[:6] if i == 0 else poly[5:] + poly[:1]
            bord(tour)
            s = -1 if i == 0 else 1
            trait(c, [V(s * 0.12, -e / 2 - 0.03, h * 0.45), V(s * 0.75, -e / 2 - 0.03, h * 0.72)], 0.09, 4)
            trait(c, [V(s * 0.3, -e / 2 - 0.02, h * 0.22), V(s * 0.66, -e / 2 - 0.02, h * 0.38)], 0.06, 4)
            rivets([(s * 0.62, h * 0.86), (s * 0.3, h * 0.86), (s * 0.45, h * 0.36)][:nb(p, 2, 3)])
            for k, bm_ in enumerate((a, b, c)):
                pencher(list(bm_.verts)[avant[k]:], ry=rot, pos=(dx, 0, 0))
    elif v == 2:  # pavois en amande, flèches plantées
        h = 2.3 * lo
        contour = [(0, 0), (0.34, h * 0.22), (0.66, h * 0.62), (0.68, h * 0.8), (0.48, h * 0.94), (0.14, h),
                   (0.04, h * 0.9), (-0.12, h * 0.97), (-0.48, h * 0.94), (-0.68, h * 0.8), (-0.66, h * 0.62),
                   (-0.34, h * 0.22)]
        debout(a, contour, e, 0.0, lambda x, z: 0.22 * max(0, 1 - (x / 0.7) ** 2) * 0)
        bord(contour, True)
        trait(c, [V(0, -e / 2 - 0.03, h * 0.06), V(0, -e / 2 - 0.03, h * 0.86)], 0.07, 4)
        trait(c, [V(-0.6, -e / 2 - 0.03, h * 0.68), V(0.6, -e / 2 - 0.03, h * 0.68)], 0.07, 4)
        Objet.boule(c, (0, -e / 2 - 0.04, h * 0.68), (0.23, 0.16, 0.23), 0, 2)
        for x, z, dx, dz in ((-0.3, h * 0.44, -0.4, 0.3), (0.34, h * 0.55, 0.45, 0.1), (0.2, h * 0.82, 0.25, 0.45))[:nb(p, 1, 3)]:
            q = V(x, -e / 2, z)
            bout = q + V(dx, -0.7, dz)
            trait(n_, [q, bout], 0.035, 5)
            for s in (-1, 1):
                trait(b, [bout + V(0, 0.18, -0.04), bout + V(s * 0.11, -0.02, 0.03)], 0.03, 4)
        felure([(-0.55, h * 0.36), (-0.3, h * 0.3), (-0.34, h * 0.2), (-0.08, h * 0.16)])
        rivets([(s * x, h * z) for s in (-1, 1) for x, z in ((0.5, 0.85), (0.22, 0.25))])
    else:  # bouclier tour, coin fracassé
        w, h = 0.72, 2.0 * lo
        contour = [(-w, 0), (w, 0), (w, h * 0.6), (w * 0.6, h * 0.66), (w * 0.68, h * 0.8), (w * 0.2, h * 0.78),
                   (w * 0.25, h * 0.96), (-w * 0.2, h), (-w, h)]

        def galbe(x, z):
            return 0.22 * (1 - (x / w) ** 2)
        debout(a, contour, e)
        for z in (0.07, h * 0.3, h * 0.57):
            bord([(-w, z), (w, z)], r=0.085)
        bord([(-w * 0.2, h), (-w, h), (-w, 0), (w, 0), (w, h * 0.6)])
        cx, cz = -0.08, h * 0.44
        debout(c, etoile(4 if p.detail < 0.5 else 8, 0.42, 0.17, cx, cz), 0.08, -e / 2 - 0.04)
        Objet.boule(c, (cx, -e / 2 - 0.1, cz), (0.16, 0.12, 0.16), 0, 2)
        felure([(w * 0.22, h * 0.78), (0.0, h * 0.72), (0.12, h * 0.64), (-0.1, h * 0.56)])
        rivets([(x, z) for x in (-w * 0.82, -w * 0.3, w * 0.3, w * 0.82) for z in (0.07, h * 0.3)])
        rivets([(-w * 0.82, h * 0.57), (-w * 0.82, h * 0.86)])
        for x, z, rot in ((0.95, 0.2, 0.7), (1.1, 0.55, -0.4)):
            fr = debout(a, [(-0.2, -0.18), (0.22, -0.12), (0.0, 0.24)], e)
            pencher(fr, ry=rot, pos=(x, -0.3, z))
    vers_camera(o, CAM * 0.65)


# ------------------------------------------------------------------ cloches, idoles, cordes

@forme("clochette")
def clochette(o, p):
    v = var(p)
    m = o.bm("A", p.c[0], "metal", True)
    b = o.bm("B", p.c[1], "satin", True)
    g = lum(o, p, "C", p.c[2], "metal", True)
    n_ = o.bm("D", sombre(p.c[0], 0.72), "mat", True)
    lo, ep = p.long, p.epais

    def cloche(c, r, h, penche=0.0):
        """Cloche ouverte en bas, avec battant ; rend les sommets."""
        av = [len(x.verts) for x in (m, g, n_)]
        Objet.tour(m, [(r * 1.04, 0), (r * 1.1, h * 0.05), (r * 0.86, h * 0.18), (r * 0.68, h * 0.5),
                       (r * 0.6, h * 0.82), (r * 0.42, h * 0.96), (0, h)], 20)
        Objet.tour(n_, [(0, h * 0.45), (r * 0.62, h * 0.3), (r * 0.98, h * 0.04), (r * 1.04, 0)], 20)
        tore(g, r * 1.07, r * 0.075, 24, 5, (0, 0, h * 0.04))
        tore(g, r * 0.66, r * 0.04, 20, 4, (0, 0, h * 0.6))
        if p.detail > 0.4:
            tore(g, r * 0.76, r * 0.035, 20, 4, (0, 0, h * 0.34))
        trait(n_, [V(0, -r * 0.3, h * 0.3), V(0, -r * 0.4, -h * 0.1)], r * 0.07, 6)
        bille(g, (0, -r * 0.42, -h * 0.14), r * 0.2, 2)
        for k, x in enumerate((m, g, n_)):
            pencher(list(x.verts)[av[k]:], rx=-0.22, ry=penche, pos=c, pivot=(0, 0, h * 0.6))

    if v == 0:  # sonnette à manche de bois
        r, h = 0.66 * ep, 0.95
        cloche((0, 0, h * 0.62), r, h, 0.0)
        z = h * 1.0
        Objet.tour(g, [(0, z - 0.02), (r * 0.3, z), (r * 0.24, z + 0.12), (0, z + 0.14)], 12)
        L = 0.95 * lo
        Objet.tour(b, [(0, z + 0.1), (0.13, z + 0.13), (0.11, z + 0.28), (0.2, z + 0.1 + L * 0.7), (0.19, z + 0.1 + L),
                       (0, z + 0.18 + L)], 12)
        bille(g, (0, 0, z + 0.24 + L), 0.11, 2)
        tore(g, 0.14, 0.04, 14, 4, (0, 0, z + 0.28))
    elif v == 1:  # grappe de grelots sur ruban
        def grelot(c, r, incl):
            av = [len(x.verts) for x in (m, g, n_)]
            Objet.tour(m, [(r * math.sin(i / 6 * math.pi), -r * math.cos(i / 6 * math.pi)) for i in range(7)], 10)
            tore(g, r * 1.0, r * 0.1, 14, 4)
            boite(n_, (0, -r * 0.96, -r * 0.42), (r * 0.95, r * 0.16, r * 0.14), 0.01)
            for s in (-1, 1):
                bille(n_, (s * r * 0.45, -r * 0.82, -r * 0.42), r * 0.16, 1)
            tore(g, r * 0.22, r * 0.08, 8, 3, (0, 0, r * 1.14), (math.pi / 2, 0, 0))
            for k, x in enumerate((m, g, n_)):
                pencher(list(x.verts)[av[k]:], rx=-0.1, ry=incl, pos=c)
        top = V(0, 0, 2.05 * lo)
        places = [((-0.55, -0.05, 0.55), 0.46, 0.25), ((0.52, -0.1, 0.5), 0.42, -0.25), ((0.04, -0.3, 0.95), 0.36, 0.0),
                  ((0.55, 0.1, 1.25), 0.25, -0.35)]
        for c, r, inc in places[:nb(p, 3, 4)]:
            c = V(*c)
            c.z *= lo ** 0.4
            grelot(tuple(c), r * ep ** 0.6, inc)
            trait(b, [top, (top + c) / 2 + V(c.x * 0.2, -0.05, 0), c + V(math.sin(inc) * r, 0, r * 1.15)], 0.045, 5)
        tore(b, 0.21, 0.07, 18, 6, (0, 0, top.z + 0.17), (math.pi / 2, 0, 0.2))
        for s in (-1, 1):
            trait(b, [top, top + V(s * 0.42, -0.1, -0.12), top + V(s * 0.6, -0.1, -0.48)], 0.06, 4)
    elif v == 2:  # sonnaille carrée et collier
        h = 1.15 * lo
        w, pr = 0.66, 0.4 * ep
        vs = boite(m, (0, 0, h / 2), (w * 2, pr * 2, h), 0.0)
        for q in vs:
            if q.co.z > h / 2:
                q.co.x *= 0.64
                q.co.y *= 0.7
        import bmesh
        bmesh.ops.bevel(m, geom=list({e_ for q in vs for e_ in q.link_edges}), offset=0.13, segments=2, affect="EDGES")
        boite(n_, (0, 0, 0.02), (w * 1.7, pr * 1.7, 0.05))
        boite(g, (0, 0, 0.14), (w * 2.02, pr * 2.02, 0.11), 0.03)
        trait(n_, [V(0, -0.05, 0.1), V(0.06, -0.12, -0.2)], 0.055, 6)
        bille(g, (0.07, -0.13, -0.26), 0.14, 2)
        tore(g, 0.21, 0.065, 18, 6, (0, 0, h + 0.1), (math.pi / 2, 0, 0))
        tore(b, 0.55, 0.11, 28, 6, (0, 0.02, h + 0.65), (math.pi / 2, 0, 0), (1.2, 1, 1))
        boite(g, (-0.6, -0.08, h + 0.82), (0.2, 0.14, 0.26), 0.04, (0, 0.7, 0))
        for i in range(nb(p, 2, 6)):
            x = (i - (nb(p, 2, 6) - 1) / 2) * 0.15
            bille(g, (x, -pr * 0.9, h * 0.4), 0.05, 1)
        _glyphe(g, p, 0, h * 0.64, 0.17, lambda x, z: -pr * (1 - 0.3 * z / h) - 0.03, 0.038, 4)
        vers_camera(o, 0.25)
    else:  # cloche de sanctuaire sous son portique
        H = 2.0 * lo
        for s in (-1, 1):
            trait(b, [V(s * 1.0, 0, 0), V(s * 0.88, 0, H)], 0.11 * ep, 8)
            boite(b, (s * 1.01, 0, 0.07), (0.34, 0.5, 0.15), 0.04)
        boite(b, (0, 0, H + 0.08), (2.35, 0.24, 0.2), 0.05)
        boite(b, (0, 0, H - 0.22), (1.82, 0.16, 0.12), 0.03)
        boite(g, (0, 0, H + 0.23), (1.6, 0.34, 0.1), 0.03)
        for s in (-1, 1):
            Objet.tube(g, [V(s * 1.14, 0, H + 0.1), V(s * 1.36, 0, H + 0.24)], lambda t: 0.1 * (1 - t * 0.6), 6)
        r, h = 0.6 * ep, 1.05 * lo
        cloche((0, 0, H - h - 0.45), r, h, 0.0)
        tore(g, 0.15, 0.055, 16, 5, (0, 0, H - 0.4), (math.pi / 2, 0, 0.0))


@forme("idole")
def idole(o, p):
    v = var(p)
    a = o.bm("A", p.c[0], "satin", True)
    b = o.bm("B", p.c[1], "satin", False)
    g = lum(o, p, "C", p.c[2], "brillant", False)
    n_ = o.bm("D", sombre(p.c[0], 0.62), "mat", True)
    lo, ep = p.long, p.epais

    def socle(w, pr, h=0.24):
        boite(b, (0, 0, h / 2), (w, pr, h), 0.05)
        boite(b, (0, 0, h + 0.05), (w * 0.82, pr * 0.82, 0.1), 0.03)
        for i in range(nb(p, 3, 7)):
            x = (i / (nb(p, 3, 7) - 1) - 0.5) * w * 0.76
            boite(g, (x, -pr / 2 - 0.01, h / 2), (0.09, 0.04, 0.09), 0, (0, 0.78, 0))

    def yeux(z, e, y, r=0.085):
        for s in (-1, 1):
            Objet.boule(n_, (s * e, y, z), (r * 1.25, r * 0.6, r), 0, 1 if v == 1 else 2)
            bille(g, (s * e, y - r * 0.45, z), r * 0.55, 1)

    if v == 0:  # divinité assise en tailleur
        socle(1.55, 1.1)
        z = 0.34
        for s in (-1, 1):
            Objet.tube(a, [V(s * 0.12, -0.28, z + 0.2), V(s * 0.66, -0.3, z + 0.16), V(s * 0.45, 0, z + 0.2)], 0.19, 10)
        Objet.tour(a, [(0, z), (0.46 * ep, z + 0.02), (0.36 * ep, z + 0.4 * lo), (0.44 * ep, z + 0.75 * lo),
                       (0.2, z + 0.92 * lo), (0, z + 0.94 * lo)], 16)
        zt = z + 1.22 * lo
        Objet.boule(a, (0, 0, zt), (0.4, 0.36, 0.38), 0, 3)
        yeux(zt + 0.02, 0.15, -0.34)
        trait(n_, [V(-0.13, -0.33, zt - 0.19), V(0, -0.36, zt - 0.2), V(0.13, -0.33, zt - 0.19)], 0.028)
        Objet.tube(a, [V(0, -0.34, zt + 0.02), V(0, -0.44, zt - 0.08)], lambda t: 0.04 + 0.03 * t, 8)
        for s in (-1, 1):
            Objet.tube(a, [V(s * 0.4 * ep, 0, z + 0.74 * lo), V(s * 0.56 * ep, -0.14, z + 0.4 * lo),
                           V(s * 0.16, -0.42, z + 0.36)], 0.11, 8)
            tore(g, 0.12, 0.035, 12, 4, (s * 0.56 * ep, -0.14, z + 0.4 * lo), (0, s * 0.5, 0))
            bille(g, (s * 0.43, 0, zt - 0.1), 0.09, 1)
        bille(g, (0, -0.46, z + 0.45), 0.2, 2)
        Objet.tour(g, [(0.34, zt + 0.26), (0.4, zt + 0.36), (0.22, zt + 0.46), (0.11, zt + 0.66), (0, zt + 0.78)], 10)
        tore(g, 0.27 * ep, 0.04, 20, 4, (0, -0.04, z + 0.8 * lo), (0.25, 0, 0))
    elif v == 1:  # totem de visages
        n = 3
        z = 0.14
        boite(b, (0, 0, 0.08), (1.15, 0.9, 0.16), 0.04)
        hs = 0.62 * lo
        for i in range(n):
            w = (0.82, 0.72, 0.78)[i] * ep
            bm = (a, b, a)[i]
            boite(bm, (0, 0, z + hs / 2), (w, 0.66, hs * 0.94), 0.13)
            y = -0.34
            yeux(z + hs * 0.62, w * 0.23, y, 0.09 + 0.02 * (i % 2))
            trait(n_, [V(-w * 0.4, y - 0.03, z + hs * 0.8 - (0.06 if i == 1 else 0)), V(0, y - 0.05, z + hs * 0.74),
                       V(w * 0.4, y - 0.03, z + hs * 0.8 - (0.06 if i == 1 else 0))], 0.055, 5)
            Objet.tube(b if bm is a else a, [V(0, y, z + hs * 0.64), V(0, y - 0.13, z + hs * 0.4)],
                       lambda t: 0.05 + 0.05 * t, 6)
            if i == 0:
                boite(n_, (0, y, z + hs * 0.2), (w * 0.62, 0.08, hs * 0.2), 0.02)
                for k in range(4):
                    boite(g, (-w * 0.2 + k * w * 0.135, y - 0.04, z + hs * 0.25), (0.07, 0.04, 0.09))
            else:
                Objet.boule(n_, (0, y, z + hs * 0.19), (w * (0.3 if i == 1 else 0.14), 0.06, hs * 0.09), 0, 2)
            tore(g, w * 0.55, 0.04, 12, 3, (0, 0, z + hs), (0, 0, 0), (1, 0.75, 1))
            z += hs
        for s in (-1, 1):
            c = [(s * 0.36, z - 0.42), (s * 1.15, z - 0.05), (s * 0.98, z - 0.3), (s * 0.82, z - 0.5), (s * 0.36, z - 0.62)]
            debout(b, c if s < 0 else list(reversed(c)), 0.16)
            for k in range(nb(p, 1, 3)):
                trait(g, [V(s * 0.45, -0.1, z - 0.5 + k * 0.04), V(s * (0.95 - k * 0.14), -0.1, z - 0.18 - k * 0.13)], 0.03)
        Objet.tour(g, [(0, z + 0.02), (0.22, z + 0.05), (0.12, z + 0.22), (0, z + 0.34)], 8)
    elif v == 2:  # chat gardien assis
        socle(1.35, 1.15)
        z = 0.34
        h = 1.05 * lo
        Objet.tour(a, [(0, z), (0.44 * ep, z + 0.02), (0.48 * ep, z + h * 0.3), (0.3 * ep, z + h * 0.72), (0.22, z + h),
                       (0, z + h)], 16, (0, 0.1, 0))
        for s in (-1, 1):
            Objet.boule(a, (s * 0.37 * ep, 0.08, z + 0.27), (0.22, 0.36, 0.3), 0, 2)
            Objet.tube(a, [V(s * 0.15, -0.18, z + h * 0.66), V(s * 0.16, -0.37 * ep, z + 0.08)], 0.11, 9)
            bille(a, (s * 0.16, -0.4 * ep - 0.02, z + 0.08), (0.13, 0.17, 0.09), 1)
        zt = z + h + 0.27
        Objet.boule(a, (0, 0.02, zt), (0.44, 0.37, 0.36), 0, 3)
        for s in (-1, 1):
            Objet.tube(a, [V(s * 0.27, 0.02, zt + 0.23), V(s * 0.37, 0.02, zt + 0.68)], lambda t: 0.17 * (1 - t), 5)
            Objet.tube(b, [V(s * 0.28, -0.08, zt + 0.27), V(s * 0.35, -0.06, zt + 0.55)], lambda t: 0.08 * (1 - t), 4)
            for k in (0, 1):
                trait(n_, [V(s * 0.12, -0.38, zt - 0.12 - k * 0.05), V(s * 0.48, -0.32, zt - 0.08 - k * 0.14)], 0.012, 3)
        yeux(zt + 0.04, 0.17, -0.33)
        bille(n_, (0, -0.37, zt - 0.09), 0.06, 1)
        tore(g, 0.29, 0.055, 22, 5, (0, 0.03, z + h * 0.96), (-0.18, 0, 0))
        bille(g, (0, -0.31, z + h * 0.82), 0.11, 2)
        Objet.tube(a, [V(0.3, 0.35, z + 0.1), V(0.75, 0.1, z + 0.08), V(0.7, -0.35, z + 0.09), V(0.35, -0.48, z + 0.12)],
                   lambda t: 0.12 - 0.05 * t, 8)
    else:  # stèle cornue à la déesse-mère
        h = 1.9 * lo
        boite(b, (0, 0, 0.1), (1.35, 0.8, 0.2), 0.05)
        debout(b, [(-0.55, 0.18), (0.55, 0.18), (0.5, h * 0.78), (0.3, h * 0.95), (0, h), (-0.3, h * 0.95),
                   (-0.5, h * 0.78)], 0.24, 0.2)
        for s in (-1, 1):
            Objet.tube(g, bezier((s * 0.22, 0.14, h * 0.93), (s * 0.9, 0.14, h * 0.98), (s * 0.72, 0.14, h * 1.36), 9),
                       lambda t: 0.13 * (1 - t) ** 0.7, 8)
        Objet.tour(a, [(0.4 * ep * math.sin(i / 7 * math.pi), 0.55 - 0.4 * math.cos(i / 7 * math.pi)) for i in range(8)], 12)
        Objet.boule(a, (0, 0.02, 0.95), (0.24, 0.2, 0.26), 0, 2)
        for s in (-1, 1):
            Objet.boule(a, (s * 0.16, -0.17, 1.02), (0.17, 0.15, 0.17), 0, 2)
            Objet.tube(a, [V(s * 0.24, 0, 1.13), V(s * 0.46 * ep, -0.1, 0.86), V(s * 0.08, -0.32, 0.77)], 0.085, 8)
        Objet.tour(a, [(0.25 * math.sin(i / 8 * math.pi), 1.42 - 0.26 * math.cos(i / 8 * math.pi)) for i in range(9)], 14)
        for i in range(nb(p, 7, 9)):
            t = math.pi * (-0.15 + 1.3 * i / (nb(p, 7, 9) - 1))
            bille(n_, (math.cos(t) * 0.25, -0.02, 1.42 + math.sin(t) * 0.26), 0.085, 1)
        yeux(1.43, 0.09, -0.22, 0.045)
        bille(g, (0, -0.3, 0.6), 0.1, 2)
        tore(g, 0.37 * ep, 0.03, 24, 4, (0, -0.02, 0.47), ech=(1, 0.76, 1))
        for i in range(nb(p, 1, 2)):
            _glyphe(g, p, (-0.33, 0.33, 0)[i], (h * 0.62, h * 0.62, h * 0.9)[i], 0.09, 0.06, 0.025)
    vers_camera(o, CAM * 0.6)


def _torons(bm, chemin, r, pas=0.16, cotes=5, n=3, bm2=None, mini=14):
    """Corde torsadée : trois torons enroulés le long d'une ligne de points."""
    long_ = [0]
    for a, b in zip(chemin, chemin[1:]):
        long_.append(long_[-1] + (b - a).length)
    total = long_[-1]
    m = max(mini, int(total / pas * 1.1))
    pts, j, ref = [], 0, None
    for i in range(m + 1):
        s = total * i / m
        while j < len(chemin) - 2 and long_[j + 1] < s:
            j += 1
        axe = (chemin[j + 1] - chemin[j]).normalized()
        q = chemin[j] + axe * (s - long_[j])
        ref = axe.orthogonal().normalized() if ref is None else (ref - axe * ref.dot(axe)).normalized()
        pts.append((q, ref, axe.cross(ref), s))
    for k in range(n):
        brin = []
        for q, u, w, s in pts:
            a = k / n * TAU + s / pas * 1.25
            brin.append(q + (u * math.cos(a) + w * math.sin(a)) * r * 0.55)
        Objet.tube(bm2 if bm2 is not None and k == 0 else bm, brin, r * 0.62, cotes)


@forme("corde")
def corde(o, p):
    v = var(p)
    a = o.bm("A", p.c[0], "mat", True)
    b = o.bm("B", clair(p.c[0], 0.2), "mat", True)
    lien = o.bm("C", p.c[1], "satin", True)
    g = lum(o, p, "D", p.c[2], "metal", True)
    lo, ep = p.long, p.epais
    r = 0.11 * ep

    def franges(q, d, n=7):
        q, d = V(*q), V(*d).normalized()
        for i in range(n):
            e = V(math.cos(i * 2.4), math.sin(i * 2.4), math.sin(i)) * 0.14
            trait(b if i % 2 else a, [q, q + d * 0.18 + e * 0.5, q + d * 0.34 + e], r * 0.22, 3)
        tore(lien, r * 1.05, r * 0.35, 12, 4, q - d * 0.05, V(0, 0, 1).rotation_difference(d).to_euler()[:])

    if v == 0:  # glène lovée debout et liée
        n = 3
        pts = []
        for i in range(n * 16 + 1):
            t = i / 16 * TAU
            k = i / (n * 16)
            R = 0.72 + 0.11 * math.sin(t * 0.5 + 1) * 0.5 + 0.05 * k
            pts.append(V(math.cos(t) * R, (k - 0.5) * 0.55 * ep, 1.0 + math.sin(t) * R * lo))
        _torons(a, pts, r, 0.34, 4, 2, b)
        for i in range(nb(p, 3, 4)):
            tore(lien, 0.3 * ep + 0.08, 0.055, 12, 4, ((i - 2) * 0.095, 0, 1.0 + 0.76 * lo), (0, math.pi / 2, 0))
        bout = pts[-1]
        _torons(a, bezier(tuple(bout), (1.15, -0.45, 1.0), (0.95, -0.4, 0.2), 10), r * 0.9, 0.22, 4, 2, b)
        franges((0.95, -0.4, 0.2), (-0.4, 0.05, -1))
        vers_camera(o, CAM * 0.5)
    elif v == 1:  # écheveau : deux boucles croisées, ligaturées aux bouts
        h = 1.9 * lo
        for k, angle in enumerate((-0.5, 0.75)):
            def f(t, angle=angle, k=k):
                u = t * TAU
                x = math.sin(u) * (0.52 - 0.1 * k)
                return (x * math.cos(angle), x * math.sin(angle), 0.2 + h * (0.5 - 0.5 * math.cos(u)))
            _torons(a if k == 0 else b, courbe(f, 32), r * 1.25, 0.34, 3, 3, mini=24)
        for t, s in ((0.04, -1), (0.96, 1)):
            z = 0.2 + t * h
            for i in range(3):
                tore(lien, r * 1.9, 0.06, 10, 3, (0, 0, z + (i - 1) * 0.085))
        tore(g, 0.22, 0.055, 18, 5, (0, 0, h + 0.48), (math.pi / 2, 0, 0.35))
        franges((0, 0, 0.18), (0, 0, -1), nb(p, 6, 10))
        m = Matrix.Rotation(0.42, 4, "Y")
        for bm, *_ in o.parties.values():
            for q in bm.verts:
                q.co = m @ q.co
    elif v == 2:  # cordage à gros nœud
        c = V(0, 0, 1.0)

        def noeud(t):
            a_ = t * TAU
            return (0.21 * (math.sin(a_) + 2 * math.sin(2 * a_)) * 1.1, 0.19 * -math.sin(3 * a_),
                    1.0 + 0.21 * (math.cos(a_) - 2 * math.cos(2 * a_)))
        pts = courbe(lambda t: noeud(0.04 + 0.92 * t), 44)
        d0, d1 = pts[0], pts[-1]
        debut = bezier((-1.05 * lo, 0.0, 0.08), (-0.65, 0, -0.0), tuple(d0), 8)
        fin = bezier(tuple(d1), (0.65, 0, 0.05), (1.05 * lo, -0.1, 1.85), 8)
        _torons(a, debut + pts[1:-1] + fin, r * 1.7, 0.34, 4, 3, b, mini=42)
        franges((-1.05 * lo, 0, 0.08), (-1, 0, 0), nb(p, 4, 7))
        franges((1.05 * lo, -0.1, 1.85), (0.4, -0.05, 1), nb(p, 4, 7))
        vers_camera(o, CAM * 0.6)
    else:  # corde à grappin
        z = 1.95
        trait(g, [V(0.45, 0, z - 0.75), V(0.45, 0, z + 0.2)], 0.09 * ep, 8)
        tore(g, 0.14, 0.05, 14, 5, (0.45, 0, z - 0.86), (math.pi / 2, 0, 0))
        n = nb(p, 3, 4)
        for i in range(n):
            a_ = i / n * TAU - 0.4
            d = V(math.cos(a_), math.sin(a_), 0)
            top = V(0.45, 0, z + 0.1)
            Objet.tube(g, [top, top + d * 0.3 + V(0, 0, 0.22), top + d * 0.62 * ep ** 0.5 + V(0, 0, 0.0),
                           top + d * 0.68 * ep ** 0.5 + V(0, 0, -0.38)], lambda t: 0.1 * ep * (1 - t ** 1.6), 7)
        bille(g, (0.45, 0, z + 0.22), 0.13 * ep, 2)
        pts = bezier((0.45, 0, z - 0.95), (0.55, 0.05, 0.3), (0.0, -0.1, 0.14), 14)
        for i in range(1, 33):
            t = i / 16 * TAU
            R = 0.45 * lo + 0.2 * (i / 32)
            pts.append(V(-math.sin(t) * R - 0.0, -0.1 - (1 - math.cos(t)) * R * 0.8 + 0.3 * min(1, i / 8), 0.14 + i * 0.003))
        _torons(a, pts, r, 0.27, 4, 2, b, mini=40)
        franges(tuple(pts[-1]), tuple((pts[-1] - pts[-2])), 6)
        tore(lien, r * 1.2, 0.07, 12, 4, (0.45, 0, z - 1.0))
        tore(lien, r * 1.2, 0.07, 12, 4, (0.46, 0, z - 1.14))
