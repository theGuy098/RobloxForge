"""Arbres des villes : géants de Hautepine, Vieux Chêne, aulne noyé de Croquevase. Atlas existants (rameaux_b, _c, _e).

    python3 villes_gen.py glb [nom ...]  -> art/export/carte/arbres_villes/ : <nom>.glb (proche, os), _LOD1, _LOD2, manifeste

Repère : Z en haut, studs, sol (ou eau) à z = 0, façade vers -Y. Emprises des plans docs/plans_villes/*/plan.json.
"""
import json
import math
import os
import sys

import numpy as np

import conifere_gen as c
import plantes_gen as g
import regions_gen as rg
from plantes_gen import COLONNES, HAUT, lisse, melange, sommet, croix, unit
from arbres_gen import courbe
from regions_gen import v3, dirz, le, bois, fuseau, racines, teinter

DOSSIER = os.path.join(c.OUT, "..", "carte", "arbres_villes")
S = 3
SUFFIXES = ("", "_LOD1", "_LOD2")
BLANC = (0.9975, 0.9975)  # carré blanc opaque au coin de chaque atlas : volumes pleins
ROLES = rg.ROLES


# ================================================================================================ couronnes pleines
T_ = (1 + 5 ** 0.5) / 2
ICO = [unit(v3(*p)) for p in ((-1, T_, 0), (1, T_, 0), (-1, -T_, 0), (1, -T_, 0), (0, -1, T_), (0, 1, T_), (0, -1, -T_), (0, 1, -T_), (T_, 0, -1), (T_, 0, 1), (-T_, 0, -1), (-T_, 0, 1))]
FACES = ((0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8),
         (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1))


def coeur(pl, role, centre, rx, rz, s, r, ton=0.72):
    """Masse intérieure opaque et cabossée (20 faces) : rien ne passe au travers de la couronne, même de loin."""
    p = pl.piece(role)
    I = []
    for d in ICO:
        k = r.uniform(0.75, 1.15)
        I.append(sommet(p, centre + d * v3(rx, rx, rz) * k, unit(d + HAUT * 0.5), [ton * (0.8 + 0.2 * max(0, d[2]))] * 3, BLANC, rg.os_(s)))
    for a, b, d in FACES:
        p.tri(I[a], I[b], I[d], ICO[a] + ICO[b] + ICO[d])


def masse(pl, niv, centre, rx, rz, s, r, part, e, clair=0.0):
    """Un étage de houppier : cœur plein puis rameaux (proche) ou grandes cartes déchiquetées tournées vers dehors."""
    cas, cas_m = e["cas"]
    val = 0.5 + clair + r.uniform(-0.15, 0.15)
    role = ROLES[0 if val < 0.42 else 1 if val < 0.68 else 2]
    k = e.get("coeur", 1.0)
    coeur(pl, ROLES[0 if val < 0.55 else 1], centre - HAUT * rz * 0.1, rx * (0.32, 0.50, 0.66)[niv] * k, rz * (0.36, 0.56, 0.70)[niv] * k, s, r, (0.62, 0.74, 0.86)[niv])
    if niv == 0:
        n = max(14, int(rx * rx * e["densite"] * part))
        rg.houppe(pl, 0, centre, rx * 1.05, rz, s, r, n, e["carte"], (cas, cas, cas_m), plat=0.45, clair=clair, jitter=1.0)
        return
    n = max(2 if niv == 2 else 6, int((14 if niv == 1 else 6) * part))
    for i in range(n):
        dessus = i % 3 == 2
        d = dirz(i * g.GOLD + r.uniform(-0.3, 0.3))
        t = rx * ((0.95, 0.85)[niv - 1]) * r.uniform(0.85, 1.15) * (1.15 if niv == 2 else 1.0)
        if dessus:
            d = unit(d * 0.35 + HAUT)
            y = unit(croix(d, dirz(r.uniform(0, 6.28))))
        else:
            y = unit(HAUT * 0.7 + croix(HAUT, d) * r.uniform(-0.8, 0.8))
        pos = centre + d * v3(rx, rx, rz) * r.uniform(0.6, 0.85)
        h = min(t, rz * 2.3)
        _, gr = c.role_de(niv, val + (0.3 if dessus else 0))
        rg.cartepl(pl, role, pos - y * h * 0.5, y, unit(d + r.normal(0, 0.2, 3)), t * 1.15, h, cas_m, min(1.0, gr * 1.02), g.nuance(r, 0.2), d, s, r.random() < 0.5)


def pivots(pl, z, p=None):
    pl.haut = v3(0, 0, z * 0.6) if p is None else p
    for s in range(1, S + 1):
        pl.pivots[s] = v3(0, 0, z)


def mousse_pied(pl, d0, haut):
    teinter(pl, d0, lambda q, n: (lambda k: (1 - 0.34 * k, 1.0, 1 - 0.46 * k))(lisse(0.2, 0.8, math.sin(q[0] * 0.7) * math.sin(q[1] * 0.9 + q[2] * 0.25) + 0.7 - max(0, q[2]) / haut)))


def couronne_loin(pl, masses, k, e, graine):
    """Au loin : les étages voisins fondus en k grosses masses rondes (k-moyennes), bordées de cartes déchiquetées."""
    P = np.array([m[0] for m in masses])
    C = [P[int(np.argmax(P[:, 2]))]]
    while len(C) < k:  # départs les plus écartés
        C.append(P[int(np.argmax(np.min([np.linalg.norm(P - q, axis=1) for q in C], 0)))])
    for _ in range(8):
        qui = np.argmin([np.linalg.norm(P - q, axis=1) for q in C], 0)
        C = [P[qui == i].mean(0) if (qui == i).any() else C[i] for i in range(k)]
    for i in range(k):
        L = [m for m, q in zip(masses, qui) if q == i]
        if not L:
            continue
        r = np.random.default_rng(graine + i)
        rx = max(float(np.linalg.norm((m[0] - C[i])[:2])) + m[1] * 0.72 for m in L)
        rz = max(rx * 0.55, max(abs(float(m[0][2] - C[i][2])) + m[1] * 0.45 for m in L))
        s = L[0][2]
        coeur(pl, "Feuilles_milieu" if i % 2 else "Feuilles_ombre", C[i], rx * 0.74, rz * 0.74, s, r, 0.66)
        dec = r.uniform(0, 6.28)
        for j in range(7):
            if j < 5:
                d = dirz(dec + j * 1.2566)
                y = unit(HAUT * 0.8 + croix(HAUT, d) * r.uniform(-0.8, 0.8))
                pos = C[i] + d * rx * 0.68 + HAUT * r.uniform(-0.25, 0.25) * rz
                h = rz * 1.6
            else:
                d = unit(HAUT + dirz(dec + j * 2.4) * 0.3)
                y = unit(croix(d, dirz(dec + j * 1.6)))
                pos = C[i] + HAUT * rz * (0.72 if j == 5 else -0.62)
                h = rx * 1.45
            rg.cartepl(pl, ROLES[j % 2], pos - y * h * 0.5, y, d, rx * 1.3, h, e["cas"][1], 0.80, g.nuance(r, 0.2), d, s, j % 2 == 0)


