"""Ouvrages modulaires : ponts en dos d'âne de Croquevase, brise-vent de Selvent, escaliers et soutènements de Mareval.

Usage (depuis la racine) :
    sh tools/blender/file4.sh art/blender/carte/ouvrages.py -- [--only a,b]          exporte GLB, LOD1 et manifeste
    sh tools/blender/file4.sh art/blender/carte/ouvrages.py -- --planche [--cases 0,3]
    sh tools/blender/file4.sh tools/blender/controle_studio.py -- ouvrages

S'appuie sur brechemoulin_outils.py (lu, jamais modifié). Les vues relisent les GLB exportés.
"""
import json
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
import numpy as np  # noqa: E402
import brechemoulin_outils as B  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

O = B.O
DOMAINE = B.DOMAINE = O.DOMAINE = "ouvrages"
SORTIE = B.SORTIE = O.SORTIE = os.path.join(O.ART, "export", "carte", DOMAINE)
BROUILLON = B.BROUILLON = O.BROUILLON = "/tmp/claude-0/s/466780341681/scratchpad/ouvrages"
O.MOUSSE, O.HUMIDE = (168, 168, 142), (186, 184, 164)          # craie un peu verdie au pied
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
lerp, TAU = B.lerp, math.tau
PENTE_VOLEE = math.atan(.5)

TEINTES = dict(
    Planche=((172, 136, 94), "Planches"), Rondin=((112, 82, 58), "Bois"), Corde=((204, 176, 124), "Corde"),
    Feutre=((226, 212, 182), "Feutre"), Piece=((190, 164, 132), "Feutre"), Couture=((120, 92, 70), "Feutre"), Bande=((201, 139, 74), "Bande"),
    Craie=((232, 224, 204), "Pierre"), CraieB=((220, 211, 190), "Pierre"), CraieC=((238, 232, 216), "Pierre"), Nez=((252, 248, 236), "Pierre"),
    Coiffe=((244, 236, 214), "Couvertine"), Ombre=((70, 64, 56), "Ombre"), Galet=((168, 160, 146), "Galets"),
    _matieres=dict(Planches=("WoodPlanks", "parquet"), Bois=("Wood", "bois"), Corde=("Fabric", None), Feutre=("Fabric", None), Bande=("Fabric", None),
                   Pierre=("Limestone", "pierre_lisse"), Couvertine=("Limestone", "pierre_lisse"), Ombre=("Slate", None), Galets=("Limestone", "pierre_lisse")),
    _mousse=0.0, _usure=.8, _ao=.55)

MODELES = []


def modele(nom, type_, notes, prof=3.0, **plus):
    def deco(fn):
        MODELES.append(dict(nom=nom, fn=fn, type=type_, notes=notes, prof=prof, plus=plus))
        return fn
    return deco


def rondin(m, a, b, r, n=10, cle="Rondin", fin=.9):
    """Rondin : fût et deux bouts chanfreinés, fermé."""
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    s = d.orthogonal().normalized()
    q = d.cross(s)
    n = 6 if m.lod else n
    c = min(r * .35, (b - a).length * .2)
    R = ((a, r * .68), (a + d * c, r), (b - d * c, r * fin), (b, r * fin * .68))
    P = [tuple(o + (s * math.cos(TAU * i / n) + q * math.sin(TAU * i / n)) * k) for o, k in R for i in range(n)]
    F = [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(3) for i in range(n)]
    m.ajoute(cle, P, F + [tuple(range(n))[::-1], tuple(range(3 * n, 4 * n))])


# ================================================================================================ ponts de Croquevase
PONTS = dict(pont_dos_d_ane_29=(29.0, 3.2, 7.0), pont_dos_d_ane_34=(33.5, 3.8, 8.0), pont_dos_d_ane_41=(40.6, 4.6, 8.0))


def pont(m, L, h, W):
    def z(x):
        t = x / L + .5
        return h * 4 * t * (1 - t)

    def pente(x):
        return math.atan(-8 * h * x / (L * L))
    n = round(L / 1.1) if not m.lod else round(L / 2.7)
    pas = L / n
    for i in range(n):
        x = -L / 2 + pas * (i + .5)
        with m.a(x, m.u(-.06, .06), z(x) - .25 + (i % 2) * .03, m.u(-1, 1), Matrix.Rotation(-pente(x), 4, "Y")):
            lg = pas + .12 if m.lod else pas + .14
            m.biseau("Planche", (0, 0, 0), (lg, W + m.u(-.12, .12), .5), .07)
    X = [lerp(-L / 2, L / 2, i / 8) for i in range(9)]
    for a, b in zip(X, X[1:]):                               # longerons et collisions, huit segments
        for s in (-1, 1):
            m.poutre("Rondin", (a - .12, s * (W / 2 - .9), z(a) - .95), (b + .12, s * (W / 2 - .9), z(b) - .95), .8, 1.0)
        m.col_rampe((a, 0, z(a)), (b, 0, z(b)), W, 1.0)
        for s in (-1, 1):
            m.col_rampe((a, s * (W / 2 + .3), z(a) + 3.2), (b, s * (W / 2 + .3), z(b) + 3.2), .4, 3.2)
    k = max(2, round((L - 1.2) / 6))
    XP = [lerp(-L / 2 + .6, L / 2 - .6, i / k) for i in range(k + 1)]
    for i, x in enumerate(XP):
        bout = i in (0, k)
        m.poutre("Rondin", (x, -W / 2 - .65, z(x) - .72), (x, W / 2 + .65, z(x) - .72), .55, .5)
        for s in (-1, 1):
            y = s * (W / 2 + .3)
            haut = z(x) + (3.6 if bout else 3.2)
            rondin(m, (x, y, z(x) - 1.3), (x, y, haut), .42 if bout else .27, 8, fin=.92)
            if not m.lod:
                m.tour("Planche", [(.05, 0), (.5 if bout else .34, .08), (.3 if bout else .22, .34), (.04, .5)], 6, x, y, haut - .05)
                m.anneau("Corde", (x, y, haut - .4 - (.2 if bout else 0)), .42 if bout else .29, .1, 7, 3)
    for a, b in zip(XP, XP[1:]):
        for s in (-1, 1):
            y = s * (W / 2 + .3)
            K = 3 if m.lod else 6
            P = [(lerp(a, b, j / K), y, lerp(z(a), z(b), j / K) + 2.75 - .4 * 4 * (j / K) * (1 - j / K)) for j in range(K + 1)]
            m.tube("Corde", P, .11, 4)
    bas = -m.prof + .2
    for x in (-L * .2, L * .2):                              # deux paires de pieux
        for s in (-1, 1):
            y = s * (W / 2 - .7)
            rondin(m, (x + m.u(-.15, .15), s * (W / 2 - .2), bas), (x, y, z(x) - 1.3), .55, 10)
            m.col((x, y, (z(x) - 1.4 + bas) / 2), (1.1, 1.1, z(x) - 1.4 - bas))
            if not m.lod:
                m.anneau("Corde", (x, lerp(s * (W / 2 - .2), y, .86), z(x) - 2.5), .56, .13, 9, 3)
        m.poutre("Rondin", (x, -W / 2 - .5, z(x) - 1.7), (x, W / 2 + .5, z(x) - 1.7), .6, .6)
        m.poutre("Rondin", (x + .45, -W / 2 + .4, -3.6), (x + .45, W / 2 - .7, z(x) - 2.0), .35, .35)
        m.poutre("Rondin", (x - .45, W / 2 - .4, -3.6), (x - .45, -W / 2 + .7, z(x) - 2.0), .35, .35)
    for s in (-1, 1):                                        # seuils sur la berge
        rondin(m, (s * (L / 2 + .25), -W / 2 - .7, -.55), (s * (L / 2 + .25), W / 2 + .7, -.55), .5, 10)
        m.col((s * (L / 2 + .25), 0, -.6), (.9, W + 1.2, 1.1))
    m.point("entree_ouest", -L / 2, 0, 0), m.point("entree_est", L / 2, 0, 0), m.point("sommet", 0, 0, h)


