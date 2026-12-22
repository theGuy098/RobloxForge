"""Pièces témoins de la phase 2 : le niveau de détail attendu partout. sh tools/blender/blender ... temoin.py -- vue[,vue]"""
import math
import os
import random
import sys

import bpy  # noqa: F401
from mathutils import Matrix

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import commun  # noqa: E402
import details as D  # noqa: E402

TAU = 2 * math.pi
bat = commun.Batiment("temoin", "Pièces témoins", (400, 400), (1, 1))
bat.angle_lisse = 38
M = bat.materiau
M("Taille", (214, 200, 172), "Limestone", texture="pierre_taille")
M("Pierre", (222, 209, 182), "Limestone", texture="pierre_lisse")
M("Marbre", (236, 228, 214), "Marble", texture="marbre")
M("Vert", (58, 92, 82), "Marble", texture="marbre")
M("Dalle", (232, 222, 204), "Marble", texture="dallage")
M("Bois", (112, 68, 42), "Wood", texture="bois")
M("Sculpte", (118, 72, 44), "Wood", texture="bois_sculpte")
M("Or", (214, 168, 84), "Metal", texture="metal_martele")
M("Cisele", (204, 156, 74), "Metal", texture="or_cisele")
M("Bronze", (150, 104, 62), "Metal", texture="metal_martele")
M("Verre", (255, 226, 168), "Neon", emission=2.2)
M("Papier", (226, 208, 170), "SmoothPlastic", texture="papier")
M("Tapis", (134, 26, 34), "Fabric", texture="tapis")
M("Damas", (128, 24, 34), "Fabric", texture="tissu_damas")
M("Bleu", (40, 62, 124), "Fabric", texture="tissu_damas")
M("Feuille", (72, 118, 62), "LeafyGrass")
M("Feuille2", (104, 146, 74), "LeafyGrass")
M("Fleur", (206, 92, 104), "Fabric")
M("Eau", (118, 178, 186), "Glass", transparence=.45, texture="verre_souffle")
M("Filet", (214, 236, 238), "Glass", transparence=.35)
M("Plomb", (52, 50, 52), "Metal", texture="metal_martele")
for n_, c_ in dict(Rubis=(142, 44, 46), Grenat=(104, 36, 48), Saphir=(56, 82, 134), Nuit=(42, 56, 98), Ciel=(118, 150, 172), Ambre=(206, 156, 78), Miel=(186, 122, 60), Emeraude=(66, 108, 82), Opale=(214, 204, 182)).items():
    M("V" + n_, c_, "Glass", transparence=.10, emission=.42, texture="verre_souffle")
M("Terre", (70, 50, 38), "Slate")
CUIRS = []
for i, c in enumerate([(116, 34, 36), (38, 70, 54), (40, 52, 92), (104, 66, 40), (168, 122, 70), (66, 40, 60)]):
    M(f"Cuir{i}", c, "Leather", texture="cuir")
    CUIRS.append(f"Cuir{i}")


def pilier(nom="pilier", H=46.0):
    k = bat.kit(nom)
    # soubassement carré mouluré, panneaux sculptés
    D.boite(k, "Pierre", (0, 0, 0.5), (11, 11, 1.0), 0.15)
    D.boite(k, "Marbre", (0, 0, 3.4), (9.4, 9.4, 5.0), 0.18)
    D.moulure(k, "Pierre", D.corniche(1.0, 0.8)[::-1] and [(0.8, 0), (0.8, 0.25), (0.55, 0.35), (0.45, 0.6), (0.2, 0.75), (0.12, 1.0), (0, 1.0)],
              D.cadre_rect(0, 0, 9.4, 9.4, 1.0), True)
    D.moulure(k, "Pierre", D.corniche(1.1, 0.9), D.cadre_rect(0, 0, 9.4, 9.4, 5.4), True)
    for q in range(4):
        m = Matrix.Rotation(q * TAU / 4, 4, "Z") @ Matrix.Translation((0, -4.72, 3.55))
        r = Matrix.Rotation(math.pi / 2, 4, "X")
        D.moulure(k, "Or", [(0, 0), (0.10, 0.16), (0.24, 0.16), (0.34, 0)], [(-3.6, -1.35, 0), (3.6, -1.35, 0), (3.6, 1.35, 0), (-3.6, 1.35, 0)], True, m @ r)
        D.tour(k, "Cisele", [(1.0, 0), (1.0, 0.10), (0.72, 0.16), (0.60, 0.12), (0.22, 0.12), (0.16, 0.30), (0.001, 0.36)], 24, m @ r,
               lambda a, t, z: 1 + (0.12 * math.cos(8 * a) if 0.05 < t < 0.6 else 0))
        for s in (-1, 1):
            D.spirale(k, "Cisele", (s * 2.1, -0.10, 0), 0.72, 1.6, 0.11, m, s, 0 if s > 0 else math.pi, 26)
            D.acanthe(k, "Cisele", 1.0, 0.7, m @ Matrix.Translation((s * 1.35, 0, 0)) @ Matrix.Rotation(-s * math.pi / 2, 4, "Y"), 0.2, 3, 8, 8)
    z = 6.5
    # base attique : tores et scotie
    att = [(4.5, 0), (4.5, .3)] + [(4.15 + .42 * math.sin(math.pi * i / 6), .3 + .85 * i / 6) for i in range(7)] + [(3.95, 1.25)] + \
          [(3.95 - .35 * math.sin(math.pi * i / 5), 1.25 + .7 * i / 5) for i in range(6)] + [(3.85 + .26 * math.sin(math.pi * i / 5), 2.0 + .55 * i / 5) for i in range(6)] + [(3.6, 2.65)]
    D.tour(k, "Marbre", [(r, z + h) for r, h in att], 40)
    # fût cannelé, léger galbe, bague
    H1 = H - 9.0
    D.tour(k, "Pierre", [(3.45 - 0.45 * (i / 8) ** 1.6, z + 2.6 + (H1 - z - 2.6) * i / 8) for i in range(9)], 120, module=D.cannelures(20, 0.085), bouchons=False)
    for zz, r in ((z + 13.0, 3.52), (H1 - 0.4, 3.2)):
        D.tour(k, "Cisele", [(r - .1, zz), (r + .12, zz + .1), (r + .22, zz + .4), (r + .12, zz + .7), (r - .1, zz + .8)], 40, bouchons=False)
        D.perles(k, "Or", (0, 0, zz + .4), r + .26, 22, .16, 5)
    # chapiteau : corbeille, deux rangs d'acanthe, volutes, tailloir
    D.tour(k, "Pierre", [(2.85, H1), (2.8, H1 + 2.5), (3.1, H1 + 4.4), (4.0, H1 + 5.9)], 32)
    D.rang_feuilles(k, "Pierre", 8, 2.85, H1 + .5, 4.9, 1.75, 0.0, sortie=0.34, lobes=3)
    D.rang_feuilles(k, "Marbre", 8, 3.0, H1 + .2, 3.0, 1.75, 0.5, sortie=0.46, lobes=3)
    for q in range(4):
        m = Matrix.Rotation(q * TAU / 4, 4, "Z")
        for s in (-1, 1):
            D.spirale(k, "Or", (s * 3.15, -4.0, H1 + 4.75), 1.15, 2.1, 0.24, m, s, math.pi / 2, 44)
            D.tube(k, "Or", [(s * x, y, H1 + z_) for x, y, z_ in ((3.15, -4.0, 5.9), (2.2, -3.95, 5.75), (1.3, -3.7, 5.1), (.8, -3.4, 4.0), (.6, -3.1, 2.8))], lambda t: .24 - .1 * t, 7)
        m2 = Matrix.Rotation(q * TAU / 4, 4, "Z") @ Matrix.Translation((0, -4.45, H1 + 6.3)) @ Matrix.Rotation(math.pi / 2, 4, "X")
        D.tour(k, "Cisele", [(.8, -.3), (.85, .1), (.5, .25), (.3, .2), (.2, .4), (.001, .5)], 20, m2, lambda a, t, z_: 1 + .18 * math.cos(6 * a) * (t < .6))
    D.boite(k, "Marbre", (0, 0, H1 + 6.35), (8.6, 8.6, .9), .15)
    D.moulure(k, "Pierre", D.corniche(1.7, 1.2), D.cadre_rect(0, 0, 8.6, 8.6, H1 + 6.7), True)
    D.boite(k, "Pierre", (0, 0, H1 + 8.7), (10.6, 10.6, .7), .12)


