"""Temple-Colosse : socle (matières, pièces, formes). Importé par temple_colosse.py.

Une forme = Maille (tableau de points + faces), versée dans une pièce avec k.met(matière, maille).
1 unité = 1 stud, Z vers le haut, façade vers -Y.
"""
import math
import os
import random
import sys
import zlib

import bpy  # avant bmesh
import bmesh
import numpy as np
from mathutils import Euler, Matrix, Vector

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [ICI, os.path.join(os.path.dirname(ICI), "carte")]
import commun  # noqa: E402
import temple_colosse_textures  # noqa: E402,F401  (ajoute ses matières à textures.TEXTURES)
from val_daube_nature_socle import (Maille, boite, bosse, bruit, compacter, coque, fourreau, grille_maille,  # noqa: E402,F401
                                    interp, lisse, section, tour, tube)

TAU = math.tau
NOM = "temple_colosse"
SCRATCH = os.environ.get("RF_BROUILLON", "/tmp/claude-0/s/466780341681/scratchpad/temple_colosse")
os.makedirs(SCRATCH, exist_ok=True)

bat = commun.Batiment(NOM, "Temple-Colosse", (2400, 2400), secteurs=(3, 3))
bat.angle_lisse = 40
for cle, rgb, mat, tex in (
        ("Verte", (146, 164, 140), "Limestone", "forgeron_appareil"),      # pierre verte appareillée
        ("Grise", (166, 166, 156), "Limestone", "forgeron_appareil"),      # pierre grise appareillée
        ("Claire", (190, 192, 176), "Limestone", "pierre_lisse"),          # moulures, chaînages
        ("Sombre", (92, 106, 96), "Slate", "pierre_sombre"),               # socles, fonds
        ("Relief", (158, 172, 148), "Limestone", "forgeron_relief"),       # panneaux sculptés
        ("Frise", (172, 178, 158), "Limestone", "forgeron_frise"),
        ("Dalles", (156, 164, 148), "Slate", "forgeron_dalles"),
        ("DallesB", (120, 134, 120), "Slate", "forgeron_dalles"),
        ("Bronze", (255, 255, 255), "CorrodedMetal", "forgeron_bronze"),
        ("Poli", (198, 158, 96), "Metal", "metal_martele"),                # bronze encore poli par les mains
        ("Fer", (74, 72, 70), "Metal", "metal_martele"),
        ("Ebauche", (176, 176, 160), "Rock", "forgeron_ebauche"),          # statues inachevées
        ("Roche", (126, 132, 118), "Rock", "forgeron_ebauche"),            # rocher, carrière
        ("Peau", (170, 180, 158), "Rock", "forgeron_roche"),               # peau du grand colosse
        ("PeauB", (140, 154, 136), "Rock", "forgeron_roche"),
        ("Mousse", (112, 142, 72), "LeafyGrass", "forgeron_mousse"),
        ("Feuille", (74, 122, 58), "LeafyGrass", "feuillage"),
        ("FeuilleB", (112, 150, 62), "LeafyGrass", "feuillage"),
        ("Fleur", (214, 118, 150), "Fabric", None),
        ("Racine", (126, 104, 80), "Wood", "ecorce"),
        ("Bois", (112, 82, 56), "Wood", "bois"),
        ("Corde", (164, 140, 98), "Fabric", None),
        ("Tissu", (150, 74, 52), "Fabric", "tissu_damas"),
        ("Terre", (92, 78, 56), "Ground", "gazon"),
        ("Papier", (206, 192, 156), "SmoothPlastic", "papier"),
        ("Os", (196, 186, 160), "Limestone", "ivoire")):
    bat.materiau(cle, rgb, mat, texture=tex)
