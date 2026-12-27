"""Temple-Colosse : pièces d'architecture. Trame M = 80 ; parements d'un seul côté (face vers -Y, dos à y = 0).

Langage : ouvertures en trapèze, chaînages clairs, agrafes de bronze en queue d'aronde, chapiteaux en enclume,
anneau ouvert en trois, chevrons de marteau, joints ambrés très rares.
"""
from temple_colosse_base import *  # noqa: F401,F403

M = 80.0
FAMILLES = {"v": ("Verte", "Relief"), "g": ("Grise", "Frise")}
TRI4 = [(0, 1, 2, 3)]


def pan(k, mat, pts):
    """Quadrilatère ou polygone plat (sens direct vu de face)."""
    k.met(mat, Maille(pts, [tuple(range(len(pts)))]))


def pilastre(k, fond, x0, x1, h=50, y=-6.4):
    """Demi-pilastre légèrement fruité, base, collier de bronze et tête en enclume."""
    c, l = (x0 + x1) / 2, (x1 - x0) / 2
    k.met("Claire", bloc(x0, x1, y - 1.4, 0, 0, 4.6, .4))
    k.met(fond, extrude([(c - l, 4.6), (c + l, 4.6), (c + l * .9, h - 8), (c - l * .9, h - 8)], y, 0, .5))
    k.met("Claire", extrude([(c - l * .9, h - 8), (c + l * .9, h - 8), (c + l * 1.12, h - 4.6), (c + l * 1.12, h - 3), (c - l * 1.12, h - 3), (c - l * 1.12, h - 4.6)], y - 1.6, 0, .4))
    k.met("Bronze", bloc(c - l * .96, c + l * .96, y - .5, y + .6, h - 12.2, h - 9.8, .35))


def cadre(k, mat, x0, x1, z0, z1, w=1.6, y0=-4, s=1.0):
    """Encadrement mouluré en relief sur le mur."""
    prof = [(0, 0), (.25 * s, .1 * w), (s, .3 * w), (s, .7 * w), (.25 * s, .9 * w), (0, w)]
    q, V, F = len(prof), [], []
    for x, z, sx, sz in ((x0, z0, 1, 1), (x1, z0, -1, 1), (x1, z1, -1, -1), (x0, z1, 1, -1)):
        V += [(x + sx * b, y0 - a, z + sz * b) for a, b in prof]
    for i in range(4):
        for j in range(q - 1):
            F.append((i * q + j, ((i + 1) % 4) * q + j, ((i + 1) % 4) * q + j + 1, i * q + j + 1))
    k.met(mat, Maille(V, F))


def gardien2d(h, a=1.0):
    """Silhouette de gardien aux bras ouverts, pieds à z = 0."""
    u = h / 30
    d = [(.8, 0), (4.6, 0), (4.8, 1.4), (4.0, 2.4), (4.2, 7.5), (4.8, 12.6), (3.9, 13.6), (5.6, 18.4), (6.4, 19.4),
         (9.6, 16.6 + a), (13.6, 13.4 + 2.2 * a), (14.9, 12.2 + 2.6 * a), (16.6, 13.4 + 2.6 * a), (15.0, 15.8 + 2.6 * a), (11.2, 19.6 + a), (8.4, 23.0), (5.4, 23.8),
         (2.6, 23.6), (2.5, 24.4), (3.1, 25.8), (2.9, 28.4), (1.6, 30.0)]
    return [(x * u, z * u) for x, z in d] + [(-x * u, z * u) for x, z in d[::-1]] + [(-.8 * u, 11 * u), (.8 * u, 11 * u)]


def bonhomme2d(h, geste=0):
    """Petite silhouette humaine. geste 0 debout, 1 marteau levé, 2 tire une corde."""
    u = h / 10
    r = [[(-1.5, 0), (-.3, 0), (0, 3.6), (.3, 0), (1.5, 0), (1.5, 6.4), (1.0, 7.4), (.7, 7.7), (1.0, 8.6), (.6, 9.8), (-.6, 9.8), (-1.0, 8.6), (-.7, 7.7), (-1.0, 7.4), (-1.5, 6.4)]]
    if geste == 1:
        r += [[(1.0, 6.2), (3.4, 9.2), (2.8, 9.9), (.8, 7.4)], [(1.9, 10.4), (4.3, 8.6), (5.0, 9.6), (2.6, 11.4)]]
    if geste == 2:
        r += [[(1.0, 5.2), (4.6, 4.8), (4.6, 5.6), (1.0, 6.8)]]
    return [[(x * u, z * u) for x, z in p] for p in r]


