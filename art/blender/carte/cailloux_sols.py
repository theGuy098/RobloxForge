"""Petites pièces du sol (demande 13) : galets, cailloux enfoncés, plaques, mottes, éclats de falaise, racines. 6 formes par famille, 50 à 300 triangles.

Usage (depuis la racine) :
    sh tools/blender/file4.sh art/blender/carte/cailloux_sols.py -- [--only galet,racine]    exporte GLB et manifeste
    sh tools/blender/file4.sh art/blender/carte/cailloux_sols.py -- --planche [--cases 0,3]
    sh tools/blender/file4.sh tools/blender/controle_studio.py -- cailloux_sols

Pierre d'une teinte neutre : la même pièce sert à toutes les régions, recolorée par `teintes_roche` du manifeste (roches de rochers_regions).
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import petits_outils as P  # noqa: E402
from mathutils import Vector, noise  # noqa: E402

O, TAU, lerp = P.O, math.tau, P.lerp

# mêmes couleurs et matières que rochers_regions.ROCHES
ROCHES = dict(
    calcaire=dict(couleur=[222, 212, 184], matiere="Limestone", texture="RF_pierre_lisse", terre=[134, 104, 74], tapis=[206, 214, 128], sol=(132, 146, 90),
                  biomes=["falaises_calcaires", "prairie_vallonnee", "bocage_agricole", "vallee_fluviale"]),
    gres=dict(couleur=[214, 146, 90], matiere="Sandstone", texture="RF_gres_strates", terre=[176, 120, 74], tapis=[232, 206, 130], sol=(206, 166, 110),
              biomes=["desert_rocheux", "canyons_mesas", "steppe", "desert_dunes", "savane"]),
    basalte=dict(couleur=[96, 90, 94], matiere="Basalt", texture="RF_pierre_lisse", terre=[74, 62, 58], tapis=[104, 100, 72], sol=(78, 70, 68),
                 biomes=["volcan_actif", "plaine_cendres", "champs_geothermiques"]),
    granit=dict(couleur=[156, 152, 144], matiere="Granite", texture="RF_pierre_lisse", terre=[98, 76, 56], tapis=[178, 194, 108], sol=(96, 108, 70),
                biomes=["foret_feuillus", "foret_coniferes", "taiga", "lacs_altitude"]),
    givre=dict(couleur=[134, 148, 170], matiere="Slate", texture="RF_pierre_lisse", terre=[110, 104, 102], tapis=[196, 206, 204], sol=(214, 222, 232),
               biomes=["glacier", "hauts_pics_enneiges", "toundra", "foret_givree"]),
)
TEINTES = dict(Galet=((214, 206, 188), "Galet"), Rock=((222, 212, 184), "Rock"), Terre=((134, 104, 74), "Terre"), Tapis=((206, 214, 128), "Tapis"), Bois=((172, 138, 104), "Bois"),
               _matieres=dict(Galet=("Limestone", "pierre_lisse"), Rock=("Limestone", "pierre_lisse"), Terre=("Ground", "terre"), Tapis=("Grass", "gazon"),
                              Bois=("Wood", "bois")), _mousse=0.0, _usure=.35, _ao=.62)
ARETES = dict(Galet=.10, Rock=.34, Terre=.22, Bois=.26)
REGISTRE = []


def modele(nom, famille, notes, **plus):
    def deco(fn):
        REGISTRE.append(dict(nom=nom, fn=fn, notes=notes, prof=4.0, grain=2.2, aretes=ARETES, plus=dict(famille=famille, **plus)))
        return fn
    return deco


def patine(m, cle, pied=.70, haut=.45, taches=.07, strie=0.0, lichen=.9):
    """Pied sombre et humide, taches larges, bancs horizontaux en option."""
    g = random.Random(m.nom).uniform(0, 60)

    def f(Q):
        C = P.np.empty((len(Q), 3))
        for i, (x, y, z) in enumerate(Q):
            k = lerp(pied, 1.0, max(0, min(1, (z + .08) / haut)))
            k *= 1 - taches + taches * noise.noise(Vector((x * .9 + g, y * .9, z * .9))) + .05 * noise.noise(Vector((x * 3, y * 3 + g, z * 3)))
            if strie:
                k *= 1 - strie * (.5 + .5 * noise.noise(Vector((g, 0, (z + .1 * noise.noise(Vector((x, y, 0)))) * 4.5))))
            c = .06 * noise.noise(Vector((x * .8, y * .8 + g, z * .8)))
            li = max(0, noise.noise(Vector((x * 1.3 + 9, y * 1.3 + g, z * 1.3))) - .12) * lichen * min(1, max(0, z) / .25)
            k *= 1 - li * .55
            C[i] = (k * (1 + c - li * .30), k * (1 + li * .05), k * (1 - c - li * .75))
        return C
    m.post[cle] = f


# ================================================================================================ galets
def galet(m, x, y, t, tri, rz=0.0, enf=.22, incl=(0, 0)):
    """Galet roulé : ovale mou, jamais une boule ; un méplat, une joue plus lourde."""
    V, F = P.eclat(m.rng, (0, 0, 0), (2, 2, 2), 0, 3, .88, 3, k=(.78, .94))
    d = Vector((m.u(0, 40), m.u(0, 40), 0))
    a = m.u(0, TAU)
    V = [v * (1 + .16 * noise.noise(v * .8 + d) + .10 * (v.x * math.cos(a) + v.y * math.sin(a))) for v in V]
    V, F, _ = P.appliquer(V, F, "SMOOTH", factor=.5, iterations=3)
    V, F = P.alleger(V, F, tri)
    V = [Vector((v.x * t[0] / 2, v.y * t[1] / 2, v.z * t[2] / 2)) for v in V]
    with m.a(x, y, t[2] * (.5 - enf), rz, P.Matrix.Rotation(math.radians(incl[0]), 4, "X") @ P.Matrix.Rotation(math.radians(incl[1]), 4, "Y")):
        m.ajoute("Galet", [tuple(v) for v in V], F)


def famille_galets(nom, notes, liste, **plus):
    @modele("galet_" + nom, "galets", notes, **plus)
    def fn(m):
        for q in liste:
            galet(m, *q[:4], **(q[4] if len(q) > 4 else {}))
        patine(m, "Galet", .62, .35, .16, lichen=.35)


famille_galets("rond", "Gros galet presque rond.", [(0, 0, (1.7, 1.45, 1.1), 150)])
famille_galets("plat", "Galet plat, bon à ricocher.", [(0, 0, (1.9, 1.35, .5), 130, dict(enf=.15))])
famille_galets("long", "Galet long, couché de biais.", [(0, 0, (2.3, 1.1, .95), 150, dict(rz=20, incl=(0, 7)))])
famille_galets("paire", "Deux galets, le petit appuyé sur le grand.", [(-.35, 0, (1.6, 1.3, .95), 130), (.85, -.35, (.95, .8, .62), 80, dict(rz=40, incl=(12, -14)))])
famille_galets("trio", "Trois galets serrés de tailles franches.", [(-.7, .15, (1.7, 1.35, 1.0), 120), (.75, .4, (1.15, .95, .7), 80, dict(rz=60)), (.4, -.75, (.8, .62, .42), 60, dict(rz=-20))])
famille_galets("semis", "Grève : neuf galets sur 5 studs, à répéter en tournant.",
               [(x, y, (a, b, c), n, dict(rz=r)) for x, y, a, b, c, n, r in
                ((-1.7, .5, 1.1, .85, .6, 44, 10), (-.6, -.5, .8, .6, .4, 32, 70), (.3, .6, 1.3, 1.0, .7, 50, -30), (1.5, -.3, .9, .75, .5, 34, 45), (2.1, .8, .6, .5, .34, 26, 0),
                 (-2.3, -.8, .6, .45, .3, 26, 80), (.8, -1.2, .7, .5, .34, 28, 15), (-.7, 1.4, .55, .45, .3, 24, 50), (-1.5, -1.5, .42, .36, .24, 22, 0))])


# ================================================================================================ roches à facettes
def bloc(m, eclats, tri, voxel, strie=0.0, joint=.0, fond=-1.2, cle="Rock", taille=1.25):
    """Éclats fondus en une roche, bancs creusés, coupée sous le sol, allégée au budget."""
    V, F, N = P.fondre(eclats, voxel)
    g = Vector((m.u(0, 40), 5, 2))
    ep = m.u(.35, .55)
    for i, (p, n) in enumerate(zip(V, N)):
        d, pts = noise.voronoi((p + g) / taille)                       # cassures : chaque cellule a son recul, le joint se creuse
        cel = max(-1, min(1, noise.noise(pts[0] * 7.31 + Vector((.5, .5, .5))) * 1.8))
        q = p + n * (.075 * noise.noise(p * 1.1 + g) + .11 * cel * taille - .13 * max(0, 1 - (d[1] - d[0]) / .12))
        if strie:                                                     # bancs : un sur deux en retrait
            h = Vector((n.x, n.y, 0))
            k = ((p.z + .12 * noise.noise(p * .5 + g)) / ep) % 2
            q -= h * strie * (1 if k < 1 else 0) * min(1, h.length * 1.4)
        if q.z < fond:
            q.z = fond
        V[i] = q
    V, F = P.alleger(V, F, tri)
    m.ajoute(cle, [tuple(v) for v in V], F)
    return V


def E(m, c, t, rz=0.0, cuts=8, carre=.55, incl=(0, 0), k=(.62, .9)):
    return P.eclat(m.rng, c, t, rz, cuts, carre, 4, incl, k)


def boite(m, V, k=.86, mini=1.0):
    """Une boîte ajustée au-dessus du sol ; rien sous 1 stud : on marche dessus."""
    A = P.np.array(V)
    haut = P.np.percentile(A[:, 2], 97)
    if haut < mini:
        return
    Q = A[A[:, 2] > .1, :2]
    _, vec = P.np.linalg.eigh(P.np.cov((Q - Q.mean(0)).T))
    a = math.atan2(vec[1, 1], vec[0, 1])
    u, v = P.np.array((math.cos(a), math.sin(a))), P.np.array((-math.sin(a), math.cos(a)))
    pu, pv = P.np.percentile(Q @ u, (3, 97)), P.np.percentile(Q @ v, (3, 97))
    c = u * pu.mean() + v * pv.mean()
    m.col((float(c[0]), float(c[1]), float(haut * .94 / 2 - .3)), (float(pu[1] - pu[0]) * k, float(pv[1] - pv[0]) * k, float(haut * .94 + .6)), math.degrees(a))


@modele("caillou_enfonce_a", "cailloux_enfonces", "Dos de pierre qui affleure, enfoui aux deux tiers.")
def ce_a(m):
    boite(m, bloc(m, [E(m, (0, 0, -.35), (3.0, 2.3, 2.3), 15)], 190, .11))
    patine(m, "Rock", .62, .5)


@modele("caillou_enfonce_b", "cailloux_enfonces", "Coin de roche pointé hors du sol.")
def ce_b(m):
    boite(m, bloc(m, [E(m, (0, 0, .1), (1.9, 1.5, 3.0), 30, 9, .55, (14, -18))], 170, .1))
    patine(m, "Rock", .62, .7)


@modele("caillou_enfonce_c", "cailloux_enfonces", "Tête large et basse, fendue en deux.")
def ce_c(m):
    bloc(m, [E(m, (-.95, 0, -.2), (1.9, 2.3, 1.7), 8, 7, .5, (0, 6))], 130, .1)
    bloc(m, [E(m, (.98, .1, -.3), (1.6, 2.0, 1.6), -6, 7, .5, (0, -9))], 120, .1)
    patine(m, "Rock", .60, .5)


@modele("caillou_enfonce_d", "cailloux_enfonces", "Deux cailloux de chemin, usés par les roues.")
def ce_d(m):
    bloc(m, [E(m, (-.8, .1, -.18), (1.7, 1.35, 1.1), 20, 8, .7)], 120, .08)
    bloc(m, [E(m, (.9, -.35, -.12), (1.05, .9, .8), -35, 8, .7)], 90, .06)
    patine(m, "Rock", .62, .35)


@modele("caillou_enfonce_e", "cailloux_enfonces", "Arête longue, comme un dos de bête, à demi mangée par la terre.")
def ce_e(m):
    boite(m, bloc(m, [E(m, (-.9, 0, -.2), (2.6, 1.5, 2.1), 8, 7, .55, (0, 10)), E(m, (.9, .15, -.45), (2.6, 1.3, 1.7), -8, 7, .55, (0, 16))], 240, .11))
    patine(m, "Rock", .60, .55, strie=.10)


@modele("caillou_enfonce_f", "cailloux_enfonces", "Quatre petites têtes de pierre en ligne, bord de chemin.")
def ce_f(m):
    for x, y, a, b, h, r in ((-2.2, .1, 1.1, .9, 1.1, 10), (-.75, -.12, .9, .85, .8, 50), (.6, .1, 1.3, 1.0, 1.25, -20), (2.1, -.05, .85, .8, .75, 30)):
        bloc(m, [E(m, (x, y, -.05), (a, b, h), r, 7, .6)], 70, .07)
    patine(m, "Rock", .60, .4)


# ================================================================================================ plaques
def plaque(m, contour, ep=.34, z=0.0, bombe=.05, incl=(0, 0), enterre=.4, couches=True):
    """Dalle naturelle : bord feuilleté en deux bancs décalés, dessus inégal, chant cassé. contour = [(x, y)] sens direct."""
    n = len(contour)
    c = sum((Vector((*p, 0)) for p in contour), Vector()) / n
    r = [(Vector((*p, 0)) - c) for p in contour]
    anneaux = [(1.0, -enterre, 0)] + ([(1.02, ep * .45, .05), (.955, ep * .5, .04)] if couches else []) + [(.965, ep * .84, .05), (.90, ep, .02), (.48, ep + bombe, .06)]
    V, F = [], []
    for i, (k, h, g) in enumerate(anneaux):
        for q in r:
            V.append(c + q * k * (1 + (m.u(-g, g) if g else 0)) + Vector((0, 0, h + (m.u(-.02, .02) if i else 0))))
    F = [(i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j) for i in range(len(anneaux) - 1) for j in range(n)]
    s = len(anneaux)
    V.append(c + Vector((0, 0, ep + bombe * m.u(.2, 1))))
    F += [((s - 1) * n + j, (s - 1) * n + (j + 1) % n, len(V) - 1) for j in range(n)] + [tuple(range(n))[::-1]]
    with m.a(c.x, c.y, z, 0, P.Matrix.Rotation(math.radians(incl[0]), 4, "X") @ P.Matrix.Rotation(math.radians(incl[1]), 4, "Y")):
        m.ajoute("Rock", [tuple(v - c) for v in V], F)


def contour(m, rx, ry, n, x=0.0, y=0.0, g=.16, coches=True):
    """Polygone cassé : angles inégaux, quelques longs côtés droits."""
    A = sorted((TAU * (i + m.u(-.34, .34)) / n) for i in range(n))
    C = [(x + rx * math.cos(a) * (1 + m.u(-g, g)), y + ry * math.sin(a) * (1 + m.u(-g, g))) for a in A]
    r = []
    for i, (p, q) in enumerate(zip(C, C[1:] + C[:1])):                # une encoche sur les plus longs côtés
        r.append(p)
        l = math.hypot(q[0] - p[0], q[1] - p[1])
        if coches and l > .55 * rx:
            t, e = m.u(.35, .65), m.u(-.02, .13)
            w = (lerp(p[0], q[0], t), lerp(p[1], q[1], t))
            r.append((lerp(w[0], x, e), lerp(w[1], y, e)))
    return r


def fendre(c, a, b, jeu):
    """Coupe un contour convexe par la droite a-b ; rend les deux morceaux écartés de `jeu`."""
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    nrm = Vector((-d.y, d.x))
    r = []
    for s in (1, -1):
        out = []
        for p, q in zip(c, c[1:] + c[:1]):
            p, q = Vector(p), Vector(q)
            u, v = (p - a).dot(nrm) * s, (q - a).dot(nrm) * s
            if u >= 0:
                out.append(p)
            if (u >= 0) != (v >= 0):
                out.append(p.lerp(q, u / (u - v)))
        net = [p for i, p in enumerate(out) if (p - out[i - 1]).length > .12]
        r.append([tuple(p + nrm * s * jeu / 2) for p in net])
    return r


@modele("plaque_a", "plaques", "Grande dalle d'affleurement, d'un seul tenant.")
def pl_a(m):
    plaque(m, contour(m, 2.6, 1.9, 11), .36)
    patine(m, "Rock", .60, .32, .10)


@modele("plaque_b", "plaques", "Dalle fendue en trois par le gel ; l'herbe passe dans les fentes.")
def pl_b(m):
    c = contour(m, 2.5, 2.1, 9, coches=False)
    g, d = fendre(c, (-.5, -3), (.4, 3), .17)
    h, b = fendre(g if len(g) > len(d) else d, (-3, .1), (3, .5), .14)
    for q, i in ((d if len(g) > len(d) else g, (0, 2)), (h, (-2, -1)), (b, (2, 0))):
        plaque(m, q, .33, 0, .03, i, couches=len(q) < 7)
    patine(m, "Rock", .58, .32, .10)


@modele("plaque_c", "plaques", "Trois plaques en pas japonais, à la largeur d'un sentier.")
def pl_c(m):
    for x, y, a, b in ((-2.1, .25, .95, .8), (0, -.25, 1.05, .85), (2.1, .2, .85, .75)):
        plaque(m, contour(m, a, b, 7, x, y, .15, False), .24, 0, .03, (m.u(-2, 2), m.u(-2, 2)), couches=False)
    patine(m, "Rock", .60, .24, .10)


@modele("plaque_d", "plaques", "Pile feuilletée : trois bancs minces en escalier.")
def pl_d(m):
    for i, (a, b, x, y) in enumerate(((2.4, 1.8, 0, 0), (1.8, 1.35, .35, .2), (1.1, .85, .75, .3))):
        plaque(m, contour(m, a, b, 8 - i, x, y, .15), .34, i * .33, .03, (0, 0), .35, couches=False)
    m.col((.35, .2, .2), (3.0, 2.2, 1.1))
    patine(m, "Rock", .60, .6, .08)


@modele("plaque_e", "plaques", "Dalle soulevée d'un côté : un creux d'ombre dessous.")
def pl_e(m):
    plaque(m, contour(m, 2.2, 1.6, 10), .42, .42, .04, (3, -15), .16)
    bloc(m, [E(m, (1.5, .3, .05), (1.0, 1.3, 1.1), 20, 7)], 60, .08)
    patine(m, "Rock", .55, .7, .08)


@modele("plaque_f", "plaques", "Plaque et ses débris : une moitié en place, l'autre en morceaux.")
def pl_f(m):
    c = contour(m, 2.2, 1.7, 9, coches=False)
    a, b = fendre(c, (.3, -3), (.7, 3), .1)
    plaque(m, a, .32, couches=False)
    for x, y, r, q in ((1.35, -.6, .62, 6), (1.75, .55, .55, 6), (2.55, -.15, .38, 5), (2.3, 1.25, .28, 5)):
        plaque(m, contour(m, r, r * .8, q, x, y, .14, False), .22, 0, .02, (m.u(-7, 7), m.u(-7, 7)), .3, couches=False)
    patine(m, "Rock", .60, .32, .10)


# ================================================================================================ mottes
def motte(m, c, t, tri, brins, rz=0.0, cap=.55, lg=.55):
    """Motte arrachée : terre bosselée, tapis d'herbe qui déborde du bord, brins fermés."""
    V, F, _ = P.fondre([P.eclat(m.rng, c, t, rz, 5, .8, 4)], max(t) * .055)
    g = Vector((m.u(0, 50), 0, 4))
    V = [p + (p - Vector(c)).normalized() * (.20 * noise.noise(p * 1.5 + g) + .12 * noise.noise(p * 3.4 + g)) * min(1, max(t) / 2) for p in V]
    for v in V:
        v.z = max(v.z, -.5)
    V, F = P.alleger(V, F, tri)
    zc = c[2]
    dessus, terre = [], []
    for f in F:
        n = (V[f[1]] - V[f[0]]).cross(V[f[2]] - V[f[0]]).normalized()
        q = (V[f[0]] + V[f[1]] + V[f[2]]) / 3
        (dessus if n.z > cap + .12 * noise.noise(q * 2 + g) and q.z > zc else terre).append(f)
    m.ajoute("Terre", [tuple(v) for v in V], F)
    # tapis : même peau, soulevée et refermée sur elle-même (le dessous est caché dans la terre)
    num = {}
    for f in dessus:
        for i in f:
            num.setdefault(i, len(num))
    if num:
        bord = {}
        for f in dessus:
            for a, b in zip(f, f[1:] + f[:1]):
                bord[(a, b)] = 1
        rive = {i for a, b in bord if (b, a) not in bord for i in (a, b)}
        A, k = [], len(num)
        for i in num:
            d = V[i] - Vector(c)
            A.append(V[i] + Vector((d.x * .05, d.y * .05, .03 if i in rive else .09)))
        B_ = [V[i] - (V[i] - Vector(c)) * .10 - Vector((0, 0, .08)) for i in num]
        T = [tuple(num[i] for i in f) for f in dessus] + [tuple(num[i] + k for i in f)[::-1] for f in dessus]
        T += [(num[a] + k, num[b] + k, num[b], num[a]) for a, b in bord if (b, a) not in bord]
        m.ajoute("Tapis", [tuple(v) for v in A + B_], T)
        hauts = [V[i] for i in num]
        for _ in range(brins):                                         # touffes de trois brins qui s'ouvrent
            p = m.rng.choice(hauts)
            for j in range(3):
                a = m.u(0, TAU)
                d = Vector((p.x - c[0], p.y - c[1], 0)) * .3 / max(t[0], .1) + Vector((math.cos(a) * .38, math.sin(a) * .38, 1))
                brin(m, p + Vector((math.cos(a), math.sin(a), 0)) * .05, d.normalized(), lg * m.u(.6, 1.35), Vector((math.cos(a), math.sin(a), 0)))
    return V


