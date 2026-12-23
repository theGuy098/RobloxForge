"""Construit un lot de monstres v2 : GLB, manifeste JSON, planches de contrôle.

Usage (jamais blender.exe directement) :
  bash tools/blender_run.sh art/blender/monstres_v2/construire.py -- --lot lot_01 [--sans-planche] [--sans-glb]
  bash tools/blender_run.sh art/blender/monstres_v2/construire.py -- --ids rat_des_cales,heron_de_sel --nom essai
Sorties : art/export/monstres_v2/<lot>.glb + <lot>.json ; art/preview/monstres_v2/<lot>_couleur.png, <lot>_silhouettes.png.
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
import especes  # noqa: E402
import noyau  # noqa: E402
import planche  # noqa: E402

RACINE = bestiaire_lu.RACINE
EXPORT = os.path.join(RACINE, "art", "export", "monstres_v2")
PREVIEW = os.path.join(RACINE, "art", "preview", "monstres_v2")
SQUELETTES = os.path.join(RACINE, "tools", "monstres", "squelettes.json")


def arguments():
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    opt = {"lot": None, "ids": None, "nom": None, "planche": True, "glb": True, "gros_plans": True, "face_seule": False}
    i = 0
    while i < len(a):
        if a[i] == "--lot":
            opt["lot"] = a[i + 1]
            i += 1
        elif a[i] == "--ids":
            opt["ids"] = a[i + 1].split(",")
            i += 1
        elif a[i] == "--nom":
            opt["nom"] = a[i + 1]
            i += 1
        elif a[i] == "--sans-planche":
            opt["planche"] = False
        elif a[i] == "--face-seule":
            opt["face_seule"] = True
            opt["planche"] = False
            opt["glb"] = False
        elif a[i] == "--sans-gp":
            opt["gros_plans"] = False
        elif a[i] == "--sans-glb":
            opt["glb"] = False
        i += 1
    return opt


def charger_especes():
    tout = {}
    for zone in bestiaire_lu.lire_zones():              # toutes les régions du bestiaire (refonte à la chaîne : 297 espèces)
        for s in bestiaire_lu.especes_region(zone["region"]):
            tout[s["id"]] = s
    return tout


def fabriquer(spec, squelettes):
    ident = spec["id"]
    famille, morpho = especes.SOUS_FAMILLE[ident]
    mod, fn = especes.BUILDERS[ident]
    premiers = ident in especes.LOTS["lot_01"] or ident in especes.LOTS["lot_02"]
    limite = noyau.LIMITE_TRIS_BOSS if spec["boss"] else (noyau.LIMITE_TRIS if premiers else 3000)    # budget mobile des lots 3 et suivants
    for finesse in (1.0, 0.9, 0.8, 0.7, 0.6):        # budget : on réduit les segments tant que le modèle dépasse la limite
        m = noyau.Modele(ident, morpho, spec["size"], boss=spec["boss"], finesse=finesse)
        getattr(importlib.import_module(mod), fn)(m, spec["region"])
        if m.compter_tris() <= limite or finesse == 0.6:      # au plus bas de la finesse on garde le modèle : l'avertissement le signalera
            break
        for bm in m.groupes.values():
            bm.free()
    k = m.normaliser()
    # contrôle : toutes les articulations du squelette ont un pivot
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
    if len(pieces) > noyau.LIMITE_PIECES:
        avert.append(f"{len(pieces)} pièces (> {noyau.LIMITE_PIECES})")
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


def main():
    opt = arguments()
    ids = opt["ids"] or especes.LOTS[opt["lot"]]
    nom = opt["nom"] or opt["lot"] or "essai"
    bpy.ops.wm.read_factory_settings(use_empty=True)
    squelettes = json.load(open(SQUELETTES, encoding="utf-8"))
    tout = charger_especes()
    racines, entrees = [], []
    for ident in ids:
        racine, e = fabriquer(tout[ident], squelettes)
        racines.append(racine)
        entrees.append(e)
        print(f"[{ident}] {e['sous_famille']}/{e['morphotype']} h={e['hauteur']} (bestiaire {e['taille_bestiaire']}) l={e['largeur']} "
              f"tris={e['triangles']} pièces={e['pieces']} {e['avertissements']}")
    os.makedirs(EXPORT, exist_ok=True)
    os.makedirs(PREVIEW, exist_ok=True)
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
    if opt["gros_plans"]:
        os.makedirs(os.path.join(PREVIEW, "gp"), exist_ok=True)
        for r, e in zip(racines, entrees):
            autres = [x for x in racines if x is not r]
            if not opt["face_seule"]:
                planche.gros_plan(r, e["largeur"], e["hauteur"], os.path.join(PREVIEW, "gp", e["id"] + ".png"), autres)
            planche.gros_plan(r, e["largeur"], e["hauteur"], os.path.join(PREVIEW, "gp", e["id"] + "_face.png"), autres, rot_deg=0)
    if opt["planche"]:
        lignes = [(r, e["largeur"], e["hauteur"], e["id"]) for r, e in zip(racines, entrees)]
        planche.planche(lignes, os.path.join(PREVIEW, nom + "_couleur.png"), "couleur")
        planche.planche(lignes, os.path.join(PREVIEW, nom + "_silhouettes.png"), "silhouette", rot_deg=40)
        planche.planche(lignes, os.path.join(PREVIEW, nom + "_profils.png"), "silhouette", rot_deg=90)
        print("PLANCHES", nom)


main()