for _nom, (_L, _h, _W) in PONTS.items():
    modele(_nom, "pont", f"Pont en dos d'âne en bois, portée {_L}, flèche {_h}, tablier {_W:g}. Axe le long de X, origine au milieu, z = 0 au niveau des deux berges.",
           prof=10.0, longueur=_L, fleche=_h, largeur=_W, axe="X")(lambda m, a=(_L, _h, _W): pont(m, *a))


# ================================================================================================ brise-vent de Selvent
R, LEAN, ENTRAXE = 45.0, math.tan(math.radians(6)), 6.0
BOUTS = dict(brise_vent_gauche=(3, True, False), brise_vent_milieu=(4, False, False), brise_vent_droit=(3, False, True))


def arc(phi, z, dr=0.0):
    """Point du brise-vent : phi le long de l'arc (radians), concave vers -Y, penché de 6° vers le centre."""
    r = R - z * LEAN + dr
    return Vector((r * math.sin(phi), -R + r * math.cos(phi), z))


def brise_vent(m, k, hauban_g, hauban_d):
    d = ENTRAXE / R
    a0 = -k * d / 2
    for i in range(k):
        p0, p1 = a0 + i * d, a0 + (i + 1) * d
        nu, nv = (3, 2) if m.lod else (6, 4)

        def peau(cle, z0, z1, ep, ventre, festons=0.0, nv=nv):
            pts = []
            for j in range(nv + 1):
                v = j / nv
                for q in range(nu + 1):
                    u = q / nu
                    creux = math.sin(math.pi * u)
                    zz = lerp(z0, z1, v)
                    if j == 0 and festons:
                        zz += festons * (creux - .5)
                    if j == nv:
                        zz -= .25 * creux
                    pli = 0 if m.lod else .09 * math.sin(u * 17 + v * 3 + i) * creux
                    pts.append(tuple(arc(lerp(p0, p1, u), zz, -ventre * creux * math.sin(math.pi * min(1, .15 + v * .8)) + pli)))
            m.toile(cle, pts, [(j * (nu + 1) + q, j * (nu + 1) + q + 1, (j + 1) * (nu + 1) + q + 1, (j + 1) * (nu + 1) + q) for j in range(nv) for q in range(nu)], ep)
        peau("Feutre", .5, 13.5, .3, .5, .5)
        peau("Bande", 13.0, 15.0, .46, .5, nv=2)
        if not m.lod:
            for cote in (-1, 1):                             # pièces cousues et points de couture
                for _ in range(1):
                    u, zz = m.u(.25, .75), m.u(2.0, 11.0)
                    w, hh = m.u(.9, 1.7), m.u(.9, 1.6)
                    ph = lerp(p0, p1, u)
                    ventre = -.5 * math.sin(math.pi * u) * math.sin(math.pi * min(1, .15 + (zz - .5) / 13 * .8))
                    o = arc(ph, zz, ventre + cote * .24)
                    tg = (arc(ph + .01, zz) - arc(ph - .01, zz)).normalized()
                    up = (arc(ph, zz + 1) - arc(ph, zz)).normalized()
                    with m.a(m=Matrix.Translation(o) @ Matrix((tg, tg.cross(up).normalized() * -1, up)).transposed().to_4x4()):
                        m.bc("Piece", 0, 0, 0, w, .14, hh, g=.05)
                        for s in (-1, 1):
                            for t in (-.25, .25):
                                m.bc("Couture", t * w, cote * .08, s * hh * .46, .09, .08, .26)
                                m.bc("Couture", s * w * .46, cote * .08, t * hh, .26, .08, .09)
        mid = (p0 + p1) / 2
        m.col(tuple(arc(mid, 7.6, -.2)), (ENTRAXE + .1, .9, 15.2), -math.degrees(mid))
    poteaux = k + (1 if hauban_d else 0)
    for i in range(poteaux):
        ph = a0 + i * d
        rondin(m, arc(ph, -2.0), arc(ph, 15.7), .36, 10, fin=.85)
        m.col(tuple(arc(ph, 7.85)), (.8, 1.6, 15.7), -math.degrees(ph))
        if not m.lod:
            m.tour("Rondin", [(.32, 0), (.42, .12), (.26, .3), (.05, .75)], 8, *arc(ph, 15.6))
            for z in (4.0, 8.0, 12.0, 15.3):
                m.anneau("Corde", tuple(arc(ph, z)), .39, .1, 8, 3)
    for dr in (-.5, .42):                                    # cordes tous les 4 studs, des deux côtés
        for z in (4.0, 8.0, 12.0):
            if m.lod and (dr > 0):
                continue
            K = k * (2 if m.lod else 4)
            P = [tuple(arc(a0 + k * d * j / K, z - .12 * math.sin(math.pi * ((j * k / K) % 1)), dr - .45 * math.sin(math.pi * ((j * k / K) % 1)) * (1 if dr < 0 else 0))) for j in range(K + 1)]
            m.tube("Corde", P, .12, 3)
    for actif, ph, s in ((hauban_g, a0, -1), (hauban_d, -a0, 1)):
        if not actif:
            continue
        tg = Vector((math.cos(ph), -math.sin(ph), 0)) * s
        for dr in (-4.0, 4.0):
            pied = arc(ph, 0, dr) + tg * 6.0
            haut = arc(ph, 15.0)
            m.tube("Corde", [tuple(haut), tuple(haut.lerp(pied, .5) - Vector((0, 0, .5))), tuple(pied + Vector((0, 0, .9)))], .12, 5)
            rondin(m, pied - tg * -.4 + Vector((0, 0, -1.5)), pied + Vector((0, 0, 1.2)) - tg * .1, .28, 8)
            m.col(tuple(pied + Vector((0, 0, .5))), (.7, .7, 1.4))
            if not m.lod:
                m.anneau("Corde", tuple(pied + Vector((0, 0, .9))), .32, .1, 9, 4)
    m.point("joint_gauche", *arc(a0, 0)), m.point("joint_droit", *arc(-a0, 0))


