"""Carte du continent et relief du massif "Hauts de Col Noir" (RobloxForge).

Usage (depuis la racine du depot) :
    "/c/Program Files/Blender Foundation/Blender 5.3/blender.exe" --background --python art/blender/world_map.py

Produit :
    src/shared/data/MapLayout.lua        (relief : massif, sommets, chemins, villages)
    art/preview/carte_continent.png      (vue de dessus du continent)
    art/preview/carte_montagnes.png      (vue 3D du massif)

ContinentData.lua est un fichier Luau : ses donnees sont recopiees ici (Blender ne lit pas le Luau).
Coordonnees Roblox : x = est, z = sud (nord = -z). Blender : X = x, Y = -z, Z = haut.
1 unite Blender = 100 studs (S = 0.01).
"""

import bisect
import math
import os
import random

import bpy
from mathutils import Vector, kdtree

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
LUA_PATH = os.path.join(ROOT, "src", "shared", "data", "MapLayout.lua")
PREVIEW_DIR = os.path.join(ROOT, "art", "preview")
S = 0.01

# ---------------------------------------------------------------------------
# Donnees de ContinentData.lua (copie a l'identique)
# ---------------------------------------------------------------------------
CONT_RADIUS = 60000

# (id, x, z, teinte)
REGIONS = [
    ("rives", 0, 56000, (0.93, 0.88, 0.60)),
    ("champs_de_sel", 0, 47000, (0.96, 0.90, 0.55)),
    ("sylve_grise", 0, 36000, (0.55, 0.72, 0.55)),
    ("brume_noire", 15000, 23000, (0.65, 0.68, 0.72)),
    ("col_noir", -15000, 23000, (0.60, 0.66, 0.60)),
    ("sablerune", -36000, -6000, (0.96, 0.84, 0.60)),
    ("cendres_vives", 36000, -6000, (0.90, 0.70, 0.60)),
    ("couronne_blanche", 0, -35000, (0.92, 0.95, 1.00)),
    ("antique_couronne", 0, 0, (0.70, 0.88, 0.60)),
]

# (x, z, radius, kind)
CITIES = [
    (0, 48000, 520, "ville"),  # brechemoulin
    (300, 36500, 460, "ville"),  # hautepine
    (14000, 23500, 420, "ville"),  # croquevase
    (-13500, 23500, 420, "ville"),  # cruxmont
    (-420, 0, 900, "capitale"),  # aureval
    (-35000, -5500, 460, "ville"),  # cantelame
    (35000, -5500, 420, "ville"),  # brasillon
    (-200, -34000, 420, "ville"),  # vigile_sur_neige
    (120, 53000, 150, "relais"),  # relais_des_salines
    (-150, 42500, 150, "relais"),  # relais_du_gue
    (100, 29000, 150, "relais"),  # relais_de_la_sylve
    (-300, 14000, 150, "relais"),  # relais_du_lac
]

ROADS = [
    [(430, 57080), (150, 55400), (120, 53000), (-200, 50600), (0, 48000), (-150, 42500),
     (300, 36500), (100, 29000), (-300, 14000), (-420, 0), (-200, -16000), (-200, -34000)],
    [(100, 29000), (6000, 25500), (14000, 23500), (26000, 8000), (35000, -5500)],
    [(100, 29000), (-6000, 25500), (-13500, 23500), (-25000, 8000), (-35000, -5500)],
]

RIVER = [(600, -37000), (1800, -18000), (700, -2000), (1100, 6000), (2600, 21000),
         (1500, 34000), (2100, 45000), (900, 54500), (820, 56264)]

CRUXMONT = (-13500, 23500, 420)  # x, z, rayon de la ville (place plate)

# ---------------------------------------------------------------------------
# Parametres du massif
# ---------------------------------------------------------------------------
MASSIF = {"name": "Hauts de Col Noir", "x": -18000, "z": 21000, "radius": 4500, "baseHeight": 90}
PEAK_COUNT = 60
PATH_WIDTH = 18
VILLAGE_RADIUS = 90
SLOPE_TARGET = 0.22  # cible de dimensionnement des chemins
SLOPE_LIMIT = 0.28  # regle obligatoire (verifiee avec 0.30 de marge)
SEG_MIN, SEG_MAX = 80, 200
START = (-13500, 23500, 70)
VILLAGE_SPECS = [
    ("nid_daigle", "Nid-d'Aigle", -15500, 19000, 260),
    ("hautevire", "Hautevire", -20000, 17500, 340),
    ("sainte_corniche", "Sainte-Corniche", -20800, 22800, 430),
    ("les_terrasses", "Les Terrasses", -17000, 24000, 520),
]