bat.materiau("Eau", (96, 158, 150), "Glass", transparence=0.25, texture="forgeron_eau")
bat.materiau("Cascade", (206, 232, 228), "Glass", transparence=0.3, texture="forgeron_cascade")
bat.materiau("Ambre", (255, 176, 84), "Neon", emission=2.2)       # joints lumineux, très discrets
bat.materiau("Flamme", (255, 150, 52), "Neon", emission=5.0)
bat.materiau("Lueur", (196, 236, 168), "Neon", emission=2.5)      # champignons et lucioles
FEUILLES = {"Feuille", "FeuilleB", "Fleur"}                        # nappes à deux faces


def alea(nom):
    return random.Random(zlib.crc32(nom.encode()))


class Piece(commun.Kit):
    """Pièce de kit remplie avec des mailles ; convertie en bmesh au dernier moment (coupée au besoin en tranches)."""

    def __init__(self, bat_, nom, fichier):
        super().__init__(bat_, nom, fichier)
        self.lots = {}

    def met(self, mat, m, p=None, rz=0.0):
        assert mat in bat.materiaux, mat
        if isinstance(m, (list, tuple)):
            for q in m:
                self.met(mat, q, p, rz)
            return m
        if p is not None or rz:
            m = Maille(m.V.copy(), m.F).place(p or (0, 0, 0), rz)
        self.lots.setdefault(mat, []).append(m)
        return m

    def triangles(self, mat=None):
        return sum(m.triangles() for c, l in self.lots.items() for m in l if mat in (None, c))

    def fermer(self):
        for cle, lot in self.lots.items():
            V, F, n = [], [], 0
            for m in lot:
                V.append(m.V)
                F += [tuple(i + n for i in f) for f in m.F]
                n += len(m.V)
            V = np.concatenate(V)
            tri = sum(len(f) - 2 for f in F)
            parts = math.ceil(tri / (commun.TRI_MAX * 0.96))
            if parts > 1:                 # tranches selon le plus grand axe : chaque morceau reste compact
                axe = int(np.argmax(V.max(0) - V.min(0)))
                F.sort(key=lambda f: V[f[0], axe])
            cumul, lots = 0, [[] for _ in range(parts)]
            for f in F:
                lots[min(parts - 1, int(cumul * parts / tri))].append(f)
                cumul += len(f) - 2
            for q, fs in enumerate(lots):
                neuf = cle if q == 0 else f"{cle}_{'bcdefghijklmnopqrstuvw'[q - 1]}"
                if neuf not in bat.materiaux:
                    bat.materiaux[neuf] = dict(bat.materiaux[cle])
                c = compacter(Maille(V, fs))
                me = bpy.data.meshes.new("tmp")
                me.from_pydata(c.V.tolist(), [], c.F)
                bm = bmesh.new()
                bm.from_mesh(me)
                bmesh.ops.dissolve_degenerate(bm, dist=1e-4, edges=bm.edges)
                bpy.data.meshes.remove(me)
                self.groups[neuf] = (bm, bat.materiaux[neuf]["rgb"])
        self.lots = {}


def kit(nom, fichier="structure"):
    assert nom not in bat.kits and nom.isascii() and "__" not in nom, nom
    k = bat.kits[nom] = Piece(bat, nom, fichier)
    return k


def P(nom, x, y, z=0.0, rot=0.0, e=1.0):
    bat.poser(nom, x, y, z, rot, e)


def C(x0, x1, y0, y1, z0, z1):
    bat.col(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (x1 - x0, y1 - y0, z1 - z0))


# ------------------------------------------------------------------ formes

def bloc(x0, x1, y0, y1, z0, z1, b=0.35):
    """Boîte aux arêtes abattues, donnée par ses bornes."""
    return boite((x1 - x0, y1 - y0, z1 - z0), min(b, (min(x1 - x0, y1 - y0, z1 - z0)) * 0.4)).place(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2))


def aire(poly):
    p = np.asarray(poly, float)
    q = np.roll(p, -1, 0)
    return float((p[:, 0] * q[:, 1] - q[:, 0] * p[:, 1]).sum() / 2)


