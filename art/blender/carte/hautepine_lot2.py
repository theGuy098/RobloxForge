"""Lot 2 de Hautépine : l'auberge dans la souche, l'échoppe du fourreur, le clocher à brume."""
import math

import hautepine_outils as H
from hautepine_outils import D, TAU, Matrix, Vector, cote, lerp, ytoit, ztoit

MODELES, modele = H.catalogue()
GRAND = dict(tri=35000, pieces=8, emprise=(62, 62))
P = H.PONT
METAL = dict(Trim=((66, 66, 66), "Metal"), Cuivre=((168, 98, 62), "Metal"), Bronze=((146, 112, 66), "Metal"), Etain=((150, 154, 156), "Metal"), _matieres=dict(Metal=("Metal", "metal_martele")))
rad = math.radians

# ================================================================================================= 1. l'auberge
AUB = dict(METAL, _mousse=.38, _pieces=H.PEAUX, AccentB=(140, 58, 44))
SX, SY, SR, SEP = 0.0, 2.0, 11.6, 1.7                              # souche : centre, rayon, épaisseur
SZ = 13.4                                                          # haut de la souche, plancher de l'étage
APORTE = 5.0
PA0 = 270 - math.degrees(math.asin(APORTE / 2 / SR)) - .6          # embrasure de la porte (angles)
PA1 = 540 - PA0
PASSAGE = (8.5, 31.0, P, P + 8.6)                                  # vers l'aile, au palier de 6
WX0, WX1, WY0, WY1, WH = 10.6, 27, -4, 9, 15.6                     # aile sur pilotis
WPROF = [(-6.5, 14.7), (-5.0, 16.7), (-1.6, 22.8), (2.5, 33.0)]
WPORTE = (7.0, 11.8, P, P + 8.7)
OUV = [(PA0, PA1, .5, 9.4), PASSAGE, (197, 211, 5.0, 8.8), (143, 157, 5.0, 8.8), (229, 241, 5.0, 8.8), (299, 311, 5.0, 8.8)]


def _aub_def(m):
    m.deforme = H.penche(24, 1.2, 40, .12, 17, portes=[(0, -9.6), (21, -4), (11, 6)])


def fenetre_ronde(m, a, R, w, z0, z1, cx=SX, cy=SY, **kw):
    """Fenêtre plate posée dans un mur rond, à l'angle a."""
    with m.a(cx + R * math.cos(rad(a)), cy + R * math.sin(rad(a)), 0, a + 90):
        m.fenetre_bois(-w / 2, w / 2, z0, z1, 1.2, **kw)


def chope_bois(m, cle="Coupe"):
    """Motif d'enseigne : chope qui déborde sous des bois de cerf."""
    m.bc(cle, -.1, -.2, -.25, .85, .14, .95), m.bc("Trim", -.1, -.23, -.05, .92, .14, .1), m.bc("Trim", -.1, -.23, -.5, .92, .14, .1)
    m.anneau(cle, (.45, -.2, -.25), .26, .07, 8, 4, "Y")
    for x, r in ((-.4, .2), (-.08, .26), (.22, .19)):
        m.tour("Os", [(.02, -r), (r, 0), (.02, r)], 7, x, -.2, .3)


@modele("auberge_hautepine", "Auberge creusée dans une souche géante : porte entre les racines, étage de planches en surplomb, haut bonnet de bardeaux à la pointe tordue, "
        "aile de rondins sur pilotis et sa terrasse. Grande salle et chambrée dans auberge_hautepine_interieur.",
        AUB, visitable=True, interieur="auberge_hautepine_interieur", metier="auberge, tableau de contrats", sol=(-13, 27, -10, 14), **GRAND)
