"""Feuillancre, lot 3 : la Fleur-Mère (quatre états), l'atelier d'Ombeline, l'écurie des racines, la forge du sol, le guet de la tige
et la maison étreinte. Formes et matières dans feuillancre_lot1.py et lot2.py.

sh tools/blender/file4.sh art/blender/carte/feuillancre_lot3.py -- [--only a,b]
sh tools/blender/file4.sh art/blender/carte/feuillancre_lot3.py -- --planche 3 | --marche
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
        sys.argv += (["--"] if "--" not in sys.argv else []) + ["--lot", "3"]
    runpy.run_path(os.path.join(ICI, "feuillancre_lot1.py"), run_name="__main__")

import hautepine_outils as H  # noqa: E402
import hautepine_planches as PL  # noqa: E402
import hautepine_socle as S  # noqa: E402
from hautepine_socle import TAU, Matrix, Vector, cote, lerp, noise  # noqa: E402
import feuillancre_lot1 as F  # noqa: E402
import feuillancre_lot2 as F2  # noqa: E402
from feuillancre_lot1 import BASE, DEDANS, HP, LP, TEINTURES, degrade, forme, interp, melange  # noqa: E402

MODELES, modele = H.catalogue()
for k_, v_ in {
    "Petale": ((236, 96, 172), "SmoothPlastic", None, "pétales extérieurs", "Divers"),
    "PetaleB": ((248, 140, 196), "SmoothPlastic", None, "pétales intérieurs", "Accent"),
    "Tige": ((86, 126, 54), "Wood", None, "tige de la fleur", "Wood"),
    "Ardoise": ((104, 116, 120), "Slate", "pierre_sombre", "lauzes", "Roof"),
    "Encre": ((44, 52, 104), "SmoothPlastic", None, "traits d'encre", "Trim"),
    "Foin": ((206, 176, 86), "Grass", "chaume", "foin", "Divers"),
}.items():
    S.MATIERES[k_] = v_[:4]
    S.PIECES[k_] = v_[4]
S.PIECES.update(Flamme="Glow", Braise="Glow")
S.MATIERE_PIECE.update(Glow=("Neon", None))
S.LIBRES.update(("Petale", "PetaleB", "Encre", "Foin"))
GRAND = dict(pieces=8, lods=(1, 2))


def ellipse(R, sy, a, cy=0.0):
    return R * math.cos(math.radians(a)), cy + R * sy * math.sin(math.radians(a))


# ------------------------------------------------------------------------------------------------- la Fleur-Mère
@forme
def petale(self, cle, az, r0, z0, lg, larg, e0, e1, creux=.28, teinte=((132, 20, 104), (236, 88, 170), (255, 214, 232)), ep=.5):
    """Pétale de l'azimut az : part de (r0, z0), longueur lg ; l'élévation passe de e0 à e1 (degrés)."""
    nu, nv = (10, 6) if not self.lod else (6, 2) if self.lod == 1 else (4, 2)
    a = math.radians(az)
    radial, lat = Vector((math.cos(a), math.sin(a), 0)), Vector((-math.sin(a), math.cos(a), 0))
    p = radial * r0 + Vector((0, 0, z0))
    axe = []
    for i in range(nu + 1):
        e = math.radians(lerp(e0, e1, i / nu))
        d = radial * math.cos(e) + Vector((0, 0, math.sin(e)))
        axe.append((p.copy(), d))
        p += d * lg / nu
    pts, cols = [], []
    for j in range(nv + 1):
        v = 2 * j / nv - 1
        for i, (q, d) in enumerate(axe):
            u = i / nu
            w = larg / 2 * max(.07, math.sin(math.pi * min(.985, .08 + .91 * u))) ** .7
            dedans = d.cross(lat).normalized()
            if dedans.dot(-radial * math.sin(math.radians(lerp(e0, e1, u))) + Vector((0, 0, math.cos(math.radians(lerp(e0, e1, u)))))) < 0:
                dedans = -dedans
            onde = .35 * math.sin(u * 13 + az) * abs(v) ** 3
            pts.append(tuple(q + lat * (v * w) + dedans * (creux * w * v * v + onde)))
            c = melange(teinte[0], teinte[1], u * 2.2) if u < .45 else melange(teinte[1], teinte[2], (u - .45) / .55)
            if j == nv // 2:
                c = tuple(x * .72 for x in c)                        # nervure médiane
            elif nv > 4 and j in (1, nv - 1):
                c = tuple(x * .88 for x in c)
            elif j in (0, nv):
                c = melange(c, (255, 232, 240), .35)
            cols.append(c)
    k = nu + 1
    faces = [(j * k + i, j * k + i + 1, (j + 1) * k + i + 1, (j + 1) * k + i) for j in range(nv) for i in range(nu)]
    vs = self.toile(cle, pts, faces, ep)
    self.teinter(vs, cle, cols * 2)


def fleur(m, etat):
    """Tige, racines, grandes feuilles, réceptacle ; corolle selon l'état (1 bouton, 2 entrouverte, 3 ouverte, 4 épanouie)."""
    for i in range(7):                                           # racines
        a = TAU * i / 7 + .25
        c, s = math.cos(a), math.sin(a)
        b = a + .35
        m.liane([(4.0 * c, 4.0 * s, 10), (7.5 * c, 7.5 * s, 3.4), (13 * math.cos(b), 13 * math.sin(b), 1.0), (18.6 * math.cos(a), 18.6 * math.sin(a), -2.6)], 2.0, "Vivant", 9, .5)
        m.bloc(8 * c, 8 * s, -3, 5, 3, 3, math.degrees(a))
        m.coussin(11 * math.cos(a + .5), 11 * math.sin(a + .5), 0, m.u(1.6, 2.8))
    m.fut("Tige", [(0, 0, -3), (.9, 0, 10), (-.9, .5, 22), (0, 0, 33)], [7.2, 5.8, 5.2, 6.0], 16, 6, .09, 0, 1.0, 3.0, .14, "coupe", 1.6, False)
    for z0, z1 in ((-3, 10), (10, 22), (22, 36)):
        m.bloc(0, 0, z0, z1, 10, 10), m.bloc(0, 0, z0, z1, 10, 10, 45)
    for k in range(2):                                           # lianes en spirale
        m.liane([((6.6 - z * .012) * math.cos(k * math.pi + z * .17), (6.6 - z * .012) * math.sin(k * math.pi + z * .17), z) for z in range(0, 37, 3)], .65, "Vivant", 6, .4)
    for i in range(6):                                           # grandes feuilles de la tige
        a = TAU * i / 6 + .5
        z0 = 9 + (i % 3) * 5.5
        d, lat = Vector((math.cos(a), math.sin(a), 0)), Vector((-math.sin(a), math.cos(a), 0))

        def f(u, v, d=d, lat=lat, z0=z0):
            w = 4.6 * max(.04, math.sin(math.pi * min(.98, .07 + .9 * u))) ** .7
            p = d * (4.5 + 14.0 * u) + lat * (v * w)
            return p.x, p.y, z0 + 6.0 * math.sin(u * 2.3) - 1.4 * abs(v) - 2.0 * u * u
        m.limbe(f, None, ("Palme", "PalmeC", "PalmeT")[i % 3], None, 10, 3, .4, 4, False, .08, .45)
    m.tour("Tige", [(6.0, 32.0), (9.2, 36.0), (10.2, 39.0), (8.0, 40.4), (.05, 41.0)], 18, module=lambda a, t, z: 1 + .05 * math.sin(a * 9))
    for i in range(6):                                           # sépales
        ouv = {1: (25, 100), 2: (5, 62), 3: (-18, 22), 4: (-30, -2)}[etat]
        m.petale("Tige", i * 60 + 12, 8.6, 36.5, 17 if etat > 1 else 21, 9.0, *ouv, .3, ((52, 92, 40), (86, 136, 54), (170, 190, 80)), .55)
    corolles = {
        1: [("Petale", 6, 0, 8.6, 29, 15.0, 62, 132, .42), ("Petale", 6, 30, 7.2, 27.5, 13.5, 70, 134, .4), ("PetaleB", 5, 12, 4.6, 25, 11.0, 80, 120, .35)],
        2: [("Petale", 7, 0, 8.6, 34, 14.5, 30, 76, .34), ("Petale", 6, 26, 7.2, 33, 13.0, 52, 108, .35), ("PetaleB", 6, 8, 4.6, 29, 11.0, 74, 122, .35)],
        3: [("Petale", 8, 0, 8.6, 36, 15.0, 8, 34, .24), ("Petale", 8, 22, 7.4, 31, 13.0, 36, 64, .3), ("PetaleB", 7, 10, 5.2, 26, 10.0, 62, 96, .34)],
        4: [("Petale", 9, 0, 8.8, 39, 18.0, 30, 3, .18), ("Petale", 9, 20, 7.6, 31, 14.0, 52, 18, .22), ("PetaleB", 8, 8, 5.6, 25, 11.0, 72, 38, .26)],
    }[etat]
    for rang, (cle, n, dec, r0, lg, larg, e0, e1, creux) in enumerate(corolles):
        tein = ((132, 20, 104), (236, 88, 170), (255, 214, 232)) if rang < 2 else ((180, 40, 120), (250, 140, 190), (255, 232, 190))
        for i in range(n):
            m.petale(cle, dec + 360 * i / n, r0, 38.0 + rang * .7, lg * m.u(.96, 1.03), larg, e0 + m.u(-2, 2), e1 + m.u(-2, 2), creux, tein)
    if etat > 1:                                                 # cœur : disque et étamines lumineuses
        m.tour("Safran", [(5.6, 40.0), (5.0, 42.2), (2.6, 43.6), (.05, 44.0)], 16, module=lambda a, t, z: 1 + .08 * math.sin(a * 8))
        for i in range(14):
            a = TAU * i / 14 + m.u(-.1, .1)
            r = m.u(5.0, 8.5) if etat > 2 else m.u(2.0, 3.6)
            h = 66.6 if i % 4 == 0 else m.u(54, 63)
            tip = (r * math.cos(a), r * math.sin(a), h)
            m.liane([(2.4 * math.cos(a), 2.4 * math.sin(a), 42.0), (r * .55 * math.cos(a), r * .55 * math.sin(a), lerp(42, h, .65)), tip], .3, "Nervure", 4, .18)
            m.tour("Glow", [(.05, -1.1), (.75, -.4), (.65, .5), (.05, 1.3)], 6, *tip)
        m.lumiere(0, 0, 50, 60, 1.6, (255, 170, 200))
    for i in range(10):                                          # pollen et lueurs sur la tige
        a = TAU * i / 10
        m.tour("Glow", [(.05, -.5), (.4, 0), (.05, .55)], 6, 6.4 * math.cos(a), 6.4 * math.sin(a), 30 + 3 * math.sin(i * 2.1))
    m.point("pied", 0, -16, 0), m.point("lumiere_coeur", 0, 0, 48)