def brin(m, p, d, h, vers, w=.10):
    """Brin plat et plein, courbé vers `vers` : six triangles, dos et face distincts."""
    s = d.cross(vers).normalized() * w / 2
    e = p + d * h * .55 + vers * h * .06
    t = p + d * h * .92 + vers * h * .40
    n = s.cross(d).normalized() * .02
    b = p - d * .07
    m.ajoute("Tapis", [tuple(v) for v in (b - s, b + s, e - s * .85 + n, e + s * .85 + n, t, e - s * .85 - n, e + s * .85 - n)],
             [(0, 1, 3, 2), (2, 3, 4), (1, 0, 5, 6), (6, 5, 4), (0, 2, 5), (2, 4, 5), (1, 6, 3), (3, 6, 4)])


def peindre_motte(m, sec=False):
    patine(m, "Terre", .62, .5, .10)
    g = random.Random(m.nom + "h").uniform(0, 40)

    def f(Q):
        C = P.np.empty((len(Q), 3))
        for i, (x, y, z) in enumerate(Q):
            k = .90 + .16 * noise.noise(Vector((x * 1.6 + g, y * 1.6, z))) + .10 * noise.noise(Vector((x * 5, y * 5, z * 5 + g)))
            j = max(0, noise.noise(Vector((x * .9, y * .9 + g, 3)))) * .5
            C[i] = (k * (1 + j * .35), k, k * (1 - j * .3))
        return C
    m.post["Tapis"] = f


