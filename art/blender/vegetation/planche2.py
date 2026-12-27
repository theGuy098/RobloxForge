"""Planche de rameaux n° 2 et planche d'écorces, dessinées par code en gris (la teinte vient de ColorationArbres.lua).

Chaque case montre un vrai rameau : axe, rameaux latéraux, feuilles petites (0,5 stud en jeu) attachées par un pétiole,
quelques trous. Les cases « masse » portent beaucoup de feuilles plus petites : elles servent aux versions moyenne et loin.
Usage : python planche2.py <dossier de sortie>
"""
import math
import os
import random
import sys

import numpy as np
from PIL import Image, ImageFilter

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "arbres_premium"))
import planche_feuilles as pf  # noqa: E402

GRILLE = 4
CASES = {
    "erable": [0, 1], "erable_jeune": [2], "erable_masse": [3],
    "saule": [4, 5], "saule_jeune": [6], "saule_masse": [7],
    "sapin": [8, 9], "sapin_jeune": [10], "sapin_masse": [11],
    "noisetier": [12], "aubepine": [13], "aubepine_fleur": [14], "arbuste_masse": [15],
}
# carré plein au coin d'une case : les vraies feuilles en géométrie y lisent un gris uni ; les cartes l'évitent (MARGE)
PLEIN = (1 - 8 / 2048, 1 - 8 / 2048)
MARGE = {15: 0.0120}
# seconde planche (rameaux_b.png) : essences du Val d'Aube ; numéros décalés de 100
CASES |= {
    "chene": [100], "chene_masse": [101], "chataignier": [102], "chataignier_masse": [103], "ovale": [104], "ovale_masse": [105],
    "cerisier_fleur": [106], "peuplier": [107], "peuplier_masse": [108], "frene": [109], "frene_masse": [110],
    "bouleau": [111], "bouleau_masse": [112], "noyer": [113], "noyer_masse": [114], "orme": [115],
}
MARGE[115] = 0.0120
COMPOSEES = {"c_frene": (4, 0.34, 0.95), "c_noyer": (3, 0.46, 1.0)}  # paires de folioles, longueur d'une foliole, écart
pf.DEMI["aiguille2"] = [(0, 0), (0.055, 0.12), (0.060, 0.62), (0, 1)]
pf.DEMI["noisetier"] = pf._dents(0.42, 6, creux=0.86, bas=0.52)
pf.DEMI["aubepine"] = [(0, 0), (0.06, 0.18), (0.30, 0.24), (0.20, 0.40), (0.36, 0.52), (0.20, 0.62), (0.26, 0.80), (0.10, 0.84), (0, 1)]


def feuille(img, forme, x, y, a, t, ton, ss):
    if forme in COMPOSEES:  # folioles de part et d'autre d'une nervure
        paires, part, ecart = COMPOSEES[forme]
        dx, dy = math.sin(a), -math.cos(a)
        pf.tige(img, (x, y), (x + dx * t * 0.8, y + dy * t * 0.8), max(1, t * 0.03), ton * 0.55)
        for j in range(paires):
            k = 0.18 + 0.60 * j / (paires - 1)
            for s in (-1, 1):
                pf.poser_feuille(img, "foliole", x + dx * t * k, y + dy * t * k, a + s * ecart, t * part, ton * (0.93 if s < 0 else 1.0), ss, 0.3)
        pf.poser_feuille(img, "foliole", x + dx * t * 0.74, y + dy * t * 0.74, a, t * part, ton, ss, 0.3)
        return
    pf.poser_feuille(img, forme, x, y, a, t, ton, ss, 0.34)
    # nervure claire : la feuille se lit une à une de près
    ca, sa = math.sin(a), -math.cos(a)
    pf.tige(img, (x + ca * t * 0.05, y + sa * t * 0.05), (x + ca * t * 0.78, y + sa * t * 0.78), max(1, t * 0.022), min(1.0, ton * 1.16))


