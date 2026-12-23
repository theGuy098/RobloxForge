"""Générateur d'arbres premium (Python + numpy, sans Blender), à graine fixe.

Un arbre = bois (tronc à racines, maîtresses, branches, brindilles) + étages de feuillage (touffes aplaties
séparées par du ciel) couverts de rameaux : un quadrilatère texturé par rameau (planche_feuilles.py).
Les couleurs par sommet sont des GRIS (relief, dégradé) : la teinte vient du jeu (ColorationArbres.lua).
Pièces : Tronc ou Tronc_clair, Feuilles_ombre, Feuilles_milieu, Feuilles_lumiere, Fleurs, Fruits (facultatives).
Trois niveaux depuis le même squelette : 0 proche, 1 moyen, 2 lointain.
Repère interne : Z en haut, 1 unité = 1 stud, pied au sol en (0, 0, 0).
"""
import json
import math
import struct

import numpy as np

from planche_feuilles import CELLULES, GRILLE

HAUT = np.array([0.0, 0.0, 1.0])


def unit(v):
    v = np.asarray(v, float)
    n = math.sqrt(float(v @ v))
    return v / n if n > 1e-9 else HAUT.copy()


def croix(a, b):
    return np.array([a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]])


def lisse(a, b, x):
    t = min(1.0, max(0.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


# ------------------------------------------------------------------------------------------------ maillage
class Piece:
    def __init__(self, niveau=0):
        self.niveau = niveau
        self.P, self.N, self.C, self.I, self.UV = [], [], [], [], []

    def sommet(self, p, n, g, uv=None):
        self.P.append(p)
        self.N.append(n)
        self.C.append(g)
        if uv is not None:
            self.UV.append(uv)
        return len(self.P) - 1

    def tri(self, a, b, c, dehors=None):
        """Roblox retourne l'éclairage des faces vues de dos : la face avant regarde vers `dehors`, sinon vers la normale."""
        n = croix(self.P[b] - self.P[a], self.P[c] - self.P[a])
        m = self.N[a] + self.N[b] + self.N[c] if dehors is None else dehors
        self.I.append((a, b, c) if n @ m >= 0 else (a, c, b))

    @property
    def tris(self):
        return len(self.I)


class Arbre:
    def __init__(self, nom, niveau=0):
        self.nom, self.niveau, self.pieces = nom, niveau, {}

    def __getitem__(self, role):
        return self.pieces.setdefault(role, Piece(self.niveau))

    def tris(self):
        return {k: p.tris for k, p in self.pieces.items()}


# ------------------------------------------------------------------------------------------------ bois
def courbe(points, n):
    """Catmull-Rom passant par les points, n segments."""
    P = [np.asarray(p, float) for p in points]
    P = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]
    out, m = [], len(P) - 3
    for i in range(n + 1):
        u = i / n * m
        k = min(int(u), m - 1)
        t = u - k
        a, b, c, d = P[k : k + 4]
        out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t**3))
    return out


def tube(piece, pts, rayons, cotes, rng, gris=1.0, cannelures=0.0, evase=None, bout=True):
    """Tube à facettes : chaque facette longue garde son ton du bas au haut (écorce peinte en longues bandes)."""
    rng = np.random.default_rng(int(abs(float(pts[-1] @ [971.0, 613.0, 389.0])) * 1000))  # le niveau ne change pas la suite
    if piece.niveau:  # moins de facettes et d'anneaux ; les brindilles disparaissent
        if rayons[0] < (0.075 if piece.niveau == 1 else 0.22):
            return
        cotes = max(3, cotes - 3) if piece.niveau == 1 else (4 if rayons[0] > 0.45 else 3)
        m = max(2, (len(pts) - 1) // 2 + 1) if piece.niveau == 1 else (4 if rayons[0] > 0.45 else 2)
        k = [round(i * (len(pts) - 1) / (m - 1)) for i in range(m)]
        pts, rayons, bout = [pts[i] for i in k], [rayons[i] for i in k], False
    n = len(pts)
    T = [unit(pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]) for i in range(n)]
    u = unit(croix(T[0], [0.31, 0.95, 0.05]))
    tons = [gris * (0.70 + 0.30 * ((k * 0.618 + rng.random() * 0.35) % 1.0)) for k in range(cotes)]
    rel = [1 + cannelures * (1 if k % 2 else -1) * (0.6 + 0.4 * rng.random()) for k in range(cotes)]
    A = []
    for i in range(n):
        u = unit(u - T[i] * float(u @ T[i]))
        v = croix(T[i], u)
        an = []
        for k in range(cotes):
            a = 2 * math.pi * (k + 0.12 * i) / cotes
            d = u * math.cos(a) + v * math.sin(a)
            r = rayons[i] * rel[k]
            if evase is not None:
                r += evase(pts[i], d)
            an.append(pts[i] + d * r)
        A.append(an)
    for k in range(cotes):
        kk = (k + 1) % cotes
        for i in range(n - 1):
            a, b, c, d = A[i][k], A[i][kk], A[i + 1][kk], A[i + 1][k]
            nm = unit(croix(c - a, d - b))
            dehors = unit((a + c) / 2 - (pts[i] + pts[i + 1]) / 2)
            if nm @ dehors < 0:
                nm = -nm
            g = tons[k]
            clair, creux = (1.04, 0.92) if k % 2 else (0.92, 1.04)
            q = [piece.sommet(p, unit(0.75 * nm + 0.25 * dehors), min(1.0, g * f)) for p, f in ((a, creux), (b, clair), (c, clair), (d, creux))]
            piece.tri(q[0], q[1], q[2])
            if rayons[i + 1] >= 0.03:
                piece.tri(q[0], q[2], q[3])
    if bout and rayons[-1] > 0.12:
        c = piece.sommet(pts[-1] + T[-1] * rayons[-1] * 0.4, T[-1], gris)
        q = [piece.sommet(p, T[-1], gris * 0.9) for p in A[-1]]
        for k in range(cotes):
            piece.tri(c, q[k], q[(k + 1) % cotes])


