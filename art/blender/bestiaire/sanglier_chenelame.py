"""Sanglier chênelame (fiche 75) : bête de charge en coin, garrot en bosse, tête basse à groin plat, défenses en faux, quatre plaques
de chêne imbriquées sur l'échine où sont enchâssés cinq glands-braises, pattes courtes à sabots fendus, fouet moussu."""
import math
import os
import sys

from mathutils import Vector as V

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "monstres_v2"))
from anatomie_b import meche  # noqa: E402
from sculpture_b import courbe, hasard  # noqa: E402

ID = "sanglier_chenelame"
MORPHOTYPE = "Quadrupede"
HAUTEUR = 5.0
TRIANGLES = 6000
RANG = "elite"
ARTICULATIONS_EN_PLUS = {"OreilleG": "Tete", "OreilleD": "Tete"}
MATIERES = {
    "cuir": {"hex": "#6B4B2F", "matiere": "poil"},
    "soie": {"hex": "#3D2A1E", "matiere": "poil"},
    "ventre": {"hex": "#A58D6C", "matiere": "poil"},
    "chene": {"hex": "#3D2A1E", "matiere": "ecorce"},
    "chene_clair": {"hex": "#6B4B2F", "matiere": "ecorce"},
    "aubier": {"hex": "#B5651D", "matiere": "bois"},
    "cupule": {"hex": "#B5651D", "matiere": "ecorce"},
    "mousse": {"hex": "#55702F", "matiere": "mousse"},
    "feuille": {"hex": "#55702F", "matiere": "feuille"},
    "ivoire": {"hex": "#D9CDB0", "matiere": "os"},
    "corne": {"hex": "#3D2A1E", "matiere": "os"},
    "groin": {"hex": "#8E6650", "matiere": "peau"},
    "sombre": {"hex": "#2A1C14", "matiere": "cuir"},
    "bouche": {"hex": "#70332A", "matiere": "peau"},
    "oeil": {"hex": "#FF9F1C", "matiere": "lueur"},
    "braise": {"hex": "#FF9F1C", "matiere": "lueur"},
}


def L(m, pts, peintre, **k):
    k.setdefault("n", 8)
    m.loft(pts, peintre, **k)


def robe(f):
    if f.h < -0.35:
        return "ventre"
    if f.h > 0.3:
        return "soie"
    return "cuir"


def face(m, role, pts, vers):
    pts = [V(p) for p in pts]
    n = sum(((pts[i] - pts[0]).cross(pts[i + 1] - pts[0]) for i in range(1, len(pts) - 1)), V())
    if n.dot(V(vers)) < 0:
        pts.reverse()
    m._verser([(m._art, role, pts)])


def disque(m, roles, anneaux, n=12, centre=None, ovale=1.0):
    """Disques emboîtés face à -Y : anneaux [(x, z, r, y)], un rôle par bande."""
    A = [[V((x + math.cos((k + .5) / n * math.tau) * r, y, z + math.sin((k + .5) / n * math.tau) * r * ovale)) for k in range(n)] for x, z, r, y in anneaux]
    x, z = anneaux[-1][0], anneaux[-1][1]
    for i in range(len(A) - 1):
        for k in range(n):
            j = (k + 1) % n
            mil = (A[i][k] + A[i + 1][j]) / 2
            radial = V((mil.x - x, 0, mil.z - z)).normalized()
            vers = V((0, -1, 0)) + radial * (1.5 if anneaux[i][3] > anneaux[i + 1][3] + .05 else 0)
            face(m, roles[i], [A[i][k], A[i][j], A[i + 1][j]], vers)
            face(m, roles[i], [A[i][k], A[i + 1][j], A[i + 1][k]], vers)
    if centre is not None:
        for k in range(n):
            face(m, roles[-1], [A[-1][k], A[-1][(k + 1) % n], V((x, centre, z))], (0, -1, 0))