ETATS = (("fleur_mere", 1, "bouton fermé (état posé par défaut)"), ("fleur_mere_entrouverte", 2, "entrouverte"),
         ("fleur_mere_ouverte", 3, "ouverte"), ("fleur_mere_epanouie", 4, "Grande Floraison, 90 de large"))
for nom_, n_, txt_ in ETATS:
    modele(nom_, f"La Fleur-Mère, état {n_} sur 4 : {txt_}. Les quatre modèles ont la même origine et la même tige : on remplace l'un par l'autre.",
           dict(BASE, _ao=.32), sol=(-19, 19, -19, 19), emprise=(96, 96), **dict(GRAND, tri=40000))(lambda m, n=n_: fleur(m, n))


# ------------------------------------------------------------------------------------------------- l'atelier d'Ombeline
ACY, ASY, AR = -.6, .8, 16.6            # centre, aplatissement et rayon des murs


def motif(m, genre):
    """Dessin inventé, à l'encre, sur une feuille de 2 x 2,4 (plan XZ, face -Y) : feuille, spirale, graine ou constellation."""
    t = lambda pts, r=.07: m.liane([(x, -.1, z) for x, z in pts], r, "Encre", 4)
    if genre == 0:
        t([(0, -.9), (.05, .1), (0, .9)])
        for z in (-.4, .1, .5):
            t([(0, z), (.45, z + .35)], .05), t([(0, z), (-.45, z + .35)], .05)
    elif genre == 1:
        t([(.08 * i * math.cos(i * .9), .08 * i * math.sin(i * .9)) for i in range(11)])
    elif genre == 2:
        t([(.55 * math.cos(a), .75 * math.sin(a)) for a in [TAU * i / 9 for i in range(10)]])
        t([(0, -.75), (.2, 0), (0, .75)], .05)
    else:
        t([(-.6, -.6), (-.1, .1), (.6, -.1), (.2, .7)], .05)
        for x, z in ((-.6, -.6), (-.1, .1), (.6, -.1), (.2, .7)):
            m.tour("Encre", [(.02, -.14), (.15, 0), (.02, .14)], 6, x, -.1, z)


def dessin(m, x, y, z, rz, genre, e=1.0):
    with m.a(x, y, z, rz, None, e):
        m.bc("Parchemin", 0, 0, 0, 2.2, .1, 2.6)
        m.bc("Rouge", 0, -.08, 1.15, .3, .12, .3)
        if not m.lod:
            motif(m, genre)


@modele("atelier_ombeline", "Atelier rond autour d'un tronc creux, toit de grandes feuilles, lanterneau perché, large baie sur le vide à l'arrière. Intérieur à part.",
        dict(BASE, _pieces=dict(Nervure="Trim")), visitable=True, interieur="atelier_ombeline_interieur", emprise=(44.4, 38.4), **dict(GRAND, tri=45000))
