"""Objets que l'on ramasse, regarde ou touche pendant l'ouverture et le prologue. Chacun fait 2 500 triangles au plus.

Usage (depuis la racine) :
    blender -b -P art/blender/carte/objets_histoire.py -- [--only eclat,poule]     exporte GLB et manifeste
    blender -b -P art/blender/carte/objets_histoire.py -- --planche [--cases 0,3]
    blender -b -P tools/blender/controle_studio.py -- objets_histoire

Façade vers -Y, origine au sol. Noms neutres : le dépôt est public et les fichiers partent chez les joueurs.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import petits_outils as P  # noqa: E402
from mathutils import Matrix, Vector, noise  # noqa: E402

O, TAU, lerp = P.O, math.tau, P.lerp
P.Modele.poutre = O.Modele.poutre                                  # le tri des doublons arrondit à 0,1 stud : trop gros pour ces objets
R = lambda d, axe: Matrix.Rotation(math.radians(d), 4, axe)  # noqa: E731

# Le coeur lumineux est plein : `controle_studio` traverse les pièces nommées Glow (flammes minces), donc il s'appelle Lueur. À l'image, il brille pareil.
_matiere = O.matiere_blender
O.matiere_blender = lambda cle, *a, **k: _matiere("Glow" if cle == "Lueur" else cle, *a, **k)

TEINTES = dict(
    # Pierre claire et bronze : les couleurs du géant de val_daube_nature. Or : celui du ciel.
    Rock=((214, 205, 184), "Rock"), RockB=((176, 164, 144), "Rock"), Bronze=((132, 112, 92), "Trim"), Trim=((92, 88, 90), "Trim"), Etain=((176, 180, 186), "Trim"),
    Or=((244, 190, 78), "Or"), OrB=((255, 216, 122), "Or"), OrC=((214, 150, 52), "Or"), Glow=((255, 206, 96), "Lueur"),
    Wood=((116, 82, 56), "Wood"), WoodB=((172, 130, 86), "Wood"), WoodC=((206, 170, 122), "Wood"), WoodD=((82, 58, 42), "Wood"),
    Terre=((112, 86, 62), "Terre"), Tapis=((124, 142, 84), "Terre"),
    Cloth=((226, 214, 188), "Cloth"), ClothB=((92, 116, 150), "Cloth"), ClothC=((172, 70, 58), "Cloth"), Corde=((190, 160, 110), "Cloth"),
    Cuir=((126, 54, 44), "Cuir"), CuirB=((58, 88, 108), "Cuir"), CuirC=((78, 104, 62), "Cuir"), CuirD=((130, 92, 60), "Cuir"),
    # Petites choses colorées, sans trame
    Papier=((244, 232, 204), "Decor"), Craie=((246, 244, 236), "Decor"), Encre=((74, 60, 58), "Decor"), Noir=((30, 26, 26), "Decor"), Ardoise=((62, 70, 78), "Decor"),
    Paille=((222, 186, 104), "Decor"), Farine=((250, 245, 232), "Decor"), Miel=((226, 146, 40), "Decor"), Eau=((134, 176, 196), "Decor"),
    Plume=((236, 226, 206), "Decor"), PlumeB=((186, 104, 58), "Decor"), PlumeC=((104, 62, 44), "Decor"), Crete=((206, 52, 44), "Decor"), Bec=((236, 176, 72), "Decor"),
    Oeuf=((246, 226, 200), "Decor"), Brin=((186, 204, 170), "Decor"), BrinB=((150, 178, 136), "Decor"), Fleur=((250, 250, 238), "Decor"), FleurB=((228, 118, 108), "Decor"),
    FleurC=((244, 200, 92), "Decor"), FleurD=((140, 128, 200), "Decor"), Feuille=((96, 136, 66), "Decor"), Carotte=((232, 126, 52), "Decor"), Oignon=((214, 168, 120), "Decor"),
    Terrine=((186, 112, 76), "Decor"), TerrineB=((226, 206, 176), "Decor"), Goutte=((96, 160, 210), "Decor"),
    _matieres=dict(Rock=("Limestone", "pierre_lisse"), Trim=("Metal", "metal_martele"), Or=("Metal", "metal_brosse"), Lueur=("Neon", None), Wood=("Wood", "bois"),
                   Terre=("Ground", "terre"), Cloth=("Fabric", "tapis"), Cuir=("Leather", "cuir"), Decor=("SmoothPlastic", None)),
    _mousse=0.0, _usure=.55, _ao=.55)
ARETES = dict(Rock=.30, Wood=.10, Terre=.18, Trim=.16)
REGISTRE = []


def modele(nom, etape, notes, grain=2.2, **plus):
    def deco(fn):
        REGISTRE.append(dict(nom=nom, teintes=CIEL if nom.startswith("fragment") else {}, fn=fn, notes=notes, prof=4.0, grain=grain, aretes=ARETES, plus=dict(etape=etape, **plus)))
        return fn
    return deco


# ================================================================================================ outils
def coque(m, cle, f, nu, nv):
    """Plaque courbe fermée ; f(u, v, w) avec w = 0 dedans, 1 dehors."""
    V = [f(i / nu, j / nv, w) for w in (0, 1) for i in range(nu + 1) for j in range(nv + 1)]
    k = (nu + 1) * (nv + 1)
    q = lambda w, i, j: w * k + i * (nv + 1) + j  # noqa: E731
    F = []
    for i in range(nu):
        for j in range(nv):
            F += [(q(1, i, j), q(1, i + 1, j), q(1, i + 1, j + 1), q(1, i, j + 1)), (q(0, i, j), q(0, i, j + 1), q(0, i + 1, j + 1), q(0, i + 1, j))]
    for i in range(nu):
        F += [(q(0, i, 0), q(0, i + 1, 0), q(1, i + 1, 0), q(1, i, 0)), (q(0, i + 1, nv), q(0, i, nv), q(1, i, nv), q(1, i + 1, nv))]
    for j in range(nv):
        F += [(q(0, 0, j + 1), q(0, 0, j), q(1, 0, j), q(1, 0, j + 1)), (q(0, nu, j), q(0, nu, j + 1), q(1, nu, j + 1), q(1, nu, j))]
    m.ajoute(cle, [tuple(p) for p in V], F)


def ruban(m, cle, pts, l, ep=.05, nor=(0, -1, 0)):
    """Trait plat et fermé le long de pts (veine, craie, pli)."""
    Q, n = [Vector(p) for p in pts], Vector(nor).normalized()
    V = []
    for i, p in enumerate(Q):
        d = (Q[min(i + 1, len(Q) - 1)] - Q[max(i - 1, 0)]).normalized()
        s = d.cross(n).normalized() * (l[i] if isinstance(l, (list, tuple)) else l) / 2
        V += [p - s - n * ep, p + s - n * ep, p + s + n * ep, p - s + n * ep]
    F = [(i * 4 + j, i * 4 + (j + 1) % 4, i * 4 + 4 + (j + 1) % 4, i * 4 + 4 + j) for i in range(len(Q) - 1) for j in range(4)]
    m.ajoute(cle, [tuple(v) for v in V], F + [(3, 2, 1, 0), tuple((len(Q) - 1) * 4 + j for j in range(4))])


def cercle(m, cle, profil, n, x=0.0, y=0.0, **k):
    """Cerclage : profil bouclé, donc creux au milieu."""
    m.tour(cle, profil + [profil[0]], n, x, y, 0, **k)


def oval(cx, cz, a, b, n=16, ang=0.0):
    c, s = math.cos(math.radians(ang)), math.sin(math.radians(ang))
    return [(cx + a * math.cos(TAU * i / n) * c - b * math.sin(TAU * i / n) * s, cz + a * math.cos(TAU * i / n) * s + b * math.sin(TAU * i / n) * c) for i in range(n)]


def boule(m, cle, x, y, z, r, k=1.0, n=8):
    m.tour(cle, [(r * .3, z - r * k), (r * .85, z - r * k * .5), (r, z), (r * .8, z + r * k * .6), (r * .25, z + r * k)], n, x, y, 0)


def disque(m, x, y, r, h=.35, cle="Terre", n=14, plat=.55):
    """Motte de terre basse, au bord irrégulier."""
    g = m.u(0, 40)
    mod = lambda a, t, hh: 1 + .32 * noise.noise(Vector((math.cos(a) * 1.4 + g, math.sin(a) * 1.4, 3)))  # noqa: E731
    m.tour(cle, [(r, -.5), (r * .96, .02), (r * .8, h * .55), (r * plat, h), (.05, h * .95)], n, x, y, 0, module=mod)


def bloc(m, cle, c, t, tri, voxel, rz=0.0, incl=(0, 0), cuts=11, carre=.42):
    V, F, N = P.fondre([P.eclat(m.rng, c, t, rz, cuts, carre, 4, incl, (.52, .86))], voxel)
    g = Vector((m.u(0, 40), 5, 2))
    V = [p + n * voxel * .8 * noise.noise(p * 1.6 + g) for p, n in zip(V, N)]
    V, F = P.alleger(V, F, tri)
    m.ajoute(cle, [tuple(v) for v in V], F)


# ================================================================================================ ouverture : ce qui tombe du ciel
CIEL = dict(Or=((250, 196, 84), "Or"), OrB=((255, 222, 132), "Or"), OrC=((226, 160, 58), "Or"), _matieres=dict(Or=("SmoothPlastic", None)))   # or mat : reste clair le soir


def cristal(m, lg, r, n=6, e=.10, pointe=(.55, .1), etages=((.30, 1.0), (.64, .74))):
    """Cristal cassé : un coeur lumineux sous des plaques d'or disjointes ; la lumière passe par les joints. Pointe basse à l'origine."""
    A = [TAU * i / n + m.u(-.22, .22) for i in range(n)]
    an = [[Vector((math.cos(a) * r * k * m.u(.74, 1.24), math.sin(a) * r * k * m.u(.62, 1.0), lg * (t + m.u(-.10, .10)))) for a in A] for t, k in etages]
    bas, haut = Vector((0, 0, 0)), Vector((pointe[0] * r, pointe[1] * r, lg))
    V = [bas] + [p for q in an for p in q] + [haut]
    k = len(an)
    F = [(0, 1 + (i + 1) % n, 1 + i) for i in range(n)]
    for s in range(k - 1):
        F += [(1 + s * n + i, 1 + s * n + (i + 1) % n, 1 + (s + 1) * n + (i + 1) % n, 1 + (s + 1) * n + i) for i in range(n)]
    F += [(1 + (k - 1) * n + i, 1 + (k - 1) * n + (i + 1) % n, len(V) - 1) for i in range(n)]
    c = sum(V, Vector()) / len(V)
    m.ajoute("Glow", [tuple(c + (v - c) * .93) for v in V], F)
    G = []
    for f in F:                                                      # un pan sur deux se fend en biais
        G += [(f[0], f[1], f[2]), (f[0], f[2], f[3])] if len(f) == 4 and m.u(0, 1) < .55 else [f]
    for f in G:
        q = [V[i] for i in f]
        o = sum(q, Vector()) / len(q)
        nor = (q[1] - q[0]).cross(q[2] - q[0]).normalized()
        d = [p.lerp(o, e) for p in q]
        s = m.u(.0, .05) * r
        W = [p + nor * s for p in d] + [p.lerp(c, .24) for p in d]
        j = len(q)
        m.ajoute(m.rng.choice(("Or", "Or", "OrB", "OrC")), [tuple(p) for p in W],
                 [tuple(range(j)), tuple(range(j, 2 * j))[::-1]] + [(i + j, (i + 1) % j + j, (i + 1) % j, i) for i in range(j)])


OUV = "ouverture"


@modele("fragment_a", OUV, "Tombe du ciel, long et droit. Origine à la pointe basse.")
def fr_a(m):
    cristal(m, 4.6, .82)


@modele("fragment_b", OUV, "Tombe du ciel, double pointe. Origine à la pointe basse.")
def fr_b(m):
    cristal(m, 3.9, .80, 6, .10, (-.8, .2))
    with m.a(.35, .1, .75, m=R(27, "Y")):
        cristal(m, 2.3, .48, 5)


@modele("fragment_c", OUV, "Tombe du ciel, trapu et cassé de biais. Origine à la pointe basse.")
def fr_c(m):
    cristal(m, 3.1, 1.05, 7, .10, (1.0, -.3), ((.34, 1.0), (.72, .66)))


@modele("fragment_petit", OUV, "Le petit, qui vient vers la main : une aiguille d'un stud et demi. Origine à la pointe basse.", 4.0)
def fr_p(m):
    cristal(m, 1.6, .27, 5, .10, (.2, .1), ((.36, 1.0), (.58, .86)))


@modele("fragment_plante", OUV, "Le même après la chute : planté de biais, terre soulevée, fentes dorées dans le sol.")
def fr_s(m):
    with m.a(.1, 0, -.75, m=R(17, "Y") @ R(-9, "X")):
        cristal(m, 4.3, .84)
    for i in range(9):                                               # couronne de mottes levées vers l'extérieur
        a = TAU * i / 9 + m.u(-.15, .15)
        d, t = m.u(1.35, 1.75), m.u(.75, 1.2)
        with m.a(math.cos(a) * d, math.sin(a) * d, .08, math.degrees(a), R(-m.u(22, 40), "Y")):
            m.pierre("Terre", (0, 0, .1), (t * .8, t * 1.25, t * .75), 0, .16)
            if i % 2:
                m.pierre("Tapis", (.02, 0, .1 + t * .40), (t * .74, t * 1.15, .2), 0, .1)
    disque(m, 0, 0, 1.5, .22)
    for i in range(5):
        a = TAU * i / 5 + .4
        pts, d = [], 1.2
        for j in range(5):
            pts.append((math.cos(a) * d, math.sin(a) * d, .04))
            d, a = d + m.u(.45, .75), a + m.u(-.22, .22)
        ruban(m, "Glow", pts, [.24, .20, .15, .09, .02], .05, (0, 0, 1))
    m.lumiere(.4, 0, 2.2, 14, 1.2, (255, 205, 110))
    m.col((.35, 0, 1.4), (1.3, 1.2, 3.4))


@modele("trace_a", OUV, "Petite étoile de lignes d'or, à plat, 1 stud. À fixer dans la paume (l'agrandir ou la réduire à la main).", 6.0)
def tr_a(m):
    for i, lg in enumerate((.62, .40, .54, .36, .48)):
        a, d, pts = TAU * i / 5 + .3, .03, []
        for j in range(4):
            pts.append((math.cos(a) * d, math.sin(a) * d, .03 + i * .004))
            d, a = d + lg / 3, a + (.34 if (i + j) % 2 else -.30)
        ruban(m, "Glow", pts, [.13, .10, .06, .012], .02, (0, 0, 1))
        if i % 2 == 0:
            x, y, _ = pts[2]
            ruban(m, "Glow", [(x, y, .03), (x + math.cos(a + .9) * .14, y + math.sin(a + .9) * .14, .03)], [.05, .01], .015, (0, 0, 1))


# ================================================================================================ morceaux du géant
def plaque_courbe(m, rayon, arc, haut, ep, nu=9, nv=6, dents=.30, evase=0.0):
    """Tesson d'armure de pierre : arc de cylindre aux bords cassés. Rend la fonction de surface."""
    g = m.u(0, 50)

    def f(u, v, w):
        v2 = v + (dents * noise.noise(Vector((u * 3.1 + g, v * .8, 1))) if 0 < u < 1 else 0) * (abs(v - .5) * 2) ** 2
        u2 = u + dents * .5 * noise.noise(Vector((v * 2.7, u + g, 8))) * (abs(u - .5) * 2) ** 2
        a = math.radians(arc) * (u2 - .5)
        r = rayon + evase * v2 + ep * (w - 1) + .07 * noise.noise(Vector((u * 4 + g, v * 4, w * 3)))
        return Vector((math.sin(a) * r, -math.cos(a) * r + rayon, haut * v2))
    coque(m, "Rock", f, nu, nv)
    return f


