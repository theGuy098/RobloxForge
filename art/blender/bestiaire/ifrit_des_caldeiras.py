"""Ifrit des caldeiras (fiche 113) : djinn de feu sans jambes sorti d'une vasque de lave, couronne de cornes, barbe de flammes, deux cimeterres."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "ifrit_des_caldeiras", "Flottant", 9.5, 7900, "legendaire"
ARTICULATIONS_EN_PLUS = {"Vasque": "Racine"}   # la vasque reste posée quand le djinn ondule
MATIERES = {
    "braise": {"hex": "#3A0F14", "matiere": "peau"},
    "peau": {"hex": "#9C2016", "matiere": "peau"},
    "feu": {"hex": "#FF5B14", "matiere": "lueur"},
    "or": {"hex": "#FFB52E", "matiere": "lueur"},
    "obsidienne": {"hex": "#2B2530", "matiere": "pierre"},
    "clair": {"hex": "#FFE9A8", "matiere": "lueur"},
}


def chaine(m, pts, l=.2, role="obsidienne"):
    """Chaîne courte plaquée : maillons alternés le long des points."""
    pts = [V(p) for p in pts]
    ks = []
    for a, b in zip(pts, pts[1:]):
        n = max(1, int((b - a).length / (l * 1.5) + .5))
        ks += [(a.lerp(b, k / n), (b - a).normalized()) for k in range(n)]
    for i, (p, d) in enumerate(ks):
        boite(m, role, p + d * l * .7, (l * (1.25 if i % 2 else .6), l * (.6 if i % 2 else 1.25), l * 1.8), haut=d, biseau=.25)


def flamme(m, role, pts, r, plat=.6):
    m.loft([(p, a, a * plat) for p, a in zip(pts, r)], role, n=6, debut="rien", fin="pointe", cote=(1, 0, 0))


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Corps", (0, 0, 4.2)), ("Tete", (0, -.15, 6.65))):
        m.pivot(n, p)
    m.pivot("Vasque", (0, 0, .2))
    m.pivot2("Bras", (1.5, -.05, 5.9))
    # vasque de roche volcanique pleine de lave
    with m.art("Vasque"):
        revolution(m, ["obsidienne", "obsidienne", "braise", "obsidienne", "obsidienne", "or"],
                   [(0, 0), (1.15, 0), (1.75, .5), (1.95, 1.1), (1.62, 1.2), (1.45, .92), (0, .98)], n=14)
        for k in range(10):
            a = (k + .5) / 10 * math.tau
            c, s = math.cos(a), math.sin(a)
            m.bloc("obsidienne", (1.78 * s, -1.78 * c, 1.05 + .1 * (k % 2)), (.34, .34, .32), n=6, bruit=.14)
            boite(m, "feu", (1.64 * s, -1.64 * c, .55), (.09, .12, .5), haut=(s * .7, -c * .7, 1), avant=(s, -c, 0))
        for x, y in ((.8, -.7), (-.9, -.3), (.3, .9)):
            m.bloc("feu", (x, y, 1.0), (.28, .28, .16), n=7)
    # queue de flammes en spirale, puis torse en V
    with m.art("Corps"):
        L(m, [((.0, 0, .95), .85, .8), ((.35, .1, 1.7), .55, .55), ((-.3, .15, 2.5), .48, .48), ((.1, -.05, 3.2), .62, .55), ((0, 0, 3.9), .78, .62)],
          lambda f: "feu" if f.t < .7 else "peau", n=10, debut="rien", fin="rien")
        for k in range(12):
            t = k / 12
            a = t * math.tau * 2.2
            z = 1.15 + t * 2.5
            r = 1.15 - .45 * t
            b = V((r * math.cos(a), r * math.sin(a), z))
            d = V((-math.sin(a), math.cos(a), .9)).normalized()
            flamme(m, "or" if k % 3 == 0 else "feu", [b - d * .45 - V((b.x, b.y, 0)) * .3, b, b + d * .55, b + d * 1.0 + V((0, 0, .25))], [.12, .26, .15, 0])
        # ceinture d'obsidienne
        L(m, [((0, 0, 3.55), .82, .66), ((0, 0, 4.05), .9, .7)], "obsidienne", n=10, debut="plat", fin="plat")
        boite(m, "or", (0, -.72, 3.8), (.42, .14, .42), haut=(1, 0, 1), biseau=.2)
        for k in (-1, 0, 1):
            boite(m, "braise" if k else "peau", (k * .52, -.62, 3.3), (.42, .14, .75), haut=(k * .25, 0, 1), biseau=.2)
            m.bloc("clair", (k * .52, -.71, 3.2), (.09, .05, .12), n=4)
        # torse musclé : abdos, pectoraux, trapèzes
        L(m, [((0, 0, 3.95), .76, .58), ((0, 0, 4.6), .86, .64), ((0, -.05, 5.4), 1.45, .85), ((0, 0, 6.0), 1.55, .8), ((0, .05, 6.45), .8, .55), ((0, 0, 6.7), .4, .4)],
          "peau", n=12, debut="rien", exposant=.85)
        with m.miroir():
            L(m, [((.12, -.82, 5.65), .15, .36), ((.65, -.86, 5.6), .36, .46), ((1.18, -.55, 5.8), .2, .3)], "peau", n=8, cote=(0, 1, 0))
            for z, l in ((4.95, .34), (4.55, .31), (4.18, .28)):
                m.bloc("peau", (.25, -.62, z), (l * .8, .17, .19), n=8)
            tube(m, "feu", [(.7, -1.12, 5.22), (.3, -1.02, 5.12), (.04, -.93, 5.3)], .045, n=4)
        tube(m, "feu", [(0, -.9, 5.2), (0, -.8, 4.7), (0, -.73, 4.05)], .045, n=4)
        # chaînes croisées, devant et derrière
        for s in (-1, 1):
            chaine(m, [(s * 1.15, -.55, 6.45), (s * .6, -1.14, 5.95), (0, -1.08, 5.35), (-s * .55, -.82, 4.6), (-s * .75, -.66, 4.1)], .17)
            chaine(m, [(s * 1.15, .55, 6.4), (s * .5, .92, 5.6), (0, .9, 5.1), (-s * .7, .72, 4.2)], .17)
        boite(m, "obsidienne", (0, -1.17, 5.35), (.5, .18, .5), haut=(1, 0, 1), biseau=.2)
        boite(m, "clair", (0, -1.28, 5.35), (.22, .08, .22), haut=(1, 0, 1), biseau=.2)
        for x, z, h in ((.6, 6.0, 1.0), (-.6, 6.0, 1.0), (0, 5.4, 1.2)):
            flamme(m, "feu", [(x, .6, z - .5), (x, 1.05, z), (x * 1.3, 1.3, z + h * .6), (x * 1.5, 1.25, z + h)], [.15, .3, .18, 0])
    # tête : mâchoire forte, sourcils en V, yeux de braise, gueule grondante
    with m.art("Tete"):
        tube(m, "peau", [(0, 0, 6.5), (0, -.15, 6.95)], .42, n=8)
        L(m, [((0, -.2, 6.8), .55, .45), ((0, -.25, 7.15), .8, .66), ((0, -.2, 7.65), .78, .7), ((0, -.1, 8.1), .62, .55), ((0, -.1, 8.3), .3, .3)], "peau", n=10, exposant=.75)
        boite(m, "peau", (0, -.99, 7.45), (.3, .24, .34), biseau=.3)
        face(m, "obsidienne", [(-.48, -.93, 7.22), (.48, -.93, 7.22), (.34, -.95, 6.88), (-.34, -.95, 6.88)], (0, -1, 0))
        face(m, "clair", [(-.34, -.965, 7.08), (.34, -.965, 7.08), (.24, -.965, 6.99), (-.24, -.965, 6.99)], (0, -1, 0))
        with m.miroir():
            m.crocs("clair", [(.36, -.99, 7.22)], (0, -.1, -1), .22, .08)
            m.crocs("clair", [(.26, -.99, 6.9)], (.05, -.1, 1), .24, .08)
            face(m, "obsidienne", [(.1, -.93, 7.54), (.68, -.86, 7.66), (.7, -.85, 8.02), (.1, -.95, 7.77)], (0, -1, 0))
            face(m, "clair", [(.17, -.975, 7.6), (.52, -.945, 7.63), (.63, -.91, 7.93), (.19, -.985, 7.72)], (0, -1, 0))
            face(m, "feu", [(.3, -1.0, 7.62), (.4, -.99, 7.63), (.4, -.99, 7.77), (.3, -1.0, 7.74)], (0, -1, 0))
            tube(m, "braise", [(.04, -1.04, 7.72), (.38, -1.02, 7.9), (.82, -.83, 8.12)], [.11, .13, .05], n=5, cote=(0, 1, 0))
            meche(m, "peau", (.76, -.1, 7.5), (1, .2, .35), .65, .22, .1)
            revolution(m, "or", [(.13, -.05), (.19, 0), (.13, .05)], n=8, axe=(0, 1, 0), centre=(.88, -.1, 7.1))
            # couronne de quatre cornes
            tube(m, "obsidienne", [(.38, -.45, 8.05), (.6, -.55, 8.6), (.65, -.5, 9.1), (.5, -.4, 9.55)], [.23, .18, .11, 0], n=6, fin="pointe")
            tube(m, "obsidienne", [(.65, -.1, 7.95), (1.2, -.1, 8.25), (1.5, -.15, 8.8), (1.4, -.2, 9.3)], [.25, .2, .12, 0], n=6, fin="pointe", cote=(0, 1, 0))
            revolution(m, "or", [(.2, -.05), (.23, 0), (.2, .05)], n=8, axe=(.25, -.1, 1), centre=(.55, -.53, 8.45))
            revolution(m, "or", [(.21, -.05), (.24, 0), (.21, .05)], n=8, axe=(1, 0, .6), centre=(1.15, -.1, 8.22))
        boite(m, "or", (0, -.88, 8.15), (.22, .12, .28), haut=(0, -.2, 1), biseau=.3)
        flamme(m, "feu", [(0, .1, 8.0), (0, .25, 8.55), (0, .5, 8.95), (0, .75, 9.1)], [.3, .34, .18, 0])
        # barbe : trois flammes, et moustache
        flamme(m, "or", [(0, -.82, 6.9), (0, -1.12, 6.5), (0, -1.28, 6.05), (0, -1.3, 5.7)], [.24, .36, .2, 0], .5)
        flamme(m, "clair", [(0, -.99, 6.82), (0, -1.3, 6.5), (0, -1.45, 6.15)], [.13, .2, 0], .5)
        with m.miroir():
            flamme(m, "feu", [(.34, -.78, 6.95), (.56, -.98, 6.6), (.72, -1.05, 6.25), (.92, -1.0, 6.0)], [.2, .27, .15, 0], .5)
            flamme(m, "or", [(.14, -1.04, 7.27), (.52, -1.06, 7.18), (.86, -.95, 7.28)], [.09, .1, 0])
    # bras écartés en V, bracelets, poings sur les cimeterres
    for c, s in (("G", 1), ("D", -1)):
        with m.art("Bras" + c):
            e, k, p = V((s * 1.5, -.02, 5.95)), V((s * 2.4, -.05, 5.05)), V((s * 2.75, -.75, 4.75))
            m.bloc("peau", e + V((s * .15, 0, .05)), (.58, .58, .55), n=9, bruit=.03)
            m.bloc("obsidienne", e + V((s * .28, 0, .42)), (.52, .56, .24), n=8, axe=(s * .5, 0, 1))
            for d in (-.22, .22):
                m.corne("or", [e + V((s * .35, d, .6)), e + V((s * .65, d * 1.4, 1.05))], .11)
            L(m, [(e, .42, .42), (e.lerp(k, .5), .48, .48), (k, .32, .32)], "peau", n=9)
            L(m, [(k, .33, .33), (k.lerp(p, .35), .45, .45), (p, .3, .3)], "peau", n=9)
            for t, r, role in ((.55, .46, "obsidienne"), (.8, .42, "or")):
                L(m, [(k.lerp(p, t - .1), r, r), (k.lerp(p, t + .08), r * .95, r * .95)], role, n=9, debut="plat", fin="plat")
            axe = V((s * .28, -.3, 1)).normalized()
            h = p + V((s * .1, -.25, -.02))
            poing(m, "braise", h, axe, h - k, .4)
            tube(m, "obsidienne", [h - axe * .65, h + axe * .5], .14, n=7)
            m.bloc("or", h - axe * .75, (.2, .2, .2), n=6)
            boite(m, "or", h + axe * .55, (.3, .8, .2), haut=axe, biseau=.25)
            # lame large et courbe dans un plan vu de face : dos d'obsidienne, tranchant d'or
            u = axe.cross(V((0, 1, 0))).normalized() * (1 if s > 0 else -1)
            if u.x * s < 0:
                u = -u
            P = lambda a, b: h + axe * a + u * b
            dos = [P(.6, -.16), P(1.6, -.18), P(2.6, -.02), P(3.35, .3), P(3.95, .85)]
            fil = [P(.6, .2), P(1.6, .36), P(2.5, .72), P(3.05, 1.08), P(3.95, .85)]
            for i in range(4):
                mid0, mid1 = dos[i].lerp(fil[i], .55), dos[i + 1].lerp(fil[i + 1], .55)
                if i == 3:
                    mid1 = fil[4]
                for role, q, b in (("obsidienne", [dos[i], dos[i + 1], mid1, mid0], .09), ("or", [mid0, mid1, fil[i + 1], fil[i]], .05)):
                    for sy in (-1, 1):
                        face(m, role, [x + V((0, sy * b, 0)) for x in q], (0, sy, 0))
                for a, b2, ep, vers in ((dos[i], dos[i + 1], .09, -u), (fil[i], fil[i + 1], .05, u)):
                    face(m, "clair" if vers == u else "obsidienne", [a + V((0, ep, 0)), b2 + V((0, ep, 0)), b2 - V((0, ep, 0)), a - V((0, ep, 0))], vers)
            tube(m, "feu", [P(.9, .0), P(1.9, .08), P(2.8, .3), P(3.4, .62)], [.06, .1, .09, .04], n=4)


THEME = "feu"
JEU = {"m1": "lame", "allure": "glissant", "cone": {"variante": "tourbillon", "effet": "brulure"}, "charge": {"variante": "ruee"}}
