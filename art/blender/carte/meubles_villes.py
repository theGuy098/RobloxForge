"""24 meubles de ville pour les intérieurs d'Auréval, Hautépine, Croquevase, Selvent, Cantelame et Feuillancre (demande 25).

    sh tools/blender/file4.sh art/blender/carte/meubles_villes.py -- [--only a,b]      exporte GLB, LOD1 et manifeste
    sh tools/blender/file4.sh art/blender/carte/meubles_villes.py -- --planche [--cases 0,3]
    sh tools/blender/file4.sh tools/blender/controle_studio.py -- meubles_villes

Repère : 1 unité = 1 stud, Z haut, devant vers -Y, dos (contre le mur) vers +Y, base à z = 0 au milieu de l'emprise.
S'appuie sur aureval_portes_outils.py (lu, jamais modifié). Les vues relisent les GLB exportés.
"""
import json
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
import numpy as np  # noqa: E402
import aureval_portes_outils as B  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

O = B.O
DOMAINE = "meubles_villes"
SORTIE = os.path.join(O.ART, "export", "carte", DOMAINE)
BROUILLON = "/tmp/claude-0/s/466780341681/scratchpad/meubles"
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
lerp, TAU = B.lerp, math.tau
RX = Matrix.Rotation(math.pi / 2, 4, "X")

# clé : (couleur, pièce). Une pièce = une matière dans Studio.
CLES = dict(Wood=((134, 94, 62), "Wood"), WoodB=((170, 126, 84), "Wood"), Charbon=((66, 58, 54), "Stone"),
            Cloth=((64, 96, 150), "Cloth"), ClothB=((226, 214, 186), "Cloth"), ClothC=((160, 70, 52), "Cloth"),
            Fer=((80, 80, 86), "Metal"), Trim=((92, 90, 92), "Metal"), Or=((214, 170, 82), "Metal"), Cuivre=((184, 116, 74), "Metal"), Etain=((170, 174, 178), "Metal"),
            Stone=((190, 178, 158), "Stone"), StoneB=((214, 204, 184), "Stone"),
            Terre=((174, 108, 72), "Clay"), Email=((222, 222, 212), "Clay"), Papier=((236, 224, 192), "Paper"), Glow=((255, 190, 100), "Glow"),
            Foliage=((96, 128, 72), "Leaf"), Paille=((204, 172, 104), "Straw"))
MAT = dict(Wood=("Wood", "bois"), Cloth=("Fabric", "tapis"), Metal=("Metal", "metal_martele"), Stone=("Limestone", "pierre_lisse"), Clay=("SmoothPlastic", None),
           Paper=("SmoothPlastic", None), Glow=("Neon", None), Leaf=("Fabric", None), Straw=("Fabric", None))
TEINTES = dict({k: v for k, v in CLES.items()}, _matieres=MAT, _mousse=0.0, _usure=.8, _ao=.55)
MODELES = []


def meuble(nom, regions, variante, notes):
    """variante = (nom de la seconde teinte, {pièce: couleur ou facteur})."""
    def deco(fn):
        MODELES.append(dict(nom=nom, fn=fn, regions=regions, variante=variante, notes=notes))
        return fn
    return deco


TOUTES = ["aureval", "hautepine", "croquevase", "selvent", "cantelame", "feuillancre"]


def planche_(m, x0, x1, y0, y1, z0, z1, cle="Wood", g=.05):
    m.biseau(cle, ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (x1 - x0, y1 - y0, z1 - z0), g)


def caisson(m, w, d, h, n=1, fond=True, pied=.35):
    """Meuble ouvert : deux joues, fond, n tablettes, chapeau ; base sur plinthe."""
    for s in (-1, 1):
        planche_(m, *sorted((s * w / 2, s * (w / 2 - .25))), -d / 2, d / 2, 0, h)
    if fond:
        for i in range(max(1, round(w / .9))):
            k = max(1, round(w / .9))
            planche_(m, lerp(-w / 2 + .2, w / 2 - .2, i / k), lerp(-w / 2 + .2, w / 2 - .2, (i + 1) / k) - .03, d / 2 - .18, d / 2 - .02, pied, h - .15, "Wood" if i % 2 else "WoodB", .02)
    for i in range(n + 1):
        z = lerp(pied, h - .2, i / n)
        planche_(m, -w / 2 + .15, w / 2 - .15, -d / 2 + .08, d / 2 - .1, z - .11, z + .11, "WoodB", .03)
    planche_(m, -w / 2 - .18, w / 2 + .18, -d / 2 - .15, d / 2 + .05, h - .1, h + .2, "Wood", .08)
    planche_(m, -w / 2 - .05, w / 2 + .05, -d / 2 - .03, d / 2, 0, pied, "Wood", .05)
    m.col((0, 0, h / 2), (w, d, h))
    return [lerp(pied, h - .2, i / n) + .11 for i in range(n)]


def bouteille(m, x, y, z, cle, h=1.1, r=.24, n=7):
    m.tour(cle, [(r * .8, 0), (r, h * .15), (r, h * .6), (r * .35, h * .75), (r * .3, h * .95), (r * .42, h)], n, x, y, z)


def jarre(m, x, y, z, e=1.0, cle="Terre", n=10, couvercle=None):
    m.tour(cle, [(.45 * e, 0), (.85 * e, .5 * e), (.95 * e, 1.2 * e), (.7 * e, 1.9 * e), (.4 * e, 2.15 * e), (.55 * e, 2.4 * e), (.42 * e, 2.4 * e)], n, x, y, z)
    if couvercle:
        m.tour(couvercle, [(.56 * e, 2.34 * e), (.5 * e, 2.55 * e), (.12 * e, 2.62 * e), (.16 * e, 2.82 * e), (.02, 2.86 * e)], n, x, y, z)


def rouleau(m, cle, x0, x1, y, z, r, n=8):
    m.tour(cle, [(r * .7, x0), (r, x0 + .12), (r, x1 - .12), (r * .7, x1)], n, 0, y, z, m=Matrix.Rotation(math.pi / 2, 4, "Y"))


def coussin(m, x, y, z, w, d, h, cle, rz=0.0):
    with m.a(x, y, z, rz):
        e = min(w, d, h) * .42
        m.biseau(cle, (0, 0, h / 2), (w, d, h), e)


def pieds(m, w, d, h, r=.2, cle="Wood", n=6):
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.tour(cle, [(r * .7, 0), (r, h * .15), (r * .75, h * .3), (r * 1.1, h * .75), (r * 1.1, h)], n, sx * w / 2, sy * d / 2, 0)


