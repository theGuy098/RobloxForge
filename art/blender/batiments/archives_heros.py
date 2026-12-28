"""Archives Ensablées : grandes pièces propres à une salle."""
from archives_base import *  # noqa: F401,F403
from archives_base import D, Matrix, Vector, TAU, math, noise, piece
from archives_mobilier import verre_sablier


# --- chemin de l'histoire --------------------------------------------------
@piece("heros")
def gnomon(k):
    """Style du cadran : lame de cuivre ajourée, haute de 40 studs, courbée comme une voile de sable."""
    n = 18
    av = [Vector((0, -30 + 44 * (i / n), 2 + 38 * (i / n) ** 1.7)) for i in range(n + 1)]
    ar = [Vector((0, 14 + 5 * math.sin(math.pi * i / n), 2 + 38 * (i / n))) for i in range(n + 1)]
    for s in (-1, 1):
        nappe(k, "Patine", lambda u, w: tuple(av[round(u * n)].lerp(ar[round(u * n)], .12 + .76 * w) + Vector((s * (.35 + .5 * (1 - u)), 0, 0))), n, 4, (s, 0, 0))
    D.tube(k, "Cuivre", av, lambda t: 1.3 - .6 * t, 10)
    D.tube(k, "Cuivre", ar, lambda t: 1.0 - .4 * t, 10)
    tore(k, "Cuivre", 4.6, .8, 0, 28, 8, TR(0, 4, 18, 90, 90))
    bille(k, "VerreVif", (0, 4, 18), 3.0, 18)
    bille(k, "Ambre", (0, 4, 18), 1.4, 12)
    for i, q in enumerate((-22, 14)):
        tour(k, "GresLisse", [(5, 0), (5, 1), (4, 1.4), (3, 2.6)], 20, TR(0, q))
    k.col((0, 0, 8), (4, 46, 16))


@piece("heros")
def plan_relief(k):
    """Plan-relief de 200 x 120 : désert d'un côté, steppe de l'autre, montagne et canaux de verre entre les deux."""
    L, l = 200, 116
    bb(k, "Bois", (0, 0, 2.2), (L, l, 2), .4)
    bb(k, "GresLisse", (0, 0, .6), (L - 8, l - 8, 1.2), .3)
    for s in (-1, 1):
        bb(k, "Bois", (0, s * l / 2, 4), (L + 3, 2.4, 3.2), .4)
        bb(k, "Bois", (s * L / 2, 0, 4), (2.4, l + 3, 3.2), .4)
        bb(k, "Laiton", (0, s * (l / 2 + 1.3), 4), (L - 4, .3, 1.2), .08)

    def z(x, y):
        m = 13 * math.exp(-((x + 8 + 10 * math.sin(y * .05)) / 13) ** 2) * (1 + .5 * noise.noise(Vector((x * .12, y * .12, 0))))
        d = 2.2 * max(0, math.sin(x * .16 + 2 * math.sin(y * .07))) if x > 8 else 0
        h = 1.1 * (1 + noise.noise(Vector((x * .05, y * .05, 9)))) if x < -26 else 0
        c = min(1, abs(y - canal(x)) / 4)
        return 3.4 + (m * (.25 + .75 * c) + d * c + h)

    def canal(x):
        return 18 * math.sin(x * .035) - 6
    for m, a, b in (("Vert", -L / 2 + 1, -24), ("Roche", -24, 14), ("Sable", 14, L / 2 - 1)):
        nappe(k, m, lambda u, w: (a + (b - a) * u, -l / 2 + 1 + (l - 2) * w, z(a + (b - a) * u, -l / 2 + 1 + (l - 2) * w)), max(14, int((b - a) / 3.2)), 34, (0, 0, 1))
    D.tube(k, "VerreVif", [(x, canal(x), z(x, canal(x)) + .3) for x in range(-96, 97, 6)], 1.1, 7)
    for x0, dy in ((-60, 30), (-40, -34), (50, 28), (72, -26)):
        D.tube(k, "VerreVif", [(x0 + 10 * t, canal(x0 + 10 * t) * (1 - t) + (canal(x0) + dy) * t, z(x0 + 10 * t, canal(x0) + dy * t) + .3) for t in (0, .3, .6, 1)], .55, 6)
    r = k.rng
    for cx, cy, m in ((64, 26, "GresLisse"), (-62, 24, "BoisClair")):      # les deux villes
        for _ in range(26):
            a, q = r.uniform(0, TAU), 11 * math.sqrt(r.random())
            x, y = cx + q * math.cos(a), cy + q * math.sin(a)
            h = r.uniform(1.2, 3.4)
            bb(k, m, (x, y, z(x, y) + h / 2), (r.uniform(1.2, 2.4), r.uniform(1.2, 2.4), h), .08, r.uniform(0, 40))
            if r.random() < .5:
                tour(k, "Cuivre" if m == "BoisClair" else "Turquoise", [(1.0, 0), (.9, .5), (.5, .9), (.05, 1.4)], 8, TR(x, y, z(x, y) + h))
        tour(k, "Turquoise", [(3.2, 0), (3.3, 1), (2.6, 2.6), (.1, 4.4)], 18, TR(cx, cy, z(cx, cy) + 1))
    for i in range(9):          # jauges de verre
        x = -80 + 20 * i
        tube(k, "Verre", (x, -l / 2, 5.6), (x, -l / 2, 12), .7, None, 10)
        tube(k, "VerreVif", (x, -l / 2, 5.6), (x, -l / 2, 5.8 + (4.8 if i < 4 else 1.4)), .5, None, 8)
        tour(k, "Cuivre", [(.9, 12), (.9, 12.6), (.2, 13)], 10, TR(x, -l / 2))
    k.col((0, 0, 3), (L + 4, l + 4, 6))
    k.col((-8, 0, 8), (30, l - 6, 12))


@piece("heros")
def passerelle_vue(k, L=80):
    """Estrade de lecture : trois marches et pupitre-longue-vue, à poser au bord du plan-relief."""
    bb(k, "Bois", (0, 0, 1), (L, 10, 2), .25)
    bb(k, "Planche", (0, 0, 2.1), (L - 1, 9, .3), .05)
    k.col((0, 0, 1.1), (L, 10, 2.2))
    for x in (-L * .3, 0, L * .3):
        tour(k, "Cuivre", [(1, 2.2), (1.1, 2.5), (.35, 3.2), (.35, 6.4), (.7, 6.8)], 12, TR(x, 2))
        m = TR(x, 2, 7.4, 0, 14)
        tube(k, "Laiton", (0, -2, 0), (0, 1.6, 0), .45, .62, 14, m)
        tube(k, "Cuivre", (0, 1.4, 0), (0, 2.2, 0), .8, .85, 14, m)


@piece("heros")
def metier_promesses(k):
    """Grand anneau suspendu d'où tombent des centaines de fils noués ; au centre, une aiguille."""
    r = k.rng
    R = 34
    for q, (rr, z) in enumerate(((R, 62), (R * .66, 70), (R * .33, 78))):
        tore(k, "Cuivre", rr, 1.0, z, 56, 8)
        n = (54, 34, 16)[q]
        for i in range(n):
            a = TAU * i / n
            x, y = rr * math.cos(a), rr * math.sin(a)
            zb = r.uniform(9, 26) + q * 5
            D.tube(k, "Cuivre", [(x, y, z), (x * .99, y * .99, (z + zb) / 2), (x, y, zb)], .11, 3, bouts=False)
            zz = zb
            for _ in range(5):
                bille(k, "Laiton" if r.random() < .8 else "VerreVif", (x, y, zz), r.uniform(.4, .75), 6)
                zz += r.uniform(3, 11)
            if r.random() < .5:
                bb(k, "Argile", (x, y, zb - 1.4), (1.7, .4, 2.3), .1, math.degrees(a) + 90)
    for i in range(6):
        a = TAU * i / 6
        D.tube(k, "Cuivre", [(R * math.cos(a), R * math.sin(a), 62), (R * .33 * math.cos(a), R * .33 * math.sin(a), 78), (0, 0, 92)], .5, 6)
    tube(k, "Cuivre", (0, 0, 90), (0, 0, 116), 1.0, None, 8)
    tour(k, "GresLisse", [(9, 0), (9, 1.5), (7.5, 2), (6.5, 4), (6.8, 5), (0.1, 5.2)], 28)
    for i in range(24):
        a = TAU * i / 24
        rouleau(k, (5 * math.cos(a), 5 * math.sin(a), 5.6), (2 * math.cos(a), 2 * math.sin(a), 5.8), .4, "Cuivre", "Laiton", None, 6, False)
    lampe(k, 0, 0, 30, 60, 1.8)
    k.col((0, 0, 2.6), (15, 15, 5.2))


@piece("heros")
def autel(k):
    """Autel du serment : table de cuivre en demi-sabliers, trois empreintes de main, vasques."""
    for x in (-9, 9):
        tour(k, "Cuivre", [(4.2, 0), (4.4, .6), (3.6, 1), (1.2, 3.0), (1.2, 3.3), (3.6, 5.6), (4.4, 6), (4.2, 6.6)], 28, TR(x))
    bb(k, "GresLisse", (0, 0, 7.4), (34, 12, 1.7), .4)
    bb(k, "Faience", (0, 0, 7.4), (34.2, 12.2, .8), .1)
    for i, m in enumerate(("Ambre", "VerreVif", "Jour")):
        x = -9 + 9 * i
        tour(k, "Laiton", [(2.9, 8.2), (2.9, 8.6), (2.4, 8.7)], 24, TR(x))
        disque(k, "Cuivre", (x, 0, 8.55), 2.5, 24)
        disque(k, m, (x, -.3, 8.6), .8, 12)
        for f in range(5):
            a = math.radians(40 + 25 * f)
            face(k, m, [(x + math.cos(a) * .7 - .17 * math.sin(a), -.3 + math.sin(a) * .7 + .17 * math.cos(a), 8.61), (x + math.cos(a) * .7 + .17 * math.sin(a), -.3 + math.sin(a) * .7 - .17 * math.cos(a), 8.61), (x + math.cos(a) * 1.8, -.3 + math.sin(a) * 1.8, 8.61)], (0, 0, 1))
    k.col((0, 0, 4.2), (34, 12, 8.4))
    lampe(k, 0, -3, 13, 40, 1.4)


@piece("heros")
def grand_livre(k):
    """Livre de deux studs d'épaisseur ouvert sur un lutrin bas ; pages ondulées, signets, fermoirs. Une page arrachée."""
    for i, (R, h) in enumerate(((22, 1), (18.5, 2), (15, 3))):
        tour(k, "GresLisse", [(R, h - 1), (R, h - .3), (R - .4, h)], 48)
        tore(k, "Laiton", R - 1.5, .16, h, 48, 4)
        k.col((0, 0, h - .5), (R * 1.7, R * 1.7, 1))
    tour(k, "Cuivre", [(6, 3), (6, 3.6), (3, 4.4), (2, 6), (3, 7.4), (5, 8)], 28)
    m = TR(0, 0, 9.6, 0, 20)
    bb(k, "Cuir", (0, 0, 0), (22, 14.6, .6), .15, 0, m)
    for s in (-1, 1):
        nappe(k, "Papier", lambda u, w: (s * (.1 + 10 * u), -6.6 + 13.2 * w, .3 + 1.7 * math.sin(math.pi * min(1, u * 1.25 + .12)) ** .6 * (1 - .55 * u)), 12, 1, (0, 0, 1), m)
        for e in (-1, 1):
            nappe(k, "Papier", lambda u, w: (s * (.1 + 10 * u), e * 6.6, .3 + (1.7 * math.sin(math.pi * min(1, u * 1.25 + .12)) ** .6 * (1 - .55 * u)) * w), 12, 1, (0, e, 0), m)
        for j in range(13):
            y = 5.2 - .85 * j
            q0, q1 = .18, (.9 if j % 4 != 3 else .6)
            zz = lambda u: .34 + 1.7 * math.sin(math.pi * min(1, u * 1.25 + .12)) ** .6 * (1 - .55 * u)
            for a in range(5):
                u0, u1 = q0 + (q1 - q0) * a / 5, q0 + (q1 - q0) * (a + .85) / 5
                face(k, "Noir", [m @ Vector(p) for p in ((s * (.1 + 10 * u0), y - .13, zz(u0)), (s * (.1 + 10 * u1), y - .13, zz(u1)), (s * (.1 + 10 * u1), y + .13, zz(u1)), (s * (.1 + 10 * u0), y + .13, zz(u0)))], m.to_3x3() @ Vector((0, 0, 1)))
    for j in range(8):      # souche déchirée
        face(k, "Papier", [m @ Vector(p) for p in ((.2, -6 + 1.5 * j, 1.0), (.2, -4.5 + 1.5 * j, 1.0), (1.2 + .5 * (j % 3), -5.2 + 1.5 * j, 2.6))], (0, -.3, 1))
        face(k, "Papier", [m @ Vector(p) for p in ((.2, -6 + 1.5 * j, 1.0), (.2, -4.5 + 1.5 * j, 1.0), (1.2 + .5 * (j % 3), -5.2 + 1.5 * j, 2.6))], (0, .3, -1))
    for x, c in ((-3, "TissuRouge"), (2.6, "TissuBleu")):
        nappe(k, c, lambda u, w: (x + .7 * u, -6.6 - 3 * w, 1.6 - 1.8 * w ** 1.5), 1, 5, (0, -.4, 1), m)
    for x in (-10.4, 10.4):
        for y in (-6.4, 6.4):
            bb(k, "Laiton", (x, y, .1), (2, 2, .9), .15, 45, m)
    lampe(k, 0, -4, 20, 60, 2.4, (255, 236, 200))
    k.col((0, 0, 6), (20, 14, 12))


