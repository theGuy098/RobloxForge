"""Lot 3 : la Ceiba-Mère (environ 450 studs).

sh tools/blender/file4.sh art/blender/carte/steppe_desert_geants.py -- [--no-render] [--no-export]

Repères uniques : au plus 6 pièces de 10 000 triangles.
"""
import math
import os
import sys

import bpy  # noqa: F401  (le module bpy doit précéder mathutils)
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import steppe_desert_commun as C  # noqa: E402
from steppe_desert_commun import TAU, UP, V, polaire  # noqa: E402


def amas(m, A, B, c, rx, ry, rz, nf, L, sub=1, coeur=0.62):
    """Masse de feuillage : cœur bosselé et feuilles pliées en surface (dessus B, dessous A)."""
    rng = m.rng
    A.roche(c, rx * coeur, ry * coeur, rz * coeur, rng, sub, 0.3)
    for i in range(nf):
        z = 1 - 2 * (i + 0.5) / nf
        if z < -0.3 and i % 3:
            z = -z
        r = math.sqrt(max(0.0, 1 - z * z))
        a = i * 2.39996 + rng.uniform(-0.3, 0.3)
        o = V(r * math.cos(a), r * math.sin(a), z)
        p = c + V(o.x * rx, o.y * ry, o.z * rz) * rng.uniform(0.75, 1.08)
        d = V(rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 0.5) - 0.45).normalized()
        n = V(o.x / rx, o.y / ry, o.z / rz + 0.35 / rz).normalized()
        P = B if (o.z > 0.05 and i % 5) else A
        l = L * rng.uniform(0.75, 1.2)
        for k in (-0.7, 0.7):
            P.feuille(p, Matrix.Rotation(k, 3, n) @ d, n, l, l * 0.3, 0.14)


# ----------------------------------------------------------------------------------------------
# La Ceiba-Mère
# ----------------------------------------------------------------------------------------------

R_TRONC = ((0, 44), (30, 33), (100, 29), (200, 25), (300, 22), (350, 18), (395, 7))


def r_tronc(z):
    for (z0, r0), (z1, r1) in zip(R_TRONC, R_TRONC[1:]):
        if z <= z1:
            return r0 + (r1 - r0) * max(0, z - z0) / (z1 - z0)
    return R_TRONC[-1][1]


def contrefort(m, T, a0, portee, haut, onde, passage):
    """Aileron mince et ondulé du tronc jusqu'au sol ; `passage` y ouvre une arche de 14 studs."""
    ns, nz = (16, 7) if m.lod == 0 else (8, 4)
    faces = []
    for s in (-1, 1):
        g = []
        for i in range(ns + 1):
            u = i / ns
            r = 22 + (portee - 22) * u
            a = a0 + math.sin(u * 4.2 + onde) * 0.13 * u
            h = haut * (1 - u) ** 1.7 + 3.2 * (1 - u) + 1.2
            col = []
            zb = 0.0
            if passage and 0.34 < u < 0.60:
                zb = 15 * math.sin(math.pi * (u - 0.34) / 0.26) ** 0.5
            for k in range(nz + 1):
                v = k / nz
                z = zb + (max(h, zb + 4) - zb) * v
                ep = (4.6 * (1 - u) + 0.9) * (1 - 0.65 * v) * (1 + 0.14 * C.hn(m.sel, i, k)) + max(0, 0.18 - v) * 14 * (1 - 0.5 * u) * (zb == 0)
                base = polaire(a, r, z)
                col.append(T.v(base + polaire(a + math.pi / 2, s * ep)))
            g.append(col)
        for i in range(ns):
            for k in range(nz):
                q = (g[i][k], g[i + 1][k], g[i + 1][k + 1], g[i][k + 1])
                T.f(*(q if s < 0 else q[::-1]))
        faces.append(g)
    g, d = faces
    for i in range(ns):  # arête haute et intrados
        T.f(g[i][nz], g[i + 1][nz], d[i + 1][nz], d[i][nz])
        T.f(d[i][0], d[i + 1][0], g[i + 1][0], g[i][0])
    for k in range(nz):
        T.f(g[ns][k], d[ns][k], d[ns][k + 1], g[ns][k + 1])
    morceaux = ((0.0, 0.34), (0.60, 0.92)) if passage else ((0.0, 0.45), (0.45, 0.9))
    for u0, u1 in morceaux:
        um = (u0 + u1) / 2
        r0, r1 = 22 + (portee - 22) * u0, 22 + (portee - 22) * u1
        h = haut * (1 - u1) ** 1.7 + 6
        m.col(polaire(a0 + math.sin(um * 4.2 + onde) * 0.13 * um, (r0 + r1) / 2, h / 2), (r1 - r0, (4.6 * (1 - um) + 0.9) * 1.6, h), a0)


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
    n = int(tours * 46)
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
            W.tube([p, (p + q) / 2 + V(0, 0, -0.7), q], [0.2, 0.18, 0.2], 3, bout=False)


