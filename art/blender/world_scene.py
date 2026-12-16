"""Ville de Brechemoulin assemblee dans Blender a partir des modeles existants.

Miroir Python de src/shared/logic/CityPlan.lua (seed 131, rayon 520, place 70) :
rues, lots de batiments du kit, remparts, tours, portes, GrandMoulin, arbres,
decors et massifs de fleurs. Les modeles sont importes / construits une seule
fois puis dupliques en copies liees (obj.copy(), donnees partagees).

Coordonnees : on travaille en coordonnees Lua (x, z) puis on place en Blender
avec y = -z (conversion Roblox -> Blender). Z = haut.

Usage :
  "/c/Program Files/Blender Foundation/Blender 5.3/blender.exe" --background --python art/blender/world_scene.py
Produit art/blender/monde.blend, art/preview/ville_scene.png, art/preview/ville_rue.png.
"""
import math
import os
import random
import sys

sys.dont_write_bytecode = True

import bmesh  # noqa: E402
import bpy  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
EXPORT = os.path.join(ROOT, "art", "export")
PREVIEW = os.path.join(ROOT, "art", "preview")
BLEND_OUT = os.path.join(HERE, "monde.blend")

# Constantes de CityPlan.lua et de la ville Brechemoulin (ContinentData.lua)
SEED = 131
RADIUS = 520
PLAZA = 70
DENSITY = 1.0
STREET = 24
AVENUE = 36
CROSS_EVERY = 150
CROSS_WIDTH = 22
GAP = 0.8
WALL_SEGMENT = 48
GATE_HALF = 20

PROTO_COLL = None
RNG = random.Random(SEED)
_mats = {}


# ------------------------------------------------------------------ utilitaires

def load_kit():
    """Execute kit.py sans son appel final main() (qui relancerait l'export)."""
    path = os.path.join(HERE, "kit.py")
    with open(path, encoding="utf-8") as f:
        src = f.read().rsplit("\nmain()", 1)[0]
    ns = {"__name__": "kit", "__file__": path}
    exec(compile(src, path, "exec"), ns)
    return ns


def lcg(seed):
    """Generateur identique a CityPlan.lua (random(seed))."""
    state = (seed * 7919 + 104729) % 2147483647

    def nxt():
        nonlocal state
        state = (state * 48271) % 2147483647
        return state / 2147483647

    return nxt


def srgb_lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def color_mat(name, rgb, rough=0.85):
    if name not in _mats:
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = (*[srgb_lin(v / 255) for v in rgb], 1.0)
        b.inputs["Roughness"].default_value = rough
        _mats[name] = m
    return _mats[name]


def yaw_at(a):
    """Meme formule que CityPlan.surroundings : orientation tangente au rempart."""
    return math.atan2(-math.cos(a), -math.sin(a))


def link(obj):
    bpy.context.scene.collection.objects.link(obj)
    return obj


def place(proto, name, x, z, rot=0.0, scale=(1.0, 1.0, 1.0), lift=0.0):
    """Copie liee d'un prototype. (x, z) en coordonnees Lua, converties en Blender (x, -z)."""
    o = proto.copy()  # obj.copy() : les donnees mesh restent partagees
    o.name = name
    o.location = (x, -z, lift)
    o.rotation_euler = (0.0, 0.0, rot)
    o.scale = scale
    return link(o)


def bbox(me):
    xs = [v.co.x for v in me.vertices]
    ys = [v.co.y for v in me.vertices]
    zs = [v.co.z for v in me.vertices]
    return (max(xs) - min(xs), max(ys) - min(ys), max(zs) - min(zs))


