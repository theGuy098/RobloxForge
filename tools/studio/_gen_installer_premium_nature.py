"""Génère tools/studio/installer_premium_nature.luau à partir des lots Blender (art/export/premium/nature_premium).

    python tools/studio/_gen_installer_premium_nature.py

Entrées : <lot>.json (triangles, couleurs, taille), mesure_studio_avant.txt (triangles avant, par modèle de Studio),
model_ids.json (facultatif : {"arbres_1": 123, ...} rempli par le pilote après l'envoi des GLB).
Le fichier produit est autonome : coller son contenu dans execute_luau (Edit) ou le lancer depuis un plugin.
"""
import glob
import json
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, "art", "export", "premium", "nature_premium")
OUT = os.path.join(ROOT, "tools", "studio", "installer_premium_nature.luau")

before = {}
for line in open(os.path.join(SRC, "mesure_studio_avant.txt"), encoding="utf-8"):
    p = line.rstrip("\n").split("|")
    if len(p) >= 6:
        before.setdefault(p[1], int(p[4]))  # triangles par modèle (identiques pour un même nom)

ids = {}
f = os.path.join(SRC, "model_ids.json")
if os.path.exists(f):
    ids = json.load(open(f, encoding="utf-8"))

rows = []
lots = []
for jf in sorted(glob.glob(os.path.join(SRC, "*.json"))):
    name = os.path.basename(jf)[:-5]
    if name.startswith("_") or name in ("plan_lots", "essai_br"):
        continue
    d = json.load(open(jf, encoding="utf-8"))
    if "arbres_" not in name and "buissons_" not in name and "rochers_" not in name and "reperes_" not in name:
        continue
    lots.append(name)
    for nom, v in d.items():
        pal = ";".join(f"{r}={c[0]},{c[1]},{c[2]}" for r, c in v["couleurs"].items())
        rows.append(f'\t["{nom}"] = {{ lot = "{name}", fam = "{v["famille"]}", tris = {v["total"]}, avant = {before.get(nom, 0)}, pal = "{pal}" }},')

lot_ids = "\n".join(f'\t["{k}"] = {v},' for k, v in sorted(ids.items()))
tpl = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "_installer_premium_nature.tpl"), encoding="utf-8").read()
out = tpl.replace("--[[LOT_IDS]]", lot_ids).replace("--[[DATA]]", "\n".join(rows))
open(OUT, "w", encoding="utf-8", newline="\n").write(out)
print("écrit", OUT, len(rows), "modèles,", len(lots), "lots,", len(out), "octets")
