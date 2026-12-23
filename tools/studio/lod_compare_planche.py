#!/usr/bin/env python3
"""Assemble la planche de comparaison plein / LOD1 produite par lod_compare_blender.py.
Usage : python tools/studio/lod_compare_planche.py   ->  art/preview/carte_lods/planche_lod.png
Colonnes : plein près, LOD1 près, plein loin, LOD1 loin. Lignes : arbre, maison.
"""
from pathlib import Path
from PIL import Image

DOSSIER = Path(__file__).resolve().parent.parent.parent / "art" / "preview" / "carte_lods"
LIGNES = ["Arbre_frene_01", "sylvestres_maison"]
COLONNES = [("plein", "pres"), ("lod1", "pres"), ("plein", "loin"), ("lod1", "loin")]
TAILLE = 512

planche = Image.new("RGB", (TAILLE * len(COLONNES), TAILLE * len(LIGNES)))
for r, nom in enumerate(LIGNES):
    for c, (version, vue) in enumerate(COLONNES):
        planche.paste(Image.open(DOSSIER / f"{nom}_{version}_{vue}.png").convert("RGB"), (c * TAILLE, r * TAILLE))
planche.save(DOSSIER / "planche_lod.png")
print(DOSSIER / "planche_lod.png")