def atelier(m):
    Z = 1.0
    m.plancher_bas(-20.0, 20.0, -16.0, 18.4, Z, False)
    for x in (-18, -6, 6, 18):
        for y in (-15, 1, 17.4):
            m.culm((x, y, -3), (x, y, Z - .4), .7, "Vivant", 1)
    R = lambda z: interp([(AR - .3, 0), (AR + .3, 8), (AR - .2, 18)], z)
    am = math.degrees(math.asin((LP / 2 + .05) / AR))
    ouv = [(270 - am, 270 + am, Z + 10.4), (56, 124, Z + 11.6)]
    m.coque(R, Z, 16.6, 1.0, ouv, "Vannerie", 36, 5, 0, ACY, ASY)
    F.porte_fleur(m, ACY - AR * ASY - .1, Z, True)
    for i in range(20):                                          # montants de bambou
        a = 18 * i + 9
        if abs((a - 270 + 180) % 360 - 180) < 22 or abs((a - 90 + 180) % 360 - 180) < 36:
            continue
        x, y = ellipse(AR + .45, ASY, a, ACY)
        m.culm((x, y, Z - .4), (x, y, 16.8), .55, "BambouV" if i % 3 == 0 else "Bambou", 2, 6)
    for z in (4.2, 12.6):
        for a0, a1 in ((125, 255), (285, 415)):
            m.liane([(*ellipse(AR + .9, ASY, a0 + (a1 - a0) * i / 14, ACY), z) for i in range(15)], .3, "Vivant", 5)
    for a in (205, 232, 308, 335, 180, 0, 148, 32):              # fenêtres
        x, y = ellipse(AR + .55, ASY, a, ACY)
        tx, ty = -math.sin(math.radians(a)), ASY * math.cos(math.radians(a))
        with m.a(x, y, 8.6, math.degrees(math.atan2(ty, tx))):
            m.bx("Glass", -1.3, -.55, -1.9, 2.6, .35, 3.8)
            m.anneau("Vivant", (0, -.6, 0), 2.25, .34, 4, 4, "Y", math.pi / 4, math.pi / 4 + TAU)
            m.culm((0, -.65, -1.6), (0, -.65, 1.6), .13, "Vivant", 0, 4), m.culm((-1.6, -.65, 0), (1.6, -.65, 0), .13, "Vivant", 0, 4)
    for x in (-7.2, 7.2):                                        # encadrement de la baie
        y = ellipse(AR, ASY, math.degrees(math.acos(x / AR)), ACY)[1]
        m.culm((x * 1.28, y + .6, Z), (x * 1.28, y + .2, 13.4), .65, "Vivant", 2, 8)
    # le grand toit : coque pleine sous douze feuilles qui descendent du tronc
    v = m.revolution("Vannerie", [(19.0, 15.4), (4.6, 28.0), (4.6, 29.0), (19.2, 16.2)], 28, 0, ACY, None, ASY)
    for i in range(12):
        a = TAU * (i + .5) / 12
        d, lat = Vector((math.cos(a), math.sin(a), 0)), Vector((-math.sin(a), math.cos(a), 0))

        def f(u, v_, d=d, lat=lat, i=i):
            r = lerp(4.4, 20.6, u)
            w = r * math.pi / 12 * 1.22 * max(.3, math.sin(math.pi * min(.93, .2 + .76 * u)) ** .45)
            p = d * r + lat * (v_ * w)
            return p.x, ACY + p.y * ASY, 30.2 - 14.6 * u ** .92 + (.45 if i % 2 else 0) - .7 * v_ * v_
        m.limbe(f, None, ("Palme", "PalmeC", "PalmeT", "PalmeC")[i % 4], None, 7, 2, .4, 2, False, .1, .45)
    for i in range(12):
        a0, a1 = 30 * i, 30 * i + 30
        m._pan_col((*ellipse(19.6, ASY, a0, ACY), 16.0), (*ellipse(19.6, ASY, a1, ACY), 16.0), (*ellipse(5.0, ASY, a1, ACY), 29.6), (*ellipse(5.0, ASY, a0, ACY), 29.6), 1.0, n=3)
    # tronc creux et lanterneau
    m.coque(lambda z: interp([(4.4, 0), (4.0, 20), (3.6, 34)], z), Z, 30.0, 1.0, [(236, 304, Z + 9)], "Vivant", 16, 5, 0, .8)
    T = lambda z: 7.4
    m.coque(T, 29.2, 37.0, .8, [], "Vannerie", 18, 2, 0, ACY, 1.0, False)
    for i in range(8):
        a = TAU * i / 8 + .3
        x, y = 7.7 * math.cos(a), ACY + 7.7 * math.sin(a)
        m.culm((x, y, 28.4), (x, y, 37.4), .45, "BambouV", 1, 6)
        with m.a(7.6 * math.cos(a + TAU / 16), ACY + 7.6 * math.sin(a + TAU / 16), 33.4, math.degrees(a + TAU / 16) + 90):
            m.bx("Glass", -1.0, -.4, -1.5, 2.0, .5, 3.0)
    with m.a(0, ACY):
        F2.chapeau(m, 11.5, 11.5, 36.4, 43.6)
    m.liane([(0, ACY, 41.6), (.6, ACY, 44.2), (-.4, ACY + .6, 46.2)], 1.1, "Vivant", 8, .35)
    for p in ((-.4, ACY + .6, 46.0), (2.4, ACY - 1.4, 44.4)):
        m.feuillettes(p, 40, 2.4, 3.0)
    for s in (-1, 1):                                            # branches extérieures et lianes
        m.liane([(s * 20.4, 6, -3), (s * 21.0, 5, 12), (s * 18.0, 3, 21), (s * 11.0, 1, 25)], 1.0, "Vivant", 8, .45)
        m.bloc(s * 20.6, 5.6, -3, 12, 1.8, 1.8)
    # perron, balcon arrière, lampes
    m.bx("WoodB", -5.0, -17.4, -3, 10.0, 1.45, 3.5, .02), m.bloc(0, -16.7, -1, .5, 10.0, 1.45)
    m.garde([(-5.2, -15.6), (-19.6, -15.6), (-19.6, 18.0), (19.6, 18.0), (19.6, -15.6), (5.2, -15.6)], Z)
    for x in (-6.4, 6.4):
        m.lampe_resine(x, -15.6, 12.6, 1.4, 16)
        m.liane([(x, -15.6, Z), (x, -15.8, 12.8), (x * .9, -14.0, 14.6)], .35, "Vivant", 6)
    for x, c in ((-13.0, "Indigo"), (13.0, "Violet")):
        y = -13.0
        m.culm((x - 2.6, y, 13.4), (x + 2.6, y, 13.4), .2, "Vivant", 0, 5)
        for i in range(3):
            dessin(m, x - 1.8 + i * 1.8, y - .2, 11.9, 0, (i + (x > 0)) % 4, .75)
    m.jarre(-15.4, -12.6, Z, 1.2, 2.6, "Indigo", False), m.jarre(15.6, -12.4, Z, 1.0, 2.2, "Terre", False)
    m.point("seuil", 0, -15.0, Z), m.point("balcon", 0, 15.0, Z)


@modele("atelier_ombeline_interieur", "Atelier : tronc creux aux rouleaux, deux presses à feuilles, murs couverts de dessins, grande table face au vide.",
        dict(DEDANS), groupe="atelier_ombeline", visitable=True, emprise=(36, 30), tri=30000, pieces=8, lods=(1,))
