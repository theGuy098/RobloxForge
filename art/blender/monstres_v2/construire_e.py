"""Construit les monstres de l'agent bestiaire_e (chaîne de refonte) : GLB + manifeste du lot, vues de critique, planches.

Usage (via le verrou Blender, jamais blender.exe) :
  bash tools/verrou_blender.sh bash tools/blender_run.sh art/blender/monstres_v2/construire_e.py -- --ids harpie_de_sable --critique
  bash tools/verrou_blender.sh bash tools/blender_run.sh art/blender/monstres_v2/construire_e.py -- --lot lot_e_01
Options : --critique (4 vues du modèle dans art/preview/monstres_v2/critique_e/<id>.png, sans GLB), --sans-glb, --sans-planche.
Sorties du lot : art/export/monstres_v2/<lot>.glb + .json ; art/preview/monstres_v2/<lot>_couleur|silhouettes|profils.png, gp/<id>.png.
"""
import importlib
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))

import bpy  # noqa: E402

import bestiaire_lu  # noqa: E402
import especes_e  # noqa: E402
import noyau  # noqa: E402
import planche  # noqa: E402
from sculpture_b import Sculpture  # noqa: E402  (outils de bestiaire_b, utilisés sans modification)

RACINE = bestiaire_lu.RACINE
EXPORT = os.path.join(RACINE, "art", "export", "monstres_v2")
PREVIEW = os.path.join(RACINE, "art", "preview", "monstres_v2")
SQUELETTES = os.path.join(RACINE, "tools", "monstres", "squelettes.json")
LIMITE_TRIS, LIMITE_TRIS_BOSS, LIMITE_PIECES = 3000, 5000, 30   # brief de la chaîne


def arguments():
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    opt = {"lot": None, "ids": None, "nom": None, "planche": True, "glb": True, "critique": False}
    i = 0
    while i < len(a):
        if a[i] in ("--lot", "--ids", "--nom"):
            opt[a[i][2:]] = a[i + 1]
            i += 1
        elif a[i] == "--critique":
            opt["critique"], opt["glb"], opt["planche"] = True, False, False
        elif a[i] == "--sans-planche":
            opt["planche"] = False
        elif a[i] == "--sans-glb":
            opt["glb"] = False
        i += 1
    if opt["ids"]:
        opt["ids"] = opt["ids"].split(",")
    return opt


def charger_especes():
    tout = {}
    for z in bestiaire_lu.lire_zones():
        for genre, boss in (("species", False), ("bosses", True)):
            for s in z.get(genre) or []:
                if isinstance(s, dict) and s.get("id"):
                    tout[s["id"]] = dict(s, boss=boss, region=z["region"])
    return tout


def fabriquer(spec, squelettes):
    ident = spec["id"]
    famille, morpho = especes_e.SOUS_FAMILLE[ident]
    mod, fn = especes_e.BUILDERS[ident]
    limite = LIMITE_TRIS_BOSS if spec["boss"] else LIMITE_TRIS
    for finesse in (1.0, 0.9, 0.8, 0.7, 0.6):
        if ident in especes_e.SCULPT:                    # nouvelle méthode : loft facetté peint par face (sculpture_b)
            m = Sculpture(ident, morpho, spec["size"], boss=spec["boss"])
            getattr(importlib.import_module(mod), fn)(m)
        else:
            m = noyau.Modele(ident, morpho, spec["size"], boss=spec["boss"], finesse=finesse)
            getattr(importlib.import_module(mod), fn)(m, spec["region"])
        if m.compter_tris() <= limite or finesse == 0.6 or ident in especes_e.SCULPT:
            break
        print(f"  finesse {finesse}: {m.compter_tris()} triangles > {limite}")
        for bm in m.groupes.values():
            bm.free()
    k = m.normaliser()
    manque = [j for j, _ in squelettes[morpho] if j not in m.pivots]
    assert not manque, f"{ident}: pivots manquants {manque}"
    racine, pieces = m.construire_objets()
    tris = sum(p["tris"] for p in pieces.values())
    mn_z = min(p["centre"][2] - p["taille"][2] / 2 for p in pieces.values())
    mx_z = max(p["centre"][2] + p["taille"][2] / 2 for p in pieces.values())
    largeur = max(max(abs(p["centre"][0]) + p["taille"][0] / 2 for p in pieces.values()),
                  max(abs(p["centre"][1]) + p["taille"][1] / 2 for p in pieces.values())) * 2
    parties = {}
    for nom, p in pieces.items():
        parties.setdefault(p["articulation"], {})[p["role"]] = p["centre"]
    avert = []
    if len(pieces) > LIMITE_PIECES:
        avert.append(f"{len(pieces)} pièces (> {LIMITE_PIECES})")
    if tris > limite:
        avert.append(f"{tris} triangles (> {limite})")
    if tris < 1500:
        avert.append(f"{tris} triangles (< 1500)")
    entree = {
        "id": ident, "nom": spec["name"], "region": spec["region"], "boss": spec["boss"],
        "sous_famille": famille, "morphotype": morpho, "taille_bestiaire": spec["size"],
        "hauteur": round(mx_z - mn_z, 3), "bas": round(mn_z, 4), "largeur": round(largeur, 3),
        "echelle_appliquee": round(k, 4), "finesse": m.finesse, "triangles": tris, "pieces": len(pieces),
        "pivots": {n: [round(x, 4) for x in v] for n, v in sorted(m.pivots.items())},
        "roles": m.roles, "parties": parties, "maillages": pieces, "avertissements": avert,
    }
    return racine, entree


