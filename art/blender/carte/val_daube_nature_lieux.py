"""Lieux de l'histoire : Tour de Haute-Garde, Ferme brûlée, Pont-Cassé de l'Aube (trois états)."""
from val_daube_nature_batir import *  # noqa: F401,F403
from val_daube_nature_colosse import mousse

AUBE = ["prairie_vallonnee", "bocage_agricole"]
P_ = {
    "Stone": (PIERRE, "Limestone", "pierre_lisse"), "RockB": (PIERRE_B, "Limestone", "pierre_lisse"), "Wood": (BOIS_GRIS, "Wood", "bois"),
    "Trim": ((84, 78, 74), "Metal", "metal_martele"), "Foliage_A": ((86, 112, 58), "Grass", None), "Accent": ((138, 62, 48), "Fabric", None),
    "Glow": ((206, 156, 88), "Neon", None), "Moss": ((140, 142, 90), "Grass", "gazon"), "Cloth": ((222, 212, 190), "Fabric", None),
}


def mats(*noms, **autres):
    r = {n: P_[n] for n in noms}
    r.update({k: v for k, v in autres.items() if v})
    for k, v in autres.items():
        r[k] = v
    return r


def dg(a):
    return math.radians(a)


# ------------------------------------------------------------------ Tour de Haute-Garde

