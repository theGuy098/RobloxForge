"""Lot 1 : palmiers, acacias parasols, hautes herbes, épineux, dattiers en fleurs, tapis d'oasis.

sh tools/blender/file4.sh art/blender/carte/steppe_desert_veg.py -- [--only palmier,herbes] [--no-render]

Le vent des herbes souffle vers +X (le jeu tourne le modèle pour le montrer).
"""
import math
import os
import sys

import bpy  # noqa: F401  (le module bpy doit précéder mathutils)
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import steppe_desert_commun as C  # noqa: E402
from steppe_desert_commun import TAU, UP, V, polaire  # noqa: E402

PALMERAIE = ["oasis", "desert_dunes", "desert_rocheux", "plages_dunes_cotieres"]
STEPPE = ["savane", "steppe", "canyons_mesas"]


# ----------------------------------------------------------------------------------------------
# Palmiers
# ----------------------------------------------------------------------------------------------


def tronc_palmier(m, base, H, penche, R, courbe=2.0):
    """Tronc annelé : chaque anneau s'évase vers le haut (bases de palmes tombées). Retourne le sommet et sa tangente."""
    T = m.p("Trunk", "palme_tronc")
    rng = m.rng
    n = max(8, int(H / 1.35)) if m.lod == 0 else 8
    pos = lambda t: base + V(penche[0] * t ** courbe, penche[1] * t ** courbe, H * t)  # noqa: E731
    pts, rs = [], []
    for i in range(n):
        t0, t1 = i / n, (i + 0.93) / n
        r = R * (1.0 - 0.3 * t0) * (1 + 0.55 * max(0, 1 - t0 * 7))
        pts += [pos(t0), pos(t1)]
        rs += [r * rng.uniform(0.9, 0.98), r * rng.uniform(1.12, 1.24)]
    pts.append(pos(1.0))
    rs.append(R * 0.7)
    sel = m.sel
    T.tube(pts, rs, 9 if m.lod == 0 else 5, fn=lambda k, i, u: 1 + 0.07 * C.hn(sel, k, i // 2), bout=True)
    # pied : racines en fibres
    for k in range(18 if m.lod == 0 else 6):
        a = k * TAU / (18 if m.lod == 0 else 6) + rng.uniform(-0.2, 0.2)
        d = base + polaire(a, R * rng.uniform(1.8, 2.6))
        T.tube([base + polaire(a, R * 0.9, R * rng.uniform(0.9, 1.8)), base + polaire(a, R * 1.5, R * 0.5), d], [R * 0.3, R * 0.2, R * 0.06], 3)
    haut = pos(1.0)
    return haut, (haut - pos(0.95)).normalized()


def palme(m, piece, o, az, elev, L, larg, chute, nf, seches=False):
    """Une palme : nervure courbe et folioles une à une, en V."""
    rng = m.rng
    d = V(math.cos(az) * math.cos(elev), math.sin(az) * math.cos(elev), math.sin(elev))
    pts = [Vector(o)]
    seg = 9 if m.lod == 0 else 5
    for i in range(seg):
        d = (d - UP * chute / seg).normalized()
        pts.append(pts[-1] + d * L / seg)
    m.p("Trunk", "palme_tronc").tube(pts, C.rayons(len(pts), 0.28, 0.03), 3)
    nf = nf if m.lod == 0 else max(5, nf // 3)
    gros = 1.0 if m.lod == 0 else 2.4
    for k in range(nf):
        t = 0.1 + 0.9 * (k + 0.5) / nf
        p, tan, _ = C.sur(pts, t)
        cote = tan.cross(UP)
        cote = cote.normalized() if cote.length > 1e-3 else V(math.sin(az), -math.cos(az))
        lf = larg * (0.45 + 0.75 * math.sin(math.pi * min(1, t * 0.95 + 0.1))) * rng.uniform(0.85, 1.12)
        for s in (-1, 1):
            tombe = rng.uniform(0.15, 0.55) + (1.2 if seches else 0)
            df = (cote * s * 0.85 + tan * 0.75 - UP * tombe).normalized()
            w = 0.27 * gros * rng.uniform(0.8, 1.2)
            milieu = p + df * lf * 0.55 + UP * (0.12 if not seches else 0)
            lat = df.cross(UP)
            lat = lat.normalized() if lat.length > 1e-3 else tan
            a, b, c = piece.v(p), piece.v(milieu + lat * w), piece.v(milieu - lat * w)
            tip = piece.v(p + df * lf - UP * lf * 0.12)
            piece.f(a, b, tip, double=True)
            piece.f(a, tip, c, double=True)


def couronne(m, haut, tan, L, n, nf=19, seches=4, jupe=0.0):
    rng = m.rng
    A, B = m.p("Foliage_A", "palme_a", False), m.p("Foliage_B", "palme_b", False)
    a0 = rng.uniform(0, TAU)
    for i in range(n):
        # angle d'or : les palmes jeunes sont dressées, les vieilles retombent
        u = i / (n - 1)
        az = a0 + i * 2.39996 + rng.uniform(-0.2, 0.2)
        elev = math.radians(68 - 80 * u + rng.uniform(-7, 7))
        o = haut + polaire(az, 0.5, -1.2 * u)
        palme(m, B if u < 0.55 else A, o, az, elev, L * rng.uniform(0.85, 1.1), L * 0.24, 0.9 + 0.7 * u, nf)
    T = m.p("Trunk", "palme_tronc")
    for i in range(seches):
        az = a0 + i * TAU / max(seches, 1) + rng.uniform(-0.4, 0.4)
        palme(m, T, haut + V(0, 0, -1.4), az, math.radians(rng.uniform(-45, -20)), L * 0.65, L * 0.13, 1.4, 12, True)
    # cœur : gaines croisées
    for i in range(22 if m.lod == 0 else 7):
        az = i * 2.39996
        h = rng.uniform(-2.2, 0.6)
        T.tube([haut + polaire(az, 0.55, h - 0.5), haut + polaire(az, 1.35, h + 0.7), haut + polaire(az, 1.55, h + 1.5)],
               [0.38, 0.22, 0.05], 4 if m.lod == 0 else 3)
    if jupe:
        for i in range(int(jupe)):
            az = i * 2.39996
            palme(m, T, haut + polaire(az, 0.7, -2.0 - i * 0.25), az, math.radians(-72), L * 0.5, L * 0.1, 0.4, 9, True)


def regime(m, o, az, n, L, fleurs=False):
    """Régime de dattes (ou de fleurs) qui pend sur sa tige."""
    rng = m.rng
    A = m.p("Accent", "ruban_blanc" if fleurs else "datte", False)
    T = m.p("Trunk", "palme_tronc")
    fin = o + polaire(az, 4.6, -2.4)
    T.tube([o, o + polaire(az, 3.0, 0.3), fin], [0.3, 0.22, 0.14], 4)
    nb = n if m.lod == 0 else 4
    for i in range(nb):
        a = i * 2.39996
        bout = fin + polaire(a, rng.uniform(0.4, 1.5), -rng.uniform(2.0, L * 1.35))
        T.tube([fin, fin.lerp(bout, 0.45) + polaire(a, 0.45), bout], [0.07, 0.05, 0.02], 3, bout=False)
        for k in range(6 if m.lod == 0 else 2):
            p = fin.lerp(bout, 0.4 + k * 0.11) + V(rng.uniform(-.25, .25), rng.uniform(-.25, .25), 0)
            if fleurs:
                for j in range(2):
                    A.feuille(p, polaire(a + j * 2.1, 1, 0.5), UP, 0.8, 0.24, 0.2)
            else:
                s = 0.3 if m.lod == 0 else 0.65
                A.roche(p, s, s, s * 1.8, rng, 0, 0.1)


def noix(m, haut, n=5):
    T = m.p("Accent", "bois", True)
    for i in range(n):
        T.roche(haut + polaire(i * TAU / n, 1.25, -1.6 - (i % 2) * 0.6), 0.75, 0.75, 0.95, m.rng, 1 if m.lod == 0 else 0, 0.05)


def palmier_droit(m):
    h, t = tronc_palmier(m, V(0, 0), 36, (1.8, 0.6), 1.25)
    couronne(m, h, t, 15, 17, seches=4)
    noix(m, h)


def palmier_penche(m):
    h, t = tronc_palmier(m, V(0, 0), 29, (15, 2), 1.15, 1.7)
    couronne(m, h, t, 14, 15, seches=3)
    noix(m, h, 4)


def palmier_bouquet(m):
    for az, H, R, dep in ((0.3, 33, 1.0, 9), (2.5, 24, 0.9, 11), (4.4, 17, 0.8, 8)):
        base = polaire(az, 1.3)
        h, t = tronc_palmier(m, base, H, (math.cos(az) * dep, math.sin(az) * dep), R, 1.6)
        couronne(m, h, t, 8 + H * 0.16, 10, nf=15, seches=2)
    noix(m, h, 3)


def palmier_jeune(m):
    h, t = tronc_palmier(m, V(0, 0), 7.5, (0.5, 0.2), 1.0)
    couronne(m, h, t, 11, 13, nf=18, seches=2)


def palmier_mort(m):
    h, t = tronc_palmier(m, V(0, 0), 27, (6, -2), 1.1, 2.4)
    T = m.p("Trunk", "palme_tronc")
    rng = m.rng
    for i in range(9):  # cime brisée en échardes
        a = i * TAU / 9
        T.tube([h + polaire(a, 0.55, -0.4), h + polaire(a, 0.6, rng.uniform(0.8, 3.2))], [0.28, 0.03], 3)
    B = m.p("Foliage_B", (178, 146, 92), False)
    for i in range(5):
        palme(m, B, h + V(0, 0, -0.8), i * 1.3, math.radians(rng.uniform(-35, -5)), rng.uniform(7, 11), 2.2, 1.6, 12, True)
    for i in range(3):  # palmes tombées au pied
        a = 1 + i * 2.1
        palme(m, B, polaire(a, 3, 0.6), a + 0.3, 0.05, 9, 2.4, 0.12, 14, True)


def dattier(m, H, penche, regimes, rejets):
    h, t = tronc_palmier(m, V(0, 0), H, penche, 1.45)
    couronne(m, h, t, 14, 19, nf=20, seches=2)
    for i in range(regimes):
        regime(m, h + V(0, 0, -1.0), i * TAU / regimes + 0.4, 11, 3.6, fleurs=i % 3 != 2)
    for i in range(rejets):  # rejets au pied, comme dans les vraies palmeraies
        a = 1.2 + i * 2.3
        hh, tt = tronc_palmier(m, polaire(a, 2.6), 2.6, (math.cos(a), math.sin(a)), 0.7)
        couronne(m, hh, tt, 6, 8, nf=10, seches=0)


def dattier_fleurs_a(m):
    dattier(m, 31, (2.5, 1.0), 6, 2)


def dattier_fleurs_b(m):
    dattier(m, 23, (-3.5, 1.5), 5, 3)


# ----------------------------------------------------------------------------------------------
# Acacias parasols
# ----------------------------------------------------------------------------------------------


def plateau(m, c, rx, ry, rz, nf):
    """Étage de feuillage aplati : cœur bas et petites feuilles (dessus clair, dessous sombre)."""
    rng = m.rng
    A, B = m.p("Foliage_A", "acacia_a", False), m.p("Foliage_B", "acacia_b", False)
    bas = m.lod == 1
    for i in range(3 if not bas else 2):  # masses intérieures
        off = polaire(rng.uniform(0, TAU), rng.uniform(0, 0.5))
        A.roche(c + V(off.x * rx, off.y * ry, -rz * 0.1), rx * 0.42, ry * 0.42, rz * 0.3, rng, 0 if bas else 1, 0.25)
    n = nf if not bas else int(nf * 0.24)
    L = 1.75 if not bas else 3.3
    for i in range(n):
        a = i * 2.39996
        r = math.sqrt((i + 0.5) / n) * rng.uniform(0.92, 1.12)
        dessus = i % 3 != 0
        z = rz * (1 - min(r, 1) ** 2 * 0.65) * rng.uniform(0.35, 1.0) if dessus else -rz * rng.uniform(0.1, 0.45)
        p = c + V(math.cos(a) * r * rx, math.sin(a) * r * ry, z)
        P = B if dessus else A
        d = polaire(a + rng.uniform(-1.2, 1.2), 1, rng.uniform(-0.35, 0.3))
        for k in (-0.75, 0.0, 0.75):
            P.feuille(p, Matrix.Rotation(k, 3, "Z") @ d, UP, L * (1 if k == 0 else 0.8), L * 0.2, 0.12)


def acacia(m, H, envergure, bras, etages, penche=(0.0, 0.0)):
    rng = m.rng
    T = m.p("Trunk", "acacia_tronc")
    sel = m.sel
    cot = 11 if m.lod == 0 else 6
    R = H * 0.052
    ecorce = lambda k, i, u: 1 + 0.16 * C.hn(sel, k) + 0.07 * C.hn(sel, k, i)  # noqa: E731
    fourche = V(penche[0] * 0.4, penche[1] * 0.4, H * 0.34)
    pts = C.lisser([V(0, 0, 0), V(penche[0] * 0.1 + 0.6, penche[1] * 0.1, H * 0.13), V(penche[0] * 0.25 - 0.4, penche[1] * 0.3, H * 0.24), fourche], 3)
    rs = C.rayons(len(pts), R * 1.15, R * 0.82)
    rs[0], rs[1] = R * 1.8, R * 1.38
    T.tube(pts, rs, cot, fn=ecorce, torsion=0.9, bout=False)
    for i in range(6):  # racines
        a = i * TAU / 6 + rng.uniform(-.3, .3)
        T.tube([polaire(a, R * 0.6, R * 1.8), polaire(a, R * 1.7, R * 0.6), polaire(a, R * rng.uniform(2.8, 3.8), 0)], [R * 0.5, R * 0.3, R * 0.08], 5)
    a0 = rng.uniform(0, TAU)
    bouts = []
    for i in range(bras):
        a = a0 + i * TAU / bras + rng.uniform(-0.35, 0.35)
        port = envergure * rng.uniform(0.5, 0.8)
        zfin = H * rng.uniform(0.78, 0.92)
        fin = V(penche[0], penche[1], zfin) + polaire(a, port)
        mi = fourche.lerp(fin, 0.45) + polaire(a, -port * 0.04, H * 0.09) + polaire(a + 1.57, rng.uniform(-2.5, 2.5))
        br = C.lisser([fourche + V(0, 0, -1), mi, fin], 5)
        T.tube(br, C.rayons(len(br), R * 0.66, R * 0.17), cot - 3, fn=ecorce, torsion=0.5)
        bouts.append((fin, a))
        for j, t in enumerate((0.55, 0.75)):
            p, _, _ = C.sur(br, t)
            b = a + (1 if (i + j) % 2 else -1) * rng.uniform(0.7, 1.3)
            f2 = p + polaire(b, port * rng.uniform(0.35, 0.55), H * rng.uniform(0.1, 0.17))
            s = C.lisser([p, p.lerp(f2, 0.5) + V(0, 0, H * 0.04), f2], 3)
            T.tube(s, C.rayons(len(s), R * 0.32, R * 0.09), 5 if m.lod == 0 else 3)
            bouts.append((f2, b))
    if etages > 1:
        bouts.append((V(penche[0], penche[1], H * 0.96), 0))
        T.tube([fourche, bouts[-1][0]], [R * 0.45, R * 0.1], 5)
    par_plateau = min(110, int(1000 / len(bouts)))
    for p, a in bouts:
        r = envergure * rng.uniform(0.3, 0.43)
        plateau(m, p + V(0, 0, 0.5), r, r * rng.uniform(0.85, 1.1), r * rng.uniform(0.24, 0.33), par_plateau)
        for k in range(4 if m.lod == 0 else 0):  # rameaux visibles sous le parasol
            b = rng.uniform(0, TAU)
            T.tube([p, p + polaire(b, r * 0.45, 0.4), p + polaire(b + 0.3, r * 0.9, 0.3)], [R * 0.12, R * 0.07, 0.03], 3)


def acacia_a(m):
    acacia(m, 30, 21, 4, 2)


def acacia_b(m):
    acacia(m, 38, 25, 5, 2, (3, 1))


def acacia_c(m):
    acacia(m, 24, 18, 3, 1, (9, -2))


def acacia_d(m):
    acacia(m, 20, 16, 4, 1, (-2, 1))


# ----------------------------------------------------------------------------------------------
# Hautes herbes, épineux, tapis
# ----------------------------------------------------------------------------------------------


def brin(m, P, base, H, pente, w, az0):
    """Brin courbé par le vent (+X)."""
    rng = m.rng
    seg = 5 if m.lod == 0 else 3
    pts = [Vector(base)]
    d = V(math.cos(az0) * 0.22, math.sin(az0) * 0.22, 1).normalized()
    for i in range(seg):
        d = (d + V(pente * (i + 0.5) / seg * 1.7, rng.gauss(0, 0.04), -pente * (i / seg) ** 2 * 0.75)).normalized()
        pts.append(pts[-1] + d * H / seg)
    cote = d.cross(UP)
    cote = cote.normalized() if cote.length > 1e-3 else V(0, 1, 0)
    cote = Matrix.Rotation(rng.uniform(-0.7, 0.7), 3, "Z") @ cote
    P.bande(pts, [w * (1 - (i / seg) ** 1.6) for i in range(seg + 1)], cote)
    return pts[-1], d


def touffes(m, centres, H, pente, epis=0):
    rng = m.rng
    A, B = m.p("Foliage_A", "herbe_a", False), m.p("Foliage_B", "herbe_b", False)
    k = 1 if m.lod == 0 else 0.34
    for cx, cy, r, n, ech in centres:
        for i in range(max(4, int(n * k))):
            a = i * 2.39996
            d = r * math.sqrt((i + 0.5) / max(4, int(n * k)))
            h = H * ech * rng.uniform(0.6, 1.12) * (1 - 0.25 * d / r)
            brin(m, A if d < r * 0.55 else B, V(cx, cy) + polaire(a, d), h, pente * rng.uniform(0.7, 1.3), 0.24 / (k ** 0.6), a)
    if epis:
        E = m.p("Accent", "epi", False)
        for i in range(int(epis * (1 if m.lod == 0 else 0.4))):
            cx, cy, r, n, ech = centres[i % len(centres)]
            base = V(cx, cy) + polaire(i * 2.39996, r * rng.random())
            bout, d = brin(m, B, base, H * ech * rng.uniform(1.1, 1.35), pente * 0.75, 0.14, i)
            for j in range(7 if m.lod == 0 else 3):
                p = bout - d * j * 0.22
                for s in (-1, 1):
                    E.feuille(p, d * 0.6 + V(0, s * 0.5, -0.1 * j), UP if s > 0 else V(1, 0, 0), 0.65, 0.13, 0.25, double=True)


def herbes_a(m):
    touffes(m, [(0, 0, 1.6, 95, 1.0), (2.8, 1.8, 1.0, 40, 0.7), (-2.2, -1.7, 1.1, 45, 0.75)], 5.2, 0.2)


def herbes_b(m):
    touffes(m, [(0, 0, 1.7, 100, 1.0), (3.4, -1.6, 1.2, 55, 0.8), (-3, 1.4, 1.0, 35, 0.65)], 5.6, 0.48)


def herbes_c(m):
    touffes(m, [(0, 0, 1.5, 80, 1.0), (1.2, 2.8, 1.0, 40, 0.8), (-2.6, -1.0, 0.9, 30, 0.7)], 4.8, 0.28, epis=26)


def epineux(m, H, R, ntiges, etale, fleurs=0):
    rng = m.rng
    T = m.p("Trunk", "epine_bois", False)
    A, B = m.p("Foliage_A", "epine_a", False), m.p("Foliage_B", "epine_b", False)
    bas = m.lod == 1
    bouts = []
    for i in range(ntiges):
        a = i * 2.39996
        d = polaire(a, etale * rng.uniform(0.4, 1.2), rng.uniform(0.5, 1.2))
        br = C.pousse(rng, polaire(a, 0.3), d, H * rng.uniform(0.75, 1.15), 4, 0.02, 0.2)
        T.tube(br, C.rayons(5, R, R * 0.18), 5 if not bas else 3)
        bouts.append(br)
        for j in range(2 if bas else 4):
            p, tan, _ = C.sur(br, 0.3 + 0.18 * j)
            d2 = (tan * 0.4 + polaire(a + rng.uniform(-2, 2), 1, rng.uniform(-0.2, 0.7))).normalized()
            s = C.pousse(rng, p, d2, H * rng.uniform(0.25, 0.45), 3, 0.0, 0.22)
            T.tube(s, C.rayons(4, R * 0.42, 0.03), 4 if not bas else 3)
            bouts.append(s)
    for br in bouts:
        if not bas:
            for k in range(6):  # épines
                p, tan, _ = C.sur(br, rng.uniform(0.15, 0.95))
                u, v = C.repere(tan)
                an = rng.uniform(0, TAU)
                n = (u * math.cos(an) + v * math.sin(an) + tan * 0.5).normalized()
                T.tube([p, p + n * rng.uniform(0.35, 0.65)], [0.07, 0.01], 3, bout=False)
        for k in range(5 if bas else 17):
            p, _, _ = C.sur(br, rng.uniform(0.35, 1.0))
            p += V(rng.uniform(-.5, .5), rng.uniform(-.5, .5), rng.uniform(-.4, .5))
            d = polaire(rng.uniform(0, TAU), 1, rng.uniform(-0.3, 0.8))
            (B if p.z > H * 0.45 else A).feuille(p, d, UP, 0.95 if bas else 0.6, 0.38 if bas else 0.22, 0.2, double=True)
    if fleurs:
        F = m.p("Accent", "ruban_rouge", False)
        for i in range(fleurs if not bas else fleurs // 3):
            p, _, _ = C.sur(rng.choice(bouts), rng.uniform(0.5, 1.0))
            for j in range(5):
                F.feuille(p + V(0, 0, 0.15), polaire(j * TAU / 5, 1, 0.5), UP, 0.45, 0.16, 0.2, double=True)


def epineux_a(m):
    epineux(m, 6.5, 0.36, 9, 0.9)


def epineux_b(m):
    epineux(m, 4.2, 0.3, 11, 1.8)


def epineux_c(m):
    epineux(m, 8.5, 0.5, 6, 0.55, fleurs=34)


def rosette(m, c, n, L, larg, dresse):
    rng = m.rng
    A, B = m.p("Foliage_A", "jungle", False), m.p("Foliage_B", (126, 182, 74), False)
    for i in range(n):
        a = i * 2.39996
        d = polaire(a, 1, dresse * rng.uniform(0.6, 1.4))
        (B if i % 2 else A).feuille(c, d, UP, L * rng.uniform(0.7, 1.15), larg, 0.18, double=True)


def fleur(m, p, s, coul_piece="Accent"):
    F = m.p(coul_piece, "orchidee", False)
    for j in range(5):
        F.feuille(p, polaire(j * TAU / 5, 1, 0.35), UP, s, s * 0.36, 0.15)


def tapis(m, R, eau=False, roseaux=0, fleurs=0, touff=60):
    rng = m.rng
    A, B = m.p("Foliage_A", "jungle", False), m.p("Foliage_B", (126, 182, 74), False)
    bas = m.lod == 1
    rin = R * 0.42 if eau else 0
    if eau:
        W = m.p("Glass", (86, 176, 182), False)
        n = 28
        bord = [polaire(i * TAU / n, rin * (1 + 0.2 * C.hn(m.sel, i)), 0.25) for i in range(n)]
        for i in range(n):
            W.poly([V(0, 0, 0.25), bord[i], bord[(i + 1) % n]])
        S = m.p("Accent", "orchidee", False)
        P = m.p("Trunk", "pierre", False)
        for i in range(n):
            p = bord[i] * 1.06
            P.roche(V(p.x, p.y, 0.25), rng.uniform(.5, 1.1), rng.uniform(.5, 1.0), rng.uniform(.35, .7), rng, 0 if bas else 1)
        for i in range(7):  # nénuphars
            c = polaire(i * 2.4, rin * rng.uniform(.2, .7), 0.32)
            r = rng.uniform(.6, 1.1)
            ring = [c + polaire(0.5 + k * 5.4 / 9, r) for k in range(10)]
            for k in range(9):
                B.poly([c + V(0, 0, 0.05), ring[k], ring[k + 1]])
            if i % 3 == 0:
                fleur(m, c + V(0, 0, 0.2), 0.7)
        del S
    for i in range(int(touff * (0.4 if bas else 1))):
        a = i * 2.39996
        d = rin * 1.15 + (R - rin * 1.15) * math.sqrt((i + 0.5) / int(touff * (0.4 if bas else 1)))
        c = polaire(a, d, 0.05)
        ech = 1 - 0.5 * (d / R) ** 2
        if i % 3 == 0:
            rosette(m, c, 9 if not bas else 6, 2.6 * ech, 0.7 * ech, 0.55)
        else:
            for j in range(9 if not bas else 5):
                b = j * 2.39996
                dd = polaire(b, 0.35, 1).normalized()
                bout = c + dd * rng.uniform(1.0, 2.3) * ech + polaire(b, 0.3)
                (A if (i + j) % 3 else B).bande([c + polaire(b, 0.25), c.lerp(bout, 0.55) + V(0, 0, 0.25), bout],
                                                [0.34, 0.22, 0.0], polaire(b + 1.57))
    for i in range(int(fleurs * (0.4 if bas else 1))):
        p = polaire(i * 2.1 + 0.7, rng.uniform(rin * 1.2 + 1, R * 0.9), rng.uniform(0.7, 1.6))
        m.p("Trunk", "pierre", False).bande([V(p.x, p.y, 0), p], [0.1, 0.07], V(1, 0, 0))
        fleur(m, p, rng.uniform(0.55, 0.95))
    if roseaux:
        M = m.p("Trunk", "pierre", False)
        for i in range(int(roseaux * (0.4 if bas else 1))):
            a = 2.2 + rng.uniform(-0.9, 0.9) + (2.6 if i % 4 == 0 else 0)
            c = polaire(a, rin * 1.12 + rng.uniform(0, 1.6))
            h = rng.uniform(4, 7.5)
            haut = c + V(rng.uniform(-.8, .8), rng.uniform(-.8, .8), h)
            (B if i % 2 else A).bande([c, c.lerp(haut, 0.5), haut], [0.3, 0.2, 0.0], polaire(a + 1.57))
            if i % 3 == 0:
                q = c + V(rng.uniform(-.3, .3), rng.uniform(-.3, .3), h * 0.85)
                A.tube([c, q], [0.08, 0.05], 3)
                M.tube([q, q + V(0, 0, 0.3), q + V(0, 0, 1.3)], [0.08, 0.24, 0.16], 5)


def tapis_oasis_a(m):
    tapis(m, 12, fleurs=26, touff=95)


def tapis_oasis_b(m):
    tapis(m, 14, eau=True, roseaux=70, fleurs=14, touff=80)


def tapis_oasis_c(m):
    tapis(m, 8, roseaux=20, fleurs=36, touff=45)


VENT = "Le vent couche les brins vers +X : tourner le modèle selon le vent du quart de journée."
MODELES = [
    ("palmier_droit", palmier_droit, PALMERAIE, "Palmier droit à noix."),
    ("palmier_penche", palmier_penche, PALMERAIE, "Palmier penché (+X)."),
    ("palmier_bouquet", palmier_bouquet, PALMERAIE, "Trois troncs en bouquet."),
    ("palmier_jeune", palmier_jeune, PALMERAIE, "Jeune palmier à tronc court."),
    ("palmier_mort", palmier_mort, PALMERAIE, "Palmier mort, cime brisée, palmes au sol."),
    ("dattier_fleurs_a", dattier_fleurs_a, ["oasis"], "Dattier en fleurs, régimes et rejets."),
    ("dattier_fleurs_b", dattier_fleurs_b, ["oasis"], "Dattier en fleurs, plus petit, penché."),
    ("acacia_parasol_a", acacia_a, STEPPE, "Acacia parasol."),
    ("acacia_parasol_b", acacia_b, STEPPE, "Grand acacia parasol."),
    ("acacia_parasol_c", acacia_c, STEPPE, "Acacia couché par le vent vers +X."),
    ("acacia_parasol_d", acacia_d, STEPPE, "Petit acacia."),
    ("herbes_steppe_a", herbes_a, STEPPE, VENT + " Vent léger."),
    ("herbes_steppe_b", herbes_b, STEPPE, VENT + " Vent fort."),
    ("herbes_steppe_c", herbes_c, STEPPE, VENT + " Avec épis."),
    ("epineux_a", epineux_a, STEPPE + ["desert_rocheux"], "Arbuste épineux dressé."),
    ("epineux_b", epineux_b, STEPPE + ["desert_rocheux"], "Arbuste épineux étalé."),
    ("epineux_c", epineux_c, STEPPE, "Grand épineux à fleurs rouges."),
    ("tapis_oasis_a", tapis_oasis_a, ["oasis"], "Tapis d'herbes, rosettes et fleurs."),
    ("tapis_oasis_b", tapis_oasis_b, ["oasis"], "Mare avec nénuphars, roseaux et pierres. Glass = eau (Trunk = pierres et massettes)."),
    ("tapis_oasis_c", tapis_oasis_c, ["oasis"], "Petit tapis fleuri à roseaux."),
]


def rangee(noms, pas, y):
    """Modèles relus depuis leur fonction, alignés pour l'aperçu."""
    d = {n: f for n, f, _, _ in MODELES}
    for i, n in enumerate(noms):
        m = C.Modele(n, 1, 0)
        d[n](m)
        m.poser()
        C.instancier(m, ((i - (len(noms) - 1) / 2) * pas, y, 0))


def apercus():
    for fichier, lignes, cam in (
        ("steppe_desert_lot1a.png", [(["palmier_droit", "palmier_penche", "palmier_bouquet", "palmier_jeune", "palmier_mort"], 34, 0),
                                     (["acacia_parasol_a", "acacia_parasol_b", "acacia_parasol_c", "acacia_parasol_d"], 48, 70)],
         ((0, 20, 20), 270, 0, 11, 50)),
        ("steppe_desert_lot1b.png", [(["herbes_steppe_a", "herbes_steppe_b", "herbes_steppe_c", "epineux_a", "epineux_b", "epineux_c"], 12, -16),
                                     (["tapis_oasis_a", "tapis_oasis_b", "tapis_oasis_c"], 30, 8),
                                     (["dattier_fleurs_a", "dattier_fleurs_b"], 34, 36)],
         ((0, 2, 9), 130, 0, 19, 50)),
    ):
        C.vider()
        C.scene_rendu()
        C.sol(C.COUL["sable"])
        for noms, pas, y in lignes:
            rangee(noms, pas, y)
        C.camera(*cam)
        C.rendre(os.path.join(C.PREV, fichier))


def main():
    for nom, f, biomes, notes in MODELES:
        if C.choisi(nom):
            C.livrer(f, nom, biomes, notes, loin=nom.startswith(("palmier", "dattier", "acacia")))
    if not C.flag("--no-render"):
        apercus()


if __name__ == "__main__":
    main()
