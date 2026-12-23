"""Socle du domaine steppe_desert : maillages procéduraux, export GLB, LOD, manifeste, rendus.

Une pièce = un mesh = une couleur (nom de pièce = convention de docs/brief_modelisation_carte.md).
1 unité = 1 stud, Z vers le haut, base à z = 0. Graine par modèle : même graine, même GLB.
"""
import fcntl
import json
import math
import os
import random
import sys

import bpy
import bmesh
from mathutils import Matrix, Vector

ICI = os.path.dirname(os.path.abspath(__file__))
ART = os.path.dirname(os.path.dirname(ICI))
OUT = os.path.join(ART, "export", "carte", "steppe_desert")
PREV = os.path.join(ART, "preview", "carte")
MANIFEST = os.path.join(OUT, "manifeste.json")
TAU = math.tau
UP = Vector((0, 0, 1))
MAX_PIECE = 10000
EP = 0.0015  # épaisseur des rubans, pétales et autres minces

# Couleurs par défaut (sRGB 0-255). Palette REFONTE_CARTE §6.5, §6.6, §6.8.
COUL = {
    "palme_tronc": (138, 104, 70), "palme_a": (62, 112, 52), "palme_b": (118, 160, 60), "datte": (190, 112, 38),
    "acacia_tronc": (107, 70, 48), "acacia_a": (86, 106, 44), "acacia_b": (150, 160, 62),
    "herbe_a": (176, 128, 62), "herbe_b": (218, 178, 96), "epi": (236, 210, 150),
    "epine_bois": (112, 82, 62), "epine_a": (108, 112, 62), "epine_b": (154, 148, 82),
    "ruban_rouge": (216, 72, 58), "ruban_blanc": (240, 234, 220),
    "ocre": (201, 139, 74), "ombre_ocre": (107, 70, 48), "sable": (227, 193, 136), "gres": (186, 140, 100),
    "verre": (127, 196, 192), "bois": (122, 86, 56), "bois_clair": (164, 124, 82), "pierre": (168, 150, 128),
    "jungle": (47, 107, 62), "jungle_ombre": (30, 72, 48), "orchidee": (224, 122, 155), "ceiba": (134, 122, 104),
}


def args():
    return sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []


def opt(nom, defaut=None):
    a = args()
    return a[a.index(nom) + 1] if nom in a else defaut


def flag(nom):
    return nom in args()


def choisi(nom):
    """Filtre --only a,b (sous-chaînes)."""
    o = opt("--only")
    return o is None or any(x in nom for x in o.split(","))


def hn(sel, *a):
    """Bruit déterministe dans [-1, 1]."""
    s = float(sel)
    for i, x in enumerate(a):
        s += x * (12.9898 + 7.233 * i)
    h = math.sin(s) * 43758.5453
    return (h - math.floor(h)) * 2 - 1


def V(x, y=0.0, z=0.0):
    return Vector((x, y, z))


def polaire(a, r=1.0, z=0.0):
    return Vector((math.cos(a) * r, math.sin(a) * r, z))


def repere(n):
    n = Vector(n).normalized()
    u = n.orthogonal().normalized()
    return u, n.cross(u)


def pousse(rng, depart, d, L, nseg, tropisme=0.0, bruit=0.1):
    """Polyligne qui part de `depart` vers d ; tropisme > 0 redresse, < 0 fait pendre."""
    pts, d = [Vector(depart)], Vector(d).normalized()
    pas = L / nseg
    for _ in range(nseg):
        d = (d + V(rng.gauss(0, bruit), rng.gauss(0, bruit), rng.gauss(0, bruit) + tropisme)).normalized()
        pts.append(pts[-1] + d * pas)
    return pts


def rayons(n, r0, r1, p=1.0):
    return [r0 + (r1 - r0) * (i / (n - 1)) ** p for i in range(n)]


def sur(pts, t):
    """(point, tangente, indice flottant) à la fraction t d'une polyligne."""
    f = max(0.0, min(0.9999, t)) * (len(pts) - 1)
    i = int(f)
    return pts[i].lerp(pts[i + 1], f - i), (pts[i + 1] - pts[i]).normalized(), f


