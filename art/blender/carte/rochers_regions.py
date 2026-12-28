"""Rochers texturés au niveau A (demande 27) : calcaire du Val d'Aube, grès ocre, basalte, granit moussu, roche givrée ; arche et mesa en grès.

Usage (depuis la racine) :
    sh tools/blender/file4.sh art/blender/carte/rochers_regions.py -- [--only a,b]     exporte GLB, LOD et manifeste
    sh tools/blender/file4.sh art/blender/carte/rochers_regions.py -- --planche [--cases 0,3]
    sh tools/blender/file4.sh tools/blender/controle_studio.py -- rochers_regions

Masses : blocs ébréchés réunis par remaillage, puis strates, cassures et allègement. Falaises : nappe périodique sur 40 studs,
les deux flancs sont identiques au sommet près. Basalte : orgues (prismes à six pans). S'appuie sur brechemoulin_outils.py (lu seulement).
"""
import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "batiments"))
import bpy  # noqa: E402
import bmesh  # noqa: E402
import numpy as np  # noqa: E402
import brechemoulin_outils as B  # noqa: E402
import textures as TX2  # noqa: E402
from mathutils import Matrix, Vector, noise  # noqa: E402

TX2.TEXTURES.update(gres_strates=("Sandstone", 40, 4.0), forgeron_mousse=("LeafyGrass", 7, 6.0))  # pour les vues seulement
O = B.O
DOMAINE = B.DOMAINE = O.DOMAINE = "rochers_regions"
SORTIE = B.SORTIE = O.SORTIE = os.path.join(O.ART, "export", "carte", DOMAINE)
BROUILLON = B.BROUILLON = O.BROUILLON = "/tmp/claude-0/s/466780341681/scratchpad/rochers_regions"
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
lerp, TAU = B.lerp, math.tau
BAS = -3.0

# roche : couleur, matière, texture, couverture (pièce, couleur, matière, texture, seuil), strates (épaisseurs, relief, teinte), blocs (taille, relief), biomes
ROCHES = dict(
    calcaire=dict(rgb=(222, 212, 184), mat="Limestone", tex="pierre_lisse", couv=None, strates=((1.6, 4.0), .55, .13), blocs=(6.0, .7),
                  biomes=["falaises_calcaires", "prairie_vallonnee", "bocage_agricole", "vallee_fluviale"]),
    gres=dict(rgb=(214, 146, 90), mat="Sandstone", tex="gres_strates", couv=None, strates=((1.2, 4.2), .9, .30), blocs=(8.0, .5),
              biomes=["desert_rocheux", "canyons_mesas", "steppe", "desert_dunes", "savane"]),
    basalte=dict(rgb=(96, 90, 94), mat="Basalt", tex="pierre_lisse", couv=None, strates=((3.0, 7.0), .2, .10), blocs=(4.0, .6),
                 biomes=["volcan_actif", "plaine_cendres", "champs_geothermiques"]),
    granit=dict(rgb=(156, 152, 144), mat="Granite", tex="pierre_lisse", couv=("Moss", (106, 130, 68), "LeafyGrass", "forgeron_mousse", .62),
                strates=((3.0, 8.0), .25, .06), blocs=(7.0, .8), biomes=["foret_feuillus", "foret_coniferes", "taiga", "lacs_altitude"]),
    givre=dict(rgb=(134, 148, 170), mat="Slate", tex="pierre_lisse", couv=("Snow", (238, 243, 250), "Snow", None, .5),
               strates=((2.0, 5.0), .45, .12), blocs=(5.0, 1.1), biomes=["glacier", "hauts_pics_enneiges", "toundra", "foret_givree"]),
)

MODELES = []


def modele(nom, roche, type_, notes, cible, lod2=False, **plus):
    def deco(fn):
        MODELES.append(dict(nom=nom, roche=roche, fn=fn, type=type_, notes=notes, cible=cible, lod2=lod2, plus=plus))
        return fn
    return deco


def teintes(roche):
    R = ROCHES[roche]
    t = dict(Rock=(R["rgb"], "Rock"), _matieres=dict(Rock=(R["mat"], R["tex"])), _mousse=0.0, _usure=0.0, _ao=.5)
    if R["couv"]:
        p, rgb, mat, tex, _ = R["couv"]
        t[p] = (rgb, p)
        t["_matieres"][p] = (mat, tex)
    return t


# ------------------------------------------------------------------------------------------------ strates et teintes
class Strates:
    def __init__(self, graine, roche):
        (e0, e1), self.relief, self.teinte = ROCHES[roche]["strates"]
        r = random.Random(graine + "-strates")
        self.z, self.off, self.ton = [BAS - 4], [], []
        sens = 1
        while self.z[-1] < 60:
            self.z.append(self.z[-1] + r.uniform(e0, e1))
            sens = -sens
            self.off.append(self.relief * (sens * r.uniform(.35, 1.0)))
            k = 1 - self.teinte * r.random()
            chaud = r.uniform(-.25, .2) * self.teinte
            self.ton.append((min(1, k * (1 + chaud * .3)), k * (1 - abs(chaud) * .1), k * (1 - chaud * .5)))

    def rang(self, z):
        return max(0, min(len(self.off) - 1, int(np.searchsorted(self.z, z)) - 1))

    def recul(self, z):
        i = self.rang(z)
        v = self.off[i]
        d = z - self.z[i]
        if d < .35 and i:
            v = lerp((self.off[i - 1] + v) / 2, v, d / .35)
        d = self.z[i + 1] - z
        if d < .35 and i + 1 < len(self.off):
            v = lerp((self.off[i + 1] + self.off[i]) / 2, v, d / .35)
        return v


def cellule(p, taille):
    """Cassures : valeur par cellule de Voronoï (-1..1) et proximité du joint (0..1)."""
    d, pts = noise.voronoi(Vector(p) / taille)
    h = noise.noise(pts[0] * 7.31 + Vector((.5, .5, .5)))
    return max(-1, min(1, h * 1.8)), max(0.0, 1 - (d[1] - d[0]) / .09)


def peinture(st, roche, pli, extra=None, nom_z=None):
    """Facteurs de couleur par sommet : bandes des strates, taches, pied assombri."""
    def f(P):
        C = np.empty((len(P), 3))
        for i, (x, y, z) in enumerate(P):
            q = pli(x, y, z)
            zs = nom_z(x, z) if nom_z else z
            ton = np.array(st.ton[st.rang(zs + (.25 if nom_z else .9) * noise.noise(q * .09))])
            k = .93 + .07 * noise.noise(q * .22 + Vector((4, 1, 7))) + .04 * noise.noise(q * .7)
            k *= lerp(.76, 1.0, max(0.0, min(1.0, (z + .5) / 5.0)))
            if roche == "gres" and z < 1.5:
                k *= .97
            C[i] = ton * min(1.0, k)
            if extra:
                C[i] *= extra(x, y, z)
        return C
    return f


