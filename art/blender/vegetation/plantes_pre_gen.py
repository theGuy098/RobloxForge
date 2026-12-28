"""Touffes d'herbe et plantes de pré du Val d'Aube : 12 carreaux de 8 x 8 studs en cartes de feuillage (demande 3D n° 12).

    python3 plantes_pre_gen.py atlas          -> art/export/vegetation/plantes_pre.png (1024, gris + alpha)
    python3 plantes_pre_gen.py glb [nom ...]  -> art/export/carte/plantes_pre/ : <nom>.glb (proche, os), _LOD1, _LOD2, manifeste

Même méthode que les arbres : texture grise à découpe alpha, toute la couleur dans les sommets (COLOR_0), donc un seul
maillage et une seule matière par carreau (les fleurs d'aube ajoutent un petit maillage « lueur » en Neon).
Repère : Z en haut, studs, carreau centré sur (0, 0), sol à z = 0, pieds enterrés de 0,5. Os V1 à V4 comme herbe.glb.
"""
import json
import math
import os
import struct
import sys
import zlib

import numpy as np
from PIL import Image, ImageDraw

ICI = os.path.dirname(os.path.abspath(__file__))
ATLAS = os.path.join(ICI, "..", "..", "export", "vegetation", "plantes_pre.png")
DOSSIER = os.path.join(ICI, "..", "..", "export", "carte", "plantes_pre")
UP = np.array([0.0, 0.0, 1.0])
COTE, ENTERRE = 8.0, 0.5

# cases de l'atlas : (colonne, ligne, largeur, hauteur) en pas de 128 px
CASES = dict(
    court=(0, 0, 2, 2), court2=(2, 0, 2, 2), haut=(4, 0, 2, 3), sec=(6, 0, 2, 3), epis=(0, 2, 2, 3), fougere=(2, 2, 2, 3),
    roseau=(4, 3, 2, 5), massette=(6, 3, 1, 2), lavande=(7, 3, 1, 3), ortie=(0, 5, 2, 3), dent=(6, 5, 1, 2),
    trefle=(2, 6, 2, 2), marguerite=(2, 5, 1, 1), coquelicot=(3, 5, 1, 1), bleuet=(7, 6, 1, 1), pissenlit=(7, 7, 1, 1),
    aube=(6, 7, 1, 1))


