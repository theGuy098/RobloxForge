"""Planche unique de rameaux, en niveaux de gris avec transparence, dessinée par code : 4 x 4 cases.

Chaque case est un bouquet de feuilles isolées : arrière-plan sombre, premier plan clair, ombre fine sous chaque
feuille, base sombre et pointe claire, moitiés de tons différents (pli de la feuille). La couleur vient du jeu.
"""
import math
import random
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

# case de chaque type de feuillage (ligne par ligne)
CELLULES = {
    "erable": [0, 1], "chene": [2, 3], "ovale": [4], "bouleau": [5], "frene": [6], "noyer": [7],
    "chataignier": [8], "peuplier": [9], "saule": [10, 11], "sapin": [12, 13], "pin": [14], "fleur": [15],
}
GRILLE = 4


def _dents(larg, n, pointe=1.0, creux=0.82, bas=0.30):
    """Demi-contour ovale denté : largeur maximale à `bas`, n dents."""
    out = [(0, 0)]
    for i in range(1, 2 * n):
        t = i / (2 * n)
        w = larg * math.sin(math.pi * t ** (math.log(0.5) / math.log(bas))) ** 0.85
        out.append((w * (1.0 if i % 2 else creux), t * pointe - (0.0 if i % 2 else 0.015)))
    return out + [(0, pointe)]


# demi-contours droits : base en (0, 0), pointe en (0, 1)
DEMI = {
    "erable": [(0, 0), (0.09, 0.10), (0.42, 0.02), (0.27, 0.27), (0.40, 0.40), (0.66, 0.62), (0.40, 0.62), (0.18, 0.55), (0.20, 0.74), (0, 1)],
    "chene": [(0, 0), (0.05, 0.10), (0.17, 0.16), (0.20, 0.24), (0.10, 0.30), (0.26, 0.36), (0.31, 0.46), (0.15, 0.51), (0.32, 0.60), (0.35, 0.71), (0.18, 0.74), (0.24, 0.85), (0.15, 0.95), (0, 1)],
    "ovale": _dents(0.34, 5, bas=0.42),
    "bouleau": _dents(0.40, 5, creux=0.76, bas=0.34),
    "chataignier": _dents(0.23, 8, creux=0.70, bas=0.50),
    "peuplier": [(0, 0.06), (0.24, 0.00), (0.44, 0.14), (0.42, 0.30), (0.28, 0.52), (0.13, 0.76), (0, 1)],
    "foliole": _dents(0.27, 3, creux=0.95, bas=0.45),
    "lame": [(0, 0), (0.07, 0.22), (0.09, 0.48), (0.05, 0.80), (0, 1)],
    "aiguille": [(0, 0), (0.032, 0.10), (0.036, 0.70), (0, 1)],
    "petale": [(0, 0), (0.16, 0.30), (0.36, 0.66), (0.30, 0.92), (0.08, 0.99), (0, 0.90)],
}


def contour(forme):
    d = DEMI[forme]
    fin = d[1:-1] if d[-1][0] == 0 else d[1:]
    return d + [(-x, y) for x, y in reversed(fin)]


def poser_feuille(img, forme, x, y, a, t, ton, ss, ombre=0.30):
    """Pose une feuille dans l'image (H, W, 2 : gris 0 à 1, alpha 0 à 1). a : 0 = pointe en haut ; t : longueur."""
    H, W = img.shape[:2]
    ca, sa = math.cos(a), math.sin(a)
    pts = [(x + (u * ca + v * sa) * t, y + (u * sa - v * ca) * t) for u, v in contour(forme)]
    m_ = 7 * ss
    x0, y0 = max(0, int(min(p[0] for p in pts)) - m_), max(0, int(min(p[1] for p in pts)) - m_)
    x1, y1 = min(W, int(max(p[0] for p in pts)) + m_), min(H, int(max(p[1] for p in pts)) + m_)
    if x1 <= x0 or y1 <= y0:
        return
    m = Image.new("L", (x1 - x0, y1 - y0), 0)
    ImageDraw.Draw(m).polygon([(px - x0, py - y0) for px, py in pts], fill=255)
    vue = img[y0:y1, x0:x1]
    if ombre:  # ombre portée fine : détache la feuille de celles de dessous
        om = np.asarray(m.filter(ImageFilter.GaussianBlur(3 * ss))).astype(np.float32) / 255
        vue[..., 0] *= 1 - ombre * np.clip(om * 1.5, 0, 1) * (vue[..., 1] > 0)
    k = np.asarray(m) > 127
    yy, xx = np.mgrid[y0:y1, x0:x1]
    u, v = ((xx - x) * ca + (yy - y) * sa) / t, ((xx - x) * sa - (yy - y) * ca) / t
    g = ton * (0.82 + 0.18 * np.clip(np.hypot(u, v) / 0.85, 0, 1)) * np.where(u > 0, 1.0, 0.90)
    vue[..., 0][k] = np.clip(g, 0, 1)[k]
    vue[..., 1][k] = 1


