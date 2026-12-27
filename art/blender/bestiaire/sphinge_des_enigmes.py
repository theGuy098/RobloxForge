"""Sphinge des énigmes (fiche 99) : lionne royale au visage de femme, némès à bandes, ailes d'azur et d'or, trois glyphes."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "sphinge_des_enigmes", "Quadrupede", 8, 7600, "legendaire"
ARTICULATIONS_EN_PLUS = {"AileG": "Poitrine", "AileD": "Poitrine"}
MATIERES = {
    "sable": {"hex": "#E2C488", "matiere": "poil"},
    "fauve": {"hex": "#B48A4C", "matiere": "poil"},
    "peau": {"hex": "#E6C08A", "matiere": "peau"},
    "azur": {"hex": "#1F6F8B", "matiere": "plume"},
    "email": {"hex": "#1F6F8B", "matiere": "tissu"},
    "or": {"hex": "#E8B730", "matiere": "metal"},
    "lin": {"hex": "#F4EBD6", "matiere": "tissu"},
    "glyphe": {"hex": "#55E6FF", "matiere": "lueur"},
    "levre": {"hex": "#A8503F", "matiere": "peau"},
    "sombre": {"hex": "#241A16", "matiere": "cuir"},
    "ivoire": {"hex": "#FBF6E6", "matiere": "os"},
}


def anneau(m, role, c, rx, ry, r, n=16, penche=0.0):
    c = V(c)
    tube(m, role, [c + V((rx * math.cos(k / n * math.tau), ry * math.sin(k / n * math.tau), penche * math.sin(k / n * math.tau))) for k in range(n + 1)], r, n=5, cote=(0, 0, 1))


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 1.6, 2.5)), ("Colonne", (0, .6, 2.6)), ("Poitrine", (0, -.5, 3.0)), ("Cou", (0, -1.0, 4.6)),
                 ("Tete", (0, -1.05, 5.35)), ("Machoire", (0, -1.2, 5.55)), ("Queue1", (0, 2.5, 2.5)), ("Queue2", (0, 3.6, 2.0))):
        m.pivot(n, p)
    m.pivot2("Aile", (.75, -.2, 4.1))
    # corps de lionne : croupe, taille, poitrail
    with m.art("Bassin"):
        L(m, courbe([((0, 2.65, 2.35), .5, .55), ((0, 2.0, 2.45), 1.12, 1.05), ((0, 1.2, 2.45), .98, .92), ((0, .7, 2.5), .86, .86)], k=2), lambda f: "sable" if f.h < .55 else "fauve", n=10)
    with m.art("Colonne"):
        L(m, [((0, .95, 2.5), .85, .84), ((0, .25, 2.65), .9, .92), ((0, -.4, 2.85), 1.02, 1.05)], lambda f: "sable" if f.h < .55 else "fauve", n=10, debut="rien", fin="rien")
        for y in (.15, .75):
            tube(m, "email", [(1.0 * math.cos(a), y, 2.62 + .98 * math.sin(a)) for a in [k / 12 * math.tau for k in range(13)]], .11, n=5, cote=(0, 1, 0))
        m.bloc("or", (0, .45, 3.62), (.34, .5, .14), n=7)
    # poitrail-buste dressé et large pectoral
    with m.art("Poitrine"):
        L(m, courbe([((0, -.2, 2.55), .95, .9), ((0, -.85, 3.1), 1.08, .95), ((0, -.95, 3.85), .95, .78), ((0, -.95, 4.5), .82, .6), ((0, -1.0, 4.95), .4, .36)], k=2), "sable", n=11)
        for k, (r, z, role) in enumerate(((.52, 4.9, "or"), (.72, 4.68, "email"), (.92, 4.45, "or"), (1.08, 4.18, "email"), (1.1, 3.92, "or"))):
            pts = []
            for i in range(11):
                a = math.radians(180 + i * 18)
                x, q = math.cos(a) * r, -math.sin(a)
                t = sur_peau(m, (x * .92, -4.0, z - q * .38), (0, 1, 0))
                pts.append(t[0] + t[1] * .05 if t else V((x, -1.05, z - q * .3)))
            tube(m, role, pts, .12, n=4, cote=(0, 0, 1))
        t = sur_peau(m, (0, -4, 3.45), (0, 1, 0))
        p = t[0]
        m.bloc("or", p, (.36, .14, .4), n=8)
        m.bloc("glyphe", p + V((0, -.14, 0)), (.18, .08, .23), n=6)
        for k in range(9):
            x = (k - 4) * .22
            z = 3.72 + .04 * (k - 4) ** 2
            t = sur_peau(m, (x, -4, z), (0, 1, 0))
            if t and k != 4:
                meche(m, "or" if k % 2 else "lin", t[0] + t[1] * .06, (x * .1, -.12, -1), .42, .11, .06, n=4)
    with m.art("Cou"):
        L(m, [((0, -.95, 4.6), .42, .4), ((0, -1.05, 5.55), .36, .36)], "peau", n=8)
        anneau(m, "or", (0, -1.02, 5.0), .46, .44, .09, n=12)
    # visage de femme : front, pommettes, menton fin, grands yeux soulignés de khôl
    with m.art("Tete"):
        L(m, [((0, -1.28, 5.35), .22, .2), ((0, -1.27, 5.58), .5, .46), ((0, -1.22, 5.95), .66, .58), ((0, -1.15, 6.38), .66, .58), ((0, -1.05, 6.75), .48, .46)],
          "peau", n=12, cote=(1, 0, 0), haut=(0, -1, 0))
        m.corne("peau", [(0, -1.8, 6.12), (0, -1.93, 5.95), (0, -2.0, 5.83)], .1, n=5)
        m.bloc("peau", (0, -1.87, 5.84), (.12, .08, .07), n=6)
        with m.miroir():
            t = sur_peau(m, (.3, -4, 6.08), (0, 1, 0))
            y = t[0].y
            m.oeil((.3, y - .03, 6.08), (.22, -1, .02), .21, .12, incl=.16, iris="glyphe")
            tube(m, "sombre", [(.47, y - .05, 6.1), (.62, y + .06, 6.15), (.7, y + .2, 6.19)], [.05, .035, .008], n=4)
            tube(m, "sombre", [(.09, y - .1, 6.19), (.3, y - .13, 6.27), (.5, y - .04, 6.22)], [.025, .04, .02], n=4)
            tube(m, "fauve", [(.08, y - .08, 6.33), (.33, y - .11, 6.43), (.57, y + .06, 6.33)], [.035, .05, .02], n=4)
        t = sur_peau(m, (0, -4, 5.66), (0, 1, 0))
        y = t[0].y
        tube(m, "levre", [(-.2, y + .02, 5.67), (-.08, y - .05, 5.71), (0, y - .04, 5.69), (.08, y - .05, 5.71), (.2, y + .02, 5.67)], [.015, .05, .045, .05, .015], n=5)
    with m.art("Machoire"):
        tube(m, "levre", [(-.17, y + .02, 5.63), (0, y - .06, 5.57), (.17, y + .02, 5.63)], [.02, .055, .02], n=5)
        m.bloc("peau", (0, -1.66, 5.42), (.18, .1, .1), n=7)
    # némès : calotte rayée, grands pans latéraux évasés, pattes sur la poitrine, cobra
    with m.art("Tete"):
        raye = lambda f: ("email", "or", "lin")[(0, 1, 0, 2)[f.i % 4]]
        pans = [(7.22, .35, -.85, .34), (7.08, .68, -.85, .55), (6.82, .86, -.84, .66), (6.56, .9, -.72, .55), (6.3, 1.0, -.66, .5),
                (6.04, 1.12, -.62, .48), (5.78, 1.24, -.6, .44), (5.52, 1.36, -.58, .42), (5.28, 1.42, -.57, .38), (5.06, 1.3, -.56, .32)]
        L(m, [((0, y_, z), w, p) for z, w, y_, p in pans], raye, n=10, cote=(1, 0, 0), haut=(0, -1, 0), exposant=.75, debut="rond", fin="plat")
        tube(m, "or", [(-.82, -1.02, 6.3), (-.64, -1.48, 6.56), (-.3, -1.7, 6.65), (0, -1.76, 6.67), (.3, -1.7, 6.65), (.64, -1.48, 6.56), (.82, -1.02, 6.3)], .085, n=5, cote=(0, 0, 1))
        tube(m, "or", [(0, -1.72, 6.65), (0, -1.9, 6.95), (0, -1.82, 7.25), (0, -1.9, 7.4)], [.09, .1, .09, .11], n=6)
        m.bloc("or", (0, -1.96, 7.42), (.17, .12, .14), n=7)
        m.bloc("glyphe", (0, -2.07, 7.43), (.06, .05, .06), n=5)
        with m.miroir():
            sec = [((.72, -1.2, 6.2), .2, .14), ((.74, -1.45, 5.7), .26, .14), ((.66, -1.72, 5.2), .25, .12), ((.6, -1.92, 4.75), .24, .11), ((.55, -1.95, 4.35), .2, .09)]
            L(m, courbe(sec, k=2), lambda f: "email" if f.i % 2 else "or", n=6, debut="rond", fin="plat", cote=(1, 0, 0), exposant=.75)
    # pattes : avant tendues à griffes dorées, arrière pliées
    jambe_avant(m, (.85, -.95, 2.9), (.95, -.85, 1.7), (.95, -1.3, .5), (.42, .3, .25), ("sable", "sable", "sable"), (.46, .85, .45, .45), griffes="or")
    jambe_arriere(m, (.95, 1.85, 2.3), (1.22, .95, 1.45), (1.2, 2.2, .8), (1.2, 1.8, .35), (.55, .36, .25, .23), ("fauve", "sable", "sable"), (.45, .8, .42, .4), griffes="or")
    for c, s in (("G", 1), ("D", -1)):
        with m.art("Coude" + "Av" + c):
            for z, role in ((1.0, "or"), (.82, "email")):
                anneau(m, role, (.95 * s, -1.16 + (z - 1) * .5, z), .31, .31, .08, n=10)
        with m.art("HancheAr" + c):
            m.bloc("fauve", (1.0 * s, 1.75, 2.1), (.45, .75, .72), n=9)
    # queue à bijou
    with m.art("Queue1"):
        tube(m, "fauve", [(0, 2.45, 2.55), (0, 3.1, 2.3), (0, 3.6, 2.0)], [.26, .19, .17], n=7)
    with m.art("Queue2"):
        tube(m, "fauve", [(0, 3.55, 2.02), (0, 4.0, 2.0), (0, 4.3, 2.35), (0, 4.35, 2.85)], [.17, .15, .14, .14], n=7)
        tube(m, "or", [(0, 4.34, 2.75), (0, 4.35, 2.98)], [.22, .22], n=8)
        m.bloc("glyphe", (0, 4.36, 3.2), (.2, .2, .28), n=6)
    # ailes : bord d'attaque doré, trois rangs de plumes émaillées à bout d'or
    for c, s in (("G", 1), ("D", -1)):
        with m.art("Aile" + c):
            os_ = [V((s * .65, -.25, 4.1)), V((s * 1.5, .15, 5.25)), V((s * 2.4, .45, 6.0)), V((s * 3.2, .65, 6.55))]
            tube(m, "or", os_, [.28, .22, .17, .1], n=7, cote=(0, 1, 0))
            for rang, (nb, lg, larg, dy, role) in enumerate(((10, 2.5, .29, .14, "azur"), (9, 1.55, .27, 0, "azur"), (8, .8, .23, -.14, "or"))):
                for k in range(nb):
                    t = k / (nb - 1)
                    i = min(int(t * 3), 2)
                    b = os_[i].lerp(os_[i + 1], t * 3 - i) + V((0, dy, -.08))
                    a = math.radians(-92 + 148 * t ** 1.1)
                    d = V((s * math.cos(a), .12, math.sin(a)))
                    cote = V((-s * math.sin(a), 0, math.cos(a)))
                    peint = (lambda f: "or" if f.i == 2 else "azur") if rang == 0 else (lambda f: "lin" if f.i == 2 else ("email" if rang == 1 else "or"))
                    plume(m, peint, b, d, lg * (.72 + .45 * t), larg, .06, cote, n=4)
    # trois glyphes en arc au-dessus : losange de pierre claire cerclé, signe lumineux
    with m.art("Poitrine"):
        for k, (x, z) in enumerate(((-1.9, 7.75), (0, 8.35), (1.9, 7.75))):
            c = V((x, -.8, z))
            tube(m, "glyphe", [c + V((.42 * math.cos(a), 0, .42 * math.sin(a))) for a in [i / 8 * math.tau for i in range(9)]], .07, n=4, cote=(0, 1, 0))
            signes = ([[(-.22, 0), (0, .15), (.22, 0), (0, -.15), (-.22, 0)], [(-.04, 0), (.04, 0)]],
                      [[(0, -.26), (0, .1)], [(-.18, .02), (.18, .02)], [(0, .1), (-.11, .2), (0, .27), (.11, .2), (0, .1)]],
                      [[(-.22, .16), (-.07, .02), (.07, .16), (.22, .02)], [(-.22, -.08), (-.07, -.22), (.07, -.08), (.22, -.22)]])[k]
            for trait in signes:
                tube(m, "glyphe", [c + V((a, 0, b)) for a, b in trait], .055, n=4, cote=(0, 1, 0))


THEME = "lumiere"
COULEURS_EFFET = ((85, 230, 255), (232, 183, 48))
JEU = {"m1": "griffes", "allure": "standard", "cone": {"variante": "onde", "effet": "etourdit"}, "charge": {"variante": "bond"}}
