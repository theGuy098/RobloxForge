"""Six repères « premium » (colonnade, arc brisé, tour, statue, chariot, cairn à l'épée) : faible poids, silhouette nette.
Appelé par nature_premium.py (make_model). Repère : Z haut, avant = +Y Blender (= -Z Roblox), pivot au sol au centre.
Rôles identiques à l'existant : Stone (clair), Wall (moyen), Rock (ombre), Accent (mousse), Trim (métal), Wood, Roof, Glow.
"""
import math

from mathutils import Vector

import nature_premium as N

TAU = math.tau


def K(role):
    return lambda n, z: role
PAL_STONE = {"Wall": [150, 142, 126], "Stone": [182, 172, 152], "Rock": [112, 102, 90], "Accent": [96, 140, 60]}


def stone_tone(moss_z=7.0, moss=True):
    def f(n, z):
        if moss and z < moss_z and n.z > 0.72 and int(abs(z * 17.3 + n.x * 31)) % 3 == 0:
            return "Accent"
        d = n.dot(N.LDIR)
        return "Stone" if d > 0.62 else ("Wall" if d > 0.10 else "Rock")
    return f


def box(m, rng, c, size, tone, yaw=0.0, jit=0.0, tilt=0.0):
    sx, sy, sz = size[0] / 2, size[1] / 2, size[2] / 2
    rot = N.Matrix.Rotation(yaw, 3, "Z") @ N.Matrix.Rotation(tilt, 3, "X")
    cs = [c + rot @ Vector((x * sx, y * sy, z * sz)) + Vector((rng.uniform(-jit, jit), rng.uniform(-jit, jit), rng.uniform(-jit, jit))) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
    for a, b, d, e in [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]:
        m.tri(tone, cs[a], cs[b], cs[d], c)
        m.tri(tone, cs[a], cs[d], cs[e], c)


def column(m, rng, c, h, r, tone, cap=True, broken=0.0):
    top = h * (1 - broken)
    pts = [c + Vector((0, 0, 0)), c + Vector((rng.uniform(-.2, .2), rng.uniform(-.2, .2), top * 0.5)), c + Vector((rng.uniform(-.3, .3), rng.uniform(-.3, .3), top))]
    N.tube(m, tone, [c + Vector((0, 0, 0)), c + Vector((0, 0, r * 0.5))], [r * 1.35, r * 1.2], 10, twist=0, cap_end=False)
    N.tube(m, tone, pts, [r * 1.05, r * 0.95, r * 0.88], 10, flute=0.14, twist=0.1, cap_end=True)
    if cap and broken == 0.0:
        N.tube(m, tone, [c + Vector((0, 0, h - r * 0.4)), c + Vector((0, 0, h + r * 0.3))], [r * 1.0, r * 1.45], 10, twist=0, cap_end=True)


def colonnade(rng, mo):
    m = N.Mdl("colonnade_ruinee")
    tn = stone_tone(4.0)
    X, Z = mo["taille"][0], 92.1
    tp = stone_tone(5.0, moss=False)
    box(m, rng, Vector((0, 4, 1.4)), (X * 0.94, Z * 0.62, 2.8), tp, jit=0.5)
    box(m, rng, Vector((0, 6, 4.0)), (X * 0.86, Z * 0.54, 2.6), tp, jit=0.5)
    box(m, rng, Vector((0, 8, 6.4)), (X * 0.80, Z * 0.46, 2.4), tp, jit=0.5)
    hs = [52, 44, 29, 17, 8]
    xs = [-0.38, -0.19, 0.0, 0.19, 0.38]
    for i, (h, xf) in enumerate(zip(hs, xs)):
        column(m, rng, Vector((xf * X, Z * 0.14, 7.6)), h, 4.6, tn, cap=(h > 40))
    box(m, rng, Vector((-0.285 * X, Z * 0.14, 52 + 2.6)), (0.21 * X, 7.0, 4.6), tn, jit=0.4, tilt=0.03)
    box(m, rng, Vector((-0.10 * X, Z * 0.14, 44 + 2.4)), (0.12 * X, 6.4, 4.0), tn, jit=0.5, tilt=-0.12, yaw=0.08)
    for i, xf in enumerate((-0.28, 0.02, 0.30)):
        column(m, rng, Vector((xf * X, -Z * 0.06, 7.6)), [13, 7, 18][i], 4.2, tn, cap=False, broken=0.1)
    for i, (xf, yf, yaw) in enumerate([(-0.22, 0.40, 0.3), (0.10, 0.38, -0.5), (0.30, 0.34, 1.1), (-0.02, 0.45, 0.0)]):
        c = Vector((xf * X, yf * Z, 4.2))
        d = Vector((math.cos(yaw), math.sin(yaw), 0))
        N.tube(m, tn, [c - d * 6.0, c + d * 6.0], [4.2, 4.2], 8, flute=0.12, twist=0, cap_end=True, cap_start=True)
    for i in range(5):
        box(m, rng, Vector((rng.uniform(-0.45, 0.45) * X, rng.uniform(-0.1, 0.47) * Z, 1.8)), (rng.uniform(3, 7), rng.uniform(3, 6), rng.uniform(2.6, 4.4)), tn, yaw=rng.random() * TAU, jit=0.5)
    return m, PAL_STONE


def arc_brise(rng, mo):
    m = N.Mdl("arc_brise")
    tn = stone_tone(6.0)
    X, H = 59.7, 48.8
    span = 40.0
    for side in (-1, 1):
        x0 = side * (span / 2 + 5.0)
        for k, (hh, w) in enumerate([(7, 12.5), (10, 11.2), (11, 10.4), (9, 9.8)]):
            z0 = sum(v for v, _ in [(7, 0), (10, 0), (11, 0), (9, 0)][:k])
            box(m, rng, Vector((x0 + rng.uniform(-0.3, 0.3), 0, z0 + hh / 2)), (w, 11.0 - k * 0.5, hh), tn, jit=0.35, yaw=rng.uniform(-0.04, 0.04))
    # claveaux : demi-cercle, brisé à droite
    R = span / 2
    n = 11
    for i in range(n):
        a = math.pi * (i + 0.5) / n
        if (a > math.pi * 0.78):
            continue
        c = Vector((-math.cos(a) * R, 0, 37.0 + math.sin(a) * R * 0.9))
        yaw_t = a - math.pi / 2
        box(m, rng, c, (7.2, 9.4, 6.0), tn, jit=0.3, tilt=0.0, yaw=0.0)
    # clef tombée et éclats
    box(m, rng, Vector((14, 9, 2.4)), (6, 8, 5), tn, jit=0.4, yaw=0.5, tilt=0.3)
    for i in range(3):
        box(m, rng, Vector((rng.uniform(-18, 22), rng.uniform(-9, 11), 1.4)), (rng.uniform(3, 6), rng.uniform(3, 5), rng.uniform(2, 3.4)), tn, yaw=rng.random() * TAU, jit=0.4)
    return m, PAL_STONE


def rempart_tour(rng, mo):
    m = N.Mdl("rempart_tour")
    pal = {"Wall": [176, 168, 152], "Stone": [200, 192, 172], "Rock": [124, 116, 104], "Trim": [66, 62, 70], "Roof": [150, 78, 56], "Wood": [128, 90, 58], "Accent": [96, 140, 60]}
    tn = lambda n, z: "Stone" if n.dot(N.LDIR) > 0.62 else ("Wall" if n.dot(N.LDIR) > 0.10 else "Rock")
    Hh = 42.0
    rings = [(-0.3, 10.8), (6, 9.8), (18, 9.0), (30, 8.8), (34.5, 8.8)]
    N.tube(m, tn, [Vector((0, 0, z)) for z, _ in rings], [r for _, r in rings], 12, twist=0.26, cap_end=False)
    N.tube(m, tn, [Vector((0, 0, 34.5)), Vector((0, 0, 36.2))], [8.8, 10.6], 12, twist=0, cap_end=False)  # corbeaux
    N.tube(m, tn, [Vector((0, 0, 36.2)), Vector((0, 0, 37.0))], [10.6, 10.6], 12, twist=0, cap_end=True)
    for i in range(8):  # merlons
        a = TAU * i / 8
        c = Vector((math.cos(a) * 9.9, math.sin(a) * 9.9, 39.0))
        box(m, rng, c, (4.6, 2.2, 3.8), tn, yaw=a + math.pi / 2, jit=0.12)
    for z in (14.0, 24.0, 30.0):  # meurtrières
        a = math.pi / 2 + (0.5 if z == 24.0 else -0.4)
        c = Vector((math.cos(a) * 9.2, math.sin(a) * 9.2, z))
        box(m, rng, c, (0.8, 0.5, 4.2), "Trim", yaw=a + math.pi / 2)
    box(m, rng, Vector((0, 10.4, 4.2)), (5.2, 1.4, 8.0), "Trim")  # porte
    box(m, rng, Vector((0, 10.8, 8.6)), (6.4, 1.6, 1.4), tn, jit=0.1)
    # toit conique de tuiles, partiel
    apex = Vector((0.6, 0, 50.5))
    ring = [Vector((math.cos(TAU * k / 8 + 0.2) * 11.8, math.sin(TAU * k / 8 + 0.2) * 11.8, 36.6)) for k in range(8)]
    for k in range(7):
        a_, b_ = ring[k], ring[k + 1]
        m.tri("Roof", a_, b_, apex, Vector((0, 0, 36.6)))
    m.tri("Wood", ring[7], ring[0], Vector((0, 0, 36.6)), Vector((0, 0, 60)))
    return m, pal


def statue(rng, mo):
    m = N.Mdl("statue_sans_tete")
    tn = stone_tone(5.0)
    box(m, rng, Vector((0, 0, 2.6)), (26, 22, 5.2), tn, jit=0.3)
    box(m, rng, Vector((0, 0, 7.0)), (19, 15, 3.8), tn, jit=0.25)
    for sx in (-1, 1):  # jambes
        N.tube(m, tn, [Vector((sx * 3.8, 0, 8.6)), Vector((sx * 3.9, 0.4, 20)), Vector((sx * 4.0, 0, 29))], [3.5, 3.1, 3.4], 6, twist=0.3, cap_end=False)
    N.tube(m, tn, [Vector((0, 0, 21)), Vector((0, 0, 27)), Vector((0, 0, 32))], [6.6, 7.4, 7.6], 10, flute=0.18, twist=0.2, cap_end=False)  # jupe
    box(m, rng, Vector((0, 0, 32.6)), (15.6, 10.6, 2.0), "Trim")  # ceinturon
    N.tube(m, tn, [Vector((0, 0, 33)), Vector((0, 0, 41)), Vector((0, 0, 48))], [6.4, 7.6, 8.0], 8, twist=0.1, cap_end=False)  # cuirasse
    for sx in (-1, 1):
        N.blob(m, rng, Vector((sx * 9.6, 0, 47.4)), (4.4, 4.4, 3.8), "octa", 1, 0.1, tn)  # épaulières
    N.tube(m, tn, [Vector((0, 0, 48)), Vector((0.6, 0, 53))], [4.4, 3.2], 8, twist=0, cap_end=True)  # cou brisé
    box(m, rng, Vector((0, -5.6, 41)), (15.0, 2.0, 24), tn, jit=0.3, tilt=-0.05)  # cape
    N.tube(m, tn, [Vector((-10.6, 0, 46)), Vector((-12.6, 3, 39)), Vector((-11.5, 6, 33.5))], [3.0, 2.6, 2.4], 6, twist=0.3)  # bras gauche
    N.tube(m, tn, [Vector((-14.2, 5.5, 38)), Vector((-12.6, 5.5, 38))], [8.4, 8.4], 10, twist=0, cap_end=True, cap_start=True)  # bouclier rond
    N.tube(m, tn, [Vector((10.6, 0, 46)), Vector((13.4, 2.5, 49.5))], [3.0, 2.4], 6, twist=0, cap_end=True)  # bras droit brisé
    N.blob(m, rng, Vector((12, 15, 4.4)), (4.6, 5.0, 5.2), "ico", 0, 0.14, tn, yaw=1.0, zmin=0.0)  # tête tombée
    return m, dict(PAL_STONE, Trim=[100, 104, 116])


def chariot(rng, mo):
    m = N.Mdl("chariot_renverse")
    pal = {"Wood": [128, 92, 60], "Trim": [100, 104, 114], "Accent": [168, 52, 44], "Rock": [112, 102, 90]}
    wd = lambda n, z: "Wood" if n.dot(N.LDIR) > 0.05 else "Rock"
    ang = 1.15  # caisse couchée sur le flanc
    base = Vector((-3.0, 0, 0))
    for (cx, cy, cz, sx, sy, sz) in [(0, 0, 0.9, 20, 12, 1.8), (0, 5.6, 5.0, 20, 1.6, 8), (0, -5.6, 5.0, 20, 1.6, 8), (-9.4, 0, 5.0, 1.6, 12, 8)]:
        box(m, rng, base + Vector((cx, cy, cz)), (sx, sy, sz), wd, jit=0.15, yaw=0.12)
    for z in (3.5, 6.5):  # cerclages métal
        box(m, rng, base + Vector((0, 5.7, z)), (20.4, 0.5, 0.9), "Trim", yaw=0.12)
    # roues : une au sol, une en l'air
    for (cx, cy, cz, tilt, ax) in [(8.0, -9.0, 5.8, 0.0, 0), (-6.0, 8.5, 13.0, 0.0, 0)]:
        c = Vector((cx, cy, cz))
        R = 5.6
        ring = [c + Vector((math.cos(TAU * k / 12) * R, 0, math.sin(TAU * k / 12) * R)) for k in range(13)]
        for k in range(12):
            N.tube(m, wd, [ring[k], ring[k + 1]], [0.9, 0.9], 4, twist=0, cap_end=False)
        N.tube(m, wd, [c - Vector((0, 1.2, 0)), c + Vector((0, 1.2, 0))], [1.3, 1.3], 6, twist=0, cap_end=True, cap_start=True)
        for k in range(6):
            q = c + Vector((math.cos(TAU * k / 6) * R, 0, math.sin(TAU * k / 6) * R))
            N.tube(m, wd, [c, q], [0.5, 0.45], 4, twist=0, cap_end=False)
        N.tube(m, "Trim", [c - Vector((0, 1.0, 0)), c + Vector((0, 1.0, 0))], [1.5, 1.5], 6, twist=0, cap_end=True, cap_start=True)
    # timon brisé
    N.tube(m, wd, [Vector((10, 3, 1.2)), Vector((18, 6, 1.6)), Vector((24, 10, 1.0))], [0.8, 0.7, 0.5], 5, twist=0.3)
    for i in range(3):  # planches
        box(m, rng, Vector((rng.uniform(-13, 8), rng.uniform(-14, 13), 0.5)), (rng.uniform(5, 8), 1.2, 0.7), wd, yaw=rng.random() * TAU)
    m.tri("Accent", Vector((-8, -5.8, 9.5)), Vector((-2, -5.9, 9.0)), Vector((-3, -5.9, 3.6)), Vector((-4, -10, 6)))  # toile déchirée
    return m, pal


def cairn(rng, mo):
    m = N.Mdl("cairn_tombe_epee")
    tn = stone_tone(8.0)
    pal = {"Stone": [158, 152, 142], "Rock": [100, 98, 94], "Wall": [128, 124, 116], "Accent": [96, 140, 60], "Trim": [150, 158, 172], "Glow": [104, 214, 196]}
    stones = []
    for lvl, (n, rr, hh, rad) in enumerate([(7, 15.5, 4.5, 9.0), (6, 10.0, 11.0, 7.2), (4, 5.0, 17.5, 5.6)]):
        for i in range(n):
            a = TAU * (i + rng.random() * 0.5) / n
            c = Vector((math.cos(a) * rr * (0.8 + 0.3 * rng.random()), math.sin(a) * rr * (0.8 + 0.3 * rng.random()), hh))
            N.blob(m, rng, c, (rad, rad * 0.9, rad * 0.78), "octa" if lvl else "ico", 1 if lvl else 0, 0.26, tn, yaw=rng.random() * TAU, zmin=0.0 if lvl == 0 else None)
    N.blob(m, rng, Vector((0, 0, 21.5)), (6.0, 6.0, 4.6), "octa", 1, 0.22, tn)
    # épée plantée, heaume posé sur la garde
    top = Vector((0, 0, 24))
    box(m, rng, top + Vector((0, 0, 11)), (1.9, 0.7, 22.0), "Trim")
    box(m, rng, top + Vector((0, 0, 22.8)), (9.5, 1.2, 1.4), "Trim")
    box(m, rng, top + Vector((0, 0, 25.5)), (1.2, 1.2, 4.0), "Wall")
    N.blob(m, rng, top + Vector((0, 0, 29.5)), (1.4, 1.4, 1.4), "octa", 0, 0.1, K("Trim"))
    N.blob(m, rng, top + Vector((3.6, 1.0, 25.2)), (3.6, 3.8, 3.6), "octa", 1, 0.1, lambda n, z: "Trim" if n.dot(N.LDIR) > 0.0 else "Rock", yaw=0.5)
    for i, (x, y, z) in enumerate([(-7.0, 12.5, 8.4), (8.2, 13.0, 6.4), (0.5, 10.0, 15.5)]):  # runes lumineuses
        N.blob(m, rng, Vector((x, y, z)), (0.9, 0.35, 1.6), "octa", 0, 0.0, K("Glow"))
    return m, pal


BUILD = {"colonnade_ruinee": colonnade, "arc_brise": arc_brise, "rempart_tour": rempart_tour, "statue_sans_tete": statue, "chariot_renverse": chariot, "cairn_tombe_epee": cairn}


def build(nom, rng, mo):
    m, pal = BUILD[nom](rng, mo)
    return m, pal