def scene(k, mat, num, y=-3.6):
    """Trois grands bas-reliefs racontés (champ 60 x 34, centré, bas à z = 7)."""
    def aj(poly, dx=0.0, dz=0.0, ep=1.0, b=.3):
        k.met(mat, extrude([(x + dx, z + dz) for x, z in poly], y - ep, y + .3, b))

    def mir(p):
        return [(-x, z) for x, z in p]
    aj([(-29, 7), (29, 7), (29, 9.2), (-29, 9.2)], ep=1.2)
    if num == 0:          # la promesse : un gardien ouvre les bras devant des enfants
        aj(gardien2d(27, 1.6), 0, 9.2, 1.5)
        for m in anneau_brise(9.6, 7.6, 1.0, a0=.5):
            k.met("Bronze", m.place((0, y, 33.4)))
        for x, h in ((-11, 6), (-7.6, 7), (-4.4, 5.4), (4.6, 6.2), (8.4, 7.2), (12, 5.6)):
            for p in bonhomme2d(h):
                aj(p, x, 9.2, 2.6)
        for i in range(3):
            c = [(20 + i * 3, 12), (21.4 + i * 3, 12), (24.4 + i * 3, 24), (21.4 + i * 3, 36), (20 + i * 3, 36), (23 + i * 3, 24)]
            aj(c, ep=.8)
            aj(mir(c), ep=.8)
    elif num == 1:        # le transport : des compagnons tirent une main de pierre
        aj([(-26, 9.2), (-6, 9.2), (-5, 12), (-27, 12)], ep=1.4)
        aj([(-24, 12), (-10, 12), (-8.6, 18), (-9.4, 24), (-22, 25), (-25, 19)], ep=1.8)
        for i in range(4):
            q = 34.2 - abs(i - 1.4) * 1.4
            aj([(-22.4 + i * 3.4, 24), (-19.6 + i * 3.4, 24), (-19.4 + i * 3.4, q - 1.2), (-21 + i * 3.4, q), (-22.4 + i * 3.4, q - 1.2)], ep=1.6)
        aj([(-9, 17), (-5, 20.6), (-3.4, 25), (-6, 26), (-9.6, 21.4)], ep=1.4)
        for i in range(5):
            for p in bonhomme2d(9.4, 2):
                aj(mir(p), 2 + i * 5.8, 9.2, 2.2)
        aj([(-7, 13.6), (26, 14.2), (26, 14.9), (-7, 14.5)], ep=1.0)
    else:                 # le visage : deux forgerons achèvent une tête
        aj([(-10, 9.2), (10, 9.2), (12, 16), (12.6, 26), (10, 34), (4, 38.4), (-4, 38.4), (-10, 34), (-12.6, 26), (-12, 16)], ep=1.2)
        for p in ([(2, 25.8), (8.6, 27), (8.6, 29), (2, 27.4)], [(2.6, 23), (8, 23), (7, 24.6), (3.6, 24.6)]):
            aj(p, ep=2.3, b=.25)
            aj(mir(p), ep=2.3, b=.25)
        aj([(-2.6, 18.6), (0, 17.6), (2.6, 18.6), (1.4, 26), (-1.4, 26)], ep=2.6, b=.25)
        aj([(-4.6, 14), (4.6, 14), (3, 15.6), (0, 15), (-3, 15.6)], ep=2.2, b=.25)
        for f in (lambda p: p, mir):
            aj(f([(14, 9.2), (26, 9.2), (26, 17), (14, 17)]), ep=.9)
            for p in bonhomme2d(12, 1):
                aj(f([(-x + 20.4, z + 17) for x, z in p]), ep=2.2)


def fond_bas(k, fond, trou=None, y=-4.0, h=50):
    """Champ du mur, éventuellement percé d'un trapèze (demi-bas, demi-haut, hauteur)."""
    if trou is None:
        return pan(k, fond, [(-40, y, 0), (40, y, 0), (40, y, h), (-40, y, h)])
    a, b, t = trou
    pan(k, fond, [(-40, y, 0), (-a, y, 0), (-b, y, t), (-40, y, t)])
    pan(k, fond, [(a, y, 0), (40, y, 0), (40, y, t), (b, y, t)])
    pan(k, fond, [(-40, y, t), (40, y, t), (40, y, h), (-40, y, h)])


