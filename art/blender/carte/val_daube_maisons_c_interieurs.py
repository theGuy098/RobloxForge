"""Intérieurs meublés de la série C : le fournil et la boutique du boulanger, l'atelier du charron.
Chaque intérieur est un GLB à part, à la même origine que la maison, à montrer de près."""
from val_daube_maisons_c_lot1 import BX0, BX1, BY0, BY1, B_BAIE, _boulanger_def
from val_daube_maisons_c_lot2 import CX0, CX1, CY0, CY1, _charron_def
from val_daube_maisons_c_socle import TAU, Matrix, cote, lerp, math, modele

TEINTES = dict(Poudre=((168, 138, 100), "Divers"), Farine=((232, 222, 200), "Divers"), Brique=((172, 98, 68), "Stone"), BriqueB=((196, 122, 84), "Stone"), Braise=((255, 118, 44), "Glass"), Croute=((206, 146, 78), "Divers"),
               CrouteB=((168, 104, 54), "Divers"), Laiton=((206, 162, 82), "Divers"), Papier=(236, 222, 190))


# ------------------------------------------------------------------------------------------------- petits meubles
def cadre(m, x0, x1, z0, z1, t=1.2, n=2, k=2):
    """Fenêtre vue de la pièce : cadre, croisillons, tablette (repère du mur, face intérieure en y = t)."""
    for a, b in (((x0, z0), (x1, z0)), ((x0, z1), (x1, z1)), ((x0, z0), (x0, z1)), ((x1, z0), (x1, z1))):
        m.poutre("Wood", (a[0], t + .03, a[1]), (b[0], t + .03, b[1]), .3, .42, haut=(0, 0, 1) if a[1] == b[1] else (1, 0, 0))
    for i in range(1, n):
        m.bc("Wood", lerp(x0, x1, i / n), t * .45 + .22, (z0 + z1) / 2, .17, .18, z1 - z0)
    for i in range(1, k):
        m.bc("Wood", (x0 + x1) / 2, t * .45 + .22, lerp(z0, z1, i / k), x1 - x0, .18, .17)
    m.bc("WoodB", (x0 + x1) / 2, t + .28, z0 - .26, x1 - x0 + .9, .85, .2)


def lames(m, x0, x1, y0, y1, z=.5, n=8):
    """Parquet à lames marquées."""
    m.bx("Sol", x0, y0, z, x1 - x0, y1 - y0, .1)
    for i in range(1, n):
        m.bx("Wood", x0, lerp(y0, y1, i / n), z + .06, x1 - x0, .05, .045)


def tapis_use(m, x, y, a, b, rz=0, cle="AccentB", bord="Cloth"):
    """Tapis usé : bandes, franges, un coin mangé."""
    with m.a(x, y, .02, rz):
        n = 5
        for i in range(n):
            q = lerp(-a / 2, a / 2, (i + .5) / n)
            m.bc(cle if i % 2 == 0 else bord, q, m.u(-.05, .05), .04, a / n + .01, b - m.u(0, .25), .05)
        m.bc("CrouteB", a * .1, -b * .12, .068, a * .32, b * .3, .02, 9)
        for s in (-1, 1):
            for i in range(int(a * 1.1)):
                m.bc(bord, -a / 2 + .3 + i * .9, s * (b / 2 + .1), .03, .09, .4, .04, m.u(-14, 14))


def rideau(m, a, b, h, cle="AccentB", ouvert=.45, bas=.25, tringle=True):
    """Rideau épais à plis sur une tringle entre a et b (x, y), tiré du côté de a."""
    if tringle:
        m.cyl("Wood", (*a, h), (*b, h), .1, n=6)
    dx, dy = b[0] - a[0], b[1] - a[1]
    L = math.hypot(dx, dy)
    ux, uy = dx / L, dy / L
    n = max(6, int(L * ouvert * 3.4))
    P = []
    for e in (-.05, .05):
        for z, k in ((h - .05, .7), (h * .5, 1.1), (bas, 1.3)):
            for i in range(n + 1):
                t = ouvert * L * i / n
                o = e + .17 * k * math.sin(i * 1.75)
                P.append((a[0] + ux * t - uy * o, a[1] + uy * t + ux * o, z))
    w, M = n + 1, 3 * (n + 1)
    F = [(j * w + i, j * w + i + 1, j * w + w + i + 1, j * w + w + i) for j in range(2) for i in range(n)]
    F += [tuple(M + q for q in f[::-1]) for f in F]
    F += [(i + 1, i, M + i, M + i + 1) for i in range(n)] + [(2 * w + i, 2 * w + i + 1, M + 2 * w + i + 1, M + 2 * w + i) for i in range(n)]
    for j in range(2):
        F += [(j * w, (j + 1) * w, M + (j + 1) * w, M + j * w), ((j + 1) * w + n, j * w + n, M + j * w + n, M + (j + 1) * w + n)]
    m.ajoute(cle, P, F)


def baguette(m, a, b, r=.2, cle="Croute"):
    m.tube(cle, [tuple(lerp(p, q, t) for p, q in zip(a, b)) for t in (0, .12, .5, .88, 1)], lambda t: r * (.35 + .65 * math.sin(math.pi * min(1, max(0, .12 + .76 * t))) ** .5), 5)


def couronne(m, x, y, z, r=.6, axe="Z", cle="CrouteB"):
    m.anneau(cle, (x, y, z), r, r * .36, 9, 4, axe)


def brioche(m, x, y, z, e=1.0):
    m.tour("CrouteB", [(.34 * e, 0), (.52 * e, .32 * e), (.5 * e, .42 * e), (.2 * e, .62 * e)], 7, x, y, z)
    m.tour("Croute", [(.12 * e, .55 * e), (.24 * e, .75 * e), (.1 * e, .95 * e)], 6, x, y, z)


