"""Dessine vu du ciel le plan de plantation écrit par tools/lune/plan_arbres.luau : python plan_arbres.py <plan.json> <image.png>"""
import json
import sys

import numpy as np
from PIL import Image, ImageDraw

d = json.load(open(sys.argv[1], encoding="utf-8"))
Z, S = d["zone"], 0.36
R = np.array(d["relief"], np.float32)
sorte, h = R // 10000, R % 10000
gz, gx = np.gradient(h, d["pas"])
o = np.clip(0.80 + (gx * 0.9 + gz * 0.9) * 0.9, 0.45, 1.2)[..., None]
img = np.where(sorte[..., None] == 1, [70, 120, 150], np.where(sorte[..., None] == 2, [205, 180, 135], np.array([128, 156, 86]) * o))
L, H = int((Z["x1"] - Z["x0"]) * S), int((Z["z1"] - Z["z0"]) * S)
im = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).resize((L * 2, H * 2), Image.BICUBIC)
dr = ImageDraw.Draw(im)
P = lambda x, z: ((x - Z["x0"]) * S * 2, (z - Z["z0"]) * S * 2)
rond = lambda x, z, r, c: dr.ellipse([P(x, z)[0] - r * S * 2, P(x, z)[1] - r * S * 2, P(x, z)[0] + r * S * 2, P(x, z)[1] + r * S * 2], fill=c)
for m in Z.get("maisons", []):
    rond(m["x"], m["z"], m["r"] * 0.8, (150, 70, 50))
rond(-100, 7440, 120, (150, 130, 110))
RAYON = {"saule": 9.4, "chene": 13, "chataignier": 11.6, "orme": 11, "hetre": 9.6, "frene": 8.8, "bouleau": 6, "noyer": 11, "peuplier": 4, "cerisier": 5, "pommier": 4.6, "erable": 10}
for p in sorted(d["plants"], key=lambda p: p["y"]):
    e = p["modele"].split("_")[0]
    r = 2.6 * p["echelle"] if p["buisson"] else RAYON[e] * p["echelle"] * (0.58 if p["modele"].endswith("_j") else 1)
    c = (96, 122, 62) if p["buisson"] else {"saule": (106, 134, 74), "bouleau": (104, 138, 66), "peuplier": (92, 126, 62), "cerisier": (170, 160, 140)}.get(e, (62 + int(p["x"]) % 14, 98 + int(p["z"]) % 16, 48))
    rond(p["x"] + r * 0.35, p["z"] + r * 0.35, r, tuple(int(v * 0.45) for v in c))
    rond(p["x"], p["z"], r, c)
im.resize((L, H), Image.LANCZOS).save(sys.argv[2])
