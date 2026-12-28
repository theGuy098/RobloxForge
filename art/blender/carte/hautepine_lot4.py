"""Lot 4 de Hautépine : les services (écurie, forge, halle, maison des dix lits, porte de la ville, poste des forestiers)."""
import math

import hautepine_lot3 as L3
import hautepine_outils as H
import hautepine_planches as PL
from hautepine_lot3 import BASE, DEDANS, bas_fen, murs, pignon, pignons_x, pignons_y, porte_centre, profil_z, sol_planches, toit_y
from hautepine_outils import D, TAU, Matrix, Vector, cote, lerp

MODELES, modele = H.catalogue()
UNIQUE = dict(tri=35000, pieces=8, lods=(1,))
SERV = dict(BASE, _mousse=.34, Trim=((66, 66, 66), "Metal"), Etain=((150, 154, 156), "Metal"), Bronze=((146, 112, 66), "Metal"), Cuivre=((168, 98, 62), "Metal"),
            _matieres=dict(Metal=("Metal", "metal_martele")))


def poteau_rond(m, x, y, z1, r=.55, z0=.0, pierre=True):
    if pierre:
        m.pierre("Stone", (x, y, z0 - .6), (r * 3.2, r * 3.2, 2.0), m.u(0, 40), .06)
    m.rond("Rondin", (x, y, z0 - 2.6), (x, y, z1), r * 1.08, r, 9, None)
    m.bloc(x, y, z0, z1, 1.8 * r, 1.8 * r)


def lanterne(m, x, y, z, e=1.0, portee=18, lg=.8):
    m.tube("Trim", [(x, y, z), (x, y, z - lg)], .05, 4)
    with m.a(x, y, z - lg):
        m.lanterne_brume(e, portee)


# ================================================================================================= 1. l'écurie
@modele("ecurie_brume", "Écurie longue du passeur : stalles à foin, abri d'attelage à pignon avec sa charrette, cloche à main pour partir dans la brume.",
        SERV, emprise=(56.4, 36.4), visitable=True, metier="passeur", **UNIQUE)
