"""Tapis d'herbe en vraie géométrie (Python + numpy, sans Blender), à graine fixe : un gazon de brins fins, des touffes et des
plantes par-dessus, assemblés en carreaux de 8 studs. Aucune texture : la couleur est portée par les sommets.

Le jeu incline chaque carreau sur le sol : 8 studs suivent le relief sans os. Quatre os de vent V1 à V4 (un par case de
4 studs) poussent les pointes des brins ; sans eux, le carreau reste droit et ne coûte rien au processeur.
Deux niveaux : proche (brins fins, touffes courbées, épis, fleurs) et loin (peu de brins, plus larges, même silhouette).
Usage : python herbe_gen.py <sortie.glb> [apercu.jpg]
"""
import json
import math
import struct
import sys

import numpy as np

COTE, CASES = 8.0, 2
PAS = COTE / CASES
UP = np.array([0.0, 0.0, 1.0])

VERT = ((44, 64, 24), (112, 142, 58))  # pied, pointe
FRAIS = ((40, 70, 26), (128, 164, 66))
SOMBRE = ((34, 56, 28), (84, 118, 54))
SEC = ((92, 88, 44), (192, 172, 100))
BLEUTE = ((44, 66, 40), (118, 146, 92))
TERRE = ((92, 72, 50), (124, 98, 68))


class Tapis:
    def __init__(self, nom, loin):
        self.nom, self.loin = nom, loin
        self.P, self.N, self.C, self.W, self.I = [], [], [], [], []
        self.case = 0
        self.nu = False

    def s(self, p, n, c, w):
        """w : part de la pointe, 0 au pied (os de sol) à 1 (os de vent)."""
        self.P.append(p)
        self.N.append(n)
        self.C.append([min(1.0, max(0.0, v / 255)) for v in c])
        self.W.append((self.case, w))
        return len(self.P) - 1

    def t(self, a, b, c):
        n = np.cross(self.P[b] - self.P[a], self.P[c] - self.P[a])
        self.I.append((a, b, c) if n @ (self.N[a] + self.N[b] + self.N[c]) >= 0 else (a, c, b))


def mix(a, b, t):
    return [x + (y - x) * t for x, y in zip(a, b)]


def brin(T, r, pied, az, h, penche, larg, col, ton=1.0, seg=2):
    """Brin effilé qui se courbe : normales relevées, pour que la touffe s'éclaire comme un volume et non comme des lames."""
    d = np.array([math.cos(az), math.sin(az), 0])
    x = np.array([-d[1], d[0], 0]) * larg / 2
    n = UP * 0.8 + d * 0.45
    n = n / np.linalg.norm(n)
    c0, c1 = [v * ton for v in col[0]], [v * ton for v in col[1]]
    if T.loin or seg == 1:
        e = 2.1 if T.loin else 1.15
        a, b = T.s(pied - x * e - UP * 0.2, n, c0, 0), T.s(pied + x * e - UP * 0.2, n, c0, 0)
        T.t(a, b, T.s(pied + d * penche * h + UP * h, n, c1, 1))
        return pied + d * penche * h + UP * h
    av = None
    for i in range(seg):
        k = i / seg
        p = pied + d * penche * h * k ** 1.8 + UP * (h * k * (1 - 0.10 * k) - (0.2 if i == 0 else 0))
        l = 1 - 0.45 * k
        c = mix(c0, c1, k ** 0.8)
        cur = (T.s(p - x * l, n, c, k ** 1.6), T.s(p + x * l, n, c, k ** 1.6))
        if av:
            T.t(av[0], av[1], cur[1])
            T.t(av[0], cur[1], cur[0])
        av = cur
    bout = pied + d * penche * h + UP * h * 0.90
    T.t(av[0], av[1], T.s(bout, n, c1, 1))
    return bout


