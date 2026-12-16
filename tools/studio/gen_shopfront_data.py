"""Génère src/shared/data/ShopfrontData.lua à partir de art/export/boutiques.glb."""
import ast
import json
import os
import re
import struct

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
blob = open(os.path.join(ROOT, "art/export/boutiques.glb"), "rb").read()
size = struct.unpack("<I", blob[12:16])[0]
gltf = json.loads(blob[20 : 20 + size])
source = open(os.path.join(ROOT, "art/blender/shop_variants.py"), encoding="utf-8").read()
colors = ast.literal_eval(re.search(r"^COL = (\{.*?^\})", source, re.S | re.M).group(1))

shops: dict = {}
for node in gltf["nodes"]:
    found = re.match(r"boutique_([a-z]+_\d+)_([a-z_]+)$", node.get("name", ""))
    if not found or "mesh" not in node:
        continue
    key, color = found.groups()
    accessors = [
        gltf["accessors"][p["attributes"]["POSITION"]]
        for p in gltf["meshes"][node["mesh"]]["primitives"]
    ]
    low = [min(a["min"][i] for a in accessors) for i in range(3)]
    high = [max(a["max"][i] for a in accessors) for i in range(3)]
    shift = node.get("translation", [0, 0, 0])
    center = [round((low[i] + high[i]) / 2 + shift[i], 3) for i in range(3)]
    extent = [round(high[i] - low[i], 3) for i in range(3)]
    shops.setdefault(key, []).append((color, center, extent, colors[color]))

kinds = sorted({k.rsplit("_", 1)[0] for k in shops})


def vec(values):
    return "{ " + ", ".join(f"{v:g}" for v in values) + " }"


lines = [
    "--!nocheck",
    "-- FICHIER GÉNÉRÉ par tools/studio/gen_shopfront_data.py : ne pas modifier à la main.",
    "-- Devantures posées devant les rez-de-chaussée marchands. Positions depuis le pied du bâtiment.",
    "",
    "return {",
    "\tkinds = { " + ", ".join(f'"{k}"' for k in kinds) + " },",
    "\tshops = {",
]
for key in sorted(shops):
    lines.append(f"\t\t{key} = {{")
    for color, center, extent, rgb in shops[key]:
        lines.append(f'\t\t\t{{ "{color}", {vec(center)}, {vec(extent)}, {vec(rgb)} }},')
    lines.append("\t\t},")
lines += ["\t},", "}", ""]
with open(os.path.join(ROOT, "src/shared/data/ShopfrontData.lua"), "w", encoding="utf-8", newline="\n") as out:
    out.write("\n".join(lines))
print(len(shops), "devantures,", kinds)