def ecurie(m):
    A = (-27, 12, -4, 15)
    x0, x1, y0, y1 = A
    av = [(-7.0, 10.6), (-4, 12.6), (.6, 18.4), (5.5, 25.0)]
    F = profil_z(av)
    m.fondation(x0, x1, y0, y1, .5, .3)
    porte = (23.5, 30.5, .5, 10.3)                    # repère du mur sud : x = 0 à x0
    stalles = [(2.6, 9.4, 4.0, 9.0), (12.6, 19.4, 4.0, 9.0), (32.0, 37.0, 4.0, 9.0)]
    with cote(m, "S", *A) as L:
        m.rondins(0, L, .5, 12.6, 1.2, [porte] + stalles, .66, .9)
        m.soubassement(0, L, 2.2, .5, sauf=[(porte[0] - .7, porte[1] + .7)])
        m.porte(*porte, 1.2, "Accent", style="planches", seuil=False)
        for q in stalles:                                      # volets-portillons ouverts en haut
            for s, x in ((-1, q[0]), (1, q[1])):
                with m.a(x + s * .2, -.3, q[2], 8 * s):
                    m.planches(*((-2.6, 0) if s < 0 else (0, 2.6)), 0, q[3] - q[2], .25, [], .9, cle="Accent", col=False, couvre=False)
                    m.bx("Trim", -2.4 if s < 0 else .1, -.12, 1.0, 2.3, .1, .22)
    murs(m, A, .5, 12.6, None, {"N": [bas_fen(6, 2.8, 6), bas_fen(16, 2.8, 6), bas_fen(26, 2.8, 6), bas_fen(34, 2.8, 6)], "O": [bas_fen(9.5, 3.2)], "E": [(6.0, 13.0, .5, 10.0)]},
         cotes="ENO", dedans=True, volets=None)
    pignons_x(m, A, 12.6, F, {"O": [(8.0, 11.0, 15.0, 18.6)], "E": [(8.0, 11.0, 15.6, 19.0)]})
    m.grand_toit(x0 - .5, x1 + 1.0, av, rang=2.2, larg=1.9)
    # lanterneau d'aération sur le faîte
    with m.a(-9, 5.5, 25.0):
        for s in (-1, 1):
            for t in (-1, 1):
                m.poutre("Wood", (s * 2.4, t * 1.4, -2.2), (s * 2.4, t * 1.4, 2.6), .42)
        m.grand_toit(-3.4, 3.4, [(-2.8, 1.8), (-1.6, 2.8), (0, 5.0)], epi=False, col=False, rang=1.4, larg=1.3)
        lanterne(m, 0, 0, 2.6, .9, 18, .4)
    # dedans : stalles, mangeoires, foin, sellerie
    sol_planches(m, x0 + 1.15, x1 - 1.15, y0 + 1.15, y1 - 1.15, .56)
    for x in (-19.6, -12.2, -6.0, 6.0):
        poteau_rond(m, x, 6.4, 12.0, .42, .5, False)
        for z in (1.6, 2.9, 4.2):
            m.poutre("WoodB", (x, 6.4, z), (x, 13.8, z), .28, .7, g=.02)
        m.bloc(x, 10.1, .5, 4.6, .4, 7.4)
    for x in (-23.6, -15.9, -9.1, .0, 8.4):
        m.bx("Wood", x - 2.4, 12.2, 2.2, 4.8, 1.5, 1.2, .03), m.bloc(x, 12.95, .5, 3.4, 4.8, 1.5)
        for _ in range(9):
            m.coussin(x + m.u(-1.8, 1.8), m.u(12.5, 13.4), 3.4, m.u(.5, .9), "Paille", m.u(.4, .9))
        for _ in range(4):
            m.coussin(x + m.u(-2.2, 2.2), m.u(8, 11.4), .55, m.u(.8, 1.5), "Paille", m.u(.15, .35))
    for i, (x, y, z) in enumerate(((-24.0, .2, .6), (-24.0, 3.0, .6), (-24.0, 1.6, 2.5), (-21.0, -1.4, .6))):
        m.biseau("Paille", (x, y, z + .95), (2.8, 2.5, 1.9), .4, 6 * i), m.bloc(x, y, z, z + 1.9, 2.8, 2.5)
    for k, x in enumerate((-15.0, -12.0, -9.0)):              # selles sur chevalet
        m.rond("Wood", (x - 1.2, -1.6, 2.6), (x + 1.2, -1.6, 2.6), .45, .45, 8)
        for s in (-.9, .9):
            m.poutre("Wood", (x + s, -2.4, .5), (x + s, -1.6, 2.4), .22), m.poutre("Wood", (x + s, -.8, .5), (x + s, -1.6, 2.4), .22)
        m.loft("Cuir", [((x - .8, -1.6, 3.2), .55, .25), ((x, -1.6, 3.05), .8, .2), ((x + .8, -1.6, 3.35), .5, .35)], 9)
        m.bloc(x, -1.6, .5, 3.4, 2.4, 1.6)
    m.tonneau(9.0, -1.6, .5, 1.0, 2.6), m.seau(6.6, -1.8, .5), m.sac(9.6, 1.0, .5, 1.1)
    for x in (-18.0, -3.0, 6.0):
        m.lampe_huile(x, 3.6, 12.0, 2.0, 22, 1.1)
    # abri d'attelage
    for x in (13.8, 26.0):
        for y in (-10.0, 1.0, 12.0):
            poteau_rond(m, x, y, 11.6, .55)
    for x in (13.8, 26.0):
        m.rond("Rondin", (x, -11.2, 11.4), (x, 13.2, 11.4), .46, .42, 9)
    ab = [(-7.6, 11.0), (-4.0, 15.4), (0, 21.0)]
    with m.a(19.9, 0):
        for y in (-10.0, 12.0):
            m.rond("Rondin", (-6.4, y, 11.9), (6.4, y, 11.9), .44, .4, 9)
            m.planches(-6.3, 6.3, 12.0, lambda x: profil_z(ab)(x) - .05, .5, [], 1.5, y=y - .25, col=False)
        with m.a(0, 0, 0, 90):
            m.grand_toit(-12.4, 13.8, ab, epi=True, rang=2.0, larg=1.8)
    with m.a(19.9, -1.0):                                      # charrette
        m.bx("WoodB", -3.0, -4.6, 3.0, 6.0, 9.0, .35, .03)
        for s in (-1, 1):
            m.planches(-4.6, 4.4, 0, 1.0, .2, [], 1.0, col=False, couvre=False, y=0) if False else None
            for z in (3.9, 4.8):
                m.poutre("WoodB", (s * 2.9, -4.6, z), (s * 2.9, 4.4, z), .25, .55, g=.02)
            for y in (-4.5, -.1, 4.3):
                m.poutre("Wood", (s * 2.9, y, 3.0), (s * 2.9, y, 5.3), .3)
            with m.a(s * 3.7, .6, 2.6):
                m.anneau("Wood", (0, 0, 0), 2.35, .28, 18, 5, "X"), m.anneau("Trim", (0, 0, 0), 2.62, .09, 18, 4, "X")
                for i in range(8):
                    a = TAU * i / 8
                    m.poutre("WoodB", (0, 0, 0), (0, 2.3 * math.cos(a), 2.3 * math.sin(a)), .24)
                m.rond("Rondin", (-.5, 0, 0), (.5, 0, 0), .5, .5, 9)
            m.rond("Wood", (s * 2.0, -4.4, 2.9), (s * 1.3, -10.4, 1.6), .2, .18, 7, None)
        m.rond("Wood", (-3.6, .6, 2.6), (3.6, .6, 2.6), .25, .25, 8)
        m.biseau("Cloth", (.4, 1.4, 4.2), (3.6, 3.0, 1.7), .5, 8), m.caisse(-1.0, -2.6, 3.35, (2.4, 2.0, 1.6), 12), m.tonneau(1.6, -2.4, 3.35, .8, 2.0)
        m.bloc(0, -.1, 0, 5.4, 8.0, 9.2)
    lanterne(m, 19.9, -10.4, 11.2, 1.1, 22)
    # cloche à main sur sa potence, au bord de la rue
    for x in (-12.4, -8.6):
        poteau_rond(m, x, -13.6, 8.2, .36)
    m.rond("Rondin", (-13.2, -13.6, 8.0), (-7.8, -13.6, 8.0), .34, .3, 8)
    m.versant((-13.8, -15.4, 8.6), (-7.2, -15.4, 8.6), (-7.2, -13.6, 10.2), (-13.8, -13.6, 10.2), 1.0, 1.1, .2, col=False)
    m.versant((-7.2, -11.8, 8.6), (-13.8, -11.8, 8.6), (-13.8, -13.6, 10.2), (-7.2, -13.6, 10.2), 1.0, 1.1, .2, col=False)
    with m.a(-10.5, -13.6, 5.6):
        m.tour("Bronze", [(1.25, 0), (1.3, .2), (.95, .55), (.72, 1.5), (.45, 1.9), (.1, 2.0)], 14)
        m.tube("Trim", [(0, 0, 2.0), (0, 0, 2.2)], .15, 6), m.tube("Paille", [(0, 0, .9), (0, 0, -1.2), (.2, 0, -1.8)], .12, 5)
        m.tour("Trim", [(.02, -.2), (.3, 0), (.02, .25)], 8, z=.2)
    m.buches(-22, 16.4, 8, 3, 1.4, 0), m.grumes(-22.0, -9.5, 0, 7, .6, 2, 2)
    m.point("passeur", -8, -10, 0), m.point("cloche_depart", -10.5, -11.4, 0), m.point("attelage", 19.9, -14.0, 0), m.point("entree", 0, -.8, .56), m.point("stalle", -3.0, 9.0, .56)


# ================================================================================================= 2. la forge de sève
SEVE = dict(SERV, _mousse=.3)


def _buche_cerf(m, x, y, z, rz, e=1.0):
    """Bûche de bois-cerf : bois pâle fourchu comme des andouillers, veiné de vert."""
    with m.a(x, y, z, rz, e=e):
        D.tube(m, "Os", [(-2.2, 0, .45), (-.6, .1, .5), (.8, -.1, .55), (2.2, .1, .65)], lambda t: .42 * (1 - .4 * t), 7, m.T)
        for x0, s, h in ((-.6, 1, 1.5), (.7, -1, 1.2)):
            D.tube(m, "Os", [(x0, 0, .5), (x0 + .5, s * .6, .9), (x0 + .7, s * .8, h + .3)], lambda t: .2 * (1 - .8 * t), 5, m.T)
        m.anneau("Brume", (-1.4, .05, .48), .38, .05, 9, 4, "X"), m.anneau("Brume", (.2, 0, .53), .34, .045, 9, 4, "X")


@modele("forge_seve", "Forge du feu vert : atelier ouvert sur gros poteaux, bain de sève au milieu, haute cheminée de pierre, enclumes et bûches de bois-cerf.",
        SEVE, emprise=(44.4, 36.4), visitable=True, metier="forgeron", **UNIQUE)