def touffe(T, r, c, n, h, ecart, larg, col, penche=(0.15, 0.55), ray=0.22, seg=2):
    ton = r.uniform(0.86, 1.10)
    n = max(3, round(n * (0.42 if T.loin else 1)))
    for i in range(n):
        a = i * 2.39996 + r.uniform(-0.5, 0.5)
        q = ray * math.sqrt(r.random())
        brin(T, r, c + np.array([math.cos(a) * q, math.sin(a) * q, 0]), a + r.uniform(-0.6, 0.6), h * r.uniform(1 - ecart, 1 + ecart), r.uniform(*penche), larg * r.uniform(0.8, 1.25), col, ton * r.uniform(0.92, 1.06), seg)


def losange(T, p, axe, l, larg, c, w=1.0):
    """Épi ou bouton : bipyramide à trois côtés."""
    axe = axe / np.linalg.norm(axe)
    x = np.cross(axe, [0.3, 0.9, 0.1])
    x = x / np.linalg.norm(x)
    y = np.cross(axe, x)
    a, b = T.s(p, UP, [v * 0.8 for v in c], w), T.s(p + axe * l, UP, c, w)
    m = []
    for i in range(3):
        d = x * math.cos(i * 2.094) + y * math.sin(i * 2.094)
        m.append(T.s(p + axe * l * 0.4 + d * larg, (d + UP * 0.4) / np.linalg.norm(d + UP * 0.4), c, w))
    for i in range(3):
        T.t(a, m[i], m[(i + 1) % 3])
        T.t(b, m[i], m[(i + 1) % 3])


def feuille(T, p, az, l, larg, leve, c, w1=0.5):
    """Feuille large couchée (plantain, pissenlit, trèfle) : pliée sur sa nervure."""
    d = np.array([math.cos(az), math.sin(az), 0])
    x = np.array([-d[1], d[0], 0]) * larg / 2
    n = UP + d * 0.2
    a = T.s(p, n, [v * 0.65 for v in c], 0)
    m = p + d * l * 0.5 + UP * l * leve * 0.75
    g, h = T.s(m - x + UP * 0.04, n - x, c, w1 * 0.4), T.s(m + x + UP * 0.04, n + x, c, w1 * 0.4)
    k = T.s(p + d * l * 0.5 + UP * (l * leve * 0.75 - larg * 0.14), n, [v * 0.82 for v in c], w1 * 0.4)
    b = T.s(p + d * l + UP * l * leve, n, [v * 1.08 for v in c], w1)
    for q in ((a, g, k), (a, k, h), (k, g, b), (k, b, h)):
        T.t(*q)


def corolle(T, r, p, ray, petales, c, coeur, incline=0.25, creux=0.15):
    a0 = r.uniform(0, 6.28)
    n = np.array([math.cos(a0) * incline, math.sin(a0) * incline, 1])
    n = n / np.linalg.norm(n)
    x = np.cross(n, [0, 1, 0.1])
    x = x / np.linalg.norm(x)
    y = np.cross(n, x)
    o = T.s(p, n, [v * 0.85 for v in c], 1)
    pas = 6.2832 / petales
    for i in range(petales):
        a = a0 + i * pas
        e = [p + (x * math.cos(b) + y * math.sin(b)) * ray * k + n * ray * creux for b, k in ((a - pas * 0.40, 0.82), (a, 1.0), (a + pas * 0.40, 0.82))]
        q = [T.s(v, n, [w * (0.92 if j == 0 else 1) for w in c], 1) for j, v in enumerate(e)]
        T.t(o, q[0], q[1])
        T.t(o, q[1], q[2])
    if coeur:
        h = T.s(p + n * ray * 0.24, n, coeur, 1)
        q = [T.s(p + (x * math.cos(b) + y * math.sin(b)) * ray * 0.30 + n * ray * 0.10, n, [v * 0.85 for v in coeur], 1) for b in (0, 1.57, 3.14, 4.71)]
        for i in range(4):
            T.t(h, q[i], q[(i + 1) % 4])


def tige_fleur(T, r, c, h, col):
    return brin(T, r, c, r.uniform(0, 6.28), h, r.uniform(0.05, 0.28), 0.05, col, 1.0, 2)


# ------------------------------------------------------------------------------------------------ douze familles
def fetuque(T, r, c):
    touffe(T, r, c, 11, r.uniform(0.55, 0.95), 0.25, 0.055, VERT, (0.2, 0.7), 0.20)