def _tri_poly(poly):
    """Triangule un polygone simple (éventuellement concave), sens direct."""
    from mathutils.geometry import tessellate_polygon
    r = []
    for t in tessellate_polygon([[Vector((x, y, 0)) for x, y in poly]]):
        a, b, c = (poly[i] for i in t)
        s = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
        r.append(tuple(t) if s > 0 else tuple(t[::-1]))
    return r


def extrude(poly, a, b, biseau=0.0, plan="xz"):
    """Polygone (u, v) tiré de a à b. plan xz : mur (épaisseur selon Y) ; xy : dalle (épaisseur selon Z)."""
    poly = [tuple(p) for p in poly]
    if aire(poly) < 0:
        poly = poly[::-1]
    n = len(poly)
    if biseau:
        q = np.array(poly, float)
        pr, su = np.roll(q, 1, 0), np.roll(q, -1, 0)
        d1, d2 = q - pr, su - q
        d1 /= np.maximum(np.linalg.norm(d1, axis=1, keepdims=True), 1e-9)
        d2 /= np.maximum(np.linalg.norm(d2, axis=1, keepdims=True), 1e-9)
        n1, n2 = np.stack([-d1[:, 1], d1[:, 0]], 1), np.stack([-d2[:, 1], d2[:, 0]], 1)
        m = n1 + n2
        m /= np.maximum((m * n1).sum(1, keepdims=True), 0.35)
        ins = q + m * biseau
        rangs = [(ins, a), (q, a + biseau), (q, b - biseau), (ins, b)]
    else:
        rangs = [(np.array(poly), a), (np.array(poly), b)]
    V = np.concatenate([np.column_stack([r[:, 0], r[:, 1], np.full(n, h)]) for r, h in rangs])
    F = [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for k in range(len(rangs) - 1) for i in range(n)]
    t = _tri_poly([tuple(p) for p in rangs[0][0]])
    F += [f[::-1] for f in t] + [tuple(i + (len(rangs) - 1) * n for i in f) for f in t]
    m = Maille(V, F)
    if plan == "xz":      # (u, v, h) -> (u, h, v) : renverse l'orientation
        m.V = m.V[:, [0, 2, 1]]
        m.F = [f[::-1] for f in m.F]
    return m


def profil(prof, chemin, ferme=False):
    """Profil [(saillie, hauteur)] tiré le long d'un chemin plan (saillie à droite du chemin), onglets justes, bouts fermés."""
    Q = np.asarray([(p[0], p[1], p[2] if len(p) > 2 else 0.0) for p in chemin], float)
    n = len(Q)
    R = []
    for i in range(n):
        d1 = Q[i] - Q[i - 1] if ferme or i else None
        d2 = Q[(i + 1) % n] - Q[i] if ferme or i < n - 1 else None
        d1, d2 = (d2 if d1 is None else d1)[:2], (d1 if d2 is None else d2)[:2]
        n1, n2 = (np.array([d[1], -d[0]]) / max(np.linalg.norm(d), 1e-9) for d in (d1, d2))
        b = n1 + n2
        b = b / max(0.3, np.linalg.norm(b))
        b = b / max(0.35, float(b @ n1))
        R.append([(Q[i, 0] + b[0] * s, Q[i, 1] + b[1] * s, Q[i, 2] + h) for s, h in prof])
    q = len(prof)
    V = np.array(R).reshape(-1, 3)
    F = [(i * q + j, ((i + 1) % n) * q + j, ((i + 1) % n) * q + j + 1, i * q + j + 1) for i in range(n if ferme else n - 1) for j in range(q - 1)]
    if not ferme:
        F += [tuple(range(q)), tuple(range((n - 1) * q, n * q))[::-1]]
    return Maille(V, F)


def rect(x0, x1, y0, y1, z=0.0):
    """Chemin fermé dont la saillie sort du rectangle."""
    return [(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)]