# ================================================================================================ chêne de futaie et hêtre
def futaie(pl, e, niv, part):
    """Chêne de futaie : fût nu de 10 de large jusqu'à 45 studs, couronne plate."""
    H, r0 = e["hauteur"], e["tronc"]
    rng = np.random.default_rng(e["graine"])
    col = COLONNES["fissuree"]
    axe = courbe([[0, 0, -1], [0, 0, 1], [0.2, 0, 14], [-0.5, 0.3, 30], [0.2, -0.2, 46], [0.6, 0, H * 0.66], [0, 0, H * 0.78]], (20, 7, 3)[niv])
    zs = [q[2] for q in axe]
    ray = [r0 * (1 + 0.55 * math.exp(-max(0, z) / 3.0) - 0.20 * lisse(0, 45, z) - 0.45 * lisse(45, H * 0.8, z)) for z in zs]
    d0 = len(pl.piece("Tronc").P)
    rg.fut(pl, axe, ray, (18, 8, 5)[niv], col, lambda i: melange("Base", "Haut", lisse(0.4, 0.8, zs[i] / H)),
           lambda i, a: (1 + 0.55 * math.exp(-max(0, zs[i]) / 4.5) * max(0, math.cos(6 * a)) ** 6 + 0.05 * math.sin(5 * a + zs[i] * 0.12) + 0.03 * math.sin(11 * a), 0.82 + 0.18 * max(0, math.sin(5 * a + zs[i] * 0.12 + 1))), 2)
    mousse_pied(pl, d0, 18)
    racines(pl, niv, r0 * 1.15, col, rng, 8 if niv == 0 else 5, 1.0, 0.30)
    pivots(pl, 52)
    masses = []
    M = 7
    for i in range(M):
        r = np.random.default_rng(e["graine"] * 100 + i)
        a = i * 2 * math.pi / M + r.uniform(-0.25, 0.25)
        d, s = dirz(a), i % S + 1
        z0 = r.uniform(46, 60) if i % 2 else r.uniform(56, 68)
        p0 = v3(0, 0, z0) + d * r0 * 0.3
        ec = r.uniform(13, 18)
        bout = d * ec + HAUT * r.uniform(H * 0.83, H * 0.90)
        pts = [p0, p0 + d * ec * 0.34 + HAUT * (bout[2] - z0) * 0.45, p0 + d * ec * 0.72 + HAUT * (bout[2] - z0) * 0.72 + croix(HAUT, d) * r.uniform(-3, 3), bout]
        ax = courbe(pts, 4)
        if niv < 2 or i < 4:
            ax = bois(pl, pts, r.uniform(1.7, 2.2), 0.25, col, s, r, niv, (6, 4, 3), (7, 3, 1))
        masses.append((bout + HAUT * 1.5, r.uniform(7.0, 8.6), s, -0.02))
        q = le(ax, 0.6)
        fin = q + unit(d * 0.4 + croix(HAUT, d) * (1 if i % 2 else -1) + HAUT * 0.5) * r.uniform(8, 11)
        if niv == 0 or (niv == 1 and i % 2):
            bois(pl, [q, (q + fin) / 2 + HAUT * 1.5, fin], 0.8, 0.12, col, s, r, niv, (6, 4, 3), (6, 3, 2))
        if True:
            masses.append((fin + HAUT * 1.0, r.uniform(5.4, 6.8), s, -0.06))
    for i in range(4):
        r = np.random.default_rng(e["graine"] * 200 + i)
        d = dirz(i * 1.57 + 0.6)
        q = d * r.uniform(5, 8) + HAUT * r.uniform(H * 0.93, H * 0.95)
        if niv < 2:
            bois(pl, [axe[-1] - HAUT * 4, (axe[-1] + q) / 2 + d * 2, q], 1.2, 0.2, col, i % S + 1, r, niv, (6, 3, 3), (6, 2, 1))
        if True:
            masses.append((q + HAUT * 0.8, r.uniform(6.6, 8.0), i % S + 1, 0.2))
    if niv == 2:
        couronne_loin(pl, masses, e.get("loin", 5), e, e["graine"])
        masses = []
    for i, (q, rx, s, clair) in enumerate(masses):
        masse(pl, niv, q, rx * (1.0, 1.02, 1.12)[niv], rx * 0.40, s, np.random.default_rng(e["graine"] * 1000 + i), part, e, clair)


def hetre(pl, e, niv, part):
    """Hêtre tordu à deux troncs, écorce grise, couronne claire et aérée."""
    H = e["hauteur"]
    rng = np.random.default_rng(e["graine"])
    col = COLONNES["lisse"]
    pivots(pl, H * 0.45)
    pied = courbe([[0, 0, -1], [0, 0, 1], [0, 0, 5.5]], (6, 3, 2)[niv])
    d0 = len(pl.piece("Tronc").P)
    rg.fut(pl, pied, [4.6, 4.0, 3.9, 3.5, 3.2, 3.0, 2.8][: len(pied) - 1] + [2.7] if niv == 0 else [4.4] + [3.2] * (len(pied) - 1), (22, 8, 5)[niv], col, lambda i: {"Base": 1.0},
           lambda i, a: (1 + 0.45 * math.exp(-i * 0.8) * max(0, math.cos(5 * a)) ** 4, 0.9), 2)
    racines(pl, niv, 3.8, col, rng, 7 if niv == 0 else 5, 1.0, 0.32)
    masses = []
    for t, (sg, haut, ph) in enumerate(((-1, H * 0.90, 0.0), (1, H * 0.80, 2.2))):
        pts = [v3(sg * 0.8, 0, 3), v3(sg * 3.6, 1.2 * sg, H * 0.18), v3(sg * 2.4, -1.6 * sg, H * 0.34), v3(sg * 6.0, 0.4, H * 0.50), v3(sg * 4.6, 2.0 * sg, H * 0.66), v3(sg * 6.5, 0, haut)]
        axe = courbe(pts, (18, 6, 3)[niv])
        rg.fut(pl, axe, [2.55 * (1 - 0.72 * max(0, q[2] - 3) / haut) for q in axe], (16, 6, 4)[niv], col, lambda i, ax=axe: melange("Base", "Haut", lisse(0.2, 0.9, ax[i][2] / H)),
               lambda i, a: (1 + 0.14 * math.sin(3 * a + i * 0.55) + 0.05 * math.sin(7 * a), 0.85 + 0.15 * max(0, math.sin(3 * a + i * 0.55))), 2)
        for i in range(5):
            r = np.random.default_rng(e["graine"] * 100 + i + 10 * t)
            q = le(axe, 0.46 + 0.12 * i + r.uniform(-0.03, 0.03))
            a = ph + i * g.GOLD + (math.pi if sg < 0 else 0) * 0.5
            d = unit(dirz(a) * 0.8 + v3(sg * 0.7, 0, 0))
            s = (i + t) % S + 1
            ec = r.uniform(7, 11) * (1 - 0.08 * i)
            fin = q + d * ec + HAUT * r.uniform(7, 12)
            fin[2] = min(fin[2], H - 4)
            pts = [q - d * 0.6, q + d * ec * 0.45 + HAUT * r.uniform(1, 3), fin - d * ec * 0.15 + HAUT * r.uniform(-2, 0), fin]
            ax = courbe(pts, 4)
            if niv < 2 or i % 2 == 0:
                ax = bois(pl, pts, 1.05 - 0.1 * i, 0.12, col, s, r, niv, (7, 3, 3), (9, 3, 1))
            if niv == 0:
                for j in range(2):
                    p0 = le(ax, 0.45 + 0.25 * j)
                    bois(pl, [p0, p0 + unit(croix(HAUT, d) * (1 if j else -1) + HAUT) * r.uniform(4, 6)], 0.35, 0.05, col, s, r, niv, (4, 3, 3), (4, 2, 1))
            masses.append((fin + HAUT * 0.8, r.uniform(4.6, 6.0), s, 0.12))
        masses.append((axe[-1] + HAUT * 2.0, 6.4, t + 1, 0.25))
    mousse_pied(pl, d0, 14)
    if niv == 2:
        couronne_loin(pl, masses, e.get("loin", 5), e, e["graine"])
        masses = []
    for i, (q, rx, s, clair) in enumerate(masses):
        masse(pl, niv, q, rx * (1.0, 1.05, 1.2)[niv], rx * 0.55, s, np.random.default_rng(e["graine"] * 1000 + i), part, e, clair)


