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
