"""Part de pixels au canal ecrase (0 ou 255) ou presque noirs, image entiere puis sol (45 % du bas).
Usage : python tools/lumiere/ecretage.py image [image ...]"""
import sys

import numpy as np
from PIL import Image


def part(x):
    noir = x @ np.array([0.2126, 0.7152, 0.0722]) < 12
    return f"canal a 0 : {100 * np.mean(x.min(-1) <= 2):.1f} %, a 255 : {100 * np.mean(x.max(-1) >= 253):.1f} %, noir : {100 * np.mean(noir):.1f} %"


for chemin in sys.argv[1:]:
    a = np.asarray(Image.open(chemin).convert("RGB")).astype(float)
    print(chemin[-24:], "|", part(a), "| sol", part(a[a.shape[0] * 55 // 100 :]))
