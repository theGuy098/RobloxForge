"""Lot 4 : quatre maisons (veilleurs visitable, longère à pergola, maison haute à redents, tailleur de meules)."""
import math

import brechemoulin_outils as B
from brechemoulin_commun import (P, atre, auvent, cheminee, lerp, lierre, linge, lit, maison, perron, pignons, plafonnier, pot, registre)
from mathutils import Matrix

MODELES, modele = registre()

# ================================================================================================ poste des veilleurs
VB, VH = (-12, 14, -8, 10), 15.0
TB, TH = (-17.5, -6.5, -9, 2), 31.0


def veilleurs_dedans(m):
    x0, x1, y0, y1 = -5.3, 12.8, -6.8, 8.8
    m.plafond(-10.8, x1, y0, y1, 14.8, 3.6, .8, "Y", trou=(-10.8, x0, y0, 2.0))
    with m.a(x1, 3.4, .3, -90):
        atre(m, 6.0, 5.0, 14.0)
    # grande table des veilles, carte et lanterne
    m.table(1.6, .4, 8.4, 3.4, 0, 3.3, .3), m.banc(1.6, -2.2, 7.4, z=.3), m.banc(1.6, 3.0, 7.4, z=.3), m.biseau("AccentB", (1.6, .4, .38), (11.0, 8.0, .1), .04)
    m.bc("Cloth", .6, .5, 3.68, 3.6, 2.2, .06, 5), m.bougie(-1.6, .9, 3.62), m.chope(3.2, -.5, 3.62), m.chope(4.4, .9, 3.62), m.miche(4.8, -.2, 3.62, .5), m.livre_compte(2.6, 1.0, 3.62), m.cruche(5.2, 1.2, 3.62, .7, "Accent")
    # râtelier de lanternes et de cannes, tableau des tours de garde
    with m.a(2.4, y1 - .02, 0):
        m.poutre("Wood", (-6.6, -.3, 8.6), (6.0, -.3, 8.6), .4, .5)
        for x in (-5.6, -3.4, -1.2, 1.0):
            with m.a(x, -.9, 8.3):
                m.falot(1.05)
        m.bc("WoodB", 4.0, -.15, 7.0, 3.4, .25, 4.4), m.bc("Cloth", 4.0, -.32, 7.0, 2.8, .1, 3.8)
        for i in range(5):
            m.bc("Charbon", 4.0 - .2 * (i % 2), -.4, 8.4 - i * .7, 2.0 - .3 * (i % 3), .05, .14)
        for i in range(5):
            m.poutre("Wood", (-5.9 + i * .7, -.9, .3), (-5.7 + i * .7, -.2, 6.6), .2), m.anneau("Trim", (-5.7 + i * .7, -.3, 6.8), .26, .07, 8, 4, "Y")
        m.bc("Wood", -4.4, -.5, .9, 4.0, 1.0, .3), m.col((-4.4, -.5, 1.6), (4.2, 1.2, 3))
    # deux lits de repos, derrière un paravent de toile
    lit(m, 10.2, -3.2, .3, 180, "AccentB"), m.coffre(6.4, -5.6, .3, 0, (3.4, 1.8, 1.8))
    m.armoire(-2.7, -5.7, .3, 180, 4.6, 7.8), m.tonneau(-9.4, 7.4, .3, .95, 2.5), m.caisse(-6.8, 7.6, .3, (2.4, 1.8, 1.6), 5), m.sac(-9.6, 4.8, .3)
    m.etagere(-7.4, y1 - .02, 6.0, 5.4, 2)
    m.pendus(-2.6, 5.6, 13.6, 5, "herbes"), m.panier(12.0, -.8, .3, "Pain")
    plafonnier(m, 1.6, .4, 13.4), plafonnier(m, -7.8, 5.4, 13.4, 1.8)
    # pied de la tour : échelle de meunier vers la vigie, corde de la cloche
    m.echelle((-14.8, -1.2, .3), (-14.8, .3, 15.4), 2.4, 13), m.col((-14.8, .2, 7.6), (2.4, .8, 15))
    m.bx("Sol", -16.3, -7.8, 14.9, 8.6, 6.4, .35), m.col((-12, -4.6, 14.9), (8.6, 6.4, .6)), m.col((-9.6, -.3, 14.9), (3.8, 2.2, .6)), m.bx("Sol", -11.5, -1.4, 14.9, 3.8, 2.2, .35)
    m.tube("Paille", [(-11.6, -3.4, 5.0), (-11.7, -3.5, 14.9)], .1, 5), m.tour("Paille", [(.05, 0), (.3, .3), (.12, 1.0)], 7, -11.6, -3.4, 4.2)
    m.sac(-9.4, -6.4, .3), m.sac(-11.0, -6.6, .3, .95), m.caisse(-15.2, -6.6, .3, (2, 1.8, 1.7), 0, "Paille")
    m.point("veilleur", 1.6, 5.0, .3), m.point("echelle", -14.8, -2.6, .3)


