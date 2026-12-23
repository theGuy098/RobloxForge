"""Socle commun du lot « mobilier premium » (agent mobilier_premium).

Reprend le constructeur M de art/blender/carte/mobilier.py (exec de sa partie « outils », sans lancer son main),
y ajoute : pièces supplémentaires, solides à facettes, disques double face, rendu de contrôle (face, trois quarts,
distance de jeu 25 studs avec un humain de 5 studs), export GLB par lot et manifeste.
Convention : 1 unité = 1 stud, Z haut, pied en z = 0, avant = -Y (Roblox -Z), pièce = un matériau uni teinté ensuite.
"""
import json
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
BLENDER_DIR = os.path.dirname(HERE)
ART = os.path.dirname(BLENDER_DIR)
SRC = os.path.join(BLENDER_DIR, "carte", "mobilier.py")

# -- reprise du constructeur existant (tout ce qui précède « MODELS = [] »)
_src = open(SRC, encoding="utf-8").read()
_cut = _src.index("MODELS = []")
_ns = {"__file__": SRC, "__name__": "mobilier_outils"}
exec(compile(_src[:_cut], SRC, "exec"), _ns)  # noqa: S102
M = _ns["M"]
PAL = _ns["PAL"]
Part = _ns["Part"]
reset = _ns["reset"]
instantiate = _ns["instantiate"]
export_glb = _ns["export_glb"]
srgb_to_linear = _ns["srgb_to_linear"]
lerp = _ns["lerp"]
PI = math.pi
TAU = math.tau


def snapshot(parts):
    snap = {}
    for k, p in parts.items():
        if p.empty():
            continue
        snap[k] = (p.rgb, [[tuple(v.co) for v in f.verts] for f in p.bm.faces])
    return snap


def bbox_of(snap):
    pts = [c for _, faces in snap.values() for f in faces for c in f]
    xs, ys, zs = zip(*pts)
    return (min(xs), max(xs), min(ys), max(ys), min(zs), max(zs))


def glow_materials():
    for mat in bpy.data.materials:
        if mat.name.startswith("Glow") and mat.use_nodes:
            b = mat.node_tree.nodes["Principled BSDF"]
            b.inputs["Emission Color"].default_value = b.inputs["Base Color"].default_value
            b.inputs["Emission Strength"].default_value = 3.0

OUT = os.path.join(ART, "export", "premium", "mobilier_premium")
PREV = os.path.join(ART, "preview", "premium", "mobilier_premium")

# pièces supplémentaires (la palette d'origine ne connaît que 8 clés) : valeurs par défaut, recolorées par modèle
PAL.update({
    "Stone2": (170, 164, 150), "Wood2": (92, 64, 42), "Roof2": (116, 124, 140), "Glass2": (200, 90, 96),
    "Anvil": (62, 64, 74), "Counter": (160, 112, 68), "Top": (176, 130, 84), "Ore": (190, 100, 50), "Ore2": (232, 160, 88),
    "Cut": (228, 208, 168), "Hull": (92, 62, 42), "Hull2": (60, 98, 120), "Deck": (176, 140, 96), "Sail": (230, 220, 194),
    "Rope": (190, 164, 120), "Blade": (150, 178, 120), "Blade2": (196, 214, 150), "Bud": (196, 120, 190), "Earth": (96, 78, 58), "Glow2": (255, 220, 120),
})

MODELS = []


def model(name, lot, notes, **meta):
    def deco(fn):
        MODELS.append(dict(name=name, lot=lot, notes=notes, fn=fn, meta=meta))
        return fn
    return deco


