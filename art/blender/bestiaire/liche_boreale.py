"""Liche boréale (fiche 106, élite) : squelette mage flottant, couronne d'aiguilles de glace, robe effilée sans pieds, voiles d'aurore en cape."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "liche_boreale", "Flottant", 7.5, 7100, "elite"
ARTICULATIONS_EN_PLUS = {"Machoire": "Tete", "Grimoire": "Corps", "Voiles": "Corps"}
MATIERES = {
    "nuit": {"hex": "#1B2440", "matiere": "tissu"},
    "bleu": {"hex": "#35507A", "matiere": "tissu"},
    "os": {"hex": "#D9E2EA", "matiere": "os"},
    "os_ombre": {"hex": "#A9B6C6", "matiere": "os"},
    "vert": {"hex": "#57E39B", "matiere": "lueur"},
    "violet": {"hex": "#B46CFF", "matiere": "lueur"},
    "or": {"hex": "#C9A45A", "matiere": "metal"},
    "glace": {"hex": "#9FCBEA", "matiere": "cristal"},
    "vide": {"hex": "#0A0E1C", "matiere": "cuir"},
    "page": {"hex": "#D9E2EA", "matiere": "tissu"},
}
Z = V((0, 0, 1))


def cristal(m, role, base, direction, L, r, n=5):
    b, d = V(base), V(direction).normalized()
    m.loft([(b - d * L * .12, r * .8, r * .8), (b + d * L * .4, r, r), (b + d * L, 0, 0)], role, n=n, debut="rien", fin="pointe", cote=d.orthogonal().normalized())


def anneau(m, role, z, rx, ry, r, y=0.0, n=12):
    tube(m, role, [(math.sin(t / n * math.tau) * rx, y - math.cos(t / n * math.tau) * ry, z) for t in range(n + 1)], r, n=4, cote=(0, 0, 1), debut="rien", fin="rien")


def panneau(m, role, pts, bord=None, r=.035):
    """Pan d'étoffe épais."""
    m.plaque(role, pts, .07)
    if bord:
        tube(m, bord, pts, r, n=3)


def robe(m):
    with m.art("Corps"):
        # corps de la robe : pointe effilée, à pans dentelés
        L(m, [((0, .25, .9), .04, .04), ((0, .18, 1.7), .42, .34), ((0, .06, 2.7), .72, .55), ((0, 0, 3.35), .55, .44)], "nuit", n=10, debut="pointe", fin="plat")
        N = 12
        for rang, (z0, z1, r0, r1, role) in enumerate(((3.3, 1.05, .6, 1.12, "bleu"), (3.4, 2.05, .66, 1.0, "nuit"))):
            for k in range(N):
                a0, a1 = (k - .1 + .5 * rang) / N * math.tau, (k + 1.1 + .5 * rang) / N * math.tau
                am = (a0 + a1) / 2
                if rang == 0 and abs(math.sin(am / 2)) < .2:
                    continue
                Q = lambda a, z, r: V((math.sin(a) * r, -math.cos(a) * r * .8, z))
                bout = z1 + (.0 if k % 2 else .5)
                pts = [Q(a0, z0, r0), Q(a1, z0, r0), Q(a1, z1 + .9, r1 * .9), Q(am, bout, r1 * (1.05 if k % 2 else .9)), Q(a0, z1 + .9, r1 * .9)]
                vers = V((math.sin(am), -math.cos(am), 0))
                m.plaque(role, pts, .06)
                tube(m, "or" if rang else "vide", pts[2:5], .035, n=3)
        # étole centrale bleue à liseré d'or et losanges verts
        panneau(m, "bleu", [(-.27, -.56, 3.3), (.27, -.56, 3.3), (.34, -.98, 1.75), (0, -1.02, 1.15), (-.34, -.98, 1.75)], "or", .045)
        for z, y in ((2.75, -.74), (2.1, -.93)):
            m.plaque("vert", [(0, y, z + .22), (.13, y - .02, z), (0, y, z - .22), (-.13, y - .02, z)], .06)
        anneau(m, "or", 3.33, .62, .5, .09, y=0)
        m.bloc("violet", (0, -.55, 3.33), (.14, .09, .14), n=6)
        # signes gravés (inventés : un point et des crochets) sur les pans, et perles d'or à l'ourlet
        for k in range(12):
            a = (k + .5) / 12 * math.tau
            o = V((math.sin(a), -math.cos(a) * .8, 0))
            c = o * 1.0 + V((0, 0, 2.3))
            t = V((math.cos(a), math.sin(a) * .8, 0)).normalized()
            if math.cos(a) < .8:
                tube(m, "vert", [c - t * .12 + Z * .12, c + Z * .2, c + t * .12 + Z * .12], .028, n=4)
                m.bloc("vert", c + Z * .02, (.045, .045, .045), n=4)
                tube(m, "vert", [c - Z * .1, c - Z * .24 + t * .08], .026, n=4)
            m.bloc("or", o * (1.02 if k % 2 else 1.12) + V((0, 0, 1.55 if k % 2 else 1.05)), (.08, .08, .11), n=5)
        # lambeaux qui flottent à la pointe
        for x, y, L_ in ((-.35, .2, .9), (.3, .35, 1.0), (0, .0, .7)):
            meche(m, "bleu", (x, y, 1.6), (x * .5, y, -1), L_, .18, .05, n=4)