def baie(k, a, b, t, mat="Claire", w=5.0, y=-6.6, cle=True, fond=0.0):
    """Encadrement d'ouverture en trapèze : piédroits, linteau en enclume, clé de bronze ; ébrasement jusqu'à y = fond."""
    for s in (-1, 1):
        k.met(mat, extrude([(s * a, 0), (s * (a + w), 0), (s * (b + w * .9), t), (s * b, t)], y, fond, .45))
        k.met(mat, bloc(*sorted((s * (a - .3), s * (a + w + 1))), y - 1.0, fond, 0, 4.2, .4))
        for z in (t * .36, t * .72):          # agrafes
            k.met("Bronze", queue_aronde(w * .8, 2.2, .5).place((s * (a + (b - a) * z / t + w * .5), y + .1, z)))
    k.met(mat, extrude([(-b - w * 1.5, t + 5.4), (-b - w * .9, t), (b + w * .9, t), (b + w * 1.5, t + 5.4), (b + w * 1.5, t + 6.8), (-b - w * 1.5, t + 6.8)], y - 1.2, fond, .5))
    if cle:
        k.met("Bronze", extrude([(-2.6, t - .8), (2.6, t - .8), (3.8, t + 6.0), (-3.8, t + 6.0)], y - 2.0, y - 1.0, .3))
        for m in anneau_brise(1.9, 1.1, .5, pas=6):
            k.met("Poli", m.place((0, y - 1.9, t + 3)))


OUV = {"porte": (13, 11, 30), "grande": (25, 21, 41)}
CORDON = [(0, 0), (1, 0), (1.6, .8), (1.6, 2.2), (.8, 3), (0, 3)]


def assises(k, mat, rng, z0, z1, y, n, lmin, lmax, jeu=.4, trou=None, b=.6, dos=0.0):
    """Appareil de vrais blocs : saillies inégales, arêtes abattues. trou(a, b, z) -> vrai = bloc manquant."""
    h = (z1 - z0) / n
    for i in range(n):
        z, x = z0 + i * h, -40.0
        while x < 40:
            l = min(rng.uniform(lmin, lmax), 40 - x)
            l = 40 - x if 40 - x - l < lmin * .5 else l
            if not (trou and trou(x, x + l, z + h / 2)):
                d = y(z) if callable(y) else y
                k.met(mat, bloc(x + .1, x + l - .1, d - rng.uniform(-jeu * .3, jeu), dos, z + .1, z + h - .1, b))
            x += l


