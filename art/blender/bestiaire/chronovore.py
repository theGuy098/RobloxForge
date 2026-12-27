"""Chronovore (X44) : sphinx-gardien du temps debout, astrolabe dans le dos, ailes d'or mécaniques, sablier au poitrail, deux lames de lumière."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "chronovore", "BipedeBestial", 13, 12000, "boss"
ARTICULATIONS_EN_PLUS = {"AileG": "Poitrine", "AileD": "Poitrine", "Queue1": "Bassin", "Queue2": "Queue1"}
MATIERES = {
    "nuit": {"hex": "#1B2838", "matiere": "metal"},
    "acier": {"hex": "#56607A", "matiere": "metal"},
    "or": {"hex": "#D4A359", "matiere": "metal"},
    "bronze": {"hex": "#7A5C38", "matiere": "metal"},
    "violet": {"hex": "#4A3F6B", "matiere": "tissu"},
    "poil": {"hex": "#D4A359", "matiere": "poil"},
    "creme": {"hex": "#F4EBD9", "matiere": "os"},
    "cyan": {"hex": "#26C6DA", "matiere": "lueur"},
    "clair": {"hex": "#B6F4FA", "matiere": "lueur"},
    "sablier": {"hex": "#FFE9B0", "matiere": "lueur"},
    "sombre": {"hex": "#1B2838", "matiere": "peau"},
}


def anneau(m, role, c, axe, R, r, n=18, plat=.7):
    revolution(m, role, [(R - r, 0), (R, -r * plat), (R + r, 0), (R, r * plat), (R - r, 0)], n=n, axe=axe, centre=c)


def cube6(m, role, c, t, haut=(0, 0, 1), avant=(0, -1, 0)):
    """Petit bloc à six faces (dent de rouage)."""
    c, h, y = V(c), V(haut).normalized(), V(avant).normalized()
    x = h.cross(y).normalized()
    y = x.cross(h)
    w, p, z = (q / 2 for q in t)
    for a, b, d, ea, eb, ed in ((x, y, h, w, p, z), (y, h, x, p, z, w), (h, x, y, z, w, p)):
        for s in (-1, 1):
            face(m, role, [c + d * ed * s + a * ea * i + b * eb * j for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))], d * s)


def engrenage(m, c, R, axe=(0, -1, 0), dents=7, role="or", coeur="bronze"):
    c, a = V(c), V(axe).normalized()
    u = a.orthogonal().normalized()
    w = a.cross(u)
    revolution(m, [role, role, coeur, coeur], [(R * .9, -R * .14), (R, R * .12), (R * .55, R * .16), (R * .3, R * .3), (0, R * .32)], n=10, axe=a, centre=c)
    for k in range(dents):
        t = k / dents * math.tau
        d = u * math.cos(t) + w * math.sin(t)
        cube6(m, role, c + d * R * 1.08, (R * .34, R * .24, R * .32), haut=d, avant=a)


def marque(m, role, c, w, h, n, haut=(0, 0, 1)):
    c, n = V(c), V(n).normalized()
    z = V(haut) - n * V(haut).dot(n)
    z.normalize()
    x = z.cross(n)
    face(m, role, [c + x * a * w / 2 + z * b * h / 2 for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], n)


def lame(m, p, axe, avant):
    """Lame courbe de lumière : poignée, garde d'or, tranchant cyan et fil clair."""
    a = V(axe).normalized()
    f = V(avant) - a * V(avant).dot(a)
    f.normalize()
    n = a.cross(f).normalized()
    tube(m, "bronze", [p - a * .75, p + a * .55], .17, n=7)
    m.bloc("or", p - a * .9, (.24, .24, .24), n=6)
    boite(m, "or", p + a * .72, (.42, 1.15, .32), haut=a, avant=f, biseau=.1)
    m.bloc("cyan", p + a * .72 + n * .24, (.13, .13, .13), n=5, k=1)
    P = lambda x, y: p + a * x + f * y
    dos = [P(.85, -.3), P(1.8, -.45), P(2.9, -.35), P(3.9, .1), P(4.8, 1.0)]
    fil = [P(.85, .38), P(1.8, .5), P(2.9, .85), P(3.9, 1.15), P(4.8, 1.0)]
    for i in range(4):
        q = [dos[i], dos[i + 1], fil[i + 1], fil[i]] if i < 3 else [dos[i], fil[i + 1], fil[i]]
        m.plaque("cyan", q, .18, normale=n, releve=.04)
    tube(m, "clair", dos, [.09, .1, .1, .08, .02], n=4)
    tube(m, "clair", [p + a * 1.1, P(2.4, .12), P(3.6, .55)], [.06, .08, .02], n=4)


