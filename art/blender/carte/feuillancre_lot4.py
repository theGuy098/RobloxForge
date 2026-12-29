"""Feuillancre, lot 4 : appentis (trois habillages), maisons cordier, ruche, cosse, double, serre et champignon, maison des baumes
(on y entre) et tribune de la Floraison (on y monte). Formes et matières dans feuillancre_lot1.py et lot2.py. Ajoute au manifeste une
entrée « type: vantail » par vantail du lot (lue par tools/carte/importer_modeles.py).

sh tools/blender/file4.sh art/blender/carte/feuillancre_lot4.py -- [--only a,b]
sh tools/blender/file4.sh art/blender/carte/feuillancre_lot4.py -- --planche 4 | --marche
"""
import json
import math
import os
import runpy
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, ICI)
if __name__ == "__main__":                       # même lanceur que le lot 1
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if not {"--vues", "--planche", "--marche", "--lot"} & set(a):
        sys.argv += (["--"] if "--" not in sys.argv else []) + ["--lot", "4"]
    runpy.run_path(os.path.join(ICI, "feuillancre_lot1.py"), run_name="__main__")

import hautepine_outils as H  # noqa: E402
import hautepine_planches as PL  # noqa: E402
import hautepine_socle as S  # noqa: E402
from hautepine_socle import D, TAU, Matrix, Vector, lerp  # noqa: E402
import feuillancre_lot1 as F  # noqa: E402
import feuillancre_lot2 as F2  # noqa: E402
from feuillancre_lot1 import BASE, DEDANS, HP, LP, degrade, melange  # noqa: E402

MODELES, modele = H.catalogue()
for k_, v_ in {
    "Cosse": ((134, 72, 40), "SmoothPlastic", None, "écorce de cosse vernie", "Roof"),
    "Miel": ((238, 166, 30), "Glass", None, "miel derrière la résine", "Glass"),
    "Cire": ((232, 190, 92), "SmoothPlastic", None, "cire", "Wall"),
    "Verre": ((236, 208, 104), "Glass", None, "verrière de résine jaune", "Glass"),
    "Chapeau": ((214, 74, 44), "SmoothPlastic", None, "chapeau de champignon", "Roof"),
    "Lamelle": ((240, 214, 168), "SmoothPlastic", None, "chair et lamelles", "Accent"),
    "Acier": ((128, 144, 136), "Metal", "metal_brosse", "liane d'acier", "Trim"),
}.items():
    S.MATIERES[k_] = v_[:4]
    S.PIECES[k_] = v_[4]
S.LIBRES.update(("Miel", "Verre", "Acier", "Lamelle"))
MAISON = dict(tri=30000, pieces=6, lods=(1, 2))


def vantaux_au_manifeste():
    """Une entrée « type: vantail » par vantail du lot, après chaque écriture du manifeste par le lanceur."""
    main = sys.modules.get("__main__")
    if not (hasattr(main, "manifeste") and hasattr(main, "REGISTRE")) or getattr(main, "_vantaux", False):
        return
    ecrire = main.manifeste

    def f(entrees):
        ecrire(entrees)
        chemin = os.path.join(main.O.SORTIE, "manifeste.json")
        with open(chemin, encoding="utf-8") as h:
            d = json.load(h)
        for e in [e for e in d["modeles"] if e.get("lot") == 4]:
            for p in e.get("portes", []):
                d["modeles"].append(dict(nom=p["vantail"][:-4], groupe=e["nom"], lot=4, type="vantail", fichier=p["vantail"], facade="-Y", visitable=False,
                                         triangles=dict(total=p["triangles"]), couleurs_defaut=p["couleurs_defaut"], matieres=p["matieres"], textures=p["textures"],
                                         origine="axe des gonds, au sol", largeur=p["largeur"], hauteur=p["hauteur"]))
        with open(chemin, "w", encoding="utf-8") as h:
            json.dump(d, h, indent=1, ensure_ascii=False)
    main.manifeste, main._vantaux = f, True


_exporter = S.exporter


def _exporter_(*a, **k):                        # le lanceur n'a défini son manifeste qu'à l'heure du premier export
    vantaux_au_manifeste()
    return _exporter(*a, **k)


S.exporter = _exporter_


def porte_close(m, y, z0=.5):
    with m.a(0, y, 0):
        m.porte(-LP / 2, LP / 2, z0, z0 + HP, .9, "Bambou", seuil=False, dedans=False, lanterne=False)


def hublot(m, x, y, z, rz, r=1.4, cle="Glass", n=12):
    with m.a(x, y, z, rz):
        m.tour(cle, [(.02, -.25), (r, -.25), (r, .25), (.02, .25)], n, m=Matrix.Rotation(math.pi / 2, 4, "X"))
        m.anneau("Vivant", (0, -.3, 0), r + .22, .3, n, 4, "Y")
        if r > 1:
            m.culm((-r, -.35, 0), (r, -.35, 0), .12, "Vivant", 0, 4), m.culm((0, -.35, -r), (0, -.35, r), .12, "Vivant", 0, 4)


def panier(m, x, y, z, r=1.1, h=1.5, plein=None):
    with m.a(x, y, z):
        m.revolution("Osier", [(r * .7, 0), (r, h), (r * .82, h), (r * .6, .2)], 12)
        m.anneau("Vivant", (0, 0, h), r * .95, .14, 12, 4)
        m.tour(plein or "Vannerie", [(r * .85, .1), (r * .85, h * .7), (.02, h * .95)], 10)
    m.bloc(x, y, z, z + h, r * 1.7, r * 1.7)


def rouleau(m, x, y, z, r=1.1, n=4, cle="Acier", ep=.26):
    """Câble enroulé à plat."""
    for i in range(n):
        m.anneau(cle, (x, y, z + i * ep * 1.6), r - (i % 2) * .08, ep, 14, 4)


