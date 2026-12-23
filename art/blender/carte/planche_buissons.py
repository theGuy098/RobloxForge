"""Planche de rameaux des BUISSONS (technique cartes d'arbres_premium) : 4 x 4 cellules en gris + transparence.

Ligne 0 : houx (4 rameaux)            ligne 1 : feuilles composees d'eglantier (4)
Ligne 2 : aiguilles de bruyere (2) + epis de fleurs (2)    ligne 3 : grappes de baies (2) + fleurs a 5 petales (2)
Usage : python planche_buissons.py <sortie.png>
"""
import math
import os
import random
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "arbres_premium"))
import planche_feuilles as PF  # noqa: E402

PF.DEMI["houx"] = [(0, 0), (0.10, 0.07), (0.30, 0.13), (0.25, 0.20), (0.40, 0.29), (0.22, 0.34), (0.38, 0.49), (0.20, 0.54), (0.30, 0.70), (0.12, 0.79), (0, 1)]
PF.DEMI["foliole"] = [(0, 0), (0.10, 0.07), (0.22, 0.17), (0.26, 0.24), (0.30, 0.40), (0.25, 0.52), (0.24, 0.60), (0.15, 0.80), (0.07, 0.92), (0, 1)]
PF.DEMI["aiguille"] = [(0, 0), (0.06, 0.25), (0.05, 0.75), (0, 1)]
PF.DEMI["ovale"] = [(0, 0), (0.18, 0.12), (0.30, 0.38), (0.26, 0.66), (0.12, 0.90), (0, 1)]


def vide(S):
    return np.zeros((S, S, 2))


def trait(img, p0, p1, w, ton):
    H, W = img.shape[:2]
    m = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m).line([p0, p1], fill=255, width=max(1, int(w)))
    k = np.asarray(m) > 127
    img[..., 0][k] = ton
    img[..., 1][k] = 1


def disque(img, x, y, r, ton, bord=None):
    H, W = img.shape[:2]
    m = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m).ellipse([x - r, y - r, x + r, y + r], fill=255)
    k = np.asarray(m) > 127
    yy, xx = np.mgrid[0:H, 0:W]
    d = np.hypot(xx - x, yy - y) / max(r, 1)
    g = ton * (1.05 - 0.28 * d - 0.10 * ((yy - y) / max(r, 1)))
    if bord is not None:
        g = np.where(d > 0.78, bord, g)
    img[..., 0][k] = np.clip(g, 0, 1)[k]
    img[..., 1][k] = 1


def cell_houx(S, rng, ss):
    return PF.bouquet(S, "houx", rng, ss)


def cell_compose(S, rng, ss):
    img = vide(S)
    c = S / 2
    p0, p1 = (c + rng.uniform(-0.04, 0.04) * S, 0.96 * S), (c + rng.uniform(-0.05, 0.05) * S, 0.10 * S)
    trait(img, p0, p1, 3 * ss, 0.55)
    for f, ton in ((0.30, 0.78), (0.52, 0.88), (0.72, 0.96)):
        y = p0[1] + (p1[1] - p0[1]) * f
        x = p0[0] + (p1[0] - p0[0]) * f
        t = S * (0.31 - 0.07 * f)
        for s in (-1, 1):
            PF.poser_feuille(img, "foliole", x, y, s * rng.uniform(1.05, 1.30), t * rng.uniform(0.9, 1.05), ton, ss)
    PF.poser_feuille(img, "foliole", p1[0], p1[1] + 0.02 * S, rng.uniform(-0.15, 0.15), S * 0.36, 1.0, ss)
    # un second rameau, plus petit, derriere
    PF.poser_feuille(img, "foliole", c, 0.80 * S, rng.uniform(-0.5, -0.3), S * 0.30, 0.74, ss)
    PF.poser_feuille(img, "foliole", c, 0.80 * S, rng.uniform(0.3, 0.5), S * 0.30, 0.78, ss)
    return img


def cell_aiguilles(S, rng, ss):
    img = vide(S)
    c = S / 2
    for i in range(46):
        a = rng.uniform(-1.45, 1.45)
        t = S * rng.uniform(0.30, 0.46)
        ton = rng.uniform(0.70, 1.0)
        PF.poser_feuille(img, "aiguille", c + math.sin(a) * 0.04 * S, 0.62 * S - math.cos(a) * 0.03 * S, a, t, ton, ss)
    for i in range(14):
        a = rng.uniform(2.0, 4.2)
        PF.poser_feuille(img, "aiguille", c, 0.60 * S, a, S * 0.26, 0.62, ss)
    return img