def plaque_de_chene(m, peau, y0, y1, demi, leve0, leve1, n=9):
    """Écorce en selle par-dessus l'échine : de y0 (avant, couché) à y1 (arrière, relevé et dentelé), `demi` = demi-angle couvert."""
    ep = .24
    dehors, dedans = [], []
    for j, (t, leve) in enumerate(((0.0, leve0), (.45, (leve0 + leve1) * .5 + .05), (1.0, leve1))):
        rd, ri = [], []
        for i in range(n):
            u = i / (n - 1) * 2 - 1
            th = u * demi
            y = y0 + (y1 - y0) * t
            if j == 2:                                       # bord arrière en festons de chêne
                y += (.14 if i % 2 == 0 else -.04) - .25 * u * u
            if j == 0:
                y += .28 * u * u
            p, rad = peau(th, y)
            sillon = .045 if i % 2 == 0 else -.015            # côtes d'écorce
            bord = 0.55 if i in (0, n - 1) else 1.0
            rd.append(p + rad * (leve * bord + sillon + ep * .5))
            ri.append(p + rad * (leve * bord - ep * .6))
        dehors.append(rd)
        dedans.append(ri)
    axe = V((0, (y0 + y1) / 2, 2.55))
    for j in range(2):
        for i in range(n - 1):
            a, b, c, d = dehors[j][i], dehors[j][i + 1], dehors[j + 1][i + 1], dehors[j + 1][i]
            vers = (a + b + c + d) / 4 - axe
            role = "chene" if i in (2, 5) or j == 0 else "chene_clair"
            face(m, role, [a, b, c], vers)
            face(m, role, [a, c, d], vers)
            a, b, c, d = dedans[j][i], dedans[j][i + 1], dedans[j + 1][i + 1], dedans[j + 1][i]
            face(m, "chene", [a, b, c, d], -vers) if False else None
            face(m, "chene", [a, b, c], -vers)
            face(m, "chene", [a, c, d], -vers)
    for i in range(n - 1):                                   # liseré d'aubier clair qui détoure le bord arrière
        a, b = dehors[2][i], dehors[2][i + 1]
        c, d = b.lerp(dehors[1][i + 1], .2), a.lerp(dehors[1][i], .2)
        r = [((q - axe).normalized()) * .025 for q in (a, b, c, d)]
        face(m, "aubier", [a + r[0], b + r[1], c + r[2]], (a - axe))
        face(m, "aubier", [a + r[0], c + r[2], d + r[3]], (a - axe))
    for i in range(n - 1):                                   # tranches avant et arrière : l'aubier orangé souligne chaque plaque
        for j, sens, role in ((0, -1, "chene_clair"), (2, 1, "aubier")):
            face(m, role, [dehors[j][i], dehors[j][i + 1], dedans[j][i + 1], dedans[j][i]], (0, sens, .3))
    for j in range(2):
        for i, s in ((0, -1), (n - 1, 1)):
            face(m, "chene_clair", [dehors[j][i], dehors[j + 1][i], dedans[j + 1][i], dedans[j][i]], (s, 0, -.5))