def tige(img, p, q, larg, ton):
    H, W = img.shape[:2]
    m = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m).line([p, q], fill=255, width=max(1, int(larg)))
    k = np.asarray(m) > 127
    img[..., 0][k], img[..., 1][k] = ton, 1


def bouquet(img, forme, rng, ss, taille=1.0):
    """Rosette : feuilles vers le haut et les côtés, quelques-unes vers le bas pour cacher l'attache."""
    T = img.shape[0]
    c = T / 2
    for ecart, n, t, ton, ouv in ((0.17, 7, 0.34, 0.84, 2.7), (0.09, 5, 0.35, 0.92, 2.0), (0.01, 4, 0.36, 0.97, 1.4), (-0.06, 2, 0.36, 1.0, 0.5)):
        for i in rng.sample(range(n), n):
            a = (i / (n - 1) * 2 - 1) * ouv + rng.uniform(-0.16, 0.16)
            q = ecart * T * rng.uniform(0.75, 1.1)
            poser_feuille(img, forme, c + math.sin(a) * q, c + 0.04 * T - math.cos(a) * q, a, T * t * taille * rng.uniform(0.88, 1.08) * (0.88 if abs(a) > 1.6 else 1), ton * rng.uniform(0.9, 1.0), ss)


def etroites(img, forme, rng, ss, t0=0.40, n0=11):
    """Bouquet de feuilles étroites (châtaignier, chêne) : plus nombreuses, en gerbe."""
    T = img.shape[0]
    c = T / 2
    for ecart, n, t, ton, ouv in ((0.09, n0, t0, 0.82, 2.8), (0.05, n0 - 3, t0, 0.91, 2.2), (0.01, n0 - 5, t0, 0.97, 1.5), (-0.03, 3, t0 * 0.95, 1.0, 0.7)):
        for i in rng.sample(range(n), n):
            a = (i / (n - 1) * 2 - 1) * ouv + rng.uniform(-0.13, 0.13)
            q = ecart * T
            poser_feuille(img, forme, c + math.sin(a) * q, c + 0.03 * T - math.cos(a) * q, a, T * t * rng.uniform(0.85, 1.05), ton * rng.uniform(0.9, 1.0), ss)


def composees(img, paires, larg, rng, ss, ech=1.0):
    """Feuilles composées (frêne, noyer) : folioles de part et d'autre d'une nervure."""
    T = img.shape[0]
    c = T / 2
    larg *= ech
    for n, ton, ouv, L in ((8, 0.82, 2.8, 0.45), (5, 0.92, 2.0, 0.44), (3, 1.0, 0.9, 0.42)):
        for i in rng.sample(range(n), n):
            a = (i / (n - 1) * 2 - 1) * ouv + rng.uniform(-0.12, 0.12)
            dx, dy = math.sin(a) * ech, -math.cos(a) * ech
            for j in range(paires):
                k = 0.22 + 0.62 * j / (paires - 1)
                for s in (-1, 1):
                    poser_feuille(img, "foliole", c + dx * L * T * k, c + dy * L * T * k, a + s * 0.95, T * larg * (1.05 - 0.25 * k), ton * rng.uniform(0.9, 1.0), ss, 0.22)
            poser_feuille(img, "foliole", c + dx * L * T * 0.84, c + dy * L * T * 0.84, a, T * larg, ton, ss, 0.22)


def rideau(img, rng, ss):
    """Rameaux tombants du saule : trois lanières du haut au bas de la case."""
    T = img.shape[0]
    for x0, ton in ((0.27, 0.84), (0.73, 0.88), (0.50, 1.0)):
        ph, fin = rng.uniform(0, 6), rng.uniform(0.80, 0.97)
        axe = lambda k: T * (x0 + 0.035 * math.sin(ph + 4 * k))
        for i in range(12):
            tige(img, (axe(i / 12 * fin), T * i / 12 * fin), (axe((i + 1) / 12 * fin), T * (i + 1) / 12 * fin), T * 0.006, ton * 0.7)
        for i in range(30):
            k = i / 29 * fin * 0.86
            s = 1 if i % 2 else -1
            poser_feuille(img, "lame", axe(k), T * k, math.pi + s * rng.uniform(0.30, 0.62), T * rng.uniform(0.17, 0.23), ton * rng.uniform(0.86, 1.0), ss, 0.22)


