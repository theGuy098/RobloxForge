"""Matières propres aux Archives Ensablées, ajoutées au jeu commun de textures.py sans le modifier.

python3 art/blender/batiments/archives_textures.py [noms]   (écrit dans art/export/batiments/textures/)
(p) = couleurs propres, à employer avec une pièce blanche.
"""
import os
import sys

import numpy as np

import textures as T
from textures import N, U, V, bruit, cellules, appareil, par_bloc, lisse, ton, rampe, tordre

NEUVES = {
    "gres_brique": ("Sandstone", 16, 4.0), "gres_strates": ("Sandstone", 40, 4.0), "sable_rides": ("Sand", 18, 3.5),
    "faience_etoiles": ("Marble", 10, 1.4),    # (p)
    "faience_ecailles": ("Marble", 9, 3.0), "ecriture": ("Sandstone", 15, 3.4),
    "rayon_rouleaux": ("Fabric", 12, 7.0), "rayon_tablettes": ("Sandstone", 12, 7.0),   # (p)
    "boue_craquelee": ("Mud", 22, 7.0), "gres_poli": ("Limestone", 18, 2.0), "email": ("Marble", 8, 1.6), "pave_gres": ("Sandstone", 24, 3.2),
}
T.TEXTURES.update(NEUVES)


def gres_brique(r):
    """Longues briques de grès, assises fines de 1,6 stud, joints pleins de sable."""
    j, b = appareil(r, 10, 4, 0.0065, irregulier=0.55)
    gros, fin, strie = bruit(r, 2), bruit(r, 26, 1.0), bruit(r, 12, 1.2, ax=0.25, ay=2.4)
    trous = lisse(1.6, 2.5, bruit(r, 16, 0.9))
    bord, t = lisse(0, 1, j), par_bloc(r, b)
    v = 0.885 + 0.055 * t * bord + 0.028 * gros + 0.02 * strie + 0.014 * fin - 0.20 * (1 - bord) - 0.12 * trous * bord
    ch = 0.020 + 0.013 * par_bloc(r, b) + 0.006 * gros
    h = bord * (0.6 + 0.12 * t) + bord * (0.05 * strie + 0.03 * fin) - 0.2 * trous * bord
    return np.stack([v + ch, v, v - 1.3 * ch], -1), h, 0.88 + 0.05 * (1 - bord), 0 * v


def gres_strates(r):
    """Grès massif : couches ondulées, usées par le vent."""
    y = V + 0.018 * bruit(r, 2, 2.4) + 0.004 * bruit(r, 9, 1.4)
    couches = sum(a * np.sin(2 * np.pi * (y * k + p)) for k, a, p in ((3, 0.5, 0.1), (7, 0.45, 0.4), (13, 0.35, 0.7), (29, 0.22, 0.2)))
    fin, gros = bruit(r, 24, 1.0, ax=0.6, ay=1.8), bruit(r, 3)
    v = 0.87 + 0.055 * couches + 0.02 * fin + 0.02 * gros
    k = lisse(-0.6, 1.2, couches)
    return np.stack([v + 0.02 + 0.025 * k, v, v - 0.03 - 0.03 * k], -1), 0.5 + 0.22 * couches + 0.03 * fin, 0.9 + 0 * v, 0 * v


def gres_poli(r):
    """Pierre tendre polie par les mains : grain fin, fossiles, joints de bloc très larges et discrets."""
    j, b = appareil(r, 3, 2, 0.004, irregulier=0.4)
    gros, fin = bruit(r, 3), bruit(r, 34, 0.8)
    trous = lisse(1.9, 2.7, bruit(r, 22, 0.8))
    lits = np.sin(2 * np.pi * (V * 11 + 0.5 * bruit(r, 2, 2.4)))
    v = 0.90 + 0.022 * gros + 0.016 * fin + 0.012 * lits - 0.12 * trous - 0.10 * (1 - lisse(0, 1, j)) + 0.018 * par_bloc(r, b)
    return np.stack([v + 0.012 + 0.006 * gros, v, v - 0.02], -1), 0.5 + 0.03 * gros + 0.02 * fin - 0.2 * trous - 0.25 * (1 - lisse(0, 1, j)), 0.72 + 0.04 * fin * 0.4, 0 * v