def raygrass(T, r, c):
    touffe(T, r, c, 9, r.uniform(1.0, 1.6), 0.28, 0.085, FRAIS, (0.15, 0.6), 0.24)


def dactyle(T, r, c):
    touffe(T, r, c, 9, r.uniform(1.5, 2.2), 0.22, 0.095, VERT, (0.15, 0.5), 0.28, 3)
    for _ in range(3 if not T.loin else 1):
        b = brin(T, r, c + r.normal(0, 0.12, 3) * [1, 1, 0], r.uniform(0, 6.28), r.uniform(2.2, 3.0), r.uniform(0.08, 0.25), 0.045, (VERT[0], SEC[1]))
        for j in range(3 if not T.loin else 1):
            losange(T, b - UP * 0.16 * j + r.normal(0, 0.04, 3), UP + r.normal(0, 0.5, 3), 0.24, 0.055, (176, 156, 104))


def folle(T, r, c):
    """Folle avoine sèche : tiges blondes et épillets pendants."""
    touffe(T, r, c, 6, r.uniform(1.0, 1.5), 0.25, 0.07, SEC, (0.2, 0.6), 0.2)
    for _ in range(3 if not T.loin else 2):
        b = brin(T, r, c + r.normal(0, 0.15, 3) * [1, 1, 0], r.uniform(0, 6.28), r.uniform(2.0, 2.8), r.uniform(0.2, 0.4), 0.04, SEC)
        for j in range(4 if not T.loin else 1):
            losange(T, b - UP * 0.13 * j + r.normal(0, 0.07, 3), -UP + r.normal(0, 0.35, 3), 0.22, 0.04, (206, 184, 116))


def bleutee(T, r, c):
    touffe(T, r, c, 10, r.uniform(0.9, 1.4), 0.3, 0.06, BLEUTE, (0.3, 0.8), 0.18)


def trefle(T, r, c):
    for i in range(6 if not T.loin else 3):
        p = c + np.array([r.normal(0, 0.35), r.normal(0, 0.35), r.uniform(0.18, 0.42)])
        a, v = r.uniform(0, 6.28), r.uniform(0.85, 1.1)
        for j in range(3):
            feuille(T, p, a + j * 2.094, 0.24, 0.22, 0.10, [k * v for k in (86, 128, 62)], 0.3)


def plantain(T, r, c):
    n, a = 6 if not T.loin else 4, r.uniform(0, 6.28)
    for i in range(n):
        feuille(T, c, a + i * 6.2832 / n + r.uniform(-0.2, 0.2), r.uniform(0.55, 0.95), r.uniform(0.20, 0.32), r.uniform(0.35, 0.85), [k * r.uniform(0.9, 1.1) for k in (92, 126, 56)])
    if not T.loin:
        for _ in range(2):
            b = tige_fleur(T, r, c, r.uniform(1.1, 1.6), VERT)
            losange(T, b - UP * 0.15, UP, 0.42, 0.055, (120, 104, 66))


def pissenlit(T, r, c):
    a = r.uniform(0, 6.28)
    for i in range(5 if not T.loin else 3):
        feuille(T, c, a + i * 1.2566, r.uniform(0.5, 0.75), 0.20, r.uniform(0.15, 0.45), (84, 124, 52))
    for _ in range(2 if not T.loin else 1):
        corolle(T, r, tige_fleur(T, r, c, r.uniform(0.5, 0.95), FRAIS), 0.17, 7, (232, 190, 62), (214, 158, 44), 0.2, 0.05)


def marguerite(T, r, c):
    touffe(T, r, c, 5, 0.8, 0.2, 0.07, VERT)
    for _ in range(3 if not T.loin else 2):
        p = c + r.normal(0, 0.28, 3) * [1, 1, 0]
        corolle(T, r, tige_fleur(T, r, p, r.uniform(1.0, 1.7), VERT), 0.23, 8 if not T.loin else 5, (236, 232, 218), (222, 176, 62), 0.35)


