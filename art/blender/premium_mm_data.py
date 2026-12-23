"""Réinjecte art/export/premium/maisons_moulin/manifest.json dans le bloc DATA de tools/studio/installer_premium_maisons_moulin.luau.
Usage : python art/blender/premium_mm_data.py   (puis stylua sur l'installeur)."""
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
m = json.load(open(os.path.join(ROOT, "art", "export", "premium", "maisons_moulin", "manifest.json"), encoding="utf-8"))
lines = ["local DATA = {"]
for name, info in m.items():
    c, s = info["center"], info["size"]
    lines.append(f"\t{name} = {{ center = {{ {c[0]}, {c[1]}, {c[2]} }}, size = {{ {s[0]}, {s[1]}, {s[2]} }}, tris = {info['tris']} }},")
lines.append("}")
p = os.path.join(ROOT, "tools", "studio", "installer_premium_maisons_moulin.luau")
s = open(p, encoding="utf-8").read()
a = s.index("-- DATA-BEGIN")
a = s.index("\n", a) + 1
b = s.index("-- DATA-END")
open(p, "w", encoding="utf-8").write(s[:a] + "\n".join(lines) + "\n" + s[b:])
print("DATA mis à jour :", ", ".join(m))