def pave_gres(r):
    """Pavage du désert : grandes dalles irrégulières, trois tons de terre, arêtes rongées, sable resté dans les joints."""
    x, y = tordre(r, 0.004) if False else (U, V)
    j, b = appareil(r, 6, 4, 0.0085, irregulier=0.75)
    gros, fin, moy = bruit(r, 2), bruit(r, 30, 0.9), bruit(r, 8, 1.3)
    t, t2 = par_bloc(r, b), par_bloc(r, b)
    ronge = lisse(0, 1, j) * (1 - 0.8 * lisse(0.9, 2.0, moy) * (1 - lisse(0.3, 1, j)))
    eclat = lisse(1.7, 2.4, bruit(r, 15, 1.0))
    v = 0.76 + 0.085 * t + 0.03 * gros + 0.025 * moy + 0.018 * fin - 0.10 * eclat
    c = np.stack([v + 0.045 + 0.030 * t2, v - 0.004 * t2, v - 0.055 - 0.035 * t2], -1)
    sable = np.stack([0 * v + 0.99, 0 * v + 0.88, 0 * v + 0.68], -1) * (0.93 + 0.05 * fin)[..., None]
    c = c * ronge[..., None] + sable * (1 - ronge)[..., None]
    h = ronge * (0.62 + 0.10 * t + 0.03 * fin) - 0.18 * eclat * ronge
    return c, h, 0.55 + 0.30 * (1 - ronge) + 0.05 * moy, 0 * v


def email(r):
    """Carreaux d'émail uni de 1 stud, une nuance par carreau, bords usés."""
    j, b = appareil(r, 8, 8, 0.004, decale=0)
    t, n = par_bloc(r, b), bruit(r, 5, 1.6)
    bord = lisse(0, 1, j)
    _, e, _ = cellules(r, 24, 1.0)
    craq = (1 - lisse(0, 0.05, e)) * lisse(0.4, 1.4, bruit(r, 3))
    v = 0.84 + 0.11 * t + 0.04 * n - 0.10 * craq
    c = np.stack([v - 0.03 * t, v + 0.01 * t, v + 0.03 + 0.02 * n], -1) * (0.55 + 0.45 * bord)[..., None]
    return c, 0.6 * bord + 0.05 * t, 0.2 + 0.3 * (1 - bord) + 0.25 * craq, 0 * v


def sable_rides(r):
    """Rides de vent fourchues, crêtes claires, grains."""
    pli = 0.030 * bruit(r, 2, 2.6) + 0.010 * bruit(r, 6, 2.0)
    ph = ((V + 0.25 * np.sin(2 * np.pi * U) * 0.12 + pli) * 14) % 1
    ride = np.where(ph < 0.68, ph / 0.68, (1 - ph) / 0.32)
    ride = ride ** 1.2 * (0.55 + 0.45 * lisse(-1.2, 0.8, bruit(r, 3, 2.0)))
    grain, gros = bruit(r, 90, 0.2), bruit(r, 2)
    v = 0.86 + 0.08 * ride + 0.022 * grain + 0.02 * gros
    return np.stack([v + 0.015, v, v - 0.03 + 0.02 * ride], -1), 0.75 * ride + 0.03 * grain, 0.95 + 0 * v, 0 * v