def auberge(m):
    _aub_def(m)
    # la souche
    m.tour("Stone", [(SR + .2, H.S.FOND), (SR, .5)], 24, SX, SY), m.bloc(SX, SY, H.S.FOND, .5, 16.4, 16.4), m.bloc(SX, SY, H.S.FOND, .5, 16.4, 16.4, 45)
    m.souche_creuse(SX, SY, SR, SEP, -1.6, SZ, OUV, 9, 3.4, 3.8, .045, 6, 11.0, dedans="Ecorce", elargi=.9)
    for i, a in enumerate((205, 236, 304, 330, 62, 100, 150)):
        m.racine((SX + 12.6 * math.cos(rad(a)), SY + 12.6 * math.sin(rad(a)), 1.5), a, m.u(3.2, 4.6), 1.05)
    with m.a(0, SY - SR, 0):
        m.porte(-APORTE / 2, APORTE / 2, .5, 9.3, 1.4, "Accent", style="losange", lanterne=False)
        for s in (-1, 1):                                          # deux racines en arc au-dessus de la porte
            D.tube(m, "Ecorce", [(s * 4.9, -2.2, -1), (s * 4.5, -1.6, 2.2), (s * 4.0, -.9, 6), (s * 3.0, -1.0, 9.4), (s * .9, -1.3, 11.2), (-s * 1.2, -1.0, 11.6)], lambda t: 1.0 * (1 - .62 * t), 8, m.T)
            m.bloc(s * 4.5, -1.4, 0, 6, 1.9, 2.2)
        m.champignons(4.4, -2.4, 2.8, 14, 3, 1.1)
        m.enseigne(-4.6, -.4, 11.6, chope_bois, -8, 3.0, 2.7, 4.6)
        with m.a(1.3, -1.7, 11.5):
            m.lanterne_brume(1.15, 24, True)
    for a, z0, z1 in ((204, 5, 8.8), (150, 5, 8.8), (235, 5, 8.8), (305, 5, 8.8)):
        fenetre_ronde(m, a, SR + .1, 2 * SR * math.sin(rad(6 if a in (235, 305) else 7)), z0, z1, volets=None, carreaux=(2, 3), dedans=True)
    m.champignons(SX + 12.4 * math.cos(rad(181)), SY + 12.4 * math.sin(rad(181)), 3.0, 181 + 90, 4, 1.7)
    # étage de planches à douze pans, en surplomb
    n, R2, Z1 = 12, 14.0, SZ + 7.4
    m.tour("Wood", [(SR + .2, SZ - .5), (R2 + .5, SZ - .1), (R2 + .5, SZ + .45), (SR - 1, SZ + .45)], n, SX, SY, m=Matrix.Rotation(rad(15), 4, "Z"))
    m.bloc(SX, SY, SZ - .4, SZ + .5, 24.6, 24.6), m.bloc(SX, SY, SZ - .4, SZ + .5, 24.6, 24.6, 45)
    ap, lc = R2 * math.cos(math.pi / n), 2 * R2 * math.sin(math.pi / n)
    for i in range(n):
        a = 30 * i
        with m.a(SX + ap * math.cos(rad(a)), SY + ap * math.sin(rad(a)), 0, a + 90):
            f = [(-1.35, 1.35, SZ + 2.4, SZ + 5.6)] if i % 2 or i == 9 else []
            m.planches(-lc / 2, lc / 2, SZ + .4, Z1, .7, f, 1.5, col=False)
            for q in f:
                m.fenetre(*q, .7, volets="Accent" if i % 4 == 1 or i == 9 else None, carreaux=(2, 3), angle=14)
            m.rond("Rondin", (-lc / 2, .3, SZ - .3), (-lc / 2, .3, Z1 + .2), .42, .38, 8)
            m.poutre("Wood", (-lc / 2, .2, SZ), (-lc / 2 + .0, 2.4, SZ - 3.6), .5, .6, arc=.25)
            m.rond("Rondin", (-lc / 2, .3, Z1), (lc / 2, .3, Z1), .4, .4, 8, None)
    for w in (0, 30, 60):
        m.bloc(SX, SY, SZ + .5, Z1, 2 * ap, lc * 2.0, w), m.bloc(SX, SY, SZ + .5, Z1, lc * 2.0, 2 * ap, w)
    # bonnet de bardeaux à la pointe tordue
    PR = [(17.2, Z1 - 1.6), (14.4, Z1 + 1.8), (9.4, Z1 + 11.5), (4.6, Z1 + 23), (1.5, Z1 + 32), (.05, Z1 + 36)]
    C = (6.8, -2.6)
    m.toit_conique(SX, SY, PR, n=16, rang=2.1, larg=1.9, courbe=C, autre=.32, sous="RoofB")
    m.croix_faitage(SX + C[0], SY + C[1], Z1 + 36.6, 1.3, 15, 4)
    for a in (289, 222, 158):                                       # lucarnes en bec
        with m.a(SX, SY, 0, a + 90):
            zb = Z1 + 5.4
            yt = lambda z: -next(lerp(r0, r1, (z - a0) / (a1 - a0)) for (r0, a0), (r1, a1) in zip(PR, PR[1:]) if z <= a1)
            yf = yt(zb) - .9
            with m.a(0, yf):
                q = (-1.15, 1.15, zb + .9, zb + 3.9)
                m.mur("Wood", -1.9, 1.9, zb - .4, zb + 4.4, .5, [q], col=False), m.fenetre(*q, .5, volets=None, carreaux=(2, 2))
                m.pignon("Wood", -1.9, 1.9, zb + 4.4, zb + 8.2, .5, col=False)
            m.penetration(0, yf, 1.9, zb + 4.4, zb + 8.8, yt, .8, 1.1, ("Wood", zb - .2), col=False, rang=1.5, larg=1.3, ep=.26, autre=.3)
            m.bloc(0, yf + 1.6, zb, zb + 6.4, 4, 3.6)
    # cheminée, au nord-ouest
    cx, cy = SX - 7.9, SY + 13.0
    for z0, z1, w in ((-3, 9, 6.4), (9, 15, 5.2)):
        m.bc("Stone", cx, cy, (z0 + z1) / 2, w, w * .8, z1 - z0, g=.08), m.bloc(cx, cy, z0, z1, w, w * .8)
        with m.a(cx, cy + w * .4, max(z0, 0), 180):
            m.parement(lambda h: (w / 2, 0), z1 - max(z0, 0), 1.6, 2.2)
        for s in (-1, 1):
            with m.a(cx + s * w / 2, cy, max(z0, 0), 90 * s):
                m.parement(lambda h: (w * .4, 0), z1 - max(z0, 0), 1.6, 2.2)
    m.cheminee(cx, cy, 15, 44, 3.6, 3.4, 0)
    for a in (-1.2, 1.2):
        for b in (-1.1, 1.1):
            m.bc("Stone", cx + a, cy + b, 45, .6, .6, 1.3, g=.04)
    m.pierre("StoneB", (cx, cy, 46), (4.6, 4.4, .7), g=.04)
    # aile de rondins sur pilotis
    B = (WX0, WX1, WY0, WY1)
    m.pilotis([(14.6, -3), (20.4, -3), (26, -3), (14.6, 8.2), (20.4, 8.2), (26, 8.2)], P - .7, .66, croix=[(1, 2), (2, 5), (4, 5)])
    m.tablier(WX0 + .6, WX1 + .2, WY0 - .2, WY1 + .2, P, "Y", 1.5, col=False), m.bloc((WX0 + WX1) / 2, 2.5, P - 1.1, P, WX1 - WX0 + .4, WY1 - WY0 + .4)
    f1, f2 = (12.8, 15.2, P + 3.2, P + 7), (6.0, 9.4, P + 3.2, P + 7)
    with cote(m, "S", *B) as L:
        m.rondins(0, L, P, WH + .8, 1.2, [WPORTE, f1], .62, bouts=(False, True)), m.porte(*WPORTE, 1.2, "Accent", style="chevron", seuil=False, lanterne=False, gond=1), m.fenetre_bois(*f1, 1.2, dedans=True)
        with m.a(5.6, -.1, P + 7.8):
            m.potence(1.4, 1.0)
    with cote(m, "N", *B) as L:
        m.rondins(0, L, P, WH + .8, 1.2, [f2], .62, bouts=(True, False)), m.fenetre_bois(*f2, 1.2, dedans=True)
    G = ztoit(WPROF)
    with cote(m, "E", *B) as L:
        f3 = (4.6, 8.4, P + 3.0, P + 7.2)
        m.rondins(0, L, P, WH, 1.2, [f3], .62, decal=True), m.fenetre_bois(*f3, 1.2, carreaux=(3, 3), dedans=True)
        m.planches(.2, L - .2, WH - .1, lambda x: G(WY0 + x) - .12, .7, [], 1.4)
        m.fenetre(L / 2 - 1.1, L / 2 + 1.1, WH + 4, WH + 7.4, volets=None, applique=True, carreaux=(2, 3)), m.bois_cerf(L / 2, -.4, WH + 9.4, 1.4, 0, 10, 4)
    m.plafond(WX0 + 2.0, WX1 - .8, WY0 + .8, WY1 - .8, WH + .4, 4.2, .9, cle="WoodB")
    m.grand_toit(9.6, WX1 + 2.4, WPROF, epi=False, rang=2.0, larg=1.6), m.croix_faitage(WX1 + 2.0, 2.5, 34.2, 1.1, 90)
    # terrasse, escalier, attache de passerelle
    m.tablier(13.4, 28.6, -12.6, WY0 - .3, P, "Y", 1.4), m.pilotis([(14.4, -11.6), (21, -11.6), (27.6, -11.6)], P - .7, .6, croix=[(1, 2)])
    m.montee((17.0, -21.4, 0), (17.0, -12.6, P), 5.4)
    m.rambarde((19.9, -12.3, P), (28.3, -12.3, P)), m.rambarde((13.7, -12.3, P), (13.7, -6.6, P)), m.rambarde((28.3, -5.0, P), (28.3, -4.6, P), pas=1, poteaux=(True, False)) 
    m.raccord(28.6, -8.6, P, 0)
    m.table_souche(24.6, -8.4, P, 1.4, 2.8), m.tabouret(22.6, -9.4, P), m.tabouret(24.0, -10.8, P, 1.7), m.chope(24.3, -8.6, P + 2.85, 1.1), m.chope(25.1, -8.1, P + 2.85, 1.1)
    # devant la porte : table, bancs, tonneaux, tas de bûches
    m.table(-9.6, -13.6, 6.0, 2.8, 12, 3.1), m.banc(-9.2, -15.9, 5.4, 12), m.banc(-10.0, -11.3, 5.4, 12), m.chope(-10.6, -13.8, 3.1, 1.15), m.chope(-8.4, -13.0, 3.1, 1.15), m.cruche(-9.6, -13.4, 3.1, .8)
    m.tonneau(8.3, -11.2, 0, 1.2, 3.1), m.tonneau(10.6, -10.4, 0, 1.05, 2.7), m.tonneau(9.6, -8.6 - .3, 0, 1.0, 2.6)
    for x, y in ((-5.6, -17.6), (5.6, -17.6)):
        with m.a(x, y):
            m.rond("Rondin", (0, 0, -2.5), (.2, 0, 8.6), .42, .34, 9), m.bloc(0, 0, 0, 8.6, .8, .8), m.bois_cerf(.2, 0, 8.5, .8, 0, 0, 3)
            with m.a(.2, -.3, 7.4):
                m.potence(1.2, 1.1)
    m.dalles([(0, -13.4, 1.7), (.8, -16.2, 1.4), (-.6, -18.8, 1.5)]), m.buches(-15.0, 9.0, 4.4, 3.0, 2.0, 40)
    m.point("devant", 0, -18, 0), m.point("table_dehors", -5.6, -13, 0), m.point("terrasse", 20.4, -6.8, P), m.point("terrasse_table", 26.6, -10.4, P), m.point("aubergiste_seuil", 0, -12.6, .5)


