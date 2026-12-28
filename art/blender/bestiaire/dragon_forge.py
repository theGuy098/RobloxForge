"""Ignarok (fiche 31) : dragon-forge debout, torse en haut fourneau grillagé, ailes de tôle, queue-marteau, trois cheminées."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "dragon_forge", "BipedeBestial", 14, 13000, "boss"
ARTICULATIONS_EN_PLUS = {"AileG": "Poitrine", "AileD": "Poitrine", "Queue1": "Bassin", "Queue2": "Queue1"}
MATIERES = {
    "suie": {"hex": "#2A2427", "matiere": "metal"},
    "fonte": {"hex": "#564C4E", "matiere": "metal"},
    "acier": {"hex": "#7F828C", "matiere": "metal"},
    "rouille": {"hex": "#6E352A", "matiere": "metal"},
    "cuivre": {"hex": "#94543A", "matiere": "metal"},
    "tole": {"hex": "#85402F", "matiere": "cuir"},
    "griffe": {"hex": "#D2CCC4", "matiere": "os"},
    "feu": {"hex": "#FF6A00", "matiere": "lueur"},
    "or": {"hex": "#FFD23F", "matiere": "lueur"},
    "sombre": {"hex": "#161012", "matiere": "peau"},
    "ivoire": {"hex": "#E8DECB", "matiere": "os"},
    "bouche": {"hex": "#FF8A14", "matiere": "lueur"},
}


def rivet(m, p, r=.14):
    m.bloc("acier", p, (r, r, r), n=5, k=1)


def cercle(m, role, c, axe, R, r, n=14, **k):
    """Anneau (cerclage) de rayon R autour de `axe`."""
    revolution(m, role, [(R - r, -r), (R + r, -r * .6), (R + r, r * .6), (R - r, r)], n=n, axe=axe, centre=c)


def corne(m, pts, r):
    k = len(pts)
    for i in range(k - 1):
        a, b = V(pts[i]), V(pts[i + 1])
        ra, rb = r * (1 - i / (k - 1)) ** .7, r * (1 - (i + 1) / (k - 1)) ** .7
        role = "rouille" if i == 0 else "feu" if i < k - 2 else "or"
        m.loft([(a, ra * 1.12, ra * 1.12), (b, rb, rb)], role, n=6, debut="rien", fin="rien" if i < k - 2 else "pointe", cote=(1, 0, 0))


def modele(m):
    for nom, p in (("Racine", (0, 0, 0)), ("Bassin", (0, .3, 4.3)), ("Poitrine", (0, .2, 5.4)), ("Cou", (0, -.6, 8.9)),
                   ("Tete", (0, -1.3, 9.9)), ("Queue1", (0, 1.6, 4.0)), ("Queue2", (1.7, 4.3, 2.2))):
        m.pivot(nom, p)
    m.pivot2("Aile", (1.8, 1.5, 9.0))
    # ---------------------------------------------------------------- torse-fournaise
    C = V((0, 0, 6.8))
    with m.art("Poitrine"):
        L(m, [((0, .15, 4.6), 1.7, 1.5), ((0, 0, 5.5), 2.6, 2.3), ((0, -.05, 6.8), 3.0, 2.65), ((0, .1, 8.1), 2.75, 2.35), ((0, .2, 9.1), 1.75, 1.5)],
          lambda f: "rouille" if f.i in (1, 2) else "fonte", n=14, debut="plat", fin="plat", cote=(1, 0, 0))
        for z, rx, ry, y in ((5.35, 2.6, 2.32, .0), (8.35, 2.72, 2.34, .1)):
            L(m, [((0, y, z - .2), rx, ry), ((0, y, z), rx + .16, ry + .16), ((0, y, z + .2), rx, ry)], "suie", n=14, debut="rien", fin="rien", cote=(1, 0, 0))
            for k in range(12):
                a = (k + .5) / 12 * math.tau
                rivet(m, ((rx + .17) * math.sin(a), y - (ry + .17) * math.cos(a), z), .15)
        # gueule du fourneau : cadre épais, fond ardent, quatre barreaux
        yf = -2.72
        boite(m, "suie", (0, -2.35, 6.75), (3.5, .7, 3.0), biseau=.28)
        boite(m, "feu", (0, yf, 6.75), (2.85, .14, 2.35), biseau=.3)
        boite(m, "or", (0, yf - .08, 6.45), (2.0, .08, 1.3), biseau=.35)
        for x in (-1.05, -.35, .35, 1.05):
            tube(m, "fonte", [(x, yf - .22, 5.55), (x, yf - .42, 6.75), (x, yf - .22, 7.95)], .15, n=6)
        for z in (5.5, 8.0):
            boite(m, "acier", (0, yf - .14, z), (3.2, .38, .34), biseau=.14)
        for x in (-1.6, 1.6):
            boite(m, "acier", (x, yf - .08, 6.75), (.34, .36, 2.6), biseau=.14)
            for z in (5.55, 6.35, 7.15, 7.95):
                rivet(m, (x, yf - .3, z), .12)
        # plaques du haut du poitrail et collier
        boite(m, "fonte", (0, -2.1, 8.75), (2.7, .8, .8), haut=(0, .35, 1), biseau=.22)
        for x in (-1.0, -.35, .35, 1.0):
            rivet(m, (x, -2.55, 8.75), .12)
        with m.miroir():
            boite(m, "fonte", (2.25, -1.5, 7.6), (1.2, .7, 1.7), avant=(.65, -1, 0), biseau=.22)
            boite(m, "suie", (2.3, -1.45, 5.95), (1.0, .6, 1.2), avant=(.7, -1, 0), biseau=.2)
            for z in (8.15, 7.1, 5.95):
                rivet(m, (2.55, -1.9, z), .14)
        # dos : soufflets et trois cheminées
        for i, z in enumerate((5.6, 6.2, 6.8, 7.4)):
            boite(m, "cuivre" if i % 2 else "rouille", (0, 2.6 + (.12 if i in (1, 2) else 0), z), (2.6 - abs(i - 1.5) * .3, 1.1, .5), biseau=.2)
        for x, a, h, r in ((0, 0, 5.3, .6), (1.4, .25, 4.6, .52), (-1.4, -.25, 4.6, .52)):
            axe = V((math.sin(a), .34, math.cos(a))).normalized()
            base = V((x, 1.75, 8.3))
            revolution(m, ["suie", "cuivre", "cuivre", "rouille", "acier", "acier", "suie", "feu"],
                       [(r * 1.4, 0), (r * 1.05, .5), (r, h * .55), (r * .95, h - .55), (r * 1.3, h - .4), (r * 1.34, h), (r * .95, h), (r * .8, h - .2), (0, h - .25)],
                       n=12, axe=axe, centre=base)
            for q in (.32, .62):
                cercle(m, "acier", base + axe * h * q, axe, r * 1.08, .1, n=12)
    # ---------------------------------------------------------------- bassin
    with m.art("Bassin"):
        L(m, [((0, .3, 3.4), 1.3, 1.1), ((0, .25, 4.2), 1.9, 1.6), ((0, .2, 4.9), 1.7, 1.45)], "suie", n=10, debut="rond", fin="plat")
        cercle(m, "cuivre", (0, .25, 4.55), (0, 0, 1), 1.82, .2, n=16)
        for i, (w, z) in enumerate(((1.7, 4.35), (1.4, 3.8), (1.05, 3.3))):
            boite(m, "rouille" if i % 2 == 0 else "cuivre", (0, -1.45 + i * .2, z), (w, .5, .55), haut=(0, -.2, 1), biseau=.18)
        with m.miroir():
            rivet(m, (.55, -1.75, 4.35), .14)
    # ---------------------------------------------------------------- cou et tête
    with m.art("Cou"):
        L(m, [((0, -.1, 8.8), 1.35, 1.2), ((0, -.7, 9.6), 1.05, 1.0), ((0, -1.3, 10.3), .95, .95)], "suie", n=10, debut="rien", fin="rien")
        for p, q in (((0, -.3, 9.1), 1.3), ((0, -.75, 9.65), 1.14)):
            cercle(m, "rouille", p, (0, -.65, 1), q, .17, n=12)
    haut = [((0, -.45, 11.0), .9, .85, .6), ((0, -1.35, 11.15), 1.38, 1.05, .6), ((0, -2.35, 10.9), 1.1, .72, .45), ((0, -3.25, 10.75), .78, .52, .32), ((0, -3.8, 10.72), .6, .44, .28)]
    bas = [((0, -.85, 10.3), .95, .4), ((0, -1.8, 10.2), 1.02, .42), ((0, -2.7, 10.18), .72, .34), ((0, -3.45, 10.18), .5, .28)]
    gueule(m, haut, bas, (0, -1.0, 10.45), math.radians(27), lambda f: "acier" if f.h > .55 else "fonte" if f.h > -.45 else "bouche",
           lambda f: "bouche" if f.h > .5 else "fonte" if f.h > -.5 else "suie",
           dents_haut=[(.55, .86, .5), (.68, .85, .36), (.8, .85, .42), (.95, .8, .58)], dents_bas=[(.45, .85, .4), (.62, .85, .34), (.93, .75, .55)], r_dent=.14, bruit=.02)
    with m.art("Tete"):
        # gorge ardente, arête du museau en écailles, narines
        m.bloc("or", (0, -1.55, 10.45), (.6, .7, .3), n=8)
        for i, (y, z, s) in enumerate(((-3.45, 11.16, .3), (-2.85, 11.42, .38), (-2.15, 11.75, .46))):
            boite(m, "acier" if i % 2 else "fonte", (0, y, z), (s * 2.1, .6, .28), haut=(0, -.3, 1), biseau=.12)
        with m.miroir():
            m.bloc("suie", (.34, -3.88, 11.02), (.17, .17, .14), n=6)
            m.bloc("feu", (.34, -3.99, 11.02), (.09, .07, .07), n=4, k=1)
            # yeux : amande jaune sous une arcade lourde, inclinée vers le nez
            face(m, "sombre", [(.14, -2.76, 11.12), (1.32, -2.1, 11.34), (1.32, -2.1, 12.08), (.14, -2.76, 11.6)], (.45, -1, 0))
            face(m, "or", [(.24, -2.85, 11.22), (.74, -2.64, 11.18), (1.22, -2.26, 11.5), (1.2, -2.27, 11.96), (.26, -2.84, 11.55)], (.45, -1, 0))
            face(m, "sombre", [(.62, -2.8, 11.24), (.76, -2.73, 11.24), (.78, -2.72, 11.72), (.64, -2.8, 11.68)], (.45, -1, 0))
            tube(m, "suie", [(.1, -2.98, 11.55), (.65, -2.72, 11.92), (1.42, -2.0, 12.3)], [.2, .3, .16], n=6)
            boite(m, "acier", (.75, -2.3, 12.13), (.75, .65, .28), haut=(-.35, -.2, 1), avant=(.5, -1, 0), biseau=.1)
            # joues hérissées, collerette de pointes d'acier
            boite(m, "fonte", (1.2, -1.55, 10.85), (.45, 1.2, .9), biseau=.18)
            rivet(m, (1.47, -1.8, 10.95), .16)
            for p, d, h, r in (((1.15, -.95, 11.6), (1, .7, .35), 1.45, .34), ((1.25, -1.1, 10.9), (1, .6, -.05), 1.4, .34), ((1.05, -1.0, 10.25), (.9, .5, -.5), 1.1, .3),
                               ((.7, -.45, 11.8), (.5, .9, .55), 1.1, .3)):
                m.corne("acier", [p, V(p) + V(d).normalized() * h * .55, V(p) + V(d).normalized() * h + V((0, .12, .18))], r, n=5, plat=.55, cote=(0, 0, 1))
            # grandes cornes en S, chauffées au bout
            corne(m, [(.68, -1.5, 11.8), (1.35, -1.25, 12.7), (1.85, -.85, 13.5), (1.8, -.75, 14.5), (1.25, -1.1, 15.3)], .6)
            cercle(m, "acier", (.85, -1.4, 12.07), (.57, .3, .85), .52, .12, n=10)
        for y, z in ((-1.2, 12.25), (-.55, 11.95)):
            m.corne("rouille", [(0, y, z - .25), (0, y + .25, z + .25), (0, y + .65, z + .45)], .3, n=4, plat=1.0)
    # ---------------------------------------------------------------- bras
    for s, c in ((1, "G"), (-1, "D")):
        S = lambda x, y, z: V((s * x, y, z))
        e, k, p = S(3.15, 0, 8.1), S(4.2, -.15, 6.1), S(4.55, -.9, 4.3)
        bras(m, c, e, k, p, (.82, .62, .7), ("suie", "fonte"))
        with m.art("Epaule" + c):
            m.bloc("fonte", S(3.3, 0, 8.45), (1.3, 1.25, 1.05), n=10, axe=(s * .5, 0, 1))
            cercle(m, "acier", S(3.45, 0, 8.2), (s * .5, 0, 1), 1.22, .17, n=14)
            cercle(m, "cuivre", S(3.55, 0, 8.75), (s * .5, 0, 1), .85, .13, n=12)
            for a in range(6):
                t = a / 6 * math.tau
                rivet(m, S(3.45 + 1.15 * math.cos(t), 1.3 * math.sin(t), 8.2 - .55 * math.cos(t)), .16)
            m.corne("acier", [S(3.7, 0, 9.3), S(4.25, 0, 9.8), S(4.6, .15, 10.35)], .36, n=5)
        with m.art("Coude" + c):
            m.bloc("acier", k, (.62, .62, .62), n=8)
            m.bloc("suie", k + V((s * .55, -.1, 0)), (.22, .3, .3), n=6)
            a = (p - k).normalized()
            revolution(m, ["suie", "rouille", "rouille", "acier"], [(.66, 0), (.92, .35), (.86, 1.35), (1.02, 1.55), (.7, 1.75)], n=10, axe=a, centre=k + a * .3)
            for t in range(4):
                q = k + a * 1.0
                rivet(m, q + V((s * .9 * math.cos(t * 1.57 - .8), .9 * math.sin(t * 1.57 - .8), 0)), .14)
        with m.art("Main" + c):
            main_ouverte(m, "fonte", p, S(.12, -.3, -1), S(1, -.2, 0), .9, ongles="griffe", ecart=1.0, plie=.3, doigts=3, longueur=1.05)
            cercle(m, "acier", p, (s * .15, -.35, -1), .72, .14, n=10)
    # ---------------------------------------------------------------- jambes trapues
    for s, c in ((1, "G"), (-1, "D")):
        S = lambda x, y, z: V((s * x, y, z))
        h, g, p = S(1.7, .35, 4.1), S(2.4, -.5, 2.55), S(2.5, .1, 1.0)
        jambe(m, c, h, g, p, (1.05, .75, .62), ("fonte", "rouille", "fonte"), (.9, 1.9, .9))
        with m.art("Hanche" + c):
            m.bloc("suie", h, (.95, .95, .95), n=8)
            cercle(m, "acier", h.lerp(g, .5), g - h, 1.02, .17, n=12)
        with m.art("Genou" + c):
            m.bloc("acier", g + V((0, -.45, 0)), (.68, .55, .72), n=8)
            rivet(m, g + V((0, -1.0, 0)), .22)
            cercle(m, "cuivre", g.lerp(p, .72), p - g, .84, .14, n=12)
        with m.art("Pied" + c):
            for k in (-1, 0, 1):
                x = 2.5 + k * .6
                boite(m, "acier", S(x, -1.05 - (.15 if k == 0 else 0), .42), (.5, .75, .6), biseau=.2)
                m.griffe("griffe", S(x, -1.35 - (.15 if k == 0 else 0), .48), (s * k * .2, -1, 0), 1.0, .27, chute=.5)
            m.griffe("griffe", S(2.6, .75, .5), (0, 1, 0), .6, .2, chute=.6)
    # ---------------------------------------------------------------- ailes de tôle sur quatre doigts
    with m.miroir():
        with m.art("AileG"):
            r0, coude = V((1.7, 1.6, 8.9)), V((4.1, 2.2, 11.6))
            bouts = [V((8.9, 2.3, 13.3)), V((9.4, 2.5, 10.4)), V((7.9, 2.4, 8.0)), V((5.2, 2.2, 6.9))]
            tube(m, "fonte", [r0, coude], [.48, .38], n=7)
            m.bloc("fonte", coude, (.5, .45, .5), n=8)
            m.corne("griffe", [coude, coude + V((.1, -.05, .75)), coude + V((.55, -.1, 1.25))], .24, n=5)
            for i, b in enumerate(bouts):
                mi = coude.lerp(b, .55) + V((0, 0, .35))
                tube(m, "fonte", [coude, mi, b], [.3, .21, .09], n=6, cote=(0, 1, 0))
                m.bloc("acier", mi, (.27, .27, .27), n=6)
                m.griffe("griffe", b, (b - mi), .55, .12)
            pans = [(coude, bouts[0], bouts[1]), (coude, bouts[1], bouts[2]), (coude, bouts[2], bouts[3]), (coude, bouts[3], r0)]
            for i, (o, a, b) in enumerate(pans):
                dy = V((0, .07, 0))
                creux = a.lerp(b, .5).lerp(o, .24)
                for t in ((o, a, creux), (o, creux, b)):
                    m.plaque("tole" if i % 2 == 0 else "rouille", [q + dy for q in t], .14, normale=(0, -1, 0))
                for q in (.45, .8):
                    for face_y in (-.06, .2):
                        rivet(m, o.lerp(creux, q) + V((0, face_y, 0)), .11)
    # ---------------------------------------------------------------- queue annelée et marteau
    voie = [V(p) for p in ((0, 1.6, 3.9), (.1, 2.6, 3.1), (.45, 3.55, 2.45), (1.2, 4.2, 2.05), (2.25, 4.6, 1.8), (3.4, 4.55, 1.7), (4.5, 4.1, 1.7), (5.35, 3.35, 1.75), (5.9, 2.4, 1.85))]
    for i in range(8):
        a, b = voie[i], voie[i + 1]
        r = 1.08 - i * .085
        with m.art("Queue1" if i < 4 else "Queue2"):
            d = b - a
            m.loft([(a - d * .08, r * .8, r * .8), (a + d * .2, r, r), (a + d * .8, r * .93, r * .93), (b + d * .04, r * .7, r * .7)],
                   "fonte" if i % 2 == 0 else "rouille", n=9, debut="rond", fin="rond", cote=(0, 0, 1))
            cercle(m, "acier", a + d * .22, d, r * 1.0, .1, n=10)
            m.corne("acier", [a + d * .5 + V((0, 0, r * .75)), a + d * .75 + V((0, 0, r + .35)), a + d * 1.05 + V((0, 0, r + .5))], r * .3, n=4)
    with m.art("Queue2"):
        axe = (voie[-1] - voie[-2]).normalized()
        c = voie[-1] + axe * .75
        travers = V((-axe.y, axe.x, 0)).normalized()
        tube(m, "suie", [voie[-1] - axe * .2, c], .42, n=8)
        boite(m, "acier", c, (1.45, 3.1, 1.7), avant=travers, biseau=.2)
        for s in (-1, 1):
            boite(m, "fonte", c + travers * s * 1.4, (1.7, .55, 1.95), avant=travers, biseau=.18)
        boite(m, "suie", c, (1.6, .8, 1.85), avant=travers, biseau=.15)
        for s in (-1, 1):
            for t in (-.8, .8):
                rivet(m, c + axe * .74 * s + travers * t + V((0, 0, .45)), .14)
        boite(m, "feu", c + V((0, 0, .9)), (.3, 1.2, .1), avant=travers, biseau=.02)


THEME = "feu"
JEU = {"m1": "coup_queue", "allure": "lourd", "cone": {"variante": "souffle", "effet": "brulure"}, "charge": {"variante": "ruee"}}