# ================================================================================================ comptoirs et rangements
@meuble("comptoir_bois", TOUTES, ("clair", dict(Wood=(196, 156, 108), Metal=(96, 100, 108))), "Comptoir de 9 x 2,6, dessus à 3,6 ; le marchand se tient côté +Y.")
def comptoir(m):
    planche_(m, -4.3, 4.3, -.8, .2, 0, .5, "Wood", .06)
    planche_(m, -4.4, 4.4, -.9, .5, .5, 3.2, "Wood", .06)
    for i in range(4):
        x = -3.3 + i * 2.2
        planche_(m, x - .85, x + .85, -1.04, -.86, .85, 2.85, "WoodB", .07)
        planche_(m, x - .55, x + .55, -1.14, -1.0, 1.2, 2.5, "Wood", .06)
    planche_(m, -4.6, 4.6, -1.3, 1.0, 3.2, 3.6, "WoodB", .1)
    for x in (-4.4, 4.4):
        m.poutre("Wood", (x, -1.05, 0), (x, -1.05, 3.2), .42, .42, g=.05)
    m.tube("Trim", [(-4.3, -1.55, .85), (4.3, -1.55, .85)], .12, 6)
    for x in (-3.9, 0, 3.9):
        m.poutre("Trim", (x, -1.55, .85), (x, -.9, .85), .14)
    for z in (.9, 2.3):
        planche_(m, -4.1, 4.1, .45, .85, z - .1, z + .1, "WoodB", .03)
    m.col((0, -.15, 1.8), (9.2, 2.3, 3.6))
    m.point("marchand", 0, 2.2, 0)


@meuble("etagere_taverne", TOUTES, ("noyer", dict(Wood=(96, 66, 48), Metal=(150, 122, 74), Clay=(120, 140, 130))), "Étagère de bar : tonnelet, bouteilles de terre, chopes et lanterne.")
def etagere_taverne(m):
    Z = caisson(m, 6.4, 1.6, 7.0, 3)
    with m.a(-1.6, -.1, Z[1] + .72):
        m.tour("WoodB", [(.6, -.9), (.75, -.3), (.75, .3), (.6, .9)], 10, m=Matrix.Rotation(math.pi / 2, 4, "Y"))
        for q in (-.6, .6):
            m.anneau("Trim", (q, 0, 0), .72, .07, 10, 4, "X")
        m.cyl("Trim", (0, -.7, -.3), (0, -1.0, -.3), .1, n=5)
    for i in range(5):
        bouteille(m, .5 + i * .52, m.u(-.25, .25), Z[1], "Terre" if i % 2 else "Email", m.u(.95, 1.35))
    for i in range(5):
        m.chope(-2.5 + i * 1.15, -.15, Z[2], 1.1)
    for i in range(3):
        jarre(m, -2.0 + i * 1.3, 0, Z[0], .55, "Terre", 9, "WoodB")
    for i in range(3):
        m.bol(1.6, -.1, Z[0] + i * .2, .55, "Email")
    with m.a(2.6, -.2, Z[2]):
        m.tour("Trim", [(.3, 0), (.34, .12), (.1, .2)], 6)
        m.tour("Glow", [(.2, .2), (.28, .55), (.2, .9)], 6)
        m.tour("Trim", [(.34, .88), (.1, 1.15), (.02, 1.2)], 6)
    m.lumiere(2.6, -.9, Z[2] + .6, 16, .9)


@meuble("etagere_marchandises", TOUTES, ("peinte", dict(Wood=(96, 128, 124), Cloth=(206, 150, 70))), "Étagère de boutique : sacs, rouleaux d'étoffe, paniers, caissettes.")
def etagere_marchandises(m):
    Z = caisson(m, 6.0, 1.9, 6.6, 3)
    for i in range(3):
        m.sac(-1.9 + i * 1.5, -.1, Z[0], .66)
    for k, (dx, dz) in enumerate(((-1.9, .3), (-1.25, .3), (-1.57, .84))):
        rouleau(m, ("Cloth", "ClothC", "ClothB")[k], dx - .3, dx + .3, -.1, Z[1] + dz, .3)
    for i in range(3):
        planche_(m, -.3 + i * 1.0, .55 + i * 1.0, -.7, .4, Z[1], Z[1] + .65 + .2 * (i % 2), "WoodB")
    for i in range(4):
        bouteille(m, -2.1 + i * .65, -.1, Z[2], "Email" if i % 2 else "Terre", .95, .25)
    for i in range(5):
        m.bx(("ClothC", "Cloth", "ClothB")[i % 3], .5 + i * .42, -.7, Z[2], .36, 1.0, m.u(.9, 1.3), g=.05)


@meuble("etagere_fioles", ["croquevase", "aureval", "feuillancre"], ("sombre", dict(Wood=(84, 62, 52), Clay=(130, 176, 150))), "Apothicairerie : fioles, bocaux, bottes d'herbes pendues, tiroirs.")
def etagere_fioles(m):
    Z = caisson(m, 5.4, 1.5, 7.4, 4, pied=2.0)
    for i in range(4):
        x = -1.9 + i * 1.27
        planche_(m, x - .55, x + .55, -.86, -.7, .5, 1.65, "WoodB", .05)
        m.tour("Or", [(.05, 0), (.13, .08), (.05, .2)], 6, x, -.86, 1.1, m=RX)
    for k, z in enumerate(Z[1:]):
        x = -2.2
        while x < 2.2:
            r = m.u(.2, .34)
            bouteille(m, x + r, m.u(-.25, .2), z, ("Email", "Terre", "Email")[m.rng.randrange(3)], m.u(.7, 1.15), r, 6)
            x += 2 * r + m.u(.15, .35)
    for x in (-1.6, -.2, 1.4):                                 # bottes pendues sous la corniche
        m.cyl("WoodB", (x, -.82, 7.3), (x, -.82, 6.7), .04, n=4)
        for q in range(3):
            m.tour("Foliage", [(.04, 0), (.24 - q * .03, -.45), (.04, -.95)], 5, x + (q - 1) * .2, -.82, 6.75)


@meuble("armoire_chene", ["aureval", "hautepine", "croquevase"], ("peinte", dict(Wood=(112, 138, 130), Metal=(206, 166, 90))), "Armoire à deux portes et corniche, 4,6 x 1,9 x 7,6.")
def armoire_(m):
    planche_(m, -2.3, 2.3, -.95, .95, .35, 7.2, "WoodB", .06)
    planche_(m, -2.4, 2.4, -1.03, 1.02, 0, .45, "Wood", .06)
    planche_(m, -2.45, 2.45, -1.08, 1.05, 7.1, 7.35, "Wood", .06)
    planche_(m, -2.62, 2.62, -1.25, 1.12, 7.3, 7.6, "WoodB", .1)
    for s in (-1, 1):
        planche_(m, s * 2.2 - .17, s * 2.2 + .17, -1.1, -.9, .4, 7.15, "Wood", .03)
        for z0, z1 in ((.8, 3.4), (3.9, 6.8)):
            planche_(m, *sorted((s * .14, s * 1.9)), -1.06, -.9, z0, z1, "Wood", .07)
            planche_(m, *sorted((s * .42, s * 1.62)), -1.13, -1.0, z0 + .3, z1 - .3, "WoodB", .06)
        m.tour("Trim", [(.05, 0), (.17, .1), (.05, .24)], 8, s * .3, -1.1, 3.65, m=RX)
        for z in (1.4, 6.0):
            planche_(m, s * 2.1 - .18, s * 2.1 + .18, -1.17, -1.05, z, z + .7, "Trim", .03)
    m.col((0, 0, 3.8), (5.0, 2.1, 7.6))