def lisser(pts, sub=3):
    """Catmull-Rom : densifie une polyligne de points de contrôle."""
    p = [Vector(q) for q in pts]
    p = [p[0] * 2 - p[1]] + p + [p[-1] * 2 - p[-2]]
    res = []
    for i in range(1, len(p) - 2):
        a, b, c, d = p[i - 1], p[i], p[i + 1], p[i + 2]
        for k in range(sub):
            t = k / sub
            res.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    res.append(p[-2])
    return res


class Piece:
    def __init__(self, nom, coul, lisse):
        self.nom, self.coul, self.lisse = nom, coul, lisse
        self.vs, self.fs = [], []

    def v(self, p):
        self.vs.append((p[0], p[1], p[2]))
        return len(self.vs) - 1

    def f(self, *i, double=False):
        if double and len(i) == 4:
            # Un quadrilatère gauche doit garder la même diagonale des deux côtés, sinon les faces se croisent.
            self.f(i[0], i[1], i[2], double=True)
            self.f(i[0], i[2], i[3], double=True)
            return
        self.fs.append(i)
        if double:
            # Revers à sommets propres, juste derrière : deux vraies faces, jamais confondues.
            a, b, c = (Vector(self.vs[k]) for k in (i[0], i[1], i[2]))
            n = (b - a).cross(c - a)
            n = n.normalized() * EP if n.length > 1e-9 else Vector((0, 0, EP))
            self.fs.append(tuple(self.v(Vector(self.vs[k]) - n) for k in reversed(i)))

    def poly(self, pts, double=False):
        self.f(*[self.v(p) for p in pts], double=double)

    def tris(self):
        return sum(len(f) - 2 for f in self.fs)

    # ---- formes ------------------------------------------------------------------------------
    def tube(self, pts, rs, cotes=6, fn=None, bout=True, fond=True, torsion=0.0):
        """Tube le long d'une polyligne. fn(k, i, t) -> facteur de rayon ; torsion en radians sur la longueur."""
        n = len(pts)
        rs = rs if len(rs) == n else [rs[0] + (rs[-1] - rs[0]) * i / (n - 1) for i in range(n)]
        cote = None
        anneaux = []
        for i in range(n):
            t = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
            if cote is None:
                cote = t.orthogonal().normalized()
            cote = (cote - t * cote.dot(t)).normalized()
            autre = t.cross(cote)
            u = i / (n - 1)
            an = []
            for k in range(cotes):
                a = k / cotes * TAU + torsion * u
                r = rs[i] * (fn(k, i, u) if fn else 1.0)
                an.append(self.v(pts[i] + (cote * math.cos(a) + autre * math.sin(a)) * max(r, 0.01)))
            anneaux.append(an)
        for i in range(n - 1):
            for k in range(cotes):
                j = (k + 1) % cotes
                self.f(anneaux[i][k], anneaux[i][j], anneaux[i + 1][j], anneaux[i + 1][k])
        if bout:
            t = (pts[-1] - pts[-2]).normalized()
            s = self.v(pts[-1] + t * rs[-1] * 0.7)
            for k in range(cotes):
                self.f(anneaux[-1][k], anneaux[-1][(k + 1) % cotes], s)
        # Les deux extrémités sont fermées : Roblox ne dessine pas l'envers, un tuyau ouvert serait un trou.
        if fond:
            self.f(*reversed(anneaux[0]))
        if not bout:
            self.f(*anneaux[-1])
        return anneaux

    def boite(self, c, taille, rz=0.0, m=None, jit=0.0, rng=None):
        """Boîte (12 triangles) ; jit = décalage aléatoire des coins (usure)."""
        c = Vector(c)
        m = m if m is not None else Matrix.Rotation(rz, 3, "Z")
        hx, hy, hz = taille[0] / 2, taille[1] / 2, taille[2] / 2
        coins = []
        for sz in (-1, 1):
            for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                p = V(sx * hx, sy * hy, sz * hz)
                if jit and rng:
                    p += V(rng.uniform(-jit, jit), rng.uniform(-jit, jit), rng.uniform(-jit, jit))
                coins.append(self.v(c + m @ p))
        a, b, cc, d, e, f, g, h = coins
        for face in ((a, d, cc, b), (e, f, g, h), (a, b, f, e), (b, cc, g, f), (cc, d, h, g), (d, a, e, h)):
            self.f(*face)

    def poutre(self, a, b, larg, ep, jit=0.0, rng=None, roulis=0.0):
        """Poutre ou planche de a vers b."""
        a, b = Vector(a), Vector(b)
        x = b - a
        L = x.length
        if L < 1e-4:
            return
        x.normalize()
        ref = UP if abs(x.z) < 0.95 else V(0, 1, 0)
        y = ref.cross(x).normalized()
        z = x.cross(y)
        m = Matrix((x, y, z)).transposed() @ Matrix.Rotation(roulis, 3, "X")
        self.boite((a + b) / 2, (L, larg, ep), m=m, jit=jit, rng=rng)

    def tour(self, profil, n=16, c=(0, 0, 0), fn=None, a0=0.0, a1=TAU, double=False):
        """Surface de révolution. profil = [(r, z)] ; fn(k, i) -> facteur de rayon ; arc a0..a1."""
        c = Vector(c)
        ferme = abs(a1 - a0 - TAU) < 1e-6
        nk = n if ferme else n + 1
        an = []
        for i, (r, z) in enumerate(profil):
            an.append([self.v(c + polaire(a0 + (a1 - a0) * k / n, r * (fn(k, i) if fn else 1.0), z)) for k in range(nk)])
        for i in range(len(profil) - 1):
            for k in range(n):
                j = (k + 1) % nk
                self.f(an[i][k], an[i][j], an[i + 1][j], an[i + 1][k], double=double)
        return an

    def roche(self, c, rx, ry, rz, rng, sub=1, bruit=0.22, rot=None):
        """Icosphère bosselée (20 triangles en sub 0, 80 en sub 1, 320 en sub 2)."""
        vs, fs = _ico(sub)
        base = len(self.vs)
        c = Vector(c)
        for p in vs:
            j = 1 + rng.uniform(-bruit, bruit)
            q = V(p.x * rx * j, p.y * ry * j, p.z * rz * j)
            self.v(c + (rot @ q if rot else q))
        for a, b, d in fs:
            self.f(base + a, base + b, base + d)

    def feuille(self, p, d, n, L, larg, pli=0.15, double=False):
        """Feuille pliée (4 triangles) : base p, direction d, face visible n.

        Hors des pièces « Foliage » (cartes de feuilles), un pétale a toujours ses deux faces."""
        double = double or not self.nom.startswith("Foliage")
        d = Vector(d).normalized()
        n = Vector(n)
        n = n - d * n.dot(d)
        n = n.normalized() if n.length > 1e-4 else d.orthogonal().normalized()
        lat = d.cross(n)
        m = Vector(p) + d * L * 0.45
        b, mr, ml = self.v(p), self.v(m + lat * larg), self.v(m - lat * larg)
        mm, tp = self.v(m + n * L * pli), self.v(Vector(p) + d * L)
        for tri in ((b, mr, mm), (b, mm, ml), (mm, mr, tp), (mm, tp, ml)):
            self.f(*tri, double=double)

    def bande(self, pts, largeurs, cote, double=True):
        """Ruban ou brin : suite de quadrilatères ; cote = vecteur de largeur (ou liste)."""
        prec = None
        for i, p in enumerate(pts):
            s = cote[i] if isinstance(cote, list) else cote
            w = largeurs[i]
            if w <= 0.001:
                cur = (self.v(p),)
            else:
                cur = (self.v(p - s * w / 2), self.v(p + s * w / 2))
            if prec:
                if len(cur) == 2:
                    self.f(prec[0], prec[1], cur[1], cur[0], double=double)
                else:
                    self.f(prec[0], prec[1], cur[0], double=double)
            prec = cur