def ceiba(m):
    rng = m.rng
    bas = m.lod == 1
    T = m.p("Trunk", "ceiba")
    W = m.p("Wood", "bois_clair", False)
    A, B = m.p("Foliage_A", "jungle_ombre", False), m.p("Foliage_B", "jungle", False)
    F = m.p("Accent", "orchidee", False)
    G = m.p("Glow", (255, 214, 130), False)
    sel = m.sel

    def cotes(k, i, u):
        return 1 + 0.12 * math.sin(k * TAU * 9 / 32) * (1 - u * 0.7) + 0.05 * C.hn(sel, k, i)

    zs = [i * 395 / 30 for i in range(31)] if not bas else [i * 395 / 12 for i in range(13)]
    axe = [V(math.sin(z / 90) * 2.5, math.sin(z / 130 + 1) * 2 - 1.7, z) for z in zs]
    T.tube(axe, [r_tronc(z) for z in zs], 32 if not bas else 14, fn=cotes, torsion=0.5, bout=True)
    for z, r in ((100, 58), (300, 44)):
        m.col((0, 0, z), (r, r, 200))
        m.col((0, 0, z), (r, r, 200), math.pi / 4)

    # contreforts : on marche entre eux, deux sont percés d'arches
    nc = 9
    for j in range(nc):
        a = j * TAU / nc + rng.uniform(-0.12, 0.12) + 0.2
        contrefort(m, T, a, rng.uniform(96, 138), rng.uniform(88, 132), rng.uniform(0, 6), j in (1, 4, 7))
        for k in range(2):  # racines traînantes au bout
            d = a + (k - 0.5) * rng.uniform(0.3, 0.6)
            rac = C.lisser([polaire(a, 80, 6), polaire((a + d) / 2, 106, 3.4), polaire(d, 132, 1.6), polaire(d + 0.1, 162, 0)], 4 if not bas else 2)
            T.tube(rac, C.rayons(len(rac), 4.2, 0.7), 7 if not bas else 4)

    # étage 1 : le sol sombre, un refuge entre deux contreforts
    a = 0.2 + TAU / nc * 2.5
    camp = polaire(a, 68, 0)
    plateforme(m, T, W, camp + V(0, 0, 2.2), 15, 11, a, False, camp)
    for i in range(3):
        W.boite(polaire(a, 85 + i * 2.2, 1.7 - i * 0.7), (2.4, 12, 0.7), a, 0.1, rng)
    for i in range(6):
        p = camp + polaire(i * 1.05, 8.5, 3)
        W.tube([p, p + V(0, 0, 1.9)], [1.3, 1.1], 7)
    for i in range(14):  # foyer
        p = camp + polaire(i * TAU / 14, 3.0, 3.0)
        T.roche(p, 0.9, 0.9, 0.6, rng, 0, 0.2)
    for i in range(5):
        G.roche(camp + V(rng.uniform(-1, 1), rng.uniform(-1, 1), 3.4), 0.6, 0.6, 1.3, rng, 0, 0.3)
    m.point("feu", camp + V(0, 0, 2.6))
    m.point("pnj", camp + V(6, 0, 2.6), role="guetteur")

    # étage 2 : les branches (z = 178)
    rampe(m, T, W, 3, 178, 0.2 + TAU / nc * 0.5, 1.85)
    for j in range(4):
        a = 1.0 + j * TAU / 4 + rng.uniform(-0.2, 0.2)
        br = C.lisser([polaire(a, 15, 148), polaire(a, 46, 168), polaire(a + 0.1, 88, 172), polaire(a + 0.02, 134, 186 + j * 4)], 6 if not bas else 3)
        T.tube(br, C.rayons(len(br), 11.5, 2.4), 14 if not bas else 8, fn=cotes, torsion=0.6)
        m.col(polaire(a + 0.05, 78, 171), (100, 12, 14), a + 0.05)
        plat = polaire(a + 0.1, 70, 180)
        plateforme(m, T, W, plat, 22, 17, a, True, polaire(a + 0.1, 70, 158))
        m.point("plateforme", plat, etage=2)
        # passerelle du tronc au plateau
        for k in range(12):
            r = 28 + k * 2.4
            z = 178 + 2 * k / 11
            W.boite(polaire(a + 0.1 * k / 11, r, z - 0.3), (2.7, 9, 0.8), a, 0.15, rng)
        m.col(polaire(a + 0.05, 41, 178.6), (28, 9, 1.4), a)
        bout = br[-1]
        amas(m, A, B, bout + V(0, 0, 8), 26, 24, 12, 44 if not bas else 12, 12 if not bas else 22, 1)
    for i in range(14):  # couronne de marches autour du tronc à l'étage des branches
        a = i * TAU / 14
        W.boite(polaire(a, r_tronc(178) + 7, 177.6), (15.5 if i % 2 else 14.8, 13, 1.4), a + math.pi / 2, 0.2, rng)
        m.col(polaire(a, r_tronc(178) + 7, 177.6), (15, 13, 1.4), a + math.pi / 2)
    plateforme(m, T, W, polaire(2.3, 39, 108), 14, 11, 2.3, True, polaire(2.3, 22, 88))
    m.point("plateforme", polaire(2.3, 39, 108), etage=2)

    # étage 3 : la canopée (z = 330)
    rampe(m, T, W, 178, 330, 0.2 + TAU / nc * 0.5 + TAU * 1.85, 2.1)
    bouts = []
    nl = 8
    for j in range(nl):
        a = 0.5 + j * TAU / nl + rng.uniform(-0.2, 0.2)
        port = rng.uniform(128, 178)
        z1 = 318 + (j % 2) * 26
        br = C.lisser([polaire(a, 10, z1 - 34), polaire(a, 46, z1 + 6), polaire(a + 0.12, port * 0.62, z1 + 14),
                       polaire(a + 0.02, port, z1 + 34 + rng.uniform(-6, 14))], 6 if not bas else 3)
        T.tube(br, C.rayons(len(br), 10.5, 1.8), 12 if not bas else 6, fn=cotes, torsion=0.8)
        bouts.append((br, a))
        for k, t in enumerate((0.45, 0.66)):
            p = C.sur(br, t)[0]
            b = a + (1 if (j + k) % 2 else -1) * rng.uniform(0.6, 1.0)
            f = p + polaire(b, rng.uniform(34, 50), rng.uniform(24, 46))
            s = C.lisser([p, p.lerp(f, 0.5) + V(0, 0, 12), f], 4 if not bas else 2)
            T.tube(s, C.rayons(len(s), 4.0, 0.9), 8 if not bas else 4)
            bouts.append((s, b))
        if j % 2 == 0:
            plat = polaire(a, 56, 330)
            plateforme(m, T, W, plat, 21, 16, a, True, polaire(a, 46, 300))
            m.point("plateforme", plat, etage=3)
            for k in range(10):
                W.boite(polaire(a, 24 + k * 2.5, 329.6), (2.8, 9, 0.8), a, 0.15, rng)
            m.col(polaire(a, 35, 329.6), (26, 9, 1.4), a)
    for i in range(14):
        a = i * TAU / 14
        W.boite(polaire(a, r_tronc(330) + 6, 329.4), (13, 11, 1.4), a + math.pi / 2, 0.2, rng)
        m.col(polaire(a, r_tronc(330) + 6, 329.4), (13, 11, 1.4), a + math.pi / 2)
    for j in range(3):  # flèche
        a = j * 2.1
        T.tube([V(0, 0, 372), polaire(a, 18, 402), polaire(a, 34, 418)], [6, 3, 0.8], 7)

    # couronne en ombelles
    centres = []
    for br, a in bouts:
        centres.append((br[-1] + V(0, 0, 9), rng.uniform(36, 48)))
    for j in range(nl):
        br = bouts[j * 3][0]
        centres.append((C.sur(br, 0.7)[0] + V(0, 0, 46 + rng.uniform(-4, 8)), rng.uniform(34, 44)))
    for j in range(4):
        centres.append((polaire(j * TAU / 4 + 0.3, 40, 414 + rng.uniform(-5, 8)), 44))
    centres.append((V(0, 0, 434), 40))
    par = int((980 if not bas else 290) / len(centres))
    for c, r in centres:
        amas(m, A, B, c, r, r * rng.uniform(.85, 1.15), r * 0.34, par, 13.5 if not bas else 25, 1, 0.66)

    # lianes
    nli = 70 if not bas else 24
    for i in range(nli):
        br, a = bouts[i % len(bouts)]
        p = C.sur(br, rng.uniform(0.35, 0.98))[0] + V(0, 0, -2)
        L = min(rng.uniform(40, 150), p.z - 6)
        if i % 9 == 0:
            L = p.z - 5
            m.point("liane", p, longueur=round(L, 1))
        seg = 8 if not bas else 4
        pts = [p + V(math.sin(k * 0.9 + i) * 1.8 * k / seg, math.cos(k * 0.7 + i) * 1.8 * k / seg, -L * k / seg) for k in range(seg + 1)]
        A.tube(pts, C.rayons(seg + 1, 0.85, 0.35), 3)
        for k in range(3 if not bas else 0):
            q = C.sur(pts, rng.uniform(0.1, 0.95))[0]
            B.feuille(q, polaire(rng.uniform(0, TAU), 1, -0.7), UP, 6, 2.0, 0.2, double=True)

    # orchidées en grappes sur le tronc, les plateaux et les consoles
    for i in range(120 if not bas else 45):
        z = 12 + (i * 37.7) % 330
        a = i * 2.39996
        c = polaire(a, r_tronc(z) * 1.08, z)
        for q in range(3):
            p = c + polaire(a, 1.0, q * 2.2 - 2) + polaire(a + 1.57, rng.uniform(-2.5, 2.5))
            for k in range(5):
                an = k * TAU / 5
                d = polaire(a + 1.57, math.cos(an)) + V(0, 0, math.sin(an)) + polaire(a, 0.5)
                F.feuille(p, d, polaire(a), 2.6, 0.95, 0.2, double=False)
        if i % 5 == 0:
            G.roche(c + polaire(a, 2.0, -3), 0.9, 0.9, 1.5, rng, 0, 0.1)


