"""Assemble les vues d'un modèle (face, quart, jeu) en une planche horizontale.  Usage : python montage.py nom [nom ...]"""
import os
import sys
from PIL import Image

D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "preview", "premium", "mobilier_premium")
rows = []
for n in sys.argv[1:]:
    ims = [Image.open(os.path.join(D, f"{n}_{v}.png")).convert("RGB") for v in ("face", "quart", "jeu")]
    w = sum(i.width for i in ims)
    r = Image.new("RGB", (w, ims[0].height))
    x = 0
    for i in ims:
        r.paste(i, (x, 0))
        x += i.width
    rows.append(r)
sheet = Image.new("RGB", (rows[0].width, sum(r.height for r in rows)))
y = 0
for r in rows:
    sheet.paste(r, (0, y))
    y += r.height
sheet = sheet.resize((int(sheet.width * 0.75), int(sheet.height * 0.75)))
out = os.path.join(D, "planche_" + "_".join(sys.argv[1:])[:60] + ".png")
sheet.save(out)
print(out)