def scabieuse(T, r, c):
    touffe(T, r, c, 5, 0.9, 0.2, 0.06, BLEUTE)
    for _ in range(3 if not T.loin else 1):
        p = c + r.normal(0, 0.25, 3) * [1, 1, 0]
        corolle(T, r, tige_fleur(T, r, p, r.uniform(1.2, 2.0), BLEUTE), 0.20, 6, (138, 122, 184), (176, 164, 206), 0.3, 0.3)


def achillee(T, r, c):
    """Ombelle blanche : bouquet plat de petites têtes."""
    touffe(T, r, c, 4, 0.8, 0.2, 0.08, SOMBRE)
    for _ in range(2 if not T.loin else 1):
        b = tige_fleur(T, r, c + r.normal(0, 0.2, 3) * [1, 1, 0], r.uniform(1.4, 2.1), SOMBRE)
        for j in range(6 if not T.loin else 3):
            q = b + np.array([math.cos(j * 2.4), math.sin(j * 2.4), 0]) * 0.085 * math.sqrt(j) * 1.5 + UP * r.uniform(-0.03, 0.03)
            corolle(T, r, q, 0.10, 4, (228, 222, 204), None, 0.1, 0.0)


def jonc(T, r, c):
    touffe(T, r, c, 10, r.uniform(2.2, 3.4), 0.25, 0.085, SOMBRE, (0.05, 0.28), 0.35, 3)
    if not T.loin and r.random() < 0.6:
        for _ in range(2):
            b = brin(T, r, c + r.normal(0, 0.2, 3) * [1, 1, 0], r.uniform(0, 6.28), r.uniform(3.0, 3.8), 0.08, 0.06, SOMBRE)
            losange(T, b - UP * 0.45, UP, 0.75, 0.095, (98, 68, 44))


def fougere(T, r, c):
    n, a = 6 if not T.loin else 4, r.uniform(0, 6.28)
    for i in range(n):
        az, L = a + i * 6.2832 / n + r.uniform(-0.2, 0.2), r.uniform(1.3, 2.1)
        d = np.array([math.cos(az), math.sin(az), 0])
        x = np.array([-d[1], d[0], 0])
        ton = r.uniform(0.88, 1.1)
        m = 7 if not T.loin else 3
        for j in range(m):
            k = (j + 0.6) / m
            p = c + d * L * k + UP * L * (0.95 * k - 0.72 * k * k)
            lg = L * 0.30 * (1 - k) ** 0.7 + 0.05
            for s in (-1, 1):
                q = [T.s(p - d * 0.07 * L / 2, UP + d * 0.2, [v * ton * (0.6 + 0.4 * k) for v in (66, 104, 48)], k * 0.6),
                     T.s(p + d * 0.13 * L / 2, UP + d * 0.2, [v * ton * (0.7 + 0.4 * k) for v in (76, 116, 52)], k * 0.6),
                     T.s(p + x * s * lg + d * lg * 0.35 - UP * lg * 0.18, UP + x * s * 0.4, [v * ton for v in (110, 146, 66)], k * 0.75)]
                T.t(*q)


def caillou(T, r, c):
    k = r.uniform(0.14, 0.42)
    g = r.uniform(0.8, 1.08)
    h = T.s(c + UP * k * 0.62, UP, [v * g for v in (158, 150, 136)], 0)
    a0, m = r.uniform(0, 6.28), 5
    b = [T.s(c + np.array([math.cos(a0 + i * 1.2566) * k * r.uniform(0.8, 1.3), math.sin(a0 + i * 1.2566) * k * r.uniform(0.8, 1.2), k * r.uniform(-0.1, 0.25)]),
             np.array([math.cos(a0 + i * 1.2566), math.sin(a0 + i * 1.2566), 0.5]), [v * g * 0.72 for v in (150, 142, 128)], 0) for i in range(m)]
    for i in range(m):
        T.t(h, b[i], b[(i + 1) % m])