# ---------------------------------------------------------------------------
# Geometrie du relief
# ---------------------------------------------------------------------------
def clamp(v, lo, hi):
    return max(lo, min(hi, v))


def horiz(a, b):
    return math.hypot(b[0] - a[0], b[1] - a[1])


def curve_point(a, b, t, amp, k=2):
    """Point d'un lacet sinusoidal entre a et b (extremites exactes)."""
    dx, dz = b[0] - a[0], b[1] - a[1]
    L = math.hypot(dx, dz)
    nx, nz = -dz / L, dx / L
    off = amp * math.sin(2 * math.pi * k * t) * math.sin(math.pi * t)
    return (a[0] + dx * t + nx * off, a[1] + dz * t + nz * off)


def curve_length(a, b, amp, n):
    prev = curve_point(a, b, 0.0, amp)
    total = 0.0
    for i in range(1, n + 1):
        p = curve_point(a, b, i / n, amp)
        total += math.dist(p, prev)
        prev = p
    return total


def build_route(a, b):
    """Chemin de a vers b, altitude proportionnelle a la distance horizontale parcourue."""
    dy = b[2] - a[2]
    need = abs(dy) / SLOPE_TARGET
    amp = 0.0
    if need > horiz(a, b):
        lo, hi = 0.0, 3000.0
        for _ in range(50):
            mid = (lo + hi) / 2
            if curve_length(a, b, mid, 800) < need:
                lo = mid
            else:
                hi = mid
        amp = hi
    N = 4000
    pts = [curve_point(a, b, i / N, amp) for i in range(N + 1)]
    cum = [0.0]
    for i in range(1, N + 1):
        cum.append(cum[-1] + math.dist(pts[i], pts[i - 1]))
    total = cum[-1]
    assert total >= need, "chemin trop court pour la pente demandee"
    n = max(2, math.ceil(total / 190))
    out = []
    for k in range(n + 1):
        s = total * k / n
        idx = min(bisect.bisect_left(cum, s), N)
        if idx == 0:
            x, z = pts[0]
        else:
            s0, s1 = cum[idx - 1], cum[idx]
            f = 0.0 if s1 == s0 else (s - s0) / (s1 - s0)
            x = pts[idx - 1][0] + (pts[idx][0] - pts[idx - 1][0]) * f
            z = pts[idx - 1][1] + (pts[idx][1] - pts[idx - 1][1]) * f
        y = a[2] + dy * (s / total)
        out.append([round(x), round(z), round(y)])
    out[0] = [a[0], a[1], a[2]]
    out[-1] = [b[0], b[1], b[2]]
    return out


def seg_dist(px, pz, ax, az, bx, bz):
    abx, abz = bx - ax, bz - az
    L2 = abx * abx + abz * abz
    t = 0.0 if L2 == 0 else clamp(((px - ax) * abx + (pz - az) * abz) / L2, 0.0, 1.0)
    return math.hypot(px - (ax + abx * t), pz - (az + abz * t))


def dist_to_paths(px, pz, paths):
    best = float("inf")
    for p in paths:
        pts = p["pts"]
        for a, b in zip(pts, pts[1:]):
            best = min(best, seg_dist(px, pz, a[0], a[1], b[0], b[1]))
    return best


def dense_polyline(pts, pas=20.0):
    out = []
    for a, b in zip(pts, pts[1:]):
        L = math.hypot(b[0] - a[0], b[1] - a[1])
        n = max(1, int(math.ceil(L / pas)))
        for k in range(n):
            t = k / n
            out.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t))
    out.append(tuple(pts[-1]))
    return out