def atelier_int(m):
    z = 1.06
    m.revolution("Sol", [(AR - .8, z - .2), (AR - .8, z), (4.2, z), (4.2, z - .2)], 32, 0, ACY, None, ASY)
    for i in range(14):
        a = TAU * i / 14
        m.liane([(4.6 * math.cos(a), ACY + 4.6 * math.sin(a) * ASY, z), ((AR - 1) * math.cos(a), ACY + (AR - 1) * math.sin(a) * ASY, z)], .05, "Wood", 3)
        m.liane([((AR - .9) * math.cos(a), ACY + (AR - .9) * math.sin(a) * ASY, 15.6), (10 * math.cos(a), ACY + 10 * math.sin(a) * ASY, 21.0), (4.2 * math.cos(a), .8 + 4.2 * math.sin(a), 26.4)], .32, "Vivant", 5)
    for zz in (2.6, 4.4, 6.2):                                   # rouleaux dans le tronc
        m.tour("WoodB", [(3.0, zz), (3.0, zz + .25), (.05, zz + .25)], 12, 0, .8)
        for i in range(5):
            x = -1.8 + i * .9
            m.culm((x, -.4, zz + .65), (x, 1.8, zz + .65), .38, ("Parchemin", "Safran", "Parchemin", "Turquoise", "Parchemin")[i], 0, 7)
    # dessins sur les murs
    k = 0
    for a in (148, 160, 172, 184, 196, 208, 220, 232, 308, 320, 332, 344, 356, 8, 20, 32):
        for zz in (5.2, 8.4, 11.6):
            if (k * 7) % 11 == 3:
                k += 1
                continue
            x, y = ellipse(AR - 1.25, ASY, a + m.u(-1.5, 1.5), ACY)
            tx, ty = -math.sin(math.radians(a)), ASY * math.cos(math.radians(a))
            dessin(m, x, y, zz + m.u(-.3, .3), math.degrees(math.atan2(ty, tx)), k % 4, m.u(.85, 1.15))
            k += 1
    # grande table face à la baie
    m.bc("WoodB", 0, 7.4, z + 2.9, 9.0, 3.4, .45), m.bloc(0, 7.4, z, z + 3.1, 9.0, 3.4)
    for sx in (-3.9, 3.9):
        for sy in (-1.1, 1.1):
            m.culm((sx, 7.4 + sy, z), (sx, 7.4 + sy, z + 2.7), .42, "Vivant", 1, 7)
    for i, (x, y, rz) in enumerate(((-2.9, 7.2, 12), (-.2, 7.6, -8), (2.4, 7.1, 4))):
        with m.a(x, y, z + 3.15, rz, Matrix.Rotation(-math.pi / 2, 4, "X")):
            m.bc("Parchemin", 0, 0, 0, 2.2, .08, 2.6)
            motif(m, i)
    for i, c in enumerate(("Indigo", "Rouge", "Turquoise", "Violet")):
        m.jarre(3.1 + i * .35, 6.5 + (i % 2) * 1.5, z + 3.12, .35, .8, c, False, False)
    m.culm((-3.8, 8.4, z + 3.2), (-3.4, 7.2, z + 3.3), .07, "Vivant", 0, 4)
    m.tour("Rouge", [(1.0, z + 1.4), (1.2, z + 1.75), (.02, z + 1.85)], 10, 0, 4.8), m.culm((0, 4.8, z), (0, 4.8, z + 1.5), .5, "Bambou", 0, 6), m.bloc(0, 4.8, z, z + 1.8, 2, 2)
    # deux presses à feuilles
    for x, y in ((-11.0, .4), (11.0, .4)):
        with m.a(x, y, z):
            m.bc("Wood", 0, 0, .9, 4.2, 3.2, 1.8), m.bc("WoodB", 0, 0, 2.0, 4.6, 3.6, .4)
            for i in range(5):
                m.bc("Parchemin" if i % 2 else "PalmeC", 0, 0, 2.3 + i * .16, 3.4, 2.6, .15)
            m.bc("WoodB", 0, 0, 3.4, 4.0, 3.0, .45)
            for s in (-1, 1):
                m.culm((s * 2.0, 0, 1.6), (s * 2.0, 0, 6.6), .3, "Vivant", 1, 7)
            m.bc("Wood", 0, 0, 6.6, 4.8, .9, .7)
            m.culm((0, 0, 3.5), (0, 0, 7.8), .28, "Bambou", 5, 8)
            m.culm((-1.7, 0, 7.7), (1.7, 0, 7.7), .18, "Vivant", 0, 5)
            m.bloc(0, 0, 0, 3.8, 4.8, 3.6)
    # fils de séchage, tabourets, jarres
    for y, zz in ((-6.0, 11.6), (4.4, 12.4)):
        m.liane([(-12.0, y, zz), (0, y, zz - .8), (12.0, y, zz)], .08, "Osier", 4)
        for i in range(8):
            x = -10.5 + i * 3.0
            if abs(x) < 3.6 and y > 0:
                continue
            q = zz - .8 * (1 - (x / 12.0) ** 2) - 1.4
            dessin(m, x, y, q, m.u(-10, 10), (i + 1) % 4, .8)
    for x, y, c in ((-7.4, -6.2, "Violet"), (8.0, -5.8, "Indigo"), (-12.6, -3.6, "Terre")):
        m.jarre(x, y, z, 1.0, 2.1, c, False)
    for x, y, c in ((-6.0, 3.6, "Safran"), (6.0, 3.6, "Turquoise")):
        m.tour(c, [(.85, z + 1.3), (1.05, z + 1.65), (.02, z + 1.75)], 10, x, y), m.culm((x, y, z), (x, y, z + 1.4), .45, "Bambou", 0, 6), m.bloc(x, y, z, z + 1.7, 1.6, 1.6)
    m.lampe_resine(0, 7.4, 17.0, 5.0, 26, 1.3, 1.4), m.lampe_resine(-9.0, -3.0, 16.0, 4.0, 22, 1.1, 1.2), m.lampe_resine(9.0, -3.0, 16.0, 4.0, 22, 1.1, 1.2)
    m.point("entree", 0, -9.0, z), m.point("table", 3.0, 4.0, z), m.point("presse", -7.0, 1.0, z), m.point("dessins", 9.0, -4.0, z)


# ------------------------------------------------------------------------------------------------- l'écurie des racines
@modele("ecurie_des_racines", "Écurie au sol, ouverte : six racines arquées, toit de grandes feuilles, allée centrale, stalles, mangeoires et foin.",
        dict(BASE), visitable=True, emprise=(60.4, 38.4), **dict(GRAND, tri=45000))
