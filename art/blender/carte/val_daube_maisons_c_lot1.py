"""Lot 1 : le boulanger (four bâti sur la rue, toit qui descend en glissoire), la lavandière (galerie-séchoir au-dessus du lavoir),
le berger (longue bergerie basse sous un toit de lauzes, borie et parc de pierres sèches)."""
from val_daube_maisons_c_socle import CHAUME, LAUZE, TAU, TUILE, Matrix, Vector, cote, lerp, math, modele, plis


def tapis(m, x, y, a, b, cle="AccentB", bord="Cloth", rz=0):
    with m.a(x, y, .03, rz):
        m.bc(bord, 0, 0, .03, a, b, .06)
        m.bc(cle, 0, 0, .06, a - .7, b - .7, .07)


# ================================================================================================= 1. le boulanger
BX0, BX1, BY0, BY1 = -11, 6, -10, 9
B_PORTE, B_BAIE = (2, 7, .5, 9.2), (9, 15.4, 4, 9.2)


def _boulanger_def(m):
    m.deforme = plis(16, .5, 14, .25, 3, [(-6.5, -10)])


def toit_glisse(s, v):                                       # toit du fournil, du bas (x = 17) vers la grande maison
    return (lerp(17.2, 6.2, v), lerp(-5.6, 9.6, s), lerp(7.6, 18.6, v) - .55 * math.sin(math.pi * v))


@modele("maison_boulanger", "Maison du boulanger : pignon sur rue à épis de blé, étal sous un auvent rayé, four à pain bâti en saillie sur la rue, "
        "toit qui glisse jusqu'au fournil, haute cheminée. Carré de blé, bûcher. Intérieur dans maison_boulanger_interieur.",
        dict(Roof=(188, 104, 70), RoofB=(152, 82, 60), Wall=(236, 214, 170), Accent=(150, 70, 44), AccentB=(196, 84, 58), Fleur=(236, 196, 90)),
        "boulanger", True, 1, matieres=TUILE)