@maison(modele, "maison_des_veilleurs", "Poste des veilleurs de nuit : salle basse à grande table, tour carrée à vigie ouverte, cloche et grosse lanterne ; on y monte par l'échelle intérieure jusqu'au premier plancher.", veilleurs_dedans)
def veilleurs(m):
    m.corps(VB, VH, dict(S=[("p", 1.6, .35, *P, dict(cle="AccentC", style="croix")), ("f", 8.4, 4.4, 3.4, 4.8, dict(fleurs=True))], N=[("f", -5, 5.4, 2.8, 4.0), ("f", 8.4, 5.0, 3, 4.4)], E=[("f", -4.4, 5.2, 2.8, 4.2)], O=[]), creux=True, dens=.2, chaines=False)
    pignons(m, VB, VH, 24.0, 5, "E")
    m.toit2(-7.2, 14, -8, 10, VH, 23.0, 1.1, -.4, larg=2.2, rang=2.8)
    m.bx("Stone", -11, -7, -3, 24, 16, 3.3), m.col((1, 1, -1.35), (24, 16, 3.3)), m.bx("Stone", -16.5, -8, -3, 9, 9, 3.3), m.col((-12, -3.5, -1.35), (9, 9, 3.3))
    m.corps(TB, TH, dict(S=[("f", 0, 5.0, 2.8, 4.4), ("f", 0, 16.6, 2.8, 5.0)], O=[("f", 1.0, 16.6, 2.8, 5.0)], N=[("f", 1.6, 17.4, 2.4, 4.4)], E=[("v", -.8, .3, 6.0, 9.4)]), creux=True, dens=.2)
    for z in (13.6, 26.6):
        for c in "SENO":
            with m.cote(TB, c) as d:
                m.bx("StoneB", -d - .3, -.4, z, 2 * d + .6, .6, .6)
    for c in "SENO":                                                                              # mâchicoulis de bois et garde-corps de la vigie
        with m.cote(TB, c) as d:
            for i in range(5 if not m.lod else 0):
                x = lerp(-d + .5, d - .5, i / 4)
                m.poutre("Wood", (x, 0, TH - 2.4), (x, -1.5, TH - .3), .5)
            m.bx("WoodB", -d - 1.6, -1.6, TH - .3, 2 * d + 3.2, 1.7, .4)
            for i in range(9 if not m.lod else 1):
                k = 9 if not m.lod else 1
                m.bx(("Accent", "AccentC")[i % 2] if c == "S" else "WoodB", lerp(-d - 1.5, d + 1.5, i / k) + .04, -1.55, TH, (2 * d + 3) / k - .08, .25, 3.0)
            m.poutre("Wood", (-d - 1.7, -1.45, TH + 3.1), (d + 1.7, -1.45, TH + 3.1), .5, .35), m.col((0, -1.4, TH + 1.6), (2 * d + 3, .5, 3.4)), m.col((0, -.7, TH - .1), (2 * d + 3, 1.6, .5))
    X, Y = -12, -3.5
    m.bc("WoodB", X, Y, TH - .1, 10.8, 10.8, .5), m.col((X, Y, TH - .1), (11, 11, .6))
    for s in (-1, 1):
        for q in (-1, 1):
            m.poutre("Wood", (X + s * 6.2, Y + q * 6.2, TH - .2), (X + s * 6.2, Y + q * 6.2, TH + 9.4), .75, g=.04), m.col((X + s * 6.2, Y + q * 6.2, TH + 4.6), (.8, .8, 9.6))
            m.poutre("Wood", (X + s * 6.2, Y + q * 6.2, TH + 7.2), (X + s * 3.6, Y + q * 6.2, TH + 9.4), .4), m.poutre("Wood", (X + s * 6.2, Y + q * 6.2, TH + 7.2), (X + s * 6.2, Y + q * 3.6, TH + 9.4), .4)
        m.poutre("Wood", (X - 6.8, Y + s * 6.2, TH + 9.5), (X + 6.8, Y + s * 6.2, TH + 9.5), .7), m.poutre("Wood", (X + s * 6.2, Y - 6.8, TH + 9.5), (X + s * 6.2, Y + 6.8, TH + 9.5), .7)
    m.croupe_tuiles(X - 6.4, X + 6.4, Y - 6.4, Y + 6.4, TH + 9.7, TH + 18.4, 1.0, 7.4), m.girouette(X, Y, TH + 19.0, 1.4, "coq", 24, "Or")
    m.poutre("Wood", (X - 6.2, Y, TH + 9.3), (X + 6.2, Y, TH + 9.3), .6)                             # cloche et lanterne de la vigie
    m.tour("Or", [(.05, 0), (.5, -.1), (.8, -.7), (.95, -1.7), (1.35, -2.3), (1.2, -2.3), (.6, -1.0), (.05, -.6)], 14, X + 2.6, Y, TH + 8.8), m.col((X + 2.6, Y, TH + 7.6), (2.2, 2.2, 2.6))
    m.cyl("Trim", (X + 2.6, Y, TH + 8.4), (X + 2.6, Y, TH + 6.1), .12, n=6)
    with m.a(X - 2.4, Y, TH + 8.9):
        m.falot(2.4)
    m.lumiere(X - 2.4, Y, TH + 7, 46, 1.8)
    cheminee(m, 12.2, 3.4, 16, 28.4, 3.0, 2.8, 2)
    m.banc(8.6, -10.2, 4.6), m.pile_sacs(12.6, -10.4, 0, 1, 2), m.tonneau(-4.6, -10.0), m.caisse(-19.0, -6.6, 0, (2, 1.8, 1.6), 10), m.tas_farine(1.2, -12.4, .02, 2.0, .14), pot(m, -1.6, -9.8, 0, .9)
    with m.a(-5.6, -9.4, 0):
        m.poutre("Wood", (0, 0, -1.5), (0, 0, 7.6), .4), m.col((0, 0, 3.8), (.5, .5, 7.6)), m.poutre("Wood", (-.2, 0, 7.2), (0, -1.6, 7.2), .28)
        with m.a(0, -1.4, 7.0):
            m.falot(1.3)
    m.point("veilleur", 1.6, -12.4, 0), m.point("vigie", X, Y, TH + .2)


