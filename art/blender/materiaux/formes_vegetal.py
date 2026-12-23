"""Formes « végétales » : bois, plantes, aliments, poissons, fibres. Voir docs/materiaux/BRIEF.md.

Chaque forme est dessinée face au spectateur (X vers la droite de l'image, Z vers le haut, -Y vers la caméra) ;
le décorateur `veg` tourne ensuite le tout vers la caméra de trois quarts.
Couleurs : c[0] masse principale, c[1] secondaire (tiges, liens, ombres), c[2] accent (coupes, cœurs, reflets).
"""
import math

from mathutils import Matrix, Vector

from base import Objet, forme

V = Vector
TAU = math.tau
CAMERA = math.atan2(3.2, 5.2)


def veg(nom):
    def deco(f):
        def g(o, p):
            f(o, p)
            r = Matrix.Rotation(CAMERA, 3, "Z")
            for bm, *_ in o.parties.values():
                for v in bm.verts:
                    v.co = r @ v.co
        forme(nom)(g)
        return f
    return deco


def ton(c, k):
    """k < 1 assombrit, k > 1 éclaircit vers le blanc."""
    if k <= 1:
        return tuple(v * k for v in c)
    return tuple(v + (255 - v) * (k - 1) for v in c)


def mel(a, b, t=0.5):
    return tuple(x + (y - x) * t for x, y in zip(a, b))


def vert(p, t=0.6):
    """Vert de feuillage, légèrement teinté par la couleur secondaire."""
    return mel(p.c[1], (84, 128, 52), t)


def feu(p, fini):
    return "lueur" if p.lueur else fini


def entre(p, a, b):
    """Nombre d'éléments piloté par `detail`."""
    return int(round(a + (b - a) * p.detail))


# ---------------------------------------------------------------- outils

def bez(a, b, c, n=8):
    a, b, c = V(a), V(b), V(c)
    return [a.lerp(b, t).lerp(b.lerp(c, t), t) for t in (i / n for i in range(n + 1))]


def lisser(pts, n=4):
    """Courbe de Catmull-Rom passant par les points."""
    p = [V(q) for q in pts]
    p = [2 * p[0] - p[1]] + p + [2 * p[-1] - p[-2]]
    r = []
    for i in range(1, len(p) - 2):
        a, b, c, d = p[i - 1:i + 3]
        for k in range(n):
            t = k / n
            r.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    r.append(p[-2])
    return r


def effile(r, fin=0.0):
    return lambda t: r * (1 - t) + fin * t if (t < 1 or fin) else 0


def fuseau(r, a=0.35, b=0.35):
    return lambda t: r * (a + (1 - a) * math.sin(math.pi * t)) if t < 0.5 else r * (b + (1 - b) * math.sin(math.pi * t))


def grille(bm, rangs, fermeture=False, bouts=False):
    """Relie des rangées de points (mêmes longueurs ; une rangée d'un seul point = pôle)."""
    an = [[bm.verts.new(q) for q in r] for r in rangs]
    for a, b in zip(an, an[1:]):
        n = max(len(a), len(b))
        for k in range(n if fermeture else n - 1):
            q = list(dict.fromkeys([a[k % len(a)], a[(k + 1) % len(a)], b[(k + 1) % len(b)], b[k % len(b)]]))
            if len(q) > 2:
                bm.faces.new(q)
    if bouts:
        for r, inv in ((an[0], True), (an[-1], False)):
            if len(r) > 2:
                bm.faces.new(list(reversed(r)) if inv else r)
    return [v for r in an for v in r]


def lame(bm, pts, largeur, normale=(0, -1, 0.5), ep=0.035):
    """Feuille, pétale, brin : section en losange le long d'une courbe, nervure centrale en relief."""
    pts = [V(q) for q in pts]
    n, rangs = len(pts), []
    nm = V(normale).normalized()
    for i, q in enumerate(pts):
        t = i / (n - 1)
        axe = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        cote = axe.cross(nm)
        cote = cote.normalized() if cote.length > 1e-3 else axe.orthogonal().normalized()
        haut = cote.cross(axe).normalized()
        if haut.dot(nm) < 0:
            haut.negate()
        w = largeur(t)
        rangs.append([q] if w < 1e-4 else [q - cote * w, q + haut * ep, q + cote * w, q - haut * ep * 0.3])
    return grille(bm, rangs, fermeture=True, bouts=True)


def feuille_simple(bm, base, bout, w, pli=0.15, normale=(0, -1, 0.5), n=6, dents=0.0, ep=0.035):
    a, b = V(base), V(bout)
    m = (a + b) / 2 + V(normale).normalized() * (b - a).length * pli
    lame(bm, bez(a, m, b, n),
         lambda t: 0 if t >= 1 else w * (math.sin(math.pi * min(1, t * 0.88 + 0.06)) ** 0.8) * (1 - dents * (int(t * n) % 2)),
         normale, ep)


def rond(bm, centre, r, cotes=8, rangs=5, haut=1.0, rot=(0, 0, 0)):
    """Petite sphère économe (baies, grains)."""
    rx, ry, rz = r if isinstance(r, (tuple, list)) else (r, r, r * haut)
    pts = []
    for i in range(rangs + 1):
        a = -math.pi / 2 + math.pi * i / rangs
        c = math.cos(a)
        pts.append([V((0, 0, rz * math.sin(a)))] if i in (0, rangs) else
                   [V((rx * c * math.cos(k / cotes * TAU), ry * c * math.sin(k / cotes * TAU), rz * math.sin(a)))
                    for k in range(cotes)])
    vs = grille(bm, pts, fermeture=True)
    Objet.transformer(vs, centre, rot)
    return vs


def grain(bm, centre, axe, r, long_):
    """Grain en octaèdre (8 triangles)."""
    c, a = V(centre), V(axe).normalized()
    u = a.orthogonal().normalized()
    w = a.cross(u)
    return grille(bm, [[c - a * long_], [c + u * r, c + w * r, c - u * r, c - w * r], [c + a * long_]], fermeture=True)


def cube(bm, c, t, rot=(0, 0, 0)):
    return Objet.boite(bm, c, (t, t, t), 0, rot)


def cotele(bm, profil, lobes, amp, cotes=None, centre=(0, 0, 0)):
    """Solide de révolution à côtes (courges, tomates, cactus)."""
    cotes = cotes or lobes * 4
    c = V(centre)
    rangs = []
    for r, z in profil:
        if r < 1e-4:
            rangs.append([c + V((0, 0, z))])
            continue
        rangs.append([])
        for k in range(cotes):
            a = k / cotes * TAU
            m = 1 - amp * (1 - abs(math.sin(lobes * a / 2)) ** 0.5)
            rangs[-1].append(c + V((r * m * math.cos(a), r * m * math.sin(a), z)))
    return grille(bm, rangs, fermeture=True)


def tore(bm, centre, R, r, axe=(0, 0, 1), n=14, cotes=5, aplat=(1, 1)):
    c, a = V(centre), V(axe).normalized()
    u = a.orthogonal().normalized()
    w = a.cross(u)
    rangs = []
    for i in range(n):
        t = i / n * TAU
        rad = u * math.cos(t) * aplat[0] + w * math.sin(t) * aplat[1]
        d = rad.normalized()
        rangs.append([c + rad * R + (d * math.cos(k / cotes * TAU) + a * math.sin(k / cotes * TAU)) * r
                      for k in range(cotes)])
    return grille(bm, rangs + [rangs[0]], fermeture=True)


def goutte(bm, pos, r, cotes=8):
    """Goutte pendante : pointe en haut, ventre en bas."""
    return Objet.tour(bm, [(0, -r), (r * 0.75, -r * 0.65), (r, 0), (r * 0.7, r * 0.7), (r * 0.25, r * 1.4), (0, r * 2)],
                      cotes, pos)


def noeud(bm, centre, R, aplat=(1, 1), axe=(0, 0, 1), ep=0.04, pendants=True):
    """Lien de corde : deux tours et un nœud avec ses bouts."""
    c = V(centre)
    a = V(axe).normalized()
    for k in (-1, 1):
        tore(bm, c + a * ep * 1.1 * k, R, ep, a, 12, 4, aplat)
    if pendants:
        d = c + V((0, -R * aplat[1] - ep, 0))
        rond(bm, d, ep * 2, 6, 4)
        for s in (-1, 1):
            Objet.tube(bm, bez(d, d + V((s * 0.16, -0.08, -0.02)), d + V((s * 0.2, -0.06, -0.24)), 4), ep * 0.8, 5)


# ---------------------------------------------------------------- bois

def rondin(o, p, a, b, r, cernes=True):
    """Tronçon d'écorce entre a et b, avec ses deux coupes, cernes et crevasses."""
    a, b = V(a), V(b)
    d = (b - a).normalized()
    u = d.orthogonal().normalized()
    w = d.cross(u)
    ec = o.bm("ecorce", p.c[0], p.fini or "mat", False)
    n = 14
    ray = [r * p.u(0.91, 1.08) for _ in range(n)]
    cercle = lambda q, k: [q + (u * math.cos(i / n * TAU) + w * math.sin(i / n * TAU)) * ray[i] * k for i in range(n)]
    grille(ec, [cercle(a, 0.9), cercle(a, 1.04), cercle(a.lerp(b, 0.5), 0.97), cercle(b, 1.04), cercle(b, 0.9)], True)
    for _ in range(entre(p, 4, 11)):
        i, s, l = p.rng.randrange(n), p.u(0, 0.6), p.u(0.25, 0.4)
        q = (u * math.cos(i / n * TAU) + w * math.sin(i / n * TAU)) * ray[i]
        Objet.tube(ec, [a.lerp(b, s) + q * 0.98, a.lerp(b, s + l / 2) + q * 1.09, a.lerp(b, s + l) + q * 0.98],
                   lambda t: r * 0.09 if 0 < t < 1 else 0, 4)
    bois = o.bm("coupe", p.c[2], "satin", False)
    an = o.bm("cernes", p.c[1], feu(p, "mat"), False)
    for q, s in ((a, -1), (b, 1)):
        grille(bois, [cercle(q, 0.9), cercle(q + d * s * 0.02, 0.45), [q + d * s * 0.03]], True)
        if cernes:
            for k in range(entre(p, 2, 3)):
                tore(an, q + d * s * 0.03, r * (0.22 + k * 0.24), r * 0.035, d, 12, 3)
            Objet.tube(an, [q + d * s * 0.035, q + d * s * 0.035 + (u * 0.6 + w * 0.3) * r], effile(r * 0.06), 4)


@veg("buche")
def buche(o, p):
    r, L = 0.42 * p.epais, 1.7 * p.long
    if p.variante == 1:
        rondin(o, p, (-L * 0.45, L * 0.22, r), (L * 0.45, -L * 0.22, r), r)
        ec = o.bm("ecorce", p.c[0])
        Objet.tube(ec, [(0.05, 0, r * 1.6), (0.2, -0.05, r * 2.2), (0.36, -0.1, r * 2.55)], effile(r * 0.34, r * 0.24), 8, bouts=False)
        Objet.tube(o.bm("coupe", p.c[2], "satin"), [(0.36, -0.1, r * 2.55), (0.39, -0.11, r * 2.62)], r * 0.22, 8)
    elif p.variante == 2:
        r *= 0.72
        for y, z in ((-r * 1.02, r), (r * 1.02, r), (0, r * 2.75)):
            dx = p.u(-0.08, 0.08)
            rondin(o, p, (dx - L * 0.4, y + L * 0.19, z), (dx + L * 0.4, y - L * 0.19, z), r, z > r * 2 or y < 0)
    elif p.variante == 3:
        for s, x, ang in ((1, -0.42, 0.12), (-1, 0.45, -0.3)):
            n, R, H = 6, r * 1.35, L * 0.75
            arc = [(math.cos(math.pi * i / n) * R, math.sin(math.pi * i / n) * R) for i in range(n + 1)]
            e = o.bm("ecorce", p.c[0], p.fini or "mat", False)
            vs = grille(e, [[V((cx, cy, z + (i % 2) * 0.02)) for i, (cx, cy) in enumerate(arc)] for z in (0, H * 0.5, H)])
            f = o.bm("coupe", p.c[2], "satin", False)
            coin = [V((R, 0, 0)), V((0, 0, 0)), V((-R, 0, 0))]
            face = grille(f, [coin, [c + V((0, -0.04 if i == 1 else 0, H)) for i, c in enumerate(coin)]])
            bas = grille(f, [[V((0, 0, 0))] * 1, [V((cx, cy, 0)) for cx, cy in arc]])
            dessus = grille(f, [[V((cx, cy, H)) for cx, cy in arc], [V((0, 0, H))]])
            g = o.bm("cernes", p.c[1], feu(p, "mat"), False)
            fil = []
            for k in range(entre(p, 3, 7)):
                x0 = p.u(-0.8, 0.8) * R
                fil += Objet.tube(g, [(x0, -0.035, p.u(0, 0.2) * H), (x0 + p.u(-0.05, 0.05), -0.05, H * p.u(0.45, 0.65)),
                                      (x0, -0.035, H * p.u(0.8, 1))], lambda t: 0.022 if 0 < t < 1 else 0, 4)
            for k in (0.45, 0.75):
                fil += Objet.tube(g, [(math.cos(math.pi * i / 6) * R * k, math.sin(math.pi * i / 6) * R * k, H + 0.01)
                                      for i in range(7)], 0.018, 3)
            Objet.transformer(vs + face + bas + dessus + fil, (x, 0, 0), (0, s * 0.04, -0.5 if s > 0 else 2.55))
    else:
        R, H = r * 1.55, 0.85 * p.long
        rondin(o, p, (0, 0, 0.05), (0, 0, H), R)
        ec = o.bm("ecorce", p.c[0])
        for k in range(entre(p, 4, 7)):
            a = k * 2.4 + p.u(0, 0.5)
            d = V((math.cos(a), math.sin(a), 0))
            Objet.tube(ec, bez(d * R * 0.6 + V((0, 0, H * 0.45)), d * R * 1.15 + V((0, 0, 0.05)), d * R * p.u(1.6, 2.1), 5),
                       effile(R * 0.3), 6)


def planchette(o, p, c, L, l, e, rot=(0, 0, 0)):
    """Planche biseautée avec bouts clairs, veines et nœud."""
    vs = Objet.boite(o.bm("bois", p.c[0], p.fini or "satin", False), (0, 0, 0), (L, l, e), 0.025)
    bt = o.bm("bout", p.c[2], "mat", False)
    bouts = []
    for s in (-1, 1):
        bouts += Objet.boite(bt, (s * (L / 2 + 0.006), 0, 0), (0.02, l * 0.82, e * 0.78))
    g = o.bm("veines", p.c[1], feu(p, "mat"), False)
    fil = []
    for k in range(entre(p, 2, 4)):
        y = -l * 0.38 + l * 0.76 * (k + 0.5) / entre(p, 2, 4)
        x0, x1 = p.u(-0.48, -0.2) * L, p.u(0.15, 0.48) * L
        for z, q in ((e / 2, y), ):
            fil += Objet.tube(g, [(x0, q, z), ((x0 + x1) / 2, q + p.u(-0.05, 0.05), z), (x1, q, z)],
                              lambda t: 0.016 if 0 < t < 1 else 0, 4)
        fil += Objet.tube(g, [(x0 * 0.9, -l / 2, y * e / l), (0, -l / 2, y * e / l + p.u(-0.03, 0.03)), (x1, -l / 2, y * e / l)],
                          lambda t: 0.014 if 0 < t < 1 else 0, 4)
    x = p.u(-0.3, 0.3) * L
    fil += tore(g, (x, 0, e / 2), 0.055, 0.016, (0, 0, 1), 10, 3, (1.6, 1))
    Objet.transformer(vs + bouts + fil, c, rot)


@veg("planche")
def planche_(o, p):
    L, e = 1.8 * p.long, 0.17 * p.epais
    l = 0.46
    if p.variante == 1:
        for k in range(3):
            planchette(o, p, (p.u(-0.12, 0.12), p.u(-0.05, 0.05), e / 2 + k * e * 1.12), L, l * 1.25, e, (0, 0, p.u(-0.12, 0.12)))
        planchette(o, p, (0.05, -0.1, e * 3.9), L * 0.8, l, e, (0, 0, 0.38))
    elif p.variante == 2:
        for x, a, y in ((-0.3, 0.26, 0.14), (0.3, -0.3, -0.02)):
            planchette(o, p, (x * 0.6, y, L * 0.5), L, l, e, (math.pi / 2, math.pi / 2 + a, 0))
    elif p.variante == 3:
        for y, z in ((-0.25, e / 2), (0.25, e / 2), (-0.25, e * 1.6), (0.25, e * 1.6), (0, e * 2.7)):
            planchette(o, p, (p.u(-0.08, 0.08), y, z), L, l, e, (0, 0, p.u(-0.03, 0.03)))
        c = o.bm("lien", ton(p.c[2], 0.62), "mat")
        h, w = e * 3.3, 0.53
        for x in (-L * 0.28, L * 0.28):
            Objet.tube(c, [(x, -w, 0), (x, -w, e * 2.1), (x, -0.24, e * 2.2), (x, -0.22, h), (x, 0.22, h),
                           (x, 0.24, e * 2.2), (x, w, e * 2.1), (x, w, 0), (x, -w, 0)], 0.035, 6)
    else:
        H, w = 1.8 * p.long, 0.75
        n = 7
        dents = [(-w / 2 + w * i / n, H - (0.02 if i % 2 else 0.24) - p.u(0, 0.08)) for i in range(n + 1)]
        contour = [(-w / 2, 0), (w / 2, 0)] + dents[::-1]
        vs = Objet.plaque(o.bm("bois", p.c[0], p.fini or "satin", False), contour, e * 1.3)
        Objet.transformer(vs, (0, e * 0.65, 0), (math.pi / 2, 0, 0))
        g = o.bm("veines", p.c[1], feu(p, "mat"), False)
        for k in range(entre(p, 3, 6)):
            x = -w * 0.4 + w * 0.8 * k / (entre(p, 3, 6) - 1)
            Objet.tube(g, lisser([(x, -e * 0.66, p.u(0.05, 0.4)), (x + p.u(-0.08, 0.08), -e * 0.68, H * 0.45),
                                  (x, -e * 0.66, H * p.u(0.6, 0.8))], 4), lambda t: 0.02 if 0 < t < 1 else 0, 4)
        tore(g, (p.u(-0.1, 0.1), -e * 0.66, H * 0.4), 0.09, 0.022, (0, 1, 0), 10, 4, (1, 1.5))
        clou = o.bm("lien", (70, 72, 78), "metal", False)
        for x in (-0.2, 0.2):
            rond(clou, (x, -e * 0.68, 0.18), (0.06, 0.04, 0.06), 6, 4)


@veg("bois_enchante")
def bois_enchante(o, p):
    e, H = p.epais, 1.7 * p.long
    bois = o.bm("bois", p.c[0], p.fini or "satin", False)
    magie = o.bm("magie", ton(p.c[2], 1.1), feu(p, "brillant"), False)
    ombre = o.bm("creux", p.c[1], "mat")
    if p.variante == 1:
        axe = lambda t: V((math.sin(t * 3.6) * 0.13, math.cos(t * 3.6) * 0.07, t * H))
        pts = [axe(i / 10) for i in range(11)]
        Objet.tube(bois, pts, lambda t: 0.27 * e * (1.3 - t * 0.6), 7)
        for k in range(3):
            Objet.tube(ombre, [axe(i / 14) + V((math.cos(i * 0.5 + k * 2.1), math.sin(i * 0.5 + k * 2.1), 0))
                               * 0.26 * e * (1.3 - i / 14 * 0.6) for i in range(15)], fuseau(0.055 * e), 5)
        Objet.tube(magie, [axe(i / 24) + V((math.cos(i * 0.42 + 4), math.sin(i * 0.42 + 4), 0)) * 0.3 * e * (1.3 - i / 24 * 0.6)
                           for i in range(25)], lambda t: 0.035 if 0 < t < 1 else 0, 5)
        for k in range(entre(p, 2, 5)):
            t = 0.2 + 0.65 * k / max(1, entre(p, 2, 5) - 1)
            a = axe(t) + V((0, -0.22 * e, 0))
            Objet.cristal(magie, a, (p.u(-1, 1), -0.6, 0.6), 0.07, p.u(0.25, 0.4), 6)
        for s in (-1, 1):
            Objet.tube(bois, bez(axe(0.75), axe(0.85) + V((s * 0.3, 0, 0)), axe(1) + V((s * 0.38, 0, 0.14)), 5), effile(0.12 * e), 6)
    elif p.variante == 2:
        L = H * 0.95
        Objet.tube(bois, [(-L / 2, 0, 0.45), (-L / 6, 0, 0.55), (L / 6, 0, 0.5), (L / 2, 0, 0.62)], 0.33 * e, 9)
        for x, z in ((-L / 2, 0.45), (L / 2, 0.62)):
            s = 1 if x > 0 else -1
            for R in (0.09, 0.2):
                tore(magie, (x + s * 0.02, 0, z), R * e, 0.025, (1, 0, 0), 12, 4)
        for k in range(entre(p, 3, 6)):
            x = -L * 0.34 + L * 0.68 * k / max(1, entre(p, 3, 6) - 1)
            a = (x, -0.04, 0.6 + 0.2 * e)
            Objet.cristal(magie, a, (p.u(-0.6, 0.6), p.u(-0.5, 0.1), 1), 0.1, p.u(0.35, 0.65), 6)
            Objet.cristal(magie, (x + 0.1, -0.12, 0.55 + 0.2 * e), (p.u(-1, 1), -0.6, 0.8), 0.055, 0.25, 5)
        for x in (-L * 0.25, L * 0.18):
            tore(ombre, (x, 0, 0.52), 0.34 * e, 0.035, (1, 0, 0), 14, 4)
    elif p.variante == 3:
        Objet.tube(bois, lisser([(0.08, 0, 0), (-0.05, 0, H * 0.3), (0.06, 0, H * 0.6)], 4), effile(0.15 * e, 0.12 * e), 8)
        for s in (-1, 1):
            br = lisser([(0.06, 0, H * 0.58), (s * 0.42, 0, H * 0.74), (s * 0.45, 0, H * 0.98), (s * 0.16, 0, H * 1.16)], 4)
            Objet.tube(bois, br, effile(0.13 * e, 0.02), 7)
            Objet.tube(bois, bez(br[6], br[6] + V((s * 0.2, 0, 0.02)), br[6] + V((s * 0.3, 0, 0.2)), 4), effile(0.05 * e), 5)
        Objet.cristal(magie, (0.02, 0, H * 0.7), (0, 0, 1), 0.17 * e, H * 0.36, 6)
        Objet.cristal(magie, (0.02, 0, H * 0.82), (0, 0, -1), 0.17 * e, H * 0.14, 6)
        for k in range(entre(p, 2, 4)):
            tore(ombre, (0.0, 0, H * (0.12 + 0.1 * k)), 0.15 * e, 0.03, (0.2, 0, 1), 12, 4)
        for _ in range(entre(p, 3, 7)):
            grain(magie, (p.u(-0.5, 0.5), -0.15, H * p.u(0.55, 1.15)), (0, 0, 1), 0.035, 0.07)
    else:
        R = 0.8
        n = 18
        ray = [R * p.u(0.9, 1.08) for _ in range(n)]
        ep = 0.34 * e
        c = lambda y, k: [V((math.cos(i / n * TAU) * ray[i] * k * p.long ** 0.5, y, R + math.sin(i / n * TAU) * ray[i] * k / p.long ** 0.3))
                          for i in range(n)]
        grille(ombre, [c(ep, 0.96), c(ep / 2, 1.06), c(-ep / 2, 1.04), c(-ep, 0.93)], True, True)
        grille(bois, [c(-ep - 0.012, 0.86), [V((0, -ep - 0.035, R))]], True)
        for k in range(entre(p, 2, 4)):
            tore(magie, (0, -ep - 0.02, R), 0.14 + k * 0.16, 0.022, (0, 1, 0), 16, 4, (p.long ** 0.5, p.long ** -0.3))
        for a in (0.7, 2.4, 4.3):
            d = V((math.cos(a), 0, math.sin(a)))
            Objet.tube(magie, [V((0, -ep - 0.03, R)), V((0, -ep - 0.04, R)) + d * 0.35 + V((0.05, 0, 0)),
                               V((0, -ep - 0.02, R)) + d * 0.68], effile(0.035), 4)
        for x, z in ((-0.55, R * 1.75), (0.6, 0.35)):
            Objet.cristal(magie, (x, -0.1, z), (x, -0.4, z - R), 0.09, 0.4, 6)


@veg("ecorce")
def ecorce(o, p):
    ec = o.bm("ecorce", p.c[0], p.fini or "mat", False)
    dedans = o.bm("liber", p.c[2], "satin", False)
    cr = o.bm("crevasses", p.c[1], "mat", False)
    li = o.bm("lichen", ton(p.c[2], 1.35), feu(p, "mat"), False)

    def morceau(c, H, R, ouv, rot=(0, 0, 0), crev=4):
        n, m = 7, 7
        jit = [[p.u(0.92, 1.1) for _ in range(m + 1)] for _ in range(n + 1)]
        dh = [p.u(-0.12, 0.08) for _ in range(m + 1)]
        db = [p.u(-0.06, 0.1) for _ in range(m + 1)]

        def pt(i, j, k):
            a = -math.pi / 2 + ouv * (j / m - 0.5)
            z = H * i / n + (dh[j] if i == n else db[j] if i == 0 else 0)
            r = R * k * (jit[i][j] if k >= 1 else 1)
            return V((math.cos(a) * r, math.sin(a) * r + R, z))
        ep = 1 - 0.2 * p.epais
        ex = [[pt(i, j, 1) for j in range(m + 1)] for i in range(n + 1)]
        it = [[pt(i, j, ep) for j in range(m + 1)] for i in range(n + 1)]
        vs = grille(ec, ex) + grille(dedans, it)
        bord = [(i, 0) for i in range(n)] + [(n, j) for j in range(m)] + [(i, m) for i in range(n, 0, -1)] + [(0, j) for j in range(m, -1, -1)]
        vs += grille(dedans, [[ex[i][j] for i, j in bord], [it[i][j] for i, j in bord]])
        for k in range(crev):
            j = p.u(0.3, m - 0.3)
            a = -math.pi / 2 + ouv * (j / m - 0.5)
            z0 = p.u(0, 0.45) * H
            vs += Objet.tube(cr, [V((math.cos(a + d) * R * 1.07, math.sin(a + d) * R * 1.07 + R, z0 + H * s))
                                  for s, d in ((0, 0), (0.18, p.u(-0.1, 0.1)), (0.36, 0), (0.5, p.u(-0.1, 0.1)))],
                             lambda t: 0.035 if 0 < t < 1 else 0, 4)
        Objet.transformer(vs, c, rot)

    def taches(n, pos):
        for _ in range(n):
            q = pos()
            rond(li, q, (p.u(0.07, 0.13), 0.035, p.u(0.05, 0.1)), 7, 4)

    H = 1.6 * p.long
    if p.variante == 1:
        morceau((0, -0.3, 0), H, 0.6, 2.5, (0, 0.14, 0.25), entre(p, 4, 9))
        taches(entre(p, 2, 6), lambda: V((p.u(-0.35, 0.3), -0.34, p.u(0.2, H - 0.2))))
    elif p.variante == 2:
        for k, (x, a) in enumerate(((-0.45, -0.28), (0.02, 0.04), (0.46, 0.33))):
            morceau((x, 0.12 * (1 - k), 0), H * (1, 1.12, 0.86)[k], 0.3, 2.1, (0, a, 0), entre(p, 2, 4))
        taches(entre(p, 2, 4), lambda: V((p.u(-0.1, 0.15), -0.14, p.u(0.2, H))))
    elif p.variante == 3:
        L = H * 1.05
        tours, n = 2.1, 26
        sec = []
        for i in range(n + 1):
            a = i / n * tours * TAU
            r = 0.14 + 0.32 * i / n
            sec.append((math.cos(a + 1.2) * r, math.sin(a + 1.2) * r))
        ep = 0.055 * p.epais
        vs = []
        for bm_, k in ((ec, 1.0), (dedans, 1 - ep * 2)):
            vs += grille(bm_, [[V((x, y * k, z * k + 0.5)) for y, z in sec] for x in (-L / 2, 0, L / 2)])
        for x in (-L / 2, L / 2):
            vs += Objet.tube(dedans, [V((x, y, z + 0.5)) for y, z in sec], ep * 0.8, 4)
        c = o.bm("crevasses", p.c[1])
        for x in (-L * 0.22, L * 0.22):
            vs += tore(c, (x, 0, 0.5), 0.47, 0.035, (1, 0, 0), 16, 4)
        for _ in range(entre(p, 3, 8)):
            x, a = p.u(-0.45, 0.4) * L, p.u(2.0, 3.9)
            vs += Objet.tube(c, [(x, math.cos(a) * 0.45, 0.5 + math.sin(a) * 0.45), (x + 0.3, math.cos(a) * 0.45, 0.5 + math.sin(a) * 0.45)],
                             lambda t: 0.022, 4)
        vs += rond(li, (L * 0.35, -0.3, 0.85), (0.12, 0.1, 0.07), 7, 4)
        Objet.transformer(vs, (0, 0, 0), (0, -0.12, -0.75))
    else:
        morceau((0, 0, 0), H, 1.25, 0.85, (-0.12, -0.08, 0.1), entre(p, 6, 12))
        morceau((0.32, -0.38, 0), H * 0.45, 0.6, 1.3, (-0.3, 0.55, 0.3), 2)
        taches(entre(p, 4, 9), lambda: V((p.u(-0.4, 0.4), -0.08, p.u(0.6, H - 0.1))))


@veg("racine")
def racine(o, p):
    e = p.epais
    corps = o.bm("racine", p.c[0], p.fini or "mat")
    rad = o.bm("radicelles", ton(p.c[0], 0.75), "mat")
    pli = o.bm("plis", p.c[1], "mat")
    pousse = o.bm("pousse", ton(p.c[2], 1.0), feu(p, "satin"))

    def poil(a, d, r, l):
        a, d = V(a), V(d).normalized()
        m = a + d * l * 0.55 + V((p.u(-0.15, 0.15), p.u(-0.1, 0.1), p.u(-0.1, 0.15)))
        Objet.tube(rad, bez(a, m, a + d * l + V((0, 0, -l * 0.3)), 3), effile(r), 4)

    if p.variante == 1:
        H = 1.6 * p.long
        tronc = lisser([(0, 0, H), (0.06, 0, H * 0.7), (-0.05, 0, H * 0.42)], 4)
        Objet.tube(corps, tronc, lambda t: e * (0.2 + 0.07 * math.sin(math.pi * t)) * (1 - 0.15 * t), 10)
        for dx, dz in ((-0.45, 0), (0.42, 0.08), (0.02, -0.05)):
            br = lisser([tronc[-3], (dx * 0.55, -0.02, H * 0.25), (dx, -0.05, dz + 0.02)], 4)
            Objet.tube(corps, br, effile(0.17 * e, 0.012), 7)
            for _ in range(entre(p, 1, 3)):
                poil(br[p.rng.randrange(3, 7)], (p.u(-1, 1), p.u(-0.6, 0.3), -0.3), 0.04, p.u(0.25, 0.45))
        for z in (0.9, 0.78, 0.66, 0.55)[:entre(p, 2, 4)]:
            tore(pli, (0.02, 0, H * z), 0.23 * e, 0.018, (p.u(-0.2, 0.2), 0, 1), 12, 3)
        for k in (-1, 0, 1):
            feuille_simple(pousse, (0, 0, H), (k * 0.3, -0.05, H + 0.34 - abs(k) * 0.1), 0.09)
    elif p.variante == 2:
        L = 1.7 * p.long
        for k, (z0, ph) in enumerate(((0.45, 0), (0.6, 2.2), (0.3, 4.1))):
            pts = [(-L / 2 + L * i / 4, math.sin(i * 1.7 + ph) * 0.24, z0 + math.cos(i * 2.1 + ph) * 0.27 * (i > 0)) for i in range(5)]
            c = lisser(pts, 4)
            Objet.tube(corps, c, effile(0.19 * e * (1 - k * 0.2), 0.015), 8)
            for _ in range(entre(p, 1, 4)):
                poil(c[p.rng.randrange(2, 14)], (p.u(-0.5, 1), p.u(-1, 0.4), p.u(-1, 1)), 0.035, p.u(0.2, 0.45))
        for q in ((-L * 0.36, -0.08, 0.5), (-L * 0.15, 0, 0.6)):
            rond(pli, q, 0.15 * e, 8, 5)
        feuille_simple(pousse, (-L * 0.34, -0.1, 0.62), (-L * 0.36, -0.2, 1.1), 0.12)
    elif p.variante == 3:
        H = 1.7 * p.long
        for i in range(entre(p, 3, 6)):
            x = (i / (entre(p, 3, 6) - 1) - 0.5) * 0.9
            y = (i % 2) * 0.12 - 0.06
            c = lisser([(x * 0.45, y, H), (x * 0.18, y, H * 0.62), (x * 0.55, y, H * 0.32), (x * 1.1, y, p.u(0, 0.2))], 3)
            Objet.tube(corps, c, effile(0.11 * e, 0.012), 6)
            poil(c[7], (x, -0.3, -0.4), 0.03, 0.3)
            rond(pli, c[0], 0.11 * e, 7, 4)
        noeud(o.bm("plis", p.c[1]), (0, 0, H * 0.64), 0.2 + 0.08 * e, (1.1, 0.8), ep=0.04)
        feuille_simple(pousse, (0.02, -0.1, H * 0.95), (0.38, -0.2, H * 1.12), 0.1)
    else:
        R = 0.42 * e
        H = 0.75 * p.long
        vs = Objet.boule(corps, (0, 0, H), (R, R * 0.9, R * 1.2), 0.18, 2, p.u(0, 9))
        for i in range(entre(p, 4, 6)):
            a = i / entre(p, 4, 6) * TAU
            d = V((math.cos(a), math.sin(a) * 0.7, 0))
            c = lisser([V((0, 0, H * 0.8)) + d * R * 0.4, d * (R + 0.2) + V((0, 0, H * 0.45)), d * (R + 0.5) + V((0, 0, 0.04))], 4)
            Objet.tube(corps, c, effile(0.15 * e, 0.01), 6)
            poil(c[6], (d.x, d.y, -0.2), 0.03, 0.3)
        for z, a in ((H + R * 0.25, 0.12), (H - R * 0.3, -0.1)):
            tore(pli, (0, 0, z), R * 0.95, 0.028, (a, 0, 1), 16, 4)
        for s in (-1, 1):
            Objet.tube(pli, bez((s * 0.2, -R * 0.93, H + 0.12), (s * 0.12, -R, H + 0.05), (s * 0.05, -R * 0.95, H + 0.1), 4), 0.028, 5)
        for k in range(-2, 3):
            b = (k * 0.3, -0.05 + abs(k) * 0.06, H + R + 0.62 - abs(k) * 0.14)
            feuille_simple(pousse, (0, 0, H + R * 0.95), b, 0.13, 0.12)