@modele("auberge_hautepine_interieur", "Grande salle ronde : comptoir courbe et tonneaux en perce, âtre de pierres, tables taillées dans des souches, escalier vers la chambrée de l'aile (trois lits).",
        dict(AUB, _pieces=H.INTERIEUR, Bocal1=((104, 128, 84), "Divers"), Bocal2=((150, 104, 60), "Divers"), Bocal3=((110, 60, 52), "Divers"), **H.CLAIR),
        groupe="auberge_hautepine", visitable=True, tri=15000, pieces=8, emprise=(62, 62))
def auberge_int(m):
    _aub_def(m)
    z, Ri = .62, SR - SEP
    m.sol_rond(SX, SY, Ri + .1, z, 1.45)
    # poutres rayonnantes et poteau central creusé de bougies
    m.fut("Ecorce", [(SX - .6, SY, z), (SX - .6, SY, 5), (SX - .5, SY, SZ - .6)], [1.0, .74, .95], 12, 5, .08, 5, .6, 1.4)
    m.tour("Sol", [(Ri + .2, SZ - .45), (Ri + .2, SZ - .2), (.02, SZ - .2), (.02, SZ - .45), (Ri + .2, SZ - .45)], 24, SX, SY, bouchons=False)
    for i in range(8):
        a = rad(45 * i + 12)
        m.rond("Rondin", (SX - .5 + .8 * math.cos(a), SY + .8 * math.sin(a), SZ - .95), (SX + (Ri + .3) * math.cos(a), SY + (Ri + .3) * math.sin(a), SZ - .95), .4, .44, 8, None)
        if i % 2:
            m.poutre("Wood", (SX - .5 + .6 * math.cos(a), SY + .6 * math.sin(a), SZ - 4.2), (SX - .5 + 3.4 * math.cos(a), SY + 3.4 * math.sin(a), SZ - 1.2), .42, .5, arc=-.35)
    # âtre au nord-ouest
    a = 118
    with m.a(SX + (Ri - .3) * math.cos(rad(a)), SY + (Ri - .3) * math.sin(rad(a)), 0, a - 90):
        m.atre_bois(0, 0, z, 0, SZ - .5, 6.4, 2.8, rang=1.5, n=6)
    # comptoir courbe à l'ouest, étagères et tonneaux derrière
    n, R0 = 6, 4.7
    A = [lerp(168, 246, i / n) for i in range(n + 1)]
    for a0, a1 in zip(A, A[1:]):
        c = (a0 + a1) / 2
        w = 2 * R0 * math.sin(rad((a1 - a0) / 2)) + .12
        with m.a(SX + R0 * math.cos(rad(c)), SY + R0 * math.sin(rad(c)), z, c - 90):
            m.bc("WoodB", 0, 0, 1.55, w, 1.0, 3.1, g=.015), m.bc("Wood", 0, 0, 3.3, w + .2, 1.8, .34, g=.02), m.bloc(0, 0, 0, 3.47, w, 1.7)
            m.rond("Rondin", (-w / 2, -.6, .5), (w / 2, -.6, .5), .17, .17, 6, None), m.poutre("Wood", (0, -.56, .3), (0, -.56, 3.1), .35, .16)
    for c, g in ((176, 0), (196, 1), (228, 2)):
        with m.a(SX + (Ri - .15) * math.cos(rad(c)), SY + (Ri - .15) * math.sin(rad(c)), z, c - 90):
            if g != 1:
                m.bocaux(0, 0, 4.8, 3.6, 2, 1.7) if g == 2 else m.etagere(0, 0, 4.4, 4.0, 3, 1.7)
            for q in ((-.95, .95) if g == 1 else (0,)):
                with m.a(q, -1.9, 1.25):
                    m.tonneau(0, 1.75, 0, .9, 2.0, 1e-3), m.poutre("Trim", (0, -.32, -.45), (0, -.6, -.45), .12)
                m.bc("Wood", q, -.9, .2, 1.5, 1.6, .4)
    P2 = lambda a, r: (SX + r * math.cos(rad(a)), SY + r * math.sin(rad(a)))
    for a, k in ((180, 0), (212, 1), (238, 2)):
        x, y = P2(a, 4.6)
        (m.chope(x, y, z + 3.47, 1.15), m.chope(x + .5, y + .5, z + 3.47, 1.15)) if k != 1 else (m.miche(x, y, z + 3.47, .55), m.bougie(x - .3, y + .9, z + 3.47, .5))
    for a in (192, 216, 240):
        m.tabouret(*P2(a, 2.8), z, 2.3, .66)
    # tables rondes
    for x, y, r in ((5.0, -3.6, 1.8),):
        m.table_souche(x, y, z, r, 3.0)
        for i in range(4):
            a = TAU * i / 4 + .5
            m.tabouret(x + (r + 1.15) * math.cos(a), y + (r + 1.15) * math.sin(a), z)
        m.chope(x + .6, y - .4, z + 3.05, 1.15), m.bol(x - .6, y + .3, z + 3.05, .42), m.bougie(x, y + .7, z + 3.05, .45)
    m.fauteuil(-1.0, 8.6, z, 240, "AccentB")
    # escalier vers l'aile, le long de y = 6
    m.escalier((1.0, 6.0, z), (9.3, 6.0, P), 4.0, 6, rampe=(-1,)), m.bx("WoodB", 9.2, 3.7, P - .3, 3.0, 4.6, .36), m.bloc(10.7, 6, P - 1, P + .04, 3.0, 4.6)
    m.garde_corps((9.3, 3.95), (9.9, 3.95), 3.4, P, False) if False else None
    m.bc("Wood", 10.7, 3.5, P + 4.2, 3.2, .4, 9.0), m.bc("Wood", 10.7, 8.5, P + 4.2, 3.2, .4, 9.0), m.bc("Wood", 10.7, 6, P + 8.75, 3.2, 5.4, .4)      # tableau du passage
    m.caisse(5.6, 6.4, z, (1.8, 1.6, 1.4), 10), m.sac(7.6, 6.2, z, .9)
    # chambrée de l'aile
    zz = P + .08
    m.bx("Sol", WX0 + 1.6, WY0 + 1.2, P - .04, 13.8, 10.6, .12)
    m.lit(24.1, 5.2, zz, 0, 5.2, 2.8, "FourB"), m.lit(20.5, 5.2, zz, 0, 5.2, 2.8, "FourG"), m.lit(16.9, 5.2, zz, 0, 5.2, 2.8, "FourR")
    m.coffre(24.9, -1.8, zz, -90, (2.8, 1.4, 1.5)), m.bougie(24.9, -1.2, zz + 1.6, .5), m.peau("FourC", 15.4, .2, zz + .1, 1.9, 4.4, Matrix.Rotation(-math.pi / 2, 4, "X"), 60, 0, "FourB")
    with m.a(18.8, 2.5, WH - .9):
        m.lanterne_brume(1.0, 20, True)
    # lumières et trophées
    for a, y0, e in ((62, 0, 1.25), (262, 0, 1.0)):
        x, y = P2(a, Ri - .1)
        m.tete_cerf(x, y, 10.6, e, a - 90, "FourB" if a == 62 else "FourR", 5)
    for x, y in ((4.4, -2.0), (-4.4, -.6)):
        m.lampe_huile(x, y, SZ - 1.0, 2.2, 22, 1.2)
    m.lumiere(20, 2, P + 5, 20, .9, H.ORANGE)
    m.point("aubergiste", *P2(206, 6.6), z), m.point("comptoir", *P2(216, 1.6), z), m.point("atre", -3.4, 6.2, z), m.point("table", 1.6, -5.4, z), m.point("chambree", 18.4, 1.0, zz), m.point("entree", 0, -5.0, z)


