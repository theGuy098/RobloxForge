"""20 · Hippocampe paladin (élite) : hippocampe en S, heaume à crête de corail, lance narval, bouclier coquille."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "hippocampe_paladin", "Flottant", 9, 7100, "elite"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "corail": {"hex": "#FF7F6A", "matiere": "ecaille"}, "clair": {"hex": "#FFB89A", "matiere": "ecaille"},
    "sarcelle": {"hex": "#1FA7A0", "matiere": "plume"}, "nacre": {"hex": "#F7E9C6", "matiere": "os"},
    "violet": {"hex": "#5B4BB7", "matiere": "tissu"}, "or": {"hex": "#E9C15A", "matiere": "metal"},
    "sombre": {"hex": "#2A1420", "matiere": "peau"}, "oeil": {"hex": "#C8402F", "matiere": "peau"},
    "ivoire": {"hex": "#FFF8E8", "matiere": "os"}, "perle": {"hex": "#EAF6FF", "matiere": "cristal"},
    "coquille": {"hex": "#F7E9C6", "matiere": "os"}, "rose": {"hex": "#FFB89A", "matiere": "os"},
}


def peau(f):
    return "clair" if f.h < -.35 else "corail"


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, 0, 4.2))
    m.pivot("Tete", (0, 0, 6.6))
    m.pivot2("Bras", (1.05, -.1, 5.55))
    with m.art("Corps"):
        # queue annelée enroulée vers l'avant
        q = courbe([((0, .1, 4.3), .72, .66), ((0, .45, 3.4), .66, .6), ((0, .55, 2.45), .55, .5), ((0, .3, 1.55), .46, .42),
                    ((0, -.25, .85), .38, .35), ((0, -.95, .6), .31, .29), ((0, -1.45, 1.0), .25, .23), ((0, -1.4, 1.6), .19, .18),
                    ((0, -.95, 1.8), .14, .13), ((0, -.65, 1.45), .09, .09)], k=2)
        L(m, q, peau, n=10, debut="rien", fin="pointe")
        for i in range(1, len(q) - 1):
            p, r = V(q[i][0]), q[i][1]
            t = (V(q[i + 1][0]) - V(q[i - 1][0])).normalized()
            u = V((1, 0, 0))
            w = t.cross(u).normalized()
            if i % 2:
                tube(m, "clair", [p + (u * math.cos(a) + w * math.sin(a)) * r * 1.04 for a in (k / 8 * math.tau for k in range(9))], r * .1, n=4)
            o = w if w.y >= 0 else -w
            if i < len(q) - 5:
                meche(m, "corail", p + o * r * .8, o + t * .5, r * 1.0, r * .35, .09, n=4)
        # poitrail en plaques nacrées, liserés or
        L(m, [((0, .05, 3.9), .7, .66), ((0, -.15, 4.6), 1.0, .85), ((0, -.25, 5.35), 1.18, .95), ((0, -.05, 5.9), .8, .66), ((0, .05, 6.2), .5, .45)], "nacre", n=12, debut="rien")
        for z, rx, ry, y in ((4.05, .74, .7, .02), (4.6, 1.02, .87, -.15), (5.2, 1.18, .97, -.23), (5.85, .86, .72, -.08)):
            tube(m, "or", [(math.cos(k / 18 * math.tau) * rx, y + math.sin(k / 18 * math.tau) * ry, z + .1 * math.sin(k / 18 * math.tau)) for k in range(19)], .08, n=5)
        for z, y in ((4.4, -1.0), (4.85, -1.14), (5.45, -1.17)):
            m.plaque("corail", [(-.5, y, z + .18), (0, y - .1, z - .12), (.5, y, z + .18), (0, y - .06, z + .1)], .07, normale=(0, 1, 0))
        m.bloc("or", (0, -1.14, 5.7), (.2, .12, .22))
        with m.miroir():
            for i, (dz, e) in enumerate(((0, 1.0), (-.28, .85))):
                revolution(m, ["or", "nacre"], [(.62 * e, -.1), (.55 * e, .2), (0, .42)], n=10, centre=(1.05, -.1, 5.75 + dz), axe=(.55, 0, .85))
        # nageoire-cape à 5 rayons
        racine = [(-.7, .7, 5.9), (-.35, .8, 5.95), (0, .85, 6.0), (.35, .8, 5.95), (.7, .7, 5.9)]
        bouts = [(-2.3, 1.9, 4.0), (-1.45, 2.5, 3.0), (0, 2.3, 3.4), (1.45, 2.7, 2.8), (2.6, 2.1, 4.3)]
        for i in range(5):
            a, b = V(racine[i]), V(bouts[i])
            mi = a.lerp(b, .5) + V((0, .25, .45))
            tube(m, "sarcelle", [a, mi, b], [.14, .09, .025], n=5)
            if i < 4:
                c, d = V(racine[i + 1]), V(bouts[i + 1])
                mj = c.lerp(d, .5) + V((0, .25, .45))
                fond = b.lerp(d, .5).lerp(mi.lerp(mj, .5), .3)
                m.plaque("violet", [a, mi, mj, c], .07, normale=(0, 1, .2))
                m.plaque("violet", [mi, b, fond, mj], .07, normale=(0, 1, .2))
                m.plaque("violet", [mj, fond, d], .07, normale=(0, 1, .2))
                tube(m, "sarcelle", [b, fond, d], .06, n=4)
    with m.art("Tete"):
        L(m, [((0, .1, 6.0), .48, .45), ((0, .15, 6.6), .5, .48), ((0, .1, 7.15), .66, .6)], peau, n=10, debut="rien", cote=(1, 0, 0))
        L(m, [((0, .55, 7.3), .45, .42), ((0, .15, 7.45), .76, .7), ((0, -.45, 7.4), .72, .6), ((0, -.85, 7.15), .42, .36)], peau, n=10)
        # museau tubulaire évasé
        L(m, [((0, -.7, 7.15), .36, .32), ((0, -1.35, 6.9), .24, .22), ((0, -1.85, 6.72), .23, .21), ((0, -2.15, 6.66), .34, .32)], peau, n=10, debut="rien", fin="plat")
        revolution(m, ["clair", "sombre"], [(.34, 0), (.24, .1), (0, .02)], n=10, centre=(0, -2.15, 6.66), axe=(0, -1, -.2))
        with m.miroir():
            m.oeil((.62, -.5, 7.45), (.8, -.6, .05), .3, .3, incl=.3)
            for i in range(3):
                meche(m, "corail", (.6, .25, 7.25 - .25 * i), (.7, .7, .15 - .25 * i), .75 - .1 * i, .22, .08)
        # heaume doré à visière relevée
        revolution(m, ["or", "or", "or"], [(.84, 0), (.82, .3), (.6, .66), (0, .84)], n=14, centre=(0, .08, 7.68))
        tube(m, "or", [(math.cos(k / 16 * math.tau) * .86, .08 + math.sin(k / 16 * math.tau) * .86, 7.72) for k in range(17)], .1, n=6)
        m.plaque("or", [(-.66, -.55, 7.8), (-.3, -.98, 7.98), (0, -1.12, 8.06), (.3, -.98, 7.98), (.66, -.55, 7.8), (0, -.68, 8.28)], .1, normale=(0, -.7, .7))
        for x in (-.28, 0, .28):
            tube(m, "sombre", [(x, -.93, 7.97), (x, -.83, 8.16)], .04, n=4)
        with m.miroir():
            m.plaque("or", [(.82, -.3, 7.75), (.78, .4, 7.75), (.66, .1, 7.0), (.7, -.3, 7.15)], .1, normale=(1, 0, 0))
            m.bloc("nacre", (.86, -.05, 7.78), (.1, .14, .14))
        # crête-nageoire sarcelle
        crete = [(0, -.55, 8.35), (0, -.25, 9.05), (0, .15, 8.75), (0, .45, 9.0), (0, .65, 8.45), (0, 1.05, 8.4), (0, .85, 7.9), (0, .4, 8.3), (0, -.1, 8.5)]
        m.plaque("sarcelle", crete, .14, normale=(1, 0, 0))
        # corail ramifié
        with m.miroir():
            tronc = [(.45, 0, 8.25), (.75, -.05, 8.75), (1.05, 0, 9.2), (1.15, -.05, 9.75)]
            tube(m, "corail", tronc, [.22, .18, .14, .08], n=7)
            for a, b, c in (((.75, -.05, 8.75), (1.3, -.15, 8.9), (1.65, -.15, 9.3)), ((1.05, 0, 9.2), (.75, -.1, 9.55), (.68, -.1, 10.0)),
                            ((1.3, -.15, 8.9), (1.7, -.15, 8.85), (1.95, -.15, 9.0))):
                tube(m, "corail", [a, b, c], [.13, .11, .06], n=6)
                m.bloc("clair", c, (.1, .1, .1))
            m.bloc("clair", (1.15, -.05, 9.75), (.11, .11, .11))
    for c, s in (("G", 1), ("D", -1)):
        with m.art("Bras" + c):
            main = V((1.55, -1.0, 4.75)) if s > 0 else V((-2.0, -.95, 4.85))
            coude = V((s * 1.75, -.2, 4.75))
            L(m, [((s * 1.0, -.1, 5.55), .34, .34), (coude, .26, .26)], "corail", n=8)
            L(m, [(coude, .32, .32), (coude.lerp(main, .5), .36, .36), (main, .25, .25)], "nacre", n=10)
            for t in (.15, .8):
                p, d = coude.lerp(main, t), (main - coude).normalized()
                revolution(m, "or", [(.36, -.09), (.43, 0), (.34, .09)], n=10, centre=p, axe=d)
            m.plaque("sarcelle", [coude, coude + V((s * .6, .5, .35)), coude + V((s * .35, .6, -.25))], .07)
            poing(m, "corail", main, (0, -.25, 1) if s < 0 else (0, 0, 1), main - coude, .34)
    with m.art("BrasD"):
        base = V((-2.0, -.95, 4.85))
        d = V((-.2, -.25, 1)).normalized()
        tube(m, "or", [base - d * 1.6, base + d * .6], .13, n=8)
        revolution(m, "or", [(0, -.35), (.24, -.1), (.1, .1)], n=8, centre=base - d * 1.6, axe=d)
        revolution(m, ["or", "or", "or"], [(.14, -.15), (.44, .05), (.34, .2), (.2, .25)], n=12, centre=base + d * .6, axe=d)
        cone = [(base + d * (.8 + i * .42), .32 - i * .038) for i in range(8)]
        for i, (p, r) in enumerate(cone[:-1]):
            revolution(m, ["nacre", "nacre"], [(r * .8, 0), (r * 1.12, .1), (cone[i + 1][1] * .85, .44)], n=9, centre=p, axe=d)
            u = d.orthogonal().normalized()
            w = d.cross(u)
            tube(m, "or", [p + (u * math.cos(a) + w * math.sin(a)) * r * 1.08 + d * (.06 + .06 * a) for a in (k * 1.2 for k in range(4))], .035, n=4)
        revolution(m, "nacre", [(.06, 0), (0, .55)], n=8, centre=cone[-1][0], axe=d)
        for k, z in enumerate((.3, .45)):
            tube(m, "corail", [base + d * z, base + d * (z + .35) + V((-.45 + k * .9, 0, 0)), base + d * (z + .75) + V((-.55 + k * 1.1, 0, 0))], [.1, .07, .03], n=5)
    with m.art("BrasG"):
        # bouclier Saint-Jacques côtelé avec perle
        c = V((1.75, -1.5, 4.55))
        n = 7
        bords = []
        for i in range(n + 1):
            a = -1.95 + i / n * 3.9
            bords.append(c + V((math.sin(a) * 1.35, .15, -.55 + (math.cos(a) + .45) * 1.25)))
        charn = c + V((0, -.05, -.95))
        for i in range(n):
            a, b = bords[i], bords[i + 1]
            mi = a.lerp(b, .5)
            h = charn.lerp(mi, .62) + V((0, -.34, 0))
            tube(m, "coquille" if i % 2 else "rose", [charn, h, mi + (mi - charn) * .06], [.1, .23, .16], n=5)
            m.plaque("coquille", [charn, a, mi + (mi - charn) * .1, b], .14, normale=(0, 1, 0))
            tube(m, "corail", [charn + V((0, -.05, 0)), a.lerp(charn, .45) + V((0, -.2, 0)), a + V((0, -.08, 0))], [.04, .06, .03], n=4)
        tube(m, "corail", bords, .09, n=5)
        boite(m, "rose", charn + V((0, 0, .02)), (.85, .3, .26))
        m.bloc("perle", c + V((0, -.62, -.25)), (.34, .3, .34), k=2)


THEME = "eau"
COULEURS_EFFET = ((31, 167, 160), (247, 233, 198))
JEU = {"m1": "lame", "allure": "glissant", "cone": {"variante": "jet", "effet": "repousse"}, "charge": {"variante": "ruee"}}