@modele("motte_a", "mottes", "Motte d'herbe ronde, bord de talus.")
def mo_a(m):
    motte(m, (0, 0, .1), (2.1, 1.8, 1.1), 76, 4)
    peindre_motte(m)


@modele("motte_b", "mottes", "Motte longue, tapis qui pend d'un côté.")
def mo_b(m):
    motte(m, (0, 0, .1), (3.0, 1.5, 1.0), 80, 4, 8)
    peindre_motte(m)


@modele("motte_c", "mottes", "Terre retournée : trois mottes nues, sans herbe (chantier, champ, sabots).")
def mo_c(m):
    for c, t, n in (((-.7, .1, .05), (1.5, 1.2, .9), 100), ((.6, -.35, .02), (1.0, .9, .65), 70), ((.75, .65, 0), (.7, .6, .42), 50)):
        motte(m, c, t, n, 0, m.u(0, 90), 9)
    peindre_motte(m)


@modele("motte_d", "mottes", "Motte retournée par une chute : l'herbe sur le flanc, les radicelles en l'air.")
def mo_d(m):
    motte(m, (0, 0, .25), (1.9, 1.6, 1.4), 84, 1, 0, .5)
    for i in range(5):
        a = m.u(2.0, 4.4)
        p = Vector((.75 * math.cos(a), .65 * math.sin(a), .25 + m.u(0, .45)))
        d = Vector((math.cos(a), math.sin(a), m.u(-.2, .5)))
        P.tube_irregulier(m, "Bois", [p - d * .2, p + d * .3 + Vector((0, 0, .05)), p + d * m.u(.5, .8) - Vector((0, 0, .15))], [.06, .045, .015], 3)
    peindre_motte(m)