# ================================================================================================= 2. le fourreur
FOUR = dict(_mousse=.4, _pieces=dict(H.PEAUX, Rondin="Wood", Coupe="Wood", Ecorce="Wood"), Cuve1=((142, 70, 44), "Divers"), Cuve2=((70, 92, 84), "Divers"), Cuve3=((168, 134, 70), "Divers"))
FX, FY0, FY1, FH = 8.5, -8, 11, 11.6
FG = [(21.0, 5.6), (19.2, 6.45), (17.0, 7.8), (13.6, 10.7), (8.5, 17.2), (0, 33.0)]             # versant ouest, long : (distance à l'axe, z)
FD = [(10.9, 11.4), (9.4, 13.6), (5.4, 21.4), (0, 33.0)]            # versant est, court


def _fourreur_toit(z, prof):
    for (a, za), (b, zb) in zip(prof, prof[1:]):
        if z <= zb:
            return lerp(a, b, (z - za) / (zb - za))
    return 0


@modele("fourreur_osvin", "Échoppe du fourreur : toit de travers dont un pan descend jusqu'aux cuves à tanner, grenier-séchoir ouvert plein de peaux, étal de fourrures sous un encorbellement, "
        "grande peau tendue dans un cerceau. Rez-de-chaussée ouvert et garni ; le logis de l'étage reste fermé.",
        FOUR, visitable=True, metier="fourreur", sol=(-19, 9, -8, 11), emprise=(40.2, 44.2))