def forge(m):
    A = (-17, 17, -5, 13)
    x0, x1, y0, y1 = A
    av = [(-9.0, 11.4), (-5, 14.0), (-.8, 20.6), (4, 29.0)]
    F = profil_z(av)
    m.fondation(x0, x1, y0, y1, .5, .5)
    m.dalles([(x, y, m.u(1.5, 2.2)) for x in (-6, -2, 2, 6) for y in (-8.4, -11.6)])
    for c, o in (("N", [bas_fen(5, 3, 6), bas_fen(29, 3, 6)]), ("E", [bas_fen(9, 3.4, 5)]), ("O", [bas_fen(9, 3.4, 5)])):
        with cote(m, c, *A) as L:
            m.mur("Stone", 0, L, .5, 6.4, 1.4, o, "Stone"), m.soubassement(0, L, 2.6, .6)
            m.rondins(0, L, 6.4, 14.4, 1.2, o, .66, .9, decal=c != "N")
            for q in o:
                m.fenetre_bois(*q, 1.4, dedans=True, volets=None)
    for x in (-16.4, -6.6, 6.6, 16.4):
        m.pierre("Stone", (x, -4.4, -.2), (2.6, 2.6, 2.4), g=.07)
        m.fut("Ecorce", [(x, -4.4, -2), (x, -4.4, 2), (x, -4.4, 8), (x, -4.4, 14.4)], [1.0, .92, .76, .74], 12, 6, .07, 4, .4, 1.6)
        for s in (-1, 1):
            if abs(x + s * 3) < 16:
                m.poutre("Wood", (x, -4.4, 10.6), (x + s * 2.8, -4.4, 13.8), .45, .6)
    m.rond("Rondin", (x0 - 1, -4.4, 14.2), (x1 + 1, -4.4, 14.2), .7, .62, 10, seg=3), m.bloc(0, -4.4, 13.6, 14.8, 36, 1.2)
    pignons_x(m, A, 14.4, F, {"O": [(7.4, 10.6, 18.0, 22.4)], "E": [(7.4, 10.6, 18.0, 22.4)]})
    m.grand_toit(x0 - 2.0, x1 + 2.0, av, rang=2.2, larg=2.0)
    # grande cheminée au fond
    for z0, z1, w, d in ((-2, 10, 9.0, 4.6), (10, 22, 7.2, 4.0), (22, 36, 5.4, 3.4)):
        m.bc("Stone", 0, 14.6, (z0 + z1) / 2, w, d, z1 - z0, g=.08), m.bloc(0, 14.6, z0, z1, w, d)
        for _ in range(int((z1 - max(z0, 0)) * w / 4)):
            s = m.u(0, 1)
            z = m.u(max(z0, 0) + .6, z1 - .5)
            if s < .5:
                m.pierre("StoneB" if s < .15 else "Stone", (m.u(-w / 2 + .8, w / 2 - .8), 14.6 - d / 2, z), (m.u(1.1, 2.1), .6, m.u(.7, 1.3)))
            else:
                m.pierre("Stone", ((1 if s < .75 else -1) * w / 2, 14.6 + m.u(-d / 2 + .6, d / 2 - .6), z), (.6, m.u(1.0, 1.8), m.u(.7, 1.3)))
    m.biseau("StoneB", (0, 14.6, 36.3), (6.6, 4.6, .7), .15)
    for s in (-1, 1):
        m.bc("Stone", s * 2.0, 14.6, 37.2, 1.0, 2.8, 1.1, g=.05)
    m.pierre("StoneB", (0, 14.6, 38.0), (6.0, 4.0, .6), g=.05), m.point("fumee", 0, 14.6, 39)
    m.rond("Ecorce", (-5.2, 11.9, 8.4), (5.2, 11.9, 8.4), .7, .65, 10)
    m.bx("Charbon", -3.4, 12.0, 1.6, 6.8, .4, 6.0)
    m.bx("Stone", -4.6, 10.2, .4, 9.2, 2.3, 1.5, .05), m.bloc(0, 11.3, .5, 1.9, 9.2, 2.3)
    for i in range(14):
        m.pierre(("Braise", "Charbon", "Braise", "Brume")[i % 4], (m.u(-3, 3), m.u(10.6, 11.8), 2.1), (.8, .7, .5), m.u(0, 90), .1)
    for x in (-1.8, 0, 1.6):
        m.langue("Brume", x, 11.3, 2.2, m.u(1.6, 3.0), .42)
    # bain de sève
    with m.a(0, 2.6):
        m.tour("Stone", [(5.0, .3), (5.1, 1.6), (4.8, 2.4), (3.9, 2.4), (3.7, 1.5)], 20, module=lambda a, t, z: 1 + .03 * math.sin(a * 9))
        for i in range(16):
            a = TAU * i / 16
            m.pierre("StoneB", (4.35 * math.cos(a), 4.35 * math.sin(a), 2.5), (1.6, 1.0, .45), math.degrees(a) + 90, .05)
        m.tour("Brume", [(3.85, 1.8), (2.4, 1.9), (.8, 2.02), (.02, 2.05)], 20, bouchons=False)
        for i in range(7):
            a, q = m.u(0, TAU), m.u(.4, 3.0)
            m.tour("Brume", [(.01, 0), (.3, .12), (.22, .34), (.01, .44)], 8, q * math.cos(a), q * math.sin(a), 1.9)
        for i in range(5):
            a = TAU * i / 5 + .4
            m.langue("Brume", 1.7 * math.cos(a), 1.7 * math.sin(a), 2.0, m.u(1.6, 3.2), .34, (-.5 * math.cos(a), -.5 * math.sin(a)))
        m.bloc(0, 0, 0, 2.5, 9.0, 9.0, 0), m.bloc(0, 0, 0, 2.5, 7.0, 7.0, 45)
        m.lumiere(0, 0, 5, 36, 2.4, (120, 245, 160))
        # crémaillère au-dessus du bain
        for s in (-1, 1):
            m.rond("Rondin", (s * 5.6, 0, 0), (s * 4.6, 0, 9.4), .34, .28, 8, None), m.bloc(s * 5.3, 0, 0, 7, .9, .9)
        m.rond("Rondin", (-5.2, 0, 9.2), (5.2, 0, 9.2), .34, .3, 8)
        m.tube("Trim", [(0, 0, 9.0), (0, 0, 6.2)], .08, 5), m.chaudron(0, 0, 4.4, 1.1)
    # enclumes, soufflet, bac, râtelier
    for x, y, rz in ((-9.6, 1.0, 20), (9.4, -.6, -30)):
        with m.a(x, y, .5, rz):
            m.fut("Ecorce", [(0, 0, -.2), (0, 0, 1.0), (0, 0, 2.1)], [1.3, 1.15, 1.2], 12, 5, .06, col=False)
            m.biseau("Trim", (0, 0, 2.45), (1.5, 1.1, .7), .12), m.biseau("Trim", (0, 0, 2.95), (1.0, .8, .4), .08), m.biseau("Etain", (.1, 0, 3.4), (2.6, 1.2, .55), .12)
            m.cyl("Etain", (1.35, 0, 3.45), (2.4, 0, 3.55), .42, .05, 9)
            m.poutre("Coupe", (-.7, -.2, 3.75), (.9, .5, 3.75), .18), m.bc("Trim", -.8, -.24, 3.82, .5, .8, .45)
            m.bloc(0, 0, 0, 3.7, 2.6, 2.0)
    with m.a(-9.6, 10.6, .5):
        m.bx("Wood", -2.4, -1.2, 0, 4.8, 2.4, 1.6, .03)
        m.ajoute("Cuir", [(a, b, c) for a in (-2.2, 2.4) for b, c in ((-1.3, 2.2), (1.3, 2.2), (1.1, 3.6), (-1.1, 3.6))], m.HEX)
        m.bx("WoodB", -2.5, -1.45, 3.6, 5.2, 2.9, .3), m.bx("WoodB", -2.5, -1.45, 1.9, 5.2, 2.9, .3), m.cyl("Trim", (2.4, 0, 2.3), (4.6, .3, 1.9), .35, .15, 8)
        m.bloc(0, 0, 0, 3.9, 5.2, 2.9)
    m.tour("WoodB", [(1.3, .5), (1.4, 2.6), (1.15, 2.6), (1.1, 2.2)], 14, 10.2, 6.0), m.tour("Glass", [(1.2, 2.3), (.02, 2.32)], 12, 10.2, 6.0, bouchons=False)
    m.anneau("Trim", (10.2, 6.0, 1.1), 1.4, .07, 14, 4, "Z"), m.bloc(10.2, 6.0, .5, 3.1, 2.6, 2.6)
    m.bc("Wood", -15.5, 3.0, 7.0, .3, 9.0, .5)
    for i, y in enumerate((-.4, 1.4, 3.2, 5.0, 6.8)):
        if i % 2:
            m.hache(-15.1, y, 6.2, 90, 80, 1.0)
        else:
            m.tube("Trim", [(-15.3, y, 7.0), (-15.2, y, 4.6)], .1, 5), m.bc("Trim", -15.2, y, 4.5, .5, .9, .5)
    for k, (y, z) in enumerate(((5.8, .5), (7.6, .5), (9.4, .5), (6.7, 1.6), (8.5, 1.6), (7.6, 2.7))):
        _buche_cerf(m, 14.2, y, z, m.u(-8, 8), .95)
    m.bloc(14.2, 7.6, .5, 3.4, 4.6, 4.6)
    for k, (x, rz) in enumerate(((-18.4, 92), (-19.6, 78), (-18.8, 104))):
        _buche_cerf(m, x, -9.0 - k * .4, k * .75, rz, 1.1)
    m.bloc(-19.0, -9.4, 0, 2.0, 2.6, 4.4)
    m.grumes(20.4, 4.0, 90, 8, .65, 2, 2), m.tonneau(18.6, -8.6, 0, 1.0, 2.6)
    for x in (-11.5, 11.5):
        lanterne(m, x, -5.6, 13.4, 1.1, 20, 1.6)
    m.bois_cerf(0, -5.3, 10.6, .7, 0, 8, 4), m.rond("Rondin", (-6.6, -4.6, 11.4), (6.6, -4.6, 11.4), .34, .32, 8)
    m.point("forgeron", -6.4, -.4, .5), m.point("bain", 0, -4.0, .5), m.point("enclume", 9.4, -3.4, .5), m.point("client", 0, -12.0, 0)


