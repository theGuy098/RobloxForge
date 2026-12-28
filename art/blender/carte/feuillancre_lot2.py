"""Feuillancre, lot 2 : les trois arbres porteurs, l'auberge, la halle aux encres et les pièces de liaison (passerelles, plancher).
Formes et matières dans feuillancre_lot1.py.

sh tools/blender/file4.sh art/blender/carte/feuillancre_lot2.py -- [--only a,b]
sh tools/blender/file4.sh art/blender/carte/feuillancre_lot2.py -- --planche 2 | --marche
"""
import math
import os
import runpy
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, ICI)
if __name__ == "__main__":                       # même lanceur que le lot 1
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if not {"--vues", "--planche", "--marche", "--lot"} & set(a):
        sys.argv += (["--"] if "--" not in sys.argv else []) + ["--lot", "2"]
    runpy.run_path(os.path.join(ICI, "feuillancre_lot1.py"), run_name="__main__")

import hautepine_outils as H  # noqa: E402
import hautepine_planches as PL  # noqa: E402
import hautepine_socle as S  # noqa: E402
from hautepine_socle import TAU, Matrix, Vector, cote, lerp  # noqa: E402
import feuillancre_lot1 as F  # noqa: E402
from feuillancre_lot1 import BASE, DEDANS, HP, LP, TEINTURES, forme  # noqa: E402

MODELES, modele = H.catalogue()
for k_, v_ in {
    "Couronne": ((40, 118, 58), "LeafyGrass", None, "feuillage sombre", "Foliage"),
    "CouronneC": ((112, 176, 50), "LeafyGrass", None, "feuillage clair", "FoliageB"),
    "Tronc": ((124, 96, 68), "Wood", "ecorce", "tronc", "Wood"),
    "TroncC": ((154, 120, 82), "Wood", "ecorce", "tronc clair", "Wood"),
    "Fer": ((74, 84, 92), "Metal", "metal_martele", "fer du coffre", "Trim"),
    "FioleR": ((220, 50, 90), "Glass", None, "encre carmin", "Glass"),
    "FioleB": ((50, 110, 220), "Glass", None, "encre bleue", "Glass"),
    "FioleV": ((60, 190, 110), "Glass", None, "encre verte", "Glass"),
    "FioleP": ((160, 80, 200), "Glass", None, "encre violette", "Glass"),
    "Parchemin": ((232, 216, 176), "Fabric", None, "feuilles de papier vierges", "Divers"),
    "BambouH": ((206, 190, 96), "Wood", None, "bambou de l'étage", "Accent"),
}.items():
    S.MATIERES[k_] = v_[:4]
    S.PIECES[k_] = v_[4]
S.MATIERE_PIECE["Accent"] = ("Wood", None)
S.LIBRES.update(("Couronne", "CouronneC", "Parchemin"))
S.MATIERE_PIECE.update(Foliage=("LeafyGrass", None), FoliageB=("LeafyGrass", None), Trim=("Metal", "metal_martele"))
GRAND = dict(pieces=8, lods=(1, 2))
FIOLES = ("FioleR", "FioleB", "FioleV", "FioleP")


# ------------------------------------------------------------------------------------------------- arbres porteurs
def couronne(m, depart, amas, r_br=3.0):
    """Branches depuis le tronc vers des amas de feuilles : amas = [(x, y, z, rayon)]."""
    for i, (x, y, z, r) in enumerate(amas):
        a = Vector((x * .06, y * .06, min(depart + (i % 3) * 8, z - 12)))
        b = Vector((x, y, z - r * .2))
        mil = a.lerp(b, .5) + Vector((0, 0, 7 if math.hypot(x, y) > 20 else 0))
        m.liane([a, mil, b], r_br, "Tronc", 6, r_br * .25)
        coeur = "Couronne"
        k = 6 if m.lod else 9
        j = [m.u(.82, 1.18) for _ in range(k)]
        m.tour(coeur, [(.05, -r * .34), (r * .62, -r * .2), (r * .7, r * .06), (r * .46, r * .34), (.05, r * .46)], k, x, y, z,
               module=lambda a_, t, h: j[int(a_ / TAU * k + .5) % k])
        m.feuillettes((x, y, z - r * .1), int(r * 8), r * .95, r * .46, ("Couronne", "Couronne", "CouronneC"))
        m.feuillettes((x, y, z + r * .28), int(r * 4.5), r * .8, r * .44, ("CouronneC",))


def lianes_pendantes(m, n, R, z0, z1):
    for _ in range(n):
        a = m.u(0, TAU)
        x, y = R * math.cos(a), R * math.sin(a)
        z = m.u(z0, z1)
        l = m.u(14, 34)
        m.liane([(x, y, z), (x * 1.06, y * 1.06, z - l * .5), (x * 1.02, y * 1.02, z - l)], .3, "Osier", 4, .1)
        m.feuillettes((x * 1.06, y * 1.06, z - l * .5), 5, 1.4, 2.6, ("CouronneC", "Couronne"), True)


def consoles(R, n=12, portee=11.0):
    """Consoles de bois vivant ; origine au dessus du tablier (z = 0), le tablier fait 1,2 d'épaisseur."""
    def f(v):
        for i in range(n):
            a = TAU * i / n + .13
            c, s = math.cos(a), math.sin(a)
            P = lambda r, z: (r * c, r * s, z)
            v.liane([P(R - 1.4, -15), P(R + 1.0, -9), P(R + portee * .45, -3.4), P(R + portee, -2.0)], 1.5, "Tronc", 7, .7)
            v.liane([P(R - 1.0, -5.0), P(R + portee * .5, -2.2), P(R + portee + 1.2, -1.8)], .7, "TroncC", 6, .5)
            v.feuillettes(P(R + portee * .7, -4.2), 6, 1.2, 2.4, ("CouronneC", "Couronne"), True)
        v.anneau("Osier", (0, 0, -9.6), R + .4, .6, 28, 5)
    return f