@meuble("vaisselier", ["aureval", "hautepine", "selvent"], ("clair", dict(Wood=(190, 150, 104), Clay=(120, 140, 190))), "Buffet à deux portes surmonté d'un dressoir d'assiettes.")
def vaisselier(m):
    planche_(m, -2.9, 2.9, -.9, .9, 0, 3.0, "Wood", .08)
    for s in (-1, 1):
        planche_(m, s * 1.4 - 1.2, s * 1.4 + 1.2, -1.04, -.86, .45, 2.2, "WoodB", .07)
        planche_(m, s * 1.4 - 1.1, s * 1.4 + 1.1, -1.04, -.86, 2.35, 2.85, "WoodB", .05)
        m.tour("Or", [(.05, 0), (.15, .08), (.05, .2)], 8, s * .45, -1.04, 1.4, m=RX)
    planche_(m, -3.1, 3.1, -1.1, 1.0, 3.0, 3.35, "WoodB", .09)
    for s in (-1, 1):
        planche_(m, s * 2.8 - .14, s * 2.8 + .14, .1, .85, 3.35, 7.0, "Wood", .05)
    planche_(m, -2.9, 2.9, .65, .85, 3.35, 6.9, "Wood", .02)
    planche_(m, -3.15, 3.15, -.05, .95, 6.9, 7.3, "Wood", .1)
    for z in (4.6, 5.9):
        planche_(m, -2.75, 2.75, .05, .7, z - .09, z + .09, "WoodB", .03)
        planche_(m, -2.75, 2.75, .02, .14, z + .2, z + .34, "WoodB", .03)
    for z in (4.69, 5.99):
        for i in range(5):
            x = -2.2 + i * 1.1
            m.tour("Email", [(.05, 0), (.5, .04), (.55, .1), (.38, .12), (.05, .1)], 12, x, .55, z + .5, m=RX @ Matrix.Rotation(math.radians(-10), 4, "X"))
    for i in range(3):
        m.cruche(-1.8 + i * 1.4, -.2, 3.35, 1.0, "Terre" if i != 1 else "Email")
    for i in range(3):
        m.bol(2.0, -.2, 3.35 + i * .19, .5, "Email")
    m.col((0, 0, 1.7), (6.2, 2.1, 3.4)), m.col((0, .5, 5.3), (6.0, 1.0, 3.9))


# ================================================================================================ couchages
@meuble("lit_bois", ["aureval", "croquevase"], ("vert", dict(Cloth=(108, 136, 92), Wood=(118, 80, 54))), "Lit à panneaux, tête en +Y.")
def lit_bois(m):
    m.lit(0, 0, 0, 0, 7.8, 4.6, "ClothC")
    for sx in (-1, 1):
        for y in (-3.9, 3.9):
            m.tour("WoodB", [(.18, 0), (.34, .2), (.14, .36), (.26, .55), (.03, .72)], 8, sx * 2.3, y, 4.6 if y > 0 else 2.8)
    coussin(m, 0, -2.5, 2.3, 4.4, 1.5, .42, "ClothB")
    m.point("assise_1", -2.0, 0, 2.6), m.point("couchage", 0, .5, 2.7)


@meuble("lit_fourrures", ["hautepine", "selvent"], ("gris", dict(Cloth=(150, 146, 140), Wood=(120, 100, 84))), "Lit de rondins couvert de peaux.")
def lit_fourrures(m):
    for sx in (-1, 1):
        for y, h in ((-3.8, 2.4), (3.8, 4.4)):
            m.tour("Wood", [(.5, 0), (.48, h - .2), (.3, h), (.05, h + .1)], 9, sx * 2.4, y, 0)
        rouleau_y = (sx * 2.4, -3.8), (sx * 2.4, 3.8)
        m.cyl("WoodB", (*rouleau_y[0], 1.3), (*rouleau_y[1], 1.3), .36, n=9)
    for z in (1.4, 2.3, 3.2):
        m.cyl("WoodB", (-2.4, 3.8, z), (2.4, 3.8, z), .34, n=9)
    m.cyl("WoodB", (-2.4, -3.8, 1.5), (2.4, -3.8, 1.5), .34, n=9)
    planche_(m, -2.2, 2.2, -3.7, 3.7, 1.0, 1.5, "Wood")
    coussin(m, 0, 0, 1.5, 4.4, 7.3, .8, "ClothB")
    coussin(m, 0, -1.3, 2.05, 4.75, 4.6, .55, "ClothC")
    for cx, cy, rx, ry, z, c in ((-.3, -1.9, 2.0, 1.7, 2.55, "ClothB"), (.5, .5, 1.8, 1.4, 2.62, "ClothB")):   # peaux à bords déchiquetés
        pts = []
        for i in range(22):
            a, q = TAU * i / 22, (1.0 if i % 2 else .78) * m.u(.9, 1.1)
            pts.append((cx + rx * q * math.cos(a), cy + ry * q * math.sin(a)))
        m.prisme(c, pts, -.07, .07, m=Matrix.Translation((0, 0, z)) @ RX)
    coussin(m, 0, 2.7, 2.25, 3.4, 1.4, .7, "ClothB")
    m.col((0, 0, 1.3), (5.4, 8.1, 2.6))
    m.point("assise_1", -2.2, 0, 2.7), m.point("couchage", 0, 0, 2.8)


@meuble("couchage_feutre", ["selvent"], ("indigo", dict(Cloth=(70, 82, 140), Wood=(150, 110, 70))), "Couchage de yourte : estrade basse, feutres roulés et coussins.")
def couchage_feutre(m):
    planche_(m, -2.7, 2.7, -4.0, 4.0, 0, .55, "Wood", .1)
    coussin(m, 0, 0, .5, 5.0, 7.6, .65, "ClothB")
    coussin(m, 0, -.8, .95, 5.2, 5.6, .35, "ClothC")
    for i, y in enumerate((-2.9, -1.3, .3, 1.5)):
        planche_(m, -2.62, 2.62, y - .18, y + .18, 1.24, 1.35, "Cloth" if i % 2 else "ClothB", .03)
    rouleau(m, "ClothC", -2.4, 2.4, 3.3, 1.75, .65, 10)
    for x in (-1.3, 1.3):
        coussin(m, x, 2.2, 1.15, 1.9, 1.2, .7, "Cloth", m.u(-10, 10))
    rouleau(m, "ClothB", -2.0, 2.0, -3.4, 1.55, .4, 8)
    for s in (-1, 1):
        for i in range(10):
            m.poutre("ClothC", (s * (-2.4 + i * .53), -3.8, .9), (s * (-2.4 + i * .53), -4.25, .15), .12)
    m.col((0, 0, .65), (5.4, 8.0, 1.3))
    m.point("assise_1", -2.2, 0, 1.4), m.point("couchage", 0, 0, 1.5)


