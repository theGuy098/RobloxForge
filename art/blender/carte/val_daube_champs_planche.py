"""Réunit les rendus de contrôle en une planche (Python simple avec PIL, hors de Blender)."""
import os

from PIL import Image, ImageDraw


def planche(vues, dest, cols=2, w=800, h=500):
    vues = [(n, v) for n, v in vues if os.path.exists(v)]
    P = Image.new("RGB", (w * cols, h * ((len(vues) + cols - 1) // cols)), (30, 30, 36))
    for i, (n, v) in enumerate(vues):
        x, y = (i % cols) * w, (i // cols) * h
        P.paste(Image.open(v).convert("RGB").resize((w, h)), (x, y))
        d = ImageDraw.Draw(P)
        d.rectangle([x, y, x + 8 + 7 * len(n), y + 16], fill=(20, 20, 24))
        d.text((x + 4, y + 3), n, fill=(255, 255, 255))
    P.save(dest)