def amas_rond(m, n, rayon, z, r):
    return [(rayon * math.cos(TAU * i / n + .3), rayon * math.sin(TAU * i / n + .3), z + m.u(-4, 4), r * m.u(.85, 1.12)) for i in range(n)]


def arbre(nom, notes, sol, hauteur_console=40.0, **kw):
    return modele(nom, notes + " Consoles à part (mobile `consoles`) : origine au dessus du tablier, à monter à la hauteur du plancher (24 à 64).",
                  dict(BASE), sol=(-sol, sol, -sol, sol), emprise=(134, 134), **dict(GRAND, tri=32000, **kw))


@arbre("arbre_pilier_a", "Tronc droit de 28 de large à contreforts, sans branche jusqu'à 95, couronne de 130.", 14.0)
def pilier_a(m):
    m.fut("Tronc", [(0, 0, -3), (0, 0, 12), (.4, 0, 45), (-.3, .3, 80), (0, 0, 115), (0, 0, 142)], [11.6, 11.0, 10.4, 9.8, 8.0, 3.0], 20, 9, .07, 7, 2.6, 9.0, .06, "coupe")
    for i in range(6):                                           # grosses nervures qui montent
        a = TAU * i / 6 + .5
        m.liane([((13.0 if z < 2 else 11.0 - z * .012) * math.cos(a + z * .012), (13.0 if z < 2 else 11.0 - z * .012) * math.sin(a + z * .012), z) for z in (-3, 6, 26, 52, 78, 100)], 1.2, "TroncC", 6, .5)
    couronne(m, 98, amas_rond(m, 8, 49, 122, 15) + amas_rond(m, 5, 27, 141, 16) + [(0, 0, 153, 17)], 3.2)
    lianes_pendantes(m, 7, 38, 108, 116)
    for z, a in ((8, 250), (20, 300), (33, 200), (60, 70)):
        w = math.radians(a)
        m.champignons(11.4 * math.cos(w), 11.4 * math.sin(w), z, a + 90, 3, 2.2, "Safran", 1.4)
    m.mobile("consoles", consoles(10.4), 0, 0, 40.0, reglable=[24, 64])
    m.point("pied", 0, -16, 0)


@arbre("arbre_pilier_b", "Le plus gros : contreforts, creux au pied avec porte ronde et réserve.", 17.0, visitable=True)
def pilier_b(m):
    R = lambda z: F.interp([(15.0, -3), (14.2, 4), (13.4, 10), (13.0, 16)], z)
    o = F.angle_porte(14.3)
    m.coque(R, -3.0, 16.0, 4.0, [], "Tronc", 8, 2, col=False) if False else None
    m.coque(R, .1, 16.0, 3.6, [(*o, HP + 1.4)], "Tronc", 32, 4)
    m.revolution("Tronc", [(15.0, -3), (15.0, .1), (10.0, .1), (10.0, -3)], 24)
    m.tour("Sol", [(11.4, .1), (11.3, .5), (.02, .52)], 24), m.bloc(0, 0, -3, .5, 19, 19)
    F.porte_fleur(m, -14.6, .5, True)
    m.fut("Tronc", [(0, 0, 15.6), (.5, 0, 50), (-.4, .3, 92), (0, 0, 132), (0, 0, 164)], [13.6, 12.6, 11.6, 9.4, 3.4], 22, 9, .07, 0, 1.0, 3.0, .08, "coupe")
    m.bloc(0, 0, 15.6, 18, 22, 22)
    for i in range(8):                                           # contreforts
        a = TAU * i / 8 + TAU / 16
        if abs((math.degrees(a) - 270 + 180) % 360 - 180) < 30:
            continue
        c, s = math.cos(a), math.sin(a)
        m.liane([(12.6 * c, 12.6 * s, 26), (13.6 * c, 13.6 * s, 14), (15.0 * c, 15.0 * s, 5), (16.4 * c, 16.4 * s, -3)], 1.3, "TroncC", 8, 2.2)
        m.bloc(15.4 * c, 15.4 * s, -3, 6, 2.6, 2.6, math.degrees(a))
    couronne(m, 112, amas_rond(m, 9, 49, 142, 15.5) + amas_rond(m, 5, 28, 164, 17) + [(0, 0, 174, 18)], 3.6)
    lianes_pendantes(m, 8, 40, 128, 136)
    for x, y, r, h in ((-6.4, 4.6, 1.4, 3.4), (-7.6, 1.2, 1.2, 3.0), (6.8, 4.0, 1.5, 3.6)):
        m.jarre(x, y, .5, r, h, "Terre", False)
    for z in (4.0, 7.0):
        m.bc("WoodB", 0, 9.0, z, 9.0, 1.6, .3)
        for i in range(6):
            m.jarre(-3.6 + i * 1.45, 9.0, z + .15, m.u(.4, .6), m.u(.8, 1.4), ("Terre", "Indigo", "Safran")[i % 3], False, False)
    m.bloc(0, 9.0, .5, 7.2, 9.0, 1.6)
    m.lampe_resine(0, 0, 14.8, 3.0, 22, 1.2, 1.3)
    m.champignons(-13.0, -6.0, 9, -60, 3, 2.0, "Safran", 1.4)
    m.mobile("consoles", consoles(12.6), 0, 0, 40.0, reglable=[24, 64])
    m.point("seuil", 0, -17.0, 0), m.point("reserve", 0, -2.0, .5)