def lampadaire(nom="lampadaire"):
    k = bat.kit(nom, "decor")
    # piédestal en bois sculpté
    D.boite(k, "Marbre", (0, 0, .4), (7.0, 7.0, .8), .12)
    D.boite(k, "Sculpte", (0, 0, 3.4), (5.4, 5.4, 5.4), .12)
    D.moulure(k, "Bois", [(.7, 0), (.7, .3), (.45, .45), (.35, .8), (.1, 1.0), (0, 1.0)], D.cadre_rect(0, 0, 5.4, 5.4, .8), True)
    D.moulure(k, "Bois", D.corniche(1.0, .8), D.cadre_rect(0, 0, 5.4, 5.4, 5.6), True)
    D.boite(k, "Marbre", (0, 0, 6.75), (6.7, 6.7, .3), .1)
    for a in (-1, 1):
        for b in (-1, 1):
            D.tour(k, "Bois", [(.42, 1.8), (.42, 2.0), (.28, 2.2), (.34, 3.4), (.28, 4.9), (.42, 5.2), (.42, 5.6)], 16, Matrix.Translation((a * 2.65, b * 2.65, 0)), D.cannelures(8, .12))
    for q in range(4):
        m = Matrix.Rotation(q * TAU / 4, 4, "Z") @ Matrix.Translation((0, -2.72, 3.6)) @ Matrix.Rotation(math.pi / 2, 4, "X")
        D.moulure(k, "Or", [(0, 0), (.08, .13), (.2, .13), (.28, 0)], [(-1.9, -1.5, 0), (1.9, -1.5, 0), (1.9, 1.5, 0), (-1.9, 1.5, 0)], True, m)
        D.tour(k, "Cisele", [(1.05, 0), (1.05, .1), (.9, .2), (.9, .05)], 28, m, bouchons=False)
        D.tour(k, "Or", [(1, 0), (.55, .12), (.12, .34), (.001, .36)], 32, m, lambda a, t, z_: .55 + .45 * abs(math.cos(4 * a)) ** 1.5 if t < .3 else 1)
    z = 6.9
    # pied : trois griffes, balustre godronné, fût torsadé
    for q in range(4):
        m = Matrix.Rotation(q * TAU / 4 + TAU / 8, 4, "Z")
        D.tube(k, "Bronze", [(m @ __import__('mathutils').Vector(p)) for p in ((1.9, 0, z + .3), (1.75, 0, z + .75), (1.2, 0, z + 1.0), (.7, 0, z + 1.6), (.5, 0, z + 2.2))], lambda t: .30 - .1 * t, 8)
        D.bille(k, "Bronze", m @ __import__('mathutils').Vector((1.95, 0, z + .32)), .42, 10)
        for d in (-.35, 0, .35):
            D.tube(k, "Or", [m @ Matrix.Rotation(d, 4, "Z") @ __import__('mathutils').Vector(p) for p in ((1.95, 0, z + .5), (2.3, 0, z + .42), (2.5, 0, z + .05))], lambda t: .11 * (1 - .7 * t), 6)
    D.tour(k, "Cisele", [(.5, z + 1.3), (1.0, z + 1.5), (1.15, z + 2.0), (.95, z + 2.6), (.5, z + 3.0), (.42, z + 3.2), (.62, z + 3.35), (.62, z + 3.5), (.4, z + 3.65)], 48, module=lambda a, t, z_: 1 + (.10 * abs(math.sin(8 * a)) if .1 < t < .55 else 0))
    D.rang_feuilles(k, "Or", 6, .38, z + 3.5, 1.9, .9, sortie=.35, nu=8, nv=9)
    n = 40
    D.tour(k, "Bronze", [(.42 - .12 * i / n, z + 3.6 + 7.0 * i / n) for i in range(n + 1)], 24, module=lambda a, t, z_: 1 + .20 * math.cos(3 * a - t * 14))
    D.tour(k, "Cisele", [(.3, z + 10.4), (.62, z + 10.6), (.62, z + 10.8), (.36, z + 11.0), (.5, z + 11.3), (1.15, z + 11.9), (1.3, z + 12.3), (1.2, z + 12.4)], 32, module=lambda a, t, z_: 1 + .06 * abs(math.sin(8 * a)))
    D.rang_feuilles(k, "Or", 8, .55, z + 11.0, 1.5, .8, sortie=.7, nu=8, nv=9)
    # lanterne : globe à côtes, cage, couronne et fleuron
    D.tour(k, "Verre", [(1.45 * math.sin(math.pi * (.09 + .82 * i / 12)), z + 14.0 - 1.75 * math.cos(math.pi * (.09 + .82 * i / 12))) for i in range(13)], 32)
    for q in range(8):
        a = TAU * q / 8
        D.tube(k, "Bronze", [(1.56 * math.sin(math.pi * t) * math.cos(a), 1.56 * math.sin(math.pi * t) * math.sin(a), z + 14.0 - 1.86 * math.cos(math.pi * t)) for t in [.08 + .84 * i / 14 for i in range(15)]], .075, 6)
    D.tour(k, "Or", [(1.55, z + 13.9), (1.68, z + 13.95), (1.68, z + 14.1), (1.55, z + 14.15)], 40, bouchons=False)
    D.perles(k, "Or", (0, 0, z + 14.02), 1.70, 24, .08, 6)
    D.tour(k, "Cisele", [(.55, z + 15.55), (.95, z + 15.6), (.95, z + 15.8), (.6, z + 16.0), (.4, z + 16.6), (.12, z + 16.9)], 24)
    D.rang_feuilles(k, "Or", 8, .75, z + 15.7, .95, .5, sortie=.5, nu=6, nv=7)
    D.tour(k, "Or", [(.10, z + 16.8), (.30, z + 17.05), (.10, z + 17.3), (.16, z + 17.5), (.001, z + 18.2)], 16)
    k.lumiere((0, 0, z + 14), (255, 214, 150), 46, 1.4)