@modele("motte_e", "mottes", "Deux mottes d'herbe et un caillou pris entre elles.")
def mo_e(m):
    motte(m, (-.8, .1, .05), (1.6, 1.5, .95), 46, 2)
    motte(m, (1.0, -.2, 0), (1.3, 1.1, .75), 36, 1)
    bloc(m, [E(m, (.25, -.75, .02), (.8, .7, .7), 20, 7, .7)], 44, .07)
    peindre_motte(m), patine(m, "Rock", .62, .35)


@modele("motte_f", "mottes", "Tête de talus : lèvre d'herbe de 5 studs au-dessus d'une coupe de terre, façade vers -Y.")
def mo_f(m):
    V = motte(m, (0, .3, .35), (5.0, 1.9, 2.0), 96, 3, 2, .5, .6)
    boite(m, V)
    peindre_motte(m)


# ================================================================================================ éclats de falaise
@modele("eclat_falaise_a", "eclats_falaise", "Lame couchée, longue et mince, tombée à plat.")
def ef_a(m):
    boite(m, bloc(m, [E(m, (0, 0, .35), (4.8, 2.4, 1.0), 12, 9, .34, (5, 6), (.55, .9))], 220, .13, .10))
    patine(m, "Rock", .52, .6, strie=.14)


@modele("eclat_falaise_b", "eclats_falaise", "Coin planté dans la terre, pointe en l'air.")
def ef_b(m):
    boite(m, bloc(m, [E(m, (0, 0, 1.1), (2.0, 1.5, 4.6), 25, 8, .4, (-9, 15), (.5, .86))], 200, .13, .08))
    patine(m, "Rock", .52, 1.0, strie=.14)


