#!/usr/bin/env python3
"""Planches d'images clés des gestes de la vie (récolte, maison, marque, habitants).

Usage : python3 tools/apercus/planche_vie.py <fichier.json> <dossier> [geste ...]
Une ligne par geste, une case par pose clé : silhouette en blocs vue de trois quarts. Ce sont des simulations.
"""
import importlib.util
import json
import pathlib
import sys

from PIL import Image, ImageDraw

HERE = pathlib.Path(__file__).parent
_source = (HERE / "dessiner.py").read_text(encoding="utf-8").replace("\nmain()\n", "\n")
dessiner = importlib.util.module_from_spec(importlib.util.spec_from_loader("dessiner", None))
exec(compile(_source, "dessiner.py", "exec"), dessiner.__dict__)

W, H = 170, 190
VIEWS = {"trois_quarts": ((6.4, 1.2, -7.6), (0, -1.1, -0.8), 48), "profil": ((10.0, 0.4, -1.0), (0, -1.1, -0.9), 46)}


def line(name, data, columns, views):
    out = Image.new("RGB", (W * columns, H * len(views) + 20), (30, 32, 36))
    d = ImageDraw.Draw(out)
    kind = "" if data.get("boucle") is None else f", boucle dès {data['boucle']:.2f} s"
    d.text((6, 3), f"{name}  ({data['duree']:.2f} s{kind})", fill=(240, 220, 170), font=dessiner.font(13))
    for col, shot in enumerate(data["shots"]):
        for row, view in enumerate(views):
            eye, target, fov = VIEWS[view]
            canvas = dessiner.Canvas(dessiner.Camera(eye, target, fov, W, H))
            shot["corners"] = []
            dessiner.person(canvas, shot)
            out.paste(canvas.image(), (W * col, 20 + H * row))
        impact = data.get("impact")
        hit = impact is not None and abs(impact - shot["t"]) < 0.06
        d.text((W * col + 5, 22), f"{shot['t']:.2f}" + ("  impact" if hit else ""),
               fill=(255, 190, 110) if hit else (220, 220, 215), font=dessiner.font(12))
    return out


def main():
    data = json.load(open(sys.argv[1]))
    folder, only = pathlib.Path(sys.argv[2]), sys.argv[3:]
    folder.mkdir(parents=True, exist_ok=True)
    families = {}
    for name in sorted(data):
        if not only or name in only:
            families.setdefault("essai" if only else data[name]["famille"], []).append(name)
    for family, names in families.items():
        columns = max(len(data[n]["shots"]) for n in names)
        lines = [line(n, data[n], columns, ("trois_quarts", "profil") if only else ("trois_quarts",)) for n in names]
        page = Image.new("RGB", (W * columns, sum(i.height for i in lines)), (30, 32, 36))
        y = 0
        for img in lines:
            page.paste(img, (0, y))
            y += img.height
        page.save(folder / f"{family}.png", optimize=True)


main()
