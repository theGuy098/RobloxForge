"""Gardien jade (fiche 61) : lion-gardien de temple assis, crinière en volutes, gueule ouverte, patte sur la boule d'or ajourée."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "gardien_jade", "Quadrupede", 6, 6300, "elite"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "jade": {"hex": "#44B890", "matiere": "peau"},
    "clair": {"hex": "#9BDFBE", "matiere": "peau"},
    "fonce": {"hex": "#1F6650", "matiere": "peau"},
    "or": {"hex": "#E5B847", "matiere": "metal"},
    "rouge": {"hex": "#B5323A", "matiere": "cuir"},
    "bouche": {"hex": "#8E2530", "matiere": "peau"},
    "ivoire": {"hex": "#F3ECD8", "matiere": "os"},
    "sombre": {"hex": "#0F2E26", "matiere": "pierre"},
}


def volute(m, c, n, r, sens=1, role="jade"):
    """Boucle de crinière : bouton bombé et spirale claire dessus."""
    c, n = V(c), V(n).normalized()
    x = n.orthogonal().normalized() if abs(n.z) > .9 else n.cross(V((0, 0, 1))).normalized()
    z = x.cross(n).normalized()
    if z.z < 0:
        z = -z
    m.loft([(c - n * r * .5, r * .95, r * .95), (c + n * r * .15, r, r), (c + n * r * .5, r * .5, r * .5)], role, n=6, debut="rien", fin="plat", cote=x, haut=z)
    pts, ray = [], []
    for i in range(6):
        a = sens * i / 5 * math.tau * 1.15 + 2.2
        q = r * (.82 - .6 * i / 5)
        pts.append(c + (x * math.cos(a) + z * math.sin(a)) * q + n * (r * (.44 + .25 * i / 5)))
        ray.append(r * (.17 - .07 * i / 5))
    tube(m, "clair", pts, ray, n=3, debut="rien", fin="pointe")


def doigts(m, c, l, sens=(0, -1, 0)):
    """Patte : quatre doigts ronds et griffes ivoire, posée en c (centre au sol)."""
    x, y, z = c
    m.bloc("jade", (x, y, z + .28), (l, l * 1.05, .28), n=7, k=2)
    for i in range(4):
        dx = (i - 1.5) * l * .52
        m.bloc("clair" if i in (1, 2) else "jade", (x + dx, y - l * .85, z + .2), (l * .26, l * .38, .2), n=7)
        m.griffe("ivoire", (x + dx, y - l * 1.12, z + .2), (dx * .25, -1, 0), .34, .09, n=4)


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 1.1, 1.2)), ("Colonne", (0, .7, 1.9)), ("Poitrine", (0, 0, 2.6)),
                 ("Cou", (0, -.25, 3.4)), ("Tete", (0, -.5, 3.9)), ("Machoire", (0, -.8, 3.85)), ("Queue1", (0, 1.9, 1.0)), ("Queue2", (0, 2.45, 2.3))):
        m.pivot(n, p)
    for n, q in (("EpauleAv", (.95, -.45, 2.5)), ("CoudeAv", (1.05, -.75, 1.45)), ("PatteAv", (1.05, -1.05, .5)),
                 ("HancheAr", (1.0, 1.05, 1.3)), ("GenouAr", (1.35, .25, .85)), ("PatteAr", (1.35, .35, .3))):
        m.pivot2(n, q)

    # corps assis : croupe basse, poitrail bombé
    with m.art("Bassin"):
        L(m, courbe([((0, 1.95, 1.0), .55, .55), ((0, 1.35, 1.25), 1.08, .98), ((0, .75, 1.75), 1.0, .95)]), "jade", n=12, debut="rond", fin="rien")
    with m.art("Colonne"):
        L(m, [((0, .9, 1.6), .96, .9), ((0, .45, 2.2), 1.06, 1.0), ((0, .1, 2.65), 1.05, .95)], "jade", n=12, debut="rien", fin="rien")
    with m.art("Poitrine"):
        L(m, [((0, .3, 2.3), 1.0, .95), ((0, -.15, 2.8), 1.18, 1.05), ((0, -.2, 3.35), .9, .85), ((0, -.3, 3.75), .65, .6)], "jade", n=12)
        # plastron en bourrelets
        for k, (z, y, w) in enumerate(((3.05, -1.2, .48), (2.68, -1.22, .55), (2.3, -1.08, .5), (1.95, -.85, .4))):
            tube(m, "clair", [(-w, y + .22, z + .1), (-w * .5, y + .03, z - .02), (0, y - .04, z - .06), (w * .5, y + .03, z - .02), (w, y + .22, z + .1)], [.08, .17, .19, .17, .08], n=6, cote=(0, 1, 0))
    # collier rouge, liseré d'or et grelot
    with m.art("Cou"):
        def anneau(role, dz, r, rx=1.12, ry=.98):
            pts = [(math.cos(a) * rx, -.35 + math.sin(a) * ry, 3.5 + dz + math.sin(a) * .22) for a in [i / 12 * math.tau for i in range(13)]]
            tube(m, role, pts, r, n=4 if r < .1 else 6, debut="rien", fin="rien")
        anneau("rouge", 0, .17)
        anneau("or", .16, .055, 1.14, 1.0)
        anneau("or", -.16, .055, 1.14, 1.0)
        m.bloc("or", (0, -1.5, 2.95), (.34, .3, .33), n=8, k=3)
        m.bloc("or", (0, -1.42, 3.28), (.11, .11, .14), n=6)
        tube(m, "fonce", [(-.27, -1.74, 2.9), (0, -1.82, 2.88), (.27, -1.74, 2.9)], .045, n=4)
        m.bloc("sombre", (0, -1.8, 2.8), (.08, .05, .08), n=6)

    # tête large, gueule ouverte
    haut = [((0, -.35, 4.35), .8, .62), ((0, -.95, 4.45), 1.0, .66), ((0, -1.5, 4.32), .88, .42), ((0, -1.92, 4.22), .66, .32)]
    bas = [((0, -.7, 3.92), .66, .2), ((0, -1.2, 3.86), .68, .22), ((0, -1.82, 3.9), .55, .2)]
    gueule(m, haut, bas, (0, -.75, 3.95), .5, "jade", "jade",
           dents_haut=[(.93, .72, .42), (.95, .25, .16), (.8, .85, .2), (.65, .9, .17)],
           dents_bas=[(.93, .75, .36), (.95, .26, .14), (.75, .88, .18)], r_dent=.1, n=10)
    with m.art("Tete"):
        # babines roulées, nez épaté, langue
        with m.miroir():
            tube(m, "clair", [(.04, -2.2, 4.16), (.38, -2.16, 4.09), (.68, -1.9, 4.12), (.9, -1.45, 4.14), (1.0, -1.05, 4.32)], [.09, .14, .13, .12, .08], n=6)
            volute(m, (1.02, -1.12, 4.18), (.85, -.5, 0), .24, -1, "clair")
            m.bloc("jade", (.23, -2.14, 4.38), (.23, .2, .17), n=8, k=2)
            m.bloc("sombre", (.27, -2.34, 4.34), (.09, .04, .055), n=6, k=1)
            # grands yeux féroces, paupière et sourcil en bourrelet
            m.bloc("sombre", (.5, -1.66, 4.82), (.37, .18, .25), n=8, k=2)
            m.bloc("ivoire", (.5, -1.79, 4.8), (.31, .13, .2), n=8, k=2)
            m.bloc("sombre", (.43, -1.93, 4.79), (.13, .05, .15), n=8, k=2)
            tube(m, "clair", [(.05, -1.95, 4.82), (.34, -2.02, 4.98), (.66, -1.9, 5.11), (.98, -1.58, 5.18)], [.1, .15, .13, .05], n=6)
            volute(m, (.98, -1.38, 5.2), (.55, -.85, .15), .2, 1)
            # oreilles
            L(m, [((.95, -.75, 4.85), .24, .15), ((1.35, -.75, 5.18), .2, .1), ((1.62, -.72, 5.45), 0, 0)], "jade", n=6, debut="rien", fin="pointe")
            m.loft([((1.08, -.88, 4.98), .13, .06), ((1.45, -.84, 5.3), 0, 0)], "fonce", n=4, fin="pointe")
        m.bloc("jade", (0, -2.0, 4.58), (.2, .24, .24), n=8, k=2)
        L(m, [((0, -.95, 3.95), .34, .07), ((0, -1.5, 3.76), .34, .09), ((0, -1.9, 3.74), .22, .07)], "rouge", n=8)
        # crinière : masse puis volutes
        L(m, [((0, -.7, 4.55), 1.02, .9), ((0, -.2, 4.55), 1.3, 1.12), ((0, .35, 4.3), 1.1, 1.05), ((0, .6, 3.95), .6, .6)], "fonce", n=12)
        # front
        for x, z, r in ((0, 5.48, .3), (.54, 5.45, .27), (-.54, 5.45, .27)):
            volute(m, (x, -1.14, z - abs(x) * .1), (x * .3, -.8, .5), r, 1 if x >= 0 else -1)
        with m.miroir():
            # couronne autour du visage
            for x, y, z, r in ((1.08, -.98, 5.38, .31), (1.33, -.85, 4.8, .31), (1.38, -.85, 4.22, .32), (1.22, -.95, 3.7, .31), (.82, -1.0, 3.42, .27)):
                volute(m, (x, y, z), (x * .65, -.8, (z - 4.4) * .35), r)
            # second rang, sommet et arrière
            for x, y, z, r in ((.38, -.55, 5.72, .34), (1.0, -.35, 5.5, .35), (1.45, -.25, 4.9, .4), (1.45, -.2, 4.15, .4), (1.15, -.25, 3.55, .34),
                               (.45, .2, 5.55, .4), (1.12, .35, 4.9, .42), (1.1, .45, 4.1, .4), (.5, .72, 4.6, .42)):
                volute(m, (x, y, z), (x, y * 1.2 + .1, z - 4.4), r)
        volute(m, (0, .75, 5.28), (0, .8, .65), .34)

    # pattes avant : la gauche au sol, la droite sur la boule
    with m.art("EpauleAvG"):
        L(m, [((.75, -.15, 2.95), .42, .48), ((.98, -.5, 2.45), .54, .58), ((1.05, -.75, 1.45), .34, .36)], "jade", n=9)
    with m.art("CoudeAvG"):
        L(m, [((1.05, -.7, 1.55), .34, .36), ((1.05, -.92, .95), .33, .34), ((1.05, -1.08, .45), .3, .3)], "jade", n=9)
    with m.art("PatteAvG"):
        doigts(m, (1.05, -1.22, 0), .42)
    with m.art("EpauleAvD"):
        L(m, [((-.75, -.15, 2.95), .42, .48), ((-.98, -.55, 2.45), .54, .58), ((-1.2, -1.0, 1.85), .34, .36)], "jade", n=9)
    with m.art("CoudeAvD"):
        L(m, [((-1.18, -.95, 1.92), .34, .36), ((-1.15, -1.35, 1.7), .33, .32), ((-1.1, -1.55, 1.55), .3, .28)], "jade", n=9)
    with m.art("PatteAvD"):
        doigts(m, (-1.08, -1.62, 1.22), .4)
        # boule sacrée ajourée : cercles d'or entrelacés autour d'un cœur sombre
        c, R = V((-1.08, -1.72, .62)), .62
        m.bloc("fonce", tuple(c), (.3, .3, .3), n=8)
        axes = [V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))] + [V((sx, sy, 1)).normalized() for sx, sy in ((-1, -1), (1, 1))]
        for a in axes:
            u = a.orthogonal().normalized()
            v = a.cross(u)
            ray = R if abs(max(a, key=abs)) > .9 else R * .97
            tube(m, "or", [c + (u * math.cos(t) + v * math.sin(t)) * ray for t in [i / 10 * math.tau for i in range(11)]], .058, n=4, debut="rien", fin="rien")

    # pattes arrière repliées
    with m.miroir():
        with m.art("HancheArG"):
            L(m, [((.9, 1.25, 1.35), .45, .6), ((1.2, .85, 1.2), .58, .75), ((1.35, .3, .85), .36, .4)], "jade", n=9)
            volute(m, (1.78, .9, 1.25), (1, .1, 0), .36)
        with m.art("GenouArG"):
            L(m, [((1.35, .25, .9), .34, .36), ((1.38, .6, .45), .3, .3), ((1.37, .35, .28), .28, .26)], "jade", n=8)
        with m.art("PatteArG"):
            doigts(m, (1.37, .1, 0), .36)

    # queue et flamme d'or
    with m.art("Queue1"):
        tube(m, "jade", courbe([((0, 1.8, .95), 0, 0), ((0, 2.45, 1.25), 0, 0), ((0, 2.62, 1.8), 0, 0), ((0, 2.45, 2.35), 0, 0)]) and [(0, 1.8, .95), (0, 2.45, 1.25), (0, 2.65, 1.85), (0, 2.45, 2.4)], [.34, .28, .25, .23], n=8)
    with m.art("Queue2"):
        tube(m, "jade", [(0, 2.45, 2.35), (0, 2.25, 2.85), (0, 2.3, 3.3)], [.24, .22, .2], n=8)
        m.loft([((0, 2.28, 3.1), .2, .17), ((0, 2.35, 3.55), .46, .25), ((0, 2.5, 4.05), .3, .18), ((0, 2.35, 4.5), .15, .1), ((0, 2.5, 4.95), 0, 0)], "or", n=8, fin="pointe", haut=(0, 1, 0))
        for s in (-1, 1):
            tube(m, "or", [(s * .2, 2.35, 3.4), (s * .55, 2.45, 3.8), (s * .48, 2.5, 4.2), (s * .6, 2.48, 4.45)], [.17, .15, .09, 0], n=6, cote=(0, 1, 0))
    m.fermer()


THEME = "nature"
COULEURS_EFFET = ((143, 216, 181), (229, 184, 71))
JEU = {"m1": "griffes", "allure": "bondissant", "cone": {"variante": "cri", "effet": "etourdit"}, "charge": {"variante": "bond"}}
