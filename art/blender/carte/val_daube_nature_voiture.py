"""Voiture à cheval blanche, fermée : caisse galbée, rideaux tirés, médaillon vide. Portière à part, sans chevaux.

Avant (timon) vers -Y. Deux embrasures identiques (côtés +X et -X) : la même portière sert des deux côtés.
"""
from val_daube_nature_batir import *  # noqa: F401,F403

P_ = {
    "Wall": ((232, 230, 222), "SmoothPlastic", None), "Roof": ((206, 205, 200), "SmoothPlastic", None), "Trim": ((126, 124, 120), "Metal", None),
    "Wood": ((214, 210, 199), "SmoothPlastic", None), "Cloth": ((222, 219, 210), "Fabric", None), "Accent": ((58, 54, 56), "Leather", None),
    "Glow": ((150, 160, 158), "Neon", None), "Glass": ((216, 224, 224), "Glass", None),
}
ZF, ZC, ZH = 3.3, 11.2, 12.9          # plancher, haut des flancs, faîte du toit
DEMI, HP0, HP1 = 1.95, 3.55, 10.9     # demi-largeur, bas et haut de l'embrasure
LARG = [(3.0, 2.2), (3.55, 2.55), (4.4, 2.98), (5.5, 3.26), (6.6, 3.36), (8.5, 3.3), (10.2, 3.2), (11.2, 3.12)]
LONG = [(3.0, 2.6), (3.55, 3.2), (4.4, 4.1), (5.5, 4.75), (6.6, 5.0), (8.5, 5.04), (10.2, 5.0), (11.2, 4.94)]


def dg(a):
    return math.radians(a)


def larg(z):
    return float(np.interp(z, *zip(*LARG)))


def long_(z):
    return float(np.interp(z, *zip(*LONG)))


Z = [3.0, 3.25, HP0, 3.95, 4.4, 4.95, 5.5, 6.05, 6.6, 7.0, 7.6, 8.4, 9.2, 9.9, 10.2, 10.55, HP1, ZC]
VIT = (7.0, 10.2)                      # vitres : bas, haut


def contour(z, d=0.0):
    """Points de la caisse à la hauteur z, dans l'ordre trigonométrique depuis (+X, -DEMI). d = retrait. Rend aussi l'étiquette de chaque segment."""
    a, b, r = larg(z) - d, long_(z) - d, 0.62
    cote = [-DEMI, -1.0, 0.0, 1.0, DEMI, DEMI + 0.4, b - r - 0.28, b - r]
    P, E = [], []

    def aj(p, e):
        P.append(p)
        E.append(e)
    for i, y in enumerate(cote):
        aj((a, y), "porte" if i < 4 else "vitre_ar" if i == 5 else "plein")
    for k in (1, 2, 3):
        aj((a - r + r * math.cos(k * math.pi / 8), b - r + r * math.sin(k * math.pi / 8)), "plein")
    bout = [a - r, 1.5, 0.6, -0.6, -1.5, -a + r]
    for i, x in enumerate(bout):
        aj((x, b), "arriere" if i == 2 else "plein")
    for k in (1, 2, 3):
        aj((-a + r - r * math.sin(k * math.pi / 8), b - r + r * math.cos(k * math.pi / 8)), "plein")
    for i, y in enumerate(cote[::-1]):
        aj((-a, y), "porte" if 3 <= i < 7 else "vitre_ar" if i == 1 else "plein")
    # flancs avant, symétriques
    for y, e in ((-DEMI - 0.4, "vitre_av"), (-b + r + 0.28, "plein"), (-b + r, "plein")):
        aj((-a, y), e)
    for k in (1, 2, 3):
        aj((-a + r - r * math.cos(k * math.pi / 8), -b + r - r * math.sin(k * math.pi / 8)), "plein")
    for i, x in enumerate([-a + r, -1.5, -0.6, 0.6, 1.5, a - r]):
        aj((x, -b), "avant" if i in (1, 2, 3) else "plein")
    for k in (1, 2, 3):
        aj((a - r + r * math.sin(k * math.pi / 8), -b + r - r * math.cos(k * math.pi / 8)), "plein")
    for y, e in ((-b + r, "plein"), (-b + r + 0.28, "vitre_av"), (-DEMI - 0.4, "plein")):
        aj((a, y), e)
    return P, E


