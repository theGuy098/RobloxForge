"""Réunit les rendus du brouillon en une planche : python3 val_daube_maisons_c_planche.py <sortie> <colonnes> <vue> [vue...]
Les vues sont des noms de fichiers du brouillon, sans .png ; la sortie va dans art/preview/carte/."""
import os
import sys

from PIL import Image

D = "/tmp/claude-0/s/466780341681/scratchpad/val_daube_maisons_c"
A = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "preview", "carte")
nom, col, vues = sys.argv[1], int(sys.argv[2]), sys.argv[3:]
im = [Image.open(os.path.join(D, v + ".png")).convert("RGB") for v in vues]
w, h = im[0].size
p = Image.new("RGB", (w * col, h * -(-len(im) // col)), (30, 32, 38))
for i, q in enumerate(im):
    p.paste(q, (i % col * w, i // col * h))
p.save(os.path.join(A, nom + ".png"), optimize=True)
