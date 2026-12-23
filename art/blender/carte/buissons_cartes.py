"""Buissons « premier plan » en CARTES de feuilles transparentes (meme technique qu'arbres_premium, memes outils).

Usage (racine du depot, sans Blender) :  python art/blender/carte/buissons_cartes.py houx,bruyere,eglantier
Sorties : art/preview/premium/nature_premium/bc_<nom>.png (4 vues), art/export/premium/nature_premium/bc_<nom>.glb
Pieces : Tige, Feuilles_ombre, Feuilles_milieu, Feuilles_lumiere, Fleurs (gris par sommet + planche_buissons.png).
Repere : Z haut, 1 stud, pied en (0,0,0) ; ecrire_glb retourne l'avant a +Z comme le brief_villes.
"""
import math
import os
import sys
import time

import numpy as np
from PIL import Image

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(ICI, "..", "arbres_premium"))
import apercu  # noqa: E402
sys.path.insert(0, ICI)
import arbres_gen_snapshot as G  # noqa: E402  (copie figee d'arbres_gen.py du 23/12 : l'original evolue)

RACINE = os.path.abspath(os.path.join(ICI, "..", "..", ".."))
OUT = os.path.join(RACINE, "art", "export", "premium", "nature_premium")
PREV = os.path.join(RACINE, "art", "preview", "premium", "nature_premium")
TEX = os.path.join(OUT, "planche_buissons.png")
unit, croix, HAUT = G.unit, G.croix, G.HAUT

HOUX = [(c, 0) for c in range(4)]
COMP = [(c, 1) for c in range(4)]
NEED = [(0, 2), (1, 2)]
EPIS = [(2, 2), (3, 2)]
BAIE = [(0, 3), (1, 3)]
FLEUR = [(2, 3), (3, 3)]


def carte(a, role, g, c, y, nf, L, cell, nl=None, haut_clair=1.10, bas_sombre=0.80, ratio=1.0):
    """Quadrilatere centre en c : y = vers la pointe, nf = face visible, cell = (colonne, ligne) de la planche 4 x 4."""
    y = unit(y)
    x = unit(croix(y, nf))
    nf = croix(x, y)
    nl = unit(nf if nl is None else nl)
    p = a[role]
    col, lig = cell
    q = []
    for sx, sy in ((-0.5, -0.5), (0.5, -0.5), (0.5, 0.5), (-0.5, 0.5)):
        q.append(p.sommet(c + (x * sx * ratio + y * sy) * L, nl, min(1.0, g * (bas_sombre if sy < 0 else haut_clair)), ((col + sx + 0.5) / 4, (lig + 0.5 - sy) / 4)))
    p.tri(q[0], q[1], q[2])
    p.tri(q[0], q[2], q[3])


def couvrir(a, T, n_total, L, cells, rng, biais=0.0, fiabilite=0.75):
    """Cartes sur l'enveloppe de chaque touffe (dessus et pourtour denses, dessous clairsemé), role selon la clarte."""
    aire = sum(t.aire() for t in T)
    zmin, zmax = min(t.c[2] for t in T), max(t.c[2] for t in T)
    for t in T:
        n = max(6, round(n_total * t.aire() / aire))
        for d in G.rosettes(n, rng):
            nm = t.normale(d)
            c = t.point(d, rng.uniform(0.60, 0.95) if rng.random() < fiabilite else rng.uniform(0.95, 1.10))
            dehors = unit((c - t.c) * [1, 1, 0.1])
            y = unit(dehors * 0.8 + HAUT * (0.55 if d[2] > 0 else -0.45) + rng.normal(0, 0.22, 3))
            nf = unit(nm * 1.0 + dehors * 0.55 + rng.normal(0, 0.24, 3))
            role, g = G.role(G.clarte(t, d, rng, zmin, zmax) + biais)
            ll = L * (rng.uniform(0.82, 1.05) if rng.random() < 0.7 else rng.uniform(1.1, 1.32))
            nl = unit(0.50 * nm + 0.50 * HAUT + 0.12 * nf)
            carte(a, role, g, c, y, nf, ll, cells[rng.integers(0, len(cells))], nl)


