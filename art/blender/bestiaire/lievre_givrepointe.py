"""Lièvre givrepointe (fiche 101) : petit lièvre nerveux, longues oreilles finies en lames de glace, dents de sabre."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "lievre_givrepointe", "Quadrupede", 5.5, 4300, "commun"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "neige": {"hex": "#F4F8FB", "matiere": "poil"},
    "pale": {"hex": "#C5D8E8", "matiere": "poil"},
    "bleu": {"hex": "#7FA7C9", "matiere": "poil"},
    "nuit": {"hex": "#3C5A78", "matiere": "cuir"},
    "glace": {"hex": "#9FF3FF", "matiere": "cristal"},
    "eclat": {"hex": "#9FF3FF", "matiere": "lueur"},
    "rose": {"hex": "#F28C8C", "matiere": "peau"},
    "oeil": {"hex": "#4F86C6", "matiere": "cuir"},
    "ivoire": {"hex": "#FFFFFF", "matiere": "os"},
}


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, .8, 1.5)), ("Colonne", (0, .35, 1.6)), ("Poitrine", (0, -.15, 1.7)),
                 ("Cou", (0, -.4, 2.1)), ("Tete", (0, -.6, 2.45)), ("Machoire", (0, -1.0, 2.2)), ("Queue1", (0, 1.4, 1.7)), ("Queue2", (0, 1.65, 1.85))):
        m.pivot(n, p)
    for n, q in (("EpauleAv", (.42, -.45, 1.4)), ("CoudeAv", (.45, -.6, .8)), ("PatteAv", (.46, -.7, .3)),
                 ("HancheAr", (.65, .7, 1.35)), ("GenouAr", (.82, .25, .8)), ("PatteAr", (.78, .85, .3))):
        m.pivot2(n, q)

    robe = lambda f: "neige" if f.h < .25 else "pale"
    with m.art("Poitrine"):
        m.loft(courbe([((0, -.75, 1.6), .45, .5), ((0, -.4, 1.65), .74, .76), ((0, .15, 1.65), .72, .72)], k=2), robe, n=10)
    with m.art("Colonne"):
        m.loft([((0, .05, 1.65), .71, .71), ((0, .45, 1.65), .73, .74), ((0, .75, 1.65), .75, .76)], robe, n=10)
    with m.art("Bassin"):
        m.loft(courbe([((0, .6, 1.65), .76, .77), ((0, 1.05, 1.65), .86, .86), ((0, 1.5, 1.55), .55, .55)], k=2), robe, n=10)
    with m.miroir():
        for art, y, z, x in (("Poitrine", -.2, 1.9, .68), ("Colonne", .4, 2.0, .68), ("Bassin", 1.0, 2.1, .72)):
            with m.art(art):
                meche(m, "pale", (x, y, z), (.3, 1, -.25), .75, .24, .1, cote=(0, .25, 1), n=4)
                meche(m, "neige", (x, y - .05, z - .55), (.3, 1, -.35), .65, .22, .09, cote=(0, .35, 1), n=4)
    with m.art("Poitrine"):
        for x, z, lg in ((0, 1.6, .85), (.3, 1.65, .7), (-.3, 1.65, .7)):
            meche(m, "neige", (x, -.85, z), (x * .25, -.45, -1), lg, .24, .12, n=4)
    with m.art("Cou"):
        m.loft([((0, -.4, 1.8), .55, .55), ((0, -.6, 2.3), .5, .5)], "neige", n=10)

    with m.art("Tete"):
        m.loft(courbe([((0, -.15, 2.75), .45, .45), ((0, -.55, 2.82), .84, .74), ((0, -1.05, 2.72), .78, .66), ((0, -1.4, 2.52), .46, .38)], k=2),
               lambda f: "pale" if f.h > .55 else "neige", n=12)
        with m.miroir():
            # joues et babines rondes
            m.bloc("neige", (.22, -1.42, 2.4), (.28, .22, .2), n=8)
            m.oeil((.45, -1.3, 2.89), (.4, -.9, .12), .27, .25, incl=.28, iris="oeil", contour="nuit", pupille="nuit", reflet="ivoire", fente=False, cerne=1.25)
            tube(m, "bleu", [(.14, -1.38, 3.12), (.46, -1.33, 3.27), (.76, -1.05, 3.3)], [.05, .08, .03], n=5)
            # touffes des joues
            for z, lg, role in ((2.75, .8, "pale"), (2.5, .95, "neige"), (2.25, .7, "neige")):
                meche(m, role, (.65, -.75, z), (.9, .35, (z - 2.6) * .9), lg, .22, .1, cote=(0, -.3, 1), n=4)
            # moustaches
            for dz in (.05, -.08):
                tube(m, "bleu", [(.35, -1.55, 2.42 + dz), (.85, -1.55, 2.45 + dz * 3), (1.1, -1.4, 2.4 + dz * 4)], [.022, .018, .006], n=4)
            # dent de sabre
            m.corne("glace", [(.22, -1.48, 2.3), (.27, -1.62, 1.98), (.27, -1.62, 1.68), (.23, -1.5, 1.4)], .13, n=6)
            # longues oreilles : blanche, rose devant, lame de glace au bout
            m.loft([((.34, -.55, 3.3), .2, .17), ((.46, -.45, 3.9), .34, .14), ((.57, -.33, 4.5), .32, .12), ((.66, -.22, 4.95), .18, .09)], "neige", n=8, debut="rond", fin="rond")
            m.loft([((.37, -.71, 3.45), .1, .04), ((.47, -.6, 3.95), .21, .05), ((.56, -.47, 4.45), .19, .05), ((.62, -.36, 4.75), 0, 0)], "rose", n=6, debut="rond", fin="pointe")
            m.loft([((.64, -.25, 4.75), .2, .11), ((.71, -.18, 5.05), .29, .08), ((.83, -.04, 5.9), 0, 0)], "glace", n=4, debut="rond", fin="pointe")
            m.loft([((.66, -.3, 4.9), .04, .06), ((.73, -.2, 5.2), .05, .07), ((.8, -.08, 5.65), 0, 0)], "eclat", n=4, debut="rond", fin="pointe")
            m.corne("glace", [(.74, -.2, 4.8), (1.05, -.1, 5.1), (1.15, .0, 5.45)], .11, n=4)
        m.bloc("rose", (0, -1.62, 2.54), (.13, .08, .09), n=8)
        tube(m, "nuit", [(0, -1.62, 2.46), (0, -1.6, 2.34)], .025, n=4)
        for x, lg in ((0, .6), (.22, .45), (-.22, .45)):
            meche(m, "neige", (x, -.95, 3.42), (x, -.35, .75), lg, .16, .09, n=4)
    with m.art("Machoire"):
        m.loft([((0, -.95, 2.2), .36, .17), ((0, -1.3, 2.13), .26, .13), ((0, -1.46, 2.15), .15, .09)], "neige", n=8)
        boite(m, "ivoire", (0, -1.52, 2.24), (.2, .07, .18), biseau=.2)

    with m.miroir():
        # pattes avant fines
        with m.art("EpauleAvG"):
            m.loft([((.4, -.45, 1.55), .25, .3), ((.45, -.58, .85), .25, .26)], "neige", n=8)
        with m.art("CoudeAvG"):
            m.loft([((.45, -.58, .9), .26, .26), ((.46, -.7, .25), .22, .23)], "neige", n=8)
            meche(m, "pale", (.55, -.5, .9), (.3, .8, -.3), .45, .13, .07, n=4)
        with m.art("PatteAvG"):
            m.patte("pale", (.46, -.82, 0), .46, .6, .36, griffes="glace", doigts=3, gl=.16)
        # grandes pattes arrière
        with m.art("HancheArG"):
            m.loft(courbe([((.56, 1.0, 1.55), .26, .4), ((.72, .72, 1.3), .4, .66), ((.82, .35, .85), .24, .3)], k=2), lambda f: "pale" if f.h > -.2 else "bleu", n=10)
            meche(m, "bleu", (1.0, .85, 1.45), (.2, 1, -.3), .6, .22, .09, n=4)
        with m.art("GenouArG"):
            m.loft([((.82, .35, .9), .22, .26), ((.8, .9, .4), .19, .2), ((.78, .85, .28), .18, .18)], "bleu", n=8)
        with m.art("PatteArG"):
            m.loft(courbe([((.78, 1.05, .28), .24, .24), ((.8, .35, .22), .3, .22), ((.82, -.3, .2), .33, .2)], k=2), lambda f: "bleu" if f.h < -.2 else "pale", n=10, fin="rond")
            for dx in (-.19, 0, .19):
                m.bloc("neige", (.82 + dx, -.42, .17), (.11, .17, .15), n=6)
                m.griffe("glace", (.82 + dx, -.54, .16), (dx * .2, -1, -.1), .24, .065)

    # queue en pompon à éclats
    with m.art("Queue1"):
        m.bloc("neige", (0, 1.72, 1.85), (.42, .4, .42), n=10, bruit=.12)
    with m.art("Queue2"):
        for d in ((0, 1, .5), (.7, .7, .3), (-.7, .7, .3), (0, .5, 1), (0, .9, -.4)):
            d = V(d).normalized()
            m.corne("glace", [V((0, 1.75, 1.85)) + d * .25, V((0, 1.75, 1.85)) + d * .78], .12, n=4)
    # cristaux de croupe
    for art, x, y, z, L, r in (("Bassin", 0, 1.05, 2.4, .7, .17), ("Bassin", .35, 1.25, 2.25, .5, .12), ("Bassin", -.35, 1.25, 2.25, .5, .12), ("Colonne", 0, .45, 2.3, .45, .12)):
        with m.art(art):
            m.corne("glace", [(x, y, z - .1), (x * 1.4, y + .2, z + L)], r, n=5)
    m.fermer()


THEME = "glace"
JEU = {"m1": "coup_queue", "allure": "bondissant", "cone": {"variante": "balayage", "effet": "gel"}, "charge": {"variante": "bond"}}
