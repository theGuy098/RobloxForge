"""Assemble les 4 vues de critique d'un monstre en une seule image (Pillow, hors Blender).
Usage : python art/blender/monstres_v2/assembler_critique.py <id> [<id> ...]
Sortie : art/preview/monstres_v2/critique_e/<id>.png (2 x 2 vues de 640 x 480)."""
import os
import sys

from PIL import Image, ImageDraw

RACINE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
DOSSIER = os.path.join(RACINE, "art", "preview", "monstres_v2", "critique_e")
LIBELLES = {"a": "3/4 avant", "b": "profil", "c": "3/4 arriere", "d": "visage"}

for ident in sys.argv[1:]:
    vues = [Image.open(os.path.join(DOSSIER, "_vues", f"{ident}_{k}.png")) for k in "abcd"]
    w, h = vues[0].size
    feuille = Image.new("RGB", (w * 2, h * 2))
    for i, (k, v) in enumerate(zip("abcd", vues)):
        feuille.paste(v, ((i % 2) * w, (i // 2) * h))
        ImageDraw.Draw(feuille).text(((i % 2) * w + 6, (i // 2) * h + 4), f"{ident} - {LIBELLES[k]}", fill=(255, 255, 255))
    chemin = os.path.join(DOSSIER, ident + ".png")
    feuille.save(chemin)
    print(chemin)
