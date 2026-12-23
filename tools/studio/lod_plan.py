#!/usr/bin/env python3
"""Prépare l'envoi des versions allégées (LOD1) des modèles de décor, SANS rien envoyer.

Entrées : art/export/carte/inventaire.json (triangles, fichiers LOD1), tools/studio/lod_usage.json (exemplaires
posés dans World, relevé par tools/studio/lod_usage.luau), tools/monde_gen/00_lib_decor.luau (comptes récents).
Sortie : art/export/carte_lods/plan.json, lisible par le pilote : par modèle utilisé, exemplaires, triangles
pleins et LOD1, taille du fichier LOD1 ; économie si tous les exemplaires passent en LOD1 ; lots de moins de 14 Mo
(taille cible de bundle_domaines.py) ; commande de fabrication des lots.
Usage : python tools/studio/lod_plan.py [--copier]   (--copier range les GLB LOD1 dans art/export/carte_lods/<domaine>/)
"""
import json
import re
import shutil
import sys
from pathlib import Path

RACINE = Path(__file__).resolve().parent.parent.parent
LOT_MAX_OCTETS = 14 * 1024 * 1024  # taille cible d'un lot, comme art/blender/carte/bundle_domaines.py

inventaire = {m["nom"]: m for m in json.loads((RACINE / "art/export/carte/inventaire.json").read_text(encoding="utf-8"))["modeles"]}
usage = json.loads((RACINE / "tools/studio/lod_usage.json").read_text(encoding="utf-8"))
lib = (RACINE / "tools/monde_gen/00_lib_decor.luau").read_text(encoding="utf-8")
recents = {n: int(v) for n, v in re.findall(r"(\w+)=(\d+)", lib[lib.index("Lib.TRIS = {"):lib.index("} :: { [string]: number }")])}

lignes, sans_lod = [], []
for nom, n in sorted(usage.items()):
    m = inventaire.get(nom)
    if m is None or not m.get("lod_existe"):
        sans_lod.append({"nom": nom, "exemplaires": n})
        continue
    plein = recents.get(nom, m["triangles"]["total"])
    lod = m["triangles_lod1"]["total"]
    fichier = RACINE / m["chemin_lod"]
    lignes.append({
        "nom": nom, "domaine": m["domaine"], "exemplaires": n, "triangles": plein, "triangles_lod1": lod,
        "economie_totale": (plein - lod) * n, "fichier": m["chemin_lod"], "octets": fichier.stat().st_size,
    })

lignes.sort(key=lambda x: -x["economie_totale"])
total_plein = sum(x["triangles"] * x["exemplaires"] for x in lignes)
total_lod = sum(x["triangles_lod1"] * x["exemplaires"] for x in lignes)

# Lots : on remplit dans l'ordre de l'économie décroissante, par domaine (un lot = un seul domaine).
lots, courant = [], {}
for x in lignes:
    dom = x["domaine"]
    lot = courant.get(dom)
    if lot is None or lot["octets"] + x["octets"] > LOT_MAX_OCTETS:
        lot = {"domaine": dom, "octets": 0, "modeles": []}
        courant[dom] = lot
        lots.append(lot)
    lot["octets"] += x["octets"]
    lot["modeles"].append(x["nom"])

plan = {
    "resume": {
        "modeles_avec_lod": len(lignes), "modeles_sans_lod": len(sans_lod),
        "triangles_poses_pleins": total_plein, "triangles_poses_si_tout_en_lod1": total_lod,
        "economie_pour_cent": round(100 * (total_plein - total_lod) / total_plein, 1),
        "octets_a_envoyer": sum(x["octets"] for x in lignes), "lots": len(lots),
    },
    "sans_lod": sans_lod,
    "lots": lots,
    "modeles": lignes,
    "fabrication": "bash tools/blender_run.sh art/blender/carte/bundle_domaines.py -- <domaine> avec la variante LOD (voir rapport technique)",
}
sortie = RACINE / "art/export/carte_lods"
sortie.mkdir(parents=True, exist_ok=True)
(sortie / "plan.json").write_text(json.dumps(plan, ensure_ascii=False, indent=1), encoding="utf-8")
if "--copier" in sys.argv:
    for x in lignes:
        dest = sortie / x["domaine"]
        dest.mkdir(exist_ok=True)
        shutil.copy2(RACINE / x["fichier"], dest / Path(x["fichier"]).name)
print(json.dumps(plan["resume"], ensure_ascii=False))