def racines(piece, R, n, portee, rng):
    """Racines en crêtes effilées qui prolongent l'évasement du tronc."""
    if piece.niveau == 2:
        return
    dec = rng.random() * 6.28
    for i in range(n):
        a = dec + 2 * math.pi * (i + rng.uniform(-0.18, 0.18)) / n
        d = np.array([math.cos(a), math.sin(a), 0])
        s = np.array([-d[1], d[0], 0])
        L = portee * rng.uniform(0.75, 1.15)
        tors = rng.uniform(-0.25, 0.25) * L
        axe = [d * R * 0.62 + HAUT * R * 1.75, d * R * 1.20 + HAUT * R * 0.62, d * (R + L * 0.5) + s * tors * 0.4 + HAUT * R * 0.26, d * (R + L) + s * tors - HAUT * 0.10]
        larg = [R * 0.20, R * 0.46, R * 0.30, 0.0]
        ton = rng.uniform(0.86, 1.0)
        for j in range(3):
            c0, l0, c1, l1 = axe[j], larg[j], axe[j + 1], larg[j + 1]
            for cote in (-1, 1):
                b0, b1 = c0 + s * cote * l0, c1 + s * cote * l1
                b1 = np.array([b1[0], b1[1], -0.15])
                b0 = b0 - d * R * 0.25 if j == 0 else np.array([b0[0], b0[1], -0.15])
                nm = croix(c1 - c0, b0 - c0)
                nm = unit(nm if nm @ (s * cote) > 0 else -nm)
                g = ton * (0.84 if cote < 0 else 0.95)
                q = [piece.sommet(p, nm, min(1, g * f)) for p, f in ((c0, 1.08), (b0, 0.86), (b1, 0.78), (c1, 1.05))]
                if j < 2:
                    piece.tri(q[0], q[1], q[2])
                    piece.tri(q[0], q[2], q[3])
                else:
                    piece.tri(q[0], q[1], q[3])


# ------------------------------------------------------------------------------------------------ feuilles
SEUILS = (0.38, 0.72)


def role(s):
    """Rôle d'une feuille selon sa clarté peinte s (0 à 1), et gris moyen dans ce rôle."""
    if s < SEUILS[0]:
        return "Feuilles_ombre", 0.80 + 0.20 * max(0, s) / SEUILS[0]
    if s < SEUILS[1]:
        return "Feuilles_milieu", 0.86 + 0.14 * (s - SEUILS[0]) / (SEUILS[1] - SEUILS[0])
    return "Feuilles_lumiere", 0.92 + 0.08 * min(1, (s - SEUILS[1]) / (1 - SEUILS[1]))


class Touffe:
    """Étage de feuillage : ellipsoïde aplati, dessous plus plat que le dessus."""

    def __init__(self, c, r, e, lacet=0.0, allonge=1.0):
        self.c, self.r, self.e = np.asarray(c, float), r, e  # centre, rayon, demi-épaisseur
        self.lacet, self.allonge = lacet, allonge

    def _tourne(self, x, y, z):
        ca, sa = math.cos(self.lacet), math.sin(self.lacet)
        return np.array([x * ca - y * sa, x * sa + y * ca, z])

    def point(self, d, k=1.0):
        return self.c + k * self._tourne(d[0] * self.r * self.allonge, d[1] * self.r / self.allonge, d[2] * self.e * (1.0 if d[2] > 0 else 0.7))

    def normale(self, d):
        return unit(self._tourne(d[0] / (self.r * self.allonge), d[1] * self.allonge / self.r, d[2] / self.e))

    def aire(self):
        return self.r * (self.r + 1.6 * self.e)


def rosettes(n, rng):
    """Directions réparties sur la touffe : dessus et pourtour denses, dessous clairsemé."""
    out, dec = [], rng.random() * 6.28
    for i in range(n):
        z = 0.97 - (i + 0.5) / n * 1.62  # de +0,97 à -0,65
        a = dec + i * 2.39996 + rng.uniform(-0.25, 0.25)
        q = math.sqrt(max(0, 1 - z * z))
        out.append((q * math.cos(a), q * math.sin(a), z))
    return out


def clarte(t, d, rng, zmin, zmax):
    """Clarté peinte : franche du dessous sombre au dessus clair de chaque étage, plus claire vers la cime."""
    s = lisse(-0.70, 0.62, d[2])
    z = (t.c[2] - zmin) / max(1e-6, zmax - zmin)
    return 0.08 + 0.80 * s + 0.12 * (z - 0.5) + rng.uniform(-0.09, 0.09)


def carte(piece, c, x, y, L, H, nl, g, cellule, vu, miroir=False, pied=0.80, tete=1.10):
    """Un rameau : quadrilatère de L x H studs, y vers la pointe. `vu` : côté de la face avant."""
    cu, cv, pas, b = cellule % GRILLE / GRILLE, cellule // GRILLE / GRILLE, 1 / GRILLE, 0.0008
    q = []
    for sx, sy in ((-0.5, -0.5), (0.5, -0.5), (0.5, 0.5), (-0.5, 0.5)):
        u = (0.5 - sx if miroir else 0.5 + sx) * (pas - 2 * b) + b
        v = (0.5 - sy) * (pas - 2 * b) + b
        q.append(piece.sommet(c + x * sx * L + y * sy * H, nl, min(1.0, g * (pied if sy < 0 else tete)), (cu + u, cv + v)))
    piece.tri(q[0], q[1], q[2], vu)
    piece.tri(q[0], q[2], q[3], vu)


