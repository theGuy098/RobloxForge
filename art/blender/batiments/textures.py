"""Textures raccordables des bâtiments (couleur, relief, rugosité, métal), calculées sans image extérieure.

python3 art/blender/batiments/textures.py <dossier> [nom ...] [--taille 1024]

La couleur est claire et presque neutre : dans Roblox comme dans l'aperçu, elle est multipliée par la couleur de la
pièce. Chaque texture devient une MaterialVariant ; TEXTURES donne sa matière de base et la taille d'un carreau en studs.
"""
import os
import sys
import zlib

import numpy as np

N = 1024
# nom : (matière Roblox de base, studs par carreau, force du relief)
TEXTURES = {
    "pierre_taille": ("Limestone", 16, 5.0), "pierre_lisse": ("Limestone", 10, 2.2), "pierre_sombre": ("Slate", 16, 6.0),
    "platre": ("Plaster", 14, 1.5), "marbre": ("Marble", 14, 0.4), "dallage": ("Marble", 16, 2.0),
    "bois": ("Wood", 8, 2.6), "parquet": ("WoodPlanks", 14, 3.0), "bois_sculpte": ("Wood", 8, 6.0),
    "ardoise": ("Slate", 12, 7.0), "cuivre": ("CorrodedMetal", 12, 2.0), "metal_martele": ("Metal", 6, 2.6),
    "metal_brosse": ("Metal", 8, 0.8), "or_cisele": ("Metal", 6, 4.0), "cuir": ("Leather", 2.4, 1.6),
    "tissu_damas": ("Fabric", 8, 2.2), "tapis": ("Carpet", 6, 2.5), "papier": ("SmoothPlastic", 4, 0.6),
    "ecorce": ("Wood", 7, 8.0), "feuillage": ("LeafyGrass", 6, 6.0), "verre_souffle": ("Glass", 5, 3.0),
    "metal_blanc": ("SmoothPlastic", 20, 1.6), "plumes": ("Fabric", 5, 5.0), "ecailles": ("Slate", 4, 6.0),
    "fourrure": ("Fabric", 5, 5.0), "mosaique": ("Marble", 8, 3.0), "ivoire": ("Limestone", 6, 2.4), "marbre_noir": ("Marble", 14, 0.4),
    # bibliothèque ; (p) = couleurs propres, à employer avec une pièce blanche
    "dos_livres": ("Leather", 16, 5.0), "dos_livres_froid": ("Leather", 16, 5.0),                             # (p)
    "verre_losanges": ("Glass", 6, 3.0), "pave": ("Cobblestone", 16, 5.0), "gazon": ("Grass", 9, 5.0),
    "tapis_brode_rouge": ("Fabric", 12, 2.2), "tapis_brode_bleu": ("Fabric", 12, 2.2),                        # (p)
    "fresque_nuit": ("Plaster", 22, 1.2), "fresque_rinceaux": ("Plaster", 20, 1.4),                           # (p)
    "parquet_chevron": ("WoodPlanks", 14, 3.0),
    "vitrail_chaud": ("Glass", 8, 3.0), "vitrail_froid": ("Glass", 8, 3.0), "vitrail_vert": ("Glass", 8, 3.0),  # (p)
}


def alea(nom):
    return np.random.default_rng(zlib.crc32(nom.encode()))


def bruit(r, f0, pente=1.8, ax=1.0, ay=1.0):
    """Bruit fractal raccordable, moyenne 0, écart type 1. f0 = plus basse fréquence ; ax, ay étirent le grain."""
    fy, fx = np.fft.fftfreq(N)[:, None] * N, np.fft.rfftfreq(N)[None] * N
    f = np.hypot(fx * ax, fy * ay)
    a = np.where(f < f0, 0, 1 / np.maximum(f, 1) ** pente)
    z = np.fft.irfft2(np.fft.rfft2(r.standard_normal((N, N))) * a, s=(N, N))
    return (z - z.mean()) / z.std()