@piece("heros")
def roue_vanne(k, m="Cuivre"):
    """Roue de vanne de 26 studs, moyeu, huit rayons à poignées, bâti de pierre, tuyau."""
    for s in (-1, 1):
        D.tube(k, "GresLisse", [(s * 10, 2.5, 0), (s * 7, 2.5, 9), (s * 2.6, 2.5, 16)], lambda t: 2.4 - .7 * t, 6)
    bb(k, "GresLisse", (0, 2.5, 1.2), (28, 9, 2.4), .4)
    mm = TR(0, 0, 16, 0, 90)
    tore(k, m, 10.5, .85, 0, 48, 10, mm)
    tore(k, m, 5.2, .5, 0, 32, 8, mm)
    tour(k, "Laiton", [(.1, 2.2), (1.6, 1.8), (2.4, .8), (2.4, -2), (1.6, -4.5)], 20, mm)
    for i in range(8):
        a = TAU * i / 8
        D.tube(k, m, [mm @ Vector((q * math.cos(a), q * math.sin(a), 0)) for q in (2, 5, 8, 10.5, 13.6)], lambda t: .62 - .2 * abs(t - .5), 8)
        bille(k, "Bois", tuple(mm @ Vector((14 * math.cos(a), 14 * math.sin(a), 0))), .95, 10)
    D.tube(k, "Patine", [(0, 5, 16), (0, 9, 16), (0, 11, 13), (0, 11, 0)], 2.4, 14)
    for z in (12, 5):
        tour(k, "Patine", [(3.1, -0.8), (3.1, .8)], 16, TR(0, 11, z))
    k.col((0, 2.5, 12), (26, 9, 24))


@piece("heros")
def bassin(k, R=30, plein=1):
    """Bassin rond : margelle moulurée de faïence, eau basse, marques de niveau, bec de cuivre."""
    tour(k, "GresLisse", [(R + 4, 0), (R + 4, .6), (R + 2.6, 1), (R + 2.2, 2.6), (R + 3, 3), (R + 3, 3.8), (R, 3.8), (R, .2)], 56, bouchons=False)
    nappe(k, "Faience", lambda u, w: ((R + 2.35 - .1 * w) * math.cos(TAU * u), (R + 2.35 - .1 * w) * math.sin(TAU * u), 1.05 + 1.5 * w), 56, 1, lambda p: Vector((p.x, p.y, 0)), None, True)
    disque(k, "Boue" if not plein else "Turquoise", (0, 0, .25), R + .1, 48)
    if plein:
        nappe(k, "Eau", lambda u, w: ((R - .05) * w * math.cos(TAU * u), (R - .05) * w * math.sin(TAU * u), 1.5 + .06 * math.sin(w * 26)), 40, 10, (0, 0, 1), None, True)
    for s in range(40):
        a = TAU * s / 40
        k.col(((R + 1.4) * math.cos(a), (R + 1.4) * math.sin(a), 1.9), (3.2, 2 * R * math.pi / 40 + 1, 3.8), a)
    tour(k, "Cuivre", [(3, .2), (3.2, .8), (1.4, 1.6), (.9, 5), (1.6, 6), (3.6, 8), (3.8, 8.3), (3.3, 8.2), (1, 7)], 24)
    for i in range(6):
        a = TAU * i / 6
        D.tube(k, "Cuivre", [(1.5 * math.cos(a), 1.5 * math.sin(a), 5), (3.4 * math.cos(a), 3.4 * math.sin(a), 5.6), (4.4 * math.cos(a), 4.4 * math.sin(a), 4.6)], lambda t: .5 - .15 * t, 7)
        if plein and i % 2 == 0:
            D.jet(k, "Eau", (4.4 * math.cos(a), 4.4 * math.sin(a), 4.5), (7.6 * math.cos(a), 7.6 * math.sin(a), 1.5), .3, .1)
    k.col((0, 0, 4), (4, 4, 8))


@piece("heros")
def cage_ascenseur(k):
    """Monte-charge : plateau, cage de cuivre ajourée, contrepoids, rails, câbles."""
    from archives_structure import moucharabieh
    tour(k, "Cuivre", [(26, 0), (26.6, .4), (26.6, 1), (25.6, 1.2)], 48)
    disque(k, "Planche", (0, 0, 1.22), 24, 40)
    k.col((0, 0, .6), (40, 40, 1.2))
    for i in range(12):
        a = TAU * (i + .5) / 12
        if i in (2, 3):
            continue
        tube(k, "Cuivre", (25 * math.cos(a), 25 * math.sin(a), 1), (25 * math.cos(a), 25 * math.sin(a), 30), .7, None, 8)
    for i in range(12):
        if i == 3:
            continue
        a = TAU * i / 12
        m = Matrix.Rotation(a - math.pi / 2, 4, "Z") @ Matrix.Translation((0, 25, 0))
        for z in (9, 15):
            tube(k, "Cuivre", (-6.4, 0, z), (6.4, 0, z), .3, None, 5, m)
        for q in range(4):
            D.tube(k, "Cuivre", [m @ Vector((-6.4 + 3.2 * q, 0, 1.4)), m @ Vector((-4.8 + 3.2 * q, 0, 8)), m @ Vector((-3.2 + 3.2 * q, 0, 1.4))], .22, 4, bouts=False)
        k.col((25 * math.cos(a), 25 * math.sin(a), 8), (1.5, 13.5, 16), a)
    tore(k, "Cuivre", 25, 1.0, 30, 48, 8)
    for i in range(8):
        a = TAU * i / 8
        D.tube(k, "Cuivre", [(25 * math.cos(a), 25 * math.sin(a), 30), (15 * math.cos(a), 15 * math.sin(a), 41), (0, 0, 46)], .8, 7)
    tour(k, "Laiton", [(4, 44), (4.4, 46), (2, 48), (1.4, 50)], 16)
    tube(k, "Cuivre", (0, 0, 49), (0, 0, 116), .7, None, 7)
    for x in (-34, 34):
        tube(k, "Fer", (x, 0, 0), (x, 0, 116), 1.1, None, 8)
        tube(k, "Cuivre", (x * .93, 0, 60), (x * .93, 0, 116), .5, None, 6)
        bb(k, "GresSombre", (x * .93, 0, 52), (7, 7, 16), .5)
        bb(k, "Cuivre", (x * .93, 0, 52), (7.4, 7.4, 2), .2)
    tour(k, "Cuivre", [(.9, 1.2), (1, 1.5), (.3, 2.2), (.3, 5), (.6, 5.3)], 12, TR(0, 14))
    tube(k, "Bois", (0, 14, 5.2), (2.2, 14, 7), .25, .35, 7)
    lampe(k, 0, 0, 24, 50, 1.4)


# --- niveau 1 -------------------------------------------------------------
@piece("heros")
def tente(k, v=0):
    """Tente de caravane : toile rayée en chaînette, mâts, haubans, tapis et coussins dessous."""
    L, l, h = 26, 18, 13

    def f(u, w):
        a, b = 2 * u - 1, 2 * w - 1
        z = h * (1 - .42 * abs(a) ** 1.6) * (1 - .62 * abs(b) ** 1.25) - 1.6 * math.sin(math.pi * u * 4) ** 2 * (abs(b) > .9)
        return (a * L / 2, b * l / 2, max(3.4, z))
    ray = ("Lin", "TissuRouge" if v == 0 else "TissuBleu")
    for i in range(10):
        nappe(k, ray[i % 2], lambda u, w: f((i + u) / 10, w), 2, 12, (0, 0, 1))
        nappe(k, ray[i % 2], lambda u, w: tuple(Vector(f((i + u) / 10, w)) - Vector((0, 0, .18))), 2, 12, (0, 0, -1))
    for x in (-8, 8):
        tube(k, "Bois", (x, 0, 0), (x, 0, f((x + L / 2) / L, .5)[2] + 1.6), .4, .3, 8)
        bille(k, "Cuivre", (x, 0, f((x + L / 2) / L, .5)[2] + 1.8), .6, 10)
    for sx in (-1, 1):
        for sy in (-1, 1):
            tube(k, "Bois", (sx * L / 2, sy * l / 2, 0), (sx * L / 2, sy * l / 2, 4.0), .28, .24, 7)
            tube(k, "Corde", (sx * L / 2, sy * l / 2, 3.8), (sx * (L / 2 + 5), sy * (l / 2 + 3), .1), .12, None, 5)
            k.col((sx * L / 2, sy * l / 2, 2), (1, 1, 4))
    nappe(k, "TapisR" if v else "TapisB", lambda u, w: (-9 + 18 * u, -6 + 12 * w, .15), 1, 1, (0, 0, 1))
    from archives_mobilier import _coussin
    for q, (x, y) in enumerate(((-6, 3.4), (-3, 4), (1, 3.8), (5.6, 2.4))):
        for s in (1, -1):
            nappe(k, ray[1] if q % 2 else "Lin", lambda u, w: _coussin(u, w, 1.5, s), 6, 6, (0, 0, s), TR(x, y, .8, 20 * q))
    tour(k, "Cuivre", [(1.5, .2), (1.9, .5), (2.0, .7)], 18, TR(2, -2))
    tour(k, "Cuivre", [(.4, .7), (.75, 1.1), (.65, 1.8), (.25, 2.2), (.05, 2.7)], 12, TR(2, -2))


@piece("heros")
def bat_dromadaire(k):
    """Bât posé sur son chevalet : arçons, sangles, sacoches, clochette. Encore sanglé."""
    for x in (-3, 3):
        for s in (-1, 1):
            tube(k, "Bois", (x, s * 2.6, 0), (x, 0, 5.4), .3, .26, 7)
        tube(k, "Bois", (x, -1.6, 2), (x, 1.6, 2), .2, None, 6)
    nappe(k, "TissuRouge", lambda u, w: (-3.8 + 7.6 * w, 3.4 * math.sin((u - .5) * 2.4), 5.9 + 1.0 * math.cos((u - .5) * 2.8) - 2.4 * abs(2 * u - 1) ** 2), 14, 4, (0, 0, 1))
    nappe(k, "TissuRouge", lambda u, w: (-3.8 + 7.6 * w, 3.3 * math.sin((u - .5) * 2.4), 5.75 + 1.0 * math.cos((u - .5) * 2.8) - 2.4 * abs(2 * u - 1) ** 2), 14, 4, (0, 0, -1))
    for x in (-3.4, 3.4):
        D.tube(k, "BoisClair", [(x, -2, 5.6), (x, -1.2, 7.4), (x * 1.08, 0, 8.6), (x, 1.2, 7.4), (x, 2, 5.6)], .34, 8)
        bille(k, "Cuivre", (x * 1.1, 0, 9), .5, 10)
    for s in (-1, 1):
        bb(k, "Cuir", (0, s * 3.5, 3.6), (4.6, 1.5, 3.2), .5)
        bb(k, "Cuir", (0, s * 4.0, 4.6), (4.8, .8, 1.5), .3)
        tour(k, "Laiton", [(.35, 0), (.35, .2)], 10, TR(0, s * 4.4, 4.2, 0, 90 * s))
        for x in (-2.6, 2.6):
            tube(k, "Cuir", (x, s * 2.8, 5.6), (x, s * 3.1, 2.2), .16, None, 5)
    tour(k, "Laiton", [(.8, 0), (.65, .5), (.4, 1), (.1, 1.1)], 12, TR(4.4, 0, 6.6))
    k.col((0, 0, 3), (8, 8, 6))


@piece("heros")
def auge(k, L=60):
    """Abreuvoir de pierre à compartiments, traces d'eau, poteaux d'attache à anneaux."""
    for s in (-1, 1):
        bb(k, "GresLisse", (0, s * 3, 1.7), (L, 1.2, 3.4), .25)
    n = int(L / 15)
    for i in range(n + 1):
        x = -L / 2 + L * i / n
        bb(k, "GresLisse", (x, 0, 1.7), (1.4, 7, 3.4), .25)
        tour(k, "Bois", [(.6, 0), (.5, 7), (.7, 7.4), (.7, 8), (.2, 8.4)], 10, TR(x, 4.6))
        tore(k, "Cuivre", .8, .15, 0, 14, 5, TR(x, 3.9, 6, 0, 90))
    face(k, "Boue", [(-L / 2, -2.6, .8), (L / 2, -2.6, .8), (L / 2, 2.6, .8), (-L / 2, 2.6, .8)], (0, 0, 1))
    k.col((0, 0, 1.7), (L, 7.4, 3.4))


@piece("heros")
def balance(k, h=34):
    """Balance de péage : fléau de cuivre, plateaux suspendus, poids en forme de sablier."""
    tour(k, "GresLisse", [(8, 0), (8, 1.4), (6.6, 2), (6, 3.6), (6.4, 4)], 32)
    tour(k, "Cuivre", [(3, 4), (3.4, 5), (1.2, 7), (1, h * .5), (1.6, h * .52), (1, h * .55), (.8, h - 3), (1.8, h - 2), (.6, h)], 20)
    m = TR(0, 0, h - 2, 0, 0, 7)
    D.tube(k, "Cuivre", [m @ Vector((x, 0, 1.6 * math.cos(x / 18 * math.pi) - .8)) for x in range(-18, 19, 3)], lambda t: .9 - .9 * abs(t - .5), 10)
    tour(k, "Laiton", [(.1, -1), (2, -.8), (2, .8), (.1, 1)], 24, TR(0, 0, h - 2, 0, 90))
    for s in (-1, 1):
        o = m @ Vector((s * 18, 0, -.8))
        zp = o.z - 17
        for q in range(3):
            a = TAU * q / 3
            tube(k, "Cuivre", tuple(o), (o.x + 6.4 * math.cos(a), 6.4 * math.sin(a), zp), .14, None, 5)
        tour(k, "Cuivre", [(1, zp - 1.4), (4, zp - 1.1), (6.6, zp - .1), (6.8, zp + .2), (6.4, zp), (3.8, zp - .8), (.1, zp - 1)], 28, TR(o.x, 0))
        if s < 0:
            for q in range(3):
                bb(k, "Lin", (o.x + (-2, 2, 0)[q], (-1, -1, 2)[q], zp + .8), (3.4, 2.8, 2.4), .7)
        else:
            for q, e in enumerate((1.6, 1.1, .8)):
                tour(k, "Laiton", [(e, 0), (e, .2 * e), (.35 * e, 1.1 * e), (e, 2 * e), (e, 2.2 * e)], 14, TR(o.x + (-2, 1.6, 2.6)[q], (0, -2, 1.6)[q], zp - .7))
    k.col((0, 0, h * .4), (9, 9, h * .8))