# ================================================================================================= 3. la halle aux bois
@modele("halle_aux_bois", "Grande halle ouverte sur douze troncs entiers : balance à planches, piles de bois, guichet du coffre de ville au fond.",
        SERV, emprise=(66.4, 38.4), visitable=True, metier="marchand de bois, coffre", **UNIQUE)
def halle(m):
    XS, ZH = (-28.5, -17.6, -6.6, 6.6, 17.6, 28.5), 16.0
    av = [(-17.6, 12.6), (-13.0, 17.2), (-6.6, 24.0), (0, 35.2)]
    F = profil_z(av)
    m.fondation(-30.5, 30.5, -14, 14, .5, .5)
    for x in XS:
        for y in (-12.0, 12.0):
            m.pierre("Stone", (x, y, -.1), (3.8, 3.8, 2.2), m.u(0, 40), .08)
            m.fut("Ecorce", [(x, y, -2.6), (x, y, 1.6), (x, y, 7), (x, y, ZH)], [1.5, 1.35, 1.15, 1.05], 13, 6, .08, 5, .5, 1.9)
            s = -1 if y > 0 else 1
            m.poutre("Wood", (x, y, 11.6), (x, y + s * 4.0, ZH), .55, .75)
            for q in (-1, 1):
                if abs(x + q * 4) < 29:
                    m.poutre("Wood", (x, y, 11.6), (x + q * 3.8, y, ZH - .3), .55, .75)
        m.rond("Rondin", (x, -13.4, ZH + .5), (x, 13.4, ZH + .5), .72, .68, 10)
        if 6 < abs(x) < 25:                                    # poinçon et arbalétriers
            m.rond("Rondin", (x, 0, ZH + .9), (x, 0, 33.4), .48, .4, 8, None)
            for s in (-1, 1):
                m.poutre("Wood", (x, s * 9.6, ZH + .9), (x, 0, 26.0), .5, .6)
    for y in (-12.0, 12.0):
        m.rond("Rondin", (-31.6, y, ZH), (31.6, y, ZH), .8, .72, 10, seg=4), m.bloc(0, y, ZH - .6, ZH + .6, 63, 1.4)
    for x in (-30.2, 30.2):                                    # pignons fermés
        with m.a(x, 0, 0, 90 if x > 0 else -90):
            m.planches(-13.9, 13.9, ZH + .4, lambda q: F(q) - .05, .7, [(-2.2, 2.2, 22.0, 27.0)], 1.7, pas_col=6, y=-.35)
            with m.a(0, -.35):
                m.fenetre_bois(-2.2, 2.2, 23.6, 29.6, .7, volets=None, carreaux=(3, 3))
            m.rond("Rondin", (-13.8, -.4, ZH + .6), (13.8, -.4, ZH + .6), .55, .5, 9)
            m.rond("Rondin", (-7.4, -.6, 24.0), (-2.2, -.6, 24.0), .4, .38, 8), m.rond("Rondin", (2.2, -.6, 24.0), (7.4, -.6, 24.0), .4, .38, 8)
    m.grand_toit(-32.0, 32.0, av, rang=2.6, larg=2.3, ep=.42)
    # mur du fond : guichet du coffre
    with m.a(-6.0, 7.6):
        o = [(4.0, 8.0, 4.0, 8.4)]
        m.planches(0, 12, .5, 11.4, .7, o, 1.4)
        for x in (4.6, 5.4, 6.2, 7.0, 7.6):
            m.tube("Trim", [(x, .2, 4.0), (x, .2, 8.4)], .08, 5)
        m.bloc(6, .35, 4.0, 8.4, 4.0, .5)
        m.biseau("WoodB", (6, -.5, 3.85), (5.4, 1.6, .35), .08), m.bloc(6, -.5, .5, 4.0, 5.4, 1.4)
        for x in (.0, 12.0):
            m.rond("Rondin", (x, .35, .4), (x, .35, 12.0), .5, .45, 9, None)
        m.rond("Rondin", (-.8, .35, 11.6), (12.8, .35, 11.6), .5, .45, 9)
        m.versant((-.6, -2.4, 10.8), (12.6, -2.4, 10.8), (12.6, .0, 12.6), (-.6, .0, 12.6), 1.2, 1.3, .24, col=False)
        with m.a(2.0, -.35, 6.4):                              # plaque : une clé de fer
            m.anneau("Trim", (0, 0, .7), .55, .13, 12, 5, "Y"), m.bc("Trim", 0, 0, -.45, .24, .2, 1.6), m.bc("Trim", .3, 0, -.9, .5, .2, .22), m.bc("Trim", .25, 0, -1.25, .4, .2, .2)
        m.coffre(2.6, 3.0, .5, 180, (3.6, 2.2, 2.2)), m.coffre(9.4, 2.8, .5, 170, (3.0, 2.0, 2.0)), m.sac(6.4, 3.2, .5, 1.1)
        m.bougie(4.6, -.6, 4.05, .6)
    lanterne(m, -4.0, 6.0, 10.6, .9, 18, 1.0), lanterne(m, 4.0, 6.0, 10.6, .9, 18, 1.0)
    # balance à planches
    with m.a(-17.6, -1.0):
        for y in (-3.6, 3.6):
            poteau_rond(m, 0, y, 11.4, .5, .5, False)
        m.rond("Rondin", (0, -4.4, 11.2), (0, 4.4, 11.2), .5, .46, 9)
        m.poutre("Wood", (-5.4, 0, 10.0), (5.4, 0, 10.0), .5, .7, g=.02), m.tube("Trim", [(0, 0, 11.0), (0, 0, 10.0)], .14, 6)
        m.bloc(0, 0, 9.6, 10.4, 11, .7)
        for s in (-1, 1):
            x = s * 5.0
            for dx in (-1.6, 1.6):
                for dy in (-2.0, 2.0):
                    m.tube("Trim", [(x, 0, 9.9), (x + dx, dy, 3.1 if s < 0 else 4.1)], .06, 4)
            z = 2.6 if s < 0 else 3.6
            m.bx("WoodB", x - 2.1, -2.5, z, 4.2, 5.0, .35, .02), m.bloc(x, 0, z, z + .4, 4.2, 5.0)
            if s < 0:
                for k in range(4):
                    for j in range(3):
                        m.bx("Coupe", x - 1.6 + j * 1.1, -2.9, z + .37 + k * .4, 1.0, 5.8, .34, .03)
                m.bloc(x, 0, z + .3, z + 2.0, 3.4, 5.8)
            else:
                for k, (a, b) in enumerate(((-.7, -.6), (.8, .4), (-.2, 1.2))):
                    m.tour("Trim", [(.02, 0), (.75, .05), (.8, .9), (.3, 1.15), (.25, 1.4), (.02, 1.42)], 10, x + a, b, z + .35)
                m.bloc(x, 0, z, z + 1.7, 3, 3)
    # piles de planches et de grumes
    for x, y, n, rz in ((15.0, 2.0, 6, 0), (23.6, 2.0, 8, 0), (19.0, -7.4, 4, 90)):
        with m.a(x, y, .5, rz):
            for i in (-2.6, 0, 2.6):
                m.poutre("Wood", (-2.4, i, .15), (2.4, i, .15), .4, .3)
            for j in range(n):
                for k in range(4):
                    m.bc("Coupe" if (k + j) % 3 else "WoodB", -1.65 + k * 1.1, m.u(-.25, .25), .48 + j * .42, 1.0, 6.8, .32, g=.02)
            m.bloc(0, 0, 0, .3 + n * .42, 4.5, 6.9)
    m.grumes(-25.6, 8.4, 0, 9, .8, 3, 2)
    for x, y in ((-24.0, -8.0), (27.0, -8.6)):
        m.tonneau(x, y, .5, 1.1, 2.8), m.panier(x + 2.2, y, .5, "Paille", 1.3)
    m.table(9.4, -4.0, 6.0, 2.8, 8, 3.2, .5), m.bol(8.0, -4.2, 3.7), m.caisse(12.6, -3.6, .5, (2.4, 2.0, 1.8), 14)
    for x in (-23, -12, 0, 12, 23):
        lanterne(m, x, -12.0, ZH - .6, 1.2, 24, 2.0)
    m.bois_cerf(0, -12.9, 12.8, 1.3, 0, 8, 4), m.rond("Rondin", (-6.6, -12.0, 13.0), (6.6, -12.0, 13.0), .36, .34, 8)
    m.point("guichet_coffre", 0, 4.4, .5), m.point("marchand", 9.4, -.8, .5), m.point("balance", -17.6, -6.8, .5), m.point("entree", 0, -12, .5)