def generer_relief():
    villages = [
        {"id": i, "name": n, "x": x, "z": z, "y": y, "radius": VILLAGE_RADIUS}
        for i, n, x, z, y in VILLAGE_SPECS
    ]
    chain = [START] + [(v["x"], v["z"], v["y"]) for v in villages]
    src_ids = ["cruxmont"] + [v["id"] for v in villages]
    paths = []
    for k in range(len(chain) - 1):
        paths.append({
            "id": src_ids[k] + "_" + src_ids[k + 1],
            "width": PATH_WIDTH,
            "pts": build_route(chain[k], chain[k + 1]),
        })

    random.seed(7)
    cx, cz, R = MASSIF["x"], MASSIF["z"], MASSIF["radius"]
    cands = []
    attempts = 0
    while len(cands) < PEAK_COUNT:
        attempts += 1
        assert attempts < 300000, "placement des sommets impossible"
        r = (R - 400) * math.sqrt(random.random())
        th = random.random() * 2 * math.pi
        x = round(cx + r * math.cos(th))
        z = round(cz + r * math.sin(th))
        d = math.hypot(x - cx, z - cz)
        if d >= R - 400:
            continue
        rr = random.randint(250, 800)
        need = rr * 0.6 + 60
        if dist_to_paths(x, z, paths) < need:
            continue
        if any(math.hypot(x - v["x"], z - v["z"]) < need + VILLAGE_RADIUS for v in villages):
            continue
        if math.hypot(x - CRUXMONT[0], z - CRUXMONT[1]) < need + CRUXMONT[2] + 100:
            continue
        cands.append({"x": x, "z": z, "radius": rr, "d": d})

    cands.sort(key=lambda p: p["d"])
    heights = sorted((random.randint(300, 900) for _ in range(PEAK_COUNT)), reverse=True)
    peaks = []
    for p, h in zip(cands, heights):
        peaks.append({"x": p["x"], "z": p["z"], "radius": p["radius"], "height": h})
    return paths, peaks, villages


def verifier(paths, peaks, villages):
    assert len(paths) == len(villages) == 4, "il faut 4 chemins et 4 villages"
    assert len(peaks) == PEAK_COUNT, "nombre de sommets incorrect"
    assert paths[0]["pts"][0] == list(START), "le premier chemin doit partir de Cruxmont"
    for p in paths:
        pts = p["pts"]
        for a, b in zip(pts, pts[1:]):
            h = horiz(a, b)
            assert h > 0, "segment nul"
            assert SEG_MIN <= h <= SEG_MAX, "segment hors de 80..200 studs : %.1f" % h
            slope = abs(b[2] - a[2]) / h
            assert slope <= 0.30, "pente trop forte dans %s : %.3f" % (p["id"], slope)
    for k, v in enumerate(villages):
        last = paths[k]["pts"][-1]
        assert math.hypot(last[0] - v["x"], last[1] - v["z"]) < 5, "village %s hors du chemin" % v["id"]
        assert abs(last[2] - v["y"]) < 1, "altitude du village %s" % v["id"]
    for i, a in enumerate(villages):
        assert math.hypot(a["x"] - MASSIF["x"], a["z"] - MASSIF["z"]) < MASSIF["radius"], "village hors massif"
        for b in villages[i + 1:]:
            assert math.hypot(a["x"] - b["x"], a["z"] - b["z"]) >= 900, "villages trop proches"
    for p in peaks:
        need = p["radius"] * 0.6 + 60
        assert dist_to_paths(p["x"], p["z"], paths) >= need, "sommet trop pres d'un chemin"
        assert dist_to_paths(p["x"], p["z"], paths) >= need, "sommet trop pres d'un chemin"