@meuble("banquette_coussins", ["cantelame", "selvent"], ("turquoise", dict(Cloth=(60, 140, 140), Wood=(156, 104, 70))), "Banquette basse de 8 de long, dossier de coussins.")
def banquette(m):
    planche_(m, -4.1, 4.1, -1.5, 1.6, .5, 1.1, "Wood", .1)
    for i in range(10):
        x = -3.6 + i * .8
        m.tour("WoodB", [(.14, 0), (.22, .2), (.1, .35), (.16, .52)], 6, x, -1.4, .02)
    for x in (-3.9, 3.9):
        m.poutre("Wood", (x, -1.3, 0), (x, -1.3, .6), .45), m.poutre("Wood", (x, 1.4, 0), (x, 1.4, 3.2), .45)
    planche_(m, -4.1, 4.1, 1.3, 1.6, 1.1, 3.0, "Wood", .08)
    for i in range(3):
        coussin(m, -2.65 + i * 2.65, -.15, 1.05, 2.6, 2.8, .65, "ClothC" if i != 1 else "Cloth")
        coussin(m, -2.65 + i * 2.65, .9, 1.65, 2.4, .8, 1.6, "Cloth" if i != 1 else "ClothB")
    for s in (-1, 1):
        rouleau(m, "ClothB", s * 3.75 - .35, s * 3.75 + .35, -.3, 2.05, .48)
    m.col((0, 0, .85), (8.2, 3.1, 1.7)), m.col((0, 1.2, 2.45), (8.2, .8, 1.5))
    m.point("assise_1", -2.6, -.3, 1.75), m.point("assise_2", 0, -.3, 1.75), m.point("assise_3", 2.6, -.3, 1.75)


@meuble("hamac_liane", ["feuillancre"], ("mousse", dict(Cloth=(112, 148, 96), Leaf=(150, 160, 80))), "Hamac sur son chevalet de branches, 10 de long (axe X).")
def hamac(m):
    for s in (-1, 1):
        for y in (-1.8, 1.8):
            m.poutre("Wood", (s * 5.3, y, 0), (s * 4.7, 0, 3.3), .38, fin=.8)
        m.poutre("Wood", (s * 4.7, 0, 3.1), (s * 5.1, 0, 5.0), .34, fin=.7)
        for q in (-1.2, -.4, .4, 1.2):
            m.tube("Foliage", [(s * 4.95, 0, 4.4), (s * 3.7, q, 2.3)], .07, 4)
    m.cyl("WoodB", (-5.0, 0, .6), (5.0, 0, .6), .24, n=8)
    n, k = 10, 6
    P = []
    for i in range(n + 1):
        x = lerp(-3.8, 3.8, i / n)
        t = (x / 3.8) ** 2
        for j in range(k + 1):
            v = j / k * 2 - 1
            P.append((x, v * (1.3 + .35 * (1 - t)), 1.45 + .95 * t + (.55 * (1 - t) + .15) * v * v))
    m.toile("Cloth", P, [(i * (k + 1) + j, (i + 1) * (k + 1) + j, (i + 1) * (k + 1) + j + 1, i * (k + 1) + j + 1) for i in range(n) for j in range(k)], .24)
    for j in (0, k):
        m.tube("Foliage", [P[i * (k + 1) + j] for i in range(n + 1)], .12, 4)
    coussin(m, 2.3, 0, 1.75, 1.3, 1.8, .55, "ClothB")
    for i in range(14):
        x = m.u(-5.1, 5.1)
        m.tour("Foliage", [(.02, 0), (.22, .12), (.02, .42)], 4, (-4.9 if x < 0 else 4.9) + m.u(-.15, .15), m.u(-.2, .2), m.u(2.9, 4.9))
    m.col((0, 0, 1.3), (7.0, 2.8, 1.2))
    for s in (-1, 1):
        m.col((s * 5.0, 0, 2.3), (.9, 3.8, 4.6))
    m.point("assise_1", 0, -1.2, 1.9), m.point("couchage", 0, 0, 1.8)


@meuble("lit_roseaux", ["croquevase"], ("teint", dict(Straw=(150, 156, 96), Cloth=(176, 98, 120))), "Lit bas de roseaux liés sur patins, moustiquaire roulée.")
def lit_roseaux(m):
    for s in (-1, 1):
        rouleau_x = s * 2.0
        m.tube("Wood", [(rouleau_x, -4.3, .9), (rouleau_x, -3.5, .2), (rouleau_x, 3.5, .2), (rouleau_x, 4.3, .9)], .2, 6)
        for y in (-3.3, 3.3):
            m.poutre("Wood", (rouleau_x, y, .2), (rouleau_x, y, 1.4), .28)
    planche_(m, -2.3, 2.3, -3.7, 3.7, 1.1, 1.35, "Wood")
    for i in range(12):
        m.tour("Paille", [(.14, -3.65), (.21, -3.45), (.21, 3.45), (.14, 3.65)], 6, -2.1 + i * .382, 0, 1.52, m=Matrix.Rotation(-math.pi / 2, 4, "X"))
    for y in (-2.6, 0, 2.6):
        planche_(m, -2.35, 2.35, y - .08, y + .08, 1.66, 1.76, "Wood", .02)
    coussin(m, 0, -.9, 1.65, 4.3, 4.2, .42, "Cloth")
    coussin(m, 0, 2.6, 1.65, 2.8, 1.3, .65, "ClothB")
    for x in (-2.2, 2.2):
        m.poutre("Wood", (x, 3.7, 1.2), (x, 3.7, 6.2), .24)
    m.cyl("WoodB", (-2.5, 3.7, 6.1), (2.5, 3.7, 6.1), .12, n=6)
    rouleau(m, "ClothB", -2.1, 2.1, 3.5, 5.75, .36)
    m.col((0, 0, 1.0), (4.8, 7.8, 2.0)), m.col((0, 3.7, 4.0), (4.8, .4, 4.4))
    m.point("assise_1", -2.0, 0, 2.1), m.point("couchage", 0, 0, 2.2)


# ================================================================================================ feux
@meuble("poele_fonte", ["aureval", "hautepine", "croquevase"], ("faience", dict(Metal=(96, 130, 150), Stone=(226, 214, 188))), "Poêle à bois sur dalle, tuyau jusqu'à 14 (le couper sous le plafond).")
def poele(m):
    planche_(m, -2.0, 2.0, -1.8, 1.8, 0, .3, "Stone", .08)
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.tube("Fer", [(sx * 1.25, sy * 1.0, .28), (sx * 1.05, sy * .85, .7), (sx * .9, sy * .7, 1.15)], .16, 6)
    m.tour("Fer", [(.9, 1.0), (1.35, 1.25), (1.45, 1.6), (1.3, 2.2), (1.45, 2.9), (1.55, 3.4), (1.5, 3.55), (.1, 3.65)], 14)
    for z in (1.55, 3.3):
        m.anneau("Trim", (0, 0, z), 1.46, .09, 14, 4)
    planche_(m, -.65, .65, -1.55, -1.25, 1.75, 2.9, "Trim", .08)
    for i in range(3):
        m.bx("Glow", -.45 + i * .34, -1.6, 2.05, .2, .1, .55)
    m.tour("Or", [(.03, 0), (.12, .1), (.03, .22)], 6, .5, -1.55, 2.3, m=RX)
    m.tour("Fer", [(.42, 3.5), (.42, 13.6), (.55, 13.7), (.55, 14.0), (.1, 14.0)], 10, 0, .35)
    for z in (6.0, 10.0):
        m.anneau("Trim", (0, .35, z), .44, .08, 10, 4)
    m.marmite(-.6, -.4, 3.62, .5, "Fer", soupe=False)
    m.tour("Fer", [(.06, 4.22), (.43, 4.24), (.3, 4.36), (.08, 4.42), (.1, 4.52), (.02, 4.55)], 10, -.6, -.4)
    m.col((0, 0, 1.85), (3.2, 3.2, 3.7)), m.col((0, .35, 8.8), (1.0, 1.0, 10.4))
    m.lumiere(0, -2.2, 2.4, 22, 1.4)