# ================================================================================================= 4. la maison des dix lits
DIX = dict(BASE, _mousse=.4, AccentB=(150, 40, 38))
DA = (-24.6, 24.6, -6.6, 11.4)
FEN = [(a, a + 1.7) for a in (2.0, 6.1, 10.2, 14.3, 18.4, 29.1, 33.2, 37.3, 41.4, 45.5)]


def _sabot(m, x, y, rz, e=1.0):
    with m.a(x, y, 0, rz, e=e):
        m.loft("Coupe", [((0, .75, .35), .3, .34), ((0, .2, .36), .38, .36), ((0, -.35, .3), .4, .3), ((0, -.8, .32), .2, .18), ((0, -.98, .55), .06, .07)], 8)
        m.tour("Charbon", [(.24, .66), (.02, .68)], 8, 0, .42, 0, bouchons=False)


@modele("maison_des_dix_lits", "Dortoir de rondins à dix fenêtres étroites, dix paires de sabots alignées dehors, porte barrée d'un ruban. Intérieur dans maison_des_dix_lits_interieur.",
        DIX, emprise=(54.4, 30.4), visitable=True, interieur="maison_des_dix_lits_interieur", tri=35000, pieces=8, lods=(1,))
def dix_lits(m):
    m.deforme = H.penche(20, .7, 34, .12, 7, portes=[(0, -6.6)])
    x0, x1, y0, y1 = DA
    av = [(-9.8, 11.0), (-6.6, 13.4), (-2.0, 20.6), (2.4, 30.4)]
    F = profil_z(av)
    m.fondation(x0, x1, y0, y1, .5, .4)
    fen = [(a, b, 3.8, 9.6) for a, b in FEN]
    with cote(m, "S", *DA) as L:
        porte = porte_centre(L / 2, .5)
        m.rondins(0, L, .5, 13.6, 1.2, [porte] + fen, .64, .9)
        m.soubassement(0, L, 1.8, .5, sauf=[(porte[0] - .7, porte[1] + .7)])
        m.porte(*porte, 1.2, "Accent", style="clous", seuil=False, lanterne=False)
        for q in fen:
            m.fenetre(*q, 1.2, None, (1, 3), dedans=True)
            m.poutre("Wood", (q[0] - .5, -.3, q[3] + .35), (q[1] + .5, -.3, q[3] + .35), .5, .35)
        v = m.vantaux[-1]                                      # le ruban, noué sur le vantail : il suit la porte
        for z0, z1 in ((5.6, 3.6), (3.6, 5.6)):
            v.toile("AccentB", [(.05, -.42, z0), (5.95, -.42, z1), (5.95, -.42, z1 + .55), (.05, -.42, z0 + .55)], [(0, 1, 2, 3)], .08)
        v.toile("AccentB", [(2.75, -.5, 4.75), (2.35, -.55, 2.8), (2.95, -.55, 2.7), (3.15, -.5, 4.75)], [(0, 1, 2, 3)], .08)
        v.toile("AccentB", [(3.0, -.5, 4.75), (3.55, -.55, 3.0), (4.0, -.55, 3.2), (3.4, -.5, 4.85)], [(0, 1, 2, 3)], .08)
        v.biseau("AccentB", (3.0, -.52, 4.9), (.75, .3, .65), .12)
    murs(m, DA, .5, 13.6, None, {"N": [bas_fen(x, 2.2, 5) for x in (6, 15, 24.6, 34, 43)], "E": [bas_fen(9, 2.2, 5)], "O": [bas_fen(9, 2.2, 5)]}, cotes="ENO", dedans=True, volets=None)
    pignons_x(m, DA, 13.6, F, {"E": [(7.8, 10.2, 17.4, 22.0)], "O": [(7.8, 10.2, 17.4, 22.0)]})
    m.grand_toit(x0 - 1.2, x1 + 1.2, av, rang=2.3, larg=2.0)
    for x in (-15, 15):
        m.cheminee(x, 4.6, 23, 34, 2.6, 2.6, 1)
    # auvent de la porte, étroit et bas
    for s in (-1, 1):
        m.poutre("Wood", (s * 4.0, -6.8, 8.6), (s * 4.0, -9.8, 11.2), .45, .55)
    m.versant((-5.0, -10.8, 10.6), (5.0, -10.8, 10.6), (5.0, -7.0, 13.4), (-5.0, -7.0, 13.4), 1.5, 1.4, .26, col=False)
    m.bx("StoneB", -3.8, -8.6, -.6, 7.6, 2.0, 1.1, .03), m.bloc(0, -7.6, -.5, .5, 7.6, 2.0)
    # dix paires de sabots, bien rangées
    for i, x in enumerate((-22.6, -19.0, -15.4, -11.8, -8.2, 8.2, 11.8, 15.4, 19.0, 22.6)):
        e = 1.0 if i % 4 else .85
        _sabot(m, x - .48, -9.4, m.u(-3, 3), e), _sabot(m, x + .48, -9.4, m.u(-3, 3), e)
        m.bx("WoodB", x - 1.3, -10.6, -.25, 2.6, 2.4, .27, .02)
    m.rond("Rondin", (-24.0, -8.2, .25), (-6, -8.2, .25), .25, .23, 7), m.rond("Rondin", (6, -8.2, .25), (24, -8.2, .25), .25, .23, 7)
    m.buches(25.8, 3.0, 9, 4, 1.4, 90), m.tonneau(-25.6, -4.0, 0, 1.0, 2.8)
    with m.a(5.4, -7.2, 10.4):
        m.potence(1.4, 1.0)
    m.point("seuil", 0, -10.4, 0), m.point("sabots", -15.4, -12.4, 0)