def rayonnage(nom="rayonnage", L=26.0, H=34.0, P=4.2, graine=1):
    k = bat.kit(nom, "mobilier")
    r = random.Random(graine)
    D.boite(k, "Bois", (0, P / 2 - .15, H / 2), (L, .3, H), 0)
    D.boite(k, "Sculpte", (0, -.1, 1.3), (L + .8, P + .4, 2.6), .12)
    D.moulure(k, "Bois", [(.35, 0), (.35, .3), (.2, .45), (0, .6)], [(-L / 2 - .4, -P / 2 - .3, 2.4), (L / 2 + .4, -P / 2 - .3, 2.4)])
    for t in (-1, 0, 1):
        x = t * (L / 2 - .55)
        D.boite(k, "Bois", (x, -.05, H / 2 + 1), (1.1, P, H - 2), .08)
        y = -P / 2 - .22
        D.boite(k, "Bois", (x, y, 3.6), (1.35, .55, 1.8), .1)
        D.tour(k, "Bois", [(.5, 4.5), (.5, 4.7), (.38, 4.9), (.40, 6), (.36, H - 6.5), (.5, H - 6.2), (.5, H - 5.9)], 40, Matrix.Translation((x, y, 0)), D.cannelures(12, .14))
        D.rang_feuilles(k, "Or", 6, .33, H - 5.9 - 1.9, 1.7, .75, m=None) if False else None
        for q in range(5):
            D.acanthe(k, "Or", 1.7, .75, Matrix.Translation((x, y, H - 5.6)) @ Matrix.Rotation((q - 2) * .7, 4, "Z") @ Matrix.Translation((0, -.32, 0)), .4, 3, 7, 8)
        D.boite(k, "Bois", (x, y, H - 3.7), (1.5, .9, .35), .08)
    etages = 7
    pas = (H - 6.8) / etages
    for col in (-1, 1):
        x0, x1 = (-L / 2 + 1.1, -.55) if col < 0 else (.55, L / 2 - 1.1)
        for e in range(etages):
            z = 2.8 + e * pas
            D.boite(k, "Bois", ((x0 + x1) / 2, 0, z - .14), (x1 - x0, P - .5, .28), 0)
            D.moulure(k, "Bois", [(0, -.28), (.10, -.24), (.16, -.12), (.10, 0), (0, 0)], [(x0, -P / 2 + .25, z), (x1, -P / 2 + .25, z)])
            x = x0 + .1
            mode = r.random()
            while x < x1 - 1.0:
                if mode < .16 and x > x0 + 3 and x < x1 - 4:  # pile couchée et objet
                    zz = z
                    for _ in range(r.randint(2, 3)):
                        ep, h, pr = r.uniform(.45, .7), r.uniform(2.4, 3.0), r.uniform(1.8, 2.3)
                        D.livre(k, r.choice(CUIRS), "Papier", "Or", 0, 0, 0, ep, h, pr,
                                Matrix.Translation((x + .1, -1.2, zz + ep)) @ Matrix.Rotation(math.pi / 2, 4, "Y") @ Matrix.Translation((0, 0, 0)), nerfs=2)
                        zz += ep
                    D.tour(k, "Cisele", [(.45, 0), (.5, .1), (.15, .3), (.12, .5), (.001, .6)], 14, Matrix.Translation((x + 1.5, -.2, zz)))
                    D.bille(k, "Vert", (x + 1.5, -.2, zz + 1.05), .55, 12)
                    x += 3.3
                    mode = 1
                    continue
                serie, dore = r.randint(2, 6), r.choice(("Or", "Cisele", "Bronze"))
                c, h, pr, ep = r.choice(CUIRS), r.uniform(.62, .86) * (pas - .3), r.uniform(1.9, 2.5), r.uniform(.42, .78)
                for _ in range(serie):
                    e2 = ep * r.uniform(.92, 1.1)
                    if x + e2 > x1 - .1:
                        x = x1
                        break
                    D.livre(k, c, "Papier", dore, x, -P / 2 + .75 + r.uniform(0, .18), z, e2, h * r.uniform(.98, 1.02), pr, nerfs=r.choice((2, 3)))
                    x += e2 + .015
                if r.random() < .28 and x < x1 - 1.8:
                    D.livre(k, r.choice(CUIRS), "Papier", "Or", x + .12 * h + .02, -P / 2 + .8, z + .05, .5, h * .9, 2.0, incl=-.16, nerfs=2)
                    x += .5 + .20 * h
    # frise, corniche à denticules, fronton
    D.boite(k, "Sculpte", (0, -.25, H - 2.6), (L, P + .5, 1.9), .06)
    y = -P / 2 - .5
    D.moulure(k, "Bois", D.corniche(1.5, 1.1), [(-L / 2, P / 2, H - 1.7), (-L / 2, y, H - 1.7), (L / 2, y, H - 1.7), (L / 2, P / 2, H - 1.7)])
    n = int(L / .9)
    for i in range(n):
        D.boite(k, "Bois", (-L / 2 + (i + .5) * L / n, y - .28, H - 1.55), (.5, .42, .42), .05, seg=1)
    D.boite(k, "Bois", (0, -.2, H - .1), (L + 1.2, P + 1.2, .25), .05)
    for s in (-1, 1):
        D.spirale(k, "Sculpte", (s * 3.2, y + .5, H + 1.5), 1.5, 1.8, .34, None, -s, -math.pi / 2, 34)
        D.tube(k, "Sculpte", [(s * (4.4 + 8 * t), y + .5, H + .35 + 1.7 * (1 - t) ** 2) for t in [i / 10 for i in range(11)]], lambda t: .36 - .16 * t, 8)
    m = Matrix.Translation((0, y + .45, H + 2.2)) @ Matrix.Rotation(math.pi / 2, 4, "X")
    D.tour(k, "Cisele", [(1.9, -.3), (1.9, .1), (1.7, .3), (1.55, .1), (1.5, .1)], 40, m)
    D.tour(k, "Bleu", [(1.52, .08), (.01, .12)], 32, m, bouchons=False)
    D.tour(k, "Or", [(1.4, .1), (.5, .3), (.15, .5), (.001, .55)], 64, m, lambda a, t, z_: .42 + .58 * abs(math.cos(4 * a)) ** 3 if t < .3 else 1)
    D.acanthe(k, "Or", 1.8, 1.5, Matrix.Translation((0, y + .5, H + 3.9)), .3)