def sur(f, pts, k=.03):
    r = []
    for u, v in pts:
        a, b = f(u, v, 1), f(u, v, 0)
        r.append(a + (a - b).normalized() * k)
    return r


def veine(m, f, pts, l=.13):
    Q = sur(f, pts, .0)
    P.tube_irregulier(m, "Or", Q, [l * (1 - .55 * i / (len(Q) - 1)) for i in range(len(Q))], 5, .75, .1)


def bande(m, f, v, l=.34, n=9, u0=.03, u1=.97):
    """Cerclage de bronze posé sur la plaque."""
    def g(u, t, w):
        U = lerp(u0, u1, u)
        a, b = f(U, v, 1), f(U, v, 0)
        nn = (a - b).normalized()
        return a + nn * (.13 * w - .10) + Vector((0, 0, (t - .5) * l))
    coque(m, "Bronze", g, n, 1)
    for i in range(4):
        p, q = sur(f, [(lerp(u0 + .1, u1 - .1, i / 3), v)], .12)[0], sur(f, [(lerp(u0 + .1, u1 - .1, i / 3), v)], .22)[0]
        m.cyl("Bronze", tuple(p), tuple(q), .13, .09, 6)


C2 = "c0_02"


@modele("eclat_a", C2, "Tesson bombé, planté debout, cerclé de bronze, une veine d'or.")
def ec_a(m):
    with m.a(0, -.5, -.45, m=R(-14, "X") @ R(9, "Y")):
        f = plaque_courbe(m, 1.9, 98, 3.7, .48)
        bande(m, f, .70)
        veine(m, f, [(.14, .30), (.30, .38), (.42, .30), (.58, .46), (.66, .58)], .13)
        veine(m, f, [(.42, .30), (.50, .20), (.56, .10)], .09)
    disque(m, 0, .1, 1.5, .28)
    for x, y, t in ((-1.5, -.7, .7), (1.35, -.9, .5), (.4, -1.35, .42)):
        bloc(m, "Rock", (x, y, .12), (t, t * .8, t * .75), 40, .09, m.u(0, 90))
    m.col((0, .1, 1.3), (2.7, 1.3, 3.0))


@modele("eclat_b", C2, "Gros morceau d'anneau couché, bronze et pierre, tranche cassée où l'or affleure.")
def ec_b(m):
    with m.a(.1, .35, .72, 24, R(90, "Y") @ R(38, "Z")):
        with m.a(0, -1.1, -1.35):
            f = plaque_courbe(m, 1.25, 215, 2.7, .42, 13, 5, .22)
            bande(m, f, .17, .36, 13), bande(m, f, .84, .30, 13)
            veine(m, f, [(.30, .34), (.40, .46), (.47, .40), (.58, .56), (.70, .60)], .14)
    disque(m, 0, .1, 1.9, .24)
    bloc(m, "Rock", (1.9, -.6, .15), (.9, .7, .6), 50, .1, 30)
    bloc(m, "RockB", (-1.7, -1.0, .1), (.55, .5, .4), 36, .08, 10)
    m.col((0, 0, .7), (2.6, 2.2, 1.7), 24)


@modele("eclat_c", C2, "Éclats serrés : un bloc fendu par l'or, une lame de bronze tordue, trois débris.")
def ec_c(m):
    bloc(m, "Rock", (-.42, 0, .62), (1.5, 1.7, 2.1), 170, .1, 12, (0, -10), 10)
    bloc(m, "Rock", (.78, .1, .45), (1.15, 1.5, 1.6), 140, .1, -8, (4, 13), 10)
    P.tube_irregulier(m, "Or", [(.20, -.85, .0), (.24, -.72, .55), (.20, -.40, 1.05), (.28, .15, 1.22), (.24, .75, .7)], [.16, .20, .22, .18, .10], 6, .9, .2)
    ruban(m, "Bronze", [(1.2, -.95, -.1), (1.45, -.85, .6), (1.9, -.7, 1.1), (2.5, -.65, 1.2)], [.5, .52, .5, .34], .07, (-.7, -.2, .6))
    for x, y, t in ((-1.5, -.8, .6), (-.3, -1.35, .45), (1.0, -1.45, .38)):
        bloc(m, "RockB", (x, y, .1), (t, t * .8, t * .8), 40, .08, m.u(0, 90))
    disque(m, .1, 0, 1.6, .2)
    m.col((.1, 0, .7), (2.5, 1.6, 1.8))