def natte(m, x, y, z, rz=0.0, e=1.0):
    """Pain tressé : un boudin à renflements, en zigzag."""
    with m.a(x, y, z, rz, e=e):
        P = [(-.9 + i * .2571, 0 if i in (0, 7) else .13 * (-1) ** i, .24 if i in (0, 7) else .3) for i in range(8)]
        m.tube("Croute", P, lambda t: (.1, .34, .24, .36, .25, .36, .25, .12)[min(7, int(t * 7 + .5))], 6)
        for i in range(1, 6):
            m.bc("CrouteB", -.77 + i * .2571, 0, .56, .07, .46, .06, 38 * (-1) ** i)


def pichet(m, x, y, z, e=1.0, cle="Cuivre"):
    m.tour(cle, [(.28 * e, 0), (.46 * e, .4 * e), (.24 * e, .95 * e), (.32 * e, 1.2 * e)], 7, x, y, z)
    m.poutre(cle, (x + .3 * e, y, z + 1.05 * e), (x + .62 * e, y, z + .75 * e), .1 * e), m.poutre(cle, (x + .62 * e, y, z + .78 * e), (x + .42 * e, y, z + .36 * e), .1 * e)


def corbeille(m, x, y, z=0.0, e=1.0, pains=True):
    """Panier d'osier et ses miches."""
    m.panier(x, y, z, None, e)
    if pains:
        for a in (.6, 2.7, 4.8):
            boule(m, x + .34 * e * math.cos(a), y + .34 * e * math.sin(a), z + .5 * e, .4 * e)


def penderie(m, x, y, z=0.0, rz=0.0, w=4.2, h=6.6, d=1.8, cle="Accent"):
    """Armoire peinte à deux portes, corniche et motif."""
    with m.a(x, y, z, rz):
        m.bc("Wood", 0, 0, h / 2, w, d, h), m.biseau("Wood", (0, -.05, h + .15), (w + .6, d + .5, .4), .12), m.bc("Wood", 0, 0, .15, w + .3, d + .3, .3), m.boite(-w / 2, w / 2, -d / 2, d / 2, 0, h + .3)
        for s in (-1, 1):
            m.biseau(cle, (s * w * .24, -d / 2 - .06, h / 2 + .1), (w * .44, .2, h * .86), .08), m.biseau("WoodB", (s * w * .24, -d / 2 - .14, h * .7), (w * .28, .16, h * .3), .06), m.biseau("WoodB", (s * w * .24, -d / 2 - .14, h * .3), (w * .28, .16, h * .32), .06)
            m.bc("Laiton", s * .18, -d / 2 - .22, h * .5, .14, .16, .4)


def boule(m, x, y, z, r=.55):
    """Miche fendue en croix, farinée."""
    m.tour("Croute", [(r * .8, 0), (r, r * .32), (r * .7, r * .66), (r * .3, r * .78)], 7, x, y, z)
    for a in (35, 125):
        m.bc("Farine", x, y, z + r * .76, r * 1.1, .09, .07, a)


def rang_de_pains(m, x0, x1, y, z, genre):
    """Un rang de pains d'une même forme."""
    x = x0
    while x < x1:
        if genre == "boule":
            boule(m, x + .5, y, z, m.u(.48, .58)); x += 1.2
        elif genre == "brioche":
            brioche(m, x + .5, y + .1, z, m.u(.9, 1.1)); x += 1.1
        elif genre == "natte":
            natte(m, x + .95, y, z, m.u(-8, 8), 1.0); x += 2.1
        elif genre == "couronne":
            couronne(m, x + .75, y, z + .22, .52); x += 1.6
        elif genre == "long":
            baguette(m, (x + .2, y - .6, z + .2), (x + .3, y + .6, z + .2), .24); x += .6
        elif genre == "bannette":
            m.bol(x + .55, y, z, .52, "Paille"), m.tour("Farine", [(.42, 0), (.3, .2)], 8, x + .55, y, z + .34); x += 1.25


def balance(m, x, y, z, rz=0.0):
    """Balance à deux plateaux de laiton et ses poids."""
    with m.a(x, y, z, rz):
        m.biseau("Wood", (0, 0, .12), (1.5, .7, .24), .06), m.poutre("Laiton", (0, 0, .2), (0, 0, 1.75), .14), m.poutre("Laiton", (-.95, 0, 1.62), (.95, 0, 1.82), .1, .16)
        for s, h in ((-1, .55), (1, .78)):
            for k in (-1, 1):
                m.poutre("Trim", (s * .92, 0, 1.72 + .1 * s), (s * .92 + k * .36, 0, h + .06), .035)
            m.tour("Laiton", [(.12, h - .1), (.42, h), (.44, h + .08), (.3, h + .03)], 7, s * .92, 0)
        for i in range(3):
            m.cyl("Laiton", (1.2 + i * .3, -.1, 0), (1.2 + i * .3, -.1, .42 - i * .1), .15 - i * .03, n=7)
    boule(m, x - .9 * math.cos(math.radians(rz)), y - .9 * math.sin(math.radians(rz)), z + .58, .32)


def farine(m, x, y, z, r, k=1.0):
    """Voile de farine : une traînée pâle et une nuée d'éclaboussures, à plat."""
    def tache(cx, cy, q, n, h):
        p = m.u(0, 6)
        R = [q * (1 + k * (.24 * math.sin(2 * TAU * i / n + p) + m.u(-.16, .16))) for i in range(n)]
        m.ajoute("Poudre", [(cx + R[i] * math.cos(TAU * i / n), cy + R[i] * math.sin(TAU * i / n), z + h) for i in range(n)], [tuple(range(n))])
    tache(x, y, r * .62, 11, .012)
    for i in range(13):
        a, d = m.u(0, TAU), r * m.u(.75, 1.9)
        tache(x + d * math.cos(a), y + d * math.sin(a), r * m.u(.05, .2) * (2.2 - d / r), 6, .012 + .002 * (i % 4))


def chandelle(m, x, y, z, h=.6, lum=True):
    """Bougie légère dans son bougeoir."""
    m.cyl("Trim", (x, y, z), (x, y, z + .1), .36, .4, 7), m.cyl("Cire", (x, y, z + .08), (x, y, z + h), .13, n=6), m.cyl("Glow", (x, y, z + h), (x, y, z + h + .42), .11, .01, 5)
    if lum:
        m.lumiere(x, y, z + h + .4, 12, .7, (255, 190, 110))