def flanc(d=0.0, zs=Z):
    G, E = [], None
    for z in zs:
        P, E = contour(z, d)
        G.append([(x, y, z) for x, y in P] + [(*P[0], z)])
    return np.array(G), E


def ruban_plat(M, piece, pts, n, w, ep):
    """Moulure rectangulaire le long de points ; n = normale vers l'extérieur (fonction ou vecteur)."""
    P = [Vector(p) for p in pts]
    G = []
    for i, p in enumerate(P):
        t = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized()
        o = Vector(n(p) if callable(n) else n).normalized()
        c = t.cross(o).normalized()
        G.append([tuple(p + c * a * w / 2 + o * b) for a, b in ((-1, -0.05), (1, -0.05), (0.75, ep), (-0.75, ep))])
    m = grille_maille(np.array(G), True)
    m.F += [(3, 2, 1, 0), tuple(range(len(m.V) - 4, len(m.V)))]
    M.met(piece, m)


def dehors(p):
    """Normale horizontale approchée de la caisse."""
    a, b = larg(p.z), long_(p.z)
    if abs(p.x) > a - 0.35:
        return (math.copysign(1, p.x), 0, 0.0)
    if abs(p.y) > b - 0.35:
        return (0, math.copysign(1, p.y), 0.0)
    return (math.copysign(1, p.x), math.copysign(1, p.y), 0)


def rideau(M, x0, x1, z0, z1, pose, plis=5, serre=0.0):
    """Rideau tiré à plis ronds, vraie épaisseur ; dans le plan (u, z) de `pose`."""
    n = plis * 6 + 1
    U = np.linspace(x0, x1, n)
    P = np.array([[(u * (1 - serre * math.sin(math.pi * (z - z0) / (z1 - z0))), 0.13 * math.sin((u - x0) / (x1 - x0) * plis * TAU), z) for u in U] for z in np.linspace(z0, z1, 4)])
    M.met("Cloth", coque(P, 0.05).va(pose))


def cadre(M, x0, x1, z0, z1, pose, cintre=0.45, w=0.2, ep=0.14):
    """Encadrement mouluré d'une vitre, au haut cintré, et la vitre."""
    A = np.linspace(0, math.pi, 9)
    xm, l = (x0 + x1) / 2, (x1 - x0) / 2
    haut = [(xm + l * math.cos(a), 0, z1 - cintre + cintre * math.sin(a)) for a in A]
    pts = [(x0, 0, z0), (x1, 0, z0)] + haut + [(x0, 0, z0)]
    for a, b in (((x0 - w / 2, 0, z0), (x1 + w / 2, 0, z0)), ((x1, 0, z0), haut[0]), ((x0, 0, z0), haut[-1])):
        ruban_local(M, [a, b], pose, w, ep)
    ruban_local(M, haut, pose, w, ep)
    return pts


def ruban_local(M, pts, pose, w, ep):
    P = [pose @ Vector(p) for p in pts]
    n = pose.to_3x3() @ Vector((0, -1, 0))
    ruban_plat(M, "Trim", P, tuple(n), w, ep)


def cote_pose(s, z=0.0):
    """Repère local d'un flanc : x local -> le long du flanc, -y local -> dehors. s = +1 (côté +X) ou -1."""
    return Matrix.Rotation(dg(90 * s), 4, "Z")