@modele("maison_des_dix_lits_interieur", "Dix lits faits au carré, un coffre au pied de chacun, un poêle froid et une seule lampe allumée.", dict(DEDANS, AccentB=(108, 78, 60)),
        groupe="maison_des_dix_lits", visitable=True, tri=30000, pieces=8, emprise=(54.4, 30.4))
def dix_lits_int(m):
    x0, x1, y0, y1 = DA
    z = .56
    sol_planches(m, x0 + 1.15, x1 - 1.15, y0 + 1.15, y1 - 1.15, z)
    m.plafond(x0 + .6, x1 - .6, y0 + .6, y1 - .6, 14.2, 5.6, .9, cle="WoodB")
    for x in (-20.4, -12.4, -4.4, 4.4, 12.4, 20.4):
        m.lit(x, 6.8, z, 0, 6.4, 3.8, "AccentB")
    for x in (-18.0, -10.0, 10.0, 18.0):
        m.lit(x, -2.2, z, 180, 6.4, 3.8, "AccentB")
    for x in (-16.4, -8.4, 8.4, 16.4):
        m.coffre(x, 9.2, z, 0, (1.8, 1.3, 1.3))
    for x in (-14.0, 14.0):
        m.coffre(x, -4.4, z, 180, (2.0, 1.3, 1.3))
    for x in (-23.0, 23.0):
        with m.a(x, 1.4, z):
            m.tour("Trim", [(.02, .6), (1.1, .7), (1.2, 2.4), (.9, 2.8), (.35, 2.9), (.32, 12.6)], 12)
            for i in range(3):
                a = TAU * i / 3
                m.poutre("Trim", (.7 * math.cos(a), .7 * math.sin(a), .8), (1.0 * math.cos(a), 1.0 * math.sin(a), 0), .22)
            m.bloc(0, 0, 0, 3, 2.4, 2.4)
    m.banc(-7.0, -4.8, 4.0, z=z), m.banc(7.0, -4.8, 4.0, z=z)
    m.lampe_huile(0, 2.0, 13.4, 3.4, 30, 1.2), m.lampe_huile(-16, 2.0, 13.4, 3.0, 20, .7), m.lampe_huile(16, 2.0, 13.4, 3.0, 20, .7)
    m.point("allee_ouest", -15, 2.0, z), m.point("allee_est", 15, 2.0, z), m.point("entree", 0, -3.0, z)


# ================================================================================================= 5. la porte de la ville
@modele("porte_hautepine", "Deux troncs penchés qui se croisent au-dessus de la route, petit toit et cloche au milieu, lanternes à brume.",
        SERV, emprise=(46.4, 18.4), tri=30000, pieces=8, lods=(1,))
