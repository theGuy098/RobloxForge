"""Buissons du domaine `buissons_pre` (demande 3D n° 15) : 16 modèles en cartes de ramure à découpe alpha.

    python3 art/blender/carte/buissons_pre.py atlas        -> art/export/vegetation/buissons_pre.png (1024, gris + alpha)
    python3 art/blender/carte/buissons_pre.py glb [nom..]  -> art/export/carte/buissons_pre/ : <nom>.glb, _LOD1, _LOD2, manifeste
    sh tools/blender/file4.sh art/blender/carte/buissons_pre.py -- <dossier> fam|fam:<nom>|lisiere|loin ...
    python3 art/blender/carte/buissons_pre.py planche <dossier>   -> art/preview/carte/buissons_pre.png

Même méthode que plantes_pre : texture grise, toute la couleur dans les sommets. Chaque carte a ses DEUX faces
(écartées de 0,0004 stud), donc rien ne dépend de DoubleSided. Repère : Z en haut, studs, pieds à -0,5.
"""
import json
import math
import os
import struct
import sys
import zlib

import numpy as np

ICI = os.path.dirname(os.path.abspath(__file__))
RACINE = os.path.abspath(os.path.join(ICI, "..", "..", ".."))
ATLAS = os.path.join(RACINE, "art", "export", "vegetation", "buissons_pre.png")
DOSSIER = os.path.join(RACINE, "art", "export", "carte", "buissons_pre")
PLANCHE = os.path.join(RACINE, "art", "preview", "carte", "buissons_pre.png")
UP = np.array([0.0, 0.0, 1.0])
ENTERRE = 0.5

# cases de l'atlas 4 x 4 (256 px) : (colonne, ligne)
CASES = dict(rond=(0, 0), fin=(1, 0), noisette=(2, 0), ronce=(3, 0), brins=(0, 1), grappe=(1, 1), hortensia=(2, 1),
             rose=(3, 1), fronde=(0, 2), houx=(1, 2), sec=(2, 2), epine=(3, 2), large=(0, 3), plein=(1, 3),
             sombre=(2, 3), haie=(3, 3))


