"""Arbres légendaires : la Ceiba-Mère et l'Arbre aux Rubans, refaits avec la chaîne des arbres (écorces, rameaux, trois niveaux).

    sh tools/blender/file4.sh art/blender/vegetation/legendaires_gen.py -- [nom ...]
    -> art/export/carte/arbres_villes/ : <nom>.glb (proche, os), _LOD1, _LOD2, manifeste complété

Tourne dans Blender : il relit (sans les modifier) les squelettes de art/blender/carte/steppe_desert_*.py, et reprend tels
quels les collisions, les points et la porte du manifeste de steppe_desert. Tout ce qui porte le joueur est donc au même endroit.
"""
import json
import math
import os
import sys

sys.dont_write_bytecode = True
ICI = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [ICI, os.path.join(ICI, "..", "arbres_premium"), os.path.join(ICI, "..", "carte")]

import numpy as np  # noqa: E402

import conifere_gen as c  # noqa: E402
import plantes_gen as g  # noqa: E402
import regions_gen as rg  # noqa: E402
import villes_gen as vg  # noqa: E402
import steppe_desert_commun as C  # noqa: E402
import steppe_desert_geants as CE  # noqa: E402
import steppe_desert_rubans as RU  # noqa: E402
from plantes_gen import COLONNES, HAUT, lisse, melange, sommet, croix, unit  # noqa: E402
from arbres_gen import courbe  # noqa: E402
from regions_gen import v3, dirz, fuseau, os_  # noqa: E402
from villes_gen import BLANC, ROLES, coeur  # noqa: E402

TAU = math.tau
ANCIEN = os.path.join(c.OUT, "..", "carte", "steppe_desert", "manifeste.json")
VIEUX = {m["nom"]: m for m in json.load(open(ANCIEN, encoding="utf-8"))["modeles"]}
FIXE = lambda k: {"Base": 1.0}


def a3(p):
    return np.array((p[0], p[1], p[2]), float)


def pol(a, r, z=0.0):
    return v3(r * math.cos(a), r * math.sin(a), z)


def pas(pts, k):
    """Un point sur k, le dernier toujours gardé."""
    L = [a3(p) for p in pts]
    return L[:-1:k] + [L[-1]]


def rayons(n, r0, r1, p=1.0):
    return [r0 + (r1 - r0) * (i / max(1, n - 1)) ** p for i in range(n)]


def tube(pl, pts, r0, r1, cotes, col, rng, gris=0.92, p=1.0, role="Tronc"):
    pl.bois = role
    c.tube(pl, [a3(q) for q in pts], rayons(len(pts), r0, r1, p), cotes, col, FIXE, rng, gris=gris)
    pl.bois = "Tronc"


def fut(pl, axe, ray, cotes, col, forme=None, reps=2, role="Tronc"):
    """Fût fermé (loft) rangé dans la pièce `role`."""
    avant = pl.pieces.pop("Tronc", None)
    rg.fut(pl, [a3(q) for q in axe], ray, cotes, col, FIXE, forme, reps)
    neuf = pl.pieces.pop("Tronc")
    if avant is not None:
        pl.pieces["Tronc"] = avant
    if role not in pl.pieces:
        pl.pieces[role] = neuf
        return
    p, d = pl.pieces[role], len(pl.pieces[role].P)
    for i in range(len(neuf.P)):
        sommet(p, neuf.P[i], neuf.N[i], neuf.RGB[i], neuf.UV[i], neuf.W[i])
    p.I += [tuple(k + d for k in t) for t in neuf.I]


def face(pl, role, pts, col=None, ton=0.9, s=0, uvf=None):
    """Polygone plan, éventail, sens direct = dehors."""
    p = pl.piece(role)
    pts = [a3(q) for q in pts]
    n = sum(croix(pts[i] - pts[0], pts[i + 1] - pts[0]) for i in range(1, len(pts) - 1))
    if np.linalg.norm(n) < 1e-6:
        return
    n = n / np.linalg.norm(n)
    I = []
    for q in pts:
        if col is None:
            uv = BLANC
        else:  # écorce : repli en miroir dans la colonne, sans couture
            x = math.hypot(q[0], q[1]) if abs(n[2]) < 0.8 else q[0]
            uv = ((col + 0.012 + 0.976 * abs((x / 22.0) % 2 - 1)) * 0.25, -(q[2] if abs(n[2]) < 0.8 else q[1]) / 14.0)
        I.append(sommet(p, q, n, [ton] * 3, uv, os_(s)))
    for i in range(1, len(I) - 1):
        p.tri(I[0], I[i], I[i + 1], n)


class Colle:
    """Reçoit les .v() / .f() des fonctions de steppe_desert et les écrit dans une pièce de la plante."""

    def __init__(self, pl, role, col=None, ton=0.9, rng=None):
        self.pl, self.role, self.col, self.ton, self.rng, self.P = pl, role, col, ton, rng, []

    def v(self, p):
        self.P.append(a3(p))
        return len(self.P) - 1

    def f(self, *idx, **_):
        t = self.ton * (self.rng.uniform(0.88, 1.08) if self.rng is not None else 1.0)
        face(self.pl, self.role, [self.P[i] for i in idx], self.col, min(1.0, t))


def bloc(pl, role, centre, taille, rz, pente, ton, bouts=True):
    """Boîte fermée posée exactement comme une boîte de collision (rz puis pente, en radians)."""
    cz, sz, cp, sp = math.cos(rz), math.sin(rz), math.cos(pente), math.sin(pente)
    X = v3(cz * cp, sz * cp, sp)
    Y = v3(-sz, cz, 0)
    Z = croix(X, Y)
    o = a3(centre)
    hx, hy, hz = (t / 2 for t in taille)
    q = lambda i, j, k: o + X * hx * i + Y * hy * j + Z * hz * k
    for f in (((-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)), ((-1, 1, -1), (1, 1, -1), (1, -1, -1), (-1, -1, -1)),
              ((-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1)), ((1, 1, -1), (-1, 1, -1), (-1, 1, 1), (1, 1, 1)),
              ((1, -1, -1), (1, 1, -1), (1, 1, 1), (1, -1, 1)), ((-1, 1, -1), (-1, -1, -1), (-1, -1, 1), (-1, 1, 1)))[: 6 if bouts else 4]:  # sans bouts : pris dans la marche voisine
        face(pl, role, [q(*s) for s in f], None, ton * (1.0 if f[0][2] == 1 and f[2][2] == 1 else 0.82))