def gland(m, p, haut, r):
    """Gland-braise : éclats d'écorce, cupule à écailles bien visible, noix incandescente effilée."""
    p, h = V(p), V(haut).normalized()
    a = h.orthogonal().normalized()
    b = h.cross(a)
    for k in range(5):                                       # éclats d'écorce qui enchâssent
        t = k / 5 * math.tau + .3
        d = a * math.cos(t) + b * math.sin(t)
        meche(m, "chene", p + d * r * .7 - h * r * .5, d + h * .35, r * 1.5, r * .48, r * .2, cote=h.cross(d).normalized(), n=3)
    L(m, [(p - h * r * .7, r * .35, r * .35), (p - h * r * .1, r * 1.15, r * 1.15), (p + h * r * .7, r * 1.38, r * 1.38), (p + h * r * .95, r * 1.18, r * 1.18)],
      "cupule", n=9, debut="rien", fin="rien", cote=a, decale=True)
    L(m, [(p + h * r * .6, r * .92, r * .92), (p + h * r * 1.45, r * .95, r * .95), (p + h * r * 2.15, r * .62, r * .62), (p + h * r * 2.5, r * .22, r * .22), (p + h * r * 2.85, 0, 0)],
      "braise", n=8, debut="plat", fin="pointe", cote=a)


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 1.5, 2.55)), ("Colonne", (0, .75, 2.65)), ("Poitrine", (0, 0, 2.7)),
                 ("Cou", (0, -1.0, 2.75)), ("Tete", (0, -1.6, 2.65)), ("Machoire", (0, -1.95, 2.05)), ("Queue1", (0, 2.6, 2.95)), ("Queue2", (0, 3.15, 2.75))):
        m.pivot(n, p)

    # ================= tronc en coin : énorme garrot, croupe plus basse et étroite
    with m.art("Poitrine"):
        L(m, courbe([((0, -1.55, 2.45), .95, .95), ((0, -.95, 2.7), 1.6, 1.5, 1.45), ((0, -.25, 2.78), 1.72, 1.48, 1.42), ((0, .3, 2.7), 1.55, 1.32, 1.3)], k=2), robe, n=12, decale=True)
    with m.art("Colonne"):
        L(m, [((0, .0, 2.72), 1.5, 1.32, 1.28), ((0, .65, 2.62), 1.34, 1.18, 1.14), ((0, 1.3, 2.55), 1.36, 1.15, 1.1)], robe, n=12, decale=True)
    with m.art("Bassin"):
        L(m, courbe([((0, 1.0, 2.55), 1.34, 1.14, 1.08), ((0, 1.75, 2.55), 1.42, 1.15, 1.05), ((0, 2.45, 2.55), 1.02, .88, .8), ((0, 2.85, 2.6), .45, .42)], k=1), robe, n=12, decale=True)
    with m.art("Cou"):
        L(m, [((0, -.85, 2.62), 1.3, 1.2, 1.15), ((0, -1.45, 2.66), 1.16, 1.08, 1.02), ((0, -1.9, 2.6), .95, .85, .8)], robe, n=10)

    def rayon(th, y):
        axe = V((0, y, 2.6))
        d = V((math.sin(th), 0, math.cos(th)))
        t = m.surface(axe + d * 8, -d, strict=False)
        return (t[0] if t else axe + d * 1.0), d

    # la peau nue est relevée avant toute garniture
    grille = {}

    def peau(th, y):
        cle = (round(th, 3), round(y, 3))
        if cle not in grille:
            grille[cle] = rayon(th, y)
        return grille[cle]
    formes = [(-1.35, -.35, 1.2, .1, .55, "Poitrine"), (-.45, .6, 1.16, .09, .53, "Poitrine"), (.5, 1.55, 1.12, .09, .5, "Colonne"), (1.45, 2.4, 1.06, .09, .46, "Bassin")]
    for y0, y1, demi, l0, l1, art in formes:                  # mesures d'abord
        for i in range(9):
            u = i / 8 * 2 - 1
            for y in (y0 + .28 * u * u, y0 + (y1 - y0) * .45, y1 + (.14 if i % 2 == 0 else -.04) - .25 * u * u):
                peau(u * demi, y)
    dos_nu = [peau(0.0, y)[0] for y in (-.95, -.15, .7, 1.45, 2.05)]
    crete = [peau(th, y) for th, y in ((0, -1.55), (-.25, -1.45), (.25, -1.45), (-.45, -1.3), (.45, -1.3))]
    lichens = [peau(th, y) for th, y in ((-.7, 2.55), (.45, 2.65), (.95, 2.4), (-.55, 2.3), (.25, 2.75), (-1.0, 2.2))]

    for y0, y1, demi, l0, l1, art in formes:
        with m.art(art):
            plaque_de_chene(m, peau, y0, y1, demi, l0, l1)

    # cinq glands-braises enchâssés le long de l'échine
    for k, (p, art) in enumerate(zip(dos_nu, ("Poitrine", "Poitrine", "Colonne", "Bassin", "Bassin"))):
        with m.art(art):
            r = (.29, .34, .34, .3, .25)[k]
            gland(m, p + V((0, 0, .52)), ((.22 if k % 2 else -.22) * (k > 0), .28, 1), r)

    # crinière de soies raides entre la tête et la première plaque
    with m.art("Cou"):
        for k, (p, rad) in enumerate(crete):
            meche(m, "soie", p - rad * .1, rad * .75 + V((0, .7, 0)), .8, .2, .11, leve=.08, cote=(1, 0, 0), n=4)
        for y, z in ((-1.85, 3.45), (-1.55, 3.66)):
            for x in (-.25, 0, .25):
                meche(m, "soie", (x, y, z - abs(x) * .3), (x, .65, .75), .65, .13, .08, leve=.05, cote=(1, 0, 0), n=3)

    # joues : favoris de soies rudes
    with m.art("Tete"), m.miroir():
        for base, d, lg in (((.95, -2.0, 2.35), (.55, .45, -.55), .75), ((.85, -2.2, 2.05), (.4, .3, -.85), .7), ((1.05, -1.75, 2.65), (.55, .75, -.3), .8)):
            meche(m, "soie", base, d, lg, .2, .09, leve=.06, cote=V(d).cross(V((1, 0, 0))).normalized(), n=4)

    # flancs et poitrail : mèches qui débordent sous les plaques
    with m.art("Poitrine"), m.miroir():
        for y, z, lg in ((-1.0, 1.55, .7), (-.45, 1.42, .75), (.15, 1.45, .65)):
            meche(m, "soie", (.95, y, z), (.2, .5, -1), lg, .24, .1, leve=.08, n=4)

    # ================= tête en coin, groin large cerclé
    with m.art("Tete"):
        L(m, courbe([((0, -1.4, 2.7), 1.02, .95, .9), ((0, -2.0, 2.68), 1.18, .92, .86), ((0, -2.55, 2.52), .88, .7, .58),
                     ((0, -3.05, 2.33), .6, .5, .38), ((0, -3.45, 2.24), .52, .46, .36), ((0, -3.66, 2.22), .62, .55, .45)], k=2),
          lambda f: "soie" if f.h > .7 else "cuir", n=12, exposant=.85, fin="plat")
        # boutoir : bourrelet cerclé de cuivre-bois, disque de peau, deux naseaux
        disque(m, ["aubier", "aubier", "groin", "groin"], [(0, 2.23, .66, -3.64), (0, 2.23, .65, -3.82), (0, 2.23, .5, -3.86), (0, 2.23, .42, -3.8), (0, 2.23, .2, -3.84)],
               n=12, centre=-3.84, ovale=.86)
        for s in (-1, 1):
            disque(m, ["sombre"], [(s * .22, 2.24, .14, -3.86), (s * .22, 2.24, .09, -3.9)], n=7, centre=-3.87, ovale=1.35)
        # chanfrein d'écorce : écu frontal à trois écailles
        for y, z, r, role in ((-2.95, 2.83, .26, "chene_clair"), (-2.55, 3.12, .38, "chene"), (-2.08, 3.47, .48, "chene_clair")):
            L(m, [((0, y - .38, z - .2), r * .35, .05), ((0, y, z), r, .11), ((0, y + .34, z + .26), r * .8, .12), ((0, y + .52, z + .42), 0, 0)], role, n=6, debut="rond", fin="pointe", phase=.5)

    # ================= yeux enfoncés sous d'épais sourcils de chêne
    with m.art("Tete"), m.miroir():
        m.oeil((.74, -2.5, 2.9), (.62, -.78, .12), .25, .22, incl=.42, fente=False, cerne=1.4)
        L(m, [((.24, -2.82, 2.96), .1, .09), ((.62, -2.76, 3.2), .21, .16), ((1.02, -2.33, 3.33), .2, .15), ((1.25, -1.85, 3.3), .03, .03)], "chene", n=7, debut="rond", fin="rond")
        for base, d in (((.6, -2.7, 3.3), (.35, .5, .6)), ((.98, -2.35, 3.42), (.7, .6, .45))):
            meche(m, "chene_clair", base, d, .48, .13, .08, cote=(1, -.6, 0), n=3)

    # ================= gueule : babine, langue, mâchoire, petites dents, défenses en faux
    with m.art("Tete"):
        L(m, [((0, -2.0, 2.04), .62, .1), ((0, -3.0, 1.98), .4, .08), ((0, -3.45, 2.0), .28, .06)], "bouche", n=8)
        with m.miroir():
            m.crocs("ivoire", [(.34, -2.85, 1.98), (.3, -3.15, 1.98)], (.1, 0, -1), .2, .07)
    with m.art("Machoire"):
        L(m, [((0, -1.65, 1.92), .82, .26, .34), ((0, -2.5, 1.7), .55, .18, .28), ((0, -3.2, 1.66), .36, .13, .2), ((0, -3.45, 1.7), .22, .1, .12)],
          lambda f: "ventre" if f.h < -.3 else "cuir", n=10)
        L(m, [((0, -2.0, 1.92), .5, .08), ((0, -3.2, 1.79), .24, .06)], "bouche", n=8)
        L(m, [((0, -2.6, 1.9), .2, .06), ((0, -3.12, 1.86), .15, .05)], "groin", n=6)
        with m.miroir():
            m.crocs("ivoire", [(.14, -3.38, 1.77), (.34, -3.15, 1.79)], (.05, -.1, 1), .2, .065)
            # la défense : lame plate, tranchant en dedans, recourbée comme une faux
            lame = courbe([((.45, -2.75, 1.78), .2, .2), ((1.02, -3.15, 1.6), .24, .2), ((1.47, -3.66, 1.82), .34, .13), ((1.6, -3.98, 2.42), .34, .11),
                           ((1.42, -4.05, 3.02), .24, .08), ((1.02, -3.86, 3.45), .0, .0)], k=2)
            m.loft(lame, "ivoire", n=6, debut="rond", fin="pointe", cote=(1, .1, 0), exposant=.8)
            # fil clair et bague de bois à la base
            L(m, [((.7, -2.93, 1.7), .25, .25), ((.96, -3.11, 1.63), .29, .28), ((1.14, -3.29, 1.65), .26, .26)], "aubier", n=8, debut="plat", fin="plat")
    with m.art("Tete"), m.miroir():                           # aiguisoirs : petites défenses du haut
        L(m, courbe([((.45, -3.05, 2.05), .14, .14), ((.76, -3.35, 2.1), .11, .11), ((.82, -3.45, 2.45), 0, 0)], k=2), "ivoire", n=5, debut="rien", fin="pointe")

    # ================= oreilles dressées et crantées
    for c, s in (("G", 1), ("D", -1)):
        m.pivot("Oreille" + c, (s * .85, -1.9, 3.35))
        with m.art("Oreille" + c):
            def p(x, y, z, s=s):
                return V((s * x, y, z))
            L(m, [(p(.78, -1.9, 3.25), .3, .18), (p(1.05, -1.95, 3.75), .34, .13), (p(1.22, -1.86, 4.12), .2, .08), (p(1.36, -1.7, 4.42), 0, 0)], "cuir", n=8, debut="rien", fin="pointe")
            L(m, [(p(.9, -2.07, 3.45), .17, .05), (p(1.07, -2.09, 3.75), .22, .05), (p(1.24, -1.97, 4.12), .03, .02)], "aubier", n=6, debut="rien", fin="pointe")
            for base, bout in ((p(1.3, -1.9, 3.72), p(1.62, -1.78, 3.98)), (p(1.34, -1.86, 3.95), p(1.58, -1.72, 4.28))):   # crans
                meche(m, "cuir", base - (bout - base) * .3, bout - base, .42, .11, .06, cote=(s * -.6, 0, 1), n=3)

    # ================= pattes courtes et trapues, sabots fendus cerclés
    for n, q in (("EpauleAv", (1.15, -.75, 2.3)), ("CoudeAv", (1.3, -.6, 1.42)), ("PatteAv", (1.32, -.85, .62)),
                 ("HancheAr", (1.05, 1.65, 2.45)), ("GenouAr", (1.25, 1.4, 1.5)), ("PatteAr", (1.25, 2.02, .66))):
        m.pivot2(n, q)

    def sabot(x, y):
        for s in (-1, 1):                                     # deux onglons séparés
            cx = x + s * .2
            L(m, [((cx - s * .02, y + .02, .42), .19, .2), ((cx + s * .03, y - .12, .22), .2, .3, .2), ((cx + s * .05, y - .2, .04), .2, .36, .04)], "corne", n=7, debut="rien", fin="plat", cote=(1, 0, 0), haut=(0, -1, 0))
            L(m, [((x + s * .3, y + .3, .42), .09, .09), ((x + s * .34, y + .38, .2), 0, 0)], "corne", n=5, debut="rien", fin="pointe")
        L(m, [((x, y + .03, .36), .43, .34), ((x, y + .02, .55), .38, .32)], "ivoire", n=10, debut="rond", fin="rond", exposant=.85)

    with m.miroir():
        with m.art("EpauleAvG"):
            L(m, [((.95, -.8, 2.9), .4, .55), ((1.3, -.8, 2.35), .58, .76), ((1.34, -.66, 1.82), .46, .54), ((1.31, -.6, 1.36), .36, .4)], robe, n=9)
            # épaulière d'écorce
            for z, y, h, role in ((2.72, -.92, .7, "chene"), (2.28, -.84, .62, "chene_clair")):
                L(m, [((1.6, y, z + h * .55), .2, .1), ((1.8, y, z + .08), .5, .14), ((1.82, y + .06, z - h * .45), .36, .1), ((1.78, y + .12, z - h * .75), 0, 0)], role, n=7, debut="rond", fin="pointe", cote=(0, 1, 0))
        with m.art("CoudeAvG"):
            L(m, [((1.3, -.56, 1.6), .34, .37), ((1.31, -.72, 1.08), .33, .35), ((1.32, -.86, .56), .26, .27)], lambda f: "cuir" if f.i == 0 else "soie", n=9)
            meche(m, "soie", (1.35, -.4, 1.5), (.15, .65, -.8), .55, .2, .09, n=3)
            L(m, [((1.33, -1.04, 1.35), .15, .06), ((1.33, -1.1, 1.05), .28, .09), ((1.33, -1.12, .72), .2, .07), ((1.33, -1.08, .55), 0, 0)], "chene", n=6, debut="rond", fin="pointe", cote=(1, 0, 0))
        with m.art("PatteAvG"):
            sabot(1.32, -.9)
        with m.art("HancheArG"):
            L(m, [((.85, 1.75, 3.05), .3, .45), ((1.12, 1.7, 2.65), .55, .82), ((1.25, 1.55, 2.15), .52, .72), ((1.28, 1.38, 1.5), .34, .4)], robe, n=9)
        with m.art("GenouArG"):
            L(m, [((1.27, 1.32, 1.65), .34, .4), ((1.26, 1.78, 1.28), .3, .34), ((1.25, 2.1, .95), .24, .28)], "cuir", n=9)
        with m.art("PatteArG"):
            L(m, [((1.25, 2.08, 1.08), .25, .28), ((1.25, 2.05, .7), .23, .25), ((1.25, 1.98, .46), .28, .27)], "soie", n=9)
            sabot(1.25, 1.95)

    # ================= queue en fouet à touffe de mousse
    with m.art("Queue1"):
        L(m, [((0, 2.62, 2.95), .19, .19), ((0, 3.0, 2.98), .13, .13), ((0, 3.2, 2.76), .11, .11)], "cuir", n=7)
    with m.art("Queue2"):
        L(m, [((0, 3.17, 2.82), .11, .11), ((0, 3.38, 2.45), .08, .08), ((0, 3.42, 2.15), .09, .09)], "cuir", n=6)
        L(m, [((0, 3.4, 2.3), .14, .14), ((0, 3.46, 1.98), .26, .26), ((0, 3.5, 1.68), .08, .08)], "mousse", n=8, bruit=.22)
        for i in range(6):
            a = i / 6 * math.tau
            meche(m, "mousse" if i % 2 else "feuille", (math.cos(a) * .1, 3.44 + math.sin(a) * .1, 2.05), (math.cos(a) * .35, math.sin(a) * .35 + .1, -1), .62, .12, .05,
                  cote=(-math.sin(a), math.cos(a), 0), n=3)

    # ================= arrière : jeunes branches feuillées et lichen
    with m.art("Bassin"):
        for base, mil, bout in (((0, 2.35, 3.45), (0, 2.85, 3.95), (.05, 2.95, 4.55)), ((.45, 2.3, 3.3), (.85, 2.75, 3.72), (1.2, 2.82, 4.15)),
                                ((-.45, 2.35, 3.3), (-.8, 2.9, 3.6), (-1.15, 3.0, 4.02)), ((.2, 2.6, 3.1), (.45, 3.1, 3.3), (.6, 3.25, 3.7))):
            b, c, d = V(base), V(mil), V(bout)
            m.loft([(b, .13, .13), (c, .085, .085), (d, .03, .03)], "chene_clair", n=5, debut="rien", fin="pointe")
            lat = V((1, -.4, 0)).normalized()
            for q, haut in ((c, .2), (c.lerp(d, .55), .35), (d, .8)):
                for s in (-1, 1):
                    meche(m, "feuille", q, lat * s + V((0, .3, haut)), .42, .14, .045, cote=(lat * s).cross(V((0, 0, 1))), n=3)
    for k, ((p, rad), art) in enumerate(zip(lichens, ("Bassin",) * 6)):
        with m.art(art):
            c = p + rad * (.02 if k in (0, 1, 4) else .3)
            L(m, [(c - rad * .12, .2, .28), (c + rad * .06, .17, .22), (c + rad * .13, 0, 0)], "mousse", n=8, bruit=.3, debut="rien", fin="pointe",
              cote=rad.orthogonal(), plans={0: rad, 1: rad, 2: rad})
    m.fermer()


ANIMATIONS = {}
EFFETS = {}
THEME = "feu"
JEU = {"m1": "corne", "allure": "lourd", "cone": {"variante": "onde", "effet": "brulure"}, "charge": {"variante": "ruee", "effet": "repousse"}}