def roue(M, c, R, n, s):
    """Roue à rais fuselés, jante cerclée, moyeu. Axe X ; s = côté."""
    pose = Matrix.Translation(c) @ Matrix.Rotation(dg(90), 4, "Y")
    jante = tour([(R - 0.34, -0.2), (R - 0.05, -0.2), (R - 0.05, 0.2), (R - 0.34, 0.2), (R - 0.4, 0.0)], 30)
    jante.F = [f for f in jante.F if len(f) == 4]
    k = 30
    jante.F += [(4 * k + i, 4 * k + (i + 1) % k, (i + 1) % k, i) for i in range(k)]
    M.met("Wood", jante.va(pose))
    fer = tour([(R - 0.06, -0.22), (R, -0.22), (R, 0.22), (R - 0.06, 0.22)], 30)
    fer.F = [f for f in fer.F if len(f) == 4] + [(3 * k + i, 3 * k + (i + 1) % k, (i + 1) % k, i) for i in range(k)]
    M.met("Trim", fer.va(pose))
    for i in range(n):
        a = TAU * i / n
        M.met("Wood", tube([(0.3 * math.cos(a), 0.3 * math.sin(a), 0.1 * s), (R * 0.45 * math.cos(a), R * 0.45 * math.sin(a), 0.03 * s), ((R - 0.3) * math.cos(a), (R - 0.3) * math.sin(a), 0)], [0.13, 0.085, 0.11], 6).va(pose))
    M.met("Wood", tour([(0.26, -0.42), (0.42, -0.28), (0.46, 0), (0.42, 0.28), (0.26, 0.42)], 12).va(pose))
    M.met("Trim", tour([(0.3, 0.3), (0.31, 0.5), (0.2, 0.62), (0.01, 0.66)] if s > 0 else [(0.01, -0.66), (0.2, -0.62), (0.31, -0.5), (0.3, -0.3)], 12).va(pose))
    M.col(c, (0.5, 2 * R * 0.72, 2 * R * 0.95))


def ressort(M, a, haut, c):
    """Grand ressort en C et sa soupente de cuir ; a = pied, haut = attache."""
    a, h = Vector(a), Vector(haut)
    s = math.copysign(1, c)
    P = [a + Vector((0, s * (1.15 * math.sin(t)), 1.15 * (1 - math.cos(t)) * 1.25)) for t in np.linspace(0, math.pi * 1.18, 12)]
    G = np.array([[tuple(p + Vector((e, 0, 0)) + (Vector((0, 0, 1.25)) + a - p).normalized() * f) for e, f in ((-0.2, 0), (0.2, 0), (0.2, 0.13), (-0.2, 0.13))] for p in P])
    m = grille_maille(G, True)
    m.F += [(3, 2, 1, 0), tuple(range(len(m.V) - 4, len(m.V)))]
    M.met("Trim", orienter_volume(m))
    b = P[-1]
    m = grille_maille(np.array([[tuple(p + Vector((e, 0, f))) for e, f in ((-0.17, 0), (0.17, 0), (0.17, 0.09), (-0.17, 0.09))] for p in (b, b.lerp(h, 0.5) - Vector((0, 0, 0.25)), h)]), True)
    m.F += [(3, 2, 1, 0), tuple(range(len(m.V) - 4, len(m.V)))]
    M.met("Accent", orienter_volume(m))


def orienter_volume(m):
    """Sens des faces d'après le signe du volume (fait aussi à l'export)."""
    return m


def feu(M, p, s):
    """Fanal étroit à verre dépoli, lueur froide."""
    x, y, z = p
    M.met("Trim", tour([(0.01, -0.62), (0.1, -0.55), (0.12, -0.3), (0.3, -0.12), (0.32, 0.0), (0.01, 0.02)], 8).place(p), tour([(0.01, 0.98), (0.36, 0.98), (0.38, 1.06), (0.2, 1.3), (0.14, 1.5), (0.2, 1.62), (0.01, 1.78)], 8).place(p),
          tube([(x, y, z + 0.4), (x - s * 0.35, y + 0.1, z + 0.35), (x - s * 0.75, y + 0.2, z + 0.1)], 0.07, 5))
    for i in range(4):
        a = TAU * (i + 0.5) / 4
        M.met("Trim", tube([(x + 0.28 * math.cos(a), y + 0.28 * math.sin(a), z), (x + 0.31 * math.cos(a), y + 0.31 * math.sin(a), z + 1.0)], 0.035, 4))
    M.met("Glow", tour([(0.01, 0.02), (0.2, 0.02), (0.23, 0.97), (0.01, 0.97)], 8).place(p))


