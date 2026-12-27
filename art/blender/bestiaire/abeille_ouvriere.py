"""Abeille ouvrière royale (fiche 53) : grosse tête jaune à grands yeux noirs, petite couronne, col de duvet, abdomen rayé, pot de miel et tablier de cuir."""
from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "abeille_ouvriere", "Volant", 5, 4000, "commun"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "jaune": {"hex": "#FFC21F", "matiere": "peau"},
    "noir": {"hex": "#2A1E14", "matiere": "peau"},
    "patte": {"hex": "#4A3122", "matiere": "peau"},
    "duvet": {"hex": "#FFF0B8", "matiere": "poil"},
    "duvet_s": {"hex": "#F2CF78", "matiere": "poil"},
    "aile": {"hex": "#9EE6FF", "matiere": "cristal"},
    "aile_c": {"hex": "#D4F5FF", "matiere": "cristal"},
    "nervure": {"hex": "#4F9FC4", "matiere": "cristal"},
    "pot": {"hex": "#C9781E", "matiere": "bois"},
    "pot_s": {"hex": "#96551A", "matiere": "bois"},
    "miel": {"hex": "#FFB31C", "matiere": "cristal"},
    "cuir": {"hex": "#8A5A33", "matiere": "cuir"},
    "cuir_s": {"hex": "#6B4226", "matiere": "cuir"},
    "or": {"hex": "#FFC93A", "matiere": "metal"},
    "dard": {"hex": "#E55353", "matiere": "os"},
    "oeil": {"hex": "#1A100A", "matiere": "cristal"},
    "reflet": {"hex": "#FFFFFF", "matiere": "lueur"},
}