def coeur_forme(piece, t, rng, k=0.72):
    m, dec = 11, rng.random() * 6.28
    haut = piece.sommet(t.c + HAUT * t.e * 0.42, HAUT, 0.86)
    an = []
    for i in range(2 * m):
        ang = dec + math.pi * i / m
        q = k * (1.12 if i % 2 == 0 else 0.74) * rng.uniform(0.9, 1.1)
        d = (q * math.cos(ang), q * math.sin(ang), -0.35 + rng.uniform(-0.12, 0.12))
        an.append(piece.sommet(t.point(d), unit(t.normale(d) + HAUT * 0.4), 0.72 if i % 2 == 0 else 0.60))
    for i in range(2 * m):
        piece.tri(haut, an[i], an[(i + 1) % (2 * m)])


def coeur(a, t, rng, k):
    """Masse d'ombre dentelee ; ses sommets pointent un coin opaque de la planche (une piece = tous les sommets avec UV)."""
    p = a["Feuilles_ombre"]
    n0 = len(p.P)
    coeur_forme(p, t, rng, k)
    p.UV.extend([(0.9985, 0.9985)] * (len(p.P) - n0))


def tige(a, pts, rayons, rng, cotes=5, gris=0.9):
    G.tube(a["Tige"], pts, rayons, cotes, rng, gris=gris, bout=False)


# ------------------------------------------------------------------------------------------------ especes
def houx(graine=1, R=2.8, H=5.6):
    rng = np.random.default_rng(graine)
    a = G.Arbre(f"Buisson_houx_{graine:02d}")
    a0 = rng.random() * 6.28
    for i in range(4):
        ang = a0 + 6.283 * i / 4 + rng.uniform(-0.3, 0.3)
        d = np.array([math.cos(ang), math.sin(ang), 0.0])
        pts = G.courbe([d * R * 0.08 + [0, 0, -0.25], d * R * 0.16 + HAUT * H * 0.25, d * R * 0.26 + HAUT * H * 0.5], 3)
        tige(a, pts, [R * 0.08, R * 0.06, R * 0.045, R * 0.03], rng)
    T = []
    for i in range(5):
        ang = a0 + 6.283 * (i + 0.5) / 5 + rng.uniform(-0.2, 0.2)
        d = np.array([math.cos(ang), math.sin(ang), 0.0])
        T.append(G.Touffe(d * R * 0.50 + HAUT * H * rng.uniform(0.40, 0.52), R * 0.58, R * 0.40, lacet=rng.random() * 6.28))
    T.append(G.Touffe(HAUT * H * 0.70, R * 0.52, R * 0.36))
    for i in range(3):
        ang = a0 + 6.283 * i / 3 + 0.7
        d = np.array([math.cos(ang), math.sin(ang), 0.0])
        T.append(G.Touffe(d * R * 0.82 + HAUT * H * 0.20, R * 0.40, R * 0.28))
    for t in T:
        coeur(a, t, rng, 0.62)
    couvrir(a, T, 110, R * 0.92, HOUX, rng, biais=0.16)
    for i in range(11):  # grappes de baies, sur le pourtour des touffes
        t = T[int(rng.integers(0, len(T)))]
        d = G.rosettes(1, rng)[0]
        d = (math.cos(rng.uniform(0, 6.28)) * 0.9, math.sin(rng.uniform(0, 6.28)) * 0.9, rng.uniform(-0.1, 0.5))
        c = t.point(d, 1.12)
        dehors = unit((c - t.c) * [1, 1, 0.1])
        carte(a, "Fleurs", 0.95, c, dehors * 0.4 - HAUT * 0.3 + HAUT * 0.1, dehors + HAUT * 0.4, R * 0.78, BAIE[int(rng.integers(0, 2))])
    return a


