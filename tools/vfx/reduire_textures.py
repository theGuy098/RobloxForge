#!/usr/bin/env python3
"""Versions réduites des textures d'effets pour téléphone (les originaux ne sont jamais touchés).

Pour chaque PNG de art/vfx/textures, mesure ce que coûte une réduction (réduit, puis ré-agrandit
à la taille d'origine, et compare le canal alpha, qui porte la forme : les couleurs sont
blanches, teintées par le jeu). Une taille est « invisible » quand l'écart moyen reste sous
SEUIL_MOYEN et l'écart maximal sous SEUIL_MAX. La taille retenue est la plus petite taille
invisible ; une texture qui change à 256 reste à 512, et les originaux de 1024 sont bornés à
PLAFOND_MAX (512).

Usage :
  python tools/vfx/reduire_textures.py            # tableau de mesures seulement
  python tools/vfx/reduire_textures.py --ecrire   # écrit art/vfx/textures_mobile/*.png

Rien n'est envoyé à Roblox ici : l'envoi attend l'accord de l'utilisateur.
"""
from __future__ import annotations

import argparse
import pathlib
import sys

import numpy as np
from PIL import Image

RACINE = pathlib.Path(__file__).resolve().parents[2]
SOURCE = RACINE / "art" / "vfx" / "textures"
SORTIE = RACINE / "art" / "vfx" / "textures_mobile"

TAILLES = (64, 128, 256, 512, 1024)
SEUIL_MOYEN = 0.006  # écart moyen d'alpha (0 à 1) sous lequel l'oeil ne voit rien
SEUIL_MAX = 0.12  # écart maximal d'alpha : un bord un peu plus doux reste invisible en jeu
PLANCHER = 128  # un éclat affiché grand sur téléphone ne descend pas sous 128 px
# Les éclairs sont dessinés à la verticale ; un Beam étire la texture le long de sa longueur, donc
# leur version mobile est pivotée d'un quart de tour (l'original reste vertical).
PIVOTEES = {"lightning_a", "lightning_b", "lightning_c"}
PLAFOND_MAX = 512  # aucune texture envoyée ne dépasse cette taille (planches et cercle magique)


def ecart(image: Image.Image, taille: int) -> tuple[float, float]:
    origine = image.size[0]
    if taille >= origine:
        return 0.0, 0.0
    petit = image.resize((taille, taille), Image.LANCZOS)
    retour = petit.resize((origine, origine), Image.LANCZOS)
    a = np.asarray(image.getchannel("A"), dtype=np.float32) / 255.0
    b = np.asarray(retour.getchannel("A"), dtype=np.float32) / 255.0
    d = np.abs(a - b)
    return float(d.mean()), float(d.max())


def choisir(nom: str, image: Image.Image) -> tuple[int, dict[int, tuple[float, float]]]:
    mesures = {t: ecart(image, t) for t in TAILLES if t <= image.size[0]}
    retenue = image.size[0]
    for t in sorted(mesures):
        moyen, maxi = mesures[t]
        if moyen <= SEUIL_MOYEN and maxi <= SEUIL_MAX:
            retenue = t
            break
    # Les planches 1024 sont bornées : une case de 128 px suffit à la distance où on les voit.
    retenue = max(retenue, min(PLANCHER, image.size[0]))
    return min(retenue, PLAFOND_MAX, image.size[0]), mesures


def main() -> int:
    parseur = argparse.ArgumentParser()
    parseur.add_argument("--ecrire", action="store_true")
    options = parseur.parse_args()
    total_avant = total_apres = 0
    print(f"{'texture':24} {'origine':>8} {'retenue':>8}  écart moyen/max à la taille retenue")
    if options.ecrire:
        SORTIE.mkdir(parents=True, exist_ok=True)
    for chemin in sorted(SOURCE.glob("*.png")):
        image = Image.open(chemin).convert("RGBA")
        taille, mesures = choisir(chemin.stem, image)
        moyen, maxi = mesures.get(taille, (0.0, 0.0))
        total_avant += image.size[0] ** 2 * 4
        total_apres += taille**2 * 4
        print(f"{chemin.stem:24} {image.size[0]:>8} {taille:>8}  {moyen:.4f} / {maxi:.3f}")
        if options.ecrire:
            sortie = image if taille == image.size[0] else image.resize((taille, taille), Image.LANCZOS)
            if chemin.stem in PIVOTEES:
                sortie = sortie.transpose(Image.ROTATE_90)
            sortie.save(SORTIE / chemin.name, optimize=True)
    print(f"mémoire GPU non compressée (RGBA8) : {total_avant / 2**20:.2f} Mo -> {total_apres / 2**20:.2f} Mo")
    return 0


if __name__ == "__main__":
    sys.exit(main())