def tour_haute_garde():
    """Tour de guet : fût éventré à l'ouest, escalier qui longe le mur, plateforme à 60, guette coiffée d'ardoise au-dessus de la porte."""
    M = Modele("tour_haute_garde", mats("Stone", "RockB", "Wood", "Trim", "Foliage_A", "Accent", "Moss", Roof=((70, 75, 88), "Slate", None)), 30)
    rng = M.rng
    RI, EP, ZP, FO = 14.0, 3.2, 60.0, -2.5
    RO = RI + EP
    fr = lambda z: 3.0 * max(0, 1 - z / 13) ** 1.6 if z > 0 else 3.0  # noqa: E731
    f = rond((0, 0), RO, dg(-90), dg(270), fr)
    ang = lambda s: (s / RO - math.pi / 2) % TAU  # noqa: E731
    HT = crete(rng, 360, [(0, 59), (110, 59), (126, 50), (150, 42), (175, 36), (200, 35), (222, 43), (240, 53), (252, 59), (360, 59)], 1.8, 3, 22)
    baies = [(30, 14), (110, 24), (300, 33), (75, 47), (20, 50), (350, 20)]
    ecart = lambda a, b: abs((a - b + 180) % 360 - 180)  # noqa: E731

    def garde(s, z):
        a = math.degrees(ang(s))
        if z > HT(a) or (ecart(a, 270) * dg(1) * RO < 3.1 and z < 9.7):
            return False
        return not any(ecart(a, b) * dg(1) * RO < 0.9 and abs(z - zb) < 2.7 for b, zb in baies)
    mur(M, f, 59, EP, garde, pierres=("Stone", "Stone", "Stone", "RockB"), rang=(2.4, 3.3), long_=(3.6, 7.4), faces=(1,), ferme=True, saillie=(0.08, 0.6), z0=FO, reste=0.16)
    mur(M, rond((0, 0), RI + 0.15, dg(-90), dg(270)), 59, 0.6, lambda s, z: garde(s * RO / RI, z), coeur="RockB", pierres=("RockB", "RockB", "Stone"), rang=(2.8, 3.8), long_=(4.2, 8.5),
        faces=(-1,), ferme=True, densite=0.55, saillie=(0.02, 0.3), reste=0.16)
    # deux bandeaux saillants ceinturent le fût
    for zb, n in ((21.6, 30), (42.4, 30)):
        for i in range(n):
            a = 360 * (i + 0.5) / n
            if HT(a) > zb + 2 and not any(ecart(a, b) < 5 and abs(zb - q) < 4 for b, q in baies):
                M.met("Stone", pave(rng, 1.5, TAU * RO / n - 0.12, 1.1, 0.2, 0.06).place(((RO + 0.35) * math.cos(dg(a)), (RO + 0.35) * math.sin(dg(a)), zb), dg(a)))
    # porte : arc, piédroits, perron, vieux vantail appuyé contre le mur
    claveaux(M, "Stone", f, 0, 6.5, 3.1, 1.6, EP + 2.4, 9, 0.0, math.pi, 0.5)
    for s in (-3.9, 3.9):
        z = 0
        while z < 6.5:
            h = rng.uniform(1.4, 2.0)
            V = [f(s + a * 0.85, d, z + b) for d in (0.55, -EP - 0.2) for a, b in ((-1, 0.04), (1, 0.04), (1, min(h, 6.5 - z)), (-1, min(h, 6.5 - z)))]
            M.met("Stone", orienter(Maille([tuple(v) for v in V], [(0, 1, 2, 3), (7, 6, 5, 4)] + [(i, i + 4, (i + 1) % 4 + 4, (i + 1) % 4) for i in range(4)])))
            z += h
    for i in range(3):
        M.solide("Stone", bloc(rng, 9.6 - i * 1.3, 6.0 - i * 1.5, 0.5, 0.12, 0.05).place((0, -RO - 1.4, -0.1 + 0.0 + i * 0.02)) if i == 0 else bloc(rng, 7.6 - i, 1.5, 0.5, 0.12, 0.05).place((0.3 * i, -RO - 3.6 + i * 1.0, 0.1 * i)))
    va = Matrix.Translation((-8.0, -RO - 2.9, 0.1)) @ Euler((dg(-17), 0, dg(-26))).to_matrix().to_4x4()
    for i in range(5):
        M.met("Wood", planche(rng, 7.9 - (0.9 if i == 1 else 0.1 * i), 1.02, 0.36, 0.06).va(va @ Matrix.Translation((-2.1 + i * 1.06, 0, 4.0)) @ Matrix.Rotation(math.pi / 2, 4, "X") @ Matrix.Rotation(math.pi / 2, 4, "Z")))
    for zb in (1.8, 5.9):
        M.met("Trim", boite((5.0, 0.16, 0.5), 0.05).va(va @ Matrix.Translation((0, -0.26, zb))))
    M.colm(va @ Matrix.Translation((0, 0, 4)), (5.3, 0.7, 8))
    # sol du rez-de-chaussée
    dallage(M, ("RockB", "Stone"), lambda x, y: math.hypot(x, y) < RI + 0.6, -RI - 1, -RI - 1, RI + 1, RI + 1, 0.22, rng, (2.6, 4.4), 0.5, 0.14)
    M.zone(lambda x, y: math.hypot(x, y) < RI + 0.6, -15, -15, 15, 15, 0.2, 1.0, 2.0)
    # meurtrières
    for b, zb in baies:
        a = dg(b)
        for s in (-1, 1):
            M.met("Stone", bloc(rng, EP + 1.3, 1.5, 6.4, 0, 0.05).place(((RO - 1.55) * math.cos(a) - s * 1.6 * math.sin(a), (RO - 1.55) * math.sin(a) + s * 1.6 * math.cos(a), zb), a))
        for dz in (-3.0, 3.0):
            M.met("Stone", bloc(rng, EP + 1.4, 4.4, 1.2, 0, 0.05).place(((RO - 1.5) * math.cos(a), (RO - 1.5) * math.sin(a), zb + dz), a))
    # corbeaux et parapet crénelé, du côté resté debout ; la guette occupe l'angle 270
    debout = lambda a: HT(a % 360) > 57.4 and ecart(a, 270) > 17  # noqa: E731
    for i in range(34):
        a = 360 * i / 34
        if all(debout(a + d) for d in (-4, 0, 4)):
            for j in range(3):
                M.met("Stone", bloc(rng, 1.0 + 0.75 * j, 1.2, 0.95, 0, 0.05).place(((RO - 0.2 + 0.36 * j) * math.cos(dg(a)), (RO - 0.2 + 0.36 * j) * math.sin(dg(a)), 55.6 + j * 0.98), dg(a)))
    RP = RO + 1.5
    fpz = rond((0, 0), RP, dg(-90), dg(270))
    HC = lambda a: 0.0 if 113 < a < 249 or ecart(a, 270) < 15.5 else 67.4 - 5.5 * max(0, 1 - min(abs(a - 113), abs(a - 249)) / 8)  # noqa: E731
    merlon = lambda s: (s % 9.7) < 6.2  # noqa: E731

    def cren(s, z):
        a = math.degrees((s / RP - math.pi / 2) % TAU)
        return z < HC(a) and (z < 63.6 or merlon(s))
    mur(M, fpz, 67.5, 2.0, cren, pierres=("Stone", "Stone", "RockB"), rang=(1.8, 2.3), long_=(2.4, 4.4), z0=58.2, ferme=True)
    for i in range(24):          # collisions du parapet : appui continu, puis merlons
        s0, s1 = fpz.L * i / 24, fpz.L * (i + 1) / 24
        a = math.degrees(((s0 + s1) / 2 / RP - math.pi / 2) % TAU)
        if HC(a) > 60:
            col_mur(M, fpz, 2.0, s0, s1, 58.2, min(HC(a), 63.7), 1, dehors=0.2)
    for k in range(13):
        s0, s1 = 9.7 * k, min(9.7 * k + 6.2, fpz.L)
        a = math.degrees(((s0 + s1) / 2 / RP - math.pi / 2) % TAU)
        if HC(a) > 66 and s1 - s0 > 1:
            col_mur(M, fpz, 2.0, s0, s1, 63.6, 67.3, 1, dehors=0.2)
    # escalier : dalles encastrées dans le mur, noyau vide
    A0, TOT, N = -50, 464, 58
    larg = 5.2
    for i in range(N):
        a, z = dg(A0 + TOT * (i + 0.5) / N), ZP * (i + 1) / N
        m = pave(rng, larg + 0.9, 2.05, 0.95, 0.12, 0.05).place((RI - larg / 2 + 0.45, 0, z - 0.48), 0).va(Matrix.Rotation(a, 4, "Z"))
        M.met("Stone" if i % 5 else "RockB", m)
        if i % 2 == 0:
            M.met("RockB", bloc(rng, 2.4, 1.0, 1.0, 0, 0.08).place((RI - 0.9, 0, z - 1.4)).va(Matrix.Rotation(a, 4, "Z")))
    nr = 24
    for i in range(nr):
        a0, a1 = dg(A0 + TOT * i / nr), dg(A0 + TOT * (i + 1) / nr)
        z0, z1 = ZP * i / nr, ZP * (i + 1) / nr
        r = RI - larg / 2
        p, q = Vector((r * math.cos(a0), r * math.sin(a0), z0 + 0.35)), Vector((r * math.cos(a1), r * math.sin(a1), z1 + 0.35))
        d = (q - p).normalized() * 0.5
        M.rampe(p - d, q + d, larg, 1.7)
    # rampe de corde le long du vide
    for i in range(0, N, 4):
        a, z = dg(A0 + TOT * (i + 0.5) / N), ZP * (i + 1) / N
        r = RI - larg + 0.35
        if z < 57:
            M.met("Trim", tube([(r * math.cos(a), r * math.sin(a), z - 0.3), (r * math.cos(a), r * math.sin(a), z + 3.1)], 0.11, 5))
            a2, z2 = dg(A0 + TOT * (i + 4.5) / N), ZP * (i + 5) / N
            if z2 < 57:
                M.met("Accent", tube(pend((r * math.cos(a), r * math.sin(a), z + 2.9), (r * math.cos(a2), r * math.sin(a2), z2 + 2.9), 0.5, 5), 0.10, 4))
    # demi-étage de garde à 28 : poutres, planches, paillasse, caisse
    zm = 28.2
    rm = RI - larg + 0.3
    for y in (-6.5, -1.5, 3.5):
        x0 = -math.sqrt(max(0, (RI + 1) ** 2 - y * y))
        M.met("Wood", poutre((x0, y, zm - 1.0), (rng.uniform(0.5, 2.4), y, zm - 1.0 - rng.uniform(0, .3)), 1.0, 1.2))
    for i in range(14):
        y = -7.6 + i * 1.12
        x0, x1 = -math.sqrt(max(0.01, rm * rm - y * y)), 0.4 + rng.uniform(-1.4, 1.2)
        if x1 - x0 > 1:
            M.met("Wood", planche(rng, x1 - x0, 1.05, 0.3).place(((x0 + x1) / 2, y, zm - 0.22), rng.uniform(-.02, .02)))
    M.zone(lambda x, y: math.hypot(x, y) < rm + 0.2 and x < 0.5 and -8 < y < 7.6, -10, -9, 2, 9, zm, 0.8)
    M.solide("Accent", boite((5.6, 2.6, 0.5), 0.2).bruite(0.12, 1.5, 4).place((-4.2, -4.6, zm + 0.3), 0.15))
    M.met("Accent", boite((1.4, 2.2, 0.5), 0.2).place((-6.2, -4.9, zm + 0.75), 0.15))
    caisse(M, (-2.2, 3.6, zm), rng, (2.4, 1.8, 1.6), 0.3)
    M.col((-2.2, 3.6, zm + 0.85), (2.6, 2.0, 1.7), 0.3)

    # plateforme : dalles, poutres dessous, trémie de l'escalier
    def sol_haut(x, y):
        a, r = math.degrees(math.atan2(y, x)) % 360, math.hypot(x, y)
        if r > RI + 1.0 or (r > RI - larg - 0.2 and (a > 322 or a < 56)):
            return False
        return not (a > 118 and a < 252 and r > 5 + 5 * abs(math.sin(a * 0.13)) + 1.6 * math.sin(a * 0.9))
    for i in range(6):
        y = -11 + i * 4.4
        x = math.sqrt(max(0, (RI + 0.8) ** 2 - y * y))
        a, b = (max(-x, -9 + rng.uniform(-2, 2)), y, ZP - 1.25), (x if abs(y) > 7 else 8.6, y, ZP - 1.25)
        M.solide("Wood", poutre(a, b, 1.0, 1.3))
    dallage(M, ("Stone", "Stone", "RockB"), sol_haut, -RI - 1, -RI - 1, RI + 1, RI + 1, ZP, rng, (2.4, 4.2), 0.6, ferme=True)
    M.zone(sol_haut, -15, -15, 15, 15, ZP, 0.8, 1.5)
    # garde-corps de fortune du côté effondré
    G = [(-9.5, 9.6), (-7.2, 4.6), (-6.4, -1.6), (-6.6, -7.4), (-4.6, -11.4)]
    for x, y in G:
        M.met("Wood", rondin(rng, (x, y, ZP - 0.8), (x + rng.uniform(-.2, .2), y, ZP + 3.6), 0.26, 0.2, 6, 3))
    for a, b in zip(G, G[1:]):
        for z in (ZP + 1.7, ZP + 3.1):
            M.met("Wood", rondin(rng, (*a, z + rng.uniform(-.2, .2)), (*b, z + rng.uniform(-.2, .2)), 0.17, 0.14, 5, 3))
        c = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
        M.col((*c, ZP + 1.7), (math.dist(a, b), 0.6, 3.6), math.atan2(b[1] - a[1], b[0] - a[0]))
    # banc tourné vers le nord (Auréval), table d'orientation, corbeille à feu
    M.solide("Stone", bloc(rng, 6.4, 1.7, 0.5, 0.14).place((0.5, 6.4, ZP + 1.75), 0.05), bloc(rng, 1.0, 1.3, 1.6, 0.14).place((-1.6, 6.4, ZP + 0.8)), bloc(rng, 1.0, 1.3, 1.6, 0.14).place((2.6, 6.5, ZP + 0.8)))
    M.met("Stone", tour([(1.5, 0), (1.2, 0.3), (0.9, 0.8), (0.85, 2.4), (1.2, 2.8), (2.1, 3.0), (2.15, 3.35), (1.95, 3.4), (0.01, 3.35)], 12).place((0.5, 12.6, ZP)))
    M.col((0.5, 12.6, ZP + 1.4), (1.9, 1.9, 2.8))
    M.col((0.5, 12.6, ZP + 3.1), (3.7, 3.7, 0.7))
    for i in range(8):
        a = TAU * i / 8
        M.met("Trim", poutre((0.5 + 0.4 * math.cos(a), 12.6 + 0.4 * math.sin(a), ZP + 3.4), (0.5 + 1.7 * math.cos(a), 12.6 + 1.7 * math.sin(a), ZP + 3.4), 0.12, 0.1, 0))
    c = (5.4, 1.6, ZP)
    for i in range(3):
        a = TAU * i / 3
        M.met("Trim", tube([(c[0] + 1.5 * math.cos(a), c[1] + 1.5 * math.sin(a), ZP), (c[0] + 0.5 * math.cos(a), c[1] + 0.5 * math.sin(a), ZP + 2.6), (c[0] + 1.6 * math.cos(a), c[1] + 1.6 * math.sin(a), ZP + 5.2)], 0.14, 5))
    for z, r in ((3.4, 0.9), (4.4, 1.35), (5.2, 1.7)):
        M.met("Trim", tube([(c[0] + r * math.cos(a), c[1] + r * math.sin(a), ZP + z) for a in np.linspace(0, TAU, 15)], 0.13, 5, False))
    for i in range(7):
        a = rng.uniform(0, 6)
        M.met("Wood", rondin(rng, (c[0] + math.cos(a), c[1] + math.sin(a), ZP + 3.5), (c[0] - math.cos(a) * 1.1, c[1] - math.sin(a) * 1.1, ZP + rng.uniform(4.6, 5.6)), 0.24, 0.2, 5, 2))
    M.col((c[0], c[1], ZP + 1.4), (1.9, 1.9, 2.8))
    M.col((c[0], c[1], ZP + 4.1), (2.9, 2.9, 2.4))
    guette(M, rng, RO, ZP)
    # hampe et drapeau passé
    M.solide("Wood", rondin(rng, (-4.0, 15.4, ZP - 0.5), (-4.2, 15.6, ZP + 25), 0.36, 0.2, 7, 4))
    drapeau(M, "Accent", (-4.1, 15.6, ZP + 24.6), 11, 6.5, rng, dg(200), 1.0)
    # contreforts, éboulis au pied du côté effondré, lierre
    for a in (150, 215, 20):
        q = dg(a)
        for j in range(5):
            M.solide("Stone" if j % 2 else "RockB", bloc(rng, 6.4 - j * 0.9, 4.4 - 0.25 * j, 3.6 + (2.5 if j == 0 else 0), 0.3, 0.12).place(((RO + 1.6 - 0.25 * j) * math.cos(q), (RO + 1.6 - 0.25 * j) * math.sin(q), 1.8 + 3.5 * j - (1.25 if j == 0 else 0)), q))
    eboulis_solide(M, ("Stone", "RockB"), (-25, 2), 14, 52, rng, (1.2, 3.8), -0.4)
    eboulis_solide(M, ("Stone", "RockB"), (-5, 1), 5, 12, rng, (0.7, 1.7), 0.1)
    b = Maille(np.zeros((0, 3)), []).plus(M.piece("Stone")).bvh()
    for a0, a1, h, n in ((302, 326, 34, 3), (246, 258, 20, 2)):
        grimpe(M, "Foliage_A", b, [((RO + 3) * math.cos(dg(q)), (RO + 3) * math.sin(dg(q)), 0.2) for q in (a0, a1)], h, rng, n + 2, dense=6)
    mousse(M, ("Stone", "RockB"), 0.75, 0.36, 5, 0.06, 1300)
    # collisions du fût : 20 pans, porte libre, pied évasé
    fm = rond((0, 0), RO, dg(-90), dg(270))
    for i in range(20):
        s0, s1 = fm.L * (i - 0.5) / 20, fm.L * (i + 0.5) / 20
        a = (-90 + 360 * i / 20) % 360
        haut = lambda s: HT(math.degrees((s / RO - math.pi / 2) % TAU))  # noqa: E731
        if i == 0:
            col_mur(M, fm, EP + 0.4, -3.15, 3.15, 9.5, 59, 1, dehors=0.2)
            continue
        if i in (1, 19):
            s0, s1 = (3.15, s1) if i == 1 else (s0, fm.L - 3.15)
        col_mur(M, fm, EP + 0.4, s0, s1, FO, haut, 1, dehors=0.25)
        for z0, z1, e in ((FO, 3.4, 2.3), (3.4, 8.4, 1.0)):
            col_mur(M, fm, 0, s0, s1, z0, z1, 1, dehors=e)
    M.points.update(depart=[0, -30, 0], porte=[0, -RO - 1, 0], acces_demi_etage=[-3, -1, zm], acces_plateforme=[0, 2, ZP], acces_guette=[0, -16, ZP], acces_banc=[0.5, 9.0, ZP], feu=[c[0], c[1], ZP + 4.4],
                    drapeau=[-4.1, 15.6, ZP + 24.6])
    M.info["portes"] = [dict(nom="entree", position=[0, -RO, 0], largeur=6.2, hauteur=9.4, vantail=None, note="embrasure libre, vieux vantail posé contre le mur")]
    M.info["visitable"] = True
    plafonner(M, 8200)
    M.info["niveau_sol"] = round(M.poser_au_sol(), 2)
    for p in M.info["portes"]:
        p["position"][2] = M.info["niveau_sol"]
    return M