_ICO = {}


def _ico(sub):
    if sub in _ICO:
        return _ICO[sub]
    t = (1 + 5 ** 0.5) / 2
    vs = [Vector(p).normalized() for p in ((-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t),
                                           (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1))]
    fs = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6),
          (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    for _ in range(sub):
        cache = {}

        def mid(a, b):
            k = (min(a, b), max(a, b))
            if k not in cache:
                vs.append((vs[a] + vs[b]).normalized())
                cache[k] = len(vs) - 1
            return cache[k]

        nf = []
        for a, b, c in fs:
            ab, bc, ca = mid(a, b), mid(b, c), mid(c, a)
            nf += [(a, ab, ca), (b, bc, ab), (c, ca, bc), (ab, bc, ca)]
        fs = nf
    _ICO[sub] = (vs, fs)
    return _ICO[sub]


class Modele:
    def __init__(self, nom, graine=1, lod=0):
        self.nom, self.graine, self.lod = nom, graine, lod
        self.rng = random.Random(f"{nom}-{graine}")
        self.sel = sum(map(ord, nom)) * 0.137 + graine
        self.pieces = {}
        self.porte = None
        self.hors_sol = False  # modèle posé au point d'origine d'un autre, sans base à z = 0
        self.collisions = []  # boîtes : {"centre": [x,y,z], "taille": [x,y,z], "rz": radians}
        self.points = []      # {"type": ..., "pos": [x,y,z]}

    def p(self, nom, coul=None, lisse=True):
        if nom not in self.pieces:
            self.pieces[nom] = Piece(nom, COUL[coul] if isinstance(coul, str) else coul, lisse)
        return self.pieces[nom]

    def col(self, c, t, rz=0.0):
        self.collisions.append({"centre": [round(x, 2) for x in c], "taille": [round(x, 2) for x in t], "rz": round(rz, 3)})

    def point(self, typ, p, **kw):
        self.points.append(dict({"type": typ, "pos": [round(x, 2) for x in p]}, **kw))

    def tris(self):
        return {n: p.tris() for n, p in self.pieces.items() if p.fs}

    def bornes(self):
        vs = [v for p in self.pieces.values() for v in p.vs]
        return [min(v[i] for v in vs) for i in range(3)], [max(v[i] for v in vs) for i in range(3)]

    def poser(self):
        """Rien sous le sol : les sommets enterrés sont rabattus à z = 0, le point le plus bas y touche."""
        for p in self.pieces.values():
            p.vs = [(x, y, max(z, 0.0)) for x, y, z in p.vs]
        mn, _ = self.bornes()
        if mn[2] > 0.001:
            for p in self.pieces.values():
                p.vs = [(x, y, z - mn[2]) for x, y, z in p.vs]


# ----------------------------------------------------------------------------------------------
# Scène Blender
# ----------------------------------------------------------------------------------------------


def vider():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for col in (bpy.data.meshes, bpy.data.materials, bpy.data.lights, bpy.data.cameras, bpy.data.curves):
        for x in list(col):
            col.remove(x)


def _lin(c):
    return tuple((x / 255 / 12.92) if x / 255 <= 0.04045 else (((x / 255 + 0.055) / 1.055) ** 2.4) for x in c)


def matiere(nom, coul):
    cle = f"{nom}_{coul[0]}_{coul[1]}_{coul[2]}"
    m = bpy.data.materials.get(cle)
    if m:
        return m
    m = bpy.data.materials.new(cle)
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    lin = (*_lin(coul), 1.0)
    b.inputs["Base Color"].default_value = lin
    b.inputs["Roughness"].default_value = 0.85
    b.inputs["Specular IOR Level"].default_value = 0.25
    if nom == "Glass":
        b.inputs["Roughness"].default_value = 0.08
        b.inputs["Alpha"].default_value = 0.42
        b.inputs["Specular IOR Level"].default_value = 0.8
        b.inputs["Emission Color"].default_value = lin
        b.inputs["Emission Strength"].default_value = 0.12
    if nom == "Glow":
        b.inputs["Emission Color"].default_value = lin
        b.inputs["Emission Strength"].default_value = 4.0
    return m


def objet(nom, piece, racine):
    me = bpy.data.meshes.new(nom)
    me.from_pydata(piece.vs, [], piece.fs)
    me.validate(clean_customdata=False)
    orienter(me)
    me.materials.append(matiere(piece.nom, piece.coul))
    if piece.lisse:
        me.shade_smooth()
        me.set_sharp_from_angle(angle=math.radians(50))
    o = bpy.data.objects.new(nom, me)
    bpy.context.collection.objects.link(o)
    o.parent = racine
    return o


def orienter(me):
    """Chaque îlot fermé a ses normales vers l'extérieur."""
    bm = bmesh.new()
    bm.from_mesh(me)
    vus = set()
    for f in bm.faces:
        if f in vus:
            continue
        ilot, pile = [], [f]
        vus.add(f)
        while pile:
            g = pile.pop()
            ilot.append(g)
            for e in g.edges:
                for h in e.link_faces:
                    if h not in vus:
                        vus.add(h)
                        pile.append(h)
        if all(len(e.link_faces) == 2 for g in ilot for e in g.edges):
            bmesh.ops.recalc_face_normals(bm, faces=ilot)
    bm.to_mesh(me)
    bm.free()


def instancier(m, pos=(0, 0, 0), rz=0.0, ech=1.0):
    """Crée dans la scène un Empty racine et une MeshPart par pièce."""
    racine = bpy.data.objects.new(m.nom, None)
    bpy.context.collection.objects.link(racine)
    racine.location, racine.rotation_euler, racine.scale = pos, (0, 0, rz), (ech, ech, ech)
    for n, p in m.pieces.items():
        if p.fs:
            objet(n, p, racine)
    return racine


def _exporter(m, chemin, ratio=None):
    vider()
    r = instancier(m)
    if ratio:
        for o in r.children:
            mod = o.modifiers.new("d", "DECIMATE")
            mod.ratio = ratio
    bpy.ops.object.select_all(action="DESELECT")
    r.select_set(True)
    for o in r.children:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=chemin, export_format="GLB", use_selection=True, export_yup=True,
                              export_apply=True, export_texcoords=False, export_materials="EXPORT")
    tri = {}
    dg = bpy.context.evaluated_depsgraph_get()
    for o in r.children:
        me = o.evaluated_get(dg).to_mesh()
        tri[o.name] = sum(len(p.vertices) - 2 for p in me.polygons)
    tri["total"] = sum(tri.values())
    return tri