@veg("branche")
def branche(o, p):
    e = p.epais
    bois = o.bm("bois", p.c[0], p.fini or "mat")
    fe = o.bm("feuilles", vert(p, 0.3), "satin", False)
    coupe = o.bm("coupe", ton(p.c[2], 1.25), "mat")
    fl = o.bm("bourgeons", p.c[2], feu(p, "satin"))
    L = 1.7 * p.long

    def tige(pts, r0, r1=0.015):
        c = lisser(pts, 4)
        Objet.tube(bois, c, effile(r0 * e, r1), 7)
        return c

    def bout(c, r):
        d = (c[0] - c[1]).normalized()
        Objet.tube(coupe, [c[0], c[0] + d * 0.03], r * e * 0.92, 8)

    if p.variante == 1:
        c = tige([(-L * 0.45, 0, 0.1), (-L * 0.12, 0, 0.42), (L * 0.15, 0, 0.55), (L * 0.45, 0, 0.95)], 0.12)
        bout(c, 0.12)
        c2 = tige([c[5], (-0.05, -0.05, 0.95), (-0.22, -0.08, 1.3)], 0.07)
        c3 = tige([c[9], (0.55, -0.08, 0.45), (0.78, -0.12, 0.2)], 0.055)
        pts = [c[-1], c[-4], c2[-1], c2[-4], c2[4], c3[-1], c3[-4], c[10]]
        for i, a in enumerate(pts[:entre(p, 5, 8)]):
            s = -1 if i % 2 else 1
            feuille_simple(fe, a, a + V((s * p.u(0.25, 0.45), -0.1, p.u(0.3, 0.55))), 0.13)
    elif p.variante == 2:
        c = tige([(0, 0, 0), (0.07, 0, L * 0.3), (-0.08, 0, L * 0.55), (0.05, 0, L * 0.95)], 0.15)
        bout(c, 0.15)
        for i, (k, dx) in enumerate(((3, -0.6), (6, 0.62), (8, -0.45), (10, 0.35))):
            a = c[k]
            r = tige([a, a + V((dx * 0.55, -0.05, 0.14)), a + V((dx, -0.1, 0.5))], 0.075 - i * 0.008, 0.008)
            for _ in range(entre(p, 1, 3)):
                q = r[p.rng.randrange(3, 7)]
                Objet.tube(bois, [q, q + V((p.u(-0.2, 0.2), p.u(-0.15, 0), p.u(0.1, 0.28)))], effile(0.028), 5)
            grain(fl, r[-1], (dx, 0, 1), 0.035, 0.07)
        feuille_simple(fe, c[5], c[5] + V((0.34, -0.2, -0.12)), 0.11)
        tore(coupe, c[2], 0.13 * e, 0.025, (0, 0.2, 1), 12, 4)
    elif p.variante == 3:
        c = tige([(-L * 0.45, 0, 0.55), (-L * 0.1, 0, 0.45), (L * 0.18, 0, 0.72), (L * 0.46, 0, 0.62)], 0.1)
        bout(c, 0.1)
        c2 = tige([c[6], (0.02, -0.04, 0.9), (-0.14, -0.08, 1.08)], 0.05)
        coeur = o.bm("coupe", ton(p.c[2], 1.25))
        for i, a in enumerate((c[5], c[-1], c2[-1], c[10], c2[4], c[2])[:entre(p, 3, 6)]):
            q = a + V((0, -0.12, 0.05))
            for k in range(5):
                an = k / 5 * TAU + i
                feuille_simple(fl, q, q + V((math.cos(an) * 0.22, -0.02, math.sin(an) * 0.22)), 0.085, 0.2, (0, -1, 0.2), 4)
            rond(coeur, q + V((0, -0.05, 0)), 0.055, 6, 4)
        for a in (c[3], c[8], c2[6]):
            feuille_simple(fe, a, a + V((0.18, -0.08, -0.3)), 0.11)
    else:
        H = 1.7 * p.long
        for i in range(entre(p, 4, 7)):
            x = (i / (entre(p, 4, 7) - 1) - 0.5)
            y = (i % 3) * 0.1 - 0.1
            c = tige([(x * 0.55, y, p.u(0, 0.12)), (x * 0.28, y, H * 0.45), (x * 0.95, y, H * p.u(0.88, 1.05))], 0.075, 0.035)
            bout(c, 0.075)
            Objet.tube(bois, [c[5], c[5] + V((x * 0.4 + p.u(-0.1, 0.1), -0.05, 0.3))], effile(0.035 * e), 5)
            if i % 2 == 0:
                feuille_simple(fe, c[-1], c[-1] + V((x * 0.3, -0.1, 0.24)), 0.1)
            grain(fl, c[-1] + V((0, -0.03, 0)), (x, 0, 1), 0.045, 0.085)
        noeud(coupe, (0, 0, H * 0.45), 0.2 + 0.06 * e, (1.15, 0.75), ep=0.038)


# ---------------------------------------------------------------- herbes, fleurs, champignons

@veg("herbe_bouquet")
def herbe_bouquet(o, p):
    brin = o.bm("brins", p.c[0], p.fini or "satin", False)
    tige = o.bm("tiges", vert(p, 0.45), "mat")
    lien = o.bm("lien", p.c[1], "mat")
    acc = o.bm("sommites", p.c[2], feu(p, "satin"), False)
    H, e = 1.7 * p.long, p.epais
    zl = H * 0.3

    def pied(x, y):
        Objet.tube(tige, [(x * 0.3, y * 0.5, zl + 0.05), (x * 0.45, y * 0.8, zl * 0.45), (x * 0.75, y, p.u(0, 0.08))], 0.028 * e, 5)

    if p.variante == 1:
        n = entre(p, 9, 17)
        for i in range(n):
            x = i / (n - 1) - 0.5
            y = p.u(-0.12, 0.12)
            h = H * p.u(0.72, 1.05) * (1 - abs(x) * 0.25)
            lame(brin if i % 4 else acc, lisser([(x * 0.2, y, zl * 0.8), (x * 0.45, y, h * 0.66), (x * 1.3 + p.u(-0.1, 0.1), y - 0.08, h)], 3),
                 lambda t: 0.07 * e * (1 - t ** 3), (x * 0.4, -1, 0.3))
        for i in range(6):
            pied((i - 2.5) * 0.14, p.u(-0.08, 0.08))
    elif p.variante == 2:
        n = entre(p, 4, 5)
        for i in range(n):
            x = i / (n - 1) - 0.5
            y = (i % 2) * 0.16 - 0.08
            h = H * (0.98 - abs(x) * 0.4) * p.u(0.9, 1.05)
            c = lisser([(x * 0.15, y, zl * 0.8), (x * 0.4, y, h * 0.65), (x * 0.95, y, h)], 4)
            Objet.tube(tige, c, 0.025 * e, 5)
            pied(x, y)
            for k in (4, 6):
                for s in (-1, 1):
                    feuille_simple(brin, c[k], c[k] + V((s * 0.26, -0.08, 0.1)), 0.12 * e, 0.1, n=3)
            feuille_simple(brin, c[-1], c[-1] + V((x * 0.15, -0.08, 0.26)), 0.12 * e, 0.1, n=3)
            rond(acc, c[-1] + V((0, -0.08, 0.03)), 0.05, 6, 4)
    elif p.variante == 3:
        n = entre(p, 5, 6)
        for i in range(n):
            x = i / (n - 1) - 0.5
            y = (i % 2) * 0.14 - 0.07
            h = H * (1 - abs(x) * 0.3) * p.u(0.9, 1.06)
            c = lisser([(x * 0.15, y, zl * 0.8), (x * 0.45, y, h * 0.55), (x * 1.0, y, h * 0.72), (x * 1.3, y, h)], 3)
            Objet.tube(tige, c, 0.022 * e, 4)
            pied(x, y)
            d = (c[-1] - c[-4]).normalized()
            for k in range(7):
                q = c[-4] + d * k * 0.08
                a = k * 2.4
                grain(acc, q + V((math.cos(a) * 0.05 * e, math.sin(a) * 0.05 * e, 0)), d, 0.05 * e, 0.075)
            feuille_simple(brin, c[2], c[2] + V((x * 0.9 + 0.1, -0.1, 0.4)), 0.05 * e, n=4)
    else:
        n = entre(p, 4, 5)
        for i in range(n):
            x = i / (n - 1) - 0.5
            y = (i % 2) * 0.16 - 0.08
            h = H * (0.95 - abs(x) * 0.25)
            s = 1 if x >= 0 else -1
            pts = [V((x * 0.15, y, zl * 0.8)), V((x * 0.45, y, h * 0.6)), V((x * 0.95, y, h * 0.92))]
            cx, cz = x * 0.95 + s * 0.16, h * 0.9
            pts += [V((cx - s * math.cos(a) * r, y, cz + math.sin(a) * r)) for a, r in
                    ((1.6, 0.17), (2.6, 0.14), (3.8, 0.1), (5.0, 0.07))]
            c = lisser(pts, 2)
            Objet.tube(brin, c, effile(0.09 * e, 0.02), 5)
            pied(x, y)
            rond(acc, c[-1], 0.055, 6, 3)
            for k in (3, 4, 5):
                feuille_simple(brin, c[k], c[k] + V((-s * 0.2, -0.08, 0.1)), 0.06 * e, n=3)
    noeud(lien, (0, 0, zl), 0.13 + 0.05 * e, (1.2, 0.8), ep=0.04)


@veg("fleur")
def fleur(o, p):
    pet = o.bm("petales", p.c[0], feu(p, p.fini or "satin"), False)
    tige = o.bm("tige", vert(p, 0.65), "mat")
    coeur = o.bm("coeur", p.c[2], feu(p, "satin"), False)
    fe = o.bm("feuilles", vert(p, 0.4), "satin", False)
    H, e = 1.5 * p.long, p.epais

    def couronne(c, n, l, w, releve, phase=0.0, axe=(0, -0.65, 0.76)):
        a = V(axe).normalized()
        u = a.orthogonal().normalized()
        w_ = a.cross(u)
        for k in range(n):
            an = k / n * TAU + phase
            d = u * math.cos(an) + w_ * math.sin(an)
            q = V(c)
            lame(pet, bez(q + d * 0.05, q + d * l * 0.6 + a * releve * 0.25, q + d * l * (1 - releve * 0.35) + a * releve * l, 5),
                 lambda t: w * math.sin(math.pi * min(1, t * 0.82 + 0.1)) ** 0.7 if t < 1 else 0, a, 0.03)

    if p.variante == 1:
        c = lisser([(0.08, 0, 0), (-0.1, 0, H * 0.5), (0, 0, H)], 4)
        Objet.tube(tige, c, 0.055 * e, 6)
        t = V((0, -0.06, H + 0.05))
        n = entre(p, 8, 14)
        couronne(t, n, 0.56, 0.54 / n * 2.1 * e ** 0.5, 0.15)
        a = V((0, -0.65, 0.76)).normalized()
        Objet.transformer(rond(coeur, (0, 0, 0), (0.19, 0.19, 0.12), 10, 5), t + a * 0.05, (0.7, 0, 0))
        for k in range(entre(p, 5, 12)):
            r = 0.14 * math.sqrt((k + 0.5) / 12)
            an = k * 2.4
            grain(coeur, t + a * 0.17 + V((math.cos(an) * r, math.sin(an) * r * 0.76, math.sin(an) * r * 0.65)), a, 0.035, 0.04)
        for k, s in ((4, -1), (7, 1)):
            feuille_simple(fe, c[k], c[k] + V((s * 0.55, -0.15, 0.2)), 0.15 * e)
    elif p.variante == 2:
        c = lisser([(-0.05, 0, 0), (0.08, 0, H * 0.45), (0, 0, H * 0.82)], 4)
        Objet.tube(tige, c, 0.06 * e, 6)
        t = V((0, 0, H * 0.82))
        R = 0.33 * e
        for k in range(6):
            an = k / 6 * TAU + 0.3
            d = V((math.cos(an), math.sin(an), 0))
            h = 0.68 if k % 2 else 0.6
            ex = 1.0 if k % 2 else 1.12
            lame(pet, lisser([t, t + d * R * ex + V((0, 0, 0.16)), t + d * R * ex * 1.02 + V((0, 0, 0.4)), t + d * R * 0.78 * ex + V((0, 0, h))], 3),
                 lambda u: 0 if u >= 1 else R * 0.62 * math.sin(math.pi * min(1, u * 0.8 + 0.12)) ** 0.6, d, 0.04)
        for k in range(3):
            q = t + V((math.cos(k * 2.1) * 0.1, math.sin(k * 2.1) * 0.1, 0.62))
            Objet.tube(coeur, [t, q], 0.022, 4)
            rond(coeur, q, 0.055, 6, 4)
        for s in (-1, 1):
            lame(fe, lisser([(0, 0, 0.05), (s * 0.3, -0.1, H * 0.3), (s * 0.38, -0.12, H * (0.66 if s > 0 else 0.52))], 3),
                 lambda u: 0.13 * e * math.sin(math.pi * min(1, u * 0.85 + 0.1)) if u < 1 else 0, (s * 0.3, -1, 0.3))
    elif p.variante == 3:
        c = lisser([(-0.45, 0, 0), (-0.4, 0, H * 0.65), (-0.1, 0, H), (0.35, 0, H * 0.95), (0.62, 0, H * 0.7)], 5)
        Objet.tube(tige, c, effile(0.06 * e, 0.02), 6)
        n = entre(p, 3, 5)
        for i in range(n):
            q = c[int(len(c) - 1 - i * (10 / max(1, n - 1)))]
            b = q + V((0, -0.1, -0.2))
            Objet.tube(tige, bez(q, q + V((0, -0.14, 0.03)), b, 4), 0.02, 4)
            k = (1.0 - (n - 1 - i) * 0.04) * (0.8 + 0.2 * e)
            prof = [(0, -0.01), (0.09, -0.03), (0.15, -0.12), (0.18, -0.26), (0.26, -0.38)]
            vs = Objet.tour(pet, [(r * k, z * k) for r, z in prof] + [(0.2 * k, -0.33 * k), (0.12 * k, -0.2 * k), (0, -0.16 * k)], 10, b)
            for v in vs:
                if v.co.z < b.z - 0.34 * k:
                    an = math.atan2(v.co.y - b.y, v.co.x - b.x)
                    v.co.z -= 0.07 * k * (math.cos(an * 5) > 0)
            Objet.tube(coeur, [b + V((0, 0, -0.2)), b + V((0, -0.02, -0.46 * k))], 0.022, 4)
            rond(coeur, b + V((0, -0.02, -0.48 * k)), 0.055, 6, 4)
        for s, x in ((-1, -0.85), (1, 0.1)):
            feuille_simple(fe, (-0.43, -0.03, 0.05), (x, -0.2, H * 0.55), 0.14 * e)
    else:
        t = V((0, 0, 0.42 * p.long))
        for k, (n, l, rel) in enumerate(((7, 0.78, 0.18), (6, 0.6, 0.55), (5, 0.42, 1.0))[:3]):
            couronne(t + V((0, 0, k * 0.08)), n, l * p.long ** 0.3, l * 2.3 / n * e ** 0.5, rel, k * 0.45, (0, -0.15, 1))
        for k in range(entre(p, 4, 9)):
            an = k * 2.4
            r = 0.035 * k ** 0.5
            q = t + V((math.cos(an) * r, math.sin(an) * r, 0.42))
            Objet.tube(coeur, [t + V((0, 0, 0.15)), q], 0.02, 4)
            rond(coeur, q, 0.05, 6, 4)
        for k in range(4):
            an = k * 1.7 + 0.5
            feuille_simple(fe, t + V((0, 0, -0.08)), t + V((math.cos(an) * 1.0, math.sin(an) * 0.9, -0.3)), 0.25, 0.08, (0, 0, 1))
        Objet.tube(tige, [(0.06, 0.02, 0), (0, 0, t.z)], 0.1 * e, 8)


def chapeau(bm, c, R, H, rot=(0, 0, 0), cotes=12, onde=0.0):
    prof = [(R * 0.25, -H * 0.02), (R * 0.93, -H * 0.06), (R, H * 0.12), (R * 0.82, H * 0.55), (R * 0.45, H * 0.9), (0, H)]
    vs = Objet.tour(bm, prof, cotes)
    if onde:
        for v in vs:
            if v.co.xy.length > R * 0.5:
                v.co.z += math.sin(math.atan2(v.co.y, v.co.x) * 4) * onde * R
    Objet.transformer(vs, c, rot)
    return vs


@veg("champignon")
def champignon(o, p):
    cap = o.bm("chapeau", p.c[0], p.fini or ("brillant" if p.variante == 1 else "satin"), p.variante == 1)
    pied = o.bm("pied", ton(mel(p.c[2], (232, 220, 196), 0.6), 1.0), "satin")
    lam = o.bm("lamelles", p.c[1], "mat", False)
    pts = o.bm("points", ton(p.c[2], 1.2), feu(p, "satin"), False)
    e, L = p.epais, p.long

    if p.variante == 1:
        for x, y, h, R, inc in ((-0.1, 0.05, 1.05, 0.55, 0.12), (0.55, -0.2, 0.55, 0.32, 0.35), (-0.6, -0.15, 0.42, 0.24, -0.4)):
            h, R = h * L, R * (0.75 + 0.25 * e)
            top = V((x + inc * h * 0.5, y, h))
            Objet.tube(pied, lisser([(x, y, 0), (x + inc * h * 0.15, y, h * 0.5), top], 3),
                       lambda t: R * 0.3 * e * (1.5 - 1.4 * t if t < 0.4 else 0.94), 9)
            rot = (0.28, inc * 0.7, 0)
            chapeau(cap, top, R, R * 0.85, rot)
            d = Matrix.Rotation(rot[1], 3, "Y") @ Matrix.Rotation(rot[0], 3, "X")
            Objet.transformer(Objet.tour(lam, [(R * 0.22, -R * 0.2), (R * 0.9, -R * 0.075)], 12), top, rot)
            tore(pied, (x + inc * h * 0.3, y, h * 0.62), R * 0.3 * e, R * 0.06, (0, 0, 1), 10, 4)
            for k in range(entre(p, 4, 9)):
                a, b = k * 2.4 + p.u(0, 0.5), p.u(0.15, 0.95)
                prof = ((R, R * 0.1), (R * 0.82, R * 0.47), (R * 0.45, R * 0.77), (0, R * 0.85))
                i = min(2, int(b * 3))
                f = b * 3 - i
                r0, z0 = prof[i]
                r1, z1 = prof[i + 1]
                q = V(((r0 + (r1 - r0) * f) * math.cos(a), (r0 + (r1 - r0) * f) * math.sin(a), z0 + (z1 - z0) * f))
                rond(pts, top + d @ q, R * p.u(0.07, 0.12), 6, 3)
    elif p.variante == 2:
        for x, y, h, R, inc in ((-0.2, 0, 1.15, 0.55, -0.18), (0.48, -0.18, 0.78, 0.4, 0.4), (0.12, -0.45, 0.45, 0.25, 0.1)):
            h, R = h * L, R * (0.8 + 0.2 * e)
            top = V((x + inc * h * 0.5, y, h))
            prof = [(R * 0.2 * e, -h), (R * 0.24 * e, -h * 0.6), (R * 0.4, -h * 0.3), (R * 0.75, -h * 0.12), (R, 0.0), (R * 0.9, 0.05),
                    (R * 0.55, -0.02), (0, -0.09)]
            vs = Objet.tour(cap, prof, 14, (0, 0, 0))
            for v in vs:
                k = max(0, v.co.z / h + 0.25) * 4
                a = math.atan2(v.co.y, v.co.x)
                v.co.x *= 1 + 0.13 * math.sin(a * 4 + x) * k
                v.co.y *= 1 + 0.13 * math.sin(a * 4 + x) * k
                v.co.z += 0.1 * R * math.cos(a * 5) * k
                v.co.x += inc * h * 0.5 * (v.co.z / h)
            Objet.transformer(vs, top)
            for k in range(entre(p, 7, 12)):
                a = k / entre(p, 7, 12) * TAU
                d = V((math.cos(a), math.sin(a), 0))
                Objet.tube(lam, [top + d * R * 0.8 + V((0, 0, -h * 0.09)), top + d * R * 0.45 + V((-inc * h * 0.12, 0, -h * 0.26)),
                                 top + d * R * 0.22 * e + V((-inc * h * 0.3, 0, -h * 0.55))], effile(0.03, 0.008), 4)
            for k in range(entre(p, 1, 3)):
                rond(pts, top + V((p.u(-0.4, 0.4) * R, p.u(-0.4, 0.2) * R, 0.02)), R * 0.09, 6, 3)
        Objet.boule(pied, (0.05, -0.1, 0), (0.62, 0.45, 0.12), 0.25, 1)
    elif p.variante == 3:
        for x, y, h, R, inc in ((-0.18, 0, 1.0, 0.36, -0.1), (0.42, -0.22, 0.66, 0.25, 0.3)):
            H, R = h * L, R * (0.7 + 0.3 * e)
            z = H * 0.55
            Objet.tube(pied, [(x, y, 0), (x + inc * 0.2, y, z + 0.1)], lambda t: R * (0.62 - 0.2 * t), 10)
            prof = [(R * 0.7, 0), (R, H * 0.14), (R * 0.92, H * 0.36), (R * 0.62, H * 0.6), (R * 0.28, H * 0.77), (0, H * 0.84)]
            vs = Objet.tour(cap, prof, 14)
            for i, v in enumerate(vs):
                if v.co.xy.length > 0.01:
                    a = math.atan2(v.co.y, v.co.x)
                    k = 1 + 0.07 * math.sin(a * 7 + v.co.z * 17)
                    v.co.x *= k
                    v.co.y *= k
            Objet.transformer(vs, (x + inc * 0.22, y, z), (0, inc * 0.6, 0))
            tore(lam, (x + inc * 0.22, y, z + 0.02), R * 0.7, 0.04, (0, 0, 1), 14, 4)
            rows = entre(p, 4, 6)
            for k in range(rows * 4):
                j = k // 4
                a = -math.pi / 2 + (k % 4 - 1.5) * 0.62 + (j % 2) * 0.3
                t = 0.14 + 0.5 * j / rows
                r = R * (1.02 - max(0, t - 0.3) * 1.25)
                m = Matrix.Rotation(inc * 0.6, 3, "Y")
                q = m @ V((math.cos(a) * r, math.sin(a) * r, t * H))
                grain(lam if k % 3 else pts, V((x + inc * 0.22, y, z)) + q, (0, 0, 1), R * 0.13, H * 0.06)
        Objet.boule(pied, (0.05, -0.08, 0), (0.55, 0.42, 0.1), 0.25, 1)
    else:
        H = 1.6 * L
        Objet.tube(lam, [(-0.45, 0.2, 0), (-0.5, 0.22, H * 0.5), (-0.42, 0.2, H)], lambda t: 0.3, 9)
        for k, (z, R, x) in enumerate(((0.72, 0.75, 0), (0.45, 0.55, 0.06), (0.2, 0.46, -0.08), (0.9, 0.4, 0.02))[:entre(p, 3, 4)]):
            z *= H
            R *= 0.75 + 0.25 * e
            n = 11
            arc = [-math.pi * 0.93 + math.pi * 1.05 * i / n for i in range(n + 1)]
            anneau = lambda rr, dz: [V((-0.35 + x + math.cos(a) * R * rr, 0.15 + math.sin(a) * R * rr * 0.85,
                                         z + dz + math.sin(i * 1.9 + k) * 0.035 * rr)) for i, a in enumerate(arc)]
            grille(cap, [anneau(0.05, 0.19 * e), anneau(0.55, 0.15 * e), anneau(0.9, 0.06 * e), anneau(1.02, 0)])
            grille(pts, [anneau(1.02, 0), anneau(0.94, -0.06 * e)])
            grille(lam, [anneau(0.94, -0.06 * e), anneau(0.1, -0.12 * e)])
            tore(pts, (-0.35 + x, 0.15, z + 0.14 * e), R * 0.6, 0.022, (0, 0, 1), 16, 3, (1, 0.85))
        for _ in range(entre(p, 2, 6)):
            rond(pied, (p.u(-0.7, -0.35), -0.1, p.u(0.05, 0.3) * H), (0.09, 0.05, 0.07), 6, 3)


@veg("mousse")
def mousse(o, p):
    mo = o.bm("mousse", p.c[0], p.fini or "mat", False)
    clair = o.bm("pointes", ton(p.c[0], 1.3), "mat", False)
    sup = o.bm("support", p.c[1], "mat", False)
    sp = o.bm("spores", p.c[2], feu(p, "satin"), False)
    e, L = p.epais, p.long

    def coussin(c, r, poils):
        Objet.boule(mo, c, r, 0.14, 2, p.u(0, 9), 4.0)
        for _ in range(poils):
            a, b = p.u(0, TAU), p.u(0.1, 1.3)
            d = V((math.cos(a) * math.cos(b), -abs(math.sin(a)) * math.cos(b), math.sin(b)))
            q = V(c) + V((d.x * r[0], d.y * r[1], d.z * r[2]))
            grain(clair, q, d, 0.04, 0.085)

    def sporo(q, h, x=0.0):
        t = V(q) + V((x, -0.05, h))
        Objet.tube(sup, [q, V(q).lerp(t, 0.5) + V((x * 0.3, 0, 0)), t], 0.015, 3)
        grain(sp, t, (x, 0, 1), 0.045, 0.085)

    if p.variante == 1:
        Objet.boule(sup, (0, 0.05, 0.16 * L), (0.82 * L, 0.55, 0.34), 0.22, 2, p.u(0, 9))
        for c, r in (((-0.32, -0.05, 0.45), (0.42, 0.34, 0.3)), ((0.28, -0.1, 0.42), (0.34, 0.3, 0.24))):
            coussin((c[0] * L, c[1], c[2] * L ** 0.3), (r[0] * e, r[1] * e, r[2] * e), entre(p, 10, 26))
        for _ in range(entre(p, 3, 8)):
            sporo((p.u(-0.45, 0.45) * L, -0.15, 0.55), p.u(0.35, 0.6), p.u(-0.15, 0.15))
    elif p.variante == 2:
        H = 1.5 * L
        br = lisser([(-0.9, 0, H), (-0.3, 0, H + 0.1), (0.3, 0, H - 0.04), (0.9, 0, H + 0.08)], 4)
        Objet.tube(sup, br, 0.1, 7)
        n = entre(p, 6, 9)
        for i in range(n):
            x = -0.72 + 1.44 * i / (n - 1)
            l = H * p.u(0.45, 0.95)
            c = lisser([(x, -0.06, H), (x + p.u(-0.12, 0.12), -0.12, H - l * 0.5), (x + p.u(-0.15, 0.15), -0.1, H - l)], 3)
            Objet.tube(mo, c, lambda t: (0.095 if int(t * 6) % 2 == 0 else 0.05) * e if t < 1 else 0, 5)
            grain(clair, c[-1], (0, 0, 1), 0.05 * e, 0.11)
            Objet.boule(mo, (x, -0.02, H + 0.03), (0.16 * e, 0.15, 0.13 * e), 0.2, 1, i)
            if i % 2 == 0:
                rond(sp, c[3] + V((0, -0.09, 0)), 0.04, 6, 3)
    elif p.variante == 3:
        tronc = [V((-0.42, 0.18, 0)), V((-0.08, 0.18, 0.6 * L)), V((0.1, 0.18, 1.0 * L)), V((0.42, 0.18, 1.55 * L))]
        Objet.bruit(Objet.tube(sup, lisser(tronc, 2), 0.34, 10), 0.05, 3)
        Objet.tube(sup, [tronc[1], (-0.55, 0.1, 1.0 * L), (-0.62, 0.05, 1.3 * L)], effile(0.14, 0.08), 7)
        tore(clair, (0.43, 0.18, 1.56 * L), 0.18, 0.04, (0.3, -0.1, 1), 10, 4)
        for x, z, r in ((-0.28, 0.35, 0.34), (0.0, 0.75, 0.3), (0.16, 1.1, 0.24), (0.05, 0.3, 0.2)):
            coussin((x, -0.14, z * L), (r * e, 0.18 * e, r * 0.8), entre(p, 5, 13))
        for _ in range(entre(p, 3, 7)):
            sporo((p.u(-0.3, 0.25), -0.3, p.u(0.4, 1.0) * L), p.u(0.2, 0.4), p.u(-0.3, 0.3))
    else:
        R = 0.6
        rz = R * L ** 0.6
        coussin((0, 0, rz), (R * (0.7 + 0.3 * e), R * 0.9, rz), entre(p, 45, 90))
        for k in range(entre(p, 5, 9)):
            a = k / entre(p, 5, 9) * 3.6 - 0.2
            q = (math.cos(a) * R * 0.6, -0.2, rz + math.sin(a) * rz * 0.8)
            sporo(q, p.u(0.3, 0.45), math.cos(a) * 0.3)
        for x in (-0.5, 0.48):
            feuille_simple(sup, (x * 0.6, -0.2, 0.08), (x * 1.9, -0.35, 0.18), 0.17, 0.1, (0, 0, 1))


# ---------------------------------------------------------------- graines, fruits, noix

