"""Lot 2 : l'Arbre aux Rubans (environ 230 studs), en quatre modèles posés au même point d'origine.

sh tools/blender/file4.sh art/blender/carte/steppe_desert_rubans.py -- [--no-render] [--no-export]

arbre_aux_rubans           bois tressé creux (passage au sud), écorce en plaques, racines
arbre_aux_rubans_couronne  feuillage en étages plats
arbre_aux_rubans_rubans    rubans noués, cinq âges de couleur
arbre_aux_rubans_offrandes cercle de pierres, autels, bols, lampes, cairns
"""
import math
import os
import random
import sys

import bpy  # noqa: F401  (le module bpy doit précéder mathutils)
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import steppe_desert_commun as C  # noqa: E402
from steppe_desert_commun import TAU, UP, V, polaire  # noqa: E402

PORTE = -math.pi / 2  # le trou dans le tronc regarde le sud (-Y)
H_PORTE = 27.0
NC = 6


def ecart(a, b):
    return (a - b + math.pi) % TAU - math.pi


def interp(table, z):
    for (z0, v0), (z1, v1) in zip(table, table[1:]):
        if z <= z1:
            return v0 + (v1 - v0) * max(0.0, z - z0) / (z1 - z0)
    return table[-1][1]


R_AXE = ((-4, 34), (8, 23), (30, 17), (62, 14), (92, 17), (118, 25))   # distance des cordes à l'axe
R_CORDE = ((-4, 12.5), (10, 10.5), (45, 9), (90, 8), (118, 7))         # rayon d'une corde
R_COEUR = ((0, 17), (16, 13), (60, 8), (95, 9), (118, 12))             # âme sombre, au fond des creux


def angle_corde(j, z):
    """Droites sous le passage, puis torsion de plus d'un demi-tour : aucune ne barre l'ouverture."""
    a = PORTE + (j + 0.5) * TAU / NC + 3.7 * (max(z - 20, 0) / 98) ** 1.15
    if z < 30:
        d = ecart(a, PORTE)
        a += 0.36 * (1 - (max(z, 0) / 30) ** 2) * (1 - abs(d) / math.pi) * (1 if d >= 0 else -1)
    return a


def point_corde(j, z):
    return polaire(angle_corde(j, z), interp(R_AXE, z), z)


def bord_tronc(z, ang):
    """Distance à l'axe de la surface du tronc dans la direction ang (pour ceinturer et poser)."""
    u = polaire(ang)
    best = interp(R_COEUR, z)
    for j in range(NC):
        c, r = point_corde(j, z), interp(R_CORDE, z) * 1.04
        le, tr_ = c.x * u.x + c.y * u.y, abs(c.x * u.y - c.y * u.x)
        if tr_ < r and le > 0:
            best = max(best, le + math.sqrt(r * r - tr_ * tr_))
    return best


_SQ = None


