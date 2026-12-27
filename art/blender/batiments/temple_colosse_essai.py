"""Banc d'essai : rend une ou plusieurs pièces de kit. -- modules piece1,piece2 [recul] [hauteur caméra] [fichier]"""
import importlib
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from temple_colosse_base import *  # noqa: E402,F401,F403
a = sys.argv[sys.argv.index("--") + 1:]
for m in a[0].split(","):
    importlib.import_module("temple_colosse_" + m)
noms = a[1].split(",")
recul, haut = float(a[2]) if len(a) > 2 else 90, float(a[3]) if len(a) > 3 else 14
for n in list(bat.kits):
    if n not in noms:
        del bat.kits[n]
    else:
        bat.kits[n].fermer()
x, y0, y1 = 0, 1e9, -1e9
for n in noms:
    V = np.array([v.co for bm, _ in bat.kits[n].groups.values() for v in bm.verts])
    P(n, x - V[:, 0].min(), 0)
    print(n, {c: sum(len(f.verts) - 2 for f in bm.faces) for c, (bm, _) in bat.kits[n].groups.items()}, np.round(V.min(0), 1), np.round(V.max(0), 1))
    x += V[:, 0].max() - V[:, 0].min() + 5
bat.construire()
terrain()
comme_roblox()
bat.apercu = SCRATCH
cx = x / 2 + float(os.environ.get("DX", 0))
cz = float(os.environ.get("CZ", haut + 8))
joueur((cx + float(os.environ.get("JX", 0)), float(os.environ.get("JY", -recul * .22)), 0))
for d in (-x / 3, x / 3):
    q = bpy.data.lights.new("l", "POINT")
    q.energy, q.color, q.shadow_soft_size = 2500 * (recul / 10) ** 2, (1, .86, .66), 3
    o = bpy.data.objects.new("l", q)
    o.location = (cx + d, -recul * .6, haut + 25)
    bpy.context.scene.collection.objects.link(o)
bat.rendre(a[4] if len(a) > 4 else "essai.png", (cx, -recul, haut), (cx, 0, cz), float(os.environ.get("F", 24)), (1200, 675), 8, soleil=2, ambiance=.45)