# ================================================================================================ sapin géant
def etage(pl, z, rx, haut, n, s, r, ton):
    """Cône plein et cabossé (fermé dessous) : la masse du sapin, qui tient la silhouette de loin."""
    p = pl.piece("Feuilles_ombre")
    bas = []
    for k in range(n):
        a = 2 * math.pi * k / n + r.uniform(-0.2, 0.2)
        q = dirz(a) * rx * (r.uniform(0.95, 1.15) if k % 2 else r.uniform(0.65, 0.82)) + HAUT * (z - (1.6 if k % 2 else 0.0))
        bas.append(sommet(p, q, unit(dirz(a) + HAUT * 0.6), [ton * 0.8] * 3, BLANC, rg.os_(s)))
    top = sommet(p, v3(0, 0, z + haut), HAUT, [ton] * 3, BLANC, rg.os_(s))
    fond = sommet(p, v3(0, 0, z + haut * 0.15), -HAUT, [ton * 0.5] * 3, BLANC, rg.os_(s))
    for k in range(n):
        a, b = bas[k], bas[(k + 1) % n]
        dehors = unit((p.P[a] + p.P[b]) / 2 * v3(1, 1, 0))
        p.tri(a, b, top, dehors + HAUT * 0.5)
        p.tri(a, b, fond, -HAUT)


def sapin(pl, e, niv, part):
    H, R, r0 = e["hauteur"], e["rayon"], e["tronc"]
    rng = np.random.default_rng(e["graine"])
    col = COLONNES["fissuree"]
    z0 = 26.0
    axe = courbe([[0, 0, -1], [0, 0, 1], [0.3, 0.1, H * 0.25], [-0.2, 0.2, H * 0.55], [0, 0, H * 0.82], [0, 0, H - 3]], (26, 10, 4)[niv])
    zs = [q[2] for q in axe]
    ray = [r0 * max(0.07, 1 + 0.5 * math.exp(-max(0, z) / 3.5) - 0.93 * max(0, z) / H) for z in zs]
    d0 = len(pl.piece("Tronc").P)
    rg.fut(pl, axe, ray, (22, 9, 5)[niv], col, lambda i: melange("Base", "Haut", lisse(0.3, 0.9, zs[i] / H)),
           lambda i, a: (1 + 0.45 * math.exp(-max(0, zs[i]) / 4) * max(0, math.cos(6 * a)) ** 5 + 0.06 * math.sin(9 * a + zs[i] * 0.1), 0.78 + 0.22 * max(0, math.sin(9 * a + zs[i] * 0.1))), 2)
    mousse_pied(pl, d0, 14)
    racines(pl, niv, r0 * 1.15, col, rng, 8, 0.95, 0.30)
    pivots(pl, H * 0.4)
    profil = lambda z: R * (1 - max(0, z - z0) / (H - z0)) ** 0.82 * (0.72 + 0.28 * lisse(z0 - 2, z0 + 12, z)) + 0.8
    secteur = lambda z: 1 + min(S - 1, int(S * max(0, z - z0) / (H - z0)))
    # cœur plein, de plus en plus large quand la caméra s'éloigne
    nt = (9, 8, 6)[niv]
    for i in range(nt):
        z = z0 + 3 + (H - z0 - 12) * i / nt
        etage(pl, z, profil(z) * (0.34, 0.52, 0.72)[niv], (H - z0) / nt * 1.6, (8, 8, 8)[niv], secteur(z), rng, (0.55, 0.70, 0.85)[niv])
    etage(pl, H - 11, profil(H - 11) * 0.8, 11, 6, S, rng, 0.9)
    # branches tombantes
    z, i = z0, 0
    plan = []
    while z < H - 6:
        plan.append((z, i * g.GOLD + rng.uniform(-0.3, 0.3), rng.uniform(0.82, 1.1), int(rng.integers(1e9))))
        z += (H - 6 - z0) / (215, 100, 30)[niv] * rng.uniform(0.8, 1.2)
        i += 1
    for n, (z, a, k_, graine) in enumerate(plan):
        r = np.random.default_rng(graine)
        if r.random() > min(1, part + 0.1):
            continue
        d, lat, s = dirz(a), dirz(a + 1.5708), secteur(z)
        L = profil(z) * k_
        chute = 0.62 - 0.45 * (z - z0) / (H - z0)

        def arc(k, z=z, d=d, L=L, chute=chute):
            return v3(0, 0, z) + d * L * k + HAUT * L * (0.16 * k - chute * k * k + chute * 0.45 * k ** 4)

        froid = g.nuance(r, 0.1)
        role, gr = c.role_de(niv, 0.25 + 0.5 * (z - z0) / (H - z0) + r.uniform(-0.2, 0.35))
        dehors = unit(d + HAUT * 0.4)
        if niv == 0:
            bois(pl, [arc(0), arc(0.5), arc(0.95)], 0.10 + 0.028 * L, 0.03, col, s, r, 0, (3, 3, 3), (3, 2, 1), 0.7)
            for cote in (-1, 1):
                y = unit(arc(0.95) - arc(0.1) + lat * cote * L * 0.34)
                c.plumet(pl, role, arc(0.08), y, unit(HAUT + lat * cote * 0.35), L * 0.55, L * 0.92, int(r.integers(2)), gr, froid, dehors, s, 0.07, cote > 0)
            h = 1.6 + 0.22 * L
            c.rideau(pl, role, arc(0.20), arc(1.0), h * r.uniform(0.8, 1.2), h * r.uniform(0.8, 1.3), lat * r.uniform(-0.6, 0.6), 2 + int(r.integers(2)), gr * 0.92, froid, lat + d * 0.3, s, r.random() < 0.5, 0.1)
            if r.random() < 0.5:  # lichen pendant
                k0 = r.uniform(0.35, 0.7)
                c.rideau(pl, "Feuilles_lichen", arc(k0), arc(k0 + 0.3), r.uniform(2.0, 4.2), r.uniform(2.0, 4.2), v3(0, 0, 0), rg.C_MOUSSE, r.uniform(0.85, 1.0), (1, 1, 1), lat + d, s, r.random() < 0.5)
        else:
            w = L * (0.70, 0.95)[niv - 1]
            c.plumet(pl, role, arc(0.02), unit(arc(0.98) - arc(0.02)), unit(HAUT + lat * r.uniform(-0.5, 0.5)), w, L * 1.05, 7 + int(r.integers(2)), gr, froid, dehors, s, 0.0, r.random() < 0.5)
            if niv == 1:
                h = 2.2 + 0.25 * L
                c.rideau(pl, role, arc(0.15), arc(1.0), h, h, lat * r.uniform(-0.5, 0.5), 2, gr * 0.9, froid, lat + d * 0.3, s, False, 0.2)
                if n % 4 == 0:
                    c.rideau(pl, "Feuilles_lichen", arc(0.4), arc(0.8), 3.6, 3.6, v3(0, 0, 0), rg.C_MOUSSE, 0.95, (1, 1, 1), lat + d, s, False)
    for k in range((8, 4, 2)[niv]):  # flèche
        d = dirz(k * 3.14159 / (8, 4, 2)[niv])
        rg.cartepl(pl, "Feuilles_milieu", v3(0, 0, H - 10), HAUT, unit(croix(d, HAUT)), 6.0, 11.0, 0, 0.95, (1, 1, 1), unit(croix(d, HAUT)), S, False)