@meuble("foyer_marmite", ["selvent", "hautepine", "cantelame"], ("sombre", dict(Stone=(118, 108, 100), Metal=(184, 116, 74))), "Foyer rond de pierres, marmite sur trépied.")
def foyer(m):
    for i in range(11):
        a = TAU * i / 11
        m.pierre("Stone", (2.0 * math.cos(a), 2.0 * math.sin(a), .35), (m.u(1.0, 1.25), m.u(.7, .9), m.u(.6, .85)), math.degrees(a) + 90, g=.2)
    m.tour("Charbon", [(.1, 0), (1.8, 0), (1.6, .16), (.1, .2)], 12)
    for i in range(5):                                          # bûches, braises et flammes fermées
        a = TAU * i / 5 + .2
        m.cyl("Wood", (1.15 * math.cos(a), 1.15 * math.sin(a), .2), (-.2 * math.cos(a), -.2 * math.sin(a), .75), .22, .17, 6)
    for i in range(5):
        a, q = TAU * i / 5, .35 if i else 0
        h, w = (m.u(1.1, 1.7), .28) if i else (2.1, .4)
        m.tour("Glow", [(.04, 0), (w, h * .3), (w * .6, h * .65), (.02, h)], 6, q * math.cos(a), q * math.sin(a), .45)
    m.lumiere(0, 0, 1.6, 30, 2.2, (255, 160, 80))
    for i in range(3):
        a = TAU * i / 3 + .5
        m.poutre("Fer", (2.3 * math.cos(a), 2.3 * math.sin(a), 0), (.05 * math.cos(a), .05 * math.sin(a), 5.6), .2)
    m.cyl("Fer", (0, 0, 5.5), (0, 0, 3.7), .06, n=4)
    m.tour("Fer", [(.26, 2.2), (.72, 2.5), (.85, 2.9), (.7, 3.3), (.82, 3.42), (.6, 3.5), (.14, 3.6), (.18, 3.74), (.02, 3.8)], 12)   # marmite couverte
    m.tube("Fer", [(-.74, 0, 3.3), (-.55, 0, 3.65), (0, 0, 3.85), (.55, 0, 3.65), (.74, 0, 3.3)], .06, 5)
    m.col((0, 0, .5), (4.6, 4.6, 1.0)), m.col((0, 0, 2.5), (1.8, 1.8, 2.0))


# ================================================================================================ coffres, tables, sièges
@meuble("coffre_ferre", TOUTES, ("clair", dict(Wood=(186, 146, 100), Metal=(184, 146, 84))), "Coffre bombé à ferrures, 3,8 x 2,1.")
def coffre_ferre(m):
    m.coffre(0, 0, 0, 0, (3.8, 2.1, 2.1))
    for sx in (-1, 1):
        for sy in (-1, 1):
            planche_(m, sx * 1.75 - .25, sx * 1.75 + .25, sy * 1.0 - .2, sy * 1.0 + .2, 0, .5, "Trim", .05)
        m.anneau("Trim", (sx * 1.98, 0, 1.0), .34, .07, 8, 4, "X")
    for sx in (-.36, .36):
        for z in (.35, .95):
            m.clou("Or", sx * 3.8, -1.13, z, .11)


@meuble("coffre_peint", ["selvent", "cantelame"], ("safran", dict(Cloth=(214, 164, 60), Wood=(130, 82, 58))), "Coffre plat de nomade, losanges peints.")
def coffre_peint(m):
    planche_(m, -2.3, 2.3, -1.1, 1.1, .35, 2.3, "Wood", .1)
    planche_(m, -2.45, 2.45, -1.22, 1.22, 2.3, 2.62, "WoodB", .1)
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.tour("WoodB", [(.18, 0), (.28, .15), (.16, .4)], 7, sx * 2.0, sy * .85, 0)
    planche_(m, -2.1, 2.1, -1.17, -1.05, .55, 2.1, "ClothC", .03)
    for i, x in enumerate((-1.35, 0, 1.35)):
        m.prisme("Cloth" if i != 1 else "ClothB", [(x, .7), (x + .58, 1.33), (x, 1.96), (x - .58, 1.33)], -1.24, -1.14)
        m.prisme("ClothB" if i != 1 else "Cloth", [(x, 1.05), (x + .26, 1.33), (x, 1.61), (x - .26, 1.33)], -1.3, -1.2)
    planche_(m, -.22, .22, -1.34, -1.2, 1.95, 2.45, "Or", .04)
    for x in (-2.24, 2.24):
        for y in (-.98, .98):  # ferrures d'angle, en saillie sur le bois
            planche_(m, x - .12, x + .12, y - .24, y + .24, .4, 2.28, "Trim", .03)
    m.col((0, 0, 1.3), (4.7, 2.4, 2.6))


@meuble("table_ronde", TOUTES, ("noire", dict(Wood=(92, 66, 50), Metal=(150, 122, 80))), "Table ronde d'auberge, diamètre 4,8, dessus à 3,2.")
def table_ronde(m):
    m.tour("WoodB", [(.1, 2.85), (2.3, 2.85), (2.45, 3.0), (2.4, 3.2), (.1, 3.2)], 24)
    m.anneau("Trim", (0, 0, 3.0), 2.45, .08, 24, 4)
    m.tour("Wood", [(.55, .5), (.75, .9), (.4, 1.3), (.6, 2.0), (.42, 2.5), (.9, 2.86)], 12)
    for k in range(4):
        with m.a(0, 0, 0, 90 * k + 45):
            m.tube("Wood", [(1.9, 0, .2), (1.3, 0, .55), (.45, 0, .9)], lambda t: .2 + .12 * t, 8)
            m.tour("Wood", [(.28, 0), (.34, .1), (.2, .34)], 8, 1.9, 0, 0)
    m.col((0, 0, 1.6), (4.2, 4.2, 3.2)), m.col((0, 0, 1.6), (4.2, 4.2, 3.2), 45)


@meuble("chaise_bois", TOUTES, ("peinte", dict(Wood=(112, 138, 130), Straw=(196, 150, 90))), "Chaise paillée, assise à 2,1.")
def chaise(m):
    for s in (-1, 1):
        m.tube("Wood", [(s * .75, -.75, 0), (s * .75, -.75, 2.05)], .16, 7)
        m.tube("Wood", [(s * .8, .9, 0), (s * .73, .72, 2.0), (s * .78, .95, 4.6)], .17, 7)
        m.cyl("WoodB", (s * .75, -.75, .8), (s * .76, .8, .8), .09, n=6)
        m.cyl("WoodB", (s * .75, -.75, 1.9), (s * .74, .74, 1.9), .12, n=6)
        m.tour("WoodB", [(.2, 0), (.16, .18), (.02, .3)], 6, s * .78, .95, 4.55)
    for y, z in ((-.75, 1.9), (.74, 1.9), (-.75, 1.1)):
        m.cyl("WoodB", (-.75, y, z), (.75, y, z), .11, n=6)
    for z in (3.0, 3.75, 4.35):
        m.poutre("WoodB", (-.75, .8 + (z - 2) * .06, z), (.75, .8 + (z - 2) * .06, z), .14, .38, arc=.12)
    for i in range(7):
        m.bx("Paille", -.76, -.82 + i * .22, 1.94 + .02 * (i % 2), 1.52, .2, .16, g=.04)
    m.col((0, 0, 1.05), (1.8, 1.8, 2.1)), m.col((0, .85, 3.35), (1.8, .35, 2.5))
    m.point("assise_1", 0, -.1, 2.15)