for _nom, _c in BOUTS.items():
    modele(_nom, "brise_vent", "Brise-vent de feutre courbé (rayon 45, haut 16), concave vers -Y (le feu). La pièce `Bande` porte la couleur du clan.",
           prof=2.0)(lambda m, a=_c: brise_vent(m, *a))


@modele("cale_de_yourte", "cale", "Cale de bois sous le bord aval d'une yourte en pente : dessus plat à z = 3, pieds enterrés de 3. -Y vers le bas de la pente.")
def cale(m):
    W, D = 8.0, 4.6
    for j, z in enumerate((.35, 1.05, 1.75, 2.4)):
        if j % 2:
            for x in (-3.2, 0.0, 3.2):
                m.biseau("Rondin", (x + m.u(-.1, .1), 0, z), (.8, D + .5, .7), .12, m.u(-2, 2))
                if not m.lod:
                    for s in (-1, 1):
                        m.tour("Planche", [(.02, 0), (.24, .02), (.2, .07), (.02, .09)], 8, x, s * (D / 2 + .27), z, m=Matrix.Rotation(-s * math.pi / 2, 4, "X"))
        else:
            for y in (-1.7, 1.7):
                rondin(m, (-W / 2 - m.u(0, .35), y, z), (W / 2 + m.u(0, .35), y, z), .38, 12, fin=1.0)
    for i in range(7):                                       # plancher de calage
        x = -W / 2 + W / 7 * (i + .5)
        m.biseau("Planche", (x, 0, 2.83 + (i % 2) * .02), (W / 7 - .06, D + m.u(-.2, .2), .34), .07)
    for x in (-3.0, 0.0, 3.0):                               # coins chassés
        A = [(x - .7, -D / 2 - .1, 2.05), (x + .7, -D / 2 - .1, 2.05), (x + .5, -.6, 2.05), (x - .5, -.6, 2.05)]
        m.hexa("Planche", A, [(p[0], p[1], 2.68 if p[1] < -1 else 2.12) for p in A])
    for x in (-3.9, 3.9):                                    # pieux battus devant, liés de corde
        rondin(m, (x, -2.55, -3.0), (x, -2.35, 2.7), .42, 12)
        for z in (1.6, 1.82, 2.04):
            if not m.lod:
                m.anneau("Corde", (x, -2.38, z), .45, .11, 14, 5)
        m.poutre("Rondin", (x * .95, -2.5, .1), (x * .45, -2.35, 2.2), .35, .35)
    for i in range(9):                                       # pierres de pied
        x = lerp(-4.2, 4.2, i / 8) + m.u(-.2, .2)
        m.pierre("Galet", (x, -1.9 + m.u(-.2, .2), -.05), (m.u(1.0, 1.5), m.u(1.0, 1.4), m.u(.6, .95)), m.u(0, 90))
        if i % 2:
            m.pierre("Galet", (x, 1.9, -.1), (1.3, 1.2, .7), m.u(0, 90))
    m.col((0, 0, .1), (W + .6, D + .4, 5.8)), m.col((0, -2.45, 0), (8.8, .8, 5.4))
    m.point("dessus", 0, 0, 3.0)


# ================================================================================================ pierre de Mareval
def bloc(m, x0, x1, y0, y1, z0, z1, cle=None, b=.12):
    cle = cle or m.rng.choice(("Craie", "Craie", "CraieB", "CraieC"))
    m.biseau(cle, ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (x1 - x0, y1 - y0, z1 - z0), min(b, (z1 - z0) * .3))


def pan_incline(m, cle, x0, x1, y0, y1, z00, z01, z10, z11):
    """Bloc à dessous et dessus en pente le long de Y : (bas à y0, bas à y1, haut à y0, haut à y1)."""
    m.hexa(cle, [(x0, y0, z00), (x1, y0, z00), (x1, y1, z01), (x0, y1, z01)], [(x0, y0, z10), (x1, y0, z10), (x1, y1, z11), (x0, y1, z11)])


def muret(m, x, y0, y1, zbas, top, seg=3.0, assise=1.5):
    """Muret de 1,2 et sa couvertine qui déborde de 0,25 ; top(y) = dessus du muret."""
    n = max(1, round((y1 - y0) / seg))
    pas = (y1 - y0) / n
    pan_incline(m, "CraieB", x - .5, x + .5, y0 + .03, y1 - .03, zbas, zbas, top(y0) - .5, top(y1) - .5)
    for i in range(n):
        a, b = y0 + i * pas, y0 + (i + 1) * pas
        z, j = zbas, 0
        while z + assise < min(top(a), top(b)) - .75:
            coupe = [a, b] if not j % 2 else [a, (a + b) / 2, b]
            for u, v in zip(coupe, coupe[1:]):
                bloc(m, x - .6, x + .6, u + .035, v - .035, z + .035, z + assise - .035)
            z, j = z + assise, j + 1
        if m.lod:
            pan_incline(m, "Craie", x - .6, x + .6, a, b, z, z, top(a) - .4, top(b) - .4)
        else:
            pan_incline(m, m.rng.choice(("Craie", "CraieC")), x - .6, x + .6, a + .035, b - .035, z, z, top(a) - .42, top(b) - .42)
        k = .02 if not m.lod else 0
        pan_incline(m, "Coiffe", x - .85, x + .85, a + k, b - k, top(a) - .42, top(b) - .42, top(a) - .12, top(b) - .12)
        pan_incline(m, "Coiffe", x - .6, x + .6, a + k, b - k, top(a) - .14, top(b) - .14, top(a), top(b))