def ecrire_lua(paths, peaks, villages):
    m = MASSIF
    L = [
        "--!nocheck",
        "-- Relief dessiné du premier continent. Fichier remplacé par art/blender/world_map.py.",
        "-- Coordonnées en studs (1 stud = 1 m), mêmes repères que ContinentData (nord = -Z).",
        "-- massif   : région de hautes montagnes { name, x, z, radius, baseHeight }",
        "-- peaks    : sommets { x, z, radius, height }  (height = altitude du sommet, au-dessus de la mer)",
        "-- paths    : chemins praticables { id, width, points = { { x, z, y }, ... } }  pente |dy|/distance <= 0.30",
        "-- villages : villages perchés { id, name, x, z, y, radius }  chacun au bout d'un chemin",
        "return {",
        '\tmassif = { name = "%s", x = %d, z = %d, radius = %d, baseHeight = %d },'
        % (m["name"], m["x"], m["z"], m["radius"], m["baseHeight"]),
        "\tpeaks = {",
    ]
    for p in peaks:
        L.append("\t\t{ x = %d, z = %d, radius = %d, height = %d }," % (p["x"], p["z"], p["radius"], p["height"]))
    L.append("\t},")
    L.append("\tpaths = {")
    for p in paths:
        L.append("\t\t{")
        L.append('\t\t\tid = "%s",' % p["id"])
        L.append("\t\t\twidth = %d," % PATH_WIDTH)
        L.append("\t\t\tpoints = {")
        for x, z, y in p["pts"]:
            L.append("\t\t\t\t{ %d, %d, %d }," % (x, z, y))
        L.append("\t\t\t},")
        L.append("\t\t},")
    L.append("\t},")
    L.append("\tvillages = {")
    for v in villages:
        L.append('\t\t{ id = "%s", name = "%s", x = %d, z = %d, y = %d, radius = %d },'
                 % (v["id"], v["name"], v["x"], v["z"], v["y"], v["radius"]))
    L.append("\t},")
    L.append("}")
    os.makedirs(os.path.dirname(LUA_PATH), exist_ok=True)
    with open(LUA_PATH, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(L) + "\n")


# ---------------------------------------------------------------------------
# Outils Blender
# ---------------------------------------------------------------------------
def bpos(x, z, zb):
    """Coordonnees studs -> Blender. zb est deja en unites Blender."""
    return (x * S, -z * S, zb)