def fourreur(m):
    m.deforme = H.penche(16, .9, 30, .16, 29, portes=[(4.6, -8), (9, 6)])
    m.fondation(-FX, FX, FY0, FY1), m.fondation(-18.4, -FX - .4, -3.0, FY1, .3)
    A = (-FX, FX, FY0, FY1)
    # murs de pierre du bas, étal ouvert devant
    with cote(m, "S", *A) as L:
        m.fut("Ecorce", [(1.0, .4, -2.4), (1.0, .4, 1), (.8, .2, 6), (.4, -1.2, 11.4)], [1.35, 1.2, .95, .8], 11, 5, .08, 5, .6, 2.4)
        m.fut("Ecorce", [(16.2, .4, -2.4), (16.2, .4, 1), (16.4, .2, 6), (16.8, -1.2, 11.4)], [1.35, 1.2, .95, .8], 11, 5, .08, 5, .6, 2.4)
        m.rond("Rondin", (10.8, .4, .4), (10.8, .4, FH - .4), .5, .44, 8), m.bloc(10.8, .4, .5, FH, 1, 1)
        m.mur("Stone", 2.0, 10.4, .4, 3.0, 1.2), m.soubassement(2.0, 10.4, 2.6, .4), m.bx("WoodB", 1.8, -1.0, 3.0, 8.8, 2.9, .34, .03), m.bloc(6.2, .45, 2.9, 3.35, 8.8, 2.9)
        m.rond("Rondin", (-.4, .4, FH - .2), (L + .4, .4, FH - .2), .7, .62, 9), m.bloc(L / 2, .4, FH - .8, FH + .4, L, 1.2)
    with cote(m, "E", *A) as L:
        m.mur("Stone", 0, L, .4, FH + .5, 1.2, [(3.0, 5.6, 4.6, 8.0)], "Wood"), m.soubassement(0, L, 3, .45), m.fenetre_bois(3.0, 5.6, 4.6, 8.0, 1.2, volets=None, dedans=True)
    with cote(m, "N", *A) as L:
        m.mur("Stone", 0, L, .4, FH + .5, 1.2, [(6.4, 9.6, 4.6, 8.2)], "Wood"), m.soubassement(0, L, 3, .45), m.fenetre_bois(6.4, 9.6, 4.6, 8.2, 1.2, dedans=True)
    with cote(m, "O", *A) as L:                                    # passage vers les cuves
        m.planches(-2.0, L, FH + .4, 16.9, .6, [], 1.45)
        m.mur("Stone", 0, L, .4, FH + .5, 1.2, [(10.4, 15.0, .5, 9.0)], "Wood")
        for x in (10.2, 15.2):
            m.rond("Rondin", (x, .6, .3), (x, .6, 9.2), .4, .36, 8, None)
        m.rond("Rondin", (9.4, .6, 9.3), (16, .6, 9.3), .5, .45, 8)
    m.plafond(-FX + .2, FX - .2, FY0 + .2, FY1 - .2, FH + .7, 3.6, .9, cle="WoodB")
    # étage en surplomb : planches, porte du logis à l'est
    y1 = FY0 - 2.2
    zf = lambda x: _z(FG if x < 0 else FD, abs(x)) - .15
    with m.a(-FX, y1):
        m.bx("Wood", -.3, -.1, FH + .3, 2 * FX + .6, 2.6, .5), m.bloc(FX, 1.1, FH - .2, FH + .7, 2 * FX, 2.6)
        for x in (2.0, 5.4, 8.6, 11.8, 15):
            m.rond("Rondin", (x, -.6, FH + .1), (x, 2.6, FH + .1), .34, .32, 7)
        f = [(2.0, 4.8, FH + 3.2, FH + 6.6), (12.0, 14.4, FH + 3.2, FH + 6.6)]
        m.planches(.1, 2 * FX - .1, FH + .8, lambda x: min(FH + 8.8, zf(x - FX)), .6, f, 1.3, pas_col=8)
        for q in f:
            m.fenetre_bois(*q, .6, carreaux=(2, 3), chapeau=False)
        # la peau au cerceau, entre les deux fenêtres
        with m.a(8.4, -.75, FH + 4.9):
            m.anneau("Rondin", (0, 0, 0), 2.7, .2, 18, 5, "Y"), m.peau("FourR", 0, 0, 0, 1.9, 4.2, dos="FourN", creux=.1)
            for i in range(14):
                a = TAU * i / 14
                m.poutre("Paille", (2.6 * math.cos(a), 0, 2.6 * math.sin(a)), (1.35 * math.cos(a), 0, 1.75 * math.sin(a)), .06)
        # grenier-séchoir ouvert : rive, perches, peaux qui pendent
        zg = FH + 8.8
        m.rond("Rondin", (2.6, .2, zg + .1), (13.9, .2, zg + .1), .42, .38, 8)
        for k, (z, w, cols) in enumerate(((zg + 6.2, 3.6, ("FourG", "FourB", "FourC")), (zg + 10.2, 2.0, ("FourB", "FourR")))):
            m.rond("Rondin", (FX - w - .9, -.2 + k * .4, z), (FX + w + .4, -.2 + k * .4, z), .17, .15, 7)
            for i, c in enumerate(cols):
                x = FX + lerp(-w + .7, w - .9, i / (len(cols) - 1))
                m.peau(c, x, -.35 + k * .4, z - (2.2 if k == 0 else 1.5), .95 if k == 0 else .75, 4.2 if k == 0 else 2.9, None, m.u(-8, 8), .16, dos=("FourN" if c != "FourC" else "FourB") if k else None)
        m.bx("WoodB", 2.6, .6, zg - .1, 2 * FX - 5.6, 5.2, .3)
        m.planches(1.0, 2 * FX - 1.0, zg, lambda x: zf(x - FX), .4, [], 1.6, y=5.4, col=False, couvre=False)
        m.bloc(FX, 5.6, zg, zg + 9, 9, .6), m.bloc(FX, 2.9, zg - .3, zg + .2, 2 * FX - 5, 5.4)
    with cote(m, "E", *A) as L:
        q = (12.0, 16.4, FH + .8, FH + 9.4)
        m.planches(-2.0, L, FH + .4, FH + 3.6 + 2.2, .7, [(q[0], q[1], q[2], q[3])], 1.35) if False else None
        m.planches(-2.0, L, FH + .4, 15.2, .7, [], 1.35)
    with cote(m, "N", *A) as L:
        m.planches(.1, L - .1, FH + .4, lambda x: zf(FX - x), .7, [(7.2, 9.8, FH + 4, FH + 7.6)], 1.45, pas_col=5), m.fenetre_bois(7.2, 9.8, FH + 4, FH + 7.6, .7, carreaux=(2, 3))
    # toit de travers
    for p, s in ((FG, -1), (FD, 1)):
        with m.a(0, 0, 0, 90):
            Q = [(-s * d, z) for d, z in p]
            a, b = (y1 - 3.2, FY1 + 1.6)
            m.bardeaux(a, b, Q, rang=1.9, larg=1.6) if s > 0 else m.bardeaux(b, a, Q, rang=1.9, larg=1.6)
            for x in (a + .1, b - .1):
                for u, v in zip(Q, Q[1:]):
                    m.poutre("Wood", (x, u[0], u[1] + .1), (x, v[0], v[1] + .1), .4, .95, g=.03)
            for x in (a + .1, b - .1):
                m.poutre("Wood", (x, s * .4, 32.4), (x, -s * 1.7 * -1, 35.6), .4, .8, fin=.45)
    m.faitage((0, y1 - 3.3, 33.75), (0, FY1 + 1.7, 33.75), .75, 1.6, pas=2.0)
    m.bois_cerf(0, y1 - 3.0, 33.9, 1.5, 0, 0, 4), m.bois_cerf(0, FY1 + 1.4, 33.9, 1.1, 0, 0, 3)
    # appentis des cuves
    for y in (-2.4, 4.2, 10.4):
        m.rond("Rondin", (-18.2, y, -2), (-18.2, y, 7.0), .46, .42, 8), m.pierre("Stone", (-18.2, y, .1), (1.8, 1.8, 1.4), g=.06), m.bloc(-18.2, y, 0, 7, .9, .9)
        m.rond("Rondin", (-19.4, y, 7.1), (-FX, y, 9.6), .36, .34, 7)
    with cote(m, "N", -18.4, -FX, -3, FY1) as L:
        m.planches(0, L, .3, lambda x: _z(FG, FX + x) - .3, .5, [], 1.4)
    for i, (x, y, c) in enumerate(((-14.4, .6, "Cuve1"), (-14.4, 4.6, "Cuve2"), (-14.4, 8.4, "Cuve3"))):
        m.tour("WoodB", [(1.75, .2), (1.85, 1.2), (1.75, 2.5), (1.55, 2.5), (1.55, 2.1)], 14, x, y), m.tour(c, [(1.6, 2.1), (.02, 2.12)], 12, x, y, bouchons=False)
        for z in (.6, 2.1):
            m.tour("Trim", [(1.83, z - .1), (1.88, z), (1.83, z + .1)], 14, x, y, bouchons=False)
        m.bloc(x, y, .3, 2.5, 3.2, 3.2)
    m.poutre("WoodB", (-15.6, .2, 3.6), (-13.4, 1.0, 1.4), .2), m.peau("Peau", -14.4, 4.5, 3.9, 1.0, 3.0, Matrix.Rotation(rad(-80), 4, "X"), 20, .2)
    m.rond("Rondin", (-14.4, -1.6, 7.0), (-14.4, 10.2, 7.0), .15, .14, 6)
    for y, c in ((2.6, "FourB"), (6.6, "FourG")):
        m.peau(c, -14.45, y, 5.4, .8, 3.0, None, 90, .1)
    # étal : fourrures pliées, toque, chandail ; boutique garnie
    for i, (x, c, n) in enumerate(((-5.4, "FourB", 3), (-3.4, "FourG", 2), (-1.4, "FourR", 3))):
        for k in range(n):
            m.biseau(c if k % 2 == 0 else ("FourC", "FourN", "FourB")[i], (x, FY0 - .1, 3.58 + k * .44), (1.6 - k * .06, 1.5, .42), .13, m.u(-6, 6))
    m.tour("FourN", [(.5, 0), (.62, .2), (.6, .55), (.3, .75), (.02, .78)], 10, .3, FY0 - .2, 3.34)
    m.poutre("Wood", (-6.6, FY0 - .6, 8.6), (2.2, FY0 - .6, 8.6), .16)
    for i, c in enumerate(("FourC", "FourB", "FourR", "FourG")):
        m.peau(c, -5.8 + i * 1.3 * 1.75, FY0 - .7, 7.0, .72, 2.9, None, m.u(-10, 10), .12)
    m.table(2.0, 2.0, 5.0, 2.6, 0, 3.2, .5)
    m.biseau("FourB", (1.6, 2.0, 3.85), (2.6, 2.2, .3), .12, 6), m.bougie(3.9, 2.5, 3.7, .5), m.poutre("Trim", (2.9, 1.4, 3.8), (3.8, 1.5, 3.8), .08, .2)
    with m.a(-2.0, FY1 - 1.2, .5):
        for k in range(3):
            m.bc("WoodB", 0, -.8, .6 + k * 2.0, 8.4, 1.6, .22, g=.02)
            for i in range(3):
                c = ("FourB", "FourG", "FourC", "FourR", "FourN")[(i + k * 2) % 5]
                m.biseau(c, (-2.9 + i * 2.75, -.8, 1.08 + k * 2.0), (2.1, 1.3, .7), .2, m.u(-5, 5))
        for x in (-4.2, 4.2):
            m.bc("Wood", x, -.8, 2.8, .25, 1.6, 5.6)
        m.bloc(0, -.8, 0, 5.6, 8.6, 1.7)
    with m.a(6.0, 7.6, .5, -30):                                   # manteau sur son mannequin de bois
        m.rond("Wood", (0, 0, 0), (0, 0, 4.6), .16, .14, 6, None), m.bc("Wood", 0, 0, .12, 1.6, .4, .24), m.bc("Wood", 0, 0, .13, .4, 1.6, .24)
        m.loft("FourG", [((0, 0, 1.2), 1.0, .8), ((0, 0, 3.0), .8, .6), ((0, 0, 4.3), .85, .5), ((0, 0, 4.8), .35, .3)], 10, (0, 1, 0)), m.loft("FourN", [((0, 0, 4.3), .95, .62), ((0, 0, 4.75), .8, .55), ((0, 0, 5.0), .4, .35)], 10, (0, 1, 0))
        m.bloc(0, 0, 0, 5, 1.8, 1.5)
    m.peau("FourB", 1.6, -3.0, .62, 1.9, 4.6, Matrix.Rotation(-math.pi / 2, 4, "X"), 30, 0), m.coffre(6.2, -.6, .5, -90, (2.8, 1.5, 1.5))
    with m.a(-3.6, 1.6, FH - .4):
        m.lanterne_brume(1.1, 22, True)
    m.lumiere(3.4, 2, 6.4, 18, 1.1, H.ORANGE), m.lumiere(-13.6, 4, 6.0, 16, .8, H.ORANGE)
    with m.a(8.8, FY0 - 1.0, 9.6):
        m.potence(1.4, 1.1)
    # escalier du logis, à l'est, et sa porte
    m.tablier(FX + 1.3, 15.0, 6.0, 11.4, FH + .8, "X", 1.3) if False else None
    # devanture : cadres de séchage, billot, cheminée du fond
    m.peau_tendue("Peau", 12.6, -4.2, .1, 3.6, 5.6, 62, 0, None, 1.5), m.bloc(12.6, -4.2, 0, 6, 4.0, .6, 62), m.peau_tendue("FourB", -12.0, -7.4, .1, 3.4, 5.4, -22, 0, None, 1.5), m.bloc(-12, -7.4, 0, 6, 3.8, .6, -22)
    m.table_souche(12.4, -10.6, 0, 1.15, 2.3), m.poutre("Trim", (12.1, -10.8, 2.4), (13.1, -10.4, 2.4), .08, .22), m.tonneau(-7.2, -11.0, 0, 1.0, 2.6), m.panier(12.9, .6, 0, None, 1.2)
    m.cheminee(5.6, FY1 + .6, -3, 30, 2.8, 2.6, 0)
    for a in (-.9, .9):
        m.bc("Stone", 5.6 + a, FY1 + .6, 31, .5, 2.0, 1.1, g=.04)
    m.pierre("StoneB", (5.6, FY1 + .6, 31.8), (3.7, 3.4, .6), g=.04)
    m.dalles([(4.8, -11.0, 1.4), (4.2, -13.6, 1.2)])
    m.point("osvin", -2.6, -4.6, .5), m.point("client", -2.6, -12.0, 0), m.point("boutique", 4.8, -4.0, .5), m.point("cuves", -11.2, 4.4, .3), m.point("atelier", 4.4, 4.6, .5)