# ================================================================================================ atlas
def atlas():
    from PIL import Image, ImageDraw

    S, T = 2, 512  # suréchantillonnage, côté d'une case de travail

    def toile(nom):
        g, a = Image.new("L", (T, T), 200), Image.new("L", (T, T), 0)
        return ImageDraw.Draw(g), ImageDraw.Draw(a), g, a, np.random.default_rng(zlib.crc32(nom.encode()))

    def poly(c, pts, ton):
        c[0].polygon(pts, fill=int(min(255, max(0, ton * 255))))
        c[1].polygon(pts, fill=255)

    def trait(c, pts, larg, ton):
        v = int(min(255, ton * 255))
        c[0].line(pts, fill=v, width=int(larg), joint="curve")
        c[1].line(pts, fill=255, width=int(larg), joint="curve")

    def rond(c, x, y, rx, ry, ton):
        c[0].ellipse([x - rx, y - ry, x + rx, y + ry], fill=int(min(255, ton * 255)))
        c[1].ellipse([x - rx, y - ry, x + rx, y + ry], fill=255)

    def feuille(c, x, y, a, lon, lar, ton, dents=0, prof=0.0, pointe=1.0, bord=None, nerv=True):
        """Feuille de base (x, y), dirigée selon l'angle a (0 = vers le haut)."""
        d, t = (math.sin(a), -math.cos(a)), (math.cos(a), math.sin(a))
        au = lambda u, v: (x + d[0] * u + t[0] * v, y + d[1] * u + t[1] * v)
        n = max(10, dents * 2)
        cotes = []
        for s in (-1, 1):
            pts = []
            for i in range(n + 1):
                q = i / n
                w = lar * math.sin(math.pi * min(1.0, q * 0.93 + 0.035)) ** 0.75 * (1 - 0.45 * q ** 3 * pointe)
                if dents:
                    w *= 1 - prof * (i % 2)
                pts.append(au(lon * q, s * w if i < n else 0))
            cotes.append(pts)
            poly(c, [au(0, 0)] + pts + [au(lon, 0)], ton * (1.0 if s < 0 else 0.84))
        if bord:
            for pts in cotes:
                trait(c, pts, 4 * S, bord)
        if nerv:
            trait(c, [au(0, 0), au(lon * 0.9, 0)], max(2, lar * 0.09), min(1, ton * 1.18))
            for i in (0.25, 0.45, 0.65):
                for s in (-1, 1):
                    trait(c, [au(lon * i, 0), au(lon * (i + 0.14), s * lar * 0.6)], max(1, lar * 0.05), min(1, ton * 1.12))

    def rameau(c, n, lon, lar, **kw):
        """Rameau : tige montante et feuilles alternées, plus une au bout."""
        r = c[4]
        axe = [(T * 0.5 + math.sin(q * 3.0) * T * 0.035, T * (0.99 - 0.66 * q)) for q in np.linspace(0, 1, 12)]
        trait(c, axe, 7 * S, 0.55)
        for i in range(n):
            q = (i + 0.3) / n
            x, y = axe[int(q * 11)]
            s = -1 if i % 2 else 1
            a = s * r.uniform(0.6, 1.35) * (1 - 0.3 * q)
            lg = T * lon * r.uniform(0.8, 1.15)
            px, py = x + math.sin(a) * T * 0.07, y - math.cos(a) * T * 0.07
            trait(c, [(x, y), (px, py)], 4 * S, 0.6)
            feuille(c, px, py, a, lg, lg * lar, r.uniform(0.62, 1.0), **kw)
        feuille(c, axe[-1][0], axe[-1][1], r.uniform(-0.2, 0.2), T * lon * 1.05, T * lon * lar, 1.0, **kw)

    def brindilles(c, x, y, a, lon, gr, prof, epines):
        r = c[4]
        x2, y2 = x + math.sin(a) * lon, y - math.cos(a) * lon
        mx, my = (x + x2) / 2 + r.uniform(-0.12, 0.12) * lon, (y + y2) / 2
        trait(c, [(x, y), (mx, my), (x2, y2)], gr, r.uniform(0.7, 1.0))
        if epines:
            for q in (0.2, 0.45, 0.7, 0.92):
                ex, ey = x + (x2 - x) * q, y + (y2 - y) * q
                for s in (-1, 1):
                    b = a + s * r.uniform(1.0, 1.4)
                    poly(c, [(ex - gr * 0.6, ey), (ex + gr * 0.6, ey), (ex + math.sin(b) * 30, ey - math.cos(b) * 30)], 1.0)
        if prof:
            for q in (0.35, 0.62, 0.95):
                brindilles(c, x + (x2 - x) * q, y + (y2 - y) * q, a + r.choice((-1, 1)) * r.uniform(0.45, 0.95),
                           lon * r.uniform(0.45, 0.62), max(5, gr * 0.62), prof - 1, epines)

    TOILES = {}
    for nom in CASES:
        c = TOILES[nom] = toile(nom)
        r = c[4]
        if nom == "rond":
            rameau(c, 10, 0.27, 0.34)
        elif nom == "fin":
            rameau(c, 18, 0.19, 0.30, nerv=False)
        elif nom == "noisette":
            trait(c, [(T * 0.5, T), (T * 0.5, T * 0.5)], 8 * S, 0.55)
            for x, y, a, lg, ton in ((0.46, 0.80, -1.25, 0.34, 0.72), (0.54, 0.74, 1.3, 0.35, 0.82), (0.47, 0.55, -0.62, 0.40, 0.9),
                                     (0.54, 0.52, 0.66, 0.39, 0.78), (0.50, 0.46, 0.02, 0.43, 1.0)):
                feuille(c, T * x, T * y, a, T * lg, T * lg * 0.47, ton, 13, 0.11, 0.55)
        elif nom == "ronce":
            trait(c, [(T * 0.5, T), (T * 0.52, T * 0.55)], 8 * S, 0.6)
            for bx, by, ech in ((0.5, 0.56, 1.0), (0.44, 0.86, 0.62), (0.58, 0.80, 0.62)):
                for a, k in ((-1.9, 0.22), (1.9, 0.22), (-0.95, 0.30), (0.95, 0.30), (0.0, 0.38)):
                    feuille(c, T * bx, T * by, a + (bx - 0.5) * 9, T * k * ech * 1.1, T * k * ech * 0.45, r.uniform(0.65, 1.0), 9, 0.2)
        elif nom == "brins":
            for i in range(24):
                k = (i + r.uniform(0.2, 0.8)) / 24
                x0, x1 = T * (0.42 + 0.16 * k), T * (0.06 + 0.88 * k + r.uniform(-0.07, 0.07))
                y1 = T * (0.06 + 0.35 * abs(k - 0.5) + r.uniform(0, 0.2))
                trait(c, [(x0, T), ((x0 + x1) / 2 - (x1 - x0) * 0.15, (T + y1) / 2), (x1, y1)], 5 * S, r.uniform(0.62, 1.0))
        elif nom == "grappe":
            for i in range(46):
                q = i / 46
                x = T * (0.5 + r.uniform(-0.30, 0.30) * (1 - q * 0.65))
                y = T * (0.93 - 0.84 * q + r.uniform(-0.04, 0.04))
                ton = r.uniform(0.75, 1.0)
                rond(c, x, y, T * 0.052, T * 0.040, ton)
                rond(c, x, y - T * 0.030, T * 0.036, T * 0.040, min(1, ton * 1.1))
        elif nom == "hortensia":
            for i in range(64):
                a, q = i * 2.39996, math.sqrt((i + 0.5) / 64) * 0.42
                x, y = T * (0.5 + math.cos(a) * q), T * (0.5 + math.sin(a) * q * 0.92)
                ton, dec = r.uniform(0.68, 1.0), r.uniform(0, 1.5)
                for k in range(4):
                    b = dec + k * math.pi / 2
                    rond(c, x + math.cos(b) * T * 0.033, y + math.sin(b) * T * 0.033, T * 0.033, T * 0.033, ton * (1.0 if k % 2 else 0.9))
                rond(c, x, y, T * 0.011, T * 0.011, ton * 0.6)
        elif nom == "rose":
            for k in range(5):
                a = k * 2 * math.pi / 5
                p = lambda q, da: (T / 2 + math.sin(a + da) * q * T, T / 2 - math.cos(a + da) * q * T)
                poly(c, [p(0, 0), p(0.30, -0.66), p(0.45, -0.46), p(0.485, -0.20), p(0.42, 0), p(0.485, 0.20), p(0.45, 0.46), p(0.30, 0.66)], 0.97 if k % 2 else 0.90)
                trait(c, [p(0.1, 0), p(0.34, 0)], 4 * S, 0.80)
            for i in range(26):
                a, q = r.uniform(0, 6.28), r.uniform(0, 0.14) * T
                rond(c, T / 2 + math.cos(a) * q, T / 2 + math.sin(a) * q, 7 * S, 7 * S, r.uniform(0.35, 0.62))
        elif nom == "fronde":
            trait(c, [(T / 2, T), (T / 2, T * 0.04)], 8 * S, 0.55)
            for i in range(14):
                q = i / 14
                lg = T * 0.46 * math.sin(math.pi * (0.20 + 0.74 * q)) ** 0.8
                for s in (-1, 1):
                    feuille(c, T / 2, T * (0.90 - 0.84 * q) + r.uniform(-4, 4), s * (1.38 - 0.5 * q), lg, lg * 0.15 + 7,
                            r.uniform(0.75, 1.0), 9, 0.3)
            feuille(c, T / 2, T * 0.10, 0, T * 0.09, T * 0.03, 0.95, 5, 0.3)
        elif nom == "houx":  # bord clair : le givre
            trait(c, [(T * 0.5, T), (T * 0.5, T * 0.4)], 9 * S, 0.45)
            for x, y, a, lg in ((0.48, 0.90, -1.5, 0.36), (0.52, 0.85, 1.45, 0.37), (0.48, 0.66, -0.95, 0.38), (0.52, 0.62, 1.0, 0.37),
                                (0.47, 0.45, -0.45, 0.33), (0.53, 0.45, 0.5, 0.34), (0.50, 0.40, 0.0, 0.37)):
                feuille(c, T * x, T * y, a, T * lg, T * lg * 0.36, r.uniform(0.50, 0.68), 7, 0.38, 0.6, bord=1.0)
            for _ in range(500):
                x, y = r.uniform(0, T), r.uniform(0, T)
                if c[3].getpixel((int(x), int(y))):
                    c[0].ellipse([x, y, x + 6, y + 6], fill=int(r.uniform(215, 255)))
        elif nom == "sec":
            for a in (-0.75, 0.0, 0.7):
                brindilles(c, T / 2, T, a, T * 0.55 * r.uniform(0.85, 1.05), 9 * S, 2, False)
        elif nom == "epine":
            for a in (-0.65, 0.05, 0.7):
                brindilles(c, T / 2, T, a, T * 0.56 * r.uniform(0.85, 1.05), 9 * S, 1, True)
            for _ in range(46):
                x, y = r.uniform(T * 0.15, T * 0.85), r.uniform(T * 0.1, T * 0.7)
                if c[3].crop((int(x) - 30, int(y) - 30, int(x) + 30, int(y) + 30)).getbbox():
                    feuille(c, x, y, r.uniform(-2, 2), 34, 12, r.uniform(0.7, 1.0), nerv=False)
        elif nom == "large":
            trait(c, [(T / 2, T), (T / 2, T * 0.85)], 12 * S, 0.6)
            feuille(c, T / 2, T * 0.90, 0, T * 0.89, T * 0.40, 0.92, 22, 0.035, 0.9)
            for k in range(2, 9):
                for s in (-1, 1):
                    y = T * (0.90 - 0.085 * k)
                    trait(c, [(T / 2, y), (T / 2 + s * T * 0.2, y - T * 0.06), (T / 2 + s * T * 0.33, y - T * 0.14)], 3 * S, 0.70 if k % 2 else 1.0)
            for x, y, s in ((0.80, 0.50, 1), (0.20, 0.34, -1)):  # deux déchirures
                c[1].polygon([(T * x + s * 70, T * y - 40), (T * x - s * 60, T * y + 20), (T * x + s * 70, T * y + 6)], fill=0)
        elif nom == "plein":
            c[0].rectangle([0, 0, T, T], fill=235)
            c[1].rectangle([0, 0, T, T], fill=255)
            for _ in range(240):
                x, y = r.uniform(0, T), r.uniform(0, T)
                c[0].line([(x, y), (x + r.uniform(-6, 6), y + r.uniform(30, 90))], fill=int(r.uniform(150, 255)), width=int(r.uniform(5, 12)))
        elif nom == "sombre":
            trait(c, [(T * 0.5, T), (T * 0.48, T * 0.35)], 8 * S, 0.4)
            for i in range(13):
                q = i / 13
                s = -1 if i % 2 else 1
                a = s * r.uniform(0.5, 1.6)
                lg = T * r.uniform(0.27, 0.36)
                feuille(c, T * 0.49, T * (0.92 - 0.55 * q), a, lg, lg * 0.22, r.uniform(0.55, 1.0), 5, 0.42, 1.0)
        elif nom == "haie":
            for i in range(120):
                a, q = i * 2.39996, math.sqrt((i + 0.5) / 120) * 0.39
                x, y = T * (0.5 + math.cos(a) * q), T * (0.5 + math.sin(a) * q)
                lg = T * r.uniform(0.095, 0.135)
                feuille(c, x, y, a + math.pi / 2 + r.uniform(-1.2, 1.2), lg, lg * 0.34, r.uniform(0.55, 1.0), nerv=False)

    G, A = Image.new("L", (1024, 1024), 200), Image.new("L", (1024, 1024), 0)
    for nom, c in TOILES.items():
        col, lig = CASES[nom]
        a = np.array(c[3].resize((256, 256), Image.LANCZOS))
        if nom != "plein":
            a[:2, :] = a[-2:, :] = 0
            a[:, :2] = a[:, -2:] = 0
        G.paste(c[2].resize((256, 256), Image.LANCZOS), (col * 256, lig * 256))
        A.paste(Image.fromarray(a), (col * 256, lig * 256))
    os.makedirs(os.path.dirname(ATLAS), exist_ok=True)
    Image.merge("RGBA", (G, G, G, A)).save(ATLAS, optimize=True)
    print("atlas", os.path.getsize(ATLAS) // 1024, "ko")


# ================================================================================================ maillage
def unit(v):
    return v / (np.linalg.norm(v) or 1)


def dirz(a):
    return np.array([math.cos(a), math.sin(a), 0.0])


def arr(*v):
    return np.array(v, float)


class Maille:
    def __init__(self):
        self.P, self.N, self.C, self.UV, self.I = [], [], [], [], []

    def s(self, p, n, c, uv):
        self.P.append(np.asarray(p, float))
        self.N.append(unit(np.asarray(n, float)))
        self.C.append([min(1.0, max(0.0, v / 255)) for v in c])
        self.UV.append(uv)
        return len(self.P) - 1

    def tri(self, a, b, c):
        """Sens des faces accordé aux normales des sommets."""
        g = np.cross(self.P[b] - self.P[a], self.P[c] - self.P[a])
        self.I.append((a, b, c) if g @ (self.N[a] + self.N[b] + self.N[c]) >= 0 else (a, c, b))


def uvc(case, u, v):
    """u de gauche à droite, v de bas (0) en haut (1) dans la case."""
    col, lig = CASES[case]
    return ((col * 256 + 2 + u * 252) / 1024, (lig * 256 + 2 + (1 - v) * 252) / 1024)


PLEIN = uvc("plein", 0.5, 0.5)


def nappe(m, case, rangs, cols, dehors):
    """Surface mince à deux faces : `rangs` = listes de (point gauche, point droit), `cols` = couleur par rang."""
    pts = [p for r in rangs for p in r]
    gn = np.cross(rangs[0][1] - rangs[0][0], rangs[-1][0] - rangs[0][0])
    gn = unit(gn)
    if gn @ dehors < 0:
        gn = -gn
    for face in (1, -1):
        f = gn * face
        n = unit(f * 0.55 + unit(dehors) * (0.6 if face > 0 else 0.15) + UP * (0.45 if face > 0 else 0.1))
        if n @ f < 0.2:
            n = unit(n + f * (0.3 - n @ f))
        ids = []
        for i, (g, d) in enumerate(rangs):
            v = i / (len(rangs) - 1)
            dec = gn * (0.0002 * face)
            c = cols[i] if face > 0 else [x * 0.82 for x in cols[i]]
            ids.append((m.s(g + dec, n, c, uvc(case, 0, v)), m.s(d + dec, n, c, uvc(case, 1, v))))
        for a, b in zip(ids, ids[1:]):
            for t in ((a[0], a[1], b[1]), (a[0], b[1], b[0])):
                p, q, s = (m.P[i] for i in t)
                m.I.append(t if np.cross(q - p, s - p) @ f >= 0 else (t[0], t[2], t[1]))


def carte(m, case, base, axe, face, long_, larg, c0, c1, dehors=None):
    """Carte droite de `base` vers `axe`, tournée vers `face`."""
    y = unit(axe)
    x = unit(np.cross(y, face))
    r = [(base - x * larg / 2, base + x * larg / 2), (base + y * long_ - x * larg / 2, base + y * long_ + x * larg / 2)]
    nappe(m, case, r, [c0, c1], face if dehors is None else dehors)


def arc(m, case, base, az, long_, larg, monte, chute, c0, c1, seg=3):
    """Fronde ou grande feuille : part vers `az`, monte puis retombe."""
    d = dirz(az)
    x = arr(-d[1], d[0], 0)
    rangs, cols = [], []
    for i in range(seg + 1):
        k = i / seg
        p = base + d * long_ * k + UP * (monte * math.sin(k * math.pi / 2) - chute * k ** 2.5)
        rangs.append((p - x * larg / 2, p + x * larg / 2))
        cols.append([a + (b - a) * k ** 0.8 for a, b in zip(c0, c1)])
    nappe(m, case, rangs, cols, unit(UP + d * 0.4))


def tube(m, pts, rayons, col, cotes=3):
    """Tige fermée en pointe (le bas, sous terre, reste ouvert)."""
    anneaux = []
    for i, (p, r) in enumerate(zip(pts[:-1], rayons[:-1])):
        t = unit(pts[i + 1] - pts[max(0, i - 1)])
        u = unit(np.cross(t, [0.3, 0.9, 0.1]))
        v = np.cross(t, u)
        an = []
        for k in range(cotes):
            a = 2 * math.pi * k / cotes
            n = u * math.cos(a) + v * math.sin(a)
            ton = 0.85 + 0.25 * i / len(pts)
            an.append(m.s(p + n * r, n, [x * ton for x in col], PLEIN))
        anneaux.append(an)
    bout = m.s(pts[-1], unit(pts[-1] - pts[-2]), col, PLEIN)
    for a, b in zip(anneaux, anneaux[1:]):
        for k in range(cotes):
            j = (k + 1) % cotes
            m.tri(a[k], a[j], b[j])
            m.tri(a[k], b[j], b[k])
    for k in range(cotes):
        m.tri(anneaux[-1][k], anneaux[-1][(k + 1) % cotes], bout)


def baie(m, c, r, col):
    """Petit octaèdre fermé (mûre, cenelle, houx)."""
    V = [(1, 0, 0), (0, 1, 0), (-1, 0, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)]
    ids = [m.s(c + np.array(v, float) * r, v, [x * (1.25 if v[2] > 0 else 0.8) for x in col], PLEIN) for v in V]
    for i in range(4):
        m.tri(ids[i], ids[(i + 1) % 4], ids[4])
        m.tri(ids[(i + 1) % 4], ids[i], ids[5])


# ================================================================================================ modèle
class Modele:
    """Liste d'éléments (genre, poids LOD, fonction(niveau, mailles)) ; les trois distances la partagent."""

    def __init__(self, nom):
        self.rng = np.random.default_rng(zlib.crc32(nom.encode()))
        self.E = []
        self.lobes = []

    def u(self, a, b):
        return float(self.rng.uniform(a, b))

    def un(self, L):
        return L[int(self.rng.integers(len(L)))]

    def add(self, genre, f, **info):
        self.E.append((genre, f))

    def teinte(self, pal, p, lobe=None):
        """Couleur d'un rameau : palette au hasard, plus sombre en bas et au cœur, plus claire en haut."""
        col = self.un(pal)
        k = self.u(0.88, 1.12)
        if lobe is not None:
            c, r = lobe
            q = (p - c) / r
            k *= 0.80 + 0.22 * max(-1, min(1, q[2])) + 0.14 * min(1.1, np.linalg.norm(q))
        t = self.u(-0.07, 0.07)
        return [col[0] * k * (1 + t), col[1] * k, col[2] * k * (1 - t)]

    def rameau(self, case, base, axe, face, lon, larg, col, genre="ramure", role="ramure"):
        def f(niv, M):
            ech = (1.0, 1.55, 2.5)[niv]
            b = base - unit(axe) * lon * (ech - 1) * 0.35
            clair = [min(255, v * 1.10) for v in col]
            carte(M[role], case, b, axe, face, lon * ech, larg * ech, [v * 0.88 for v in col], clair)
        self.add(genre, f)

    def bois(self, pts, rayons, col, genre="tronc"):
        def f(niv, M):
            if niv == 0:
                tube(M["bois"], pts, rayons, col, 3)
            else:
                tube(M["bois"], [pts[0], pts[len(pts) // 2], pts[-1]] if niv == 1 else [pts[0], pts[-1]],
                     [rayons[0], rayons[len(pts) // 2], 0] if niv == 1 else [rayons[0] * 1.3, 0], col, 3)
        self.add(genre, f)

    def tige(self, fin, r0, col, depart=0.6, courbe=0.25, genre="tronc"):
        a = self.u(0, 6.28)
        pied = dirz(a) * self.u(0.1, depart) + arr(0, 0, -ENTERRE)
        mil = pied * 0.45 + fin * 0.55 + dirz(a) * courbe * self.u(0.4, 1.4) + arr(0, 0, self.u(0, 0.4))
        mil[2] = max(mil[2], 0.3)
        self.bois([pied, mil, fin], [r0, r0 * 0.68, r0 * 0.2], col, genre)

    def masse(self, lobes, n, case, pal, lon, larg, bois=(112, 80, 56), ntiges=2, r0=0.17, sol=0.25, coeur=0.20, ouvert=0.55, plat=0.0):
        """Rameaux répartis sur des lobes irréguliers, avec leurs branches."""
        self.lobes = [(np.array(c, float), np.array(r, float)) for c, r in lobes]
        aire = [r[0] * r[1] + r[0] * r[2] + r[1] * r[2] for _, r in self.lobes]
        for (c, r), s in zip(self.lobes, aire):
            k = max(5, round(n * s / sum(aire)))
            dec = self.u(0, 6.28)
            for i in range(k):
                z = 1 - 1.75 * (i + 0.5) / k + self.u(-0.08, 0.08)
                a = dec + i * 2.39996
                q = math.sqrt(max(0, 1 - z * z))
                d = arr(q * math.cos(a), q * math.sin(a), z)
                ray = self.u(0.35, 0.6) if self.u(0, 1) < coeur else self.u(0.62, 0.92) if self.u(0, 1) < 0.82 else self.u(1.0, 1.18)
                p = c + d * r * ray
                p[2] = max(sol, p[2])
                axe = unit(d * 0.75 + UP * self.u(0.0, 0.7) + self.rng.normal(0, ouvert, 3))
                face = unit(d * (1 - plat) + UP * (0.45 + plat) + self.rng.normal(0, 0.45, 3))
                lg = lon * self.u(0.8, 1.25)
                self.rameau(case, p - axe * lg * 0.45, axe, face, lg, larg * lg / lon, self.teinte(pal, p, (c, r)))
            for j in range(ntiges):
                fin = c + self.rng.uniform(-0.55, 0.55, 3) * r
                self.tige(fin, r0 * self.u(0.75, 1.1), bois)

    def fleurs(self, n, case, taille, pal, sortie=1.04, haut=-0.1, face_haut=0.5, croix=False, genre="fleur"):
        """Fleurs ou têtes posées sur l'enveloppe des lobes."""
        for i in range(n):
            c, r = self.lobes[i % len(self.lobes)]
            z = self.u(haut, 1.0)
            a = i * 2.39996 * 1.7 + self.u(-0.4, 0.4)
            q = math.sqrt(max(0, 1 - z * z))
            d = arr(q * math.cos(a), q * math.sin(a), z)
            p = c + d * r * sortie * self.u(0.95, 1.1)
            p[2] = max(0.5, p[2])
            face = unit(d + UP * face_haut + self.rng.normal(0, 0.2, 3))
            axe = unit(np.cross(face, dirz(self.u(0, 6.28))))
            s = taille * self.u(0.8, 1.2)
            col = self.teinte(pal, p)

            def f(niv, M, p=p, face=face, axe=axe, s=s, col=col):
                ech = (1.0, 1.35, 2.0)[niv]
                carte(M["ramure"], case, p - axe * s * ech / 2, axe, face, s * ech, s * ech, col, col)
                if croix and niv == 0:
                    y = unit(np.cross(face, axe))
                    carte(M["ramure"], case, p - face * s * 0.12 - y * s * 0.42, y, unit(face * 0.4 + axe), s * 0.84, s * 0.84,
                          [v * 0.86 for v in col], [v * 0.86 for v in col], face)
            self.add(genre, f)

    def baies(self, n, r_, col, grappe=1, haut=-0.3, sortie=1.0):
        for i in range(n):
            c, r = self.lobes[i % len(self.lobes)]
            z = self.u(haut, 0.9)
            a = i * 2.39996 + self.u(-0.5, 0.5)
            q = math.sqrt(1 - z * z)
            p = c + arr(q * math.cos(a), q * math.sin(a), z) * r * sortie * self.u(0.92, 1.08)
            p[2] = max(0.4, p[2])
            ecarts = [self.rng.normal(0, r_ * 1.1, 3) * (j > 0) for j in range(grappe)]
            ton = self.u(0.8, 1.2)

            def f(niv, M, p=p, ecarts=ecarts, ton=ton):
                for e in ecarts[: (grappe, 1, 1)[niv]]:
                    baie(M["ramure"], p + e, r_ * (1, 1.5, 2.2)[niv], [v * ton for v in col])
            self.add("baie", f)

    def batir(self, niv):
        M = dict(ramure=Maille(), bois=Maille())
        genres = {}
        for g, f in self.E:
            genres.setdefault(g, []).append(f)
        if niv == 0:
            for _, f in self.E:
                f(0, M)
            return M
        cible = (0.34, 0.12)[niv - 1] * sum(len(m.I) for m in self.batir(0).values())
        cout = {}
        for g, L in genres.items():
            T = dict(ramure=Maille(), bois=Maille())
            L[0](niv, T)
            cout[g] = sum(len(m.I) for m in T.values())
        part = cible / sum(cout[g] * len(L) for g, L in genres.items())
        for g, L in genres.items():
            k = max(1 if g != "baie" or niv == 1 else 0, min(len(L), int(part * len(L))))
            for i in sorted(range(len(L)), key=lambda i: (i * 0.6180339) % 1)[:k]:
                L[i](niv, M)
        return M


# ================================================================================================ les 16 modèles
VERTS = [(92, 148, 56), (120, 170, 62), (72, 126, 60), (142, 178, 66), (84, 136, 46)]
FONCES = [(62, 112, 52), (80, 130, 50), (52, 98, 58), (98, 142, 54)]


def buisson_rond_a(m):
    m.masse([((-0.4, 0, 2.0), (2.0, 1.9, 1.6)), ((1.3, 0.5, 1.5), (1.4, 1.3, 1.2)), ((0.1, -0.7, 3.0), (1.3, 1.2, 1.0)),
             ((-1.6, -0.6, 1.2), (1.1, 1.0, 0.9))], 215, "rond", VERTS, 1.45, 1.35)


def buisson_rond_b(m):
    m.masse([((-1.2, 0.2, 1.4), (1.8, 1.7, 1.25)), ((1.2, -0.2, 1.7), (1.7, 1.8, 1.45)), ((0.2, 1.1, 1.0), (1.4, 1.2, 0.9)),
             ((2.3, 0.4, 0.9), (0.9, 0.9, 0.8))], 225, "fin", [(128, 164, 58), (154, 178, 66), (100, 142, 58), (170, 176, 72)], 1.35, 1.25)


def buisson_haut(m):
    m.masse([((0, 0, 2.3), (1.7, 1.6, 1.7)), ((0.6, 0.3, 4.2), (1.5, 1.4, 1.5)), ((-0.6, -0.4, 5.3), (1.2, 1.2, 1.3)),
             ((-1.3, 0.5, 2.9), (1.1, 1.1, 1.1)), ((0.9, -0.3, 6.0), (0.7, 0.7, 0.9))], 230, "rond", FONCES, 1.4, 1.3, r0=0.2)


def noisetier(m):
    bois = (138, 108, 80)
    m.masse([((-2.0, 0, 5.0), (1.8, 1.7, 1.5)), ((1.9, 0.5, 4.6), (1.8, 1.6, 1.4)), ((0, -0.3, 6.25), (1.9, 1.7, 1.35)),
             ((0.6, 1.4, 3.1), (1.3, 1.2, 1.0)), ((-1.0, -1.3, 3.2), (1.2, 1.1, 0.9))], 190, "noisette",
            [(122, 166, 58), (146, 182, 60), (98, 148, 56), (168, 180, 62)], 1.75, 1.7, bois, ntiges=3, r0=0.24, coeur=0.14, ouvert=0.45, plat=0.3)
    m.baies(12, 0.14, (188, 142, 78), 3, sortie=0.95)


def ronces_mures(m):
    pal = [(74, 118, 54), (96, 138, 50), (64, 108, 58), (110, 128, 48), (122, 92, 52)]
    for i in range(12):
        a = i * 2.39996 + m.u(-0.3, 0.3)
        L, H = m.u(2.0, 4.0), m.u(1.2, 3.2)
        d = dirz(a)
        pied = d * m.u(0, 0.5) + arr(0, 0, -ENTERRE)
        pts = [pied] + [d * L * k + dirz(a + 1.57) * math.sin(k * 3) * 0.35 + arr(0, 0, H * math.sin(k * 2.5) + 0.1) for k in (0.3, 0.65, 1.0)]
        m.bois(pts, [0.11, 0.09, 0.06, 0.02], (128, 74, 66))
        for j in range(9):
            k = m.u(0.12, 1.0)
            s = min(2, int(k * 3))
            p = pts[s] + (pts[s + 1] - pts[s]) * (k * 3 - s)
            axe = unit(d * 0.4 + dirz(m.u(0, 6.28)) * 0.8 + UP * m.u(-0.1, 0.9))
            p = p.copy()
            p[2] = max(0.15, p[2])
            m.rameau("ronce", p - axe * 0.25, axe, unit(UP + dirz(m.u(0, 6.28)) * 0.8), m.u(0.95, 1.4), m.u(0.95, 1.35),
                     m.teinte(pal, p, (arr(0, 0, 1.3), arr(3, 3, 1.8))))
    m.masse([((0, 0, 1.2), (2.0, 1.9, 1.3)), ((1.3, -0.6, 0.8), (1.3, 1.2, 0.9))], 48, "ronce", pal, 1.4, 1.35, (128, 74, 66), ntiges=0, sol=0.15, plat=0.3)
    m.lobes = [(arr(0, 0, 1.3), arr(2.5, 2.5, 1.55))]
    m.baies(17, 0.18, (52, 20, 62), 2, 0.0, 1.06)
    m.baies(7, 0.16, (190, 34, 46), 2, 0.1, 1.06)


def genet(m):
    lobes = [((0, 0, 2.3), (1.6, 1.5, 1.7)), ((1.2, 0.4, 1.8), (1.0, 1.0, 1.3)), ((-1.2, -0.3, 2.0), (1.1, 1.0, 1.4))]
    m.masse(lobes, 95, "brins", [(96, 146, 58), (118, 160, 56), (80, 128, 60)], 2.0, 1.25, (98, 112, 56), ntiges=4, r0=0.13, coeur=0.25, ouvert=0.2)
    for i in range(100):
        c, r = m.lobes[i % 3]
        a, q = i * 2.39996, m.u(0.2, 1.05)
        p = c + arr(math.cos(a) * q * r[0], math.sin(a) * q * r[1], r[2] * m.u(0.0, 1.05) * (1.1 - 0.45 * q))
        axe = unit(arr(math.cos(a) * q * 0.7, math.sin(a) * q * 0.7, 1.0))
        m.rameau("grappe", p - axe * 0.4, axe, unit(dirz(a) + UP * 0.3 + m.rng.normal(0, 0.4, 3)), m.u(0.9, 1.45), m.u(0.72, 1.0),
                 m.teinte([(255, 224, 30), (255, 244, 66), (255, 200, 16)], p), genre="fleur")


def hortensia(m):
    m.masse([((0, 0, 1.6), (1.9, 1.8, 1.4)), ((1.4, 0.3, 1.2), (1.2, 1.2, 1.0)), ((-1.4, -0.4, 1.3), (1.2, 1.1, 1.1)),
             ((-0.3, 0.6, 2.5), (1.2, 1.1, 0.9))], 140, "noisette", [(58, 116, 56), (80, 138, 56), (48, 98, 60)], 1.5, 1.45, (120, 100, 66), coeur=0.15, plat=0.25)
    m.fleurs(32, "hortensia", 1.2, [(112, 140, 236), (150, 130, 232), (196, 140, 222), (120, 166, 244), (232, 170, 216)], 1.08, 0.05, 0.5, croix=True)


def rosier_eglantine(m):
    bois = (124, 92, 60)
    m.masse([((0, 0, 2.4), (1.8, 1.7, 1.4)), ((1.5, 0.4, 3.0), (1.1, 1.1, 1.0)), ((-1.4, -0.2, 1.7), (1.3, 1.2, 1.1))],
            150, "fin", [(84, 132, 62), (108, 148, 60), (70, 114, 66)], 1.3, 1.15, bois, ntiges=3, coeur=0.15)
    for i in range(6):  # longues cannes arquées qui sortent de la masse
        a = i * 1.1 + m.u(-0.3, 0.3)
        d = dirz(a)
        pts = [d * 0.3 + arr(0, 0, -ENTERRE), d * 0.9 + arr(0, 0, 2.6), d * 2.1 + arr(0, 0, m.u(3.8, 4.8)), d * 3.0 + arr(0, 0, m.u(2.9, 3.8))]
        m.bois(pts, [0.12, 0.09, 0.05, 0.02], bois)
        for k in (0.0, 0.3, 0.6, 0.9):
            p = pts[2] + (pts[3] - pts[2]) * k
            axe = unit(d * 0.6 + dirz(a + m.un((-1.5, 1.5))) + UP * 0.3)
            m.rameau("fin", p, axe, unit(UP + d * 0.5), 0.95, 0.85, m.teinte([(108, 148, 60), (130, 164, 64)], p), genre="bout")
    m.fleurs(30, "rose", 0.68, [(255, 168, 198), (255, 196, 214), (248, 146, 186), (255, 228, 232)], 1.1, 0.0, 0.35)
    m.baies(9, 0.11, (206, 50, 30), 2, sortie=1.02)


def fougeres(m, pieds, pal):
    for (x, y, lon, monte, n) in pieds:
        base = arr(x, y, -0.3)
        dec = m.u(0, 6.28)
        col = m.un(pal)
        for i in range(n):
            jeune = i % 3 == 2
            az = dec + i * 2.39996 + m.u(-0.2, 0.2)
            L = lon * m.u(0.8, 1.15) * (0.55 if jeune else 1.0)
            H = monte * m.u(0.8, 1.2) * (1.3 if jeune else 1.0)
            ton = m.u(0.85, 1.15) * (1.18 if jeune else 1.0)

            def f(niv, M, az=az, L=L, H=H, ton=ton, base=base, col=col):
                larg = max(1.0, L * 0.56) * (1, 1.25, 1.7)[niv]
                c0 = [v * ton * 0.6 for v in col]
                c1 = [min(255, v * ton * 1.15) for v in col]
                arc(M["ramure"], "fronde", base, az, L, larg, H, H * 0.45, c0, c1, (4, 2, 1)[niv])
            m.add("fronde", f)
        for i in range(3):  # pétioles bruns et crosses au cœur
            fin = base + dirz(dec + i * 2.1) * m.u(0.2, 0.6) + UP * m.u(0.9, monte * 0.9)
            m.bois([base + arr(0, 0, -0.2), (base + fin) / 2 + arr(0.1, 0, 0.2), fin], [0.10, 0.08, 0.04], (132, 96, 52))


def fougere_massif_a(m):
    fougeres(m, [(0, 0, 3.0, 2.7, 17), (1.9, 0.9, 2.3, 2.1, 12), (-1.7, 1.0, 2.2, 1.9, 11), (-0.6, -1.8, 1.9, 1.5, 8)],
             [(96, 162, 58), (124, 178, 56), (74, 142, 62)])


def fougere_massif_b(m):
    fougeres(m, [(-0.4, 0, 3.8, 4.0, 20), (2.0, -0.7, 2.6, 2.7, 12), (-2.4, -0.6, 2.1, 1.8, 9), (0.7, 1.9, 2.4, 2.4, 9)],
             [(62, 130, 66), (92, 148, 52), (50, 112, 70)])


def houx_givre(m):
    m.masse([((0, 0, 1.9), (1.9, 1.8, 1.6)), ((0.2, 0.1, 3.6), (1.4, 1.3, 1.3)), ((-0.1, 0, 5.0), (0.8, 0.8, 1.1)),
             ((1.4, -0.5, 1.4), (1.0, 1.0, 1.0))], 140, "houx", [(52, 110, 82), (72, 130, 98), (40, 92, 72), (96, 144, 122)], 1.35, 1.3,
            (104, 92, 84), sol=0.2, coeur=0.18, ouvert=0.45)
    # capuchons de givre sur le dessus des lobes
    for c, r in m.lobes:
        for i in range(7):
            a, q = i * 2.39996, m.u(0.15, 0.8)
            p = c + arr(math.cos(a) * q * r[0], math.sin(a) * q * r[1], r[2] * (1.0 - 0.45 * q * q))
            axe = unit(dirz(a) + UP * m.u(-0.1, 0.35))
            m.rameau("houx", p - axe * 0.45, axe, unit(UP + dirz(a) * 0.45), m.u(0.8, 1.15), m.u(0.8, 1.1),
                     [v * m.u(0.93, 1.05) for v in (206, 228, 244)], genre="givre")
    m.baies(17, 0.14, (222, 34, 36), 3, -0.3, 1.04)


def buisson_sec_steppe(m):
    pal = [(204, 164, 104), (178, 140, 92), (222, 190, 124), (150, 122, 90)]
    m.masse([((0, 0, 1.2), (1.9, 1.8, 1.3)), ((1.5, 0.3, 0.8), (1.0, 0.9, 0.8)), ((-1.3, -0.4, 1.4), (1.0, 1.0, 1.0))],
            150, "sec", pal, 1.35, 1.2, (138, 108, 80), ntiges=5, r0=0.13, sol=0.05, coeur=0.25, ouvert=0.45)
    for i in range(34):  # touffes de paille au pied
        a, q = i * 2.39996, m.u(0.2, 2.4)
        p = dirz(a) * q + arr(0, 0, -0.15)
        axe = unit(UP + dirz(a) * m.u(0.1, 0.6))
        m.rameau("brins", p, axe, unit(dirz(a + m.u(-0.8, 0.8)) + UP * 0.2), m.u(0.7, 1.4), 0.95,
                 m.teinte([(228, 196, 112), (200, 170, 96)], p), genre="paille")


def epineux_desert(m):
    bois = (150, 112, 84)
    pal = [(178, 172, 116), (146, 150, 102), (196, 176, 130), (158, 132, 100)]
    lobes = [((-1.6, 0, 3.0), (1.3, 1.2, 0.9)), ((1.4, 0.5, 3.5), (1.4, 1.3, 0.9)), ((0.1, -1.0, 2.0), (1.1, 1.0, 0.8)),
             ((0.3, 0.8, 1.6), (1.0, 1.0, 0.7))]
    m.masse(lobes, 135, "epine", pal, 1.5, 1.35, bois, ntiges=3, r0=0.22, coeur=0.12, ouvert=0.55)
    for i in range(16):  # grandes épines sèches, rameaux nus qui dépassent
        c, r = m.lobes[i % 4]
        a = i * 2.39996
        fin = c + arr(math.cos(a) * r[0], math.sin(a) * r[1], r[2] * m.u(-0.2, 0.9)) * m.u(1.15, 1.45)
        m.bois([c, (c + fin) / 2 + m.rng.normal(0, 0.25, 3), fin], [0.07, 0.045, 0.01], (176, 142, 108), "rameau")
    m.baies(10, 0.10, (214, 120, 40), 2)


def massif_jungle(m):
    pal = [(46, 134, 62), (80, 162, 56), (34, 106, 70), (122, 176, 50), (58, 148, 88)]
    for (x, y, h, n, L) in ((0, 0, 3.0, 15, 3.4), (2.0, 1.0, 1.9, 9, 2.6), (-2.0, 0.4, 2.2, 10, 2.8), (0.3, -1.8, 0.8, 8, 2.3)):
        dec = m.u(0, 6.28)
        for i in range(n):
            az = dec + i * 2.39996
            niveau = i / n
            z = h * (0.25 + 0.75 * niveau) * m.u(0.85, 1.15)
            p = arr(x, y, z) + dirz(az) * 0.35
            m.tige(p, 0.11, (96, 138, 56), 0.4, 0.2)
            col = m.teinte(pal, p)
            lg = L * m.u(0.75, 1.1) * (1 - 0.3 * niveau)
            monte, chute = m.u(0.5, 1.2) + niveau * 1.3, m.u(0.9, 1.7) * (1 - niveau * 0.6)

            def f(niv, M, p=p, az=az, lg=lg, monte=monte, chute=chute, col=col):
                arc(M["ramure"], "large", p, az, lg, lg * 0.66 * (1, 1.15, 1.45)[niv], monte, chute,
                    [v * 0.75 for v in col], [min(255, v * 1.2) for v in col], (4, 2, 1)[niv])
            m.add("grande", f)
    m.lobes = [(arr(0, 0, 3.4), arr(1.6, 1.6, 1.0))]
    m.fleurs(6, "grappe", 1.1, [(255, 82, 44), (255, 138, 30)], 1.0, 0.4, 0.2, croix=True)


def buisson_corrompu(m):
    pal = [(112, 58, 150), (84, 40, 122), (140, 62, 146), (66, 36, 98), (100, 48, 104)]
    bois = (58, 40, 58)
    m.masse([((0, 0, 2.0), (1.7, 1.6, 1.4)), ((1.5, -0.3, 2.9), (1.0, 1.0, 1.0)), ((-1.4, 0.5, 1.7), (1.1, 1.0, 1.0))],
            145, "sombre", pal, 1.55, 1.3, bois, ntiges=3, r0=0.22, coeur=0.15, ouvert=0.4)
    for i in range(11):  # sarments tordus et pointus qui jaillissent
        a = i * 2.39996
        d, t = dirz(a), dirz(a + 1.57)
        L, H = m.u(1.8, 3.1), m.u(2.6, 4.6)
        pts = [d * 0.3 + arr(0, 0, -ENTERRE), d * L * 0.35 + t * 0.5 + arr(0, 0, H * 0.45),
               d * L * 0.8 - t * 0.4 + arr(0, 0, H * 0.8), d * L + t * 0.3 + arr(0, 0, H * m.u(0.85, 1.1))]
        m.bois(pts, [0.17, 0.12, 0.07, 0.01], bois, "sarment")
        m.rameau("epine", pts[2], unit(pts[3] - pts[1] + UP), unit(d + UP * 0.3), 1.2, 1.0, [120, 74, 130], genre="bout")
    m.baies(16, 0.12, (232, 84, 255), 2, -0.1, 1.08)


def haie_taillee(m):
    pal = [(74, 124, 50), (92, 142, 54), (62, 108, 54), (108, 150, 52), (80, 130, 44)]
    LX, LY, H = 4.0, 1.15, 4.0

    def pose(p, n, s):
        t = unit(np.cross(n, dirz(m.u(0, 6.28)) + UP * m.u(-1, 1)))
        face = unit(n + m.rng.normal(0, 0.22, 3))
        ton = 0.74 + 0.36 * max(0, p[2]) / H
        col = [v * ton for v in m.teinte(pal, p)]
        m.rameau("haie", p - t * s / 2, t, face, s, s, col)

    for cote in (-1, 1):  # les deux grandes faces, puis le dessus, puis les bouts
        for i in range(12):
            for j in range(5):
                pose(arr(-LX + (i + 0.5) * 2 * LX / 12 + m.u(-0.2, 0.2), cote * (LY - 0.12 + m.u(-0.14, 0.16)),
                         0.45 + j * 0.76 + m.u(-0.18, 0.18)), arr(0, cote, 0.12), m.u(1.15, 1.4))
    for i in range(13):
        for j in (-1, 0, 1):
            pose(arr(-LX + (i + 0.5) * 2 * LX / 13 + m.u(-0.18, 0.18), j * 0.72 + m.u(-0.2, 0.2), H - 0.28 + m.u(-0.1, 0.16)),
                 arr(0, j * 0.45, 1), m.u(1.15, 1.35))
    for cote in (-1, 1):
        for j in range(4):
            for k in (-0.55, 0.55):
                pose(arr(cote * (LX - 0.22), k, 0.6 + j * 0.95), arr(cote, 0, 0), 1.1)
    for i in range(7):
        x = -3.6 + i * 1.2 + m.u(-0.2, 0.2)
        fin = arr(x + m.u(-0.3, 0.3), m.u(-0.3, 0.3), H - 0.7)
        m.bois([arr(x, m.u(-0.2, 0.2), -ENTERRE), arr(x + m.u(-0.25, 0.25), m.u(-0.3, 0.3), 1.6), fin], [0.2, 0.14, 0.05], (112, 82, 58))
        for s in (-1, 1):
            m.bois([arr(x, 0, 0.6), fin * 0.35 + arr(x * 0.65 + 0.5 * s, s * 0.6, 0.6), arr(x + s * 0.6, s * 0.85, m.u(1.8, 2.8))],
                   [0.09, 0.06, 0.02], (112, 82, 58), "rameau")


# nom : (fonction, lieu, teinte principale, seconde teinte)
MODELES = {
    "buisson_rond_a": (buisson_rond_a, "prés, lisières, abords des chemins", (100, 152, 56), (112, 80, 56)),
    "buisson_rond_b": (buisson_rond_b, "prés, pieds de murets", (138, 165, 64), (112, 80, 56)),
    "buisson_haut": (buisson_haut, "lisières, angles de maisons", (74, 120, 54), (112, 80, 56)),
    "noisetier": (noisetier, "lisières, haies libres, bords de ruisseau", (132, 169, 58), (138, 108, 80)),
    "ronces_mures": (ronces_mures, "friches, ruines, fossés", (92, 112, 52), (58, 22, 62)),
    "genet": (genet, "coteaux secs, talus, landes", (252, 212, 34), (96, 142, 58)),
    "hortensia": (hortensia, "jardins sauvages, sous-bois frais, seuils", (150, 140, 232), (64, 118, 56)),
    "rosier_eglantine": (rosier_eglantine, "haies, abords des villages", (90, 134, 62), (255, 180, 206)),
    "fougere_massif_a": (fougere_massif_a, "sous-bois, pieds de rochers", (98, 160, 58), (132, 96, 52)),
    "fougere_massif_b": (fougere_massif_b, "sous-bois humide, berges", (68, 130, 62), (132, 96, 52)),
    "houx_givre": (houx_givre, "Couronne Blanche, bois d'hiver", (110, 156, 148), (214, 34, 36)),
    "buisson_sec_steppe": (buisson_sec_steppe, "steppe, bords de piste", (192, 156, 100), (138, 108, 80)),
    "epineux_desert": (epineux_desert, "désert, éboulis", (168, 160, 112), (150, 112, 84)),
    "massif_jungle": (massif_jungle, "jungle, abords des bassins", (62, 144, 62), (255, 106, 38)),
    "buisson_corrompu": (buisson_corrompu, "Terres corrompues", (100, 48, 132), (232, 84, 255)),
    "haie_taillee": (haie_taillee, "jardins, villes ; travées de 8 studs bout à bout sur X", (84, 130, 50), (112, 82, 58)),
}


# ================================================================================================ GLB
def ecrire_glb(chemin, nom, M):
    buf, views, accs, meshes, nodes, mats = bytearray(), [], [], [], [], []

    def acc(a, ct, typ, cible, **kw):
        while len(buf) % 4:
            buf.append(0)
        data = a.tobytes()
        views.append(dict(buffer=0, byteOffset=len(buf), byteLength=len(data), target=cible))
        buf.extend(data)
        accs.append(dict(bufferView=len(views) - 1, componentType=ct, count=len(a), type=typ, **kw))
        return len(accs) - 1

    conv = lambda V: np.array([[v[0], v[2], -v[1]] for v in V], np.float32)
    for role, m in M.items():
        if not m.I:
            continue
        P = conv(m.P)
        C = np.full((len(P), 4), 65535, np.uint16)
        C[:, :3] = np.round(np.array(m.C) * 65535).astype(np.uint16)
        at = {"POSITION": acc(P, 5126, "VEC3", 34962, min=P.min(0).tolist(), max=P.max(0).tolist()), "NORMAL": acc(conv(m.N), 5126, "VEC3", 34962),
              "COLOR_0": acc(C, 5123, "VEC4", 34962, normalized=True), "TEXCOORD_0": acc(np.array(m.UV, np.float32), 5126, "VEC2", 34962)}
        mats.append({"name": role, "alphaMode": "MASK", "alphaCutoff": 0.5,
                     "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": 0.95, "baseColorFactor": [1, 1, 1, 1]}})
        meshes.append({"name": f"{nom}__{role}", "primitives": [{"attributes": at, "indices": acc(np.array(m.I, np.uint32).reshape(-1), 5125, "SCALAR", 34963), "material": len(mats) - 1}]})
        nodes.append({"name": f"{nom}__{role}", "mesh": len(meshes) - 1})
    nodes.append({"name": nom, "children": list(range(len(nodes)))})
    while len(buf) % 4:
        buf.append(0)
    doc = {"asset": {"version": "2.0", "generator": "RobloxForge buissons_pre"}, "scene": 0, "scenes": [{"nodes": [len(nodes) - 1]}],
           "nodes": nodes, "meshes": meshes, "materials": mats, "accessors": accs, "bufferViews": views, "buffers": [{"byteLength": len(buf)}]}
    js = json.dumps(doc, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    with open(chemin, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(buf)))
        f.write(struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(buf), 0x004E4942) + bytes(buf))


def lot(noms):
    os.makedirs(DOSSIER, exist_ok=True)
    chemin = os.path.join(DOSSIER, "manifeste.json")
    T = {x["nom"]: x for x in json.load(open(chemin))["modeles"]} if os.path.exists(chemin) else {}
    for nom in noms:
        fonction, ou, t1, t2 = MODELES[nom]
        m = Modele(nom)
        fonction(m)
        tris = {}
        for niv, (cle, suf) in enumerate((("proche", ""), ("moyen", "_LOD1"), ("loin", "_LOD2"))):
            M = m.batir(niv)
            ecrire_glb(os.path.join(DOSSIER, nom + suf + ".glb"), nom, M)
            tris[cle] = {r: len(x.I) for r, x in M.items() if x.I}
            tris[cle]["total"] = sum(tris[cle].values())
            if niv == 0:
                P = np.concatenate([np.array(x.P) for x in M.values() if x.I])
                roles = [r for r, x in M.items() if x.I]
                info = dict(nom=nom, ou=ou, hauteur=round(float(P[:, 2].max()), 2), taille=[round(float(v), 2) for v in P.max(0) - P.min(0)],
                            teintes=[list(t1), list(t2)], couleurs_defaut={r: [255, 255, 255] for r in roles},
                            matieres={r: {"ramure": "Grass", "bois": "Wood"}[r] for r in roles},
                            textures={r: "buissons_pre.png" for r in roles}, double_face=False, collisions=[], ombres=True)
        info["triangles"] = tris
        T[nom] = info
        print(f"{nom:20s} {tris['proche']['total']:5d} {tris['moyen']['total']:4d} {tris['loin']['total']:4d}  haut {info['hauteur']}  large {info['taille'][:2]}")
    man = dict(version=1, domaine="buissons_pre", unite="1 unité = 1 stud, Z haut, sol à z = 0, 0,5 enterré (GLB : Y haut)",
               pose="pivot au sol au centre ; rotation libre (haie : par quart de tour, pas de 8 studs sur X) ; CanCollide et CanQuery faux",
               couleurs="Couleur vue = couleur de sommet (COLOR_0, sRGB direct) x texture (gris + alpha, coupure à 0,5). Pièces blanches. "
                        "teintes = [dominante, seconde], repli si les couleurs de sommet se perdent.",
               textures_source="art/export/vegetation/buissons_pre.png", distances="proche jusqu'à 50 studs ; _LOD1 jusqu'à 140 ; _LOD2 au-delà",
               modeles=[T[n] for n in MODELES if n in T])
    json.dump(man, open(chemin, "w"), indent=1, ensure_ascii=False)


# ================================================================================================ rendus (Blender)
def lin(c):
    return tuple(((v / 255) / 12.92 if v / 255 <= 0.04045 else ((v / 255 + 0.055) / 1.055) ** 2.4) for v in c)


def rendre(dossier, vues):
    import random

    import bpy
    from mathutils import Vector

    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    image = bpy.data.images.load(ATLAS)
    MAN = json.load(open(os.path.join(DOSSIER, "manifeste.json")))["modeles"]

    def mat():
        m = bpy.data.materials.new("ramure")
        m.use_nodes = True
        N, L = m.node_tree.nodes, m.node_tree.links
        bsdf, sortie = N["Principled BSDF"], N["Material Output"]
        bsdf.inputs["Roughness"].default_value = 0.92
        bsdf.inputs["Specular IOR Level"].default_value = 0.05
        att = N.new("ShaderNodeAttribute")
        att.attribute_name = "Color"
        gam = N.new("ShaderNodeGamma")
        gam.inputs["Gamma"].default_value = 2.2
        L.new(att.outputs["Color"], gam.inputs["Color"])
        tex = N.new("ShaderNodeTexImage")
        tex.image = image
        fois = N.new("ShaderNodeMix")
        fois.data_type, fois.blend_type = "RGBA", "MULTIPLY"
        fois.inputs["Factor"].default_value = 1
        L.new(tex.outputs["Color"], fois.inputs[6])
        L.new(gam.outputs["Color"], fois.inputs[7])
        L.new(fois.outputs[2], bsdf.inputs["Base Color"])
        L.new(fois.outputs[2], bsdf.inputs["Emission Color"])
        bsdf.inputs["Emission Strength"].default_value = 0.10
        seuil, mix, tr = N.new("ShaderNodeMath"), N.new("ShaderNodeMixShader"), N.new("ShaderNodeBsdfTransparent")
        seuil.operation = "GREATER_THAN"
        seuil.inputs[1].default_value = 0.5
        L.new(tex.outputs["Alpha"], seuil.inputs[0])
        L.new(seuil.outputs[0], mix.inputs[0])
        L.new(tr.outputs[0], mix.inputs[1])
        L.new(bsdf.outputs[0], mix.inputs[2])
        L.new(mix.outputs[0], sortie.inputs["Surface"])
        return m

    MAT = mat()
    cache, poses = {}, []

    def charger(nom):
        if nom not in cache:
            avant = set(bpy.data.objects)
            bpy.ops.import_scene.gltf(filepath=os.path.join(DOSSIER, nom + ".glb"))
            neufs = [o for o in bpy.data.objects if o not in avant]
            bpy.context.view_layer.update()
            L = []
            for o in neufs:
                if o.type == "MESH" and "__" in o.name:
                    me = o.data.copy()
                    me.transform(o.matrix_world)
                    me.color_attributes[0].name = "Color"
                    me.materials.clear()
                    me.materials.append(MAT)
                    L.append(me)
            for o in neufs:
                bpy.data.objects.remove(o)
            cache[nom] = L
        return cache[nom]

    def poser(nom, x, y, rz=0.0, e=1.0):
        for me in charger(nom):
            o = bpy.data.objects.new(nom, me)
            o.location, o.rotation_euler.z, o.scale = (x, y, 0), rz, (e, e, e)
            sc.collection.objects.link(o)
            poses.append(o)

    def uni(nom, rgb):
        m = bpy.data.materials.new(nom)
        m.use_nodes = True
        b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = (*lin(rgb), 1)
        b.inputs["Roughness"].default_value = 1
        return m

    def boite(x, y, z, sx, sy, sz, rgb):
        bpy.ops.mesh.primitive_cube_add(size=1, location=(x, y, z))
        o = bpy.context.object
        o.scale = (sx, sy, sz)
        o.data.materials.append(uni("j", rgb))
        poses.append(o)

    def joueur(x, y):  # personnage de 5,5 studs
        for s in (-0.5, 0.5):
            boite(x + s, y, 1.05, 0.9, 0.95, 2.1, (64, 66, 92))
            boite(x + s * 3, y, 3.1, 0.85, 0.9, 2.0, (232, 190, 150))
        boite(x, y, 3.15, 2, 1, 2.1, (46, 110, 196))
        boite(x, y, 4.85, 1.25, 1.2, 1.3, (236, 198, 160))
        boite(x, y + 0.05, 5.4, 1.35, 1.3, 0.3, (92, 58, 36))

    bpy.ops.mesh.primitive_plane_add(size=3000)
    bpy.context.object.data.materials.append(uni("sol", (96, 122, 60)))
    w = bpy.data.worlds.new("ciel")
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs["Color"].default_value = (*lin((172, 204, 238)), 1)
    w.node_tree.nodes["Background"].inputs["Strength"].default_value = 1.25
    soleil = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
    soleil.data.energy, soleil.data.color, soleil.data.angle = 3.8, (1.0, 0.94, 0.82), 0.02
    soleil.rotation_euler = (math.radians(46), 0, math.radians(-32))
    sc.collection.objects.link(soleil)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    sc.render.engine = "CYCLES"
    sc.cycles.samples, sc.cycles.use_denoising = 14, True
    sc.cycles.transparent_max_bounces = 48
    sc.view_settings.view_transform = "Standard"

    def vue(nom, oeil, cible, fov, res):
        cam.location = oeil
        cam.rotation_euler = (Vector(cible) - Vector(oeil)).to_track_quat("-Z", "Y").to_euler()
        cam.data.sensor_fit = "VERTICAL"
        cam.data.angle_y = math.radians(fov)
        cam.data.clip_end = 5000
        sc.render.resolution_x, sc.render.resolution_y = res
        sc.render.filepath = os.path.join(dossier, nom + ".png")
        bpy.ops.render.render(write_still=True)
        print("vue", nom, flush=True)

    def vider():
        for o in poses:
            bpy.data.objects.remove(o)
        poses.clear()

    def lisiere(suf):
        r = random.Random(7)
        g = lambda n, x, y, e=1.0: poser(n + suf(x, y), x, y, r.uniform(0, 6.28), e)
        for x in range(-30, 34, 5):  # fond : grands
            g(r.choice(("noisetier", "buisson_haut", "noisetier", "buisson_haut", "houx_givre")), x + r.uniform(-1.5, 1.5), 17 + r.uniform(-2, 3), r.uniform(0.95, 1.2))
        for x in range(-27, 30, 5):
            g(r.choice(("buisson_rond_a", "buisson_rond_b", "rosier_eglantine", "buisson_haut", "ronces_mures")), x + r.uniform(-1.5, 1.5), 10.5 + r.uniform(-1.5, 2))
        for n, x, y in (("fougere_massif_b", -17, 4), ("genet", -11.5, 5), ("hortensia", -5.5, 6), ("rosier_eglantine", 8, 6), ("genet", 14, 3.5),
                        ("fougere_massif_a", 2.5, 4.5), ("ronces_mures", 19, 6), ("buisson_rond_b", -23, 6), ("fougere_massif_a", -12, -0.5),
                        ("hortensia", 12, -1), ("buisson_rond_a", 22, 0), ("fougere_massif_a", 18, -4)):
            g(n, x, y)
        for k in range(2):
            poser("haie_taillee" + suf(-20 + 8 * k, -5), -20.5 + 8 * k, -3.5)

    for v in vues:
        vider()
        genre, _, nom = v.partition(":")
        if genre in ("fam", "famc"):
            for m in MAN:
                if nom and m["nom"] not in nom.split(","):
                    continue
                vider()
                poser(m["nom"], 0, 0, 0.35 if m["nom"] == "haie_taillee" else 0.0)
                larg, h = max(m["taille"][:2]), m["hauteur"]
                joueur(-(larg / 2 + 1.8), 0.3)
                gauche, droite = -(larg / 2 + 3.6), larg / 2
                cx, haut = (gauche + droite) / 2, max(h, 5.7)
                dist = max((droite - gauche) / 0.95, haut * 1.25) / (2 * math.tan(math.radians(17))) + larg * 0.3
                vue("fam_" + m["nom"], (cx, -dist * 0.95, haut * 0.45 + dist * 0.28), (cx, 0, haut * 0.40), 34, (480, 440))
        elif genre == "lisiere":
            lisiere(lambda x, y: "")
            joueur(2.0, -5)
            vue("lisiere", (-1, -31, 10.5), (0, 6, 2.6), 33, (1600, 760))
        elif genre == "loin":
            lisiere(lambda x, y: "_LOD1" if y < 10 else "_LOD2")
            joueur(2.0, -5)
            vue("loin", (-10, -105, 30), (0, 5, 1), 20, (1600, 440))


def planche(dossier):
    from PIL import Image, ImageDraw

    MAN = json.load(open(os.path.join(DOSSIER, "manifeste.json")))["modeles"]
    W, col = 1920, 4
    cw, ch = W // col, W // col * 440 // 480
    rangs = (len(MAN) + col - 1) // col
    bas = [Image.open(os.path.join(dossier, n + ".png")).convert("RGB") for n in ("lisiere", "loin") if os.path.exists(os.path.join(dossier, n + ".png"))]
    P = Image.new("RGB", (W, rangs * ch + sum(W * i.height // i.width + 8 for i in bas)), (24, 24, 28))
    dr = ImageDraw.Draw(P)

    def titre(x, y, t):
        dr.rectangle([x, y, x + 12 + dr.textlength(t, font_size=18), y + 26], fill=(20, 20, 24))
        dr.text((x + 6, y + 3), t, fill=(255, 255, 255), font_size=18)

    for i, m in enumerate(MAN):
        x, y = (i % col) * cw, (i // col) * ch
        P.paste(Image.open(os.path.join(dossier, "fam_" + m["nom"] + ".png")).convert("RGB").resize((cw - 3, ch - 3), Image.LANCZOS), (x, y))
        t = m["triangles"]
        titre(x, y, f"{m['nom']}  {m['hauteur']:.1f} st  {t['proche']['total']}/{t['moyen']['total']}/{t['loin']['total']}")
    y = rangs * ch + 8
    for im, t in zip(bas, ("Lisiere mise en scene (version proche)", "La meme de loin (_LOD1 devant, _LOD2 au fond)")):
        h = W * im.height // im.width
        P.paste(im.resize((W, h), Image.LANCZOS), (0, y))
        titre(0, y, t)
        y += h + 8
    P.save(PLANCHE, optimize=True)


if __name__ == "__main__":
    if "--" in sys.argv:
        a = sys.argv[sys.argv.index("--") + 1:]
        rendre(a[0], a[1:])
    elif sys.argv[1] == "atlas":
        atlas()
    elif sys.argv[1] == "planche":
        planche(sys.argv[2])
    else:
        lot(sys.argv[2:] or list(MODELES))