def boulanger(m):
    _boulanger_def(m)
    x0, x1, y0, y1, H1, H2, ZF, XF = BX0, BX1, BY0, BY1, 13, 19.5, 36, -2.5
    m.socle(x0, x1, y0, y1, sauf="E")
    m.socle(6, 15.5, -4, 8, sauf="O")
    # rez-de-chaussée de pierre
    with cote(m, "S", x0, x1, y0, y1) as L:
        m.mur("Stone", 0, L, 0, H1, 1.2, [B_PORTE, B_BAIE], "WallB")
        m.soubassement(0, L, 2.2, sauf=[B_PORTE[:2]])
        m.porte_c(*B_PORTE, 1.2, style="jour", linteau="bois", plein=False)
        m.fenetre(*B_BAIE, 1.2, volets=None, carreaux=(4, 2))
        a, b = B_BAIE[:2]
        m.poutre("Wood", (a - .8, .05, 9.6), (b + .8, .05, 9.6), .8, .9, g=.03)
        m.bc("WoodB", (a + b) / 2, -.95, 3.55, b - a + 1.2, 2.1, .28, g=.02)     # étal
        for x in (a, (a + b) / 2, b):
            m.poutre("Wood", (x, -.1, 1.6), (x, -1.7, 3.4), .3)
        m.boite(a - .6, b + .6, -2, 0, 3.4, 3.7)
        for i in range(7):                                                       # auvent rayé
            p, q = lerp(a - 1, b + 1, i / 7), lerp(a - 1, b + 1, (i + 1) / 7)
            cle = "Cloth" if i % 2 else "AccentB"
            m.hexa(cle, [(p, -3.6, 9.05), (q, -3.6, 9.05), (q, -.1, 11.1), (p, -.1, 11.1)], [(p, -3.6, 9.2), (q, -3.6, 9.2), (q, -.1, 11.25), (p, -.1, 11.25)])
            m.ajoute(cle, [(p, -3.6, 9.1), (q, -3.6, 9.1), ((p + q) / 2, -3.62, 8.35), (p, -3.5, 9.1), (q, -3.5, 9.1), ((p + q) / 2, -3.52, 8.35)],
                     [(0, 1, 2), (5, 4, 3), (1, 0, 3, 4), (0, 2, 5, 3), (2, 1, 4, 5)])
        for x in (a - .7, b + .7):
            m.poutre("Trim", (x, 0, 7.4), (x, -3.4, 9.1), .12)
        z = 3.7
        for i, x in enumerate((a + .1, a + 1.3, a + 2.5)):
            m.miche(x, -1 + .15 * (i % 2), z, .56)
        for i in range(3):
            m.miche(a + .75 + i * 1.1, -.9, z + .36, .5)
        with m.a(a + 4.7, -.95, z):                                              # couronne et pains longs
            m.anneau("Pain", (0, -.1, .22), .62, .24, 12, 6)
        with m.a(b - .5, -1, z):
            m.anneau("Paille", (0, 0, .15), .62, .16, 9, 4), m.anneau("Paille", (0, 0, .42), .7, .15, 9, 4)
            for k in range(5):
                m.poutre("Pain", (-.45 + k * .2, .1, .1), (-.75 + k * .36, -.3 + .1 * k, 1.9), .27, fin=.6)
        c = m.enseigne(L - .4, 13.6, 3.4, 1.3)
        for s in (-1, 1):                                                        # miche dorée des deux côtés de l'enseigne
            with m.a(c[0] + s * .1, c[1], c[2], 90 * s):
                m.tour("Or", [(.95, 0), (.9, .14), (.02, .3)], 12, m=Matrix.Rotation(math.pi / 2, 4, "X"))
                for k in (-.45, 0, .45):
                    m.poutre("Accent", (k - .2, -.27, -.5), (k + .2, -.27, .5), .1, .12)
    with cote(m, "O", x0, x1, y0, y1) as L:
        fs = [(4, 7.4, 4.4, 8.6), (12.4, 15.8, 4.4, 8.6)]
        m.mur("Stone", 0, L, 0, H1, 1.2, fs, "WallB")
        for f in fs:
            m.fenetre(*f, 1.2)
        with m.a(0, 0, 0):
            m.lierre([(10, -.1, 0), (9.6, -.15, 4), (10.4, -.15, 8), (8.6, -.15, 12), (9.4, -.1, 15)], 16, 1.2)
    with cote(m, "N", x0, x1, y0, y1) as L:
        f = (6.6, 10, 4.6, 8.4)
        m.mur("Stone", 0, L, 0, H1, 1.2, [f], "WallB")
        m.fenetre(*f, 1.2, volets=None)
    with cote(m, "E", x0, x1, y0, y1) as L:                                      # arche vers le fournil
        m.mur("Stone", 0, L, 0, H1, 1.2, [(7.4, 13.4, .5, 9.6)], "WallB")
        m.fenetre(1.6, 4.4, 4.6, 8.4, 1.2, volets=None, applique=True, carreaux=(2, 2))
    for x, y in ((x0, y0), (x1, y0), (x0, y1)):
        m.chaine(x + (.45 if x < 0 else -.45), y + (.45 if y < 0 else -.45), 0, H1 - .8)
    # étage à pans de bois, avancé d'un stud sur la rue
    Y0 = y0 - 1.1
    m.bx("Wood", x0 - .3, Y0 - .1, H1 - 1, x1 - x0 + .6, .9, .9, g=.02)
    for i in range(8):
        x = lerp(x0 + .5, x1 - .5, i / 7)
        m.poutre("Wood", (x, y0 + .2, H1 - 1.4), (x, Y0 - .55, H1 - 1.4), .62, .8, g=.03, fin=.8)
    m.boite(x0, x1, Y0 - .4, y0, H1 - 1.8, H1)
    fe = [(2.6, 6, H1 + 1.7, H1 + 5.6), (11, 14.4, H1 + 1.7, H1 + 5.6)]
    with cote(m, "S", x0, x1, Y0, y1) as L:
        m.mur("Wall", 0, L, H1 - .1, H2, .9, fe, "WallB")
        m.pans(0, L, H1 - .1, H2, fe, "epi", pas=4.6)
        for f in fe:
            m.fenetre(*f, .9, fleurs=True)
        m.pignon("Wall", 0, L, H2, ZF - .2, .9, dedans="WallB")
        m.col_pignon(0, L, H2, ZF - .5, .9, 5)
        c = L / 2
        m.poutre("Wood", (2.9, -.1, H2 + 5.8), (L - 2.9, -.1, H2 + 5.8), .5, .75)
        for s in (-1, 1):                                                        # l'épi : brins et grains de bois
            m.poutre("Wood", (c + s * 5.2, -.1, H2 + .3), (c + s * 2.2, -.1, H2 + 5.4), .45, .55, haut=(0, -1, 0))
            m.poutre("Wood", (c + s * 2.0, -.1, H2), (c + s * 2.0, -.1, H2 + 5.5), .5, .6, haut=(1, 0, 0))
            for k in range(3):
                m.poutre("Wood", (c + s * .2, -.1, H2 + 6.4 + k * 1.9), (c + s * (2.5 - k * .75), -.1, H2 + 7.9 + k * 1.9), .42, .5, haut=(0, -1, 0))
        m.poutre("Wood", (c, -.1, H2 + 6), (c, -.1, ZF - 1), .5, .65, haut=(1, 0, 0))
        for i in range(3):                                                       # trappe à farine
            m.bx("Accent", c - 1.68 + i * 1.12, -.2, H2 + .5, 1.06, .2, 4.7)
        for z in (H2 + 1.4, H2 + 4.2):
            m.bx("Trim", c - 1.6, -.3, z, 2.9, .1, .24)
        m.poutre("Wood", (c, .5, ZF - 3.6), (c, -4.4, ZF - 3.6), .6, .7)          # potence et sac de farine
        m.poutre("Wood", (c, 0, ZF - 6.4), (c, -2.6, ZF - 3.8), .4)
        m.boite(c - .3, c + .3, -4.4, 0, ZF - 4, ZF - 3.2)
        m.roue((c, -3.9, ZF - 4.5), .5, "X", 4, .25, False, n=10)
        m.tube("Paille", [(c, -4.35, ZF - 4.5), (c + .04, -4.4, H2 + 6), (c, -4.4, H2 + 2.6)], .06, 4)
        with m.a(c, -4.4, H2 + .5):
            O_sac(m)
    with cote(m, "N", x0, x1, Y0, y1) as L:
        f = [(6.8, 10.2, H1 + 1.7, H1 + 5.4)]
        m.mur("Wall", 0, L, H1 - .1, H2, .9, f, "WallB")
        m.pans(0, L, H1 - .1, H2, f, "echarpe")
        m.fenetre(*f[0], .9)
        m.pignon("Wall", 0, L, H2, ZF - .2, .9, dedans="WallB")
        m.col_pignon(0, L, H2, ZF - .5, .9, 5)
        m.poutre("Wood", (2.9, -.1, H2 + 5.8), (L - 2.9, -.1, H2 + 5.8), .5, .75)
        m.poutre("Wood", (L / 2, -.1, H2 + .2), (L / 2, -.1, ZF - 1), .5, .7, haut=(1, 0, 0))
    for c in "EO":
        with cote(m, c, x0, x1, Y0, y1) as L:
            m.mur("Wall", 0, L, H1 - .1, H2, .9, [], "WallB")
            m.pans(0, L, H1 - .1, H2, [], "echarpe", pas=6)
    with m.a(0, 0, 0, 90):
        for y in (-x1 + .45, -x0 - .45):
            m.poutre("Wood", (Y0 + .3, y, H2 + .35), (y1 - .3, y, H2 + .35), .9, 1.0)
        m.deux_pans(Y0, y1, -x1, -x0, H2, ZF, 1.7, 1.5, forme="ecaille", rang=2.4, larg=2.8)
    p = (ZF - H2) / 8.5
    for s in (-1, 1):
        m.col_pan(lambda u, v, s=s: (XF + s * (8.5 + 1.7) * (1 - v), lerp(Y0 - 1.5, y1 + 1.5, u), lerp(H2 - 1.7 * p, ZF, v)))
    # fournil : murs, toit en glissoire
    with cote(m, "E", 6, 15.5, -4, 8) as L:
        m.mur("Stone", 0, L, 0, 9, 1.1, [(5.4, 8.2, 4.2, 7.4)], "WallB")
        m.fenetre(5.4, 8.2, 4.2, 7.4, 1.1)
    with cote(m, "N", 6, 15.5, -4, 8) as L:
        m.mur("Stone", 0, L, 0, 9, 1, [], "WallB")
        m.pignon("Stone", 0, L, 9, 18.6, 1, xf=L, dedans="WallB")
        m.col_pignon(0, L, 9, 18.4, 1, 5, xf=L)
    with cote(m, "S", 6, 15.5, -4, 8) as L:
        m.mur("Stone", 0, L, 0, 9, 1, [], "WallB")
        m.pignon("Stone", 0, L, 9, 18.6, 1, xf=0, dedans="WallB")
        m.col_pignon(0, L, 9, 18.4, 1, 5, xf=0)
        m.poutre("Wood", (L + .9, -.4, 8.9), (.3, -.4, 18.2), .5, .7)
    m.couverture(toit_glisse, 3, 4, 2.5, 3.0, "ecaille")
    m.col_pan(toit_glisse, 2)
    # le four, bâti en rond sur la rue
    cx, cy, r = 11, -4, 4.3
    j = [m.u(.985, 1.02) for _ in range(20)]
    m.tour("Stone", [(r + .5, -3), (r + .45, .7), (r + .1, 1.0), (r, 3), (r - .05, 5.4), (r - .15, 7.6)], 20, cx, cy, module=lambda a, t, z: j[int(a / TAU * 20 + .5) % 20])
    for k in range(22):
        a, z = math.pi * (1 + m.u(.05, .95)), m.u(.9, 6.4)
        with m.a(cx + (r - .02) * math.cos(a), cy + (r - .02) * math.sin(a), z, math.degrees(a) + 90):
            m.pierre("Stone" if k % 4 else "StoneB", (0, 0, 0), (m.u(.9, 1.7), .42, m.u(.5, .95)))
    m.voute("StoneB", (cx - .6, cy - r, 2.3), 1.1, 1.15, 7, .7, -.55, .3)          # bouche de chauffe au bois
    m.bc("StoneB", cx - .6, cy - r - .25, 1.95, 3.9, 1.5, .4, g=.03)
    m.bc("Charbon", cx - .6, cy - r - .06, 2.75, 2.2, .3, 1.5)
    m.bc("Glow", cx - .6, cy - r - .2, 2.5, 1.5, .16, .65)
    for k in range(4):
        m.cyl("Wood", (cx - 1.4 + k * .5, cy - r - .85, 2.3), (cx - 1.2 + k * .42, cy - r + .2, 2.45), .15, n=5)
    cone = lambda s, v: (cx + lerp(5.5, .7, v) * math.cos(math.pi * (1 + s)), cy + lerp(5.5, .7, v) * math.sin(math.pi * (1 + s)), lerp(6.9, 13.2, v) - .5 * math.sin(math.pi * v))
    m.couverture(cone, 10, 2, 1.9, 2.1, "ecaille")
    m.col_pan(cone, 2, 5)
    for k in range(6):
        a = math.pi * (k + .5) / 6
        R = r * math.cos(math.pi / 12)
        m.col((cx, cy, 2.3), (2 * r * math.sin(math.pi / 12), 2 * R, 10.6), math.degrees(a) + 90)
    m.cheminee(11.2, -.6, 9, 32, 3.3, 3.1)
    m.lumiere(cx - .6, cy - r - 1.5, 3, 14, 1.0, (255, 160, 80))
    # rue et jardin
    m.dallage(x0 - .3, 6.8, -15.4, -10)
    m.dallage(6.8, 17, -14.4, -8.6, .2)
    m.sac(-2.6, -12.2, .25, .95), m.sac(-1.2, -11.7, .25, .85, "Pain")
    m.panier(1.8, -13.4, .25, "Pain", 1.2)
    m.tonneau(-10, -12.2, .25)
    m.pot(7.6, -11.6, .2, 1.1, "Fleur"), m.pot(16, -10.2, .2, .95, "AccentB")
    m.bac(-19, -13, -14.5, -3.5, .8, "pierre", "ble")
    m.bac(-19, -13, -1, 8, .8, "pierre", "simples", ("Fleur", "AccentB", "Cloth"), .7)
    m.muret([(-18.9, -15.6), (-18.9, 0)], 2.6), m.palissade([(-18.9, .6), (-18.9, 20.8), (18.9, 20.8), (18.9, 8.6)], 3), m.muret([(18.9, 8), (18.9, -8.5)], 2.6)
    with m.a(5.4, 9.3, 0, 0):                                                    # bûcher abrité
        m.buches(-9.5, 0, 9, 6, 2.4)
        m.versant((.6, 4.2, 6.5), (-10.6, 4.2, 6.5), (-10.6, -.4, 9.3), (.6, -.4, 9.3), 2.2, 2.7, forme="ecaille")
        m.col_pan(lambda s, v: (lerp(-10.6, .6, s), lerp(4.2, -.4, v), lerp(6.5, 9.3, v)))
        for x in (0, -10):
            m.poutre("Wood", (x, 3.5, -3), (x, 3.5, 6.8), .5), m.boite(x - .3, x + .3, 3.2, 3.8, 0, 6.6)
    m.table(12, 15, 6.4, 2.8, 0)
    for i in range(4):
        m.bol(9.8 + i * 1.5, 15 + .3 * (i % 2), 3.2, .6, "Paille")
        m.miche(9.8 + i * 1.5, 15 + .3 * (i % 2), 3.3, .5)
    m.bac(-18.4, -12, 14.4, 19.8, .8, "pierre", "choux", dens=.75)
    m.pas_japonais([(-6.4, -17, 1.4), (-6.8, -19.8, 1.25), (-3, 12.4, 1.2), (1, 14.2, 1.1), (5, 15, 1.2)])
    m.tonneau(17, 10.2), m.seau(15.2, 10)
    m.point("etal", 1.2, -14, .25), m.point("four", 10.4, -11, .2), m.point("ble", -12, -9, 0), m.point("enseigne", 5.6, -13, 12)


