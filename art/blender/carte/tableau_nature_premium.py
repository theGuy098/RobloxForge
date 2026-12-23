"""Tableau triangles/pièces avant-après par espèce -> art/export/premium/nature_premium/tableau_avant_apres.md
Avant = mesure Studio (mesure_studio_avant.txt, Vegetation + DecorNature + DecorReperes) ; après = <lot>.json du générateur.
Usage : python art/blender/carte/tableau_nature_premium.py"""
import collections
import glob
import json
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
D = os.path.join(ROOT, "art", "export", "premium", "nature_premium")
new = {}
for f in glob.glob(os.path.join(D, "*.json")):
    b = os.path.basename(f)
    if re.match(r"(arbres|buissons|rochers|reperes)_\d\.json", b):
        for nom, v in json.load(open(f, encoding="utf-8")).items():
            new[nom] = (v["total"], len(v["triangles"]))
rows = [l.rstrip("\n").split("|") for l in open(os.path.join(D, "mesure_studio_avant.txt"), encoding="utf-8") if "|" in l]
sp = collections.OrderedDict()
tot = collections.Counter()
for fol, nom, ext, parts, tris, roles in rows:
    if nom not in new:
        continue
    key = re.sub(r"_\d+$", "", nom)
    s = sp.setdefault(key, dict(n=0, a=0, ap=0, b=0, bp=0))
    s["n"] += 1
    s["a"] += int(tris)
    s["ap"] += int(parts)
    s["b"] += new[nom][0]
    s["bp"] += new[nom][1]
out = ["# Triangles et pièces, avant / après, par espèce (instances actuelles de Workspace.World)", "",
       "Avant = mesuré dans Studio (EditableMesh, tous les MeshPart). Après = modèles `nature_premium` (même répartition de variantes).", "",
       "| Espèce | Instances | Tris avant (moy.) | Tris après (moy.) | Pièces avant | Pièces après | Total avant | Total après | Gain |", "|---|---|---|---|---|---|---|---|---|"]
for k, s in sorted(sp.items(), key=lambda x: -x[1]["a"]):
    n = s["n"]
    out.append(f"| {k} | {n} | {s['a'] // n} | {s['b'] // n} | {s['ap'] / n:.1f} | {s['bp'] / n:.1f} | {s['a']} | {s['b']} | {100 - 100 * s['b'] / s['a']:.0f} % |")
    tot["n"] += n; tot["a"] += s["a"]; tot["b"] += s["b"]; tot["ap"] += s["ap"]; tot["bp"] += s["bp"]
out.append(f"| **TOTAL** | **{tot['n']}** | {tot['a'] // tot['n']} | {tot['b'] // tot['n']} | {tot['ap'] / tot['n']:.1f} | {tot['bp'] / tot['n']:.1f} | **{tot['a']}** | **{tot['b']}** | **{100 - 100 * tot['b'] / tot['a']:.0f} %** |")
open(os.path.join(D, "tableau_avant_apres.md"), "w", encoding="utf-8").write("\n".join(out) + "\n")
print("\n".join(out[-6:]))
print("hors tableau (pas de modèle premium) :", sorted({r[1] for r in rows if r[1] not in new}))
