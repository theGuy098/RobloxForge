"""Formes travaillées pour les pièces de kit (phase 2). Toutes écrivent dans k.bm(materiau).

Repère : Z vers le haut. `m` = Matrix facultative appliquée à la forme.
"""
import math
import random

import bpy  # noqa: F401
import bmesh
from mathutils import Matrix, Vector

TAU = 2 * math.pi


def _v(bm, p, m):
    return bm.verts.new(m @ Vector(p) if m else p)


def _f(bm, vs):
    vs = [v for i, v in enumerate(vs) if v is not vs[i - 1]]
    if len(vs) > 2:
        try:
            bm.faces.new(vs)
        except ValueError:
            pass


def grille(k, mat, f, nu, nv, m=None, ferme_u=False):
    """Surface paramétrée f(u, v) -> point, u et v dans 0..1."""
    bm = k.bm(mat)
    nu_ = nu if ferme_u else nu + 1
    g = [[_v(bm, f(i / nu, j / nv), m) for i in range(nu_)] for j in range(nv + 1)]
    for j in range(nv):
        for i in range(nu):
            a, b = i, (i + 1) % nu_
            _f(bm, [g[j][a], g[j][b], g[j + 1][b], g[j + 1][a]])
    return g


def tour(k, mat, profil, n=32, m=None, module=None, bouchons=True):
    """Révolution d'un profil [(rayon, z)] de bas en haut. module(angle, t, z) multiplie le rayon."""
    bm = k.bm(mat)
    an = []
    for j, (r, z) in enumerate(profil):
        t = j / max(1, len(profil) - 1)
        an.append([_v(bm, (r * (module(a, t, z) if module else 1) * math.cos(a),
                           r * (module(a, t, z) if module else 1) * math.sin(a), z), m)
                   for a in (TAU * i / n for i in range(n))])
    for a, b in zip(an, an[1:]):
        for i in range(n):
            _f(bm, [a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]])
    if bouchons:
        if profil[0][0] > 0.01:
            _f(bm, an[0][::-1])
        if profil[-1][0] > 0.01:
            _f(bm, an[-1])


def cannelures(nb, creux):
    """Module pour `tour` : nb cannelures creusées à arêtes vives."""
    return lambda a, t, z: 1 - creux * math.sqrt(max(0, 1 - (2 * ((a / TAU * nb) % 1) - 1) ** 2))


def godrons(nb, relief):
    return lambda a, t, z: 1 + relief * abs(math.sin(a * nb / 2)) - relief / 2


def boite(k, mat, c, t, biseau=0.12, rot=0.0, m=None, seg=2):
    """Boîte aux arêtes arrondies ; c = centre."""
    bm2 = bmesh.new()
    bmesh.ops.create_cube(bm2, size=1)
    bmesh.ops.scale(bm2, vec=t, verts=bm2.verts)
    b = min(biseau, min(t) * 0.45)
    if b > 0:
        bmesh.ops.bevel(bm2, geom=bm2.edges[:], offset=b, segments=seg, affect="EDGES", profile=0.6)
    mm = Matrix.Translation(c) @ Matrix.Rotation(rot, 4, "Z")
    verser(k, mat, bm2, m @ mm if m else mm)


def verser(k, mat, bm2, m=None):
    bm, cor = k.bm(mat), {}
    for v in bm2.verts:
        cor[v] = _v(bm, v.co, m)
    for f in bm2.faces:
        _f(bm, [cor[v] for v in f.verts])
    bm2.free()


def moulure(k, mat, profil, chemin, ferme=False, m=None, haut=(0, 0, 1)):
    """Profil [(saillie, hauteur)] tiré le long d'un chemin plan (onglets justes). Saillie vers la droite du chemin."""
    bm = k.bm(mat)
    P, H = [Vector(p) for p in chemin], Vector(haut)
    n = len(P)
    rangs = []
    for i, p in enumerate(P):
        d1 = (p - P[i - 1]).normalized() if ferme or i else None
        d2 = (P[(i + 1) % n] - p).normalized() if ferme or i < n - 1 else None
        d1, d2 = d1 or d2, d2 or d1
        n1, n2 = d1.cross(H).normalized(), d2.cross(H).normalized()
        b = (n1 + n2).normalized()
        b /= max(0.3, b.dot(n1))
        rangs.append([_v(bm, p + b * s + H * h, m) for s, h in profil])
    for i in range(n if ferme else n - 1):
        a, b = rangs[i], rangs[(i + 1) % n]
        for j in range(len(profil) - 1):
            _f(bm, [a[j], b[j], b[j + 1], a[j + 1]])
    if not ferme:
        _f(bm, rangs[0])
        _f(bm, rangs[-1][::-1])