def porte_ville(m):
    for s in (-1, 1):
        dy = s * 1.3
        P = [(s * 16.2, 0, -3), (s * 15.8, 0, 3), (s * 14.8, dy * .3, 13), (s * 11.6, dy * .7, 23), (s * 6.0, dy, 33), (-s * .4, dy, 38.6), (-s * 3.0, dy, 40.6)]
        m.fut("Ecorce", P, [3.5, 3.0, 2.6, 2.25, 1.85, 1.35, 1.0], 18, 8, .09, 0, 0, 3, fin="cassee", dents=1.8)
        for a, l_, r in ((s * -20 + (180 if s < 0 else 0), 5.5, 1.2), (-90 + s * 30, 5.0, 1.0), (90 - s * 30, 5.0, 1.0), (90 - s * 85, 4.6, .8)):
            m.racine((s * 16.0 + 2.2 * math.cos(math.radians(a)), 2.2 * math.sin(math.radians(a)), 2.4), a, l_, r, serre=.3)
        for p, q, r in (((s * 14.8, 0, 14), (s * 21.0, -1.6, 19.6), .9), ((s * 11.4, dy, 24), (s * 17.0, 2.6, 28), .7), ((s * 6.6, dy, 32), (s * 9.6, -2.4, 37.6), .55)):
            D.tube(m, "Ecorce", [p, tuple(Vector(p).lerp(Vector(q), .55) + Vector((0, 0, .9))), q], lambda t: r * (1 - .75 * t), 7, m.T)
        m.champignons(s * 15.4, -3.1, 6.0, 0, 3, 1.4)
        m.coussin(s * 16.4, -1.0, 2.0, 2.0, "Mousse", 1.0)
        # amorce de palissade
        for i in range(5):
            x = s * (19.4 + i * .78)
            h = m.u(7.0, 8.6)
            m.rond("Rondin", (x, m.u(-.15, .15), -2), (x, 0, h), .4, .38, 8, None), m.cyl("Coupe", (x, 0, h), (x, 0, h + 1.0), .38, .04, 8)
        m.poutre("Wood", (s * 17.6, -.5, 5.4), (s * 22.9, -.5, 5.4), .25, .5), m.bloc(s * 20.9, 0, -1, 8.6, 4.0, 1.0)
        lanterne(m, s * 10.6, -.6 * s * 0, 25.0, 1.5, 26, 8.0)
        m.poutre("Wood", (s * 10.6, 0, 25.0), (s * 11.6, dy * .7, 23.4), .4)
    # traverse, toit et cloche
    m.rond("Rondin", (-11.0, 0, 27.6), (11.0, 0, 27.6), .9, .82, 12, seg=3), m.bloc(0, 0, 26.8, 28.4, 22, 1.8)
    for x in (-5.0, 5.0):
        m.rond("Rondin", (x, 0, 28), (x, 0, 33.4), .42, .38, 8, None)
        for y in (-3.0, 3.0):
            m.poutre("Wood", (x, y, 31.0), (x, 0, 29.0), .4)
    for y in (-3.0, 3.0):
        m.rond("Rondin", (-6.4, y, 31.2), (6.4, y, 31.2), .3, .28, 8)
    pr = [(-4.6, 30.6), (-2.4, 33.2), (0, 37.0)]
    for x in (-5.2, 5.2):
        with m.a(x, 0, 0, 90):
            m.planches(-3.0, 3.0, 31.2, lambda q: profil_z(pr)(q) - .05, .4, [], 1.2, y=-.2, col=False)
    m.grand_toit(-7.2, 7.2, pr, rang=1.5, larg=1.4)
    with m.a(0, 0, 20.4):
        m.tour("Bronze", [(2.6, 0), (2.7, .35), (2.1, .9), (1.7, 2.8), (1.45, 3.8), (.7, 4.3), (.1, 4.4)], 18)
        m.anneau("Bronze", (0, 0, .9), 2.12, .14, 18, 4, "Z"), m.anneau("Bronze", (0, 0, 3.0), 1.68, .1, 18, 4, "Z")
        for s in (-1, 1):
            m.tube("Trim", [(s * .5, 0, 4.2), (s * .5, 0, 6.6)], .16, 6)
        m.tube("Trim", [(0, 0, 2.0), (0, 0, -.4)], .14, 6), m.tour("Trim", [(.02, -1.0), (.45, -.65), (.3, -.25), (.02, -.2)], 9)
        m.tube("Paille", [(0, 0, -1.0), (0, 0, -3.4), (.15, 0, -4.2)], .14, 5)
    m.bois_cerf(0, -5.8, 32.8, 1.8, 0, 6, 5)
    m.point("passage", 0, 0, 0), m.point("garde_ouest", -9, -4, 0), m.point("cloche", 0, 0, 20.4)


# ================================================================================================= 6. le poste des forestiers
@modele("poste_forestiers", "Corps de garde et tour de guet carrée à flèche : râteliers d'arcs sous l'auvent, avis cloués sur leur planche.",
        dict(SERV, Cloth=(206, 190, 156)), emprise=(34.4, 28.4), metier="forestiers", tri=30000, pieces=8, lods=(1,))
