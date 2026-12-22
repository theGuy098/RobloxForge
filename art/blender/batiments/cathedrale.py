"""Cathédrale de la Braise Première : cathédrale, cloître, palais du Primat, crypte et prison (2 240 x 2 240 studs).

Tout est posé sur une trame de 80 studs (M). Une salle = un rectangle de cases ; murs, voûtes, toits, piliers et
collisions en découlent (classe Niveau). Le vaisseau central, les tours et le sous-sol ont leurs pièces propres.
Les hauteurs sont données par rapport au dallage du rez-de-chaussée, posé à Z = 6 au-dessus du terrain.
"""
import math
import os
import random
import sys
import zlib

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402  (avant bmesh)
import bmesh  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

import commun  # noqa: E402

Z = 6.0      # hauteur du podium au-dessus du terrain
M = 80.0     # trame
HN = 400.0   # sommet des murs du grand vaisseau
TRIB = 168.0  # sol des tribunes et de l'orgue
BEFFROI = 392.0
CRY, PRI = -56.0, -112.0
HAUT = {1: 100.0, 2: 160.0, "S": 50.0}

bat = commun.Batiment("cathedrale", "Cathédrale de la Braise Première", (2240, 2240), (3, 3))
for cle, rgb, mat, tr in (
        ("Pierre", (112, 101, 90), "Limestone", 0), ("PierreClaire", (156, 142, 122), "Limestone", 0),
        ("PierreSombre", (72, 67, 67), "Slate", 0), ("Voute", (124, 108, 92), "Limestone", 0),
        ("Cave", (122, 112, 101), "Cobblestone", 0),
        ("Ardoise", (48, 45, 48), "Slate", 0), ("Or", (206, 158, 72), "Metal", 0), ("Fer", (52, 50, 54), "Metal", 0),
        ("Bronze", (142, 84, 50), "Metal", 0),
        ("Bois", (88, 56, 34), "Wood", 0), ("BoisClair", (146, 104, 64), "WoodPlanks", 0),
        ("Rouge", (128, 26, 30), "Fabric", 0), ("Bleu", (38, 52, 104), "Fabric", 0), ("Lin", (222, 212, 192), "Fabric", 0),
        ("Marbre", (184, 172, 156), "Marble", 0), ("MarbreNoir", (48, 44, 50), "Marble", 0),
        ("Livres", (110, 46, 38), "SmoothPlastic", 0), ("LivresB", (40, 66, 74), "SmoothPlastic", 0),
        ("Flamme", (255, 168, 66), "Neon", 0), ("Braise", (255, 96, 28), "Neon", 0),
        ("Os", (212, 200, 172), "SmoothPlastic", 0), ("Paille", (176, 148, 84), "Fabric", 0),
        ("Herbe", (84, 116, 58), "Grass", 0), ("Feuillage", (62, 98, 48), "LeafyGrass", 0),
        ("Eau", (62, 120, 140), "Glass", 0.35), ("Verre", (206, 224, 228), "Glass", 0.65), ("Porphyre", (112, 40, 36), "Marble", 0), ("Lune", (150, 186, 214), "Neon", 0.25), ("Rayon", (150, 186, 214), "Neon", 0.6), ("Etain", (178, 184, 192), "Metal", 0),
        ("Vitrail_Bleu", (30, 48, 148), "Glass", 0.22), ("Vitrail_Rouge", (200, 26, 34), "Glass", 0.22),
        ("Vitrail_Or", (250, 184, 48), "Glass", 0.22), ("Vitrail_Vert", (30, 142, 88), "Glass", 0.22),
        ("Vitrail_Violet", (126, 48, 168), "Glass", 0.22), ("Vitrail_Ambre", (240, 112, 30), "Glass", 0.22)):
    bat.materiau(cle, rgb, mat, tr)
PAL = {"A": ("Vitrail_Bleu", "Vitrail_Rouge", "Vitrail_Or"), "B": ("Vitrail_Rouge", "Vitrail_Ambre", "Vitrail_Or"),
       "C": ("Vitrail_Bleu", "Vitrail_Ambre", "Vitrail_Rouge")}


def P(nom, x, y, z=0.0, rot=0.0, e=1.0):
    bat.poser(nom, x, y, z + Z, rot, e)


def C(x0, x1, y0, y1, z0, z1):
    bat.col(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2 + Z), (x1 - x0, y1 - y0, z1 - z0))


def PT(nom, x, y, z=0.0):
    bat.point(nom, x, y, z + Z)


def tourner(x, y, rot):
    a = math.radians(rot)
    return x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a)


# --- géométrie ---------------------------------------------------------------
def solide(k, mat, verts, faces):
    bm = k.bm(mat)
    vs = [bm.verts.new(v) for v in verts]
    bmesh.ops.recalc_face_normals(bm, faces=[bm.faces.new([vs[i] for i in f]) for f in faces])


def prisme(k, mat, poly, a, b, axe="y"):
    """Extrusion d'un polygone : axe y -> (x, z), axe z -> (x, y), axe x -> (y, z)."""
    f = {"y": lambda u, v, w: (u, w, v), "z": lambda u, v, w: (u, v, w), "x": lambda u, v, w: (w, u, v)}[axe]
    n = len(poly)
    solide(k, mat, [f(u, v, a) for u, v in poly] + [f(u, v, b) for u, v in poly],
           [tuple(range(n)), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)])


def face(k, mat, pts, vers):
    """Face orientée du côté du vecteur `vers` (Roblox n'affiche pas l'envers des faces)."""
    p = [Vector(q) for q in pts]
    n = Vector()
    for i in range(1, len(p) - 1):
        n += (p[i] - p[0]).cross(p[i + 1] - p[0])
    if n.length < 1e-6:
        return
    k.face(mat, None, p if n.dot(Vector(vers)) > 0 else p[::-1])


def boite(k, mat, x0, x1, y0, y1, z0, z1):
    k.box(mat, None, ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (x1 - x0, y1 - y0, z1 - z0))


def tuyau(k, mat, pts, r, ref, n=5):
    """Tube continu le long d'une courbe plane ; ref = normale (unitaire) du plan de la courbe. r : rayon ou liste."""
    bm = k.bm(mat)
    p = [Vector(q) for q in pts]
    ref = Vector(ref).normalized()
    rings = []
    for i, q in enumerate(p):
        t = (p[min(i + 1, len(p) - 1)] - p[max(i - 1, 0)]).normalized()
        o = t.cross(ref)
        ri = r[i] if isinstance(r, (list, tuple)) else r
        rings.append([bm.verts.new(q + (ref * math.cos(a) + o * math.sin(a)) * ri)
                      for a in (math.tau * j / n for j in range(n))])
    for a, b in zip(rings, rings[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], b[j], b[i]))


def tour(k, mat, prof, n=8, c=(0, 0, 0), sx=1.0, sy=1.0, a0=0.0, plis=0.0):
    """Solide de révolution. prof = [(rayon, z)] de bas en haut."""
    bm = k.bm(mat)
    rings = []
    for r, z in prof:
        r = max(r, 0.02)
        rings.append([bm.verts.new((c[0] + math.cos(a0 + math.tau * i / n) * r * sx * (1 + plis * (i % 2)),
                                    c[1] + math.sin(a0 + math.tau * i / n) * r * sy * (1 + plis * (i % 2)), c[2] + z))
                      for i in range(n)])
    for a, b in zip(rings, rings[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], b[j], b[i]))
    if len(prof) > 3 and math.dist(prof[0], prof[-1]) < 0.02 * prof[0][0] + 0.02:
        return  # anneau creux : pas de fonds
    if prof[0][0] > 0.05:
        bm.faces.new(rings[0][::-1])
    if prof[-1][0] > 0.05:
        bm.faces.new(rings[-1])


def bille(k, mat, c, r, n=8, sz=1.0):
    tour(k, mat, [(r * math.sin(t), -r * sz * math.cos(t)) for t in (math.pi * i / 5 for i in range(6))], n, c)


def arc(cx, l, zs, zh, n=7):
    """Arc brisé, de gauche à droite."""
    a, r = l / 2, max(zh - zs, l / 2)
    c = (r * r - a * a) / (2 * a)
    R = a + c
    t = math.acos(min(1, c / R))
    g = [(cx + c - R * math.cos(t * i / n), zs + R * math.sin(t * i / n)) for i in range(n + 1)]
    return g + [(2 * cx - x, z) for x, z in g[-2::-1]]


def baie(cx, l, zb, zs, zh, n=7):
    return [(cx - l / 2, zb)] + arc(cx, l, zs, zh, n) + [(cx + l / 2, zb)]


def accolade(cx, l, zs, zh, n=7):
    """Arc en accolade (flamboyant)."""
    g = []
    for i in range(n * 2 + 1):
        t = i / (2 * n)
        x = cx - l / 2 * (1 - t) ** 1.0
        z = (math.sin(math.pi / 2 * min(1, t / 0.6)) * 0.62 if t < 0.6 else 0.62 + 0.38 * ((t - 0.6) / 0.4) ** 2)
        g.append((x, zs + (zh - zs) * z))
    return g + [(2 * cx - x, z) for x, z in g[-2::-1]]


def balayer(k, mat, pts, w, y0, y1, ferme=False):
    """Moulure de section rectangulaire le long d'une ligne du plan (x, z), entre y0 et y1."""
    bm, n = k.bm(mat), len(pts)
    g, d = [], []
    for i, (x, z) in enumerate(pts):
        a = pts[i - 1] if i or ferme else pts[i]
        b = pts[(i + 1) % n] if i < n - 1 or ferme else pts[i]
        u, v = Vector((x - a[0], z - a[1])), Vector((b[0] - x, b[1] - z))
        u = u.normalized() if u.length > 1e-6 else v.normalized()
        v = v.normalized() if v.length > 1e-6 else u
        t = (u + v).normalized() if (u + v).length > 1e-3 else u
        m = w / 2 / max(0.45, abs(t.dot(u)))
        g.append((x - t.y * m, z + t.x * m))
        d.append((x + t.y * m, z - t.x * m))
    V = [[bm.verts.new((p[0], y, p[1])) for p in q] for q, y in ((g, y0), (d, y0), (g, y1), (d, y1))]
    for i in range(n if ferme else n - 1):
        j = (i + 1) % n
        G0, D0, G1, D1 = V
        bm.faces.new((D0[i], D0[j], G0[j], G0[i]))
        bm.faces.new((G1[i], G1[j], D1[j], D1[i]))
        bm.faces.new((G0[i], G0[j], G1[j], G1[i]))
        bm.faces.new((D1[i], D1[j], D0[j], D0[i]))


def cercle(cx, cz, r, n=20, a0=0.0):
    return [(cx + r * math.cos(a0 + math.tau * i / n), cz + r * math.sin(a0 + math.tau * i / n)) for i in range(n)]


def pan(k, mat, x0, x1, z0, z1, y0, y1, trou=None, n=7):
    """Pan de mur percé d'une baie brisée trou = (cx, l, zb, zs, zh)."""
    if trou is None:
        return boite(k, mat, x0, x1, y0, y1, z0, z1)
    cx, l, zb, zs, zh = trou
    a, b = cx - l / 2, cx + l / 2
    if a > x0 + 0.01:
        boite(k, mat, x0, a, y0, y1, z0, z1)
    if b < x1 - 0.01:
        boite(k, mat, b, x1, y0, y1, z0, z1)
    if zb > z0 + 0.01:
        boite(k, mat, a, b, y0, y1, z0, zb)
    pts = arc(cx, l, zs, zh, n)
    for (xa, za), (xb, zb_) in zip(pts, pts[1:]):
        k.face(mat, None, [(xa, y0, za), (xb, y0, zb_), (xb, y0, z1), (xa, y0, z1)])
        k.face(mat, None, [(xa, y1, z1), (xb, y1, z1), (xb, y1, zb_), (xa, y1, za)])
        k.face(mat, None, [(xa, y0, za), (xa, y1, za), (xb, y1, zb_), (xb, y0, zb_)])
    face(k, mat, [(a, y0, z1), (b, y0, z1), (b, y1, z1), (a, y1, z1)], (0, 0, 1))


def pan_rond(k, mat, x0, x1, z0, z1, cx, cz, R, y0, y1, n=20):
    """Pan de mur percé d'un cercle (rosace)."""
    boite(k, mat, x0, cx - R, y0, y1, z0, z1)
    boite(k, mat, cx + R, x1, y0, y1, z0, z1)
    for s, zl in ((1, z1), (-1, z0)):
        p = [(cx - R * math.cos(math.pi * i / n), cz + s * R * math.sin(math.pi * i / n)) for i in range(n + 1)]
        for (xa, za), (xb, zb) in zip(p, p[1:]):
            for y, v in ((y0, -1), (y1, 1)):
                face(k, mat, [(xa, y, za), (xb, y, zb), (xb, y, zl), (xa, y, zl)], (0, v, 0))
            face(k, mat, [(xa, y0, za), (xa, y1, za), (xb, y1, zb), (xb, y0, zb)],
                 (cx - (xa + xb) / 2, 0, cz - (za + zb) / 2))
        face(k, mat, [(cx - R, y0, zl), (cx + R, y0, zl), (cx + R, y1, zl), (cx - R, y1, zl)], (0, 0, s))


def rogner(poly, clip):
    """Sutherland-Hodgman : poly ∩ clip (convexe)."""
    aire = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(clip, clip[1:] + clip[:1]))
    if aire < 0:
        clip = clip[::-1]
    for a, b in zip(clip, clip[1:] + clip[:1]):
        def cote(p):
            return (b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0])
        r = []
        for p, q in zip(poly, poly[1:] + poly[:1]):
            cp, cq = cote(p), cote(q)
            if cp >= 0:
                r.append(p)
            if cp * cq < 0:
                t = cp / (cp - cq)
                r.append((p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t))
        poly = r
        if len(poly) < 3:
            return []
    return poly


def verre(k, mat, poly, y=0.0):
    if len(poly) >= 3:
        for s in (-1, 1):
            face(k, mat, [(x, y + 0.12 * s, z) for x, z in poly], (0, s, 0))


def vitrail(k, forme, pal, cw, ch, y=0.0, graine=0):
    """Vitrage en losanges et bordures, rogné sur la baie (convexe)."""
    x0, x1 = min(p[0] for p in forme), max(p[0] for p in forme)
    z0, z1 = min(p[1] for p in forme), max(p[1] for p in forme)
    nx, nz = max(1, round((x1 - x0) / cw)), max(1, round((z1 - z0) / ch))
    dx, dz = (x1 - x0) / nx, (z1 - z0) / nz
    for i in range(nx):
        for j in range(nz):
            a, b, c, d = x0 + i * dx, x0 + (i + 1) * dx, z0 + j * dz, z0 + (j + 1) * dz
            mx, mz = (a + b) / 2, (c + d) / 2
            m = pal[1] if (j + graine) % 3 else pal[2]
            verre(k, m, rogner([(mx, c), (b, mz), (mx, d), (a, mz)], forme), y)
            for tri in ([(a, c), (mx, c), (a, mz)], [(mx, c), (b, c), (b, mz)], [(b, mz), (b, d), (mx, d)],
                        [(mx, d), (a, d), (a, mz)]):
                verre(k, pal[0], rogner(tri, forme), y)
    for j in range(1, nz):
        z = z0 + j * dz
        c = rogner([(x0, z - 0.2), (x1, z - 0.2), (x1, z + 0.2), (x0, z + 0.2)], forme)
        if c:
            boite(k, "Fer", min(p[0] for p in c), max(p[0] for p in c), y - 0.4, y + 0.4, z - 0.2, z + 0.2)


def remplage(k, mat, cx, l, zb, zs, zh, n, w, e):
    """Remplage récursif : meneaux, sous-arcs, soufflets."""
    if n < 2:
        return
    r = zh - zs
    for s in (-1, 1):
        sc, sl = cx + s * l / 4, l / 2
        balayer(k, mat, arc(sc, sl, zs, zs + r * 0.56, 5), w, -e, e)
        remplage(k, mat, sc, sl, zb, zs, zs + r * 0.56, n // 2, w * 0.75, e * 0.8)
    boite(k, mat, cx - w / 2, cx + w / 2, -e, e, zb, zs + r * 0.04)
    R, cz = l * 0.185, zs + r * 0.62
    balayer(k, mat, cercle(cx, cz, R, 14), w * 0.8, -e * 0.9, e * 0.9, True)
    if n >= 4:  # flammes tournoyantes dans l'oculus
        for q in range(4):
            a = q * math.pi / 2 + 0.4
            balayer(k, mat, [(cx + R * t * math.cos(a + 1.3 * t), cz + R * t * math.sin(a + 1.3 * t))
                             for t in (0.05, 0.4, 0.7, 0.98)], w * 0.5, -e * 0.6, e * 0.6)


def fenetre(k, cx, l, zb, zs, zh, n, pal, cw=7, ch=10, e=1.6, graine=0, cadre="PierreClaire"):
    f = baie(cx, l, zb, zs, zh, 8)
    vitrail(k, f, PAL[pal], cw, ch, 0, graine)
    balayer(k, cadre, f, 2.2, -e * 1.7, e * 1.7, True)
    remplage(k, cadre, cx, l, zb, zs, zh, n, 1.5, e)


def rosace(k, cx, cz, R, pal, y=0.0, n=16, mat="PierreClaire"):
    p = PAL[pal]
    rr = [0.0, 0.14, 0.42, 0.72, 1.0]
    for b in range(1, 5):
        for i in range(n * 2):
            a0, a1 = math.tau * i / (2 * n), math.tau * (i + 1) / (2 * n)
            q = [(cx + R * r * math.cos(a), cz + R * r * math.sin(a)) for r, a in
                 ((rr[b - 1], a0), (rr[b], a0), (rr[b], a1), (rr[b - 1], a1))]
            if b == 1:
                q = q[1:3] + [(cx, cz)]
            verre(k, p[(b + (i // 2 if b == 2 else i)) % 3] if b > 1 else p[1], q, y)
    for r, w in ((0.14, 1.2), (0.42, 1.4), (0.72, 1.4), (1.0, 3.0)):
        balayer(k, mat, cercle(cx, cz, R * r, 24 if r < 0.5 else 40), w * R / 40, y - 2, y + 2, True)
    for i in range(n):
        a = math.tau * i / n
        for s in (-1, 1):  # pétales en flamme
            balayer(k, mat, [(cx + R * r * math.cos(a + s * d), cz + R * r * math.sin(a + s * d)) for r, d in
                             ((0.42, 0), (0.55, 0.1), (0.68, 0.17), (0.85, 0.12), (0.99, 0.0))], 0.9 * R / 40, y - 1.4,
                    y + 1.4)
        if i % 2 == 0:
            balayer(k, mat, [(cx + R * r * math.cos(a), cz + R * r * math.sin(a)) for r in (0.14, 0.42)], R / 40,
                    y - 1.4, y + 1.4)


def crochets(k, mat, a, b, y, pas=8.0, r=1.4):
    """Feuilles de pierre le long d'un rampant (plan x, z)."""
    n = max(1, int(math.dist(a, b) / pas))
    for i in range(n):
        t = (i + 0.5) / n
        x, z = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
        k.box(mat, None, (x, y, z), (r, r, r), 0, Matrix.Rotation(math.pi / 4, 4, "Y"))


def pinacle(k, mat, x, y, z, r, h, or_=True):
    """Fût carré, gâbles et flèche à crochets."""
    boite(k, mat, x - r, x + r, y - r, y + r, z, z + h * 0.38)
    boite(k, mat, x - r * 1.25, x + r * 1.25, y - r * 1.25, y + r * 1.25, z + h * 0.34, z + h * 0.4)
    tour(k, mat, [(r * 1.25, z + h * 0.4), (r * 0.25, z + h * 0.93)], 4, (x, y, 0), a0=math.pi / 4)
    for q in (0.55, 0.7, 0.83) if r >= 0.6 else ():  # trop fins, les crochets dessineraient une croix
        s = r * (1.25 - (q - 0.4) / 0.53) * 1.15 + 0.3
        boite(k, mat, x - s, x + s, y - s * 0.3, y + s * 0.3, z + h * q, z + h * q + r * 0.4)
        boite(k, mat, x - s * 0.3, x + s * 0.3, y - s, y + s, z + h * q, z + h * q + r * 0.4)
    bille(k, "Or" if or_ else mat, (x, y, z + h * 0.96), r * 0.42, 6)


def voute(k, w, d, zs, zc, ner="PierreClaire", r=1.5, n=7, cle=True, mat="Voute"):
    """Croisée d'ogives quadripartite, vue du dessous, avec liernes et clé pendante."""
    rise = zc - zs
    q = max(1.0, rise / (w / 2))
    c = (q * q - 1) / 2
    R = 1 + c
    t1 = math.acos(c / R)
    ts = [R * math.cos(t1 * i / n) - c for i in range(n + 1)]  # 1 -> 0

    def h(t):
        return zs + rise * math.sqrt(max(0, R * R - (t + c) ** 2)) / q

    prof = [-t for t in ts] + ts[-2::-1]
    for a, b in zip(prof, prof[1:]):
        for s in (-1, 1):
            face(k, mat, [(s * abs(a) * w / 2, a * d / 2, h(abs(a))), (s * w / 2, a * d / 2, h(abs(a))),
                          (s * w / 2, b * d / 2, h(abs(b))), (s * abs(b) * w / 2, b * d / 2, h(abs(b)))], (0, 0, -1))
            face(k, mat, [(a * w / 2, s * abs(a) * d / 2, h(abs(a))), (a * w / 2, s * d / 2, h(abs(a))),
                          (b * w / 2, s * d / 2, h(abs(b))), (b * w / 2, s * abs(b) * d / 2, h(abs(b)))], (0, 0, -1))
    L = math.hypot(w, d)
    for s in (-1, 1):
        tuyau(k, ner, [(a * w / 2, s * a * d / 2, h(abs(a)) - r * 0.4) for a in prof], r, (-s * d / L, w / L, 0))
        # doubleaux en retrait de l'axe : ceux de deux voûtes voisines se côtoient sans se confondre
        tuyau(k, ner, [(a * w / 2, s * (d / 2 - r * 0.8), h(abs(a)) - r * 0.35) for a in prof], r * 0.85, (0, 1, 0), 6)
        tuyau(k, ner, [(s * (w / 2 - r * 0.8), a * d / 2, h(abs(a)) - r * 0.35) for a in prof], r * 0.85, (1, 0, 0), 6)
    tuyau(k, ner, [(-w / 2, 0, zc - 0.3), (w / 2, 0, zc - 0.3)], r * 0.6, (0, 1, 0), 4)
    tuyau(k, ner, [(0, -d / 2, zc - 0.3), (0, d / 2, zc - 0.3)], r * 0.6, (1, 0, 0), 4)
    if cle:
        tour(k, "Or", [(0.3, zc - 4.5 * r), (r * 2, zc - 2.6 * r), (r * 3, zc - 0.5)], 8)


def pilier(k, r, h, mat="Pierre", clair="PierreClaire", n=8, fut=True):
    """Pilier composé : noyau, colonnettes, base moulurée, chapiteau à feuillage."""
    tour(k, "PierreSombre", [(r * 1.75, 0), (r * 1.75, r * 0.5), (r * 1.5, r * 0.8), (r * 1.5, r * 1.3), (r * 1.2, r * 1.6)], 8,
         a0=math.pi / 8)
    tour(k, mat, [(r * 0.95, r * 1.5), (r * 0.95, h - r * 2)], 8, a0=math.pi / 8)
    for i in range(n):
        a = math.tau * i / n
        x, y = math.cos(a) * r, math.sin(a) * r
        k.tube(mat, None, (x, y, r * 1.5), (x, y, h - r * 1.9), r * 0.24, r * 0.24, 5)
    tour(k, clair, [(r * 1.22, h - r * 2.1), (r * 1.1, h - r * 1.9), (r * 1.25, h - r * 1.2), (r * 1.75, h - r * 0.4),
                    (r * 1.8, h)], 8, a0=math.pi / 8)
    for i in range(8):
        a = math.tau * (i + 0.5) / 8
        k.box(clair, None, (math.cos(a) * r * 1.42, math.sin(a) * r * 1.42, h - r * 0.95), (r * 0.42, r * 0.42, r * 0.7), a,
              Matrix.Rotation(0.5, 4, "Y"))


def garde_corps(k, mat, x0, x1, y, z, h=4.5, pas=4.0, e=0.7):
    """Balustrade ajourée le long de x."""
    boite(k, mat, x0, x1, y - e, y + e, z, z + 0.7)
    boite(k, mat, x0, x1, y - e, y + e, z + h - 0.8, z + h)
    n = max(1, round((x1 - x0) / pas))
    for i in range(n):
        c, l = x0 + (i + 0.5) * (x1 - x0) / n, (x1 - x0) / n
        balayer(k, mat, arc(c, l * 0.9, z + 0.7 + (h - 1.5) * 0.35, z + h - 0.9, 2), 0.45, y - e * 0.6, y + e * 0.6)
        boite(k, mat, c - l / 2, c - l / 2 + 0.5, y - e * 0.8, y + e * 0.8, z + 0.6, z + h - 0.7)


def flamme(k, x, y, z, h=1.0, mat="Flamme"):
    if h < 3:
        return tour(k, mat, [(h * 0.12, z), (h * 0.3, z + h * 0.3), (0, z + h)], 5, (x, y, 0))
    for i, (a, t, d) in enumerate(((0, 1, 0), (0.6, 0.72, 0.17), (2.7, 0.6, 0.2), (4.6, 0.8, 0.16), (1.7, 0.45, 0.26))):  # langues de feu
        px, py, b = x + d * h * math.cos(a), y + d * h * math.sin(a), 0.3 if i else 0
        u, v = math.cos(a + 0.8), math.sin(a + 0.8)
        tuyau(k, mat if i % 2 == 0 else ("Braise" if mat == "Flamme" else "Flamme"), [(px + u * q * h * t, py + v * q * h * t, z + e * h * t) for q, e in ((0, 0), (0.03, 0.18), (0.0, 0.42), (-0.09, 0.7), (-0.02, 1.0))],
              [h * t * q for q in (0.13, 0.24, 0.2, 0.1, 0.01)], (v, -u, 0), 6)


def plante(k, x, y, z, e=1.0, n=13, graine=0, mat="Feuillage"):
    """Touffe de feuilles lancéolées arquées, visibles des deux côtés."""
    rn = random.Random(f"plante {x:.1f} {y:.1f} {graine}")
    for i in range(n):
        a = math.tau * i / n * 2.62 + rn.uniform(-0.2, 0.2)
        l, m = e * rn.uniform(2.2, 3.2), 0.35 + 0.65 * (i % 3) / 2
        u, v = math.cos(a), math.sin(a)
        axe = [(x + u * l * m * q, y + v * l * m * q, z + l * (1.35 - 0.75 * m) * (1.7 * q - (0.4 + 0.7 * m) * q * q)) for q in (0, 0.38, 0.75, 1)]
        larg = [0.12 * e, 0.42 * e, 0.34 * e, 0.02 * e]
        for (p0, w0), (p1, w1) in zip(zip(axe, larg), list(zip(axe, larg))[1:]):
            q_ = [(p0[0] - v * w0, p0[1] + u * w0, p0[2]), (p0[0] + v * w0, p0[1] - u * w0, p0[2]), (p1[0] + v * w1, p1[1] - u * w1, p1[2]), (p1[0] - v * w1, p1[1] + u * w1, p1[2])]
            face(k, mat, q_, (0, 0, 1))
            face(k, mat, [(a_, b_, c_ - 0.05) for a_, b_, c_ in q_], (0, 0, -1))


def crane(k, x, y, z, r=1.0, a=0.0, fonce="PierreSombre"):
    """Crâne tourné vers -Y (a = rotation) : boîte crânienne, pommettes, mâchoire, orbites et nez en creux sombre."""
    def q(u, v, w):
        c, s = math.cos(a), math.sin(a)
        return Vector((x + (u * c - v * s) * r, y + (u * s + v * c) * r, z + w * r))
    tour(k, "Os", [(0.3 * r, -0.35 * r), (0.92 * r, 0.05 * r), (1.0 * r, 0.5 * r), (0.72 * r, 1.0 * r), (0, 1.2 * r)], 8, q(0, 0.12, 0))
    k.box("Os", None, q(0, -0.62, -0.12), (1.3 * r, 0.72 * r, 0.7 * r), a)
    k.box("Os", None, q(0, -0.6, -0.72), (0.95 * r, 0.66 * r, 0.36 * r), a)
    for s in (-1, 1):
        k.tube(fonce, None, q(s * 0.36, -0.7, 0.16), q(s * 0.36, -1.02, 0.12), 0.27 * r, 0.3 * r, 6)
    k.tube(fonce, None, q(0, -0.8, -0.2), q(0, -1.01, -0.26), 0.06 * r, 0.16 * r, 3)
    k.box(fonce, None, q(0, -0.92, -0.5), (0.8 * r, 0.16 * r, 0.1 * r), a)


def cierge(k, x, y, z, h=2.0, r=0.28):
    k.tube("Lin", None, (x, y, z), (x, y, z + h), r, r * 0.9, 6)
    flamme(k, x, y, z + h, 0.9)


def embleme(k, mat, cx, cz, R, y0, y1):
    """Signe du culte : une enclume dans un anneau à huit rayons."""
    balayer(k, mat, cercle(cx, cz, R * 0.72, 20), R * 0.1, y0, y1, True)
    for i in range(8):
        a = math.tau * i / 8 + math.pi / 8
        u, v = math.cos(a), math.sin(a)
        prisme(k, mat, [(cx + R * 0.76 * u - v * R * 0.08, cz + R * 0.76 * v + u * R * 0.08),
                        (cx + R * 0.76 * u + v * R * 0.08, cz + R * 0.76 * v - u * R * 0.08),
                        (cx + R * u * 1.05, cz + R * v * 1.05)], y0, y1)
    e = R * 0.5
    prisme(k, mat, [(cx + e * a, cz + e * b) for a, b in
                    ((-0.7, -0.75), (0.7, -0.75), (0.7, -0.5), (0.3, -0.3), (0.3, 0.05), (0.7, 0.2), (0.7, 0.55),
                     (-0.5, 0.55), (-1.15, 0.4), (-0.4, 0.1), (-0.3, 0.05), (-0.3, -0.3), (-0.7, -0.5))], y0, y1)


def texte(k, mat, s, taille, cx, y, z, ep=0.3):
    """Inscription en relief lisible depuis -Y, centrée en cx."""
    cu = bpy.data.curves.new("t", "FONT")
    cu.body, cu.size, cu.extrude, cu.resolution_u, cu.align_x = s, taille, ep, 1, "CENTER"
    ob = bpy.data.objects.new("t", cu)
    me = bpy.data.meshes.new_from_object(ob)
    bm = k.bm(mat)
    vs = [bm.verts.new((v.co.x + cx, y - v.co.z, v.co.y + z)) for v in me.vertices]
    for p in me.polygons:
        try:
            bm.faces.new([vs[i] for i in p.vertices])
        except ValueError:
            pass
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)


def statue(k, h, attribut, z=0.0, mat="Marbre", acc="Or", x=0.0, y=0.0, det=10):
    """Figure drapée de hauteur h, tournée vers -Y. attribut : marteau, flamme, livre, epee, priere."""
    u = h / 10
    c = (x, y, z)
    tour(k, mat, [(2.0 * u, 0), (1.85 * u, 0.6 * u), (1.35 * u, 3 * u), (1.15 * u, 5 * u), (1.45 * u, 6.8 * u),
                  (1.5 * u, 7.5 * u), (0.55 * u, 8.15 * u), (0.42 * u, 8.6 * u)], det * 2, c, 1, 0.72, plis=0.1)
    tour(k, mat, [(0.3 * u, 8.3 * u), (0.62 * u, 8.75 * u), (0.68 * u, 9.3 * u), (0.45 * u, 9.8 * u), (0, 10 * u)], 8, c)
    tour(k, mat, [(1.0 * u, 7.7 * u), (0.95 * u, 8.9 * u), (0.8 * u, 9.8 * u), (0.15 * u, 10.3 * u)], 8,
         (x, y + 0.28 * u, z), 1, 0.8)

    prof_ = [(2.0, 0), (1.85, 0.6), (1.35, 3), (1.15, 5), (1.45, 6.8), (1.5, 7.5)]

    def ray(q):  # rayon de la robe à la hauteur q
        for (r0, z0), (r1, z1) in zip(prof_, prof_[1:]):
            if q <= z1:
                return r0 + (r1 - r0) * (q - z0) / (z1 - z0)
        return 1.5
    for s in (-1, 1) if det >= 8 else ():  # étole, plis profonds de la robe et du manteau
        def ligne(ang, z0, z1, e, m, dessus=0.06):
            pts = []
            for i in range(6):
                q = z0 + (z1 - z0) * i / 5
                r = ray(q) * (1.06 + dessus)
                pts.append((x + r * math.sin(ang) * u, y - 0.72 * r * math.cos(ang) * u, z + q * u))
            tuyau(k, m, pts, [e * u * (1.3 - 0.12 * i) for i in range(6)] if z1 > z0 else e * u, (0, 1, 0), 5)
        ligne(s * 0.42, 1.0, 7.5, 0.14, acc)
        for ang, h_ in ((0.12, 4.4), (0.85, 4.6), (1.25, 5.6)):
            ligne(s * ang, 0.1, h_, 0.17, mat, 0)
        for ang in (1.75, 2.2, 2.7):
            ligne(s * ang, 0.05, 7.3, 0.24, mat, 0.04)
    tour(k, mat, [(1.24 * u, 4.8 * u), (1.27 * u, 5.0 * u), (1.27 * u, 5.15 * u), (1.24 * u, 5.3 * u)], det * 2, c, 1, 0.74)  # ceinture de pierre : dorée, elle ferait une croix avec l'étole
    tour(k, mat, [(0.02 * u, 7.5 * u), (0.3 * u, 8.0 * u), (0.42 * u, 8.6 * u), (0.3 * u, 8.9 * u)], 7, (x, y - 0.42 * u, z), 1, 0.7)  # barbe
    k.tube(mat, None, (x, y - 0.6 * u, z + 9.35 * u), (x, y - 0.78 * u, z + 9.0 * u), 0.08 * u, 0.13 * u, 4)
    for s in (-1, 1) if det >= 8 else ():  # arcades sourcilières et bords du capuchon
        k.tube(mat, None, (x + s * 0.08 * u, y - 0.66 * u, z + 9.38 * u), (x + s * 0.45 * u, y - 0.5 * u, z + 9.42 * u), 0.09 * u, 0.07 * u, 4)
        tuyau(k, mat, [(x + s * a_ * u, y - b_ * u, z + c_ * u) for a_, b_, c_ in ((0.95, 0.35, 7.7), (0.82, 0.5, 8.6), (0.72, 0.42, 9.4), (0.42, 0.36, 10.0), (0, 0.32, 10.2))],
              0.17 * u, (0, 1, 0), 5)

    def bras(s, coude, main):
        a = Vector((x + s * 1.35 * u, y, z + 7.2 * u))
        b, d = Vector((x + coude[0] * u, y + coude[1] * u, z + coude[2] * u)), Vector(
            (x + main[0] * u, y + main[1] * u, z + main[2] * u))
        k.tube(mat, None, a, b, 0.5 * u, 0.55 * u, 7)
        k.tube(mat, None, b, d, 0.6 * u, 0.32 * u, 7)
        bille(k, mat, d, 0.3 * u, 6)
        return d
    if attribut == "marteau":
        d = bras(1, (2.0, -0.4, 5.6), (1.5, -1.6, 5.2))
        bras(-1, (-2.0, -0.4, 5.6), (-1.2, -1.6, 5.6))
        k.tube(acc, None, d + Vector((0, 0, -5 * u)), d + Vector((0, 0, 1.6 * u)), 0.16 * u, 0.16 * u, 6)
        k.box(acc, None, d + Vector((0, 0, -4.6 * u)), (1.9 * u, 1.1 * u, 1.1 * u))
    elif attribut == "flamme":
        for s in (-1, 1):
            d = bras(s, (s * 1.9, -0.8, 5.8), (s * 0.55, -1.9, 6.3))
        tour(k, acc, [(0.3 * u, 6.2 * u), (0.95 * u, 6.8 * u), (1.0 * u, 7 * u)], 8, (x, y - 1.9 * u, z))
        flamme(k, x, y - 1.9 * u, z + 6.95 * u, 1.7 * u)
    elif attribut == "leve":  # flambeau levé, main gauche sur la ceinture
        d = bras(1, (2.1, -0.5, 8.0), (1.8, -0.9, 9.9))
        bras(-1, (-2.2, -0.2, 5.9), (-1.0, -1.0, 5.1))
        k.tube(acc, None, d + Vector((0, 0, -1.2 * u)), d + Vector((0, 0, 1.0 * u)), 0.13 * u, 0.32 * u, 6)
        flamme(k, d.x, d.y, d.z + 0.9 * u, 1.6 * u)
    elif attribut == "livre":
        bras(1, (1.9, -0.6, 5.6), (0.7, -1.7, 5.7))
        bras(-1, (-1.9, -0.6, 5.6), (-0.7, -1.7, 5.7))
        for s in (-1, 1):
            k.box(acc, None, (x + s * 0.6 * u, y - 2.0 * u, z + 6.05 * u), (1.2 * u, 1.5 * u, 0.25 * u), 0,
                  Matrix.Rotation(-s * 0.3, 4, "Y") @ Matrix.Rotation(0.5, 4, "X"))
    elif attribut == "epee":
        for s in (-1, 1):
            bras(s, (s * 1.8, -0.8, 5.6), (s * 0.25, -1.75, 5.5))
        k.box(acc, None, (x, y - 1.8 * u, z + 2.9 * u), (0.45 * u, 0.14 * u, 5 * u))
        for s in (-1, 1):  # quillons tombants, pour que l'épée ne se lise pas comme une croix
            k.tube(acc, None, (x, y - 1.8 * u, z + 5.4 * u), (x + s * 0.95 * u, y - 1.8 * u, z + 4.5 * u), 0.2 * u, 0.13 * u, 6)
        k.tube(acc, None, (x, y - 1.8 * u, z + 5.3 * u), (x, y - 1.8 * u, z + 6.6 * u), 0.15 * u, 0.2 * u, 6)
    else:
        for s in (-1, 1):
            bras(s, (s * 1.8, -0.7, 5.5), (s * 0.12, -1.7, 6.6))


def socle(k, mat, l, p, h):
    boite(k, mat, -l / 2 - 0.8, l / 2 + 0.8, -p / 2 - 0.8, p / 2 + 0.8, 0, h * 0.2)
    boite(k, mat, -l / 2, l / 2, -p / 2, p / 2, h * 0.2, h * 0.85)
    boite(k, mat, -l / 2 - 0.6, l / 2 + 0.6, -p / 2 - 0.6, p / 2 + 0.6, h * 0.85, h)


def livres(k, x0, x1, y0, y1, z, h, rnd, axe="x"):
    """Rangée de livres serrés, de tailles variées."""
    x = x0
    while x < x1 - 0.5:
        w, t = rnd.uniform(0.5, 1.0), h * rnd.uniform(0.6, 0.95)
        w = min(w, x1 - x)
        r = rnd.uniform(0, 0.25)
        q = (x, x + w * 0.92, y0 + r, y1 - r)
        m = rnd.choice(("Livres", "LivresB", "Livres", "Bois"))
        boite(k, m, *(q if axe == "x" else (q[2], q[3], q[0], q[1])), z, z + t)
        x += w


# =============================================================================
# PIÈCES D'ARCHITECTURE
# =============================================================================
def dalle(nom, fond, motif, genre):
    k = bat.kit(nom, "structure")
    boite(k, fond, -40, 40, -40, 40, -1, 0)

    def carreau(pts):
        face(k, motif, [(x, y, 0.06) for x, y in pts], (0, 0, 1))
    if genre == "damier":
        for i in range(20):  # petit damier, médaillon à huit rayons, angles de porphyre
            for j in range(20):
                x, y = -38 + 4 * i, -38 + 4 * j
                if (i + j) % 2 and 27 < math.hypot(x, y) and max(abs(x), abs(y)) < 36:
                    carreau([(x - 1.9, y - 1.9), (x + 1.9, y - 1.9), (x + 1.9, y + 1.9), (x - 1.9, y + 1.9)])

        def rayon(m, r0, r1, a, da):
            face(k, m, [(r0 * math.cos(a - da), r0 * math.sin(a - da), 0.06), (r1 * math.cos(a), r1 * math.sin(a), 0.06),
                        (r0 * math.cos(a + da), r0 * math.sin(a + da), 0.06), (r0 * 0.6 * math.cos(a), r0 * 0.6 * math.sin(a), 0.06)], (0, 0, 1))
        for i in range(32):
            a, b = math.tau * i / 32, math.tau * (i + 1) / 32
            for m, r0, r1 in (("Porphyre", 22.5, 24.5), (motif, 25, 25.8), (motif, 20.6, 21.6)):
                face(k, m, [(r0 * math.cos(a), r0 * math.sin(a), 0.06), (r1 * math.cos(a), r1 * math.sin(a), 0.06),
                            (r1 * math.cos(b), r1 * math.sin(b), 0.06), (r0 * math.cos(b), r0 * math.sin(b), 0.06)], (0, 0, 1))
            if i % 4 == 0:
                rayon("Porphyre", 7, 20, a, 0.36)
                rayon(motif, 11, 19, a + math.pi / 8, 0.16)
        for a, b, c, d in ((-40, 40, -40, -37.4), (-40, 40, 37.4, 40), (-40, -37.4, -37.4, 37.4), (37.4, 40, -37.4, 37.4)):
            face(k, "Porphyre", [(a, c, 0.06), (b, c, 0.06), (b, d, 0.06), (a, d, 0.06)], (0, 0, 1))
    elif genre == "dalles":
        rnd = random.Random(nom)
        for i in range(8):
            for j in range(10):
                x, y = -40 + 10 * i + (5 if j % 2 else 0), -40 + 8 * j
                if rnd.random() < 0.55:
                    x1 = min(40, x + 9.7)
                    carreau([(x + 0.3, y + 0.3), (x1, y + 0.3), (x1, y + 7.7), (x + 0.3, y + 7.7)])
    elif genre == "octogones":  # octogones et cabochons, bande de rive
        for i in range(12):
            for j in range(12):
                x, y, r, t = -36.3 + 6.6 * i, -36.3 + 6.6 * j, 3.2, 1.8
                carreau([(x - t, y - r), (x + t, y - r), (x + r, y - t), (x + r, y + t), (x + t, y + r), (x - t, y + r), (x - r, y + t), (x - r, y - t)])
                if i < 11 and j < 11:
                    u, v = x + 3.3, y + 3.3
                    carreau([(u - 1.05, v), (u, v - 1.05), (u + 1.05, v), (u, v + 1.05)])
    elif genre == "paves":  # petits pavés irréguliers
        rnd = random.Random(nom)
        for j in range(23):
            x = -40 - rnd.uniform(0, 3)
            while x < 39:
                l = rnd.uniform(2.8, 5.4)
                a, b, y = max(-40, x + 0.2), min(40, x + l - 0.2), -39.9 + 3.47 * j
                if b - a > 1 and rnd.random() < 0.8:
                    d = rnd.uniform(0, 0.5)
                    carreau([(a, y + 0.2 + d), (b, y + 0.2), (b - d, y + 3.27), (a, y + 3.27)])
                x += l
    elif genre == "etoile":
        for i in range(-13, 14):  # semis de losanges autour de la rose, bande de rive
            for j in range(-13, 14):
                x, y = 2.9 * i, 2.9 * j
                if (i + j) % 2 == 0 and math.hypot(x, y) > 37.6 and max(abs(x), abs(y)) < 38:
                    carreau([(x - 1.2, y), (x, y - 1.2), (x + 1.2, y), (x, y + 1.2)])
                elif (i + j) % 2 == 0 and 24.6 < math.hypot(x, y) < 31.6:
                    carreau([(x - 0.9, y), (x, y - 0.9), (x + 0.9, y), (x, y + 0.9)])
        for i in range(16):
            a, b = math.tau * i / 16, math.tau * (i + 1) / 16
            for r0, r1 in ((33, 36), (22, 23.5)):
                carreau([(r0 * math.cos(a), r0 * math.sin(a)), (r1 * math.cos(a), r1 * math.sin(a)),
                         (r1 * math.cos(b), r1 * math.sin(b)), (r0 * math.cos(b), r0 * math.sin(b))])
            if i % 2 == 0:
                carreau([(6 * math.cos(a - 0.4), 6 * math.sin(a - 0.4)), (21 * math.cos(a), 21 * math.sin(a)),
                         (6 * math.cos(a + 0.4), 6 * math.sin(a + 0.4)), (3 * math.cos(a), 3 * math.sin(a))])
    elif genre == "parquet":
        for i in range(8):  # point de Hongrie dans des caissons de 20
            for j in range(4):
                for u in range(5):
                    x, y = -40 + 10 * i, -40 + 20 * j + 4 * u
                    s = 1 if i % 2 else -1
                    b = (0.25, 9.75)
                    t = 2.4 * s
                    y0 = y + (0.15 if s > 0 else 2.55)
                    pts = [(x + b[0], y0), (x + b[1], y0 + t), (x + b[1], y0 + t + 3.7), (x + b[0], y0 + 3.7)]
                    pts = [(q, max(-39.9, min(39.9, w))) for q, w in pts]
                    carreau(pts)
    elif genre == "allee":
        for i in range(8):
            a, b = -39.6 + 10 * i, -30.4 + 10 * i
            for s in (-1, 1):
                c, d = 4 * s - 3.8, 4 * s + 3.8
                carreau([(a, c), (b, c), (b, d), (a, d)])
                if not 3 <= i <= 4:
                    carreau([(c, a), (d, a), (d, b), (c, b)])


dalle("dalle_nef", "PierreClaire", "MarbreNoir", "damier")
dalle("dalle_pierre", "Pierre", "PierreClaire", "octogones")
dalle("dalle_palais", "PierreClaire", "Porphyre", "etoile")
dalle("dalle_bois", "Bois", "BoisClair", "parquet")
dalle("dalle_cave", "PierreSombre", "Cave", "paves")
dalle("pelouse", "Herbe", "PierreClaire", "allee")

k = bat.kit("voute_1")
voute(k, 80, 80, 50, 94)
k = bat.kit("voute_2")
voute(k, 80, 80, 104, 154)
k = bat.kit("voute_large")
voute(k, 160, 80, 74, 154, r=1.9)
k = bat.kit("voute_nef")
voute(k, 160, 80, 288, 396, r=2.6, n=9)
k = bat.kit("voute_cave")
voute(k, 80, 80, 16, 46, "PierreSombre", 1.6, 5, False, "Cave")


def toit(nom, larg, rise):
    """Toit à deux pentes, long de 80 selon Y, posé sur le haut des murs."""
    k = bat.kit(nom)
    w, n, e = larg / 2, 12, 0.9 if larg < 100 else 1.6
    for s in (-1, 1):
        for i in range(n):
            a, b = i / n, (i + 1) / n
            xa, xb, za, zb = s * w * (1 - a), s * w * (1 - b), rise * a, rise * b
            face(k, "Ardoise", [(xa, -40, za + e), (xa, 40, za + e), (xb, 40, zb), (xb, -40, zb)], (s, 0, 1))
            face(k, "Ardoise", [(xa, -40, za), (xa, 40, za), (xa, 40, za + e), (xa, -40, za + e)], (s, 0, 0))
    boite(k, "Bronze", -0.8, 0.8, -40, 40, rise - 1, rise + 1.4)
    for i in range(8):
        y = -35 + 10 * i
        k.tube("Bronze", None, (0, y, rise + 1.4), (0, y, rise + 1.4 + larg * 0.05), 0.7, 0.1, 4)
        balayer_y = [(y + 5 * t, rise + 1.4 + larg * 0.02 * math.sin(math.pi * (t + 1) / 2)) for t in (-1, -0.5, 0, 0.5, 1)]
        tuyau(k, "Bronze", [(0, a, b) for a, b in balayer_y], 0.4, (1, 0, 0), 4)
    q = 1.0 if larg < 100 else 1.8
    for s in (-1, 1):  # lucarnes et bandes de cuivre
        for y, t in (((0, 0.34),) if larg < 100 else ((-20, 0.24), (20, 0.24), (0, 0.6))):
            x, z = s * w * (1 - t), rise * t
            boite(k, "Bronze", min(x + s * 3 * q, x - s * 9 * q), max(x + s * 3 * q, x - s * 9 * q), y - 3.4 * q, y + 3.4 * q, z - 2 * q, z + 7 * q)
            k.box("Vitrail_Ambre", None, (x + s * 3.05 * q, y, z + 3.4 * q), (0.3, 4 * q, 5 * q))
            boite(k, "Bronze", x + s * 3.3 * q - 0.15, x + s * 3.3 * q + 0.15, y - 0.3 * q, y + 0.3 * q, z + 0.6 * q, z + 6 * q)
            u, v_ = sorted((x + s * 4 * q, x - s * 12 * q))
            solide(k, "Ardoise", [(u, y - 4.4 * q, z + 7 * q), (u, y + 4.4 * q, z + 7 * q), (u, y, z + 12 * q), (v_, y - 4.4 * q, z + 7 * q), (v_, y + 4.4 * q, z + 7 * q), (v_, y, z + 12 * q)],
                   [(0, 1, 2), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)])
            k.tube("Bronze", None, (x + s * 4 * q, y, z + 11 * q), (x + s * 4 * q, y, z + 15 * q), 0.4 * q, 0.05, 4)
        L_ = math.hypot(w, rise)
        for y in (-39.4, 39.4):
            k.box("Bronze", None, (s * w / 2, y, rise / 2 + e * 0.8), (L_, 1.2, 0.8), 0, Matrix.Rotation(s * math.atan2(rise, w), 4, "Y"))


toit("toit", 80, 48)
toit("toit_nef", 176, 90)
k = bat.kit("terrasse")
boite(k, "Pierre", -40, 40, -40, 40, 2, 4)
for i in range(5):
    boite(k, "Ardoise", -40 + 16 * i + 0.4, -24 + 16 * i - 0.4, -40, 40, 4, 4.5)


def pignon(nom, larg, rise, ep):
    k = bat.kit(nom)
    w = larg / 2
    prisme(k, "Pierre", [(-w, 0), (w, 0), (0, rise * 1.06)], -ep / 2, ep / 2)
    for s in (-1, 1):
        balayer(k, "PierreClaire", [(s * (w + 1), 0), (0, rise * 1.09)], 3, -ep / 2 - 1, ep / 2 + 1)
        crochets(k, "PierreClaire", (s * w, 4), (0, rise * 1.13), 0, larg / 11, larg / 38)
    for y in (-ep / 2 - 0.4, ep / 2 + 0.4):
        r = larg * 0.13
        embleme(k, "Or", 0, rise * 0.4, r, y - 0.5, y + 0.5)
        balayer(k, "PierreClaire", cercle(0, rise * 0.4, r * 1.3, 20), 1.6, y - 0.5, y + 0.5, True)
    pinacle(k, "PierreClaire", 0, 0, rise, larg * 0.02, rise * 0.45)


pignon("pignon", 80, 48, 6)
pignon("pignon_nef", 176, 90, 9)


def murs(h, arcs):
    """Pans de 80 studs d'une hauteur donnée ; repère au milieu du pied du mur, le mur suit X."""
    H = HAUT[h]
    zs, zc = arcs

    def base(k, trou=None):
        for a, b in ([(-40, 40)] if trou is None else [(-40, -trou / 2), (trou / 2, 40)]):
            boite(k, "PierreSombre", a, b, -4.7, 4.7, 0, 3.4)
            boite(k, "PierreClaire", a, b, -4.3, 4.3, 3.4, 4.4)
        boite(k, "PierreClaire", -40, 40, -4.8, 4.8, H - 3, H + 1)
        balayer(k, "PierreClaire", arc(0, 78, zs, zc, 7), 1.6, -4.5, 4.5)

    def haut(k, z0, z1):
        """Registre supérieur : grande rose aveugle et arcs, pour qu'aucun mur ne reste nu en hauteur."""
        cz, r = (z0 + z1) / 2, (z1 - z0) * 0.36
        for q, w in ((r, 1.8), (r * 0.45, 1.2)):
            balayer(k, "PierreClaire", cercle(0, cz, q, 20), w, -4.9, 4.9, True)
        for i in range(8):
            a = math.tau * i / 8
            balayer(k, "PierreClaire", [(r * t * math.cos(a + d), cz + r * t * math.sin(a + d)) for t, d in
                                        ((0.45, 0), (0.7, 0.3), (0.98, 0.2))], 0.9, -4.7, 4.7)
        embleme(k, "Or", 0, cz, r * 0.4, -4.8, 4.8)

    k = bat.kit(f"mur{h}_plein")
    boite(k, "Pierre", -40, 40, -4, 4, 0, H)
    base(k)
    haut(k, *((50, 92) if h == 1 else (74, 150)))
    boite(k, "PierreClaire", -40, 40, -4.6, 4.6, 46 if h == 1 else 62, 47.4 if h == 1 else 64)
    if h == 2:
        for i in range(8):
            balayer(k, "PierreClaire", baie(-35 + 10 * i, 9, 47, 54, 60, 3), 0.9, -4.6, 4.6)

    k = bat.kit(f"mur{h}_porte")
    l, z1, z2 = (24, 22, 40) if h == 1 else (32, 32, 58)
    pan(k, "Pierre", -40, 40, 0, H, -4, 4, (0, l, 0, z1, z2))
    base(k, l)
    if h == 2:
        haut(k, 84, 150)
    for i, w in enumerate((0, 3)):
        balayer(k, "PierreClaire", baie(0, l + 1.2 + w, 0, z1, z2 + 1 + w, 6), 1.6, -5.4 + i * 0.6, 5.4 - i * 0.6)
    balayer(k, "PierreClaire", accolade(0, l + 10, z1 + 2, z2 + 17, 5), 1.5, -5, 5)
    bille(k, "Or", (0, 0, z2 + 18), 1.8, 6)
    for s in (-1, 1):
        c, lb = s * (l / 4 + 20), 24 - l / 2
        for y in (-4.5, 4.5):  # blason et lanterne de part et d'autre
            balayer(k, "PierreClaire", baie(c, lb + 4, 4.4, 24, 38, 5), 1.3, y - 0.4, y + 0.4)
            prisme(k, "Or", [(c - 4, 28), (c + 4, 28), (c + 4, 21), (c, 15), (c - 4, 21)], y - 0.5, y + 0.5)
            embleme(k, "Fer", c, 23, 3, y * 1.12 - 0.3, y * 1.12 + 0.3)
        # vantaux ouverts, rabattus dans l'embrasure
        boite(k, "Bois", s * l / 2 - (1.1 if s > 0 else 0), s * l / 2 + (1.1 if s < 0 else 0), 4.4, 4.4 + l * 0.46, 0.2, z1 + 6)
        for z in (5, 14, 23):
            x = s * (l / 2 - 1.2)
            boite(k, "Fer", min(x, x - s * 0.25), max(x, x - s * 0.25), 4.6, 4.2 + l * 0.44, z, z + 1.1)
        y0, y1, xi, xe = 4.4, 4.4 + l * 0.46, s * (l / 2 - 1.1), s * l / 2
        for x, d in ((xi, -s), (xe, s)):  # planches, pentures, clous et heurtoir sur les deux faces
            for q in range(6):
                y = y0 + 0.5 + (y1 - y0 - 1) * q / 5
                boite(k, "Bois", *sorted((x, x + d * 0.3)), y - 0.35, y + 0.35, 0.4, z1 + 5.6)
            for z in (3, 11.5, 20, z1 + 3.5):
                boite(k, "Fer", *sorted((x, x + d * 0.45)), y0 + 0.2, y1 - 0.6, z, z + 1)
                for q in range(5):
                    k.box("Fer", None, (x + d * 0.5, y0 + 1 + (y1 - y0 - 2.2) * q / 4, z + 0.5), (0.4, 0.55, 0.55))
            tour_ = [(9 + 1.1 * math.sin(math.tau * i / 8), y1 - 2.6 + 1.1 * math.cos(math.tau * i / 8)) for i in range(9)]
            for (za, ya), (zb_, yb) in zip(tour_, tour_[1:]):
                k.tube("Fer", None, (x + d * 0.6, ya, za), (x + d * 0.6, yb, zb_), 0.2, 0.2, 5)

    k = bat.kit(f"mur{h}_arc")
    pan(k, "Pierre", -40, 40, 0, H, -4, 4, (0, 60, 0, zs - 4, zc - 5), 8)
    base(k, 60)
    balayer(k, "PierreClaire", baie(0, 62, 0, zs - 4, zc - 3.6, 8), 2.4, -5.2, 5.2)
    for s in (-1, 1):
        tour(k, "PierreClaire", [(3.4, zs - 7), (4.6, zs - 4)], 8, (s * 32, 0, 0))
        boite(k, "PierreSombre", min(s * 28.4, s * 33), max(s * 28.4, s * 33), -5.6, 5.6, 0, 5)
        for y in (-3.6, 0, 3.6):  # colonnettes des piédroits
            k.tube("Pierre", None, (s * 29.4, y, 5), (s * 29.4, y, zs - 8), 1.1 if y else 1.5, 1.1 if y else 1.5, 7)
            tour(k, "PierreClaire", [(1.2, zs - 10), (1.5, zs - 9), (2.2, zs - 6)], 7, (s * 29.4, y, 0))
            tour(k, "PierreClaire", [(1.8, 5), (1.8, 6), (1.3, 7)], 7, (s * 29.4, y, 0))
        balayer(k, "PierreClaire", cercle(s * 32, zc - 8, 4.4, 12), 1, -4.8, 4.8, True)

    for pal in "AB":
        k = bat.kit(f"mur{h}_fen{pal}")
        l, zb, zs2, zh, n = (46, 20, 52, 90, 2) if h == 1 else (52, 26, 98, 147, 4)
        pan(k, "Pierre", -40, 40, 0, H, -4, 4, (0, l, zb, zs2, zh), 8)
        base(k)
        fenetre(k, 0, l, zb, zs2, zh, n, pal, l / 6, 9.5, graine=ord(pal))
        for c in (-20, 0, 20):  # arcature et rosettes sous l'appui
            balayer(k, "PierreClaire", baie(c, 17, 4.4, 9, 17.6, 3), 1.1, -4.6, 4.6)
            balayer(k, "PierreClaire", cercle(c, 9.6, 2.8, 8), 0.9, -4.7, 4.7, True)
        for s in (-1, 1):
            balayer(k, "PierreClaire", baie(s * 32, 8, zb, zs2, zs2 + 9, 3), 1.0, -4.6, 4.6)
        garde_corps(k, "PierreClaire", -40, 40, 0, H + 1, 6, 6.7, 1)
        for i in range(6):  # tache de soleil colorée au sol, du côté de la salle (-Y)
            for j in range(5 if h == 1 else 7):
                x, y, r = (i - 2.5) * l / 6 + 0.45 * j, -9 - 5.2 * j, l / 12 - 0.3
                z = 0.24
                face(k, PAL[pal][(i + 2 * j) % 3], [(x - r, y, z), (x, y - 2.5, z), (x + r, y, z), (x, y + 2.5, z)], (0, 0, 1))


murs(1, (50, 94))
murs(2, (104, 154))

# arcade de cloître : claire-voie sur bahut, passage au milieu
k = bat.kit("cloitre")
for c, l in ((-26.5, 22), (0, 22), (26.5, 22)):
    pan(k, "Pierre", c - 13.4, c + 13.4, 36, 58, -2.5, 2.5, (c, l, 36, 37, 54))
    balayer(k, "PierreClaire", baie(c, l, 0 if c == 0 else 5, 36, 54, 6), 1.6, -3, 3)
    remplage(k, "PierreClaire", c, l, 30, 36, 53, 2, 1.2, 1.4)
for x in (-39, -13.3, 13.3, 39):
    tour(k, "PierreClaire", [(2.6, 0), (2.6, 2), (1.6, 3), (1.6, 30), (2.0, 31), (3.0, 35), (3.0, 37)], 8, (x, 0, 0))
for s in (-1, 1):
    boite(k, "Pierre", s * 26 - 12, s * 26 + 12, -2, 2, 0, 5)
boite(k, "Pierre", -40, 40, -4, 4, 58, 100)
for c in (-24, 0, 24):
    balayer(k, "PierreClaire", cercle(c, 76, 9, 18), 1.6, -4.7, 4.7, True)
    for q in range(4):
        a = q * math.pi / 2 + math.pi / 4
        balayer(k, "PierreClaire", cercle(c + 4 * math.cos(a), 76 + 4 * math.sin(a), 3, 8), 0.9, -4.6, 4.6, True)
boite(k, "PierreClaire", -40, 40, -5, 5, 97, 101)
garde_corps(k, "PierreClaire", -40, 40, 0, 101, 6, 6.7, 1)

# mur haut entre un bas-côté et une chapelle : grande arcade ouverte et baie au-dessus du toit de la chapelle
k = bat.kit("mur2_chapelle")
pan(k, "Pierre", -40, 40, 0, 102, -4, 4, (0, 58, 0, 46, 88), 8)
pan(k, "Pierre", -40, 40, 102, 160, -4, 4, (0, 48, 110, 116, 150), 8)
fenetre(k, 0, 48, 110, 116, 150, 4, "A", 8, 9)
balayer(k, "PierreClaire", baie(0, 60, 0, 46, 89.4, 8), 2.2, -5.2, 5.2)
balayer(k, "PierreClaire", accolade(0, 62, 52, 106, 6), 1.5, -5, 5)
boite(k, "PierreClaire", -40, 40, -4.8, 4.8, 157, 161)
garde_corps(k, "PierreClaire", -40, 40, 0, 161, 6, 6.7, 1)


def pilastre(nom, zs, H, mat="Pierre", clair="PierreClaire"):
    k = bat.kit(nom)
    r = 5.6
    boite(k, "PierreSombre", -8, 8, -8, 8, 0, 3.6)
    boite(k, mat, -r, r, -r, r, 3.6, H + 0.6)
    for sx in (-1, 1):
        for sy in (-1, 1):
            k.tube(mat, None, (sx * r, sy * r, 3.6), (sx * r, sy * r, zs - 5), 1.4, 1.4, 6)
            tour(k, clair, [(1.5, zs - 6), (1.7, zs - 4), (2.8, zs), (2.8, zs + 0.8)], 6, (sx * r, sy * r, 0))
    boite(k, clair, -r - 1, r + 1, -r - 1, r + 1, zs - 1.4, zs + 0.6)


pilastre("pilastre_1", 50, 100)
pilastre("pilastre_2", 104, 160)
pilastre("pilastre_S", 16, 50, "PierreSombre", "Cave")
k = bat.kit("pilier_1")
pilier(k, 5, 51)
k = bat.kit("pilier_2")
pilier(k, 6.5, 105)
k = bat.kit("pilier_S")
tour(k, "PierreSombre", [(8, 0), (8, 2), (6, 3.5), (5.5, 11), (6, 12), (9, 16), (9, 18)], 8, a0=math.pi / 8)
for i in range(4):
    a = math.tau * i / 4 + math.pi / 4
    k.box("Cave", None, (math.cos(a) * 6.6, math.sin(a) * 6.6, 13), (3, 3, 2.4), a)
    k.tube("Cave", None, (math.cos(a) * 6, math.sin(a) * 6, 2), (math.cos(a) * 6, math.sin(a) * 6, 12), 1, 1, 5)


def contrefort(nom, H):
    """Contrefort à ressauts, posé sur l'arête du mur ; il avance vers -Y."""
    k = bat.kit(nom)
    boite(k, "PierreSombre", -5.5, 5.5, -19, -3, 0, 12)
    for z0, z1, p in ((4, H * 0.4, 18), (H * 0.4, H * 0.75, 15), (H * 0.75, H + 2, 12)):
        boite(k, "Pierre", -4.5, 4.5, -p, -3, z0, z1)
        prisme(k, "PierreClaire", [(-p - 0.8, z1 - 0.5), (-p + 3.2, z1 + 4), (-3, z1 + 4), (-3, z1 - 0.5)], -5, 5, "x")
    balayer(k, "PierreClaire", baie(0, 5.5, 6, H * 0.28, H * 0.36, 3), 0.8, -18.5, -17)
    pinacle(k, "PierreClaire", 0, -7.5, H + 2, 3.2, H * 0.36)
    z = H - 6  # gargouille : corps, ailes, cornes
    k.tube("PierreSombre", None, (0, -11, z), (0, -20, z + 2), 1.9, 1.5, 6)
    k.tube("PierreSombre", None, (0, -20, z + 2), (0, -24, z + 3.4), 1.6, 0.9, 6)
    for s in (-1, 1):
        solide(k, "PierreSombre", [(s * 1.2, -13, z + 1.4), (s * 6, -14, z + 6), (s * 5, -18, z + 2.4), (s * 1.2, -17.5, z + 2)],
               [(0, 1, 2), (0, 2, 3), (0, 3, 1), (1, 3, 2)])
        k.tube("PierreSombre", None, (s * 0.9, -20.4, z + 3), (s * 1.7, -19.4, z + 5.6), 0.5, 0.05, 4)
    k.col((0, -10, H * 0.25), (10, 16, H * 0.5))


contrefort("contrefort_1", 100)
contrefort("contrefort_2", 160)

# --- grand vaisseau ----------------------------------------------------------
k = bat.kit("nef_bas")
pan(k, "Pierre", -40, 40, 0, 166, -6, 6, (0, 58, 0, 92, 150), 9)
for i, w in enumerate((0, 3.4, 6.8)):
    balayer(k, "PierreClaire", arc(0, 59.5 + w, 92, 151.4 + w, 9), 1.9, -7.2 + i * 0.9, 7.2 - i * 0.9)
for s in (-1, 1):
    boite(k, "PierreSombre", s * 34.5 - 6.5, s * 34.5 + 6.5, -9, 9, 0, 5)
    for x, y in ((29, 0), (31, 6.5), (31, -6.5), (36, 8), (36, -8)):
        k.tube("Pierre", None, (s * x, y, 5), (s * x, y, 87), 1.7, 1.7, 6)
        tour(k, "PierreClaire", [(1.9, 86), (2.2, 88), (3.6, 92), (3.6, 93)], 6, (s * x, y, 0))
    balayer(k, "PierreClaire", cercle(s * 28, 146, 7, 16), 1.4, -6.8, 6.8, True)
    embleme(k, "Or", s * 28, 146, 5, -6.9, 6.9)
boite(k, "PierreClaire", -40, 40, -8, 8, 164, 168)
for i in range(16):  # frise de feuillage
    k.box("PierreClaire", None, (-37.5 + 5 * i, 0, 161.5), (3, 14.6, 3), 0, Matrix.Rotation(math.pi / 4, 4, "Y"))


def triforium(nom, aveugle):
    """Étage 168-256 : quatre baies à garde-corps. L'extérieur du vaisseau est vers +Y."""
    k = bat.kit(nom)
    for c in (-28.5, -9.5, 9.5, 28.5):
        a, b = c - 9.5 - (2 if c < -20 else 0), c + 9.5 + (2 if c > 20 else 0)
        pan(k, "Pierre", a, b, 168, 254, -5, 5, (c, 14.5, 168, 202, 220), 6)
        balayer(k, "PierreClaire", baie(c, 15.5, 168, 202, 221, 6), 1.5, -5.7, 5.7)
        balayer(k, "PierreClaire", accolade(c, 17, 206, 232, 5), 1.2, -5.6, 5.6)
        remplage(k, "PierreClaire", c, 14.5, 190, 202, 219, 2, 1, 1.2)
        if nom != "triforium_porte" or abs(c) > 20:
            garde_corps(k, "PierreClaire", c - 7.3, c + 7.3, -2, 168, 5, 3.6)
    boite(k, "PierreClaire", -40, 40, -6.4, 6.4, 236, 238.5)
    boite(k, "PierreClaire", -40, 40, -6.4, 6.4, 252, 256)
    for i in range(10):
        balayer(k, "PierreClaire", cercle(-36 + 8 * i, 245, 3, 8), 0.9, -5.6, 5.6, True)
    if aveugle:
        boite(k, "Pierre", -40, 40, 12, 14, 164, 256)
        boite(k, "Pierre", -40, 40, 5, 14, 232, 234)
        boite(k, "Pierre", -40, 40, 5, 14, 164, 168)
        for i in range(5):  # dehors : arcature et rosaces, le mur se voit depuis les cours
            balayer(k, "PierreClaire", baie(-32 + 16 * i, 13, 172, 200, 214, 5), 1.4, 13.6, 15.2)
            balayer(k, "PierreClaire", cercle(-32 + 16 * i, 199, 4.6, 12), 1, 13.6, 15, True)
            balayer(k, "PierreClaire", cercle(-32 + 16 * i, 240, 5.4, 12), 1.2, 13.6, 15, True)
        for z in (168, 224, 251):
            boite(k, "PierreClaire", -40, 40, 13.6, 15.6, z, z + 2.4)
        for c in (-28.5, -9.5, 9.5, 28.5):
            statue(k, 26, "priere", 170, "Marbre", "Or", c, 8.5, 5)


triforium("triforium", False)
triforium("triforium_porte", False)
triforium("triforium_aveugle", True)

for pal in "AB":
    k = bat.kit(f"nef_haut{pal}")
    pan(k, "Pierre", -40, 40, 256, HN, -5, 5, (0, 58, 264, 332, 390), 9)
    fenetre(k, 0, 58, 264, 332, 390, 4, pal, 58 / 8, 11, 2, graine=ord(pal))
    for s in (-1, 1):  # colonnettes montant de fond, reçues par la voûte
        for x in (34, 39):
            k.tube("PierreClaire", None, (s * x, -6, 168), (s * x, -6, 286), 1.5, 1.5, 6)
            tour(k, "PierreClaire", [(1.8, 281), (3.2, 288)], 6, (s * x, -6, 0))
    boite(k, "PierreClaire", -40, 40, -7, 7, 396, 401)
    garde_corps(k, "PierreClaire", -40, 40, 5, 401, 8, 8, 1)
    pinacle(k, "PierreClaire", -40, 6, 396, 3.4, 52)

k = bat.kit("arc_boutant")  # du contrefort (x = 160) au mur du vaisseau (x = 0)
for x, z0, z1, r in ((160, 100, 252, 7), (80, 164, 300, 5)):
    boite(k, "Pierre", x - r, x + r, -5, 5, z0, z1)
    boite(k, "PierreClaire", x - r - 1, x + r + 1, -6, 6, z1 - 3, z1)
    balayer(k, "PierreClaire", baie(x, r * 1.2, z0 + 74, z1 - 22, z1 - 10, 4), 1, -5.6, 5.6)
    pinacle(k, "PierreClaire", x, 0, z1, r * 0.8, 62)
for x0, x1, za, zb, f in ((85, 154, 268, 214, 26), (6, 75, 330, 270, 30), (6, 75, 372, 318, 24)):
    n = 7
    haut_ = [(x0 + (x1 - x0) * i / n, za + 14 + (zb - za) * i / n) for i in range(n + 1)]
    bas = [(x, z - 9 - f * (i / n) ** 2.4) for i, (x, z) in enumerate(haut_)]
    for i in range(n):
        prisme(k, "Pierre", [bas[i], bas[i + 1], haut_[i + 1], haut_[i]], -2.6, 2.6)
        if i % 2 == 0:
            balayer(k, "PierreClaire", cercle((haut_[i][0] + haut_[i + 1][0]) / 2, (haut_[i][1] + haut_[i + 1][1]) / 2 - 4.6,
                                              2.6, 8), 0.8, -3, 3, True)
    balayer(k, "PierreClaire", [haut_[0], haut_[-1]], 2, -3.6, 3.6)
    crochets(k, "PierreClaire", (x0, za + 16), (x1, zb + 16), 0, 9, 1.6)

k = bat.kit("tribune_mur")  # mur extérieur des tribunes
pan(k, "Pierre", -40, 40, 164, 254, -4, 4, (0, 46, 184, 204, 244), 8)
fenetre(k, 0, 46, 184, 204, 244, 4, "B", 46 / 6, 10)
boite(k, "PierreClaire", -40, 40, -4.7, 4.7, 168, 171)
boite(k, "PierreClaire", -40, 40, -5, 5, 252, 256)
garde_corps(k, "PierreClaire", -40, 40, 0, 256, 6, 6.7, 1)
for c in (-15, 0, 15):
    balayer(k, "PierreClaire", cercle(c, 177.5, 4.4, 10), 1, -4.7, 4.7, True)
for s in (-1, 1):
    boite(k, "Pierre", s * 38 - 2, s * 38 + 2, -6.5, 6.5, 168, 250)
    balayer(k, "PierreClaire", baie(s * 29.5, 8, 174, 210, 222, 4), 1, -4.7, 4.7)
k = bat.kit("tribune_toit")  # charpente vue de dessous et toit bas
boite(k, "BoisClair", -40, 40, -40, 40, 248, 249)
boite(k, "Ardoise", -40, 40, -40, 40, 252, 255)
for y in (-32, -16, 0, 16, 32):
    boite(k, "Bois", -36, 36, y - 1.2, y + 1.2, 244, 248)
    for s in (-1, 1):
        k.box("Bois", None, (s * 31, y, 238), (1.6, 1.6, 16), 0, Matrix.Rotation(s * 0.75, 4, "Y"))
boite(k, "Bois", -1.4, 1.4, -40, 40, 242.5, 244.5)
k = bat.kit("tribune_sol")
boite(k, "BoisClair", -40, 40, -40, 40, 164, 168)
for i in range(10):
    boite(k, "Bois", -40, 40, -40 + 8 * i, -39.6 + 8 * i, 168, 168.05)

# façades : la même travée centrale sert à l'ouest, au nord et au sud du vaisseau (160 de large)
k = bat.kit("facade_portail")
pan(k, "Pierre", -80, 80, 0, 168, -7, 7, (0, 48, 0, 52, 98), 9)
for i in range(6):  # ébrasement profond
    l, y = 51 + i * 9, -7 - i * 3.6
    balayer(k, "PierreClaire" if i % 2 else "Pierre", baie(0, l, 0, 52, 100 + i * 6.4, 9), 4.8, y - 3.6, y + 2)
    if i in (1, 3, 5):
        for s in (-1, 1):  # statues d'ébrasement
            x, yy = s * (l / 2 - 1.2), y - 5.4
            tour(k, "PierreClaire", [(3, 6), (3, 12), (3.6, 13)], 6, (x, yy, 0))
            statue(k, 26, ("marteau", "livre", "epee")[i // 2] if s > 0 else ("flamme", "priere", "marteau")[i // 2],
                   13, "Marbre", "Or", x, yy, 6)
            tour(k, "PierreClaire", [(3.2, 42), (4, 44), (3, 48), (0, 58)], 6, (x, yy, 0))
prisme(k, "PierreClaire", [(-20, 60), (20, 60), (17, 74), (10, 86), (0, 96), (-10, 86), (-17, 74)], -4, 4)  # tympan
boite(k, "PierreClaire", -24, 24, -6, 6, 55, 60)
embleme(k, "Or", 0, 75, 11, -5.2, 5.2)
balayer(k, "PierreClaire", accolade(0, 112, 118, 182, 8), 4, -30, -24)  # gâble en accolade
for s in (-1, 1):
    boite(k, "Pierre", s * 62 - 9, s * 62 + 9, -30, -6, 0, 128)
    boite(k, "PierreSombre", s * 62 - 10, s * 62 + 10, -31, -5, 0, 9)
    for z in (10, 68):
        balayer(k, "PierreClaire", baie(s * 62, 11, z, z + 38, z + 52, 5), 1.4, -31, -29)
    pinacle(k, "PierreClaire", s * 62, -20, 128, 7, 74)
    boite(k, "Bois", s * 24 - 1.2, s * 24 + 1.2, 7.5, 29, 0.2, 54)
    for z in (6, 20, 34, 48):
        boite(k, "Fer", s * 24 - 1.5, s * 24 + 1.5, 8, 28, z, z + 1.6)
    balayer(k, "PierreClaire", baie(s * 54, 36, 8, 90, 130, 7), 2, 6, 8.4)
    k.col((s * 52, 0, 84), (56, 14, 168))
    k.col((s * 62, -18, 60), (18, 24, 120))
    k.col((s * 38, -14, 30), (18, 14, 60))
texte(k, "Or", "CE QUI EST FORGÉ RESTE", 10.5, 0, -7.4, 152)
boite(k, "PierreClaire", -80, 80, -9, 9, 164, 168)

k = bat.kit("facade_rose")
pan_rond(k, "Pierre", -80, 80, 168, HN, 0, 292, 74, -6, 6, 24)
rosace(k, 0, 292, 74, "A")
for i in range(9):  # galerie des Maîtres
    x = -64 + 16 * i
    balayer(k, "PierreClaire", baie(x, 12, 172, 198, 210, 4), 1.4, -9, -5)
    balayer(k, "PierreClaire", baie(x, 12, 172, 198, 210, 4), 1.4, 5, 7)
    statue(k, 26, ("marteau", "flamme", "livre", "epee", "priere")[i % 5], 172, "Marbre", "Or", x, -8.6, 5)
boite(k, "PierreClaire", -80, 80, -12, 7, 168, 172)
boite(k, "PierreClaire", -80, 80, -9, 9, 213, 216)
boite(k, "PierreClaire", -80, 80, -9, 9, 396, 402)
for s in (-1, 1):
    boite(k, "Pierre", s * 78 - 5, s * 78 + 5, -12, 6, 168, 400)
    pinacle(k, "PierreClaire", s * 78, -6, 400, 6, 90)
    for z in (232, 352):
        balayer(k, "PierreClaire", cercle(s * 66, z, 7, 14), 1.4, -6.8, 6.8, True)
        embleme(k, "Or", s * 66, z, 5, -6.8, 6.8)

# --- croisée, lanterne, flèche -----------------------------------------------
k = bat.kit("pilier_croisee")
tour(k, "PierreSombre", [(16, 0), (16, 5), (13.5, 8), (12, 12)], 8, a0=math.pi / 8)
tour(k, "Pierre", [(9, 10), (9, 284)], 8, a0=math.pi / 8)
for i in range(12):
    a = math.tau * i / 12
    k.tube("PierreClaire" if i % 3 == 0 else "Pierre", None, (math.cos(a) * 9.6, math.sin(a) * 9.6, 10),
           (math.cos(a) * 9.6, math.sin(a) * 9.6, 284), 2.0, 2.0, 6)
for z in (90, 168, 236):
    tour(k, "PierreClaire", [(11.6, z), (12.4, z + 1.5), (11.6, z + 3)], 8, a0=math.pi / 8)
tour(k, "PierreClaire", [(11.8, 278), (12, 281), (16, 288), (16, 290)], 8, a0=math.pi / 8)
k.col((0, 0, 60), (22, 22, 120))
k = bat.kit("lanterne")  # un côté du carré de la croisée
pan(k, "Pierre", -80, 80, 288, 410, -6, 6, (0, 146, 288, 290, 398), 10)
for i, w in enumerate((0, 4)):
    balayer(k, "PierreClaire", arc(0, 147 + w, 290, 399.5 + w, 10), 2.6, -8 + i, 8 - i)
for c in (-40, 40):
    pan(k, "Pierre", c - 40, c + 40, 410, 622, -5, 5, (c, 52, 506, 560, 608), 8)
    fenetre(k, c, 52, 506, 560, 608, 4, "B", 52 / 6, 10)
    for x in (c - 27, c - 9, c + 9, c + 27):
        balayer(k, "PierreClaire", baie(x, 14, 420, 460, 478, 5), 1.6, -6, 6)
        embleme(k, "Or", x, 448, 6, -5.8, 5.8)
boite(k, "PierreClaire", -80, 80, -8, 8, 408, 413)
boite(k, "PierreClaire", -80, 80, -8, 8, 494, 499)
boite(k, "PierreClaire", -80, 80, -8, 8, 617, 624)
garde_corps(k, "PierreClaire", -80, 80, -3, 624, 9, 10, 1.2)
k = bat.kit("fleche")  # posée 84 plus haut ; porte aussi la voûte de la lanterne
voute(k, 160, 160, 440, 536, "Or", 1.8, 8, True)
tour(k, "Pierre", [(66, 536), (66, 600)], 8, a0=math.pi / 8)
tour(k, "Ardoise", [(66, 600), (44, 740), (26, 890), (3, 1090)], 8, a0=math.pi / 8)
for i in range(8):
    a = math.tau * i / 8 + math.pi / 8
    u, v = math.cos(a), math.sin(a)
    tuyau(k, "Bronze", [(u * r, v * r, z) for r, z in ((66.5, 600), (44.5, 740), (26.5, 890), (3, 1092))],
          [2.6, 2.2, 1.8, 1], (-v, u, 0), 5)
    for j in range(14):
        z = 600 + 470 * (j + 0.5) / 14
        r = 66 - 22 * (z - 600) / 140 if z < 740 else (44 - 18 * (z - 740) / 150 if z < 890 else 26 - 23 * (z - 890) / 200)
        k.box("Bronze", None, (u * (r + 3), v * (r + 3), z), (6, 2, 2), a, Matrix.Rotation(-0.7, 4, "Y"))
    b = a + math.pi / 8
    u, v = math.cos(b), math.sin(b)
    for z, r, e in ((612, 60, 1.0), (770, 38, 0.6)):  # lucarnes, braise derrière
        k.box("PierreClaire", None, (u * r, v * r, z + 20 * e), (8 * e, 18 * e, 40 * e), b)
        k.box("Braise", None, (u * (r + 4 * e), v * (r + 4 * e), z + 18 * e), (1.2, 9 * e, 28 * e), b)
        tour(k, "Bronze", [(13 * e, 0), (0, 50 * e)], 4, (u * r, v * r, z + 40 * e), a0=b + math.pi / 4)
for sx in (-1, 1):
    for sy in (-1, 1):
        x, y = sx * 74, sy * 74
        tour(k, "Pierre", [(13, 316), (13, 590)], 8, (x, y, 0), a0=math.pi / 8)
        tour(k, "PierreClaire", [(15, 586), (15, 592)], 8, (x, y, 0), a0=math.pi / 8)
        tour(k, "Ardoise", [(14, 592), (0.5, 690)], 8, (x, y, 0), a0=math.pi / 8)
        bille(k, "Or", (x, y, 692), 3, 6)
        tuyau(k, "PierreClaire", [(sx * (68 - 24 * t), sy * (68 - 24 * t), 588 + 40 * math.sin(t * 1.9))
                                  for t in (0, 0.25, 0.5, 0.75, 1)], 3, (sx * 0.707, -sy * 0.707, 0), 6)
tour(k, "Or", [(3, 1088), (9, 1096), (9, 1100), (4, 1104)], 8)
for s in range(8):
    a = math.tau * s / 8
    k.box("Or", None, (math.cos(a) * 15, math.sin(a) * 15, 1112), (12, 1.6, 1.6), a)
tour(k, "Braise", [(3, 1102), (7.5, 1112), (5, 1126), (0, 1146)], 6)

# --- abside ------------------------------------------------------------------
COTE = 160 * math.tan(math.pi / 8)
w = COTE / 2
k = bat.kit("abside_pan")  # un côté de l'octogone, vers +Y = dehors
pan(k, "Pierre", -w, w, 0, 168, -5, 5, (0, 48, 0, 98, 146), 8)
balayer(k, "PierreClaire", baie(0, 49.5, 0, 98, 147.4, 8), 2.4, -6.4, 6.4)
pan(k, "Pierre", -w, w, 168, HN, -5, 5, (0, 50, 182, 336, 388), 8)
fenetre(k, 0, 50, 182, 336, 388, 4, "C", 50 / 6, 11, 2)
boite(k, "PierreClaire", -w, w, -7, 7, 164, 169)
boite(k, "PierreClaire", -w, w, -7, 7, 396, 401)
garde_corps(k, "PierreClaire", -w, w, 4, 401, 8, 8, 1)
for s in (-1, 1):
    k.tube("PierreClaire", None, (s * w, -5, 0), (s * w, -5, 290), 3, 3, 8)
    tour(k, "PierreClaire", [(3.4, 283), (5.4, 291)], 8, (s * w, -5, 0))
    pinacle(k, "PierreClaire", s * w, 7, 380, 4, 80)
    k.col((s * (w - 4.6), 0, 40), (9.2, 10, 80))
k = bat.kit("abside_voute")  # voûte en parapluie, coins du déambulatoire, croupe du toit
cote_ = [(80, 0)] + [(80 / math.cos(math.pi / 8) * math.cos(a), 80 / math.cos(math.pi / 8) * math.sin(a))
                     for a in (math.pi / 8 * q for q in (1, 3, 5, 7))] + [(-80, 0)]
for (xa, ya), (xb, yb) in zip(cote_, cote_[1:]):
    pr = [(1, 288), (0.93, 322), (0.8, 352), (0.6, 377), (0.35, 391), (0.02, 396)]
    for (r0, z0), (r1, z1) in zip(pr, pr[1:]):
        face(k, "Voute", [(xa * r0, ya * r0, z0), (xb * r0, yb * r0, z0), (xb * r1, yb * r1, z1), (xa * r1, ya * r1, z1)],
             (0, 0, -1))
    n_ = math.hypot(xa, ya)
    tuyau(k, "PierreClaire", [(xa * r, ya * r, z - 0.5) for r, z in pr], 2.2, (-ya / n_, xa / n_, 0), 6)
    for (r0, z0), (r1, z1) in (((1.08, 0), (0.55, 46)), ((0.55, 46), (0.0, 90))):
        face(k, "Ardoise", [(xa * r0, ya * r0, 402 + z0), (xb * r0, yb * r0, 402 + z0), (xb * r1, yb * r1, 402 + z1),
                            (xa * r1, ya * r1, 402 + z1)], ((xa + xb), (ya + yb), 60))
for s in (-1, 1):
    prisme(k, "Voute", [(s * 80, 80), (s * 80, 33), (s * 33, 80)], 154, 163, "z")
tour(k, "Or", [(0.5, 376), (5, 382), (9, 394)], 8)
for s in (-1, 1):  # retours droits de l'abside
    a, b = sorted((s * 75, s * 85))
    boite(k, "Pierre", a, b, 0, w, 0, HN)
    for z0, z1 in ((164, 169), (396, 401)):
        boite(k, "PierreClaire", a - 2, b + 2, 0, w, z0, z1)
    for z0, z1 in ((8, 60), (66, 150), (182, 270), (278, 384)):
        for y in (5, w - 6):
            boite(k, "PierreClaire", a - 1, b + 1, y, y + 2, z0, z1)
        boite(k, "PierreClaire", a - 1, b + 1, 5, w - 4, z1, z1 + 2)
    k.col((s * 80, w / 2, 40), (10, w, 80))

# --- tours -------------------------------------------------------------------
k = bat.kit("tour_portail")
pan(k, "Pierre", -80, 80, 0, 168, -7, 7, (0, 34, 0, 32, 58), 8)
for i in range(4):
    balayer(k, "PierreClaire" if i % 2 else "Pierre", baie(0, 36.5 + i * 7, 0, 32, 60 + i * 5, 8), 3.8, -10 - i * 3, -5 - i * 3)
balayer(k, "PierreClaire", accolade(0, 74, 72, 116, 7), 3, -20, -15)
prisme(k, "PierreClaire", [(-15.5, 40), (15.5, 40), (10, 51), (0, 58), (-10, 51)], -4, 4)
embleme(k, "Or", 0, 48, 7, -5, 5)
balayer(k, "PierreClaire", cercle(0, 138, 17, 24), 2.4, -9, -6, True)
for i in range(8):
    a = math.tau * i / 8
    balayer(k, "PierreClaire", [(17 * t * math.cos(a + d), 138 + 17 * t * math.sin(a + d)) for t, d in ((0.1, 0), (0.6, 0.35), (0.98, 0.2))],
            1.2, -8.4, -6)
for s in (-1, 1):
    boite(k, "Bois", s * 17 - 1, s * 17 + 1, 7.5, 22, 0.2, 36)
    balayer(k, "PierreClaire", baie(s * 55, 26, 20, 100, 130, 6), 2, -8.5, 8)
    boite(k, "PierreClaire", s * 55 - 4, s * 55 + 4, -14, -6, 34, 38)
    statue(k, 44, "epee" if s > 0 else "marteau", 38, "Marbre", "Or", s * 55, -11.5, 8)
    k.col((s * 48.5, -2, 84), (63, 22, 168))
boite(k, "PierreClaire", -80, 80, -9, 9, 164, 169)
k = bat.kit("tour_arcs")  # côté bas-côtés : deux arches au sol, deux portes à l'étage des tribunes
for c in (-40, 40):
    pan(k, "Pierre", c - 40, c + 40, 0, 168, -5, 5, (c, 56, 0, 96, 150), 8)
    balayer(k, "PierreClaire", baie(c, 57.5, 0, 96, 151.4, 8), 2.4, -6.4, 6.4)
    pan(k, "Pierre", c - 40, c + 40, 168, BEFFROI, -5, 5, (c, 18, 168, 186, 200), 6)
    balayer(k, "PierreClaire", baie(c, 19.5, 168, 186, 201, 6), 1.6, -6, 6)
    balayer(k, "PierreClaire", baie(c, 40, 262, 344, 376, 6), 2.4, -6.4, 6.4)
    embleme(k, "Or", c, 318, 14, -5.8, 5.8)
boite(k, "PierreClaire", -80, 80, -8, 8, 252, 256)
for s in (-1, 1):
    k.col((s * 74, 0, 84), (12, 10, 168))
k.col((0, 0, 84), (24, 10, 168))
k = bat.kit("tour_mur")  # côté intérieur : plein, avec grandes niches et reliefs
boite(k, "Pierre", -80, 80, -5, 5, 0, TRIB)
for c in (-40, 40):
    balayer(k, "PierreClaire", baie(c, 50, 8, 96, 148, 7), 2.4, -6.4, 6.4)
    embleme(k, "Or", c, 106, 14, -5.9, 5.9)
    balayer(k, "PierreClaire", cercle(c, 106, 18, 22), 1.6, -6, 6, True)
boite(k, "PierreClaire", -80, 80, -7, 7, 164, 169)
boite(k, "PierreClaire", -80, 80, -6.5, 6.5, 0, 5)
k.col((0, 0, 84), (160, 10, 168))
k = bat.kit("tour_etage")  # 168-392, deux lancettes jumelles
for c in (-36, 36):
    a, b = (-80, 0) if c < 0 else (0, 80)
    pan(k, "Pierre", a, b, 168, BEFFROI, -7, 7, (c, 42, 190, 320, 364), 8)
    fenetre(k, c, 42, 190, 320, 364, 2, "B", 7, 11, 2.4)
    balayer(k, "PierreClaire", accolade(c, 50, 330, 386, 6), 2.4, -9, -6)
boite(k, "PierreClaire", -80, 80, -9, 9, 386, 394)
for x in (-68, 0, 68):
    boite(k, "PierreClaire", x - 4, x + 4, -10, -6, 172, 386)
    statue(k, 30, "flamme", 172, "Marbre", "Or", x, -13, 5) if x == 0 else None
k = bat.kit("tour_beffroi")  # 392-560, baies ajourées à abat-son
for c in (-36, 36):
    a, b = (-80, 0) if c < 0 else (0, 80)
    pan(k, "Pierre", a, b, BEFFROI, 556, -7, 7, (c, 46, 398, 496, 540), 8)
    balayer(k, "PierreClaire", baie(c, 48, 398, 496, 542, 8), 2.6, -9, 9, True)
    remplage(k, "PierreClaire", c, 46, 398, 496, 540, 4, 2, 2.4)
    for j in range(9):
        k.box("Ardoise", None, (c, 0, 424 + j * 9), (44, 7, 0.8), 0, Matrix.Rotation(0.6, 4, "X"))
    garde_corps(k, "PierreClaire", c - 22, c + 22, 0, 398, 7, 5.5)
boite(k, "PierreClaire", -80, 80, -10, 10, 552, 562)
garde_corps(k, "PierreClaire", -80, 80, -6, 562, 10, 10, 1.4)
for x in (-68, 0, 68):
    boite(k, "PierreClaire", x - 4, x + 4, -11, -6, 398, 552)
k = bat.kit("tour_angle")
tour(k, "PierreSombre", [(20, 0), (20, 14), (17, 18)], 8, a0=math.pi / 8)
tour(k, "Pierre", [(15, 10), (15, 392), (13, 400), (13, 600)], 8, a0=math.pi / 8)
for z in (168, 254, 392, 556, 598):
    tour(k, "PierreClaire", [(16.5, z - 3), (18, z), (16.5, z + 3)], 8, a0=math.pi / 8)
for i in range(8):
    a = math.tau * i / 8
    u, v = math.cos(a), math.sin(a)
    for z in (20, 176, 262, 404):
        k.tube("PierreClaire", None, (u * 14.6, v * 14.6, z), (u * 14.6, v * 14.6, z + (130 if z != 176 else 66)), 1.2, 1.2, 4)
tour(k, "Ardoise", [(14.5, 601), (0.6, 690)], 8, a0=math.pi / 8)
bille(k, "Or", (0, 0, 692), 3.4, 6)
k = bat.kit("tour_couronne")  # lanterne octogonale portant un feu
boite(k, "Pierre", -80, 80, -80, 80, 548, 556)
tour(k, "Pierre", [(62, 556), (58, 580)], 8, a0=math.pi / 8)
for i in range(8):
    a = math.tau * i / 8 + math.pi / 8
    u, v = math.cos(a), math.sin(a)
    k.tube("PierreClaire", None, (u * 52, v * 52, 578), (u * 52, v * 52, 676), 6, 5, 6)
    pinacle(k, "PierreClaire", u * 52, v * 52, 676, 5, 60)
    b = a + math.pi / 8
    c, s = math.cos(b), math.sin(b)
    L = 52 * math.cos(math.pi / 8)
    g = arc(0, 34, 640, 668, 4)
    for (xa, za), (xb, zb) in zip(g, g[1:]):
        for r, t in ((L - 3, -1), (L + 3, 1)):
            face(k, "Pierre", [(c * r - s * x, s * r + c * x, z) for x, z in ((xa, za), (xb, zb), (xb, 682), (xa, 682))],
                 (c * t, s * t, 0))
        face(k, "Pierre", [(c * r - s * x, s * r + c * x, z) for r, x, z in
                           ((L - 3, xa, za), (L + 3, xa, za), (L + 3, xb, zb), (L - 3, xb, zb))], (0, 0, -1))
    tuyau(k, "PierreClaire", [(u * r, v * r, z) for r, z in ((50, 682), (44, 712), (32, 730), (18, 738))], 3, (-v, u, 0), 5)
tour(k, "Bronze", [(10, 578), (6, 600), (6, 640), (30, 662), (34, 672), (30, 672), (26, 664), (2, 660)], 12)
tour(k, "Braise", [(24, 664), (29, 684), (17, 712), (8, 736), (0, 770)], 10, plis=0.25)
tour(k, "Flamme", [(26, 666), (18, 690), (0, 726)], 8, a0=0.3, plis=0.45)
tour(k, "Bronze", [(17, 736), (19, 742), (17, 742)], 8)

# --- circulations ------------------------------------------------------------
PENTE = math.atan2(56, 112)
k = bat.kit("volee")  # 112 de long, 56 de haut, monte vers +Y ; origine au milieu du bas
for i in range(56):
    boite(k, "Pierre", -9.4, 9.4, 2 * i, 2 * i + 2.3, i - 1.4, i + 1)
for s in (-1, 1):
    k.box("PierreClaire", None, (s * 9.6, 56, 27.2), (1.2, 125, 3.6), 0, Matrix.Rotation(PENTE, 4, "X"))
    k.box("PierreClaire", None, (s * 9.6, 56, 33.3), (1.1, 125, 0.9), 0, Matrix.Rotation(PENTE, 4, "X"))
    for i in range(19):
        boite(k, "PierreClaire", s * 9.6 - 0.35, s * 9.6 + 0.35, 2 + i * 6 - 0.35, 2 + i * 6 + 0.35, 1 + i * 3, 5.6 + i * 3)
    k.col((s * 9.7, 56, 30.2), (0.8, 125, 6), 0, PENTE)
k.col_rampe((0, 0, 0), (0, 112, 56), 19, 1.5)
k = bat.kit("tour_sol")  # plancher d'étage des tours, trémie le long du côté +Y
for a, b, c, d in ((-78, 78, -78, 56), (-78, -56, 56, 78), (56, 78, 56, 78), (-56, 56, 76, 78)):
    boite(k, "BoisClair", a, b, c, d, -4, 0)
for i in range(13):
    boite(k, "Bois", -78, 78, -78 + 10.3 * i, -77.4 + 10.3 * i, 0, 0.05)
for x in (-60, -30, 0, 30, 60):
    boite(k, "Bois", x - 1.5, x + 1.5, -76, 56, -8, -4)
k = bat.kit("palier")
boite(k, "Pierre", -10, 10, -10, 10, -2, 0)
boite(k, "PierreClaire", -10.4, 10.4, -10.4, 10.4, -3, -2)
k.box("PierreClaire", None, (0, 0, -3.6), (13, 13, 1.4), math.pi / 4)
k.col((0, 0, -1), (20, 20, 2))
k = bat.kit("garde_corps")
garde_corps(k, "PierreClaire", -10, 10, 0, 0, 4.6, 4)
k.col((0, 0, 3), (20, 1.4, 6))


def descente(nom, fond, clair):
    """Escalier de 56 de dénivelé dans deux cases ; on descend vers +Y. Massif plein dessous, balustrade dessus."""
    k = bat.kit(nom)
    for x0, x1, y0, y1 in ((-40, -20, -80, 80), (20, 40, -80, 80), (-20, 20, -80, -56), (-20, 20, 60, 80)):
        boite(k, fond, x0, x1, y0, y1, -3, 0)
    for x0, x1, y0, y1 in ((-38, -23, -78, 78), (23, 38, -78, 78)):
        face(k, clair, [(x0, y0, 0.06), (x1, y0, 0.06), (x1, y1, 0.06), (x0, y1, 0.06)], (0, 0, 1))
    for i in range(56):
        boite(k, clair, -18, 18, -56 + 2 * i, -53.6 + 2 * i, -i - 2.6, -i)
    for s in (-1, 1):
        boite(k, fond, min(s * 18, s * 39), max(s * 18, s * 39), -76, 60, -56, -3.01)
        boite(k, fond, s * 19 - 1, s * 19 + 1, -58, 60, -4, 0.3)
        for i in range(29):
            boite(k, clair, s * 19 - 0.4, s * 19 + 0.4, -56 + 4 * i, -55.2 + 4 * i, 0, 4)
        boite(k, clair, s * 19 - 0.9, s * 19 + 0.9, -58, 60, 4, 4.8)
        for y in (-30, 0, 30):  # reliefs le long de la descente
            z = -(y + 56) / 2
            m = [(s * 17.8, y + a, z + b) for a, b in ((-9, 6), (9, 6), (9, 16), (0, 22), (-9, 16)) if z + b < 0 or True]
            for (_, ya, za), (_, yb, zb) in zip(m, m[1:] + m[:1]):
                if max(za, zb) < -1:
                    k.tube(clair, None, (s * 17.8, ya, za), (s * 17.8, yb, zb), 0.6, 0.6, 4)
        k.col((s * 19, 1, 1), (2, 118, 10))
        k.col((s * 28.5, -8, -30), (21, 136, 53))
        tour(k, clair, [(2.2, 0), (2.2, 7), (3, 8), (1.4, 10)], 6, (s * 19, -58, 0))
        tour(k, "Bronze", [(0.8, 10), (2, 12), (2, 12.6)], 6, (s * 19, -58, 0))
        flamme(k, s * 19, -58, 12.2, 3)
        for y in (-5, 45):  # torchères le long de la descente
            z = -(y + 56) / 2 + 9
            k.tube("Bronze", None, (s * 18, y, z - 2), (s * 16.4, y, z), 0.35, 0.8, 5)
            flamme(k, s * 16.3, y, z, 2.2)
        k.lumiere((s * 14, 5, -20), (255, 176, 96), 42, 1.2)
        tuyau(k, "Bronze", [(s * 16.9, -57, 3.2), (s * 16.9, 55, -52.4)], 0.4, (1, 0, 0), 6)  # main courante
        for i in range(12):  # pilastres et arcature rampante des joues
            y = -46 + 9.2 * i
            z = -(y + 56) / 2
            boite(k, clair, min(s * 17.1, s * 18.1), max(s * 17.1, s * 18.1), y - 0.9, y + 0.9, z - 1, min(z + 22, -1))
            if z + 26 < -1:
                k.box("Bronze", None, (s * 17.4, y + 4.6, z + 8), (0.6, 4.6, 4.6), 0, Matrix.Rotation(math.pi / 4, 4, "X"))
        tuyau(k, clair, [(s * 17.6, -16, -1), (s * 17.6, 56, -35)], 1.0, (1, 0, 0), 4)
    boite(k, fond, -20, 20, 58, 60, -3, 4)
    boite(k, clair, -20, 20, 57.6, 60.4, 4, 4.8)
    k.col((0, 59, 1), (38, 2, 8))
    k.col_rampe((0, 56, -56), (0, -56, 0), 36, 1.5)


descente("descente", "Pierre", "PierreClaire")

k = bat.kit("perron")  # six marches devant le podium, qui avancent vers -Y ; y = 0 au nu du podium
for i in range(6):
    boite(k, "PierreSombre" if i % 2 else "Pierre", -40, 40, -2 * i - 2, 0, -i - 1, -i - 0.02)
boite(k, "Pierre", -40, 40, 0, 20, -1, 0)
k.col_rampe((0, -12.5, -6), (0, 0, 0), 80, 2)
k = bat.kit("bordure")
boite(k, "PierreSombre", -40, 40, 0, 20, -6, -0.2)
boite(k, "PierreClaire", -40, 40, -1.2, 20, -0.9, 0)
boite(k, "PierreClaire", -40, 40, -1.4, 1, -6, -4.6)
k = bat.kit("grille_parvis")
boite(k, "Pierre", -40, 40, -1.6, 1.6, 0, 3)
for x in (-38, -13, 13, 38):
    boite(k, "Pierre", x - 2, x + 2, -2.4, 2.4, 0, 17)
    tour(k, "PierreClaire", [(3.4, 17), (3.4, 18), (0.4, 23)], 4, (x, 0, 0), a0=math.pi / 4)
for i in range(38):
    x = -37 + 2 * i
    k.tube("Fer", None, (x, 0, 3), (x, 0, 15 + (i % 2)), 0.22, 0.22, 4)
for z in (4, 13.4):
    boite(k, "Fer", -38, 38, -0.3, 0.3, z, z + 0.5)

# --- sous-sol ----------------------------------------------------------------


def appareil(k, x0, x1, z0, z1, y, graine, trous=lambda x, z: False, ep=0.7):
    """Pierres en relief posées en assises irrégulières sur le nu du mur (des deux côtés si y est un couple)."""
    rnd = random.Random(graine)
    z = z0
    while z < z1 - 1.5:
        h = min(rnd.uniform(3.2, 4.8), z1 - z)
        x = x0 - rnd.uniform(0, 5)
        while x < x1:
            l = rnd.uniform(5, 11)
            a, b = max(x0, x + 0.25), min(x1, x + l - 0.25)
            if b - a > 1.2 and rnd.random() < 0.72 and not trous((a + b) / 2, z + h / 2):
                e = ep * rnd.uniform(0.4, 1.0)
                m = "Cave" if rnd.random() < 0.6 else "PierreSombre"
                for yy in (y if isinstance(y, tuple) else (y,)):
                    boite(k, m, a, b, yy - e, yy + e, z + 0.25, z + h - 0.25)
            x += l
        z += h


k = bat.kit("murS_plein")
boite(k, "Cave", -40, 40, -4, 4, 0, 50)
boite(k, "PierreSombre", -40, 40, -4.8, 4.8, 0, 2.5)
appareil(k, -38, 38, 2.5, 48, (-4, 4), "plein", lambda x, z: abs(x) < 17 and 8 < z < 36)
balayer(k, "PierreSombre", baie(0, 33, 6, 24, 37, 6), 2.2, -5.2, 5.2)
balayer(k, "PierreSombre", arc(0, 78, 16, 46, 6), 2, -5, 5)
k = bat.kit("murS_porte")
pan(k, "Cave", -40, 40, 0, 50, -4, 4, (0, 20, 0, 14, 25))
balayer(k, "PierreSombre", baie(0, 22, 0, 14, 26.4, 6), 2.6, -5.2, 5.2)
balayer(k, "PierreSombre", arc(0, 78, 16, 46, 6), 2, -5, 5)
appareil(k, -38, 38, 2.5, 48, (-4, 4), "porte", lambda x, z: abs(x) < 16 and z < 30)
for s in (-1, 1):
    boite(k, "PierreSombre", s * 25.5 - 14.5, s * 25.5 + 14.5, -4.8, 4.8, 0, 2.5)
    for y in (-1, 1):
        k.tube("Fer", None, (s * 17, y * 4, 13), (s * 17, y * 6.4, 15.4), 0.4, 0.8, 5)
        flamme(k, s * 17, y * 6.5, 15.4, 2.6)
boite(k, "Bois", -11.2, -10.1, 4.6, 14, 0.2, 18)
for z in (3, 9, 15):
    boite(k, "Fer", -10.1, -9.8, 4.6, 14, z, z + 1)
k = bat.kit("murS_arc")
pan(k, "Cave", -40, 40, 0, 50, -4, 4, (0, 60, 0, 10, 41), 7)
balayer(k, "PierreSombre", baie(0, 62, 0, 10, 42.4, 7), 2.6, -5, 5)
appareil(k, -39, 39, 0, 48, (-4, 4), "arc", lambda x, z: abs(x) < 34 and z < 46 - abs(x) * 0.5)


# =============================================================================
# DÉCORS DE MUR : origine sur l'axe du mur, la pièce s'avance vers -Y depuis le nu (y = -4)
# =============================================================================
def deco(nom):
    return bat.kit(nom, "decor")


def cadre(k, mat, x0, x1, z0, z1, y0, y1, w=1.2):
    balayer(k, mat, [(x0, z0), (x0, z1), (x1, z1), (x1, z0)], w, y0, y1, True)


def silhouette(k, mat, x, z, h, y0, y1, bras=1, or_="Or"):
    """Personnage peint ou gravé : robe à plis, manteau, capuchon, manche large, objet tenu, nimbe d'or."""
    u, d = h / 10, bras or 1

    def f(pts, dy=0.0, m=mat):
        q = [(x + d * a * u, z + b * u) for a, b in pts]
        prisme(k, m, q if d > 0 else q[::-1], y0 - dy, y1)
    f([(-1.9, 0), (1.5, 0), (1.55, 0.35), (0.95, 3.2), (0.85, 5), (1.1, 6.6), (0.75, 7.5), (-0.7, 7.5), (-1.15, 6.8), (-1.2, 5), (-1.75, 2.4), (-2.3, 0.35)])
    f([(-2.3, 0.35), (-1.3, 0.35), (-0.75, 3), (-0.3, 7.3), (-0.75, 7.5), (-1.3, 6.8), (-1.45, 4.6)], 0.22)  # manteau
    for a, b in ((-0.5, 0.05), (0.25, 0.3), (0.95, 0.45)):  # plis
        f([(a - 0.12, 0.2), (a + 0.12, 0.2), (b + 0.06, 4.4), (b - 0.06, 4.4)], 0.16)
    f([(0.8 * math.cos(t) * (1 if i else 1), 8.55 + 0.95 * math.sin(t)) for i, t in enumerate(math.tau * i / 10 for i in range(10))])  # tête
    f([(-0.95, 7.3), (0.05, 7.4), (-0.25, 8.4), (0.1, 9.35), (0.55, 9.65), (-0.1, 10), (-0.8, 9.6), (-1.1, 8.5)], 0.2)  # capuchon
    f([(0.2, 7.2), (0.75, 7.0), (2.2, 6.6), (2.55, 6.1), (1.9, 5.1), (1.5, 5.6), (0.4, 5.9)], 0.3)  # manche
    f([(2.3, 6.5), (2.9, 6.6), (3.0, 6.95), (2.5, 7)], 0.2)  # main
    f([(0.05, 5.0), (0.95, 4.9), (0.95, 5.25), (0.05, 5.35)], 0.36, or_)  # ceinture
    if h > 9:
        pts = [(x + 1.55 * u * math.cos(t), z + 8.55 * u + 1.55 * u * math.sin(t)) for t in (math.tau * i / 14 for i in range(14))]
        balayer(k, or_, pts, 0.18 * u, y0 - 0.1, y1, True)
        f([(2.62, 5.4), (2.82, 5.4), (2.82, 8.4), (2.62, 8.4)], 0.34, or_)  # flambeau tenu
        f([(2.35, 8.4), (3.1, 8.4), (3.2, 9), (2.75, 10.2), (2.3, 9)], 0.34, or_)


k = deco("deco_relief")
boite(k, "PierreClaire", -31, 31, -5.4, -3.9, 6, 9)
boite(k, "PierreClaire", -32, 32, -6.4, -3.9, 40, 42.5)
for i, (a, c) in enumerate((("flamme", -20), ("marteau", 0), ("livre", 20))):
    balayer(k, "PierreClaire", baie(c, 18.5, 9, 27, 38.5, 6), 1.4, -6.6, -3.9)
    prisme(k, "Marbre", baie(c, 17.5, 9, 27, 37.6, 6), -4.35, -3.9)
    statue(k, 21, a, 9.4, "Marbre", "Or", c, -4.6, 6)
    for s in (-1, 1):
        silhouette(k, "PierreClaire", c + s * 6, 9.2, 13, -4.9, -4.3, -s)
    balayer(k, "Or", cercle(c, 28.6, 3.6, 14), 0.5, -4.8, -4.3, True)
for x in (-30.3, -10, 10, 30.3):
    tour(k, "PierreClaire", [(1.2, 9), (0.8, 10.5), (0.8, 25), (1.5, 27)], 6, (x, -5.6, 0))

k = deco("deco_frise")  # grande scène de forge, un seul panneau
cadre(k, "PierreClaire", -30, 30, 8, 39, -6.4, -3.9, 2.2)
boite(k, "Marbre", -29, 29, -4.4, -3.9, 9, 38)
prisme(k, "Marbre", [(-7, 9), (7, 9), (7, 12), (3, 14), (3, 17), (8, 19), (8, 22), (-6, 22), (-12, 20.4), (-4, 17.4), (-3, 14), (-7, 12)], -6, -4.3)
balayer(k, "Or", cercle(0, 25, 3, 12), 0.7, -5.4, -4.3, True)
for i in range(9):
    a = math.pi * (i + 0.5) / 9
    balayer(k, "Or", [(4.5 * math.cos(a), 25 + 4.5 * math.sin(a)), (11 * math.cos(a), 25 + 11 * math.sin(a))], 0.6, -5, -4.3)
for x, h, b in ((-13, 22, 1), (13, 22, -1), (-20, 19, 1), (20, 19, -1), (-26, 16, 1), (26, 16, -1)):
    silhouette(k, "Marbre", x, 9, h, -5.8, -4.3, b)
    if h > 18:
        k.box("Or", None, (x + b * h * 0.33, -5.6, 9 + h * 0.87), (2.6, 1.2, 1.6))
for i in range(12):
    embleme(k, "PierreClaire", -27.5 + 5 * i, 41.6, 1.7, -5.2, -4)


def fresque(nom, ciel, terre, scene):
    """Grande scène peinte en plans successifs : ciel, lointains, sujet, premier plan peuplé, frise d'encadrement."""
    k, rn = deco(nom), random.Random(nom)
    cadre(k, "Or", -30, 30, 8, 41, -5.8, -3.9, 1.2)
    cadre(k, "Or", -26.6, 26.6, 11.4, 37.6, -5.2, -3.9, 0.5)
    boite(k, ciel, -30, 30, -4.3, -3.9, 8, 41)
    for t in range(15):  # rinceau de losanges dans la bordure
        for z in (9.7, 39.3):
            x = -26.6 + 3.8 * t
            prisme(k, "Or" if t % 2 else "Rouge", [(x, z - 0.8), (x + 1.3, z), (x, z + 0.8), (x - 1.3, z)], -4.7, -4.2)
    for t in range(6):
        for x in (-28.3, 28.3):
            z = 13.8 + 4.3 * t
            prisme(k, "Or" if t % 2 else "Rouge", [(x, z - 1.4), (x + 0.8, z), (x, z + 1.4), (x - 0.8, z)], -4.7, -4.2)
    cadre_ = [(-26.4, 11.6), (26.4, 11.6), (26.4, 37.4), (-26.4, 37.4)]

    def aplat(m, pts, plan):
        pts = rogner(pts, cadre_) if len(pts) > 2 else pts
        if len(pts) > 2:
            prisme(k, m, pts, -4.3 - 0.1 * plan, -4.2)

    def nuage(x, z, e, plan=1, m="Lin"):
        aplat(m, [(x - 4 * e, z), (x + 4 * e, z), (x + 3.6 * e, z + 0.7 * e), (x + 2 * e, z + 0.8 * e), (x + 1.2 * e, z + 1.7 * e), (x - 0.4 * e, z + 1.9 * e),
                  (x - 1.4 * e, z + 1.0 * e), (x - 3 * e, z + 0.9 * e)], plan)

    def colline(m, pts, plan):
        aplat(m, [(pts[0][0], 11.6)] + pts + [(pts[-1][0], 11.6)], plan)

    def sapin(x, z, h, plan, m):
        for t in range(3):
            w = h * (0.3 - 0.07 * t)
            aplat(m, [(x - w, z + h * 0.27 * t), (x + w, z + h * 0.27 * t), (x, z + h * (0.46 + 0.27 * t))], plan)

    def maison(x, z, w, h, plan, mur="Lin", toit="Rouge"):
        aplat(mur, [(x - w / 2, z), (x + w / 2, z), (x + w / 2, z + h * 0.62), (x - w / 2, z + h * 0.62)], plan)
        aplat(toit, [(x - w * 0.62, z + h * 0.6), (x + w * 0.62, z + h * 0.6), (x, z + h)], plan + 1)
        for u in (-0.22, 0.22):
            aplat("Or", [(x + u * w - w * 0.08, z + h * 0.2), (x + u * w + w * 0.08, z + h * 0.2), (x + u * w + w * 0.08, z + h * 0.42), (x + u * w, z + h * 0.5), (x + u * w - w * 0.08, z + h * 0.42)], plan + 1)

    for x, z, r_ in [(rn.uniform(-25, 25), rn.uniform(29, 36.6), rn.uniform(0.2, 0.4)) for _ in range(16)]:  # étoiles
        aplat("Or", [(x, z - r_), (x + 0.3 * r_, z), (x, z + r_), (x - 0.3 * r_, z)], 1)
        aplat("Or", [(x - r_, z), (x, z - 0.3 * r_), (x + r_, z), (x, z + 0.3 * r_)], 1)
    if scene == 0:  # l'ascension vers la montagne du Premier Feu
        colline("Lin", [(-27, 20), (-22, 26), (-19, 23.5), (-15, 28), (-10, 22), (10, 22), (15, 27.4), (18, 24), (23, 28), (27, 21)], 1)
        colline(terre, [(-27, 18), (-22, 24.4), (-19, 22), (-15, 26.4), (-10, 20), (10, 20), (15, 25.8), (18, 22.4), (23, 26.4), (27, 19)], 2)
        colline("Lin", [(-15, 13), (-6, 23), (-3.4, 29), (-1.6, 32), (2.0, 32), (3.6, 28.6), (7, 22), (15, 13)], 3)
        colline(terre, [(-16, 12), (-7, 21), (-4.6, 27), (-3.4, 25.6), (-2.4, 28.4), (-1.0, 26), (0.6, 28.6), (2, 25.4), (3.2, 28), (4.6, 25), (8, 20), (16, 12)], 4)
        aplat("Rouge", [(-1.5, 31.6), (1.9, 31.6), (1.4, 27), (3, 23.4), (1.2, 20.6), (3.6, 17), (1.6, 13), (-1.8, 13), (0.8, 17), (-1.4, 20.4), (0.6, 23.4), (-0.6, 27)], 5)
        aplat("Or", [(-0.7, 31.6), (1.1, 31.6), (0.6, 27), (2, 23.4), (0, 20.6), (2.2, 17), (0.6, 13), (-0.6, 13), (1.6, 17), (-0.5, 20.4), (1.2, 23.4), (0, 27)], 6)
        for a, h in ((-1.0, 3.6), (-0.5, 5), (0, 5.6), (0.5, 4.8), (1.0, 3.4)):  # panache
            c_, s_ = math.sin(a), math.cos(a)
            aplat("Rouge", [(0.2 - 0.9 * s_, 31.6 + 0.9 * c_), (0.2 + 0.9 * s_, 31.6 - 0.9 * c_), (0.2 + h * c_ + 0.3, 31.6 + h * s_)], 5)
            aplat("Or", [(0.2 - 0.4 * s_, 31.6 + 0.4 * c_), (0.2 + 0.4 * s_, 31.6 - 0.4 * c_), (0.2 + 0.7 * h * c_, 31.6 + 0.7 * h * s_)], 6)
        for x, z, e in ((-17, 31.5, 1), (-9, 34, 0.7), (11, 33.6, 0.8), (19, 31, 1.1)):
            nuage(x, z, e)
        for x, z, h in ((-24, 14, 6), (-21, 13.4, 5), (-14.6, 14.6, 4), (14.4, 14.4, 4.4), (21, 13.4, 5), (24.4, 14, 6.4)):
            sapin(x, z, h, 5, "Bleu")
        maison(-18, 13.6, 3, 4.6, 5)
        maison(18, 13.6, 3, 4.6, 5)
        colline(terre, [(-27, 14.6), (-16, 13.2), (-6, 12.6), (6, 12.6), (16, 13.2), (27, 14.6)], 6)
        for x, h, m in ((-23, 9.4, "Lin"), (-18.4, 8.2, "Rouge"), (-14, 9, "Lin"), (-9.8, 7.6, "Rouge"), (-6, 7, "Lin"), (6.4, 7, "Lin"), (10.2, 7.8, "Rouge"), (14.2, 9, "Lin"), (18.6, 8, "Rouge"), (23, 9.4, "Lin")):
            silhouette(k, m, x, 11.8, h, -5.2, -4.7, 1 if x < 0 else -1)
    else:  # la cité bâtie autour de la braise, son fleuve et son pont
        for i in range(16):  # soleil levant derrière la grande tour
            a = math.pi * (i + 0.5) / 16
            u, v = math.cos(a), math.sin(a)
            aplat("Or" if i % 2 else "Rouge", [(5 * u - 0.5 * v, 24 + 5 * v + 0.5 * u), (5 * u + 0.5 * v, 24 + 5 * v - 0.5 * u), (13 * u, 24 + 13 * v)], 1)
        aplat("Or", cercle(0, 24, 5, 20), 1)
        colline("Rouge", [(-27, 19), (-20, 22), (-12, 19), (12, 19), (20, 22), (27, 19)], 1)
        for x, w, h, z in ((-24, 4, 8, 16), (-19.6, 3.6, 11, 16), (-15.6, 4, 9, 15.6), (-11.4, 3.2, 13, 15.6), (-7.4, 3.6, 10, 15.4), (7.4, 3.6, 10, 15.4), (11.4, 3.2, 13, 15.6), (15.6, 4, 9, 15.6), (19.6, 3.6, 11, 16), (24, 4, 8, 16)):
            maison(x, z, w, h, 2, "Lin", "Rouge" if int(abs(x)) % 2 else terre)
        aplat("Lin", [(-3.4, 15), (3.4, 15), (3, 28), (2.2, 30), (-2.2, 30), (-3, 28)], 3)
        aplat("Rouge", [(-2.7, 29.6), (2.7, 29.6), (0, 36.6)], 4)
        aplat(ciel, cercle(0, 26, 1.7, 12), 4)
        aplat("Or", cercle(0, 26, 1.1, 10), 5)
        for z in (17.4, 21):
            for x in (-1.6, 0, 1.6):
                aplat("Or", baie(x, 0.8, z, z + 1.4, z + 2.2, 3), 4)
        aplat(terre, [(-26.4, 11.6), (26.4, 11.6), (26.4, 16), (10, 15.4), (-10, 15.4), (-26.4, 16)], 4)  # le fleuve
        for i in range(14):
            x, z = -24.6 + 3.7 * i, 13 + 0.9 * (i % 3)
            aplat("Lin", [(x - 1.2, z), (x, z + 0.25), (x + 1.2, z), (x, z - 0.12)], 5)
        for s in (-1, 1):  # nefs à voile
            x = 14 * s
            aplat(ciel, [(x - 3, 14.4), (x + 3, 14.4), (x + 2, 12.8), (x - 2, 12.8)], 6)
            aplat("Lin", [(x - 0.1, 14.8), (x + 2.2 * s, 15.2), (x, 20)], 6)
            aplat("Rouge", [(x - 0.2 * s, 14.8), (x - 1.7 * s, 15.2), (x - 0.2 * s, 18.6)], 6)
        aplat("Lin", [(-9, 12.6), (9, 12.6), (7.6, 13.6), (0, 14.4), (-7.6, 13.6)], 6)
        for x, h, m in ((-7, 6, "Rouge"), (-4, 6.8, "Lin"), (-1.4, 6, "Rouge"), (1.8, 6.8, "Lin"), (4.8, 6, "Rouge"), (-23.4, 7.4, "Lin"), (23.4, 7.4, "Lin")):
            silhouette(k, m, x, 12.6 if abs(x) < 9 else 11.8, h, -5.3, -4.8, 1 if x < 0 else -1)
        for x, z, e in ((-18, 33, 1), (-10.6, 35.2, 0.6), (18, 33.4, 1), (10.4, 35, 0.6)):
            nuage(x, z, e, 2)


fresque("deco_fresque_a", "Bleu", "PierreSombre", 0)
fresque("deco_fresque_b", "Bois", "Bleu", 1)

for nom, t, m in (("deco_tapisserie_a", "Rouge", 0), ("deco_tapisserie_b", "Bleu", 1)):
    k = deco(nom)
    for c, w_, zb in ((-20, 15, 12), (0, 20, 6), (20, 15, 12)):
        prisme(k, t, [(c - w_ / 2, 42), (c + w_ / 2, 42), (c + w_ / 2, zb + 5), (c + w_ / 4, zb + 2), (c, zb), (c - w_ / 4, zb + 2), (c - w_ / 2, zb + 5)], -5.1, -4.7)
        cadre(k, "Or", c - w_ / 2 + 1.2, c + w_ / 2 - 1.2, zb + 7, 40.5, -5.3, -4.7, 0.5)
        k.tube("Bronze", None, (c - w_ / 2 - 1.5, -5, 42.5), (c + w_ / 2 + 1.5, -5, 42.5), 0.45, 0.45, 6)
        for s in (-1, 1):
            bille(k, "Bronze", (c + s * (w_ / 2 + 1.8), -5, 42.5), 0.9, 6)
        autre = "Bleu" if t == "Rouge" else "Rouge"
        q_ = w_ / 2 - 2.4
        prisme(k, autre, [(c, zb + 8.4), (c + q_, 25), (c, 39.4), (c - q_, 25)], -5.25, -5)
        for u_ in (-1, 1):
            for zz in (zb + 10.5, 37.4):
                prisme(k, "Or", [(c + u_ * q_ * 0.72 + 0.9 * x_, zz + 1.3 * y_) for x_, y_ in ((-1, 0), (0, -1), (1, 0), (0, 1))], -5.3, -5)
        balayer(k, "Or", [(c, zb + 8.4), (c + q_, 25), (c, 39.4), (c - q_, 25)], 0.35, -5.35, -5, True)
        if c == 0 or m:
            embleme(k, "Or", c, 27, w_ * 0.33, -5.5, -5)
        else:
            silhouette(k, "Or", c, 18, 15, -5.5, -5, 1 if c < 0 else -1)
        for i in range(8):
            x = c - w_ / 2 + w_ * (i + 0.5) / 8
            zz = zb + 5 - 5 * (1 - abs(x - c) / (w_ / 2))
            boite(k, "Or", x - 0.25, x + 0.25, -5.1, -4.8, zz - 2, zz + 0.4)

for nom, attr in (("deco_niche_a", "livre"),):
    k = deco(nom)
    prisme(k, "PierreSombre", baie(0, 17, 9, 28, 38, 6), -4.3, -3.9)
    balayer(k, "PierreClaire", baie(0, 18.5, 9, 28, 39.4, 6), 2, -9, -3.9)
    balayer(k, "PierreClaire", accolade(0, 24, 30, 47, 5), 1.4, -8, -4)
    crochets(k, "PierreClaire", (-10, 37), (-1, 45), -6, 3.4, 1.2)
    crochets(k, "PierreClaire", (10, 37), (1, 45), -6, 3.4, 1.2)
    tour(k, "PierreClaire", [(1.5, 1), (4.6, 5), (5.4, 8), (5.4, 9.4)], 8, (0, -8, 0))
    statue(k, 23, attr, 9.4, "Marbre", "Or", 0, -8, 8)
    for s in (-1, 1):
        balayer(k, "PierreClaire", baie(s * 23, 12, 10, 26, 34, 5), 1.2, -5.6, -3.9)
        silhouette(k, "Marbre", s * 23, 11, 16, -5.2, -4, -s)
        k.tube("Or", None, (s * 13, -4, 20), (s * 13, -7, 22), 0.5, 1.1, 6)
        cierge(k, s * 13, -7, 22, 3, 0.5)
        pinacle(k, "PierreClaire", s * 12, -6, 26, 1, 17, False)

k = deco("deco_tableaux")
rnd = random.Random("tableaux")
for c, w_, h in ((-21, 14, 19), (0, 20, 27), (21, 14, 19)):
    z = 24 - h / 2 + 2
    cadre(k, "Or", c - w_ / 2, c + w_ / 2, z, z + h, -5.8, -3.9, 1.5)
    boite(k, "Bois", c - w_ / 2, c + w_ / 2, -4.4, -3.9, z, z + h)
    u = h / 10
    prisme(k, "Rouge" if c else "Bleu", [(c - 3 * u * 0.9, z + 0.6), (c + 3 * u * 0.9, z + 0.6), (c + 2.2 * u, z + 4.2 * u), (c + 0.7 * u, z + 5.2 * u),
                                         (c - 0.7 * u, z + 5.2 * u), (c - 2.2 * u, z + 4.2 * u)], -4.8, -4.3)
    v = (c > 0) + 2 * (c == 0)
    hx = (1.5, 1.35, 1.7)[v]
    prisme(k, "Bois", [(c + x * u, z + 6.5 * u + y * u) for x, y in ((hx, -2.0), (hx + 0.1, 0.2), (0.9, 1.5), (-0.9, 1.5), (-hx - 0.1, 0.2), (-hx, -2.0))], -4.75, -4.3)  # chevelure
    prisme(k, "BoisClair", [(c + x * u, z + 6.5 * u + y * u) for x, y in ((0, -1.6), (0.55, -1.3), (0.9, -0.5), (0.95, 0.4), (0.6, 1.2), (-0.6, 1.2), (-0.95, 0.4), (-0.9, -0.5), (-0.55, -1.3))], -5, -4.3)
    prisme(k, "BoisClair", [(c - 0.45 * u, z + 4.6 * u), (c + 0.45 * u, z + 4.6 * u), (c + 0.4 * u, z + 5.4 * u), (c - 0.4 * u, z + 5.4 * u)], -4.9, -4.3)
    for s in (-1, 1):
        balayer(k, "Bois", [(c + s * 0.62 * u, z + 6.95 * u), (c + s * 0.2 * u, z + 6.88 * u)], 0.12 * u, -5.12, -4.9)  # sourcils
        prisme(k, "Bois", [(c + s * 0.4 * u + 0.17 * u * x, z + 6.6 * u + 0.1 * u * y) for x, y in ((-1, 0), (0, -1), (1, 0), (0, 1))], -5.1, -4.9)
        prisme(k, "Or", [(c + s * 0.2 * u, z + 4.7 * u), (c + s * 1.6 * u, z + 4.3 * u), (c + s * 1.3 * u, z + 3.7 * u), (c, z + 4.0 * u)], -4.95, -4.4)
    prisme(k, "Bois", [(c - 0.05 * u, z + 6.55 * u), (c + 0.18 * u, z + 5.98 * u), (c - 0.05 * u, z + 5.95 * u)], -5.12, -4.9)  # nez
    if v == 1:
        balayer(k, "Rouge", [(c - 0.3 * u, z + 5.6 * u), (c, z + 5.5 * u), (c + 0.3 * u, z + 5.6 * u)], 0.16 * u, -5.1, -4.9)
    else:  # moustache et barbe
        prisme(k, "Bois", [(c + x * u, z + 6.5 * u + y * u) for x, y in ((-0.85, -0.7), (-0.3, -0.62), (0, -0.7), (0.3, -0.62), (0.85, -0.7), (0.55, -1.7), (0, -2.5 if v == 2 else -2.0), (-0.55, -1.7))], -5.1, -4.4)
        balayer(k, "Rouge", [(c - 0.22 * u, z + 5.55 * u), (c + 0.22 * u, z + 5.55 * u)], 0.12 * u, -5.2, -5.0)
    prisme(k, "Or", [(c - 1.1 * u, z + 7.6 * u), (c + 1.1 * u, z + 7.6 * u), (c + 1.3 * u, z + 8.7 * u), (c + 0.5 * u, z + 8.1 * u), (c, z + 9 * u), (c - 0.5 * u, z + 8.1 * u), (c - 1.3 * u, z + 8.7 * u)], -5.1, -4.4)
    embleme(k, "Or", c, z + 3 * u, 0.9 * u, -5.0, -4.6)
    boite(k, "Or", c - 3, c + 3, -5, -3.9, z - 3.6, z - 2)

k = deco("deco_livres")  # rayonnage mural plein
rnd = random.Random("muraille de livres")
boite(k, "Bois", -31, 31, -5, -3.9, 0, 42)
for x in (-31, -15.6, 0, 15.6, 31):
    boite(k, "Bois", x - 0.7, x + 0.7, -9, -4, 0, 42)
boite(k, "Bois", -32.4, 32.4, -10, -4, 42, 44)
for i in range(8):
    embleme(k, "Or", -28 + 8 * i, 45.8, 1.8, -7.4, -6.8)
for z in (0, 5.6, 11.2, 16.8, 22.4, 28, 33.6):
    boite(k, "Bois", -31, 31, -9, -4, z, z + 0.8)
    for x in (-31, -15.6, 0, 15.6):
        livres(k, x + 1, x + 14.8, -8.6, -5, z + 0.8, 4.6, rnd)
k.col((0, -6.8, 15), (64, 5.6, 30))

k = deco("deco_outils")
boite(k, "Bois", -30, 30, -4.8, -3.9, 10, 36)
cadre(k, "Bronze", -30, 30, 10, 36, -5.4, -3.9, 1.2)
rnd = random.Random("outils")
for i in range(11):
    x = -26 + 5.2 * i
    g = i % 4
    k.tube("BoisClair", None, (x, -5.6, 15), (x, -5.6, 30), 0.35, 0.35, 5)
    if g == 0:
        k.box("Fer", None, (x, -5.8, 30), (4, 1.8, 2.2))
    elif g == 1:
        for s in (-1, 1):
            k.tube("Fer", None, (x + s * 1.2, -5.6, 14), (x, -5.6, 24), 0.25, 0.3, 4)
            k.tube("Fer", None, (x, -5.6, 24), (x - s * 0.9, -5.6, 31), 0.35, 0.2, 4)
    elif g == 2:
        prisme(k, "Fer", [(x - 1.4, 26), (x + 1.4, 26), (x + 1.8, 31), (x - 1.8, 31)], -6, -5.3)
    else:
        balayer(k, "Fer", cercle(x, 29, 2, 10), 0.6, -6, -5.4, True)
boite(k, "Bois", -30, 30, -11, -4, 5, 6)
for i in range(9):
    x = -26 + 6.4 * i
    k.box(("Bronze", "Fer", "BoisClair")[i % 3], None, (x, -8, 7 + (i % 2) * 0.4), (3 + i % 2, 3, 2 + (i % 2)), rnd.uniform(-0.4, 0.4))
for x in (-27, 0, 27):
    boite(k, "Bois", x - 0.7, x + 0.7, -10, -4, 0, 5)
k.col((0, -7.5, 3), (60, 7, 6))

k = deco("deco_cuisine")
rnd = random.Random("cuisine")
for z in (16, 23, 30):
    boite(k, "Bois", -29, 29, -8.4, -3.9, z, z + 0.7)
    x = -27
    while x < 27:
        r = rnd.uniform(0.8, 1.7)
        g = rnd.randrange(3)
        tour(k, ("Bronze", "PierreClaire", "Bronze")[g], [(r * 0.7, 0), (r, r * 0.9), (r * 0.9, r * 1.7), (r * 0.5, r * 2.1), (r * 0.7, r * 2.4)], 7, (x + r, -6.2, z + 0.7))
        x += 2 * r + rnd.uniform(0.4, 1.6)
k.tube("Fer", None, (-29, -9, 13.6), (29, -9, 13.6), 0.3, 0.3, 5)
for i in range(10):
    x = -26 + 5.8 * i
    k.tube("Fer", None, (x, -9, 13.6), (x, -9, 11.6), 0.12, 0.12, 4)
    if i % 2:
        tour(k, "Rouge", [(0.3, 0), (1.3, -2.6), (1.0, -4.2), (0.2, -5)][::-1], 7, (x, -9, 11.6))
    else:
        tour(k, "Bronze", [(1.7, 0), (1.9, 0.8)], 8, (x, -9, 8.4))
        k.tube("Bronze", None, (x, -9, 9), (x, -9, 11.8), 0.25, 0.25, 4)

# --- murs du sous-sol ---------------------------------------------------------
def torche(k, x, y, z, s=1.0):
    """Torche fixée au mur, inclinée vers -Y."""
    boite(k, "Fer", x - 0.7 * s, x + 0.7 * s, y - 0.3, y + 0.3, z - 2 * s, z + 1 * s)
    k.tube("Fer", None, (x, y, z), (x, y - 2.2 * s, z + 1.4 * s), 0.3 * s, 0.35 * s, 5)
    tour(k, "Fer", [(0.4 * s, -1.6 * s), (0.9 * s, 0), (1.05 * s, 0.4 * s)], 7, (x, y - 2.3 * s, z + 2.2 * s))
    flamme(k, x, y - 2.3 * s, z + 2.4 * s, 3 * s)


def chaine(k, x, y, z0, z1, mat="Fer", r=0.55):
    n = max(1, int((z1 - z0) / (r * 2.6)))
    p = (z1 - z0) / n
    for i in range(n):
        c = z0 + (i + 0.5) * p
        if i % 2:
            boite(k, mat, x - r, x + r, y - r * 0.25, y + r * 0.25, c - p * 0.62, c + p * 0.62)
        else:
            boite(k, mat, x - r * 0.25, x + r * 0.25, y - r, y + r, c - p * 0.62, c + p * 0.62)


k = deco("deco_cave_relief")  # bas-relief usé dans l'arcature du mur
prisme(k, "PierreSombre", baie(0, 30, 6.4, 24, 35.6, 6), -4.5, -3.9)
for x, h, b in ((-10, 17, 1), (0, 21, 0), (10, 17, -1), (-5, 12, 0), (5.4, 12, 0)):
    silhouette(k, "Cave", x, 7.6, h, -5.6, -4.4, b, "Cave")
balayer(k, "Cave", cercle(0, 27.4, 3.4, 12), 0.7, -5.2, -4.4, True)
for i in range(6):
    a = math.pi * (i + 0.5) / 6
    balayer(k, "Cave", [(4 * math.cos(a), 27.4 + 4 * math.sin(a)), (6.6 * math.cos(a), 27.4 + 6.6 * math.sin(a))], 0.5, -5, -4.4)
balayer(k, "Fer", [(-14, 15), (-7, 12.4), (0, 14), (7, 12.4), (14, 15)], 0.7, -6, -5.4)
boite(k, "PierreSombre", -16, 16, -6.6, -4, 5, 7)
for s in (-1, 1):
    torche(k, s * 23, -4.6, 15, 1.2)
k.lumiere((0, -14, 18), (255, 158, 84), 44, 1.3)

k = deco("deco_cave_fresque")  # fresque écaillée
rnd = random.Random("ecailles")
prisme(k, "Cave", baie(0, 30, 6.4, 24, 35.6, 6), -4.4, -3.9)
forme = baie(0, 29, 7, 24, 34.6, 6)
for i in range(10):
    for j in range(10):
        x, z = -14.5 + 2.9 * i, 7 + 2.8 * j
        if rnd.random() < 0.8:
            d = rnd.uniform(0, 0.5)
            q = rogner([(x + d, z), (x + 2.8, z + d), (x + 2.8 - d, z + 2.7), (x, z + 2.7 - d)], forme)
            if len(q) >= 3:
                f = abs(x + 1.4) < 4 and z < 26
                m = "Rouge" if f else ("Bleu" if z > 17 else "Lin")
                face(k, m, [(a, -4.5, b) for a, b in q], (0, -1, 0))
silhouette(k, "Lin", 0, 8, 17, -4.8, -4.5, 1, "Lin")
prisme(k, "Lin", cercle(8, 26, 2.2, 10), -4.8, -4.5)
for s in (-1, 1):
    chaine(k, s * 21, -5.2, 12, 30)
    balayer(k, "Fer", cercle(s * 21, 10.6, 1.5, 8), 0.5, -5.6, -4.8, True)
    torche(k, s * 28, -4.6, 15, 1.1)

k = deco("deco_cave_fers")  # crochets, entraves et masques de fer
boite(k, "Bois", -15, 15, -5, -3.9, 27, 29.5)
boite(k, "Bois", -15, 15, -5, -3.9, 10, 12)
for i in range(6):
    x = -12.5 + 5 * i
    chaine(k, x, -5.8, 19 - (i % 2) * 3, 28)
    balayer(k, "Fer", cercle(x, 17.6 - (i % 2) * 3, 1.5, 8), 0.5, -6.2, -5.4, True)
for i in range(3):
    x = -8 + 8 * i
    tour(k, "Bronze", [(0.6, 0), (1.7, 1), (1.9, 2.6), (1.4, 4), (0, 4.6)], 8, (x, -6, 11.8), 1, 0.7)
    boite(k, "Fer", x - 1, x + 1, -7.6, -7.1, 14, 14.5)
for s in (-1, 1):
    torche(k, s * 23, -4.6, 15, 1.2)
k.lumiere((0, -14, 18), (255, 158, 84), 44, 1.3)

k = deco("deco_ossuaire")  # travées d'os : fémurs empilés, rangs de crânes, soleils de côtes et de fémurs
rnd = random.Random("os")
boite(k, "Cave", -30, 30, -4.4, -3.9, 3, 36)
for x in (-20, 0, 20):
    for z in (3, 13, 21.4):
        boite(k, "PierreSombre", x - 10, x + 10, -9, -3.9, z, z + 0.8)
    for i in range(7):  # fémurs vus en bout, à double condyle
        for r_ in range(3):
            u, w = x - 7.6 + 2.5 * i + 0.4 * (r_ % 2), 5.2 + 3 * r_
            k.tube("Os", None, (u, -7.6, w), (u, -4.2, w), 0.5, 0.4, 5)
            for s in (-0.55, 0.55):
                tour(k, "Os", [(0.4, -0.6), (0.75, 0), (0.4, 0.6)], 4, (u + s, -7.9, w))
    for i in range(6):
        for r_ in range(2):
            crane(k, x - 7 + 2.8 * i, -6.8 + rnd.uniform(-0.3, 0.3), 15.0 + 3.4 * r_, 1.25, rnd.uniform(-0.2, 0.2))
    crane(k, x, -6.4, 27.8, 2.0)
    for i in range(12):
        a = math.tau * (i + 0.5) / 12
        u, w = math.cos(a), math.sin(a)
        l = 6.2 if w > -0.5 else 5.2
        k.tube("Os", None, (x + 2.9 * u, -5.4, 28.4 + 2.9 * w), (x + l * u, -5.4, 28.4 + l * w), 0.34, 0.34, 5)
        for s in (-0.4, 0.4):
            tour(k, "Os", [(0.2, -0.45), (0.5, 0), (0.2, 0.45)], 5, (x + l * u - s * w, -5.4, 28.4 + l * w + s * u))
for x in (-30, -10, 10, 30):
    boite(k, "PierreSombre", x - 1.4, x + 1.4, -9.6, -3.9, 0, 36)
boite(k, "Cave", -32, 32, -10, -3.9, 35, 38)
boite(k, "Cave", -32, 32, -10, -3.9, 0, 3)
for x in (-20, 0, 20):
    crane(k, x, -7.6, 39.6, 1.8)
    cierge(k, x + 4, -8, 38, 2, 0.4)
k.col((0, -6.8, 19), (64, 6, 38))


# =============================================================================
# MOBILIER : la plupart des ensembles tiennent dans 28 x 28 (un quart de travée)
# =============================================================================
def meuble(nom):
    return bat.kit(nom, "mobilier")


def paille(k, x, y, lx, ly, h, r_=0.0, n=46, z=0.0):
    """Tas de paille : fond bas et brins croisés qui débordent."""
    rn = random.Random(f"paille {x:.2f} {y:.2f} {lx}")
    c, s = math.cos(r_), math.sin(r_)
    for q, t in ((1.0, 0.5), (0.8, 1.0)):
        k.box("Paille", None, (x, y, z + h * t / 2), (lx * q * 0.9, ly * q * 0.94, h * t), r_ + 0.05 * q)
    for i in range(n):
        u, v = rn.uniform(-0.5, 0.5) * lx, rn.uniform(-0.5, 0.5) * ly
        a, l = rn.uniform(0, math.tau), rn.uniform(1.0, 2.2)
        zz = z + h * (1.12 - 1.4 * max(abs(u / lx), abs(v / ly))) + 0.12
        px, py = x + u * c - v * s, y + u * s + v * c
        d = (math.cos(a) * l / 2, math.sin(a) * l / 2, rn.uniform(-0.12, 0.2))
        k.tube("Paille" if i % 4 else "BoisClair", None, (px - d[0], py - d[1], max(z + 0.08, zz - d[2])), (px + d[0], py + d[1], max(z + 0.08, zz + d[2])), 0.09, 0.06, 3)


def couverture(k, mat, x, y, z, lx, ly, r_=0.0, chute=0.8, graine=0):
    """Couverture à plis : nappe ondulée qui retombe sur les côtés, visible des deux faces."""
    bm, rn = k.bm(mat), random.Random(f"couv {x:.1f} {y:.1f} {graine}")
    f1, f2, nx, ny = rn.uniform(0, 6), rn.uniform(0, 6), 10, 8
    c, s = math.cos(r_), math.sin(r_)
    V = []
    for i in range(nx + 1):
        for j in range(ny + 1):
            u, v = (i / nx - 0.5) * lx, (j / ny - 0.5) * ly
            bord = max(0, abs(i / nx - 0.5) - 0.38) / 0.12
            w = z + 0.16 * math.sin(2.3 * v + f1 + 0.8 * u) + 0.1 * math.sin(3.1 * u + f2) - chute * bord
            v += 0.18 * math.sin(1.7 * u + f2)
            V.append(bm.verts.new((x + u * c - v * s, y + u * s + v * c, w)))
    for i in range(nx):
        for j in range(ny):
            q = [V[i * (ny + 1) + j], V[(i + 1) * (ny + 1) + j], V[(i + 1) * (ny + 1) + j + 1], V[i * (ny + 1) + j + 1]]
            bm.faces.new(q)
    for a, b, d in ((ly / 2, 0.22, 1), (-ly / 2, 0.22, -1)):  # ourlets
        pts = [(x + u * c - (a + 0.18 * math.sin(1.7 * u + f2)) * s, y + u * s + (a + 0.18 * math.sin(1.7 * u + f2)) * c,
                z + 0.16 * math.sin(2.3 * a + f1 + 0.8 * u) + 0.1 * math.sin(3.1 * u + f2) - chute * max(0, abs(u / lx) - 0.38) / 0.12)
               for u in (lx * (t / 8 - 0.5) for t in range(9))]
        tuyau(k, mat, pts, 0.13, (0, 0, 1), 4)


def oreiller(k, x, y, z, r_=0.0):
    c, s = math.cos(r_), math.sin(r_)
    tuyau(k, "Lin", [(x + t * c, y + t * s, z) for t in (-1.5, -1.2, 0, 1.2, 1.5)], [0.15, 0.5, 0.62, 0.5, 0.15], (0, 0, 1), 8)


def ecuelle(k, x, y, z=0.0, e=1.0, pleine=True):
    tour(k, "Etain", [(0.42 * e, z), (0.5 * e, z + 0.1), (0.8 * e, z + 0.34 * e), (0.95 * e, z + 0.52 * e), (0.95 * e, z + 0.58 * e), (0.84 * e, z + 0.56 * e),
                      (0.6 * e, z + 0.3 * e)], 14, (x, y, 0))
    if pleine:
        tour(k, "BoisClair", [(0.72 * e, z + 0.4 * e), (0.74 * e, z + 0.42 * e)], 14, (x, y, 0))
        k.tube("Bois", None, (x + 0.2 * e, y, z + 0.44 * e), (x + 1.5 * e, y + 0.5 * e, z + 0.95 * e), 0.1 * e, 0.08 * e, 5)


def tapis(k, x0, x1, y0, y1, fond="Rouge", bord="Or"):
    boite(k, fond, x0, x1, y0, y1, 0, 0.14)
    for d, w_ in ((0.8, 0.5), (2.2, 0.25)):
        for a, b, c, e in ((x0 + d, x1 - d, y0 + d, y0 + d + w_), (x0 + d, x1 - d, y1 - d - w_, y1 - d),
                           (x0 + d, x0 + d + w_, y0 + d, y1 - d), (x1 - d - w_, x1 - d, y0 + d, y1 - d)):
            boite(k, bord, a, b, c, e, 0.1, 0.2)


def chaise(k, x, y, rot, mat="Bois", tissu="Rouge", h=6.4):
    c, s = math.cos(rot), math.sin(rot)

    def b(m, u, v, z, a, d, e):
        k.box(m, None, (x + u * c - v * s, y + u * s + v * c, z), (a, d, e), rot)
    for u in (-0.9, 0.9):
        b(mat, u, -0.9, 1, 0.3, 0.3, 2)
        b(mat, u, 0.95, h / 2, 0.35, 0.35, h)
    b(mat, 0, 0, 2.0, 2.2, 2.2, 0.35)
    b(tissu, 0, -0.05, 2.3, 1.9, 1.8, 0.3)
    b(tissu, 0, 0.85, h * 0.62, 1.6, 0.25, h * 0.4)
    b(mat, 0, 0.95, h, 2.4, 0.4, 0.5)


def tonneau(k, x, y, r=1.7, h=4.4, z=0.0):
    tour(k, "BoisClair", [(r * 0.82, z), (r, z + h * 0.35), (r, z + h * 0.65), (r * 0.82, z + h)], 10, (x, y, 0))
    for q in (0.16, 0.38, 0.62, 0.84):
        rr = r * (0.9 if q in (0.16, 0.84) else 1.0) + 0.09
        tour(k, "Fer", [(rr, z + h * q - 0.16), (rr, z + h * q + 0.16)], 10, (x, y, 0))


def livre_ouvert(k, x, y, z, rot=0.0, e=1.0):
    c, s = math.cos(rot), math.sin(rot)
    for q in (-1, 1):
        k.box("Lin", None, (x + q * 0.7 * e * c, y + q * 0.7 * e * s, z + 0.15), (1.35 * e, 1.9 * e, 0.22), rot, Matrix.Rotation(-q * 0.14, 4, "Y"))
    k.box("Livres", None, (x, y, z + 0.03), (3.0 * e, 2.1 * e, 0.1), rot)


k = meuble("bancs")  # quatre rangs, regard vers +Y
for i in range(4):
    y = -11 + 7.6 * i
    boite(k, "Bois", -14, 14, y - 1.2, y + 1.2, 1.7, 2.1)
    k.box("Bois", None, (0, y - 1.4, 3.6), (28, 0.4, 3.4), 0, Matrix.Rotation(0.12, 4, "X"))
    boite(k, "Bois", -14.4, 14.4, y - 2.2, y - 1.3, 5.2, 5.6)
    boite(k, "BoisClair", -14, 14, y - 2.9, y - 1.6, 4.0, 4.25)
    for x in (-14, 0, 14):
        boite(k, "Bois", x - 0.5, x + 0.5, y - 2, y + 1.3, 0, 2)
    for x in (-14.3, 14.3):
        prisme(k, "Bois", [(y - 2.2, 0), (y + 1.5, 0), (y + 1.5, 3), (y - 0.4, 4), (y - 1, 6.6), (y - 2.4, 6.6)], x - 0.4, x + 0.4, "x")
        bille(k, "Or", (x, y - 1.7, 7), 0.6, 6)
    for x in (-10 + i * 1.5, 1 + i, 9 - i):
        boite(k, "Livres", x, x + 1.3, y - 2.8, y - 1.9, 4.25, 4.55)
    k.col((0, y - 0.6, 1.5), (29, 3.4, 3))

k = meuble("tapis_nef")
tapis(k, -10, 10, -40, 40)
for y in range(-35, 40, 10):  # losanges enchaînés, fleurons et frise de bord
    gros = (y + 35) % 20 == 0
    for i in range(4):
        a = i * math.pi / 2 + math.pi / 4
        k.box("Or", None, (2.5 * math.cos(a), y + 2.5 * math.sin(a), 0.15), (5.3, 0.4, 0.12), a + math.pi / 2)
    if gros:
        for i in range(8):
            a = math.tau * i / 8
            k.box("Or", None, (1.7 * math.cos(a), y + 1.7 * math.sin(a), 0.15), (1.9 if i % 2 == 0 else 1.2, 0.5, 0.12), a)
    else:
        k.box("Or", None, (0, y, 0.15), (2, 2, 0.12), math.pi / 4)
    for s in (-1, 1):
        k.box("Or", None, (s * 6.4, y + 5, 0.15), (1.3, 1.3, 0.12), math.pi / 4)
k = meuble("tapis_salon")
tapis(k, -17, 17, -12, 12)
for r_ in (8, 5):
    for i in range(12):
        a = math.tau * i / 12
        k.box("Or" if r_ == 8 else "Bleu", None, (r_ * 1.3 * math.cos(a), r_ * math.sin(a), 0.16), (2.2, 0.7, 0.1), a + 0.5)

k = meuble("candelabre")
tour(k, "Or", [(2.4, 0), (2.4, 0.5), (1.0, 1.4), (0.5, 2), (0.45, 5.5), (1.0, 6), (0.45, 6.6), (0.4, 11), (0.9, 11.6), (0.4, 12.4)], 8)
for i in range(6):
    a = math.tau * i / 6
    u, v = math.cos(a), math.sin(a)
    tuyau(k, "Or", [(0, 0, 9.5), (u * 1.8, v * 1.8, 9.2), (u * 3, v * 3, 10.4), (u * 3.1, v * 3.1, 11.8)], 0.22, (-v, u, 0), 4)
    tour(k, "Or", [(0.3, 11.7), (0.8, 12)], 6, (u * 3.1, v * 3.1, 0))
    cierge(k, u * 3.1, v * 3.1, 12, 2)
cierge(k, 0, 0, 12.4, 2.8, 0.36)
k.lumiere((0, 0, 16), (255, 200, 130), 46, 1.2)
k.col((0, 0, 4), (3, 3, 8))


def lustre(nom, R0, etages, chaine_h, portee):
    """Couronne de lumière ; origine sous la pièce, chaînes jusqu'à chaine_h."""
    k = meuble(nom)
    e = R0 / 10
    for n in range(etages):
        r_, z = R0 * (1 - 0.36 * n), 2 * e + n * 6 * e
        nb = max(6, round(16 * (1 - 0.3 * n)))
        tour(k, "Or", [(r_ + 0.3 * e, z), (r_ + 0.3 * e, z + 1.2 * e), (r_ - 0.3 * e, z + 1.2 * e), (r_ - 0.3 * e, z), (r_ + 0.29 * e, z)], 24)
        for i in range(nb):
            a = math.tau * i / nb
            x, y = r_ * math.cos(a), r_ * math.sin(a)
            tour(k, "Or", [(0.3 * e, z + 1.2 * e), (0.8 * e, z + 1.7 * e)], 6, (x, y, 0))
            k.tube("Lin", None, (x, y, z + 1.7 * e), (x, y, z + 3.4 * e), 0.35 * e, 0.3 * e, 5)
            flamme(k, x, y, z + 3.4 * e, 1.5 * e)
            if i % 2 == 0:
                bille(k, "Or", (x * 1.04, y * 1.04, z - 0.5 * e), 0.6 * e, 5)
        haut_ = z + (6 * e if n < etages - 1 else 11 * e)
        for i in range(6):
            a = math.tau * i / 6
            r2 = R0 * (1 - 0.36 * (n + 1)) if n < etages - 1 else 0.4 * e
            k.tube("Fer", None, (r_ * math.cos(a), r_ * math.sin(a), z + 1.2 * e), (r2 * math.cos(a), r2 * math.sin(a), haut_), 0.16 * e, 0.16 * e, 4)
    tour(k, "Or", [(0.2, 0.2 * e), (1.6 * e, 1.6 * e), (1.0 * e, 3.4 * e), (0.4 * e, 6 * e)], 8)
    k.tube("Fer", None, (0, 0, 4 * e), (0, 0, chaine_h), 0.25 * e, 0.25 * e, 5)
    k.lumiere((0, 0, 3 * e), (255, 188, 112), portee, 2.5 if nom != "lustre_cave" else 3.4)


lustre("lustre_1", 10, 2, 42, 60)
lustre("lustre_2", 16, 2, 92, 60)
lustre("lustre_nef", 30, 3, 272, 60)
lustre("lustre_cave", 7, 1, 22, 44)

k = meuble("porte_cierges")
for i in range(3):
    boite(k, "Fer", -6, 6, -2.6 + 1.8 * i, -1.4 + 1.8 * i, 3.6 + 1.4 * i, 3.9 + 1.4 * i)
    for j in range(9):
        h = 1.0 + ((i * 5 + j * 7) % 5) * 0.28
        k.tube("Lin", None, (-5.2 + 1.3 * j, -2 + 1.8 * i, 3.9 + 1.4 * i), (-5.2 + 1.3 * j, -2 + 1.8 * i, 3.9 + 1.4 * i + h), 0.28, 0.25, 5)
        if (i + 2 * j) % 5:
            flamme(k, -5.2 + 1.3 * j, -2 + 1.8 * i, 3.9 + 1.4 * i + h, 0.8)
for x in (-6, 6):
    for y in (-2.6, 2.4):
        boite(k, "Fer", x - 0.25, x + 0.25, y - 0.25, y + 0.25, 0, 7.4 if y > 0 else 4)
embleme(k, "Or", 0, 9.4, 2.2, 2.1, 2.5)
boite(k, "Fer", -6, 6, 2.1, 2.5, 7.0, 7.5)
k.col((0, 0, 3), (13, 6, 6))

k = meuble("autel")  # adossé vers +Y ; retable à trois volets
boite(k, "MarbreNoir", -13, 13, -8, 8, 0, 1)
boite(k, "Marbre", -9, 9, -3, 4, 1, 4.6)
boite(k, "MarbreNoir", -9.8, 9.8, -3.8, 4.4, 4.6, 5.2)
boite(k, "Rouge", -3, 3, -4, 4.45, 5.2, 5.35)
boite(k, "Rouge", -3, 3, -4.0, -3.85, 2.4, 5.3)
embleme(k, "Or", 0, 3, 1.5, -3.4, -2.9)
for c, w_, h in ((-8, 6.6, 15), (0, 9, 21), (8, 6.6, 15)):
    pan(k, "Or", c - w_ / 2, c + w_ / 2, 6, 6 + h, 5, 7, (c, w_ - 1.6, 7, 6 + h * 0.6, 6 + h * 0.86), 4)
    prisme(k, "Bleu" if c else "Rouge", baie(c, w_ - 1.6, 7, 6 + h * 0.6, 6 + h * 0.86, 4), 5.9, 6.3)
    silhouette(k, "Lin", c, 7.4, h * 0.6, 5.5, 5.95, 0, "Lin")
    prisme(k, "Or", cercle(c, 7.4 + h * 0.6 * 0.89, h * 0.09, 10), 5.7, 5.92)
    pinacle(k, "Or", c - w_ / 2, 6, 6 + h * 0.9, 0.45, 5)
    pinacle(k, "Or", c + w_ / 2, 6, 6 + h * 0.9, 0.45, 5)
    prisme(k, "Or", [(c - w_ / 2, 6 + h), (c + w_ / 2, 6 + h), (c, 6 + h + w_ * 0.7)], 5.4, 6.6)
for x in (-7.4, -5.4, 5.4, 7.4):
    tour(k, "Or", [(0.6, 5.2), (0.25, 5.8), (0.25, 7), (0.5, 7.3)], 6, (x, 2.6, 0))
    cierge(k, x, 2.6, 7.3, 2.2)
k.col((0, 1, 3), (20, 8, 6))
k.col((0, 6, 10), (24, 3, 20))

k = bat.kits["abside_voute"]  # le maître-autel fait corps avec la voûte de l'abside : enclume monumentale sous un ciborium
for i in range(3):
    boite(k, "Marbre" if i % 2 else "MarbreNoir", -40 + 4 * i, 40 - 4 * i, -28 + 4 * i, 28 - 4 * i, i, i + 1)
    k.col((0, 0, i + 0.5), (80 - 8 * i, 56 - 8 * i, 1))
prisme(k, "MarbreNoir", [(x * 1.25, 3 + z * 1.05) for x, z in ((-9, 0), (9, 0), (9, 2), (5, 3.5), (4.4, 6), (9, 7.6), (9, 10), (-8, 10), (-15, 9), (-6, 7), (-4.4, 6), (-5, 3.5), (-9, 2))], -5, 5)
tour(k, "Or", [(1.5, 13.5), (4, 14.4), (4.6, 16), (4.2, 16)], 10)
flamme(k, 0, 0, 15.8, 10.5, "Braise")
for sx in (-1, 1):
    for sy in (-1, 1):
        x, y = sx * 24, sy * 14
        tour(k, "MarbreNoir", [(3.4, 3), (3.4, 5), (2.2, 6.4), (1.9, 7), (1.7, 44)], 10, (x, y, 0))
        tour(k, "Or", [(1.8, 43), (2.2, 45), (3.6, 48), (3.8, 49)], 8, (x, y, 0))
        for i in range(10):
            a = i * 0.9
            bille(k, "Or", (x + 1.9 * math.cos(a), y + 1.9 * math.sin(a), 9 + 3.4 * i), 0.7, 5)
        pinacle(k, "Or", x, y, 58, 1.6, 22, False)
        k.col((x, y, 13), (6, 6, 20))
        tour(k, "Or", [(1.6, 3), (0.5, 4), (0.5, 9), (1.3, 10)], 8, (sx * 13, sy * 8, 0))
        cierge(k, sx * 13, sy * 8, 10, 4, 0.6)
for s in (-1, 1):
    pan(k, "Marbre", -26, 26, 46, 58, s * 14 - 1, s * 14 + 1, (0, 44, 46, 46.1, 55), 5)
    prisme(k, "Marbre", [(-26, 58), (26, 58), (0, 76)], s * 14 - 0.9, s * 14 + 0.9)
    balayer(k, "Or", [(-27, 58), (0, 77.5), (27, 58)], 1.4, s * 14 - 1.6, s * 14 + 1.6)
    embleme(k, "Or", 0, 65, 5, s * 14 - 1.5, s * 14 + 1.5)
    boite(k, "Marbre", s * 24 - 1, s * 24 + 1, -14, 14, 49, 58)
prisme(k, "Marbre", [(-24, 57), (24, 57), (0, 75)], -14, 14)
tour(k, "Or", [(4, 74), (4, 82), (5, 83), (0.3, 100)], 8)
k.lumiere((0, 0, 24), (255, 150, 70), 60, 2.4)
k.col((0, 0, 8), (30, 10, 12))

k = meuble("stalles")  # huit places sur deux rangs, dos vers +Y
for q, (y, z) in enumerate(((-5, 0.0), (3, 2.0))):
    if z:
        boite(k, "Bois", -20, 20, -1.4, 8, 0, z)
    for i in range(8):
        x = -17.5 + 5 * i
        boite(k, "Rouge", x - 1.8, x + 1.8, y - 0.8, y + 1.4, z + 1.9, z + 2.3)
        boite(k, "Bois", x - 1.9, x + 1.9, y + 1.4, y + 1.8, z + 0.2, z + 5.4)
    for i in range(9):
        x = -20 + 5 * i
        prisme(k, "Bois", [(y - 1.4, z), (y + 1.8, z), (y + 1.8, z + 5.4), (y, z + 4.2), (y - 1.4, z + 3.4)], x - 0.25, x + 0.25, "x")
        if q == 0 and i in (0, 8):
            bille(k, "Or", (x, y - 1.2, z + 4), 0.6, 6)
    boite(k, "Bois", -20, 20, y - 3.4, y - 2.9, z, z + 3.6)
    k.box("BoisClair", None, (0, y - 3.2, z + 3.8), (40, 2, 0.25), 0, Matrix.Rotation(0.3, 4, "X"))
boite(k, "Bois", -20, 20, 6, 7, 2, 21)
for i in range(8):  # dais ajouré
    x = -17.5 + 5 * i
    balayer(k, "BoisClair", baie(x, 4.2, 8, 14, 17.4, 4), 0.5, 5.4, 6.1)
    embleme(k, "Or", x, 11, 1.2, 5.5, 6)
    prisme(k, "Bois", [(x - 2.5, 21), (x + 2.5, 21), (x, 26)], 2, 7)
    pinacle(k, "Bois", x + 2.5, 2.6, 19, 0.35, 8, False)
boite(k, "Bois", -20, 20, 1.6, 7, 19, 21)
boite(k, "Or", -20, 20, 1.4, 1.7, 19.5, 20.3)
for i in range(8):  # dos : panneaux à arcatures, visibles quand les stalles sont en cercle
    x = -17.5 + 5 * i
    balayer(k, "BoisClair", baie(x, 3.8, 10.5, 15, 18, 4), 0.45, 6.9, 7.5, True)
    balayer(k, "BoisClair", [(x - 1.9, 3), (x + 1.9, 3), (x + 1.9, 9), (x - 1.9, 9)], 0.4, 6.9, 7.45, True)
    embleme(k, "Or", x, 13.6, 1.3, 6.9, 7.5)
    prisme(k, "Or", [(x, 4), (x + 1.1, 6), (x, 8), (x - 1.1, 6)], 6.9, 7.4)
boite(k, "BoisClair", -20, 20, 6.9, 7.8, 0, 1.6)
boite(k, "Or", -20, 20, 6.9, 7.4, 19.5, 20.3)
k.col((0, 4.5, 10), (40, 6, 20))
k.col((0, -8.3, 2), (40, 1, 4))

k = meuble("jube")  # clôture du chœur, 128 de large, passage de 26
for s in (-1, 1):
    for i in range(3):
        c = s * (21.5 + 17 * i)
        pan(k, "PierreClaire", c - 8.5, c + 8.5, 0, 34, -2, 2, (c, 11, 8, 18, 27), 5)
        balayer(k, "PierreClaire", baie(c, 12, 8, 18, 28, 5), 1.2, -3, 3)
        remplage(k, "PierreClaire", c, 11, 8, 18, 26.6, 2, 0.8, 1)
        balayer(k, "Or", cercle(c, 4.2, 2.4, 10), 0.5, -2.4, 2.4, True)
        for y in (-3.6, 3.6):
            tour(k, "PierreClaire", [(0.6, 20), (1.8, 23), (1.8, 24)], 6, (s * (13 + 17 * i), y, 0))
            statue(k, 11, ("marteau", "flamme", "livre")[i], 24, "Marbre", "Or", s * (13 + 17 * i), y, 4)
    k.col((s * 38.5, 0, 17), (51, 4, 34))
    boite(k, "PierreClaire", min(s * 13, s * 64), max(s * 13, s * 64), -4, 4, 34, 36)
pan(k, "PierreClaire", -13, 13, 34, 46, -2.4, 2.4, (0, 24, 34, 34.1, 44), 6)
boite(k, "PierreClaire", -64, 64, -4.4, 4.4, 46 - 10, 38)
balayer(k, "PierreClaire", accolade(0, 34, 38, 62, 7), 1.8, -3, 3)
garde_corps(k, "PierreClaire", -64, -16, 0, 38, 4.6, 4)
garde_corps(k, "PierreClaire", 16, 64, 0, 38, 4.6, 4)
embleme(k, "Or", 0, 68, 6, -0.8, 0.8)

k = meuble("orgue")  # buffet de 64 de large, façade vers -Y
for c, w_, h in ((-24, 16, 96), (0, 20, 72), (24, 16, 96)):
    boite(k, "Bois", c - w_ / 2, c + w_ / 2, 0, 12, 0, h * 0.3)
    boite(k, "Bois", c - w_ / 2, c + w_ / 2, 7, 12, h * 0.3, h + 4)
    for s in (-1, 1):
        boite(k, "Bois", c + s * w_ / 2 - 0.8, c + s * w_ / 2 + 0.8, 0, 12, 0, h + 4)
        pinacle(k, "Bois", c + s * w_ / 2, 1, h + 4, 1, 22)
    n = int(w_ / 2)
    for i in range(n):
        x = c - w_ / 2 + 1.8 + i * (w_ - 3.6) / (n - 1)
        hh = h * (0.64 - 0.3 * abs(i - (n - 1) / 2) / n)
        tour(k, "Etain", [(0.15, h * 0.3), (0.85, h * 0.3 + 4), (0.85, h * 0.3 + hh)], 7, (x, 3 - 1.6 * math.cos((x - c) / w_ * math.pi), 0))
        k.box("MarbreNoir", None, (x, 3 - 1.6 * math.cos((x - c) / w_ * math.pi) - 0.85, h * 0.3 + 5), (0.9, 0.2, 1))
    boite(k, "Or", c - w_ / 2 - 0.4, c + w_ / 2 + 0.4, -0.6, 12, h * 0.3 - 1, h * 0.3)
    balayer(k, "Or", accolade(c, w_, h * 0.86, h + 16, 6), 1.2, -0.6, 1)
    balayer(k, "Or", arc(c, w_ - 1, h * 0.78, h * 0.78 + w_ * 0.55, 5), 1, 0, 1.2)
    embleme(k, "Or", c, h * 0.16, w_ * 0.28, -0.6, 0)
for c in (-13, 13):
    boite(k, "Bois", c - 3, c + 3, 2, 12, 0, 44)
    for i in range(4):
        tour(k, "Etain", [(0.1, 20), (0.6, 22), (0.6, 36 + i * 1.5)], 6, (c - 2.1 + 1.4 * i, 1.4, 0))
statue(k, 16, "flamme", 78, "Or", "Or", 0, 5, 5)
k.col((0, 6, 20), (64, 12, 40))
k = meuble("console_orgue")
boite(k, "Bois", -5, 5, 0, 5, 0, 6.4)
for i in range(3):
    boite(k, "Marbre", -4, 4, -1.6 + i * 0.8, -0.4 + i * 0.8, 3.4 + i * 0.7, 3.8 + i * 0.7)
    for j in range(18):
        if j % 7 not in (2, 6):
            boite(k, "MarbreNoir", -3.8 + j * 0.43, -3.6 + j * 0.43, -1.0 + i * 0.8, -0.4 + i * 0.8, 3.8 + i * 0.7, 3.95 + i * 0.7)
k.box("Lin", None, (0, 1.4, 7.4), (6, 0.2, 2.6), 0, Matrix.Rotation(-0.25, 4, "X"))
boite(k, "Bois", -4, 4, -6, -3.6, 1.8, 2.2)
for x in (-3.6, 3.6):
    boite(k, "Bois", x - 0.3, x + 0.3, -5.6, -4, 0, 1.8)
for x in (-4.4, 4.4):
    tour(k, "Or", [(0.6, 6.4), (0.25, 7), (0.25, 8.4), (0.5, 8.7)], 6, (x, 2, 0))
    cierge(k, x, 2, 8.7, 1.8)
k.lumiere((0, -2, 11), (255, 200, 130), 36, 1.0)
k.col((0, 2, 3), (10, 6, 6))

k = meuble("chaire")
tour(k, "Bois", [(2.6, 0), (2.6, 1), (1.4, 2), (1.2, 6), (3.6, 9), (4.8, 10), (4.8, 15), (5.2, 15.4), (4.4, 15.4), (4.3, 10.4)], 8, a0=math.pi / 8)
for i in range(8):
    a = math.tau * i / 8
    k.box("Or", None, (4.55 * math.cos(a), 4.55 * math.sin(a), 12.6), (0.3, 1.8, 3), a)
boite(k, "Bois", -1, 1, 3.6, 5, 0, 30)
tour(k, "Bois", [(5.6, 24), (6, 25), (5.4, 26), (2.4, 30), (1.4, 36), (0.2, 44)], 8, a0=math.pi / 8)
tour(k, "Or", [(6.2, 24.6), (6.2, 25.2)], 8, a0=math.pi / 8)
bille(k, "Or", (0, 0, 44.6), 0.9, 6)
for i in range(10):
    boite(k, "Bois", 4.4 + 1.5 * (9 - i), 6 + 1.5 * (9 - i), -1.8, 1.8, i, i + 0.5 + 0.5)
    boite(k, "Bois", 5, 5.3, -1.8, -1.5, i, i + 0.2) if i == 0 else None
for s in (-1, 1):
    k.box("Bois", None, (12, s * 1.9, 8.6), (18, 0.3, 0.5), 0, Matrix.Rotation(math.atan2(10, 15), 4, "Y"))
    for i in range(6):
        boite(k, "Bois", 6 + 2.6 * i, 6.3 + 2.6 * i, s * 1.9 - 0.15, s * 1.9 + 0.15, 10 - 1.72 * i - 1.4, 12.4 - 1.72 * i)
livre_ouvert(k, 0, -4.6, 15.8, 0, 1.0)
k.col((0, 0, 8), (9, 9, 16))
k.col_rampe((19.5, 0, 0), (4.4, 0, 10), 3.4)

k = meuble("confessionnal")
boite(k, "Bois", -10, 10, 2, 4, 0, 15)
for x in (-10, -3.4, 3.4, 10):
    boite(k, "Bois", x - 0.4, x + 0.4, -4, 3, 0, 15)
    pinacle(k, "Bois", x, -3.6, 15, 0.5, 6, False)
boite(k, "Bois", -10.6, 10.6, -4.6, 4, 15, 16.4)
for c, w_ in ((-6.7, 5.6), (0, 6), (6.7, 5.6)):
    balayer(k, "BoisClair", baie(c, w_, 0.4, 9, 13.4, 5), 0.6, -4.4, -3.6)
    for i in range(5):  # rideau à plis
        boite(k, "Rouge", c - w_ / 2 + 0.3 + i * (w_ * 0.12), c - w_ / 2 + 0.3 + i * w_ * 0.12 + 0.5, -3.4 - 0.2 * (i % 2), -3, 0.8, 12)
    boite(k, "Bois", c - w_ / 2, c + w_ / 2, 0, 2, 1.8, 2.2)
prisme(k, "Bois", [(-10, 16.4), (10, 16.4), (0, 23)], -4, -2.6)
embleme(k, "Or", 0, 18.6, 1.7, -4.4, -4)
boite(k, "Or", -10.8, 10.8, -4.8, -4.5, 15.4, 16)
k.col((0, 0, 8), (21, 8, 16))

for nom, attr, m in (("statue_marteau", "marteau", "Bronze"), ("statue_flamme", "flamme", "Marbre"), ("statue_livre", "livre", "PierreClaire"), ("statue_epee", "epee", "MarbreNoir")):
    k = meuble(nom)
    socle(k, "MarbreNoir", 8, 8, 6)
    embleme(k, "Or", 0, 3.2, 1.8, -4.3, -3.9)
    statue(k, 17, attr, 6, m, "Or", 0, 0, 9)
    k.col((0, 0, 9), (9, 9, 18))

for nom, attr, m in (("statue_console", "epee", "PierreClaire"), ("statue_console_b", "leve", "Bronze")):
    k = meuble(nom)  # figure adossée aux piles de la nef, sous un dais ; origine au pied de la pile
    tour(k, "PierreClaire", [(0.8, 30), (2, 35), (4.6, 39), (5, 41), (5, 42)], 8, (0, -2, 0))
    statue(k, 27, attr, 42, m, "Or", 0, -2, 9)
    tour(k, "PierreClaire", [(4.4, 72), (5, 74), (4.2, 78), (3, 79), (2, 88), (0.2, 98)], 6, (0, -2, 0))
    for i in range(6):
        a = math.tau * i / 6
        pinacle(k, "PierreClaire", 4.3 * math.cos(a), -2 + 4.3 * math.sin(a), 71, 0.5, 14, False)
    balayer(k, "Or", cercle(0, 67.4, 3, 16), 0.45, 0.2, 0.8, True)

k = meuble("colosse")  # le Premier Forgeron, 110 de haut
socle(k, "MarbreNoir", 40, 32, 16)
for y in (-16.4, 16.4):
    cadre(k, "Or", -16, 16, 4.4, 12.6, y - 0.3, y + 0.3, 0.7)
texte(k, "Or", "LE PREMIER FORGERON", 2.6, 0, -16.2, 7.6, 0.2)
statue(k, 94, "marteau", 16, "Bronze", "Or", 0, 0, 14)
for s in (-1, 1):
    tour(k, "Bronze", [(2.4, 16), (0.9, 18), (0.9, 24), (4, 27), (4.2, 28)], 8, (s * 15.4, -10.6, 0))
    flamme(k, s * 15.4, -10.6, 27.8, 10, "Braise")
k.lumiere((0, -20, 34), (255, 156, 80), 60, 2)
k.col((0, 0, 14), (42, 34, 28))

def gisant(k, z):
    """Gisant drapé : sections elliptiques, plis, mains jointes, coussin."""
    bm = k.bm("Marbre")
    rangs = []
    for y, l, h in ((-8.2, 0.9, 1.0), (-7.6, 1.5, 2.1), (-6.6, 1.3, 1.5), (-4, 1.6, 1.3), (-1, 1.75, 1.5), (1.6, 1.9, 1.8), (3.4, 2.1, 1.7), (4.4, 1.2, 1.1), (4.9, 0.6, 0.9)):
        n_ = 14
        rangs.append([bm.verts.new((l * math.cos(math.pi * i / n_) * (1 + 0.06 * (i % 2)), y, z + h * math.sin(math.pi * i / n_) * (1 + 0.08 * (i % 2)))) for i in range(n_ + 1)])
    for a, b in zip(rangs, rangs[1:]):
        for i in range(14):
            bm.faces.new((a[i], a[i + 1], b[i + 1], b[i])).normal_update()
    faces_ = [f for q in rangs for v_ in q for f in v_.link_faces]
    bmesh.ops.recalc_face_normals(bm, faces=list(set(faces_)))
    haut_ = max(set(faces_), key=lambda f: f.calc_center_median().z)
    haut_.normal_update()
    if haut_.normal.z < 0:
        bmesh.ops.reverse_faces(bm, faces=list(set(faces_)))
    bille(k, "Marbre", (0, 6, z + 1.1), 1.15, 10, 1.1)
    tour(k, "Marbre", [(1.0, z + 0.1), (2.4, z + 0.4), (2.4, z + 0.9), (1.2, z + 1.1)], 10, (0, 6.1, 0), 1.2, 0.8)
    for s in (-1, 1):
        tuyau(k, "Marbre", [(s * 2.0, 3.2, z + 1.0), (s * 1.9, 1.2, z + 1.6), (s * 0.5, 1.9, z + 2.4), (s * 0.12, 3, z + 3)], [0.65, 0.6, 0.45, 0.2], (0, 0, 1), 7)
    for i in range(6):
        k.tube("Or", None, (0, -5.6 + i, z + 1.55 + 0.05 * i), (0, -4.8 + i, z + 1.6 + 0.05 * i), 0.3, 0.12, 5)
    tour(k, "Or", [(0.95, z + 1.9), (1.1, z + 2.1), (0.95, z + 2.3)], 10, (0, 6.2, 0))


k = meuble("tombeau")
socle(k, "MarbreNoir", 9, 18, 5)
for s in (-1, 1):
    for i in range(5):
        y = -7 + 3.5 * i
        for zz in (0, 1):
            k.box("Or" if zz else "Marbre", None, (s * 4.6, y, 2.6), (0.5 - 0.2 * zz, 2.4 - zz, 2.6 - zz))
gisant(k, 5)
k.col((0, 0, 3), (10, 19, 6))

k = meuble("tombeau_dais")
for i in range(2):
    boite(k, "MarbreNoir", -13 + i, 13 - i, -15 + i, 15 - i, i, i + 1)
socle(k, "MarbreNoir", 9, 18, 7)
gisant(k, 7)
for sx in (-1, 1):
    for sy in (-1, 1):
        x, y = sx * 10, sy * 12
        tour(k, "PierreClaire", [(1.8, 2), (1.8, 3.4), (1.1, 4.6), (1.1, 24), (2, 26.4)], 8, (x, y, 0))
        pinacle(k, "PierreClaire", x, y, 26, 1.4, 18)
        k.col((x, y, 10), (4, 4, 20))
    pan(k, "PierreClaire", -10, 10, 26, 36, sx * 12 - 0.8, sx * 12 + 0.8, (0, 17, 26, 26.1, 34.6), 5)
    prisme(k, "PierreClaire", [(-11, 36), (11, 36), (0, 46)], sx * 12 - 0.8, sx * 12 + 0.8)
    embleme(k, "Or", 0, 39.4, 2.6, sx * 12 - 1.2, sx * 12 + 1.2)
    boite(k, "PierreClaire", sx * 10 - 0.8, sx * 10 + 0.8, -12, 12, 33, 36)
prisme(k, "PierreClaire", [(-10, 35.6), (10, 35.6), (0, 45)], -12, 12)
k.col((0, 0, 4), (10, 19, 8))

for nom, t in (("banniere_a", "Rouge"), ("banniere_b", "Bleu")):
    k = meuble(nom)  # pend sous z = 0, face à ±Y
    prisme(k, t, [(-7, 0), (7, 0), (7, -40), (0, -46), (-7, -40)], -0.2, 0.2)
    cadre(k, "Or", -6, 6, -38, -1.4, -0.35, 0.35, 0.5)
    embleme(k, "Or", 0, -14, 4.8, -0.5, 0.5)
    for z in (-24, -28, -32):
        prisme(k, "Or", [(-3, z), (0, z - 2), (3, z), (0, z + 2)], -0.4, 0.4)
    k.tube("Bronze", None, (-8.4, 0, 0.3), (8.4, 0, 0.3), 0.45, 0.45, 6)
    for s in (-1, 1):
        bille(k, "Bronze", (s * 8.8, 0, 0.3), 0.9, 6)
        k.tube("Bronze", None, (s * 7, 0, 0.4), (0, 0, 7), 0.15, 0.15, 4)

k = meuble("fonts")  # baptistère : cuve octogonale et couvercle suspendu
for i in range(3):
    tour(k, "MarbreNoir" if i % 2 else "Marbre", [(27 - 3.4 * i, i), (27 - 3.4 * i, i + 1)], 8, a0=math.pi / 8)
    k.col((0, 0, i + 0.5), (46 - 6 * i, 46 - 6 * i, 1))
tour(k, "Marbre", [(11, 3), (11, 4), (9, 5), (10, 8), (12.6, 9.4), (12.6, 10.4), (10.6, 10.4), (10, 8.4)], 8, a0=math.pi / 8)
tour(k, "Eau", [(10.5, 9.2), (10.5, 9.5)], 8, a0=math.pi / 8)
for i in range(8):
    a = math.tau * i / 8
    embleme_x = (10.2 * math.cos(a), 10.2 * math.sin(a), 6.8)
    k.box("Or", None, embleme_x, (1.2, 4, 2.2), a)
tour(k, "Or", [(10, 34), (10.6, 35), (10.4, 37), (7, 40), (4, 48), (2.4, 56), (0.6, 66)], 8, a0=math.pi / 8)
for i in range(8):
    a = math.tau * i / 8 + math.pi / 8
    pinacle(k, "Or", 10.2 * math.cos(a), 10.2 * math.sin(a), 35, 0.8, 13, False)
k.tube("Fer", None, (0, 0, 65), (0, 0, 150), 0.4, 0.4, 5)
k.lumiere((0, 0, 30), (190, 220, 255), 50, 1.2)
k.col((0, 0, 6), (23, 23, 9))

k = meuble("vasque")  # fontaine d'intérieur
tour(k, "Marbre", [(11, 0), (11, 0.8), (10, 1), (10, 3), (10.8, 3.4), (10.8, 4), (9.4, 4), (9.2, 1.2)], 12)
tour(k, "Eau", [(9.4, 2.9), (9.4, 3.1)], 12)
tour(k, "Marbre", [(2.4, 1), (1.4, 3), (1.2, 7), (2, 8), (5.6, 9.6), (6, 10.2), (5.2, 10.2), (1, 9.4)], 12)
tour(k, "Eau", [(5.2, 9.9), (5.2, 10)], 12)
tour(k, "Bronze", [(0.9, 9.6), (0.6, 13), (1.4, 14), (2.4, 15), (2.0, 15), (0.3, 15.6), (0.2, 17)], 8)
for i in range(6):
    a = math.tau * i / 6
    u, v = math.cos(a), math.sin(a)
    tuyau(k, "Eau", [(u * 2, v * 2, 15), (u * 3.4, v * 3.4, 14.4), (u * 4.4, v * 4.4, 12.4), (u * 4.8, v * 4.8, 10)], 0.16, (-v, u, 0), 4)
    tuyau(k, "Eau", [(u * 5.8, v * 5.8, 10), (u * 7, v * 7, 8.6), (u * 7.6, v * 7.6, 3)], 0.2, (-v, u, 0), 4)
k.col((0, 0, 2.5), (18, 18, 5))

k = meuble("fontaine")  # grande fontaine de cour
tour(k, "Pierre", [(32, 0), (32, 1), (30, 1.2), (30, 4), (31.4, 4.6), (31.4, 5.4), (28, 5.4), (27.6, 1)], 16)
tour(k, "Eau", [(28, 3.6), (28, 3.8)], 16)
tour(k, "PierreClaire", [(8, 1), (6, 4), (5, 13), (8, 15), (16, 18), (17, 19), (15, 19), (4, 17)], 16)
tour(k, "Eau", [(15, 18.4), (15, 18.6)], 16)
tour(k, "PierreClaire", [(3.4, 17), (2.4, 20), (2.2, 26), (4, 28), (8, 30), (8.4, 30.8), (7, 30.8), (2, 29)], 12)
statue(k, 22, "flamme", 30, "Bronze", "Or", 0, 0, 8)
for i in range(8):
    a = math.tau * i / 8
    u, v = math.cos(a), math.sin(a)
    tour(k, "Bronze", [(1.6, 5.4), (1.0, 7), (1.6, 9), (0.4, 10.4)], 6, (u * 29.6, v * 29.6, 0))
    tuyau(k, "Eau", [(u * 28.6, v * 28.6, 9), (u * 24, v * 24, 11.4), (u * 20, v * 20, 9), (u * 18.4, v * 18.4, 4)], 0.3, (-v, u, 0), 4)
    tuyau(k, "Eau", [(u * 16.6, v * 16.6, 18.8), (u * 19, v * 19, 16), (u * 20, v * 20, 4)], 0.35, (-v, u, 0), 4)
k.col((0, 0, 3), (52, 52, 6))
k.col((0, 0, 10), (14, 14, 20))

k = meuble("arbre")
rnd = random.Random("arbre")
tuyau(k, "Bois", [(0, 0, -0.5), (0.4, 0, 6), (-0.3, 0, 13), (0.6, 0, 20)], [2.2, 1.5, 1.2, 0.8], (0, 1, 0), 7)
for i in range(6):
    a = math.tau * i / 6 + 0.3
    p = Vector((math.cos(a) * 9, math.sin(a) * 9, 22 + 3 * (i % 2)))
    k.tube("Bois", None, (0, 0, 12 + i % 3), p, 0.8, 0.3, 5)
    k.blob("Feuillage", None, p + Vector((0, 0, 2)), 6.6, 0.8, 0.22, 2, i)
k.blob("Feuillage", None, (0, 0, 31), 9, 0.85, 0.22, 2, 9)
k.col((0, 0, 7), (3.4, 3.4, 14))
k = meuble("cypres")
tour(k, "Bois", [(1, 0), (0.8, 4)], 6)
tour(k, "Feuillage", [(1.4, 3), (4.2, 8), (4.6, 14), (3.6, 24), (2, 34), (0, 44)], 9, plis=0.16)
tour(k, "PierreClaire", [(5, 0), (5, 2), (4.4, 2), (4.3, 0.8)], 8)
k.col((0, 0, 6), (8, 8, 12))
k = meuble("parterre")  # carré de jardin de 30 x 30
rnd = random.Random("parterre")
for a, b, c, d in ((-15, 15, -15, -13), (-15, 15, 13, 15), (-15, -13, -13, 13), (13, 15, -13, 13)):
    boite(k, "Feuillage", a, b, c, d, 0, 3.4)
    k.col(((a + b) / 2, (c + d) / 2, 2), (b - a, d - c, 4))
boite(k, "Bois", -13, 13, -13, 13, 0, 0.7)
for i in range(70):
    x, y = rnd.uniform(-12, 12), rnd.uniform(-12, 12)
    if math.hypot(x, y) < 3.4:
        continue
    h = rnd.uniform(1.2, 2.6)
    k.tube("Feuillage", None, (x, y, 0.5), (x, y, h), 0.6, 0.12, 4)
    m = ("Rouge", "Or")[int((x + 13) // 8.8) % 2]
    tour(k, m, [(0.1, h - 0.1), (0.75, h + 0.4), (0.2, h + 0.7)], 5, (x, y, 0))
tour(k, "PierreClaire", [(3, 0), (3, 1.4), (1.6, 2), (1.2, 5), (3.4, 7), (3.6, 8), (2.8, 8), (2.4, 7)], 8)
plante(k, 0, 0, 7.8, 1.6, 17)

k = meuble("banc_pierre")
for s in (-1, 1):
    prisme(k, "PierreClaire", [(-1.6, 0), (1.6, 0), (1, 1), (1.4, 1.9), (-1.4, 1.9), (-1, 1)], s * 5 - 0.7, s * 5 + 0.7, "x")
boite(k, "PierreClaire", -7.4, 7.4, -1.9, 1.9, 1.9, 2.5)
for s in (-1, 1):
    tour(k, "Bronze", [(1.7, 0), (2, 1), (1.4, 3), (2.2, 5), (1.8, 5)], 8, (s * 10.4, 0, 0))
    plante(k, s * 10.4, 0, 4.9, 1.35, 15, s)
k.col((0, 0, 1.2), (15, 3.8, 2.5))

k = meuble("vitrine")  # reliquaire sous verre
boite(k, "Bois", -5, 5, -3, 3, 0, 3.4)
boite(k, "Or", -5.3, 5.3, -3.3, 3.3, 3.4, 3.9)
boite(k, "Verre", -4.6, 4.6, -2.6, 2.6, 3.95, 9)
for sx in (-1, 1):
    for sy in (-1, 1):
        boite(k, "Or", sx * 4.7 - 0.2, sx * 4.7 + 0.2, sy * 2.7 - 0.2, sy * 2.7 + 0.2, 3.9, 9.4)
boite(k, "Or", -5, 5, -3, 3, 9, 9.5)
prisme(k, "Or", [(-5, 9.5), (5, 9.5), (0, 12)], -2.8, 2.8)
boite(k, "Rouge", -4, 4, -2, 2, 3.9, 4.6)
k.box("Bronze", None, (0, 0, 6.6), (5, 0.8, 0.5), 0.2)
k.box("Bronze", None, (2, 0.4, 6.6), (1.6, 1.8, 1.4), 0.2)
tour(k, "Or", [(0.8, 4.6), (0.3, 5), (0.3, 6.2)], 6, (-1.6, 0, 0))
k.col((0, 0, 5), (10.6, 6.6, 10))

k = meuble("globe")
tour(k, "Bois", [(5, 0), (5, 0.7), (1.4, 1.6), (0.8, 5)], 8)
bille(k, "Bleu", (0, 0, 11), 5.4, 14)
rnd = random.Random("continents")
for i in range(9):
    a, b = rnd.uniform(0, 6.28), rnd.uniform(-0.9, 0.9)
    k.box("BoisClair", None, (4.9 * math.cos(a) * math.cos(b), 4.9 * math.sin(a) * math.cos(b), 11 + 4.9 * math.sin(b)), (1.2, rnd.uniform(2, 4), rnd.uniform(1.6, 3)), a)
for ref, u, v in (((0, 1, 0), (1, 0, 0), (0, 0, 1)), ((0, 0, 1), (1, 0, 0), (0, 1, 0))):
    pts = [Vector((0, 0, 11)) + (Vector(u) * math.cos(t) + Vector(v) * math.sin(t)) * 6.4 for t in (math.tau * i / 20 for i in range(21))]
    tuyau(k, "Or", pts, 0.3, ref, 4)
k.col((0, 0, 8), (10, 10, 16))


def couvert(k, x, y, s):
    tour(k, "Etain", [(0.6, 0), (0.85, 0.12)], 7, (x, y - s * 1.1, 3.72))
    tour(k, "Bronze", [(0.28, 0), (0.34, 0.8)], 6, (x + 1.1, y - s * 1.5, 3.72))


k = meuble("table_refectoire")  # deux tablées de dix
rnd = random.Random("refectoire")
for y in (-7, 7):
    boite(k, "Bois", -13.4, 13.4, y - 2.4, y + 2.4, 3.2, 3.7)
    for x in (-10, 10):
        prisme(k, "Bois", [(y - 2, 0), (y + 2, 0), (y + 0.8, 1.6), (y + 1.6, 3.2), (y - 1.6, 3.2), (y - 0.8, 1.6)], x - 0.4, x + 0.4, "x")
    boite(k, "Lin", -13.6, 13.6, y - 0.9, y + 0.9, 3.7, 3.76)
    for s in (-1, 1):
        boite(k, "Bois", -13, 13, y + s * 4.4 - 0.9, y + s * 4.4 + 0.9, 1.7, 2.1)
        for x in (-10, 0, 10):
            boite(k, "Bois", x - 0.4, x + 0.4, y + s * 4.4 - 0.7, y + s * 4.4 + 0.7, 0, 1.7)
        for i in range(6):
            couvert(k, -11.6 + 4.4 * i, y + s * 0.6, -s)
    for x in (-9, 0, 9):
        g = rnd.randrange(3)
        if g == 0:
            tour(k, "Bronze", [(0.7, 0), (1, 0.8), (0.5, 1.8), (0.6, 2.2)], 7, (x, y, 3.75))
        elif g == 1:
            tour(k, "BoisClair", [(0.9, 0), (1.3, 0.5), (0.9, 1), (0, 1.2)], 7, (x, y, 3.75), 1.5)
        else:
            tour(k, "Bronze", [(1.3, 0), (1.6, 0.5)], 8, (x, y, 3.75))
            for q in range(5):
                bille(k, "Rouge", (x + 0.7 * math.cos(q * 1.26), y + 0.7 * math.sin(q * 1.26), 4.6), 0.45, 5)
    k.col((0, y, 1.85), (27, 5, 3.7))
    for s in (-1, 1):
        k.col((0, y + s * 4.4, 1), (26, 1.8, 2.1))

k = meuble("table_banquet")
tapis(k, -14, 14, -9, 9)
boite(k, "Bois", -13, 13, -3, 3, 3.1, 3.6)
boite(k, "Lin", -13.4, 13.4, -3.3, 3.3, 3.6, 3.7)
for s in (-1, 1):
    boite(k, "Lin", -13.4, 13.4, s * 3.35 - 0.05, s * 3.35 + 0.05, 1.8, 3.7)
    for i in range(6):
        chaise(k, -11 + 4.4 * i, s * 5.4, 0 if s > 0 else math.pi)
        couvert(k, -11.4 + 4.4 * i, s * 1.4, -s)
for x in (-10.6, 10.6):
    boite(k, "Bois", x - 0.6, x + 0.6, -2, 2, 0, 3.1)
tour(k, "Bronze", [(1.6, 0), (2.2, 0.4)], 10, (0, 0, 3.7), 1.5)
tour(k, "BoisClair", [(1.2, 0.3), (1.6, 1), (1.2, 1.8), (0, 2.2)], 8, (0, 0, 3.7), 1.5)
for x in (-7, 7):
    tour(k, "Or", [(0.9, 0), (0.3, 0.4), (0.3, 2.2), (0.9, 2.5)], 8, (x, 0, 3.7))
    for d in (-0.6, 0.6):
        k.tube("Lin", None, (x + d, 0, 6.2), (x + d, 0, 7.8), 0.2, 0.18, 5)
        flamme(k, x + d, 0, 7.8, 0.8)
k.col((0, 0, 1.8), (27, 7, 3.7))
for s in (-1, 1):
    k.col((0, s * 5.4, 1.2), (25, 2.4, 2.4))

k = meuble("cheminee")  # adossée vers +Y
for s in (-1, 1):
    boite(k, "PierreClaire", s * 11 - 2.4, s * 11 + 2.4, -5, 5, 0, 14)
    statue(k, 11, "marteau" if s > 0 else "flamme", 3, "Marbre", "Or", s * 11, -5.6, 6)
boite(k, "PierreClaire", -14.6, 14.6, -6, 5, 14, 17)
prisme(k, "PierreClaire", [(-12, 17), (12, 17), (7, 40), (-7, 40)], -3.6, 5)
boite(k, "PierreSombre", -9, 9, 3.4, 5, 0, 14)
boite(k, "PierreSombre", -9, 9, -4, 4, 0, 0.7)
embleme(k, "Or", 0, 26, 5, -4.3, -3.6)
for i in range(4):
    k.tube("Bois", None, (-5, -1 + i * 0.9, 1.4 + (i % 2)), (5, 0.4 + i * 0.5, 1.4 + (i % 2)), 0.6, 0.6, 6)
for x, h in ((-3, 6), (0.4, 8.6), (3.6, 5.4)):
    flamme(k, x, 0.4, 1.8, h, "Braise")
k.lumiere((0, -10, 8), (255, 150, 80), 40, 0.5)
k.col((0, 1, 10), (29, 11, 20))

k = meuble("fourneau")  # âtre de cuisine à hotte, chaudron et broche
for s in (-1, 1):
    boite(k, "Pierre", s * 13 - 1.6, s * 13 + 1.6, -7, 6, 0, 12)
boite(k, "Pierre", -14.6, 14.6, -8, 6, 12, 14.6)
prisme(k, "Pierre", [(-14, 14.6), (14, 14.6), (6, 42), (-6, 42)], -6, 6)
boite(k, "PierreSombre", -12, 12, 4, 6, 0, 12)
boite(k, "PierreSombre", -11, 11, -5, 4, 0, 1.4)
for x in (-6, 0, 6):
    flamme(k, x, 0, 1.4, 4.4, "Braise")
    chaine(k, x, 0, 8, 13, r=0.35)
    if x:
        tour(k, "Fer", [(1.2, 0), (2.2, 1), (2.3, 2.4), (1.9, 3)], 9, (x, 0, 5))
k.tube("Fer", None, (-3.6, -1.6, 6.4), (3.6, -1.6, 6.4), 0.2, 0.2, 5)
tour(k, "Rouge", [(0.6, -2), (1.4, -1), (1.5, 0.6), (0.7, 1.8)], 8, (0, -1.6, 6.4))
k.lumiere((0, -7, 6), (255, 140, 66), 46, 1.6)
k.col((0, 0, 8), (29, 13, 16))
k = meuble("plan_cuisine")
rnd = random.Random("plan")
boite(k, "Bois", -13, 13, -4, 4, 3.2, 3.9)
boite(k, "BoisClair", -12.4, 12.4, -3.4, 3.4, 1, 1.4)
for x in (-12, 12):
    for y in (-3.2, 3.2):
        boite(k, "Bois", x - 0.5, x + 0.5, y - 0.5, y + 0.5, 0, 3.2)
for i in range(16):
    x, y, g = -11.6 + 1.55 * i, rnd.uniform(-2.8, 2.8), i % 5
    if g == 0:
        tour(k, "BoisClair", [(0.7, 0), (1, 0.5), (0.6, 1), (0, 1.1)], 7, (x, y, 3.9), 1.6)
    elif g == 1:
        tour(k, "Bronze", [(0.8, 0), (1.2, 0.8), (1.1, 1.5)], 8, (x, y, 3.9))
    elif g == 2:
        bille(k, "Rouge", (x, y, 4.5), 0.6, 6)
        bille(k, "Feuillage", (x + 0.9, y + 0.5, 4.5), 0.65, 6)
    elif g == 3:
        k.box("Etain", None, (x, y, 4), (2.4, 0.5, 0.12), rnd.uniform(0, 3))
    else:
        tour(k, "Feuillage", [(0.3, 0), (1, 0.7), (0.8, 1.4), (0, 1.7)], 7, (x, y, 3.9), plis=0.2)
for x in (-9, -4, 3, 8):
    tour(k, "Bronze", [(0.9, 0), (1.4, 1), (0.8, 2)], 7, (x, 0, 1.4))
k.col((0, 0, 2), (26, 8, 4))

k = meuble("provisions")  # tonneaux, caisses et sacs
for x, y, z in ((-9, 5, 0), (-4.6, 6, 0), (-9.4, 0.6, 0), (-7, 4, 4.4)):
    tonneau(k, x, y, 1.9, 4.4, z)
for x, y, z, s, r_ in ((5, 5, 0, 5, 0.1), (10, 3, 0, 4.4, -0.2), (6, 5, 5, 3.6, 0.5)):
    k.box("Bois", None, (x, y, z + s / 2), (s, s, s), r_)
    for q in (0.15, 0.85):
        k.box("BoisClair", None, (x, y, z + s * q), (s + 0.3, s + 0.3, 0.5), r_)
for i, (x, y) in enumerate(((0, 1), (2.6, -2), (-3.4, -3.6), (8, -4.4), (-8.6, -5.4))):
    tour(k, "Lin", [(1.6, 0), (2, 1), (1.5, 2.6), (0.5, 3.2), (0.9, 3.8)], 8, (x, y, 0), plis=0.08)
k.col((-7, 3.4, 3), (9, 9, 6))
k.col((7, 4, 3), (10, 7, 6))

k = meuble("lits_dortoir")  # deux couchettes, cloison, coffre, chevet
for s in (-1, 1):
    x = s * 8
    boite(k, "Bois", x - 2.6, x + 2.6, -4, 5, 0.6, 1.5)
    boite(k, "Lin", x - 2.3, x + 2.3, -3.6, 4.8, 1.5, 2.2)
    couverture(k, "Bleu" if s > 0 else "Rouge", x, -0.9, 2.55, 6, 5.4, 0, 0.9, s)
    oreiller(k, x, 3.7, 2.7)
    boite(k, "Bois", x - 2.8, x + 2.8, 5, 5.6, 0, 6)
    prisme(k, "Bois", [(x - 2.8, 6), (x + 2.8, 6), (x, 7.6)], 5, 5.6)
    boite(k, "Bois", x - 2.8, x + 2.8, -4.5, -4, 0, 3)
    boite(k, "Bois", x - 2.4, x + 2.4, -8.6, -5.8, 0, 2.4)
    boite(k, "Bronze", x - 2.5, x + 2.5, -8.7, -5.7, 1.6, 1.9)
    boite(k, "Bois", s * 3.4 - 1.2, s * 3.4 + 1.2, 3, 5.4, 0, 2.8)
    cierge(k, s * 3.4, 4.4, 2.8, 1.0)
    boite(k, "Rouge", s * 3.4 - 0.7, s * 3.4 + 0.7, 3.2, 4, 2.8, 3.2)
    k.col((x, 0.6, 1.3), (5.6, 10.4, 2.6))
    k.col((x, -7.2, 1.2), (5, 3, 2.4))
boite(k, "Bois", -13.6, 13.6, 6, 6.6, 0, 9)
for i in range(6):
    balayer(k, "BoisClair", baie(-11.2 + 4.5 * i, 3.6, 1, 6, 8.2, 3), 0.3, 5.8, 6.8)
embleme(k, "Bronze", 0, 7, 1.4, 5.5, 6)
k.col((0, 6.3, 4), (27, 0.8, 8))
k = meuble("lits_hospice")  # deux lits à rideaux
for s in (-1, 1):
    x = s * 7.4
    boite(k, "Lin", x - 2.4, x + 2.4, -4, 5, 1.6, 2.6)
    couverture(k, "Rouge", x, -1.5, 2.95, 6, 5.2, 0, 1.1, s)
    oreiller(k, x, 3.8, 3.1)
    for a in (-2.7, 2.7):
        for y in (-4.4, 5.4):
            k.tube("Fer", None, (x + a, y, 0), (x + a, y, 10), 0.2, 0.2, 5)
        k.tube("Fer", None, (x + a, -4.4, 10), (x + a, 5.4, 10), 0.16, 0.16, 4)
    boite(k, "Fer", x - 2.7, x + 2.7, -4.4, 5.4, 1.2, 1.6)
    for i in range(9):  # rideau tiré côté passage
        boite(k, "Lin", x + s * 2.8 - 0.25 - 0.15 * (i % 2), x + s * 2.8 + 0.15, 1.2 + i * 0.46, 1.7 + i * 0.46, 1, 9.9)
    k.col((x, 0.5, 1.4), (6, 10, 2.8))
boite(k, "Bois", -1.8, 1.8, 2.6, 5.4, 0, 3)
tour(k, "Bronze", [(0.8, 0), (1.3, 0.5), (1.2, 1)], 8, (0, 3.4, 3))
cierge(k, -1, 4.8, 3, 1.1)
tour(k, "Bois", [(1.1, 0), (0.9, 1.8)], 8, (0, -1.5, 0))
k.col((0, 4, 1.5), (3.6, 2.8, 3))

k = meuble("armoire")
for c in (-6.6, 6.6):
    boite(k, "Bois", c - 6, c + 6, -2.4, 2.4, 0.6, 18)
    boite(k, "Bois", c - 6.6, c + 6.6, -3, 2.6, 18, 19.4)
    boite(k, "Bois", c - 6.4, c + 6.4, -2.8, 2.6, 0, 1)
    for s in (-1, 1):
        balayer(k, "BoisClair", baie(c + s * 2.9, 4.6, 2, 12, 16, 4), 0.5, -2.8, -2.3)
        embleme(k, "Bronze", c + s * 2.9, 9, 1.5, -2.7, -2.3)
        k.box("Bronze", None, (c + s * 0.5, -2.7, 8), (0.3, 0.4, 1.6))
    prisme(k, "Bois", [(c - 6, 19.4), (c + 6, 19.4), (c, 23)], -2, -1.2)
    for x in (c - 2.9, c + 2.9):  # dos et joues à panneaux
        for z0, z1 in ((2, 8.6), (9.8, 17)):
            balayer(k, "BoisClair", [(x - 2.2, z0), (x + 2.2, z0), (x + 2.2, z1), (x - 2.2, z1)], 0.4, 2.35, 2.8, True)
            prisme(k, "Bronze", [(x, (z0 + z1) / 2 - 1.6), (x + 1, (z0 + z1) / 2), (x, (z0 + z1) / 2 + 1.6), (x - 1, (z0 + z1) / 2)], 2.35, 2.75)
k.col((0, 0, 10), (26, 5.2, 20))
k = meuble("chapier")  # ornements sur mannequins et meuble à tiroirs
boite(k, "Bois", -13, 13, 1, 6, 0, 5)
for i in range(4):
    for j in range(4):
        boite(k, "BoisClair", -12.4 + 6.3 * i, -6.6 + 6.3 * i, 0.7, 1.1, 0.4 + 1.15 * j, 1.3 + 1.15 * j)
        bille(k, "Or", (-9.5 + 6.3 * i, 0.6, 0.85 + 1.15 * j), 0.22, 5)
for i, m in enumerate(("Rouge", "Lin", "Bleu", "Rouge")):
    x = -9.6 + 6.4 * i
    tour(k, "Bois", [(1.4, 0), (1.4, 0.4), (0.3, 0.6), (0.3, 7)], 6, (x, -4, 0))
    tour(k, m, [(2.4, 1.2), (2.0, 3), (1.7, 5), (1.8, 6), (0.6, 7)], 10, (x, -4, 0), 1, 0.75, plis=0.08)
    boite(k, "Or", x - 0.5, x + 0.5, -5.9, -5.6, 1.6, 6)
    tour(k, "Or", [(1.0, 5.1), (1.0, 6.4), (0, 9)], 6, (x, 3.4, 0)) if i % 2 else tour(k, "Or", [(1, 5), (0.3, 5.5), (0.3, 6.5), (0.9, 7.6)], 8, (x, 3.4, 0))
k.col((0, 3.4, 2.5), (26, 5, 5))
k.col((0, -4, 3), (24, 3.4, 6))

k = meuble("rayon")  # bibliothèque double face, 28 x 7 x 34
rnd = random.Random("rayon")
boite(k, "Bois", -14, 14, -0.3, 0.3, 0, 32)
for x in (-14, 0, 14):
    boite(k, "Bois", x - 0.5, x + 0.5, -3.4, 3.4, 0, 32)
boite(k, "Bois", -15, 15, -4, 4, 32, 33.6)
boite(k, "Bois", -14.8, 14.8, -3.9, 3.9, 0, 1)
for z in (1, 6.2, 11.4, 16.6, 21.8, 27):
    boite(k, "Bois", -14, 14, -3.4, 3.4, z - 0.3, z + 0.2)
    for x in (-13.4, 0.6):
        livres(k, x, x + 12.8, -3.2, -0.4, z + 0.2, 4.4, rnd)
        livres(k, x, x + 12.8, 0.4, 3.2, z + 0.2, 4.4, rnd)
for s in (-1, 1):
    embleme(k, "Or", 0, 35.8, 2, s * 3 - 0.2, s * 3 + 0.2)
    k.tube("Bronze", None, (-14, s * 4.2, 25), (14, s * 4.2, 25), 0.2, 0.2, 5)
    a_, b_ = sorted((s * 14.4, s * 14.9))
    for z0, z1 in ((2, 10), (11.5, 19.5), (21, 30)):  # joues à panneaux
        for y in (-2.6, 2.6):
            boite(k, "BoisClair", a_, b_, y - 0.25, y + 0.25, z0, z1)
        for z in (z0, z1):
            boite(k, "BoisClair", a_, b_, -2.8, 2.8, z - 0.25, z + 0.25)
        prisme(k, "Or", [(0, (z0 + z1) / 2 - 2.6), (1.5, (z0 + z1) / 2), (0, (z0 + z1) / 2 + 2.6), (-1.5, (z0 + z1) / 2)], a_, b_, "x")
for x in (7, 9.4):  # échelle
    k.tube("BoisClair", None, (x, -8.6, 0), (x, -4.2, 25.4), 0.22, 0.22, 5)
for i in range(12):
    boite(k, "BoisClair", 7, 9.4, -8.4 + 0.34 * i, -8.0 + 0.34 * i, 1.6 + 2 * i, 1.9 + 2 * i)
k.col((0, 0, 16), (30, 8, 32))

k = meuble("pupitres")  # quatre copistes
for sx in (-1, 1):
    for sy in (-1, 1):
        x, y = sx * 7, sy * 7
        boite(k, "Bois", x - 3.4, x + 3.4, y - 0.4, y + 3, 0, 3.4)
        k.box("Bois", None, (x, y + 0.8, 4.4), (7.4, 4.4, 0.35), 0, Matrix.Rotation(0.42, 4, "X"))
        k.box("Lin", None, (x - 1, y + 0.5, 4.75), (3.4, 2.6, 0.12), 0, Matrix.Rotation(0.42, 4, "X"))
        k.box("Rouge", None, (x - 1.8, y + 0.9, 4.95), (0.7, 0.7, 0.06), 0, Matrix.Rotation(0.42, 4, "X"))
        boite(k, "Bois", x - 3.4, x + 3.4, y + 2.6, y + 3, 3.4, 9)
        livres(k, x - 3, x + 3, y + 1.4, y + 2.6, 6.4, 2, random.Random(f"{sx}{sy}"))
        boite(k, "Bois", x - 3.4, x + 3.4, y + 1.3, y + 2.7, 6.1, 6.4)
        cierge(k, x + 2.6, y + 1.8, 9 - 0.6, 1.4)
        tour(k, "Bois", [(1.2, 0), (0.5, 0.6), (0.5, 1.5), (1.3, 1.9), (1.3, 2.2)], 8, (x, y - 2.6, 0))
        k.col((x, y + 1.3, 3), (7, 3.6, 6))
k = meuble("table_lecture")
tapis(k, -14, 14, -9, 9, "Bleu")
boite(k, "Bois", -12, 12, -3.6, 3.6, 3.1, 3.6)
for x in (-10, 10):
    tour(k, "Bois", [(1.4, 0), (0.7, 0.8), (1.1, 2), (0.8, 3.1)], 8, (x, 0, 0))
for s in (-1, 1):
    for i in range(4):
        chaise(k, -9 + 6 * i, s * 5.8, 0 if s > 0 else math.pi)
    livre_ouvert(k, -8 + s, s * 1.7, 3.6, 0.2 * s)
    livre_ouvert(k, 4 + s * 2, -s * 1.6, 3.6, -0.3 * s)
rnd = random.Random("table")
for x in (-4, 9):
    z = 3.6
    for i in range(4):
        h = rnd.uniform(0.4, 0.7)
        k.box(("Livres", "LivresB")[i % 2], None, (x, 0.4, z + h / 2), (2.6, 1.9, h), rnd.uniform(-0.4, 0.4))
        z += h
for x in (0,):
    tour(k, "Bronze", [(1.2, 3.6), (0.3, 4), (0.3, 6)], 7, (x, 0, 0))
    tour(k, "Flamme", [(0.5, 6), (1.0, 6.8), (0.5, 7.8)], 7, (x, 0, 0))
    tour(k, "Bronze", [(1.4, 7.6), (0.3, 8.8)], 7, (x, 0, 0))
k.col((0, 0, 1.8), (24, 7.2, 3.6))
for s in (-1, 1):
    k.col((0, s * 5.8, 1.2), (21, 2.4, 2.4))

k = meuble("coffres")  # trésor : coffres ouverts, lingots, vases
rnd = random.Random("tresor")
tapis(k, -13, 13, -10, 10)
for x, y, r_ in ((-7.6, 4, 0.2), (6.4, 5, -0.3), (0, -3.6, 0.05)):
    c, s = math.cos(r_), math.sin(r_)
    k.box("Bois", None, (x, y, 1.6), (6.4, 4, 3), r_)
    for u in (-2.6, 0, 2.6):
        k.box("Bronze", None, (x + u * c, y + u * s, 1.65), (0.5, 4.2, 3.1), r_)
    k.box("Bois", None, (x - 2.4 * -s * 1, y + 2.4 * c, 4.6), (6.4, 0.6, 3.6), r_, Matrix.Rotation(-0.3, 4, "X"))
    for u in (-2.6, 0, 2.6):  # pentures du couvercle
        k.box("Bronze", None, (x + u * c - 2.4 * -s, y + u * s + 2.4 * c, 4.6), (0.5, 0.95, 3.7), r_, Matrix.Rotation(-0.3, 4, "X"))
    tour(k, "Or", [(2.6, 3), (2.0, 3.8), (0.8, 4.4), (0, 4.5)], 9, (x, y, 0), 1.05, 0.68)
    for i in range(5):
        k.box(("Vitrail_Rouge", "Vitrail_Vert")[i % 2], None, (x + rnd.uniform(-1.8, 1.8), y + rnd.uniform(-0.9, 0.9), 4.2), (0.5, 0.5, 0.5), i, Matrix.Rotation(0.7, 4, "X"))
for i in range(12):
    k.box("Or", None, (9.4 + (i % 2) * 2.1, -5 + (i // 2 % 3) * 1.3, 0.6 + (i // 6) * 0.8), (1.9, 1.0, 0.7), 0.05)
for x, y in ((-10.6, -5), (-6.6, -6.6)):
    tour(k, "Or", [(0.9, 0), (1.6, 2), (1.8, 3.4), (0.7, 5), (1.1, 6)], 9, (x, y, 0))
for i in range(26):
    tour(k, "Or", [(0.4, 0.15), (0.4, 0.3)], 6, (rnd.uniform(-9, 9), rnd.uniform(-8, 8), 0))
for x, y in ((-7.6, 4), (6.4, 5), (0, -3.6)):
    k.col((x, y, 1.6), (6.6, 4.6, 3.2))

k = meuble("chasse")  # grande châsse d'or en forme de nef, sur degrés, monnaies répandues
tapis(k, -21, 21, -13, 13)
for i in range(3):
    boite(k, "MarbreNoir", -15 + 1.5 * i, 15 - 1.5 * i, -9 + 1.4 * i, 9 - 1.4 * i, 1.2 * i + 0.2, 1.2 * i + 1.4)
boite(k, "Or", -11, 11, -5, 5, 3.8, 5)
boite(k, "Or", -9.6, 9.6, -4, 4, 5, 15)
boite(k, "Or", -10.6, 10.6, -5, 5, 15, 16)
prisme(k, "Or", [(-4.8, 16), (4.8, 16), (0, 24)], -10.4, 10.4, "x")
for s in (-1, 1):
    for i in range(5):
        x = -7.6 + 3.8 * i
        balayer(k, "Or", baie(x, 3, 5.6, 10.4, 13.6, 4), 0.45, min(s * 4, s * 4.7), max(s * 4, s * 4.7))
        prisme(k, "Vitrail_Rouge" if i % 2 else "MarbreNoir", baie(x, 2.4, 5.8, 10.3, 13, 4), min(s * 3.9, s * 4.2), max(s * 3.9, s * 4.2))
        silhouette(k, "Or", x, 6, 5.8, *sorted((s * 4.1, s * 4.6)), 1 if i % 2 else -1)
        k.box("Vitrail_Rouge", None, (x, s * 2.9, 20), (1.2, 0.9, 1.2), 0, Matrix.Rotation(math.pi / 4, 4, "Y"))
    prisme(k, "Or", [(-4.4, 16), (4.4, 16), (0, 26)], min(s * 10.2, s * 11), max(s * 10.2, s * 11), "x")
    k.tube("Vitrail_Rouge", None, (s * 10.9, 0, 19), (s * 11.3, 0, 19), 1.5, 1.2, 8)
    for t in (-1, 1):
        pinacle(k, "Or", s * 10.6, t * 4.8, 4.8, 0.9, 21, True)
        tour(k, "Or", [(0.8, 1.4), (0.35, 2), (0.35, 5), (0.9, 5.6)], 7, (s * 14, t * 8, 0))
        cierge(k, s * 14, t * 8, 5.6, 2.2, 0.4)
for i in range(9):  # crête
    x = -9.6 + 2.4 * i
    k.tube("Or", None, (x, 0, 23.6), (x, 0, 25.8), 0.28, 0.05, 4)
tour(k, "Or", [(1.6, 22.4), (1.6, 27), (2.2, 27.6), (0.2, 36)], 8)
flamme(k, 0, 0, 27.8, 2.6)
rnd = random.Random("chasse")
for x, y, r_, h in ((-13, -10, 4.2, 2.6), (12, -10.4, 5, 3.2), (13, 9.6, 4, 2.4), (-12, 10, 4.8, 3)):  # monceaux d'or
    tour(k, "Or", [(r_, 0.2), (r_ * 0.7, h * 0.5), (r_ * 0.3, h * 0.9), (0, h)], 11, (x, y, 0), 1, 0.7, plis=0.08)
    for i in range(16):
        a, t = rnd.uniform(0, 6.28), rnd.random()
        k.tube("Or", None, (x + r_ * t * math.cos(a), y + 0.7 * r_ * t * math.sin(a), 0.3 + h * (1 - t)), (x + r_ * t * math.cos(a) + 0.08, y + 0.7 * r_ * t * math.sin(a), 0.48 + h * (1 - t)), 0.5, 0.5, 7)
    tour(k, "Or", [(0.5, h - 0.4), (0.25, h + 0.3), (0.8, h + 1.4), (0.7, h + 1.4)], 7, (x + 0.8, y, 0))
k.lumiere((0, -9, 14), (255, 206, 120), 36, 1.4)
k.col((0, 0, 8), (30, 18, 16))

k = meuble("trone")  # dais, trône et flammes, face à -Y
for i in range(3):
    boite(k, "MarbreNoir" if i % 2 == 0 else "Marbre", -24 + 3 * i, 24 - 3 * i, -18 + 4 * i, 18, i, i + 1)
    k.col((0, 2 * i, i + 0.5), (48 - 6 * i, 36 - 4 * i, 1))
boite(k, "Rouge", -5, 5, -18, 6, 3, 3.1)
for i in range(3):
    boite(k, "Rouge", -5, 5, -18.1 + 4 * i, -13.9 + 4 * i, i + 1, i + 1.08)
boite(k, "Or", -4, 4, 6, 12, 3, 5)
boite(k, "Rouge", -3.4, 3.4, 5.8, 11, 5, 5.6)
prisme(k, "Or", [(-4.4, 5), (4.4, 5), (5, 17), (3, 21), (0, 26), (-3, 21), (-5, 17)], 11, 12.4)
prisme(k, "Rouge", [(-3, 6), (3, 6), (3.4, 16), (0, 20), (-3.4, 16)], 10.7, 11.1)
embleme(k, "Or", 0, 17, 2.4, 10.3, 10.8)
for s in (-1, 1):
    boite(k, "Or", s * 4 - 0.7, s * 4 + 0.7, 5.6, 11, 5, 8)
    bille(k, "Or", (s * 4, 5.8, 8.4), 1, 8)
    tour(k, "MarbreNoir", [(2.6, 3), (2.6, 4.4), (1.6, 5.4), (1.6, 32), (2.8, 34)], 10, (s * 14, 14, 0))
    tour(k, "Or", [(2, 3), (0.7, 4), (0.7, 11), (2.6, 13), (2.8, 13.6)], 8, (s * 14, -2, 0))
    flamme(k, s * 14, -2, 13.4, 7.6, "Braise")
    for i in range(6):  # tentures du dais
        boite(k, "Rouge", s * (9 + i) - 0.45, s * (9 + i) + 0.45, 14 + 0.5 * (i % 2), 15 + 0.5 * (i % 2), 4 + i * 0.4, 34)
boite(k, "Or", -17, 17, 4, 17, 34, 37)
boite(k, "Rouge", -16.6, 16.6, 4.4, 16.8, 32.6, 34)
prisme(k, "Or", [(-17, 37), (17, 37), (0, 47)], 4, 5.4)
embleme(k, "MarbreNoir", 0, 41, 3, 3.5, 4)
k.lumiere((0, -4, 20), (255, 170, 90), 56, 1.8)
k.col((0, 9, 10), (10, 8, 14))
for s in (-1, 1):
    k.col((s * 14, 14, 15), (6, 6, 24))

k = meuble("table_ronde")  # conseil : carte en relief et dix sièges
tour(k, "Bois", [(3.4, 0), (3.4, 0.8), (1.8, 1.6), (1.8, 2.8), (9, 3.2), (9, 3.8)], 16)
tour(k, "Lin", [(7.6, 3.8), (7.6, 3.9)], 16)
rnd = random.Random("carte")
for i in range(16):
    x, y = rnd.uniform(-5, 5), rnd.uniform(-5, 5)
    tour(k, "LivresB" if i % 3 else "Rouge", [(rnd.uniform(0.6, 1.3), 3.9), (0, 3.9 + rnd.uniform(0.6, 1.8))], 5, (x, y, 0))
for i in range(5):
    k.box("Or", None, (rnd.uniform(-4, 4), rnd.uniform(-4, 4), 4.4), (0.5, 0.5, 1.1))
for i in range(10):
    a = math.tau * i / 10
    chaise(k, 11.6 * math.cos(a), 11.6 * math.sin(a), a - math.pi / 2, h=7.4)
k.col((0, 0, 1.9), (15, 15, 3.8))
for s in range(4):
    a = s * math.pi / 2
    k.col((11.6 * math.cos(a), 11.6 * math.sin(a), 1.2), (3, 3, 2.4), a)

k = meuble("lit_baldaquin")
tapis(k, -13, 13, -13, 13, "Bleu")
boite(k, "Bois", -5, 5, -6, 8, 0.6, 2)
boite(k, "Lin", -4.6, 4.6, -5.6, 7.8, 2, 3.4)
couverture(k, "Rouge", 0, -1.6, 3.8, 11, 8.8, 0, 1.4)
for s in (-1, 1):
    oreiller(k, s * 2.3, 6.2, 3.95)
    for y in (-6, 8):
        tour(k, "Bois", [(0.8, 0), (0.5, 1), (0.7, 6), (0.4, 7), (0.5, 17)], 8, (s * 5.2, y, 0))
        for i in range(4):
            boite(k, "Rouge", s * 5.4 - 0.25, s * 5.4 + 0.25, y - 0.4 + (0.7 * i if y < 0 else -0.7 * i), y + 0.4 + (0.7 * i if y < 0 else -0.7 * i), 1.4 + (i % 2) * 0.3, 16.6)
    boite(k, "Bois", s * 9 - 1.8, s * 9 + 1.8, 5, 8, 0, 3.2)
    tour(k, "Or", [(0.8, 3.2), (0.3, 3.6), (0.3, 5), (0.6, 5.2)], 6, (s * 9, 6.4, 0))
    cierge(k, s * 9, 6.4, 5.2, 1.4)
boite(k, "Bois", -6, 6, -6.8, 8.8, 16.8, 18.2)
boite(k, "Or", -6.2, 6.2, -7, -6.7, 17, 18)
for i in range(11):
    boite(k, "Rouge", -5.6 + i * 1.02, -4.7 + i * 1.02, -6.7, -6.4, 14.8 + 0.6 * (i % 2), 16.8)
prisme(k, "Bois", [(-5.4, 2), (5.4, 2), (5.4, 10), (0, 14), (-5.4, 10)], 8, 8.6)
embleme(k, "Or", 0, 9, 2.4, 7.6, 8.1)
k.lumiere((0, -4, 12), (255, 200, 130), 34, 0.9)
k.col((0, 1, 1.8), (11, 15, 3.6))
k = meuble("bureau")
tapis(k, -13, 13, -10, 10)
boite(k, "Bois", -8, 8, -3, 3, 3, 3.6)
for s in (-1, 1):
    boite(k, "Bois", s * 6 - 1.8, s * 6 + 1.8, -2.6, 2.6, 0, 3)
    for z in (0.5, 1.4, 2.2):
        boite(k, "BoisClair", s * 6 - 1.5, s * 6 + 1.5, 2.55, 2.8, z, z + 0.65)
boite(k, "Rouge", -5, 5, -2, 2, 3.6, 3.68)
livre_ouvert(k, 0, 0.6, 3.7)
for i in range(4):
    k.box("Lin", None, (-5 + i * 0.7, -1 + i * 0.5, 3.75 + 0.03 * i), (1.8, 2.4, 0.06), i * 0.5)
tour(k, "Bronze", [(0.6, 3.6), (0.8, 4.2), (0.3, 4.6)], 6, (3.6, 1, 0))
cierge(k, 6, -1, 3.6, 1.6)
chaise(k, 0, 5.4, 0, h=8)
for x in (-3.4, 3.4):
    chaise(k, x, -6, math.pi)
k.col((0, 0, 1.8), (16, 6, 3.6))
k = meuble("salon")  # tapis, trois fauteuils, guéridon
tapis(k, -13, 13, -11, 11)
for x, y, r_ in ((-7.4, 1, math.pi / 2), (7.4, 1, -math.pi / 2), (0, 7, 0)):
    c, s = math.cos(r_), math.sin(r_)

    def bb(m, u, v, z, a, b, e):
        k.box(m, None, (x + u * c - v * s, y + u * s + v * c, z), (a, b, e), r_)
    bb("Bois", 0, 0, 0.8, 4.4, 4, 0.6)
    bb("Rouge", 0, -0.2, 1.7, 3.4, 3.4, 1.2)
    bb("Rouge", 0, 1.7, 4, 4, 0.9, 5)
    bb("Bois", 0, 2.0, 6.8, 4.4, 0.7, 0.8)
    for q in (-1, 1):
        bb("Bois", q * 2, 0, 2.2, 0.6, 3.6, 2.4)
    k.col((x, y, 1.2), (4.4, 4.4, 2.4))
tour(k, "Bois", [(1.8, 0), (0.5, 0.6), (0.5, 2.4), (2.4, 2.7), (2.4, 3)], 10)
tour(k, "Bronze", [(0.6, 3), (1, 3.8), (0.4, 5)], 7, (0.8, 0, 0))
livre_ouvert(k, -0.7, -0.6, 3, 0.4, 0.7)
k.col((0, 0, 1.5), (4, 4, 3))

k = meuble("bassin")  # bain de 60 x 60 à margelle
for a, b, c, d in ((-30, 30, -30, -24), (-30, 30, 24, 30), (-30, -24, -24, 24), (24, 30, -24, 24)):
    boite(k, "Marbre", a, b, c, d, 0, 2.6)
    k.col(((a + b) / 2, (c + d) / 2, 1.3), (b - a, d - c, 2.6))
for d in (30.6, 23.4):
    cadre_ = [(-d, -d), (d, -d), (d, d), (-d, d)]
    for (x0, y0), (x1, y1) in zip(cadre_, cadre_[1:] + cadre_[:1]):
        boite(k, "Bronze", min(x0, x1) - 0.4, max(x0, x1) + 0.4, min(y0, y1) - 0.4, max(y0, y1) + 0.4, 1.9, 2.4)
boite(k, "Marbre", -24, 24, -24, 24, 0, 0.3)
boite(k, "Eau", -24, 24, -24, 24, 1.9, 2.0)
tour(k, "Marbre", [(5, 0), (4, 3), (2, 5), (1.8, 9), (6, 11), (6.4, 12), (5, 12)], 12)
statue(k, 14, "priere", 12, "Marbre", "Bronze", 0, 0, 8)
for i in range(8):
    a = math.tau * i / 8
    u, v = math.cos(a), math.sin(a)
    tuyau(k, "Eau", [(u * 6, v * 6, 11.6), (u * 9, v * 9, 9.6), (u * 10.6, v * 10.6, 2)], 0.3, (-v, u, 0), 4)
for sx in (-1, 1):
    for sy in (-1, 1):
        tour(k, "Bronze", [(1.6, 2.6), (0.8, 4), (0.8, 8), (2.4, 10), (2.6, 10.6)], 8, (sx * 27, sy * 27, 0))
        flamme(k, sx * 27, sy * 27, 10.4, 4)
k.lumiere((0, 0, 14), (170, 220, 240), 56, 1.2)

k = meuble("enclume")  # poste de forgeron
tour(k, "Bois", [(4.6, 0), (4.4, 3)], 9, a0=0.2)
prisme(k, "Fer", [(x * 0.62, 3 + z * 0.55) for x, z in ((-5, 0), (5, 0), (5, 1.4), (2.6, 2.6), (2.6, 4), (6, 5), (6, 8), (-5, 8), (-11, 7), (-4, 5), (-2.6, 4), (-2.6, 2.6), (-5, 1.4))], -1.6, 1.6)
k.box("Braise", None, (1, 0, 7.6), (4.4, 0.8, 0.4))
k.tube("BoisClair", None, (-1, -3, 8.4), (3.6, 1.4, 8.2), 0.25, 0.25, 5)
k.box("Fer", None, (3.4, 1.2, 8.4), (1.8, 1.8, 1.8), 0.7)
tonneau(k, 9, 4, 2.2, 4)
tour(k, "Eau", [(1.8, 3.8), (1.8, 4.05)], 9, (9, 4, 0))
for i in range(4):
    k.tube("Fer", None, (-9 + i * 0.9, 4, 0), (-8.6 + i * 0.9, 6, 9), 0.2, 0.2, 4)
boite(k, "Bois", -11, -5, 5.4, 6.6, 0, 7)
k.col((0, 0, 3), (9, 8, 6))
k.col((9, 4, 2), (4.4, 4.4, 4))
k = meuble("foyer")  # grand foyer de forge à hotte de cuivre
boite(k, "PierreSombre", -18, 18, -11, 11, 0, 5)
boite(k, "Pierre", -19, 19, -12, 12, 5, 6.4)
boite(k, "Braise", -14, 14, -8, 8, 6.3, 7)
rnd = random.Random("foyer")
for i in range(40):
    x, y = rnd.uniform(-13, 13), rnd.uniform(-7, 7)
    k.box("PierreSombre", None, (x, y, 7.2), (rnd.uniform(1, 2.4), rnd.uniform(1, 2.4), rnd.uniform(0.8, 1.8)), rnd.uniform(0, 3))
for x in (-8, 0, 8):
    flamme(k, x, 0, 7, 11, "Braise")
for sx in (-1, 1):
    for sy in (-1, 1):
        k.tube("Fer", None, (sx * 17, sy * 10, 6), (sx * 17, sy * 10, 30), 0.9, 0.9, 6)
solide(k, "Bronze", [(-19, -12, 28), (19, -12, 28), (19, 12, 28), (-19, 12, 28), (-6, -5, 54), (6, -5, 54), (6, 5, 54), (-6, 5, 54)],
       [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7), (0, 1, 2, 3)])
boite(k, "Fer", -19.6, 19.6, -12.6, 12.6, 26.6, 28.4)
boite(k, "Bronze", -5, 5, -4, 4, 54, 148)
for z in (70, 95, 120):
    boite(k, "Fer", -5.5, 5.5, -4.5, 4.5, z, z + 1.6)
for s in (-1, 1):  # soufflets
    prisme(k, "Bois", [(s * 19, 3), (s * 33, 1), (s * 33, 8), (s * 19, 5)], -4, 4)
    for i in range(4):
        x = s * (22 + 3 * i)
        boite(k, "Livres", x - 0.5, x + 0.5, -4.4, 4.4, 2.4 - 0.3 * i, 5.6 + 0.5 * i)
k.lumiere((0, -14, 14), (255, 120, 50), 60, 2.6)
k.col((0, 0, 4), (38, 24, 8))
for s in (-1, 1):
    k.col((s * 26, 0, 4), (15, 9, 8))
k = meuble("etabli")
rnd = random.Random("etabli")
boite(k, "Bois", -13, 13, -4, 4, 3.2, 4)
for x in (-11, 0, 11):
    boite(k, "Bois", x - 0.8, x + 0.8, -3.4, 3.4, 0, 3.2)
boite(k, "BoisClair", -13, 13, -3.6, 3.6, 1, 1.3)
for i in range(12):
    x, y, g = -11.6 + 2.1 * i, rnd.uniform(-2.6, 2.6), i % 4
    if g == 0:
        k.tube("BoisClair", None, (x - 1, y, 4.3), (x + 1.4, y + 0.6, 4.3), 0.2, 0.2, 5)
        k.box("Fer", None, (x + 1.4, y + 0.6, 4.5), (0.8, 1.6, 0.8), 0.3)
    elif g == 1:
        k.box("Fer", None, (x, y, 4.2), (0.7, 5 * 0.7, 0.3), rnd.uniform(-0.5, 0.5))
    elif g == 2:
        tour(k, "Bronze", [(0.7, 4), (0.9, 5), (0.6, 5.4)], 7, (x, y, 0))
    else:
        k.box("Fer", None, (x, y, 4.8), (1.8, 1.8, 1.6), rnd.uniform(0, 1))
for x in (-8, -3, 5, 9):
    k.box("Bois", None, (x, 0, 2.1), (3, 4, 1.6), rnd.uniform(-0.2, 0.2))
k.box("Fer", None, (12, -3.6, 4.8), (2.4, 2.4, 1.6))
k.col((0, 0, 2), (26, 8, 4))

k = meuble("cloche")  # cloche sur portique
tour(k, "Bronze", [(9.4, 7), (9.8, 7.4), (8.4, 9.6), (6.4, 13), (5.6, 18), (5, 21), (2.6, 22.6), (1, 22.8)], 18)
tour(k, "PierreSombre", [(8.6, 7.02), (8.4, 7.03)], 18)
for z, r_ in ((9.2, 8.8), (12.6, 6.8), (19, 5.6)):
    tour(k, "Or", [(r_, z), (r_ + 0.3, z + 0.3), (r_ - 0.1, z + 0.6)], 18)
k.tube("Fer", None, (0, 0, 14), (0, 0, 6), 0.4, 0.4, 5)
bille(k, "Fer", (0, 0, 5.6), 1.5, 8)
boite(k, "Bois", -13.4, 13.4, -1.4, 1.4, 24, 27)
for s in (-1, 1):
    for t in (-1, 1):
        k.tube("Bois", None, (s * 12, t * 7, 0), (s * 12, 0, 25), 1, 0.9, 5)
    boite(k, "Bois", s * 12 - 1, s * 12 + 1, -8, 8, 0, 1.4)
    k.tube("Fer", None, (s * 2, 0, 22.6), (s * 2, 0, 24.4), 0.5, 0.5, 5)
k.col((0, 0, 6), (20, 14, 12))
k = meuble("bourdon")  # grande cloche du beffroi, suspendue ; origine au joug
tour(k, "Bronze", [(26, -58), (27, -57), (23, -50), (17.6, -38), (15.4, -24), (13.6, -12), (7, -7), (2, -6)], 24)
tour(k, "PierreSombre", [(24, -57.9), (23.8, -57.8)], 24)
for z, r_ in ((-51, 24), (-39, 18.4), (-20, 15.4)):
    tour(k, "Or", [(r_, z), (r_ + 0.8, z + 0.7), (r_ - 0.4, z + 1.6)], 24)
k.tube("Fer", None, (0, 0, -30), (0, 0, -60), 1, 1, 6)
bille(k, "Fer", (0, 0, -61), 3.6, 10)
boite(k, "Bois", -78, 78, -4, 4, -5, 3)
for s in (-1, 1):
    boite(k, "Bois", s * 50 - 3, s * 50 + 3, -78, 78, 3, 9)
    for t in (-1, 1):
        k.box("Bois", None, (s * 34, 0, -12), (24, 3, 3), 0, Matrix.Rotation(s * 0.6, 4, "Y"))
        k.tube("Fer", None, (s * 6, 0, -7), (s * 6, 0, 4), 1, 1, 6)
k.tube("Lin", None, (30, 0, -4), (30, 0, -100), 0.4, 0.4, 5)

k = meuble("table_vitrail")  # maître-verrier : panneau en cours et casiers de verres
boite(k, "Bois", -13, 13, -5, 5, 3.2, 3.8)
for x in (-11, 11):
    for y in (-4, 4):
        boite(k, "Bois", x - 0.6, x + 0.6, y - 0.6, y + 0.6, 0, 3.2)
boite(k, "Lin", -11, 11, -4, 4, 3.8, 3.86)
cols_ = ("Vitrail_Bleu", "Vitrail_Rouge", "Vitrail_Or")
for i in range(8):
    for j in range(3):
        if (i + j) % 4 != 3:
            k.box(cols_[(i + j) % 3], None, (-8.6 + 2.4 * i, -2.6 + 2.5 * j, 4), (2.1, 2.1, 0.16), math.pi / 4 * ((i + j) % 2) * 0.4)
for i in range(9):
    boite(k, "Fer", -9.8 + 2.4 * i, -9.6 + 2.4 * i, -3.9, 3.8, 3.86, 4.2)
boite(k, "Bois", -13, 13, 8, 12, 0, 1)
boite(k, "Bois", -13, 13, 11.6, 12, 0, 12)
for c in (-9.6, -3.2, 3.2, 9.6):  # dos du casier : panneaux et losanges de verre
    balayer(k, "Lin", [(c - 2.6, 1.4), (c + 2.6, 1.4), (c + 2.6, 10.6), (c - 2.6, 10.6)], 0.35, 11.9, 12.35, True)
    prisme(k, "Vitrail_Or", [(c, 3), (c + 1.6, 6), (c, 9), (c - 1.6, 6)], 11.9, 12.3)
for x in (-13, -4.4, 4.4, 13):
    boite(k, "Bois", x - 0.3, x + 0.3, 8, 12, 0, 12)
for i in range(12):
    x = -12 + 2.1 * i
    k.box(cols_[i % 3], None, (x, 10, 6), (0.25, 3.2, 8), 0.05)
k.col((0, 0, 2), (26, 10, 4))
k.col((0, 10, 6), (26, 4, 12))

k = meuble("ratelier")
for s in (-1, 1):
    boite(k, "Bois", s * 13 - 0.6, s * 13 + 0.6, -2, 2, 0, 12)
for z in (3, 10):
    boite(k, "Bois", -13, 13, -0.6, 0.6, z, z + 0.8)
boite(k, "Bois", -13, 13, -2, 2, 0, 0.6)
for i in range(9):
    x = -11 + 2.75 * i
    g = i % 3
    if g == 0:
        k.tube("BoisClair", None, (x, -1.6, 0.6), (x, -0.8, 15), 0.2, 0.2, 5)
        prisme(k, "Etain", [(x - 0.6, 15), (x + 0.6, 15), (x, 18.4)], -0.95, -0.65)
    elif g == 1:
        k.box("Etain", None, (x, -1.1, 6), (0.7, 0.2, 9.4))
        k.box("Bronze", None, (x, -1.1, 10.8), (2.6, 0.5, 0.4))
        k.tube("Bois", None, (x, -1.1, 11), (x, -1.1, 12.8), 0.2, 0.25, 5)
    else:
        k.tube("BoisClair", None, (x, -1.6, 0.6), (x, -0.8, 13), 0.22, 0.22, 5)
        prisme(k, "Etain", [(x, 10), (x + 2, 9.4), (x + 2, 13), (x, 12.4)], -1.0, -0.7)
for x in (-7, 7):
    prisme(k, "Bronze", [(x - 2, 14), (x + 2, 14), (x + 2, 11.4), (x, 9), (x - 2, 11.4)], 0.6, 1.0)
k.col((0, 0, 6), (27, 4, 12))
k = meuble("armures")  # deux harnais sur pied
for x in (-6, 6):
    boite(k, "Bois", x - 2.4, x + 2.4, -2.4, 2.4, 0, 1)
    for s in (-1, 1):
        tour(k, "Etain", [(0.7, 1), (0.5, 2), (0.7, 3.4), (0.75, 4.8)], 7, (x + s * 0.8, 0, 0))
        bille(k, "Etain", (x + s * 1.9, 0, 7.8), 0.85, 7)
        k.tube("Etain", None, (x + s * 2, 0, 7.4), (x + s * 2.1, -0.6, 5), 0.5, 0.4, 6)
    tour(k, "Etain", [(1.5, 4.6), (1.2, 5.6), (1.7, 7.2), (1.4, 8.2), (0.6, 8.6)], 10, (x, 0, 0), 1, 0.75)
    tour(k, "Etain", [(0.8, 8.5), (1, 9.4), (0.8, 10.3), (0, 10.8)], 8, (x, 0, 0))
    boite(k, "MarbreNoir", x - 0.7, x + 0.7, -1.05, -0.8, 9.3, 9.5)
    k.box("Rouge", None, (x, 0.4, 11.4), (0.4, 2.2, 1.6))
    k.box("Rouge", None, (x, -1.35, 6), (1.7, 0.1, 2.6))
    k.tube("Bois", None, (x - 2.2, -1.2, 0), (x - 2.2, -1.2, 12), 0.2, 0.2, 5)
    prisme(k, "Etain", [(x - 2.9, 12), (x - 1.5, 12), (x - 2.2, 15)], -1.35, -1.05)
    k.col((x, 0, 5), (5, 5, 10))

k = meuble("gradins")  # sièges de pierre du chapitre, dos vers +Y
for i in range(3):
    boite(k, "Marbre", -14, 14, -8 + 5 * i, 8, 2 * i, 2 + 2 * i)
    k.col((0, (-8 + 5 * i + 8) / 2, 1 + 2 * i), (28, 16 - 5 * i, 2))
    for j in range(5):
        x = -11.2 + 5.6 * j
        boite(k, "Rouge", x - 1.8, x + 1.8, -7.4 + 5 * i, -4.6 + 5 * i, 2 + 2 * i, 2.35 + 2 * i)
boite(k, "Bois", -14, 14, 7.4, 8.4, 6, 14)
for j in range(5):
    x = -11.2 + 5.6 * j
    balayer(k, "Or", baie(x, 4.6, 7, 10.6, 13.2, 4), 0.4, 7, 7.5)
    embleme(k, "Or", x, 9.6, 1.3, 7.1, 7.5)
k = meuble("lutrin")  # aigle de bronze portant le livre
tour(k, "Bronze", [(2.6, 0), (2.6, 0.6), (1.2, 1.4), (0.6, 2.4), (0.6, 4), (1.4, 4.8), (0.6, 5.4)], 8)
tour(k, "Bronze", [(0.5, 5.2), (1.1, 6.2), (0.9, 7.4), (0.4, 8)], 7)
bille(k, "Bronze", (0, -0.8, 8.4), 0.6, 6)
for s in (-1, 1):
    solide(k, "Bronze", [(0, 0.2, 6), (s * 3.4, 0.6, 8.6), (s * 2.6, 0.9, 6), (0, 0.9, 7.6)], [(0, 1, 2), (0, 2, 3), (0, 3, 1), (1, 3, 2)])
    k.box("Lin", None, (s * 1.15, 0, 8.9), (2.2, 3.0, 0.3), 0, Matrix.Rotation(-s * 0.12, 4, "Y") @ Matrix.Rotation(0.5, 4, "X"))
k.box("Livres", None, (0, 0.05, 8.7), (4.9, 3.2, 0.2), 0, Matrix.Rotation(0.5, 4, "X"))
k.col((0, 0, 4), (4, 4, 8))

# =============================================================================
# SOUS-SOL ET PRISON
# =============================================================================
def cachot(nom):
    return bat.kit(nom, "prison")


k = cachot("sarcophage")
boite(k, "PierreSombre", -4.6, 4.6, -9.6, 9.6, 0, 1)
boite(k, "Cave", -4, 4, -9, 9, 1, 5)
for s in (-1, 1):
    for i in range(4):
        k.box("PierreSombre", None, (s * 4.05, -6.6 + 4.4 * i, 3), (0.5, 3, 2.8))
prisme(k, "PierreSombre", [(-4.6, 5), (4.6, 5), (4.2, 6.2), (0, 8), (-4.2, 6.2)], -9.6, 9.6)
k.box("Bronze", None, (0, 0, 8), (0.8, 13, 0.5))
k.box("Bronze", None, (0, 4, 7.6), (6, 0.8, 0.9))
embleme(k, "Bronze", 0, 3, 1.6, -9.5, -8.9)
for x in (-3, 3):
    cierge(k, x, -8.6, 6, 1.2, 0.35)
k.col((0, 0, 3.6), (9.4, 19.4, 7))
k = cachot("pile_os")
rnd = random.Random("pile")
tour(k, "Os", [(6.2, 0), (4.8, 1.8), (2.6, 3.6), (0.4, 4.6)], 9, plis=0.12)
for i in range(38):
    a, t = rnd.uniform(0, 6.28), rnd.random()
    r_, z = 7 * (1 - t) * 1.0, 5 * t
    if i % 2:
        crane(k, r_ * math.cos(a), r_ * math.sin(a), z + 0.7, 0.95, a + math.pi / 2)
    else:
        b = rnd.uniform(0, 6.28)
        p = Vector((r_ * math.cos(a), r_ * math.sin(a), z + 0.4))
        k.tube("Os", None, p, p + Vector((3 * math.cos(b), 3 * math.sin(b), 0.6)), 0.24, 0.24, 5)
        for w in (0, 3):  # têtes de fémur
            for v_ in (-0.24, 0.24):
                bille(k, "Os", p + Vector((w * math.cos(b) - v_ * math.sin(b), w * math.sin(b) + v_ * math.cos(b), 0.2 * w)), 0.34, 5)
for i in range(4):
    a = math.tau * i / 4
    cierge(k, 8.6 * math.cos(a), 8.6 * math.sin(a), 0, 1.4 + i * 0.3, 0.4)
k.col((0, 0, 2), (11, 11, 4))
k = cachot("urnes")
rnd = random.Random("urnes")
for z in (0, 6, 12, 18):
    boite(k, "PierreSombre", -14, 14, -3, 3, z, z + 0.8)
    if z < 18:
        for i in range(8):
            x, r_ = -12.2 + 3.5 * i, rnd.uniform(0.9, 1.3)
            tour(k, rnd.choice(("Bronze", "Bronze", "MarbreNoir")), [(r_ * 0.6, 0), (r_, 1.4), (r_ * 1.1, 2.6), (r_ * 0.5, 3.6), (r_ * 0.7, 4), (0.1, 4.6)], 8, (x, rnd.uniform(-1, 0.6), z + 0.8))
for x in (-14, 0, 14):
    boite(k, "PierreSombre", x - 0.7, x + 0.7, -3, 3, 0, 19)
prisme(k, "PierreSombre", [(-15, 19), (15, 19), (0, 25)], -2.6, 2.6)
embleme(k, "Bronze", 0, 21, 1.8, -3, -2.5)
k.col((0, 0, 9.5), (29, 6, 19))

k = cachot("brasero")
for i in range(3):
    a = math.tau * i / 3
    k.tube("Fer", None, (2.6 * math.cos(a), 2.6 * math.sin(a), 0), (1.2 * math.cos(a), 1.2 * math.sin(a), 4.6), 0.3, 0.3, 5)
tour(k, "Fer", [(1, 4), (2.4, 5), (2.8, 6.4), (2.4, 6.4)], 9)
for i in range(12):  # braises et bûchettes
    a = 2.4 * i
    k.box("Braise", None, (1.5 * math.cos(a) * (i % 3) / 2, 1.5 * math.sin(a) * (i % 3) / 2, 6.4), (1, 0.8, 0.7), a, Matrix.Rotation(0.4 * (i % 3), 4, "X"))
for i in range(3):
    a = math.tau * i / 3 + 0.4
    k.tube("Fer", None, (2 * math.cos(a), 2 * math.sin(a), 6.2), (-0.8 * math.cos(a), -0.8 * math.sin(a), 8), 0.32, 0.26, 5)
    balayer(k, "Fer", cercle(0, 2.4, 1.5, 8), 0.2, -0.1, 0.1, True)
flamme(k, 0, 0, 6.6, 4.6)
k.lumiere((0, 0, 10), (255, 140, 66), 46, 1.5)
k.col((0, 0, 3), (4.6, 4.6, 6))
k = cachot("table_garde")  # cartes, dés, chopes, clés, repas
rnd = random.Random("garde")
boite(k, "Bois", -6, 6, -3.6, 3.6, 3, 3.6)
for x in (-5, 5):
    for y in (-2.8, 2.8):
        boite(k, "Bois", x - 0.4, x + 0.4, y - 0.4, y + 0.4, 0, 3)
for i in range(14):
    k.box("Lin", None, (rnd.uniform(-3.6, 3.6), rnd.uniform(-2.4, 2.4), 3.66 + 0.01 * i), (0.7, 1.0, 0.05), rnd.uniform(0, 3))
for x, y in ((-4.6, 2), (4.4, -2.2), (3.8, 2.4), (-4.4, -2)):
    tour(k, "Etain", [(0.45, 3.6), (0.5, 4.8), (0.4, 4.8)], 7, (x, y, 0))
for x in (0.4, 1.1):
    k.box("Os", None, (x, 0.2, 3.85), (0.4, 0.4, 0.4), x)
tour(k, "Bronze", [(0.8, 3.6), (0.3, 4), (0.3, 4.6)], 6, (-1.6, 0, 0))
cierge(k, -1.6, 0, 4.6, 1.2)
for i in range(5):
    k.box("Fer", None, (2.4 + 0.25 * i, -0.6, 3.7), (0.12, 1.3, 0.1), 0.3 * i)
tour(k, "BoisClair", [(0.8, 3.6), (1, 4), (0, 4.6)], 7, (-3, -0.6, 0), 1.4)
for x, y, r_ in ((-3, 5.6, 0), (3, 5.8, 0.2), (-3, -5.8, math.pi), (3.4, -5.6, math.pi - 0.3)):
    tour(k, "Bois", [(1.1, 0), (0.9, 1.7), (1.4, 1.8), (1.4, 2.2)], 8, (x, y, 0))
tonneau(k, 9.6, 3, 1.8, 4.2)
tour(k, "Etain", [(0.5, 4.2), (0.55, 5.4)], 7, (9.6, 3, 0))
k.col((0, 0, 1.8), (12, 7.2, 3.6))
k = cachot("coffre_cles")  # tableau des clés et registre du poste
boite(k, "Bois", -10, 10, 1, 2, 6, 17)
cadre(k, "Fer", -10, 10, 6, 17, 0.6, 2, 0.8)
for i in range(8):
    for j in range(2):
        x, z = -8 + 2.3 * i, 15 - 4.6 * j
        balayer(k, "Bronze", cercle(x, z - 0.9, 0.5, 7), 0.22, 0.3, 0.6, True)
        boite(k, "Bronze", x - 0.14, x + 0.14, 0.3, 0.6, z - 3.4, z - 1.4)
        boite(k, "Bronze", x, x + 0.6, 0.3, 0.6, z - 3.4, z - 3)
boite(k, "Bois", -9, 9, -4, 1.6, 0, 3.8)
k.box("Bois", None, (0, -1.6, 4.4), (8, 4.4, 0.4), 0, Matrix.Rotation(0.3, 4, "X"))
livre_ouvert(k, 0, -1.8, 4.7, 0, 1.6)
cierge(k, 6, 0, 3.8, 1.6, 0.35)
cierge(k, 7, -0.8, 3.8, 1.0, 0.35)
texte(k, "Fer", "REGISTRE", 1.6, 0, 0.5, 17.8, 0.1)
k.col((0, -1.2, 4), (18, 5.6, 8))

k = cachot("aveux")  # salle d'interrogatoire sobre : table, deux chaises, lampe basse
tour(k, "PierreSombre", [(13, 0), (13, 0.3)], 16)
boite(k, "Bois", -5, 5, -2.6, 2.6, 3, 3.5)
for x in (-4, 4):
    boite(k, "Bois", x - 0.5, x + 0.5, -2, 2, 0, 3)
chaise(k, 0, 6, 0, "Bois", "Livres", 9)
chaise(k, 0, -6, math.pi, "Bois", "Bois", 7)
for s in (-1, 1):
    k.box("Fer", None, (s * 1.3, -5.8, 3.6), (0.5, 1, 0.7))
    chaine(k, s * 1.3, -7.6, 0.3, 3.4, r=0.35)
balayer(k, "Fer", cercle(0, 1.4, 0.8, 8), 0.3, -8, -7.7, True)
livre_ouvert(k, 0, 1, 3.5, 0, 1.1)
k.box("Lin", None, (3, 0.6, 3.55), (1.6, 2.2, 0.06), 0.4)
tour(k, "Bronze", [(0.4, 3.5), (0.55, 4), (0.2, 4.2)], 6, (2, 1.6, 0))
chaine(k, 0, 0, 14, 46, r=0.45)
tour(k, "Fer", [(3.4, 11), (3, 12), (0.6, 14)], 8)
tour(k, "Flamme", [(0.5, 9.4), (1.1, 10.4), (0.7, 11.4)], 7)
k.lumiere((0, 0, 9), (255, 196, 120), 40, 1.8)
k.col((0, 0, 1.7), (10, 5.2, 3.5))
k.col((0, 6, 1.4), (2.6, 2.6, 2.8))
k.col((0, -6, 1.4), (2.6, 2.6, 2.8))

k = cachot("cage")  # cage suspendue ; origine au plafond
chaine(k, 0, 0, -13, 0, r=0.6)
tour(k, "Fer", [(0.6, -13), (3.4, -15.4), (3.4, -16)][::-1], 8)
tour(k, "Fer", [(3.6, -27), (3.6, -26.4)], 8)
tour(k, "Bois", [(3.3, -26.4), (3.3, -26.2)], 8)
for i in range(12):
    a = math.tau * i / 12
    k.tube("Fer", None, (3.4 * math.cos(a), 3.4 * math.sin(a), -27), (3.4 * math.cos(a), 3.4 * math.sin(a), -15.6), 0.2, 0.2, 4)
for z in (-19, -23):
    tour(k, "Fer", [(3.6, z), (3.6, z + 0.5), (3.2, z + 0.5), (3.2, z), (3.59, z)], 12)
k.box("Paille", None, (0, 0, -26), (4, 4, 0.4), 0.4)
bille(k, "Os", (1, 1, -25.3), 0.8, 6, 1.1)
k.tube("Os", None, (-1, -1, -25.6), (1.4, -1.4, -25.6), 0.25, 0.25, 5)

k = cachot("puits_silence")  # statue enchaînée au centre d'un bassin
for i in range(2):
    tour(k, "PierreSombre", [(22 - 3 * i, i), (22 - 3 * i, i + 1)], 12)
    k.col((0, 0, i + 0.5), (36 - 5 * i, 36 - 5 * i, 1))
tour(k, "Cave", [(15, 2), (15, 5.4), (15.6, 6), (13, 6), (12.8, 2.4)], 12)
tour(k, "Eau", [(13, 4.2), (13, 4.4)], 12)
tour(k, "PierreSombre", [(6, 2), (5, 8), (5.6, 9)], 8)
statue(k, 26, "priere", 9, "PierreSombre", "Fer", 0, 0, 10)
for i in range(4):
    a = math.tau * i / 4 + math.pi / 4
    u, v = math.cos(a), math.sin(a)
    tour(k, "Cave", [(2, 2), (2, 12), (2.8, 13), (2.8, 14)], 6, (u * 17.4, v * 17.4, 0))
    tour(k, "Fer", [(1, 14), (2.2, 15.2), (2.2, 15.8)], 7, (u * 17.4, v * 17.4, 0))
    flamme(k, u * 17.4, v * 17.4, 15.4, 5)
    n = 10  # chaînes tombantes
    for j in range(n):
        t0, t1 = j / n, (j + 1) / n
        p = [Vector((u * (16 - 14 * t), v * (16 - 14 * t), 12 + 12 * t - 7 * math.sin(math.pi * t))) for t in (t0, t1)]
        k.tube("Fer", None, p[0], p[1], 0.45 if j % 2 else 0.28, 0.28 if j % 2 else 0.45, 4)
k.lumiere((0, -14, 20), (255, 160, 90), 58, 1.8)
k.col((0, 0, 4), (24, 24, 5))

k = cachot("egout")  # tronçon de 80 : canal, trottoirs, voûte
for s in (-1, 1):
    boite(k, "PierreSombre", -40, 40, min(s * 5, s * 16), max(s * 5, s * 16), -3, 0)
    boite(k, "Cave", -40, 40, min(s * 16, s * 20), max(s * 16, s * 20), -3, 12)
    appareil(k, -40, 40, 0, 12, s * 16, f"egout{s}")
    k.col((0, s * 18, 10), (80, 4, 20))
boite(k, "PierreSombre", -40, 40, -5, 5, -4, -3)
boite(k, "Eau", -40, 40, -5, 5, -0.4, -0.2)
g = [(y, z) for y, z in arc(0, 32, 12, 28, 5)]
for (ya, za), (yb, zb) in zip(g, g[1:]):
    face(k, "Cave", [(-40, ya, za), (40, ya, za), (40, yb, zb), (-40, yb, zb)], (0, -(ya + yb), -20))
rnd = random.Random("egout voute")
for j_ in range(len(g) - 1):  # assises de la voûte
    (ya, za), (yb, zb) = g[j_], g[j_ + 1]
    a = math.atan2(zb - za, yb - ya)
    for q in range(2):
        t, x = (q + 0.5) / 2, -39 - 3 * ((j_ * 2 + q) % 2)
        while x < 39:
            x0, x1 = max(-39.6, x + 0.2), min(39.6, x + 5.8)
            if x1 - x0 > 1 and rnd.random() < 0.8:
                k.box("PierreSombre" if rnd.random() < 0.35 else "Cave", None, ((x0 + x1) / 2, ya + (yb - ya) * t, za + (zb - za) * t),
                      (x1 - x0, math.hypot(yb - ya, zb - za) / 2 - 0.4, rnd.uniform(0.4, 0.9)), 0, Matrix.Rotation(a, 4, "X"))
            x += 6
for x in (-40, -13.3, 13.3, 40):
    tuyau(k, "PierreSombre", [(x, y, z - 0.4) for y, z in [(-16, 0)] + g + [(16, 0)]], 1.4, (1, 0, 0), 4)
for x in (-26, 0, 26):  # grilles et planches jetées sur le canal
    boite(k, "Bois", x - 3, x + 3, -6, 6, 0, 0.4)
for s in (-1, 1):
    k.tube("Bronze", None, (s * 20, 16.2, 5), (s * 20, 13, 4.6), 1.6, 1.6, 9)
k.box("Fer", None, (0, 15.6, 11), (1.6, 0.6, 2.4))
flamme(k, 0, 14.6, 12, 2.6)
k.lumiere((0, 10, 13), (255, 160, 90), 42, 1.1)
rnd = random.Random("rats")
for i in range(6):
    x, s = rnd.uniform(-34, 34), rnd.choice((-1, 1))
    k.box("Cave", None, (x, s * rnd.uniform(8, 14), 0.5), (rnd.uniform(1, 2.4), rnd.uniform(1, 2), 1), rnd.uniform(0, 3))
k.col((0, 0, -1), (80, 10, 2))

k = cachot("galerie_voute")  # voûte de la galerie des Fers : 56 de large, 40 de long selon Y
g = [(x, 24 + (z - 26) * 0.75) for x, z in arc(0, 56, 26, 58, 8)]
for s in (-1, 1):  # rigole centrale et plaques d'égout
    boite(k, "PierreSombre", s * 2.4 - 0.7, s * 2.4 + 0.7, -20, 20, 0, 0.16)
boite(k, "Eau", -1.7, 1.7, -20, 20, 0.06, 0.1)
for y in (-20, 0):
    boite(k, "Fer", -2.6, 2.6, y - 0.4 + 2, y + 0.2 + 2, 0.1, 0.3)
tour(k, "Fer", [(3.4, 0.1), (3.4, 0.36), (3.0, 0.42)], 12, (0, 10, 0))
for i in range(5):
    boite(k, "PierreSombre", -2.4, 2.4, 8 + i, 8.3 + i, 0.42, 0.5)
boite(k, "Lune", -3, 3, -3, 3, 46.6, 46.9)  # soupirail au sommet de la voûte
for i in range(5):
    boite(k, "Fer", -2.8 + 1.4 * i - 0.2, -2.8 + 1.4 * i + 0.2, -3.2, 3.2, 46, 46.5)
    boite(k, "Fer", -3.2, 3.2, -2.8 + 1.4 * i - 0.2, -2.8 + 1.4 * i + 0.2, 45.8, 46.3)
k.lumiere((0, 0, 36), (150, 186, 226), 40, 0.8)
for s in (-1, 1):  # geôliers de pierre sur les chapiteaux, trousseaux et masques sur les piles
    statue(k, 13, "epee" if s > 0 else "priere", 25, "Marbre", "Fer", s * 25, 20, 10)
    tour(k, "Fer", [(0.4, 7), (0.9, 7.8), (1.0, 9.4), (0.7, 10.6), (0, 11)], 7, (s * 24.9, 20, 0))
    chaine(k, s * 25, 17.6, 4, 12, r=0.35)
    balayer(k, "Bronze", cercle(s * 25, 5, 0.8, 8), 0.25, 21.8, 22.1, True)
for (xa, za), (xb, zb) in zip(g, g[1:]):
    face(k, "Cave", [(xa, -20, za), (xa, 20, za), (xb, 20, zb), (xb, -20, zb)], (-(xa + xb), 0, -20))
for y in (-20, 20):
    tuyau(k, "PierreSombre", [(x, y, z - 0.6) for x, z in g], 1.9, (0, 1, 0), 5)
    for s in (-1, 1):
        k.tube("PierreSombre", None, (s * 27, y, 0), (s * 27, y, 24), 1.8, 1.8, 6)
        tour(k, "PierreSombre", [(1.9, 21), (3.4, 24), (3.4, 25)], 6, (s * 27, y, 0))
        tour(k, "PierreSombre", [(3, 0), (3, 2), (2, 3)], 6, (s * 27, y, 0))
rnd = random.Random("claveaux")
for j in range(len(g) - 1):  # claveaux en assises : joints alignés d'un doubleau à l'autre, croisés d'un rang au suivant
    (xa, za), (xb, zb) = g[j], g[j + 1]
    a, l = math.atan2(zb - za, xb - xa), math.hypot(xb - xa, zb - za)
    rangs_ = max(1, round(l / 3.6))
    for q in range(rangs_):
        t = (q + 0.5) / rangs_
        x, z = xa + (xb - xa) * t, za + (zb - za) * t
        if abs(x) < 3.4:
            continue
        y = -18 - 2.5 * ((j + q) % 2)
        while y < 18:
            y0, y1 = max(-18, y + 0.15), min(18, y + 4.85)
            if y1 - y0 > 1:
                k.box("PierreSombre" if rnd.random() < 0.22 else "Cave", None, (x, (y0 + y1) / 2, z), (l / rangs_ - 0.35, y1 - y0, rnd.uniform(0.5, 0.95)), 0, Matrix.Rotation(-a, 4, "Y"))
            y += 5
for x in (-14, 14):
    chaine(k, x, 0, 34, 43)
for s in (-1, 1):  # torches des piles
    k.tube("Fer", None, (s * 25.6, 20, 12), (s * 23, 20, 14), 0.4, 0.4, 5)
    tour(k, "Fer", [(0.5, 12.6), (1.1, 14.6), (1.2, 15.2)], 7, (s * 22.8, 20, 0))
    flamme(k, s * 22.8, 20, 15, 3.4)
k.lumiere((0, 20, 17), (255, 160, 88), 44, 1.9)

GRILLES = {}
for v in range(4):  # quatre coques de cellule ; la grille est du côté -Y, 40 de large, 48 de profondeur
    nom = f"coque_{v + 1}"
    k = cachot(nom)
    boite(k, "Cave", -20, -17.4, -24, 24, 0, 26)
    boite(k, "Cave", 17.4, 20, -24, 24, 0, 26)
    boite(k, "Cave", -20, 20, 21.4, 24, 0, 26)
    face(k, "Cave", [(-20, -24, 24), (20, -24, 24), (20, 24, 24), (-20, 24, 24)], (0, 0, -1))
    gx_ = (-11, 11, 12, -12)[v]  # soupirail : filet de lumière froide
    boite(k, "Lune", gx_ - 2.4, gx_ + 2.4, 11, 15.8, 23.7, 23.95)
    for i in range(4):
        boite(k, "Fer", gx_ - 1.8 + 1.2 * i - 0.15, gx_ - 1.8 + 1.2 * i + 0.15, 10.8, 16, 23.2, 23.6)
        boite(k, "Fer", gx_ - 2.6, gx_ + 2.6, 11.6 + 1.2 * i - 0.15, 11.6 + 1.2 * i + 0.15, 23.0, 23.3)
    for q in range(5):  # la tache de jour au sol, coupée par les barreaux
        boite(k, "Rayon", gx_ * 0.62 - 2.6 + 1.1 * q, gx_ * 0.62 - 1.8 + 1.1 * q, 8.4 - 0.3 * q, 12.4 - 0.3 * q, 0.14, 0.17)
    k.lumiere((gx_, 12, 18), (140, 180, 228), 26, 0.9)
    for i in range(3):  # poutres de soutènement
        boite(k, "Bois", -17.4, 17.4, -16 + 16 * i - 0.8, -16 + 16 * i + 0.8, 22.6, 24)
    boite(k, "Cave", -20, 20, -24, -21.4, 19, 48)  # mur au-dessus de la grille
    boite(k, "PierreSombre", -20, 20, -25, -21, 18, 20)
    appareil(k, -20, 20, 20, 47, -24, f"haut{v}")
    appareil(k, -17, 17, 0, 24, 21.4, f"fond{v}", ep=0.8)
    for s in (-1, 1):
        for i in range(9):
            r_ = random.Random(f"{v}{s}{i}")
            y, z = r_.uniform(-18, 18), r_.uniform(2, 21)
            k.box("PierreSombre", None, (s * 17.4, y, z), (0.8, r_.uniform(4, 8), r_.uniform(2, 3.6)))
        for y in (-8, 8):  # doubleaux
            boite(k, "PierreSombre", min(s * 15.6, s * 17.5), max(s * 15.6, s * 17.5), y - 1, y + 1, 0, 21)
    for y in (-8, 8):
        boite(k, "PierreSombre", -17.4, 17.4, y - 1, y + 1, 21, 24)
    # claire-voie au-dessus et grille ouvragée
    for i in range(5):
        c = -13 + 6.5 * i
        balayer(k, "PierreSombre", baie(c, 4.4, 26, 33, 37, 4), 0.8, -25.2, -24)
        boite(k, "MarbreNoir", c - 1.6, c + 1.6, -24.25, -24, 26.5, 33)
        k.tube("Fer", None, (c, -24.6, 26), (c, -24.6, 36), 0.2, 0.2, 4)
    P0, P1 = ((-5, 5), (3, 13), (-14, -4), (-5, 5))[v]  # passage de 10
    x = -17
    while x <= 17:
        if not P0 - 0.4 < x < P1 + 0.4:
            k.tube("Fer", None, (x, -22.6, 0), (x, -22.6, 18), 0.32, 0.32, 5)
            if v == 1:
                k.tube("Fer", None, (x, -22.6, 13), (x, -23.6, 16), 0.3, 0.05, 4)
            if v == 2:
                balayer(k, "Fer", cercle(x, 9, 0.9, 6), 0.25, -22.9, -22.3, True)
        x += 1.7
    for z in (0.3, 4.6, 13.4, 17.2):
        for a, b in ((-17.4, P0), (P1, 17.4)):
            boite(k, "Fer", a, b, -23, -22.2, z, z + 0.6)
    for x in (P0, P1):
        boite(k, "Fer", x - 0.5, x + 0.5, -23.2, -22, 0, 18)
    boite(k, "Fer", P0, P1, -23, -22.2, 14.4, 15)
    ang = (1.25, 0.9, 1.5, 1.1)[v]  # vantail entrouvert vers l'intérieur
    L = P1 - P0 - 0.6
    ux, uy = math.cos(ang), math.sin(ang)
    for i in range(7):
        t = L * i / 6
        k.tube("Fer", None, (P0 + ux * t, -22 + uy * t, 0.4), (P0 + ux * t, -22 + uy * t, 14), 0.3, 0.3, 5)
    for z in (0.6, 6.6, 13.4):
        k.box("Fer", None, (P0 + ux * L / 2, -22 + uy * L / 2, z), (L, 0.5, 0.7), ang)
    k.box("Bronze", None, (P0 + ux * L, -22 + uy * L, 6.9), (1.4, 0.9, 2), ang)
    # collisions : parois, grille en deux parts, linteau
    k.col((-18.7, 0, 13), (2.6, 48, 26))
    k.col((18.7, 0, 13), (2.6, 48, 26))
    k.col((0, 22.7, 13), (40, 2.6, 26))
    k.col(((-17.4 + P0) / 2, -22.6, 9), (P0 + 17.4, 1.2, 18))
    k.col(((17.4 + P1) / 2, -22.6, 9), (17.4 - P1, 1.2, 18))
    k.col((0, -22.7, 34), (40, 2.6, 28))
    GRILLES[nom] = (P0 + P1) / 2


def paillasse(k, x, y, r_=0.0, etat=0):
    paille(k, x, y, 5.2, 9, 0.9, r_, 70)
    c, s = math.cos(r_), math.sin(r_)
    couverture(k, "Lin" if etat == 0 else "Bleu", x + 1.2 * s, y - 1.2 * c, 1.35, 5.8, 5, r_, 0.9, etat)
    oreiller(k, x - 3.3 * s, y + 3.3 * c, 1.4, r_ + 0.12)
    k.col((x, y, 0.6), (4.6, 8.4, 1.2), r_)


def lit_bois(k, x, y):
    for i in range(5):
        boite(k, "Bois", x - 2.6 + 1.05 * i, x - 1.65 + 1.05 * i, y - 4.6, y + 4.6, 1.3, 1.7)
    for a in (-2.2, 2.2):
        for b in (-4.2, 4.2):
            boite(k, "Bois", x + a - 0.3, x + a + 0.3, y + b - 0.3, y + b + 0.3, 0, 1.4 if b < 0 else 3.4)
    boite(k, "Bois", x - 2.4, x + 2.4, y + 4.1, y + 4.4, 2.4, 3.3)
    paille(k, x, y, 4.8, 8.6, 0.6, 0, 40, 1.7)
    couverture(k, "Bleu", x, y - 1.6, 2.6, 5.6, 5.4, 0, 0.8, 3)
    oreiller(k, x, y + 3.2, 2.7)
    k.col((x, y, 1.1), (5.2, 9.2, 2.3))


def seau(k, x, y, m="BoisClair"):
    tour(k, m, [(0.8, 0), (1.1, 1.8), (0.9, 1.8), (0.7, 0.4)], 8, (x, y, 0))
    tour(k, "Fer", [(0.98, 0.9), (1.02, 1.2)], 8, (x, y, 0))


def entraves(k, x, y, z=9):
    for s in (-1, 1):
        chaine(k, x + s * 1.5, y, z - 5, z, r=0.4)
        balayer(k, "Fer", cercle(x + s * 1.5, z - 5.8, 0.9, 7), 0.35, y - 0.4, y + 0.4, True)
        boite(k, "Fer", x + s * 1.5 - 0.6, x + s * 1.5 + 0.6, y, y + 0.7, z - 0.6, z + 0.6)


def batons(k, x, z, n, y=20.5):
    """Jours comptés, gravés par paquets de cinq."""
    for i in range(n):
        g, r_ = divmod(i, 5)
        u, v = x + (g % 5) * 3, z - (g // 5) * 2.2
        if r_ < 4:
            boite(k, "Lin", u + r_ * 0.5, u + r_ * 0.5 + 0.14, y - 0.12, y + 0.4, v, v + 1.5)
        else:
            balayer(k, "Lin", [(u - 0.3, v + 0.1), (u + 1.9, v + 1.4)], 0.15, y - 0.14, y + 0.4)


GRAFFITIS = ("JE N'AI RIEN VOLÉ", "CE QUI EST FORGÉ RESTE", "ICI DORT ALDEMAR", "LA CLÉ EST SOUS LE GRIL", "TROIS HIVERS",
             "LE GEÔLIER RONFLE", "ELLE M'ATTEND", "PAR L'EAU, VERS LE JARDIN", "J'ÉTAIS ROI", "ENCORE UN JOUR",
             "NE PARLE PAS AU MUR", "MARTEAU SANS MAÎTRE")
for v in range(12):  # douze occupations différentes
    k = cachot(f"cellule_{v + 1}")
    rnd = random.Random(f"cellule {v}")
    s = 1 if v % 2 else -1
    texte(k, "Lin", GRAFFITIS[v], (1.7, 1.3, 1.7, 1.25, 2, 1.7, 2, 1.2, 2.2, 1.8, 1.5, 1.4)[v], -s * 2, 20.35, 14.5 + rnd.uniform(-1.5, 1.5), 0.12)
    if v in (0, 3, 6, 9):
        lit_bois(k, s * 12.6, 13)
    else:
        paillasse(k, s * 12, 13.4, rnd.uniform(-0.15, 0.15), v % 2)
    seau(k, -s * 14.6, 18)
    if v % 4 == 1:  # trou de rat et son locataire
        prisme(k, "MarbreNoir", baie(9, 2.6, 0, 1.2, 2.6, 4), 20.2, 20.5)
        k.tube("PierreSombre", None, (7.4, 17.4, 0.5), (8.8, 18.6, 0.6), 0.55, 0.2, 7)
        k.tube("Os", None, (7.4, 17.4, 0.4), (6.2, 16.2, 0.2), 0.12, 0.04, 4)
    elif v % 4 == 2:  # figurine d'os
        tour(k, "Os", [(0.9, 0), (0.3, 0.5), (0.4, 1.6), (0.6, 2.2), (0.15, 2.6), (0.4, 3), (0, 3.5)], 7, (s * 5, 18.4, 0))
        for q in (-1, 1):
            k.tube("Os", None, (s * 5, 18.4, 2.2), (s * 5 + q * 1.4, 18.2, 3.2), 0.15, 0.1, 4)
    if v == 7:  # plan d'évasion gravé
        for pts in ([(-14, 9), (-14, 12.6), (-9, 12.6), (-9, 9), (-14, 9)], [(-9, 11), (-4, 11), (-4, 7), (2, 7), (2, 10)], [(1, 9), (2, 10.4), (3, 9)]):
            balayer(k, "Lin", pts, 0.22, 20.2, 20.6)
        balayer(k, "Rouge", [(-12.4, 10), (-10.8, 11.6)], 0.25, 20.1, 20.6)
        balayer(k, "Rouge", [(-12.4, 11.6), (-10.8, 10)], 0.25, 20.1, 20.6)
    if v == 4:  # lit effondré
        k.box("Bois", None, (-s * 11, 5, 1.2), (5, 9, 0.5), 0.2, Matrix.Rotation(0.3, 4, "Y"))
        k.box("Bois", None, (-s * 13, 1, 1.4), (0.6, 0.6, 3), 0.2, Matrix.Rotation(0.5, 4, "X"))
    if v == 0:
        batons(k, -14, 11, 38)
        entraves(k, 3, 20.4, 10)
    elif v == 1:  # le dessinateur : visages et soleil au mur
        for i in range(5):
            silhouette(k, "Lin", -13 + 4 * i, 3, 5 + i % 2, 20.5, 21, 1, "Lin")
        embleme(k, "Rouge", 4, 8, 3, 20.4, 20.9)
        tour(k, "Bronze", [(0.5, 0), (0.7, 0.8)], 6, (-9, 16, 0))
    elif v == 2:  # tombe improvisée
        k.box("PierreSombre", None, (-s * 8, 12, 0.7), (5, 9, 1.4), 0.1)
        for i in range(7):
            k.box("Cave", None, (-s * 8 + rnd.uniform(-2, 2), 8 + i * 1.3, 1.6), (1.6, 1.4, 1), rnd.uniform(0, 3))
        cierge(k, -s * 8, 17.6, 0, 1.6, 0.4)
        k.col((-s * 8, 12, 0.7), (5, 9, 1.4))
    elif v == 3:  # table, repas, pierre descellée et cuillère
        boite(k, "Bois", -10, -4, 14, 18, 2.8, 3.2)
        for x in (-9.4, -4.6):
            boite(k, "Bois", x - 0.3, x + 0.3, 14.4, 17.6, 0, 2.8)
        ecuelle(k, -7, 16, 3.2, 0.9)
        tour(k, "BoisClair", [(0.7, 0), (0.9, 0.5), (0, 0.9)], 7, (-5.2, 15, 3.2))
        k.box("PierreSombre", None, (2, 18, 0.8), (4, 2.4, 1.6), 0.5)
        boite(k, "MarbreNoir", 0, 4.2, 20.6, 21.6, 0.6, 3.4)
        tour(k, "Bois", [(1, 0), (1.2, 2)], 7, (-7, 11.6, 0))
        k.col((-7, 16, 1.6), (6, 4, 3.2))
    elif v == 4:
        batons(k, -15, 12, 100)
        entraves(k, -s * 6, 20.4, 9)
        paille(k, -s * 5, 10, 9, 7, 0.4, 0.3, 90)
    elif v == 5:  # le joueur d'échecs
        k.box("Bois", None, (-s * 6, 12, 1), (4.4, 4.4, 2))
        for i in range(8):
            for j in range(8):
                if (i + j) % 2:
                    k.box("Lin", None, (-s * 6 - 1.75 + 0.5 * i, 12 - 1.75 + 0.5 * j, 2.02), (0.5, 0.5, 0.06))
        for i in range(9):
            tour(k, ("Os", "Fer")[i % 2], [(0.18, 2.05), (0.1, 2.6), (0.18, 2.9)], 5, (-s * 6 + rnd.uniform(-1.6, 1.6), 12 + rnd.uniform(-1.6, 1.6), 0))
        for y in (8, 16):
            tour(k, "Bois", [(1, 0), (1.1, 1.8)], 7, (-s * 6, y, 0))
        k.col((-s * 6, 12, 1), (4.4, 4.4, 2))
    elif v == 6:  # oratoire de fortune
        boite(k, "Bois", -5, 1, 18.6, 20.6, 0, 3)
        embleme(k, "Bronze", -2, 6.4, 2.4, 20, 20.5)
        for i in range(5):
            cierge(k, -4.4 + 1.2 * i, 19.4, 3, 0.8 + 0.3 * (i % 3), 0.28)
        boite(k, "Rouge", -5, 1, 11, 15, 0, 0.3)
        k.col((-2, 19.6, 1.5), (6, 2, 3))
    elif v == 7:  # rigole vers l'égout, grille au sol
        boite(k, "Eau", -1, 1, -16, 14, 0.02, 0.12)
        for i in range(6):
            boite(k, "Fer", -3 + i, -2.7 + i, 12, 17, 0.1, 0.4)
        cadre_ = ((-3.4, 3, 11.6, 12), (-3.4, 3, 17, 17.4))
        for a in cadre_:
            boite(k, "Fer", *a, 0.1, 0.5)
        entraves(k, -s * 11, 20.4, 9)
    elif v == 8:  # le roi : couronne de paille, tabouret-trône, drap au mur
        boite(k, "Rouge", -8, -1, 20.2, 20.7, 4, 12)
        boite(k, "Bois", -6.4, -2.6, 16, 19.6, 0, 2.2)
        boite(k, "Bois", -6.4, -2.6, 19, 19.7, 2.2, 7)
        tour(k, "Paille", [(0.9, 2.3), (1.1, 3), (0.9, 3)], 8, (-4.5, 17.6, 0), plis=0.2)
        k.col((-4.5, 17.8, 1.1), (3.8, 3.8, 2.2))
    elif v == 9:  # bibliothèque du condamné
        rr = random.Random("condamne")
        boite(k, "Bois", -12, -1, 18, 20.6, 4.6, 5)
        boite(k, "Bois", -12, -1, 18, 20.6, 8.6, 9)
        livres(k, -11.6, -2, 18.4, 20.4, 5, 3, rr)
        livres(k, -11.6, -5, 18.4, 20.4, 9, 2.6, rr)
        z = 0
        for i in range(6):
            k.box(("Livres", "LivresB")[i % 2], None, (4, 16, z + 0.3), (2.4, 1.8, 0.55), rr.uniform(-0.5, 0.5))
            z += 0.55
        cierge(k, 4, 16, z, 1)
    elif v == 10:  # racines et infiltrations
        for i in range(7):
            x = -13 + 4 * i
            tuyau(k, "Bois", [(x, 20.4, 24), (x + rnd.uniform(-1, 1), 20, 18), (x + rnd.uniform(-2, 2), 20.2, 12), (x + rnd.uniform(-3, 3), 20, 6 + rnd.uniform(-3, 3))], [0.6, 0.5, 0.3, 0.08], (0, 1, 0), 5)
        tour(k, "Eau", [(5, 0.02), (4.6, 0.14)], 12, (-s * 5, 10, 0), 1, 0.6)
        k.blob("Feuillage", None, (-s * 14, 19, 0.6), 2, 0.5, 0.3, 1, 2)
        k.blob("Feuillage", None, (3, 19.6, 0.4), 1.6, 0.5, 0.3, 1, 4)
    else:  # le forgeron : outils confisqués rendus, petite enclume
        tour(k, "Bois", [(2, 0), (1.8, 2)], 8, (-s * 7, 13, 0))
        prisme(k, "Fer", [(-s * 7 + a, 2 + b) for a, b in ((-1.4, 0), (1.4, 0), (0.7, 0.8), (1.8, 1.4), (1.8, 2.2), (-1.8, 2.2), (-3, 2), (-0.7, 0.8))], 12.2, 13.8)
        for i in range(4):
            k.box("Fer", None, (-s * 7 + rnd.uniform(-5, 5), 9 + i * 2, 0.2), (0.4, 3, 0.3), rnd.uniform(0, 3))
        entraves(k, 4, 20.4, 10)
        k.col((-s * 7, 13, 2), (4, 4, 4))
    for i in range(9):  # paille éparse, éclats
        k.box("Paille" if i % 3 else "Os", None, (rnd.uniform(-13, 13), rnd.uniform(-14, 16), 0.12), (rnd.uniform(1, 3), 0.25, 0.14), rnd.uniform(0, 3))
    ecuelle(k, s * 5, -14, 0, 1.0, v % 3 > 0)
    k.tube("Bronze", None, (-s * 16.9, -2, 11), (-s * 14.8, -2, 12.4), 0.3, 0.6, 5)
    flamme(k, -s * 14.7, -2, 12.4, 2)
    k.lumiere((-s * 11, -2, 14), (255, 178, 112), 30, 1.7)
    # second registre : ce que chaque prisonnier a gardé, traîné ou bâti
    e = v % 6
    if e in (0, 3):  # banc de pierre, cruche et couverture roulée
        boite(k, "PierreSombre", min(s * 12, s * 17.4), max(s * 12, s * 17.4), -14, -1, 0, 2.2)
        k.tube("Bleu", None, (s * 13, -11, 2.9), (s * 16.8, -11, 2.9), 0.8, 0.8, 8)
        tour(k, "Bronze", [(0.7, 2.2), (1.1, 3.2), (0.5, 4.4), (0.7, 5)], 8, (s * 14.4, -4, 0))
        k.col((s * 14.7, -7.5, 1.1), (5.4, 13, 2.2))
    elif e in (1, 4):  # caisses, planche, tas de paille
        k.box("Bois", None, (s * 14, -10, 1.6), (5, 5, 3.2), 0.12)
        k.box("Bois", None, (s * 14.4, -4.6, 1), (3.6, 3.6, 2), -0.3)
        for q in (0.2, 0.8):
            k.box("Fer", None, (s * 14, -10, 3.2 * q), (5.2, 5.2, 0.4), 0.12)
        paille(k, -s * 6, -9, 5, 5, 0.7, 0.4 * v, 60)
        ecuelle(k, s * 14, -10, 3.2, 1.0)
        k.col((s * 14, -9, 1.6), (5.4, 6, 3.2))
    else:  # tonneau percé, bassine, chaînes au plafond
        tonneau(k, s * 14, -11, 1.9, 4.6)
        tour(k, "BoisClair", [(2.2, 0), (2.8, 1.6), (2.5, 1.6), (2.0, 0.5)], 10, (s * 13.4, -5.4, 0))
        tour(k, "Eau", [(2.3, 1.0), (2.3, 1.1)], 10, (s * 13.4, -5.4, 0))
        k.col((s * 14, -11, 2.3), (4, 4, 4.6))
    for x, y in ((-7, 3), (7, 0), (2, 12)):  # crochets et chaînes de voûte
        chaine(k, x, y, 14 + (x + v) % 4, 24, r=0.4)
    for y in (-13, 0, 13):  # frise de graffiti sur les parois latérales
        for t in (-1, 1):
            xx = t * 16.95
            for q in range(4):
                z = 7 + ((q * 3 + v + y) % 5) * 1.6
                k.box("Lin", None, (xx, y - 2.4 + q * 1.5, z), (0.16, 0.16 + 0.9 * ((q + v) % 2), 1.4), 0, Matrix.Rotation(0.5 * ((q + v) % 3 - 1), 4, "X"))
    for t in (-1, 1):  # flaques et dalles déchaussées
        k.box("PierreSombre", None, (t * 4, -4 + 5 * t, 0.15), (4.4, 3.6, 0.3), 0.3 * t + v)


# =============================================================================
# PLAN : NIVEAUX, SALLES, MURS
# =============================================================================
class Niveau:
    """Salles en rectangles de cases. H : 1 (100 studs), 2 (160), "S" (sous-sol, 50), "O" ciel ouvert,
    "G" grand vaisseau et "T" tours (murs posés à part)."""

    def __init__(self, z):
        self.z, self.cases, self.salles, self.force, self.murs = z, {}, {}, {}, []

    def salle(self, nom, i0, i1, j0, j1, H, toit="x", sol="dalle_pierre", pal="A", large=None, voute=True):
        s = self.salles.setdefault(nom, dict(nom=nom, H=H, toit=toit, sol=sol, pal=pal, large=large, voute=voute, cases=[],
                                             i0=i0, j0=j0))
        for i in range(i0, i1):
            for j in range(j0, j1):
                assert (i, j) not in self.cases, f"{nom} recouvre {self.cases[(i, j)]['nom']} en {(i, j)}"
                self.cases[(i, j)] = s
                s["cases"].append((i, j))
        return s

    def ouvrir(self, i, j, cote, genre="porte"):
        """Côté N ou E de la case (i, j) : porte, arc, cloitre, chapelle, fen, plein, rien, grille."""
        self.force[(i + 1, j, "V") if cote == "E" else (i, j + 1, "H")] = genre

    def batir(self):
        z, D = self.z, {}
        aretes = set()
        for i, j in self.cases:
            aretes |= {(i, j, "V"), (i + 1, j, "V"), (i, j, "H"), (i, j + 1, "H")}
        for a in sorted(aretes):
            i, j, s = a
            u = self.cases.get((i - 1, j) if s == "V" else (i, j - 1))
            v = self.cases.get((i, j))
            hs = [c["H"] for c in (u, v) if c]
            if u is v or "G" in hs or "T" in hs:
                continue
            ouverts = [c is None or c["H"] == "O" for c in (u, v)]
            g = self.force.get(a)
            if all(ouverts):
                g = g or "rien"
                if g == "rien":
                    continue
                H = 1
            else:
                H = max((c["H"] for c in (u, v) if c and c["H"] != "O"), key=lambda q: HAUT[q])
                g = g or ("fen" if any(ouverts) and H != "S" else "plein")
            if g == "arc" and len(set(hs)) > 1 and "O" not in hs:
                g = "chapelle"  # deux hauteurs différentes : arcade basse et baie au-dessus
            if g == "rien":
                continue
            D[a] = (g, H, u, v, ouverts)
        solides, sommets = {}, {}
        for (i, j, s), (g, H, u, v, ouverts) in D.items():
            cx, cy, rot = (i * M, (j + 0.5) * M, 90) if s == "V" else ((i + 0.5) * M, j * M, 0)
            h = HAUT[H]
            if g == "grille":
                P("grille_parvis", cx, cy, z, rot)
                iv = [(-40, 40, 20)]
            elif g == "cloitre":
                P("cloitre", cx, cy, z, rot)
                iv = [(-40, -11, 8), (11, 40, 8)]
            elif g == "chapelle":
                P("mur2_chapelle", cx, cy, z, rot)
                iv = [(-40, -29, h), (29, 40, h)]
            elif g == "arc":
                P(f"mur{H}_arc", cx, cy, z, rot)
                iv = [(-40, -30, h), (30, 40, h)]
            elif g == "porte":
                P(f"mur{H}_porte", cx, cy, z, rot)
                l = {1: 12, 2: 16, "S": 10}[H]
                iv = [(-40, -l, h), (l, 40, h)]
            elif g == "fen":
                c = u if not ouverts[0] else v
                dedans = c is v if s == "V" else c is u  # la face -Y de la pièce regarde la salle
                P(f"mur{H}_fen{c['pal']}", cx, cy, z, rot if dedans else rot + 180)
                iv = [(-40, 40, h)]
            else:
                P(f"mur{H}_plein", cx, cy, z, rot)
                iv = [(-40, 40, h)]
            self.murs.append((g, H, i, j, s, u, v, ouverts))
            c = cy if s == "V" else cx
            for a, b, hh in iv:
                solides.setdefault((s, i if s == "V" else j, hh), []).append((c + a, c + b))
            if g != "grille":
                for vtx in ((i, j), (i, j + 1) if s == "V" else (i + 1, j)):
                    sommets.setdefault(vtx, []).append((s, g, H, ouverts, i, j))
        for (s, n, hh), iv in solides.items():  # longues boîtes de collision
            iv.sort()
            fus = [list(iv[0])]
            for a, b in iv[1:]:
                if a <= fus[-1][1] + 0.01 and b - fus[-1][0] < 2000:
                    fus[-1][1] = max(b, fus[-1][1])
                else:
                    fus.append([a, b])
            for a, b in fus:
                C(*((n * M - 4, n * M + 4, a, b) if s == "V" else (a, b, n * M - 4, n * M + 4)), z, z + hh)
        # piliers, pilastres, contreforts
        tous = {(i + a, j + b) for i, j in self.cases for a in (0, 1) for b in (0, 1)}
        for (i, j) in sorted(tous):
            aut = [self.cases.get((i - a, j - b)) for a in (0, 1) for b in (0, 1)]
            if (i, j) in sommets:
                H = max((q[2] for q in sommets[(i, j)]), key=lambda q: HAUT[q])
                if any(c and c["H"] in ("G", "T") for c in aut):
                    if any(c and c["H"] == "T" for c in aut) or H == 1:
                        continue
                P(f"pilastre_{H}", i * M, j * M, z)
                C(i * M - 6.5, i * M + 6.5, j * M - 6.5, j * M + 6.5, z, z + 50)
                if H == "S":
                    continue
                for s, g, h2, ouverts, ei, ej in sommets[(i, j)]:
                    if g not in ("fen", "cloitre", "porte") or not any(ouverts):
                        continue
                    n = -1 if ouverts[0] else 1  # côté dehors
                    dehors = (i + n, j) if s == "V" else (i, j + n)
                    # un mur qui continue vers le dehors rend le contrefort inutile
                    if s == "V":
                        gene = (i if n > 0 else i - 1, j, "H") in D
                        rot = 90 if n > 0 else -90
                    else:
                        gene = (i, j if n > 0 else j - 1, "V") in D
                        rot = 180 if n > 0 else 0
                    cle_ = (i, j, rot)
                    if gene or cle_ in self.__dict__.setdefault("ctf", set()):
                        continue
                    self.ctf.add(cle_)
                    P(f"contrefort_{h2}", i * M, j * M, z, rot)
            else:
                c = aut[0]
                if not c or any(q is not c for q in aut) or c["H"] not in (1, 2, "S") or not c["voute"]:
                    continue
                if c["large"] == "x" and (i - c["i0"]) % 2 or c["large"] == "y" and (j - c["j0"]) % 2:
                    continue
                if (i, j) in SANS_PILIER:
                    continue
                P(f"pilier_{c['H']}", i * M, j * M, z)
                C(i * M - 7, i * M + 7, j * M - 7, j * M + 7, z, z + 50)
        # sols, voûtes, toits
        for (i, j), c in sorted(self.cases.items()):
            x, y, H = (i + 0.5) * M, (j + 0.5) * M, c["H"]
            if c["sol"] and (i, j) not in TREMIES.get(z, ()):
                P(c["sol"], x, y, z)
            if H not in (1, 2, "S") or not c["voute"] or (i, j) in SANS_VOUTE:
                continue
            if H == "S":
                if (i, j) not in TREMIES.get("v%d" % z, ()):
                    P("voute_cave", x, y, z)
                continue
            if c["large"] == "x":
                if (i - c["i0"]) % 2 == 0:
                    P("voute_large", x + 40, y, z)
            elif c["large"] == "y":
                if (j - c["j0"]) % 2 == 0:
                    P("voute_large", x, y + 40, z, 90)
            else:
                P(f"voute_{H}", x, y, z)
            t = c["toit"]
            if t == "plat":
                P("terrasse", x, y, z + HAUT[H] - 2)
            else:
                P("toit", x, y, z + HAUT[H], 90 if t == "x" else 0)
                for n in (-1, 1):
                    q = self.cases.get((i + n, j) if t == "x" else (i, j + n))
                    if not q or q["H"] != H or q["toit"] != t:
                        P("pignon", x + (40 * n if t == "x" else 0), y + (40 * n if t == "y" else 0), z + HAUT[H],
                          90 if t == "x" else 0)


def rectangles(x0, x1, y0, y1, trous):
    """Découpe un rectangle troué en rectangles pleins (tranches selon Y)."""
    ys = sorted({y0, y1, *[min(max(v, y0), y1) for t in trous for v in t[2:]]})
    r = []
    for a, b in zip(ys, ys[1:]):
        x = x0
        for t in sorted(t for t in trous if t[2] < b and t[3] > a):
            if t[0] > x:
                r.append((x, t[0], a, b))
            x = max(x, t[1])
        if x < x1:
            r.append((x, x1, a, b))
    out = []
    for q in r:  # fusionne les tranches identiques qui se suivent
        if out and out[-1][:2] == q[:2] and out[-1][3] == q[2]:
            out[-1] = (*out[-1][:3], q[3])
        else:
            out.append(q)
    return out


def plancher(x0, x1, y0, y1, z, ep, trous=()):
    for a, b, c, d in rectangles(x0, x1, y0, y1, list(trous)):
        n, m = math.ceil((b - a) / 2000), math.ceil((d - c) / 2000)
        for i in range(n):
            for j in range(m):
                C(a + (b - a) * i / n, a + (b - a) * (i + 1) / n, c + (d - c) * j / m, c + (d - c) * (j + 1) / m, z - ep, z)


SANS_PILIER, SANS_VOUTE = {(0, 11), (0, 13)}, {(i, j) for i in (-1, 0) for j in (10, 11)}
# descentes : (i, j du bas, sens, niveau de départ) ; deux cases, on descend vers +Y (sens 1) ou -Y (sens -1)
DESCENTES = [(-3, 6, 1, 0.0, "descente"), (2, 6, 1, 0.0, "descente"), (-3, 4, -1, CRY, "descente"),
             (2, 4, -1, CRY, "descente"), (5, -9, 1, 0.0, "descente"), (5, -7, 1, CRY, "descente")]
TREMIES, TROUS = {}, {}
for i, j, s, z, nom in DESCENTES:
    TREMIES.setdefault(z, set()).update({(i, j), (i, j + 1)})
    TREMIES.setdefault("v%d" % (z - 56), set()).update({(i, j), (i, j + 1)})
    x, y = (i + 0.5) * M, (j + 1) * M
    P(nom, x, y, z, 0 if s > 0 else 180)
    TROUS.setdefault(z, []).append((x - 20, x + 20, y - 56, y + 60) if s > 0 else (x - 20, x + 20, y - 60, y + 56))

R = Niveau(0.0)
S_ = R.salle
S_("Tour du Guet", -3, -1, -14, -12, "T", sol="dalle_nef")
S_("Tour des Cloches", 1, 3, -14, -12, "T", sol="dalle_nef")
for q in ((-1, 1, -14, 10), (-7, -1, 3, 5), (1, 7, 3, 5)):
    S_("Grand vaisseau", *q, "G", sol="dalle_nef")
for q in ((-3, -1, -12, 3), (1, 3, -12, 3), (-7, -3, 2, 3), (3, 7, 2, 3), (-7, -1, 5, 6), (1, 7, 5, 6), (-3, -1, 6, 12),
          (1, 3, 6, 12), (-1, 1, 10, 12)):
    S_("Bas-côtés", *q, 2, "plat", "dalle_nef")
NOMS_CHAPELLES = ("de l'Enclume", "du Premier Marteau", "des Trempeurs", "de la Lame Brisée", "des Verriers", "du Charbon Blanc",
                  "des Voyageurs", "de l'Eau Lustrale", "des Orfèvres", "du Fer Doux", "des Veilleuses", "du Long Hiver",
                  "des Apprentis", "de la Clé", "des Mineurs", "du Soufflet", "des Fiancés", "de la Cendre Claire",
                  "des Graveurs", "du Serment", "des Marins", "de la Scorie", "des Bâtisseurs", "du Rempart",
                  "des Sourciers", "de l'Étincelle", "des Absents", "du Retour", "de la Nuit Rouge", "des Moissons",
                  "de la Première Lueur", "du Silence", "des Cloches", "de la Patience", "des Forges Froides", "du Grand Feu",
                  "des Échansons", "de l'Aiguille", "des Lampistes", "du Dernier Coup")
chapelles = []
for i in (-4, 3):
    for j in list(range(-12, 2)) + list(range(6, 12)):
        n = f"Chapelle {NOMS_CHAPELLES[len(chapelles)]}"
        S_(n, i, i + 1, j, j + 1, 1, "plat", "dalle_nef", "A" if j % 2 else "B")
        chapelles.append((n, i, j))
        R.ouvrir(*((i, j) if i < 0 else (i - 1, j)), "E", "chapelle")
S_("Chapelle du Guet", -4, -3, -14, -12, 1, "plat", "dalle_nef")
S_("Chapelle des Sonneurs", 3, 4, -14, -12, 1, "plat", "dalle_nef", "B")
S_("Chapelle de l'Aube", -1, 1, 12, 14, 2, "y", "dalle_palais", "B", "x")
S_("Chapelle des Reliques", -4, -1, 12, 14, 1, "x", "dalle_nef", "A")
S_("Chapelle des Compagnons", 1, 4, 12, 14, 1, "x", "dalle_nef", "B")
# sud-ouest : le clergé
S_("Jardin du Grand Cloître", -11, -5, -10, -4, "O", sol="pelouse")
for q in ((-12, -4, -11, -10), (-12, -4, -4, -3), (-12, -11, -10, -4), (-5, -4, -10, -4)):
    S_("Grand Cloître", *q, 1, "plat")
S_("Baptistère", -7, -4, -14, -11, 2, "y", "dalle_palais")
S_("Hospice des Pèlerins", -14, -7, -14, -11, 1, "x", "dalle_pierre", "B")
S_("Réfectoire", -14, -12, -11, -6, 2, "y", "dalle_bois", "A", "x")
S_("Cuisines", -14, -12, -6, -3, 1, "y", "dalle_pierre", "B")
S_("Salle capitulaire", -8, -4, -3, 1, 2, "y", "dalle_palais", "A", "x")
S_("Dortoir des Veilleurs", -14, -8, -3, 1, 1, "x", "dalle_bois", "A")
S_("Galerie des Processions", -14, -4, 1, 2, 1, "x", "dalle_nef", "B")
S_("Parvis des Forgerons", -14, -7, 2, 6, "O", sol="pelouse")
# nord-ouest : le savoir et le culte
S_("Bibliothèque capitulaire", -14, -9, 6, 10, 2, "x", "dalle_bois", "A", "y")
S_("Jardin des Simples", -8, -4, 7, 10, "O", sol="pelouse")
S_("Galerie des Simples", -9, -4, 6, 7, 1, "plat")
S_("Galerie des Simples", -9, -8, 7, 10, 1, "plat")
S_("Scriptorium", -14, -10, 10, 14, 1, "y", "dalle_bois", "B")
S_("Trésor", -10, -7, 10, 14, 1, "y", "dalle_palais", "A")
S_("Sacristie", -7, -4, 10, 14, 1, "y", "dalle_palais", "B")
# sud-est : le palais du Primat
S_("Salle des Gardes", 4, 7, -14, -11, 1, "x", "dalle_pierre", "B")
S_("Grand Vestibule", 7, 11, -14, -11, 2, "y", "dalle_palais", "B", "x")
S_("Salle des Banquets", 11, 14, -14, -11, 1, "x", "dalle_bois", "A")
S_("Cour d'honneur", 5, 11, -11, -5, "O", sol="pelouse")
S_("Galerie des Portraits", 4, 5, -11, -5, 1, "plat", "dalle_palais")
S_("Salle du Trône", 11, 14, -11, -3, 2, "y", "dalle_palais", "B")
S_("Galerie du Primat", 4, 11, -5, -4, 1, "plat", "dalle_palais", "B")
S_("Chambre du Primat", 4, 7, -4, -1, 1, "x", "dalle_bois", "A")
S_("Cabinet du Primat", 7, 9, -4, -1, 1, "y", "dalle_bois", "B")
S_("Thermes", 9, 11, -4, -1, 1, "y", "dalle_palais", "A")
S_("Oratoire privé", 11, 14, -3, -1, 1, "x", "dalle_palais", "A")
S_("Archives", 4, 9, -1, 2, 1, "x", "dalle_bois", "A")
S_("Salle des Cartes", 9, 14, -1, 2, 1, "x", "dalle_bois", "B")
S_("Parvis des Fondeurs", 7, 14, 2, 6, "O", sol="pelouse")
# nord-est : les morts et le feu
S_("Jardin des Cendres", 4, 8, 7, 10, "O", sol="pelouse")
S_("Galerie des Cendres", 4, 9, 6, 7, 1, "plat")
S_("Galerie des Cendres", 8, 9, 7, 10, 1, "plat")
S_("Nécropole des Maîtres", 9, 14, 6, 10, 2, "x", "dalle_nef", "A", "y")
S_("Atelier des Verriers", 4, 7, 10, 14, 1, "y", "dalle_pierre", "A")
S_("Fonderie des Cloches", 7, 10, 10, 14, 1, "y", "dalle_pierre", "B")
S_("Grande Forge sacrée", 10, 14, 10, 14, 2, "y", "dalle_pierre", "B", "x")

for i, j, c, *g in (
        (-4, -13, "N"), (3, -13, "N"), (-1, 11, "N", "arc"), (0, 11, "N", "arc"), (-2, 12, "E", "arc"), (0, 12, "E", "arc"),
        (-3, 11, "N", "arc"), (2, 11, "N", "arc"),
        # cloître
        (-5, -8, "E"), (-5, -5, "E"), (-6, -12, "N"), (-10, -12, "N"), (-13, -9, "E"), (-13, -5, "E"), (-7, -4, "N"), (-6, -4, "N"),
        (-10, -4, "N"), (-8, -13, "E"), (-13, -7, "N"), (-13, -12, "N"), (-9, -1, "E"), (-7, 0, "N"), (-11, 0, "N"),
        (-5, 1, "E", "arc"), (-6, 1, "N", "arc"), (-10, 1, "N"), (-14, 1, "N"), (-11, -15, "N"), (-6, -15, "N"),
        # nord-ouest
        (-6, 5, "N", "arc"), (-11, 5, "N"), (-10, 6, "E"), (-10, 8, "E"), (-12, 9, "N"), (-9, 9, "N"), (-11, 12, "E"), (-8, 12, "E"),
        (-5, 9, "N"), (-5, 12, "E"),
        # palais
        (3, -8, "E"), (3, -5, "E"), (4, -12, "N"), (6, -13, "E"), (10, -13, "E"), (12, -12, "N"), (8, -15, "N"), (9, -15, "N"),
        (8, -12, "N", "porte"), (9, -12, "N", "porte"), (4, -5, "E"), (10, -5, "E"), (5, -5, "N"), (7, -5, "N"), (9, -5, "N"),
        (4, -6, "N", "arc"), (6, -3, "E"), (8, -3, "E"), (12, -4, "N"), (5, -2, "N"), (12, -2, "N"), (8, 0, "E"), (5, 1, "N", "arc"),
        (10, 1, "N"),
        # nord-est
        (5, 5, "N", "arc"), (10, 5, "N"), (8, 6, "E"), (8, 8, "E"), (11, 9, "N"), (8, 9, "N"), (9, 12, "E"), (6, 12, "E"), (4, 9, "N"),
        (3, 12, "E")):
    R.ouvrir(i, j, c, *g)
for i in range(-11, -5):  # arcades du cloître
    R.ouvrir(i, -11, "N", "cloitre")
    R.ouvrir(i, -5, "N", "cloitre")
for j in range(-10, -4):
    R.ouvrir(-12, j, "E", "cloitre")
    R.ouvrir(-6, j, "E", "cloitre")
    R.ouvrir(4, j, "E", "cloitre")
R.ouvrir(4, -11, "E", "fen")
for i in range(5, 11):
    R.ouvrir(i, -6, "N", "cloitre")
for a in (-8, 4):
    for i in range(a, a + 4):
        R.ouvrir(i, 6, "N", "cloitre")
for j in (7, 8, 9):
    R.ouvrir(-9, j, "E", "cloitre")
    R.ouvrir(7, j, "E", "cloitre")
for j in (2, 3, 4, 5):  # grilles des deux parvis latéraux, ouvertes dans l'axe
    R.ouvrir(-15, j, "E", "grille" if j in (2, 5) else "rien")
    R.ouvrir(13, j, "E", "grille" if j in (2, 5) else "rien")

CRYPTE = Niveau(CRY)
S_ = CRYPTE.salle
S_("Crypte des Fondateurs", -3, 3, 4, 10, "S", sol="dalle_cave")
S_("Ossuaire", -5, -3, 6, 10, "S", sol="dalle_cave")
S_("Salle des Urnes", 3, 5, 6, 10, "S", sol="dalle_cave")
S_("Chambre du Puits", 5, 6, -7, -5, "S", sol="dalle_cave")
for i in (-4, 2):
    for j in (8, 9):
        CRYPTE.ouvrir(i, j, "E", "arc")
S_("Cage du Puits", 5, 6, -9, -7, "S", sol="dalle_cave")
CRYPTE.ouvrir(5, -8, "N", "arc")

PRISON = Niveau(PRI)
S_ = PRISON.salle
S_("Cage ouest", -3, -2, 4, 6, "S", sol="dalle_cave")
S_("Cage est", 2, 3, 4, 6, "S", sol="dalle_cave")
S_("Poste de garde", -3, 3, 2, 4, "S", sol="dalle_cave")
S_("Armurerie des geôliers", -3, -1, 0, 2, "S", sol="dalle_cave")
S_("Salle des Aveux", 1, 3, 0, 2, "S", sol="dalle_cave")
S_("Galerie des Fers", -1, 1, -4, 2, "S", sol="dalle_cave", voute=False)
S_("Fosse du Silence", -1, 1, -7, -4, "S", sol="dalle_cave")
S_("Isolement ouest", -2, -1, -7, -4, "S", sol="dalle_cave")
S_("Isolement est", 1, 2, -7, -5, "S", sol="dalle_cave")
S_("Égout", 1, 5, -5, -4, "S", sol=None, voute=False)
S_("Cage de l'égout", 5, 6, -7, -4, "S", sol="dalle_cave")
for i, j, c, g in ((-3, 3, "N", "arc"), (2, 3, "N", "arc"), (-1, 1, "N", "arc"), (0, 1, "N", "arc"), (-2, 1, "N", "porte"),
                   (1, 1, "N", "porte"), (-1, -5, "N", "arc"), (0, -5, "N", "arc"), (0, -5, "E", "porte"), (4, -5, "E", "porte")):
    PRISON.ouvrir(i, j, c, g)
for j in range(-7, -4):
    PRISON.ouvrir(-2, j, "E", "rien")
for j in (-7, -6):
    PRISON.ouvrir(0, j, "E", "rien")

for n in (R, CRYPTE, PRISON):
    n.batir()

# --- planchers et volumes creusés --------------------------------------------
plancher(-1140, 1140, -1140, 1140, 0, 6, TROUS[0.0])


def creuse(a, b, c, d, z0, z1):
    bat.creuser(((a + b) / 2, (c + d) / 2, (z0 + z1) / 2 + Z), (b - a, d - c, z1 - z0))


for a, b, c, d in ((-240, 240, 320, 800), (-400, -240, 480, 800), (240, 400, 480, 800), (400, 480, -720, -400)):
    plancher(a, b, c, d, CRY, 3, [t for t in TROUS[CRY] if a <= t[0] < b])
    creuse(a, b, c, d, CRY - 4, -Z)
for a, b, c, d in ((-240, 240, 0, 480), (-80, 80, -320, 0), (-160, 160, -560, -320), (160, 480, -400, -320),
                   (400, 480, -560, -400)):
    plancher(a, b, c, d, PRI, 4)
    creuse(a, b, c, d, PRI - 5, PRI + 53)

# --- podium ------------------------------------------------------------------
for n in range(-14, 14):
    c = (n + 0.5) * M
    for rot, (x, y), ouvert in ((0, (c, -1140), -4 <= n <= 3 or n in (8, 9, -11, -6)), (180, (c, 1140), False),
                                (-90, (-1140, c), n in (3, 4)), (90, (1140, c), n in (3, 4))):
        P("perron" if ouvert else "bordure", x, y, 0, rot)

# --- grand vaisseau ----------------------------------------------------------
for j in range(-14, 10):
    P("voute_nef", 0, (j + 0.5) * M) if j not in (3, 4) else None
    P("toit_nef", 0, (j + 0.5) * M, HN) if j not in (3, 4) else None
for j in range(-12, 10):
    if j in (3, 4):
        continue
    for s, pal in ((-1, "A"), (1, "B")):
        rot = 90 if s < 0 else -90
        y = (j + 0.5) * M
        P("nef_bas", s * 80, y, 0, rot)
        P("triforium_porte" if j == -12 else "triforium" if j < 3 else "triforium_aveugle", s * 80, y, 0, rot)
        P(f"nef_haut{pal}", s * 80, y, 0, rot)
for i in list(range(-7, -1)) + list(range(1, 7)):
    x = (i + 0.5) * M
    P("voute_nef", x, 320, 0, 90)
    P("toit_nef", x, 320, HN, 90)
    for y, rot in ((240, 180), (400, 0)):
        P("nef_bas", x, y, 0, rot)
        P("triforium_aveugle", x, y, 0, rot)
        P(f"nef_haut{'A' if rot else 'B'}", x, y, 0, rot)
for v in range(-14, 11):  # piles au sol
    if v not in (3, 5) and -12 <= v:
        for s in (-1, 1):
            C(s * 80 - 9, s * 80 + 9, v * M - 11.5, v * M + 11.5, 0, 160)
for v in (-7, -6, -5, -4, -3, -2, 2, 3, 4, 5, 6, 7):
    for y in (240, 400):
        C(v * M - 11.5, v * M + 11.5, y - 9, y + 9, 0, 160)
for v in range(-11, 3):
    for s in (-1, 1):
        P("arc_boutant", s * 80, v * M, 0, 0 if s > 0 else 180)
for v in range(6, 11):
    for s in (-1, 1):
        P("arc_boutant", s * 80, v * M, 0, 0 if s > 0 else 180)
for x, y, rot in ((0, -1120, 0), (-560, 320, -90), (560, 320, 90)):
    P("facade_portail", x, y, 0, rot)
    P("facade_rose", x, y, 0, rot)
    P("pignon_nef", x, y, HN, rot)
for s in (-1, 1):  # croisée
    P("lanterne", 0, 320 + 80 * s, 0, 0 if s < 0 else 180)
    P("lanterne", 80 * s, 320, 0, 90 if s > 0 else -90)
    for t in (-1, 1):
        P("pilier_croisee", 80 * s, 320 + 80 * t)
P("fleche", 0, 320, 84)
for s in (-1, 1):
    P("voute_large", 0, 920) if s > 0 else None
    P("terrasse", 40 * s, 920, HAUT[2] - 2)
for a in (-45, 0, 45):  # abside : pans tournés vers l'extérieur
    x, y = tourner(0, 80, a)
    P("abside_pan", x, 800 + y, 0, a)
P("abside_voute", 0, 800)

# --- tribunes et orgue ---------------------------------------------------------
for j in range(-12, 3):
    for s in (-1, 1):
        for nom, x in (("tribune_sol", 120), ("tribune_toit", 120), ("tribune_mur", 160)):
            P(nom, s * x, (j + 0.5) * M, 0, 90 if nom == "tribune_mur" else 0)
for s in (-1, 1):
    C(min(s * 80, s * 160), max(s * 80, s * 160), -960, 240, TRIB - 4, TRIB)
    C(s * 160 - 4, s * 160 + 4, -960, 240, TRIB, TRIB + 80)
    C(s * 80 - 2, s * 80 + 2, -880, 240, TRIB, TRIB + 12)
    P("tribune_mur", s * 120, 240)
    C(min(s * 80, s * 160), max(s * 80, s * 160), 236, 244, TRIB, TRIB + 80)
    for v in range(-12, 4):
        C(s * 80 - 5, s * 80 + 5, v * M - 5, v * M + 5, TRIB, TRIB + 60)
for j in range(-14, -11):
    for s in (-1, 1):
        P("tribune_sol", s * 40, (j + 0.5) * M)
    P("voute_large", 0, (j + 0.5) * M, 6)
C(-80, 80, -1120, -880, TRIB - 4, TRIB)
C(-80, 80, -881.5, -878.5, TRIB, TRIB + 7)
for x in range(-70, 80, 20):
    P("garde_corps", x, -880, TRIB)
C(-80, 80, -1126, -1114, TRIB, HN)

# --- tours ---------------------------------------------------------------------
for s in (-1, 1):
    cx, cy = 160 * s, -1040
    for nom, x, y, rot in (("tour_portail", cx, cy - 80, 0), ("tour_etage", cx, cy - 80, 0), ("tour_arcs", cx, cy + 80, 180),
                           ("tour_mur", cx - 80 * s, cy, 90), ("tour_mur", cx + 80 * s, cy, 90),
                           ("tour_etage", cx - 80 * s, cy, -90 * s), ("tour_etage", cx + 80 * s, cy, 90 * s)):
        P(nom, x, y, 0, rot)
    for r in range(4):
        x, y = tourner(0, -80, 90 * r)
        P("tour_beffroi", cx + x, cy + y, 0, 90 * r)
        x, y = tourner(80, 80, 90 * r)
        P("tour_angle", cx + x, cy + y)
        C(cx + x - 13, cx + x + 13, cy + y - 13, cy + y + 13, 0, 440)
    P("tour_couronne", cx, cy)
    # murs pleins au-dessus du sol des tribunes (les portes restent ouvertes côté nef)
    for z0, z1 in ((TRIB, BEFFROI), (BEFFROI, 460)):
        C(cx - 80, cx + 80, cy - 86, cy - 74, z0, z1)
        C(cx - 85, cx - 75, cy - 80, cy + 80, z0, z1)
        C(cx + 75, cx + 85, cy - 80, cy + 80, z0, z1)
    C(cx - 80, cx + 80, cy + 75, cy + 85, BEFFROI, 460)
    for a, b in ((-80, -49), (-31, 31), (49, 80)):
        C(cx + a, cx + b, cy + 75, cy + 85, TRIB, BEFFROI)
    e = s  # l'escalier part du mur extérieur
    d = (40 * e + cx)
    C(d - 9, d + 9, cy + 75, cy + 85, TRIB, TRIB + 40)  # porte condamnée vers les toits
    # volées : (centre bas, rotation, z)
    q = 66
    trajet = [(e * q, 56, 180), (e * 56, -q, 90 * e), (-e * q, -56, 0), (-e * 56, q, -90 * e)]
    for n in range(3):
        x, y, rot = trajet[n]
        P("volee", cx + x, cy + y, 56 * n, rot)
        if n:
            P("palier", cx + trajet[n][0] + (e * 10 if n == 1 else 0), cy + trajet[n][1] - (10 if n == 2 else 0), 56 * n)
    for n in range(4):
        x, y, rot = trajet[n]
        P("volee", cx + x, cy + y, TRIB + 56 * n, rot)
        if n:
            dx, dy = {1: (e * 10, 0), 2: (0, -10), 3: (-e * 10, 0)}[n]
            P("palier", cx + x + dx, cy + y + dy, TRIB + 56 * n)
    # sols des étages
    for z, (hx0, hx1, hy0, hy1) in ((TRIB, sorted((-e * 56, -e * 76)) + [-56, 56]), (BEFFROI, [-56, 56, 56, 76])):
        plancher(cx - 78, cx + 78, cy - 78, cy + 78, z, 4, [(cx + hx0, cx + hx1, cy + hy0, cy + hy1)])
        P("tour_sol", cx, cy, z, 0 if z == BEFFROI else 90 * e)
    x = cx - e * 55
    for y in (-46, -26, -6, 14, 34):
        P("garde_corps", x, cy + y, TRIB, 90)
    P("garde_corps", cx - e * 66, cy - 57, TRIB)
    for x in (-46, -26, -6, 14, 34):
        P("garde_corps", cx + x, cy + 55, BEFFROI)
    P("garde_corps", cx - e * 57, cy + 66, BEFFROI, 90)


# =============================================================================
# AMEUBLEMENT
# =============================================================================
RECUL = dict(autel=9, cheminee=5.2, fourneau=6.2, armoire=2.8, chapier=6.2, rayon=4.2, ratelier=2.2, gradins=8.6, urnes=3.2,
             coffre_cles=2.2, confessionnal=4.2, stalles=8.2, armures=2.6, statue_marteau=5, statue_flamme=5, statue_livre=5,
             statue_epee=5, provisions=9, etabli=4.4, table_vitrail=12.2, banc_pierre=2.4, porte_cierges=3, vitrine=3.6)
STATUES = ("statue_marteau", "statue_flamme", "statue_livre", "statue_epee")
for niv in (R, CRYPTE, PRISON):
    niv.pleins = {(i, j, s) for g, H, i, j, s, u, v, o in niv.murs if g == "plein"}
    niv.fenetres = {(i, j, s) for g, H, i, j, s, u, v, o in niv.murs if g == "fen"}


HAUTS, OCCUPES = ("cheminee", "armoire", "fourneau", "table_vitrail"), set()


def tremies(niv):
    return TREMIES.get(niv.z, set()) | TREMIES.get("v%d" % niv.z, set())


def meubler(niv, nom, sol=(), mur=(), lustre=None, hl=52, sauf=(), rots=(0, 180), pas_mur=1, d=19):
    """Remplit une salle travée par travée. sol : pièces de quart de travée ; mur : pièces adossées (dos vers +Y).
    sauf : cases laissées à un aménagement particulier. Les axes des travées restent libres (portes)."""
    s, rnd = niv.salles[nom], random.Random("salle " + nom)
    z, cases, trem = niv.z, set(s["cases"]), tremies(niv)
    ns, nm = 0, 0
    for i, j in sorted(cases):
        if (i, j) in trem:
            continue
        x, y = (i + 0.5) * M, (j + 0.5) * M
        if lustre and (i + j) % 2 == 0:
            P(lustre, x, y, z + hl)
        if (i, j) in sauf:
            continue
        for sx in (-1, 1):
            for sy in (-1, 1):
                murs_ = [(dx, dy) for dx, dy, a in ((sx, 0, (i + (sx > 0), j, "V")), (0, sy, (i, j + (sy > 0), "H")))
                         if a in niv.pleins]
                if murs_ and mur:
                    nm += 1
                    if nm % pas_mur == 0:
                        dx, dy = murs_[nm % len(murs_)]
                        n = mur[nm // pas_mur % len(mur)]
                        e, f = 35.4 - RECUL[n], d
                        if n in HAUTS:  # pièce haute : au milieu du pan, à la place du décor
                            cle_ = (z, i + (dx > 0), j, "V", dx) if dx else (z, i, j + (dy > 0), "H", dy)
                            if cle_ in OCCUPES:
                                n, e = "vitrine", 35.4 - RECUL["vitrine"]
                            else:
                                OCCUPES.add(cle_)
                                f = 0
                        px, py = (dx * e, sy * f) if dx else (sx * f, dy * e)
                        P(n, x + px, y + py, z, {(1, 0): -90, (-1, 0): 90, (0, 1): 0, (0, -1): 180}[(dx, dy)])
                        continue
                if sol:
                    P(sol[ns % len(sol)], x + sx * d, y + sy * d, z, rnd.choice(rots))
                    ns += 1


def galerie(niv, nom, pieces, lustre="lustre_1", hl=52, d=30):
    """Galeries d'une travée : objets adossés aux murs, de part et d'autre de l'axe."""
    n = 0
    for i, j in niv.salles[nom]["cases"]:
        x, y = (i + 0.5) * M, (j + 0.5) * M
        if (i + j) % 2 == 0:
            P(lustre, x, y, niv.z + hl)
        for dx, dy, a, rot in ((1, 0, (i + 1, j, "V"), -90), (-1, 0, (i, j, "V"), 90), (0, 1, (i, j + 1, "H"), 0),
                               (0, -1, (i, j, "H"), 180)):
            if a in niv.pleins or a in niv.fenetres:
                for t in (-1, 1):
                    P(pieces[n % len(pieces)], x + dx * d + dy * t * 26, y + dy * d + dx * t * 26, niv.z, rot)
                    n += 1


# --- décors des murs aveugles ---------------------------------------------------
A_, B_, NA, TA, TB, RE, FR = ("deco_fresque_a", "deco_fresque_b", "deco_niche_a", "deco_tapisserie_a",
                                  "deco_tapisserie_b", "deco_relief", "deco_frise")
TX, LI, OU, CR, CF, CX = "deco_tableaux", "deco_livres", "deco_outils", "deco_cave_relief", "deco_cave_fresque", "deco_cave_fers"
THEMES = {
    "Hospice": (A_, NA, TB, RE), "Réfectoire": (TA, FR, B_), "Cuisines": ("deco_cuisine",), "Salle cap": (FR, NA, TA),
    "Dortoir": (TB, A_, TX), "Galerie des Proc": (RE, A_, NA, TA, FR, NA), "Biblioth": (LI,), "Scriptorium": (LI, B_, LI),
    "Trésor": (TA, TX, NA), "Sacristie": (TX, NA, TB), "Salle des Gardes": (TA, OU, FR), "Grand Vest": (TB, NA, TX),
    "Salle des Banq": (TA, TX, B_), "Galerie des Port": (TX,), "Salle du Trône": (TA, NA, FR), "Galerie du": (TX, TB, NA),
    "Chambre": (TX, TB), "Cabinet": (LI, TX), "Thermes": (A_, RE), "Oratoire": (B_, NA), "Archives": (LI,),
    "Salle des Cartes": (B_, LI, TX), "Atelier": (OU, A_), "Fonderie": (OU, FR), "Grande Forge": (OU, FR, RE),
    "Nécropole": (NA, RE, NA, FR), "Ossuaire": ("deco_ossuaire",), "Crypte": (CR, CF), "Salle des Urnes": (CF, CR),
    "Poste": (CX, CF, CR), "Armurerie": (CX,), "Salle des Aveux": (CF, CX), "Fosse": (CR, CX), "Isolement": (), "Égout": (),
    "Galerie des Fers": (), "Cage": (CR,), "Chambre du P": (CF,)}
# --- grande nef, transept, chœur ------------------------------------------------
for j in range(-11, 3):
    y = (j + 0.5) * M
    for s in (-1, 1):
        for dy in (-20, 20):
            P("bancs", s * 28, y + dy)
        P("candelabre", s * 53, y)
        P("banniere_a" if j % 2 else "banniere_b", s * 68.5, j * M, 158, 90)
        P("statue_console" if (j + s) % 2 else "statue_console_b", s * 71, j * M, 0, 90 if s < 0 else -90)
    if j % 2:
        P("lustre_nef", 0, y, 124)
for j in range(-14, 3):
    P("tapis_nef", 0, (j + 0.5) * M)
for s in (-1, 1):  # narthex, sous l'orgue
    P("vasque", s * 45, -1000)
    P("statue_flamme" if s < 0 else "statue_marteau", s * 62, -1060, 0, 90 if s < 0 else -90)
    P("porte_cierges", s * 62, -1030, 0, 90 if s < 0 else -90)
    P("vitrine", s * 45, -925, 0, 90)
    P(TA, s * 79, -1080, 0, 90 if s < 0 else -90)
    P(RE, s * 79, -1003, 0, 90 if s < 0 else -90)
    P("lustre_2", s * 30, -1040, 62)
P("chaire", -57, 126, 0, 90)
for i in list(range(-7, -1)) + list(range(1, 7)):
    x, s = (i + 0.5) * M, 1 if i >= 0 else -1
    P("tapis_nef", x, 320, 0, 90)
    if abs(x) < 460:
        for t in (-1, 1):
            for dx in (-20, 20):
                P("bancs", x + dx, 320 + t * 28, 0, 90 * s)
            P("candelabre", x, 320 + t * 53)
    if i % 2:
        P("lustre_nef", x, 320, 124)
for v in (2, 3, 4, 5, 6):
    for s in (-1, 1):
        for t in (-1, 1):
            P("banniere_b" if v % 2 else "banniere_a", s * v * M, 320 + t * 68.5, 158)
            P("statue_console" if v % 2 else "statue_console_b", s * v * M, 320 + t * 71, 0, 0 if t > 0 else 180)
for s in (-1, 1):
    P("colosse", s * 498, 320, 0, -90 * s)
    for t in (-1, 1):
        P("vasque", s * 530, 320 + 58 * t)
        P("vasque", s * 48, 320 + 48 * t)
        P("candelabre", s * 24, 320 + 24 * t)
        P("statue_livre" if t > 0 else "statue_epee", s * 462, 320 + 56 * t, 0, 0 if t > 0 else 180)
P("lustre_nef", 0, 320, 252)
P("jube", 0, 400)
P("tapis_salon", 0, 320)
for j in range(5, 10):
    P("tapis_nef", 0, (j + 0.5) * M)
    for s in (-1, 1):
        P("banniere_a", s * 68.5, j * M, 158, 90)
        P("statue_console" if (j + s) % 2 else "statue_console_b", s * 71, j * M, 0, 90 if s < 0 else -90)
    if j % 2:
        P("lustre_nef", 0, (j + 0.25) * M, 124)
for s in (-1, 1):
    for n in range(6):
        P("stalles", s * 58, 450 + 41 * n, 0, 90 if s < 0 else -90)
    for y in (430, 540, 600, 700):
        P("candelabre", s * 22, y)
    P("statue_flamme", s * 58, 715, 0, 90 if s < 0 else -90)
    P("porte_cierges", s * 52, 742, 0, 90 if s < 0 else -90)
P("lutrin", 0, 500)
P("lutrin", 0, 640, 0, 180)

# --- bas-côtés : un objet entre deux piles, à chaque travée -----------------------
suite = ("confessionnal", "tombeau", "vitrine", "statue_marteau", "confessionnal", "vasque", "tombeau", "statue_livre")
n = 0
for j in list(range(-12, 2)) + list(range(6, 11)):
    for s in (-1, 1):
        y = (j + 0.5) * M
        if j in (6, 7):
            P("candelabre", s * 118, y)
            continue
        P(suite[(n + (3 if s > 0 else 0)) % len(suite)], s * 160, y, 0, 90 if s < 0 else -90)
        P("tapis_nef", s * 119, y)
        if j % 2:
            P("lustre_2", s * 120, y, 62)
        else:
            P("banc_pierre", s * 214, y + 24, 0, 90)
            P("porte_cierges", s * 215, y - 24, 0, -90 * s)
    n += 1
for s in (-1, 1):
    for i in range(3, 7):
        x = s * (i + 0.5) * M
        for y in (200, 440):
            P(("tombeau_dais", "vasque", "statue_epee", "tombeau_dais")[(i + (y > 300)) % 4], x, y, 0, 0 if y < 300 else 180)
            if i % 2:
                P("lustre_2", x, y, 62)
        if i < 6:
            P("vitrine", x + 40 * s, 200)
    for y in (200, 440):
        P("vitrine", s * 200, y)
        P("tapis_salon", s * 120, y)
    P("lustre_2", s * 120, 440, 62)
    P("statue_livre", s * 48, 920, 0, 180)
    P("tombeau_dais", s * 120, 915, 0, 90)
    P("vitrine", s * 200, 925)
    P("lustre_2", s * 120, 915, 62)
P("vasque", 0, 905)
P("lustre_2", 0, 915, 62)

# --- chapelles --------------------------------------------------------------------
for n, (nom, i, j) in enumerate(chapelles + [("Chapelle du Guet", -4, -14), ("Chapelle des Sonneurs", 3, -14)]):
    s = 1 if i > 0 else -1
    x, y = (i + 0.5) * M, (j + 0.5) * M
    a = (i if s < 0 else i + 1, j, "V")
    face_ = 90 if s < 0 else -90  # regard vers la nef
    if a in R.pleins or a in R.fenetres:
        P("autel", x + s * 27, y, 0, face_)
        P("tapis_salon", x + s * 5, y, 0, 90)
        for t in (-1, 1):
            v = (n + (t > 0) * 3) % 6
            if v < 3:
                P("porte_cierges", x + s * 24, y + t * 20, 0, face_)
                P(STATUES[(n + (t > 0)) % 4], x - s * 12, y + t * 29, 0, 0 if t > 0 else 180)
            elif v == 3:
                P("tombeau", x - s * 6, y + t * 24, 0, 90)
            else:
                P("banc_pierre" if v == 4 else "vitrine", x + s * 2, y + t * 30)
                P("candelabre", x + s * 24, y + t * 17)
    else:
        for t in (-1, 1):
            P(STATUES[(n + (t > 0)) % 4], x + s * 12, y + t * 27, 0, 0 if t > 0 else 180)
            P("banc_pierre", x - s * 14, y + t * 31)
        P("tapis_salon", x, y)
    if n % 2 == 0:
        P("lustre_1", x, y, 52)
P("statue_marteau", -280, -985, 0, 180)
P("statue_livre", 280, -985, 0, 180)

# chapelle d'axe et chapelles hautes
P("autel", 0, 1104)
P("tapis_nef", 0, 1000)
P("tapis_nef", 0, 1060)
for s in (-1, 1):
    for y in (985, 1020, 1055):
        P("bancs", s * 30, y)
    P("statue_flamme", s * 40, 1100)
    P("candelabre", s * 20, 1092)
    P("tombeau_dais", s * 62, 1062)
    P("lustre_2", s * 40, 1040, 62)
for nom, s in (("Chapelle des Reliques", -1), ("Chapelle des Compagnons", 1)):
    for i in range(3):
        x = s * (120 + 80 * i)
        P("autel", x, 1107)
        P("vitrine" if s < 0 else "tombeau", x, 1060)
        for t in (-1, 1):
            P("candelabre", x + t * 17, 1098)
            P("vitrine" if (i + t) % 2 else "statue_epee", x + t * 24, 1060)
            P("bancs", x + t * 19, 1022)
        P("lustre_1", x, 1040 - 40 * (i % 2), 52)

# --- tribunes, orgue, tours ---------------------------------------------------------
for s in (-1, 1):
    P("orgue", s * 72, -1040, TRIB, 90 if s < 0 else -90)
    P("statue_livre", s * 56, -900, TRIB)
    for y in (-985, -945):
        P("bancs", s * 24, y, TRIB, 180)
    P("candelabre", s * 40, -1092, TRIB)
    P("vitrine", s * 20, -1100, TRIB)
    for j in range(-11, 3):
        y = (j + 0.5) * M
        v = (j + (s > 0) * 2) % 5
        P(("vitrine", "statue_marteau", "banc_pierre", "globe", "statue_livre")[v], s * 146, y, TRIB, -90 * s)
        P("banc_pierre", s * 101, y, TRIB, 90)
        P("tapis_salon", s * 122, y, TRIB, 90)
        if j % 2:
            P("candelabre", s * 146, y + 24, TRIB)
    P("statue_flamme", s * 120, 226, TRIB)
    cx, cy = 160 * s, -1040
    P("lustre_2", cx, cy, 62)
    P("vasque", cx, cy)
    for a, b, nom in ((-28, 28, "statue_marteau"), (28, 28, "statue_flamme"), (-28, -30, "porte_cierges"), (28, -30, "tombeau")):
        P(nom, cx + a, cy + b, 0, 0 if b > 0 else 180)
    for a, b, nom in ((-20, 30, "etabli"), (22, 30, "provisions"), (-20, -28, "table_garde"), (22, -30, "cloche"),
                      (0, 0, "tapis_salon"), (-38, 0, "candelabre")):
        P(nom, cx + a, cy + b, TRIB)
    P("bourdon", cx, cy, BEFFROI + 104)
    for a, b, nom in ((-40, -46, "cloche"), (40, -46, "cloche"), (-46, 26, "provisions"), (46, 24, "etabli"),
                      (0, -60, "banc_pierre"), (0, 40, "candelabre")):
        P(nom, cx + a, cy + b, BEFFROI)
P("console_orgue", 0, -1030, TRIB)
P("tapis_salon", 0, -1034, TRIB)

# --- sud-ouest : le clergé ----------------------------------------------------------
meubler(R, "Hospice des Pèlerins", ("lits_hospice", "lits_hospice", "lits_hospice", "table_refectoire"),
        ("armoire", "cheminee", "autel", "banc_pierre"), "lustre_1", pas_mur=2)
meubler(R, "Réfectoire", ("table_refectoire",), ("cheminee", "statue_livre", "armoire"), "lustre_2", 62, pas_mur=3)
meubler(R, "Cuisines", ("plan_cuisine", "provisions", "plan_cuisine", "table_refectoire"), ("fourneau", "fourneau", "provisions"), "lustre_1")
P("fonts", -440, -1000)
for i in range(3):
    for j in range(3):
        if (i, j) == (1, 1):
            continue
        x, y = -520 + 80 * i, -1080 + 80 * j
        if (i + j) % 2 == 0:
            P("lustre_2", x, y, 62)
            P("bancs", x + (-16 if i else 16), y, 0, 90 if i else -90)
            P("tombeau" if j else "statue_epee", x + (20 if i else -20), y + (14 if j == 0 else -14))
            P("candelabre", x + (20 if i else -20), y + (20 if j == 0 else -20) * (1 if j else -1))
        else:
            for t in (-1, 1):
                a, b = (t * 24, 18 if j else -18) if i == 1 else (24 if i else -24, t * 22)
                P("vasque" if t > 0 else "statue_flamme", x + a, y + b, 0, (0 if j else 180) if i == 1 else (-90 if i else 90))
for j in (-3, -2, -1, 0):  # salle capitulaire : gradins autour de la table du chapitre
    for e, i in ((-1, -8), (1, -5)):
        if (i, j) != (-8, -1):
            for t in (-1, 1):
                P("gradins", (i + 0.5) * M + e * 26, (j + 0.5) * M + t * 15, 0, 90 if e < 0 else -90)
for n, cx in enumerate((-560, -400)):  # deux cercles de stalles à dais : le conseil et la châsse du chapitre
    P("chasse" if n else "table_ronde", cx, -80)
    P("lustre_2", cx, -80, 62)
    for q in range(4):
        a = math.radians(45 + 90 * q)
        P("stalles", cx + 42 * math.cos(a), -80 + 42 * math.sin(a), 0, 45 + 90 * q - 90)
    for t in (-1, 1):
        P("lustre_2", cx, -80 + 120 * t, 62)
        P("tapis_salon", cx, -80 + 78 * t)
        P("vasque" if n else "globe", cx, -80 + 112 * t)
        for u in (-1, 1):
            P(STATUES[(n + (t > 0) * 2 + (u > 0)) % 4], cx + 28 * u, -80 + 140 * t, 0, 0 if t > 0 else 180)
            P("vitrine" if u > 0 else "banc_pierre", cx + 34 * u, -80 + 104 * t, 0, 90)
meubler(R, "Dortoir des Veilleurs", ("lits_dortoir",), ("armoire", "cheminee", "armoire", "banc_pierre"), "lustre_1", pas_mur=2, rots=(0,))
galerie(R, "Grand Cloître", ("banc_pierre", "statue_livre", "vitrine", "banc_pierre", "statue_flamme", "candelabre"))
for i, j in R.salles["Grand Cloître"]["cases"]:  # mosaïques, vasques et statues dans l'axe large des galeries
    x, y = (i + 0.5) * M, (j + 0.5) * M
    P("vasque" if (i + j) % 4 == 1 else "tapis_salon", x, y, 0, 0 if (i + j) % 2 else 90)
galerie(R, "Galerie des Processions", ("statue_marteau", "candelabre", "banc_pierre", "statue_epee", "porte_cierges", "vitrine"))
galerie(R, "Galerie des Simples", ("banc_pierre", "statue_flamme", "vitrine", "globe"), d=28)
galerie(R, "Galerie des Cendres", ("statue_epee", "banc_pierre", "tombeau", "porte_cierges"), d=28)
galerie(R, "Galerie des Portraits", ("banc_pierre", "armures", "vitrine", "statue_epee"))
galerie(R, "Galerie du Primat", ("armures", "banc_pierre", "globe", "statue_livre", "vitrine"), d=28)
for nom, t in (("Galerie des Processions", 90), ("Galerie du Primat", 90), ("Galerie des Portraits", 0)):
    for i, j in R.salles[nom]["cases"]:
        P("tapis_nef", (i + 0.5) * M, (j + 0.5) * M, 0, t)

# --- nord-ouest : le savoir et le culte -----------------------------------------------
meubler(R, "Bibliothèque capitulaire", ("rayon", "rayon", "table_lecture", "rayon", "rayon", "globe"), (), "lustre_2", 62, rots=(0,), d=20)
meubler(R, "Scriptorium", ("pupitres", "pupitres", "pupitres", "table_lecture"), ("banc_pierre", "vitrine"), "lustre_1", rots=(0,), pas_mur=5)
meubler(R, "Trésor", ("coffres", "vitrine", "coffres", "vitrine", "vasque"), ("statue_epee", "armures", "vitrine", "ratelier"), "lustre_1", pas_mur=2, sauf=((-9, 11), (-9, 12)))
meubler(R, "Sacristie", ("chapier", "table_lecture", "coffres", "salon"), ("armoire", "chapier", "autel", "armoire"), "lustre_1", sauf=((-6, 11), (-6, 12)))

for cx, coin in ((-680, "coffres"), (-440, "chapier")):  # pièces maîtresses du trésor et de la sacristie
    P("chasse", cx, 960)
    for t in (-1, 1):
        P("tapis_nef", cx, 960 + 58 * t)
        for u in (-1, 1):
            P(coin, cx + 25 * u, 960 + 27 * t, 0, 90 * -u if coin == "chapier" else 180 if t > 0 else 0)
            P(STATUES[(t > 0) * 2 + (u > 0)], cx + 24 * u, 960 + 58 * t, 0, -90 * u)
            P("candelabre", cx + 13 * u, 960 + 38 * t)
# --- palais du Primat -----------------------------------------------------------------
meubler(R, "Salle des Gardes", ("table_garde", "ratelier", "lits_dortoir", "table_refectoire"), ("ratelier", "armures", "cheminee", "ratelier"), "lustre_1")
meubler(R, "Grand Vestibule", ("statue_marteau", "salon", "vitrine", "vasque", "salon", "statue_flamme"), ("banc_pierre", "armures", "statue_epee"),
        "lustre_2", 62, sauf=((8, -13), (9, -13)))
P("colosse", 720, -1000)
meubler(R, "Salle des Banquets", ("table_banquet",), ("cheminee", "armoire", "banc_pierre"), "lustre_1", pas_mur=2, rots=(0,))
meubler(R, "Salle du Trône", ("bancs", "statue_epee", "bancs", "vasque"), ("statue_marteau", "armures", "banc_pierre", "statue_livre"), "lustre_2", 62,
        pas_mur=2, rots=(0,), sauf=((12, -4), (12, -5), (11, -4), (13, -4)))
P("trone", 1000, -284)
for j in range(-11, -4):
    P("tapis_nef", 1000, (j + 0.5) * M)
for t in (-1, 1):
    P("candelabre", 1000 + 34 * t, -330)
    P("statue_epee", 1000 + 36 * t, -262)
    P("table_ronde" if t > 0 else "salon", 1000 + 80 * t, -288)
    for j in (-10, -8, -6):
        P("banniere_a" if j != -8 else "banniere_b", 1000 + 40 * t, j * M - 9, 104)
meubler(R, "Chambre du Primat", ("salon", "globe", "tapis_salon", "bureau"), ("armoire", "cheminee", "vitrine"), "lustre_1", pas_mur=2, sauf=((5, -3),))
P("lit_baldaquin", 440, -180)
P("salon", 440, -218)
meubler(R, "Cabinet du Primat", ("bureau", "globe", "salon", "vitrine"), ("cheminee", "statue_livre"), "lustre_1", pas_mur=3)
P("table_ronde", 640, -200)
P("bassin", 800, -280)
P("bassin", 800, -120)
for t in (-1, 1):
    for y in (-290, -200, -110):
        P("banc_pierre", 800 + 58 * t, y, 0, 90)
    P("statue_flamme", 800 + 62 * t, -245, 0, -90 * t)
    P("vitrine", 800 + 26 * t, -200)
    P("lustre_1", 800 + 40 * t, -200 + 80 * t, 52)
meubler(R, "Oratoire privé", ("bancs", "vitrine", "bancs", "candelabre"), ("autel", "porte_cierges", "statue_flamme"), "lustre_1", pas_mur=2, rots=(0,))
meubler(R, "Archives", ("rayon", "rayon", "rayon", "table_lecture"), (), "lustre_1", rots=(0,), d=20)
meubler(R, "Salle des Cartes", ("table_ronde", "globe", "table_lecture", "salon"), ("statue_livre", "armoire", "vitrine"), "lustre_1", pas_mur=3)

# --- nord-est : les morts et le feu -----------------------------------------------------
meubler(R, "Nécropole des Maîtres", ("tombeau_dais", "tombeau", "tombeau_dais", "statue_flamme"), ("statue_marteau", "porte_cierges", "statue_livre", "autel"),
        "lustre_2", 62, pas_mur=2, sauf=((11, 7),))
P("colosse", 920, 600)
meubler(R, "Atelier des Verriers", ("table_vitrail", "etabli", "table_vitrail", "provisions"), ("table_vitrail", "cheminee", "provisions"), "lustre_1", pas_mur=2)
meubler(R, "Fonderie des Cloches", ("cloche", "etabli", "cloche", "enclume"), ("cheminee", "provisions", "etabli"), "lustre_1", pas_mur=2)
meubler(R, "Grande Forge sacrée", ("enclume", "etabli", "enclume", "provisions"), ("ratelier", "cheminee", "armures", "etabli"), "lustre_2", 62, pas_mur=2,
        sauf=((11, 11), (12, 11), (11, 12), (12, 12)))
for t in (-1, 1):
    P("foyer", 960, 960 + 40 * t, 0, 0 if t < 0 else 180)
    for u in (-1, 1):
        P("enclume", 960 + 56 * t, 960 + 56 * u)
        P("statue_marteau" if t > 0 else "statue_flamme", 960 + 26 * t, 960 + 66 * u, 0, 0 if u > 0 else 180)

# --- jardins et parvis --------------------------------------------------------------
centres = {"Jardin du Grand Cloître": (-640, -560, "fontaine"), "Cour d'honneur": (680, -640, "colosse"), "Jardin des Simples": (-480, 680, "fontaine"),
           "Jardin des Cendres": (480, 680, "tombeau_dais"), "Parvis des Forgerons": (-760, 320, "fontaine"), "Parvis des Fondeurs": (760, 320, "fontaine")}
for nom, (cx, cy, n) in centres.items():
    rnd = random.Random(nom)
    P(n, cx, cy)
    for i, j in R.salles[nom]["cases"]:
        if (i, j) in TREMIES[0.0]:
            continue
        x, y = (i + 0.5) * M, (j + 0.5) * M
        for sx in (-1, 1):
            for sy in (-1, 1):
                px, py = x + 23 * sx, y + 23 * sy
                if math.hypot(px - cx, py - cy) < 54:
                    continue
                bord = (i + (sx > 0), j, "V") in R.fenetres or (i, j + (sy > 0), "H") in R.fenetres
                v = rnd.random()
                if bord and v < 0.5:
                    P("cypres", px, py)
                elif v < 0.24:
                    P("arbre", px, py, 0, rnd.uniform(0, 360))
                elif v > 0.92:
                    P(STATUES[rnd.randrange(4)], px, py, 0, rnd.choice((0, 90, 180, 270)))
                elif v > 0.84:
                    P("banc_pierre", px, py, 0, rnd.choice((0, 90)))
                else:
                    P("parterre", x + 18 * sx, y + 18 * sy)
for s in (-1, 1):  # entrées latérales
    for t in (-1, 1):
        P("statue_epee", s * 640, 320 + 16 * t, 0, 90 * s)
        P("candelabre", s * 1112, 320 + 30 * t)
for x in (-250, -60, 60, 250):  # flambeaux du grand perron
    P("candelabre", x, -1131)

for i in range(-5, 5):  # parvis pavé, au pied du grand perron
    for j in range(2):
        P("dalle_nef", (i + 0.5) * M, -1192 - 80 * j, -5.94)
for s in (-1, 1):
    P("colosse", s * 120, -1215, -6)
    P("fontaine", s * 240, -1215, -6)
    P("fontaine", s * 680, -1215, -6)
    for x in (60, 180, 300, 360):
        P("candelabre", s * x, -1180, -6)
        P("parterre" if x in (180, 300) else "cypres", s * x, -1245, -6)
    for x in (45, 75):
        P("banc_pierre", s * x, -1235, -6, 90)
        P("statue_epee" if x == 45 else "statue_flamme", s * x, -1205, -6, 90 if s < 0 else -90)
    for x in (430, 470, 510, 550, 590, 630, 730, 770, 810, 850, 890, 930, 970, 1010, 1050):
        P("arbre" if x % 80 == 10 or x % 80 == 50 and x % 160 else "cypres", s * x, -1205, -6, x % 360)
        P("parterre", s * x, -1245, -6) if x % 80 in (30, 70) else P("banc_pierre", s * x, -1236, -6)

# --- crypte ------------------------------------------------------------------------
meubler(CRYPTE, "Crypte des Fondateurs", ("sarcophage", "sarcophage", "statue_livre", "porte_cierges", "sarcophage", "brasero"), (),
        "lustre_cave", 22, sauf=((-1, 6), (0, 6)))
for t in (-1, 1):
    P("tombeau_dais", t * 38, 540, CRY)
    P("statue_marteau", t * 14, 545, CRY)
    P("brasero", t * 62, 515, CRY)
meubler(CRYPTE, "Ossuaire", ("pile_os", "sarcophage", "pile_os", "brasero"), (), "lustre_cave", 22)
meubler(CRYPTE, "Salle des Urnes", ("urnes", "sarcophage", "urnes", "porte_cierges"), ("urnes",), "lustre_cave", 22, pas_mur=2)

for i, j, s, z, nom in DESCENTES:  # niches et reliefs sur les massifs d'escalier, vus des salles basses
    niv, x, y, zb = CRYPTE if z == 0 else PRISON, (i + 0.5) * M, (j + 1) * M, z - 56
    for t in (-1, 1):
        for n, jj in enumerate((j, j + 1)):
            if (i + (t > 0), jj, "V") not in niv.pleins and (i + t, jj) in niv.cases:
                P("deco_cave_relief" if (n + t) % 2 else "deco_cave_fresque", x + 35 * t, (jj + 0.5) * M - (4 if n else 0) * s, zb, 90 * t)
    if (i, j - 1 if s > 0 else j + 2) in niv.cases:
        P("deco_ossuaire" if z == 0 else "deco_cave_fers", x, y - 72 * s, zb, 0 if s > 0 else 180)

# --- prison ------------------------------------------------------------------------
cellules = []


def cellule(nom, coque, dedans, x, y, rot):
    P(f"coque_{coque + 1}", x, y, PRI, rot)
    P(f"cellule_{dedans + 1}", x, y, PRI, rot)
    a, b = tourner(0, 2, rot)
    cellules.append((nom, x + a, y + b))


for n in range(12):
    y = 140 - 40 * n
    cellule(f"Cellule O{n + 1}", n % 4, n, -52, y, 90)
    cellule(f"Cellule E{n + 1}", (n + 1) % 4, (n + 6) % 12, 52, y, -90)
    P("galerie_voute", 0, y, PRI)
    if n % 3 == 1:
        P("cage", 0, y, PRI + 46)
for x, y, nom in ((0, -60, "statue_epee"), (0, 60, "brasero"), (0, -180, "brasero"), (0, 122, "table_garde"), (0, -262, "sarcophage")):
    P(nom, x, y, PRI, 180 if nom == "statue_epee" else 0)
for n in range(6):
    cellule(f"Isolement O{n + 1}", (n + 2) % 4, (n + 1) % 12, -133, -340 - 40 * n, 90)
for n in range(4):
    cellule(f"Isolement E{n + 1}", (n + 3) % 4, (n + 8) % 12, 133, -420 - 40 * n, -90)
P("puits_silence", 0, -440, PRI)
for t in (-1, 1):
    for y in (-480, -400):
        P("pilier_S", 80 * t, y, PRI)
        C(80 * t - 7, 80 * t + 7, y - 7, y + 7, PRI, PRI + 30)
    P("brasero", 48 * t, -530, PRI)
    P("cage", 40 * t, -440, PRI + 44)
    P("cage", 40 * t, -360, PRI + 44)
    P("statue_livre", 40 * t, -340, PRI)
    P("sarcophage", 24 * t, -545, PRI, 90)
meubler(PRISON, "Poste de garde", ("table_garde", "provisions", "table_garde", "lits_dortoir", "brasero"), ("ratelier", "coffre_cles", "armures", "cheminee"),
        "lustre_cave", 22)
meubler(PRISON, "Armurerie des geôliers", ("etabli", "ratelier", "armures", "enclume"), ("ratelier", "armures", "ratelier", "provisions"), "lustre_cave", 22)
for x in (-200, -40, 40, 200):
    P("tapis_salon", x, 280, PRI)
P("aveux", 120, 120, PRI)
P("aveux", 200, 40, PRI, 90)
for x, y, nom, rot in ((206, 150, "coffre_cles", 0), (100, 30, "brasero", 0), (226, 104, "armures", -90), (120, 16, "provisions", 180),
                       (215, 76, "brasero", 0), (180, 130, "ratelier", 90)):
    P(nom, x, y, PRI, rot)
P("cage", 136, 44, PRI + 44)
# compléments : aucun quart de travée vide dans les salles de la geôle
for x, y, nom, rot in ((95, 100, "table_garde", 0), (92, 146, "provisions", 0), (150, 100, "provisions", 0), (160, 146, "armures", 0), (200, 112, "statue_epee", 0),
                       (180, 24, "table_garde", 90), (226, 20, "coffre_cles", -90), (146, 80, "tapis_salon", 0), (92, 62, "ratelier", 90), (226, 136, "statue_livre", -90)):
    P(nom, x, y, PRI, rot)
for t in (-1, 1):
    for x, y, nom, rot in ((40, -402, "sarcophage", 90), (60, -396, "statue_epee", 0), (56, -480, "statue_marteau", 180), (38, -474, "provisions", 0),
                           (26, -500, "coffre_cles", 0), (58, -430, "provisions", 0), (24, -375, "urnes", 0), (66, -345, "ratelier", 0), (66, -510, "table_garde", 0)):
        P(nom, x * t, y, PRI, rot)
for i in range(1, 5):
    P("egout", (i + 0.5) * M, -360, PRI)
P("brasero", 462, -340, PRI)
P("pile_os", 462, -382, PRI)
P("statue_flamme", 418, -335, PRI)

# --- pose des décors sur les murs restés libres ---
nd = 0
for niv in (R, CRYPTE, PRISON):
    for g, H, i, j, s, u, v, o in niv.murs:
        if g != "plein":
            continue
        for c, cel, rot in ((u, (i - 1, j) if s == "V" else (i, j - 1), -90 if s == "V" else 0),
                            (v, (i, j), 90 if s == "V" else 180)):
            if not c or c["H"] == "O" or cel in TREMIES.get("v%d" % niv.z, ()):
                continue
            t = next((t for n, t in THEMES.items() if c["nom"].startswith(n)), (RE, A_, NA, B_, TA, NA, FR, TB))
            cote_ = (i, j, s, 1 if c is u else -1)
            if t and (niv.z,) + cote_ not in OCCUPES:
                nd += 1
                x, y = (i * M, (j + 0.5) * M) if s == "V" else ((i + 0.5) * M, j * M)
                P(t[(i * 3 + j * 5 + nd) % len(t)], x, y, niv.z, rot)

# --- meubles retirés : ils mordaient sur une cheminée, une armoire ou un voisin ---
RETIRES = {
    ('armures', -139, 313), ('armures', 21, 313), ('armures', 181, 167), ('armures', 327, -1099), ('armures', 327, -939), ('armures',
    553, -939), ('banc_pierre', -946, -870), ('banc_pierre', -946, -250), ('banc_pierre', -334, 492), ('banc_pierre', -330, -866),
    ('banc_pierre', 332, 494), ('bureau', 699, -299), ('candelabre', -1110, 94), ('candelabre', -540, -940), ('candelabre', -340,
    -940), ('cloche', 581, 1061), ('lits_dortoir', -1099, -219), ('lits_dortoir', -939, -219), ('lits_dortoir', -661, -181),
    ('lits_dortoir', -661, -101), ('parterre', -1098, 298), ('parterre', -1098, 342), ('parterre', 1098, 298), ('parterre', 1098,
    342), ('provisions', -1061, -466), ('provisions', -974, -459), ('provisions', 539, 821), ('salon', 341, -299), ('salon', 539,
    -139), ('salon', 619, -219), ('salon', 661, -219), ('table_banquet', 901, -1099), ('table_banquet', 1099, -901),
    ('table_refectoire', -981, -859), ('table_refectoire', -981, -581), ('table_ronde', 741, -59), ('table_vitrail', 341, 821)}
bat.placements[:] = [p for p in bat.placements if (p[0], round(p[1]), round(p[2])) not in RETIRES]

# --- lieux à atteindre ---------------------------------------------------------------
PT("Parvis", 0, -1165, -6)
for nom, x, y in (("Narthex", 0, -1040), ("Nef", 0, -400), ("Croisée", 0, 300), ("Transept ouest", -330, 320), ("Transept est", 330, 320),
                  ("Chœur", 0, 470), ("Sanctuaire", 0, 752), ("Déambulatoire", 40, 890), ("Bas-côté ouest", -120, -380), ("Bas-côté est", 120, -380),
                  ("Tour du Guet", -140, -1000), ("Tour des Cloches", 140, -1000)):
    PT(nom, x, y)
for niv in (R, CRYPTE, PRISON):
    for nom, s in niv.salles.items():
        if nom in ("Grand vaisseau", "Bas-côtés", "Tour du Guet", "Tour des Cloches", "Galerie des Fers", "Isolement ouest", "Isolement est"):
            continue
        cs = [c for c in s["cases"] if c not in tremies(niv)]
        for n, (i, j) in enumerate(cs if len(cs) < 4 else (cs[0], cs[len(cs) // 2], cs[-1])):
            PT(nom if not n else f"{nom} ({n + 1})", (i + 0.5) * M + 32 * (nom in ("Baptistère", "Grand Cloître")), (j + 0.5) * M, niv.z)
for s, a in ((-1, "ouest"), (1, "est")):
    PT(f"Tribune {a}", s * 122, -300, TRIB)
    PT(f"Tribune {a}, transept", s * 122, 190, TRIB)
    PT(f"Tour {a}, étage des cordes", s * 160, -1040, TRIB)
    PT(f"Tour {a}, beffroi", s * 160, -1040, BEFFROI)
PT("Tribune d'orgue", 0, -960, TRIB)
PT("Galerie des Fers, nord", 12, 100, PRI)
PT("Galerie des Fers, sud", 12, -300, PRI)
for nom, x, y in cellules:
    PT(nom, x, y, PRI)


# =============================================================================
# POINTS DE PASSAGE, VUES, EXPORT
# =============================================================================
# Vues : nom -> (caméra, cible, options). Hauteurs relatives au dallage.

def vue(cam, cible, **o):
    if "ortho" not in o and abs(cam[0]) < 1100 and abs(cam[1]) < 1100:  # viser près : les lampes proches de la cible sont les seules créées
        d = math.dist(cam, cible)
        t = min(1, 70 / d)
        cible = tuple(a + (b - a) * t for a, b in zip(cam, cible))
    return (cam[0], cam[1], cam[2] + Z), (cible[0], cible[1], cible[2] + Z), o


VUES = {
    "exterieur_face": vue((0, -2700, 260), (0, 0, 400), focale=26),
    "exterieur_34": vue((-1750, -2150, 1000), (-60, -120, 210), focale=28),
    "exterieur_arriere": vue((1700, 2000, 900), (0, 150, 200), focale=28),
    "parvis": vue((-330, -1560, 14), (20, -1000, 330), focale=20),
    "plan_rdc": vue((0, 0, 48), (0, 0.01, 0), ortho=2400, coupe=0.1, res=(1280, 1280)),
    "plan_tribunes": vue((0, 0, 240), (0, 0.01, 0), ortho=2400, coupe=0.1, res=(1280, 1280)),
    "plan_crypte": vue((0, 200, -20), (0, 200.01, -60), ortho=1700, coupe=0.1, res=(1280, 1280)),
    "plan_prison": vue((100, -40, -90), (100, -39.99, -112), ortho=1200, coupe=0.1, res=(1280, 1280)),
    "coupe_nef": vue((-20, 2600, 330), (-20, 0, 330), ortho=2300, coupe=2280),
    "nef": vue((-8, -950, 9), (0, 200, 130), focale=17),
    "nef_haute": vue((20, -940, 178), (0, 300, 190), focale=17),
    "croisee": vue((30, 262, 7), (-6, 345, 420), focale=14),
    "choeur": vue((14, 420, 9), (0, 800, 95), focale=18),
    "bas_cote": vue((-125, -800, 7), (-115, 100, 55), focale=17),
    "tribune": vue((120, -850, 174), (118, 200, 190), focale=17),
    "beffroi": vue((-105, -1100, BEFFROI + 7), (-190, -1000, BEFFROI + 50), focale=15),
    "orgue": vue((30, -700, 60), (0, -1000, 240), focale=22),
    "deambulatoire": vue((-215, 905, 7), (60, 925, 45), focale=16),
}


def salle_vue(i0, i1, j0, j1, z=0.0, coin=(-1, -1), h=9, vise=0.55, focale=16, cz=24):
    """Vue de joueur depuis un angle de salle, vers l'angle opposé."""
    x0, x1, y0, y1 = i0 * M, i1 * M, j0 * M, j1 * M
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    lx, ly = (x1 - x0) / 2, (y1 - y0) / 2
    px, py = cx + coin[0] * (lx - 40), cy + coin[1] * (ly - 17)  # dans une allée, jamais dans un meuble
    return vue((px, py, z + h), (cx - coin[0] * lx * vise, cy - coin[1] * ly * vise, z + cz), focale=focale)


for nom, s in list(R.salles.items()) + list(CRYPTE.salles.items()) + list(PRISON.salles.items()):
    if nom in ("Grand vaisseau", "Bas-côtés"):
        continue
    i, j = [c[0] for c in s["cases"]], [c[1] for c in s["cases"]]
    z = 0.0 if nom in R.salles else CRY if nom in CRYPTE.salles else PRI
    VUES[nom] = salle_vue(min(i), max(i) + 1, min(j), max(j) + 1, z)
VUES.update({
    "Grand Cloître": vue((-920, -870, 8), (-920, -300, 30), focale=17),
    "Galerie des Fers": vue((3, 150, PRI + 7), (-4, -300, PRI + 14), focale=18),
    "Égout": vue((390, -363, PRI + 7), (90, -357, PRI + 8), focale=18),
    "cellule_1": vue((-34, 126, PRI + 7), (-68, 150, PRI + 5), focale=15),
    "toits": vue((-560, -760, 190), (-700, -560, 112), focale=24),
    "Isolement ouest": vue((-96, -330, PRI + 7), (-106, -540, PRI + 12), focale=17),
    "Fosse du Silence": vue((-62, -530, PRI + 8), (10, -430, PRI + 10), focale=17),
    "Salle des Aveux": vue((96, 24, PRI + 8), (150, 110, PRI + 9), focale=17),
    "Crypte des Fondateurs": vue((40, 770, CRY + 8), (24, 540, CRY + 14), focale=17),
    "crypte_escalier": vue((-60, 700, CRY + 8), (-190, 560, CRY + 16), focale=17),
    "Salle du Trône": vue((1000, -512, 10), (1000, -284, 30), focale=19),
    "Trésor": vue((-684, 888, 12), (-680, 958, 16), focale=18),
    "Sacristie": vue((-506, 902, 13), (-436, 964, 14), focale=18),
    "Salle capitulaire": vue((-408, -146, 14), (-400, -78, 13), focale=17),
    "Cabinet du Primat": vue((704, -236, 11), (634, -196, 13), focale=17),
    "cellule_2": vue((34, 86, PRI + 7), (68, 110, PRI + 5), focale=15),
})


def vue_kit(nom, recul=46, h=20):
    """Vue de près de la première pose d'un kit, prise du côté de sa face avant."""
    x, y, z, rot = next(p for p in bat.placements if p[0] == nom)[1:5]
    dx, dy = tourner(0, -1, rot)
    return vue((x + dx * recul, y + dy * recul, z - Z + h), (x, y, z - Z + h), focale=22)


for nom_ in ("deco_fresque_a", "deco_fresque_b", "deco_niche_a", "deco_tableaux", "deco_tapisserie_a", "deco_relief", "deco_frise", "deco_cave_relief", "mur1_porte", "chasse"):
    VUES["kit " + nom_] = vue_kit(nom_)
PLAN = dict(res=(1280, 1280))
DEFINITIVES = {  # nom du fichier : (vue, options)
    "exterieur_face": ("exterieur_face", {}),
    "exterieur_34": ("exterieur_34", {}),
    "parvis": ("parvis", {}),
    "plan_rdc": ("plan_rdc", PLAN),
    "plan_tribunes": ("plan_tribunes", PLAN),
    "plan_crypte": ("plan_crypte", PLAN),
    "plan_prison": ("plan_prison", PLAN),
    "nef": ("nef", {}),
    "croisee": ("croisee", {}),
    "choeur": ("choeur", {}),
    "cloitre": ("toits", {}),
    "salle_du_trone": ("Salle du Trône", {}),
    "crypte": ("Crypte des Fondateurs", {}),
    "prison_galerie_des_fers": ("Galerie des Fers", {}),
    "prison_cellule_1": ("cellule_1", {}),
    "prison_cellule_2": ("cellule_2", {}),
}


def ciel_chaud(scene, *_):
    """Intérieurs des rendus : lumière d'ambiance ambrée, le ciel vu par les fenêtres reste bleu."""
    nt = scene.world.node_tree
    fond = nt.nodes["Background"]
    for l in list(fond.inputs["Color"].links):
        nt.links.remove(l)
    if scene.get("chaud"):
        mix = nt.nodes.get("chaud") or nt.nodes.new("ShaderNodeMixRGB")
        mix.name = "chaud"
        rayon = nt.nodes.get("rayon") or nt.nodes.new("ShaderNodeLightPath")
        rayon.name = "rayon"
        mix.inputs[1].default_value, mix.inputs[2].default_value = (1.0, 0.76, 0.54, 1), (0.55, 0.68, 0.9, 1)
        nt.links.new(rayon.outputs["Is Camera Ray"], mix.inputs[0])
        nt.links.new(mix.outputs[0], fond.inputs["Color"])


bpy.app.handlers.render_pre.append(ciel_chaud)


def principal():
    o = commun.options()
    m = bat.materiaux
    bat.construire()
    for mat in bpy.data.materials:  # comme Roblox : l'envers des faces est invisible pour la caméra
        nt = mat.node_tree
        if not nt or "Principled BSDF" not in nt.nodes:
            continue
        p = nt.nodes["Principled BSDF"]
        g, l, x = nt.nodes.new("ShaderNodeNewGeometry"), nt.nodes.new("ShaderNodeLightPath"), nt.nodes.new("ShaderNodeMath")
        x.operation = "MULTIPLY"
        nt.links.new(g.outputs["Backfacing"], x.inputs[0])
        nt.links.new(l.outputs["Is Camera Ray"], x.inputs[1])
        t, mix = nt.nodes.new("ShaderNodeBsdfTransparent"), nt.nodes.new("ShaderNodeMixShader")
        out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
        nt.links.new(x.outputs[0], mix.inputs[0])
        nt.links.new(p.outputs[0], mix.inputs[1])
        nt.links.new(t.outputs[0], mix.inputs[2])
        nt.links.new(mix.outputs[0], out.inputs[0])
    n = sum(len(bat._meshes[p[0]]) for p in bat.placements)
    tri = sum(bat.triangles[p[0]] for p in bat.placements)
    lum = sum(len(bat.kits[p[0]].lumieres) for p in bat.placements)
    print(f"BILAN kits {len(bat.kits)} | MeshParts {n} | triangles {tri / 1e6:.2f} M | collisions "
          f"{len(bat.toutes_collisions())} | lumières {lum}")
    couverts = sum(1 for c in R.cases.values() if c["H"] != "O")
    print(f"COUVERT {couverts}/784 cases = {couverts / 7.84:.1f} %")
    if o["rapide"]:
        bat.tester_marche()
        poses = {a: sum(1 for p in bat.placements if p[0] == a) for a in bat.kits}
        print("LUMIERES", sorted(((poses[a] * len(k.lumieres), a) for a, k in bat.kits.items() if k.lumieres), reverse=True))
        print("PIECES", sorted(((poses[a] * len(bat._meshes[a]), a) for a in bat.kits), reverse=True)[:30])
        print("JAMAIS", [a for a in poses if not poses[a]])
        print("DETAIL", sorted(((bat.triangles[a] * sum(1 for p in bat.placements if p[0] == a) // 1000, a)
                                for a in bat.kits), reverse=True)[:14])
        return
    def interieur(c):
        return "exterieur" not in c and "parvis" not in c

    def sol():
        """Terrain d'herbe autour du bâtiment, pour les rendus seulement (jamais exporté)."""
        me = bpy.data.meshes.new("terrain")
        g, d = 9000, 1139
        me.from_pydata([(*q, 0) for q in ((-g, -g), (g, -g), (g, g), (-g, g), (-d, -d), (d, -d), (d, d), (-d, d))], [],
                       [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)])
        me.materials.append(bpy.data.materials["Herbe"])
        bpy.context.scene.collection.objects.link(bpy.data.objects.new("terrain", me))

    if o["rendu"]:
        sol()
    for v in o["rendu"] or []:
        wip = v.startswith("wip:")
        nom = v[4:] if wip else v
        cam, cible, opt = VUES[nom]
        opt = dict(opt)
        fichier = "".join(ch if ch.isalnum() else "_" for ch in nom.lower())
        fichier = fichier.encode("ascii", "replace").decode().replace("?", "_")
        res = opt.pop("res", (1280, 720) if wip else (800, 450))
        if not wip and res[1] > 1000:
            res = (900, 900)
        if not wip:
            bat.apercu = os.environ.get("ESSAIS", bat.apercu)
        bpy.context.scene["chaud"] = interieur(nom) and nom != "toits"
        bat.rendre(("wip_" if wip else "") + fichier + ".png", cam, cible, res=res, samples=24 if wip else 10,
                   ambiance=(0.85 if cam[2] < 0 else 0.62) if interieur(nom) else 0.6, **({"lumieres": 90} if cam[2] < 0 else {}), **opt)
    if o["final"]:
        bat.tester_marche()
        bat.exporter()
        sol()
        for nom, (cle, opt2) in DEFINITIVES.items():
            if os.environ.get("VUES") and nom not in os.environ["VUES"].split(","):
                continue
            cam, cible, opt = VUES[cle]
            opt = {**opt, **opt2}
            bpy.context.scene["chaud"] = interieur(cle) and cle != "toits"
            bat.rendre(nom + ".png", cam, cible, samples=32, **({"lumieres": 90} if cam[2] < 0 else {}), ambiance=(0.85 if cam[2] < 0 else 0.62) if interieur(cle) else 0.6, **opt)


principal()