# ================================================================================================ le Vieux Chêne
def ruban(pl, role, p0, L, larg, r, s):
    """Ruban pendant, dessiné sur ses deux faces."""
    lat = dirz(r.uniform(0, 3.14))
    vent = dirz(r.uniform(0, 6.28)) * L * 0.12
    n = 3
    P = [p0 - HAUT * L * i / n + vent * (i / n) ** 2 + croix(HAUT, lat) * math.sin(i * 2.1) * 0.25 for i in range(n + 1)]
    p = pl.piece(role)
    for sens in (1, -1):
        nm = unit(croix(HAUT, lat)) * sens
        I = [[sommet(p, q + lat * sx * larg / 2 * (1 - 0.25 * i / n), nm, [1.0 - 0.1 * i / n] * 3, BLANC, {f"B{s}": 1 - 0.8 * i / n, f"F{s}": 0.8 * i / n} if i else rg.os_(s)) for sx in (-1, 1)] for i, q in enumerate(P)]
        for a, b in zip(I, I[1:]):
            p.tri(a[0], a[1], b[1], nm)
            p.tri(a[0], b[1], b[0], nm)


def lanterne(pl, haut, corde, k, r, s, niv):
    """Corde, chapeau, globe vert à six pans, culot."""
    q = haut - HAUT * corde
    if niv == 0:
        fuseau(pl, "Tronc", [haut, q + HAUT * k * 0.9], [0.09, 0.09], 3, s, 0.8, rg.C_PLEIN)
        fuseau(pl, "Tronc", [q + HAUT * k * 0.75, q + HAUT * k * 1.15], [k * 0.75, k * 0.12], 4, s, 0.7)
        fuseau(pl, "Tronc", [q - HAUT * k * 0.95, q - HAUT * k * 0.75], [k * 0.25, k * 0.5], 3, s, 0.7)
    fuseau(pl, "Lanternes", [q - HAUT * k * 0.8, q - HAUT * k * 0.35, q + HAUT * k * 0.35, q + HAUT * k * 0.8], [k * 0.42, k * 0.70, k * 0.70, k * 0.42], (5, 3)[niv], s, 1.0)