def cadre_rect(cx, cy, lx, ly, z=0.0):
    """Chemin rectangulaire horizontal, saillie vers l'extérieur."""
    a, b = lx / 2, ly / 2
    return [(cx - a, cy - b, z), (cx + a, cy - b, z), (cx + a, cy + b, z), (cx - a, cy + b, z)]


def corniche(h, s, n=5):
    """Profil de corniche : listel, cavet, quart de rond, larmier. Hauteur h, saillie s."""
    p = [(0, 0), (0.12 * s, 0), (0.12 * s, 0.12 * h)]
    p += [(0.12 * s + 0.45 * s * (1 - math.cos(i / n * math.pi / 2)), 0.12 * h + 0.36 * h * math.sin(i / n * math.pi / 2)) for i in range(1, n + 1)]
    p += [(0.66 * s, 0.48 * h), (0.66 * s, 0.56 * h)]
    p += [(0.66 * s + 0.28 * s * math.sin(i / n * math.pi / 2), 0.56 * h + 0.24 * h * (1 - math.cos(i / n * math.pi / 2))) for i in range(1, n + 1)]
    return p + [(s, 0.80 * h), (s, h), (0, h)]


def tube(k, mat, pts, r, n=8, m=None, bouts=True):
    """Tube continu le long de points ; r = nombre ou fonction de t."""
    bm = k.bm(mat)
    P = [Vector(p) for p in pts]
    rr = r if callable(r) else (lambda t: r)
    ref, an = None, []
    for i, p in enumerate(P):
        d = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized()
        if ref is None:
            ref = d.orthogonal().normalized()
        ref = (ref - d * ref.dot(d)).normalized()
        q, e = d.cross(ref), rr(i / (len(P) - 1))
        an.append([_v(bm, p + (ref * math.cos(TAU * j / n) + q * math.sin(TAU * j / n)) * e, m) for j in range(n)])
    for a, b in zip(an, an[1:]):
        for j in range(n):
            _f(bm, [a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]])
    if bouts:
        _f(bm, an[0][::-1])
        _f(bm, an[-1])


def spirale(k, mat, centre, r, tours, ep, m=None, sens=1, depart=0.0, n=36):
    """Volute dans le plan XZ, du bord vers le centre."""
    pts = []
    for i in range(n + 1):
        t = i / n
        a = depart + sens * t * tours * TAU
        q = r * (1 - 0.88 * t ** 0.8)
        pts.append((centre[0] + q * math.cos(a), centre[1], centre[2] + q * math.sin(a)))
    tube(k, mat, pts, lambda t: ep * (1 - 0.45 * t), 8 if n > 28 else 6, m)
    tour(k, mat, [(0.001, -ep), (r * .16, -ep * .8), (r * .16, ep * .8), (0.001, ep)], 10,
         (m or Matrix()) @ Matrix.Translation(pts[-1]) @ Matrix.Rotation(math.pi / 2, 4, "X"), bouchons=False)


def acanthe(k, mat, h, l, m=None, sortie=0.45, lobes=4, nu=12, nv=14):
    """Feuille d'acanthe dressée contre un support (dos vers +Y, pointe qui se recourbe vers -Y)."""
    def f(u, v):
        s = 2 * u - 1
        dent = abs(math.sin(math.pi * lobes * v)) ** 0.7
        demi = l / 2 * (0.42 + 0.58 * math.sin(math.pi * min(1, 0.05 + 0.82 * v)) ** 0.8) * (0.58 + 0.42 * dent)
        if v > 0.9:
            demi *= 1 - 0.75 * ((v - 0.9) / 0.1) ** 2
        a = max(0, v - 0.6) / 0.4
        z = h * (min(v, 0.6) / 0.6 * 0.84 + 0.16 * math.sin(a * math.pi * 0.85)) + 0.10 * h * abs(s) * dent * (1 - v)
        y = -sortie * h * (0.08 * v + 0.62 * a ** 1.8 + 0.18 * a)
        cote = 0.10 * l * math.exp(-(s / 0.16) ** 2) + 0.05 * l * (0.5 + 0.5 * math.cos(math.pi * 5 * abs(s) - 3 * v))
        return (s * demi, y - cote * (1 - 0.35 * v) - 0.16 * l * (1 - s * s) - 0.05 * l, z)
    grille(k, mat, f, nu, nv, m)