def ecurie(m):
    XR = (-27.6, -17.6, -7.4, 7.4, 17.6, 27.6)
    m.hexa("Stone", [(-29.4, -17.0, -3), (29.4, -17.0, -3), (29.4, 17.4, -3), (-29.4, 17.4, -3)], [(-29.0, -16.6, .3), (29.0, -16.6, .3), (29.0, 17.0, .3), (-29.0, 17.0, .3)])
    m.bloc(0, .2, -3, .3, 58.4, 34)
    m.bx("Sol", -6.0, -16.0, .24, 12.0, 32.0, .16)

    def zt(y):                                                   # dessous du toit : faîte en y = 1
        return 18.8 - 8.2 * (abs(y - 1) / 17.6) ** 1.25
    for x in XR:                                                  # racines
        pts = [(x + (.8 if x < 0 else -.8) * 0, -16.6, -3), (x, -16.0, 6), (x, -12.4, zt(-12.4) - .7), (x, -5, zt(-5) - .5), (x, 1, zt(1) + .6), (x, 8, zt(8) - .6), (x, 14.0, zt(14) - .9), (x, 16.6, 6), (x, 17.0, -3)]
        m.liane(pts, 1.5, "Vivant", 10, 1.3)
        m.bloc(x, -16.3, -3, 10.5, 2.4, 2.4), m.bloc(x, 16.6, -3, 10.5, 2.4, 2.4)
        for s in (-1, 1):
            m.liane([(x, s * 15.8 + .4, 3.4), (x + .9, s * 17.2 + .4, .8), (x + 1.4, s * 18.0 + .4, -2.4)], .9, "Vivant", 6, .3)
    Ys = (-17.0, -9.0, 1.0, 10.0, 18.0)
    for a, b in zip(Ys, Ys[1:]):                                  # volige pleine
        m.hexa("Vannerie", [(-28.4, a, zt(a) + .2), (28.4, a, zt(a) + .2), (28.4, b, zt(b) + .2), (-28.4, b, zt(b) + .2)],
               [(-28.4, a, zt(a) + .7), (28.4, a, zt(a) + .7), (28.4, b, zt(b) + .7), (-28.4, b, zt(b) + .7)])
        m._pan_col((-28.4, a, zt(a)), (28.4, a, zt(a)), (28.4, b, zt(b)), (-28.4, b, zt(b)), .9) if a < 1 else m._pan_col((28.4, b, zt(b)), (-28.4, b, zt(b)), (-28.4, a, zt(a)), (28.4, a, zt(a)), .9)
    n = 6
    for i in range(n):                                            # douze feuilles, du faîte aux égouts
        xc = -28.0 + 56.0 * (i + .5) / n
        for s in (-1, 1):
            def f(u, v, xc=xc, s=s, i=i):
                y = 1 + s * 18.0 * u
                w = 5.5 * max(.25, math.sin(math.pi * min(.95, .22 + .74 * u)) ** .5)
                return xc + s * -v * w, y, zt(y) + 1.15 + (.35 if i % 2 else 0) - .6 * v * v
            m.limbe(f, None, ("Palme", "PalmeC", "PalmeT")[(i + (s > 0)) % 3], None, 9, 3, .4, 3, False, .1, .45)
    m.liane([(-28.4, 1, 20.2), (-14, 1, 20.8), (0, 1, 20.2), (14, 1, 20.9), (28.4, 1, 20.2)], .9, "Vivant", 8)
    for x in (-27.6, -7.4, 7.4, 27.6):
        m.feuillettes((x, 1, 20.8), 20, 1.4, 2.0)
    # fond et pignons de vannerie
    for x0, x1 in zip(XR, XR[1:]):
        m.bc("Vannerie", (x0 + x1) / 2, 15.6, 6.4, x1 - x0, .6, 13.0), m.bloc((x0 + x1) / 2, 15.6, 0, 13, x1 - x0, .8)
        for i in range(int((x1 - x0) / 1.7)):
            m.culm((x0 + 1.2 + i * 1.7, 16.1, 0), (x0 + 1.2 + i * 1.7, 16.1, 13.0), .42, "Bambou", 1, 5)
    for x in (-27.6, 27.6):
        for a, b in zip(Ys[:-1], Ys[1:]):
            a_, b_ = max(a, -15.0), min(b, 15.6)
            m.hexa("Vannerie", [(x - .3, a_, 0), (x + .3, a_, 0), (x + .3, b_, 0), (x - .3, b_, 0)], [(x - .3, a_, zt(a_) + .2), (x + .3, a_, zt(a_) + .2), (x + .3, b_, zt(b_) + .2), (x - .3, b_, zt(b_) + .2)])
        m.bloc(x, .3, 0, 12, .8, 31)
    # stalles : cloisons basses, portillons ouverts, mangeoires, foin
    for x0, x1 in ((-27.6, -17.6), (-17.6, -7.4), (7.4, 17.6), (17.6, 27.6)):
        xc = (x0 + x1) / 2
        for x in (x0, x1):
            if abs(x) < 27:
                m.bc("Vannerie", x, 8.2, 2.2, .5, 14.0, 4.0), m.bloc(x, 8.2, 0, 4.4, .7, 14.0)
                m.culm((x, 1.2, 0), (x, 1.2, 5.6), .45, "BambouV", 1, 7), m.culm((x, 1.2, 4.5), (x, 15.0, 4.5), .3, "Vivant", 2, 6)
        m.bc("WoodB", xc, 14.2, 2.4, 6.0, 1.8, .3), m.bc("WoodB", xc, 13.3, 2.9, 6.0, .25, 1.0), m.bloc(xc, 14.2, 0, 3.4, 6.0, 2.0)
        for sx in (-2.6, 2.6):
            m.culm((xc + sx, 14.2, 0), (xc + sx, 14.2, 2.3), .25, "Vivant", 0, 6)
        for i in range(4):
            m.coussin(xc - 2.0 + i * 1.35, 14.3, 2.5, m.u(.8, 1.1), "Foin", .9)
        for i in range(9):
            m.coussin(xc + m.u(-3.2, 3.2), m.u(3.0, 12.0), .28, m.u(.9, 2.0), "Foin", m.u(.25, .6))
        m.lampe_resine(xc, -9.0, zt(-9) - .2, 1.6, 18, 1.0)
    # entrée : arche de racines et sellerie
    m.liane([(-7.4, -16.8, 8.0), (-4.6, -17.2, 11.4), (0, -17.4, 12.2), (4.6, -17.2, 11.4), (7.4, -16.8, 8.0)], .75, "Vivant", 8)
    m.cocon(0, -17.4, 11.0, 1.0, "Safran")
    for x, y in ((-26.0, -13.0), (-24.2, -12.0), (-26.2, -10.6)):
        m.bc("Foin", x, y, 1.1, 1.8, 1.4, 1.5, m.u(-20, 20), .12), m.bloc(x, y, 0, 2.0, 2.0, 1.6)
    m.culm((19.5, -13.0, 3.4), (26.0, -13.0, 3.4), .35, "Vivant", 1, 7)
    for x in (19.8, 25.7):
        m.culm((x, -13.0, 0), (x, -13.0, 3.6), .3, "Vivant", 0, 6)
    for x, c in ((21.0, "Rouge"), (24.2, "Indigo")):
        m.etoffe(x, -13.0, 3.9, 2.2, 2.0, c, 0, 2, .2)
        m.tour("Osier", [(.05, 3.6), (.75, 3.8), (.6, 4.3), (.05, 4.45)], 8, x, -13.0)
    m.bloc(22.8, -13.0, 0, 4.6, 7.2, 1.2)
    m.jarre(-10.4, -13.4, .3, 1.2, 2.4, "Terre"), m.jarre(10.6, -13.6, .3, 1.0, 2.0, "Terre")
    m.point("entree", 0, -12.0, .4), m.point("stalle_ouest", -12.5, -2.0, .3), m.point("stalle_est", 22.5, 5.0, .3), m.point("passeur", 3.0, 4.0, .4)


# ------------------------------------------------------------------------------------------------- la forge du sol
@modele("forge_du_sol", "La seule maison de pierre : dalle, atelier ouvert sur le devant, foyer et enclume, bassin d'eau, cheminée coudée menée loin des feuilles.",
        dict(BASE), visitable=True, emprise=(42.4, 34.4), **dict(GRAND, tri=40000))