# part des rameaux gardés et agrandissement par niveau : la couverture du feuillage reste la même
NIVEAUX = ((1.0, 1.0), (0.26, 1.80), (0.09, 2.35))


def poser_role(arbre, s):
    """Pièce et gris d'un rameau. Au loin, deux pièces de feuillage au lieu de trois : moins d'appels de dessin."""
    nom, g = role(s)
    if arbre.niveau == 2:
        return (arbre["Feuilles_ombre"], 1.0) if s < 0.5 else (arbre["Feuilles_lumiere"], 0.74 + 0.24 * min(1, (s - 0.5) * 2.4))
    return arbre[nom], g


def feuillage(arbre, touffes, budget, esp, rng):
    """Rameaux posés sur chaque étage."""
    part, gross = NIVEAUX[arbre.niveau]
    aire = sum(t.aire() for t in touffes)
    zmin, zmax = min(t.c[2] for t in touffes), max(t.c[2] for t in touffes)
    cases = [c for n in esp["cellules"] for c in CELLULES[n]]
    for t in touffes:
        n = max(3, round(budget * part / 2 * t.aire() / aire))
        for d in rosettes(n, rng):
            nm = t.normale(d)
            c = t.point(d, (rng.uniform(0.60, 0.92) if rng.random() < 0.75 else rng.uniform(0.95, 1.10)) * (1.0, 0.88, 0.76)[arbre.niveau])
            dehors = unit((c - t.c) * [1, 1, 0.1])
            # le rameau suit la surface de l'étage : il pointe vers le dehors, se dresse dessus, retombe dessous
            y = unit(dehors * 0.8 + HAUT * (0.55 if d[2] > 0 else -0.45) + HAUT * esp.get("port", 0.0) + rng.normal(0, 0.22, 3))
            nf = unit(nm * 1.0 + dehors * 0.55 + rng.normal(0, 0.24, 3))
            x = unit(croix(y, nf))
            p, g = poser_role(arbre, clarte(t, d, rng, zmin, zmax))
            L = esp["carte"] * gross * (rng.uniform(0.80, 1.05) if rng.random() < 0.7 else rng.uniform(1.1, 1.35))
            nl = unit(0.50 * nm + 0.50 * HAUT + 0.12 * croix(x, y))
            # vu de loin et d'en bas, un rameau penché vers le dehors montre son dessous : c'est lui, la face avant
            vu = dehors + unit(c * [1, 1, 0]) * 0.8 - HAUT * 0.2
            case, miroir = cases[int(rng.integers(len(cases)))], rng.random() < 0.5
            if esp.get("fleurs") and arbre.niveau < 2 and d[2] > -0.3 and rng.random() < esp["fleurs"]:
                p, g, case, L = arbre["Fleurs"], 0.95, CELLULES["fleur"][0], L * 0.85
            carte(p, c, x, y, L, L, nl, g, case, vu, miroir)
        if esp.get("fruits") and arbre.niveau == 0:
            for _ in range(esp["fruits"]):
                a = rng.random() * 6.28
                q = np.array([math.cos(a), math.sin(a), rng.uniform(-0.45, 0.1)])
                fruit(arbre["Fruits"], t.point(unit(q), 1.02), rng.uniform(0.20, 0.27))


def fruit(piece, c, r):
    p = [c + r * np.array(v, float) for v in ((0, 0, 1), (1, 0, 0), (0, 1, 0), (-1, 0, 0), (0, -1, 0), (0, 0, -1))]
    q = [piece.sommet(v, unit(v - c + HAUT * 0.1 * r), 1.0 if i == 0 else 0.86 if i < 5 else 0.6) for i, v in enumerate(p)]
    for i in range(4):
        a, b = q[1 + i], q[1 + (i + 1) % 4]
        piece.tri(q[0], a, b)
        piece.tri(q[5], a, b)


def rideaux(arbre, touffes, budget, esp, rng):
    """Saule : lanières tombantes au bord des touffes, jusqu'à hauteur d'homme."""
    part, gross = NIVEAUX[arbre.niveau]
    gross = (1.0, 1.7, 2.4)[arbre.niveau]
    n = max(3, round(budget * part / 4 / len(touffes) * (1.0, 1.15, 1.5)[arbre.niveau]))
    zmin, zmax = min(t.c[2] for t in touffes), max(t.c[2] for t in touffes)
    dec = 0.0
    for t in touffes:
        for i in range(n):
            a = dec + i * 2.39996 + rng.uniform(-0.2, 0.2)
            q = math.sqrt((i + 0.5) / n) * rng.uniform(0.85, 1.05)
            haut = t.point((q * math.cos(a), q * math.sin(a), 0.25 * (1 - q)))
            rad = unit(haut * [1, 1, 0])
            long = min(rng.uniform(0.55, 1.0) * esp["rideau"], haut[2] - rng.uniform(1.4, 5.0))
            if long < 1.5:
                continue
            H, fait, p0 = long / 2, 0.0, haut
            tourne = rng.uniform(-0.6, 0.6)
            face = unit(rad * math.cos(tourne) + croix(HAUT, rad) * math.sin(tourne))
            s0 = 0.86 - 0.35 * (1 - q) + 0.10 * (t.c[2] - zmin) / max(1e-6, zmax - zmin) + rng.uniform(-0.15, 0.15)
            for j in range(2):
                y = unit(HAUT - rad * (0.16 - 0.14 * j))  # la carte monte ; la lanière descend
                x = unit(croix(y, face))
                p, g = poser_role(arbre, s0 - 0.34 * j)
                c = p0 - y * H / 2
                carte(p, c, x, y, 2.3 * gross, H * 1.04, unit(face * 0.6 + HAUT * 0.6), g, CELLULES["saule"][int(rng.integers(2))], face, rng.random() < 0.5, 0.88, 1.06)
                p0 = p0 - y * H
        dec += 1.3


