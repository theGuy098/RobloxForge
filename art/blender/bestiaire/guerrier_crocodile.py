"""Anubarak sobek (fiche 38) : dieu crocodile de guerre, gueule ouverte, némès rayé, disque solaire à plumes, deux khépesh géants, cape rouge."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "guerrier_crocodile", "BipedeBestial", 12, 10500, "boss"
ARTICULATIONS_EN_PLUS = {"Queue": "Bassin"}
MATIERES = {
    "vert": {"hex": "#2C8062", "matiere": "ecaille"},
    "fonce": {"hex": "#1F6F55", "matiere": "ecaille"},
    "ventre": {"hex": "#EAD9B0", "matiere": "ecaille"},
    "or": {"hex": "#E4B94A", "matiere": "metal"},
    "bleu": {"hex": "#243B6B", "matiere": "tissu"},
    "lin": {"hex": "#EAD9B0", "matiere": "tissu"},
    "rouge": {"hex": "#C4432B", "matiere": "tissu"},
    "soleil": {"hex": "#D8502C", "matiere": "metal"},
    "gemme": {"hex": "#53E0C0", "matiere": "lueur"},
    "cuir": {"hex": "#6B3F26", "matiere": "cuir"},
    "oeil": {"hex": "#FFD22E", "matiere": "peau"},
    "bouche": {"hex": "#8E2F2A", "matiere": "peau"},
    "sombre": {"hex": "#1C2620", "matiere": "cuir"},
    "ivoire": {"hex": "#F6F0DA", "matiere": "os"},
}


def raye(f):
    return "or" if int(f.i) % 2 else "bleu"


def gemme(m, c, r, axe=(0, -1, 0), role="gemme"):
    revolution(m, role, [(0, -r * .4), (r, 0), (r * .6, r * .55), (0, r * .65)], n=8, axe=axe, centre=c)


def khepesh(m, s):
    """Grande lame en faucille : fil turquoise luisant, plat doré, poignée gainée. Plan de face, ventre vers l'extérieur."""
    x0, y = 3.8 * s, -1.15
    tube(m, "cuir", [(x0, y, 3.3), (x0, y, 4.85)], .19, n=8)
    for z in (3.45, 3.85, 4.25):
        L(m, [((x0, y, z), .23, .23), ((x0, y, z + .14), .23, .23)], "bleu", n=8, debut="plat", fin="plat", cote=(1, 0, 0))
    m.bloc("or", (x0, y, 3.18), (.3, .3, .24), n=8)
    gemme(m, (x0, y - .28, 3.18), .14)
    boite(m, "or", (x0, y, 4.95), (.9, .48, .28))
    ligne = [(0, 5.0, .2), (0, 5.8, .18), (.25, 6.35, .26), (.85, 6.9, .42), (1.2, 7.7, .52), (1.15, 8.6, .52), (.65, 9.4, .44), (-.05, 9.85, .28), (-.6, 9.9, .02)]
    pts = [V((x0 + dx * s, y, z)) for dx, z, _ in ligne]
    L(m, courbe([(p, w, .075) for p, (_, _, w) in zip(pts, ligne)], k=2), "gemme", n=6, cote=(s, 0, 0), debut="plat", fin="pointe")
    dedans = []
    for i, (p, (_, _, w)) in enumerate(zip(pts, ligne)):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        n = V((d.z, 0, -d.x)) * (-s)
        dedans.append(p + n * w * .28)
    L(m, courbe([(p, w * .72, .13) for p, (_, _, w) in zip(dedans[:-1], ligne[:-1])], k=2), "or", n=6, cote=(s, 0, 0), debut="plat", fin="pointe")


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, .2, 3.6)), ("Poitrine", (0, .2, 5.0)), ("Cou", (0, .1, 7.0)), ("Tete", (0, 0, 7.9)), ("Queue", (0, 1.0, 3.3))):
        m.pivot(n, p)
    # jambes courtes et épaisses, pieds griffus
    for c, s in (("G", 1), ("D", -1)):
        jambe(m, c, (1.0 * s, .2, 3.5), (1.45 * s, -.25, 2.05), (1.6 * s, .2, .75), (.68, .55, .46), ("vert", "vert", "fonce"), (.68, 1.75, .62), pointe=(.18 * s, -1, 0))
        with m.art("Pied" + c):
            for dx in (-.4, 0, .4):
                m.griffe("ivoire", (1.6 * s + dx + .22 * s, -.95, .28), (.18 * s, -1, 0), .5, .16)
        with m.art("Genou" + c):
            L(m, [((1.52 * s, .06, 1.15), .62, .62), ((1.56 * s, .14, .9), .58, .58)], "or", n=10, debut="plat", fin="plat", cote=(1, 0, 0))
            gemme(m, (1.54 * s, -.55, 1.02), .15)
    # pagne, ceinture à gemme, tablier bleu et or
    with m.art("Bassin"):
        L(m, [((0, .2, 2.3), 2.35, 1.32), ((0, .22, 3.1), 1.95, 1.16), ((0, .2, 4.0), 1.38, .95)], "lin", n=14, debut="plat", cote=(1, 0, 0))
        L(m, [((0, .2, 2.3), 2.4, 1.36), ((0, .2, 2.56), 2.3, 1.31)], "or", n=14, debut="plat", fin="plat", cote=(1, 0, 0))
        L(m, [((0, .2, 3.8), 1.55, 1.08), ((0, .2, 4.3), 1.5, 1.05)], "or", n=14, debut="plat", fin="plat", cote=(1, 0, 0))
        for k in range(-4, 5):
            a = -math.pi / 2 + k * .32
            boite(m, "bleu", (1.56 * math.cos(a), .2 + 1.09 * math.sin(a), 4.05), (.2, .12, .34), avant=(math.cos(a), math.sin(a), 0))
        gemme(m, (0, -.95, 4.02), .38)
        for x, w, role, y in ((0, .62, "or", -1.12), (0, .46, "bleu", -1.2)):
            m.plaque(role, [(-w, y + .15, 3.75), (w, y + .15, 3.75), (w * .85, y - .36, 1.8), (0, y - .38, 1.35), (-w * .85, y - .36, 1.8)], .14)
        for z in (3.2, 2.65, 2.1):
            boite(m, "or", (0, -1.32 - (3.75 - z) * .26, z), (.74, .1, .13))
        with m.miroir():
            for i, a in enumerate((-1.15, -.75, -.35, .1)):
                p = V((1.92 * math.cos(a), .2 + 1.2 * math.sin(a), 3.2))
                meche(m, "lin", p, (math.cos(a) * .22, math.sin(a) * .22, -1), 1.2, .26, .08, cote=(-math.sin(a), math.cos(a), 0), n=5)
    # queue de crocodile au sol, crêtes
    with m.art("Queue"):
        chemin = [(0, .9, 3.2), (.05, 2.1, 2.2), (.25, 3.1, 1.15), (.75, 3.9, .55), (1.55, 4.3, .4), (2.4, 4.2, .35), (3.1, 3.75, .3)]
        ray = [.95, .85, .68, .52, .38, .24, .03]
        L(m, courbe([(p, r, r * .85) for p, r in zip(chemin, ray)], k=2), "vert", n=10, cote=(1, 0, 0))
        for i in range(1, 6):
            p, r = V(chemin[i]), ray[i]
            d = (V(chemin[i + 1]) - V(chemin[i - 1])).normalized()
            for f in (0, .5):
                q = p + d * f * .7
                m.corne("fonce", [q + V((0, 0, r * .65)), q + d * .2 + V((0, 0, r * .85 + .42))], .2 - f * .06, n=4)
    # torse massif, ventre clair en bandes, pectoral à perles
    with m.art("Poitrine"):
        L(m, courbe([((0, .2, 4.1), 1.35, .95), ((0, .15, 5.0), 1.5, 1.08), ((0, .15, 6.0), 2.0, 1.35), ((0, .2, 6.8), 2.05, 1.3), ((0, .2, 7.35), 1.1, .8)], k=3), "vert", n=16, cote=(1, 0, 0))
        for i, (z, y, w) in enumerate(((4.55, -.84, 1.55), (5.0, -.93, 1.65), (5.45, -1.07, 1.85), (5.9, -1.18, 2.05))):
            L(m, [((-w / 2, y + .14, z), .09, .2), ((-w * .25, y - .02, z), .13, .22), ((0, y - .07, z), .14, .23), ((w * .25, y - .02, z), .13, .22), ((w / 2, y + .14, z), .09, .2)], "ventre", n=6, cote=(0, 1, 0))
        # large collier : quatre rangs concentriques et perles
        for r, role, ep in ((1.0, "or", .2), (1.3, "bleu", .18), (1.6, "gemme", .09), (1.9, "or", .16)):
            pts = []
            for k in range(13):
                a = math.radians(188 + k * 164 / 12)
                x, q = math.cos(a) * r, -math.sin(a)
                pts.append((x, -.62 - q * .78 + abs(x) * .12, 7.55 - q * r * .78))
            tube(m, role, pts, ep, n=6)
        for k in range(11):
            a = math.radians(196 + k * 148 / 10)
            x, q = math.cos(a) * 2.12, -math.sin(a)
            m.bloc("soleil" if k % 2 else "gemme", (x, -.66 - q * .78 + abs(x) * .14, 7.55 - q * 1.65), (.15, .13, .22), n=6)
        gemme(m, (0, -1.72, 6.45), .27)
        for k in range(5):
            meche(m, "fonce", (0, 1.4 - abs(k - 2) * .1, 4.8 + k * .48), (0, 1, .5), .55, .24, .2, n=4)
        # cape rouge en lambeaux, doublure claire au bas
        m.bloc("or", (1.5, .9, 7.15), (.42, .42, .32), n=8)
        m.bloc("or", (-1.5, .9, 7.15), (.42, .42, .32), n=8)
        L(m, courbe([((0, 1.05, 7.3), 1.7, .2), ((0, 1.75, 6.2), 2.2, .16), ((0, 2.15, 4.4), 2.45, .14), ((0, 2.35, 2.55), 2.75, .11)], k=3), "rouge", n=12, fin="plat", cote=(1, 0, 0))
        for k, x in enumerate((-2.35, -1.6, -.85, -.05, .75, 1.55, 2.35)):
            meche(m, "rouge", (x, 2.35, 2.65), (x * .14, .12, -1), 1.55 if k % 2 == 0 else .95, .46, .09, cote=(1, 0, 0), n=5)
    with m.art("Cou"):
        L(m, [((0, .2, 7.0), 1.05, .9), ((0, .05, 8.05), .95, .85)], "vert", n=12, cote=(1, 0, 0))
        for i, z in enumerate((7.45, 7.8)):
            L(m, [((-.6, -.58, z), .08, .17), ((0, -.84, z), .12, .19), ((.6, -.58, z), .08, .17)], "ventre", n=6, cote=(0, 1, 0))
    # tête : long museau, gueule ouverte pleine de crocs
    haut = [((0, .55, 8.6), 1.05, .72), ((0, -.35, 8.68), 1.28, .72), ((0, -1.3, 8.45), .9, .46), ((0, -2.4, 8.32), .62, .34), ((0, -3.3, 8.33), .66, .36), ((0, -3.85, 8.3), .4, .25)]
    bas = [((0, .5, 7.95), .98, .38), ((0, -.35, 7.88), 1.05, .36), ((0, -1.4, 7.84), .76, .26), ((0, -2.6, 7.84), .52, .2), ((0, -3.5, 7.84), .46, .18)]
    gueule(m, haut, bas, (0, .2, 8.1), .34, lambda f: "vert", lambda f: "ventre" if f.h < -.1 else "vert",
           dents_haut=[(t, .9, L_) for t, L_ in ((.36, .26), (.44, .36), (.52, .22), (.6, .26), (.68, .22), (.76, .4), (.84, .28), (.93, .24))],
           dents_bas=[(t, .88, L_) for t, L_ in ((.38, .22), (.48, .34), (.58, .2), (.68, .24), (.78, .2), (.88, .38), (.96, .22))], r_dent=.12, n=12)
    with m.art("Tete"):
        # narines, écailles du museau, bosses des yeux
        with m.miroir():
            m.bloc("vert", (.3, -3.45, 8.68), (.22, .3, .17), n=8)
            m.bloc("sombre", (.32, -3.62, 8.78), (.09, .11, .07), n=6)
            m.bloc("vert", (.74, -.82, 9.12), (.48, .5, .42), n=10)
            m.oeil((.76, -1.3, 9.14), (.4, -1, .12), .42, .34, incl=.3)
            tube(m, "fonce", [(.25, -1.38, 9.34), (.72, -1.35, 9.6), (1.22, -.82, 9.66)], [.11, .21, .1], n=6)
            for i, (x, y, z) in enumerate(((1.12, -.2, 8.95), (1.18, .25, 8.6), (1.05, -.6, 8.45))):
                meche(m, "fonce", (x, y, z), (.35, 1, .1), .55, .2, .13, n=4)
            for y, x, z in ((-1.75, .36, 8.8), (-2.2, .3, 8.7), (-2.65, .28, 8.66)):
                meche(m, "fonce", (x, y, z), (0, 1, .55), .34, .15, .11, n=4)
        for y, z in ((-1.55, 8.9), (-2.0, 8.75), (-2.45, 8.67)):
            meche(m, "fonce", (0, y, z), (0, 1, .6), .42, .19, .15, n=4)
        # némès : calotte rayée, bandeau d'or, ailes et pans rayés
        L(m, courbe([((0, -.62, 9.48), .98, .42), ((0, -.1, 9.62), 1.38, .62), ((0, .55, 9.45), 1.5, .72), ((0, 1.15, 8.85), 1.35, .65), ((0, 1.35, 8.0), 1.0, .42), ((0, 1.42, 7.3), .55, .25)], k=3), raye, n=14, cote=(1, 0, 0))
        tube(m, "or", [(-1.3, .1, 9.2), (-1.0, -.55, 9.55), (-.45, -.8, 9.68), (0, -.86, 9.7), (.45, -.8, 9.68), (1.0, -.55, 9.55), (1.3, .1, 9.2)], .14, n=8)
        with m.miroir():
            L(m, courbe([((1.15, .25, 9.5), .35, .5), ((1.72, .2, 8.85), .55, .42), ((2.02, .1, 7.95), .66, .3), ((1.85, -.35, 7.0), .45, .24), ((1.55, -1.05, 6.3), .38, .18)], k=4), raye, n=8, fin="plat", cote=(1, 0, 0))
            tube(m, "or", [(1.17, -1.3, 6.25), (1.93, -1.14, 6.25)], .11, n=6)
        # uræus
        tube(m, "or", [(0, -.82, 9.6), (0, -1.12, 9.85), (0, -1.0, 10.15), (0, -1.15, 10.38)], [.14, .17, .13, .16], n=8)
        L(m, [((0, -1.05, 9.82), .12, .08), ((0, -1.08, 10.1), .34, .08), ((0, -1.12, 10.32), .13, .08)], "or", n=8, cote=(1, 0, 0))
        gemme(m, (0, -1.22, 10.4), .1)
        # disque solaire et plumes
        c = V((0, .15, 11.0))
        L(m, [((0, .15, 9.9), .34, .28), ((0, .15, 10.25), .2, .18)], "or", n=8, cote=(1, 0, 0))
        revolution(m, ["or", "or", "or", "soleil", "soleil", "soleil"], [(0, -.2), (1.0, -.18), (1.0, .2), (.8, .3), (.6, .34), (.3, .42), (0, .44)], n=18, axe=(0, -1, 0), centre=c)
        for k in range(12):
            # deux ailes de plumes rouges, pointes dressées, ouvertes en haut
            t, cote_ = k // 2, 1 if k % 2 else -1
            a = math.radians(-35 + t * 20)
            d = V((math.cos(a) * cote_, 0, math.sin(a)))
            meche(m, "rouge", c + d * .9 + V((0, .08, 0)), d * .45 + V((0, 0, 1)), .7 + .13 * t, .25, .1, cote=(1, 0, -.3 * cote_), n=6)
            meche(m, "soleil", c + d * .98 + V((0, -.02, 0)), d * .6 + V((0, 0, 1)), .42, .15, .1, cote=(1, 0, -.3 * cote_), n=4)
    # bras épais, brassards d'or, épaulettes d'écailles
    for c, s in (("G", 1), ("D", -1)):
        e, k, p = V((2.0 * s, .2, 6.6)), V((3.2 * s, .25, 5.3)), V((3.72 * s, -.7, 4.3))
        bras(m, c, e, k, p, (.72, .52, .42), ("vert", "vert"))
        with m.art("Epaule" + c):
            a = e.lerp(k, .6)
            d = (k - e).normalized()
            L(m, [(a, .66, .66), (a + d * .3, .63, .63)], "or", n=12, debut="plat", fin="plat")
            gemme(m, a + d * .15 + V((0, -.65, 0)), .15)
            for i in range(3):
                meche(m, "fonce", e + V((.3 * s, -.4 + i * .42, .45)), (.8 * s, .25, -.3), .7, .28, .14, n=4)
        with m.art("Coude" + c):
            d = p - k
            L(m, [(k + d * .35, .56, .56), (k + d * .5, .55, .55), (k + d * .9, .53, .53)], "or", n=12, debut="plat", fin="plat")
            for t in (.42, .84):
                L(m, [(k + d * t, .6, .6), (k + d * (t + .08), .6, .6)], "bleu", n=12, debut="plat", fin="plat")
            gemme(m, k + d * .62 + V((.12 * s, -.45, .34)), .18, axe=(.2 * s, -.8, .6))
            meche(m, "fonce", k + V((.3 * s, .25, .1)), (.5 * s, 1, .2), .6, .22, .16, n=4)
        with m.art("Main" + c):
            poing(m, "vert", (3.8 * s, -1.15, 4.3), (0, 0, 1), (0, -1, 0), .58)
            khepesh(m, s)


THEME = "sable"
COULEURS_EFFET = ((228, 185, 74), (242, 222, 176))
JEU = {"m1": "lame", "allure": "lourd", "cone": {"variante": "balayage", "effet": "saignement"}, "charge": {"variante": "bond"}}