def terre(T, r, c):
    """Plaque de terre nue, bombée, au bord irrégulier : elle couvre le sol entre les touffes."""
    k, a0, m = r.uniform(0.7, 1.3), r.uniform(0, 6.28), 8
    h = T.s(c + UP * 0.16, UP, TERRE[1], 0)
    b = [T.s(c + np.array([math.cos(a0 + i * 0.7854), math.sin(a0 + i * 0.7854), 0]) * k * r.uniform(0.65, 1.15) - UP * 0.06, UP, [v * r.uniform(0.9, 1.05) for v in TERRE[0]], 0) for i in range(m)]
    for i in range(m):
        T.t(h, b[i], b[(i + 1) % m])
    for _ in range(2):
        caillou(T, r, c + np.array([r.normal(0, k * 0.4), r.normal(0, k * 0.4), 0.06]))


# ------------------------------------------------------------------------------------------------ compositions
def paquerette(T, r, c):
    """Pâquerette rase : rosette et deux ou trois petites fleurs."""
    for i in range(4 if not T.loin else 2):
        feuille(T, c, i * 1.57 + r.uniform(-0.3, 0.3), r.uniform(0.18, 0.28), 0.12, 0.2, (88, 124, 54))
    for _ in range(3 if not T.loin else 1):
        corolle(T, r, tige_fleur(T, r, c + r.normal(0, 0.14, 3) * [1, 1, 0], r.uniform(0.28, 0.5), FRAIS), 0.105 if not T.loin else 0.14, 6, (238, 234, 224), (222, 176, 62) if not T.loin else None, 0.2)


def bouton_or(T, r, c):
    touffe(T, r, c, 4, 0.7, 0.2, 0.06, FRAIS)
    for _ in range(3 if not T.loin else 1):
        corolle(T, r, tige_fleur(T, r, c + r.normal(0, 0.2, 3) * [1, 1, 0], r.uniform(0.8, 1.3), FRAIS), 0.12, 5, (232, 196, 58), None, 0.25, 0.35)


def ortie(T, r, c):
    """Mauvaise herbe dressée : tiges carrées, feuilles opposées qui rapetissent vers le haut."""
    for _ in range(3 if not T.loin else 2):
        p, h = c + r.normal(0, 0.16, 3) * [1, 1, 0], r.uniform(1.0, 1.7)
        brin(T, r, p, r.uniform(0, 6.28), h, 0.06, 0.05, SOMBRE)
        m = 4 if not T.loin else 2
        for j in range(m):
            k = (j + 1) / m
            for a in (j * 1.57, j * 1.57 + 3.14):
                feuille(T, p + UP * h * k * 0.92, a, 0.42 * (1.15 - 0.6 * k), 0.20 * (1.2 - 0.6 * k), -0.25, (70, 106, 48), 0.4 + 0.5 * k)


# gazon : brins par stud carré, hauteur, couleurs ; touffes et plantes par carreau : (nombre, {famille: poids}) ; part de trouées
COMPOSITIONS = {
    "rase": dict(brins=8.0, haut=(0.28, 0.62), tons=(VERT, FRAIS, VERT), touffes=(9, {fetuque: 5, bleutee: 1}), plantes=(8, {trefle: 4, paquerette: 3, plantain: 2, pissenlit: 1.4}), vide=0.22),
    "bord": dict(brins=3.2, haut=(0.25, 0.70), tons=(VERT, SEC, VERT), touffes=(11, {fetuque: 5, raygrass: 1, bleutee: 2}), plantes=(5, {plantain: 3, pissenlit: 2, trefle: 2, ortie: 0.6}), vide=0.45, terre=1),
    "pre": dict(brins=8.5, haut=(0.55, 1.15), tons=(VERT, FRAIS, VERT, BLEUTE), touffes=(20, {fetuque: 4, raygrass: 6, bleutee: 2}), plantes=(5, {trefle: 2, bouton_or: 2, marguerite: 0.8, plantain: 1, achillee: 0.5}), vide=0.12),
    "fleurie": dict(brins=7.5, haut=(0.55, 1.20), tons=(FRAIS, VERT, VERT), touffes=(15, {raygrass: 5, fetuque: 3, bleutee: 1}), plantes=(11, {marguerite: 3, scabieuse: 2, bouton_or: 3, achillee: 1.4, trefle: 1}), vide=0.12),
    "haute": dict(brins=7.0, haut=(0.9, 1.7), tons=(VERT, FRAIS, VERT, SEC), touffes=(20, {dactyle: 5, raygrass: 4, folle: 2, bleutee: 1.5}), plantes=(4, {achillee: 1, scabieuse: 1, marguerite: 1, ortie: 0.8}), vide=0.08),
    "seche": dict(brins=5.5, haut=(0.5, 1.1), tons=(SEC, VERT, SEC, BLEUTE), touffes=(16, {folle: 4, bleutee: 4, fetuque: 3}), plantes=(3, {achillee: 1, plantain: 1}), vide=0.30, terre=1),
    "rive": dict(brins=6.0, haut=(0.6, 1.3), tons=(SOMBRE, VERT, FRAIS), touffes=(14, {jonc: 4, raygrass: 4, dactyle: 2}), plantes=(4, {scabieuse: 1, bouton_or: 1, ortie: 1}), vide=0.15),
    "sousbois": dict(brins=2.6, haut=(0.3, 0.7), tons=(SOMBRE, VERT), touffes=(7, {fetuque: 4, bleutee: 2}), plantes=(7, {fougere: 4, trefle: 3, ortie: 0.6}), vide=0.35, terre=1),
}
VARIANTES = 3
BORNES = {False: (650, 1900), True: (90, 420)}  # triangles par carreau de 8 studs