def _z(prof, d):
    """Dessous du toit de travers à la distance d de l'axe."""
    for (a, za), (b, zb) in zip(prof, prof[1:]):
        if d >= b:
            return lerp(zb, za, (d - b) / (a - b))
    return prof[-1][1]


# ================================================================================================= 3. le clocher à brume
CLO = dict(METAL, _mousse=.42)
CS, CZ = 5.0, 48.0                                                 # demi-côté du fût, plancher du beffroi
CPROF = [(15.4, 61.6), (12.8, 65.4), (8.2, 76.0), (4.0, 90.0), (1.4, 102.0), (.05, 109.0)]


def _tronc(z):
    """Écart à l'axe des quatre grands troncs, selon la hauteur."""
    return lerp(15.2, 10.7, min(1, z / CZ)) - max(0, z - CZ) * .03


def cloche_brume(v):
    """Cloche de bronze à battant-lanterne ; origine sur l'axe du mouton (axe X)."""
    v.rond("Rondin", (-4.3, 0, 0), (4.3, 0, 0), .56, .56, 10)
    with v.a(e=1.22):
        v.bc("Wood", 0, 0, -.35, 4.6, 1.3, 1.3, g=.08)
        for x in (-1.7, 0, 1.7):
            v.bc("Trim", x, 0, -.4, .32, 1.42, 1.5, g=.03)
        v.tour("Bronze", [(2.75, -6.7), (3.15, -6.75), (3.2, -6.35), (2.75, -5.5), (2.3, -4.3), (2.05, -3.0), (1.95, -2.1), (1.6, -1.5), (.9, -1.2), (.5, -1.0), (.02, -1.0), (.02, -1.5), (1.3, -1.75), (1.7, -2.4),
                          (1.85, -3.2), (2.1, -4.4), (2.5, -5.6)], 20)
        for z, r in ((-2.3, 2.0), (-3.1, 2.08), (-5.6, 2.8), (-6.3, 3.18)):
            v.tour("Trim", [(r - .06, z - .12), (r + .1, z), (r - .06, z + .12)], 20)
        for i in range(6):                                         # bois de cerf en relief
            with v.a(0, 0, 0, 60 * i):
                v.poutre("Trim", (0, -2.38, -4.8), (0, -2.2, -3.8), .2, .2)
                for s in (-1, 1):
                    v.poutre("Trim", (0, -2.24, -3.95), (s * .62, -2.16, -3.45), .16, .18), v.poutre("Trim", (s * .34, -2.2, -3.72), (s * .3, -2.12, -3.3), .13, .16)
        v.poutre("Trim", (0, 0, -1.6), (0, 0, -5.2), .16)
        with v.a(0, 0, -5.1):
            v.lanterne_brume(1.6, 26)


