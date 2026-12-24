"""Tapis d'herbe en vraie géométrie (Python + numpy, sans Blender), à graine fixe : douze familles de touffes, assemblées en
carreaux de 16 studs. Aucune texture : la couleur finale est portée par les sommets, le jeu la teinte à peine par région.

Un seul squelette pour tous les carreaux, donc un seul GLB : 16 cases de 4 studs, chacune avec un os de sol S (le jeu le pose
sur le relief, ou l'enfonce pour éclaircir et cacher) et un os de vent V, son enfant, qui pousse les pointes des brins.
Chaque carreau existe en deux niveaux : proche (brins courbés, épis, fleurs) et loin (brins larges d'un triangle).
Usage : python herbe_gen.py <sortie.glb>
"""
import json
import math
import struct
import sys

import numpy as np

COTE, CASES = 16.0, 4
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
    if T.loin:
        a, b = T.s(pied - x * 2.0 - UP * 0.2, n, c0, 0), T.s(pied + x * 2.0 - UP * 0.2, n, c0, 0)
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
    n = max(3, round(n * (0.5 if T.loin else 1)))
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
# touffes par carreau, part de trouées, {famille: poids}
COMPOSITIONS = {
    "pre": (150, 0.10, {fetuque: 5, raygrass: 6, bleutee: 2, trefle: 2, plantain: 1, pissenlit: 1, marguerite: 0.6}),
    "haute": (135, 0.06, {dactyle: 5, raygrass: 5, folle: 2, bleutee: 2, achillee: 0.6, scabieuse: 0.6}),
    "fleurie": (140, 0.10, {raygrass: 5, fetuque: 4, marguerite: 2.2, scabieuse: 1.6, achillee: 1.2, pissenlit: 1, trefle: 1.5}),
    "seche": (105, 0.28, {folle: 5, bleutee: 4, fetuque: 3, achillee: 0.6, plantain: 0.5}),
    "rase": (120, 0.30, {fetuque: 8, trefle: 3, plantain: 2, pissenlit: 1.4, bleutee: 1.5}),
    "rive": (110, 0.12, {jonc: 5, raygrass: 4, dactyle: 2, scabieuse: 0.4}),
    "sousbois": (75, 0.34, {fougere: 4, fetuque: 3, trefle: 3, bleutee: 2, plantain: 1}),
}
VARIANTES = 2


def carreau(nom, var, loin):
    n, vide, poids = COMPOSITIONS[nom]
    r = np.random.default_rng([sorted(COMPOSITIONS).index(nom), var])
    T = Tapis(f"{nom}_{var}" + ("_loin" if loin else ""), loin)
    fam, w = list(poids), np.array(list(poids.values()), float)
    # zones de trouée, et taches d'une même famille : une prairie pousse par plaques
    trous = [(r.uniform(-7, 7, 2), r.uniform(0.9, 1.9)) for _ in range(round(vide * 22))]
    taches = [(r.uniform(-8, 8, 2), fam[int(r.choice(len(fam), p=w / w.sum()))]) for _ in range(14)]
    poses = []
    for i in range(n * 3):
        if len(poses) >= n:
            break
        q = r.uniform(-COTE / 2, COTE / 2, 2)
        if any(np.hypot(*(q - c)) < k for c, k in trous) or any(np.hypot(*(q - o)) < 0.42 for o in poses):
            continue
        poses.append(q)
    for i, q in enumerate(poses):
        rr = np.random.default_rng([i, var, 77])  # mêmes touffes aux deux niveaux
        if loin and rr.random() < 0.35:
            continue
        T.case = int(min(CASES - 1, (q[0] + COTE / 2) // PAS)) * CASES + int(min(CASES - 1, (q[1] + COTE / 2) // PAS))
        d = [np.hypot(*(q - c)) for c, _ in taches]
        f = taches[int(np.argmin(d))][1] if rr.random() < 0.62 else fam[int(rr.choice(len(fam), p=w / w.sum()))]
        f(T, rr, np.array([q[0], q[1], 0.0]))
    if not loin:
        for c, k in trous:
            q = np.clip(c, -7, 7)
            T.case = int((q[0] + 8) // PAS) * CASES + int((q[1] + 8) // PAS)
            terre(T, r, np.array([q[0], q[1], 0.0]))
        for _ in range(7):
            q = r.uniform(-7.5, 7.5, 2)
            T.case = int((q[0] + 8) // PAS) * CASES + int((q[1] + 8) // PAS)
            caillou(T, r, np.array([q[0], q[1], 0.0]))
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
    centres = [((i + 0.5) * PAS - 8, (j + 0.5) * PAS - 8) for i in range(CASES) for j in range(CASES)]
    nodes.append({"name": "Racine", "children": []})
    ibm = [np.eye(4, dtype=np.float32)]
    for k, (x, y) in enumerate(centres):
        nodes.append({"name": f"S{k + 1}", "translation": [x, 0, -y], "children": [len(nodes) + 1]})
        nodes[0]["children"].append(len(nodes) - 1)
        nodes.append({"name": f"V{k + 1}"})
        m = np.eye(4, dtype=np.float32)
        m[3, :3] = [-x, 0, y]
        ibm += [m, m]
    skin = {"joints": list(range(len(nodes))), "skeleton": 0, "inverseBindMatrices": acc(np.array(ibm).reshape(-1, 16), 5126, "MAT4")}
    kids = [0]
    for T in tapis:
        P, N = conv(T.P), conv([n / np.linalg.norm(n) for n in T.N])
        C = np.full((len(P), 4), 65535, np.uint16)
        C[:, :3] = np.round(np.array(T.C) * 65535)
        J, W = np.zeros((len(P), 4), np.uint8), np.zeros((len(P), 4), np.float32)
        for i, (c, w) in enumerate(T.W):
            J[i, :2], W[i, :2] = (1 + 2 * c, 2 + 2 * c), (1 - w, w)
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


if __name__ == "__main__":
    L = [carreau(n, v, loin) for n in COMPOSITIONS for v in range(1, VARIANTES + 1) for loin in (False, True)]
    for T in L:
        print(T.nom, len(T.I), "triangles", len(T.P), "sommets")
    ecrire(sys.argv[1], L)