@modele("eclat_falaise_c", "eclats_falaise", "Bloc éclaté en deux à l'impact.")
def ef_c(m):
    V = bloc(m, [E(m, (-1.15, 0, .6), (2.0, 2.5, 2.4), 6, 7, .36, (0, -12), (.55, .88))], 150, .13, .08)
    W = bloc(m, [E(m, (1.25, .15, .4), (1.9, 2.2, 1.9), -10, 7, .36, (4, 17), (.55, .88))], 140, .13, .08)
    boite(m, V), boite(m, W)
    patine(m, "Rock", .52, .9, strie=.12)


@modele("eclat_falaise_d", "eclats_falaise", "Écaille appuyée : à poser contre une paroi au nord (+Y).")
def ef_d(m):
    boite(m, bloc(m, [E(m, (0, .1, 1.7), (3.0, .95, 4.6), 4, 6, .34, (-19, 5), (.6, .9))], 200, .13, .08))
    bloc(m, [E(m, (1.5, -.9, .05), (1.2, 1.0, .9), 30, 7, .5)], 60, .09)
    patine(m, "Rock", .52, 1.0, strie=.14)


@modele("eclat_falaise_e", "eclats_falaise", "Six éclats tranchants éparpillés sur 5 studs.")
def ef_e(m):
    for x, y, t, r, i in ((-1.8, .4, (1.7, 1.1, .8), 20, (6, 10)), (-.3, -.6, (1.3, .8, .9), -30, (15, 0)), (.9, .5, (2.0, 1.2, 1.0), 40, (0, -12)), (2.2, -.5, (1.1, .8, .6), 10, (0, 14)),
                          (-1.2, -1.4, (.9, .6, .5), 65, (10, 5)), (.5, 1.6, (.8, .7, .5), 0, (0, 9))):
        bloc(m, [E(m, (x, y, .08), t, r, 8, .45, i)], 48, .085)
    patine(m, "Rock", .52, .5, strie=.10)