def banc(nom="banc", L=11.0):
    k = bat.kit(nom, "mobilier")
    for s in (-1, 1):
        x = s * (L / 2 - .5)
        for y in (-1.2, 1.2):
            D.tour(k, "Bois", [(.3, 0), (.36, .15), (.2, .35), (.32, .7), (.36, 1.1), (.2, 1.5), (.3, 1.7), (.3, 2.1)], 16, Matrix.Translation((x, y, 0)))
        D.tube(k, "Bois", [(x, 1.3, 2.0), (x, 1.55, 3.6), (x, 1.85, 5.6)], .26, 8)
        D.tube(k, "Bois", [(x, 1.6, 3.9), (x, .6, 4.05), (x, -.7, 3.9), (x, -1.25, 3.5)], .24, 8)
        D.spirale(k, "Bois", (0, 0, 0), .5, 1.4, .17, Matrix.Translation((x, -1.25, 3.05)) @ Matrix.Rotation(math.pi / 2, 4, "Z"), -s, math.pi / 2, 22)
        D.tour(k, "Bois", [(.2, 2.1), (.3, 2.4), (.18, 2.8), (.2, 3.0)], 12, Matrix.Translation((x, -1.25, 0)))
        D.tour(k, "Or", [(.28, 0), (.34, .15), (.12, .35), (.2, .55), (.001, .8)], 14, Matrix.Translation((x, 1.9, 5.75)))
    D.boite(k, "Bois", (0, 0, 2.15), (L, 3.3, .45), .12)
    D.moulure(k, "Sculpte", [(0, 0), (.12, .06), (.12, .5), (0, .55)], D.cadre_rect(0, 0, L - 1, 2.8, 1.45), True)
    # coussin capitonné : creux et boutons
    nx = 7
    D.grille(k, "Damas", lambda u, v: ((u - .5) * (L - 1.3), (v - .5) * 2.9,
             2.35 + .75 * (1 - abs(2 * u - 1) ** 10) ** .5 * (1 - abs(2 * v - 1) ** 6) ** .5 * (.80 + .20 * min(1, 1.6 * abs(math.sin(math.pi * nx * u)) ** .7 * 1 + .6 * abs(math.sin(math.pi * 2 * v))))), 70, 20)
    D.boite(k, "Sculpte", (0, 1.72, 4.5), (L - 1.4, .3, 1.7), .1)
    D.tube(k, "Bois", [((t - .5) * (L - .8), 1.85, 5.45 + .5 * math.sin(math.pi * t)) for t in [i / 14 for i in range(15)]], .26, 8)
    D.acanthe(k, "Or", 1.1, 1.3, Matrix.Translation((0, 1.6, 5.9)), .25, 3)


