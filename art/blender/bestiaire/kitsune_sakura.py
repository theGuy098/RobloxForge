"""Kitsune sakura (fiche 03, boss) : renard rose tendre assis, neuf queues en éventail à pointes roses, masque porté de côté, corde rouge et blanche à grelot."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "kitsune_sakura", "Quadrupede", 8, 8400, "boss"
ARTICULATIONS_EN_PLUS = {"QueuesG": "Queue1", "QueuesD": "Queue1"}
MATIERES = {
    "robe": {"hex": "#FFC6D6", "matiere": "peau"},
    "blanc": {"hex": "#FFF6EC", "matiere": "peau"},
    "masque": {"hex": "#FFF4F1", "matiere": "os"},
    "rose": {"hex": "#F26C92", "matiere": "peau"},
    "framboise": {"hex": "#C93C63", "matiere": "tissu"},
    "nuit": {"hex": "#2E2A4F", "matiere": "cuir"},
    "or": {"hex": "#E8B54A", "matiere": "metal"},
    "iris": {"hex": "#E8A01C", "matiere": "cristal"},
    "feu": {"hex": "#7FE3FF", "matiere": "lueur"},
    "ivoire": {"hex": "#FFFFFF", "matiere": "os"},
}


def peau(m, x, z, dec=0.0):
    t = sur_peau(m, (x, -7, z), (0, 1, 0))
    return V((x, (t[0].y if t else -2.0) - dec, z))


def tete(m):
    with m.art("Tete"):
        # crâne rond et gros : rose tendre dessus, crème dessous
        L(m, courbe([((0, .2, 5.75), .55, .55), ((0, -.3, 5.85), 1.28, 1.14), ((0, -.95, 5.86), 1.48, 1.22), ((0, -1.55, 5.76), 1.28, 1.04), ((0, -1.93, 5.62), .76, .66),
                     ((0, -2.07, 5.55), .2, .2)], k=2), lambda f: "blanc" if f.h < -.45 else "robe", n=12, cote=(1, 0, 0), fin="rond")
        # joues pleines
        with m.miroir():
            m.bloc("blanc", (.86, -1.27, 5.23), (.66, .6, .42), n=8, k=3)
            for base, d, lg, larg in (((1.25, -1.0, 5.35), (1, .2, -.05), .78, .34), ((1.1, -.95, 5.05), (.85, .2, -.5), .66, .28)):
                meche(m, "blanc", base, d, lg, larg, .17, leve=.08, n=4)
        # museau court
        m.bloc("blanc", (0, -1.98, 5.27), (.55, .55, .34), n=10, k=3)
        m.bloc("nuit", (0, -2.52, 5.45), (.17, .12, .12), n=8)
        # grands yeux ronds ambre, reflets blancs, paupière douce
        for sg in (1, -1):
            n_ = V((sg * .3, -1, .04)).normalized()
            t = sur_peau(m, (sg * .66, -7, 5.92), (0, 1, 0))
            c = V((sg * .66, t[0].y if t else -2.0, 5.92))
            u = V((0, 0, 1)) - n_ * n_.z
            u.normalize()
            x = u.cross(n_) * sg
            if x.x * sg < 0:
                x = -x
            revolution(m, ["nuit", "nuit", "iris", "nuit"], [(.36, -.2), (.36, .0), (.33, .04), (.15, .07), (0, .08)], n=12, axe=n_, centre=c)
            m.bloc("ivoire", c + n_ * .08 + u * .1 + x * .1, (.09, .05, .09), n=7)
            m.bloc("ivoire", c + n_ * .07 - u * .13 - x * .1, (.045, .04, .045), n=5)
            Q = lambda a, rr, d: c + x * math.cos(a) * rr + u * math.sin(a) * rr + n_ * d
            tube(m, "nuit", [Q(2.8, .34, .02), Q(2.05, .27, .08), Q(1.2, .27, .09), Q(.5, .37, .05), Q(.3, .6, -.05)], [.03, .055, .065, .07, .012], n=5)
            tube(m, "robe", [Q(2.7, .42, -.02), Q(2.05, .36, .05), Q(1.2, .36, .06), Q(.55, .45, 0)], [.06, .11, .12, .06], n=6)
        with m.miroir():
            # fard rose sous les yeux
            tube(m, "rose", [peau(m, .72, 5.43, .03), peau(m, .9, 5.4, .04), peau(m, 1.08, 5.42, .02)], [.04, .085, .03], n=5)
        # petit sourire
        tube(m, "nuit", [peau(m, 0, 5.36, .02), peau(m, 0, 5.2, .02)], [.03, .03], n=4)
        with m.miroir():
            tube(m, "nuit", [peau(m, 0, 5.2, .02), peau(m, .13, 5.11, .02), peau(m, .25, 5.14, .02), peau(m, .33, 5.23, .02)], [.035, .038, .032, .012], n=4)
        # losange rose du front
        c = peau(m, 0, 6.6, .05)
        m.plaque("rose", [c + V((0, -.02, .3)), c + V((.14, 0, 0)), c + V((0, -.08, -.22)), c + V((-.14, 0, 0))], .07, normale=(0, -1, .5))
        # toupet
        for x, z, lg in ((0, 6.98, .55), (-.35, 6.9, .42), (.35, 6.9, .42)):
            meche(m, "robe", (x, -.6, z), (x * .5, .6, .6), lg, .22, .14, n=4)
        # grandes oreilles à coeur rose
        with m.miroir():
            L(m, [((.78, -.7, 6.7), .58, .3), ((1.05, -.66, 7.3), .47, .23), ((1.32, -.6, 7.88), .26, .14), ((1.52, -.55, 8.4), .02, .02)], "robe", n=8, debut="plat", fin="pointe")
            m.plaque("rose", [(.62, -1.08, 6.98), (1.12, -1.04, 6.98), (1.3, -.84, 7.62), (1.45, -.67, 8.18), (.99, -.9, 7.64)], .08, normale=(.1, -1, .2))
            meche(m, "blanc", (.74, -1.08, 6.85), (.3, -.1, 1), .58, .17, .1, n=4)
        # bandeau rouge du masque
        pts = [peau(m, x, z, .06) for x, z in ((-1.3, 6.35), (-.95, 6.68), (-.5, 6.86), (0, 6.94), (.45, 6.93), (.85, 6.8))]
        tube(m, "framboise", [V((-1.42, -.7, 6.2))] + pts, .08, n=5, cote=(0, 0, 1))
    m.pivot("Machoire", (0, -1.4, 5.1))
    with m.art("Machoire"):
        L(m, [((0, -1.35, 4.96), .55, .22), ((0, -1.9, 4.98), .36, .17), ((0, -2.22, 5.02), .16, .1)], "blanc", n=8, cote=(1, 0, 0))


def masque(m):
    """Masque de renard porté de biais sur le côté gauche du crâne."""
    N = V((.5, -1, .34)).normalized()
    X = V((1, .5, 0))
    X = (X - N * X.dot(N)).normalized()
    Z = X.cross(N).normalized()
    if Z.z < 0:
        Z = -Z
    r = -.38
    X, Z = X * math.cos(r) + Z * math.sin(r), Z * math.cos(r) - X * math.sin(r)
    c = V((1.36, -1.5, 7.28))
    P = lambda u, v, d=0.0: c + X * u * 1.28 + Z * v * 1.22 + N * d
    with m.art("Tete"):
        tour = [(-.66, .42), (-.34, .56), (0, .5), (.34, .56), (.66, .42), (.7, -.02), (.42, -.4), (.14, -.74), (0, -.8), (-.14, -.74), (-.42, -.4), (-.7, -.02)]
        m.plaque("framboise", [P(u * 1.11, v * 1.09, -.1) for u, v in tour], .16, normale=N)
        m.plaque("masque", [P(u, v) for u, v in tour], .3, normale=N)
        m.plaque("masque", [P(u * .8, v * .8, .2) for u, v in tour], .14, normale=N)
        for s in (1, -1):
            m.plaque("masque", [P(s * .2, .45, .04), P(s * .66, .36, .04), P(s * .72, 1.08, .0)], .22, normale=N)
            m.plaque("framboise", [P(s * .33, .52, .17), P(s * .57, .47, .17), P(s * .64, .86, .14)], .06, normale=N)
            # yeux clos en amande relevée et traits rouges
            tube(m, "nuit", [P(s * .12, .0, .3), P(s * .3, .03, .33), P(s * .52, .2, .28)], [.04, .095, .02], n=5)
            tube(m, "framboise", [P(s * .1, .17, .31), P(s * .32, .25, .32), P(s * .6, .38, .26)], [.02, .055, .015], n=4)
            tube(m, "framboise", [P(s * .2, -.2, .31), P(s * .42, -.14, .3), P(s * .62, .02, .22)], [.015, .055, .015], n=4)
            tube(m, "framboise", [P(s * .2, -.36, .29), P(s * .46, -.3, .22)], [.045, .012], n=4)
        m.plaque("or", [P(0, .5, .3), P(.1, .28, .31), P(0, .1, .32), P(-.1, .28, .31)], .07, normale=N)
        for s in (1, -1):
            tube(m, "or", [P(s * .08, .16, .3), P(s * .2, .34, .3), P(s * .22, .48, .28)], [.04, .04, .008], n=4)
        m.bloc("nuit", P(0, -.5, .3), (.1, .08, .08), n=6)
        tube(m, "framboise", [P(-.16, -.6, .28), P(0, -.66, .3), P(.16, -.6, .28)], [.015, .035, .015], n=4)


def corde(m):
    """Corde sacrée torsadée autour du cou, noeud sur le côté droit, grelot d'or."""
    centre = lambda a: V((math.cos(a) * 1.0, -.72 + math.sin(a) * .92, 4.52 + math.sin(a) * .34))
    with m.art("Cou"):
        N = 30
        for k, role in ((0, "framboise"), (1, "blanc")):
            pts = []
            for i in range(N + 1):
                a = i / N * math.tau
                rad = V((math.cos(a), math.sin(a), 0)).normalized()
                t = a * 9 + k * math.pi
                pts.append(centre(a) + rad * math.cos(t) * .14 + V((0, 0, 1)) * math.sin(t) * .14)
            tube(m, role, pts, .16, n=5, cote=(0, 0, 1))
        n = V((-.72, -1.5, 4.3))
        for k, (dx, dz) in enumerate(((-.62, .28), (-.6, -.18))):
            boucle = [n, n + V((dx * .6, -.12, dz + .22)), n + V((dx, -.05, dz)), n + V((dx * .55, -.08, dz - .2)), n]
            tube(m, "framboise" if k == 0 else "blanc", boucle, .13, n=5, cote=(0, 1, 0))
        for dx, role in ((-.5, "blanc"), (-.12, "framboise")):
            bout = n + V((dx, -.3, -.95))
            tube(m, role, [n, n + V((dx * .5, -.3, -.4)), bout], [.15, .14, .13], n=6)
            tube(m, "framboise" if role == "blanc" else "blanc", [bout + V((0, 0, .06)), bout + V((dx * .2, 0, -.35))], [.2, .03], n=6)
        m.bloc("framboise", n, (.23, .2, .22), n=8)
        g = V((.08, -1.95, 3.9))
        tube(m, "or", [g + V((0, .2, .55)), g + V((-.12, .08, .35)), g + V((0, 0, .25)), g + V((.12, .08, .35)), g + V((0, .2, .55))], .06, n=5, cote=(0, 1, 0))
        m.bloc("or", g, (.4, .38, .4), n=10, axe=(0, 0, 1), k=3)
        tube(m, "nuit", [g + V((-.26, -.3, -.14)), g + V((0, -.4, -.18)), g + V((.26, -.3, -.14))], .05, n=4)
        m.bloc("nuit", g + V((0, -.39, -.17)), (.09, .05, .09), n=6)
        anneau = [g + V((math.cos(a) * .4, math.sin(a) * .38, .06)) for a in [i / 12 * math.tau for i in range(13)]]
        tube(m, "or", anneau, .05, n=4, cote=(0, 0, 1))