def squelette():
    """Charpentières, plateaux de feuillage et racines : communs au bois et aux rubans (graine propre)."""
    global _SQ
    if _SQ:
        return _SQ
    rng = random.Random("rubans-squelette")
    branches, plateaux = [], []  # (points, r0, r1) ; (centre, rayon, épaisseur)
    # (nombre, départ z, portée, hauteur au bout, rayon du plateau, rayon de la branche, décalage d'angle)
    etages = ((7, 100, (150, 178), 120, 40, 8.0, 0.2), (6, 110, (100, 124), 164, 36, 6.6, 0.65), (4, 117, (58, 74), 197, 31, 5.2, 0.1))
    for e, (n, z0, port, zf, rp, rb, dec) in enumerate(etages):
        for i in range(n):
            a = dec + i * TAU / n + rng.uniform(-0.16, 0.16)
            p = rng.uniform(*port)
            z1 = zf + rng.uniform(-7, 7)
            j = min(range(NC), key=lambda k: abs(ecart(angle_corde(k, z0), a - 0.5)))
            dep = point_corde(j, z0 - 8)
            br = C.lisser([dep, polaire(a - 0.35, 30, z0 + (z1 - z0) * 0.45 + 6), polaire(a - 0.06, p * 0.5, z1 - 2 + rng.uniform(-4, 9)),
                           polaire(a + 0.09, p * 0.75, z1 - 9), polaire(a, p, z1 - 2)], 3)
            branches.append((br, rb, 1.3))
            plateaux.append((br[-1] + V(0, 0, 4), rp * rng.uniform(0.86, 1.16), 11.5))
            q = C.sur(br, 0.66)[0]
            s = 1 if (i + e) % 2 else -1
            f = q + polaire(a + s * rng.uniform(0.9, 1.3), rng.uniform(24, 38), rng.uniform(3, 10))
            br2 = C.lisser([q, q.lerp(f, 0.5) + V(0, 0, 8), f], 3)
            branches.append((br2, rb * 0.45, 0.8))
            plateaux.append((f + V(0, 0, 3), rp * rng.uniform(0.55, 0.72), 8.5))
    cime = C.lisser([V(0, 0, 90), V(-6, 3, 150), V(5, -2, 196), V(0, 0, 222)], 5)
    branches.append((cime, 9.0, 1.4))
    plateaux.append((V(0, 0, 222), 42, 13))
    racines = []
    for k in range(11):
        a = k * TAU / 11 + rng.uniform(-0.14, 0.14) + 0.1
        if abs(ecart(a, PORTE)) < 0.33:  # le chemin du passage reste libre
            a = PORTE + 0.36 * (1 if ecart(a, PORTE) >= 0 else -1)
        loin = rng.uniform(82, 112)
        tour = rng.uniform(0.12, 0.3) * (1 if k % 3 else -1)
        ctrl = [polaire(a - 0.1, 20, rng.uniform(19, 30)), polaire(a, 33, 9), polaire(a + tour * 0.3, loin * 0.45, -1.5),
                polaire(a + tour * 0.7, loin * 0.62, rng.uniform(4, 9)), polaire(a + tour * 0.5, loin * 0.82, -1.0), polaire(a + tour, loin, -0.5)]
        rac = C.lisser(ctrl, 3)
        racines.append((rac, rng.uniform(7.2, 9.5), 0.7))
        q = C.sur(rac, 0.4)[0]
        cote = a + tour + (0.8 if k % 2 else -0.8)
        petit = C.lisser([q, q + polaire(cote, 13, 1.5), q + polaire(cote + 0.2, rng.uniform(22, 32), -q.z - 0.5)], 4)
        racines.append((petit, 3.2, 0.4))
    _SQ = (branches, plateaux, racines)
    return _SQ


def plaque(P, c, n, long_, larg, ep, lon, rng):
    """Plaque d'écorce : hexagone irrégulier allongé selon `long_`, soulevé de ep, à bords tombants."""
    u = (long_ - n * long_.dot(n)).normalized()
    v = n.cross(u)
    contour = [(-0.5, 0), (-0.25, -0.46), (0.27, -0.5), (0.5, 0.02), (0.24, 0.46), (-0.28, 0.5)]  # sens direct
    bas, haut = [], []
    for x, y in contour:
        q = c + u * x * lon * rng.uniform(0.8, 1.25) + v * y * larg * rng.uniform(0.75, 1.2)
        bas.append(P.v(q - n * 1.4))
        haut.append(P.v(q + n * ep * rng.uniform(0.5, 1.3)))
    for k in range(6):
        P.f(bas[k], bas[(k + 1) % 6], haut[(k + 1) % 6], haut[k])
    P.f(*haut)
    P.f(*reversed(bas))


def plateau(m, c, r, ep, nf, L):
    """Étage de feuillage : disque bosselé à bord déchiqueté, feuilles dessus, en bordure et dessous."""
    rng = m.rng
    A, B, M = m.p("Foliage_A", (84, 92, 40), False), m.p("Foliage_B", (162, 138, 50), False), m.p("Foliage_C", (214, 176, 70), False)
    n = 16 if m.lod == 0 else 10
    sel = rng.uniform(0, 99)
    A.tour([(0.3, -ep * 0.35), (r * 0.62, -ep * 0.3), (r * 0.86, 0), (r * 0.56, ep * 0.45), (0.3, ep * 0.72)], n, c,
           fn=lambda k, i: 1 + 0.2 * C.hn(sel, k) + 0.08 * C.hn(sel, k, i))
    for i in range(nf):
        a = i * 2.39996 + rng.uniform(-0.25, 0.25)
        t = math.sqrt((i + 0.5) / nf)
        sous = i % 11 == 0
        d = r * t * rng.uniform(0.9, 1.1)
        bosse = 1 + 0.45 * C.hn(sel, round(a * 1.6), round(t * 3))
        z = -ep * rng.uniform(0.2, 0.55) if sous else ep * (1 - t * t * 0.8) * rng.uniform(0.45, 1.05) * bosse
        p = c + V(math.cos(a) * d, math.sin(a) * d, z)
        P = A if (sous or i % 9 == 1) else (M if (z > ep * 0.3 and i % 2 == 0) else B)
        dr = polaire(a + rng.uniform(-1.1, 1.1), 1, rng.uniform(-0.45, 0.15))
        nrm = V(math.cos(a) * t * 0.6, math.sin(a) * t * 0.6, -1 if sous else 1)
        P.feuille(p, dr, nrm, L * rng.uniform(0.75, 1.25), L * 0.3, 0.16, double=False)