# ------------------------------------------------------------------------------------------------- appentis
def appentis(m, habit):
    Z = .5
    m.plancher_bas(-8.6, 8.6, -6.8, 6.6, Z)
    A = (-6.6, 6.6, -.4, 5.6)
    m.mur_bambou(A, "S", Z, 11.0, portes=[(6.6 - LP / 2, 6.6 + LP / 2, Z, Z + HP)], pas=1.4)
    # porte close : l'embrasure est murée par une âme sombre
    m.bx("Charbon", -LP / 2 - .2, .35, Z, LP + .4, .3, HP + .1), m.bloc(0, .3, Z, Z + HP, LP, .8)
    for c in "ENO":
        m.mur_bambou(A, c, Z, 11.0, pas=1.5)
    for x in (-7.6, 7.6):
        m.culm((x, -5.6, -3), (x, -5.6, 12.3), .55, "BambouV", 4, 8)
        m.culm((x, 5.8, -3), (x, 5.8, 10.8), .5, "Vivant", 3, 8)
        m.bloc(x, -5.6, Z, 12, 1.0, 1.0)

    def zt(y):
        return lerp(12.8, 11.3, (y + 6.6) / 13.2)
    m.hexa("Vannerie", [(-7.4, -6.2, zt(-6.2) - .4), (7.4, -6.2, zt(-6.2) - .4), (7.4, 6.0, zt(6.0) - .4), (-7.4, 6.0, zt(6.0) - .4)],
           [(-7.4, -6.2, zt(-6.2)), (7.4, -6.2, zt(-6.2)), (7.4, 6.0, zt(6.0)), (-7.4, 6.0, zt(6.0))])
    m.hexa("Vannerie", [(-6.6, -.4, 10.8), (6.6, -.4, 10.8), (6.6, 5.6, 10.8), (-6.6, 5.6, 10.8)], [(-6.6, -.4, zt(-.4) - .3), (6.6, -.4, zt(-.4) - .3), (6.6, 5.6, zt(5.6) - .3), (-6.6, 5.6, zt(5.6) - .3)])
    for i, x in enumerate((-4.6, 0, 4.6)):
        def f(u, v, x=x, i=i):
            y = -6.6 + 13.2 * u
            w = 3.9 * max(.12, math.sin(math.pi * min(.96, .2 + .76 * u)) ** .6)
            return x - v * w, y, zt(y) + .45 + (.3 if i == 1 else 0) - .5 * v * v
        m.limbe(f, None, ("Palme", "PalmeC", "PalmeT")[i], None, 8, 3, .3, 3, False, .14, .3)
    m.col_rampe((0, -6.4, zt(-6.4) + .6), (0, 6.4, zt(6.4) + .6), 17, .8)
    m.lampe_resine(-5.6, -5.0, zt(-5) - .5, 1.0, 12, .9)
    if habit == "encres":
        for zz in (3.2, 5.8):
            m.bc("WoodB", 5.4, -1.4, zz, 2.6, 1.4, .25)
            for i in range(3):
                m.jarre(4.5 + i * .85, -1.4, zz + .12, .35, .9, ("Indigo", "Violet", "Rouge")[i], False, False)
        for x, c in ((-6.6, "Indigo"), (-5.0, "Rouge")):
            m.jarre(x, -4.0, Z, .9, 2.0, c, False)
        m.cuve(5.6, -4.2, Z, 1.7, 1.3, "Violet")
        for x, c in ((-5.4, "Safran"), (-3.8, "Turquoise")):
            m.etoffe(x, -.9, 10.0, 1.4, 3.4, c, 0, 1, .12, .08, 3)
    elif habit == "cordes":
        for x, y, r, n in ((-5.6, -3.6, 1.6, 5), (5.8, -3.8, 1.4, 4), (5.6, -1.8, 1.0, 3)):
            rouleau(m, x, y, Z + .3, r, n, "Osier" if x > 0 else "Acier")
            m.bloc(x, y, Z, Z + n * .42 + .3, r * 2, r * 2)
        for i, x in enumerate((-6.0, -4.6, 4.8, 6.0)):
            m.anneau("Acier" if i % 2 else "Osier", (x, -.95, 7.0 - (i % 2) * 1.2), .9, .2, 12, 4, "Y")
            m.culm((x, -.7, 8.6), (x, -.95, 7.9), .1, "Vivant", 0, 4)
        m.culm((-7.6, -5.8, 9.0), (7.6, -5.8, 9.0), .2, "Vivant", 0, 5)
        for x in (-6.2, 6.0):
            m.liane([(x, -5.8, 9.0), (x + .3, -5.9, 6.8), (x, -5.8, 4.8)], .16, "Osier", 5)
    else:
        for x, y, r, h, c in ((-5.8, -3.8, 1.5, 2.0, "Safran"), (-3.9, -1.7, .9, 1.3, None), (5.8, -3.6, 1.3, 1.8, "Rouge"), (5.4, -1.6, 1.0, 1.4, None)):
            panier(m, x, y, Z, r, h, c)
        panier(m, -5.9, -3.8, Z + 2.0, 1.0, 1.2, "Turquoise")
        for i, x in enumerate((-6.0, -4.2, 4.2, 6.0)):
            y, zz = -5.0, 9.4 - (i % 2) * 1.0
            m.liane([(x, y, zt(y) - .5), (x, y, zz + 1.0)], .06, "Osier", 4)
            m.revolution("Osier", [(.5, 0), (1.0, .9), (.85, .9), (.45, .15)], 10, x, y, None) if False else None
            m.tour("Osier", [(.5, zz - .4), (.95, zz + .5), (.55, zz + 1.0), (.02, zz + 1.1)], 10, x, y)
    m.point("seuil", 0, -4.0, Z)


for nom_, h_, t_ in (("feuillancre_appentis", "encres", "jarres d'encre, cuve et linges"), ("feuillancre_appentis_cordes", "cordes", "câbles et cordes roulés"),
                     ("feuillancre_appentis_paniers", "paniers", "paniers posés et pendus")):
    modele(nom_, f"Appentis de bambou sous trois feuilles en pente, porte close. Habillage : {t_}.", dict(BASE), emprise=(18.4, 14.4), **MAISON)(lambda m, h=h_: appentis(m, h))


# ------------------------------------------------------------------------------------------------- le cordier
@modele("feuillancre_maison_cordier", "Longue et basse : toit de feuilles à deux pans chargé de câbles roulés et d'un touret, potence, banc de tressage devant.",
        dict(BASE), emprise=(34.4, 22.4), **MAISON)
def cordier(m):
    Z = .5
    m.plancher_bas(-16.4, 16.4, -10.6, 10.0, Z)
    A = (-13.6, 13.6, -5.0, 7.6)
    porte = (13.6 - LP / 2, 13.6 + LP / 2, Z, Z + HP)
    fen = lambda x: (x - 2.2, x + 2.2, 4.0, 7.8)
    m.mur_bambou(A, "S", Z, 11.0, portes=[porte], fen=[fen(5.0), fen(22.2)], pas=1.6, r=.6)
    m.bx("Charbon", -LP / 2 - .2, -4.2, Z, LP + .4, .3, HP + .1), m.bloc(0, -4.6, Z, Z + HP, LP, .8)
    m.mur_bambou(A, "N", Z, 11.0, fen=[fen(8.0), fen(19.0)], pas=1.8, r=.6)
    ym = 1.3
    for c in "EO":
        m.mur_bambou(A, c, Z, lambda x: 11.0 + 4.6 * (1 - abs(x - 6.3) / 6.3), pas=1.8, r=.6)
    for s in (-1, 1):                                            # deux pans : voligeage et rangs de feuilles
        ye, ze, yr, zr = ym + s * 7.9, 10.6, ym, 16.4
        d = Vector((0, yr - ye, zr - ze)).normalized()
        n = Vector((0, s * (zr - ze), abs(yr - ye))).normalized()
        pts = [(-15.4, ye, ze), (15.4, ye, ze), (15.4, yr, zr), (-15.4, yr, zr)]
        if s > 0:
            pts = [pts[1], pts[0], pts[3], pts[2]]
        m.hexa("Vannerie", pts, [tuple(Vector(p) + n * .35) for p in pts])
        m._pan_col(*pts, .8)
        for j in range(4):
            p = Vector((0, ye, ze)).lerp(Vector((0, yr, zr)), j / 4.2)
            k = 9 if m.lod else 17
            for i in range(k):
                x = -15.0 + 30.0 * (i + .5 * (j % 2) + .25) / k
                m.feuille(("Palme", "PalmeC", "PalmeT", "PalmeC")[(i + j) % 4], p + Vector((x, 0, 0)) + n * (.75 + j * .03) + d * 2.6, -d, n, m.u(3.2, 4.0), (30.0 / k) * 1.5)
    m.culm((-16.0, ym, 16.9), (16.0, ym, 16.9), .6, "Vivant", 4, 8)
    rouleau(m, -9.0, ym, 17.6, 2.3, 4, "Acier", .34)             # câbles et touret sur le faîte
    rouleau(m, -3.8, ym, 17.6, 1.7, 3, "Osier", .3)
    for x in (3.4, 7.6):
        m.tour("WoodB", [(2.6, -.3), (2.6, .3), (.02, .3)], 16, x, ym, 19.0, None, True, Matrix.Rotation(math.pi / 2, 4, "Y"))
        m.anneau("Trim" if False else "Vivant", (x, ym, 19.0), 2.6, .22, 16, 4, "X")
    m.culm((3.2, ym, 19.0), (7.8, ym, 19.0), .4, "Vivant", 0, 8)
    for i in range(8):
        m.anneau("Acier", (3.9 + i * .47, ym, 19.0), 1.7, .26, 14, 4, "X")
    for x in (3.4, 7.6):
        m.culm((x, ym - 2.0, 15.6), (x, ym, 19.0), .25, "Vivant", 0, 6), m.culm((x, ym + 2.0, 15.6), (x, ym, 19.0), .25, "Vivant", 0, 6)
    m.liane([(7.8, ym - 1.7, 19.0), (12.0, ym - 2.4, 18.2), (16.2, ym, 17.0)], .2, "Acier", 5)
    m.liane([(16.0, ym, 16.9), (16.2, ym, 10.0), (15.6, ym - .4, 5.6)], .18, "Acier", 5)
    m.anneau("Acier", (15.6, ym - .4, 5.0), .6, .18, 10, 4, "Y")
    # banc de tressage : deux poupées, trois brins tendus, rouleaux
    for x in (-14.6, -5.4):
        m.culm((x, -8.0, Z), (x, -8.0, 4.0), .45, "Vivant", 1, 8), m.bloc(x, -8.0, Z, 4, 1.0, 1.0)
    for k in range(3):
        m.liane([(-14.6 + i * .92, -8.0 + .35 * math.cos(i * 1.4 + k * TAU / 3), 3.5 + .35 * math.sin(i * 1.4 + k * TAU / 3)) for i in range(11)], .14, "Acier", 4)
    for x, y, r, n in ((7.0, -7.9, 1.5, 5), (10.6, -7.4, 1.2, 4), (13.8, -8.0, 1.6, 3)):
        rouleau(m, x, y, Z + .3, r, n, "Acier" if n != 4 else "Osier")
        m.bloc(x, y, Z, Z + n * .42 + .3, r * 2, r * 2)
    for x in (-10.0, 9.4):
        m.anneau("Osier", (x, -5.9, 9.0), 1.0, .24, 12, 4, "Y")
    for x in (-4.4, 4.4):
        m.lampe_resine(x, -6.6, 10.6, 1.0, 14)
    m.garde([(-16.2, -4.0), (-16.2, 9.8), (16.2, 9.8), (16.2, -4.0)], Z)
    m.point("seuil", 0, -8.0, Z)