def conifere(arbre, esp, budget, rng):
    """Conifère : fût droit, verticilles de branches garnies de palmes d'aiguilles qui retombent en jupes."""
    H, R, z0 = esp["hauteur"], esp["rayon"], esp["couronne"]
    p = arbre["Tronc"]
    pen = rng.uniform(-0.3, 0.3, 2)
    g = courbe([[0, 0, -0.2], [pen[0], pen[1], H * 0.4], [0, 0, H * 0.98]], 7)
    ray = [esp["tronc"] * (1 - 0.95 * k / 7) for k in range(8)]
    ph = rng.random() * 6.28
    tube(p, g, ray, 8, rng, cannelures=0.06, bout=False, evase=lambda pt, d: esp["tronc"] * 0.6 * math.exp(-max(0, pt[2]) / esp["tronc"]) * (1 + 0.4 * math.sin(5 * math.atan2(d[1], d[0]) + ph)))
    racines(p, esp["tronc"] * 1.1, 5, esp["tronc"] * 1.6, rng)
    part, gross = NIVEAUX[arbre.niveau]
    niv, dec, B = esp["etages"], rng.random() * 6.28, []
    for j in range(niv):
        f = j / (niv - 1)
        L = R * ((1 - f) ** esp.get("galbe", 0.85) * 0.94 + 0.06)
        nb = max(4, round(esp.get("branches", 8) * (1 - 0.45 * f)))
        dec += 0.7
        for i in range(nb):
            a = dec + 2 * math.pi * (i + rng.uniform(-0.2, 0.2)) / nb
            B.append((z0 + (H * 0.965 - z0) * f + rng.uniform(-0.3, 0.3), a, L * rng.uniform(0.80, 1.12), f))
    somme = sum(b[2] for b in B)
    for z, a, L, f in B:
        d = np.array([math.cos(a), math.sin(a), 0])
        lat = croix(HAUT, d)
        chute = esp.get("chute", 0.35)
        arc = lambda k: d * L * k + HAUT * (z + L * (0.16 * math.sin(k * 2.2) - chute * k * k))
        tube(p, [arc(0), arc(0.5), arc(0.85)], [0.05 + 0.018 * L, 0.04 + 0.01 * L, 0.02], 3, rng, gris=0.8, bout=False)
        n = max(2 if arbre.niveau < 2 else 1, round(budget * part / 2 * L / somme))
        for i in range(n):
            k = 0.30 + 0.70 * (i + 0.5) / n if n > 1 else 0.6
            cote = (0, 1, -1)[i % 3] if k < 0.92 else 0
            av = unit(arc(min(1, k + 0.05)) - arc(k - 0.05))
            y = unit(av + lat * cote * 0.95 - HAUT * rng.uniform(0.05, 0.30))
            nf = unit(HAUT * 0.75 + d * 0.62 + rng.normal(0, 0.16, 3))
            x = unit(croix(y, nf))
            t = esp["carte"] * gross * (0.55 + 0.45 * min(1, L / (0.6 * R))) * rng.uniform(0.85, 1.15)
            if arbre.niveau:
                t = min(t, L * 1.25 + 1.2)
            s = 0.16 + 0.62 * k + 0.16 * f + rng.uniform(-0.14, 0.14)
            q, gr = poser_role(arbre, s)
            carte(q, arc(k) + y * t * 0.18, x, y, t * 0.92, t, unit(0.55 * HAUT + 0.60 * d), gr, CELLULES["sapin"][int(rng.integers(2))], d + HAUT * 0.35, rng.random() < 0.5, 0.78, 1.10)
    # flèche : trois palmes dressées
    for i in range(3 if arbre.niveau < 2 else 2):
        a = i * 2.09
        d = np.array([math.cos(a), math.sin(a), 0])
        y = unit(HAUT + d * 0.18)
        q, gr = poser_role(arbre, 0.9)
        t = esp["carte"] * 0.95
        carte(q, HAUT * H * 0.955 + y * t * 0.2, unit(croix(y, d)), y, t * 0.75, t, unit(HAUT + d), gr, CELLULES["sapin"][0], d)


# ------------------------------------------------------------------------------------------------ squelette
def branche(piece, dep, arr, r0, r1, rng, cotes=4, seg=3, releve=0.45):
    """Branche qui monte en sortant du bois puis s'aplatit sous sa touffe."""
    v = arr - dep
    h, lg = np.array([v[0], v[1], 0]), math.sqrt(float(v @ v))
    m1 = dep + h * 0.38 + HAUT * v[2] * (0.38 + releve * 0.5) + rng.normal(0, 0.05, 3) * lg
    m2 = dep + h * 0.72 + HAUT * v[2] * (0.72 + releve * 0.35) + rng.normal(0, 0.04, 3) * lg
    pts = courbe([dep, m1, m2, arr], seg)
    tube(piece, pts, [r0 + (r1 - r0) * (i / seg) ** 0.8 for i in range(seg + 1)], cotes, rng, gris=0.95, bout=False)
    return pts


def brindilles(piece, pts, t, r, n, rng):
    fin, dec = pts[-1], rng.random() * 6.28
    for i in range(n):
        a = dec + (i + rng.uniform(-0.25, 0.25)) / n * 6.28
        d = np.array([math.cos(a), math.sin(a), rng.uniform(0.0, 0.25)])
        L = t.r * rng.uniform(0.55, 0.85)
        dep = pts[-2] + (fin - pts[-2]) * rng.uniform(0.2, 1.0)
        mi = dep + d * L * 0.5 + HAUT * L * 0.10
        tube(piece, [dep, mi, dep + d * L + HAUT * L * 0.05], [r, r * 0.6, 0.02], 3, rng, gris=0.9, bout=False)
        if i == 0:  # un rameau fourchu par branche
            c = unit(d + 0.8 * croix(HAUT, d) * (1 if rng.random() < 0.5 else -1))
            tube(piece, [mi, mi + c * L * 0.5 + HAUT * L * 0.08], [r * 0.5, 0.02], 3, rng, gris=0.9, bout=False)


