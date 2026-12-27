"""Lancier drakéide (fiche 81) : guerrier draconique debout, cuirasse d'ardoise à liserés d'or, hallebarde, collerette, queue."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "lancier_drakeide", "BipedeBestial", 7, 5800, "rare"
ARTICULATIONS_EN_PLUS = {"Queue": "Bassin"}
MATIERES = {
    "rouge": {"hex": "#7C2E2A", "matiere": "ecaille"},
    "brique": {"hex": "#B5503A", "matiere": "ecaille"},
    "creme": {"hex": "#D8C29A", "matiere": "os"},
    "ardoise": {"hex": "#4A4F5C", "matiere": "metal"},
    "or": {"hex": "#E3A83B", "matiere": "metal"},
    "sombre": {"hex": "#1F1B1D", "matiere": "cuir"},
    "oeil": {"hex": "#FFC93C", "matiere": "lueur"},
    "bouche": {"hex": "#4A1416", "matiere": "peau"},
    "ivoire": {"hex": "#FFF6E0", "matiere": "os"},
}


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, .1, 2.6)), ("Poitrine", (0, 0, 3.3)), ("Cou", (0, -.1, 4.55)), ("Tete", (0, -.2, 5.1)), ("Queue", (0, .55, 2.55))):
        m.pivot(n, p)
    with m.art("Bassin"):
        L(m, [((0, .05, 2.3), .5, .42), ((0, .05, 2.75), .68, .52), ((0, .05, 3.2), .56, .45)], "rouge", n=10)
        L(m, [((0, .05, 2.75), .78, .62), ((0, .05, 3.05), .7, .56)], "sombre", n=10, debut="plat", fin="plat")
        boite(m, "or", (0, -.6, 2.9), (.42, .18, .36))
        for x, lg, l in ((0, 1.1, .34),):
            L(m, [((x, -.6, 2.75), l, .09), ((x, -.72, 2.2), l * .85, .08), ((x, -.74, 1.75), 0, 0)], "ardoise", n=6, fin="pointe")
            tube(m, "or", [(-.3, -.69, 2.7), (-.27, -.8, 2.2), (0, -.82, 1.75), (.27, -.8, 2.2), (.3, -.69, 2.7)], .05, n=4, cote=(0, 1, 0))
        with m.miroir():
            L(m, [((.6, -.15, 2.85), .32, .2), ((.92, -.25, 2.3), .34, .12), ((1.0, -.25, 1.95), .1, .06)], "ardoise", n=6, cote=(1, .2, 0))
            tube(m, "or", [(.66, -.45, 2.4), (1.0, -.42, 1.95), (1.22, -.22, 2.4)], .05, n=4, cote=(0, 1, 0))
    with m.art("Poitrine"):
        L(m, courbe([((0, .05, 3.1), .56, .45), ((0, 0, 3.75), .88, .68), ((0, 0, 4.3), 1.05, .7), ((0, -.05, 4.75), .6, .5)], k=2), "ardoise", n=12)
        for pts, r in (([(-.95, -.45, 4.55), (-.5, -.72, 4.05), (0, -.82, 3.8), (.5, -.72, 4.05), (.95, -.45, 4.55)], .08),
                       ([(-.66, -.42, 3.45), (0, -.6, 3.25), (.66, -.42, 3.45)], .09), ([(0, -.8, 3.8), (0, -.66, 3.3)], .06)):
            tube(m, "or", pts, r, n=5, cote=(0, 1, 0))
        m.bloc("oeil", (0, -.8, 4.2), (.17, .12, .2), n=6, k=1)
        # sangle et bouclier dorsal à tête de dragon
        tube(m, "sombre", [(-.85, .2, 4.7), (-.2, -.78, 3.95), (.62, -.58, 3.35)], .09, n=5, cote=(0, 1, 0))
        c = (0, .86, 3.9)
        revolution(m, ["ardoise", "or", "or", "ardoise", "ardoise"], [(0, -.2), (1.08, -.12), (1.18, .06), (1.02, .18), (.55, .3), (0, .36)], n=14, axe=(0, 1, 0), centre=c)
        L(m, [((0, 1.2, 4.05), .34, .3), ((0, 1.45, 3.85), .26, .22), ((0, 1.55, 3.55), .15, .13)], "or", n=8)
        with m.miroir():
            m.corne("or", [(.22, 1.25, 4.25), (.5, 1.35, 4.55), (.6, 1.3, 4.85)], .12, n=5)
            m.bloc("oeil", (.17, 1.48, 4.05), (.07, .06, .05), n=5, k=1)
        for a in range(8):
            t = a / 8 * math.tau + .39
            m.bloc("or", (math.cos(t) * .84, 1.1, 3.9 + math.sin(t) * .84), (.09, .08, .09), n=5, k=1)
        # épaulières
        with m.miroir():
            m.bloc("ardoise", (1.18, 0, 4.55), (.52, .55, .4), n=10, k=2)
            tube(m, "or", [(1.0, -.5, 4.42), (1.5, -.36, 4.3), (1.72, 0, 4.3), (1.5, .36, 4.3)], .08, n=5, cote=(0, 0, 1))
            m.corne("creme", [(1.35, 0, 4.8), (1.62, .05, 5.15), (1.95, .15, 5.3)], .17, n=6)
    with m.art("Cou"):
        L(m, [((0, 0, 4.5), .46, .44), ((0, -.18, 5.2), .38, .38)], "rouge", n=10)
        for z, y in ((4.7, -.42), (4.9, -.52)):
            L(m, [((-.28, y + .1, z), .05, .06), ((0, y - .02, z), .1, .1), ((.28, y + .1, z), .05, .06)], "creme", n=5, cote=(0, 1, 0))

    gueule(m, courbe([((0, .15, 5.55), .42, .4), ((0, -.35, 5.65), .66, .52), ((0, -.9, 5.52), .44, .34), ((0, -1.45, 5.45), .34, .25), ((0, -1.7, 5.44), .2, .16)], k=2),
           [((0, -.15, 5.18), .5, .18), ((0, -.8, 5.15), .38, .15), ((0, -1.55, 5.14), .2, .1)], (0, -.15, 5.25), .26,
           lambda f: "brique" if f.h > .5 else "rouge", lambda f: "creme" if f.h < 0 else "rouge",
           dents_haut=[(.95, .6, .24), (.82, .8, .17), (.7, .85, .15), (.58, .9, .13)], dents_bas=[(.92, .7, .2), (.7, .8, .14)], r_dent=.065)
    with m.art("Tete"):
        with m.miroir():
            m.bloc("sombre", (.14, -1.72, 5.56), (.07, .06, .05), n=5, k=1)
            m.oeil((.45, -.9, 5.78), (.6, -.8, .12), .25, .19, incl=.3, iris="oeil", contour="sombre", pupille="sombre", reflet="ivoire", fente=True)
            tube(m, "rouge", [(.08, -1.12, 5.82), (.4, -1.02, 6.03), (.72, -.62, 6.12), (.86, -.25, 6.14)], [.09, .15, .11, .02], n=5)
            m.corne("creme", [(.4, -.15, 5.95), (.6, .35, 6.3), (.68, .9, 6.45), (.66, 1.35, 6.75)], .21, n=7)
            m.corne("creme", [(.55, -.1, 5.5), (.85, .35, 5.55), (1.0, .75, 5.72)], .13, n=5)
            # collerette : trois pointes reliées par une membrane
            base = V((.52, -.02, 5.45))
            bouts = [V((1.45, .28, 6.25)), V((1.68, .38, 5.4)), V((1.3, .28, 4.72))]
            pts = [V((.55, .05, 5.95)), bouts[0], V((1.2, .24, 5.65)), bouts[1], V((1.1, .22, 5.12)), bouts[2], V((.45, .02, 4.95))]
            for a, b in zip(pts, pts[1:]):
                for d, s in ((-.03, -1), (.03, 1)):
                    o = V((0, d, 0))
                    face(m, "brique", [base + o, a + o, b + o], (0, s, 0))
            for p in bouts:
                tube(m, "or", [base, base.lerp(p, .55), p + (p - base) * .12], [.13, .09, .01], n=5, cote=(0, 1, 0))
        for y, z, lg in ((-.55, 6.12, .3), (-.15, 6.05, .42), (.25, 5.85, .4)):
            m.corne("creme", [(0, y - .08, z - .1), (0, y + .08, z + lg * .6), (0, y + .34, z + lg)], .11, n=5, plat=.6)

    bras(m, "G", (1.25, 0, 4.4), (1.7, .05, 3.5), (1.75, -.5, 2.85), (.36, .27, .22), ("rouge", "rouge"))
    bras(m, "D", (-1.25, 0, 4.4), (-1.8, -.05, 3.55), (-1.95, -.75, 3.55), (.36, .27, .22), ("rouge", "rouge"))
    for c, s, k, p in (("G", 1, V((1.7, .05, 3.5)), V((1.75, -.5, 2.85))), ("D", -1, V((-1.8, -.05, 3.55)), V((-1.95, -.75, 3.55)))):
        with m.art("Coude" + c):
            a, b = k.lerp(p, .3), k.lerp(p, .9)
            tube(m, "ardoise", [a, b], [.36, .31], n=9)
            for q, r in ((a, .39), (b, .34)):
                tube(m, "or", [q + (p - k).normalized() * .06, q - (p - k).normalized() * .06], r, n=9)
            q = k.lerp(p, .55)
            m.corne("creme", [q + V((.25 * s, .05, 0)), q + V((.55 * s, .12, .08)), q + V((.75 * s, .25, .28))], .11, n=5)
    with m.art("MainG"):
        main_ouverte(m, "rouge", (1.75, -.52, 2.83), (.1, -.5, -1), (1, 0, 0), .36, ongles="creme", plie=.45, doigts=3)
        for x in (1.55, 1.85):
            m.griffe("creme", (x, -.88, 2.28), (0, -.6, -1), .2, .05)

    # hallebarde : hampe cordée, lame en aile de dragon
    with m.art("MainD"):
        bas, haut = V((-2.02, -.45, .12)), V((-2.02, -1.12, 6.1))
        axe = (haut - bas).normalized()
        P = lambda z: bas + axe * (z / axe.z)
        main = P(3.45)
        poing(m, "rouge", main, axe, (-.1, -1, 0), .34)
        tube(m, "sombre", [bas, haut], .12, n=8)
        for z in (2.6, 2.85, 3.95, 4.2):
            tube(m, "creme", [P(z) - axe * .06, P(z) + axe * .06], .16, n=8)
        for z, r in ((.3, .2), (5.0, .2), (5.95, .24)):
            tube(m, "or", [P(z) - axe * .13, P(z) + axe * .13], r, n=8)
        m.corne("ardoise", [P(.2), P(0)], .16, n=6)
        t = P(6.0)
        u = V((-.75, -.66, 0)).normalized()          # la lame s'ouvre vers l'avant et l'extérieur, visible de face
        n = tuple(u.cross(V((0, 0, 1))))
        V3 = lambda dy, dz: t - u * dy * 1.12 + V((0, 0, dz))
        m.loft([(V3(0, 0), .09, .26), (V3(-.03, .5), .09, .3), (V3(-.08, 1.3), 0, 0)], "ardoise", n=6, fin="pointe", cote=tuple(u))
        # aile de lame vers l'avant, trois pointes ; croc à l'arrière
        aile = [V3(-.1, .55), V3(-.75, .85), V3(-1.25, .65), V3(-1.0, .25), V3(-1.3, -.15), V3(-.85, -.2), V3(-.95, -.7), V3(-.1, -.3)]
        m.plaque("ardoise", aile, .12, normale=n)
        for a, b in zip(aile, aile[1:]):
            tube(m, "or", [a, b], .055, n=4, cote=n)
        for p in (aile[2], aile[4], aile[6]):
            tube(m, "or", [V3(-.1, .15), p], [.08, .02], n=4, cote=n)
        m.corne("or", [V3(.05, .1), V3(.5, .25), V3(.75, -.15)], .17, n=6, plat=.5)
        m.bloc("oeil", V3(-.02, .02), (.17, .2, .2), n=6, k=1)

    with m.miroir():
        h, g, j, p = V((.55, .1, 2.55)), V((.82, -.55, 1.6)), V((.84, .4, .95)), V((.84, -.05, .28))
        for n, q in (("Hanche", h), ("Genou", g), ("Pied", p)):
            m.pivot2(n, q)
        with m.art("HancheG"):
            L(m, [((.5, .15, 2.85), .25, .3), (h.lerp(g, .35), .46, .52), (g, .29, .3)], "rouge", n=9)
            m.bloc("ardoise", g + V((0, -.2, .05)), (.3, .22, .3), n=8, k=1)
            m.corne("creme", [g + V((0, -.3, .1)), g + V((0, -.6, .25))], .12, n=5)
        with m.art("GenouG"):
            L(m, [(g, .27, .29), (j, .22, .25), (p, .2, .2)], "rouge", n=8)
            tube(m, "or", [j.lerp(p, .45), j.lerp(p, .7)], .27, n=8)
        with m.art("PiedG"):
            m.patte("rouge", (.84, -.3, 0), .74, .9, .46, griffes="creme", doigts=3, gl=.32)
    with m.art("Queue"):
        q = courbe([((0, .45, 2.6), .44, .44), ((0, 1.25, 2.05), .34, .34), ((0, 2.05, 1.35), .24, .24), ((0, 2.75, 1.1), .14, .14), ((0, 3.3, 1.35), 0, 0)], k=2)
        m.loft(q, lambda f: "brique" if f.h < -.4 else "rouge", n=9, fin="pointe")
        for y, z in ((1.0, 2.52), (1.5, 2.1), (2.0, 1.65), (2.5, 1.36)):
            m.corne("creme", [(0, y - .12, z - .14), (0, y + .08, z + .2), (0, y + .34, z + .3)], .12, n=5, plat=.6)
    m.fermer()


THEME = "feu"
COULEURS_EFFET = ((227, 168, 59), (181, 80, 58))
JEU = {"m1": "lame", "allure": "standard", "cone": {"variante": "balayage", "effet": "repousse"}, "charge": {"variante": "ruee", "effet": "saignement"}}