def join(objs, name, recenter=False):
    """Fusionne des meshes (en coordonnees monde) en un seul objet, materiaux conserves."""
    bm = bmesh.new()
    mats = []
    for o in objs:
        tmp = bmesh.new()
        tmp.from_mesh(o.data)
        tmp.transform(o.matrix_world)
        remap = []
        for m in o.data.materials:
            if m is None:
                m = color_mat("defaut", (180, 180, 180))
            if m not in mats:
                mats.append(m)
            remap.append(mats.index(m))
        if not remap:
            if not mats:
                mats.append(color_mat("defaut", (180, 180, 180)))
            remap = [0]
        vmap = {v: bm.verts.new(v.co) for v in tmp.verts}
        for f in tmp.faces:
            nf = bm.faces.new([vmap[v] for v in f.verts])
            nf.material_index = remap[min(f.material_index, len(remap) - 1)]
        tmp.free()
    if recenter and len(bm.verts):
        xs = [v.co.x for v in bm.verts]
        ys = [v.co.y for v in bm.verts]
        zs = [v.co.z for v in bm.verts]
        off = Vector(((min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2, min(zs)))
        for v in bm.verts:
            v.co -= off
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for m in mats:
        me.materials.append(m)
    return bpy.data.objects.new(name, me)


def to_proto(obj, name, recenter=False):
    """Range un objet fusionne dans la collection de prototypes (masquee du rendu)."""
    obj.name = name
    obj.data.name = name
    PROTO_COLL.objects.link(obj)
    return obj


def import_glb(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    return [o for o in bpy.data.objects if o not in before]


def proto_from_glb(filename, name, recenter=False, long_axis_x=False):
    objs = import_glb(os.path.join(EXPORT, filename))
    bpy.context.view_layer.update()
    meshes = [o for o in objs if o.type == "MESH"]
    obj = join(meshes, name, recenter)
    for o in objs:
        bpy.data.objects.remove(o, do_unlink=True)
    if long_axis_x:
        dx, dy, _ = bbox(obj.data)
        if dy > dx:
            obj.data.transform(Matrix.Rotation(math.pi / 2, 4, "Z"))
    return to_proto(obj, name)


def proto_from_tag(tag, name):
    """Fusionne un bâtiment construit par kit.build_instance (hiérarchie tag -> racines -> meshes)."""
    root = bpy.data.objects[tag]
    bpy.context.view_layer.update()
    kids = list(root.children_recursive)
    obj = join([o for o in kids if o.type == "MESH"], name)
    for o in kids + [root]:
        bpy.data.objects.remove(o, do_unlink=True)
    return to_proto(obj, name)


def quad_mesh(name, quads, rgb):
    """Un seul objet de quads plats (sol, rues)."""
    verts, faces = [], []
    for q in quads:
        i = len(verts)
        verts.extend(q)
        faces.append((i, i + 1, i + 2, i + 3))
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    me.update()
    me.materials.append(color_mat(name, rgb))
    return link(bpy.data.objects.new(name, me))


def ngon_mesh(name, pts, rgb):
    me = bpy.data.meshes.new(name)
    me.from_pydata(pts, [], [tuple(range(len(pts)))])
    me.update()
    me.materials.append(color_mat(name, rgb))
    return link(bpy.data.objects.new(name, me))


def set_render(width, height):
    """Cycles CPU : EEVEE plante (segfault) sur ce GPU/pilote en mode --background."""
    scene = bpy.context.scene
    if not bpy.context.preferences.addons.get("cycles"):
        bpy.ops.preferences.addon_enable(module="cycles")
    r = scene.render
    r.engine = "CYCLES"
    r.resolution_x, r.resolution_y = width, height
    r.resolution_percentage = 100
    r.image_settings.file_format = "PNG"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 32
    if hasattr(scene.cycles, "use_denoising"):
        scene.cycles.use_denoising = True
    scene.view_settings.view_transform = "Standard"
    print("MOTEUR", r.engine, flush=True)


def make_camera(name, loc, target, lens):
    cd = bpy.data.cameras.new(name)
    cd.lens = lens
    cd.clip_end = 5000
    cam = bpy.data.objects.new(name, cd)
    cam.location = loc
    d = Vector(target) - Vector(loc)
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    return link(cam)


# ------------------------------------------------------------------ plan (CityPlan.lua)

def generate(models, palettes):
    """Port de CityPlan.generate : lots (x = centre, z, yaw, largeur, etages)."""
    nxt = lcg(SEED)
    reach = RADIUS * 0.85
    depth = kit_depth
    step = depth * 2 + STREET + 2
    rows = math.floor(reach / step)
    lots = []
    for k in range(-rows, rows + 1):
        block_z = k * step
        for z, yaw in ((block_z + depth / 2 + 1, 0), (block_z - depth / 2 - 1, 180)):
            x = -reach
            while x < reach:
                model = models[math.floor(nxt() * len(models))]
                w = model["width"]
                center = x + w / 2
                since = (x + reach) % CROSS_EVERY
                if abs(center) < AVENUE / 2 + w / 2:
                    x = AVENUE / 2
                elif since + w > CROSS_EVERY:
                    x += CROSS_EVERY - since + CROSS_WIDTH
                else:
                    dist = math.hypot(center, z)
                    if dist + w / 2 < reach and dist > PLAZA + w / 2:
                        central = (1 - dist / reach) * DENSITY
                        floors = model["min"] + math.floor(
                            (model["max"] - model["min"]) * central + nxt() * 1.2
                        )
                        floors = min(max(floors, model["min"]), model["max"])
                        palette = palettes[math.floor(nxt() * len(palettes))]
                        lots.append({"model": model["id"], "width": w, "floors": floors,
                                     "palette": palette, "x": center, "z": z, "yaw": yaw})
                    x += w + GAP
    return lots


def surroundings(reach):
    """Port de CityPlan.surroundings (walled = true)."""
    depth = kit_depth
    step = depth * 2 + STREET + 2
    rows = math.floor(reach / step)
    streets = []  # (cx, cz, sx, sz) en coordonnees Lua
    for k in range(-rows - 1, rows + 1):
        z = (k + 0.5) * step
        if abs(z) < reach:
            half = math.sqrt(reach * reach - z * z)
            streets.append((0.0, z, half * 2, STREET))
    streets.append((0.0, 0.0, AVENUE, reach * 2 + 32))
    x = -reach + CROSS_EVERY
    while x < reach:
        c = x + CROSS_WIDTH / 2
        if abs(c) < reach:
            half = math.sqrt(reach * reach - c * c)
            streets.append((c, 0.0, CROSS_WIDTH, half * 2))
        x += CROSS_EVERY

    R = reach + 16
    east_angle = math.asin((step / 2) / R)
    angles = [math.pi / 2, -math.pi / 2, east_angle, math.pi - east_angle]
    gates = [(R * math.cos(a), R * math.sin(a), yaw_at(a)) for a in angles]
    towers = []
    for a in angles:
        for side in (-1, 1):
            fl = a + side * (GATE_HALF + 6) / R
            towers.append((R * math.cos(fl), R * math.sin(fl), yaw_at(fl)))
    walls = []
    count = math.ceil(2 * math.pi * R / WALL_SEGMENT)
    stp = 2 * math.pi / count
    for i in range(count):
        a = (i + 0.5) * stp
        px, pz = R * math.cos(a), R * math.sin(a)
        opened = any(math.hypot(px - gx, pz - gz) < GATE_HALF + WALL_SEGMENT / 2 for gx, gz, _ in gates)
        if not opened:
            walls.append((px, pz, yaw_at(a), R * stp + 1))
            if i % 5 == 0:
                b = i * stp
                towers.append((R * math.cos(b), R * math.sin(b), yaw_at(b)))
    return streets, gates, towers, walls, R


def rect_of_street(s):
    cx, cz, sx, sz = s
    return (cx - sx / 2, cx + sx / 2, cz - sz / 2, cz + sz / 2)


def rect_of_lot(lot):
    w = lot["width"]
    half_d = kit_depth / 2 + 1.5
    return (lot["x"] - w / 2, lot["x"] + w / 2, lot["z"] - half_d, lot["z"] + half_d)


def free(x, z, margin, rects):
    for x0, x1, z0, z1 in rects:
        if x0 - margin <= x <= x1 + margin and z0 - margin <= z <= z1 + margin:
            return False
    return True


# ------------------------------------------------------------------ assemblage

def build_ground(streets, reach, plaza_rgb):
    """Sol vert, une rue = un quad (les rues en grille de cellules donnent des zones noires dans Cycles).
    Les rues nord-sud (avenue, rues transversales) sont posees 2 cm plus haut que les rues est-ouest."""
    big = 1400
    quad_mesh("sol", [[(-big, -big, 0), (big, -big, 0), (big, big, 0), (-big, big, 0)]], (150, 186, 108))
    for idx, (cx, cz, sx, sz) in enumerate(streets):
        x0, x1 = cx - sx / 2, cx + sx / 2
        y0, y1 = -(cz + sz / 2), -(cz - sz / 2)  # y Blender = -z Lua
        # hauteur distincte par rue : des faces coplanaires voisines donnent des zones noires dans Cycles
        lift = 0.04 + 0.002 * idx
        # anti-horaire vu du dessus : normale vers +Z
        quad = [(x0, y0, lift), (x1, y0, lift), (x1, y1, lift), (x0, y1, lift)]
        quad_mesh(f"rue_{idx:02d}", [quad], (196, 184, 164))
    circle = [(PLAZA * math.cos(t), PLAZA * math.sin(t), 0.02)
              for t in (i / 48 * math.tau for i in range(48))]
    ngon_mesh("place", circle, (208, 198, 180))


def build_kit_protos(kit, models):
    palettes = list(kit["PALETTES"])
    widths = kit["WIDTHS"]
    pools = {}
    for w in widths:
        cands = [m for m in models if m["width"] == w]
        pools[w] = RNG.sample(cands, 10)
    protos = {}
    k = 0
    for w in widths:
        protos[w] = []
        for m in pools[w]:
            floors = RNG.randint(m["min"], m["max"])
            pal = palettes[(k * 5) % len(palettes)]
            k += 1
            tag = f"bat_{m['id']}_{floors}f_{pal}"
            kit["build_instance"](m, floors, pal, 0.0, 0.0, 0.0, tag)
            proto = proto_from_tag(tag, f"proto_{tag}")
            protos[w].append((proto, floors, m["ground"]))
    return protos


def pick_proto(pool, floors, idx):
    best = min(abs(f - floors) for _, f, _ in pool)
    close = [(p, g) for p, f, g in pool if abs(f - floors) == best]
    return close[idx % len(close)]


def load_shopfronts():
    """Devantures de boutiques.glb : { largeur : [prototypes] }."""
    objs = import_glb(os.path.join(EXPORT, "boutiques.glb"))
    bpy.context.view_layer.update()
    fronts = {}
    roots = [o for o in objs if o.parent is None and o.name.startswith("boutique_")]
    for root in sorted(roots, key=lambda o: o.name):
        name = root.name.split(".")[0]
        meshes = [o for o in [root, *root.children_recursive] if o.type == "MESH"]
        obj = join(meshes, "proto_" + name)
        fronts.setdefault(int(name.rsplit("_", 1)[1]), []).append(to_proto(obj, "proto_" + name))
    for o in objs:
        if o.name in bpy.data.objects and not o.name.startswith("proto_"):
            bpy.data.objects.remove(o, do_unlink=True)
    return fronts


def place_city_lots(lots, protos):
    fronts = load_shopfronts()
    shops = 0
    for i, lot in enumerate(lots):
        proto, ground = pick_proto(protos[lot["width"]], lot["floors"], i)
        if ground in ("boutiques", "atelier") and fronts.get(lot["width"]):
            choices = fronts[lot["width"]]
            place(choices[(i * 7) % len(choices)], f"devanture_{i:03d}", lot["x"], lot["z"],
                  rot=math.radians(lot["yaw"]))
            shops += 1
        # yaw Lua 0 : facade vers +Z Roblox = -Y Blender, donc rotation identique
        place(proto, f"lot_{i:03d}", lot["x"], lot["z"], rot=math.radians(lot["yaw"]))
    print(f"DEVANTURES {shops}")


def import_rempart_set(streets, gates, towers, walls, R):
    wall_proto = proto_from_glb("Rempart.glb", "proto_rempart", recenter=True, long_axis_x=True)
    tower_proto = proto_from_glb("Tour.glb", "proto_tour", recenter=True)
    gate_proto = proto_from_glb("PorteDeVille.glb", "proto_porte", recenter=True)
    wx = bbox(wall_proto.data)[0]
    for i, (px, pz, yaw, length) in enumerate(walls):
        place(wall_proto, f"rempart_{i:02d}", px, pz, rot=yaw, scale=(length / wx, 1.0, 1.0))
    for i, (tx, tz, yaw) in enumerate(towers):
        place(tower_proto, f"tour_{i:02d}", tx, tz, rot=yaw)
    for i, (gx, gz, yaw) in enumerate(gates):
        place(gate_proto, f"porte_{i}", gx, gz, rot=yaw)
    print(f"REMPARTS segments={len(walls)} tours={len(towers)} portes={len(gates)}")
    return tower_proto


def place_mill():
    mill = proto_from_glb("GrandMoulin.glb", "proto_moulin", recenter=True)
    place(mill, "grand_moulin", -56.0, 0.0, rot=math.pi / 2)
    return mill


def scatter_forest(n_target, R):
    clusters = 14
    per = math.ceil(n_target / clusters)
    trees = []
    for c in range(clusters):
        ang = (c + RNG.uniform(-0.3, 0.3)) * 2 * math.pi / clusters
        dist = RNG.uniform(R + 60, 640)
        cx, cz = dist * math.cos(ang), dist * math.sin(ang)
        placed, tries = 0, 0
        while placed < per and tries < 400 and len(trees) < n_target:
            tries += 1
            x = cx + RNG.gauss(0, 22)
            z = cz + RNG.gauss(0, 22)
            d = math.hypot(x, z)
            if d < R + 16 or d > 760:
                continue
            if any(math.hypot(x - tx, z - tz) < 4.5 for tx, tz in trees):
                continue
            trees.append((x, z))
            placed += 1
    return trees


def place_trees(rects, R, mill_rect):
    tree_names = sorted(f for f in os.listdir(EXPORT) if f.startswith("Arbre_") and f.endswith(".glb"))
    protos = [proto_from_glb(n, "proto_" + n[:-4]) for n in tree_names]
    forest = scatter_forest(200, R)
    for i, (x, z) in enumerate(forest):
        s = RNG.uniform(0.9, 1.2)
        place(RNG.choice(protos), f"arbre_{i:03d}", x, z, rot=RNG.uniform(0, math.tau), scale=(s, s, s))
    # quelques arbres sur la place (hors rues, lots, moulin et fontaine)
    plaza_trees = []
    tries = 0
    while len(plaza_trees) < 8 and tries < 5000:
        tries += 1
        a = RNG.uniform(0, math.tau)
        d = RNG.uniform(22, 62)
        x, z = d * math.cos(a), d * math.sin(a)
        if not free(x, z, 4, rects + [mill_rect]):
            continue
        if any(math.hypot(x - tx, z - tz) < 7 for tx, tz in plaza_trees):
            continue
        plaza_trees.append((x, z))
        s = RNG.uniform(0.8, 1.0)
        place(RNG.choice(protos), f"arbre_place_{len(plaza_trees)}", x, z,
              rot=RNG.uniform(0, math.tau), scale=(s, s, s))
    print(f"ARBRES foret={len(forest)} place={len(plaza_trees)} modeles={len(protos)}")
    return forest


def place_decors(streets):
    decor_names = ["Banc", "Buisson", "Buisson_baies", "Caisses_pile", "Charrette", "Etal_fruits",
                   "Etal_tissus", "Lampadaire", "Lampadaire_double", "Panneau_indicateur", "Tonneaux_pile"]
    protos = {n: proto_from_glb(os.path.join("decors", n + ".glb"), "decor_" + n) for n in decor_names}
    fontaine = proto_from_glb(os.path.join("decors", "Fontaine.glb"), "decor_Fontaine", recenter=True)
    puits = proto_from_glb(os.path.join("decors", "Puits.glb"), "decor_Puits", recenter=True)
    place(fontaine, "fontaine_place", 0.0, 0.0)
    place(puits, "puits_place", -24.0, 26.0)
    count = 0
    names = list(protos)
    for cx, cz, sx, sz in streets:
        if sz == STREET:  # rue est-ouest
            x = cx - sx / 2 + 6
            while x < cx + sx / 2 - 6:
                x += RNG.uniform(24, 46)
                if abs(x) < 26 or abs(x) > sx / 2 - 6:
                    continue
                if RNG.random() > 0.3:
                    continue
                zc = cz + RNG.choice((-1, 1)) * (STREET / 2 - 4)
                n = RNG.choice(names)
                place(protos[n], f"decor_{count:03d}", x, zc, rot=RNG.choice((0.0, math.pi)))
                count += 1
        elif sx == CROSS_WIDTH:  # rue nord-sud
            z = cz - sz / 2 + 6
            while z < cz + sz / 2 - 6:
                z += RNG.uniform(24, 46)
                if abs(z) < 26 or RNG.random() > 0.25:
                    continue
                xc = cx + RNG.choice((-1, 1)) * (CROSS_WIDTH / 2 - 4)
                n = RNG.choice(names)
                place(protos[n], f"decor_{count:03d}", xc, z, rot=RNG.choice((math.pi / 2, -math.pi / 2)))
                count += 1
    print(f"DECORS {count} le long des rues")


def place_flowers(rects, R, tree_pts):
    colors = [(236, 120, 160), (250, 220, 90), (178, 132, 230), (250, 250, 244), (240, 150, 90)]
    protos = []
    for i, rgb in enumerate(colors):
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=1, radius=0.42)
        me = bpy.data.meshes.new(f"fleur_{i}")
        bm.to_mesh(me)
        bm.free()
        me.materials.append(color_mat(f"fleur_{i}", rgb, rough=0.6))
        obj = bpy.data.objects.new(f"fleur_{i}", me)
        PROTO_COLL.objects.link(obj)
        protos.append(obj)
    beds = []
    # massifs sur la place
    tries = 0
    while len([b for b in beds if b[2] == "place"]) < 8 and tries < 4000:
        tries += 1
        a = RNG.uniform(0, math.tau)
        d = RNG.uniform(18, 62)
        x, z = d * math.cos(a), d * math.sin(a)
        if free(x, z, 4, rects) and not (abs(x) < 30 and abs(z) < 30 and math.hypot(x + 56, z) < 30):
            beds.append((x, z, "place"))
    # massifs hors des remparts
    tries = 0
    while len([b for b in beds if b[2] == "foret"]) < 20 and tries < 4000:
        tries += 1
        a = RNG.uniform(0, math.tau)
        d = RNG.uniform(R + 14, 600)
        x, z = d * math.cos(a), d * math.sin(a)
        if any(math.hypot(x - tx, z - tz) < 6 for tx, tz in tree_pts):
            continue
        beds.append((x, z, "foret"))
    count = 0
    for bx, bz, _ in beds:
        for j in range(RNG.randint(7, 10)):
            ang = RNG.uniform(0, math.tau)
            r = RNG.uniform(0, 3.2)
            place(RNG.choice(protos), f"fleur_{count:04d}", bx + r * math.cos(ang),
                  bz + r * math.sin(ang), lift=0.3)
            count += 1
    print(f"FLEURS massifs={len(beds)} fleurs={count}")


def add_lights_world():
    scene = bpy.context.scene
    world = bpy.data.worlds.new("ciel")
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.52, 0.72, 0.93, 1.0)
    bg.inputs["Strength"].default_value = 1.0
    scene.world = world
    sun_data = bpy.data.lights.new("soleil", "SUN")
    sun_data.energy = 4.0
    sun_data.color = (1.0, 0.86, 0.68)
    sun = bpy.data.objects.new("soleil", sun_data)
    sun.rotation_euler = (math.radians(55), 0.0, math.radians(-30))
    link(sun)