def parements():
    for f, (fond, orne) in FAMILLES.items():
        autre = "Frise" if orne == "Relief" else "Relief"

        def neuf(nom):
            return kit(f"par_{nom}_{f}", "murs")

        def bords(k, plinthe=True):
            pilastre(k, fond, -40, -34)
            pilastre(k, fond, 34, 40)
            if plinthe:
                k.met("Claire", profil(ech(PLINTHE, .8), [(-34, -4), (34, -4)]))
            k.met("Claire", profil(CORDON, [(-40, -4, 47), (40, -4, 47)]))
        k = neuf("relief")
        fond_bas(k, fond)
        bords(k)
        k.met(orne, bloc(-27, 27, -4.5, -3.5, 9, 41, .3))
        cadre(k, "Claire", -29.5, 29.5, 6.5, 43.5, 2.8, -4, 1.7)
        for x in (-28.1, 28.1):
            for z in (15, 35):
                k.met("Bronze", queue_aronde(2.0, 4.4, .5).place((x, -5.6, z)))
        k = neuf("anneau")
        fond_bas(k, fond)
        bords(k)
        for m in anneau_brise(15.5, 11.5, 1.6, a0=.52, pas=14):
            k.met("Claire", m.place((0, -4, 26)))
        for m in anneau_brise(10.2, 8.4, 1.1, a0=.52, pas=12):
            k.met("Bronze", m.place((0, -4, 26)))
        k.met("Bronze", tour([(4.6, 0), (4.6, .8), (3.4, 1.5), (3.0, 1.3), (.01, 1.9)], 20).place((0, -4, 26), rx=math.pi / 2))
        for s in (-1, 1):
            for i in range(4):
                x = 18.5 + i * 3.3
                k.met("Claire", extrude([(s * u, z) for u, z in ((x, 13), (x + 1.7, 13), (x + 5, 26), (x + 1.7, 39), (x, 39), (x + 3.3, 26))], -5.0, -3.8, .3))
        k = neuf("niche")
        fond_bas(k, fond, (12, 9.4, 38))
        bords(k)
        baie(k, 12, 9.4, 38, w=3.4, y=-5.6)
        pan(k, "Sombre", [(-12, -.3, 0), (12, -.3, 0), (9.4, -.3, 38), (-9.4, -.3, 38)])
        k.met("Sombre", bloc(-11, 11, -6, -.3, 0, 5, .5))
        for s in (-1, 1):
            k.met(autre, bloc(*sorted((s * 19, s * 32)), -4.5, -3.6, 9, 41, .3))
            cadre(k, "Claire", *sorted((s * 18, s * 33)), 8, 42, 1.6, -4, 1.1)
        k = neuf("tuyaux")
        fond_bas(k, fond)
        bords(k)
        k.met(orne, bloc(-31, 31, -4.4, -3.6, 17, 31, .3))
        cadre(k, "Claire", -33, 33, 15.6, 32.4, 1.8, -4, 1.0)
        for z, r in ((10.6, 1.9), (37.6, 1.4)):
            k.met("Bronze", tour([(r, -40), (r, 40)], 14).place((0, -7.2, z), ry=math.pi / 2))
            for x in (-30, -10, 10, 30):
                k.met("Bronze", tour([(r, -1.2), (r * 1.5, -1.1), (r * 1.5, 1.1), (r, 1.2)], 14).place((x, -7.2, z), ry=math.pi / 2))
                k.met("Bronze", bloc(x - .8, x + .8, -6.4, -3.8, z - r * 1.5, z + r * 1.5, .2))
        k.met("Bronze", tube([(16, -7.2, 10.6), (16, -7.6, 22), (16, -7.2, 37.6)], 1.2, 12))
        for q in range(8):
            a = q * TAU / 8
            k.met("Poli", tube([(16, -9.4, 24), (16 + 4 * math.cos(a), -9.6, 24 + 4 * math.sin(a))], .28, 6))
        k.met("Poli", tube([(16 + 4.2 * math.cos(a), -9.6, 24 + 4.2 * math.sin(a)) for a in np.linspace(0, TAU, 25)], .5, 8, False))
        k.met("Bronze", tour([(1.4, 0), (1.4, 2.6), (.9, 3.2), (.01, 3.3)], 12).place((16, -7.2, 24), rx=math.pi / 2))
        for n in range(3):
            k = neuf(f"scene{n}")
            fond_bas(k, "Sombre")
            bords(k)
            scene(k, "Claire", n)
            cadre(k, fond, -32, 32, 5.2, 44, 2.4, -4, 1.9)
        k = neuf("ruine")
        rng = alea("ruine" + f)
        fond_bas(k, "Sombre", y=-1.6)
        k.met("Claire", profil(ech(PLINTHE, .8), [(-40, -4), (40, -4)]))
        assises(k, fond, rng, 0, 50, -4, 6, 9, 15, 1.0, lambda a, b, z: math.hypot((a + b) / 2 - 4, (z - 27) * 1.2) < 13, .5, -1.4)
        for i in range(5):
            a = rng.uniform(-6, 14)
            k.met("Racine", racine([(a * .3 + 3, -1, 48 - i * 2), (a * .5 + 3 + rng.uniform(-4, 4), -5.4, 36), (a + rng.uniform(-3, 3), -5.6, 20), (a * 2 + rng.uniform(-4, 4), -6.4, 7), (a * 2.6, -10, .6)], rng.uniform(1.2, 2.1), .5, 9, 4, i))
        k.met("Feuille", [fougere(rng, 6, 8, (-3, -4, 21)), fougere(rng, 6, 7, (10, -4, 33))])
        for nom, (a, b, t) in OUV.items():
            k = neuf(nom)
            fond_bas(k, fond, (a, b, t))
            pilastre(k, fond, -40, -34)
            pilastre(k, fond, 34, 40)
            k.met("Claire", profil(CORDON, [(-40, -4, 47), (40, -4, 47)]))
            baie(k, a, b, t, w=5.0 if nom == "porte" else 6.0)
            w = a + 6 if nom == "porte" else a + 7.2
            k.met("Claire", profil(ech(PLINTHE, .8), [(-34, -4), (-w, -4)]))
            k.met("Claire", profil(ech(PLINTHE, .8), [(w, -4), (34, -4)]))
            if nom == "porte":
                for s in (-1, 1):
                    k.met(orne, bloc(*sorted((s * 21, s * 32)), -4.5, -3.6, 9, 41, .3))
                    cadre(k, "Claire", *sorted((s * 20, s * 33)), 8, 42, 1.5, -4, 1.1)
        k = neuf("breche")             # porte écroulée tenue par les racines
        rng = alea("breche" + f)
        assises(k, fond, rng, 0, 50, -4.3, 6, 8, 13, .8, lambda a, b, z: min(abs(a), abs(b)) < 23 - max(0, z - 27) * .75 and z < 42 or a * b < 0 and z < 42, .6)
        for s in (-1, 1):
            k.met("Racine", racine([(s * 6, -3, 50), (s * 17, -5.5, 44), (s * 22, -6, 28), (s * 24, -6.4, 12), (s * 30, -11, .4)], 2.6, 1.1, 10, 5, s + 3))
            k.met("Racine", racine([(s * 3, -4, 48), (s * 11, -6, 45.5), (s * 21, -7.4, 33), (s * 21, -7, 14), (s * 19, -13, .4)], 1.6, .6, 8, 5, s + 9))
        for i in range(5):
            t_, fe = liane(rng.uniform(-13, 13), -3, 43, rng.uniform(26, 34), rng, .25, 7, 1.2, 2.2)
            k.met("Racine", t_)
            k.met("Feuille", fe)
        k.met("Mousse", [pierre(rng, (rng.uniform(4, 8), 3.6, 1.1), 1).place((s * rng.uniform(27, 36), -5.6, z)) for s in (-1, 1) for z in (8.2, 24.8)])
    dehors()
    for f, (fond, orne) in FAMILLES.items():     # rehausses au-dessus de 50 : +14, +60, +100
        k = kit(f"haut14_{f}", "murs")
        pan(k, "Frise" if f == "v" else "Relief", [(-40, -4, 0), (40, -4, 0), (40, -4, 9), (-40, -4, 9)])
        k.met("Claire", profil(CORNICHE, [(-40, -4, 8.8), (40, -4, 8.8)]))
        for h in (60, 100):
            k = kit(f"haut{h}_{f}", "murs")
            fond_bas(k, fond, (12, 9, h - 16), -4, h)
            baie(k, 12, 9, h - 16, w=3.6, y=-5.2, cle=False, fond=-.2)
            pan(k, "Sombre", [(-12, -1.2, 0), (12, -1.2, 0), (9, -1.2, h - 16), (-9, -1.2, h - 16)])
            for z in np.arange(8, h - 18, 7):
                k.met("Bronze", bloc(-10.6, 10.6, -2.0, -1.0, z, z + 1, .2))
            for s in (-1, 1):
                k.met(fond, extrude([(s * 34.6, 0), (s * 40, 0), (s * 40, h - 7), (s * 35.2, h - 7)], -6.0, 0, .5))
                k.met(orne, bloc(*sorted((s * 19, s * 31.5)), -4.6, -3.7, 6, h - 14, .3))
            k.met("Claire", profil(ech(CORNICHE, 1.2), [(-40, -4, h - 6.24), (40, -4, h - 6.24)]))