def lustre(m, x, y, z, haut, r=1.4, n=5):
    """Couronne de fer à bougies, pendue à sa chaîne ; une seule lumière."""
    m.anneau("Trim", (x, y, z), r, .1, 14, 4), m.tube("Trim", [(x, y, z + 2), (x, y, haut)], .06, 4)
    k = len(m.lumieres)
    for i in range(n):
        a = TAU * i / n
        p = (x + r * math.cos(a), y + r * math.sin(a))
        chandelle(m, *p, z, .6, False), m.poutre("Trim", (*p, z + .05), (x, y, z + 2.1), .05)
    del m.lumieres[k:]
    m.lumiere(x, y, z + .4, 30, 2.4, (255, 184, 104))


def table_ronde(m, x, y, z=0.0, r=1.7, h=3.0):
    m.tour("WoodB", [(r * .96, h - .26), (r, h - .16), (r, h - .04), (r * .96, h)], 14, x, y, z), m.tour("Wood", [(.75, 0), (.3, .4), (.26, h * .6), (.6, h - .25)], 8, x, y, z)
    m.col((x, y, z + h / 2), (r * 1.7, r * 1.7, h))


# ================================================================================================= le boulanger
@modele("maison_boulanger_interieur", "Boutique et fournil : comptoir et balance, étal sous la vitrine, râtelier de pains de toutes formes, table à pétrir farinée, four de brique et sa pelle ; "
        "sous l'escalier, le coin de vie derrière son rideau ; à l'étage, la chambre. À montrer de près.",
        dict(AccentB=(186, 78, 54), Accent=(150, 70, 44), Bleu=(112, 136, 160), **TEINTES), "boulanger", True, 1)
