"""Bibliothèque de maillages d'effets (Blender headless via le module `bpy`).
Chaque maillage est une surface fine à UV propres (u = longueur 0→1, v = largeur 0→1), prête à
recevoir une texture de art/vfx/textures. Unité : 1 unité Blender = 1 stud ; orientation Roblox
(le trait s'étend selon +X, la normale vers +Y). Export glTF (.glb) et FBX dans art/vfx/meshes.
Usage : python -m tools.vfx.meshes"""
import math, os, sys
import bpy, bmesh

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "art", "vfx", "meshes")


def new_mesh(name, build):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    build(bm)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def quad_strip(bm, rows):
    """rows : liste de paires (point_gauche, point_droit, u). Crée la bande + UV."""
    uv = bm.loops.layers.uv.new("UVMap")
    verts = [(bm.verts.new(a), bm.verts.new(b), u) for a, b, u in rows]
    for (a0, b0, u0), (a1, b1, u1) in zip(verts[:-1], verts[1:]):
        f = bm.faces.new((a0, a1, b1, b0))
        for loop, (u, v) in zip(f.loops, ((u0, 0), (u1, 0), (u1, 1), (u0, 1))):
            loop[uv].uv = (u, v)


def crescent(bm, radius=5.0, sweep=130.0, width=1.6, segs=40, taper=1.3, lift=0.0):
    rows = []
    for i in range(segs + 1):
        u = i / segs
        a = math.radians(-sweep / 2 + sweep * u)
        w = width * (math.sin(math.pi * u) ** (1 / taper))
        r_out, r_in = radius, radius - w
        y = lift * math.sin(math.pi * u)
        rows.append(((r_out * math.cos(a), y, r_out * math.sin(a)), (r_in * math.cos(a), y, r_in * math.sin(a)), u))
    quad_strip(bm, rows)


def streak(bm, length=10.0, width=0.5, segs=16):
    rows = []
    for i in range(segs + 1):
        u = i / segs
        w = width * (math.sin(math.pi * u) ** 0.7)
        x = (u - 0.5) * length
        rows.append(((x, 0, -w / 2), (x, 0, w / 2), u))
    quad_strip(bm, rows)


def ring_flat(bm, outer=5.0, inner=4.2, segs=64):
    uv = bm.loops.layers.uv.new("UVMap")
    for i in range(segs):
        a0, a1 = 2 * math.pi * i / segs, 2 * math.pi * (i + 1) / segs
        pts = [(inner, a0, 0, 0), (outer, a0, 0, 1), (outer, a1, 1, 1), (inner, a1, 1, 0)]
        vs = [bm.verts.new((r * math.cos(a), 0, r * math.sin(a))) for r, a, _, _ in pts]
        f = bm.faces.new(vs)
        for loop, (_, _, u, v) in zip(f.loops, pts):
            loop[uv].uv = (i / segs + (u - 0) / segs, v)


def dome(bm, radius=6.0, rings=10, segs=32):
    uv = bm.loops.layers.uv.new("UVMap")
    grid = []
    for j in range(rings + 1):
        phi = (math.pi / 2) * j / rings
        row = []
        for i in range(segs + 1):
            th = 2 * math.pi * i / segs
            row.append(bm.verts.new((radius * math.cos(phi) * math.cos(th), radius * math.sin(phi), radius * math.cos(phi) * math.sin(th))))
        grid.append(row)
    for j in range(rings):
        for i in range(segs):
            f = bm.faces.new((grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]))
            for loop, (u, v) in zip(f.loops, ((i / segs, j / rings), ((i + 1) / segs, j / rings), ((i + 1) / segs, (j + 1) / rings), (i / segs, (j + 1) / rings))):
                loop[uv].uv = (u, v)


def cone(bm, length=10.0, radius=3.0, segs=32, open_tip=0.15):
    uv = bm.loops.layers.uv.new("UVMap")
    tip = [bm.verts.new((0, open_tip * radius * math.cos(2 * math.pi * i / segs), open_tip * radius * math.sin(2 * math.pi * i / segs))) for i in range(segs)]
    base = [bm.verts.new((length, radius * math.cos(2 * math.pi * i / segs), radius * math.sin(2 * math.pi * i / segs))) for i in range(segs)]
    for i in range(segs):
        j = (i + 1) % segs
        f = bm.faces.new((tip[i], tip[j], base[j], base[i]))
        for loop, (u, v) in zip(f.loops, ((0, i / segs), (0, (i + 1) / segs), (1, (i + 1) / segs), (1, i / segs))):
            loop[uv].uv = (u, v)


def spiral(bm, turns=3.0, radius=3.0, height=8.0, width=0.9, segs=72):
    rows = []
    for i in range(segs + 1):
        u = i / segs
        a = 2 * math.pi * turns * u
        r = radius * (0.35 + 0.65 * u)
        w = width * math.sin(math.pi * u) ** 0.6
        y = height * u
        rows.append(((r * math.cos(a), y - w / 2, r * math.sin(a)), (r * math.cos(a), y + w / 2, r * math.sin(a)), u))
    quad_strip(bm, rows)