# ------------------------------------------------------------------------------------------------ masses remaillées
def eclat(rng, c, t, rz=0.0, cuts=7, carre=.75, sub=3, incl=(0.0, 0.0)):
    """Bloc ébréché fermé : boule carrée, tranchée par des plans au hasard. Rend (sommets, faces)."""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1.0)
    V = [Vector([math.copysign(abs(a) ** carre, a) for a in v.co]) for v in bm.verts]
    for _ in range(cuts):
        n = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, .6))).normalized()
        sup = max(v.dot(n) for v in V)
        d = sup * rng.uniform(.68, .9)
        V = [v - n * (v.dot(n) - d) if v.dot(n) > d else v for v in V]
    M = Matrix.Translation(c) @ Matrix.Rotation(math.radians(rz), 4, "Z") @ Matrix.Rotation(math.radians(incl[0]), 4, "X") @ Matrix.Rotation(math.radians(incl[1]), 4, "Y")
    bm.verts.index_update()
    F = [[v.index for v in f.verts] for f in bm.faces]
    bm.free()
    return [M @ Vector((v.x * t[0] / 2, v.y * t[1] / 2, v.z * t[2] / 2)) for v in V], F


def appliquer(V, F, mod, **reglages):
    me = bpy.data.meshes.new("tmp")
    me.from_pydata([tuple(v) for v in V], [], F)
    ob = bpy.data.objects.new("tmp", me)
    bpy.context.scene.collection.objects.link(ob)
    md = ob.modifiers.new("m", mod)
    for k, v in reglages.items():
        setattr(md, k, v)
    r = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    V = [v.co.copy() for v in r.vertices]
    F = [list(p.vertices) for p in r.polygons]
    N = [Vector(n.vector) for n in r.vertex_normals]
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me), bpy.data.meshes.remove(r)
    return V, F, N


def masse(m, roche, eclats, cible, voxel, st, evase=1.4, joint=.35):
    """Réunit les éclats, sculpte strates et cassures, évase le pied, allège à `cible` triangles et verse dans le modèle."""
    V, F = [], []
    for v, f in eclats:
        b = len(V)
        V += v
        F += [[b + i for i in q] for q in f]
    V, F, N = appliquer(V, F, "REMESH", mode="VOXEL", voxel_size=voxel)
    taille, relief = ROCHES[roche]["blocs"]
    dec = Vector((random.Random(m.nom).uniform(0, 50), 3.0, 9.0))
    for i, (p, n) in enumerate(zip(V, N)):
        h = Vector((n.x, n.y, 0))
        plat = h.length
        h = h.normalized() if plat > 1e-6 else h
        cel, crev = cellule((p.x, p.y, p.z * .7) if roche != "givre" else (p.x, p.y, p.z * .45), taille)
        d = n * (relief * cel - joint * crev + .28 * noise.noise(p * .55 + dec) + .5 * noise.noise(p * .2 + dec))
        d += h * st.recul(p.z + .9 * noise.noise(p * .09)) * min(1, plat * 1.3)
        d += h * evase * max(0.0, 1 - max(0.0, p.z) / 3.5) ** 2 * plat
        q = p + d
        q.z = max(BAS, q.z)
        V[i] = q
    n_tri = sum(len(f) - 2 for f in F)
    V, F, _ = appliquer(V, F, "DECIMATE", ratio=min(1.0, cible / n_tri), use_collapse_triangulate=True)
    verser(m, roche, V, F)
    return V


def verser(m, roche, V, F):
    """Partage la peau entre la roche et sa couverture (mousse, neige) selon la pente."""
    couv = ROCHES[roche]["couv"]
    lots = {"Rock": []}
    dessus = set()
    for f in F:
        cle = "Rock"
        if couv:
            n = (V[f[1]] - V[f[0]]).cross(V[f[2]] - V[f[0]])
            c = sum((V[i] for i in f), Vector()) / len(f)
            if n.length > 1e-9 and n.normalized().z > couv[4] + .14 * noise.noise(c * .25) and c.z > 1.0:
                cle = couv[0]
                dessus.update(f)
        lots.setdefault(cle, []).append(f)
    if couv:
        V = [v + Vector((0, 0, .14)) if i in dessus else v for i, v in enumerate(V)]
    for cle, fs in lots.items():
        num = {}
        for f in fs:
            for i in f:
                num.setdefault(i, len(num))
        if fs:
            m.ajoute(cle, [tuple(V[i]) for i in num], [tuple(num[i] for i in f) for f in fs])


def boites(m, V, pas=4.0, k=.9):
    """Collisions : par tranche, une boîte orientée et sa sœur à 45 degrés, ajustées aux sommets."""
    P = np.array(V)
    haut = P[:, 2].max()
    n = max(1, round((haut - BAS) / pas))
    for j in range(n):
        z0, z1 = lerp(BAS, haut, j / n), lerp(BAS, haut, (j + 1) / n)
        Q = P[(P[:, 2] >= z0 - .4) & (P[:, 2] <= z1 + .4), :2]
        if len(Q) < 6:
            continue
        _, vec = np.linalg.eigh(np.cov((Q - Q.mean(0)).T))
        a0 = math.atan2(vec[1, 1], vec[0, 1])
        for a, kk in ((a0, k), (a0 + math.pi / 4, k * .86)):
            u, v = np.array((math.cos(a), math.sin(a))), np.array((-math.sin(a), math.cos(a)))
            pu, pv = np.percentile(Q @ u, (4, 96)), np.percentile(Q @ v, (4, 96))
            c = u * pu.mean() + v * pv.mean()
            t = ((pu[1] - pu[0]) * kk, (pv[1] - pv[0]) * kk)
            if min(t) > .8:
                m.col((float(c[0]), float(c[1]), float((z0 + z1) / 2)), (float(t[0]), float(t[1]), float(z1 - z0)), math.degrees(a))


def debris(m, roche, n, rayon, taille=(1.2, 2.8), centre=(0, 0), ry=None):
    """Éboulis au pied : petits éclats à facettes."""
    for i in range(n if m.lod < 2 else 0):
        a = TAU * (i + m.u(-.3, .3)) / n
        t = m.u(*taille)
        c = (centre[0] + math.cos(a) * rayon * m.u(.9, 1.15), centre[1] + math.sin(a) * (ry or rayon) * m.u(.9, 1.15), t * .14)
        V, F = eclat(m.rng, c, (t, t * m.u(.7, 1.3), t * m.u(.55, .85)), m.u(0, 180), 6, .7, 1 if m.lod else 2)
        verser(m, roche, V, F)


def echelle(m):
    return (1.0, .3, .09)[m.lod]


def roche_libre(m, roche, groupes, cible, voxel, debris_=None, pas=4.0, evase=1.4):
    """Un ou plusieurs rochers : groupes = [liste d'éclats]."""
    st = Strates(m.nom, roche)
    total = sum(sum(max(1, sum(1 for _ in e[1])) for e in g) ** .5 for g in groupes)
    for g in groupes:
        part = sum(len(e[1]) for e in g) ** .5 / total
        V = masse(m, roche, g, max(40, cible * part * echelle(m)), voxel * (1, 1.2, 1.6)[m.lod], st, evase)
        boites(m, V, pas)
    if debris_:
        debris(m, roche, *debris_)
    m.post["Rock"] = peinture(st, roche, lambda x, y, z: Vector((x, y, z)))