def boulanger_int(m):
    _boulanger_def(m)
    Z = .6
    lames(m, -9.8, 4.8, -8.8, 7.8, .5, 9)
    tr = (-8.8, 4.6, 4.2, 7.8)
    m.plafond(-9.8, 4.8, -8.8, 7.8, 13.6, 3.6, trou=tr)
    m.bx("Sol", -10.1, -10.2, 13.25, 15.2, 1.4, .35), m.boite(-10.1, 5.1, -10.2, -8.8, 12.6, 13.6)
    m.escalier((4.3, 6, Z), (-8.6, 6, 13.6), 3.4, rampe=(1,)), m.garde_corps((-8.8, 4.1), (4.6, 4.1), 3.4, 13.6)
    # fenêtres vues du dedans
    with cote(m, "S", BX0, BX1, BY0, BY1):
        cadre(m, *B_BAIE, n=4, k=2)
    with cote(m, "O", BX0, BX1, BY0, BY1):
        for x in (4, 12.4):
            cadre(m, x, x + 3.4, 4.4, 8.6, k=3)
    with cote(m, "N", BX0, BX1, BY0, BY1):
        cadre(m, 6.6, 10, 4.6, 8.4)
    with cote(m, "E", 6, 15.5, -4, 8):
        cadre(m, 5.4, 8.2, 4.2, 7.4, 1.1)
    with cote(m, "S", BX0, BX1, BY0 - 1.1, BY1):
        for x in (2.6, 11):
            cadre(m, x, x + 3.4, 14.7, 18.6, .9)
    with cote(m, "N", BX0, BX1, BY0 - 1.1, BY1):
        cadre(m, 6.8, 10.2, 14.7, 18.4, .9)
    with m.a(0, 0, Z):
        # étal sous la vitrine
        m.bc("WoodB", 1.2, -7.95, 2.95, 6.6, 1.7, .24, g=.015), m.boite(-2.1, 4.5, -8.8, -7.1, 0, 3.1)
        for i in range(6):
            m.bx("WoodB", -2 + i * 1.08, -7.3, .1, 1.02, .16, 2.7)
        for x in (-2.05, 4.45):
            m.bx("Wood", x - .15, -8.7, 0, .3, 1.6, 2.9)
        rang_de_pains(m, -1.9, 0, -7.9, 3.07, "natte"), rang_de_pains(m, .2, 2.0, -8.2, 3.07, "brioche"), rang_de_pains(m, .1, 2.4, -7.45, 3.07, "boule")
        with m.a(3.6, -7.9, 3.07):
            m.bol(0, 0, 0, .8, "Paille")
            for i in range(6):
                a = i * 1.05
                baguette(m, (.2 * math.cos(a), .2 * math.sin(a), .3), (.55 * math.cos(a), .55 * math.sin(a), 2.3 + .2 * (i % 3)), .19, "Croute" if i % 2 else "CrouteB")
        # comptoir de vente, face à la porte
        with m.a(-1.9, -3.7, 0, 90):
            m.bc("WoodB", 0, 0, 3.3, 5.2, 2.1, .3, g=.015), m.bc("Wood", 0, .1, 1.6, 4.8, 1.5, 3.1), m.boite(-2.6, 2.6, -1.05, 1.05, 0, 3.45)
            for i in range(4):
                m.biseau("WoodB", (-1.8 + i * 1.2, .9, 1.65), (1.02, .16, 2.3), .06)
            for i in range(9):                                                   # nappe rayée côté clients
                m.bx("AccentB" if i % 2 else "Cloth", -2.3 + i * .51, 1.0, 2.35 + .12 * (i % 2), .5, .1, 1.12 - .12 * (i % 2))
            m.bx("Cloth", -2.3, -.2, 3.44, 4.6, 1.3, .04)
            balance(m, 1.3, .35, 3.48, 180), couronne(m, -1.75, .3, 3.72, .6), boule(m, -.55, .5, 3.48, .5), boule(m, -.5, -.35, 3.48, .42), m.bol(.3, -.55, 3.48, .3, "Laiton")
            m.bc("Papier", -1.6, -.65, 3.5, .9, .7, .12, 14)
        # râtelier contre le mur du fournil
        with m.a(4.75, -5.6, 0, -90):
            for x in (-2.7, 0, 2.7):
                m.poutre("Wood", (x, -.15, 0), (x, -.15, 9.4), .28), m.poutre("Wood", (x, -1.35, 0), (x, -1.2, 9.2), .28)
            for z, a, b in ((1.5, "boule", "long"), (3.4, "long", "couronne"), (5.3, "long", "natte"), (7.2, "bannette", "long")):
                m.bc("WoodB", 0, -.75, z, 5.7, 1.35, .18, g=.01), m.bc("Wood", 0, -1.42, z + .16, 5.7, .1, .3)
                rang_de_pains(m, -2.5, -.5, -.75, z + .1, a), rang_de_pains(m, .2, 2.2, -.75, z + .1, b)
            for i in range(4):
                m.poutre("Wood", (-2 + i * 1.3, -.2, 9.0), (-2 + i * 1.3, -.7, 9.1), .1)
            m.boite(-2.85, 2.85, -1.45, 0, 0, 9.3)
        # table à pétrir sous la fenêtre ouest
        m.table(-8.1, -.8, 5.6, 2.9, 90, treteau=False), farine(m, -8.1, -.6, 3.2, .75, .5)
        for x, y, r in ((-8.5, .9, .5), (-7.6, .6, .46), (-8.3, -.3, .5), (-7.4, -.5, .42)):
            m.tour("Farine", [(r * .8, 0), (r, r * .3), (r * .7, r * .6), (r * .25, r * .72)], 8, x, y, 3.22)
        m.cyl("WoodB", (-8.7, -1.9, 3.42), (-7.2, -1.4, 3.42), .19, n=7), m.cyl("Wood", (-9.0, -2.0, 3.42), (-6.9, -1.3, 3.42), .08, n=5)
        m.tour("StoneB", [(.4, 0), (.7, .5), (.62, .5)], 9, -8.6, -2.9, 3.2), m.tour("Farine", [(.62, .4), (.1, .62)], 8, -8.6, -2.9, 3.2, bouchons=False), pichet(m, -7.4, -2.9, 3.2, .75, "Bleu")
        with m.a(-9.8, -.9, 0, 90):                                              # tablette à bocaux, ustensiles pendus
            m.bocaux(0, 0, 9.4, 2.7, 1), m.poutre("Wood", (-2.1, -.2, 8.5), (2.1, -.2, 8.5), .2)
            for i in range(4):
                x = -1.6 + i * 1.05
                m.poutre("Wood", (x, -.3, 8.4), (x, -.3, 6.9), .1)
                if i % 2:
                    m.tour("Laiton", [(.1, 0), (.36, .1), (.4, .3), (.3, .18)], 8, m=Matrix.Translation((x, -.35, 6.7)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
                else:
                    m.bc("WoodB", x, -.3, 6.5, .5, .1, 1.0)
        # farine : sacs sous le bas de l'escalier, traces au sol
        m.sac(-.6, 6.6, 0, 1.0), m.sac(-.9, 5.0, 0, 1.0, "Farine"), m.bc("WoodB", -.7, 4.9, 2.1, .3, .9, .12, 30)
        for x, y, r in ((-6.0, -.9, .9), (-6.3, .9, .42), (-5.3, -2.0, .3), (-4.6, 1.6, .5), (1.6, 1.0, .6), (7.4, 4.6, .55)):
            farine(m, x, y, .02, r)
        tapis_use(m, -6.3, -5.6, 3.4, 4.6)
        # coin de vie sous l'escalier, derrière son rideau
        rideau(m, (-9.7, 4.15), (-3.3, 4.15), 7.6, "AccentB", .36)
        table_ronde(m, -6.4, 6.1), m.tabouret(-4.3, 5.5), chandelle(m, -6.6, 6.5, 3.0), pichet(m, -6.0, 7.1, 3.0, .7)
        with m.a(-6.2, 7.8, 0):
            m.bc("WoodB", 0, -.55, 5.4, 4.4, 1.0, .18), m.bc("WoodB", 0, -.2, 6.6, 4.4, .3, .16)
            for i in range(4):                                                   # assiettes debout, pots
                m.cyl("Bleu" if i % 2 else "Cloth", (-1.6 + i * .95, -.24, 6.0), (-1.6 + i * .95, -.36, 5.98), .42, n=9) if i < 3 else pichet(m, 1.5, -.55, 5.5, .7)
        # passage du fournil : paniers
        corbeille(m, 3.6, 4.2, 0, 1.2)
    # le fournil
    lames(m, 5.9, 14.4, -2.9, 7, .5, 5)
    with m.a(11, 0, Z):
        yf = 1.95
        m.bx("Stone", -3.6, .3, 0, 7.0, yf - .3, 2.7), m.boite(-3.6, 3.4, 0, yf, 0, 8.6)
        for k in range(2):                                                       # soubassement de pierres taillées, trou à cendre
            for i in range(5):
                if not (i == 2 and k == 0):
                    m.biseau("StoneB", (-2.8 + i * 1.38, yf + .04, .68 + k * 1.34), (1.32, .3, 1.28), .07)
        m.bc("Charbon", -.04, yf + .02, .6, 1.3, .1, 1.1)
        m.biseau("StoneB", (0, yf + .1, 2.86), (5.6, 1.7, .34), .08), m.boite(-2.8, 2.8, yf, yf + .95, 2.6, 3.05)
        n = 8                                                                    # sole de brique
        for i in range(n):
            for j in range(3):
                x = lerp(-1.5, 1.5, (i + .5 + .5 * (j % 2)) / n)
                if x < 1.5:
                    m.bc("Brique" if (i + j) % 3 else "BriqueB", x, .72 + j * .52, 3.06, 3 / n - .03, .5, .12)
        with m.a(0, 0, 3.05):                                                    # façade percée d'une arche
            r, l, jam = 1.55, .8, .75
            arc = [((r + l) * math.cos(math.pi * (1 - i / 12)), jam + (r + l) * math.sin(math.pi * (1 - i / 12))) for i in range(13)]
            m.prisme("Stone", [(3.3, 0), (3.3, 4.2), (-3.5, 4.2), (-3.5, 0), (-(r + l), 0)] + arc + [(r + l, 0)], .5, yf)
            with m.a(0, yf, 0, 180):
                m.voute("BriqueB", (0, 0, jam), r, r, 11, l, -.14, 1.3)
                for s in (-1, 1):
                    m.bx("StoneB", min(s * r, s * (r + l)), -.16, 0, l, 1.45, jam)
            m.bx("Charbon", -r - .1, .34, 0, 2 * r + .2, .16, r + jam + .1)
            for i in range(9):                                                   # braises et flammes au fond, pains sur la sole
                m.pierre("Braise" if i % 3 else "Charbon", (m.u(-1.3, 1.3), m.u(.6, .85), .2), (m.u(.3, .5), .34, m.u(.25, .42)), m.u(0, 90))
            for x, h, y in ((-1.0, .75, .7), (-.62, 1.25, .8), (-.2, .9, .66), (.2, 1.4, .8), (.62, .85, .68), (.95, 1.1, .78)):
                m.tour("Braise", [(.12, 0), (.26, h * .28), (.15, h * .62), (.01, h)], 5, x, y, .24)
                m.tour("Glow", [(.08, 0), (.15, h * .2), (.01, h * .6)], 4, x + .03, y + .16, .28)
            for x in (-.85, .05, .9):
                boule(m, x, 1.35, .06, .34)
        m.poutre("Wood", (-3.7, yf + .1, 7.5), (3.5, yf + .1, 7.5), .9, .7, g=.03)
        m.hexa("WallB", [(-3.3, .2, 7.8), (3.1, .2, 7.8), (3.1, yf + .3, 7.8), (-3.3, yf + .3, 7.8)], [(-1.4, -.6, 12.6), (1.5, -.6, 12.2), (1.5, .8, 12.2), (-1.4, .8, 12.6)])
        for x, g in ((-2.7, 0), (-1.5, 1), (2.4, 2)):
            pichet(m, x, yf + .15, 7.85, .6, "Bleu") if g == 0 else chandelle(m, x, yf + .15, 7.85, .5) if g == 1 else boule(m, x, yf + .15, 7.85, .4)
        m.lumiere(0, yf + 1.6, 4.4, 20, 2.0, (255, 146, 70))
    with m.a(0, 0, Z):
        for x, c, w in ((8.0, "WoodB", 1.15), (14.0, "Wood", .55)):              # pelle et écouvillon posés contre le four
            m.poutre(c, (x, 3.1, 0), (x, 2.12, 7.0), .15), m.bc("WoodB" if w > 1 else "Paille", x, 2.0, 7.7, w, .14, 1.7)
        m.buches(10.4, 5.1, 3.6, 2.6, 1.8), m.tonneau(7.1, 6.0, 0, .85, 2.4)
        with m.a(11.4, 7.0, 0):
            for z in (5.0, 6.9):
                m.bc("WoodB", 0, -.6, z, 5.2, 1.1, .18)
                for s in (-1, 1):
                    m.poutre("Wood", (s * 2, 0, z - .8), (s * 2, -.9, z - .1), .16)
            rang_de_pains(m, -2.4, .4, -.6, 5.1, "bannette"), rang_de_pains(m, -2.4, .6, -.6, 7.0, "long"), pichet(m, 1.2, -.6, 7.0, .7), m.boite(-2.6, 2.6, -1.15, 0, 4.2, 7.1)
    # poutres garnies, lumières
    m.pendus(-5.6, 2.6, 12.4, 2.6, "oignons", 2)
    lustre(m, -4.6, -2.2, 9.2, 12.9, 1.5)
    m.lampe(1.6, -5.4, 12.6, 1.1, 2.6, 22, 1.7), m.lumiere(9.8, 4.6, 9.4, 22, 1.4, (255, 176, 98))
    # la chambre
    with m.a(0, 0, 13.6):
        m.lit(-7.4, -4.6, 0, 180), m.coffre(-7.4, .8, 0), penderie(m, 3.8, -2, 0, -90), m.table(-1.6, -8.6, 4.4, 2), m.tabouret(-1.6, -6.7)
        chandelle(m, -2.8, -8.7, 3.2), pichet(m, .1, -8.9, 3.2, .7, "Bleu"), tapis_use(m, -3.2, -2.6, 4.6, 5, 0, "Bleu")
        m.chaise(3.4, -7.4, -120), m.bc("AccentB", 3.4, -7.4, 2.2, 1.5, 1.4, .3, -120)
        m.poutre("Wood", (-7.6, -3.6, 9.4), (2.6, -3.6, 9.4), .7, .9, g=.03), m.boite(-7.6, 2.6, -4, -3.2, 9, 9.9)
        m.pendus(-1, -3.6, 9, 3, "herbes", 2)
    m.lampe(-2.6, -3.6, 22.6, 1.2, 1.8, 30, 3.0)
    m.point("boulanger_comptoir", .9, -3.7, Z), m.point("client", -5.6, -3.7, Z), m.point("boulanger_four", 11, 4.2, Z), m.point("coin_de_vie", -4.3, 5.5, 2.5), m.point("etage", -2, 1.6, 13.6), m.point("lit", -4.4, -4.6, 13.6)


# ================================================================================================= le charron
def enclume(m, x, y, z=0.0, rz=0.0):
    with m.a(x, y, z, rz):
        m.tour("Wood", [(.95, 0), (.85, .5), (.82, 1.5)], 9), m.hexa("Trim", [(-.6, -.35, 1.5), (.6, -.35, 1.5), (.6, .35, 1.5), (-.6, .35, 1.5)], [(-.35, -.22, 2.0), (.35, -.22, 2.0), (.35, .22, 2.0), (-.35, .22, 2.0)])
        m.bc("Trim", 0, 0, 2.25, 1.5, .55, .5), m.poutre("Trim", (.7, 0, 2.28), (1.6, 0, 2.38), .42, fin=.2), m.boite(-.9, .9, -.9, .9, 0, 2.5)


def meule(m, x, y, z=0.0, rz=0.0):
    """Meule à aiguiser dans son auge, manivelle."""
    with m.a(x, y, z, rz):
        for s in (-1, 1):
            for q in (-1, 1):
                m.poutre("Wood", (s * 1.3, q * .7, 0), (s * .9, q * .5, 2.5), .28)
            m.poutre("Wood", (s * .9 - .3 * s, -.6, 2.4), (s * .9 - .3 * s, .6, 2.4), .3)
        for q in (-.55, .55):
            m.poutre("Wood", (-1.4, q, 2.45), (1.4, q, 2.45), .26, .4)
        m.cyl("StoneB", (0, -.24, 2.9), (0, .24, 2.9), 1.25, n=16), m.cyl("Trim", (0, -.9, 2.9), (0, 1.0, 2.9), .1, n=6), m.poutre("Trim", (0, .95, 2.9), (.6, .95, 3.5), .12), m.cyl("WoodB", (.6, .9, 3.5), (.6, 1.5, 3.5), .13, n=6)
        m.boite(-1.4, 1.4, -.7, .7, 0, 4.1)


@modele("maison_charron_interieur", "Atelier du charron : établi et mur d'outils, roue au chevalet, tour à grand volant, meule, enclume, roue au palan ; poêle de fonte ; mezzanine habitée. À montrer de près.",
        dict(Accent=(72, 104, 96), AccentB=(190, 110, 62), WoodB=(168, 128, 84), Bleu=(112, 136, 160), **TEINTES), "charron", True, 2)
def charron_int(m):
    _charron_def(m)
    x0, x1, y0, y1, H, Z = -9.9, 9.9, -6.9, 9.9, 14.6, .6
    lames(m, x0, x1, y0, y1, .5, 9)
    m.plafond(x0, x1, 1.6, y1, H, 3.6, trou=(-9.8, -6.2, 1.6, 7.4))
    m.poutre("Wood", (x0, 1.5, H - .75), (x1, 1.5, H - .75), .9, 1.3, g=.03), m.boite(x0, x1, 1, 2, H - 1.4, H)
    m.escalier((-8, -5.8, Z), (-8, 7.4, H), 3.4, rampe=(1,)), m.col_rampe((-6.42, -5.8, 4.6), (-6.42, 7.4, H + 4), .4, 2.6)
    m.garde_corps((-6.1, 1.6), (9.8, 1.6), 3.4, H, croix=True), m.garde_corps((-6.1, 1.6), (-6.1, 7.4), 3.4, H)
    for x in (4.9,):
        m.poutre("Wood", (x, 1.5, Z), (x, 1.5, H - 1.3), .8, g=.03), m.boite(x - .4, x + .4, 1.1, 1.9, Z, H - 1.3)
        for s in (-1, 1):
            m.poutre("Wood", (x, 1.5, 10), (x + s * 2.4, 1.5, H - 1.4), .5)
    for c, fs in (("S", [(1.7, 4.4, 5, 8.6), (17.6, 20.3, 5, 8.6)]), ("N", [(9, 13, 5, 9)]), ("O", [(12, 15.4, 5, 8.6)]), ("E", [(3, 6, 5, 8.6)])):
        with cote(m, c, CX0, CX1, CY0, CY1):
            for f in fs:
                cadre(m, *f, 1.1, k=3 if c == "O" else 2)
    with m.a(0, 0, Z):
        with m.a(8.2, 5.6, 0, -90):                                              # établi sous la mezzanine, contre le mur est
            m.bc("WoodB", 0, 0, 3.2, 7.2, 2.5, .5, g=.02), m.boite(-3.6, 3.6, -1.25, 1.25, 0, 3.45)
            for x in (-3, 3):
                for y in (-.8, .8):
                    m.poutre("Wood", (x, y, 0), (x, y, 3), .6, g=.03)
            m.bc("WoodB", 0, 0, 1, 6.4, 1.8, .2)
            for i in range(3):
                m.caisse(-2 + i * 2, .1, 1.1, (1.6, 1.3, 1.1), m.u(-5, 5))
            m.bc("Wood", -2.6, -1.45, 2.8, 1.4, .4, 1.5), m.cyl("Trim", (-2.6, -2.2, 2.7), (-2.6, -1.4, 2.7), .13, n=6), m.poutre("WoodB", (-3.1, -2.1, 2.7), (-2.1, -2.1, 2.7), .12)
            for a, b in (((-.8, -.5, 3.6), (1.6, -.1, 3.6)), ((-.6, .1, 3.6), (1.8, .4, 3.6)), ((-.2, .7, 3.6), (2.0, .8, 3.6))):
                m.poutre("WoodB", a, b, .26, fin=.7)
            m.bc("Wood", 2.6, -.5, 3.7, 1.3, .5, .5, 20), m.bc("Etain", 2.7, -.45, 4.0, .3, .12, .5, 20), pichet(m, -1.6, .4, 3.45, .6, "Bleu"), chandelle(m, -2.9, .6, 3.45), m.bc("Papier", -1.5, -.6, 3.48, 1.7, 1.1, .04, -9)
            m.anneau("Wood", (-1.4, -.6, 3.53), .36, .03, 10, 3)
        with m.a(9.88, 5.6, 0, -90):                                             # mur d'outils
            m.bc("WoodB", 0, -.12, 7.6, 7.4, .2, 4.4), m.boite(-3.7, 3.7, -.5, 0, 5.4, 9.8)
            for i in range(9):
                x, k, z = -3.3 + i * .82, i % 4, 0
                m.poutre("Wood", (x, -.35, 7.4), (x + .05, -.35, 9.3), .14)
                if k == 0:
                    m.bc("Trim", x, -.35, 9.4, .85, .24, .4)
                elif k == 1:
                    m.bc("Etain", x, -.35, 7.0, .4, .08, 1.0)
                elif k == 2:
                    m.hexa("Etain", [(x - .5, -.42, 6.5), (x + .1, -.42, 6.9), (x + .1, -.3, 6.9), (x - .5, -.3, 6.5)], [(x - .5, -.42, 7.7), (x + .1, -.42, 7.5), (x + .1, -.3, 7.5), (x - .5, -.3, 7.7)])
                else:
                    m.anneau("Trim", (x, -.35, 6.9), .38, .07, 8, 4, "Y")
            for a, b in (((-3.2, 5.9), (-.8, 5.9)), ((.4, 5.9), (2.9, 6.0))):         # scies
                m.hexa("Etain", [(a[0], -.36, a[1] - .1), (b[0], -.36, b[1] - .25), (b[0], -.3, b[1] - .25), (a[0], -.3, a[1] - .1)], [(a[0], -.36, a[1] + .1), (b[0], -.36, b[1] + .3), (b[0], -.3, b[1] + .3), (a[0], -.3, a[1] + .1)]), m.bc("Wood", b[0] + .2, -.33, b[1], .5, .16, .8)
        with m.a(-1.4, .4, 0, 18):                                               # roue au chevalet
            for s in (-1, 1):
                m.poutre("Wood", (-1.6, s * 1.1, 0), (0, s * .75, 3.9), .4), m.poutre("Wood", (1.6, s * 1.1, 0), (0, s * .75, 3.9), .4), m.poutre("Wood", (-1.2, s, .9), (1.2, s, .9), .3)
            m.roue((0, 0, 4.0), 2.5, "Y", 12, .42, False, n=20), m.poutre("Trim", (0, -1.2, 4), (0, 1.2, 4), .2), m.boite(-2.4, 2.4, -1.1, 1.1, 0, 6.3)
        with m.a(1.2, 8.4, 0):                                                   # tour à grand volant, sous la fenêtre du fond
            m.roue((-2.8, 0, 3.2), 2.8, "X", 6, .4, n=20), m.poutre("Trim", (-3.3, 0, 3.2), (-1.7, 0, 3.2), .2), m.boite(-3.1, -2.4, -2.7, 1.4, .4, 6)
            for x in (-3.4, -2.2):
                m.poutre("Wood", (x, 0, 0), (x, 0, 3.4), .4)
            m.bc("WoodB", 1.4, 0, 2.7, 4.6, 1.1, .4), m.poutre("Wood", (-.6, 0, 0), (-.6, 0, 3.9), .6), m.poutre("Wood", (3.4, 0, 0), (3.4, 0, 3.9), .6)
            m.tour("WoodB", [(.3, 0), (.5, .4), (.4, 1), (.75, 1.6), (.75, 2.1), (.35, 2.6), (.3, 3.4)], 10, m=Matrix.Translation((-.3, 0, 3.4)) @ Matrix.Rotation(math.pi / 2, 4, "Y")), m.boite(-1, 3.8, -.6, .6, 0, 4)
        meule(m, 7.9, -1.2, 0, 90), enclume(m, 5.0, -.9, 0, 25)
        # sous l'escalier : planches debout, moyeux, rais
        for i in range(7):
            m.bc("WoodB", -9.2 + (i % 2) * .34, 2.0 + i * .74, 3.2 + .3 * (i % 3), .24, .68, 6.2 + .6 * (i % 3), g=.02)
        m.boite(-9.8, -8.6, 1.6, 7.0, 0, 6.6)
        for x, y, z in ((-7.6, 3.4, 0), (-7.4, 4.8, 0), (-7.5, 4.1, 1.35)):
            m.cyl("Wood", (x - .7, y, z + .68), (x + .7, y, z + .68), .64, .56, 9)
        m.boite(-8.3, -6.7, 2.7, 5.5, 0, 2.6)
        for i in range(12):
            m.poutre("WoodB", (-7.6 + (i % 4) * .28, 6.3 + (i // 4) * .28, 0), (-7.5 + (i % 4) * .22, 6.6 + (i // 4) * .2, 4.0 + m.u(-.2, .2)), .2)
        m.boite(-7.8, -6.4, 6.1, 7.3, 0, 3.8)
        # poêle de fonte et son tuyau
        with m.a(-4.9, 8.5):
            m.tour("Trim", [(.75, .5), (1.05, .8), (1.0, 2.4), (1.15, 2.5), (1.1, 2.75), (.45, 3.1)], 11), m.tube("Trim", [(0, 0, 3), (0, 0, 14), (0, .1, 27.4)], .32, 7), m.boite(-1.05, 1.05, -1.05, 1.05, 0, 3), m.boite(-.35, .35, -.35, .35, 3, 26)
            m.bc("Braise", 0, -1.03, 1.35, .9, .12, .5), m.bc("Trim", 0, -1.1, 1.05, 1.1, .1, .1), m.bc("Trim", 0, -1.1, 1.65, 1.1, .1, .1), m.bc("StoneB", 0, -.3, .12, 3.0, 3.2, .24)
            for a in (.8, 2.3, 3.9, 5.5):
                m.poutre("Trim", (.7 * math.cos(a), .7 * math.sin(a), .2), (.8 * math.cos(a), .8 * math.sin(a), .8), .2)
            pichet(m, .35, -.3, 2.95, .55), m.lumiere(0, -1.9, 1.5, 14, 1.2, (255, 150, 76))
        # devant à droite : roues finies, seau de colle, tabouret, copeaux
        m.roue((9.2, -5.0, 2.15), 2.1, Matrix.Rotation(math.pi / 2, 4, "Z") @ Matrix.Rotation(.2, 4, "X"), 8, .38, cle="Accent", n=18), m.boite(8.6, 9.9, -7, -2.9, 0, 4.3)
        # mur du fond : cercles de fer, étagère à pots de couleur ; mur est : gabarits ; façade : crochets, roues peintes
        for x, z, r in ((-1.9, 10.4, 1.35), (-1.5, 10.0, 1.0), (7.4, 10.2, 1.5), (7.0, 9.9, 1.1)):
            m.anneau("Trim", (x, 9.72, z), r, .09, 14, 4, "Y"), m.bc("Wood", x, 9.75, z + r, .2, .5, .2)
        m.bc("WoodB", 2.8, 9.4, 10.2, 6.0, 1.1, .2), m.boite(-.2, 5.8, 8.85, 9.9, 10, 11.4)
        for i, c in enumerate(("Accent", "AccentB", "Laiton", "Bleu", "Croute", "Accent", "StoneB")):
            m.tour(c, [(.3, 0), (.36, .1), (.34, .7), (.24, .8)], 7, .3 + i * .82, 9.4, 10.3), m.cyl("Cloth", (.3 + i * .82, 9.4, 11.08), (.3 + i * .82, 9.4, 11.2), .3, n=7) if i % 2 else m.poutre("Wood", (.3 + i * .82, 9.4, 11), (.5 + i * .82, 9.3, 11.8), .1)
        for s in (-.2, 5.7):
            m.poutre("Wood", (s, 9.8, 9.1), (s, 9.0, 10.1), .18)
        for i, y in enumerate((-.2, .5, 1.2)):                                   # gabarits de jantes
            m.tube("WoodB", [(9.72, y + 1.0 * math.sin(a), 9.2 + 1.7 * math.cos(a)) for a in (.35, .9, 1.57, 2.2, 2.8)], .15, 4)
        with m.a(-7.4, -6.9, 0, 180):                                            # tablier, chapeau, corde
            m.bc("Wood", 0, -.12, 9.6, 4.2, .2, .4)
            for i in range(4):
                m.poutre("Wood", (-1.6 + i * 1.05, -.1, 9.6), (-1.6 + i * 1.05, -.6, 9.8), .13)
            m.hexa("Cuir", [(-2.1, -.5, 6.2), (-.9, -.5, 6.2), (-.9, -.3, 6.2), (-2.1, -.3, 6.2)], [(-1.8, -.45, 9.5), (-1.3, -.45, 9.5), (-1.3, -.3, 9.5), (-1.8, -.3, 9.5)])
            m.anneau("Paille", (.55, -.45, 8.8), .62, .13, 10, 4, "Y"), m.anneau("Paille", (.55, -.6, 8.72), .5, .12, 10, 4, "Y"), m.tour("CrouteB", [(.75, 0), (.72, .08), (.4, .12), (.32, .55)], 9, m=Matrix.Translation((1.6, -.35, 9.3)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
        m.roue((6.6, -6.62, 10.4), 1.5, "Y", 8, .3, cle="AccentB", n=16)
        with m.a(7.5, -4.9, 0, 0):                                               # sellette de peintre
            m.cyl("Wood", (0, 0, 0), (0, 0, 1.5), .62, .56, 8), m.boite(-.6, .6, -.6, .6, 0, 1.5)
            for x, y, c in ((-.2, .15, "Accent"), (.25, -.15, "AccentB")):
                m.tour("Trim", [(.24, 0), (.28, .45), (.22, .45)], 7, x, y, 1.5), m.cyl(c, (x, y, 1.9), (x, y, 1.97), .24, n=7)
            m.poutre("WoodB", (.25, -.15, 1.9), (.5, -.4, 2.7), .08)
        for i in range(5):                                                       # planches rangées sur les entraits
            m.bc("WoodB", -4.6 + i * .62, 5.6, 12.4 + .3 * (i % 2), .56, 7.4, .24, m.u(-1, 1))
        for y in (2.6, 8.6):
            m.bc("Wood", -3.4, y, 12.15, 3.6, .3, .3), m.poutre("Trim", (-5.1, y, 12.1), (-5.1, y, 13.6), .1), m.poutre("Trim", (-1.7, y, 12.1), (-1.7, y, 13.6), .1)
        m.boite(-5.2, -1.6, 1.9, 9.3, 12, 12.9)
        m.tabouret(5.2, 5.6), m.seau(5.9, 8.8), m.sac(6.6, 9.0, 0, .9)
        for i in range(26):
            m.bc("Croute" if i % 2 else "Farine", m.u(-3.4, 6.4), m.u(-1.4, 7.4), .05, .46, .15, .07, m.u(0, 180))
        tapis_use(m, 0, -4.6, 4.8, 2.6)
    # palan : une roue pendue au-dessus de l'atelier
    m.poutre("Wood", (x0, -1.8, 21), (x1, -1.8, 21), .8, 1.0, g=.03), m.boite(x0, x1, -2.2, -1.4, 20.5, 21.5)
    m.tube("Trim", [(4.4, -1.8, 20.6), (4.4, -1.8, 17.6)], .08, 4), m.roue((4.4, -1.8, 20.2), .5, "X", 4, .25, False, n=10), m.roue((4.4, -1.8, 15.6), 2.0, "X", 8, .34, n=18), m.boite(4.1, 4.7, -3.8, .2, 13.6, 17.6)
    lustre(m, -1.6, -1.8, 15.4, 20.6, 1.7), m.lampe(6.4, 5.2, 13.2, 1.1, 1.4, 24, 2.1), m.lampe(.6, 5.0, 13.2, 1.0, 1.6, 24, 1.8), m.lampe(1.6, 5.4, 28.6, 1.1, 5.4, 30, 2.6)
    with m.a(0, 0, H):                                                           # mezzanine
        m.lit(7.4, 6, 0, 0), m.coffre(4.0, 8.9, 0), m.table(-1.0, 5.6, 4.6, 2.4), m.chaise(-1.0, 3.7, 180), m.tabouret(1.9, 5.6), m.tabouret(-1.2, 7.5)
        chandelle(m, -2.2, 5.6, 3.2), m.miche(-.8, 5.8, 3.2, .5), pichet(m, .4, 5.2, 3.2, .7, "Bleu"), m.bol(-1.6, 5.0, 3.2, .4), m.bol(.6, 6.1, 3.2, .4)
        penderie(m, -1.4, 8.9, 0, 0, 3.6, 6), tapis_use(m, 3.9, 5, 3.4, 4.6), rideau(m, (5.0, 9.6), (5.0, 2.4), 7.6, "Accent", .4), m.panier(2.0, 8.8, 0, "Cloth", 1.2)
    with cote(m, "N", CX0, CX1, CY0, CY1):
        cadre(m, 9.2, 12.8, 18, 22, .8)
    m.point("charron_etabli", 5.4, 5.6, Z), m.point("charron_roue", -1.8, -2.4, Z), m.point("client", 0, -5, Z), m.point("mezzanine", 2, 3.4, H), m.point("lit", 4.4, 6, H)