def dehors():
    """Vers la jungle : grand parement fruité, plus rude, mangé de mousse."""
    for n in range(3):
        k = kit(f"ext_{n}", "dehors")
        rng = alea(f"ext{n}")
        assises(k, "Grise" if n == 1 else "Verte", rng, 0, 47.2, lambda z: -9.5 + z * .1, 5, 13, 22, .5, None, .7)
        k.met("Claire", profil([(0, 0), (8.2, 0), (8.2, 2.4), (7.4, 3), (0, 3)], [(-40, 0, 47), (40, 0, 47)]))
        if n == 0:
            k.met("Bronze", bloc(-40, 40, -9.4, -5, 38, 41.6, .5))
            for x in range(-35, 40, 10):
                k.met("Bronze", tour([(1.3, 0), (1.1, .8), (.01, 1.2)], 8).place((x, -9.3, 39.8), rx=math.pi / 2))
        if n == 1:
            for m in anneau_brise(13, 9.6, 2.2, a0=.52, pas=12):
                k.met("Claire", m.place((0, -7.2, 27)))
        if n == 2:
            for i in range(4):
                a = rng.uniform(-30, 30)
                k.met("Racine", racine([(a, -7, 49), (a + rng.uniform(-6, 6), -9, 34), (a + rng.uniform(-8, 8), -10.4, 16), (a + rng.uniform(-9, 9), -14, 0)], rng.uniform(1.6, 2.6), .8, 8, 4, i))
        for i in range(4):
            _, fe = liane(rng.uniform(-36, 36), -9.4, 47, rng.uniform(8, 34), rng, .3, 12, 1.0, 3.0)
            k.met("Feuille" if i % 2 else "FeuilleB", fe)
        k.met("Mousse", [pierre(rng, (rng.uniform(7, 14), 3.4, 1.4), 1).place((rng.uniform(-34, 34), -9.2 + z * .1, z)) for z in (9.4, 18.8, 28.2)])
        k.met("Feuille", [fougere(rng, 7, 9, (rng.uniform(-34, 34), -11, 0)) for _ in range(2)])
    for nom, (a, b, t) in OUV.items():
        k = kit(f"ext_{nom}", "dehors")
        fond_bas(k, "Verte", (a, b, t), -6)
        baie(k, a, b, t, w=8, y=-10.5)
        k.met("Claire", profil([(0, 0), (4, 0), (4, 2.4), (3.4, 3), (0, 3)], [(-40, -6, 47), (40, -6, 47)]))
        for s in (-1, 1):
            if a < 20:
                k.met("Relief", bloc(*sorted((s * (a + 9.6), s * 39)), -6.6, -5.6, 7, 43, .3))
            k.met("Sombre", bloc(*sorted((s * (a + 9.1), s * 40)), -9, 0, 0, 5, .5))
    for h in (14, 60, 100):
        k = kit(f"exthaut{h}", "dehors")
        assises(k, "Verte", alea(f"exthaut{h}"), 0, h, lambda z: -5.4 + z * .02, max(1, round(h / 10)), 15, 26, .5, None, .6)
    k = kit("couronne_mur", "dehors")            # parapet en lingots
    k.met("Claire", profil(CORNICHE, [(-40, -3, 0), (40, -3, 0)]))
    rng = alea("couronne")
    for i in (0, 1, 3):
        x = -30 + i * 20
        k.met("Verte", extrude([(x - 7.5, 5), (x + 7.5, 5), (x + 5.4, 13), (x - 5.4, 13)], -5, 1, .7))
        k.met("Bronze", queue_aronde(6, 3, .5).place((x, -4.9, 8.6)))
    k.met("Mousse", [pierre(rng, (12, 4, 1.6), 1).place((-30, -2, 12.6)), pierre(rng, (16, 5, 2), 1).place((10, -2, 5))])
    for x in (12, -12, 33):
        t_, fe = liane(x, -6.8, 5, -26 + abs(x) * .3, rng, .3, 16, 1.4, 3.2)
        k.met("Racine", t_)
        k.met("FeuilleB", fe)