@arbre("arbre_pilier_c", "Deux troncs tressés, des trous de lumière entre eux.", 12.0)
def pilier_c(m):
    for k in (0, 1):
        pts = []
        for i in range(13):
            z = -3 + i * 10.4
            a = math.pi * k + z * .047
            q = 5.8 if z < 100 else 5.8 - (z - 100) * .06
            pts.append((q * math.cos(a), q * math.sin(a), z))
        m.fut("Tronc" if k else "TroncC", pts, [6.0, 5.6] + [5.0] * 8 + [4.0, 3.0, 1.8], 14, 7, .08, 4, 1.0, 5.0, .2, "coupe", 1.6, False)
        for a, b in zip(pts, pts[1:]):
            for t in (.25, .75):
                p = Vector(a).lerp(Vector(b), t)
                for w in (0, 45):
                    m.col(tuple(p), (8.4, 8.4, 5.3), w)
    for z in (22, 55, 88):
        m.anneau("Osier", (0, 0, z), 9.4, .7, 24, 5)
        m.feuillettes((9.0, 0, z), 8, 2.0, 2.6, ("CouronneC", "Couronne"), True)
    couronne(m, 94, amas_rond(m, 7, 46, 112, 14) + amas_rond(m, 4, 24, 126, 15) + [(0, 0, 136, 16)], 2.8)
    lianes_pendantes(m, 6, 34, 100, 108)
    m.mobile("consoles", consoles(9.6, 10, 12.0), 0, 0, 40.0, reglable=[24, 64])
    m.point("pied", 0, -14, 0)


# ------------------------------------------------------------------------------------------------- auberge
AX, AY0, AY1 = 17.0, -10.0, 12.0          # demi-largeur, murs avant et arrière
AZ, ET, HAUTE = 1.0, 15.4, 27.4           # sol, étage, plafond de l'étage


def chapeau(m, W, D, z0, z1, cles=("Palme", "PalmeC", "PalmeT", "PalmeC")):
    """Toit pointu de quatre grandes feuilles."""
    for k, c in enumerate(cles):
        with m.a(0, 0, 0, 90 * k):
            w, d = (W, D) if k % 2 == 0 else (D, W)

            def f(u, v, w=w, d=d, k=k):
                q = max(.02, (1 - u ** 1.25) ** .9 if u < 1 else 0)
                return v * w * q * (1.0 + .06 * (1 - u)), -d * q, lerp(z0, z1, u) - 1.0 * v * v * (1 - u) + .25 * (k % 2)
            m.limbe(f, None, c, None, 10, 4, .45, 4, False, .08)


@modele("auberge_feuillancre", "Auberge de la Goutte : salle au rez, chambres-hamacs à l'étage, trois toits de feuilles l'un sur l'autre, balcon au-dessus du vide à l'arrière. Intérieur à part.",
        dict(BASE, _pieces=dict(Vannerie="WallB", BambouV="WallB"), _matieres=dict(WallB=("Wood", "bois"))), visitable=True, interieur="auberge_feuillancre_interieur", emprise=(52.4, 38.4), **dict(GRAND, tri=55000))