@piece("heros")
def oeufs(k, v=0):
    """Ponte de scorpions : œufs de verre ambré à demi enfouis, coquilles ouvertes, filaments."""
    r = k.rng
    nappe(k, "Sable", lambda u, w: (13 * w * math.cos(TAU * u), 12 * w * math.sin(TAU * u), 3.2 * (1 - w) ** 1.2 * (.4 + .6 * min(1, 4 * w)) if w < 1 else -.1), 24, 6, (0, 0, 1), None, True)
    for q in range(11):
        a, d = r.uniform(0, TAU), 9 * math.sqrt(r.random())
        e = r.uniform(1.3, 2.6)
        m = TR(d * math.cos(a), d * math.sin(a), 1.4, r.uniform(0, 360), r.uniform(-24, 24), r.uniform(-24, 24))
        if r.random() < .7:
            tour(k, "VerreSable", [(.05, -1.1 * e), (.8 * e, -.6 * e), (e, .1 * e), (.82 * e, .8 * e), (.45 * e, 1.25 * e), (.03, 1.45 * e)], 16, m, bouchons=False)
            tour(k, "Ambre", [(.05, -.5 * e), (.42 * e, -.1 * e), (.3 * e, .5 * e), (.03, .8 * e)], 10, m, bouchons=False)
        else:
            dent = lambda a_, t, z: 1 if t < .8 else 1 + .10 * math.sin(a_ * 7)
            tour(k, "VerreSable", [(.05, -1.1 * e), (.8 * e, -.6 * e), (e, .1 * e), (1.0 * e, .5 * e)], 18, m, dent, bouchons=False)
            tour(k, "VerreSable", [(.92 * e, .48 * e), (.92 * e, .1 * e), (.72 * e, -.55 * e), (.05, -1.0 * e)], 18, m, dent, bouchons=False)
    for _ in range(12):
        a = r.uniform(0, TAU)
        D.tube(k, "Lin", [(4 * math.cos(a), 4 * math.sin(a), 3), (9 * math.cos(a + .3), 9 * math.sin(a + .3), 1.8), (13 * math.cos(a + .2), 13 * math.sin(a + .2), .1)], .09, 4)
    lampe(k, 0, 0, 5, 30, 1.0, (255, 170, 80))
    k.col((0, 0, 1.6), (15, 14, 3.2))


@piece("heros")
def ossements(k, v=0):
    """Côtes et vertèbres d'une grande bête, à demi enfouies."""
    r = k.rng
    n = 11
    ep = [Vector((-22 + 44 * i / n, 5 * math.sin(i * .45 + v), 7 - 5 * abs(i / n - .45) * 2)) for i in range(n + 1)]
    for i, p in enumerate(ep):
        tour(k, "Os", [(.9, -1.2), (1.5, -.9), (1.2, 0), (1.5, .9), (.9, 1.2)], 10, Matrix.Translation(p) @ TR(ry=90))
        bb(k, "Os", (p.x, p.y, p.z + 2), (.8, .5, 2.6), .2)
        if 1 < i < n - 1:
            R = 7.5 * (1 - .8 * abs(i / n - .45))
            for s in (-1, 1):
                if r.random() < .16:
                    continue
                D.tube(k, "Os", [p + Vector((0, s * .8, 0)), p + Vector((.6, s * R * .8, .8)), p + Vector((1.4, s * R * 1.05, -p.z * .45)), p + Vector((2.4, s * R * .8, -p.z * .98))], lambda t: .62 - .3 * t, 7)
    m = Matrix.Translation(ep[-1] + Vector((7, 0, -3))) @ TR(ry=20)
    tour(k, "Os", [(.6, -4), (1.6, -2.6), (2.6, 0), (2.9, 1.8), (2.2, 3.4), (.4, 4.2)], 16, m @ TR(ry=90) @ Matrix.Diagonal((.75, 1, 1, 1)))
    for s in (-1, 1):
        bille(k, "Noir", tuple(m @ Vector((.6, s * 1.9, 1.0))), .8, 10)
        D.tube(k, "Os", [m @ Vector((-1.6, s * 1.4, 1.6)), m @ Vector((-4, s * 4, 3.6)), m @ Vector((-2.4, s * 6, 6))], lambda t: .7 * (1 - .8 * t), 8)
    k.col((0, 0, 3), (40, 8, 6))


@piece("heros")
def sechoir(k):
    """Séchoir à tablettes : quatre étages de claies, tablettes crues alignées, seaux."""
    r = k.rng
    for x in (-13, 0, 13):
        for y in (-3, 3):
            bb(k, "Bois", (x, y, 7.5), (.8, .8, 15), .12)
    for j in range(4):
        z = 2.4 + 3.8 * j
        for y in (-2.4, -.8, .8, 2.4):
            tube(k, "BoisClair", (-13.4, y, z), (13.4, y, z), .2, None, 6)
        x = -12
        while x < 12:
            if r.random() < .9:
                tablette(k, (x + 1.4, r.uniform(-.4, .4), z + .55), (2.6, 4.4, .7), "Argile" if r.random() < .6 else "ArgileCrue", r.uniform(-6, 6), b=.16)
            x += 3.1
    tour(k, "BoisClair", [(1.4, 0), (1.7, 3), (1.6, 3), (1.4, 1.4), (.1, 1.4)], 16, TR(15.6, 2))
    k.col((0, 0, 7.5), (28, 7, 15))


@piece("heros")
def bassin_argile(k):
    """Fosse d'argile : margelle de briques, argile craquelée, empreintes, pelles, moules."""
    R = 17
    r = k.rng
    for i in range(26):
        a = TAU * i / 26
        bb(k, "Gres", (R * math.cos(a), R * math.sin(a), 1), (3.2, 3.9, 2 + r.uniform(-.2, .3)), .25, math.degrees(a))
        k.col((R * math.cos(a), R * math.sin(a), 1), (3.2, 4.4, 2), a)
    nappe(k, "ArgileCrue", lambda u, w: (16 * w * math.cos(TAU * u), 16 * w * math.sin(TAU * u), .8 + .5 * noise.noise(Vector((w * 4 * math.cos(TAU * u), w * 4 * math.sin(TAU * u), 3)))), 26, 8, (0, 0, 1), None, True)
    for q in range(5):
        a = q * 1.3
        tour(k, "Boue", [(1.7, 0), (1.4, 1.6), (.5, 2.4), (.05, 2.6)], 12, TR(8 * math.cos(a), 8 * math.sin(a), .8))
    m = TR(6, -4, 1.4, 30, 30)
    tube(k, "Bois", (0, 0, 0), (0, 0, 10), .25, None, 7, m)
    bb(k, "Fer", (0, 0, -1), (2.4, .3, 3), .1, 0, m)


@piece("heros")
def four_ruche(k):
    """Four ruche de 34 studs : dôme de briques, gueule en chaînette, braises, cheminée, rails de cuisson."""
    R, H = 21, 27
    c = arc_pts(12, 11, 4, 12)
    n = 40

    def dehors(a, z):
        t = max(0, min(1, z / H))
        q = R * (1 - t ** 2.2) ** .62 + 3 * t
        return (q * math.cos(a), q * math.sin(a), z)
    a_g = .36
    # dôme troué devant (vers -Y)
    for j in range(12):
        for i in range(n):
            a0, a1 = -math.pi / 2 + TAU * i / n, -math.pi / 2 + TAU * (i + 1) / n
            z0, z1 = H * j / 12, H * (j + 1) / 12
            mil = (a0 + a1) / 2 + math.pi / 2
            mil = min(abs(mil), abs(TAU - mil))
            if mil < a_g and z1 < 11.4:
                continue
            q = [dehors(a0, z0), dehors(a1, z0), dehors(a1, z1), dehors(a0, z1)]
            face(k, "Gres" if j % 4 else "GresSombre", q, (math.cos(a0), math.sin(a0), .3))
    for (xa, za), (xb, zb) in zip(c, c[1:]):
        quad(k, "GresSombre", (xa, -R - 2, za), (xa, -R + 8, za), (xb, -R + 8, zb), (xb, -R - 2, zb))
    bandeau_arc(k, "GresLisse", 0, c, 0, -R - 1.6, 2.8, 1.6)
    for s in (-1, 1):
        bb(k, "GresLisse", (s * 9.4, -R + 1.4, 5), (3.4, 8, 10), .4)
    paroi(k, "GresSombre", -11, 11, 0, 15.5, -R - 1.4, [(0, arc_pts(17.6, 13.8, 4, 12))])
    nappe(k, "Flamme", lambda u, w: (-6 + 12 * u, -R + 1 + 9 * w, .5 + 1.6 * abs(noise.noise(Vector((u * 5, w * 5, 1))))), 8, 6, (0, 0, 1))
    disque(k, "Noir", (0, -R + 9, 5), 9, 16, (0, -1, 0), TR(0, 0, 0)) if False else fond_arc(k, "Noir", 0, arc_pts(14, 12, 4, 10), 0, -R + 10.4)
    r = k.rng
    for q in range(6):
        flamme(k, r.uniform(-4, 4), -R + 4 + r.uniform(0, 4), .8, r.uniform(2.6, 5), .8)
    tour(k, "Gres", [(4, H - 2), (3.6, H + 6), (4.4, H + 6.4), (4.4, H + 7.4), (3, H + 7.4), (2.8, H)], 18, bouchons=False)
    for z in (6, 13, 20):
        q = Vector(dehors(0, z)).x + .3
        D.tube(k, "Cuivre", [(q * math.cos(a), q * math.sin(a), z) for a in (-math.pi / 2 + .5 + (TAU - 1.0) * i / 36 for i in range(37))], .45, 6)
    lampe(k, 0, -R - 6, 7, 56, 2.2, (255, 130, 60))
    k.col((0, 1, 12), (30, 30, 24))
    for s in (-1, 1):
        k.col((s * 13, -10, 8), (12, 16, 16))


@piece("heros")
def buches(k, v=0):
    """Pile de bois pétrifié : anneaux de croissance, veines de verre."""
    r = k.rng
    for j, n in enumerate((5, 4, 3)):
        for i in range(n):
            x, z = (i - (n - 1) / 2) * 3.5, 1.7 + j * 3
            rr = r.uniform(1.4, 1.75)
            m = TR(x, 0, z, 0, 90)
            L = r.uniform(5, 6.5)
            tour(k, "Bois", [(rr, -L), (rr * 1.04, -L * .3), (rr * .97, L * .4), (rr, L)], 11, m, lambda a, t, z_: 1 + .06 * math.sin(a * 5))
            for s in (-1, 1):
                for q, c in ((.95, "BoisClair"), (.6, "Bois"), (.3, "Ambre" if r.random() < .2 else "BoisClair")):
                    disque(k, c, (0, 0, s * (L + .03 * (1.2 - q) * 3)), rr * q, 11, (0, 0, s), m)
    k.col((0, 0, 4), (17, 12, 8))


@piece("heros")
def muret(k, L=46, R=112):
    """Muret d'arène courbe : lit de pierres, couronne de faïence, bornes."""
    a = L / R / 2
    n = 6
    f = lambda r_, u, z: (r_ * math.cos(-a + 2 * a * u), r_ * math.sin(-a + 2 * a * u), z)
    nappe(k, "Gres", lambda u, w: f(R - 2, u, 4 * w), n, 1, (-1, 0, 0))
    nappe(k, "Gres", lambda u, w: f(R + 2, u, 4 * w), n, 1, (1, 0, 0))
    nappe(k, "GresLisse", lambda u, w: f(R - 2.6 + 5.2 * w, u, 5), n, 1, (0, 0, 1))
    for r_, s in ((R - 2.6, -1), (R + 2.6, 1)):
        nappe(k, "Faience", lambda u, w: f(r_, u, 4 + w), n, 1, (s, 0, 0))
    nappe(k, "GresLisse", lambda u, w: f(R - 2.6 + 5.2 * w, u, 4), n, 1, (0, 0, -1))
    for s in (0, 1):
        x, y, _ = f(R, s, 0)
        tour(k, "GresLisse", [(3, 0), (3, .8), (2.2, 1.4), (1.6, 4.2), (2.8, 7), (2.8, 7.6), (.2, 9)], 18, TR(x, y))
    k.col((R, 0, 2.5), (6, L + 2, 5))


# --- niveau 2 -------------------------------------------------------------
@piece("heros")
def scribe_assis(k, v=0):
    """Scribe momifié assis en tailleur sur son socle, tablette sur les genoux, tête penchée ; bandelettes."""
    r = k.rng
    bb(k, "GresLisse", (0, 0, 2.4), (13, 12, 4.8), .4)
    bb(k, "Faience", (0, 0, 3.0), (13.1, 12.1, 1.4), .05)
    k.col((0, 0, 5), (13, 12, 10))
    m = TR(0, .6, 4.8)
    bande = lambda a, t, z: 1 + .035 * math.sin(z * 9 + a)
    tour(k, "Chair", [(2.7, 0), (2.9, .8), (2.2, 2.4), (2.0, 4), (2.5, 5.4), (2.3, 6.3), (.9, 7.0)], 24, m @ Matrix.Diagonal((1, .72, 1, 1)), bande)
    for s in (-1, 1):
        D.tube(k, "Chair", [m @ Vector(p) for p in ((s * 1.6, .2, .9), (s * 4.0, -1.4, 1.0), (s * 3.2, -3.4, .8), (s * -.4, -3.9, .7))], lambda t: 1.05 - .35 * t, 10)
        D.tube(k, "Chair", [m @ Vector(p) for p in ((s * 2.3, 0, 5.9), (s * 3.2, -1.0, 4.2), (s * 2.6, -2.6, 2.9), (s * 1.1, -3.4, 2.9))], lambda t: .74 - .3 * t, 10)
    t = m @ TR(0, -.9, 7.6, r.uniform(-10, 10), 24)
    tour(k, "Chair", [(.6, -.6), (.95, 0), (1.15, .9), (1.05, 1.8), (.6, 2.4), (.05, 2.6)], 18, t, bande)
    tore(k, "Cuivre", 1.12, .14, 1.5, 18, 5, t)
    for s in (-1, 1):
        bille(k, "Ambre", tuple(t @ Vector((s * .42, -1.0, .95))), .16, 6)
    tablette(k, (0, -3.6, 1.95), (3.8, 3.0, .5), "Argile", 0, 0, 14, mm=m)
    tube(k, "Cuivre", (.9, -3.6, 2.4), (1.6, -2.7, 4.2), .06, .1, 5, m)
    for _ in range(7):
        a = r.uniform(0, TAU)
        q = m @ Vector((2.6 * math.cos(a), 1.9 * math.sin(a), r.uniform(1, 5)))
        D.tube(k, "Lin", [q, q + Vector((.8 * math.cos(a), .8 * math.sin(a), -1.4)), q + Vector((1.2 * math.cos(a), 1.2 * math.sin(a), -3))], .14, 4)
    from archives_mobilier import flamme as _f
    for x in (-5, 5):
        tour(k, "Cuivre", [(.7, 4.8), (.9, 5.1), (.5, 5.5)], 10, TR(x, -4.6))
        _f(k, x, -4.6, 5.5, 1.1, .28)