def marche(m, W, y0, y1, z1, h=.75):
    """Une marche : trois dalles et son nez clair de 0,15."""
    X = [-W / 2, -W / 6 + m.u(-.8, .8), W / 6 + m.u(-.8, .8), W / 2]
    for a, b in zip(X, X[1:]):
        bloc(m, a + .025, b - .025, y0, y1 + .25, z1 - h - .15, z1 - .13, b=.07)
    m.biseau("Nez", (0, (y0 - .15 + y1) / 2, z1 - .075), (W - .02, y1 - y0 + .15, .15), .05)


@modele("escalier_volee", "escalier", "Volée de 12 marches (0,75 x 1,5 x 10), monte de 9 sur 18 vers +Y. Origine au pied, au milieu ; sortie en (0, 18, 9).",
        sortie=[0, 18, 9], largeur=12.9)
def volee(m):
    for i in range(12):
        marche(m, 10.0, i * 1.5, (i + 1) * 1.5 - (.25 if i == 11 else 0), .75 * (i + 1))
    pan_incline(m, "CraieB", -5.05, 5.05, 0.05, 18, -3, -3, -.12, 8.85)
    for s in (-1, 1):
        muret(m, s * 5.6, 0, 18, -3.0, lambda y: .5 * y + 3.4, 4.5, 2.2)
    m.col_rampe((0, -.75, 0), (0, 17.25, 9), 10.0, 2.0), m.col((0, 17.6, 8.0), (10.0, .8, 2.0))
    for s in (-1, 1):
        m.col_rampe((s * 5.6, 0, 3.4), (s * 5.6, 18, 12.4), 1.2, 4.4)
        m.col((s * 5.6, 12.0, .2), (1.2, 12.0, 6.4))
    m.point("entree", 0, 0, 0), m.point("sortie", 0, 18, 9)


@modele("escalier_palier", "escalier", "Palier de 8 x 10, dessus à z = 0, massif qui descend de 12 (une volée et ses fondations). Sortie en (0, 8, 0).",
        prof=12.0, sortie=[0, 8, 0], largeur=12.9)
def palier(m):
    for j, (y0, y1) in enumerate(((0, 2.7), (2.7, 5.3), (5.3, 8))):
        X = [-5, -1.7 + .9 * (j % 2), 1.6 + .9 * (j % 2), 5]
        for a, b in zip(X, X[1:]):
            bloc(m, a + .03, b - .03, y0 + .03, y1 - .03, -.55, 0, b=.07)
    m.bx("CraieB", -5.05, .25, -12, 10.1, 7.5, 11.6)
    for y0, y1 in ((0, .35), (7.65, 8)):                     # parements avant et arrière, à joints croisés
        for j in range(5):
            z = -12 + j * 2.29
            X = [-5.0] + ([-2.4, .6, 2.9] if j % 2 else [-1.5, 1.9]) + [5.0]
            for a, b in zip(X, X[1:]):
                bloc(m, a + .035, b - .035, y0, y1, z + .03, z + 2.26)
    for s in (-1, 1):
        muret(m, s * 5.6, 0, 8, -12.0, lambda y: 3.4, 4.0, 2.4)
    m.col((0, 4, -6), (10.0, 8.0, 12.0))
    for s in (-1, 1):
        m.col((s * 5.6, 4, -4.3), (1.2, 8.0, 15.4))
    m.point("entree", 0, 0, 0), m.point("sortie", 0, 8, 0)


def pilier(m, x, y, h, c=1.9, boule=True):
    bloc(m, x - c / 2 - .25, x + c / 2 + .25, y - c / 2 - .25, y + c / 2 + .25, -3, .8, "CraieB")
    z = .8
    while z < h - .1:
        d = min(1.4, h - z)
        bloc(m, x - c / 2, x + c / 2, y - c / 2, y + c / 2, z + .03, z + d - .03)
        z += d
    bloc(m, x - c / 2 - .3, x + c / 2 + .3, y - c / 2 - .3, y + c / 2 + .3, h, h + .45, "Coiffe")
    bloc(m, x - c / 2 - .05, x + c / 2 + .05, y - c / 2 - .05, y + c / 2 + .05, h + .45, h + .8, "Coiffe")
    if boule:
        m.tour("Coiffe", [(.6, 0), (.62, .15), (.3, .3), (.28, .5), (.62, .72), (.8, 1.15), (.66, 1.6), (.3, 1.85), (.04, 1.92)], 16, x, y, h + .78)
    else:
        m.tour("Coiffe", [(.75, 0), (.55, .3), (.05, .8)], 4, x, y, h + .78)


@modele("escalier_depart", "escalier", "Départ : deux marches évasées et deux piliers à boule. Monte de 1,5 sur 3 vers +Y ; sortie en (0, 3, 1,5), y poser la volée.",
        sortie=[0, 3, 1.5], largeur=13.6)
def depart(m):
    marche(m, 10.0, 0, 1.5, .75), marche(m, 10.0, 1.5, 2.75, 1.5)
    for i, (r, z) in enumerate(((1.7, .75), (.85, 1.5))):    # nez arrondis en éventail
        K = 8
        P = [(5 * math.cos(math.pi * (1 + j / K)), 1.5 * i + .1 + r * math.sin(math.pi * (1 + j / K))) for j in range(K + 1)]
        n = len(P)
        for cle, z0, z1 in (("Craie", z - .9, z - .14), ("Nez", z - .15, z - .005)):
            m.ajoute(cle, [(a, b, zz) for zz in (z0, z1) for a, b in P],
                     [tuple(range(n))[::-1], tuple(range(n, 2 * n))] + [(j, (j + 1) % n, (j + 1) % n + n, j + n) for j in range(n)])
    m.bx("CraieB", -5.05, .1, -3, 10.1, 2.9, 3.5)
    for s in (-1, 1):
        pilier(m, s * 5.75, 1.7, 4.8)
        m.col((s * 5.75, 1.7, 2.0), (2.2, 2.2, 10.0))
    m.col_rampe((0, -2.0, 0), (0, 2.25, 1.5), 10.0, 1.0), m.col((0, 2.6, .75), (10.0, .8, 1.5))
    m.point("entree", 0, -1.6, 0), m.point("sortie", 0, 3, 1.5)


