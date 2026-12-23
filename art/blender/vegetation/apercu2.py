"""Aperçu local rapide (Node, trame.js) : python apercu2.py <sortie.jpg> <vue en studs> <espece:graine:niveau> ..."""
import os
import sys

import plantes_gen as g

sys.path.insert(0, os.path.join(g.ICI, "..", "arbres_premium"))
import apercu  # noqa: E402

TEX = os.path.join(g.ICI, "..", "..", "export", "vegetation", "rameaux.png")
PAL = dict(Tronc=(128, 112, 94), Feuilles_ombre=(28, 74, 44), Feuilles_milieu=(74, 118, 52), Feuilles_lumiere=(138, 164, 74), Fleurs=(246, 232, 208))

if __name__ == "__main__":
    A, vue = [], float(sys.argv[2])
    for d in sys.argv[3:]:
        e, s, n = d.split(":")
        pl = g.plante(d, e, int(s), int(n))
        print(d, pl.tris(), sum(pl.tris().values()), flush=True)
        pl.pieces["Tronc"].UV = []
        A.append(pl)
    pas = 23
    W = int(760 * pas * len(A) / vue)
    im = apercu.rendre([(a, ((i - (len(A) - 1) / 2) * pas, 0), 0, PAL) for i, a in enumerate(A)], W=W, H=760, vue=vue, dist=120, oeil=6, horizon=0.84, texture=TEX, joueur=(-len(A) * pas / 2 + 3, -9), ss=2)
    im.save(sys.argv[1], quality=88)