@piece("heros")
def rouleau_geant(k, L=70):
    """Carte-rouleau longue de 70 studs déroulée au sol, deux bobines de cuivre, chemin tracé à l'encre bleue."""
    nappe(k, "Papier", lambda u, w: (-L / 2 + L * u, -8 + 16 * w, .18 + .25 * math.sin(u * 14) ** 2 * math.sin(math.pi * w) * .5), 28, 3, (0, 0, 1))
    pts = [(-L / 2 + 4 + (L - 8) * i / 24, 4.6 * math.sin(i * .6) + 1.4 * math.sin(i * 1.7)) for i in range(25)]
    for (xa, ya), (xb, yb) in zip(pts, pts[1:]):
        face(k, "Bleu", [(xa, ya - .3, .5), (xb, yb - .3, .5), (xb, yb + .3, .5), (xa, ya + .3, .5)], (0, 0, 1))
    for i, (x, y) in enumerate(pts[::4]):
        tour(k, "Cuivre", [(.8, .3), (.8, .7), (.2, .9)], 10, TR(x, y))
        for q in range(5):
            bb(k, "Noir", (x + 1.5 + q * .8, y + 2, .5), (.5, .8, .06), 0)
    for s in (-1, 1):
        rouleau(k, (s * (L / 2 + 1), -8.4, 2.4), (s * (L / 2 + 1), 8.4, 2.4), 2.2, "Papier", "Cuivre", None, 16)
        for y in (-9.6, 9.6):
            tour(k, "Cuivre", [(2.9, -.4), (3.1, 0), (2.9, .4)], 20, TR(s * (L / 2 + 1), y, 2.9, 0, 90))
        k.col((s * (L / 2 + 1), 0, 2.4), (5, 19, 4.8))


@piece("heros")
def panier(k, h=70, bas=8):
    """Nacelle à contrepoids : panier d'osier, cordes, poulie de cuivre, rouleaux."""
    tour(k, "Corde", [(3.4, bas), (4.2, bas + 1), (4.6, bas + 4), (4.9, bas + 4.4), (4.5, bas + 4.6), (4.0, bas + 1.4), (.1, bas + 1.2)], 20, None, lambda a, t, z: 1 + .03 * math.sin(a * 20))
    for i in range(4):
        a = TAU * i / 4 + .4
        tube(k, "Corde", (4.6 * math.cos(a), 4.6 * math.sin(a), bas + 4.4), (0, 0, bas + 13), .16, None, 5)
    tube(k, "Corde", (0, 0, bas + 13), (0, 0, h), .24, None, 6)
    tour(k, "Cuivre", [(1.2, -.8), (3.2, -.7), (2.6, 0), (3.2, .7), (1.2, .8)], 24, TR(2.6, 0, h, 0, 90))
    tube(k, "Corde", (5.2, 0, h), (5.2, 0, h * .6), .24, None, 6)
    tour(k, "GresSombre", [(.8, h * .6), (2.2, h * .6 - 1), (2.6, h * .6 - 5), (1.8, h * .6 - 6)][::-1], 14, TR(5.2))
    r = k.rng
    for _ in range(7):
        x, y = r.uniform(-2, 2), r.uniform(-2, 2)
        rouleau(k, (x, y, bas + 1.6), (x * 1.5, y * 1.5, bas + 7), .55, "Papier", "Cuivre", None, 6)
    k.col((0, 0, bas + 2.4), (8, 8, 4.8)) if bas < 6 else None


@piece("heros")
def four_verrier(k):
    """Grand four de verrier : tour côtelée de 62 studs, six gueules incandescentes, couronne de tuyaux."""
    R = 28
    tour(k, "GresLisse", [(R + 5, 0), (R + 5, 1.4), (R + 3.6, 2), (R + 3.6, 5), (R + 4.6, 5.6), (R + 4.6, 6.4), (R, 6.4)], 48, bouchons=False)
    tour(k, "Gres", [(R, 6), (R, 24), (R * 1.04, 25), (R * .94, 30), (R * .72, 38), (R * .46, 45), (R * .36, 52), (R * .34, 60), (R * .42, 62), (R * .42, 64), (R * .3, 64)], 48, None, lambda a, t, z: 1 + (.03 * abs(math.sin(a * 12)) if z > 25 else 0), bouchons=False)
    for z in (25, 38, 52):
        q = {25: R * 1.05, 38: R * .75, 52: R * .38}[z]
        tore(k, "Cuivre", q, 1.0, z, 48, 8)
    c = arc_pts(9, 9, 3.4, 12)
    for i in range(6):
        m = Matrix.Rotation(TAU * i / 6, 4, "Z")
        y = -R - 1.0
        paroi(k, "GresLisse", -7.4, 7.4, 6.4, 21, y, [(0, arc_pts(9, 9, 3.4, 12))], m) if False else None
        fond_arc(k, "Flamme", 0, c, 8, y - .2, m)
        fond_arc(k, "Jour", 0, arc_pts(5, 5.4, 2, 10), 8, y - .35, m)
        bandeau_arc(k, "GresLisse", 0, c, 8, y + 1.4, 2.4, 3.6, m)
        bandeau_arc(k, "Cuivre", 0, arc_pts(13.8, 11.9, 3.4, 12), 8, y + 1.4, .7, 3.9, m, .15)
        bb(k, "GresLisse", (0, y - 2.4, 7.2), (16, 5, 1.6), .3, 0, m)
        bb(k, "Fer", (0, y - 4.4, 8.2), (12, .5, .5), .1, 0, m)
        for q in (-4.6, 3.8):          # cannes et paraisons
            a = m @ Vector((q, y - 1, 9.2))
            b = m @ Vector((q * 1.3, y - 12, 7.2))
            tube(k, "Fer", tuple(a), tuple(b), .2, None, 6)
            bille(k, "VerreSable" if q > 0 else "VerreMer", tuple(a), 1.3, 14)
        p = m @ Vector((0, y - 9, 11))
        if i % 2 == 0:
            k.lumiere(tuple(p), (255, 130, 56), 60, 2.6)
    k.lumiere((0, 0, 74), (255, 170, 90), 60, 2)
    k.col((0, 0, 20), (R * 1.75, R * 1.75, 40))
    k.col((0, 0, 20), (R * 1.75, R * 1.75, 40), math.pi / 4)
    k.col((0, 0, 3.2), (R * 1.95, R * 1.95, 6.4), math.pi / 8)


@piece("heros")
def table_verrier(k, v=0):
    """Marbre de travail, pinces, cannes, bulles de verre de trois couleurs jamais finies."""
    r = k.rng
    bb(k, "GresLisse", (0, 0, 3.4), (16, 7, .9), .2)
    for x in (-6, 6):
        bb(k, "Gres", (x, 0, 1.5), (2.4, 5.4, 3), .3)
    for i in range(6):
        x = -6.6 + 2.6 * i
        e = r.uniform(.7, 1.3)
        c = ("VerreSable", "VerreMer", "Verre", "VerreVif")[(i + v) % 4]
        if i % 3 == 0:
            tour(k, c, [(.5 * e, 0), (1.0 * e, .5 * e), (1.1 * e, 1.3 * e), (.6 * e, 2.1 * e), (.3 * e, 2.6 * e), (.35 * e, 3.4 * e)], 16, TR(x, 1.2, 3.86))
        elif i % 3 == 1:
            m = TR(x, .8, 3.9, 0, 0, 0, e * .9)
            tour(k, c, [(.9, 0), (1, .6), (.2, 1.6), (.2, 1.8), (1, 2.8), (.9, 3.4)], 14, m)
        else:
            tube(k, "Fer", (x, -3, 4.1), (x + .6, 5, 4.1), .16, None, 6)
            bille(k, c, (x + .6, 5.4, 4.2), 1.2 * e, 14)
    for q in range(3):
        D.tube(k, "Fer", [(-5 + q * 4, -2.4, 4), (-4 + q * 4, -1.6, 4.05), (-2.6 + q * 4, -2.2, 4)], .1, 4)
    k.col((0, 0, 2), (16, 7, 4))


@piece("heros")
def casier_verre(k, v=0):
    """Casier de verriers : vases, ampoules et éclats rangés par couleur."""
    r = k.rng
    for x in (-14, 0, 14):
        bb(k, "Bois", (x, 0, 10), (.9, 5, 20), .12)
    for j in range(5):
        bb(k, "Bois", (0, 0, .6 + 4.8 * j), (28, 5, .6), .1)
    c = ("VerreSable", "VerreMer", "VerreVif", "Verre")
    for j in range(4):
        x = -12.6
        while x < 12.4:
            if abs(x) < 1.2:
                x += 1.6
            e = r.uniform(.6, 1.05)
            g = r.random()
            m = TR(x + e, r.uniform(-.8, .8), .9 + 4.8 * j)
            mt = c[(j + v) % 4]
            if g < .4:
                tour(k, mt, [(.5 * e, 0), (1.0 * e, .8 * e), (.9 * e, 1.6 * e), (.35 * e, 2.4 * e), (.5 * e, 3.2 * e)], 10, m)
            elif g < .7:
                tour(k, mt, [(.8 * e, 0), (.85 * e, .8 * e), (.18 * e, 1.7 * e), (.85 * e, 2.6 * e), (.8 * e, 3.4 * e)], 10, m)
            else:
                bille(k, mt, tuple(m @ Vector((0, 0, e))), e, 10)
            x += 2 * e + r.uniform(.3, 1.1)
    face(k, "Bois", [(-14, 2.4, 0), (14, 2.4, 0), (14, 2.4, 20), (-14, 2.4, 20)], (0, -1, 0))
    face(k, "Bois", [(-14, 2.5, 0), (14, 2.5, 0), (14, 2.5, 20), (-14, 2.5, 20)], (0, 1, 0))
    k.col((0, 0, 10), (29, 5.2, 20))


@piece("heros")
def coquille(k, v=0):
    """Moitié d'ampoule éclatée, couchée dans le sable, bord dentelé, sable répandu."""
    R = 9 + 3 * v
    dent = lambda a, t, z: 1 + (.10 * math.sin(a * 5 + v) + .07 * math.sin(a * 13)) * max(0, t - .75) * 4 * 0 + 0
    m = TR(0, 0, R * .55, 40 * v, 62)
    n = 30
    bord = [1 + .22 * math.sin(4 * TAU * i / n + v) + .12 * math.sin(9 * TAU * i / n) for i in range(n)]

    def f(u, w, d=0):
        i = round(u * n) % n
        t = w * bord[i] * .8
        q = (R - d) * math.sin(min(1.45, t * 1.7 + .12)) ** .8
        return (q * math.cos(TAU * u), q * math.sin(TAU * u), R * 1.5 * t - R * .6)
    nappe(k, "Verre", f, n, 10, lambda p: Vector((p.x, p.y, -.4)), m, True)
    nappe(k, "Verre", lambda u, w: f(u, w, .5), n, 10, lambda p: Vector((-p.x, -p.y, .4)), m, True)
    tour(k, "Cuivre", [(R * .16, -R * .75), (R * .3, -R * .7), (R * .3, -R * .5), (R * .2, -R * .45)], 18, m)
    nappe(k, "Sable", lambda u, w: (R * 1.3 * w * math.cos(TAU * u), -R * .9 + R * 1.3 * w * math.sin(TAU * u), R * .34 * (1 - w) ** 1.4 if w < 1 else -.1), 20, 5, (0, 0, 1), None, True)
    r = k.rng
    for _ in range(9):
        a, q = r.uniform(0, TAU), R * r.uniform(.9, 1.7)
        p = Vector((q * math.cos(a), q * math.sin(a), .3))
        e = r.uniform(.6, 1.6)
        for s in (1, -1):
            face(k, "VerreVif", [p, p + Vector((e, .3 * e, .1)), p + Vector((.3 * e, .4 * e, e * 1.2))], (0, s, 0))
    k.col((0, 0, R * .5), (R * 1.5, R * 1.5, R))


@piece("heros")
def jardin_sec(k, R=70):
    """Sable ratissé en anneaux autour d'une aiguille : la salle du silence."""
    nr = 60
    nappe(k, "Sable", lambda u, w: (R * w * math.cos(TAU * u), R * w * math.sin(TAU * u), .18 + (.34 * (.5 + .5 * math.cos(w * R * 1.35)) if 0 < w < 1 else 0)), 48, nr, (0, 0, 1), None, True)
    tour(k, "GresLisse", [(R + 2, 0), (R + 2, .7), (R + 1.4, 1), (R, 1), (R - .3, .3)], 64, bouchons=False)


# --- niveau 3 -------------------------------------------------------------
@piece("heros")
def barque(k, v=0):
    """Barque à fond rond couchée sur la vase : bordés, membrures, banc, rame, proue enroulée."""
    L, l, h = 13, 3.6, 3.4

    def coque_(u, w, d=0):
        s = 2 * u - 1
        lar = l * (1 - abs(s) ** 2.4)
        a = (w - .5) * math.pi
        return (L * s, (lar - d) * math.sin(a), h - (h - d) * math.cos(a) * (1 - .25 * s * s) + 1.7 * abs(s) ** 3)
    m = TR(0, 0, .3, 0, 20 if v == 0 else -26)
    nappe(k, "Planche", coque_, 20, 10, lambda p: Vector((0, p.y, p.z - h - 1)), m)
    nappe(k, "BoisGris", lambda u, w: coque_(u, w, .25), 20, 10, lambda p: Vector((0, -p.y, h + 1 - p.z)), m)
    for w in (0, 1):
        D.tube(k, "Bois", [m @ Vector(coque_(i / 20, w)) for i in range(21)], .24, 6)
    for i in range(3, 18, 3):
        D.tube(k, "Bois", [m @ Vector(coque_(i / 20, j / 10, .3)) for j in range(11)], .2, 5)
    for x in (-4, 2.6):
        bb(k, "BoisClair", (x, 0, h - .5), (1.6, 6, .3), .06, 0, m)
    for s in (-1, 1):
        D.tube(k, "Bois", [m @ Vector((s * (L + q * math.cos(a) - 1.2), 0, h + 1.9 + q * math.sin(a))) for a, q in ((-1.4 + .5 * i, 1.7 - .16 * i) for i in range(9))], lambda t: .5 - .25 * t, 7)
    tube(k, "BoisClair", (-7, 5.4, .3), (6, 6.6, .5), .2, None, 6)
    bb(k, "BoisClair", (7.6, 6.7, .5), (3.4, 1.4, .25), .08, 6)
    k.col((0, 0, 2.2), (22, 6.4, 4.4))