def voiture():
    M = Modele("voiture_blanche", P_, 40)
    M.strict = True
    rng = M.rng
    # caisse : une coque galbée percée de deux embrasures, de quatre baies et des deux bouts
    G, E = flanc()
    nz, nu = G.shape[0] - 1, G.shape[1] - 1
    ma = np.zeros((nz, nu), bool)
    for j in range(nz):
        zm = (Z[j] + Z[j + 1]) / 2
        for i, e in enumerate(E):
            ma[j, i] = (e == "porte" and HP0 < zm < HP1) or (e.startswith("vitre") and VIT[0] < zm < VIT[1]) or (e == "avant" and 7.6 < zm < VIT[1]) or (e == "arriere" and 8.4 < zm < 9.9)
    M.met("Wall", coque(G, 0.18, ma))
    # plancher, doublure du plafond, toit bombé à corniche
    P, _ = contour(3.2, 0.1)
    n = len(P)
    M.met("Wood", Maille([(x, y, z) for z in (ZF, ZF + 0.25) for x, y in [(p[0] * 1.02, p[1] * 1.02) for p in P]], [tuple(range(n))[::-1], tuple(range(n, 2 * n))] + [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)]))
    R = []
    for d, z in ((-0.02, ZC - 0.12), (-0.34, ZC + 0.02), (-0.36, ZC + 0.2), (-0.1, ZC + 0.34), (0.25, ZC + 0.8), (1.0, ZC + 1.28), (1.9, ZC + 1.56), (2.7, ZH - 0.02)):
        q, _ = contour(ZC)
        R.append([(x * (1 - d / larg(ZC)), y * (1 - d / long_(ZC)), z) for x, y in q])
    m = grille_maille(np.array(R), True)
    k = len(R[0])
    m.F += [tuple(range((len(R) - 1) * k, len(R) * k)), tuple(range(k))[::-1]]
    M.met("Roof", m)
    for d, z, w, ep in ((0.0, 6.6, 0.24, 0.12), (0.0, 3.25, 0.26, 0.14)):       # ceinture et bas de caisse
        q, e = contour(z, d)
        q = q + q[:1]
        if z > HP0:                 # la ceinture s'interrompt aux embrasures
            i0, j0 = 4, next(i for i in range(12, len(e)) if e[i] == "porte")
            fin = max(i for i in range(len(e)) if e[i] == "porte") + 1
            morceaux = [q[i0:j0 + 1], q[fin:]]
        else:
            morceaux = [q]
        for mo in morceaux:
            ruban_plat(M, "Trim", [(*p, z) for p in mo], dehors, w, ep)
    for sx in (-1, 1):              # chambranle des embrasures
        for y in (-DEMI - 0.12, DEMI + 0.12):
            zs = [z for z in Z if HP0 <= z <= HP1]
            ruban_plat(M, "Trim", [(sx * larg(z), y, z) for z in zs], (sx, 0, 0), 0.2, 0.1)
        ruban_plat(M, "Trim", [(sx * larg(HP1), -DEMI - 0.2, HP1 + 0.12), (sx * larg(HP1), DEMI + 0.2, HP1 + 0.12)], (sx, 0, 0), 0.22, 0.1)
    # filets clairs sur les panneaux : cadres vides, lisibles de près seulement
    for sx in (-1, 1):
        for sy in (-1, 1):
            for z0, z1 in ((4.5, 6.1),):
                a, b = DEMI + 0.5, long_(z0) - 0.75
                q = [(a, z0), (b, z0), (b + (long_(z1) - long_(z0)) * 0.8, z1), (a, z1), (a, z0)]
                for u, v in zip(q, q[1:]):
                    ruban_plat(M, "Trim", [(sx * (larg(v_) + 0.01), sy * y_, v_) for y_, v_ in ((u[0], u[1]), ((u[0] + v[0]) / 2, (u[1] + v[1]) / 2), v)], (sx, 0, 0), 0.07, 0.05)
    # vitres des flancs, rideaux tirés, sans jour
    for sx in (-1, 1):
        for sy in (-1, 1):
            po = cote_pose(sx)
            y0, y1 = DEMI + 0.4, long_(8.5) - 0.62 - 0.28
            u0, u1 = sorted((sx * sy * y0, sx * sy * y1))
            dl = Matrix.Translation((sx * (larg(8.6) + 0.02), 0, 0)) @ po
            cadre(M, u0, u1, VIT[0], VIT[1], dl, 0.35, 0.18, 0.12)
            M.met("Glass", boite((u1 - u0, 0.05, VIT[1] - VIT[0])).va(dl @ Matrix.Translation(((u0 + u1) / 2, 0.12, 8.6))))
            rideau(M, u0 - 0.1, u1 + 0.1, VIT[0] - 0.1, VIT[1] + 0.1, dl @ Matrix.Translation((0, 0.34, 0)), 4)
    for sy, x, z0, z1 in ((-1, 1.5, 7.6, VIT[1]), (1, 0.6, 8.4, 9.9)):
        dl = Matrix.Translation((0, sy * (long_(8.8) + 0.02), 0)) @ Matrix.Rotation(0 if sy < 0 else math.pi, 4, "Z")
        cadre(M, -x, x, z0, z1, dl, 0.4, 0.18, 0.12)
        M.met("Glass", boite((2 * x, 0.05, z1 - z0)).va(dl @ Matrix.Translation((0, 0.12, (z0 + z1) / 2))))
        rideau(M, -x - 0.1, x + 0.1, z0 - 0.1, z1 + 0.1, dl @ Matrix.Translation((0, 0.34, 0)), 6 if sy < 0 else 3)
    # dedans : deux banquettes capitonnées, dossiers, sangles
    for sy in (-1, 1):
        yb = sy * 3.35
        M.solide("Wood", boite((5.0, 1.9, 1.5), 0.08).place((0, yb, ZF + 0.95)))
        for i in range(4):
            M.met("Cloth", boite((1.3, 2.0, 0.55), 0.18).place((-1.98 + 1.32 * i, yb - sy * 0.05, ZF + 1.95)), boite((1.3, 0.5, 2.6), 0.2).place((-1.98 + 1.32 * i, sy * 4.3, ZF + 3.6), 0, sy * 0.06))
        for x in (-2.3, 2.3):
            M.met("Accent", tube([(x, sy * 1.2, ZC - 0.3), (x + 0.1, sy * 1.2, ZC - 1.6), (x, sy * 1.0, ZC - 2.0), (x - 0.1, sy * 1.2, ZC - 1.6), (x, sy * 1.2, ZC - 0.3)], 0.05, 4))
    # train : longerons cintrés, essieux, traverses, sellette, timon sans chevaux
    for x in (-1.5, 1.5):
        M.met("Wood", tube([(x, -8.0, 2.75), (x, -6.6, 2.7), (x, -4.5, 2.0), (x, 0, 1.75), (x, 4.5, 2.1), (x, 7.2, 2.95)], 0.24, 8))
    RAV, RAR, YAV, YAR, V = 2.35, 3.05, -6.4, 6.1, 4.0
    for y, r in ((YAV, RAV), (YAR, RAR)):
        M.met("Trim", tube([(-V, y, r), (V, y, r)], 0.17, 8))
        M.met("Wood", boite((5.2, 0.62, 0.62), 0.12).place((0, y, r + 0.35)))
        M.col((0, y, r + 0.2), (5.4, 0.8, 0.9))
        for s in (-1, 1):
            roue(M, (s * V, y, r), r, 10 if r < 2.6 else 12, s)
    M.met("Wood", tour([(1.25, -0.12), (1.3, 0), (1.25, 0.14)], 18).place((0, YAV, 3.2)))
    for s in (-1, 1):
        for y0, sg in ((YAV + 0.45, -1), (YAR - 0.4, 1)):
            z0 = 2.75 if sg < 0 else 3.3
            ressort(M, (s * 1.95, y0, z0), (s * 1.95, sg * 3.25, 3.35), sg)
    M.met("Wood", tube([(0, YAV + 0.4, 2.55), (0, YAV - 2.6, 2.6), (0, YAV - 7.2, 3.0), (0, YAV - 9.2, 3.3)], [0.24, 0.22, 0.17, 0.12], 8))
    M.met("Trim", tour([(0.17, -0.1), (0.22, 0.1), (0.13, 0.35), (0.16, 0.5), (0.01, 0.62)], 8).va(Matrix.Translation((0, YAV - 9.2, 3.3)) @ Matrix.Rotation(dg(80), 4, "X")))
    M.met("Wood", tube([(-2.4, YAV - 2.7, 2.95), (0, YAV - 2.45, 2.85), (2.4, YAV - 2.7, 2.95)], [0.09, 0.15, 0.09], 6))
    for s in (-1, 1):
        M.met("Wood", tube([(s * 2.35 - 0.95, YAV - 3.05, 2.9), (s * 2.35, YAV - 2.95, 2.9), (s * 2.35 + 0.95, YAV - 3.05, 2.9)], [0.06, 0.11, 0.06], 6))
        M.met("Trim", tube([(s * 2.35, YAV - 2.68, 2.95), (s * 2.35, YAV - 2.95, 2.9)], 0.06, 4))
    M.col((0, YAV - 4.8, 2.85), (0.6, 9.2, 0.7))
    # siège du cocher, tablier de cuir, marchepieds
    M.solide("Wall", boite((4.6, 1.5, 1.5), 0.2).place((0, -6.3, 6.0)))
    for s in (-1, 1):
        M.met("Trim", tube([(s * 1.7, -6.3, 5.3), (s * 1.7, -6.0, 4.4), (s * 1.6, -6.4, 3.4)], 0.13, 6), tube([(s * 1.7, -5.8, 5.6), (s * 1.7, -5.1, 5.0)], 0.1, 6))
        M.met("Trim", tube([(s * 2.2, -5.7, 6.9), (s * 2.3, -5.75, 7.7), (s * 2.3, -6.9, 7.45), (s * 2.25, -7.0, 6.8)], 0.07, 5))
    M.met("Accent", boite((4.4, 1.55, 0.42), 0.16).place((0, -6.3, 6.95)))
    M.met("Accent", boite((4.3, 0.32, 1.1), 0.12).place((0, -5.62, 7.55), 0, 0.12))
    G2 = np.array([[(x, y, z) for x in np.linspace(-2.1, 2.1, 5)] for y, z in ((-6.95, 4.5), (-7.8, 4.35), (-8.6, 4.55), (-9.0, 5.1), (-9.15, 5.8))])
    M.met("Wall", coque(G2, 0.14))
    M.col((0, -7.8, 4.4), (4.2, 1.9, 0.4))
    M.col((0, -9.05, 5.2), (4.2, 0.4, 1.4))
    for s in (-1, 1):
        M.met("Trim", tube([(s * 1.8, -7.2, 4.3), (s * 1.7, -7.3, 3.4), (s * 1.5, -7.4, 2.8)], 0.09, 5))
        feu(M, (s * 3.75, -5.0, 7.9), s)
        # marchepied à deux degrés sous chaque embrasure
        for x, z, l in ((larg(3.4) + 0.62, 2.35, 2.0), (larg(3.4) + 1.15, 1.2, 2.1)):
            M.solide("Trim", boite((0.95, l, 0.12), 0.04).place((s * x, 0, z)))
        for y in (-0.85, 0.85):
            M.met("Trim", tube([(s * 2.2, y, 3.2), (s * (larg(3.4) + 0.95), y, 2.32), (s * (larg(3.4) + 0.75), y, 1.9), (s * (larg(3.4) + 1.45), y, 1.17)], 0.06, 5))
    # planche de service à l'arrière, poignées, malle blanche sanglée
    M.solide("Wood", boite((3.8, 1.5, 0.2), 0.05).place((0, 7.0, 3.45)))
    M.solide("Wall", boite((3.2, 1.25, 1.9), 0.16).place((0, 6.85, 4.55)))
    for x in (-1.0, 1.0):
        M.met("Accent", boite((0.28, 1.33, 1.97), 0.03).place((x, 6.85, 4.55)))
    for x in (-2.35, 2.35):
        M.met("Trim", tube([(x, 5.0, 8.2), (x, 5.45, 8.0), (x, 5.45, 6.6), (x, 5.02, 6.4)], 0.07, 5))
    # fleurons du toit
    for sx in (-1, 1):
        for sy in (-1, 1):
            M.met("Trim", tour([(0.2, -0.1), (0.24, 0.05), (0.1, 0.16), (0.09, 0.3), (0.2, 0.46), (0.16, 0.66), (0.01, 0.9)], 8).place((sx * 2.75, sy * 4.5, ZC + 0.42)))
    # collisions de la caisse : murs autour des deux embrasures, bouts, toit, plancher
    for sx in (-1, 1):
        for y0, y1 in ((-4.95, -DEMI), (DEMI, 4.95)):
            M.col((sx * 3.1, (y0 + y1) / 2, 7.2), (0.45, y1 - y0, 8.0))
        M.col((sx * 3.05, 0, 11.1), (0.45, 2 * DEMI, 0.4))
    for sy in (-1, 1):
        M.col((0, sy * 4.85, 7.4), (6.2, 0.45, 7.6))
    M.col((0, 0, ZF), (5.6, 8.2, 0.5))
    M.col((0, 0, ZC + 0.5), (6.7, 10.3, 1.1))
    M.col((0, 0, ZH - 0.35), (3.6, 6.4, 0.7))
    M.col((0, 0, 2.0), (3.6, 12.0, 0.8))
    px = larg(6.6)
    M.info["portes"] = [dict(nom="cote_est", position=[round(px, 2), 0, HP0], rot_z=90, largeur=2 * DEMI, hauteur=round(HP1 - HP0, 2), vantail="voiture_blanche_porte.glb", pivot=[round(px, 2), -DEMI, HP0], vantail_rot_z=0, sens="vers le dehors (+X), angle négatif, 100 degrés au plus"),
                        dict(nom="cote_ouest", position=[round(-px, 2), 0, HP0], rot_z=-90, largeur=2 * DEMI, hauteur=round(HP1 - HP0, 2), vantail="voiture_blanche_porte.glb", pivot=[round(-px, 2), DEMI, HP0], vantail_rot_z=180, sens="vers le dehors (-X), angle négatif, 100 degrés au plus")]
    M.points.update(depart=[9, 0, 0], attelage=[0, YAV - 9.0, 3.3], cocher=[0, -6.3, 7.2], passager_avant=[0, -3.2, ZF + 2.3], passager_arriere=[0, 3.2, ZF + 2.3], lumiere_g=[-3.75, -5, 8.4], lumiere_d=[3.75, -5, 8.4], fenetre=[3.3, 0, 8.6])
    M.info.update(visitable=True, transparence=dict(Glass=0.7), roues=dict(rayon_avant=RAV, rayon_arriere=RAR), niveau_sol=0.0)
    plafonner(M)
    return M