def colonne(esp, rng):
    """Peuplier, cyprès : touffes dressées empilées en hélice autour du fût."""
    H, z0, n = esp["hauteur"], esp["couronne"], esp["etages"]
    T, dec = [], rng.random() * 6.28
    for i in range(n):
        f = i / (n - 1)
        env = float(np.interp(f, np.linspace(0, 1, len(esp["profil"])), esp["profil"])) * esp["rayon"]
        a = dec + i * 2.4
        r = esp["touffe"] * (0.42 + 0.68 * env / esp["rayon"]) * rng.uniform(0.9, 1.1)
        q = max(0, env - r * 0.8)
        e = r * esp["plat"]
        T.append(Touffe([q * math.cos(a), q * math.sin(a), z0 + e * 0.6 + (H - z0 - 1.5 * e) * f], r, e, a))
    return T


def marques(p, g, ray, n, rng):
    """Bouleau : lentilles sombres couchées sur l'écorce claire."""
    for _ in range(n):
        u = rng.uniform(0.3, 0.72 * (len(g) - 1))
        k = int(u)
        c, r = g[k] + (g[k + 1] - g[k]) * (u - k), ray[k] + (ray[k + 1] - ray[k]) * (u - k)
        a, da, dz = rng.random() * 6.28, rng.uniform(0.35, 0.65), rng.uniform(0.07, 0.15)
        pt = lambda b, z: c + np.array([math.cos(b), math.sin(b), 0]) * (r * 1.09 + 0.02) + HAUT * z
        nm = np.array([math.cos(a), math.sin(a), 0])
        q = [p.sommet(v, nm, 0.22) for v in (pt(a - da, 0), pt(a, -dz), pt(a + da, 0.02), pt(a, dz))]
        p.tri(q[0], q[1], q[2])
        p.tri(q[0], q[2], q[3])


def poser_touffes(esp, rng):
    if esp.get("archi") == "colonne":
        return colonne(esp, rng)
    """Étages : chaque niveau porte des touffes sur l'enveloppe de la couronne, décalées d'un étage à l'autre."""
    H, z0 = esp["hauteur"], esp["couronne"]
    niv, prof = esp["etages"], esp["profil"]
    T, dec = [], rng.random() * 6.28
    for j in range(niv):
        f = j / max(1, niv - 1)
        env = float(np.interp(f, np.linspace(0, 1, len(prof)), prof)) * esp["rayon"]
        rt = esp["touffe"] * (1.12 - 0.42 * f)
        ep = rt * esp["plat"]
        z = z0 + (H - z0 - ep) * f
        if env < rt * 1.25:
            T.append(Touffe([rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), z - ep * 0.5], max(env, rt * 0.8), ep * 1.7))
            continue
        nb = max(2, round(esp["densite"] * 2 * math.pi * (env - rt * 0.8) / (2 * rt)))
        dec += 2.1 + rng.uniform(-0.3, 0.3)
        for i in range(nb):
            a = dec + 2 * math.pi * (i + rng.uniform(-0.16, 0.16)) / nb
            q = (env - rt * 0.85) * rng.uniform(0.86, 1.14)
            r = rt * rng.uniform(0.68, 1.22)
            # `decalage` : part de l'écart entre étages dont chaque masse monte ou descend, pour casser l'effet de galettes
            dz = rng.uniform(-0.63, 0.63) * esp.get("desordre", 1.0) * ep + rng.uniform(-0.5, 0.5) * esp.get("decalage", 0) * (H - z0) / niv
            T.append(Touffe([q * math.cos(a), q * math.sin(a), z + dz], r, r * esp["plat"] * rng.uniform(0.9, 1.15), a, rng.uniform(1.0, 1.22)))
        if env > rt * 2.3:
            T.append(Touffe([rng.uniform(-0.4, 0.4) * rt, rng.uniform(-0.4, 0.4) * rt, z + ep * 0.7], rt * 0.95, ep))
    return T