class MP(M):
    """M + extras ajoutés après finish (triangles à la main, double face, sans recalcul des normales)."""

    def __init__(self, name, q=1.0):
        super().__init__(name, q)
        self.extra = {}
        self.colliders = []  # boîtes de collision invisibles (centre, taille) : Parts créés par l'installateur
        self.orient = {}  # pièce -> f(centre, normale) > 0 si la face est bien orientée (surfaces ouvertes : coque, pont)

    def tri2(self, key, a, b, c):
        """Triangle double face (feuilles d'herbe, disques)."""
        pts = [self.mat @ Vector(p) for p in (a, b, c)]
        self.extra.setdefault(key, []).append(pts)

    def quad2(self, key, a, b, c, d):
        self.tri2(key, a, b, c)
        self.tri2(key, a, c, d)

    def collider(self, c, size):
        self.colliders.append((tuple(c), tuple(size)))

    def ribbon(self, key, rings):
        """Nappe ouverte entre contours (ne referme pas le contour : valable à 2 points)."""
        bm = self.part(key)
        vr = [[self._v(bm, p) for p in ring] for ring in rings]
        for a, b in zip(vr, vr[1:]):
            for k in range(len(a) - 1):
                bm.faces.new((a[k], a[k + 1], b[k + 1], b[k]))

    def disc(self, key, c, normal, r, sides=6, rot=0.0):
        """Disque plat double face (face coupée d'une bûche)."""
        c, n = Vector(c), Vector(normal).normalized()
        u = n.orthogonal().normalized()
        v = n.cross(u)
        ring = [c + (u * math.cos(rot + k / sides * TAU) + v * math.sin(rot + k / sides * TAU)) * r for k in range(sides)]
        for k in range(sides):
            self.tri2(key, c, ring[k], ring[(k + 1) % sides])

    def chunk(self, key, c, size, rng, taper=0.7, jit=0.18, rz=0.0, sink=0.0):
        """Rocher à facettes : pied plat, 8 sommets, 12 triangles."""
        bm = self.part(key)
        hx, hy, h = size[0] / 2, size[1] / 2, size[2]
        R = Matrix.Rotation(rz, 3, "Z")
        c = Vector(c)
        vs = []
        for z, k in ((-sink, 1.0), (h, taper)):
            for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                j = Vector((rng.uniform(-jit, jit) * size[0], rng.uniform(-jit, jit) * size[1], rng.uniform(-jit, jit) * h * (0 if z < 0 else 1)))
                vs.append(self._v(bm, c + R @ (Vector((sx * hx * k, sy * hy * k, z)) + j)))
        for f in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
            bm.faces.new([vs[i] for i in f])

    def finish(self):
        parts = super().finish()
        for key, tris in self.extra.items():
            pt = parts.get(key) or Part(key, self.rgb[key])
            for tri in tris:
                pt.poly(tri)
                pt.poly(list(reversed(tri)))
            pt.rgb = self.rgb[key]
            parts[key] = pt
        for key, rule in self.orient.items():
            bm = parts[key].bm
            bm.normal_update()
            bad = [f for f in bm.faces if rule(f.calc_center_median(), f.normal) < 0]
            bmesh.ops.reverse_faces(bm, faces=bad)
        return parts


def build(md, maxparts=9):
    m = MP(md["name"], 1.0)
    md["fn"](m)
    parts = m.finish()
    tris = {k: p.tris() for k, p in parts.items() if not p.empty()}
    assert len(tris) <= maxparts, f"{md['name']}: {len(tris)} pièces {sorted(tris)}"
    md["colliders"] = m.colliders
    return parts, tris, m.rgb


# ---------------------------------------------------------------- rendu de contrôle
def _human(x, y, yaw=0.0):
    """Joueur de 5 studs : jambes 2, torse 2 (bleu), tête 1 (peau)."""
    def mat(rgb):
        mt = bpy.data.materials.new("h")
        mt.use_nodes = True
        mt.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*[srgb_to_linear(v / 255) for v in rgb], 1)
        return mt

    def box(c, s, rgb):
        me = bpy.data.meshes.new("h")
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        bmesh.ops.scale(bm, vec=s, verts=bm.verts)
        bmesh.ops.translate(bm, vec=c, verts=bm.verts)
        bm.to_mesh(me)
        bm.free()
        me.materials.append(mat(rgb))
        ob = bpy.data.objects.new("h", me)
        bpy.context.scene.collection.objects.link(ob)
        return ob
    box((x - 0.5, y, 1.0), (0.9, 0.9, 2.0), (70, 150, 70))
    box((x + 0.5, y, 1.0), (0.9, 0.9, 2.0), (70, 150, 70))
    box((x, y, 3.0), (2.0, 1.0, 2.0), (46, 110, 190))
    box((x - 1.5, y, 3.0), (1.0, 0.9, 2.0), (230, 190, 90))
    box((x + 1.5, y, 3.0), (1.0, 0.9, 2.0), (230, 190, 90))
    box((x, y, 4.5), (1.1, 1.1, 1.0), (235, 200, 160))


