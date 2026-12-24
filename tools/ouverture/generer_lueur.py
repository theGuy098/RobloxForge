"""Texture du halo du ciel fendu : bande douce en travers, uniforme en long (elle se répète sans couture).

Usage : python tools/ouverture/generer_lueur.py -> art/export/ouverture/lueur_fente_128x32.png
Blanc pur, seule la transparence varie : la couleur vient du Beam. À envoyer par le pilote, puis coller l'identifiant
dans CielFenduData.halo.texture.
"""
from pathlib import Path

import numpy as np
from PIL import Image

HAUT, LONG = 128, 32  # en travers, en long (pixels)


def main():
    y = np.linspace(-1, 1, HAUT)
    # Coeur serré et longue traîne : un trait de lumière dans la brume, sans bord visible.
    profil = 0.55 * np.exp(-((y / 0.16) ** 2)) + 0.45 * np.exp(-((y / 0.42) ** 2))
    profil *= np.clip((1 - np.abs(y)) / 0.15, 0, 1)
    alpha = np.repeat((profil[:, None] * 255).round().astype(np.uint8), LONG, axis=1)
    image = np.dstack([np.full_like(alpha, 255)] * 3 + [alpha])
    cible = Path(__file__).resolve().parents[2] / "art/export/ouverture/lueur_fente_128x32.png"
    Image.fromarray(image, "RGBA").save(cible, optimize=True)
    print(cible, cible.stat().st_size, "octets")


if __name__ == "__main__":
    main()