# ================================================================================================ atlas
def atlas():
    S = 2  # suréchantillonnage

    def toile(nom):
        _, _, l, h = CASES[nom]
        L, H = l * 128 * S, h * 128 * S
        g, a = Image.new("L", (L, H), 205), Image.new("L", (L, H), 0)
        return (ImageDraw.Draw(g), ImageDraw.Draw(a), g, a, L, H, np.random.default_rng(zlib.crc32(nom.encode())))

    def poly(c, pts, ton):
        c[0].polygon(pts, fill=int(min(255, ton * 255)))
        c[1].polygon(pts, fill=255)

    def lame(c, x0, y0, x1, y1, larg, ton, courbe=0.0, n=10, pointe=True, nervure=True):
        """Brin effilé de (x0, y0) à (x1, y1) en pixels, plié de `courbe` pixels ; une moitié plus sombre."""
        cx, cy = (x0 + x1) / 2 + courbe, (y0 + y1) / 2 - abs(courbe) * 0.5
        G, D, M = [], [], []
        for i in range(n + 1):
            t = i / n
            x = (1 - t) ** 2 * x0 + 2 * t * (1 - t) * cx + t * t * x1
            y = (1 - t) ** 2 * y0 + 2 * t * (1 - t) * cy + t * t * y1
            dx, dy = 2 * (1 - t) * (cx - x0) + 2 * t * (x1 - cx), 2 * (1 - t) * (cy - y0) + 2 * t * (y1 - cy)
            k = math.hypot(dx, dy) or 1
            w = larg / 2 * ((1 - t ** 2.2) * 0.92 + 0.08 if pointe else 1.0)
            G.append((x - dy / k * w, y + dx / k * w))
            D.append((x + dy / k * w, y - dx / k * w))
            M.append((x, y))
        for i in range(n):
            f = 0.82 + 0.22 * i / n
            poly(c, [G[i], G[i + 1], M[i + 1], M[i]], ton * f)
            poly(c, [M[i], M[i + 1], D[i + 1], D[i]], ton * f * (0.86 if nervure else 1.0))

    def gerbe(c, n, larg, hmin, ouvert, plie=0.14):
        L, H, r = c[4], c[5], c[6]
        for i in range(n):
            k = (i + r.uniform(0.1, 0.9)) / n
            x0 = L * (0.5 + (k - 0.5) * 0.55 + r.uniform(-0.05, 0.05))
            x1 = min(L * 0.96, max(L * 0.04, x0 + L * (k - 0.5) * ouvert + L * r.uniform(-0.13, 0.13)))
            h = H * r.uniform(hmin, 0.97) * (1 - 0.25 * abs(k - 0.5))
            lame(c, x0, H + 4, x1, H - h, larg * S * r.uniform(0.7, 1.25), r.uniform(0.70, 1.0), r.uniform(-plie, plie) * L)

    def epi(c, x, y, a, long_, gr, ton):
        r = c[6]
        for i in range(9):
            t = i / 9
            px, py = x + math.sin(a) * long_ * t, y - math.cos(a) * long_ * t
            for s in (-1, 1):
                b = a + s * r.uniform(0.35, 0.6)
                lame(c, px, py, px + math.sin(b) * gr * 2.2, py - math.cos(b) * gr * 2.2, gr, ton * r.uniform(0.85, 1.0), 0, 4)

    def feuille(c, cx, base, long_, demi, ton, dents=14, angle=0.0):
        """Feuille dentée à nervures, base en (cx, base), axe vers le haut tourné de `angle`."""
        ca, sa = math.cos(angle), math.sin(angle)
        au = lambda u, v: (cx + u * ca + v * sa, base + u * sa - v * ca)
        cotes = {}
        for s in (-1, 1):
            pts = []
            for i in range(dents * 2 + 1):
                t = i / (dents * 2)
                w = demi * (math.sin(math.pi * min(1, t * 0.90 + 0.06)) ** 0.8) * (1 - 0.55 * t ** 3) * (1.0 if i % 2 else 0.84)
                pts.append(au(s * w if t < 1 else 0, long_ * t))
            poly(c, [au(0, 0)] + pts + [au(0, long_)], ton * (1.0 if s < 0 else 0.86))
            cotes[s] = pts
        lame(c, *au(0, 0), *au(0, long_ * 0.95), max(3, demi * 0.09), min(1, ton * 1.18), 0, 8, nervure=False)
        for i in range(1, 6):
            v = long_ * i / 7
            for s in (-1, 1):
                w = demi * 0.75 * math.sin(math.pi * min(1, i / 7 + 0.1))
                lame(c, *au(0, v), *au(s * w, v + long_ * 0.11), max(2, demi * 0.045), min(1, ton * 1.12), 0, 5, nervure=False)

    def petales(c, n, r0, r1, larg, ton, bord=1.0, coeur=None, dec=0.0):
        L, H, r = c[4], c[5], c[6]
        for i in range(n):
            a = dec + 2 * math.pi * i / n + r.uniform(-0.08, 0.08)
            d, t = (math.cos(a), math.sin(a)), (-math.sin(a), math.cos(a))
            R = r1 * L * r.uniform(0.86, 1.0)
            p = lambda q, w: (L / 2 + d[0] * q + t[0] * w, H / 2 + d[1] * q + t[1] * w)
            w = larg * L / 2
            poly(c, [p(r0 * L, -w * 0.3), p(R * 0.65, -w), p(R * 0.93, -w * 0.75), p(R * bord, 0), p(R * 0.93, w * 0.75), p(R * 0.65, w), p(r0 * L, w * 0.3)], ton * r.uniform(0.9, 1.0))
            lame(c, *p(r0 * L, 0), *p(R * 0.8, 0), 3 * S, ton * 0.80, 0, 4, nervure=False)
        if coeur:
            c[0].ellipse([L * (0.5 - coeur), H * (0.5 - coeur), L * (0.5 + coeur), H * (0.5 + coeur)], fill=90)
            c[1].ellipse([L * (0.5 - coeur), H * (0.5 - coeur), L * (0.5 + coeur), H * (0.5 + coeur)], fill=255)

    T = {}
    for nom in CASES:
        c = toile(nom)
        L, H, r = c[4], c[5], c[6]
        if nom in ("court", "court2"):
            gerbe(c, 26 if nom == "court" else 20, 11 if nom == "court" else 13, 0.42, 0.55)
        elif nom == "haut":
            gerbe(c, 24, 10, 0.50, 0.45, 0.30)
        elif nom == "sec":
            gerbe(c, 30, 7, 0.45, 0.50, 0.22)
        elif nom == "epis":
            gerbe(c, 14, 8, 0.30, 0.55)
            for i in range(8):
                x0 = L * (0.36 + 0.28 * i / 7)
                x1 = L * (0.14 + 0.72 * (i + r.uniform(0.2, 0.8)) / 8)
                y1 = H * r.uniform(0.17, 0.42)
                lame(c, x0, H, x1, y1, 5 * S, 0.74, r.uniform(-0.05, 0.05) * L)
                epi(c, x1, y1 + 4, (x1 - x0) / H * 1.2 + r.uniform(-0.2, 0.2), H * r.uniform(0.11, 0.16), 6 * S, 1.0)
        elif nom == "fougere":
            lame(c, L / 2, H, L / 2, H * 0.03, 9 * S, 0.62, 0, 12)
            for i in range(15):
                t = i / 15
                y = H * (0.90 - 0.86 * t)
                lg = L * 0.47 * math.sin(math.pi * (0.16 + 0.80 * t)) ** 0.8
                for s in (-1, 1):
                    feuille(c, L / 2, y + r.uniform(-4, 4) * S, lg, lg * 0.17 + 3 * S, r.uniform(0.82, 1.0), 8, s * (1.35 - 0.45 * t))
            feuille(c, L / 2, H * 0.10, H * 0.085, L * 0.05, 0.95, 5)
        elif nom == "roseau":
            for i in range(11):
                k = (i + r.uniform(0.2, 0.8)) / 11
                x0 = L * (0.30 + 0.40 * k)
                x1 = L * min(0.95, max(0.05, k + r.uniform(-0.12, 0.12)))
                lame(c, x0, H + 4, x1, H * r.uniform(0.02, 0.38), r.uniform(12, 19) * S, r.uniform(0.72, 1.0), r.uniform(-0.12, 0.12) * L, 14)
        elif nom == "massette":
            lame(c, L / 2, H * 0.80, L / 2, 4, 5 * S, 0.75)
            c[0].rounded_rectangle([L * 0.30, H * 0.17, L * 0.70, H * 0.66], L * 0.2, fill=215)
            c[1].rounded_rectangle([L * 0.30, H * 0.17, L * 0.70, H * 0.66], L * 0.2, fill=255)
            for _ in range(260):
                x, y = r.uniform(L * 0.33, L * 0.67), r.uniform(H * 0.19, H * 0.63)
                c[0].ellipse([x, y, x + 3 * S, y + 6 * S], fill=int(r.uniform(150, 255)))
            c[0].rectangle([0, H * 0.82, L, H], fill=255)  # carré plein (tiges, cœurs)
            c[1].rectangle([0, H * 0.82, L, H], fill=255)
        elif nom == "lavande":
            lame(c, L / 2, H, L / 2, H * 0.08, 7 * S, 0.60, 0, 10, pointe=False)
            for i in range(38):
                t = i / 38
                y = H * (0.50 - 0.46 * t)
                x = L / 2 + (1 if i % 2 else -1) * L * 0.17 * (1 - 0.65 * t) * r.uniform(0.4, 1.2)
                w, h = L * 0.13 * (1 - 0.45 * t), L * 0.19 * (1 - 0.4 * t)
                v = int(255 * r.uniform(0.70, 1.0))
                c[0].ellipse([x - w, y - h, x + w, y + h], fill=v)
                c[1].ellipse([x - w, y - h, x + w, y + h], fill=255)
            for s in (-1, 1):
                for k in (0.96, 0.82):
                    lame(c, L / 2, H * k, L / 2 + s * L * 0.42, H * (k - 0.17), 10 * S, 0.72, s * L * 0.1)
        elif nom == "ortie":
            feuille(c, L / 2, H * 0.97, H * 0.94, L * 0.46, 0.98, 16)
        elif nom == "dent":  # feuille de pissenlit, à dents de lion
            for s in (-1, 1):
                pts = [(L / 2, H)]
                for i in range(1, 7):
                    y = H * (1 - i / 7.2)
                    w = L * (0.10 + 0.38 * math.sin(math.pi * i / 8))
                    pts += [(L / 2 + s * w, y + H * 0.035), (L / 2 + s * w * 0.35, y - H * 0.03)]
                poly(c, pts + [(L / 2, H * 0.03)], 0.97 if s < 0 else 0.84)
            lame(c, L / 2, H, L / 2, H * 0.08, 7 * S, 1.0, 0, 8, nervure=False)
        elif nom == "trefle":
            places = [(x + r.uniform(-0.05, 0.05), y + r.uniform(-0.05, 0.05)) for y in (0.19, 0.50, 0.81) for x in (0.19, 0.50, 0.81)]
            for x, y in places:
                a0, R = r.uniform(0, 6.28), L * r.uniform(0.11, 0.155)
                ton = r.uniform(0.72, 1.0)
                for i in range(3):
                    a = a0 + i * 2 * math.pi / 3
                    p = lambda q, da: (x * L + math.cos(a + da) * q, y * H + math.sin(a + da) * q)
                    poly(c, [p(0, 0), p(R * 0.75, -0.95), p(R, -0.60), p(R * 1.02, -0.25), p(R * 0.82, 0), p(R * 1.02, 0.25), p(R, 0.60), p(R * 0.75, 0.95)], ton)
                    lame(c, *p(0, 0), *p(R * 0.75, 0), 2.5 * S, ton * 0.75, 0, 4, nervure=False)
                    c[0].line([p(R * 0.45, -0.6), p(R * 0.66, 0), p(R * 0.45, 0.6)], fill=int(min(255, ton * 300)), width=3 * S)
        elif nom == "marguerite":
            petales(c, 15, 0.08, 0.49, 0.13, 1.0)
        elif nom == "coquelicot":
            petales(c, 5, 0.02, 0.49, 0.62, 0.98, 0.95)
            petales(c, 9, 0.02, 0.15, 0.09, 0.22, coeur=0.09)
        elif nom == "bleuet":
            petales(c, 11, 0.05, 0.49, 0.17, 1.0, 0.78)
            petales(c, 8, 0.02, 0.24, 0.10, 0.62, coeur=0.07, dec=0.3)
        elif nom == "pissenlit":
            petales(c, 24, 0.02, 0.49, 0.075, 1.0)
            petales(c, 16, 0.02, 0.33, 0.07, 0.86, dec=0.2)
            petales(c, 9, 0.0, 0.17, 0.08, 0.72, dec=0.4)
        elif nom == "aube":
            petales(c, 6, 0.04, 0.49, 0.27, 0.98, 1.0)
            petales(c, 6, 0.02, 0.26, 0.16, 0.74, dec=math.pi / 6, coeur=0.08)
        T[nom] = c

    G, A = Image.new("L", (1024, 1024), 205), Image.new("L", (1024, 1024), 0)
    for nom, c in T.items():
        col, lig, l, h = CASES[nom]
        t = (l * 128, h * 128)
        a = np.array(c[3].resize(t, Image.LANCZOS))
        a[:, :2] = a[:, -2:] = 0  # marge : pas de bavure d'une case à l'autre
        a[:2, :] = 0
        if nom == "massette":
            a[int(t[1] * 0.84):, :] = 255
        G.paste(c[2].resize(t, Image.LANCZOS), (col * 128, lig * 128))
        A.paste(Image.fromarray(a), (col * 128, lig * 128))
    Image.merge("RGBA", (G, G, G, A)).save(ATLAS, optimize=True)
    print("atlas", os.path.getsize(ATLAS) // 1024, "ko")


# ================================================================================================ maillage
def unit(v):
    return v / (np.linalg.norm(v) or 1)


def dirz(a):
    return np.array([math.cos(a), math.sin(a), 0.0])


def mix(a, b, t):
    return [x + (y - x) * t for x, y in zip(a, b)]


class Maille:
    def __init__(self):
        self.P, self.N, self.C, self.UV, self.W, self.I = [], [], [], [], [], []

    def s(self, p, n, c, uv, os_, w):
        self.P.append(np.asarray(p, float))
        self.N.append(unit(np.asarray(n, float)))
        self.C.append([min(1.0, max(0.0, v / 255)) for v in c])
        self.UV.append(uv)
        self.W.append((os_, min(1.0, max(0.0, w))))
        return len(self.P) - 1

    def quad(self, a, b, c, d):
        self.I += [(a, b, c), (a, c, d)]


def uv(case, u, v):
    """u de gauche à droite, v de bas (0) en haut (1) dans la case."""
    if case == "massette":  # le bas de la case porte le carré plein des tiges
        v = 0.19 + 0.81 * v
    col, lig, l, h = CASES[case]
    return ((col * 128 + 1 + u * (l * 128 - 2)) / 1024, (lig * 128 + 1 + (1 - v) * (h * 128 - 2)) / 1024)


PLEIN = ((6 * 128 + 64) / 1024, (3 * 128 + 236) / 1024)


def os_de(c):
    """V1 (-x, -y), V2 (-x, +y), V3 (+x, -y), V4 (+x, +y), comme herbe.glb."""
    return 1 + (2 if c[0] >= 0 else 0) + (1 if c[1] >= 0 else 0)


def carte(m, case, pied, az, larg, haut, penche, c0, c1, os_, seg=2, souple=1.0, sol=True, cintre=0.12):
    """Carte debout : axe de base `az` (direction de la largeur), courbée vers le côté de `penche` studs au sommet."""
    x = dirz(az)
    d = np.array([-x[1], x[0], 0])
    z0 = -ENTERRE if sol else pied[2]
    v0 = 0.0
    total = haut + (ENTERRE if sol else 0)
    n = unit(UP * 0.85 + d * 0.5 * (1 if penche >= 0 else -1))
    rangs = []
    for i in range(seg + 1):
        k = i / seg
        z = z0 + total * k
        f = max(0.0, (z - (0 if sol else z0)) / haut)
        centre = np.array([pied[0], pied[1], z - abs(penche) * 0.25 * f * f]) + d * (penche * f ** 1.7 + (cintre * larg if 0 < i < seg else 0))
        c = mix(c0, c1, min(1, f) ** 0.8)
        w = souple * f ** 1.5
        rangs.append((m.s(centre - x * larg / 2, n - x * 0.25, c, uv(case, 0, v0 + k), os_, w),
                      m.s(centre + x * larg / 2, n + x * 0.25, c, uv(case, 1, v0 + k), os_, w)))
    for a, b in zip(rangs, rangs[1:]):
        m.quad(a[0], a[1], b[1], b[0])


def feuille(m, case, base, az, long_, larg, monte, chute, c0, c1, os_, seg=2, w0=0.2, w1=0.8):
    """Feuille ou fronde qui part de `base` vers `az`, monte puis retombe."""
    d = dirz(az)
    x = np.array([-d[1], d[0], 0])
    rangs = []
    for i in range(seg + 1):
        k = i / seg
        p = base + d * long_ * k + UP * (monte * math.sin(k * math.pi / 2) - chute * k * k)
        n = unit(UP * 1.0 + d * (k - 0.45) * 0.9)
        c = mix(c0, c1, k ** 0.7)
        rangs.append((m.s(p - x * larg / 2, n - x * 0.2, c, uv(case, 0, k), os_, w0 + (w1 - w0) * k),
                      m.s(p + x * larg / 2, n + x * 0.2, c, uv(case, 1, k), os_, w0 + (w1 - w0) * k)))
    for a, b in zip(rangs, rangs[1:]):
        m.quad(a[0], a[1], b[1], b[0])


def plat(m, case, centre, az, rayon, incl, col, os_, w, ton_bord=1.0):
    """Disque (un quadrilatère) incliné de `incl` vers `az` : têtes de fleurs, trèfles."""
    d = dirz(az)
    x = np.array([-d[1], d[0], 0])
    y = d * math.cos(incl) - UP * math.sin(incl)
    n = unit(UP * math.cos(incl) + d * math.sin(incl))
    ids = [m.s(centre + (x * sx + y * sy) * rayon, n, [v * ton_bord for v in col],
               uv(case, 0.5 + sx / 2, 0.5 + sy / 2) if case else PLEIN, os_, w) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    m.quad(*ids)
    return n


def tige(m, pied, tete, larg, c0, c1, os_, w):
    x = unit(np.cross(tete - pied, [math.cos(pied[0] * 7), math.sin(pied[0] * 7), 0.1])) * larg / 2
    bas = np.array([pied[0], pied[1], -ENTERRE])
    n = unit(UP * 0.8 + np.cross(x, UP) * 8)
    ids = [m.s(bas - x, n, c0, PLEIN, os_, 0), m.s(bas + x, n, c0, PLEIN, os_, 0),
           m.s(tete + x * 0.6, n, c1, PLEIN, os_, w), m.s(tete - x * 0.6, n, c1, PLEIN, os_, w)]
    m.quad(*ids)


def perle(m, c, r, col, os_, w):
    """Petit octaèdre fermé (lueur des fleurs d'aube)."""
    V = [(1, 0, 0), (0, 1, 0), (-1, 0, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)]
    ids = [m.s(c + np.array(v, float) * r, v, col, PLEIN, os_, w) for v in V]
    for i in range(4):
        m.I += [(ids[i], ids[(i + 1) % 4], ids[4]), (ids[(i + 1) % 4], ids[i], ids[5])]


# ================================================================================================ éléments
# Un élément = (genre, fonction(niveau, mailles)). Les trois distances tirent leurs éléments de la même liste.
VERT_TIGE = ((52, 82, 34), (104, 146, 62))


class Carreau:
    def __init__(self, nom):
        self.nom = nom
        self.rng = np.random.default_rng(zlib.crc32(nom.encode()))
        self.E = []

    def grille(self, n, jeu=0.85):
        """n x n points décalés au hasard : densité égale jusqu'au bord, donc aucune ligne entre deux carreaux."""
        r, pas = self.rng, COTE / n
        return [np.array([-4 + (i + 0.5 + r.uniform(-jeu, jeu) / 2) * pas, -4 + (j + 0.5 + r.uniform(-jeu, jeu) / 2) * pas, 0.0])
                for j in range(n) for i in range(n)]

    def seme(self, n, ecart):
        """n points au hasard sur le tore (les bords se répondent), espacés d'au moins `ecart`."""
        P, essais = [], 0
        while len(P) < n and essais < 4000:
            essais += 1
            p = np.array([self.rng.uniform(-4, 4), self.rng.uniform(-4, 4), 0.0])
            if all(np.linalg.norm((p - q + 4) % 8 - 4) >= ecart for q in P):
                P.append(p)
        return P

    def graine(self):
        return int(self.rng.integers(1 << 30))

    def touffe(self, pos, case, n, haut, larg, couleurs, penche=0.3, seg=2, genre="touffe", souple=1.0):
        g, os_ = self.graine(), os_de(pos)

        def f(niv, M):
            r = np.random.default_rng(g)
            c0, c1 = couleurs[int(r.integers(len(couleurs)))]
            ton = r.uniform(0.90, 1.10)
            c0, c1 = [v * ton for v in c0], [v * ton for v in c1]
            az0 = r.uniform(0, 6.28)
            h = r.uniform(*haut)
            nb = (n, min(2, n), 1)[niv]
            for i in range(nb):
                az = az0 + i * math.pi / nb + r.uniform(-0.25, 0.25)
                ecart = dirz(az + math.pi / 2) * r.uniform(-0.3, 0.3) * larg
                sens = -1 if r.random() < 0.5 else 1
                carte(M["feuillage"], case, pos + ecart, az, larg * r.uniform(0.85, 1.15) * (1, 1.4, 2.0)[niv], h * r.uniform(0.82, 1.0),
                      sens * penche * h * r.uniform(0.4, 1.3), c0, c1, os_, seg if niv == 0 else 1, souple)
        self.E.append((genre, f))

    def herbe(self, n, haut=(0.55, 0.95), larg=1.35, cartes=2, couleurs=None, seg=1):
        """Fond d'herbe courte commun aux carreaux fleuris."""
        for p in self.grille(n):
            self.touffe(p, "court" if self.rng.random() < 0.6 else "court2", cartes, haut, larg, couleurs or VERTS, 0.35, seg, "fond")

    def fleur(self, pos, case, haut, rayon, col, coeur=None, incl=(0.15, 0.6), queue=VERT_TIGE, lueur=None):
        g, os_ = self.graine(), os_de(pos)

        def f(niv, M):
            r = np.random.default_rng(g)
            h = r.uniform(*haut)
            w = min(1.0, (h / 2.5) ** 0.7)
            tete = pos + np.array([r.uniform(-0.18, 0.18), r.uniform(-0.18, 0.18), h])
            R = rayon * r.uniform(0.82, 1.18) * (1, 1.3, 1.9)[niv]
            az, a = r.uniform(0, 6.28), r.uniform(*incl)
            m = M["feuillage"]
            if niv < 2:
                tige(m, pos, tete, 0.07 if niv == 0 else 0.10, queue[0], queue[1], os_, w)
            ton = r.uniform(0.9, 1.05)
            n = plat(m, case, tete, az, R, a, [v * ton for v in col], os_, w)
            if coeur and niv < 2:
                plat(m, None, tete + n * 0.03, az, R * 0.20, a, coeur, os_, w)
            if lueur:
                perle(M["lueur"], tete + n * (R * 0.22), R * (0.24, 0.22, 0.2)[niv], lueur, os_, w)
        self.E.append(("fleur", f))

    def batir(self, niv):
        M = dict(feuillage=Maille(), lueur=Maille())
        genres = {}
        for g, f in self.E:
            genres.setdefault(g, []).append(f)
        if niv == 0:
            for L in genres.values():
                for f in L:
                    f(0, M)
            return M
        # moyen et loin : une part des éléments de chaque genre, bien répartie (suite du nombre d'or), élargie
        complet = self.batir(0)
        cible = (0.40, 0.12)[niv - 1] * sum(len(m.I) for m in complet.values())
        cout = {}
        for g, L in genres.items():
            T = dict(feuillage=Maille(), lueur=Maille())
            L[0](niv, T)
            cout[g] = sum(len(m.I) for m in T.values())
        part = cible / sum(cout[g] * len(L) for g, L in genres.items())
        for g, L in genres.items():
            k = max(1, min(len(L), round(part * len(L))))
            for i in sorted(range(len(L)), key=lambda i: (i * 0.6180339) % 1)[:k]:
                L[i](niv, M)
        return M


# ================================================================================================ familles
VERTS = [((78, 112, 44), (168, 210, 82)), ((68, 106, 52), (134, 188, 84)), ((90, 116, 40), (192, 216, 84)), ((62, 102, 58), (132, 182, 106)), ((96, 114, 44), (196, 204, 100))]
HAUTS = [((70, 108, 48), (172, 212, 92)), ((60, 100, 58), (138, 188, 104)), ((90, 114, 42), (206, 216, 106))]
SECS = [((112, 96, 44), (236, 200, 104)), ((124, 102, 52), (246, 218, 134)), ((100, 88, 42), (214, 174, 84)), ((86, 96, 40), (196, 190, 98))]


def herbe_courte(c):
    for i, p in enumerate(c.grille(8)):
        c.touffe(p, "court" if i % 3 else "court2", 3, (0.6, 1.2), 1.35, VERTS, 0.32)


def herbe_haute(c):
    c.herbe(6)
    for p in c.grille(7):
        c.touffe(p, "haut", 3, (2.4, 3.5), 1.7, HAUTS, 0.30)


def herbe_seche(c):
    c.herbe(5, (0.5, 0.9), couleurs=[((104, 98, 46), (200, 186, 100)), ((82, 92, 40), (170, 180, 88))])
    for p in c.grille(6):
        c.touffe(p, "sec", 3, (1.6, 2.7), 1.7, SECS, 0.36)


def graminees_epis(c):
    c.herbe(6)
    for p in c.grille(6):
        c.touffe(p, "epis", 3, (2.1, 3.2), 1.9, [((70, 96, 38), (222, 206, 132)), ((84, 92, 44), (232, 196, 140)), ((62, 92, 44), (186, 200, 124))], 0.20)


def trefles_pissenlits(c):
    c.herbe(5, (0.4, 0.8))
    tons = [(98, 164, 66), (124, 184, 74), (84, 146, 74)]
    for p in c.seme(85, 0.62):
        g, os_, col, z = c.graine(), os_de(p), tons[int(c.rng.integers(3))], c.rng.uniform(0.28, 0.65)

        def f(niv, M, p=p, g=g, os_=os_, col=col, z=z):
            r = np.random.default_rng(g)
            plat(M["feuillage"], "trefle", p + UP * z, r.uniform(0, 6.28), 0.66 * (1, 1.2, 1.7)[niv], r.uniform(0.05, 0.3), col, os_, 0.25)
        c.E.append(("trefle", f))
    for p in c.seme(8, 1.8):
        for i in range(5):
            az = i * 1.26 + c.rng.uniform(-0.3, 0.3)

            def f(niv, M, p=p, az=az):
                feuille(M["feuillage"], "dent", p, az, 1.15 * (1, 1.1, 1.4)[niv], 0.42 * (1, 1.3, 1.8)[niv], 0.75, 0.45, (60, 100, 38), (128, 176, 66), os_de(p), 2 - (niv > 0))
            c.E.append(("rosette", f))
    for p in c.seme(30, 0.9):
        c.fleur(p, "pissenlit", (0.7, 1.25), 0.27, (255, 206, 34), None, (0.05, 0.5))
    for p in c.seme(12, 1.2):  # trèfle blanc
        c.fleur(p, "pissenlit", (0.6, 0.9), 0.17, (244, 238, 222), None, (0.0, 0.4))


def marguerites(c):
    c.herbe(7, (0.55, 1.0))
    for i, p in enumerate(c.seme(62, 0.72)):
        c.fleur(p, "marguerite", (0.9, 1.75), 0.36, (252, 250, 240) if i % 7 else (250, 228, 232), (255, 194, 30))


def coquelicots_bleuets(c):
    c.herbe(6, (0.7, 1.2), couleurs=VERTS[:3])
    for p in c.grille(3):
        c.touffe(p, "epis", 2, (1.3, 2.0), 1.4, [((66, 94, 38), (190, 196, 110))], 0.2, 1, "epi")
    for p in c.seme(36, 0.9):
        c.fleur(p, "coquelicot", (1.3, 2.3), 0.42, (236, 62, 34), None, (0.3, 0.8))
    for p in c.seme(34, 0.85):
        c.fleur(p, "bleuet", (1.2, 2.1), 0.30, (80, 122, 240), None, (0.2, 0.7))


def lavande_sauge(c):
    c.herbe(5, (0.45, 0.85), couleurs=[((58, 86, 56), (138, 170, 112)), ((66, 90, 40), (156, 178, 90))])
    for k, p in enumerate(c.grille(4, 0.7)):
        col = (150, 112, 218) if k % 4 else (108, 116, 220)
        for i in range(7):
            g, os_ = c.graine(), os_de(p)

            def f(niv, M, p=p, g=g, os_=os_, col=col, i=i):
                r = np.random.default_rng(g)
                a = i * 2.4 + r.uniform(-0.3, 0.3)
                d, q = dirz(a), 0.12 + 0.55 * math.sqrt((i + 0.5) / 7)
                h = r.uniform(1.9, 2.5) * (1 - 0.18 * q)
                larg = 0.52 * (1, 1.35, 2.3)[niv]
                ton = r.uniform(0.9, 1.1)
                for j in range(2 if niv == 0 else 1):
                    n0 = len(M["feuillage"].P)
                    carte(M["feuillage"], "lavande", p + d * q * 0.5, a + 0.6 + j * math.pi / 2, larg, h, q * 0.75, (76, 108, 72), [v * ton for v in col], os_, 1, 0.8)
                    for v in range(n0, len(M["feuillage"].P)):  # le violet ne prend qu'au-dessus du feuillage
                        if M["feuillage"].P[v][2] > 0:
                            M["feuillage"].C[v] = [x * ton / 255 if x * ton < 255 else 1.0 for x in col]
            c.E.append(("brin", f))


def fougere(c):
    c.herbe(4, (0.4, 0.75), couleurs=[((40, 72, 36), (96, 140, 64))])
    verts = [((40, 84, 36), (130, 186, 68)), ((34, 76, 42), (94, 158, 76)), ((56, 90, 30), (156, 190, 70))]
    for k, p in enumerate(c.grille(4, 0.8)):
        ech = c.rng.uniform(0.75, 1.15)
        col = verts[int(c.rng.integers(3))]
        n = 8
        for i in range(n):
            az = 2 * math.pi * i / n + c.rng.uniform(-0.3, 0.3) + k
            L, monte = ech * c.rng.uniform(1.6, 2.4), ech * c.rng.uniform(1.3, 2.5)

            def f(niv, M, p=p, az=az, L=L, monte=monte, col=col):
                feuille(M["feuillage"], "fougere", p - UP * 0.15, az, L, 0.95 * L / 2 * (1, 1.2, 1.6)[niv], monte, monte * 0.55, col[0], col[1], os_de(p), (3, 2, 1)[niv], 0.1, 0.75)
            c.E.append(("fronde", f))


def orties(c):
    c.herbe(5, (0.5, 0.9), couleurs=[((38, 70, 34), (92, 138, 58)), ((46, 78, 30), (120, 158, 62))])
    verts = [((44, 86, 36), (112, 168, 62)), ((34, 74, 40), (86, 142, 70)), ((60, 92, 30), (144, 176, 62))]
    for p in c.grille(4, 0.8):
        col = verts[int(c.rng.integers(3))]
        H = c.rng.uniform(1.4, 2.7)

        def queue(niv, M, p=p, H=H):
            if niv < 2:
                tige(M["feuillage"], p, p + UP * H, 0.11, (50, 80, 34), (96, 132, 56), os_de(p), min(1, H / 2.6))
        c.E.append(("tige", queue))
        for i in range(8):
            t = (i // 2 + 1) / 4
            az = i * math.pi + (i // 2) * math.pi / 2 + c.rng.uniform(-0.3, 0.3)
            L = c.rng.uniform(0.85, 1.2) * (1.15 - 0.4 * t)

            def f(niv, M, p=p, t=t, az=az, L=L, H=H, col=col):
                w = t * min(1, H / 2.6)
                feuille(M["feuillage"], "ortie", p + UP * H * t * 0.95, az, L * (1, 1.15, 1.6)[niv], L * 0.72 * (1, 1.15, 1.6)[niv], 0.30, 0.34, col[0], col[1], os_de(p), 2 - (niv > 0), w * 0.8, w)
            c.E.append(("feuille", f))


def roseaux(c):
    c.herbe(4, (0.6, 1.1), couleurs=[((56, 82, 36), (138, 164, 70))])
    verts = [((58, 86, 40), (156, 184, 78)), ((46, 82, 50), (112, 160, 94)), ((86, 90, 36), (206, 188, 96))]
    for p in c.grille(5, 0.9):
        c.touffe(p, "roseau", 3, (3.8, 6.1), 1.7, verts, 0.11, 2, "touffe", 0.9)
    for p in c.seme(22, 1.1):
        g, os_ = c.graine(), os_de(p)

        def f(niv, M, p=p, g=g, os_=os_):
            r = np.random.default_rng(g)
            h = r.uniform(4.4, 5.9)
            tete = p + np.array([r.uniform(-0.3, 0.3), r.uniform(-0.3, 0.3), h - 1.2])
            if niv < 2:
                tige(M["feuillage"], p, tete, 0.10 if niv == 0 else 0.14, (80, 100, 44), (170, 164, 82), os_, 0.8)
            a = r.uniform(0, 3.14)
            for j in range(2 if niv == 0 else 1):
                carte(M["feuillage"], "massette", tete, a + j * math.pi / 2, 0.62 * (1, 1.3, 1.8)[niv], 1.55, 0.05, (150, 92, 46), (172, 112, 56), os_, 1, 0.8, sol=False)
        c.E.append(("massette", f))


def fleurs_aube(c):
    c.herbe(7, (0.5, 0.95), couleurs=[((46, 84, 52), (112, 170, 112)), ((56, 88, 36), (146, 188, 84)), ((44, 76, 60), (98, 152, 124))])
    tons = [((255, 168, 190), (255, 214, 150)), ((255, 190, 132), (255, 232, 150)), ((188, 172, 255), (255, 200, 236))]
    for k, centre in enumerate(c.seme(9, 1.9)):
        col, lueur = tons[k % 3]
        for i in range(5):
            a = i * 2.4
            p = centre + dirz(a) * (0.22 * i ** 0.7) + np.array([c.rng.uniform(-0.15, 0.15), c.rng.uniform(-0.15, 0.15), 0])
            p[:2] = np.clip(p[:2], -4.3, 4.3)
            c.fleur(p, "aube", (0.8, 1.7) if i else (1.6, 2.0), 0.32 if i else 0.40, col, None, (0.05, 0.45), ((48, 90, 66), (132, 190, 150)), lueur)


FAMILLES = dict(herbe_courte=herbe_courte, herbe_haute=herbe_haute, herbe_seche=herbe_seche, graminees_epis=graminees_epis,
                trefles_pissenlits=trefles_pissenlits, marguerites=marguerites, coquelicots_bleuets=coquelicots_bleuets,
                lavande_sauge=lavande_sauge, fougere=fougere, orties=orties, roseaux=roseaux, fleurs_aube=fleurs_aube)
OU = dict(herbe_courte="fond de tous les prés (60 à 70 % des carreaux)", herbe_haute="nappes dans les prés, lisières",
          herbe_seche="hauts de coteaux, bords de chemin secs", graminees_epis="prés de fauche, abords des champs",
          trefles_pissenlits="abords des villages et des fermes", marguerites="prés fleuris, taches de 3 à 8 carreaux",
          coquelicots_bleuets="bords de champs de blé", lavande_sauge="talus secs, jardins, pieds de murets",
          fougere="sous-bois et lisières", orties="sous-bois, pieds de clôtures", roseaux="berges et mares",
          fleurs_aube="lieux rares : clairières, sanctuaires (1 à 3 %)")


# ================================================================================================ GLB
def ecrire_glb(chemin, nom, M, avec_os):
    buf, views, accs, meshes, nodes, enfants = bytearray(), [], [], [], [], []

    def acc(arr, ct, typ, cible=None, **kw):
        while len(buf) % 4:
            buf.append(0)
        data = arr.tobytes()
        views.append(dict(buffer=0, byteOffset=len(buf), byteLength=len(data), **({"target": cible} if cible else {})))
        buf.extend(data)
        accs.append(dict(bufferView=len(views) - 1, componentType=ct, count=len(arr), type=typ, **kw))
        return len(accs) - 1

    conv = lambda V: np.array([[v[0], v[2], -v[1]] for v in V], np.float32)
    os_pos = [(0, 0, 0), (-2, -2, 0), (-2, 2, 0), (2, -2, 0), (2, 2, 0)]
    skins = []
    if avec_os:
        T = conv(os_pos)
        for i, n in enumerate(("Racine", "V1", "V2", "V3", "V4")):
            nodes.append({"name": n, **({"children": [1, 2, 3, 4]} if i == 0 else {"translation": T[i].tolist()})})
        ibm = np.tile(np.eye(4, dtype=np.float32), (5, 1, 1))
        ibm[:, 3, :3] = -T
        skins = [{"joints": [0, 1, 2, 3, 4], "skeleton": 0, "inverseBindMatrices": acc(ibm.reshape(-1, 16), 5126, "MAT4")}]
        enfants.append(0)
    mats = []
    for role, m in M.items():
        if not m.I:
            continue
        P = conv(m.P)
        # sens des faces accordé aux normales des sommets : sinon la face de devant s'éclaire comme un envers
        m.I = [(a, b, c) if np.cross(m.P[b] - m.P[a], m.P[c] - m.P[a]) @ (m.N[a] + m.N[b] + m.N[c]) >= 0 else (a, c, b) for a, b, c in m.I]
        C = np.full((len(P), 4), 65535, np.uint16)
        C[:, :3] = np.round(np.array(m.C) * 65535).astype(np.uint16)
        at = {"POSITION": acc(P, 5126, "VEC3", 34962, min=P.min(0).tolist(), max=P.max(0).tolist()), "NORMAL": acc(conv(m.N), 5126, "VEC3", 34962),
              "COLOR_0": acc(C, 5123, "VEC4", 34962, normalized=True), "TEXCOORD_0": acc(np.array(m.UV, np.float32), 5126, "VEC2", 34962)}
        if avec_os:
            J, W = np.zeros((len(P), 4), np.uint8), np.zeros((len(P), 4), np.float32)
            for i, (o, w) in enumerate(m.W):
                J[i, :2], W[i, :2] = (0, o if w > 0 else 0), (1 - w, w)
            at["JOINTS_0"], at["WEIGHTS_0"] = acc(J, 5121, "VEC4", 34962), acc(W, 5126, "VEC4", 34962)
        base = {"metallicFactor": 0, "roughnessFactor": 0.95, "baseColorFactor": [1, 1, 1, 1]}
        mats.append({"name": "Feuillage", "doubleSided": True, "alphaMode": "MASK", "alphaCutoff": 0.5, "pbrMetallicRoughness": base}
                    if role == "feuillage" else {"name": "Lueur", "pbrMetallicRoughness": base, "emissiveFactor": [0.5, 0.4, 0.3]})
        meshes.append({"name": f"{nom}__{role}", "primitives": [{"attributes": at, "indices": acc(np.array(m.I, np.uint32).reshape(-1), 5125, "SCALAR", 34963), "material": len(mats) - 1}]})
        nodes.append({"name": f"{nom}__{role}", "mesh": len(meshes) - 1, **({"skin": 0} if avec_os else {})})
        enfants.append(len(nodes) - 1)
    nodes.append({"name": nom, "children": enfants})
    while len(buf) % 4:
        buf.append(0)
    doc = {"asset": {"version": "2.0", "generator": "RobloxForge plantes_pre"}, "scene": 0, "scenes": [{"nodes": [len(nodes) - 1]}], "nodes": nodes,
           "meshes": meshes, "materials": mats, "accessors": accs, "bufferViews": views, "buffers": [{"byteLength": len(buf)}], **({"skins": skins} if skins else {})}
    js = json.dumps(doc, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    with open(chemin, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(buf)))
        f.write(struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(buf), 0x004E4942) + bytes(buf))


def lot(noms):
    os.makedirs(DOSSIER, exist_ok=True)
    chemin = os.path.join(DOSSIER, "manifeste.json")
    M = {m["nom"]: m for m in json.load(open(chemin))["modeles"]} if os.path.exists(chemin) else {}
    for nom in noms:
        c = Carreau(nom)
        FAMILLES[nom](c)
        tris, info = {}, None
        for niv, (cle, suf) in enumerate((("proche", ""), ("moyen", "_LOD1"), ("loin", "_LOD2"))):
            mailles = c.batir(niv)
            ecrire_glb(os.path.join(DOSSIER, nom + suf + ".glb"), nom, mailles, niv == 0)
            tris[cle] = {r: len(m.I) for r, m in mailles.items() if m.I}
            tris[cle]["total"] = sum(tris[cle].values())
            if niv == 0:
                P = np.concatenate([np.array(m.P) for m in mailles.values() if m.I])
                roles = [r for r, m in mailles.items() if m.I]
                lu = mailles["lueur"]
                info = dict(nom=nom, ou=OU[nom], hauteur=round(float(P[:, 2].max()), 2), taille=[round(float(v), 2) for v in P.max(0) - P.min(0)],
                            couleurs_defaut={r: [255, 255, 255] for r in roles}, matieres={r: {"feuillage": "Grass", "lueur": "Neon"}[r] for r in roles},
                            textures={r: "plantes_pre.png" for r in roles if r == "feuillage"}, double_face=True, collisions=[], ombres=False)
                if lu.I:
                    info["couleurs_defaut"]["lueur"] = [int(255 * v) for v in np.mean(np.array(lu.C), 0)]
        info["triangles"] = tris
        M[nom] = info
        print(f"{nom:22s} {tris['proche']['total']:5d} {tris['moyen']['total']:4d} {tris['loin']['total']:4d}  haut {info['hauteur']}  large {info['taille'][:2]}")
    man = dict(version=1, domaine="plantes_pre", unite="1 unité = 1 stud, Z haut, sol à z = 0, 0,5 enterré (GLB : Y haut)",
               pose="carreaux de 8 x 8 studs côte à côte, rotation de 0, 90, 180 ou 270 degrés ; CanCollide, CanQuery et CastShadow faux",
               couleurs="Couleur vue = couleur de sommet (COLOR_0, sRGB direct) x texture (gris + alpha, coupure à 0,5). Pièce blanche, DoubleSided.",
               textures_source="art/export/vegetation/plantes_pre.png", os="Racine, V1 (-2,-2), V2 (-2,+2), V3 (+2,-2), V4 (+2,+2) ; version proche seulement",
               distances="proche jusqu'à 40 studs ; _LOD1 jusqu'à 100 ; _LOD2 jusqu'à 200, rien au-delà",
               modeles=[M[n] for n in FAMILLES if n in M])
    json.dump(man, open(chemin, "w"), indent=1, ensure_ascii=False)


if __name__ == "__main__":
    if sys.argv[1] == "atlas":
        atlas()
    else:
        lot(sys.argv[2:] or list(FAMILLES))
