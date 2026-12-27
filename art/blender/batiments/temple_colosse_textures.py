"""Matières propres au Temple-Colosse (même format que textures.py, qui n'est pas modifié).

python3 art/blender/batiments/temple_colosse_textures.py [nom ...]   (écrit dans art/export/batiments/textures)
Style des Premiers Forgerons : grands blocs ajustés, agrafes de bronze en queue d'aronde, mousse dans les joints.
"""
import os
import sys

import numpy as np

import textures as T
from textures import N, U, V, alea, appareil, bruit, cellules, lisse, par_bloc, tordre

NOUVELLES = {
    "forgeron_appareil": ("Limestone", 26, 5.0), "forgeron_relief": ("Limestone", 20, 9.0),
    "forgeron_bronze": ("CorrodedMetal", 14, 2.4), "forgeron_dalles": ("Slate", 22, 4.0),
    "forgeron_ebauche": ("Rock", 16, 9.0), "forgeron_mousse": ("LeafyGrass", 7, 6.0),
    "forgeron_eau": ("Glass", 26, 1.2), "forgeron_cascade": ("Glass", 18, 3.0),
    "forgeron_frise": ("Limestone", 12, 9.0), "forgeron_roche": ("Rock", 110, 16.0),
}
T.TEXTURES.update(NOUVELLES)


def _d(u):
    return np.abs((u + 0.5) % 1 - 0.5)


def agrafe(cu, cv, l, h):
    """Queue d'aronde couchée centrée en (cu, cv) : masque 0..1."""
    x, y = (U - cu + 0.5) % 1 - 0.5, (V - cv + 0.5) % 1 - 0.5
    demi = h * (0.38 + 0.62 * np.abs(x) / l)
    return lisse(0.0015, -0.0015, np.maximum(np.abs(x) - l, np.abs(y) - demi))


def coulures(r):
    """Traces d'eau verticales, plus denses par bandes."""
    return lisse(0.4, 2.2, bruit(r, 5, 1.7, ax=0.45, ay=4)) * lisse(-0.6, 1.0, bruit(r, 2, 2.0))


def patine(r, c, joints, force=1.0):
    """Mousse dans les joints et par plaques, coulures sombres."""
    pl = lisse(0.85, 1.9, bruit(r, 3, 1.5)) * 0.75
    m = np.clip(((1 - joints) * lisse(-0.5, 0.8, bruit(r, 3, 1.6)) + pl) * force, 0, 1)[..., None]
    co = coulures(r)[..., None]
    c = c * (1 - 0.22 * co) * np.array([1.0, 1.0, 1.0])
    vert = np.array([0.42, 0.50, 0.24]) * (0.9 + 0.14 * bruit(r, 28, 0.9))[..., None]
    return c * (1 - 0.72 * m) + 0.72 * m * vert, m[..., 0]


def forgeron_appareil(r):
    j, b = appareil(r, 4, 3, 0.008, irregulier=0.55)
    j2, _ = appareil(alea("forgeron_appareil"), 4, 3, 0.03, irregulier=0.55)
    gros, fin, coups = bruit(r, 3), bruit(r, 26, 1.1), bruit(r, 34, 1.1, ax=0.5, ay=1.4)
    bord = lisse(0, 1, j)
    trous = lisse(1.7, 2.6, bruit(r, 16, 0.9))
    h = bord * (0.6 + 0.09 * par_bloc(r, b)) + bord * (0.05 * gros + 0.04 * coups + 0.02 * fin) - 0.18 * trous
    v = 0.84 + 0.075 * par_bloc(r, b) * bord + 0.035 * gros + 0.022 * fin - 0.34 * (1 - bord) - 0.12 * trous
    ch = 0.010 * par_bloc(r, b + 3)
    c = np.stack([v + ch, v + 0.004, v - ch], -1)
    c, m = patine(r, c, bord)
    h = h + 0.10 * m
    # agrafes de bronze à cheval sur quelques joints horizontaux
    a = np.zeros((N, N))
    for cu, cv in ((0.12, 0.25), (0.61, 0.5), (0.34, 0.75), (0.86, 0.0)):
        x, y = (V - cv + 0.5) % 1 - 0.5, (U - cu + 0.5) % 1 - 0.5
        a = np.maximum(a, lisse(0.0015, -0.0015, np.maximum(np.abs(x) - 0.034, np.abs(y) - 0.024 * (0.38 + 0.62 * np.abs(x) / 0.034))))
    br = np.array([0.52, 0.47, 0.33]) * (0.95 + 0.12 * bruit(r, 20))[..., None]
    c = c * (1 - a[..., None]) + a[..., None] * br
    return c, h * (1 - a) + a * 0.78, 0.88 - 0.25 * a, 0.7 * a