def faience_etoiles(r):
    """Carreaux émaillés de 2,5 studs : étoile à huit branches, croix, filets blancs ; émail craquelé, éclats de terre cuite."""
    x, y = (U * 4) % 1 - 0.5, (V * 4) % 1 - 0.5
    ax, ay = np.abs(x), np.abs(y)
    et = np.minimum(np.maximum(ax, ay), (ax + ay) / np.sqrt(2) * 1.0)
    etoile = lisse(0.30, 0.306, et)
    coeur = lisse(0.115, 0.12, np.minimum(np.maximum(ax, ay), (ax + ay) / np.sqrt(2)))
    coin = np.minimum(np.maximum(0.5 - ax, 0.5 - ay), (1 - ax - ay) / np.sqrt(2))
    fc = lisse(0.10, 0.106, coin)
    num = (U * 4).astype(int) % 4 * 4 + (V * 4).astype(int) % 4
    t = r.uniform(-1, 1, 16)[num]
    cob, tur, creme, or_ = (np.array(c) for c in ((0.14, 0.27, 0.44), (0.30, 0.55, 0.57), (0.91, 0.85, 0.72), (0.76, 0.54, 0.27)))
    n = bruit(r, 5, 1.6)[..., None]
    c = tur * (1 - etoile[..., None]) + cob * etoile[..., None]
    c = np.where((coeur < 0.5)[..., None], creme, c)
    rosace = np.hypot(x, y) < 0.045 + 0.022 * np.cos(8 * np.arctan2(y, x))
    c = np.where(rosace[..., None], or_, c)
    c = np.where((fc < 0.5)[..., None], creme * 0.96, c)
    filet = np.exp(-((et - 0.303) / 0.010) ** 2) + np.exp(-((coin - 0.103) / 0.008) ** 2)
    c = c * (1 - np.clip(filet, 0, 1))[..., None] + creme * np.clip(filet, 0, 1)[..., None]
    c = c * (1 + 0.10 * t + 0.0)[..., None] * (1 + 0.05 * n)
    bord = lisse(0.0, 0.012, 0.5 - np.maximum(ax, ay))
    _, e, _ = cellules(r, 26, 1.0)
    craq = (1 - lisse(0, 0.05, e)) * lisse(0.2, 1.4, bruit(r, 3))
    ecl = lisse(1.75, 1.95, bruit(r, 7, 1.5)) * 1.0
    c = c * (0.55 + 0.45 * bord - 0.18 * craq)[..., None]
    c = c * (1 - ecl[..., None]) + ecl[..., None] * np.array([0.74, 0.52, 0.36]) * (0.95 + 0.1 * n)
    return c, 0.6 * bord + 0.04 * t - 0.08 * craq - 0.3 * ecl, 0.16 + 0.35 * craq + 0.6 * ecl + 0.3 * (1 - bord), 0 * craq


def faience_ecailles(r):
    """Tuiles vernissées en écailles (dômes) : une nuance par tuile, quelques tuiles tombées."""
    n = 9
    v = V * (n + 1)
    k = v.astype(int) % (n + 1)
    u = U * 8 + 0.5 * (k % 2)
    b = k * 10 + u.astype(int) % 8
    t = par_bloc(r, b)
    fu, fv = u % 1 - 0.5, v % 1
    forme = lisse(-0.02, 0.05, 0.5 - np.hypot(fu, np.clip(fv - 0.45, 0, 1)) * 1.0) * lisse(0, 0.05, 0.5 - np.abs(fu))
    manque = par_bloc(r, b) > 0.93
    val = 0.80 + 0.16 * t + 0.10 * fv - 0.35 * (1 - forme) + 0.02 * bruit(r, 8, 1.4)
    c = np.stack([val - 0.06 * t, val + 0.02 * t, val + 0.04], -1)
    c = np.where(manque[..., None], np.array([1.0, 0.72, 0.42]) * (0.72 + 0.06 * bruit(r, 9, 1.2))[..., None], c)
    return c, np.where(manque, 0.15, (0.35 + 0.65 * fv) * (0.4 + 0.6 * forme)), np.where(manque, 0.9, 0.2 + 0.3 * (1 - forme)), 0 * val


