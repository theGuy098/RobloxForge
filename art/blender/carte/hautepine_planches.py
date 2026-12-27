"""Planches d'aperçu de Hautépine : quelques vues par lot, relues des GLB livrés, réunies en une image dans art/preview/carte/.

sh tools/blender/file4.sh art/blender/carte/hautepine.py -- --planche 1
"""
import os

import bpy
import numpy as np

import hautepine_socle as O

# lot : (colonnes, [(modèle, angle, portes ouvertes)])
VUES = {
    "1": (3, [("scierie_maelis", "face", False), ("scierie_maelis", "autre", False), ("scierie_maelis", "cam:-9;-31;5.5;0;-5;9;28", True),
              ("scierie_maelis_interieur", "cam:-11;-9.5;6;5;5;4.5;18", True), ("scierie_maelis_interieur", "cam:-17.6;-4.0;6.4;-26;5;3.8;17", False), ("scierie_maelis", "haut", False),
              ("pavillon_chasse", "face", False), ("pavillon_chasse", "cam:-13;-31;5.5;0;-9;14;26", True), ("pavillon_chasse", "arriere", False),
              ("pavillon_chasse_interieur", "cam:12.5;-5.5;12;-9;8;10.5;17", False), ("pavillon_chasse_interieur", "cam:-14.5;-5;12;9;8;10.5;17", False), ("pavillon_chasse", "haut", False)]),
    "2": (3, [("auberge_hautepine", "face", False), ("auberge_hautepine", "cam:-9;-31;5.5;1;0;11;24", True), ("auberge_hautepine", "arriere", False),
              ("auberge_hautepine_interieur", "cam:1.5;-6.6;6.4;-4;8;5;16", True), ("auberge_hautepine_interieur", "cam:-6.5;5.5;7;6;0;4.5;16", False), ("auberge_hautepine_interieur", "cam:13.5;-1.5;11.6;24;6;8;17", False),
              ("fourreur_osvin", "face", False), ("fourreur_osvin", "cam:3;-24;5.5;0;0;10;24", False), ("fourreur_osvin", "arriere", False),
              ("clocher_brume", "cam:-55;-135;14;0;0;54;24", False), ("clocher_brume", "cam:2;-34;5;0;0;28;16", True), ("clocher_brume", "cam:-9;-9;53;4;3;57;16", False)]),
}
RES = (640, 432)


def composer(lot, vue):
    """vue(nom, angle, ouvertes, chemin, res) écrit une image."""
    col, liste = VUES[lot]
    lignes = (len(liste) + col - 1) // col
    P = np.zeros((lignes * RES[1], col * RES[0], 4), "f")
    P[..., :3], P[..., 3] = .02, 1
    for i, (nom, angle, ouvertes) in enumerate(liste):
        f = os.path.join(O.BROUILLON, f"planche{lot}_{i}.png")
        glb = os.path.join(O.SORTIE, nom + ".glb")               # une vue plus récente que son modèle est gardée : la planche se reprend
        if not os.path.exists(f) or os.path.getmtime(f) < os.path.getmtime(glb):
            vue(nom, angle, ouvertes, f, RES)
        im = bpy.data.images.load(f)
        a = np.empty(RES[0] * RES[1] * 4, "f")
        im.pixels.foreach_get(a)
        x, y = i % col * RES[0], (lignes - 1 - i // col) * RES[1]
        P[y:y + RES[1], x:x + RES[0]] = a.reshape(RES[1], RES[0], 4)
        bpy.data.images.remove(im)
    im = bpy.data.images.new("planche", col * RES[0], lignes * RES[1])
    im.pixels.foreach_set(P.ravel())
    im.filepath_raw, im.file_format = os.path.join(O.APERCU, f"{O.DOMAINE}_lot{lot}.png"), "PNG"
    im.save()
    print("== planche", im.filepath_raw)