CORNICHE = [(0, 0), (.9, 0), (.9, .7), (1.5, 1.0), (2.3, 1.9), (2.6, 2.9), (2.6, 3.4), (3.6, 3.4), (3.6, 4.6), (3.0, 5.2), (0, 5.2)]
PLINTHE = [(0, 0), (3.2, 0), (3.2, 2.6), (2.7, 3.2), (1.6, 3.6), (1.2, 4.6), (.5, 5.0), (0, 5.0)]
JONC = [(0, -.8), (.6, -.7), (1.0, -.3), (1.0, .3), (.6, .7), (0, .8)]


def ech(prof, e):
    return [(a * e, b * e) for a, b in prof]


def anneau_brise(R, r, ep, n=3, jeu=0.10, pas=10, a0=0.0):
    """Anneau plat en n morceaux (dans le plan XZ, face vers -Y) : le signe des Premiers Forgerons."""
    l = []
    for k in range(n):
        A = np.linspace(TAU * k / n + jeu + a0, TAU * (k + 1) / n - jeu + a0, pas)
        poly = [(R * math.cos(a), R * math.sin(a)) for a in A] + [(r * math.cos(a), r * math.sin(a)) for a in A[::-1]]
        l.append(extrude(poly, -ep, 0.3, min(0.4, ep * 0.3, (R - r) * 0.2)))
    return l


def queue_aronde(l, h, ep):
    """Agrafe de bronze en double queue d'aronde, dans le plan XZ, saillante de ep vers -Y."""
    a, b, c = l / 2, h / 2, h * 0.2
    return extrude([(-a, -b), (0, -c), (a, -b), (a, b), (0, c), (-a, b)], -ep, 0.3, min(0.12, ep * 0.4))


def feuille(l, w, courbe=0.35, pli=0.18, n=4):
    """Feuille à deux faces, de la tige (origine) vers +X, qui retombe."""
    t = np.linspace(0, 1, n + 1)
    la = w / 2 * np.sin(np.pi * np.clip(t * 0.92 + 0.06, 0, 1)) ** 0.8
    x, z = l * t * (1 - 0.12 * t), l * (0.5 * t - (0.5 + courbe) * t ** 2)
    V = np.concatenate([np.stack([x, s * la, z + abs(s) * la * pli * 2], 1) for s in (-1, 0, 1)])
    F = []
    for a in (0, n + 1):
        for i in range(n):
            F.append((a + i, a + i + 1, a + i + n + 2, a + i + n + 1))
    m = Maille(V, F)
    m.F = [f[::-1] for f in m.F]          # dessus vers +Z
    return deux_faces(m)


def deux_faces(m):
    n = len(m.V)
    return Maille(np.concatenate([m.V, m.V]), m.F + [tuple(i + n for i in f[::-1]) for f in m.F])


def tige(m, p, rz=0.0, incl=0.0, e=1.0):
    """Place une feuille : incl > 0 la redresse."""
    return Maille(m.V.copy(), m.F).va(Matrix.Translation(p) @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Rotation(-incl, 4, "Y") @ Matrix.Scale(e, 4))


def touffe(rng, nb, l, w, p=(0, 0, 0), incl=(0.1, 1.1), n=3, courbe=0.45):
    """Rosette de feuilles."""
    r = Maille(np.zeros((0, 3)), [])
    for i in range(nb):
        r.plus(tige(feuille(l * rng.uniform(.65, 1.1), w * rng.uniform(.8, 1.2), courbe * rng.uniform(.6, 1.3), n=n), p,
                    TAU * (i + rng.random() * .7) / nb, rng.uniform(*incl)))
    return r