def _signes(r, lignes, par_ligne, plein=0.86):
    """Écriture inventée : traits, coins et points alignés. Rend l'encre 0..1."""
    g = np.zeros((N, N))
    hl, lc = N / lignes, N / par_ligne
    yy, xx = np.mgrid[0:N, 0:N]
    for i in range(lignes):
        fin = r.integers(int(par_ligne * 0.7), par_ligne + 1)
        for j in range(fin):
            if r.random() > plein:
                continue
            x0, y0 = int(j * lc), int(i * hl)
            bx = slice(x0, min(N, int(x0 + lc))), slice(y0, min(N, int(y0 + hl)))
            X, Y = (xx[bx[1], bx[0]] - x0) / lc, (yy[bx[1], bx[0]] - y0) / hl
            s = np.zeros_like(X)
            for _ in range(r.integers(2, 4)):
                g_ = r.integers(0, 4)
                a, b, c = r.uniform(0.18, 0.75), r.uniform(0.25, 0.75), r.uniform(0.10, 0.2)
                if g_ == 0:
                    s = np.maximum(s, (np.abs(X - a) < 0.075 * (1.35 - Y)) * (Y > 0.18) * (Y < 0.80))
                elif g_ == 1:
                    s = np.maximum(s, (np.abs(Y - b) < 0.055 * (1.3 - X)) * (X > 0.10) * (X < 0.86))
                elif g_ == 2:
                    s = np.maximum(s, np.hypot((X - a) * lc / hl, Y - b) < c * 0.7)
                else:
                    s = np.maximum(s, np.abs(np.hypot((X - a) * lc / hl, Y - 0.5) - 0.2) < 0.045)
            g[bx[1], bx[0]] = np.maximum(g[bx[1], bx[0]], s)
    return (g + np.roll(g, 1, 0) + np.roll(g, 1, 1) + np.roll(g, -1, 0) + np.roll(g, -1, 1)) / 5


def ecriture(r):
    """Lignes gravées dans une écriture inventée, réglées par des filets fins."""
    L = 12
    g = _signes(r, L, 22)
    f = (V * L) % 1
    regle = np.exp(-((f - 0.95) / 0.022) ** 2)
    marge = np.exp(-(((U + 0.5) % 1 - 0.5) / 0.004) ** 2)
    fin, gros = bruit(r, 24, 1.0), bruit(r, 3)
    v = 0.92 + 0.022 * gros + 0.014 * fin - 0.42 * g - 0.10 * regle - 0.12 * marge
    return np.stack([v + 0.01, v, v - 0.02], -1), 0.6 - 0.5 * g - 0.15 * regle - 0.15 * marge + 0.03 * fin, 0.8 + 0.05 * g, 0 * v


def rayon_rouleaux(r):
    """Casiers pleins de rouleaux vus par le bout : spirales de papier, rubans, étiquettes, quelques vides."""
    c = np.ones((N, N, 3)) * np.array([0.13, 0.085, 0.06])
    h = np.zeros((N, N))
    yy, xx = np.mgrid[0:N, 0:N]
    R, rang = N // 26, 0
    pap = np.array([(0.90, 0.80, 0.60), (0.84, 0.72, 0.50), (0.94, 0.87, 0.70), (0.76, 0.62, 0.42), (0.42, 0.54, 0.60), (0.66, 0.38, 0.26)])
    ph = 4
    for et in range(ph):                        # quatre étagères de 3 studs
        bas = (et + 1) * N // ph - 20
        for q in range(3):
            y = bas - R - int(q * R * 1.72)
            for i in range(13):
                x = int((i + 0.5 * (q % 2) + 0.5) * N / 13)
                if r.random() < (0.05, 0.16, 0.42)[q]:
                    continue
                rr = R * r.uniform(0.80, 1.0)
                coul = pap[r.choice(6, p=[.3, .24, .22, .14, .05, .05])] * r.uniform(0.82, 1.05)
                dx = (np.arange(x - R - 1, x + R + 2)) % N
                dy = np.arange(y - R - 1, y + R + 2)
                X, Y = np.meshgrid(np.arange(-R - 1, R + 2), np.arange(-R - 1, R + 2))
                ra, an = np.hypot(X, Y) / rr, np.arctan2(Y, X)
                m = ra < 1
                sp = 0.5 + 0.5 * np.cos(2 * np.pi * (ra * 5 - an / (2 * np.pi)))
                val = (0.66 + 0.34 * sp) * (0.72 + 0.28 * np.sqrt(np.clip(1 - ra ** 2 * 0.8, 0, 1)))
                val = np.where(ra < 0.16, 0.22, val)
                bloc = c[np.ix_(dy, dx)]
                c[np.ix_(dy, dx)] = np.where(m[..., None], coul * val[..., None], bloc)
                bh = h[np.ix_(dy, dx)]
                h[np.ix_(dy, dx)] = np.where(m, 0.55 + 0.25 * np.sqrt(np.clip(1 - ra ** 2, 0, 1)) - 0.1 * (1 - sp) - 0.3 * (ra < 0.16), bh)
        pl = (yy > bas - 2) & (yy < bas + 18)
        bois = 0.33 + 0.03 * bruit(r, 6, 1.2, ax=0.4, ay=6)
        c = np.where(pl[..., None], np.stack([bois * 1.25, bois * 0.85, bois * 0.55], -1), c)
        h = np.where(pl, 0.95, h)
    for q in range(3):
        mx = np.abs(((U - (q + 0.5) / 3 + 0.5) % 1) - 0.5) < 0.011
        c = np.where(mx[..., None], np.array([0.42, 0.28, 0.17]) * (0.9 + 0.1 * bruit(r, 5, 1.2)[..., None]), c)
        h = np.where(mx, 1.0, h)
    return np.clip(c, 0, 1), h, 0.86 + 0 * h, 0 * h


