"""Planches de contrôle : python planches.py <sortie> <palette> <niveau> <espece:age:graine>... (6 par rangée au plus)."""
import json
import os
import sys

import apercu
import arbres_gen as g

ICI = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(ICI, "..", "..", "export", "premium", "arbres_premium")
PREV = os.path.join(ICI, "..", "..", "preview", "premium", "arbres_premium")
TEX = os.path.join(OUT, "planche_feuilles.png")


def rangee(arbres, palette, pas=27, h=760):
    """arbres : [Arbre] côte à côte, avec un joueur de 5 studs au premier plan."""
    n, vue = len(arbres), 46
    W = int(h * pas * n / vue)
    return apercu.rendre([(a, ((i - (n - 1) / 2) * pas, 0), 0, palette) for i, a in enumerate(arbres)], W=W, H=h, vue=vue, dist=150, oeil=6, horizon=0.84, texture=TEX, joueur=(-n * pas / 2 + 3, -8), ss=2)


def palettes():
    return json.load(open(os.path.join(ICI, "palettes_apercu.json"), encoding="utf-8"))


if __name__ == "__main__":
    A = []
    for d in sys.argv[4:]:
        e, age, s = d.split(":")
        a = g.arbre(d, e, age, int(s), int(sys.argv[3]))
        print(d, a.tris(), sum(a.tris().values()))
        A.append(a)
    rangee(A, palettes()[sys.argv[2]]).save(os.path.join(PREV, sys.argv[1]))