@modele("eclat_falaise_f", "eclats_falaise", "Cône d'éboulis de 8 studs, adossé au pied de la paroi (+Y), blocs dessus.")
def ef_f(m):
    V = bloc(m, [E(m, (0, .9, .1), (7.0, 3.6, 2.6), 0, 6, .9), E(m, (.4, 1.6, .9), (3.8, 2.4, 2.4), 10, 6, .8)], 120, .2)
    for x, y, z, t, r in ((-1.9, -.4, .55, (1.7, 1.3, 1.1), 20), (1.6, -.3, .55, (1.4, 1.2, 1.0), -25), (.1, .2, 1.45, (1.5, 1.1, .9), 50), (-3.2, -.9, .1, (1.0, .8, .6), 0), (3.0, -1.0, .1, (.9, .8, .6), 40)):
        bloc(m, [E(m, (x, y, z), t, r, 7, .45, (m.u(-15, 15), m.u(-15, 15)))], 34, .1)
    boite(m, V, .7)
    patine(m, "Rock", .55, 1.3, .10)


# ================================================================================================ racines
def racine(m, pts, r0, r1=.06, n=6, noeud=None):
    """Racine : sort de terre, ondule, replonge. pts = points de passage lissés."""
    Q = [Vector(p) for p in pts]
    L = []
    for i in range(len(Q) - 1):                                      # Catmull-Rom
        a, b, c, d = Q[max(i - 1, 0)], Q[i], Q[i + 1], Q[min(i + 2, len(Q) - 1)]
        for t in (0, .5):
            L.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    L.append(Q[-1])
    k = len(L) - 1
    R = [lerp(r0, r1, (i / k) ** .85) * (1 + (.28 if noeud is not None and abs(i - noeud * k) < .6 else 0)) for i in range(k + 1)]
    P.tube_irregulier(m, "Bois", L, R, n, .82, .15, m.u(0, 30))


def peindre_racine(m):
    g = random.Random(m.nom).uniform(0, 60)

    def f(Q):
        C = P.np.empty((len(Q), 3))
        for i, (x, y, z) in enumerate(Q):
            k = lerp(.52, 1.0, max(0, min(1, (z + .05) / .5))) * (.93 + .09 * noise.noise(Vector((x * 1.4 + g, y * 1.4, z * 2))))
            v = max(0, noise.noise(Vector((x * .8, y * .8 + g, 7)))) * .35 * (z > .15)      # un peu de mousse sur le dos
            C[i] = (k * (1 - v * .55), k * (1 + v * .08), k * (1 - v * .6))
        return C
    m.post["Bois"] = f


