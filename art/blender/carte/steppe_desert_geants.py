"""Lot 3 : la Ceiba-Mère (environ 450 studs).

sh tools/blender/file4.sh art/blender/carte/steppe_desert_geants.py -- [--no-render] [--no-export]

Repères uniques : au plus 6 pièces de 10 000 triangles.
"""
import math
import os
import random
import sys

import bpy  # noqa: F401  (le module bpy doit précéder mathutils)
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import steppe_desert_commun as C  # noqa: E402
from steppe_desert_rubans import plaque, plateau  # noqa: E402
from steppe_desert_commun import TAU, UP, V, polaire  # noqa: E402


# ----------------------------------------------------------------------------------------------
# La Ceiba-Mère
# ----------------------------------------------------------------------------------------------

R_TRONC = ((0, 44), (30, 33), (100, 29), (200, 25), (300, 22), (350, 18), (395, 7))


def r_tronc(z):
    for (z0, r0), (z1, r1) in zip(R_TRONC, R_TRONC[1:]):
        if z <= z1:
            return r0 + (r1 - r0) * max(0, z - z0) / (z1 - z0)
    return R_TRONC[-1][1]


def passages_rampe(a, z0, z1, a0, tours):
    """Hauteurs où la rampe basse croise le contrefort d'angle a : on y taille une porte."""
    res = []
    for k in range(-1, int(tours) + 2):
        z = z0 + (z1 - z0) * ((a - a0) % TAU + k * TAU) / (tours * TAU)
        if z0 <= z <= 150:
            res.append(z)
    return sorted(res)


RAMPE_BASSE = (3, 178, 0.2 + TAU / 9 * 0.5, 1.85)


def contrefort(m, T, a0, portee, haut, onde, passage):
    """Aileron mince et ondulé ; arche au sol si `passage`, portes là où la rampe le traverse."""
    ns, nz = (16, 5) if m.lod == 0 else (8, 3)
    portes = passages_rampe(a0, *RAMPE_BASSE)

    def hauteur(u):
        return haut * (1 - u) ** 1.7 + 3.2 * (1 - u) + 1.2

    def pied(u):
        return 15 * math.sin(math.pi * (u - 0.34) / 0.26) ** 0.5 if passage and 0.34 < u < 0.60 else 0.0

    def porte_u(z):
        return (r_tronc(z) + 7 + 8 - 22) / (portee - 22)

    n_seg = len(portes) + 1
    for seg in range(n_seg):
        g = {-1: [], 1: []}
        for i in range(ns + 1):
            u = i / ns
            h = hauteur(u)
            bas = pied(u) if seg == 0 else portes[seg - 1] + (13 if u <= porte_u(portes[seg - 1]) else -2.5)
            top = portes[seg] - 2.5 if seg < len(portes) else max(h, pied(u) + 4)
            top = min(top, max(h, pied(u) + 4))
            bas = min(bas, top)
            a = a0 + math.sin(u * 4.2 + onde) * 0.13 * u
            for s in (-1, 1):
                col = []
                for k in range(nz + 1):
                    z = bas + (top - bas) * k / nz
                    v = min(1.0, z / max(h, 1))
                    ep = (4.6 * (1 - u) + 0.9) * (1 - 0.65 * v) * (1 + 0.14 * C.hn(m.sel, i, k)) + max(0, 0.18 - v) * 14 * (1 - 0.5 * u) * (pied(u) == 0)
                    col.append((polaire(a, 22 + (portee - 22) * u, z) + polaire(a + math.pi / 2, s * ep), top - bas))
                g[s].append(col)
        vs = {s: [[T.v(p) for p, _ in col] for col in g[s]] for s in (-1, 1)}
        for i in range(ns):
            if g[-1][i][0][1] < 0.05 and g[-1][i + 1][0][1] < 0.05:
                continue  # plus de bois à cette hauteur
            gv, dv = vs[-1], vs[1]
            for k in range(nz):
                T.f(gv[i][k], gv[i + 1][k], gv[i + 1][k + 1], gv[i][k + 1])
                T.f(dv[i][k + 1], dv[i + 1][k + 1], dv[i + 1][k], dv[i][k])
            T.f(gv[i][nz], gv[i + 1][nz], dv[i + 1][nz], dv[i][nz])
            T.f(dv[i][0], dv[i + 1][0], gv[i + 1][0], gv[i][0])
        for k in range(nz):
            T.f(vs[-1][ns][k], vs[1][ns][k], vs[1][ns][k + 1], vs[-1][ns][k + 1])

    # collisions : près du tronc, des blocs qui laissent les portes libres
    morceaux = ((0.0, 0.2), (0.2, 0.34), (0.60, 0.92)) if passage else ((0.0, 0.2), (0.2, 0.45), (0.45, 0.9))
    for u0, u1 in morceaux:
        um = (u0 + u1) / 2
        r0, r1 = 22 + (portee - 22) * u0, 22 + (portee - 22) * u1
        sommet = hauteur(u1) + 3
        z = 0.0
        for zp in [p for p in portes if u0 < porte_u(p)] + [None]:
            fin = sommet if zp is None else min(sommet, zp - 2.5)
            if fin - z > 1:
                m.col(polaire(a0 + math.sin(um * 4.2 + onde) * 0.13 * um, (r0 + r1) / 2, (z + fin) / 2),
                      (r1 - r0, (4.6 * (1 - um) + 0.9) * 1.6, fin - z), a0)
            if zp is not None:
                z = zp + 13