@piece("heros")
def regle_eau(k, h=60):
    """Colonne-mesure : fût octogonal, anneaux de cuivre datés, flotteur resté tout en bas."""
    tour(k, "GresLisse", [(9, 0), (9, 1), (7.6, 1.6), (7.6, 3), (5, 4)], 8)
    tour(k, "GresLisse", [(4.4, 4), (4.0, h)], 8)
    tour(k, "Cuivre", [(4, h), (5.6, h + 1), (5.6, h + 2), (3, h + 4), (.1, h + 9)], 16)
    n = 10
    for i in range(n):
        z = 8 + (h - 12) * i / (n - 1)
        tore(k, "Cuivre", 4.7, .4, z, 28, 6)
        for q in range(4):
            m = TR(0, 0, z + 1.4, 45 + 90 * q)
            bb(k, "Cuivre", (4.5, 0, 0), (.3, 2.6, 1.5), .06, 0, m)
    for q in (0, 180):
        tube(k, "Cuivre", (5.4 * (1 if q else -1), 0, 4), (5.4 * (1 if q else -1), 0, h - 1), .22, None, 6)
    tour(k, "Turquoise", [(5.2, 5), (6.6, 5.4), (6.6, 6.6), (5.2, 7)], 24, bouchons=False)
    k.col((0, 0, h / 2), (9, 9, h))
    k.col((0, 0, 1.5), (16, 16, 3))


@piece("heros")
def quai(k, L=80):
    """Quai de pierre : parement, anneaux, bornes, échelle de fer ; L le long de X, dessus à 5."""
    bb(k, "Gres", (0, 0, 2.2), (L, 24, 4.4), .3)
    bb(k, "GresLisse", (0, 0, 4.7), (L + .6, 25, .9), .25)
    for i in range(int(L / 20)):
        x = -L / 2 + 10 + 20 * i
        tour(k, "GresLisse", [(1.7, 5.1), (1.7, 5.6), (1.1, 6.2), (1.2, 7.8), (1.8, 8.2), (1.8, 8.8), (.2, 9.4)], 14, TR(x, -10))
        tore(k, "Cuivre", 1.2, .22, 0, 16, 6, TR(x + 10, -12.4, 3, 0, 90))
        D.tube(k, "Corde", [(x, -10, 6.8), (x + 3, -13.4, 4), (x + 4, -15, .3)], .22, 5)
    k.col((0, 0, 2.6), (L, 25, 5.2))
    k.col_rampe((L / 2 + 10, 0, 0), (L / 2, 0, 5.15), 22, 1)
    for i in range(5):
        bb(k, "GresLisse", (L / 2 + 1 + 2 * i, 0, (5 - i) / 2 - .2), (2.1, 22, 4.8 - i), .1)


@piece("heros")
def gueule_ver(k, R=16):
    """Galerie de ver : arche de sable vitrifié, anneaux, noir au fond, bourrelet de déblais."""
    for i in range(6):
        e = 1 - .07 * i
        c = [(R * e * math.cos(math.pi * j / 18), R * e * math.sin(math.pi * j / 18)) for j in range(19)]
        y = i * 3.4
        D.tube(k, "Roche" if i % 2 else "Strates", [(x * (1 + .04 * math.sin(j * 2 + i)), y, z + .4 * math.sin(j * 1.7 + i)) for j, (x, z) in enumerate(c)], 2.3 - .15 * i, 8)
    face(k, "Noir", [(R * .72 * math.cos(math.pi * j / 18), 17.4, R * .72 * math.sin(math.pi * j / 18)) for j in range(19)], (0, -1, 0))
    nappe(k, "Sable", lambda u, w: ((R + 12) * math.cos(math.pi * u) * (.62 + .38 * w), -1 + 21 * (1 - abs(2 * u - 1) * .2) - 24 * w * math.sin(math.pi * u) * .9, (R * 1.12 * math.sin(math.pi * u)) * (1 - w) ** 1.2 - .1), 24, 8, (0, 0, 1)) if False else None
    nappe(k, "Sable", lambda u, w: ((R + 1 + 13 * w) * math.cos(math.pi * u), 10 + 9 * math.sin(math.pi * u) * 0 + (w - .2) * 9 * math.cos(math.pi * u) ** 2, (R + 2.4) * math.sin(math.pi * u) * (1 - w) ** .9 - .1), 26, 8, lambda p: Vector((p.x, 0, p.z + 1)))
    k.col((0, 14, R * .5), (R * 2, 12, R))
    for s in (-1, 1):
        k.col((s * (R + 3), 4, 5), (9, 18, 10))


@piece("heros")
def entonnoir(k, R=62):
    """Cratère du siphon : lèvre de sable haute de 9 studs, spirale qui descend vers un trou noir."""
    def f(u, w):
        q = R * (1.25 - 1.18 * w)
        a = TAU * u + 1.6 * w
        t = q / R
        z = 9 * math.exp(-((t - .86) / .20) ** 2) + (.0 if t > .3 else 0) + .7 * math.sin(3 * a + 9 * t) * math.exp(-((t - .8) / .3) ** 2)
        return (q * math.cos(a), q * math.sin(a), max(-.05, z) + (.25 if t < .8 else 0) if w > 0 else -.3)
    nappe(k, "Sable", f, 56, 20, (0, 0, 1), None, True)
    disque(k, "Noir", (0, 0, .5), R * .30, 32)
    for i in range(3):
        tore(k, "Strates", R * (.12 + .09 * i), 1.0 - .2 * i, .4, 32, 6)
    for i in range(16):
        a = TAU * i / 16
        if i % 4 == 0:
            continue
        k.col_rampe((R * 1.2 * math.cos(a), R * 1.2 * math.sin(a), 0), (R * .88 * math.cos(a), R * .88 * math.sin(a), 8.4), R * .42, 2)
        k.col_rampe((R * .55 * math.cos(a), R * .55 * math.sin(a), 0), (R * .86 * math.cos(a), R * .86 * math.sin(a), 8.4), R * .36, 2)


@piece("heros")
def arbre_verre(k, v=0):
    """Arbre foudroyé devenu verre : tronc torsadé de sable fondu, branches fourchues, feuilles et fruits de verre."""
    r = k.rng
    H = (40, 32, 48)[v % 3]

    def branche(p, d, L, e, prof):
        pts = [p]
        q = p
        dd = Vector(d)
        for i in range(5):
            dd = (dd + Vector((r.uniform(-.28, .28), r.uniform(-.28, .28), r.uniform(-.05, .22)))).normalized()
            q = q + dd * L / 5
            pts.append(q)
        D.tube(k, "VerreSable" if prof < 1 else "VerreMer", pts, lambda t: e * (1 - .55 * t), 8 if prof < 1 else 6)
        if prof < 2:
            for s in range(3 if prof == 0 else 2):
                i = (5, 4, 3)[s] if prof == 0 else (5, 3)[s]
                a = r.uniform(0, TAU)
                nd = (dd * .55 + Vector((math.cos(a), math.sin(a), r.uniform(.2, .7)))).normalized()
                branche(pts[i], nd, L * r.uniform(.55, .75), e * .52, prof + 1)
        else:
            bouts.append(q)
            bouts.append(pts[3])
    bouts = []
    D.tube(k, "VerreSable", [(3.6 * (1 - t) * .3 * math.cos(t * 7), 3.6 * (1 - t) * .3 * math.sin(t * 7), H * .42 * t) for t in (i / 10 for i in range(11))], lambda t: 3.4 * (1 - .5 * t) + 1.4 * max(0, .15 - t) * 8, 12)
    for s in range(3):
        a = TAU * s / 3 + r.uniform(-.4, .4)
        branche(Vector((0, 0, H * .40)), (math.cos(a) * .8, math.sin(a) * .8, .8), H * .36, 1.7, 0)
    for s in range(5):
        a = TAU * s / 5
        D.tube(k, "VerreSable", [(1.6 * math.cos(a), 1.6 * math.sin(a), 2), (5 * math.cos(a + .2), 5 * math.sin(a + .2), .8), (8.5 * math.cos(a + .5), 8.5 * math.sin(a + .5), -.2)], lambda t: 1.3 * (1 - .75 * t), 7)
    bm = k.bm("VerreVif")
    for b in bouts:
        for _ in range(20):
            d = Vector((r.gauss(0, 1), r.gauss(0, 1), r.gauss(0, .8)))
            p = b + d * 1.9
            ax = (d.normalized() + Vector((0, 0, r.uniform(-.8, .2)))).normalized()
            co = ax.cross(Vector((r.uniform(-1, 1), r.uniform(-1, 1), .3))).normalized()
            t = r.uniform(1.1, 2.1)
            no = ax.cross(co) * .12 * t
            vs = [p, p + ax * t * .5 + co * t * .3, p + ax * t, p + ax * t * .5 - co * t * .3]
            face(k, "VerreVif", [x + no for x in vs], no)
            face(k, "VerreVif", [x - no * .2 for x in vs], -no)
        if r.random() < .45:
            tour(k, "Ambre", [(.05, -1.0), (.5, -.7), (.62, -.2), (.4, .3), (.08, .6)], 10, Matrix.Translation(b + Vector((0, 0, -1.6))))
    lampe(k, 0, 0, H * .62, 50, 1.2, (170, 226, 214)) if v % 2 == 0 else None
    k.col((0, 0, H * .3), (7, 7, H * .6))


@piece("heros")
def jardiniere(k, v=0):
    """Jardinière de faïence : herbes, fleurs et arbustes vitrifiés."""
    r = k.rng
    L, l = 24, 9
    for s in (-1, 1):
        bb(k, "GresLisse", (0, s * l / 2, 1.6), (L, 1.4, 3.2), .25)
        bb(k, "GresLisse", (s * L / 2, 0, 1.6), (1.4, l + 1.4, 3.2), .25)
        quad(k, "Faience", *((-L / 2, s * (l / 2 + .75), .7), (L / 2, s * (l / 2 + .75), .7), (L / 2, s * (l / 2 + .75), 2.6), (-L / 2, s * (l / 2 + .75), 2.6))[::(1 if s < 0 else -1)])
    nappe(k, "Sable", lambda u, w: (-L / 2 + L * u, -l / 2 + l * w, 2.5 + .5 * noise.noise(Vector((u * 5, w * 3, v)))), 10, 5, (0, 0, 1))
    for _ in range(46):
        x, y = r.uniform(-L / 2 + 1, L / 2 - 1), r.uniform(-l / 2 + 1, l / 2 - 1)
        h = r.uniform(2, 6)
        a, q = r.uniform(0, TAU), r.uniform(.4, 1.8)
        p = Vector((x, y, 2.4))
        b = p + Vector((q * math.cos(a), q * math.sin(a), h))
        c = Vector((-math.sin(a), math.cos(a), 0)) * .22
        mil = p.lerp(b, .55) + Vector((0, 0, .5))
        for s in (1, -1):
            face(k, "VerreMer", [p - c, p + c, mil + c * .8, mil - c * .8], Vector((math.cos(a), math.sin(a), 0)) * s)
            face(k, "VerreMer", [mil - c * .8, mil + c * .8, b], Vector((math.cos(a), math.sin(a), .1)) * s)
    for _ in range(8):
        x, y, h = r.uniform(-L / 2 + 2, L / 2 - 2), r.uniform(-3, 3), r.uniform(4, 7)
        tube(k, "VerreMer", (x, y, 2.4), (x + .4, y, 2.4 + h), .13, .08, 5)
        for q in range(6):
            a = TAU * q / 6
            for s in (1, -1):
                face(k, "VerreSable" if v else "VerreVif", [(x + .4, y, 2.4 + h), (x + .4 + .9 * math.cos(a - .3), y + .9 * math.sin(a - .3), 2.9 + h), (x + .4 + 1.5 * math.cos(a), y + 1.5 * math.sin(a), 2.7 + h), (x + .4 + .9 * math.cos(a + .3), y + .9 * math.sin(a + .3), 2.9 + h)], (0, 0, s))
        bille(k, "Ambre", (x + .4, y, 2.6 + h), .35, 8)
    k.col((0, 0, 2), (L + 1.5, l + 1.5, 4))


@piece("heros")
def kiosque(k):
    """Kiosque de cuivre patiné : huit colonnettes, dôme ajouré, banc rond et bassin de verre."""
    R = 22
    for i in range(8):
        a = TAU * i / 8
        m = TR(R * math.cos(a), R * math.sin(a))
        tour(k, "Patine", [(1.6, 0), (1.6, 1), (.8, 1.8), (.5, 10), (.9, 10.6), (.5, 11.2), (.8, 21), (1.8, 23)], 12, m)
        k.col((R * math.cos(a), R * math.sin(a), 11), (2.4, 2.4, 22))
        b = TAU * (i + 1) / 8
        n = 8
        pts = []
        for j in range(n + 1):
            t = -1 + 2 * j / n
            c = a + (b - a) * j / n
            pts.append((R * math.cos(c), R * math.sin(c), 19 + chainette(t, 2, 6)[1]))
        D.tube(k, "Patine", pts, .55, 6)
        D.tube(k, "Patine", [(R * math.cos(a) * q, R * math.sin(a) * q, z) for q, z in ((1, 25), (.94, 30), (.76, 35), (.45, 39), (.12, 41.5))], .7, 7)
        for q, z in ((.97, 28), (.84, 33), (.6, 37.2), (.3, 40.2)):
            D.tube(k, "Patine", [(R * q * math.cos(a), R * q * math.sin(a), z), (R * q * math.cos(a + .39) * .99, R * q * math.sin(a + .39) * .99, z + .3), (R * q * math.cos(b), R * q * math.sin(b), z)], .28, 5, bouts=False)
        for j in range(3):
            q0, z0, q1, z1 = ((.97, 28, .84, 33), (.84, 33, .6, 37.2), (.6, 37.2, .3, 40.2))[j]
            if (i + j) % 3 == 0:
                continue
            pp = [(R * q * math.cos(c), R * q * math.sin(c), z) for q, z, c in ((q0, z0, a), (q0, z0, b), (q1, z1, b), (q1, z1, a))]
            for s in (1, -1):
                face(k, "VerreMer", pp, (s * math.cos(a), s * math.sin(a), s))
    tore(k, "Patine", R, 1.1, 25, 48, 8)
    tour(k, "Cuivre", [(2, 41), (2.4, 42), (.8, 43), (1.4, 45), (.4, 47), (.05, 51)], 16)
    tour(k, "GresLisse", [(R + 3, 0), (R + 3, .5), (R + 2.4, .8), (.1, .8)], 48)
    k.col((0, 0, .4), (2 * R, 2 * R, .8))


