"""Assemble la planche val_daube_route_planche.png depuis les rendus de contrôle (Python simple, sans Blender).

    python art/blender/carte/val_daube_route_planche.py <dossier des rendus>
"""
import os
import sys

from PIL import Image, ImageDraw

VUES = ["festival_3q", "festival_joueur", "festival_niche", "festival_facade", "midi_3q", "midi_joueur", "midi_bacs", "midi_planche",
        "charrette_3q", "charrette_arriere", "charrette_carotte"]
src = sys.argv[1]
dest = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "preview", "carte", "val_daube_route_planche.png")
ims = [(v, Image.open(os.path.join(src, f"val_daube_route_{v}.png")).convert("RGB")) for v in VUES if os.path.exists(os.path.join(src, f"val_daube_route_{v}.png"))]
w, h, cols = 640, 360, 4
rows = (len(ims) + cols - 1) // cols
P = Image.new("RGB", (w * cols, h * rows), (30, 30, 36))
for i, (v, im) in enumerate(ims):
    P.paste(im.resize((w, h)), ((i % cols) * w, (i // cols) * h))
    ImageDraw.Draw(P).text(((i % cols) * w + 8, (i // cols) * h + 6), v, fill=(255, 255, 255))
P.save(os.path.normpath(dest))
print(len(ims), "vues ->", os.path.normpath(dest))