MODELES = [
    ("ceiba_mere", ceiba, ["jungle", "foret_nuages"],
     "Arbre géant de la jungle. Contreforts (arches praticables), étages 2 (z=178) et 3 (z=330), rampes en hélice "
     "(collisions avec pente), lianes (points liane). Wood = planchers, Glow = lanternes et foyer."),
]


def apercu(nom, f, fichier, cam, ciel, sable, perso):
    C.vider()
    C.scene_rendu(ciel=ciel, elev=36, azim=40)
    C.sol(sable)
    m = C.Modele(nom, 1, 0)
    f(m)
    m.poser()
    C.instancier(m)
    # silhouettes de 5 studs pour l'échelle
    s = C.Piece("Perso", (200, 40, 40), False)
    for p in perso:
        s.boite(V(*p) + V(0, 0, 2.5), (2, 1, 5))
    C.objet("Perso", s, None)
    C.camera(*cam)
    C.rendre(os.path.join(C.PREV, fichier))


def main():
    for nom, f, biomes, notes in MODELES:
        if C.choisi(nom) and not C.flag("--no-export"):
            C.livrer(f, nom, biomes, notes, geant=True)
    if C.flag("--no-render"):
        return
    if C.choisi("ceiba_mere"):
        apercu("ceiba_mere", ceiba, "steppe_desert_ceiba.png", ((0, 0, 215), 960, 0, 7, 55), (165, 195, 205), (92, 108, 68), [(40, -150, 0)])
        apercu("ceiba_mere", ceiba, "steppe_desert_ceiba_pied.png", ((0, 0, 85), 370, 8, 14, 40), (165, 195, 205), (92, 108, 68),
               [(20, -112, 0), (58, -90, 0)])


if __name__ == "__main__":
    main()