def corps(m):
    with m.art("Poitrine"):
        L(m, courbe([((0, -.35, 2.3), .72, .7), ((0, -.62, 3.15), .98, .92), ((0, -.62, 3.95), .86, .8), ((0, -.62, 4.6), .66, .62), ((0, -.75, 5.1), .55, .52)], k=2),
          "robe", n=12, cote=(1, 0, 0))
        # poitrail en touffes à chevrons
        for z, rx, nb, lg, y in ((4.1, .7, 5, .95, -1.28), (3.6, .66, 4, .9, -1.45), (3.1, .45, 3, .8, -1.42)):
            for i in range(nb):
                t = i / (nb - 1) * 2 - 1
                meche(m, "blanc", (t * rx, y + .35 * t * t, z), (t * .35, -.22, -1), lg * (1 - .2 * abs(t)), .26, .14, leve=-.02, n=4)
    with m.art("Cou"):
        collerette(m, "blanc", (0, -.62, 4.8), (0, .3, -1), .72, .7, 9, .5, .22, .12, ouverture=.6, n=4)
    with m.art("Colonne"):
        L(m, courbe([((0, .85, 1.3), .8, .75), ((0, .4, 2.05), .86, .82), ((0, -.2, 2.85), .8, .8), ((0, -.55, 3.4), .72, .72)], k=2), "robe", n=12, cote=(1, 0, 0))
    with m.art("Bassin"):
        m.bloc("robe", (0, .85, 1.35), (1.02, 1.0, .95), n=12, k=4)