def O_sac(m):
    j = [m.u(.92, 1.08) for _ in range(9)]
    m.tour("Cloth", [(.5, -1.9), (.85, -1.6), (.95, -.8), (.75, 0), (.35, .4), (.5, .7)], 9, module=lambda a, t, h: j[int(a / TAU * 9 + .5) % 9])
    m.anneau("Paille", (0, 0, .42), .38, .07, 8, 4)


@modele("maison_boulanger_interieur", "Fournil et boutique : gueule du four, pétrin, râteliers à pains, comptoir ; à l'étage, la chambre sous les épis. À charger de près.",
        dict(AccentB=(196, 84, 58), Accent=(150, 70, 44)), "boulanger", True, 1)
def boulanger_int(m):
    _boulanger_def(m)
    tr = (-8.8, 4.6, 4.2, 7.8)
    m.bx("Sol", -9.8, -8.8, .5, 14.6, 16.6, .1)
    m.plafond(-9.8, 4.8, -8.8, 7.8, 13.6, 3.6, trou=tr)
    m.bx("Sol", -10.1, -10.2, 13.25, 15.2, 1.4, .35), m.boite(-10.1, 5.1, -10.2, -8.8, 12.6, 13.6)
    m.escalier((4.3, 6, .6), (-8.6, 6, 13.6), 3.4, rampe=(1,))
    m.garde_corps((-8.8, 4.1), (4.6, 4.1), 3.4, 13.6)
    # comptoir et râteliers
    with m.a(0, 0, .6):
        with m.a(1.6, -4.6, 0):
            m.bc("WoodB", 0, 0, 3.4, 6.2, 1.9, .3, g=.02), m.bc("Wood", 0, .2, 1.7, 5.8, 1.3, 3.2)
            for i in range(4):
                m.biseau("WoodB", (-2.1 + i * 1.4, -.52, 1.7), (1.15, .16, 2.4), .06)
            m.boite(-3.1, 3.1, -.95, .95, 0, 3.5)
            for i in range(4):
                m.miche(-2.4 + i * 1.15, .1, 3.55, .5)
            m.bol(2.3, 0, 3.55, .5, "Etain")
        with m.a(-9.8, 0, 0, 90):                                                # râtelier contre le mur ouest
            for z in (2.4, 4.4, 6.4, 8.2):
                m.bc("WoodB", 0, -.8, z, 7.6, 1.5, .18, g=.015)
                for i in range(6):
                    if z < 8 or i % 2:
                        m.miche(-3.1 + i * 1.22, -.8, z + .1, m.u(.46, .56))
            for x in (-3.8, 0, 3.8):
                m.poutre("Wood", (x, -.2, 0), (x, -.2, 9), .3), m.poutre("Wood", (x, -1.45, 0), (x, -1.45, 9), .3)
            m.boite(-4, 4, -1.6, 0, 0, 9)
        with m.a(-3.6, .6, 0, 90):                                               # pétrin de bois
            m.hexa("WoodB", [(-2.3, -.7, 1.5), (2.3, -.7, 1.5), (2.3, .7, 1.5), (-2.3, .7, 1.5)], [(-2.7, -1.2, 3), (2.7, -1.2, 3), (2.7, 1.2, 3), (-2.7, 1.2, 3)])
            m.hexa("Cloth", [(-2.4, -.95, 2.8), (2.4, -.95, 2.8), (2.4, .95, 2.8), (-2.4, .95, 2.8)], [(-1.7, -.6, 3.45), (1.8, -.5, 3.5), (1.6, .6, 3.4), (-1.9, .5, 3.5)])
            for s in (-1, 1):
                m.poutre("Wood", (s * 1.9, -1, 0), (s * 1.9, .9, 2.2), .3), m.poutre("Wood", (s * 1.9, 1, 0), (s * 1.9, -.9, 2.2), .3)
            m.boite(-2.7, 2.7, -1.2, 1.2, 0, 3.2)
        m.sac(3.8, -7.8, 0, 1.0), m.sac(2.1, -7.9, 0, .9)
        # fournil
        with m.a(11, .35, -.1, 180):                                             # gueule du four (vers +Y)
            m.bx("Stone", -3.3, -.9, 0, 6.6, 1.6, 2.9), m.boite(-3.3, 3.3, -.9, .7, 0, 8.4)
            m.bx("Stone", -3.3, -.5, 2.9, 2, 1.2, 3), m.bx("Stone", 1.3, -.5, 2.9, 2, 1.2, 3), m.bx("Stone", -3.3, -.5, 5.6, 6.6, 1.2, 2.8)
            m.bc("StoneB", 0, -.9, 3.0, 4.2, 1.5, .3)
            m.voute("StoneB", (0, 0, 3.6), 1.3, 1.5, 7, .85, -.85, -.3)
            m.bx("Charbon", -1.35, .25, 3, 2.7, .3, 2.7)
            m.feu(0, -.02, 3.15, .55)
        for k, (x, c) in enumerate(((7.4, "WoodB"), (7.9, "Wood"))):             # pelles à pain
            m.poutre(c, (x, 1.4 + k * .4, 0), (x - .3, .9 + k * .3, 8.6), .14)
            m.bc(c, x - .31, .9 + k * .3, 8.4, 1.1, .12, 1.7)
        m.buches(11.4, 4.6, 2.6, 3.6, 1.9, 0)
        m.caisse(8.4, 5.8, 0, (2.2, 1.8, 1.7), 8, "Pain")
        m.tonneau(7.5, 3.4, 0, .85, 2.3)
        tapis(m, -4.8, -6, 4, 2.4)
    m.lampe(-4.6, -4.4, 12.6), m.lampe(2, -1, 12.6), m.lampe(10.8, 3.6, 13, 1, 3), m.lampe(-2.5, -3, 33, 1.2, 9, 30, 1.8)
    m.pendus(-4, -2, 12.4, 6, "oignons")
    m.pendus(2, 1.4, 12.4, 4, "herbes")
    # la chambre
    with m.a(0, 0, 13.6):
        m.lit(-7.4, -4.6, 0, 180), m.coffre(-7.4, 1.2, 0)
        m.armoire(3.2, -2, 0, -90, 4.2, 6.6)
        m.table(-1.6, -8.6, 4.4, 2), m.tabouret(-1.6, -6.7), m.bougie(-2.8, -8.7, 3.2), m.bol(-.6, -8.6, 3.2)
        tapis(m, -2.6, -2.6, 5, 4)
    m.point("boulanger_comptoir", 1.6, -2.4, .6), m.point("boulanger_four", 11, 3.4, .6), m.point("etage", -2, 0, 13.6), m.point("lit", -4.4, -4.6, 13.6)