def bois(arbre, esp, touffes, rng):
    p, R = arbre[esp.get("bois", "Tronc")], esp["tronc"]
    cime = max(t.c[2] for t in touffes)
    n_r = esp.get("racines", 6)
    ph = [rng.random() * 6.28 for _ in range(2)]

    def evase(pt, d):
        a = math.atan2(d[1], d[0])
        k = math.exp(-max(0, pt[2]) / (R * 1.25))
        return R * k * (0.72 + 0.26 * math.sin(n_r * a + ph[0]) + 0.10 * math.sin(3 * a + ph[1]))

    guides = []
    if esp.get("fourche"):
        zf = esp["fourche"]
        pen = rng.uniform(-0.45, 0.45, 2)
        haut = np.array([pen[0], pen[1], zf])
        pts = courbe([[0, 0, -0.2], [pen[1] * 0.35, -pen[0] * 0.35, zf * 0.33], [pen[0] * 0.3, pen[1] * 0.9, zf * 0.7], haut], 6)
        tube(p, pts, [R * (1 - 0.16 * i / 6) for i in range(7)], 11, rng, cannelures=0.07, evase=evase, bout=True)
        for i in range(esp["maitresses"]):
            a = esp.get("azimut", 0.0) + 2 * math.pi * i / esp["maitresses"] + rng.uniform(-0.2, 0.2)
            d = np.array([math.cos(a), math.sin(a), 0])
            e = d * esp["ecart"] * rng.uniform(0.9, 1.1)
            dz = HAUT * (cime - esp["touffe"] * 0.3 - i * esp.get("decale", 2.0) - zf)
            g = courbe([haut - HAUT * R * 1.4 + d * R * 0.12, haut + e * 0.33 + dz * 0.17, haut + e * 0.80 + dz * 0.50,
                        haut + e * 0.92 + dz * 0.78 + rng.normal(0, 0.3, 3), haut + e * 0.8 + dz], 9)
            r0 = R * (0.70 if i == 0 else 0.60)
            ray = [r0 * (1 - 0.88 * (k / 9) ** 0.85) for k in range(10)]
            tube(p, g, ray, 7, rng, cannelures=0.05, bout=False)
            guides.append((g, ray))
    else:
        dr = esp.get("penche", 0.7)
        g = courbe([[0, 0, -0.2]] + [[rng.uniform(-dr, dr), rng.uniform(-dr, dr), cime * f] for f in (0.22, 0.45, 0.7)] + [[0, 0, cime - 0.4]], 11)
        ray = [R * (1 - 0.9 * (k / 11) ** 0.95) for k in range(12)]
        tube(p, g, ray, 9, rng, cannelures=0.07, evase=evase, bout=False)
        guides.append((g, ray))
        if esp.get("marques") and arbre.niveau == 0:
            marques(p, g, ray, esp["marques"], rng)
    racines(p, R * 1.18, n_r, R * esp.get("portee", 1.9), rng)
    for t in touffes:
        # départ : le point du bois plus bas que la touffe qui donne la montée la plus naturelle
        cible = t.c - HAUT * t.e * 0.30
        best = None
        for g, ray in guides:
            for k in range(1, len(g) - 1):
                h = math.hypot(cible[0] - g[k][0], cible[1] - g[k][1])
                dz = cible[2] - g[k][2]
                cost = h + 1.6 * abs(dz - h * esp.get("montee", 0.55)) + (50 if dz < 0.1 else 0) + (3 if g[k][2] < esp["couronne"] * 0.5 else 0)
                if best is None or cost < best[0]:
                    best = (cost, g[k], ray[k], h)
        _, dep, rd, h = best
        r0 = min(rd * 0.70, 0.11 + 0.032 * h + 0.025 * t.r)
        if h < 0.6:
            if esp.get("mort"):
                ramure_morte(p, [dep, cible], t, 0.12, rng)
            else:
                brindilles(p, [dep, cible], t, 0.09, 3, rng)
            continue
        pts = branche(p, dep, cible, r0, r0 * 0.30, rng)
        if esp.get("mort"):
            ramure_morte(p, pts, t, r0 * 0.6, rng)
        else:
            brindilles(p, pts, t, r0 * 0.45, esp.get("brindilles", 3), rng)


def ramure_morte(p, pts, t, r, rng):
    """Arbre mort : rameaux nus, tordus, deux fois fourchus."""
    fin, dec = pts[-1], rng.random() * 6.28
    for i in range(4):
        a = dec + i * 1.57 + rng.uniform(-0.4, 0.4)
        d = np.array([math.cos(a), math.sin(a), rng.uniform(0.25, 1.0)])
        L = t.r * rng.uniform(0.7, 1.2)
        dep = pts[-2] + (fin - pts[-2]) * rng.uniform(0.3, 1.0)
        mi = dep + d * L * 0.45 + rng.normal(0, 0.12, 3) * L
        bout = mi + unit(d + rng.normal(0, 0.45, 3)) * L * 0.6
        tube(p, [dep, mi, bout], [r, r * 0.65, 0.02], 4, rng, gris=0.92, bout=False)
        for _ in range(2):
            k = rng.uniform(0.2, 0.8)
            tube(p, [mi + (bout - mi) * k, mi + (bout - mi) * k + unit(d + rng.normal(0, 0.8, 3)) * L * 0.42], [r * 0.45, 0.02], 3, rng, gris=0.88, bout=False)