def fougere(rng, nb, l, p=(0, 0, 0), folioles=7):
    """Fougère : frondes arquées à folioles paires."""
    r = Maille(np.zeros((0, 3)), [])
    for i in range(nb):
        a, inc, L = TAU * (i + rng.random() * .6) / nb, rng.uniform(.6, 1.15), l * rng.uniform(.7, 1.1)
        t = np.linspace(0, 1, folioles + 1)[1:]
        for q, u in enumerate(t):
            x = L * u * math.cos(inc) * (1 + .25 * u)
            z = L * (math.sin(inc) * u - .62 * u ** 2.2)
            s = L * .30 * math.sin(math.pi * min(1, u * .86 + .1)) + .1 * L * (1 - u)
            pente = math.atan2(math.sin(inc) - 1.36 * u ** 1.2, math.cos(inc))
            for c in (-1, 1):
                f = feuille(s, L * .085, .5, .1, 1)
                f.va(Matrix.Translation(p) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Translation((x, 0, z)) @ Matrix.Rotation(-pente, 4, "Y") @ Matrix.Rotation(c * 1.15, 4, "Z"))
                r.plus(f)
        f = feuille(L * .16, L * .07, .4, .1, 1)
        r.plus(f.va(Matrix.Translation(p) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Translation((L * math.cos(inc) * 1.25, 0, L * (math.sin(inc) - .62))) @ Matrix.Rotation(.5, 4, "Y")))
    return r


def racine(pts, r0, r1, n=9, seg=5, s=0, bosses=.12):
    """Grosse racine : courbe adoucie, section cabossée, bouts fermés."""
    Q = np.asarray(pts, float)
    m = max(2, (len(Q) - 1) * seg + 1)
    K = interp(np.column_stack([np.arange(len(Q)), Q]), m)[:, 1:] if len(Q) > 2 else np.linspace(Q[0], Q[-1], m)
    t = np.linspace(0, 1, m)
    g = tube(K, list(r0 + (r1 - r0) * t ** .85), n)
    c = np.repeat(K, n, 0)
    d = g.V[:len(c)] - c
    k = 1 + bosses * 1.6 * bruit(g.V[:len(c)], max(r0, 1.0) * 1.6, s, 2)
    a = np.tile(np.arange(n) * TAU / n, m)
    k *= 1 + bosses * np.sin(a * 3 + np.repeat(t, n) * 5 + s)
    g.V[:len(c)] = c + d * k[:, None]
    return g


def liane(x, y, z0, z1, rng, r=.22, feuilles=6, ecart=1.6, taille=1.5):
    """Liane pendante (z0 haut -> z1 bas) : rend (tige, feuilles)."""
    n = max(4, int((z0 - z1) / 7))
    pts = [(x + ecart * math.sin(i * 1.3 + rng.random() * 2) * (i / n), y + ecart * .5 * math.cos(i * 1.7) * (i / n), z0 + (z1 - z0) * i / n) for i in range(n + 1)]
    f = Maille(np.zeros((0, 3)), [])
    for _ in range(feuilles):
        i = rng.randrange(1, n + 1)
        f.plus(tige(feuille(taille * rng.uniform(.7, 1.3), taille * .55, .5, n=2), pts[i], rng.random() * TAU, rng.uniform(-.7, .4)))
    return tube(pts, lambda t: r * (1 - .5 * t), 5), f