# ================================================================================================= 2. la lavandière
def toit_lav(s, v):                                          # versant de devant : long, cassé au-dessus de la galerie
    x = lerp(-13.4, 10.4, s)
    if v < .52:
        k = v / .52
        return (x, lerp(-11.4, -3.4, k), lerp(18.8, 23.0, k))
    k = (v - .52) / .48
    return (x, lerp(-3.4, 3.5, k), lerp(23.0, 34.2, k) - .35 * math.sin(math.pi * k))


@modele("maison_lavandiere", "Maison de la lavandière : lavoir de pierre sous une grande galerie-séchoir, escalier de bois au flanc (on monte jusqu'à la galerie), "
        "chaudron de cuivre sous appentis, draps au vent, lavande.",
        dict(Roof=(126, 138, 150), RoofB=(98, 110, 126), Wall=(244, 240, 228), Accent=(104, 126, 168), AccentB=(150, 168, 202), Cloth=(246, 242, 230),
             Lavande=((146, 118, 186), "Divers"), Lavande2=((172, 140, 204), "Divers"), Fleur=(172, 140, 204), _mousse=.12), "lavandière", matieres=LAUZE)
def lavandiere(m):
    x0, x1, y0, y1, H1, H2 = -12, 9, -3, 10, 11.6, 22.4
    m.deforme = plis(16, .45, 14, .22, 11, [(5.5, -3)])
    m.socle(x0, x1, y0, y1)
    po = (15, 20, .5, 9)
    with cote(m, "S", x0, x1, y0, y1) as L:
        m.mur("Stone", 0, L, 0, H1, 1.2, [po])
        m.soubassement(0, L, 2, sauf=[po[:2]])
        m.porte_c(*po, 1.2, style="jour", linteau="pierre", lanterne=-1)
        fe = [(3, 6.4, H1 + 3, H1 + 7), (13.4, 16.8, H1 + 3, H1 + 7)]
        pg = (8, 11.4, H1 + .4, H1 + 7.6)
        m.mur("Wall", 0, L, H1, H2, 1, fe)
        for f in fe:
            m.fenetre(*f)
        m.bx("Accent", pg[0], -.22, pg[2], 3.4, .24, 7.2), m.bx("Accent", pg[0] + .3, -.32, pg[2] + .6, 1.2, .14, 2.6), m.bx("Accent", pg[0] + 1.9, -.32, pg[2] + .6, 1.2, .14, 2.6)
        m.bx("Glass", pg[0] + .3, -.3, pg[2] + 3.8, 2.8, .1, 2.8), m.bx("Wood", pg[0] + 1.6, -.36, pg[2] + 3.8, .2, .1, 2.8), m.bx("Wood", pg[0] + .3, -.36, pg[2] + 5.1, 2.8, .1, .2)
        for x in (pg[0] - .3, pg[1] + .3):
            m.poutre("Wood", (x, -.1, pg[2]), (x, -.1, pg[3] + .3), .5, .6, haut=(1, 0, 0))
        m.poutre("Wood", (pg[0] - .7, -.1, pg[3] + .3), (pg[1] + .7, -.1, pg[3] + .3), .55, .6)
    for c, fb, fh in (("E", [], [(8.4, 11.4, H1 + 3, H1 + 7)]), ("N", [(4, 7, 4.2, 8), (13, 16.4, 4.2, 8)], [(3.4, 6.8, H1 + 3, H1 + 7), (13.4, 16.8, H1 + 3, H1 + 7)]),
                      ("O", [], [(4.8, 8.2, H1 + 3, H1 + 7)])):
        with cote(m, c, x0, x1, y0, y1) as L:
            m.mur("Stone", 0, L, 0, H1, 1.2, fb)
            m.mur("Wall", 0, L, H1, H2, 1, fh)
            m.soubassement(0, L, 1.9)
            m.poutre("Wood", (-.1, -.05, H1), (L + .1, -.05, H1), .5, .8, g=.03)
            for f in fb + fh:
                m.fenetre(*f, 1.2 if f[2] < 10 else 1, fleurs=c == "N" and f[2] > 10)
            if c != "N":
                m.pignon("Wall", 0, L, H2, 34)
                m.col_pignon(0, L, H2, 33.8, 1, 4)
                m.pans(1.2, L - 1.2, H2 + .1, H2 + 4.4, [], "croix", bords=False, bas=True, haut=True)
                m.poutre("Wood", (L / 2, -.1, H2 + 4.4), (L / 2, -.1, 33), .5, .7, haut=(1, 0, 0))
    for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1)):
        m.chaine(x + (.45 if x < 0 else -.45), y + (.45 if y < 0 else -.45), 0, H1 - .5)
    # toit d'écailles d'ardoise claire
    m.couverture(toit_lav, 4, 6, 2.3, 2.6, "ecaille")
    m.col_pan(lambda s, v: toit_lav(s, .52 * v)), m.col_pan(lambda s, v: toit_lav(s, .52 + .48 * v))
    arr = lambda s, v: (lerp(10.4, -13.4, s), lerp(11.8, 3.5, v), lerp(19.6, 34.2, v) - .3 * math.sin(math.pi * v))
    m.couverture(arr, 4, 4, 2.3, 2.6, "ecaille")
    m.col_pan(arr)
    m.faitage((-13.5, 3.5, 35), (10.5, 3.5, 35), pente=1.5)
    for x in (-13.2, 10.2):
        m.rive((x, 11.8, 19.8), (x, 3.5, 34.7), 1.0), m.rive((x, -3.4, 23.2), (x, 3.5, 34.7), 1.0), m.rive((x, -11.4, 18.9), (x, -3.2, 23.3), .4)
    m.cheminee(-8, 6.8, 24, 39.5, 3.2, 3)
    # galerie-séchoir
    zg = 12
    m.dallage(x0 - .3, x1 + .3, -10.8, -3, .3)
    for x in (-11.6, -4.6, 2.2, 8.7):
        m.poutre("Wood", (x, -9.8, .2), (x, -9.8, 18.9), .8, g=.04), m.biseau("StoneB", (x, -9.8, .6), (1.5, 1.5, 1.0), .15)
        m.boite(x - .45, x + .45, -10.25, -9.35, 0, 19)
        for s in (-1, 1):
            if -11.7 < x + s * 2 < 9:
                m.poutre("Wood", (x, -9.8, zg - 4), (x + s * 2.4, -9.8, zg - .9), .42), m.poutre("Wood", (x, -9.8, 16), (x + s * 2.1, -9.8, 18.6), .36)
        m.poutre("Wood", (x, -10.4, zg - .9), (x, -2.8, zg - .9), .55, .7), m.poutre("Wood", (x, -10.6, 18.9), (x, -3, 22.6), .45, .55)
    m.poutre("Wood", (x0 - .6, -9.8, zg - .8), (13.4, -9.8, zg - .8), .7, .9, g=.03), m.poutre("Wood", (x0 - .9, -9.8, 19), (x1 + .9, -9.8, 19), .7, .8, g=.03)
    for i in range(6):
        m.bx("WoodB", x0 - .5, -10.4 + i * 1.23, zg - .35 + m.u(-.03, .03), 25.4, 1.19, .32)
    m.boite(x0 - .5, 13.4, -10.5, -3, zg - .9, zg)
    m.bx("WoodB", 9.1, -3, zg - .35, 4.2, .9, .32)
    for a, b in (((-12.3, -10.2), (13.2, -10.2)), ((-12.3, -10.2), (-12.3, -3.2)), ((13.2, -10.2), (13.2, -2.6))):
        m.garde_corps(a, b, 3.4, zg, croix=True)
    # draps sur la galerie
    m.tube("Paille", [(-11.6, -8, 18.3), (-6, -8, 17.8), (0, -8, 17.8), (8.6, -8, 18.3)], .05, 3)
    for a, b, h, c in ((-10.8, -7.8, 4.4, "Cloth"), (-7.4, -5.2, 3.4, "AccentB"), (1.2, 4.4, 4.6, "Cloth"), (4.9, 6.4, 2.8, "Lavande2")):
        m.drap((a, -8), (b, -8), 17.8, h, c)
    m.drap((-3.6, -10.85), (-.6, -10.85), zg + 3.6, 5.2, "Cloth"), m.drap((9.4, -10.85), (11.2, -10.85), zg + 3.6, 3.6, "AccentB")
    # escalier au flanc
    m.escalier((11.2, 9.4, .2), (11.2, -2.6, zg), 3.8, 12, (-1, 1))
    m.dallage(9.2, 13.4, 9.4, 12.4, .25)
    m.poutre("Wood", (13.1, -9.8, -3), (13.1, -9.8, zg), .7, g=.03), m.boite(12.7, 13.5, -10.2, -9.4, 0, zg)
    m.poutre("Wood", (13.1, -2.8, -3), (13.1, -2.8, zg), .6, g=.03), m.boite(12.8, 13.4, -3.1, -2.5, 0, zg)
    # le lavoir
    a0, a1, b0, b1, hb = -11, 1, -9, -4, 2.5
    for x, y, dx, dy in ((a0, b0, a1 - a0, .9), (a0, b1 - .9, a1 - a0, .9), (a0, b0 + .9, .9, b1 - b0 - 1.8), (a1 - .9, b0 + .9, .9, b1 - b0 - 1.8)):
        m.bx("Stone", x, y, -.5, dx, dy, hb + .3), m.boite(x, x + dx, y, y + dy, 0, hb)
        n = max(1, round(max(dx, dy) / 2.4))
        for i in range(n):
            q = (x + (i + .5) * dx / n, y + dy / 2) if dx > dy else (x + dx / 2, y + (i + .5) * dy / n)
            m.biseau("StoneB", (*q, hb), ((dx / n - .06) if dx > dy else 1.15, 1.15 if dx > dy else dy / n - .06, .42), .08)
    m.boite(a0, a1, b0, b1, 0, .8), m.bx("Stone", a0 + .5, b0 + .5, 0, a1 - a0 - 1, b1 - b0 - 1, .8)
    m.eau(a0 + .7, a1 - .7, b0 + .7, b1 - .7, 2.05, 8)
    for i in range(3):                                                           # pierres à battre, inclinées
        x = -8.8 + i * 3.4
        m.hexa("StoneB", [(x - 1.2, b0 - 1.1, 1.0), (x + 1.2, b0 - 1.1, 1.0), (x + 1.2, b0 + .5, 2.4), (x - 1.2, b0 + .5, 2.4)], [(x - 1.2, b0 - 1.2, 1.35), (x + 1.2, b0 - 1.2, 1.35), (x + 1.2, b0 + .5, 2.85), (x - 1.2, b0 + .5, 2.85)])
        m.bx("Stone", x - .9, b0 - .9, 0, 1.8, .9, 1.2), m.boite(x - 1.2, x + 1.2, b0 - 1.1, b0, 0, 1.8)
    m.drap((-6.6, -9.75), (-4.4, -9.75), 1.9, 1.5, "Cloth", 5, .1), m.bc("WoodB", -2.2, -9.6, 2.3, .8, 1.3, .16, 12)
    with cote(m, "S", x0, x1, y0, y1):                                           # fontaine
        m.biseau("StoneB", (6.5, -.3, 5.2), (2.4, .8, 2.6), .2)
        m.tube("Trim", [(6.5, -.6, 5.2), (6.5, -1.5, 5.3), (6.5, -1.75, 5.0)], .2, 6)
        m.tube("Eau", [(6.5, -1.75, 5.1), (6.5, -1.95, 3.8), (6.5, -2.02, 2.0)], lambda t: .17 + .06 * t, 6)
    # rigole vers la rue
    for x in (-15.6, -13.4):
        m.bx("Stone", x - .4, -21.5, -3, .8, 15.4, 3.45, g=.03), m.boite(x - .4, x + .4, -21.5, -6.1, -1, .45)
    m.bx("Stone", -15.3, -21.5, -3, 1.6, 15.4, 3.05), m.boite(-15.3, -13.7, -21.5, -6.1, -1, .05)
    m.eau(-15.25, -13.75, -21.4, -6.2, .26, 6)
    m.bx("Stone", -15.6, -7.2, -.5, 4.8, 1.1, 2.3, g=.03), m.boite(-15.6, -10.8, -7.2, -6.1, 0, 1.8)
    # chaudron sous appentis
    with m.a(-15.1, 3.4):
        for x, y in ((-3, -4), (-3, 4)):
            m.poutre("Wood", (x, y, -3), (x, y, 8.4), .6, g=.04), m.boite(x - .3, x + .3, y - .3, y + .3, 0, 8.4)
        m.poutre("Wood", (-3, -4.8, 8.4), (-3, 4.8, 8.4), .6, .7)
        ap = lambda s, v: (lerp(-4.2, 3.4, v), lerp(5.4, -5.4, s), lerp(7.9, 11.4, v))
        m.couverture(ap, 2, 1, 2.3, 2.6, "ecaille"), m.col_pan(ap)
        m.tour("Stone", [(2.1, -3), (2.1, .4), (1.95, 1.9), (1.5, 1.95), (1.5, .8)], 12, module=lambda a, t, z: 1 + .05 * math.sin(a * 5)), m.boite(-1.9, 1.9, -1.9, 1.9, 0, 3.9)
        m.bc("Charbon", 0, -2, .9, 1.4, .4, 1.1), m.bc("Glow", 0, -2.12, .7, 1.0, .3, .5)
        m.tour("Cuivre", [(.8, 1.5), (1.7, 2.2), (1.85, 3.2), (1.7, 3.9), (1.95, 4.05), (1.8, 4.1), (1.6, 3.7)], 14)
        m.tour("Cloth", [(1.62, 3.72), (1.1, 3.95), (.5, 3.85), (.02, 4.05)], 9, bouchons=False)
        m.poutre("WoodB", (1.0, .5, 3.6), (2.2, 1.2, 7.2), .18)
        m.buches(-1.2, 4.0, 3.4, 2.2, 1.6), m.lumiere(0, -3, 1.4, 12, .9, (255, 160, 80))
    # pré aux draps et lavande
    for y, l in ((-14.2, ((-10.4, -6.6, 4.2, "Cloth"), (-6, -3.6, 3.6, "Lavande2"), (-3, 1, 4.4, "Cloth"))), (-18, ((-9.6, -7, 3.4, "AccentB"), (-6.2, -1.8, 4.3, "Cloth")))):
        for x in (-11.6, 1.8):
            m.poutre("Wood", (x, y, -3), (x + m.u(-.2, .2), y, 7.4), .36, g=.03), m.poutre("Wood", (x, y - .8, 6.9), (x, y + .8, 6.9), .22), m.boite(x - .25, x + .25, y - .25, y + .25, 0, 7.2)
        m.tube("Paille", [(-11.6, y, 6.9), (-5, y, 6.3), (1.8, y, 6.9)], .05, 3)
        for a, b, h, c in l:
            m.drap((a, y), (b, y), 6.35, h, c)
    m.panier(2.8, -15.6, 0, None, 1.7)
    m.tour("Cloth", [(1.0, 1.0), (1.05, 1.5), (.6, 1.9), (.02, 2.0)], 8, 2.8, -15.6, bouchons=False)
    m.bac(9.6, 19, -21, -17.8, .7, "pierre", "lavande", ("Lavande", "Lavande2"), .8), m.bac(9.6, 19, -15.6, -12.4, .7, "pierre", "lavande", ("Lavande", "Lavande2"), .8)
    m.pas_japonais([(5.4, -12.6, 1.3), (6, -15.4, 1.2), (5.5, -18.2, 1.3), (6.1, -20.8, 1.1)])
    m.palissade([(18.9, -21.6), (18.9, 14)], 3, "Accent", "piquets")
    m.muret([(-18.9, -5.5), (-18.9, 20.8), (18.9, 20.8), (18.9, 14.4)], 2.4)
    m.bac(-17.5, -7, 14.4, 18.9, .8, "pierre", "choux", dens=.75), m.bac(-5, 6, 14.4, 18.9, .8, "pierre", "simples", ("Lavande", "Cloth", "AccentB"), .75)
    m.tonneau(-10.4, 11.6), m.tonneau(-8, 11.8, 0, .85, 2.2), m.banc(1, 11.6, 5), m.pot(15.4, 12.6, 0, 1.2, "Lavande2"), m.pot(8.2, -10, .3, 1.0, "Lavande")
    m.point("lavoir", -5.4, -12, .3), m.point("galerie", -1.8, -6, zg), m.point("chaudron", -16, -1.6, 0), m.point("draps", -4, -16, 0)