def bruyere(graine=1, R=1.5, H=3.0):
    rng = np.random.default_rng(graine)
    a = G.Arbre(f"BuissonC_bruyere_{graine:02d}")
    t = G.Touffe([0, 0, H * 0.34], R * 0.95, H * 0.62)
    coeur(a, t, rng, 0.45)
    for i in range(26):  # tiges fines
        ang = rng.uniform(0, 6.28)
        r0 = R * 0.7 * math.sqrt(rng.random())
        d = np.array([math.cos(ang), math.sin(ang), 0.0])
        tige(a, [d * r0 * 0.5 + [0, 0, -0.15], d * r0 + HAUT * H * rng.uniform(0.55, 0.85)], [R * 0.02, R * 0.012], rng, cotes=3)
    zmin, zmax = t.c[2], t.c[2]
    # aiguilles (feuillage) puis epis de fleurs, sur toute la calotte
    for kind, n, L, cells in (("f", 46, R * 1.05, NEED), ("e", 100, R * 0.82, EPIS)):
        for d in G.rosettes(n, rng):
            if d[2] < 0.05:
                continue
            nm = t.normale(d)
            c = t.point(d, rng.uniform(0.82, 1.02))
            dehors = unit((c - t.c) * [1, 1, 0.1])
            y = unit(nm * 0.7 + HAUT * 0.5 + rng.normal(0, 0.18, 3))
            nf = unit(dehors + HAUT * 0.5 + rng.normal(0, 0.2, 3))
            if kind == "f":
                role, g = G.role(G.clarte(t, d, rng, zmin - 1, zmax + 1))
            else:
                role, g = "Fleurs", rng.uniform(0.88, 1.0)
            carte(a, role, g, c, y, nf, L * rng.uniform(0.8, 1.15), cells[rng.integers(0, len(cells))], unit(nm + HAUT * 0.5), ratio=0.9 if kind == "e" else 1.0)
    return a


def eglantier(graine=1, R=2.7, H=5.3):
    rng = np.random.default_rng(graine)
    a = G.Arbre(f"BuissonC_eglantier_{graine:02d}")
    nc = 6
    a0 = rng.random() * 6.28
    cannes = []
    for i in range(nc):
        ang = a0 + 6.283 * i / nc + rng.uniform(-0.25, 0.25)
        d = np.array([math.cos(ang), math.sin(ang), 0.0])
        k = rng.uniform(0.85, 1.1)
        h = rng.uniform(0.82, 1.0)
        P = G.courbe([d * R * 0.05 + [0, 0, -0.25], d * R * 0.22 + HAUT * H * 0.40, d * R * 0.46 * k + HAUT * H * h, d * R * 0.80 * k + HAUT * H * h * 0.78, d * R * 1.04 * k + HAUT * H * h * 0.40], 8)
        rr = [R * (0.050 - 0.040 * (j / 8) ** 0.8) for j in range(9)]
        tige(a, P, rr, rng, cotes=5, gris=0.88)
        cannes.append((d, P))
    zr = (0, H)
    for d, P in cannes:
        side = unit(croix(d, HAUT))
        for j in range(2, 9):
            tg = unit(P[j] - P[j - 1])
            for s in ((-1, 1) if j % 2 == 0 else (1, -1)):
                dehors = unit(side * s * 0.8 + d * 0.5 + HAUT * 0.25)
                c = P[j] + dehors * R * 0.30 + HAUT * R * 0.06
                y = unit(dehors + HAUT * 0.35 + rng.normal(0, 0.15, 3))
                nf = unit(HAUT * 0.9 + dehors * 0.3 + rng.normal(0, 0.15, 3))
                s_ = (c[2] - zr[0]) / (zr[1] - zr[0])
                role, g = G.role(0.42 + 0.50 * s_ + rng.uniform(-0.14, 0.14))
                carte(a, role, g, c, y, nf, R * 0.82 * rng.uniform(0.85, 1.15), COMP[rng.integers(0, 4)], unit(HAUT + dehors * 0.4))
    # touffe basse de feuilles + fleurs + baies
    for i in range(10):
        d, P = cannes[int(rng.integers(0, nc))]
        j = int(rng.integers(3, 9))
        side = unit(croix(d, HAUT))
        c = P[j] + d * R * 0.38 + HAUT * R * 0.22 + side * rng.uniform(-0.3, 0.3)
        carte(a, "Fleurs", rng.uniform(0.9, 1.0), c, HAUT * 0.5 + d * 0.4 + rng.normal(0, 0.1, 3), unit(HAUT * 0.7 + d * 0.8 + [0, -0.5, 0]), R * 0.44 * rng.uniform(0.85, 1.1), FLEUR[rng.integers(0, 2)])
    for i in range(3):
        d, P = cannes[int(rng.integers(0, nc))]
        c = P[7] - HAUT * R * 0.14
        carte(a, "Fleurs", 0.9, c, -HAUT * 0.8 + d * 0.3, unit(d + HAUT * 0.5), R * 0.40, BAIE[rng.integers(0, 2)])
    for i in range(5):  # feuillage bas
        ang = rng.uniform(0, 6.28)
        d = np.array([math.cos(ang), math.sin(ang), 0.0])
        c = d * R * rng.uniform(0.2, 0.7) + HAUT * H * rng.uniform(0.10, 0.30)
        role, g = G.role(rng.uniform(0.10, 0.40))
        carte(a, role, g, c, d * 0.7 + HAUT * 0.6, unit(HAUT + d * 0.4), R * 0.75, COMP[rng.integers(0, 4)], unit(HAUT + d * 0.3))
    return a