@piece("heros")
def casier_graines(k, v=0):
    """Meuble à graines : soixante tiroirs étiquetés, certains ouverts, bocaux de verre dessus."""
    r = k.rng
    bb(k, "Bois", (0, 0, 9), (26, 5, 18), .2)
    for j in range(7):
        for i in range(9):
            x, z = -11.4 + 2.85 * i, 1.9 + 2.3 * j
            o = r.uniform(.8, 2.2) if r.random() < .12 else .25
            bb(k, "BoisClair", (x, -2.5 - o / 2, z), (2.5, o + .2, 2.0), .08)
            bille(k, "Cuivre", (x, -2.7 - o, z - .3), .24, 6)
            quad(k, "Papier", (x - .7, -2.62 - o, z + .2), (x + .7, -2.62 - o, z + .2), (x + .7, -2.62 - o, z + .75), (x - .7, -2.62 - o, z + .75))
    for i in range(7):
        x = -11 + 3.6 * i
        tour(k, "Verre", [(1, 18.1), (1.2, 18.6), (1.2, 20.6), (.7, 21.3), (.75, 21.8)], 12, TR(x))
        tour(k, ("Vert", "VerreSable", "Sable")[i % 3], [(.9, 18.2), (1.0, 18.6), (1.0, 19.4 + .4 * (i % 3)), (.1, 19.8 + .4 * (i % 3))], 10, TR(x))
        tour(k, "Cuivre", [(.8, 21.7), (.85, 22), (.2, 22.5)], 10, TR(x))
    k.col((0, -.4, 9), (26, 6, 18))


@piece("heros")
def cloche_serre(k, v=0):
    """Petite serre de cuivre : armature en chaînette, vitres brisées, plants desséchés."""
    r = k.rng
    L, w, h = 26, 15, 15
    for i in range(6):
        x = -L / 2 + L * i / 5
        D.tube(k, "Patine", [(x, *chainette(-1 + 2 * j / 12, w, h)) for j in range(13)], .4, 7)
    for j in (1, 3, 6, 9, 11):
        y, z = chainette(-1 + 2 * j / 12, w, h)
        tube(k, "Patine", (-L / 2, y, z), (L / 2, y, z), .22, None, 5)
    js = (0, 3, 6, 9, 12)
    for i in range(5):
        for a, b in zip(js, js[1:]):
            if r.random() < .38:
                continue
            x0, x1 = -L / 2 + L * i / 5, -L / 2 + L * (i + 1) / 5
            (ya, za), (yb, zb) = chainette(-1 + 2 * a / 12, w, h), chainette(-1 + 2 * b / 12, w, h)
            for s in (1, -1):
                face(k, "Verre", [(x0, ya, za), (x1, ya, za), (x1, yb, zb), (x0, yb, zb)], (0, s * (ya + yb), s * 6))
    bb(k, "Gres", (0, 0, 1), (L - 3, 7, 2), .2)
    face(k, "Boue", [(-L / 2 + 2, -3, 2.05), (L / 2 - 2, -3, 2.05), (L / 2 - 2, 3, 2.05), (-L / 2 + 2, 3, 2.05)], (0, 0, 1))
    for _ in range(12):
        x, y = r.uniform(-10, 10), r.uniform(-2.6, 2.6)
        D.tube(k, "BoisGris", [(x, y, 2), (x + r.uniform(-1, 1), y, 4), (x + r.uniform(-2, 2), y + r.uniform(-1, 1), 3.4 + r.uniform(0, 3))], .14, 5)
    k.col((0, 0, h * .4), (L, w * .85, h * .8))


@piece("heros")
def bassin_oracle(k):
    """Bassin de l'oracle : gradins de faïence, eau noire, serpent de cuivre enroulé qui crache la vapeur."""
    for i, (R, h) in enumerate(((46, 1), (41, 2), (36, 3))):
        tour(k, "GresLisse", [(R, h - 1), (R, h - .25), (R - .3, h)], 64, bouchons=False)
        nappe(k, "Faience", lambda u, w: ((R + .05) * math.cos(TAU * u), (R + .05) * math.sin(TAU * u), h - .8 + .5 * w), 64, 1, lambda p: Vector((p.x, p.y, 0)), None, True)
        disque(k, "GresLisse", (0, 0, h), R - .3, 64, r0=R - 6)
        k.col((0, 0, h - .5), (R * 1.8, R * 1.8, 1))
    disque(k, "Bleu", (0, 0, 2.2), 30.4, 48)
    nappe(k, "GresLisse", lambda u, w: (30 * math.cos(TAU * u), 30 * math.sin(TAU * u), 2.2 + .8 * w), 48, 1, lambda p: Vector((-p.x, -p.y, 0)), None, True)
    nappe(k, "Eau", lambda u, w: (30 * w * math.cos(TAU * u), 30 * w * math.sin(TAU * u), 2.7 + .10 * math.sin(w * 30)), 40, 12, (0, 0, 1), None, True)
    n = 90
    pts = []
    for i in range(n + 1):
        t = i / n
        a = t * TAU * 3.1
        q = 13 * (1 - t) ** .6 + 3.4
        z = 3 + 17 * t ** 1.15
        pts.append((q * math.cos(a), q * math.sin(a), z))
    e = Vector(pts[-1])
    pts += [tuple(e + Vector((-1.4, -2.6, 2.2))), tuple(e + Vector((-1.6, -5.6, 3.2))), tuple(e + Vector((-1.6, -8.2, 2.2)))]
    D.tube(k, "Patine", pts, lambda t: 1.9 * min(1, t * 7 + .1) * (1 - .15 * t), 12)
    c = e + Vector((-1.5, -6, 3.4))
    for s in (-1, 1):       # collerette du cobra
        nappe(k, "Cuivre", lambda u, w: tuple(c + Vector((s * (5.2 * math.sin(math.pi * w) ** .7) * u, 2.0 * u * u + (.2 if s else 0), 4 - 10 * w))), 6, 10, (0, -1, 0))
        nappe(k, "Cuivre", lambda u, w: tuple(c + Vector((s * (5.2 * math.sin(math.pi * w) ** .7) * u, 2.0 * u * u + .4, 4 - 10 * w))), 6, 10, (0, 1, 0))
        bille(k, "Ambre", tuple(e + Vector((-1.6 + s * 1.2, -8.2, 3.2))), .5, 10)
    lampe(k, 0, 0, 26, 56, 1.6, (150, 220, 214))
    k.col((0, 0, 10), (24, 24, 20))


# --- niveau 4 -------------------------------------------------------------
@piece("heros")
def tete(k, v=0, m="Strates"):
    """Tête géante de 34 studs, taillée dans le grès. v = 0 presque finie, 1 = moitié brute, 2 = fendue."""
    R, H = 12.5, 32.0

    def f(a, z):
        """a = 0 devant (-Y) ; rend le rayon."""
        t = z / H
        base = R * (1 - abs(2 * (t - .56)) ** 2.6 * .55) * (.80 + .2 * min(1, t * 2.4))
        c = math.cos(a)
        av = max(0, c) ** 1.5
        g = lambda x, x0, l: math.exp(-((x - x0) / l) ** 2)
        q = base * (1.10 if c < 0 else 1.0)
        q += av * (3.4 * g(a, 0, .16) * (g(t, .47, .075) + .55 * g(t, .57, .09)))                       # nez
        q += av * (1.5 * (g(a, .36, .28) + g(a, -.36, .28)) * g(t, .655, .035))                        # arcades
        q -= av * (2.1 * (g(a, .38, .19) + g(a, -.38, .19)) * g(t, .59, .042))                         # orbites
        q += av * (.9 * (g(a, .38, .13) + g(a, -.38, .13)) * g(t, .585, .022))                          # paupières
        q += av * (1.35 * g(a, 0, .34) * (g(t, .325, .022) + 1.1 * g(t, .28, .024)))                    # lèvres
        q -= av * (.9 * g(a, 0, .30) * g(t, .302, .010))
        q += av * (1.7 * g(a, 0, .34) * g(t, .165, .055))                                                # menton
        q += av * (1.0 * (g(a, .72, .22) + g(a, -.72, .22)) * g(t, .46, .09))                           # pommettes
        q += 1.5 * (g(a, 1.62, .13) + g(a, -1.62, .13)) * g(t, .53, .085)                               # oreilles
        return q
    nu, nv = 72, 44
    r = k.rng

    def pt(u, w):
        a = TAU * u - math.pi
        z = H * w
        q = f(a, min(H * .985, max(.4, z)))
        if v == 1 and a > .10 + .25 * math.sin(z * .6):       # côté encore brut
            q = max(q + 1.2, R * 1.12) + 1.1 * noise.noise(Vector((a * 3, z * .3, 2)))
        if v == 2:
            q += .5 * noise.noise(Vector((a * 4, z * .4, 5)))
        if w >= 1:
            q = .02
        return (q * math.sin(a), -q * math.cos(a) * 1.08, z)
    nappe(k, m, pt, nu, nv, lambda p: Vector((p.x, p.y, (p.z - 16) * .3)))
    if v != 1:
        for z0, dz in ((H * .74, 2.4), (H * .80, 1.0)):       # bandeau de cuivre
            D.tube(k, "Cuivre", [((f(a, z0) + .4) * math.sin(a), -(f(a, z0) + .4) * 1.08 * math.cos(a), z0) for a in (TAU * i / 48 - math.pi for i in range(49))], .55, 6)
    if v == 2:
        D.tube(k, "Noir", [((f(.5 + .1 * math.sin(i), 3 + 2.5 * i) + .05) * math.sin(.5 + .13 * math.sin(i * 1.7)), -(f(.5, 3 + 2.5 * i) + .05) * 1.08 * math.cos(.5 + .13 * math.sin(i * 1.7)), 3 + 2.5 * i) for i in range(12)], .3, 5)
    k.col((0, 0, H * .48), (R * 1.7, R * 1.9, H * .96))


@piece("heros")
def colosse_brut(k, v=0):
    """Colosse à demi dégagé de son bloc : tête et épaules finies, corps pris dans la pierre, coins et cordes."""
    r = k.rng
    W, P_, H = 34, 26, 62

    def bloc_(x, y, z, l, p, h, s):
        nappe(k, "Roche", lambda u, w: _tour_rect(u, l, p, z + h * w, x, y, s, w), 32, 7, lambda q: Vector((q.x - x, q.y - y, 0)), None, True)
        face(k, "Roche", [_tour_rect(i / 32, l, p, z + h, x, y, s, 1) for i in range(32)], (0, 0, 1))

    def _tour_rect(u, l, p, z, x, y, s, w):
        a = TAU * u
        c, q = math.cos(a), math.sin(a)
        e = min(l / 2 / max(abs(c), 1e-6), p / 2 / max(abs(q), 1e-6))
        d = 1 + .06 * noise.noise(Vector((c * 3 + s, q * 3, z * .12)))
        return (x + e * c * d, y + e * q * d, z)
    bloc_(0, 3, 0, W + 8, P_, 16, 1)
    bloc_(0, 4, 16, W, P_ - 6, 24, 5)
    # torse dégagé
    tour(k, "Strates", [(13, 14), (12, 26), (15, 38), (18, 46), (15, 51), (7, 54), (5, 57)], 32, TR(0, 0) @ Matrix.Diagonal((1, .62, 1, 1)), lambda a, t, z: 1 + .03 * math.sin(a * 6) * (z < 40))
    for s in (-1, 1):
        D.tube(k, "Strates", [(s * 16, 0, 46), (s * 21, -2, 38), (s * 19, -8, 28), (s * 9, -13, 25), (s * 3, -13.5, 26)], lambda t: 5.0 - 1.6 * t, 14)
        for f in range(4):
            D.tube(k, "Strates", [(s * 4, -13.6, 24 + 1.5 * f), (s * 1, -15.4, 24 + 1.5 * f), (s * -1.4, -15.6, 24.2 + 1.5 * f)], 1.0, 8)
    for q in range(16):
        a = r.uniform(-1.2, 1.2)
        bb(k, "BoisClair", (W / 2 * math.sin(a) * 1.1, -10 - 1.6 * math.cos(a), r.uniform(4, 15)), (1.2, 3, .7), .1, r.uniform(-20, 20))
    for z in (20, 33):
        D.tube(k, "Corde", [((W / 2 + 1.6) * c * min(1.12, 1 / max(abs(c), abs(q_))), 4 + (P_ / 2 - 1) * q_ * min(1.12, 1 / max(abs(c), abs(q_))), z + .8 * math.sin(3 * a)) for a in (TAU * i / 32 for i in range(33)) for c, q_ in ((math.cos(a), math.sin(a)),)], .4, 6)
    k.col((0, 3, 24), (W + 4, P_ - 2, 48))


@piece("heros")
def echafaudage(k, h=48):
    """Échafaudage de 30 x 12 : perches liées, planchers, échelles, seau, poulie."""
    r = k.rng
    n = int(h / 14)
    for x in (-15, 0, 15):
        for y in (-5, 5):
            tube(k, "Bois", (x + r.uniform(-.4, .4), y, 0), (x + r.uniform(-.4, .4), y, h + r.uniform(1, 5)), .45, .36, 7)
    for j in range(1, n + 1):
        z = 14 * j
        for y in (-5, 5):
            tube(k, "Bois", (-17, y, z - .7), (17, y, z - .7 + r.uniform(-.3, .3)), .34, None, 6)
        for q in range(7):
            if r.random() < .08:
                continue
            bb(k, "BoisGris", (r.uniform(-.6, .6), -4.6 + 1.5 * q, z), (33, 1.35, .35), .06, r.uniform(-.5, .5))
        tube(k, "Bois", (-15, -5, z - 13), (0, -5, z - 1), .26, None, 6)
        tube(k, "Bois", (15, 5, z - 13), (0, 5, z - 1), .26, None, 6)
        for x in (-15, 0, 15):
            for y in (-5, 5):
                tore(k, "Corde", .6, .22, z - .7, 10, 5, TR(x, y))
        x = -9 if j % 2 else 9
        for s in (-1, 1):
            tube(k, "BoisClair", (x + s, -5.6, z - 14), (x + s, -3.6, z + 2), .2, None, 6)
        for i in range(8):
            tube(k, "BoisClair", (x - 1, -5.6 + .25 * i, z - 13 + 1.8 * i), (x + 1, -5.6 + .25 * i, z - 13 + 1.8 * i), .13, None, 5)
    tour(k, "BoisClair", [(1.1, 0), (1.4, 2.4), (1.2, 2.4), (1, .5), (.05, .5)], 12, TR(6, 1, 14.3))
    k.col((0, 0, h / 2), (32, 11, h))