COURONNE_RONDE = [0.72, 0.98, 1.0, 0.82, 0.45]
ESPECES = {
    "erable_fourchu": dict(hauteur=25, couronne=11.2, rayon=9.6, profil=[0.98, 0.90, 1.0, 0.80, 0.50], etages=5, touffe=3.5, plat=0.42, densite=0.78,
                           tronc=0.74, portee=2.3, fourche=5.4, maitresses=3, ecart=4.2, decale=1.8, azimut=0.15, cellules=["erable"], carte=2.2),
    "erable_elance": dict(hauteur=25.5, couronne=7.8, rayon=8.6, profil=[0.94, 1.0, 0.92, 0.80, 0.58, 0.34], etages=6, touffe=3.5, plat=0.46, densite=0.78,
                          tronc=0.66, portee=2.3, decalage=1.0, cellules=["erable"], carte=2.2),
    "chene": dict(hauteur=24, couronne=9.5, rayon=13.0, profil=[0.95, 1.0, 0.86, 0.50], etages=4, touffe=4.6, plat=0.50, densite=0.74, desordre=1.5,
                  tronc=1.25, portee=1.9, racines=7, fourche=5.0, maitresses=4, ecart=6.6, decale=1.2, cellules=["chene"], carte=2.6, budget=3300),
    "orme": dict(hauteur=29, couronne=13.0, rayon=11.5, profil=[0.42, 0.70, 0.95, 1.0, 0.66], etages=5, touffe=4.0, plat=0.40, densite=0.74,
                 tronc=0.80, portee=2.2, fourche=7.0, maitresses=4, ecart=5.6, decale=0.7, montee=1.1, cellules=["ovale"], carte=2.1, port=-0.15),
    "frene": dict(hauteur=29, couronne=10.5, rayon=8.0, profil=[0.70, 0.95, 1.0, 0.90, 0.72, 0.40], etages=6, touffe=3.1, plat=0.50, densite=0.66, desordre=1.4,
                  tronc=0.68, montee=0.95, decalage=1.25, cellules=["frene"], carte=2.6, budget=2400),
    "chataignier": dict(hauteur=26, couronne=8.0, rayon=11.2, profil=[1.0, 0.98, 0.86, 0.66, 0.36], etages=5, touffe=4.4, plat=0.54, densite=0.76,
                        tronc=1.15, portee=1.8, cellules=["chataignier"], carte=2.9, montee=0.4),
    "noyer": dict(hauteur=20.5, couronne=8.4, rayon=11.0, profil=COURONNE_RONDE, etages=4, touffe=4.2, plat=0.46, densite=0.62, desordre=1.6,
                  tronc=0.92, fourche=4.2, maitresses=3, ecart=5.4, decale=2.2, cellules=["noyer"], carte=3.0, budget=2300),
    "saule": dict(hauteur=19, couronne=12.0, rayon=8.6, profil=[1.0, 0.92, 0.50], etages=3, touffe=3.9, plat=0.42, densite=0.72,
                  tronc=1.05, portee=1.9, fourche=4.6, maitresses=3, ecart=4.4, decale=1.0, cellules=["bouleau"], carte=1.8, budget=900, rideau=11.5, budget_rideau=1900),
    "cerisier": dict(hauteur=17, couronne=8.0, rayon=10.2, profil=[0.86, 1.0, 0.62], etages=3, touffe=3.5, plat=0.40, densite=0.80, desordre=1.3,
                     tronc=0.66, fourche=3.4, maitresses=4, ecart=5.0, decale=0.9, cellules=["ovale"], carte=1.9, fleurs=0.45, budget=2500),
    "bouleau": dict(hauteur=27, couronne=9.0, rayon=5.7, profil=[0.80, 1.0, 1.0, 0.90, 0.74, 0.50, 0.22], etages=8, touffe=2.35, plat=0.72, densite=0.74, desordre=1.9,
                    tronc=0.42, portee=1.6, racines=5, bois="Tronc_clair", marques=26, cellules=["bouleau"], carte=1.75, port=-0.55, montee=0.8, budget=2700),
    "peuplier": dict(archi="colonne", hauteur=36, couronne=5.0, rayon=3.7, profil=[0.60, 0.95, 1.0, 0.88, 0.60, 0.10], etages=16, touffe=2.3, plat=1.35,
                     tronc=0.62, cellules=["peuplier"], carte=1.9, port=0.75, montee=1.8, budget=2700),
    "pommier": dict(hauteur=13.5, couronne=6.4, rayon=6.8, profil=[0.90, 1.0, 0.60], etages=3, touffe=2.9, plat=0.55, densite=0.80, desordre=1.4,
                    tronc=0.55, fourche=2.7, maitresses=3, ecart=3.0, decale=0.9, cellules=["ovale"], carte=1.7, fruits=3, budget=1900),
    "hetre": dict(hauteur=31, couronne=9.5, rayon=9.0, profil=[0.72, 0.98, 1.0, 0.92, 0.74, 0.48], etages=6, touffe=4.1, plat=0.62, densite=0.88, desordre=0.8,
                  tronc=0.95, portee=2.0, decalage=0.85, cellules=["ovale", "bouleau"], carte=2.1, montee=0.7, budget=3300),
    "acacia": dict(hauteur=17.5, couronne=13.0, rayon=11.5, profil=[1.0, 0.80], etages=2, touffe=3.9, plat=0.26, densite=0.80,
                   tronc=0.62, fourche=5.0, maitresses=4, ecart=6.4, decale=0.5, cellules=["frene"], carte=2.0, montee=0.6, budget=2200),
    "arbre_mort": dict(mort=True, hauteur=22, couronne=8.5, rayon=8.0, profil=[0.9, 1.0, 0.85, 0.5], etages=4, touffe=2.9, plat=0.5, densite=0.46, desordre=1.8,
                       tronc=0.92, portee=2.2, fourche=6.0, maitresses=3, ecart=3.6, decale=3.0, montee=0.9),
    "cypres": dict(archi="colonne", hauteur=28, couronne=2.6, rayon=2.7, profil=[0.75, 1.0, 1.0, 0.80, 0.50, 0.14], etages=14, touffe=1.8, plat=1.7,
                   tronc=0.5, cellules=["sapin"], carte=2.0, port=1.3, montee=2.0, budget=2500),
    "pin_sylvestre": dict(hauteur=31, couronne=18.0, rayon=7.8, profil=[0.80, 1.0, 0.86, 0.45], etages=4, touffe=3.1, plat=0.42, densite=0.66, desordre=1.8,
                          tronc=0.72, portee=1.6, penche=1.1, cellules=["pin"], carte=2.3, montee=0.5, budget=2300),
    "cedre": dict(hauteur=30, couronne=8.0, rayon=12.5, profil=[1.0, 0.96, 0.82, 0.66, 0.46, 0.22], etages=6, touffe=4.4, plat=0.22, densite=0.66, desordre=1.2,
                  tronc=1.15, portee=1.7, cellules=["pin"], carte=2.3, montee=0.25, budget=3300),
    "sapin": dict(archi="conifere", hauteur=33, couronne=3.6, rayon=7.8, etages=15, branches=8, tronc=0.66, chute=0.36, carte=2.35, budget=3900),
    "epicea": dict(archi="conifere", hauteur=37, couronne=4.4, rayon=5.6, etages=18, branches=7, tronc=0.58, chute=0.62, galbe=0.75, carte=2.15, budget=3700),
}