@modele("racine_a", "racines", "Une racine en travers du chemin, haute de 0,7.")
def ra_a(m):
    racine(m, [(-3.0, -.3, -.45), (-1.9, .1, .22), (-.6, -.2, .38), (.8, .25, .20), (2.0, -.05, .26), (3.1, .3, -.35)], .40, .17, 7, .4)
    racine(m, [(.5, .1, .1), (1.2, .9, .16), (1.7, 1.8, -.3)], .20, .06, 5)
    peindre_racine(m)


@modele("racine_b", "racines", "Arche : elle quitte le sol d'un stud et replonge.")
def ra_b(m):
    racine(m, [(-2.1, 0, -.6), (-1.5, .1, .35), (-.4, .0, 1.05), (.8, -.15, .85), (1.7, 0, .05), (2.1, .1, -.6)], .38, .22, 7, .5)
    racine(m, [(-1.3, .1, .3), (-.9, .8, .1), (-.2, 1.5, -.3)], .20, .07, 5)
    peindre_racine(m)


@modele("racine_c", "racines", "Patte de trois racines, à glisser au pied d'un tronc (départ en +Y).")
def ra_c(m):
    for x, d, r in ((-.5, -1.5, .34), (.1, .15, .42), (.6, 1.7, .30)):
        racine(m, [(x * .5, 1.2, .75), (x, .3, .42), (x + d * .45, -.8, .18), (x + d * .8, -1.7, .12), (x + d, -2.5, -.35)], r, .08, 5, .3)
    peindre_racine(m)


@modele("racine_d", "racines", "Racine fourchue qui serpente à fleur de terre.")
def ra_d(m):
    racine(m, [(-2.8, 0, -.4), (-1.8, .35, .12), (-.8, -.1, .2), (.2, .25, .14)], .34, .24, 6, .6)
    racine(m, [(0, .2, .1), (1.0, .8, .16), (2.0, .7, .10), (2.9, 1.2, -.35)], .24, .06, 5)
    racine(m, [(0, .2, .1), (.9, -.5, .15), (1.9, -.4, .08), (2.6, -1.0, -.35)], .22, .06, 5)
    peindre_racine(m)


@modele("racine_e", "racines", "Racines pendantes d'un talus ou d'une berge, à fixer contre une paroi en +Y.")
def ra_e(m):
    for x, h, d, e, r in ((-1.1, 2.6, -.45, -.25, .22), (-.1, 3.0, .15, -.35, .30), (1.0, 2.7, .30, .55, .24)):
        racine(m, [(x, .5, h), (x + d * .3, -.05, h - .2), (x + d, -.28, h * .62), (x + d * .7 + e * .3, -.12, h * .32), (x + d + e, -.4, -.3)], r, .05, 5, .35)
    racine(m, [(-.45, -.1, 2.3), (-.9, -.35, 1.7), (-1.0, -.3, 1.0), (-.75, -.45, .6)], .11, .03, 3)
    peindre_racine(m)


@modele("racine_f", "racines", "Lacis de racines mortes, blanchies, sur une berge.", couleur_conseillee=[176, 164, 146])
def ra_f(m):
    racine(m, [(-2.4, -.6, -.3), (-1.2, -.2, .3), (.2, .3, .42), (1.5, .2, .22), (2.5, .7, -.3)], .28, .10, 6, .5)
    racine(m, [(-1.8, 1.1, -.3), (-.8, .6, .3), (.1, -.1, .62), (1.0, -.8, .25), (1.6, -1.6, -.3)], .22, .08, 5, .4)
    racine(m, [(-.6, -1.4, -.3), (-.2, -.7, .28), (.3, .3, .5), (.5, 1.3, -.2)], .16, .06, 5)
    peindre_racine(m)


# ================================================================================================ planche
def rangee(noms, pas, sol, teinte=None, temoin=(0, 0), haut=6.5, recul=15.0, cible=.5, focale=39, z=0.0, talus=False):
    def f(v):
        O.ciel(False)
        O.sol("Terre", sol, tex="terre")
        n = len(noms)
        for i, nom in enumerate(noms):
            c, r = i % 3, i // 3
            v.poser(nom, (c - 1) * pas + (r % 2) * pas * .18, r * pas * .72, z, i * 23 % 40 - 20, rgb=teinte)
        if talus:
            m = P.Modele("talus", {"Terre": ((134, 104, 74), "Terre"), "_ao": 0, "_matieres": dict(Terre=("Ground", "terre"))})
            m.prof = 1
            m.bx("Terre", (4 % 3 - 1) * pas + pas * .18 - 2.4, pas * .72 + .35, -.5, 4.8, 2, 3.7, .12)
            m.finir()
            O.poser("talus", O.vers_meshes(m))
        v.temoin(*temoin)
        return (0, -recul, haut), (0, pas * .30, cible), focale
    return f


def noms_de(prefixe):
    return [r["nom"] for r in REGISTRE if r["nom"].startswith(prefixe)]