def cage(m):
    with m.art("Corps"):
        tube(m, "os_ombre", [(0, .12, 3.3), (0, .22, 3.9), (0, .2, 4.5), (0, .05, 5.05)], .13, n=6)
        # côtes ouvertes devant, sur un fond sombre
        L(m, [((0, .12, 3.5), .34, .24), ((0, .1, 4.1), .55, .36), ((0, .1, 4.65), .42, .3)], "vide", n=8)
        with m.miroir():
            for z, w, y in ((4.62, .66, .5), (4.3, .7, .54), (3.98, .64, .5), (3.68, .52, .44)):
                tube(m, "os", [(.06, -y, z - .1), (w * .62, -y * .92, z), (w, -.1, z + .1), (w * .6, .3, z + .16), (.05, .3, z + .1)], [.085, .085, .075, .06, .05], n=6)
            tube(m, "os", [(.05, -.45, 4.85), (.55, -.3, 4.92), (.95, 0, 4.85)], .11, n=5)
        tube(m, "os", [(0, -.53, 3.75), (0, -.56, 4.75)], .08, n=5)
        for i in range(6):
            z = 3.4 + i * .3
            m.bloc("os_ombre", (0, .26, z), (.19, .14, .11), n=5)
            cristal(m, "glace", (0, .34, z), (0, 1, .4), .28, .07, n=4)
        boite(m, "or", (0, -.6, 4.2), (.42, .14, .5), biseau=.3)
        m.plaque("violet", [(0, -.72, 4.44), (.15, -.72, 4.2), (0, -.72, 3.96), (-.15, -.72, 4.2)], .09)
        # haut col dressé et épaules de tissu à épaulettes d'or
        for k in range(9):
            a = math.pi * (.3 + k / 8 * 1.4)
            b = V((math.sin(a) * .55, -math.cos(a) * .45, 4.8))
            o = V((math.sin(a) * .55, -math.cos(a) * .55, 1))
            meche(m, "bleu" if k % 2 else "nuit", b, o, 1.05 + .35 * (abs(k - 4) == 2), .22, .06, cote=(math.cos(a), math.sin(a), 0), n=4)
        with m.miroir():
            L(m, [((.4, .05, 4.85), .34, .24), ((.95, .02, 4.82), .45, .3), ((1.35, 0, 4.55), .2, .14)], "nuit", n=8, cote=(0, 1, 0))
            tube(m, "or", [(.55, -.38, 4.95), (1.05, -.46, 4.86), (1.42, -.1, 4.56)], .07, n=4)
            for x, z, dx, h in ((.95, 5.05, .3, .65), (1.22, 4.88, .75, .5), (.68, 5.05, .05, .42)):
                cristal(m, "glace", (x, .03, z), (dx, 0, 1), h, .14)