def vieux_chene(pl, e, niv, part):
    H, r0 = e["hauteur"], e["tronc"]
    rng = np.random.default_rng(e["graine"])
    col = COLONNES["fissuree"]
    ZS = ([-1, 0, 1.4, 3, 4.6, 6.4, 8.2, 10, 11.8, 13.4, 14.8, 16.6, 20, 26, 33, 40, 48, 60, 74],
          [-1, 2, 5, 6.5, 8.5, 12, 16, 26, 44, 74], [-1, 3, 12, 20, 40, 74])[niv]
    axe = [v3(0, 0, z) if z <= 40 else v3((z - 40) * 0.04, (z - 40) * -0.02, z) for z in ZS]
    rz = lambda z: r0 * (1 + 0.22 * math.exp(-max(0, z) / 4.0) - 0.20 * lisse(3, 36, z) + 0.10 * math.exp(-((z - 42) / 8) ** 2) - 0.62 * lisse(44, 76, z))
    T = v3(0, 0, 1)
    u = unit(croix(T, [0.31, 0.95, 0.05]))
    w = croix(T, u)
    angle = lambda d: math.atan2(float(d @ w), float(d @ u))
    a_creux, a_hache = angle(v3(0, -1, 0)), angle(dirz(-0.45))
    ecart = lambda a, b: abs((a - b + math.pi) % (2 * math.pi) - math.pi)

    def creux(z, a):
        if z >= 15.5:
            return 0.0
        demi = 0.36 * math.sqrt(max(0.0, 1 - (max(0, z) / 15.5) ** 2)) + 0.03 * math.sin(z * 1.7)
        return math.exp(-(ecart(a, a_creux) / max(0.05, demi)) ** 6)

    def hache(z, a):
        return max(0.0, 1 - abs(z - 6.4) / 2.4) * math.exp(-(ecart(a, a_hache) / 0.24) ** 6)

    def forme_k(z, a):
        pied = math.exp(-max(0, z) / 5.0)
        k = 1 + 0.24 * pied * max(0, math.cos(7 * a + 0.5)) ** 4 + 0.09 * math.sin(5 * a + z * 0.09) + 0.05 * math.sin(11 * a - z * 0.15) + 0.025 * math.sin(19 * a + z * 0.3)
        k += 0.12 * math.exp(-((ecart(a, a_creux) - 0.55) / 0.16) ** 2) * math.exp(-(max(0, z - 6) / 9) ** 2)  # bourrelet d'écorce autour du creux
        k = k * (1 - creux(z, a)) + creux(z, a) * 0.42
        return k * (1 - 0.17 * hache(z, a))

    def forme(i, a):
        z = ZS[i]
        ton = 0.80 + 0.20 * max(0, math.sin(5 * a + z * 0.09 + 1.2))
        return forme_k(z, a), ton * (1 - 0.86 * creux(z, a))

    d0 = len(pl.piece("Tronc").P)
    rg.fut(pl, axe, [rz(z) for z in ZS], (44, 14, 8)[niv], col, lambda i: melange("Base", "Haut", lisse(0.35, 0.9, ZS[i] / 76)), forme, (4, 2, 1)[niv])
    mousse_pied(pl, d0, 22)
    racines(pl, niv, r0 * 1.0, col, rng, 0, 0)
    dr = []  # grosses racines, hors du creux
    for i in range((8, 5, 4)[niv]):
        a = -math.pi / 2 + 0.55 + i * (2 * math.pi - 1.1) / ((8, 5, 4)[niv] - 1)
        d = dirz(a + rng.uniform(-0.1, 0.1))
        lat = croix(HAUT, d)
        L = rng.uniform(19.0, 21.5)
        bois(pl, [d * r0 * 0.75 + HAUT * 6.0, d * r0 * 1.12 + HAUT * 2.6 + lat * rng.uniform(-1, 1), d * (L - 3.5) + HAUT * 1.0 + lat * rng.uniform(-2, 2), d * L - HAUT * 1.0],
             3.1, 0.3, col, 0, rng, niv, (7, 4, 3), (5, 2, 1), 0.85, lambda k: {"Base": 1.0})
    pivots(pl, 55)
    masses, attaches = [], []
    # branches maîtresses : grosses, lisibles, à partir de 40 studs
    M = 8
    for i in range(M):
        r = np.random.default_rng(e["graine"] * 100 + i)
        a = i * 2 * math.pi / M + r.uniform(-0.2, 0.2) + 0.2
        d, s = dirz(a), i % S + 1
        lat = croix(HAUT, d)
        z0 = (42, 52, 46, 60)[i % 4] + r.uniform(-1, 2)
        ec = r.uniform(27, 34)
        zf = z0 + r.uniform(30, 44)
        p0 = v3(0, 0, z0 - 3) + d * rz(z0) * 0.5
        pts = [p0, p0 + d * ec * 0.30 + HAUT * (zf - z0) * 0.30, d * ec * 0.66 + HAUT * (z0 + (zf - z0) * 0.48) + lat * r.uniform(-6, 6), d * ec * 0.88 + HAUT * (z0 + (zf - z0) * 0.80) + lat * r.uniform(-4, 4), d * ec + HAUT * zf]
        ax = courbe(pts, 4)
        if (niv < 2 and i >= 0) or i % 2 == 0:
            ax = bois(pl, pts, r.uniform(4.2, 5.0), 0.5, col, s, r, niv, (9, 5, 3), (8, 3, 1))
        masses.append((ax[-1] + HAUT * 2, r.uniform(10.0, 12.0), s, 0.0))
        attaches.append((le(ax, 0.28), s))
        if i % 2:
            attaches.append((le(ax, 0.55), s))
        for j, t in enumerate((0.45, 0.70)):
            q = le(ax, t)
            fin = q + unit(d * 0.35 + lat * (1 if j else -1) * r.uniform(0.6, 1.1) + HAUT * r.uniform(0.4, 0.9)) * r.uniform(12, 17)
            if niv == 0 or (niv == 1 and j == 0):
                sb = bois(pl, [q, (q + fin) / 2 + HAUT * r.uniform(1, 4) + lat * r.uniform(-2, 2), fin], 1.8 - 0.4 * j, 0.2, col, s, r, niv, (5, 3, 3), (5, 2, 2))
                if niv == 0 and j == 0:
                    b0 = le(sb, 0.55)
                    bois(pl, [b0, b0 + unit(d + HAUT + r.normal(0, 0.5, 3)) * r.uniform(5, 8)], 0.6, 0.08, col, s, r, 0, (4, 3, 3), (3, 2, 1))
            masses.append((fin + HAUT * 1.5, r.uniform(7.0, 9.0), s, -0.08))
    for i in range(5):  # cime
        r = np.random.default_rng(e["graine"] * 200 + i)
        d = dirz(i * g.GOLD)
        q = d * (r.uniform(9, 17) if i else 0) + HAUT * (H - 10 - (r.uniform(2, 10) if i else 0))
        if niv < 2:
            bois(pl, [axe[-1] - HAUT * 5, (axe[-1] + q) / 2 + d * 3, q], 2.6, 0.3, col, i % S + 1, r, niv, (7, 4, 3), (5, 2, 2))
        masses.append((q + HAUT * 1.0, r.uniform(10.0, 12.5), i % S + 1, 0.22))
    if niv == 2:
        couronne_loin(pl, masses, e.get("loin", 5), e, e["graine"])
        masses = []
    for i, (q, rx, s, clair) in enumerate(masses):
        masse(pl, niv, q, rx * (1.0, 1.04, 1.28)[niv], rx * 0.46, s, np.random.default_rng(e["graine"] * 1000 + i), part, e, clair)
    # coup de hache : bois clair au fond de l'entaille
    if niv < 2:
        na, nz = (8, 4)[niv], (6, 4)[niv]
        p = pl.piece("Bois_coupe")
        G = []
        for z in np.linspace(4.3, 8.5, nz + 1):
            rang = []
            for a in np.linspace(a_hache - 0.22, a_hache + 0.22, na + 1):
                d = u * math.cos(a) + w * math.sin(a)
                rr = float(np.interp(z, ZS, [rz(q) * forme_k(q, a) for q in ZS])) + 0.22
                ton = 0.62 + 0.38 * min(1, abs(z - 6.4) / 1.8) - 0.12 * (int(z * 2.3) % 2)
                rang.append(sommet(p, d * rr + HAUT * z, d, [ton] * 3, BLANC, {"Base": 1.0}))
            G.append(rang)
        for A, B in zip(G, G[1:]):
            for k in range(na):
                d = p.N[A[k]]
                p.tri(A[k], A[k + 1], B[k + 1], d)
                p.tri(A[k], B[k + 1], B[k], d)
    # corde et rubans autour du fût, lanternes vertes
    if niv < 2:
        def surf(a, z, plus):
            d = u * math.cos(a) + w * math.sin(a)
            return d * (float(np.interp(z, ZS, [rz(q) * forme_k(q, a) for q in ZS])) + plus) + HAUT * z

        nc = (24, 10)[niv]
        corde = [surf(2 * math.pi * k / nc, 17.4 + 0.3 * math.sin(k * 0.9), 0.35) for k in range(nc + 1)]
        fuseau(pl, "Rubans_blancs", corde, [0.34] * len(corde), (4, 3)[niv], 0, 0.95)
        for i in range((20, 7)[niv]):
            r = np.random.default_rng(e["graine"] * 31 + i)
            q = corde[(i * 5) % nc] + unit(corde[(i * 5) % nc] * v3(1, 1, 0)) * 0.35
            if abs(q[0]) < 5 and q[1] < 0:
                L = r.uniform(1.2, 2.4)  # courts au-dessus du creux
            else:
                L = r.uniform(2.5, 6.5)
            ruban(pl, "Rubans_rouges" if i % 3 else "Rubans_blancs", q - HAUT * 0.2, L, (0.55, 0.9)[niv], r, 1 + i % 3)
    for i, (q, s) in enumerate(attaches):
        r = np.random.default_rng(e["graine"] * 41 + i)
        if niv == 2 or (niv == 1 and i % 2):
            continue
        haut = q - HAUT * 1.8
        lanterne(pl, haut, r.uniform(10, min(28, haut[2] - 12)), (1.3, 1.8)[niv], r, s, niv)
        if niv == 0:
            for k in range(2):
                ruban(pl, "Rubans_rouges" if k % 2 else "Rubans_blancs", haut + dirz(k * 2.1) * 1.6, r.uniform(5, 11), 0.55, r, s)
    for i in range((6, 3, 0)[niv]):  # lanternes basses, au bout de potences autour du fût
        a = -math.pi / 2 + 0.62 + i * 1.06 if i else -math.pi / 2 - 0.62
        d = dirz(a)
        p0 = d * (r0 * 0.9) + HAUT * 13.5
        bout = d * (r0 + 4.0) + HAUT * 14.6
        bois(pl, [p0, (p0 + bout) / 2 + HAUT * 1.0, bout], 0.38, 0.14, col, 0, rng, niv, (5, 3, 3), (3, 2, 1), 0.8, lambda k: {"Base": 1.0})
        lanterne(pl, bout, 2.4, (0.95, 1.2)[niv], rng, 1 + i % 3, niv)


