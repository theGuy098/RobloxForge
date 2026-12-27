"""Pharaon scarabion (fiche 07, boss) : buste royal flottant au masque d'or, ailes de scarabée, disque solaire, bas du corps en bandelettes."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "pharaon_scarabee", "Flottant", 9, 8200, "boss"
ARTICULATIONS_EN_PLUS = {"AileG": "Corps", "AileD": "Corps"}
MATIERES = {
    "bleu": {"hex": "#1F4E8C", "matiere": "tissu"},
    "or": {"hex": "#E7B93F", "matiere": "metal"},
    "turquoise": {"hex": "#2BB3A3", "matiere": "tissu"},
    "lin": {"hex": "#EBDDB8", "matiere": "tissu"},
    "linsombre": {"hex": "#C4AD84", "matiere": "tissu"},
    "brun": {"hex": "#3A2416", "matiere": "cuir"},
    "rouge": {"hex": "#FF4D3D", "matiere": "lueur"},
    "email": {"hex": "#C8432F", "matiere": "tissu"},
    "ivoire": {"hex": "#FFF4DA", "matiere": "os"},
}


def ruban(m, pts, larg, ep=.07, role="lin", revers="linsombre"):
    """Bandelette plate enroulée autour de l'axe z : deux faces et deux tranches."""
    P = [V(p) for p in pts]
    A = []
    for p, w in zip(P, larg):
        n = V((p.x, p.y - .05, 0)).normalized()
        h = V((0, 0, w))
        A.append([p + h + n * ep, p - h + n * ep, p - h - n * ep, p + h - n * ep, n])
    for i in range(len(A) - 1):
        a, b = A[i], A[i + 1]
        n = a[4]
        face(m, role, [a[0], a[1], b[1], b[0]], n)
        face(m, revers, [a[3], a[2], b[2], b[3]], -n)
        face(m, "linsombre", [a[0], a[3], b[3], b[0]], (0, 0, 1))
        face(m, "linsombre", [a[1], a[2], b[2], b[1]], (0, 0, -1))


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, 0, 3.6))
    m.pivot("Tete", (0, 0, 5.9))
    m.pivot2("Bras", (1.0, 0, 5.35))
    m.pivot2("Aile", (.55, .4, 5.3))
    # queue de bandelettes : âme effilée et grande spirale qui l'enveloppe
    with m.art("Corps"):
        L(m, courbe([((.05, .25, .08), .02, .02), ((.3, .2, .8), .14, .13), ((-.08, .08, 1.7), .28, .25), ((0, .05, 2.6), .46, .36), ((0, .05, 3.6), .66, .46)], k=2),
          lambda f: "linsombre" if f.i % 2 else "brun", n=8, debut="pointe", fin="rien")
        n = 64
        pts, lg = [], []
        for i in range(n + 1):
            t = i / n
            a = t * 4.6 * math.tau + .6
            r = .9 - .62 * t ** .8 + .1 * math.sin(t * math.pi)
            pts.append((r * math.cos(a) + .12 * math.sin(t * 5), .08 + r * .82 * math.sin(a), 3.55 - 3.2 * t))
            lg.append(.21 - .09 * t)
        ruban(m, pts, lg)
        ruban(m, [pts[-1], (pts[-1][0] + .35, pts[-1][1] - .1, .22), (pts[-1][0] + .7, pts[-1][1] - .15, .42)], [.12, .09, .02])
        # torse bandé
        sec = [((0, .05, 3.35), .7, .48), ((0, .05, 3.7), .68, .47)]
        for z, w, p in ((4.05, .7, .48), (4.45, .82, .55), (4.85, 1.02, .62), (5.25, 1.14, .6), (5.55, .95, .5), (5.78, .45, .34)):
            sec.append(((0, .05, z), w, p))
        L(m, courbe(sec, k=2), lambda f: "linsombre" if f.i % 3 == 0 else "lin", n=12, debut="plat", cote=(1, 0, 0))
        for z, rx, ry, pente in ((3.55, .72, .5, .18), (3.95, .72, .5, -.2), (4.35, .82, .56, .22), (4.75, 1.0, .63, -.16)):
            tube(m, "linsombre" if z > 4 else "lin", [(rx * math.cos(a), .05 + ry * math.sin(a), z + pente * math.cos(a)) for a in [k / 14 * math.tau for k in range(15)]], .07, n=4, cote=(0, 0, 1))
        # grand collier : demi-anneaux de perles posés sur les épaules et la poitrine
        for k, (r, z, role) in enumerate(((.42, 5.78, "or"), (.6, 5.64, "turquoise"), (.78, 5.49, "email"), (.96, 5.33, "bleu"), (1.13, 5.16, "or"))):
            pts = []
            for i in range(17):
                a = i / 16 * math.tau + math.pi / 2
                x, q = math.cos(a) * r, math.sin(a)
                zz = z + q * r * (.45 if q < 0 else .08)
                t = sur_peau(m, (x * .9, .05 + (4 if q > 0 else -4), zz), (0, -1 if q > 0 else 1, 0))
                pts.append(t[0] + t[1] * .09 if t else V((x, .05 + q * r * .55, zz)))
            tube(m, role, pts, .11 if k < 4 else .09, n=5, cote=(0, 0, 1))
        # scarabée du pectoral : l'oeil de braise serti d'or
        c = V((0, -.84, 4.45))
        m.bloc("or", c + V((0, .1, 0)), (.38, .13, .48), n=10)
        L(m, [(c + V((0, -.03, -.36)), .08, .05), (c + V((0, -.08, -.1)), .25, .14), (c + V((0, -.08, .18)), .22, .13), (c + V((0, -.04, .3)), .1, .08)], "rouge", n=8)
        m.bloc("or", c + V((0, -.08, .41)), (.17, .11, .12), n=7)
        with m.miroir():
            for dz, hz in ((.22, .5), (-.02, .1), (-.24, -.45)):
                tube(m, "or", [c + V((.25, 0, dz)), c + V((.52, .04, dz + .02)), c + V((.64, .08, hz))], [.055, .045, .015], n=4)
    # masque d'or : visage étroit, yeux rouges cerclés de khôl, barbe tressée bleue
    with m.art("Tete"):
        L(m, [((0, 0, 5.6), .3, .28), ((0, 0, 6.0), .3, .28)], "or", n=8, debut="plat", fin="plat", cote=(1, 0, 0))
        L(m, [((0, -.28, 5.98), .2, .2), ((0, -.24, 6.22), .42, .4), ((0, -.16, 6.62), .56, .5), ((0, -.1, 7.02), .56, .5), ((0, -.02, 7.34), .42, .38)],
          "or", n=12, cote=(1, 0, 0), haut=(0, -1, 0))
        m.corne("or", [(0, -.67, 6.82), (0, -.8, 6.62), (0, -.84, 6.46)], .11, n=5)
        m.bloc("or", (0, -.73, 6.48), (.12, .08, .07), n=6)
        with m.miroir():
            y = sur_peau(m, (.25, -4, 6.74), (0, 1, 0))[0].y
            m.oeil((.25, y - .03, 6.74), (.2, -1, .02), .18, .1, incl=.14, iris="rouge", contour="brun", pupille="brun", reflet="ivoire")
            tube(m, "brun", [(.4, y - .06, 6.75), (.52, y + .04, 6.78), (.58, y + .18, 6.8)], [.04, .03, .008], n=4)
            tube(m, "brun", [(.07, y - .11, 6.88), (.27, y - .14, 6.97), (.47, y - .02, 6.9)], [.03, .045, .022], n=4)
        y = sur_peau(m, (0, -4, 6.28), (0, 1, 0))[0].y
        tube(m, "email", [(-.17, y + .02, 6.29), (-.07, y - .045, 6.32), (0, y - .035, 6.3), (.07, y - .045, 6.32), (.17, y + .02, 6.29)], [.015, .04, .035, .04, .015], n=4)
        tube(m, "brun", [(-.12, y, 6.22), (0, y - .03, 6.21), (.12, y, 6.22)], [.015, .025, .015], n=4)
        L(m, [((0, -.5, 6.04), .17, .14), ((0, -.62, 5.7), .14, .13), ((0, -.72, 5.35), .12, .11), ((0, -.84, 5.18), .15, .11)], lambda f: "bleu", n=7, debut="plat", fin="plat", cote=(1, 0, 0))
        for p, r in (((0, -.54, 5.9), .18), ((0, -.62, 5.68), .165), ((0, -.69, 5.46), .15), ((0, -.79, 5.25), .15)):
            tube(m, "or", [V(p) + V((r * math.cos(a), r * .85 * math.sin(a), 0)) for a in [k / 8 * math.tau for k in range(9)]], .03, n=4, cote=(0, 0, 1))
        # némès : calotte et pans rayés bleu et or, bandeau, cobra
        raye = lambda f: "bleu" if f.i % 2 else "or"
        pans = [(7.78, .26, .02, .28), (7.68, .55, .02, .5), (7.52, .72, .04, .56), (7.3, .82, .1, .5), (7.08, .84, .16, .44), (6.86, .9, .18, .4),
                (6.64, .98, .18, .38), (6.42, 1.07, .18, .36), (6.2, 1.17, .18, .34), (5.98, 1.25, .18, .32), (5.78, 1.16, .18, .28)]
        L(m, [((0, y_, z), w, p) for z, w, y_, p in pans], raye, n=12, cote=(1, 0, 0), haut=(0, -1, 0), exposant=.7, debut="rond", fin="plat")
        tube(m, "or", [(-.7, -.08, 7.02), (-.52, -.46, 7.18), (-.24, -.64, 7.25), (0, -.68, 7.27), (.24, -.64, 7.25), (.52, -.46, 7.18), (.7, -.08, 7.02)], .08, n=5, cote=(0, 0, 1))
        with m.miroir():
            L(m, courbe([((.67, -.18, 6.7), .14, .12), ((.69, -.38, 6.2), .23, .11), ((.6, -.6, 5.75), .22, .09), ((.55, -.82, 5.3), .2, .08), ((.53, -.86, 5.02), .17, .07)], k=2),
              raye, n=6, cote=(1, 0, 0), exposant=.7, fin="plat")
        tube(m, "or", [(0, -.66, 7.27), (0, -.84, 7.48), (0, -.76, 7.7), (0, -.84, 7.86)], [.08, .09, .08, .1], n=6)
        m.bloc("or", (0, -.88, 7.87), (.19, .09, .17), n=7)
        m.bloc("bleu", (0, -.97, 7.85), (.08, .04, .1), n=6)
        m.bloc("rouge", (0, -.95, 7.99), (.06, .05, .05), n=5)
    # disque solaire derrière la tête : anneau et douze rayons
    with m.art("Corps"):
        c, R = V((0, .66, 7.55)), 1.2
        for r, ep, role in ((R, .15, "or"), (R - .24, .06, "or")):
            tube(m, role, [c + V((r * math.cos(a), 0, r * math.sin(a))) for a in [k / 24 * math.tau for k in range(25)]], ep, n=6, cote=(0, 1, 0))
        for k in range(12):
            a = k / 12 * math.tau + math.pi / 2
            d = V((math.cos(a), 0, math.sin(a)))
            lg = .68 if k % 2 == 0 else .42
            m.corne("or", [c + d * (R + .05), c + d * (R + lg * .5), c + d * (R + lg)], .19, n=4, plat=.55, cote=(0, 1, 0))
        tube(m, "or", [(0, .4, 5.5), (0, .66, 6.35)], [.14, .1], n=5)
    # bras bandés à larges bracelets, sceptres en oblique
    for c, s in (("G", 1), ("D", -1)):
        with m.art("Bras" + c):
            e, k, p = V((s * 1.05, .05, 5.3)), V((s * 1.65, .02, 4.3)), V((s * 1.95, -.72, 3.98))
            L(m, [(e + V((-s * .15, 0, .12)), .3, .3), (e, .37, .37), (e.lerp(k, .5), .28, .28), (k, .25, .25)], lambda f: "linsombre" if f.i == 1 else "lin", n=8)
            L(m, [(k, .25, .25), (k.lerp(p, .55), .23, .23), (p, .18, .18)], "lin", n=8)
            for a, b, t, r in ((e, k, .55, .33), (k, p, .62, .29)):
                d = (b - a).normalized()
                q = a.lerp(b, t)
                m.loft([(q - d * .17, r, r), (q + d * .17, r * .97, r * .97)], "or", n=8, debut="plat", fin="plat")
                m.loft([(q - d * .05, r * 1.07, r * 1.07), (q + d * .05, r * 1.06, r * 1.06)], "turquoise", n=8, debut="plat", fin="plat")
            d = V((s * .55, -.1, .84)).normalized()      # le sceptre monte vers l'extérieur
            h = p + V((s * .05, -.14, -.08))
            bas, haut = h - d * .75, h + d * 1.5
            poing(m, "or", h, d, (s * .1, -1, -.2), .25)
            nb = 8
            for i in range(nb):
                a, b = bas.lerp(haut, i / nb), bas.lerp(haut, (i + 1) / nb)
                m.loft([(a, .085, .085), (b, .085, .085)], "or" if i % 2 == 0 else "bleu", n=6, debut="plat", fin="plat")
            m.bloc("or", bas, (.13, .13, .13), n=6)
            if s > 0:                                     # crosse
                cr = [haut, haut + d * .35, haut + d * .62 + V((.14, 0, .02)), haut + d * .58 + V((.42, 0, -.08)), haut + d * .28 + V((.5, 0, -.22)), haut + d * .14 + V((.34, 0, -.3))]
                for i in range(len(cr) - 1):
                    m.loft([(cr[i], .095, .095), (cr[i + 1], .09, .09)], "bleu" if i % 2 else "or", n=6, debut="rond", fin="rond", cote=(0, 1, 0))
            else:                                         # fléau : trois lanières à perles
                m.bloc("or", haut, (.17, .15, .17), n=7)
                for i, (dx, dz) in enumerate(((-.62, -.02), (-.42, .08), (-.22, .16))):
                    m1 = haut + V((dx * .65, -.04 * i, dz + .12))
                    bout = haut + V((dx, -.05 * i, dz - .55))
                    tube(m, "or", [haut, m1, bout], .04, n=4, cote=(0, 1, 0))
                    for j, role in enumerate(("bleu", "or", "email", "or")):
                        a, b = bout - V((0, 0, j * .2)), bout - V((0, 0, (j + 1) * .2))
                        m.loft([(a, .085 if j % 2 == 0 else .06, .08), (b, .07 if j < 3 else .02, .06)], role, n=5, debut="plat", fin="plat")
    # ailes de scarabée : bord d'attaque doré, trois rangs de plumes-lames (bleu, turquoise, bleu) à liseré d'or
    for c, s in (("G", 1), ("D", -1)):
        with m.art("Aile" + c):
            os_ = [V((s * .55, .45, 5.25)), V((s * 1.45, .55, 5.95)), V((s * 2.35, .6, 6.35)), V((s * 3.1, .6, 6.75))]
            tube(m, "or", os_, [.25, .2, .16, .1], n=7, cote=(0, 1, 0))
            for rang, (nb, lg, larg, dy) in enumerate(((11, 2.35, .27, .12), (9, 1.45, .25, -.02), (8, .8, .22, -.16))):
                for k in range(nb):
                    t = k / (nb - 1)
                    i = min(int(t * 3), 2)
                    b = os_[i].lerp(os_[i + 1], t * 3 - i) + V((0, dy, -.06))
                    a = math.radians(-80 + 132 * t ** 1.05)
                    d = V((s * math.cos(a), .05, math.sin(a)))
                    cote = V((-s * math.sin(a), 0, math.cos(a)))
                    if rang == 0:
                        peint = lambda f: "or" if f.i == 2 and f.t > .85 else "bleu"
                    elif rang == 1:
                        peint = lambda f: "or" if f.i == 2 else "turquoise"
                    else:
                        peint = lambda f: "or" if f.i == 2 else "bleu"
                    plume(m, peint, b, d, lg * (.7 + .5 * t), larg, .06, cote, n=6)


THEME = "sable"
COULEURS_EFFET = ((231, 185, 63), (255, 77, 61))
JEU = {"m1": "lame", "allure": "glissant", "cone": {"variante": "rayon", "effet": "brulure"}, "charge": {"variante": "ruee"}}