def crane(m):
    with m.art("Tete"):
        L(m, courbe([((0, .08, 5.35), .32, .3), ((0, .02, 5.72), .66, .62), ((0, 0, 6.15), .7, .62), ((0, .04, 6.48), .5, .46), ((0, .05, 6.65), .15, .15)], k=2), "os", n=12, cote=(1, 0, 0))
        # maxillaire et pommettes
        L(m, [((0, -.3, 5.55), .4, .3), ((0, -.42, 5.28), .28, .2)], "os", n=8, debut="rond", fin="plat")
        with m.miroir():
            m.bloc("os", (.45, -.38, 5.62), (.19, .22, .14), n=6)
            # orbites profondes, braise verte, arcade froncée
            m.plaque("vide", [(.08, -.63, 5.98), (.2, -.66, 5.74), (.45, -.62, 5.73), (.58, -.52, 5.95), (.52, -.57, 6.14), (.2, -.66, 6.06)], .12)
            m.plaque("vert", [(.17, -.74, 5.91), (.3, -.75, 5.81), (.48, -.69, 5.97), (.46, -.71, 6.03)], .06)
            tube(m, "os_ombre", [(.03, -.71, 6.03), (.3, -.74, 6.16), (.64, -.48, 6.27)], [.07, .1, .05], n=4)
        m.plaque("vide", [(0, -.72, 5.75), (.1, -.69, 5.52), (0, -.68, 5.56), (-.1, -.69, 5.52)], .08)
        m.plaque("vide", [(-.3, -.6, 5.3), (.3, -.6, 5.3), (.26, -.5, 5.05), (-.26, -.5, 5.05)], .08)
        for x in (-.21, -.07, .07, .21):
            m.crocs("os", [(x, -.66, 5.34)], (0, 0, -1), .17, .065)
        # couronne : bandeau et sept aiguilles de glace
        revolution(m, "or", [(.68, 0), (.76, .03), (.75, .22), (.66, .24), (.52, .24), (.52, 0), (.68, 0)], n=14, centre=(0, .02, 6.28))
        for a, h in ((0, 1.15), (-.75, .9), (.75, .9), (-1.55, .75), (1.55, .75), (-2.6, .65), (2.6, .65)):
            o = V((math.sin(a), -math.cos(a), 0))
            cristal(m, "glace", o * .69 + V((0, .02, 6.45)), o * .24 + Z, h, .14)
            cristal(m, "bleu", o * .73 + V((0, .02, 6.4)), o * .5 + Z, .4, .08, n=4)
        m.plaque("violet", [(0, -.82, 6.56), (.11, -.8, 6.38), (0, -.8, 6.22), (-.11, -.8, 6.38)], .07)
    with m.art("Machoire"):
        tube(m, "os", [(.4, -.05, 5.42), (.34, -.3, 5.02), (.15, -.55, 4.92), (0, -.6, 4.9), (-.15, -.55, 4.92), (-.34, -.3, 5.02), (-.4, -.05, 5.42)], [.07, .09, .1, .11, .1, .09, .07], n=7, cote=(0, 0, 1))
        for x in (-.15, -.05, .05, .15):
            m.crocs("os", [(x, -.6, 4.96)], (0, 0, 1), .13, .055)


def bras_osseux(m):
    for c, s in (("G", 1), ("D", -1)):
        e = V((1.0 * s, 0, 4.7))
        k = V((1.55 * s, -.05, 3.9))
        p = V((1.72 * s, -.55, 4.0)) if s < 0 else V((1.62 * s, -.65, 4.15))
        m.pivot("Bras" + c, e)
        with m.art("Bras" + c):
            tube(m, "os", [e, e.lerp(k, .5), k], [.13, .09, .13], n=6)
            tube(m, "os_ombre", [k, p], [.1, .085], n=6)
            m.bloc("os", k, (.17, .17, .17), n=5)
            for q in (.72, .9):
                a0 = k.lerp(p, q)
                m.loft([(a0 - (p - k).normalized() * .05, .15, .15), (a0 + (p - k).normalized() * .05, .15, .15)], "or", n=8, debut="plat", fin="plat")
            # manche large et évasée, liseré d'or
            d = (k - e).normalized()
            m.loft([(e - d * .15, .28, .28), (e.lerp(k, .55), .3, .3), (k + d * .1, .44, .44)], "nuit", n=8, debut="rond", fin="rien")
            f = (p - k).normalized()
            m.loft([(k - f * .12, .34, .34), (k.lerp(p, .45), .4, .4)], "bleu", n=8, debut="rond", fin="rien")
            q = k.lerp(p, .45)
            m.loft([(q - f * .06, .42, .42), (q + f * .06, .44, .44)], "or", n=8, debut="rien", fin="rien")
            for dx, dy in ((0, 0), (.25, .15), (-.2, .2)):
                meche(m, "nuit", k + V((dx * s, dy, -.15)), (dx * s, dy, -1), .85, .16, .05, n=4)
            if s < 0:
                poing(m, "os", p + V((-.04, -.14, 0)), (0, 0, 1), (.1, -1, 0), .27)
            else:
                main_ouverte(m, "os", p, (.2, -.75, .55), (.3, .5, .75), .24, ecart=1.2, plie=.5, longueur=1.15)
                m.bloc("violet", p + V((.05, -.35, .75)), (.19, .19, .19), n=7)
                for t in range(3):
                    a = t / 3 * math.tau
                    cristal(m, "vert", p + V((.05 + math.cos(a) * .3, -.35, .75 + math.sin(a) * .3)), (math.cos(a), 0, math.sin(a)), .2, .05, n=4)
        if s < 0:
            # bâton à croissant de cristal
            with m.art("Bras" + c):
                x, y = p.x - .04, p.y - .14
                tube(m, "bleu", [(x, y + .05, 1.3), (x, y, 4.0), (x, y, 6.0)], .11, n=6)
                for z in (1.5, 3.55, 4.5, 5.75):
                    tube(m, "or", [(x, y, z - .08), (x, y, z + .08)], .16, n=6)
                cristal(m, "vert", (x, y + .05, 1.4), (0, 0, -1), .55, .14)
                pts = [(x + math.sin(a) * .62, y, 6.65 - math.cos(a) * .62) for a in (-2.6, -2.0, -1.3, -.6, 0, .6, 1.3, 2.0, 2.6)]
                tube(m, "or", pts, [.02, .09, .13, .16, .18, .16, .13, .09, .02], n=5, cote=(0, 1, 0))
                cristal(m, "vert", (x, y, 6.3), (0, 0, 1), .85, .22, n=6)


