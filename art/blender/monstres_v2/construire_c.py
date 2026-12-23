"""Construit les monstres de l'agent bestiaire_c : même fabrication, même GLB et même JSON que construire.py, espèces lues dans
especes_c.py (le fichier partagé especes.py n'est pas touché), toutes régions.
  bash tools/verrou_blender.sh bash tools/blender_run.sh art/blender/monstres_v2/construire_c.py -- --vue tamanoir_des_marees
  bash tools/verrou_blender.sh bash tools/blender_run.sh art/blender/monstres_v2/construire_c.py -- --lot lot_c_01
--vue : trois angles (3/4, face, profil) dans art/preview/monstres_v2/c/<id>.png, sans GLB."""
import math
import os
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, ICI)
sys.path.insert(0, os.path.dirname(ICI))
import bestiaire_lu  # noqa: E402
import bpy  # noqa: E402
import especes  # noqa: E402
import especes_c  # noqa: E402

especes.SOUS_FAMILLE.update(especes_c.SOUS_FAMILLE)
especes.BUILDERS.update(especes_c.BUILDERS)
especes.LOTS.update(especes_c.LOTS)

source = open(os.path.join(ICI, "construire.py"), encoding="utf-8").read().rstrip()
assert source.endswith("\nmain()")
espace = {"__file__": os.path.join(ICI, "construire.py"), "__name__": "construire"}
exec(compile(source[:-len("main()")], "construire.py", "exec"), espace)


def charger_especes():
    return {s["id"]: s for z in bestiaire_lu.lire_zones() for s in bestiaire_lu.especes_region(z["region"])}


espace["charger_especes"] = charger_especes


def vue(ids):
    import json
    planche = espace["planche"]
    sq = json.load(open(espace["SQUELETTES"], encoding="utf-8"))
    tout = charger_especes()
    dossier = os.path.join(espace["PREVIEW"], "c")
    os.makedirs(dossier, exist_ok=True)
    for ident in ids:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        racine, e = espace["fabriquer"](tout[ident], sq)
        print(f"[{ident}] h={e['hauteur']} l={e['largeur']} tris={e['triangles']} pièces={e['pieces']} {e['avertissements']}")
        sc = bpy.context.scene
        L, x = e["largeur"], 0.0
        for k, deg in enumerate((38, 0, 90)):
            if k:
                r = racine.copy()
                sc.collection.objects.link(r)
                for c in racine.children:
                    d = c.copy()
                    sc.collection.objects.link(d)
                    d.parent = r
            else:
                r = racine
            r.rotation_euler = (0, 0, math.radians(deg))
            r.location = (x, 0, 0)
            r["x"] = x
            x += L * (0.78, 0.8, 1.0)[k]
        planche._monde((0.60, 0.68, 0.80))
        planche._sol(400, (112, 118, 134))
        sun = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
        sun.data.energy = 3.4
        sun.data.angle = math.radians(12)
        sun.rotation_euler = (math.radians(48), math.radians(8), math.radians(-35))
        sc.collection.objects.link(sun)
        larg = x
        h = max(e["hauteur"] * 1.42, larg / 3.4)
        sc.render.resolution_x = 1500
        sc.render.resolution_y = min(760, int(1500 * h / larg))
        planche._camera((larg / 2 - L * 0.48, 0, e["hauteur"] * 0.48), max(larg, e["hauteur"] * 1.3 * sc.render.resolution_x / sc.render.resolution_y), 13)
        sc.render.engine, sc.cycles.device, sc.cycles.samples = "CYCLES", "CPU", 24
        sc.cycles.use_denoising, sc.cycles.max_bounces = False, 3
        sc.view_settings.view_transform = "Standard"
        sc.render.filepath = os.path.join(dossier, ident + ".png")
        bpy.ops.render.render(write_still=True)


args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
if "--vue" in args:
    vue(args[args.index("--vue") + 1].split(","))
else:
    espace["main"]()
