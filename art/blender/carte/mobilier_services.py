"""13 meubles de service pour les villes et le Val d'Aube : coffre, marché, primes, guilde, passeur, garde, forge, établi, prison.

    sh tools/blender/file4.sh art/blender/carte/mobilier_services.py -- [--only a,b]      exporte GLB, LOD1 et manifeste
    sh tools/blender/file4.sh art/blender/carte/mobilier_services.py -- --planche [--cases 0,3]
    sh tools/blender/file4.sh tools/blender/controle_studio.py -- mobilier_services

Repère : 1 unité = 1 stud, Z haut, devant (côté joueur) vers -Y, base à z = 0 au milieu de l'emprise.
Chaque meuble de service porte un signe en or lisible de loin : clé, balance, étoile, roue, écu. S'appuie sur aureval_portes_outils.py (lu seulement).
"""
import json
import math
import os
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
import numpy as np  # noqa: E402
import aureval_portes_outils as B  # noqa: E402
import textures as TX2  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

O = B.O
DOMAINE = "mobilier_services"
SORTIE = os.path.join(O.ART, "export", "carte", DOMAINE)
BROUILLON = os.environ.get("MS_BROUILLON", os.path.join(tempfile.gettempdir(), "mobilier_services"))
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
lerp, TAU = B.lerp, math.tau
RX, RY = Matrix.Rotation(math.pi / 2, 4, "X"), Matrix.Rotation(math.pi / 2, 4, "Y")   # z vers l'avant ; z vers +X

# clé : (couleur, pièce). Une pièce = une matière dans Studio.
CLES = dict(Wood=((134, 94, 62), "Wood"), WoodB=((178, 132, 88), "Wood"), WoodC=((96, 66, 48), "Wood"), Bardeau=((150, 74, 52), "Wood"), BardeauB=((126, 60, 44), "Wood"),
            Cuir=((122, 70, 44), "Wood"),
            Stone=((198, 186, 164), "Stone"), StoneB=((220, 210, 190), "Stone"), StoneC=((168, 156, 138), "Stone"), Brique=((170, 104, 78), "Stone"), Charbon=((58, 52, 50), "Stone"),
            Cloth=((58, 92, 156), "Cloth"), ClothB=((232, 220, 192), "Cloth"), ClothC=((168, 58, 48), "Cloth"), ClothV=((70, 124, 92), "Cloth"), Paille=((210, 178, 108), "Cloth"),
            Foliage=((94, 124, 68), "Cloth"),
            Fer=((84, 84, 90), "Metal"), Trim=((108, 106, 108), "Metal"), Acier=((186, 190, 196), "Metal"), Or=((232, 182, 78), "Metal"),
            Papier=((238, 226, 194), "Paper"), Encre=((74, 54, 48), "Paper"), Sceau=((176, 48, 42), "Paper"),
            Glow=((255, 176, 84), "Glow"), Braise=((255, 112, 44), "Glow"), Eau=((92, 140, 150), "Water"))
MAT = dict(Wood=("Wood", "bois"), Cloth=("Fabric", "tapis"), Metal=("Metal", "metal_martele"), Stone=("Limestone", "pierre_lisse"),
           Paper=("SmoothPlastic", None), Glow=("Neon", None), Water=("Glass", None))
TEINTES = dict(CLES, _matieres=MAT, _mousse=0.0, _usure=.8, _ao=.55)
# Habillage par région : facteur de couleur par pièce.
HABITS = dict(chaud=dict(Wood=(1.12, .94, .80), Stone=(1.08, .94, .78), Cloth=(1.0, .92, .78)),
              froid=dict(Wood=(.80, .82, .88), Stone=(.78, .84, .94), Cloth=(.88, .94, 1.0)))
MODELES = []


def meuble(nom, service, notes, **plus):
    def deco(fn):
        MODELES.append(dict(nom=nom, fn=fn, service=service, notes=notes, plus=plus))
        return fn
    return deco


# ================================================================================================ pièces communes
def pl(m, x0, x1, y0, y1, z0, z1, cle="Wood", g=.05):
    m.biseau(cle, ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (x1 - x0, y1 - y0, z1 - z0), g)


def poteau(m, x, y, h, l=.5, cle="Wood", pied=True, z=0.0):
    pl(m, x - l / 2, x + l / 2, y - l / 2, y + l / 2, z, h, cle, .06)
    if pied:
        m.pierre("Stone", (x, y, .22), (l * 2, l * 2, .5), 0, .05)


def toit(m, x0, x1, y0, y1, ze, zf, nx, rangs=3, cles=("Bardeau", "BardeauB")):
    """Deux pans de bardeaux (faîte selon X) : rangs qui se recouvrent, un volume fermé par bardeau."""
    yc = (y0 + y1) / 2
    for s, ye in ((-1, y0), (1, y1)):
        d = Vector((0, ye - yc, ze - zf))
        n = Vector((0, -d.z * s, abs(d.y))).normalized()
        a, b = Vector((0, yc, zf)), Vector((0, ye, ze))
        m.hexa("WoodC", *[[(x, *(p + n * h)[1:]) for x, p in ((x0 + .12, b), (x1 - .12, b), (x1 - .12, a), (x0 + .12, a))][::s * -1] for h in (-.16, 0)])
        for r in range(rangs):
            p, q = b.lerp(a, max(0, r / rangs - .02)), b.lerp(a, min(1, (r + 1.25) / rangs))
            dec = .5 * (r % 2)
            X = [x0] + [lerp(x0, x1, (i + dec) / nx) for i in range(1 if not dec else 0, nx)] + [x1]
            for u, v in zip(X, X[1:]):
                e, bas = m.u(.13, .2), m.u(-.07, .07) * (p - q).normalized()
                P = [(u + .025, p + bas), (v - .025, p + bas), (v - .025, q), (u + .025, q)]
                h0, h1 = [(x, *(w + n * (.02 if i < 2 else .0))[1:]) for i, (x, w) in enumerate(P)], [(x, *(w + n * (e if i < 2 else .05))[1:]) for i, (x, w) in enumerate(P)]
                m.hexa(cles[m.rng.random() < .3], h0[::-s], h1[::-s])
    m.poutre(cles[1], (x0 - .1, yc, zf + .12), (x1 + .1, yc, zf + .12), .4, .3)


def chaine(m, a, b, cle="Fer"):
    m.poutre(cle, a, b, .07)


def cle_or(m, x, y, z, e=1.0):
    """Clé debout, panneton en bas."""
    with m.a(x, y, z, e=e):
        m.anneau("Or", (0, 0, .62), .4, .13, 12, 5, "Y")
        m.poutre("Or", (0, 0, .26), (0, 0, -1.0), .22)
        m.tour("Or", [(.12, -.06), (.24, 0), (.12, .06)], 8, 0, 0, .1)
        for z0, l in ((-.95, .5), (-.6, .38)):
            pl(m, .05, l + .06, -.1, .1, z0, z0 + .2, "Or", .02)


def balance(m, x, y, z, e=1.0, penche=.12):
    with m.a(x, y, z, e=e):
        m.tour("Or", [(.03, -1.15), (.16, -.95), (.09, -.7), (.09, .2), (.2, .3), (.06, .5)], 8)
        a, b = Vector((-1.25, 0, .1 + penche)), Vector((1.25, 0, .1 - penche))
        m.poutre("Or", a, b, .15, .2)
        for p in (a, b):
            for k in range(3):
                t = TAU * k / 3 + .5
                m.poutre("Or", p, p + Vector((.5 * math.cos(t), .5 * math.sin(t), -1.15)), .05)
            m.tour("Or", [(.05, -.3), (.42, -.2), (.6, .02), (.56, .04), (.36, -.1), (.03, -.16)], 10, p.x, 0, p.z - 1.15)


def etoile(m, x, y, z, r=1.0, cle="Or", n=4, creux=.34, ep=.2, a0=0.0):
    """Étoile à facettes en relief, tournée vers l'avant."""
    P = [((r if i % 2 == 0 else r * creux) * math.sin(TAU * i / (2 * n) + a0), (r if i % 2 == 0 else r * creux) * math.cos(TAU * i / (2 * n) + a0)) for i in range(2 * n)][::-1]
    k = len(P)
    V = [(x + a, y, z + b) for a, b in P] + [(x, y - ep, z), (x, y + .03, z)]
    m.ajoute(cle, V, [(i, (i + 1) % k, k) for i in range(k)] + [((i + 1) % k, i, k + 1) for i in range(k)])


def ecu(m, x, y, z, e=1.0, cle="Cloth", bord="Or"):
    f = [(-.95, 1.0), (-1.0, -.1), (-.62, -.85), (0, -1.3), (.62, -.85), (1.0, -.1), (.95, 1.0), (0, 1.16)]
    m.prisme(bord, [(x + a * e, z + b * e) for a, b in f], y - .08, y + .12)
    m.prisme(cle, [(x + a * e * .82, z + b * e * .82) for a, b in f], y - .18, y)