def auberge(m):
    A = (-AX, AX, AY0, AY1)
    m.plancher_bas(-22.0, 22.0, -15.0, 18.6, AZ, False)
    for x in (-21, -10.5, 0, 10.5, 21):
        for y in (-14.2, 2, 17.8):
            m.culm((x, y, -3), (x, y, AZ - .4), .7, "Vivant", 1)
    porte = (AX - LP / 2, AX + LP / 2, AZ, AZ + HP)
    f1 = lambda x: (x - 2.2, x + 2.2, AZ + 3.2, AZ + 8.0)
    m.mur_bambou(A, "S", AZ, ET - .2, portes=[porte], fen=[f1(5), f1(10.5), f1(23.5), f1(29)], dedans=True, pas=2.3, r=.92)
    m.mur_bambou(A, "N", AZ, ET - .2, fen=[f1(7), f1(17), f1(27)], pas=2.3, r=.92, cle="BambouH")
    for c in "EO":
        m.mur_bambou(A, c, AZ, ET - .2, fen=[f1(6), f1(16)], pas=2.3, r=.92, cle="BambouH")
    f2 = lambda x: (x - 2.0, x + 2.0, ET + 3.0, ET + 7.2)
    m.mur_bambou(A, "S", ET, HAUTE, fen=[f2(6), f2(13), f2(21), f2(28)], pas=2.35, r=.9, cle="BambouH")
    m.mur_bambou(A, "N", ET, HAUTE, portes=[(AX - LP / 2, AX + LP / 2, ET + .02, ET + HP)], fen=[f2(6), f2(28)], dedans=True, pas=2.35, r=.9, cle="BambouH")
    for c in "EO":
        m.mur_bambou(A, c, ET, HAUTE, fen=[f2(11)], pas=2.35, r=.9, cle="BambouH")
    for x in (-AX, AX):
        for y in (AY0, AY1):
            m.culm((x, y, -1), (x, y, HAUTE + .6), .85, "BambouV", 4, 8)
    cy, dy = (AY0 + AY1) / 2, AY1 - AY0
    with m.a(0, cy):                                              # les trois toits
        m.jupe(2 * AX, dy, ET + .2, 4.6, 2.8, ("Palme", "PalmeC"), False, 3.0)
        m.jupe(2 * AX - .6, dy - .6, HAUTE + .3, 4.2, 2.6, ("PalmeT", "Palme"), False, 3.0)
        chapeau(m, 14.5, 10.4, HAUTE + .2, 39.2)
        m.hexa("Vannerie", [(-AX, -dy / 2, HAUTE), (AX, -dy / 2, HAUTE), (AX, dy / 2, HAUTE), (-AX, dy / 2, HAUTE)], [(-AX, -dy / 2, HAUTE + .5), (AX, -dy / 2, HAUTE + .5), (AX, dy / 2, HAUTE + .5), (-AX, dy / 2, HAUTE + .5)])
        m.liane([(0, 0, 38.0), (.2, 0, 39.6), (1.4, 0, 40.2)], .6, "Vivant", 7, .2)
    # véranda, perron, enseigne en goutte
    for x in (-21.2, -12.5, -4.8, 4.8, 12.5, 21.2):
        m.culm((x, -14.4, AZ), (x, -14.4, ET - 3.0), .55, "BambouV", 2, 8), m.bloc(x, -14.4, AZ, ET - 3.0, 1.0, 1.0)
    m.culm((-21.4, -14.4, ET - 3.1), (21.4, -14.4, ET - 3.1), .4, "Vivant", 5, 6)
    m.garde([(-4.8, -14.6), (-21.6, -14.6), (-21.6, 18.2), (21.6, 18.2), (21.6, -14.6), (4.8, -14.6)], AZ)
    for y, z in ((-15.6, .5),):
        m.bx("WoodB", -4.6, y - .6, -3, 9.2, 1.25, z + 3, .02), m.bloc(0, y, -1, z, 9.2, 1.25)
    m.cocon(0, -14.9, ET - 4.8, 1.5, "Turquoise")
    for x in (-16.8, -8.6, 8.6, 16.8):
        m.lampe_resine(x, -14.4, ET - 3.2, 1.0, 14)
    for x, c in ((-17.0, "Rouge"), (17.0, "Indigo")):
        m.etoffe(x, -14.3, ET - 3.4, 5.0, 4.2, c, 0, 3, .3)
    # balcon arrière au-dessus du vide, sur jambes de force
    m.bx("Sol", -12.0, AY1, ET - .4, 24.0, 6.4, .4), m.bloc(0, AY1 + 3.2, ET - 1, ET, 24.0, 6.4)
    for x in (-11, -3.8, 3.8, 11):
        m.liane([(x, AY1 + .4, ET - 7), (x, AY1 + 3.4, ET - 3.6), (x, AY1 + 6.0, ET - .6)], .55, "Vivant", 7, .4)
    m.garde([(-11.8, AY1 + .8), (-11.8, AY1 + 6.2), (11.8, AY1 + 6.2), (11.8, AY1 + .8)], ET, 4.2)
    for x in (-22.4, 22.4):
        m.jarre(x * .84, 12.0, AZ, 1.3, 2.8, "Terre", False)
        m.liane([(x * 1.0, 13.0, -3), (x * 1.04, 11.0, 14), (x * .96, 7.0, 22), (x * .76, 4.0, 25)], 1.2, "Vivant", 8, .5)
        m.feuillettes((x * .96, 7.0, 22.5), 34, 1.4, 2.1)
        m.bloc(x * 1.0, 12.8, -3, 14, 2.0, 2.0)
    m.point("seuil", 0, -13.0, AZ), m.point("veranda", -12.0, -12.4, AZ)


@modele("auberge_feuillancre_interieur", "Salle de l'auberge (comptoir, tables, tableau des contrats aux feuillets vierges), escalier, chambres-hamacs.",
        dict(DEDANS), groupe="auberge_feuillancre", visitable=True, emprise=(44, 34), tri=36000, pieces=8, lods=(1,))