def ajouter_objet(nom, donnee):
    ob = bpy.data.objects.new(nom, donnee)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def make_mat(nom, rgb, rough=0.9):
    m = bpy.data.materials.new(nom)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (rgb[0], rgb[1], rgb[2], 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    return m


class MeshBuilder:
    def __init__(self):
        self.verts = []
        self.faces = []
        self.fmat = []

    def vert(self, x, y, z):
        self.verts.append((x, y, z))
        return len(self.verts) - 1

    def face(self, idx, mat):
        self.faces.append(tuple(idx))
        self.fmat.append(mat)

    def build(self, nom, mats):
        me = bpy.data.meshes.new(nom)
        me.from_pydata(self.verts, [], self.faces)
        me.update()
        for m in mats:
            me.materials.append(m)
        for poly, mi in zip(me.polygons, self.fmat):
            poly.material_index = mi
        return ajouter_objet(nom, me)


def ribbon(mb, pts, largeur, mat):
    """Ruban plat. pts = liste de (x_studs, z_studs, zb_blender)."""
    n = len(pts)
    gauche, droite = [], []
    for i, (x, z, zb) in enumerate(pts):
        a = pts[max(i - 1, 0)]
        b = pts[min(i + 1, n - 1)]
        dx, dz = b[0] - a[0], b[1] - a[1]
        L = math.hypot(dx, dz) or 1.0
        nx, nz = -dz / L, dx / L
        h = largeur / 2
        gauche.append(mb.vert(*bpos(x + nx * h, z + nz * h, zb)))
        droite.append(mb.vert(*bpos(x - nx * h, z - nz * h, zb)))
    for i in range(n - 1):
        mb.face((gauche[i], gauche[i + 1], droite[i + 1], droite[i]), mat)


def disc(mb, cx, cz, r, zb, segs, mat):
    c = mb.vert(*bpos(cx, cz, zb))
    ring = [mb.vert(*bpos(cx + r * math.cos(2 * math.pi * i / segs),
                          cz + r * math.sin(2 * math.pi * i / segs), zb)) for i in range(segs)]
    for i in range(segs):
        mb.face((c, ring[i], ring[(i + 1) % segs]), mat)


def cone(mb, bx, by, z0, r0, z1, segs, mat):
    """Cone plein (base a z0 de rayon r0, pointe a z1). bx, by en Blender."""
    apex = mb.vert(bx, by, z1)
    ring = [mb.vert(bx + r0 * math.cos(2 * math.pi * i / segs),
                    by + r0 * math.sin(2 * math.pi * i / segs), z0) for i in range(segs)]
    for i in range(segs):
        mb.face((ring[i], ring[(i + 1) % segs], apex), mat)


def boite(mb, x0, x1, y0, y1, z0, z1, mat):
    c = [mb.vert(x0, y0, z0), mb.vert(x1, y0, z0), mb.vert(x1, y1, z0), mb.vert(x0, y1, z0),
         mb.vert(x0, y0, z1), mb.vert(x1, y0, z1), mb.vert(x1, y1, z1), mb.vert(x0, y1, z1)]
    for q in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
        mb.face(tuple(c[i] for i in q), mat)


def toit(mb, x0, x1, y0, y1, z0, z1, mat):
    sommet = mb.vert((x0 + x1) / 2, (y0 + y1) / 2, z1)
    b = [mb.vert(x0, y0, z0), mb.vert(x1, y0, z0), mb.vert(x1, y1, z0), mb.vert(x0, y1, z0)]
    for i in range(4):
        mb.face((b[i], b[(i + 1) % 4], sommet), mat)


def nouvelle_scene(out, w, h, samples):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x = w
    sc.render.resolution_y = h
    sc.render.resolution_percentage = 100
    sc.render.image_settings.file_format = "PNG"
    sc.render.filepath = out
    monde = bpy.data.worlds.new("Ciel")
    sc.world = monde
    monde.use_nodes = True
    fond = monde.node_tree.nodes["Background"]
    fond.inputs["Color"].default_value = (0.62, 0.86, 1.0, 1.0)
    fond.inputs["Strength"].default_value = 0.6
    return sc


def ajouter_soleil(rot_deg, energie, couleur):
    lum = bpy.data.lights.new("Soleil", "SUN")
    lum.energy = energie
    lum.color = couleur
    ob = ajouter_objet("Soleil", lum)
    ob.rotation_euler = tuple(math.radians(v) for v in rot_deg)


def ajouter_camera(loc, cible=None, ortho=None, lens=40.0, clip=5000.0):
    c = bpy.data.cameras.new("Camera")
    if ortho:
        c.type = "ORTHO"
        c.ortho_scale = ortho
    else:
        c.lens = lens
    c.clip_start = 0.1
    c.clip_end = clip
    ob = ajouter_objet("Camera", c)
    ob.location = loc
    if cible is None:
        ob.rotation_euler = (0.0, 0.0, 0.0)
    else:
        ob.rotation_euler = (Vector(cible) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = ob


def mix(a, b, t=0.5):
    return tuple(a[i] * (1 - t) + b[i] * t for i in range(3))


# ---------------------------------------------------------------------------
# Rendu 1 : carte du continent (vue de dessus)
# ---------------------------------------------------------------------------
def rendu_continent(out):
    nouvelle_scene(out, 1600, 1600, 48)
    herbe = (0.74, 0.92, 0.60)  # vert tendre
    mats = [make_mat("region_" + r[0], mix(herbe, r[3], 0.25)) for r in REGIONS]
    I_MER = len(mats)
    mats += [
        make_mat("mer", (0.30, 0.82, 0.80)),  # eau turquoise
        make_mat("massif", (0.36, 0.56, 0.44)),
        make_mat("route", (0.92, 0.84, 0.64)),
        make_mat("fleuve", (0.35, 0.80, 0.90)),
        make_mat("ville", (0.90, 0.30, 0.25)),
        make_mat("roche", (0.86, 0.54, 0.38)),  # roches chaudes
        make_mat("neige", (0.98, 0.99, 1.0)),
    ]
    I_MASSIF, I_ROUTE, I_FLEUVE, I_VILLE, I_ROCHE, I_NEIGE = (I_MER + 1, I_MER + 2, I_MER + 3,
                                                             I_MER + 4, I_MER + 5, I_MER + 6)
    mb = MeshBuilder()

    G = 400
    n = int(2 * CONT_RADIUS / G)
    vid = {}

    def V(i, j):
        if (i, j) not in vid:
            vid[(i, j)] = mb.vert(*bpos(-CONT_RADIUS + i * G, -CONT_RADIUS + j * G, 0.0))
        return vid[(i, j)]

    for i in range(n):
        for j in range(n):
            cx = -CONT_RADIUS + (i + 0.5) * G
            cz = -CONT_RADIUS + (j + 0.5) * G
            if cx * cx + cz * cz >= CONT_RADIUS ** 2:
                continue
            k = min(range(len(REGIONS)),
                    key=lambda r: (cx - REGIONS[r][1]) ** 2 + (cz - REGIONS[r][2]) ** 2)
            mb.face((V(i, j), V(i + 1, j), V(i + 1, j + 1), V(i, j + 1)), k)

    mer = [mb.vert(*bpos(x, z, -0.1)) for x, z in ((-90000, -90000), (90000, -90000),
                                                   (90000, 90000), (-90000, 90000))]
    mb.face(tuple(mer), I_MER)

    for pts in ROADS:
        ribbon(mb, [(x, z, 0.30) for x, z in pts], 650, I_ROUTE)
    ribbon(mb, [(x, z, 0.25) for x, z in RIVER], 900, I_FLEUVE)

    disc(mb, MASSIF["x"], MASSIF["z"], MASSIF["radius"], 0.20, 72, I_MASSIF)
    for p in PEAKS_CONT:
        bx, by = p["x"] * S, -p["z"] * S
        r = p["radius"] * S
        apex = 0.20 + p["height"] * S * 0.6
        cone(mb, bx, by, 0.20, r, apex, 12, I_ROCHE)
        cone(mb, bx, by, 0.20 + 0.7 * (apex - 0.20), 0.3 * r, apex, 12, I_NEIGE)

    for x, z, rad, _kind in CITIES:
        bx, by = x * S, -z * S
        hs = max(1.5, rad * S * 0.6)
        boite(mb, bx - hs, bx + hs, by - hs, by + hs, 0.20, 0.90, I_VILLE)

    mb.build("carte_continent", mats)
    ajouter_soleil((40, 0, 30), 1.8, (1.0, 0.96, 0.88))
    ajouter_camera((0, 0, 60), ortho=1300, clip=500)
    bpy.ops.render.render(write_still=True)


# ---------------------------------------------------------------------------
# Rendu 2 : vue 3D du massif
# ---------------------------------------------------------------------------
ALT_BINS = [200, 400, 650, 800]  # vert, olive, roche, roche claire, neige


def rendu_montagnes(paths, peaks, villages, out):
    nouvelle_scene(out, 1600, 1000, 96)
    cx, cz, R = MASSIF["x"], MASSIF["z"], MASSIF["radius"]
    base = MASSIF["baseHeight"]
    dense_by_path = [dense_polyline(p["pts"]) for p in paths]
    dense = [q for d in dense_by_path for q in d]
    kd = kdtree.KDTree(len(dense))
    for k, (x, z, _y) in enumerate(dense):
        kd.insert((x, z, 0.0), k)
    kd.balance()

    def hauteur(x, z):
        h = float(base)
        for pk in peaks:
            t = math.hypot(x - pk["x"], z - pk["z"]) / pk["radius"]
            if t < 1:
                h = max(h, base + (pk["height"] - base) * math.sqrt(1 - t * t))
        _, k, dist = kd.find((x, z, 0.0))
        w = clamp(1 - (dist - 30) / 150, 0, 1)
        h = h * (1 - w) + dense[k][2] * w
        for v in villages:
            wv = clamp(1 - (math.hypot(x - v["x"], z - v["z"]) - 100) / 150, 0, 1)
            h = h * (1 - wv) + v["y"] * wv
        dc = math.hypot(x - CRUXMONT[0], z - CRUXMONT[1])
        wc = clamp(1 - (dc - CRUXMONT[2]) / 150, 0, 1)
        h = h * (1 - wc) + CRUXMONT_Y * wc
        return h

    X0, X1, Z0, Z1 = -22800, -9500, 16500, 25500
    NX, NZ = 200, 200
    dx = (X1 - X0) / NX
    dz = (Z1 - Z0) / NZ
    H = [[hauteur(X0 + i * dx, Z0 + j * dz) for j in range(NZ + 1)] for i in range(NX + 1)]

    def inside(i, j):
        x = X0 + (i + 0.5) * dx
        z = Z0 + (j + 0.5) * dz
        if math.hypot(x - cx, z - cz) < R:
            return True
        return kd.find((x, z, 0.0))[2] < 300

    mats = [
        make_mat("vert", (0.55, 0.78, 0.45)),
        make_mat("olive", (0.66, 0.74, 0.42)),
        make_mat("roche", (0.80, 0.62, 0.48)),
        make_mat("roche_claire", (0.88, 0.76, 0.64)),
        make_mat("neige", (0.97, 0.98, 1.0)),
        make_mat("chemin", (0.94, 0.84, 0.62)),
        make_mat("maison", (0.98, 0.93, 0.84)),
        make_mat("toit", (0.84, 0.30, 0.25)),
        make_mat("herbe", (0.62, 0.84, 0.50)),
    ]
    I_ROCHE, I_CHEMIN, I_MAISON, I_TOIT, I_HERBE = 2, 5, 6, 7, 8

    mb = MeshBuilder()
    vid, bot, edges, quads = {}, {}, {}, []

    def V(i, j):
        if (i, j) not in vid:
            vid[(i, j)] = mb.vert(*bpos(X0 + i * dx, Z0 + j * dz, H[i][j] * S * 2))
        return vid[(i, j)]

    def B(i, j):
        if (i, j) not in bot:
            bot[(i, j)] = mb.vert(*bpos(X0 + i * dx, Z0 + j * dz, 0.0))
        return bot[(i, j)]

    for i in range(NX):
        for j in range(NZ):
            if not inside(i, j):
                continue
            corners = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
            avg = sum(H[a][b] for a, b in corners) / 4
            mi = bisect.bisect_right(ALT_BINS, avg)
            quads.append((corners, mi))
            for a, b in zip(corners, corners[1:] + corners[:1]):
                edges.setdefault(tuple(sorted((a, b))), []).append((a, b))
    for corners, mi in quads:
        mb.face(tuple(V(*c) for c in corners), mi)
    # jupes : bords du relief descendent jusqu'au sol
    for lst in edges.values():
        if len(lst) == 1:
            a, b = lst[0]
            mb.face((V(*a), V(*b), B(*b), B(*a)), I_ROCHE)

    # sol de fond
    sol = [mb.vert(*bpos(x, z, -0.02)) for x, z in ((-28800, 10500), (-6000, 10500),
                                                    (-6000, 31500), (-28800, 31500))]
    mb.face(tuple(sol), I_HERBE)

    # chemins en ruban beige, au-dessus du terrain
    for d in dense_by_path:
        ribbon(mb, [(x, z, y * S * 2 + 0.25) for x, z, y in d], 90, I_CHEMIN)

    # villages : 3 maisons a toit rouge sur la place plate
    for v in villages:
        bx, by = v["x"] * S, -v["z"] * S
        zb = v["y"] * S * 2
        for ox, oy in ((0.0, 0.0), (-0.9, 0.6), (0.8, -0.6)):
            x0, x1 = bx + ox - 0.35, bx + ox + 0.35
            y0, y1 = by + oy - 0.35, by + oy + 0.35
            boite(mb, x0, x1, y0, y1, zb, zb + 0.8, I_MAISON)
            toit(mb, x0, x1, y0, y1, zb + 0.8, zb + 1.4, I_TOIT)

    mb.build("relief_massif", mats)

    ajouter_soleil((50, 0, -40), 1.6, (1.0, 0.90, 0.72))
    tx, ty, tz = cx * S, -cz * S, 0.8
    direction = Vector((-0.55, -0.85, 0.0)).normalized()
    el = math.radians(28)
    D = 165.0
    loc = (tx + direction.x * D * math.cos(el), ty + direction.y * D * math.cos(el), tz + D * math.sin(el))
    ajouter_camera(loc, cible=(tx, ty, tz), lens=40.0, clip=3000.0)
    bpy.ops.render.render(write_still=True)


CRUXMONT_Y = 70
PEAKS_CONT = []


def main():
    global PEAKS_CONT
    paths, peaks, villages = generer_relief()
    verifier(paths, peaks, villages)
    ecrire_lua(paths, peaks, villages)
    PEAKS_CONT = peaks
    total = sum(horiz(a, b) for p in paths for a, b in zip(p["pts"], p["pts"][1:]))
    print("[world_map] sommets=%d chemins=%.0f studs villages=%d" % (len(peaks), total, len(villages)))
    os.makedirs(PREVIEW_DIR, exist_ok=True)
    rendu_continent(os.path.join(PREVIEW_DIR, "carte_continent.png"))
    rendu_montagnes(paths, peaks, villages, os.path.join(PREVIEW_DIR, "carte_montagnes.png"))
    print("[world_map] rendus termines")


main()