@veg("graine")
def graine(o, p):
    peau = o.bm("graines", p.c[0], p.fini or "satin")
    ray = o.bm("raies", p.c[1], "mat")
    germe = o.bm("germe", vert(p, 0.6), "satin", False)
    acc = o.bm("eclat", p.c[2], feu(p, "satin"), False)
    e, L = p.epais, p.long

    def amande(c, r, l, rot, raies=3):
        prof = [(0, 0), (r * 0.62, l * 0.14), (r, l * 0.38), (r * 0.82, l * 0.66), (r * 0.38, l * 0.9), (0, l)]
        vs = Objet.tour(peau, prof, 10)
        for v in vs:
            v.co.y *= 0.62
        fil = []
        for k in range(raies):
            x = (k - (raies - 1) / 2) * 0.62
            fil += Objet.tube(ray, [(math.sin(x) * rr, -math.cos(x) * rr * 0.62, z) for rr, z in prof],
                              lambda t: r * 0.075 if 0 < t < 1 else 0, 4)
        Objet.transformer(vs + fil, c, rot)

    if p.variante == 1:
        n = entre(p, 4, 7)
        places = [(-0.45, -0.05, 0.02, -0.5), (0.45, -0.05, 0.02, 0.6), (0.0, 0.12, 0.2, 0.05), (-0.1, -0.35, 0.0, -1.45),
                  (0.32, -0.42, 0.0, 1.25), (-0.55, 0.2, 0.05, 0.3), (0.55, 0.22, 0.08, -0.25)]
        for i, (x, y, z, a) in enumerate(places[:n]):
            amande((x, y, z + (0.08 if abs(a) > 1 else 0)), 0.23 * e, 0.68 * L, (p.u(-0.25, 0.15), a, 0), entre(p, 2, 4))
        rond(acc, (0.05, -0.55, 0.1), 0.09, 8, 5)
    elif p.variante == 2:
        amande((0, 0, 0), 0.52 * e, 1.15 * L, (0, 0.08, 0), entre(p, 3, 5))
        t = V((0.09, 0, 1.13 * L))
        c = bez(t, t + V((0.02, 0, 0.35)), t + V((0.28, -0.05, 0.42)), 6)
        Objet.tube(germe, c, 0.055, 6)
        for d in ((-0.45, 0.2), (0.3, 0.32)):
            feuille_simple(germe, c[-1], c[-1] + V((d[0], -0.1, d[1])), 0.16)
        for k in (-1, 1):
            Objet.tube(acc, bez((0, -0.05, 0.08), (k * 0.25, -0.15, 0.02), (k * 0.5, -0.25, -0.12), 5), effile(0.04), 4)
    elif p.variante == 3:
        for s, z in ((-1, 0), (1, 0.06)):
            base_ = V((s * 0.12, 0, 0.9 * L))
            bout = V((s * 0.82, 0, z))
            d = bout - base_
            lame(acc, bez(base_, base_ + d * 0.5 + V((s * 0.3, -0.05, 0.22)), bout, 9),
                 lambda t: 0.3 * e * math.sin(math.pi * min(1, t * 0.85 + 0.02)) ** 0.6 if t < 1 else 0, (0, -1, 0.3), 0.03)
            for k in range(entre(p, 3, 6)):
                f = 0.25 + 0.6 * k / 6
                Objet.tube(ray, bez(base_ + V((s * 0.02, -0.06, 0)), base_ + d * f * 0.6 + V((s * 0.3, -0.08, 0.16)),
                                    base_ + d * (f + 0.14) + V((s * 0.04, -0.06, 0.02)), 5), effile(0.022), 3)
            rond(peau, base_ + V((0, -0.04, 0)), (0.2 * e, 0.16, 0.22), 10, 6)
        Objet.tube(germe, [(0, 0, 0.95 * L), (0.02, 0, 0.9 * L + 0.34), (0.14, 0, 0.9 * L + 0.48)], 0.045, 6)
    else:
        H = 1.25 * L
        for s in (-1, 1):
            vs = []
            f = lambda i, j, k: V((s * (math.sin(i / 8 * math.pi) * (0.34 + 0.08 * e) * math.cos((j / 6 - 0.5) * 2.6) * k + 0.04),
                                   math.sin((j / 6 - 0.5) * 2.6) * math.sin(i / 8 * math.pi) * 0.45 * k, H * i / 8))
            vs += grille(peau, [[f(i, j, 1) for j in range(7)] for i in range(9)])
            vs += grille(ray, [[f(i, j, 0.82) for j in range(7)] for i in range(9)])
            for j in (0, 6):
                vs += grille(acc, [[f(i, j, 1), f(i, j, 0.82)] for i in range(9)])
            Objet.transformer(vs, (s * 0.06, 0, 0), (0, s * 0.27, 0))
        for k in range(entre(p, 3, 6)):
            rond(acc, ((-1) ** k * 0.07, -0.05, H * (0.22 + 0.6 * k / 6)), 0.15, 8, 5)
        Objet.tube(germe, [(0, 0, 0.05), (0.02, 0, -0.14)], 0.05, 5)
        feuille_simple(germe, (0, 0, 0.02), (0.55, -0.2, 0.2), 0.13)


def tige_fruit(o, p, bm, base_, h=0.28, penche=0.12):
    b = V(base_)
    Objet.tube(bm, bez(b, b + V((0, 0, h * 0.7)), b + V((penche, 0, h)), 4), 0.038, 5)


@veg("baie")
def baie(o, p):
    peau = o.bm("baies", p.c[0], feu(p, p.fini or "brillant"))
    tige = o.bm("tige", vert(p, 0.5), "mat")
    fe = o.bm("feuilles", vert(p, 0.65), "satin", False)
    acc = o.bm("reflets", p.c[2], "satin", False)
    R = 0.24 * p.epais ** 0.7

    def une(c, r=R, etoile=True):
        rond(peau, c, (r, r, r * (0.85 + 0.25 * p.long)), 10, 7)
        if etoile:
            b = V(c) + V((0, -r * 0.55, -r * 0.62 * p.long))
            for k in range(5):
                a = k / 5 * TAU
                grain(acc, b + V((math.cos(a) * r * 0.2, -0.015, math.sin(a) * r * 0.2)), (math.cos(a), 0, math.sin(a)), r * 0.07, r * 0.17)

    H = 1.2 * p.long
    if p.variante == 1:
        n = entre(p, 5, 7)
        pos = [(0, -0.12, 0.25), (-0.36, -0.05, 0.42), (0.36, -0.02, 0.45), (-0.16, 0.05, 0.7), (0.2, 0.08, 0.72),
               (-0.02, -0.18, 0.62), (0.08, 0.05, 0.02)]
        nd = V((0.05, 0.05, H))
        for x, y, z in pos[:n]:
            c = V((x, y, z * p.long))
            une(c)
            Objet.tube(tige, bez(c + V((0, 0, R * 0.6)), c.lerp(nd, 0.5) + V((0, 0.05, 0.12)), nd, 4), 0.022, 4)
        Objet.tube(tige, [nd, nd + V((0.06, 0, 0.3))], 0.05, 6)
        for s in (-1, 1):
            feuille_simple(fe, nd + V((0, 0, 0.08)), nd + V((s * 0.65, -0.12, 0.12 + 0.08 * s)), 0.2, 0.1)
    elif p.variante == 2:
        nd = V((0.02, 0, H * 1.1))
        for x, y, z in ((-0.46, -0.05, 0.3), (0.42, -0.1, 0.38), (0.05, 0.14, 0.22))[:entre(p, 2, 3)]:
            c = V((x, y, z))
            une(c, R * 1.35)
            Objet.tube(tige, bez(c + V((0, 0, R)), V((x * 0.9, y, H * 0.85)), nd, 8), 0.03, 5)
        tore(tige, nd, 0.04, 0.025, (0, 1, 0), 8, 4)
        feuille_simple(fe, nd, nd + V((0.7, -0.15, -0.02)), 0.22, 0.14)
    elif p.variante == 3:
        for x, z, k, inc in ((-0.22, 0.45, 1.0, -0.3), (0.5, 0.18, 0.7, 0.5)):
            c = V((x, 0, z * p.long ** 0.5))
            r, h = 0.34 * p.epais ** 0.5 * k, 0.45 * p.long * k
            vs = []
            rangs = entre(p, 4, 5)
            for i in range(rangs):
                t = i / (rangs - 1)
                rr = r * math.sin(math.pi * (0.2 + 0.62 * t)) + 0.01
                m = max(4, int(rr / r * 7))
                for j in range(m):
                    a = j / m * TAU + i * 0.5
                    if math.sin(a) > 0.45:
                        continue
                    vs += rond(peau, (math.cos(a) * rr, math.sin(a) * rr, (t - 0.5) * h * 2), r * 0.31, 6, 3)
            vs += rond(peau, (0, 0, 0), (r * 0.85, r * 0.85, h), 8, 5)
            sep = []
            for j in range(5):
                a = j / 5 * TAU
                sep += lame(fe, bez((0, 0, h * 1.05), (math.cos(a) * r * 0.8, math.sin(a) * r * 0.8, h * 1.22),
                                    (math.cos(a) * r * 1.35, math.sin(a) * r * 1.35, h * 0.9), 4),
                            lambda t: r * 0.2 * (1 - t), (0, -0.3, 1), 0.02)
            Objet.transformer(vs + sep, c, (0, inc, 0))
            m_ = Matrix.Rotation(inc, 3, "Y")
            Objet.tube(tige, bez(c + m_ @ V((0, 0, h)), c + m_ @ V((0, 0, h + 0.3)), V((0.12, 0, 1.3 * p.long ** 0.7)), 5), 0.035, 5)
        rond(acc, (-0.36, -0.36, 0.62 * p.long ** 0.5), 0.045, 6, 4)
    else:
        br = lisser([(-0.85, 0, 0.3), (-0.3, 0, 0.62 * p.long), (0.25, 0, 0.7 * p.long), (0.85, 0, 1.15 * p.long)], 5)
        Objet.tube(tige, br, effile(0.07, 0.025), 6)
        n = entre(p, 6, 9)
        for i in range(n):
            q = br[1 + int(i * 13 / (n - 1))]
            s = -1 if i % 2 else 0.55
            c = q + V((p.u(-0.06, 0.06), -0.08, s * (R * 0.9 + 0.06)))
            une(c, R * p.u(0.68, 0.85), i % 2 == 1)
            Objet.tube(tige, [q, c], 0.02, 4)
        for k, s in ((2, 1), (7, 1), (11, -1), (15, 1)):
            feuille_simple(fe, br[k], br[k] + V((s * 0.18, 0.08, 0.45 * s)), 0.15, 0.1)


@veg("fruit_rond")
def fruit_rond(o, p):
    peau = o.bm("fruit", p.c[0], p.fini or "brillant")
    tige = o.bm("tige", (104, 74, 48), "mat")
    fe = o.bm("feuille", vert(p, 0.6), "satin", False)
    acc = o.bm("marques", p.c[2], feu(p, "satin"), False)
    R, H = 0.68 * p.epais ** 0.4, 1.2 * p.long ** 0.6

    def surface(prof, t, a, k=1.02):
        i = min(int(t * (len(prof) - 1)), len(prof) - 2)
        f = t * (len(prof) - 1) - i
        r = prof[i][0] + (prof[i + 1][0] - prof[i][0]) * f
        return V((r * math.cos(a) * k, r * math.sin(a) * k, prof[i][1] + (prof[i + 1][1] - prof[i][1]) * f))

    def taches(prof, n, a0=-2.7, a1=-0.9):
        for k in range(n):
            a, t = p.u(a0, a1), p.u(0.25, 0.8)
            grain(acc, surface(prof, t, a, 1.0), (p.u(-0.2, 0.2), 0, 1), 0.028, 0.045)

    if p.variante == 1:
        prof = [(0, H * 0.09), (R * 0.45, 0), (R * 0.85, H * 0.16), (R, H * 0.55), (R * 0.95, H * 0.8), (R * 0.68, H * 0.98),
                (R * 0.3, H), (0, H * 0.9)]
        Objet.tour(peau, prof, 16)
        tige_fruit(o, p, tige, (0, 0, H * 0.9), 0.42)
        feuille_simple(fe, (0.05, 0, H * 1.1), (0.7, -0.15, H * 1.28), 0.2, 0.14)
        taches(prof, entre(p, 3, 14))
        lame(acc, [surface(prof, t, -2.3 + 0.1 * t, 1.015) for t in (0.45, 0.55, 0.65, 0.75)], fuseau(0.06, 0.2, 0.2), (-0.7, -0.7, 0.2), 0.015)
    elif p.variante == 2:
        prof = [(0, 0.03), (R * 0.55, 0.02), (R * 0.95, H * 0.28), (R, H * 0.55), (R * 0.82, H * 0.86), (R * 0.4, H * 0.99), (0, H * 0.93)]
        vs = Objet.tour(peau, prof, 18)
        for v in vs:
            a = math.atan2(v.co.y, v.co.x)
            d = math.atan2(math.sin(a + 1.8), math.cos(a + 1.8))
            k = 1 - 0.2 * math.exp(-d * d * 14)
            v.co.x *= k
            v.co.y *= k
        for s in (-1, 1):
            feuille_simple(fe, (0, 0, H * 0.96), (s * 0.78, -0.12, H * 1.2 + 0.08 * s), 0.19, 0.16)
        tige_fruit(o, p, tige, (0, 0, H * 0.92), 0.28, -0.05)
        for k in range(entre(p, 4, 16)):
            a, t = p.u(-0.9, -0.1), p.u(0.3, 0.8)
            rond(acc, surface(prof, t, a, 0.96), 0.05 + 0.03 * p.detail, 6, 3)
    elif p.variante == 3:
        H *= 1.3
        prof = [(0, H * 0.06), (R * 0.5, 0), (R * 0.92, H * 0.14), (R * 0.95, H * 0.32), (R * 0.66, H * 0.55), (R * 0.42, H * 0.76),
                (R * 0.3, H * 0.93), (0, H)]
        vs = Objet.tour(peau, prof, 16)
        for v in vs:
            v.co.x += 0.14 * (v.co.z / H) ** 2
        tige_fruit(o, p, tige, (0.14, 0, H * 0.98), 0.36, 0.16)
        feuille_simple(fe, (0.18, 0, H * 1.1), (-0.55, -0.15, H * 1.2), 0.19, 0.14)
        taches(prof, entre(p, 8, 24))
        for k in range(5):
            a = k / 5 * TAU
            grain(tige, (math.cos(a) * 0.08, math.sin(a) * 0.08 - R * 0.25, 0), (math.cos(a), math.sin(a), 0), 0.03, 0.08)
    else:
        prof = [(0, 0), (R * 0.5, H * 0.03), (R * 0.93, H * 0.27), (R, H * 0.55), (R * 0.82, H * 0.82), (R * 0.4, H * 0.97),
                (R * 0.2, H * 1.05), (0, H * 0.98)]
        vs = Objet.tour(peau, prof, 14)
        for v in vs:
            k = 1 + 0.04 * math.cos(math.atan2(v.co.y, v.co.x) * 6)
            v.co.x *= k
            v.co.y *= k
        for k in range(7):
            a = k / 7 * TAU
            Objet.tube(peau, [(math.cos(a) * R * 0.15, math.sin(a) * R * 0.15, H), (math.cos(a) * R * 0.34, math.sin(a) * R * 0.34, H * 1.3)],
                       effile(R * 0.13), 5)
        for k in range(entre(p, 3, 7)):
            q = surface(prof, 0.35 + 0.3 * (k % 2) * 0.6, -2.2 + k * 0.28, 0.95)
            rond(acc, q, 0.085, 8, 4)
        for s in (-1, 1):
            feuille_simple(fe, (s * 0.3, -0.2, 0.08), (s * 1.0, -0.4, 0.14), 0.16, 0.12, (0, 0, 1))
        Objet.tube(tige, [(0, 0, H * 0.95), (0, 0, H * 1.2)], 0.035, 5)


@veg("fruit_long")
def fruit_long(o, p):
    peau = o.bm("fruit", p.c[0], p.fini or "satin")
    tige = o.bm("tige", vert(p, 0.55), "mat")
    bout = o.bm("bout", p.c[1], "mat", False)
    acc = o.bm("chair", p.c[2], feu(p, "satin"), False)
    L, e = p.long, p.epais

    if p.variante == 1:
        n = entre(p, 3, 5)
        sommet = V((-0.62, 0, 1.25))
        for i in range(n):
            t = i / max(1, n - 1)
            y = 0.3 - 0.6 * t
            c = bez(sommet + V((0, y * 0.3, 0)), V((-0.45 + t * 0.15, y, -0.12 - (1 - t) * 0.05)),
                    V((0.75 * L - (1 - t) * 0.12, y * 1.2, 0.5 + (1 - t) * 0.45)), 9)
            Objet.tube(peau, c, lambda u: 0.19 * e * (0.3 + 0.7 * math.sin(math.pi * (0.06 + 0.84 * u)) ** 0.6), 6)
            Objet.tube(bout, [c[-1], c[-1] + (c[-1] - c[-2]).normalized() * 0.12], effile(0.065 * e, 0.035), 6)
            Objet.tube(acc, [q + V((0, -0.19 * e * (0.3 + 0.7 * math.sin(math.pi * (0.06 + 0.84 * k / 9)) ** 0.6), 0)) for k, q in enumerate(c)][2:8],
                       fuseau(0.028, 0.1, 0.1), 4)
        Objet.tube(tige, [sommet + V((0.08, 0, -0.14)), sommet, sommet + V((-0.1, 0, 0.27))], 0.13, 7)
        Objet.tube(bout, [sommet + V((-0.1, 0, 0.27)), sommet + V((-0.13, 0, 0.33))], 0.11, 7)
    elif p.variante == 2:
        H = 1.7 * L
        for x, z0, h, inc, r in ((-0.25, 0.05, H, 0.18, 0.34), (0.46, 0.02, H * 0.56, 0.6, 0.25)):
            cot = 20
            prof = [(0, 0), (r * 0.5 * e, h * 0.06), (r * e, h * 0.3), (r * 1.02 * e, h * 0.62), (r * 0.6 * e, h * 0.9), (0, h)]
            vs = cotele(peau, prof, 5, 0.6, cot)
            aretes = []
            for k in range(5):
                a = (2 * k + 1) / 5 * math.pi
                aretes += Objet.tube(acc, [(math.cos(a) * rr, math.sin(a) * rr, z) for rr, z in prof], lambda t: 0.026 if 0 < t < 1 else 0, 4)
            aretes += Objet.tube(tige, [(0, 0, h * 0.98), (0.06, 0, h + 0.18)], 0.045, 6)
            Objet.transformer(vs + aretes, (x, 0, z0), (0, inc, 0.3))
        feuille_simple(tige, (-0.02, -0.2, 0.1), (-0.95, -0.35, 0.4), 0.18)
    elif p.variante == 3:
        H, R = 1.45 * L, 0.48 * e
        prof = [(0, 0), (R * 0.6, H * 0.07), (R, H * 0.32), (R * 0.98, H * 0.6), (R * 0.68, H * 0.85), (R * 0.25, H * 0.98), (0, H)]
        Objet.tour(peau, prof, 14)
        rangs = entre(p, 3, 5)
        for i in range(rangs):
            t = 0.18 + 0.72 * i / rangs
            z = H * t
            r = R * math.sin(math.pi * (0.14 + 0.74 * t)) ** 0.6
            for k in range(6):
                a = k / 6 * TAU + i * 0.52
                d = V((math.cos(a), math.sin(a), 0))
                lame(acc if (i + k) % 3 == 0 else tige,
                     bez(d * r * 0.9 + V((0, 0, z - 0.1)), d * (r + 0.1) + V((0, 0, z + 0.08)), d * (r + 0.2) + V((0, 0, z + 0.3)), 4),
                     lambda u: 0.12 * e * (1 - u), d, 0.03)
        for k in range(4):
            a = k / 4 * TAU
            lame(tige, bez((0, 0, H * 0.96), (math.cos(a) * 0.12, math.sin(a) * 0.12, H + 0.18), (math.cos(a) * 0.3, math.sin(a) * 0.3, H + 0.22), 4),
                 lambda u: 0.08 * (1 - u), (0, -0.5, 1), 0.02)
        Objet.tube(bout, [(0, 0, 0.02), (0.03, 0, -0.14)], 0.07, 6)
    else:
        H, R = 1.6 * L, 0.46 * e
        prof = [(0, 0), (R * 0.7, H * 0.06), (R, H * 0.3), (R * 0.82, H * 0.6), (R * 0.45, H * 0.84), (R * 0.25, H * 0.97), (0, H)]

        def moitie(c, rot):
            n = 10
            dos = [[V((math.cos(math.pi * k / n) * r, math.sin(math.pi * k / n) * r, z)) for k in range(n + 1)] if r else
                   [V((0, 0, z))] for r, z in prof]
            vs = grille(peau, dos)
            chair = grille(acc, [[V((r, 0, z)), V((r * 0.55, -0.015, z)), V((0, -0.03, z)), V((-r * 0.55, -0.015, z)), V((-r, 0, z))]
                                 if r else [V((0, 0, z))] * 1 for r, z in prof])
            peau_bord = []
            for s in (-1, 1):
                peau_bord += Objet.tube(peau, [(s * r, -0.01, z) for r, z in prof], 0.035, 4)
            graines = []
            for k in range(entre(p, 8, 20)):
                t = p.u(0.18, 0.6)
                graines += rond(bout, (p.u(-0.4, 0.4) * R * 0.75, -0.035, H * t), (0.045, 0.035, 0.06), 6, 3)
            Objet.transformer(vs + chair + peau_bord + graines, c, rot)

        moitie((-0.22, 0, 0), (0, -0.12, -0.15))
        Objet.tour(peau, [(r * 0.75, z * 0.66) for r, z in prof], 12, (0.56, 0.12, 0.02))
        Objet.tube(tige, [(0.56, 0.12, H * 0.66), (0.62, 0.12, H * 0.66 + 0.16)], 0.045, 6)
        feuille_simple(tige, (0.35, -0.2, 0.08), (1.15, -0.4, 0.2), 0.16, 0.1, (0, 0, 1))


@veg("agrume")
def agrume(o, p):
    zeste = o.bm("zeste", p.c[0], p.fini or "satin")
    pulpe = o.bm("pulpe", mel(p.c[0], p.c[2], 0.55), feu(p, "brillant"), False)
    blanc = o.bm("albedo", ton(p.c[2], 1.6), "mat", False)
    fe = o.bm("feuille", vert(p, 0.65), "satin", False)
    R = 0.55 * p.epais ** 0.5

    def tranche(c, r, rot=(0, 0, 0), ep=0.16):
        n = entre(p, 7, 10)
        vs = []
        cerc = lambda rr, y: [V((math.cos(k / 24 * TAU) * rr, y, math.sin(k / 24 * TAU) * rr)) for k in range(24)]
        vs += grille(zeste, [cerc(r * 0.97, ep), cerc(r, ep / 2), cerc(r, 0), cerc(r * 0.94, -0.012)], True)
        vs += grille(zeste, [cerc(r * 0.97, ep), [V((0, ep, 0))]], True)
        vs += grille(blanc, [cerc(r * 0.94, -0.012), [V((0, -0.015, 0))]], True)
        for i in range(n):
            a0, a1 = (i + 0.09) / n * TAU, (i + 0.91) / n * TAU
            q = lambda a, rr, y=-0.03: V((math.cos(a) * rr, y, math.sin(a) * rr))
            vs += grille(pulpe, [[q(a0, r * 0.18), q((a0 + a1) / 2, r * 0.14), q(a1, r * 0.18)],
                                 [q(a0, r * 0.5, -0.055), q((a0 + a1) / 2, r * 0.52, -0.075), q(a1, r * 0.5, -0.055)],
                                 [q(a0, r * 0.81), q((a0 + a1) / 2, r * 0.87, -0.04), q(a1, r * 0.81)]])
        vs += rond(blanc, (0, -0.04, 0), (r * 0.09, 0.03, r * 0.09), 8, 4)
        Objet.transformer(vs, c, rot)

    def zest(n, r, c, sc=(1, 1, 1)):
        for _ in range(n):
            a, b = p.u(-2.6, -0.5), p.u(-0.6, 0.8)
            d = V((math.cos(a) * math.cos(b) * sc[0], math.sin(a) * math.cos(b) * sc[1], math.sin(b) * sc[2]))
            grain(blanc if p.lueur else pulpe, V(c) + d * r, d, 0.022, 0.015)

    def bouton(q):
        for k in range(5):
            a = k / 5 * TAU
            grain(fe, V(q) + V((math.cos(a) * 0.07, math.sin(a) * 0.07, 0)), (math.cos(a), math.sin(a), 0), 0.035, 0.08)
        Objet.tube(fe, [q, V(q) + V((0.02, 0, 0.14))], 0.035, 5)

    if p.variante == 1:
        c = (-0.28, 0.2, R * p.long ** 0.4)
        rond(zeste, c, (R, R, R * p.long ** 0.4), 16, 10)
        bouton((c[0], c[1], c[2] * 2))
        feuille_simple(fe, (c[0], c[1], c[2] * 2 + 0.06), (c[0] + 0.75, c[1] - 0.2, c[2] * 2 + 0.2), 0.2)
        zest(entre(p, 4, 20), R, c)
        tranche((0.38, -0.35, R * 0.78), R * 0.78, (-0.12, 0.12, -0.2))
    elif p.variante == 2:
        H = 1.75 * p.long ** 0.6
        prof = [(0, 0), (R * 0.13, H * 0.02), (R * 0.18, H * 0.1), (R * 0.72, H * 0.2), (R * 0.93, H * 0.42), (R * 0.9, H * 0.6),
                (R * 0.65, H * 0.8), (R * 0.17, H * 0.9), (R * 0.11, H * 0.97), (0, H)]
        for c, k, inc in (((-0.75 * p.long, 0.1, 0.55), 1.0, 1.15), ((0.3, -0.45, 0.05), 0.68, -0.6)):
            vs = Objet.tour(zeste, [(r * k * 0.78, z * k) for r, z in prof], 16)
            vs += Objet.tube(fe, [(0, 0, H * k), (0.04, 0, H * k + 0.1)], 0.04, 5)
            for _ in range(entre(p, 3, 12)):
                t, a = p.u(0.25, 0.7), p.u(-2.7, -0.6)
                vs += grain(pulpe, (math.cos(a) * R * 0.9 * k, math.sin(a) * R * 0.9 * k, H * t * k), (math.cos(a), math.sin(a), 0), 0.02, 0.015)
            Objet.transformer(vs, c, (0, inc, 0))
        for s in (-1, 1):
            q = V((-0.75 * p.long + math.sin(1.15) * H, 0.1, 0.55 + math.cos(1.15) * H))
            feuille_simple(fe, q, q + V((0.15 + 0.35 * s, -0.15, 0.55 - 0.1 * s)), 0.17)
    elif p.variante == 3:
        r = 0.55 * p.long ** 0.3
        tranche((-0.45, 0.25, r + 0.1), r, (0, -0.2, 0.15), 0.2 * p.epais)
        tranche((0.4, 0.05, r * 0.9 + 0.02), r * 0.9, (-0.15, 0.3, -0.15), 0.2 * p.epais)
        tranche((-0.02, -0.4, r * 0.62), r * 0.62, (-0.35, -0.05, 0), 0.2 * p.epais)
        feuille_simple(fe, (0.3, 0.25, r * 1.5), (0.9, 0.1, r * 2.3), 0.2)
    else:
        H = R * 1.5 * p.long ** 0.4
        n = entre(p, 7, 9)
        for i in range(n):
            a = -math.pi / 2 + (i - (n - 1) / 2) * TAU / 10.5
            d = V((math.cos(a), math.sin(a), 0))
            pts = bez(V((0, 0, 0.15)) + d * 0.08, d * R * 1.55 + V((0, 0, H * 0.55)), d * 0.1 + V((0, 0, H)), 7)
            if i in (0, n - 1):
                pts = bez(V((0, 0, 0.12)) + d * 0.1, d * R * 2.4 + V((0, 0, H * 0.2)), d * R * 1.5 + V((0, 0, H * 0.85)), 7)
            Objet.tube(pulpe, pts, fuseau(0.23 * p.epais ** 0.5, 0.12, 0.12), 7)
            Objet.tube(blanc, [q + d * 0.2 + V((0, 0, 0.02)) for q in pts[1:-1]], fuseau(0.018, 0.2, 0.2), 3)
        for i in range(5):
            a = i / 5 * TAU + 0.4
            d = V((math.cos(a), math.sin(a), 0))
            lame(zeste, bez((0, 0, 0.05), d * R * 1.5 + V((0, 0, -0.08)), d * R * (1.9 if d.y > -0.3 else 1.4) + V((0, 0, 0.42 if d.y > -0.3 else 0.1)), 6),
                 lambda t: 0.36 * math.sin(math.pi * min(1, t * 0.8 + 0.18)) if t < 1 else 0, (0, 0, 1), 0.06)
        rond(zeste, (0, 0, 0.08), (0.4, 0.4, 0.12), 12, 4)
        feuille_simple(fe, (0.2, -0.5, 0.05), (1.15, -0.6, 0.2), 0.16, 0.1, (0, 0, 1))