def forge(m):
    Z = .8
    m.hexa("Stone", [(-21.0, -16.2, -3), (21.0, -16.2, -3), (21.0, 17.0, -3), (-21.0, 17.0, -3)], [(-20.6, -15.8, Z - .2), (20.6, -15.8, Z - .2), (20.6, 16.6, Z - .2), (-20.6, 16.6, Z - .2)])
    m.bloc(0, .4, -3, Z, 41.6, 32.8)
    for i in range(8):                                            # dalles
        for j in range(6):
            x, y = -20.4 + i * 5.1 + (j % 2) * .8, -15.6 + j * 5.35
            m.bc("StoneB", x + 2.4, y + 2.6, Z - .14, min(4.9, 20.5 - x), 5.15, .28, 0, .03)
    A = (-12.0, 15.0, -6.0, 14.0)
    x0, x1, y0, y1 = A
    H_, ZF = 13.4, 22.0
    ouv = dict(S=[(7.0, 20.0, Z, Z + 10.4)], N=[(6, 10, Z + 4, Z + 8), (17, 21, Z + 4, Z + 8)], E=[(8, 12, Z + 4, Z + 8)], O=[])
    for c in "SENO":
        with cote(m, c, *A) as L:
            o = ouv[c]
            m.mur("Stone", 0, L, Z - .1, H_, 1.3, o)
            if not m.lod:
                z = Z + .7
                while z < H_ - .9:
                    x = m.u(0, .8)
                    while x < L - .6:
                        w = min(m.u(2.4, 3.8), L - x)
                        if not any(p - .2 < x + w / 2 < q + .2 and r - .7 < z < s + .7 for p, q, r, s in o):
                            m.galet("StoneB" if m.u(0, 1) < .25 else "Stone", (x + w / 2, 0, z + .2), w * .95, 1.8, .42, 0, 0, 5)
                        x += w
                    z += 1.9
            if c != "S":
                for q in o:
                    m.bx("Glass", q[0] + .05, .5, q[2] + .05, q[1] - q[0] - .1, .15, q[3] - q[2] - .1)
                    m.bc("Wood", (q[0] + q[1]) / 2, -.35, (q[2] + q[3]) / 2, .25, .25, q[3] - q[2])
            for q in o:
                m.poutre("Wood", (q[0] - .7, -.4, q[3] + .45), (q[1] + .7, -.4, q[3] + .45), 1.0, .9)
    # toit de lauzes à deux pans, pignons de pierre
    ym = (y0 + y1) / 2
    for c in "EO":
        with cote(m, c, *A) as L:
            m.pignon("Stone", .02, L - .02, H_, ZF - .1, 1.2)
    m.deux_pans(x0, x1, y0, y1, H_, ZF, 2.6, 1.6, rang=2.2, larg=2.4, chevrons=False, rives=True, forme="lauze", cle="Ardoise", cle2="Ardoise", sous="Wood", ep=.42)
    for x in (-8, -1, 6, 11):
        m.poutre("Wood", (x, y0 + 1.2, H_ - .3), (x, y1 - 1.2, H_ - .3), .7, .8)
    # foyer contre le mur ouest, hotte et cheminée coudée
    with m.a(x0 + 1.3, ym + 1.0, Z, 90):
        m.atre_bois(0, 0, 0, 0, 11.0, 7.0, 3.4, True, False)
    m.bc("Stone", x0 - 3.0, ym + 1.0, 10.6, 9.0, 3.0, 2.8, 0, .1)                 # coude
    m.bloc(x0 - 3.0, ym + 1.0, 9.2, 12.0, 9.0, 3.0)
    m.cheminee(x0 - 6.8, ym + 1.0, 9.0, 25.0, 3.0, 3.0, 2, "Stone")
    m.bc("Stone", x0 - 6.8, ym + 1.0, 3.1, 2.6, 2.6, 12.2, 0, .12), m.bloc(x0 - 6.8, ym + 1.0, -3, 9.2, 2.6, 2.6)      # pile de la cheminée
    # soufflet, enclume, établi, outils
    with m.a(-6.6, ym - 4.6, Z, 30):
        m.hexa("Cuir", [(-1.6, -1.0, 1.6), (1.4, -.4, 1.9), (1.4, .4, 1.9), (-1.6, 1.0, 1.6)], [(-1.6, -1.0, 3.2), (1.4, -.4, 2.4), (1.4, .4, 2.4), (-1.6, 1.0, 3.2)])
        for zz in (1.45, 3.2):
            m.bc("Wood", -.2, 0, zz, 3.0, 2.0, .25)
        m.culm((1.4, 0, 2.1), (3.0, 0, 2.0), .18, "Trim", 0, 6)
        m.bc("Wood", -.6, 0, .75, 1.6, 1.6, 1.5), m.bloc(0, 0, 0, 3.4, 3.4, 2.2)
    with m.a(-1.0, ym - .6, Z):
        m.tour("Wood", [(1.5, 0), (1.25, 1.9), (.02, 1.95)], 12)
        m.bc("Fer", 0, 0, 2.35, 1.4, 1.0, .7), m.bc("Fer", 0, 0, 2.95, 3.0, 1.3, .55)
        m.culm((1.5, 0, 3.0), (2.9, 0, 3.0), .34, "Fer", 0, 8, .05)
        m.culm((-.9, -.2, 3.3), (.7, .5, 3.35), .12, "WoodB", 0, 5), m.bc("Trim", .8, .55, 3.45, .4, .9, .4, 25)
        m.bloc(0, 0, 0, 3.3, 3.2, 2.0)
    m.bc("WoodB", 10.6, y1 - 2.6, Z + 3.0, 6.4, 2.6, .4), m.bloc(10.6, y1 - 2.6, Z, Z + 3.2, 6.4, 2.6)
    for x in (7.8, 13.4):
        m.bc("Wood", x, y1 - 2.6, Z + 1.4, .6, 2.2, 2.8)
    for i in range(7):
        x = 6.4 + i * 1.15
        m.culm((x, y1 - 1.55, 8.6), (x, y1 - 1.55, 6.2 + (i % 3) * .4), .11, "Trim", 0, 5)
        m.bc("Fer", x, y1 - 1.55, 8.7, .75 if i % 2 else .35, .3, .35 if i % 2 else .7)
    m.bc("Wood", 9.8, y1 - 1.4, 8.9, 8.4, .2, .5)
    for i in range(3):
        m.bc("Fer", 9.2 + i * 1.0, y1 - 2.6, Z + 3.4, .7, 1.8, .3, m.u(-20, 20))
    m.tour("Charbon", [(2.0, Z), (1.2, Z + 1.0), (.05, Z + 1.4)], 9, 12.4, -3.0), m.bloc(12.4, -3.0, Z, Z + 1.3, 3.4, 3.4)
    m.tonneau(-9.4, y0 + 2.4, Z, 1.1, 2.7)
    # bassin d'eau et dehors
    m.revolution("Stone", [(3.6, Z - .3), (3.5, Z + 1.9), (2.9, Z + 1.9), (2.8, Z - .3)], 16, 15.6, -11.0)
    m.tour("Eau", [(2.95, Z + 1.35), (.02, Z + 1.4)], 16, 15.6, -11.0, 0, None, False)
    for a in range(0, 360, 45):
        m.pierre("StoneB", (15.6 + 3.3 * math.cos(math.radians(a)), -11.0 + 3.3 * math.sin(math.radians(a)), Z + 2.0), (1.6, 1.2, .5), a + 90, .06)
    m.bloc(15.6, -11.0, Z, Z + 2.1, 6.2, 6.2)
    m.culm((19.6, -8.4, Z), (19.6, -8.4, Z + 5.0), .4, "BambouV", 2, 8), m.culm((19.6, -8.4, Z + 4.8), (16.6, -10.4, Z + 3.8), .3, "BambouV", 1, 8)
    with m.a(-14.6, -10.6, Z):                                    # meule
        m.tour("StoneB", [(.3, -.3), (1.7, -.3), (1.7, .3), (.3, .3)], 16, 0, 0, 2.1, None, True, Matrix.Rotation(math.pi / 2, 4, "Y"))
        for s in (-1, 1):
            m.culm((s * .7, -1.2, 0), (s * .7, 0, 2.2), .24, "Vivant", 0, 6), m.culm((s * .7, 1.2, 0), (s * .7, 0, 2.2), .24, "Vivant", 0, 6)
        m.culm((-1.1, 0, 2.1), (1.3, 0, 2.1), .14, "Trim", 0, 6), m.bloc(0, 0, 0, 3.8, 2.4, 3.4)
    for s in (-1, 1):
        m.lampe_resine(1.5 + s * 8.4, y0 - 1.6, 12.6, 1.0, 14)
    m.lumiere(x0 + 4.0, ym + 1.0, 4.0, 28, 1.6, (255, 150, 70))
    m.point("entree", 1.5, -10.0, Z), m.point("enclume", 2.0, ym - 1.0, Z), m.point("forgeron", -3.0, ym + 3.0, Z), m.point("bassin", 10.0, -11.0, Z)


