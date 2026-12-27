"""Passeur sans rive (fiche 90, sans image) : spectre encapuchonné sur une barque fantôme, rame-faux, lanterne aux âmes, poupe en tête de héron."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "passeur_sans_rive", "Flottant", 6.5, 7200, "elite"
ARTICULATIONS_EN_PLUS = {"Ames": "BrasD"}
MATIERES = {
    "nuit": {"hex": "#20262E", "matiere": "tissu"},
    "ardoise": {"hex": "#3E4B57", "matiere": "tissu"},
    "bois": {"hex": "#6B5A45", "matiere": "bois"},
    "bois_gris": {"hex": "#3E4B57", "matiere": "bois"},
    "brume": {"hex": "#9AA9A6", "matiere": "os"},
    "lame": {"hex": "#9AA9A6", "matiere": "metal"},
    "lueur": {"hex": "#5FFFE0", "matiere": "lueur"},
    "laiton": {"hex": "#B08D57", "matiere": "metal"},
    "vide": {"hex": "#05080A", "matiere": "cuir"},
}

# demi-barque : (y, demi-largeur, hauteur du plat-bord, hauteur du fond) de la proue (-Y) à la poupe
COQUE = [(-2.75, .12, 1.95, 1.35), (-2.2, .62, 1.55, .7), (-1.3, 1.05, 1.32, .35), (0, 1.22, 1.25, .28), (1.3, 1.08, 1.32, .36), (2.2, .68, 1.6, .7), (2.7, .2, 2.0, 1.3)]


def pan(m, role, haut, bas, larg, normale, dents=2):
    """Pan de tissu déchiré, du haut vers le bas."""
    a, b, n = V(haut), V(bas), V(normale).normalized()
    t = (b - a).cross(n).normalized() * larg
    d = (b - a) * .14
    m.plaque(role, [a - t * .7, a + t * .7, b + t - d, b + t * .55 + d * .6, b + t * .1 - d * 1.2, b - t * .35 + d, b - t * .8 - d * 1.4, b - t], .07, normale=n)


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Corps", (0, .4, 1.6)), ("Tete", (0, .2, 4.85)), ("Ames", (-1.45, -1.2, 3.35))):
        m.pivot(n, p)
    m.pivot2("Bras", (.8, .2, 4.3))

    # ---------------------------------------------------------------- barque
    with m.art("Corps"):
        L(m, [((0, y, f + .14), max(.08, w * .72), .14) for y, w, h, f in COQUE], "bois_gris", n=8, exposant=.6, cote=(1, 0, 0), debut="pointe", fin="pointe")
        with m.miroir():
            # trois virures disjointes par côté, teintes alternées, clous de laiton
            for k, role in enumerate(("bois", "bois_gris", "bois")):
                a, b = k / 3 + .02, (k + 1) / 3 - .03
                prec = None
                for i, (y, w, h, f) in enumerate(COQUE):
                    def pt(t, ecart=0.0):
                        return V((w * (.62 + .46 * t ** .7) + ecart, y, f + (h - f) * t))
                    cur = (pt(a), pt(b), pt(a, -.13), pt(b, -.13))
                    if prec:
                        o0, o1, i0, i1 = prec
                        c0, c1, d0, d1 = cur
                        for q, v in (((o0, c0, c1, o1), (1, 0, 0)), ((i0, d0, d1, i1), (-1, 0, 0)), ((o1, c1, d1, i1), (0, 0, 1)), ((o0, c0, d0, i0), (0, 0, -1))):
                            face(m, role, q, v)
                    prec = cur
                    if 0 < i < 6:
                        m.bloc("laiton", pt((a + b) / 2, .03), (.055, .075, .075), n=5)
            tube(m, "laiton", [(w * 1.09, y, h + .04) for y, w, h, f in COQUE], .085, n=6, cote=(1, 0, 0))
            for y, w, h, f in COQUE[1:-1]:
                tube(m, "bois_gris", [(w * .65, y, f), (w * .98, y, f + (h - f) * .5), (w * 1.12, y, h + .18)], [.08, .09, .08], n=5, cote=(0, 1, 0))
        for y, w in ((-1.5, .9), (1.55, .9)):
            boite(m, "bois", (0, y, 1.05), (w * 1.9, .34, .14))
        for y in (-1.9, -.95, 0, .95, 1.9):
            boite(m, "bois", (0, y, .66 if abs(y) < 1.5 else .95), (1.1 if abs(y) > 1.5 else 1.6, .8, .1))
        # proue en crosse
        tube(m, "bois", courbe_pts([(0, -2.6, 1.5), (0, -3.05, 2.15), (0, -3.05, 2.85), (0, -2.72, 3.12), (0, -2.45, 2.85), (0, -2.65, 2.65)]), [.3, .24, .18, .15, .11, .05], n=7, cote=(1, 0, 0))
        # poupe : cou et tête de héron
        tube(m, "bois", [(0, 2.55, 1.5), (0, 3.05, 2.2), (0, 2.9, 3.0), (0, 2.75, 3.55), (0, 2.95, 3.95)], [.32, .22, .17, .15, .2], n=8, cote=(1, 0, 0))
        L(m, [((0, 2.85, 3.95), .16, .18), ((0, 3.2, 4.05), .28, .28), ((0, 3.55, 3.95), .16, .15)], "bois_gris", n=8, cote=(1, 0, 0))
        m.corne("laiton", [(0, 3.5, 3.95), (0, 4.0, 3.82), (0, 4.45, 3.6)], .14, n=5)
        for dz, lon in ((.28, .9), (.16, .7)):
            tube(m, "brume", [(0, 3.15, 3.95 + dz), (0, 2.75, 4.2 + dz), (0, 3.15 - lon, 4.2 + dz)], [.07, .05, .01], n=4, cote=(1, 0, 0))
        for s in (-1, 1):
            m.bloc("laiton", (s * .24, 3.3, 4.1), (.07, .09, .09), n=6)
            m.bloc("lueur", (s * .29, 3.31, 4.1), (.045, .05, .05), n=5)

    # ---------------------------------------------------------------- robe
    with m.art("Corps"):
        L(m, courbe([((0, .45, .8), .95, .82), ((0, .42, 1.8), .72, .6), ((0, .35, 2.9), .58, .46), ((0, .25, 3.8), .76, .52), ((0, .22, 4.45), .92, .55), ((0, .2, 4.85), .42, .35)], k=2),
          lambda f: "nuit", n=12, cote=(1, 0, 0))
        for k in range(13):
            a = k / 13 * math.tau
            o = V((math.cos(a), math.sin(a), 0))
            pan(m, "ardoise" if k % 2 else "nuit", (o.x * .66, .4 + o.y * .52, 3.0 - .25 * (k % 2)), (o.x * 1.18, .45 + o.y * 1.02, 1.05 + .18 * (k % 3)), .27, o)
        for k in range(10):
            a = (k + .5) / 10 * math.tau
            o = V((math.cos(a), math.sin(a), 0))
            pan(m, "ardoise" if k % 2 == 0 else "nuit", (o.x * .72, .3 + o.y * .5, 4.45), (o.x * 1.14, .32 + o.y * .84, 3.2 + .2 * (k % 3)), .28, o)
        # corde de ceinture et pièces de passage
        L(m, [((0, .35, 2.85), .66, .55), ((0, .35, 3.05), .65, .54)], "bois", n=12, debut="plat", fin="plat", cote=(1, 0, 0))
        for x in (-.3, -.12):
            tube(m, "bois", [(x, -.2, 2.95), (x - .04, -.42, 2.0)], [.055, .045], n=5)
            m.bloc("laiton", (x - .04, -.43, 1.9), (.1, .05, .1), n=8)
        for k in range(5):
            x = (k - 2) * .26
            m.bloc("laiton", (x, -.34 - .04 * (2 - abs(k - 2)), 4.3 - .14 * (2 - abs(k - 2))), (.09, .05, .09), n=7)

    # ---------------------------------------------------------------- capuche : vide noir, deux fentes pâles
    with m.art("Tete"):
        L(m, courbe([((0, -.34, 5.45), .6, .68), ((0, .12, 5.52), .83, .86), ((0, .6, 5.45), .62, .66), ((0, 1.05, 5.2), .1, .1)], k=2), "ardoise", n=12, cote=(1, 0, 0), debut="plat")
        ovale = [(math.cos(k / 16 * math.tau), math.sin(k / 16 * math.tau)) for k in range(16)]
        m.plaque("vide", [(x * .5, -.38, 5.4 + z * .57) for x, z in ovale], .07, normale=(0, -1, 0))
        bord = [V((x * .58, -.42 - max(0, z) * .28, 5.42 + z * .68 + (.2 if z > .99 else 0))) for x, z in ovale]
        for i in range(16):
            tube(m, "nuit", [bord[i], bord[(i + 1) % 16]], .13, n=6)
        m.corne("ardoise", [(0, -.45, 6.2), (0, -.72, 6.3), (0, -.9, 6.1)], .2, n=6)
        with m.miroir():
            m.plaque("lueur", [(.09, -.47, 5.42), (.24, -.47, 5.53), (.42, -.47, 5.62), (.34, -.47, 5.45), (.2, -.47, 5.38)], .05, normale=(0, -1, 0))
            pan(m, "nuit", (.6, -.2, 5.2), (.72, -.45, 4.15), .24, (.3, -1, 0))

    # ---------------------------------------------------------------- bras : grandes manches et mains osseuses
    for s, cote in ((1, "G"), (-1, "D")):
        with m.art("Bras" + cote):
            e, k, p = V((.72 * s, .2, 4.35)), V((1.28 * s, -.15, 3.8)), V((1.42 * s, -.85, 3.9))
            L(m, [(e, .32, .32), (k, .27, .27)], "nuit", n=8)
            L(m, [(k, .26, .26), (k.lerp(p, .75), .38, .4)], "ardoise", n=10, fin="plat")
            pan(m, "nuit", k.lerp(p, .6) + V((0, 0, -.2)), k + V((0, -.2, -1.15)), .2, (s, 0, 0))
            tube(m, "brume", [k.lerp(p, .6), p], [.1, .09], n=6)
            # doigts refermés sur la hampe ou l'anse
            m.bloc("brume", p, (.2, .2, .22), n=7)
            for i in range(4):
                z = p.z + .2 - i * .13
                tube(m, "brume", [(p.x + s * .14, p.y, z), (p.x + s * .09, p.y - .27, z), (p.x - s * .14, p.y - .26, z), (p.x - s * .2, p.y - .06, z)], [.075, .07, .06, .035], n=5)

    # ---------------------------------------------------------------- rame-faux (main gauche)
    with m.art("BrasG"):
        tube(m, "bois", [(1.42, -1.0, 1.0), (1.42, -.98, 3.9), (1.42, -.98, 6.25)], [.11, .13, .12], n=8)
        for z in (1.3, 3.55, 4.3, 5.85):
            tube(m, "laiton", [(1.42, -.99, z - .08), (1.42, -.99, z + .08)], .17, n=8)
        # pelle en bas
        m.plaque("bois", [(1.28, -.99, 1.15), (1.56, -.99, 1.15), (1.85, -.99, .55), (1.72, -.99, .08), (1.12, -.99, .08), (.99, -.99, .55)], .13, normale=(0, -1, 0))
        # faux en haut, pointe vers l'avant
        dos = [(-1.0, 6.3), (-1.5, 6.55), (-2.05, 6.4), (-2.45, 5.95), (-2.65, 5.3)]
        fil = [(-2.3, 5.75), (-1.95, 6.0), (-1.5, 6.05), (-1.0, 5.85)]
        for i in range(4):
            a, b, c, d = dos[i], dos[i + 1], fil[max(0, 2 - i)], fil[3 - i]
            pts = [(1.42, a[0], a[1]), (1.42, b[0], b[1])] + ([(1.42, c[0], c[1])] if i < 3 else []) + [(1.42, d[0], d[1])]
            m.plaque("lame", pts, .1, normale=(1, 0, 0))
        tube(m, "laiton", [(1.42, y, z) for y, z in dos], [.09, .08, .07, .05, .02], n=5, cote=(1, 0, 0))
        m.bloc("lueur", (1.42, -1.0, 6.1), (.19, .19, .19), n=8)

    # ---------------------------------------------------------------- lanterne (main droite) et âmes
    with m.art("BrasD"):
        c = V((-1.45, -1.2, 3.0))
        tube(m, "laiton", [c + V((0, .25, 1.0)), c + V((0, -.02, 1.15)), c + V((0, -.02, .9))], .05, n=5, cote=(1, 0, 0))
        revolution(m, "laiton", [(0, .54), (.52, .52), (.56, .62), (.18, .86), (0, .92)], n=8, centre=c)
        revolution(m, "laiton", [(0, -.66), (.35, -.62), (.52, -.5), (.46, -.4), (0, -.42)], n=8, centre=c)
        for k in range(6):
            a = (k + .5) / 6 * math.tau
            o = V((math.cos(a), math.sin(a), 0))
            tube(m, "laiton", [c + o * .44 + V((0, 0, -.45)), c + o * .56 + V((0, 0, .08)), c + o * .46 + V((0, 0, .58))], .045, n=4)
        m.bloc("laiton", c + V((0, 0, -.74)), (.1, .1, .12), n=6)
    with m.art("Ames"):
        c = V((-1.45, -1.2, 3.05))
        m.bloc("lueur", c, (.22, .22, .27), n=8)
        for k in range(3):
            a0 = k / 3 * math.tau
            pts = [c + V((math.cos(a0 + t) * .34, math.sin(a0 + t) * .34, -.3 + .22 * k + t * .06)) for t in (0, .6, 1.2, 1.8)]
            tube(m, "lueur", pts, [.11, .08, .045, .01], n=5)


def courbe_pts(pts):
    return [V(p) for p in pts]


THEME = "eau"
COULEURS_EFFET = ((95, 255, 224), (154, 169, 166))
JEU = {"m1": "lame", "allure": "glissant", "cone": {"variante": "cri", "effet": "attire"}, "charge": {"variante": "ruee"}}