def guette(M, rng, RO, ZP):
    """Petite guette ronde en encorbellement au-dessus de la porte : chambre ouverte sur la plateforme, toit d'ardoise crevé."""
    cx, cy, R, ep, Z0, Z1 = 0.0, -RO + 0.7, 5.9, 1.4, 52.0, 82.0
    # encorbellement : assises qui sortent du mur, une par une
    for j in range(6):
        r, z = 2.0 + 0.8 * j, 43.6 + 1.42 * j
        n = 6 + 2 * j
        for i in range(n):
            a = -math.pi * (i + 0.5) / n
            M.met("Stone" if (i + j) % 4 else "RockB", bloc(rng, 2.6, math.pi * r / n + 0.25, 1.36, 0, 0.08).place((cx + (r - 1.0) * math.cos(a), cy + (r - 1.0) * math.sin(a), z), a))
    M.met("RockB", tour([(1.2, 43.4), (2.0, 45), (5.0, 51.6), (R - 0.3, 52.4), (0.01, 52.5)], 16).place((cx, cy, 0)))
    f = rond((cx, cy), R, dg(90), dg(450))
    jours = [(180, 67.5, 0.95, 2.4), (90, 67.5, 0.95, 2.4), (270, 67.5, 0.95, 2.4), (180, 76.5, 1.3, 2.0), (60, 76.5, 1.3, 2.0), (300, 76.5, 1.3, 2.0)]

    def garde(s, z):
        d = math.degrees(s / R) % 360      # 0 = côté plateforme (+Y)
        e = abs((d + 180) % 360 - 180) * dg(1) * R
        if e < 2.35 and ZP - 0.5 < z < 68.4:
            return False
        if z > 80 - 9 * float(bosse(d, 118, 34)) * 1.0:
            return False
        return not any(abs((d - a + 180) % 360 - 180) * dg(1) * R < l and abs(z - zc) < h for a, zc, l, h in jours)
    mur(M, f, Z1 - 2, ep, garde, pierres=("Stone", "Stone", "RockB"), rang=(1.6, 2.2), long_=(2.0, 3.6), z0=Z0, faces=(1,), ferme=True, saillie=(0.05, 0.35), pas=1.0)
    for s in (-1, 1):            # piédroits et linteau de l'entrée
        for j in range(5):
            M.met("Stone", bloc(rng, 1.0, ep + 0.6, 1.62, 0.14, 0.05).place((cx + s * 2.75, cy + R - 0.95, ZP + 0.85 + 1.66 * j)))
    M.solide("Stone", bloc(rng, 7.4, ep + 0.9, 1.3, 0.18, 0.05).place((cx, cy + R - 0.85, ZP + 9.1)))
    M.met("Stone", tour([(0.01, -0.9), (R - 0.6, -0.9), (R - 0.6, 0), (0.01, 0)], 18).place((cx, cy, ZP - 0.06)))
    M.zone(lambda x, y: math.hypot(x - cx, y - cy) < R - 0.4, cx - 6, cy - 6, cx + 6, cy + 6, ZP - 0.06, 0.9)
    for i in range(16):          # corniche
        a = TAU * (i + 0.5) / 16
        if abs(math.degrees(a) - 208) > 40:
            M.met("Stone", pave(rng, 1.9, 2.55, 0.9, 0.18, 0.06).place((cx + (R + 0.1) * math.cos(a), cy + (R + 0.1) * math.sin(a), 80.3), a))
    # dedans : tablette sous la fenêtre, tabouret
    M.solide("Wood", planche(rng, 4.6, 1.5, 0.3, 0.06).place((cx + 0.2, cy - R + 2.3, ZP + 3.1), 0.03))
    for s in (-1, 1):
        M.met("Wood", poutre((cx + s * 1.8, cy - R + 1.4, ZP + 1.6), (cx + s * 1.8, cy - R + 2.7, ZP + 3.0), 0.3))
    M.solide("Wood", tour([(0.8, 1.4), (0.85, 1.5), (0.82, 1.75), (0.01, 1.75)], 9).place((cx - 1.9, cy + 0.8, ZP)))
    for i in range(3):
        a = TAU * i / 3
        M.met("Wood", poutre((cx - 1.9 + 0.75 * math.cos(a), cy + 0.8 + 0.75 * math.sin(a), ZP), (cx - 1.9 + 0.45 * math.cos(a), cy + 0.8 + 0.45 * math.sin(a), ZP + 1.45), 0.2, 0.2, 0))
    # toit en poivrière, crevé à l'ouest : voliges, chevrons, ardoises
    RT, ZT, ZS = R + 1.7, 80.0, 106.0
    pr = lambda t: (RT * (1 - t) ** 0.92, ZT + (ZS - ZT) * t - 1.6 * math.sin(math.pi * t))  # noqa: E731
    pente = math.hypot(RT, ZS - ZT)

    def perce(a, t):
        d = (math.degrees(a) - 205 + 180) % 360 - 180
        return (d / 48) ** 2 + ((t - 0.3) / 0.36) ** 2 < 1 + 0.35 * float(bruit([[a * 6, t * 9, 0]], 1.3, 5)[0])
    nu, nv = 30, 12
    P = np.empty((nv + 1, nu + 1, 3))
    ma = np.zeros((nv, nu), bool)
    for j in range(nv + 1):
        for i in range(nu + 1):
            r, z = pr(j / nv * 0.985)
            a = TAU * i / nu
            P[j, i] = (cx + (r - 0.12) * math.cos(a), cy + (r - 0.12) * math.sin(a), z - 0.1)
            if i < nu and j < nv:
                ma[j, i] = perce(TAU * (i + 0.5) / nu, (j + 0.5) / nv)
    M.met("Wood", coque(P, 0.25, ma))
    for i in range(12):
        a = TAU * i / 12
        Q = [pr(t) for t in (0.02, 0.35, 0.68, 0.97)]
        Q = [(cx + (r - 0.62) * math.cos(a), cy + (r - 0.62) * math.sin(a), z - 0.35) for r, z in Q]
        for p, q in zip(Q, Q[1:]):
            M.met("Wood", poutre(p, q, 0.38, 0.55, 0))
    M.lointain["Roof"] = tour([(pr(t)[0] + 0.25, pr(t)[1]) for t in (0, 0.25, 0.5, 0.75)] + [(0.01, ZS)], 10).place((cx, cy, 0))
    nr = 17
    for j in range(nr):
        t0, t1 = j / nr - 0.012, min(0.995, (j + 1.45) / nr)
        (r0, z0), (r1, z1) = pr(max(0, t0)), pr(t1)
        if j == 0:
            r0, z0 = r0 + 0.45, z0 - 0.9
        n = max(5, round(TAU * r0 / 1.5))
        dec = rng.uniform(0, 1)
        for i in range(n):
            a0, a1 = TAU * (i + dec) / n, TAU * (i + 1 + dec) / n
            if perce((a0 + a1) / 2 % TAU, (j + 0.5) / nr) or rng.random() < 0.035:
                continue
            g, k = 0.02 / max(0.6, r0), rng.uniform(-0.25, 0.25)
            V = []
            for e0, e1 in ((0.05, 0.02), (0.30, 0.10)):
                for a, r, z, e in ((a0 + g, r0, z0 + k, e0), (a1 - g, r0, z0 + k, e0), (a1 - g, r1, z1, e1), (a0 + g, r1, z1, e1)):
                    V.append((cx + (r + e) * math.cos(a), cy + (r + e) * math.sin(a), z + e * 0.3))
            M.met("Roof", orienter(Maille(V, [(3, 2, 1, 0), (4, 5, 6, 7)] + [(q, (q + 1) % 4, (q + 1) % 4 + 4, q + 4) for q in range(4)])))
    M.met("Trim", tour([(0.6, -1.4), (0.75, -0.6), (0.3, 0.1), (0.2, 0.6), (0.5, 1.0), (0.55, 1.4), (0.2, 1.8), (0.13, 2.2), (0.11, 6.4), (0.01, 6.8)], 8).place((cx, cy, ZS)))
    gi = Matrix.Translation((cx, cy, ZS + 5.2)) @ Matrix.Rotation(dg(28), 4, "Z")
    M.met("Trim", boite((5.2, 0.16, 0.2)).va(gi), Maille([(2.4, y, z) for y in (-.1, .1) for z in (-.8, .8)] + [(4.0, 0, 0)], [(0, 1, 3, 2), (0, 4, 1), (1, 4, 3), (3, 4, 2), (2, 4, 0)]).va(gi))
    M.met("Trim", orienter(Maille([(x, y, z) for y in (-.1, .1) for x, z in ((-3.8, -.9), (-1.6, -.35), (-1.6, .35), (-3.8, .9))], [(0, 1, 2, 3), (7, 6, 5, 4)] + [(q, q + 4, (q + 1) % 4 + 4, (q + 1) % 4) for q in range(4)])).va(gi))
    # longue bannière passée, pendue sous la fenêtre de la guette
    def pli(u, v):
        a = dg(270 + (u - 0.5) * 48)
        r = R + 0.75 + 0.28 * math.sin(u * 14 + v * 2) + 0.5 * v * v
        return (cx + r * math.cos(a), cy + r * math.sin(a), 63.4 - 19 * v - 0.5 * math.sin(u * math.pi))
    etoffe(M, "Accent", pli, 5, 19, rng, 0.12, 12, 18, 0.4)
    M.met("Trim", tube([(cx + (R + 0.8) * math.cos(dg(a)), cy + (R + 0.8) * math.sin(dg(a)), 63.5) for a in np.linspace(242, 298, 8)], 0.16, 6))
    # collisions : pans autour de l'entrée, encorbellement, toit
    n = 10
    for i in range(1, n):
        s0, s1 = f.L * (i - 0.5) / n, f.L * (i + 0.5) / n
        s0, s1 = max(s0, 2.35), min(s1, f.L - 2.35)
        d = 360 * i / n
        col_mur(M, f, ep + 0.1, s0, s1, 52, 79.6 - 9 * float(bosse(d, 118, 34)), 1, dehors=0.15)
    for z0, z1, r in ((44, 47.5, 2.6), (47.5, 52, 4.6)):
        M.col((cx, cy - r / 2, (z0 + z1) / 2), (r * 1.6, r, z1 - z0))
    for j in range(3):
        r, z = pr(j / 3 + 0.16)
        h = (ZS - ZT) / 3
        for k in range(8):
            a = TAU * k / 8
            if not perce(a, j / 3 + 0.16) and r > 1.8:
                M.col((cx + (r - 0.4) * math.cos(a), cy + (r - 0.4) * math.sin(a), z), (0.9, 2 * r * math.tan(math.pi / 8) * 0.92, h), a, 0, -math.atan2(RT, ZS - ZT))
        if r <= 1.8:
            M.col((cx, cy, z), (r * 1.6, r * 1.6, h))