# ================================================================================================ aulne noyé
def aulne(pl, e, niv, part):
    H, r0 = e["hauteur"], e["tronc"]
    rng = np.random.default_rng(e["graine"])
    col = COLONNES["crevassee"]
    axe = courbe([[0, 0, -1], [0, 0, 1.5], [0.2, 0.1, 6], [1.0, 0.4, H * 0.32], [-0.5, 0.6, H * 0.55], [0.4, -0.3, H * 0.76], [1.0, 0, H * 0.93]], (24, 10, 4)[niv])
    zs = [q[2] for q in axe]
    d0 = len(pl.piece("Tronc").P)
    rg.fut(pl, axe, [r0 * max(0.3, 1 + 0.5 * math.exp(-max(0, z) / 3) - 0.66 * max(0, z) / H) for z in zs], (20, 9, 5)[niv], col, lambda i: melange("Base", "Haut", lisse(0.2, 0.9, zs[i] / H)),
           lambda i, a: (1 + 0.35 * math.exp(-max(0, zs[i]) / 3.5) * max(0, math.cos(6 * a)) ** 3 + 0.09 * math.sin(4 * a + zs[i] * 0.35), 0.72 + 0.28 * max(0, math.sin(4 * a + zs[i] * 0.35))), 2 if niv < 2 else 1)
    teinter(pl, d0, lambda q, n: (lambda k: (1 - 0.45 * k, 1 - 0.3 * k, 1 - 0.5 * k))(1 - lisse(0.6, 3.5, q[2] + 0.5 * math.sin(q[0] * 3 + q[1] * 2))))
    for i in range((9, 7, 4)[niv]):  # racines qui arquent et plongent dans l'eau
        r = np.random.default_rng(e["graine"] * 13 + i)
        d = dirz(i * 2 * math.pi / (9, 7, 4)[niv] + r.uniform(-0.25, 0.25))
        ec = r.uniform(5.0, 9.5)
        bois(pl, [d * r0 * 0.5 + HAUT * r.uniform(3.0, 5.5), d * ec * 0.55 + HAUT * r.uniform(1.8, 3.4), d * ec * 0.82 + HAUT * 0.7, d * ec - HAUT * 1.0],
             r.uniform(0.65, 0.95), 0.25, col, 0, r, niv, (7, 4, 3), (7, 3, 2), 0.7, lambda k: {"Base": 1.0})
        if niv == 0:
            p = d * r.uniform(6, 10.5) + dirz(r.uniform(0, 6)) * 1.0
            c.tube(pl, [p - HAUT, p + HAUT * r.uniform(0.5, 1.6)], [0.4, 0.02], 5, col, lambda k: {"Base": 1.0}, r, gris=0.65)
    pivots(pl, H * 0.45)
    bouts = []
    for i in range(9):
        r = np.random.default_rng(e["graine"] * 100 + i)
        t = 0.36 + 0.60 * i / 9
        q = le(axe, t)
        d, s = dirz(i * g.GOLD), i % S + 1
        lat = croix(HAUT, d)
        L = 11.0 * (1.15 - 0.55 * t) * r.uniform(0.8, 1.15)
        pts = [q - d * 0.4, q + d * L * 0.5 + HAUT * r.uniform(0.5, 3) + lat * r.uniform(-1.5, 1.5), q + d * L * 0.82 + HAUT * r.uniform(0, 3.5) + lat * r.uniform(-1.5, 1.5), q + d * L + HAUT * r.uniform(-1, 4.5)]
        ep = 0.85 - 0.4 * t
        ax = bois(pl, pts, ep, ep * 0.35, col, s, r, niv, (7, 4, 3), (8, 3, 2), 0.85)
        bouts.append((ax, s))
        for j, uu in enumerate((0.45, 0.75, 1.0)):
            p0 = le(ax, uu)
            fin = p0 + unit(d * 0.3 + lat * (1 if j % 2 else -1) * r.uniform(0.4, 1.0) + HAUT * r.uniform(-0.2, 1.1)) * L * r.uniform(0.22, 0.42)
            if niv == 0 or (niv == 1 and j == 1):
                sb = bois(pl, [p0, (p0 + fin) / 2 + r.normal(0, 0.5, 3), fin], 0.20, 0.03, col, s, r, niv, (4, 3, 3), (3, 2, 1), 0.8)
                bouts.append((sb, s))
    cime = axe[-1]
    for i in range(3):  # tête cassée en esquilles
        d = dirz(i * 2.1 + 0.4)
        c.tube(pl, [cime - HAUT * 1.5 + d * 0.4, cime + HAUT * (1.2 + i) + d * 0.7, cime + HAUT * (2.4 + i * 1.4) + d * 1.1], [0.55, 0.28, 0.02], (6, 4, 3)[niv], col, lambda k: {"B1": 1.0}, rng, gris=0.8)
    nm = max(6, int((60, 24, 12)[niv] * part))
    for i in range(nm):
        r = np.random.default_rng(e["graine"] * 500 + i)
        ax, s = bouts[(i * 5) % len(bouts)]
        uu = r.uniform(0.3, 0.95)
        p0 = le(ax, uu) + HAUT * 0.1
        lt = unit((le(ax, uu + 0.15) - le(ax, uu - 0.15) + r.normal(0, 0.3, 3)) * v3(1, 1, 0.3))
        larg = r.uniform(1.0, 2.0) * (1, 1.5, 2.0)[niv]
        ll = min(r.uniform(1.8, 5.5) * (1, 1.1, 1.25)[niv], p0[2] - 2)
        c.rideau(pl, "Feuilles_mousse", p0 - lt * larg / 2, p0 + lt * larg / 2, ll, ll * r.uniform(0.8, 1.1), v3(0, 0, 0), rg.C_MOUSSE, r.uniform(0.75, 1.0), g.nuance(r, 0.2), croix(HAUT, lt), s, r.random() < 0.5)