# ================================================================================================= 3. le berger
def toison(m, x, y, z, rz=0, e=1.0, cle="Cloth"):
    """Toison jetée à cheval sur un mur ou une perche : volume bouclé et irrégulier."""
    with m.a(x, y, z, rz, e=e):
        n, k = 9, 7
        P, h = [], [m.u(0, 6) for _ in range(3)]
        for c in (1, 0):
            for j in range(k + 1):
                t = 2 * j / k - 1
                yy, zz = .95 * math.sin(t * 1.45), .25 - 1.75 * max(0, abs(t) - .38) / .62 - .1 * t * t
                for i in range(n + 1):
                    s = 2 * i / n - 1
                    b = c * (.3 + .1 * math.sin(i * 2.4 + j * 1.9 + h[0]))
                    w = 1.5 * (1 + .18 * math.sin(j * 1.7 + h[1])) * (1 - .25 * abs(t) ** 3)
                    P.append((s * w, yy * (1 + b * .5), zz + b * (1 - abs(t) * .6) - (.25 * abs(s) ** 3)))
        w, M = n + 1, (n + 1) * (k + 1)
        F = [(j * w + i, j * w + i + 1, j * w + w + i + 1, j * w + w + i) for j in range(k) for i in range(n)]
        F += [tuple(M + q for q in f[::-1]) for f in F]
        B = [i for i in range(n)] + [n + j * w for j in range(k)] + [k * w + i for i in range(n, 0, -1)] + [j * w for j in range(k, 0, -1)]
        F += [(B[(i + 1) % len(B)], b, M + b, M + B[(i + 1) % len(B)]) for i, b in enumerate(B)]
        m.ajoute(cle, P, F)