# ------------------------------------------------------------------ main

kit_depth = 26


def main():
    global PROTO_COLL, kit_depth
    bpy.ops.wm.read_factory_settings(use_empty=True)
    PROTO_COLL = bpy.data.collections.new("Prototypes")
    bpy.context.scene.collection.children.link(PROTO_COLL)
    # prototypes masques du rendu : seules les copies liees sont visibles
    bpy.context.view_layer.layer_collection.children[PROTO_COLL.name].exclude = True

    kit = load_kit()
    kit_depth = kit["DEPTH"]
    models = kit["make_models"](100)
    palettes = list(kit["PALETTES"])
    reach = RADIUS * 0.85

    streets, gates, towers, walls, R = surroundings(reach)
    lots = generate(models, palettes)
    print(f"LOTS {len(lots)} rues={len(streets)}")

    build_ground(streets, reach, None)
    protos = build_kit_protos(kit, models)
    place_city_lots(lots, protos)
    print(f"BATIMENTS prototypes={sum(len(v) for v in protos.values())} copies={len(lots)}")

    import_rempart_set(streets, gates, towers, walls, R)
    mill_rect = (-75, -35, -25, 25)
    place_mill()

    rects = [rect_of_street(s) for s in streets] + [rect_of_lot(l) for l in lots]
    tree_pts = place_trees(rects, R, mill_rect)
    place_decors(streets)
    place_flowers(rects, R, tree_pts)

    add_lights_world()
    set_render(1600, 1100)
    cam = make_camera("cam_aerienne", (-560.0, -820.0, 640.0), (0.0, 0.0, 0.0), 32)
    bpy.context.scene.camera = cam
    bpy.context.scene.render.filepath = os.path.join(PREVIEW, "ville_scene.png")
    bpy.ops.render.render(write_still=True)

    set_render(1600, 900)
    street_cam = make_camera("cam_rue", (-150.0, -39.0, 6.0), (300.0, -39.0, 4.0), 28)
    bpy.context.scene.camera = street_cam
    bpy.context.scene.render.filepath = os.path.join(PREVIEW, "ville_rue.png")
    bpy.ops.render.render(write_still=True)

    bpy.ops.wm.save_as_mainfile(filepath=BLEND_OUT)
    print("SAUVEGARDE", BLEND_OUT)


main()