def octo(r, c):
    return [(r, -r + c), (r, r - c), (r - c, r), (-r + c, r), (-r, r - c), (-r, -r + c), (-r + c, -r), (r - c, -r)]


def fut(l):
    """Empilement d'octogones (rayon, angle abattu, z)."""
    V, F, n = [], [], len(l)
    for r, c, z in l:
        V += [(x, y, z) for x, y in octo(r, c)]
    for j in range(n - 1):
        F += [(j * 8 + i, j * 8 + (i + 1) % 8, (j + 1) * 8 + (i + 1) % 8, (j + 1) * 8 + i) for i in range(8)]
    return Maille(V, F + [tuple(range(8))[::-1], tuple(range((n - 1) * 8, n * 8))])


def pilier(nom, H, fond, orne):
    """Pilier carré à angles abattus, colliers de bronze, chapiteau en double enclume."""
    k = kit(nom, "structure")
    zc = H - 13
    k.met("Claire", fut([(9, .6, 0), (9, .6, 3.2), (8.2, 1.4, 4.0), (8.2, 1.4, 5.2), (7.2, 2, 6.4)]))
    k.met(fond, fut([(6.4, 1.9, 6.2), (6.4, 1.9, 7.4), (5.7, 1.8, zc)]))
    for z in [13, min(34, zc - 6)] + (list(np.arange(56, zc - 10, 26)) if H > 60 else []):
        k.met("Bronze", fut([(6.5, 1.9, z), (7.0, 2.1, z + .5), (7.0, 2.1, z + 2.3), (6.4, 1.9, z + 2.8)]))
    for a in range(4):                                   # panneaux gravés à hauteur d'œil
        k.met(orne, bloc(-3.3, 3.3, -6.75, -5.6, 16.6, min(33, zc - 7), .25).place(rz=a * math.pi / 2))
    k.met("Claire", fut([(6.0, 1.8, zc), (7.4, 2.2, zc + 1.6), (7.4, 2.2, zc + 2.6), (6.2, 1.9, zc + 3.6), (6.6, 1.9, zc + 6)]))
    for a in range(2):                                   # quatre cornes d'enclume portent les poutres
        q = [(-17, zc + 9.6), (-15.5, zc + 8.2), (-9.4, zc + 6.6), (-6.6, zc + 4), (6.6, zc + 4), (9.4, zc + 6.6), (15.5, zc + 8.2), (17, zc + 9.6), (17, H - a * .05), (-17, H - a * .05)]
        k.met("Claire", extrude(q, -4.6 - a * .05, 4.6 + a * .05, .6).place(rz=a * math.pi / 2))
    for a in range(4):
        k.met("Bronze", queue_aronde(6, 2.6, .5).place((0, -4.7, zc + 8.6)).place(rz=a * math.pi / 2))
    k.col((0, 0, H / 2), (13, 13, H))