def auberge_int(m):
    x0, x1, y0, y1 = -AX + .8, AX - .8, AY0 + .8, AY1 - .8
    z = AZ + .06
    m.bx("Sol", x0, y0, z - .16, x1 - x0, y1 - y0, .18)
    for i in range(1, 13):
        m.bx("Wood", x0, y0 + i * 1.6, z - .02, x1 - x0, .06, .05)
    trou = (-AX + .8, -11.0, -5.0, 8.0)
    m.plafond(x0, x1, y0, y1, ET, 5.2, .8, cle="Sol", trou=trou)
    # escalier le long du mur ouest
    a, b = Vector((-13.6, -8.0, z)), Vector((-13.6, 8.2, ET))
    n = 15
    for i in range(n):
        y, zz = lerp(a.y, b.y, i / n), lerp(z, ET, (i + 1) / n)
        m.bx("WoodB", -15.8, y - .2, zz - .3, 4.4, 1.3, .3, .02)
    for x in (-15.9, -11.5):
        m.culm((x, -8.2, z + .2), (x, 8.4, ET - .3), .35, "BambouV", 4, 6)
    m.col_rampe((-13.6, -8.4, z), (-13.6, 8.2, ET), 4.4)
    m.culm((-11.3, -8.0, z), (-11.3, -8.0, z + 4), .3, "Bambou", 1), m.culm((-11.3, -8.0, z + 4), (-11.3, 8.0, ET + 3.8), .25, "Vivant", 4)
    for i in range(1, 6):
        y, zz = lerp(-8.0, 8.0, i / 6), lerp(z, ET, i / 6)
        m.culm((-11.3, y, zz), (-11.3, y, zz + 3.9), .18, "Bambou", 1, 5)
    m.garde([(-10.7, 8.0), (-10.7, -5.2), (-15.8, -5.2)], ET, 3.6)
    # comptoir au fond à droite
    m.bc("Vannerie", 9.0, 6.0, z + 1.6, 9.0, 1.8, 3.2), m.bc("WoodB", 9.0, 5.9, z + 3.35, 9.8, 2.6, .35), m.bloc(9.0, 6.0, z, z + 3.6, 9.4, 2.4)
    for i in range(12):
        m.culm((4.7 + i * .78, 5.0, z), (4.7 + i * .78, 5.0, z + 3.1), .34, "Bambou" if i % 3 else "BambouV", 1, 5)
    for i, c in enumerate(("Terre", "Turquoise", "Safran", "Terre")):
        m.jarre(6.0 + i * 1.9, 5.9, z + 3.5, .45, .9, c, False, False)
    for zz in (5.0, 7.6):
        m.bc("WoodB", 9.0, y1 - .7, zz, 10.0, 1.2, .25)
        for i in range(8):
            m.jarre(4.8 + i * 1.2, y1 - .7, zz + .12, m.u(.32, .5), m.u(.7, 1.3), ("Terre", "Indigo", "Turquoise", "Violet")[i % 4], False, False)
    for x, y in ((-2.6, 2.6), (-3.6, -5.0), (10.8, -4.0)):
        m.tour("WoodB", [(2.0, z + 2.6), (2.1, z + 2.95), (.02, z + 3.0)], 14, x, y)
        m.culm((x, y, z), (x, y, z + 2.7), .6, "Vivant", 1, 7), m.bloc(x, y, z, z + 3, 3.6, 3.6)
        m.jarre(x + .4, y + .2, z + 3.0, .35, .8, "Turquoise", False, False), m.tour("Terre", [(.3, 0), (.55, .3), (.02, .2)], 8, x - .8, y - .4, z + 3.0)
        for i, c in enumerate(("Rouge", "Safran", "Violet")):
            w = TAU * i / 3 + x
            px, py = x + 3.2 * math.cos(w), y + 3.2 * math.sin(w)
            m.tour(c, [(.75, z + 1.3), (.95, z + 1.65), (.02, z + 1.75)], 10, px, py)
            m.culm((px, py, z), (px, py, z + 1.4), .4, "Bambou", 0, 6), m.bloc(px, py, z, z + 1.7, 1.4, 1.4)
    # tableau des contrats sur le mur est
    m.bc("Wood", x1 - .35, -1.0, z + 5.6, .3, 9.0, 5.4), m.bc("Vannerie", x1 - .55, -1.0, z + 5.6, .2, 8.2, 4.6)
    for i in range(3):
        for j in range(2):
            yy, zz = -3.8 + i * 2.8 + m.u(-.3, .3), z + 4.4 + j * 2.3 + m.u(-.2, .2)
            m.bc("Parchemin", x1 - .72, yy, zz, .08, 1.8, 1.7, 0, .06), m.bc("Rouge", x1 - .82, yy, zz + .7, .12, .28, .28)
    m.point("contrats", x1 - 2.6, -1.0, z)
    m.bx("Indigo", -7.0, -8.0, z, 13.0, 4.0, .1), m.bx("Safran", -6.4, -7.4, z + .02, 11.8, 2.8, .1)
    m.lampe_resine(0, -2.0, ET - 1.2, 2.6, 26, 1.4, 1.5), m.lampe_resine(9.0, 3.6, ET - 1.2, 2.2, 18, 1.0), m.lampe_resine(-7.0, 6.0, ET - 1.2, 2.2, 18, 1.0)
    # étage : quatre hamacs sur poteaux, cloisons de toile
    for x, y, c in ((11.0, -5.0, "Rouge"), (11.0, 5.0, "Turquoise"), (-3.0, -5.4, "Safran"), (-3.0, 4.0, "Violet")):
        for s in (-1, 1):
            m.culm((x + s * 3.8, y, ET), (x + s * 3.8, y, ET + 6.0), .35, "BambouV", 1, 6), m.bloc(x + s * 3.8, y, ET, ET + 6, .7, .7)
        pts = [(x - 3.3 + 6.6 * j / 8, y + (i / 4 - .5) * 3.2 * (.25 + .75 * math.sin(math.pi * j / 8)), ET + 4.0 - 2.0 * math.sin(math.pi * j / 8) + abs(i / 4 - .5) * 1.2 * math.sin(math.pi * j / 8)) for j in range(9) for i in range(5)]
        m.toile(c, pts, [(j * 5 + i, (j + 1) * 5 + i, (j + 1) * 5 + i + 1, j * 5 + i + 1) for j in range(8) for i in range(4)], .16)
        for s in (-1, 1):
            m.liane([(x + s * 3.3, y, ET + 4.0), (x + s * 3.8, y, ET + 5.0)], .1, "Osier", 4)
        m.tour("Osier", [(.8, ET), (1.1, ET + 1.3), (.9, ET + 1.35)], 8, x + 5.0, y - 1.6), m.bloc(x + 5.0, y - 1.6, ET, ET + 1.4, 2, 2)
    for x, c in ((3.8, "SoieB"), (4.6, "Soie")):
        m.etoffe(x, -5.0 if c == "SoieB" else 5.4, HAUTE - 1.4, 8.0, 9.6, c, 90, 4, .35)
        m.culm((x, -9.0 if c == "SoieB" else 1.4, HAUTE - 1.4), (x, -1.0 if c == "SoieB" else 9.4, HAUTE - 1.4), .2, "Vivant", 1, 5)
    m.lampe_resine(4.0, 1.0, HAUTE - .4, 2.0, 24, 1.2, 1.3), m.lampe_resine(-8.0, -6.0, HAUTE - .4, 1.8, 18)
    m.point("entree", 0, -7.0, z), m.point("comptoir", 9.0, 3.0, z), m.point("table", 4.0, -2.0, z), m.point("etage", -13.6, 9.6, ET), m.point("hamacs", 3.0, 0.0, ET), m.point("balcon", 0, AY1 + 3.6, ET)


# ------------------------------------------------------------------------------------------------- halle aux encres
@modele("halle_aux_encres", "Halle ouverte sous une nervure de feuille géante : étals, flacons d'encre pendus, coffre de ville dans une cosse de fer.",
        dict(BASE), visitable=True, emprise=(62.4, 36.4), **dict(GRAND, tri=55000))