def roue(m, x, y, z, r=1.2, cle="Wood", jante="Or", rais=8, ep=.16):
    m.anneau(cle, (x, y, z), r, ep, 16, 5, "Y")
    m.anneau(jante, (x, y, z), r + ep * .9, ep * .5, 16, 4, "Y")
    for i in range(rais // 2):
        a = math.pi * i / (rais // 2)
        d = Vector((math.cos(a), 0, math.sin(a))) * (r - .03)
        m.poutre(cle, Vector((x, y, z)) - d, Vector((x, y, z)) + d, ep * 1.1, haut=(0, 1, 0))
    m.tour(jante, [(.08, -.28), (.28, -.2), (.28, .2), (.08, .28)], 9, x, y, z, m=RX)


def lanterne(m, x, y, z, e=1.0, lum=True):
    with m.a(x, y, z, e=e):                                       # z = crochet
        m.poutre("Fer", (0, 0, .02), (0, 0, -.3), .06)
        m.tour("Fer", [(.42, -.62), (.12, -.3), (.03, -.24)], 6)
        m.tour("Glow", [(.2, -1.32), (.28, -.95), (.22, -.6)], 6)
        m.tour("Fer", [(.16, -1.5), (.36, -1.42), (.32, -1.3)], 6)
        for k in range(3):
            a = TAU * k / 3 + .5
            m.poutre("Fer", (.31 * math.cos(a), .31 * math.sin(a), -1.35), (.31 * math.cos(a), .31 * math.sin(a), -.58), .06)
        if lum:
            m.lumiere(0, -.3, -.95, 18, 1.1)


def bourse(m, x, y, z, e=1.0, cle="Cuir"):
    m.tour(cle, [(.3 * e, 0), (.5 * e, .2 * e), (.46 * e, .5 * e), (.16 * e, .78 * e), (.28 * e, 1.0 * e)], 8, x, y, z)
    m.anneau("Or", (x, y, z + .78 * e), .18 * e, .05 * e, 8, 4)


def pieces_or(m, x, y, z, n=4, r=.24):
    for i in range(n):
        m.tour("Or", [(r, 0), (r, .1)], 8, x + m.u(-.05, .05), y + m.u(-.05, .05), z + i * .1)


def fanion(m, x, y, z, w, h, cle="Cloth", bord="Or"):
    """Bannière pendue, pointe en bas ; z = haut."""
    f = [(-w / 2, 0), (-w / 2, -h * .8), (0, -h), (w / 2, -h * .8), (w / 2, 0)]
    m.prisme(bord if bord != "Or" else "ClothB", [(x + a, z + b) for a, b in f], y - .06, y + .02)
    m.prisme(cle, [(x + a * .8, z + b * .93 - .02) for a, b in f], y - .12, y - .02)
    m.poutre("WoodC", (x - w / 2 - .15, y - .03, z), (x + w / 2 + .15, y - .03, z), .16)


def affiche(m, x, y, z, w, h, rz=0.0, cle="Papier"):
    with m.a(x, y, z, m=Matrix.Rotation(math.radians(rz), 4, "Y")):
        m.hexa(cle, [(-w / 2, -.05, -h / 2), (w / 2, -.12, -h / 2), (w / 2, 0, -h / 2), (-w / 2, 0, -h / 2)], [(-w / 2, -.05, h / 2), (w / 2, -.05, h / 2), (w / 2, 0, h / 2), (-w / 2, 0, h / 2)])


# ================================================================================================ services de ville
@meuble("coffre_de_ville", "coffre", "Grand coffre bombé sur socle, abrité ; clé d'or au fronton. Le joueur se tient devant (-Y).", etiquette="CoffreVille")
def coffre_de_ville(m):
    pl(m, -3.7, 3.7, -2.1, 2.1, 0, .4, "Stone", .1)
    pl(m, -3.35, 3.35, -1.75, 1.75, .4, .75, "StoneB", .1)
    a, b, h, z = 2.55, 1.25, 1.75, .95                             # demi-longueur, demi-profondeur, caisse
    for i in range(3):                                            # trois planches de façade, un joint creusé entre elles
        pl(m, -a, a, -b, b, z + i * h / 3 + .01, z + (i + 1) * h / 3 - .02, "WoodB" if i % 2 else "Wood", .05)
    n = 6
    arc = [(b * 1.04 * math.cos(math.pi * i / n), z + h + .04 + 1.05 * math.sin(math.pi * i / n)) for i in range(n + 1)]
    P = [(s * (a + .06), y, q) for s in (-1, 1) for y, q in arc]
    m.ajoute("Wood", P, [(i + 1, i, n + 1 + i, n + 2 + i) for i in range(n)] + [tuple(range(n + 1)), tuple(range(n + 1, 2 * n + 2))[::-1], (0, n, 2 * n + 1, n + 1)])
    for x in (-2.3, -1.1, 1.1, 2.3):                              # cerclages
        l = .2 if abs(x) > 2 else .15
        pl(m, x - l, x + l, -b - .09, -b + .05, z - .03, z + h, "Trim", .03)
        for (y0, z0), (y1, z1) in zip(arc, arc[1:]):
            m.poutre("Trim", (x, y0 * 1.02, z0 + .02), (x, y1 * 1.02, z1 + .02), 2 * l, .14, haut=(0, y0 + y1, z1 + z0 - 2 * (z + h)))
        for q in (z + .25, z + h - .3):
            m.clou("Or", x, -b - .09, q, .11)
    pl(m, -a - .08, a + .08, -b - .12, b + .1, z - .2, z + .12, "Trim", .05)
    pl(m, -a - .1, a + .1, -b - .15, b + .1, z + h - .1, z + h + .1, "Trim", .04)
    m.tour("Or", [(.5, 0), (.62, .06), (.58, .2), (.36, .24), (.3, .2), (.02, .22)], 14, 0, -b - .1, z + h - .1, m=RX)
    m.prisme("Fer", [(-.09, z + h - .42), (.09, z + h - .42), (.06, z + h - .1), (.13, z + h + .02), (0, z + h + .12), (-.13, z + h + .02), (-.06, z + h - .1)], -b - .4, -b - .28)
    for s in (-1, 1):
        m.anneau("Or", (s * (a + .2), 0, z + 1.0), .36, .08, 10, 5, "X")
        poteau(m, s * 3.25, 1.45, 7.6, .46, "WoodC", False)
        m.poutre("WoodC", (s * 3.25, 1.45, 5.7), (s * 2.1, 1.45, 7.1), .28)
        m.poutre("WoodC", (s * 3.25, 1.7, 7.35), (s * 3.25, -1.2, 7.35), .3)
        m.poutre("WoodC", (s * 3.25, 1.45, 5.8), (s * 3.25, -.4, 7.25), .26)
    m.poutre("WoodC", (-3.6, 1.45, 7.45), (3.6, 1.45, 7.45), .4), m.poutre("WoodC", (-3.6, -1.1, 7.45), (3.6, -1.1, 7.45), .3)
    toit(m, -3.9, 3.9, -1.9, 2.1, 7.4, 8.9, 6, 3)
    m.prisme("Cloth", [(1.1 * math.cos(TAU * i / 12), 5.75 + 1.1 * math.sin(TAU * i / 12)) for i in range(12)], -1.3, -1.12)
    m.anneau("Or", (0, -1.22, 5.75), 1.1, .13, 16, 5, "Y")
    cle_or(m, 0, -1.45, 5.92, .86)
    for s in (-1, 1):
        m.poutre("Fer", (s * .6, -1.2, 6.6), (s * .6, -1.1, 7.4), .09)
    m.col((0, 0, .38), (7.4, 4.2, .76)), m.col((0, 0, 2.2), (5.3, 2.7, 3.2))
    for s in (-1, 1):
        m.col((s * 3.25, 1.45, 4.2), (.5, .5, 7))
    m.point("joueur", 0, -3.6, 0), m.point("invite", 0, -1.6, 2.6)


@meuble("comptoir_marche", "marche", "Comptoir du marché : auvent rayé vert, grande balance d'or, registre, bourses. Marchand côté +Y.", etiquette="MarcheVille")
def comptoir_marche(m):
    pl(m, -4.0, 4.0, -.9, .7, 0, .35, "WoodC", .05)
    pl(m, -3.95, 3.95, -.85, .6, .35, 3.0, "Wood", .05)
    for i in range(4):
        x = -2.88 + i * 1.92
        pl(m, x - .78, x + .78, -1.0, -.8, .7, 2.7, "WoodB", .06)
        etoile(m, x, -1.0, 1.7, .42, "Or", 4, .4, .12)
    pl(m, -4.3, 4.3, -1.35, 1.0, 3.0, 3.35, "WoodB", .08)
    for x in (-4.05, 4.05):
        poteau(m, x, -1.0, 8.0, .42, "WoodC"), poteau(m, x, 1.8, 9.2, .42, "WoodC")
        m.poutre("WoodC", (x, -1.0, 6.5), (x, .5, 8.3), .24)
    m.poutre("WoodC", (-4.5, -1.0, 7.9), (4.5, -1.0, 7.9), .34), m.poutre("WoodC", (-4.5, 1.8, 9.1), (4.5, 1.8, 9.1), .34)
    n, w = 7, 9.4 / 7                                             # auvent : lés pleins, feston arrondi
    for i in range(n):
        x0, x1, c = -4.7 + i * w, -4.7 + (i + 1) * w, ("ClothV", "ClothB")[i % 2]
        P = [(2.2, 9.42), (.2, 8.75), (-2.3, 7.95)]
        for (ya, za), (yb, zb) in zip(P, P[1:]):
            m.hexa(c, [(x0, yb, zb), (x1, yb, zb), (x1, ya, za), (x0, ya, za)], [(x0, yb, zb + .14), (x1, yb, zb + .14), (x1, ya, za + .14), (x0, ya, za + .14)])
        m.prisme(c, [(x0, 8.05), (x0, 7.3)] + [((x0 + x1) / 2 - w / 2 * math.cos(math.pi * k / 4), 7.3 - .42 * math.sin(math.pi * k / 4)) for k in (1, 2, 3)] + [(x1, 7.3), (x1, 8.05)], -2.42, -2.28)
    m.poutre("Or", (0, -1.05, 7.8), (0, -1.05, 6.6), .09)
    balance(m, 0, -1.05, 6.3, 1.12)
    with m.a(-2.9, -.3, 3.35, -8):                                # registre ouvert
        pl(m, -.85, .85, -.55, .55, 0, .1, "Cuir", .03)
        for s in (-1, 1):
            x0, x1 = sorted((s * .03, s * .78))
            m.hexa("Papier", [(x0, -.5, .08), (x1, -.5, .08), (x1, .5, .08), (x0, .5, .08)], [(x, y, .3 if abs(x) < .1 else .16) for x, y in ((x0, -.5), (x1, -.5), (x1, .5), (x0, .5))])
    for x, y, e in ((1.7, -.2, .95), (2.6, .15, 1.15), (3.4, -.35, .8)):
        bourse(m, x, y, 3.35, e)
    for x, y, k in ((1.15, -.75, 5), (.75, -.5, 3), (2.45, -.85, 2)):
        pieces_or(m, x, y, 3.35, k)
    m.caisse(-3.1, 3.0, 0, (1.7, 1.5, 1.4), 8), m.sac(2.6, 3.0, 0, .85)
    m.col((0, -.1, 1.7), (8.4, 2.1, 3.4))
    for x in (-4.05, 4.05):
        m.col((x, -1.0, 4), (.6, .6, 8)), m.col((x, 1.8, 4.6), (.6, .6, 9.2))
    m.point("marchand", 0, 2.2, 0), m.point("joueur", 0, -3.2, 0), m.point("invite", 0, -1.5, 3.4)


@meuble("tableau_primes", "tableau", "Tableau des primes : planches sombres, drap rouge, épées croisées, avis à silhouette. Sans texte : le jeu pose les noms.", etiquette="TableauDesPrimes")
def tableau_primes(m):
    for s in (-1, 1):
        poteau(m, s * 3.5, 0, 8.2, .62, "WoodC")
        m.tour("Fer", [(.46, 0), (.4, .25), (.16, .4), (.03, 1.25)], 6, s * 3.5, 0, 8.15)
        m.poutre("WoodC", (s * 3.5, 1.5, .1), (s * 3.5, .15, 3.4), .34)
        for z in (2.3, 6.9):
            pl(m, s * 3.5 - .4, s * 3.5 + .4, -.4, .4, z - .14, z + .14, "Fer", .03)
    for i in range(5):
        z = 1.9 + i * 1.08
        pl(m, -3.25, 3.25, -.16, .14, z + .02, z + 1.05, ("WoodC", "Wood")[i % 2], .05)
    pl(m, -3.45, 3.45, -.32, .26, 7.25, 7.65, "WoodC", .06), pl(m, -3.45, 3.45, -.32, .26, 1.6, 1.95, "WoodC", .06)
    n = 8                                                         # drap rouge à plis, bas déchiqueté
    for i in range(n):
        x0, x1 = -2.95 + i * 5.9 / n, -2.95 + (i + 1) * 5.9 / n
        y, b = -.3 - .1 * (i % 2), 2.35 + m.u(0, .45)
        m.prisme("ClothC", [(x0, 7.2), (x0, b + .3), ((x0 + x1) / 2, b), (x1, b + .3), (x1, 7.2)], y, -.2)
    affiche(m, 0, -.42, 4.35, 2.5, 3.3, -2)                       # grand avis : tête sous capuche
    with m.a(0, -.52, 4.65, m=Matrix.Rotation(math.radians(-2), 4, "Y")):
        m.prisme("Encre", [(-.95, -.95), (.95, -.95), (.72, -.25), (.4, -.05), (.52, .5), (.3, 1.0), (0, 1.22), (-.3, 1.0), (-.52, .5), (-.4, -.05), (-.72, -.25)], -.04, .06)
        m.prisme("Papier", [(-.24, .12), (0, -.05), (.24, .12), (.26, .5), (0, .72), (-.26, .5)], -.08, .0)
        for s in (-1, 1):
            m.prisme("Sceau", [(s * .13 - .08, .34), (s * .13 + .08, .34), (s * .13 + .08, .44), (s * .13 - .08, .44)], -.12, -.04)
        pl(m, -.8, .8, -.05, .03, -1.6, -1.3, "Encre", .01)
    m.tour("Sceau", [(.3, 0), (.3, .08), (.16, .12)], 9, .85, -.5, 3.0, m=RX)
    for x, z, w, h, r in ((-2.05, 5.4, 1.25, 1.6, 4), (-2.1, 3.45, 1.3, 1.5, -5), (2.05, 5.2, 1.3, 1.7, -4), (2.1, 3.25, 1.2, 1.45, 6)):
        affiche(m, x, -.42, z, w, h, r)
        m.prisme("Encre", [(x + .3 * a, z + .15 + .3 * b) for a, b in ((-1, -1), (1, -1), (.6, -.1), (.55, .7), (0, 1.1), (-.55, .7), (-.6, -.1))], -.56, -.46)
        m.clou("Fer", x, -.48, z + h / 2 - .15, .09)
    with m.a(1.0, -.5, 5.75, m=Matrix.Rotation(math.radians(24), 4, "Y") @ Matrix.Rotation(math.radians(-62), 4, "X")):   # dague plantée
        m.tour("Acier", [(.02, -.45), (.12, -.2), (.13, .35)], 4), m.poutre("Fer", (-.34, 0, .4), (.34, 0, .4), .13)
        m.cyl("Cuir", (0, 0, .4), (0, 0, 1.0), .09, n=6), m.tour("Or", [(.05, 1.0), (.14, 1.08), (.05, 1.18)], 6)
    for s in (-1, 1):                                             # épées croisées devant le bandeau haut
        with m.a(0, -.42 - .12 * (s > 0), 7.75, m=Matrix.Rotation(math.radians(s * 58), 4, "Y")):
            m.prisme("Acier", [(-.17, -1.5), (.17, -1.5), (.14, 1.9), (0, 2.3), (-.14, 1.9)], -.05, .05)
            m.poutre("Or", (-.55, 0, -1.5), (.55, 0, -1.5), .2), m.cyl("Cuir", (0, 0, -1.5), (0, 0, -2.25), .11, n=6), m.tour("Or", [(.06, 0), (.2, .14), (.06, .3)], 7, 0, 0, -2.5)
    ecu(m, 0, -.68, 7.75, .62, "ClothC")
    m.col((0, 0, 4.2), (7.6, .8, 8.4))
    m.point("affiche", 0, -.6, 4.4), m.point("joueur", 0, -4, 0), m.point("invite", 0, -1, 3.5)


@meuble("guichet_guilde", "guichet", "Guichet de la Guilde : loge à toit, arche ouverte, grille d'or, étoile, bannières bleues, cloche. Employé côté +Y.", etiquette="GuichetGuilde")
def guichet_guilde(m):
    pl(m, -3.8, 3.8, -1.7, 1.9, 0, .4, "Stone", .1)
    pl(m, -3.3, 3.3, -1.2, .1, .4, 3.2, "Wood", .05)
    for x in (-2.0, 0, 2.0):
        pl(m, x - .85, x + .85, -1.36, -1.15, .8, 2.85, "WoodB", .06), pl(m, x - .5, x + .5, -1.44, -1.3, 1.15, 2.5, "Wood", .05)
    pl(m, -3.75, 3.75, -1.75, .5, 3.2, 3.55, "WoodB", .08)
    for s in (-1, 1):
        pl(m, s * 3.3 - .42, s * 3.3 + .42, -1.3, -.4, .4, 8.1, "StoneB", .08)
        pl(m, s * 3.3 - .55, s * 3.3 + .55, -1.42, -.3, 7.4, 7.75, "Stone", .06), pl(m, s * 3.3 - .55, s * 3.3 + .55, -1.42, -.3, .4, .9, "Stone", .06)
        poteau(m, s * 3.4, 1.4, 8.0, .4, "WoodC", False)
        pl(m, s * 3.4 - .1, s * 3.4 + .1, -.4, 1.4, .4, 3.4, "Wood", .03)
        fanion(m, s * 3.3, -1.45, 7.2, .95, 3.0)
        etoile(m, s * 3.3, -1.6, 6.1, .34, "Or", 4, .36, .08)
    n = 8                                                         # fronton percé d'une arche
    A = [(2.88 * math.cos(math.pi * i / n), 5.35 + 1.35 * math.sin(math.pi * i / n)) for i in range(n + 1)]
    for (x1, z1), (x0, z0) in zip(A, A[1:]):
        m.hexa("Wood", [(x0, -1.05, z0), (x1, -1.05, z1), (x1, -.65, z1), (x0, -.65, z0)], [(x0, -1.05, 8.0), (x1, -1.05, 8.0), (x1, -.65, 8.0), (x0, -.65, 8.0)])
        m.poutre("Or", (x0, -1.08, z0), (x1, -1.08, z1), .2, .16)
    for x in (-2.3, -1.72, 1.72, 2.3):                            # grille d'or des deux côtés, milieu libre
        zt = 5.35 + 1.35 * math.sqrt(1 - (x / 2.88) ** 2)
        m.poutre("Or", (x, -.85, 3.5), (x, -.85, zt + .1), .11)
    for s in (-1, 1):
        m.poutre("Or", (s * 1.15, -.85, 3.5), (s * 1.15, -.85, 6.6), .16), m.poutre("Or", (s * 1.15, -.85, 4.9), (s * 2.9, -.85, 4.9), .11)
    m.poutre("WoodC", (-3.9, -1.0, 8.1), (3.9, -1.0, 8.1), .4), m.poutre("WoodC", (-3.9, 1.4, 8.1), (3.9, 1.4, 8.1), .35)
    toit(m, -4.2, 4.2, -2.2, 2.4, 8.1, 10.0, 6, 3)
    m.poutre("WoodC", (0, -1.0, 8.0), (0, -2.5, 8.0), .3)          # enseigne avancée devant l'avant-toit
    ecu(m, 0, -2.55, 7.95, 1.3), etoile(m, 0, -2.74, 7.9, .98, "Or", 4, .32, .2), etoile(m, 0, -2.73, 7.9, .5, "Or", 4, .5, .1, math.pi / 4)
    m.tour("Or", [(.42, 0), (.38, .1), (.26, .32), (.1, .44), (.08, .56)], 10, 1.9, -1.2, 3.55)   # cloche de comptoir
    with m.a(-.2, -.8, 3.55, 6):
        pl(m, -.75, .75, -.5, .5, 0, .08, "Cuir", .02), m.hexa("Papier", [(-.66, -.42, .06), (.66, -.42, .06), (.66, .42, .06), (-.66, .42, .06)], [(-.66, -.42, .16), (.66, -.42, .16), (.66, .42, .16), (-.66, .42, .16)])
    for i in range(3):
        m.cyl("Papier", (-2.9 + i * .3, -.2, 3.75), (-2.3 + i * .3, .3, 3.75), .15, n=6)
    lanterne(m, 0, .3, 8.0, .9)
    m.col((0, .1, .2), (7.6, 3.6, .4)), m.col((0, -.6, 2.0), (7.4, 2.2, 3.2))
    for s in (-1, 1):
        m.col((s * 3.3, .2, 4.2), (.9, 3.0, 7.8))
    m.point("employe", 0, 1.0, .4), m.point("joueur", 0, -3.6, 0), m.point("invite", 0, -1.8, 3.8)


@meuble("poste_passeur", "passeur", "Poste du passeur : haut mât à roue de chariot et lanterne, barre d'attache, plateau de pesée, malles, montoir.", etiquette="Passeur")
def poste_passeur(m):
    poteau(m, 0, 1.0, 9.6, .62, "WoodC")
    for i in range(4):
        a = TAU * i / 4 + .4
        m.pierre("StoneC", (.75 * math.cos(a), 1.0 + .75 * math.sin(a), .25), (.9, .7, .6), math.degrees(a), .15)
    m.tour("Or", [(.4, 0), (.46, .12), (.14, .3), (.24, .5), (.02, .85)], 8, 0, 1.0, 9.55)
    roue(m, 0, .35, 7.6, 1.35)
    m.poutre("WoodC", (0, .5, 7.6), (0, 1.0, 7.6), .4)
    m.poutre("WoodC", (0, 1.0, 9.0), (2.3, 1.0, 9.0), .3), m.poutre("WoodC", (0, 1.0, 7.5), (1.7, 1.0, 8.9), .22)
    lanterne(m, 2.05, 1.0, 8.9, 1.2)
    pl(m, -1.5, 1.5, .5, .68, 4.6, 5.5, "WoodB", .05)             # planche des départs : flèche peinte
    m.prisme("Cloth", [(-1.1, 4.9), (.3, 4.9), (.3, 4.72), (1.15, 5.05), (.3, 5.38), (.3, 5.2), (-1.1, 5.2)], .4, .53)
    for x in (-4.6, -1.6):                                        # barre d'attache
        poteau(m, x, .4, 3.1, .42, "Wood")
        m.tour("WoodC", [(.3, 0), (.3, .12), (.05, .34)], 6, x, .4, 3.05)
    m.cyl("WoodB", (-4.95, .4, 2.55), (-1.25, .4, 2.55), .17, n=7)
    for x in (-3.8, -2.6):
        m.anneau("Paille", (x, .4, 2.55), .26, .07, 8, 4, "X"), m.tube("Paille", [(x, .15, 2.45), (x + .1, 0, 1.8), (x - .05, .1, 1.3)], .06, 4)
    pl(m, 1.2, 4.6, -1.5, .9, .12, .42, "WoodB", .06)             # plateau de pesée, cadran et malles
    for x in (1.3, 4.5):
        pl(m, x - .12, x + .12, -1.6, 1.0, 0, .5, "Fer", .03)
    poteau(m, 4.3, 1.15, 4.6, .32, "Wood", False)
    m.tour("Papier", [(.62, 0), (.62, .12), (.02, .14)], 14, 4.3, .98, 4.7, m=RX), m.anneau("Or", (4.3, .92, 4.7), .64, .1, 14, 5, "Y")
    m.poutre("Encre", (4.3, .8, 4.62), (4.55, .8, 5.1), .08)
    with m.a(2.5, -.4, .42, -6):
        pl(m, -1.05, 1.05, -.65, .65, 0, 1.25, "Cuir", .1)
        for x in (-.6, .6):
            pl(m, x - .11, x + .11, -.72, .72, -.02, 1.33, "Trim", .03)
        pl(m, -.18, .18, -.78, -.6, .7, 1.05, "Or", .03)
    with m.a(2.35, -.35, 1.68, 10):
        pl(m, -.75, .75, -.5, .5, 0, .75, "WoodB", .06), pl(m, -.8, .8, -.55, .55, .3, .45, "Trim", .02)
    m.sac(3.8, -.7, .42, .72)
    pl(m, -4.3, -2.3, -2.3, -.9, 0, .75, "Stone", .1), pl(m, -4.3, -3.2, -2.25, -.95, .75, 1.5, "StoneB", .1)   # montoir
    m.col((0, 1.0, 4.8), (.8, .8, 9.6)), m.col((-3.1, .4, 1.5), (3.6, .5, 3.0)), m.col((2.9, -.3, .22), (3.4, 2.5, .44)), m.col((2.9, -.4, 1.2), (2.7, 1.5, 1.6))
    m.col((-3.3, -1.6, .38), (2.0, 1.4, .76)), m.col((-3.75, -1.6, 1.1), (1.1, 1.3, .8))
    m.point("passeur", .2, -.6, 0), m.point("joueur", 0, -3.4, 0), m.point("monture", -3.1, 2.8, 0), m.point("invite", 0, 0, 3.4)


@meuble("guerite_garde", "poste", "Guérite de garde : toit pointu, écu, hallebarde, cloche d'alarme, pupitre des amendes. Garde dedans ou devant.", etiquette="PosteDeGarde")
def guerite_garde(m):
    pl(m, -2.2, 2.2, -1.9, 2.0, 0, .35, "Stone", .1)
    for s in (-1, 1):
        for y in (-1.35, 1.45):
            pl(m, s * 1.75 - .2, s * 1.75 + .2, y - .2, y + .2, .35, 7.7, "WoodC", .05)
        for i in range(3):
            y = -1.0 + i * .82
            pl(m, s * 1.75 - .1, s * 1.75 + .1, y - .16, y + .62, .4, 4.3, ("Wood", "WoodB")[i % 2], .03)
        m.poutre("WoodC", (s * 1.75, -1.35, 4.4), (s * 1.75, 1.45, 4.4), .3), m.poutre("WoodC", (s * 1.75, -1.35, 7.4), (s * 1.75, 1.45, 7.4), .3)
        m.poutre("WoodC", (s * 1.75, -1.35, 5.9), (s * .85, -1.35, 7.3), .22)
    for i in range(4):
        x = -1.55 + i * .79
        pl(m, x, x + .74, 1.4, 1.58, .4, 7.5, ("Wood", "WoodB")[i % 2], .03)
    for y in (-1.35, 1.45):
        m.poutre("WoodC", (-1.95, y, 7.65), (1.95, y, 7.65), .36)
    for k in range(4):                                            # flèche à quatre pans, rangs de bardeaux
        with m.a(0, .05, 0, 90 * k):
            for r in range(4):
                za, zb = 7.7 + r * 1.0, 7.7 + (r + 1) * 1.0 + .12
                a, b = lerp(2.55, .12, r / 4), lerp(2.55, .12, min(1, (r + 1.12) / 4))
                nb = max(1, 4 - r)
                for i in range(nb):
                    u0, u1 = -1 + 2 * i / nb, -1 + 2 * (i + 1) / nb
                    j, e = .015 if nb > 1 else 0, m.u(.12, .2)
                    m.hexa(("Bardeau", "BardeauB")[m.rng.random() < .3], [(u0 * a + j, -a, za), (u1 * a - j, -a, za), (u1 * b - j, -b, zb), (u0 * b + j, -b, zb)][::1],
                           [(u0 * a * 1.0 + j, -a - e, za + .06), (u1 * a - j, -a - e, za + .06), (u1 * b - j, -b - .04, zb + .06), (u0 * b + j, -b - .04, zb + .06)])
    m.tour("WoodC", [(2.9, 7.62), (.15, 11.6)], 4, 0, .05, m=Matrix.Rotation(math.pi / 4, 4, "Z"))
    m.tour("Or", [(.3, 0), (.34, .15), (.1, .3), (.2, .5), (.02, 1.1)], 8, 0, .05, 11.5)
    m.poutre("WoodC", (-1.7, -1.4, 6.6), (1.7, -1.4, 6.6), .24)
    ecu(m, 0, -1.62, 6.55, .9), etoile(m, 0, -1.81, 6.55, .52, "Or", 4, .36, .12)
    m.poutre("WoodC", (1.75, -1.35, 6.4), (3.1, -1.35, 6.4), .24)   # cloche d'alarme
    m.tour("Or", [(.5, 0), (.44, .1), (.3, .5), (.2, .72), (.05, .8)], 10, 2.75, -1.35, 5.4), m.poutre("Fer", (2.75, -1.35, 6.4), (2.75, -1.35, 6.1), .1)
    m.tour("Fer", [(.04, -.14), (.13, -.06), (.04, .2)], 6, 2.75, -1.35, 5.4), m.tube("Paille", [(2.75, -1.35, 5.3), (2.8, -1.35, 4.4), (2.72, -1.35, 3.7)], .05, 4)
    m.cyl("Wood", (-2.35, -1.55, .3), (-2.05, -1.35, 7.0), .1, n=6)   # hallebarde appuyée
    with m.a(-2.03, -1.34, 7.0, m=Matrix.Rotation(math.radians(2.6), 4, "Y")):
        m.prisme("Acier", [(-.1, -.1), (.1, -.1), (.13, .3), (0, 1.3), (-.13, .3)], -.05, .05)
        m.prisme("Acier", [(.05, -.65), (.3, -.62), (.75, -.9), (.62, -.35), (.75, .2), (.3, -.1), (.05, -.12)], -.04, .04), m.prisme("Acier", [(-.65, -.4), (-.06, -.55), (-.06, -.25)], -.04, .04)
    with m.a(2.9, .2, 0):                                         # pupitre des amendes et tronc à pièces
        poteau(m, 0, 0, 2.7, .4, "Wood", False), pl(m, -.55, .55, -.5, .5, 0, .25, "WoodC", .05)
        m.hexa("WoodB", [(-.75, -.6, 2.55), (.75, -.6, 2.55), (.75, .6, 3.0), (-.75, .6, 3.0)], [(-.75, -.6, 2.75), (.75, -.6, 2.75), (.75, .6, 3.2), (-.75, .6, 3.2)])
        m.hexa("Papier", [(-.5, -.45, 2.78), (.5, -.45, 2.78), (.5, .45, 3.11), (-.5, .45, 3.11)], [(-.5, -.45, 2.87), (.5, -.45, 2.87), (.5, .45, 3.2), (-.5, .45, 3.2)])
    lanterne(m, 0, -.2, 7.5, .9)
    m.col((0, .05, .18), (4.4, 3.9, .36)), m.col((0, 1.5, 4), (3.9, .4, 7.3)), m.col((2.9, .2, 1.5), (1.5, 1.2, 3.0))
    for s in (-1, 1):
        m.col((s * 1.75, .05, 4), (.4, 3.2, 7.3))
    m.point("garde", 0, .1, .36), m.point("joueur", 0, -3.8, 0), m.point("invite", 0, -1.6, 3.4)


# ================================================================================================ forge
def braises(m, x, y, z, rx, ry, n=16):
    m.tour("Charbon", [(1.0, 0), (.95, .12), (.02, .2)], 12, m=Matrix.Translation((x, y, z)) @ Matrix.Diagonal((rx, ry, 1, 1)))
    for i in range(n):
        a, q = TAU * i * .382, math.sqrt((i + .5) / n) * .88
        m.pierre(("Braise", "Charbon", "Glow")[i % 3], (x + rx * q * math.cos(a), y + ry * q * math.sin(a), z + .22 + .1 * (1 - q)), (m.u(.4, .6), m.u(.35, .5), m.u(.3, .45)), m.u(0, 90), .18)


def marteau(m, x, y, z, rz=0.0, e=1.0):
    with m.a(x, y, z, rz, e=e):                                   # couché, manche selon +X
        pl(m, -.24, .24, -.5, .5, 0, .46, "Fer", .08), m.cyl("WoodB", (.1, 0, .23), (1.75, 0, .2), .09, .11, 6)


@meuble("enclume_forge", "forge", "Enclume sur billot cerclé, marteau posé, lame rouge ; frapper depuis -Y.", etiquette="Forge")
def enclume_forge(m):
    m.tour("Wood", [(1.5, 0), (1.42, .25), (1.32, 1.35), (1.36, 1.5), (.02, 1.5)], 14)
    for z in (.4, 1.15):
        m.anneau("Trim", (0, 0, z), 1.37 + (.04 if z < 1 else 0), .1, 14, 4)
    f = lambda a, b, z: [(-a, -b, z), (a, -b, z), (a, b, z), (-a, b, z)]
    for p, q in ((f(1.2, .8, 1.5), f(1.15, .75, 1.75)), (f(1.1, .7, 1.75), f(.55, .42, 2.1)), (f(.55, .42, 2.1), f(.6, .42, 2.4)), (f(.6, .42, 2.4), f(1.4, .56, 2.75))):
        m.hexa("Fer", p, q)
    pl(m, -1.6, 1.35, -.6, .6, 2.72, 3.25, "Trim", .07)            # table polie
    m.tour("Trim", [(.52, 0), (.46, .5), (.3, 1.15), (.06, 1.75)], 10, m=Matrix.Translation((1.3, 0, 2.98)) @ Matrix.Rotation(math.radians(86), 4, "Y"))   # bigorne
    m.hexa("Fer", [(-2.0, -.42, 2.85), (-1.55, -.5, 2.7), (-1.55, .5, 2.7), (-2.0, .42, 2.85)], [(-2.0, -.42, 3.24), (-1.55, -.5, 3.24), (-1.55, .5, 3.24), (-2.0, .42, 3.24)])
    with m.a(-.35, -.05, 3.27, 32):                               # lame en chauffe
        m.prisme("Braise", [(-1.15, -.2), (1.0, -.2), (1.45, 0), (1.0, .2), (-1.15, .2)], 0, .14, Matrix.Rotation(-math.pi / 2, 4, "X") @ Matrix.Translation((0, -.14, 0)))
        m.poutre("Fer", (-1.15, 0, .07), (-1.8, 0, .07), .16)
    marteau(m, .75, .1, 3.25, -62, .85)
    with m.a(0, -1.45, .95, m=Matrix.Rotation(math.radians(8), 4, "X")):   # pinces pendues au cercle
        m.anneau("Fer", (0, 0, .2), .3, .06, 10, 4, "Y", math.pi * .1, math.pi * .9)
        for s in (-1, 1):
            m.tube("Fer", [(s * .28, 0, .28), (s * -.02, 0, -.15), (s * -.16, 0, -.8)], .06, 4)
    m.lumiere(-.3, -.6, 3.9, 10, .7, (255, 130, 60))
    m.col((0, 0, .75), (2.6, 2.6, 1.5)), m.col((0, 0, 2.4), (2.6, 1.2, 1.7)), m.col((2.1, 0, 3.0), (1.5, .7, .6))
    m.point("forgeron", 0, -2.3, 0), m.point("lame", -.3, 0, 3.4), m.point("invite", 0, -1.2, 3.2)


@meuble("foyer_forge", "forge", "Foyer de forge : brique et pierre, braises, hotte de fer, soufflet à droite. Bouche vers -Y.", station="chauffer")
def foyer_forge(m):
    pl(m, -2.9, 2.9, -2.1, 2.1, 0, .4, "StoneC", .08)
    for s in (-1, 1):                                             # deux piles, niche à bois entre elles
        for i in range(3):
            pl(m, *sorted((s * 1.15, s * 2.65)), -1.9, 1.9, .4 + i * .7, 1.06 + i * .7, ("Brique", "Stone")[(i + (s > 0)) % 2], .08)
    pl(m, -1.2, 1.2, 1.0, 1.9, .4, 2.5, "Brique", .04)
    m.buches(0, -.2, 2.1, 1.3, 1.6)
    pl(m, -2.85, 2.85, -2.1, 2.05, 2.5, 2.85, "StoneB", .08)
    for x, y, a, b in ((-2.35, 0, .6, 3.7), (2.35, 0, .6, 3.7), (0, 1.6, 4.1, .6)):
        pl(m, x - a / 2, x + a / 2, y - b / 2, y + b / 2, 2.85, 3.35, "Brique", .07)
    pl(m, -2.0, 2.0, -1.85, -1.4, 2.85, 3.1, "Brique", .06)
    braises(m, 0, .05, 2.85, 1.75, 1.35)
    for x, h, r in ((-.5, 1.3, .3), (.25, 1.7, .36), (.85, 1.0, .24)):
        m.tour("Glow", [(.05, 0), (r, h * .28), (r * .6, h * .62), (.02, h)], 6, x, .4, 3.05)
    for x in (-2.35, 2.35):
        for y in (-1.55, 1.55):
            m.poutre("Fer", (x, y, 3.3), (x, y, 5.7), .26)
    F = lambda a, b, z, c=0: [(-a, -b + c, z), (a, -b + c, z), (a, b + c, z), (-a, b + c, z)]
    pl(m, -2.75, 2.75, -1.95, 1.95, 5.55, 5.95, "Trim", .06)
    
    for i in range(4):                                            # hotte en assises de pierre
        f0, f1 = lerp(0, 1, i / 4), lerp(0, 1, (i + 1) / 4)
        m.hexa(("StoneB", "Stone")[i % 2], F(lerp(2.62, 1.0, f0), lerp(1.82, .85, f0), 5.95 + 2.05 * f0, .35 * f0), F(lerp(2.55, .93, f1), lerp(1.75, .8, f1), 5.95 + 2.05 * f1, .35 * f1))
    pl(m, -1.1, 1.1, -.6, 1.3, 7.95, 8.25, "Trim", .05)
    for i in range(4):
        z = 8.2 + i * .85
        pl(m, -.82, .82, -.4, 1.1, z, z + .82, ("Brique", "Stone")[i % 2], .06)
    pl(m, -1.05, 1.05, -.65, 1.35, 11.6, 12.0, "StoneB", .07)
    for i in range(5):
        m.clou("Or", -2.2 + i * 1.1, -1.95, 5.75, .1)
    with m.a(4.3, .3, 0):                                         # soufflet : deux joues, cuir plissé, tuyère vers le feu
        for y in (-.75, .75):
            m.poutre("WoodC", (0, y, 0), (0, y, 3.0), .3)
        with m.a(0, 0, 3.0, m=Matrix.Rotation(math.radians(6), 4, "Y")):
            g = [(-1.35, -.2), (-.9, -.6), (.5, -.95), (1.2, -.75), (1.35, 0), (1.2, .75), (.5, .95), (-.9, .6), (-1.35, .2)]
            RXp = Matrix.Rotation(-math.pi / 2, 4, "X")
            for z, k, c, t in ((0, 1, "Wood", .16), (.16, .9, "Cuir", .2), (.36, .97, "Cuir", .16), (.52, .88, "Cuir", .2), (.72, .96, "Cuir", .16), (.88, 1, "Wood", .16)):
                m.prisme(c, [(a * k, b * k) for a, b in g][::1], -t, 0, RXp @ Matrix.Translation((0, -z, 0)))
            m.tour("Fer", [(.3, 0), (.16, .6), (.12, 1.0)], 8, m=Matrix.Translation((-1.2, 0, .5)) @ Matrix.Rotation(-math.pi / 2, 4, "Y"))
            m.poutre("WoodB", (.6, 0, 1.1), (2.2, 0, 1.55), .2)
    for x, l in ((-1.5, 1.5), (-1.0, 1.8)):                       # tisonniers pendus au rail
        m.poutre("Fer", (x, -2.05, 5.6), (x, -2.05, 5.6 - l), .08), m.poutre("Fer", (x - .02, -2.05, 5.6 - l), (x + .25, -2.05, 5.5 - l), .08)
    m.lumiere(0, -1.2, 4.0, 26, 2.0, (255, 140, 66))
    m.col((0, 0, 1.6), (5.8, 4.2, 3.2)), m.col((0, 0, 7.0), (5.3, 3.8, 3.0)), m.col((0, .35, 10.2), (2.0, 2.0, 3.6)), m.col((4.6, .3, 2.0), (3.0, 2.0, 4.0))
    m.point("forgeron", 0, -3.4, 0), m.point("feu", 0, 0, 3.3), m.point("fumee", 0, .35, 12.1), m.point("soufflet", 6.4, .3, 0)


@meuble("meule_aiguiser", "forge", "Meule à aiguiser sur bâti, manivelle, auge d'eau, épée à l'affûtage. Le joueur se tient en -Y.", station="finir", piece_mobile="aucune : la roue est fondue au bâti")
def meule_aiguiser(m):
    for s in (-1, 1):
        for y, q in ((-1.5, -.35), (1.5, .35)):
            m.poutre("Wood", (s * .85, y, 0), (s * .75, q, 2.75), .36)
        m.poutre("WoodC", (s * .82, -1.7, .75), (s * .82, 1.7, .75), .3)
        pl(m, s * .75 - .22, s * .75 + .22, -.55, .55, 2.4, 2.95, "WoodC", .06)
    for y in (-1.35, 1.35):
        m.poutre("WoodC", (-1.05, y, .75), (1.05, y, .75), .26)
    k, r = Matrix.Translation((0, 0, 2.7)) @ RY, 1.6               # roue, axe X
    m.tour("Stone", [(.2, -.34), (r - .1, -.34), (r, -.24), (r, .24), (r - .1, .34), (.2, .34)], 20, m=k)
    m.tour("Trim", [(.42, -.42), (.42, .42)], 8, m=k), m.cyl("Fer", (-1.25, 0, 2.7), (1.6, 0, 2.7), .13, n=6)
    m.poutre("Fer", (1.55, 0, 2.7), (1.55, -.75, 2.05), .18), m.cyl("WoodB", (1.5, -.75, 2.05), (2.25, -.75, 2.05), .14, n=6)
    pl(m, -.6, .6, -1.25, 1.25, .5, .68, "WoodC", .03)             # auge sous la roue
    for s in (-1, 1):
        pl(m, s * .56 - .07, s * .56 + .07, -1.3, 1.3, .55, 1.35, "WoodB", .03), pl(m, -.56, .56, s * 1.25 - .07, s * 1.25 + .07, .55, 1.35, "WoodB", .03)
    m.bx("Eau", -.5, -1.18, .66, 1.0, 2.36, .5)
    m.poutre("Wood", (-.95, -1.75, 3.35), (.95, -1.75, 3.35), .2)   # repose-lame
    for s in (-1, 1):
        m.poutre("Wood", (s * .85, -1.35, .8), (s * .85, -1.75, 3.35), .2)
    with m.a(.1, -1.42, 3.55, 6, m=Matrix.Rotation(math.radians(-24), 4, "X") @ Matrix.Rotation(math.pi / 2, 4, "Y") @ Matrix.Rotation(math.pi / 2, 4, "Z")):
        m.prisme("Acier", [(-.2, -1.0), (.2, -1.0), (.17, 1.7), (0, 2.15), (-.17, 1.7)], -.05, .05)
        m.poutre("Or", (-.55, 0, -1.05), (.55, 0, -1.05), .18), m.cyl("Cuir", (0, 0, -1.05), (0, 0, -1.8), .11, n=6), m.tour("Or", [(.06, 0), (.18, .12), (.06, .26)], 7, 0, 0, -2.05)
    m.poutre("WoodC", (-.75, .5, 2.8), (-.75, .75, 5.2), .2), m.poutre("WoodC", (-.75, .7, 5.1), (0, .3, 5.1), .18)   # goutte-à-goutte
    m.tour("WoodB", [(.3, 0), (.38, .75), (.32, .75), (.28, .2)], 8, 0, .25, 4.75), m.anneau("Trim", (0, .25, 5.15), .37, .05, 8, 4)
    m.col((0, 0, 1.4), (2.2, 3.4, 2.8)), m.col((0, 0, 3.4), (.8, 2.6, 1.8))
    m.point("forgeron", 0, -3.0, 0), m.point("contact", 0, -1.4, 3.5), m.point("invite", 0, -1.8, 3.2)


@meuble("bac_trempe", "forge", "Bac de trempe : cuve de douves cerclée, eau, deux lames plongées, pinces, râtelier. Face -Y.", station="tremper")
def bac_trempe(m):
    a, b, h, n = 2.5, 1.35, 2.3, 20                               # cuve ovale : une douve par facette
    pt = lambda t, k, z: (a * k * math.copysign(abs(math.cos(t)) ** .8, math.cos(t)), b * k * math.copysign(abs(math.sin(t)) ** .8, math.sin(t)), z)
    for i in range(n):
        t0, t1 = TAU * i / n + .012, TAU * (i + 1) / n - .012
        z = h + m.u(-.06, .08)
        m.hexa(("Wood", "WoodB", "Wood")[i % 3], [pt(t0, .94, 0), pt(t1, .94, 0), pt(t1, .84, 0), pt(t0, .82, 0)], [pt(t0, 1.05, z), pt(t1, 1.05, z), pt(t1, .93, z), pt(t0, .93, z)])
    for z, k in ((.4, .975), (1.75, 1.035)):
        P = [pt(TAU * i / n, k, z) for i in range(n + 1)]
        for p, q in zip(P, P[1:]):
            m.poutre("Trim", p, q, .12, .26)
    m.ajoute("Eau", [pt(TAU * i / n, k, z) for k, z in ((.86, .3), (.95, 1.95)) for i in range(n)], [tuple(range(n))[::-1], tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)])
    for x, y, inc, c in ((-1.0, .1, 14, "Or"), (-.15, -.2, -9, "Trim")):   # épées plongées, gardes dehors
        with m.a(x, y, 2.45, 12, m=Matrix.Rotation(math.radians(inc), 4, "Y")):
            m.prisme("Acier", [(-.15, -1.5), (.15, -1.5), (.17, .35), (-.17, .35)], -.05, .05)
            m.poutre(c, (-.5, 0, .4), (.5, 0, .4), .18), m.cyl("Cuir", (0, 0, .4), (0, 0, 1.1), .11, n=6), m.tour(c, [(.06, 0), (.19, .13), (.06, .28)], 7, 0, 0, 1.08)
    for s in (-1, 1):                                             # pinces posées en travers du bord
        m.tube("Fer", [(1.0 + s * .12, -1.75, 2.5), (1.15, -.3, 2.52), (1.15 - s * .16, .9, 2.52), (1.15, 1.35, 2.5)], .075, 5)
    for x in (-2.2, 2.2):                                         # râtelier au dos
        m.poutre("WoodC", (x, 1.75, 0), (x, 1.75, 5.6), .34)
    m.poutre("WoodC", (-2.5, 1.75, 5.2), (2.5, 1.75, 5.2), .34), m.poutre("WoodC", (-2.3, 1.75, 3.4), (2.3, 1.75, 3.4), .22)
    for i, x in enumerate((-1.45, -.55, .4, 1.4)):
        l = (2.2, 1.7, 2.4, 1.5)[i]
        m.poutre("Fer", (x, 1.5, 5.15), (x, 1.5, 5.15 - l), .1), m.anneau("Fer", (x, 1.48, 5.15 - l - .2), .2, .055, 8, 4, "Y") if i % 2 else m.prisme("Acier", [(x - .24, 5.15 - l - .55), (x + .24, 5.15 - l - .55), (x + .14, 5.2 - l), (x - .14, 5.2 - l)], 1.44, 1.56)
        m.clou("Trim", x, 1.55, 5.2, .1)
    m.seau(3.1, -.5, 0, 1.05)
    m.col((0, 0, 1.15), (5.0, 2.7, 2.3)), m.col((0, 1.75, 2.8), (4.8, .4, 5.6))
    m.point("forgeron", 0, -2.8, 0), m.point("vapeur", 0, 0, 2.2), m.point("invite", 0, -1.5, 2.8)


@meuble("etabli_artisan", "etabli", "Établi : plateau épais, étau, scie, rabot, maillet, plan déroulé, panneau d'outils au dos.", etiquette="Workstation")
def etabli_artisan(m):
    for sx in (-1, 1):
        for y in (-.95, .95):
            pl(m, sx * 3.0 - .27, sx * 3.0 + .27, y - .27, y + .27, 0, 2.95, "WoodC", .06)
        m.poutre("WoodC", (sx * 3.0, -.95, .7), (sx * 3.0, .95, .7), .3)
    for i in range(3):
        pl(m, -3.0, 3.0, -.85 + i * .58, -.31 + i * .58, .8, .98, ("Wood", "WoodB")[i % 2], .03)
    pl(m, -2.95, 2.95, -1.15, 1.1, 2.35, 2.95, "Wood", .05)
    for x in (-.9, 1.0):                                          # tiroirs
        pl(m, x - .75, x + .75, -1.27, -1.1, 2.42, 2.88, "WoodB", .04), m.tour("Or", [(.05, 0), (.13, .08), (.05, .2)], 6, x, -1.25, 2.65, m=RX)
    for i in range(3):
        pl(m, -3.6, 3.6, -1.45 + i * .95, -.52 + i * .95, 2.95, 3.35, ("WoodB", "Wood", "WoodB")[i], .06)
    for z, l in ((1.12, 4.6), (1.36, 3.8)):                       # planches et rouleau au rang bas
        pl(m, -l / 2, l / 2, -.5, .3, z - .12, z + .1, "WoodB", .03)
    with m.a(-3.05, -1.55, 3.0):                                  # étau
        pl(m, -.6, .6, -.02, .3, -.45, .75, "Fer", .06), pl(m, -.6, .6, -.62, -.36, -.45, .75, "Fer", .06), m.cyl("Trim", (0, .1, -.05), (0, -1.15, -.05), .13, n=6), m.poutre("Trim", (-.55, -1.05, -.05), (.55, -1.05, -.05), .11)
        pl(m, -.42, .42, -.36, -.02, .1, 1.35, "WoodB", .03)
    pl(m, -3.5, 3.5, 1.2, 1.4, 3.35, 6.6, "Wood", .04), pl(m, -3.7, 3.7, 1.05, 1.55, 6.55, 6.9, "WoodC", .06)
    for x in (-3.5, 3.5):
        pl(m, x - .2, x + .2, 1.1, 1.5, 3.3, 6.6, "WoodC", .05)
    n = 9                                                         # scie : lame dentée, poignée de bois
    m.prisme("Acier", [(-2.9, 5.55), *[q for i in range(n) for q in ((-2.9 + i * 2.2 / n, 5.5 - i * .045), (-2.9 + (i + .5) * 2.2 / n, 5.32 - i * .045))], (-.7, 5.05), (-.7, 6.0)], 1.05, 1.13)
    m.prisme("Cuir", [(-.75, 4.95), (-.15, 4.85), (.02, 5.4), (-.15, 6.1), (-.75, 6.05)], 1.0, 1.2)
    for x, l, c in ((.65, 1.5, "Acier"), (1.15, 1.3, "Acier"), (1.6, 1.65, "Fer")):   # ciseaux
        m.cyl("WoodB", (x, 1.05, 6.1), (x, 1.05, 5.4), .13, .1, 6), m.prisme(c, [(x - .09, 5.45 - l * .6), (x + .09, 5.3 - l * .6), (x + .09, 5.45), (x - .09, 5.45)], 1.02, 1.1)
    m.cyl("WoodB", (2.55, 1.05, 4.0), (2.55, 1.05, 5.7), .11, n=6), pl(m, 2.05, 3.05, .8, 1.2, 5.55, 6.05, "Fer", .07)
    pl(m, -3.2, -1.2, .8, 1.15, 4.15, 4.27, "WoodB", .02)
    for i, c in enumerate(("Cloth", "Sceau", "Papier")):
        m.tour(c, [(.2, 0), (.24, .25), (.12, .42), (.14, .55)], 7, -2.8 + i * .6, .95, 4.27)
    with m.a(.4, -.35, 3.36, -7):                                 # plan déroulé
        m.bx("Papier", -1.2, -.7, 0, 2.4, 1.4, .05), m.cyl("Papier", (-1.2, -.7, .13), (-1.2, .7, .13), .13, n=6), m.cyl("Papier", (1.2, -.7, .13), (1.2, .7, .13), .13, n=6)
        m.anneau("Encre", (0, .05, .05), .42, .035, 12, 4), m.poutre("Encre", (-.85, -.35, .06), (.85, .4, .06), .05)
    with m.a(-1.6, -.3, 3.35, 24):                                # rabot
        pl(m, -.7, .7, -.24, .24, 0, .4, "Cuir", .06), m.poutre("Acier", (.05, 0, .3), (-.2, 0, .85), .3, .07), m.tour("Cuir", [(.1, 0), (.16, .2), (.05, .34)], 7, .5, 0, .38), pl(m, -.6, -.4, -.1, .1, .35, .85, "Cuir", .04)
    with m.a(2.4, -.5, 3.35, 150):                                # maillet
        pl(m, -.32, .32, -.52, .52, 0, .55, "WoodC", .08), m.cyl("WoodB", (.2, 0, .28), (1.6, 0, .2), .1, n=6)
    for i in range(6):                                            # copeaux
        m.anneau("ClothB", (-2.2 + m.u(-.6, .9), -.95 + m.u(-.2, .2), 3.42), .12, .035, 6, 3, "XY"[i % 2])
    m.col((0, 0, 1.68), (7.2, 2.9, 3.36)), m.col((0, 1.3, 5.1), (7.3, .5, 3.6))
    m.point("artisan", 0, -2.8, 0), m.point("invite", 0, -1.5, 3.4)


# ================================================================================================ prison
@meuble("cellule_prison", "cellule", "Cellule 12 x 12 sans plafond, grille ouverte de 4 studs : paillasse, seau, blocs à casser, bandages à coudre.", etiquette="CellulePrison")
def cellule_prison(m):
    pl(m, -6, 6, -6, 6, 0, .35, "StoneC", .08)
    w, H = 6.0, 8.0
    for cote in range(3):                                         # trois murs : noyau plein, blocs en saillie des deux côtés
        with m.a(0, 0, 0, (0, 90, -90)[cote]):
            m.bx("StoneC", -w, w - .85, .3, 2 * w, .6, H - .5)
            for r in range(4):
                z0, z1 = .35 + r * 1.9, .35 + (r + 1) * 1.9 - .08
                X = [-w] + [-w + (i + (.5 if r % 2 else 0)) * 3.0 for i in range(1 - r % 2, 4)] + [w]
                for x0, x1 in zip(X, X[1:]):
                    s = m.u(0, .1)
                    m.bx(("Stone", "StoneB", "StoneC", "Stone")[m.rng.randrange(4)], x0 + .06, w - 1.0 - s, z0, x1 - x0 - .12, 1.0 + s * 1.5, z1 - z0, .035)
            m.bx("StoneB", -w - .1, w - 1.1, H - .05, 2 * w + .2, 1.2, .35)
            m.col((0, w - .5, H / 2 + .2), (2 * w, 1.0, H + .4))
    for z in (.9, 4.6, 7.9):                                       # grille de façade ; passage x de -2 à 2
        for s in (-1, 1):
            if z < 7:
                m.poutre("Fer", (s * 2.1, -5.5, z), (s * 5.1, -5.5, z), .3, .2)
        if z > 7:
            m.poutre("Fer", (-5.6, -5.5, z), (5.6, -5.5, z), .4, .36)
    for s in (-1, 1):
        for i in range(4):
            m.cyl("Trim", (s * (2.75 + i * .72), -5.5, .3), (s * (2.75 + i * .72), -5.5, 7.8), .14, n=6)
        m.poutre("Fer", (s * 2.1, -5.5, .3), (s * 2.1, -5.5, 7.9), .36)
        m.col((s * 3.6, -5.5, 4), (3.2, .5, 7.8))
    for i in range(5):
        m.tour("Fer", [(.16, 0), (.2, .12), (.03, .8)], 5, -4.4 + i * 2.2, -5.5, 8.05)
    with m.a(2.1, -5.7, 0, -100):                                 # porte ouverte vers l'extérieur
        for z in (.9, 4.2, 7.2):
            m.poutre("Fer", (0, 0, z), (4.0, 0, z), .22) if z != 4.2 else pl(m, 0, 4.0, -.12, .12, 3.9, 4.5, "Fer", .04)
        for i in range(6):
            m.cyl("Trim", (.12 + i * .75, 0, .5), (.12 + i * .75, 0, 7.4), .13, n=6)
        pl(m, 3.1, 3.9, -.24, .24, 3.7, 4.7, "Trim", .05), m.tour("Or", [(.2, -.3), (.2, .3)], 8, 3.5, 0, 4.2, m=RX)
        m.col((2.0, 0, 4), (4.0, .4, 7))
    with m.a(-3.6, 1.6, .35):                                     # paillasse et couverture
        pl(m, -1.3, 1.3, -2.7, 2.7, 0, .55, "Paille", .14), pl(m, -1.36, 1.36, -2.5, .7, .42, .72, "ClothC", .1), pl(m, -1.0, 1.0, 1.5, 2.6, .5, .95, "ClothB", .16)
        for i in range(12):
            a = m.u(0, TAU)
            m.poutre("Paille", (1.45 * math.cos(a), 2.85 * math.sin(a), .1), (1.9 * math.cos(a + .2), 3.3 * math.sin(a + .2), .05), .08)
        m.col((0, 0, .35), (2.6, 5.4, .7))
    with m.a(3.3, 3.2, .35):                                      # blocs à casser, masse
        for x, y, z, t in ((0, .2, .55, (1.9, 1.6, 1.2)), (-1.3, -.5, .3, (1.0, .9, .7)), (1.1, -.9, .35, (1.0, 1.1, .8)), (.1, .3, 1.45, (1.2, 1.1, .7)), (-.4, -1.4, .16, (.6, .5, .4)), (.4, -1.8, .12, (.4, .4, .3))):
            m.pierre("StoneB", (x, y, z), t, m.u(0, 80), .16)
        m.cyl("WoodB", (-1.3, -1.6, .15), (-.75, .1, 2.9), .11, n=6), m.bc("Fer", -.72, .15, 3.0, 1.1, .5, .5, 10)
        m.col((0, 0, .7), (2.6, 2.4, 1.4))
    with m.a(3.6, -2.2, .35):                                     # tabouret, panier de bandages, aiguille
        m.tabouret(0, 0, 0, 1.7, .7)
        for i, (x, y) in enumerate(((-1.4, .5), (-1.1, 1.05), (-1.75, 1.0))):
            m.tour("ClothB", [(.34, 0), (.36, .5), (.1, .5)], 9, x, y, .02 + .02 * i)
        m.tour("ClothB", [(.34, 0), (.36, .5), (.1, .5)], 9, -1.4, .85, .54)
    m.seau(-4.2, -3.3, .35, 1.1)
    for s in (-1, 1):                                             # anneaux et chaînes au mur du fond
        m.anneau("Fer", (s * .9, 4.75, 4.6), .32, .08, 9, 4, "Y")
        for i in range(4):
            m.anneau("Trim", (s * .9, 4.8, 4.05 - i * .4), .2, .06, 6, 4, "XY"[i % 2])
    m.col((0, 0, .17), (12, 12, .35))
    m.point("prisonnier", 0, 0, .4), m.point("sortie", 0, -8, 0), m.point("casser_pierres", 2.6, .6, .4), m.point("coudre_bandages", 2.4, -3.0, .4)


@meuble("grille_egout", "sortie", "Sortie d'égout : bouche voûtée de pierre, barreaux tordus au milieu, filet d'eau. À adosser à un mur ou un talus (+Y).", etiquette="SortieEgout")
def grille_egout(m):
    n, R, zc = 9, 2.5, 2.7
    for s in (-1, 1):
        for i in range(2):
            pl(m, *sorted((s * R, s * (R + 1.1 + .15 * (i % 2)))), -1.1, 2.4, .1 + i * 1.3, 1.36 + i * 1.3, ("StoneC", "Stone")[(i + (s > 0)) % 2], .09)
        pl(m, *sorted((s * 3.5, s * 5.2)), -.5, 2.4, 0, 3.4, "Stone", .1), pl(m, *sorted((s * 3.4, s * 5.4)), -.7, 2.4, 3.4, 3.8, "StoneB", .08)
    for i in range(n):                                            # claveaux
        a0, a1 = math.pi * i / n + .012, math.pi * (i + 1) / n - .012
        e, y = (1.45, -1.35) if i == n // 2 else (1.1 + .12 * (i % 2), -1.1)
        P = [(r * math.cos(a), zc + r * math.sin(a)) for r, a in ((R, a0), (R + e, a0), (R + e, a1), (R, a1))]
        m.prisme(("StoneB", "Stone")[i % 2], P, y, 2.4)
    m.prisme("Charbon", [(-R - .3, 0), (R + .3, 0)] + [((R + .3) * math.cos(math.pi * i / 8), zc + (R + .3) * math.sin(math.pi * i / 8)) for i in range(9)], 2.0, 2.35)
    pl(m, -2.7, 2.7, -1.6, 2.3, 0, .3, "StoneC", .06)
    m.hexa("Eau", [(-.8, -1.75, .2), (.8, -1.75, .2), (.9, 2.0, .25), (-.9, 2.0, .25)], [(-.8, -1.75, .36), (.8, -1.75, .36), (.9, 2.0, .42), (-.9, 2.0, .42)])
    m.hexa("Eau", [(-.95, -1.95, 0), (.95, -1.95, 0), (.8, -1.55, 0), (-.8, -1.55, 0)], [(-.8, -1.75, .355), (.8, -1.75, .355), (.8, -1.6, .355), (-.8, -1.6, .355)])
    f = [((1.9 + m.u(-.35, .3)) * math.cos(TAU * i / 13), -2.55 + (.95 + m.u(-.15, .15)) * math.sin(TAU * i / 13)) for i in range(13)]   # flaque
    m.ajoute("Eau", [(x, y, 0) for x, y in f] + [(x * .96, y * .99, .07) for x, y in f], [tuple(range(13))[::-1], tuple(range(13, 26))] + [(i, (i + 1) % 13, 13 + (i + 1) % 13, 13 + i) for i in range(13)])
    for z in (1.3, 3.9):
        x = 2.55 if z < 3 else 2.2
        m.poutre("Fer", (-x, -.55, z), (-.75, -.55, z), .24), m.poutre("Fer", (.75, -.55, z), (x, -.55, z), .24)
    for x, b in ((-2.0, 0), (-1.25, 0), (-.6, -.75), (.6, .85), (1.3, .1), (2.0, 0)):   # deux barreaux écartés
        zt = zc + math.sqrt(R * R - x * x) + .1
        m.tube("Trim", [(x, -.55, .2), (x + b * .55, -.6 - abs(b) * .15, 1.3), (x + b, -.65 - abs(b) * .3, 2.5), (x + b * .55, -.6 - abs(b) * .15, 3.7), (x, -.55, zt)], .15, 6)
    for x, y, z, r in ((-3.4, -1.15, 3.6, .5), (2.9, -1.15, 4.6, .42), (-4.6, -.75, 3.75, .5), (4.3, -.72, 3.8, .55), (3.2, -1.15, .3, .5)):   # mousses
        m.tour("Foliage", [(r, -.25), (r * 1.05, 0), (r * .6, .22), (.03, .3)], 8, x, y + .2, z)
    for x, y, t in ((-2.6, -2.1, .8), (2.2, -2.3, .65), (-3.5, -1.8, .5)):
        m.pierre("StoneB", (x, y, t * .3), (t, t * .8, t * .7), m.u(0, 90), .15)
    for s in (-1, 1):
        m.col((s * 3.9, .8, 2.6), (2.7, 3.4, 5.2))
    m.col((0, 2.1, 2.7), (5.2, .5, 5.4)), m.col((0, .8, 5.8), (5.4, 3.4, 1.2))
    m.point("joueur", 0, -4, 0), m.point("invite", 0, -1.4, 2.4), m.point("eau", 0, -2.4, .1)


# ================================================================================================ export
def arr(v, n=2):
    return [round(float(x), n) for x in v]


def produire(r):
    nom, f = r["nom"], os.path.join(SORTIE, r["nom"] + ".glb")
    m, tri, (mn, mx) = B.exporter(nom, r["fn"], dict(TEINTES), f, prof=0.0, humide=False)
    coul, tot = {p: m.mailles[p][3] for p in tri}, sum(tri.values())
    _, tl, _ = B.exporter(nom, r["fn"], dict(TEINTES), os.path.join(SORTIE, nom + "_LOD1.glb"), 1, max(200, int(tot * .45)), coul, 0.0, False)
    e = dict(nom=nom, type="meuble de service", service=r["service"], fichier=nom + ".glb", facade="-Y", visitable=False, triangles=dict(total=tot, **tri),
             taille=arr([mx[i] - mn[i] for i in range(3)]), emprise=dict(min=arr(mn), max=arr(mx)), couleurs_defaut={k: list(coul[k]) for k in tri},
             couleurs_moyennes={k: list(m.mailles[k][4]) for k in tri},
             teintes=dict(base={k: list(coul[k]) for k in tri}, **{h: {k: [min(255, round(c * q)) for c, q in zip(coul[k], d.get(k, (1, 1, 1)))] for k in tri} for h, d in HABITS.items()}),
             matieres={k: MAT[k][0] for k in tri}, textures={k: "RF_" + MAT[k][1] for k in tri if MAT[k][1]}, notes=r["notes"],
             collisions=[dict(centre=arr(c), taille=arr(s), rot_z=round(math.degrees(rz), 2), pente=round(math.degrees(p), 2)) for c, s, rz, p in m.collisions],
             points=m.points, lumieres=m.lumieres, lod=[dict(fichier=nom + "_LOD1.glb", triangles=sum(tl.values()), pieces=len(tl))], **r["plus"])
    alerte = "" if tot <= 3000 and mn[2] > -.05 else "  ALERTE"
    print(f"MODELE {nom:18s} {tot:5d} LOD1 {sum(tl.values()):5d} {e['taille']} bas={mn[2]:.2f} {tri} ouverts={m.ouverts}{alerte}", flush=True)
    return e


def exporter_tout():
    os.makedirs(SORTIE, exist_ok=True)
    ch = os.path.join(SORTIE, "manifeste.json")
    seuls = ARGS[ARGS.index("--only") + 1].split(",") if "--only" in ARGS else None
    for r in MODELES:
        if seuls and r["nom"] not in seuls:
            continue
        anciens = {x["nom"]: x for x in json.load(open(ch, encoding="utf-8"))["modeles"]} if os.path.exists(ch) else {}
        anciens[r["nom"]] = produire(r)
        d = dict(version=1, domaine=DOMAINE, unite="1 unité = 1 stud, Z haut, face avant (côté joueur) vers -Y (GLB : Y haut, avant vers +Z), pivot au sol au milieu du meuble.",
                 angles="degres", rotation="rot_z tourne autour de la verticale ; pente tourne ensuite autour de l'axe X local de la boîte.",
                 couleurs="Couleur vue = couleur de la pièce x couleur de sommet (COLOR_0, sRGB direct). `teintes` : base, chaud (sud, désert, braise), froid (nord, neige).",
                 pieces="Glow en Neon ; Water en Glass, transparence 0,35, sans collision.",
                 modeles=[anciens[q["nom"]] for q in MODELES if q["nom"] in anciens])
        with open(ch, "w", encoding="utf-8") as f:                 # écrit après chaque modèle : une coupure ne perd rien
            json.dump(d, f, indent=1, ensure_ascii=False)


# ================================================================================================ planche
def preparer_textures():
    """Textures d'aperçu refabriquées au besoin, hors du dépôt."""
    O.TEX_BATIMENTS = os.path.join(tempfile.gettempdir(), "rf_textures")
    os.makedirs(O.TEX_BATIMENTS, exist_ok=True)
    for t in ("bois", "tapis", "metal_martele", "pierre_lisse", "gazon", "pave"):
        if t not in O.TX.TEXTURES and not os.path.exists(os.path.join(O.TEX_BATIMENTS, t + "_hauteur.png")):
            TX2.produire(t, O.TEX_BATIMENTS)


class Vue:
    def __init__(self):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.d, self.lampes = {}, []

    def manifeste(self, dom=DOMAINE):
        if dom not in self.d:
            self.d[dom] = {e["nom"]: e for e in json.load(open(os.path.join(O.ART, "export", "carte", dom, "manifeste.json"), encoding="utf-8"))["modeles"]}
        return self.d[dom]

    def poser(self, nom, x=0, y=0, rz=0, teinte="base", lod=False, dom=DOMAINE):
        e = self.manifeste(dom)[nom]
        M = Matrix.Translation((x, y, 0)) @ Matrix.Rotation(math.radians(rz), 4, "Z")
        coul = e.get("teintes", {}).get(teinte, e["couleurs_defaut"])
        avant = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(O.ART, "export", "carte", dom, e["lod"][0]["fichier"] if lod else e["fichier"]))
        for o in [o for o in bpy.data.objects if o not in avant]:
            if o.type == "MESH":
                p = o.name.split(".")[0]
                o.data.color_attributes[0].name = "Color"
                tex = e["textures"].get(p)
                o.data.materials.clear()
                o.data.materials.append(O.matiere_blender(p, (tuple(coul[p]), e["matieres"][p], tex[3:] if tex else None), False, True))
            if not o.parent:
                o.matrix_world = M @ o.matrix_world
        self.lampes += [(M @ Vector(q["position"]), q) for q in e.get("lumieres", [])]

    def temoin(self, x, y, rz=0.0):
        """Personnage de 5 studs."""
        m = B.Modele("temoin", {"_ao": 0, "Peau": ((214, 170, 130), "Peau"), "Bleu": ((70, 110, 170), "Bleu"), "Gris": ((70, 72, 80), "Gris"),
                                "_matieres": {k: ("SmoothPlastic", None) for k in ("Peau", "Bleu", "Gris")}})
        with m.a(x, y, 0, rz):
            for s in (-1, 1):
                m.bx("Gris", s * .5 - .47, -.48, 0, .94, .96, 2), m.bx("Peau", s * 1.48 - .45, -.45, 2, .9, .9, 2)
            m.bx("Bleu", -1, -.5, 2, 2, 1, 2), m.bx("Peau", -.55, -.55, 4.02, 1.1, 1.1, 1.0)
        m.finir()
        O.poser("temoin", O.vers_meshes(m))