def situation(v):
    """Un bord de chemin sous la falaise calcaire : semis tourné, agrandi, recoloré comme en jeu."""
    O.ciel(False)
    O.sol("Terre", (132, 146, 90), tex="terre")
    chemin = P.Modele("chemin", {"Terre": ((150, 124, 92), "Terre"), "_ao": 0, "_matieres": dict(Terre=("Ground", "terre"))})
    chemin.prof = 1
    pts = [(-40 + i * 4, -6 + 2.2 * math.sin(i * .5)) for i in range(21)]
    chemin.ajoute("Terre", [(x, y + s * 4.2, .02) for x, y in pts for s in (-1, 1)], [(2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1) for i in range(20)])
    chemin.finir()
    O.poser("chemin", O.vers_meshes(chemin))
    v.poser("falaise_calcaire", 0, 16, domaine="rochers_regions"), v.poser("falaise_calcaire_b", -40, 16, domaine="rochers_regions"), v.poser("falaise_calcaire_b", 40, 16, domaine="rochers_regions")
    r = random.Random(8)
    rocher = dict(Galet=(206, 196, 170), Rock=(212, 202, 174))
    for nom, x, y, rz, e in (("eclat_falaise_f", -9, 1.5, 0, 1.2), ("eclat_falaise_f", 12, 3.2, 8, 1.4), ("eclat_falaise_d", 2, 4.6, 0, 1.1), ("eclat_falaise_a", -2.5, 1.0, 40, 1), ("eclat_falaise_e", 6.5, .8, 10, 1),
                             ("eclat_falaise_b", 17.5, 1.2, 60, 1), ("eclat_falaise_c", -16, .5, 15, 1.1), ("motte_f", -3, -11.6, 185, 1), ("racine_a", 5.5, -9.4, 80, 1), ("racine_d", 9.5, -8.0, 15, 1)):
        v.poser(nom, x, y, 0, rz, e, rgb=rocher)
    for i in range(34):
        x = -20 + i * 1.25
        s = r.choice((-1, 1))
        y = -6 + 2.2 * math.sin((x + 40) / 4 * .5) + s * r.uniform(3.6, 5.4)
        v.poser(r.choice(noms_de("caillou") + noms_de("galet") + noms_de("motte")[:5] + ["plaque_c", "plaque_f"]), x, y, 0, r.uniform(0, 360), r.uniform(.55, 1.0), rgb=rocher, teinte=r.uniform(.92, 1.0))
    v.temoin(3, -5.5)
    return (4, -25, 7.5), (1, 0, 2.2), 32


CASES = [rangee(noms_de("galet"), 3.6, (150, 140, 110), temoin=(6.0, 3.4), recul=10, haut=5.0, cible=.2),
         rangee(noms_de("caillou"), 5.0, (132, 146, 90), temoin=(7.4, 4)),
         rangee(noms_de("plaque"), 6.4, (120, 130, 84), temoin=(9.2, 5), recul=17, haut=8),
         rangee(noms_de("motte"), 5.4, (132, 126, 84), temoin=(8.0, 4)),
         rangee(noms_de("eclat"), 7.4, (138, 142, 96), temoin=(10.2, 5), recul=20, haut=7.5),
         rangee(noms_de("racine"), 6.6, (104, 104, 70), temoin=(9.0, 6), recul=18, haut=7.5, talus=True),
         situation]


def couleurs_regions(v):
    """Les mêmes pièces dans les cinq roches."""
    O.ciel(False)
    for i, (nom, q) in enumerate(ROCHES.items()):
        x = (i - 2) * 8
        me = P.bpy.data.meshes.new("sol")
        me.from_pydata([(x - 4, -60, 0), (x + 4, -60, 0), (x + 4, 300, 0), (x - 4, 300, 0)], [], [(0, 1, 2, 3)])
        me.materials.append(O.matiere_blender("Sol_vue", (q["sol"], "Ground", "terre"), False))
        P.bpy.context.scene.collection.objects.link(P.bpy.data.objects.new("sol", me))
        rgb = dict(Galet=q["couleur"], Rock=q["couleur"], Terre=q["terre"], Tapis=q["tapis"])
        for n, dx, y, rz in (("eclat_falaise_c", -.6, 5.0, 20), ("caillou_enfonce_e", 0, 1.6, 10), ("galet_trio", -1.6, -1.6, 0), ("motte_a", 1.7, -1.9, 30)):
            v.poser(n, x + dx, y, 0, rz, rgb=rgb)
    v.temoin(0, 9.5)
    return (0, -22, 11), (0, 1.5, 0), 34


CASES.append(couleurs_regions)

if "--planche" in P.ARGS:
    P.planche("cailloux_sols", CASES, 2, (760, 440), 8)
else:
    P.produire("cailloux_sols", REGISTRE, TEINTES, dict(
        unite="1 unité = 1 stud, Z haut, façade vers -Y (GLB : Y haut, façade vers +Z). z = 0 au niveau du sol ; le pied descend un peu dessous.",
        angles="degres", rotation="rot_z tourne autour de la verticale.",
        couleurs="Couleur vue = couleurs_defaut de la pièce x couleur de sommet (COLOR_0, sRGB direct).",
        teintes_roche={k: {a: b for a, b in v.items() if a != "sol"} for k, v in ROCHES.items()},
        semis="Tourner au hasard, échelle 0,7 à 1,3 (0,5 pour les galets), enfoncer de 0 à 0,2 de plus ; bord de chemin : une pièce tous les 5 à 9 studs ; "
              "afficher à moins de 150 studs, CanCollide faux quand `collisions` est vide."))