def halle(m):
    Z = 1.0
    m.plancher_bas(-30.0, 30.0, -15.6, 17.0, Z, False)
    for x in (-28, -14, 0, 14, 28):
        for y in (-14.6, 0, 16.0):
            m.culm((x, y, -3), (x, y, Z - .4), .7, "Vivant", 1)
    for y in (-16.3,):
        m.bx("WoodB", -9.0, y - .7, -3, 18.0, 1.45, 3.5, .02), m.bloc(0, y, -1, .5, 18.0, 1.45)

    def zn(x):
        return 34.2 - 7.0 * (abs(x) / 31.0) ** 2.2

    def demi(x):
        return 17.6 * max(.06, 1 - (abs(x) / 31.6) ** 3.2) ** .55

    def zf(x, v):
        return zn(x) - 12.5 * abs(v) ** 1.6 + .5 * math.sin(x * .55) * abs(v)
    f = lambda u, v: (lerp(-30.6, 30.6, u), v * demi(lerp(-30.6, 30.6, u)), zf(lerp(-30.6, 30.6, u), v))
    m.limbe(f, None, "Palme", "PalmeC", 26, 7, .55, 11, False, .07, 1.1)
    m._col_surface(lambda s, v: f(v, 2 * s - 1), 5, 8, 1.0)
    m.liane([(-31.0, 0, zn(31) - 1), (-24, 0, zn(24) - 1.4), (-8, 0, zn(8) - 1.4), (8, 0, zn(8) - 1.4), (24, 0, zn(24) - 1.4), (31.0, 0, zn(31) - 1)], 1.0, "Vivant", 9, .8)
    for x in (-27.0, -13.5, 0, 13.5, 27.0):                       # arches et poteaux
        v = .82
        for s in (-1, 1):
            y = s * demi(x) * v
            h = zf(x, v) - .7
            m.culm((x, y, Z - .4), (x, y, h), .8, "BambouV", 3, 8), m.bloc(x, y, Z, h, 1.5, 1.5)
            m.liane([(x, y, h - 5), (x, y * .7, zf(x, .57) - .9), (x, y * .3, zf(x, .25) - .9), (x, 0, zn(x) - 1.6)], .55, "Vivant", 7, .4)
    # écrans de vannerie au fond, entre les poteaux
    for x in (-20.25, 20.25):
        y = demi(x) * .82
        m.bc("Vannerie", x, y, Z + 4.0, 12.4, .5, 8.0), m.bloc(x, y, Z, Z + 8.0, 12.4, .6)
        for i in range(10):
            m.culm((x - 5.6 + i * 1.24, y - .4, Z), (x - 5.6 + i * 1.24, y - .4, Z + 8.4), .42, "Bambou", 2, 5)
        m.etoffe(x, y - 1.0, Z + 12.6, 9.0, 4.4, TEINTURES[int(x > 0) * 2], 0, 4, .25)
        m.culm((x - 5.6, y - 1.0, Z + 12.7), (x + 5.6, y - 1.0, Z + 12.7), .25, "Vivant", 2)
    # étals : table, auvent de toile, flacons et liasses
    for k, (x, y, rz) in enumerate(((-20.5, -7.0, 0), (-8.0, -8.2, 0), (13.5, -8.0, 0), (-21.5, 6.5, 180), (21.5, 4.5, 90), (-8.5, 7.5, 180))):
        with m.a(x, y, Z, rz):
            m.bc("WoodB", 0, 0, 2.7, 7.0, 3.2, .35), m.bc("Vannerie", 0, .9, 1.3, 6.4, .3, 2.6), m.bloc(0, 0, 0, 2.9, 7.0, 3.2)
            for sx in (-3.2, 3.2):
                for sy in (-1.3, 1.3):
                    m.culm((sx, sy, 0), (sx, sy, 2.6), .28, "BambouV", 0, 6)
            m.etoffe(0, -1.7, 2.6, 6.8, 1.9, TEINTURES[k % 5], 0, 4, .15)
            for i in range(9):
                px = -2.9 + i * .72
                c = FIOLES[(i + k) % 4]
                h = m.u(.6, 1.2)
                m.tour(c, [(.24, 0), (.3, h * .6), (.1, h * .8), (.12, h)], 6, px, m.u(-.8, .2), 2.9)
            for i in range(3):
                m.bc("Parchemin", -2.0 + i * 1.9, .95, 3.0 + .05 * i, 1.3, .9, .35, m.u(-15, 15))
    # flacons pendus qui colorent la lumière
    for i in range(34):
        x, y = m.u(-25, 25), m.u(-10, 10)
        top = zf(x, y / demi(x)) - .5
        zz = m.u(14.0, 20.0)
        m.liane([(x, y, top), (x, y, zz + 1.5)], .05, "Osier", 3)
        with m.a(x, y, zz):
            m.tour(FIOLES[i % 4], [(.05, 0), (.62, .2), (.7, .7), (.22, 1.2), (.26, 1.55)], 8)
    for x, y, c in ((-15, 0, (255, 130, 160)), (0, -5, (255, 200, 120)), (15, 0, (140, 200, 255)), (0, 9, (190, 150, 255))):
        m.lumiere(x, y, 15, 30, 1.0, c)
    for x in (-20.0, -7.0, 7.0, 20.0):
        m.lampe_resine(x, -demi(x) * .7, zf(x, .7) - .8, 4.0, 18, 1.0, 1.3)
    # coffre de ville dans sa cosse de fer
    with m.a(4.0, 9.5, Z):
        m.tour("WoodB", [(4.4, 0), (4.2, .5), (.02, .55)], 16)
        with m.a(0, 0, .5):
            m.tour("Fer", [(.6, 0), (2.5, 1.0), (3.1, 3.0), (2.8, 5.2), (1.6, 7.0), (.2, 8.4)], 16)
            for i in range(6):
                a = TAU * i / 6
                m.liane([(r * math.cos(a), r * math.sin(a), h) for r, h in ((.6, 0), (2.62, 1.0), (3.25, 3.0), (2.94, 5.2), (1.72, 7.0), (.3, 8.5))], .2, "Trim", 4)
            for h, r in ((1.6, 2.95), (4.6, 3.05)):
                m.anneau("Trim", (0, 0, h), r, .22, 20, 4)
            m.bc("Wood", 0, -3.0, 2.8, 2.6, .4, 3.0), m.bc("Fer", 0, -3.25, 2.8, 2.1, .2, 2.5), m.anneau("Safran", (0, -3.45, 2.8), .55, .13, 10, 4, "Y")
        m.bloc(0, 0, 0, 8.6, 6.0, 6.0)
    for x, y in ((26.0, -10.0), (-27.0, -1.0), (25.6, 11.0)):
        m.jarre(x, y, Z, 1.2, 2.6, "Terre", False), m.jarre(x - 2.2, y + .6, Z, .8, 1.7, "Indigo", False)
    m.garde([(-29.7, -8.0), (-29.7, 16.7), (29.7, 16.7), (29.7, -8.0)], Z)
    m.point("entree", 0, -12.0, Z), m.point("coffre", 4.0, 4.2, Z), m.point("marche", -14.0, -2.0, Z), m.point("etal_est", 16.0, 1.0, Z)