# ================================================================================================ c0_01 : four, poulailler
def bardeaux(m, x0, x1, bas, haut, rangs, larg=.8, ep=.13, cles=("Wood", "WoodB", "WoodD")):
    """Pan de petits bardeaux entre deux lignes (y, z), du bas vers le haut."""
    a, b = Vector((0, *bas)), Vector((0, *haut))
    d = (b - a) / rangs
    n = Vector((0, -d.z, d.y)).normalized()
    if n.z < 0:
        n = -n
    for i in range(rangs):
        x, k = x0 - (i % 2) * larg * .5, 0
        while x < x1 - .05:
            p, q = max(x, x0), min(x + larg * m.u(.9, 1.05), x1)
            if q - p > .12:
                o = a + d * (i - .12) + n * (.10 + m.u(0, .05))
                e = a + d * (i + 1.02) + n * .02
                m.hexa(m.rng.choice(cles), [(p + .02, *(o - n * ep)[1:]), (q - .02, *(o - n * ep)[1:]), (q - .02, *(e - n * ep)[1:]), (p + .02, *(e - n * ep)[1:])],
                       [(p + .02, *o[1:]), (q - .02, *o[1:]), (q - .02, *e[1:]), (p + .02, *e[1:])])
            x += larg


@modele("gravats_a", "c0_01", "Tas tombé devant une porte : poutre, planches, pierres, bardeaux. Se retire d'un bloc.")
def gr_a(m):
    disque(m, 0, 0, 3.0, .55, plat=.5)
    for x, y, z, a, b, c, r in ((-1.5, .2, .7, 1.8, 1.5, 1.2, 15), (.3, .5, .85, 1.7, 1.4, 1.3, -20), (1.7, .1, .6, 1.5, 1.4, 1.1, 40), (-.5, -.9, .5, 1.3, 1.1, .95, 60), (1.0, -1.1, .4, 1.0, .95, .8, 5),
                                (-.4, .45, 1.75, 1.3, 1.1, .9, 30), (.9, .3, 1.7, 1.0, .9, .75, -35), (-2.5, -.6, .3, .9, .8, .65, 20), (2.7, -.7, .25, .75, .7, .55, 70)):
        bloc(m, m.rng.choice(("Rock", "RockB")), (x, y, z), (a, b, c), 60, .13, r, (m.u(-12, 12), m.u(-12, 12)), 6, .4)
    m.poutre("WoodD", (-3.1, -1.5, .25), (2.3, .7, 2.9), .62, .55, g=.04, n=3)
    m.poutre("Wood", (3.0, -1.0, .2), (-.6, .7, 2.6), .48, .42, g=.04, n=2)
    for a, b, w in (((-2.6, -1.9, .15), (-.2, -.9, 1.5), .75), ((.4, -2.2, .1), (1.9, -.4, 1.5), .7), ((2.2, -1.9, .1), (3.3, .6, .75), .65)):
        m.poutre("WoodB", a, b, w, .14, g=.05, n=2)
    for i in range(11):
        with m.a(m.u(-2.6, 2.6), m.u(-2.3, -1.1), m.u(.18, .5), m.u(0, 180), R(m.u(-25, 25), "X")):
            m.bx(m.rng.choice(("Wood", "WoodB")), -.4, -.5, -.06, .8, 1.0, .12, .03)
    m.col((0, 0, 1.0), (5.2, 2.6, 2.4))
    m.point("saisir", 0, -2.8, 0)


@modele("poulailler_a", "c0_01", "Petit poulailler sur pieds, bardeaux, rampe à tasseaux, pondoir à paille. Porte ouverte (trou sombre).")
def po_a(m):
    X, Y, z0, z1 = 2.3, 1.6, 1.5, 4.0
    for x in (-X, X):
        for y in (-Y, Y):
            m.poutre("WoodD", (x, y, -.6), (x, y, z1 + .1), .34)
    m.bx("Wood", -X, -Y, z0 - .1, 2 * X, 2 * Y, .22)
    for s in (-1, 1):                                                # murs de planches, long côté
        for i in range(8):
            a, l = -X + .1 + i * (2 * X - .2) / 8, (2 * X - .2) / 8 - .03
            if s < 0 and 2 <= i <= 3:                                # porte des poules
                m.bx("WoodB", a, s * Y - .06, z0 + 1.65, l, .13, z1 - z0 - 1.65, .012)
                continue
            m.bx("WoodB" if i % 3 else "WoodC", a, s * Y - .06, z0 + .1, l, .13, z1 - z0 - .1, .012)
        m.plaque("Wood", [(-Y, z1), (Y, z1), (0, z1 + 1.55)], .16, Matrix.Translation((s * X, 0, 0)) @ R(90, "Z"))
        for i in range(5):
            m.bx("WoodB" if (i + s) % 3 else "WoodC", s * X - .065, -Y + .1 + i * .6, z0 + .1, .13, .57, z1 - z0 - .1, .012)
    m.bx("Noir", -X + .2, -Y + .12, z0 + .12, 2 * X - .4, .08, 1.9)
    for x in (-1.17, .05):
        m.bx("Wood", x - .09, -Y - .13, z0 + .1, .18, .12, 1.65)
    m.bx("Wood", -1.3, -Y - .14, z0 + 1.68, 1.5, .13, .2)
    for s in (-1, 1):
        bardeaux(m, -X - .45, X + .45, (s * (Y + .55), z1 - .32), (0, z1 + 1.72), 4, .86)
    m.poutre("WoodD", (-X - .55, 0, z1 + 1.8), (X + .55, 0, z1 + 1.8), .34, .26)
    m.poutre("Wood", (-.56, -Y - .05, z0 + .05), (-.56, -Y - 2.4, .02), 1.0, .12)     # rampe
    for i in range(6):
        t = (i + .6) / 6.4
        m.bc("WoodD", -.56, lerp(-Y - .05, -Y - 2.4, t), lerp(z0 + .16, .12, t), 1.0, .13, .12)
    m.bx("Wood", X + .06, -1.1, z0 + .1, 1.05, 2.2, 1.05, .02)       # pondoir
    m.poutre("WoodD", (X + .05, 0, z0 + 1.5), (X + 1.35, 0, z0 + 1.12), 2.5, .12)
    for i in range(16):
        a, b = m.u(-1.9, 1.6), m.u(-Y - .6, -Y - .05)
        m.poutre("Paille", (a, b, .05), (a + m.u(-.5, .5), b - m.u(.2, .7), .07), .07, .05)
    for i in range(7):
        x = -1.0 + i * .14
        m.poutre("Paille", (x, -Y + .1, z0 + .22), (x + m.u(-.15, .15), -Y - .3, z0 + m.u(.05, .2)), .07, .05)
    m.col((0, 0, 2.6), (4.9, 3.4, 5.0)), m.col((X + .6, 0, 2.1), (1.2, 2.3, 1.3))
    m.point("rampe", -.56, -Y - 2.8, 0), m.point("poule", 1.2, -3.2, 0)


def poule(m, c1, c2, tete=(0, -.62, 1.28), assise=False):
    """Poule de ferme : corps en goutte, queue levée, crête rouge ; regarde vers -Y."""
    h = -.28 if assise else 0.0
    corps = [(0, -.52, .80 + h), (0, -.42, .74 + h), (0, -.12, .70 + h), (0, .22, .76 + h), (0, .50, .95 + h), (0, .70, 1.16 + h)]
    P.tube_irregulier(m, c1, corps, [.12, .34, .44, .38, .22, .07], 9, 1.0, .04)
    t = Vector(tete) + Vector((0, 0, h))
    P.tube_irregulier(m, c1, [(0, -.34, .78 + h), tuple(Vector((0, -.42, .84 + h)).lerp(t, .55)), tuple(t)], [.28, .155, .15], 7, 1.0, .03)
    d = (t - Vector((0, -.40, .84 + h))).normalized()
    f = Vector((0, -1, -.25)) if d.z > 0 else Vector((0, -.45, -1))
    f.normalize()
    m.cyl("Bec", tuple(t + f * .10), tuple(t + f * .32), .075, .01, 4)
    ha = f.cross(Vector((1, 0, 0)))
    ha = ha if ha.dot(d) > 0 else -ha
    for i, (a, b) in enumerate(((.10, .12), (0, .16), (-.10, .11))):
        q = t + f * a + ha * .11
        ruban(m, "Crete", [tuple(q - ha * .03), tuple(q + ha * b)], [.15, .05], .03, (1, 0, 0))
    ruban(m, "Crete", [tuple(t + f * .12 - ha * .06), tuple(t + f * .13 - ha * .24)], [.07, .11], .035, (1, 0, 0))
    for s in (-1, 1):
        boule(m, "Noir", *(t + f * .05 + ha * .03 + Vector((s * .135, 0, 0))), .035, 1, 5)
        # aile : trois plumes qui se recouvrent
        for i in range(3):
            y, z = -.20 + i * .16, .84 + h - i * .05
            coque(m, c2 if i % 2 == 0 else c1, lambda u, v, w, s=s, i=i, y=y, z=z: Vector((s * (.41 + .05 * w - .05 * abs(u - .3) - .10 * (v - .5) ** 2 + i * .012 - .16 * max(0, u - .6)),
                                                                                             y + u * .52, z + (v - .5) * (.42 * (1 - u * .72)) + u * .10)), 3, 2)
    for i in range(5):                                              # queue en éventail
        a = (i - 2) * .30
        p = Vector((0, .52, .98 + h))
        q = p + Vector((math.sin(a) * .34, .30 + .10 * math.cos(a), .55 * math.cos(a) + .04))
        ruban(m, c2, [tuple(p), tuple(p.lerp(q, .6)), tuple(q)], [.12, .22, .07], .025, (math.cos(a), 0, -math.sin(a)))
    if not assise:
        for s in (-1, 1):
            m.cyl("Bec", (s * .16, -.02, .45), (s * .17, -.02, .02), .045, .04, 4)
            for a in (-35, 0, 35, 180):
                r = math.radians(a)
                m.poutre("Bec", (s * .17, -.02, .035), (s * .17 + math.sin(r) * .22, -.02 - math.cos(r) * (.22 if a < 90 else .12), .03), .05, .045)


@modele("poule_a", "c0_01", "Poule rousse debout.", 4.0)
def pl_a(m):
    poule(m, "PlumeB", "PlumeC")


@modele("poule_b", "c0_01", "Poule claire qui picore.", 4.0)
def pl_b(m):
    poule(m, "Plume", "PlumeB", (0, -.80, .42))
    for i in range(7):
        boule(m, "Paille", m.u(-.3, .3), m.u(-1.4, -1.0), .04, .045, .8, 5)