def structure():
    for f, (fond, orne) in FAMILLES.items():
        for H in (50, 64, 110, 150):
            pilier(f"pilier{H}_{f}", H, fond, orne)

    def dalle(nom, mat, bord=True):          # sols de 80 x 80, dessus à z = 0
        k = kit(nom, "structure")
        pan(k, mat, [(-40, -40, 0), (40, -40, 0), (40, 40, 0), (-40, 40, 0)])
        if bord:
            for q in range(4):
                k.met("Claire", Maille([(-40, -40, .12), (40, -40, .12), (38.4, -38.4, .12), (-38.4, -38.4, .12)], TRI4).place(rz=q * math.pi / 2))
        return k
    dalle("sol_a", "Dalles")
    k = dalle("sol_b", "DallesB")
    k.met("Claire", disque(27, .14, 40, 24.5))
    for q in range(3):
        A = np.linspace(TAU * q / 3 + .12, TAU * (q + 1) / 3 - .12, 12)
        k.met("Bronze", extrude([(23 * math.cos(a), 23 * math.sin(a)) for a in A] + [(19.5 * math.cos(a), 19.5 * math.sin(a)) for a in A[::-1]], -.1, .2, .05, "xy"))
    k.met("Sombre", disque(12, .13, 24))
    k = dalle("sol_c", "Dalles")
    for q in range(4):
        k.met("Claire" if q % 2 else "Sombre", extrude([(-30, -34), (30, -34), (18, -22), (-18, -22)], -.1, .16, .04, "xy").place(rz=q * math.pi / 2))
    k.met("Bronze", extrude([(-7, 0), (0, -7), (7, 0), (0, 7)], -.1, .22, .06, "xy"))
    for nom, g in (("sol_use", 1), ("sol_ronge", 2)):
        k = dalle(nom, "Dalles" if g == 1 else "Terre", g == 1)
        rng = alea(nom)
        if g == 2:
            for i in range(5):
                for j in range(5):
                    if rng.random() < .62:
                        k.met("Dalles", extrude([(-7.6, -7.6), (7.2, -7.8), (7.7, 7.4), (-7.4, 7.7)], -1, .5 + rng.uniform(-.25, .25), .3, "xy").place((-32 + i * 16, -32 + j * 16, 0), rng.uniform(-.06, .06), rng.uniform(-.03, .03), rng.uniform(-.03, .03)))
        for _ in range(9 if g == 1 else 12):
            x, y, r = rng.uniform(-32, 32), rng.uniform(-32, 32), rng.uniform(3, 7.5)
            e = [(x + r * rng.uniform(.6, 1.15) * math.cos(a), y + r * rng.uniform(.6, 1.15) * math.sin(a), .1) for a in np.arange(9) * TAU / 9]
            k.met("Mousse", Maille(e + [(x, y, .55 + g * .3)], [(q, (q + 1) % 9, 9) for q in range(9)]))
        k.met("Feuille", [fougere(rng, 6, rng.uniform(4, 7), (rng.uniform(-34, 34), rng.uniform(-34, 34), .2), 6) for _ in range(2 + g * 2)])
        k.met("FeuilleB", [touffe(rng, 7, 3.4, .5, (rng.uniform(-36, 36), rng.uniform(-36, 36), .1), (.5, 1.3), 2) for _ in range(6 * g)])
    for nom in ("plafond_a", "plafond_b", "plafond_troue"):       # dessous à z = 0, poutres pendantes de 7
        k = kit(nom, "structure")
        rng = alea(nom)
        for q in range(4):
            k.met("Claire", extrude([(-40, -40), (40, -40), (34.6, -34.6), (-34.6, -34.6)], -7, 0, .5, "xy").place(rz=q * math.pi / 2))
        carre = [(-35, -35, -.6), (-35, 35, -.6), (35, 35, -.6), (35, -35, -.6)]
        if nom == "plafond_a":
            pan(k, "Sombre", carre)
            for x in (-12, 12):
                k.met("Claire", bloc(x - 1.8, x + 1.8, -35, 35, -5, 0, .4))
                k.met("Claire", bloc(-35, 35, x - 1.8, x + 1.8, -4.6, 0, .4))
            for i in (-23.4, 0, 23.4):
                for j in (-23.4, 0, 23.4):
                    k.met("Bronze", tour([(.01, -2.4), (1.4, -2.2), (3.2, -1.2), (3.6, -.5)], 10).place((i, j, 0)))
        elif nom == "plafond_b":
            pan(k, "Relief", carre)
            for m in anneau_brise(24, 19.5, 2.4, pas=12):
                k.met("Bronze", m.place(rx=math.pi / 2).place((0, 0, -.8)))
            k.met("Claire", tour([(.01, -5.4), (3, -5), (5, -3.4), (6.6, -3), (6.6, -.7)], 16))
        else:                                  # voûte crevée : jour, racines, lianes
            A = np.arange(20) * TAU / 20 + math.pi / 4
            R_ = np.array([rng.uniform(15, 23) for _ in A])
            e = 35 / np.maximum(np.abs(np.cos(A)), np.abs(np.sin(A)))
            V = np.concatenate([np.stack([r * np.cos(A), r * np.sin(A), np.full(20, z)], 1) for r, z in ((R_, -.6), (e, -.6), (R_ * 1.05, 9.0))])
            F = [f for q in range(20) for p in [(q + 1) % 20] for f in ((q, p, p + 20, q + 20)[::-1], (q, p, p + 40, q + 40)[::-1])]
            k.met("Sombre", Maille(V, F))
            for i in range(7):
                a = rng.random() * TAU
                x, y = 19 * math.cos(a), 19 * math.sin(a)
                k.met("Racine", racine([(x * 1.2, y * 1.2, 5), (x, y, -1), (x * .9 + rng.uniform(-2, 2), y * .9, -14), (x * .8 + rng.uniform(-3, 3), y * .8 + rng.uniform(-3, 3), -rng.uniform(22, 36))], rng.uniform(.8, 1.7), .2, 7, 4, i))
            for i in range(9):
                a = rng.random() * TAU
                t_, fe = liane(20 * math.cos(a), 20 * math.sin(a), 2, -rng.uniform(14, 40), rng, .22, 9, 2, 2.4)
                k.met("Racine", t_)
                k.met("Feuille" if i % 2 else "FeuilleB", fe)
            k.lumiere((0, 0, -4), (255, 236, 196), 60, 2.4)
    for n in range(3):                         # toits plantés, vus de loin
        k = kit(f"toit_{n}", "dehors")
        rng = alea(f"toit{n}")
        G = np.array([[(-40 + 10 * i, -40 + 10 * j, 0) for i in range(9)] for j in range(9)], float)
        G[1:-1, 1:-1, 2] = 1.5 + 2.4 * bruit(G[1:-1, 1:-1].reshape(-1, 3), 24, n).reshape(7, 7).clip(-.4, 2)
        k.met("Mousse", grille_maille(G))
        k.met("Feuille", [touffe(rng, 8, rng.uniform(6, 11), 3.4, (rng.uniform(-32, 32), rng.uniform(-32, 32), 1.5), (.2, 1.2), 3) for _ in range(5)])
        k.met("FeuilleB", [fougere(rng, 7, rng.uniform(8, 13), (rng.uniform(-32, 32), rng.uniform(-32, 32), 1.5), 6) for _ in range(4)])
        if n == 1:
            k.met("Verte", [bloc(-13 + i * 9, -5 + i * 9, -30, -20, 0, 5 + 3 * (i % 2), .8) for i in range(4)])
        if n == 2:
            k.met("Verte", [pierre(rng, (10, 8, 7)).place((14, -18, 0), .5), pierre(rng, (7, 6, 5)).place((24, -12, 0), 1)])