def ramure(img, rng, ss):
    """Branche de sapin : axe central, rameaux latéraux écartés, aiguilles fines bien séparées. Pointe en haut."""
    T = img.shape[0]
    axes = [((0.5, 0.99), (0.5, 0.07), 1.0)]
    for i in range(7):
        k = 0.12 + 0.76 * i / 6
        L = 0.40 * (1 - k) ** 0.7 + 0.08
        for s in (-1, 1):
            a = s * rng.uniform(0.78, 0.98)
            y = 0.97 - 0.88 * k + (0.03 if s > 0 else 0)
            axes.append(((0.5, y), (0.5 + math.sin(a) * L, y - math.cos(a) * L), 0.80 + 0.14 * k))
    for (x0, y0), (x1, y1), ton in sorted(axes, key=lambda q: q[2]):
        L = math.hypot(x1 - x0, y1 - y0)
        dirr = math.atan2(x1 - x0, y0 - y1)
        tige(img, (T * x0, T * y0), (T * x1, T * y1), T * 0.011, 0.50)
        n = max(7, int(L / 0.0135))
        for i in range(n):
            k = i / (n - 1)
            for s in (-1, 1):
                poser_feuille(img, "aiguille", T * (x0 + (x1 - x0) * k), T * (y0 + (y1 - y0) * k), dirr + s * (0.85 - 0.45 * k) + rng.uniform(-0.07, 0.07), T * 0.088 * (1 - 0.22 * k), ton * rng.uniform(0.78, 1.0), ss, 0.10)
        poser_feuille(img, "aiguille", T * x1, T * y1, dirr, T * 0.07, ton, ss, 0)


def houppe(img, rng, ss):
    """Houppes d'aiguilles de pin."""
    T = img.shape[0]
    for cx, cy, r, ton, n in ((0.30, 0.60, 0.30, 0.80, 62), (0.70, 0.60, 0.30, 0.84, 62), (0.5, 0.34, 0.31, 0.90, 66), (0.5, 0.60, 0.36, 1.0, 78)):
        for i in range(n):
            a = -2.6 + 5.2 * i / (n - 1) + rng.uniform(-0.06, 0.06)
            poser_feuille(img, "aiguille", T * cx, T * cy, a, T * r * rng.uniform(0.82, 1.05), ton * rng.uniform(0.78, 1.0), ss, 0.12)


def fleurs(img, rng, ss):
    T = img.shape[0]
    pts = [(0.5 + 0.33 * math.cos(i * 2.4) * math.sqrt(i / 15), 0.5 + 0.33 * math.sin(i * 2.4) * math.sqrt(i / 15)) for i in range(16)]
    for i, (x, y) in enumerate(reversed(pts)):
        r, d = rng.uniform(0.115, 0.15), rng.uniform(0, 6)
        for j in range(5):
            poser_feuille(img, "petale", T * x, T * y, d + j * 1.2566, T * r, (0.88 + 0.12 * i / 15) * rng.uniform(0.95, 1.0), ss, 0.16)
        for j in range(5):
            poser_feuille(img, "lame", T * x, T * y, d + 0.6 + j * 1.2566, T * r * 0.5, 0.72, ss, 0)


DESSINS = {
    "erable": lambda i, r, s: bouquet(i, "erable", r, s), "chene": lambda i, r, s: etroites(i, "chene", r, s, 0.42, 10),
    "ovale": lambda i, r, s: bouquet(i, "ovale", r, s), "bouleau": lambda i, r, s: bouquet(i, "bouleau", r, s, 0.86),
    "frene": lambda i, r, s: composees(i, 5, 0.155, r, s, 0.94), "noyer": lambda i, r, s: composees(i, 3, 0.235, r, s, 0.82),
    "chataignier": lambda i, r, s: etroites(i, "chataignier", r, s, 0.44, 11), "peuplier": lambda i, r, s: bouquet(i, "peuplier", r, s, 0.92),
    "saule": rideau, "sapin": ramure, "pin": houppe, "fleur": fleurs,
}


def planche(chemin, cote=2048, ss=2, graine=7):
    c = cote * ss // GRILLE
    rouge = np.zeros((cote * ss, cote * ss, 2), np.float32)
    for nom, cases in CELLULES.items():
        for j, n in enumerate(cases):
            img = np.zeros((c, c, 2), np.float32)
            DESSINS[nom](img, random.Random(graine * 100 + n), ss)
            b = 2 * ss  # marge vide : une case ne déborde pas sur sa voisine
            if nom != "saule":
                img[:b, :, 1] = img[-b:, :, 1] = 0
            img[:, :b, 1] = img[:, -b:, 1] = 0
            rouge[n // GRILLE * c : (n // GRILLE + 1) * c, n % GRILLE * c : (n % GRILLE + 1) * c] = img
    g, a = rouge[..., 0], rouge[..., 1]
    # gris étendu sous la transparence : pas de liseré noir aux niveaux de détail lointains
    flou = lambda z: np.asarray(Image.fromarray((z * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(10 * ss))).astype(np.float32)
    fg, fa = flou(g * a), flou(a)
    g = np.where(a > 0, g * 255, np.where(fa > 8, fg / np.maximum(fa, 1) * 255, 210))
    petit = lambda z: Image.fromarray(np.clip(z, 0, 255).astype(np.uint8)).resize((cote, cote), Image.LANCZOS)
    G, A = petit(g), petit(a * 255)
    Image.merge("RGBA", (G, G, G, A)).save(chemin, optimize=True)


if __name__ == "__main__":
    planche(sys.argv[1])