# ================================================================================================ longère à la pergola
@maison(modele, "maison_longue", "Longère basse et blanche à soubassement bleu, pergola de glycine sur toute la façade, four et jardinet clos.")
def longue(m):
    b = (-19, 17, -5, 9)
    m.corps(b, 11.5, dict(S=[("p", -1.4, .35, *P, dict(cle="Accent", style="croix")), ("f", -13.0, 3.8, 3.2, 4.4, dict(fleurs=True)), ("f", -7.6, 3.8, 3.0, 4.4), ("f", 5.6, 3.8, 3.0, 4.4), ("f", 12.2, 3.8, 3.2, 4.4, dict(fleurs=True))], N=[("f", -9, 4, 2.6, 3.8), ("f", 6, 4, 2.6, 3.8)], O=[("f", 0, 4, 2.8, 4)]), mur="Wall", dens=.1)
    for c in "SEO":                                                                               # bande peinte au pied du mur
        with m.cote(b, c) as d:
            for a, e in (((-d + .8, -4.8), (2.0, d - .8)) if c == "S" else ((-d + .8, d - .8),)):
                m.bx("AccentB", a, -.1, 1.0, e - a, .3, 1.5)
    pignons(m, b, 11.5, 19.4, 0, cle="Wall")
    m.toit2(-19, 17, -5, 9, 11.5, 18.6, 1.1, -1.0, larg=2.6, rang=3.2)
    with m.cote(b, "E"):
        m.plaque("StoneB", [(1.5 * math.cos(k * math.tau / 14), 14.0 + 1.5 * math.sin(k * math.tau / 14)) for k in range(14)], .4, Matrix.Translation((0, -.1, 0))), m.plaque("Charbon", [(.4 * math.cos(k * math.tau / 8), 14.0 + .4 * math.sin(k * math.tau / 8)) for k in range(8)], .3, Matrix.Translation((0, -.25, 0)))
    # pergola
    with m.cote(b, "S"):
        for x in (-17, -10.4, -4.8, 2.0, 8.6, 15.2):
            m.tour("Wall", [(.75, -2), (.75, .8), (.58, 1.0), (.55, 7.6), (.8, 7.9), (.8, 8.3)], 10, x, -6.0), m.col((x, -6, 4.1), (1.1, 1.1, 8.3)), m.poutre("Wood", (x, .2, 9.6), (x, -7.0, 8.7), .45, .6)
        m.poutre("Wood", (-18, -6.0, 8.55), (16.2, -6.0, 8.55), .5, .55)
        for i in range(4):
            m.poutre("WoodB", (-18.0, -.9 - i * 1.5, 9.85 - i * .18), (16.2, -.9 - i * 1.5, 9.85 - i * .18), .22)
        for _ in range(330 if not m.lod else 0):                                                    # glycine : feuillage serré par bouquets
            x, y = m.u(-17.6, 15.8), m.u(-6.6, -.5)
            if B.O.noise.noise(B.O.Vector((x * .3, y * .3, 3.1))) > -.3:
                m.feuille(m.rng.choice(("Foliage", "Foliage", "FoliageB")), (x, y, 10.15 + .12 * y + m.u(-.3, .3)), (m.u(-1, 1), m.u(-1, 1), m.u(-.5, .1)), (.1, .1, 1), m.u(.8, 1.2), .75)
        for i in range(38 if not m.lod else 0):                                                     # grappes bleu lavande
            x, y = m.u(-17, 15.4), m.u(-6.4, -1.0)
            m.tour("AccentC", [(.03, 0), (.2, .5), (.3, 1.1), (.12, 1.5)], 5, x, y, 8.0 + .1 * y)
        m.table(9.0, -3.4, 6, 2.6), m.banc(12.8, -3.4, 2.4, 90), m.cruche(8.4, -3.4, 3.2, .7), m.miche(9.8, -3.2, 3.2, .48)
    cheminee(m, -9.0, 5.4, 13, 22.6, 3.0, 2.7, 2), cheminee(m, 10.8, 5.4, 13, 21.8, 2.6, 2.5, 1)
    m.girouette(-17.8, 2, 20.8, 1.1, "fleche", 26), m.sac(1.8, -6.6, 0), m.sac(3.2, -7.2, 0, .95, "Farine"), m.banc(-10.4, -6.6, 5)
    linge(m, (17.4, 2.0, 9.0), (18.5, -10.4, 8.0), 4), m.poutre("Wood", (18.5, -10.4, -1.5), (18.5, -10.4, 8.3), .42), m.col((18.5, -10.4, 4), (.5, .5, 8))
    for x in (-16, -13.4):
        pot(m, x, -8.0, 0, .9)
    m.tas_farine(-2, -13.4, .02, 2.0, .14), m.point("habitant", -1.4, -9, 0)