FR = .05                                                     # fruit du mur


def assises(m, x0, x1, prof=2.0):
    """Trois assises de blocs de 4 à 7 x 3 x 2 en rangs décalés, plus la fondation ; parement avant au nu y = fruit."""
    for j in range(-1, 3):
        z0, z1 = 3 * j, 3 * j + 3
        x, X = x0, [x0]
        while x1 - x > 8.0:
            x += m.u(4.0, 6.5) if X[1:] or not j % 2 else m.u(2.5, 3.5)
            X.append(x)
        if x1 - X[-1] > 6.5:
            X.append((X[-1] + x1) / 2)
        X.append(x1)
        for a, b in zip(X, X[1:]):
            s = m.u(-.07, .07)
            ya, yb = FR * max(0, z0) + s, FR * max(0, z1) + s
            c = m.rng.choice(("Craie", "Craie", "CraieB", "CraieC"))
            if m.lod:
                m.hexa(c, [(a, ya, z0), (b, ya, z0), (b, ya + prof, z0), (a, ya + prof, z0)], [(a, yb, z1), (b, yb, z1), (b, yb + prof, z1), (a, yb + prof, z1)])
                continue
            g, e = .04, .2                                   # bossage : face avant en retrait des joints
            P = [(a + g, ya + .14, z0 + g), (b - g, ya + .14, z0 + g), (b - g, ya + prof, z0 + g), (a + g, ya + prof, z0 + g),
                 (a + g, yb + .14, z1 - g), (b - g, yb + .14, z1 - g), (b - g, yb + prof, z1 - g), (a + g, yb + prof, z1 - g)]
            Q = [(a + e, ya - .02, z0 + e), (b - e, ya - .02, z0 + e), (b - e, yb - .02, z1 - e), (a + e, yb - .02, z1 - e)]
            m.ajoute(c, P + Q, ((3, 2, 1, 0), (4, 5, 6, 7), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7),
                                (0, 1, 9, 8), (1, 5, 10, 9), (5, 4, 11, 10), (4, 0, 8, 11), (8, 9, 10, 11)))
    pan_incline(m, "CraieB", x0 + .06, x1 - .06, .3, prof - .1, -3, -3, 9, 9)


def pilastre(m, x, y=0.0, w=3.0, s=.75):
    for j in range(-1, 3):
        z0, z1 = 3 * j + (.04 if j >= 0 else 0), 3 * j + 2.96
        ya, yb = y - s + FR * max(0, z0), y - s + FR * max(0, z1)
        m.hexa(("Craie", "CraieC")[j % 2], [(x - w / 2, ya, z0), (x + w / 2, ya, z0), (x + w / 2, ya + 1.6, z0), (x - w / 2, ya + 1.6, z0)],
               [(x - w / 2, yb, z1), (x + w / 2, yb, z1), (x + w / 2, yb + 1.6, z1), (x - w / 2, yb + 1.6, z1)])
    bloc(m, x - w / 2 - .25, x + w / 2 + .25, y - s - .1, y + 1.4, -.1, .9, "CraieB")
    bloc(m, x - w / 2 - .3, x + w / 2 + .3, y - s + .1, y + 2.7, 9.0, 9.75, "Coiffe")
    m.tour("Coiffe", [(1.5, 0), (1.1, .35), (.1, 1.0)], 4, x, y + .75, 9.73, m=Matrix.Rotation(math.pi / 4, 4, "Z"))


def barbacane(m, x, z=1.6):
    y = FR * z
    m.bc("Ombre", x, y + .1, z, .75, .5, .95)
    for dx, dz, w, h in ((-.6, 0, .45, 1.0), (.6, 0, .45, 1.0), (0, .7, 1.65, .4), (0, -.68, 1.9, .38)):
        bloc(m, x + dx - w / 2, x + dx + w / 2, y - (.5 if dz < 0 else .28), y + .4, z + dz - h / 2, z + dz + h / 2, "CraieB", .08)
    if not m.lod:                                            # coulure sombre sous l'exutoire
        m.ajoute("Galet", [(x - .28, FR * .9 - .1, .95), (x + .28, FR * .9 - .1, .95), (x + .1, -.1, .1), (x - .12, -.1, .1),
                           (x - .28, FR * .9 + .1, .95), (x + .28, FR * .9 + .1, .95), (x + .1, .1, .1), (x - .12, .1, .1)], m.HEX)


def coiffe(m, x0, x1, y0, y1, z=9.0, lg=4.0):
    n = max(1, round((x1 - x0) / lg))
    for i in range(n):
        bloc(m, x0 + (x1 - x0) * i / n + .02, x0 + (x1 - x0) * (i + 1) / n - .02, y0, y1, z, z + .5, "Coiffe")


def corbeaux(m, x0, x1, pas=4.0):
    """Petits modillons sous la couvertine."""
    n = max(1, round((x1 - x0) / pas))
    for i in range(0 if m.lod else n):
        x = x0 + (x1 - x0) * (i + .5) / n
        bloc(m, x - .35, x + .35, FR * 9 - .3, FR * 9 + .3, 8.45, 9.02, "Coiffe", .1)


def col_mur(m, x0, x1):
    for j in range(-1, 3):
        y = FR * max(0, 3 * j + 1.5)
        m.col(((x0 + x1) / 2, y + 1.0, 3 * j + 1.5), (x1 - x0, 2.0, 3.0))


@modele("mur_soutenement", "soutenement", "Mur de soutènement droit de 48 x 9 (couvertine à 9,5), fruit 5 %, pilastres tous les 24, barbacanes tous les 16. Raccords en x = -24 et +24.",
        longueur=48.0, raccords=[[-24, 0, 0], [24, 0, 0]])
def mur_droit(m):
    assises(m, -24.0, 24.0)
    coiffe(m, -24.0, 24.0, .2, 2.7)
    for a, b in ((-24, -14), (-10, 10), (14, 24)):
        corbeaux(m, a, b, 3.4)
    for x in (-12.0, 12.0):
        pilastre(m, x)
        m.col((x, .1, 3.0), (3.0, 1.6, 12.0))
    for x in (-16.0, 0.0, 16.0):
        barbacane(m, x)
    col_mur(m, -24.0, 24.0), m.col((0, 1.45, 9.25), (48.0, 2.5, .5))
    m.point("parapet", 0, 1.45, 9.5)