def vase(nom="vase", graine=3):
    k = bat.kit(nom, "decor")
    r = random.Random(graine)
    D.boite(k, "Pierre", (0, 0, .45), (4.6, 4.6, .9), .12)
    D.moulure(k, "Pierre", [(.3, 0), (.3, .15), (.1, .4), (0, .4)], D.cadre_rect(0, 0, 4.0, 4.0, .9), True)
    p = [(1.7, .9), (1.75, 1.1), (1.2, 1.35), (.65, 1.7), (.6, 2.0), (.85, 2.15), (.85, 2.3), (.7, 2.45), (1.5, 2.9), (2.3, 3.7), (2.6, 4.6), (2.45, 5.5), (2.0, 6.1), (1.85, 6.4), (2.0, 6.6), (2.5, 6.8), (2.55, 7.0), (2.2, 7.0), (2.0, 6.6)]
    D.tour(k, "Vert", p, 64, module=lambda a, t, z: 1 + (.045 * (abs(math.sin(9 * a)) - .5) if 2.5 < z < 4.4 else 0))
    D.tour(k, "Cisele", [(2.56, 4.55), (2.72, 4.65), (2.74, 5.1), (2.5, 5.45)], 48, bouchons=False)
    D.perles(k, "Or", (0, 0, 4.6), 2.68, 32, .12, 6)
    D.rang_feuilles(k, "Or", 9, .95, 2.35, 2.0, 1.1, sortie=.05, nu=8, nv=9) if False else None
    for s in (-1, 1):
        D.tube(k, "Cisele", [(s * x, 0, z) for x, z in ((2.4, 4.4), (3.2, 4.5), (3.7, 5.2), (3.6, 6.1), (2.9, 6.7), (2.3, 6.6))], lambda t: .22 - .05 * abs(t - .5), 8)
        D.spirale(k, "Cisele", (s * 2.75, 0, 6.2), .42, 1.3, .1, None, s, 0, 20)
    D.tour(k, "Terre", [(2.1, 6.6), (.001, 6.9)], 20, bouchons=False)
    for i in range(9):
        a, h = TAU * i / 9 + r.uniform(-.2, .2), r.uniform(2.2, 4.2)
        d = r.uniform(.6, 1.9)
        D.tube(k, "Feuille", [(d * math.cos(a) * t, d * math.sin(a) * t, 6.7 + h * t) for t in (0, .4, .8, 1)], .06, 5)
        D.feuilles(k, "Feuille" if i % 2 else "Feuille2", (d * math.cos(a), d * math.sin(a), 6.7 + h), 1.35, 62, .85, r)
    D.feuilles(k, "Feuille", (0, 0, 7.6), 2.4, 120, 1.0, r, .5)
    for i in range(15):
        a, d, h = r.uniform(0, TAU), r.uniform(.6, 2.6), r.uniform(9.0, 11.9)
        m = Matrix.Translation((d * math.cos(a), d * math.sin(a), h - .35 * d)) @ Matrix.Rotation(r.uniform(-.6, .6), 4, "X")
        for c, (nb, ray) in enumerate(((5, .5), (5, .33))):
            for q in range(nb):
                mm = m @ Matrix.Rotation(TAU * (q + .5 * c) / nb, 4, "Z")
                D.grille(k, "Fleur", lambda u, v: ((u - .5) * ray * 1.1 * math.sin(math.pi * (.15 + .8 * v)), -ray * v, .22 * v * v + .12 * c - .10 * (1 - (2 * u - 1) ** 2)), 3, 3, mm)
        D.bille(k, "Or", tuple(m @ __import__('mathutils').Vector((0, 0, .12))), .13, 6)