@meuble("table_basse_plateau", ["cantelame", "selvent", "feuillancre"], ("argent", dict(Metal=(180, 186, 192), Cloth=(70, 120, 140))), "Table basse à plateau de cuivre, théière, verres et deux coussins.")
def table_basse(m):
    for k in range(3):
        with m.a(0, 0, 0, 120 * k):
            m.tube("Wood", [(1.5, 0, 0), (.7, 0, .7), (1.35, 0, 1.45)], .16, 7)
    m.anneau("Wood", (0, 0, .7), .72, .11, 12, 5)
    m.tour("Cuivre", [(.1, 1.45), (2.0, 1.45), (2.2, 1.7), (2.05, 1.72), (1.95, 1.6), (.1, 1.6)], 24)
    for r in (.8, 1.5):
        m.anneau("Or", (0, 0, 1.6), r, .045, 24, 4)
    m.tour("Etain", [(.35, 0), (.58, .35), (.5, .7), (.22, .9), (.3, 1.0), (.1, 1.2), (.03, 1.35)], 12, -.3, .4, 1.6)
    m.tube("Etain", [(.1, .4, 2.0), (.5, .4, 2.3), (.75, .4, 2.55)], .09, 5)
    m.anneau("Etain", (-.82, .4, 2.15), .28, .06, 10, 4, "Y")
    for x, y in ((.9, -.5), (.2, -1.1), (-1.1, -.6)):
        m.tour("Email", [(.14, 0), (.2, .38), (.16, .38), (.12, .1)], 8, x, y, 1.6)
    for x, c in ((-3.0, "Cloth"), (3.0, "ClothC")):
        coussin(m, x, 0, 0, 2.0, 2.0, .7, c, 12)
    m.col((0, 0, .85), (3.4, 3.4, 1.7))
    m.point("assise_1", -3.0, 0, .75), m.point("assise_2", 3.0, 0, .75)


@meuble("tapis_tisse", ["aureval", "hautepine", "croquevase", "feuillancre"], ("vert", dict(Cloth=(108, 132, 96))), "Tapis long 7 x 11 à bordures et franges, épaisseur 0,12.")
def tapis(m):
    m.bx("ClothC", -3.5, -5.0, 0, 7.0, 10.0, .08)
    for w, d, c, z in ((3.0, 4.5, "ClothB", .09), (2.65, 4.15, "Cloth", .1)):
        m.bx(c, -w, -d, .02, 2 * w, 2 * d, z - .02)
    for y in (-2.7, 0, 2.7):
        m.prisme("ClothB", [(0, -1.2), (1.5, 0), (0, 1.2), (-1.5, 0)], -.02, .02, m=Matrix.Translation((0, y, .11)) @ RX)
        m.prisme("ClothC", [(0, -.6), (.75, 0), (0, .6), (-.75, 0)], -.02, .02, m=Matrix.Translation((0, y, .13)) @ RX)
    for s in (-1, 1):
        for i in range(17):
            m.bx("ClothB", -3.4 + i * .42, min(s * 5.0, s * 5.5), 0, .16, .5, .05)


@meuble("tapis_feutre", ["selvent", "cantelame"], ("indigo", dict(Cloth=(66, 82, 142))), "Tapis rond de feutre, diamètre 9, anneaux et pointes.")
def tapis_rond(m):
    for r, c, z in ((4.5, "ClothC", .07), (3.9, "ClothB", .085), (3.4, "Cloth", .1), (1.8, "ClothB", .115), (1.4, "ClothC", .13)):
        m.tour(c, [(.05, .01), (r, .01), (r, z), (.05, z)], 32)
    for i in range(12):
        with m.a(0, 0, 0, 30 * i):
            m.prisme("ClothB", [(2.0, -.35), (3.2, 0), (2.0, .35)], -.02, .02, m=Matrix.Translation((0, 0, .125)) @ RX)


# ================================================================================================ petit monde
@meuble("vaisselle_table", TOUTES, ("emaillee", dict(Clay=(130, 156, 190), Metal=(206, 160, 90))), "Service groupé à poser sur une table (base = dessus de la table) : plat, assiettes, cruche, chopes.")
def vaisselle(m):
    planche_(m, -2.0, 2.0, -1.0, 1.0, 0, .12, "Wood", .03)
    for x, y in ((-1.3, -.45), (1.25, -.4), (.1, .55)):
        m.tour("Email", [(.1, .12), (.52, .13), (.6, .22), (.45, .23), (.08, .18)], 14, x, y)
        m.bol(x, y, .19, .3, "Terre")
    m.tour("Etain", [(.3, .12), (.9, .14), (1.0, .26), (.8, .27), (.3, .2)], 16, .05, -.35)
    for i in range(5):
        m.tour("Terre", [(.02, -.2), (.2, -.1), (.22, .08), (.03, .2)], 7, -.35 + .2 * i, -.35 + m.u(-.2, .2), .42)
    m.cruche(-.95, .45, .12, 1.0, "Terre")
    m.chope(1.1, .5, .12, 1.1), m.chope(1.65, .25, .12, 1.1)
    for x in (-1.75, 1.75):
        m.bx("Etain", x - .05, -.75, .12, .1, .9, .05)
    bouteille(m, -1.65, .5, .12, "Email", 1.2, .25)


@meuble("jarres_provisions", ["cantelame", "selvent", "croquevase"], ("sombre", dict(Clay=(110, 82, 70), Cloth=(214, 164, 60))), "Trois jarres couvertes, un sac ouvert et une tresse d'aulx.")
def jarres(m):
    jarre(m, -1.5, .4, 0, 1.3, "Terre", 14, "WoodB")
    jarre(m, .6, .6, 0, 1.05, "Terre", 14, "WoodB")
    jarre(m, -.2, -.9, 0, .72, "Email", 12, "WoodB")
    for x, y, e, r in ((-1.5, .4, 1.3, .96), (.6, .6, 1.05, .96)):
        m.anneau("ClothB", (x, y, 1.2 * e), r * e, .07, 14, 4)
    m.sac(2.1, -.3, 0, 1.0, "Terre")
    m.col((-1.5, .4, 1.8), (2.4, 2.4, 3.6)), m.col((.6, .6, 1.5), (2.0, 2.0, 3.0)), m.col((-.2, -.9, 1.0), (1.3, 1.3, 2.0)), m.col((2.1, -.3, 1.0), (1.7, 1.7, 2.0))