# ------------------------------------------------------------------------------------------------- la ruche
RU = [(10.0, 0), (11.0, 4), (11.2, 10), (10.6, 13.5)]


@modele("feuillancre_maison_ruche", "Ruche ronde aux bourrelets de cire et de bois, alvéoles, miel derrière de grandes vitres de résine, coiffe de feuilles.",
        dict(BASE), emprise=(26.2, 26.2), **MAISON)
def ruche(m):
    Z = .5
    R = lambda z: F.interp(RU, z)
    m.revolution("Vivant", [(12.4, -3.0), (12.2, Z), (.3, Z), (.3, -3.0)], 22)
    m.bloc(0, 0, -3, Z, 17.4, 17.4), m.bloc(0, 0, -3, Z, 17.4, 17.4, 45)
    o = F.angle_porte(10.8)
    m.coque(R, Z, 13.6, 1.0, [(*o, Z + HP + .4)], "Cire", 30, 6)
    porte_close(m, -11.15, Z)
    dome = [(10.6, 13.4), (10.9, 15.6), (9.2, 17.0), (9.7, 19.2), (7.6, 20.6), (7.9, 22.6), (5.4, 24.0), (5.4, 25.8), (2.4, 27.4), (.05, 27.8)]
    m.revolution("Cire", dome + [(.05, 26.8), (2.0, 26.4), (6.0, 23.0), (9.6, 14.0)], 24)
    for z, r in ((13.4, 10.7), (17.0, 9.3), (20.6, 7.7), (24.0, 5.5)):
        m.anneau("Vivant", (0, 0, z), r, .55, 24, 5)
    for z, r in ((3.9, 11.2), (10.8, 11.45)):
        for a0, a1 in ((-68, 248),):
            m.liane([(r * math.cos(math.radians(a0 + (a1 - a0) * i / 24)), r * math.sin(math.radians(a0 + (a1 - a0) * i / 24)), z) for i in range(25)], .42, "Vivant", 5)
    for z in (8, 17, 22):
        r = 1.7 * (R(8) if z == 8 else 9.2 if z == 17 else 7.0)
        m.bloc(0, 0, z - 2.5, z + 3, r * .9, r * .9)
    # alvéoles : nids d'hexagones, certains pleins de miel
    def nid_alveoles(a, z, r, motif):
        for dx, dz, miel in motif:
            w = math.radians(a) + dx / r
            zz = z + dz
            rr = R(zz) + .1
            with m.a(rr * math.cos(w), rr * math.sin(w), zz, math.degrees(w) + 90):
                m.tour("Miel" if miel else "Charbon", [(.02, -.2), (.95, -.2), (.95, .2), (.02, .2)], 6, m=Matrix.Rotation(math.pi / 2, 4, "X"))
                m.anneau("Osier", (0, -.25, 0), 1.1, .2, 6, 4, "Y")
    for a, z, motif in ((212, 7.6, ((0, 0, 1), (2.0, 1.15, 1), (2.0, -1.15, 0), (0, 2.3, 0), (0, -2.3, 1), (-2.0, 1.15, 1))),
                        (330, 7.0, ((0, 0, 1), (-2.0, 1.15, 0), (-2.0, -1.15, 1), (0, 2.3, 1))),
                        (40, 8.0, ((0, 0, 1), (2.0, 1.15, 1), (0, 2.3, 0))), (140, 8.0, ((0, 0, 0), (2.0, 1.15, 1), (0, 2.3, 1)))):
        nid_alveoles(a, z, 11.0, motif)
    hublot(m, 0, -10.55, 15.4, 0, 2.2, "Miel", 6)
    for a, z in ((228, 18.8), (312, 18.8), (90, 16)):
        w = math.radians(a)
        hublot(m, 9.6 * math.cos(w), 9.6 * math.sin(w), z, a + 90, 1.0, "Miel", 6)
    for a, z in ((250, 13.2), (292, 13.0), (195, 13.3), (345, 13.3)):   # coulures de miel
        w = math.radians(a)
        m.culm((11.2 * math.cos(w), 11.2 * math.sin(w), z), (11.3 * math.cos(w), 11.3 * math.sin(w), z - m.u(1.2, 2.2)), .22, "Miel", 0, 6, .34)
    # coiffe : couronne de feuilles et tige
    for j, (z, r, n, lg) in enumerate(((27.0, 2.2, 8, 6.0), (27.8, 1.0, 6, 4.0))):
        for i in range(n):
            a = TAU * (i + j * .5) / n
            d = Vector((math.cos(a), math.sin(a), 0))
            m.feuille(("Palme", "PalmeC", "PalmeT")[i % 3], d * r + Vector((0, 0, z)), d + Vector((0, 0, -.55)), d * .5 + Vector((0, 0, 1)), lg, lg * .5)
    m.liane([(0, 0, 27.4), (.3, 0, 28.8), (1.4, 0, 29.6)], .4, "Vivant", 7, .15)
    for x in (-6.2, 6.2):
        m.jarre(x, -11.0, Z, .9, 1.9, "Terre", False)
        m.lampe_resine(x * .82, -11.0, 12.6, 1.0, 14)
        m.liane([(x * .82, -9.0, 12.4), (x * .82, -11.0, 12.7)], .18, "Vivant", 5)
    m.dalles([(0, -12.2, .8)])
    m.point("seuil", 0, -11.6, .2)


# ------------------------------------------------------------------------------------------------- la cosse
@modele("feuillancre_maison_cosse", "Moitié de cosse géante retournée, carène vernie aux pointes recourbées, façade tressée et hublots.",
        dict(BASE), emprise=(30.4, 26.4), **MAISON)