def E(m, c, t, rz=0.0, cuts=8, carre=.7, incl=(0, 0)):
    return eclat(m.rng, c, t, rz, cuts, carre, 4, incl)


# ================================================================================================ blocs, amas, aiguilles, dalles
FORMES_BLOC = dict(
    calcaire=[((0, 0, 4.5), (18, 14, 15), 10), ((5, -2, 9.0), (10, 9, 9), -25), ((-7, 3, 2.0), (9, 8, 8), 35)],
    gres=[((0, 0, 3.0), (17, 14, 12), 0), ((1, .5, 10.0), (13, 11, 7), 18), ((-.5, 0, 14.5), (15, 12, 4.5), -8)],
    granit=[((0, 0, 4.0), (17, 15, 16), 20), ((7, 4, 2.0), (9, 8, 9), -15)],
    givre=[((0, 0, 4.0), (13, 12, 18), 30), ((5, 1, 2.5), (10, 8, 13), -20), ((-5, -2, 1.5), (9, 9, 9), 55)],
)
FORMES_AMAS = dict(
    calcaire=[[((-6, 0, 2), (11, 9, 9), 15)], [((4, 3, 1.5), (9, 10, 7), -30)], [((3, -5, .5), (7, 6, 5), 40)], [((10, -1, 0), (6, 5, 5), 5)]],
    gres=[[((-5, 1, 2), (10, 9, 8), 0), ((-5, 1, 7), (12, 10, 3), 12)], [((5, -1, 1), (8, 8, 6), 20), ((5, -1, 5), (9, 9, 2.6), -10)], [((2, 6, .5), (7, 6, 5), -35)]],
    granit=[[((-5, 0, 2), (11, 11, 10), 0)], [((5, 2, 1.5), (10, 9, 8.5), 25)], [((1, -6, .5), (8, 7, 6), -20)], [((-1, 3, 7), (7, 6.5, 5.5), 40)]],
    basalte=None,
    givre=[[((-5, 0, 2), (9, 8, 12), 15)], [((3, 2, 2), (8, 9, 9), -30)], [((4, -5, .5), (7, 6, 6), 40)], [((10, 0, 0), (5, 5, 6), 5)]],
)
for _r, _f in FORMES_BLOC.items():
    modele(f"rocher_{_r}_bloc", _r, "bloc", "Grand bloc isolé, pied évasé enterré de 3.", 2400)(
        lambda m, r=_r, f=_f: roche_libre(m, r, [[E(m, c, t, a, 9 if r == "givre" else 7, .9 if r == "givre" else .62 if r != "granit" else .8) for c, t, a in f]], 2400, .38,
                                          (7, 11.5, (1.2, 3.0), (0, 0), 9.5)))
for _r, _f in FORMES_AMAS.items():
    if _f:
        modele(f"rocher_{_r}_amas", _r, "amas", "Amas moyen de rochers serrés.", 2600)(
            lambda m, r=_r, f=_f: roche_libre(m, r, [[E(m, c, t, a, 8, .7 if r != "givre" else .95) for c, t, a in g] for g in f], 2500, .32,
                                              (8, 13, (.9, 2.2), (0, 0), 9), 3.0, 1.0))


@modele("rocher_calcaire_dalle", "calcaire", "dalle", "Grande dalle basculée sur un sabot, à longer ou à grimper.", 1600)
def dalle_calcaire(m):
    roche_libre(m, "calcaire", [[E(m, (0, 0, 4.0), (24, 14, 4.6), 0, 6, .4, (0, -17)), E(m, (6, 1, 1.0), (9, 10, 8), 25)], [E(m, (-9, -7, .5), (8, 6, 5), -20)]],
                1500, .34, (6, 13, (1.0, 2.4), (0, 0), 9), 3.0, .8)


@modele("rocher_granit_dalle", "granit", "dalle", "Dalle dressée et fendue, moussue sur le dessus.", 1600)
def dalle_granit(m):
    roche_libre(m, "granit", [[E(m, (-2.6, 0, 8), (6.5, 6, 24), 8, 6, .45, (0, -7))], [E(m, (3.4, .5, 6), (5, 5.5, 18), -12, 6, .45, (0, 9))], [E(m, (0, -3, .5), (13, 9, 6), 20)]],
                1500, .32, (6, 8, (1.0, 2.4)), 4.0, .9)


@modele("rocher_gres_aiguille", "gres", "aiguille", "Cheminée de grès aux chapeaux débordants.", 1800)
def aiguille_gres(m):
    g = [E(m, (0, 0, 1), (13, 12, 10), 0), E(m, (0, 0, 9), (8, 7.5, 12), 20), E(m, (.6, 0, 16), (9.5, 9, 4), -10, 7, .6), E(m, (.3, .3, 21), (6, 5.5, 10), 35),
         E(m, (.8, 0, 27), (4.6, 4.2, 8), 10), E(m, (.5, -.2, 32), (8.6, 7.6, 4.2), -20, 8, .6)]
    roche_libre(m, "gres", [g, [E(m, (8, 4, 1), (6, 5, 9), 25)]], 1800, .34, (6, 9.5, (1.0, 2.6)), 4.0, 1.0)


@modele("rocher_givre_aiguille", "givre", "aiguille", "Aiguilles de glace et de roche, neige sur les épaules.", 1800)
def aiguille_givre(m):
    g = [E(m, (0, 0, 2), (12, 11, 12), 15), E(m, (0, 0, 12), (7.5, 7, 18), 35, 9, 1.1, (3, -4)), E(m, (.8, 0, 24), (4.6, 4.2, 18), 10, 8, 1.4, (-3, 4)),
         E(m, (1.0, -.2, 32), (3.8, 3.5, 11), 50, 5, 1.5, (0, 4))]
    roche_libre(m, "givre", [g, [E(m, (6.5, -2, 5), (5, 5, 18), 25, 8, 1.3, (-4, 12))], [E(m, (-6, 3, 3), (5, 4.5, 13), -15, 8, 1.3, (0, -14))]],
                1800, .34, (7, 10, (1.0, 2.4)), 5.0, 1.0)