def vue(racine, chemin, rot_deg, centre, echelle, res, elev=14):
    """Un rendu libre : modèle tourné de rot_deg autour de Z, caméra orthographique centrée sur `centre`."""
    scene = bpy.context.scene
    racine.rotation_euler = (0, 0, math.radians(rot_deg))
    racine.location = (0, 0, 0)
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.use_denoising = False
    scene.cycles.samples = 32
    scene.cycles.max_bounces = 3
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x, scene.render.resolution_y = res
    planche._monde((0.62, 0.74, 0.88))
    planche._sol(400, (112, 118, 142))
    sun = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
    sun.data.energy = 2.9
    sun.data.angle = math.radians(8)
    sun.rotation_euler = (math.radians(42), 0, math.radians(-38))
    scene.collection.objects.link(sun)
    planche._camera(centre, echelle, elev)
    scene.render.film_transparent = False
    scene.render.filepath = chemin
    bpy.ops.render.render(write_still=True)
    for o in list(scene.collection.objects):
        if o.type in ("CAMERA", "LIGHT") or o.name.startswith("sol"):
            bpy.data.objects.remove(o)
    racine.rotation_euler = (0, 0, 0)


def critique(racine, e, autres):
    """4 vues : 3/4 avant, profil, 3/4 arrière, visage de près. Assemblées par assembler_critique.py (Pillow, hors Blender)."""
    dossier = os.path.join(PREVIEW, "critique_e", "_vues")
    os.makedirs(dossier, exist_ok=True)
    for o in autres:
        for c in o.children:
            c.hide_render = True
    L, H = e["largeur"], e["hauteur"]
    ech = max(L * 1.1, H * 1.45 / 0.75)
    res = (640, 480)
    centre = (0, 0, H * 0.52)
    for nom, rot in (("a", 40), ("b", 90), ("c", 215)):
        vue(racine, os.path.join(dossier, f"{e['id']}_{nom}.png"), rot, centre, ech, res)
    tete = e["pivots"].get("Tete") or e["pivots"].get("Cou") or (0, 0, H * 0.8)
    volant = e["morphotype"] == "Volant"
    haut_tete = tete[2] + (H * 0.12 if volant else 0.0)
    vue(racine, os.path.join(dossier, f"{e['id']}_d.png"), 12, (0, tete[1] - (0 if volant else H * 0.2), haut_tete), H * (0.62 if volant else 0.95), res, elev=8)
    for o in autres:
        for c in o.children:
            c.hide_render = False


def main():
    opt = arguments()
    ids = opt["ids"] or especes_e.LOTS[opt["lot"]]
    nom = opt["nom"] or opt["lot"] or "essai_e"
    bpy.ops.wm.read_factory_settings(use_empty=True)
    squelettes = json.load(open(SQUELETTES, encoding="utf-8"))
    tout = charger_especes()
    racines, entrees = [], []
    for ident in ids:
        racine, e = fabriquer(tout[ident], squelettes)
        racines.append(racine)
        entrees.append(e)
        print(f"[{ident}] {e['sous_famille']}/{e['morphotype']} h={e['hauteur']} (bestiaire {e['taille_bestiaire']}) l={e['largeur']} "
              f"tris={e['triangles']} pièces={e['pieces']} finesse={e['finesse']} {e['avertissements']}")
    os.makedirs(EXPORT, exist_ok=True)
    os.makedirs(PREVIEW, exist_ok=True)
    if opt["critique"]:
        for r, e in zip(racines, entrees):
            critique(r, e, [x for x in racines if x is not r])
    if opt["glb"]:
        bpy.ops.object.select_all(action="DESELECT")
        for r in racines:
            r.select_set(True)
            for c in r.children:
                c.select_set(True)
        chemin = os.path.join(EXPORT, nom + ".glb")
        bpy.ops.export_scene.gltf(filepath=chemin, export_format="GLB", use_selection=True, export_apply=True)
        taille = os.path.getsize(chemin)
        with open(os.path.join(EXPORT, nom + ".json"), "w", encoding="utf-8") as f:
            json.dump({"lot": nom, "glb": nom + ".glb", "octets": taille, "especes": entrees}, f, ensure_ascii=False, indent=1)
        print("GLB", chemin, taille, "octets")
    if opt["planche"]:
        os.makedirs(os.path.join(PREVIEW, "gp"), exist_ok=True)
        for r, e in zip(racines, entrees):
            autres = [x for x in racines if x is not r]
            planche.gros_plan(r, e["largeur"], e["hauteur"], os.path.join(PREVIEW, "gp", e["id"] + ".png"), autres)
        lignes = [(r, e["largeur"], e["hauteur"], e["id"]) for r, e in zip(racines, entrees)]
        planche.planche(lignes, os.path.join(PREVIEW, nom + "_couleur.png"), "couleur")
        planche.planche(lignes, os.path.join(PREVIEW, nom + "_silhouettes.png"), "silhouette", rot_deg=40)
        planche.planche(lignes, os.path.join(PREVIEW, nom + "_profils.png"), "silhouette", rot_deg=90)
        print("PLANCHES", nom)


main()