def aulne_blanchi(pl, e, niv, part):
    """Les deux autres formes du plan, bois blanchi : « penche » (fourche haute) et « brise » (court, racines hautes)."""
    H, r0, brise = e["hauteur"], e["tronc"], e["forme"] == "brise"
    rng = np.random.default_rng(e["graine"])
    col = COLONNES["crevassee"]
    if brise:
        pied = 4.5  # le fût commence haut, porté par ses racines
        pts = [[0, 0, pied - 2.0], [0, 0, pied], [-0.4, 0.2, H * 0.34], [0.5, 0.3, H * 0.62], [0.1, -0.2, H * 0.84]]
    else:
        pts = [[-1.6, 0, -1], [-1.4, 0, 1.5], [-0.3, 0.2, H * 0.22], [1.5, 0.4, H * 0.40], [3.2, 0.2, H * 0.55]]
    axe = courbe(pts, (18, 8, 4)[niv])
    zs = [q[2] for q in axe]
    ray = [r0 * max(0.45, 1.15 - 0.55 * max(0, z) / H + 0.4 * math.exp(-max(0, z) / 3)) for z in zs]

    def forme(i, a):
        k = 1 + 0.10 * math.sin(4 * a + zs[i] * 0.4) + 0.06 * math.sin(9 * a) + 0.28 * math.exp(-max(0, zs[i] - zs[0]) / 3) * max(0, math.cos(5 * a)) ** 3
        return k, 0.70 + 0.30 * max(0, math.sin(4 * a + zs[i] * 0.4))

    def eau(d0):
        teinter(pl, d0, lambda q, n: (lambda k: (1 - 0.62 * k, 1 - 0.55 * k, 1 - 0.66 * k))(1 - lisse(0.5, 3.2, q[2] + 0.5 * math.sin(q[0] * 3 + q[1] * 2))))

    d0 = len(pl.piece("Tronc").P)
    rg.fut(pl, axe, ray, (18, 9, 5)[niv], col, lambda i: melange("Base", "Haut", lisse(0.2, 0.9, zs[i] / H)), forme, 2 if niv < 2 else 1)
    n = (9, 6, 4)[niv]
    for i in range(n):
        r = np.random.default_rng(e["graine"] * 13 + i)
        d = dirz(i * 2 * math.pi / n + r.uniform(-0.25, 0.25))
        pz = axe[0] * v3(1, 1, 0)
        if brise:  # échasses hautes
            ec, z = r.uniform(6.5, 10.0), r.uniform(5.0, 8.5)
            chemin = [d * r0 * 0.4 + HAUT * z, d * ec * 0.48 + HAUT * (z * 0.90 + 0.6), d * ec * 0.84 + HAUT * z * 0.48, d * ec - HAUT]
        else:
            ec, z = r.uniform(5.0, 9.0), r.uniform(2.8, 5.0)
            chemin = [pz + d * r0 * 0.5 + HAUT * z, pz + d * ec * 0.55 + HAUT * z * 0.6, pz + d * ec * 0.82 + HAUT * 0.6, pz + d * ec - HAUT]
        bois(pl, chemin, r.uniform(0.6, 0.9), 0.24, col, 0, r, niv, (6, 4, 3), (7, 3, 2), 0.8, lambda k: {"Base": 1.0})
    eau(d0)
    pivots(pl, H * 0.45)
    bouts = []

    def charpente(p0, d, L, ep, s, r):
        lat = croix(HAUT, unit(d * v3(1, 1, 0) + v3(1e-3, 0, 0)))
        ax = bois(pl, [p0, p0 + d * L * 0.45 + lat * r.uniform(-1.4, 1.4) + HAUT * r.uniform(-0.5, 1.5), p0 + d * L * 0.78 + lat * r.uniform(-1.4, 1.4) + HAUT * r.uniform(0, 2.5),
                       p0 + d * L + HAUT * r.uniform(-0.5, 3.0)], ep, ep * 0.35, col, s, r, niv, (7, 4, 3), (7, 3, 2), 0.9)
        bouts.append((ax, s))
        for j, t in enumerate((0.45, 0.75)):
            q = le(ax, t)
            fin = q + unit(d * 0.3 + lat * (1 if j else -1) * r.uniform(0.5, 1.0) + HAUT * r.uniform(0.0, 1.1)) * L * r.uniform(0.25, 0.45)
            if niv == 0 or (niv == 1 and j == 0):
                bouts.append((bois(pl, [q, (q + fin) / 2 + r.normal(0, 0.5, 3), fin], ep * 0.3, 0.03, col, s, r, niv, (4, 3, 3), (3, 2, 1), 0.85), s))

    def esquilles(p, rr, nb, h, r):
        for i in range(nb):
            d = dirz(i * 2 * math.pi / nb + 0.4)
            hh = h * r.uniform(0.35, 1.0)
            c.tube(pl, [p - HAUT * 1.4 + d * rr * 0.55, p + HAUT * hh * 0.5 + d * rr * 0.75, p + HAUT * hh + d * rr * r.uniform(0.6, 1.4)], [rr * 0.62, rr * 0.30, 0.02],
                   (5, 4, 3)[niv], col, lambda k: {"B1": 1.0}, r, gris=0.95)

    top = axe[-1]
    if brise:
        esquilles(top, ray[-1], 6, 6.5, rng)
        for i, (t, a, L) in enumerate(((0.35, 0.3, 8.5), (0.58, 2.8, 9.0), (0.76, 4.6, 7.0), (0.90, 1.6, 5.0))):
            r = np.random.default_rng(e["graine"] * 100 + i)
            charpente(le(axe, t), unit(dirz(a) + HAUT * r.uniform(0.15, 0.6)), L, 0.80 - 0.1 * i, i % S + 1, r)
    else:  # fourche haute : deux mâts qui s'écartent
        for k, (dx, dy, haut) in enumerate(((-0.55, -0.15, H * 0.96), (0.50, 0.20, H * 0.84))):
            r = np.random.default_rng(e["graine"] * 100 + k)
            h = haut - top[2]
            mat = bois(pl, [top - HAUT * 1.2, top + v3(dx * h * 0.30, dy * h * 0.3, h * 0.42), top + v3(dx * h * 0.38, dy * h * 0.4, h)], ray[-1] * 0.82, 0.34, col, k + 1, r, niv, (10, 5, 4), (9, 4, 2), 0.9)
            esquilles(mat[-1] - HAUT * 0.2, 0.42, 2, 2.6, r)
            for i, t in enumerate((0.35, 0.68)):
                charpente(le(mat, t), unit(dirz(math.atan2(dy, dx) + (-1.2 if i else 0.9)) + HAUT * r.uniform(0.2, 0.7)), 6.5 - 1.2 * i, 0.55 - 0.12 * i, k + 1, r)
        r = np.random.default_rng(e["graine"] * 300)
        charpente(le(axe, 0.62), unit(v3(-0.8, -0.5, 0.35)), 7.0, 0.65, 3, r)
    nm = max(6, int((34, 16, 9)[niv] * part))
    for i in range(nm):
        r = np.random.default_rng(e["graine"] * 500 + i)
        ax, s = bouts[(i * 5) % len(bouts)]
        u = r.uniform(0.3, 0.95)
        p0 = le(ax, u) + HAUT * 0.1
        lt = unit((le(ax, u + 0.15) - le(ax, u - 0.15) + r.normal(0, 0.3, 3)) * v3(1, 1, 0.3))
        larg = r.uniform(1.0, 2.0) * (1, 1.5, 2.0)[niv]
        ll = min(r.uniform(1.6, 4.5) * (1, 1.1, 1.25)[niv], p0[2] - 2)
        c.rideau(pl, "Feuilles_mousse", p0 - lt * larg / 2, p0 + lt * larg / 2, ll, ll * r.uniform(0.8, 1.1), v3(0, 0, 0), rg.C_MOUSSE, r.uniform(0.75, 1.0), g.nuance(r, 0.2), croix(HAUT, lt), s, r.random() < 0.5)


# ================================================================================================ fiches
CHENE = dict(Tronc=(142, 118, 96), Feuilles_ombre=(48, 94, 58), Feuilles_milieu=(80, 130, 62), Feuilles_lumiere=(132, 170, 70))
FUT = dict(Tronc=(158, 136, 112), Feuilles_ombre=(54, 102, 62), Feuilles_milieu=(90, 142, 66), Feuilles_lumiere=(146, 184, 74))
SAPIN = dict(Tronc=(196, 108, 76), Feuilles_ombre=(36, 84, 72), Feuilles_milieu=(58, 118, 82), Feuilles_lumiere=(100, 154, 90), Feuilles_lichen=(182, 198, 150))
HETRE = dict(Tronc=(176, 176, 168), Feuilles_ombre=(104, 146, 76), Feuilles_milieu=(150, 184, 84), Feuilles_lumiere=(204, 214, 108))
AULNE = dict(Tronc=(98, 86, 80), Feuilles_mousse=(138, 154, 118))
CHENE_R = dict(CHENE, Rubans_rouges=(188, 52, 44), Rubans_blancs=(232, 222, 196), Lanternes=(130, 214, 110), Bois_coupe=(206, 164, 108))
FORMES = {
    "hautepine_grand_arbre_a": dict(genre="futaie", ville="hautepine", emprise=44, hauteur=96.0, tronc=5.0, graine=601, couleurs=FUT, atlas="rameaux_b.png", cas=(0, 1), carte=5.6, densite=1.1, loin=4, poids=3, budget=(4500, 1100, 248)),
    "hautepine_grand_arbre_b": dict(genre="sapin", ville="hautepine", emprise=38, hauteur=112.0, tronc=4.2, rayon=18.5, graine=607, couleurs=SAPIN, atlas="rameaux_c.png", poids=1, budget=(9000, 1800, 248)),
    "hautepine_grand_arbre_c": dict(genre="hetre", ville="hautepine", emprise=36, hauteur=74.0, tronc=4.0, graine=613, couleurs=HETRE, atlas="rameaux_b.png", cas=(4, 5), carte=4.4, densite=1.1, coeur=0.8, loin=4, poids=2, budget=(4500, 900, 248)),
    "vieux_chene_hautepine": dict(genre="chene", ville="hautepine", emprise=46, hauteur=128.0, tronc=13.0, graine=617, couleurs=CHENE_R, atlas="rameaux_b.png", cas=(0, 1), carte=8.6, densite=0.55, loin=3, poids=1, budget=(9000, 2100, 248)),
    "croquevase_aulne_noye": dict(genre="aulne", ville="croquevase", emprise=24, hauteur=52.0, tronc=1.9, graine=619, couleurs=AULNE, atlas="rameaux_e.png", poids=3, budget=(4500, 900, 248)),
}
BLANCHI = dict(Tronc=(206, 198, 182), Feuilles_mousse=(150, 166, 128))
for _n, _f, _h, _g in (("croquevase_aulne_noye_b", "penche", 52.0, 631), ("croquevase_aulne_noye_c", "brise", 36.0, 641)):
    FORMES[_n] = dict(genre="aulne_blanchi", forme=_f, ville="croquevase", emprise=24, hauteur=_h, tronc=1.8 if _f == "penche" else 2.2, graine=_g, couleurs=BLANCHI,
                      atlas="rameaux_e.png", poids=2, budget=(3700, 800, 248))