def poste(m):
    T = (-14.4, -5.6, -.2, 8.6)
    G = (-5.0, 13.0, -5.0, 10.0)
    m.fondation(*T, .5, .5), m.fondation(*G, .5, .4)
    # tour : pierre en bas, rondins, plate-forme de guet
    for c in "SENO":
        with cote(m, c, *T) as L:
            m.mur("Stone", 0, L, .5, 8.4, 1.4, [], "Stone"), m.soubassement(0, L, 2.6, .6)
            f = [(L / 2 - 1.1, L / 2 + 1.1, 19, 23)] + ([(L / 2 - .7, L / 2 + .7, 11, 14.6)] if c in "SO" else [])
            m.rondins(0, L, 8.4, 30, 1.2, f, .64, .9, decal=c in "EO")
            for q in f:
                m.fenetre_bois(*q, 1.2, volets=None, carreaux=(2, 2))
    m.plafond(-15.8, -4.2, -1.6, 10.0, 30.9, 2.6, .8, cle="WoodB")
    for x in (-15.2, -4.8):
        for y in (-1.0, 9.4):
            m.poutre("Wood", (x + (1.2 if x < -10 else -1.2), y + (1.4 if y < 4 else -1.4), 26.0), (x, y, 30.2), .6, .7)
            poteau_rond(m, x, y, 40.6, .42, 30.9, False)
    for a, b in (((-15.8, -1.6), (-4.2, -1.6)), ((-4.2, -1.6), (-4.2, 10.0)), ((-4.2, 10.0), (-15.8, 10.0)), ((-15.8, 10.0), (-15.8, -1.6))):
        m.rambarde((*a, 30.9), (*b, 30.9), 3.2, 4.4)
        m.rond("Rondin", (*a, 40.4), (*b, 40.4), .4, .38, 8)
    with m.a(-10.0, 4.2):
        m.pavillon([(6.9, 39.4), (4.8, 41.8), (2.3, 45.4), (.15, 50.0)], rang=1.8, larg=1.6, nu=3)
        m.bx("WoodB", -5.8, -5.8, 40.3, 11.6, 11.6, .3)
        m.bois_cerf(0, 0, 49.4, 1.3, 0, 0, 3)
        lanterne(m, 0, 0, 40.4, 1.6, 34, .8)
    with m.a(-10.0, -.5):                                       # trompe d'alerte et bouclier de bois sur la tour
        m.tour("WoodB", [(.02, -.1), (1.5, -.1), (1.5, .15), (.02, .3)], 14, 0, 0, 16.0, m=Matrix.Rotation(math.pi / 2, 4, "X"))
        m.anneau("Trim", (0, -.25, 16.0), 1.45, .14, 14, 4, "Y")
        m.bois_cerf(0, -.5, 16.0, .9, 0, 8, 4)
    # corps de garde
    gv = [(-11.6, 10.6), (-9.0, 13.0), (-4.6, 18.6), (0, 26.0)]
    F = profil_z(gv)
    with cote(m, "S", *G) as L:
        porte = porte_centre(5.0, .5)
        fen = [(11.6, 15.4, 4.6, 8.6)]
        m.rondins(0, L, .5, 13.4, 1.2, [porte] + fen, .64, .9)
        m.soubassement(0, L, 1.8, .5, sauf=[(porte[0] - .7, porte[1] + .7)])
        m.porte(*porte, 1.2, "Accent", style="losange", dedans=False, seuil=False)
        for q in fen:
            m.fenetre_bois(*q, 1.2)
    murs(m, G, .5, 13.4, None, {"E": [bas_fen(5, 3), bas_fen(11, 3)], "N": [bas_fen(9, 3.4)]}, cotes="ENO")
    with m.a(4.0, 0):
        for c, y in (("S", -5.0), ("N", 9.3)):
            m.planches(-8.9, 8.9, 13.4, lambda q: F(q) - .05, .7, [(-1.6, 1.6, 17.0, 21.0)] if c == "S" else [], 1.5, y=y, pas_col=4.5)
            m.rond("Rondin", (-9.4, y + .2, 13.4), (9.4, y + .2, 13.4), .48, .44, 9)
        with m.a(0, -5.0):
            m.fenetre_bois(-1.6, 1.6, 17.0, 21.0, .7, volets=None)
        with m.a(0, 0, 0, 90):
            m.grand_toit(-7.4, 11.6, gv, rang=1.9, larg=1.6)
    # auvent, râteliers d'arcs, avis cloués
    m.versant((3.4, -10.6, 10.0), (14.4, -10.6, 10.0), (14.4, -5.0, 12.6), (3.4, -5.0, 12.6), 1.6, 1.5, .28)
    for x in (3.9, 13.8):
        poteau_rond(m, x, -10.0, 10.2, .36)
    with m.a(9.2, -6.3):
        for z in (2.4, 6.2):
            m.poutre("Wood", (-3.6, .4, z), (3.6, .4, z), .3, .4)
        for x in (-3.6, 3.6):
            m.poutre("Wood", (x, .4, -.2), (x, .4, 7.0), .4)
        for i in range(6):
            x = -2.9 + i * 1.16
            D.tube(m, "Coupe", [(x, -.05, .8), (x + .45, -.05, 2.4), (x + .62, -.05, 4.2), (x + .45, -.05, 6.0), (x, -.05, 7.4)], lambda t: .13 - .08 * abs(t - .5), 5, m.T)
            m.tube("Paille", [(x, -.05, .8), (x, -.05, 7.4)], .035, 3)
        m.bloc(0, .2, 0, 7.0, 7.4, .9)
    with m.a(-10.0, -1.0):                                      # planche aux avis, au pied de la tour
        for x in (-3.2, 3.2):
            poteau_rond(m, x, -3.4, 8.0, .3, 0, False)
        m.planches(-3.2, 3.2, 3.0, 7.2, .35, [], 1.1, y=-3.6, col=False, couvre=False), m.bloc(0, -3.4, 3.0, 7.2, 6.4, .5)
        m.versant((-4.0, -5.0, 7.8), (4.0, -5.0, 7.8), (4.0, -3.3, 9.0), (-4.0, -3.3, 9.0), 1.0, 1.1, .2, col=False)
        for x, z, w, h, a in ((-2.2, 5.2, 1.4, 1.9, .14), (-.5, 4.6, 1.3, 1.7, -.1), (1.0, 5.6, 1.5, 1.6, .06), (2.4, 4.4, 1.1, 1.5, -.18), (-1.6, 3.6, 1.0, .9, .2)):
            with m.a(x, -3.7, z, 0, Matrix.Rotation(a, 4, "Y")):
                m.bx("Cloth", -w / 2, -.08, -h / 2, w, .1, h, .02), m.bc("Trim", 0, -.13, h / 2 - .18, .16, .12, .16)
    m.cheminee(12.2, 6.0, 12, 28, 2.4, 2.4, 1)
    m.echelle((-12.4, 13.6, 0), (-12.4, 9.0, 8.4), 1.8, 9)
    m.tonneau(14.6, -2.0, 0, 1.0, 2.6), m.buches(15.0, 5.0, 7, 4, 1.4, 90)
    lanterne(m, 4.6, -10.8, 9.4, .9, 16, .8)
    m.point("garde", 1.0, -9.0, 0), m.point("avis", -10.4, -7.8, 0), m.point("armurerie", 9.2, -9.0, 0)


# ================================================================================================= planche
PL.VUES["4"] = (3, [("ecurie_brume", "pied", False), ("forge_seve", "pied", False), ("halle_aux_bois", "pied", False),
                    ("maison_des_dix_lits", "pied", False), ("porte_hautepine", "pied", False), ("poste_forestiers", "pied", False),
                    ("ecurie_brume", "cam:-4;-20;7;-6;6;5;18", True), ("forge_seve", "cam:-13;-21;9;0;4;7;22", False), ("halle_aux_bois", "cam:-24;-25;9;0;2;9;22", False),
                    ("maison_des_dix_lits", "cam:-10;-23;6;-2;-7;4;24", False), ("maison_des_dix_lits_interieur", "cam:-21;0;10;4;5;2;16", False), ("porte_hautepine", "cam:-7;-46;5.5;0;0;19;22", False)])
