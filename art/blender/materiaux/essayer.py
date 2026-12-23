"""Planche d'essai de formes : essayer.py -- <module> <sortie.png> [forme1,forme2] ; 3 variantes par forme, 160 px."""
import importlib
import os
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import base
import bpy

a = sys.argv[sys.argv.index("--") + 1:]
importlib.import_module(a[0])
noms = a[2].split(",") if len(a) > 2 else sorted(base.FORMES)
base.common.reset()
cam = base.studio(160, 8)
PALETTES = [[(176, 150, 112), (92, 66, 48), (226, 206, 168)], [(70, 120, 150), (30, 52, 76), (170, 220, 230)],
            [(150, 58, 48), (70, 28, 30), (240, 176, 90)]]
tmp, chemins = tempfile.mkdtemp(), []
for nom in noms:
    for v in range(3):
        objs = base.fabriquer(dict(id=f"essai_{nom}_{v}", forme=nom, couleurs=PALETTES[v],
                                   params=dict(variante=v + 1, long=(1, 0.75, 1.35)[v], epais=(1, 1.3, 0.8)[v],
                                               detail=(0.5, 0.2, 0.9)[v], lueur=v == 2)))
        tris = sum(len(ob.data.polygons) for ob, _ in objs)
        chemins.append(os.path.join(tmp, f"{len(chemins)}.png"))
        base.icone(objs, cam, chemins[-1])
        for ob, _ in objs:
            bpy.data.objects.remove(ob)
    print("FORME", nom, tris, "triangles")
base.planche(chemins, a[1], 9, 160, (0.16, 0.15, 0.17))