GENRES = {"aulne_blanchi": aulne_blanchi, "futaie": futaie, "hetre": hetre, "sapin": sapin, "chene": vieux_chene, "aulne": aulne}
MATIERES = {"Tronc": "Wood", "Lanternes": "Neon", "Rubans_rouges": "Fabric", "Rubans_blancs": "Fabric", "Bois_coupe": "WoodPlanks"}


def batir(nom, niv):
    e = dict(FORMES[nom], nom=nom)
    for part in (1.0, 0.92, 0.84, 0.76, 0.68, 0.60, 0.52, 0.45, 0.38, 0.31, 0.25, 0.19, 0.14, 0.09, 0.05, 0.02):
        pl = g.Plante(nom + SUFFIXES[niv], niv, S)
        GENRES[e["genre"]](pl, e, niv, part)
        t = pl.tris()
        if sum(t.values()) <= e["budget"][niv]:
            break
    else:
        print(f"ATTENTION {nom} niveau {niv} : {sum(t.values())} > {e['budget'][niv]} {t}", flush=True)
    assert max(t.values()) <= 10000, (nom, t)
    return pl


def boite(x0, x1, y0, y1, z0, z1):
    return dict(centre=[round((x0 + x1) / 2, 2), round((y0 + y1) / 2, 2), round((z0 + z1) / 2, 2)], taille=[round(x1 - x0, 2), round(y1 - y0, 2), round(z1 - z0, 2)])


def carre(r, z0, z1):
    return boite(-r, r, -r, r, z0, z1)


def collisions(e):
    g_ = e["genre"]
    if g_ == "chene":  # le creux (façade -Y) reste libre : 9 de large, 12 de haut, 7 de profond
        return [boite(-12, 12, -4.5, 12, 0, 14), boite(-11, -4.5, -12, -4.5, 0, 14), boite(4.5, 11, -12, -4.5, 0, 14), carre(11, 14, 44)]
    if g_ == "futaie":
        return [carre(5.6, 0, 8), carre(4.4, 8, 60)]
    if g_ == "sapin":
        return [carre(4.8, 0, 8), carre(3.4, 8, 56)]
    if g_ == "hetre":
        return [carre(3.6, 0, 6), boite(-7, -1, -2.5, 2.5, 6, 40), boite(1, 7, -2.5, 2.5, 6, 40)]
    if g_ == "aulne_blanchi":
        if e["forme"] == "brise":
            return [carre(4.0, 0, 7), carre(2.0, 7, 30)]
        return [boite(-3.8, 0.8, -2.3, 2.3, 0, 8), boite(-1.6, 3.0, -1.8, 1.8, 8, 20), boite(1.2, 5.0, -1.6, 1.6, 20, 30)]
    return [carre(2.4, 0, 8), carre(1.5, 8, 34)]


def lot(noms):
    os.makedirs(DOSSIER, exist_ok=True)
    chemin = os.path.join(DOSSIER, "manifeste.json")
    man = json.load(open(chemin)) if os.path.exists(chemin) else {}
    M = {m["nom"]: m for m in man.get("modeles", [])}
    for nom in noms:
        e = dict(FORMES[nom], nom=nom)
        A = [batir(nom, n) for n in range(3)]
        P = np.array([p for q in A[0].pieces.values() for p in q.P])
        bas = np.array([p for p in A[0].pieces["Tronc"].P if p[2] < 5])
        roles = sorted({r for a in A for r, q in a.pieces.items() if q.I})
        assert max(len([r for r, q in a.pieces.items() if q.I]) for a in A) <= 8, (nom, roles)
        textures = {r: "ecorces_couleur.png" if r == "Tronc" else "rameaux_e.png" if r in ("Feuilles_lichen", "Feuilles_mousse") else e["atlas"] for r in roles}
        M[nom] = dict(nom=nom, ville=e["ville"], fichier=nom + ".glb", lods=[nom + "_LOD1.glb", nom + "_LOD2.glb"], poids=e["poids"], facade="-Y",
                      taille=[round(float(v), 2) for v in P.max(0) - P.min(0)], hauteur=round(float(P[:, 2].max()), 2), enfoncement=round(-float(P[:, 2].min()), 2),
                      emprise_plan=[e["emprise"], e["emprise"]], emprise_au_sol=[[round(float(v), 2) for v in bas.min(0)[:2]], [round(float(v), 2) for v in bas.max(0)[:2]]],
                      triangles={k: dict(total=sum(a.tris().values()), **a.tris()) for k, a in zip(("proche", "moyen", "loin"), A)},
                      couleurs_defaut={r: list(e["couleurs"][r]) for r in roles}, matieres={r: MATIERES.get(r, "Grass") for r in roles},
                      textures=textures, double_face=True, collisions=collisions(e))
        if e["genre"] == "chene":
            M[nom]["points"] = [dict(nom="creux", position=[0, -7, 0]), dict(nom="coup_de_hache", position=[round(float(v), 2) for v in (*(dirz(-0.45)[:2] * 13.5), 6.4)])]
        for n, pl in enumerate(A):
            g.ecrire_glb(os.path.join(DOSSIER, nom + SUFFIXES[n] + ".glb"), [pl], avec_os=n == 0)
        print(nom, [sum(a.tris().values()) for a in A], "haut", M[nom]["hauteur"], "large", M[nom]["taille"][:2], "sol", M[nom]["emprise_au_sol"], flush=True)
    man = dict(version=1, domaine="arbres_villes", unite="1 unité = 1 stud, Z haut, sol à z = 0 (GLB : Y haut)", angles="degres",
               couleurs="Couleur vue = couleurs_defaut x texture (gris + alpha, coupure à 0,5) x couleur de sommet (COLOR_0, sRGB direct).",
               textures_source="art/export/vegetation (rameaux_b.png, rameaux_c.png, rameaux_e.png, ecorces_couleur.png, ecorces_relief.png)",
               distances="proche (avec os) jusqu'à 80 studs ; _LOD1 jusqu'à 260 ; _LOD2 au-delà",
               modeles=[M[n] for n in FORMES if n in M] + [m for n, m in M.items() if n not in FORMES])  # les autres lots restent
    json.dump(man, open(chemin, "w"), indent=1, ensure_ascii=False)


if __name__ == "__main__":
    a = sys.argv[1:]
    lot(a[1:] or list(FORMES))