def carreau(nom, var, loin):
    C = COMPOSITIONS[nom]
    r = np.random.default_rng([sorted(COMPOSITIONS).index(nom), var])
    T = Tapis(f"{nom}_{var}" + ("_loin" if loin else ""), loin)
    demi = COTE / 2
    trous = [(r.uniform(-demi, demi, 2), r.uniform(0.45, 1.05)) for _ in range(round(C["vide"] * 16))]
    # densité et teinte par plaques douces : aucun semis régulier, aucune couleur unie
    ph = r.uniform(0, 6.28, 6)
    onde = lambda q: 0.5 + 0.25 * math.sin(q[0] * 1.1 + ph[0] + math.sin(q[1] * 0.7 + ph[1])) + 0.25 * math.sin(q[1] * 1.3 + ph[2] + math.sin(q[0] * 0.9 + ph[3]))
    libre = lambda q, m=1.0: not any(np.hypot(*(q - c)) < k * m for c, k in trous)

    def case(q):
        T.case = int(np.clip((q[0] + demi) // PAS, 0, CASES - 1)) * CASES + int(np.clip((q[1] + demi) // PAS, 0, CASES - 1))
        return np.array([q[0], q[1], 0.0])

    n = round(C["brins"] * COTE * COTE * (0.20 if loin else 1))
    for i in range(n):
        q = r.uniform(-demi, demi, 2)
        o = onde(q)
        if r.random() > 0.55 + 0.6 * o or not libre(q):
            continue
        ton = C["tons"][min(len(C["tons"]) - 1, int((o * 0.8 + r.uniform(0, 0.35)) * len(C["tons"])))]
        h = r.uniform(*C["haut"]) * (0.72 + 0.5 * o)
        brin(T, r, case(q), r.uniform(0, 6.28), h, r.uniform(0.12, 0.60), r.uniform(0.050, 0.085), ton, r.uniform(0.82, 1.12), 1 if h < 0.75 or i % 3 else 2)
    for (nb, poids), ecart in ((C["touffes"], 0.7), (C["plantes"], 0.9)):
        fam, w = list(poids), np.array(list(poids.values()), float)
        coeurs = [(r.uniform(-demi, demi, 2), fam[int(r.choice(len(fam), p=w / w.sum()))]) for _ in range(5)]
        for i in range(nb):
            rr = np.random.default_rng([i, var, 77, nb])  # mêmes touffes aux deux niveaux
            q = rr.uniform(-demi, demi, 2)
            if not libre(q, 0.8) or (loin and rr.random() < 0.30):
                continue
            f = coeurs[int(np.argmin([np.hypot(*(q - c)) for c, _ in coeurs]))][1] if rr.random() < 0.6 else fam[int(rr.choice(len(fam), p=w / w.sum()))]
            f(T, rr, case(q))
    if not loin:
        for c, k in trous[: 2 * C.get("terre", 0)]:
            terre(T, r, case(np.clip(c, -3.2, 3.2)))
        for _ in range(2):
            caillou(T, r, case(r.uniform(-3.7, 3.7, 2)))
    return T


def ecrire(chemin, tapis):
    buf, views, accs, meshes, nodes = bytearray(), [], [], [], []

    def acc(arr, ct, typ, cible=None, **kw):
        while len(buf) % 4:
            buf.append(0)
        views.append(dict(buffer=0, byteOffset=len(buf), byteLength=arr.nbytes, **({"target": cible} if cible else {})))
        buf.extend(arr.tobytes())
        accs.append(dict(bufferView=len(views) - 1, componentType=ct, count=len(arr), type=typ, **kw))
        return len(accs) - 1

    conv = lambda A: np.array(A, np.float32)[:, [0, 2, 1]] * np.array([1, 1, -1], np.float32)
    centres = [((i + 0.5) * PAS - COTE / 2, (j + 0.5) * PAS - COTE / 2) for i in range(CASES) for j in range(CASES)]
    nodes.append({"name": "Racine", "children": list(range(1, len(centres) + 1))})
    ibm = [np.eye(4, dtype=np.float32)]
    for k, (x, y) in enumerate(centres):
        nodes.append({"name": f"V{k + 1}", "translation": [x, 0, -y]})
        m = np.eye(4, dtype=np.float32)
        m[3, :3] = [-x, 0, y]
        ibm.append(m)
    skin = {"joints": list(range(len(nodes))), "skeleton": 0, "inverseBindMatrices": acc(np.array(ibm).reshape(-1, 16), 5126, "MAT4")}
    kids = [0]
    for T in tapis:
        P, N = conv(T.P), conv([n / np.linalg.norm(n) for n in T.N])
        C = np.full((len(P), 4), 65535, np.uint16)
        C[:, :3] = np.round(np.array(T.C) * 65535)
        J, W = np.zeros((len(P), 4), np.uint8), np.zeros((len(P), 4), np.float32)
        for i, (c, w) in enumerate(T.W):
            J[i, :2], W[i, :2] = (0, 1 + c), (1 - w, w)
        at = {"POSITION": acc(P, 5126, "VEC3", 34962, min=P.min(0).tolist(), max=P.max(0).tolist()), "NORMAL": acc(N, 5126, "VEC3", 34962),
              "COLOR_0": acc(C, 5123, "VEC4", 34962, normalized=True), "JOINTS_0": acc(J, 5121, "VEC4", 34962), "WEIGHTS_0": acc(W, 5126, "VEC4", 34962)}
        meshes.append({"name": f"herbe__{T.nom}", "primitives": [{"attributes": at, "indices": acc(np.array(T.I, np.uint32).reshape(-1), 5125, "SCALAR", 34963), "material": 0}]})
        nodes.append({"name": f"herbe__{T.nom}", "mesh": len(meshes) - 1, "skin": 0})
        kids.append(len(nodes) - 1)
    nodes.append({"name": "herbe", "children": kids})
    doc = {"asset": {"version": "2.0", "generator": "RobloxForge herbe"}, "scene": 0, "scenes": [{"nodes": [len(nodes) - 1]}], "nodes": nodes, "meshes": meshes, "skins": [skin],
           "materials": [{"name": "Herbe", "doubleSided": True, "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": 1, "baseColorFactor": [1, 1, 1, 1]}}]}
    while len(buf) % 4:
        buf.append(0)
    doc.update(accessors=accs, bufferViews=views, buffers=[{"byteLength": len(buf)}])
    js = json.dumps(doc, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    with open(chemin, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(buf)))
        f.write(struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(buf), 0x004E4942) + bytes(buf))