def seul(nom, dom=DOMAINE):
    """Vue de jeu : trois quarts, œil à 15 studs environ."""
    def f(v):
        e = v.manifeste(dom)[nom]
        v.poser(nom, dom=dom)
        mn, mx = e["emprise"]["min"], e["emprise"]["max"]
        v.temoin(mn[0] - 1.9, mn[1] - .3, 12)
        t = max(mx[2] * 1.25, (mx[0] - mn[0] + 4) * .8, 6.5)
        return (t * .85, mn[1] - t * 1.75, mx[2] * .6 + t * .42), (-.9, 0, mx[2] * .47), 47
    return f


def loin(v):
    """À 45 studs, comme sur un téléphone : complet devant, simplifié derrière."""
    for i, n in enumerate(("coffre_de_ville", "comptoir_marche", "tableau_primes", "guichet_guilde", "poste_passeur", "guerite_garde")):
        v.poser(n, (i - 2.5) * 13, 0), v.poser(n, (i - 2.5) * 13 + 2, 17, lod=True, teinte=("chaud", "froid")[i % 2])
        v.temoin((i - 2.5) * 13 + 6, -3)
    return (6, -70, 24), (0, 5, 3), 32


def forge(v):
    v.poser("foyer_forge", -5, 7), v.poser("enclume_forge", -4, -2.5, 10), v.poser("meule_aiguiser", 5, -1, -20), v.poser("bac_trempe", -11.5, 0, 25), v.poser("etabli_artisan", 8, 8, -12)
    v.temoin(-3, -6.5, 170), v.temoin(9, 2)
    return (4, -26, 15), (-1.5, 2, 3), 32