def cosse(m):
    L, YF = 13.5, -8.6

    def forme_(x):
        q = max(0.0, 1 - abs(x / (L + .25)) ** 2.4)
        return 11.6 * q ** .5 + .15, 18.6 * q ** .42 + 1.4

    def t1(b):
        return math.acos(max(-1.0, YF / b))
    nx, nt = (22, 10) if not m.lod else (10, 6) if m.lod == 1 else (7, 4)
    pts, cols = [], []
    for i in range(nx + 1):
        x = -L * math.cos(math.pi * i / nx)
        b, h = forme_(x)
        for j in range(nt + 1):
            t = t1(b) * j / nt
            pts.append((x, b * math.cos(t), h * math.sin(t) - (.0 if j else 3.0)))
            c = melange((104, 52, 30), (176, 104, 48), math.sin(t) ** 2)
            c = melange(c, (206, 144, 60), (j == nt) * .8)
            k = 1.12 if i % 3 == 0 else .95
            cols.append(tuple(v * k for v in c))
    k = nt + 1
    faces = [(i * k + j, (i + 1) * k + j, (i + 1) * k + j + 1, i * k + j + 1) for i in range(nx) for j in range(nt)]
    vs = m.toile("Cosse", pts, faces, .7)
    m.teinter(vs, "Cosse", cols * 2)
    for i in range(1, 12):
        x = -L + 2 * L * i / 12
        b, h = forme_(x)
        for j in range(5):                                        # collisions de la carène
            a, c = t1(b) * j / 5, t1(b) * (j + 1) / 5
            y0, z0, y1, z1 = b * math.cos(a), h * math.sin(a), b * math.cos(c), h * math.sin(c)
            m.col((x, (y0 + y1) / 2, (z0 + z1) / 2), (2 * L / 12 + .2, abs(y1 - y0) + .8, abs(z1 - z0) + .8))
    # façade plate là où la cosse est tranchée
    haut = lambda x: forme_(x)[1] * math.sqrt(max(0.0, 1 - (YF / forme_(x)[0]) ** 2)) if forme_(x)[0] > -YF else 0.0
    xs = sorted(set([-L * math.cos(math.pi * i / nx) for i in range(nx + 1)] + [-LP / 2, LP / 2]))
    for a, b in zip(xs, xs[1:]):
        ha, hb = haut(a), haut(b)
        if max(ha, hb) < .3:
            continue
        bas = .5 + HP if -LP / 2 - .01 <= a and b <= LP / 2 + .01 else -3.0
        m.hexa("Vannerie", [(a, YF, bas), (b, YF, bas), (b, YF + .7, bas), (a, YF + .7, bas)],
               [(a, YF, max(bas + .01, ha)), (b, YF, max(bas + .01, hb)), (b, YF + .7, max(bas + .01, hb)), (a, YF + .7, max(bas + .01, ha))])
        if not (bas > 0):
            m.bloc((a + b) / 2, YF + .35, 0, max(ha, hb), b - a + .1, .8)
    porte_close(m, YF - .15, .5)
    for i in range(-9, 10):                                       # cannes de façade
        x = i * 1.25
        h = haut(x) - .5
        bas = 10.6 if abs(x) < LP / 2 + 1.0 else -.5
        if h - bas > 1:
            m.culm((x, YF - .2, bas), (x, YF - .2, h), .34, "BambouV" if i % 4 == 0 else "Bambou", 1, 5)
    hublot(m, -7.2, YF - .55, 5.6, 0, 1.9), hublot(m, 7.2, YF - .55, 5.6, 0, 1.9), hublot(m, 0, YF - .55, haut(0) - 2.0, 0, 1.0)
    for i in range(1, 8):                                         # côtes de la carène
        x = -L + 2 * L * i / 8
        b, h = forme_(x)
        m.liane([(x, b * 1.02 * math.cos(t1(b) * j / 8), h * 1.02 * math.sin(t1(b) * j / 8) - (0 if j else 1.5)) for j in range(9)], .26, "Vivant", 5)
    # lèvre de la coupe et nervures
    X = [-L + 2 * L * i / 24 for i in range(25)]
    m.liane([(x, max(YF, -forme_(x)[0]) - .15, max(haut(x), 0) + (.2 if forme_(x)[0] > -YF else forme_(x)[1] * .15)) for x in X], .7, "Vivant", 7)
    m.liane([(x, 0, forme_(x)[1] + .2) for x in X], .55, "Vivant", 7)
    for s in (-1, 1):                                             # pointes recourbées
        m.liane([(s * 13.0, 0, 8.0), (s * 14.4, 0, 12.0), (s * 14.6, 0, 16.6), (s * 13.0, 0, 19.0), (s * 11.6, 0, 17.8), (s * 12.4, 0, 16.4)], .8, "Vivant", 8, .25)
        m.feuillettes((s * 12.4, 0, 18.4), 10, 1.0, 2.2)
        m.lampe_resine(s * 4.6, YF - 1.2, 12.0, 1.0, 14)
        m.liane([(s * 4.6, YF, 12.4), (s * 4.6, YF - 1.2, 12.1)], .16, "Vivant", 5)
        m.jarre(s * 10.0, YF - 2.0, 0, 1.0, 2.1, "Terre" if s < 0 else "Turquoise", False)
    for _ in range(12):
        a = m.u(-13, 13)
        m.coussin(a, forme_(a)[0] * .98, m.u(0, .6), m.u(.8, 1.6))
    m.dalles([(0, YF - 1.6, 1.3), (.3, YF - 3.4, .9)])
    m.point("seuil", 0, YF - 2.6, .2)


# ------------------------------------------------------------------------------------------------- la double maison
@modele("feuillancre_maison_double", "Deux maisons (tour ronde à cône de feuilles, logis carré à jupe) sous un auvent commun, hamac tendu entre elles à l'étage.",
        dict(BASE), emprise=(42.4, 24.4), **MAISON)
