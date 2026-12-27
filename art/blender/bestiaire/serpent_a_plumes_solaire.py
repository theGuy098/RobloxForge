"""Quetzal solaire (fiche 25) : serpent à plumes enroulé puis dressé, collerette de plumes, disque solaire d'or derrière la tête, petites ailes."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "serpent_a_plumes_solaire", "Serpentiforme", 9, 8900, "boss"
ARTICULATIONS_EN_PLUS = {"Machoire": "Tete"}
MATIERES = {
    "jade": {"hex": "#119C6B", "matiere": "ecaille"},
    "turquoise": {"hex": "#23D3B0", "matiere": "ecaille"},
    "rouge": {"hex": "#E63950", "matiere": "plume"},
    "or": {"hex": "#FFB000", "matiere": "metal"},
    "bronze": {"hex": "#B87408", "matiere": "metal"},
    "nuit": {"hex": "#1E3A6E", "matiere": "plume"},
    "creme": {"hex": "#F5E8C7", "matiere": "ecaille"},
    "sable": {"hex": "#D9C08C", "matiere": "ecaille"},
    "bouche": {"hex": "#8E2540", "matiere": "peau"},
    "sombre": {"hex": "#10261F", "matiere": "cuir"},
    "ivoire": {"hex": "#FFF8E6", "matiere": "os"},
}


def ecailles(f):
    return "turquoise" if (int(f.i) + int((f.c + 1) * 2.2)) % 3 == 0 else "jade"


def peau(f):
    if f.h < -.5:
        return "sable" if int(f.i) % 2 else "creme"
    return ecailles(f)


def plumet(m, base, d, l, w, roles=("turquoise", "or", "rouge"), ep=.09, n=4):
    d = V(d).normalized()
    cote = V((-d.z, 0, d.x)) if abs(d.y) < .8 else V((1, 0, 0))
    plume(m, lambda f: roles[min(2, int(f.i))], base, tuple(d), l, w, ep, tuple(cote.normalized()), n=n)


def modele(m):
    # corps : queue -> anneaux (un tour et demi) -> cou en S
    pts, ray = [], []
    for i in range(29):
        t = i / 28
        a = .12 - (1 - t) * math.tau * 1.22 + math.pi / 2
        r = 2.75 - .65 * t if t < .75 else 2.21 - (t - .75) * 6.2
        pts.append(V((math.cos(a) * r, .35 + math.sin(a) * r, .45 + .45 * min(t * 3, 1) + max(0, t - .5) * 1.2 + max(0, .22 - t) * 7)))
        ray.append(min(.74, .12 + t * 2.0))
    pts += [V((0, .15, 1.9)), V((0, -.65, 2.55)), V((0, -.95, 3.45)), V((0, -.7, 4.35)), V((0, -.15, 5.1)), V((0, .2, 5.9)), V((0, .1, 6.65)), V((0, -.35, 7.15))]
    ray += [.76, .76, .74, .68, .62, .56, .52, .5]
    coupes = [("S7", 0, 8), ("S6", 8, 16), ("S5", 16, 23), ("S4", 23, 29), ("S3", 29, 31), ("S2", 31, 33), ("S1", 33, 36)]
    m.pivot("Racine", (0, .35, 0))
    for nom, a, b in coupes:
        m.pivot(nom, pts[b])
    m.pivot("Tete", pts[-1])
    m.pivot("Machoire", (0, -.55, 7.2))
    for nom, a, b in coupes:
        cou = nom in ("S1", "S2", "S3")
        with m.art(nom):
            sec = courbe([(pts[i], ray[i], ray[i]) for i in range(a, b + 1)], k=3 if cou else 2)
            L(m, sec, peau, n=14, haut=(0, 1, 0) if cou else (0, 0, 1), debut="pointe" if nom == "S7" else "rond", fin="rond")
    # crête de plumes dorsales : sur le dos du cou et le dessus des anneaux
    for nom, a, b in coupes:
        with m.art(nom):
            if nom in ("S1", "S2", "S3"):
                for i in range(a, b):
                    for u in (.25, .75):
                        p, r = pts[i].lerp(pts[i + 1], u), ray[i]
                        t = (pts[i + 1] - pts[i]).normalized()
                        dos = V((1, 0, 0)).cross(t).normalized()
                        if dos.y < 0:
                            dos = -dos
                        d = (dos - t * .7).normalized()
                        plume(m, lambda f: "or" if f.i == 0 else "rouge", p + dos * r * .8, tuple(d), .85, .24, .08, (1, 0, 0), n=4)
            else:
                for i in range(a + (2 if nom == "S7" else 0), b, 2):
                    p, r = pts[i], ray[i]
                    t = (pts[i + 1] - pts[i]).normalized()
                    d = (V((0, 0, 1)) - t * .8).normalized()
                    plume(m, lambda f: "or" if f.i == 0 else "rouge", p + V((0, 0, r * .82)), tuple(d), .75, .2, .08, tuple(t.cross(d).normalized()), n=4)
    # seconde rangée de la crête sur les anneaux
    for nom, a, b in coupes[:4]:
        with m.art(nom):
            for i in range(max(a, 3) + 1, b, 2):
                p, r = pts[i], ray[i]
                t = (pts[i + 1] - pts[i]).normalized()
                d = (V((0, 0, 1)) - t * .8).normalized()
                plume(m, lambda f: "or" if f.i == 0 else "rouge", p + V((0, 0, r * .82)), tuple(d), .6, .18, .08, tuple(t.cross(d).normalized()), n=4)
    # bouquet de queue
    with m.art("S7"):
        q = pts[0]
        d0 = (pts[0] - pts[2]).normalized()
        for dz, lat, role, l in ((.9, 0, "rouge", 1.7), (.55, .4, "nuit", 1.6), (.55, -.4, "nuit", 1.6), (.2, .2, "turquoise", 1.4), (1.35, -.1, "nuit", 1.3), (1.25, .25, "rouge", 1.2)):
            d = (d0 + V((0, 0, dz)) + V((-d0.y, d0.x, 0)) * lat).normalized()
            plume(m, role, q, tuple(d), l, .32, .1, tuple(d.cross(V((0, 0, 1))).normalized()), n=4)

    # collier d'or et pendentif de jade
    with m.art("S1"):
        for z, y, r in ((6.55, .12, .56), (6.3, .15, .58)):
            tube(m, "or", [(math.cos(a) * r, y + math.sin(a) * r, z) for a in [i / 12 * math.tau for i in range(13)]], .11, n=5, debut="rien", fin="rien")
        boite(m, "or", (0, -.62, 6.0), (.62, .18, .72))
        m.bloc("turquoise", (0, -.74, 6.0), (.2, .1, .26), n=6, k=1)
        boite(m, "bronze", (0, -.64, 5.54), (.2, .1, .2))

    # ailes : couvertures turquoise, rémiges rouges, dessous bleu nuit
    with m.art("S2"):
        with m.miroir():
            E, C, B = V((.45, .3, 5.0)), V((1.7, .45, 5.85)), V((3.0, .45, 6.15))
            tube(m, "jade", [E, C, B], [.3, .24, .1], n=6, cote=(0, 1, 0))
            for i in range(9):      # rémiges rouges en éventail
                u = i / 8
                base = E.lerp(C, min(1, u * 2)).lerp(C.lerp(B, max(0, u * 2 - 1)), u) + V((0, .06, 0))
                a = -1.35 + 1.75 * u
                plumet(m, base, (math.cos(a), 0, math.sin(a)), 1.7 + 1.1 * u, .3, ("nuit", "rouge", "rouge"), n=6)
            for i in range(8):
                u = i / 7
                base = E.lerp(C, min(1, u * 2)).lerp(C.lerp(B, max(0, u * 2 - 1)), u) + V((0, -.06, -.02))
                a = -1.45 + 1.75 * u
                plumet(m, base, (math.cos(a), 0, math.sin(a)), 1.15 + .6 * u, .3, ("turquoise", "turquoise", "nuit"), n=6)
            for i in range(6):
                u = i / 5
                base = E.lerp(C, min(1, u * 2)).lerp(C.lerp(B, max(0, u * 2 - 1)), u) + V((0, -.17, .1))
                a = -1.5 + 1.6 * u
                plumet(m, base, (math.cos(a), 0, math.sin(a)), .65, .24, ("jade", "turquoise", "turquoise"), n=6)

    # disque solaire gravé, signes inventés
    with m.art("Tete"):
        c = V((0, .55, 8.35))
        revolution(m, ["bronze", "bronze", "or", "or", "bronze", "or", "or"],
                   [(0, -.2), (1.7, -.2), (1.85, 0), (1.72, .22), (1.42, .24), (1.28, .14), (.5, .2), (0, .3)], n=24, axe=(0, -1, 0), centre=tuple(c))
        def au(a, r, y=-.24):
            return c + V((math.cos(a) * r, y, math.sin(a) * r))
        for i in range(12):
            a = i / 12 * math.tau
            m.loft([(au(a, .72), .13, .05), (au(a, 1.22), 0, 0)], "bronze", n=4, fin="pointe", cote=(-math.sin(a), 0, math.cos(a)), haut=(0, -1, 0))
            m.bloc("bronze", tuple(au(a + .26, 1.57, -.25)), (.11, .07, .11), n=6, k=1)
        tube(m, "bronze", [au(i / 14 * math.tau, .62, -.3) for i in range(15)], .07, n=4, debut="rien", fin="rien")
        for a in (0, 1.57, 3.14, 4.71):      # picots du pourtour
            m.loft([(au(a + .78, 1.75, 0), .26, .12), (au(a + .78, 2.15, 0), 0, 0)], "or", n=4, fin="pointe", cote=(-math.sin(a + .78), 0, math.cos(a + .78)), haut=(0, -1, 0))
        # collerette : seize plumes rayonnantes sur les côtés et le bas
        for i in range(16):
            a = math.pi * (-1.19 + 1.38 * i / 15)
            d = (math.cos(a), 0, math.sin(a))
            plumet(m, (d[0] * .55, .22 + .08 * (i % 2), 7.6 + d[2] * .55), d, 1.95 if i % 2 else 1.65, .27, ("turquoise", "or", "rouge") if i % 2 else ("jade", "rouge", "rouge"), n=6)

    # tête large, gueule grande ouverte
    haut = [((0, .05, 7.55), .7, .5), ((0, -.6, 7.78), .96, .55), ((0, -1.35, 7.75), .78, .4), ((0, -2.0, 7.66), .52, .26)]
    bas = [((0, -.2, 7.1), .55, .2), ((0, -.9, 7.05), .68, .22), ((0, -1.5, 7.1), .55, .18), ((0, -1.95, 7.15), .36, .13)]
    gueule(m, haut, bas, (0, -.3, 7.25), .48, lambda f: "creme" if f.h < -.75 else ("turquoise" if f.h > .75 else "jade"), lambda f: "creme" if f.h < .3 else "jade",
           dents_haut=[(.9, .7, .62), (.97, .25, .16), (.76, .85, .2), (.62, .9, .17)],
           dents_bas=[(.9, .7, .34), (.96, .25, .14), (.72, .88, .17)], r_dent=.11, n=14)
    with m.art("Machoire"):
        tube(m, "rouge", [(0, -.9, 6.85), (0, -1.6, 6.45), (0, -2.05, 6.3)], [.2, .14, .08], n=6)
        for s in (-1, 1):
            tube(m, "rouge", [(0, -2.03, 6.3), (s * .18, -2.35, 6.3)], [.07, 0], n=4)
    with m.art("Tete"):
        with m.miroir():
            # grands yeux d'or sous une arcade sévère
            m.bloc("sombre", (.66, -1.18, 7.96), (.31, .36, .27), n=9)
            m.bloc("or", (.75, -1.28, 7.95), (.28, .3, .21), n=9)
            m.bloc("sombre", (.9, -1.52, 7.94), (.14, .07, .18), n=6)
            m.bloc("ivoire", (.93, -1.56, 8.04), (.05, .04, .05), n=5, k=1)
            tube(m, "turquoise", [(.2, -1.72, 8.0), (.62, -1.56, 8.2), (.96, -1.15, 8.3), (1.02, -.6, 8.36)], [.1, .17, .16, .04], n=6)
            m.bloc("sombre", (.2, -2.2, 7.82), (.09, .07, .08), n=6, k=1)
            # boucles d'or aux joues
            tube(m, "or", [(1.08, -.35 + math.cos(a) * .32, 7.55 + math.sin(a) * .32) for a in [i / 10 * math.tau for i in range(11)]], .1, n=5, debut="rien", fin="rien")
            m.bloc("turquoise", (1.08, -.35, 7.55), (.12, .18, .18), n=8, k=1)
            for i, (y, z) in enumerate(((-.7, 8.2), (-.3, 8.15))):
                plume(m, lambda f: "jade" if f.i == 0 else "turquoise", (.55, y, z), (.45, .75, .45), .85, .2, .08, (1, 0, -.4), n=4)
        # diadème
        for x, l in ((0, 1.0), (-.36, .75), (.36, .75)):
            plumet(m, (x, -.55, 8.2), (x * .6, .05, 1), l, .2, ("or", "rouge", "rouge"))
        boite(m, "or", (0, -1.05, 8.24), (.62, .3, .22))
        m.bloc("turquoise", (0, -1.22, 8.25), (.12, .08, .11), n=6, k=1)
    m.fermer()


THEME = "lumiere"
COULEURS_EFFET = ((255, 176, 0), (35, 211, 176))
JEU = {"m1": "morsure", "allure": "rampant", "cone": {"variante": "rayon", "effet": "brulure"}, "charge": {"variante": "bond"}}