def pattes(m):
    with m.miroir():
        e, k, p = V((.62, -.95, 3.2)), V((.68, -1.3, 1.75)), V((.72, -1.42, .42))
        with m.art("EpauleAvG"):
            L(m, [(e + V((-.1, .25, .45)), .3, .34), (e, .46, .52), (e.lerp(k, .5), .36, .4), (k, .35, .37)], "robe", n=10)
            meche(m, "robe", e + V((.3, 0, -.2)), (.4, .25, -.9), .9, .26, .14, n=5)
        with m.art("CoudeAvG"):
            m.bloc("robe", k, (.37, .39, .39), n=8)
            L(m, [(k + V((0, 0, .15)), .35, .37), (k.lerp(p, .5), .32, .34), (p, .31, .33)],
              lambda f: "rose" if f.t > .45 else "robe", n=10)
            for z, role in ((.93, "or"), (.78, "framboise")):
                q = k.lerp(p, (k.z - z) / (k.z - p.z))
                tube(m, role, [q + V((math.cos(a) * .36, math.sin(a) * .37, 0)) for a in [i / 10 * math.tau for i in range(11)]], .075, n=4, cote=(0, 0, 1))
        with m.art("PatteAvG"):
            m.patte("rose", (.72, -1.58, 0), .42, .9, .6, griffes="framboise", doigts=3, gl=.2)
            for i in range(3):
                meche(m, "rose", (.72 + (i - 1) * .2, -1.6, .5), ((i - 1) * .1, .05, 1), .42 if i == 1 else .3, .12, .1, n=4)
        h, g = V((.82, .72, 1.6)), V((1.16, -.05, 1.15))
        with m.art("HancheAr" + "G"):
            L(m, courbe([(h + V((-.15, .25, .45)), .35, .45), (h, .58, .85), (h.lerp(g, .55) + V((.1, 0, -.1)), .55, .75), (g, .34, .45)], k=2), "robe", n=10)
            for i, (dz, dy) in enumerate(((.55, .5), (.05, .65), (-.45, .55))):
                meche(m, "robe", h + V((.25, dy, dz)), (.35, .9, -.25), .65, .24, .14, n=5)
        with m.art("GenouArG"):
            L(m, [(g, .34, .4), (V((1.12, .15, .5)), .28, .3), (V((1.1, -.35, .32)), .24, .25)], "robe", n=9)
        with m.art("PatteArG"):
            m.patte("rose", (1.1, -.62, 0), .34, .95, .5, griffes="framboise", doigts=3, gl=.18)