# ------------------------------------------------------------------------------------------------- le guet de la tige
@modele("guet_de_la_tige", "Guet au sommet du Tronc Couché : salle de garde fermée, haute vigie sur quatre bambous, treuil et grande corne de bois.",
        dict(BASE), emprise=(28.4, 26.4), **dict(GRAND, tri=36000))
def guet(m):
    Z = .8
    m.plancher_bas(-13.8, 13.8, -12.0, 12.6, Z)
    A = (-7.6, 7.6, -5.4, 7.8)
    porte = (7.6 - LP / 2, 7.6 + LP / 2, Z, Z + HP)
    m.mur_bambou(A, "S", Z, 13.0, portes=[porte], pas=1.5, r=.6)
    for c in "ENO":
        m.mur_bambou(A, c, Z, 13.0, fen=[(5.0, 8.6, Z + 3.6, Z + 7.4)], pas=1.6, r=.6)
    with m.a(0, 1.2):
        m.jupe(15.2, 13.2, 13.0, 2.4, 2.0, ("Palme", "PalmeC"))
    PF = 29.0
    for sx in (-1, 1):                                            # quatre grands bambous et contreventements
        for sy in (-1, 1):
            m.culm((sx * 11.2, 1.2 + sy * 9.6, -3), (sx * 8.4, 1.2 + sy * 7.4, PF + 8.6), .85, "BambouV", 7, 8)
            for z in (4, 12, 20):
                m.bloc(sx * lerp(11.2, 8.4, (z + 3) / 40.6), 1.2 + sy * lerp(9.6, 7.4, (z + 3) / 40.6), z - 4, z + 5 if z < 20 else PF, 1.5, 1.5)
    P = lambda sx, sy, z: (sx * lerp(11.2, 8.4, (z + 3) / 40.6), 1.2 + sy * lerp(9.6, 7.4, (z + 3) / 40.6), z)
    for a, b in (((-1, 1), (1, 1)), ((1, 1), (1, -1)), ((-1, -1), (-1, 1))):
        m.culm(P(*a, 15.0), P(*b, 27.0), .3, "Vivant", 2, 6), m.culm(P(*b, 15.0), P(*a, 27.0), .3, "Vivant", 2, 6)
    m.bx("Sol", -11.0, -8.6, PF - .5, 22.0, 19.6, .5), m.bloc(0, 1.2, PF - 1, PF, 22.0, 19.6)
    for x in (-9, -3, 3, 9):
        m.culm((x, -9.2, PF - .9), (x, 11.6, PF - .9), .45, "Vivant", 0, 6)
    m.garde([(-10.8, -8.4), (10.8, -8.4), (10.8, 10.8), (-10.8, 10.8), (-10.8, -8.4)], PF, 4.2)
    with m.a(0, 1.2):
        F2.chapeau(m, 11.4, 10.0, PF + 7.6, 43.0, ("PalmeC", "Palme", "PalmeT", "Palme"))
        m.hexa("Vannerie", [(-8.4, -7.4, PF + 8.2), (8.4, -7.4, PF + 8.2), (8.4, 7.4, PF + 8.2), (-8.4, 7.4, PF + 8.2)], [(-8.4, -7.4, PF + 8.7), (8.4, -7.4, PF + 8.7), (8.4, 7.4, PF + 8.7), (-8.4, 7.4, PF + 8.7)])
        m.liane([(0, 0, 41.8), (.3, 0, 44.0), (1.2, 0, 45.0)], .5, "Vivant", 7, .15)
    # la corne de bois, sur son chevalet, pointée vers la rampe
    corne = [(5.0, 4.0, PF + 3.0), (1.0, 1.0, PF + 3.2), (-3.0, -3.6, PF + 3.0), (-4.6, -8.4, PF + 3.8), (-5.0, -11.0, PF + 5.2)]
    for i, (a, b) in enumerate(zip(corne, corne[1:])):
        r0, r1 = (.3, .6, 1.0, 1.55)[i], (.6, 1.0, 1.55, 2.6)[i]
        m.culm(a, b, r0, "WoodB", 0, 10, r1)
        m.culm(tuple(Vector(b).lerp(Vector(a), .06)), b, r1 * 1.09, "Trim", 0, 10)
    for x, y in ((1.0, 1.0), (-3.6, -5.4)):
        for s in (-1, 1):
            m.culm((x + s * 1.4, y, PF), (x, y, PF + 2.6), .28, "Vivant", 0, 6)
        m.bloc(x, y, PF, PF + 3.6, 2.6, 2.6)
    # le treuil : potence, tambour, manivelle, corde et caisse
    m.culm((7.6, -5.0, PF), (7.6, -5.0, PF + 6.0), .45, "Vivant", 1, 8), m.culm((7.0, -5.0, PF + 5.8), (13.6, -5.0, PF + 6.4), .4, "Vivant", 2, 8)
    m.culm((7.8, -5.0, PF + 3.0), (11.0, -5.0, PF + 6.0), .25, "Vivant", 0, 6)
    for y in (-.6, 2.6):
        m.bc("Wood", 8.6, y, PF + 1.6, .5, .5, 3.2)
    m.culm((8.6, -.6, PF + 2.8), (8.6, 2.6, PF + 2.8), .75, "WoodB", 0, 10)
    for i in range(5):
        m.anneau("Osier", (8.6, -.1 + i * .5, PF + 2.8), .82, .12, 10, 4, "Y")
    m.liane([(8.6, 2.6, PF + 2.8), (8.6, 3.3, PF + 2.8), (8.6, 3.3, PF + 4.2), (8.6, 4.2, PF + 4.2)], .14, "Trim", 5)
    m.liane([(8.6, 1.0, PF + 3.6), (9.0, -5.0, PF + 6.5), (13.4, -5.0, PF + 6.7), (13.4, -5.0, 14.0)], .12, "Osier", 4)
    m.anneau("Trim", (13.4, -5.0, PF + 6.0), .55, .18, 10, 4, "Y")
    m.bc("WoodB", 12.9, -5.0, 12.6, 2.2, 2.2, 2.2, 15), m.liane([(11.9, -5.0, 13.6), (13.4, -5.0, 15.4), (13.9, -5.0, 13.6)], .1, "Osier", 4)
    # échelle, fanions, lampes
    for x in (-3.0, -.6):
        m.culm((x - 8.0, -11.6, Z), (x - 6.4, -8.8, PF + 3.6), .24, "Bambou", 5, 6)
    for i in range(1, 24):
        t = i / 26
        m.culm((-11.0 + 1.6 * t, -11.6 + 2.8 * t, Z + 31.8 * t), (-8.6 + 1.6 * t, -11.6 + 2.8 * t, Z + 31.8 * t), .14, "Vivant", 0, 5)
    m.col_rampe((-8.8, -11.8, Z), (-7.2, -9.0, PF), 3.0, .6)
    for x, c in ((-9.0, "Rouge"), (9.0, "Safran")):
        m.etoffe(x, 11.2, PF + 7.2, 3.0, 6.4, c, 0, 2, .4)
    for x in (-5.4, 5.4):
        m.lampe_resine(x, -8.2, PF + 7.8, 1.2, 18)
        m.lampe_resine(x, -8.0, 11.0, .8, 12)
    m.bx("WoodB", -3.6, -12.9, -3, 7.2, .9, 3.4), m.bloc(0, -12.5, -1, .4, 7.2, .9)
    m.garde([(-13.4, -2.0), (-13.4, 12.2), (13.4, 12.2), (13.4, -2.0)], Z)
    m.point("seuil", 0, -9.0, Z)


