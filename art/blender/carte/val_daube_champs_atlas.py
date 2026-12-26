"""Planche de cultures en gris (teinte donnée par la couleur de la pièce), même principe que vegetation/planche2.py.

python3 art/blender/carte/val_daube_champs_atlas.py
Écrit art/export/carte/val_daube_champs/textures/cultures.png (1024 px, 2 x 2 cases, pied des touffes en bas de case).
Cases : 0 blé mûr, 1 tiges de lin, 2 fleurs de lin (mêmes pieds que la case 1), 3 chaume coupé.
"""
import math
import os
import random

from PIL import Image, ImageDraw

SORTIE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "export", "carte", "val_daube_champs", "textures")
C, SS = 512, 3


def gris(v):
    v = int(max(0, min(1, v)) * 255)
    return (v, v, v, 255)


def tige(d, x0, x1, h, ep, ton, bas=1.0):
    """Tige courbe du pied (x0, bas de case) au sommet (x1, h) ; rend les points."""
    pts = []
    for i in range(9):
        t = i / 8
        pts.append((x0 + (x1 - x0) * t * t, C * SS * (bas - h * t)))
    for i in range(8):
        d.line([pts[i], pts[i + 1]], fill=gris(ton * (0.55 + 0.4 * i / 8)), width=max(2, int(ep * SS * (1 - 0.4 * i / 8))))
    return pts


def grain(d, x, y, a, lg, la, ton):
    ca, sa = math.sin(a), -math.cos(a)
    q = [(x, y), (x + ca * lg * 0.5 - sa * la, y + sa * lg * 0.5 + ca * la), (x + ca * lg, y + sa * lg),
         (x + ca * lg * 0.5 + sa * la, y + sa * lg * 0.5 - ca * la)]
    d.polygon(q, fill=gris(ton), outline=gris(ton * 0.6))


def case_ble(d, rng):
    W = C * SS
    for i in range(46):
        x0 = W * rng.uniform(0.10, 0.90)
        x1 = x0 + W * rng.uniform(-0.09, 0.09)
        h = rng.uniform(0.62, 0.90)
        ton = rng.uniform(0.62, 0.95)
        p = tige(d, x0, max(W * 0.05, min(W * 0.95, x1)), h, 4.2, ton)
        # feuille retombante
        if rng.random() < 0.6:
            x, y = p[rng.randrange(2, 5)]
            s = rng.choice((-1, 1))
            d.line([(x, y), (x + s * 26 * SS, y - 26 * SS), (x + s * 46 * SS, y - 8 * SS)], fill=gris(ton * 0.75), width=4 * SS, joint="curve")
        x, y = p[-1]
        a = math.atan2(p[-1][0] - p[-2][0], p[-2][1] - p[-1][1])
        for k in range(6):
            px, py = x + math.sin(a) * k * 9 * SS, y - math.cos(a) * k * 9 * SS
            for s in (-1, 1):
                grain(d, px, py, a + s * 0.45, 17 * SS, 4.4 * SS, ton * rng.uniform(0.95, 1.12))
        for s in (-0.25, 0.05, 0.3):  # barbes
            px, py = x + math.sin(a) * 45 * SS, y - math.cos(a) * 45 * SS
            d.line([(px, py), (px + math.sin(a + s) * 30 * SS, py - math.cos(a + s) * 30 * SS)], fill=gris(ton), width=SS)


def lin(d, df, rng):
    W = C * SS
    for i in range(60):
        x0 = W * rng.uniform(0.08, 0.92)
        x1 = max(W * 0.05, min(W * 0.95, x0 + W * rng.uniform(-0.10, 0.10)))
        h = rng.uniform(0.55, 0.88)
        ton = rng.uniform(0.6, 0.95)
        p = tige(d, x0, x1, h, 3.0, ton)
        for k in range(1, 8):
            x, y = p[k]
            for s in (-1, 1):
                grain(d, x, y, s * rng.uniform(0.5, 0.9), 20 * SS, 2.6 * SS, ton * 0.95)
        if rng.random() < 0.75:
            x, y = p[-1]
            r = rng.uniform(11, 16) * SS
            v = rng.uniform(0.82, 1.0)
            a0 = rng.uniform(0, 6)
            for k in range(5):
                a = a0 + k * math.tau / 5
                cx, cy = x + math.cos(a) * r * 0.6, y + math.sin(a) * r * 0.48
                df.ellipse([cx - r * 0.55, cy - r * 0.45, cx + r * 0.55, cy + r * 0.45], fill=gris(v), outline=gris(v * 0.7))
            df.ellipse([x - r * 0.2, y - r * 0.2, x + r * 0.2, y + r * 0.2], fill=gris(0.55))


def case_chaume(d, rng):
    W = C * SS
    for i in range(120):
        x0 = W * rng.uniform(0.04, 0.96)
        h = rng.uniform(0.35, 0.92)
        ton = rng.uniform(0.55, 1.0)
        x1 = x0 + W * rng.uniform(-0.05, 0.05)
        y1 = W * (1 - h)
        d.line([(x0, W), (x1, y1)], fill=gris(ton), width=rng.randrange(5, 9) * SS)
        d.line([(x1 - 3 * SS, y1), (x1 + 3 * SS, y1)], fill=gris(1.0), width=3 * SS)


def main():
    im = [Image.new("RGBA", (C * SS, C * SS), (170, 170, 170, 0)) for _ in range(4)]
    case_ble(ImageDraw.Draw(im[0]), random.Random(11))
    lin(ImageDraw.Draw(im[1]), ImageDraw.Draw(im[2]), random.Random(12))
    case_chaume(ImageDraw.Draw(im[3]), random.Random(13))
    out = Image.new("RGBA", (C * 2, C * 2), (170, 170, 170, 0))
    for i, x in enumerate(im):
        out.paste(x.resize((C, C), Image.LANCZOS), (C * (i % 2), C * (i // 2)))
    os.makedirs(SORTIE, exist_ok=True)
    out.save(os.path.join(SORTIE, "cultures.png"), optimize=True)


if __name__ == "__main__":
    main()