def fontaine(nom="fontaine"):
    k = bat.kit(nom, "decor")
    n = 8
    oct_ = lambda r, z: [(r * math.cos(TAU * (i + .5) / n), r * math.sin(TAU * (i + .5) / n), z) for i in range(n)]
    D.moulure(k, "Pierre", [(1.6, 0), (1.6, .5), (.9, .6), (.9, 1.0), (0, 1.0)], oct_(11, 0), True)
    D.moulure(k, "Marbre", [(.2, 1.0), (.45, 1.1), (.5, 1.35), (.2, 1.6), (.1, 1.9), (.1, 3.0), (.3, 3.2), (.75, 3.35), (.9, 3.6), (.8, 3.95), (.4, 4.1), (-.9, 4.1), (-1.1, 3.9), (-1.1, .9)], oct_(11, 0), True)
    D.tour(k, "Vert", [(.01, .95), (10.2, .95)], 8, Matrix.Rotation(TAU / 16, 4, "Z"), bouchons=False)
    D.grille(k, "Eau", lambda u, v: ((1.6 + 8.35 * v) * math.cos(TAU * u), (1.6 + 8.35 * v) * math.sin(TAU * u), 3.15 + .06 * math.sin(9 * v * 3.1) * (1 - v) + .035 * math.sin(TAU * 7 * u + 6 * v)), 64, 14, ferme_u=True)
    for i in range(n):
        m = Matrix.Rotation(TAU * i / n, 4, "Z")
        q = m @ Matrix.Translation((11 * math.cos(TAU / 16) + .1, 0, 2.45)) @ Matrix.Rotation(math.pi / 2, 4, "Z") @ Matrix.Rotation(math.pi / 2, 4, "X")
        D.moulure(k, "Bronze", [(0, 0), (.08, .12), (.18, .12), (.24, 0)], [(-2.9, -.5, 0), (2.9, -.5, 0), (2.9, .5, 0), (-2.9, .5, 0)], True, q)
        D.tour(k, "Cisele", [(.62, 0), (.62, .12), (.3, .14), (.2, .3), (.001, .34)], 16, q, lambda a, t, z: 1 + .16 * math.cos(6 * a) * (t < .6))
        for s in (-1, 1):
            D.spirale(k, "Cisele", (s * 1.5, 0, 0), .42, 1.4, .07, q @ Matrix.Rotation(-math.pi / 2, 4, "X"), s, 0 if s > 0 else math.pi, 18)
        c = Matrix.Rotation(TAU * (i + .5) / n, 4, "Z") @ Matrix.Translation((11.25, 0, 0))
        D.boite(k, "Pierre", (0, 0, 2.3), (1.5, 1.7, 2.7), .12, m=c)
        D.boite(k, "Marbre", (0, 0, 3.95), (2.2, 2.2, .6), .12, m=c)
        D.tour(k, "Bronze", [(.5, 4.25), (.6, 4.4), (.25, 4.6), (.55, 4.95), (.62, 5.3), (.4, 5.65), (.12, 5.85), (.001, 6.2)], 16, c, D.godrons(8, .14))
    D.tour(k, "Marbre", [(2.6, .9), (2.6, 1.5), (2.1, 1.8), (1.5, 2.4), (1.25, 3.4), (1.2, 4.6), (1.5, 5.0), (1.5, 5.3), (1.1, 5.5), (1.0, 5.9)], 48, module=lambda a, t, z: 1 - .07 * abs(math.sin(6 * a)) * (2 < z < 4.8))
    D.rang_feuilles(k, "Bronze", 8, 1.25, 5.2, 1.7, 1.2, sortie=.7, nu=8, nv=10)
    vasque = lambda R, z, h: [(.9, z), (R * .35, z + h * .08), (R * .68, z + h * .36), (R * .90, z + h * .72), (R, z + h * .92), (R * 1.03, z + h), (R * .97, z + h * 1.05), (R * .90, z + h * .92), (R * .62, z + h * .6), (.5, z + h * .5)]
    D.tour(k, "Marbre", vasque(5.2, 5.8, 1.9), 64, module=lambda a, t, z: 1 + .05 * abs(math.sin(8 * a)) * (t < .7), bouchons=False)
    D.tour(k, "Eau", [(.6, 7.45), (4.75, 7.5)], 40, bouchons=False)
    D.tour(k, "Marbre", [(.9, 6.7), (.95, 7.4), (.6, 7.8), (.55, 9.6), (.85, 9.9), (.6, 10.2)], 32, module=lambda a, t, z: 1 - .1 * abs(math.sin(5 * a)) * (7.9 < z < 9.7))
    D.rang_feuilles(k, "Bronze", 6, .55, 9.3, 1.3, .9, sortie=.7, nu=8, nv=9)
    D.tour(k, "Marbre", vasque(2.8, 10.0, 1.2), 48, module=lambda a, t, z: 1 + .06 * abs(math.sin(6 * a)) * (t < .7), bouchons=False)
    D.tour(k, "Eau", [(.4, 11.0), (2.5, 11.03)], 32, bouchons=False)
    D.tour(k, "Bronze", [(.5, 10.6), (.55, 11.2), (.25, 11.5), (.6, 12.0), (.75, 12.6), (.45, 13.2), (.15, 13.5), (.001, 14.1)], 32, module=D.godrons(10, .12))
    D.rang_feuilles(k, "Or", 6, .3, 11.4, 1.3, .7, sortie=.5, nu=8, nv=9)
    for i in range(16):
        a = TAU * i / 16
        c, s = math.cos(a), math.sin(a)
        D.jet(k, "Filet", (5.3 * c, 5.3 * s, 7.6), (7.0 * c, 7.0 * s, 3.2), .55, .055, 5, 9)
        if i % 2:
            D.jet(k, "Filet", (2.85 * c, 2.85 * s, 11.1), (3.7 * c, 3.7 * s, 7.5), .4, .045, 5, 8)
            D.bille(k, "Filet", (7.05 * c, 7.05 * s, 3.25), .13, 6)
    for i in range(8):
        a = TAU * i / 8
        D.jet(k, "Filet", (.1 * math.cos(a), .1 * math.sin(a), 14.0), (1.7 * math.cos(a), 1.7 * math.sin(a), 11.0), 1.5, .04, 5, 9)


