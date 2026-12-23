"""Assemble une planche (2 colonnes de 450 x 400) depuis <planche>.tiles puis efface les tuiles. Usage : python premium_mm_compose.py planche.png"""
import os
import sys

from PIL import Image

path = sys.argv[1]
tiles = open(path + ".tiles", encoding="utf-8").read().split("\n")
imgs = [Image.open(t).convert("RGB") for t in tiles]
rows = (len(imgs) + 1) // 2
sh = Image.new("RGB", (900, 400 * rows), (20, 20, 24))
for i, im in enumerate(imgs):
    sh.paste(im, ((i % 2) * 450, (i // 2) * 400))
sh.save(path)
for t in tiles:
    os.remove(t)
os.remove(path + ".tiles")
print("planche", path, sh.size)