def cell_epis(S, rng, ss):
    img = vide(S)
    for ang, dx in ((-0.30, -0.10), (0.02, 0.0), (0.32, 0.10)):
        x0, y0 = S * (0.5 + dx * 0.4), 0.97 * S
        L = S * rng.uniform(0.72, 0.84)
        x1, y1 = x0 + math.sin(ang) * L, y0 - math.cos(ang) * L
        trait(img, (x0, y0), (x1, y1), 2.5 * ss, 0.55)
        for k in range(14):
            f = 0.12 + 0.88 * k / 13
            x, y = x0 + (x1 - x0) * f, y0 + (y1 - y0) * f
            r = S * (0.052 - 0.020 * f)
            for s in (-1, 1):
                off = s * r * 0.9
                disque(img, x + math.cos(ang) * off, y + math.sin(ang) * off, r, rng.uniform(0.80, 1.0))
        disque(img, x1, y1, S * 0.022, 0.95)
    return img


def cell_baies(S, rng, ss):
    img = vide(S)
    c = S / 2
    for i in range(3):
        a = (i - 1) * 0.55
        trait(img, (c, 0.95 * S), (c + math.sin(a) * 0.30 * S, 0.62 * S - math.cos(a) * 0.12 * S), 3 * ss, 0.5)
    pts = [(0.50, 0.40, 0.13), (0.30, 0.48, 0.115), (0.70, 0.49, 0.115), (0.40, 0.62, 0.105), (0.62, 0.64, 0.10), (0.50, 0.22, 0.11), (0.24, 0.66, 0.08), (0.78, 0.68, 0.08)]
    for x, y, r in pts:
        disque(img, x * S, y * S, r * S, rng.uniform(0.82, 1.0), bord=0.55)
        disque(img, x * S, (y - r * 0.55) * S, r * S * 0.18, 0.45)
    return img


def cell_fleur(S, rng, ss):
    img = vide(S)
    for (cx, cy, R, n) in ((0.5, 0.52, 0.40, 5), (0.82, 0.18, 0.15, 5), (0.15, 0.84, 0.13, 5)):
        ph = rng.uniform(0, 1.2)
        for k in range(n):
            a = ph + k * TAU5
            px, py = cx * S + math.cos(a) * R * S * 0.62, cy * S + math.sin(a) * R * S * 0.62
            H, W = img.shape[:2]
            m = Image.new("L", (W, H), 0)
            d = R * S * 0.36
            e = ImageDraw.Draw(m)
            e.ellipse([px - d, py - d, px + d, py + d], fill=255)
            k_ = np.asarray(m) > 127
            yy, xx = np.mgrid[0:H, 0:W]
            r = np.hypot(xx - cx * S, yy - cy * S) / (R * S)
            img[..., 0][k_] = np.clip(0.98 - 0.30 * (1 - np.clip(r, 0, 1)) + 0.04 * math.sin(k * 3.0), 0, 1)[k_]
            img[..., 1][k_] = 1
        disque(img, cx * S, cy * S, R * S * 0.17, 0.42)
        for k in range(9):
            a = k * 0.7
            disque(img, cx * S + math.cos(a) * R * S * 0.24, cy * S + math.sin(a) * R * S * 0.24, R * S * 0.04, 0.30)
    return img


TAU5 = 2 * math.pi / 5


def planche(chemin, cote=2048, ss=2, graine=11):
    rng = random.Random(graine)
    c = cote * ss // 4
    lignes = [[cell_houx] * 4, [cell_compose] * 4, [cell_aiguilles] * 2 + [cell_epis] * 2, [cell_baies] * 2 + [cell_fleur] * 2]
    img = np.concatenate([np.concatenate([f(c, rng, ss) for f in l], 1) for l in lignes], 0)
    g, a = img[..., 0], img[..., 1]
    fg = np.asarray(Image.fromarray((g * a * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(10 * ss))).astype(float)
    fa = np.asarray(Image.fromarray((a * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(10 * ss))).astype(float)
    g = np.where(a > 0, g * 255, np.where(fa > 2, fg / np.maximum(fa, 1) * 255, 170))
    G = Image.fromarray(np.clip(g, 0, 255).astype(np.uint8)).resize((cote, cote), Image.LANCZOS)
    A = Image.fromarray((a * 255).astype(np.uint8)).resize((cote, cote), Image.LANCZOS)
    Image.merge("RGBA", (G, G, G, A)).save(chemin)


if __name__ == "__main__":
    planche(sys.argv[1])