def pivots(pl, z):
    pl.haut = v3(0, 0, z)
    for s in (1, 2, 3):
        pl.pivots[s] = v3(0, 0, z)


def secteur(p):
    return 1 + int((math.atan2(p[1], p[0]) % TAU) / TAU * 3) % 3


def etage_plat(pl, niv, centre, r, ep, n, t, cas, rng, clair=0.0):
    """Un étage de houppier en parasol : galette opaque puis rameaux couchés, ceux du bord retombant."""
    centre = a3(centre)
    s = secteur(centre)
    val = 0.5 + clair + rng.uniform(-0.12, 0.12)
    coeur(pl, ROLES[0 if val < 0.5 else 1], centre - HAUT * ep * 0.05, r * (0.66, 0.72, 0.8)[niv], ep * (0.46, 0.52, 0.6)[niv], s, rng, (0.82, 0.86, 0.9)[niv])
    for i in range(n):
        a = i * g.GOLD + rng.uniform(-0.3, 0.3)
        q = math.sqrt((i + 0.5) / n)
        d = dirz(a)
        dessous = i % 6 == 5
        z = -ep * rng.uniform(0.25, 0.55) if dessous else ep * (1 - q * q * 0.85) * rng.uniform(0.25, 0.95)
        pos = centre + d * r * q * rng.uniform(0.82, 1.08) + HAUT * z
        nf = unit(HAUT + d * q * 0.8 + rng.normal(0, 0.42, 3))
        y = unit(croix(nf, unit(rng.normal(0, 1, 3))))
        if q > 0.55 and i % 2:  # la frange : presque debout, pour que l'étage garde son épaisseur vu d'en bas
            nf = unit(d + HAUT * 0.35 + rng.normal(0, 0.2, 3))
            y = unit(HAUT + croix(HAUT, d) * rng.uniform(-0.9, 0.9))
            pos = pos * v3(1, 1, 0) + HAUT * (centre[2] + ep * rng.uniform(-0.25, 0.35))
        h = (-0.35 if dessous else (z / ep)) + rng.uniform(-0.15, 0.15) + clair
        role = ROLES[0 if h < 0.22 else 1 if h < 0.62 else 2]
        tt = t * rng.uniform(0.8, 1.2)
        rg.cartepl(pl, role, pos - y * tt / 2, y, nf, tt, tt, cas[int(rng.integers(len(cas)))], min(1.0, 0.86 + 0.14 * max(0, h)),
                   g.nuance(rng, 0.22), unit(d * q + HAUT * 0.7), s, bool(i % 2))


def masses_loin(pl, plateaux, k, cas, rng):
    """Au loin : les étages voisins d'une même hauteur fondus en k galettes plates."""
    P = np.array([a3(m[0]) for m in plateaux])
    E = P * v3(1, 1, 3.5)  # on ne fond pas deux étages de hauteurs différentes
    centres = [E[int(np.argmax(E[:, 2]))]]
    while len(centres) < k:
        centres.append(E[int(np.argmax(np.min([np.linalg.norm(E - q, axis=1) for q in centres], 0)))])
    for _ in range(8):
        qui = np.argmin([np.linalg.norm(E - q, axis=1) for q in centres], 0)
        centres = [E[qui == i].mean(0) if (qui == i).any() else centres[i] for i in range(k)]
    for i in range(k):
        L = [m for m, q in zip(plateaux, qui) if q == i]
        if not L:
            continue
        o = P[qui == i].mean(0)
        r = max(float(np.linalg.norm((a3(m[0]) - o)[:2])) * 0.7 + m[1] * 0.75 for m in L)
        ep = min(r * 0.24, max(m[2] for m in L) * 1.5)
        s = secteur(o)
        coeur(pl, ROLES[1], o, r * 0.82, ep, s, rng, 0.82)
        for j in range(5):
            d = dirz(j * 1.2566 + i)
            if j < 4:  # frange debout tout autour
                y, nf = unit(HAUT + croix(HAUT, d) * rng.uniform(-0.7, 0.7)), d
                pos, lg, h = o + d * r * 0.68, r * 1.1, ep * 2.0
            else:
                y, nf = d, HAUT
                pos, lg, h = o + HAUT * ep * 0.8, r * 1.25, r * 1.25
            rg.cartepl(pl, ROLES[1 + j % 2], pos - y * h * 0.5, y, nf, lg, h, cas[1], 0.92, g.nuance(rng, 0.2), unit(d + HAUT), s, bool(j % 2))


# ================================================================================================ la Ceiba-Mère
SEL = C.Modele("ceiba_mere", 1, 0).sel


def contreforts():
    """Les neuf ailerons, avec les mêmes tirages que l'ancien modèle : (angle, portée, hauteur, onde, arche)."""
    rng = C.Modele("ceiba_mere", 1, 0).rng
    res = []
    for j in range(9):
        a = j * TAU / 9 + rng.uniform(-0.12, 0.12) + 0.2
        portee, haut, onde = rng.uniform(96, 138), rng.uniform(92, 140), rng.uniform(0, 6)
        ecarts = [rng.uniform(0.35, 0.7) for _ in range(2)]  # racines traînantes
        res.append((a, portee, haut, onde, j in (1, 4, 7), ecarts))
    return res


def rampe_axe(z0, z1, a0, tours):
    n = int(tours * 40)
    return [(z0 + (z1 - z0) * i / n, a0 + tours * TAU * i / n) for i in range(n + 1)]


RAMPE_HAUTE = (178, 330, 0.2 + TAU / 9 * 0.5 + TAU * 1.85, 2.1)