# ------------------------------------------------------------------ Ferme brûlée

def ferme_brulee():
    NOIR = ((62, 54, 50), "Wood", "bois")
    M = Modele("ferme_brulee", mats("Stone", "Trim", "Foliage_A", "Glow", Wood=NOIR, RockB=((104, 95, 87), "Limestone", "pierre_lisse"),
                                    Accent=((170, 128, 84), "Wood", "bois"), Cloth=((236, 226, 204), "SmoothPlastic", None)), 30)
    rng = M.rng
    L, W, EP = 44.0, 24.0, 2.0       # maison selon X, façade vers -Y
    x0, x1, y0, y1 = -L / 2, L / 2, -W / 2, W / 2
    # quatre murs ruinés ; le pignon est (cheminée) tient encore
    av = crete(rng, L, [(0, 13), (6, 11), (12, 9.5), (20, 10.5), (23.5, 11.5), (27, 6), (33, 3.2), (38, 7.5), (44, 15)], 1.1, 1)
    ar = crete(rng, L, [(0, 15), (8, 12), (16, 11), (26, 5), (32, 3), (38, 8), (44, 12)], 1.1, 2)
    oe = crete(rng, W, [(0, 12), (7, 10), (12, 13), (18, 8), (24, 13)], 1.0, 3)
    es = lambda s: min(13 + 1.05 * min(s, W - s) , 25.4) + 0.5 * math.sin(s * 3)  # noqa: E731
    porte, FO = 20.5, -2.0
    b_av = [(porte, 3.0, FO, 9.0), (9, 1.7, 3.6, 8), (37, 1.7, 3.6, 8)]
    b_ar = [(30, 1.7, 3.6, 8)]
    b_oe = [(12, 2.9, FO, 9.0)]
    crete_ar = lambda s: ar(L - s)  # noqa: E731

    def garde(h, baies):
        return lambda s, z: z < h(s) and not any(abs(s - c) < w and b < z < q for c, w, b, q in baies)

    def suie(baies, foyer):
        """Pierres noircies au-dessus des baies et du côté où le feu a pris."""
        def choix(s, z):
            k = max([0.0] + [float(lisse(6.5, 0, z - q) * lisse(4.5, 1, abs(s - c))) for c, w, b, q in baies if z > q - 3])
            k = max(k, float(lisse(16, 2, abs(s - foyer))) * 0.85)
            return ("RockB",) if rng.random() < k else ("Stone", "Stone", "Stone", "RockB")
        return choix
    for f_, H, h, ba, foyer in ((droit((x0, y0), (x1, y0)), 17, av, b_av, 31), (droit((x1, y1), (x0, y1)), 17, crete_ar, b_ar, 13), (droit((x0, y1), (x0, y0)), 16, oe, b_oe, 12), (droit((x1, y0), (x1, y1)), 26, es, (), 40)):
        mur(M, f_, H, EP, garde(h, ba), rang=(1.5, 2.2), long_=(2.4, 5.2), z0=FO, pierres=suie(ba, foyer), reste=0.25,
            coupes=[c + k * w for c, w, _, _ in ba for k in (-1, 1)], coupes_z=sorted({q for x in ba for q in x[2:] if q > 0}))
        col_ruine(M, f_, EP, h, FO, ba)
    for q, l, w in (((x0 + porte, y0 + 0.9), 6.6, 3.6), ((x0 + 0.9, 0), 3.4, 6.2)):      # seuils
        M.solide("Stone", pave(rng, l, w, 1.0, 0.15).place((*q, -0.28)))
    # appuis de fenêtre
    for x, y in ((x0 + 9, y0), (x0 + 37, y0), (x1 - 30, y1)):
        M.met("Stone", pave(rng, 4.4, 2.7, 0.6, 0.12).place((x, y + (1 if y < 0 else -1) * 0.95, 3.5)))
    # cheminée : foyer, manteau, conduit
    cx = x1 - EP - 1.8
    for s in (-1, 1):
        for j in range(4):
            M.solide("Stone", bloc(rng, 3.8, 1.8, 1.7, 0.2, 0.07).place((cx, s * 3.8, 0.85 + 1.7 * j)))
    M.solide("Stone", bloc(rng, 4.4, 10.4, 1.3, 0.25, 0.08).place((cx - 0.2, 0, 7.5)))
    for j in range(11):
        k = 1 - 0.035 * j
        M.solide("Stone" if j % 3 else "RockB", bloc(rng, 3.7 * k, 7.6 * k, 2.1, 0.2, 0.12).place((cx + 0.3, 0, 9.2 + 2.05 * j)))
    M.solide("Stone", bloc(rng, 5.0, 6.8, 0.8, 0.2, 0.1).place((cx + 0.3, 0, 31.0)), bloc(rng, 3.4, 2.2, 1.2, 0.2, 0.1).place((cx + 0.3, -1.8, 31.9)))
    M.met("Trim", tube([(cx - 0.6, -2.7, 5.2), (cx - 0.6, 2.7, 5.2)], 0.1, 5), tube([(cx - 0.6, 0.4, 5.2), (cx - 0.6, 0.4, 3.6)], 0.07, 4))
    M.met("Trim", tour([(0.01, 0), (0.9, 0.05), (1.15, 0.6), (1.1, 1.3), (1.2, 1.4), (1.0, 1.35), (1.0, 0.6), (0.01, 0.3)], 12).place((cx - 0.6, 0.4, 2.3)))
    # linteau et montants de la porte. Le montant de droite n'a pas brûlé : entailles de taille d'un enfant
    f = droit((x0, y0), (x1, y0))
    M.solide("Wood", poutre(f(porte - 4.4, -EP / 2, 9.7), f(porte + 4.4, -EP / 2, 9.6), 1.9, 1.2, 0.15))
    M.solide("Wood", boite((0.6, 1.7, 9.0), 0.1).place((x0 + porte + 2.75, y0 + EP / 2, 4.5)))
    # charpente calcinée : fermes, pannes tombées, chevrons
    ZT, ZF = 13.4, 25.5
    for x, ent in ((x1 - 9, True), (x1 - 20, False)):
        M.solide("Wood", poutre((x, y0 + 1, ZT), (x, y1 - 1, ZT if ent else 9.2), 1.1, 1.3))
        if ent:
            for s in (-1, 1):
                M.solide("Wood", poutre((x, s * (W / 2 - 0.6), ZT), (x, 0, ZF), 0.9, 1.1), poutre((x, s * 4.5, ZT + 0.4), (x, s * 5.2, ZT + 6), 0.6, 0.6))
            M.met("Wood", poutre((x, 0, ZT), (x, 0, ZF + 0.4), 0.9, 0.9))
    M.solide("Wood", poutre((x1 - 1, 0, ZF), (x1 - 15.5, 0, ZF - 0.9), 0.9, 1.1))
    for s in (-1, 1):
        for t in (0.35, 0.7):
            M.solide("Wood", poutre((x1 - 1, s * (W / 2) * (1 - t), ZT + (ZF - ZT) * t), (x1 - 10.5 - rng.uniform(0, 5), s * (W / 2) * (1 - t), ZT + (ZF - ZT) * t - 0.3), 0.6, 0.7))
        for i in range(9):
            x = x1 - 1.5 - i * 1.7
            k = max(0.25, 1 - (i / 9) ** 1.5 * rng.uniform(0.6, 1.1)) if i > 3 else 1.0
            a, b = Vector((x, s * (W / 2 + 1.4), ZT - 1.2)), Vector((x, 0, ZF + 0.5))
            M.met("Wood", poutre(a, a.lerp(b, k), 0.38, 0.5, 0.06))
    for s in (-1, 1):                # un pan de chevrons serrés = une seule boîte inclinée
        a, b = Vector((x1 - 5.2, s * (W / 2 + 1.4), ZT - 1.2)), Vector((x1 - 5.2, 0, ZF + 0.5))
        M.rampe(a + Vector((0, 0, 0.2)), b, 7.6, 0.6)
    for a, b in (((-19, -9, 0.5), (-6, 6, 11.5)), ((-13, 9, 0.4), (-2, -5, 1.0)), ((2, 9.5, 6.4), (9, -2, 0.6)), ((-17, 3, 0.5), (-9, -6, 0.9)), ((-8, 10, 11), (-1, 2, 0.5))):
        M.solide("Wood", poutre(a, b, 0.95, 1.1))
    # sol : dalles sous la cendre, gravats
    dallage(M, ("RockB", "Stone"), lambda x, y: rng.random() > 0.3, x0 + EP, y0 + EP, x1 - EP, y1 - EP, 0.22, rng, (2.6, 4.2), 0.4)
    n = 26                         # nappe de cendre, plus haute contre les murs, percée par les dalles
    X, Y = np.meshgrid(np.linspace(x0 + EP - 0.3, x1 - EP + 0.3, n), np.linspace(y0 + EP - 0.3, y1 - EP + 0.3, 16))
    b_ = bruit(np.stack([X.ravel(), Y.ravel(), 0 * X.ravel()], 1), 7.0, 4).reshape(X.shape)
    bord = np.clip(1 - np.minimum(X - x0 - EP, np.minimum(x1 - EP - X, np.minimum(Y - y0 - EP, y1 - EP - Y))) / 3.5, 0, 1)
    pres = np.minimum(np.hypot(X - (x0 + porte), (Y - y0) * 0.7), np.hypot((X - x0) * 0.7, Y))
    M.met("RockB", coque(np.stack([X, Y, 0.12 + 0.2 * b_ + 0.75 * bord ** 2 * lisse(4, 8, pres)], 2), 0.5))
    M.col((0, 0, -0.4), (L - 2 * EP, W - 2 * EP, 1.2))
    eboulis_solide(M, ("Stone", "RockB"), (8, -13), 6, 22, rng, (0.7, 1.9), mini=1.8)
    eboulis_solide(M, ("Stone", "RockB"), (6, 12.5), 6, 18, rng, (0.7, 1.9), mini=1.8)
    # intérieur : table brûlée, deux bancs dont un renversé, lit de fer, coffre
    M.solide("Wood", *(planche(rng, 7.6 - (i == 2) * 3, 1.1, 0.35).place((9 - (i == 2) * 1.4, -1.1 + i * 1.12, 3.0), 0.03) for i in range(3)))
    for x, y in ((5.8, -1), (12.2, -1), (5.8, 1.1), (12.2, 1.1)):
        M.met("Wood", poutre((x, y, 0), (x, y, 2.9), 0.45))
    banc(M, (6.4, -3.4), (11.8, -3.2), rng)
    M.col((9.1, -3.3, 0.95), (5.4, 1.5, 1.8))
    M.solide("Wood", planche(rng, 5.4, 1.2, 0.3).place((9, 4.0, 0.7), 0.3, 1.35))
    for y in (6.2, 9.0):
        M.met("Trim", tube([(-19.5, y, 0.2), (-19.5, y, 3.2), (-19.5, y + 0.0, 3.4)], 0.13, 5), tube([(-12.8, y, 0.2), (-12.8, y, 2.2)], 0.13, 5))
    for z, x in ((3.2, -19.5), (2.1, -12.8), (1.2, -19.5), (1.2, -12.8)):
        M.met("Trim", tube([(x, 6.2, z), (x, 7.6, z + (0.7 if z > 3 else 0)), (x, 9.0, z)], 0.11, 5))
    for i in range(6):
        M.met("Trim", tube([(-19.5, 6.4 + i * 0.48, 1.2), (-16, 6.4 + i * 0.48, 1.0 - 0.1 * (i % 2)), (-12.8, 6.4 + i * 0.48, 1.2)], 0.05, 4))
    # appentis : la petite forge
    fx, fy = x0 - 9.5, -1.0
    fa, ha = droit((x0 - 17, y1 - 3), (x0 - 17, y0 + 3)), lambda s: 6.8 - 3.4 * lisse(9, 16, s) + 0.5 * math.sin(s * 2)
    mur(M, fa, 8, 1.6, lambda s, z: z < ha(s), rang=(1.4, 1.9), long_=(2, 4), z0=FO, reste=0.2)
    col_ruine(M, fa, 1.6, ha, FO)
    for x, y in ((x0 - 16, y0 + 2.4), (x0 - 1.2, y0 + 1.2), (x0 - 8.6, y0 + 1.6)):
        M.solide("Wood", poutre((x, y, 0), (x + rng.uniform(-.3, .3), y, 9.6 + rng.uniform(-3, .4)), 0.8))
    M.solide("Wood", poutre((x0 - 17, y0 + 2.2, 9.4), (x0 - 7, y0 + 1.6, 9.2), 0.8, 0.9), poutre((x0 - 16.4, y0 + 2, 9.6), (x0 - 1, y1 - 5, 0.9), 0.6, 0.7))
    # foyer de forge en pierre, hotte à demi tombée, soufflet, enclume, bac de trempe
    for i in range(3):
        M.solide("Stone" if i % 2 else "RockB", bloc(rng, 6.0, 4.6, 1.05, 0.2, 0.1).place((fx - 1.5, 6.2, 0.52 + 1.03 * i)))
    for dx, dy, l, w in ((0, 1.9, 6.2, 0.9), (-2.7, 0, 0.9, 4.6), (2.7, 0, 0.9, 4.6)):
        M.solide("Stone", bloc(rng, l, w, 0.8, 0.15, 0.06).place((fx - 1.5 + dx, 6.2 + dy, 3.45)))
    for i in range(16):
        M.met("RockB", roche(rng, rng.uniform(0.25, 0.5), 0.8, 1).place((fx - 1.5 + rng.uniform(-2, 2), 6 + rng.uniform(-1.4, 1.2), 3.2)))
    for j in range(5):
        M.solide("RockB", bloc(rng, 5.6 - 0.75 * j, 3.0 - 0.3 * j, 1.5, 0.2, 0.12).place((fx - 1.5 - 0.1 * j, 8.0 - 0.1 * j, 7.0 + j * 1.45)))
    for s in (-1, 1):
        M.solide("Stone", bloc(rng, 1.0, 2.2, 3.2, 0.15, 0.06).place((fx - 1.5 + s * 2.4, 8.0, 5.0)))
    ex, ey = fx + 0.6, 0.2
    M.met("Wood", tour([(1.35, 0), (1.25, 0.4), (1.2, 2.0), (1.25, 2.15), (0.01, 2.15)], 12, lambda t, z: 1 + 0.03 * np.sin(5 * t)).place((ex, ey, 0)))
    M.met("Trim", fourreau([(2.1, 1.25, 0.85, 0, 0), (2.4, 1.0, 0.65, 0, 0), (2.8, 0.7, 0.45, 0, 0), (3.2, 1.1, 0.55, 0.1, 0), (3.35, 1.5, 0.66, 0.15, 0), (3.95, 1.5, 0.66, 0.15, 0)], 16, 10, 4).place((ex, ey, 0), 0.5),
          tour([(0.62, 0), (0.42, 0.8), (0.2, 1.4), (0.01, 1.75)], 10).va(Matrix.Translation((ex, ey, 3.55)) @ Matrix.Rotation(0.5, 4, "Z") @ Matrix.Translation((-1.2, 0, 0)) @ Matrix.Rotation(-math.pi / 2, 4, "Y")))
    # moule de cloche ouvert et petite cloche fêlée, jamais finie
    mx, my = fx + 4.6, 4.6
    M.met("RockB", tour([(2.0, 0), (2.1, 0.5), (1.9, 1.6), (1.55, 2.5), (1.4, 2.4), (1.7, 1.5), (1.85, 0.5), (0.01, 0.3)], 16, lambda t, z: 1 + 0.04 * np.sin(3 * t + z)).couper(0.02).place((mx, my, 0), 0.4))
    cl = Modele("x", M.mats)
    cloche(cl, "Trim", (0, 0, 0), 1.1, 1.75, n=20)
    M.met("Trim", cl.piece("Trim").va(Matrix.Translation((mx + 0.9, my + 3.2, 1.05)) @ Euler((dg(78), dg(12), 0.6)).to_matrix().to_4x4() @ Matrix.Translation((0, 0, 0.9))))
    # un montant de porte resté clair, des entailles, une chandelle et un bouquet à son pied
    px, py = f(porte - 2.75, -EP / 2, 0).x, y0 + EP / 2
    m = boite((0.62, 1.75, 9.0), 0.08).place((px, py, 4.5))
    M.solide("Accent", m)
    hs = [2.35, 2.7, 3.0, 3.25, 3.5, 3.72, 3.95, 4.15, 4.35, 4.55, 4.7, 4.82, 4.9]    
    for i, h in enumerate(hs):
        lg = 0.95 if i % 3 == 0 else 0.62
        M.met("Wood", boite((0.06, lg, 0.075)).place((px + 0.33, py - 0.8 + lg / 2, h), 0, rng.uniform(-.06, .06)))
        for k in range(1 + i % 4):
            M.met("Wood", boite((0.06, 0.05, 0.16)).place((px + 0.33, py + 0.35 + 0.13 * k, h + 0.02)))
    M.met("Cloth", tour([(0.42, 0), (0.45, 0.1), (0.3, 0.14), (0.24, 0.14), (0.24, 0.8), (0.18, 0.86), (0.01, 0.84)], 10).place((px + 1.15, py - 0.2, 0.2)))
    M.met("Glow", tour([(0.01, 0), (0.09, 0.12), (0.06, 0.3), (0.01, 0.46)], 6).place((px + 1.15, py - 0.2, 1.08)))
    for i in range(9):             # petit bouquet couché : tiges et corolles pâles
        a = dg(-62 + 7 * i + rng.uniform(-3, 3))
        o, l = Vector((px + 0.55, py + 1.35, 0.32 + 0.03 * (i % 3))), rng.uniform(1.1, 1.6)
        q = o + Vector((l * math.cos(a), l * math.sin(a) * 0.7 + 0.5, 0.12 + 0.08 * (i % 3)))
        M.met("Foliage_A", tube([tuple(o), tuple((o + q) / 2 + Vector((0, 0, 0.12))), tuple(q)], 0.04, 4))
        for k in range(5):
            M.met("Cloth", boite((0.24, 0.15, 0.05)).place(tuple(q + Vector((0.15 * math.cos(TAU * k / 5), 0.15 * math.sin(TAU * k / 5), 0.05))), TAU * k / 5, 0, -0.35))
    # la nature revient : herbes, ronces, lierre sur le pignon
    b = Maille(np.zeros((0, 3)), []).plus(M.piece("Stone"), M.piece("RockB")).bvh()
    grimpe(M, "Foliage_A", b, ((x1 + 0.6, -2, 0.2), (x1 + 0.6, 10, 0.2)), 24, rng, 9, dense=5)
    grimpe(M, "Foliage_A", b, ((x0 + 3, y1 + 0.6, 0.2), (x0 + 12, y1 + 0.6, 0.2)), 11, rng, 6, dense=5)
    grimpe(M, "Foliage_A", b, ((x0 + 1, y0 - 0.6, 0.2), (x0 + 6, y0 - 0.6, 0.2)), 9, rng, 4, dense=5)
    libre = lambda x, y: (abs(x - (x0 + porte)) < 4 and y < y0 + 6) or (abs(y) < 3 and abs(x - x0) < 5) or math.hypot(x - fx, y - 3) < 5  # noqa: E731
    for i in range(70):           # herbes hautes au pied des murs, dans la salle ouverte au ciel, et achillées blanches
        if i % 3:
            x, y = rng.choice(((rng.uniform(x0, x1), y0 - rng.uniform(0.6, 2)), (rng.uniform(x0, x1), y1 + rng.uniform(0.6, 2)), (rng.uniform(x0 + 2.6, 4), rng.choice((y0 + 3, y1 - 3)) + rng.uniform(-.8, .8)), (x0 - 17 + rng.uniform(0.3, 1.5), rng.uniform(-9, 9))))
        else:
            x, y = rng.uniform(x0 - 15, x1 - 14), rng.uniform(y0 + 3, y1 - 3)
        if libre(x, y):
            continue
        touffe(M, "Foliage_A", (x, y, 0.1), rng, 8, (1.2, 3.2), 0.22, 0.55)
        if i % 4 == 0:
            for _k in range(2):
                q, h = (x + rng.uniform(-.7, .7), y + rng.uniform(-.7, .7)), rng.uniform(1.7, 2.5)
                M.met("Foliage_A", tube([(*q, 0), (q[0] + 0.1, q[1], h)], 0.045, 4))
                for t in range(6):
                    M.met("Cloth", boite((0.26, 0.2, 0.07)).place((q[0] + 0.1 + 0.2 * math.cos(t), q[1] + 0.2 * math.sin(t), h + 0.03 * (t % 3)), t))
    M.col((ex, ey, 1.1), (2.4, 2.4, 2.2))
    M.col((ex, ey, 3.1), (3.2, 1.4, 1.8), 0.5)
    M.col((-16.2, 7.6, 0.7), (6.9, 2.9, 1.4))
    M.col((mx, my, 1.2), (3.5, 3.5, 2.4))
    M.col((mx + 0.3, my + 3.4, 0.9), (2.0, 2.0, 1.8), 0.6)
    M.points.update(depart=[x0 + porte, y0 - 14, 0], porte=[x0 + porte, y0, 0], acces_salle=[-2, -2, 0], montant=[px + 0.4, py, 3.8], acces_montant=[px + 2.6, py + 2.5, 0], cheminee=[cx - 3, 0, 0], acces_forge=[fx + 3, -4, 0],
                    enclume=[ex, ey, 4], chandelle=[px + 1.15, py - 0.2, 1.3], moule=[mx, my, 2], feuillage=[x1, 4, 10])
    M.info["visitable"] = True
    M.info["portes"] = [dict(nom="entree", position=[x0 + porte, y0, 0], largeur=4.9, hauteur=9.0, vantail=None, note="porte brûlée : embrasure libre"),
                        dict(nom="appentis", position=[x0, 0, 0], rot_z=-90, largeur=5.8, hauteur=9.0, vantail=None, note="passage libre vers la forge")]
    plafonner(M)
    M.info["niveau_sol"] = round(M.poser_au_sol(), 2)
    for p in M.info["portes"]:
        p["position"][2] = M.info["niveau_sol"]
    return M