@modele("mur_soutenement_24", "soutenement", "Demi-travée du mur de soutènement : 24 x 9 (couvertine à 9,5), même fruit et même assise, un pilastre au milieu. Raccords en x = -12 et +12.",
        longueur=24.0, raccords=[[-12, 0, 0], [12, 0, 0]])
def mur_court(m):
    assises(m, -12.0, 12.0)
    coiffe(m, -12.0, 12.0, .2, 2.7)
    for a, b in ((-12, -2), (2, 12)):
        corbeaux(m, a, b, 3.4)
    pilastre(m, 0.0)
    m.col((0.0, .1, 3.0), (3.0, 1.6, 12.0))
    for x in (-7.0, 7.0):
        barbacane(m, x)
    col_mur(m, -12.0, 12.0), m.col((0, 1.45, 9.25), (24.0, 2.5, .5))
    m.point("parapet", 0, 1.45, 9.5)


@modele("mur_angle", "soutenement", "Angle sortant à 90° : bras de 4 vers -X (parement -Y) et vers +Y (parement +X). Un mur droit se colle en (-4, 0) ; le suivant, tourné de 90°, en (0, 4).",
        raccords=[[-4, 0, 0], [0, 4, 0]])
def angle(m):
    assises(m, -4.0, -2.0)
    with m.a(0, 0, 0, 90):
        assises(m, 2.0, 4.0)
    coiffe(m, -4.0, -.9, .2, 2.7)
    with m.a(0, 0, 0, 90):
        coiffe(m, 1.1, 4.0, .2, 2.7)
    corbeaux(m, -4.0, -2.0, 1.0)
    with m.a(0, 0, 0, 90):
        corbeaux(m, 2.0, 4.0, 1.0)
    for j in range(8):                                       # chaîne d'angle harpée
        z = -3.0 + 1.5 * j
        a, b = (3.9, 2.6) if j % 2 else (2.6, 3.9)
        f = FR * max(0, z + .75)
        bloc(m, -a + .7, .7 - f, -.7 + f, b - .7, z + .04, z + 1.46, ("CraieC", "Craie", "CraieB")[j % 3], .16)
    for x0, x1, y0, y1 in ((-4.0, .85, -.85, .2), (-.2, .85, .2, 4.0)):
        bloc(m, x0, x1, y0, y1, -.1, .7, "CraieB")
    z, f = 5.9, FR * 5.9                                     # rosaces sur les deux faces du coin
    for c, q in (((-.55, -.66 + f, z), Matrix.Rotation(math.pi / 2, 4, "X")), ((.66 - f, .55, z), Matrix.Rotation(math.pi / 2, 4, "Y"))):
        m.tour("Coiffe", [(1.0, -.05), (.98, .18), (.72, .26), (.62, .14), (.42, .14), (.3, .34), (.04, .38)], 18, *c, m=q)
    bloc(m, -2.3, .65, -.65, 2.3, 9.0, 9.75, "Coiffe")
    m.tour("Coiffe", [(1.6, 0), (1.25, .35), (.4, .55)], 4, -.85, .85, 9.73, m=Matrix.Rotation(math.pi / 4, 4, "Z"))
    m.tour("Coiffe", [(.45, 0), (.3, .2), (.32, .35), (.62, .6), (.75, 1.0), (.62, 1.4), (.3, 1.62), (.04, 1.7)], 18, -.85, .85, 10.2)
    col_mur(m, -4.0, 0.0)
    with m.a(0, 0, 0, 90):
        col_mur(m, 0.0, 4.0)
    m.col((-.7, .7, 3.4), (2.7, 2.7, 12.8))


@modele("parapet", "parapet", "Balustrade de craie de 12 x 3 (épaisseur 1,2), à poser sur une couvertine (z = 9,5 sur le mur) ou au bord d'une terrasse. Demi-potelets aux bouts.",
        prof=1.0, longueur=12.0, raccords=[[-6, 0, 0], [6, 0, 0]])
def parapet(m):
    for i in range(3):
        a = -6 + 4 * i
        bloc(m, a + .02, a + 3.98, -.6, .6, 0, .65)
        x0, x1 = max(-6, a - .01), min(6, a + 4.01)              # couvertine d'un seul profil, sans joint ouvert
        P = [(-.85, 2.5), (.85, 2.5), (.85, 2.8), (.55, 3.05), (-.55, 3.05), (-.85, 2.8)]
        m.ajoute("Coiffe", [(x, y, z) for x in (x0, x1) for y, z in P], [tuple(range(6))[::-1], tuple(range(6, 12))] + [(j, (j + 1) % 6, (j + 1) % 6 + 6, j + 6) for j in range(6)])
    for s in (-1, 1):
        bloc(m, *sorted((s * 6.0, s * 5.3)), -.6, .6, .63, 2.52, "Craie")
    bloc(m, -.55, .55, -.6, .6, .63, 2.52, "Craie")
    for x in (-4.55, -3.2, -1.85, 1.85, 3.2, 4.55):
        m.bc("CraieC", x, 0, .75, .8, .8, .22), m.bc("CraieC", x, 0, 2.42, .8, .8, .2)
        m.tour("Craie", [(.3, .84), (.24, .98), (.42, 1.3), (.45, 1.5), (.3, 1.8), (.2, 2.08), (.3, 2.25), (.3, 2.34)], 12, x, 0, 0)
    m.col((0, 0, 1.5), (12.0, 1.2, 3.0))


# ================================================================================================ export
def arr(v, n=2):
    return [round(float(x), n) for x in v]


def entree(r, m, tri, bo, nom):
    mn, mx = bo
    e = dict(nom=nom, type=r["type"], fichier=nom + ".glb", facade="-Y", visitable=False, triangles=dict(total=sum(tri.values()), **tri),
             taille=arr([mx[i] - mn[i] for i in range(3)]), emprise=dict(min=arr(mn), max=arr(mx)), couleurs_defaut={k: list(m.mailles[k][3]) for k in tri},
             couleurs_moyennes={k: list(m.mailles[k][4]) for k in tri}, matieres={k: m.mat_piece[k][0] for k in tri},
             textures={k: "RF_" + m.mat_piece[k][1] for k in tri if m.mat_piece[k][1]}, notes=r["notes"])
    e["collisions"] = [dict(centre=arr(c), taille=arr(s), rot_z=round(math.degrees(rz), 2), pente=round(math.degrees(p), 2)) for c, s, rz, p in m.collisions]
    e["points"] = m.points
    e.update(r["plus"])
    return e


