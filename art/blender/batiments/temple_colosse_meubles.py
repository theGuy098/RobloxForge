"""Temple-Colosse : mobilier et décor, pièces réutilisées. Dos vers +Y, face vers -Y, posées au sol (z = 0).

Chaque pièce porte ses collisions. ENCOMBREMENT[nom] = rayon au sol (sert au placement).
"""
from temple_colosse_archi import *  # noqa: F401,F403

ENCOMBREMENT = {}


def meuble(nom, r, fichier="mobilier"):
    ENCOMBREMENT[nom] = r
    return kit(nom, fichier)


def cyl(r, z0, z1, n=10, r1=None, b=.25):
    r1 = r if r1 is None else r1
    return tour([(.01, z0), (r - b, z0), (r, z0 + b), (r1, z1 - b), (r1 - b, z1), (.01, z1)], n)


def poly(pts, y0, y1, b=.3):
    return extrude(pts, y0, y1, b)


def enclume(e=1.0):
    """Enclume de profil (longueur selon X)."""
    p = [(-4, 0), (4, 0), (3, 1.4), (1.8, 2), (1.8, 3.4), (5, 4.2), (5, 6), (-3.4, 6), (-8, 5.4), (-4.4, 4.4), (-1.8, 3.4), (-1.8, 2), (-3, 1.4)]
    return poly([(x * e, z * e) for x, z in p], -2 * e, 2 * e, .35 * e)


def marteau(h=7.0):
    """Marteau debout, tête en bas : (tête, manche)."""
    return bloc(-h * .25, h * .25, -h * .14, h * .14, 0, h * .28, .3), cyl(h * .055, h * .25, h, 7)