def vieillir(esp, age):
    """Trois âges : jeune (petit, peu d'étages), adulte, ancien (large, tronc fort, silhouette irrégulière)."""
    e = dict(esp)
    if age == "adulte":
        return e
    k = dict(jeune=(0.60, 0.56, 0.72, 0.50, 0.52), ancien=(1.10, 1.17, 1.10, 1.42, 1.12))[age]
    for cle, f in (("hauteur", k[0]), ("couronne", k[0]), ("rideau", k[0]), ("fourche", k[0]), ("rayon", k[1]), ("ecart", k[1]), ("decale", k[1]), ("touffe", k[2]), ("tronc", k[3])):
        if e.get(cle):
            e[cle] = e[cle] * f
    e["budget"], e["budget_rideau"] = int(e.get("budget", 2900) * k[4]), int(e.get("budget_rideau", 0) * k[4])
    if age == "jeune":
        e["etages"] = max(3, e["etages"] - (4 if e.get("archi") else 1))
        if not e.get("archi"):  # houppier compact : aucune touffe isolée au bout d'un fil
            e["couronne"] *= 0.94
            e["densite"] = max(0.85, e["densite"])
        e["maitresses"] = min(e.get("maitresses", 2), 2)
        e["carte"] = e.get("carte", 2) * 0.88
        e["marques"] = e.get("marques", 0) // 2
    else:
        e["desordre"] = e.get("desordre", 1.0) * 1.5
    return e


def arbre(nom, espece, age, graine, niveau=0):
    esp, rng = vieillir(ESPECES[espece], age), np.random.default_rng(graine)
    a = Arbre(nom, niveau)
    if esp.get("archi") == "conifere":
        conifere(a, esp, esp["budget"], rng)
        return a
    T = poser_touffes(esp, rng)
    bois(a, esp, T, rng)
    if not esp.get("mort"):
        feuillage(a, T, esp.get("budget") or 2900, esp, rng)
        if esp.get("rideau"):
            rideaux(a, T, esp["budget_rideau"], esp, rng)
    return a


# ------------------------------------------------------------------------------------------------ GLB
def ecrire_glb(chemin, items, texture=None):
    """items : [(Arbre, (x, y))]. COLOR_0 porte les gris tels quels (Roblox lit du sRGB direct)."""
    buf, views, accs, meshes, nodes, roots = bytearray(), [], [], [], [], []

    def vue(data, target=None):
        while len(buf) % 4:
            buf.append(0)
        v = {"buffer": 0, "byteOffset": len(buf), "byteLength": len(data)}
        if target:
            v["target"] = target
        views.append(v)
        buf.extend(data)
        return len(views) - 1

    def acc(arr, ct, typ, target, **kw):
        accs.append(dict(bufferView=vue(arr.tobytes(), target), componentType=ct, count=len(arr), type=typ, **kw))
        return len(accs) - 1

    signe = np.array([1, 1, -1], np.float32)
    for a, (px, py) in items:
        kids = []
        for nom, p in a.pieces.items():
            if not p.I:
                continue
            P = np.array(p.P, np.float32)[:, [0, 2, 1]] * signe
            N = np.array(p.N, np.float32)[:, [0, 2, 1]] * signe
            C = np.full((len(P), 4), 65535, np.uint16)
            C[:, :3] = np.round(np.clip(np.array(p.C), 0, 1)[:, None] * 65535).astype(np.uint16)
            attr = {"POSITION": acc(P, 5126, "VEC3", 34962, min=P.min(0).tolist(), max=P.max(0).tolist()),
                    "NORMAL": acc(N, 5126, "VEC3", 34962), "COLOR_0": acc(C, 5123, "VEC4", 34962, normalized=True)}
            carte = len(p.UV) == len(p.P)
            if carte:
                attr["TEXCOORD_0"] = acc(np.array(p.UV, np.float32), 5126, "VEC2", 34962)
            ind = acc(np.array(p.I, np.uint16).reshape(-1), 5123, "SCALAR", 34963)
            meshes.append({"name": f"{a.nom}_{nom}", "primitives": [{"attributes": attr, "indices": ind, "material": 1 if carte else 0}]})
            nodes.append({"name": nom, "mesh": len(meshes) - 1})
            kids.append(len(nodes) - 1)
        nodes.append({"name": a.nom, "children": kids, "translation": [px, 0, -py]})
        roots.append(len(nodes) - 1)
    # « Cartes » est toujours écrit : un matériau désigné mais absent fait refuser le fichier par Roblox
    pbr = {"metallicFactor": 0, "roughnessFactor": 0.9}
    mats = [{"name": "Peint", "doubleSided": True, "pbrMetallicRoughness": dict(pbr, baseColorFactor=[1, 1, 1, 1])},
            {"name": "Cartes", "doubleSided": True, "alphaMode": "MASK", "alphaCutoff": 0.5, "pbrMetallicRoughness": dict(pbr)}]
    doc = {"asset": {"version": "2.0", "generator": "RobloxForge arbres_premium"}, "scene": 0, "scenes": [{"nodes": roots}], "nodes": nodes, "meshes": meshes, "materials": mats}
    if texture:
        doc["images"] = [{"name": "planche_feuilles", "mimeType": "image/png", "bufferView": vue(open(texture, "rb").read())}]
        doc["textures"] = [{"source": 0}]
        mats[1]["pbrMetallicRoughness"]["baseColorTexture"] = {"index": 0}
    while len(buf) % 4:
        buf.append(0)
    doc.update(accessors=accs, bufferViews=views, buffers=[{"byteLength": len(buf)}])
    js = json.dumps(doc, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    with open(chemin, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(buf)))
        f.write(struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(buf), 0x004E4942) + bytes(buf))