def render_views(snap, box, name, path_prefix, with_human=True, res=(600, 450), samples=20, game_dist=25.0, only=None):
    """Trois vues : face, trois quarts, distance de jeu (caméra à 25 studs, FOV 70, humain de 5 studs)."""
    views = [("face", "face"), ("quart", "quart"), ("jeu", "jeu")]
    out = []
    dx, dy, dz = box[1] - box[0], box[3] - box[2], box[5] - box[4]
    cx, cy = (box[0] + box[1]) / 2, (box[2] + box[3]) / 2
    for vname, _ in views:
        if only and vname not in only:
            continue
        reset()
        scene = bpy.context.scene
        parts = {}
        for k, (rgb, faces) in snap.items():
            pt = Part(k, rgb)
            for f in faces:
                pt.poly([Vector(p) for p in f])
            parts[k] = pt
        instantiate(parts, name)
        if with_human:
            _human(box[0] - 2.2 if vname != "face" else box[1] + 2.2, box[2] - max(2.5, dy * 0.15))
        glow_materials()
        scene.render.engine = "CYCLES"
        scene.view_settings.view_transform = "Standard"
        scene.cycles.device = "CPU"
        scene.cycles.samples = samples
        try:
            scene.cycles.use_denoising = True
        except Exception:  # noqa: BLE001
            pass
        scene.render.resolution_x, scene.render.resolution_y = res
        world = bpy.data.worlds.new("ciel")
        world.use_nodes = True
        bg = world.node_tree.nodes["Background"]
        bg.inputs["Color"].default_value = (0.42, 0.62, 0.92, 1)
        bg.inputs["Strength"].default_value = 1.0
        scene.world = world
        sun = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
        sun.data.energy = 3.4
        sun.rotation_euler = (math.radians(52), 0, math.radians(32))
        scene.collection.objects.link(sun)
        gm = bpy.data.meshes.new("sol")
        sz = 600
        gm.from_pydata([(-sz, -sz, 0), (sz, -sz, 0), (sz, sz, 0), (-sz, sz, 0)], [], [(0, 1, 2, 3)])
        mt = bpy.data.materials.new("sol")
        mt.use_nodes = True
        mt.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*[srgb_to_linear(v / 255) for v in (138, 136, 108)], 1)
        gm.materials.append(mt)
        scene.collection.objects.link(bpy.data.objects.new("sol", gm))
        cam = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
        cam.data.sensor_fit = "VERTICAL"
        cam.data.clip_end = 2000
        tgt = Vector((cx, cy, dz * 0.42))
        big = max(dx, dy, dz)
        if vname == "face":
            cam.data.angle_y = math.radians(40)
            d = big * 1.7 / math.tan(math.radians(20)) * 0.55
            cam.location = tgt + Vector((0, -d, dz * 0.1))
        elif vname == "quart":
            cam.data.angle_y = math.radians(40)
            d = big * 1.9 / math.tan(math.radians(20)) * 0.55
            az, el = math.radians(-38), math.radians(24)
            cam.location = tgt + Vector((math.sin(-az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el))) * d
        else:
            cam.data.angle_y = math.radians(70)
            az, el = math.radians(-24), math.radians(22)
            cam.location = tgt + Vector((math.sin(-az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el))) * game_dist
        cam.rotation_euler = (tgt - cam.location).to_track_quat("-Z", "Y").to_euler()
        scene.collection.objects.link(cam)
        scene.camera = cam
        f = f"{path_prefix}_{vname}.png"
        os.makedirs(os.path.dirname(f), exist_ok=True)
        scene.render.filepath = f
        bpy.ops.render.render(write_still=True)
        out.append(f)
    return out


def export_lot(lot_name, items, out_dir=None):
    """items : liste de (nom, parts). Un GLB, un objet racine « Mob_<nom> » par modèle, modèles espacés."""
    out_dir = out_dir or OUT
    os.makedirs(out_dir, exist_ok=True)
    reset()
    pas = 0.0
    for _, parts in items:
        pts = [v.co for p in parts.values() for v in p.bm.verts]
        pas = max(pas, max(max(abs(p.x), abs(p.y)) for p in pts) * 2)
    pas += 6
    cols = max(1, math.ceil(math.sqrt(len(items))))
    for i, (nm, parts) in enumerate(items):
        r, c = divmod(i, cols)
        instantiate(parts, "Mob_" + nm, (c * pas, -r * pas, 0))
    glow_materials()
    path = os.path.join(out_dir, lot_name + ".glb")
    export_glb(path)
    return path