def arbre(m):
    rng = m.rng
    bas = m.lod == 1
    T = m.p("Trunk", (104, 70, 48))
    K = m.p("Rock", (112, 78, 54))
    W = m.p("Wood", (158, 122, 88), False)
    D = m.p("RockB", (52, 34, 26), False)
    sel = m.sel
    branches, plateaux, racines = squelette()

    # âme sombre, ouverte sur le passage
    nz = 16 if not bas else 8
    zs = [H_PORTE * i / 6 for i in range(6)] + [H_PORTE + (118 - H_PORTE) * i / (nz - 6) for i in range(nz - 5)]
    prec = None
    k = 26 if not bas else 14
    for z in zs:
        demi = 0.62 * (1 - (z / H_PORTE) ** 2) if z < H_PORTE else 0.0
        an = [D.v(polaire(PORTE + demi + (TAU - 2 * demi) * q / k, interp(R_COEUR, z) * (1 + 0.1 * C.hn(sel, q, z)), z)) for q in range(k + 1)]
        if prec:
            for q in range(k):
                D.f(prec[q], prec[q + 1], an[q + 1], an[q], double=z <= H_PORTE + 1)
        prec = an
    if not bas:  # sol de la chambre
        D.tour([(15.5, 0.25), (0.2, 0.35)], 24)

    # six grosses cordes de bois, cannelées
    seg = 34 if not bas else 14
    cot = 12 if not bas else 6
    for j in range(NC):
        zz = [-4 + 122 * i / seg for i in range(seg + 1)]
        pts = [point_corde(j, z) for z in zz]
        rs = [interp(R_CORDE, z) * (1 + 0.09 * math.sin(z * 0.11 + j * 2)) for z in zz]
        T.tube(pts, rs, cot, fn=lambda q, i, u, j=j: (1.1 if q % 2 else 0.84) * (1 + 0.1 * C.hn(sel, q, j)), torsion=3.0, bout=False)
    # cordes fines qui les enjambent à contre-pente
    if not bas:
        for j in range(5):
            zz = [27 + 80 * i / 22 for i in range(23)]  # au-dessus du passage
            pts = []
            for z in zz:
                a = j * TAU / 5 + 5.6 * z / 118 + 0.4
                pts.append(polaire(a, bord_tronc(z, a) + 0.6, z))
            K.tube(C.lisser(pts, 1), C.rayons(len(pts), 3.4, 1.4), 5, fn=lambda q, i, u: 1 + 0.2 * C.hn(sel, q, i // 3))

    # charpentières et racines
    for br, r0, r1 in branches:
        pts = br[::2] + ([br[-1]] if len(br) % 2 == 0 else []) if bas else br
        K.tube(pts, C.rayons(len(pts), r0, r1, 0.8), (8 if r0 > 4 else 5) if not bas else 4,
               fn=lambda q, i, u: 1 + 0.14 * C.hn(sel, q) + 0.07 * C.hn(sel, q, i))
    for rac, r0, r1 in racines:
        pts = rac[::3] + [rac[-1]] if bas else rac
        K.tube(pts, C.rayons(len(pts), r0, r1), (8 if r0 > 5 else 5) if not bas else 4,
               fn=lambda q, i, u: (1.12 if q % 3 == 0 else 0.93) * (1 + 0.08 * C.hn(sel, q, i)), torsion=1.6)

    # écorce en plaques qui suivent la torsion
    np_ = 56 if not bas else 12
    for j in range(NC):
        for i in range(np_):
            z = 1.5 + (i + rng.uniform(0, 0.6)) * 112 / np_
            tan = (point_corde(j, z + 2) - point_corde(j, z - 2)).normalized()
            c0 = point_corde(j, z)
            dehors = V(c0.x, c0.y, 0).normalized()
            dehors = (dehors - tan * dehors.dot(tan)).normalized()
            dehors = Matrix.Rotation(rng.uniform(-1.05, 1.05), 3, tan) @ dehors
            r = interp(R_CORDE, z) * 0.98
            c = c0 + dehors * r
            if abs(ecart(math.atan2(c.y, c.x), PORTE)) < 0.3 and z < H_PORTE:
                continue
            gros = 1.0 if not bas else 2.2
            plaque(W, c, dehors, tan, rng.uniform(2.4, 4.4) * gros, rng.uniform(0.7, 1.3), rng.uniform(7, 14) * gros, rng)
    if not bas:
        for rac, r0, r1 in racines[::2]:
            for i in range(9):
                t = 0.05 + i * 0.075
                p, tan, f = C.sur(rac, t)
                r = r0 + (r1 - r0) * t
                n = (UP - tan * tan.z).normalized()
                n = Matrix.Rotation(rng.uniform(-0.8, 0.8), 3, tan) @ n
                if p.z + r > 1:
                    plaque(W, p + n * r * 0.95, n, tan, r * 0.6, 0.6, r * 1.5, rng)
        # nervures de bois qui montent dans la chambre et se rejoignent en voûte
        for i in range(7):
            a = math.pi / 2 + (i - 3) * 0.66
            W.tube([polaire(a, 15.8, 0), polaire(a + 0.1, 14.6, 9), polaire(a + 0.3, 13, 18), polaire(a + 0.6, 7, 25), polaire(a + 0.9, 1, 27)],
                   [1.7, 1.1, 1.0, 0.8, 0.5], 6)
        # lèvre du passage : bourrelet de bois cicatrisé
        levre = []
        for i in range(25):
            u = -1 + 2 * i / 24
            z = (H_PORTE + 1) * (1 - abs(u) ** 2.4)
            demi = 0.6 * (1 - min(1, z / H_PORTE) ** 2)
            a = PORTE + demi * (1 if u > 0 else -1)
            levre.append(polaire(a, max(interp(R_COEUR, z) + 1.5, 15.5 if z < 20 else 12), z))
        W.tube(levre, [2.0 + 0.5 * C.hn(sel, i) for i in range(25)], 8, bout=True)

    for i in range(14):
        a = i * TAU / 14
        if abs(ecart(a, PORTE)) < 0.6:
            continue
        m.col(polaire(a, 20, 30), (9, 9, 60), a)
    for rac, r0, r1 in racines[::2]:
        for t0 in (0.08, 0.3, 0.55):
            p, q = C.sur(rac, t0)[0], C.sur(rac, t0 + 0.2)[0]
            h = max(p.z, q.z) + r0 * (1 - t0)
            if h > 2:
                d = q - p
                m.col(((p.x + q.x) / 2, (p.y + q.y) / 2, h / 2), (d.length, r0 * (1.6 - t0), h), math.atan2(d.y, d.x))
    m.point("chambre_du_tronc", (0, 0, 0.5))
    m.porte = [0, -24, 0]
    for p in m.pieces.values():  # les racines et les cordes s'enfoncent : rien sous le sol
        p.vs = [(x, y, max(z, 0.0)) for x, y, z in p.vs]


def couronne(m):
    m.hors_sol = True
    _, plateaux, _ = squelette()
    bas = m.lod == 1
    aire = sum(r * r for _, r, _ in plateaux)
    total = 4300 if not bas else 1100
    for c, r, ep in plateaux:
        plateau(m, c, r, ep, max(12, int(total * r * r / aire)), 9.5 if not bas else 17)


COULEURS_AGES = {"Accent": (222, 62, 48), "Trim": (244, 238, 224), "RockB": (178, 112, 100), "Sand": (204, 188, 160), "Wood": (146, 124, 108)}


def ruban(m, nom, o, L, larg, vent):
    rng = m.rng
    P = m.p(nom, COULEURS_AGES[nom], False)
    vieux = nom in ("Wood", "RockB", "Sand")
    seg = (5 if L > 12 else 3) if m.lod == 0 else 2
    phase, az = rng.uniform(0, TAU), rng.uniform(0, TAU)
    cote = polaire(az)
    pts, ws, cotes = [], [], []
    for i in range(seg + 1):
        t = i / seg
        p = o + V(vent * L * t ** 1.4, 0, -L * t * (1 - 0.45 * vent * t))
        p += polaire(az + 1.57, math.sin(phase + t * 6) * L * 0.06 * t)
        pts.append(p)
        w = larg * (0.5 if i == 0 else 1.0)
        if i == seg:
            w = 0.0 if vieux else w * 0.55
        elif vieux:
            w *= rng.uniform(0.45, 1.0)  # bords effilochés
        ws.append(w)
        cotes.append(Matrix.Rotation(math.sin(phase + t * 4) * 0.9, 3, "Z") @ cote)
    P.bande(pts, ws, cotes)
    if m.lod == 0 and L > 7:  # nœud et second brin
        P.bande([o + V(0, 0, 0.5), o + polaire(az + 1.57, larg * 0.9, -larg * 0.5), o + polaire(az + 1.57, larg * 0.5, -larg * 2.4)],
                [larg * 0.9, larg * 0.6, 0.0], cote)


def tirer_age(rng):
    x = rng.random()
    return "Accent" if x < 0.3 else "Trim" if x < 0.52 else "RockB" if x < 0.68 else "Sand" if x < 0.84 else "Wood"


def noues(m):
    m.hors_sol = True
    rng = m.rng
    bas = m.lod == 1
    branches, plateaux, racines = squelette()
    gros = 1.0 if not bas else 2.0
    total = 1000 if not bas else 330
    poids = [r for _, r, _ in plateaux]
    for i in range(total):
        if i % 3:  # sous les plateaux de feuilles
            c, r, ep = rng.choices(plateaux, poids)[0]
            a, d = rng.uniform(0, TAU), r * math.sqrt(rng.uniform(0.08, 0.85))
            o = c + polaire(a, d, -ep * 0.35)
        else:  # le long des charpentières
            br, r0, r1 = rng.choice(branches)
            t = rng.uniform(0.35, 1.0)
            o = C.sur(br, t)[0] + V(0, 0, -(r0 + (r1 - r0) * t) * 0.9)
        age = tirer_age(rng)
        x = rng.random()
        L = rng.uniform(4, 10) if x < 0.45 else rng.uniform(12, 28) if x < 0.93 else rng.uniform(48, 92)
        if age == "Wood":
            L *= 0.6
        if L > 40:
            age = "Accent" if i % 2 else "Trim"  # les grandes bannières sont neuves
        L = min(L, o.z - 34)
        if L < 3:
            continue
        larg = rng.uniform(1.0, 1.9) * (1.9 if L > 40 else 1.0) * gros
        ruban(m, age, o, L, larg, rng.uniform(0.1, 0.34))
    # ceintures autour du tronc, au-dessus du passage
    for i, (z, age) in enumerate(((31, "Sand"), (37, "Accent"), (44, "Wood"), (55, "Trim"), (68, "RockB"), (81, "Accent"))):
        k = 44 if not bas else 16
        an = []
        for q in range(k + 1):
            a = q / k * TAU
            zz = z + math.sin(a * 2 + i) * 1.8
            an.append(polaire(a, bord_tronc(zz, a) + 1.5, zz))
        m.p(age, COULEURS_AGES[age], False).bande(an, [1.8 if not bas else 3] * (k + 1), UP)
        for q in range(4 if not bas else 2):
            a = i * 1.9 + q * 1.6
            ruban(m, age, polaire(a, bord_tronc(z, a) + 1.9, z), rng.uniform(6, 15), 1.4 * gros, 0.08)
    # noués aux arches des racines, à portée de main
    for j, (rac, r0, r1) in enumerate(racines[::2]):
        for i in range(12 if not bas else 4):
            t = rng.uniform(0.5, 0.75)
            p = C.sur(rac, t)[0]
            r = r0 + (r1 - r0) * t
            o = p + V(rng.uniform(-r, r), rng.uniform(-r, r), r * 0.9)
            if o.z > 4:
                ruban(m, tirer_age(rng), o, min(rng.uniform(2.5, 6), o.z - 0.5), 0.7 * gros, 0.15)
    ruban(m, "Sand", V(5.5, -25, 8.5), 5.0, 1.2, 0.12)
    m.p("Wood", COULEURS_AGES["Wood"], False).tube([V(5.5, -25, 0), V(5.5, -25, 8.8)], [0.45, 0.25], 6)
    m.point("serment", (0, -44, 0), quete="c4_08", texte="chacun y noue une promesse")
    m.point("ruban_enfant", (5.5, -25, 7), quete="c4_08")


def bol(P, c, r):
    P.tour([(0.1, 0), (r * 0.6, 0), (r, r * 0.62), (r * 0.82, r * 0.62), (r * 0.5, r * 0.22), (0.1, r * 0.18)], 9, c)


def offrandes(m):
    m.hors_sol = False
    rng = m.rng
    bas = m.lod == 1
    S = m.p("Stone", "gres", False)
    S2 = m.p("RockB", (132, 104, 86), False)
    W = m.p("Wood", "bois", False)
    A = m.p("Accent", (178, 98, 62), False)
    T = m.p("Trim", (222, 208, 178), False)
    G = m.p("Glow", (255, 196, 96), False)

    # cercle irrégulier : rayon qui ondule, trous, pierres levées, couchées, doublées
    a = PORTE + 0.32
    i = 0
    while a < PORTE + TAU - 0.3:
        r = 118 + 9 * math.sin(a * 2.3) + 6 * math.sin(a * 5.1 + 1) + rng.uniform(-4, 4)
        genre = rng.random()
        P = S if rng.random() < 0.6 else S2
        if genre < 0.14:  # levée
            h = rng.uniform(5, 11)
            P.roche(polaire(a, r, h * 0.55), rng.uniform(1.6, 2.6), rng.uniform(1.0, 1.7), h * 0.7, rng, 1 if not bas else 0, 0.18,
                    Matrix.Rotation(a, 3, "Z") @ Matrix.Rotation(rng.uniform(-0.2, 0.2), 3, "X"))
            m.col(polaire(a, r, h / 2), (3.4, 4, h), a)
        elif genre < 0.24:  # couchée
            P.roche(polaire(a, r + rng.uniform(-3, 3), 0.8), rng.uniform(3, 5), rng.uniform(1.4, 2.2), 1.2, rng, 1 if not bas else 0, 0.2,
                    Matrix.Rotation(a + rng.uniform(0, 3), 3, "Z"))
        elif genre < 0.92:
            h = rng.uniform(0.8, 2.6)
            P.roche(polaire(a, r, h * 0.6), rng.uniform(1.0, 2.8), rng.uniform(0.9, 2.2), h, rng, 1 if not bas else 0, 0.3)
            if genre > 0.8:
                P.roche(polaire(a + 0.012, r + 3.5, 0.6), 1.3, 1.1, 0.9, rng, 0, 0.3)
        a += rng.uniform(0.026, 0.075)
        i += 1

    # cairns
    for k in range(11):
        an = k * 2.39996 + 0.5
        if abs(ecart(an, PORTE)) < 0.2:
            an += 0.4
        c = polaire(an, rng.uniform(96, 112))
        z, s = 0.0, rng.uniform(1.5, 2.5)
        for q in range(rng.randint(3, 6)):
            S.roche(c + V(rng.uniform(-.2, .2), rng.uniform(-.2, .2), z + s * 0.38), s, s * 0.85, s * 0.45, rng, 0 if bas else 1, 0.14)
            z += s * 0.72
            s *= 0.8

    # autel devant le passage : dalle sur deux pierres, bols, lampes
    ax = -17  # l'autel est à gauche du chemin : le passage reste dégagé
    for x in (ax - 5, ax + 5):
        S2.roche(V(x, -40, 1.2), 1.8, 2.4, 1.7, rng, 1, 0.2)
    S.roche(V(ax, -40, 3.1), 8.4, 3.4, 0.8, rng, 2 if not bas else 0, 0.08)
    m.col((ax, -40, 2), (16, 6.5, 4))
    for x in (-5.5, -2.6, 0.6, 3.4, 6):
        bol(A, V(ax + x, -40 + rng.uniform(-1.2, 1.2), 3.75), rng.uniform(0.7, 1.25))
    for x in (-7, 7):
        bol(T, V(ax + x, -40, 3.75), 0.7)
        G.roche(V(ax + x, -40, 4.7), 0.3, 0.3, 0.7, rng, 0, 0.15)

    # poteaux d'offrande à traverses (cornes, fers, queues de crin)
    for x, y, h in ((-13, -44, 13), (13, -45, 11), (-58, -62, 9), (66, 38, 10), (-70, 44, 12)):
        b = V(x, y, 0)
        W.tube([b, b + V(rng.uniform(-.5, .5), rng.uniform(-.5, .5), h)], [0.65, 0.4], 7)
        W.poutre(b + V(-2.8, 0, h * 0.82), b + V(2.8, 0.2, h * 0.86), 0.5, 0.5, 0.06, rng)
        for s in (-1, 1):
            T.tube([b + V(0, 0, h), b + V(s * 1.6, 0, h + 0.5), b + V(s * 2.5, 0, h + 2.0)], [0.55, 0.4, 0.05], 6)
            for q in range(5 if not bas else 2):
                o = b + V(s * (0.8 + q * 0.4), rng.uniform(-.2, .2), h * 0.83)
                W.bande([o, o + V(0.2 * s, 0, -2.0), o + V(0.4 * s, 0.1, -rng.uniform(3, 4.5))], [0.2, 0.35, 0.0], V(1, 0.3, 0))
        m.col((x, y, h / 2), (1.4, 1.4, h))

    # crânes d'aurochs, jarres, ballots, selles posées sur les racines
    for x, y, an in ((-19, -37, 0.6), (21, -34, -0.7), (-3, -47, 0.1)):
        c = V(x, y, 1.0)
        rz = Matrix.Rotation(an, 3, "Z")
        T.roche(c, 1.1, 1.5, 0.9, rng, 1, 0.08, rz)
        T.roche(c + rz @ V(0, -1.6, -0.3), 0.6, 1.0, 0.5, rng, 1, 0.08, rz)
        for s in (-1, 1):
            T.tube([c + rz @ V(s * 0.8, 0.3, 0.3), c + rz @ V(s * 2.3, 0.2, 0.7), c + rz @ V(s * 2.8, -0.6, 1.9)], [0.38, 0.28, 0.03], 6)
            D = m.p("RockB", (132, 104, 86), False)
            D.roche(c + rz @ V(s * 0.45, -0.95, 0.35), 0.28, 0.28, 0.25, rng, 0, 0.1)
    for k in range(16):
        an = PORTE + (0.12 + 0.05 * (k // 2)) * (1 if k % 2 else -1) * 1.6
        c = polaire(an, rng.uniform(27, 56))
        s = rng.uniform(0.8, 1.7)
        if k % 3 == 0:  # jarre
            A.tour([(0.1, 0), (s * 0.7, 0), (s, s * 0.9), (s * 0.75, s * 1.7), (s * 0.45, s * 1.95), (s * 0.6, s * 2.2), (s * 0.4, s * 2.2)], 10, c)
        elif k % 3 == 1:
            bol(A, c, s * 0.8)
        else:  # ballot ficelé
            A.roche(c + V(0, 0, s * 0.6), s, s * 0.75, s * 0.7, rng, 1, 0.1)
            for dx in (-0.4, 0.4):
                W.tube([c + V(dx * s, -s * 0.85, 0.1), c + V(dx * s, -s * 0.5, s * 1.3), c + V(dx * s, s * 0.5, s * 1.3), c + V(dx * s, s * 0.85, 0.1)],
                       [0.09] * 4, 4)
    # lampes le long du chemin et dans la chambre
    for y in (-52, -66, -80, -96):
        for x in (-6, 6):
            xx = x + rng.uniform(-1.5, 1.5)
            S.roche(V(xx, y, 1.0), 0.9, 0.9, 1.4, rng, 1 if not bas else 0, 0.2)
            bol(A, V(xx, y, 2.2), 0.7)
            G.roche(V(xx, y, 3.0), 0.28, 0.28, 0.6, rng, 0, 0.1)
    S.roche(V(0, 5, 1.4), 3.6, 2.4, 1.6, rng, 1, 0.14)
    bol(A, V(0, 5, 2.8), 1.1)
    for x in (-2.4, 2.4):
        G.roche(V(x, 5, 3.4), 0.3, 0.3, 0.75, rng, 0, 0.1)
    for k in range(14):  # veilleuses suspendues dans la chambre
        an = math.pi / 2 + rng.uniform(-2.2, 2.2)
        o = polaire(an, rng.uniform(6, 12), rng.uniform(8, 19))
        W.tube([o + V(0, 0, rng.uniform(3, 7)), o], [0.07, 0.07], 3)
        G.roche(o, 0.45, 0.45, 0.75, rng, 0, 0.1)
    for k in range(9):  # veilleuses et rubans au fond de la chambre
        an = math.pi / 2 + (k - 4) * 0.27
        o = polaire(an, 13.2, 5.5 + 4 * (k % 3))
        G.roche(o, 0.55, 0.55, 0.9, rng, 0, 0.1)
        T.bande([polaire(an + 0.11, 13.6, 16), polaire(an + 0.11, 13.4, 9), polaire(an + 0.12, 13.3, 3 + k % 4)], [1.0, 0.8, 0.0], polaire(an + 1.57))
    for k in range(9):
        an = math.pi / 2 + (k - 4) * 0.3
        bol(A if k % 2 else T, polaire(an, 10.5, 0.4), 0.6)
    m.point("autel", (-17, -40, 4))
    m.point("lumiere", (0, 4, 5))
    for p in m.pieces.values():
        p.vs = [(x, y, max(z, 0.0)) for x, y, z in p.vs]


MODELES = [
    ("arbre_aux_rubans", arbre, "Repère majeur. Cordes tressées, passage au sud (porte), chambre creuse. Rock = branches et racines, "
     "Wood = plaques d'écorce, RockB = creux. Toujours chargé de loin, avec sa couronne (LOD1)."),
    ("arbre_aux_rubans_couronne", couronne, "Couronne en étages, à poser sur l'origine de l'arbre. Foliage_C = feuilles au soleil."),
    ("arbre_aux_rubans_rubans", noues, "Rubans noués, à poser sur l'origine de l'arbre, double face. Accent rouge neuf, Trim blanc neuf, "
     "RockB rouge délavé, Sand blanc jauni, Wood très vieux. Peuvent onduler au vent (vers +X)."),
    ("arbre_aux_rubans_offrandes", offrandes, "Cercle de pierres et offrandes, à poser sur l'origine de l'arbre."),
]


def tout(rz=0.0, pos=(0, 0, 0), lod=0):
    """Les quatre modèles dans la scène (pour les aperçus et les planches)."""
    for nom, f, _ in MODELES:
        m = C.Modele(nom, 1, lod)
        f(m)
        C.instancier(m, pos, rz)


def apercus():
    for fichier, cam, sc in (
        ("steppe_desert_rubans.png", ((0, 0, 112), 790, 8, 7, 55), dict(ciel=(150, 186, 218), elev=30, azim=38)),
        ("steppe_desert_rubans_pied.png", ((-3, -20, 20), 112, 3, 8, 35), dict(ciel=(170, 196, 220), elev=34, azim=20)),
        ("steppe_desert_rubans_loin.png", ((0, 0, 300), 5000, 0, 2.5, 55), dict(ciel=(226, 170, 120), elev=12, azim=75, energie=2.6, force=0.9)),
    ):
        C.vider()
        C.scene_rendu(**sc)
        C.sol(C.COUL["ocre"], 9000)
        tout(lod=1 if "loin" in fichier else 0)
        s = C.Piece("Perso", (60, 70, 160), False)
        for p in ((22, -55, 0), (13, -40, 0)):
            s.boite(V(*p) + V(0, 0, 2.5), (2, 1, 5))
        C.objet("Perso", s, None)
        C.camera(*cam)
        C.rendre(os.path.join(C.PREV, fichier))


def main():
    if not C.flag("--no-export"):
        for nom, f, notes in MODELES:
            # les modèles partagent la même origine : aucun recalage
            C.livrer(f, nom, ["steppe", "savane"], notes, geant=True, ancre_sol=False, loin=True)
    if not C.flag("--no-render"):
        apercus()


if __name__ == "__main__":
    main()
