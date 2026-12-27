"""Arbres et arbustes à os (Python + numpy, sans Blender), à graine fixe. Reprend les outils de ../arbres_premium/arbres_gen.py.

Une plante = un squelette ramifié (tronc, maîtresses, branches, rameaux) ; les cartes de feuilles poussent SUR les rameaux,
en trois couches : dedans (sombre), dehors (moyenne), dessus et jeunes pousses (claire, plus petite, plus jaune).
Une carte = un rameau entier de 20 à 45 petites feuilles, vrillé (2 triangles non plans), dont les normales viennent de
la forme du bouquet : les cartes voisines se fondent en une masse au lieu de se lire comme de grandes feuilles. S'y ajoutent de vraies
feuilles en géométrie sur les rameaux bas, ceux que le joueur voit de près. Écorce : colonne de ecorces_couleur.png.
Os : Racine (fixe, sans influence), Base (pied du tronc), Haut (houppier), B1..Bn (secteurs, pivot à la naissance des
maîtresses), F1..Fn (feuilles du secteur : seules les pointes des cartes les suivent). Le jeu bouge Haut, B et F.
Trois niveaux depuis le même squelette : 0 proche, 1 moyen, 2 loin (sans os). Repère interne : Z en haut, 1 unité = 1 stud.
"""
import json
import math
import os
import struct
import sys

import numpy as np

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(ICI, "..", "arbres_premium"))
from arbres_gen import HAUT, Arbre, courbe, croix, lisse, unit  # noqa: E402
from planche2 import CASES, GRILLE, MARGE, PLEIN  # noqa: E402

COLONNES = {"fissuree": 0, "crevassee": 1, "ecailles": 2, "lisse": 3}
GOLD = 2.39996


class Plante(Arbre):
    def __init__(self, nom, niveau, secteurs):
        super().__init__(nom, niveau)
        self.secteurs = secteurs
        self.pivots = {}  # secteur -> point
        self.haut = np.zeros(3)
        self.bois = "Tronc"

    def piece(self, role):
        p = self[role]
        if not hasattr(p, "W"):
            p.W, p.RGB = [], []
        return p


def sommet(p, pos, nm, rgb, uv, os_):
    i = p.sommet(np.asarray(pos, float), nm, float(np.mean(rgb)), uv)
    p.W.append(os_)
    p.RGB.append(rgb)
    return i


def melange(a, b, t):
    t = min(1.0, max(0.0, t))
    return {b: 1.0} if t > 0.99 else ({a: 1.0} if t < 0.01 else {a: 1 - t, b: t})


def feuilles_os(s, w):
    return {f"B{s}": 1 - w, f"F{s}": w} if w > 0.01 else {f"B{s}": 1.0}


def interpole(g, t):
    u = t * (len(g) - 1)
    i = min(int(u), len(g) - 2)
    return g[i] + (g[i + 1] - g[i]) * (u - i)


# ------------------------------------------------------------------------------------------------ bois
def tube(pl, pts, ray, cotes, col, poids, rng, evase=None, cannel=0.0, gris=1.0, bout=False):
    """Tube à écorce. poids(k) : influences d'os de l'anneau k. Normales lisses : l'écorce fait le relief."""
    p = pl.piece(pl.bois)
    n, pas = len(pts), 1 / 4
    T = [unit(pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]) for i in range(n)]
    u = unit(croix(T[0], [0.31, 0.95, 0.05]))
    rel = [1 + cannel * math.sin(k * 2.4 + 1) for k in range(cotes)]
    # une petite branche ne montre qu'une part de la colonne d'écorce, sinon les fissures seraient minuscules
    part = min(1.0, max(0.12, ray[0] / 0.75))
    dv, du, lon, A = rng.random(), rng.random() * (1 - part), 0.0, []
    for i in range(n):
        if i:
            lon += float(np.linalg.norm(pts[i] - pts[i - 1]))
        u = unit(u - T[i] * float(u @ T[i]))
        v, an = croix(T[i], u), []
        for k in range(cotes + 1):
            a = 2 * math.pi * k / cotes
            d = u * math.cos(a) + v * math.sin(a)
            r = ray[i] * rel[k % cotes] + (evase(pts[i], d) if evase else 0)
            uu = (col + 0.012 + 0.976 * (du + part * k / cotes)) * pas
            an.append(sommet(p, pts[i] + d * r, d, [gris] * 3, (uu, dv - lon / 7.5), poids(i)))
        A.append(an)
    for i in range(n - 1):
        for k in range(cotes):
            a, b, c, d = A[i][k], A[i][k + 1], A[i + 1][k + 1], A[i + 1][k]
            p.tri(a, b, c)
            if ray[i + 1] > 0.021:
                p.tri(a, c, d)
    if bout:
        c = sommet(p, pts[-1] + T[-1] * ray[-1] * 0.3, T[-1], [gris * 0.8] * 3, ((col + 0.5) * pas, dv), poids(n - 1))
        for k in range(cotes):
            p.tri(c, A[-1][k], A[-1][k + 1])