@modele("poule_c", "c0_01", "La septième : elle couve dans son nid de paille, deux oeufs devant.", 4.0)
def pl_c(m):
    with m.a(0, .1, .12):
        poule(m, "PlumeC", "PlumeB", assise=True)
    for i in range(44):
        a, r = m.u(0, TAU), m.u(.62, .98)
        z = .10 + .30 * (1 - abs(r - .8) * 4)
        b = a + m.rng.choice((-1, 1)) * m.u(.5, .8)
        m.poutre("Paille", (r * math.cos(a), r * math.sin(a), max(.05, z + m.u(-.08, .08))), (r * math.cos(b) * 1.08, r * math.sin(b) * 1.08, max(.05, z + m.u(-.1, .1))), .10, .07)
    m.tour("Paille", [(.98, 0), (.95, .16), (.70, .30), (.05, .20)], 12)
    for x, y in ((-.22, -.72), (.16, -.78)):
        m.tour("Oeuf", [(.05, .22), (.14, .28), (.165, .38), (.12, .49), (.04, .54)], 9, x, y, 0)


@modele("planche_a", "c0_01", "Large planche cassée, posée sur une pierre : on la soulève (origine au sol, côté bas en -X).")
def pc_a(m):
    bloc(m, "RockB", (1.55, .1, .45), (1.2, 1.3, 1.35), 90, .1, 20)
    with m.a(0, 0, .80, m=R(-15.5, "Y")):
        for j, (y, l0, l1) in enumerate(((-.78, -2.7, 2.65), (0, -2.75, 2.35), (.78, -2.6, 2.75))):
            m.plaque("WoodB" if j != 1 else "WoodC", [(l0, -.36), (l1 - .3, -.36), (l1 + .15, -.12), (l1 - .2, .02), (l1 + .3, .2), (l1 - .15, .36), (l0 + .05, .36)], .17,
                     Matrix.Translation((0, y, .1)) @ R(90, "X"))
        for x in (-1.9, 1.3):
            m.bc("WoodD", x, 0, .27, .42, 2.36, .17, 0, .015)
            for y in (-.78, 0, .78):
                m.cyl("Trim", (x, y, .34), (x, y, .40), .07, .06, 5)
    m.col((1.3, 0, .6), (2.4, 2.4, 1.3))
    m.point("saisir", 2.6, 0, 0)


# ================================================================================================ c0_03 : herbe pâle, panier
def brin(m, cle, x, y, a, lg, penche, l=.10):
    d = Vector((math.cos(a), math.sin(a), 0))
    s = Vector((-d.y, d.x, 0))
    V = []
    for t, w in ((0, 1), (.5, .85)):
        o = Vector((x, y, 0)) + d * penche * t * t * lg + Vector((0, 0, lg * t * (1 - .18 * t * penche)))
        V += [o + s * l * w * .5, o - s * l * w * .5, o + d * l * w * .45]
    V.append(Vector((x, y, 0)) + d * penche * lg + Vector((0, 0, lg * (1 - .30 * penche))))
    m.ajoute(cle, [tuple(v) for v in V], [(0, 2, 1), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5), (3, 4, 6), (4, 5, 6), (5, 3, 6)])
    return V[-1]


def touffe(m, n, r, haut, fleurs):
    for i in range(n):
        q, a = r * math.sqrt(m.u(0, 1)), m.u(0, TAU)
        brin(m, "Brin" if m.u(0, 1) < .68 else "BrinB", math.cos(a) * q, math.sin(a) * q, a + m.u(-.7, .7), haut * m.u(.55, 1.05) * (1 - .30 * q / r), m.u(.12, .30) + .38 * q / r, m.u(.10, .15))
    for i in range(fleurs):                                          # épis blancs, visibles de loin
        a = TAU * i / fleurs + m.u(-.3, .3)
        q = r * m.u(.1, .5)
        b = brin(m, "BrinB", math.cos(a) * q, math.sin(a) * q, a, haut * m.u(1.15, 1.5), .18, .07)
        for k in range(5):
            z = b.z - .02 - k * .13
            m.tour("Fleur", [(.02, z - .05), (.105 - .012 * abs(k - 2), z + .02), (.02, z + .12)], 5, b.x - math.cos(a) * k * .02 + (.03 if k % 2 else -.03), b.y, 0)
    disque(m, 0, 0, r * 1.15, .10, n=10)


@modele("touffe_pale_a", "c0_03", "Grosse touffe d'herbe pâle à épis blancs, à cueillir.", 2.6)
def to_a(m):
    touffe(m, 64, .62, 1.75, 7)


@modele("touffe_pale_b", "c0_03", "Touffe d'herbe pâle plus basse, deux pieds.", 2.6)
def to_b(m):
    touffe(m, 40, .50, 1.45, 5)
    with m.a(1.05, .35, 0):
        touffe(m, 28, .38, 1.15, 3)


@modele("panier_a", "c0_03", "Panier d'osier plein : carottes, oignons, botte d'herbe pâle.", 3.0)
def pa_a(m):
    n = 14
    for i in range(5):
        z, r = .12 + i * .20, .70 + .24 * math.sin(i / 4 * 1.4)
        m.tour("Corde" if i % 2 else "CuirD", [(r - .08, z - .10), (r + .06, z - .07), (r + .06, z + .07), (r - .08, z + .10), (r - .08, z - .10)], n)
    m.tour("Paille", [(.66, .0), (.70, .10), (.05, .10)], n)
    m.tour("Encre", [(.86, .72), (.05, .78)], n)
    m.tour("Paille", [(.84, 1.0), (.99, .94), (1.03, 1.03), (.99, 1.12), (.86, 1.10), (.84, 1.0)], n)
    m.anneau("Corde", (0, 0, .98), .92, .075, 10, 5, "X", 0, math.pi)
    for i, (x, y, a) in enumerate(((-.42, -.38, 200), (-.12, -.55, 235), (.24, -.50, 270))):
        d = Vector((math.cos(math.radians(a)), math.sin(math.radians(a)), .28)).normalized()
        o = Vector((x * .5, y * .3, 1.22))
        m.cyl("Carotte", tuple(o), tuple(o + d * 1.05), .17, .03, 7)
        for k in range(4):
            q = -d + Vector((m.u(-.4, .4), m.u(-.4, .4), m.u(.2, .7)))
            m.poutre("Feuille", tuple(o - d * .02), tuple(o + q.normalized() * .52), .07, .04, fin=.4)
    for x, y in ((.55, .10), (.42, .50), (.62, -.25)):
        boule(m, "Oignon", x, y, 1.14, .23, .85, 8)
        m.cyl("Oignon", (x, y, 1.28), (x + .03, y, 1.46), .06, .02, 5)
    with m.a(-.35, .42, .95, m=R(-24, "Y")):
        for i in range(18):
            a = m.u(0, TAU)
            brin(m, "Brin" if i % 3 else "BrinB", math.cos(a) * .12, math.sin(a) * .12, a, m.u(.75, 1.15), m.u(.2, .45), .10)
        m.anneau("ClothC", (0, 0, .30), .20, .045, 8, 4)


# ================================================================================================ c0_04 : le chantier d'un toit
@modele("echelle_a", "c0_04", "Échelle de 14 studs, à appuyer : le haut penche vers +Y.")
def eh_a(m):
    a, b = Vector((0, 0, -.1)), Vector((0, 3.7, 13.6))
    for s in (-1, 1):
        q = [a.lerp(b, t) + Vector((s * lerp(1.05, .80, t), .10 * math.sin(t * 3.1), 0)) for t in (0, .33, .66, 1)]
        P.tube_irregulier(m, "Wood", q, [.19, .18, .165, .15], 6, 1.0, .06, s)
    for i in range(11):
        t = (i + .8) / 11.6
        p, w = a.lerp(b, t) + Vector((0, .10 * math.sin(t * 3.1), 0)), lerp(1.05, .80, t) + .18
        m.cyl("WoodC" if i != 6 else "WoodB", (-w, p.y, p.z), (w, p.y, p.z + (.10 if i == 6 else m.u(-.03, .03))), .10, .10, 6)
        if i in (0, 5, 10):
            for s in (-1, 1):
                m.anneau("Corde", (s * (w - .18), p.y, p.z), .215, .05, 7, 4, "Y")
    m.col_rampe((0, -.15, 0), (0, 3.55, 13.6), 2.2, .3)


@modele("tas_bardeaux_a", "c0_04", "De quoi réparer un toit : planches, paquets de bardeaux ficelés, baril de clous, marteau.")
def tb_a(m):
    for y in (-.1, 1.7):
        m.poutre("WoodD", (-2.2, y, .16), (2.6, y, .16) if y > 1 else (2.6, y, .16), .32)
    for k in range(3):
        for i in range(4 - (k == 2)):
            y = -.35 + i * .62
            m.poutre("WoodC" if (i + k) % 2 else "WoodB", (-3.0 + m.u(-.35, .25), y, .42 + k * .21), (3.0 + m.u(-.3, .4), y + m.u(-.05, .05), .42 + k * .21), .56, .18)
    for x, y, r, h in ((-1.55, -1.75, 8, 5), (.05, -1.65, -12, 4)):  # paquets
        with m.a(x, y, 0, r):
            for i in range(h):
                for j in (0, 1):
                    m.bx(m.rng.choice(("Wood", "WoodB", "WoodD")), -.62 + j * .63, -.62 + m.u(-.05, .05), i * .19, .59, 1.3, .16, .02)
            z = h * .19
            for c in (((-.68, 0, .02), (-.68, 0, z + .03)), ((-.68, 0, z + .02), (.68, 0, z + .02)), ((.68, 0, z + .03), (.68, 0, .02))):
                m.poutre("Corde", *c, .12, .09)
            boule(m, "Corde", 0, 0, z + .08, .11, .8, 6)
    m.tour("WoodB", [(.46, 0), (.58, .30), (.60, .55), (.55, .85), (.50, 1.05), (.44, 1.05), (.44, .85), (.05, .85)], 12, 1.85, -1.7, 0)
    for z, r in ((.20, .585), (.80, .59)):
        cercle(m, "Trim", [(r - .06, z - .07), (r + .02, z - .06), (r + .02, z + .06), (r - .06, z + .07)], 12, 1.85, -1.7)
    for i in range(12):
        a, q = m.u(0, TAU), m.u(0, .30)
        p = Vector((1.85 + math.cos(a) * q, -1.7 + math.sin(a) * q, .84))
        e = p + Vector((m.u(-.12, .12), m.u(-.12, .12), m.u(.22, .38)))
        m.cyl("Etain", tuple(p), tuple(e), .025, .025, 4), m.cyl("Etain", tuple(e), tuple(e + (e - p).normalized() * .035), .065, .065, 5)
    with m.a(.5, .55, 1.03, 28):                                     # marteau
        m.cyl("WoodC", (-.95, 0, .10), (.55, 0, .13), .075, .085, 6)
        m.bc("Trim", .62, .08, .16, .30, .62, .30)
        m.poutre("Trim", (.62, -.2, .18), (.62, -.55, .10), .28, .16, fin=.5)
    m.col((0, .55, .5), (6.2, 2.6, 1.0)), m.col((-.7, -1.7, .45), (3.0, 1.5, .95)), m.col((1.85, -1.7, .5), (1.2, 1.2, 1.05))