# ================================================================================================ maison haute
@maison(modele, "maison_haute", "Maison de négociant : quatre niveaux étroits, grand pignon à redents sur la rue, perron, bow-window bleu et palan de grenier.")
def haute(m):
    b = (-9, 9, -8, 12)
    m.corps(b, 33.0, dict(S=[("p", 3.6, 4.2, *P, dict(cle="Accent", style="croix", nom="porte")), ("f", -4.2, 6.6, 4.0, 5.2, dict(carreaux=(3, 3))), ("f", 4.6, 18.2, 3.0, 5.2), ("f", -4.4, 27.0, 2.8, 4.4), ("f", 4.4, 27.0, 2.8, 4.4)],
                          N=[("f", -4, 8, 3, 4.6), ("f", 4, 18, 3, 4.6)], E=[("f", -3, 18.2, 3, 5), ("f", 4, 27, 2.6, 4)], O=[("f", 3, 8, 3, 5), ("f", 3, 18.2, 3, 5), ("f", -4, 27, 2.6, 4)]), dens=.15)
    with m.a(0, 2, 0, 90):
        bb = (-10, 10, -9, 9)
        pignons(m, bb, 33.0, 45.6, 7)
        m.toit2(*bb, 33.0, 44.6, 1.1, -1.0, larg=2.3, rang=2.9)
    for z in (15.0, 24.6, 32.6):
        for c in "SEO":
            with m.cote(b, c) as d:
                m.bx("StoneB", -d - .35, -.4, z, 2 * d + .7, .6, .65)
    # perron : la porte est à 4,2 studs du sol
    perron(m, -4.6, .4, -12.4, -8.0, 4.2, 6.8)
    with m.cote(b, "S"):
        # bow-window
        X, w = -4.2, 6.4
        Q = [(X - w / 2, 0), (X - w / 2 + 1.1, -2.4), (X + w / 2 - 1.1, -2.4), (X + w / 2, 0)]
        for z0, z1, cle, g in ((16.0, 18.6, "Accent", 0), (18.6, 23.4, "Glass", .16), (23.4, 24.2, "Accent", 0), (15.4, 16.0, "StoneB", -.25)):
            q = [(x + (g if x < X else -g), y + (g if y < 0 else 0)) for x, y in Q]
            m.ajoute(cle, [(x, y, z) for z in (z0, z1) for x, y in q], ((3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)))
        for i, (p, q) in enumerate(zip(Q, Q[1:])):
            for t in ((0, .5) if i != 1 else (0, .33, .67, 1)):
                m.poutre("AccentC", (*[lerp(p[k], q[k], t) for k in (0, 1)], 18.4), (*[lerp(p[k], q[k], t) for k in (0, 1)], 23.5), .3)
            m.poutre("AccentC", (*p, 21.2), (*q, 21.2), .2), m.poutre("AccentC", (*p, 18.7), (*q, 18.7), .4, .3)
        for s in (-1, 1):
            m.poutre("Wood", (X + s * 2, 0, 12.4), (X + s * 1.8, -2.0, 15.5), .5)
        m.hexa("Accent", [(Q[0][0] - .4, .1, 24.2), (Q[1][0] - .2, -2.9, 24.2), (Q[2][0] + .2, -2.9, 24.2), (Q[3][0] + .4, .1, 24.2)], [(X - 1.6, .1, 26.4), (X - 1.2, -.3, 26.4), (X + 1.2, -.3, 26.4), (X + 1.6, .1, 26.4)])
        m.col((X, -1.2, 20), (5.6, 2.4, 9.2))
        with m.a(0, -.06, 33.8):                                                                    # grenier et palan
            m.bx("Charbon", -1.9, -.05, 0, 3.8, .3, 5.6), m.encadrement(-1.9, 1.9, 0, 5.6, s=.3)
            for s in (-1, 1):
                with m.a(s * 2.1, -.3, 0, 14 if s > 0 else 166):
                    m.volet("Accent", 1.9, 5.6, s)
        m.poulie(0, .4, 42.0, 28.4, 3.8), m.girouette(0, .9, 48.2, 1.3, "poisson", 22, "Or")
    cheminee(m, 5.4, 8.6, 35, 49.6, 2.9, 2.7, 2)
    m.pile_sacs(6.4, -14.4, 0, 2, 2, 6), m.sac(-6.8, -14.4, 0), m.tonneau(-7.6, -10.6), m.tas_farine(-3, -15.4, .02, 1.9, .14), pot(m, 6.4, -11.8, 4.2, .8)
    m.point("negociant", 3.6, -10.4, 4.2)


