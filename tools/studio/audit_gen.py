#!/usr/bin/env python3
"""Assemble tools/studio/audit_rendu.luau = table des triangles (art/export/carte/inventaire.json) + audit_corps.luau.

Usage : python tools/studio/audit_gen.py
Le résultat se lance en Edit avec execute_luau (lecture seule). Table : nom de modèle -> { triangles, triangles LOD1 }.
"""
import json
import re
import sys
from pathlib import Path

RACINE = Path(__file__).resolve().parent.parent.parent
inventaire = json.loads((RACINE / "art" / "export" / "carte" / "inventaire.json").read_text(encoding="utf-8"))
# Comptes des lots posés par l'agent carte (plus récents que l'inventaire pour le mobilier) : ils priment.
lib = (RACINE / "tools" / "monde_gen" / "00_lib_decor.luau").read_text(encoding="utf-8")
bloc = lib[lib.index("Lib.TRIS = {"):lib.index("} :: { [string]: number }")]
recents = {nom: int(n) for nom, n in re.findall(r"(\w+)=(\d+)", bloc)}
table_tris = {}
for m in inventaire["modeles"]:
    table_tris[m["nom"]] = [m["triangles"]["total"], (m.get("triangles_lod1") or {}).get("total", 0)]
for nom, n in recents.items():
    table_tris[nom] = [n, table_tris.get(nom, [0, 0])[1]]
# Option --seulement nom1,nom2,... : table réduite (envoi plus court vers Studio).
filtre = None
if "--seulement" in sys.argv:
    filtre = set(sys.argv[sys.argv.index("--seulement") + 1].split(","))
lignes = ['["%s"]={%d,%d}' % (nom, v[0], v[1]) for nom, v in sorted(table_tris.items()) if filtre is None or nom in filtre]
table = "-- Généré par tools/studio/audit_gen.py : nom -> {triangles, triangles LOD1}\nlocal TRIS = {" + ",".join(lignes) + "}\n"
corps = (RACINE / "tools" / "studio" / "audit_corps.luau").read_text(encoding="utf-8")
sortie = RACINE / "tools" / "studio" / ("audit_rendu.luau" if filtre is None else "audit_rendu_court.luau")
sortie.write_text(table + corps, encoding="utf-8")
print(f"{sortie} : {len(lignes)} modèles, {sortie.stat().st_size} octets")
