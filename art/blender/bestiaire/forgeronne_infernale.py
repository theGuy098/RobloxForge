"""Forgeronne infernale (fiche 111) : démone robuste, tablier de cuir riveté, chevelure de flammes sous un bandeau de fer, marteau double et lame rougie."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "forgeronne_infernale", "Bipede", 7, 5400, "rare"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "cuir": {"hex": "#6E2A24", "matiere": "cuir"},
    "peau": {"hex": "#B84A32", "matiere": "peau"},
    "fer": {"hex": "#35303A", "matiere": "metal"},
    "bronze": {"hex": "#8C7B6A", "matiere": "metal"},
    "flamme": {"hex": "#FFB01F", "matiere": "lueur"},
    "ivoire": {"hex": "#F2D7B6", "matiere": "os"},
    "sombre": {"hex": "#35303A", "matiere": "cuir"},
}


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 0, 2.7)), ("Poitrine", (0, 0, 3.4)), ("Cou", (0, 0, 4.55)), ("Tete", (0, -.05, 4.8))):
        m.pivot(n, p)
    # jambes et bottes ferrées
    for c, s in (("G", 1), ("D", -1)):
        jambe(m, c, (s * .55, 0, 2.55), (s * .72, -.1, 1.5), (s * .82, .05, .55), (.46, .33, .27), ("sombre", "peau", "fer"), (.42, 1.05, .55))
        with m.art("Genou" + c):
            L(m, [((s * .76, -.07, 1.2), .42, .44), ((s * .82, .05, .4), .42, .45)], "fer", n=8, debut="plat", fin="plat")
            revolution(m, "bronze", [(.44, 0), (.5, .08), (.44, .18)], n=8, centre=(s * .76, -.07, 1.16))
            m.bloc("bronze", (s * .73, -.45, 1.55), (.26, .15, .28), n=6)
        with m.art("Pied" + c):
            boite(m, "fer", (s * .84, -.22, .3), (.82, 1.15, .6), biseau=.2)
            boite(m, "bronze", (s * .84, -.72, .22), (.88, .32, .42), biseau=.15)
    # hanches, ceinture, pan du tablier
    with m.art("Bassin"):
        L(m, [((0, 0, 2.3), .7, .46), ((0, 0, 2.75), .86, .55), ((0, 0, 3.1), .66, .46)], "sombre", n=10)
        L(m, [((0, 0, 2.88), .88, .6), ((0, 0, 3.14), .82, .56)], "fer", n=10, debut="plat", fin="plat")
        boite(m, "flamme", (0, -.62, 3.0), (.26, .1, .22), biseau=.25)
        boite(m, "bronze", (0, -.59, 3.0), (.44, .1, .38), biseau=.2)
        L(m, [((0, -.62, 2.9), .6, .08), ((0, -.72, 2.2), .72, .08), ((0, -.75, 1.45), .64, .07)], "cuir", n=8, exposant=.4, debut="plat", fin="plat")
        for x in (-.5, 0, .5):
            m.bloc("bronze", (x, -.84, 1.6), (.09, .07, .09), n=6)
        with m.miroir():
            L(m, [((.78, 0, 2.9), .1, .42), ((.95, .05, 2.2), .12, .34)], "cuir", n=6, debut="plat", fin="plat")
    # torse en V, bustier de cuir, bavette rivetée
    with m.art("Poitrine"):
        L(m, [((0, 0, 3.0), .62, .44), ((0, 0, 3.6), .84, .55), ((0, -.02, 4.15), 1.08, .64), ((0, 0, 4.5), .82, .48), ((0, 0, 4.7), .3, .3)],
          lambda f: "peau" if f.p.z > 4.12 else "sombre", n=10, exposant=.85)
        L(m, [((0, -.56, 3.0), .56, .1), ((0, -.66, 3.6), .58, .12), ((0, -.7, 4.12), .62, .13), ((0, -.6, 4.35), .48, .08)], "cuir", n=8, exposant=.45, debut="plat", fin="plat")
        with m.miroir():
            for z in (3.3, 3.75, 4.15):
                m.bloc("bronze", (.42, -.79, z), (.08, .07, .08), n=6)
            tube(m, "cuir", [(.45, -.66, 4.3), (.62, -.3, 4.72), (.6, .35, 4.62), (.45, .62, 3.9)], .11, n=6)
        boite(m, "bronze", (0, -.83, 3.85), (.3, .08, .3), haut=(1, 0, 1), biseau=.2)
        # soufflet sanglé : deux joues de bois de fer, soufflets de cuir, tuyères
        for y, l in ((.72, .7), (1.02, .86), (1.3, .7)):
            L(m, [((0, y - .13, 3.75), l * .8, l * .85), ((0, y, 3.75), l, l * 1.05), ((0, y + .13, 3.75), l * .8, l * .85)], "cuir", n=9, debut="plat", fin="plat", cote=(1, 0, 0))
        revolution(m, ["fer", "bronze", "bronze"], [(.55, 0), (.55, .1), (.4, .18), (0, .18)], n=9, axe=(0, 1, 0), centre=(0, 1.4, 3.75))
        boite(m, "flamme", (0, 1.62, 3.75), (.3, .06, .3), haut=(1, 0, 1))
        with m.miroir():
            tube(m, "fer", [(.45, 1.15, 4.4), (.85, 1.1, 4.95), (1.0, .95, 5.45)], [.17, .17, .2], n=7, fin="plat")
            revolution(m, ["bronze", "flamme"], [(.24, 0), (.26, .16), (0, .12)], n=7, axe=(.25, -.2, 1), centre=(1.0, .95, 5.4))
    with m.art("Cou"):
        tube(m, "peau", [(0, 0, 4.55), (0, -.05, 4.95)], .3, n=8)
    # tête : mâchoire franche, grands yeux dorés, sourire en coin, cornes
    with m.art("Tete"):
        L(m, [((0, -.08, 4.82), .34, .34), ((0, -.1, 5.1), .66, .62), ((0, -.08, 5.5), .76, .7), ((0, -.02, 5.95), .66, .6), ((0, 0, 6.15), .35, .32)], "peau", n=10, exposant=.9)
        boite(m, "peau", (0, -.8, 5.3), (.17, .16, .24), biseau=.3)
        face(m, "sombre", [(-.3, -.76, 5.06), (.34, -.78, 5.13), (.22, -.79, 4.93), (-.18, -.78, 4.93)], (0, -1, 0))
        face(m, "ivoire", [(-.2, -.8, 5.04), (.25, -.81, 5.09), (.17, -.81, 5.0), (-.13, -.8, 4.99)], (0, -1, 0))
        m.crocs("ivoire", [(.2, -.8, 4.95)], (0, -.1, 1), .14, .05)
        with m.miroir():
            face(m, "sombre", [(.1, -.79, 5.36), (.56, -.73, 5.42), (.6, -.72, 5.72), (.12, -.81, 5.6)], (0, -1, 0))
            face(m, "flamme", [(.17, -.82, 5.42), (.46, -.79, 5.43), (.54, -.78, 5.66), (.18, -.83, 5.55)], (.1, -1, 0))
            face(m, "sombre", [(.28, -.845, 5.43), (.36, -.84, 5.43), (.36, -.84, 5.57), (.28, -.845, 5.57)], (0, -1, 0))
            tube(m, "sombre", [(.46, -.8, 5.66), (.68, -.72, 5.78), (.76, -.66, 5.93)], [.065, .05, 0], n=4, fin="pointe", cote=(0, 1, 0))
            m.bloc("sombre", (.34, -.77, 5.76), (.3, .09, .055), n=6, axe=(-.3, 0, 1))
            meche(m, "peau", (.7, -.1, 5.4), (1, .25, .3), .5, .17, .09)
            revolution(m, "flamme", [(0, -.08), (.11, 0), (0, .08)], n=6, axe=(1, 0, 0), centre=(.8, -.1, 5.15))
            # cornes courbes
            tube(m, "fer", [(.55, -.3, 5.95), (1.02, -.38, 6.18), (1.22, -.42, 6.55), (1.08, -.45, 6.9)], [.22, .18, .12, 0], n=6, fin="pointe", cote=(0, 1, 0))
            revolution(m, "bronze", [(.21, -.06), (.25, 0), (.21, .06)], n=8, axe=(1, -.15, .5), centre=(.88, -.36, 6.1))
        # bandeau de fer riveté
        L(m, [((0, -.04, 5.83), .76, .72), ((0, -.04, 6.08), .66, .62)], "fer", n=10, debut="rien", fin="rien")
        boite(m, "flamme", (0, -.77, 5.96), (.18, .1, .18), haut=(1, 0, 1))
        with m.miroir():
            m.bloc("bronze", (.42, -.65, 5.97), (.08, .08, .08), n=6)
        # chevelure de flammes : mèches montantes et rejetées en arrière, deux longues sur les côtés
        for base, d, lon, l in (((0, -.3, 6.05), (0, -.15, 1), .95, .3), ((0, .1, 6.1), (0, .45, 1), 1.15, .42), ((0, .5, 5.8), (0, 1, .5), 1.25, .42),
                                ((0, .65, 5.35), (0, .75, -.5), 1.1, .34)):
            meche(m, "flamme", base, d, lon, l, .2, leve=.2, cote=(1, 0, 0))
        with m.miroir():
            meche(m, "flamme", (.32, -.15, 6.05), (.3, .1, 1), .85, .26, .15, leve=.1)
            meche(m, "flamme", (.45, .3, 5.95), (.6, .7, .8), 1.05, .3, .16, leve=.25)
            meche(m, "flamme", (.62, .35, 5.45), (.55, .7, .1), .95, .28, .15, leve=.3)
            meche(m, "flamme", (.68, .0, 5.45), (.3, .1, -1), .95, .2, .13)
            meche(m, "flamme", (.4, .5, 5.0), (.3, .45, -1), .85, .26, .14)
    # bras musclés, épaulières, gantelets
    for c, s, coude, poignet in (("G", 1, (1.62, .05, 3.45), (1.7, -.6, 2.95)), ("D", -1, (-1.65, .05, 3.45), (-1.8, -.65, 3.1))):
        bras(m, c, (s * 1.15, 0, 4.25), coude, poignet, (.38, .28, .22), ("peau", "peau"))
        with m.art("Epaule" + c):
            m.bloc("fer", (s * 1.25, 0, 4.45), (.52, .55, .34), n=8, axe=(s * .45, 0, 1))
            m.bloc("bronze", (s * 1.35, 0, 4.7), (.22, .22, .14), n=6)
            m.corne("ivoire", [(s * 1.45, 0, 4.65), (s * 1.72, 0, 4.98)], .13)
        with m.art("Coude" + c):
            k, p = V(coude), V(poignet)
            L(m, [(k.lerp(p, .3), .34, .34), (k.lerp(p, .95), .33, .33)], "fer", n=8, debut="plat", fin="plat")
            L(m, [(k.lerp(p, .78), .37, .37), (k.lerp(p, .92), .37, .37)], "ivoire", n=8, debut="plat", fin="plat")
    # marteau double dans la main droite (-X), tête en haut
    with m.art("MainD"):
        bas, haut = V((-1.85, -.55, 1.7)), V((-2.1, -1.1, 5.1))
        axe = (haut - bas).normalized()
        poing(m, "bronze", (-1.88, -.73, 3.0), axe, (-.15, -.8, -.3), .32)
        tube(m, "cuir", [bas, haut], .13, n=7)
        revolution(m, "bronze", [(0, -.2), (.2, -.1), (.18, .05), (0, .15)], n=8, axe=axe, centre=bas)
        t = haut + axe * .15
        boite(m, "fer", t, (1.0, .9, .9), haut=axe, biseau=.18)
        for s in (-1, 1):
            revolution(m, ["bronze", "fer", "fer", "bronze"], [(.5, 0), (.58, .15), (.62, .45), (.56, .55), (0, .58)], n=8, axe=(s, 0, 0), centre=t + V((s * .42, 0, 0)))
        boite(m, "flamme", t + V((0, -.48, 0)), (.16, .08, .6), haut=axe, biseau=.2)
        boite(m, "flamme", t + V((0, -.49, .05)), (.5, .08, .14), haut=axe, biseau=.2)
        m.corne("bronze", [t + axe * .4, t + axe * .9], .18)
    # pince et lame rougie dans la main gauche (+X)
    with m.art("MainG"):
        poing(m, "bronze", (1.73, -.82, 2.85), (0, -1, -.05), (.1, -.7, -.5), .3)
        for s in (-1, 1):
            tube(m, "fer", [(1.73 + s * .18, -.2, 2.85), (1.73, -1.3, 2.85), (1.73 + s * .16, -1.75, 2.85)], .08, n=5)
        m.bloc("bronze", (1.73, -1.3, 2.85), (.13, .13, .16), n=6)
        L(m, [((1.73, -1.6, 2.85), .1, .16), ((1.8, -2.02, 3.14), .11, .3), ((1.9, -2.48, 3.6), .1, .27), ((1.96, -2.74, 4.0), 0, 0)], "flamme", n=6, debut="plat", fin="pointe")


THEME = "feu"
JEU = {"m1": "lame", "allure": "standard", "cone": {"variante": "souffle", "effet": "brulure"}, "charge": {"variante": "ruee"}}