# ------------------------------------------------------------------ Pont-Cassé de l'Aube

def pont(etat):
    """etat : casse, chantier, repare. Mêmes dimensions, mêmes culées : on remplace l'un par l'autre."""
    neuf = ((198, 186, 160), "Limestone", "pierre_lisse")
    noms = {"casse": ("Stone", "RockB", "Moss", "Wood", "Foliage_A"), "chantier": ("Stone", "RockB", "Wood", "Trim", "Foliage_A", "Cloth"), "repare": ("Stone", "RockB", "Moss", "Trim", "Glow", "Foliage_A")}[etat]
    M = Modele("pont_casse" + {"casse": "", "chantier": "_chantier", "repare": "_repare"}[etat], mats(*noms, Accent=neuf), 30)
    rng = graine("pont_aube")                    # même hasard : mêmes vieilles pierres dans les trois états
    LX, W2, ZB = 48.0, 8.0, 14.0                 # demi-longueur, demi-largeur, niveau de la berge
    zt = lambda x: ZB + 4.2 * (1 - (x / LX) ** 2)  # tablier en dos d'âne  # noqa: E731
    arches = [(-28.0, 9.5, 5.0), (0.0, 12.5, 4.4), (28.0, 9.5, 5.0)]   # centre, rayon, naissance

    def vide(x, z):
        return any((x - c) ** 2 + max(0, z - n) ** 2 < r * r for c, r, n in arches)
    cg, cd = -9.6, 11.4                          # bords de la brèche
    dans_breche = lambda x, z=0: cg + 1.8 * math.sin(z * 0.9) + 0.12 * (z - 10) < x < cd + 1.6 * math.sin(z * 1.1 + 1) - 0.12 * (z - 10)  # noqa: E731
    casse = etat != "repare"
    for s in (-1, 1):
        f = droit((-LX, s * W2), (LX, s * W2)) if s < 0 else droit((LX, W2), (-LX, W2))
        X = (lambda q: q - LX) if s < 0 else (lambda q: LX - q)
        vieux = lambda q, z: z < zt(X(q)) - 0.2 and not vide(X(q), z) and not dans_breche(X(q), z)  # noqa: E731, B023
        mur(M, f, 18.2, 1.6, vieux, pierres=("Stone", "Stone", "RockB"), rang=(1.6, 2.2), long_=(2.4, 4.8), faces=(1,), pas=1.2, rng=rng)
        if not casse:
            mur(M, f, 18.2, 1.6, lambda q, z: z < zt(X(q)) - 0.2 and not vide(X(q), z) and dans_breche(X(q), z), coeur="Accent", pierres=("Accent",), rang=(1.6, 2.0), long_=(2.4, 4.4), faces=(1,), pas=1.2, rng=graine("neuf"))  # noqa: B023
        # têtes d'arc
        g = lambda q, d, z, s=s: Vector((q, s * (W2 + d), z))  # noqa: E731
        for k, (c, r, n) in enumerate(arches):
            nb = 13 if k != 1 else 17
            for i in range(nb):
                u = math.pi * (i + 0.5) / nb
                milieu = k == 1 and dans_breche(c + r * math.cos(u), n + r * math.sin(u))
                if milieu and casse:
                    continue
                claveaux(M, "Accent" if milieu else ("Stone" if i % 4 else "RockB"), g, c, n, r, 1.7, 1.2, 1, math.pi * i / nb, math.pi * (i + 1) / nb, 0.3, rng, 1.2)
        # parapet et couronnement
        x = -LX - 5
        while x < LX + 5:
            l = rng.uniform(3.4, 4.6)
            xm = x + l / 2
            b = dans_breche(xm, 16) or (dans_breche(xm - 3, 16) or dans_breche(xm + 3, 16))
            if not (b and casse):
                z = zt(max(-LX, min(LX, xm)))
                pe = math.atan(-8.4 * xm / LX ** 2) if abs(xm) < LX else 0
                p = "Accent" if b else "Stone"
                M.met(p if rng.random() > 0.25 or b else "RockB", bloc(rng, l - 0.1, 1.3, 2.6, 0.16, 0.06).place((xm, s * (W2 - 0.55), z + 1.1), 0, 0, -pe))
                M.met(p, bloc(rng, l - 0.06, 1.8, 0.6, 0.16, 0.05).place((xm, s * (W2 - 0.55), z + 2.7), 0, 0, -pe))
            x += l
        for sx in (-1, 1):        # dés d'entrée
            M.met("Stone", bloc(rng, 2.6, 2.6, 6.4, 0.25, 0.08).place((sx * (LX + 5.6), s * (W2 - 0.3), ZB + 2.2)), bloc(rng, 3.2, 3.2, 0.7, 0.2, 0.05).place((sx * (LX + 5.6), s * (W2 - 0.3), ZB + 5.7)),
                  tour([(1.1, 0), (1.2, 0.3), (0.6, 0.8), (0.75, 1.3), (0.5, 1.9), (0.01, 2.1)], 10).place((sx * (LX + 5.6), s * (W2 - 0.3), ZB + 6.0)))
    # intrados des voûtes
    for k, (c, r, n) in enumerate(arches):
        nu, nv = 25, 5
        P = np.empty((nv, nu, 3))
        for j in range(nv):
            for i in range(nu):
                u = math.pi * i / (nu - 1)
                P[j, i] = (c + (r + 0.05) * math.cos(u), (W2 - 0.6) * (1 - 2 * j / (nv - 1)), n + (r + 0.05) * math.sin(u))
        m = grille_maille(P)
        ctr = np.array([m.V[list(f)].mean(0) for f in m.F])
        br = np.array([k == 1 and dans_breche(p[0], p[2]) for p in ctr])
        for sel, p in ((~br, "RockB"),) + (((br, "Accent"),) if not casse else ()):
            if sel.any():
                M.met(p, coque_libre(m, sel, -1.2))
    # piles : avant-becs, assises ; fond des culées
    for x in (-16.2, 16.2):
        for s in (-1, 1):
            for j in range(6):
                h = 1.75
                m = bloc(rng, 6.4, 3.4, h - 0.06, 0.18, 0.06)
                m.V[:, 0] *= np.where(m.V[:, 1] * s > 0, 0.28, 1.0)
                M.met("Stone" if j % 3 else "RockB", m.place((x, s * (W2 + 1.6), h / 2 + j * h)))
            m = bloc(rng, 6.6, 3.8, 1.8, 0.2, 0.05)
            up = m.V[:, 2] > 0
            m.V[:, 0] *= np.where(m.V[:, 1] * s > 0, 0.3, 1.0) * np.where(up, 0.35, 1)
            m.V[up, 1] = -s * 1.6
            M.met("Stone", m.place((x, s * (W2 + 1.6), 11.3)))
        M.solide("RockB", boite((6.6, 2 * W2 + 3, 3.5), 0.2).place((x, 0, -0.85)))
    for sx in (-1, 1):
        M.met("RockB", boite((8, 2 * W2 - 0.4, ZB + 2.3), 0).place((sx * (LX + 3.6), 0, (ZB - 0.3 - 2.6) / 2)))
    # pavage
    def pave(x, y):
        return abs(y) < W2 - 1.0
    for p, cond in (("vieux", lambda x, y: pave(x, y) and not dans_breche(x, 17 + y * 0.6)),) + ((("neuf", lambda x, y: pave(x, y) and dans_breche(x, 17 + y * 0.6)),) if not casse else ()):
        dallage(M, ("RockB", "Stone", "RockB") if p == "vieux" else "Accent", cond, -LX - 7, -W2 + 1, LX + 7, W2 - 1, lambda x, y: zt(max(-LX, min(LX, x))) + 0.1, graine("pave" + p), (2.0, 3.4), 0.7, 0.16)
    for x0, x1 in ((-LX - 7, cg - 0.6), (cd + 0.6, LX + 7)) if casse else ((-LX - 7, LX + 7),):   # remplissage sous le pavage
        X = np.linspace(x0, x1, 22)
        Z = np.array([zt(max(-LX, min(LX, x))) - 0.45 for x in X])
        P = np.array([[(x, y, z) for x, z in zip(X, Z)] for y in (-W2 + 0.4, W2 - 0.4)])
        M.met("RockB", coque(P, 1.6))
        for a, b in zip(X[:-1:3], list(X[3::3]) + [X[-1]]):
            if b > a:
                za, zb = (zt(max(-LX, min(LX, q))) + 0.1 for q in (a, b))
                M.rampe((a - 0.3, 0, za), (b + 0.3, 0, zb), 2 * W2, 2.0)
        n = max(3, round((x1 - x0) / 11))
        for i in range(n):                        # parapets, par tronçons qui suivent le dos d'âne
            a, b = x0 + (x1 - x0) * i / n, x0 + (x1 - x0) * (i + 1) / n
            za, zb = (zt(max(-LX, min(LX, q))) for q in (a, b))
            for s in (-1, 1):
                M.col(((a + b) / 2, s * (W2 - 0.4), (za + zb) / 2 + 1.0), (math.dist((a, za), (b, zb)) + 0.2, 1.9, 4.2), 0, 0, -math.atan2(zb - za, b - a))
    for sx in (-1, 1):
        for s in (-1, 1):
            M.col((sx * (LX + 5.6), s * (W2 - 0.3), ZB + 3.2), (2.8, 2.8, 8.4))
    for z in (-0.6, 3.2, 7.0, 10.8, 14.4):        # maçonnerie sous le tablier : piles, tympans, culées
        X = np.arange(-LX - 7, LX + 7.01, 0.5)
        plein = [z + 1.9 < zt(max(-LX, min(LX, x))) - 0.2 and not vide(x, z) and not (casse and dans_breche(x, z)) for x in X] + [False]
        d = None
        for i, o in enumerate(plein):
            if o and d is None:
                d = X[i]
            elif not o and d is not None:
                if X[i - 1] - d > 0.9:
                    M.col(((d + X[i - 1]) / 2, 0, z), (X[i - 1] - d, 2 * W2 + 0.3, 3.8))
                d = None
    for x in (-16.2, 16.2):
        M.col((x, 0, 5.2), (4.4, 2 * W2 + 6, 10.5))
    if casse:                                     # pierres dans le lit, coupes déchiquetées
        eboulis_solide(M, ("Stone", "RockB"), (0, 1), 13, 46 if etat == "casse" else 16, graine("chute"), (1.2, 3.6), mini=2.2)
        for x, q in ((cg - 1.5, 1), (cd + 1.5, -1)):
            for _ in range(16):
                M.met(rng.choice(("Stone", "RockB")), bloc(rng, rng.uniform(1.6, 3.4), rng.uniform(1.4, 2.6), rng.uniform(1, 1.8), 0.2, 0.15).place(
                    (x + q * rng.uniform(-1.5, 1.3), rng.uniform(-W2 + 1.4, W2 - 1.4), zt(x) - rng.uniform(0.8, 3.0)), rng.uniform(-.2, .2), rng.uniform(-.15, .15), rng.uniform(-.15, .15)))
    if etat == "casse":
        for x, q in ((cg - 9, 1), (cd + 9, -1)):  # barrière de fortune : deux chevalets, une planche de travers
            z = zt(x)
            for y in (-4.6, 4.6):
                M.met("Wood", poutre((x - 1.2, y, z), (x + 0.2, y, z + 3.8), 0.4), poutre((x + 1.2, y, z), (x - 0.2, y, z + 3.8), 0.4))
            M.met("Wood", planche(rng, 12.4, 1.0, 0.3).va(Matrix.Translation((x, 0, z + 3.3)) @ Euler((dg(90), 0, dg(90))).to_matrix().to_4x4()), planche(rng, 11.6, 0.8, 0.28).va(Matrix.Translation((x + 0.3, 0.3, z + 1.8)) @ Euler((dg(90), dg(9), dg(90))).to_matrix().to_4x4()))
            M.col((x, 0, z + 2.5), (1.2, 12, 5))
    if etat == "chantier":
        chantier(M, rng, zt, arches[1], cg, cd, W2, ZB)
    if etat == "repare":
        for sx in (-1, 1):
            for s in (-1, 1):
                x, y = sx * 16.2, s * (W2 - 0.55)
                M.met("Trim", tube([(x, y, zt(x) + 2.8), (x, y, zt(x) + 8.6), (x, y - s * 0.6, zt(x) + 9.5), (x, y - s * 1.9, zt(x) + 9.4)], 0.16, 6))
                lanterne(M, (x, y - s * 1.9, zt(x) + 7.4), 0.95, chaine=0.2)
                M.points[f"lumiere_{'g' if sx < 0 else 'd'}{'a' if s < 0 else 'b'}"] = [x, y - s * 1.9, zt(x) + 7.4]
        M.met("Accent", bloc(rng, 5.4, 0.7, 4.4, 0.25, 0.03).place((-LX - 10.6, -W2 - 1.2, ZB + 2.4), 0.12))
        M.met("Trim", boite((4.4, 0.12, 3.2), 0.05).place((-LX - 10.55, -W2 - 1.62, ZB + 2.5), 0.12))
        M.points["plaque_des_noms"] = [-LX - 10.5, -W2 - 1.8, ZB + 2.5]
    if "Moss" in M.mats:
        mousse(M, ("Stone", "RockB"), 0.75, 0.36, 5, 0.06, 2600)
    if "Foliage_A" in M.mats:
        b = M.piece("Stone").bvh()
        for x, y, h, n in ((-39, -W2 - 1, 11, 8), (36, -W2 - 1, 10, 7), (-37, W2 + 1, 12, 8), (41, W2 + 1, 9, 6)):
            grimpe(M, "Foliage_A", b, ((x - 4, y, 4.5), (x + 4, y, 4.5)), h, graine(f"lierre{x}"), n)
    M.points.update(depart=[-LX - 6, 0, ZB], **{("acces_rive_est" if etat != "casse" else "rive_est"): [LX + 5, 0, ZB]}, milieu=[0, 0, zt(0)])
    M.info.update(niveau_sol=ZB + 2.6, niveau_eau=6.6, visitable=True, etat=etat, vide=[[-LX, -40, LX, 40]], passage={"casse": "fermé", "chantier": "passerelle étroite", "repare": "ouvert"}[etat])
    plafonner(M)
    M.decaler(2.6)                               # fondations enterrées ; même décalage pour les trois états
    return M