def pierre(rng, t, sub=2, rude=.16, s=None):
    """Bloc éboulé : boîte subdivisée, bosselée, aux coins mangés. Origine au centre du dessous."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=sub, use_grid_fill=True)
    bm.verts.index_update()
    V = np.array([v.co for v in bm.verts])
    F = [tuple(v.index for v in f.verts) for f in bm.faces]
    bm.free()
    q = V / np.maximum(np.abs(V).max(1, keepdims=True), 1e-9)
    rond = V / np.maximum(np.linalg.norm(V, axis=1, keepdims=True), 1e-9) * .62
    V = V * .78 + rond * .22
    g = rng.randrange(1000) if s is None else s
    V = V * (1 + rude * bruit(q, 1.1, g, 2)[:, None])
    V = V * np.asarray(t)
    V[:, 2] -= V[:, 2].min()
    return Maille(V, F)


def nappe(f, nu, nv, ferme=False):
    """Surface f(u, v) -> point ; la normale suit du x dv."""
    return grille_maille(np.array([[f(i / (nu if ferme else nu - 1), j / (nv - 1)) for i in range(nu)] for j in range(nv)], float), ferme)


def disque(R, z, n=32, r=0.0, a0=0.0):
    """Disque ou anneau plat, face vers le haut."""
    A = a0 + np.arange(n) * TAU / n
    e = np.stack([R * np.cos(A), R * np.sin(A), np.full(n, float(z))], 1)
    if r <= 0:
        return Maille(e, [tuple(range(n))])
    i = np.stack([r * np.cos(A), r * np.sin(A), np.full(n, float(z))], 1)
    return Maille(np.concatenate([e, i]), [(k, (k + 1) % n, (k + 1) % n + n, k + n) for k in range(n)])


def flamme(h=2.4, r=.7, s=0):
    return tour([(.01, 0), (r * .8, h * .08), (r, h * .25), (r * .75, h * .5), (r * .35, h * .78), (.01, h)], 8,
                lambda t, z: 1 + .16 * np.sin(3 * t + z * 2.2 + s)).place(rz=s)


# ------------------------------------------------------------------ rendu seulement (rien ici n'est exporté)

def comme_roblox():
    """L'envers des faces est invisible pour la caméra, comme dans Roblox."""
    for mat in bpy.data.materials:
        nt = mat.node_tree
        if not nt or "Principled BSDF" not in nt.nodes or "envers" in nt.nodes:
            continue
        p = nt.nodes["Principled BSDF"]
        g, l, x = nt.nodes.new("ShaderNodeNewGeometry"), nt.nodes.new("ShaderNodeLightPath"), nt.nodes.new("ShaderNodeMath")
        g.name, x.operation = "envers", "MULTIPLY"
        nt.links.new(g.outputs["Backfacing"], x.inputs[0])
        nt.links.new(l.outputs["Is Camera Ray"], x.inputs[1])
        t, mix = nt.nodes.new("ShaderNodeBsdfTransparent"), nt.nodes.new("ShaderNodeMixShader")
        out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
        for a, b in ((x.outputs[0], mix.inputs[0]), (p.outputs[0], mix.inputs[1]), (t.outputs[0], mix.inputs[2]), (mix.outputs[0], out.inputs[0])):
            nt.links.new(a, b)


def terrain(trou=None):
    """Sol de jungle pour les vues. trou = (x0, x1, y0, y1) laissé vide."""
    g = 9000
    x0, x1, y0, y1 = trou or (-1, 1, -1, 1)
    me = bpy.data.meshes.new("terrain")
    me.from_pydata([(-g, -g, -.2), (g, -g, -.2), (g, g, -.2), (-g, g, -.2), (x0, y0, -.2), (x1, y0, -.2), (x1, y1, -.2), (x0, y1, -.2)], [],
                   [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)])
    bat.materiau("TerrainVue", (70, 96, 52), "Grass", texture="gazon")
    me.materials.append(bat._materiau_blender("TerrainVue"))
    bpy.context.scene.collection.objects.link(bpy.data.objects.new("terrain", me))


def joueur(*points):
    """Repère d'échelle rouge de 5 studs (vues seulement)."""
    bat.materiau("JoueurVue", (190, 44, 38), "SmoothPlastic")
    me = bpy.data.meshes.new("joueur")
    V, F = [], []
    for c, t in (((-.5, 0, 1), (.9, 1, 2)), ((.5, 0, 1), (.9, 1, 2)), ((0, 0, 3), (2, 1, 2)), ((-1.5, 0, 3), (.9, 1, 2)), ((1.5, 0, 3), (.9, 1, 2)), ((0, 0, 4.6), (1.1, 1.1, 1.1))):
        m = boite(t, .12).place(c)
        F += [tuple(i + len(V) for i in f) for f in m.F]
        V += m.V.tolist()
    me.from_pydata(V, [], F)
    me.materials.append(bat._materiau_blender("JoueurVue"))
    for p in points:
        o = bpy.data.objects.new("joueur", me)
        o.location = p
        bpy.context.scene.collection.objects.link(o)