def rameau(img, forme, rng, ss, taille, noeuds, lateraux, ouvert=0.95, clair=1.0, vide=0.06, bois=0.42):
    """Axe montant légèrement courbe ; feuilles par paires ; rameaux latéraux plus courts vers la pointe."""
    T = img.shape[0]
    axes = []
    ph = rng.uniform(-0.10, 0.10)
    axe = lambda k: (0.5 + ph * math.sin(k * 3.0), 0.99 - 0.86 * k)
    for i in range(lateraux):
        k = 0.10 + 0.66 * i / max(1, lateraux - 1)
        s = 1 if (i % 2) else -1
        axes.append((axe(k), s * rng.uniform(0.70, 1.25), 0.50 * (1 - 0.50 * k) * rng.uniform(0.55, 1.12), 0.72 + 0.20 * k, max(2, round(noeuds * 0.62))))
    dessin = []
    for (x0, y0), a, L, ton, n in axes:
        courbe = lambda k, x0=x0, y0=y0, a=a, L=L: (x0 + math.sin(a * (1 - 0.25 * k)) * L * k, y0 - math.cos(a * (1 - 0.25 * k)) * L * k)
        dessin.append((ton, courbe, a, L, n))
    dessin.append((1.0, axe, 0.0, 0.86, noeuds))
    for ton, c, a0, L, n in dessin:
        for j in range(8):
            p, q = c(j / 8), c((j + 1) / 8)
            pf.tige(img, (p[0] * T, p[1] * T), (q[0] * T, q[1] * T), T * 0.010 * (1.25 - 0.7 * j / 8), bois)
        for passe, (dt, gr) in enumerate(((0.72, 0.90), (1.0, 1.0))):  # une couche de dessous, une de dessus
            for j in range(n):
                k = (j + 0.6 + 0.35 * passe) / n
                if k > 1:
                    continue
                x, y = c(k)
                for s in (-1, 1):
                    if rng.random() < vide:
                        continue
                    a = a0 + s * ouvert * rng.uniform(0.75, 1.30) * (1.15 - 0.4 * k)
                    pet = T * 0.022
                    feuille(img, forme, x * T + math.sin(a) * pet, y * T - math.cos(a) * pet, a + s * rng.uniform(-0.1, 0.25), T * taille * gr * rng.uniform(0.70, 1.15) * (1 - 0.18 * k), ton * dt * clair * rng.uniform(0.66, 1.0), ss)
        x, y = c(1.0)
        feuille(img, forme, x * T, y * T, a0 + rng.uniform(-0.2, 0.2), T * taille * 0.95, min(1, ton * clair), ss)


def masse(img, forme, rng, ss, taille, tiges=6, garni=0.86, ecart=0.95):
    """Branche feuillue vue de loin : tiges, rameaux et ramilles, petites feuilles séparées, vides francs entre les ramilles.

    Le moteur réduit la texture 4 à 16 fois et coupe la transparence à mi-valeur : seuls survivent les vides plus larges que
    les feuilles et un écart de ton fort d'une feuille à sa voisine. Pas d'étoile autour du centre, pas de disque plein."""
    T = img.shape[0]
    ramilles = []  # (origine, angle, longueur, ton)
    a0 = rng.uniform(0, 6.283)
    for i in range(tiges):
        a = a0 + i * 6.283 / tiges + rng.uniform(-0.35, 0.35)
        L = rng.uniform(0.27, 0.37)
        x0, y0 = 0.5 + rng.uniform(-0.08, 0.08), 0.5 + rng.uniform(-0.08, 0.08)
        plie = rng.uniform(-0.5, 0.5)
        axe = lambda k, x0=x0, y0=y0, a=a, L=L, plie=plie: (x0 + math.sin(a + plie * k) * L * k, y0 - math.cos(a + plie * k) * L * k)
        for j in range(8):
            p, q = axe(j / 8), axe((j + 1) / 8)
            pf.tige(img, (p[0] * T, p[1] * T), (q[0] * T, q[1] * T), T * 0.007 * (1.3 - j / 9), 0.30)
        ton = rng.choice((0.78, 0.90, 1.0))
        ramilles.append((axe(0.45), a + plie * 0.7, L * 0.56, ton))
        for j in range(5):
            k, s = 0.10 + 0.19 * j + rng.uniform(-0.03, 0.03), 1 if j % 2 else -1
            ramilles.append((axe(k), a + plie * k + s * rng.uniform(0.6, 1.15), 0.20 * (1.15 - 0.5 * k) * rng.uniform(0.75, 1.2), ton * rng.uniform(0.75, 1.0)))
    ramilles.sort(key=lambda r: r[3])
    pas = taille * 0.50 / garni
    for (x0, y0), a, L, ton in ramilles:
        pf.tige(img, (x0 * T, y0 * T), ((x0 + math.sin(a) * L) * T, (y0 - math.cos(a) * L) * T), T * 0.005, 0.32)
        n = max(3, round(L / pas))
        for passe in (0, 1):  # dessous sombre, puis dessus clair : une feuille se détache toujours de sa voisine
            for j in range(n):
                k = (j + 0.5 * passe + rng.uniform(0.1, 0.5)) / n
                for s in (-1, 1):
                    if rng.random() < 0.16:
                        continue
                    x, y = x0 + math.sin(a) * L * k, y0 - math.cos(a) * L * k
                    b = a + s * ecart * rng.uniform(0.7, 1.45)
                    d = taille * rng.uniform(0.05, 0.40)
                    t = ton * (rng.uniform(0.40, 0.62) if passe == 0 else rng.uniform(0.74, 1.12))
                    feuille(img, forme, (x + math.sin(b) * d) * T, (y - math.cos(b) * d) * T, b + rng.uniform(-0.35, 0.35), T * taille * rng.uniform(0.75, 1.15), min(1.0, t), ss)
        feuille(img, forme, (x0 + math.sin(a) * L) * T, (y0 - math.cos(a) * L) * T, a, T * taille, min(1.0, ton * 1.05), ss)