def grimoire(m):
    c = V((1.95, -1.05, 3.0))
    m.pivot("Grimoire", c)
    with m.art("Grimoire"):
        h, av = (.12, -.1, 1), (.25, -1, .1)
        boite(m, "page", c, (.78, .24, 1.0), haut=h, avant=av, biseau=.08)
        a = V(av).normalized()
        for s in (1, -1):
            boite(m, "bleu" if s > 0 else "nuit", c + a * s * .17, (.9, .1, 1.14), haut=h, avant=av, biseau=.2)
        boite(m, "nuit", c + V((.42, .1, 0)), (.14, .44, 1.14), haut=h, avant=av)
        for dx, dz in ((-.34, .46), (.34, .46), (-.34, -.46), (.34, -.46)):
            m.bloc("or", c + a * .23 + V((dx, 0, dz)), (.11, .06, .11), n=4)
        m.plaque("vert", [c + a * .25 + V(q) for q in ((0, 0, .26), (.16, 0, 0), (0, 0, -.26), (-.16, 0, 0))], .06)
        boite(m, "or", c + a * .2 + V((-.42, 0, 0)), (.22, .14, .2), haut=h, avant=av)


def voiles(m):
    """Cinq rubans d'aurore en arc derrière le dos, qui ondulent."""
    m.pivot("Voiles", (0, .5, 4.7))
    with m.art("Voiles"):
        for i, (tx, tz, bas, l, role) in enumerate(((-3.0, 5.6, 2.3, .42, "violet"), (-2.3, 3.6, .9, .46, "vert"), (0, 2.2, .35, .55, "violet"), (2.3, 3.6, .9, .46, "vert"), (3.0, 5.6, 2.3, .42, "violet"))):
            P = [V((tx * .08, .5, 4.75)), V((tx * .45, .85, 5.2 if abs(tx) > 2.5 else 4.6)), V((tx * .78, 1.05, (tz + 4.6) / 2)), V((tx, .95, tz - .9)), V((tx * .92, 1.15, (tz + bas) / 2 - .8)), V((tx * 1.12, 1.0, bas))]
            pts = courbe([(p, 1, 1) for p in P], 2)
            n = len(pts)
            bords = []
            for j, q in enumerate(pts):
                p = q[0]
                t = (pts[min(j + 1, n - 1)][0] - pts[max(j - 1, 0)][0]).normalized()
                lat = V((-t.z, 0, t.x))
                lat = lat.normalized() if lat.length > .05 else V((1, 0, 0))
                w = l * math.sin(math.pi * (.12 + .86 * j / (n - 1))) * (1 + .18 * math.sin(j * 1.7 + i))
                o = V((0, math.sin(j * .9 + i) * .16, 0))
                bords.append((p - lat * w + o, p + o, p + lat * w + o))
            autre = "vert" if role == "violet" else "violet"
            # ruban fermé, en deux lisières de couleurs différentes
            for k, r in ((0, role), (1, autre)):
                sec = [((q[k] + q[k + 1]) / 2, max((q[k + 1] - q[k]).length / 2, .02), .035) for q in bords]
                d = sec[-1][0] - sec[0][0]
                m.loft(sec, r, n=4, debut="plat", fin="plat", cote=V((-d.z, 0, d.x)).normalized(), phase=.5)


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Corps", (0, 0, 3.4)), ("Tete", (0, .05, 5.15)), ("Machoire", (0, -.05, 5.4))):
        m.pivot(n, p)
    robe(m)
    cage(m)
    crane(m)
    bras_osseux(m)
    grimoire(m)
    voiles(m)
    m.fermer()


THEME = "astral"
COULEURS_EFFET = ((87, 227, 155), (180, 108, 255))
JEU = {"m1": "crachat", "allure": "glissant", "cone": {"variante": "rayon", "effet": "gel"}, "charge": {"variante": "plongeon", "effet": "gel"}}
