"""Lot 1 : la Porte de Braise et la Muraille de Cendre.

La porte est une paire de tenailles géantes plantée dans la muraille : les manches font l'arche, les mâchoires
tiennent une braise à 215 studs du sol. Huit médaillons sur les vantaux (les huit feux) ; le neuvième, au sommet
de l'arche, est un anneau vide. Une fêlure d'or court d'un vantail à l'autre.
"""
from braise_cruxmont_kit import *  # noqa: F401,F403

LARG_VANTAIL, HAUT_PORTE, Y_PORTE = 34.0, 112.0, 6.0
EP_MUR, H_BORD = 58.0, 116.0
BRAISE = (0, -44, 214)


def courbe(pts, pas=6):
    """Catmull-Rom dans l'espace."""
    P = [V(p) for p in pts]
    P = [P[0] * 2 - P[1]] + P + [P[-1] * 2 - P[-2]]
    s = []
    for i in range(1, len(P) - 2):
        a, b, c, d = P[i - 1:i + 3]
        for q in range(pas):
            t = q / pas
            s.append(0.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return s + [P[-2]]


def barre(m, k, pts, larg, ep, ch=0.18, y=None):
    """Barre forgée le long d'un chemin du plan XZ ; larg(t), ep(t) ; section octogonale."""
    if m.lod:
        pts = pts[::2 if m.lod == 1 else 4] + ([pts[-1]] if (len(pts) - 1) % (2 if m.lod == 1 else 4) else [])
    n = len(pts)
    P, F = [], []
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        nx = V((d.z, 0, -d.x)).normalized()
        t = i / (n - 1)
        w, e = larg(t) / 2, ep(t) / 2
        c = ch * min(w, e) * 2
        for u, v in ((-w, -e + c), (-w + c, -e), (w - c, -e), (w, -e + c), (w, e - c), (w - c, e), (-w + c, e), (-w, e - c)):
            P.append(p + nx * u + V((0, v, 0)))
    for i in range(n - 1):
        for j in range(8):
            q = (j + 1) % 8
            F.append((i * 8 + j, i * 8 + q, i * 8 + 8 + q, i * 8 + 8 + j))
    F += [tuple(range(7, -1, -1)), tuple(range(n * 8 - 8, n * 8))]
    m.faces(k, P, F)
    return pts


def frette(m, k, pts, t, larg, ep, h, riv="Accent"):
    """Bague boulonnée autour d'une barre, à la fraction t."""
    f = t * (len(pts) - 1)
    i = min(len(pts) - 2, int(f))
    p = pts[i].lerp(pts[i + 1], f - i)
    d = (pts[i + 1] - pts[i]).normalized()
    a = math.degrees(math.atan2(d.x, d.z))
    w, e = larg(t) + 2.6, ep(t) + 2.6
    m.bloc(k, p, (w, e, h), (0, a, 0), ch=0.7)
    n = V((d.z, 0, -d.x))
    for s in (-0.36, -0.12, 0.12, 0.36):
        m.rivet(riv, p + n * (w * s) + V((0, -e / 2, 0)), (0, -1, 0), 0.95, 6)
        m.rivet(riv, p + n * (w * s) + V((0, e / 2, 0)), (0, 1, 0), 0.95, 6)


def cote_porte(z):
    """Demi-largeur de la baie ogivale à la hauteur z."""
    if z < 66:
        return LARG_VANTAIL
    t = min(1.0, (z - 66) / (HAUT_PORTE - 66))
    return LARG_VANTAIL * math.sqrt(max(0.0, 1 - t ** 1.75))


def muraille(m, x0, x1, hfn, r=4.4, trou=None, rangs=((-29.5, 0.42), (-23, 0.72), (-16, 0.96)), arriere=((26, 0.6), (17.5, 0.95)), noyau=True, seg=3):
    """Falaise d'orgues : rangs de colonnes de plus en plus hautes vers l'intérieur, devant et derrière."""
    pas = r * 1.72
    for q, (y, f) in enumerate(list(rangs) + list(arriere)):
        n = max(2, round((x1 - x0) / pas))
        for i in range(n + 1):
            x = x0 + (x1 - x0) * i / n + (pas / 2 if q % 2 else 0)
            if x > x1 + 0.1:
                continue
            bord = min(x - x0, x1 - x) < pas * 1.2   # raccord : mêmes colonnes au même endroit d'un module à l'autre
            g = random.Random(f"bord{q}{round(min(x - x0, x1 - x))}") if bord else m.r
            h = hfn(x) * f * g.uniform(0.87, 1.09) + g.uniform(-3, 3)
            if trou and trou(x, y) and h > 0:
                z0 = trou(x, y)
                if h - z0 < 5:
                    continue
            else:
                z0 = 0
            if m.lod == 2 and (i % 2 or q in (0, 1)):
                continue
            rr = r * (1.0 if not bord else 1.02) * (1.6 if m.lod == 2 else 1)
            m.orgue("Stone", x, y + (0 if bord else m.j(1.6)), z0, h, rr * m.r.uniform(1.02, 1.2), 6, seg if not z0 else 2, 0.24, k2="Wall")
    if noyau:
        nb = 12 if not m.lod else 6
        for i in range(nb):
            a, b = x0 + (x1 - x0) * i / nb, x0 + (x1 - x0) * (i + 1) / nb
            z0 = max((trou(x, 0) or 0) for x in (a, (a + b) / 2, b)) if trou else 0
            h = min(hfn(a), hfn(b)) * 0.93
            if h > z0:
                m.bloc("Stone", ((a + b) / 2, 1, (z0 + h) / 2), (b - a + 0.4, 34, h - z0))


def glyphe(m, i, k, s=1.0, y=0.0):
    """Les neuf feux, dessinés à la baguette de métal (plan XZ, centre 0)."""
    L = []
    if i == 0:    # eau de source : une goutte et un rond d'eau
        L = [[(0, 2.6), (1.0, 0.9), (1.35, -0.4), (0.9, -1.5), (0, -1.9), (-0.9, -1.5), (-1.35, -0.4), (-1.0, 0.9), (0, 2.6)]]
    elif i == 1:  # sève : une feuille
        L = [[(0, 2.6), (1.5, 0.8), (1.4, -0.9), (0, -2.0), (-1.4, -0.9), (-1.5, 0.8), (0, 2.6)], [(0, 1.8), (0, -2.8)], [(0, 0.2), (0.9, 0.9)], [(0, -0.7), (-0.9, 0)]]
    elif i == 2:  # eau de mer : vagues
        L = [[(-2.5, z + 0.5 * math.sin(0)), (-1.7, z + .7), (-0.9, z), (0, z - .1), (0.7, z + .7), (1.6, z), (2.5, z + 0.1)] for z in (1.2, -0.1, -1.4)]
    elif i == 3:  # vase : bulles
        L = [[(cx + r * math.cos(TAU * a / 10), cz + r * math.sin(TAU * a / 10)) for a in range(11)] for cx, cz, r in ((-0.7, -0.6, 1.4), (1.3, 0.7, 0.9), (-0.4, 1.9, 0.55))]
    elif i == 4:  # vent : spirale
        L = [[((0.25 + 0.17 * a) * math.cos(a * 0.75), (0.25 + 0.17 * a) * math.sin(a * 0.75)) for a in range(14)], [(-2.6, -1.9), (0, -2.5), (2.5, -1.7)]]
    elif i == 5:  # sable : sablier
        L = [[(-1.5, 2.2), (1.5, 2.2), (0.15, 0), (1.5, -2.2), (-1.5, -2.2), (-0.15, 0), (-1.5, 2.2)]]
    elif i == 6:  # neige : étoile
        L = [[(0, 0), (2.5 * math.cos(TAU * a / 6 + .52), 2.5 * math.sin(TAU * a / 6 + .52))] for a in range(6)]
        L += [[(1.6 * math.cos(b - .32), 1.6 * math.sin(b - .32)), (1.15 * math.cos(b), 1.15 * math.sin(b)), (1.6 * math.cos(b + .32), 1.6 * math.sin(b + .32))] for b in (TAU * a / 6 + .52 for a in range(6))]
    elif i == 7:  # feu vivant : flamme
        L = [[(0, 2.8), (0.5, 1.4), (1.6, 0.2), (1.3, -1.6), (0, -2.2), (-1.3, -1.6), (-1.6, 0), (-0.8, 0.9), (-0.7, 1.7), (0, 2.8)], [(0, 0.5), (0.6, -0.6), (0, -1.4), (-0.6, -0.6), (0, 0.5)]]
    for l in L:
        m.tube(k, [(a * s, y, b * s) for a, b in l], 0.24 * s, 5)


def vantail(m, sens, ouvert):
    """Vantail autour de son gond (origine) ; s'étend de LARG vers le milieu. sens = +1 gauche (vers +X)."""
    nb = 9
    zs = [HAUT_PORTE * i / nb for i in range(nb + 1)]
    ep = 4.6
    X = lambda z: LARG_VANTAIL - cote_porte(z)  # noqa: E731  bord du côté du gond, qui suit l'ogive
    for i in range(nb):
        a, b = zs[i], zs[i + 1] - 0.0
        xa, xb = X(a), min(X(b), LARG_VANTAIL - 0.6)
        for j in range(2):
            u0, u1 = j / 2, (j + 1) / 2
            p = [(sens * melange(xq, LARG_VANTAIL - 0.25, u), zq) for xq, zq, u in ((xa, a, u0), (xa, a, u1), (xb, b, u1), (xb, b, u0))]
            if abs(p[3][0] - p[2][0]) < 0.3:
                p[3] = (p[2][0] - sens * 0.3, p[2][1])
            c = V(((p[0][0] + p[1][0] + p[2][0] + p[3][0]) / 4, 0, (a + b) / 2))
            inn = [c + (V((x, 0, z)) - c) * 0.93 for x, z in p]
            base = [V((x, 0, z)) for x, z in p]
            m.hexa("Roof", [q + V((0, -ep / 2, 0)) for q in base], [q + V((0, ep / 2, 0)) for q in base])
            for s in (-1, 1):   # plaque bombée, devant et derrière
                m.hexa("Trim" if (i + j) % 2 else "Roof", [q + V((0, s * ep / 2, 0)) for q in inn], [c + (q - c) * 0.84 + V((0, s * (ep / 2 + 1.0), 0)) for q in inn])
    # cadre de métal
    m.poutre("Trim", (sens * (LARG_VANTAIL - 1.6), 0, 0), (sens * (LARG_VANTAIL - 1.6), 0, HAUT_PORTE - 4), 2.6, ep + 2.2, ch=0.4)
    for z in zs[:-1]:
        x = X(z) + 0.4
        m.poutre("Trim", (sens * x, 0, z + 1.0), (sens * (LARG_VANTAIL - 0.4), 0, z + 1.0), ep + 2.2, 2.2, ch=0.4)
        for q in range(7):
            xx = sens * melange(x + 1.4, LARG_VANTAIL - 3.2, q / 6)
            m.rivet("Accent", (xx, -ep / 2 - 1.1, z + 1.0), (0, -1, 0), 0.62, 6)
    # gonds
    for z in (12, 38, 60):
        m.cyl("Trim", (0, -1.5, z - 4), (0, -1.5, z + 4), 2.6, 10)
        m.poutre("Trim", (0, -ep / 2 - 1.2, z), (sens * 20, -ep / 2 - 1.2, z), 1.6, 3.4, ch=0.3)
        m.tour("Trim", [(2.2, -0.8), (2.2, 0.8), (0.1, 1.2)], 8, (sens * 21, -ep / 2 - 1.2, z), Matrix.Rotation(rad(90), 4, "X"))
    # médaillons : quatre feux par vantail
    for q in range(4):
        i = q * 2 + (0 if sens > 0 else 1)
        z, x = 21 + q * 24.9, sens * (LARG_VANTAIL - (17 if q < 2 else 15 if q == 2 else 9.5))
        R = 7.4 if q < 3 else 5.6
        with m.at(x, -ep / 2 - 0.9, z, mat=Matrix.Rotation(rad(90), 4, "X")):
            m.tour("Trim", [(R, -0.6), (R, 1.2), (R * 0.93, 1.9), (R * 0.82, 1.9), (R * 0.78, 0.8)], 18, bouchons=False)
            m.tour("Glow" if ouvert else "Roof", [(R * 0.8, 0.5), (R * 0.8, 0.9), (R * 0.4, 1.15), (0.01, 1.2)], 20, bouchons=False)
            if not m.lod:
                for a in range(12):
                    m.rivet("Accent", (R * 0.88 * math.cos(TAU * a / 12), R * 0.88 * math.sin(TAU * a / 12), 1.9), (0, 0, 1), 0.45, 5)
        if m.lod < 2:
            with m.at(x, -ep / 2 - 2.6, z):
                glyphe(m, i, "Accent", R / 3.9)
    # heurtoir : un marteau pendu à sa chaîne
    x = sens * (LARG_VANTAIL - 6.4)
    m.tour("Accent", [(1.9, 0), (1.9, 1.0), (1.0, 1.6), (0.1, 1.7)], 10, (x, -ep / 2 - 1.0, 13.8), Matrix.Rotation(rad(90), 4, "X"))
    m.chaine("Trim", (x, -ep / 2 - 2.4, 13.6), (x, -ep / 2 - 2.6, 9.2), pas=1.1, r=0.2)
    m.cyl("Accent", (x, -ep / 2 - 2.8, 9.4), (x, -ep / 2 - 2.8, 4.6), 0.38, 8)
    m.bloc("Trim", (x, -ep / 2 - 2.8, 3.9), (4.6, 2.2, 2.4), ch=0.4)
    # la fêlure d'or : elle passe d'un vantail à l'autre
    felure = [(-LARG_VANTAIL + 2, 92), (-27, 84), (-29, 77), (-19, 70), (-21, 62), (-11, 56), (-13, 50), (-3, 45), (0, 40),
              (6, 36), (4, 30), (14, 25), (12, 19), (22, 13), (20, 8), (30, 2)]
    for (x0, z0), (x1, z1) in zip(felure, felure[1:]):
        if (x0 + x1) / 2 * sens < 0 and (x0 + x1) != 0:
            g0, g1 = x0 + sens * LARG_VANTAIL, x1 + sens * LARG_VANTAIL
            if abs(x0) > cote_porte(z0) - 1:
                continue
            d = V((g1 - g0, 0, z1 - z0)).normalized()
            n = V((d.z, 0, -d.x))
            a, b = V((g0, -ep / 2 - 1.35, z0)) - d * 0.3, V((g1, -ep / 2 - 1.35, z1)) + d * 0.3
            w0, w1 = m.r.uniform(0.35, 0.7), m.r.uniform(0.35, 0.7)
            m.hexa("Glow", [a - n * w0, a + n * w0, b + n * w1, b - n * w1], [q + V((0, -0.35, 0)) for q in (a - n * w0 * .4, a + n * w0 * .4, b + n * w1 * .4, b - n * w1 * .4)])
            for s in (-1, 1):
                m.hexa("Accent", [a + n * s * w0, a + n * s * (w0 + 0.55), b + n * s * (w1 + 0.55), b + n * s * w1],
                       [q + V((0, -0.55, 0)) for q in (a + n * s * w0, a + n * s * (w0 + 0.35), b + n * s * (w1 + 0.35), b + n * s * w1)])


def braise(m, vif):
    """La braise : cœur de feu sous une croûte d'obsidienne fendue."""
    b = bmesh.new()
    bmesh.ops.create_icosphere(b, subdivisions=2 if m.lod < 2 else 1, radius=1)
    g = random.Random("braise")
    R = 21.0
    dep = {v.index: 1 + 0.13 * noise.noise(v.co * 1.7 + V((3, 1, 7))) + 0.05 * noise.noise(v.co * 5) for v in b.verts}
    P = [v.co * R * dep[v.index] for v in b.verts]
    with m.at(*BRAISE):
        m.faces("Glow", [p * 0.94 for p in P], [[v.index for v in f.verts] for f in b.faces])
        for f in b.faces:
            if m.lod == 2 and f.index % 2:
                continue
            haut = f.calc_center_median().z
            if g.random() < (0.32 if vif else 0.13) + max(0, haut) * 0.2:
                continue
            c = sum((P[v.index] for v in f.verts), V((0, 0, 0))) / 3
            n, k = c.normalized(), g.uniform(0.78, 0.93)
            e = g.uniform(1.0, 3.0)
            base = [c + (P[v.index] - c) * k * 1.0 - n * 1.5 for v in f.verts]
            top = [c + (P[v.index] - c) * k * 0.8 + n * e for v in f.verts]
            m.faces("Roof" if g.random() < .8 else "Stone", base + top, [(3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)])
        if vif:
            m.flamme("Glow", (0, 0, 14), 40, 15, 7)
            for i in range(0 if m.lod else 26):
                a, h = g.uniform(0, TAU), g.uniform(20, 62)
                m.roc("Glow", (math.cos(a) * g.uniform(6, 24), math.sin(a) * g.uniform(4, 16), h), (0.8, 0.8, 1.1), 6)
    b.free()


LARG_T = lambda t: 21 - 6.5 * lisse(t / 0.55) + 5.5 * math.exp(-((t - 0.66) / 0.05) ** 2) - 7.5 * lisse((t - 0.72) / 0.28)  # noqa: E731
EP_T = lambda t: 15 - 4 * lisse(t / 0.6) + 0.5 * lisse((t - 0.7) / 0.3)  # noqa: E731


def tenaille(m, s, ouvert):
    """Une branche : manche à gauche (s = 1) qui croise au pivot et finit en mâchoire à droite."""
    y = -50 if s > 0 else -38
    e = 6 if ouvert else 0
    ctrl = [(-63 * s, y, 0), (-56 * s, y, 42), (-41 * s, y, 86), (-20 * s, y, 128), (0, y, 158), (16 * s, y, 172), (31 * s, y, 190),
            ((34 + e) * s, y, 214), ((25 + e) * s, y, 236), ((9 + e * 1.4) * s, y, 249 + (2 if s > 0 else -3))]
    pts = courbe(ctrl, 6)
    barre(m, "Trim", pts, LARG_T, EP_T)
    # nervure forgée au milieu du manche
    if m.lod < 2:
        for sy in (-1, 1):
            q = [p + V((0, sy * (EP_T(i / (len(pts) - 1)) / 2 + 0.5), 0)) for i, p in enumerate(pts)][2:27]
            barre(m, "Trim", q, lambda t: 5.4 - 1.6 * t, lambda t: 1.8)
    for t in (0.055, 0.17, 0.285, 0.4, 0.5):
        frette(m, "Roof", pts, t, LARG_T, EP_T, 6.4 if t < 0.1 else 4.6)
    # dents de la mâchoire
    if m.lod < 2:
        for t in (0.74, 0.79, 0.84, 0.89, 0.94):
            f = t * (len(pts) - 1)
            p = pts[int(f)]
            d = (V(BRAISE) - p)
            d.y = 0
            d.normalize()
            w = LARG_T(t) / 2
            a = math.degrees(math.atan2(d.x, d.z))
            m.bloc("Trim", p + d * (w + 1.2), (6.5, EP_T(t) * 0.8, 4.4), (0, a, 0), ch=0.5, haut=0.35, haut_y=0.8)
    # pied : sabot de basalte et de métal
    with m.at(-63 * s, y, 0):
        for i in range(m.n(11, 5)):
            a = TAU * i / m.n(11, 5)
            m.orgue("Stone" if i % 3 else "Wall", 15 * math.cos(a), 12.5 * math.sin(a), 0, m.r.uniform(11, 25), 5.0, 6, 2, 0.8)
        m.bloc("Roof", (2.0 * s, 0, 8), (27, 22, 16), (0, 8 * s, 0), ch=1.6, haut=0.86)
    return pts


def corps_porte(m, ouvert):
    haut = lambda x: H_BORD + 26 * lisse(1 - abs(x) / 118) + 5 * math.sin(x * 0.16)  # noqa: E731

    def trou(x, y):
        if abs(x) >= LARG_VANTAIL + 7:
            return 0
        z = 0
        while cote_porte(z) + 7 > abs(x) and z < HAUT_PORTE:
            z += 2
        return z + 5
    muraille(m, -120, 120, haut, 4.6, trou, seg=4)
    # piédroits et voussures de l'arche : trois ressauts de colonnes
    for q, (d, y0, y1) in enumerate(((3.4, -24, 26), (8.4, -31, -22))):
        for s in (-1, 1):
            for yy in ((y0, y1) if q == 0 else (y0,)):
                m.orgue("Wall" if q else "Stone", s * (LARG_VANTAIL + d), yy, 0, 68 + q * 4, 3.9, 6, 4 if not m.lod else 1, 0.4)
                if q == 0:
                    m.bloc("Trim", (s * (LARG_VANTAIL + d), yy, 67), (10, 10, 3.4), ch=0.6)
                    m.bloc("Trim", (s * (LARG_VANTAIL + d), yy, 4), (10.5, 10.5, 8), ch=0.8, haut=0.9)
    nb = 9 if m.lod < 2 else 4
    for s in (-1, 1):
        for i in range(nb):
            z0, z1 = [66 + (HAUT_PORTE - 66) * (1 - (1 - (i + q) / nb) ** 1.5) for q in (0, 1)]
            a, b = V((s * (cote_porte(z0) + 0.4), 0, z0)), V((s * (cote_porte(z1) + 0.4), 0, z1 if i < nb - 1 else HAUT_PORTE + 1))
            d = (b - a).normalized()
            n = V((d.z, 0, -d.x)) * s
            for lv, (r0, r1, ya, yb) in enumerate(((0, 7, -26, 28), (6.4, 12.5, -30, -20))):
                k = "Wall" if (i + lv) % 2 else "Stone"
                p = [a + n * r0 + d * 0.15, a + n * (r1 + m.r.uniform(-.6, .8)) + d * 0.15, b + n * (r1 + m.r.uniform(-.6, .8)) - d * 0.15, b + n * r0 - d * 0.15]
                m.hexa(k, [q + V((0, ya, 0)) for q in p], [q + V((0, yb, 0)) for q in p])
    # clé : le neuvième feu, un anneau vide
    with m.at(0, -33, HAUT_PORTE + 9, mat=Matrix.Rotation(rad(90), 4, "X")):
        m.tour("Accent", [(6.6, -3), (8.4, -2.2), (9.0, 0), (8.4, 2.2), (6.6, 3), (5.9, 0), (6.6, -3)], 26, bouchons=False)
        if not m.lod:
            for i in range(9):
                a = TAU * i / 9
                m.bloc("Trim", (9.6 * math.cos(a), 9.6 * math.sin(a), 0), (2.2, 2.2, 3), (0, 0, math.degrees(a)), ch=0.3)
    m.poutre("Trim", (-13, -31, HAUT_PORTE + 9), (-7.8, -31, HAUT_PORTE + 9), 4, 4, ch=0.4)
    m.poutre("Trim", (13, -31, HAUT_PORTE + 9), (7.8, -31, HAUT_PORTE + 9), 4, 4, ch=0.4)
    # tenailles, pivot, braise
    for s in (1, -1):
        tenaille(m, s, ouvert)
    with m.at(0, -58, 158, mat=Matrix.Rotation(rad(90), 4, "X")):
        m.tour("Roof", [(13, -3), (13, 1.5), (11.5, 3)], 20)
        m.tour("Accent", [(9.4, 2), (9.4, 4.2), (6.8, 6.6), (3, 7.8), (0.01, 8)], 20, bouchons=False)
        if not m.lod:
            for i in range(10):
                a = TAU * i / 10
                m.rivet("Accent", (11.3 * math.cos(a), 11.3 * math.sin(a), 3), (0, 0, 1), 1.0, 6)
    m.cyl("Roof", (0, -59, 158), (0, -22, 158), 9, 14)
    braise(m, ouvert)
    # chaînes : elles brident les mâchoires ; ouvertes, elles pendent, brisées
    if m.lod < 2:
        for s in (-1, 1):
            m.orgue("Stone", s * 98, -14, 60, 117, 7.5, 6, 2, 0)
            m.bloc("Trim", (s * 98, -14, 118), (12, 12, 8), (0, s * 6, 0), ch=1)
            if ouvert:
                m.chaine("Roof", (s * 98, -14, 116), (s * 91, -33, 58), mou=2, pas=9, r=1.15)
                m.chaine("Roof", (s * 43, -44, 206), (s * 47, -46, 160), mou=0, pas=9, r=1.15)
            else:
                m.chaine("Roof", (s * 98, -14, 121), (s * 38, -42, 200), mou=9, pas=9, r=1.15)
    # rigoles de lave : à sec quand la porte est close
    for s in (-1, 1):
        x = s * 86
        for q in (-1, 1):
            m.poutre("Wall", (x + q * 5.6, -36, 0), (x + q * 4.4, -28, 92), 3.4, 6, ch=0.5)
        m.hexa("Roof", [(x - 4, -33, 0), (x + 4, -33, 0), (x + 4, -26, 0), (x - 4, -26, 0)], [(x - 4, -26, 92), (x + 4, -26, 92), (x + 4, -20, 92), (x - 4, -20, 92)])
        m.bloc("Trim", (x, -29, 95), (17, 13, 6), ch=1)
        m.tour("Trim", [(5.0, 0), (6.4, 3), (7.2, 7), (6.2, 7.4), (5.4, 4)], 10, (x, -30, 98))
        if ouvert:
            m.grille("Glow", lambda u, v: (x + (u - 0.5) * (6.4 + math.sin(v * 21) * .7), -34.6 + 6.2 * v - 1.1 * math.sin(math.pi * u) * (1 + 0.4 * math.sin(v * 33 + 2)), 3 + 92 * v), 4, 22)
            m.tour("Glow", [(5.6, 5.8), (0.01, 6.6)], 10, (x, -30, 98), bouchons=False)
        else:
            m.tube("Glow", [(x + 0.8 * math.sin(i * 1.7), -34.3 + 6.2 * i / 14, 3 + 92 * i / 14) for i in range(0, 15)], lambda t: 0.16 + 0.45 * t, 5)
        m.tour("Wall", [(12, 0), (13, 2), (12.4, 4.6), (10.4, 5.2), (9.8, 3)], 12, (x, -38, 0))
        m.tour("Glow" if ouvert else "Roof", [(10.4, 3.6), (0.01, 3.9 if ouvert else 3.2)], 12, (x, -38, 0), bouchons=False)
    # chemin de ronde de cuivre, à l'échelle humaine
    if m.lod < 2:
        for s in (-1, 1):
            for i in range(5 if not m.lod else 1):
                L = 7.4 if not m.lod else 37
                x = s * (82 + 0 + (i - 2) * 7.6) if not m.lod else s * 82
                x += s * 16
                m.bloc("Trim", (x, -39, 52), (L, 6, 0.8), ch=0.15)
                if m.lod:
                    continue
                m.poutre("Trim", (x, -41.6, 51.6), (x, -30, 43), 0.8, 1.2)
                for q in (-2.6, 0, 2.6):
                    m.poutre("Trim", (x + q, -41.7, 52.3), (x + q, -41.7, 56.2), 0.35)
                m.poutre("Trim", (x - 3.8, -41.7, 56.2), (x + 3.8, -41.7, 56.2), 0.5, 0.4)
    # parvis : trois marches usées, éboulis et cendre
    for i in range(3):
        n = 9 if not m.lod else 3
        for q in range(n):
            w = 92.0 / n
            m.bloc("Wall" if (q + i) % 3 else "Stone", (-46 + w * (q + 0.5), -42 + i * 4.6, 0.7 + i * 0.75), (w - 0.25, 9.6, 1.5 + m.j(0.18)), (0, 0, m.j(0.5)), ch=0.25)
    m.bloc("Stone", (0, 0, 1.4), (76, 66, 2.8))
    if m.lod < 2:
        for i in range(26 if not m.lod else 8):
            s = m.r.choice((-1, 1))
            t = m.r.uniform(1.6, 5.4)
            m.roc("Stone" if i % 3 else "Wall", (s * m.r.uniform(54, 116), m.r.uniform(-60, -36), t * 0.25), (t, t * 0.8, t * 0.7), 10)


def infos_porte(m, ouvert):
    m.ouverture(0, Y_PORTE, 2.8, 2 * LARG_VANTAIL, HAUT_PORTE, nom="grande_porte")
    for s in (-1, 1):
        m.col((s * 78, 0, 60), (84, 58, 120))
        m.col((s * 63, -44, 10), (32, 34, 22))
        m.col((s * 86, -38, 2.5), (26, 26, 5))
        if ouvert:
            m.col((s * (LARG_VANTAIL - 3), Y_PORTE + 17, 58), (7, 34, 112))
    if not ouvert:
        m.col((0, Y_PORTE, 58), (68, 7, 112))
    m.col((0, 0, 1.4), (76, 66, 2.8))
    m.rampe((0, -50, 0), (0, -33, 2.8), 92)
    m.point("braise", *BRAISE, portee=60, note="lumière principale, visible de loin")
    for s in (-1, 1):
        m.point("feu", s * 86, -38, 6)
        m.point("garde", s * 40, -56, 0, 180)
    m.info["lointain"] = "utiliser LOD2 au-delà de 1 500 studs ; garder la braise en Neon même de très loin"


def poser_vantaux(m, ouvert):
    for s in (1, -1):
        with m.at(-s * LARG_VANTAIL, Y_PORTE, 2.8, s * (82 if ouvert else 0)):
            vantail(m, s, ouvert)


@modele("porte_braise_fermee", "porte", 1, "porte monumentale", "Porte de Braise close : tenailles géantes tenant une braise à 214 studs, "
        "huit médaillons éteints, fêlure d'or, chaînes tendues, rigoles à sec. Sert jusqu'au chapitre 7.", unique=True, lod2=True)
def porte_fermee(m):
    corps_porte(m, False)
    poser_vantaux(m, False)
    infos_porte(m, False)


@modele("porte_braise_ouverte", "porte", 1, "porte monumentale", "Porte de Braise ouverte (quête c7_10) : vantaux ouverts vers l'intérieur, huit feux allumés, "
        "mâchoires desserrées, braise en flammes, lave dans les rigoles, chaînes brisées.", unique=True, lod2=True)
def porte_ouverte(m):
    corps_porte(m, True)
    poser_vantaux(m, True)
    infos_porte(m, True)


@modele("porte_braise_cadre", "porte", 1, "porte animée", "Porte close sans ses vantaux : à employer avec les deux vantaux séparés pour jouer l'ouverture.", unique=True)
def porte_cadre(m):
    corps_porte(m, False)
    infos_porte(m, False)
    m.info["collisions"] = [c for c in m.info["collisions"] if c[3:6] != [68, 7, 112]]
    m.info["vantaux"] = {"porte_braise_vantail_gauche": {"gond": [-LARG_VANTAIL, Y_PORTE, 2.8], "ouvert_rz": 82},
                         "porte_braise_vantail_droit": {"gond": [LARG_VANTAIL, Y_PORTE, 2.8], "ouvert_rz": -82}}


@modele("porte_braise_vantail_gauche", "porte", 1, "porte animée", "Vantail gauche, origine au gond ; tourner de 0 à +82 degrés autour de Z.", lod=False)
def vantail_g(m):
    vantail(m, 1, False)


@modele("porte_braise_vantail_droit", "porte", 1, "porte animée", "Vantail droit, origine au gond ; tourner de 0 à -82 degrés autour de Z.", lod=False)
def vantail_d(m):
    vantail(m, -1, False)


# --- Muraille de Cendre : modules de 160 studs, même coupe aux deux bouts ------------------------

def pied(m, nb=16):
    """Éboulis et congères de cendre au pied de la falaise."""
    for i in range(6 if not m.lod else 3):
        x, L = m.r.uniform(-62, 62), m.r.uniform(14, 28)
        yb = m.r.uniform(-44, -38)
        f = lambda u, v, x=x, L=L, yb=yb: (x + L * (u - 0.5) * 2 * math.sin(math.pi * v * 0.5 + 0.0) if v < 1 else x + L * (u - .5) * 2, yb + 14 * v,  # noqa: E731
                                          7.5 * v * math.sin(math.pi * u) ** 0.8 * (1 + 0.12 * math.sin(u * 14)))
        m.grille("Wall", f, 10, 4)
    for i in range(nb if not m.lod else nb // 3):
        t = m.r.uniform(1.8, 6.5)
        m.roc("Stone" if i % 4 else "Wall", (m.r.uniform(-74, 74), m.r.uniform(-52, -34), t * 0.25), (t, t * 0.8, t * 0.75), 10)


def base_mur(m, hfn, **k):
    muraille(m, -80, 80, hfn, 4.6, seg=4, **k)
    m.col((0, 0, 50), (160, 60, 100))
    m.info["raccord"] = "module de 160 studs le long de X ; poser le suivant à x + 160 ; la porte (240 de large) se raccorde à x = ±200"


@modele("muraille_cendre_a", "porte", 1, "module de muraille", "Muraille de Cendre, module courant : orgues de basalte en gradins, crête brisée, congères de cendre.", lod2=True)
def mur_a(m):
    base_mur(m, lambda x: H_BORD + 24 * math.exp(-((x + 22) / 26) ** 2) + 12 * math.exp(-((x - 44) / 14) ** 2))
    pied(m)


@modele("muraille_cendre_b", "porte", 1, "module de muraille", "Muraille de Cendre, coulée figée : une ancienne langue de lave a débordé la crête et durci, braises dans les fentes.", lod2=True)
def mur_b(m):
    base_mur(m, lambda x: H_BORD - 34 * math.exp(-(x / 22) ** 2) + 14 * math.exp(-((x - 46) / 16) ** 2) + 18 * math.exp(-((x + 48) / 15) ** 2))

    def coulee(u, v, d=0.0):
        """v = 0 derrière la crête, 1 au pied."""
        if v < 0.2:
            y, z = 6 - 22 * v / 0.2, 84 + 2 * math.sin(v * 15)
        else:
            q = (v - 0.2) / 0.8
            y, z = -16 - 30 * q ** 0.55 - 10 * max(0, q - 0.82) / 0.18, 84 * (1 - q) ** 1.25
        w = 13 + 5 * math.sin(v * 9) + 12 * max(0, v - 0.7)
        b = 4.5 * math.sin(math.pi * u) ** 0.6 * (1 + 0.35 * math.sin(v * 40 + 6 * (u - 0.5) ** 2 * 8)) + d
        return ((u - 0.5) * 2 * w, y - b, z + b * 0.55)
    m.grille("Roof", coulee, 14, 34)
    for i in range(9 if m.lod < 2 else 3):   # fentes encore rouges
        u, v0, L = m.r.uniform(0.2, 0.8), m.r.uniform(0.08, 0.75), m.r.uniform(0.08, 0.2)
        P = [V(coulee(u + 0.05 * math.sin(q * 2.1 + i), v0 + L * q / 6, 0.12)) for q in range(7)]
        m.tube("Glow", P, lambda t: 0.1 + 0.75 * math.sin(math.pi * t), 5)
    pied(m, 12)
    m.point("fumee", 0, -40, 6)


@modele("muraille_cendre_c", "porte", 1, "module de muraille", "Muraille de Cendre, poste de guet abandonné : tourelle de cuivre brûlé accrochée à la crête, brasero, passerelle et chaînes.", lod2=True)
def mur_c(m):
    base_mur(m, lambda x: H_BORD + 16 * math.exp(-((x - 10) / 30) ** 2) - 14 * math.exp(-((x + 50) / 12) ** 2))
    pied(m, 12)
    with m.at(14, -26, 96):
        for i in range(8 if m.lod < 2 else 4):   # encorbellement
            a = TAU * i / 8
            m.poutre("Trim", (4 * math.cos(a), 6 + 3 * math.sin(a), -26), (12 * math.cos(a), 11 * math.sin(a), 0), 1.8, 2.4, ch=0.3)
        m.tour("Wall", [(13.5, 0), (14.2, 1.6), (12.6, 3), (12, 20), (13.2, 22), (13.6, 24)], 8, mat=Matrix.Rotation(rad(22.5), 4, "Z"))
        for i in range(8 if m.lod < 2 else 0):
            a = TAU * i / 8
            q = Matrix.Rotation(a, 4, "Z")
            with m.at(mat=q):
                m.bloc("Trim", (12.3, 0, 12), (1.4, 5.2, 9), ch=0.3)
                m.bloc("Glow" if i in (5, 6) else "Roof", (12.8, 0, 12), (0.9, 3.4, 7))
                m.poutre("Trim", (12.6 / math.cos(rad(22.5)) * math.cos(rad(22.5)), 12.6 * math.sin(rad(22.5)) / math.cos(rad(22.5)), 2), (12.4, 5.1, 23), 1.1, 1.1)
        # toit en casque, écailles
        for i in range(8):
            with m.at(mat=Matrix.Rotation(TAU * i / 8, 4, "Z")):
                f = lambda u, v: ((17.5 * (1 - v) ** 0.72 + 0.2) * 1.0, (u - 0.5) * 2 * (17.5 * (1 - v) ** 0.72 + 0.2) * math.tan(TAU / 16), 23 + 21 * v ** 1.15)  # noqa: E731
                if m.lod < 2:
                    m.ecailles("Roof", f, 4, 6, 0.7, sous="Trim", ep_sous=0.5)
                else:
                    m.grille("Roof", f, 2, 2)
        m.tube("Trim", [(0, 0, 43), (0.2, 0, 48), (1.4, 0, 52), (3.4, 0, 53.5)], lambda t: 0.9 * (1 - t) + 0.15, 6)
        m.tour("Trim", [(2.4, 42.5), (2.8, 44), (1.2, 45.6)], 8)
    # brasero de signal
    with m.at(-34, -16, 121):
        m.tour("Trim", [(1.2, -10), (1.6, 0), (4, 2), (6.4, 5.4), (7, 7), (6.2, 7), (5.4, 5.2)], 10)
        m.tour("Glow", [(5.8, 5.6), (3, 7), (0.01, 7.4)], 10, bouchons=False)
        m.flamme("Glow", (0, 0, 6), 9, 4.4, 5)
    m.point("feu", -34, -16, 128)
    m.point("garde", 14, -26, 97, 180)
    if m.lod < 2:
        m.chaine("Trim", (-34, -17, 118), (4, -34, 118), mou=9, pas=4.4, r=0.55)