def lanieres(img, rng, ss, rangs, feuilles, long_, clair=1.0):
    """Rameaux pendants du saule, du haut au bas de la case (la case est étirée 2 fois en hauteur dans le jeu)."""
    T = img.shape[0]
    for x0, ton, fin in rangs:
        ph = rng.uniform(0, 6)
        axe = lambda k: x0 + 0.030 * math.sin(ph + 3.3 * k)
        for i in range(14):
            pf.tige(img, (axe(i / 14 * fin) * T, T * i / 14 * fin), (axe((i + 1) / 14 * fin) * T, T * (i + 1) / 14 * fin), T * 0.006, ton * 0.62)
        for i in range(feuilles):
            k = i / (feuilles - 1) * fin * 0.95
            s = 1 if i % 2 else -1
            a = math.pi + s * rng.uniform(0.35, 0.85)
            feuille(img, "lame", axe(k) * T, T * k, a, T * long_ * rng.uniform(0.75, 1.1), ton * clair * rng.uniform(0.84, 1.0), ss)


def aiguilles(img, rng, ss, lateraux, longueur, clair, pousses):
    """Branche de sapin vue de dessus : axe, rameaux latéraux en arête, aiguilles courtes, pousses claires au bout."""
    T = img.shape[0]
    axes = [((0.5, 0.995), 0.0, 0.93, 1.0)]
    for i in range(lateraux):
        k = 0.05 + 0.80 * i / (lateraux - 1)
        for s in (-1, 1):
            L = (0.44 * (1 - k) ** 0.8 + 0.07) * rng.uniform(0.78, 1.08)
            if rng.random() < 0.05:
                continue
            axes.append(((0.5, 0.995 - 0.93 * k + 0.02 * s), s * rng.uniform(0.82, 1.08), L, 0.74 + 0.18 * k))
    for (x0, y0), a, L, ton in sorted(axes, key=lambda q: q[3]):
        x1, y1 = x0 + math.sin(a) * L, y0 - math.cos(a) * L
        pf.tige(img, (T * x0, T * y0), (T * x1, T * y1), T * 0.010, 0.42)
        n = max(8, int(L / 0.0105))
        for i in range(n):
            k = i / (n - 1)
            bout = lisse(0.72, 1.0, k) * pousses
            for s in (-1, 1):
                t = ton * clair * rng.uniform(0.72, 0.92) * (1 + 0.35 * bout)
                pf.poser_feuille(img, "aiguille2", T * (x0 + (x1 - x0) * k), T * (y0 + (y1 - y0) * k), a + s * (1.0 - 0.45 * k) + rng.uniform(-0.12, 0.12), T * longueur * (1 - 0.25 * k), min(1, t), ss, 0.12)


