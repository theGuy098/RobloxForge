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
                grain(d, px, py, a + s * 0.45, 19 * SS, 6.0 * SS, ton * rng.uniform(0.95, 1.12))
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
    # la teinte multiplie ce gris : on l'éclaircit pour que le blé reste doré et le lin bleu à l'ombre
    r, g, b, a = out.split()
    r, g, b = (c.point(lambda v: int(255 * (v / 255) ** 0.45)) for c in (r, g, b))
    out = Image.merge("RGBA", (r, g, b, a))
    os.makedirs(SORTIE, exist_ok=True)
    out.save(os.path.join(SORTIE, "cultures.png"), optimize=True)


def feuille_chou(d, rng):
    """Grande feuille ronde à bord ondulé ; pied en bas, nervure maîtresse claire et nervures latérales."""
    W = C * SS
    bord = []
    for i in range(96):
        a = i / 96 * math.tau
        k = 1 + 0.035 * math.sin(a * 11) + 0.022 * math.sin(a * 23 + 1)
        x = 0.5 + 0.47 * math.sin(a) * k * (0.80 + 0.20 * max(0.0, math.cos(a)) ** 0.3 if math.cos(a) > -0.3 else 0.80 + 0.6 * math.cos(a) * 0.5)
        y = 0.50 - 0.47 * math.cos(a) * k
        bord.append((W * x, W * min(0.99, y)))
    d.polygon(bord, fill=gris(0.66), outline=gris(0.86), width=9 * SS)
    for i in range(420):  # nuances de la peau
        x, y, r = rng.uniform(0.2, 0.8), rng.uniform(0.15, 0.82), rng.uniform(5, 16) * SS
        d.ellipse([W * x - r, W * y - r, W * x + r, W * y + r], fill=gris(rng.uniform(0.60, 0.73)))
    for k, (y0, lg, a) in enumerate(((0.82, 0.36, 1.05), (0.68, 0.34, 0.90), (0.54, 0.29, 0.80), (0.40, 0.22, 0.65), (0.27, 0.13, 0.5))):
        for s in (-1, 1):
            p = (W * 0.5, W * y0)
            m = (W * (0.5 + s * lg * 0.55 * math.sin(a)), W * (y0 - lg * 0.45 * math.cos(a)))
            q = (W * (0.5 + s * lg * math.sin(a)), W * (y0 - lg * 0.95 * math.cos(a) - 0.05))
            d.line([p, m], fill=gris(0.93), width=int((9 - k) * SS), joint="curve")
            d.line([m, q], fill=gris(0.86), width=int(max(2, 6 - k) * SS))
    d.polygon([(W * 0.455, W), (W * 0.545, W), (W * 0.507, W * 0.10), (W * 0.493, W * 0.10)], fill=gris(0.97))


def grappe(d, rng):
    """Grappe de petits grains ronds, queue en haut, pointe en bas."""
    W = C * SS
    d.line([(W * 0.5, 0), (W * 0.5, W * 0.14)], fill=gris(0.5), width=16 * SS)
    r = W * 0.085
    grains = []
    for j, n in enumerate((3, 5, 5, 4, 4, 3, 2, 1)):
        for i in range(n):
            x = 0.5 + (i - (n - 1) / 2) * 0.148 + rng.uniform(-0.03, 0.03)
            y = 0.17 + j * 0.105 + rng.uniform(-0.025, 0.025)
            grains.append((W * x, W * y))
    rng.shuffle(grains)
    for x, y in grains:
        t = rng.uniform(0.62, 0.88)
        d.ellipse([x - r, y - r, x + r, y + r], fill=gris(t * 0.55))
        d.ellipse([x - r * 0.86, y - r * 0.9, x + r * 0.7, y + r * 0.66], fill=gris(t))
        d.ellipse([x - r * 0.48, y - r * 0.55, x - r * 0.08, y - r * 0.15], fill=gris(1.0))


def pampre(d, rng):
    """Rameau de vigne clair et ajouré : sarment et feuilles à cinq lobes, pied en bas."""
    W = C * SS
    d.line([(W * 0.5, W), (W * 0.46, W * 0.6), (W * 0.55, W * 0.3), (W * 0.5, W * 0.1)], fill=gris(0.55), width=7 * SS, joint="curve")
    places = [(0.50, 0.13), (0.30, 0.22), (0.70, 0.20), (0.47, 0.34), (0.20, 0.42), (0.74, 0.40), (0.38, 0.52), (0.62, 0.55),
              (0.83, 0.62), (0.17, 0.66), (0.44, 0.71), (0.68, 0.76), (0.28, 0.82), (0.53, 0.86)]
    for x, y in places:
        x, y = W * (x + rng.uniform(-0.03, 0.03)), W * (y + rng.uniform(-0.03, 0.03))
        r, a0, t = W * rng.uniform(0.11, 0.14), rng.uniform(-0.6, 0.6), rng.uniform(0.78, 0.98)
        q = []
        for i in range(40):
            a = i / 40 * math.tau
            k = 0.78 + 0.22 * abs(math.cos(a * 2.5)) ** 0.6 + 0.04 * (i % 2)
            if abs(a - math.pi) < 0.35:
                k *= 0.45
            q.append((x + r * k * math.sin(a + a0), y - r * k * math.cos(a + a0)))
        d.polygon(q, fill=gris(t), outline=gris(t * 0.68), width=3 * SS)
        for b in (-1.9, -0.9, 0.0, 0.9, 1.9):
            d.line([(x, y), (x + r * 0.72 * math.sin(a0 + b), y - r * 0.72 * math.cos(a0 + b))], fill=gris(min(1.0, t * 1.14)), width=3 * SS)


def potager():
    """potager.png : case 0 feuille de chou, case 1 grappe de raisin, case 2 rameau de vigne."""
    out = Image.new("RGBA", (C * 2, C * 2), (170, 170, 170, 0))
    for i, f in enumerate((feuille_chou, grappe, pampre)):
        im = Image.new("RGBA", (C * SS, C * SS), (170, 170, 170, 0))
        f(ImageDraw.Draw(im), random.Random(21 + i))
        out.paste(im.resize((C, C), Image.LANCZOS), (C * (i % 2), C * (i // 2)))
    out.save(os.path.join(SORTIE, "potager.png"), optimize=True)


if __name__ == "__main__":
    main()
    potager()