@modele("clocher_brume", "Clocher à brume, repère du bourg : fût de rondins pris entre quatre troncs géants, escalier praticable en six volées, beffroi ouvert, cloche de bronze au battant-lanterne (pièce mobile), "
        "très haute flèche de bardeaux. Petite salle de la corde au pied ; trois attaches de passerelle à 6 studs.",
        CLO, visitable=True, metier="guet", sol=(-13, 13, -13, 13), lods=(1, 2), **GRAND)
def clocher(m):
    # socle de pierre et plateforme
    m.bloc(0, 0, H.S.FOND, 5.2, 19, 19)
    for w in (0, 90, 180, 270):
        with m.a(0, 0, 0, w):
            with m.a(-9.2, -9.2):
                m.mur("Stone", 0, 18.4, -3, 5.4, 1.2, col=False)
            with m.a(0, -9.2, .1):
                m.parement(lambda h: (9.3, 0), 5.0, 1.7, 2.6)
    q = 13.2
    m.tablier(-q, q, -q, q, P, "Y", 1.6)
    m.pilotis([(x, y) for x, y in ((-12, -6), (-5, -12), (5, -12), (12, -6), (12, 5), (5, 12), (-5, 12), (-12, 5))], P - .7, .6, croix=[(1, 2), (5, 6)])
    m.montee((0, -23.6, 0), (0, -13.0, P), 6.4)
    m.rambarde((-11.6, -12.9, P), (-3.3, -12.9, P), pas=6.2), m.rambarde((3.3, -12.9, P), (11.6, -12.9, P), pas=6.2)
    for w in (90, 180, 270):
        with m.a(0, 0, 0, w):
            m.rambarde((-11.6, -12.9, P), (-3.0, -12.9, P), pas=6.2), m.rambarde((3.0, -12.9, P), (11.6, -12.9, P), pas=6.2)
            m.raccord(0, -13.4, P, -90)
    # quatre troncs géants
    for i, (sx, sy) in enumerate(((1, -1), (1, 1), (-1, 1), (-1, -1))):
        Z = [-2.6, .4, 4, 10, 22, 36, 48, 64.4]
        R = [3.1, 2.9, 2.45, 2.05, 1.75, 1.55, 1.35, 1.15]
        m.fut("Ecorce", [(sx * _tronc(z) + (m.u(-.25, .25) if 4 < z < 40 else 0), sy * _tronc(z) + (m.u(-.25, .25) if 4 < z < 40 else 0), z) for z in Z], R, 12, 5, .09, 5, .75, 2.6, fin="")
        a = math.degrees(math.atan2(sy, sx))
        for d in (-38, 30):
            m.racine((sx * 15.6 + 1.6 * math.cos(rad(a + d)), sy * 15.6 + 1.6 * math.sin(rad(a + d)), 1.2), a + d, m.u(3.4, 4.6), .8)
        if i in (0, 3):
            m.champignons(sx * 14.6, -16.6, 2.2, 0, 4, 1.0)
        for z in (30, 45):                                         # moignons de branches
            t = _tronc(z)
            m.rond("Ecorce", (sx * t, sy * t, z), (sx * (t + 2.3), sy * (t + 1.4), z + 1.9), .42, .26, 7)
    # fût de rondins, puis de planches
    with m.a(0, 0, P):
        m.bx("Sol", -CS + .4, -CS + .4, .02, 2 * CS - .8, 2 * CS - .8, .1)
    for w, k in ((0, 0), (90, 1), (180, 0), (270, 1)):
        with m.a(0, 0, 0, w):
            with m.a(-CS, -CS):
                o = [(2.9, 7.1, P, P + 8.6)] if w == 0 else [(4.1, 5.9, P + 3.4, P + 6.4)] if w == 90 else []
                m.rondins(0, 2 * CS, P, 15.6, 1.2, o, .8, .55, decal=bool(k))
                m.rondins(0, 2 * CS, 15.6, 31, 1.2, [], .8, .55, decal=bool(k), col=False)
                if w == 0:
                    m.porte(2.9, 7.1, P, P + 8.6, 1.2, "Accent", style="losange", seuil=False, lanterne=False)
                if w == 90:
                    m.fenetre_bois(4.1, 5.9, P + 3.4, P + 6.4, 1.2, volets=None, carreaux=(1, 2), dedans=True)
                f = [(4.2, 5.8, 35.5 + 3 * (w == 0), 39.5 + 3 * (w == 0))]
                m.planches(.1, 2 * CS - .1, 31, CZ - .6, .8, f, 1.3, col=False, y=.2)
                with m.a(0, .2):
                    m.fenetre(*f[0], .8, volets=None, carreaux=(1, 2))
                m.rond("Rondin", (-.6, .3, 31), (2 * CS + .6, .3, 31), .62, .58, 8)
                m.rond("Rondin", (.1, .3, 31), (.1, .3, CZ - .6), .5, .46, 8, None)
    m.bloc(0, 0, 15.4, CZ - .3, 2 * CS + .3, 2 * CS + .3), m.bc("WoodB", 0, 0, 15.5, 8.6, 8.6, .3)
    # la salle de la corde
    m.tube("Paille", [(0, 1.2, 15.3), (0, 1.2, 11), (.1, 1.2, 8.4), (.3, 1.0, 7.4)], .13, 6)
    m.tour("Paille", [(.02, 0), (.28, .1), (.3, .5), (.14, .8), (.02, .9)], 8, .3, 1.0, 6.7)
    m.banc(0, 3.2, 5.0, 180, z=P + .1) if False else m.coffre(2.6, 2.7, P + .12, 0, (2.4, 1.4, 1.4))
    m.tabouret(-2.6, 2.4, P + .12), m.bougie(-2.6, 2.4, P + 2.05, .5)
    for i in range(3):
        m.anneau("Paille", (-2.7, -2.4, P + .3 + i * .24), .75 - i * .05, .14, 10, 5, "Z")
    m.lampe_huile(-1.6, .2, 15.2, 2.6, 16, 1.0)
    # escalier en six volées autour du fût
    lo, hi, c = 5.45, 9.85, 7.65
    for i in range(6):
        with m.a(0, 0, 0, 90 * i):
            z = P + 7 * i
            m.montee((c, -5.4, z), (c, 5.4, z + 7), 4.1, rampe=(1,))
            if i < 5:
                m.tablier(lo - .3, hi, lo - .1, hi, z + 7, "X", 1.4, solives=False)
                m.rambarde((hi - .1, 5.5, z + 7), (hi - .1, hi - .1, z + 7), pas=9), m.rambarde((hi - .1, hi - .1, z + 7), (5.5, hi - .1, z + 7), pas=9, poteaux=(False, True))
                t = _tronc(z + 6)
                m.rond("Rondin", (4.6, 4.6, z + 6.1), (t, t, z + 6.1), .42, .4, 8, None)
                for a, b in (((t, t, z + 1.6), (hi - .6, 6.4, z + 6)), ((t, t, z + 1.6), (6.4, hi - .6, z + 6))):
                    m.poutre("Wood", a, b, .42, .5)
    # beffroi
    b = 10.9
    m.tablier(-b, b, -b, 5.4, CZ, "X", 1.6), m.tablier(-b, -5.4, 5.4, b, CZ, "X", 1.6), m.tablier(-5.4, b, 9.9, b, CZ, "X", 1.6), m.tablier(7.4, b, 5.4, 9.9, CZ, "X", 1.6)
    for s in (-1, 1):
        m.rond("Rondin", (s * 10.5, -12.4, CZ - 1.1), (s * 10.5, 12.4, CZ - 1.1), .62, .58, 9), m.rond("Rondin", (-12.4, s * 10.5, CZ - 1.9), (12.4, s * 10.5, CZ - 1.9), .62, .58, 9)
        m.rond("Rondin", (s * 10.2, -13.2, 63.2), (s * 10.2, 13.2, 63.2), .66, .6, 9), m.rond("Rondin", (-13.2, s * 10.2, 64.2), (13.2, s * 10.2, 64.2), .66, .6, 9)
        m.rond("Rondin", (s * 4.0, -11.0, 62.0), (s * 4.0, 11.0, 62.0), .6, .56, 9)
        m.bc("Trim", s * 4.0, 0, 62.55, .9, 1.4, .5, g=.05)
    for w in (0, 90, 180, 270):
        with m.a(0, 0, 0, w):
            m.rambarde((-9.4, -10.4, CZ), (9.4, -10.4, CZ), 3.6, 6.3)
            for s in (-1, 1):
                m.poutre("Wood", (s * 10.0, -10.2, 56.4), (s * 5.4, -10.2, 63.4), .6, .8, arc=.5)
                m.poutre("Wood", (s * 4.6, -5.2, CZ - 6), (s * 4.6, -10.0, CZ - 1.4), .5, .6, arc=.3)
            with m.a(0, -10.2, 63.6):
                m.tete_cerf(0, -.5, -.2, 1.5, 0, "Bronze") if False else m.bois_cerf(0, -.7, .3, 1.7, 0, 14, 4)
    m.rambarde((-5.2, 5.5, CZ), (7.2, 5.5, CZ)), m.rambarde((7.3, 5.5, CZ), (7.3, 9.8, CZ))
    m.bloc(0, 0, 52, 61, 6.4, 6.4)
    m.mobile("cloche", cloche_brume, 0, 0, 62.6, axe="X", amplitude=16, vitesse=1.6, note="balancement de -16 à +16 degrés autour de X ; le battant est une lanterne à brume")
    # la flèche
    m.pavillon(CPROF, rang=2.6, larg=2.1, ep=.42, nu=2)
    m.croix_faitage(0, 0, 109.2, 2.6, 0, 4)
    for sx in (-1, 1):
        for sy in (-1, 1):
            with m.a(sx * 13.6, sy * 14.0, 62.2):
                m.lanterne_brume(1.5, 20)
    for w in (0, 90, 180, 270):                                    # quatre petites lucarnes à lueur verte
        with m.a(0, 0, 0, w):
            z0 = 74.0
            y = -_ray(z0)
            with m.a(0, y - .5):
                m.mur("Wood", -1.5, 1.5, z0 - .5, z0 + 3.6, .5, [(-.8, .8, z0 + .6, z0 + 3.0)], col=False), m.pignon("Wood", -1.5, 1.5, z0 + 3.6, z0 + 6.6, .5, col=False)
                m.bc("Brume", 0, .4, z0 + 1.8, 1.6, .2, 2.4), m.poutre("Trim", (0, .1, z0 + .6), (0, .1, z0 + 3), .12), m.poutre("Trim", (-.8, .1, z0 + 1.8), (.8, .1, z0 + 1.8), .12)
            m.penetration(0, y - .5, 1.5, z0 + 3.6, z0 + 7.0, lambda z: -_ray(z), .7, .9, ("Wood", z0 - .3), col=False, rang=1.5, larg=1.2, ep=.24, autre=.3)
    with m.a(0, -12.9, P + 3.6):
        m.lumiere(0, 0, 2, 16, .7, H.ORANGE)
    m.table_souche(-9.6, -9.6, P, 1.1, 2.4), m.tonneau(10.6, -10.4, P, 1.0, 2.6) if False else None
    m.dalles([(0, -25.4, 1.8), (.9, -28, 1.4)])
    m.point("pied", 0, -26, 0), m.point("plateforme", -8, 11, P), m.point("salle_corde", 0, -1.6, P + .1), m.point("palier", c, -c, 34), m.point("beffroi", -7.6, 0, CZ), m.point("guet", 8, -8, CZ)


def _ray(z):
    """Demi-côté de la flèche à la hauteur z."""
    for (a, za), (b, zb) in zip(CPROF, CPROF[1:]):
        if z <= zb:
            return lerp(a, b, (z - za) / (zb - za))
    return 0
