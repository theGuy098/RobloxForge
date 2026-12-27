"""Kitsune sakura (fiche 03, boss) : renard blanc assis, neuf queues en éventail à pointes roses, masque porté de côté, corde rouge et blanche à grelot."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "kitsune_sakura", "Quadrupede", 8, 8400, "boss"
ARTICULATIONS_EN_PLUS = {"QueuesG": "Queue1", "QueuesD": "Queue1"}
MATIERES = {
    "blanc": {"hex": "#FFF4F1", "matiere": "poil"},
    "masque": {"hex": "#FFF4F1", "matiere": "os"},
    "rose": {"hex": "#FF9EBB", "matiere": "poil"},
    "framboise": {"hex": "#C93C63", "matiere": "tissu"},
    "nuit": {"hex": "#2E2A4F", "matiere": "cuir"},
    "or": {"hex": "#E8B54A", "matiere": "metal"},
    "iris": {"hex": "#F2AE1C", "matiere": "cristal"},
    "feu": {"hex": "#7FE3FF", "matiere": "lueur"},
    "ivoire": {"hex": "#FFFFFF", "matiere": "os"},
}


def peau(m, x, z, dec=0.0):
    t = sur_peau(m, (x, -7, z), (0, 1, 0))
    return V((x, (t[0].y if t else -2.0) - dec, z))


def tete(m):
    with m.art("Tete"):
        L(m, courbe([((0, -.05, 5.6), .65, .62), ((0, -.55, 5.68), 1.22, 1.05), ((0, -1.15, 5.62), 1.22, .98), ((0, -1.7, 5.36), .84, .66), ((0, -2.15, 5.14), .45, .36),
                     ((0, -2.6, 5.1), .24, .2), ((0, -2.82, 5.11), .09, .09)], k=2), "blanc", n=12, cote=(1, 0, 0), fin="rond")
        m.bloc("nuit", (0, -2.86, 5.22), (.19, .14, .14), n=8)
        # sourire : ligne sombre relevée aux commissures
        with m.miroir():
            tube(m, "nuit", [(0, -2.82, 4.98), (.17, -2.6, 4.9), (.38, -2.25, 4.9), (.56, -1.98, 5.03)], [.045, .045, .04, .012], n=4)
            # joues en mèches pointues
            for base, d, lg, larg in (((.95, -.85, 5.35), (1, .15, -.12), 1.05, .34), ((.9, -.75, 5.05), (.85, .15, -.55), .9, .3), ((.62, -.85, 4.85), (.45, -.1, -.9), .7, .24),
                                      ((1.0, -.6, 5.75), (1, .5, .1), .75, .27)):
                meche(m, "blanc", base, d, lg, larg, .17, leve=.08, n=6)
            # oeil doré en amande, grand, cerné de sombre et étiré vers la tempe
            y = sur_peau(m, (.6, -7, 5.72), (0, 1, 0))[0]
            m.oeil((.6, y.y - .02, 5.72), (.3, -1, .08), .37, .33, incl=.3, iris="iris", contour="nuit", pupille="nuit", reflet="ivoire", fente=False, cerne=1.25)
            tube(m, "framboise", [peau(m, .9, 5.86, .06), peau(m, 1.04, 6.0, .06), peau(m, 1.14, 6.13, .03)], [.075, .055, .01], n=4)
            tube(m, "nuit", [peau(m, .2, 6.06, .05), peau(m, .5, 6.21, .06), peau(m, .9, 6.2, .05)], [.015, .045, .012], n=4)
            # fard rose sous les yeux : deux traits
            for k in range(2):
                tube(m, "rose", [peau(m, .72 + .2 * k, 5.34 - .02 * k, .02), peau(m, .86 + .2 * k, 5.2 - .02 * k, .02)], [.06, .025], n=5)
        # losange rose du front
        c = peau(m, 0, 6.3, .05)
        m.plaque("rose", [c + V((0, -.04, .36)), c + V((.15, 0, .02)), c + V((0, -.08, -.26)), c + V((-.15, 0, .02))], .07, normale=(0, -1, .45))
        # mèches du toupet et de la nuque
        for x, z, lg in ((0, 6.62, .6), (-.35, 6.55, .45), (.35, 6.55, .45)):
            meche(m, "blanc", (x, -.45, z), (x * .5, .7, .6), lg, .22, .14, n=5)
        # grandes oreilles triangulaires à coeur rose
        with m.miroir():
            L(m, [((.68, -.55, 6.35), .56, .3), ((.9, -.52, 6.95), .46, .24), ((1.14, -.45, 7.55), .25, .14), ((1.34, -.4, 8.1), .02, .02)], "blanc", n=8, debut="plat", fin="pointe")
            m.plaque("rose", [(.5, -.92, 6.62), (1.0, -.9, 6.62), (1.13, -.7, 7.3), (1.27, -.52, 7.88), (.85, -.74, 7.3)], .08, normale=(.1, -1, .2))
            m.plaque("framboise", [(.68, -.99, 6.68), (.92, -.98, 6.68), (1.03, -.82, 7.22)], .05, normale=(.1, -1, .2))
            meche(m, "blanc", (.62, -.88, 6.5), (.3, -.1, 1), .55, .16, .1, n=4)
        # bandeau rouge du masque
        pts = []
        for x, z in ((-1.18, 5.98), (-.9, 6.3), (-.5, 6.52), (0, 6.68), (.4, 6.7), (.75, 6.62)):
            pts.append(peau(m, x, z, .06))
        tube(m, "framboise", [V((-1.2, -.5, 5.9))] + pts, .085, n=5, cote=(0, 0, 1))
    m.pivot("Machoire", (0, -1.4, 4.95))
    with m.art("Machoire"):
        L(m, [((0, -1.3, 4.86), .52, .2), ((0, -1.9, 4.86), .34, .16), ((0, -2.45, 4.92), .15, .09)], "blanc", n=8, cote=(1, 0, 0))


def masque(m):
    """Masque de renard porté de biais sur le côté gauche du crâne."""
    N = V((.34, -1, .24)).normalized()
    X = V((1, .34, 0))
    X = (X - N * X.dot(N)).normalized()
    Z = X.cross(N).normalized()
    if Z.z < 0:
        Z = -Z
    r = -.3
    X, Z = X * math.cos(r) + Z * math.sin(r), Z * math.cos(r) - X * math.sin(r)
    c = V((1.02, -1.68, 6.82))
    P = lambda u, v, d=0.0: c + X * u * 1.08 + Z * v * 1.08 + N * d
    with m.art("Tete"):
        tour = [(-.66, .42), (-.34, .56), (0, .5), (.34, .56), (.66, .42), (.7, -.02), (.42, -.4), (.14, -.74), (0, -.8), (-.14, -.74), (-.42, -.4), (-.7, -.02)]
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
        N = 56
        for k, role in ((0, "framboise"), (1, "blanc")):
            pts = []
            for i in range(N + 1):
                a = i / N * math.tau
                rad = V((math.cos(a), math.sin(a), 0)).normalized()
                t = a * 11 + k * math.pi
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
        m.bloc("or", g, (.4, .38, .4), n=12, axe=(0, 0, 1), k=4)
        tube(m, "nuit", [g + V((-.26, -.3, -.14)), g + V((0, -.4, -.18)), g + V((.26, -.3, -.14))], .05, n=4)
        m.bloc("nuit", g + V((0, -.39, -.17)), (.09, .05, .09), n=6)
        anneau = [g + V((math.cos(a) * .4, math.sin(a) * .38, .06)) for a in [i / 12 * math.tau for i in range(13)]]
        tube(m, "or", anneau, .05, n=4, cote=(0, 0, 1))


def corps(m):
    with m.art("Poitrine"):
        L(m, courbe([((0, -.35, 2.3), .72, .7), ((0, -.62, 3.15), .98, .92), ((0, -.62, 3.95), .86, .8), ((0, -.62, 4.6), .66, .62), ((0, -.75, 5.1), .55, .52)], k=2),
          "blanc", n=12, cote=(1, 0, 0))
        # poitrail en touffes à chevrons
        for z, rx, nb, lg, y in ((4.1, .7, 5, .95, -1.28), (3.6, .66, 4, .9, -1.45), (3.1, .45, 3, .8, -1.42)):
            for i in range(nb):
                t = i / (nb - 1) * 2 - 1
                meche(m, "blanc", (t * rx, y + .35 * t * t, z), (t * .35, -.22, -1), lg * (1 - .2 * abs(t)), .26, .14, leve=-.02, n=6)
    with m.art("Cou"):
        collerette(m, "blanc", (0, -.62, 4.8), (0, .3, -1), .72, .7, 11, .6, .22, .12, ouverture=.8, n=5)
    with m.art("Colonne"):
        L(m, courbe([((0, .85, 1.3), .8, .75), ((0, .4, 2.05), .86, .82), ((0, -.2, 2.85), .8, .8), ((0, -.55, 3.4), .72, .72)], k=2), "blanc", n=12, cote=(1, 0, 0))
    with m.art("Bassin"):
        m.bloc("blanc", (0, .85, 1.35), (1.02, 1.0, .95), n=12, k=4)


def pattes(m):
    with m.miroir():
        e, k, p = V((.62, -.95, 3.2)), V((.68, -1.3, 1.75)), V((.72, -1.42, .42))
        with m.art("EpauleAvG"):
            L(m, [(e + V((-.1, .25, .45)), .3, .34), (e, .46, .52), (e.lerp(k, .5), .36, .4), (k, .29, .31)], "blanc", n=10)
            meche(m, "blanc", e + V((.3, 0, -.2)), (.4, .25, -.9), .9, .26, .14, n=5)
        with m.art("CoudeAvG"):
            L(m, [(k + V((0, 0, .15)), .29, .31), (k.lerp(p, .5), .26, .28), (p, .25, .27)],
              lambda f: "rose" if f.t > .7 else "blanc", n=10)
            for z, role in ((.93, "or"), (.78, "framboise")):
                q = k.lerp(p, (k.z - z) / (k.z - p.z))
                tube(m, role, [q + V((math.cos(a) * .29, math.sin(a) * .31, 0)) for a in [i / 10 * math.tau for i in range(11)]], .075, n=4, cote=(0, 0, 1))
        with m.art("PatteAvG"):
            m.patte("rose", (.72, -1.58, 0), .36, .85, .55, griffes="framboise", doigts=3, gl=.2)
            for i in range(3):
                meche(m, "rose", (.72 + (i - 1) * .2, -1.6, .5), ((i - 1) * .1, .05, 1), .42 if i == 1 else .3, .12, .1, n=4)
        h, g = V((.82, .72, 1.6)), V((1.16, -.05, 1.15))
        with m.art("HancheAr" + "G"):
            L(m, courbe([(h + V((-.15, .25, .45)), .35, .45), (h, .58, .85), (h.lerp(g, .55) + V((.1, 0, -.1)), .55, .75), (g, .34, .45)], k=2), "blanc", n=10)
            for i, (dz, dy) in enumerate(((.55, .5), (.05, .65), (-.45, .55))):
                meche(m, "blanc", h + V((.25, dy, dz)), (.35, .9, -.25), .65, .24, .14, n=5)
        with m.art("GenouArG"):
            L(m, [(g, .34, .4), (V((1.12, .15, .5)), .28, .3), (V((1.1, -.35, .32)), .24, .25)], "blanc", n=9)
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
    pts = [(Q(0, 0, 0), .25), (Q(.2, -.18, dy * .5), .36), (Q(.42, -.28, dy), .58 * gros), (Q(.62, -.12, dy), .72 * gros),
           (Q(.8, .14, dy), .6 * gros), (Q(.93, .42, dy), .32 * gros), (Q(1.02, .74, dy), .02)]
    S = courbe([(p, r, r * .72) for p, r in pts], k=2)
    nb = len(S) - 1
    L(m, S, lambda f: "rose" if f.t > .7 or (f.t > .62 and f.i % 2) else "blanc", n=8, debut="rond", fin="pointe", cote=(0, 1, 0))
    # pointes de fourrure qui débordent au départ du rose
    for t, w, r, sg in ((.6, -.14, .66, 1), (.6, -.14, .66, -1)):
        c = Q(t, w, dy)
        meche(m, "blanc", c + n * r * sg * .7 * gros, d + n * sg * .28, lg * .26, .24, .12, cote=n, n=4)
    meche(m, "rose", Q(.8, .14 + .45 * gros, dy), d + n * .45, lg * .2, .2, .1, cote=n, n=4)
    meche(m, "rose", Q(.84, .1 - .35 * gros, dy - .1), d - n * .1, lg * .18, .18, .1, cote=n, n=4)


def queues(m):
    m.pivot("Queue1", (0, 1.4, 1.6))
    m.pivot("Queue2", (0, 1.9, 2.6))
    m.pivot("QueuesG", (.5, 1.6, 1.8))
    m.pivot("QueuesD", (-.5, 1.6, 1.8))
    with m.art("Queue1"):
        m.bloc("blanc", (0, 1.45, 1.6), (.7, .6, .65), n=10)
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
                         (c + V((h * .1, 0, h * .36)), h * .12, h * .12), (c + V((-h * .04, 0, h * .68)), .01, .01)], k=2), "feu", n=8, debut="rond", fin="pointe", cote=(1, 0, 0))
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


THEME = "nature"
COULEURS_EFFET = ((255, 158, 187), (127, 227, 255))
JEU = {"m1": "morsure", "allure": "bondissant", "cone": {"variante": "balayage", "effet": "repousse"}, "charge": {"variante": "bond"}}