@meuble("pupitre_ecriture", ["aureval", "feuillancre", "cantelame"], ("acajou", dict(Wood=(130, 68, 52), Metal=(204, 162, 88))), "Pupitre incliné avec tabouret, encrier, rouleaux et bougie.")
def pupitre(m):
    for sx in (-1, 1):
        for y, h in ((-.9, 3.0), (.9, 3.7)):
            m.tube("Wood", [(sx * 1.6, y, 0), (sx * 1.55, y, h)], .17, 7)
        m.cyl("WoodB", (sx * 1.57, -.9, .7), (sx * 1.57, .9, .7), .1, n=6)
    m.hexa("WoodB", [(-1.9, -1.2, 2.85), (1.9, -1.2, 2.85), (1.9, 1.15, 3.65), (-1.9, 1.15, 3.65)], [(-1.9, -1.2, 3.1), (1.9, -1.2, 3.1), (1.9, 1.15, 3.9), (-1.9, 1.15, 3.9)])
    planche_(m, -1.9, 1.9, -1.3, -1.14, 3.0, 3.34, "Wood", .04)
    planche_(m, -1.9, 1.9, 1.1, 1.7, 3.6, 3.9, "Wood", .06)
    for s in (-1, 1):
        a, b = sorted((s * .03, s * 1.15))
        m.hexa("Papier", [(a, -.9, 3.2), (b, -.9, 3.2), (b, .7, 3.75), (a, .7, 3.75)], [(a, -.9, 3.3), (b, -.9, 3.3), (b, .7, 3.85), (a, .7, 3.85)])
    bouteille(m, 1.4, 1.4, 3.9, "Cuivre", .45, .2)
    m.tube("Papier", [(1.4, 1.4, 4.3), (1.6, 1.3, 4.9), (1.85, 1.2, 5.3)], .07, 4)
    for i in range(3):
        rouleau(m, "Papier", -1.0 + i * .05, .7 + i * .05, -.3 + i * .35, 1.05, .16, 7)
    planche_(m, -1.6, 1.6, -.6, .9, .75, .9, "WoodB", .03)
    m.bougie(-1.45, 1.4, 3.9, .7, "Papier")
    m.tabouret(0, -2.6, 0, 2.0, .8)
    m.col((0, 0, 1.9), (3.8, 2.6, 3.8)), m.col((0, -2.6, 1.0), (1.5, 1.5, 2.0))
    m.point("assise_1", 0, -2.6, 2.05)


# ================================================================================================ export
def arr(v, n=2):
    return [round(float(x), n) for x in v]


def produire(r):
    nom, f = r["nom"], os.path.join(SORTIE, r["nom"] + ".glb")
    m, tri, (mn, mx) = B.exporter(nom, r["fn"], dict(TEINTES), f, prof=0.0, humide=False)
    coul = {p: m.mailles[p][3] for p in tri}
    _, tl, _ = B.exporter(nom, r["fn"], dict(TEINTES), os.path.join(SORTIE, nom + "_LOD1.glb"), 1, max(200, int(sum(tri.values()) * .45)), coul, 0.0, False)
    variante, v = r["variante"]
    assert set(v) <= set(tri), f"{nom} : teinte sur une pièce absente {set(v) - set(tri)}"
    tot = sum(tri.values())
    e = dict(nom=nom, type="meuble", fichier=nom + ".glb", facade="-Y", visitable=False, regions=r["regions"], triangles=dict(total=tot, **tri),
             taille=arr([mx[i] - mn[i] for i in range(3)]), emprise=dict(min=arr(mn), max=arr(mx)), couleurs_defaut={k: list(coul[k]) for k in tri},
             couleurs_moyennes={k: list(m.mailles[k][4]) for k in tri}, teintes={"base": {k: list(coul[k]) for k in tri}, variante: {k: list(v.get(k, coul[k])) for k in tri}},
             matieres={k: MAT[k][0] for k in tri}, textures={k: "RF_" + MAT[k][1] for k in tri if MAT[k][1]}, notes=r["notes"],
             collisions=[dict(centre=arr(c), taille=arr(s), rot_z=round(math.degrees(rz), 2), pente=round(math.degrees(p), 2)) for c, s, rz, p in m.collisions],
             points=m.points, lumieres=m.lumieres, lod=[dict(fichier=nom + "_LOD1.glb", triangles=sum(tl.values()), pieces=len(tl))])
    alerte = "" if 200 <= tot <= 2500 and len(tri) <= 4 else "  ALERTE"
    print(f"MODELE {nom:22s} {tot:5d} LOD1 {sum(tl.values()):5d} {e['taille']} {list(tri)} ouverts={m.ouverts}{alerte}", flush=True)
    return e


def exporter_tout():
    os.makedirs(SORTIE, exist_ok=True)
    ch = os.path.join(SORTIE, "manifeste.json")
    anciens = {x["nom"]: x for x in json.load(open(ch, encoding="utf-8"))["modeles"]} if os.path.exists(ch) else {}
    seuls = ARGS[ARGS.index("--only") + 1].split(",") if "--only" in ARGS else None
    for r in MODELES:
        if not seuls or r["nom"] in seuls:
            anciens[r["nom"]] = produire(r)
    d = dict(version=1, domaine=DOMAINE, unite="1 unité = 1 stud, Z haut, devant vers -Y (GLB : Y haut, devant vers +Z), base à z = 0 sans socle.",
             angles="degres", rotation="rot_z tourne autour de la verticale ; pente tourne ensuite autour de l'axe X local de la boîte.",
             couleurs="Couleur vue = couleur de la pièce x couleur de sommet (COLOR_0, sRGB direct). `teintes` : deux jeux de couleurs par pièce.",
             modeles=[anciens[r["nom"]] for r in MODELES if r["nom"] in anciens])
    with open(ch, "w", encoding="utf-8") as f:
        json.dump(d, f, indent=1, ensure_ascii=False)
    print(f"== {len(d['modeles'])} meubles, {sum(e['triangles']['total'] for e in d['modeles'])} triangles")


# ================================================================================================ planche
class Vue:
    def __init__(self):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.d, self.lampes = {}, []

    def manifeste(self, dom):
        if dom not in self.d:
            self.d[dom] = {e["nom"]: e for e in json.load(open(os.path.join(O.ART, "export", "carte", dom, "manifeste.json"), encoding="utf-8"))["modeles"]}
        return self.d[dom]

    def poser(self, nom, x=0, y=0, z=0, rz=0, teinte=None, dom=DOMAINE):
        e = self.manifeste(dom)[nom]
        M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(rz), 4, "Z")
        coul = e["teintes"][list(e["teintes"])[teinte]] if teinte is not None else e["couleurs_defaut"]
        avant = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(O.ART, "export", "carte", dom, e["fichier"]))
        for o in [o for o in bpy.data.objects if o not in avant]:
            if o.type == "MESH":
                p = o.name.split(".")[0]
                if o.data.color_attributes:
                    o.data.color_attributes[0].name = "Color"
                tex = e["textures"].get(p)
                o.data.materials.clear()
                o.data.materials.append(O.matiere_blender(p + str(tuple(coul[p])), (tuple(coul[p]), e["matieres"].get(p, "Glow" if p == "Glow" else "SmoothPlastic"), tex[3:] if tex else None), False, bool(o.data.color_attributes)))
            if not o.parent:
                o.matrix_world = M @ o.matrix_world
        self.lampes += [(M @ Vector(q["position"]), q) for q in e.get("lumieres", [])]

    def temoin(self, x, y, z=0.0, rz=0.0):
        m = B.Modele("temoin", {"_ao": 0})
        with m.a(x, y, z, rz):
            for s in (-1, 1):
                m.bx("AccentB", s * .5 - .45, -.45, 0, .9, .9, 2), m.bx("AccentB", s * 1.45 - .42, -.45, 2, .84, .9, 2)
            m.bx("AccentB", -1, -.5, 2, 2, 1, 2), m.bx("Cloth", -.6, -.6, 4.02, 1.2, 1.2, 1.1)
        m.finir()
        O.poser("temoin", O.vers_meshes(m))

    def salle(self, w, d, h, sol=(150, 112, 76), mur=(216, 200, 170)):
        """Décor de planche seulement (jamais exporté) : plancher et deux murs."""
        def boite(c, t, rgb, mat, tex):
            me = bpy.data.meshes.new("salle")
            P = [(c[0] + sx * t[0] / 2, c[1] + sy * t[1] / 2, c[2] + sz * t[2] / 2) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]
            me.from_pydata(P, [], [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)])
            me.materials.append(O.matiere_blender("salle" + str(rgb), (rgb, mat, tex), False))
            bpy.context.scene.collection.objects.link(bpy.data.objects.new("salle", me))
        boite((0, 0, -.5), (w, d, 1), sol, "Wood", "bois")
        boite((0, d / 2 + .5, h / 2), (w, 1, h), mur, "Limestone", "pierre_lisse")
        boite((-w / 2 - .5, 0, h / 2), (1, d, h), mur, "Limestone", "pierre_lisse")