def _ilots(p):
    pere = list(range(len(p.vs)))

    def racine(i):
        while pere[i] != i:
            pere[i] = pere[pere[i]]
            i = pere[i]
        return i

    for f in p.fs:
        for k in f[1:]:
            pere[racine(k)] = racine(f[0])
    res = {}
    for f in p.fs:
        res.setdefault(racine(f[0]), []).append(f)
    return list(res.values())


def _aire(p, fs):
    s = 0.0
    for f in fs:
        a = Vector(p.vs[f[0]])
        for i in range(1, len(f) - 1):
            s += (Vector(p.vs[f[i]]) - a).cross(Vector(p.vs[f[i + 1]]) - a).length / 2
    return s


def lointain(m, part=0.05):
    """Version très lointaine (environ 5 % des triangles).

    Les grands volumes (fûts, branches, cœurs) sont décimés ; des petits éléments (feuilles, rubans, pierres), une partie
    seulement est gardée, réduite à un triangle double face ou un octaèdre, et agrandie pour tenir la même surface."""
    res = Modele(m.nom, m.graine, 2)
    res.hors_sol = m.hors_sol
    for nom, p in m.pieces.items():
        if not p.fs:
            continue
        q = res.p(nom, p.coul, p.lisse)
        gros, petits = [], []
        for il in _ilots(p):
            (gros if sum(len(f) - 2 for f in il) > 40 else petits).append(il)
        if gros:
            vider()
            tmp = Piece(nom, p.coul, False)
            corr = {}
            for il in gros:
                for f in il:
                    for k in f:
                        if k not in corr:
                            corr[k] = tmp.v(p.vs[k])
                    tmp.fs.append(tuple(corr[k] for k in f))
            o = objet(nom, tmp, None)
            mod = o.modifiers.new("d", "DECIMATE")
            mod.ratio = max(part * 1.4, 0.04)
            me = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
            base = len(q.vs)
            q.vs += [tuple(v.co) for v in me.vertices]
            q.fs += [tuple(base + i for i in f.vertices) for f in me.polygons]
        if not petits:
            continue
        petits.sort(key=lambda il: -_aire(p, il))
        budget = max(24, int(sum(len(f) - 2 for il in petits for f in il) * part))
        pts = [[Vector(p.vs[k]) for k in {k for f in il for k in f}] for il in petits]
        epais = []
        for v in pts:
            ext = sorted(max(x[i] for x in v) - min(x[i] for x in v) for i in range(3))
            epais.append(ext[0] > ext[2] * 0.35)
        n = max(1, budget // (8 if sum(epais) > len(epais) / 2 else 2))
        pas = max(1.0, len(petits) / n)
        gardes = [int(i * pas) for i in range(n) if int(i * pas) < len(petits)]
        tout = sum(_aire(p, il) for il in petits)
        ech = min(3.2, math.sqrt(tout / max(1e-6, sum(_aire(p, petits[i]) for i in gardes))))
        for i in gardes:
            v = pts[i]
            c = sum(v, Vector()) / len(v)
            if epais[i]:
                d = [max(abs(x[j] - c[j]) for x in v) * ech for j in range(3)]
                s = [q.v(c + Vector(t)) for t in ((d[0], 0, 0), (0, d[1], 0), (-d[0], 0, 0), (0, -d[1], 0), (0, 0, d[2]), (0, 0, -d[2]))]
                for k in range(4):
                    q.f(s[k], s[(k + 1) % 4], s[4])
                    q.f(s[(k + 1) % 4], s[k], s[5])
            else:
                a = max(v, key=lambda x: (x - c).length)
                b = max(v, key=lambda x: (x - a).length)
                d = max(v, key=lambda x: (x - a).cross(b - a).length)
                tri = [c + (x - c) * ech for x in (a, b, d)]
                q.f(*[q.v(x) for x in tri], double=True)
    for p in res.pieces.values():
        p.vs = [(x, y, max(z, 0.0)) for x, y, z in p.vs]
    return res


def livrer(faire, nom, biomes, notes, graine=1, lod="refaire", geant=False, ancre_sol=True, loin=False):
    """faire(Modele) remplit le modèle. lod : "refaire" (construction allégée) ou un ratio Decimate ou None."""
    m = Modele(nom, graine, 0)
    faire(m)
    if ancre_sol:
        m.poser()
    tri = m.tris()
    for k, v in tri.items():
        assert v <= MAX_PIECE, f"{nom}/{k} : {v} triangles"
    total = sum(tri.values())
    if not geant:
        assert total <= 20000, f"{nom} : {total} triangles"
    assert len(tri) <= 6, f"{nom} : {len(tri)} pièces"
    os.makedirs(OUT, exist_ok=True)
    mn, mx = m.bornes()
    t = _exporter(m, os.path.join(OUT, nom + ".glb"))
    entree = {"nom": nom, "fichier": nom + ".glb", "graine": graine, "triangles": t,
              "taille": [round(mx[i] - mn[i], 1) for i in range(3)],
              "couleurs_defaut": {n: list(p.coul) for n, p in m.pieces.items() if p.fs}, "biomes": biomes, "notes": notes}
    if lod is not None:
        if lod == "refaire":
            bas = Modele(nom, graine, 1)
            faire(bas)
            if ancre_sol:
                bas.poser()
            tl = _exporter(bas, os.path.join(OUT, nom + "_LOD1.glb"))
        else:
            tl = _exporter(m, os.path.join(OUT, nom + "_LOD1.glb"), ratio=lod)
        entree["lod_fichier"] = nom + "_LOD1.glb"
        entree["triangles_lod1"] = tl
    if loin:
        bas2 = lointain(m)
        if ancre_sol:
            bas2.poser()
        entree["triangles_lod2"] = _exporter(bas2, os.path.join(OUT, nom + "_LOD2.glb"))
        entree["lod2_fichier"] = nom + "_LOD2.glb"
    mn2, mx2 = m.bornes()
    entree["facade"] = "-Y"
    entree["emprise"] = [round(mn2[0], 1), round(mn2[1], 1), round(mx2[0], 1), round(mx2[1], 1)]
    if m.hors_sol:
        entree["hors_sol"] = True
    if m.porte:
        entree["porte"] = m.porte
    if m.collisions:
        entree["collisions"] = m.collisions
    if m.points:
        entree["points"] = m.points
    _manifeste(entree)
    ko = os.path.getsize(os.path.join(OUT, nom + ".glb")) / 1024
    print(f"== {nom:26s} {t['total']:6d} tri  LOD {entree.get('triangles_lod1', {}).get('total', 0):6d}  "
          f"{entree['taille']}  {ko:.0f} ko  {tri}", flush=True)
    return m


def _manifeste(entree):
    """Fusion sous verrou : plusieurs scripts du domaine écrivent le même manifeste."""
    with open(os.path.join(os.environ.get("TMPDIR", "/tmp"), "rf_steppe_desert.lock"), "w") as v:
        fcntl.flock(v, fcntl.LOCK_EX)
        data = {"version": 1, "domaine": "steppe_desert", "unite": "1 unite = 1 stud, base z=0 (Blender), GLB Y haut", "modeles": []}
        if os.path.exists(MANIFEST):
            with open(MANIFEST, encoding="utf-8") as f:
                data = json.load(f)
        data["modeles"] = sorted([x for x in data["modeles"] if x["nom"] != entree["nom"]] + [entree], key=lambda x: x["nom"])
        with open(MANIFEST, "w", encoding="utf-8") as f:
            json.dump(data, f, indent=1, ensure_ascii=False)


# ----------------------------------------------------------------------------------------------
# Rendus
# ----------------------------------------------------------------------------------------------


def scene_rendu(ciel=(150, 185, 215), force=0.75, soleil=(255, 236, 205), energie=3.6, elev=42, azim=35):
    sc = bpy.context.scene
    w = bpy.data.worlds.new("w")
    sc.world = w
    w.use_nodes = True
    bg = w.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = (*_lin(ciel), 1)
    bg.inputs["Strength"].default_value = force
    lu = bpy.data.lights.new("s", "SUN")
    lu.energy, lu.color, lu.angle = energie, _lin(soleil), math.radians(2)
    o = bpy.data.objects.new("s", lu)
    sc.collection.objects.link(o)
    o.rotation_euler = (math.radians(90 - elev), 0, math.radians(azim))


def sol(coul, taille=3000, z=0.0):
    p = Piece("Sol", coul, False)
    p.poly([V(-taille, -taille, z), V(taille, -taille, z), V(taille, taille, z), V(-taille, taille, z)])
    objet("Sol", p, None)


def camera(cible, dist, azim=0.0, elev=14, focale=55):
    """azim = 0 : caméra au sud (-Y) qui regarde vers le nord."""
    sc = bpy.context.scene
    cam = bpy.data.cameras.new("c")
    cam.lens, cam.clip_end = focale, 20000
    o = bpy.data.objects.new("c", cam)
    sc.collection.objects.link(o)
    a, e = math.radians(azim), math.radians(elev)
    cible = Vector(cible)
    o.location = cible + Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e))) * dist
    o.rotation_euler = (cible - o.location).to_track_quat("-Z", "Y").to_euler()
    sc.camera = o


def rendre(chemin, res=(1280, 720), samples=16):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = samples
    sc.cycles.use_denoising = True
    sc.cycles.max_bounces = 6
    sc.cycles.transparent_max_bounces = 12
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.view_settings.view_transform = "Standard"
    sc.render.filepath = chemin
    os.makedirs(os.path.dirname(chemin), exist_ok=True)
    bpy.ops.render.render(write_still=True)
    print("rendu", chemin, flush=True)