def mobilier():
    # ---- la forge
    k = meuble("enclume", 9)
    k.met("Bois", cyl(3.4, 0, 2.6, 9))
    k.met("Fer", enclume(.8).place((0, 0, 2.6)))
    k.col((0, 0, 3.6), (10, 5, 7.4))
    k = meuble("enclume_geante", 30, "decor")
    k.met("Sombre", bloc(-20, 20, -13, 13, 0, 6, 1.2))
    k.met("Fer", enclume(3.6).place((0, 0, 6)))
    k.met("Bronze", [bloc(-20.8, 20.8, -13.8, 13.8, 2.4, 3.8, .3)])
    k.col((0, 0, 14), (38, 24, 28))
    k = meuble("etabli", 12)
    k.met("Bois", [bloc(-9, 9, -3, 3, 3.2, 4.2, .2)] + [bloc(x - .6, x + .6, y - .6, y + .6, 0, 3.3, .1) for x in (-8, 8) for y in (-2.2, 2.2)] + [bloc(-8, 8, -2, 2, 1, 1.5, .1)])
    k.met("Fer", [bloc(-6, -4.4, -1, .2, 4.2, 5.2, .2), bloc(2, 2.6, -1.6, 1.8, 4.2, 4.8, .1), bloc(1, 3.6, 1.4, 2.4, 4.2, 5, .2), cyl(1, 4.2, 6, 8).place((6.4, .6, 0))])
    k.met("Claire", [bloc(-2.6, .2, -1.8, 1.4, 4.2, 5.6, .3)])
    k.col((0, 0, 2.2), (18, 6, 4.4))
    k = meuble("ratelier", 12)
    k.met("Bois", [bloc(-10, 10, 1, 2.2, 8.4, 9.4, .2), bloc(-10, 10, 1, 2.2, 3, 4, .2)] + [bloc(s * 10 - .8, s * 10 + .8, .8, 2.6, 0, 10.6, .2) for s in (-1, 1)])
    for i, x in enumerate((-7, -3, 1, 4.6, 7.8)):
        h = (8.4, 9.6, 7.6, 10.2, 8)[i]
        tete, manche = marteau(h)
        k.met("Fer", tete.place((x, 0, .4)))
        k.met("Bois", manche.place((x, 0, .4)))
    k.col((0, 1, 5), (21, 4, 10))
    k = meuble("marteau_geant", 16, "decor")
    tete, manche = marteau(42)
    k.met("Fer", tete)
    k.met("Bois", manche)
    k.met("Bronze", [bloc(-11, 11, -6.4, 6.4, 3, 5, .3), cyl(2.9, 36, 39, 9)])
    k.col((0, 0, 8), (22, 12, 16))
    k = meuble("creuset", 8)
    k.met("Fer", tour([(.01, 0), (3.6, .4), (5, 3), (5.4, 6.4), (4.4, 6.4), (3.6, 2.6), (.01, 2)], 12))
    k.met("Bronze", [tour([(5.2, 4.6), (5.9, 4.8), (5.9, 5.6), (5.2, 5.8)], 12)] + [bloc(s * 5.4 - 1, s * 5.4 + 1, -1, 1, 4.4, 5.8, .3) for s in (-1, 1)])
    k.col((0, 0, 3.2), (10, 10, 6.4))
    k = meuble("creuset_renverse", 14)
    m = tour([(.01, 0), (3.6, .4), (5, 3), (5.4, 6.4), (4.4, 6.4), (3.6, 2.6), (.01, 2)], 12)
    k.met("Fer", m.place(rx=math.pi / 2).place((0, 3, 5.2)))
    k.met("Bronze", [disque(1, .2, 16).place((0, 0, 0))] + [pierre(alea("coulee"), (13, 9, .7), 2, .3).place((2, -8, 0))])
    k.col((0, 1, 4), (10, 8, 8))
    k = meuble("moule", 18)
    for s, a in ((-1, 0), (1, .34)):
        k.met("Grise", bloc(-6, 6, -11, 11, 0, 3.6, .7).place((s * 7.4, 0, 0), a * s * .5))
    k.met("Sombre", [bloc(-9.6, -5.2, -7, 7, 3.3, 3.75, .1), bloc(-10.4, -4.4, 7.4, 9.6, 3.3, 3.75, .1)])
    k.met("Bronze", [cyl(1.1, 3.4, 4.4, 8).place((x, y, 0)) for x in (-11.6, -3.2) for y in (-9, 9)])
    k.col((0, 0, 2), (28, 22, 4))
    k = meuble("lingots", 8)
    for j, (n, mat) in enumerate(((5, "Bronze"), (4, "Poli"), (3, "Bronze"), (2, "Fer"))):
        k.met(mat, [poly([(-1.3, 0), (1.3, 0), (.9, 1.2), (-.9, 1.2)], -3, 3, .15).place((-(n - 1) * 1.45 + i * 2.9, 0, j * 1.25)) for i in range(n)])
    k.col((0, 0, 2.5), (14, 6, 5))
    k = meuble("meule", 24, "decor")
    k.met("Grise", tour([(.01, -5), (17, -5), (19, -3), (19, 3), (17, 5), (.01, 5)], 24).place(rx=math.pi / 2).place((0, 0, 21)))
    k.met("Fer", [cyl(2.6, -10, 10, 10).place(rx=math.pi / 2).place((0, 0, 21))])
    k.met("Bois", [bloc(-4, 4, s * 9 - 2.5, s * 9 + 2.5, 0, 24, .8) for s in (-1, 1)])
    k.col((0, 0, 20), (38, 22, 40))
    k = meuble("engrenage", 16, "decor")
    R, pts = 14, []
    for i in range(14):
        for d, r in ((0, R), (.2, R + 3), (.48, R + 3), (.68, R)):
            a = TAU * (i + d) / 14
            pts.append((r * math.cos(a), r * math.sin(a) + 16))
    k.met("Bronze", extrude(pts, -1.6, 1.6, .4))
    k.met("Fer", [cyl(3.4, -2.6, 2.6, 10).place(rx=math.pi / 2).place((0, 0, 16))] + [bloc(-1.2, 1.2, -2.2, 2.2, 4, 28, .3)])
    k.col((0, 0, 15), (32, 6, 30))
    k = meuble("palan", 8, "decor")                       # pend du plafond : origine en haut
    k.met("Bronze", [bloc(-5, 5, -1.6, 1.6, -3, 0, .4)])
    lot = []
    for x in (-3, 3):
        for i in range(10):
            lot.append(anneau_brise(1.7, 1.0, .7, n=1, pas=8, jeu=.01)[0].place((x, 0, -4.4 - i * 2.7), math.pi / 2 * (i % 2)))
    k.met("Fer", lot)
    k.met("Fer", tube([(-3, 0, -30), (-1, 0, -33), (2, 0, -34), (3.4, 0, -32), (2.6, 0, -30)], .8, 6))
    k = meuble("cadre_levage", 26, "decor")
    k.met("Bois", [bloc(s * 22 - 2, s * 22 + 2, -2, 2, 0, 40, .5) for s in (-1, 1)] + [bloc(-26, 26, -2.4, 2.4, 38, 43, .7)]
          + [tube([(s * 22, 0, 24), (s * 10, 0, 39)], 1.4, 6) for s in (-1, 1)])
    k.met("Corde", [tube([(x, 0, 38), (x * .5, 0, 12)], .5, 5) for x in (-6, 6)])
    k.met("Ebauche", pierre(alea("levage"), (15, 9, 10), 2, .12).place((0, 0, 4)))
    for s in (-1, 1):
        k.col((s * 22, 0, 20), (5, 5, 40))
    k.col((0, 0, 9), (16, 10, 12))
    # ---- vie quotidienne
    k = meuble("table_longue", 24)
    k.met("Bois", [bloc(-20, 20, -5, 5, 3.6, 4.8, .25)] + [bloc(x - 1, x + 1, -3.6, 3.6, 0, 3.7, .2) for x in (-17, 0, 17)]
          + [bloc(-19, 19, s * 8 - 1.4, s * 8 + 1.4, 1.8, 2.6, .2) for s in (-1, 1)] + [bloc(x - .6, x + .6, s * 8 - 1, s * 8 + 1, 0, 1.9, .1) for x in (-17, 17) for s in (-1, 1)])
    g = alea("table")
    k.met("Claire", [cyl(1.4, 4.8, 5.2, 8).place((x, g.uniform(-2.4, 2.4), 0)) for x in (-15, -8, -1, 7, 15)])
    k.met("Bronze", [cyl(.8, 4.8, 6.8, 7, 1.1).place((x, g.uniform(-2, 2), 0)) for x in (-11, 3, 11)])
    k.col((0, 0, 2.4), (40, 10, 4.8))
    k = meuble("table_ronde", 20)
    k.met("Bois", [cyl(11, 3.6, 4.8, 20), cyl(3, 0, 3.7, 10)] + [bloc(-2, 2, -2, 2, 0, 2.6, .4).place((15 * math.cos(a), 15 * math.sin(a), 0), a) for a in np.arange(5) * TAU / 5])
    k.met("Claire", [cyl(.9, 4.8, 6.4, 8, 1.1).place((8 * math.cos(a), 8 * math.sin(a), 0)) for a in np.arange(5) * TAU / 5 + .3])
    k.met("Os", [poly([(-1.6, 0), (1.6, 0), (2, 2.6), (0, 4), (-2, 2.6)], -.4, .4, .2).place(rx=-1.3).place((6 * math.cos(a), 6 * math.sin(a), 5.2), a + math.pi / 2) for a in np.arange(5) * TAU / 5])
    k.col((0, 0, 2.4), (20, 20, 4.8))
    k = meuble("banc_geant", 14)
    k.met("Bois", [bloc(-12, 12, -3, 3, 7, 9, .4)] + [bloc(s * 9 - 1.6, s * 9 + 1.6, -2.4, 2.4, 0, 7.2, .3) for s in (-1, 1)])
    k.col((0, 0, 4.5), (24, 6, 9))
    k = meuble("lit", 9)
    k.met("Bois", [bloc(-4, 4, -7, 7, 1, 2.4, .2), bloc(-4.2, 4.2, 6.2, 7.4, 0, 5, .3), bloc(-4.2, 4.2, -7.4, -6.4, 0, 3.2, .3)])
    k.met("Tissu", [bloc(-3.7, 3.7, -6.2, 3, 2.4, 3.3, .35)])
    k.met("Papier", [bloc(-2.8, 2.8, 3.6, 6, 2.4, 3.8, .6)])
    k.col((0, 0, 1.8), (8, 14, 3.6))
    k = meuble("jouets", 7)
    k.met("Bois", [bloc(-4, -1, -2, 1, 0, 3, .3), bloc(-3.4, -1.6, -1.4, .4, 3, 4.8, .3)])
    k.met("Claire", [bloc(1, 2.4, -1, .4, 0, 2.2, .2), bloc(.6, 2.8, -1.2, .6, 2.2, 4.6, .3), cyl(.9, 4.6, 6, 8).place((1.7, -.3, 0))])
    k.met("Bronze", [cyl(1.4, 0, .5, 10).place((x, -4, 0)) for x in (-2, 2, 4.6)])
    k = meuble("foyer", 14)
    g = alea("foyer")
    k.met("Sombre", [pierre(g, (4, 3, 2.4), 1).place((7 * math.cos(a), 7 * math.sin(a), 0), a) for a in np.arange(9) * TAU / 9])
    k.met("Bois", [cyl(.9, -4, 4, 6).place(rx=1.3).place((0, 0, 1.4), a) for a in (0, 1.1, 2.3)])
    k.met("Flamme", [flamme(7, 2.4, 1), flamme(4.5, 1.6, 2).place((2, 1, 0))])
    k.lumiere((0, 0, 7), (255, 160, 80), 55, 2.2)
    k.col((0, 0, 1.5), (16, 16, 3))
    k = meuble("brasero", 5)
    k.met("Sombre", [cyl(2.6, 0, 1.4, 8), cyl(1.1, 1.3, 7, 8, .8)])
    k.met("Bronze", tour([(.01, 6.6), (2, 7), (3.6, 9), (3.1, 9.2), (.01, 8.2)], 12))
    k.met("Flamme", flamme(4.2, 1.7, 3).place((0, 0, 8.4)))
    k.lumiere((0, 0, 13), (255, 176, 96), 44, 1.6)
    k.col((0, 0, 4.5), (6, 6, 9))
    k = meuble("lustre", 8, "decor")                      # origine en haut
    k.met("Bronze", [tour([(10, -22), (11.6, -21), (11.6, -19.4), (10, -19)], 20)] + [tube([(0, 0, -2), (11 * math.cos(a), 11 * math.sin(a), -20)], .4, 5) for a in np.arange(4) * TAU / 4])
    k.met("Flamme", [flamme(3, 1, i).place((11 * math.cos(a), 11 * math.sin(a), -19)) for i, a in enumerate(np.arange(6) * TAU / 6)])
    k.lumiere((0, 0, -16), (255, 196, 120), 70, 2.0)
    k = meuble("caisses", 9)
    for x, y, z, c, a in ((-3, 0, 0, 6, .1), (3.4, .6, 0, 5, -.3), (-1.6, 0, 6, 4.4, .5)):
        k.met("Bois", bloc(-c / 2, c / 2, -c / 2, c / 2, 0, c, .5).place((x, y, z), a))
        k.met("Fer", bloc(-c / 2 - .15, c / 2 + .15, -c / 2 - .15, c / 2 + .15, c * .44, c * .56, .1).place((x, y, z), a))
    k.col((0, 0, 4), (13, 7, 8))
    k = meuble("jarres", 9)
    for x, y, e in ((-3.4, 0, 1.0), (3, 1, .8), (1, -3.4, .55)):
        k.met("Tissu", tour([(.01, 0), (2, .3), (3.6, 3.4), (3, 6.4), (1.6, 7.6), (2.1, 8.6), (.01, 8.2)], 12).place((x / e, y / e, 0)).va(Matrix.Scale(e, 4)))
    k.col((0, 0, 3.5), (13, 9, 7))
    k = meuble("jarre_geante", 14, "decor")
    k.met("Tissu", tour([(.01, 0), (6, .6), (12, 10), (11, 22), (6, 27), (7.6, 30), (5.6, 30), (4.6, 27), (.01, 26)], 16))
    k.met("Bronze", [tour([(12.2, 9), (12.8, 9.6), (12.6, 12), (11.8, 12.4)], 16)])
    k.col((0, 0, 14), (22, 22, 28))
    k = meuble("coffre", 6)
    k.met("Bois", [bloc(-4, 4, -2.4, 2.4, 0, 3.6, .3), cyl(2.4, -4, 4, 10).place(ry=math.pi / 2).place((0, 0, 3.4))])
    k.met("Bronze", [bloc(x - .4, x + .4, -2.6, 2.6, 0, 6, .2) for x in (-3, 3)] + [bloc(-.8, .8, -2.9, -2.3, 2.4, 4, .2)])
    k.col((0, 0, 3), (8, 5, 6))
    # ---- savoir et serments
    k = meuble("casiers", 16)
    k.met("Bois", [bloc(-14, 14, 1.6, 3, 0, 22, .3)] + [bloc(-14, 14, -2.6, 1.8, z, z + .9, .15) for z in (0, 5.4, 10.8, 16.2, 21.6)] + [bloc(x - .6, x + .6, -2.6, 1.8, 0, 22, .2) for x in (-13.4, -4.4, 4.4, 13.4)])
    g = alea("casiers")
    for z in (.9, 6.3, 11.7, 17.1):
        for x in (-11.6, -8.8, -6, -2.4, .4, 3, 6.6, 9.4, 12):
            if g.random() < .8:
                r = g.uniform(.8, 1.25)
                k.met("Papier" if g.random() < .85 else "Bronze", cyl(r, -2.4, 1.8, 7).place(rx=math.pi / 2).place((x, 0, z + r)))
    k.col((0, .4, 11), (29, 6, 22))
    k = meuble("lutrin", 6)
    k.met("Sombre", [cyl(2, 0, 1, 8), cyl(.8, .9, 6, 8)])
    k.met("Bois", bloc(-3.6, 3.6, -2.4, 2.4, -.4, .4, .2).place(rx=.5).place((0, 0, 6.6)))
    k.met("Papier", bloc(-3, 3, -1.9, 1.9, .4, .75, .1).place(rx=.5).place((0, 0, 6.6)))
    k.col((0, 0, 3.5), (6, 5, 7))
    k = meuble("socle_outil", 7)
    k.met("Claire", [bloc(-4, 4, -4, 4, 0, 1.4, .4), bloc(-2.8, 2.8, -2.8, 2.8, 1.3, 7, .5), bloc(-3.6, 3.6, -3.6, 3.6, 6.8, 8.2, .4)])
    k.met("Bronze", bloc(-2, 2, -3.1, -2.7, 3, 5.4, .15))
    tete, manche = marteau(8)
    k.met("Poli", [tete.place((0, 0, 8.2)), manche.place((0, 0, 8.2))])
    k.col((0, 0, 4), (8, 8, 8))
    k = meuble("socle_vide", 14, "decor")
    k.met("Claire", [bloc(-12, 12, -12, 12, 0, 3, .9), bloc(-9, 9, -9, 9, 2.8, 9, .9), bloc(-10.6, 10.6, -10.6, 10.6, 8.6, 11, .7)])
    k.met("Bronze", [m.place((0, 0, 11.1), 0, math.pi / 2) if False else m.place(rx=math.pi / 2).place((0, 0, 11.3)) for m in anneau_brise(6, 4.4, .6)])
    k.col((0, 0, 5.5), (24, 24, 11))
    k = meuble("main_serment", 9)
    k.met("Claire", [bloc(-4, 4, -4, 4, 0, 5, .8)])
    k.met("Bronze", [bloc(-2.4, 2.4, -3, 2, 5, 6.4, .5)] + [bloc(x - .5, x + .5, 1.8, 5 - abs(x) * .4, 5.2, 6.2, .3) for x in (-1.8, -.6, .6, 1.8)] + [bloc(-4, -2.2, -2.4, -1.2, 5.2, 6.2, .3)])
    k.col((0, 0, 3), (8, 8, 6))
    k = meuble("gravats", 11, "decor")
    g = alea("gravats")
    k.met("Grise", [pierre(g, (g.uniform(3, 9), g.uniform(3, 8), g.uniform(2, 5)), 1, .22).place((g.uniform(-7, 7), g.uniform(-5, 5), -.3), g.random() * 6) for _ in range(8)])
    k.met("Mousse", [pierre(g, (7, 5, 1.4), 1).place((g.uniform(-6, 6), g.uniform(-4, 4), 0)) for _ in range(3)])
    k.col((0, 0, 1.5), (13, 10, 3))
    k = meuble("colonne_brisee", 12, "decor")
    k.met("Verte", [bloc(-6, 6, -6, 6, 0, 3, .8), cyl(4.2, 2.8, 17, 8)])
    k.met("Claire", [cyl(4.2, -7, 7, 8).place(ry=math.pi / 2).place((3, -9, 4))])
    k.met("Feuille", touffe(alea("col"), 9, 5, 2, (0, 0, 17), (.2, 1), 2))
    k.col((0, 0, 8), (11, 11, 17))
    k.col((3, -9, 4), (14, 8, 8))