def modele(m):
    for nom, p in (("Racine", (0, 0, 0)), ("Bassin", (0, .1, 4.1)), ("Poitrine", (0, .1, 5.0)), ("Cou", (0, -.2, 7.4)),
                   ("Tete", (0, -.4, 7.9)), ("Machoire", (0, -1.1, 8.0)), ("Queue1", (0, .9, 4.0)), ("Queue2", (.7, 2.5, 2.3))):
        m.pivot(nom, p)
    m.pivot2("Aile", (1.0, .9, 6.8))
    # ---------------------------------------------------------------- torse cuirassé et sablier
    with m.art("Poitrine"):
        L(m, [((0, .1, 4.65), .9, .7), ((0, .05, 5.4), 1.25, .9), ((0, -.05, 6.4), 1.8, 1.15), ((0, .05, 7.15), 1.6, .95), ((0, .1, 7.5), .9, .65)],
          "acier", n=12, debut="plat", fin="plat", exposant=.8)
        for z, rx, ry, y in ((5.0, 1.18, .9, .05), (7.3, 1.45, .92, .05)):
            L(m, [((0, y, z - .13), rx, ry), ((0, y, z), rx + .12, ry + .12), ((0, y, z + .13), rx, ry)], "or", n=14, debut="rien", fin="rien", exposant=.8)
        with m.miroir():
            boite(m, "acier", (1.02, -.92, 6.55), (1.2, .5, 1.15), haut=(.25, -.1, 1), avant=(.3, -1, 0), biseau=.25)
            tube(m, "or", [(.35, -1.32, 7.15), (1.35, -1.2, 7.05), (1.7, -.85, 6.35), (1.0, -1.15, 5.75), (.45, -1.25, 5.6)], .11, n=5)
            engrenage(m, (1.25, -1.2, 6.5), .34, (.3, -1, 0))
            engrenage(m, (.95, -.9, 5.2), .25, (.5, -1, 0), dents=7)
        # sablier enchâssé
        boite(m, "nuit", (0, -1.1, 6.15), (1.15, .4, 1.85), biseau=.3)
        c = V((0, -1.45, 6.15))
        revolution(m, "sablier", [(0, -.6), (.42, -.57), (.45, -.35), (.1, 0), (.45, .35), (.42, .57), (0, .6)], n=10, centre=c)
        for s in (-1, 1):
            revolution(m, "or", [(0, -.14), (.56, -.11), (.58, .08), (0, .14)], n=12, centre=c + V((0, 0, s * .72)))
            tube(m, "or", [c + V((s * .5, 0, -.72)), c + V((s * .5, 0, .72))], .07, n=5)
        # collier usekh
        for i, (role, rx, ry, z) in enumerate((("or", 1.05, .85, 7.55), ("violet", 1.35, 1.08, 7.35), ("or", 1.58, 1.26, 7.15))):
            L(m, [((0, -.05, z - .08), rx + .06, ry + .06), ((0, -.05, z + .12), rx - .14, ry - .14)], role, n=14, debut="plat", fin="plat")
        m.bloc("cyan", (0, -1.36, 7.14), (.17, .1, .2), n=6, k=1)
        # moyeu de l'astrolabe dans le dos
        tube(m, "bronze", [(0, .8, 6.8), (0, 1.35, 8.2), (0, 1.3, 9.9)], [.45, .28, .22], n=7)
        engrenage(m, (0, 1.2, 6.3), .65, (0, 1, 0))
        # ---------------------------------------------------- astrolabe : couronne dentée, huit pointes, sphères armillaires
        C = V((0, 1.1, 10.2))
        anneau(m, "or", C, (0, 1, 0), 2.35, .2, n=24)
        anneau(m, "bronze", C, (0, 1, 0), 1.78, .12, n=20)
        for k in range(8):
            t = k / 8 * math.tau
            d = V((math.sin(t), 0, math.cos(t)))
            L_ = 1.25 if k % 2 == 0 else .8
            m.corne("or", [C + d * 2.45, C + d * (2.5 + L_ * .5), C + d * (2.5 + L_)], .28, n=4, plat=.6, cote=(d.z, 0, -d.x))
            m.bloc("cyan" if k % 2 == 0 else "or", C + d * 2.33 + V((0, -.2, 0)), (.14, .1, .14), n=5, k=1)
        for k in range(16):
            t = (k + .5) / 16 * math.tau
            d = V((math.sin(t), 0, math.cos(t)))
            cube6(m, "or", C + d * 2.62, (.22, .22, .22), haut=d, avant=(0, 1, 0))
            marque(m, "bronze", C + d * 2.07 + V((0, -.02, 0)), .09, .28, (0, -1, 0), haut=d)
        for k in range(4):
            t = (k + .5) / 4 * math.tau
            d = V((math.sin(t), 0, math.cos(t)))
            tube(m, "bronze", [C + d * .5, C + d * 1.8], .08, n=5)
        anneau(m, "or", C, (.55, .45, .7), 1.35, .11, n=18)
        anneau(m, "or", C, (-.75, .3, .55), 1.05, .1, n=16)
        m.bloc("or", C, (.55, .55, .55), n=10, k=4)
    # ---------------------------------------------------------------- bassin, ceinture, tabard violet
    with m.art("Bassin"):
        L(m, [((0, .1, 3.6), .9, .65), ((0, .1, 4.25), 1.15, .82), ((0, .1, 4.8), .9, .68)], "nuit", n=10, debut="rond", fin="plat")
        L(m, [((0, .08, 4.3), 1.28, .96), ((0, .08, 4.68), 1.14, .86)], "or", n=14, debut="plat", fin="plat")
        boite(m, "or", (0, -.95, 4.5), (.75, .25, .7), haut=(1, 0, 1), biseau=.15)
        m.bloc("cyan", (0, -1.12, 4.5), (.24, .12, .24), n=6)
        boite(m, "violet", (0, -.98, 3.2), (.95, .14, 1.9), haut=(0, .08, 1), biseau=.05)
        face(m, "violet", [(-.47, -1.02, 2.3), (.47, -1.02, 2.3), (0, -1.03, 1.75)], (0, -1, 0))
        with m.miroir():
            boite(m, "or", (.52, -1.07, 3.2), (.13, .12, 1.95), haut=(0, .08, 1), biseau=.05)
            boite(m, "acier", (1.15, -.15, 3.9), (.5, 1.15, 1.0), haut=(-.25, 0, 1), biseau=.2)
            boite(m, "or", (1.3, -.15, 3.45), (.45, 1.2, .2), haut=(-.25, 0, 1), biseau=.05)
        engrenage(m, (0, -1.1, 3.35), .26)
        boite(m, "violet", (0, .95, 3.3), (1.2, .14, 1.7), biseau=.05)
    # ---------------------------------------------------------------- tête de lion-pharaon
    with m.art("Cou"):
        L(m, [((0, 0, 7.35), .65, .6), ((0, -.35, 7.95), .6, .58)], "poil", n=8, debut="rien", fin="rien")
    with m.art("Tete"):
        L(m, [((0, -.3, 7.85), .65, .55), ((0, -.55, 8.35), 1.02, .82), ((0, -.55, 8.95), 1.05, .85), ((0, -.4, 9.45), .75, .65)], "poil", n=10, debut="rond", fin="rond", exposant=.8)
        # museau de fauve : chanfrein, truffe, babines
        m.loft([((0, -1.15, 8.75), .34, .3), ((0, -1.75, 8.45), .42, .3), ((0, -2.05, 8.38), .3, .24)], "poil", n=8, debut="rien", fin="rond")
        face(m, "sombre", [(-.24, -2.3, 8.58), (.24, -2.3, 8.58), (0, -2.33, 8.34)], (0, -1, 0))
        m.bloc("sombre", (0, -2.1, 8.52), (.2, .16, .12), n=6)
        tube(m, "sombre", [(0, -2.32, 8.37), (0, -2.3, 8.2)], .035, n=4)
        with m.miroir():
            m.bloc("poil", (.28, -1.92, 8.2), (.34, .36, .24), n=8)
            tube(m, "sombre", [(0, -2.3, 8.18), (.3, -2.24, 8.04), (.58, -1.85, 8.1)], .04, n=4)
            m.griffe("creme", (.26, -2.17, 8.07), (0, -.1, -1), .24, .07, chute=0)
            face(m, "sombre", [(.14, -1.45, 8.72), (.52, -1.47, 8.65), (.98, -1.2, 8.92), (.84, -1.27, 9.16), (.46, -1.46, 9.04)], (.25, -1, 0))
            face(m, "cyan", [(.24, -1.52, 8.78), (.52, -1.54, 8.74), (.86, -1.37, 8.94), (.54, -1.52, 8.98)], (.25, -1, 0))
            face(m, "clair", [(.42, -1.56, 8.81), (.56, -1.56, 8.81), (.57, -1.55, 8.93), (.43, -1.55, 8.93)], (.25, -1, 0))
            tube(m, "bronze", [(.1, -1.5, 9.05), (.5, -1.52, 9.24), (1.02, -1.18, 9.28)], [.1, .13, .06], n=5)
        boite(m, "poil", (0, -1.33, 9.0), (.32, .25, .6), haut=(0, -.25, 1), biseau=.12)
        # nemès rayé or et nuit
        L(m, [((0, -.55, 9.25), 1.12, .95), ((0, -.55, 9.48), 1.14, .97)], "or", n=12, debut="plat", fin="plat", exposant=.75)
        L(m, [((0, -.4, 9.45), 1.12, .95), ((0, -.3, 9.85), .98, .85), ((0, -.25, 10.15), .55, .5)], "nuit", n=12, debut="rien", fin="rond", exposant=.85)
        for x in (-.55, 0, .55):
            tube(m, "or", [(x, -1.38, 9.5), (x, -1.15, 9.95), (x, -.55, 10.24), (x, .25, 10.05), (x * 1.2, .65, 9.4)], .11, n=4)
        z = [9.6, 9.25, 8.9, 8.55, 8.2, 7.85, 7.55]
        w = [1.1, 1.35, 1.55, 1.7, 1.82, 1.9, 1.7]
        for i in range(6):
            L(m, [((0, -.05, z[i]), w[i], .5), ((0, -.05, z[i + 1]), w[i + 1], .5)], "nuit" if i % 2 else "or", n=10, debut="plat", fin="plat", exposant=.45)
        with m.miroir():
            boite(m, "or", (1.02, -1.0, 7.5), (.55, .26, 1.3), haut=(0, .32, 1), biseau=.12)
            for i in range(3):
                marque(m, "nuit", (1.02, -1.28 + i * .12, 7.12 + i * .36), .55, .16, (0, -1, .32))
        tube(m, "or", [(0, -1.55, 9.4), (0, -1.68, 9.7), (0, -1.55, 10.0)], [.14, .17, .06], n=6)
        m.bloc("cyan", (0, -1.75, 9.64), (.17, .1, .24), n=6)
    with m.art("Machoire"):
        L(m, [((0, -1.0, 7.98), .45, .24), ((0, -1.8, 7.9), .34, .18)], "poil", n=8)
        for i in range(3):
            boite(m, "or" if i % 2 == 0 else "nuit", (0, -1.72 - i * .02, 7.62 - i * .2), (.34 - i * .04, .26, .2), biseau=.08)
    # ---------------------------------------------------------------- bras, épaulières à rouages, lames
    for s, c in ((1, "G"), (-1, "D")):
        S = lambda x, y, z: V((s * x, y, z))
        e, k, p = S(2.25, .05, 6.85), S(2.95, -.05, 5.45), S(3.25, -.8, 4.35)
        bras(m, c, e, k, p, (.6, .5, .56), ("nuit", "acier"))
        with m.art("Epaule" + c):
            m.bloc("acier", S(2.4, 0, 7.1), (1.0, 1.05, .85), n=10, axe=(s * .5, 0, 1))
            anneau(m, "or", S(2.5, 0, 6.85), (s * .5, 0, 1), .98, .14, n=14)
            anneau(m, "or", S(2.68, 0, 7.45), (s * .5, 0, 1), .62, .11, n=12)
            engrenage(m, S(2.6, -.98, 7.0), .42, (s * .3, -1, .2))
            engrenage(m, S(3.3, 0, 7.2), .4, (s, 0, .3))
        with m.art("Coude" + c):
            a = (p - k).normalized()
            revolution(m, ["or", "acier", "acier", "or"], [(.55, 0), (.72, .25), (.68, .9), (.8, 1.05), (.55, 1.2)], n=10, axe=a, centre=k + a * .2)
            engrenage(m, k + S(.55, 0, 0), .34, (s, 0, 0), dents=6)
            m.bloc("cyan", k + a * .75 + V((0, -.7, .1)), (.13, .1, .13), n=5, k=1)
        with m.art("Main" + c):
            axe = V((s * .24, -.75, -.6)).normalized()
            poing(m, "or", p, axe, p - k, .62)
            lame(m, p, axe, (0, -.6, .8))
    # ---------------------------------------------------------------- jambes de fauve cuirassées
    for s, c in ((1, "G"), (-1, "D")):
        S = lambda x, y, z: V((s * x, y, z))
        h, g, pc = S(.95, .15, 4.0), S(1.4, -.6, 2.5), S(1.55, .35, 1.0)
        for n, q in (("Hanche", h), ("Genou", g), ("Pied", pc)):
            m.pivot(n + c, q)
        with m.art("Hanche" + c):
            L(m, [(h + V((0, .1, .2)), .65, .65), (h.lerp(g, .45), .78, .85), (g, .48, .5)], "nuit", n=8)
            boite(m, "acier", h.lerp(g, .5) + S(.35, -.45, 0), (.85, .6, 1.25), haut=g * -1 + h, biseau=.25)
            engrenage(m, h.lerp(g, .25) + S(.85, 0, 0), .42, (s, 0, 0))
        with m.art("Genou" + c):
            boite(m, "or", g + V((0, -.42, 0)), (.75, .45, .7), biseau=.3)
            m.bloc("cyan", g + V((0, -.69, 0)), (.14, .09, .14), n=5, k=1)
            L(m, [(g, .5, .52), (g.lerp(pc, .45), .56, .66), (pc, .4, .42)], "acier", n=8)
            for q in (.3, .8):
                a = (pc - g).normalized()
                revolution(m, "or", [(.52, -.1), (.66, 0), (.52, .1)], n=10, axe=a, centre=g.lerp(pc, q))
        with m.art("Pied" + c):
            L(m, [(pc, .42, .42), (S(1.6, 0, .5), .55, .45)], "poil", n=8)
            m.patte("poil", (s * 1.65, -.35, 0), .78, 1.6, .75, griffes="bronze", doigts=3, gl=.45)
            a = V((0, -.3, .6)).normalized()
            revolution(m, "or", [(.45, -.14), (.62, 0), (.45, .14)], n=10, axe=a, centre=pc + V((0, -.1, -.15)))
    # ---------------------------------------------------------------- ailes d'or mécaniques
    with m.miroir():
        with m.art("AileG"):
            r0, coude, bout = V((1.0, 1.0, 6.9)), V((2.7, 1.35, 8.8)), V((5.5, 1.5, 9.9))
            tube(m, "bronze", [r0, coude, bout], [.34, .3, .14], n=7, cote=(0, 1, 0))
            tube(m, "or", [r0 + V((0, 0, .3)), coude + V((0, 0, .3)), bout + V((.2, 0, .15))], [.2, .2, .05], n=5, cote=(0, 1, 0))
            engrenage(m, coude + V((0, -.35, 0)), .55)
            m.bloc("cyan", coude + V((0, -.56, 0)), (.16, .1, .16), n=6, k=1)
            for i in range(8):
                t = i / 7
                base = coude.lerp(bout, (t - .35) / .65) if t > .35 else r0.lerp(coude, t / .35)
                d = V((.35 + .75 * t, 0, -1 + .95 * t * t)).normalized()
                Ln = 1.9 + 1.5 * math.sin(math.pi * (.25 + .6 * t))
                plume(m, "or", base + V((0, .12 * (i % 2), 0)), d, Ln, .42, .09, (d.z, 0, -d.x))
                tube(m, "bronze", [base + d * .2 + V((0, -.12, 0)), base + d * Ln * .75 + V((0, -.08, 0))], [.07, .02], n=4)
                if i % 2 == 0:
                    plume(m, "acier", base + V((0, -.2, -.1)), d, Ln * .55, .3, .08, (d.z, 0, -d.x))
    # ---------------------------------------------------------------- queue de lion à toupet
    pts = [V(p) for p in ((0, .9, 4.0), (.1, 1.8, 3.1), (.7, 2.5, 2.3), (1.5, 2.9, 2.0), (2.3, 2.9, 2.35), (2.75, 2.7, 3.0))]
    with m.art("Queue1"):
        tube(m, "acier", pts[:3], [.36, .3, .26], n=8)
        m.bloc("or", pts[1], (.4, .4, .4), n=7)
    with m.art("Queue2"):
        tube(m, "acier", pts[2:], [.26, .22, .2, .17], n=8)
        for i in (2, 3, 4):
            m.bloc("or", pts[i], (.33, .33, .33), n=7)
        d = (pts[-1] - pts[-2]).normalized()
        m.loft([(pts[-1] - d * .1, .2, .2), (pts[-1] + d * .5, .52, .52), (pts[-1] + d * 1.4, 0, 0)], "bronze", n=7, debut="rien", fin="pointe", bruit=.1)
    # tête généreuse : tout ce que portent Tete et Machoire est agrandi autour du cou
    o = V((0, -.4, 7.8))
    for (art, _), bm in m.groupes.items():
        if art in ("Tete", "Machoire"):
            for v in bm.verts:
                v.co = o + (v.co - o) * 1.18
    m.pivot("Machoire", o + (V((0, -1.1, 8.0)) - o) * 1.18)


THEME = "sable"
COULEURS_EFFET = ((38, 198, 218), (244, 235, 217))
JEU = {"m1": "lame", "allure": "standard", "cone": {"variante": "tourbillon", "effet": "etourdit"}, "charge": {"variante": "ruee"}}