# ================================================================================================ arche et mesa
@modele("arche_gres", "gres", "arche", "Arche de grès : passage libre d'environ 20 de large et 19 de haut, axe du passage le long de Y.", 4000, True)
def arche(m):
    st = Strates(m.nom, "gres")
    pts = [(-18, -3, 14, 13), (-17.5, 4, 11.5, 11), (-16.5, 11, 9.5, 9.5), (-14.5, 18, 8.5, 9), (-10.5, 23.5, 8.5, 8.5), (-4.5, 26.5, 8, 7.5),
           (2, 27.5, 7.6, 7.5), (8.5, 25.5, 8.5, 8.5), (13.5, 20.5, 9, 9), (16.5, 13.5, 9.5, 9.5), (17.5, 6, 11, 10.5), (18.5, -2, 15, 13)]
    g = [E(m, (x, m.u(-.4, .4), z), (w, p, w * 1.02), m.u(-15, 15), 5, .7) for x, z, w, p in pts]
    for a, b in zip(pts, pts[1:]):
        x, z, w, p = [(u + v) / 2 for u, v in zip(a, b)]
        g.append(E(m, (x, 0, z), (w * .86, p * .9, w * .86), m.u(-20, 20), 4, .75))
    g += [E(m, (-21, 1, 2), (12, 11, 14), 30), E(m, (21, -1, 1), (11, 12, 11), -20), E(m, (-3, 0, 28.5), (16, 8.5, 4.5), 4, 6, .5)]
    masse(m, "gres", g, 3000 * echelle(m), .5 * (1, 1.2, 1.6)[m.lod], st, 1.6)
    debris(m, "gres", 6, 7.5, (1.2, 2.6), (-19, 0), 9), debris(m, "gres", 6, 7.5, (1.2, 2.6), (19, 0), 9)
    m.post["Rock"] = peinture(st, "gres", lambda x, y, z: Vector((x, y, z)))
    for a, b in zip(pts, pts[1:]):
        x0, z0, w0, p0 = a
        x1, z1, w1, p1 = b
        d = math.hypot(x1 - x0, z1 - z0)
        w, p = (w0 + w1) / 2 * .8, (p0 + p1) / 2 * .85
        for i in range(2):                                     # deux boîtes droites par tronçon
            t = .25 + .5 * i
            m.col((lerp(x0, x1, t), 0, lerp(z0, z1, t)), (max(abs(x1 - x0) / 2, w * .8), p, max(abs(z1 - z0) / 2, w * .72)))


def tambour(rng, cx, cy, z0, z1, r0, r1, n=13, ry=.82, rot=0.0, profil=None):
    """Prisme irrégulier fermé (base de mesa), avec la même silhouette à toutes les hauteurs."""
    R = profil or [rng.uniform(.82, 1.14) for _ in range(n)]
    n = len(R)
    V = [Vector((cx + math.cos(TAU * i / n + rot) * R[i] * r, cy + math.sin(TAU * i / n + rot) * R[i] * r * ry, z)) for z, r in ((z0, r0), (z1, r1)) for i in range(n)]
    F = [list(range(n))[::-1], list(range(n, 2 * n))] + [[i, (i + 1) % n, (i + 1) % n + n, i + n] for i in range(n)]
    return V, F


@modele("mesa_gres", "gres", "mesa", "Mesa de grès : talus, falaise à strates, corniche et dessus plat (z environ 36).", 4000, True)
def mesa(m):
    st = Strates(m.nom, "gres")
    R = [1.0, .9, 1.12, .95, .8, 1.05, 1.1, .86, 1.0, 1.14, .84, .98, 1.06]
    g = [tambour(m.rng, 0, 0, BAS, 8, 33, 24, profil=R), tambour(m.rng, 0, 0, 5, 31, 25, 22, profil=R), tambour(m.rng, .5, 0, 30, 36, 24, 23.4, profil=R),
         tambour(m.rng, 20, -13, BAS, 17, 9, 6.5, 9), tambour(m.rng, -23, 9, BAS, 25, 8, 5.5, 9), tambour(m.rng, -6, 3, 35, 39.5, 9, 7, 9)]
    V = masse(m, "gres", g, 3150 * echelle(m), .8 * (1, 1.15, 1.6)[m.lod], st, 2.0, .8)
    debris(m, "gres", 9, 36, (2.0, 4.0), (0, 0), 30)
    m.post["Rock"] = peinture(st, "gres", lambda x, y, z: Vector((x, y, z)))
    boites(m, V, 6.0, .92)


# ================================================================================================ falaises modulaires
LARG, FOND_Y = 40.0, 8.0