def plateforme(m, T, W, c, rx, ry, a0, garde=True, pied=None):
    """Plateau naturel (console de bois vivant) couvert d'un plancher, avec garde-corps de lianes."""
    n = 20 if m.lod == 0 else 10
    rng = m.rng
    bord = []
    for i in range(n):
        a = i * TAU / n
        f = 1 + 0.16 * C.hn(m.sel, i, c.z)
        bord.append(c + Matrix.Rotation(a0, 3, "Z") @ V(math.cos(a) * rx * f, math.sin(a) * ry * f, 0))
    haut = [W.v(p) for p in bord]
    mil = W.v(c + V(0, 0, 0.4))
    for i in range(n):
        W.f(mil, haut[i], haut[(i + 1) % n])
    # dessous en coupe de bois vivant, jusqu'au point d'attache
    att = pied if pied is not None else c + V(0, 0, -max(rx, ry) * 0.55)
    an1 = [T.v(p + V(0, 0, -2.2)) for p in bord]
    an2 = [T.v(c.lerp(att, 0.55) + (p - c) * 0.45) for p in bord]
    bas = T.v(att)
    an0 = [T.v(p) for p in bord]
    for i in range(n):
        j = (i + 1) % n
        T.f(an0[i], an1[i], an1[j], an0[j])
        T.f(an1[i], an2[i], an2[j], an1[j])
        T.f(an2[i], bas, an2[j])
    if m.lod == 0:
        for k in range(-int(ry / 3.4), int(ry / 3.4) + 1):  # lattes du plancher
            y = k * 3.4
            x = rx * 0.9 * math.sqrt(max(0, 1 - (y / ry) ** 2))
            rot = Matrix.Rotation(a0, 3, "Z")
            W.poutre(c + rot @ V(-x, y, 0.6), c + rot @ V(x, y + rng.uniform(-.4, .4), 0.6), 3.0, 0.45, 0.12, rng)
    if garde:
        for i in range(n):
            if i in (0, 1, n // 2):
                continue  # ouvertures
            p = c + (bord[i] - c) * 0.94
            q = c + (bord[(i + 1) % n] - c) * 0.94
            W.tube([p, p + V(0, 0, 4.2)], [0.5, 0.35], 5)
            if m.lod == 0 and (i + 1) % n not in (0, 1, n // 2):
                W.tube([p + V(0, 0, 3.8), (p + q) / 2 + V(0, 0, 3.0), q + V(0, 0, 3.8)], [0.22, 0.2, 0.22], 3, bout=False)
    m.col((c.x, c.y, c.z - 0.5), (rx * 1.65, ry * 1.65, 1.6), a0)


def rampe(m, T, W, z0, z1, a0, tours, ecart=7.0):
    """Rampe en hélice de marches de bois portées par des consoles de racine."""
    n = int(tours * 40)
    rng = m.rng
    pas = 1 if m.lod == 0 else 3
    prec = None
    garde = []
    for i in range(0, n + 1, pas):
        u = i / n
        z = z0 + (z1 - z0) * u
        a = a0 + tours * TAU * u
        r = r_tronc(z) + ecart
        c = polaire(a, r, z)
        if prec:
            p0, a_0 = prec
            mil = (p0 + c) / 2
            d = c - p0
            ang = math.atan2(d.y, d.x)
            incl = math.atan2(d.z, math.hypot(d.x, d.y))
            mat = Matrix.Rotation(ang, 3, "Z") @ Matrix.Rotation(-incl, 3, "Y")
            W.boite(mil, (d.length + 1.3, 9.4, 1.1), m=mat, jit=0.18, rng=rng)
            m.collisions.append({"centre": [round(x, 2) for x in mil], "taille": [round(d.length + 1.2, 2), 9.4, 1.2],
                                 "rz": round(ang, 3), "pente": round(incl, 3)}) if m.lod == 0 else None
        if (i // pas) % 3 == 0:
            dedans = polaire(a, r_tronc(z - 8) * 0.92, z - 9)
            T.tube([dedans, polaire(a, r - 1, z - 2.6), polaire(a, r + 4, z - 1)], [2.4, 1.4, 0.5], 5 if m.lod == 0 else 4)
            bord = polaire(a, r + 4.4, z + 0.5)
            W.tube([bord, bord + V(0, 0, 4.0)], [0.42, 0.3], 4)
            garde.append(bord + V(0, 0, 3.6))
        prec = (c, a)
    if m.lod == 0:
        for p, q in zip(garde, garde[1:]):
            W.tube([p, q], [0.2, 0.2], 3, bout=False)


_SQ = None


def squelette():
    """Branches et lianes partagées par les trois modèles (graine propre)."""
    global _SQ
    if _SQ:
        return _SQ
    rng = random.Random("ceiba-squelette")
    basses = []  # (angle, points)
    for j in range(4):
        a = 1.0 + j * TAU / 4 + rng.uniform(-0.2, 0.2)
        basses.append((a, C.lisser([polaire(a, 15, 148), polaire(a, 46, 168), polaire(a + 0.1, 88, 172), polaire(a + 0.02, 140, 188 + j * 5)], 5)))
    hautes, fines, plateaux = [], [], []
    for j in range(8):
        a = 0.5 + j * TAU / 8 + rng.uniform(-0.16, 0.16)
        port = rng.uniform(172, 212) if j % 2 == 0 else rng.uniform(128, 160)
        z1 = 318 + (j % 2) * 40
        br = C.lisser([polaire(a, 10, z1 - 38), polaire(a, 46, z1 + 2), polaire(a + 0.12, port * 0.62, z1 + 12),
                       polaire(a + 0.02, port, z1 + 24 + rng.uniform(-6, 12))], 5)
        hautes.append((a, br))
        plateaux.append((br[-1] + V(0, 0, 8), rng.uniform(50, 62), 17))
        for k, t in enumerate((0.5, 0.74)):
            p = C.sur(br, t)[0]
            b = a + (1 if (j + k) % 2 else -1) * rng.uniform(0.6, 1.0)
            f = p + polaire(b, rng.uniform(38, 56), rng.uniform(14, 30))
            fines.append(C.lisser([p, p.lerp(f, 0.5) + V(0, 0, 12), f], 3))
            plateaux.append((f + V(0, 0, 5), rng.uniform(32, 42), 12))
    for j in range(5):  # second étage de la couronne
        a = 0.9 + j * TAU / 5
        br = C.lisser([V(0, 0, 340), polaire(a, 30, 392), polaire(a + 0.1, 68, 404), polaire(a, 104, 402 + 8 * (j % 2))], 4)
        fines.append(br)
        plateaux.append((br[-1] + V(0, 0, 8), rng.uniform(44, 52), 16))
    fines.append(C.lisser([V(0, 0, 370), V(5, -3, 405), V(0, 0, 432)], 4))
    plateaux.append((V(0, 0, 436), 60, 20))
    for a, br in basses:
        plateaux.append((br[-1] + V(0, 0, 8), 30, 12))
    lianes = []  # (départ, longueur)
    for i in range(64):
        br = (hautes + basses)[i % 12][1] if i % 3 else fines[i % len(fines)]
        p = C.sur(br, rng.uniform(0.35, 0.98))[0] + V(0, 0, -3)
        L = p.z - 4 if i % 9 == 0 else min(rng.uniform(36, 150), p.z - 8)
        lianes.append((p, L))
    _SQ = (basses, hautes, fines, plateaux, lianes)
    return _SQ


def cannele(sel, ampli=0.13):
    return lambda k, i, u: (1 + ampli if k % 2 else 1 - ampli) * (1 + 0.08 * C.hn(sel, k, i))


def ceiba(m):
    """Fût, contreforts, branches du deuxième étage, rampes et plateaux."""
    rng = m.rng
    bas = m.lod == 1
    T = m.p("Trunk", "ceiba")
    K = m.p("Rock", (120, 108, 92))
    W = m.p("Wood", "bois_clair", False)
    G = m.p("Glow", (255, 214, 130), False)
    sel = m.sel
    basses, hautes, _, _, _ = squelette()

    def cotes(k, i, u):
        return 1 + 0.15 * math.sin(k * TAU * 9 / 36) * (1 - u * 0.7) + 0.05 * C.hn(sel, k, i)

    zs = [i * 395 / 34 for i in range(35)] if not bas else [i * 395 / 14 for i in range(15)]
    axe = [V(math.sin(z / 90) * 2.5, math.sin(z / 130 + 1) * 2 - 1.7, z) for z in zs]
    T.tube(axe, [r_tronc(z) for z in zs], 36 if not bas else 14, fn=cotes, torsion=0.9, bout=True)
    for z, r in ((100, 58), (300, 44)):
        m.col((0, 0, z), (r, r, 200))
        m.col((0, 0, z), (r, r, 200), math.pi / 4)

    # contreforts : on marche entre eux, trois sont percés d'arches
    nc = 9
    for j in range(nc):
        a = j * TAU / nc + rng.uniform(-0.12, 0.12) + 0.2
        portee, haut, onde = rng.uniform(96, 138), rng.uniform(92, 140), rng.uniform(0, 6)
        contrefort(m, T, a, portee, haut, onde, j in (1, 4, 7))
        crete = []  # bourrelet qui souligne l'arête de chaque aileron
        for i in range(13 if not bas else 7):
            u = i / (12 if not bas else 6)
            crete.append(polaire(a + math.sin(u * 4.2 + onde) * 0.13 * u, 22 + (portee - 22) * u,
                                 haut * (1 - u) ** 1.7 + 3.2 * (1 - u) + 1.2))
        K.tube(crete, C.rayons(len(crete), 4.2, 1.2), 7 if not bas else 4, fn=cannele(sel))
        bout = crete[-1]
        for k in range(2):  # racines traînantes au bout
            d = a + (k - 0.5) * rng.uniform(0.35, 0.7)
            rac = C.lisser([bout, polaire((a + d) / 2, portee + 14, 3.2), polaire(d, portee + 32, -0.8),
                            polaire(d + 0.12, portee + 46, 2.0), polaire(d + 0.05, portee + 64, -0.5)], 3 if not bas else 1)
            K.tube(rac, C.rayons(len(rac), 3.8, 0.7), 6 if not bas else 4, fn=cannele(sel))

    # étage 1 : le sol sombre, un refuge entre deux contreforts
    a = 0.2 + TAU / nc * 2.5
    camp = polaire(a, 68, 0)
    plateforme(m, K, W, camp + V(0, 0, 2.2), 15, 11, a, False, camp)
    for i in range(3):
        W.boite(polaire(a, 85 + i * 2.2, 1.7 - i * 0.7), (2.4, 12, 0.7), a, jit=0.1, rng=rng)
    for i in range(6):
        p = camp + polaire(i * 1.05, 8.5, 3)
        W.tube([p, p + V(0, 0, 1.9)], [1.3, 1.1], 7)
    for i in range(14):  # foyer
        K.roche(camp + polaire(i * TAU / 14, 3.0, 3.0), 0.9, 0.9, 0.6, rng, 0, 0.2)
    for i in range(5):
        G.roche(camp + V(rng.uniform(-1, 1), rng.uniform(-1, 1), 3.4), 0.6, 0.6, 1.3, rng, 0, 0.3)
    m.point("feu", camp + V(0, 0, 2.6))
    m.point("pnj", camp + V(6, 0, 2.6), role="guetteur")

    # étage 2 : les branches (z = 178)
    rampe(m, K, W, *RAMPE_BASSE)
    for j, (a, br) in enumerate(basses):
        pts = br[::2] + [br[-1]] if bas else br
        K.tube(pts, C.rayons(len(pts), 11.5, 2.4), 14 if not bas else 7, fn=cannele(sel, 0.08), torsion=1.4)
        m.col(polaire(a + 0.05, 78, 171), (100, 12, 14), a + 0.05)
        plat = polaire(a + 0.1, 70, 180)
        plateforme(m, K, W, plat, 22, 17, a, True, polaire(a + 0.1, 70, 158))
        m.point("plateforme", plat, etage=2)
        for k in range(12):  # passerelle du tronc au plateau
            W.boite(polaire(a + 0.1 * k / 11, 28 + k * 2.4, 177.7 + 2 * k / 11), (2.7, 9, 0.8), a, jit=0.15, rng=rng)
        m.col(polaire(a + 0.05, 41, 178.6), (28, 9, 1.4), a)
    for i in range(14):  # couronne de marches autour du tronc à l'étage des branches
        a = i * TAU / 14
        W.boite(polaire(a, r_tronc(178) + 7, 177.6), (15.5 if i % 2 else 14.8, 13, 1.4), a + math.pi / 2, jit=0.2, rng=rng)
        m.col(polaire(a, r_tronc(178) + 7, 177.6), (15, 13, 1.4), a + math.pi / 2)
    plateforme(m, K, W, polaire(2.3, 39, 108), 14, 11, 2.3, True, polaire(2.3, 22, 88))
    m.point("plateforme", polaire(2.3, 39, 108), etage=2)

    # étage 3 : la canopée (z = 330)
    rampe(m, K, W, 178, 330, 0.2 + TAU / nc * 0.5 + TAU * 1.85, 2.1)
    for j, (a, br) in enumerate(hautes):
        if j % 2 == 0:
            plat = polaire(a, 56, 330)
            plateforme(m, K, W, plat, 21, 16, a, True, polaire(a, 46, 300))
            m.point("plateforme", plat, etage=3)
            for k in range(10):
                W.boite(polaire(a, 24 + k * 2.5, 329.6), (2.8, 9, 0.8), a, jit=0.15, rng=rng)
            m.col(polaire(a, 35, 329.6), (26, 9, 1.4), a)
    for i in range(14):
        a = i * TAU / 14
        W.boite(polaire(a, r_tronc(330) + 6, 329.4), (13, 11, 1.4), a + math.pi / 2, jit=0.2, rng=rng)
        m.col(polaire(a, r_tronc(330) + 6, 329.4), (13, 11, 1.4), a + math.pi / 2)


def couronne(m):
    """Charpentières de la canopée et ombelles de feuillage en étages."""
    m.hors_sol = True
    bas = m.lod == 1
    T = m.p("Trunk", "ceiba")
    m.p("Foliage_A", "jungle_ombre", False)
    m.p("Foliage_B", "jungle", False)
    m.p("Foliage_C", (104, 152, 62), False)
    _, hautes, fines, plateaux, _ = squelette()
    sel = m.sel
    for a, br in hautes:
        pts = br[::2] + [br[-1]] if bas else br
        T.tube(pts, C.rayons(len(pts), 10.5, 1.8), 12 if not bas else 6, fn=cannele(sel, 0.08), torsion=1.4)
    for s in fines:
        pts = s[::2] + [s[-1]] if bas else s
        T.tube(pts, C.rayons(len(pts), 4.4, 0.9), 7 if not bas else 4, fn=cannele(sel, 0.06))
    aire = sum(r * r for _, r, _ in plateaux)
    total = 4100 if not bas else 1100
    for c, r, ep in plateaux:
        plateau(m, c, r, ep, max(12, int(total * r * r / aire)), 17 if not bas else 30)


def vie(m):
    """Figuier étrangleur, lianes, mousses et orchidées."""
    m.hors_sol = True
    rng = m.rng
    bas = m.lod == 1
    E = m.p("Sand", (176, 162, 132))
    A = m.p("Foliage_A", (58, 104, 52), False)
    M = m.p("Foliage_C", (110, 140, 54), False)
    F = m.p("Accent", "orchidee", False)
    G = m.p("Glow", (255, 214, 130), False)
    basses, hautes, _, plateaux, lianes = squelette()
    sel = m.sel

    # figuier étrangleur : racines pâles qui s'enroulent et se croisent autour du fût
    for j in range(7):
        sens = 1 if j % 3 else -1
        a0 = j * TAU / 7
        z0, z1 = 10 + 9 * (j % 3), rng.uniform(230, 320)
        n = 40 if not bas else 16
        pts = []
        for i in range(n + 1):
            z = z0 + (z1 - z0) * i / n
            a = a0 + sens * z / 62 + 0.3 * math.sin(z / 23 + j)
            pts.append(polaire(a, r_tronc(z) * 1.08 + 0.6, z))
        E.tube(pts, [interp_r * (1 + 0.25 * C.hn(sel, j, i)) for i, interp_r in enumerate(C.rayons(n + 1, 3.6, 0.8))],
               7 if not bas else 4)
    # écailles d'écorce
    for i in range(290 if not bas else 80):
        z = 8 + (i * 0.618034 % 1) * 340
        a = i * 2.39996
        n = polaire(a)
        gros = 1 if not bas else 2.2
        plaque(E, polaire(a, r_tronc(z) * 1.04, z), n, V(-n.y * 0.25, n.x * 0.25, 1), rng.uniform(1.6, 3.2) * gros,
               rng.uniform(0.5, 1.2), rng.uniform(5, 13) * gros, rng)
    # manchons de mousse sur les branches et le pied
    for a, br in basses + hautes:
        for i in range(7 if not bas else 3):
            p, tan, _ = C.sur(br, rng.uniform(0.1, 0.8))
            t_ = rng.uniform(5, 9)
            M.roche(p + V(0, 0, 6.5 if p.z < 250 else 5.5), t_, t_ * 0.7, 1.6, rng, 1 if not bas else 0, 0.35,
                    Matrix.Rotation(math.atan2(tan.y, tan.x), 3, "Z"))
    for i in range(70 if not bas else 24):
        a = i * 2.39996
        z = rng.uniform(1, 26)
        M.roche(polaire(a, r_tronc(z) * 1.02, z), 4.5, 4.5, rng.uniform(3, 7), rng, 0, 0.4)

    # lianes à feuilles
    for i, (p, L) in enumerate(lianes if not bas else lianes[::3]):
        seg = 9 if not bas else 4
        pts = [p + V(math.sin(k * 0.9 + i) * 2.0 * k / seg, math.cos(k * 0.7 + i) * 2.0 * k / seg, -L * k / seg) for k in range(seg + 1)]
        A.tube(pts, C.rayons(seg + 1, 0.95, 0.4), 3)
        for k in range(int(L / 14) if not bas else 0):
            q = C.sur(pts, (k + 0.5) / int(L / 14))[0]
            A.feuille(q, polaire(rng.uniform(0, TAU), 1, -0.7), UP, 5.5, 2.0, 0.2, double=True)
        if L > p.z - 6:
            m.point("liane", p, longueur=round(L, 1))
    # rideaux de mousse sous les ombelles
    for c, r, ep in plateaux:
        for i in range(9 if not bas else 2):
            o = c + polaire(rng.uniform(0, TAU), r * rng.uniform(0.3, 0.9), -ep * 0.3)
            L = rng.uniform(10, 30)
            M.bande([o, o + V(1.2, 0.5, -L * 0.55), o + V(0.4, 0, -L)], [3.4, 2.0, 0.0], polaire(rng.uniform(0, TAU)))

    # orchidées en grappes et champignons-lanternes
    for i in range(80 if not bas else 30):
        z = 10 + (i * 37.7) % 330
        a = i * 2.39996
        c = polaire(a, r_tronc(z) * 1.13 + 1.5, z)
        for q in range(3):
            p = c + polaire(a, 0.8, q * 2.4 - 2.4) + polaire(a + 1.57, rng.uniform(-2.8, 2.8))
            for k in range(5):
                an = k * TAU / 5
                d = polaire(a + 1.57, math.cos(an)) + V(0, 0, math.sin(an)) + polaire(a, 0.5)
                F.feuille(p, d, polaire(a), 2.8, 1.0, 0.2)
        if i % 3 == 0:
            G.roche(c + polaire(a, 1.0, -4), 1.0, 1.0, 1.5, rng, 0, 0.1)


MODELES = [
    ("ceiba_mere", ceiba, "Repère géant de la jungle. Contreforts (arches praticables), étage des branches (z=178), "
     "canopée (z=330), rampes en hélice (collisions avec pente). Rock = branches basses et racines, Wood = planchers."),
    ("ceiba_mere_couronne", couronne, "Canopée, à poser sur l'origine de la ceiba."),
    ("ceiba_mere_vie", vie, "Étrangleur (Sand), écorce, lianes, mousses, orchidées. À poser sur l'origine de la ceiba."),
]


def tout(rz=0.0, pos=(0, 0, 0), lod=0):
    for nom, f, _ in MODELES:
        m = C.Modele(nom, 1, lod)
        f(m)
        for p in m.pieces.values():
            p.vs = [(x, y, max(z, 0.0)) for x, y, z in p.vs]
        C.instancier(m, pos, rz)


def apercus():
    for fichier, cam, perso in (
        ("steppe_desert_ceiba.png", ((0, 0, 232), 1330, 0, 7, 55), [(40, -170, 0)]),
        ("steppe_desert_ceiba_pied.png", ((0, 0, 62), 330, 33, 12, 36), [(20, -112, 0), (58, -90, 0)]),
    ):
        C.vider()
        C.scene_rendu(ciel=(165, 195, 205), force=0.9, elev=36, azim=35)
        C.sol((92, 108, 68))
        tout()
        s = C.Piece("Perso", (200, 40, 40), False)
        for p in perso:
            s.boite(V(*p) + V(0, 0, 2.5), (2, 1, 5))
        C.objet("Perso", s, None)
        C.camera(*cam)
        C.rendre(os.path.join(C.PREV, fichier))


def main():
    if not C.flag("--no-export"):
        for nom, f, notes in MODELES:
            def fait(m, f=f):
                f(m)
                for p in m.pieces.values():
                    p.vs = [(x, y, max(z, 0.0)) for x, y, z in p.vs]
            C.livrer(fait, nom, ["jungle", "foret_nuages"], notes, geant=True, ancre_sol=False, loin=True)
    if not C.flag("--no-render"):
        apercus()


if __name__ == "__main__":
    main()