def croupe_b(s, v):                                          # croupe ouest, qui descend plus bas que le reste
    q = 7.6 * min(1, (1 - v) / .78)
    return (lerp(-18.6, -6.5, v), 8.5 + q * (1 - 2 * s), lerp(5.6, 21.4, v) - .3 * math.sin(math.pi * v))


@modele("maison_berger", "Maison du berger : longue bergerie basse sous un toit de lauzes qui descend presque à terre, borie à fromages, parc de pierres sèches, toisons, sonnailles.",
        dict(Roof=(186, 172, 142), RoofB=(150, 138, 114), Accent=(116, 104, 72), AccentB=(150, 92, 62), Cloth=(236, 226, 204), Fleur=(222, 190, 96), Stone=(172, 162, 144),
             _mousse=.02), "berger", matieres=LAUZE)
def berger(m):
    x0, x1, y0, y1, H, ZF = -4, 15, 3, 14, 10.4, 21.4
    m.deforme = plis(11, .6, 16, .28, 21, [(2.5, 3)])
    m.socle(x0, x1, y0, y1)
    po, fs = (4, 9, .5, 9), [(11.6, 14.4, 4.2, 7.2)]
    with cote(m, "S", x0, x1, y0, y1) as L:
        m.mur("Stone", 0, L, 0, H, 1.3, [po] + fs)
        m.soubassement(0, L, 2.4, sauf=[po[:2]])
        m.porte_c(*po, 1.3, style="croix", linteau="bois")
        for f in fs:
            m.fenetre(*f, 1.3, carreaux=(2, 2))
        m.banc(13.6, -1.5, 5)
        m.poutre("WoodB", (3.1, -.9, 0), (2.7, -.25, 7.4), .17), m.anneau("WoodB", (2.35, -.2, 7.4), .38, .09, 9, 4, "Y", -.4, 3.6)       # houlette
        m.poutre("Wood", (15.4, -.5, 8.9), (18.8, -.5, 8.9), .22)                          # sonnailles
        for i in range(5):
            x, e = 15.7 + i * .7, .8 + .12 * (i % 3)
            m.poutre("Cuir", (x, -.5, 8.8), (x, -.5, 8.3), .08), m.tour("Cuivre", [(.34 * e, -1.0 * e), (.27 * e, -.5 * e), (.12 * e, 0)], 8, x, -.5, 8.35)
    with cote(m, "N", x0, x1, y0, y1) as L:
        m.mur("Stone", 0, L, 0, H, 1.3, [(7, 9.6, 4.6, 7.2)]), m.soubassement(0, L, 2.2), m.fenetre(7, 9.6, 4.6, 7.2, 1.3, carreaux=(2, 2))
        m.buches(11, -2.3, 7, 4)
    with cote(m, "E", x0, x1, y0, y1) as L:
        m.mur("Stone", 0, L, 0, H, 1.3), m.pignon("Stone", 0, L, H, ZF - .2, 1.3), m.col_pignon(0, L, H, ZF - .4, 1.3, 4), m.soubassement(0, L, 2.2)
        for i in range(16):
            z = m.u(H, ZF - 3)
            q = (ZF - z) / (ZF - H) * 5
            m.pierre("Stone", (5.5 + m.u(-q, q), 0, z), (m.u(1.2, 2.2), .5, m.u(.6, 1)))
    with cote(m, "O", x0, x1, y0, y1) as L:
        m.mur("Stone", 0, L, 0, H, 1.3), m.pignon("Stone", 0, L, H, ZF - .3, 1.3), m.col_pignon(0, L, H, ZF - .5, 1.3, 4)
    # grande cheminée au pignon, en ressauts
    for z0, z1, w, d in ((-3, 6.5, 6.6, 3.2), (6.5, 12, 5.0, 2.7), (12, 15, 3.9, 2.4)):
        m.bx("Stone", 15 - .2, 8.5 - w / 2, z0, d, w, z1 - z0, g=.05), m.boite(14.8, 14.8 + d, 8.5 - w / 2, 8.5 + w / 2, max(z0, -3), z1)
        z = max(z0, -1.4)
        while z < z1 - .4:
            for k in range(3):
                m.pierre("Stone", (14.8 + d, 8.5 + (k - 1 + m.u(-.2, .2)) * w / 3, z + .7), (.5, w / 3 * m.u(.8, 1), 1.2), g=.07)
            z += 1.3
        m.hexa("StoneB", [(14.8, 8.5 - w / 2 - .15, z1), (15 + d, 8.5 - w / 2 - .15, z1), (15 + d, 8.5 + w / 2 + .15, z1), (14.8, 8.5 + w / 2 + .15, z1)],
               [(14.8, 8.5 - w / 2 + .6, z1 + .9), (14.8 + d - .5, 8.5 - w / 2 + .6, z1 + .5), (14.8 + d - .5, 8.5 + w / 2 - .6, z1 + .5), (14.8, 8.5 + w / 2 - .6, z1 + .9)])
    m.cheminee(16, 8.5, 15, 26.5, 2.8, 2.6, 1)
    # bergerie ouverte
    m.bx("Stone", -17.6, 3, -3, 13.6, 11, 3.15), m.boite(-17.6, -4, 3, 14, -3, .15), m.bx("Paille", -16.4, 3.4, .1, 12.3, 9.6, .16)
    with cote(m, "N", -17.6, -4, 3, 14) as L:
        m.mur("Stone", 0, L, 0, 8.4, 1.3), m.soubassement(0, L, 2.2)
    with cote(m, "O", -17.6, -4, 3, 14) as L:
        m.mur("Stone", 0, L, 0, 6.9, 1.3), m.soubassement(0, L, 2.2)
        m.pignon("Stone", 0, L, 6.8, 9.3, 1.2, coupe=9.0)
    for x in (-16.9, -10.6, -4.6):
        m.poutre("Wood", (x, 3.4, -.5), (x + m.u(-.15, .15), 3.4, 8.6), .85, g=.07), m.biseau("StoneB", (x, 3.4, .3), (1.5, 1.4, .8), .15), m.boite(x - .45, x + .45, 2.95, 3.85, 0, 8.6)
        for s in (-1, 1):
            if -17 < x + s < -4.5:
                m.poutre("Wood", (x, 3.4, 5.8), (x + s * 2.2, 3.4, 8.2), .45)
    m.poutre("Wood", (-17.8, 3.4, 8.7), (-3.6, 3.4, 8.7), .8, .9, g=.05)
    for x in (-13.6, -7.4):
        m.poutre("Wood", (x, 3.4, 8.9), (x, 13.4, 8.9), .6, .8, g=.05)
    av = lambda s, v: (lerp(lerp(-16.8, -6.5, v), 16.6, s), lerp(.9, 8.5, v), lerp(8.4, ZF, v) - .3 * math.sin(math.pi * v))
    ar = lambda s, v: (lerp(16.6, lerp(-16.8, -6.5, v), s), lerp(16.1, 8.5, v), lerp(8.4, ZF, v) - .3 * math.sin(math.pi * v))
    for f in (av, ar):
        m.couverture(f, 6, 4, 1.9, 2.6, "lauze", ep=.42)
        m.col_pan(lambda s, v, f=f: (lerp(4.4, 16.6, s), *f(0, v)[1:]))
    for k in range(4):                                                           # coins triangulaires des deux grands versants
        v0, v1 = k / 4, (k + 1) / 4
        a, b = lerp(-16.8, -6.5, (v0 + v1) / 2), 4.4
        for f, s in ((av, -1), (ar, 1)):
            y_, z_ = [8.5 + s * lerp(7.6, 0, v) for v in (v0, v1)], [lerp(8.4, ZF, v) + .4 for v in (v0, v1)]
            m.col_rampe(((a + b) / 2, y_[0], z_[0]), ((a + b) / 2, y_[1], z_[1]), b - a, .9)
    m.couverture(croupe_b, 3, 5, 1.9, 2.6, "lauze", ep=.42), m.col_pan(croupe_b, 5)
    m.poutre("RoofB", (-6.8, 8.5, ZF + .15), (16.5, 8.5, ZF + .15), 1.7, 1.0, n=8)
    for i in range(15):                                                          # faîtage de grosses pierres plates
        m.pierre("RoofB", (-6.3 + i * 1.6, 8.5, ZF + .75), (1.75, 2.1, .7), m.u(-6, 6), g=.08)
    for s in (-1, 1):
        for i in range(8):
            v = (i + .5) / 8
            m.pierre("RoofB", (lerp(-16.8, -6.5, v), 8.5 + s * lerp(7.6, 0, v), lerp(8.4, ZF, v) + .75), (1.9, 1.5, .55), -36 * s, g=.09)
    # râtelier et auge
    with m.a(-10.8, 11.6, .2):
        for z, y in ((1.8, -.2), (4.2, -1.3)):
            m.poutre("Wood", (-4.5, y, z), (4.5, y, z), .26)
        for i in range(10):
            m.poutre("WoodB", (-4.3 + i * .95, -.2, 1.8), (-4.3 + i * .95, -1.3, 4.2), .14)
        m.touffe("Paille", (0, -.4, 2.8), 1.1, 14, 1.3, .5), m.touffe("Paille", (-2.8, -.4, 2.8), 1.0, 14, 1.3, .5), m.touffe("Paille", (2.8, -.4, 2.8), 1.0, 14, 1.3, .5)
        m.boite(-4.5, 4.5, -1.3, .8, 0, 4.2)
    # parc
    m.muret([(-18.9, 2.2), (-18.9, -17.6), (-13.4, -17.6)], 3.0), m.muret([(-7.6, -17.6), (-4.2, -17.6), (-4.2, 1.6)], 3.0)
    for x in (-13.2, -7.8):
        m.poutre("Wood", (x, -17.6, -3), (x, -17.6, 4.4), .6, g=.05), m.boite(x - .3, x + .3, -17.9, -17.3, 0, 4.3)
    with m.a(-7.9, -17.2, 0, 72):                                                # claie ouverte
        for z in (.6, 1.6, 2.6, 3.5):
            m.poutre("WoodB", (0, 0, z), (5, 0, z + .08), .16, .3, g=.03)
        for x in (.1, 2.5, 4.9):
            m.poutre("WoodB", (x, 0, .2), (x, 0, 3.9), .24)
        m.poutre("WoodB", (.2, .1, .5), (4.8, .1, 3.5), .16), m.boite(0, 5, -.2, .2, .2, 3.8)
    m.hexa("WoodB", [(-17.5, -10.6, .3), (-16.3, -10.6, .3), (-16.3, -5.4, .3), (-17.5, -5.4, .3)], [(-17.9, -10.9, 1.5), (-15.9, -10.9, 1.5), (-15.9, -5.1, 1.5), (-17.9, -5.1, 1.5)])
    m.bx("Eau", -17.6, -10.6, 1.45, 1.4, 5.2, .1), m.boite(-17.9, -15.9, -10.9, -5.1, 0, 1.6)
    for y in (-9.6, -6.4):
        m.bc("Stone", -16.9, y, .1, 1.8, .8, .9, g=.05)
    for x, y, z, rz, c in ((-16.4, -17.6, 3.35, 0, "Cloth"), (-4.2, -12.6, 3.35, 90, "Cloth"), (-4.2, -8.6, 3.35, 88, "Paille"), (-18.8, -3, 3.35, 90, "Cloth")):
        toison(m, x, y, z, rz, .95 if x < -18 else 1.15, c)
    # borie à fromages
    with m.a(12.4, -12.6, 0, -24):
        P, n = [], 10
        for i in range(n):
            t = i / n
            r = 5.2 * (1 - t ** 2.1) ** .62 if i else 5.2
            z = -3 if i == 0 else 12.4 * t
            P += [(r + .14, z), (r + .02, 12.4 * (i + 1) / n - .1)]
        g = [m.u(.965, 1.035) for _ in range(22)]
        m.tour("Stone", P, 22, module=lambda a, t, z: g[int(a / TAU * 22 + .5) % 22] * (1 + .012 * math.sin(a * 7 + z * 2)))
        m.tour("StoneB", [(1.35, 0), (1.2, .5), (.5, .75), (.55, 1.3), (.1, 1.7)], 9, 0, 0, 12.1)
        for k in range(95):
            a, z = m.u(0, TAU), m.u(-.6, 11)
            t = max(0, z) / 12.4
            r = 5.2 * (1 - t ** 2.1) ** .62
            if abs((a - 1.5 * math.pi + math.pi) % TAU - math.pi) < .42 and z < 6.6:
                continue
            with m.a(r * math.cos(a), r * math.sin(a), z, math.degrees(a) + 90):
                m.pierre("Stone" if k % 5 else "StoneB", (0, 0, 0), (m.u(1.0, 2.0), .6, m.u(.5, .95)), g=.07)
        for s in (-1, 1):
            for i in range(4):
                m.bc("StoneB", s * 2.25, -5.0, .2 + i * 1.5, 1.2 + .2 * (i % 2), 2.6, 1.46, g=.05)
        m.bc("StoneB", 0, -5.0, 6.0, 6.4, 2.8, 1.0, g=.06), m.bx("Charbon", -1.8, -4.9, -1, 3.6, .4, 6.6)
        for z in (1.7, 3.4):
            m.bc("WoodB", 0, -5.35, z, 3.4, .9, .18)
            for i in range(3):
                m.tour("Pain", [(.42, 0), (.46, .12), (.46, .42), (.4, .52)], 9, -1.05 + i * 1.05, -5.35, z + .1)
        m.boite(-2.9, 2.9, -6.3, -3.6, -1, 6.5)
        for i in range(4):
            for z0, z1, r in ((-3, 6.2, 4.95), (6.2, 9.4, 4.1), (9.4, 12.6, 2.6)):
                m.col((0, 0, (z0 + z1) / 2), (2 * r * .42, 2 * r * .93, z1 - z0), 45 * i)
    # devant de porte et potager
    m.dallage(-1, 8, -1.8, 3, .3)
    m.pas_japonais([(2.4, -4, 1.4), (1.8, -7, 1.3), (2.5, -10, 1.4), (1.9, -13, 1.25), (2.4, -16.4, 1.4), (2, -19.8, 1.3)])
    m.bac(8.5, 18.6, -4.6, -.6, .8, "pierre", "poireaux", dens=.85), m.sac(13.2, -.0, 0, 1.0, "Cloth"), m.sac(6.9, 1.0, .3, .9, "Cloth")
    m.muret([(18.9, -6), (18.9, 20), (-18.9, 20), (-18.9, 15)], 2.6)
    m.tonneau(-2.4, 1.2, .3)
    with m.a(-10, 17.4):                                                         # peau tendue sur un cadre
        for a, b in (((-2.2, 0, -3), (-1.9, 0, 6)), ((2.2, 0, -3), (1.9, 0, 6)), ((-2.6, 0, 5.4), (2.6, 0, 5.4)), ((-2.6, 0, 1), (2.6, 0, 1))):
            m.poutre("Wood", a, b, .3)
        m.drap((-1.6, 0), (1.6, 0), 5, 3.6, "Cuir", 6, .12), m.boite(-2.4, 2.4, -.25, .25, 0, 5.8)
    m.bac(-1, 14, 16.4, 19, .8, "pierre", "choux", dens=.75)
    m.point("parc", -11, -8, 0), m.point("borie", 9.6, -19, 0), m.point("banc", 9.6, 0, 0), m.point("bergerie", -10.6, 7, .3)
