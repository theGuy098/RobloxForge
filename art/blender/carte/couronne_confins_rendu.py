"""Rendus du chantier couronne_confins : planche d'un lot, gros plan, vue interieure, scenes."""
import math
import os

import bmesh
import bpy
from mathutils import Vector

from common import reset, srgb_to_linear
from trees import instantiate


def mat(name, rgb, rough=0.85, emit=0.0, alpha=1.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    c = (*[srgb_to_linear(v / 255) for v in rgb], 1)
    b.inputs["Base Color"].default_value = c
    b.inputs["Roughness"].default_value = rough
    if emit:
        b.inputs["Emission Color"].default_value = c
        b.inputs["Emission Strength"].default_value = emit
    return m


def fix_materials(root, rgbs, emit=3.0):
    """Un materiau par couleur (instantiate reutilise les materiaux par nom de piece)."""
    for ob in root.children:
        k = ob.name.split(".")[0]
        if k not in rgbs:
            continue
        key = f"{k}_{rgbs[k][0]}_{rgbs[k][1]}_{rgbs[k][2]}"
        m = bpy.data.materials.get(key)
        if m is None:
            m = mat(key, rgbs[k], rough=0.25 if k == "Glass" else 0.85, emit=emit if k == "Glow" else 0.0)
        ob.data.materials.clear()
        ob.data.materials.append(m)


def place(parts, name, loc=(0, 0, 0), yaw=0.0, emit=3.0):
    rgbs = {k: p.rgb for k, p in parts.items()}
    root = instantiate(parts, name, loc)
    root.rotation_euler = (0, 0, yaw)
    fix_materials(root, rgbs, emit)
    return root


def setup(sky=(0.42, 0.56, 0.82), strength=0.65, sun=2.4, sun_rot=(52, 0, 38), sun_col=(1.0, 0.93, 0.83),
          ground=(188, 200, 222), samples=24, res=(1280, 720)):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    sc.cycles.use_denoising = True
    sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x, sc.render.resolution_y = res
    w = bpy.data.worlds.new("ciel")
    w.use_nodes = True
    bg = w.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (*sky, 1)
    bg.inputs["Strength"].default_value = strength
    sc.world = w
    s = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
    s.data.energy = sun
    s.data.color = sun_col
    s.data.angle = math.radians(3)
    s.rotation_euler = tuple(math.radians(a) for a in sun_rot)
    sc.collection.objects.link(s)
    if ground:
        me = bpy.data.meshes.new("sol")
        S = 3000
        me.from_pydata([(-S, -S, -0.02), (S, -S, -0.02), (S, S, -0.02), (-S, S, -0.02)], [], [(0, 1, 2, 3)])
        me.materials.append(mat("sol", ground))
        sc.collection.objects.link(bpy.data.objects.new("sol", me))


def camera(pos, target, lens=50, ortho=None):
    cam = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    cam.data.lens = lens
    cam.data.clip_end = 6000
    if ortho:
        cam.data.type = "ORTHO"
        cam.data.ortho_scale = ortho
    cam.location = pos
    cam.rotation_euler = (Vector(target) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(cam)
    bpy.context.scene.camera = cam


def light(pos, energy, col=(1.0, 0.62, 0.3), size=1.0):
    l = bpy.data.objects.new("lampe", bpy.data.lights.new("lampe", "POINT"))
    l.data.energy, l.data.color, l.data.shadow_soft_size = energy, col, size
    l.location = pos
    bpy.context.scene.collection.objects.link(l)


def render(path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def _box(parts):
    pts = [v.co for p in parts.values() for v in p.bm.verts]
    return [(min(p[i] for p in pts), max(p[i] for p in pts)) for i in range(3)]


def sheet(items, path, fast=False):
    """Planche a l'echelle reelle, en rangees, vue de trois quarts."""
    reset()
    boxes = [_box(p) for _, p in items]
    ws = [b[0][1] - b[0][0] + 6 for b in boxes]
    total = sum(ws)
    el = math.radians(30)
    hmax = max(b[2][1] for b in boxes)
    nrows = max(1, round(math.sqrt(total / (max(hmax, 14) * 2.6))))
    target = total / nrows
    rows, cur, acc = [], [], 0
    for i, w in enumerate(ws):
        if cur and acc + w / 2 > target and len(rows) < nrows - 1:
            rows.append(cur)
            cur, acc = [], 0
        cur.append(i)
        acc += w
    rows.append(cur)
    y, placed, width = 0.0, [], 0.0
    for r in rows:
        depth = max(boxes[i][1][1] - boxes[i][1][0] for i in r)
        hh = max(boxes[i][2][1] for i in r)
        rw = sum(ws[i] for i in r)
        width = max(width, rw)
        y += depth / 2
        x = -rw / 2
        for i in r:
            b = boxes[i]
            placed.append((i, (x + ws[i] / 2 - (b[0][0] + b[0][1]) / 2, y - (b[1][0] + b[1][1]) / 2, 0)))
            x += ws[i]
        y += depth / 2 + max(hh * 0.9, 10)
    for i, loc in placed:
        place(items[i][1], items[i][0], loc, -0.38)
    setup(samples=8 if fast else 20)
    ys = y - max(boxes[i][2][1] for i in rows[-1]) * 0.9
    zmid = hmax * 0.3
    vert = (ys * math.sin(el) + hmax * math.cos(el)) * 1.08
    scale = max(width * 1.04, vert * 16 / 9)
    tgt = Vector((0, ys / 2, zmid))
    camera(tgt + Vector((0, -math.cos(el), math.sin(el))) * 1200, tgt, ortho=scale)
    render(path)


def closeup(parts, path, interior=False, night=False):
    """Gros plan de trois quarts, ou coupe interieure (tout ce qui depasse 14 studs et la facade sont retires)."""
    reset()
    box = _box(parts)
    cx, cy = (box[0][0] + box[0][1]) / 2, (box[1][0] + box[1][1]) / 2
    if interior:
        for p in parts.values():
            dead = [f for f in p.bm.faces if f.calc_center_median().z > 12.5 or f.calc_center_median().y < box[1][0] * 0.5]
            bmesh.ops.delete(p.bm, geom=dead, context="FACES")
    size = max(box[0][1] - box[0][0], box[1][1] - box[1][0], (box[2][1]) * 1.1)
    place(parts, "m", emit=2.0 if not night else 5.0)
    if night:
        setup(sky=(0.03, 0.06, 0.16), strength=0.7, sun=0.5, sun_col=(0.5, 0.65, 1.0))
    else:
        setup()
    if interior:
        light((cx, cy, 11), 2200)
        camera((cx + size * 0.25, cy - size * 0.95, size * 1.05), (cx, cy + 1, 2), lens=45)
    else:
        w, d, h = box[0][1] - box[0][0], box[1][1] - box[1][0], box[2][1]
        dist = max((h + d * 0.45) * 0.95 / 0.37, (w * 0.87 + d * 0.5) * 0.95 / 0.65) + d * 0.3
        tgt = Vector((cx, cy, h * 0.45))
        camera(tgt + Vector((0.45, -0.87, 0.34)).normalized() * dist, tgt, lens=55)
    render(path)


def eye(parts, path, porte, points):
    """Vue a hauteur de joueur depuis le seuil, eclairee par les lumieres et les feux du modele."""
    reset()
    place(parts, "m", emit=2.5)
    setup(sky=(0.05, 0.07, 0.14), strength=0.8, sun=0.4, sun_col=(0.5, 0.65, 1.0), samples=40)
    a = math.radians(porte["rot_z"])
    inward = Vector((-math.sin(a), math.cos(a), 0))
    p = Vector(porte["position"])
    for q in points:
        if q["type"] in ("feu", "lumiere"):
            pos = Vector(q["position"])
            light(pos + Vector((0, -0.8, 0.6)), 900 if q["type"] == "feu" else 450, size=0.4)
    light(p + inward * 6 + Vector((0, 0, 9)), 350, (1.0, 0.8, 0.6), 2.0)
    pos = p + inward * 3.4 + Vector((0, 0, 5.2))
    camera(pos, pos + inward * 10 + Vector((0, 0, -1.6)), lens=17)
    render(path)
