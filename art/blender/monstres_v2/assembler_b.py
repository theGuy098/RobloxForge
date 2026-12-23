"""Planche d'un lot de bestiaire_b (Pillow, hors Blender) : python art/blender/monstres_v2/assembler_b.py lot_b_01"""
import os
import sys

from PIL import Image, ImageDraw

import especes_b

RACINE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
P = os.path.join(RACINE, "art", "preview", "monstres_v2")
L, H, COLS = 640, 480, 3
ids = especes_b.LOTS[sys.argv[1]]
f = Image.new("RGB", (L * COLS, H * -(-len(ids) // COLS)), (134, 146, 178))
for k, i in enumerate(ids):
    im = Image.open(os.path.join(P, "b", i + "_34.png")).convert("RGB")
    im.thumbnail((L, H), Image.LANCZOS)
    x, y = k % COLS * L, k // COLS * H
    f.paste(im, (x + (L - im.width) // 2, y + (H - im.height) // 2))
    ImageDraw.Draw(f).text((x + 8, y + 6), i, fill=(255, 255, 255))
f.save(os.path.join(P, sys.argv[1] + "_final_gros_plans.png"))
print("ok", f.size)