# ------------------------------------------------------------------------------------------------ feuilles
def uv_case(case, u, v):
    b = MARGE.get(case, 0.0010)
    case %= 100
    pas = 1 / GRILLE
    return (case % GRILLE) * pas + b + u * (pas - 2 * b), (case // GRILLE) * pas + b + v * (pas - 2 * b)


def carte(pl, role, base, y, nf, L, H, case, g, teinte, centre, dehors, s, souple, vrille, miroir):
    """Rameau vrillé : pied à `base`, axe `y`, face `nf`. souple : part de la pointe qui suit l'os des feuilles.
    centre : milieu du bouquet ; la normale et le gris de chaque coin en dépendent, pas ceux de la carte entière."""
    p = pl.piece(role)
    x = unit(croix(y, nf))
    nf = unit(croix(x, y))
    if float(nf @ dehors) < 0:
        nf, x = -nf, -x
    q, bombe = [], pl.niveau == 1  # moyen : carte bombée au milieu, qui ne se réduit plus à un trait vue par la tranche
    for sy, sx in ((0, -1), (0, 1)) + (((0.5, 1), (0.5, -1)) if bombe else ()) + ((1, 1), (1, -1)):
        pos = base + x * sx * L / 2 + y * sy * H + nf * (vrille * L * sx * (2 * sy - 1) + (0.17 * H if sy == 0.5 else 0))
        rond = unit(unit(pos - centre) * 0.9 + dehors * 0.45 + HAUT * 0.5)
        f = g * (0.87 + 0.08 * sy + 0.10 * lisse(-0.5, 0.9, rond[2]))
        q.append(sommet(p, pos, rond, [min(1.0, f * t) for t in teinte],
                        uv_case(case, 0.5 + (-sx if miroir else sx) / 2, 1 - sy), feuilles_os(s, souple * sy)))
    for i in range(0, len(q) - 2, 2):
        a, b, c, d = q[i : i + 4] if i == 0 else (q[i + 1], q[i], q[i + 2], q[i + 3])
        p.tri(a, b, c, nf)
        p.tri(a, c, d, nf)


# demi-contours simples de vraies feuilles : (largeur, hauteur), base en bas
CONTOURS = {
    "erable": [(0.0, 0.0), (0.42, 0.04), (0.28, 0.30), (0.62, 0.62), (0.22, 0.60), (0.0, 1.0)],
    "ovale": [(0.0, 0.0), (0.34, 0.30), (0.30, 0.66), (0.0, 1.0)],
    "lame": [(0.0, 0.0), (0.10, 0.40), (0.0, 1.0)],
}


def vraie_feuille(pl, role, base, y, nf, t, forme, g, teinte, s):
    p = pl.piece(role)
    x = unit(croix(y, nf))
    nf = unit(croix(x, y))
    C = CONTOURS[forme]
    m = [sommet(p, base + y * t * h, nf, [min(1, g * (0.85 + 0.15 * h) * c) for c in teinte], PLEIN, feuilles_os(s, 0.9)) for h in (0.0, 0.5, 1.0)]
    for cote in (-1, 1):
        b = [sommet(p, base + x * cote * w * t + y * h * t - nf * 0.30 * w * t, unit(nf + x * cote * 0.35), [min(1, g * (0.92 if cote < 0 else 1.0) * c) for c in teinte], PLEIN, feuilles_os(s, 0.9)) for w, h in C[1:-1]]
        ch = [m[0]] + b + [m[2]]
        for i in range(len(ch) - 1):
            if ch[i] != m[1]:
                p.tri(m[1], ch[i], ch[i + 1], nf)


def role_de(pl, s):
    if pl.niveau == 2:  # deux pièces au loin : moins d'appels de dessin
        return ("Feuilles_ombre", 0.95 + 0.05 * s) if s < 0.42 else ("Feuilles_lumiere", 0.60 + 0.34 * min(1, (s - 0.42) * 2))
    if s < 0.36:
        return "Feuilles_ombre", 0.90 + 0.10 * max(0, s) / 0.36
    if s < 0.74:
        return "Feuilles_milieu", 0.88 + 0.12 * (s - 0.36) / 0.38
    return "Feuilles_lumiere", 0.84 + 0.16 * min(1, (s - 0.74) / 0.26)


def nuance(rng, jeune=0.0):
    """Teinte propre à un rameau, autour du blanc : plus jaune (jeune, mûr) ou plus froide."""
    c = float(np.clip(rng.normal(0, 0.035), -0.08, 0.08))
    return (1.0 - max(0, -c) * 1.2, 1.0 - abs(c) * 0.25, 0.94 - max(0, c) * 2.0 - 0.10 * jeune)


# part des rameaux gardés et agrandissement, par niveau ; les cases « masse » dessinent des feuilles plus petites,
# pour que la taille apparente d'une feuille reste la même à toutes les distances
PART = ((1.0, 1.0), (0.36, 1.60), (0.24, 2.10))


def poser_feuilles(pl, e, feuilles, rng, z0, H, R):
    part, gros = PART[pl.niveau]
    part *= e.get("part", (1, 1, 1))[pl.niveau]
    C, t0 = e["cases"], e["carte"]
    c0 = np.array([0, 0, z0 + (H - z0) * 0.42])
    garde = np.random.default_rng(5).random(len(feuilles)) < part
    bas = sorted(range(len(feuilles)), key=lambda i: feuilles[i][0][2])[: e.get("vraies", 0) // 3] if pl.niveau == 0 else []
    for i, (pt, d, k, s, centre, rayon, t) in enumerate(feuilles):
        jet = rng.random(4)  # même tirage à tous les niveaux : la silhouette ne change pas
        dehors, ray = unit((pt - c0) * [1, 1, 0.8]), unit(pt + d * 0.8 - centre)
        prof = min(1.0, float(np.linalg.norm((pt - c0) / [R, R, (H - z0) * 0.62])))  # 0 au coeur, 1 au bord
        for m in range(e.get("couches", 2)):
            r2 = np.random.default_rng(int(jet[m] * 1e9))
            if not garde[i] or (pl.niveau == 2 and m):
                continue
            jeune = pl.niveau < 2 and m == 1 and k > 0.70 and prof > 0.62 and r2.random() < e.get("jeunes", 0.35)
            if jeune:
                y = unit(d * 0.7 + HAUT * 0.55 + dehors * 0.35 + r2.normal(0, 0.16, 3))
                base = pt + d * t0 * 0.42
            else:
                y = unit(d + r2.normal(0, 0.28, 3) + dehors * 0.25 - HAUT * e.get("tombe", 0.12) * (1 if m else 0.3))
                base = pt - d * t0 * 0.10 * m
            nf = unit(ray * 0.55 + HAUT * 0.35 + dehors * 0.75 + r2.normal(0, 0.20, 3))
            taille = t0 * gros * (0.62 if jeune else r2.uniform(0.80, 1.18))
            clair = 0.10 + 0.28 * lisse(-0.6, 0.8, ray[2]) + 0.34 * prof + 0.18 * lisse(z0, H, pt[2]) + (0.10 if jeune else 0) + 0.03 * m + r2.uniform(-0.11, 0.11)
            role, g = role_de(pl, clair)
            cases = C["jeune"] if jeune else (C["masse"] if pl.niveau else C["mur"])
            if C.get("fleur") and prof > 0.6 and r2.random() < e["fleurs"]:
                cases, role, g = C["fleur"], "Fleurs", 0.95
            if pl.niveau:  # une masse est centrée sur le rameau
                base = base - y * taille * 0.35
            vu = unit(dehors * 0.8 + ray * 0.5 + HAUT * 0.15)
            carte(pl, role, base, y, nf, taille, taille * 1.05, cases[int(r2.integers(len(cases)))], g, nuance(r2, float(jeune)), centre - vu * rayon * 0.5, vu, s,
                  r2.uniform(0.35, 1.0), r2.uniform(0.15, 0.24) * (1 if r2.random() < 0.5 else -1), r2.random() < 0.5)
    for i in bas:
        pt, d, k, s = feuilles[i][:4]
        r2 = np.random.default_rng(900 + i)
        for _ in range(3):
            y = unit(d + r2.normal(0, 0.6, 3) - HAUT * 0.25)
            nf = unit(HAUT + unit(pt - c0) * 0.5 + r2.normal(0, 0.3, 3))
            role, g = role_de(pl, r2.uniform(0.30, 0.95))
            vraie_feuille(pl, role, pt + d * r2.uniform(0.2, 1.1) * t0 + r2.normal(0, 0.25, 3), y, nf, e["feuille"] * r2.uniform(0.8, 1.15), e["contour"], g, nuance(r2, 0.3), s)


# ------------------------------------------------------------------------------------------------ feuillus
def feuillu(pl, e, rng):
    """Croissance : tronc -> maîtresses -> branches -> rameaux ; l'enveloppe et les trouées règlent les longueurs."""
    niv = pl.niveau
    H, R, z0, r0 = e["hauteur"], e["rayon"], e["couronne"], e["tronc"]
    col = COLONNES[e["ecorce"]]
    ph = rng.uniform(0, 6.28, 6)
    trous = [(rng.uniform(0, 6.28), rng.uniform(0.15, 0.8), rng.uniform(0.35, 0.6)) for _ in range(e["trous"])]

    def enveloppe(z, a):
        """Rayon permis selon la hauteur et l'azimut : irrégulier, creusé par les trouées."""
        f = min(1, max(0, (z - z0) / (H - z0)))
        r = R * float(np.interp(f, np.linspace(0, 1, len(e["profil"])), e["profil"]))
        r *= 1 + 0.13 * math.sin(2 * a + ph[0] + 2 * f) + 0.10 * math.sin(3 * a + ph[1] - 4 * f)
        for ta, tf, tr_ in trous:
            d = abs((a - ta + math.pi) % (2 * math.pi) - math.pi) / 1.1
            r *= 1 - 0.32 * math.exp(-((d / tr_) ** 2 + ((f - tf) / (tr_ * 0.5)) ** 2))
        return r

    nr = e["racines"]

    def evase(pt, d):
        a = math.atan2(d[1], d[0])
        return r0 * math.exp(-max(0, pt[2]) / (r0 * 1.15)) * (0.62 + 0.42 * max(0, math.sin(nr * a + ph[2])) + 0.12 * math.sin(3 * a + ph[3]))

    # 1. tronc fourchu, jamais droit
    pen, zf = rng.uniform(-1, 1, 2) * e["penche"], e["fourche"]
    pts = [np.array([0, 0, -0.5]), np.array([0, 0, 0.35])]
    pts += [np.array([pen[0] * f + math.sin(f * 4 + ph[4]) * r0 * 0.4 * f, pen[1] * f + math.cos(f * 3.3 + ph[5]) * r0 * 0.4 * f, zf * f]) for f in (0.22, 0.45, 0.72, 1.0)]
    tr = courbe(pts, (10, 6, 4)[niv])
    hz = [max(0, q[2]) / zf for q in tr]
    pl.haut = np.array([pen[0] * 0.3, pen[1] * 0.3, zf * 0.5])
    tube(pl, tr, [r0 * (1 - 0.20 * f ** 0.9) for f in hz], (12, 8, 5)[niv], col, lambda i: melange("Base", "Haut", lisse(0.25, 1.0, hz[i])), rng, evase, 0.05, bout=True)
    if niv < 2:  # racines : crêtes qui prolongent l'évasement et plongent dans le sol
        for i in range(nr):
            a = (math.pi / 2 - ph[2] + 2 * math.pi * i) / nr + rng.uniform(-0.1, 0.1)
            d = np.array([math.cos(a), math.sin(a), 0])
            s = np.array([-d[1], d[0], 0]) * rng.uniform(-0.5, 0.5)
            L = r0 * rng.uniform(1.4, 2.6)
            g = courbe([d * r0 + HAUT * r0 * 0.75, d * r0 * 1.7 + s * r0 * 0.4 + HAUT * r0 * 0.30, d * (r0 * 1.5 + L * 0.65) + s * L * 0.6 + HAUT * r0 * 0.06, d * (r0 * 1.5 + L) + s * L - HAUT * 0.45], 4 - niv)
            tube(pl, g, list(np.linspace(r0 * 0.38, 0.03, len(g))), 6 - 3 * niv, col, lambda i: {"Base": 1.0}, rng, gris=0.92)

    # 2. maîtresses, une par secteur d'os
    axes, M = [], pl.secteurs
    for i in range(M):
        a = ph[0] + 2 * math.pi * i / M + rng.uniform(-0.25, 0.25)
        d = np.array([math.cos(a), math.sin(a), 0])
        cime = (H - 1.2) * (1.0 if i == 0 else rng.uniform(0.74, 0.88))
        ec = e["ecart"] * (0.10 if i == 0 else rng.uniform(0.9, 1.15))
        q, dz = tr[-1], cime - zf
        g = courbe([q - unit(q - tr[-2]) * r0 * 0.9, q + d * ec * 0.35 + HAUT * dz * 0.16, q + d * ec * 0.85 + HAUT * dz * 0.50 + rng.normal(0, 0.35, 3), q + d * ec + HAUT * dz], (9, 6, 3)[niv])
        rr = [r0 * (0.66 if i == 0 else 0.56) * (1 - 0.90 * (k / (len(g) - 1)) ** 0.8) for k in range(len(g))]
        pl.pivots[i + 1] = q
        axes.append((g, rr, i + 1))
        tube(pl, g, rr, (8, 6, 3)[niv], col, lambda k, s=i + 1, n=len(g): melange("Haut", f"B{s}", lisse(0, 0.5, k / (n - 1))), rng, cannel=0.04)

    # 3. branches
    feuilles, nb, dec = [], e["branches"], rng.random() * 6.28
    for i in range(nb):
        g0, rr, s = axes[i % M if i < nb * 0.7 else 0]  # la flèche centrale porte les dernières
        f = (i + rng.uniform(0.1, 0.9)) / nb
        tk = 0.14 + 0.84 * f ** 0.9
        p0, r = interpole(g0, tk), float(np.interp(tk, np.linspace(0, 1, len(rr)), rr))
        libre = math.atan2(p0[1], p0[0])
        a = dec + i * GOLD + rng.uniform(-0.3, 0.3)
        a = libre + ((a - libre + math.pi) % (2 * math.pi) - math.pi) * (1.0 if g0 is axes[0][0] else 0.62)  # du côté libre de la maîtresse
        L = max(2.2, (enveloppe(p0[2] + 1.5, a) - 0.5 * math.hypot(p0[0], p0[1])) * rng.uniform(0.82, 1.08))
        d = unit([math.cos(a), math.sin(a), e["montee"] * (0.55 + 0.75 * f)])
        lat = unit(croix(HAUT, d))
        tors = lat * rng.uniform(-0.16, 0.16) * L
        g = courbe([p0, p0 + d * L * 0.36 + tors * 0.5, p0 + d * L * 0.72 + tors - HAUT * L * 0.05, p0 + d * L + tors * 0.4 - HAUT * L * e["retombe"]], (5, 2, 1)[niv])
        rb = min(r * 0.62, 0.10 + 0.034 * L)
        tube(pl, g, [rb * (1 - 0.82 * k / (len(g) - 1)) for k in range(len(g))], (6, 3, 3)[niv], col, lambda k, s=s: {f"B{s}": 1.0}, rng, gris=0.95)
        # 4. branches secondaires, puis rameaux
        m = max(3, round(e["secondes"] * L / R * 1.25))
        for j in range(m + 1):
            t = 0.30 + 0.66 * (j + rng.uniform(0, 0.5)) / m if j < m else 1.0
            q = interpole(g, min(1, t))
            if j < m:
                d2 = unit(unit(g[-1] - g[0]) * 0.62 + lat * (1 if j % 2 else -1) * rng.uniform(0.55, 1.05) + HAUT * rng.uniform(-0.12, 0.62))
                L2 = L * (0.50 - 0.24 * t) * rng.uniform(0.8, 1.25) + 0.7
            else:
                d2, L2 = unit(g[-1] - g[-2] + HAUT * 0.2), 1.3
            fin = q + d2 * L2 + HAUT * L2 * rng.uniform(-0.05, 0.16)
            mi = (q + fin) / 2 + rng.normal(0, 0.05, 3) * L2
            if j < m and (niv == 0 or (niv == 1 and L2 > 2.6)):
                tube(pl, [q, mi, fin] if niv == 0 and L2 > 2.6 else [q, fin], [rb * 0.42, rb * 0.26, 0.02] if niv == 0 and L2 > 2.6 else [rb * 0.42, 0.02], 3, col, lambda k, s=s: {f"B{s}": 1.0}, rng, gris=0.90)
            n3 = e["rameaux"] + (j == m)
            for c in range(n3):
                k = 0.18 + 0.82 * (c + rng.uniform(0.2, 0.8)) / n3
                b = c * GOLD + j + a
                autour = unit(lat * math.cos(b) + unit(croix(d2, lat)) * math.sin(b))
                feuilles.append((q + (fin - q) * k, unit(d2 * (0.55 + 0.4 * k) + autour * rng.uniform(0.45, 0.95) + HAUT * 0.22), k, s, q + d2 * L2 * 0.62, max(1.2, L2 * 0.85), t))
    # 5. la flèche et le haut des maîtresses portent aussi des rameaux : ni bâton nu, ni cime détachée du houppier
    for i, (g0, rr, s) in enumerate(axes):
        for j, t in enumerate(np.linspace(0.36 if i == 0 else 0.62, 1.0, 9 if i == 0 else 5)):
            q, vers = interpole(g0, float(t)), unit(g0[-1] - g0[-2])
            for c in range(3):
                b = (3 * j + c) * GOLD + ph[1]
                d2 = unit(np.array([math.cos(b), math.sin(b), 0.30]) + vers * (1.6 if t > 0.97 else 0.2))
                feuilles.append((q + d2 * R * 0.10 * (1 + c * 0.5) * (1.25 - 0.8 * t), d2, 0.8, s, q, R * 0.18, 0.9))
    if e.get("lanieres"):
        rideaux(pl, e, feuilles, rng, z0, H)
    poser_feuilles(pl, e, feuilles, rng, z0, H, R)


def rideaux(pl, e, feuilles, rng, z0, H):
    """Saule : lanières en cartes bout à bout, du bout des branches presque jusqu'au sol, à des hauteurs inégales."""
    part, gros = ((1.0, 1.0), (0.50, 1.7), (0.24, 2.6))[pl.niveau]
    garde = np.random.default_rng(8).random(len(feuilles))
    for i, (pt, d, k, s, centre, rayon, t) in enumerate(feuilles):
        r2 = np.random.default_rng(int(rng.random() * 1e9))
        if t < 0.42 or k < 0.30 or garde[i] > part * e["lanieres"]:
            continue
        dh = unit(np.array([pt[0], pt[1], 0]) + 1e-6)
        long_ = min(pt[2] - r2.uniform(1.6, 6.5), e["longueur"] * r2.uniform(0.55, 1.1))
        if long_ < 2:
            continue
        n = 1 if pl.niveau == 2 else max(1, round(long_ / (3.6, 5.0)[pl.niveau]))
        h, p0, angle = long_ / n, pt + d * 0.4, r2.uniform(-1.2, 1.2)
        face = unit(dh * math.cos(angle) + croix(HAUT, dh) * math.sin(angle))
        for j in range(n):
            bas = unit(-HAUT + dh * (0.34 / (1 + 2.2 * j)))
            clair = 0.36 + 0.28 * lisse(z0 * 0.5, H, p0[2]) + 0.18 * float(face @ dh) - 0.12 * j + r2.uniform(-0.12, 0.12)
            role, g = role_de(pl, clair)
            cas = CASES["saule_masse"][0] if pl.niveau else CASES["saule"][int(r2.integers(2))]
            bandeau(pl, role, p0, bas, unit(croix(bas, face)), face, 1.9 * gros, h * 1.03, cas, g, nuance(r2, 0.4 if j == n - 1 else 0), s, (j / n * 0.8, (j + 1) / n * 0.8 + 0.2))
            p0 = p0 + bas * h


def bandeau(pl, role, haut, bas, x, face, L, H, case, g, teinte, s, souple):
    p, q = pl.piece(role), []
    for sy in (0, 1):
        for sx in (0, 1):
            f = g * (1.04 - 0.14 * sy)
            q.append(sommet(p, haut + bas * H * sy + x * (sx - 0.5) * L, unit(face * 0.7 + HAUT * 0.5 + x * (sx - 0.5)), [min(1, f * t) for t in teinte], uv_case(case, sx, sy), feuilles_os(s, souple[sy])))
    p.tri(q[0], q[1], q[3], face)
    p.tri(q[0], q[3], q[2], face)


# ------------------------------------------------------------------------------------------------ conifères
def conifere(pl, e, rng):
    """Fût vivant, branches inégales qui plongent puis se relèvent, chacune garnie de rameaux d'aiguilles des deux côtés."""
    niv = pl.niveau
    H, R, z0, r0 = e["hauteur"], e["rayon"], e["couronne"], e["tronc"]
    col, ph = COLONNES[e["ecorce"]], rng.uniform(0, 6.28, 4)
    onde = lambda p, z, k: np.array([math.sin(p) * k, math.cos(p) * k, z])
    g = courbe([[0, 0, -0.5], [0, 0, 0.4], onde(ph[0], H * 0.35, 0.4), onde(ph[1], H * 0.7, 0.35), [0, 0, H * 0.985]], (12, 7, 3)[niv])
    pl.haut = np.array([0, 0, H * 0.10])
    evase = lambda pt, d: r0 * math.exp(-max(0, pt[2]) / r0) * (0.45 + 0.35 * max(0, math.sin(5 * math.atan2(d[1], d[0]) + ph[2])))
    S = pl.secteurs

    def poids(z):
        """Le fût plie de plus en plus vers la flèche : Base, puis les secteurs étagés."""
        f = max(0.0, (z / H - 0.06) / 0.94) * S
        i = min(S - 1, int(f))
        return melange("Base" if i == 0 else f"B{i}", f"B{i + 1}", lisse(0, 1, f - i))

    for s in range(1, S + 1):
        pl.pivots[s] = np.array([0, 0, H * (0.06 + 0.94 * (s - 1) / S)])
    tube(pl, g, [r0 * (1 - 0.96 * max(0, q[2]) / H) for q in g], (10, 7, 4)[niv], col, lambda i: poids(g[i][2]), rng, evase, 0.03)
    if niv < 2:
        for i in range(5):
            a = (math.pi / 2 - ph[2] + 2 * math.pi * i) / 5
            d = np.array([math.cos(a), math.sin(a), 0])
            L = r0 * rng.uniform(1.6, 2.6)
            tube(pl, [d * r0 * 0.9 + HAUT * r0 * 0.6, d * r0 * 1.7 + HAUT * r0 * 0.18, d * (r0 * 1.4 + L) - HAUT * 0.4], [r0 * 0.30, r0 * 0.20, 0.03], 5 - niv, col, lambda i: {"Base": 1.0}, rng, gris=0.92)
        for i in range(9):  # bois mort sous la couronne
            a, z, L = rng.random() * 6.28, rng.uniform(z0 * 0.45, z0 * 1.5), rng.uniform(0.9, 2.4)
            if niv:
                continue
            d = np.array([math.cos(a), math.sin(a), 0])
            tube(pl, [d * r0 * 0.6 + HAUT * z, d * (r0 + L * 0.5) + HAUT * (z - 0.1), d * (r0 + L) + HAUT * (z - 0.35)], [0.075, 0.05, 0.02], 3, col, lambda i, z=z: poids(z), rng, gris=0.8)
    dec, n = rng.random() * 6.28, e["etages"]
    for j in range(n):
        f = j / (n - 1)
        z = z0 + (H * 0.955 - z0) * (f ** 0.94)
        L0 = R * ((1 - f) ** 0.86 * 0.95 + 0.055)
        nb = max(4, round(e["branches"] * (1 - 0.42 * f)))
        dec += 0.9
        for i in range(nb):
            a = dec + 2 * math.pi * (i + rng.uniform(-0.28, 0.28)) / nb
            jet = rng.random(3)
            r2 = np.random.default_rng(int(jet[0] * 1e9))
            L = L0 * (0.66 + 0.46 * jet[1]) * (1 + 0.10 * math.sin(2 * a + ph[3]))
            if jet[2] < 0.07 and f < 0.8:  # branche perdue : trouée
                continue
            zz = z + r2.uniform(-0.5, 0.5) * (H - z0) / n
            d = np.array([math.cos(a), math.sin(a), 0])
            lat, ch = croix(HAUT, d), e["chute"] * (1.15 - 0.55 * f)
            arc = lambda k: d * L * k + HAUT * (zz + L * (0.12 * k - ch * k * k + ch * 0.62 * k ** 4))
            s = min(S, int(max(0, (zz / H - 0.06) / 0.94) * S) + 1)
            if niv == 0 or (niv == 1 and L > 3):
                tube(pl, [arc(0), arc(0.45), arc(0.85)], [0.05 + 0.016 * L, 0.035 + 0.009 * L, 0.02], 3, col, lambda i, s=s: {f"B{s}": 1.0}, rng, gris=0.78)
            m = max(1, round(L / (1.15, 2.6, 99)[niv]))
            for q in range(m):
                k = (q + 0.45) / m if m > 1 else 0.12
                av = unit(arc(min(1, k + 0.06)) - arc(max(0, k - 0.06)))
                for cote in (0,) if niv == 2 else (-1, 1) if q < m - 1 else (-1, 0, 1):
                    bout = cote == 0 and niv < 2
                    y = unit(av * (1.0 if cote == 0 else 0.55) + lat * cote * 0.92 - HAUT * r2.uniform(0.02, 0.34))
                    nf = unit(HAUT * 0.85 + d * 0.45 + r2.normal(0, 0.16, 3))
                    if niv == 2:
                        t = L * 1.05 + 0.6
                    else:
                        t = e["carte"] * (0.62 + 0.38 * min(1, L / (0.55 * R))) * r2.uniform(0.85, 1.2) if niv == 0 else 3.3 * r2.uniform(0.9, 1.15)
                        t = min(t, L * 0.95 + 0.6)
                    role, gr = role_de(pl, 0.10 + 0.52 * k + 0.16 * f + (0.20 if bout else 0) + (0.25 if niv == 2 else 0) + r2.uniform(-0.13, 0.13))
                    cas = CASES["sapin_jeune"] if bout and r2.random() < 0.7 else CASES["sapin_masse"] if niv else CASES["sapin"]
                    carte(pl, role, arc(k * 0.96 if niv < 2 else 0.05), y, nf, t * (0.95 if niv < 2 else 1.25), t, cas[int(r2.integers(len(cas)))], gr, nuance(r2, 0.6 if bout else 0),
                          arc(0.45) - HAUT * L * 0.4, unit(d + HAUT * 0.5), s, r2.uniform(0.3, 0.8), r2.uniform(-0.14, 0.14), r2.random() < 0.5)
    nf_ = (5, 4, 3)[niv]
    for i in range(nf_):  # flèche
        a = i * 2 * math.pi / nf_
        d = np.array([math.cos(a), math.sin(a), 0])
        y = unit(HAUT + d * 0.30)
        role, gr = role_de(pl, 0.85)
        t = e["carte"] * (0.8 + 0.12 * (i % 2)) * (1, 1, 1.4)[niv]
        carte(pl, role, np.array([0, 0, H * 0.965 - t * 0.45 - 0.25 * i]), y, d, t * 0.62, t, CASES["sapin_jeune"][0], gr, nuance(np.random.default_rng(i), 0.8), HAUT * H * 0.9, d, S, 0.3, 0.1, False)


# ------------------------------------------------------------------------------------------------ arbustes
def arbuste(pl, e, rng):
    """Cépée : cannes qui partent d'une souche, s'écartent et se courbent ; rameaux et cartes de la terre au sommet."""
    niv, H, R, col, n = pl.niveau, e["hauteur"], e["rayon"], COLONNES[e["ecorce"]], e["cannes"]
    for s in range(1, pl.secteurs + 1):
        a = 2 * math.pi * (s - 0.5) / pl.secteurs
        pl.pivots[s] = np.array([math.cos(a), math.sin(a), 0]) * R * 0.10
    dec, feuilles = rng.random() * 6.28, []
    for i in range(n):
        a, q = dec + i * GOLD, math.sqrt((i + 0.4) / n)
        d = np.array([math.cos(a), math.sin(a), 0])
        s = int(((a % 6.2832) / 6.2832) * pl.secteurs) % pl.secteurs + 1
        h = H * (1.0 - 0.42 * q * q) * rng.uniform(0.80, 1.08)
        ec = R * q * rng.uniform(0.75, 1.1)
        tors = croix(HAUT, d) * rng.uniform(-0.5, 0.5)
        r = e["tronc"] * rng.uniform(0.7, 1.15)
        g = courbe([d * R * 0.09 * (1 + q) - HAUT * 0.3, d * ec * 0.30 + HAUT * h * 0.36 + tors * 0.5, d * ec * 0.68 + HAUT * h * 0.76 + tors, d * ec + HAUT * h * (1 - e["arque"] * q)], (6, 4, 2)[niv])
        tube(pl, g, [r * (1 - 0.86 * k / (len(g) - 1)) for k in range(len(g))], (6, 4, 3)[niv], col, lambda k, s=s, m=len(g): melange("Base", f"B{s}", lisse(0, 0.7, k / (m - 1))), rng, gris=0.95)
        m = e["secondes"]
        for j in range(m + 1):
            t = e["nu"] + (0.98 - e["nu"]) * (j + rng.uniform(0, 0.6)) / (m + 0.6)
            pt, b = interpole(g, t), j * GOLD + i
            d2 = unit(np.array([math.cos(b), math.sin(b), rng.uniform(0.05, 0.75)]) + d * 0.7)
            fin = pt + d2 * R * rng.uniform(0.20, 0.38) * (1.15 - 0.45 * t)
            if niv == 0:
                tube(pl, [pt, fin], [r * 0.36, 0.02], 3, col, lambda k, s=s: {f"B{s}": 1.0}, rng, gris=0.88)
            for c in range(e["rameaux"]):
                k, bb = 0.25 + 0.75 * (c + rng.uniform(0.2, 0.8)) / e["rameaux"], c * GOLD + j
                feuilles.append((pt + (fin - pt) * k, unit(d2 + np.array([math.cos(bb), math.sin(bb), 0.35]) * 0.75), k, s, pt + (fin - pt) * 0.6, 1.0, t))
    poser_feuilles(pl, e, feuilles, rng, 0.0, H, R)


ESPECES = {
    "erable": dict(genre="feuillu", hauteur=25.5, couronne=8.2, rayon=10.2, profil=[0.80, 1.0, 0.98, 0.78, 0.40], tronc=0.78, ecorce="fissuree", fourche=7.0, ecart=4.0,
                   branches=22, secondes=4, rameaux=5, montee=0.55, retombe=0.10, trous=4, racines=6, penche=0.9, carte=2.7, couches=3,
                   vraies=90, feuille=0.50, contour="erable", cases=dict(mur=CASES["erable"], jeune=CASES["erable_jeune"], masse=CASES["erable_masse"])),
    "saule": dict(genre="feuillu", hauteur=20.5, couronne=8.6, rayon=9.4, profil=[0.95, 1.0, 0.86, 0.50], tronc=1.15, ecorce="crevassee", fourche=5.2, ecart=4.4,
                  branches=15, secondes=4, rameaux=3, montee=0.75, retombe=0.26, trous=3, racines=7, penche=1.8, carte=2.4, couches=2, tombe=0.6, lanieres=0.95, longueur=13.0,
                  part=(1, 1, 1.5), cases=dict(mur=CASES["saule_jeune"], jeune=CASES["saule_jeune"], masse=CASES["saule_jeune"])),
    "sapin": dict(genre="conifere", hauteur=33, couronne=3.4, rayon=7.6, etages=17, branches=9, tronc=0.72, ecorce="ecailles", chute=0.42, carte=2.5),
    "chene": dict(genre="feuillu", hauteur=25, couronne=7.6, rayon=13.2, profil=[0.88, 1.0, 0.92, 0.72, 0.42], tronc=1.22, ecorce="fissuree", fourche=5.4, ecart=6.0,
                  branches=24, secondes=5, rameaux=4, montee=0.38, retombe=0.08, trous=5, racines=7, penche=1.0, carte=2.9, couches=3,
                  vraies=90, feuille=0.50, contour="ovale", cases=dict(mur=CASES["chene"], jeune=CASES["chene"], masse=CASES["chene_masse"])),
    "chataignier": dict(genre="feuillu", hauteur=27, couronne=7.4, rayon=11.6, profil=[0.95, 1.0, 0.92, 0.72, 0.42], tronc=1.12, ecorce="crevassee", fourche=8.0, ecart=4.6,
                        branches=23, secondes=4, rameaux=4, montee=0.45, retombe=0.12, trous=4, racines=7, penche=0.8, carte=3.0, couches=3,
                        vraies=60, feuille=0.60, contour="lame", cases=dict(mur=CASES["chataignier"], jeune=CASES["chataignier"], masse=CASES["chataignier_masse"])),
    "orme": dict(genre="feuillu", hauteur=28, couronne=10.0, rayon=11.2, profil=[0.45, 0.78, 1.0, 0.96, 0.62], tronc=0.82, ecorce="fissuree", fourche=8.0, ecart=5.6,
                 branches=22, secondes=4, rameaux=4, montee=0.80, retombe=0.22, trous=4, racines=6, penche=1.0, carte=2.7, couches=3, cases=dict(mur=CASES["orme"], jeune=CASES["orme"], masse=CASES["ovale_masse"])),
    "hetre": dict(genre="feuillu", hauteur=31, couronne=8.4, rayon=9.6, profil=[0.80, 1.0, 1.0, 0.86, 0.52], tronc=0.92, ecorce="lisse", fourche=9.0, ecart=3.2,
                  branches=26, secondes=4, rameaux=4, montee=0.55, retombe=0.10, trous=3, racines=7, penche=0.6, carte=2.7, couches=3, cases=dict(mur=CASES["ovale"], jeune=CASES["ovale"], masse=CASES["ovale_masse"])),
    "frene": dict(genre="feuillu", hauteur=31, couronne=10.0, rayon=8.8, profil=[0.70, 0.95, 1.0, 0.90, 0.55], tronc=0.72, ecorce="fissuree", fourche=8.5, ecart=3.6,
                  branches=22, secondes=4, rameaux=4, montee=0.90, retombe=0.10, trous=5, racines=5, penche=0.8, carte=2.8, couches=3, cases=dict(mur=CASES["frene"], jeune=CASES["frene"], masse=CASES["frene_masse"])),
    "bouleau": dict(genre="feuillu", hauteur=27.5, couronne=8.6, rayon=6.0, profil=[0.85, 1.0, 0.95, 0.76, 0.45], tronc=0.44, ecorce="lisse", bois="Tronc_clair", fourche=9.0, ecart=1.8,
                    branches=26, secondes=3, rameaux=4, montee=0.85, retombe=0.34, trous=4, racines=5, penche=0.9, carte=2.4, couches=3, tombe=0.55, cases=dict(mur=CASES["bouleau"], jeune=CASES["bouleau"], masse=CASES["bouleau_masse"])),
    "noyer": dict(genre="feuillu", hauteur=22, couronne=6.6, rayon=11.2, profil=[0.90, 1.0, 0.92, 0.70, 0.42], tronc=0.92, ecorce="crevassee", fourche=4.8, ecart=5.0,
                  branches=20, secondes=4, rameaux=4, montee=0.45, retombe=0.10, trous=5, racines=6, penche=1.0, carte=3.0, couches=3, cases=dict(mur=CASES["noyer"], jeune=CASES["noyer"], masse=CASES["noyer_masse"])),
    "peuplier": dict(genre="feuillu", hauteur=36, couronne=4.6, rayon=4.0, profil=[0.70, 0.95, 1.0, 0.85, 0.45], tronc=0.66, ecorce="fissuree", fourche=6.0, ecart=0.9,
                     branches=34, secondes=3, rameaux=3, montee=2.2, retombe=-0.05, trous=2, racines=5, penche=0.4, carte=2.4, couches=3, cases=dict(mur=CASES["peuplier"], jeune=CASES["peuplier"], masse=CASES["peuplier_masse"])),
    "cerisier": dict(genre="feuillu", hauteur=9.5, couronne=2.7, rayon=5.0, profil=[0.85, 1.0, 0.90, 0.60], tronc=0.30, ecorce="lisse", fourche=2.0, ecart=1.9,
                     branches=13, secondes=4, rameaux=3, montee=0.55, retombe=0.10, trous=3, racines=4, penche=0.5, carte=1.9, couches=3, fleurs=0.30, cases=dict(mur=CASES["ovale"], jeune=CASES["ovale"], masse=CASES["ovale_masse"], fleur=CASES["cerisier_fleur"])),
    "pommier": dict(genre="feuillu", hauteur=8.6, couronne=2.5, rayon=4.6, profil=[0.92, 1.0, 0.90, 0.60], tronc=0.32, ecorce="fissuree", fourche=1.8, ecart=1.8,
                    branches=12, secondes=4, rameaux=3, montee=0.45, retombe=0.14, trous=3, racines=4, penche=0.7, carte=1.9, couches=3, cases=dict(mur=CASES["ovale"], jeune=CASES["ovale"], masse=CASES["ovale_masse"])),
    "noisetier": dict(genre="arbuste", hauteur=8.2, rayon=4.6, tronc=0.16, ecorce="lisse", cannes=11, secondes=4, rameaux=2, arque=0.20, nu=0.22, carte=1.9, couches=4, jeunes=0.5,
                      vraies=60, feuille=0.36, contour="ovale", cases=dict(mur=CASES["noisetier"], jeune=CASES["noisetier"], masse=CASES["arbuste_masse"])),
    "aubepine": dict(genre="arbuste", hauteur=6.2, rayon=4.0, tronc=0.20, ecorce="fissuree", cannes=9, secondes=6, rameaux=2, arque=0.34, nu=0.10, carte=1.7, couches=3, jeunes=0.35, fleurs=0.34,
                     cases=dict(mur=CASES["aubepine"], jeune=CASES["aubepine"], masse=CASES["aubepine"], fleur=CASES["aubepine_fleur"])),
}
SECTEURS = {"feuillu": 3, "conifere": 3, "arbuste": 2}
GENRES = {"feuillu": feuillu, "conifere": conifere, "arbuste": arbuste}


def jeune(e):
    """Arbre d'une dizaine à une quinzaine d'années : plus petit, tronc mince, houppier compact ; les feuilles gardent leur taille."""
    k = 0.58
    return dict({c: e[c] * k for c in ("hauteur", "couronne", "rayon", "fourche", "ecart", "penche")}, tronc=e["tronc"] * 0.42, branches=round(e["branches"] * 0.62),
                rameaux=3, racines=4, trous=2, carte=e["carte"] * 0.80, vraies=0, longueur=e.get("longueur", 0) * 0.5)


def plante(nom, espece, graine, niveau=0, **change):
    e = dict(ESPECES[espece])
    if change.pop("age", None) == "jeune":
        e.update(jeune(e))
    e.update(change)
    pl = Plante(nom, niveau, SECTEURS[e["genre"]])
    pl.bois = e.get("bois", "Tronc")
    GENRES[e["genre"]](pl, e, np.random.default_rng(graine))
    return pl


# ------------------------------------------------------------------------------------------------ GLB à os
def ecrire_glb(chemin, plantes, avec_os=True):
    buf, views, accs, meshes, nodes, roots, skins = bytearray(), [], [], [], [], [], []

    def vue(data, target=None):
        while len(buf) % 4:
            buf.append(0)
        views.append(dict(buffer=0, byteOffset=len(buf), byteLength=len(data), **({"target": target} if target else {})))
        buf.extend(data)
        return len(views) - 1

    def acc(arr, ct, typ, target=None, **kw):
        accs.append(dict(bufferView=vue(arr.tobytes(), target), componentType=ct, count=len(arr), type=typ, **kw))
        return len(accs) - 1

    conv = lambda v: [float(v[0]), float(v[2]), float(-v[1])]
    for pl in plantes:
        noms = ["Racine", "Base", "Haut"] + [f"{t}{s}" for s in range(1, pl.secteurs + 1) for t in "BF"]
        a_os, kids = avec_os and pl.niveau < 2, []
        if a_os:
            pos = {"Racine": np.zeros(3), "Base": np.zeros(3), "Haut": pl.haut}
            for s in range(1, pl.secteurs + 1):
                pos[f"B{s}"] = pl.pivots[s]
                P = [q for r, p in pl.pieces.items() if not r.startswith("Tronc") for q, w in zip(p.P, p.W) if f"F{s}" in w]
                pos[f"F{s}"] = np.mean(P, 0) if P else pos[f"B{s}"]
            etage = pl.nom.startswith("sapin")  # conifère : les secteurs s'empilent, chacun porte le suivant
            parent = {"Base": "Racine", "Haut": "Base"}
            for s in range(1, pl.secteurs + 1):
                parent[f"B{s}"] = f"B{s - 1}" if etage and s > 1 else "Haut"
                parent[f"F{s}"] = f"B{s}"
            d0 = len(nodes)
            for n in noms:
                nodes.append({"name": n, "translation": conv(pos[n] - (pos[parent[n]] if n in parent else 0))})
            for n in noms:
                if n in parent:
                    nodes[d0 + noms.index(parent[n])].setdefault("children", []).append(d0 + noms.index(n))
            ibm = np.tile(np.eye(4, dtype=np.float32), (len(noms), 1, 1))
            for i, n in enumerate(noms):
                ibm[i, 3, :3] = -np.array(conv(pos[n]), np.float32)
            skins.append({"joints": list(range(d0, d0 + len(noms))), "skeleton": d0, "inverseBindMatrices": acc(ibm.reshape(-1, 16), 5126, "MAT4")})
            kids.append(d0)
        for role, p in pl.pieces.items():
            if not p.I:
                continue
            P = np.array([conv(v) for v in p.P], np.float32)
            N = np.array([conv(unit(v)) for v in p.N], np.float32)
            C = np.full((len(P), 4), 65535, np.uint16)
            C[:, :3] = np.round(np.clip(np.array(p.RGB), 0, 1) * 65535).astype(np.uint16)
            at = {"POSITION": acc(P, 5126, "VEC3", 34962, min=P.min(0).tolist(), max=P.max(0).tolist()), "NORMAL": acc(N, 5126, "VEC3", 34962),
                  "COLOR_0": acc(C, 5123, "VEC4", 34962, normalized=True), "TEXCOORD_0": acc(np.array(p.UV, np.float32), 5126, "VEC2", 34962)}
            if a_os:
                J, W = np.zeros((len(P), 4), np.uint8), np.zeros((len(P), 4), np.float32)
                for i, w in enumerate(p.W):
                    for j, (n, v) in enumerate(w.items()):
                        J[i, j], W[i, j] = noms.index(n), v
                at["JOINTS_0"], at["WEIGHTS_0"] = acc(J, 5121, "VEC4", 34962), acc(W / W.sum(1, keepdims=True), 5126, "VEC4", 34962)
            ind = acc(np.array(p.I, np.uint32).reshape(-1), 5125, "SCALAR", 34963)
            meshes.append({"name": f"{pl.nom}__{role}", "primitives": [{"attributes": at, "indices": ind, "material": 0 if role.startswith("Tronc") else 1}]})
            nodes.append({"name": f"{pl.nom}__{role}", "mesh": len(meshes) - 1, **({"skin": len(skins) - 1} if a_os else {})})
            kids.append(len(nodes) - 1)
        nodes.append({"name": pl.nom, "children": kids})
        roots.append(len(nodes) - 1)
    pbr = {"metallicFactor": 0, "roughnessFactor": 0.95, "baseColorFactor": [1, 1, 1, 1]}
    doc = {"asset": {"version": "2.0", "generator": "RobloxForge vegetation"}, "scene": 0, "scenes": [{"nodes": roots}], "nodes": nodes, "meshes": meshes,
           "materials": [{"name": "Ecorce", "doubleSided": True, "pbrMetallicRoughness": pbr}, {"name": "Feuilles", "doubleSided": True, "pbrMetallicRoughness": pbr}]}
    if skins:
        doc["skins"] = skins
    while len(buf) % 4:
        buf.append(0)
    doc.update(accessors=accs, bufferViews=views, buffers=[{"byteLength": len(buf)}])
    js = json.dumps(doc, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    with open(chemin, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(buf)))
        f.write(struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(buf), 0x004E4942) + bytes(buf))


if __name__ == "__main__":  # python plantes_gen.py <sortie.glb> <espece:graine:niveau> ...
    A = []
    for d_ in sys.argv[2:]:
        e_, s_, n_ = d_.split(":")
        A.append(plante(f"{e_}_{int(s_):02d}" + ("", "_moyen", "_loin")[int(n_)], e_, int(s_), int(n_)))
        print(d_, A[-1].tris(), sum(A[-1].tris().values()))
    ecrire_glb(sys.argv[1], A)