def main_pose(k, plis, e=1.0, mat="Ebauche"):
    """Main de pierre dressée sur son poignet ; plis[i] = fermeture du doigt i (0..1)."""
    k.met(mat, [cyl(4.6 * e, 0, 5 * e, 9, 4 * e, .5), bloc(-6 * e, 6 * e, -2.6 * e, 2.6 * e, 4.6 * e, 15 * e, 1.6 * e)])
    for i, (x, l) in enumerate(((-4.4, 7.4), (-1.5, 8.6), (1.5, 8.2), (4.4, 6.4))):
        p, a = np.array((x * e, 0.0, 14.6 * e)), 0.0
        for q in range(3):
            a += plis[i] * .85
            v = np.array((0, -math.sin(a), math.cos(a))) * l * e * (.46, .36, .3)[q]
            k.met(mat, tube([tuple(p), tuple(p + v)], (1.5 - q * .2) * e, 7))
            p = p + v
        k.met("Bronze", cyl(1.65 * e, -.6 * e, .6 * e, 7).place((x * e, 0, 15.2 * e)))
    k.met(mat, tube([(5.4 * e, 0, 7 * e), (9.4 * e, -1 * e, 11 * e), (10.4 * e, -3 * e * plis[4], 15 * e)], 1.7 * e, 7))