# ================================================================================================ c0_05 et c0_07 : ardoise, gamelle
@modele("ardoise_a", "c0_05", "Ardoise des prix sur chevalet : un sac dessiné et le nombre 12 à la craie.")
def ar_a(m):
    with m.a(0, 0, 0, m=Matrix.Translation((0, -.75, 0)) @ R(-11, "X")):
        for s in (-1, 1):
            m.poutre("Wood", (s * 1.72, .05, -.15), (s * 1.55, .05, 5.9), .30, .26, g=.015)
        m.bx("Ardoise", -1.5, -.10, 1.55, 3.0, .16, 3.8)
        for a, b in (((-1.75, -.02, 1.45), (1.75, -.02, 1.45)), ((-1.7, -.02, 5.42), (1.7, -.02, 5.42))):
            m.poutre("WoodB", a, b, .30, .30)
        m.bx("WoodB", -1.4, -.42, 1.52, 2.8, .30, .12)
        for x, a in ((-.7, 6), (.3, -10)):
            m.poutre("Craie", (x, -.30, 1.70), (x + .34, -.30 + a * .004, 1.70), .10)
        m.bx("Cloth", .82, -.40, 1.64, .46, .26, .20, .03)
        y = -.105
        sac = [(-.52, 3.72), (-.70, 3.95), (-.72, 4.40), (-.42, 4.72), (-.24, 4.80), (-.36, 5.05), (.36, 5.05), (.24, 4.80), (.42, 4.72), (.72, 4.40), (.70, 3.95), (.52, 3.72), (-.52, 3.72)]
        ruban(m, "Craie", [(a, y, b) for a, b in sac], .085, .015)
        ruban(m, "Craie", [(-.26, y - .004, 4.80), (.26, y - .004, 4.80)], .07, .015)
        ruban(m, "Craie", [(-.82, y, 3.02), (-.50, y, 3.34), (-.50, y, 2.02)], .15, .015)
        ruban(m, "Craie", [(-.80, y - .004, 2.02), (-.20, y - .004, 2.02)], .13, .015)
        ruban(m, "Craie", [(.12, y, 3.00), (.24, y, 3.26), (.50, y, 3.34), (.76, y, 3.22), (.82, y, 2.94), (.66, y, 2.62), (.12, y, 2.04), (.90, y, 2.04)], .15, .015)
        ruban(m, "Craie", [(-1.05, y, 3.55), (1.05, y, 3.56)], .05, .012)
    m.poutre("Wood", (0, .35, 5.5), (0, 1.75, -.15), .28, .24)
    m.poutre("Corde", (0, -.35, 1.4), (0, 1.35, 1.3), .08)
    m.col((0, -.2, 2.9), (3.6, 1.2, 5.8), 0)


@modele("gamelle_a", "c0_07", "Très grande écuelle bien propre, un reste de farine et de miel, pot de miel et cuiller.", 2.6)
def ga_a(m):
    g = m.u(0, 40)
    mod = lambda a, t, h: 1 + .035 * noise.noise(Vector((math.cos(a) * 1.5 + g, math.sin(a) * 1.5, h)))  # noqa: E731
    m.tour("WoodB", [(.75, 0), (.86, .12), (1.35, .42), (1.62, .80), (1.66, .98), (1.52, 1.0), (1.42, .82), (1.10, .46), (.05, .30)], 20, module=mod)
    cercle(m, "WoodD", [(1.44, .60), (1.555, .58), (1.665, .72), (1.55, .78)], 20)
    def dedans(r):
        return float(P.np.interp(r, (0, 1.10, 1.42, 1.52), (.30, .46, .82, 1.0)))

    def trainee(cle, pts, l, ep=.03):                                # suit le creux du bois
        ruban(m, cle, [(r * math.cos(a), r * math.sin(a), dedans(r) + ep * .6) for a, r in pts], l, ep, (0, 0, 1))
    trainee("Farine", [(.2, .15), (.5, .55), (.75, .85), (1.0, 1.08), (1.3, 1.16), (1.7, 1.10), (2.0, .96)], [.10, .42, .58, .50, .56, .34, .08])
    trainee("Farine", [(3.2, .30), (3.5, .62), (3.8, .80), (4.2, .78)], [.10, .34, .28, .06])
    trainee("Miel", [(2.5, 1.45), (2.55, 1.25), (2.66, 1.05), (2.9, .72), (3.6, .42), (5.0, .36)], [.10, .16, .15, .20, .24, .08], .045)
    trainee("Miel", [(2.25, 1.42), (2.30, 1.22), (2.36, 1.10)], [.09, .12, .15], .045)
    for i in range(16):
        a, q = m.u(0, TAU), m.u(.4, 1.25)
        with m.a(q * math.cos(a), q * math.sin(a), dedans(q) + .02, m.u(0, 90)):
            m.bx("Farine", -.03, -.03, -.03, .07, .07, .06)
    with m.a(2.15, -.35, 0):
        m.tour("Terrine", [(.38, 0), (.56, .28), (.58, .66), (.42, .98), (.48, 1.12), (.38, 1.12), (.34, .95)], 14)
        cercle(m, "TerrineB", [(.50, .50), (.62, .56), (.62, .74), (.48, .80)], 14)
        m.tour("Miel", [(.36, .96), (.05, .99)], 12)
        ruban(m, "Miel", [(-.26, -.38, 1.13), (-.31, -.46, 1.02), (-.36, -.53, .75), (-.36, -.53, .52)], [.14, .17, .14, .16], .05, (-.55, -.83, .1))
        m.cyl("WoodC", (.02, .05, .85), (.34, .34, 1.75), .05, .06, 6)
        for k in range(3):
            q = Vector((.02, .05, .85)).lerp(Vector((.34, .34, 1.75)), .16 + k * .11)
            boule(m, "WoodB", *q, .13, .4, 7)
    m.col((0, 0, .5), (3.0, 3.0, 1.0))


# ================================================================================================ c0_08 : les livres
def livre(m, cle, emb, t=(1.7, 2.3, .52), coins="Bronze"):
    """Livre fermé, à plat, tranche de pages vers +X, dos rond en -X. L'emblème se lit de dessus."""
    lx, ly, h = t
    for z in (.0, h - .09):
        m.biseau(cle, (0, 0, z + .045), (lx, ly, .09), .03)
    k = 5
    coque(m, cle, lambda u, v, w: Vector((-lx / 2 + .06 - (h / 2 - .02 + .06 * w) * .55 * math.sin(math.pi * u), (v - .5) * ly, h / 2 - (h / 2 - .02 + .035 * w) * math.cos(math.pi * u))), k, 1)
    m.bx("Papier", -lx / 2 + .06, -ly / 2 + .09, .085, lx - .15, ly - .18, h - .17)
    for i in range(3):
        z = .13 + i * (h - .26) / 2
        m.bx("Encre", lx / 2 - .093, -ly / 2 + .10, z - .008, .008, ly - .20, .016)
    for i in range(3):                                              # nerfs
        y = (i - 1) * ly * .30
        coque(m, cle, lambda u, v, w: Vector((-lx / 2 + .06 - (h / 2 + .02 + .06 * w) * .60 * math.sin(math.pi * u), y + (v - .5) * .12, h / 2 - (h / 2 - .02 + .055 * w) * math.cos(math.pi * u))), k, 1)
    if coins:
        for x, y in ((1, 1), (1, -1)):
            m.plaque(coins, [(x * lx / 2 + x * .015, y * ly / 2 + y * .015), (x * lx / 2 + x * .015, y * (ly / 2 - .42)), (x * (lx / 2 - .42), y * ly / 2 + y * .015)][::x * y], .06,
                     Matrix.Translation((0, 0, h + .005)) @ R(-90, "X") @ Matrix.Scale(-1, 4, (0, 0, 1)))
    with m.a(.08, 0, h):
        emb(m)


def aplat(m, cle, poly, z=0.0, ep=.06):
    """Silhouette posée à plat ; poly en (x, y)."""
    m.plaque(cle, [(x, -y) for x, y in poly], ep, Matrix.Translation((0, 0, z)) @ R(90, "X") @ R(0, "Y"))


@modele("livre_a", "c0_08", "Livre rouge à coins de bronze, flamme en relief. Première famille.", 4.0)
def li_a(m):
    def emb(m):
        m.anneau("Bronze", (0, 0, .015), .58, .045, 16, 4)
        aplat(m, "Bronze", [(0, -.42), (.24, -.30), (.32, -.06), (.22, .12), (.18, .0), (.10, .26), (-.04, .46), (-.08, .18), (-.20, .02), (-.30, -.06), (-.24, -.30)], .02)
        aplat(m, "Glow", [(0, -.38), (.17, -.27), (.21, -.06), (.13, -.02), (.04, .28), (-.06, .02), (-.18, -.10), (-.15, -.28)], .05)
    livre(m, "Cuir", emb)


@modele("livre_b", "c0_08", "Livre de poche bleu, fermé par une sangle, route en relief. Deuxième famille.", 4.0)
def li_b(m):
    def emb(m):
        ruban(m, "Etain", [(-.30, -.72, .02), (-.10, -.44, .02), (-.26, -.12, .02), (.06, .18, .02), (-.04, .46, .02), (.08, .72, .02)], [.20, .17, .14, .11, .08, .05], .035, (0, 0, 1))
        for x, y in ((.22, -.45), (-.42, .30)):
            aplat(m, "Etain", oval(x, y, .10, .10, 8), .02)
    livre(m, "CuirB", emb, (1.45, 1.95, .46), None)
    for a, b in (((.46, 0, -.0), (.46, 0, .0)),):
        m.bx("CuirD", .42, -1.0, .455, .20, 2.0, .05), m.bx("CuirD", .42, -1.02, 0, .20, .05, .50), m.bx("CuirD", .42, .97, 0, .20, .05, .50)
        m.bx("Bronze", .36, -.62, .49, .32, .26, .06)


