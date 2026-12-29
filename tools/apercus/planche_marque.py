#!/usr/bin/env python3
"""Planches de la marque sur l'avant-bras et de la carte sortie du sac.

Usage : python3 tools/apercus/planche_marque.py <fichier.json> <dossier>
Pour chaque corpulence, trois lignes : de trois quarts (ce que voient les autres), de dos, et ce que voit le joueur (la
caméra glisse vers les yeux ; tête et chapeau cachés de près). Simulation : corps en blocs, sans vêtements ni lumières.
"""
import importlib.util
import json
import pathlib
import sys

import numpy as np
from PIL import Image, ImageDraw

HERE = pathlib.Path(__file__).parent
_source = (HERE / "dessiner.py").read_text(encoding="utf-8").replace("\nmain()\n", "\n")
dessiner = importlib.util.module_from_spec(importlib.util.spec_from_loader("dessiner", None))
exec(compile(_source, "dessiner.py", "exec"), dessiner.__dict__)

W, H = 250, 210
VUES = [("de trois quarts", (5.2, 1.4, -6.4), (0, -0.7, -0.5), 44), ("de dos", (3.4, 2.0, 7.4), (0, -0.7, -0.2), 44)]
TETE_CACHEE = 3.0  # studs : mêmes seuils que PossessionCamera
BUSTE_CACHE = 1.4


def corps(canvas, shot, sans_tete, sans_buste=False):
    parts = dict(shot, bones={})
    dessiner.person(canvas, dict(parts, parts=[]))
    for name, size in shot["tailles"].items():
        if (name == "Head" and sans_tete) or ("Torso" in name and sans_buste):
            continue
        f = shot["bones"][name]
        color = np.array(dessiner.COLORS[name.replace("Right", "").replace("Left", "")], float)
        canvas.box(f, size, color * (0.9 if name.startswith("Left") else 1))
        if name == "Head":
            p, x, y, z = (np.array(f[k]) for k in "pxyz")
            for side in (-0.2, 0.2):
                canvas.box(dict(f, p=p + x * side + y * 0.1 - z * 0.54), (0.12, 0.2, 0.04), (40, 30, 26))
            canvas.box(dict(f, p=p + y * 0.42 + z * 0.08), (1.15, 0.45, 1.1), (88, 58, 38))
            if shot["chapeau"]:
                canvas.box(dict(f, p=p + y * 0.62), (3.0, 0.12, 3.0), (120, 52, 44))
                canvas.box(dict(f, p=p + y * 1.05), (1.3, 0.8, 1.3), (120, 52, 44))
    for f in shot["marque"]:
        canvas.box(f, f["size"], f["color"], True)
    for part in sorted(shot["parts"], key=lambda e: e["clear"]):
        if part["clear"] < 0.98:
            if part["shape"] == "cylinder":
                canvas.cylinder(part, part["size"], part["color"], part["clear"])
            else:
                canvas.box(part, part["size"], part["color"], part["glow"], part["clear"])


def joueur(shot, w, h):
    cam = dessiner.Camera(shot["oeil"], shot["vers"], 70, w, h)
    canvas = dessiner.Canvas(cam)
    corps(canvas, shot, shot["tete"] < TETE_CACHEE, shot["marqueVue"] and shot["tete"] < BUSTE_CACHE)
    return canvas.image()


def planche(id_, lignes):
    n = max(len(g["shots"]) for g in lignes)
    out = Image.new("RGB", (W * n, (H * 3 + 22) * len(lignes)), (30, 32, 36))
    d = ImageDraw.Draw(out)
    for row, g in enumerate(lignes):
        y = row * (H * 3 + 22)
        d.text((6, y + 3), f"{id_} : corps {g['corps']}", fill=(240, 220, 170), font=dessiner.font(13))
        for col, shot in enumerate(g["shots"]):
            for i, (_, eye, target, fov) in enumerate(VUES):
                canvas = dessiner.Canvas(dessiner.Camera(eye, target, fov, W, H))
                corps(canvas, shot, False)
                out.paste(canvas.image(), (W * col, y + 22 + H * i))
            out.paste(joueur(shot, W, H), (W * col, y + 22 + H * 2))
            page = "  page" if shot["t"] >= g["reveal"] else ""
            d.text((W * col + 5, y + 24), f"{shot['t']:.2f} s{page}", fill=(230, 224, 210), font=dessiner.font(12))
        for i, nom in enumerate([v[0] for v in VUES] + ["vue du joueur"]):
            d.text((5, y + 22 + H * (i + 1) - 18), nom, fill=(255, 190, 110), font=dessiner.font(12))
    return out


def main():
    data = json.load(open(sys.argv[1]))
    folder = pathlib.Path(sys.argv[2])
    folder.mkdir(parents=True, exist_ok=True)
    for id_, nom in (("menu", "marque_avant_bras"), ("map", "carte_du_sac")):
        lignes = [g for g in data["gestes"] if g["id"] == id_]
        planche(id_, lignes).save(folder / f"{nom}.png", optimize=True)
    w, h = 422, 240
    out = Image.new("RGB", (w * 3, (h + 20) * 2), (30, 32, 36))
    d = ImageDraw.Draw(out)
    for i, shot in enumerate(data["paliers"]):
        x, y = w * (i % 3), (h + 20) * (i // 3)
        out.paste(joueur(shot, w, h), (x, y + 20))
        d.text((x + 6, y + 3), f"niveau {shot['niveau']}", fill=(240, 220, 170), font=dessiner.font(13))
    out.save(folder / "marque_paliers.png", optimize=True)


main()
