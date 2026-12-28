"""Ruines, épaves, armes plantées et vestiges géants (demande 28) : Cimetière des Nefs, Dix Mille Lances, Champ des Géants.

Usage (depuis la racine) :
    sh tools/blender/file4.sh art/blender/carte/ruines_champs.py -- [--only a,b]          GLB, LOD et manifeste
    sh tools/blender/file4.sh art/blender/carte/ruines_champs.py -- --planche [--cases 0,3] [--petit]
    sh tools/blender/file4.sh tools/blender/controle_studio.py -- ruines_champs

S'appuie sur brechemoulin_outils.py (lu seulement). Coque reprise de navires.py, éclats de rochers_regions.py.
Façade -Y, sol à z = 0, parties enterrées jusqu'à -4.
"""
import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
import bmesh  # noqa: E402
import numpy as np  # noqa: E402
import brechemoulin_outils as B  # noqa: E402
from mathutils import Matrix, Vector, noise  # noqa: E402

O = B.O
DOMAINE = "ruines_champs"
B.DOMAINE = O.DOMAINE = DOMAINE
SORTIE = B.SORTIE = O.SORTIE = os.path.join(O.ART, "export", "carte", DOMAINE)
BROUILLON = B.BROUILLON = O.BROUILLON = "/tmp/claude-0/s/466780341681/scratchpad/ruines_champs"
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
lerp, TAU = B.lerp, math.tau
PROF = 4.0

_C = dict(
    Bois=dict(Chene=(128, 100, 74), CheneB=(150, 122, 92), CheneC=(100, 78, 60), Gris=(146, 134, 116), Hampe=(112, 82, 54), Corde=(170, 146, 106), Cuir=(108, 74, 52)),
    Fer=dict(Fer=(118, 116, 116), FerB=(146, 146, 148), FerS=(84, 80, 82), Rouille=(146, 86, 52)),
    Pierre=dict(Pierre=(158, 150, 136), PierreB=(176, 168, 150), PierreC=(132, 126, 118), Roche=(124, 118, 110)),
    Toile=dict(Toile=(186, 172, 144), ToileR=(148, 66, 52), ToileB=(84, 96, 112)),
    Sol=dict(Sable=(198, 172, 128), Terre=(132, 108, 76)),
    Os=dict(Os=(214, 204, 178)),
)
TEINTES = {k: (v, p) for p, d in _C.items() for k, v in d.items()}
TEINTES.update(_matieres=dict(Bois=("Wood", "bois"), Fer=("Metal", "metal_martele"), Pierre=("Slate", "pierre_lisse"), Toile=("Fabric", "torchis"),
                              Sol=("Sand", "terre"), Os=("Limestone", "pierre_lisse")), _mousse=0.0, _usure=.8, _ao=.55)
O.MOUSSE, O.HUMIDE = (110, 112, 84), (120, 112, 94)

# pied des objets selon le lieu : couleur et hauteur (sel sur la côte, poussière dans la steppe, mousse aux Confins)
PIEDS = dict(nefs=((214, 210, 194), 3.4, .55), lances=((172, 146, 104), 2.2, .5), geants=((92, 112, 62), 4.5, .7))

MODELES = []


def modele(nom, lieu, type_, notes, lod2=False, **plus):
    def deco(fn):
        MODELES.append(dict(nom=nom, lieu=lieu, fn=fn, type=type_, notes=notes, lod2=lod2, plus=plus))
        return fn
    return deco


def borne(a, lo=0.0, hi=1.0):
    return max(lo, min(hi, a))


# ================================================================================================ usure aux sommets
class Ruine(B.Modele):
    lieu = "nefs"

    def _peindre(self, ilots, couleurs):
        r = super()._peindre(ilots, {})
        pc, ph, pk = PIEDS[self.lieu]
        for p, (P, F, C, coul, _) in list(self.mailles.items()):
            V = np.array(P)
            A = C * np.array(coul, float)
            T = np.array(F)
            fn = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]])
            N = np.zeros_like(V)
            vois = np.zeros_like(V)
            nb = np.zeros(len(V))
            for i in range(3):
                np.add.at(N, T[:, i], fn)
                for j in (1, 2):
                    np.add.at(vois, T[:, i], V[T[:, (i + j) % 3]])
                    np.add.at(nb, T[:, i], 1)
            N /= np.linalg.norm(N, axis=1)[:, None] + 1e-9
            d = V - vois / np.maximum(nb, 1)[:, None]
            conv = np.clip((d * N).sum(1) / (np.linalg.norm(d, axis=1) + 1e-6), -1, 1) * np.clip(np.linalg.norm(d, axis=1) * 3, 0, 1)
            for i, q in enumerate(V):
                v = Vector(q)
                c = A[i]
                n1 = noise.noise(v * .33 + Vector((9, 2, 4)))
                k = 1.0
                if p == "Fer":
                    coulure = noise.noise(Vector((v.x * 1.1, v.y * 1.1, v.z * .14))) + .35 * noise.noise(v * .9)
                    plaque = noise.noise(v * .28 + Vector((1, 7, 3)))
                    t = borne(max((coulure - .02) * 2.4, (plaque - .08) * 2.6))
                    rouille = np.array((150, 82, 44)) if noise.noise(v * 1.7) < .1 else np.array((106, 60, 40))
                    c = c * (1 - .88 * t) + rouille * .88 * t
                    k = 1 + .45 * max(0, conv[i]) - .2 * max(0, -conv[i])
                elif p == "Bois":
                    fil = noise.noise(Vector((v.x * .5, v.y * 2.2, v.z * 2.2)))
                    gris = borne((n1 - .05) * 2.0) * .55
                    c = c * (1 - gris) + np.array((150, 142, 126)) * gris
                    k = 1 + .16 * fil + .28 * max(0, conv[i]) - .22 * max(0, -conv[i])
                elif p in ("Pierre", "Os"):
                    k = 1 + .34 * max(0, conv[i]) - .35 * max(0, -conv[i]) + .10 * noise.noise(v * .8)
                    coul_h = borne((noise.noise(Vector((v.x * .9, v.y * .9, v.z * .13))) - .12) * 2.0) * .28   # coulures sombres
                    c = c * (1 - coul_h)
                    if self.lieu == "geants" and p == "Pierre":
                        m = borne((N[i][2] - .45) * 2.5) * borne((noise.noise(v * .22) + .05) * 3)
                        c = c * (1 - .8 * m) + np.array((96, 118, 58)) * .8 * m
                elif p == "Toile":
                    s = borne((noise.noise(Vector((v.x * .7, v.y * .7, v.z * .18))) - .0) * 2.0) * .4
                    c = c * (1 - s) + np.array((112, 96, 74)) * s
                else:
                    k = 1 + .10 * n1 + .06 * noise.noise(v * 1.3)
                if p != "Sol":
                    t = borne((ph - v.z + 1.4 * noise.noise(v * .55)) / ph) * pk
                    c = c * (1 - t) + np.array(pc) * t
                    if v.z < ph * .5:
                        k *= .9
                A[i] = np.clip(c * k, 6, 255)
            coul2 = np.array(couleurs[p], float) if p in couleurs else np.maximum(np.percentile(A, 99.3, axis=0), A.mean(0)).round()
            self.mailles[p] = (P, F, np.clip(A / coul2, 0, 1), tuple(int(x) for x in coul2), tuple(int(x) for x in A.mean(0)))
        return r


def exporter(r, chemin, lod=0, plafond=None, couleurs=None):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    m = Ruine(r["nom"], dict(TEINTES), lod)
    m.lieu, m.prof = r["lieu"], PROF
    r["fn"](m)
    tri = m.finir(plafond, couleurs)
    _, objs = O.poser(r["nom"], O.vers_meshes(m))
    for o in objs:
        o.data.materials.clear()
        mm = bpy.data.materials.new(o.name)
        mm.use_nodes = True
        mm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*[O._lin(v) for v in m.mailles[o.name][3]], 1)
        o.data.materials.append(mm)
    b = O.bornes(objs)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=chemin, export_format="GLB", use_selection=True, export_yup=True, export_texcoords=False,
                              export_animations=False, export_image_format="NONE", export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    return m, tri, b


# ================================================================================================ formes
def fin(m, n):
    return max(1, n if not m.lod else n // 2 if m.lod == 1 else 1)


def bloc(m, cle, c, t, rz=0.0, incl=(0.0, 0.0), cuts=3, casse=.16, bosse=.12):
    """Bloc ébréché : boîte subdivisée, arêtes abattues par endroits, faces bosselées."""
    cuts = cuts if not m.lod else 1 if m.lod == 1 else 0
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=2.0)
    if cuts:
        bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=cuts, use_grid_fill=True)
    bm.verts.index_update()
    h = Vector((t[0] / 2, t[1] / 2, t[2] / 2))
    dec = Vector((m.u(0, 60), m.u(0, 60), m.u(0, 60)))
    V = []
    for v in bm.verts:
        u = v.co
        p = Vector((u.x * h.x, u.y * h.y, u.z * h.z))
        bords = sum(1 for a in u if abs(a) > .999)
        if bords >= 2:
            k = casse * (1 if bords == 2 else 1.7) * min(2.0, min(t)) * borne(.45 + 1.3 * noise.noise(p * .8 + dec), .15, 1.2)
            for i in range(3):
                if abs(u[i]) > .999:
                    p[i] -= math.copysign(min(k, h[i] * .6), u[i])
        n = Vector((noise.noise(p * .55 + dec), noise.noise(p * .55 + dec + Vector((7, 3, 1))), noise.noise(p * .55 + dec + Vector((2, 9, 5)))))
        V.append(p + n * bosse * min(2.0, min(t)))
    F = [[v.index for v in f.verts] for f in bm.faces]
    bm.free()
    M = Matrix.Translation(c) @ Matrix.Rotation(math.radians(rz), 4, "Z") @ Matrix.Rotation(math.radians(incl[0]), 4, "X") @ Matrix.Rotation(math.radians(incl[1]), 4, "Y")
    m.ajoute(cle, [tuple(M @ p) for p in V], F)


def eclat(m, cle, c, t, rz=0.0, cuts=8, carre=.7, sub=3):
    """Rocher : boule carrée tranchée par des plans."""
    sub = sub if not m.lod else 2 if m.lod == 1 else 1
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1.0)
    V = [Vector([math.copysign(abs(a) ** carre, a) for a in v.co]) for v in bm.verts]
    for _ in range(cuts):
        n = Vector((m.rng.gauss(0, 1), m.rng.gauss(0, 1), m.rng.gauss(0, .6))).normalized()
        d = max(v.dot(n) for v in V) * m.u(.68, .9)
        V = [v - n * (v.dot(n) - d) if v.dot(n) > d else v for v in V]
    bm.verts.index_update()
    F = [[v.index for v in f.verts] for f in bm.faces]
    bm.free()
    M = Matrix.Translation(c) @ Matrix.Rotation(math.radians(rz), 4, "Z")
    m.ajoute(cle, [tuple(M @ Vector((v.x * t[0] / 2, v.y * t[1] / 2, v.z * t[2] / 2))) for v in V], F)


def cailloux(m, n, rx, ry, taille=(.7, 1.6), cle="PierreC", centre=(0, 0)):
    for i in range(n if m.lod < 2 else 0):
        a = TAU * (i + m.u(-.35, .35)) / n
        s = m.u(*taille)
        eclat(m, cle, (centre[0] + math.cos(a) * rx * m.u(.85, 1.1), centre[1] + math.sin(a) * ry * m.u(.85, 1.1), s * .12),
              (s, s * m.u(.7, 1.2), s * .7), m.u(0, 180), 5, .7, 2)


def butte(m, x, y, rx, ry, h, cle="Sable", n=24):
    """Amas de sable ou de terre, fermé, au bord irrégulier qui plonge sous le sol."""
    n = n if not m.lod else 12 if m.lod == 1 else 8
    anneaux = [(1.12, -1.2), (1.0, .02), (.78, h * .45), (.48, h * .83), (.18, h)]
    dec = m.u(0, 50)
    V = []
    for k, (r, z) in enumerate(anneaux):
        for i in range(n):
            a = TAU * i / n
            j = 1 + .2 * noise.noise(Vector((math.cos(a) * 1.7 + dec, math.sin(a) * 1.7, k * .4)))
            V.append((x + math.cos(a) * rx * r * j, y + math.sin(a) * ry * r * j, z * (1 + .25 * noise.noise(Vector((a * 2, k, dec)))) if z > .1 else z))
    F = [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for k in range(len(anneaux) - 1) for i in range(n)]
    F += [tuple(range(n))[::-1], tuple(range((len(anneaux) - 1) * n, len(anneaux) * n))]
    m.ajoute(cle, V, F)


