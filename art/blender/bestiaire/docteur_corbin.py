"""16 · Docteur Corbin (rare) : médecin de peste à bec, long manteau en plumes, encensoir fumant."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "docteur_corbin", "Bipede", 8, 6000, "rare"
ARTICULATIONS_EN_PLUS = {"Encensoir": "MainD"}
MATIERES = {
    "manteau": {"hex": "#3B3446", "matiere": "tissu"}, "manteau_sombre": {"hex": "#27232E", "matiere": "plume"},
    "doublure": {"hex": "#1E1C24", "matiere": "tissu"}, "masque": {"hex": "#E8DCC0", "matiere": "os"},
    "couture": {"hex": "#8A7458", "matiere": "cuir"}, "cuir": {"hex": "#7A5230", "matiere": "cuir"},
    "gant": {"hex": "#4A3426", "matiere": "cuir"}, "chapeau": {"hex": "#2A2630", "matiere": "tissu"},
    "rouge": {"hex": "#A8323A", "matiere": "tissu"}, "laiton": {"hex": "#B08A3E", "matiere": "metal"},
    "serre": {"hex": "#9A6E48", "matiere": "ecaille"}, "griffe": {"hex": "#3A2C24", "matiere": "os"},
    "liege": {"hex": "#A8835A", "matiere": "bois"}, "fiole": {"hex": "#B8C8C0", "matiere": "cristal"},
    "verre": {"hex": "#9CFF57", "matiere": "lueur"}, "fumee": {"hex": "#7FE040", "matiere": "lueur"},
}
Z = V((0, 0, 1))


def manteau_ton(f):
    return "doublure" if f.p.y < -0.35 and f.x < 0.32 and f.p.z < 3.7 else "manteau"


def modele(m):
    m.pivot("Racine", (0, 0, 3.3))
    m.pivot("Bassin", (0, 0, 3.6))
    m.pivot("Poitrine", (0, 0, 4.3))
    m.pivot("Cou", (0, 0, 5.6))
    m.pivot("Tete", (0, 0, 5.9))
    with m.art("Bassin"):
        L(m, [((0, 0.1, 4.2), .72, .55), ((0, .12, 3.3), 1.0, .78), ((0, .18, 2.45), 1.3, 1.02), ((0, .22, 1.85), 1.5, 1.2)], manteau_ton, n=16, debut="rien", fin="plat", exposant=.9)
        # ourlet en plumes déchiquetées, deux rangs
        for rang, (z, rx, ry, lg) in enumerate(((2.15, 1.38, 1.1, 1.05), (2.85, 1.16, .9, .8), (3.45, .98, .76, .65))):
            for k in range(18 if rang == 0 else 14):
                t = (k + rang * .5) / (18 if rang == 0 else 14) * math.tau
                o = V((math.cos(t), math.sin(t), 0))
                if o.y < -.9:
                    continue
                b = (o.x * rx, .18 + o.y * ry, z)
                meche(m, "manteau_sombre" if (k + rang) % 2 else "manteau", b, o * .28 - Z, lg * (1 + .3 * hasard(k, rang)), .25, .07, cote=(-o.y, o.x, 0), n=5)
        # pantalon
        with m.miroir():
            tube(m, "doublure", [(.42, 0, 3.0), (.55, -.05, 2.0), (.62, 0, 1.3)], [.36, .27, .2], n=7)
    with m.art("Poitrine"):
        L(m, [((0, .05, 4.05), .72, .55), ((0, 0, 4.7), .85, .6), ((0, 0, 5.3), 1.02, .62), ((0, 0, 5.7), .62, .45)], "manteau", n=12, exposant=.85)
        L(m, [((0, -.44, 4.05), .48, .2), ((0, -.44, 4.8), .55, .2), ((0, -.42, 5.3), .42, .2)], "doublure", n=8)
        for z in (4.4, 4.75, 5.1):
            m.bloc("laiton", (0, -.67, z), (.08, .05, .08))
        # ceintures et bandoulière
        for z, r, rr in ((4.12, .76, .60), (3.88, .80, .63)):
            tube(m, "cuir", [(math.cos(k / 14 * math.tau) * r, .05 + math.sin(k / 14 * math.tau) * rr, z + .04 * math.sin(k)) for k in range(15)], .1, n=6)
        boite(m, "laiton", (0, -.66, 4.12), (.34, .1, .28))
        tube(m, "cuir", [(.82, -.2, 5.45), (.3, -.66, 4.9), (-.3, -.68, 4.4), (-.78, -.35, 4.0)], .1, n=6)
        boite(m, "laiton", (.12, -.73, 4.73), (.22, .08, .24))
        boite(m, "cuir", (-.55, -.68, 3.82), (.38, .28, .48))
        boite(m, "cuir", (0, .72, 4.2), (1.0, .35, .75))
        # fioles en bandoulière
        for i, (x, y, z) in enumerate(((.42, -.76, 3.72), (.7, -.62, 3.66), (.58, -.72, 4.3), (-.4, .93, 3.8), (.3, .93, 3.8))):
            r = "verre" if i % 2 == 0 else "fiole"
            revolution(m, [r, r, "fiole", "liege"], [(0, -.24), (.16, -.14), (.15, .06), (.07, .16), (.09, .28)], n=8, centre=(x, y, z))
        # col relevé
        with m.miroir():
            m.plaque("manteau_sombre", [(.12, -.55, 5.35), (.85, -.45, 5.55), (.95, -.1, 6.05), (.45, -.42, 5.8)], .1)
            meche(m, "manteau_sombre", (.85, .1, 5.6), (.9, .2, -.5), .8, .3, .09)
            meche(m, "manteau", (.75, .3, 5.5), (.5, .5, -.8), .9, .3, .09)
    with m.art("Tete"):
        L(m, [((0, .5, 6.3), .42, .46), ((0, .15, 6.4), .72, .72), ((0, -.35, 6.4), .68, .68), ((0, -.62, 6.3), .46, .45)], "masque", n=12)
        L(m, [((0, .45, 6.2), .66, .6), ((0, .62, 6.0), .5, .5)], "doublure", n=10)
        # bec long, recourbé
        bec = courbe([((0, -.55, 6.2), .44, .38), ((0, -1.15, 6.1), .32, .3), ((0, -1.75, 5.85), .2, .2), ((0, -2.15, 5.45), .07, .09), ((0, -2.25, 5.2), 0, 0)], k=2)
        L(m, bec, "masque", n=10, debut="rien", fin="pointe")
        tube(m, "couture", [(0, -.7, 6.6), (0, -1.15, 6.41), (0, -1.75, 6.07), (0, -2.14, 5.58)], .035, n=5)
        for y, z, h in ((-.95, 6.46, .1), (-1.3, 6.32, .09), (-1.65, 6.12, .08)):
            tube(m, "couture", [(-.14, y, z - h * .6), (0, y, z + .04), (.14, y, z - h * .6)], .03, n=4)
        # lunettes rondes
        with m.miroir():
            c, a = V((.37, -.9, 6.58)), V((.28, -1, .05)).normalized()
            revolution(m, ["laiton", "laiton", "laiton"], [(.34, -.28), (.36, .02), (.3, .1), (.24, .03)], n=10, centre=c, axe=a)
            revolution(m, "verre", [(.24, .02), (.15, .07), (0, .09)], n=10, centre=c, axe=a)
            tube(m, "cuir", [(.65, -.75, 6.58), (.74, -.2, 6.55), (.6, .42, 6.5)], .09, n=5)
        # chapeau à large bord, bande rouge
        revolution(m, ["chapeau", "chapeau", "chapeau", "rouge", "chapeau", "chapeau", "chapeau"],
                   [(.7, 6.86), (1.7, 6.88), (1.68, 7.02), (.92, 7.08), (.86, 7.38), (.8, 7.88), (.55, 8.0), (0, 7.98)], n=22, centre=(0, .05, 0))
    bras(m, "G", (.95, .05, 5.4), (1.42, .1, 4.35), (1.55, -.2, 3.45), (.34, .24, .19), ("manteau", "manteau_sombre"), evase=.12, bord="cuir")
    bras(m, "D", (-.95, .05, 5.4), (-1.65, -.1, 4.7), (-2.15, -.8, 4.6), (.34, .24, .19), ("manteau", "manteau_sombre"), evase=.12, bord="cuir")
    with m.art("MainG"):
        main_ouverte(m, "gant", (1.56, -.23, 3.38), (.05, -.2, -1), (1, -.2, 0), .28, ongles="griffe")
    with m.art("MainD"):
        poing(m, "gant", (-2.25, -.98, 4.56), (1, -.2, 0), (-.3, -1, 0), .28)
        revolution(m, "laiton", [(.13, -.04), (.19, 0), (.13, .04), (.13, -.04)], n=10, centre=(-2.25, -.98, 4.22), axe=(0, 1, 0))
    m.pivot("Encensoir", (-2.25, -.98, 4.3))
    with m.art("Encensoir"):
        c = V((-2.25, -.98, 2.65))
        for dx, dy in ((.45, 0), (-.22, .39), (-.22, -.39)):
            for i in range(5):
                p = V((c.x + dx * i / 6, c.y + dy * i / 6, 4.12 - i * .2))
                revolution(m, "laiton", [(.05, -.02), (.085, 0), (.05, .02), (.05, -.02)], n=4, centre=p, axe=(0, 1, 0) if i % 2 else (1, 0, 0))
        revolution(m, ["laiton"] * 9, [(0, -.62), (.34, -.6), (.2, -.46), (.55, -.2), (.6, .05), (.52, .1), (.46, .34), (.24, .56), (.1, .6), (0, .72)], n=14, centre=c)
        for k in range(8):
            t = k / 8 * math.tau
            o = V((math.cos(t), math.sin(t), 0))
            m.bloc("verre", c + o * .47 + Z * .24, (.08, .08, .11), n=5, k=1)
        for k, (dx, dy, dz, r) in enumerate(((.55, -.1, .15, .2), (.72, .1, .48, .17), (.62, .05, .86, .13), (-.55, -.15, .22, .18), (-.72, 0, .58, .14),
                                              (.15, -.6, -.05, .15), (-.62, -.1, -.3, .13), (.75, -.05, -.25, .15), (-.55, 0, .98, .09), (.45, 0, 1.2, .08))):
            m.bloc("fumee", c + V((dx, dy, dz)), (r, r * .85, r), bruit=.3)
        for s, ph in ((1, 0), (-1, 2)):
            tube(m, "fumee", [c + V((s * (.45 + .25 * math.sin(i * 1.4 + ph)), -.12, -.15 + i * .28)) for i in range(5)], [.05, .12, .1, .07, .02], n=6)
    m.pivot2("Hanche", (.45, 0, 3.0))
    m.pivot2("Genou", (.58, -.05, 2.0))
    m.pivot2("Pied", (.64, 0, .7))
    with m.miroir():
        with m.art("GenouG"):
            tube(m, "serre", [(.6, 0, 1.55), (.66, .14, .95), (.66, -.05, .3)], [.17, .15, .14], n=7)
            for k in range(5):
                meche(m, "manteau_sombre", (.6 + .16 * math.cos(k * 1.26), .16 * math.sin(k * 1.26), 1.6), (.2 * math.cos(k * 1.26), .2 * math.sin(k * 1.26), -1), .45, .12, .05)
        with m.art("PiedG"):
            for dx, dy in ((-.45, -.75), (.05, -.95), (.55, -.7), (.05, .6)):
                e = V((.66 + dx, dy - .05, .14))
                tube(m, "serre", [(.66, -.05, .3), V((.66, -.05, .24)).lerp(e, .55) + Z * .08, e], [.15, .13, .09], n=6)
                m.griffe("griffe", e, (dx, dy, 0), .28, .085)


THEME = "poison"
COULEURS_EFFET = ((156, 255, 87), (222, 255, 190))
JEU = {"m1": "ecrasement", "allure": "standard", "cone": {"variante": "souffle", "effet": "poison"}, "charge": {"variante": "bond"}}