COULEURS_CLAN = dict(brique="#A5432F", ocre="#C98B4A", safran="#D9A43B", indigo="#35507A", olive="#6F7A3A", turquoise="#4C8C8A", prune="#6E3F5C")


def clans():
    """Une couleur par cercle de clan, jamais la même que celle des quatre plus proches voisins."""
    with open(os.path.join(O.ART, "..", "docs", "plans_villes", "selvent", "plan.json"), encoding="utf-8") as f:
        P = {k: np.mean(np.array(v), 0) for k, v in json.load(f)["places"].items() if k.startswith("Clan")}
    vois = {k: set(sorted((q for q in P if q != k), key=lambda q: np.linalg.norm(P[k] - P[q]))[:4]) for k in P}
    for k in P:
        for q in list(vois[k]):
            vois[q].add(k)
    pris, compte = {}, {c: 0 for c in COULEURS_CLAN}
    for k in sorted(P, key=lambda k: -len(vois[k])):
        libre = [c for c in COULEURS_CLAN if c not in {pris.get(q) for q in vois[k]}]
        c = min(libre, key=lambda c: compte[c])
        pris[k], compte[c] = c, compte[c] + 1
    return {k: dict(couleur=pris[k], hex=COULEURS_CLAN[pris[k]], centre_plan=arr(P[k], 0)) for k in P}


def assemblages():
    bv = []
    for nom, s in (("brise_vent_gauche", -1), ("brise_vent_milieu", 0), ("brise_vent_droit", 1)):
        ph = s * 21.0 / R
        bv.append(dict(piece=nom, position=arr((R * math.sin(ph), R * math.cos(ph) - R, 0)), rot_z=round(-math.degrees(ph), 2)))
    esc = [dict(piece="escalier_depart", position=[0, 0, 0]), dict(piece="escalier_volee", position=[0, 3, 1.5]), dict(piece="escalier_palier", position=[0, 21, 10.5])]
    esc += [dict(piece="mur_soutenement", position=[s * 30.45, 21, 1.0]) for s in (-1, 1)]          # couvertine au niveau du palier (10,5)
    esc += [dict(piece="parapet", position=[s * (12.45 + 12 * i), 22.45, 10.5]) for s in (-1, 1) for i in range(4)]
    return dict(brise_vent=bv, escalier_exemple=esc)


def ponts_du_plan():
    with open(os.path.join(O.ART, "..", "docs", "plans_villes", "croquevase", "plan.json"), encoding="utf-8") as f:
        rues = json.load(f)["rues"]
    r = []
    for nom, q in rues.items():
        if q.get("genre") != "pont":
            continue
        A = q["axe"]
        if len(A) > 2:                                       # le ponton de la Souche vient avec son modèle
            r.append(dict(pont=nom, longueur=round(sum(math.dist(a, b) for a, b in zip(A, A[1:])), 2), modele=None, note=q.get("sol", "")))
            continue
        L = math.dist(*A)
        mod = min(PONTS, key=lambda k: abs(L / PONTS[k][0] - 1))
        r.append(dict(pont=nom, longueur=round(L, 2), modele=mod, echelle_longueur=round(L / PONTS[mod][0], 3), milieu_plan=arr(((A[0][0] + A[1][0]) / 2, (A[0][1] + A[1][1]) / 2), 1),
                      cap_plan=round(math.degrees(math.atan2(A[1][1] - A[0][1], A[1][0] - A[0][0])), 1), berges=q.get("profil")))
    return r


def produire(seuls):
    os.makedirs(SORTIE, exist_ok=True)
    anciens = {x["nom"]: x for x in O.lire_manifeste().get("modeles", [])}
    for r in MODELES:
        nom = r["nom"]
        if seuls and nom not in seuls:
            continue
        f = os.path.join(SORTIE, nom + ".glb")
        m, tri, bo = B.exporter(nom, r["fn"], dict(TEINTES), f, prof=r["prof"])
        e = entree(r, m, tri, bo, nom)
        _, tl, _ = B.exporter(nom, r["fn"], dict(TEINTES), os.path.join(SORTIE, nom + "_LOD1.glb"), 1, None, {p: m.mailles[p][3] for p in tri}, prof=r["prof"])
        e["lod"] = [dict(fichier=nom + "_LOD1.glb", triangles=sum(tl.values()))]
        anciens[nom] = e
        tot = sum(tri.values())
        print(f"MODELE {nom:22s} {tot:5d} tri LOD1 {sum(tl.values()):5d} {os.path.getsize(f) // 1024:4d} Ko {e['taille']} {len(tri)}p {len(m.collisions)} col ouverts={m.ouverts}"
              f"{'' if 1500 <= tot <= 6000 else '  HORS BUDGET'}", flush=True)
    d = dict(version=1, domaine=DOMAINE, unite="1 unité = 1 stud, Z haut, façade vers -Y (GLB : Y haut, façade vers +Z). z = 0 au sol ; les fondations descendent dessous.",
             angles="degres", rotation="rot_z tourne autour de la verticale ; pente tourne ensuite autour de l'axe X local de la boîte.",
             couleurs="Couleur vue = couleurs_defaut de la pièce x couleur de sommet (COLOR_0, sRGB direct). Brise-vent : changer la couleur de la pièce `Bande` seule.",
             ponts_croquevase=ponts_du_plan(), couleurs_clans=clans(), assemblages=assemblages(),
             modeles=[anciens[r["nom"]] for r in MODELES if r["nom"] in anciens] + [e for n, e in anciens.items() if n not in {r["nom"] for r in MODELES}])   # quai_nu : ouvrages_quai.py
    with open(os.path.join(SORTIE, "manifeste.json"), "w", encoding="utf-8") as f:
        json.dump(d, f, indent=1, ensure_ascii=False)
    print("PONTS", {k: sum(p["modele"] == k for p in d["ponts_croquevase"]) for k in PONTS},
          "échelles", min(p.get("echelle_longueur", 1) for p in d["ponts_croquevase"]), max(p.get("echelle_longueur", 1) for p in d["ponts_croquevase"]))
    print("CLANS", {k: v["couleur"] for k, v in d["couleurs_clans"].items()})


