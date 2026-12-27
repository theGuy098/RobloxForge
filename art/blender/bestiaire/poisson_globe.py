"""Poisson-globe épineux (fiche 116) : boule jaune bougonne, sourcils froncés, moue lippue, 24 épines, petites nageoires."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "poisson_globe", "Flottant", 4, 4500, "commun"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "jaune": {"hex": "#F2C14E", "matiere": "peau"},
    "orange": {"hex": "#E08A2E", "matiere": "peau"},
    "creme": {"hex": "#FFF3CF", "matiere": "peau"},
    "bleu": {"hex": "#2F5C7A", "matiere": "ecaille"},
    "brun": {"hex": "#7A3B2E", "matiere": "peau"},
    "lagon": {"hex": "#4CE0D2", "matiere": "ecaille"},
    "blanc": {"hex": "#FFFBEC", "matiere": "os"},
    "sombre": {"hex": "#1C1A22", "matiere": "cuir"},
}
C = (0, 0, 2.2)
R = 1.4


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", C)
    m.pivot("Tete", (0, -.7, 2.3))
    c = V(C)
    with m.art("Corps"):
        sec = [(c + V((0, 0, R * -math.cos(a))), R * math.sin(a) * 1.02, R * math.sin(a)) for a in (.02, .2, .4, .6, .8, 1.0, 1.2, 1.4, 1.6, 1.8, 2.0, 2.2, 2.4, 2.6, 2.8, 2.96, 3.12)]
        L(m, sec, lambda f: "creme" if (f.p.z < 1.85 + .25 * min(0, f.p.y)) else ("orange" if f.p.z > 3.2 else "jaune"), n=26, haut=(0, 1, 0), debut="plat", fin="plat")
        # 24 épines sur la sphère, visage dégagé
        dirs = []
        for elev, az0, n in ((62, 0, 6), (28, 25, 8), (-8, 0, 8), (-44, 30, 6)):
            for k in range(n):
                az = math.radians(az0 + k * 360 / n)          # 0 = avant
                e = math.radians(elev)
                d = V((math.sin(az) * math.cos(e), -math.cos(az) * math.cos(e), math.sin(e)))
                if d.y < -.55 and elev < 50:
                    continue
                dirs.append(d)
        dirs += [V((s * .93, -.36, .05)).normalized() for s in (1, -1)] + [V((0, 0, 1))]
        for d in dirs:
            b = c + d * R * .93
            L(m, [(b, .3, .3), (b + d * .14, .22, .22)], "orange", n=8, debut="rien", fin="rien", cote=d.orthogonal())
            m.corne("creme", [b, b + d * .28, b + d * .48], .23, n=8)
            m.corne("brun", [b + d * .36, b + d * .55, b + d * .74], .085, n=6)
        # taches en constellation sur le dos
        for x, z in ((0, 3.0), (.55, 2.6), (-.5, 2.75), (.25, 2.15), (-.7, 2.2), (.8, 3.05), (-.2, 2.4)):
            p = sur_peau(m, (x, 4, z), (0, -1, 0))
            if p:
                m.bloc("bleu", p[0], (.17, .08, .15), n=10)
        # crête
        m.plaque("orange", [(0, -.35, 3.5), (0, -.15, 4.05), (0, .2, 3.82), (0, .55, 4.15), (0, .85, 3.68), (0, 1.0, 3.1), (0, .2, 3.45)], .14, normale=(1, 0, 0))
        tube(m, "brun", [(0, -.15, 4.05), (0, .2, 3.82), (0, .55, 4.15), (0, .85, 3.68)], .06, n=4)
        # queue en éventail
        L(m, [((0, 1.25, 2.2), .42, .48), ((0, 1.75, 2.2), .18, .26)], "jaune", n=8, debut="rien", fin="plat")
        m.plaque("orange", [(0, 1.65, 2.42), (0, 2.25, 3.0), (0, 2.55, 2.8), (0, 2.4, 2.48), (0, 2.65, 2.2), (0, 2.4, 1.92), (0, 2.55, 1.6), (0, 2.25, 1.4), (0, 1.65, 1.98)], .16, normale=(1, 0, 0))
        for z in (2.85, 2.2, 1.55):
            tube(m, "brun", [(0, 1.72, 2.2), (0, 2.45, z)], .1, n=4)
    for lettre, s in (("G", 1), ("D", -1)):
        m.pivot("Bras" + lettre, (s * 1.32, -.1, 1.95))
        with m.art("Bras" + lettre):
            base = V((s * 1.3, -.1, 1.95))
            pts = [base + V((0, -.2, .18)), base + V((s * .65, -.05, .6)), base + V((s * .95, .2, .32)), base + V((s * .8, .25, .05)), base + V((s * .92, .4, -.3)), base + V((s * .55, .4, -.45)), base + V((0, .15, -.2))]
            m.plaque("orange", pts, .16, releve=.08)
            for k in (1, 2, 4):
                tube(m, "lagon", [base + V((s * .1, -.02, 0)), base.lerp(pts[k], .96)], .075, n=4)
    with m.art("Tete"):
        with m.miroir():
            # gros yeux ronds, sourcils bleus très froncés
            m.bloc("blanc", (.58, -1.2, 2.72), (.44, .24, .47), n=14, k=6)
            m.bloc("bleu", (.53, -1.41, 2.67), (.24, .08, .27), n=12, k=4)
            m.bloc("sombre", (.52, -1.48, 2.66), (.14, .05, .17), n=8)
            m.bloc("blanc", (.62, -1.54, 2.77), (.065, .03, .075), n=6)
            tube(m, "bleu", [(.1, -1.5, 2.92), (.55, -1.54, 3.17), (1.08, -1.18, 3.34)], [.14, .18, .08], n=7)
            tube(m, "orange", [(.14, -1.32, 2.26), (.55, -1.38, 2.2), (.98, -1.08, 2.4)], [.04, .07, .03], n=5)
        # moue lippue boudeuse : grosses lèvres, coins tombants
        m.bloc("sombre", (0, -1.42, 1.84), (.3, .12, .1), n=10)
        tube(m, "orange", [(-.46, -1.34, 1.72), (-.24, -1.56, 1.95), (0, -1.62, 1.97), (.24, -1.56, 1.95), (.46, -1.34, 1.72)], [.07, .15, .16, .15, .07], n=8)
        tube(m, "brun", [(-.38, -1.36, 1.7), (-.18, -1.54, 1.69), (0, -1.58, 1.68), (.18, -1.54, 1.69), (.38, -1.36, 1.7)], [.07, .13, .15, .13, .07], n=8)


THEME = "eau"
JEU = {"m1": "morsure", "allure": "glissant", "cone": {"variante": "onde", "effet": "repousse"}, "charge": {"variante": "roulade", "effet": "saignement"}}