def yz(m):
    """Forme dessinée dans le plan (y, z) avec l'épaisseur selon X (extrude plan « xz » -> tourné)."""
    m.V = np.stack([m.V[:, 1], m.V[:, 0], m.V[:, 2]], 1)
    m.F = [f[::-1] for f in m.F]
    return m


def escalier(nom, h, l, marche=1.0, giron=1.5, mat="Claire", limon="Verte", garde=True, fichier="structure"):
    """Volée droite : monte de h vers +Y, départ (0, 0, 0). Collision en rampe. Rend sa longueur."""
    n = round(h / marche)
    L = n * giron
    if nom in bat.kits:
        return L
    k = kit(nom, fichier)
    for i in range(n):
        k.met(mat, bloc(-l / 2, l / 2, i * giron, min(L, (i + 2) * giron), max(0, i * marche - 1.2), (i + 1) * marche, .12))
    for s in (-1, 1):
        x0, x1 = sorted((s * l / 2, s * (l / 2 + 3)))
        k.met(limon, yz(extrude([(-.2, 0), (L, 0), (L, h + 3.2), (L - 1, h + 3.2), (0, 3.2), (-.2, 3.2)], x0, x1, .4)))
        if garde:
            k.met("Claire", yz(extrude([(-1.4, 2.6), (2, 2.6), (L, h + 2.8), (L, h + 4.6), (.8, 4.8), (-1.4, 4.8)], x0 - .5, x1 + .5, .4)))
    k.col_rampe((0, 0, 0), (0, L, h), l, 1.2)
    a = math.atan2(h, L)
    for s in (-1, 1):
        k.col((s * (l / 2 + 1.5), L / 2, h / 2 + 2 / math.cos(a)), (3, math.hypot(L, h), 6), 0, a)
    return L


def garde_corps():
    for nom, d in (("garde_20", 10), ("garde_10", 5)):       # hauteur 4.7
        k = kit(nom, "structure")
        k.met("Claire", bloc(-d, d, -1.2, 1.2, 0, 1.1, .25))
        k.met("Claire", bloc(-d, d, -1.0, 1.0, 3.7, 4.7, .3))
        for x in np.arange(-d + 2.5, d, 5):
            k.met("Verte", extrude([(x - 1.7, 1), (x + 1.7, 1), (x + .7, 2.4), (x + 1.7, 3.8), (x - 1.7, 3.8), (x - .7, 2.4)], -.7, .7, .15))
        for x in (-d, d):
            k.met("Bronze", bloc(x - .7, x + .7, -1.3, 1.3, .2, 5.0, .25))
        k.col((0, 0, 3), (2 * d, 2.4, 6))


parements()
structure()
garde_corps()
