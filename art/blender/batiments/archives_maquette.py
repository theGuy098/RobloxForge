"""Maquette en volumes gris des Archives Ensablées : silhouette dehors, volumes dessous. sh tools/blender/file4.sh <ce fichier>"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
from mathutils import Matrix, Vector, noise
import commun, common, archives_plan as P

common.reset()
S = bpy.context.scene
def mat(n, c): return common.material(n, c)
def obj(n, bm, m):
    me = bpy.data.meshes.new(n); bm.to_mesh(me); bm.free(); me.materials.append(m)
    o = bpy.data.objects.new(n, me); S.collection.objects.link(o); return o
gris, bleu, cuivre, sable = mat("g", (190, 180, 165)), mat("b", (96, 130, 150)), mat("c", (170, 120, 80)), mat("s", (222, 196, 150))
def tour(prof, m, M=Matrix(), n=48):
    bm = bmesh.new(); an = [[bm.verts.new(M @ Vector((r * math.cos(6.2832 * i / n), r * math.sin(6.2832 * i / n), z))) for i in range(n)] for r, z in prof]
    for a, b in zip(an, an[1:]):
        for i in range(n): bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
    return obj("t", bm, m)
def dome(x, y, R, h, z=0, m=bleu, incl=0):
    tour([(R, -20), (R * 1.03, 6), (R * 1.05, h * .25), (R * .93, h * .55), (R * .6, h * .85), (R * .18, h), (R * .06, h * 1.12), (.1, h * 1.3)], m, Matrix.Translation((x, y, z)) @ Matrix.Rotation(incl, 4, "X"))
def dune(x, y):
    d = math.hypot(x, y * 0.9)
    v = 46 * noise.noise(Vector((x / 620, y / 420, 3))) + 20 * noise.noise(Vector((x / 210, y / 150, 7)))
    return v * min(1, max(0.12, (d - 250) / 900)) + 22 * math.exp(-((d - 330) / 90) ** 2)
sous = "dessous" in sys.argv
if not sous:
    bm = bmesh.new(); n = 160; L = 3400
    g = [[bm.verts.new((-L + 2 * L * i / n, -L + 2 * L * j / n, dune(-L + 2 * L * i / n, -L + 2 * L * j / n) if not (abs(-L + 2 * L * i / n) < 150 and -L + 2 * L * j / n < -1090) else -4)) for i in range(n + 1)] for j in range(n + 1)]
    for j in range(n):
        for i in range(n): bm.faces.new((g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]))
    obj("sol", bm, sable)
for s in P.SALLES:
    if s == "puits" and not sous: continue
    x0, y0, x1, y1 = P.rect(s); bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1, matrix=Matrix.Translation(((x0 + x1) / 2, (y0 + y1) / 2, P.sol(s) + P.haut(s) / 2)) @ Matrix.Diagonal((x1 - x0 - 8, y1 - y0 - 8, P.haut(s), 1)))
    c = P.USAGES[P.SALLES[s][3]][1]
    if sous or P.SALLES[s][1] == 0: obj(s, bm, mat(s, tuple(int(v * .7 + 60) for v in c)) if sous else gris)
dome(0, 0, 285, 235)
for s, R in (("vestibule", 165), ("caravanserail", 110), ("tablettes", 100), ("nid", 150), ("fosse", 120), ("ombres", 70), ("escalier_o", 60), ("escalier_e", 60), ("monte_charge", 50), ("magasins", 60), ("fours", 60)):
    x, y = P.centre(s); dome(x, y, R, R * .85, -R * .18, incl=.0)
# anneau des heures
A = Matrix.Translation((0, 0, 60)) @ Matrix.Rotation(math.radians(24), 4, "Y") @ Matrix.Rotation(math.radians(12), 4, "X")
bm = bmesh.new(); n = 96
for i in range(n):
    if i in range(8, 15): continue
    q = [[bm.verts.new(A @ Vector((r * math.cos(6.2832 * k / n), r * math.sin(6.2832 * k / n), z))) for r, z in ((470, -14), (530, -14), (530, 14), (470, 14))] for k in (i, i + 1)]
    for a in range(4): bm.faces.new((q[0][a], q[0][(a + 1) % 4], q[1][(a + 1) % 4], q[1][a]))
obj("anneau", bm, cuivre)
for i in range(12):
    a = math.radians(30 * i + 15); h = (150, 260, 190)[i % 3]; x, y = 900 * math.cos(a), 900 * math.sin(a)
    M = Matrix.Translation((x, y, -10)) @ Matrix.Rotation(.1 * math.sin(i * 7), 4, "X")
    tour([(20, 0), (15, h * .8), (22, h * .84), (0.1, h)], gris, M, 6)
tour([(34, 0), (16, 620), (26, 640), (.1, 720)], cuivre, Matrix.Translation((0, 330, 0)) @ Matrix.Rotation(math.radians(20), 4, "X"), 8)
sun = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN")); sun.data.energy = 3.2; sun.rotation_euler = (math.radians(55), 0, math.radians(-40)); S.collection.objects.link(sun)
w = bpy.data.worlds.new("w"); w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.6, .72, .9, 1); w.node_tree.nodes["Background"].inputs[1].default_value = .7; S.world = w
S.render.engine = "CYCLES"; S.cycles.samples = 12; S.cycles.use_denoising = True; S.render.threads_mode = "FIXED"; S.render.threads = 1; S.view_settings.view_transform = "Standard"
S.render.resolution_x, S.render.resolution_y = 960, 540
D = os.path.join(commun.RACINE, "art/preview/batiments/archives_ensablees")
def vue(nom, cam, cib, f):
    c = bpy.data.objects.new("c", bpy.data.cameras.new("c")); c.data.lens = f; c.data.clip_end = 20000; c.location = cam
    c.rotation_euler = (Vector(cib) - Vector(cam)).to_track_quat("-Z", "Y").to_euler(); S.collection.objects.link(c); S.camera = c
    S.render.filepath = os.path.join(D, nom); bpy.ops.render.render(write_still=True)
if sous: vue("maquette_volumes.png", (-1900, -2300, 900), (0, 0, -260), 32)
else:
    vue("maquette_exterieur.png", (-1100, -2350, 620), (0, -200, 60), 30)
    vue("maquette_entree.png", (0, -1900, 14), (0, -900, 130), 26)