def apercu(chemin, L):
    """Vue rasante d'un pré fait des carreaux d'une composition, par la trame du dossier arbres_premium."""
    import os

    ici = os.path.dirname(os.path.abspath(__file__))
    sys.path.insert(0, os.path.join(ici, "..", "arbres_premium"))
    from PIL import Image

    L2 = {T.nom: T for T in L}
    ims = []
    for nom in COMPOSITIONS:
        ims.append(trame([(L2[f"{nom}_{1 + (i * 2 + j) % VARIANTES}" + ("" if j < 2 else "_loin")], (i - 1.5) * COTE, j * COTE, (i + j) % 4) for j in range(4) for i in range(4)]))
    o = Image.new("RGB", (ims[0].width * 2, ims[0].height * ((len(ims) + 1) // 2)))
    for k, im in enumerate(ims):
        o.paste(im, (k % 2 * im.width, k // 2 * im.height))
    o.save(chemin, quality=88)


def trame(poses, W=1000, H=560, oeil=4.6, recul=9.0, foc=900.0):
    """Petit rendu à profondeur (numpy) : caméra à hauteur de joueur, lumière haute."""
    from PIL import Image

    ss = 2
    W, H, foc = W * ss, H * ss, foc * ss
    img = np.zeros((H, W, 3), np.float32)
    img[:] = (150, 190, 215)
    hz = int(H * 0.30)
    img[hz:] = (58, 78, 36)
    prof = np.full((H, W), 1e9, np.float32)
    sol = np.arange(H)
    d = oeil * foc / np.maximum(sol - hz, 1)
    prof[hz + 1 :] = np.minimum(1e8, d[hz + 1 :, None] + 0.6)
    lum = np.array([0.4, -0.5, 0.76])
    for T, ox, oy, q in poses:
        P, C, N = np.array(T.P), np.array(T.C), np.array(T.N)
        for _ in range(q):
            P, N = np.stack([-P[:, 1], P[:, 0], P[:, 2]], 1), np.stack([-N[:, 1], N[:, 0], N[:, 2]], 1)
        N = N / np.linalg.norm(N, axis=1, keepdims=True)
        C = C * (0.55 + 0.6 * np.clip(N @ lum, 0, 1))[:, None] * 255
        x, y, z = P[:, 0] + ox, P[:, 1] + oy + recul, P[:, 2]
        X, Y = W / 2 + x / np.maximum(y, 0.5) * foc, hz + (oeil - z) / np.maximum(y, 0.5) * foc
        for a, b, c in T.I:
            if min(y[a], y[b], y[c]) < 1.5:
                continue
            x0, x1 = max(0, int(min(X[a], X[b], X[c]))), min(W - 1, int(max(X[a], X[b], X[c])) + 1)
            y0, y1 = max(0, int(min(Y[a], Y[b], Y[c]))), min(H - 1, int(max(Y[a], Y[b], Y[c])) + 1)
            if x1 <= x0 or y1 <= y0:
                continue
            aire = (X[b] - X[a]) * (Y[c] - Y[a]) - (X[c] - X[a]) * (Y[b] - Y[a])
            if abs(aire) < 1e-6:
                continue
            yy, xx = np.mgrid[y0:y1, x0:x1] + 0.5
            u = ((X[b] - xx) * (Y[c] - yy) - (X[c] - xx) * (Y[b] - yy)) / aire
            v = ((X[c] - xx) * (Y[a] - yy) - (X[a] - xx) * (Y[c] - yy)) / aire
            w = 1 - u - v
            zz = u * y[a] + v * y[b] + w * y[c]
            m = (u >= 0) & (v >= 0) & (w >= 0) & (zz < prof[y0:y1, x0:x1])
            if m.any():
                prof[y0:y1, x0:x1][m] = zz[m]
                img[y0:y1, x0:x1][m] = (u[..., None] * C[a] + v[..., None] * C[b] + w[..., None] * C[c])[m]
    return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).resize((W // ss, H // ss), Image.LANCZOS)


if __name__ == "__main__":
    L = [carreau(n, v, loin) for n in COMPOSITIONS for v in range(1, VARIANTES + 1) for loin in (False, True)]
    for T in L:
        bas, haut = BORNES[T.loin]
        print(f"{T.nom:18s} {len(T.I):5d} triangles {len(T.P):5d} sommets  {max(p[2] for p in T.P):.1f} studs", "" if bas <= len(T.I) <= haut else "HORS BORNES")
    ecrire(sys.argv[1], L)
    if len(sys.argv) > 2:
        apercu(sys.argv[2], L)
