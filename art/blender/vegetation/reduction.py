"""Ce que le moteur montre d'une case de planche à distance : réduction de texture, coupure de la transparence, agrandi.

Usage : python reduction.py <planche.png> <sortie.png> <case> ...   (une ligne par case ; réductions 1, 4, 8, 16)
"""
import sys

import numpy as np
from PIL import Image


def vue(case, k, cote=300):
    a = np.asarray(case).astype(np.float32) / 255
    n = a.shape[0] // k
    bloc = lambda z: z[: n * k, : n * k].reshape(n, k, n, k).mean((1, 3))
    g, al = bloc(a[..., 0]), bloc(a[..., 3])
    al = np.clip((al - 0.5) * 3 + 0.5, 0, 1)[..., None]
    img = g[..., None] * np.array([110, 165, 70]) * al + np.array([120, 175, 200]) * (1 - al)
    return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).resize((cote, cote), Image.BICUBIC), al.mean()


if __name__ == "__main__":
    P = Image.open(sys.argv[1]).convert("RGBA")
    c = P.width // 4
    L = [int(v) for v in sys.argv[3:]]
    out = Image.new("RGB", (1200, 300 * len(L)))
    for j, n in enumerate(L):
        z = P.crop((n % 4 * c, n // 4 * c, n % 4 * c + c, n // 4 * c + c))
        for i, k in enumerate((1, 4, 8, 16)):
            im, cov = vue(z, k)
            out.paste(im, (300 * i, 300 * j))
            print(n, "réduction", k, "plein %.2f" % cov)
    out.save(sys.argv[2])
