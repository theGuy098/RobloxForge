"""Comte nocturne (fiche 21) : aristocrate chauve-souris, grandes oreilles, yeux rubis, col très haut, redingote bordeaux, médaillon, ailes dentelées."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "comte_nocturne", "BipedeBestial", 9, 7600, "boss"
ARTICULATIONS_EN_PLUS = {"AileG": "Poitrine", "AileD": "Poitrine"}
MATIERES = {
    "nuit": {"hex": "#2A1232", "matiere": "tissu"},
    "bordeaux": {"hex": "#6E1030", "matiere": "tissu"},
    "membrane": {"hex": "#6B2C44", "matiere": "peau"},
    "os_aile": {"hex": "#8C849C", "matiere": "peau"},
    "peau": {"hex": "#ABA5BD", "matiere": "peau"},
    "creme": {"hex": "#E9DCD6", "matiere": "tissu"},
    "ivoire": {"hex": "#F4EEE4", "matiere": "os"},
    "rose": {"hex": "#B97A8C", "matiere": "peau"},
    "cheveux": {"hex": "#241428", "matiere": "cuir"},
    "rubis": {"hex": "#FF2E4C", "matiere": "lueur"},
    "or": {"hex": "#C79A45", "matiere": "metal"},
    "bouche": {"hex": "#4A0A1C", "matiere": "peau"},
    "sombre": {"hex": "#160A1C", "matiere": "cuir"},
}


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 0, 3.35)), ("Poitrine", (0, 0, 4.2)), ("Cou", (0, 0, 5.9)), ("Tete", (0, -.1, 6.25))):
        m.pivot(n, p)
    m.pivot2("Aile", (.75, .55, 5.55))

    # ---------------------------------------------------------------- jambes et bottes à boucles
    for s, c in ((1, "G"), (-1, "D")):
        jambe(m, c, (.55 * s, 0, 3.25), (.68 * s, -.08, 1.9), (.74 * s, .05, .6), (.46, .32, .28), ("nuit", "nuit", "sombre"), (.42, 1.25, .46), pointe=(.22 * s, -1, 0))
        with m.art("Genou" + c):
            L(m, [((.69 * s, -.06, 1.68), .39, .4), ((.72 * s, 0, 1.2), .33, .34), ((.74 * s, .05, .55), .34, .36)], "sombre", n=9)
            L(m, [((.685 * s, -.07, 1.62), .45, .46), ((.69 * s, -.06, 1.84), .43, .44)], "sombre", n=9, debut="plat", fin="plat")
            for z in (1.3, .82):
                tube(m, "or", [(.4 * s, -.25, z), (.74 * s, -.42, z), (1.06 * s, -.22, z)], .055, n=4)
                boite(m, "or", (.74 * s, -.43, z), (.24, .08, .22))

    # ---------------------------------------------------------------- basques et cape
    with m.art("Bassin"):
        L(m, [((0, 0, 3.1), .74, .5), ((0, 0, 3.6), .8, .55), ((0, 0, 4.0), .74, .52)], "nuit", n=10, cote=(1, 0, 0))
        L(m, [((0, 0, 3.55), .86, .61), ((0, 0, 3.8), .84, .6)], "sombre", n=12, debut="plat", fin="plat", cote=(1, 0, 0))
        boite(m, "or", (0, -.62, 3.68), (.42, .1, .34))
        boite(m, "rubis", (0, -.68, 3.68), (.18, .06, .14))
    with m.art("Bassin"):
        # queue-de-pie : panneaux autour des hanches, fendue devant
        angles = (-52, -18, 18, 54, 90, 126, 162, 198, 232)
        haut = [V((math.cos(math.radians(a)) * .86, math.sin(math.radians(a)) * .62, 3.75)) for a in angles]
        bas = [V((math.cos(math.radians(a)) * 1.55, math.sin(math.radians(a)) * 1.12 + .1, 2.0 - .35 * max(0, math.sin(math.radians(a))))) for a in angles]
        for i in range(len(angles) - 1):
            pts = [haut[i], haut[i + 1], bas[i + 1], bas[i]]
            vers = V((pts[0].x + pts[1].x, pts[0].y + pts[1].y, 0))
            face(m, "bordeaux", pts, vers)
            face(m, "nuit", [p - vers.normalized() * .07 for p in pts], -vers)
            tube(m, "or", [bas[i], bas[i + 1]], .075, n=5)
        for i in (0, len(angles) - 1):
            tube(m, "or", [haut[i], bas[i]], .075, n=5)
            a = haut[i].lerp(bas[i], .72)
            tube(m, "or", [a + V((0, -.05, -.1)), a + V((-.12 if i == 0 else .12, -.08, .2)), a + V((-.04 if i == 0 else .04, -.06, .45))], [.07, .04, .01], n=4)

    # ---------------------------------------------------------------- torse : redingote, gilet, jabot, médaillon
    with m.art("Poitrine"):
        L(m, courbe([((0, 0, 3.85), .73, .52), ((0, 0, 4.5), .74, .53), ((0, 0, 5.25), 1.02, .66), ((0, .02, 5.75), 1.05, .62), ((0, .03, 6.1), .45, .38)], k=2), "bordeaux", n=12, cote=(1, 0, 0))
        m.plaque("nuit", [(-.42, -.6, 5.3), (.42, -.6, 5.3), (.18, -.6, 3.85), (-.18, -.6, 3.85)], .12, normale=(0, -1, 0))
        with m.miroir():
            tube(m, "or", [(.55, -.5, 6.0), (.5, -.72, 5.3), (.24, -.66, 4.5), (.3, -.57, 3.85)], [.07, .08, .07, .07], n=5)
            m.plaque("nuit", [(.45, -.6, 6.0), (.98, -.5, 5.75), (.72, -.72, 5.3), (.85, -.7, 5.15), (.5, -.75, 4.85)], .08, normale=(0, -1, 0))
            tube(m, "or", [(.98, -.52, 5.75), (.72, -.75, 5.3), (.85, -.73, 5.15), (.5, -.77, 4.85)], .04, n=4)
            for z, x, y in ((4.95, .56, -.66), (4.5, .48, -.56), (4.1, .48, -.55)):
                m.bloc("or", (x, y, z), (.085, .06, .085), n=7)
        # jabot à trois volants
        for z, w, h, y in ((5.82, .48, .42, -.72), (5.45, .42, .45, -.79), (5.05, .32, .45, -.77)):
            m.plaque("creme", [(-w * .6, y + .06, z + .18), (w * .6, y + .06, z + .18), (w, y, z - h * .5), (w * .5, y - .05, z - h * .35), (0, y - .08, z - h), (-w * .5, y - .05, z - h * .35), (-w, y, z - h * .5)], .09, normale=(0, -1, 0))
        # chaîne et médaillon rubis
        with m.miroir():
            tube(m, "or", [(.62, -.55, 6.0), (.45, -.85, 5.55), (.14, -.98, 5.12)], .05, n=5)
        ov = [(math.cos(k / 8 * math.tau), math.sin(k / 8 * math.tau)) for k in range(8)]
        m.plaque("or", [(x * .38, -.96, 4.72 + z * .48) for x, z in ov], .14, normale=(0, -1, 0))
        m.bloc("rubis", (0, -1.05, 4.72), (.25, .15, .34), n=8)
        m.corne("or", [(0, -.98, 4.3), (0, -.99, 4.05)], .1, n=4)
        # cape dans le dos
        xs = (-1.0, -.5, 0, .5, 1.0)
        haut = [V((x * .95, .68 - abs(x) * .1, 5.9)) for x in xs]
        mil = [V((x * 1.35, 1.08 - abs(x) * .15, 3.7)) for x in xs]
        bas = [V((x * 1.8, 1.45 - abs(x) * .2, 1.25 + (.3 if i % 2 else 0))) for i, x in enumerate(xs)]
        for i in range(4):
            for a, b in ((haut, mil), (mil, bas)):
                face(m, "nuit", [a[i], a[i + 1], b[i + 1], b[i]], (0, 1, 0))
                face(m, "bordeaux", [p - V((0, .08, 0)) for p in (a[i], a[i + 1], b[i + 1], b[i])], (0, -1, 0))
        # col très haut en éventail, pointes
        col = [(-.75, -.35, 5.85), (-1.7, .15, 7.0), (-1.05, .6, 6.75), (-.65, .82, 7.45), (0, .9, 7.05), (.65, .82, 7.45), (1.05, .6, 6.75), (1.7, .15, 7.0), (.75, -.35, 5.85)]
        pied = [(-.55, -.3, 5.8), (-.8, .1, 5.9), (-.6, .4, 5.9), (-.35, .55, 5.9), (0, .6, 5.9), (.35, .55, 5.9), (.6, .4, 5.9), (.8, .1, 5.9), (.55, -.3, 5.8)]
        for i in range(8):
            pts = [V(pied[i]), V(pied[i + 1]), V(col[i + 1]), V(col[i])]
            dehors = V((pts[0].x + pts[1].x, pts[0].y + pts[1].y + .3, 0))
            face(m, "nuit", pts, dehors)
            face(m, "bordeaux", [p - dehors.normalized() * .09 for p in pts], -dehors)
        tube(m, "or", col, .06, n=5, cote=(0, 1, 0))

    # ---------------------------------------------------------------- bras, manchettes, mains griffues
    for s, c in ((1, "G"), (-1, "D")):
        e, k, p = (1.1 * s, 0, 5.55), (1.62 * s, .02, 4.55), (1.88 * s, -.35, 3.7)
        bras(m, c, e, k, p, (.37, .28, .29), ("bordeaux", "bordeaux"), evase=.1)
        a = V(k).lerp(V(p), .84)
        d = (V(p) - V(k)).normalized()
        with m.art("Coude" + c):
            L(m, [(a - d * .32, .43, .43), (a, .47, .47)], "nuit", n=10, debut="plat", fin="plat")
            L(m, [(a - d * .34, .45, .45), (a - d * .26, .46, .46)], "or", n=10, debut="plat", fin="plat")
            L(m, [(a, .33, .33), (a + d * .22, .42, .42)], "creme", n=10, debut="plat", fin="plat")
        with m.art("Main" + c):
            main_ouverte(m, "peau", V(p) + d * .14, (.12 * s, -.25, -1), (s, -.3, 0), .38, ongles="sombre", plie=.3, longueur=1.05)

    # ---------------------------------------------------------------- ailes à quatre doigts osseux
    for s, c in ((1, "G"), (-1, "D")):
        def P(x, z, y=.95):
            return V((x * s, y, z))
        with m.art("Aile" + c):
            base, coude, poignet = P(.75, 5.55, .55), P(2.0, 6.75), P(2.85, 7.6)
            bouts = [P(5.3, 7.9, 1.05), P(5.65, 5.6, 1.1), P(4.65, 3.6, 1.05), P(2.9, 2.75)]
            creux = [P(4.7, 6.9), P(4.45, 5.1), P(3.45, 3.85), P(1.9, 3.95)]
            attache = P(.7, 3.9, .65)
            bord = [bouts[0], creux[1], bouts[1], creux[2], bouts[2], creux[3], bouts[3], P(1.9, 3.95), attache, base, coude]
            for a, b in zip(bord, bord[1:]):
                for dy, vers in ((-.035, -1), (.035, 1)):
                    face(m, "membrane", [q + V((0, dy, 0)) for q in (poignet, a, b)], (0, vers, 0))
            tube(m, "os_aile", [base, coude, poignet], [.26, .21, .2], n=7, cote=(0, 1, 0))
            for b in bouts:
                q = poignet.lerp(b, .5) + V((0, -.03, .14))
                tube(m, "os_aile", [poignet, q, b], [.15, .1, .025], n=5, cote=(0, 1, 0))
            m.corne("os_aile", [poignet, poignet + V((-.05 * s, -.05, .45)), poignet + V((.2 * s, -.1, .75))], .17, n=5)
            m.bloc("os_aile", poignet, (.24, .2, .24), n=7)

    # ---------------------------------------------------------------- cou et tête
    with m.art("Cou"):
        L(m, [((0, .05, 5.8), .34, .32), ((0, -.1, 6.4), .34, .32)], "peau", n=8)
    haut = [((0, .2, 7.0), .62, .62), ((0, -.25, 7.22), .95, .76), ((0, -.7, 7.08), .86, .6), ((0, -1.0, 6.92), .55, .32), ((0, -1.12, 6.9), .3, .18)]
    bas = [((0, -.05, 6.4), .5, .25), ((0, -.45, 6.33), .66, .26), ((0, -.8, 6.3), .48, .2), ((0, -1.03, 6.32), .22, .13)]
    gueule(m, haut, bas, (0, -.1, 6.6), .34, lambda f: "peau", lambda f: "peau",
           dents_haut=[(.83, .72, .4), (.93, .3, .16)], dents_bas=[(.8, .7, .24), (.92, .3, .13)], r_dent=.085, n=12)
    with m.art("Tete"):
        # museau retroussé de chauve-souris
        m.bloc("rose", (0, -1.14, 7.02), (.25, .14, .17), n=8)
        m.corne("peau", [(0, -1.12, 7.12), (0, -1.24, 7.3), (0, -1.2, 7.45)], .14, n=5)
        with m.miroir():
            m.bloc("sombre", (.11, -1.27, 7.0), (.06, .05, .07), n=6)
            m.bloc("sombre", (.43, -1.0, 7.34), (.33, .12, .24), n=10)
            m.oeil((.43, -1.17, 7.34), (.2, -1, .06), .27, .18, incl=.36, iris="rubis", contour="sombre", pupille="sombre", reflet="ivoire")
            tube(m, "cheveux", [(.1, -1.14, 7.45), (.45, -1.12, 7.66), (.9, -.75, 7.72)], [.08, .11, .04], n=5)
            tube(m, "peau", [(.65, -.75, 7.05), (1.0, -.45, 6.95), (1.22, -.2, 6.7)], [.2, .14, .02], n=5)
            # grande oreille nervurée, intérieur rosé
            contour = [(.55, 7.2), (.85, 8.15), (1.3, 8.75), (1.85, 9.0), (1.95, 8.4), (1.82, 7.75), (1.45, 7.2), (.95, 6.95)]
            m.plaque("peau", [(x, -.12 + (x - .55) * .12, z) for x, z in contour], .17, normale=(0, -1, 0))
            cx, cz = 1.3, 7.95
            m.plaque("rose", [(cx + (x - cx) * .73, -.27 + (x - .55) * .12, cz + (z - cz) * .73) for x, z in contour], .07, normale=(0, -1, 0))
            for i in range(8):
                (x, z), (x2, z2) = contour[i], contour[(i + 1) % 8]
                tube(m, "peau", [(x, -.14 + (x - .55) * .12, z), (x2, -.14 + (x2 - .55) * .12, z2)], .1, n=5)
            for x, z in ((1.72, 8.72), (1.72, 7.9), (1.35, 7.42)):
                tube(m, "peau", [(.9, -.3, 7.4), (x, -.3 + (x - .55) * .12, z)], [.07, .025], n=4)
        # cheveux noirs : calotte, pointe sur le front, mèches rejetées en arrière
        # calotte basse, tempes dégarnies, grande pointe sur le front et mèches en crête
        L(m, courbe([((0, -.68, 7.66), .34, .13), ((0, -.3, 7.82), .66, .26), ((0, .2, 7.55), .72, .52), ((0, .55, 7.05), .3, .3)], k=2), "cheveux", n=10, cote=(1, 0, 0))
        m.plaque("cheveux", [(-.5, -.92, 7.86), (0, -.98, 7.98), (.5, -.92, 7.86), (.14, -1.14, 7.68), (0, -1.2, 7.4), (-.14, -1.14, 7.68)], .11, normale=(0, -1, 0))
        for x, z, h in ((-.34, 7.88, .42), (-.1, 7.98, .68), (.18, 7.96, .6), (.42, 7.84, .36)):
            tube(m, "cheveux", [(x * .5, -.85, z - .12), (x, -.58, z + h * .7), (x * 1.3, -.1, z + h * .75), (x * 1.6, .45, z + h * .2)], [.17, .19, .11, .01], n=5)
        with m.miroir():
            tube(m, "cheveux", [(.55, -.6, 7.75), (.82, -.2, 7.5), (.8, .25, 7.0), (.55, .45, 6.65)], [.12, .2, .15, .01], n=5)


THEME = "sang"
COULEURS_EFFET = ((255, 46, 76), (42, 18, 50))
JEU = {"m1": "griffes", "allure": "glissant", "cone": {"variante": "attrape", "effet": "saignement"}, "charge": {"variante": "ruee"}}