# ------------------------------------------------------------------------------------------------- la maison étreinte
@modele("maison_etreinte", "Maison entière serrée par une liane vivante ; la porte est derrière les nœuds, une lampe brûle à l'intérieur.",
        dict(BASE, Vannerie=(150, 118, 84), Bambou=(176, 152, 86), Vivant=(86, 92, 48)), emprise=(34.4, 32.4), **dict(GRAND, tri=40000))
def etreinte(m):
    Z = 1.0
    m.plancher_bas(-15.4, 15.4, -13.4, 14.4, Z)
    A = (-10.0, 10.0, -8.4, 9.6)
    porte = (10.0 - LP / 2, 10.0 + LP / 2, Z, Z + HP)
    fen = lambda x, z: (x - 1.7, x + 1.7, z, z + 4.0)
    m.mur_bambou(A, "S", Z, 20.0, portes=[porte], fen=[fen(3.4, Z + 3.4), fen(16.6, Z + 3.4), fen(10.0, 13.4)], pas=1.6, r=.62)
    for c in "ENO":
        m.mur_bambou(A, c, Z, 20.0, fen=[fen(9.0, Z + 3.4), fen(9.0, 13.4)], pas=1.6, r=.62)
    m.bx("Glow", -1.6, -8.0, 13.5, 3.2, .2, 3.8)                  # la lampe veille derrière la fenêtre haute
    m.cocon(0, -8.6, 15.6, .7, "Safran")
    m.lumiere(0, -9.6, 15.4, 26, 1.8, (255, 184, 90))
    with m.a(0, .6):
        m.jupe(20.0, 18.0, 20.0, 3.0, 2.4, ("PalmeT", "Palme"))
        F2.chapeau(m, 11.0, 10.0, 19.6, 31.6, ("Palme", "PalmeT", "Palme", "PalmeT"))
    # la liane : trois brins en spirale qui serrent la maison et se rejoignent au faîte
    for k, (r, ph) in enumerate(((1.45, 0), (1.15, 2.2), (.85, 4.1))):
        pts = []
        for i in range(46):
            t = i / 45
            z = -3 + 37.0 * t
            a = ph + t * TAU * (2.1 - .25 * k) * (1 if k != 2 else -1)
            q = 1.0 if z < 20 else max(.08, 1 - (z - 20) / 13.5)
            c, s = math.cos(a), math.sin(a)
            n = (abs(c) ** 4 + abs(s) ** 4) ** -.25
            pts.append((13.2 * q * n * c, .6 + 11.6 * q * n * s, z))
        if m.lod:
            pts = pts[::2] + [pts[-1]]
        D_ = m.liane(pts, r, "Vivant", 8, r * .45)
        for i in range(3, len(pts) - 2, 3):
            x, y, z = pts[i]
            m.feuillettes((x * 1.06, .6 + (y - .6) * 1.06, z), 7, 1.0, 2.2, ("Palme", "PalmeT", "PalmeC"), True)
        for i in range(0, len(pts) - 1):
            a, b = Vector(pts[i]), Vector(pts[i + 1])
            if not m.lod and a.z < 12:
                c, d = (a + b) / 2, b - a
                m.col(tuple(c), (math.hypot(d.x, d.y) + r, r * 1.6, abs(d.z) + r), math.degrees(math.atan2(d.y, d.x)))
    # les nœuds devant la porte
    m.liane([(-9.0, -10.4, -3), (-4.0, -11.4, 3.0), (2.4, -11.0, 5.4), (4.6, -11.6, 9.0), (-1.0, -11.2, 11.6), (-7.0, -10.4, 13.0)], .95, "Vivant", 8, .6)
    m.liane([(9.4, -10.2, -3), (4.6, -11.8, 2.2), (-2.6, -11.8, 6.6), (-4.4, -11.2, 10.0), (1.6, -11.8, 11.4), (8.6, -10.0, 14.6)], .85, "Vivant", 8, .5)
    for x, y, z, r in ((-.6, -11.6, 5.8, 1.8), (2.6, -11.5, 9.4, 1.3), (-3.2, -11.4, 3.4, 1.2)):
        for i, axe in enumerate("XYZ"):
            m.anneau("Vivant", (x + i * .2, y, z), r - i * .18, .42, 12, 6, axe)
        m.feuillettes((x, y - .5, z + r), 8, .7, 1.6, ("Palme", "PalmeC"))
    for y, z in ((-12.0, 3.0), (-12.0, 8.2)):
        m.bloc(0, y + .6, Z, z + 4.0 if z > 5 else 8.2, 8.0, 2.0)
    for i, (x, y) in enumerate(((-8, -10.6), (7.4, -10.8), (-3, -11.8), (5.0, -11.6))):
        m.orchidee(x, y - 1.0, 3.0 + i * 2.6, 1.3, "Violet")
    m.garde([(-4.4, -13.0), (-15.0, -13.0), (-15.0, 14.0), (15.0, 14.0), (15.0, -13.0), (4.4, -13.0)], Z)
    m.bx("WoodB", -3.6, -14.6, -3, 7.2, 1.25, 3.5, .02), m.bloc(0, -14.0, -1, .5, 7.2, 1.25)
    for x in (-12.6, 12.8):
        m.jarre(x, -10.8, Z, 1.0, 2.2, "Terre", False)
    m.point("seuil", 0, -12.6, Z)


# ------------------------------------------------------------------------------------------------- planche
PL.VUES["3"] = (4, [("fleur_mere", "fleur", False), ("fleur_mere_entrouverte", "fleur", False), ("fleur_mere_ouverte", "loin_", False), ("fleur_mere_epanouie", "loin_", False),
                    ("atelier_ombeline", "pied", False), ("atelier_ombeline", "dos", False), ("atelier_ombeline_interieur", "cam:-5;-9.5;9.5;3;6;4.5;16", False), ("atelier_ombeline_interieur", "cam:11.5;0;10.5;-3;9;3;16", False),
                    ("ecurie_des_racines", "pied", False), ("forge_du_sol", "pied", False), ("guet_de_la_tige", "pied", False), ("maison_etreinte", "pied", False)])
F.TEMOINS.update(atelier_ombeline_interieur=(-6.5, 8.0, 1.06))
_composer = PL.composer


def _comp(lot, vue):
    vue.__globals__["ANGLES"].update(loin_=(-25, 24, 1.12), fleur=(-25, 16, 1.55))
    _composer(lot, vue)


PL.composer = _comp