def vitrail(nom="vitrail", L=16.0, H=40.0):
    """Baie à deux lancettes et rosace : remplage de pierre, plombs en relief, verres cernés pièce par pièce."""
    k = bat.kit(nom)
    R = L / 2
    naiss = H - R * math.sqrt(3)
    def ogive(l, h, z0, d=0.0, n=12, cx=0.0):
        """Contour d'une ogive en tiers-point de largeur l, sommet h, retrait d ; de gauche en bas vers la droite."""
        a, nz = l / 2 - d, h - l / 2 * math.sqrt(3)
        ro = l - d
        amax = math.acos((l / 2) / ro)
        g = [(cx + l / 2 - ro * math.cos(amax * i / n), nz + ro * math.sin(amax * i / n)) for i in range(n + 1)]
        return [(cx - a, z0 + d)] + g + [(2 * cx - x, z) for x, z in g[-2::-1]] + [(cx + a, z0 + d)]
    face = Matrix.Rotation(math.pi / 2, 4, "X")
    pl = lambda pts, y=0.0: [(x, z, -y) for x, z in pts]
    ferme = lambda c: list(reversed(c))
    prof = [(1.5, -1.2), (1.5, .55), (1.25, .75), (1.0, .55), (.85, .75), (.55, .85), (.35, .55), (.2, .55), (0, .25), (0, -1.2)]
    D.moulure(k, "Pierre", prof, pl(ferme(ogive(L, H, 0))), True, face)
    D.boite(k, "Pierre", (0, -.6, -.7), (L + 4.4, 3.4, 1.2), .15)
    D.moulure(k, "Pierre", D.corniche(1.2, .9), [(-L / 2 - 1.8, 1, -2.4), (-L / 2 - 1.8, -1.7, -2.4), (L / 2 + 1.8, -1.7, -2.4), (L / 2 + 1.8, 1, -2.4)])
    rem = [(.38, -.5), (.38, .2), (.16, .55), (-.16, .55), (-.38, .2), (-.38, -.5)]
    lanc = L / 2 - .5
    hl = naiss + 3.4
    for s in (-1, 1):
        D.moulure(k, "Pierre", rem, pl(ferme(ogive(lanc, hl, .3, 0, 10, s * (L / 4)))), True, face)
        D.tour(k, "Marbre", [(.62, .2), (.62, .5), (.42, .7), (.36, 1.0), (.36, naiss - 4.3), (.5, naiss - 4.1), (.36, naiss - 3.9), (.62, naiss - 3.1), (.62, naiss - 2.8)], 16, Matrix.Translation((s * (L / 2 + .6), -.95, 0)))
    zr, rr = naiss + 7.6, 3.75
    cercle = lambda r, n=40, cx=0, cz=0: [(cx + r * math.cos(TAU * i / n), cz + r * math.sin(TAU * i / n)) for i in range(n)]
    D.moulure(k, "Pierre", rem, pl(ferme(cercle(rr + .1, 40, 0, zr))), True, face)
    COUL = ["VRubis", "VSaphir", "VAmbre", "VEmeraude", "VOpale"]
    r = random.Random(5)

    NUANCES = dict(VRubis=("VRubis", "VRubis", "VGrenat"), VSaphir=("VSaphir", "VNuit", "VSaphir", "VCiel"), VAmbre=("VAmbre", "VMiel"))

    def plaque(c, pts, y=0.0):
        """Verre légèrement bombé et son plomb ; la teinte varie d'une pièce à l'autre."""
        c = r.choice(NUANCES.get(c, (c,)))
        cx, cz = sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts)
        ins = [(cx + (x - cx) * .985, cz + (z - cz) * .985) for x, z in pts]
        bm = k.bm(c)
        ce = bm.verts.new((cx, y - .14, cz))
        an = [bm.verts.new((x, y, z)) for x, z in ins]
        for i in range(len(an)):
            bm.faces.new((an[i - 1], an[i], ce))
        aire = sum(pts[i - 1][0] * pts[i][1] - pts[i][0] * pts[i - 1][1] for i in range(len(pts)))
        q = pts if aire < 0 else pts[::-1]
        D.moulure(k, "Plomb", [(.075, -.02), (0, .13), (-.075, -.02)], pl(q, y), True, face)
    # rosace : huit pétales, écoinçons, coeur
    for i in range(8):
        a0, a1 = TAU * i / 8, TAU * (i + 1) / 8
        am = (a0 + a1) / 2
        P = lambda a, q: (q * math.cos(a), zr + q * math.sin(a))
        pet = [P(a0 + (a1 - a0) * .5, 1.0)] + [P(am + d, q) for d, q in ((-.16, 1.45), (-.27, 2.1), (-.24, 2.7), (-.12, 3.1), (0, 3.25), (.12, 3.1), (.24, 2.7), (.27, 2.1), (.16, 1.45))]
        plaque(COUL[i % 2], pet)
        plaque("VAmbre", [P(a0, 1.05), P(a0 - .12, 1.6), P(a0 - .11, 2.2), P(a0, 2.6), P(a0 + .11, 2.2), P(a0 + .12, 1.6)])
        plaque("VEmeraude", [P(a0, 2.65), P(a0 - .18, 3.1), P(a0 - .16, 3.6), P(a0, 3.62), P(a0 + .16, 3.6), P(a0 + .18, 3.1)])
    plaque("VOpale", cercle(.95, 16, 0, zr))
    D.tour(k, "Or", [(.5, 0), (.5, .1), (.2, .2), (.001, .22)], 16, Matrix.Translation((0, -.1, zr)) @ face, lambda a, t, z: 1 + .25 * math.cos(8 * a) * (t < .5))
    # lancettes : bordure de carreaux, médaillons et losanges
    for s in (-1, 1):
        cx = s * L / 4
        w = lanc / 2 - .4
        dem = lambda z: w if z < hl - lanc * .866 else max(.05, math.sqrt(max(0, (lanc - .4) ** 2 - (z - (hl - lanc * .866)) ** 2)) - lanc / 2)
        z, i = .75, 0
        while z < hl - 1.6:
            z2 = min(z + 1.05, hl - 1.2)
            for t in (-1, 1):
                a, b = dem(z), dem(z2)
                if a > .9 and b > .75:
                    plaque(COUL[(i + (t > 0)) % 3], [(cx + t * a, z), (cx + t * b, z2), (cx + t * (b - .62), z2), (cx + t * (a - .62), z)])
            z, i = z2, i + 1
        wi = w - .66
        pas = 2 * wi * 1.22
        for j in range(int((hl - 5.2) / pas)):
            c = .8 + (j + .5) * pas
            ray = wi * .97
            for q in range(8):
                a0 = TAU * q / 8
                C = lambda a, e: (cx + e * math.cos(a), c + e * math.sin(a))
                plaque(COUL[(q + j) % 2], [C(a0, ray * .46)] + [C(a0 + TAU / 8 * u, ray) for u in (0, .33, .66, 1)] + [C(a0 + TAU / 8, ray * .46)])
            plaque(("VAmbre", "VOpale", "VEmeraude")[j % 3], cercle(ray * .44, 12, cx, c))
            D.tour(k, "Or", [(.42, 0), (.42, .08), (.001, .2)], 24, Matrix.Translation((cx, -.12, c)) @ face, lambda a, t, z: .45 + .55 * abs(math.cos(2.5 * a)) ** 2 if t < .6 else 1)
            for t in (-1, 1):
                for v in (-1, 1):
                    coin = [(cx + t * wi, c + v * pas / 2), (cx + t * wi, c + v * wi * .45)] + [(cx + t * ray * math.cos(b), c + v * ray * math.sin(b)) for b in (.5, .8, 1.1)] + [(cx + t * wi * .28, c + v * pas / 2)]
                    plaque("VEmeraude" if (j + (t > 0)) % 2 else "VSaphir", coin)
        nb = int((hl - 5.2) / pas)
        for j in range(nb + 1):
            c = .8 + j * pas
            e, d = wi * .28, pas / 2 - wi * .97 * math.sin(1.1)
            arc = lambda v: [(cx + wi * .97 * math.cos(b), c + v * pas / 2 - v * wi * .97 * math.sin(b)) for b in (1.1, 1.35, TAU / 4, math.pi - 1.35, math.pi - 1.1)]
            haut, bas = (arc(1) if j < nb else [(cx + e, c), (cx - e, c)]), (arc(-1) if j else [(cx + e, c), (cx - e, c)])
            if j < nb:
                plaque("VAmbre", [(cx - e, c)] + haut[::-1] + [(cx + e, c)])
            if j:
                plaque("VAmbre", [(cx + e, c)] + bas + [(cx - e, c)])
        zc = .8 + nb * pas
        # tête : fleuron rayonnant découpé en assises
        zs = [zc + (hl - 1.7 - zc) * q / 5 for q in range(6)]
        for q in range(5):
            g0, g1 = max(.02, dem(zs[q]) - .66), max(.02, dem(zs[q + 1]) - .66)
            n_ = max(1, 4 - q)
            for i in range(n_):
                x0, x1 = -1 + 2 * i / n_, -1 + 2 * (i + 1) / n_
                milieu = (x0 + x1) / 2
                plaque(("VRubis", "VAmbre", "VSaphir", "VEmeraude")[(i + q) % 4], [(cx + g0 * x0, zs[q]), (cx + g1 * x0, zs[q + 1]), (cx + g1 * milieu, zs[q + 1] + (.0 if q < 4 else .5)), (cx + g1 * x1, zs[q + 1]), (cx + g0 * x1, zs[q])])
    # écoinçons entre rosace et lancettes
    for s in (-1, 1):
        plaque("VSaphir", [(0, naiss - .8), (0, naiss + 1.4), (s * .85, naiss + 1.4)], .05)
        plaque("VAmbre", [(0, naiss + 1.4), (0, naiss + 3.8), (s * .9, naiss + 3.7), (s * 1.7, naiss + 3.5), (s * .85, naiss + 1.4)], .05)
    plaque("VNuit", ogive(L, H, 0, .15), .34)
    for i in range(15):
        a = -.85 + (math.pi + 1.7) * i / 14
        fin = next((q / 10 for q in range(40, 110) if (abs(q / 10 * math.cos(a)) + L / 2) ** 2 + max(0, zr + q / 10 * math.sin(a) - naiss) ** 2 > (L - .1) ** 2), 9)
        P = lambda q, d=0.0: (q * math.cos(a + d), .18, zr + q * math.sin(a + d))
        D.tube(k, "Plomb", [P(rr), P(fin)], .08, 5)
        m_ = (rr + .4 + fin) / 2
        if fin - rr > 1.2:
            plaque(("VAmbre", "VRubis")[i % 2], [(P(m_ + u, v)[0], P(m_ + u, v)[2]) for u, v in ((-.6, 0), (0, .10), (.6, 0), (0, -.10))], .16)
    plaque("VSaphir", [(-2.0, zr + 3.4), (0, H - .4), (2.0, zr + 3.4), (1, zr + 3.75), (0, zr + 3.9), (-1, zr + 3.75)], .05)


