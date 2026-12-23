"""Planche reference / capture. Usage : python tools/lumiere/planche.py dossier_references dossier_captures sortie.jpg notes.json

notes.json : liste de { "reference", "capture", "titre", "note", "haut" } ; `haut` = part retiree en haut du recadrage 16:9.
"""
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

LARGEUR, HAUTEUR, MARGE, TITRE = 880, 495, 12, 40


def cadrer(im, haut):
    w, h = im.size
    voulu = round(w * HAUTEUR / LARGEUR)
    if voulu <= h:
        y = round((h - voulu) * haut)
        im = im.crop((0, y, w, y + voulu))
    else:
        vw = round(h * LARGEUR / HAUTEUR)
        im = im.crop(((w - vw) // 2, 0, (w + vw) // 2, h))
    return im.resize((LARGEUR, HAUTEUR), Image.LANCZOS)


def main(refs, caps, sortie, notes):
    lignes = json.loads(Path(notes).read_text(encoding="utf-8"))
    police = ImageFont.truetype("arial.ttf", 22)
    planche = Image.new(
        "RGB", (2 * LARGEUR + 3 * MARGE, len(lignes) * (HAUTEUR + TITRE + MARGE) + MARGE), (24, 22, 26)
    )
    d = ImageDraw.Draw(planche)
    y = MARGE
    for l in lignes:
        d.text((MARGE, y + 6), f"Référence : {l['titre']}", font=police, fill=(236, 230, 220))
        d.text((LARGEUR + 2 * MARGE, y + 6), f"Orrevane, Studio : {l['note']}", font=police, fill=(236, 230, 220))
        for x, dossier, cle, haut in ((MARGE, refs, "reference", 0.5), (LARGEUR + 2 * MARGE, caps, "capture", l["haut"])):
            im = Image.open(Path(dossier) / l[cle]).convert("RGB")
            planche.paste(cadrer(im, haut), (x, y + TITRE))
        y += HAUTEUR + TITRE + MARGE
    planche.save(sortie, quality=90)


if __name__ == "__main__":
    main(*sys.argv[1:5])