def double(m):
    Z = .5
    m.plancher_bas(-20.6, 20.6, -11.4, 11.0, Z)
    # la tour ronde, à gauche
    m.coque(lambda z: F.interp([(6.8, 0), (7.6, 8), (6.8, 17)], z), Z, 17.0, .9, [], "Vannerie", 20, 5, -11.6, 1.0)
    for i in range(12):
        a = TAU * i / 12 + .12
        m.liane([(-11.6 + (F.interp([(6.8, 0), (7.6, 8), (6.8, 17)], z) + .2) * math.cos(a), 1.0 + (F.interp([(6.8, 0), (7.6, 8), (6.8, 17)], z) + .2) * math.sin(a), z) for z in (Z, 4.5, 8, 12.5, 17)], .34, "Vivant", 5)
    cone = [(8.6, 15.6), (5.8, 19.0), (3.0, 23.0), (.05, 25.6)]
    v = m.revolution("Palme", cone + [(.05, 24.4), (3.0, 22.0), (6.0, 18.2), (6.0, 15.8)], 20, -11.6, 1.0)
    m.teinter(v, "Palme", [degrade((70, 140, 50), max(0, min(1, (q.co.z - 15) / 11))) for q in v])
    for j, (r, z) in enumerate(((8.0, 16.8), (6.4, 18.8), (4.9, 21.0), (3.3, 23.0), (1.8, 24.8))):
        k = max(5, int(TAU * r / (3.6 if m.lod else 2.3)))
        for i in range(k):
            a = TAU * (i + .5 * (j % 2)) / k
            d = Vector((math.cos(a), math.sin(a), 0))
            m.feuille(("PalmeC", "Palme", "PalmeT")[(i + j) % 3], Vector((-11.6, 1.0, z + .9)) + d * (r - .9), d + Vector((0, 0, -1.0)), d + Vector((0, 0, 1)), 3.6, 2.6 * (1.5 if m.lod else 1))
    hublot(m, -11.6, -6.45, 6.0, 0, 1.8), hublot(m, -11.6, -6.15, 13.0, 0, 1.2)
    for a in (180, 90):
        w = math.radians(a)
        hublot(m, -11.6 + 7.7 * math.cos(w), 1.0 + 7.7 * math.sin(w), 8.0, a + 90, 1.4)
    # le logis carré, à droite
    A = (6.0, 18.6, -5.4, 7.6)
    fen = (3.9, 8.7, 4.0, 8.2)
    m.mur_bambou(A, "S", Z, 13.0, fen=[fen], pas=1.45, r=.56)
    for c in "ENO":
        m.mur_bambou(A, c, Z, 13.0, fen=[fen], pas=1.7, r=.56)
    with m.a(12.3, 1.1):
        m.jupe(12.6, 13.0, 13.0, 2.0, 1.8, ("PalmeT", "Palme"))
        F2.chapeau(m, 7.6, 7.8, 12.8, 21.4, ("PalmeC", "Palme", "PalmeC", "PalmeT"))
    # mur mitoyen en retrait avec la porte, et l'auvent commun
    B = (-5.6, 6.0, 1.0, 7.6)
    m.mur_bambou(B, "S", Z, 12.4, portes=[(5.6 - LP / 2, 5.6 + LP / 2, Z, Z + HP)], pas=1.4)
    m.bx("Charbon", -LP / 2 - .2, 1.75, Z, LP + .4, .3, HP + .1), m.bloc(0, 1.6, Z, Z + HP, LP, .8)
    m.mur_bambou(B, "N", Z, 12.4, pas=1.8)

    def zt(y):
        return lerp(13.0, 16.6, (y + 9.4) / 17.4)
    m.hexa("Vannerie", [(-6.2, -7.8, zt(-7.8) - .35), (6.2, -7.8, zt(-7.8) - .35), (6.2, 7.6, zt(7.6) - .35), (-6.2, 7.6, zt(7.6) - .35)], [(-6.2, -7.8, zt(-7.8)), (6.2, -7.8, zt(-7.8)), (6.2, 7.6, zt(7.6)), (-6.2, 7.6, zt(7.6))])
    m.hexa("Vannerie", [(-5.6, 1.0, 12.3), (6.0, 1.0, 12.3), (6.0, 7.6, 12.3), (-5.6, 7.6, 12.3)], [(-5.6, 1.0, zt(1) - .2), (6.0, 1.0, zt(1) - .2), (6.0, 7.6, zt(7.6) - .2), (-5.6, 7.6, zt(7.6) - .2)])
    for i, x in enumerate((-3.6, 3.6)):
        def f(u, v, x=x, i=i):
            y = -9.4 + 17.6 * u
            w = 4.6 * max(.15, math.sin(math.pi * min(.95, .18 + .77 * u)) ** .55)
            return x - v * w, y, zt(y) + .5 + i * .3 - .6 * v * v
        m.limbe(f, None, ("PalmeC", "Palme")[i], None, 10, 3, .35, 4, False, .12, .36)
    for x in (-5.6, 5.6):
        m.culm((x, -7.6, -3), (x, -7.6, zt(-7.6)), .5, "BambouV", 4, 8), m.bloc(x, -7.6, Z, 13, .9, .9)
    # hamac au milieu, en hauteur, entre les deux poteaux
    pts = []
    for j in range(11):
        t = j / 10
        for i in range(5):
            s = i / 4 - .5
            pts.append((-5.4 + 10.8 * t, -8.3 + s * 3.0 * (.2 + math.sin(math.pi * t) * .8), 12.0 - 2.0 * math.sin(math.pi * t) + abs(s) * 1.2 * math.sin(math.pi * t)))
    cols = [(j * 5 + i, j * 5 + i + 1, (j + 1) * 5 + i + 1, (j + 1) * 5 + i) for j in range(10) for i in range(4)]
    m.toile("Rouge", pts, cols, .18)
    for s in (-1, 1):
        for k in (-.3, 0, .3):
            m.liane([(s * 5.4, -8.3 + k, 12.0), (s * 5.6, -7.7, 12.6)], .08, "Osier", 4)
    for x, c in ((-4.4, "Safran"), (4.4, "Turquoise")):
        m.etoffe(x, .6, 10.8, 1.8, 5.0, c, 0, 2, .15)
    m.lampe_resine(0, -3.0, zt(-3) - .4, 2.0, 18, 1.1)
    m.jarre(-4.6, -.8, Z, .9, 2.0, "Indigo", False), m.jarre(4.6, -.6, Z, 1.0, 2.2, "Terre", False)
    for x, y in ((-18.6, -8.6), (18.6, -8.8)):
        panier(m, x, y, Z, 1.2, 1.6, "Safran" if x < 0 else "Rouge")
    m.garde([(-6.8, -11.2), (-20.4, -11.2), (-20.4, 10.8), (20.4, 10.8), (20.4, -11.2), (6.8, -11.2)], Z)
    m.point("seuil", 0, -6.0, Z)


# ------------------------------------------------------------------------------------------------- la serre
@modele("feuillancre_maison_serre", "Maison-serre : murs de bambou bas, haute verrière de résine jaune à deux pans et pignons vitrés, orchidées partout.",
        dict(BASE), emprise=(28.4, 26.4), **MAISON)
def serre(m):
    Z = .5
    m.plancher_bas(-13.8, 13.8, -12.6, 12.0, Z)
    A = (-10.4, 10.4, -8.6, 9.2)
    fen = lambda x: (x - 1.9, x + 1.9, 3.8, 8.6)
    m.mur_bambou(A, "S", Z, 11.4, portes=[(10.4 - LP / 2, 10.4 + LP / 2, Z, Z + HP)], fen=[fen(3.6), fen(17.2)], pas=1.5, r=.56)
    m.bx("Charbon", -LP / 2 - .2, -7.8, Z, LP + .4, .3, HP + .1), m.bloc(0, -8.2, Z, Z + HP, LP, .8)
    for c in "ENO":
        m.mur_bambou(A, c, Z, 11.4, fen=[fen(8.9)], pas=1.8, r=.56)
    E, K = 11.4, 25.0
    for s in (-1, 1):                                             # pans vitrés et petits bois
        pts = [(s * 11.6, -9.4, E), (s * 11.6, 10.0, E), (0, 10.0, K), (0, -9.4, K)]
        if s < 0:
            pts = [pts[1], pts[0], pts[3], pts[2]]
        n = Vector((s * (K - E), 0, 11.6)).normalized()
        m.hexa("Verre", pts, [tuple(Vector(p) + n * .3) for p in pts])
        m._pan_col(*pts, .8)
        for i in range(6):
            y = -9.4 + 19.4 * i / 5
            m.culm(Vector((s * 11.8, y, E)) + n * .4, Vector((0, y, K)) + n * .4, .28, "Vivant", 0, 5)
        for t in (0, .36, .7):
            x, z = s * lerp(11.8, 0, t), lerp(E, K, t)
            m.culm(Vector((x, -9.6, z)) + n * .45, Vector((x, 10.2, z)) + n * .45, .34 if not t else .22, "Vivant", 0, 5)
    for y, s in ((-8.6, -1), (9.2, 1)):                           # pignons vitrés
        m.pignon_verre = None
        for a, b in ((-10.8, 0), (0, 10.8)):
            za, zb = E + (K - E) * (1 - abs(a) / 11.6), E + (K - E) * (1 - abs(b) / 11.6)
            m.hexa("Verre", [(a, y - .2, E - .1), (b, y - .2, E - .1), (b, y + .2, E - .1), (a, y + .2, E - .1)], [(a, y - .2, za), (b, y - .2, zb), (b, y + .2, zb), (a, y + .2, za)])
        for x in (-6.4, -3.2, 0, 3.2, 6.4):
            m.culm((x, y + s * .4, E), (x, y + s * .4, E + (K - E) * (1 - abs(x) / 11.6)), .2, "Vivant", 0, 5)
        m.culm((-10.8, y + s * .45, E + .2), (10.8, y + s * .45, E + .2), .42, "Vivant", 0, 6)
        m.anneau("Vivant", (0, y + s * .5, 17.6), 2.6, .3, 14, 4, "Y")
    m.culm((0, -10.2, K + .3), (0, 10.8, K + .3), .5, "Vivant", 3, 8)
    for y in (-10.0, 10.6):
        m.liane([(0, y, K + .3), (0, y * 1.04, K + 1.8), (0, y * .96, K + 2.6)], .3, "Vivant", 6, .1)
    teintes = ("Orchidee", "Violet", "Safran", "Orchidee", "Rouge")
    for i in range(26):                                           # jardinières sous la verrière
        t = i / 25
        x = -11.0 + 22.0 * t
        if i % 2 == 0:
            m.feuillettes((x, -10.0, 11.9), 7, .9, 1.7)
        m.orchidee(x + m.u(-.3, .3), -10.7, 12.0 + m.u(-.2, 1.2), 1.25, teintes[i % 5])
    m.bc("WoodB", 0, -9.9, 11.0, 22.6, 1.6, .9)
    for i in range(30):                                           # grappes grimpantes sur le pignon et les pans
        x = m.u(-8.0, 8.0)
        z = m.u(13.0, 13.0 + (K - 15) * (1 - abs(x) / 11.6))
        m.orchidee(x, -9.5, z, m.u(1.0, 1.5), teintes[i % 5])
        if i % 2:
            m.feuillettes((x + .6, -9.4, z - .5), 5, .6, 1.5)
    for s in (-1, 1):
        for i in range(9):
            y, t = m.u(-8, 9), m.u(.05, .75)
            m.feuillettes((s * (lerp(11.6, 0, t) + .1), y, lerp(E, K, t) + .5), 8, 1.0, 1.9)
            m.orchidee(s * (lerp(11.6, 0, t) + .5), y, lerp(E, K, t) + 1.0, 1.4, teintes[i % 5])
    for x, y, c in ((-7.6, -10.6, "Terre"), (7.8, -10.8, "Turquoise"), (-11.8, -2.0, "Terre"), (11.8, 3.0, "Indigo")):
        m.jarre(x, y, Z, 1.0, 2.2, c, False)
        m.feuillettes((x, y, 3.6), 12, 1.0, 2.0)
        for i in range(3):
            m.orchidee(x + (i - 1) * .9, y - .7, 3.6 + (i % 2), 1.1, teintes[i])
    m.lampe_resine(-4.6, -9.8, 10.4, .8, 14), m.lampe_resine(4.6, -9.8, 10.4, .8, 14)
    m.garde([(-5.0, -11.6), (-13.6, -11.6), (-13.6, 11.8), (13.6, 11.8), (13.6, -11.6), (5.0, -11.6)], Z)
    m.point("seuil", 0, -11.0, Z)