def queue(m, ang, lg, dy, gros=1.0):
    """Une queue en S : elle part de la croupe, gonfle puis se referme en pointe rose."""
    a = math.radians(ang)
    d = V((math.cos(a), 0, math.sin(a)))
    n = V((-math.sin(a), 0, math.cos(a)))
    if math.cos(a) < 0:
        n = -n
    b = V((0, 1.25, 1.55))
    Q = lambda t, w, y: b + d * lg * t + n * w + V((0, y, 0))
    pts = [(Q(0, 0, 0), .28), (Q(.2, -.18, dy * .5), .46), (Q(.42, -.26, dy), .78 * gros), (Q(.62, -.12, dy), .96 * gros),
           (Q(.8, .12, dy), .82 * gros), (Q(.93, .38, dy), .44 * gros), (Q(1.02, .7, dy), .02)]
    S = courbe([(p, r, r * .84) for p, r in pts], k=2)
    nb = len(S) - 1
    L(m, S, lambda f: "rose" if f.t > .86 else "blanc" if f.t > .68 or (f.t > .62 and f.i % 2) else "robe", n=8, debut="rond", fin="pointe", cote=(0, 1, 0))
    # deux mèches roses qui débordent à la pointe
    meche(m, "blanc", Q(.8, .12 + .65 * gros, dy), d + n * .45, lg * .2, .22, .12, cote=n, n=4)


