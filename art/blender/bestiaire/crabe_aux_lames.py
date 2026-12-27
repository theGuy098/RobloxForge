"""Kanidono (fiche 15) : crabe samouraï, menpo rouge grimaçant, kabuto au croissant doré, deux katanas, bannière à la vague."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "crabe_aux_lames", "Crustace", 7, 7800, "boss"
ARTICULATIONS_EN_PLUS = {"Banniere": "Corps"}
MATIERES = {
    "laque": {"hex": "#B3202A", "matiere": "cuir"},
    "laque_o": {"hex": "#80161F", "matiere": "cuir"},
    "nuit": {"hex": "#1B1B24", "matiere": "metal"},
    "fer": {"hex": "#3A3844", "matiere": "metal"},
    "or": {"hex": "#E5B84B", "matiere": "metal"},
    "creme": {"hex": "#F2E6D0", "matiere": "tissu"},
    "lame": {"hex": "#F6EFE0", "matiere": "metal"},
    "jade": {"hex": "#2E7D6B", "matiere": "tissu"},
    "orange": {"hex": "#E86A3A", "matiere": "peau"},
    "corde": {"hex": "#B98E55", "matiere": "tissu"},
    "oeil": {"hex": "#FFD23F", "matiere": "lueur"},
    "ivoire": {"hex": "#FBF3DC", "matiere": "os"},
}


def plaques(m, centre, rx, ry, z, h, a0, a1, n, role, ev=.14):
    """Un rang de lamelles lacées autour du buste."""
    c = V(centre)
    for k in range(n):
        u, v = a0 + (a1 - a0) * (k + .04) / n, a0 + (a1 - a0) * (k + .96) / n

        def P(a, dz, e):
            return c + V((math.cos(a) * (rx + e), math.sin(a) * (ry + e), z + dz))
        q = [P(u, h, 0), P(v, h, 0), P(v, 0, ev), P(u, 0, ev)]
        mil = (u + v) / 2
        sortie = V((math.cos(mil), math.sin(mil), .2))
        face(m, role, q, sortie)
        face(m, "laque_o", [x - sortie * .04 for x in q], -sortie)
        face(m, "laque_o", [P(u, h, -.1), P(u, h, 0), P(u, 0, ev), P(u, 0, ev - .1)], V((math.sin(u), -math.cos(u), 0)))
        face(m, "laque_o", [P(v, h, -.1), P(v, h, 0), P(v, 0, ev), P(v, 0, ev - .1)], V((-math.sin(v), math.cos(v), 0)))
        face(m, "or", [P(u, 0, ev + .04), P(v, 0, ev + .04), P(v, .11, ev * .85 + .04), P(u, .11, ev * .85 + .04)], sortie)
        for a in (mil - .06, mil + .06):
            face(m, "nuit", [P(a - .025, h * .25, ev * .8 + .04), P(a + .025, h * .25, ev * .8 + .04), P(a + .025, h * .85, .05), P(a - .025, h * .85, .05)], sortie)


def M(x, y, z):
    """Le menpo, agrandi d'un bloc autour de son centre et avancé hors du casque."""
    return (x * 1.18, -1.75 + (y + 1.75) * 1.1 - .3, 3.25 + (z - 3.25) * 1.15)


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, .2, 2.0))
    m.pivot("Tete", (0, -1.0, 3.4))
    with m.art("Corps"):
        L(m, [((0, .2, 1.55), 1.0, .85), ((0, .2, 1.95), 1.75, 1.35), ((0, .2, 2.3), 1.55, 1.2)], "fer", n=12, haut=(0, 1, 0), debut="plat", fin="plat")
        L(m, [((0, .2, 2.2), 1.7, 1.3), ((0, .2, 3.0), 1.95, 1.5), ((0, .2, 3.8), 1.9, 1.45), ((0, .2, 4.2), 1.85, 1.4)], "laque", n=14, haut=(0, 1, 0), debut="plat", fin="plat")
        for i, (z, rx, ry) in enumerate(((2.2, 1.85, 1.43), (2.68, 1.96, 1.52), (3.16, 2.02, 1.56), (3.64, 1.93, 1.47))):
            plaques(m, (0, .2, 0), rx, ry, z, .58, 0, math.tau, 12, "laque")
        # ceinture de corde nouée
        tube(m, "corde", [(math.cos(k / 20 * math.tau) * 1.93, .2 + math.sin(k / 20 * math.tau) * 1.5, 2.2) for k in range(21)], .14, n=6)
        m.bloc("corde", (0, -1.45, 2.18), (.27, .2, .22), n=7)
        for x in (-.3, .3):
            tube(m, "corde", [(x * .4, -1.5, 2.15), (x, -1.62, 1.75), (x * 1.3, -1.62, 1.45)], [.11, .09, .13])
        # sode : grandes épaulières à trois rangs
        with m.miroir():
            for i in range(3):
                x, z = 2.0 + i * .34, 4.35 - i * .48
                m.plaque("laque", [(x, -.85 - i * .05, z), (x, 1.05 + i * .05, z), (x + .5, 1.12 + i * .05, z - .55), (x + .5, -.92 - i * .05, z - .55)], .2)
                tube(m, "or", [(x + .52, -.92 - i * .05, z - .55), (x + .52, 1.12 + i * .05, z - .55)], .09, n=5)
                for y in (-.55, -.15, .3, .75):
                    tube(m, "nuit", [(x + .17, y, z - .08), (x + .4, y, z - .34)], .06, n=4)
            tube(m, "or", [(2.0, -.9, 4.42), (2.0, 1.1, 4.42)], .13, n=6)
    with m.art("Banniere"):
        m.pivot("Banniere", (-1.80, 1.6, 3.6))
        tube(m, "corde", [(-1.80, 1.75, 2.9), (-1.80, 1.95, 8.1)], .09, n=6, debut="plat", fin="rond")
        m.bloc("or", (-1.80, 1.95, 8.18), (.15, .15, .15), n=6)
        tube(m, "corde", [(-1.80, 1.93, 7.8), (-3.45, 1.93, 7.8)], .07, n=5)
        boite(m, "creme", (-2.65, 1.93, 6.3), (1.5, .1, 2.9))
        for y in (1.85, 2.01):
            s = V((0, -1 if y < 1.93 else 1, 0))
            for x0, z0, x1, z1, x2, z2, x3, z3 in ((-2.28, 4.9, -.82, 4.9, -.82, 5.35, -2.28, 5.35), (-2.28, 5.35, -1.35, 5.4, -1.55, 6.0, -2.15, 6.05),
                                                    (-2.15, 6.05, -1.55, 6.0, -1.1, 6.3, -1.65, 6.45), (-1.55, 6.0, -1.2, 5.85, -.95, 5.95, -1.1, 6.3),
                                                    (-1.35, 5.35, -.82, 5.35, -.82, 5.85, -1.15, 5.65)):
                face(m, "jade", [(x0 - .0, y, z0), (x1, y, z1), (x2, y, z2), (x3, y, z3)], s)
    with m.art("Tete"):
        # menpo : masque rouge bombé, orbites noires, nez, rictus à crocs, moustache
        L(m, [(M(0, -1.05, 3.35), .8, .9), (M(0, -1.55, 3.3), 1.05, 1.0), (M(0, -1.9, 3.25), .82, .82)], "laque", n=12, debut="plat", fin="plat")
        boite(m, "nuit", M(0, -1.93, 3.75), (1.8, .1, .62), biseau=.2)
        L(m, [(M(0, -1.98, 3.75), .14, .1), (M(0, -2.2, 3.4), .25, .16), (M(0, -2.14, 3.2), .2, .1)], "laque", n=7)
        boite(m, "nuit", M(0, -1.92, 2.82), (1.35, .14, .62), biseau=.25)
        tube(m, "laque_o", [M(-.62, -1.95, 2.55), M(-.4, -2.05, 3.02), M(0, -2.1, 3.1), M(.4, -2.05, 3.02), M(.62, -1.95, 2.55)], .09)
        tube(m, "laque", [M(-.6, -1.95, 2.55), M(0, -2.1, 2.52), M(.6, -1.95, 2.55)], .13)
        for x, l in ((-.42, .36), (-.16, .17), (.16, .17), (.42, .36)):
            m.corne("ivoire", [M(x, -2.04, 2.57), M(x * 1.04, -2.12, 2.57 + l)], .1, n=4)
        for x in (-.28, 0, .28):
            m.corne("ivoire", [M(x, -2.06, 3.03), M(x, -2.1, 2.84)], .08, n=4)
        with m.miroir():
            m.bloc("oeil", M(.4, -2.02, 3.7), (.28, .09, .2), n=8)
            m.bloc("nuit", M(.36, -2.09, 3.69), (.1, .05, .14), n=6)
            m.bloc("ivoire", M(.44, -2.13, 3.75), (.04, .02, .04), n=5)
            tube(m, "laque", [M(.08, -2.08, 3.78), M(.4, -2.16, 3.93), M(.88, -1.92, 4.12)], [.1, .16, .07], n=6)
            tube(m, "orange", [M(.12, -2.18, 3.16), M(.55, -2.18, 3.12), M(.9, -1.98, 3.28), M(1.12, -1.8, 3.6)], [.1, .13, .09, .02], n=6)
            tube(m, "laque_o", [M(.5, -1.95, 3.45), M(.85, -1.8, 3.35), M(.95, -1.55, 2.9)], .09)
        # kabuto : bol noir, visière, couvre-nuque, croissant doré
        revolution(m, "nuit", [(1.38, 0), (1.3, .35), (1.05, .72), (.6, 1.0), (0, 1.1)], n=14, centre=(0, -.75, 4.43))
        for k in range(10):
            a = k / 10 * math.tau
            tube(m, "fer", [(math.cos(a) * r, -.75 + math.sin(a) * r, 4.43 + h) for r, h in ((1.4, .02), (1.32, .37), (1.07, .74), (.62, 1.02), (.08, 1.12))], .045, n=4)
        revolution(m, "or", [(.22, 0), (.18, .14), (.08, .22), (0, .24)], n=8, centre=(0, -.75, 5.5))
        tube(m, "or", [(math.cos(k / 24 * math.tau) * 1.4, -.75 + math.sin(k / 24 * math.tau) * 1.4, 4.45) for k in range(25)], .08, n=5)
        m.plaque("nuit", [(-1.15, -1.75, 4.58), (1.15, -1.75, 4.58), (.95, -2.35, 4.3), (0, -2.5, 4.26), (-.95, -2.35, 4.3)], .14)
        tube(m, "or", [(-.97, -2.36, 4.3), (0, -2.51, 4.26), (.97, -2.36, 4.3)], .07)
        for i in range(3):
            r, z = 1.45 + i * .25, 4.43 - i * .36
            plaques(m, (0, -.75, 0), r, r, z - .32, .4, math.radians(-15), math.radians(195), 7, "laque", ev=.22)
        m.bloc("or", (0, -2.05, 4.9), (.34, .14, .34), n=10)
        m.bloc("laque", (0, -2.19, 4.9), (.16, .07, .16), n=8)
        with m.miroir():
            L(m, [((.12, -2.05, 5.03), .14, .09), ((.6, -2.1, 5.28), .24, .09), ((1.12, -2.05, 5.75), .22, .08), ((1.38, -1.95, 6.25), .14, .06), ((1.35, -1.9, 6.75), 0, 0)],
              "or", n=6, cote=(1, 0, -.6), haut=(0, 1, 0), fin="pointe")
            m.plaque("laque", [(1.05, -1.75, 4.2), (1.65, -1.65, 4.58), (1.8, -1.25, 5.13), (1.2, -1.4, 4.98)], .14)
            m.bloc("or", (1.42, -1.66, 4.76), (.12, .07, .12), n=7)

    def katana(garde, d, plat):
        g, d, p = V(garde), V(d).normalized(), V(plat).normalized()
        p = (p - d * p.dot(d)).normalized()
        n = d.cross(p).normalized()
        tube(m, "nuit", [g - d * 1.0, g - d * .05], .15, n=7, debut="plat", fin="plat")
        for t in (.25, .5, .75):
            tube(m, "corde", [g - d * (t + .06), g - d * (t - .06)], .18, n=7, debut="plat", fin="plat")
        tube(m, "or", [g - d * 1.18, g - d * 1.0], .19, n=7, debut="rond", fin="plat")
        tube(m, "or", [g - d * .06, g + d * .08], .42, n=10, debut="plat", fin="plat")
        pts = [(g + d * u * 3.5 + p * (u * u * .65), w) for u, w in ((0, .2), (.3, .22), (.62, .22), (.87, .19), (1.0, 0))]
        L(m, [(q, w, w * .28) for q, w in pts], "lame", n=6, cote=p, haut=n, debut="plat", fin="pointe")
        tube(m, "or", [g, g + d * .32], .15, n=6, debut="plat", fin="plat")

    def bras_lame(lettre, coude, base, d, plat):
        s = 1 if lettre == "G" else -1
        epaule = V((s * 1.75, -.55, 3.3))
        coude, base = V(coude), V(base)
        m.pivot("PinceBras" + lettre, epaule)
        m.pivot("PinceMain" + lettre, base)
        with m.art("PinceBras" + lettre):
            L(m, [(epaule, .36, .36), (epaule.lerp(coude, .5), .42, .42), (coude, .3, .3)], "laque", n=8)
            m.bloc("nuit", coude, (.36, .36, .36), n=8)
            L(m, [(coude, .34, .34), (coude.lerp(base, .5), .48, .48), (base, .3, .3)], "laque", n=8)
            for t in (.2, .75):
                tube(m, "or", [coude.lerp(base, t), coude.lerp(base, t + .12)], .5 if t < .5 else .44, n=8, debut="plat", fin="plat")
        with m.art("PinceMain" + lettre):
            d = V(d).normalized()
            katana(base + V((0, -.45, .05)), d, plat)
            c = base + V((0, -.45, .05)) - d * .5
            m.bloc("laque", c + V((s * .1, .18, 0)), (.42, .42, .42), n=8)
            # deux mors de pince refermés sur la poignée
            for dz, role in ((.34, "laque"), (-.34, "orange")):
                L(m, [(c + V((s * .25, .1, dz * .7)), .24, .2), (c + V((-s * .08, -.28, dz)), .2, .17), (c + V((-s * .45, -.2, dz * .35)), 0, 0)], role, n=7, fin="pointe")

    bras_lame("G", (2.75, -1.1, 2.75), (2.45, -1.9, 3.0), (.22, -.2, 1), (-1, 0, 0))
    bras_lame("D", (-2.7, -1.35, 1.95), (-1.85, -2.35, 1.55), (1, -.2, .22), (0, 0, 1))
    # trois paires de pattes à jambières
    for i, (h, g, p) in enumerate((((1.25, -.65, 1.8), (2.3, -1.15, 1.9), (2.6, -1.55, 0)),
                                   ((1.4, .25, 1.8), (2.75, .3, 2.0), (3.25, .3, 0)),
                                   ((1.2, 1.1, 1.8), (2.2, 1.8, 1.85), (2.6, 2.35, 0))), 1):
        h, g, p = V(h), V(g), V(p)
        m.pivot2(f"P{i}Cuisse", h)
        m.pivot2(f"P{i}Tarse", g)
        with m.miroir():
            with m.art(f"P{i}CuisseG"):
                L(m, [(h, .3, .3), (h.lerp(g, .55), .36, .36), (g, .26, .26)], "laque", n=7)
                m.bloc("nuit", g, (.31, .31, .31), n=7)
                tube(m, "or", [h.lerp(g, .68), h.lerp(g, .82)], .37, n=7, debut="plat", fin="plat")
            with m.art(f"P{i}TarseG"):
                c = g.lerp(p, .6)
                L(m, [(g, .24, .24), (g.lerp(c, .4), .34, .34), (c, .2, .2)], "laque", n=7)
                tube(m, "or", [c.lerp(g, .1), c], .25, n=7, debut="plat", fin="plat")
                m.corne("nuit", [c, c.lerp(p, .5) + V((.06, 0, 0)), p], .22, n=6)


THEME = "sable"
COULEURS_EFFET = ((229, 184, 75), (179, 32, 42))
JEU = {"m1": "lame", "allure": "lourd", "cone": {"variante": "balayage", "effet": "saignement"}, "charge": {"variante": "ruee", "effet": "repousse"}}