# ------------------------------------------------------------------------------------------------- le champignon
@modele("feuillancre_maison_champignon", "Maison ronde au pied clair sur une console de champignon, grand chapeau rouge à lamelles, consoles étagées derrière.",
        dict(BASE), emprise=(26.2, 26.2), **MAISON)
def champignon(m):
    Z, CY = .5, 1.0
    onde = lambda a, *_: 1 + .035 * math.sin(a * 11)
    m.tour("Lamelle", [(2.4, -3.0), (5.6, -2.4), (11.9, -.4), (12.0, .1)], 30, 0, 0, 0, onde, False)
    m.tour("Chapeau", [(12.05, .05), (11.8, Z - .06), (.02, Z)], 30, 0, 0, 0, onde, False)
    m.tour("Lamelle", [(.02, -3.0), (2.4, -3.0)], 30, 0, 0, 0, None, False)
    m.tour("Sol", [(10.0, Z - .1), (9.8, Z + .06), (.02, Z + .08)], 24, 0, .4)
    m.bloc(0, 0, -1, Z, 17.6, 17.6), m.bloc(0, 0, -1, Z, 17.6, 17.6, 45)
    R = lambda z: F.interp([(8.6, 0), (7.8, 6), (8.4, 13.5)], z)
    o = F.angle_porte(7.9)
    m.coque(R, Z, 13.8, .9, [(*o, Z + HP + .3)], "Lamelle", 26, 5, 0, CY)
    porte_close(m, CY - 8.3, Z)
    m.liane([(5.0 * math.cos(a), CY - 8.55, Z + 6.0 + 5.4 * math.sin(a)) for a in [math.radians(-20 + 220 * i / 12) for i in range(13)]], .42, "Vivant", 6)
    for a in (205, 335, 20, 160, 90):
        w = math.radians(a)
        hublot(m, 8.1 * math.cos(w), CY + 8.1 * math.sin(w), 7.0, a + 90, 1.3)
    cap = [(11.7, 13.0), (11.3, 15.6), (9.6, 19.0), (6.0, 21.6), (.05, 22.8)]
    v = m.revolution("Chapeau", cap + [(.05, 21.8), (5.6, 20.4), (9.0, 17.6), (11.6, 13.4)], 30, 0, CY, onde)
    m.teinter(v, "Chapeau", [melange((150, 36, 40), (240, 126, 50), (q.co.z - 13) / 9.0) if (q.co - Vector((0, CY, q.co.z))).length > 0 else (200, 70, 40) for q in v])
    m.tour("Lamelle", [(.02, 14.6), (7.6, 14.5), (7.6, 13.9), (11.3, 13.15)], 30, 0, CY, 0, None, False)
    for i in range(24 if not m.lod else 0):
        a = TAU * i / 24
        m.culm((7.8 * math.cos(a), CY + 7.8 * math.sin(a), 13.75), (11.1 * math.cos(a), CY + 11.1 * math.sin(a), 13.0), .13, "Vivant", 0, 4)
    for r0, z0, n, e in ((10.4, 17.7, 8, 1.4), (7.6, 20.4, 5, 1.1), (2.6, 22.4, 3, .9)):   # pastilles claires
        for i in range(n):
            a = TAU * i / n + r0
            pente = Matrix.Rotation(math.atan2(3.4, 2.4) if r0 > 9 else .6 if r0 > 5 else .25, 4, "Y")
            with m.a(r0 * math.cos(a), CY + r0 * math.sin(a), z0 + .2, math.degrees(a), pente, e * m.u(.8, 1.2)):
                m.tour("Lamelle", [(1.1, -.15), (.95, .2), (.02, .35)], 9)
    m.col((0, CY, 17.5), (17, 17, 7)), m.col((0, CY, 14.0), (21, 14, 1.4))
    # pied de liane derrière et consoles étagées
    m.liane([(0, 10.8, -3), (.8, 11.4, 6), (.2, 11.6, 16), (-.8, 10.0, 23), (0, 7.0, 27.4)], 1.2, "Vivant", 9, .4)
    m.bloc(.3, 11.2, -3, 16, 2.2, 2.2)
    for x, y, z, r in ((-.6, 9.4, 24.0, 4.4), (1.2, 7.6, 27.4, 3.0)):
        m.tour("Lamelle", [(.3, -1.3), (r * .6, -.8), (r, -.05)], 16, x, y, z, None, False)
        m.tour("Chapeau", [(r, -.05), (r * .8, .9), (.02, 1.5)], 16, x, y, z, None, False)
        m.tour("Lamelle", [(.02, -1.3), (.3, -1.3)], 16, x, y, z, None, False)
    for x, y, z, rz in ((-8.6, 6.0, 9.0, 55), (8.4, 6.4, 4.0, -55)):
        with m.a(x, y, z, rz):
            for i in range(3):
                m.tour("Chapeau", [(.2, -.5), (1.9 - i * .4, -.1), (1.4 - i * .3, .35), (.02, .5)], 10, (i - 1) * 1.1, .4, i * 1.3)
    m.garde([(-5.0, -10.6), (-10.0, -6.6), (-11.8, 0), (-10.0, 6.6), (-4.6, 10.8), (4.6, 10.8), (10.0, 6.6), (11.8, 0), (10.0, -6.6), (5.0, -10.6)], Z, 3.6, "Vivant")
    m.lampe_resine(-5.0, -10.0, 12.9, 1.6, 14), m.lampe_resine(5.0, -10.0, 12.9, 1.6, 14)
    m.point("seuil", 0, -10.0, Z)


# ------------------------------------------------------------------------------------------------- la maison des Baumes
BA = (-14.6, 14.6, -10.0, 11.4)
BH = 14.0


@modele("maison_des_baumes", "Maison de la guérisseuse : grand toit de douze feuilles, frange de mousse, gouttières de bambou qui chantent dans des jarres. Intérieur à part.",
        dict(BASE), emprise=(40.4, 32.4), visitable=True, interieur="maison_des_baumes_interieur", tri=45000, pieces=8, lods=(1, 2))