def lisse(a, b, x):
    t = min(1.0, max(0.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def fleurs_aubepine(img, rng, ss):
    rameau(img, "aubepine", rng, ss, 0.085, 11, 8, clair=0.70)
    T = img.shape[0]
    for _ in range(9):
        cx, cy = rng.uniform(0.20, 0.80), rng.uniform(0.14, 0.78)
        for j in range(8):
            x, y = cx + rng.gauss(0, 0.045), cy + rng.gauss(0, 0.040)
            r, d = rng.uniform(0.040, 0.050), rng.uniform(0, 6)
            for i in range(5):
                pf.poser_feuille(img, "petale", T * x, T * y, d + i * 1.2566, T * r, rng.uniform(0.94, 1.0), ss, 0.15)
            pf.poser_feuille(img, "aiguille", T * x, T * y, d, T * r * 0.45, 0.60, ss, 0)


DESSINS = {
    0: lambda i, r, s: rameau(i, "erable", r, s, 0.105, 9, 8, vide=0.24),
    1: lambda i, r, s: rameau(i, "erable", r, s, 0.100, 10, 9, vide=0.28),
    2: lambda i, r, s: rameau(i, "erable", r, s, 0.100, 8, 6, ouvert=0.75, vide=0.22),
    3: lambda i, r, s: masse(i, "erable", r, s, 0.064, 5, 0.70),
    4: lambda i, r, s: lanieres(i, r, s, ((0.20, 0.76, 0.96), (0.76, 0.84, 0.86), (0.48, 1.0, 0.99), (0.34, 0.70, 0.7), (0.90, 0.80, 0.8)), 74, 0.076),
    5: lambda i, r, s: lanieres(i, r, s, ((0.32, 0.80, 0.90), (0.66, 0.98, 0.99), (0.10, 0.74, 0.8)), 78, 0.078),
    6: lambda i, r, s: rameau(i, "lame", r, s, 0.115, 24, 10, ouvert=0.62, vide=0.04),
    7: lambda i, r, s: lanieres(i, r, s, tuple((0.09 + 0.117 * j, 0.72 + 0.28 * ((j * 3) % 8) / 7, 0.72 + 0.27 * ((j * 5) % 7) / 6) for j in range(8)), 84, 0.052),
    8: lambda i, r, s: aiguilles(i, r, s, 10, 0.066, 1.0, 0.35),
    9: lambda i, r, s: aiguilles(i, r, s, 8, 0.072, 1.0, 0.6),
    10: lambda i, r, s: aiguilles(i, r, s, 6, 0.060, 1.08, 1.0),
    11: lambda i, r, s: aiguilles(i, r, s, 15, 0.045, 0.95, 0.4),
    12: lambda i, r, s: rameau(i, "noisetier", r, s, 0.110, 9, 8, vide=0.24),
    13: lambda i, r, s: rameau(i, "aubepine", r, s, 0.085, 12, 9, vide=0.22),
    14: fleurs_aubepine,
    15: lambda i, r, s: masse(i, "noisetier", r, s, 0.064, 5, 0.70),
}


def fleurs_cerisier(img, rng, ss):
    masse(img, "ovale", rng, ss, 0.056, garni=0.7)
    T = img.shape[0]
    for _ in range(17):
        a, q = rng.uniform(0, 6.283), 0.40 * math.sqrt(rng.random())
        for j in range(8):
            x, y, r, d = 0.5 + math.sin(a) * q + rng.gauss(0, 0.032), 0.48 - math.cos(a) * q + rng.gauss(0, 0.032), rng.uniform(0.030, 0.038), rng.uniform(0, 6)
            for i in range(5):
                pf.poser_feuille(img, "petale", T * x, T * y, d + i * 1.2566, T * r, rng.uniform(0.92, 1.0), ss, 0.15)


DESSINS_B = {
    0: lambda i, r, s: rameau(i, "chene", r, s, 0.105, 9, 8, vide=0.22),
    1: lambda i, r, s: masse(i, "chene", r, s, 0.066, 5, 0.78),
    2: lambda i, r, s: rameau(i, "chataignier", r, s, 0.120, 10, 8, vide=0.20),
    3: lambda i, r, s: masse(i, "chataignier", r, s, 0.074),
    4: lambda i, r, s: rameau(i, "ovale", r, s, 0.085, 12, 9, vide=0.20),
    5: lambda i, r, s: masse(i, "ovale", r, s, 0.054),
    6: fleurs_cerisier,
    7: lambda i, r, s: rameau(i, "peuplier", r, s, 0.082, 12, 9, vide=0.20),
    8: lambda i, r, s: masse(i, "peuplier", r, s, 0.052),
    9: lambda i, r, s: rameau(i, "c_frene", r, s, 0.18, 6, 6, vide=0.30),
    10: lambda i, r, s: masse(i, "c_frene", r, s, 0.125, garni=1.1),
    11: lambda i, r, s: rameau(i, "bouleau", r, s, 0.068, 14, 10, vide=0.20),
    12: lambda i, r, s: masse(i, "bouleau", r, s, 0.045),
    13: lambda i, r, s: rameau(i, "c_noyer", r, s, 0.18, 6, 6, vide=0.32),
    14: lambda i, r, s: masse(i, "c_noyer", r, s, 0.125, garni=1.0),
    15: lambda i, r, s: rameau(i, "bouleau", r, s, 0.082, 13, 9, ouvert=1.1, vide=0.18),
}


def relever(g, a, ss, force=((7, 0.9), (20, 0.7))):
    """Renforce l'écart entre une feuille et ses voisines à deux échelles, pour qu'il en reste après réduction de la texture."""
    flou = lambda z, q: np.asarray(Image.fromarray((np.clip(z, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(q * ss))).astype(np.float32) / 255
    out = g.copy()
    for q, k in force:
        fa = flou(a, q)
        out += k * np.where(fa > 0.02, g - flou(g * a, q) / np.maximum(fa, 0.02), 0)
    return np.where(a > 0, np.clip(out * 1.06, 0.16, 1.0), g)


def planche(chemin, cote=2048, ss=2, graine=23, dessins=None):
    c = cote * ss // GRILLE
    tout = np.zeros((cote * ss, cote * ss, 2), np.float32)
    for n, dessin in (dessins or DESSINS).items():
        img = np.zeros((c, c, 2), np.float32)
        dessin(img, random.Random(graine * 100 + n), ss)
        b = 3 * ss
        img[:, :b, 1] = img[:, -b:, 1] = 0
        img[:b, :, 1] = 0
        if dessins or n not in (4, 5, 7):
            img[-b:, :, 1] = 0
        tout[n // GRILLE * c : (n // GRILLE + 1) * c, n % GRILLE * c : (n % GRILLE + 1) * c] = img
        print("case", n, "couverture %.2f" % img[..., 1].mean(), flush=True)
    tout[-20 * ss :, -20 * ss :, 0], tout[-20 * ss :, -20 * ss :, 1] = 0.97, 1
    g, a = tout[..., 0], tout[..., 1]
    flou = lambda z: np.asarray(Image.fromarray((z * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(10 * ss))).astype(np.float32)
    fg, fa = flou(g * a), flou(a)
    g = np.where(a > 0, g * 255, np.where(fa > 8, fg / np.maximum(fa, 1) * 255, 190))
    g = relever(g / 255, a, ss) * 255
    petit = lambda z: Image.fromarray(np.clip(z, 0, 255).astype(np.uint8)).resize((cote, cote), Image.LANCZOS)
    G = petit(g)
    Image.merge("RGBA", (G, G, G, petit(a * 255))).save(chemin, optimize=True)


# ---------------------------------------------------------------------------------------------- écorces
def bruit(l, h, px, py, rng):
    """Bruit lisse qui se raccorde sur les deux bords ; px, py : nombre de mailles."""
    m = rng.random((py, px)).astype(np.float32)
    y, x = np.mgrid[0:h, 0:l].astype(np.float32)
    x, y = x / l * px, y / h * py
    i, j = np.floor(x).astype(int), np.floor(y).astype(int)
    u, v = x - i, y - j
    u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
    A = lambda dj, di: m[(j + dj) % py, (i + di) % px]
    return (A(0, 0) * (1 - u) + A(0, 1) * u) * (1 - v) + (A(1, 0) * (1 - u) + A(1, 1) * u) * v


def cellules(l, h, n, etire, rng):
    """Distance au bord de plaques irrégulières (Voronoï raccordé), 0 sur la fissure, et numéro de plaque."""
    pts = rng.random((n, 2)) * [l, h]
    y, x = np.mgrid[0:h, 0:l].astype(np.float32)
    d1, d2, idx = np.full((h, l), 1e9, np.float32), np.full((h, l), 1e9, np.float32), np.zeros((h, l), int)
    dec = (bruit(l, h, 6, 12, rng) - 0.5) * 46
    for k, (px, py) in enumerate(pts):
        dx = np.abs(x + dec - px)
        dx = np.minimum(dx, l - dx)
        dy = np.abs(y - py)
        dy = np.minimum(dy, h - dy) / etire
        d = np.hypot(dx, dy)
        prem = d < d1
        d2 = np.where(prem, d1, np.minimum(d2, d))
        idx = np.where(prem, k, idx)
        d1 = np.where(prem, d, d1)
    return d2 - d1, idx


def ecorces(dossier, l=512, h=1024):
    """Quatre colonnes : fissurée (érable, chêne), crevassée (saule), écailles (sapin), lisse (noisetier, hêtre)."""
    rng = np.random.default_rng(4)
    H = []
    for n, etire, larg, grain in ((150, 5.0, 11, 0.20), (70, 6.5, 26, 0.24), (420, 1.25, 7, 0.22), (0, 0, 0, 0.0)):
        if n:
            d, idx = cellules(l, h, n, etire, rng)
            z = np.clip(d / larg, 0, 1) ** 0.6
            z = z * (0.72 + 0.28 * rng.random(n)[idx])
            z += grain * (bruit(l, h, 64, 24, rng) - 0.5) + 0.12 * (bruit(l, h, 16, 8, rng) - 0.5)
        else:
            z = 0.62 + 0.20 * (bruit(l, h, 5, 40, rng) - 0.5) + 0.16 * (bruit(l, h, 40, 60, rng) - 0.5)
            for _ in range(70):  # lenticelles couchées
                cx, cy, w = rng.integers(l), rng.integers(h), rng.integers(8, 30)
                for t in range(3):
                    z[(cy + t) % h, (cx + np.arange(w)) % l] -= 0.32
        H.append(np.clip(z, 0, 1))
    z = np.concatenate(H, 1)
    g = 0.34 + 0.66 * z  # fond des fissures sombre
    Image.fromarray((np.clip(g, 0, 1) * 255).astype(np.uint8)).convert("RGB").save(os.path.join(dossier, "ecorces_couleur.png"), optimize=True)
    N = []
    for c in H:
        s = np.asarray(Image.fromarray((np.tile(c, (3, 3)) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.3))).astype(np.float32)[h : 2 * h, l : 2 * l] / 255
        dx = (np.roll(s, -1, 1) - np.roll(s, 1, 1)) * 5.0
        dy = (np.roll(s, -1, 0) - np.roll(s, 1, 0)) * 5.0
        n = np.stack([-dx, dy, np.ones_like(s)], -1)
        N.append(n / np.linalg.norm(n, axis=-1, keepdims=True))
    Image.fromarray(((np.concatenate(N, 1) * 0.5 + 0.5) * 255).astype(np.uint8)).save(os.path.join(dossier, "ecorces_relief.png"), optimize=True)


if __name__ == "__main__":
    ou = sys.argv[1]
    if "b" in sys.argv[2:]:
        planche(os.path.join(ou, "rameaux_b.png"), graine=41, dessins=DESSINS_B)
        sys.exit()
    if "ecorces" not in sys.argv[2:]:
        planche(os.path.join(ou, "rameaux.png"))
    if "a" in sys.argv[2:]:
        sys.exit()
    ecorces(ou)
