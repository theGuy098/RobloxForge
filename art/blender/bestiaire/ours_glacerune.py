"""Ours glacerune (fiche 105) : ours polaire debout, épaulières de glace gravées, pattes énormes, runes bleues aux avant-bras."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "ours_glacerune", "BipedeBestial", 7, 6200, "elite"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "blanc": {"hex": "#EDF2F5", "matiere": "poil"},
    "ombre": {"hex": "#B9C9D6", "matiere": "poil"},
    "ardoise": {"hex": "#4A6280", "matiere": "os"},
    "bord": {"hex": "#4A6280", "matiere": "pierre"},
    "sombre": {"hex": "#2B3242", "matiere": "cuir"},
    "glace": {"hex": "#8FDDF5", "matiere": "cristal"},
    "rune": {"hex": "#5CD6FF", "matiere": "lueur"},
    "cuir": {"hex": "#C28A4A", "matiere": "cuir"},
    "bouche": {"hex": "#5A2434", "matiere": "peau"},
    "ivoire": {"hex": "#FFF8EC", "matiere": "os"},
}

# signes inventés (segments dans un carré -1..1)
SIGNES = (
    (((-.7, -1), (0, .2), (.7, -1)), ((0, .2), (0, 1)), ((-.4, .75), (.4, .75))),
    (((-.6, 1), (.6, .35), (-.6, -.3), (.6, -1)), ((.1, 1), (.7, 1))),
    (((0, -1), (-.7, 0), (0, 1), (.3, .55)), ((.2, -.35), (.8, -.35))),
    (((-.6, -1), (-.6, .6), (.5, 1)), ((-.6, -.1), (.6, -.7), (.6, .1))),
)


def signe(m, k, origine, direction, t, r=.058):
    """Trace un signe sur la peau : projette chaque point depuis `origine` le long de `direction`."""
    d = V(direction).normalized()
    u = d.cross(V((0, 0, 1))).normalized()
    v = u.cross(d)
    for trait in SIGNES[k % 4]:
        pts = []
        for a, b in zip(trait, trait[1:]):
            for i in range(3):
                q = i / 2
                o = V(origine) + u * (a[0] + (b[0] - a[0]) * q) * t + v * (a[1] + (b[1] - a[1]) * q) * t
                s = sur_peau(m, o, d)
                if s:
                    pts.append(s[0] + s[1] * r * .4)
        if len(pts) > 1:
            tube(m, "rune", pts, r, n=4)


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, .3, 2.3)), ("Poitrine", (0, .2, 3.6)), ("Cou", (0, -.3, 5.0)), ("Tete", (0, -.6, 5.6))):
        m.pivot(n, p)
    robe = lambda f: "ombre" if f.h < -.5 else "blanc"
    with m.art("Bassin"):
        m.loft(courbe([((0, .3, 1.7), .7, .7), ((0, .3, 2.2), 1.35, 1.1), ((0, .25, 2.9), 1.3, 1.05)], k=2), "blanc", n=12, cote=(1, 0, 0))
    with m.art("Poitrine"):
        m.loft(courbe([((0, .25, 2.7), 1.25, 1.0), ((0, .2, 3.7), 1.7, 1.3), ((0, .25, 4.6), 1.95, 1.4), ((0, .15, 5.25), 1.35, 1.1), ((0, -.1, 5.6), .7, .7)], k=2),
               "blanc", n=14, cote=(1, 0, 0))
        # plastron de mèches
        for z, xs, y, lg in ((4.75, (-.75, -.25, .25, .75), -1.14, .85), (4.15, (-1.0, -.5, 0, .5, 1.0), -1.1, .85), (3.45, (-.55, 0, .55), -1.0, .75)):
            for x in xs:
                meche(m, "ombre" if z < 4 else "blanc", (x, y, z), (x * .2, -.2, -1), lg, .27, .13, n=4)
        # bosse de glace au dos
        for base, d, lg, r in (((0, 1.35, 4.8), (0, .7, .75), 1.5, .5), ((.7, 1.3, 4.4), (.4, .85, .4), 1.0, .34), ((-.7, 1.3, 4.4), (-.4, .85, .4), 1.0, .34),
                               ((0, 1.5, 3.9), (0, 1, .2), .9, .32)):
            b, d = V(base), V(d).normalized()
            m.loft([(b - d * .25, r, r), (b + d * lg * .5, r * .8, r * .8), (b + d * lg, 0, 0)], "glace", n=6, debut="rien", fin="pointe")
        # sangles en croix et ceinture, à boucles
        for s in (-1, 1):
            tube(m, "cuir", [(1.45 * s, -.55, 4.9), (.75 * s, -1.2, 4.2), (0, -1.33, 3.55), (-.8 * s, -1.08, 3.0), (-1.3 * s, -.35, 2.7)], .16, n=6)
            tube(m, "cuir", [(1.45 * s, 1.05, 4.9), (.65 * s, 1.55, 4.1), (0, 1.62, 3.55), (-.8 * s, 1.4, 3.0), (-1.3 * s, .7, 2.7)], .16, n=6)
        boite(m, "sombre", (0, -1.45, 3.55), (.62, .2, .62))
        boite(m, "cuir", (0, -1.57, 3.55), (.34, .12, .34))
        signe(m, 0, (0, -4, 3.55), (0, 1, 0), .11, .03)
    with m.art("Bassin"):
        tube(m, "cuir", [(math.sin(t / 16 * math.tau) * 1.38, .25 - math.cos(t / 16 * math.tau) * 1.13, 2.6) for t in range(17)], .2, n=6, cote=(0, 0, 1), debut="rien", fin="rien")
        boite(m, "sombre", (0, -.98, 2.6), (.75, .22, .6))
        boite(m, "ombre", (0, -1.1, 2.6), (.34, .12, .28))
        for x in (-.8, -.27, .27, .8):
            meche(m, "blanc", (x, -.85 + abs(x) * .12, 2.45), (x * .15, -.35, -1), .75, .26, .12, n=4)
        meche(m, "blanc", (0, 1.25, 2.4), (0, 1, -.3), .75, .4, .28)
    with m.art("Cou"):
        m.loft([((0, .05, 4.9), 1.0, .9), ((0, -.45, 5.4), .85, .8), ((0, -.7, 5.75), .75, .7)], "blanc", n=10)
        for x in (-.85, -.42, 0, .42, .85):
            meche(m, "ombre", (x, -.95 + abs(x) * .2, 5.2), (x * .35, -.3, -1), .8, .26, .14, n=4)

    # tête : grosse, museau court et large, gueule entrouverte
    haut = [((0, -.1, 5.95), .7, .6), ((0, -.65, 6.1), 1.02, .8), ((0, -1.25, 6.05), .9, .66), ((0, -1.6, 5.8), .55, .4), ((0, -2.25, 5.72), .48, .34), ((0, -2.5, 5.72), .34, .25)]
    bas = [((0, -.8, 5.45), .65, .28), ((0, -1.5, 5.36), .55, .25), ((0, -2.25, 5.4), .3, .17)]
    tourne = gueule(m, haut, bas, (0, -.9, 5.5), .36, "blanc", lambda f: "bouche" if f.h > .55 else "ombre",
                    dents_haut=[(.9, .6, .34), (.75, .75, .18)], dents_bas=[(.88, .65, .28), (.7, .75, .15)], r_dent=.09)
    with m.art("Tete"):
        m.loft([((0, -.9, 5.5), .5, .2), ((0, -1.8, 5.48), .38, .12), ((0, -2.2, 5.5), .24, .08)], "bouche", n=8)
        m.bloc("sombre", (0, -2.55, 5.95), (.3, .22, .22), n=8)
        tube(m, "sombre", [(0, -2.66, 5.85), (0, -2.66, 5.55)], .045, n=4)
        with m.miroir():
            m.oeil((.55, -1.62, 6.3), (.3, -.93, .2), .24, .15, incl=.35, iris="rune", contour="sombre", pupille="sombre", reflet="ivoire")
            tube(m, "ombre", [(.16, -1.85, 6.38), (.55, -1.75, 6.58), (.98, -1.35, 6.68)], [.12, .2, .1], n=6)
            # oreilles rondes
            m.loft([((.72, -.45, 6.6), .3, .2), ((.93, -.45, 6.98), .36, .22), ((1.03, -.45, 7.22), .18, .14)], "blanc", n=8)
            m.bloc("ardoise", (.93, -.66, 6.95), (.19, .08, .22), n=8)
            for z, lg in ((6.0, .75), (5.65, .65)):
                meche(m, "blanc", (.8, -.75, z), (1, .45, -.2), lg, .25, .13, n=4)
        # cicatrice sur l'œil gauche du monstre
        for a, b in (((.3, 6.62), (.5, 6.45)), ((.62, 6.1), (.82, 5.82))):
            pts = []
            for i in range(4):
                q = i / 3
                s = sur_peau(m, (a[0] + (b[0] - a[0]) * q, -5, a[1] + (b[1] - a[1]) * q), (0, 1, 0))
                if s:
                    pts.append(s[0] + s[1] * .02)
            if len(pts) > 1:
                tube(m, "sombre", pts, .045, n=4)
        for x, lg in ((0, .6), (.3, .45), (-.3, .45)):
            meche(m, "ombre", (x, -.8, 6.75), (x * .5, .7, .65), lg, .18, .1, n=4)

    # bras énormes, pattes et runes
    for c, s in (("G", 1), ("D", -1)):
        bras(m, c, (1.75 * s, .15, 4.6), (2.45 * s, .15, 3.35), (2.55 * s, -.45, 2.05), (.68, .6, .66), ("blanc", "blanc"))
        with m.art("Coude" + c):
            for z, lg in ((3.55, .9), (3.15, .75)):
                meche(m, "ombre", (2.9 * s, .35, z), (.35 * s, .6, -1), lg, .28, .14, n=4)
            tube(m, "cuir", [(2.54 * s + math.sin(t / 10 * math.tau) * .72, -.38 + math.cos(t / 10 * math.tau) * .72, 2.22) for t in range(11)], .13, n=6, cote=(0, 0, 1), debut="rien", fin="rien")
            signe(m, 0 if s > 0 else 2, (2.43 * s, -5, 3.15), (0, 1, 0), .27)
            signe(m, 1 if s > 0 else 3, (2.52 * s, -5, 2.6), (0, 1, 0), .22)
            signe(m, 2 if s > 0 else 1, (6 * s, -.05, 2.9), (-s, 0, 0), .24)
        with m.art("Main" + c):
            m.loft([((2.55 * s, -.4, 2.3), .55, .55), ((2.6 * s, -.6, 1.75), .82, .72), ((2.6 * s, -.75, 1.25), .76, .6), ((2.6 * s, -.8, 1.05), .4, .35)], "blanc", n=10, cote=(1, 0, 0))
            for i, dx in enumerate((-.52, -.18, .18, .52)):
                x = 2.6 * s + dx
                m.bloc("ombre", (x, -1.25, 1.32), (.2, .26, .25), n=7)
                m.griffe("ardoise", (x, -1.4, 1.3), (dx * .1, -.6, -1), .52, .13)
            m.bloc("blanc", (2.0 * s, -.95, 1.75), (.24, .28, .3), n=7)

    # épaulières de glace gravées
    for c, s in (("G", 1), ("D", -1)):
        with m.art("Epaule" + c):
            boite(m, "bord", (2.0 * s, .1, 5.1), (1.7, 1.9, .36), haut=(.45 * s, 0, 1))
            boite(m, "glace", (2.07 * s, .1, 5.45), (1.5, 1.7, .55), haut=(.45 * s, 0, 1), biseau=.3)
            boite(m, "bord", (2.6 * s, .15, 4.68), (.9, 1.65, .3), haut=(.95 * s, 0, 1))
            boite(m, "glace", (2.73 * s, .15, 4.85), (.75, 1.45, .3), haut=(.95 * s, 0, 1), biseau=.3)
            for base, d, lg, r in (((2.3, .1, 5.6), (.55, 0, 1), 1.2, .33), ((2.65, .6, 5.35), (.9, .25, .7), .85, .25), ((1.85, .65, 5.7), (.15, .35, 1), .75, .24)):
                b, dv = V((base[0] * s, base[1], base[2])), V((d[0] * s, d[1], d[2])).normalized()
                m.loft([(b - dv * .2, r, r), (b + dv * lg * .5, r * .78, r * .78), (b + dv * lg, 0, 0)], "glace", n=6, debut="rien", fin="pointe")
            signe(m, 3 if s > 0 else 0, (1.85 * s, -5, 5.35), (0, 1, 0), .2)

    for c, s in (("G", 1), ("D", -1)):
        jambe(m, c, (.85 * s, .3, 2.3), (1.1 * s, -.05, 1.35), (1.1 * s, .25, .55), (.75, .62, .46), ("blanc", "blanc", "blanc"), (.66, 1.55, .66))
        with m.art("Pied" + c):
            for dx in (-.4, -.13, .13, .4):
                m.griffe("ardoise", (1.1 * s + dx, -.8, .24), (dx * .2, -1, -.25), .42, .11)
        with m.art("Hanche" + c):
            for z, lg in ((2.0, .75), (1.65, .65)):
                meche(m, "ombre", (1.7 * s, .25, z), (.3 * s, .4, -1), lg, .28, .13, n=4)
    m.fermer()


THEME = "glace"
JEU = {"m1": "griffes", "allure": "lourd", "cone": {"variante": "cri", "effet": "gel"}, "charge": {"variante": "ruee"}}