def rang_feuilles(k, mat, nb, rayon, z, h, l, decale=0.0, **kw):
    for i in range(nb):
        a = TAU * (i + decale) / nb
        acanthe(k, mat, h, l, Matrix.Rotation(a, 4, "Z") @ Matrix.Translation((0, -rayon, z)), **kw)


def perles(k, mat, centre, rayon, nb, r, n=6):
    for i in range(nb):
        a = TAU * i / nb
        bille(k, mat, (centre[0] + rayon * math.cos(a), centre[1] + rayon * math.sin(a), centre[2]), r, n)


def bille(k, mat, c, r, n=8, m=None):
    tour(k, mat, [(r * math.sin(math.pi * i / (n // 2 + 1)) or 0.001, -r * math.cos(math.pi * i / (n // 2 + 1))) for i in range(n // 2 + 2)],
         n, (m or Matrix()) @ Matrix.Translation(c), bouchons=False)


def livre(k, cuir, papier, dorure, x, y, z, ep, h, prof, m0=None, incl=0.0, nerfs=3):
    """Livre debout, dos vers -Y, coin bas gauche avant en (x, y, z)."""
    m = (m0 or Matrix()) @ Matrix.Translation((x + ep / 2, y, z)) @ Matrix.Rotation(incl, 4, "Y")
    e = min(0.10, ep * 0.16)
    n = 5
    ext = [(-ep / 2 * math.cos(math.pi * i / n), -0.32 * ep * math.sin(math.pi * i / n)) for i in range(n + 1)]
    cont = [(-ep / 2, prof)] + ext + [(ep / 2, prof), (ep / 2 - e, prof), (ep / 2 - e, 0.12 * ep), (-ep / 2 + e, 0.12 * ep), (-ep / 2 + e, prof)]
    bm = k.bm(cuir)
    b, t = [_v(bm, (px, py, 0), m) for px, py in cont], [_v(bm, (px, py, h), m) for px, py in cont]
    for i in range(len(cont)):
        j = (i + 1) % len(cont)
        _f(bm, [b[i], b[j], t[j], t[i]])
    _f(bm, t)
    boite(k, papier, (0, prof * 0.52, h * 0.5), (ep - 2 * e, prof * 0.86, h - 0.22), 0, m=m)
    for i in range(nerfs):
        zz = h * (0.16 + 0.68 * i / max(1, nerfs - 1))
        moulure(k, dorure if i in (0, nerfs - 1) else cuir, [(0.0, -0.06), (0.06, 0.0), (0.0, 0.06)],
                [(px, py, zz) for px, py in ext], m=m)


def jet(k, mat, a, b, haut, r=0.06, n=5, seg=10):
    """Filet d'eau : parabole fine qui se brise en gouttes."""
    a, b = Vector(a), Vector(b)
    pts = [a.lerp(b, i / seg) + Vector((0, 0, 4 * haut * (i / seg) * (1 - i / seg))) for i in range(seg + 1)]
    tube(k, mat, pts, lambda t: r * (1 - 0.55 * t), n)


def feuilles(k, mat, centre, rayon, nb, taille, rng, aplat=0.8):
    """Masse de vraies feuilles pliées, réparties en coquille."""
    bm = k.bm(mat)
    c = Vector(centre)
    for _ in range(nb):
        d = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))).normalized()
        p = c + Vector((d.x, d.y, d.z * aplat)) * rayon * rng.uniform(0.62, 1.0)
        axe = (d + Vector((rng.uniform(-.7, .7), rng.uniform(-.7, .7), rng.uniform(-.9, .3)))).normalized()
        cote = axe.cross(d + Vector((0.01, 0.02, 0))).normalized()
        nor = cote.cross(axe)
        t = taille * rng.uniform(0.7, 1.25)
        q = [bm.verts.new(p + axe * t * u + cote * t * w + nor * t * z) for u, w, z in
             ((0, 0, 0), (0.35, 0.26, 0.10), (0.75, 0.2, 0.06), (1, 0, -0.12), (0.75, -0.2, 0.06), (0.35, -0.26, 0.10), (0.5, 0, 0))]
        for i, j in ((0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 0)):
            _f(bm, [q[i], q[j], q[6]])