def _segment(px, py, ax, ay, bx, by):
    dx, dy = bx - ax, by - ay
    t = np.clip(((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy), 0, 1)
    return np.hypot(px - ax - t * dx, py - ay - t * dy)


def forgeron_relief(r):
    """Bas-relief : anneaux ouverts en trois, traversés de chevrons de marteau. Un carreau = deux motifs en quinconce."""
    h = np.zeros((N, N))
    for cu, cv, s in ((0.25, 0.25, 1), (0.75, 0.75, 1), (0.75, 0.25, 0), (0.25, 0.75, 0)):
        x, y = (U - cu + 0.5) % 1 - 0.5, (V - cv + 0.5) % 1 - 0.5
        d, a = np.hypot(x, y), np.arctan2(y, x)
        if s:
            ouvert = lisse(0.05, 0.09, np.abs((a / (2 * np.pi) * 3 + 0.25) % 1 - 0.5) * 0.7)
            for ra, ep in ((0.205, 0.020), (0.150, 0.013)):
                h = np.maximum(h, lisse(ep, ep - 0.006, np.abs(d - ra)) * ouvert)
            h = np.maximum(h, lisse(0.075, 0.066, d) - 0.6 * lisse(0.045, 0.036, d))
            for k in range(3):
                q = a - k * 2 * np.pi / 3 - np.pi / 6
                h = np.maximum(h, lisse(0.012, 0.007, np.abs(d * np.sin(q))) * (np.cos(q) > 0) * lisse(0.085, 0.09, d) * lisse(0.135, 0.13, d))
        else:
            # marteau stylisé : tête en trapèze, manche, chevrons emboîtés
            tete = np.maximum(np.abs(x) - (0.12 - 0.35 * np.abs(y + 0.09)), np.abs(y + 0.09) - 0.042)
            manche = np.maximum(np.abs(x) - 0.018, np.abs(y - 0.05) - 0.11)
            h = np.maximum(h, lisse(0.003, -0.003, np.minimum(tete, manche)))
            for k in range(3):
                e = np.abs(np.abs(x) * 0.8 + y - 0.02 - 0.055 * k)
                h = np.maximum(h, 0.8 * lisse(0.012, 0.007, e) * lisse(0.045, 0.05, np.abs(x)) * lisse(0.19, 0.18, np.abs(x)))
    cadre = np.minimum(_d(U), np.minimum(_d(V), np.minimum(_d(U - 0.5), _d(V - 0.5))))
    h = np.maximum(h, 0.9 * lisse(0.016, 0.011, cadre) - 0.8 * lisse(0.005, 0.002, cadre))
    gros, fin = bruit(r, 3), bruit(r, 26, 1.0)
    use = lisse(0.9, 2.2, bruit(r, 5, 1.3))
    h = h * (1 - 0.75 * use) + 0.05 * gros + 0.03 * fin
    v = 0.70 + 0.20 * np.clip(h, 0, 1) + 0.03 * gros + 0.02 * fin
    c = np.stack([v + 0.008, v, v - 0.012], -1)
    c, m = patine(r, c, np.clip(h * 1.6 + 0.35, 0, 1), 0.8)
    return c, h + 0.05 * m, 0.86 + 0 * v, 0 * v


def forgeron_frise(r):
    """Frise : chevrons emboîtés dans des caissons trapézoïdaux, réglets haut et bas."""
    x = np.abs((U * 3) % 1 - 0.5) * 2
    z = (V + 0.18 * (1 - x)) % 1
    h = 0.75 * lisse(0.10, 0.06, _d(z * 5) - 0.18)
    h *= lisse(0.05, 0.09, x)
    b = _d(V)
    h = np.where(b < 0.085, 0.95 * lisse(0.004, 0.012, b) * lisse(0.085, 0.078, b), h)
    gros, fin = bruit(r, 3), bruit(r, 26, 1.0)
    use = lisse(1.0, 2.2, bruit(r, 6, 1.3))
    h = h * (1 - 0.8 * use) + 0.05 * gros + 0.03 * fin
    v = 0.70 + 0.2 * np.clip(h, 0, 1) + 0.03 * gros + 0.02 * fin
    c, m = patine(r, np.stack([v + 0.008, v, v - 0.012], -1), np.clip(h * 1.5 + 0.35, 0, 1), 0.7)
    return c, h, 0.86 + 0 * v, 0 * v


def forgeron_bronze(r):
    """Bronze brun martelé, vert-de-gris dans les creux. Couleurs propres : à employer avec une pièce blanche."""
    d, e, k = cellules(r, 13, 0.95)
    coup = 1 - lisse(0.0, 0.75, d)
    gros, fin = bruit(r, 2, 1.9), bruit(r, 26, 1.0)
    h = 0.5 - 0.25 * coup + 0.05 * gros + 0.02 * fin
    vert = lisse(0.15, 1.5, gros + 0.45 * bruit(r, 7, 1.3) + 0.5 * coulures(r))
    nu = lisse(1.0, 2.2, bruit(r, 6, 1.4)) * (1 - vert)
    brun = np.array([0.40, 0.30, 0.19]) * (1 + 0.10 * par_bloc(r, k) + 0.05 * fin)[..., None]
    poli = np.array([0.66, 0.50, 0.30])
    pat = np.array([0.33, 0.50, 0.42]) * (1 + 0.08 * fin + 0.08 * bruit(r, 9))[..., None]
    c = brun * (1 - nu[..., None]) + poli * nu[..., None]
    c = c * (1 - 0.85 * vert[..., None]) + 0.85 * pat * vert[..., None]
    return c, h + 0.06 * vert, 0.42 + 0.45 * vert - 0.12 * nu, 0.9 - 0.75 * vert


def forgeron_dalles(r):
    """Sol : grandes dalles à joints biais, agrafes de bronze, mousse et poussière dans les joints."""
    q = tordre(np.zeros((N, N)), 0 * U, 0 * V)
    rang = (V * 3).astype(int)
    biais = 0.05 * np.where(rang % 2, 1, -1) * (((V * 3) % 1) - 0.5)
    u = (U + biais) % 1
    n = 3
    dec = np.array([0.0, 0.45, 0.2])[rang]
    x = (u * n + dec) % 1
    d = np.minimum(np.minimum(x, 1 - x) / n, np.minimum((V * 3) % 1, 1 - (V * 3) % 1) / 3)
    b = rang * 10 + ((u * n + dec) % n).astype(int)
    bord = lisse(0.0, 0.010, d)
    gros, fin = bruit(r, 3), bruit(r, 26, 1.0)
    pas = lisse(0.6, 2.0, bruit(r, 4, 1.8))
    trous = lisse(1.7, 2.6, bruit(r, 15, 0.9))
    fiss = (1 - lisse(0.0, 0.012, tordre(cellules(r, 4)[1], 0.03 * bruit(r, 5), 0.03 * bruit(r, 6)))) * lisse(0.7, 1.4, bruit(r, 2))
    v = 0.80 + 0.08 * par_bloc(r, b) + 0.03 * gros + 0.02 * fin - 0.3 * (1 - bord) - 0.12 * trous + 0.05 * pas - 0.25 * fiss
    ch = 0.012 * par_bloc(r, b + 1)
    c, m = patine(r, np.stack([v + ch + 0.006, v, v - ch - 0.006], -1), bord, 0.75)
    a = np.zeros((N, N))
    for k in range(3):
        for i in range(3):
            if (k * 3 + i) % 2 == 0:
                cu = ((i + 1 - np.array([0.0, 0.45, 0.2])[k]) / n) % 1
                a = np.maximum(a, agrafe(cu, (k + 0.5) / 3, 0.032, 0.022))
    br = np.array([0.55, 0.46, 0.30]) * (0.95 + 0.1 * bruit(r, 20))[..., None]
    c = c * (1 - a[..., None]) + br * a[..., None]
    h = bord * (0.6 + 0.05 * par_bloc(r, b)) + 0.04 * gros + 0.02 * fin - 0.12 * trous - 0.2 * fiss + 0.05 * m
    return c, h * (1 - a) + 0.68 * a + 0 * q, 0.82 - 0.35 * a - 0.12 * pas, 0.75 * a


def forgeron_ebauche(r):
    """Pierre dégrossie : sillons de ciseau par plages, chacune dans son sens."""
    _, e, k = cellules(r, 6, 0.9)
    sens = par_bloc(r, k)
    f = 26
    a = np.where(sens > 0.33, U * f + V * f // 1 * 0 + V * f, np.where(sens > -0.33, U * f - V * f, V * f + 0.3 * np.sin(2 * np.pi * U * 3)))
    s = np.abs(((a + 0.35 * bruit(r, 5)) % 1) - 0.5) * 2
    coupe = lisse(-0.6, 0.6, bruit(r, 14, 1.0))
    gros, fin = bruit(r, 2), bruit(r, 28, 0.9)
    arete = lisse(0.0, 0.07, e)
    h = 0.4 + 0.42 * s * coupe + 0.12 * gros + 0.08 * par_bloc(r, k) + 0.03 * fin + 0.08 * arete
    v = 0.74 + 0.20 * s * coupe + 0.04 * gros + 0.025 * fin - 0.10 * (1 - arete)
    c, m = patine(r, np.stack([v + 0.008, v, v - 0.012], -1), np.ones((N, N)), 0.7)
    return c, h, 0.92 + 0 * v, 0 * v


def forgeron_roche(r):
    """Peau du grand colosse : blocs immenses à joints fins, longues coulures, lichens."""
    j, b = appareil(r, 3, 2, 0.006, irregulier=0.5)
    gros, moy, fin = bruit(r, 2), bruit(r, 9, 1.4), bruit(r, 34, 1.0)
    bord = lisse(0, 1, j)
    co = coulures(r)
    li = lisse(1.2, 2.0, bruit(r, 12, 1.1))
    v = 0.84 + 0.05 * par_bloc(r, b) + 0.045 * gros + 0.03 * moy + 0.02 * fin - 0.33 * (1 - bord) - 0.16 * co
    c, m = patine(r, np.stack([v + 0.006, v, v - 0.012], -1), bord, 0.9)
    c = c * (1 - 0.3 * li[..., None]) + 0.3 * li[..., None] * np.array([0.92, 0.90, 0.74])
    return c, bord * (0.6 + 0.05 * par_bloc(r, b)) + 0.10 * moy + 0.06 * gros + 0.03 * fin + 0.04 * m, 0.9 + 0 * v, 0 * v


def forgeron_mousse(r):
    d, _, k = cellules(r, 26, 0.95)
    touffe = 1 - lisse(0.0, 0.8, d)
    gros, fin = bruit(r, 3), bruit(r, 30, 0.8)
    v = 0.60 + 0.30 * touffe + 0.05 * fin + 0.05 * gros
    j = 0.03 * par_bloc(r, k) + 0.02 * gros
    c = np.stack([v * (0.86 + j), v, v * (0.60 - 0.5 * j)], -1)
    return c, 0.4 * touffe + 0.12 * gros + 0.06 * fin, 0.97 + 0 * v, 0 * v


def forgeron_eau(r):
    dx, dy = 0.03 * bruit(r, 3, 2.2), 0.03 * bruit(r, 3, 2.2)
    e = tordre(cellules(r, 6, 0.9)[1], dx, dy)
    f = tordre(cellules(r, 10, 0.9)[1], dy, dx)
    c1 = (1 - lisse(0.0, 0.11, e)) * 0.7 + (1 - lisse(0.0, 0.08, f)) * 0.35
    v = 0.74 + 0.22 * c1 + 0.03 * bruit(r, 2)
    return np.stack([v * 0.93, v, v * 0.99], -1), 0.5 + 0.10 * bruit(r, 5, 2.0) + 0.05 * c1, 0.08 + 0 * v, 0 * v


def forgeron_cascade(r):
    a = bruit(r, 6, 1.3, ax=0.35, ay=9)
    b = bruit(r, 14, 1.1, ax=0.4, ay=7)
    f = lisse(-0.2, 1.8, a + 0.4 * b)
    v = 0.66 + 0.34 * f
    return np.stack([v * 0.95, v, v], -1), 0.5 + 0.14 * a + 0.06 * b, 0.25 + 0 * v, 0 * v


if __name__ == "__main__":
    ici = os.path.dirname(os.path.abspath(__file__))
    dossier = os.path.join(os.path.dirname(os.path.dirname(ici)), "export", "batiments", "textures")
    for nom in [a for a in sys.argv[1:] if a in NOUVELLES] or NOUVELLES:
        T.__dict__[nom] = globals()[nom]
        T.produire(nom, dossier)
        print(nom, flush=True)