def ceiba(pl, niv):
    basses, _, _, _, _ = CE.squelette()
    rng = np.random.default_rng(701)
    col = COLONNES["lisse"]
    pivots(pl, 200)

    # fût cannelé
    zs = [0, 4, 12, 24, 40, 58, 78, 100, 124, 150, 178, 205, 232, 260, 290, 318, 345, 368, 385, 395]
    if niv == 1:
        zs = [0, 14, 40, 80, 130, 190, 260, 320, 365, 395]
    if niv == 2:
        zs = [0, 40, 130, 260, 395]
    axe = [v3(math.sin(z / 90) * 2.5, math.sin(z / 130 + 1) * 2 - 1.7, z - (1 if z == 0 else 0)) for z in zs]

    def forme(i, a):
        u, t = i / (len(zs) - 1), a + i * 0.9 / len(zs)
        k = 1 + 0.13 * math.sin(9 * t) * (1 - u * 0.7) + 0.035 * math.sin(5 * t + zs[i] * 0.05)
        return k, 0.74 + 0.26 * (0.5 + 0.5 * math.sin(9 * t))

    fut(pl, axe, [CE.r_tronc(z) for z in zs], (36, 18, 8)[niv], col, forme if niv < 2 else None, (4, 2, 1)[niv])

    # contreforts, arêtes et racines traînantes
    faux = type("M", (), dict(lod=1, sel=SEL, col=lambda *a, **k: None))()
    for j, (a, portee, haut, onde, passage, ecarts) in enumerate(contreforts()):
        h = lambda u: haut * (1 - u) ** 1.7 + 3.2 * (1 - u) + 1.2
        q = lambda u: pol(a + math.sin(u * 4.2 + onde) * 0.13 * u, 22 + (portee - 22) * u, h(u))
        if niv < 2:
            faux.lod = 0 if niv == 0 and passage else 1
            CE.contrefort(faux, Colle(pl, "Tronc", col, 0.86), a, portee, haut, onde, passage)
            crete = [q(i / (8, 5)[niv]) for i in range((8, 5)[niv] + 1)]
            tube(pl, crete, 4.2, 1.2, (6, 4)[niv], col, rng, role="Tronc_racines")
            for k in range(2):
                d = a + (k - 0.5) * ecarts[k]
                rac = [crete[-1], pol((a + d) / 2, portee + 14, 3.2), pol(d, portee + 32, -0.8), pol(d + 0.12, portee + 46, 2.0), pol(d + 0.05, portee + 64, -1.0)]
                tube(pl, courbe(rac, (7, 4)[niv]), 3.8, 0.6, (4, 3)[niv], col, rng, 0.82, role="Tronc_racines")
        else:  # une lame pleine par aileron
            lat = dirz(a + 1.5708) * 2.0
            A, B, H = pol(a, 24, -1), pol(a, portee + 20, -1), pol(a, 24, h(0) * 0.92)
            face(pl, "Tronc", [A + lat, H + lat, B], col, 0.82)
            face(pl, "Tronc", [A - lat, B, H - lat], col, 0.82)
            face(pl, "Tronc", [H + lat, H - lat, B], col, 0.95)

    # branches maîtresses de l'étage 178
    for a, br in basses:
        tube(pl, pas(br, (2, 4, 7)[niv]), 11.5, 2.4, (9, 5, 3)[niv], col, rng, role="Tronc_racines")
    if niv == 2:
        for z in (178, 330):
            face(pl, "Tronc_planches", [pol(i * TAU / 6, CE.r_tronc(z) + 16, z) for i in range(6)])
            face(pl, "Tronc_planches", [pol(-i * TAU / 6, CE.r_tronc(z) + 16, z - 0.6) for i in range(6)], None, 0.6)
        return

    # rampes : les marches sont exactement les boîtes de collision
    for b in VIEUX["ceiba_mere"]["collisions"]:
        if "pente" not in b:
            continue
        if niv == 0:
            bloc(pl, "Tronc_planches", b["centre"], b["taille"], b["rz"], b["pente"], 0.80 + 0.20 * rng.random(), False)
    for z0, z1, a0, tours in (CE.RAMPE_BASSE, RAMPE_HAUTE):
        axe_r = rampe_axe(z0, z1, a0, tours)
        if niv == 1:  # un seul ruban fermé
            pts = [pol(a, CE.r_tronc(z) + 7, z) for z, a in axe_r]
            for i in range(0, len(pts) - 1, 4):
                p, q = pts[i], pts[min(i + 4, len(pts) - 1)]
                d = q - p
                bloc(pl, "Tronc_planches", (p + q) / 2, (float(np.linalg.norm(d)) + 1, 9.4, 1.2), math.atan2(d[1], d[0]), math.atan2(d[2], math.hypot(d[0], d[1])), 0.9)
        garde = []
        for i in range(0, len(axe_r), 5 if niv == 0 else 12):
            z, a = axe_r[i]
            r = CE.r_tronc(z) + 7
            tube(pl, [pol(a, CE.r_tronc(z - 8) * 0.74, z - 9), pol(a, r - 1, z - 2.6), pol(a, r + 4, z - 1.2)], 2.4, 0.5, (4, 3)[niv], col, rng, 0.8, role="Tronc_racines")
            bord = pol(a, r + 4.4, z + 0.5)
            if niv == 0:
                fuseau(pl, "Tronc_planches", [bord - HAUT, bord + HAUT * 4.0], [0.45, 0.32], 3, 0, 0.7)
            garde.append(bord + HAUT * 3.6)
        if niv == 0:
            for p, q in zip(garde, garde[1:]):
                m = (p + q) / 2  # la corde suit le bord : une corde tendue couperait le passage
                am = math.atan2(m[1], m[0])
                m = pol(am, (math.hypot(p[0], p[1]) + math.hypot(q[0], q[1])) / 2, m[2] - 0.4)
                fuseau(pl, "Tronc_planches", [p, m, q], [0.22, 0.2, 0.22], 3, 0, 0.55)

    # plateaux : même contour que l'ancien modèle
    def plateau(centre, rx, ry, a0, garde_=True, pied=None, lattes=True):
        ctr = a3(centre)
        rot = lambda x, y: v3(x * math.cos(a0) - y * math.sin(a0), x * math.sin(a0) + y * math.cos(a0), 0)
        n = 20
        bord = []
        for i in range(n):
            a = i * TAU / n
            f = 1 + 0.16 * C.hn(SEL, i, ctr[2])
            bord.append(ctr + rot(math.cos(a) * rx * f, math.sin(a) * ry * f))
        if niv == 1:
            bord = bord[::2]
        n = len(bord)
        for i in range(n):
            j = (i + 1) % n
            face(pl, "Tronc_planches", [ctr + HAUT * 0.4, bord[i], bord[j]], None, 0.86 + 0.14 * ((i // 2) % 2))
        att = a3(pied) if pied is not None else ctr - HAUT * max(rx, ry) * 0.55
        an1 = [p - HAUT * 2.2 for p in bord]
        an2 = [ctr + (att - ctr) * 0.55 + (p - ctr) * 0.45 for p in bord]
        for i in range(n):
            j = (i + 1) % n
            face(pl, "Tronc_racines", [bord[i], an1[i], an1[j], bord[j]], col, 0.9)
            face(pl, "Tronc_racines", [an1[i], an2[i], an2[j], an1[j]], col, 0.78)
            face(pl, "Tronc_racines", [an2[i], att, an2[j]], col, 0.7)
        if garde_ and niv == 0:
            for i in range(0, n, 2):
                if i in (0, n // 2):
                    continue
                p = ctr + (bord[i] - ctr) * 0.94
                fuseau(pl, "Tronc_planches", [p - HAUT * 0.3, p + HAUT * 4.2], [0.5, 0.35], 3, 0, 0.7)
                k = (i + 2) % n
                if k not in (0, n // 2):
                    q = ctr + (bord[k] - ctr) * 0.94
                    fuseau(pl, "Tronc_planches", [p + HAUT * 3.8, q + HAUT * 3.8], [0.22, 0.22], 3, 0, 0.55)

    a = 0.2 + TAU / 9 * 2.5
    camp = pol(a, 68, 0)
    plateau(camp + HAUT * 2.2, 15, 11, a, False, camp - HAUT)
    for i in range(3):
        bloc(pl, "Tronc_planches", pol(a, 85 + i * 2.2, 1.7 - i * 0.7), (2.4, 12, 0.7), a, 0, 0.9)
    if niv == 0:
        for i in range(6):
            p = camp + pol(i * 1.05, 8.5, 2.4)
            fuseau(pl, "Tronc_planches", [p, p + HAUT * 2.4], [1.3, 1.1], 6, 0, 0.66)
        for i in range(10):
            p = camp + pol(i * TAU / 10, 3.0, 3.0)
            coeur(pl, "Tronc_pierre", p, 0.9, 0.6, 0, rng, 0.9)
    for i in range(3 if niv == 0 else 1):
        p = camp + v3(rng.uniform(-1, 1), rng.uniform(-1, 1), 2.6)
        fuseau(pl, "Lueur", [p, p + HAUT * 1.0, p + HAUT * 2.2], [0.7, 0.5, 0.05], 5 - niv, 0, 1.0)

    for j, (a, br) in enumerate(basses):
        plateau(pol(a + 0.1, 70, 180), 22, 17, a, True, pol(a + 0.1, 70, 158))
        for k in range(12):
            bloc(pl, "Tronc_planches", pol(a + 0.1 * k / 11, 28 + k * 2.4, 177.7 + 2 * k / 11), (2.7, 9, 0.8), a, 0, 0.78 + 0.22 * rng.random())
    plateau(pol(2.3, 39, 108), 14, 11, 2.3, True, pol(2.3, 22, 88))
    _, hautes, _, _, _ = CE.squelette()
    for j, (a, br) in enumerate(hautes):
        if j % 2 == 0:
            plateau(pol(a, 56, 330), 21, 16, a, True, pol(a, 46, 300))
            for k in range(0, 10, 1 if niv == 0 else 2):
                bloc(pl, "Tronc_planches", pol(a, 24 + k * 2.5 + (0 if niv == 0 else 1.2), 329.6), (2.8 if niv == 0 else 5.2, 9, 0.8), a, 0, 0.78 + 0.22 * rng.random())
    for z, dr, tx, ty in ((178, 7, 15.2, 13), (330, 6, 13, 11)):  # couronnes de marches autour du fût
        for i in range(14):
            a = i * TAU / 14
            bloc(pl, "Tronc_planches", pol(a, CE.r_tronc(z) + dr, z - 0.4 - 0.08 * (i % 2)), (tx, ty, 1.4), a + math.pi / 2, 0, 0.78 + 0.22 * rng.random())


def ceiba_couronne(pl, niv):
    _, hautes, fines, plateaux, _ = CE.squelette()
    rng = np.random.default_rng(702)
    col = COLONNES["lisse"]
    pivots(pl, 340)
    for a, br in hautes:
        tube(pl, pas(br, (2, 4, 8)[niv]), 10.5, 1.8, (7, 4, 3)[niv], col, rng)
    if niv < 2:
        for i, s in enumerate(fines):
            tube(pl, pas(s, (2, 4)[niv]), 4.4, 0.9, (4, 3)[niv], col, rng)
    if niv == 2:
        tube(pl, [v3(0, 0, 370), v3(0, 0, 432)], 4.4, 0.9, 3, col, rng)
        masses_loin(pl, plateaux, 6, (4, 5), rng)
        return
    aire = sum(r * r for _, r, _ in plateaux)
    for c_, r, ep in plateaux:
        n = max(8, int((1650, 800)[niv] * r * r / aire))
        etage_plat(pl, niv, c_, r, ep, n, (19.0, 25.0)[niv], (5, 5, 4) if niv == 0 else (5, 5), rng, clair=0.12 if a3(c_)[2] > 390 else 0.0)
        for i in range((3, 1)[niv]):  # rideaux de mousse
            o = a3(c_) + pol(rng.uniform(0, TAU), r * rng.uniform(0.3, 0.85), -ep * 0.25)
            lt = dirz(rng.uniform(0, TAU))
            L, larg = rng.uniform(14, 30), rng.uniform(4, 7)
            c.rideau(pl, "Feuilles_mousse", o - lt * larg / 2, o + lt * larg / 2, L, L * rng.uniform(0.7, 1.1), v3(0, 0, 0), rg.C_MOUSSE,
                     rng.uniform(0.8, 1.0), (1, 1, 1), croix(HAUT, lt), secteur(o), bool(i % 2))


def fleur(pl, centre, n, rayon, rng):
    """Orchidée : cinq pétales, une face devant, une face derrière."""
    n = unit(n)
    u = unit(croix(n, HAUT))
    w = croix(u, n)
    for k in range(5):
        a = k * TAU / 5 + 0.3
        d = u * math.cos(a) + w * math.sin(a)
        e = croix(n, d)
        p, q = centre + d * rayon + e * rayon * 0.42, centre + d * rayon - e * rayon * 0.42
        ton = rng.uniform(0.8, 1.0)
        face(pl, "Fleurs", [centre + n * 0.3, q + n * 0.5, p + n * 0.5], None, ton)
        face(pl, "Fleurs", [centre, p + n * 0.2, q + n * 0.2], None, ton * 0.8)


def ceiba_vie(pl, niv):
    basses, hautes, _, _, lianes = CE.squelette()
    rng = np.random.default_rng(703)
    col = COLONNES["lisse"]
    pivots(pl, 250)
    # figuier étrangleur : racines pâles qui se croisent autour du fût
    for j in range(7 if niv < 2 else 3):
        sens = 1 if j % 3 else -1
        a0 = j * TAU / 7
        z0, z1 = 10 + 9 * (j % 3), 230 + 90 * ((j * 0.618) % 1)
        n = (18, 9, 4)[niv]
        pts = []
        for i in range(n + 1):
            z = z0 + (z1 - z0) * i / n
            a = a0 + sens * z / 62 + 0.3 * math.sin(z / 23 + j)
            pts.append(pol(a, CE.r_tronc(z) * 1.08 + 0.6 + (1.5 if niv else 0), z))
        pts[0] = pol(a0 + sens * z0 / 62, CE.r_tronc(z0) * 1.25, -1)
        tube(pl, pts, 3.6, 0.8, (5, 3, 3)[niv], col, rng, 1.0)
    # lianes à feuilles : les mêmes, donc les mêmes prises
    for i, (p, L) in enumerate(lianes):
        p = a3(p)
        longue = L > p[2] - 6
        if niv and not longue and i % (3 if niv == 1 else 8):
            continue
        seg = (3, 2, 1)[niv]
        pts = [p + v3(math.sin(k * 2.1 + i) * 2.0 * k / seg, math.cos(k * 1.7 + i) * 2.0 * k / seg, -L * k / seg) for k in range(seg + 1)]
        if niv < 2:
            fuseau(pl, "Lianes", pts, rayons(seg + 1, 0.9, 0.45), 3, 0, 0.9, w=lambda k: {"Base": 1.0})
        if niv == 0 or (niv == 2 and longue):
            larg = 7.0 if niv == 0 else 5.0
            rg.bande(pl, "Feuilles_liane", pts[::2] if niv == 0 else pts, larg, dirz(rng.uniform(0, TAU)), rg.C_LIANE, 0.95, (1, 1, 1), 0)
    # mousses : coussins sur les branches et au pied
    for a, br in basses + hautes:
        for i in range((2, 1, 0)[niv]):
            p, tan, _ = C.sur(br, rng.uniform(0.15, 0.8))
            p = a3(p)
            t_ = rng.uniform(5, 8)
            coeur(pl, "Feuilles_mousse", p + HAUT * (6.0 if p[2] < 250 else 5.0), t_, 1.8, 0, rng, 1.0)
    for i in range((26, 12, 3)[niv]):
        a = i * g.GOLD
        z = rng.uniform(1, 26)
        coeur(pl, "Feuilles_mousse", pol(a, CE.r_tronc(z) * 1.01, z * 0.6), 4.0 + 2 * niv, rng.uniform(1.6, 3.6), 0, rng, 0.7)
    # orchidées en grappes et champignons-lanternes
    for i in range((36, 16, 0)[niv]):
        z = 10 + (i * 37.7) % 330
        a = i * g.GOLD
        o = pol(a, CE.r_tronc(z) * 1.14 + 1.8, z)
        if niv == 0:
            for q in range(3):
                fleur(pl, o + pol(a, 0.8, q * 2.6 - 2.6) + dirz(a + 1.57) * rng.uniform(-2.6, 2.6), dirz(a), 2.2, rng)
        else:
            fleur(pl, o, dirz(a), 4.6, rng)
        if i % 3 == 0:
            q = o + dirz(a) * 0.8 - HAUT * 4
            fuseau(pl, "Lueur", [q - HAUT * 1.2, q, q + HAUT * 1.2], [0.4, 1.1, 0.4], 4, 0, 1.0)


# ================================================================================================ l'Arbre aux Rubans
def rubans_tronc(pl, niv):
    branches, _, racines = RU.squelette()
    rng = np.random.default_rng(801)
    col, sel = COLONNES["ecailles"], 17.0
    pivots(pl, 130)
    H = RU.H_PORTE
    # âme sombre, ouverte au sud sur le passage
    zs = ([0, 7, 14, 20, 24, H, 45, 70, 95, 118], [0, 14, 24, H, 70, 118], [H, 118])[niv]
    k = (22, 12, 8)[niv]
    for z0, z1 in zip(zs, zs[1:]):
        demi = [0.62 * max(0.0, 1 - (z / H) ** 2) for z in (z0, z1)]
        an = [[pol(RU.PORTE + d + (TAU - 2 * d) * q / k, RU.interp(RU.R_COEUR, z), z) for q in range(k + 1)] for z, d in zip((z0, z1), demi)]
        for q in range(k):
            face(pl, "Tronc_creux", [an[0][q], an[0][q + 1], an[1][q + 1], an[1][q]], None, 0.9)
            if z0 < H and niv < 2:  # vu de l'intérieur de la chambre
                p4 = [v3(x[0] * 0.97, x[1] * 0.97, x[2]) for x in (an[0][q], an[1][q], an[1][q + 1], an[0][q + 1])]
                face(pl, "Tronc_creux", p4, None, 0.8)
    face(pl, "Tronc_creux", [pol(i * TAU / 8, RU.interp(RU.R_COEUR, 118), 118) for i in range(8)])
    if niv < 2:
        face(pl, "Tronc_creux", [pol(i * TAU / 16, 15.5, 0.3) for i in range(16)], None, 1.0)

    # six cordes de bois tressées, à écorce en plaques
    n = (18, 10, 3)[niv]
    for j in range(RU.NC):
        zz = [-1 + 119 * i / n for i in range(n + 1)]
        axe = [a3(RU.point_corde(j, max(z, 0))) * v3(1, 1, 0) + HAUT * z for z in zz]
        rs = [RU.interp(RU.R_CORDE, z) * (1 + 0.09 * math.sin(z * 0.11 + j * 2)) for z in zz]

        def forme(i, a, j=j):
            t = a + i * 3.0 / n * 0.6
            return 1 + 0.12 * math.cos(5 * t) + 0.04 * C.hn(sel, i, j), 0.76 + 0.24 * (0.5 + 0.5 * math.cos(5 * t))

        fut(pl, axe, rs, (10, 6, 3)[niv], col, forme if niv < 2 else None, (2, 2, 1)[niv])

    # charpentières et racines
    for i, (br, r0, r1) in enumerate(branches):
        if niv == 2 and r0 < 5:
            continue
        tube(pl, pas(br, (2 if r0 > 4 else 3, 3, 6)[niv]), r0, r1, (6 if r0 > 4 else 4, 4, 3)[niv], col, rng, p=0.8, role="Tronc_branches")
    for i, (rac, r0, r1) in enumerate(racines):
        if niv == 2 and (r0 < 5 or i % 6):
            continue
        tube(pl, pas(rac, (2 if r0 > 5 else 4, 5, 9)[niv]), r0, r1, (6 if r0 > 5 else 4, 4, 3)[niv], col, rng, 0.86, role="Tronc_branches")
    if niv == 2:
        return

    # cordes fines à contre-pente, au-dessus du passage
    for j in range(5 if niv == 0 else 0):
        zz = [27 + 80 * i / 11 for i in range(12)]
        pts = [pol(j * TAU / 5 + 5.6 * z / 118 + 0.4, RU.bord_tronc(z, j * TAU / 5 + 5.6 * z / 118 + 0.4) + 0.6, z) for z in zz]
        tube(pl, pts, 3.4, 1.4, 4, col, rng, 1.0, role="Tronc_branches")
    # grandes plaques soulevées à hauteur de regard
    P = Colle(pl, "Tronc_branches", col, 0.95, rng)
    hasard = C.Modele("plaques", 1, 0).rng
    for j in range(RU.NC if niv == 0 else 0):
        for i in range(5):
            z = 3 + (i + hasard.uniform(0, 0.6)) * 9.5
            c0 = RU.point_corde(j, z)
            tan = (RU.point_corde(j, z + 2) - RU.point_corde(j, z - 2)).normalized()
            dehors = C.V(c0.x, c0.y, 0).normalized()
            dehors = (dehors - tan * dehors.dot(tan)).normalized()
            dehors = C.Matrix.Rotation(hasard.uniform(-1.0, 1.0), 3, tan) @ dehors
            p = c0 + dehors * RU.interp(RU.R_CORDE, z) * 0.98
            if abs(RU.ecart(math.atan2(p.y, p.x), RU.PORTE)) < 0.34 and z < H:
                continue
            RU.plaque(P, p, dehors, tan, hasard.uniform(2.6, 4.2), hasard.uniform(0.9, 1.4), hasard.uniform(7, 12), hasard)
    # nervures qui se rejoignent en voûte, et lèvre du passage
    for i in range(7 if niv == 0 else 0):
        a = math.pi / 2 + (i - 3) * 0.66
        tube(pl, [pol(a, 15.8, -0.5), pol(a + 0.1, 14.6, 9), pol(a + 0.3, 13, 18), pol(a + 0.6, 7, 25), pol(a + 0.9, 1, 27)], 1.7, 0.5, 4, col, rng)
    levre = []
    m = (18, 8)[niv]
    for i in range(m + 1):
        u = -1 + 2 * i / m
        z = (H + 1) * (1 - abs(u) ** 2.4)
        demi = 0.6 * (1 - min(1, z / H) ** 2)
        levre.append(pol(RU.PORTE + demi * (1 if u > 0 else -1), max(RU.interp(RU.R_COEUR, z) + 1.5, 15.5 if z < 20 else 12), z - (1 if z < 0.1 else 0)))
    tube(pl, levre, 2.1, 2.1, (6, 4)[niv], COLONNES["lisse"], rng, 1.0)


def rubans_couronne(pl, niv):
    _, plateaux, _ = RU.squelette()
    rng = np.random.default_rng(802)
    pivots(pl, 110)
    if niv == 2:
        masses_loin(pl, plateaux, 3, (0, 1), rng)
        return
    aire = sum(r * r for _, r, _ in plateaux)
    for c_, r, ep in plateaux:
        n = max(8, int((900, 420)[niv] * r * r / aire))
        etage_plat(pl, niv, c_, r, ep, n, (17.0, 23.0)[niv], (1, 1, 0) if niv == 0 else (1, 1), rng, clair=0.1 if a3(c_)[2] > 190 else 0.0)


AGES = ("Rubans_rouges", "Rubans_blancs", "Rubans_delaves", "Rubans_jaunis", "Rubans_vieux")


def ruban(pl, age, o, L, larg, vent, rng, seg, s=0):
    """Ruban noué : deux faces dos à dos, mêmes sommets, pointe fendue (neuf) ou effilochée (vieux)."""
    vieux = AGES.index(age) > 1
    phase, az = rng.uniform(0, TAU), rng.uniform(0, TAU)
    cote = dirz(az)
    pts, ws, cotes = [], [], []
    for i in range(seg + 1):
        t = i / seg
        p = a3(o) + v3(vent * L * t ** 1.4, 0, -L * t * (1 - 0.45 * vent * t)) + dirz(az + 1.57) * math.sin(phase + t * 6) * L * 0.06 * t
        pts.append(p)
        w = larg * (0.55 if i == 0 else 1.0)
        if i == seg:
            w *= 0.12 if vieux else 0.55
        elif vieux and i:
            w *= rng.uniform(0.5, 1.0)
        ws.append(w)
        a = az + math.sin(phase + t * 4) * 0.45
        cotes.append(dirz(a))
    s = s or secteur(o) if abs(o[0]) + abs(o[1]) > 30 else s
    nms = [unit(croix(cotes[i], unit(pts[min(i + 1, seg)] - pts[max(i - 1, 0)]))) for i in range(seg + 1)]
    p = pl.piece(age)
    for sens in (1, -1):
        rangs = []
        for i, (q, w, l, nm) in enumerate(zip(pts, ws, cotes, nms)):
            u = i / seg
            poids = g.feuilles_os(s, 0.85 * u) if s else {"Base": 1.0}
            rangs.append([sommet(p, q + l * sx * w / 2, nm * sens, [1.0 - 0.14 * u] * 3, BLANC, poids) for sx in (-1, 1)])
        for i, (A, B) in enumerate(zip(rangs, rangs[1:])):
            for t in ((A[0], A[1], B[1]), (A[0], B[1], B[0])):
                d = croix(p.P[t[1]] - p.P[t[0]], p.P[t[2]] - p.P[t[0]])
                p.tri(*t, d * sens * (1 if d @ (nms[i] + nms[i + 1]) >= 0 else -1))


def tirer_age(rng):
    x = rng.random()
    return AGES[0 if x < 0.34 else 1 if x < 0.58 else 2 if x < 0.72 else 3 if x < 0.86 else 4]


def rubans_noues(pl, niv):
    branches, plateaux, racines = RU.squelette()
    rng = np.random.default_rng(803)
    pivots(pl, 130)
    total = (201, 100, 16)[niv]
    gros = (1.3, 2.3, 7.0)[niv]
    poids = np.array([r for _, r, _ in plateaux])
    for i in range(total):
        if i % 3:
            c_, r, ep = plateaux[int(rng.choice(len(plateaux), p=poids / poids.sum()))]
            o = a3(c_) + pol(rng.uniform(0, TAU), r * math.sqrt(rng.uniform(0.08, 0.85)), -ep * 0.35)
        else:
            br, r0, r1 = branches[int(rng.integers(len(branches)))]
            t = rng.uniform(0.35, 1.0)
            o = a3(C.sur(br, t)[0]) - HAUT * (r0 + (r1 - r0) * t) * 0.9
        age = tirer_age(rng)
        x = rng.random()
        L = rng.uniform(6, 12) if x < 0.4 else rng.uniform(13, 28) if x < 0.91 else rng.uniform(48, 92)
        if L > 40:
            age = AGES[i % 2]  # les grandes bannières sont neuves
        if age == "Rubans_vieux":
            L *= 0.6
        L = min(L, o[2] - 34)
        if L < 3:
            continue
        larg = rng.uniform(1.1, 2.0) * (1.8 if L > 40 else 1.0) * gros
        ruban(pl, age, o, L, larg, rng.uniform(0.1, 0.34), rng, 1 if niv or L < 12 else 3 if L > 40 else 2)
    if niv == 2:
        return
    # ceintures autour du tronc, au-dessus du passage
    for i, (z, age) in enumerate(((31, 3), (37, 0), (44, 4), (55, 1), (68, 2), (81, 0))):
        k = (26, 12)[niv]
        an = []
        for q in range(k + 1):
            a = q / k * TAU
            zz = z + math.sin(a * 2 + i) * 1.8
            an.append(pol(a, RU.bord_tronc(zz, a) + (1.5, 2.6)[niv], zz))
        p = pl.piece(AGES[age])
        for q in range(k):
            h = HAUT * (1.0, 1.6)[niv]
            ton = 0.95 - 0.08 * (q % 2)
            face(pl, AGES[age], [an[q] - h, an[q + 1] - h, an[q + 1] + h, an[q] + h], None, ton)
            d0, d1 = an[q], an[q + 1]  # l'envers, mêmes sommets et même diagonale
            face(pl, AGES[age], [d0 - h, d0 + h, d1 + h, d1 - h], None, ton)
        for q in range(4 if niv == 0 else 1):
            a = i * 1.9 + q * 1.6
            ruban(pl, AGES[age], pol(a, RU.bord_tronc(z, a) + 2.1, z), rng.uniform(6, 15), 1.5 * gros, 0.08, rng, 1)
    # noués aux arches des racines, à portée de main
    for rac, r0, r1 in racines[::2]:
        for i in range((9, 2)[niv]):
            t = rng.uniform(0.5, 0.75)
            p = a3(C.sur(rac, t)[0])
            r = r0 + (r1 - r0) * t
            o = p + v3(rng.uniform(-r, r), rng.uniform(-r, r), r * 0.9)
            if o[2] > 4:
                ruban(pl, tirer_age(rng), o, min(rng.uniform(2.5, 6), o[2] - 0.5), 0.9 * gros, 0.15, rng, 1)
    ruban(pl, "Rubans_jaunis", v3(5.5, -25, 8.5), 5.0, 1.2, 0.12, rng, 2 if niv == 0 else 1)
    fuseau(pl, "Tronc", [v3(5.5, -25, -1), v3(5.5, -25, 8.8)], [0.45, 0.25], 5, 0, 0.8)


# ================================================================================================ manifeste
CEIBA_F = dict(Feuilles_ombre=(44, 100, 62), Feuilles_milieu=(66, 134, 70), Feuilles_lumiere=(130, 180, 70), Feuilles_mousse=(104, 136, 56))
DORE = dict(Feuilles_ombre=(118, 122, 46), Feuilles_milieu=(204, 170, 56), Feuilles_lumiere=(248, 204, 80))
RUB = dict(Rubans_rouges=(222, 62, 48), Rubans_blancs=(244, 238, 224), Rubans_delaves=(178, 112, 100), Rubans_jaunis=(204, 188, 160), Rubans_vieux=(146, 124, 108))
CIBLES = {
    "ceiba_mere": (ceiba, dict(Tronc=(184, 168, 140), Tronc_racines=(170, 152, 126), Tronc_planches=(164, 124, 82), Tronc_pierre=(120, 108, 92), Lueur=(255, 214, 130))),
    "ceiba_mere_couronne": (ceiba_couronne, dict(Tronc=(184, 168, 140), **CEIBA_F)),
    "ceiba_mere_vie": (ceiba_vie, dict(Tronc=(214, 200, 164), Lianes=(62, 100, 50), Feuilles_liane=(84, 130, 56), Feuilles_mousse=(110, 140, 54),
                                      Fleurs=(224, 122, 155), Lueur=(255, 214, 130))),
    "arbre_aux_rubans": (rubans_tronc, dict(Tronc=(150, 106, 74), Tronc_branches=(142, 100, 70), Tronc_creux=(52, 34, 26))),
    "arbre_aux_rubans_couronne": (rubans_couronne, DORE),
    "arbre_aux_rubans_rubans": (rubans_noues, dict(Tronc=(146, 124, 108), **RUB)),
}
MATIERES = {"Tronc_planches": "WoodPlanks", "Tronc_pierre": "Slate", "Lueur": "Neon", "Tronc_creux": "Wood", "Lianes": "Grass", "Fleurs": "SmoothPlastic"}
ATLAS = {"ceiba_mere_couronne": "rameaux_b.png", "arbre_aux_rubans_couronne": "rameaux_b.png"}


# "Tronc_" en tête : matériau Ecorce dans le GLB, donc vus par les contrôles (le matériau "Feuilles" est ignoré)
PLEINS = ("Tronc_planches", "Tronc_pierre", "Tronc_creux")


def texture(nom, role):
    if role in PLEINS:
        return "rameaux_b.png"  # carré blanc du coin : la couleur seule
    if role.startswith("Tronc"):
        return "ecorces_couleur.png"
    if role in ("Feuilles_mousse", "Feuilles_liane"):
        return "rameaux_e.png"
    return ATLAS.get(nom, "rameaux_b.png")


def degres(b):
    b = dict(b)
    for k in ("rz", "pente"):
        if k in b:
            b[k] = round(math.degrees(b[k]), 2)
    return b


def entree(nom, A):
    faire, couleurs = CIBLES[nom]
    P = np.array([p for q in A[0].pieces.values() for p in q.P])
    bas = P[P[:, 2] < 5]
    roles = sorted({r for a in A for r, q in a.pieces.items() if q.I})
    assert max(len([r for r, q in a.pieces.items() if q.I]) for a in A) <= 8, (nom, roles)
    v = VIEUX[nom]
    m = dict(nom=nom, ville="legendaire", remplace="steppe_desert/" + nom, fichier=nom + ".glb", lods=[nom + "_LOD1.glb", nom + "_LOD2.glb"], poids=1,
             facade="-Y", taille=[round(float(x), 2) for x in P.max(0) - P.min(0)], hauteur=round(float(P[:, 2].max()), 2),
             enfoncement=round(max(0.0, -float(P[:, 2].min())), 2),
             emprise_au_sol=[[round(float(x), 2) for x in bas.min(0)[:2]], [round(float(x), 2) for x in bas.max(0)[:2]]] if len(bas) else None,
             triangles={k: dict(total=sum(a.tris().values()), **a.tris()) for k, a in zip(("proche", "moyen", "loin"), A)},
             couleurs_defaut={r: list(couleurs[r]) for r in roles}, matieres={r: MATIERES.get(r, "Wood" if r.startswith("Tronc") else "Fabric" if r.startswith("Rubans") else "Grass") for r in roles},
             textures={r: texture(nom, r) for r in roles}, double_face=True, distances=[300, 1200],
             collisions=[degres(b) for b in v.get("collisions", [])])
    if "points" in v:
        m["points"] = [dict(p, nom=p["type"], position=p["pos"]) for p in v["points"]]
    if "porte" in v:
        m["porte"] = v["porte"]
    if v.get("hors_sol"):
        m["hors_sol"] = True
    return m


def lot(noms):
    os.makedirs(vg.DOSSIER, exist_ok=True)
    chemin = os.path.join(vg.DOSSIER, "manifeste.json")
    man = json.load(open(chemin, encoding="utf-8"))
    M = {m["nom"]: m for m in man["modeles"]}
    for nom in noms:
        A = []
        for niv in range(3):
            pl = g.Plante(nom + vg.SUFFIXES[niv], niv, 3)
            CIBLES[nom][0](pl, niv)
            assert max(pl.tris().values()) <= 10000, (nom, niv, pl.tris())
            A.append(pl)
        M[nom] = entree(nom, A)
        for n, pl in enumerate(A):
            g.ecrire_glb(os.path.join(vg.DOSSIER, nom + vg.SUFFIXES[n] + ".glb"), [pl], avec_os=n == 0)
        print(nom, [sum(a.tris().values()) for a in A], "haut", M[nom]["hauteur"], "large", M[nom]["taille"][:2], A[0].tris(), flush=True)
    man["modeles"] = [M[n] for n in vg.FORMES if n in M] + [M[n] for n in CIBLES if n in M]
    json.dump(man, open(chemin, "w", encoding="utf-8"), indent=1, ensure_ascii=False)


a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
lot(a or list(CIBLES))