# ================================================================================================ maison du tailleur de meules
@maison(modele, "maison_du_tailleur_de_meules", "Maison du tailleur de meules : atelier ouvert à deux arcades, meules dressées, chèvre de levage, escalier de pierre vers le logis.")
def tailleur(m):
    b = (-12, 8, -6, 11)
    m.corps(b, 24.0, dict(S=[("f", -5.2, 16.6, 3.0, 4.8), ("f", 3.0, 16.6, 3.0, 4.8, dict(fleurs=True)), ("f", 3.8, 4.6, 3.2, 4.6), ("p", -6.6, .35, *P, dict(cle="AccentC"))], N=[("f", 0, 6, 3, 4.4), ("f", 0, 16.6, 3, 4.6)], E=[("f", 2, 16.6, 3, 4.8)], O=[("f", 2, 16.6, 3, 4.8)]), dens=.18)
    pignons(m, b, 24.0, 33.4, 5)
    m.toit2(-12, 8, -6, 11, 24.0, 32.4, 1.1, -1.0, larg=2.2, rang=2.9)
    m.poutre("Wood", (-12.2, -6.2, 13.6), (8.2, -6.2, 13.6), .6, .8)
    # atelier ouvert contre le pignon est
    c = (8, 21, -6, 8)
    m.corps(c, 11.5, dict(S=[("a", -.1, .3, 8.4, 8.8, dict(fleche=3.2))], E=[("a", 0, .3, 8.4, 8.8, dict(fleche=3.2))]), creux=True, dens=.14, sauf="O")
    m.bx("Stone", 8, -5, -3, 12, 12, 3.3), m.col((14, 1, -1.35), (12, 12, 3.3))
    m.pan((22.0, -6.8, 11.0), (22.0, 8.8, 11.0), (7.9, 8.8, 17.2), (7.9, -6.8, 17.2), larg=2.2, rang=2.9)
    for y in (-6, 6.8):
        m.ajoute("Stone", [(x, y + q, z) for q in (0, 1.2) for x, z in ((8.0, 11.5), (21, 11.5), (8.0, 16.9))], ((0, 1, 2), (5, 4, 3), (3, 4, 1, 0), (4, 5, 2, 1), (5, 3, 0, 2)))
    m.meule(14.4, 1.2, 1.7, 2.7, 1.1), m.col((14.4, 1.2, 1.5), (4.6, 4.6, 2.4))                        # la meule à piquer, sur ses cales
    for q in (-1, 1):
        m.bc("Wood", 14.4, 1.2 + q * 1.6, .95, 4.4, .8, 1.3)
    m.poutre("Wood", (13.6, .2, 3.0), (15.4, -1.4, 3.6), .22), m.poutre("Trim", (15.3, -1.0, 3.5), (15.6, -1.8, 3.6), .4, .4, fin=.3)
    m.table(10.4, 5.6, 4.0, 2.0, 0, 3.0, .3)
    # chèvre de levage devant l'atelier, meule suspendue
    for x, y in ((-3.2, 1.4), (3.2, 1.4), (0, -4.2)):
        m.poutre("Wood", (14 + x, -11.4 + y, -.6), (14, -11.4, 12.6), .5, fin=.8)
    m.tour("Trim", [(.5, -.5), (.6, -.3), (.6, .3), (.5, .5)], 9, 14, -11.4, 12.4), m.tube("Paille", [(14, -11.4, 12.0), (14, -11.4, 6.3)], .11, 5)
    m.meule(14, -11.4, 4.0, 2.2, .9, Matrix.Rotation(math.pi / 2, 4, "X")), m.col((14, -11.4, 3.9), (4.2, 1.1, 4.4))
    for k in range(4):
        z = 1.6 + 2.9 * k
        t = (z + .6) / 13.2
        for x, y in ((-3.2, 1.4), (3.2, 1.4), (0, -4.2)):
            m.col((14 + x * (1 - t), -11.4 + y * (1 - t), z), (.9, .9, 3.0))
    # meules dressées contre la façade
    for i, (x, r) in enumerate(((.2, 2.2), (6.0, 1.7))):
        m.meule(x, -7.6 - .1 * i, r - .1, r, .8, Matrix.Rotation(math.radians(100), 4, "X")), m.col((x, -7.5, r), (2 * r - .2, 1.1, 2 * r))
    for _ in range(9):
        m.pierre(m.rng.choice(("Stone", "StoneB", "StoneD")), (m.u(9, 19), m.u(-9, -6.8), .2), (m.u(.4, 1), m.u(.4, .8), m.u(.3, .6)), m.u(0, 90), .1)
    with m.cote(b, "S"):
        auvent(m, -10.4, -2.6, 13.2, 4.4, 1.8, 5)
    cheminee(m, -9.6, 6.4, 25, 37.4, 2.9, 2.7, 2), m.girouette(7.3, 2.5, 35.6, 1.0, "lune", 24)
    m.sac(-10.8, -9.0, 0), m.tonneau(-13.8, -4.0), m.tas_farine(-4, -12, .02, 2.0, .14, "StoneB")
    with m.cote(b, "O"):
        lierre(m, -6.8, -3.0, .6, 19, 40)
    m.point("tailleur", 14.4, -3.4, .3)