# ------------------------------------------------------------------------------------------------- liaisons
PZ = 4.0                      # dessus de tous les tabliers de liaison ; la base (z = 0) est le bas du filet
GH = 5.0                      # garde-corps


def rambarde_liane(m, a, b, z=PZ):
    """Garde-corps de 5 : montants de bambou, deux lianes d'acier, croisillons de corde."""
    a, b = Vector((*a, 0)), Vector((*b, 0))
    L = (b - a).length
    n = max(1, round(L / 4.0))
    for i in range(n + 1):
        p = a.lerp(b, i / n)
        m.culm((p.x, p.y, z - 1.2), (p.x, p.y, z + GH + .2), .28, "BambouV", 1, 6)
    for i in range(n):
        p, q = a.lerp(b, i / n), a.lerp(b, (i + 1) / n)
        if not m.lod:
            m.liane([(p.x, p.y, z + .2), (q.x, q.y, z + GH - .6)], .08, "Osier", 3)
            m.liane([(q.x, q.y, z + .2), (p.x, p.y, z + GH - .6)], .08, "Osier", 3)
    for q, r in ((GH, .24), (GH * .55, .13), (.1, .13)):
        m.culm((a.x, a.y, z + q), (b.x, b.y, z + q), r, "Osier", 0, 5)
    c, d = (a + b) / 2, b - a
    m.col((c.x, c.y, z + GH / 2), (L + .2, .5, GH), math.degrees(math.atan2(d.y, d.x)))


def passerelle(m, w, L=32.0):
    h = w / 2
    m.tablier(-h, h, -L / 2, L / 2, PZ, "X", 1.6, solives=False, col=False, rives=False, jeu=.1)
    for x in (-h + .6, h - .6):                                   # câbles porteurs
        m.culm((x, -L / 2, PZ - .75), (x, L / 2, PZ - .75), .42, "Osier", 0, 7)
    for k in range(int(L / 8) + 1):
        y = -L / 2 + .5 + k * (L - 1) / int(L / 8)
        m.culm((-h - .2, y, PZ - .55), (h + .2, y, PZ - .55), .3, "Vivant", 0, 6)
    if not m.lod:                                                 # filet dessous
        nx, ny = max(2, round(w / 3)), int(L / 4)
        P = lambda i, j: (lerp(-h, h, i / nx), -L / 2 + L * j / ny, PZ - 1.0 - 3.0 * math.sin(math.pi * i / nx))
        for i in range(nx + 1):
            m.liane([P(i, 0), P(i, ny)], .09, "Osier", 3)
        for j in range(ny + 1):
            m.liane([P(i, j) for i in range(nx + 1)], .09, "Osier", 3)
    m.bloc(0, 0, PZ - 1, PZ, w, L)
    for s in (-1, 1):
        rambarde_liane(m, (s * (h + .15), -L / 2), (s * (h + .15), L / 2))
        for y in (-L / 4, L / 4):
            m.feuillettes((s * (h + .5), y, PZ + .1), 7, .9, 1.6, ("Palme", "PalmeC"), True)
        m.lampe_resine(s * (h - .4), -L / 2 + .6, PZ + GH, .2, 12, .9, .8)
    m.raccord(0, -L / 2, PZ, 270), m.raccord(0, L / 2, PZ, 90)
    for q in m.raccords:
        q["largeur"] = w


@modele("feuillancre_passerelle_18", "Module droit de passerelle large de 18, long de 32 : bout à bout sur les raccords. Tablier à z = 4, base = bas du filet.",
        dict(BASE), emprise=(21, 32.6), **dict(GRAND, tri=16000))
def passerelle_18(m):
    passerelle(m, 18.0)


@modele("feuillancre_passerelle_6", "Module droit de fil large de 6, long de 32. Tablier à z = 4.", dict(BASE), emprise=(9, 32.6), **dict(GRAND, tri=12000))
def passerelle_6(m):
    passerelle(m, 6.0)


COTE = 24.0
AP = COTE / 2 / math.tan(math.pi / 8)      # apothème : 28,97
TROU = 14.0


def bouchon(ouverture):
    """Ferme un côté cardinal (18 de large) : en entier, ou en laissant un passage (6)."""
    def f(v):
        v.pieces = dict(v.pieces)
        for a, b in ([(-9.0, 9.0)] if not ouverture else [(-9.0, -ouverture / 2 - .15), (ouverture / 2 + .15, 9.0)]):
            rambarde_liane(v, (a, 0), (b, 0), 0.0)
    return f


