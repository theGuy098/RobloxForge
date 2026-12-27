"""Taupe mineuse (fiche 46) : boule brune trapue, mains-pelles, casque à bougie, museau rose, sac de minerai."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "taupe_mineuse", "Bipede", 5, 4200, "commun"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "brun": {"hex": "#6B4C3B", "matiere": "poil"},
    "beige": {"hex": "#A87C5F", "matiere": "poil"},
    "jaune": {"hex": "#F2B134", "matiere": "metal"},
    "acier": {"hex": "#5A6270", "matiere": "metal"},
    "clair": {"hex": "#AEB6C2", "matiere": "metal"},
    "cuir": {"hex": "#4A3022", "matiere": "cuir"},
    "rose": {"hex": "#E58F8F", "matiere": "peau"},
    "sombre": {"hex": "#1E1512", "matiere": "cuir"},
    "ivoire": {"hex": "#FFF4DC", "matiere": "os"},
    "rouge": {"hex": "#B5483A", "matiere": "tissu"},
    "cire": {"hex": "#F3E6C4", "matiere": "os"},
    "flamme": {"hex": "#FFE66D", "matiere": "lueur"},
    "braise": {"hex": "#FF9B2E", "matiere": "lueur"},
}


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Bassin", (0, 0, 1.0))
    m.pivot("Poitrine", (0, 0, 1.7))
    m.pivot("Cou", (0, -.05, 2.5))
    m.pivot("Tete", (0, -.1, 2.65))
    m.pivot2("Epaule", (1.25, -.1, 2.25))
    m.pivot2("Coude", (1.85, -.3, 1.85))
    m.pivot2("Main", (2.1, -.65, 1.45))
    m.pivot2("Hanche", (.7, 0, 1.0))
    m.pivot2("Genou", (.75, -.1, .68))
    m.pivot2("Pied", (.78, -.15, .38))
    with m.art("Bassin"):
        L(m, [((0, 0, .55), .7, .6), ((0, 0, .95), 1.35, 1.2), ((0, 0, 1.5), 1.55, 1.38), ((0, 0, 1.95), 1.5, 1.33)],
          lambda f: "brun", n=14, cote=(1, 0, 0), debut="rond", fin="rien")
    with m.art("Poitrine"):
        L(m, [((0, 0, 1.9), 1.52, 1.35), ((0, 0, 2.4), 1.38, 1.22), ((0, -.02, 2.85), 1.1, .98)], "brun", n=14, debut="rien", fin="rond")
        m.bloc("beige", (0, -.95, 1.5), (1.08, .68, 1.08), n=12, k=5)
        for x, z, dx in ((0, 2.35, 0), (.45, 2.3, .4), (-.45, 2.3, -.4)):
            meche(m, "beige", (x, -1.27, z), (dx, -.25, -1), .55, .22, .1)
        # bretelles et ceinture
        with m.miroir():
            tube(m, "cuir", [(.85, .9, 2.7), (1.08, -.1, 2.85), (1.05, -.95, 2.35), (.95, -1.25, 1.6)], .13, n=5)
            m.bloc("jaune", (1.05, -1.02, 2.2), (.18, .1, .18), n=5)
        # sac de minerai et gemmes
        L(m, [((0, 1.3, 1.25), .75, .45), ((0, 1.6, 1.7), 1.1, .72), ((0, 1.65, 2.5), 1.02, .66), ((0, 1.45, 2.95), .7, .35)], "cuir", n=8, exposant=.8)
        boite(m, "brun", (0, 2.3, 2.25), (1.2, .2, .55))
        m.bloc("jaune", (0, 2.42, 2.05), (.18, .1, .2), n=5)
        for x, y, z, dx, dy, h, r in ((-.55, 1.5, 2.9, -.4, .2, .85, .26), (.05, 1.65, 3.0, 0, .35, 1.05, .3), (.6, 1.5, 2.9, .45, .1, .8, .25),
                                      (.3, 1.85, 2.85, .2, .7, .6, .2), (-.3, 1.95, 2.8, -.25, .7, .6, .2)):
            b, d = V((x, y, z - .15)), V((dx, dy, 1)).normalized()
            m.loft([(b, r, r), (b + d * h * .7, r * .95, r * .95), (b + d * h, 0, 0)], "jaune" if h > .7 else "clair", n=5, debut="rien", fin="pointe")
    with m.art("Cou"):          # foulard de mineur
        tube(m, "rouge", [(math.cos(a / 14 * math.tau) * 1.22, -.15 + math.sin(a / 14 * math.tau) * 1.12, 2.35 - .18 * max(0, -math.sin(a / 14 * math.tau))) for a in range(15)], .16, n=6)
        m.plaque("rouge", [(-.42, -1.35, 2.12), (.42, -1.35, 2.12), (0, -1.66, 1.55)], .1)
    with m.miroir():
        with m.art("Poitrine"):
            for z, y, x in ((2.55, .7, 1.05), (1.9, .55, 1.4), (2.2, -.5, 1.3)):
                meche(m, "brun", (x, y, z), (.5, .5, -.7), .6, .26, .14)
        with m.art("Bassin"):
            for z, y, x in ((1.6, -.6, 1.4), (1.35, .4, 1.5), (1.0, -.5, 1.28), (1.5, 1.1, 1.0), (1.0, .8, 1.05)):
                meche(m, "brun", (x, y, z), (.4, .2, -.8), .6, .28, .15)
    with m.art("Tete"):
        # visage : crâne avancé, gros museau, nez rose
        L(m, [((0, -.45, 2.75), 1.2, .85), ((0, -1.0, 2.75), 1.08, .8), ((0, -1.4, 2.65), .72, .58)], "brun", n=10)
        L(m, [((0, -1.2, 2.45), .72, .48), ((0, -1.75, 2.45), .5, .37), ((0, -2.1, 2.52), .28, .24)], "beige", n=8)
        m.bloc("rose", (0, -2.2, 2.6), (.34, .24, .27), n=8)
        with m.miroir():
            m.bloc("sombre", (.12, -2.42, 2.58), (.07, .04, .07), n=5)
            m.bloc("sombre", (.5, -1.42, 3.03), (.21, .14, .23), n=8)
            m.bloc("ivoire", (.56, -1.57, 3.11), (.07, .035, .08), n=5)
            tube(m, "brun", [(.2, -1.47, 3.28), (.55, -1.48, 3.38), (.85, -1.3, 3.25)], [.08, .11, .05], n=5)
            for dz, z2 in ((.05, .22), (-.1, -.08)):
                tube(m, "ivoire", [(.4, -1.82, 2.45 + dz), (1.35, -1.8, 2.45 + z2)], [.035, .008], n=3)
            boite(m, "ivoire", (.13, -1.88, 2.06), (.21, .1, .34))
            m.bloc("rose", (1.12, -.6, 3.1), (.18, .2, .24), n=6)
        tube(m, "sombre", [(-.34, -1.78, 2.2), (0, -1.92, 2.24), (.34, -1.78, 2.2)], .05, n=4)
        # casque de mineur à rebord
        revolution(m, ["acier", "acier", "jaune", "jaune", "jaune", "jaune"],
                   [(1.2, -.06), (1.6, -.06), (1.55, .12), (1.17, .18), (1.1, .65), (.72, 1.03), (0, 1.17)],
                   n=18, axe=(0, .08, 1), centre=(0, -.35, 3.38))
        tube(m, "acier", [(0, -1.45, 3.75), (0, -1.0, 4.36), (0, -.35, 4.6), (0, .35, 4.38), (0, .8, 3.75)], .1, n=4)
        # bougie sur sa coupelle, devant le casque
        revolution(m, "acier", [(0, 0), (.36, .05), (.42, .18), (.3, .14), (0, .12)], n=10, centre=(0, -1.72, 3.72))
        boite(m, "acier", (0, -1.55, 3.74), (.22, .4, .12))
        tube(m, "cire", [(0, -1.72, 3.82), (0, -1.72, 4.42)], [.2, .19], n=8, debut="plat", fin="plat")
        m.bloc("cire", (.16, -1.82, 4.2), (.07, .07, .16), n=5)
        tube(m, "sombre", [(0, -1.72, 4.4), (0, -1.72, 4.55)], .035, n=3)
        L(m, [((0, -1.72, 4.5), .08, .08), ((0, -1.72, 4.65), .19, .19), ((0, -1.72, 4.85), .11, .11), ((0, -1.72, 5.08), 0, 0)], "braise", n=6, fin="pointe")
        m.bloc("flamme", (0, -1.83, 4.67), (.11, .1, .17), n=6)
    with m.miroir():
        with m.art("EpauleG"):
            tube(m, "brun", [(1.15, -.1, 2.3), (1.55, -.15, 2.15), (1.85, -.3, 1.85)], [.5, .45, .34], n=7)
        with m.art("CoudeG"):
            tube(m, "brun", [(1.85, -.3, 1.85), (2.1, -.65, 1.45)], [.36, .34], n=7)
        with m.art("MainG"):
            tube(m, "cuir", [(2.04, -.56, 1.55), (2.18, -.78, 1.3)], [.45, .47], n=8)
            # pelle : large lame d'acier bordée de griffes
            cont = [(1.75, -.8, 1.35), (2.65, -.75, 1.45), (3.05, -1.0, .95), (2.9, -1.2, .5), (2.05, -1.3, .42), (1.65, -1.1, .85)]
            m.plaque("acier", cont, .24)
            tube(m, "clair", cont + [cont[0]], .09, n=4)
            tube(m, "rose", [(2.2, -.85, 1.3), (2.35, -1.2, .85)], [.25, .2], n=6)
            for x, y, z in ((1.82, -1.18, .68), (2.18, -1.3, .45), (2.55, -1.26, .48), (2.9, -1.17, .58)):
                m.griffe("clair", (x, y, z), ((x - 2.3) * .3, -.35, -.75), .55, .16, chute=.1)
        with m.art("HancheG"):
            tube(m, "brun", [(.7, 0, 1.05), (.75, -.1, .68)], [.48, .4], n=7)
        with m.art("GenouG"):
            tube(m, "brun", [(.75, -.1, .7), (.78, -.15, .36)], [.4, .34], n=7)
        with m.art("PiedG"):
            m.patte("rose", (.85, -.55, 0), .48, .8, .45, griffes="ivoire", doigts=3, gl=.32)


THEME = "sable"
JEU = {"m1": "griffes", "allure": "trot", "cone": {"variante": "balayage", "effet": "repousse"}, "charge": {"variante": "ruee"}}