def queues(m):
    m.pivot("Queue1", (0, 1.4, 1.6))
    m.pivot("Queue2", (0, 1.9, 2.6))
    m.pivot("QueuesG", (.5, 1.6, 1.8))
    m.pivot("QueuesD", (-.5, 1.6, 1.8))
    with m.art("Queue1"):
        m.bloc("robe", (0, 1.45, 1.6), (.7, .6, .65), n=10)
    with m.art("Queue2"):
        queue(m, 90, 4.9, 1.0, 1.0)
        queue(m, 67, 4.8, .55)
        queue(m, 113, 4.8, .55)
    with m.miroir():
        with m.art("QueuesG"):
            queue(m, 45, 4.9, 1.0, 1.05)
            queue(m, 22, 4.65, .5, 1.05)
            queue(m, -3, 3.95, .9)


def feux(m):
    with m.art("Poitrine"):
        for c, h in (((3.6, -.3, 5.9), 1.2), ((-3.4, -.6, 6.5), 1.35), ((-3.9, -.2, 3.9), 1.05)):
            c = V(c)
            L(m, courbe([(c + V((0, 0, -h * .38)), .05, .05), (c + V((0, 0, -h * .18)), h * .3, h * .3), (c + V((0, 0, .08 * h)), h * .25, h * .25),
                         (c + V((h * .1, 0, h * .36)), h * .12, h * .12), (c + V((-h * .04, 0, h * .68)), .01, .01)], k=2), "feu", n=6, debut="rond", fin="pointe", cote=(1, 0, 0))
            for s in (1, -1):
                m.corne("feu", [c + V((s * h * .2, 0, -.05)), c + V((s * h * .36, 0, h * .14)), c + V((s * h * .28, 0, h * .38))], h * .09, n=5)
            m.bloc("ivoire", c + V((0, -h * .27, -h * .14)), (h * .12, h * .08, h * .16), n=7)


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Bassin", (0, .85, 1.5))
    m.pivot("Colonne", (0, .4, 2.2))
    m.pivot("Poitrine", (0, -.4, 3.2))
    m.pivot("Cou", (0, -.65, 4.4))
    m.pivot("Tete", (0, -.7, 5.0))
    m.pivot2("EpauleAv", (.62, -.95, 3.2))
    m.pivot2("CoudeAv", (.68, -1.3, 1.75))
    m.pivot2("PatteAv", (.72, -1.42, .42))
    m.pivot2("HancheAr", (.82, .72, 1.6))
    m.pivot2("GenouAr", (1.16, -.05, 1.15))
    m.pivot2("PatteAr", (1.1, -.35, .35))
    corps(m)
    pattes(m)
    tete(m)
    masque(m)
    corde(m)
    queues(m)
    feux(m)
    ramasser(m)


def bas(z):
    """Pattes avant plus courtes d'un quart : les jambes se tassent, le buste et la tête descendent d'autant."""
    return z if z < .6 else .6 + (z - .6) * .7 if z < 3.2 else z - .78


def ramasser(m):
    for (art, _), bm in m.groupes.items():
        if not art.startswith("Queue"):
            for v in bm.verts:
                v.co.z = bas(v.co.z)
    for nom, p in m.pivots.items():
        if not nom.startswith("Queue"):
            p.z = bas(p.z)


THEME = "nature"
COULEURS_EFFET = ((255, 158, 187), (127, 227, 255))
JEU = {"m1": "morsure", "allure": "bondissant", "cone": {"variante": "balayage", "effet": "repousse"}, "charge": {"variante": "bond"}}