@piece("heros")
def grue(k):
    """Grue de levage à roue : mât, flèche, tambour marché, bloc suspendu."""
    bb(k, "Bois", (0, 0, 1), (22, 22, 2), .3)
    for s in (-1, 1):
        tube(k, "Bois", (s * 9, -8, 2), (0, 0, 34), 1.0, .8, 8)
        tube(k, "Bois", (s * 9, 8, 2), (0, 0, 34), 1.0, .8, 8)
    tube(k, "Bois", (0, 0, 2), (0, 0, 44), 1.8, 1.3, 10)
    tube(k, "Bois", (0, 8, 30), (0, -34, 56), 1.3, .9, 8)
    for a, b in (((0, 0, 44), (0, -30, 53.4)), ((0, 0, 44), (0, 8, 30))):
        tube(k, "Corde", a, b, .35, None, 6)
    m = TR(0, 9, 13, 90, 90)
    for z in (-3, 3):
        tore(k, "Bois", 10, .7, z, 32, 6, m)
        for i in range(8):
            a = TAU * i / 8
            tube(k, "Bois", (0, 0, z), (10 * math.cos(a), 10 * math.sin(a), z), .4, None, 6, m)
    for i in range(28):
        a = TAU * i / 28
        bb(k, "BoisGris", (9.4 * math.cos(a), 9.4 * math.sin(a), 0), (.4, 1.9, 6), .06, math.degrees(a), m)
    tour(k, "Cuivre", [(1.4, -1), (2.6, -.9), (2, 0), (2.6, .9), (1.4, 1)], 18, TR(0, -34, 55, 90, 90))
    tube(k, "Corde", (0, -35.8, 55), (0, -35.8, 26), .4, None, 6)
    for x in (-5, 5):
        for y in (-4, 4):
            tube(k, "Corde", (0, -35.8, 26), (x, -35.8 + y, 18), .28, None, 5)
    bb(k, "Strates", (0, -35.8, 12), (12, 10, 12), .8)
    tore(k, "Corde", 6.4, .3, 12, 24, 5, TR(0, -35.8))
    k.col((0, 2, 12), (22, 24, 24))


@piece("heros")
def bloc_taille(k, v=0):
    """Blocs équarris sur rouleaux de bois, traits de sciage, masse et ciseaux."""
    r = k.rng
    t = ((16, 11, 9), (12, 12, 13), (20, 9, 7))[v % 3]
    for i in range(4):
        tube(k, "BoisClair", (-t[0] * .4 + t[0] * .27 * i, -t[1] / 2 - 2, .8), (-t[0] * .4 + t[0] * .27 * i, t[1] / 2 + 2, .8), .8, None, 9)
    bb(k, "Strates", (0, 0, 1.7 + t[2] / 2), t, .6, 0, None, 2)
    for i in range(3):
        bb(k, "Noir", (-t[0] * .25 + t[0] * .25 * i, 0, 1.75 + t[2]), (.16, t[1] * .98, .1), 0)
    for i in range(5):
        bb(k, "BoisClair", (-t[0] * .3 + t[0] * .15 * i, -t[1] / 2 - .2, 1.7 + t[2] * .7), (.7, 1.4, .5), .08)
    tube(k, "Bois", (t[0] / 2 + 2, -3, .4), (t[0] / 2 + 3, 3, .6), .28, None, 7)
    bb(k, "Fer", (t[0] / 2 + 3.1, 3.4, .9), (3, 1.6, 1.6), .2, 10)
    k.col((0, 0, t[2] / 2 + .8), (t[0], t[1], t[2] + 1.7))


@piece("heros")
def geant_couche(k):
    """Le Colosse Couché : 190 studs de pierre à demi pris dans le sable, bras replié sous la tête, genou levé."""
    m = "Strates"
    f = lambda a, t, z: 1 + .04 * noise.noise(Vector((math.cos(a) * 2, math.sin(a) * 2, z * .1)))
    D.tube(k, m, [(-18, 4, 6), (0, 2, 13), (24, 0, 11), (44, 0, 8)], lambda t: (13 + 9 * math.sin(math.pi * min(1, t * 1.35 + .12))), 22)     # torse
    D.tube(k, m, [(40, 6, 8), (58, 10, 26), (72, 13, 34)], lambda t: 12 - 3.4 * t, 18)     # cuisse levée
    D.tube(k, m, [(72, 13, 34), (84, 14, 18), (92, 15, 0)], lambda t: 9.4 - 2 * t, 18)
    bille(k, m, (72, 13, 34), 9.6, 20)
    D.tube(k, m, [(40, -8, 5), (68, -14, 5), (98, -17, 3)], lambda t: 11 - 4 * t, 18)     # jambe allongée
    D.tube(k, m, [(-12, -14, 12), (4, -30, 9), (26, -36, 4), (38, -33, 2)], lambda t: 7.6 - 2.4 * t, 16)   # bras tendu
    for i in range(4):
        a = -.5 + .3 * i
        D.tube(k, m, [(38, -33, 2.4), (45 + 2 * math.cos(a), -33 + 7 * math.sin(a), 3.6), (50 + 3 * math.cos(a), -33 + 11 * math.sin(a), 1.6)], lambda t: 2.3 - .7 * t, 10)
    D.tube(k, m, [(-14, 16, 12), (-26, 26, 6), (-42, 14, 3), (-46, 4, 2)], lambda t: 7.4 - 2 * t, 16)
    for x, y, e in ((22, 0, 1), (2, 2, 1.15)):
        tore(k, "Cuivre", 21.4 * e if x < 10 else 21, 1.1, 0, 40, 6, TR(x, y, 11, 0, 0, 90))
    for i in range(9):           # fissures éclairées
        D.tube(k, "Ambre", [(-6 + 5 * i + 1.6 * math.sin(i * 3 + j), -19.4 + 1.8 * abs(j - 2) + (0 if i in (3, 4, 5) else 3), 6 + 4 * j) for j in range(5)], .35, 4) if i % 2 == 0 else 0
    k.col((12, 0, 11), (74, 34, 22))
    k.col((66, 11, 14), (30, 18, 28))
    k.col((70, -13, 5), (60, 18, 12))
    k.col((14, -30, 5), (46, 14, 10))


@piece("heros")
def paravent(k, v=0):
    """Panneau de chicane, 40 x 26 : miroir de cuivre d'un côté, porte peinte de l'autre."""
    c = arc_pts(34, 25, 14, 16)
    bb(k, "GresLisse", (0, 0, 1), (40, 5, 2), .3)
    for s in (-1, 1):
        m = TR(0, 0, 0, 0 if s < 0 else 180)
        fond_arc(k, "Laiton" if s < 0 else "Bleu", 0, c, 2, -1.0, m)
        bandeau_arc(k, "Cuivre", 0, c, 2, -.9, 1.7, .9, m, .3)
        if s > 0:                # fausse porte
            quad(k, "TissuRouge", (-9, -1.15, 2), (9, -1.15, 2), (9, -1.15, 20), (-9, -1.15, 20), m)
            for x in (-4.6, 4.6):
                for z in (6.4, 14.8):
                    bb(k, "Laiton", (x, -1.2, z), (7, .3, 7), .1, 0, m)
                    bb(k, "Bleu", (x, -1.35, z), (5.4, .25, 5.4), .1, 0, m)
            tore(k, "Laiton", 1.1, .2, 0, 16, 5, m @ TR(1.6, -1.6, 10.6, 0, 90))
    cc = arc_pts(37.4, 26.6, 14, 16)
    for (xa, za), (xb, zb) in zip(cc, cc[1:]):
        quad(k, "GresLisse", (xb, -.9, 2 + zb), (xb, .9, 2 + zb), (xa, .9, 2 + za), (xa, -.9, 2 + za))
    for x in (-18.6, 18.6):
        tour(k, "GresLisse", [(2.4, 0), (2.4, 2.4), (1.3, 9), (2.0, 17), (2.4, 18), (.2, 21)], 16, TR(x))
    k.col((0, 0, 14), (40, 3, 28))


@piece("heros")
def cornet(k, v=0):
    """Cornet de cuivre sur pied : pavillon évasé de 14 studs, col spiralé, anneau de verre."""
    n = 40
    pts = []
    for i in range(n + 1):
        t = i / n
        if t < .55:
            a = t / .55 * TAU * 1.25
            q = 4 + 2.4 * t
            pts.append((0, q * math.sin(a) * .9, 12 + q * math.cos(a) - 2))
        else:
            e = (t - .55) / .45
            pts.append((0, pts[21][1] - 0 + (-13 * e) + 0, pts[21][2] + 9 * e))
    pts[22:] = [tuple(Vector(pts[21]).lerp(Vector((0, -15, 24)), ((i - 21) / (n - 21)))) for i in range(22, n + 1)]
    D.tube(k, "Cuivre", pts, lambda t: .7 + 1.0 * t + (6.4 * ((t - .7) / .3) ** 2.4 if t > .7 else 0), 22, bouts=False)
    b, d = Vector(pts[-1]), (Vector(pts[-1]) - Vector(pts[-2])).normalized()
    m = Matrix.Translation(b) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
    tore(k, "Laiton", 8.1, .5, 0, 36, 7, m)
    tour(k, "Noir", [(.1, -7), (1.9, -6.4), (4.4, -2.6), (7.9, -.1)][::-1], 28, m, bouchons=False)
    tour(k, "GresLisse", [(6, 0), (6, 1), (4.6, 1.6), (3.6, 4), (1.8, 6), (1.6, 8)], 24)
    for a in range(3):
        q = TAU * a / 3
        tube(k, "Cuivre", (1.4 * math.cos(q), 1.4 * math.sin(q), 7), (0, 3 * math.sin(q), 10), .4, None, 6)
    k.col((0, -2, 9), (9, 14, 18))


@piece("heros")
def estrade(k):
    """Estrade de la sphinge : trois degrés, lit de coussins géants, arche de cuivre, lampes et livres rendus."""
    for i, (l, p, h) in enumerate(((120, 70, 2), (100, 56, 4), (80, 42, 6))):
        bb(k, "GresLisse", (0, 0, h - 1), (l, p, 2), .4)
        bb(k, "Faience", (0, 0, h - 1), (l + .1, p + .1, .9), .05)
        k.col((0, 0, h - 1), (l, p, 2))
        if i == 0:
            k.col_rampe((0, -p / 2 - 8, 0), (0, -21, 6.02), 60, 1)
            for q in range(6):
                bb(k, "GresLisse", (0, -p / 2 - 7 + 3.7 * q, (q + 1) / 2 - .05), (60, 3.8, q + 1), .1)
    nappe(k, "TapisB", lambda u, w: (-30 + 60 * u, -16 + 32 * w, 6.1), 1, 1, (0, 0, 1))
    from archives_mobilier import _coussin
    for q, (x, y, t, c) in enumerate(((0, 6, 13, "TissuBleu"), (-22, 4, 8, "TissuRouge"), (22, 5, 9, "TissuRouge"), (-10, -8, 6, "Lin"), (13, -9, 6, "Lin"))):
        for s in (1, -1):
            nappe(k, c, lambda u, w: tuple(Vector(_coussin(u, w, t, s)) * 1 + Vector((0, 0, (s * .7 * 3 if abs(2 * u - 1) < .98 and abs(2 * w - 1) < .98 else 0)))), 14, 14, (0, 0, s), TR(x, y, 9.4, 12 * q))
    c = arc_pts(74, 62, 18, 28)
    D.tube(k, "Cuivre", [(x, 18, z + 6) for x, z in c], 1.9, 10)
    D.tube(k, "Laiton", [(x * .9, 18, z * .93 + 6) for x, z in c], .9, 8)
    for i in range(3, 26, 2):
        x, z = c[i]
        tour(k, "Cuivre", [(.2, 0), (1.3, .5), (1.4, 1)], 10, TR(x * .9, 18, z * .93 + 6 - 6))
        tour(k, "Ambre", [(1.0, 1), (1.1, 1.6), (.3, 2.6), (1.0, 3.6), (.05, 4.4)], 10, TR(x * .9, 18, z * .93 + 6 - 6))
        tube(k, "Cuivre", (x * .9, 18, z * .93 + 4), (x * .9, 18, z * .93 + 6), .15, None, 4)
    lampe(k, 0, 4, 34, 60, 2.0)


@piece("heros")
def plateau_suspendu(k, L=70):
    """Plateau du contrepoids : dalle ronde de 40 studs pendue à quatre chaînes, bloc gravé dessus. z = 0 au plafond."""
    tour(k, "Cuivre", [(18, -L - 3), (20, -L - 2), (20.6, -L), (19.4, -L + .4)], 44)
    disque(k, "GresLisse", (0, 0, -L + .42), 19.4, 40)
    bb(k, "Strates", (0, 0, -L + 8), (16, 16, 15), .7, 20)
    bb(k, "Cuivre", (0, 0, -L + 8), (16.6, 16.6, 2), .2, 20)
    for i in range(4):
        a = TAU * i / 4 + .4
        D.tube(k, "Cuivre", [(19 * math.cos(a), 19 * math.sin(a), -L), (9 * math.cos(a), 9 * math.sin(a), -L * .5), (2 * math.cos(a), 2 * math.sin(a), -4)], .7, 7)
    tour(k, "Cuivre", [(1, -5), (4, -4), (4, -1), (6, 0)], 20)