def rayon_tablettes(r):
    """Tablettes d'argile debout, serrées, tranche gravée ; étagères de grès."""
    c = np.ones((N, N, 3)) * np.array([0.16, 0.11, 0.08])
    h = np.zeros((N, N))
    signes = _signes(r, 40, 60, 0.8)
    pal = np.array([(0.82, 0.58, 0.40), (0.74, 0.50, 0.34), (0.86, 0.68, 0.50), (0.66, 0.42, 0.30), (0.78, 0.66, 0.52), (0.36, 0.50, 0.56)])
    gr = bruit(r, 20, 1.0)
    for et in range(3):
        haut, bas = et * N // 3 + 16, (et + 1) * N // 3 - 26
        x = 0
        while x < N - 8:
            w = min(int(r.uniform(26, 58)), N - x)
            if r.random() < 0.06:
                x += w
                continue
            y0 = haut + int(r.uniform(10, 95))
            coul = pal[r.choice(6, p=[.27, .24, .2, .14, .1, .05])] * r.uniform(0.85, 1.06)
            X = (np.arange(w) - w / 2) / (w / 2)
            rel = np.clip(1 - np.abs(X) ** 5, 0, 1)[None]
            z = (slice(y0, bas), slice(x, x + w))
            e = signes[z] * (np.abs(X) < 0.75)[None]
            c[z] = coul * ((0.62 + 0.38 * rel) * (1 - 0.45 * e) + 0.03 * gr[z])[..., None]
            h[z] = 0.35 + 0.4 * rel - 0.25 * e
            x += w + 2
        pl = slice(bas, bas + 26)
        c[pl] = np.array([0.80, 0.68, 0.50]) * (0.86 + 0.05 * gr[pl])[..., None]
        h[pl] = 0.95
    for q in range(2):
        mx = np.abs(((U - (q + 0.5) / 2 + 0.5) % 1) - 0.5) < 0.016
        c = np.where(mx[..., None], np.array([0.78, 0.66, 0.48]) * (0.88 + 0.05 * gr[..., None]), c)
        h = np.where(mx, 1.0, h)
    return np.clip(c, 0, 1), h, 0.88 + 0 * h, 0 * h


def boue_craquelee(r):
    d, e, n = cellules(r, 7, 0.95)
    e = e + 0.02 * bruit(r, 20, 1.0)
    fente = 1 - lisse(0.02, 0.10, e)
    d2, e2, _ = cellules(r, 22, 1.0)
    fine = (1 - lisse(0.0, 0.06, e2)) * 0.5
    t, gros = par_bloc(r, n), bruit(r, 3)
    v = 0.86 + 0.05 * t + 0.03 * gros + 0.10 * lisse(0.25, 0.10, e) * (1 - fente) - 0.52 * fente - 0.12 * fine
    return np.stack([v + 0.01, v, v - 0.03], -1), 0.75 * (1 - fente) + 0.25 * lisse(0.4, 0.08, e) * (1 - fente) - 0.1 * fine, 0.93 + 0 * v, 0 * v


for _n in NEUVES:
    setattr(T, _n, globals()[_n])

if __name__ == "__main__":
    d = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../export/batiments/textures")
    for nom in [a for a in sys.argv[1:] if a in NEUVES] or list(NEUVES):
        T.produire(nom, d)
        print(nom, flush=True)
