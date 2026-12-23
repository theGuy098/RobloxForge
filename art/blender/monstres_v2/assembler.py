"""Assemble les gros plans (art/preview/monstres_v2/gp/<id>.png) en planche de 3 colonnes avec étiquettes. Python système (Pillow).
Usage : python art/blender/monstres_v2/assembler.py <nom_planche> id1 id2 ..."""
import os
import sys

from PIL import Image, ImageDraw

RACINE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
PREVIEW = os.path.join(RACINE, "art", "preview", "monstres_v2")


def main():
    nom, ids = sys.argv[1], sys.argv[2:]
    images = [(i, Image.open(os.path.join(PREVIEW, "gp", i + ".png")).convert("RGB")) for i in ids]
    w, h = images[0][1].size
    cols = 3
    rows = (len(images) + cols - 1) // cols
    feuille = Image.new("RGB", (w * cols // 2 * 1, h * rows // 2), (40, 40, 44))
    cw, ch = w // 2, h // 2
    feuille = Image.new("RGB", (cw * cols, ch * rows), (40, 40, 44))
    d = ImageDraw.Draw(feuille)
    for k, (i, im) in enumerate(images):
        im = im.resize((cw, ch), Image.LANCZOS)
        x, y = (k % cols) * cw, (k // cols) * ch
        feuille.paste(im, (x, y))
        d.text((x + 6, y + 4), i, fill=(255, 255, 255))
    feuille.save(os.path.join(PREVIEW, nom + "_gros_plans.png"))
    print("ok", nom, feuille.size)


main()