NOMS = [r["nom"] for r in MODELES]
CASES = [seul(n) for n in NOMS] + [forge, loin]


def planche():
    os.makedirs(BROUILLON, exist_ok=True)
    lw, lh, ncol = 480, 400, 5
    f = [os.path.join(BROUILLON, f"case_{i}.png") for i in range(len(CASES))]
    choix = [int(k) for k in ARGS[ARGS.index("--cases") + 1].split(",")] if "--cases" in ARGS else range(len(CASES))
    for i in choix:
        v = Vue()
        cam, cible, foc = CASES[i](v)
        O.ciel(False)
        O.sol("Terre", (120, 132, 88), 400, -.02, "terre")
        O.lampes(v.lampes, .6, 8)
        O.rendre(f[i], cam, cible, foc, (lw, lh), 14)
    if not all(os.path.exists(q) for q in f):
        return
    W, H = ncol * lw, -(-len(f) // ncol) * lh
    T = np.ones((H, W, 4), "f")
    for i, q in enumerate(f):
        im, x, y = bpy.data.images.load(q), i % ncol * lw, i // ncol * lh
        a = np.empty(lw * lh * 4, "f")
        im.pixels.foreach_get(a)
        T[H - y - lh:H - y, x:x + lw] = a.reshape(lh, lw, 4)
    s = bpy.data.images.new("planche", W, H)
    s.pixels.foreach_set(T.ravel())
    s.filepath_raw, s.file_format = os.path.join(O.APERCU, DOMAINE + ".png"), "PNG"
    s.save()
    print("PLANCHE", s.filepath_raw)


preparer_textures()
if "--planche" in ARGS:
    planche()
else:
    exporter_tout()