def coque_libre(m, sel, ep):
    """Épaissit une partie d'une nappe (faces choisies)."""
    N = m.normales()
    F = [f for f, o in zip(m.F, sel) if o]
    n = len(m.V)
    bord = {}
    for f in F:
        for a, b in zip(f, f[1:] + f[:1]):
            if (b, a) in bord:
                del bord[(b, a)]
            else:
                bord[(a, b)] = 1
    return compacter(Maille(np.concatenate([m.V, m.V - N * ep]), [f[::-1] for f in F] + [tuple(i + n for i in f) for f in F] + [(a, b, b + n, a + n) for a, b in bord]))


def chantier(M, rng, zt, arche, cg, cd, W2, ZB):
    c, r, n = arche
    # cintre : trois fermes de bois et couchis sous la future voûte
    for y in (-W2 + 1.4, 0, W2 - 1.4):
        A = np.linspace(0.15, math.pi - 0.15, 9)
        Q = [(c + (r - 0.9) * math.cos(a), y, n + (r - 0.9) * math.sin(a)) for a in A]
        for p, q in zip(Q, Q[1:]):
            M.met("Wood", poutre(p, q, 0.6, 0.9, 0))
        M.met("Wood", poutre((c - r + 0.4, y, n), (c + r - 0.4, y, n), 0.7, 0.9, 0))
        for x in (-6.5, 0, 6.5):
            M.solide("Wood", poutre((c + x, y, 0), (c + x, y, n + math.sqrt((r - 1.2) ** 2 - x * x)), 0.7, 0.7, 0))
        M.met("Wood", poutre((c - 6.5, y, n), (c, y, n + r - 1.5), 0.45, 0.5, 0), poutre((c + 6.5, y, n), (c, y, n + r - 1.5), 0.45, 0.5, 0))
    for a in np.linspace(0.12, math.pi - 0.12, 24):
        M.met("Wood", planche(rng, 2 * W2 - 0.6, 1.25, 0.3).va(Matrix.Translation((c + (r - 0.25) * math.cos(a), 0, n + (r - 0.25) * math.sin(a))) @ Matrix.Rotation(-(a - math.pi / 2), 4, "Y") @ Matrix.Rotation(math.pi / 2, 4, "Z")))
    for i in range(8):
        a = math.pi * (i + 0.5) / 8
        q = r - 0.25
        M.col((c + q * math.cos(a), 0, n + q * math.sin(a)), (0.5, 2 * W2 - 0.6, 2 * q * math.tan(math.pi / 16)), 0, 0, -a)
    # premiers claveaux neufs qui remontent des deux côtés
    for s in (-1, 1):
        g = lambda q, d, z, s=s: Vector((q, s * (W2 + d), z))  # noqa: E731
        for i in list(range(3, 6)) + list(range(12, 14)):
            claveaux(M, "Accent", g, c, n, r, 1.7, 1.2, 1, math.pi * i / 17, math.pi * (i + 1) / 17, 0.3, rng, 1.2)
    # passerelle étroite
    za, zb = zt(cg - 3) + 0.4, zt(cd + 3) + 0.4
    X0, X1 = cg - 4.0, cd + 4.0
    for y in (1.6, 5.4):
        M.met("Wood", poutre((X0, y, za - 0.1), (X1, y, zb - 0.1), 0.7, 0.8))
        for i in range(6):
            x = X0 + (X1 - X0) * i / 5
            z = za + (zb - za) * i / 5
            M.met("Wood", poutre((x, y, z), (x, y, z + 3.7), 0.32, 0.32, 0))
        M.met("Wood", poutre((X0, y, za + 3.6), (X1, y, zb + 3.6), 0.26, 0.3, 0))
        M.col(((X0 + X1) / 2, y, za + 2.4), (X1 - X0, 0.5, 4.4))
    k = int((X1 - X0) / 1.1)
    for i in range(k):
        x = X0 + (X1 - X0) * (i + 0.5) / k
        M.met("Wood", planche(rng, 4.6, 1.02, 0.28).place((x, 3.5, za + (zb - za) * (i + 0.5) / k + 0.42), math.pi / 2 + rng.uniform(-.03, .03)))
    M.rampe((X0 - 1.6, 3.5, zt(X0 - 1.6) + 0.1), (X0 + 0.6, 3.5, za + 0.6), 3.4, 0.5)
    M.rampe((X0, 3.5, za + 0.56), (X1, 3.5, zb + 0.56), 3.4, 0.6)
    M.rampe((X1 - 0.6, 3.5, zb + 0.6), (X1 + 1.6, 3.5, zt(X1 + 1.6) + 0.1), 3.4, 0.5)
    # échafaudage amont
    y = -W2 - 3.2
    for x in (-11, -4, 4, 11):
        for yy in (y - 1.6, y + 1.6):
            M.solide("Wood", rondin(rng, (x, yy, 0), (x + rng.uniform(-.2, .2), yy, 22 + rng.uniform(-1, 2)), 0.3, 0.22, 6, 3))
        for z in (7, 14.5):
            M.met("Wood", rondin(rng, (x, y - 2.4, z), (x, y + 2.4, z), 0.22, 0.2, 5, 2))
    for z in (7.4, 14.9):
        for i in range(3):
            M.met("Wood", planche(rng, 24, 1.0, 0.25).place((0, y - 1.1 + 1.08 * i, z)))
        M.met("Wood", rondin(rng, (-12, y - 1.7, z + 3.4), (12, y - 1.7, z + 3.5), 0.18, 0.16, 5, 3))
        M.col((0, y, z - 0.2), (24, 3.6, 0.6))
    M.met("Wood", poutre((-11, y - 1.8, 0.5), (-4, y - 1.8, 14), 0.3, 0.3, 0), poutre((11, y - 1.8, 0.5), (4, y - 1.8, 14), 0.3, 0.3, 0))
    for s in (-0.7, 0.7):
        M.met("Wood", poutre((13.6, y + s, 0), (11.2, y + s, 16.5), 0.28, 0.28, 0))
    for i in range(13):
        t = (i + 1) / 14
        M.met("Wood", poutre((13.6 - 2.4 * t, y - 0.8, 16.5 * t), (13.6 - 2.4 * t, y + 0.8, 16.5 * t), 0.18, 0.18, 0))
    # chèvre de levage avec treuil et claveau suspendu
    gx, gz = cd + 9.5, zt(cd + 9.5)
    for y_ in (-4.4, 4.4):
        M.solide("Wood", poutre((gx, y_ * 1.0 - 0.6, gz), (gx - 7.5, 0 - 0.6 + y_ * 0.06, gz + 17), 0.8, 0.8))
    M.solide("Wood", poutre((gx + 8, -0.6, gz - 0.4), (gx - 7.2, -0.6, gz + 16.6), 0.6, 0.6), poutre((gx - 1.2, -4.6, gz + 3), (gx - 1.2, 3.4, gz + 3), 0.9, 0.9))
    M.met("Trim", tour([(0.01, -0.4), (1.1, -0.4), (1.1, -0.25), (0.8, -0.1), (0.8, 0.1), (1.1, 0.25), (1.1, 0.4), (0.01, 0.4)], 14).va(Matrix.Translation((gx - 7.5, -0.6, gz + 15.9)) @ Matrix.Rotation(math.pi / 2, 4, "X")))
    M.met("Trim", corde([(gx - 8.2, -0.6, gz + 16), (gx - 8.2, -0.6, gz + 6)], 0.12), corde([(gx - 6.8, -0.6, gz + 16), (gx - 1.2, -0.6, gz + 3.4)], 0.12))
    M.solide("Accent", bloc(rng, 2.8, 1.6, 1.9, 0.18, 0.05).place((gx - 8.2, -0.6, gz + 4.6), 0.4))
    M.met("Trim", tube([(gx - 9.6, -0.6, gz + 3.5), (gx - 9.0, -0.6, gz + 5.7), (gx - 8.2, -0.6, gz + 6.4), (gx - 7.4, -0.6, gz + 5.7), (gx - 6.8, -0.6, gz + 3.5)], 0.1, 5))
    # pierres neuves taillées, en piles sur la rive ouest, outils
    for i in range(3):
        for j in range(3 - i):
            for k_ in range(2):
                M.met("Accent", bloc(rng, 2.9, 1.9, 1.7, 0.16, 0.05).place((-LX0 - 0 + j * 3.1 + i * 1.5, -W2 + 3.0 + k_ * 2.1, zt(-LX0) + 0.95 + i * 1.75), rng.uniform(-.05, .05)))
    M.col((-LX0 + 3, -W2 + 4, zt(-LX0) + 2), (9.4, 4.4, 5))
    caisse(M, (-34, 4.6, zt(-34)), rng, (3.2, 2.2, 1.9), 0.2, couvercle=False)