def spike(bm, height=4.0, base=0.5):
    uv = bm.loops.layers.uv.new("UVMap")
    b = [bm.verts.new((base * math.cos(a), 0, base * math.sin(a))) for a in (0, math.pi / 2, math.pi, 3 * math.pi / 2)]
    tip = bm.verts.new((0, height, 0))
    for i in range(4):
        f = bm.faces.new((b[i], b[(i + 1) % 4], tip))
        for loop, uvv in zip(f.loops, ((0, 0), (1, 0), (0.5, 1))):
            loop[uv].uv = uvv


def crown(bm, count=12, radius=3.0, height=3.5, base=0.5, tilt=18):
    uv = bm.loops.layers.uv.new("UVMap")
    for n in range(count):
        a = 2 * math.pi * n / count
        cx, cz = radius * math.cos(a), radius * math.sin(a)
        dx, dz = math.cos(a), math.sin(a)
        t = math.radians(tilt)
        b = [bm.verts.new((cx + base * math.cos(q) * -dz * 0.5 + 0, 0, cz + base * math.cos(q) * dx * 0.5 + base * math.sin(q) * 0.5)) for q in (0, math.pi / 2, math.pi, 3 * math.pi / 2)]
        tip = bm.verts.new((cx + dx * math.sin(t) * height, math.cos(t) * height, cz + dz * math.sin(t) * height))
        for i in range(4):
            f = bm.faces.new((b[i], b[(i + 1) % 4], tip))
            for loop, uvv in zip(f.loops, ((0, 0), (1, 0), (0.5, 1))):
                loop[uv].uv = uvv


def beam(bm, length=20.0, radius=0.8, segs=16):
    uv = bm.loops.layers.uv.new("UVMap")
    a = [bm.verts.new((0, radius * math.cos(2 * math.pi * i / segs), radius * math.sin(2 * math.pi * i / segs))) for i in range(segs)]
    b = [bm.verts.new((length, radius * math.cos(2 * math.pi * i / segs), radius * math.sin(2 * math.pi * i / segs))) for i in range(segs)]
    for i in range(segs):
        j = (i + 1) % segs
        f = bm.faces.new((a[i], a[j], b[j], b[i]))
        for loop, (u, v) in zip(f.loops, ((0, i / segs), (0, (i + 1) / segs), (1, (i + 1) / segs), (1, i / segs))):
            loop[uv].uv = (u, v)


def bolt(bm, length=14.0, width=0.5, segs=12, jitter=0.9, seed=3):
    import random
    r = random.Random(seed)
    rows = []
    for i in range(segs + 1):
        u = i / segs
        w = width * (1 - u * 0.7)
        z = 0 if i in (0, segs) else r.uniform(-jitter, jitter)
        rows.append(((u * length, z, -w / 2), (u * length, z, w / 2), u))
    quad_strip(bm, rows)


LIBRARY = {
    "slash_crescent_a": lambda bm: crescent(bm, 5, 130, 1.6, 40, 1.3),
    "slash_crescent_b": lambda bm: crescent(bm, 6, 110, 0.9, 40, 1.8, 0.6),
    "slash_crescent_wide": lambda bm: crescent(bm, 6.5, 170, 2.6, 48, 1.1),
    "slash_streak": lambda bm: streak(bm, 12, 0.5),
    "slash_streak_wide": lambda bm: streak(bm, 12, 1.4),
    "ring_flat": lambda bm: ring_flat(bm, 5, 4.2),
    "ring_thick": lambda bm: ring_flat(bm, 5, 3.0),
    "shock_dome": lambda bm: dome(bm, 6),
    "cone_dash": lambda bm: cone(bm, 12, 3.2),
    "spiral_ribbon": lambda bm: spiral(bm, 3, 3, 8, 0.9),
    "spike_single": lambda bm: spike(bm, 4, 0.45),
    "spike_crown": lambda bm: crown(bm, 12, 3.0, 3.5),
    "beam_tube": lambda bm: beam(bm, 20, 0.8),
    "lightning_ribbon": lambda bm: bolt(bm, 14, 0.5),
}


def main():
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    names = []
    for name, build in LIBRARY.items():
        for o in list(bpy.data.objects):
            bpy.data.objects.remove(o)
        obj = new_mesh(name, build)
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        bpy.ops.export_scene.gltf(filepath=f"{OUT}/{name}.glb", export_format="GLB", use_selection=True, export_apply=True)
        bpy.ops.export_scene.fbx(filepath=f"{OUT}/{name}.fbx", use_selection=True, axis_forward="-Z", axis_up="Y")
        names.append(name)
        obj.select_set(False)
    print(len(names), "maillages")


if __name__ == "__main__":
    main()