def rocher(graine=1):
    import json
    d = json.load(open(os.path.join(OUT, "_dump_rocher_gros.json"), encoding="utf-8"))
    a = G.Arbre(d["nom"])
    for role, tris in d["tris"].items():
        p = a[role]
        for t in tris:
            P = [np.array(v, float) for v in t[:3]]
            n = unit(croix(P[1] - P[0], P[2] - P[0]))
            g = t[3]
            q = [p.sommet(v, n, g) for v in P]
            p.tri(*q)
    return a


ESP = {
    "rocher_gros": dict(fn=rocher, tex=False, ok=0.30, vue=40.0, vue2=80.0, pal=dict(Pierre=[150, 146, 138], Mousse=[96, 138, 58])),
    "houx": dict(fn=houx, vue=9.5, oeil=2.9,
                 pal=dict(Tige=[92, 72, 56], Feuilles_ombre=[22, 62, 40], Feuilles_milieu=[44, 100, 54], Feuilles_lumiere=[92, 146, 70], Fleurs=[206, 44, 44])),
    "bruyere": dict(fn=bruyere, vue=5.0, oeil=1.6,
                    pal=dict(Tige=[92, 70, 56], Feuilles_ombre=[56, 84, 50], Feuilles_milieu=[86, 120, 60], Feuilles_lumiere=[130, 160, 78], Fleurs=[176, 104, 196])),
    "eglantier": dict(fn=eglantier, vue=9.5, oeil=2.9,
                      pal=dict(Tige=[110, 66, 54], Feuilles_ombre=[38, 88, 48], Feuilles_milieu=[72, 128, 58], Feuilles_lumiere=[126, 170, 80], Fleurs=[240, 140, 176])),
}


def coin_opaque():
    im = Image.open(TEX).convert("RGBA")
    a = np.array(im)
    if a[-4, -4, 3] < 255:
        a[-14:, -14:] = (255, 255, 255, 255)
        Image.fromarray(a).save(TEX)


def pilote(nom, graine=1):
    E = ESP[nom]
    if E.get('tex', True):
        coin_opaque()
    t0 = time.time()
    a = E["fn"](graine)
    print(nom, a.tris(), "total", sum(a.tris().values()), round(time.time() - t0, 1), "s")
    pal = E["pal"]
    W, H = 600, 560
    base = dict(W=W, H=H, texture=TEX if E.get("tex", True) else None, ss=2, dist=40.0, oeil=E.get("ok", 0.2) * E["vue"], horizon=0.60)
    ims = [apercu.rendre([(a, (0, 0), 0, pal)], vue=E["vue"], **base),
           apercu.rendre([(a, (0, 0), 55, pal)], vue=E["vue"], **base),
           apercu.rendre([(a, (0, 0), 20, pal)], vue=E.get("vue2", 24.0), joueur=(-4.5, 0), **{**base, "oeil": E.get("ok", 0.2) * E.get("vue2", 24.0)})]
    old = apercu.SOLEIL
    apercu.SOLEIL = [v / math.sqrt(0.30**2 + 0.85**2 + 0.40**2) for v in (0.30, 0.85, 0.40)]
    ims.append(apercu.rendre([(a, (0, 0), 20, pal)], vue=E["vue"], soleil=2.6, ambiant=0.55, **base))
    apercu.SOLEIL = old
    g = Image.new("RGB", (W * 2, H * 2))
    for i, im in enumerate(ims):
        g.paste(im, ((i % 2) * W, (i // 2) * H))
    os.makedirs(PREV, exist_ok=True)
    g.save(os.path.join(PREV, f"bc_{nom}.png"))
    G.ecrire_glb(os.path.join(OUT, f"bc_{nom}.glb"), [(a, (0, 0))], TEX if E.get("tex", True) else None)
    return a


if __name__ == "__main__":
    for n in (sys.argv[1] if len(sys.argv) > 1 else "houx,bruyere,eglantier").split(","):
        pilote(n)