def statues():
    for nom, plis in (("main_ouverte", (0, 0, 0, 0, 0)), ("main_poing", (1, 1, 1, 1, 1)), ("main_index", (1, 0, 1, 1, .5))):
        k = meuble(nom, 15, "decor")
        k.met("Sombre", bloc(-10, 10, -8, 8, 0, 3, .8))
        sous = Piece(bat, "tmp", "decor")
        main_pose(sous, plis, 1.25)
        for mat, l in sous.lots.items():
            k.met(mat, [Maille(q.V + (0, 0, 3), q.F) for q in l])
        k.col((0, 0, 12), (20, 14, 24))
    k = meuble("doigts_ratelier", 16)
    k.met("Bois", [bloc(s * 13 - 1, s * 13 + 1, -3, 3, 0, 15, .2) for s in (-1, 1)] + [bloc(-14, 14, -3.4, 3.4, z, z + 1, .15) for z in (2, 8, 14)])
    g = alea("doigts")
    for z, r in ((3, 2.4), (9, 2)):
        for x in range(-9, 10, 6):
            k.met("Ebauche", tour([(.01, -5), (r, -4), (r * .9, 3), (r * .6, 5), (.01, 5.4)], 8).place(rx=math.pi / 2).place((x, g.uniform(-1, 1), z + r)))
            k.met("Bronze", cyl(r * 1.04, -.6, .6, 8).place(rx=math.pi / 2).place((x, -3.6, z + r)))
    k.col((0, 0, 7.5), (29, 8, 15))

    def visage(k, mat, e, humeur):
        k.met(mat, poly([(x * e, z * e) for x, z in ((-8, 22), (-10, 15), (-8, 6), (-3.4, 0), (3.4, 0), (8, 6), (10, 15), (8, 22), (0, 25))], -3 * e, 3 * e, 1.6 * e))
        k.met(mat, [poly([(x * e, z * e) for x, z in ((-1.2, 17), (1.2, 17), (2.6, 9.4), (0, 8.2), (-2.6, 9.4))], -5.4 * e, -2.6 * e, .7 * e)]
              + [bloc(*sorted((s * 1.2 * e, s * 7.8 * e)), -4.4 * e, -2.6 * e, (17.2 + (humeur == 1) * s * s) * e, (18.8 + (humeur == 1)) * e, .6 * e) for s in (-1, 1)])
        k.met("Sombre", [bloc(*sorted((s * 2.6 * e, s * 6.4 * e)), -3.6 * e, -2.8 * e, (14.4 if humeur != 2 else 15.4) * e, 16.4 * e, .35 * e) for s in (-1, 1)])
        lev = {0: 0, 1: 1.0, 2: -1.0}[humeur]
        k.met("Sombre", poly([(x * e, z * e) for x, z in ((-4, 5 + lev), (0, 5.6), (4, 5 + lev), (0, 4.2 - (humeur == 2)))], -3.7 * e, -2.8 * e, .2 * e))
    for h in range(3):
        k = meuble(f"visage_{h}", 14, "decor")
        k.met("Sombre", bloc(-9, 9, -5, 5, 0, 4, .8))
        sous = Piece(bat, "tmp", "decor")
        visage(sous, "Ebauche" if h == 1 else "Claire", 1.0, h)
        for mat, l in sous.lots.items():
            k.met(mat, [Maille(q.V + (0, 0, 4), q.F) for q in l])
        k.met("Mousse", pierre(alea(f"v{h}"), (8, 4, 1.6), 1).place((3, 0, 27.4)))
        k.col((0, 0, 14), (20, 9, 28))
        k = meuble(f"masque_{h}", 0, "decor")             # accroché au mur, posé à sa hauteur
        visage(k, "Os" if h != 1 else "Bronze", .42, h)

    def gardien(k, mat, h, bras=0, outil=True):
        e = h / 30
        k.met(mat, [bloc(*sorted((s * 1.4 * e, s * 5.6 * e)), -3 * e, 3 * e, 0, 11 * e, 1.0 * e) for s in (-1, 1)])
        k.met(mat, [poly([(x * e, z * e) for x, z in ((-5.4, 10), (5.4, 10), (8.4, 22), (6, 24), (-6, 24), (-8.4, 22))], -4 * e, 4 * e, 1.2 * e),
                    poly([(x * e, z * e) for x, z in ((-3, 24), (3, 24), (3.6, 29), (0, 31), (-3.6, 29))], -3.2 * e, 3.2 * e, 1.0 * e)])
        for s in (-1, 1):
            main_ = (s * 9.6 * e, -(2 + 5 * bras) * e, (11 + 12 * bras) * e)
            k.met(mat, tube([(s * 8.4 * e, 0, 21.5 * e), (s * 10.4 * e, -1 * e, 16 * e), main_], 2.1 * e, 7))
            k.met(mat, bloc(-2 * e, 2 * e, -2 * e, 2 * e, -2.4 * e, 1.4 * e, .6 * e).place(main_))
        k.met("Bronze", [bloc(-5.7 * e, 5.7 * e, -4.3 * e, 4.3 * e, 10.4 * e, 12.4 * e, .3 * e)] + [m.place((0, -4.4 * e, 18.4 * e)) for m in anneau_brise(3 * e, 1.9 * e, .7 * e)])
        k.met("Ambre", bloc(-2.2 * e, 2.2 * e, -3.5 * e, -3.1 * e, 27 * e, 27.9 * e, .1 * e))
        if outil:
            k.met("Fer", [cyl(.7 * e, 0, 22 * e, 7).place((-10.8 * e, -3 * e, 0)), bloc(-14 * e, -7.6 * e, -5 * e, -1 * e, 20 * e, 25 * e, .8 * e)])
    k = meuble("gardien", 14, "decor")
    k.met("Sombre", bloc(-11, 11, -7, 7, 0, 3, .8))
    sous = Piece(bat, "tmp", "decor")
    gardien(sous, "Grise", 34)
    for mat, l in sous.lots.items():
        k.met(mat, [Maille(q.V + (0, 0, 3), q.F) for q in l])
    k.col((0, 0, 18), (24, 13, 36))
    k = meuble("gardien_grand", 30, "decor")              # porte la voûte du vestibule
    k.met("Sombre", [bloc(-24, 24, -15, 15, 0, 6, 1.5)])
    sous = Piece(bat, "tmp", "decor")
    gardien(sous, "Verte", 92, 1, False)
    for mat, l in sous.lots.items():
        k.met(mat, [Maille(q.V + (0, 0, 6), q.F) for q in l])
    k.met("Claire", [bloc(-34, 34, -14, 6, 96, 104, 1.5), bloc(-24, 24, -10, 8, 103, 110, 1)])
    k.col((0, 0, 40), (44, 28, 80))
    k = meuble("gardien_tombe", 26, "decor")
    sous = Piece(bat, "tmp", "decor")
    gardien(sous, "Grise", 36, 0, False)
    for mat, l in sous.lots.items():
        k.met(mat, [Maille(q.V.copy(), q.F).place(rx=-math.pi / 2).place((0, -16, 4)) for q in l])
    k.met("Mousse", [pierre(alea("tombe"), (14, 10, 3), 1).place((3, -4, 7))])
    k.col((0, 2, 4), (20, 36, 8))
    for q, part in enumerate((.35, .65)):
        k = meuble(f"inacheve_{q}", 34, "decor")          # colosse encore pris dans son bloc
        sous = Piece(bat, "tmp", "decor")
        gardien(sous, "Ebauche", 62 + q * 16, 0, False)
        for mat, l in sous.lots.items():
            if mat == "Ebauche":
                k.met(mat, l)
        g = alea(f"ina{q}")
        h = (62 + q * 16) * part
        k.met("Roche", [bloc(-24, 24, -3, 12, 0, h, 2), bloc(-26, -15, -11, 2, 0, h * .8, 2), bloc(14, 25, -9, 4, 0, h * .55, 2)])
        k.met("Roche", [pierre(g, (g.uniform(6, 12), 8, g.uniform(4, 9)), 1, .2).place((g.uniform(-28, 28), g.uniform(-18, -12), 0)) for _ in range(5)])
        k.met("Bois", [bloc(x - .8, x + .8, -15, -13.4, 0, h + 8, .2) for x in (-22, -8)] + [bloc(-23, -7, -17, -11, z, z + 1, .2) for z in (h * .5, h + 6)])
        k.col((0, 0, h / 2), (52, 26, h))
    k = meuble("bloc_taille", 14, "decor")
    g = alea("taille")
    k.met("Roche", [bloc(-11, 7, -7, 7, 0, 9, .9), bloc(-8, 4, -5, 5, 9, 15, .9)])
    k.met("Roche", [pierre(g, (5, 4, 3), 1).place((g.uniform(8, 13), g.uniform(-8, 8), 0)) for _ in range(4)])
    k.met("Bronze", [bloc(-6, -1, -7.4, -7, 3, 6, .1)])
    k.col((-2, 0, 7), (18, 14, 14))
    k = meuble("traineau", 20, "decor")
    k.met("Bois", [bloc(-16, 16, s * 6 - 1.2, s * 6 + 1.2, 1, 3, .5) for s in (-1, 1)] + [bloc(x - 1, x + 1, -7, 7, 3, 4, .3) for x in (-12, 0, 12)])
    k.met("Ebauche", pierre(alea("trn"), (20, 10, 9), 2, .1).place((0, 0, 4)))
    k.met("Bronze", [cyl(1.6, -10, 10, 9).place(rx=math.pi / 2).place((x, 0, 1.4)) for x in (-19, 19)])
    k.col((0, 0, 6), (34, 15, 12))