def rangee(noms):
    """Huit meubles en deux rangs, un personnage à côté de chacun."""
    def f(v):
        for i, n in enumerate(noms):
            x, y = (i % 4) * 14.0 - 21, 0 if i < 4 else 17
            e = v.manifeste(DOMAINE)[n]
            v.poser(n, x, y)
            v.temoin(min(x + e["emprise"]["max"][0] + 1.7, x + 7.0), y - .5)
        return (4, -55, 38), (0, 7, 1.5), 40, (1100, 620), 0.0
    return f


def auberge(v):
    v.salle(34, 26, 13)
    v.poser("etagere_taverne", -7, 12.2), v.poser("comptoir_bois", -7, 7.5), v.poser("etagere_marchandises", 2, 12.0), v.poser("armoire_chene", 9, 12.0, teinte=1)
    v.poser("poele_fonte", 14, 10.5), v.poser("tapis_tisse", 6, -1, 0, 90)
    v.poser("table_ronde", 5, 0), v.poser("chaise_bois", 1.6, 0, 0, 90), v.poser("chaise_bois", 8.4, 0, 0, -90), v.poser("chaise_bois", 5, 3.4)
    v.poser("vaisselle_table", 5, 0, 3.2), v.poser("coffre_ferre", -14.5, -2, 0, 90), v.poser("vaisselier", -15.8, 6, 0, 90)
    v.temoin(-3, 3), v.temoin(12, -5)
    return (10, -29, 19), (-1, 4, 3), 32, (800, 540), 0.0


def chambres(v):
    v.salle(34, 24, 12, mur=(206, 190, 164))
    v.poser("lit_bois", -12, 7), v.poser("lit_fourrures", -4.5, 7), v.poser("lit_roseaux", 3, 7), v.poser("hamac_liane", 11, 4, teinte=1)
    v.poser("pupitre_ecriture", -14.5, -3, 0, 90), v.poser("etagere_fioles", 12.5, 11.2), v.poser("armoire_chene", -8.2, 11.0), v.poser("coffre_ferre", -12, 1.4, teinte=1)
    v.poser("tapis_tisse", 0, -3, 0, 90, teinte=1), v.temoin(-1, -2), v.temoin(9, -4)
    return (9, -28, 20), (-1, 3, 2), 32, (800, 540), 0.0


def yourte(v):
    v.salle(32, 24, 11, sol=(176, 144, 104), mur=(222, 208, 176))
    v.poser("foyer_marmite", 1, -.5), v.poser("tapis_feutre", 9, 4), v.poser("banquette_coussins", -5, 10), v.poser("couchage_feutre", -12.5, 4)
    v.poser("table_basse_plateau", 8, -4), v.poser("coffre_peint", 4, 10.6), v.poser("jarres_provisions", 11.5, 10), v.poser("tapis_feutre", -8, -5, 0, teinte=1)
    v.poser("coffre_peint", -14.6, -4, 0, 90, teinte=1), v.temoin(-5, 3), v.temoin(6, 3)
    return (10, -28, 20), (-1, 2, 2), 32, (800, 540), 0.0


def port(v):
    for x in (-24, 0):
        v.poser("quai_nu", x, 0, dom="ouvrages")
    v.poser("quai_nu", 24, 0, dom="ouvrages")
    v.poser("mur_soutenement_24", -12, 8.6, 12, dom="ouvrages"), v.poser("mur_soutenement", 24, 8.6, 12, dom="ouvrages")
    v.temoin(-14, 0, 12), v.temoin(6, 1, 12)
    return (-46, -66, 36), (0, 2, 11), 40, (800, 540), 0.0


def murs(v):
    v.poser("mur_soutenement_24", -12, 0, dom="ouvrages"), v.poser("mur_soutenement", 24, 0, dom="ouvrages")
    v.temoin(-14, -5), v.temoin(3, -5)
    return (-34, -48, 22), (6, 0, 4), 40, (800, 540), 0.0


NOMS = [r["nom"] for r in MODELES]
CASES = [rangee(NOMS[:8]), rangee(NOMS[8:16]), rangee(NOMS[16:]), auberge, chambres, yourte, port, murs]

def planche():
    os.makedirs(BROUILLON, exist_ok=True)
    # trois rangées de meubles et l'auberge en haut, les deux autres pièces et le quai, puis les murs
    pos = [(0, 0), (1100, 0), (0, 620), (1100, 620), (0, 1240), (1100, 1240), (0, 1860), (1100, 1860)]
    tl = (1100, 620)
    f = [os.path.join(BROUILLON, f"case_{i}.png") for i in range(8)]
    choix = [int(k) for k in ARGS[ARGS.index("--cases") + 1].split(",")] if "--cases" in ARGS else range(8)
    for i in choix:
        v = Vue()
        cam, cible, foc, _, z = CASES[i](v)
        O.ciel(False)
        O.sol(rgb=(150, 150, 130), t=600, z=z - (1.05 if 3 <= i <= 5 else .02))
        if 3 <= i <= 5:
            O.lampes(v.lampes, 1.0, 8)
        O.rendre(f[i], cam, cible, foc, tl, 10)
    if not all(os.path.exists(q) for q in f):
        return
    W, H = 2200, 2480
    T = np.full((H, W, 4), (.12, .12, .14, 1), "f")
    for (x, y), q in zip(pos, f):
        im = bpy.data.images.load(q)
        a = np.empty(tl[0] * tl[1] * 4, "f")
        im.pixels.foreach_get(a)
        T[H - y - tl[1]:H - y, x:x + tl[0]] = a.reshape(tl[1], tl[0], 4)
    s = bpy.data.images.new("planche", W, H)
    s.pixels.foreach_set(T.ravel())
    s.filepath_raw, s.file_format = os.path.join(O.APERCU, "meubles_villes.png"), "PNG"
    s.save()
    print("PLANCHE", s.filepath_raw)


if "--planche" in ARGS:
    planche()
else:
    exporter_tout()