@piece("heros")
def enclume(k):
    """Établi muré : enclume, foyer mort, marteaux au râtelier, une épée laissée au milieu du travail."""
    tour(k, "Bois", [(3.4, 0), (3.2, 3)], 12, TR(-6))
    bb(k, "Fer", (-6, 0, 3.6), (4.2, 2.4, 1.2), .2)
    bb(k, "Fer", (-6, 0, 4.7), (3, 1.5, 1.2), .2)
    bb(k, "Fer", (-6, 0, 5.7), (6, 2.8, 1.2), .2)
    D.tube(k, "Fer", [(-9, 0, 5.8), (-11, 0, 5.9), (-13, 0, 6.1)], lambda t: 1.1 * (1 - .85 * t), 10)
    bb(k, "Laiton", (-4.8, .2, 6.5), (6.4, .9, .24), .08, 12)
    bb(k, "Gres", (7, 3, 3), (12, 10, 6), .4)
    nappe(k, "Noir", lambda u, w: (2.4 + 9.2 * u, -.6 + 7.2 * w, 6.2 + .7 * noise.noise(Vector((u * 6, w * 6, 1)))), 8, 8, (0, 0, 1))
    D.tube(k, "Cuivre", [(3, 7.6, 6), (3.6, 7.8, 15), (7, 8, 21), (10.4, 7.8, 15), (11, 7.6, 6)], 1.0, 8)
    for i in range(4):
        x = -9 + 2.2 * i
        tube(k, "Bois", (x, 7.4, 6), (x, 7.4, 11), .22, None, 7)
        bb(k, "Fer", (x, 7.4, 11.4), (1.8, 1.2, 1.1), .15)
    bb(k, "Bois", (-6, 7.8, 9.4), (10, .8, 1), .15)
    k.col((-6, 0, 3), (8, 4, 6))
    k.col((7, 3, 3), (12, 10, 6))
    k.col((-6, 7.6, 6), (10, 2, 12))


@piece("heros")
def contrats(k):
    """Mur mobile de contrats : douze plaques de cuivre pendues, sceaux de verre ; une plaque retournée."""
    r = k.rng
    for x in (-13, 13):
        tour(k, "Bois", [(1.4, 0), (1.4, 1), (.6, 1.8), (.5, 17), (1, 18)], 12, TR(x))
    bb(k, "Bois", (0, 0, 17.6), (30, 1.2, 1.2), .2)
    for i in range(12):
        x, z = -10.4 + 4.15 * (i % 6), 13 - 7 * (i // 6)
        tube(k, "Corde", (x, 0, 17.4), (x, 0, z + 2.8), .08, None, 4)
        m = TR(x, 0, z, r.uniform(-9, 9), 0, r.uniform(-3, 3))
        bb(k, "Cuivre" if i != 8 else "Patine", (0, 0, 0), (3.5, .3, 5.4), .1, 0, m)
        if i != 8:
            quad(k, "Ecrit", (-1.5, -.2, -1.8), (1.5, -.2, -1.8), (1.5, -.2, 2.4), (-1.5, -.2, 2.4), m)
            tour(k, ("VerreVif", "Ambre")[i % 2], [(.05, .5), (.5, .35), (.6, 0)], 12, m @ TR(0, -.2, -2.2, 0, 90))
    k.col((0, 0, 9), (28, 2, 18))


@piece("heros")
def lampes_gardiens(k, n=5):
    """Gradins de lampes à huile, une par gardien : certaines allumées, la plupart mortes."""
    r = k.rng
    for j in range(4):
        bb(k, "GresLisse", (0, 3 * j, 1.2 + 1.3 * j), (30, 3.2, 2.4 + 2.6 * j), .2)
        for i in range(11):
            x = -13.6 + 2.72 * i + r.uniform(-.2, .2)
            z = 2.4 + 2.6 * j
            m = TR(x, 3 * j, z, r.uniform(-40, 40))
            tour(k, "Cuivre", [(.4, 0), (.75, .3), (.8, .6), (.4, .9), (.3, .8)], 10, m)
            D.tube(k, "Cuivre", [m @ Vector((0, -.6, .55)), m @ Vector((0, -1.2, .8))], .2, 5)
            if r.random() < .3:
                flamme(k, x, 3 * j - .6, z + .8, 1.2, .26)
        k.col((0, 3 * j, 1.2 + 1.3 * j), (30, 3.2, 2.4 + 2.6 * j))
    lampe(k, 0, -2, 11, 44, 1.6, (255, 176, 96))


@piece("heros")
def herse(k):
    """Herse de cuivre relevée, chaînes, tambour ; laisse 15 studs de passage."""
    for x in (-15, 15):
        bb(k, "GresLisse", (x, 0, 22), (5, 6, 44), .4)
        k.col((x, 0, 22), (5, 6, 44))
    bb(k, "GresLisse", (0, 0, 43), (36, 7, 5), .4)
    for i in range(7):
        x = -10.8 + 3.6 * i
        tube(k, "Cuivre", (x, 0, 17), (x, 0, 40), .55, None, 8)
        tour(k, "Cuivre", [(.02, 14.8), (.7, 17), (.55, 17.4)], 8, TR(x))
    for z in (20, 26, 32, 38):
        bb(k, "Cuivre", (0, 0, z), (25, 1.0, 1.4), .2)
    tour(k, "Laiton", [(.1, -.8), (3.4, -.5), (3.4, .5), (.1, .8)], 28, TR(0, -.8, 29, 0, 90))
    tour(k, "Bois", [(2, -12), (2, 12)], 16, TR(0, 0, 47.6, 0, 0, 90))


@piece("heros")
def tresor(k, v=0):
    """Monceau : plaques gravées, sabliers d'apparat, jetons de cuivre, coupes."""
    r = k.rng
    nappe(k, "Laiton", lambda u, w: (9 * w * math.cos(TAU * u), 8 * w * math.sin(TAU * u), 4.4 * (1 - w) ** 1.1 * (1 + .2 * noise.noise(Vector((u * 9, w * 6, v)))) if w < 1 else -.1), 26, 7, (0, 0, 1), None, True)
    for _ in range(60):
        a, q = r.uniform(0, TAU), 9.4 * math.sqrt(r.random())
        z = 4.4 * max(0, 1 - q / 9) ** 1.1 + .15
        tour(k, "Laiton" if r.random() < .7 else "Cuivre", [(.7, 0), (.7, .16)], 9, TR(q * math.cos(a), q * math.sin(a) * .9, z, 0, r.uniform(-40, 40), r.uniform(-40, 40)))
    for _ in range(6):
        a, q = r.uniform(0, TAU), r.uniform(2, 7)
        tablette(k, (q * math.cos(a), q * math.sin(a), 4.6 * (1 - q / 9) + 1.4), (3, .3, 4), "Cuivre", r.uniform(0, 180), r.uniform(-30, 30), r.uniform(-40, 40))
    for q, (x, y) in enumerate(((3, -4), (-4, 3), (0, 1))):
        m = TR(x, y, 3 + q * .8, 0, r.uniform(-30, 30), r.uniform(-30, 30), .32)
        for z in (0, 14.6):
            tour(k, "Cuivre", [(5, z), (5.4, z + .6), (5, z + 1.4)], 14, m)
        verre_sablier(k, 13, 4, 1.5, m, "Verre", .4, 14)
    for _ in range(5):
        a, q = r.uniform(0, TAU), r.uniform(4, 9)
        bille(k, ("VerreVif", "Ambre", "VerreMer")[_ % 3], (q * math.cos(a), q * math.sin(a), 1.4), .7, 8)
    k.col((0, 0, 1.8), (12, 11, 3.6))


@piece("heros")
def trone_tablettes(k):
    """Siège du gardien : escalier de tablettes empilées, dossier en éventail de plaques, livre clos au pied."""
    r = k.rng
    for i, (l, p, h) in enumerate(((60, 36, 3), (48, 28, 6), (36, 20, 9))):
        bb(k, "GresLisse", (0, 0, h - 1.5), (l, p, 3), .4)
        k.col((0, 0, h - 1.5), (l, p, 3))
        x = -l / 2 + 2
        while x < l / 2 - 2:
            w = r.uniform(2.4, 4.4)
            tablette(k, (x + w / 2, -p / 2 - .4, h - 1.5), (w * .94, 1, 2.7), "Argile", 0, r.uniform(-2, 2))
            x += w
    for i in range(15):
        a = math.radians(-78 + 156 * i / 14)
        L = 34 if i % 2 == 0 else 28
        m = Matrix.Translation((0, 7, 13)) @ Matrix.Rotation(a, 4, "Y")
        tablette(k, (0, 0, L / 2 + 5), (4.6 + (i % 2), 1.0, L), "Argile" if i % 2 else "Ecrit", mm=m)
        bb(k, "Cuivre", (0, -.2, L + 5.6), (5.6, 1.4, 1), .2, 0, m)
    bb(k, "GresLisse", (0, 1, 12), (14, 10, 6), .5)
    for s in (-1, 1):
        bb(k, "GresLisse", (s * 8.6, 0, 14), (3.6, 11, 10), .5)
        m = TR(s * 8.6, -4, 19, 0, 0, 0, .34)
        for z in (0, 14.6):
            tour(k, "Cuivre", [(5, z), (5.4, z + .6), (5, z + 1.4)], 16, m)
        verre_sablier(k, 13, 4, 1.5, m, "Verre", .4, 14)
    k.col((0, 6, 18), (22, 8, 30))
    lampe(k, 0, -12, 26, 60, 2.2)


@piece("heros")
def abri(k, v=0):
    """Abri d'arène : pan de mur courbe de 24 x 17, éclaté, assez large pour quatre joueurs."""
    r = k.rng
    n = 9
    haut_ = [17 - 4 * abs(math.sin(i * 1.9 + v * 2)) - (5 if i in (0, n - 1) else 0) for i in range(n + 1)]
    f = lambda i, d, z: ((60 + d) * math.sin((i / n - .5) * .42), 60 - (60 + d) * math.cos((i / n - .5) * .42), z)
    for i in range(n):
        ha, hb = haut_[i], haut_[i + 1]
        quad(k, "Gres", f(i, 2.4, 0), f(i + 1, 2.4, 0), f(i + 1, 2.4, hb), f(i, 2.4, ha))
        quad(k, "GresLisse", f(i + 1, -2.4, 0), f(i, -2.4, 0), f(i, -2.4, ha), f(i + 1, -2.4, hb))
        quad(k, "GresSombre", f(i, 2.4, ha), f(i + 1, 2.4, hb), f(i + 1, -2.4, hb), f(i, -2.4, ha))
        quad(k, "Faience", f(i, 2.5, 8), f(i + 1, 2.5, 8), f(i + 1, 2.5, 10.4), f(i, 2.5, 10.4)) if min(ha, hb) > 10.5 else None
    for i, s in ((0, -1), (n, 1)):
        face(k, "GresSombre", [f(i, 2.4, 0), f(i, -2.4, 0), f(i, -2.4, haut_[i]), f(i, 2.4, haut_[i])], (s, 0, 0))
    for _ in range(9):
        x = r.uniform(-15, 15)
        bb(k, "Gres", (x, r.uniform(-7, 8), .8), (r.uniform(2, 4), r.uniform(1.6, 3), 1.8), .25, r.uniform(0, 180))
    k.col((0, 0, 7.5), (25, 6, 15))


@piece("heros")
def astrolabe(k, R=52):
    """Grande sphère armillaire du vestibule : cinq anneaux gradués, soleil d'ambre, lunes de verre. z = 0 au centre."""
    def anneau(r, l, m, mm, n=72):
        for e, s in ((r, 1), (r - 1.1, -1)):
            nappe(k, m, lambda u, w: (e * math.cos(TAU * u), e * math.sin(TAU * u), -l / 2 + l * w), n, 1, lambda p: Vector((s * p.x, s * p.y, 0)), mm, True)
        for z, s in ((l / 2, 1), (-l / 2, -1)):
            disque(k, "Laiton", (0, 0, z), r, n, (0, 0, s), mm, r - 1.1)
        for i in range(24):
            a = TAU * i / 24
            bb(k, "Laiton", ((r + .25) * math.cos(a), (r + .25) * math.sin(a), 0), (.7, .5 if i % 6 else 1.2, l * (.55 if i % 2 else .9)), .06, math.degrees(a), mm)
    anneau(R, 4.4, "Cuivre", TR(0, 0, 0, 0, 0, 0))
    anneau(R * .96, 3.4, "Cuivre", TR(0, 0, 0, 20, 62))
    anneau(R * .90, 3.0, "Patine", TR(0, 0, 0, 80, 74))
    anneau(R * .66, 2.8, "Cuivre", TR(0, 0, 0, 40, 28))
    anneau(R * .46, 2.4, "Patine", TR(0, 0, 0, 120, -40))
    bille(k, "Ambre", (0, 0, 0), 7.5, 24)
    for i in range(16):
        a = TAU * i / 16
        d = Vector((math.cos(a), math.sin(a), 0))
        n_ = Vector((-d.y, d.x, 0))
        l = 15 if i % 2 == 0 else 11.5
        for s in (1, -1):
            face(k, "Laiton", [d * 7.2 + n_ * 1.5, d * l, d * 7.2 - n_ * 1.5], (0, 0, s))
    for q, (r, a, z, e, m) in enumerate(((.66, .6, 9, 2.6, "VerreVif"), (.46, 2.4, -7, 2.0, "VerreSable"), (.90, 4.0, 14, 3.2, "VerreMer"), (.66, 3.6, -12, 1.8, "VerreVif"), (.9, 5.4, -9, 2.4, "VerreSable"))):
        c = Vector((R * r * math.cos(a), R * r * math.sin(a), z))
        bille(k, m, tuple(c), e, 14)
        tore(k, "Laiton", e * 1.5, .22, 0, 20, 5, Matrix.Translation(c) @ TR(0, 0, 0, 0, 24))
    for i in range(4):
        a = TAU * i / 4 + .5
        D.tube(k, "Cuivre", [(R * math.cos(a), R * math.sin(a), 0), (R * .55 * math.cos(a), R * .55 * math.sin(a), 38), (0, 0, 64)], .7, 7)
    tube(k, "Cuivre", (0, 0, 6), (0, 0, 104), .8, None, 8)
    for i in range(8):
        a = TAU * i / 8
        c = (R * math.cos(a), R * math.sin(a))
        tour(k, "Cuivre", [(.3, -3.4), (1.6, -2.8), (1.8, -2.2)], 10, TR(*c))
        tour(k, "Ambre", [(1.3, -9), (1.4, -8), (.36, -6.4), (.36, -6.1), (1.4, -4.4), (1.3, -3.4)][::1], 10, TR(*c))
        tour(k, "Cuivre", [(.2, -10.6), (1.6, -9.6), (1.4, -9)], 10, TR(*c))
    lampe(k, 0, 0, -14, 60, 3.0)