@modele("feuillancre_plancher", "Plancher octogonal autour d'un tronc (trou de 28), côtés de 24. Quatre côtés cardinaux ouverts sur 18 (raccords), diagonales closes. "
        "Bouchons à part pour un raccord inutilisé ou pour un fil de 6. Tablier à z = 4.", dict(BASE), emprise=(58.6, 58.6), **dict(GRAND, tri=24000))
def plancher(m):
    R = AP / math.cos(math.pi / 8)
    som = [(R * math.cos(math.pi / 8 + i * math.pi / 4), R * math.sin(math.pi / 8 + i * math.pi / 4)) for i in range(8)]
    r2 = TROU / math.cos(math.pi / 8)
    dedans = [(x * r2 / R, y * r2 / R) for x, y in som]
    for i in range(8):
        a, b, c, d = som[i - 1], som[i], dedans[i], dedans[i - 1]     # côté i : d'azimut i * 45
        P = lambda u, v: (lerp(lerp(a[0], b[0], u), lerp(d[0], c[0], u), v), lerp(lerp(a[1], b[1], u), lerp(d[1], c[1], u), v))
        n = 4 if m.lod else 9
        for k in range(n):                                        # planches en anneau
            q = [P(0, k / n + .004), P(1, k / n + .004), P(1, (k + 1) / n - .004), P(0, (k + 1) / n - .004)]
            dz = m.u(-.03, 0)
            m.hexa("Sol" if k % 3 else "WoodB", [(*p, PZ - .45) for p in q], [(*p, PZ + dz) for p in q])
        az = math.radians(i * 45)
        with m.a(0, 0, 0, i * 45):
            m.bloc((AP + TROU) / 2, 0, PZ - 1, PZ, AP - TROU, COTE * (AP + TROU) / 2 / AP + .6)
        cs, sn = math.cos(az), math.sin(az)
        m.culm((a[0] * .99, a[1] * .99, PZ - .9), (b[0] * .99, b[1] * .99, PZ - .9), .55, "Vivant", 0, 7)
        m.culm((d[0], d[1], PZ - .9), (c[0], c[1], PZ - .9), .5, "Vivant", 0, 6)
        m.culm((d[0] * .98, d[1] * .98, PZ - 1.3), (a[0] * .98, a[1] * .98, PZ - 1.3), .5, "Vivant", 0, 6)
        m.liane([(12.0 * cs, 12.0 * sn, .4), (18 * cs, 18 * sn, 2.2), ((AP - 1) * cs, (AP - 1) * sn, PZ - 1.0)], .9, "Vivant", 7, .5)
        rambarde_liane(m, (d[0] * 1.015, d[1] * 1.015), (c[0] * 1.015, c[1] * 1.015))
        if i % 2:                                                 # diagonales closes
            rambarde_liane(m, (a[0] * .99, a[1] * .99), (b[0] * .99, b[1] * .99))
            m.feuillettes(((AP - .2) * cs, (AP - .2) * sn, PZ - .4), 14, 2.0, 2.4, ("Palme", "PalmeC"), True)
            m.lampe_resine((AP - .9) * cs, (AP - .9) * sn, PZ + GH, .3, 14, .9, .8)
        else:                                                     # côtés ouverts : bouts de garde-corps jusqu'à 18
            with m.a(0, 0, 0, i * 45):
                for s in (-1, 1):
                    rambarde_liane(m, (AP - .3, s * 9.15), (AP - .3, s * (COTE / 2 - .1)))
            m.raccord(AP * cs, AP * sn, PZ, i * 45)
    for q in m.raccords:
        q["largeur"] = 18.0
    for nom, ouv in (("bouchon", 0), ("bouchon_6", 6.0)):
        g = [(-9.0, 9.0)] if not ouv else [(-9.0, -3.15), (3.15, 9.0)]
        ang = 90 if not ouv else 180
        c, s = math.cos(math.radians(ang)), math.sin(math.radians(ang))
        m.mobile(nom, bouchon(ouv), round((AP - .3) * c, 3), round((AP - .3) * s, 3), PZ, ang + 90,
                 usage="à poser au milieu de tout côté cardinal (rot_z = azimut du côté + 90) : " + ("côté sans passerelle" if not ouv else "côté qui reçoit un fil de 6"),
                 collisions=[dict(centre=[(a + b) / 2, 0, GH / 2], taille=[b - a, .5, GH]) for a, b in g])
    m.point("centre_passage", 0, -(AP - 6), PZ)


# ------------------------------------------------------------------------------------------------- planche
PL.VUES["2"] = (3, [("arbre_pilier_a", "loin_", False), ("arbre_pilier_b", "loin_", False), ("arbre_pilier_c", "loin_", False),
                    ("auberge_feuillancre", "pied", False), ("auberge_feuillancre", "dos", False), ("halle_aux_encres", "pied", False),
                    ("auberge_feuillancre_interieur", "cam:-4;-8.6;9;5;5;5;16", False), ("auberge_feuillancre_interieur", "cam:15;-8;24;-4;3;18;15", False), ("halle_aux_encres", "cam:-17;-19;8;3;3;9;20", False),
                    ("feuillancre_passerelle_18", "biais", False), ("feuillancre_plancher", "haut_", False), ("arbre_pilier_b", "cam:-13;-40;8;0;-10;9;28", True)])
TEMOINS = F.TEMOINS
TEMOINS["halle_aux_encres"] = (-3.0, -11.0, 1.0)
_composer = PL.composer


def _comp(lot, vue):
    vue.__globals__["ANGLES"].update(loin_=(-25, 4, 1.05), haut_=(-24, 40, 1.15))
    _composer(lot, vue)


PL.composer = _comp
