"""Planches d'aperçu des maisons : quelques vues par lot, relues des GLB livrés, réunies en une image dans art/preview/carte/.

sh tools/blender/file4.sh art/blender/carte/val_daube_maisons.py -- --planche 1
"""
import os

import bpy
import numpy as np

import val_daube_maisons_outils as O

# lot : (colonnes, [(modèle, angle, portes ouvertes)])
VUES = {
    "1": (3, [("maison_doyenne", "face", False), ("maison_doyenne", "haut", False), ("maison_doyenne", "cam:-14;-30;7;1;-9;8;32", True),
              ("maison_apiculteur", "face", False), ("maison_apiculteur", "cam:-15;-33;7;-3;-9;10;30", False), ("maison_apiculteur", "arriere", False),
              ("maison_doyenne_interieur", "cam:10.5;-6;6.2;-6;3;3.6;20", False), ("maison_doyenne_interieur", "cam:-1;-6.6;6.4;9;4;4;20", False),
              ("maison_doyenne", "arriere", False)]),
    "2": (4, [("maison_toit_a_abimee", "face", False), ("maison_toit_a_reparee", "face", False), ("maison_toit_a_abimee", "haut", False), ("maison_toit_a_interieur", "cam:2.4;-5.8;6.2;-9;3.2;4.2;18", False),
              ("maison_toit_b_abimee", "face", False), ("maison_toit_b_reparee", "face", False), ("maison_toit_b_abimee", "haut", False), ("maison_toit_b_reparee", "arriere", False),
              ("maison_toit_c_abimee", "face", False), ("maison_toit_c_reparee", "face", False), ("maison_toit_c_abimee", "haut", False), ("maison_toit_c_reparee", "arriere", False)]),
    "3": (3, [("maison_potier", "face", False), ("maison_potier", "haut", False), ("maison_potier", "arriere", False),
              ("maison_sabotier", "face", False), ("maison_sabotier", "haut", False), ("maison_sabotier", "arriere", False),
              ("maison_potier_interieur", "cam:3.6;-5.6;6.6;-8;3.6;3.6;19", False), ("maison_potier_interieur", "cam:-14.6;-.4;6.2;2;2.4;3.6;20", False), ("maison_sabotier", "cam:-14;-26;6.4;-3;-6;6;30", False)]),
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
