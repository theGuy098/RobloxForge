"""Saturation d'une paire de captures avant / apres, et planche. Usage :
python tools/lumiere/saturation.py sortie.jpg titre1 avant1 apres1 [titre2 avant2 apres2 ...]
Mesure : chroma moyenne (max - min des canaux) et saturation HSV, sur les pixels ni brules (> 245) ni bouches (< 8).
Le masque vient de l'image AVANT : les deux mesures portent sur les memes pixels.
"""
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

L, H, M, T = 880, 495, 12, 38


def lire(chemin):
    return Image.open(chemin).convert("RGB")


def mesure(im, masque):
    a = np.asarray(im).astype(float)[masque]
    hi, lo = a.max(-1), a.min(-1)
    return float((hi - lo).mean()), float(((hi - lo) / np.maximum(hi, 1)).mean())


def main(sortie, *args):
    lignes = [args[i : i + 3] for i in range(0, len(args), 3)]
    police = ImageFont.truetype("arial.ttf", 21)
    planche = Image.new("RGB", (2 * L + 3 * M, len(lignes) * (H + T + M) + M), (24, 22, 26))
    d, y = ImageDraw.Draw(planche), M
    for titre, avant, apres in lignes:
        a, b = lire(avant), lire(apres)
        lum = np.asarray(a).astype(float) @ np.array([0.2126, 0.7152, 0.0722])
        masque = (lum > 8) & (lum < 245)
        (c0, s0), (c1, s1) = mesure(a, masque), mesure(b, masque)
        gain = f"chroma {100 * (c1 / c0 - 1):+.0f} %, saturation HSV {s0:.2f} -> {s1:.2f} ({100 * (s1 / s0 - 1):+.0f} %)"
        print(titre, gain)
        for x, im, txt in ((M, a, f"{titre} : avant"), (L + 2 * M, b, f"{titre} : après ({gain})")):
            h = round(im.width * H / L)
            haut = (im.height - h) // 2
            planche.paste(im.crop((0, haut, im.width, haut + h)).resize((L, H), Image.LANCZOS), (x, y + T))
            d.text((x, y + 6), txt.replace("chroma", "couleur"), font=police, fill=(236, 230, 220))
        y += H + T + M
    planche.save(sortie, quality=88)


if __name__ == "__main__":
    main(*sys.argv[1:])
