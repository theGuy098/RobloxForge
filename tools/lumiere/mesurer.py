"""Mesure les couleurs d'une image par zones nommees : cible des references, puis comparaison des captures.

Usage : python tools/lumiere/mesurer.py image [zones.json cle]  (sans zones : statistiques globales seulement)
Une zone est [x0, y0, x1, y1] en fraction de l'image. Sortie : RGB median, luminance, saturation HSV.
"""
import json
import sys

import numpy as np
from PIL import Image


def luma(a):
    return a @ np.array([0.2126, 0.7152, 0.0722])


def stats(a):
    med = np.median(a.reshape(-1, 3), axis=0)
    hi, lo = a.max(axis=-1), a.min(axis=-1)
    sat = float(np.mean((hi - lo) / np.maximum(hi, 1)))
    return [int(v) for v in med], float(luma(a).mean()), sat


def mesurer(chemin, zones=None):
    im = np.asarray(Image.open(chemin).convert("RGB")).astype(float)
    h, w = im.shape[:2]
    l = luma(im)
    p5, p50, p95 = np.percentile(l, [5, 50, 95])
    print(f"{chemin} {w}x{h}")
    print(
        f"  global RGB {stats(im)[0]} luma moy {l.mean():.0f} p5 {p5:.0f} p50 {p50:.0f} p95 {p95:.0f}"
        f" rapport {p95 / max(p5, 1):.1f} sat {stats(im)[2]:.2f} crame {np.mean(l > 245) * 100:.1f}% bouche {np.mean(l < 8) * 100:.1f}%"
    )
    for nom, (x0, y0, x1, y1) in (zones or {}).items():
        rgb, lu, sat = stats(im[int(y0 * h) : int(y1 * h) + 1, int(x0 * w) : int(x1 * w) + 1])
        print(f"  {nom:16s} {str(rgb):18s} luma {lu:5.0f} sat {sat:.2f}")


if __name__ == "__main__":
    zones = None
    if len(sys.argv) > 3:
        with open(sys.argv[2], encoding="utf-8") as f:
            zones = json.load(f)[sys.argv[3]]
    mesurer(sys.argv[1], zones)