def aile(m, base, bouts, art_b):
    """Aile facettée : contour (x, y, z) en deux moitiés, la base dans Aile, le bout dans BoutAile."""
    b = V(base)
    bord, bas, pointe = bouts
    mil_h, mil_b = V(bord), V(bas)
    p = V(pointe)
    with m.art("AileG"):
        m.plaque("aile", [b, mil_h, (mil_h + mil_b) / 2], .07, releve=.05)
        m.plaque("aile_c", [b, (mil_h + mil_b) / 2, mil_b], .07, releve=.04)
        for q in (mil_h, (mil_h + mil_b) / 2, mil_b):
            tube(m, "nervure", [b + V((0, -.06, 0)), q + V((0, -.06, 0))], [.045, .02], n=3)
    with m.art(art_b):
        if art_b == "BoutAileG":                                          # la base du bout recouvre l'aile quand il se plie
            m.plaque("aile", [mil_h, mil_b, b.lerp((mil_h + mil_b) / 2, .35)], .04)
        h2, b2 = mil_h.lerp(p, .6) + (mil_h - mil_b) * .12, mil_b.lerp(p, .55) - (mil_h - mil_b) * .12
        c = (mil_h + mil_b) / 2
        for role, pts in (("aile_c", [mil_h, h2, c]), ("aile", [h2, p, c]), ("aile_c", [p, b2, c]), ("aile", [b2, mil_b, c])):
            m.plaque(role, pts, .06, releve=.03)
        for q in (p,):
            tube(m, "nervure", [c + V((0, -.05, 0)), q + V((0, -.05, 0))], [.03, .012], n=3)


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, 0, 2.6))
    m.pivot("Tete", (0, -.35, 3.35))
    m.pivot2("Aile", (.5, .4, 3.15))
    m.pivot2("BoutAile", (1.62, .65, 4.05))
    m.pivot2("Serre", (.5, 0, 1.5))
    with m.art("Corps"):
        # abdomen rayé vers l'arrière et le bas
        axe = [((0, .25, 2.35), .5, .5), ((0, .6, 2.15), 1.0, 1.0), ((0, .9, 2.0), 1.2, 1.18), ((0, 1.2, 1.9), 1.27, 1.22), ((0, 1.5, 1.82), 1.2, 1.14),
               ((0, 1.8, 1.76), 1.03, .98), ((0, 2.08, 1.72), .76, .72), ((0, 2.3, 1.7), .42, .40), ((0, 2.45, 1.69), .2, .2)]
        for i in range(len(axe) - 1):
            L(m, axe[i:i + 2], "noir" if i % 2 else "jaune", n=14, debut="rien", fin="rien" if i < len(axe) - 2 else "rond", cote=(1, 0, 0))
        m.corne("dard", [(0, 2.42, 1.69), (0, 2.85, 1.58), (0, 3.3, 1.38)], .24, n=8)
        # thorax en duvet
        m.bloc("duvet_s", (0, -.05, 2.75), (.88, .80, .85), n=10, k=3)
        for z, r, nb, lg in ((3.28, .62, 20, .55), (2.95, .84, 24, .5), (2.55, .76, 20, .42)):
            collerette(m, "duvet" if z > 2.7 else "duvet_s", (0, -.12, z), (0, 0, -1), r, r * .92, nb, lg, .2, .09, ouverture=.5, n=4)
        # tablier de cuir usé
        hb = [(-.52, -.88, 2.2), (0, -1.02, 2.2), (.52, -.88, 2.2)]
        bb = [(-.66, -.82, .95), (0, -.98, .85), (.66, -.82, .95)]
        for i in range(2):
            m.plaque("cuir", [hb[i], hb[i + 1], bb[i + 1], bb[i]], .09, normale=(0, -1, 0))
        boite(m, "cuir_s", (.22, -1.01, 1.35), (.4, .08, .36))
        for s in (1, -1):
            tube(m, "cuir_s", [(s * .5, -.9, 2.15), (s * .8, -.55, 2.7), (s * .55, -.1, 3.35)], .07, n=5)
        # bras courts qui portent le pot
        for s in (1, -1):
            e, k, p = V((s * .72, -.4, 2.8)), V((s * 1.12, -.85, 2.25)), V((s * .76, -1.45, 2.18))
            tube(m, "patte", [e, k], [.17, .13], n=6)
            m.bloc("patte", k, (.17, .17, .17), n=6, k=1)
            tube(m, "patte", [k, p], [.14, .12], n=6)
            for d in (-.16, .02, .2):
                tube(m, "patte", [p, p + V((-s * .2, -.2, d)), p + V((-s * .4, -.22, d))], [.09, .075, .03], n=3)
        # pot de miel et cuillère
        c = (0, -1.42, 0)
        revolution(m, ["pot_s", "pot", "pot", "pot", "pot_s", "pot_s", "miel"],
                   [(0, 1.55), (.42, 1.6), (.66, 1.95), (.66, 2.3), (.46, 2.62), (.56, 2.72), (.52, 2.84), (0, 2.9)], n=12, centre=c)
        for a, long_ in ((-100, .45), (-65, .18), (-135, .25)):
            x, y = math.cos(math.radians(a)), math.sin(math.radians(a))
            tube(m, "miel", [(x * .45, -1.42 + y * .45, 2.86), (x * .6, -1.42 + y * .6, 2.74), (x * .68, -1.42 + y * .68, 2.72 - long_)], [.09, .08, .05], n=4)
            m.bloc("miel", (x * .68, -1.42 + y * .68, 2.72 - long_), (.1, .1, .13), n=5, k=1)
        tube(m, "pot", [(-.12, -1.4, 2.8), (-.55, -1.55, 3.45)], .07, n=7)
        m.bloc("pot_s", (-.58, -1.56, 3.5), (.13, .13, .15), n=8)
    for s, c in ((1, "G"), (-1, "D")):
        with m.art("Serre" + c):
            for y, dy, x in ((-.05, -.35, .55), (.75, .3, .85)):
                h, g, p = V((s * x * .8, y, 1.75)), V((s * (x + .28), y + dy * .4, .95)), V((s * (x + .2), y + dy, .18))
                tube(m, "patte", [h, g], [.16, .11], n=5)
                m.bloc("patte", g, (.15, .15, .15), n=5, k=1)
                tube(m, "patte", [g, p], [.11, .085], n=5)
                tube(m, "patte", [p, p + V((s * .06, -.28, -.1))], [.12, .08], n=5)
    with m.art("Tete"):
        T = V((0, -.55, 4.02))
        L(m, [(T + V((0, .75, -.02)), .4, .36), (T + V((0, .42, 0)), .92, .80), (T + V((0, 0, 0)), 1.06, .92), (T + V((0, -.42, -.05)), .93, .80),
              (T + V((0, -.56, -.12)), .66, .55)], "jaune", n=14, cote=(1, 0, 0), fin="plat")
        for s in (1, -1):
            c, n = sur_peau(m, T + V((s * 2.2, -3, -.05)) , (-s * 1.75, 3, .08))
            u = V((0, 0, 1)) - n * n.z
            u.normalize()
            v = u.cross(n)
            m.bloc("oeil", c - n * .06, (.36, .24, .48), n=10, k=3)
            m.bloc("reflet", c + n * .20 + V((-.07 * s + .02, 0, .2)), (.09, .06, .09), n=7)
            m.bloc("reflet", c + n * .21 + V((.04 * s, 0, -.13)), (.045, .04, .045), n=5, k=1)
            # antennes
            a = T + V((s * .34, -.2, .82))
            tube(m, "noir", [a, a + V((s * .24, -.15, .45)), a + V((s * .55, -.35, .55))], [.07, .06, .05], n=4)
            m.bloc("noir", a + V((s * .6, -.38, .55)), (.13, .13, .13), n=6, k=2)
        pts = [sur_peau(m, (x, -4, z), (0, 1, 0)) for x, z in ((-.26, 3.62), (-.13, 3.53), (0, 3.50), (.13, 3.53), (.26, 3.62))]
        tube(m, "noir", [p + n * .03 for p, n in pts], .035, n=5)
        # couronne
        z0 = T.z + .84
        cc = V((0, T.y - .02, z0))
        revolution(m, "or", [(.34, 0), (.40, .24), (.33, .24), (.29, .02)], n=10, centre=cc)
        for k in range(5):
            a = math.radians(-90 + k * 72)
            d = V((math.cos(a), math.sin(a), 0))
            m.corne("or", [cc + d * .37 + V((0, 0, .2)), cc + d * .45 + V((0, 0, .62))], .15, n=6)
            m.bloc("or", cc + d * .46 + V((0, 0, .66)), (.07, .07, .07), n=6, k=1)
        m.bloc("dard", cc + V((0, -.40, .12)), (.08, .06, .09), n=8)
    with m.miroir():
        aile(m, (.45, .35, 3.1), ((1.35, .65, 4.55), (1.9, .65, 3.55), (2.9, .9, 4.85)), "BoutAileG")
        aile(m, (.45, .55, 2.85), ((1.4, .95, 3.25), (1.15, 1.0, 2.45), (2.35, 1.2, 2.95)), "AileG")


THEME = "nature"
JEU = {"m1": "piqure", "allure": "glissant", "cone": {"variante": "jet", "effet": "repousse"}, "charge": {"variante": "plongeon"}}
COULEURS_EFFET = ((255, 194, 31), (255, 240, 184))