@veg("grappe")
def grappe(o, p):
    peau = o.bm("grains", p.c[0], feu(p, p.fini or "brillant"))
    bois = o.bm("rafle", (112, 84, 52), "mat")
    fe = o.bm("feuille", vert(p, 0.65), "satin", False)
    acc = o.bm("grains_clairs", mel(p.c[0], p.c[2], 0.45), "brillant")
    R = 0.17 * p.epais ** 0.5

    def amas(x0, z0, h, larg, n, allonge=1.0):
        pos = []
        rangs = max(3, int(round((math.sqrt(8 * n + 1) - 1) / 2)))
        reste = n
        for i in range(rangs):
            t = i / (rangs - 1)
            m = max(1, min(reste, int(round(larg * (1 - t * 0.85) / (R * 1.55))) + 1))
            for j in range(m):
                x = x0 + (j - (m - 1) / 2) * R * 1.62 + p.u(-0.03, 0.03)
                pos.append((x, -abs(j - (m - 1) / 2) * 0.01 + p.u(-0.11, 0.08) - 0.05 * (i % 2), z0 - t * h + p.u(-0.03, 0.03)))
            reste -= m
            if reste <= 0:
                break
        for i, q in enumerate(pos):
            rond(acc if i % 4 == 1 else peau, q, (R, R, R * allonge), 8, 5)
        Objet.tube(bois, [(x0, 0.08, z0 + R), (x0 + 0.02, 0.1, z0 - h * 0.6)], 0.035, 5)

    def pampre(c, k=1.0):
        c = V(c)
        for a, l in ((0.15, 0.55), (1.0, 0.45), (-0.75, 0.42), (2.0, 0.3), (-1.7, 0.28)):
            d = V((math.sin(a), -0.1, math.cos(a)))
            feuille_simple(fe, c, c + d * l * k, 0.16 * k, 0.08, (0, -1, 0.35), 4, 0.25)

    n = entre(p, 12, 17)
    h = 1.05 * p.long
    if p.variante == 1:
        amas(0, 1.15 * p.long, h, 0.85, n)
        top = V((0, 0.08, 1.15 * p.long + R))
        Objet.tube(bois, bez(top, top + V((0, 0, 0.2)), top + V((-0.18, 0, 0.32)), 5), 0.055, 6)
        pampre(top + V((0.1, 0.1, 0.12)))
    elif p.variante == 2:
        h *= 1.4
        amas(0, h, h, 0.48, n)
        top = V((0, 0.08, h + R))
        br = lisser([(-0.75, 0.1, h + 0.28), (-0.2, 0.1, h + 0.4), (0.3, 0.1, h + 0.3), (0.8, 0.1, h + 0.45)], 4)
        Objet.tube(bois, br, 0.07, 6)
        Objet.tube(bois, [top, br[6]], 0.035, 5)
        pampre(br[11] + V((0, -0.06, 0)), 0.75)
        for k in range(3):
            tore(fe, br[3] + V((0, -0.05, -0.1 - 0.11 * k)), 0.075 - k * 0.012, 0.017, (p.u(-0.4, 0.4), 0.3, 1), 9, 3)
    elif p.variante == 3:
        amas(-0.36, 0.8 * p.long, h * 0.65, 0.55, n // 2 + 2)
        amas(0.4, 0.95 * p.long, h * 0.72, 0.55, n // 2 + 1)
        nd = V((0.02, 0.08, 1.38 * p.long))
        for x, z in ((-0.36, 0.8), (0.4, 0.95)):
            Objet.tube(bois, bez((x, 0.08, z * p.long + R), (x, 0.1, z * p.long + 0.45), nd, 6), 0.04, 5)
        Objet.tube(bois, [nd + V((-0.35, 0, 0.0)), nd, nd + V((0.35, 0, 0.1))], 0.07, 6)
        pampre(nd + V((0, 0.08, 0.08)), 0.8)
    else:
        a = 1.55
        amas(-0.08, 1.2 * p.long, h * 1.1, 0.8, min(n, 15), a)
        top = V((-0.08, 0.08, 1.2 * p.long + R * a))
        Objet.tube(bois, [top, top + V((0.05, 0, 0.18)), top + V((0.22, 0, 0.27))], 0.05, 6)
        for s in (-1, 1):
            pampre(top + V((s * 0.45, 0.15, -0.02)), 0.65)
        for k in range(3):
            rond(acc if k == 1 else peau, (0.55 + k * 0.17, -0.3 + k * 0.08, 0.14), (R * a, R, R), 8, 5)


@veg("noix")
def noix(o, p):
    coq = o.bm("coque", p.c[0], p.fini or "satin", False)
    cup = o.bm("cupule", p.c[1], "mat", False)
    cer = o.bm("amande", ton(p.c[2], 1.1), feu(p, "satin"), False)
    fe = o.bm("feuille", vert(p, 0.55), "satin", False)
    e, L = p.epais ** 0.5, p.long

    def cerneau(c, r, rot):
        m = Matrix.Translation(c) @ Matrix.Rotation(rot[1], 4, "Y")
        for k in (-1, 1):
            vs = Objet.boule(cer, (k * r * 0.33, 0, 0), (r * 0.34, r * 0.22, r * 0.66), 0.2, 2, k + 3.0, 5.0)
            for v in vs:
                v.co = m @ v.co

    if p.variante == 1:
        r = 0.52 * e
        c = V((-0.36, 0.1, r * 1.1 * L ** 0.4))
        vs = Objet.boule(coq, (0, 0, 0), (r, r * 0.92, r * 1.1 * L ** 0.4), 0.0, 2)
        for v in vs:
            v.co *= 1 + (0.09 + 0.06 * p.detail) * abs(math.sin(v.co.x * 13 + math.sin(v.co.z * 9) * 2)) - 0.08
        Objet.transformer(vs, c, (0, -0.15, 0))
        tore(cup, c, r * 1.0, 0.035, (0.99, 0, 0.15), 18, 4, (1.08 * L ** 0.3, 0.95))
        grain(cup, c + V((-0.08, 0, r * 1.15 * L ** 0.4)), (-0.2, 0, 1), 0.08, 0.1)
        h = V((0.42, -0.2, r * 0.92))
        n = 18
        bord = lambda k, y: [h + V((math.cos(i / n * TAU) * r * 0.85 * k, y, math.sin(i / n * TAU) * r * k)) for i in range(n)]
        grille(coq, [[h + V((0, 0.42 * r, 0))], bord(0.75, 0.3 * r), bord(1.0, 0.05), bord(0.98, -0.08)], True)
        grille(cup, [bord(0.98, -0.08), bord(0.84, -0.1), bord(0.78, -0.02), [h + V((0, 0.08, 0))]], True)
        cerneau(h + V((0, -0.06, 0)), r * 0.95, (0, 0.15, 0))
    elif p.variante == 2:
        r = 0.36 * e
        for x, z, y, inc in ((-0.45, 0.36, 0, -0.45), (0.45, 0.38, 0.0, 0.5), (0.02, 0.62, -0.18, 0.05)):
            prof = [(0, -r), (r * 0.78, -r * 0.8), (r * 1.06, -r * 0.15), (r * 0.82, r * 0.55), (r * 0.3, r * 1.0), (0, r * 1.45 * L)]
            vs = Objet.tour(coq, prof, 12)
            pt = Objet.tour(cer, [(0, -r * 1.02), (r * 0.79, -r * 0.81), (r * 0.95, -r * 0.48), (r * 0.78, -r * 0.45)], 12)
            pt += grain(cup, (0, 0, r * 1.45 * L), (0, 0, 1), r * 0.09, r * 0.2)
            for a in (-2.2, -1.57, -0.94):
                pt += Objet.tube(cup, [(math.cos(a) * q * 1.02, math.sin(a) * q * 1.02, z) for q, z in prof[1:-1]],
                                 lambda t: 0.018 if 0 < t < 1 else 0, 4)
            for k in range(8):
                a = k / 8 * TAU
                d = V((math.cos(a), math.sin(a), 0))
                pt += lame(cup, bez((0, 0, -r * 1.12), d * r * 1.25 + V((0, 0, -r * 0.85)), d * r * 1.12 + V((0, 0, r * p.u(0.05, 0.45))), 4),
                           lambda t: r * 0.34 * (1 - t ** 2), d, 0.02)
            Objet.transformer(vs + pt, (x, y, z), (0, inc, 0))
        for s in (-1, 1):
            feuille_simple(fe, (0, 0.15, 0.85), (s * 0.95, 0, 1.05 + 0.3 * p.detail), 0.3, 0.1, (0, -1, 0.3), 6, 0.2)
        Objet.tube(cup, [(0, 0.15, 0.7), (0.03, 0.15, 1.15)], 0.05, 5)
    elif p.variante == 3:
        r = 0.34 * e
        nd = V((0.02, 0.05, 1.45 * L))
        for x, z, inc, k in ((-0.4, 0.45 * L, 0.28, 1.0), (0.38, 0.6 * L, -0.25, 0.9)):
            H = r * 2.4 * L ** 0.6 * k
            rr = r * k
            vs = Objet.tour(coq, [(0, -H * 0.62), (rr * 0.25, -H * 0.56), (rr * 0.82, -H * 0.3), (rr, H * 0.08), (rr * 0.92, H * 0.3),
                                  (0, H * 0.36)], 12)
            cp = Objet.tour(cup, [(rr * 1.02, H * 0.13), (rr * 1.17, H * 0.22), (rr * 1.08, H * 0.42), (rr * 0.6, H * 0.6), (0, H * 0.66)], 12)
            for i in range(entre(p, 8, 20)):
                a, t = i * 2.4, (i % 4) / 4
                rc = rr * (1.17 - t * 0.5)
                cp += grain(cup, (math.cos(a) * rc, math.sin(a) * rc, H * (0.24 + 0.3 * t)), (math.cos(a), math.sin(a), 0.8), 0.04, 0.055)
            vs += grain(cup, (0, 0, -H * 0.63), (0, 0, 1), 0.035, 0.07)
            c = V((x, 0, z))
            Objet.transformer(vs + cp, c, (0, inc, 0))
            Objet.tube(cup, bez(c + V((math.sin(inc) * H * 0.62, 0, H * 0.62)), c + V((0, 0, H * 1.2)), nd, 6), 0.035, 5)
        Objet.tube(cup, [nd, nd + V((0.05, 0, 0.22))], 0.055, 6)
        for a, l in ((1.5, 0.95), (-1.4, 0.85), (-0.3, 0.55)):
            d = V((math.sin(a), 0, math.cos(a)))
            feuille_simple(fe, nd, nd + d * l, 0.26, 0.1, (0, -1, 0.3), 8, 0.35)
    else:
        r = 0.55 * e
        c = V((-0.12, 0.05, r * 1.0))
        dir_ = V((0.15, -0.7, 0.7)).normalized()
        u = dir_.orthogonal().normalized()
        w = dir_.cross(u)
        n = 14
        anneau = lambda rr, h: [c + (u * math.cos(i / n * TAU) + w * math.sin(i / n * TAU)) * rr + dir_ * h for i in range(n)]
        grille(cup, [[c - dir_ * r], anneau(r * 0.75, -r * 0.62), anneau(r * 1.02, -r * 0.08), anneau(r * 0.92, r * 0.18)], True)
        grille(cer, [anneau(r * 0.92, r * 0.18), anneau(r * 0.7, -r * 0.05), [c - dir_ * r * 0.2]], True)
        for i in range(entre(p, 40, 75)):
            z = 1 - 1.45 * (i + 0.5) / entre(p, 40, 75)
            a = i * 2.39996
            d = u * math.cos(a) * math.sqrt(1 - min(1, z * z)) + w * math.sin(a) * math.sqrt(1 - min(1, z * z)) - dir_ * z
            if d.dot(dir_) > 0.2:
                continue
            Objet.tube(cup if i % 3 else fe, [c + d * r * 0.93, c + d * r * (1.28 + 0.14 * L)], effile(0.04), 3)
        for q, s in ((c + dir_ * r * 0.24 + V((-0.08, 0, 0.0)), 1.0), (V((0.68, -0.35, r * 0.48)), 0.85)):
            vs = Objet.tour(coq, [(0, -r * 0.55), (r * 0.55, -r * 0.45), (r * 0.66, -r * 0.05), (r * 0.45, r * 0.34), (0, r * 0.62 * L ** 0.5)], 12)
            vs += Objet.tour(cer, [(0, -r * 0.565), (r * 0.38, -r * 0.52), (r * 0.52, -r * 0.4)], 12)
            vs += grain(cup, (0, 0, r * 0.64 * L ** 0.5), (0, 0, 1), 0.04, 0.1)
            for v in vs:
                v.co.y *= 0.72
            Objet.transformer(vs, q, (0, 0.25 if s < 1 else -0.1, 0), s)


# ---------------------------------------------------------------- céréales, farine, légumes

@veg("gerbe")
def gerbe(o, p):
    paille = o.bm("paille", p.c[0], p.fini or "satin", False)
    grains = o.bm("grains", mel(p.c[0], p.c[2], 0.55), feu(p, "satin"), False)
    lien = o.bm("lien", p.c[1], "mat")
    fe = o.bm("feuilles", vert(p, 0.45), "satin", False)
    H, e = 1.8 * p.long, p.epais
    zl = H * 0.33

    def epi(q, d, n, r, barbe=0.0):
        d = V(d).normalized()
        u = d.cross(V((0, 1, 0))).normalized()
        for k in range(n):
            s = (-1) ** k
            c = V(q) + d * (k * r * 1.15) + u * s * r * 0.75
            a = (d + u * s * 0.4).normalized()
            grain(grains, c, a, r, r * 1.9)
            if barbe and k % 2 == 0:
                Objet.tube(paille, [c + a * r * 1.6, c + a * (r * 1.6 + barbe) + u * s * barbe * 0.25], effile(0.011), 3, bouts=False)
        grain(grains, V(q) + d * (n * r * 1.15), d, r * 0.8, r * 1.8)

    def tige(x, y, sommet):
        c = lisser([(x * 0.75, y, p.u(0, 0.06)), (x * 0.2, y * 0.6, zl), (x * 0.55, y, sommet.z * 0.68), sommet], 2)
        Objet.tube(paille, c, 0.022 * e, 4)
        return c

    n = entre(p, 6, 8) if p.variante == 2 else entre(p, 7, 10)
    if p.variante == 3:
        L = 1.9 * p.long
        for i in range(n):
            x = i / (n - 1) - 0.5
            y = p.u(-0.1, 0.1)
            a = V((-L * 0.4, x * 0.55 + y, 0.1 + x * 0.45))
            b = V((L * 0.14, x * 0.25 + y, 0.62 + x * 0.3))
            f = V((L * 0.26 + p.u(-0.05, 0.1), x * 0.8 + y, 0.82 + x * 1.0))
            Objet.tube(paille, [a, V((-L * 0.16, x * 0.1, 0.38)), b, f], 0.03 * e, 4)
            epi(f, f - b, entre(p, 6, 8), 0.075 * e)
        for dx in (-0.06, 0.06):
            tore(lien, (-L * 0.18 + dx, 0, 0.33), 0.13 + 0.03 * e, 0.04, (1, 0, 0.1), 14, 5, (1, 1.2))
        feuille_simple(fe, (-L * 0.15, -0.1, 0.35), (L * 0.3, -0.4, 0.15), 0.13, 0.2, (0, -0.6, 1))
        return
    for i in range(n):
        x = i / (n - 1) - 0.5
        y = (i % 3) * 0.12 - 0.12
        h = H * (0.82 - abs(x) * 0.22) * p.u(0.93, 1.06)
        if p.variante == 1:
            s = V((x * 1.1, y, h))
            c = tige(x, y, s)
            epi(s, (x * 0.5, 0, 1), entre(p, 7, 9), 0.058 * e)
        elif p.variante == 2:
            s = V((x * 1.0, y, h * 1.05))
            c = tige(x, y, s)
            sgn = 1 if x > 0 else -1
            pend = lisser([s, s + V((sgn * 0.14, -0.02, 0.13)), s + V((sgn * 0.3, -0.04, 0.03))], 3)
            Objet.tube(paille, pend, 0.014, 3)
            for k in (1, 2, 4, 5, 6):
                q = pend[k]
                b = q + V((p.u(-0.04, 0.04), -0.03, -p.u(0.1, 0.2)))
                Objet.tube(paille, [q, b], 0.008, 3, bouts=False)
                grain(grains, b + V((0, 0, -0.07 * e)), (0, 0, 1), 0.04 * e, 0.09)
        else:
            s = V((x * 1.0, y, h * 0.9))
            c = tige(x, y, s)
            epi(s, (x * 0.6, 0, 1), entre(p, 5, 7), 0.052 * e, p.u(0.3, 0.42))
    noeud(lien, (0, 0, zl), 0.13 + 0.04 * e, (1.25, 0.8), ep=0.042)
    for s in (-1, 1):
        lame(fe, bez((s * 0.1, -0.1, zl), (s * 0.5, -0.2, zl + 0.45), (s * 0.82, -0.25, zl + p.u(0.05, 0.4)), 6),
             lambda t: 0.06 * e * (1 - t ** 2), (0, -1, 0.6))


@veg("sac_farine")
def sac_farine(o, p):
    toile = o.bm("toile", p.c[0], p.fini or "mat")
    lien = o.bm("lien", p.c[1], "mat")
    far = o.bm("farine", ton(p.c[2], 1.55), feu(p, "mat"), False)
    deco = o.bm("marque", ton(p.c[1], 0.8), "mat", False)
    e, L = p.epais, p.long

    def sac(c, r, h, ouvert=False, rot=(0, 0, 0), marque=True):
        prof = [(0, 0.0), (r * 0.82, 0.02), (r * 1.06, h * 0.16), (r, h * 0.42), (r * 0.82, h * 0.68), (r * 0.56, h * 0.82)]
        prof += [(r * 0.62, h * 0.93), (r * 0.72, h * 1.02), (r * 0.62, h * 1.02), (r * 0.52, h * 0.9)] if ouvert else \
                [(r * 0.25, h * 0.89), (r * 0.42, h * 1.02), (r * 0.5, h * 1.13), (0, h * 1.04)]
        vs = Objet.tour(toile, prof, 16)
        for v in vs:
            a = math.atan2(v.co.y, v.co.x)
            k = 1 + 0.07 * math.sin(a * 3 + v.co.z * 4 + c[0]) + 0.04 * math.sin(a * 7)
            v.co.x *= k
            v.co.y *= k * 0.8
        fil = []
        if ouvert:
            fil += tore(toile, (0, 0, h * 1.01), r * 0.7, 0.055, (0, 0, 1), 16, 5, (1, 0.8))
            tas = Objet.tour(far, [(r * 0.62, h * 0.9), (r * 0.45, h * 1.05), (r * 0.18, h * 1.17), (0, h * 1.2)], 14)
            for v in tas:
                v.co.y *= 0.8
            fil += tas
        else:
            for dz in (-0.022, 0.035):
                fil += tore(lien, (0, 0, h * 0.875 + dz), r * 0.32, 0.032, (0, 0, 1), 12, 4, (1, 0.85))
            for s in (-1, 1):
                fil += Objet.tube(lien, bez((0, -r * 0.3, h * 0.87), (s * r * 0.45, -r * 0.6, h * 0.86), (s * r * 0.42, -r * 0.75, h * 0.64), 4), 0.028, 4)
        if marque:
            yf = lambda z: -r * 0.8 * (1.07 if z < h * 0.45 else 0.96)
            z = h * 0.4
            fil += Objet.tube(deco, [(0, yf(z), z - r * 0.4), (0, yf(z) - 0.01, z + r * 0.45)], 0.025, 4)
            for k in range(entre(p, 2, 4)):
                zz = z - r * 0.12 + k * r * 0.19
                for s in (-1, 1):
                    fil += grain(deco, (s * r * 0.13, yf(zz) - 0.015, zz), (s * 0.7, 0, 0.7), 0.035 * r * 1.8, 0.14 * r * 1.5)
        for i in range(entre(p, 3, 8)):
            z = h * (0.1 + 0.07 * (i % 9))
            a = -2.6 + i * 0.7
            fil += Objet.tube(deco, [(math.cos(a + d) * r * 1.05, math.sin(a + d) * r * 0.84, z) for d in (0, 0.15, 0.3)],
                              lambda t: 0.012 if 0 < t < 1 else 0, 3)
        Objet.transformer(vs + fil, c, rot)

    def poignee(c, r):
        Objet.boule(far, c, (r, r * 0.8, r * 0.32), 0.25, 1, c[0])
        for _ in range(entre(p, 3, 10)):
            grain(far, (c[0] + p.u(-r, r) * 1.6, c[1] + p.u(-r, r * 0.4), 0.03), (0, 0, 1), 0.035, 0.03)

    if p.variante == 1:
        sac((0, 0, 0), 0.58 * e ** 0.6, 1.3 * L)
        poignee((0.55, -0.45, 0.06), 0.22)
    elif p.variante == 2:
        sac((-0.1, 0.05, 0), 0.6 * e ** 0.6, 1.0 * L, True)
        poignee((0.66, -0.4, 0.07), 0.3)
        bois = o.bm("lien", p.c[1])
        h = 1.0 * L
        Objet.tube(bois, [(0.14, -0.15, h * 1.06), (0.48, -0.3, h * 1.42)], 0.05, 6)
        vs = Objet.tour(bois, [(0, 0), (0.13, 0.03), (0.17, 0.2), (0.13, 0.22), (0.1, 0.08), (0, 0.06)], 10)
        Objet.transformer(vs, (0.02, -0.1, h * 0.95), (0.2, 0.85, 0))
    elif p.variante == 3:
        sac((-0.36, 0.15, 0), 0.5 * e ** 0.6, 1.35 * L, False, (0, -0.06, 0.15))
        sac((0.45, -0.22, 0), 0.4 * e ** 0.6, 0.85 * L, False, (0, 0.12, -0.25))
        poignee((-0.1, -0.55, 0.05), 0.18)
    else:
        sac((-0.45, 0, 0.42), 0.46 * e ** 0.6, 1.15 * L, True, (0, 1.42, 0))
        x = -0.45 + 1.15 * L
        for c, r in (((x + 0.22, -0.02, 0.1), 0.42), ((x + 0.55, -0.15, 0.05), 0.24)):
            poignee(c, r)


@veg("racine_legume")
def racine_legume(o, p):
    chair = o.bm("legume", p.c[0], feu(p, p.fini or "satin"))
    stries = o.bm("stries", ton(p.c[0], 0.68), "mat", False)
    fane = o.bm("fanes", vert(p, 0.65), "satin", False)
    collet = o.bm("collet", ton(p.c[2], 1.15), "satin")
    e, L = p.epais, p.long

    def anneaux(axe, rayon, n):
        for k in range(n):
            t = 0.2 + 0.65 * k / n + p.u(-0.03, 0.03)
            i = int(t * (len(axe) - 1))
            d = (axe[i + 1] - axe[i]).normalized()
            u = d.cross(V((0, -1, 0))).normalized()
            w = d.cross(u)
            if w.y > 0:
                w.negate()
            r = rayon(t) * 1.02
            a0 = p.u(-0.8, 0.2)
            Objet.tube(stries, [axe[i] + (u * math.sin(a0 + j * 0.25) + w * math.cos(a0 + j * 0.25)) * r for j in range(5)],
                       lambda t_: 0.022 if 0 < t_ < 1 else 0, 4)

    def plumet(q, dirs, l, w):
        for dx, dz in dirs:
            b = V(q) + V((dx * l, p.u(-0.12, 0.05), dz * l))
            c = bez(q, V(q) + V((dx * l * 0.2, 0, dz * l * 0.8)), b, 6)
            Objet.tube(fane, c, effile(0.03, 0.01), 4)
            for k in (3, 5):
                d = (c[k] - c[k - 1]).normalized()
                for s in (-1, 1):
                    lat = d.cross(V((0, 1, 0))) * s
                    feuille_simple(fane, c[k], c[k] + (lat * 0.7 + d * 0.8) * w * (1.4 - k * 0.1), w * 0.3, n=3)

    if p.variante == 1:
        for c0, c1, k in (((-0.25, 0, 0.95), (0.55 * L, -0.15, 0.02), 1.0), ((-0.42, 0.25, 0.8), (-0.3, 0.1, 0.0), 0.7)):
            axe = bez(c0, V(c0).lerp(V(c1), 0.5) + V((0.08, 0, 0.1)), c1, 10)
            ray = lambda t: 0.27 * e * k * (1 - t * 0.9) + (0.03 if t < 0.02 else 0)
            Objet.tube(chair, axe, lambda t: 0.0 if t >= 1 else ray(t) * (0.75 if t == 0 else 1), 10)
            anneaux(axe, ray, entre(p, 3, 6))
            Objet.tube(chair, [axe[-1], axe[-1] + (axe[-1] - axe[-2]) * 1.6], effile(0.02 * k), 3)
            rond(collet, axe[0], (0.15 * e * k, 0.15 * e * k, 0.08), 8, 4)
            d = (axe[0] - axe[1]).normalized()
            plumet(axe[0], ((d.x * 0.9, 1.0), (d.x * 0.3 - 0.35, 0.9), (d.x + 0.25, 0.75))[:3 if k == 1 else 2], 0.65 * k, 0.24)
    elif p.variante == 2:
        R = 0.52 * e ** 0.6
        for x, y, k in ((-0.15, 0, 1.0), (0.62, -0.28, 0.6)):
            r, h = R * k, R * k * 1.7 * L
            prof = [(0, -r * 0.05), (r * 0.12, h * 0.08), (r * 0.6, h * 0.22), (r, h * 0.52), (r * 0.9, h * 0.76), (r * 0.45, h * 0.93), (0, h * 0.95)]
            Objet.tour(chair, prof[:5], 16, (x, y, 0))
            Objet.tour(collet, prof[4:], 16, (x, y, 0))
            Objet.tube(chair, bez((x, y, 0), (x - 0.02, y, -0.14 * k), (x + 0.18 * k, y, -0.2 * k), 5), effile(0.035 * k), 4)
            for i in range(entre(p, 2, 6)):
                z = h * (0.25 + 0.09 * i)
                rr = r * (0.66 if z < h * 0.32 else 0.93)
                Objet.tube(stries, [(x + math.cos(a) * rr * 1.04, y + math.sin(a) * rr * 1.04, z) for a in (-2.2 + i * 0.3 + j * 0.2 for j in range(4))],
                           lambda t: 0.018 if 0 < t < 1 else 0, 4)
            for dx in (-0.55, 0.05, 0.5):
                b = V((x + dx * k * 1.2, y - 0.08, h * 0.93 + k * (0.8 - abs(dx) * 0.3)))
                a = V((x, y, h * 0.92))
                m = a.lerp(b, 0.5) + V((-dx * 0.15, 0, 0.1))
                Objet.tube(collet, bez(a, m - V((0, 0, 0.1)), a.lerp(b, 0.55), 4), 0.035 * k, 5)
                feuille_simple(fane, a.lerp(b, 0.4), b, 0.22 * k, 0.1, n=8, dents=0.18)
    elif p.variante == 3:
        R = 0.36 * e ** 0.5
        pos = [(-0.45, 0.05, 1.0, 0.2), (0.42, -0.02, 0.95, -0.35), (0.02, 0.12, 0.9, 1.3), (0.02, -0.4, 0.72, 0.1), (-0.72, -0.3, 0.5, -0.6)]
        for i, (x, y, k, inc) in enumerate(pos[:entre(p, 3, 5)]):
            r = R * k
            c = V((x, y, r * 0.8 + (0.42 if i == 2 else 0)))
            vs = rond(chair, (0, 0, 0), (r * 1.25 * L, r * 0.9, r * 0.82), 12, 8)
            Objet.bruit(vs, r * 0.14, 2.6, i + 1.0)
            for v in vs:
                v.co = c + Matrix.Rotation(inc, 3, "Y") @ v.co
            for _ in range(entre(p, 2, 4)):
                d = V((p.u(-0.8, 0.8), -1, p.u(-0.5, 0.8))).normalized()
                q = c + Matrix.Rotation(inc, 3, "Y") @ V((d.x * r * 1.22 * L, d.y * r * 0.9, d.z * r * 0.82))
                tore(stries, q, 0.05, 0.016, d, 6, 3, (1.4, 0.7))
        for dx in (-0.2, 0.25):
            a = V((0.05, 0.1, R * 1.9))
            Objet.tube(collet, bez(a, a + V((0, 0, 0.2)), a + V((dx, 0, 0.34)), 4), effile(0.045, 0.03), 5)
            feuille_simple(fane, a + V((dx, 0, 0.33)), a + V((dx * 2.6, -0.1, 0.5)), 0.12)
    else:
        H = 0.55
        morceaux = [((-0.75, 0, 0.35), (0.0, 0, H), 0.26), ((0.0, 0, H), (0.7 * L, -0.05, 0.42), 0.24), ((-0.15, 0, H), (-0.3, -0.05, 1.15 * L), 0.19),
                    ((0.3, 0, H), (0.55, 0, 1.0 * L), 0.17), ((-0.5, 0, 0.42), (-0.82, -0.15, 0.82), 0.14), ((0.1, 0, H), (0.15, -0.35, 0.05), 0.18)]
        for i, (a, b, r) in enumerate(morceaux[:entre(p, 4, 6)]):
            a, b = V(a), V(b)
            r *= e ** 0.6
            axe = bez(a, a.lerp(b, 0.5) + V((p.u(-0.08, 0.08), 0, p.u(-0.05, 0.1))), b, 6)
            ray = lambda t: r * (0.85 + 0.3 * math.sin(math.pi * t))
            Objet.tube(chair, axe, ray, 8)
            rond(chair, b, r * 0.98, 8, 5)
            anneaux(axe, ray, 2)
            if i in (2, 3):
                rond(collet, b + V((0, 0, r * 0.85)), (r * 0.5, r * 0.5, r * 0.4), 8, 4)
                grain(fane, b + V((0, 0, r * 1.45)), (0.1, 0, 1), r * 0.3, r * 0.7)
        rond(chair, (-0.75, 0, 0.35), 0.25 * e ** 0.6, 8, 5)


@veg("feuille_legume")
def feuille_legume(o, p):
    vt = o.bm("feuilles", p.c[0], p.fini or "satin", False)
    cl = o.bm("feuilles_claires", mel(p.c[0], p.c[2], 0.4), "satin", False)
    cote = o.bm("cotes", ton(p.c[2], 1.35), feu(p, "satin"), False)
    pied = o.bm("trognon", p.c[1], "mat")
    e, L = p.epais, p.long

    def ample(bm, a, m, b, w, frise=0.0, nervure=True, n=8):
        pts = bez(a, m, b, n)
        nm = V((-(V(b).x), -1.0 - V(b).y, 0.55))
        vs = lame(bm, pts, lambda t: w * math.sin(math.pi * min(1, t * 0.8 + 0.08)) ** 0.55 * (1 + frise * (int(t * n) % 2))
                  if t < 1 else 0, nm, 0.03)
        if nervure:
            d = nm.normalized() * 0.04
            Objet.tube(cote, [q + d for q in pts[:-1]], effile(0.035, 0.008), 4)
        return vs

    if p.variante == 1:
        R = 0.5
        hz = R * L ** 0.5
        vs = Objet.boule(cl, (0, 0, hz + 0.08), (R, R, hz), 0.07, 2, p.u(0, 9), 3.0)
        for k, a in enumerate((-2.5, -1.2, 0.0)[:entre(p, 2, 3)]):
            d = V((math.cos(a), math.sin(a), 0))
            Objet.tube(cote, [V((0, 0, 0.1)), d * R * 0.95 + V((0, 0, hz * 0.55)), d * R * 0.72 + V((0, 0, hz * 1.55)), V((d.x * 0.1, d.y * 0.1, hz * 2.1))],
                       effile(0.032, 0.006), 4)
        n = entre(p, 5, 8)
        for i in range(n):
            a = i / n * TAU + 0.4
            d = V((math.cos(a), math.sin(a), 0))
            devant = d.y < -0.5
            ample(vt, (0, 0, 0.02), d * R * 1.75 + V((0, 0, 0.08)), d * R * (1.6 if devant else 1.35) + V((0, 0, hz * (0.6 if devant else 1.5))),
                  0.4 * e, 0.12, i % 2 == 0, 7)
    elif p.variante == 2:
        H = 1.55 * L
        n = entre(p, 7, 11)
        for i in range(n):
            x = (i / (n - 1) - 0.5) * 2
            y = (i % 3) * 0.16 - 0.16
            h = H * (1 - abs(x) * 0.42) * p.u(0.9, 1.05)
            ample(vt if i % 2 else cl, (x * 0.1, y * 0.4, 0.08), (x * 0.3, y, h * 0.75), (x * 0.85, y * 1.6 - 0.05, h),
                  0.27 * e, 0.22, i % 3 == 0, 9)
        rond(pied, (0, 0, 0.12), (0.22, 0.18, 0.18), 10, 5)
    elif p.variante == 3:
        H = 1.7 * L
        n = entre(p, 4, 6)
        for i in range(n):
            x = (i / (n - 1) - 0.5) * 2
            y = (i % 2) * 0.2 - 0.14
            h = H * (1 - abs(x) * 0.25)
            tige = lisser([(x * 0.14, y * 0.3, 0.1), (x * 0.3, y, h * 0.3), (x * 0.38, y, h * 0.55)], 4)
            Objet.tube(cote, tige, lambda t: 0.13 * e * (1 - t * 0.6), 7, 0.6)
            a = tige[-1]
            ample(vt, a - V((0, 0, h * 0.12)), V((x * 0.55, y - 0.04, h * 0.85)), V((x * 0.8, y - 0.08, h)), 0.3 * e ** 0.5, 0.1, True, 8)
        rond(pied, (0, 0, 0.12), (0.24, 0.18, 0.17), 10, 5)
        for x in (-0.12, 0, 0.12):
            Objet.tube(pied, [(x, -0.05, 0.05), (x * 2.2, -0.1, -0.14)], effile(0.025), 4)
    else:
        H = 1.9 * L
        for x, y, h, inc in ((-0.28, 0.08, H, -0.16), (0.24, -0.1, H * 0.84, 0.2))[:2]:
            c = V((x, y, 0))
            top = c + V((inc * 1.2, 0, h * 0.55))
            Objet.tube(cote, [c + V((0, 0, 0.05)), c.lerp(top, 0.5), top], 0.14 * e, 9)
            Objet.tube(cl, [c.lerp(top, 0.6), top + V((0, 0, 0.08))], 0.145 * e, 9, bouts=False)
            rond(pied, c + V((0, 0, 0.05)), (0.17 * e, 0.17 * e, 0.1), 9, 4)
            for k in range(entre(p, 4, 9)):
                a = k / entre(p, 4, 9) * TAU
                Objet.tube(pied, [c + V((math.cos(a) * 0.09, math.sin(a) * 0.09, 0.03)), c + V((math.cos(a) * 0.24, math.sin(a) * 0.2, -0.13))],
                           effile(0.018), 3)
            for s, k in ((-1, 0.75), (1, 0.9), (0, 1.0)):
                b = top + V((s * 0.45 + inc * 0.6, -0.08, h * 0.45 * k))
                lame(vt, bez(top - V((0, 0, 0.05)), top + V((s * 0.05, 0, h * 0.42 * k)), b + V((s * 0.18, 0, -0.16 * abs(s))), 7),
                     lambda t: 0.14 * e * (1 - t ** 2) ** 0.8 if t < 1 else 0, (0, -1, 0.3), 0.04)
        noeud(pied, (-0.03, 0, H * 0.22), 0.36 + 0.1 * e, (1.2, 0.55), ep=0.035)


# ---------------------------------------------------------------- courges, gousses, tomates, épis, épices

def queue(bm, q, h=0.3, r=0.09, penche=0.15):
    q = V(q)
    vs = Objet.tube(bm, bez(q - V((0, 0, 0.06)), q + V((0, 0, h * 0.75)), q + V((penche, -0.02, h)), 5), lambda t: r * (1.25 - 0.65 * t), 7)
    return vs


def vrille(bm, q, s=1, r=0.13, tours=2.2):
    q = V(q)
    pts = [q]
    for i in range(1, 17):
        a = i / 16 * tours * TAU
        k = r * (1 - i / 24)
        pts.append(q + V((s * (i / 16 * 0.35 + math.sin(a) * k), -0.02, (1 - math.cos(a)) * k)))
    Objet.tube(bm, pts, effile(0.022, 0.008), 4)


@veg("courge")
def courge(o, p):
    peau = o.bm("courge", p.c[0], p.fini or "satin")
    tige = o.bm("tige", vert(p, 0.5), "mat", False)
    bande = o.bm("cotes_claires", ton(p.c[2], 1.0), feu(p, "satin"), False)
    fe = o.bm("feuille", vert(p, 0.75), "satin", False)
    e, L = p.epais ** 0.6, p.long

    def rayures(prof, c, n, lob=0, amp=0.0, r_=0.03, angles=None):
        vs = []
        for a in angles or [k / n * TAU + 0.4 for k in range(n)]:
            m = 1 - amp * (1 - abs(math.sin(lob * a / 2)) ** 0.5) if lob else 1
            vs += Objet.tube(bande, [V(c) + V((math.cos(a) * rr * m * 1.01, math.sin(a) * rr * m * 1.01, z)) for rr, z in prof[1:-1]],
                             lambda t: r_ if 0 < t < 1 else 0, 4)
        return vs

    if p.variante == 1:
        R, H = 0.78 * e, 1.05 * L ** 0.6
        lob = entre(p, 7, 10)
        prof = [(0, H * 0.1), (R * 0.45, 0), (R * 0.86, H * 0.14), (R, H * 0.48), (R * 0.9, H * 0.82), (R * 0.56, H * 0.98), (R * 0.2, H), (0, H * 0.88)]
        cotele(peau, prof, lob, 0.17, lob * 4)
        if p.lueur:
            yf = -R * 0.98
            for s in (-1, 1):
                grille(bande, [[V((s * 0.36, yf + 0.06, H * 0.55))], [V((s * 0.16, yf, H * 0.55))]])
                grille(bande, [[V((s * 0.4, yf + 0.08, H * 0.55)), V((s * 0.12, yf - 0.02, H * 0.55))], [V((s * 0.24, yf, H * 0.7))] ])
            grille(bande, [[V((x, yf - 0.03 + abs(x) * 0.15, H * (0.34 + abs(x) * 0.25 + (0.06 if i % 2 else 0)))) for i, x in enumerate((-0.4, -0.2, 0, 0.2, 0.4))],
                           [V((x * 0.85, yf - 0.02 + abs(x) * 0.15, H * (0.2 + abs(x) * 0.3))) for x in (-0.4, -0.2, 0, 0.2, 0.4)]])
        else:
            rayures(prof, (0, 0, 0), lob, r_=0.025, angles=[(2 * k + 1) / lob * math.pi + 0.001 for k in range(lob)])
        queue(tige, (0, 0, H * 0.9), 0.38, 0.11, 0.2)
        vrille(tige, (0.08, -0.08, H * 0.98), 1)
        feuille_simple(fe, (-0.08, 0, H * 0.98), (-0.85, -0.2, H * 1.08), 0.27, 0.16, (0, -0.4, 1), 7, 0.2)
    elif p.variante == 2:
        H = 1.65 * L
        prof = [(0, 0.02), (0.36, 0), (0.55, H * 0.13), (0.56, H * 0.27), (0.4, H * 0.45), (0.28, H * 0.62), (0.3, H * 0.78),
                (0.3, H * 0.9), (0.18, H * 0.98), (0, H)]
        prof = [(r * e, z) for r, z in prof]
        vs = Objet.tour(peau, prof, 16) + queue(tige, (0, 0, H * 0.98), 0.24, 0.08, 0.14)
        vs += rayures(prof, (0, 0, 0), entre(p, 4, 9), r_=0.02)
        for v in vs:
            v.co.x += 0.3 * (v.co.z / H) ** 2
        for _ in range(entre(p, 4, 14)):
            a, k = p.u(-2.5, -0.6), p.rng.randrange(2, 5)
            r, z = prof[k]
            grain(tige, (math.cos(a) * r * 1.0, math.sin(a) * r * 1.0, z + p.u(-0.08, 0.08)), (0, 0, 1), 0.025, 0.035)
        feuille_simple(fe, (0.2, 0.05, H * 0.95), (-0.55, -0.15, H * 1.02), 0.2, 0.15, (0, -0.4, 1), 7, 0.2)
        vrille(tige, (0.3, -0.05, H * 1.03), 1)
    elif p.variante == 3:
        R = 0.85 * e
        H = L ** 0.5
        lob = entre(p, 8, 11)
        prof = [(0, 0), (R * 0.55, H * 0.02), (R * 0.93, H * 0.16), (R, H * 0.3), (R * 0.82, H * 0.42), (R * 0.55, H * 0.45)]
        cotele(peau, prof + [(0, H * 0.45)], lob, 0.14, lob * 4)
        haut = [(0, H * 0.42), (R * 0.6, H * 0.45), (R * 0.56, H * 0.62), (R * 0.36, H * 0.76), (0, H * 0.82)]
        cotele(peau, haut, 5, 0.22, 20)
        for k in range(5):
            a = (2 * k + 1) / 5 * math.pi
            Objet.tube(bande, [(math.cos(a) * r * 0.8, math.sin(a) * r * 0.8, z + 0.012) for r, z in haut[1:-1]], effile(0.028, 0.015), 4)
        queue(tige, (0, 0, H * 0.82), 0.28, 0.1, 0.16)
        for _ in range(entre(p, 4, 14)):
            a = p.u(-2.8, -0.3)
            rond(bande, (math.cos(a) * R * p.u(0.8, 0.94), math.sin(a) * R * p.u(0.8, 0.94), H * 0.4), 0.055, 6, 3)
        feuille_simple(fe, (0.1, 0.1, H * 0.85), (0.95, -0.1, H * 1.0), 0.24, 0.16, (0, -0.4, 1), 7, 0.2)
    else:
        R, H = 0.72 * e, 1.1 * L ** 0.6
        a0, a1 = -math.pi * 0.28, math.pi * 1.22
        n = 18
        prof = [(R * 0.4, 0.0), (R * 0.86, H * 0.12), (R, H * 0.45), (R * 0.9, H * 0.8), (R * 0.55, H * 0.98), (R * 0.12, H * 0.94)]
        angles = [a0 + (a1 - a0) * i / n for i in range(n + 1)]
        mod = lambda a: 1 - 0.14 * (1 - abs(math.sin(4 * a)) ** 0.5)
        ext = [[V((math.cos(a) * r * mod(a), math.sin(a) * r * mod(a), z)) for a in angles] for r, z in prof]
        interieur = [[V((math.cos(a) * r * 0.82, math.sin(a) * r * 0.82, z)) for a in angles] for r, z in prof]
        grille(peau, ext)
        grille(bande, interieur)
        for j in (0, n):
            grille(bande, [[ext[i][j], interieur[i][j]] for i in range(len(prof))])
            grille(bande, [[interieur[i][j] for i in range(len(prof))], [V((0, 0, z * 0.6 + H * 0.2)) for r, z in prof]])
        for _ in range(entre(p, 10, 24)):
            a, rr = p.u(a0 - 1.0, a0 - 0.1), p.u(0.2, 0.62) * R
            j = p.rng.choice((0, n))
            d = V((math.cos(angles[j]), math.sin(angles[j]), 0))
            nm = V((-d.y, d.x, 0)) * (1 if j == n else -1)
            q = d * rr + V((0, 0, H * p.u(0.22, 0.68))) + nm * 0.03
            grain(fe, q, (p.u(-0.3, 0.3), 0, 1), 0.035, 0.065)
        queue(tige, (0, 0.12, H * 0.95), 0.3, 0.1, 0.18)
        coin = lambda a, r, z: V((0.45 + math.cos(a) * r, -0.62 + math.sin(a) * r * 0.55, z))
        arc = [-2.55 + 2.0 * i / 8 for i in range(9)]
        grille(peau, [[coin(a, 0.56, 0.02) for a in arc], [coin(a, 0.62, 0.16) for a in arc]])
        grille(bande, [[coin(a, 0.62, 0.16) for a in arc], [coin(a, 0.3, 0.27) for a in arc]])
        grille(bande, [[coin(a, 0.3, 0.27) for a in arc], [coin(a, 0.56, 0.02) for a in arc]])


@veg("gousse")
def gousse(o, p):
    cosse = o.bm("gousse", p.c[0], p.fini or ("brillant" if p.variante == 2 else "satin"), True)
    pois = o.bm("graines", mel(p.c[0], p.c[2], 0.6), feu(p, "satin"))
    tige = o.bm("tige", vert(p, 0.6), "mat", False)
    lien = o.bm("lien", p.c[1], "mat")
    e, L = p.epais, p.long

    if p.variante == 1:
        a, m, b = V((-0.95 * L, 0, 0.35)), V((0, 0, -0.05)), V((0.95 * L, 0, 0.8))
        c = bez(a, m, b, 12)
        l = lambda t: math.sin(math.pi * min(1, max(0, t * 0.94 + 0.03))) ** 0.55
        w = 0.33 * e
        rang = lambda dz, dy, k: [q + V((0, dy * l(i / 12), dz * l(i / 12) * k)) for i, q in enumerate(c)]
        grille(cosse, [rang(w * 0.3, -0.16, 1), rang(-w * 0.5, -0.22, 1), rang(-w, 0.02, 1), rang(-w * 0.3, 0.22, 1),
                       rang(w * 0.95, 0.24, 1), rang(w * 1.15, 0.13, 1)])
        n = entre(p, 5, 7)
        for i in range(n):
            t = 0.14 + 0.72 * i / (n - 1)
            k = int(round(t * 12))
            q = a.lerp(m, t).lerp(m.lerp(b, t), t)
            rond(pois, q + V((0, -0.04, 0.06)), 0.19 * e * (0.75 + 0.35 * math.sin(math.pi * t)) * L ** 0.3, 10, 7)
        Objet.tube(tige, bez(a, a + V((-0.18, 0, 0.04)), a + V((-0.22, 0, 0.3)), 5), 0.05, 6)
        for k in range(3):
            d = V((0.2 + 0.05 * k, -0.15, 0.14 - k * 0.14))
            feuille_simple(tige, a, a + d, 0.055, 0.1, n=3)
        vrille(tige, a + V((-0.15, 0, 0.2)), 1)
    elif p.variante == 2:
        n = entre(p, 2, 4)
        nd = V((0, 0.05, 1.5 * L))
        for i, (dx, l, y) in enumerate(((-0.55, 1.0, 0.0), (0.45, 0.92, -0.12), (0.02, 0.75, 0.18), (0.82, 0.62, 0.1))[:n]):
            a = nd + V((dx * 0.3, y, -0.18 - 0.05 * i))
            b = V((dx * 1.25 + 0.2, y, 1.5 * L * (1 - l) + 0.05))
            c = bez(a, V((dx * 0.95 - 0.1, y - 0.03, a.z * 0.5)), b, 10)
            Objet.tube(cosse, c, lambda t: 0.19 * e * (1 - t ** 2.2) * (0.7 + 0.3 * math.sin(math.pi * min(1, t * 2))), 9)
            vs = rond(tige, a, (0.15 * e, 0.15 * e, 0.1), 9, 4)
            Objet.tube(tige, bez(a, a.lerp(nd, 0.3) + V((0, 0, 0.16)), nd, 5), 0.038, 5)
            Objet.tube(pois, [q + V((0, -0.19 * e * (1 - (k / 10) ** 2.2), 0)) for k, q in enumerate(c)][2:7], fuseau(0.022, 0.1, 0.1), 4)
        Objet.tube(tige, [nd, nd + V((0.05, 0, 0.24))], 0.06, 6)
        for s in (-1, 1):
            feuille_simple(tige, nd, nd + V((s * 0.6, -0.1, 0.16)), 0.17)
    elif p.variante == 3:
        H = 1.85 * L
        n = entre(p, 5, 9)
        for i in range(n):
            x = i / (n - 1) - 0.5
            y = (i % 3) * 0.12 - 0.12
            top = V((x * 0.7 + p.u(-0.07, 0.07), y, H * p.u(0.9, 1.04)))
            c = lisser([V((x * 0.75, y, p.u(0, 0.12))), V((x * 0.26, y, H * 0.45)), top, top + V((x * 0.25 + 0.09, -0.02, 0.06))], 4)
            Objet.tube(cosse, c, lambda t: 0.065 * e * (1.0 if 0.05 < t < 0.9 else 0.45), 5)
        noeud(lien, (0, 0, H * 0.45), 0.2 + 0.05 * e, (1.2, 0.75), ep=0.05)
        for k in range(5):
            a = k / 5 * TAU
            lame(pois, bez((0.42, -0.45, 0.15), (0.42 + math.cos(a) * 0.14, -0.5, 0.15 + math.sin(a) * 0.14),
                           (0.42 + math.cos(a) * 0.34, -0.48, 0.15 + math.sin(a) * 0.34), 4), fuseau(0.09, 0.2, 0.0), (0, -1, 0.3), 0.03)
        rond(tige, (0.42, -0.53, 0.15), 0.07, 8, 5)
    else:
        H = 1.6 * L
        br = lisser([(-0.75, 0.05, H), (-0.15, 0.05, H + 0.14), (0.4, 0.05, H + 0.02), (0.8, 0.05, H + 0.16)], 4)
        Objet.tube(tige, br, effile(0.07, 0.035), 6)
        n = entre(p, 3, 4)
        for i in range(n):
            x = -0.55 + 1.15 * i / (n - 1)
            l = H * (0.9 - 0.14 * ((i * 2) % 3))
            a = V((x, -0.08, H - 0.02))
            c = bez(a, a + V((-0.2, -0.04, -l * 0.5)), a + V((0.14, 0, -l)), 14)
            gros = entre(p, 4, 6)
            Objet.tube(cosse, c, lambda t: 0 if t >= 1 else 0.11 * e * (0.72 + 0.42 * abs(math.sin(math.pi * gros * t))) * (1 - t ** 4 * 0.7), 7, 0.75)
            Objet.tube(tige, [c[-1], c[-1] + V((0.04, 0, -0.14))], effile(0.025), 4)
            Objet.tube(tige, [a + V((0, 0.1, 0.08)), a], 0.035, 5)
            rond(lien, a, (0.09, 0.09, 0.07), 8, 4)
            if p.lueur:
                for k in range(1, gros):
                    rond(pois, c[int(14 * (k - 0.5) / gros) + 1] + V((0, -0.1 * e, 0)), 0.045, 6, 3)
        for k, s in ((3, 1), (10, 1)):
            feuille_simple(tige, br[k], br[k] + V((s * 0.3, 0.1, 0.5)), 0.2)


@veg("tomate")
def tomate(o, p):
    peau = o.bm("tomate", p.c[0], p.fini or "brillant")
    tige = o.bm("calice", vert(p, 0.7), "mat", False)
    chair = o.bm("chair", mel(p.c[0], p.c[2], 0.5), "satin", False)
    pep = o.bm("pepins", ton(p.c[2], 1.3), feu(p, "satin"), False)
    e, L = p.epais ** 0.4, p.long ** 0.5

    def fruit(c, R, H, lob=5, amp=0.06, inc=0.0, calice=True):
        prof = [(0, H * 0.08), (R * 0.45, 0), (R * 0.85, H * 0.14), (R, H * 0.48), (R * 0.93, H * 0.78), (R * 0.62, H * 0.97), (R * 0.24, H), (0, H * 0.9)]
        vs = cotele(peau, prof, lob, amp, max(16, lob * 4))
        fil = []
        if calice:
            n = 5 if p.variante == 2 else entre(p, 5, 7)
            for k in range(n):
                a = k / n * TAU + 0.3
                d = V((math.cos(a), math.sin(a), 0))
                fil += lame(tige, bez((0, 0, H * 0.93), d * R * 0.4 + V((0, 0, H * 1.13)), d * R * 0.8 + V((0, 0, H * (0.93 + 0.1 * (k % 2)))), 3),
                            lambda t: R * 0.15 * (1 - t), (0, -0.2, 1), 0.02)
            fil += Objet.tube(tige, bez((0, 0, H * 0.92), (0, 0, H * 1.14), (R * 0.2, 0, H * 1.25), 4), R * 0.07, 5)
        Objet.transformer(vs + fil, c, (0, inc, 0))
        for _ in range(1 if p.variante == 2 else int(p.detail * 3) + 1):
            rond(pep, V(c) + V((-R * p.u(0.35, 0.55), -R * 0.82, H * p.u(0.62, 0.72))), (R * 0.055, R * 0.03, R * 0.075), 6, 3)

    if p.variante == 1:
        fruit((0, 0, 0), 0.8 * e, 1.25 * L * e, entre(p, 5, 7), 0.07)
        feuille_simple(tige, (0.3, -0.4, 0.05), (1.1, -0.55, 0.3), 0.2, 0.1, (0, 0, 1), 7, 0.3)
    elif p.variante == 2:
        br = lisser([(-0.95, 0.05, 1.35 * L), (-0.35, 0.05, 1.45 * L), (0.3, 0.05, 1.15 * L), (0.8, 0.05, 1.05 * L)], 4)
        Objet.tube(tige, br, effile(0.07, 0.035), 6)
        for q, x, z, R in ((br[2], -0.62, 0.42, 0.42), (br[7], 0.05, 0.2, 0.44), (br[11], 0.7, 0.3, 0.34)):
            c = (x, -0.05 - (x == 0.05) * 0.15, z * L)
            fruit(c, R * e, R * 1.55 * L * e, 5, 0.04)
            Objet.tube(tige, bez(q, V((x + 0.1, c[1], q.z)), V(c) + V((R * 0.15, 0, R * 1.9 * L * e)), 5), 0.035, 5)
        for x, s in ((-0.95, -1), (0.8, 1)):
            feuille_simple(tige, (x, 0.05, 1.35 * L if s < 0 else 1.05 * L), (x + s * 0.3, -0.1, (1.35 * L if s < 0 else 1.05 * L) + 0.45), 0.18, 0.1, (0, -1, 0.3), 6, 0.35)
    elif p.variante == 3:
        R, H = 0.78 * e, 1.3 * L
        lob = entre(p, 8, 12)
        prof = [(0, 0), (R * 0.22, H * 0.04), (R * 0.68, H * 0.24), (R * 0.98, H * 0.55), (R, H * 0.74), (R * 0.76, H * 0.92), (R * 0.3, H * 0.95), (0, H * 0.84)]
        vs = cotele(peau, prof, lob, 0.2, lob * 4)
        for k in range(6):
            a = k / 6 * TAU
            d = V((math.cos(a), math.sin(a), 0))
            lame(tige, bez((0, 0, H * 0.88), d * R * 0.45 + V((0, 0, H * 1.08)), d * R * 0.9 + V((0, 0, H * 0.96)), 5),
                 lambda t: R * 0.13 * (1 - t), (0, -0.2, 1), 0.025)
        queue(tige, (0, 0, H * 0.88), 0.3, 0.07, 0.12)
        for _ in range(entre(p, 3, 10)):
            a = p.u(-2.4, -0.8)
            Objet.tube(chair, [(math.cos(a) * R * rr, math.sin(a) * R * rr, H * z) for rr, z in ((0.93, 0.82), (1.0, 0.7), (0.96, 0.55))],
                       fuseau(0.02, 0.1, 0.1), 4)
        rond(pep, (-R * 0.45, -R * 0.82, H * 0.7), (0.05, 0.03, 0.1), 6, 4)
    else:
        R = 0.72 * e
        fruit((-0.4, 0.25, 0), R * 0.95, R * 1.6 * L, 6, 0.05)
        c = V((0.45, -0.3, R * 0.7))
        axe = V((0.1, -0.75, 0.65)).normalized()
        u = axe.orthogonal().normalized()
        if u.x < 0:
            u.negate()
        w = axe.cross(u)
        cerc = lambda rr, h, n=24: [c + (u * math.cos(i / n * TAU) + w * math.sin(i / n * TAU)) * rr + axe * h for i in range(n)]
        grille(peau, [[c - axe * R * 0.55], cerc(R * 0.55, -R * 0.46), cerc(R * 0.84, -R * 0.2), cerc(R * 0.86, 0.0), cerc(R * 0.74, 0.012)], True)
        grille(chair, [cerc(R * 0.74, 0.012), [c + axe * 0.025]], True)
        loges = entre(p, 3, 5)
        for k in range(loges):
            a = k / loges * TAU + 0.5
            d = u * math.cos(a) + w * math.sin(a)
            t = axe.cross(d)
            q = c + d * R * 0.42 + axe * 0.035
            grille(peau, [[q + d * R * 0.24], [q + t * R * 0.21, q - t * R * 0.21], [q - d * R * 0.17]])
            for j in range(4):
                grain(pep, q + d * R * p.u(-0.06, 0.12) + t * R * (j - 1.5) * 0.085 + axe * 0.03, d, 0.03, 0.055)


@veg("epis")
def epis(o, p):
    rafle = o.bm("rafle", ton(p.c[0], 0.75), "mat")
    grains = o.bm("grains", p.c[0], feu(p, p.fini or "brillant"), False)
    spathe = o.bm("spathes", vert(p, 0.45), "satin", False)
    soie = o.bm("soies", ton(p.c[2], 1.1), "satin", False)
    e, L = p.epais ** 0.6, p.long

    def mais(c, h, r, inc, ferme=False, cols=12):
        rafl, gr, sp, so = [], [], [], []
        ray = lambda t: r * (0.55 + 0.45 * math.sin(math.pi * (0.15 + 0.62 * t))) * (1 if t < 0.82 else 1 - (t - 0.82) * 3.6)
        rafl += Objet.tube(rafle, [(0, 0, h * t) for t in (0, 0.15, 0.35, 0.55, 0.75, 0.9, 1)], lambda t: ray(t) * 0.82, 10)
        rangs = entre(p, 9, 12) if p.variante == 1 else entre(p, 6, 8)
        for j in range(cols):
            a = j / cols * TAU
            if math.sin(a) > (0.3 if not ferme else -0.2):
                continue
            for i in range(rangs):
                t = 0.06 + 0.9 * (i + 0.5 * (j % 2)) / rangs
                rr = ray(min(1, t))
                gr += grain(grains, (math.cos(a) * rr * 0.92, math.sin(a) * rr * 0.92, h * t), (0, 0, 1), rr * 0.3, h / rangs * 0.62)
        angles = (-0.15, -3.0, -5.2, 1.6) if not ferme else (-0.5, -2.65, -4.0, -5.5, 1.57)
        for k, a in enumerate(angles):
            d = V((math.cos(a), math.sin(a), 0))
            if ferme:
                pts = lisser([V((0, 0, 0)), d * r * 1.15 + V((0, 0, h * 0.35)), d * r * 1.05 + V((0, 0, h * 0.68)), d * r * 0.4 + V((0, 0, h * (1.02 + 0.05 * (k % 2))))], 2)
                sp += lame(spathe, pts, lambda t: r * 0.75 * math.sin(math.pi * min(1, t * 0.82 + 0.16)) if t < 1 else 0, d, 0.035)
            else:
                pts = lisser([V((0, 0, -0.02)), d * r * 1.2 + V((0, 0, h * 0.22)), d * r * 1.55 + V((0, 0, h * 0.55)), d * r * 2.4 + V((0, 0, h * (0.62 - 0.08 * (k % 2))))], 2)
                sp += lame(spathe, pts, lambda t: r * 0.6 * math.sin(math.pi * min(1, t * 0.82 + 0.16)) if t < 1 else 0, d, 0.035)
        for k in range(entre(p, 3, 6)):
            a = k * 2.4
            q = V((0, 0, h * 0.97))
            so += Objet.tube(soie, bez(q, q + V((math.cos(a) * 0.08, math.sin(a) * 0.08, 0.28)),
                                       q + V((math.cos(a) * 0.3, math.sin(a) * 0.3, p.u(0.1, 0.32))), 4), effile(0.016), 3)
        sp += Objet.tube(spathe, [(0, 0, 0.04), (0.02, 0, -0.18)], 0.08, 7)
        Objet.transformer(rafl + gr + sp + so, c, (0, inc, 0))

    if p.variante == 1:
        mais((-0.1, 0, 0), 1.7 * L, 0.34 * e, 0.22)
    elif p.variante == 2:
        mais((-0.15, 0.1, 0), 1.45 * L, 0.27 * e, -0.45, False, 8)
        mais((0.15, -0.15, 0), 1.3 * L, 0.25 * e, 0.55, False, 8)
        noeud(soie, (0, -0.02, 0.1), 0.19, (1.1, 0.9), ep=0.035, pendants=False)
    elif p.variante == 3:
        mais((-0.22, 0, 0.05), 1.65 * L, 0.33 * e, 0.6, True)
        mais((0.45, -0.25, 0.0), 0.8 * L, 0.2 * e, -0.35, False, 8)
    else:
        H = 1.9 * L
        for x, h, inc, y in ((0, 1.0, 0.05, 0.0), (-0.3, 0.8, -0.28, 0.1), (0.34, 0.68, 0.36, -0.12))[:entre(p, 2, 3)]:
            top = V((x + inc * H * h, y, H * h))
            pied = V((x * 0.3, y, 0))
            zc = top - (top - pied) * 0.4
            Objet.tube(rafle, lisser([pied, pied.lerp(zc, 0.5) + V((-inc * 0.15, 0, 0)), zc, top], 4), 0.035, 5)
            d = (top - zc).normalized()
            l = (top - zc).length
            r = 0.15 * e
            Objet.tube(rafle, [zc, zc + d * l * 0.5, top], lambda t: r * 0.7 if 0 < t < 1 else 0.02, 8)
            u = d.cross(V((0, 1, 0))).normalized()
            w = d.cross(u)
            for i in range(entre(p, 7, 10)):
                t = (i + 0.3) / entre(p, 7, 10)
                for j in range(5):
                    a = j / 5 * TAU + i * 0.62
                    n_ = u * math.cos(a) + w * math.sin(a)
                    if n_.y > 0.7:
                        continue
                    grain(grains, zc + d * l * t + n_ * r * (0.9 - 0.3 * t), d + n_ * 0.35, r * 0.34, l * 0.075)
            Objet.tube(soie, [top, top + d * 0.2], effile(0.02), 3)
        for s in (-1, 1):
            lame(spathe, lisser([(0, 0, 0.05), (s * 0.3, -0.1, H * 0.34), (s * 0.55, -0.15, H * 0.45), (s * 0.82, -0.2, H * 0.34)], 3),
                 lambda t: 0.1 * e * math.sin(math.pi * min(1, t * 0.85 + 0.1)) if t < 1 else 0, (0, -1, 0.5))


@veg("epice_bol")
def epice_bol(o, p):
    bol = o.bm("bol", p.c[1], "satin")
    ep = o.bm("epice", p.c[0], feu(p, p.fini or "mat"), False)
    acc = o.bm("eclats", p.c[2], "satin", False)
    orn = o.bm("ornement", ton(p.c[1], 0.62), "mat", False)
    R = 0.72
    H = 0.55 * p.long ** 0.7
    ev = 0.06 * p.epais
    prof = [(0, 0.02), (R * 0.5, 0.0), (R * 0.55, 0.08), (R * 0.82, H * 0.45), (R, H), (R - ev * 0.3, H + ev * 0.6), (R - ev * 1.6, H), (R * 0.74, H * 0.62), (0, H * 0.6)]
    Objet.tour(bol, prof, 18)
    tore(orn, (0, 0, H * 0.72), R * 0.915, 0.028, (0, 0, 1), 18, 4)
    for k in range(entre(p, 5, 11)):
        a = -math.pi / 2 + (k - (entre(p, 5, 11) - 1) / 2) * 0.27
        grain(orn, (math.cos(a) * R * 0.83, math.sin(a) * R * 0.83, H * 0.47), (0, 0, 1), 0.05, 0.085)
    ri = R - ev * 1.7

    def dome(h, bosse):
        rangs = [[(ri, 0.0), (ri * 0.75, h * 0.45), (ri * 0.42, h * 0.82), (ri * 0.12, h), (0, h * 1.02)][i] for i in range(5)]
        vs = Objet.tour(ep, rangs, 16, (0, 0, H - 0.03))
        for v in vs:
            if 0.05 < math.hypot(v.co.x, v.co.y) < ri * 0.9:
                v.co.z += p.u(-bosse, bosse)

    def anis(c, r, a0=0.0, rot=(0.45, 0, 0)):
        vs = []
        for k in range(8):
            a = k / 8 * TAU + a0
            d = V((math.cos(a), math.sin(a), 0))
            vs += lame(acc, [(0, 0, 0), d * r * 0.55, d * r + V((0, 0, r * 0.12))], lambda t: r * 0.2 if t == 0.5 else r * 0.06 if t == 0 else 0, (0, 0, 1), r * 0.16)
        vs += rond(orn, (0, 0, r * 0.14), r * 0.17, 8, 4)
        Objet.transformer(vs, c, rot)

    def baton(c, l, ang, r=0.07):
        d = V((math.cos(ang), math.sin(ang), 0.14)).normalized() * l / 2
        Objet.tube(acc, [V(c) - d, V(c) + d], r, 8)
        for s in (-1, 1):
            tore(orn, V(c) + d * s * 1.01, r * 0.58, r * 0.2, d, 8, 3)

    if p.variante == 1:
        dome(0.58 * p.long ** 0.5, 0.025)
        anis((0.12, -0.34, H + 0.36 * p.long ** 0.5), 0.22)
        for _ in range(entre(p, 5, 18)):
            a = p.u(-2.8, -0.3)
            q = p.u(0.95, 1.3)
            rond(ep, (math.cos(a) * R * q, math.sin(a) * R * q, 0.03), p.u(0.025, 0.05), 6, 3)
    elif p.variante == 2:
        dome(0.16, 0.03)
        for c, a, k in (((-0.24, 0.05, H + 0.2), 1.0, 1.0), ((-0.08, 0.12, H + 0.3), 0.55, 1.0), ((0.05, 0.2, H + 0.24), 1.9, 0.85)):
            baton(c, 0.95 * k, a)
        anis((0.28, -0.2, H + 0.24), 0.34)
        anis((-0.32, -0.3, H + 0.17), 0.22, 0.4)
        anis((0.66, -0.68, 0.06), 0.24, 0.2, (0.15, 0, 0))
    elif p.variante == 3:
        dome(0.3, 0.02)
        for i in range(entre(p, 20, 30)):
            rr = ri * 0.88 * math.sqrt((i + 0.5) / entre(p, 20, 30))
            a = i * 2.39996
            h = H + 0.3 * (1 - (rr / ri) ** 2)
            rond(acc if i % 3 == 0 else ep, (math.cos(a) * rr, math.sin(a) * rr, h + 0.03), 0.105, 6, 3)
        for _ in range(entre(p, 3, 7)):
            a = p.u(-2.6, -0.5)
            rond(acc, (math.cos(a) * R * p.u(0.95, 1.25), math.sin(a) * R * p.u(0.95, 1.25), 0.07), 0.095, 6, 3)
    else:
        dome(0.36, 0.035)
        h = H + 0.3
        Objet.tube(orn, lisser([(0.1, 0.02, h - 0.05), (0.42, 0.0, h + 0.28), (0.85, -0.02, h + 0.55)], 3), lambda t: 0.06 + 0.02 * t, 8)
        vs = Objet.tour(orn, [(0, 0), (0.18, 0.03), (0.24, 0.13), (0.2, 0.14), (0.15, 0.07), (0, 0.06)], 12)
        Objet.transformer(vs, (0.02, -0.05, h - 0.08), (0.2, -0.5, 0))
        rond(ep, (0.0, -0.06, h + 0.03), (0.15, 0.13, 0.1), 10, 5)
        for x, a in ((-0.75, 0.5), (-0.6, -0.2)):
            baton((x, -0.6, 0.08), 0.7, a, 0.075)


# ---------------------------------------------------------------- poissons et crustacés

def oeil(o, blanc, noir, q, r):
    q = V(q)
    rond(blanc, q, (r, r * 0.6, r), 8, 5)
    rond(noir, q + V((-r * 0.1, -r * 0.52, 0)), (r * 0.55, r * 0.3, r * 0.55), 7, 4)


@veg("poisson")
def poisson(o, p):
    corps = o.bm("corps", p.c[0], p.fini or "brillant")
    nag = o.bm("nageoires", p.c[1], "satin", False)
    ventre = o.bm("ventre", p.c[2], feu(p, "satin"), False)
    noir = o.bm("yeux", (24, 22, 28), "brillant")
    e, L = p.epais, p.long
    # profil : (x, demi-hauteur haute, demi-hauteur basse) ; tête à gauche
    profils = {
        1: [(-1.0, 0.0, 0.0), (-0.86, 0.14, 0.12), (-0.6, 0.3, 0.26), (-0.2, 0.38, 0.32), (0.25, 0.32, 0.27), (0.6, 0.17, 0.14), (0.82, 0.1, 0.09)],
        2: [(-0.68, -0.02, 0.04), (-0.56, 0.24, 0.24), (-0.34, 0.54, 0.48), (0.0, 0.66, 0.6), (0.3, 0.5, 0.45), (0.52, 0.19, 0.17), (0.68, 0.11, 0.1)],
        3: [(-1.2, 0.02, 0.02), (-0.95, 0.15, 0.14), (-0.66, 0.31, 0.27), (-0.2, 0.34, 0.31), (0.3, 0.33, 0.29), (0.68, 0.21, 0.19), (0.95, 0.1, 0.1)],
        4: [(-0.82, -0.06, 0.16), (-0.74, 0.32, 0.42), (-0.45, 0.55, 0.52), (-0.1, 0.54, 0.45), (0.22, 0.32, 0.27), (0.48, 0.14, 0.13), (0.68, 0.09, 0.09)],
    }
    prof = [(x * L, h * e ** 0.6, b * e ** 0.6) for x, h, b in profils[p.variante]]
    large = (0.5, 0.36, 0.7, 0.62)[p.variante - 1]
    ondul = lambda x: math.sin(x * 2.6) * 0.2 if p.variante == 3 else 0.0
    cz = 0.8

    def haut(x, k=1):
        for (x0, h0, _), (x1, h1, _) in zip(prof, prof[1:]):
            if x0 <= x <= x1:
                return cz + ondul(x) + (h0 + (h1 - h0) * (x - x0) / (x1 - x0)) * k
        return cz + ondul(x)

    def bas(x, k=1):
        for (x0, _, b0), (x1, _, b1) in zip(prof, prof[1:]):
            if x0 <= x <= x1:
                return cz + ondul(x) - (b0 + (b1 - b0) * (x - x0) / (x1 - x0)) * k
        return cz + ondul(x)

    def largeur(x):
        return (haut(x) - bas(x)) / 2 * large

    n = 14
    rangs, rv = [], []
    for x, h, b in prof:
        c = cz + ondul(x) + (h - b) / 2
        r = (h + b) / 2
        rangs.append([V((x, math.cos(k / n * TAU) * r * large, c + math.sin(k / n * TAU) * r)) for k in range(n)]
                     if r > 0.005 else [V((x, 0, c))])
        rv.append([V((x, math.cos(a) * r * large * 1.035, c + math.sin(a) * r * 1.035))
                   for a in (math.pi + math.pi * k / 6 for k in range(7))] if r > 0.005 else [V((x, 0, c))])
    grille(corps, rangs, True, True)
    grille(ventre, rv[1:-1])

    def nageoire(pts_base, pts_bout, y=0.0, rayons=True):
        a = [V((x, y, z)) for x, z in pts_base]
        b = [V((x, y, z)) for x, z in pts_bout]
        for d in (-0.018, 0.018):
            grille(nag, [[q + V((0, d, 0)) for q in a], [q.lerp(w, 0.55) + V((0, d * 0.8, 0)) for q, w in zip(a, b)], b])
        if rayons:
            for q, w in zip(a, b):
                Objet.tube(nag, [q + V((0, -0.022, 0)), w + V((0, -0.022, 0))], effile(0.022, 0.006), 3)

    xq = prof[-1][0]
    zq = cz + ondul(xq)
    g = 1.0 + 0.3 * p.detail
    # queue
    queue_ = {1: [(0.42, 0.42), (0.3, 0.16), (0.2, 0.0), (0.3, -0.16), (0.42, -0.42)],
              2: [(0.36, 0.45), (0.34, 0.22), (0.3, 0.0), (0.34, -0.22), (0.36, -0.45)],
              3: [(0.3, 0.22), (0.42, 0.14), (0.46, 0.0), (0.42, -0.14), (0.3, -0.22)],
              4: [(0.45, 0.4), (0.55, 0.22), (0.6, 0.0), (0.55, -0.22), (0.45, -0.4)]}[p.variante]
    nageoire([(xq - 0.06, zq + d) for d in (0.08, 0.045, 0.0, -0.045, -0.08)], [(xq + dx * g, zq + dz * g) for dx, dz in queue_])
    m = entre(p, 4, 6)
    xs = lambda a, b: [a + (b - a) * i / (m - 1) for i in range(m)]
    if p.variante == 1:
        x = xs(-0.4 * L, 0.12 * L)
        nageoire([(q, haut(q, 0.9)) for q in x], [(q + 0.2 + 0.02 * i, haut(q) + 0.28 - i * 0.04) for i, q in enumerate(x)])
        x = xs(0.2 * L, 0.45 * L)
        nageoire([(q, bas(q, 0.85)) for q in x], [(q + 0.18, bas(q) - 0.18 + i * 0.015) for i, q in enumerate(x)])
    elif p.variante == 2:
        x = xs(-0.3 * L, 0.45 * L)
        nageoire([(q, haut(q, 0.9)) for q in x], [(q + 0.14, haut(q) + (0.3 if i % 2 == 0 else 0.2) - i * 0.015) for i, q in enumerate(x)])
        x = xs(-0.02 * L, 0.48 * L)
        nageoire([(q, bas(q, 0.9)) for q in x], [(q + 0.12, bas(q) - 0.24 + i * 0.02) for i, q in enumerate(x)])
    elif p.variante == 3:
        x = xs(-0.3 * L, 0.95 * L)
        nageoire([(q, haut(q, 0.85)) for q in x], [(q + 0.14, haut(q) + 0.14 + (i == m - 2) * 0.08) for i, q in enumerate(x)])
        x = xs(0.0, 0.95 * L)
        nageoire([(q, bas(q, 0.85)) for q in x], [(q + 0.14, bas(q) - 0.12) for q in x])
    else:
        x = xs(-0.35 * L, 0.35 * L)
        nageoire([(q, haut(q, 0.9)) for q in x], [(q + 0.06 + 0.04 * i, haut(q) + (0.45 if i % 2 == 0 else 0.22)) for i, q in enumerate(x)])
        x = xs(-0.1 * L, 0.3 * L)
        nageoire([(q, bas(q, 0.9)) for q in x], [(q + 0.2, bas(q) - 0.26) for q in x])
        t = V((-0.6 * L, 0, haut(-0.6 * L)))
        tige = bez(t, t + V((-0.05, 0, 0.55)), t + V((-0.5, -0.05, 0.35)), 8)
        Objet.tube(nag, tige, 0.025, 5)
        rond(ventre, tige[-1] + V((0, 0, -0.06)), 0.11, 10, 6)
    # tête : ouïe, bouche, œil, nageoire latérale
    x0 = prof[0][0]
    lx = prof[-1][0] - x0
    xo = x0 + lx * (0.15 if p.variante != 4 else 0.2)
    xg = x0 + lx * (0.27 if p.variante != 4 else 0.38)
    Objet.tube(nag, [V((xg + math.sin(t * math.pi) * 0.1, -largeur(xg) * math.cos((t - 0.5) * 2.2) - 0.025, bas(xg, 0.8) + (haut(xg, 0.8) - bas(xg, 0.8)) * t))
                     for t in (i / 8 for i in range(9))], lambda t: 0.028 if 0 < t < 1 else 0.008, 4)
    r_oeil = (0.1, 0.12, 0.075, 0.13)[p.variante - 1]
    zo = cz + ondul(xo) + (haut(xo) - cz) * 0.3
    for s in (-1, 1):
        q = V((xo, s * (largeur(xo) * 0.93), zo))
        if s < 0:
            oeil(o, ventre, noir, q, r_oeil)
        else:
            rond(noir, q, r_oeil * 0.6, 8, 4)
    xb = x0 + lx * 0.02
    zb = (haut(xb) + bas(xb)) / 2 - 0.02
    xe = x0 + lx * (0.16 if p.variante != 4 else 0.25)
    bouche = [V((xb - 0.01, -largeur(xb) - 0.01, zb)), V(((xb + xe) / 2, -largeur((xb + xe) / 2) - 0.02, zb - 0.04)), V((xe, -largeur(xe) * 0.95 - 0.02, bas(xe, 0.45)))]
    Objet.tube(nag, bouche, effile(0.028, 0.012), 4)
    if p.variante == 4:
        for i in range(entre(p, 4, 7)):
            t = (i + 0.5) / entre(p, 4, 7)
            q = bouche[0].lerp(bouche[1], t * 2) if t < 0.5 else bouche[1].lerp(bouche[2], t * 2 - 1)
            grain(ventre, q + V((0, -0.035, 0.03)), (0, 0, 1), 0.028, 0.085)
    lame(nag, bez((xg + 0.07, -largeur(xg + 0.07) - 0.02, cz - 0.08), (xg + 0.3, -largeur(xg) - 0.18, cz - 0.1),
                  (xg + 0.42, -largeur(xg) - 0.14, cz - 0.34), 5), lambda t: 0.13 * math.sin(math.pi * (0.1 + 0.75 * t)) if t < 1 else 0, (0, -1, 0.2), 0.02)
    # taches et raies
    if p.variante == 3:
        dresser = Matrix.Translation((0, 0, cz)) @ Matrix.Rotation(0.42, 4, "Y") @ Matrix.Translation((0, 0, -cz))
    for i in range(entre(p, 4, 16)):
        x = p.u(xg + 0.2 * lx * 0.5, x0 + lx * 0.85)
        h = p.u(0.15, 0.75)
        z = cz + ondul(x) + (haut(x) - cz - ondul(x)) * h
        y = -largeur(x) * math.sqrt(max(0.05, 1 - h * h))
        if p.variante == 2 and i < 4:
            x = x0 + lx * (0.42 + 0.13 * i)
            Objet.tube(nag, [V((x + a * 0.04, -largeur(x) * math.sqrt(1 - a * a) - 0.018, cz + (haut(x) - cz) * a)) for a in (0.95, 0.6, 0.2, -0.2)],
                       effile(0.05, 0.012), 4)
        else:
            rond(nag, (x, y, z), (0.045, 0.02, 0.04), 6, 3)
    if p.variante == 3:  # poisson effilé présenté en diagonale, il remplit mieux l'icône
        for bm, *_ in o.parties.values():
            for v in bm.verts:
                v.co = dresser @ v.co


@veg("crustace")
def crustace(o, p):
    car = o.bm("carapace", p.c[0], p.fini or "brillant")
    patte = o.bm("pattes", mel(p.c[0], p.c[1], 0.45), "satin", False)
    noir = o.bm("yeux", (24, 22, 28), "brillant")
    acc = o.bm("accents", p.c[2], feu(p, "satin"), False)
    e, L = p.epais, p.long

    def pince(q, r, ang, k=1.0):
        q = V(q)
        d = V((math.cos(ang), 0, math.sin(ang)))
        nm = V((-d.z, 0, d.x))
        vs = rond(car, (0, 0, 0), (r * 1.15 * k, r * 0.6 * k, r * 0.82 * k), 10, 6)
        Objet.transformer(vs, q, (0, -ang, 0))
        sens = 1 if nm.z > 0 else -1
        for s, m, bm_ in ((sens, 1.0, car), (-sens, 0.62, acc)):
            a = q + d * r * 0.6 * k + nm * s * r * 0.4 * k
            c = bez(a, a + d * r * 0.95 * k + nm * s * r * 0.55 * k * m, q + d * r * (1.9 + 0.3 * m) * k + nm * s * r * 0.08 * k, 5)
            Objet.tube(bm_, c, effile(r * 0.38 * k * m), 6)

    def jambe(a, b, c, r):
        Objet.tube(patte, [a, b], r, 6)
        Objet.tube(patte, [b, c], effile(r * 0.95), 6)
        rond(acc, b, r * 1.2, 5, 3)

    def antenne(a, m, b):
        Objet.tube(patte, bez(a, m, b, 8), effile(0.028, 0.008), 4)

    if p.variante == 1:
        R = 0.6
        z = 0.62
        rond(car, (0, 0, z), (R * L ** 0.5, R * 0.75, R * 0.62 * e ** 0.5), 16, 9)
        for i in range(-3, 4):
            x = i * R * 0.24 * L ** 0.5
            grain(car, (x, -R * 0.45, z + R * 0.45 * e ** 0.5 - abs(i) * 0.03), (i * 0.2, -0.3, 1), 0.06, 0.09 + 0.05 * p.detail)
        for s in (-1, 1):
            ep = V((s * R * 0.55, -R * 0.45, z - 0.12))
            coude = V((s * R * 1.55, -R * 0.5, z - 0.02))
            Objet.tube(patte, [ep, coude], 0.12 * e, 8)
            Objet.tube(patte, [coude, V((s * R * 1.5, -R * 0.62, z + 0.3))], 0.11 * e, 8)
            pince((s * R * 1.42, -R * 0.65, z + 0.48), 0.24 * e ** 0.6, math.pi / 2 + s * 0.45, 1.0 if s > 0 else 1.18)
            for i in range(3):
                a = V((s * R * 0.75 * L ** 0.5, i * 0.15 - 0.12, z - 0.12))
                b = a + V((s * (0.48 - i * 0.02), i * 0.1 - 0.05, 0.12 - i * 0.06))
                jambe(a, b, b + V((s * (0.2 - i * 0.02), -0.05, -0.55 + i * 0.04)), 0.07 * e)
            Objet.tube(patte, [(s * 0.14, -R * 0.66, z + 0.14), (s * 0.19, -R * 0.82, z + 0.42)], 0.04, 6)
            oeil(o, acc, noir, (s * 0.2, -R * 0.86, z + 0.47), 0.085)
        for k in range(entre(p, 3, 8)):
            a, b = p.u(-0.75, 0.75), p.u(0.1, 0.75)
            rond(acc, (a * R * L ** 0.5 * 0.9, -R * 0.72 * math.sqrt(max(0, 1 - a * a - b * b)) - 0.02, z + b * R * 0.62 * e ** 0.5), 0.038, 6, 3)
    elif p.variante == 2:
        pts = lisser([(-0.45, 0, 0.78), (0.05, 0, 0.72), (0.5 * L, 0, 0.55), (0.85 * L, 0, 0.3)], 4)
        Objet.tube(patte, pts, lambda t: 0.22 * e * (1 - t * 0.45), 8)
        for i in range(entre(p, 4, 6)):
            k = 2 + int(i * 9 / entre(p, 4, 6))
            d = (pts[k + 1] - pts[k]).normalized()
            r = 0.25 * e * (1 - k / (len(pts) - 1) * 0.45)
            Objet.tube(car, [pts[k], pts[k] + d * 0.15], lambda t: r * (1.03 - 0.12 * t), 12)
        fin = pts[-1]
        for a in (-0.3, -0.95, -1.6):
            feuille_simple(car, fin, fin + V((math.cos(a) * 0.45, 0, math.sin(a) * 0.45)), 0.13, 0.05, (0, -1, 0.2), 5)
        tete = lisser([(-0.45, 0, 0.78), (-0.7, 0, 0.86), (-0.95, 0, 0.88), (-1.18, 0, 0.95)], 3)
        Objet.tube(car, tete, lambda t: 0.26 * e * (1 - t ** 2 * 0.9), 10)
        for s, y in ((1, 0.18), (-1, -0.28)):
            a = V((-0.6, y * 0.6, 0.7))
            b = V((-0.95, y, 0.52 + s * 0.14))
            Objet.tube(patte, [a, b], 0.085 * e, 7)
            pince((-1.18, y - 0.03, 0.66 + s * 0.3), 0.21 * e ** 0.6, math.pi - 0.55 * s - 0.25, 1.0 if s < 0 else 0.85)
            Objet.tube(patte, [b, (-1.1, y, 0.62 + s * 0.22)], 0.08 * e, 7)
            antenne((-1.05, y * 0.2, 1.0), (-0.5, y * 0.4, 1.75 + s * 0.1), (0.6, y * 1.4, 1.5 + s * 0.2))
        oeil(o, acc, noir, (-0.9, -0.22, 1.02), 0.085)
        for i in range(3):
            a = V((-0.4 + i * 0.25, -0.1, 0.62))
            jambe(a, a + V((-0.06, -0.18, -0.2)), a + V((-0.14, -0.22, -0.55)), 0.045)
    elif p.variante == 3:
        n = 18
        cz = 0.9
        arc = lambda t: (-0.2 + t * 4.5 * min(1.12, L ** 0.35))
        pt = lambda t: V((math.cos(arc(t) + 1.75) * 0.68 * L ** 0.3, 0, cz + math.sin(arc(t) + 1.75) * 0.68))
        pts = [pt(i / n) for i in range(n + 1)]
        ray = lambda t: 0.29 * e ** 0.7 * (1 - t * 0.72)
        Objet.tube(car, pts, ray, 12)
        for i in range(entre(p, 4, 7)):
            t = 0.18 + 0.66 * i / entre(p, 4, 7)
            k = int(t * n)
            d = (pts[k + 1] - pts[k]).normalized()
            Objet.tube(acc, [pts[k] - d * 0.02, pts[k] + d * 0.028], ray(t) * 1.06, 12, bouts=False)
        fin = pts[-1]
        d = (pts[-1] - pts[-2]).normalized()
        nm = V((-d.z, 0, d.x))
        for s in (-1, 0, 1):
            feuille_simple(patte, fin, fin + (d + nm * s * 0.6).normalized() * 0.45, 0.11, 0.05, (0, -1, 0.2), 5)
        h = pts[0]
        d0 = (pts[0] - pts[1]).normalized()
        grain(car, h + d0 * 0.25 + V((0, 0, 0.1)), d0 + V((0, 0, 0.45)), 0.09, 0.34)
        oeil(o, acc, noir, h + V((0.08, -0.27 * e ** 0.7, 0.1)), 0.095)
        for s, k in ((1, 1.35), (-1, 1.0)):
            antenne(h + d0 * 0.15, h + d0 * 0.9 * k + V((0, 0, 0.35 * s)), h + V((0.5 * k, -0.2, -1.05 - 0.25 * s)))
        for i in range(entre(p, 4, 7)):
            t = 0.06 + i * 0.075
            k = int(t * n)
            a = pts[k]
            d = (V((0, 0, cz)) - a).normalized()
            jambe(a + d * ray(t) * 0.8, a + d * (ray(t) + 0.2) + V((-0.06, -0.08, 0)), a + d * (ray(t) + 0.34) + V((0.04, -0.1, -0.16)), 0.032)
    else:
        z = 0.95 * L ** 0.3
        rond(car, (0, 0, z), (0.34, 0.3, 0.3 * e ** 0.5), 14, 8)
        rond(car, (0.28, 0.1, z + 0.14), (0.38, 0.33, 0.33 * e ** 0.5), 14, 8)
        for s in (-1, 1):
            for i in range(4):
                a = V((s * 0.24, i * 0.12 - 0.12, z - 0.03))
                b = a + V((s * (0.5 + i * 0.06), (i - 1.5) * 0.12, (0.62 - i * 0.14) * L))
                c = V((s * (1.0 + i * 0.12) * L ** 0.4, (i - 1.5) * 0.2, 0.0 + i * 0.03))
                jambe(a, b, c, 0.06 * e)
            a = V((s * 0.18, -0.25, z - 0.08))
            Objet.tube(patte, [a, a + V((s * 0.26, -0.22, -0.2))], 0.07 * e, 7)
            pince(a + V((s * 0.27, -0.28, -0.34)), 0.14 * e ** 0.5, -math.pi / 2 + s * 0.35)
            oeil(o, acc, noir, (s * 0.12, -0.31, z + 0.12), 0.09)
        for k in range(entre(p, 3, 9)):
            a = k * 2.4
            r = 0.1 * math.sqrt(k + 1)
            grain(acc, (0.28 + math.cos(a) * r * 0.8, 0.1 - 0.3 * math.sqrt(max(0.1, 1 - r * r * 8)), z + 0.14 + math.sin(a) * r * 0.7),
                  (math.cos(a), -1, math.sin(a) + 0.5), 0.05, 0.085)


# ---------------------------------------------------------------- fibres

@veg("fibre_ballot")
def fibre_ballot(o, p):
    fib = o.bm("fibres", p.c[0], p.fini or "mat", False)
    meche = o.bm("meches", ton(p.c[0], 0.78), "mat", False)
    lien = o.bm("lien", p.c[1], "satin")
    acc = o.bm("brins_clairs", p.c[2], feu(p, "satin"), False)
    e, L = p.epais ** 0.6, p.long

    def brin(pts, r, k=0, cotes=4):
        bm = acc if k % 7 == 3 else (meche if k % 3 == 1 else fib)
        Objet.tube(bm, pts, lambda t: r if 0 < t < 1 else r * 0.3, cotes)

    if p.variante == 1:
        W, H, D = 1.5 * L, 0.95 * e, 0.8
        vs = Objet.boite(fib, (0, 0, H / 2), (W, D, H), 0.16)
        for x in (-W * 0.26, W * 0.26):
            h, d = H + 0.025, D / 2 + 0.025
            Objet.tube(lien, [(x, -d, 0.0), (x, -d - 0.01, H * 0.5), (x, -d * 0.86, h * 0.96), (x, 0, h + 0.02), (x, d * 0.86, h * 0.96), (x, d, H / 2)], 0.05, 6)
            rond(lien, (x, -d - 0.04, H * 0.55), 0.095, 8, 5)
            for s in (-1, 1):
                Objet.tube(lien, [(x, -d - 0.05, H * 0.55), (x + s * 0.16, -d - 0.07, H * 0.28)], effile(0.035, 0.02), 5)
        for i in range(entre(p, 22, 44)):
            face = i % 3
            x = p.u(-W * 0.44, W * 0.32)
            l = p.u(0.18, 0.4)
            if face == 0:
                z = p.u(0.1, H - 0.1)
                a, b = V((x, -D / 2 - 0.005, z)), V((x + l, -D / 2 - 0.015, z + p.u(-0.08, 0.08)))
            elif face == 1:
                y = p.u(-D * 0.38, D * 0.38)
                a, b = V((x, y, H + 0.005)), V((x + l, y + p.u(-0.08, 0.08), H + 0.02))
            else:
                z = p.u(0.1, H - 0.1)
                s = 1 if i % 2 else -1
                a = V((s * W / 2 * 0.97, p.u(-0.3, 0.3), z))
                b = a + V((s * p.u(0.08, 0.2), p.u(-0.1, 0.1), p.u(-0.1, 0.12)))
            brin([a, a.lerp(b, 0.5) + V((0, -0.015, p.u(-0.03, 0.03))), b], 0.024, i)
    elif p.variante == 2:
        H = 1.7 * L
        n = entre(p, 8, 11)
        for i in range(n):
            a = i / n * TAU
            pts = []
            for k in range(13):
                t = k / 12
                z = 0.1 + t * H
                tors = a + t * 4.4
                r = 0.12 + 0.3 * e * math.sin(math.pi * t) ** 0.7
                pts.append(V((math.cos(tors) * r, math.sin(tors) * r * 0.75, z)))
            brin(pts, 0.092 * e, i, 4)
        for z, s in ((0.1, -1), (H + 0.1, 1)):
            tore(lien, (0, 0, z), 0.13, 0.085 * e, (0, 0, 1), 12, 6)
        for dz in (-0.05, 0.05):
            tore(lien, (0, 0, 0.1 + H / 2 + dz), 0.13 + 0.3 * e, 0.035, (0.12, 0, 1), 18, 4, (1, 0.8))
    elif p.variante == 3:
        H = 1.8 * L
        n = entre(p, 22, 36)
        for i in range(n):
            a = i * 2.39996
            r = math.sqrt((i + 0.5) / n)
            dx, dy = math.cos(a) * r, math.sin(a) * r * 0.55
            bas_ = V((dx * 0.62, dy * 0.7, p.u(0, 0.2)))
            mil = V((dx * 0.17 * e, dy * 0.17 * e, H * 0.52))
            top = V((dx * 0.72, dy * 0.7, H * p.u(0.86, 1.04)))
            brin([bas_, bas_.lerp(mil, 0.55) + V((dx * -0.04, 0, 0)), mil, mil.lerp(top, 0.5) + V((dx * -0.06, 0, 0)), top,
                  top + V((dx * 0.22, dy * 0.1, p.u(-0.02, 0.14)))], 0.036 * e, i, 3)
        noeud(lien, (0, 0, H * 0.52), 0.17 * e + 0.03, (1.15, 0.75), ep=0.06)
    else:
        R = 0.62
        for j, (z, k) in enumerate(((0.18, 1.0), (0.48, 0.9), (0.76, 0.76), (1.0, 0.6))[:entre(p, 3, 4)]):
            for s in (-1, 0, 1):
                tore(fib if (j + s) % 2 else meche, (0, 0, z * e ** 0.5), R * L ** 0.6 * k + s * 0.085, 0.085 * e, (0, 0, 1), 14 if s else 12, 4, (1, 0.85))
        tore(acc, (0, 0, 0.62 * e ** 0.5), R * L ** 0.6 * 0.86 + 0.08, 0.028, (0.06, -0.04, 1), 18, 3, (1, 0.85))
        for x in (-0.5, 0.42):
            yy = -R * L ** 0.6 * 0.85 * math.sqrt(1 - (x / (R * L ** 0.6 + 0.05)) ** 2) if abs(x) < R * L ** 0.6 else -0.3
            Objet.tube(lien, [(x * 0.95, yy * 0.72, 0.0), (x * 1.05, yy * 1.22, 0.35), (x * 0.8, yy * 0.98, 0.9 * e ** 0.5), (x * 0.45, yy * 0.55, 1.13 * e ** 0.5)], 0.055, 6)
        fin = V((R * L ** 0.6, -0.1, 0.16))
        brin([fin, fin + V((0.3, -0.25, -0.06)), fin + V((0.25, -0.55, -0.1)), fin + V((-0.15, -0.6, -0.11))], 0.06, 0, 6)


@veg("laine")
def laine(o, p):
    la = o.bm("laine", p.c[0], p.fini or "mat")
    om = o.bm("boucles", ton(p.c[0], 0.82), "mat", False)
    lien = o.bm("lien", p.c[1], "satin")
    acc = o.bm("accent", p.c[2], feu(p, "satin"), False)
    e, L = p.epais ** 0.5, p.long

    def flocon(c, r, boucles=2):
        c = V(c)
        rond(la, c, r, 8, 5)
        for _ in range(boucles):
            d = V((p.u(-1, 1), p.u(-1, 0.1), p.u(-0.6, 1))).normalized()
            tore(om, c + d * r * 0.93, r * 0.36, r * 0.11, d + V((p.u(-0.4, 0.4), 0, p.u(-0.4, 0.4))), 7, 3)

    if p.variante == 1:
        pos = [(0, 0, 0.45, 0.45), (-0.48, 0, 0.34, 0.33), (0.48, -0.02, 0.36, 0.34), (-0.24, -0.1, 0.74, 0.3), (0.26, -0.05, 0.77, 0.32),
               (0.02, -0.35, 0.28, 0.28), (0.02, 0.15, 0.9, 0.24), (-0.66, -0.1, 0.18, 0.2), (0.7, -0.15, 0.2, 0.19)]
        for x, y, z, r in pos[:entre(p, 6, 9)]:
            flocon((x * L, y, z), r * e, 1 + int(p.detail * 1.4))
        for k in range(entre(p, 2, 4)):
            a = V((p.u(-0.6, 0.6) * L, -0.45, p.u(0.2, 0.8)))
            Objet.tube(acc, lisser([a, a + V((0.1, -0.08, 0.12)), a + V((0.22, -0.05, 0.06)), a + V((0.26, -0.08, -0.06))], 2), effile(0.03, 0.006), 3)
    elif p.variante == 2:
        R = 0.65
        rz = R * L ** 0.3
        c = V((0, 0, rz))
        rond(la, c, (R * 0.95, R * 0.95, rz * 0.95), 12, 7)
        axes = ((0.2, -0.4, 1), (1, -0.5, 0.6), (-0.8, -0.3, 0.7), (0.5, -1, -0.2))
        for j, a in enumerate(axes):
            a = V(a).normalized()
            for k in range(4):
                h = (k - 1.5) * 0.13
                vs = tore(om if (k + j) % 2 else la, (0, 0, 0), math.sqrt(max(0.1, 1 - (h / R * 1.4) ** 2)) * R * (0.95 + j * 0.01), 0.042 * e, a, 14, 3)
                for v in vs:
                    v.co = v.co + a * h
                    v.co.z *= rz / R
                    v.co += c
        fil = lisser([c + V((R * 0.5, -R * 0.8, 0)), V((R * 1.0, -0.5, rz * 0.35)), V((R * 0.8, -0.6, 0.04)), V((R * 1.35, -0.4, 0.04)),
                      V((R * 1.6, -0.55, 0.05))], 3)
        Objet.tube(la, fil, 0.042, 4)
        if p.variante == 2:
            for s, ang in ((-1, 0.5), (1, -0.4)):
                d = V((math.sin(ang), -0.15, math.cos(ang)))
                Objet.tube(lien, [c - d * R * 0.9, c + d * R * 1.55], 0.038, 6)
                rond(acc, c + d * R * 1.6, 0.09, 7, 4)
    elif p.variante == 3:
        W = 1.5 * L
        r = 0.45 * e
        for x in (-W / 2, W / 2):
            for i, rr in enumerate((r, r * 0.5)):
                tore(la if i % 2 == 0 else om, (x * (1 + 0.03 * i), 0, r + 0.05), rr * 0.86, r * 0.22, (1, 0, 0), 12, 4)
        Objet.tube(om, [(-W / 2, 0, r + 0.05), (W / 2, 0, r + 0.05)], r * 0.7, 8)
        n = entre(p, 8, 11)
        for i in range(n):
            a = i * 2.39996
            x = -W / 2 + W * (i + 0.5) / n
            flocon((x, math.cos(a) * r * 0.4, r + 0.05 + math.sin(a) * r * 0.4), r * 0.72, i % 2)
        for x in (-W * 0.2, W * 0.2):
            tore(lien, (x, 0, r + 0.05), r * 1.08, 0.05, (1, 0, 0), 14, 4)
        noeud_c = V((W * 0.2, -r * 1.05, r + 0.05))
        rond(acc, noeud_c, 0.09, 8, 5)
        for s in (-1, 1):
            Objet.tube(lien, [noeud_c, noeud_c + V((s * 0.18, -0.08, -0.3))], effile(0.04, 0.025), 5)
    else:
        H = 1.85 * L
        Objet.tube(lien, [(-0.35, 0, 0.0), (0.33, 0, H)], lambda t: 0.055 if 0 < t < 1 else 0.012, 8)
        d = V((0.68, 0, H)).normalized()
        a = V((-0.35, 0, 0))
        lg = V((0.68, 0, H)).length
        R = 0.38 * e
        u = d.cross(V((0, 1, 0))).normalized()
        w = d.cross(u)
        Objet.tube(la, [a + d * lg * t for t in (0.25, 0.34, 0.47, 0.6, 0.72, 0.8)], lambda t: R * (0.25 + 0.75 * math.sin(math.pi * (0.04 + 0.92 * t))), 16)
        n = entre(p, 7, 10)
        for i in range(n):
            t = 0.28 + 0.49 * i / (n - 1)
            rr = R * (0.3 + 0.72 * math.sin(math.pi * (0.04 + 0.92 * (t - 0.25) / 0.55)))
            tore(om, a + d * lg * t, rr, 0.03, d + u * (0.22 if i % 2 else -0.22), 16, 3)
        vs = Objet.tour(acc, [(0, -0.07), (0.2, -0.05), (0.3, 0.0), (0.2, 0.06), (0, 0.08)], 14)
        Objet.transformer(vs, a + d * lg * 0.16, (0, math.atan2(d.x, d.z), 0))
        q = a + d * lg * 0.55 + V((R * 0.9, -0.1, 0))
        Objet.tube(la, lisser([q, q + V((0.3, -0.1, -0.1)), q + V((0.25, -0.15, -0.45)), a + d * lg * 0.97 + V((0.35, -0.1, -0.2)),
                               a + d * lg * 0.99], 5), 0.028, 4)


# ---------------------------------------------------------------- feuilles, pots, plantes d'eau et des sables

@veg("feuille")
def feuille(o, p):
    fe = o.bm("feuille", p.c[0], p.fini or "satin", False)
    ner = o.bm("nervures", ton(p.c[2], 1.1), feu(p, "satin"), False)
    pet = o.bm("petiole", p.c[1], "mat")
    om = o.bm("revers", ton(p.c[0], 0.72), "satin", False)
    e, L = p.epais, p.long

    def une(bm, base_, bout, w, nervs, dents=0.12, y=0.0):
        a, b = V(base_), V(bout)
        d = b - a
        cote = V((d.z, 0, -d.x)).normalized()
        pts = bez(a, a + d * 0.5 + cote * d.length * 0.08 + V((0, -0.08, 0)), b, 12)
        larg = lambda t: w * math.sin(math.pi * min(1, t * 0.86 + 0.07)) ** 0.85 * (1 - 0.14 * max(0, t - 0.6)) * (1 - dents * (int(t * 12) % 2)) if t < 1 else 0
        lame(bm, pts, larg, (0, -1, 0.15), 0.03)
        devant = V((0, -0.045, 0.006))
        Objet.tube(ner, [q + devant for q in pts], effile(0.035, 0.006), 4)
        for i in range(nervs):
            k = 2 + int(i * 7 / max(1, nervs))
            t = (pts[k + 1] - pts[k]).normalized()
            c = V((t.z, 0, -t.x)).normalized()
            for s in (-1, 1):
                q = pts[k] + c * s * larg((k + 2) / 12) * 0.82 + t * d.length * 0.14
                Objet.tube(ner, [pts[k] + devant, pts[k].lerp(q, 0.6) + V((0, -0.035, 0)), q + V((0, -0.02, 0))], effile(0.018), 3)

    n = entre(p, 4, 7)
    if p.variante == 1:
        a, b = V((-0.35, 0, 0.3)), V((0.45, 0, 0.3 + 1.6 * L))
        une(fe, a, b, 0.55 * e ** 0.6, n, 0.1)
        Objet.tube(pet, bez((-0.62, 0, 0.0), (-0.5, 0, 0.12), a, 5), 0.05, 6)
        for _ in range(entre(p, 1, 4)):
            t = p.u(0.25, 0.7)
            rond(om, a.lerp(b, t) + V((p.u(-0.25, 0.25), -0.08, 0)), (0.05, 0.02, 0.045), 6, 3)
    elif p.variante == 2:
        nd = V((0, 0, 0.3))
        for i, (a, l) in enumerate(((-0.85, 1.2), (0.9, 1.15), (0.0, 1.5))):
            d = V((math.sin(a), 0, math.cos(a)))
            u = nd + V((0, (0.08, 0.04, -0.06)[i], 0))
            une(om if i == 1 else fe, u + d * 0.12, u + d * l * L ** 0.6 * 1.05, 0.33 * e ** 0.6, min(n, 4), 0.08)
        Objet.tube(pet, [(0.1, 0, -0.1), (0, 0, 0.2), nd + V((0, 0, 0.15))], 0.055, 6)
        for s in (-1, 1):
            vrille(pet, nd, s, 0.12)
    elif p.variante == 3:
        c = V((0, 0, 0.75))
        lobes = [(-2.35, 0.5), (-1.3, 0.85), (-0.62, 0.45), (0.0, 1.05), (0.62, 0.45), (1.3, 0.85), (2.35, 0.5)]
        contour = [(0.0, -0.22)]
        for i, (a, l) in enumerate(lobes):
            l *= e ** 0.25
            for da, k in ((-0.2, 0.62), (-0.07, 0.88), (0.0, 1.05), (0.07, 0.82), (0.2, 0.6)):
                if l < 0.6 and abs(da) == 0.07:
                    continue
                contour.append((math.sin(a + da) * l * k, math.cos(a + da) * l * k * L ** 0.6))
            if i < len(lobes) - 1:
                m = (a + lobes[i + 1][0]) / 2
                contour.append((math.sin(m) * 0.28, math.cos(m) * 0.28))
        vs = Objet.plaque(fe, contour[::-1], 0.055, lambda x, y: (x * x + y * y) * 0.08)
        Objet.transformer(vs, c, (math.pi / 2, 0, 0))
        for i, (a, l) in enumerate(lobes):
            d = V((math.sin(a), 0, math.cos(a) * L ** 0.6)) * l
            Objet.tube(ner, [c + V((0, -0.07, -0.05)), c + d * 0.5 + V((0, -0.08 - 0.02 * l, 0)), c + d * 0.9 + V((0, -0.07 - 0.07 * l * l, 0))],
                       effile(0.035, 0.005), 4)
            if i in (1, 3, 5):
                for k in range(entre(p, 1, 3)):
                    q = c + d * (0.3 + 0.17 * k) + V((0, -0.085, 0))
                    for s in (-1, 1):
                        t = V((d.z, 0, -d.x)).normalized() * s
                        Objet.tube(ner, [q, q + t * 0.13 + d.normalized() * 0.11], effile(0.015), 3)
        Objet.tube(pet, bez(c + V((0, 0, -0.1)), c + V((0.02, 0, -0.45)), c + V((0.22, 0, -0.7)), 5), 0.05, 6)
    else:
        H = 1.85 * L
        axe = lisser([(-0.3, 0, 0), (-0.15, 0, H * 0.45), (0.12, 0, H * 0.8), (0.5, 0, H * 0.95)], 8)
        Objet.tube(pet, axe, effile(0.06, 0.012), 6)
        paires = entre(p, 8, 12)
        for i in range(paires):
            t = 0.14 + 0.8 * i / paires
            k = int(t * (len(axe) - 1))
            d = (axe[k + 1] - axe[k]).normalized()
            c = V((d.z, 0, -d.x)).normalized()
            l = 0.68 * e ** 0.5 * (1 - t * 0.68)
            for s in (-1, 1):
                q = axe[k]
                b = q + c * s * l + d * l * 0.55
                lame(fe if s < 0 else om, bez(q, q.lerp(b, 0.5) + d * l * 0.2, b, 6),
                     lambda u: l * 0.2 * math.sin(math.pi * min(1, u * 0.85 + 0.08)) * (1 - 0.2 * (int(u * 6) % 2)) if u < 1 else 0, (0, -1, 0.2), 0.025)
                if i % 2 == 0:
                    Objet.tube(ner, [q + V((0, -0.04, 0)), q.lerp(b, 0.75) + V((0, -0.04, 0))], effile(0.014), 3)
        feuille_simple(fe, axe[-2], axe[-1] + V((0.2, 0, 0.02)), 0.06, n=4)


def pot(bm, profil, cotes=18, c=(0, 0, 0)):
    return Objet.tour(bm, profil, cotes, c)


def coulure(bm, a, b, r):
    """Coulée qui descend de a vers b et finit en goutte."""
    a, b = V(a), V(b)
    m = a.lerp(b, 0.5) + V(((b.x - a.x) * 0.2, (b.y - a.y) * 0.3, 0))
    Objet.tube(bm, bez(a, m, b, 4), lambda t: r * (0.85 - 0.35 * math.sin(math.pi * t)), 5)
    rond(bm, b, (r * 1.25, r * 1.1, r * 1.45), 6, 4)


@veg("seve_pot")
def seve_pot(o, p):
    mat = o.bm("pot", p.c[1], "satin")
    seve = o.bm("seve", p.c[0], feu(p, p.fini or "brillant"))
    bois = o.bm("bois", ton(p.c[2], 0.72), "mat", False)
    lien = o.bm("lien", ton(p.c[2], 1.2), "satin", False)
    e, L = p.epais ** 0.5, p.long ** 0.6

    def tour_de_coulures(R, z, n, long_, a0=-2.6, a1=-0.5, bombe=0.0):
        for i in range(n):
            a = a0 + (a1 - a0) * (i + 0.5) / n + p.u(-0.1, 0.1)
            d = V((math.cos(a), math.sin(a), 0))
            coulure(seve, d * R + V((0, 0, z)), d * (R + bombe) + V((0, 0, z - long_ * p.u(0.45, 1.0))), 0.065)

    if p.variante == 1:
        H, R = 1.15 * L, 0.6 * e
        pot(mat, [(0, 0), (R * 0.72, 0.02), (R, H * 0.35), (R * 0.95, H * 0.68), (R * 0.7, H * 0.88), (R * 0.82, H), (R * 0.68, H * 1.02), (R * 0.6, H * 0.9), (0, H * 0.88)])
        pot(seve, [(R * 0.7, H * 0.93), (R * 0.45, H * 1.05), (0, H * 1.09)])
        tore(seve, (0, 0, H * 0.99), R * 0.74, 0.075, (0, 0, 1), 18, 5)
        tour_de_coulures(R * 0.84, H * 0.98, entre(p, 2, 5), H * 0.55, bombe=0.14)
        for dz in (-0.03, 0.04):
            tore(lien, (0, 0, H * 0.82 + dz), R * 0.8, 0.035, (0, 0, 1), 18, 4)
        for k in range(entre(p, 5, 11)):
            a = -math.pi / 2 + (k - 4) * 0.25
            grain(bois, (math.cos(a) * R * 1.0, math.sin(a) * R * 1.0, H * (0.38 + 0.05 * (k % 2))), (0, 0, 1), 0.045, 0.09)
        Objet.tube(bois, [(0.18, 0, H * 0.95), (0.62, -0.1, H * 1.5)], 0.055, 7)
        rond(seve, (0.6, -0.4, 0.07), (0.22, 0.15, 0.08), 10, 4)
    elif p.variante == 2:
        H, R = 1.3 * L, 0.55 * e
        pot(seve, [(0, 0.06), (R * 0.9, 0.08), (R * 0.96, H * 0.2), (R * 0.96, H * 0.56), (R * 0.7, H * 0.6), (0, H * 0.62)])
        for z, rr, ep_ in ((0.04, R, 0.045), (H * 0.76, R, 0.04), (H * 0.88, R * 0.66, 0.05)):
            tore(mat, (0, 0, z), rr, ep_, (0, 0, 1), 16, 4)
        pot(mat, [(0, 0), (R, 0.02), (R, 0.06), (0, 0.07)])
        for k in range(6):
            a = k / 6 * TAU + 0.1
            Objet.tube(mat, [(math.cos(a) * rr, math.sin(a) * rr, z) for rr, z in ((R, 0.04), (R * 1.02, H * 0.45), (R, H * 0.76), (R * 0.66, H * 0.88))], 0.022, 4)
        pot(bois, [(R * 0.56, H * 0.88), (R * 0.66, H * 1.06), (R * 0.6, H * 1.1), (0, H * 1.11)])
        for dz in (0.0, 0.05):
            tore(lien, (0, 0, H * 0.82 + dz), R * 0.72, 0.03, (0, 0, 1), 16, 3)
        e_ = V((0.22, -R * 0.98, H * 0.52))
        Objet.boite(lien, e_, (0.34, 0.05, 0.3), 0.02, (0, 0.12, 0.2))
        grain(bois, e_ + V((0, -0.05, 0)), (0.2, 0, 1), 0.06, 0.1)
        for i in range(entre(p, 1, 4)):
            a = -2.4 + i * 0.35
            d = V((math.cos(a), math.sin(a), 0))
            coulure(seve, d * R * 0.66 + V((0, 0, H * 0.9)), d * R * 1.03 + V((0, 0, H * (0.66 - 0.07 * (i % 2)))), 0.055)
    elif p.variante == 3:
        H, R = 0.95 * L, 0.62 * e
        n = 14
        cerc = lambda r, z: [V((math.cos(i / n * TAU) * r, math.sin(i / n * TAU) * r, z)) for i in range(n)]
        grille(bois, [cerc(R * 0.84, 0), cerc(R, H), cerc(R * 0.86, H), cerc(R * 0.8, H * 0.8)], True)
        grille(bois, [[V((0, 0, 0.02))], cerc(R * 0.84, 0)], True)
        for i in range(n):
            a = (i + 0.5) / n * TAU
            Objet.tube(mat, [(math.cos(a) * R * 0.85, math.sin(a) * R * 0.85, 0.02), (math.cos(a) * R * 1.0, math.sin(a) * R * 1.0, H)], 0.014, 3)
        for z in (H * 0.2, H * 0.75):
            tore(mat, (0, 0, z), R * (0.855 + 0.16 * z / H), 0.04, (0, 0, 1), 22, 4)
        grille(seve, [cerc(R * 0.86, H * 0.86), [V((0, 0, H * 0.99))]], True)
        anse = lisser([(-R, 0, H * 0.82), (-R * 0.85, 0, H + 0.45), (0, 0, H + 0.72), (R * 0.85, 0, H + 0.45), (R, 0, H * 0.82)], 4)
        Objet.tube(mat, anse, 0.04, 5)
        Objet.tube(lien, anse[6:11], 0.075, 7)
        tour_de_coulures(R * 0.98, H * 0.98, entre(p, 2, 4), H * 0.55)
        rond(seve, (R * 0.9, -0.55, 0.06), (0.24, 0.17, 0.08), 10, 4)
    else:
        H = 1.5 * L
        vs = Objet.boite(bois, (0, 0.32, H / 2), (1.15, 0.25, H), 0.07)
        for k in range(entre(p, 4, 7)):
            x = -0.48 + 0.96 * k / (entre(p, 4, 7) - 1)
            Objet.tube(mat, [(x, 0.18, 0.04), (x + p.u(-0.1, 0.1), 0.17, H * 0.5), (x, 0.18, H - 0.06)], lambda t: 0.045 if 0 < t < 1 else 0, 4)
        for s in (-1, 1):
            Objet.tube(lien, [(0, 0.17, H * 0.9), (s * 0.24, 0.16, H * 0.72), (s * 0.4, 0.17, H * 0.68)], effile(0.045, 0.012), 4)
        for c, r in (((0.0, 0.05, H * 0.54), 0.24 * e), ((-0.04, -0.02, H * 0.3), 0.33 * e), ((0.24, 0.02, H * 0.2), 0.2 * e)):
            rond(seve, c, (r, r * 0.8, r * 1.1), 12, 8)
        Objet.tube(seve, [(0, 0.16, H * 0.74), (0.0, 0.06, H * 0.56), (-0.03, 0.0, H * 0.34)], 0.1 * e, 8)
        for x, z in ((-0.3, 0.2), (0.34, 0.1))[:entre(p, 1, 2)]:
            coulure(seve, (x * 0.4, -0.08, H * 0.25), (x, -0.14, H * 0.03 + z * 0.1), 0.08)
        grain(lien, (-0.12, -0.3, H * 0.38), (0.4, -0.3, 1), 0.04, 0.12)


@veg("algue")
def algue(o, p):
    al = o.bm("algue", p.c[0], p.fini or "brillant", False)
    cl = o.bm("algue_claire", mel(p.c[0], p.c[2], 0.4), "satin", False)
    roc = o.bm("roche", p.c[1], "mat", False)
    bul = o.bm("bulles", ton(p.c[2], 1.15), feu(p, "brillant"))
    e, L = p.epais ** 0.7, p.long
    Objet.boule(roc, (0, 0.05, 0.08), (0.55, 0.38, 0.2), 0.3, 1, p.u(0, 9), 2.5)

    def ruban(x, y, h, w, phase, bm, amp=0.17):
        pts = [V((x * (0.35 + 0.9 * t) + math.sin(t * 8 + phase) * amp * (0.3 + t), y + math.cos(t * 6 + phase) * 0.08, 0.1 + h * t))
               for t in (i / 14 for i in range(15))]
        lame(bm, pts, lambda t: w * (0.5 + 0.5 * math.sin(math.pi * min(1, t * 0.9 + 0.05))) * (1 + 0.22 * math.sin(t * 37)) if t < 1 else 0,
             (0, -1, 0.2), 0.025)
        return pts

    H = 1.6 * L
    if p.variante == 1:
        n = entre(p, 4, 7)
        for i in range(n):
            x = (i / (n - 1) - 0.5) * 1.1
            pts = ruban(x, (i % 3) * 0.12 - 0.12, H * (1 - abs(x) * 0.4) * p.u(0.85, 1.05), 0.14 * e, i * 1.9, cl if i % 2 else al)
            if i % 2 == 0:
                rond(bul, pts[9] + V((0.14, -0.1, 0)), 0.055, 8, 5)
        for k in range(entre(p, 2, 5)):
            rond(bul, (p.u(-0.6, 0.6), -0.2, p.u(0.6, H)), p.u(0.035, 0.07), 8, 5)
    elif p.variante == 2:
        n = 4
        for i in range(n):
            x = (i / (n - 1) - 0.5) * 1.5
            h = H * (1 - abs(x) * 0.28) * p.u(0.88, 1.05)
            c = lisser([(x * 0.12, 0, 0.1), (x * 0.45, (i % 2) * 0.1 - 0.05, h * 0.45), (x * 0.75 + 0.08, 0, h * 0.72), (x * 1.0, 0, h)], 4)
            Objet.tube(al, c, effile(0.065 * e, 0.035), 5)
            for k, s in ((5, -1), (7, 1), (10, -1), (12, 1))[:entre(p, 3, 4)]:
                q = c[k] + V((s * 0.11 * e, -0.03, 0.04))
                rond(bul if (k + i) % 3 == 0 else cl, q, (0.095 * e, 0.095 * e, 0.125 * e), 7, 4)
            for s in (-1, 1):
                d = V((s * 0.16, 0, 0.2))
                lame(cl, bez(c[-1] - V((0, 0, 0.04)), c[-1] + d * 0.5, c[-1] + d, 4), fuseau(0.085 * e, 0.3, 0.0), (0, -1, 0.2), 0.04)
    elif p.variante == 3:
        def branche_(a, ang, l, r, prof_):
            a = V(a)
            b = a + V((math.sin(ang) * l, p.u(-0.1, 0.1), math.cos(ang) * l))
            Objet.tube(al if prof_ else cl, bez(a, a.lerp(b, 0.5) + V((p.u(-0.06, 0.06), 0, 0)), b, 3), effile(r, r * 0.68), 6)
            if prof_:
                for s in (-1, 1):
                    branche_(b, ang * 0.6 + s * p.u(0.38, 0.65), l * 0.78, r * 0.68, prof_ - 1)
            else:
                rond(bul, b, r * 1.25, 7, 4)
        for x, a, k in ((-0.15, -0.35, 1.0), (0.2, 0.45, 0.85)):
            branche_((x, 0, 0.1), a, 0.58 * L * k, 0.14 * e * k, 2 + (p.detail > 0.6 and k == 1.0))
    else:
        Objet.boule(roc, (0.05, 0.0, 0.25), (0.62, 0.45, 0.4 * L ** 0.3), 0.25, 1, p.u(0, 9), 2.0)
        n = entre(p, 9, 15)
        for i in range(n):
            a = i * 2.39996
            r = 0.45 * math.sqrt((i + 0.5) / n)
            q = V((math.cos(a) * r + 0.05, math.sin(a) * r * 0.6 - 0.12, 0.62 * L ** 0.3 - r * r * 1.2))
            d = V((math.cos(a) * r * 1.7, math.sin(a) * r * 0.5 - 0.1, p.u(0.6, 1.2) * L))
            lame(cl if i % 3 == 0 else al, lisser([q, q + d * 0.45 + V((0.09, 0, 0.04)), q + d * 0.8 + V((-0.05, 0, 0)), q + d + V((math.cos(a) * 0.2, 0, -0.08))], 3),
                 lambda t: 0.11 * e * (1 - t ** 2) * (1 + 0.25 * math.sin(t * 25)) if t < 1 else 0, (0, -1, 0.3), 0.025)
        for i in range(entre(p, 3, 8)):
            a = p.u(-2.8, -0.3)
            rond(bul, (math.cos(a) * 0.55, math.sin(a) * 0.42, p.u(0.2, 0.45)), p.u(0.05, 0.08), 7, 4)


@veg("epine")
def epine(o, p):
    ep = o.bm("epine", p.c[0], p.fini or "brillant")
    base_ = o.bm("base", p.c[1], "mat", False)
    pointe = o.bm("pointes", ton(p.c[2], 1.1), feu(p, "brillant"))
    stri = o.bm("stries", ton(p.c[0], 0.65), "mat", False)
    e, L = p.epais, p.long

    def dard(a, m, b, r, cotes=10, stries=0, n=12):
        c = bez(a, m, b, n)
        k = n * 2 // 3
        Objet.tube(ep, c[:k + 1], lambda t: r * (1 - t * k / n) ** 0.85, cotes)
        Objet.tube(pointe, c[k:], lambda t: 0 if t >= 1 else r * ((1 - (k + (n - k) * t) / n) ** 0.85), cotes)
        for i in range(stries):
            s = (i - (stries - 1) / 2) * 0.55
            Objet.tube(stri, [c[j] + V((math.sin(s), -math.cos(s), 0)) * r * (1 - j / 12) ** 0.85 * 1.0 for j in range(1, 8)],
                       lambda t: r * 0.055 if 0 < t < 1 else 0, 4)
        return c

    if p.variante == 1:
        r = 0.34 * e ** 0.6
        dard((-0.4, 0, 0.35), (-0.3, 0, 1.45 * L), (0.65 * L, 0, 1.75 * L), r, 14, entre(p, 1, 4))
        Objet.tour(base_, [(0, 0), (r * 1.7, 0.03), (r * 1.55, 0.18), (r * 1.15, 0.3), (r * 1.02, 0.42), (r * 0.8, 0.44), (0, 0.44)], 12, (-0.4, 0, 0))
        for k in range(entre(p, 5, 11)):
            a = -math.pi / 2 + (k - 4) * 0.33
            d = V((math.cos(a), math.sin(a), 0))
            grain(stri, V((-0.4, 0, 0.14)) + d * r * 1.6, V((d.x, d.y, 1.5)), 0.045, 0.14)
    elif p.variante == 2:
        br = lisser([(-0.95 * L, 0, 0.12), (-0.3 * L, 0, 0.42), (0.35 * L, 0, 0.45), (0.95 * L, 0, 0.82)], 4)
        Objet.tube(base_, br, 0.14, 8)
        for s in (0, -1):
            q = br[s]
            d = (br[s] - br[1 if s == 0 else -2]).normalized()
            Objet.tube(stri, [q, q + d * 0.02], 0.13, 8)
        n = entre(p, 4, 6)
        for i in range(n):
            k = 1 + int(i * 10 / (n - 1))
            s = 1 if i % 2 == 0 else -0.6
            q = br[k]
            h = 0.7 * s * (1.15 - 0.2 * (i % 3))
            dard(q, q + V((0.02, -0.08, h * 0.6)), q + V((0.34 * abs(s), -0.16, h)), 0.15 * e ** 0.6, 6, 0, 9)
            rond(base_, q + V((0, -0.02, 0.06 * s)), 0.13, 8, 4)
    elif p.variante == 3:
        H = 1.75 * L
        n = entre(p, 4, 6)
        for i in range(n):
            x = i / (n - 1) - 0.5
            y = (i % 2) * 0.16 - 0.08
            a = V((x * 0.34, y, 0.05))
            b = V((x * 1.45, y, H * (1 - abs(x) * 0.25)))
            dard(a, V((x * 0.25, y, H * 0.6)), b, 0.14 * e ** 0.6, 6, 0)
            rond(stri, a, 0.15 * e ** 0.6, 6, 4)
        noeud(base_, (0, 0, H * 0.27), 0.22 + 0.07 * e, (1.3, 0.75), ep=0.05)
    else:
        n = 34
        tours = 1.75
        pts = []
        for i in range(n + 1):
            t = i / n
            a = t * tours * TAU + 0.6
            R = 0.78 * L ** 0.4 * (1 - 0.3 * t)
            pts.append(V((math.cos(a) * R, math.sin(a) * R * 0.45, 0.62 + math.sin(a) * R * 0.75 + t * 0.2)))
        Objet.tube(base_, pts, lambda t: 0.095 * (1 - 0.45 * t), 6)
        m = entre(p, 7, 10)
        for i in range(m):
            k = 1 + int(i * (n - 2) / m)
            q = pts[k]
            d = (q - V((0, 0, 0.7))).normalized()
            if i % 3 == 2:
                d = -d * 0.8
            t = (pts[k + 1] - pts[k]).normalized()
            dard(q, q + d * 0.18, q + d * 0.36 * e ** 0.5 + t * 0.14 + V((0, -0.06, 0)), 0.095 * e ** 0.5, 5, 0, 6)


@veg("cactus")
def cactus(o, p):
    ch = o.bm("cactus", p.c[0], p.fini or "satin", False)
    ar = o.bm("aiguillons", ton(p.c[2], 1.45), "mat", False)
    fl = o.bm("fleurs", p.c[2], feu(p, "satin"), False)
    sol = o.bm("socle", p.c[1], "mat", False)
    e, L = p.epais ** 0.6, p.long

    def aiguilles(q, n, l=0.11):
        q, n = V(q), V(n).normalized()
        u = n.orthogonal().normalized()
        for d in (n, (n + u * 0.9).normalized(), (n - u * 0.9).normalized()):
            Objet.tube(ar, [q, q + d * l], effile(0.016), 3, bouts=False)

    def fleur_(c, r, axe=(0, -0.4, 1)):
        c, a = V(c), V(axe).normalized()
        u = a.orthogonal().normalized()
        w = a.cross(u)
        for k in range(6):
            an = k / 6 * TAU
            d = u * math.cos(an) + w * math.sin(an)
            lame(fl, bez(c, c + d * r * 0.6 + a * r * 0.15, c + d * r + a * r * 0.55, 3), fuseau(r * 0.3, 0.4, 0.0), a, 0.02)
        rond(ar, c + a * r * 0.25, r * 0.22, 6, 3)

    def terre(r):
        Objet.tour(sol, [(0, -0.02), (r, 0.0), (r * 0.82, 0.1), (r * 0.4, 0.16), (0, 0.17)], 12)

    def colonne(pts, r, n_aig):
        c = lisser(pts, 3)
        rangs = []
        m = len(c)
        lobes, cotes = 6, 18
        tailles = []
        for i, q in enumerate(c):
            d = (c[min(i + 1, m - 1)] - c[max(i - 1, 0)]).normalized()
            u = d.cross(V((0, 1, 0))).normalized()
            w = d.cross(u)
            k = r * (1.0 if i < m - 3 else (0.92, 0.72, 0.0)[i - (m - 3)])
            tailles.append((q, u, w, k))
            rangs.append([q] if k <= 0 else
                         [q + (u * math.cos(a) + w * math.sin(a)) * k * (1 - 0.2 * (1 - abs(math.sin(lobes * a / 2)) ** 0.5))
                          for a in (j / cotes * TAU for j in range(cotes))])
        rangs[-1] = [c[-1] + (c[-1] - c[-2]).normalized() * r * 0.2]
        grille(ch, rangs, fermeture=True)
        for j in range(lobes):
            a = (2 * j + 1) / lobes * math.pi
            for i in range(2, m - 2, max(2, (m - 2) // n_aig)):
                q, u, w, k = tailles[i]
                d = u * math.cos(a) + w * math.sin(a)
                if d.y < 0.35:
                    aiguilles(q + d * k, d)
        return c

    if p.variante == 1:
        H = 1.8 * L
        colonne([(0, 0, 0), (0, 0, H * 0.34), (0, 0, H * 0.67), (0, 0, H)], 0.27 * e, 3)
        for s, z, h in ((-1, 0.34, 0.45), (1, 0.52, 0.3))[:2]:
            colonne([(s * 0.18, 0, H * z), (s * 0.55, 0, H * (z + 0.03)), (s * 0.66, 0, H * (z + 0.16)), (s * 0.66, 0, H * (z + h))], 0.16 * e, 2)
        fleur_((0, -0.05, H + 0.04), 0.22)
        if p.detail > 0.5:
            fleur_((0.66, -0.05, H * 0.82 + 0.02), 0.14)
        terre(0.55)
    elif p.variante == 2:
        R = 0.68 * e
        H = 1.15 * L ** 0.6
        lobes = entre(p, 9, 12)
        prof = [(R * 0.6, 0.05), (R * 0.93, H * 0.22), (R, H * 0.52), (R * 0.85, H * 0.82), (R * 0.48, H * 0.98), (0, H * 0.93)]
        cotele(ch, prof, lobes, 0.2, lobes * 4)
        for j in range(lobes):
            a = (2 * j + 1) / lobes * math.pi
            d = V((math.cos(a), math.sin(a), 0))
            if d.y > 0.45:
                continue
            for r_, z in prof[1:4]:
                aiguilles(d * r_ + V((0, 0, z)), d + V((0, 0, (z - H * 0.5))), 0.13)
        fleur_((0, -0.08, H * 0.98), 0.34)
        if p.detail > 0.6:
            fleur_((0.35, -0.2, H * 0.92), 0.18, (0.6, -0.5, 1))
        terre(R * 1.1)
    elif p.variante == 3:
        def raquette(c, rx, rz, inc, n):
            vs_m = Matrix.Translation(c) @ Matrix.Rotation(inc, 4, "Y")
            vs = rond(ch, (0, 0, rz * 0.92), (rx, rx * 0.28, rz), 14, 10)
            for v in vs:
                v.co = vs_m @ v.co
            for i in range(n):
                a = i * 2.39996
                r_ = 0.82 * math.sqrt((i + 0.5) / n)
                x, z = math.cos(a) * r_, math.sin(a) * r_
                q = vs_m @ V((x * rx, -rx * 0.28 * math.sqrt(1 - r_ * r_), rz * 0.92 + z * rz))
                aiguilles(q, (x * 0.3, -1, z * 0.3), 0.09)
            return lambda x, z: vs_m @ V((x * rx, 0, rz * 0.92 + z * rz))
        k = e ** 0.5
        n = entre(p, 6, 10)
        a = raquette((0, 0, 0.05), 0.45 * k, 0.56 * L, -0.08, n)
        b = raquette(a(-0.55, 0.72), 0.3 * k, 0.4 * L, -0.65, n - 2)
        c = raquette(a(0.5, 0.78), 0.34 * k, 0.45 * L, 0.55, n - 2)
        fleur_(b(0, 1.02), 0.17, (-0.6, -0.4, 1))
        fleur_(c(0.25, 0.98), 0.15, (0.6, -0.4, 1))
        for x in (-0.3, 0.2):
            rond(fl, c(x, 0.98), (0.07, 0.07, 0.11), 8, 4)
        terre(0.62)
    else:
        places = [(0.0, 0.0, 0.52, 1.0), (-0.62, -0.15, 0.3, 0.9), (0.6, -0.18, 0.36, 1.1), (0.14, -0.55, 0.2, 0.8), (-0.3, 0.3, 0.32, 1.3)]
        for i, (x, y, r, h) in enumerate(places[:entre(p, 3, 5)]):
            r *= e ** 0.6
            H = r * 2 * h * L ** 0.8
            lobes = 8
            prof = [(r * 0.65, 0.02), (r, H * 0.35), (r * 0.95, H * 0.68), (r * 0.6, H * 0.95), (0, H)]
            cotele(ch, prof, lobes, 0.18, 24, (x, y, 0.05))
            for j in range(lobes):
                a = (2 * j + 1) / lobes * math.pi
                d = V((math.cos(a), math.sin(a), 0))
                if d.y > 0.3:
                    continue
                for r_, z in prof[1:3] if r > 0.25 else prof[2:3]:
                    aiguilles(V((x, y, 0.05)) + d * r_ + V((0, 0, z)), d, 0.08)
            if i in (0, 2):
                fleur_((x, y - 0.02, H + 0.06), r * 0.55)
        terre(0.95)


@veg("cire")
def cire(o, p):
    ci = o.bm("cire", p.c[0], p.fini or "satin", False)
    om = o.bm("ombre", ton(p.c[0], 0.66), "mat", False)
    miel = o.bm("miel", p.c[2], feu(p, "brillant"))
    lien = o.bm("lien", p.c[1], "satin", False)
    e, L = p.epais ** 0.7, p.long

    def hexa(c, r, y):
        return [V((c[0] + math.cos(k / 6 * TAU + math.pi / 6) * r, y, c[1] + math.sin(k / 6 * TAU + math.pi / 6) * r)) for k in range(6)]

    def sceau(c, r, axe=(0, -1, 0)):
        c, a = V(c), V(axe).normalized()
        tore(om, c, r, r * 0.16, a, 14, 4)
        u = a.orthogonal().normalized()
        w = a.cross(u)
        for k in range(6):
            an = k / 6 * TAU
            grain(om, c + (u * math.cos(an) + w * math.sin(an)) * r * 0.45 + a * 0.012, u * math.cos(an) + w * math.sin(an), r * 0.13, r * 0.36)

    def bloc(c, w, h, d, rot):
        vs = Objet.boite(ci, (0, 0, 0), (w, d, h), 0.09, rot)
        for v in vs:
            v.co += V(c)

    if p.variante == 1:
        W, H = 1.1 * L, 0.45 * e
        bloc((-0.15, 0.1, H / 2), W, H, 0.75, (0, 0, -0.12))
        bloc((-0.05, 0.08, H * 1.52), W * 0.86, H, 0.62, (0, 0, 0.2))
        bloc((0.75 * L ** 0.5, -0.35, H * 0.38), W * 0.4, H * 0.75, 0.4, (0, 0, 0.55))
        Objet.tube(lien, [(-0.05, -0.27, H), (-0.05, -0.26, H * 2.03), (-0.05, 0.42, H * 2.03)], 0.045, 6)
        rond(lien, (-0.05, -0.3, H * 1.55), 0.09, 8, 4)
        sceau((-0.38, -0.25, H * 1.52), 0.15)
        for k in range(entre(p, 2, 6)):
            x = -0.55 + k * 0.2
            coulure(miel, (x, -0.3, H * 0.98), (x + p.u(-0.04, 0.04), -0.33, H * p.u(0.35, 0.7)), 0.045)
        rond(miel, (-0.6, -0.55, 0.05), (0.2, 0.14, 0.07), 10, 4)
    elif p.variante == 2:
        r = 0.2
        cols, rangs = entre(p, 3, 4), int(round(3 * L)) + 1
        ep = 0.3 * e
        k = 0
        for i in range(rangs):
            for j in range(cols + (i % 2) - (i == rangs - 1)):
                x = (j - (cols + (i % 2) - 1) / 2) * r * 1.75
                z = i * r * 1.52 + r
                c = (x, z)
                ext, inte, fond = hexa(c, r * 1.02, -ep), hexa(c, r * 0.76, -ep), hexa(c, r * 0.68, -ep * 0.45)
                grille(ci, [hexa(c, r * 1.02, ep), ext, inte], True)
                plein = p.rng.random() < 0.45
                if plein:
                    grille(miel, [inte, [V((x, -ep - 0.04, z))]], True)
                else:
                    grille(om, [inte, fond, [V((x, -ep * 0.45, z))]], True)
                k += 1
        coulure(miel, (0.1, -ep - 0.02, r * 1.6), (0.14, -ep - 0.08, 0.02), 0.06)
        coulure(miel, (-0.25, -ep - 0.02, r * 2.4), (-0.27, -ep - 0.05, r * 0.6), 0.045)
    elif p.variante == 3:
        for x, y, h, r, mèche in ((-0.1, 0.05, 1.5, 0.27, True), (0.48, -0.15, 0.95, 0.22, True), (-0.55, -0.22, 0.62, 0.2, True)):
            h *= L ** 0.8
            r *= e
            vs = Objet.tour(ci, [(0, 0), (r * 1.1, 0.03), (r, 0.12), (r * 0.96, h * 0.94), (r * 1.05, h), (r * 0.75, h * 1.02), (0, h * 0.95)], 10, (x, y, 0))
            for v in vs:
                if v.co.z > h * 0.9:
                    v.co.z += 0.06 * math.sin(math.atan2(v.co.y - y, v.co.x - x) * 3 + x * 5)
            for i in range(entre(p, 2, 3)):
                a = -2.7 + i * 0.8 + p.u(-0.15, 0.15)
                d = V((math.cos(a), math.sin(a), 0))
                coulure(ci, V((x, y, h * 0.98)) + d * r * 1.02, V((x, y, h * p.u(0.45, 0.82))) + d * r * 1.04, r * 0.18)
            Objet.tube(om, [(x, y, h * 0.95), (x + 0.02, y, h + 0.14)], 0.024, 5)
            goutte(miel, (x + 0.02, y, h + 0.24), r * 0.36)
        Objet.tour(lien, [(0, -0.04), (0.92, 0.0), (0.98, 0.09), (0.86, 0.09), (0.82, 0.04), (0, 0.04)], 16, (0, -0.08, 0))
    else:
        R, H = 0.75, 0.48 * e
        for c, rr, hh, inc in (((-0.12, 0.1, 0.72 * L), R, H, -1.05),):
            vs = Objet.tour(ci, [(0, 0), (rr * 0.93, 0), (rr, hh * 0.25), (rr * 0.96, hh * 0.85), (rr * 0.86, hh), (0, hh * 1.05)], 24)
            fil = tore(om, (0, 0, hh * 1.04), rr * 0.7, 0.03, (0, 0, 1), 22, 4)
            fil += tore(om, (0, 0, hh * 1.06), rr * 0.3, 0.04, (0, 0, 1), 14, 4)
            for k in range(8):
                a = k / 8 * TAU
                fil += grain(om, (math.cos(a) * rr * 0.5, math.sin(a) * rr * 0.5, hh * 1.07), (math.cos(a), math.sin(a), 0), 0.05, 0.14)
            for k in range(entre(p, 5, 14)):
                a = k * 2.4
                fil += grain(om, (math.cos(a) * rr * 1.0, math.sin(a) * rr * 1.0, hh * (0.3 + 0.4 * (k % 2))), (0, 0, 1), 0.03, 0.09)
            Objet.transformer(vs + fil, c, (-inc, 0, 0.0), (1, 1, 1))
        bloc((0.62, -0.42, 0.16), 0.5 * L, 0.3 * e, 0.34, (0, 0, -0.4))
        for x, y in ((-0.6, -0.45), (-0.3, -0.62)):
            rond(miel, (x, y, 0.08), (0.14, 0.12, 0.09), 9, 4)
        Objet.tube(lien, [(0.1, -0.55, 0.03), (0.55, -0.65, 0.05), (0.95, -0.5, 0.03), (1.0, -0.2, 0.03)], 0.04, 6)


@veg("huile_jarre")
def huile_jarre(o, p):
    j = o.bm("jarre", p.c[0], p.fini or "satin")
    d_ = o.bm("decor", p.c[1], "satin", False)
    liege = o.bm("bouchon", (156, 118, 78), "mat", False)
    hu = o.bm("huile", p.c[2], feu(p, "brillant"))
    e, L = p.epais ** 0.6, p.long ** 0.8

    def bouchon(z, r, c=(0, 0)):
        pot(liege, [(r * 0.85, z - 0.05), (r, z + 0.16), (r * 0.9, z + 0.19), (0, z + 0.2)], 12, (c[0], c[1], 0))

    def bande(z, r, ep=0.035, c=(0, 0)):
        tore(d_, (c[0], c[1], z), r, ep, (0, 0, 1), 20, 4)

    def motifs(z, r, n, t=0.09, c=(0, 0)):
        for k in range(n):
            a = -math.pi / 2 + (k - (n - 1) / 2) * 0.34
            grain(d_, (c[0] + math.cos(a) * r, c[1] + math.sin(a) * r, z), (0, 0, 1), t * 0.55, t)

    def anse(pts, r=0.065):
        Objet.tube(j, lisser(pts, 4), r, 7)

    def olive(x, y, z=0.09, a=0.0):
        vs = rond(d_, (0, 0, 0), (0.14, 0.09, 0.09), 9, 6)
        Objet.transformer(vs, (x, y, z), (0, 0, a))

    if p.variante == 1:
        H, R = 1.7 * L, 0.48 * e
        pot(j, [(0, 0), (R * 0.45, 0.02), (R * 0.4, 0.1), (R * 0.85, H * 0.28), (R, H * 0.5), (R * 0.82, H * 0.68), (R * 0.36, H * 0.78),
                (R * 0.3, H * 0.92), (R * 0.48, H * 0.97), (R * 0.44, H), (R * 0.26, H * 0.98), (0, H * 0.96)])
        bouchon(H * 0.98, R * 0.27)
        for s in (-1, 1):
            anse([(s * R * 0.34, 0, H * 0.91), (s * R * 0.85, 0, H * 0.92), (s * R * 1.08, 0, H * 0.79), (s * R * 0.82, 0, H * 0.64)])
        for z, r in ((0.63, 0.905), (0.4, 0.955)):
            bande(H * z, R * r)
        motifs(H * 0.51, R * 1.0, entre(p, 5, 9), 0.11)
        coulure(hu, (0.05, -R * 0.45, H * 0.97), (0.14, -R * 0.93, H * 0.68), 0.04)
        rond(hu, (0.42, -0.45, 0.04), (0.2, 0.14, 0.06), 10, 4)
    elif p.variante == 2:
        H, R = 1.05 * L, 0.68 * e
        pot(j, [(0, 0), (R * 0.7, 0.02), (R * 0.98, H * 0.3), (R, H * 0.55), (R * 0.72, H * 0.83), (R * 0.32, H * 0.93), (R * 0.3, H * 1.06), (R * 0.42, H * 1.12), (0, H * 1.1)])
        bouchon(H * 1.1, R * 0.27)
        bec = lisser([(R * 0.75, -0.02, H * 0.55), (R * 1.22, -0.03, H * 0.72), (R * 1.45, -0.03, H * 1.02)], 4)
        Objet.tube(j, bec, lambda t: 0.16 - 0.085 * t, 9)
        anse([(-R * 0.28, 0, H * 1.04), (-R * 0.95, 0, H * 1.2), (-R * 1.36, 0, H * 0.82), (-R * 0.92, 0, H * 0.45)], 0.09)
        bande(H * 0.64, R * 0.95, 0.045)
        bande(H * 0.33, R * 0.99, 0.045)
        motifs(H * 0.48, R * 1.0, entre(p, 4, 8), 0.13)
        goutte(hu, bec[-1] + V((0.09, -0.02, -0.2)), 0.085)
        rond(hu, bec[-1], 0.075, 8, 4)
        for x, y, a in ((-0.35, -0.75, 0.4), (0.0, -0.82, -0.5))[:entre(p, 1, 2)]:
            olive(x, y, 0.09, a)
    elif p.variante == 3:
        H, R = 1.9 * L, 0.34 * e
        pot(j, [(0, 0), (R, 0.02), (R * 1.05, H * 0.1), (R, H * 0.55), (R * 0.82, H * 0.66), (R * 0.33, H * 0.74), (R * 0.3, H * 0.9), (R * 0.46, H * 0.93), (0, H * 0.92)])
        bouchon(H * 0.92, R * 0.3)
        anse([(-R * 0.3, 0, H * 0.86), (-R * 1.15, 0, H * 0.82), (-R * 1.15, 0, H * 0.68), (-R * 0.8, 0, H * 0.62)], 0.05)
        pot(d_, [(R * 1.05, H * 0.17), (R * 1.09, H * 0.19), (R * 1.07, H * 0.45), (R * 1.0, H * 0.47)])
        goutte(hu, (0, -R * 1.16, H * 0.29), R * 0.32)
        for dz in (0.0, 0.05):
            bande(H * 0.78 + dz, R * 0.33, 0.028)
        Objet.tube(liege, bez((0, -R * 0.34, H * 0.78), (R * 0.9, -R * 0.9, H * 0.72), (R * 0.85, -R * 1.15, H * 0.56), 5), 0.022, 4)
        Objet.boite(liege, (R * 0.85, -R * 1.2, H * 0.53), (0.2, 0.03, 0.14), 0.01, (0, 0.25, 0))
        pot(j, [(0, 0), (0.2, 0.02), (0.24, 0.3), (0.1, 0.4), (0.09, 0.52), (0.13, 0.55), (0, 0.54)], 12, (0.62, -0.25, 0))
        bouchon(0.54, 0.09, (0.62, -0.25))
        for i in range(entre(p, 2, 4)):
            olive(-0.52 - 0.12 * (i % 2), -0.4 + 0.13 * i, 0.09 + (0.14 if i == 3 else 0), i * 1.1)
    else:
        H, R = 1.0 * L, 0.66 * e
        pot(j, [(0, 0), (R * 0.75, 0.02), (R, H * 0.35), (R * 0.97, H * 0.7), (R * 0.8, H * 0.9), (R * 0.88, H), (R * 0.76, H * 1.02), (R * 0.7, H * 0.92), (0, H * 0.9)])
        pot(hu, [(R * 0.74, H * 0.95), (0, H * 0.97)])
        couv = pot(liege, [(0, 0), (R * 0.86, 0.0), (R * 0.82, 0.12), (R * 0.4, 0.2), (0, 0.21)], 18)
        couv += Objet.tour(liege, [(0.09, 0.2), (0.15, 0.3), (0.11, 0.4), (0, 0.42)], 10)
        Objet.transformer(couv, (0.3, 0.2, H * 1.14), (-0.1, 0.32, 0))
        for s in (-1, 1):
            anse([(s * R * 0.92, 0, H * 0.78), (s * R * 1.22, 0, H * 0.72), (s * R * 0.99, 0, H * 0.55)], 0.07)
        bande(H * 0.78, R * 0.93, 0.045)
        bande(H * 0.22, R * 0.93, 0.045)
        motifs(H * 0.5, R * 1.02, entre(p, 5, 9), 0.13)
        coulure(hu, (-0.2, -R * 0.78, H * 0.99), (-0.3, -R * 1.02, H * 0.45), 0.055)
        rond(hu, (-0.35, -0.8, 0.05), (0.26, 0.17, 0.07), 10, 4)


@veg("nectar")
def nectar(o, p):
    nec = o.bm("nectar", ton(p.c[0], 1.12), feu(p, "gelee"))
    a_ = o.bm("ecrin", p.c[1], "satin", False)
    v_ = o.bm("verdure", vert(p, 0.6), "satin", False)
    acc = o.bm("eclat", ton(p.c[2], 1.35), "brillant", False)
    e, L = p.epais ** 0.5, p.long

    def etincelle(q, r):
        q = V(q)
        for d in ((r, 0, 0), (0, 0, r * 1.6)):
            grain(acc, q, d, r * 0.22, V(d).length)

    def petale(a, l, w, z0, z1, bm, devant_bas=True):
        d = V((math.cos(a), math.sin(a), 0))
        haut_ = z1 if d.y > -0.35 or not devant_bas else z0 + (z1 - z0) * 0.25
        lame(bm, bez((0, 0, z0), d * l * 1.05 + V((0, 0, z0 + 0.02)), d * l * (1.1 if haut_ < z1 * 0.8 else 0.85) + V((0, 0, haut_)), 6),
             lambda t: w * math.sin(math.pi * min(1, t * 0.82 + 0.14)) ** 0.8 if t < 1 else 0, (-d.x * 0.3, -d.y * 0.3, 1), 0.04)

    if p.variante == 1:
        z = 0.62 * L
        for i in range(8):
            petale(i / 8 * TAU + 0.2, 0.7 * e, 0.3 * e, z, z + 0.55, a_)
        for i in range(5):
            petale(i / 5 * TAU + 0.55, 0.45 * e, 0.22 * e, z + 0.05, z + 0.45, a_)
        Objet.tube(v_, lisser([(0.15, 0, 0), (-0.06, 0, z * 0.5), (0, 0, z + 0.05)], 4), 0.075, 7)
        for s in (-1, 1):
            feuille_simple(v_, (0.0, 0, z * 0.35), (s * 0.85, -0.2, z * 0.75), 0.19)
        rond(nec, (0, 0, z + 0.3), (0.34 * e, 0.34 * e, 0.3), 16, 10)
        goutte(nec, (0.04, -0.62 * e, z - 0.12), 0.085)
        rond(acc, (-0.13, -0.3 * e, z + 0.43), (0.055, 0.03, 0.07), 7, 4)
        for i in range(entre(p, 2, 7)):
            etincelle((p.u(-0.6, 0.6), -0.3, z + p.u(0.65, 1.15)), p.u(0.05, 0.09))
    elif p.variante == 2:
        R = 0.58 * e
        H = L ** 0.7
        rond(nec, (0, 0, R), (R, R, R * 0.98), 20, 12)
        col = R * 1.9
        Objet.tube(a_, [(0, 0, col), (0, 0, col + 0.36 * H)], R * 0.27, 12)
        for z in (col + 0.02, col + 0.36 * H):
            tore(a_, (0, 0, z), R * 0.31, 0.05, (0, 0, 1), 16, 5)
        pot(v_, [(R * 0.22, col + 0.37 * H), (R * 0.32, col + 0.54 * H), (R * 0.24, col + 0.6 * H), (0, col + 0.62 * H)], 10)
        for k in range(4):
            a = -math.pi / 2 + (k - 1.5) * 1.25
            Objet.tube(a_, [(math.cos(a) * R * k_, math.sin(a) * R * k_, z) for k_, z in
                            ((0.3, col), (0.82, R * 1.6), (1.01, R), (0.82, R * 0.4), (0.3, R * 0.05))], 0.026, 4)
        lame(acc, [V((-R * 0.55 - 0.1 * math.sin(t * 3), -R * 0.82, R * (0.65 + t * 0.75))) for t in (i / 5 for i in range(6))],
             fuseau(0.075, 0.1, 0.1), (-0.4, -1, 0.2), 0.02)
        for i in range(entre(p, 2, 6)):
            rond(acc, (p.u(-0.1, 0.5) * R, -R * 0.93, R * p.u(0.55, 1.2)), p.u(0.025, 0.05), 6, 3)
        for i in range(5):
            a = i / 5 * TAU
            petale(a, 0.3, 0.09, col + 0.3 * H, col + 0.24 * H, v_, False)
        feuille_simple(v_, (0.25, -0.5, 0.05), (1.05, -0.45, 0.28), 0.17, 0.1, (0, -0.4, 1))
    elif p.variante == 3:
        d = V((0.55, -0.05, 0.85 * L)).normalized()
        q = V((-0.18, 0, 0.78 * L))
        Objet.tube(a_, [q + d * 0.25, q + d * 1.45 * L ** 0.4], lambda t: 0.065 + 0.035 * (t > 0.9), 8)
        n = entre(p, 4, 6)
        for i in range(n):
            t = i / (n - 1)
            vs = Objet.tour(a_, [(0.07, -0.05), (0.2 + 0.09 * math.sin(math.pi * (0.2 + 0.6 * t)), -0.02), (0.2 + 0.09 * math.sin(math.pi * (0.2 + 0.6 * t)), 0.03), (0.07, 0.06)], 14)
            Objet.transformer(vs, q - d * 0.22 + d * t * 0.45, (0, math.atan2(d.x, d.z), 0))
        rond(nec, q - d * 0.05, (0.31 * e, 0.31 * e, 0.36), 14, 9)
        a = q - d * 0.3
        fil = [a, a + V((-0.05, -0.02, -0.18)), V((a.x - 0.04, a.y - 0.02, 0.22))]
        Objet.tube(nec, lisser(fil, 4), lambda t: 0.07 - 0.075 * math.sin(math.pi * t) * 0.6, 7)
        rond(nec, (fil[-1].x, fil[-1].y, 0.1), (0.42 * e, 0.3, 0.12), 14, 6)
        goutte(nec, q + V((0.22, -0.2, -0.4)), 0.07)
        for s in (-1, 1):
            petale(math.pi / 2 - s * 2.2, 0.85, 0.22, 0.02, 0.12, v_, False)
        for i in range(entre(p, 2, 6)):
            etincelle((p.u(-0.85, 0.1), -0.35, p.u(0.5, 1.3)), p.u(0.05, 0.085))
    else:
        R = 0.55 * e
        z = R + 0.14
        vs = Objet.tour(nec, [(0, -R), (R * 0.66, -R * 0.78), (R, -R * 0.12), (R * 0.86, R * 0.42), (R * 0.45, R * 0.95), (R * 0.16, R * 1.5 * L), (0, R * 2.05 * L)], 18, (0, 0, z))
        for v in vs:
            v.co.x += 0.18 * max(0, (v.co.z - z) / (R * 2.05 * L)) ** 2
        lame(acc, [V((-R * 0.62 + 0.25 * t * t * R, -R * 0.82 + 0.3 * t * t * R, z - R * 0.35 + t * R * 0.9)) for t in (i / 5 for i in range(6))],
             fuseau(0.08, 0.1, 0.1), (-0.5, -1, 0.2), 0.02)
        rond(acc, (-R * 0.55, -R * 0.83, z - R * 0.55), 0.045, 7, 4)
        for i in range(7):
            petale(i / 7 * TAU + 0.4, 1.0, 0.27, 0.02, 0.4, a_)
        for i in range(5):
            petale(i / 5 * TAU, 0.75, 0.16, 0.0, 0.16, v_, False)
        for x, y, r in ((0.78, -0.45, 0.13), (-0.8, -0.35, 0.1))[:entre(p, 1, 2)]:
            rond(nec, (x, y, 0.3), r, 10, 6)
        for i in range(entre(p, 2, 6)):
            etincelle((p.u(-0.8, 0.8), -0.2, p.u(0.8, 1.9)), p.u(0.05, 0.085))


@veg("sel_tas")
def sel_tas(o, p):
    sel = o.bm("sel", p.c[0], p.fini or "satin", False)
    cr = o.bm("cristaux", ton(p.c[0], 1.4), feu(p, "brillant"), False)
    sup = o.bm("support", p.c[1], "mat", False)
    gem = o.bm("eclats", p.c[2], "brillant", False)
    e, L = p.epais, p.long

    def cube_(c, t, bm=None, droit=False):
        rot = (p.u(-0.15, 0.15), p.u(-0.15, 0.15), p.u(0, 1.5)) if droit else (p.u(-0.7, 0.7), p.u(-0.7, 0.7), p.u(0, 1.5))
        cube(bm or cr, c, t, rot)

    def tas(c, R, H, n_cubes, t=0.15):
        c = V(c)
        vs = Objet.tour(sel, [(R, 0), (R * 0.8, H * 0.2), (R * 0.5, H * 0.55), (R * 0.22, H * 0.86), (0, H)], 14, c)
        for v in vs:
            if v.co.z > c.z + 0.01:
                v.co.x += p.u(-0.05, 0.05)
                v.co.z += p.u(-0.04, 0.04)
        for i in range(n_cubes):
            a = i * 2.39996
            r = 0.95 * R * math.sqrt((i + 0.5) / n_cubes)
            z = H * max(0.0, 1 - r / R) ** 0.85
            cube_(c + V((math.cos(a) * r, math.sin(a) * r, z + t * 0.2)), t * p.u(0.6, 1.25), gem if i % 6 == 2 else cr)

    if p.variante == 1:
        tas((0, 0, 0), 0.9, 0.9 * L * e ** 0.4, entre(p, 16, 34))
        for i in range(entre(p, 3, 8)):
            a = p.u(-2.9, -0.2)
            cube_((math.cos(a) * p.u(0.95, 1.2), math.sin(a) * p.u(0.95, 1.2), 0.05), p.u(0.07, 0.13))
    elif p.variante == 2:
        Objet.tour(sup, [(0, 0), (0.7, 0.0), (0.82, 0.1), (1.05, 0.32), (0.97, 0.36), (0.78, 0.2), (0, 0.18)], 18)
        tore(sup, (0, 0, 0.33), 1.01, 0.045, (0, 0, 1), 24, 4)
        for i in range(entre(p, 5, 10)):
            a = i * 2.39996
            r = 0.55 * math.sqrt((i + 0.3) / 9)
            t = (0.46 - 0.2 * r) * e ** 0.5
            cube_((math.cos(a) * r, math.sin(a) * r, 0.3 + t * 0.4 + (0.5 - r) * 0.5 * L), t, sel if i % 2 else cr, True)
        tas((0, 0, 0.18), 0.82, 0.3 * L, entre(p, 8, 18), 0.11)
        cube_((0.02, -0.1, 0.62 + 0.45 * L), 0.26, gem)
    elif p.variante == 3:
        Objet.boule(sup, (0, 0.05, 0.1), (0.85, 0.6, 0.24), 0.25, 1, p.u(0, 9), 2.5)
        n = entre(p, 6, 11)
        for i in range(n):
            a = i * 2.39996
            r = 0.55 * math.sqrt(i / n)
            d = V((math.cos(a) * r * 1.3, math.sin(a) * r * 0.7, 1.0))
            l = (1.5 - r * 1.3) * L * p.u(0.85, 1.1)
            rr = (0.24 - r * 0.14) * e ** 0.7
            d.normalize()
            b = V((math.cos(a) * r * 0.9, math.sin(a) * r * 0.6, 0.15))
            vs = Objet.boite(sel if i % 2 else cr, (0, 0, l / 2), (rr * 1.6, rr * 1.6, l), rr * 0.22, (0, 0, a))
            m = Matrix.Translation(b) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
            for v in vs:
                v.co = m @ v.co
            if i % 3 == 0:
                cube_(b + d * l + V((0, -0.05, 0)), rr * 1.0, gem)
        for i in range(entre(p, 5, 14)):
            a = p.u(-3.0, -0.1)
            cube_((math.cos(a) * p.u(0.6, 0.95), math.sin(a) * p.u(0.45, 0.7), p.u(0.08, 0.24)), p.u(0.09, 0.16), gem if i % 4 == 0 else cr)
    else:
        W, H = 0.95, 0.42 * e ** 0.6
        places = [(-0.42, 0.15, 0.5, 0.12), (0.45, 0.25, 0.5, -0.15), (0.0, 0.2, 1.52, 0.3)]
        for x, y, z, a in places:
            vs = Objet.boite(sel, (x, y, z * H), (W * 0.82 * L ** 0.4, 0.55, H), 0.06, (0, 0, a))
            m = Matrix.Rotation(a, 3, "Z")
            for i in range(entre(p, 2, 7)):
                q = m @ V((p.u(-0.3, 0.3), -0.28, p.u(-0.35, 0.35) * H))
                cube_(V((x, y, z * H)) + q, p.u(0.05, 0.1), cr, True)
            Objet.tube(sup, [V((x, y, z * H)) + m @ V((0.12, dy, dz)) for dy, dz in
                             ((-0.295, -H / 2), (-0.3, 0), (-0.295, H / 2), (0.29, H / 2))], 0.035, 5)
        tas((0.45 * L, -0.45, 0), 0.46, 0.42 * L, entre(p, 7, 15), 0.12)
        cube_((-0.55, -0.45, 0.16), 0.3, gem, True)


@veg("spore")
def spore(o, p):
    sac = o.bm("sac", p.c[0], p.fini or "satin", False)
    pied = o.bm("pied", p.c[1], "mat", False)
    sp = o.bm("spores", ton(p.c[2], 1.1), "lueur" if p.lueur else "brillant")
    om = o.bm("taches", ton(p.c[0], 0.6), "mat", False)
    e, L = p.epais ** 0.6, p.long

    def nuage(c, rx, rz, n):
        for i in range(n):
            a = i * 2.39996
            r = math.sqrt((i + 0.6) / n)
            q = V((c[0] + math.cos(a) * rx * r, c[1] + p.u(-0.12, 0.12), c[2] + math.sin(a) * rz * r))
            rond(sp, q, p.u(0.035, 0.085), 6, 3)

    def mousse_(r):
        for i in range(entre(p, 5, 9)):
            a = i / entre(p, 5, 9) * TAU
            lame(pied, bez((0, 0, 0.04), (math.cos(a) * r * 0.6, math.sin(a) * r * 0.5, 0.22),
                           (math.cos(a) * r * p.u(0.9, 1.25), math.sin(a) * r * 0.9, 0.04), 4), lambda t: 0.1 * (1 - t), (0, 0, 1), 0.03)

    def verrues(c, R, H, n):
        for i in range(n):
            a = -math.pi / 2 + p.u(-1.4, 1.4)
            h = p.u(-0.5, 0.6)
            k = math.sqrt(1 - h * h)
            d = V((math.cos(a) * k * R, math.sin(a) * k * R, h * H))
            grain(om, V(c) + d, d, R * 0.09, R * 0.09)

    if p.variante == 1:
        R, z = 0.6 * e, 0.6 * e
        rz = R * 0.92
        rangs = [[V((0, 0, z - rz))]]
        cotes = 18
        for i in range(1, 9):
            a = -math.pi / 2 + math.pi * i / 10
            rangs.append([V((math.cos(k / cotes * TAU) * R * math.cos(a), math.sin(k / cotes * TAU) * R * math.cos(a),
                             z + rz * math.sin(a) + (p.u(-0.05, 0.09) if i == 8 else 0))) for k in range(cotes)])
        grille(sac, rangs, fermeture=True)
        grille(om, [rangs[-1], [q.lerp(V((0, 0, z + rz * 0.5)), 0.6) for q in rangs[-1]], [V((0, 0, z + rz * 0.35))]], fermeture=True)
        for k in range(0, cotes, 3):
            q = rangs[-1][k]
            d = V((q.x, q.y, 0)).normalized()
            lame(sac, [q, q + d * 0.14 + V((0, 0, 0.1)), q + d * 0.3 + V((0, 0, 0.07))], fuseau(0.09, 0.8, 0.0), (d.x, d.y, 1), 0.02)
        verrues((0, 0, z), R, rz, entre(p, 8, 24))
        nuage((0.06, 0, z + rz + 0.55 * L), 0.6, 0.45 * L, entre(p, 10, 22))
        mousse_(R * 1.25)
    elif p.variante == 2:
        places = [(0.0, 0, 1.25, 0.38), (-0.6, -0.12, 0.72, 0.25), (0.58, -0.05, 0.85, 0.29), (0.3, -0.3, 0.42, 0.17), (-0.34, 0.15, 1.75, 0.18)]
        for i, (x, y, z, r) in enumerate(places[:entre(p, 3, 4)]):
            r *= e
            z *= L
            rond(sac, (x, y, z), r, 10, 7)
            for k in range(entre(p, 5, 7)):
                a, b = k * 2.39996, -0.6 + 1.5 * (k + 0.5) / 7
                c = math.sqrt(max(0, 1 - b * b))
                d = V((math.cos(a) * c, math.sin(a) * c, b))
                q = V((x, y, z)) + d * r
                Objet.tube(om, [q, q + d * r * 0.62], 0.02, 3, bouts=False)
                grain(sp, q + d * r * 0.68, d, r * 0.17, r * 0.2)
            Objet.tube(pied, lisser([(x * 0.1, y * 0.3, 0.05), (x * 0.7 + 0.1, y, z * 0.45), (x, y, z - r * 0.9)], 3), effile(0.05, 0.025), 4)
            rond(sp, (x - r * 0.3, y - r * 0.9, z + r * 0.3), r * 0.17, 6, 4)
        nuage((0, -0.1, 1.2 * L), 1.0, 0.85 * L, entre(p, 4, 7))
        mousse_(0.55)
    elif p.variante == 3:
        n = entre(p, 4, 5)
        for i in range(n):
            x = (i / (n - 1) - 0.5) * 1.5
            y = (i % 2) * 0.22 - 0.14
            h = 1.6 * L * (1 - abs(x) * 0.4) * p.u(0.82, 1.08)
            pts = lisser([(x * 0.22, y * 0.4, 0.04), (x * 0.4, y, h * 0.55), (x * 0.9 + p.u(-0.1, 0.1), y, h)], 3)
            Objet.tube(pied, pts, effile(0.06, 0.035), 4)
            t = pts[-1]
            r = 0.17 * e
            vs = Objet.tour(sac, [(0, -r * 0.7), (r * 0.72, -r * 0.35), (r, r * 0.45), (r * 0.82, r * 1.2), (r * 0.6, r * 1.35), (0, r * 1.2)], 9)
            vs += tore(om, (0, 0, r * 1.3), r * 0.68, r * 0.17, (0, 0, 1), 8, 3)
            for k in range(3):
                a = k * 2.39996
                vs += rond(sp, (math.cos(a) * r * 0.38, math.sin(a) * r * 0.38, r * (1.38 + 0.12 * (k == 0))), r * 0.34, 6, 3)
            Objet.transformer(vs, t, (0.18, (t.x - pts[-3].x) * 1.5, 0))
            if i % 2 == 0:
                nuage((t.x + 0.05, t.y - 0.05, t.z + 0.45), 0.15, 0.15, 2)
        mousse_(0.7)
    else:
        R = 0.62 * e
        H = 1.25 * L ** 0.7
        for s in (-1, 1):
            vs = []
            n, m = 8, 8

            def pt(i, j, k):
                t = i / n
                a = math.pi / 2 - s * math.pi / 2 + (j / m - 0.5) * math.pi * 1.05
                r = R * k * math.sin(math.pi * (0.14 + 0.83 * t)) ** 0.75
                z = H * t + (0.09 * ((j % 2) * 2 - 1) if i == n else 0)
                return V((math.cos(a) * r * 0.85, math.sin(a) * r + 0.1, z))
            ext = [[pt(i, j, 1) for j in range(m + 1)] for i in range(n + 1)]
            inte = [[pt(i, j, 0.82) for j in range(m + 1)] for i in range(n + 1)]
            vs += grille(sac, ext) + grille(om, inte) + grille(sac, [ext[-1], inte[-1]])
            vs += grille(sac, [[ext[i][0], inte[i][0]] for i in range(n + 1)]) + grille(sac, [[ext[i][m], inte[i][m]] for i in range(n + 1)])
            Objet.transformer(vs, (s * 0.1, 0, 0), (0, s * 0.3, 0))
        for i in range(entre(p, 14, 22)):
            a = i * 2.39996
            r = math.sqrt((i + 0.5) / 22)
            rond(sp, (math.cos(a) * R * 0.45 * r, 0.0 + math.sin(a) * 0.12, H * 0.48 + math.sin(a) * H * 0.3 * r), p.u(0.08, 0.14), 6, 3)
        nuage((0, -0.15, H + 0.42), 0.6, 0.35, entre(p, 4, 9))
        Objet.tube(pied, [(0, 0.1, 0.1), (0.05, 0.1, -0.2)], 0.08, 7)
        mousse_(0.7)