def decor():
    k = bat.kit("mur")
    D.boite(k, "Taille", (0, 1, 26), (120, 2, 52), 0)
    D.moulure(k, "Pierre", [(1.0, 0), (1.0, 2.6), (.75, 2.9), (.7, 3.3), (.35, 3.7), (.25, 4.2), (0, 4.2)], [(60, 0, 0), (-60, 0, 0)][::-1])
    D.moulure(k, "Pierre", D.corniche(3.0, 2.4), [(-60, 0, 46), (60, 0, 46)])
    k = bat.kit("sol")
    D.boite(k, "Dalle", (0, 0, -.5), (120, 90, 1), 0)
    k = bat.kit("tapis", "decor")
    D.boite(k, "Tapis", (0, 0, .08), (16, 80, .16), .05)
    for s in (-1, 1):
        D.boite(k, "Cisele", (s * 7.1, 0, .15), (.5, 80, .1), .03)
        D.boite(k, "Bleu", (s * 6.3, 0, .15), (.9, 80, .08), .03)
        D.boite(k, "Cisele", (s * 5.6, 0, .15), (.25, 80, .1), .03)
    for i in range(6):
        c = -35 + i * 14
        for cle, e, h in (("Cisele", 5.0, .13), ("Bleu", 4.4, .18), ("Cisele", 2.2, .22), ("Damas", 1.8, .26)):
            D.boite(k, cle, (0, c, h / 2 + .06), (e, e, h), .02, math.pi / 4)


pilier()
lampadaire()
for g in (1, 2):
    rayonnage(f"rayonnage_{g}", graine=g)
banc()
vase()
fontaine()
vitrail()
decor()
for x in (0, 1):
    pass
P = bat.poser
P("mur", 0, 30)
P("sol", 0, 0)
P("tapis", 30, 0)
for x in (-38, 0, 38):
    P("pilier", x, 24)
P("rayonnage_1", -19, 27.6)
P("rayonnage_2", 19, 27.6)
P("lampadaire", 12, 4)
P("banc", -14, 12)
P("vase", -1.5, 13)
P("mur", 200, 30)
P("sol", 200, 0)
P("vitrail", 200, 28.4, 6)
P("fontaine", 200, 4)
for x in (182, 218):
    P("pilier", x, 24)
VUES = {
    "scene": ((-4, -34, 6.5), (-3, 24, 15), 24),
    "pilier": ((-13, 6, 8), (0, 24, 11), 30),
    "chapiteau": ((-10, 6, 26), (0, 24, 40), 40),
    "lampadaire": ((5, -14, 11), (12, 4, 13.2), 26),
    "livres": ((-15, 11.5, 9), (-19, 27, 10), 26),
    "fontaine": ((186, -21, 9), (200, 5, 9), 24),
    "vitrail": ((194, -4, 22), (200, 28, 25), 21),
    "vitrail_pres": ((193, 14, 13), (198, 28, 16), 26),
    "banc": ((-22, -2, 5.5), (-11, 13, 4.5), 36),
}
if __name__ == "__main__":
    # lister toutes les pièces trop lourdes d'un coup
    for a, q in bat.kits.items():
        for c, (bm, _) in q.groups.items():
            n = sum(len(f.verts) - 2 for f in bm.faces)
            if n > commun.TRI_MAX:
                print("TROP", a, c, n)
    bat.construire()
    print("TRIANGLES", {a: b for a, b in bat.triangles.items()})
    for v in sys.argv[sys.argv.index("--") + 1].split(","):
        c, t, f = VUES[v]
        bat.rendre(f"{v}.png", c, t, f, samples=int(os.environ.get("RF_ECH", 20)), ambiance=.35, soleil=1.6,
                   res=tuple(int(v * float(os.environ.get("RF_RES", 1))) for v in (960, 540)))