def machines():
    k = meuble("vanne", 18, "decor")
    k.met("Fer", [cyl(2, 0, 16, 9)] + [tube([(0, -3, 18), (11 * math.cos(a), -3, 18 + 11 * math.sin(a))], .7, 6) for a in np.arange(6) * TAU / 6] + [cyl(2.4, -5, -1, 9).place(rx=math.pi / 2).place((0, 0, 18))])
    k.met("Bronze", [m.place((0, -3, 18)) for m in anneau_brise(12, 10, 1.6, n=1, jeu=.0, pas=24)])
    k.met("Sombre", bloc(-7, 7, -4, 4, 0, 3, .8))
    k.col((0, -2, 15), (24, 6, 30))
    k = meuble("tuyaux", 16, "decor")
    for x, h, r in ((-9, 44, 3), (-2, 34, 4), (7, 52, 2.6)):
        k.met("Bronze", tube([(x, 2, 0), (x, 2, h - 8), (x, 0, h - 2), (x, -5, h)], r, 9))
        k.met("Fer", [cyl(r + .8, z, z + 1.6, 9).place((x, 2, 0)) for z in (1, h * .45)])
        k.met("Sombre", disque(r * .7, 0, 9).place(rx=math.pi / 2).place((x, -5.2, h)))
    k.col((0, 2, 10), (26, 9, 20))
    k = meuble("miroir", 14, "decor")
    k.met("Sombre", [bloc(-8, 8, -5, 5, 0, 3, .8)])
    k.met("Bronze", [tube([(-11, 0, 3), (-11, 0, 18)], 1.4, 7), tube([(11, 0, 3), (11, 0, 18)], 1.4, 7), bloc(-12, 12, -1.6, 1.6, 2.6, 4.2, .4)] + [m.place((0, 0, 18)) for m in anneau_brise(11, 9, 2, n=1, jeu=0, pas=28)])
    k.met("Poli", cyl(9.4, -.6, .6, 24).place(rx=math.pi / 2).place((0, 0, 18)))
    k.col((0, 0, 14), (24, 7, 28))
    k = meuble("cadran", 0, "decor")                      # au sol, on marche dessus
    k.met("Bronze", [disque(80, .25, 48, 74), disque(54, .25, 40, 51)] + [bloc(56, 72, -1.2, 1.2, .05, .4, .1).place(rz=a) for a in np.arange(12) * TAU / 12])
    k.met("Claire", disque(73, .2, 48, 55))
    k.met("Poli", poly([(0, 0), (34, 0), (0, 40)], -1, 1, .4).place(rz=1.2))
    k.col((10, 26, 10), (6, 30, 20))
    k = meuble("bassin_trempe", 32, "decor")
    t = rect(-26, 26, -16, 16, 0)
    k.met("Verte", profil([(0, 0), (0, 4.6), (-.8, 5.4), (-4, 5.4), (-4.4, 4.6), (-4.4, 0)], t, True))
    k.met("Eau", pan_eau(-22, 22, -12, 12, 3.4))
    k.met("Bronze", [bloc(x - .8, x + .8, s * 16 - .6, s * 16 + .6, 0, 5.6, .2) for x in (-20, 0, 20) for s in (-1, 1)])
    k.col((0, 0, 2.7), (52, 32, 5.4))
    k = meuble("grille_vapeur", 0, "decor")
    k.met("Sombre", disque(9, .15, 16))
    k.met("Fer", [bloc(-8.6, 8.6, y - .6, y + .6, .1, .45, .1) for y in (-5.4, -2.7, 0, 2.7, 5.4)])
    k.met("Lueur", disque(2.2, .2, 10))
    k = meuble("grue", 22, "decor")
    k.met("Bois", [bloc(-2.4, 2.4, -2.4, 2.4, 0, 40, .6), tube([(0, 0, 36), (0, -26, 46)], 1.8, 7), tube([(0, 0, 20), (0, -15, 41)], 1.2, 6), bloc(-7, 7, -7, 7, 0, 3, .8)])
    k.met("Corde", tube([(0, -26, 46), (0, -26, 20)], .5, 5))
    k.met("Fer", tube([(0, -26, 20), (0, -28, 17), (0, -26, 15), (0, -24, 17)], .9, 6))
    k.col((0, 0, 20), (6, 6, 40))
    k = meuble("jambe_bronze", 20, "decor")               # pend : origine en haut
    k.met("Bronze", [tour([(.01, -46), (6, -45), (7.6, -30), (6, -24), (8.6, -14), (7, -4), (.01, -3)], 12), bloc(-7, 7, -16, 4, -54, -45, 2)])
    k.met("Fer", [tube([(0, 0, -3), (0, 0, 14)], 1, 6), cyl(8.9, -26, -22, 12)])
    k = meuble("champignons", 9, "decor")
    g = alea("champi")
    for i in range(9):
        x, y, h = g.uniform(-7, 7), g.uniform(-6, 6), g.uniform(2, 8)
        k.met("Os", cyl(.5, 0, h, 6).place((x, y, 0)))
        k.met("Lueur", tour([(.01, h + h * .3), (h * .24, h + h * .18), (h * .42, h - .2), (.01, h)], 9).place((x, y, 0)))
    k.lumiere((0, 0, 9), (170, 236, 180), 36, 1.2)
    k = meuble("lianes", 0, "jungle")                     # pendent : origine en haut
    g = alea("lianes")
    for i in range(5):
        t_, f = liane(g.uniform(-12, 12), g.uniform(-3, 3), 0, -g.uniform(18, 46), g, .35, 12, 2.4, 3)
        k.met("Racine", t_)
        k.met("Feuille" if i % 2 else "FeuilleB", f)
    k = meuble("plantes", 8, "jungle")
    g = alea("plantes")
    k.met("Feuille", [fougere(g, 8, 9, (0, 0, .2)), fougere(g, 6, 6, (6, 3, .2))])
    k.met("FeuilleB", touffe(g, 9, 6, 2.4, (-5, -2, 0), (.3, 1.2), 3))
    k.met("Fleur", touffe(g, 8, 3, 1.8, (-5, -2, 4), (.2, .9), 2))
    k = meuble("racines_mur", 8, "jungle")                # contre un mur, monte jusqu'à 48
    g = alea("racmur")
    k.met("Racine", [racine([(x, 2, 48), (x + g.uniform(-9, 9), -1, 30), (x + g.uniform(-12, 12), 0, 12), (x + g.uniform(-14, 14), -g.uniform(5, 14), .4)], g.uniform(1.4, 2.6), .6, 7, 4, i) for i, x in enumerate((-18, 0, 17))])
    k.met("Feuille", [touffe(g, 7, 5, 2, (g.uniform(-18, 18), 0, g.uniform(10, 40)), (0, .8), 2) for _ in range(6)])
    k.col((0, 0, 5), (30, 6, 10))
    k = meuble("banniere", 0, "decor")                    # au mur, origine en haut
    k.met("Bronze", [cyl(.7, -7, 7, 7).place(ry=math.pi / 2)])
    k.met("Tissu", poly([(-6, -.4), (6, -.4), (6, -26), (0, -22), (-6, -26)], -.5, .1, .1))
    k.met("Poli", [m.place((0, -.7, -9)) for m in anneau_brise(3.6, 2.4, .4)])


def pan_eau(x0, x1, y0, y1, z):
    return Maille([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], [(0, 1, 2, 3)])


mobilier()
statues()
machines()
