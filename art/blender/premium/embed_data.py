"""Réécrit le bloc BEGIN DATA / END DATA de tools/studio/installer_premium_mobilier.luau depuis le manifeste Blender.
Usage : python art/blender/premium/embed_data.py"""
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
MAN = os.path.join(ROOT, "art", "export", "premium", "mobilier_premium", "manifeste.json")
INST = os.path.join(ROOT, "tools", "studio", "installer_premium_mobilier.luau")


def vec(v):
    return "{" + ", ".join(f"{x:g}" for x in v) + "}"


lines = ["local DATA: { [string]: any } = {"]
for e in json.load(open(MAN, encoding="utf-8"))["modeles"]:
    pcs = ", ".join(f"{k} = {{ c = {vec(p['centre'])}, rgb = {vec(p['rgb'])}, tris = {p['tris']} }}" for k, p in e["pieces"].items())
    col = ", ".join(f"{{ {vec(c)}, {vec(s)} }}" for c, s in e.get("colliders", []))
    lines.append(f"\t{e['nom']} = {{ lot = \"{e['lot']}\", tris = {e['triangles']}, pieces = {{ {pcs} }}, colliders = {{ {col} }} }},")
lines.append("}")
s = open(INST, encoding="utf-8").read()
a, b = s.index("-- BEGIN DATA") + len("-- BEGIN DATA\n"), s.index("-- END DATA")
open(INST, "w", encoding="utf-8").write(s[:a] + "\n".join(lines) + "\n" + s[b:])
print("données :", len(lines) - 2, "modèles")