def lisse(m, cle, sections):
    """Barre continue fermée : sections = [4 points] le long de la barre."""
    P = [p for s in sections for p in s]
    F = [(i * 4 + j, i * 4 + (j + 1) % 4, (i + 1) * 4 + (j + 1) % 4, (i + 1) * 4 + j) for i in range(len(sections) - 1) for j in range(4)]
    n = 4 * (len(sections) - 1)
    m.ajoute(cle, P, F + [(3, 2, 1, 0), (n, n + 1, n + 2, n + 3)])


def corde(m, a, b, r=.16, fleche=1.0, cle="Corde", n=8):
    if m.lod == 2:
        return
    a, b = Vector(a), Vector(b)
    m.tube(cle, [tuple(a.lerp(b, i / n) + Vector((0, 0, -fleche * 4 * (i / n) * (1 - i / n)))) for i in range(n + 1)], r, 5)


def lambeau(m, cle, f, nu, nv, ep=.18, mange=.0):
    """Toile déchirée : nappe f(u, v) ; v = 0 en haut (attaché), le bas part en dents et quelques trous."""
    nu, nv = (nu, nv) if not m.lod else (max(3, nu // 2), max(3, nv // 2))
    coupe = [int(round(nv * (1 - m.u(0, mange)))) for _ in range(nu)]
    faces, num, pts = [], {}, []
    trous = {(m.rng.randrange(1, nu - 1), m.rng.randrange(1, max(2, nv // 2))) for _ in range(nu // 3)} if not m.lod and nu > 3 else set()

    def s(i, j):
        if (i, j) not in num:
            num[i, j] = len(pts)
            du = m.u(-.36, .36) / nu if 0 < i < nu else 0
            dv = m.u(-.36, .36) / nv if j else 0
            pts.append(f(i / nu + du, j / nv + dv))
        return num[i, j]
    for i in range(nu):
        for j in range(max(2, coupe[i])):
            if (i, j) not in trous:
                faces.append((s(i, j), s(i + 1, j), s(i + 1, j + 1), s(i, j + 1)))
    m.toile(cle, pts, faces, ep)


def plaque_courbe(m, cle, f, nu, nv, ep, trou=None):
    """Plaque épaisse sur la surface f(u, v) ; trou(u, v) au centre d'une maille la retire."""
    nu, nv = (nu, nv) if not m.lod else (nu // 2, nv // 2) if m.lod == 1 else (max(4, nu // 3), max(3, nv // 3))
    num, pts, faces = {}, [], []

    def s(i, j):
        if (i, j) not in num:
            num[i, j] = len(pts)
            pts.append(f(i / nu, j / nv))
        return num[i, j]
    for i in range(nu):
        for j in range(nv):
            if not (trou and trou((i + .5) / nu, (j + .5) / nv)):
                faces.append((s(i, j), s(i + 1, j), s(i + 1, j + 1), s(i, j + 1)))
    m.toile(cle, pts, faces, ep)


def boucle(m, cle, pts, r, k=6):
    """Bourrelet fermé le long d'un chemin bouclé."""
    P = [Vector(p) for p in pts]
    n = len(P)
    c = sum(P, Vector()) / n
    axe = sum(((P[i] - c).cross(P[(i + 1) % n] - c) for i in range(n)), Vector()).normalized()
    V = []
    for i in range(n):
        d = (P[(i + 1) % n] - P[i - 1]).normalized()
        s = d.cross(axe).normalized()
        t = d.cross(s)
        V += [tuple(P[i] + (s * math.cos(TAU * j / k) + t * math.sin(TAU * j / k)) * r) for j in range(k)]
    m.ajoute(cle, V, [(i * k + j, (i + 1) % n * k + j, (i + 1) % n * k + (j + 1) % k, i * k + (j + 1) % k) for i in range(n) for j in range(k)])


def clou(m, p, r, cle="FerB"):
    if not m.lod:
        m.tour(cle, [(.02, -r * .5), (r, -r * .4), (r * .8, r * .35), (.02, r * .6)], 7, *p)


# ================================================================================================ 1. Cimetière des Nefs
class Coque:
    """t = 0 poupe, 1 proue ; v = 0 quille, 1 livet (repris de navires.py)."""

    def __init__(self, L, b, creux, pont, tonture=2.2, tableau=.6):
        self.L, self.b, self.creux, self.zp, self.tonture, self.tab = L, b, creux, pont, tonture, tableau

    def demi(self, t):
        if t > .55:
            return max(.3, self.b * max(0, 1 - ((t - .55) / .45) ** 2.3) ** .9)
        k = (.55 - t) / .55
        return max(.3, self.b * (self.tab + (1 - self.tab) * (1 - k ** 2.2)))

    def pont(self, t):
        return self.zp + self.tonture * (2 * t - 1) ** 2

    def K(self, t):
        k = borne((abs(2 * t - 1) - .55) / .45)
        return -self.creux * (1 - .8 * k * k * (1 if t > .5 else .75))

    def X(self, t, z):
        h = borne((z - self.K(t)) / (self.pont(t) - self.K(t)), 0, 1.6)
        return -self.L / 2 + self.L * t + 3.0 * borne((t - .65) / .35) ** 2 * h

    def P(self, t, v, s, retrait=0.0):
        y = self.demi(t) * (1 - (1 - v) ** 2.3)
        z = lerp(self.K(t), self.pont(t), v ** 1.65)
        y2 = max(0.0, y - retrait)
        return Vector((self.X(t, z), s * y2, z + (retrait * .5 if v < .2 else 0)))


def bordage(m, c, t0, t1, nv, garde, ep=.5):
    """Virures : garde(s, j) rend les intervalles de t conservés (bouts cassés en biais)."""
    for s in (-1, 1):
        for j in range(nv):
            v0, v1 = j / nv, (j + 1) / nv - .012
            for a, b in garde(s, j):
                a, b = max(t0, a), min(t1, b)
                if b - a < .03:
                    continue
                n = max(2, round((b - a) * (c.L / (3.2 if not m.lod else 7 if m.lod == 1 else 16))))
                S = []
                for i in range(n + 1):
                    t = lerp(a, b, i / n)
                    da = db = 0.0
                    if i == 0 and a > t0 + .001:
                        db = m.u(.008, .035)
                    if i == n and b < t1 - .001:
                        da = -m.u(.008, .035)
                    sec = []
                    for v, d, dt in ((v0, 0, da), (v1, 0, db), (v1, ep, db), (v0, ep, da)):
                        sec.append(tuple(c.P(t + dt, v, s, d)))
                    S.append(sec)
                lisse(m, "CheneB" if (j + (s > 0)) % 3 == 0 else "Chene" if j % 2 else "Gris", S)
                if not m.lod:
                    for k in range(1, n, 2):
                        p = c.P(lerp(a, b, k / n), (v0 + v1) / 2, s, -.02)
                        m.cyl("FerS", tuple(p - Vector((0, s * .2, 0))), tuple(p + Vector((0, s * .14, 0))), .17, .1, 5)


def membrure(m, c, t, s, haut=1.0, w=.75, cle="CheneC", depasse=0.0):
    n = 8 if not m.lod else 4 if m.lod == 1 else 2
    pts = [c.P(t, haut * i / n, s, .72) for i in range(n + 1)]
    pts[0].y = -s * .3
    if depasse:
        d = (pts[-1] - pts[-2]).normalized()
        pts.append(pts[-1] + (d + Vector((0, 0, .4))).normalized() * depasse)
    for i, (a, b) in enumerate(zip(pts, pts[1:])):
        d = (b - a).normalized()
        k = 1 - .35 * (i / len(pts))
        m.poutre(cle, a - d * .22, b + d * .22, w * k, w * 1.1 * k, haut=(1, 0, 0), g=0 if m.lod else .05)


def quille_etrave(m, c, t0=0.0, t1=1.0):
    n = 14 if not m.lod else 8 if m.lod == 1 else 4
    pts = [Vector((c.X(lerp(t0, t1, i / n), c.K(lerp(t0, t1, i / n))), 0, c.K(lerp(t0, t1, i / n)))) for i in range(n + 1)]
    if t1 >= 1.0:
        for k in (.35, .7, 1.0):
            z = lerp(c.K(1), c.pont(1) + 3.0, k)
            pts.append(Vector((c.X(1, min(z, c.pont(1))) + (.6 if k == 1 else 0), 0, z)))
    for a, b in zip(pts, pts[1:]):
        d = (b - a).normalized()
        m.poutre("CheneC", a - d * .25, b + d * .25, 1.0, 1.3, haut=(0, 1, 0))
    return pts[-1]


def planche_libre(m, a, b, l=1.3, ep=.35, cle="Gris"):
    """Planche tombée, bouts en pointe cassée."""
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    s = d.cross(Vector((0, 0, 1))).normalized() * l / 2
    u = s.cross(d).normalized() * ep / 2
    S = []
    for p, e in ((a, m.u(.3, 1.2)), (a.lerp(b, .5), 0), (b, -m.u(.3, 1.2))):
        S.append([tuple(p - s + d * e - u), tuple(p + s - d * e * .4 - u), tuple(p + s - d * e * .4 + u), tuple(p - s + d * e + u)])
    lisse(m, cle, S)


def debris_bois(m, n, rx, ry, cx=0.0, cy=0.0, lg=(3, 8)):
    for i in range(n if m.lod < 2 else 0):
        a = TAU * (i + m.u(-.3, .3)) / n
        p = Vector((cx + math.cos(a) * rx * m.u(.8, 1.1), cy + math.sin(a) * ry * m.u(.8, 1.1), m.u(-.05, .25)))
        q = m.u(0, TAU)
        d = Vector((math.cos(q), math.sin(q), m.u(-.08, .08))) * m.u(*lg) / 2
        planche_libre(m, p - d, p + d, m.u(.8, 1.4), .32, m.rng.choice(("Gris", "Chene", "CheneB")))


@modele("epave_couchee", "nefs", "epave", "Coque éventrée couchée sur le flanc, pont tourné vers -Y, brèche dans le bordé, membrures à nu.", True)
def epave_couchee(m):
    c = Coque(48, 8.0, 6.0, 3.0)
    roul = 46.0

    def garde(s, j):
        if s > 0:                                                # flanc du haut : grande brèche
            return {0: [(0, 1)], 1: [(0, 1)], 2: [(0, .42), (.56, 1)], 3: [(0, .34), (.62, 1)], 4: [(0, .30), (.66, .97)],
                    5: [(.03, .36), (.6, 1)], 6: [(0, .46), (.68, .95)], 7: [(.08, .25), (.72, .9)]}[j]
        return [(0, 1)] if j < 4 else [(0, .4), (.47, .93)] if j < 6 else [(.05, .28), (.7, .88)]
    with m.a(0, 0, 3.7, 0, Matrix.Rotation(math.radians(roul), 4, "X")):
        bordage(m, c, 0, 1, 8, garde)
        quille_etrave(m, c)
        for i in range(12):
            t = .07 + i * .078
            for s in (-1, 1):
                membrure(m, c, t, s, 1.0 if i % 4 != 2 else .7, .85, depasse=m.u(1.0, 3.6) if (i + s) % 4 != 1 else 0)
        for v0, v1 in ((0, .34), (.34, .68), (.68, 1)):          # tableau arrière
            a, b = c.P(0, v0, 1), c.P(0, v1, 1)
            m.hexa("CheneC", [(a.x - .3, -a.y - .2, a.z), (a.x + .5, -a.y - .2, a.z), (a.x + .5, a.y + .2, a.z), (a.x - .3, a.y + .2, a.z)],
                   [(b.x - .3, -b.y - .2, b.z), (b.x + .5, -b.y - .2, b.z), (b.x + .5, b.y + .2, b.z), (b.x - .3, b.y + .2, b.z)])
        for k, t in enumerate((.12, .3, .5, .68, .84)):          # barrots, puis restes de pont
            z = c.pont(t) - .9
            m.poutre("CheneC", (c.X(t, z), -c.demi(t) + .5, z), (c.X(t, z), c.demi(t) - .5 if k != 2 else 1.0, z), .7, .6)
        for i, y in enumerate((-5.6, -4.1, -1.2, 3.2)):
            planche_libre(m, (-21, y * .8, 2.8), (m.u(-12, -6), y, 2.25), 1.35, .3, "Chene" if i % 2 else "CheneB")
        m.cyl("CheneC", (4, 0, -5.4), (4, 0, 8.5), .95, .7, 9)
        for k in range(6):                                       # bois éclaté en tête du tronçon de mât
            a = TAU * k / 6
            m.cyl("CheneB", (4 + .42 * math.cos(a), .42 * math.sin(a), 8.3), (4 + .5 * math.cos(a), .5 * math.sin(a), 9.2 + m.u(0, 1.4)), .28, .03, 4)
    butte(m, -4, -4.5, 24, 6.5, 1.6)
    butte(m, 14, 1.0, 9, 8, 1.1)
    debris_bois(m, 9, 26, 14, 0, -3)
    m.col((-3, 4.2, 4.5), (38, 4.0, 10.0))
    m.col((-3, -1.5, 1.2), (40, 6.0, 2.6))
    m.col((20, 2.0, 4.0), (8, 6.0, 9.0))
    m.point("butin", 0, -8.0, 1.6)


@modele("epave_proue", "nefs", "epave", "Proue dressée hors du sable, cassée net à la base.", True)
def epave_proue(m):
    c = Coque(46, 7.6, 6.0, 3.0, 2.6)
    ang = -46.0
    M = Matrix.Rotation(math.radians(ang), 4, "Y") @ Matrix.Translation((-4.0, 0, 1.0))
    with m.a(0, 0, 2.2, 0, M):
        bas = {j: m.u(.50, .60) for j in range(8)}
        bordage(m, c, .46, 1.0, 8, lambda s, j: [(bas[j] - (.03 if s > 0 else -.02), .99 if j < 6 else m.u(.9, .98))] if not (s < 0 and j == 4) else [(bas[j], .68), (.79, .98)])
        tete = quille_etrave(m, c, .5, 1.0)
        for i, t in enumerate((.53, .61, .69, .77, .85, .92)):
            for s in (-1, 1):
                membrure(m, c, t, s, 1.0, depasse=m.u(1.0, 3.2) if i < 2 else (.9 if i % 2 else 0))
        for t in (.6, .74, .87):
            z = c.pont(t) - .8
            m.poutre("CheneC", (c.X(t, z), -c.demi(t) + .5, z), (c.X(t, z), c.demi(t) - .5, z), .7, .6)
        for i, y in enumerate(np.arange(-4.2, 4.6, 1.4)):
            planche_libre(m, (m.u(13, 16), y * .55, c.pont(.82) - .45), (m.u(2, 9), y, c.pont(.6) - .45), 1.3, .3, "Chene" if i % 2 else "CheneB")
        m.cyl("CheneC", tuple(tete - Vector((2.0, 0, 1.0))), tuple(tete + Vector((4.6, 0, 1.0))), .6, .32, 8)     # beaupré
        for k in (.6, 1.8):
            m.anneau("Rouille", tuple(tete - Vector((2.0, 0, 1.0)) + Vector((6.6, 0, 2.0)).normalized() * (k + 1.4)), .64, .13, 10, 4, "X")
    butte(m, -1.5, 0, 12, 10.5, 2.0)
    debris_bois(m, 8, 13, 11)
    m.col((-1, 0, 4.0), (10, 13, 10))
    m.col((5, 0, 11.0), (9, 9, 9))
    m.col((10, 0, 17.0), (7, 4, 7))


@modele("epave_membrures", "nefs", "epave", "Carcasse nue : quille, étrave et couples en arcs, à traverser.", True)
def epave_membrures(m):
    c = Coque(40, 8.0, 5.5, 4.5, 2.0)
    with m.a(0, 0, 4.0):
        quille_etrave(m, c)
        for i in range(10):
            t = .09 + i * .088
            for s in (-1, 1):
                h = 1.0 if (i * 3 + (s > 0)) % 5 not in (0, 2) else m.u(.45, .72)
                membrure(m, c, t, s, h, .85, depasse=m.u(.5, 1.8) if h == 1 and i % 3 == 0 else 0)
        bordage(m, c, 0, 1, 8, lambda s, j: [(0, .24), (.82, 1)] if j < 2 else ([(0, .13)] if j < 4 and s > 0 else []))
        etam = Vector((c.X(0, c.pont(0)), 0, c.pont(0) + 2.6))
        m.poutre("CheneC", (c.X(0, c.K(0)), 0, c.K(0)), etam, 1.0, 1.0, haut=(0, 1, 0))
    butte(m, -10, 0, 12, 8, 1.0)
    butte(m, 13, 0, 8, 6, 1.2)
    debris_bois(m, 9, 22, 12)
    for s in (-1, 1):
        m.col((-1, s * 6.6, 4.0), (30, 1.2, 8.0))
    m.col((0, 0, -.2), (38, 2.0, 1.6))


@modele("mat_brise", "nefs", "mat", "Mât brisé planté de biais, vergue et voile en lambeaux, haubans retombés.", True)
def mat_brise(m):
    butte(m, 0, 0, 6, 5, 1.6)
    pied, tete = Vector((0, 0, -2.5)), Vector((5.0, 0, 25.0))
    d = (tete - pied).normalized()
    m.cyl("CheneC", tuple(pied), tuple(tete), 1.15, .8, 11)
    for k in range(7):
        a = TAU * k / 7
        o = Vector((math.cos(a) * .5, math.sin(a) * .5, 0))
        m.cyl("CheneB", tuple(tete - d * .5 + o), tuple(tete + d * m.u(.6, 2.6) + o * 1.1), .34, .03, 4)
    for q in (.2, .42, .66, .8):
        p = pied.lerp(tete, q)
        m.anneau("Rouille", tuple(p), lerp(1.15, .8, q) + .06, .17, 12, 4)
    h = pied.lerp(tete, .74)
    g, dr = h + Vector((-9.0, -1.2, 1.9)), h + Vector((8.0, -1.2, -2.6))
    m.cyl("Chene", tuple(g), tuple(h + Vector((0, -1.0, 0))), .3, .55, 8)
    m.cyl("Chene", tuple(h + Vector((0, -1.0, 0))), tuple(dr), .55, .3, 8)
    m.anneau("Corde", tuple(h), 1.0, .2, 12, 5)

    def voile(u, v):
        p = g.lerp(dr, .05 + .9 * u)
        return (p.x + .8 * v, p.y - .35 - 2.0 * math.sin(math.pi * u) * v, p.z - .2 - v * (13.0 - 2.5 * u))
    lambeau(m, "Toile", voile, 13, 12, .2, .7)
    for i in range(5):
        p = g.lerp(dr, .1 + .2 * i)
        m.tube("Corde", [tuple(p + Vector((0, 0, .35))), tuple(p + Vector((0, -.45, -.1))), tuple(p + Vector((0, -.45, -1.0)))], .12, 4)
    for x, y in ((-8, 4), (10, -3), (-4, -7)):
        corde(m, tuple(pied.lerp(tete, .9)), (x, y, -.3), .17, 1.4)
        m.cyl("Gris", (x, y, -2), (x, y, .9), .4, .3, 7)
    debris_bois(m, 7, 9, 7)
    m.col((1.2, 0, 4.0), (2.8, 2.4, 9))
    m.col((3.4, 0, 16.0), (2.4, 2.0, 15))


def maillon(m, p, axe, R=1.0, r=.3):
    m.anneau("Rouille", tuple(p), R, r, 10, 5, axe)


@modele("ancre_geante", "nefs", "ancre", "Ancre géante rouillée, à demi plantée et penchée, bout de chaîne au sol.")
def ancre_geante(m):
    with m.a(0, 0, .6, 0, Matrix.Rotation(math.radians(-17), 4, "Y")):
        m.cyl("Fer", (0, 0, -.5), (0, 0, 17.0), 1.0, .72, 12)
        n = 16 if not m.lod else 8
        for s in (-1, 1):
            pts = [(s * 8.6 * math.sin(a), 0, 8.0 - 8.4 * math.cos(a)) for a in (1.28 * i / n for i in range(n + 1))]
            m.tube("Fer", pts, lambda t: 1.15 - .45 * t, 9)
            a = Vector(pts[-1])
            d = (a - Vector(pts[-2])).normalized()
            t = Vector((-d.z, 0, d.x))
            V = [a - d * 1.0 + t * 2.0, a + d * 3.0, a - d * 1.0 - t * 2.0, a - d * .2]
            P = [tuple(v + Vector((0, e, 0))) for e in (-.45, .45) for v in V]
            m.ajoute("Fer", P, [(3, 1, 0), (2, 1, 3), (4, 5, 7), (7, 5, 6), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)])
        m.tour("Fer", [(1.0, -1.6), (1.55, -.6), (1.3, .7), (.8, 1.3)], 12)
        m.cyl("CheneC", (0, -5.6, 14.6), (0, 0, 14.6), .55, .9, 8)
        m.cyl("CheneC", (0, 0, 14.6), (0, 5.6, 14.6), .9, .55, 8)
        for y in (-3.6, -1.4, 1.4, 3.6):
            m.anneau("FerS", (0, y, 14.6), lerp(.9, .55, abs(y) / 5.6) + .06, .14, 10, 4, "Y")
        m.anneau("Fer", (0, 0, 18.3), 1.5, .38, 16, 7, "Y")
        haut = m.T @ Vector((0, 0, 19.4))
    pts = [haut + Vector((-.2, 0, -.4))]
    a, b, cc = pts[0], Vector((-9.0, -1.0, 9.0)), Vector((-12.5, -2.5, .2))
    n = 15
    for i in range(1, n + 1):
        t = i / n
        pts.append(a * (1 - t) ** 2 + b * 2 * t * (1 - t) + cc * t * t)
    for i, p in enumerate(pts[1:]):
        if not m.lod or i % 2 == 0:
            d = (pts[min(n, i + 2)] - pts[i]).normalized()
            x = d.orthogonal().normalized()
            if i % 2:
                x = d.cross(x).normalized()
            y = d.cross(x).normalized()
            V = [tuple(p + d * (.95 + .22 * math.cos(b_)) * math.cos(a_) + x * (.55 + .22 * math.cos(b_)) * math.sin(a_) + y * .22 * math.sin(b_))
                 for a_ in (TAU * k / 8 for k in range(8)) for b_ in (TAU * j / 4 for j in range(4))]
            m.ajoute("Rouille", V, [(k * 4 + j, (k + 1) % 8 * 4 + j, (k + 1) % 8 * 4 + (j + 1) % 4, k * 4 + (j + 1) % 4) for k in range(8) for j in range(4)])
    for i in range(3):
        maillon(m, (-13.6 - i * 1.3, -2.7 - i * .5, .2), "Z" if i % 2 == 0 else "Y", .8, .24)
    butte(m, -.5, 0, 9.5, 5.5, 1.5)
    cailloux(m, 6, 10, 6)
    m.col((1.8, 0, 8.0), (3.0, 2.4, 17))
    m.col((-.5, 0, 2.0), (17, 2.6, 4.0))


@modele("tas_planches", "nefs", "debris", "Tas de planches, tonneau crevé, glènes de cordage et filin.")
def tas_planches(m):
    butte(m, 0, 0, 7.5, 6, .7)
    for couche, (n, z) in enumerate(((7, .6), (6, 1.15), (4, 1.7), (3, 2.2))):
        ang = (8, 68, -28, 40)[couche]
        dx, dy = math.cos(math.radians(ang)), math.sin(math.radians(ang))
        for i in range(n):
            o = (i - (n - 1) / 2) * 1.45
            c = Vector((-dy * o + m.u(-.7, .7), dx * o + m.u(-.7, .7), z + m.u(-.1, .1)))
            lg = m.u(3.0, 5.2)
            planche_libre(m, c - Vector((dx * lg, dy * lg, m.u(-.25, .25))), c + Vector((dx * lg, dy * lg, m.u(-.25, .35))), m.u(1.0, 1.35), .42,
                          ("Gris", "Chene", "CheneB", "CheneC")[(i + couche) % 4])
    for x, y, rz in ((3.6, -4.0, 20), (-5.0, 2.6, 100)):
        with m.a(x, y, 1.0, rz, Matrix.Rotation(math.radians(90), 4, "Y")):
            m.tour("Chene", [(1.05, -1.6), (1.4, 0), (1.05, 1.6), (.85, 1.6), (.8, 1.2), (.02, 1.15)], 14)
            for h in (-1.1, 1.1):
                m.anneau("Rouille", (0, 0, h), 1.22, .14, 14, 4)
    for x, y, z, R in ((-2.8, -4.4, .35, 1.5), (1.0, 1.2, 2.6, 1.1)):
        for k in range(3 if not m.lod else 1):
            m.anneau("Corde", (x, y, z + k * .34), R - k * .14, .2, 18, 5)
    corde(m, (-1.4, -4.4, .9), (6.0, -1.0, .2), .2, -1.2)
    corde(m, (1.6, 1.8, 2.8), (6.6, 3.4, .1), .18, -.6)
    cailloux(m, 6, 7.5, 6)
    m.col((0, 0, 1.2), (10, 8, 2.4))


# ================================================================================================ 2. Dix Mille Lances
def lance(m, x, y, h, ax, ay, r=.2, fer=True, ruban=None):
    """Lance plantée : h de hampe hors du sol, inclinée de (ax, ay) degrés."""
    d = (Matrix.Rotation(math.radians(ax), 3, "X") @ Matrix.Rotation(math.radians(ay), 3, "Y")) @ Vector((0, 0, 1))
    a = Vector((x, y, 0)) - d * 2.0
    b = Vector((x, y, 0)) + d * h
    k = 7 if not m.lod else 4
    m.cyl("Hampe" if (x * 7 + y) % 2 < 1.3 else "Gris", tuple(a), tuple(b), r, r * .85, k)
    if m.lod < 2:
        eclat(m, "Terre", (x, y, .05), (1.5, 1.3, .7), m.u(0, 180), 4, .8, 2)
    if not fer:
        for i in range(4):
            o = d.orthogonal().normalized() * r * .4
            o.rotate(Matrix.Rotation(i * math.pi / 2, 3, d))
            m.cyl("CheneB", tuple(b - d * .25 + o), tuple(b + d * m.u(.3, .9) + o * 1.2), r * .5, .02, 4)
        return b
    s = d.orthogonal().normalized()
    t = d.cross(s)
    o = b + d * .75
    pts = [tuple(b), tuple(o + s * .55), tuple(b + d * 2.5), tuple(o - s * .55), tuple(o + t * .17), tuple(o - t * .17)]
    m.ajoute("Fer", pts, ((0, 4, 1), (1, 4, 2), (2, 4, 3), (3, 4, 0), (1, 5, 0), (2, 5, 1), (3, 5, 2), (0, 5, 3)))
    m.cyl("Fer", tuple(b - d * .8), tuple(b + d * .15), r * 1.35, r * 1.1, k)
    if m.lod < 2:
        m.tube("Cuir", [tuple(b - d * (1.0 + i * .12) + (s * math.cos(i * 1.6) + t * math.sin(i * 1.6)) * r * 1.05) for i in range(9)], .09, 4)
    if ruban and not m.lod:
        m.ruban(tuple(b - d * 1.2), (1, m.u(-.4, .4), 0), m.u(1.6, 2.6), .7, ruban, 6, .35, .9)
    return b


def os_cote(m, x, y, rz, R=1.6):
    with m.a(x, y, 0, rz):
        m.tube("Os", [(R * math.cos(a), .3 * a, R * math.sin(a) - .25) for a in (i * math.pi * .72 / 7 for i in range(8))], lambda t: .24 - .14 * t, 6)


@modele("lances_bouquet_a", "lances", "lances", "Bouquet serré de lances, en gerbe.")
def lances_a(m):
    butte(m, 0, 0, 5, 4.5, .8, "Terre")
    for i in range(13):
        a, r = i * 2.4, .7 + 2.6 * math.sqrt(i / 13)
        x, y = r * math.cos(a), r * math.sin(a)
        lance(m, x, y, m.u(7.5, 12.5), -y * 5 + m.u(-5, 5), x * 5 + m.u(-5, 5), .2, i % 6 != 4, "ToileR" if i in (1, 7) else None)
    cailloux(m, 7, 4.6, 4.2, (.5, 1.2))
    m.col((0, 0, 3.0), (5.5, 5, 6))


@modele("lances_bouquet_b", "lances", "lances", "Rangée de lances couchées par le vent, quelques hampes brisées.")
def lances_b(m):
    butte(m, 0, 0, 8, 3.5, .7, "Terre")
    for i in range(12):
        x = -6.0 + i * 1.1 + m.u(-.4, .4)
        lance(m, x, m.u(-1.6, 1.6), m.u(8.0, 11.0) if i % 4 != 2 else m.u(2.5, 5.0), m.u(-10, 10), m.u(14, 30), .2, i % 4 != 2, "ToileB" if i == 5 else None)
    a = Vector((-4.0, -2.4, .25))
    m.cyl("Hampe", tuple(a), tuple(a + Vector((6.5, -.9, 0))), .18, .17, 6)
    os_cote(m, 4.6, -2.4, 20), os_cote(m, 5.5, -2.2, 24, 1.4), os_cote(m, 3.7, -2.6, 15, 1.2)
    cailloux(m, 7, 7.5, 3.4, (.5, 1.1))
    m.col((1.0, 0, 2.5), (13, 3.2, 5))


@modele("lances_bouquet_c", "lances", "lances", "Lances croisées autour d'un vieux bouclier.")
def lances_c(m):
    butte(m, 0, 0, 5.5, 4.5, .9, "Terre")
    for i, (x, y, ax, ay) in enumerate(((-3, 0, 0, 26), (3, .4, 0, -28), (-2.2, 1.6, 12, 20), (2.4, -1.0, -10, -22), (.3, 2.2, 18, 4), (-.6, 1.4, 6, -9), (1.4, 1.8, 14, 12), (-1.8, -.6, -4, 14))):
        lance(m, x, y, m.u(8.0, 11.5), ax, ay, .21, i != 6, "ToileR" if i == 0 else None)
    rondache(m, (-.3, -1.6, 1.7), 2.2, -12, 76)
    cailloux(m, 8, 5.0, 4.0, (.5, 1.3))
    m.col((0, 0, 2.5), (6.5, 4.5, 5))


def rondache(m, c, R, rz, incl, bois="CheneB"):
    """Bouclier rond : disque bombé, cerclage ébréché, umbo et rivets."""
    h = R * .24
    with m.a(*c, rz, Matrix.Rotation(math.radians(incl), 4, "X")):
        n = 24 if not m.lod else 12 if m.lod == 1 else 8
        prof = [(R, 0), (R * .82, h * .45), (R * .6, h * .75), (R * .36, h * .93), (.02, h), (.02, h - .35), (R * .4, h * .9 - .35), (R * .75, h * .5 - .35), (R - .05, -.3)]
        m.tour(bois, prof + prof[:1], n)
        m.anneau("Fer", (0, 0, -.12), R, R * .085, n, 6)
        m.tour("Fer", [(R * .3, h * .86), (R * .24, h + R * .1), (R * .11, h + R * .17), (.02, h + R * .18)], 12)
        for i in range(10 if not m.lod else 0):
            a = TAU * i / 10
            clou(m, (R * .84 * math.cos(a), R * .84 * math.sin(a), h * .44 + .04), R * .055)
        for k in (-1, 1):
            m.poutre("Rouille", (k * R * .3, -R * .84, h * .42), (k * R * .3, -R * .12, h + .03), R * .11, .14)
            m.poutre("Rouille", (k * R * .3, R * .12, h + .03), (k * R * .3, R * .84, h * .42), R * .11, .14)


def epee(m, x, y, lg, ax, ay, e=1.0):
    """Épée plantée pointe en bas : lg = lame visible."""
    with m.a(x, y, 0, m.u(-35, 35), Matrix.Rotation(math.radians(ax), 4, "X") @ Matrix.Rotation(math.radians(ay), 4, "Y")):
        w, ep = .55 * e, .14 * e
        n = 9 if not m.lod else 3
        S = []
        for i in range(n + 1):
            t = i / n
            z = lerp(-1.8, lg, t)
            br = .2 * e if not m.lod and i == 3 else 0
            br2 = .16 * e if not m.lod and i == 6 else 0
            k = .75 + .25 * t
            S.append([(-w * k + br, 0, z), (0, -ep, z), (w * k - br2, 0, z), (0, ep, z)])
        lisse(m, "FerB", S)
        for s in (-1, 1):
            m.poutre("Fer", (0, 0, lg + .15), (s * 1.6 * e, 0, lg - .25 * e), .42 * e, .5 * e, fin=.7)
            m.tour("Fer", [(.05, -.28 * e), (.3 * e, 0), (.05, .28 * e)], 8, s * 1.65 * e, 0, lg - .27 * e)
        m.cyl("Cuir", (0, 0, lg), (0, 0, lg + 2.0 * e), .24 * e, .2 * e, 8)
        for i in range(5 if not m.lod else 0):
            m.anneau("Cuir", (0, 0, lg + .3 * e + i * .35 * e), .25 * e, .05 * e, 8, 4)
        m.tour("Fer", [(.18 * e, -.1), (.46 * e, .28 * e), (.34 * e, .66 * e), (.03, .8 * e)], 10, 0, 0, lg + 2.0 * e)
    if m.lod < 2:
        eclat(m, "Terre", (x, y, .05), (2.0 * e, 1.6 * e, .8), m.u(0, 180), 5, .8, 2)


@modele("epee_plantee_a", "lances", "epee", "Grande épée plantée droite, pierres au pied.")
def epee_a(m):
    butte(m, 0, 0, 3.2, 2.8, .8, "Terre")
    epee(m, 0, 0, 6.2, -4, 7, 1.25)
    cailloux(m, 8, 2.4, 2.0, (.7, 1.5))
    m.col((0, 0, 4.5), (2.2, 1.4, 9))


@modele("epee_plantee_b", "lances", "epee", "Deux épées et une lame brisée, plantées de travers.")
def epee_b(m):
    butte(m, 0, 0, 4.2, 3.2, .7, "Terre")
    epee(m, -1.6, 0, 4.6, 6, -16, 1.0)
    epee(m, 1.5, .6, 3.6, -12, 20, .9)
    with m.a(.4, -1.4, 0, 25, Matrix.Rotation(math.radians(-22), 4, "Y")):
        lisse(m, "FerB", [[(-.5, 0, -1), (0, -.13, -1), (.5, 0, -1), (0, .13, -1)], [(-.55, 0, 1.6), (0, -.13, 1.6), (.55, 0, 1.6), (0, .13, 1.6)],
                          [(-.55, 0, 2.0), (-.1, -.06, 2.9), (.5, 0, 2.3), (-.1, .06, 2.9)]])
    cailloux(m, 8, 3.6, 2.6, (.6, 1.3))
    m.col((0, 0, 3.0), (5.0, 2.4, 6))


@modele("etendard_dechire", "lances", "etendard", "Étendard en lambeaux sur une hampe penchée, sans emblème.")
def etendard(m):
    butte(m, 0, 0, 3.5, 3.2, .9, "Terre")
    a, b = Vector((0, 0, -2.0)), Vector((1.6, 0, 16.0))
    m.cyl("Hampe", tuple(a), tuple(b), .34, .26, 9)
    d = (b - a).normalized()
    s = b - d * .6
    g, dr = s + Vector((-.6, -.4, .1)), s + Vector((6.2, -.4, -.9))
    m.cyl("Hampe", tuple(g), tuple(dr), .2, .17, 7)
    m.anneau("Corde", tuple(s), .42, .12, 10, 4)
    for p in (g, dr):
        m.tour("Fer", [(.05, -.25), (.3, 0), (.05, .25)], 8, *p)
    corde(m, tuple(b), tuple(dr), .08, .3)

    def drap(u, v):
        p = g.lerp(dr, .1 + .86 * u)
        return (p.x + 1.2 * v * v, p.y - .2 + .55 * math.sin(u * 7 + v * 3) * (.3 + v), p.z - .12 - v * (8.6 - 1.6 * u))
    lambeau(m, "ToileR", drap, 9, 12, .18, .45)
    m.tour("Fer", [(.3, 0), (.42, .5), (.12, .9), (.3, 1.3), (.02, 2.4)], 10, b.x, 0, b.z - .1)
    for i in range(3):
        a_ = TAU * i / 3 + .4
        corde(m, tuple(a.lerp(b, .5)), (3.6 * math.cos(a_), 3.6 * math.sin(a_), -.2), .09, .4)
        m.cyl("Gris", (3.6 * math.cos(a_), 3.6 * math.sin(a_), -1), (3.6 * math.cos(a_), 3.6 * math.sin(a_), .7), .25, .18, 6)
    cailloux(m, 8, 2.6, 2.4, (.8, 1.6))
    m.col((.6, 0, 7.0), (1.6, 1.0, 14))


@modele("bouclier_plante", "lances", "bouclier", "Haut pavois planté de biais, fer rouillé, une lance contre lui.")
def bouclier_plante(m):
    butte(m, 0, 0, 4.2, 3.0, .8, "Terre")
    H, W = 7.6, 4.6

    def larg(v):
        return W / 2 * (.35 + .65 * min(1, v * 2.2)) * (1 if v < .86 else 1 - ((v - .86) / .14) ** 2 * .35)

    def f(u, v):
        x = (u - .5) * 2 * larg(v)
        z = -1.2 + H * v
        if v > .99:
            z -= .35 * abs(noise.noise(Vector((u * 7, 1, 2)))) + .5 * max(0, 1 - abs(u - .7) * 8)
        return (x, -.55 * math.cos((u - .5) * math.pi), z)
    with m.a(0, 0, 0, 0, Matrix.Rotation(math.radians(-13), 4, "X") @ Matrix.Rotation(math.radians(7), 4, "Y")):
        plaque_courbe(m, "CheneB", f, 8, 14, .42)
        n = 14
        for u in (0, 1):
            m.tube("Fer", [f(u, i / n) for i in range(n + 1)], .2, 6)
        for v in (0, 1):
            m.tube("Fer", [f(i / 8, v) for i in range(9)], .2, 6)
        for v in (.3, .68):
            m.tube("Rouille", [tuple(Vector(f(i / 8, v)) + Vector((0, -.26, 0))) for i in range(9)], .17, 5)
            for i in range(1, 8, 1):
                clou(m, tuple(Vector(f(i / 8, v)) + Vector((0, -.42, 0))), .15)
        with m.a(0, -.66, H * .5 - 1.2, 0, Matrix.Rotation(math.radians(90), 4, "X")):
            m.tour("Fer", [(1.0, -.2), (.85, .3), (.45, .65), (.02, .72)], 14)
        m.poutre("Cuir", (-1.0, -.24, 4.0), (1.0, -.24, 4.0), .4, .3)
    lance(m, 3.4, -.3, 8.0, 0, -24)
    cailloux(m, 8, 3.4, 2.4, (.5, 1.3))
    m.col((0, 0, 3.2), (4.8, 1.8, 6.4))


def roue(m, x, y, z, R, axe="Y", casse=False):
    n = 20 if not m.lod else 10
    ry = Matrix.Rotation(math.pi / 2, 4, "X") if axe == "Y" else Matrix.Identity(4)
    with m.a(x, y, z, 0, ry):
        for k in range(10):
            if casse and k in (2, 3):
                continue
            a, b = TAU * k / 10 + .01, TAU * (k + 1) / 10 - .01
            q = [(r * math.cos(t), r * math.sin(t)) for r, t in ((R - .65, a), (R, a), (R, b), (R - .65, b))]
            m.hexa("Chene" if k % 2 else "CheneB", [(*p, -.34) for p in q], [(*p, .34) for p in q])
            q = [(r * math.cos(t), r * math.sin(t)) for r, t in ((R - .02, a - .02), (R + .18, a - .02), (R + .18, b + .02), (R - .02, b + .02))]
            m.hexa("Rouille", [(*p, -.26) for p in q], [(*p, .26) for p in q])
        for k in range(8):
            a = TAU * k / 8
            lg = R - .4 if not (casse and k == 2) else R * .5
            m.poutre("CheneC", (.5 * math.cos(a), .5 * math.sin(a), 0), (lg * math.cos(a), lg * math.sin(a), 0), .36, .36)
        m.tour("CheneC", [(.55, -.75), (.95, -.4), (.95, .4), (.55, .75)], n // 2)
        for h in (-.55, .55):
            m.anneau("Fer", (0, 0, h), .82, .13, n, 4)
        clou(m, (0, 0, .8), .38, "Fer")


@modele("chariot_renverse", "lances", "chariot", "Chariot de guerre renversé sur le flanc, une roue en l'air, chargement répandu.")
def chariot(m):
    butte(m, 0, .5, 9, 6, .7, "Terre")
    # plateau dressé : il repose sur sa tranche, dessous vers -Y
    with m.a(0, 0, .2, 0, Matrix.Rotation(math.radians(-9), 4, "X")):
        for i in range(6):
            bloc(m, ("Chene", "CheneB", "CheneC")[i % 3], (m.u(-.15, .15), .5, .3 + i * 1.0), (12.0, .42, .94), 0, (0, 0), 3, .12, .03)
        for x in (-5.2, 0, 5.2):
            m.poutre("CheneC", (x, .05, -.4), (x, .05, 6.0), .65, .6)
            for z in (.6, 5.2):
                clou(m, (x, -.3, z), .24)
        for x in (-5.8, -2, 2, 5.8):                             # ridelle couchée vers l'arrière
            m.poutre("Chene", (x, .5, 5.4), (x, 3.0, 5.6), .4)
        m.poutre("CheneB", (-6.2, 2.9, 5.6), (6.2, 2.9, 5.6), .45, .5)
        m.cyl("Fer", (-2.6, -2.0, 3.0), (-2.6, .6, 3.0), .35, .35, 8)
        m.cyl("Fer", (-2.6, -1.6, 3.0), (-2.6, -.2, 3.0), .5, .5, 8)
    roue(m, -2.6, -2.1, 3.45, 3.4, "Y", True)
    with m.a(7.6, -3.2, .5, 15, Matrix.Rotation(math.radians(8), 4, "X")):
        roue(m, 0, 0, 0, 3.0, "Z")
    m.poutre("CheneC", (5.6, .9, 1.4), (12.6, 2.6, .25), .6, .55)
    m.poutre("CheneC", (5.6, .9, 3.6), (8.4, 1.5, 3.0), .55, .5, fin=.6)
    for x, y, rz in ((-6.6, -3.0, 20), (-4.4, -4.6, -30)):
        bloc(m, "Chene", (x, y, .8), (2.2, 1.7, 1.7), rz, (8, 0), 2, .07, .02)
        for dx in (-.65, .65):
            with m.a(x, y, .8, rz, Matrix.Rotation(math.radians(8), 4, "X")):
                m.bc("Rouille", dx, 0, 0, .25, 1.86, 1.86)
    lance(m, 3.0, -4.2, 6.0, 20, 62)
    a = Vector((-1.0, -5.2, .2))
    m.cyl("Hampe", tuple(a), tuple(a + Vector((7.5, -.6, .1))), .19, .18, 6)
    rondache(m, (1.6, -3.6, .35), 1.7, 30, 8)
    debris_bois(m, 7, 10, 6.5, 0, -.5, (2, 4))
    cailloux(m, 7, 10, 6, (.5, 1.2))
    m.col((0, .9, 3.0), (12.4, 2.4, 6.2))
    m.col((-2.6, -1.9, 3.4), (6.6, 1.0, 6.6))


def pierre_levee(m, x, y, h, w, ep, rz, pench, cle="Pierre"):
    """Pierre dressée brute : galet haut, taillé par pans, sommet inégal."""
    sub = 4 if not m.lod else 3 if m.lod == 1 else 2
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1.0)
    V = [Vector((math.copysign(abs(v.co.x) ** .55, v.co.x), math.copysign(abs(v.co.y) ** .55, v.co.y), math.copysign(abs(v.co.z) ** .5, v.co.z))) for v in bm.verts]
    bm.verts.index_update()
    F = [[v.index for v in f.verts] for f in bm.faces]
    bm.free()
    for _ in range(7):
        n = Vector((m.rng.gauss(0, 1), m.rng.gauss(0, 1), m.rng.gauss(0, .5))).normalized()
        d = max(v.dot(n) for v in V) * m.u(.82, .95)
        V = [v - n * (v.dot(n) - d) if v.dot(n) > d else v for v in V]
    dec = Vector((m.u(0, 40), 3, 5))
    out = []
    for v in V:
        u = (v.z + 1) / 2
        k = 1 - .28 * u
        p = Vector((v.x * w / 2 * k + .06 * w * noise.noise(v * 2.3 + dec), v.y * ep / 2 * k + .1 * ep * noise.noise(v * 2.7 + dec), lerp(-1.6, h, u)))
        if u > .75:
            p.z += (u - .75) * 4 * (.22 * w * v.x + .3 * noise.noise(Vector((v.x * 2, v.y * 2, 0)) + dec))
        out.append(p)
    with m.a(x, y, 0, rz, Matrix.Rotation(math.radians(pench), 4, "Y")):
        m.ajoute(cle, [tuple(p) for p in out], F)


@modele("tumulus_pierre", "lances", "tumulus", "Tertre herbu ras, ceinture de pierres, une pierre dressée au sommet.", True)
def tumulus(m):
    butte(m, 0, 0, 12.5, 11, 4.6, "Terre", 32)
    pierre_levee(m, 0, 0, 14.0, 4.6, 2.2, 8, 4)
    pierre_levee(m, 2.9, -1.2, 5.6, 2.0, 1.4, -20, 16, "PierreC")
    for i in range(20):
        a = TAU * i / 20
        if i == 15:
            continue
        s = m.u(1.9, 3.2)
        eclat(m, ("Pierre", "PierreB", "PierreC")[i % 3], (13.0 * math.cos(a), 11.4 * math.sin(a), s * .16), (s, s * m.u(.8, 1.1), s * .85), math.degrees(a) + 90, 6, .7, 3)
    for i in range(7):
        a = TAU * i / 7 + .3
        eclat(m, "PierreC", (3.6 * math.cos(a), 3.0 * math.sin(a), 4.2), (2.0, 1.6, 1.2), m.u(0, 180), 6, .7, 2)
    m.col((0, 0, .9), (21, 16, 1.8))
    m.col((0, 0, 2.2), (15, 12, 2.0))
    m.col((0, 0, 3.4), (9, 8, 1.8))
    m.col((0, 0, 9.0), (4.2, 2.2, 10))


@modele("tombe_soldat_a", "lances", "tombe", "Tombe simple : pierre levée et lit de cailloux, sans symbole.")
def tombe_a(m):
    butte(m, 0, -2.0, 2.3, 3.8, .7, "Terre")
    pierre_levee(m, 0, 1.6, 4.6, 2.9, 1.1, 4, 6)
    for i in range(13):
        x, y = (i % 3 - 1) * .95 + m.u(-.2, .2), -4.3 + (i // 3) * 1.0 + m.u(-.2, .2)
        s = m.u(.9, 1.35)
        eclat(m, ("Pierre", "PierreB", "PierreC")[i % 3], (x, y, .5 + .2 * (i % 3 == 1)), (s, s * .9, s * .7), m.u(0, 180), 6, .75, 2)
    m.col((0, 1.6, 2.3), (2.8, 1.2, 4.6))
    m.col((0, -2.3, .5), (3.2, 5.0, 1.0))


@modele("tombe_soldat_b", "lances", "tombe", "Tombe simple : pierre penchée, sa compagne brisée et un vieux bouclier posé.")
def tombe_b(m):
    butte(m, 0, -.8, 3.4, 3.2, .8, "Terre")
    pierre_levee(m, -.9, 1.0, 3.8, 2.5, 1.2, -9, -13, "PierreB")
    pierre_levee(m, 1.9, 1.3, 1.6, 1.7, 1.0, 20, 8)
    eclat(m, "Pierre", (2.6, -.6, .45), (2.2, 1.3, .9), 35, 6, .55, 3)
    rondache(m, (-.6, -1.5, 1.15), 1.35, -10, 26)
    cailloux(m, 10, 3.0, 2.7, (.7, 1.3), "PierreC", (0, -.6))
    m.col((-.9, 1.0, 1.9), (2.4, 1.3, 3.8))
    m.col((1.9, 1.3, .8), (1.7, 1.1, 1.6))


# ================================================================================================ 3. Champ des Géants
@modele("casque_geant", "geants", "casque", "Casque de géant à demi enterré ; on entre par l'ouverture du visage (10 de large, 10 de haut).", True)
def casque(m):
    R, H = 12.0, 19.0

    def surf(u, z, gonf=0.0):
        a = -math.pi / 2 + TAU * u
        k = 1.0 if z <= 8 else math.sqrt(max(0.0, 1 - ((z - 8) / (H - 8)) ** 2.1))
        r = (R + gonf) * max(.05, k) * (1 + .05 * max(0, 1 - z / 4)) * (1 + .012 * noise.noise(Vector((math.cos(a) * 3, math.sin(a) * 3, z * .3))))
        return Vector((r * math.cos(a), r * math.sin(a) * 1.08, z))
    Z = [-3.0, -.5, 2.0, 4.5, 7.0, 9.5, 11.4, 13.2, 14.8, 16.2, 17.4, 18.3, 18.85]

    def zz(v):
        x = v * (len(Z) - 1)
        i = min(len(Z) - 2, int(x))
        return lerp(Z[i], Z[i + 1], x - i)

    def porte(u, v):
        a = min(u, 1 - u) * 360
        z = zz(v)
        breche = math.hypot((u * 360 - 128) / 17, (z - 13.0) / 2.6) < 1
        return (a < 26 and z < 10.0) or breche
    plaque_courbe(m, "Fer", lambda u, v: tuple(surf(u % 1.0, zz(v))), 40, len(Z) - 1, .9, porte)
    m.tour("Fer", [(1.9, 18.2), (1.5, 18.9), (1.2, 19.1), (.6, 19.5), (.9, 20.3), (.05, 21.2)], 12)
    n = 40 if not m.lod else 18
    # bandeau et nervures
    for k in range(n):
        u0, u1 = k / n, (k + 1) / n
        if not porte((u0 + u1) / 2 % 1, .42) and min((u0 + u1) / 2, 1 - (u0 + u1) / 2) * 360 > 26:
            lisse(m, "FerS", [[tuple(surf(u, z, g)) for z, g in ((9.2, .2), (10.9, .2), (10.9, .9), (9.2, .9))] for u in (u0 - .002, u1 + .002)])
            if k % 3 == 0:
                p = surf((u0 + u1) / 2, 10.05, 1.0)
                m.tour("FerB", [(.45, -.45), (.4, .2), (.05, .5)], 8, *p)
    for u in (0, .25, .5, .75):
        zs = [z for z in Z if z >= (10.9 if u == 0 else 10.0)]
        if len(zs) > 2:
            m.tube("FerS", [tuple(surf(u, z, .55)) for z in zs], .55, 6)
    # encadrement du visage, nasal et protège-joues
    for s in (-1, 1):
        u = (s * 27 / 360) % 1
        m.tube("FerB", [tuple(surf(u, z, .25)) for z in (-2.5, 1.0, 4.5, 7.0, 9.5, 10.4)], .62, 8)
        for z in (1.5, 4.5, 7.5):
            clou(m, tuple(surf((s * 33 / 360) % 1, z, .62)), .42)
    m.tube("FerB", [tuple(surf((a / 360) % 1, 10.5, .35)) for a in (-27, -18, -9, 0, 9, 18, 27)], .6, 8)
    lisse(m, "Fer", [[(-w, y - .35, z), (w, y - .35, z), (w, y + .35, z), (-w, y + .35, z)] for w, y, z in
                     ((.75, surf(0, 8.4).y - .9, 8.4), (1.0, surf(0, 9.6).y - .9, 9.6), (1.4, surf(0, 11.2).y - .9, 11.2))])
    # terre accumulée, rochers
    butte(m, -11.5, 4, 6, 8, 2.6, "Terre")
    butte(m, 11, 6, 6, 7, 2.0, "Terre")
    butte(m, 0, 13, 8, 4, 2.2, "Terre")
    for x, y, t in ((-13, -6, 5.0), (12.5, -7, 3.4), (14, 2, 4.2), (-6, 14, 3.6), (8.5, -12, 2.2)):
        eclat(m, "Roche", (x, y, t * .2), (t, t * .85, t * .75), m.u(0, 180), 7, .65, 3)
        m.col((x, y, t * .25), (t * .8, t * .7, t * .6))
    for k in range(16):                                          # parois : boîtes en couronne, l'ouverture reste libre
        a = -90 + k * 22.5
        if abs((a + 90 + 180) % 360 - 180) < 30:
            continue
        r = math.radians(a)
        m.col((R * math.cos(r), R * 1.08 * math.sin(r), 5.5), (1.3, 4.9, 11), a)
    for s in (-1, 1):
        m.col((s * 6.9, -11.2, 5.0), (3.4, 2.0, 10))
    m.col((0, -10.5, 13.0), (11, 2.0, 4))
    m.col((0, 0, 17.0), (13, 13, 2.0))
    for x, y, a in ((0, -8, 0), (0, 8, 0), (-8, 0, 90), (8, 0, 90)):
        m.col((x, y, 13.6), (13, 4.5, 2.0), a)
    m.point("interieur", 0, 0, .5)
    m.point("entree", 0, -15, 0)


def doigt(m, pts, w, h):
    """Doigt de gantelet : lames qui se chevauchent le long des points."""
    P = [Vector(p) for p in pts]
    for i, (a, b) in enumerate(zip(P, P[1:])):
        d = (b - a).normalized()
        s = d.cross(Vector((0, 0, 1))).normalized()
        v = s.cross(d).normalized()
        k = 1 - .14 * i
        n = 8 if not m.lod else 5
        S = []
        for t, g in ((-.14, 1.06), (.12, 1.13), (.55, .92), (.98, .84)):
            o = a.lerp(b, t)
            S.append([o + s * math.cos(TAU * j / n) * w / 2 * k * g + v * math.sin(TAU * j / n) * h / 2 * k * g for j in range(n)])
        V = [tuple(p) for sec in S for p in sec]
        F = [(q * n + j, q * n + (j + 1) % n, (q + 1) * n + (j + 1) % n, (q + 1) * n + j) for q in range(3) for j in range(n)]
        F += [tuple(range(n))[::-1], tuple(range(3 * n, 4 * n))]
        m.ajoute("Fer" if i % 2 == 0 else "FerB", V, F)
        if not m.lod:
            m.tour("FerS", [(.45 * k, -.3), (.36 * k, .25), (.04, .48 * k)], 8, *(a.lerp(b, .08) + v * h / 2 * k * 1.04))
            for j in (-1, 1):
                clou(m, tuple(a.lerp(b, .15) + s * j * w / 2 * k * 1.08), .3)
    eclat(m, "FerS", tuple(P[-1]), (w * .65, w * .65, h * .55), 0, 3, .9, 2)


@modele("gantelet_geant", "geants", "gantelet", "Gantelet de géant posé paume contre terre, doigts enfoncés, manchette ouverte.", True)
def gantelet(m):
    # manchette évasée, ouverte vers +Y
    def manch(u, v):
        a = TAU * u
        rx = lerp(4.0, 6.2, v) * (1 + .1 * max(0, v - .85) * 6)
        rz = lerp(2.8, 4.6, v)
        y = lerp(3.0, 14.0, v) + (.9 * noise.noise(Vector((math.cos(a) * 2.5, math.sin(a) * 2.5, 3))) if v > .99 else 0)
        return (rx * math.cos(a), y, lerp(3.0, 3.6, v) + rz * math.sin(a))
    plaque_courbe(m, "Fer", lambda u, v: manch(u % 1.0, v), 28, 8, .7, lambda u, v: math.hypot((u - .17) / .06, (v - .7) / .2) < 1)
    for v, r, cle in ((0.02, .5, "FerB"), (.42, .28, "FerS"), (.98, .55, "FerB")):
        boucle(m, cle, [manch(i / 28, v) for i in range(28)], r)
        for i in range(0, 28, 3):
            p = Vector(manch(i / 28, min(.9, max(.1, v + .08))))
            if p.z > 1:
                clou(m, tuple(p + Vector((p.x, 0, p.z - 3.3)).normalized() * .45), .36)
    # lames du poignet et du dos de la main
    for i, (y, rx, rz, z) in enumerate(((3.6, 4.2, 3.0, 2.9), (1.4, 4.5, 2.8, 2.8), (-.8, 4.9, 2.7, 2.7), (-3.0, 5.3, 2.6, 2.5))):
        n = 20 if not m.lod else 10
        S = []
        for t, g in ((-1.6, .9), (-1.3, 1.02), (.5, 1.0), (1.5, .94)):
            S.append([(rx * g * math.cos(TAU * j / n), y + t, z + rz * g * math.sin(TAU * j / n) + .1 * i) for j in range(n)])
        V = [p for sec in S for p in sec]
        F = [(q * n + j, q * n + (j + 1) % n, (q + 1) * n + (j + 1) % n, (q + 1) * n + j) for q in range(3) for j in range(n)]
        F += [tuple(range(n))[::-1], tuple(range(3 * n, 4 * n))]
        m.ajoute("Fer" if i % 2 else "FerB", V, F)
        for s in (-1, 1):
            clou(m, (s * rx * .72, y - .4, z + rz * .7 + .2), .4)
    for x, z1, lg in ((-3.9, 4.6, .88), (-1.3, 5.2, 1.0), (1.3, 5.2, 1.05), (3.9, 4.4, .85)):
        doigt(m, [(x, -3.4, z1 - 1.0), (x * 1.08, -3.4 - 4.0 * lg, z1), (x * 1.14, -3.4 - 7.4 * lg, z1 - 1.6), (x * 1.18, -3.4 - 9.6 * lg, -.6)], 2.7, 2.6)
    doigt(m, [(-3.8, 1.2, 2.6), (-7.6, -1.6, 2.9), (-9.2, -5.4, 1.3), (-9.4, -7.6, -.5)], 3.0, 2.8)
    butte(m, 4, 8, 8, 7, 1.7, "Terre")
    butte(m, -2, -12, 8, 3.5, 1.0, "Terre")
    for x, y, t in ((8.5, -6, 3.0), (-9, 6, 4.2), (7, 13, 2.6), (-6, -12, 2.0)):
        eclat(m, "Roche", (x, y, t * .2), (t, t * .85, t * .75), m.u(0, 180), 7, .65, 3)
    m.col((0, 8.5, 3.6), (10.5, 11, 7.6))
    m.col((0, 0, 2.8), (9.5, 7, 5.6))
    m.col((0, -7.5, 2.4), (11, 7.5, 4.8))
    m.col((-7.5, -3, 1.8), (4, 8, 3.6))


@modele("bouclier_geant", "geants", "bouclier", "Écu de géant appuyé contre un rocher, fendu en haut, cerclage et umbo.", True)
def bouclier_geant(m):
    H, W = 24.0, 17.0

    def larg(v):
        return W / 2 * (min(1.0, .06 + 1.5 * v ** .72) if v < .75 else 1.0)

    def haut(u):
        return H - 3.4 * max(0, 1 - abs(u - .68) / .13) - .7 * abs(noise.noise(Vector((u * 9, 2, 1)))) + .9 * math.sin(math.pi * u)

    def f(u, v):
        x = (u - .5) * 2 * larg(v)
        return Vector((x, -2.0 * math.cos((u - .5) * math.pi * .9), -1.6 + v * haut(u)))
    with m.a(0, 0, 0, 0, Matrix.Rotation(math.radians(-20), 4, "X") @ Matrix.Rotation(math.radians(5), 4, "Y")):
        plaque_courbe(m, "Fer", lambda u, v: tuple(f(u, v)), 20, 24, 1.0)
        for u in (0, 1):
            m.tube("FerB", [tuple(f(u, i / 24)) for i in range(25)], .62, 8)
        m.tube("FerB", [tuple(f(i / 20, 1)) for i in range(21)], .62, 8)
        for u in (.05, .95):
            for i in range(3, 24, 3):
                clou(m, tuple(f(u, i / 24) + Vector((0, -.6, 0))), .45)
        for i in range(1, 20, 2):
            clou(m, tuple(f(i / 20, .93) + Vector((0, -.6, 0))), .45)
        m.tube("FerS", [tuple(f(.5, i / 16) + Vector((0, -.45, 0))) for i in range(1, 16)], .75, 8)
        m.tube("FerS", [tuple(f(i / 16, .66) + Vector((0, -.45, 0))) for i in range(1, 16)], .75, 8)
        c = f(.5, .66)
        with m.a(c.x, c.y - .7, c.z, 0, Matrix.Rotation(math.radians(90), 4, "X")):
            m.tour("FerB", [(3.1, -.5), (2.8, .3), (2.0, .5), (1.6, 1.4), (.8, 1.9), (.03, 2.05)], 20)
            for i in range(8):
                clou(m, (2.45 * math.cos(TAU * i / 8), 2.45 * math.sin(TAU * i / 8), .55), .32, "FerS")
    for c, t, a in (((-1.0, 9.0, 5.0), (15, 9.5, 17), 10), ((6.5, 9.5, 2.5), (10, 9, 10), -30), ((-8, 8, 1.0), (7, 8, 7), 45), ((-2, 10.5, 11.0), (7, 7, 9), 60)):
        eclat(m, "Roche", c, t, a, 9, .65, 4)
    butte(m, 0, 0, 10, 5, 1.4, "Terre")
    cailloux(m, 10, 11.5, 8, (1.0, 2.6), "Roche", (0, 3))
    m.col((0, 1.5, 4.5), (15, 3.0, 9))
    m.col((0, 4.5, 14.0), (15, 3.0, 11))
    m.col((-1, 10.5, 5.5), (15, 7, 11))


def assise(m, cle, x0, x1, y0, ep, z, h, lg=3.4, dec=0.0):
    """Un rang de pierres de x0 à x1."""
    x = x0
    k = 0
    while x < x1 - .3:
        w = min(x1 - x, lg * m.u(.7, 1.3) * (.6 if k == 0 and dec else 1))
        if x1 - (x + w) < 1.2:
            w = x1 - x
        bloc(m, m.rng.choice((cle, cle, "PierreB", "PierreC")), (x + w / 2, y0 + m.u(-.12, .12), z + h / 2), (w - .07, ep * m.u(.95, 1.05), h - .03), m.u(-1.2, 1.2), (0, 0),
             2, .11, .035)
        x += w
        k += 1


@modele("arche_brisee", "geants", "arche", "Grande arche brisée au sommet : passage de 12 de large, claveaux tombés au sol.", True)
def arche_brisee(m):
    for s, rangs in ((-1, 7), (1, 6)):
        x = s * 8.5
        bloc(m, "PierreC", (x, 0, .1), (6.6, 6.2, 3.4), 0, (0, 0), 4, .12, .03)
        for i in range(rangs):
            z = 1.8 + i * 2.0
            if i % 2:
                for k in (-1, 1):
                    bloc(m, "Pierre" if k * s > 0 else "PierreB", (x + k * 1.25, m.u(-.1, .1), z + 1.0), (2.46, 4.8, 1.97), m.u(-2, 2), (0, 0), 3, .12, .03)
            else:
                bloc(m, ("Pierre", "PierreB")[i // 2 % 2], (x, 0, z + 1.0), (5.1, 5.0, 1.97), m.u(-2, 2), (0, 0), 4, .11, .03)
        zs = 1.8 + rangs * 2.0
        bloc(m, "PierreB", (x, 0, zs + .45), (6.2, 5.6, .95), 0, (0, 0), 4, .14, .02)
        m.col((x, 0, (zs + .9) / 2), (5.6, 5.2, zs + .9))
    # claveaux : trois à droite, six à gauche, sommet manquant
    for s, n, z0 in ((-1, 6, 16.7), (1, 3, 14.7)):
        R = 8.5
        for i in range(n):
            a0, a1 = math.radians(i * 12.0), math.radians(i * 12.0 + 12.0)
            r0, r1 = R - 1.7, R + 1.7 + (.35 if i % 2 else 0)
            q = [(s * r0 * math.cos(a0), z0 + r0 * math.sin(a0)), (s * r1 * math.cos(a0), z0 + r1 * math.sin(a0)),
                 (s * r1 * math.cos(a1), z0 + r1 * math.sin(a1)), (s * r0 * math.cos(a1), z0 + r0 * math.sin(a1))]
            pts = [(x, y, z) for y in (-2.45, 2.45) for x, z in q]
            V = []
            c = sum((Vector(p) for p in pts), Vector()) / 8
            for p in pts:
                V.append(tuple(Vector(p).lerp(c, m.u(0, .025))))
            m.ajoute(("Pierre", "PierreB", "PierreC")[i % 3], V, [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)])
        for i in range(n):
            a = math.radians(i * 12 + 6)
            m.col((s * R * math.cos(a), 0, z0 + R * math.sin(a)), (3.2, 4.9, 2.4))
    for x, y, z, t, rz, incl in ((1.5, -4.6, .7, (3.6, 3.4, 2.4), 25, (12, 6)), (-2.6, 4.8, .5, (3.2, 3.6, 2.2), -40, (-8, 14)), (4.2, 3.4, .4, (2.4, 2.8, 2.0), 60, (20, -10)),
                                 (13.0, -3.8, .5, (2.8, 2.2, 1.8), -15, (5, 18))):
        bloc(m, "Pierre", (x, y, z), t, rz, incl, 4, .2, .08)
        m.col((x, y, z), t, rz)
    cailloux(m, 12, 13, 5.5, (.8, 1.8))


def tambour(m, c, R, lg, axe, rz=0.0, roul=0.0, casse=0.0, cle="Pierre"):
    """Tambour de colonne cannelé, fermé ; axe Z local puis couché par la matrice."""
    n = 32 if not m.lod else 16 if m.lod == 1 else 8
    zs = [0, .12, lg * .34, lg * .67, lg - .12, lg]
    ks = [.93, 1.0, 1.0, 1.0, 1.0, .93]
    M = Matrix.Rotation(math.radians(90), 4, "Y") if axe == "X" else Matrix.Identity(4)
    dec = m.u(0, 30)
    with m.a(*c, rz, Matrix.Rotation(math.radians(roul), 4, "X") @ M):
        V = []
        for j, (z, k) in enumerate(zip(zs, ks)):
            for i in range(n):
                a = TAU * i / n
                r = R * k * (1 if i % 2 == 0 or m.lod == 2 else .9) * (1 + .02 * noise.noise(Vector((i, j, dec))))
                zz = z - lg / 2
                if casse and j >= len(zs) - 2:
                    zz += casse * noise.noise(Vector((math.cos(a) * 1.8 + dec, math.sin(a) * 1.8, 0)))
                if casse and j >= 2:
                    pass
                e = noise.noise(Vector((math.cos(a) * 2.5 + dec, math.sin(a) * 2.5, z * .5)))
                if e > .28 and j in (1, 4):
                    r *= .82
                V.append((r * math.cos(a), r * math.sin(a), zz))
        F = [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(len(zs) - 1) for i in range(n)]
        F += [tuple(range(n))[::-1], tuple(range((len(zs) - 1) * n, len(zs) * n))]
        m.ajoute(cle, V, F)


@modele("colonne_tombee", "geants", "colonne", "Colonne abattue : socle debout, tambours cannelés alignés au sol, chapiteau.", True)
def colonne(m):
    R = 2.8
    bloc(m, "PierreC", (-15.5, 0, .1), (8.4, 8.4, 3.6), 0, (0, 0), 4, .14, .03)
    tambour(m, (-15.5, 0, 2.6), 3.5, 1.6, "Z", cle="PierreB")
    tambour(m, (-15.5, 0, 5.8), R, 5.0, "Z", casse=2.0)
    m.col((-15.5, 0, 3.0), (7.0, 7.0, 6.0))
    x = -9.4
    for i, (lg, dy, rz, roul) in enumerate(((5.6, .2, 3, 10), (6.4, -.6, -6, 35), (5.0, .9, 9, -20), (4.6, 2.2, 22, 55))):
        z = R * .78 - .2 * i
        tambour(m, (x + lg / 2, dy, z), R * (1 - .03 * i), lg, "X", rz, roul, .5 if i == 3 else .25, ("Pierre", "PierreB")[i % 2])
        m.col((x + lg / 2, dy, z), (lg, R * 1.75, R * 1.75), rz)
        x += lg + .7
    tambour(m, (x + 2.0, 4.6, 1.2), 3.5, 1.4, "X", 30, 15, cle="PierreB")
    bloc(m, "PierreB", (x + 3.6, 5.6, 1.6), (1.6, 7.0, 6.8), 30, (0, 6), 4, .16, .04)
    m.col((x + 3.0, 5.2, 2.0), (4.0, 7.0, 5.0), 30)
    butte(m, 1, 2.6, 10, 4, .9, "Terre")
    cailloux(m, 14, 19, 6.5, (.8, 2.0))


@modele("mur_eboule", "geants", "mur", "Pan de mur à la crête éboulée, baie vide, blocs tombés.", True)
def mur(m):
    h = 1.9
    hauts = lambda x: 16.5 - 6.0 * borne((x + 2) / 9) - 4.0 * borne((x - 9) / 4) + 2.2 * noise.noise(Vector((x * .45, 1, 2))) - 4.0 * borne((-x - 9) / 4)
    bloc(m, "PierreC", (0, 0, -.6), (27.0, 4.4, 3.0), 0, (0, 0), 5, .1, .03)
    for j in range(9):
        z = .9 + j * h
        xs = [x for x in np.arange(-12.5, 12.6, .5) if hauts(x) >= z + h * .6]
        if not xs:
            continue
        x0, x1 = xs[0] - .25 + (.7 if j % 2 else 0), xs[-1] + .25
        if 2 <= j <= 4:                                          # la baie
            for a, b in ((x0, -6.0), (-1.0, x1)):
                if b - a > 1:
                    assise(m, "Pierre", a, b, 0, 3.4, z, h, 3.4, j % 2)
        else:
            assise(m, "Pierre", x0, x1, 0, 3.4, z, h, 3.4, j % 2)
    bloc(m, "PierreB", (-3.5, -.1, .9 + 5 * h + .15), (7.2, 3.9, 1.1), 0, (0, 0), 4, .12, .02)    # linteau (porté par le rang de la baie)
    bloc(m, "PierreB", (-3.5, -.3, .9 + 2 * h - .2), (6.4, 4.0, .6), 0, (0, 0), 3, .14, .02)
    for i in range(11):
        x, y = m.u(-11, 13), (-1 if i % 3 else 1) * m.u(2.8, 6.0)
        t = (m.u(2.0, 3.4), m.u(1.6, 2.8), m.u(1.3, 1.9))
        bloc(m, ("Pierre", "PierreB", "PierreC")[i % 3], (x, y, t[2] * .25), t, m.u(0, 180), (m.u(-18, 18), m.u(-18, 18)), 2, .18, .08)
        m.col((x, y, t[2] * .25), t, 0)
    butte(m, 9, -2.6, 6, 3.5, 1.6, "Terre")
    cailloux(m, 14, 13.5, 5.5, (.7, 1.6))
    for a, b, z1 in ((-12, -6, 13), (-6, -1, 4.7), (-1, 5, 14), (5, 12, 9)):
        m.col(((a + b) / 2, 0, z1 / 2), (b - a, 3.4, z1))
    m.col((-3.5, 0, 11.5), (5, 3.6, 3.6))


@modele("escalier_perdu", "geants", "escalier", "Escalier de pierre qui monte dans le vide : marches praticables de 1 de haut, palier rompu.", True)
def escalier(m):
    n, pas, larg = 14, 1.8, 9.0
    x0 = -13.0
    for i in range(n):
        x = x0 + i * pas
        z = i + 1.0
        # dalle de marche, en deux pierres
        coupe = m.u(-1.2, 1.2)
        for a, b in ((-larg / 2, coupe), (coupe, larg / 2 - (m.u(.4, 1.8) if i % 4 == 2 else 0))):
            bloc(m, ("Pierre", "PierreB")[(i + (a > -4)) % 2], (x + pas / 2, (a + b) / 2, z - .5), (pas + .12, b - a - .06, 1.0), 0, (0, 0), 2, .13, .02)
        m.col((x + pas / 2, 0, z - .5), (pas, larg, 1.0))
    for i in range(1, n, 2):                                     # massif porteur, par rangs
        x = x0 + i * pas
        w = 2 * pas
        z = -1.0
        top = i + .1
        while z < top - .2:
            h = min(2.4, top - z)
            if top - (z + h) < .8:
                h = top - z
            if i < 9 or z < 3.0 or z + h > top - 3.2:            # arche de décharge sous le haut de la volée
                bloc(m, ("Pierre", "PierreC", "Pierre")[(i + int(z)) % 3], (x + w / 2 - pas / 2, m.u(-.1, .1), z + h / 2), (w - .05, larg - 1.0, h - .02), 0, (0, 0), 1, .08, .025)
            z += h
    for x, top in ((x0 + 9 * pas, 7.2), (x0 + 13 * pas, 11.2)):  # piles de l'arche
        z = -1.0
        while z < top - .1:
            h = min(2.2, top - z)
            bloc(m, "PierreC", (x + pas / 2, 0, z + h / 2), (pas * 2 - .3, larg - .7, h - .02), m.u(-1, 1), (0, 0), 3, .1, .03)
            z += h
        m.col((x + pas / 2, 0, top / 2), (pas * 2, larg - .8, top))
    xf = x0 + n * pas
    bloc(m, "PierreB", (xf + .7, -.6, n - .55), (2.0, 7.2, 1.0), 4, (0, 0), 4, .24, .06)
    m.col((xf + .6, -.6, n - .55), (1.6, 7.0, 1.0))
    for s in (-1, 1):                                            # restes de garde-corps
        for i in (0, 1, 2, 6, 7, 11):
            if s > 0 and i == 1:
                continue
            x = x0 + i * pas + pas / 2
            hb = 2.6 if i not in (2, 7) else 1.4
            bloc(m, "PierreB", (x, s * (larg / 2 - .45), i + 1.0 + hb / 2 - .1), (1.0, .9, hb), 0, (0, 0), 3, .16, .03)
            m.col((x, s * (larg / 2 - .45), i + 1.0 + hb / 2), (1.0, .9, hb))
    for i in range(8):
        x, y = m.u(2, 17), (-1 if i % 2 else 1) * m.u(5.5, 8.5)
        t = (m.u(1.8, 3.0), m.u(1.4, 2.4), m.u(1.1, 1.6))
        bloc(m, ("Pierre", "PierreB", "PierreC")[i % 3], (x, y, t[2] * .25), t, m.u(0, 180), (m.u(-20, 20), m.u(-20, 20)), 2, .2, .08)
        m.col((x, y, t[2] * .25), t)
    cailloux(m, 8, 15, 6.5, (.8, 1.8))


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
        f = os.path.join(SORTIE, nom + ".glb")
        m, tri, (mn, mx) = exporter(r, f)
        total = sum(tri.values())
        grand = max(mx[i] - mn[i] for i in range(3)) > 20
        e = dict(nom=nom, lieu=r["lieu"], type=r["type"], fichier=nom + ".glb", facade="-Y", visitable=nom == "casque_geant",
                 triangles=dict(total=total, **tri), taille=arr([mx[i] - mn[i] for i in range(3)]), emprise=dict(min=arr(mn), max=arr(mx)),
                 couleurs_defaut={k: list(m.mailles[k][3]) for k in tri}, couleurs_moyennes={k: list(m.mailles[k][4]) for k in tri},
                 matieres={k: m.mat_piece[k][0] for k in tri}, textures={k: "RF_" + m.mat_piece[k][1] for k in tri if m.mat_piece[k][1]},
                 notes=r["notes"], points=m.points,
                 collisions=[dict(centre=arr(c), taille=arr(s), rot_z=round(math.degrees(rz), 2), pente=round(math.degrees(p), 2)) for c, s, rz, p in m.collisions])
        e.update(r["plus"])
        cols = {p: m.mailles[p][3] for p in tri}
        e["lod"] = []
        for n, part in ((1, .34), (2, .08)):
            if n == 2 and not grand:
                break
            g = f"{nom}_LOD{n}.glb"
            _, tl, _ = exporter(r, os.path.join(SORTIE, g), n, max(150, int(total * part)), cols)
            e["lod"].append(dict(fichier=g, triangles=sum(tl.values())))
        anciens[nom] = e
        print(f"MODELE {nom:20s} {total:5d} {tri} LOD {[x['triangles'] for x in e['lod']]} {e['taille']} ouverts={m.ouverts}", flush=True)
    d = dict(version=1, domaine=DOMAINE, unite="1 unité = 1 stud, Z haut, façade vers -Y (GLB : Y haut, façade vers +Z). z = 0 au sol ; le pied descend sous le sol (4 au plus).",
             angles="degres", rotation="rot_z tourne autour de la verticale.", couleurs="Couleur vue = couleurs_defaut de la pièce x couleur de sommet (COLOR_0, sRGB direct).",
             modeles=[anciens[r["nom"]] for r in MODELES if r["nom"] in anciens])
    with open(os.path.join(SORTIE, "manifeste.json"), "w", encoding="utf-8") as fh:
        json.dump(d, fh, indent=1, ensure_ascii=False)


# ================================================================================================ planche
class Vue:
    def __init__(self):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.d = {e["nom"]: e for e in O.lire_manifeste()["modeles"]}

    def poser(self, nom, x=0.0, y=0.0, z=0.0, rz=0.0):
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
        """Personnage de 5,5 studs."""
        m = O.Modele("temoin", {"_ao": 0, "Peau": ((222, 186, 144), "Peau"), "Habit": ((70, 100, 140), "Habit"), "Bas": ((160, 62, 48), "Bas"), "_matieres": dict(Peau=("SmoothPlastic", None), Habit=("SmoothPlastic", None), Bas=("SmoothPlastic", None))})
        for s in (-1, 1):
            m.bx("Bas", s * .5 - .45, -.5, 0, .9, 1, 2.0)
            m.bx("Peau", s * 1.5 - .45, -.5, 2.05, .9, 1, 2.0)
        m.bx("Habit", -1, -.5, 2.0, 2, 1, 2.1)
        m.bx("Peau", -.7, -.7, 4.1, 1.4, 1.4, 1.4)
        m.finir()
        O.poser("temoin", O.vers_meshes(m), Matrix.Translation((x, y, z)))


SOLS = dict(nefs=((204, 180, 138), "terre"), lances=((172, 146, 92), "terre"), geants=((108, 116, 86), "terre"))


def sc_nefs(v):
    v.poser("epave_couchee", -20, 14, 0, 8), v.poser("epave_proue", 28, 18, 0, 160), v.poser("epave_membrures", 12, -18, 0, -18)
    v.poser("mat_brise", -34, -10), v.poser("ancre_geante", -10, -20, 0, 10), v.poser("tas_planches", -22, -28), v.poser("tas_planches", 36, -10, 0, 60)
    v.temoin(-3, -24), v.temoin(10, -18), v.temoin(-28, -20)
    return (-22, -92, 36), (0, 0, 5), 38


def sc_lances(v):
    rg = random.Random(3)
    v.poser("tumulus_pierre", 8, 34), v.poser("chariot_renverse", -16, 2, 0, 15), v.poser("etendard_dechire", 4, 6, 0, -10)
    for i in range(34):
        x, y = rg.uniform(-46, 46), rg.uniform(-14, 52)
        if abs(x - 8) < 15 and 20 < y < 48 or abs(x + 16) < 11 and abs(y - 2) < 8:
            continue
        v.poser(rg.choice(("lances_bouquet_a", "lances_bouquet_b", "lances_bouquet_c", "lances_bouquet_a", "epee_plantee_a", "epee_plantee_b")), x, y, 0, rg.uniform(-40, 40))
    v.poser("bouclier_plante", 12, -6, 0, -15), v.poser("epee_plantee_a", -3, -10), v.poser("tombe_soldat_a", 20, -8, 0, 8), v.poser("tombe_soldat_b", 27, -5, 0, -12)
    v.temoin(0, -7), v.temoin(16, -11), v.temoin(-6, 8)
    return (4, -58, 20), (2, 10, 4), 34


def sc_geants(v):
    v.poser("casque_geant", -18, 18, 0, 14), v.poser("gantelet_geant", 14, -2, 0, -35), v.poser("bouclier_geant", 34, 30, 0, -18)
    v.poser("arche_brisee", 4, 42), v.poser("colonne_tombee", -26, -14, 0, 8), v.poser("mur_eboule", -44, 30, 0, 35), v.poser("escalier_perdu", 46, -2, 0, -12)
    v.temoin(-21, 2), v.temoin(3, -18), v.temoin(30, -10), v.temoin(3, 36)
    return (-12, -98, 36), (2, 12, 8), 36


def planche():
    petit = "--petit" in ARGS
    lw, lh, ncol = (320, 240, 6) if petit else (400, 300, 6)
    os.makedirs(BROUILLON, exist_ok=True)
    noms = [r["nom"] for r in MODELES]
    scenes = [("nefs", sc_nefs), ("lances", sc_lances), ("geants", sc_geants)]
    n = len(noms) + len(scenes)
    f = [os.path.join(BROUILLON, f"case_{i}{'p' if petit else ''}.png") for i in range(n)]
    choix = [int(k) for k in ARGS[ARGS.index("--cases") + 1].split(",")] if "--cases" in ARGS else range(n)
    for i in choix:
        v = Vue()
        if i < len(noms):
            r = MODELES[i]
            e = v.d[r["nom"]]
            v.poser(r["nom"])
            mn, mx = Vector(e["emprise"]["min"]), Vector(e["emprise"]["max"])
            c = (mn + mx) / 2
            c.z = max(2.8, mx.z * .42)
            v.temoin(mn.x - 2.0, max(mn.y + 1.0, min(0.0, mx.y)))
            c.x -= 1.5
            t = max(mx.x - mn.x + 5, (mx.y - mn.y) * .9, mx.z * 1.35, 11)
            cam, foc, res, ech = c + Vector((-.38, -1.0, .42)).normalized() * t * 1.75, 45, (lw, lh), 10
            lieu = r["lieu"]
        else:
            lieu, fn = scenes[i - len(noms)]
            cam, c, foc = fn(v)
            res, ech = (lw * 2, int(lh * 1.6)), 14
        O.ciel(False)
        rgb, tex = SOLS[lieu]
        O.sol("Terre", rgb, tex=tex)
        O.rendre(f[i], cam, c, foc, res, ech)
    if not all(os.path.exists(q) for q in f):
        return

    def lire(q, w, h):
        im = bpy.data.images.load(q)
        a = np.empty(w * h * 4, "f")
        im.pixels.foreach_get(a)
        return a.reshape(h, w, 4)
    lignes = math.ceil(len(noms) / ncol)
    sw, sh = lw * 2, int(lh * 1.6)
    H = lignes * lh + sh
    T = np.full((H, ncol * lw, 4), 1, "f")
    for i, q in enumerate(f[:len(noms)]):
        y = H - (i // ncol + 1) * lh
        T[y:y + lh, (i % ncol) * lw:(i % ncol + 1) * lw] = lire(q, lw, lh)
    for i, q in enumerate(f[len(noms):]):
        T[0:sh, i * sw:(i + 1) * sw] = lire(q, sw, sh)
    s = bpy.data.images.new("planche", ncol * lw, H)
    s.pixels.foreach_set(T.ravel())
    os.makedirs(O.APERCU, exist_ok=True)
    s.filepath_raw, s.file_format = os.path.join(BROUILLON if petit else O.APERCU, DOMAINE + ".png"), "PNG"
    s.save()
    print("PLANCHE", s.filepath_raw)


if "--planche" in ARGS:
    planche()
else:
    produire(ARGS[ARGS.index("--only") + 1].split(",") if "--only" in ARGS else None)