def porte():
    """Portière droite, pivot sur l'axe des gonds au bas de l'embrasure (sens +Y, dehors = +X). Médaillon ovale poli, vide. Pas de poignée au-dedans."""
    M = Modele("voiture_blanche_porte", {k: P_[k] for k in ("Wall", "Trim", "Glass", "Cloth")}, 40)
    M.strict = True
    x0, j = larg(6.6), 0.05
    zs = [z for z in Z if HP0 <= z <= HP1]
    ys = [j, 0.38, 0.72, 1.3, 1.95, 2.6, 3.18, 3.52, 2 * DEMI - j]
    X = lambda z: larg(z) - x0 + 0.03  # noqa: E731
    P = np.array([[(X(z), y, z - HP0) for y in ys] for z in zs])
    ma = np.array([[VIT[0] < (a + b) / 2 < VIT[1] and 0.38 < (c + d) / 2 < 3.52 for c, d in zip(ys, ys[1:])] for a, b in zip(zs, zs[1:])])
    M.met("Wall", coque(P, 0.2, ma))
    dl = Matrix.Translation((X(8.6) + 0.01, 0, -HP0)) @ Matrix.Rotation(dg(90), 4, "Z")
    cadre(M, 0.42, 3.48, VIT[0], VIT[1], dl, 0.55, 0.2, 0.13)
    M.met("Glass", boite((3.1, 0.05, VIT[1] - VIT[0])).va(dl @ Matrix.Translation((1.95, 0.08, 8.6))))
    rideau(M, 0.3, 3.6, VIT[0] - 0.12, VIT[1] + 0.12, dl @ Matrix.Translation((0, 0.3, 0)), 7)
    ruban_plat(M, "Trim", [(X(6.6), y, 6.6 - HP0) for y in ys], (1, 0, 0), 0.24, 0.12)
    # filet du panneau et médaillon ovale sans rien dessus
    q = [(0.45, 4.1), (3.45, 4.1), (3.45, 6.15), (0.45, 6.15), (0.45, 4.1)]
    for a, b in zip(q, q[1:]):
        L = [((a[0] + (b[0] - a[0]) * t), (a[1] + (b[1] - a[1]) * t)) for t in np.linspace(0, 1, 5)]
        ruban_plat(M, "Trim", [(X(z) + 0.01, y, z - HP0) for y, z in L], (1, 0, 0), 0.07, 0.05)
    A = np.linspace(0, TAU, 25)
    ov = lambda k: [(X(5.15 + 0.78 * k * math.sin(a)) + 0.03, 1.95 + 0.6 * k * math.cos(a), 5.15 + 0.78 * k * math.sin(a) - HP0) for a in A]  # noqa: E731
    M.met("Trim", tube(ov(1.0), 0.075, 6, False))
    C = np.array([[(x + e, y, z) for x, y, z in ov(k)[:-1]] for k, e in ((0.97, -0.04), (0.9, 0.05), (0.5, 0.11), (0.05, 0.13))])
    m = grille_maille(C, True)
    m.F += [tuple(range(72, 96)), tuple(range(24))[::-1]]
    M.met("Wall", m)
    # poignée dehors seulement, trois charnières
    M.met("Trim", tour([(0.16, 0), (0.18, 0.05), (0.08, 0.1), (0.07, 0.3), (0.01, 0.31)], 8).va(Matrix.Translation((X(6.15) + 0.02, 3.62, 6.1 - HP0)) @ Matrix.Rotation(dg(90), 4, "Y")),
          tube([(X(6.15) + 0.3, 3.68, 6.1 - HP0), (X(6.15) + 0.34, 3.4, 6.1 - HP0), (X(6.15) + 0.3, 3.05, 6.04 - HP0)], [0.075, 0.07, 0.05], 6))
    for z in (4.0, 6.95, 10.45):
        M.met("Trim", tour([(0.09, -0.24), (0.1, 0), (0.09, 0.24)], 8).place((X(z) + 0.05, 0.02, z - HP0)))
    M.col((-0.12, DEMI, (HP1 - HP0) / 2), (0.35, 2 * DEMI - 0.1, HP1 - HP0))
    M.info.update(transparence=dict(Glass=0.7), origine="axe des gonds, bas de l'embrasure", dehors="+X", visitable=False)
    dz = float(M.bornes()[0][2])
    for l in M.g.values():
        for m in l:
            m.V[:, 2] = np.maximum(m.V[:, 2], 0)
    return M


def lot_voiture(only):
    for nom, fn, note in (("voiture_blanche", voiture, "Voiture fermée, avant et timon vers -Y, sans chevaux. Aucun blason. Portière à part, la même des deux côtés."),
                          ("voiture_blanche_porte", porte, "Portière de voiture_blanche. Origine sur l'axe des gonds ; poser au `pivot` du manifeste avec `vantail_rot_z`.")):
        if not only or nom in only:
            vider()
            exporter(fn(), ["capitale", "prairie_vallonnee"], note, usage="véhicule", lod=0.4, lod2=0.2)


LOTS = {"voiture": lot_voiture}