def baumes(m):
    Z, CY = 1.0, .7
    m.plancher_bas(-19.2, 19.2, -15.0, 15.0, Z)
    fen = lambda x: (x - 2.2, x + 2.2, 4.6, 9.4)
    m.mur_bambou(BA, "S", Z, BH, portes=[(14.6 - LP / 2, 14.6 + LP / 2, Z, Z + HP)], fen=[fen(5.2), fen(24.0)], pas=1.8, r=.6, dedans=True)
    m.mur_bambou(BA, "N", Z, BH, fen=[fen(7.0), fen(22.2)], pas=2.0, r=.6)
    for c in "EO":
        m.mur_bambou(BA, c, Z, BH, fen=[fen(10.7)], pas=1.9, r=.6)
    v = m.hexa("Vannerie", [(-14.8, CY - 11.0, 13.8), (14.8, CY - 11.0, 13.8), (14.8, CY + 11.0, 13.8), (-14.8, CY + 11.0, 13.8)],
               [(-7.0, CY - 3.0, 23.6), (7.0, CY - 3.0, 23.6), (7.0, CY + 3.0, 23.6), (-7.0, CY + 3.0, 23.6)])
    m.bloc(0, CY, 13.8, 14.8, 29, 21)
    for i in range(12):                                           # douze grandes feuilles
        a = TAU * (i + .5) / 12
        d, lat = Vector((math.cos(a), math.sin(a), 0)), Vector((-math.sin(a), math.cos(a), 0))

        def f(u, v_, d=d, lat=lat, i=i):
            r = lerp(.04, 1.0, u)
            w = r * math.pi / 12 * 1.3 * max(.25, math.sin(math.pi * min(.93, .2 + .76 * u)) ** .45)
            p = d * r + lat * (v_ * w)
            return 19.4 * p.x, CY + 15.2 * p.y, 27.0 - 12.6 * u ** 1.15 + (.5 if i % 2 else 0) - .7 * v_ * v_
        m.limbe(f, None, ("Palme", "PalmeC", "PalmeT", "PalmeC")[i % 4], None, 8, 2, .4, 2, False, .1, .42)
    for i in range(12):
        a0, a1 = TAU * i / 12, TAU * (i + 1) / 12
        P = lambda a, k, z: (19.0 * k * math.cos(a), CY + 15.0 * k * math.sin(a), z)
        m._pan_col(P(a0, 1, 15.0), P(a1, 1, 15.0), P(a1, .15, 26.4), P(a0, .15, 26.4), 1.0, n=3)
    m.tour("Vivant", [(1.6, 26.4), (.8, 28.2), (.05, 29.2)], 8, 0, CY)
    m.feuillettes((0, CY, 28.0), 18, 1.2, 2.4)
    for i in range(30 if not m.lod else 12):                      # frange de mousse sous l'égout
        n = 30 if not m.lod else 12
        a = TAU * (i + .5) / n
        x, y = 18.2 * math.cos(a), CY + 14.2 * math.sin(a)
        if y < -8 and abs(x) < 6.5:
            continue
        h = 2.0 + 2.6 * abs(math.sin(i * 2.3))
        m.etoffe(x, y, 14.5, 2.6, h, "Mousse", math.degrees(math.atan2(15.2 * math.cos(a), -19.0 * math.sin(a))), 1, .18, .12)
    for s in (-1, 1):                                             # gouttières de bambou, tubes qui sonnent, jarres
        m.culm((s * 18.4, -9.0, 13.4), (s * 18.4, 9.0, 12.4), .45, "BambouV", 3, 8)
        m.culm((s * 18.4, 9.0, 12.5), (s * 17.6, 12.6, 9.4), .34, "BambouV", 1, 6)
        m.culm((s * 18.4, 9.0, -3), (s * 18.4, 9.0, 12.2), .4, "Vivant", 3, 6), m.culm((s * 18.4, -9.0, -3), (s * 18.4, -9.0, 13.2), .4, "Vivant", 3, 6)
        m.culm((s * 17.6, 12.8, 9.2), (s * 17.6, 13.0, 4.0), .05, "Eau", 0, 4)
        m.jarre(s * 17.4, 13.0, Z, 1.4, 2.9, "Terre")
        for i in range(5):
            y = -12.0 + i * .9
            x, y = s * 15.6 + i * s * .1, CY - 11.6 + i * .8
            m.culm((x, y, 13.6), (x, y, 11.6 - i * .2), .05, "Osier", 0, 4)
            m.culm((x, y, 11.6 - i * .2), (x, y, 9.4 - i * .45), .26, "Bambou", 1, 6)
    for x in (-5.4, 5.4):
        m.lampe_resine(x, -11.4, 13.6, 1.4, 16)
        m.feuillettes((x * 1.15, -10.8, 11.0), 8, .8, 1.6, ("PalmeC", "Palme"), True)
    for x, c in ((-12.0, "Turquoise"), (12.0, "Violet")):
        m.jarre(x, -11.6, Z, 1.1, 2.3, c, False)
    m.bx("WoodB", -5.0, -16.0, -3, 10.0, 1.05, 3.5, .02), m.bloc(0, -15.5, -1, .5, 10.0, 1.05)
    m.garde([(-5.2, -14.8), (-19.0, -14.8), (-19.0, 14.8), (19.0, 14.8), (19.0, -14.8), (5.2, -14.8)], Z)
    m.point("seuil", 0, -13.0, Z)


@modele("maison_des_baumes_interieur", "Salle de soins : trois lits suspendus, rideaux de mousse, herbes qui sèchent, table aux baumes, gouttière intérieure.",
        dict(DEDANS), groupe="maison_des_baumes", visitable=True, emprise=(30, 23), tri=30000, pieces=8, lods=(1,))
def baumes_int(m):
    x0, x1, y0, y1 = BA
    z = 1.06
    m.bx("Sol", x0 + .7, y0 + .7, z - .2, x1 - x0 - 1.4, y1 - y0 - 1.4, .2)
    for i in range(1, 13):
        m.bx("Wood", x0 + .7, y0 + .7 + i * 1.55, z - .02, x1 - x0 - 1.4, .06, .05)
    m.plafond(x0 + .5, x1 - .5, y0 + .5, y1 - .5, 13.7, 3.6, .8, cle="Vannerie")
    for x, c in ((-9.6, "Turquoise"), (0, "Violet"), (9.6, "Safran")):   # lits suspendus, tête au fond
        m.bc("WoodB", x, 6.6, 3.0, 4.0, 7.0, .35), m.bloc(x, 6.6, z, 3.4, 4.0, 7.0)
        m.bc("Soie", x, 6.6, 3.45, 3.6, 6.6, .6, 0, .05), m.bc(c, x, 5.4, 3.82, 3.75, 3.8, .2), m.bc("SoieB", x, 9.2, 4.0, 2.6, 1.3, .55, 0, .1)
        for sx in (-1.8, 1.8):
            for sy in (-3.3, 3.3):
                m.culm((x + sx, 6.6 + sy, 3.0), (x + sx * .9, 6.6 + sy * .9, 13.8), .1, "Osier", 0, 4)
    for x in (-4.8, 4.8):                                         # rideaux de mousse entre les lits
        m.culm((x, 2.4, 11.0), (x, 10.8, 11.0), .2, "Vivant", 0, 5)
        for i in range(5):
            m.etoffe(x, 3.2 + i * 1.75, 10.9, 1.7, 6.6 + (i % 3) * .5, "Mousse", 90, 2, .2, .14)
        m.bloc(x, 6.6, 3.4, 11, .5, 8.6)
    for y in (-7.0, -1.6):                                        # herbes qui sèchent
        m.liane([(-13.6, y, 12.6), (0, y, 11.8), (13.6, y, 12.6)], .09, "Osier", 4)
        for i in range(11):
            x = -12.0 + i * 2.4
            q = 12.6 - .8 * (1 - (x / 13.6) ** 2)
            m.culm((x, y, q), (x, y, q - .6), .06, "Osier", 0, 4)
            m.feuillettes((x, y, q - 1.3), 6, .5, 1.3, (("PalmeC", "Palme"), ("PalmeT", "PalmeC"), ("Palme", "Palme"))[i % 3], True)
    m.bc("WoodB", -9.0, -5.0, z + 2.9, 6.0, 3.0, .4), m.bloc(-9.0, -5.0, z, z + 3.1, 6.0, 3.0)
    for x in (-11.4, -6.6):
        for y in (-6.1, -3.9):
            m.culm((x, y, z), (x, y, z + 2.7), .3, "Vivant", 0, 6)
    for i, c in enumerate(("Indigo", "Turquoise", "Rouge", "Violet", "Safran")):
        m.jarre(-11.2 + i * 1.1, -4.6 - (i % 2) * .8, z + 3.1, .4, .9 + (i % 3) * .2, c, False, False)
    m.tour("StoneB", [(.5, 0), (.9, .7), (.7, .7), (.02, .3)], 10, -6.9, -5.6, z + 3.1)
    for zz in (4.4, 6.8, 9.2):                                    # étagères aux baumes
        m.bc("WoodB", 13.0, -4.6, zz, 1.3, 7.0, .25)
        for i in range(6):
            m.jarre(13.0, -7.4 + i * 1.1, zz + .12, m.u(.35, .5), m.u(.7, 1.3), ("Terre", "Indigo", "Safran", "Turquoise", "Violet", "Rouge")[(i + int(zz)) % 6], False, False)
    m.bloc(13.0, -4.6, z, 9.4, 1.4, 7.2)
    m.culm((-13.4, -1.0, 9.6), (-13.4, 9.6, 8.4), .36, "BambouV", 2, 6)
    m.culm((-13.4, 9.6, 8.3), (-13.4, 9.8, 3.4), .05, "Eau", 0, 4)
    m.jarre(-13.0, 10.0, z, .8, 2.2, "Terre")
    m.bx("Turquoise", -3.4, -6.4, z, 6.8, 8.0, .08), m.bx("Safran", -2.7, -5.7, z + .02, 5.4, 6.6, .08)
    for x, y, c in ((5.0, -5.0, "Rouge"), (7.2, -3.2, "Violet")):
        m.tour(c, [(.9, z), (1.15, z + .35), (.9, z + .65), (.02, z + .7)], 10, x, y)
    m.tour("Terre", [(.5, z), (1.0, z + .8), (.9, z + 1.0), (.02, z + .9)], 10, 6.6, -6.0), m.bloc(6.6, -6.0, z, z + 1.0, 1.8, 1.8)
    for x, y in ((-7.0, -2.0), (7.0, -2.0), (0, 4.0)):
        m.lampe_resine(x, y, 14.6, 3.4, 22, 1.2, 1.3)
    m.point("entree", 0, -7.5, z), m.point("lit_milieu", 0, 1.6, z), m.point("lit_gauche", -9.6, 1.6, z), m.point("lit_droit", 9.6, 1.6, z), m.point("table", -5.0, -4.0, z)