@modele("livre_c", "c0_08", "Livre vert un peu gondolé, feuille en relief et brins séchés entre les pages. Troisième famille.", 4.0)
def li_c(m):
    def emb(m):
        aplat(m, "Bronze", [(0, -.52), (.20, -.30), (.32, -.02), (.26, .26), (0, .58), (-.26, .26), (-.32, -.02), (-.20, -.30)], .02, .05)
        ruban(m, "CuirC", [(0, -.52, .05), (0, .48, .05)], .05, .02, (0, 0, 1))
        for y in (-.22, .02, .24):
            for s in (-1, 1):
                ruban(m, "CuirC", [(0, y, .05), (s * .20, y + .14, .05)], .035, .02, (0, 0, 1))
    livre(m, "CuirC", emb, (1.65, 2.2, .50), "CuirD")
    for i in range(5):
        y = -.7 + i * .3
        m.poutre("Brin" if i % 2 else "BrinB", (.55, y, .25), (1.05 + m.u(0, .22), y + m.u(-.12, .12), .30), .07, .035, fin=.4)


@modele("livret_a", "c0_08", "Livret usé, ouvert : il reste le talon d'une page arrachée ; neuf ronds, un seul rempli.", 4.0)
def lv_a(m):
    for s in (-1, 1):
        m.poutre("CuirD", (0, 0, .06), (s * 1.18, 0, .10), 1.72, .07)
        coque(m, "Papier", lambda u, v, w, s=s: Vector((s * (.02 + u * 1.08), (v - .5) * 1.56, .09 + .05 * u + w * (.05 + .13 * math.sin(math.pi * min(1, u * 1.25 + .12)) * (1 - .4 * u)))), 6, 1)
    h = lambda x: .165 + .05 * abs(x) / 1.1 + .13 * math.sin(math.pi * min(1, abs(x) / 1.08 * 1.25 + .12)) * (1 - .4 * abs(x) / 1.08) - .02  # noqa: E731
    for i in range(9):
        x, y = .28 + (i % 3) * .31, .48 - (i // 3) * .46
        ruban(m, "Encre", [(x + .115 * math.cos(TAU * k / 9), y + .115 * math.sin(TAU * k / 9), h(x + .115 * math.cos(TAU * k / 9)) + .012) for k in range(10)], .036, .016, (0, 0, 1))
        if i == 0:
            aplat(m, "Goutte", [(x + a * .8, y + b * .8) for a, b in ((0, .13), (.07, .01), (.075, -.05), (.03, -.10), (-.03, -.10), (-.075, -.05), (-.07, .01))], h(x) + .02, .05)
    for i in range(5):
        y = .50 - i * .24
        ruban(m, "Encre", [(-.96, y, h(.96) + .01), (-.62, y, h(.62)), (-.30 - m.u(0, .2), y, h(.4))], .035, .012, (0, 0, 1))
    dents = [.10, .19, .13, .22, .15, .11, .20, .12, .17]
    coque(m, "TerrineB", lambda u, v, w: Vector((-.01 + u * dents[round(v * 8)], (v - .5) * 1.5, .25 + .03 * w + u * .13)), 1, 8)
    m.poutre("ClothC", (0, .70, .27), (.10, -1.12, .04), .09, .025, n=2)


# ================================================================================================ c0_09 : la chambre
@modele("montant_a", "c0_09", "Montant de bois à plaquer au mur : huit entailles de plus en plus hautes. Dos en +Y.", 3.0)
def mo_a(m):
    H = [1.62, 2.02, 2.38, 2.72, 3.05, 3.36, 3.68, 3.98]
    bord = [(.42, -.1)]
    for z in H:
        bord += [(.42, z - .075), (.27, z), (.42, z + .075)]
    m.plaque("Wood", bord + [(.42, 6.6), (-.42, 6.6), (-.42, -.1)], .38, Matrix.Translation((0, 0, 0)))
    for i, z in enumerate(H):
        ruban(m, "WoodC", [(.30, -.192, z), (-.10 - .05 * (i % 2), -.192, z + .015)], [.075, .03], .012)
        for k in range(i + 1):                                       # l'âge, en petits traits
            x = -.18 - (k % 4) * .055
            ruban(m, "WoodC", [(x, -.192, z + (.0 if k < 4 else .09)), (x, -.192, z + (.065 if k < 4 else .155))], .024, .010)
    m.bx("WoodD", -.55, -.26, -.1, 1.1, .5, .5)
    m.bx("WoodD", -.52, -.25, 6.45, 1.04, .48, .28)


@modele("cuvette_a", "c0_09", "Petite table de toilette : cuvette d'eau, broc, serviette.", 2.6)
def cu_a(m):
    for x in (-1, 1):
        for y in (-1, 1):
            m.poutre("Wood", (x * 1.15, y * .72, 0), (x * 1.05, y * .66, 2.6), .20, fin=1.15)
    for i in range(3):
        m.bx("WoodB" if i != 1 else "WoodC", -1.4, -.98 + i * .66, 2.6, 2.8, .63, .15, .012)
    m.bx("Wood", -1.05, -.60, .75, 2.1, 1.2, .12)
    for y in (-.70, .70):
        m.poutre("Wood", (-1.1, y, 2.42), (1.1, y, 2.42), .10, .28)
    m.tour("TerrineB", [(.36, 2.75), (.42, 2.82), (.80, 3.05), (.98, 3.30), (1.04, 3.34), (.96, 3.38), (.86, 3.22), (.70, 3.02), (.05, 2.86)], 18, -.28, -.05, 0)
    cercle(m, "ClothB", [(.90, 3.22), (.965, 3.235), (1.035, 3.30), (.96, 3.30)], 18, -.28, -.05)
    m.tour("Eau", [(.86, 3.20), (.84, 3.23), (.05, 3.235)], 16, -.28, -.05, 0)
    with m.a(1.02, .42, 2.75):
        m.tour("TerrineB", [(.22, 0), (.36, .24), (.34, .52), (.18, .80), (.25, 1.0), (.17, 1.0), (.13, .80)], 12)
        m.anneau("TerrineB", (.33, 0, .58), .21, .045, 8, 4, "Y", -1.4, 1.5)
        cercle(m, "ClothB", [(.32, .36), (.375, .40), (.32, .46)], 12)
    ruban(m, "Cloth", [(1.44, -.45, 2.76), (1.47, -.45, 2.70), (1.50, -.45, 2.3), (1.47, -.45, 1.55)], [.62, .62, .60, .64], .035, (1, 0, 0))
    ruban(m, "ClothB", [(1.52, -.45, 1.86), (1.515, -.45, 1.74)], [.615, .625], .032, (1, 0, 0))
    m.poutre("Cloth", (.95, -.45, 2.78), (1.45, -.45, 2.78), .62, .06)
    m.col((0, 0, 1.4), (2.8, 2.0, 2.8))


@modele("jouet_a", "c0_09", "Petit cheval de bois à roulettes, cassé puis recousu d'étain.", 4.0)
def jo_a(m):
    m.biseau("Wood", (0, 0, .26), (1.6, .56, .12), .03)
    for x in (-.55, .55):
        m.cyl("WoodD", (x, -.40, .17), (x, .40, .17), .04, .04, 5)
        for s in (-1, 1):
            m.cyl("ClothC", (x, s * .32, .17), (x, s * .42, .17), .17, .17, 10)
            m.cyl("WoodC", (x, s * .42, .17), (x, s * .44, .17), .06, .06, 6)
    corps = [(-.62, 1.0), (-.52, 1.20), (.02, 1.13), (.28, 1.24), (.46, 1.62), (.52, 1.80), (.60, 1.74), (.98, 1.44), (.98, 1.28), (.86, 1.22), (.66, 1.34), (.58, 1.02), (.50, .82), (.52, .30), (.30, .30),
             (.24, .70), (-.26, .70), (-.34, .30), (-.56, .30), (-.58, .72)]
    m.plaque("WoodB", corps, .36)
    for s in (-1, 1):
        m.plaque("WoodC", [(-.44, .92), (-.36, 1.10), (.10, 1.05), (.34, 1.12), (.44, .98), (.34, .80), (-.34, .78)], .05, Matrix.Translation((0, s * .20, 0)))
        boule(m, "Noir", .66, s * .185, 1.56, .045, 1, 6)
        ruban(m, "Etain", [(-.06, s * .235, 1.13), (-.01, s * .235, 1.02), (-.10, s * .235, .92), (-.02, s * .235, .80), (-.08, s * .235, .70)], .085, .022)
        for z, d in ((1.05, .02), (.93, -.08), (.79, -.02)):
            ruban(m, "Etain", [(d - .12, s * .24, z - .02), (d + .12, s * .24, z + .02)], .055, .028)
    for i in range(5):
        t = i / 4
        m.bc("PlumeC", lerp(.18, .50, t), 0, lerp(1.26, 1.80, t), .17, .12, .20)
    m.poutre("Corde", (-.60, 0, 1.08), (-.92, 0, .66), .12, .12, fin=.5)


@modele("latte_a", "c0_09", "Latte soulevée sur un trou sombre du plancher. Poser à même le plancher, `jouet_a` sur le point `jouet`.")
def la_a(m):
    m.bx("Noir", -1.45, -.42, 0, 2.9, .84, .035)
    for s in (-1, 1):
        m.bx("Wood", -1.55, s * .50 - .08, 0, 3.1, .16, .07, .01), m.bx("Wood", s * 1.52 - .07, -.5, 0, .14, 1.0, .07, .01)
    with m.a(-.35, .95, .10, 11, R(-19, "X")):
        m.plaque("WoodB", [(-1.55, -.40), (1.30, -.40), (1.52, -.20), (1.36, 0), (1.55, .22), (1.40, .40), (-1.52, .40)], .13, R(90, "X") @ Matrix.Translation((0, -.07, 0)))
        for x in (-1.25, 1.05):
            m.cyl("Trim", (x, .15, .13), (x, .15, .20), .06, .05, 5)
    for x, y in ((-1.7, -.72), (1.78, -.35), (1.62, .82)):
        m.cyl("Trim", (x, y, .04), (x + .22, y + .08, .05), .03, .015, 4)
    m.point("jouet", .1, 0, .04)


# ================================================================================================ c0_10 : le grand tableau et ses fleurs
@modele("grand_tableau_a", "c0_10", "Immense portrait encadré sur deux mâts, 58 studs de haut, face vers -Y.", 1.0)
def gt_a(m):
    L, z0, z1 = 17.0, 9.0, 55.0
    for s in (-1, 1):
        m.poutre("Wood", (s * 13, 1.6, -3), (s * 13, 1.6, 56), 1.8, 1.6)
        m.poutre("Wood", (s * 13, 2.0, 36), (s * 13, 17, -3), 1.4, 1.3)
        m.poutre("Wood", (s * 13, 1.8, 16), (s * 13, 9.6, 16), 1.0, .9)
        m.biseau("Rock", (s * 13, 1.2, 1.0), (6.5, 6.0, 5.0), .5), m.biseau("RockB", (s * 13, 1.2, 4.0), (4.6, 4.4, 1.6), .4)
        m.biseau("Rock", (s * 13, 16.6, .2), (4.5, 4.5, 3.4), .4)
    for z in (14, 50):
        m.poutre("Wood", (-14.5, .9, z), (14.5, .9, z), 1.2, 1.2)
    m.bx("Fond", -L, -.2, z0, 2 * L, .5, z1 - z0)
    for e, k, d, cle in ((.0, 1.9, 1.0, "Bois_dore"), (1.0, .7, 1.45, "Dore"), (-.9, .5, 1.25, "Dore")):     # cadre à trois moulures
        a, b, c, dd = -L - e, L + e, z0 - e, z1 + e
        for x in (a, b):
            m.bx(cle, x - k / 2, -d, c - k / 2, k, d + .4, dd - c + k)
        for z in (c, dd):
            m.bx(cle, a + k / 2, -d, z - k / 2, b - a - k, d + .4, k)
    for x in (-1, 1):
        for z in (z0, z1):
            aa = R(0, "X")
            m.plaque("Dore", oval(x * L, z, 2.1, 2.1, 8), .7, Matrix.Translation((0, -1.35, 0)) @ aa)
    m.plaque("Dore", [(-4.5, z1 + .4), (-3.4, z1 + 2.2), (-1.4, z1 + 2.6), (0, z1 + 4.4), (1.4, z1 + 2.6), (3.4, z1 + 2.2), (4.5, z1 + .4)], 1.4, Matrix.Translation((0, -.6, 0)))

    def c(cle, poly, y, ep=.12):
        m.plaque(cle, poly, ep, Matrix.Translation((0, -.2 - y, 0)))
    X = 0.0
    c("Fond_clair", oval(X, 35, 14.2, 17.0, 20), .04), c("Fond_centre", oval(X, 36, 11.4, 13.6, 18), .12)
    # vêtement
    c("Robe_ombre", [(-16.7, 9.6), (16.7, 9.6), (16.7, 17.5), (12.6, 21.4), (6.2, 24.4), (-6.2, 24.4), (-12.6, 21.4), (-16.7, 17.5)], .20)
    c("Robe", [(-14.9, 9.6), (13.6, 9.6), (14.4, 16.8), (11.6, 20.2), (5.6, 23.4), (-5.6, 23.4), (-12.2, 20.4), (-15.6, 16.6)], .28)
    c("Peau_ombre", [(-4.0, 21.0), (4.0, 21.0), (4.2, 29), (-4.2, 29)], .30)
    for s in (-1, 1):
        c("Robe_ombre", [(s * a, b) for a, b in ((9.2, 9.6), (10.2, 9.6), (9.4, 15), (7.6, 19.6), (8.0, 14.6))][::s], .36)
        c("Etole", [(s * a, b) for a, b in ((2.0, 9.6), (6.0, 9.6), (6.4, 17), (5.4, 24.2), (2.8, 24.6), (.4, 19.4), (1.6, 16.4))][::s], .40)
        c("Dore", [(s * a, b) for a, b in ((2.0, 9.6), (2.6, 9.6), (2.3, 16.2), (1.2, 19.3), (3.3, 24.5), (2.8, 24.6), (.4, 19.4), (1.6, 16.4))][::s], .48)
    # cheveux, visage
    c("Cheveux_ombre", [(-7.7, 27.6), (-6.6, 26.0), (6.6, 26.0), (7.7, 27.6), (9.0, 33.6), (8.8, 40.6), (7.0, 45.4), (3.4, 48.2), (-2.2, 48.6), (-6.6, 46.0), (-8.9, 41.0), (-9.1, 33.8)], .40)
    for s in (-1, 1):
        c("Peau_ombre", oval(s * 7.6, 35.2, 1.25, 2.3, 10, -s * 8), .50)
    c("Peau", [(-7.0, 40.5), (-7.25, 36.2), (-6.7, 31.4), (-5.2, 27.6), (-2.9, 25.2), (0, 24.4), (2.9, 25.2), (5.2, 27.6), (6.7, 31.4), (7.25, 36.2), (7.0, 40.5), (5.2, 44.2), (0, 45.6), (-5.2, 44.2)], .56)
    c("Peau_ombre", [(4.0, 26.4), (5.2, 27.6), (6.7, 31.4), (7.25, 36.2), (7.0, 40.5), (6.0, 42.6), (6.2, 36.6), (5.6, 31.6)], .63)
    c("Peau_claire", [(-5.6, 31.6), (-3.2, 30.4), (-2.3, 32.0), (-3.4, 33.6), (-5.6, 33.4)], .64)
    c("Peau_claire", [(-3.6, 41.0), (0, 41.6), (2.6, 41.0), (2.2, 43.0), (-1.0, 43.6), (-3.6, 42.8)], .64)
    # barbe courte
    c("Cheveux", [(-6.95, 33.6), (-6.5, 30.2), (-5.2, 26.8), (-2.9, 24.2), (0, 22.9), (2.9, 24.2), (5.2, 26.8), (6.5, 30.2), (6.95, 33.6), (5.9, 31.4), (4.3, 29.6), (2.8, 30.9), (0, 31.1), (-2.8, 30.9), (-4.3, 29.6), (-5.9, 31.4)], .70)
    c("Cheveux_ombre", [(-1.5, 25.9), (0, 26.4), (1.5, 25.9), (.9, 24.2), (0, 23.6), (-.9, 24.2)], .78)
    c("Levre", [(-2.7, 28.9), (-1.0, 28.2), (0, 28.0), (1.0, 28.2), (2.7, 28.9), (1.2, 27.4), (0, 27.0), (-1.2, 27.4)], .80)
    c("Trait", [(-3.0, 29.15), (-1.0, 28.45), (0, 28.3), (1.0, 28.45), (3.0, 29.15), (1.0, 28.1), (0, 27.95), (-1.0, 28.1)], .88)
    # mèches
    c("Cheveux", [(-9.0, 35.6), (-8.5, 41.4), (-6.0, 45.8), (-1.8, 48.2), (3.0, 47.6), (6.4, 45.2), (8.5, 40.8), (8.7, 35.4), (7.3, 37.0), (6.7, 41.0), (4.0, 43.9), (.6, 44.6), (-1.6, 43.2), (-4.6, 43.4), (-6.7, 40.6), (-7.3, 37.0)], .74)
    for pts in ([(-6.9, 42.2, 0), (-4.4, 45.4, 0), (-.8, 46.6, 0)], [(1.2, 45.6, 0), (4.6, 44.8, 0), (7.2, 41.4, 0)], [(-8.2, 37, 0), (-7.7, 41, 0), (-5.6, 44.2, 0)]):
        ruban(m, "Cheveux_ombre", [(a, -1.06, b) for a, b, _ in pts], [.5, .42, .12], .05)
    # nez, yeux doux : paupières qui tombent, petits plis de sourire
    c("Peau_ombre", [(-.1, 38.2), (.9, 37.8), (1.25, 34.0), (1.9, 32.4), (1.2, 31.6), (-1.2, 31.6), (-1.6, 32.2), (-.4, 32.3), (.5, 33.0)], .70)
    c("Peau_claire", [(-.6, 38.0), (.2, 38.0), (.5, 33.4), (.1, 32.7), (-.7, 33.0)], .78)
    for s in (-1, 1):
        x = s * 3.55
        c("Peau_ombre", oval(x, 36.0, 2.35, 1.65, 12, -s * 6), .66)
        c("Blanc", [(x + s * a, b) for a, b in ((-1.75, 35.35), (-.8, 36.25), (.4, 36.4), (1.75, 35.35), (.7, 34.85), (-.7, 34.85))][::s], .74)
        c("Iris", oval(x - s * .05, 35.62, .72, .74, 10), .80)
        c("Trait", oval(x - s * .05, 35.62, .34, .36, 8), .86), c("Blanc", oval(x - .28, 35.92, .17, .17, 6), .92)
        c("Peau", [(x + s * a, b) for a, b in ((-1.9, 35.5), (-.9, 36.95), (.5, 37.1), (2.05, 35.35), (.5, 36.12), (-.8, 36.0))][::s], .94)
        ruban(m, "Trait", [(x + s * a, -1.2, b) for a, b in ((-1.8, 35.35), (-.8, 36.05), (.5, 36.15), (2.1, 35.15))], [.12, .24, .24, .10], .04)
        ruban(m, "Cheveux", [(x + s * a, -1.0, b) for a, b in ((-2.0, 38.6), (-.6, 39.15), (.9, 38.75), (2.5, 37.4))], [.62, .85, .75, .25], .06)
        for k in range(2):
            ruban(m, "Peau_ombre", [(x + s * 2.35, -.92, 35.3 - k * .5), (x + s * 3.1, -.92, 35.5 - k * .95)], [.14, .05], .04)
        ruban(m, "Peau_ombre", [(s * 2.0, -.92, 31.9), (s * 3.3, -.92, 30.6), (s * 3.9, -.92, 29.4)], [.12, .22, .08], .04)
    c("Dore", oval(0, 17.6, 1.9, 1.9, 12), .56), c("Fond_centre", oval(0, 17.6, 1.2, 1.2, 10), .64)
    m.col((0, 1.4, 27), (36, 3, 60))
    for s in (-1, 1):
        m.col((s * 13, 8.5, 2), (5, 19, 6))
    m.point("regarder", 0, -16, 0), m.point("fleurs", 0, -5, 0)


REGISTRE[-1]["teintes"] = dict(
    Fond=((44, 62, 104), "Toile"), Fond_clair=((74, 100, 146), "Toile"), Fond_centre=((112, 142, 180), "Toile"), Robe=((240, 236, 224), "Toile"), Robe_ombre=((196, 194, 196), "Toile"),
    Etole=((150, 44, 48), "Toile"), Peau=((222, 178, 142), "Toile"), Peau_ombre=((184, 134, 104), "Toile"), Peau_claire=((240, 204, 170), "Toile"), Cheveux=((222, 220, 214), "Toile"),
    Cheveux_ombre=((160, 160, 164), "Toile"), Levre=((190, 122, 104), "Toile"), Trait=((70, 48, 42), "Toile"), Blanc=((250, 248, 240), "Toile"), Iris=((96, 116, 96), "Toile"),
    Dore=((232, 186, 92), "Or"), Bois_dore=((176, 128, 58), "Or"), _usure=.25, _ao=.25, _matieres=dict(Toile=("SmoothPlastic", None)))


@modele("fleurs_mot_a", "c0_10", "Au pied du tableau : trois bouquets, deux bougies, un mot plié debout.", 2.6)
def fl_a(m):
    def bouquet(x, y, rz, c1, c2, n, r=.62, h=1.7):
        with m.a(x, y, 0, rz):
            m.tour("Papier", [(.16, 0), (.30, .55), (.66, 1.25), (.58, 1.22), (.05, .8)], 9, module=lambda a, t, hh: 1 + .12 * math.sin(a * 4.5))
            m.anneau("ClothC", (0, 0, .42), .27, .05, 8, 4)
            for i in range(n):
                a, q = i * 2.4, r * math.sqrt((i + .4) / n)
                p = Vector((math.cos(a) * q, math.sin(a) * q, h - q * .55 + m.u(-.08, .08)))
                m.cyl("Feuille", (p.x * .4, p.y * .4, 1.0), tuple(p), .025, .025, 3)
                rr = m.u(.17, .23)
                d = Vector((p.x, p.y, 1.0)).normalized()
                s = d.orthogonal().normalized()
                t = d.cross(s)
                V = [tuple(p + d * .05), tuple(p - d * .07)]
                for k in range(8):
                    ang, e = TAU * k / 8, rr if k % 2 == 0 else rr * .55
                    V.append(tuple(p + (s * math.cos(ang) + t * math.sin(ang)) * e + d * .05))
                m.ajoute(c1 if i % 3 else c2, V, [f for k in range(8) for f in ((0, 2 + k, 2 + (k + 1) % 8), (1, 2 + (k + 1) % 8, 2 + k))])
                boule(m, "FleurC" if c1 != "FleurC" else "Miel", *(p + d * .07), .06, .8, 4)
            for i in range(6):
                a = TAU * i / 6 + .3
                m.poutre("Feuille", (math.cos(a) * .3, math.sin(a) * .3, 1.1), (math.cos(a) * .85, math.sin(a) * .85, 1.32), .20, .04, fin=.2)
    bouquet(-1.55, .15, 10, "Fleur", "FleurB", 8), bouquet(0.0, .55, 70, "FleurD", "Fleur", 7), bouquet(1.55, .1, 130, "FleurC", "FleurB", 7)
    for x, y, h in ((-.72, -.62, .62), (2.35, -.55, .45)):
        m.tour("Terrine", [(.26, 0), (.32, .08), (.24, .12), (.05, .10)], 9, x, y, 0)
        m.tour("Papier", [(.14, .08), (.145, .1 + h), (.05, .13 + h)], 8, x, y, 0)
        m.tour("Glow", [(.012, .14 + h), (.065, .24 + h), (.035, .36 + h), (.008, .48 + h)], 6, x, y, 0)
    m.lumiere(-.7, -.9, 1.1, 10, .8)
    with m.a(.55, -.95, 0, 8):                                       # le mot, plié en deux
        for s in (-1, 1):
            m.hexa("Papier", [(-.52, s * .30, 0), (.52, s * .30, 0), (.52, s * .30 + .035, 0), (-.52, s * .30 + .035, 0)], [(-.52, -.0175, .84), (.52, -.0175, .84), (.52, .0175, .84), (-.52, .0175, .84)])
        for i, l in enumerate((.66, .78, .44)):
            z = .60 - i * .16
            y = -.30 * (1 - z / .84) - .02
            ruban(m, "Encre", [(-.38, y, z), (-.38 + l * .5, y, z + .02), (-.38 + l, y, z)], .05, .012, (0, -.94, .34))
    for i in range(6):
        with m.a(m.u(-2.2, 2.4), m.u(-1.4, -.7), .03, m.u(0, 180)):
            m.bx("FleurB" if i % 2 else "Fleur", -.09, -.06, -.02, .18, .12, .035)


# ================================================================================================ planche
def scene(poses, cam=(0, -14, 6), cible=(0, 0, 1.2), focale=34, herbe=(116, 132, 82), temoins=((4.6, 1.2),), soir=False, plus=None, lum=()):
    def f(v):
        O.ciel(soir)
        O.sol("Terre", herbe, tex="terre")
        for p in poses:
            v.poser(p[0], *p[1:4], *(p[4:6] if len(p) > 4 else ()), soir=soir, **(p[6] if len(p) > 6 else {}))
        for t in temoins:
            v.temoin(*t)
        if lum:
            O.lampes([(p, dict(intensite=i, portee=12, couleur=(255, 200, 110))) for p, i in lum])
        if plus:
            plus(v)
        return cam, cible, focale
    return f


VILLAGE = dict(domaine="val_daube_village")
CASES = [
    scene([("fragment_a", -4.2, 0, 1.4, 20), ("fragment_b", -1.9, .4, 1.0, 0), ("fragment_c", .5, 0, 1.8, 0), ("fragment_petit", 2.1, -1.2, 2.6, 0), ("trace_a", 2.1, -2.0, 1.0, 0, 1.6, dict(m=R(65, "X")))],
          (0, -15, 4), (0, 0, 2.6), 36, temoins=((5.0, .6),), soir=True, lum=(((-1, -4, 4), 1.0),)),
    scene([("fragment_plante", 0, 0, 0, 0), ("etal_renverse", -9, 6, 0, 30, 1, VILLAGE)], (1.5, -15, 6), (0, 0, 1.4), 34, soir=True, temoins=((4.2, 1.2),), lum=(((.4, -1.2, 2.6), .9),)),
    scene([("eclat_a", -4.4, 0, 0, 8), ("eclat_b", 0, 0, 0, 0), ("eclat_c", 4.4, 0, 0, 0)], (0, -14, 6), (.6, 0, 1.0), 34, temoins=((7.4, 1.5),)),
    scene([("gravats_a", -4.4, -1, 0, 0), ("poulailler_a", 4.2, 1.8, 0, -8), ("poule_a", 6.6, -3.0, 0, -40), ("poule_b", 1.6, -3.3, 0, 30), ("poule_c", 7.6, -1.6, 0, 20), ("planche_a", -1.0, -4.6, 0, 12, .8)],
          (1, -19, 7.5), (1.2, 0, 1.6), 34, temoins=((9.6, 1.8),)),
    scene([("poule_a", -1.9, 0, 0, 35), ("poule_b", 0, -.3, 0, 60), ("poule_c", 1.9, 0, 0, 25)], (0, -6.0, 2.6), (0, 0, .7), 36, temoins=((3.6, 1.8),)),
    scene([("touffe_pale_a", -4.0, 0, 0, 0), ("touffe_pale_b", -1.3, 0, 0, 0), ("panier_a", 1.7, -.4, 0, 10), ("foyer_marmite", 5.0, 2.2, 0, 0, 1.4, dict(domaine="meubles_villes"))], (0, -11, 4.2), (.5, 0, 1.3), 34, temoins=((9.0, 2.0),)),
    scene([("echelle_a", -4.6, .5, 0, 0), ("tas_bardeaux_a", 1.0, 0, 0, -6)], (0, -26, 9), (.5, 0, 6.2), 34, temoins=((6.2, 1.2),)),
    scene([("ardoise_a", -2.9, 0, 0, 8), ("gamelle_a", 2.0, -.5, 0, 0)], (0, -11, 6.6), (.3, 0, 1.9), 30, temoins=((5.8, 1.0),)),
    scene([("livre_a", -3.1, 0, 0, 12), ("livre_b", -1.0, -.1, 0, -8), ("livre_c", 1.0, 0, 0, 8), ("livret_a", 3.3, -.1, 0, -6)], (0, -6.6, 6.0), (.1, 0, .1), 32, herbe=(124, 92, 64), temoins=()),
    scene([("montant_a", -4.0, 1, 0, 0), ("cuvette_a", -1.7, .5, 0, 12), ("latte_a", 1.9, -.8, 0, 0), ("jouet_a", 4.2, -1.9, 0, -25)], (0, -11, 6.4), (.4, 0, 1.7), 31, herbe=(124, 92, 64), temoins=((5.8, 2.4),)),
    scene([("grand_tableau_a", 0, 0, 0, 0), ("fleurs_mot_a", 0, -5, 0, 0)], (16, -76, 9), (0, 0, 29), 30, temoins=((-6, -9), (6, -12))),
    scene([("fleurs_mot_a", 0, 0, 0, 0), ("jouet_a", -4.2, .2, 0, -20)], (.2, -7.8, 3.2), (-.5, 0, .8), 34, temoins=((4.2, 1.0),)),
]

if "--planche" in P.ARGS:
    P.planche("objets_histoire", CASES, 3, (560, 380), 10)
else:
    P.produire("objets_histoire", REGISTRE, TEINTES, dict(
        petit=True, unite="1 unité = 1 stud, Z haut, façade vers -Y (GLB : Y haut, façade vers +Z). z = 0 au niveau du sol ; le pied descend un peu dessous.",
        angles="degres", rotation="rot_z tourne autour de la verticale.",
        couleurs="Couleur vue = couleurs_defaut de la pièce x couleur de sommet (COLOR_0, sRGB direct).",
        pose="Pièce `Lueur` en Neon. `collisions` vide = CanCollide faux. Ne plus afficher au-delà de 200 studs, sauf grand_tableau_a."))