def lisse(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


V, U = np.mgrid[0:N, 0:N] / N


def tordre(img, dx, dy):
    """Déplace les pixels (raccordable) ; dx, dy en fraction de carreau."""
    y, x = np.mgrid[0:N, 0:N]
    return img[(y + (dy * N).astype(int)) % N, (x + (dx * N).astype(int)) % N]


def appareil(r, rangs, par_rang, joint, decale=0.5, irregulier=0.0):
    """Assises : rend (distance au joint 0..1, numéro du bloc). par_rang peut varier d'un rang à l'autre."""
    v = V * rangs
    rang = v.astype(int) % rangs
    d = np.zeros((N, N))
    bloc = np.zeros((N, N), int)
    for k in range(rangs):
        n = par_rang
        bords = np.sort((np.arange(n) + irregulier * r.uniform(-0.5, 0.5, n) + decale * (k % 2)) / n % 1)
        ligne = rang == k
        i = np.searchsorted(bords, U[0]) % n
        g, dr = bords[i - 1], bords[i]
        du = np.minimum((U[0] - g) % 1, (dr - U[0]) % 1)
        dv = np.minimum(v % 1, 1 - v % 1) / rangs
        d = np.where(ligne, np.minimum(du[None], dv), d)
        bloc = np.where(ligne, k * 100 + i[None], bloc)
    return np.clip(d / joint, 0, 1), bloc


def par_bloc(r, bloc):
    t = r.uniform(-1, 1, bloc.max() + 1)
    return t[bloc]


def cellules(r, n, gigue=0.9):
    """Voronoï raccordable : (distance au centre, écart avec le second, numéro). n cellules par côté."""
    c = r.uniform(0.5 - gigue / 2, 0.5 + gigue / 2, (n, n, 2))
    y, x = V * n, U * n
    iy, ix = y.astype(int), x.astype(int)
    d1, d2, num = np.full((N, N), 9.0), np.full((N, N), 9.0), np.zeros((N, N), int)
    for a in (-1, 0, 1):
        for b in (-1, 0, 1):
            jy, jx = (iy + a) % n, (ix + b) % n
            d = np.hypot(iy + a + c[jy, jx, 0] - y, ix + b + c[jy, jx, 1] - x)
            pres = d < d1
            d2 = np.where(pres, d1, np.minimum(d2, d))
            num = np.where(pres, jy * n + jx, num)
            d1 = np.where(pres, d, d1)
    return d1, d2 - d1, num


def rampe(t, *arrets):
    """Mélange de couleurs (0..1) le long de t (0..1)."""
    x = np.linspace(0, 1, len(arrets))
    a = np.array(arrets, float)
    return np.stack([np.interp(np.clip(t, 0, 1), x, a[:, k]) for k in range(3)], -1)


def ton(base, *deltas):
    v = base + sum(deltas)
    return v[..., None] * np.ones(3)


# --- matières : rendent (couleur, hauteur, rugosité, métal) --------------------
def pierre_taille(r, rangs=5, n=3, fort=1.0):
    j, b = appareil(r, rangs, n, 0.011, irregulier=0.45)
    gros, fin, coups = bruit(r, 3), bruit(r, 24, 1.1), bruit(r, 30, 1.2, ax=0.35, ay=1.6)
    trous = lisse(1.5, 2.4, bruit(r, 14, 0.9))
    bord = lisse(0, 1, j)
    usure = lisse(0.3, 1.6, bruit(r, 8, 1.2)) * (1 - lisse(0.0, 1.0, j * 0.35))
    h = bord * (0.62 + 0.10 * par_bloc(r, b)) + bord * (0.05 * gros + 0.035 * coups + 0.02 * fin) - 0.22 * trous * bord - 0.2 * usure
    v = 0.86 + 0.07 * par_bloc(r, b) * bord + 0.035 * gros + 0.02 * fin - 0.30 * (1 - bord) - 0.16 * trous - 0.07 * usure
    chaud = 0.012 + 0.014 * par_bloc(r, b) + 0.008 * bruit(r, 2)
    c = np.stack([v + chaud, v, v - chaud], -1)
    return c, h * fort, 0.86 - 0.05 * fin * 0.3 + 0.1 * (1 - bord), 0 * h


def pierre_sombre(r):
    c, h, ru, m = pierre_taille(r, 6, 3, 1.1)
    mousse = lisse(0.9, 2.0, bruit(r, 4, 1.5))[..., None]
    return c * (1 - 0.25 * mousse) + mousse * np.array([0.02, 0.10, 0.03]), h, ru, m


def pierre_lisse(r):
    gros, fin = bruit(r, 3), bruit(r, 30, 1.0)
    coul = lisse(0.4, 2.2, bruit(r, 5, 1.6, ax=0.5, ay=3))
    trous = lisse(1.8, 2.6, bruit(r, 20, 0.8))
    h = 0.5 + 0.05 * gros + 0.03 * fin - 0.2 * trous
    v = 0.9 + 0.03 * gros + 0.022 * fin - 0.14 * trous - 0.13 * coul
    return np.stack([v + 0.01 + 0.005 * gros, v, v - 0.015 - 0.006 * gros], -1), h, 0.78 + 0.05 * fin * 0.3, 0 * h


def platre(r):
    gros, fin = bruit(r, 2), bruit(r, 16, 1.2)
    d1, e, _ = cellules(r, 5)
    e = tordre(e, 0.02 * bruit(r, 4), 0.02 * bruit(r, 4))
    fissure = (1 - lisse(0.0, 0.018, e)) * lisse(0.3, 1.2, bruit(r, 2))
    v = 0.92 + 0.025 * gros + 0.012 * fin - 0.28 * fissure
    return ton(v), 0.5 + 0.05 * gros + 0.035 * fin - 0.3 * fissure, 0.9 + 0 * v, 0 * v


def veines(r):
    pli = 0.035 * bruit(r, 3, 2.6)
    a, b, c = (tordre(bruit(r, f, 3.0, ax=1.0, ay=0.55), pli, pli[::-1]) for f in (1, 2, 3))
    fines = np.maximum(1 - lisse(0.0, 0.035, np.abs(b)), 0.7 * (1 - lisse(0.0, 0.03, np.abs(c))))
    larges = (1 - lisse(0.0, 0.22, np.abs(a))) ** 2
    return fines, larges


def marbre(r):
    fines, larges = veines(r)
    nuage = bruit(r, 2, 2.0)
    v = 0.93 + 0.03 * nuage
    c = ton(v) - (0.42 * fines * lisse(-0.8, 1.2, bruit(r, 2, 2.4)))[..., None] * np.array([0.9, 1.0, 1.15])
    c -= (0.20 * larges)[..., None] * np.array([0.8, 1.0, 1.2])
    return c, 0.5 - 0.1 * fines, 0.16 + 0.10 * fines + 0.03 * nuage * 0.3, 0 * v


def dallage(r):
    c, h, ru, m = marbre(r)
    j, b = appareil(r, 4, 4, 0.006, decale=0)
    t = par_bloc(r, b)
    # chaque dalle montre un autre morceau de marbre
    c = tordre(c, 0.37 * t, 0.53 * t)
    bord = lisse(0, 1, j)
    # cabochon en losange à chaque croisement
    cx, cy = np.abs((U * 4 + 0.5) % 1 - 0.5), np.abs((V * 4 + 0.5) % 1 - 0.5)
    los = cx + cy
    cab = 1 - lisse(0.115, 0.122, los)
    joint = np.exp(-((los - 0.128) / 0.006) ** 2)
    v = (1 + 0.05 * t)[..., None]
    c = c * v * (0.62 + 0.38 * bord)[..., None]
    c = c * (1 - cab[..., None]) + cab[..., None] * c * np.array([0.42, 0.36, 0.38])
    c *= (1 - 0.35 * joint)[..., None]
    return c, h * 0.2 + 0.5 * np.minimum(bord, 1 - joint), ru + 0.3 * (1 - bord), m


def fil_bois(r, noeuds=3):
    x = U + 0.012 * bruit(r, 2, 2.2, ax=1, ay=2.5)
    champ = np.zeros((N, N))
    for _ in range(noeuds):
        cx, cy, t = r.uniform(0, 1), r.uniform(0, 1), r.uniform(0.02, 0.035)
        dx, dy = (U - cx + 0.5) % 1 - 0.5, (V - cy + 0.5) % 1 - 0.5
        g = np.exp(-(dx / t) ** 2 - (dy / (t * 3.2)) ** 2)
        x = x + 0.05 * g * np.sign(dx) * np.minimum(1, np.abs(dx) / t * 2)
        champ = np.maximum(champ, np.exp(-(dx / (t * 0.55)) ** 2 - (dy / (t * 0.9)) ** 2))
    cernes = 0.5 + 0.5 * np.sin(2 * np.pi * (x * 14) + 1.4 * bruit(r, 2, 2.4, ax=1, ay=3))
    fibre = bruit(r, 40, 0.9, ax=0.5, ay=8)
    pores = lisse(1.2, 2.2, bruit(r, 60, 0.6, ax=0.6, ay=7))
    return cernes ** 1.6, fibre, pores, champ


def bois(r):
    ce, fi, po, no = fil_bois(r)
    v = 0.88 - 0.20 * ce + 0.035 * fi - 0.16 * po - 0.38 * no + 0.03 * bruit(r, 2)
    c = np.stack([v + 0.03, v - 0.01, v - 0.07 - 0.03 * ce], -1)
    return c, 0.5 - 0.10 * ce + 0.05 * fi - 0.16 * po - 0.12 * no, 0.56 + 0.12 * ce + 0.1 * po, 0 * v


def parquet(r):
    ce, fi, po, no = fil_bois(r, 5)
    n = 6
    col = (U * n).astype(int) % n
    dec = r.uniform(0, 1, n)[col]
    vv = (V + dec) % 1 * 2
    bloc = col * 10 + vv.astype(int)
    d = np.minimum(np.minimum(U * n % 1, 1 - U * n % 1) / n, np.minimum(vv % 1, 1 - vv % 1) / 2)
    bord = lisse(0, 0.0045, d)
    t = par_bloc(r, bloc)
    ce, fi, po, no = (tordre(x, 0.0 * t, 0.5 * t) for x in (ce, fi, po, no))
    clou = np.exp(-(((U * n % 1 - 0.5) / n) ** 2 + (np.minimum(vv % 1, 1 - vv % 1) / 2 - 0.02) ** 2) / 0.0035 ** 2)
    v = (0.86 + 0.10 * t - 0.17 * ce + 0.03 * fi - 0.14 * po - 0.35 * no) * (0.45 + 0.55 * bord) - 0.4 * clou
    c = np.stack([v + 0.03, v - 0.01, v - 0.08], -1)
    return c, bord * (0.6 + 0.08 * t) - 0.07 * ce + 0.04 * fi - 0.1 * po - 0.1 * clou, 0.5 + 0.1 * ce + 0.2 * (1 - bord), 0.0 * v


def rinceau():
    """Motif ornemental raccordable (0..1) : rosaces à huit pétales, couronnes perlées, palmettes en diagonale."""
    g = np.zeros((N, N))
    for ox, oy, e in ((0, 0, 1.0), (0.5, 0.5, 1.0)):
        x, y = (U * 2 + ox) % 1 - 0.5, (V * 2 + oy) % 1 - 0.5
        ra, a = np.hypot(x, y) / e, np.arctan2(y, x)
        for nb, rayon, dep, haut in ((8, 0.235, 0.5, 0.70), (8, 0.165, 0.0, 0.85)):
            sec = ((a / (2 * np.pi) * nb + dep) % 1 - 0.5) * 2
            larg = np.sqrt(np.clip(1 - (2 * ra / rayon - 1.05) ** 2, 0, 1)) * 0.95
            pet = (1 - lisse(-0.10, 0.06, np.abs(sec) - larg)) * (ra < rayon)
            g = np.maximum(g, pet * haut * (0.62 + 0.38 * lisse(0, 0.35, np.abs(sec))))
        g = np.maximum(g, np.sqrt(np.clip(1 - (ra / 0.052) ** 2, 0, 1)))
        perle = np.hypot((ra - 0.29) * 2 * np.pi * 0.29, 0) * 0
        k = ((a / (2 * np.pi) * 32) % 1 - 0.5) / 32 * 2 * np.pi * 0.29
        g = np.maximum(g, 0.75 * np.sqrt(np.clip(1 - ((ra - 0.29) ** 2 + k ** 2) / 0.021 ** 2, 0, 1)) + perle)
        g = np.maximum(g, 0.5 * np.exp(-((ra - 0.325) / 0.007) ** 2))
    for ox, oy, s in ((0, 0.5, 1), (0.5, 0, -1)):
        x, y = (U * 2 + ox) % 1 - 0.5, (V * 2 + oy) % 1 - 0.5
        for q in range(4):
            t = q * np.pi / 2
            ux, uy = x * np.cos(t) + y * np.sin(t), -x * np.sin(t) + y * np.cos(t)
            for ang, lon in ((0, 0.17), (0.55, 0.14), (-0.55, 0.14)):
                vx, vy = ux * np.cos(ang) + uy * np.sin(ang), -ux * np.sin(ang) + uy * np.cos(ang)
                f = np.sqrt(np.clip(1 - (2 * vx / lon - 1) ** 2, 0, 1)) * 0.026
                g = np.maximum(g, (1 - lisse(-0.006, 0.004, np.abs(vy) - f)) * (vx > 0) * (vx < lon) * (0.55 + 0.3 * lisse(0, 0.01, np.abs(vy))))
    return np.clip(g, 0, 1)


def bois_sculpte(r):
    c, h, ru, m = bois(r)
    g = rinceau()
    gx, gy = np.roll(g, 6, 0), np.roll(g, -6, 0)
    ombre = np.clip(np.maximum(gx, gy) - g, 0, 1)
    c = c * (0.74 + 0.30 * g - 0.22 * ombre)[..., None]
    return c, 0.8 * g + 0.25 * h, ru - 0.15 * g, m


def ardoise(r):
    n = 8
    v = V * n
    k = v.astype(int) % n
    u = U * 6 + 0.5 * (k % 2)
    b = k * 10 + u.astype(int) % 6
    t = par_bloc(r, b)
    fu, fv = u % 1, v % 1
    du = np.minimum(fu, 1 - fu)
    arrondi = 1 - 0.18 * (1 - np.clip(du / 0.28, 0, 1)) ** 2 * 2
    dessus = fv < arrondi
    bord = lisse(0, 0.035, du) * np.where(dessus, 1, 0)
    epais = np.where(dessus, 0.25 + 0.75 * fv / np.maximum(arrondi, .5), 0.12)
    feuil = bruit(r, 8, 1.3, ax=0.6, ay=1.5)
    lichen = lisse(1.3, 2.2, bruit(r, 7, 1.3))
    val = 0.80 + 0.13 * t + 0.035 * feuil - 0.35 * (1 - bord) + 0.05 * fv + 0.10 * lichen
    c = np.stack([val, val + 0.01 * t + 0.03 * lichen, val + 0.03 * t], -1)
    return c, epais * (0.5 + 0.5 * bord) + 0.05 * feuil + 0.06 * t, 0.62 + 0.2 * lichen, 0 * val


def cuivre(r):
    j, b = appareil(r, 3, 4, 0.008, decale=0)
    bord = lisse(0, 1, j)
    p = lisse(-2.4, 1.0, bruit(r, 2, 1.9) + 0.4 * bruit(r, 6, 1.5, ax=0.5, ay=3))
    fin = bruit(r, 20, 1.0)
    vert = rampe(p, (0.72, 0.60, 0.48), (0.80, 0.86, 0.78), (0.90, 0.98, 0.94))
    c = vert + 0.03 * fin[..., None] + 0.03 * par_bloc(r, b)[..., None]
    c *= (0.65 + 0.35 * bord)[..., None]
    riv = np.exp(-((((U * 4 + .5) % 1 - .5) / 4) ** 2 + (((V * 12 + .5) % 1 - .5) / 12) ** 2) / 0.006 ** 2)
    return c, 0.5 * bord + 0.04 * fin + 0.05 * p + 0.45 * riv, 0.42 + 0.35 * p, 0.85 - 0.6 * p


def metal_martele(r):
    d, e, _ = cellules(r, 16, 0.8)
    coup = lisse(0, 0.9, d)
    ray = lisse(1.6, 2.6, bruit(r, 30, 0.9, ax=0.4, ay=3))
    patine = lisse(-0.2, 2.2, bruit(r, 3, 1.9))
    v = 0.86 + 0.07 * coup - 0.24 * patine + 0.10 * ray + 0.02 * bruit(r, 20, 1)
    return np.stack([v + 0.02, v, v - 0.03 * patine], -1), 0.7 * coup ** 2, 0.30 + 0.32 * patine - 0.06 * ray, 0.95 - 0.3 * patine


def metal_brosse(r):
    b = bruit(r, 40, 0.5, ax=0.3, ay=14)
    p = lisse(-0.5, 2.5, bruit(r, 2, 2.4))
    v = 0.9 + 0.03 * b - 0.10 * p
    return ton(v), 0.5 + 0.05 * b, 0.30 + 0.04 * b * 0.5 + 0.25 * p, 0.95 - 0.2 * p


def or_cisele(r):
    g = rinceau()
    ombre = np.clip(np.maximum(np.roll(g, 5, 0), np.roll(g, 5, 1)) - g, 0, 1)
    grain = cellules(r, 40, 0.5)[0]
    fond = 1 - lisse(0, 0.3, g)
    v = 0.66 + 0.33 * g - 0.20 * ombre - 0.10 * fond * lisse(0.2, 0.6, grain) + 0.02 * bruit(r, 10, 1.2)
    c = np.stack([v + 0.02, v, v - 0.05 * fond], -1)
    return c, 0.75 * g + 0.10 * fond * (1 - grain), 0.24 + 0.32 * fond, 0.95 + 0 * v


def cuir(r):
    d, e, n = cellules(r, 34, 1.0)
    pli = 1 - lisse(0, 0.16, e)
    gros = bruit(r, 3, 1.6)
    use = lisse(0.7, 2.0, bruit(r, 4, 1.3))
    v = 0.86 - 0.10 * pli + 0.05 * gros + 0.10 * use + 0.03 * par_bloc(r, n)
    return np.stack([v + 0.02 * use, v, v - 0.02], -1), 0.6 - 0.45 * pli - 0.1 * d + 0.05 * gros, 0.52 + 0.2 * pli - 0.12 * use, 0 * v


def tissu_damas(r):
    g = rinceau()
    x, y = U * 128 * np.pi * 2, V * 128 * np.pi * 2
    trame, chaine = 0.5 + 0.5 * np.sin(x) * np.cos(y / 2), 0.5 + 0.5 * np.cos(x / 2) * np.sin(y)
    fil = np.where(g > 0.45, trame, chaine)
    v = 0.70 + 0.24 * lisse(0.3, 0.6, g) + 0.09 * (fil - 0.5) + 0.02 * bruit(r, 3)
    return np.stack([v + 0.01, v, v], -1), 0.30 * g + 0.4 * fil, 0.88 - 0.25 * lisse(0.3, 0.6, g), 0 * v


def tapis(r):
    n = 64
    d, e, k = cellules(r, n, 0.5)
    v = 0.86 + 0.06 * par_bloc(r, k) - 0.22 * lisse(0.25, 0.75, d) + 0.03 * bruit(r, 3)
    return ton(v), 0.8 * (1 - d) + 0.05 * bruit(r, 6), 0.96 + 0 * v, 0 * v


def papier(r):
    fib, t = bruit(r, 30, 0.9, ax=0.5, ay=4), lisse(0.8, 2.2, bruit(r, 3, 1.5))
    v = 0.92 + 0.022 * fib - 0.09 * t
    return np.stack([v + 0.01, v - 0.01 * t, v - 0.05 - 0.05 * t], -1), 0.5 + 0.06 * fib, 0.85 + 0 * v, 0 * v


def ecorce(r):
    y = V + 0.03 * bruit(r, 3, 2)
    a = np.abs(bruit(r, 6, 1.3, ax=0.8, ay=3.5))
    crev = 1 - lisse(0.0, 0.5, a)
    fin = bruit(r, 25, 1.0, ax=0.7, ay=2.5)
    v = 0.84 - 0.42 * crev + 0.05 * fin + 0.04 * bruit(r, 3) + 0 * y
    return np.stack([v + 0.02, v, v - 0.03], -1), 0.9 - 0.85 * crev + 0.07 * fin, 0.92 + 0 * v, 0 * v


def feuillage(r):
    v, h, haut = np.full((N, N), 0.40), np.zeros((N, N)), 0
    ton_ = np.zeros((N, N))
    for k in range(520):
        cx, cy, t, a = r.uniform(0, 1), r.uniform(0, 1), r.uniform(0.035, 0.06), r.uniform(0, 2 * np.pi)
        dx, dy = (U - cx + 0.5) % 1 - 0.5, (V - cy + 0.5) % 1 - 0.5
        bo = (np.abs(dx) < t) & (np.abs(dy) < t)
        x, y = (dx[bo] * np.cos(a) + dy[bo] * np.sin(a)) / t, (-dx[bo] * np.sin(a) + dy[bo] * np.cos(a)) / t
        l = 0.46 * np.sqrt(np.clip(1 - x ** 2, 0, 1)) * (1 - 0.35 * x)
        ok = np.abs(y) < l
        niv = k / 520
        idx = np.flatnonzero(bo.ravel())[ok]
        ner = np.exp(-(y[ok] / 0.05) ** 2) + 0.5 * np.exp(-((np.abs(y[ok]) * 1.2 - x[ok]) % 0.36 / 0.05) ** 2)
        v.ravel()[idx] = 0.55 + 0.38 * niv - 0.16 * np.abs(y[ok]) / np.maximum(l[ok], .01) + 0.08 * ner
        h.ravel()[idx] = niv * 0.8 + 0.2 * (1 - np.abs(y[ok]) / np.maximum(l[ok], .01))
        ton_.ravel()[idx] = r.uniform(-1, 1)
    return np.stack([v + 0.06 * ton_, v, v - 0.05 * ton_], -1), h, 0.7 + 0 * v, 0 * v


def verre_souffle(r):
    """Verre antique : nuances en nappes, stries de soufflage, bulles."""
    o, st = bruit(r, 2, 2.0), bruit(r, 6, 1.5, ax=0.4, ay=3)
    bulle = np.exp(-(cellules(r, 13, 1.0)[0] / 0.13) ** 2) * lisse(-0.2, 0.6, bruit(r, 5, 1.0))
    crasse = lisse(1.0, 2.6, bruit(r, 5, 1.4))
    v = 0.80 + 0.11 * o + 0.055 * st + 0.16 * bulle - 0.22 * crasse
    return ton(v), 0.5 + 0.10 * o + 0.05 * st + 0.18 * bulle, 0.10 + 0.25 * crasse, 0 * v


# --- ajouts pour la Tour de la Guilde -------------------------------------------
def metal_blanc(r):
    """Métal laqué blanc : grands panneaux rectangulaires, joints creux, vis, reflets satinés et légères coulures."""
    j, b = appareil(r, 4, 2, 0.0035, decale=0.5)
    bord = lisse(0, 1, j)
    fin, nue = bruit(r, 30, 0.6, ax=0.4, ay=6), bruit(r, 2, 2.2)
    d1, _ = appareil(r, 4, 2, 0.02, decale=0.5)
    cadre = np.exp(-((d1 - 0.72) / 0.07) ** 2)
    vis = np.zeros((N, N))
    for k in range(4):
        dec = 0.5 * (k % 2)
        for a in np.arange(0, 2, 0.25):
            cx, cy = ((a + 0.125 + dec) / 2) % 1, (k + 0.09) / 4
            for y0 in (cy, (k + 0.91) / 4):
                q = np.hypot((U - cx + 0.5) % 1 - 0.5, V - y0) / 0.0045
                vis = np.maximum(vis, np.sqrt(np.clip(1 - q ** 2, 0, 1)))
    v = 0.965 + 0.012 * par_bloc(r, b) + 0.008 * nue + 0.004 * fin - 0.34 * (1 - bord) - 0.035 * cadre - 0.12 * vis
    c = np.stack([v - 0.006, v, v + 0.006], -1)
    return c, 0.6 * bord + 0.10 * cadre + 0.35 * vis + 0.01 * fin, 0.34 + 0.05 * nue * 0.3 + 0.3 * (1 - bord), 0.06 + 0 * v


def tuiles_rondes(n, larg=1.0, long_=1.55):
    """Écailles ou plumes posées en quinconce, raccordables : (distance au bord, position en long 0..1, travers -1..1, numéro)."""
    haut, dist, lo, tr, num = np.full((N, N), -1.0), np.zeros((N, N)), np.zeros((N, N)), np.zeros((N, N)), np.zeros((N, N), int)
    for k in range(2 * n):
        for i in range(n):
            cx, cy = (i + 0.5 * (k % 2) + 0.5) / n, (k + 0.5) / (2 * n)
            dx, dy = ((U - cx + 0.5) % 1 - 0.5) * n * 2 / larg, -((V - cy + 0.5) % 1 - 0.5) * n * 2 / long_
            e = 1 - np.hypot(dx, dy)
            t = (dy + 1) / 2                      # 0 = pointe libre (bas), 1 = racine
            h = np.where(e > 0, 1.2 - t, -1.0)
            p = h > haut
            haut, dist, lo, tr = np.where(p, h, haut), np.where(p, e, dist), np.where(p, t, lo), np.where(p, dx, tr)
            num = np.where(p, k * n + i, num)
    return dist, lo, tr, num


def plumes(r):
    e, t, x, num = tuiles_rondes(7, 1.25, 2.6)
    barbes = 0.5 + 0.5 * np.sin((t * 34 + np.abs(x) * 9) * 2 * np.pi / 2)
    rachis = np.exp(-(x / 0.07) ** 2)
    bord = lisse(0, 0.16, e)
    te = par_bloc(r, num)
    v = 0.70 + 0.20 * bord + 0.06 * te + 0.06 * (barbes - 0.5) + 0.12 * rachis - 0.30 * lisse(0.35, 0.9, t)
    return np.stack([v + 0.01 * te, v, v - 0.015], -1), 0.5 * (1.2 - t) + 0.16 * bord + 0.06 * barbes + 0.12 * rachis, 0.8 + 0 * v, 0 * v


def ecailles(r):
    e, t, x, num = tuiles_rondes(8, 1.12, 1.75)
    bord, te = lisse(0, 0.22, e), par_bloc(r, num)
    arete = np.exp(-(x / 0.12) ** 2) * (1 - t)
    v = 0.60 + 0.26 * bord + 0.08 * te + 0.14 * arete - 0.26 * lisse(0.4, 0.9, t) + 0.02 * bruit(r, 20, 1.0)
    return np.stack([v, v, v - 0.02 * te], -1), 0.55 * (1.2 - t) + 0.25 * bord + 0.18 * arete, 0.42 + 0.25 * (1 - bord), 0.0 * v


def fourrure(r):
    pli = 0.02 * bruit(r, 3, 2.2)
    poil = tordre(bruit(r, 24, 0.7, ax=1.0, ay=5.5), pli, 0 * pli)
    meche = tordre(bruit(r, 7, 1.2, ax=1.0, ay=3.2), pli, 0 * pli)
    v = 0.80 + 0.045 * poil + 0.05 * meche + 0.04 * bruit(r, 2)
    return np.stack([v + 0.02, v, v - 0.03], -1), 0.5 + 0.13 * poil + 0.16 * meche, 0.93 + 0 * v, 0 * v


def mosaique(r):
    """Tesselles de bassin : semis carré irrégulier et vagues claires."""
    n = 32
    j, b = appareil(r, n, n, 0.0045, decale=0)
    bord, te = lisse(0, 1, j), par_bloc(r, b)
    cx, cy = (np.floor(U * n) + 0.5) / n, (np.floor(V * n) + 0.5) / n
    vague = np.zeros((N, N))
    for k in range(2):
        y = (cy - 0.25 - 0.5 * k - 0.07 * np.sin(2 * np.pi * cx * 2 + k * np.pi) + 0.5) % 1 - 0.5
        vague = np.maximum(vague, (np.abs(y) < 0.034) * 1.0)
    v = (0.70 + 0.13 * te + 0.24 * vague) * (0.72 + 0.28 * bord)
    return np.stack([v + 0.03 * vague, v, v - 0.01 * te], -1), 0.6 * bord + 0.05 * te, 0.22 + 0.5 * (1 - bord), 0 * v


def ivoire(r):
    grain, long_ = bruit(r, 20, 1.0), bruit(r, 6, 1.3, ax=0.5, ay=3.5)
    pores, crev = lisse(1.3, 2.3, bruit(r, 30, 0.7)), 1 - lisse(0, 0.09, np.abs(bruit(r, 3, 1.7, ax=0.6, ay=3)))
    v = 0.88 + 0.05 * long_ + 0.02 * grain - 0.2 * pores - 0.22 * crev
    return np.stack([v + 0.02, v, v - 0.05 - 0.05 * crev], -1), 0.5 + 0.06 * long_ - 0.2 * pores - 0.25 * crev, 0.7 + 0 * v, 0 * v


def marbre_noir(r):
    fines, larges = veines(r)
    v = 0.40 + 0.03 * bruit(r, 2, 2.0) + 0.5 * fines * lisse(-0.8, 1.2, bruit(r, 2, 2.4)) + 0.10 * larges
    return np.stack([v + 0.02 * fines, v, v], -1), 0.5 - 0.06 * fines, 0.14 + 0.1 * fines, 0 * v


# --- ajouts de la bibliothèque ---------------------------------------------------
def _dos(r, cuirs):
    """Rangée de reliures vues de dos : colonnes de largeur variable, nerfs, filets et pièces de titre dorés."""
    n = 17
    bords = np.cumsum(r.uniform(0.6, 1.35, n))
    bords = bords / bords[-1]
    i = np.searchsorted(bords, U[0], side="right") % n
    g = np.where(i > 0, bords[i - 1], 0)
    u = (U[0] - g) / (bords[i] - g)
    bombe = np.sqrt(np.clip(1 - (2 * u - 1) ** 2, 0, 1))
    c, h, m = np.zeros((N, N, 3)), np.zeros((N, N)), np.zeros((N, N))
    grain, use = bruit(r, 40, 0.8), bruit(r, 6, 1.4)
    ordre = r.permutation(np.resize(np.arange(len(cuirs)), n))
    for k in range(n):
        co = i == k
        q = r.integers(4, 7)                                   # nerfs par carreau
        v = (V * q + r.uniform(0, 1)) % 1
        nerf = np.exp(-((v - 0.5) / 0.045) ** 2)
        filet = np.exp(-((np.abs(v - 0.5) - 0.11) / 0.012) ** 2)
        fleuron = 1 - lisse(0.55, 0.8, np.abs((u[None] - 0.5) * 3.2) + np.abs(((v + 0.5) % 1 - 0.5) * 6)) if k % 2 else np.zeros((N, N))
        titre = lignes = np.zeros((N, N))
        if k % 3 == 0:                                         # pièce de titre d'une autre couleur
            w = (V * 3 + r.uniform(0, 1)) % 1
            titre = (w < 0.26) * (np.abs(u - 0.5) < 0.42)
            lignes = titre * (np.abs(((w / 0.26) * 4) % 1 - 0.5) < 0.16) * (np.abs(u - 0.5) < 0.30) * (w > 0.05) * (w < 0.21)
        base = np.array(cuirs[ordre[k]]) * r.uniform(0.85, 1.15)
        t = titre[..., None] * 1.0
        cc = base * (1 - t) + np.array(cuirs[(ordre[k] + 2) % len(cuirs)]) * 0.7 * t
        cc = cc * (0.30 + 0.70 * bombe[None, :, None] ** 0.8) * (1 + 0.10 * nerf + 0.05 * grain + 0.10 * use)[..., None]
        dore = np.clip(np.maximum(np.maximum(filet, fleuron * 0.9), lignes) * (bombe[None] > 0.25), 0, 1)
        cc = cc * (1 - dore[..., None]) + dore[..., None] * np.array([0.80, 0.58, 0.24]) * (0.55 + 0.45 * bombe[None, :, None])
        c = np.where(co[None, :, None], cc, c)
        h, m = np.where(co, bombe * 0.8 + 0.12 * nerf * bombe + 0.02 * grain, h), np.where(co, dore * 0.8, m)
    return c, h, 0.55 - 0.2 * m + 0.03 * grain, m


def dos_livres(r):
    return _dos(r, [(0.42, 0.11, 0.10), (0.36, 0.21, 0.12), (0.62, 0.43, 0.21), (0.14, 0.27, 0.17), (0.50, 0.17, 0.12), (0.27, 0.15, 0.10), (0.70, 0.58, 0.38)])


def dos_livres_froid(r):
    return _dos(r, [(0.12, 0.19, 0.36), (0.27, 0.16, 0.33), (0.11, 0.28, 0.25), (0.58, 0.42, 0.22), (0.17, 0.27, 0.43), (0.33, 0.19, 0.12), (0.15, 0.14, 0.18)])


def verre_losanges(r):
    """Vitrerie losangée : plombs, verres nuancés, rosette peinte un losange sur deux."""
    a, b = (U * 4 + V * 3) % 1, (U * 4 - V * 3) % 1
    na, nb = np.floor(U * 4 + V * 3).astype(int), np.floor(U * 4 - V * 3).astype(int)
    d = np.minimum(np.minimum(a, 1 - a), np.minimum(b, 1 - b))
    plomb = 1 - lisse(0.035, 0.05, d)
    t = r.uniform(-1, 1, (8, 8))[(na + nb) % 8, (na - nb) % 6]          # (na+nb, na-nb) = colonnes et rangs : raccordable
    ra, an = np.hypot(a - 0.5, b - 0.5), np.arctan2(b - 0.5, a - 0.5)
    ros = ((na + nb) % 2 == 0) * (np.exp(-((ra - 0.17 - 0.06 * np.cos(4 * an)) / 0.018) ** 2) + np.exp(-(ra / 0.05) ** 2))
    borde = np.exp(-((d - 0.10) / 0.012) ** 2) * 0.45
    o = bruit(r, 3, 1.8)
    v = (0.84 + 0.13 * t + 0.06 * o) * (1 - 0.55 * np.clip(ros + borde, 0, 1)) * (1 - 0.86 * plomb)
    return np.stack([v + 0.03 * t, v, v - 0.03 * t], -1), 0.4 + 0.45 * np.sqrt(plomb) + 0.06 * o * (1 - plomb), 0.12 + 0.4 * plomb, 0.5 * plomb


def pave(r):
    """Opus de pierres irrégulières, joints de sable et de mousse."""
    _, e, k = cellules(r, 7, 0.75)
    bord = lisse(0.03, 0.16, e + 0.02 * bruit(r, 14, 1.3))
    t, gros, fin = par_bloc(r, k), bruit(r, 4), bruit(r, 26, 1.0)
    trous = lisse(1.6, 2.5, bruit(r, 18, 0.9))
    v = (0.80 + 0.12 * t + 0.04 * gros + 0.025 * fin - 0.12 * trous) * (0.42 + 0.58 * bord)
    ch = 0.012 * par_bloc(r, k) + 0.02
    c = np.stack([v + ch, v, v - ch - 0.01], -1)
    mousse = ((1 - bord) * lisse(-0.4, 1.0, bruit(r, 3, 1.6)))[..., None]
    c = c * (1 - 0.35 * mousse) + mousse * np.array([0.05, 0.09, 0.03])
    return c, bord * (0.7 + 0.06 * t) + 0.05 * gros + 0.02 * fin - 0.12 * trous, 0.85 + 0.02 * fin, 0 * v


def gazon(r):
    """Herbe rase : touffes de brins courts, zones plus sèches."""
    plis = 0.03 * bruit(r, 3, 2.0)
    brin = np.zeros((N, N))
    for ax, ay in ((1.6, 0.45), (1.2, 0.35)):
        z = tordre(np.abs(bruit(r, 12, 0.9, ax=ax, ay=ay)), plis, 0 * plis)
        brin = np.maximum(brin, 1 - lisse(0.0, 0.55, z))
    touffe, sec = bruit(r, 5, 1.6), lisse(0.6, 2.2, bruit(r, 5, 1.5))[..., None]
    v = (0.50 + 0.42 * brin + 0.05 * touffe)[..., None]
    c = v * (np.array([0.88, 1.0, 0.74]) * (1 - 0.6 * sec) + np.array([1.12, 1.0, 0.70]) * 0.6 * sec)
    return c, 0.8 * brin + 0.10 * touffe, 0.9 + 0 * brin, 0 * brin


def _brode(r, fond, champ):
    """Tapis noué : fond sombre, rosaces ivoire et or cernées, losanges de couleur contraire."""
    pas = 128
    uu, vv = np.floor(U * pas) / pas, np.floor(V * pas) / pas
    g = rinceau()[(vv * N).astype(int) % N, (uu * N).astype(int) % N]
    med = (np.abs((uu * 2 + 0.5) % 1 - 0.5) + np.abs((vv * 2 + 0.5) % 1 - 0.5)) < 0.27
    c = np.where(med[..., None], np.array(champ), np.array(fond))
    c = np.where(((g > 0.10) & (g <= 0.42))[..., None], np.array(fond) * 0.45, c)
    c = np.where(((g > 0.42) & (g <= 0.68))[..., None], np.array([0.66, 0.47, 0.22]), c)
    c = np.where((g > 0.68)[..., None], np.array([0.80, 0.70, 0.52]), c)
    noeud = 0.5 + 0.5 * np.sin(U * pas * 2 * np.pi) * np.sin(V * pas * 2 * np.pi)
    v = 0.86 + 0.16 * (noeud - 0.5) + 0.05 * bruit(r, 3) + 0.04 * bruit(r, 40, 0.5, ax=3, ay=0.4)
    return c * v[..., None], 0.55 * noeud + 0.35 * lisse(0.1, 0.5, g), 0.95 + 0 * v, 0 * v


def tapis_brode_rouge(r):
    return _brode(r, (0.40, 0.055, 0.07), (0.09, 0.13, 0.30))


def tapis_brode_bleu(r):
    return _brode(r, (0.085, 0.13, 0.29), (0.38, 0.06, 0.08))


def fresque_nuit(r):
    """Voûte céleste peinte : lapis nuancé, étoiles d'or à huit branches et poussière dorée."""
    nu, fin = bruit(r, 2, 2.0), bruit(r, 18, 1.1)
    c = rampe(0.5 + 0.22 * nu, (0.035, 0.05, 0.13), (0.07, 0.11, 0.26), (0.13, 0.19, 0.36)) * (1 + 0.05 * fin)[..., None]
    m, places = np.zeros((N, N)), []
    while len(places) < 46:
        p = (r.uniform(0, 1), r.uniform(0, 1), r.choice([0.034, 0.022, 0.014, 0.010], p=[0.12, 0.23, 0.3, 0.35]))
        if all(np.hypot((p[0] - q[0] + 0.5) % 1 - 0.5, (p[1] - q[1] + 0.5) % 1 - 0.5) > (p[2] + q[2]) * 1.25 for q in places):
            places.append(p)
    for cx, cy, t in places:
        dx, dy = (U - cx + 0.5) % 1 - 0.5, (V - cy + 0.5) % 1 - 0.5
        f = np.abs(((np.arctan2(dy, dx) / (np.pi / 4)) % 1) - 0.5) * 2
        m = np.maximum(m, 1 - lisse(0.85, 1.05, np.hypot(dx, dy) / (t * (0.34 + 0.66 * f ** 3))))
    m = np.maximum(m, lisse(3.0, 3.6, bruit(r, 60, 0.3)) * 0.8)
    d = m * (0.72 + 0.28 * lisse(-1.2, 1.4, bruit(r, 9, 1.2)))
    c = c * (1 - d[..., None]) + d[..., None] * np.array([0.84, 0.62, 0.27])
    return c, 0.4 + 0.25 * m + 0.03 * fin, 0.85 - 0.5 * d, 0.85 * d


def fresque_rinceaux(r):
    """Enduit peint de rinceaux verts, rouges et or sur ivoire, patine légère."""
    g = rinceau()
    base, h, ru, m = platre(r)
    ra = np.minimum(np.hypot((U * 2) % 1 - 0.5, (V * 2) % 1 - 0.5), np.hypot((U * 2 + 0.5) % 1 - 0.5, (V * 2 + 0.5) % 1 - 0.5))[..., None]
    c = base * np.array([0.90, 0.82, 0.66])
    t = lisse(0.08, 0.2, g)[..., None]
    coul = np.where(ra < 0.10, np.array([0.76, 0.55, 0.24]), np.where(ra < 0.25, np.array([0.56, 0.20, 0.15]), np.array([0.22, 0.36, 0.28])))
    coul = np.where((ra > 0.25) & (ra < 0.34), np.array([0.24, 0.32, 0.47]), coul)
    k = 0.85 * t * lisse(-2.2, 0.6, bruit(r, 7, 1.3))[..., None]
    return c * (1 - k) + k * coul * (0.80 + 0.35 * g[..., None]), h + 0.10 * g, ru - 0.1 * t[..., 0], m


def parquet_chevron(r):
    """Point de Hongrie : lames inclinées, symétriques d'une travée à l'autre."""
    ce, fi, po, _ = fil_bois(r, 4)
    n = 4
    col, fu = (U * n).astype(int) % n, U * n % 1
    inc = np.where(col % 2 == 0, fu, 1 - fu) / n * 0.8
    v = (V + inc) * 10
    b = col * 10 + np.floor(v).astype(int) % 10
    bord = lisse(0, 0.0045, np.minimum(np.minimum(v % 1, 1 - v % 1) / 10, np.minimum(fu, 1 - fu) / n))
    t = par_bloc(r, b)
    ce, fi, po = (tordre(np.rot90(q), 0.5 * t, inc) for q in (ce, fi, po))
    k = (0.86 + 0.13 * t - 0.15 * ce + 0.03 * fi - 0.12 * po) * (0.45 + 0.55 * bord)
    return np.stack([k + 0.03, k - 0.01, k - 0.08], -1), bord * (0.6 + 0.08 * t) - 0.07 * ce + 0.04 * fi - 0.1 * po, 0.48 + 0.1 * ce + 0.2 * (1 - bord), 0 * k


def _verriere(r, a, b, c, d, e):
    """Vitrail peint : médaillons à huit pétales, quatre-feuilles aux angles, fond en losanges, plombs et grisaille.
    a, b = pétales ; c = coeurs et perlage ; d = fond ; e = angles."""
    x, y = U - 0.5, V - 0.5
    ra, an = np.hypot(x, y), np.arctan2(y, x)
    sect = np.floor((an / (2 * np.pi) + 1 / 16) * 8).astype(int) % 8
    p16 = np.floor((an / (2 * np.pi)) * 24).astype(int) % 24
    los = np.floor((x + y) * 8).astype(int) % 8 * 8 + np.floor((x - y) * 8).astype(int) % 8
    ident, coul = 300 + los, np.where((los // 8 + los % 8) % 2, 3, 5)
    cx, cy = (U + 0.5) % 1 - 0.5, (V + 0.5) % 1 - 0.5
    rc, ac = np.hypot(cx, cy), np.arctan2(cy, cx)
    lobe = rc < 0.15 + 0.055 * np.abs(np.cos(2 * ac))
    q4 = np.floor((ac / (2 * np.pi) + 1 / 8) * 4).astype(int) % 4
    ident, coul = np.where(lobe, 100 + q4, ident), np.where(lobe, 4, coul)
    ident, coul = np.where(rc < 0.07, 110, ident), np.where(rc < 0.07, 2, coul)
    anneau = ra < 0.425
    ident, coul = np.where(anneau, 200 + p16, ident), np.where(anneau, np.where(p16 % 2, 2, 1), coul)
    dans = ra < 0.365
    ident, coul = np.where(dans, 20 + sect, ident), np.where(dans, 5, coul)
    pet = dans & (ra < 0.12 + 0.225 * np.abs(np.cos(4 * an)) ** 0.55)
    ident, coul = np.where(pet, 40 + sect, ident), np.where(pet, np.where(sect % 2, 0, 1), coul)
    coeur = ra < 0.115
    ident, coul = np.where(coeur, 60, ident), np.where(coeur, 2, coul)
    bord = np.zeros((N, N), bool)
    for ax in (0, 1):
        bord |= ident != np.roll(ident, 1, ax)
    ep = np.zeros((N, N))
    for dx in range(-6, 7):
        for dy in range(-6, 7):
            q = np.hypot(dx, dy)
            if q <= 6.5:
                ep = np.maximum(ep, np.roll(bord, (dx, dy), (0, 1)) * np.sqrt(1 - (q / 7) ** 2))
    plomb = lisse(0.15, 0.45, ep)
    pal = np.array([a, b, c, d, e, tuple(v * 0.55 for v in d)])
    ton = 1 + 0.20 * r.uniform(-1, 1, 400)[ident]
    nu, bul = bruit(r, 3, 1.8), bruit(r, 24, 1.0)
    f = pal[coul] * (ton * (1 + 0.13 * nu + 0.04 * bul))[..., None]
    trait = np.exp(-((ra - 0.075) / 0.005) ** 2) + np.exp(-((rc - 0.115) / 0.005) ** 2)                     # grisaille peinte
    trait += pet * (np.exp(-(((an * 4 / np.pi + 0.5) % 1 - 0.5) / 0.035) ** 2) + np.exp(-((ra - 0.255 - 0.03 * np.cos(8 * an)) / 0.005) ** 2))
    etoile = np.abs(np.cos(4 * an)) ** 2 * 0.055
    f = np.where((ra < etoile + 0.008)[..., None], np.array([0.98, 0.92, 0.72]), f)
    f = f * (1 - 0.6 * np.clip(trait, 0, 1))[..., None]
    f = f * (1 - plomb)[..., None] + plomb[..., None] * np.array([0.10, 0.095, 0.10]) * (0.7 + 0.8 * ep[..., None])
    return f, 0.35 + 0.5 * ep + 0.05 * nu * (1 - plomb), 0.15 + 0.4 * plomb, 0.5 * plomb


def vitrail_chaud(r):
    return _verriere(r, (0.66, 0.12, 0.10), (0.80, 0.36, 0.12), (0.92, 0.68, 0.26), (0.44, 0.09, 0.12), (0.16, 0.36, 0.28))


def vitrail_froid(r):
    return _verriere(r, (0.62, 0.13, 0.14), (0.20, 0.40, 0.70), (0.92, 0.70, 0.30), (0.11, 0.20, 0.46), (0.42, 0.24, 0.50))


def vitrail_vert(r):
    return _verriere(r, (0.80, 0.44, 0.14), (0.24, 0.52, 0.34), (0.94, 0.78, 0.38), (0.11, 0.30, 0.24), (0.20, 0.36, 0.56))


def produire(nom, dossier):
    from PIL import Image
    c, h, ru, m = globals()[nom](alea(nom))
    force = TEXTURES[nom][2] * N / 256
    gx, gy = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * force / 2, (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * force / 2
    nrm = np.stack([-gx, gy, np.ones_like(h)], -1)
    nrm /= np.linalg.norm(nrm, axis=-1, keepdims=True)
    # occlusion douce : les creux s'assombrissent
    k = np.exp(-(np.fft.fftfreq(N)[:, None] ** 2 + np.fft.rfftfreq(N)[None] ** 2) * (2 * np.pi * N / 90) ** 2 / 2)
    creux = np.clip(np.fft.irfft2(np.fft.rfft2(h) * k, s=(N, N)) - h, 0, 0.5)
    c = c * (1 - 0.5 * creux)[..., None]
    hn = (h - h.min()) / (h.max() - h.min())
    for suffixe, a in (("couleur", c), ("relief", nrm * 0.5 + 0.5), ("rugosite", ru), ("metal", m), ("hauteur", hn)):
        Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype("uint8")).save(os.path.join(dossier, f"{nom}_{suffixe}.png"), optimize=True)


if __name__ == "__main__":
    dossier = sys.argv[1]
    os.makedirs(dossier, exist_ok=True)
    noms = [a for a in sys.argv[2:] if a in TEXTURES] or list(TEXTURES)
    for nom in noms:
        produire(nom, dossier)
        print(nom, flush=True)