# ------------------------------------------------------------------------------------------------- la tribune
@modele("tribune_floraison", "Quatre gradins de branches face à la fleur (vers -Y), escalier central, coussins, mâts à fanions.",
        dict(BASE), emprise=(40.4, 16.6), visitable=True, tri=30000, pieces=6, lods=(1, 2))
def tribune(m):
    for i in range(4):
        y0, y1, z = -6.0 + 3.5 * i, -2.5 + 3.5 * i, 2.4 * (i + 1)
        for a, b in ((-19.4, -3.2), (3.2, 19.4)):
            m.tablier(a, b, y0, y1, z, "X", 1.1, solives=False, col=False)
            m.bloc((a + b) / 2, (y0 + y1) / 2, z - .7, z, b - a, y1 - y0)
            m.culm((a, y0 + .15, z - .45), (b, y0 + .15, z - .45), .42, "Vivant", 3, 7)
            for x in (a + .5, (a + b) / 2, b - .5):
                m.liane([(x, y0 + .6, -3), (x + .25, y0 + .3, z * .5), (x, y0 + .5, z - .5)], .42, "Vivant", 6, .34)
                m.bloc(x, y0 + .5, -3, z - .7, .7, .7)
            n = 4
            for k in range(n):                                    # tressage sous le nez du gradin, coussins dessus
                x = a + (b - a) * (k + .5) / n
                if i:
                    m.culm((a + (b - a) * k / n, y0 + .35, z - 2.3), (a + (b - a) * (k + 1) / n, y0 + .35, z - .7), .14, "Osier", 0, 4)
                    m.culm((a + (b - a) * (k + 1) / n, y0 + .35, z - 2.3), (a + (b - a) * k / n, y0 + .35, z - .7), .14, "Osier", 0, 4)
                c = ("Rouge", "Safran", "Indigo", "Violet", "Turquoise")[(k + i * 2 + (a > 0)) % 5]
                m.tour(c, [(1.0, z), (1.25, z + .25), (.95, z + .5), (.02, z + .55)], 10, x, y1 - 1.3)
    for k in range(8):                                            # escalier central
        y, z = -7.75 + 1.75 * k, 1.2 * (k + 1)
        m.bx("WoodB", -3.2, y, z - .55, 6.4, 1.8, .55, .02), m.bloc(0, y + .875, z - .7, z, 6.4, 1.75)
    m.bx("WoodB", -3.2, 6.25, 9.05, 6.4, 1.75, .55, .02), m.bloc(0, 7.12, 8.9, 9.6, 6.4, 1.75)
    for s in (-1, 1):
        m.culm((s * 3.2, -7.6, .4), (s * 3.2, 6.4, 9.4), .4, "Vivant", 3, 7)
        for y in (-2.0, 3.0, 7.4):
            m.liane([(s * 3.0, y, -3), (s * 3.0, y, max(1.0, 1.2 * ((y + 7.75) / 1.75) - .6))], .35, "Vivant", 6)
    m.garde([(-19.3, 8.0), (19.3, 8.0)], 9.6, 4.0)
    for s in (-1, 1):                                             # garde-corps de côté, en escalier
        for i in range(1, 4):
            y0, z = -6.0 + 3.5 * i, 2.4 * (i + 1)
            m.garde([(s * 19.3, y0), (s * 19.3, y0 + 3.5)], z, 3.6)
        m.liane([(s * 19.3, -6.6, -3), (s * 19.5, -5.8, 2.6), (s * 19.3, 0, 6.8), (s * 19.3, 6.0, 9.4)], .5, "Vivant", 7)
    for x, c in ((-18.4, "Rouge"), (-9.6, "Safran"), (9.6, "Turquoise"), (18.4, "Violet")):
        m.culm((x, 7.6, -3), (x, 7.6, 12.6), .35, "BambouV", 4, 8), m.bloc(x, 7.6, -3, 9, .7, .7)
        m.culm((x - 1.2, 7.3, 12.4), (x + 1.2, 7.3, 12.4), .18, "Vivant", 0, 5)
        m.etoffe(x, 7.2, 12.3, 2.0, 2.4, c, 0, 2, .2)
        m.feuillettes((x, 7.5, 13.0), 7, .35, 1.0)
    for a, b in ((-18.4, -9.6), (-9.6, 9.6), (9.6, 18.4)):        # guirlandes
        m.liane([(a, 7.6, 12.4), ((a + b) / 2, 7.6, 11.4), (b, 7.6, 12.4)], .1, "Osier", 4)
        for k in range(1, 6):
            x = lerp(a, b, k / 6)
            q = 12.4 - 1.0 * (1 - (2 * k / 6 - 1) ** 2)
            m.feuille(("Orchidee", "Safran", "PalmeC", "Turquoise")[k % 4], (x, 7.6, q), (0, 0, -1), (0, -1, 0), 1.0, .6)
    for x in (-18.0, 18.0):
        m.lampe_resine(x, 7.0, 12.0, .7, 16)
    m.point("pied", 0, -9.0, 0), m.point("bas_gauche", -11.0, -4.0, 2.4), m.point("haut_gauche", -14.0, 6.0, 9.6), m.point("haut_droit", 14.0, 6.0, 9.6), m.point("milieu", 8.0, -.5, 4.8)


# ------------------------------------------------------------------------------------------------- planche
PL.VUES["4"] = (4, [(n, "entier", False) for n in ("feuillancre_appentis", "feuillancre_appentis_cordes", "feuillancre_appentis_paniers", "feuillancre_maison_cordier",
                                                   "feuillancre_maison_ruche", "feuillancre_maison_cosse", "feuillancre_maison_double", "feuillancre_maison_serre",
                                                   "feuillancre_maison_champignon", "maison_des_baumes")]
                + [("maison_des_baumes_interieur", "cam:-10;-8.5;9;3;6;3.5;16", False), ("tribune_floraison", "entier", False)])
F.TEMOINS.update(maison_des_baumes_interieur=(3.0, -2.0, 1.1))
_composer = PL.composer


def _comp(lot, vue):
    vue.__globals__["ANGLES"].update(entier=(-24, 17, 1.6))
    _composer(lot, vue)


PL.composer = _comp