LX0 = 45.0


def lot_aube(only):
    for nom, fn, biomes, note, usage in (
            ("tour_haute_garde", tour_haute_garde, AUBE, "Tour de guet ruinée ; porte et guette vers -Y, banc et table d'orientation vers +Y (nord, Auréval). Poser à (-3190, 3190), rot_z = 0.", "unique"),
            ("ferme_brulee", ferme_brulee, AUBE, "Ferme brûlée, incendie ancien ; façade vers -Y, appentis de forge à l'ouest (-X). Poser à (-2870, 8940), rot_z libre.", "unique"),
            ("pont_casse", lambda: pont("casse"), AUBE, "Pont, état 1. Lit de la rivière à z = 2,6, berge à niveau_sol, eau à niveau_eau ; le pont suit X. Les trois états ont la même origine. Poser à (-4480, 8350).", "unique, état"),
            ("pont_casse_chantier", lambda: pont("chantier"), AUBE, "Pont, état 2 : cintre, échafaudage, chèvre, passerelle étroite.", "unique, état"),
            ("pont_casse_repare", lambda: pont("repare"), AUBE, "Pont, état 3 : pierres neuves plus claires, lanternes, plaque des noms.", "unique, état")):
        if not only or nom in only:
            vider()
            exporter(fn(), biomes, note, usage=usage, **({"lod": 0.28, "lod2": 0.13 if "chantier" in nom else 0.08} if nom[:4] in ("tour", "pont") else {}))


LOTS = {"aube": lot_aube}