def doux(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


class StratesFalaise(Strates):
    """Bancs d'épaisseurs très inégales : quelques gros massifs entre des lits minces."""
    def __init__(self, graine, roche):
        super().__init__(graine, roche)
        r = random.Random(graine + "-bancs")
        self.z, self.off = [BAS - 4], []
        sens = 1
        while self.z[-1] < 60:
            self.z.append(self.z[-1] + r.choice((1.3, 1.8, 2.4, 4.5, 7.5, 9.0)) * r.uniform(.85, 1.15))
            sens = -sens
            self.off.append(self.relief * (sens * r.uniform(.35, 1.0)))
        self.ton = (self.ton * 4)[:len(self.off)]


# (x, demi-largeur, avancée, hauteur) des contreforts ; (x au milieu, pente, décalage des bancs) de la faille
COMPOSITIONS = dict(a=([(-9.0, 5.5, 4.2, 30.0), (8.5, 4.0, 3.0, 19.0)], (1.5, .3, 1.5)),
                    b=([(-12.0, 3.6, 2.8, 15.0), (0.5, 6.0, 4.6, 24.0), (12.5, 3.4, 3.4, 33.0)], (-6.5, -.24, -1.7)))
SEUIL_DESSUS = dict(Snow=.52, Moss=.50)


def falaise(m, roche, variante="a"):
    base = f"falaise_{roche}"                                    # tout ce qui touche les flancs est commun aux deux variantes
    st = StratesFalaise(base, roche)
    rg = random.Random(base + "-commun")
    contreforts, (xf, pf, saut) = COMPOSITIONS[variante]
    decale = dict(a=0.0, b=23.0)[variante]
    R = LARG / TAU
    taille, relief = ROCHES[roche]["blocs"]
    couv = ROCHES[roche]["couv"]
    incline = dict(a=.17, b=-.14)[variante]
    zr = random.Random(base + "-replats")
    replats = [(zr.uniform(8, 11), zr.uniform(1.4, 2.0)), (zr.uniform(18, 21), zr.uniform(1.6, 2.3)), (zr.uniform(27, 29), zr.uniform(.9, 1.4))]

    def rond(x, z):
        a = TAU * (x + LARG / 2) / LARG
        a = 0.0 if abs(a - TAU) < 1e-9 else a                    # les deux flancs tombent sur le même point
        return Vector((R * math.cos(a), R * math.sin(a), z))

    def poids(x):                                                # 0 à moins de 2 studs d'un flanc
        return doux((LARG / 2 - abs(x) - 2.0) / 4.5)

    def mele(f, x, *q):
        w = poids(x)
        u = f(-LARG / 2, 0.0, *q)
        return u if w <= 0 else lerp(u, f(x, decale, *q), w)

    def biais(x):                                                # bancs inclinés, décrochés par la faille
        w = doux((LARG / 2 - abs(x) - 2.0) / 6.0)
        return w * (incline * x + saut * doux((x - xf + .6) / 1.2))

    def relief_(x, d, z):
        p = rond(x, z) + Vector((d, d * .37, 0))
        q = p + Vector((noise.noise(p * .13), noise.noise(p * .13 + Vector((5, 1, 2))), 1.6 * noise.noise(p * .11 + Vector((2, 8, 4))))) * 3.2
        cel, crev = cellule((q.x, q.y, q.z * (.4 if roche == "givre" else .6)), taille * (1.0 + .45 * noise.noise(p * .09)))
        return -relief * 1.15 * cel + .65 * crev - .8 * noise.noise(p * .5) - 1.5 * noise.noise(p * .14) - .9 * noise.noise(q * .09)

    def masses(x, z):
        y = 0.0
        for xc, demi, av, haut in contreforts:
            d = abs(x - xc - .06 * (z - 10) - .9 * noise.noise(Vector((xc, z * .17, 2.0)))) / (demi * (1.15 - .4 * max(0.0, z) / haut))
            y -= 1.45 * av * doux((1 - d) * 2.6) * (1 - doux((z - haut + 1.0) / 2.0)) * (1 + .25 * max(0.0, 1 - z / 12))
        d = x - xf - pf * (z - 18) - 1.1 * noise.noise(Vector((z * .22, xf, 5.0)))
        return y + 5.5 * max(0.0, 1 - abs(d) / 2.6) * poids(x)

    def devant(x, z):
        """z = hauteur du banc, avant inclinaison."""
        y = -3.6 + mele(relief_, x, z) + masses(x, z) * (1 if poids(x) > 0 else 0)
        y += .05 * max(0, z) - st.recul(z) * 1.5 - 3.0 * max(0.0, 1 - max(0.0, z) / 7.0) ** 1.6
        for zt, pas in replats:
            y += pas * doux((z - zt + .25) / .5) - pas * .5
        return max(-13.0, min(FOND_Y - 4, y))

    def sommet(x):
        h = mele(lambda u, d: 36.5 + 4.5 * noise.noise(rond(u, 3.0) * .22 + Vector((d, 0, 0))) + 1.6 * cellule(rond(u, 0) + Vector((d, 0, 0)), 8.0)[0], x)
        for xc, demi, _, haut in contreforts:
            if haut > 28:
                h += 2.6 * doux((1 - abs(x - xc) / (demi * 1.3)) * 1.6) * poids(x)
        return h - 3.5 * max(0.0, 1 - abs(x - xf - pf * 18) / 3.0) * poids(x)

    def decal_z(x):
        return mele(lambda u, d: 1.1 * noise.noise(rond(u, 11.0) * .2 + Vector((d, 0, 0))), x) + biais(x)

    def haut_(x, z, H, off):
        if z <= BAS:
            return BAS
        u = z + off * max(0.0, min(1.0, z / 6))
        return lerp(u, H, max(0.0, min(1.0, (z - 24) / 10.0)))

    nx = (36, 20, 10)[m.lod]
    X = [-LARG / 2] + [-LARG / 2 + LARG * i / nx + rg.uniform(-.25, .25) * LARG / nx for i in range(1, nx)] + [LARG / 2]
    nz = (25, 14, 8)[m.lod]
    Z = sorted({BAS} | {lerp(BAS, 34.0, i / nz) for i in range(1, nz + 1)})
    if not m.lod:                                                # rangs serrés sur les ressauts
        serres = [zt for zt, _ in replats]
        for b in st.z:
            if 1 < b < 32 and all(abs(b - q) > 1.6 for q in serres):
                serres.append(b)
        for b in sorted(serres):
            Z = [z for z in Z if abs(z - b) > .65 or abs(abs(z - b) - .25) < 1e-6] + [b - .25, b + .25]
            Z.sort()
    ny = (5, 3, 2)[m.lod]
    cols = []
    for x in X:
        H, col, off = sommet(x), [(x, FOND_Y, BAS)], decal_z(x)
        face = [(x, devant(x, z), haut_(x, z, H, off)) for z in Z]
        y0 = face[-1][1]
        col.append((x, FOND_Y, H - 1.5))
        for j in range(ny - 1, 0, -1):                           # dessus, de l'arrière vers l'arête
            t = j / ny
            y = lerp(y0, FOND_Y, t)
            bosse = mele(lambda u, d: noise.noise(rond(u, y) * .3 + Vector((d, 0, 0))), x)
            col.append((x, y, H + 1.3 * bosse * math.sin(math.pi * t) + 1.0 * math.sin(math.pi * t)))
        cols.append(col + face[::-1])
    k = len(cols[0])
    V = [Vector(p) for c in cols for p in c]
    F = [[i * k + j, (i + 1) * k + j, (i + 1) * k + (j + 1) % k, i * k + (j + 1) % k] for i in range(nx) for j in range(k)]
    caps = [[j for j in range(k)], [nx * k + j for j in range(k)][::-1]]
    c = sum(V, Vector()) / len(V)
    vol = 0.0
    for f in F + caps:
        for a, b in zip(f[1:], f[2:]):
            vol += (V[f[0]] - c).dot((V[a] - c).cross(V[b] - c))
    if vol < 0:
        F = [f[::-1] for f in F]
        caps = [f[::-1] for f in caps]
    T = [t for f in F for t in ((f[0], f[1], f[2]), (f[0], f[2], f[3]))]
    if couv:
        champ = pente_lissee(V, T, nx, k)
        for i in range(len(V)):
            col, j = i // k, i % k
            p = rond(X[col], V[i].z)
            champ[i] += .16 * noise.noise(p * .55) + .12 * noise.noise(p * 1.4) - SEUIL_DESSUS[couv[0]]
            if j <= 1 or V[i].z < 2.0:                           # ni au dos, ni au ras du sol
                champ[i] = -1.0
        V, rock, dessus = decouper(V, T, champ, LARG / 2)
    else:
        rock, dessus = T, []
    for cle, fs in (("Rock", rock), (couv[0] if couv else "Rock", dessus)):
        num = {}
        for f in fs:
            for i in f:
                num.setdefault(i, len(num))
        if fs:
            m.ajoute(cle, [tuple(V[i]) for i in num], [tuple(num[i] for i in f) for f in fs])
    for x, cap, sens in ((-LARG / 2, caps[0], -1), (LARG / 2, caps[1], 1)):   # flancs, cachés quand deux modules se touchent
        tri = B.decoupe([(V[i].y, V[i].z) for i in cap])         # oreilles : la face est très creuse
        m.ajoute("Rock", [tuple(V[i]) for i in cap], [t if sens > 0 else t[::-1] for t in tri])

    def banc(x, z):
        return z - decal_z(x) * max(0.0, min(1.0, z / 6)) if z < 25 else z - decal_z(x) * .4

    def creux(x, y, z):
        zb = banc(x, z)
        d = devant(x, zb)
        e = (devant(x, zb + 1.2) + devant(x, zb - 1.2)) / 2
        f = max(0.0, 1 - abs(x - xf - pf * (zb - 18)) / 1.6) * poids(x)
        return (lerp(1.0, .74, max(0.0, min(1.0, (d - e) / 1.6))) if y < d + 1 else 1.0) * (1 - .42 * min(1.0, f * 1.6))
    m.post["Rock"] = peinture(st, roche, lambda x, y, z: rond(x, z) + Vector((0, 0, y * .3)), creux, banc)
    for i in range(8):
        a, b = -LARG / 2 + 5 * i, -LARG / 2 + 5 * (i + 1)
        for z0, z1 in ((BAS, 6), (6, 15), (15, 24), (24, min(sommet(a), sommet(b), sommet((a + b) / 2)))):
            ys = sorted(devant(lerp(a, b, u), banc(lerp(a, b, u), lerp(z0, z1, v))) for u in (.2, .5, .8) for v in (.2, .5, .8))
            y = ys[4]
            m.col(((a + b) / 2, (y + FOND_Y) / 2, (z0 + z1) / 2), (b - a, FOND_Y - y, z1 - z0))
    for i in range(5 if m.lod < 2 else 0):                       # éboulis, sans dépasser des flancs
        t = m.u(1.6, 3.8)
        x = -15 + 30 * (i + m.u(.0, 1.0)) / 5
        Vd, Fd = eclat(m.rng, (x, devant(x, 1.0) - m.u(.2, 1.6), t * .12), (t, t * m.u(.7, 1.2), t * .7), m.u(0, 180), 6, .7, 1 if m.lod else 2)
        m.ajoute("Rock", [tuple(v) for v in Vd], [tuple(f) for f in Fd])


def pente_lissee(V, T, nx, k):
    """Composante verticale de la normale par sommet, lissée le long du banc ; les deux flancs comptent pour une seule colonne."""
    def cle(i):
        return (i // k % nx) * k + i % k
    N = {}
    for a, b, c in T:
        n = (V[b] - V[a]).cross(V[c] - V[a])
        for i in (a, b, c):
            N[cle(i)] = N.get(cle(i), Vector()) + n
    nz = {i: (n.normalized().z if n.length > 1e-9 else 0.0) for i, n in N.items()}
    out = []
    for i in range(len(V)):
        col, j = i // k % nx, i % k
        out.append(.56 * nz[col * k + j] + .22 * nz[(col - 1) % nx * k + j] + .22 * nz[(col + 1) % nx * k + j])
    return out


def decouper(V, T, champ, flanc, mini=12):
    """Coupe les triangles le long de champ = 0 (bord continu, sans escalier) et rend les îlots trop petits à la roche."""
    V = list(V)
    coupes, rock, dessus = {}, [], []

    def coupe(a, b):
        cle = (min(a, b), max(a, b))
        if cle not in coupes:
            u, v = cle
            t = max(.12, min(.88, champ[u] / (champ[u] - champ[v])))
            coupes[cle] = len(V)
            V.append(V[u].lerp(V[v], t))
        return coupes[cle]
    for tri in T:
        dedans = [champ[i] > 0 for i in tri]
        if all(dedans) or not any(dedans):
            (dessus if dedans[0] else rock).append(tri)
            continue
        r = next(r for r in range(3) if dedans[r] != dedans[(r + 1) % 3] and dedans[r] != dedans[(r + 2) % 3])
        a, b, c = tri[r], tri[(r + 1) % 3], tri[(r + 2) % 3]        # a est seul de son côté
        ab, ac = coupe(a, b), coupe(a, c)
        (dessus if dedans[r] else rock).append((a, ab, ac))
        (rock if dedans[r] else dessus).extend(((ab, b, c), (ab, c, ac)))
    pt = lambda i: (round(V[i].x, 3), round(V[i].y, 3), round(V[i].z, 3))
    aretes = {}
    for n, t in enumerate(dessus):
        for i in range(3):
            aretes.setdefault(frozenset((pt(t[i]), pt(t[(i + 1) % 3]))), []).append(n)
    voisins = [[] for _ in dessus]
    for q in aretes.values():
        for a in q:
            voisins[a] += [b for b in q if b != a]
    vu, garde = set(), []
    for n in range(len(dessus)):
        if n in vu:
            continue
        ilot, pile = [], [n]
        vu.add(n)
        while pile:
            a = pile.pop()
            ilot.append(a)
            for b in voisins[a]:
                if b not in vu:
                    vu.add(b)
                    pile.append(b)
        bord = any(abs(abs(V[i].x) - flanc) < 1e-3 for a in ilot for i in dessus[a])    # jamais au raccord : a et b doivent s'accorder
        (garde if len(ilot) >= mini or bord else rock).extend(dessus[a] for a in ilot)
    return V, rock, garde


def orgues(m, roche, cellules, joints=True):
    """Orgues de basalte : (x, y, rayon, hauteur, bas, limite de x) par colonne."""
    for x, y, r, h, bx in cellules:
        n = 4 if m.lod == 2 else 6
        rot = math.pi / 6 + m.u(-.09, .09)
        anneaux = [(BAS, 1.08), (min(2.0, h * .2), 1.0)]
        if not m.lod and joints and h > 9:
            zj = m.u(h * .3, h * .75)
            anneaux += [(zj - .25, 1.0), (zj, .86), (zj + .25, .99)]
        anneaux += [(h - .35, .99), (h, .84)] if m.lod < 2 else [(h, .98)]
        if m.lod == 1:
            anneaux = [(BAS, 1.06), (h, .95)]
        px, py = m.u(-.16, .16), m.u(-.16, .16)                  # tête cassée de biais
        V = []
        for j, (z, k) in enumerate(anneaux):
            for i in range(n):
                dx, dy = math.cos(TAU * i / n + rot) * r * k, math.sin(TAU * i / n + rot) * r * k
                zz = z + (dx * px + dy * py if j >= len(anneaux) - 2 and j else 0)
                V.append((x + dx, y + dy, zz))
        na = len(anneaux)
        F = [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(na - 1) for i in range(n)]
        F += [tuple(range(n))[::-1], tuple(range((na - 1) * n, na * n))]
        if not bx or (x - r * 1.2 > -bx and x + r * 1.2 < bx):
            m.ajoute("Rock", V, F)
            continue
        coupee(m, V, F, bx)


def coupee(m, V, F, bx):
    """Colonne recoupée net aux deux flancs du module, bouchée."""
    bm = bmesh.new()
    vs = [bm.verts.new(v) for v in V]
    for f in F:
        bm.faces.new([vs[i] for i in f])
    for x, s in ((-bx, -1), (bx, 1)):
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(x, 0, 0), plane_no=(s, 0, 0), clear_outer=True)
        bords = [e for e in bm.edges if e.is_boundary]
        if bords:
            bmesh.ops.holes_fill(bm, edges=bords, sides=0)
    if len(bm.faces) >= 4:
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        bm.verts.index_update()
        m.ajoute("Rock", [tuple(v.co) for v in bm.verts], [tuple(v.index for v in f.verts) for f in bm.faces])
    bm.free()


def peindre_orgues(m, graine=None):
    st = Strates(graine or m.nom, "basalte")
    r = random.Random((graine or m.nom) + "-fut")
    tons = [r.uniform(.72, 1.0) for _ in range(64)]

    def extra(x, y, z):
        return tons[int((x * 3.1 // 7.3 + y * 2.7 // 6.1 * 9)) % 64]
    m.post["Rock"] = peinture(st, "basalte", lambda x, y, z: Vector((abs(x), y, z)), extra)


def paquet(m, centre, pas, rayon, hauteur, xy=(1.0, 1.0)):
    """Colonnes en nid d'abeille dans une ellipse ; hauteur(d) selon la distance au centre (0..1)."""
    out = []
    n = int(rayon / pas) + 2
    for j in range(-n, n + 1):
        for i in range(-n, n + 1):
            x, y = (i + (j % 2) * .5) * pas, j * pas * .866
            d = math.hypot(x / xy[0], y / xy[1]) / rayon
            if d <= 1:
                out.append((centre[0] + x, centre[1] + y, pas * .57, max(1.0, hauteur(d) + m.u(-1.8, 1.8)), None))
    return out


def eboulis_orgues(m, n, rayon):
    for i in range(n if m.lod < 2 else 0):
        a = TAU * (i + m.u(-.3, .3)) / n
        c = Vector((math.cos(a) * rayon, math.sin(a) * rayon * .8, .5))
        d = Vector((-math.sin(a), math.cos(a), m.u(-.2, .2))).normalized() * m.u(1.2, 2.4)
        rr = m.u(.8, 1.4)
        s = d.orthogonal().normalized()
        q = d.normalized().cross(s)
        V = [tuple(c + d * e + (s * math.cos(TAU * k / 6) + q * math.sin(TAU * k / 6)) * rr) for e in (-1, 1) for k in range(6)]
        m.ajoute("Rock", V, [(k, (k + 1) % 6, (k + 1) % 6 + 6, k + 6) for k in range(6)] + [tuple(range(6))[::-1], tuple(range(6, 12))])


@modele("rocher_basalte_bloc", "basalte", "bloc", "Gerbe d'orgues basaltiques en gradins.", 2400)
def bloc_basalte(m):
    pas = (2.7, 2.7, 4.2)[m.lod]
    C = paquet(m, (0, 0), pas, 9.0, lambda d: 17 - 13 * d ** 1.4, (1.1, .9))
    orgues(m, "basalte", C)
    eboulis_orgues(m, 9, 11.0)
    peindre_orgues(m)
    m.col((0, 0, 1.5), (18, 12, 9)), m.col((0, 0, 9), (11, 8, 8)), m.col((0, 0, .5), (12, 15, 7))


@modele("rocher_basalte_amas", "basalte", "amas", "Trois paquets d'orgues bas, marches naturelles.", 2600)
def amas_basalte(m):
    pas = (2.5, 2.5, 3.8)[m.lod]
    for c, r, h in (((-6, 0), 6.0, 9.0), ((5, 3), 5.0, 6.0), ((3, -6), 4.0, 3.5)):
        orgues(m, "basalte", paquet(m, c, pas, r, lambda d, h=h: h * (1 - .45 * d)), False)
        m.col((c[0], c[1], (h * .7 + BAS) / 2), (r * 1.7, r * 1.35, h * .7 - BAS))
    eboulis_orgues(m, 10, 11.5)
    peindre_orgues(m)


@modele("rocher_basalte_aiguille", "basalte", "aiguille", "Faisceau d'orgues dressé.", 1800)
def aiguille_basalte(m):
    pas = (2.3, 2.3, 3.5)[m.lod]
    orgues(m, "basalte", paquet(m, (0, 0), pas, 5.2, lambda d: 36 - 27 * d ** 1.2))
    eboulis_orgues(m, 7, 7.5)
    peindre_orgues(m)
    m.col((0, 0, 4), (9, 8, 14)), m.col((0, 0, 17), (6, 5.5, 12)), m.col((0, 0, 28), (3.5, 3.5, 10))


def falaise_basalte(m, variante="a"):
    n = (13, 13, 6)[m.lod]
    pas = LARG / n
    rg = random.Random("falaise_basalte-h")
    rv = random.Random(f"falaise_basalte-{variante}")
    H = [[34 + 5 * math.sin(TAU * i / n * 2 + j) + rg.uniform(-3, 3) for i in range(n)] for j in range(5)]
    Y = [[rg.uniform(-.7, .7) for i in range(n)] for j in range(5)]
    K = [[rg.uniform(.45, 1.3) for i in range(n)] for j in range(5)]
    if variante == "b":                                          # deux avant-corps et une brèche, loin des flancs
        for j in range(5):
            for i in range(n):
                x = -LARG / 2 + pas * (i + .5)
                if abs(x) < 14:
                    H[j][i] = 27 + 13 * math.exp(-((x + 7) / 4) ** 2) + 9 * math.exp(-((x - 9) / 3) ** 2) - 9 * math.exp(-((x - 2) / 3) ** 2) + rv.uniform(-3, 3)
                    K[j][i] = rv.uniform(.5, 1.5)
                    Y[j][i] = rv.uniform(-.8, .8) - (1.0 if -11 < x < -3 else 0)
    C = []
    for j, (y, k) in enumerate(((-7.6, .28), (-5.0, .6), (-2.3, 1.0), (.4, 1.03), (3.1, 1.06))):
        for i in range(n):
            h = min(44.0, H[j][i] * k * (K[j][i] if j < 2 else 1))
            x = -LARG / 2 + pas * (i + .5) + (j % 2) * pas * .5
            yy = y + Y[j][i]
            if x > LARG / 2 - .01:
                x -= LARG
            xs = [x] + ([x - LARG] if x + pas * .6 > LARG / 2 else []) + ([x + LARG] if x - pas * .6 < -LARG / 2 else [])
            C += [(q, yy, pas * .6, h, LARG / 2, f"{j}-{i}" + ("" if abs(x) > 14 else variante)) for q in xs]
    garde = m.rng
    for x, y, r, h, bx, graine in C:
        m.rng = random.Random(f"orgue-{graine}-{m.lod}")
        orgues(m, "basalte", [(x, y, r, h, bx)])
    m.rng = garde
    m.bx("Rock", -LARG / 2, 2.6, BAS, LARG, FOND_Y - 2.6, 23.0 - BAS)
    peindre_orgues(m, "falaise_basalte")
    for i in range(8):
        x = -20 + 5 * i
        q = min(n - 1, int((x + 2.5 + 20) / pas))
        for y0, y1, j in ((-8.5, -5.8, 0), (-5.8, -3.6, 1), (-3.6, FOND_Y, 2)):
            h = H[j][q] * (.28, .55, .94)[j]
            m.col((x + 2.5, (y0 + y1) / 2, (BAS + h) / 2), (5.0, y1 - y0, h - BAS))


for _r in ("basalte", "calcaire", "gres", "granit", "givre"):
    for _v in ("a", "b"):
        _n = f"falaise_{_r}" + ("_b" if _v == "b" else "")
        _fn = (lambda m, v=_v: falaise_basalte(m, v)) if _r == "basalte" else (lambda m, r=_r, v=_v: falaise(m, r, v))
        modele(_n, _r, "falaise", "Module de falaise 40 de large, façade vers -Y ; raccords x = -20 et +20 communs à `a` et `_b` : les alterner.", 5200, True,
               longueur=LARG, raccords=[[-20, 0, 0], [20, 0, 0]], variante=_v)(_fn)


# ================================================================================================ export
def arr(v, n=2):
    return [round(float(x), n) for x in v]


def produire(seuls):
    os.makedirs(SORTIE, exist_ok=True)
    anciens = {x["nom"]: x for x in O.lire_manifeste().get("modeles", [])}
    for r in MODELES:
        nom = r["nom"]
        if seuls and not any(s in nom for s in seuls):
            continue
        T = teintes(r["roche"])
        f = os.path.join(SORTIE, nom + ".glb")
        m, tri, bo = B.exporter(nom, r["fn"], dict(T), f, prof=-BAS)
        mn, mx = bo
        e = dict(nom=nom, type=r["type"], roche=r["roche"], fichier=nom + ".glb", facade="-Y", visitable=False, triangles=dict(total=sum(tri.values()), **tri),
                 taille=arr([mx[i] - mn[i] for i in range(3)]), emprise=dict(min=arr(mn), max=arr(mx)), couleurs_defaut={k: list(m.mailles[k][3]) for k in tri},
                 couleurs_moyennes={k: list(m.mailles[k][4]) for k in tri}, matieres={k: m.mat_piece[k][0] for k in tri},
                 textures={k: "RF_" + m.mat_piece[k][1] for k in tri if m.mat_piece[k][1]}, biomes=ROCHES[r["roche"]]["biomes"], notes=r["notes"],
                 collisions=[dict(centre=arr(c), taille=arr(s), rot_z=round(math.degrees(rz), 2), pente=round(math.degrees(p), 2)) for c, s, rz, p in m.collisions])
        e.update(r["plus"])
        ko = os.path.getsize(f) // 1024
        e["lod"], lods = [], []
        for n in (1, 2) if r["lod2"] else (1,):
            g = f"{nom}_LOD{n}.glb"
            _, tl, _ = B.exporter(nom, r["fn"], dict(T), os.path.join(SORTIE, g), n, None, {p: m.mailles[p][3] for p in tri}, prof=-BAS)
            e["lod"].append(dict(fichier=g, triangles=sum(tl.values())))
            lods.append(sum(tl.values()))
        anciens[nom] = e
        print(f"MODELE {nom:26s} {sum(tri.values()):5d} {tri} LOD {lods} {ko:4d} Ko {e['taille']} {len(m.collisions)}col ouverts={m.ouverts}", flush=True)
    d = dict(version=1, domaine=DOMAINE, unite="1 unité = 1 stud, Z haut, façade vers -Y (GLB : Y haut, façade vers +Z). z = 0 au sol ; le pied descend à -3.",
             angles="degres", rotation="rot_z tourne autour de la verticale.", couleurs="Couleur vue = couleurs_defaut de la pièce x couleur de sommet (COLOR_0, sRGB direct).",
             modeles=[anciens[r["nom"]] for r in MODELES if r["nom"] in anciens])
    with open(os.path.join(SORTIE, "manifeste.json"), "w", encoding="utf-8") as f:
        json.dump(d, f, indent=1, ensure_ascii=False)


# ================================================================================================ planche
class Vue:
    def __init__(self):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.d = {e["nom"]: e for e in O.lire_manifeste()["modeles"]}

    def poser(self, nom, x=0, y=0, z=0, rz=0):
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
                o.data.materials.append(O.matiere_blender(p, (tuple(e["couleurs_defaut"][p]), e["matieres"][p], tex[3:] if tex else None), False, True))
            if not o.parent:
                o.matrix_world = M @ o.matrix_world

    def temoin(self, x, y, z=0.0):
        m = O.Modele("temoin", {"_ao": 0})
        m.tour("AccentB", [(.5, 0), (.8, 1.7), (1.0, 3.6), (.55, 4.1), (.35, 4.25), (.62, 4.6), (.65, 5.1), (.3, 5.5)], 12, 0, 0, 0)
        m.finir()
        O.poser("temoin", O.vers_meshes(m), Matrix.Translation((x, y, z)))


def famille(r):
    def case(v):
        v.poser(f"rocher_{r}_bloc", -30, 0)
        v.poser(f"rocher_{r}_amas", 2, -3)
        v.poser(next(n for n in v.d if n in (f"rocher_{r}_aiguille", f"rocher_{r}_dalle")), 30, 2)
        v.temoin(-17, -9), v.temoin(17, -9)
        return (-24, -80, 27), (0, 0, 9), 38
    return case


def mur(r):
    def case(v):
        for i in (-1, 0, 1):
            v.poser(f"falaise_{r}" + ("_b" if i == 0 else ""), i * 40, 0)
        v.temoin(-8, -17), v.temoin(16, -15)
        return (-44, -88, 25), (3, 0, 17), 38
    return case


def c_arche(v):
    v.poser("arche_gres"), v.temoin(-3, -3), v.temoin(25, -12)
    return (-28, -70, 16), (0, 0, 13), 40


def c_mesa(v):
    v.poser("mesa_gres"), v.temoin(-10, -36)
    return (-58, -112, 40), (0, 0, 14), 42


CASES = [famille(r) for r in ROCHES] + [c_arche] + [mur(r) for r in ROCHES] + [c_mesa]
SOLS = [(132, 146, 90), (206, 166, 110), (78, 70, 68), (96, 108, 70), (214, 222, 232)]


def planche():
    lw, lh, ncol = 520, 340, 3
    os.makedirs(BROUILLON, exist_ok=True)
    ordre = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]
    f = [os.path.join(BROUILLON, f"case_{i}.png") for i in ordre]
    choix = [int(k) for k in ARGS[ARGS.index("--cases") + 1].split(",")] if "--cases" in ARGS else ordre
    for i in choix:
        v = Vue()
        cam, cible, foc = CASES[i](v)
        O.ciel(False)
        sol = SOLS[i % 6] if i % 6 < 5 else SOLS[1]
        O.sol("Terre", sol, tex="terre")
        O.rendre(f[i], cam, cible, foc, (lw, lh), 10)
    if not all(os.path.exists(q) for q in f):
        return
    lignes = len(CASES) // ncol
    T = np.full((lignes * lh, ncol * lw, 4), 1, "f")
    for i, q in enumerate(f):
        im = bpy.data.images.load(q)
        a = np.empty(lw * lh * 4, "f")
        im.pixels.foreach_get(a)
        y = (lignes - 1 - i // ncol) * lh
        T[y:y + lh, (i % ncol) * lw:(i % ncol + 1) * lw] = a.reshape(lh, lw, 4)
    s = bpy.data.images.new("planche", ncol * lw, lignes * lh)
    s.pixels.foreach_set(T.ravel())
    s.filepath_raw, s.file_format = os.path.join(O.APERCU, DOMAINE + ".png"), "PNG"
    s.save()
    print("PLANCHE", s.filepath_raw)


if "--planche" in ARGS:
    planche()
else:
    produire(ARGS[ARGS.index("--only") + 1].split(",") if "--only" in ARGS else None)