# ================================================================================================ planche
class Vue:
    def __init__(self):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        d = O.lire_manifeste()
        self.d = {e["nom"]: e for e in d["modeles"]}
        self.ass = d["assemblages"]

    def poser(self, nom, x=0, y=0, z=0, rz=0, bande=None):
        e = self.d[nom]
        M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(rz), 4, "Z")
        avant = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(SORTIE, nom + ".glb"))
        for o in [o for o in bpy.data.objects if o not in avant]:
            if o.type == "MESH":
                p = o.name.split(".")[0]
                o.data.color_attributes[0].name = "Color"
                o.data.materials.clear()
                tex = e["textures"].get(p)
                rgb = tuple(bande) if bande and p == "Bande" else tuple(e["couleurs_defaut"][p])
                o.data.materials.append(O.matiere_blender(p, (rgb, e["matieres"][p], tex[3:] if tex else None), False, True))
            if not o.parent:
                o.matrix_world = M @ o.matrix_world

    def brise(self, bande=None):
        for q in self.ass["brise_vent"]:
            self.poser(q["piece"], *q["position"], rz=q["rot_z"], bande=bande)

    def escalier(self):
        for q in self.ass["escalier_exemple"]:
            self.poser(q["piece"], *q["position"])

    def temoin(self, x, y, z=0.0):
        m = O.Modele("temoin", {"_ao": 0})
        m.tour("AccentB", [(.5, 0), (.75, 1.6), (.95, 3.4), (.55, 3.9), (.35, 4.0), (.6, 4.3), (.62, 4.8), (.3, 5.2)], 12, 0, 0, 0)
        m.finir()
        O.poser("temoin", O.vers_meshes(m), Matrix.Translation((x, y, z)))


HERBE, EAU, STEPPE = (150, 168, 100), (84, 128, 132), (186, 166, 108)


def berges(v, L):
    """Deux berges de terre autour de l'eau, pour juger le pont en place."""
    for s in (-1, 1):
        me = bpy.data.meshes.new("berge")
        a, b = s * (L / 2 - .2), s * (L / 2 + 60)
        P = [(x, y, z) for z in (-4.0, -.06) for x, y in ((a, -40), (b, -40), (b, 60), (a, 60))]
        me.from_pydata(P, [], [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)])
        me.materials.append(O.matiere_blender("berge", ((132, 138, 92), "Ground", "terre"), False))
        o = bpy.data.objects.new("berge", me)
        bpy.context.scene.collection.objects.link(o)


def c_pont(v):
    v.poser("pont_dos_d_ane_29"), berges(v, 29), v.temoin(-13, 0, 1.1)
    return (-30, -33, 13), (0, 0, .5), 40, EAU, -3.5


def c_pont_detail(v):
    v.poser("pont_dos_d_ane_29"), v.temoin(0, -1.5, 3.2)
    return (-19, -7, 9), (0, 0, 2), 34, EAU, -3.5


def c_ponts(v):
    for i, n in enumerate(PONTS):
        v.poser(n, 0, i * 17 - 17)
    return (-36, -62, 36), (0, 0, -1), 42, EAU, -3.5


def c_brise(v):
    v.brise(), v.temoin(-6, -8), v.temoin(3, -5)
    return (-12, -54, 17), (0, -4, 7), 38, STEPPE, 0


def c_brise_dos(v):
    v.brise((53, 80, 122)), v.temoin(-29, -2)
    return (-44, 26, 14), (-4, -5, 7), 36, STEPPE, 0


def c_cale(v):
    v.poser("cale_de_yourte"), v.temoin(-6, -3)
    return (-12, -17, 8), (-.5, 0, 1.4), 40, STEPPE, -.6


def c_escalier(v):
    v.escalier(), v.temoin(-9, -2), v.temoin(2, 25, 10.5)
    return (-36, -42, 24), (0, 14, 6), 38, HERBE, 0


def c_mur(v):
    v.poser("mur_soutenement", -28), v.poser("mur_angle"), v.poser("mur_soutenement", 0, 28, rz=90)
    for i in range(4):
        v.poser("parapet", -46 + 12 * i + .0, 1.45, 9.5)
    v.temoin(-18, -5), v.temoin(5, 8)
    return (26, -44, 17), (-13, 4, 4.5), 36, HERBE, 0


def c_pied(v):
    v.poser("escalier_depart"), v.poser("escalier_volee", 0, 3, 1.5), v.temoin(-2.5, -3)
    return (-17, -20, 11), (0, 5, 3.5), 38, HERBE, 0


CASES = [c_pont, c_pont_detail, c_ponts, c_brise, c_brise_dos, c_cale, c_escalier, c_pied, c_mur]


def planche():
    lw, lh = 480, 360
    os.makedirs(BROUILLON, exist_ok=True)
    f = [os.path.join(BROUILLON, f"case_{i}.png") for i in range(9)]
    choix = [int(k) for k in ARGS[ARGS.index("--cases") + 1].split(",")] if "--cases" in ARGS else range(9)
    for i in choix:
        v = Vue()
        cam, cible, foc, rgb, z = CASES[i](v)
        O.ciel(False)
        O.sol("Eau" if rgb == EAU else "Terre", rgb, z=z - .02, tex=None if rgb == EAU else "terre")
        O.rendre(f[i], cam, cible, foc, (lw, lh), 12)
    if not all(os.path.exists(q) for q in f):
        return
    T = np.full((3 * lh, 3 * lw, 4), 1, "f")
    for i, q in enumerate(f):
        im = bpy.data.images.load(q)
        a = np.empty(lw * lh * 4, "f")
        im.pixels.foreach_get(a)
        y = (2 - i // 3) * lh
        T[y:y + lh, (i % 3) * lw:(i % 3 + 1) * lw] = a.reshape(lh, lw, 4)
    s = bpy.data.images.new("planche", 3 * lw, 3 * lh)
    s.pixels.foreach_set(T.ravel())
    s.filepath_raw, s.file_format = os.path.join(O.APERCU, "ouvrages.png"), "PNG"
    s.save()
    print("PLANCHE", s.filepath_raw)


if "--planche" in ARGS:
    planche()
else:
    produire(ARGS[ARGS.index("--only") + 1].split(",") if "--only" in ARGS else None)
