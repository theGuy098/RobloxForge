#!/usr/bin/env python3
"""Mesure les polices installées avec Roblox Studio et écrit leurs largeurs dans polices.json.

Usage : python tools/interface/extraire_polices.py
Seules les largeurs (pour 1000 de hauteur de ligne) sont gardées : aucun fichier de police n'entre dans le dépôt.
"""
import glob
import json
import os
import sys

from fontTools.ttLib import TTFont

FILES = {  # Enum.Font -> fichier installé avec Studio
    "Fondamento": "Fondamento-Regular.ttf",
    "SourceSansSemibold": "SourceSansPro-Semibold.ttf",
    "SourceSans": "SourceSansPro-Regular.ttf",
    "SourceSansBold": "SourceSansPro-Bold.ttf",
    "Gotham": "Montserrat-Regular.ttf",
    "GothamMedium": "Montserrat-Medium.ttf",
    "GothamBold": "Montserrat-Bold.ttf",
    "FredokaOne": "FredokaOne-Regular.ttf",
    "Merriweather": "Merriweather-Regular.ttf",
    "Code": "Inconsolata-Regular.ttf",
}
RANGES = [(32, 127), (160, 384), (0x2010, 0x2040), (0x20AC, 0x20AD), (0x2190, 0x2194), (0x25A0, 0x2700)]


def folder():
    for path in sorted(glob.glob(os.path.expandvars(r"%LOCALAPPDATA%\Roblox\Versions\version-*\content\fonts")),
                       key=os.path.getmtime, reverse=True):
        if os.path.exists(os.path.join(path, "Fondamento-Regular.ttf")):
            return path
    sys.exit("Studio introuvable : polices absentes")


def main():
    base, out = folder(), {}
    for name, file in FILES.items():
        font = TTFont(os.path.join(base, file))
        hhea, cmap, hmtx = font["hhea"], font.getBestCmap(), font["hmtx"]
        line = hhea.ascent - hhea.descent
        widths = {str(c): round(hmtx[cmap[c]][0] * 1000 / line, 1)
                  for a, b in RANGES for c in range(a, b) if c in cmap}
        out[name] = {"widths": widths, "missing": round(sum(widths.values()) / len(widths), 1)}
        print(name, line, font["head"].unitsPerEm, hhea.lineGap, len(widths))
    target = os.path.join(os.path.dirname(os.path.abspath(__file__)), "polices.json")
    with open(target, "w", encoding="utf-8", newline="") as f:
        json.dump(out, f, separators=(",", ":"))


if __name__ == "__main__":
    main()
