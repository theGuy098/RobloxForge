"""Les quinze bâtiments publics de la famille `ville`. Même contrat que villes_immeubles.py, une silhouette propre à chacun."""
import math

from villes_geo import B, Fr, cross, lathe, mix, mul, slope
from villes_immeubles import (ETAGE, ETALS, FER, LUEUR, OR, RDC, VERRE, auvent, baie, balcon, bandeau, cadre, chaine, cheminee, clocheton, comble, enseigne,
                              epi, etage, fenetre, galerie, lanterne, lanterneau, losange, lucarne, medaillon, mur, palette, pignon_mur, porte, rdc,
                              tonneaux, touffe, tourelle, treuil)

BANNIERE = (176, 48, 58)


# ------------------------------------------------------------------------------------------------ outils
class Decale:
    """Vue du constructeur décalée en x : réutilise un élément centré à un autre endroit."""

    def __init__(self, b, dx):
        self._b, self._dx = b, dx

    def __getattr__(self, k):
        return getattr(self._b, k)

    def poly(self, part, pts, cols, pr=None, dbl=False):
        self._b.poly(part, [(p[0] + self._dx, p[1], p[2]) for p in pts], cols, pr, dbl)


def quatre(b, x0, x1, y0, y1, z):
    """Repères des quatre faces d'un volume, centrés : f(açade), k (arrière), l, r."""
    mx, my = (x0 + x1) / 2, (y0 + y1) / 2
    return {"f": Fr(b, (mx, y0, z), (1, 0, 0), (0, -1, 0)), "k": Fr(b, (mx, y1, z), (-1, 0, 0), (0, 1, 0)),
            "l": Fr(b, (x0, my, z), (0, -1, 0), (-1, 0, 0)), "r": Fr(b, (x1, my, z), (0, 1, 0), (1, 0, 0))}


def rayon(b, cx, cy, r, a, z=0.0):
    """Repère posé sur un cylindre, normale à l'angle a."""
    n = (math.cos(a), math.sin(a), 0)
    return Fr(b, (cx + n[0] * r, cy + n[1] * r, z), cross((0, 0, 1), n), n)


def vol(b, x0, x1, y0, y1, z0, z1, col, faces="fklr", pr=1, socle=None):
    F = quatre(b, x0, x1, y0, y1, z0)
    for k in faces:
        w = x1 - x0 if k in "fk" else y1 - y0
        mur(F[k], -w / 2, w / 2, 0, z1 - z0, col, pr=pr, cols=2, pied=0.86 if z0 < 1 else 1.0)
        if socle and not b.lo:
            F[k].box(-w / 2, w / 2, 0, 1.2, 0, 0.4, socle, "blrd")
    return F


def rang(F, w, n, v, ww, hh, S, haut="arc", simple=False, prio=5):
    for k in range(n):
        fenetre(F, -w / 2 + w * (k + 0.5) / n, v, ww, hh, S, haut, simple=simple, prio=prio)


def toit2(b, x0, x1, y0, y1, z, h, axe, S, over=1.4, pignons=True, rangs=5, pr=1, nus=""):
    """Toit à deux pans ; axe du faîte 'x' ou 'y'. nus : bouts sans débord ('-', '+')."""
    col = S["toit"]
    over = 0.2 if b.lo else over
    d = over * 0.7
    if axe == "x":
        a, m = (y1 - y0) / 2, (y0 + y1) / 2
        u0, u1, e = x0 - (0 if "-" in nus else over), x1 + (0 if "+" in nus else over), -d * h / a
        slope(b, [(u0, y0 - d, z + e), (u1, y0 - d, z + e), (u1, m, z + h), (u0, m, z + h)], col, rangs, 3, pr=pr)
        slope(b, [(u1, y1 + d, z + e), (u0, y1 + d, z + e), (u0, m, z + h), (u1, m, z + h)], col, rangs, 2, pr=pr)
        G = [(Fr(b, (x0, m, z), (0, -1, 0), (-1, 0, 0)), "-"), (Fr(b, (x1, m, z), (0, 1, 0), (1, 0, 0)), "+")]
        T = Fr(b, ((u0 + u1) / 2, m - 0.45, 0), (1, 0, 0), (0, -1, 0))
    else:
        a, m = (x1 - x0) / 2, (x0 + x1) / 2
        u0, u1, e = y0 - (0 if "-" in nus else over), y1 + (0 if "+" in nus else over), -d * h / a
        slope(b, [(x0 - d, u1, z + e), (x0 - d, u0, z + e), (m, u0, z + h), (m, u1, z + h)], col, rangs, 2, pr=pr)
        slope(b, [(x1 + d, u0, z + e), (x1 + d, u1, z + e), (m, u1, z + h), (m, u0, z + h)], col, rangs, 2, pr=pr)
        G = [(Fr(b, (m, y0, z), (1, 0, 0), (0, -1, 0)), "-"), (Fr(b, (m, y1, z), (-1, 0, 0), (0, 1, 0)), "+")]
        T = Fr(b, (m - 0.45, (u0 + u1) / 2, 0), (0, -1, 0), (-1, 0, 0))
    if not b.lo:
        T.box(-(u1 - u0) / 2, (u1 - u0) / 2, z + h - 0.1, z + h + 0.5, -0.9, 0, mul(col, 0.8), "d", "Toit")
    rive = S["bois"] if S["st"] in ("colombage", "forge") else S["garni"]
    for g, s in G:
        if pignons:
            g.shape([(-a, 0), (a, 0), (0, h)], 0, [S["mur2"], S["mur2"], mul(S["mur2"], 0.86)], pr=pr + 1)
        if s not in nus and not b.lo:
            g.bar(0, h - 0.35, -a - d, e - 0.35, 0.9, over - 0.5, over + 0.3, rive, under="force", dos=True)
            g.bar(a + d, e - 0.35, 0, h - 0.35, 0.9, over - 0.5, over + 0.3, rive, under="force", dos=True)
    return G[0][0], G[1][0]


def colonne(b, x, y, z0, z1, r, S, cotes=6):
    if b.lo:
        Fr(b, (x, y - r, 0), (1, 0, 0), (0, -1, 0)).quad(-r, r, z0, z1, 0, S["garni"], pr=6)
        return
    c = S["garni"]
    lathe(b, "Murs", x, y, [(r * 1.35, z0), (r * 1.3, z0 + 0.7), (r, z0 + 0.8), (r * 0.86, z1 - 1.0), (r * 1.4, z1 - 0.1)], [mul(c, 0.86), c, c, mul(c, 1.03)], cotes)


def fronton(F, u0, u1, v, h, S, n=1.0, pr=3, emblem=None):
    """Fronton triangulaire en relief."""
    m, b, P = (u0 + u1) / 2, F.b, F.p
    F.shape([(u0, v), (u1, v), (m, v + h)], n, [S["garni"], S["garni"], mul(S["garni"], 0.92)], pr=pr)
    for p, q in (((u1, v), (m, v + h)), ((m, v + h), (u0, v))):
        b.poly("Toit", [P(*p, n), P(*p, -1.0), P(*q, -1.0), P(*q, n)], S["toit"], pr + 1)
    if not b.lo:
        F.shape([(u0 + 1.8, v + 0.6), (u1 - 1.8, v + 0.6), (m, v + h - 1.0)], n + 0.12, mul(S["accent"], 0.95))
        if emblem:
            medaillon(F.at(0, 0, n + 0.1), m, v + h * 0.36, h * 0.24, S, emblem)


def cadran(F, u, v, r, S):
    b = F.b
    o = [(u + math.cos(k * math.pi / 5) * r, v + math.sin(k * math.pi / 5) * r) for k in range(10)]
    if b.lo:
        F.shape([o[k] for k in (0, 2, 4, 5, 7, 9)], 0.5, (250, 240, 214), pr=4)
        return
    F.shape([(u + (x - u) * 1.2, v + (y - v) * 1.2) for x, y in o], 0.3, OR)
    F.shape(o, 0.42, (252, 244, 222))
    for k in range(12):
        a = k * math.tau / 12
        x, y = u + math.cos(a) * r * 0.82, v + math.sin(a) * r * 0.82
        F.quad(x - 0.16, x + 0.16, y - 0.16, y + 0.16, 0.5, FER)
    F.bar(u, v, u + r * 0.34, v + r * 0.42, 0.34, 0.42, 0.56, FER, under=False)
    F.bar(u, v, u - r * 0.05, v + r * 0.74, 0.24, 0.42, 0.6, FER, under=False)


def banniere(F, u, v, l, h, col):
    if F.b.lo:
        F.quad(u - l / 2, u + l / 2, v - h, v, 0.5, col, pr=6)
        return
    F.box(u - l / 2 - 0.3, u + l / 2 + 0.3, v, v + 0.3, 0, 0.9, OR, "bd")
    F.shape([(u - l / 2, v), (u - l / 2, v - h + l * 0.45), (u, v - h), (u + l / 2, v - h + l * 0.45), (u + l / 2, v)], 0.6, col, dbl=True)
    losange(F, u, v - h * 0.42, l * 0.26, 1.5, 0.68, OR)


def creneaux(b, x0, x1, y0, y1, z, col, h=2.2, pas=3.2, faces="fklr"):
    F = quatre(b, x0, x1, y0, y1, z)
    for k in faces:
        w = x1 - x0 if k in "fk" else y1 - y0
        G = F[k]
        G.box(-w / 2 - 0.7, w / 2 + 0.7, -1.2, 1.0, -0.6, 0.7, col, "lrd" if b.lo else "lr", pr=3)
        if b.lo:
            continue
        n = max(2, round(w / pas))
        for i in range(n):
            u = -w / 2 + w * (i + 0.5) / n
            G.box(u - w / n * 0.29, u + w / n * 0.29, 1.0, 1.0 + h, -0.6, 0.7, mul(col, 1.04), "d")


def arche(F, u, w, h, col, fond, n=0.7, haut="cintre", pr=2):
    """Grande ouverture : fond peint, encadrement en relief."""
    G = F.at(u)
    if F.b.lo:
        G.quad(-w / 2, w / 2, 0, h, 0.45, fond, pr=pr)
        return
    pts = baie(w, h, haut)
    G.shape(pts[::-1], 0.1, fond)
    cadre(G, pts, 1.0, n, col)


def degres(b, x0, x1, y, prof, n, S):
    """Emmarchement devant la façade (y = bord avant du volume)."""
    F = Fr(b, ((x0 + x1) / 2, y, 0), (1, 0, 0), (0, -1, 0))
    for k in range(n):
        F.box(-(x1 - x0) / 2 - (n - k) * 0.5, (x1 - x0) / 2 + (n - k) * 0.5, 0.5 * k, 0.5 * (k + 1), 0, prof * (n - k) / n, mul(S["pierre"], 1.0 + 0.04 * k), "bd", pr=5 if k == 0 else None)


def dome(b, x, y, z, r, h, S, cotes=10, pr=1, fleuron=True):
    prof = [(r, z), (r * 0.94, z + h * 0.34), (r * 0.72, z + h * 0.68), (r * 0.38, z + h * 0.92), (0.0, z + h)]
    if b.lo:
        prof, cotes = [prof[0], prof[2], prof[4]], 6
    lathe(b, "Toit", x, y, prof, S["toit"], cotes, jit=0.07, pr=pr)
    if fleuron and not b.lo:
        lathe(b, "Murs", x, y, [(r * 0.2, z + h * 0.93), (r * 0.2, z + h + r * 0.24)], S["garni"], 6)
        lathe(b, "Toit", x, y, [(r * 0.28, z + h + r * 0.24), (0, z + h + r * 0.55)], OR, 6)
        epi(b, x, y, z + h + r * 0.5, 3.0)


# ------------------------------------------------------------------------------------------------ les quinze
def mairie(b, S, sp):
    y0, H, n = -16, RDC + 2 * ETAGE, 5
    pas = 44 / n
    F = vol(b, -22, 22, y0 + 4, 16, 0, H, S["mur"], "klr", socle=mul(S["base"], 0.8))
    G = quatre(b, -22, 22, y0, 16, 0)["f"]
    R = G.at(0, 0, -4)
    mur(R, -22, 22, 0, RDC, mul(S["base"], 0.7), pr=2)
    for i in range(n):  # galerie d'arcades au rez-de-chaussée
        u, a = -22 + pas * (i + 0.5), pas / 2 - 1.1
        if i == 2:
            porte(R, u, S, 5.0, 8.4, "cintre", False)
        else:
            fenetre(R, u, 2.6, 3.4, 6.0, S, "cintre", simple=True)
        arc = [(-a, 5.8)] + [(-a * math.cos(t), 5.8 + a * math.sin(t)) for t in (0.52, 1.05, 1.57, 2.09, 2.62)] + [(a, 5.8)]
        A = G.at(u)
        for (p0, q0), (p1, q1) in zip(arc, arc[1:]):
            A.shape([(p0, q0), (p1, q1), (p1, RDC), (p0, RDC)], 0, S["base"], pr=5)
            b.poly("Murs", [A.p(p0, q0, 0), A.p(p0, q0, -1.4), A.p(p1, q1, -1.4), A.p(p1, q1, 0)], mul(S["base"], 0.7))
    for i in range(n + 1):
        u = -22 + pas * i
        a, e = max(-22, u - 1.1), min(22, u + 1.1)
        G.box(a, e, 0, 5.8, -1.4, 0, S["base"], "btd", pr=4)
        G.quad(a, e, 5.8, RDC, 0, S["base"], pr=5)
        if not b.lo:
            G.box(a, e, 5.2, 5.9, 0, 0.35, S["garni"], "b")
    b.poly("Murs", [(-22, y0, RDC - 0.3), (-22, y0 + 4, RDC - 0.3), (22, y0 + 4, RDC - 0.3), (22, y0, RDC - 0.3)], mul(S["base"], 0.5))
    for c, k in ((-1, "l"), (1, "r")):  # retours des étages au-dessus de la galerie
        Q = Fr(b, (c * 22, y0 + 2, 0), (0, c, 0), (c, 0, 0))
        Q.quad(-2, 2, RDC, H, 0, S["mur"], pr=3)
        Q.quad(-2, 2, 0, RDC, 0, S["base"], pr=3, dbl=True)
        for i in range(3):
            rang(F[k].at(0, RDC + (i - 1) * ETAGE if i else 0), 28, 3, 3.0, 3.2, 5.6, S, "arc", True, prio=7)
    for i in (1, 2):
        etage(G.at(0, RDC + (i - 1) * ETAGE), 44, S, dict(sp, travee=8.8, rythme="egal", n=3, grand="jumelles"), i, (2,))
        rang(F["k"].at(0, RDC + (i - 1) * ETAGE), 44, 5, 3.0, 3.2, 5.6, S, "arc", True, prio=8)
    G.box(-22, 22, H - 1.4, H - 0.3, 0, 1.0, S["garni"], "blrt")
    comble(b, -22, 22, y0, 16, H, 15, "croupes", S, segs=4)
    for u in (-15, 15):
        lucarne(G.at(0, H), u, 0.8, S, 0.9, 5.2, 4.2)
    # beffroi municipal au centre de la façade
    t0, t1, r = RDC, 60, 5.6
    h = t1 - t0
    T = quatre(b, -r, r, y0 - 0.8, y0 + 2 * r - 0.8, t0)
    for k in "fklr":
        v0 = 0 if k == "f" else 14
        mur(T[k], -r, r, v0, h, S["garni2"], pr=1)
        chaine(T[k], -r, v0 + 0.5, h, S["garni"], 1)
        chaine(T[k], r, v0 + 0.5, h, S["garni"], -1)
        T[k].box(-r - 1.1, r + 1.1, h - 0.6, h + 0.6, 0, 1.1, S["garni"], "blr")
        if k != "k":
            cadran(T[k], 0, h - 7, 3.6, S)
    fenetre(T["f"], 0, 3.0, 4.6, 7.0, S, "cintre", prio=4)
    fenetre(T["f"], 0, 14.0, 3.6, 6.0, S, "cintre", prio=5)
    fenetre(T["f"], 0, 25.5, 2.6, 6.4, S, "cintre", prio=6)
    balcon(T["f"], 9.6, dict(S, st="noble"), 3.0)
    cy = y0 + r - 0.8
    b.poly("Murs", [(-r - 1.1, y0 - 1.9, t1 + 0.62), (r + 1.1, y0 - 1.9, t1 + 0.62), (r + 1.1, y0 + 2 * r + 0.3, t1 + 0.62), (-r - 1.1, y0 + 2 * r + 0.3, t1 + 0.62)], S["garni"], 2)
    if not b.lo:  # chambre des cloches
        lathe(b, "Murs", 0, cy, [(4.6, t1 + 0.6), (4.6, t1 + 2.4), (3.4, t1 + 2.4), (3.4, t1 + 8.6)], [S["garni"], S["garni"], (62, 52, 56)], 8)
        lathe(b, "Toit", 0, cy, [(2.4, t1 + 3.4), (2.0, t1 + 5.6), (0.8, t1 + 7.0)], OR, 8)
        for k in range(8):
            rayon(b, 0, cy, 4.3, math.pi / 8 + k * math.pi / 4).box(-0.45, 0.45, t1 + 2.4, t1 + 8.6, -0.8, 0.1, S["garni"], "btd")
        prof = [(5.0, t1 + 8.4), (5.6, t1 + 9.0), (6.0, t1 + 11.4), (4.6, t1 + 14.6), (1.5, t1 + 16.4), (1.2, t1 + 19), (0, t1 + 24)]
        lathe(b, "Toit", 0, cy, prof, S["toit"], 8, jit=0.07)
    else:
        lathe(b, "Murs", 0, cy, [(4.6, t1), (4.6, t1 + 8.6)], mul(S["garni"], 0.8), 4, math.pi / 4, pr=3)
        lathe(b, "Toit", 0, cy, [(6.4, t1 + 8.4), (5.2, t1 + 14), (0, t1 + 24)], S["toit"], 4, math.pi / 4, pr=1)
    epi(b, 0, cy, t1 + 23.6, 5.0)
    for u in (-13.2, 13.2):
        banniere(G, u, RDC + ETAGE - 0.6, 2.6, 8.4, S["accent"])
    for x in (-17, 17):
        cheminee(b, x, 8, H + 4, H + 14, S)
    return 0


def halle(b, S, sp):
    X, Y, bois, zs = 22, 16, S["bois"], 11.5
    Fr(b, (0, -Y, 0), (1, 0, 0), (0, -1, 0)).box(-X, X, 0, 0.8, -2 * Y, 0, S["pierre"], "d", pr=2)
    for y in (-14, 14):  # poteaux et liens
        F = Fr(b, (0, y, 0), (1, 0, 0), (0, -1, 0))
        for k in range(6):
            x = -20 + 8 * k
            F.box(x - 0.8, x + 0.8, 0.8, 2.4, -0.8, 0.8, S["pierre"], "d")
            if b.lo:
                F.quad(x - 0.6, x + 0.6, 0.8, zs, 0, bois, pr=4, dbl=True)
            else:
                F.box(x - 0.6, x + 0.6, 2.4, zs, -0.6, 0.6, bois, "td")
            if k < 5 and not b.lo:
                F.bar(x, 7.0, x + 3.0, zs, 0.6, -0.3, 0.3, bois, under="force", dos=True)
                F.bar(x + 5.0, zs, x + 8, 7.0, 0.6, -0.3, 0.3, bois, under="force", dos=True)
        F.box(-X, X, zs - 0.2, zs + 1.2, -0.8, 0.8, bois, "t", pr=3)
    for s in (-1, 1):
        G = Fr(b, (s * 20, 0, 0), (0, s, 0), (s, 0, 0))
        for y in (-5, 5):
            if b.lo:
                G.quad(y - 0.6, y + 0.6, 0.8, zs, 0, bois, pr=5, dbl=True)
            else:
                G.box(y - 0.6, y + 0.6, 0.8, zs, -0.6, 0.6, bois, "td")
            G.bar(y, 7.0, y + 3, zs, 0.6, -0.3, 0.3, bois, under="force", dos=True)
            G.bar(y - 3, zs, y, 7.0, 0.6, -0.3, 0.3, bois, under="force", dos=True)
        G.box(-Y, Y, zs - 0.2, zs + 1.2, -0.8, 0.8, bois, "t", pr=4)
    b.poly("Murs", [(-X, -Y, zs + 1.0), (-X, Y, zs + 1.0), (X, Y, zs + 1.0), (X, -Y, zs + 1.0)], mul(bois, 0.55), 5)
    comble(b, -X, X, -Y, Y, zs + 1.2, 9.5, [(-2.0, -0.12), (8.0, 1.0)], S, segs=5)
    z = zs + 10.4
    F = vol(b, -13.6, 13.6, -7.6, 7.6, z - 1, z + 4.2, bois, pr=2)
    if not b.lo:
        for k, n, w in (("f", 9, 27), ("k", 9, 27), ("l", 5, 15), ("r", 5, 15)):
            for i in range(n):
                a = -w / 2 + w * (i + 0.12) / n
                F[k].quad(a, a + w / n * 0.76, 1.6, 4.4, 0.12, (LUEUR, mul(LUEUR, 0.75)), "Vitres")
    comble(b, -13.6, 13.6, -7.6, 7.6, z + 4.2, 10.5, [(-1.8, -0.1), (14, 1.0)], S, segs=3)
    clocheton(b, 0, 0, z + 13.6, S, 1.9, 4.6, 7.5)
    G = Fr(b, (0, -Y - 0.6, zs + 0.6), (1, 0, 0), (0, -1, 0))  # pignon d'entrée
    G.shape([(-5.6, 0), (5.6, 0), (0, 7.2)], 0, S["mur"], pr=3)
    toit2(b, -5.6, 5.6, -Y - 0.6, -Y + 8, zs + 0.6, 7.2, "y", S, 1.3, False, 3, 2, "+")
    medaillon(G, 0, 2.7, 1.7, S, "tavernier")
    for i, (x, y, m) in enumerate([(-16, -10, "fleuriste"), (-8, -10, "boulanger"), (8, -10, "poissonnier"), (16, -10, "apothicaire"), (-12, 4, "tisserand"), (12, 4, "cordonnier"), (0, 7, "cirier")]):
        E = Fr(b, (x, y, 0.8), (1, 0, 0), (0, -1, 0))  # étals : chacun son métier
        E.box(-2.6, 2.6, 0, 2.6, -2.4, 0, mul(bois, 1.3), "tdb" if b.lo else "td", pr=7)
        if b.lo:
            continue
        E.box(-2.9, 2.9, 2.6, 3.0, -2.7, 0.3, mul(bois, 1.55), "")
        for k in range(4):
            touffe(E, -2 + k * 1.33, 3.0, -0.9, 0.62, 0.9, mul(ETALS[m], 0.85 + 0.1 * k), True)
        if i < 4:
            auvent(E.at(0, 0, -2.6), -2.9, 2.9, 8.2, dict(S, accent=S["accent"] if i % 2 else S["accent2"]), 3.6, 1.4)
            for u in (-2.7, 2.7):
                E.box(u - 0.15, u + 0.15, 0, 7.0, 0.7, 1.0, bois, "td")
                E.box(u - 0.15, u + 0.15, 0, 8.2, -2.8, -2.5, bois, "td")
    return 0


def bibliotheque(b, S, sp):
    H = 24
    for c in (-1, 1):  # deux ailes à hautes verrières
        x0, x1 = sorted((c * 8, c * 24))
        k1 = "l" if c < 0 else "r"
        F = vol(b, x0, x1, -12, 14, 0, H, S["mur"], socle=S["base"])
        for k, w, n in (("f", 16, 3), ("k", 16, 3), (k1, 26, 4)):
            rang(F[k], w, n, 3.0, 2.8, 13.5, S, "ogive", b.q > 1 or k != "f", prio=5 if k == "f" else 7)
            bandeau(F[k], -w / 2, w / 2, H - 3.6, S["garni"], pr=6)
            for i in range(n + 1):  # contreforts
                u = -w / 2 + w * i / n
                F[k].box(max(-w / 2, u - 0.6), min(w / 2, u + 0.6), 0, H - 3.6, 0, 1.0, S["garni2"], "btd")
        comble(b, x0, x1, -12, 14, H, 13, "croupes", S, (c < 0, c > 0), segs=2)
        lucarne(F["f"].at(0, H), 0, 0.8, S, 0.9, 4.8, 4.0)
    r, z1 = 13.0, 34  # rotonde de lecture
    if b.lo:
        lathe(b, "Murs", 0, -2, [(r, 0), (r, z1)], S["mur2"], 6, 0, pr=1)
        for t in (-90, -30, -150):
            rayon(b, 0, -2, r * 0.87, math.radians(t)).quad(-2, 2, 14, 30, 0.6, mul(VERRE[0], 0.8), pr=4)
    else:
        lathe(b, "Murs", 0, -2, [(r + 0.5, 0), (r + 0.5, 1.6), (r, 1.6), (r, z1 - 1.5), (r + 1.2, z1), (r - 1, z1 + 0.1)], [S["base"], S["base"], S["mur2"], S["garni"], S["garni"]], 8)
        for k in range(8):
            G = rayon(b, 0, -2, r * math.cos(math.pi / 8), k * math.pi / 4)
            if k in (5, 6, 7):
                fenetre(G, 0, 15.5 if k == 6 else 13.0, 4.6, 15.0, S, "ogive")
            else:
                fenetre(G, 0, 25, 3.0, 6.0, S, "arc", simple=True)
            rayon(b, 0, -2, r, (k + 0.5) * math.pi / 4).box(-0.7, 0.7, 0, z1 - 1.4, -0.4, 0.7, S["garni"], "btd")
    dome(b, 0, -2, z1, r + 0.6, 15, S, 8)
    F = Fr(b, (0, -14.2, 0), (1, 0, 0), (0, -1, 0))  # portique
    porte(F, 0, S, 5.2, 9.0, "ogive", False)
    for x in (-6.4, -3.9, 3.9, 6.4):
        colonne(b, x, -16.4, 1.0, 11.0, 0.8, S)
    F.box(-7.8, 7.8, 11.0, 12.2, -2, 3.2, S["garni"], "b", pr=4)
    fronton(F, -7.8, 7.8, 12.2, 5.0, S, 3.2, 3, "libraire")
    degres(b, -7.6, 7.6, -14.2, 3.8, 2, S)
    return 0


def bains(b, S, sp):
    eau = (84, 178, 196)
    F = vol(b, -22, 22, -12, 18, 0, 15, S["mur"], socle=mul(S["accent2"], 0.9))
    for k, w in (("f", 44), ("k", 44), ("l", 30), ("r", 30)):  # frise de carreaux bleus
        G = F[k]
        G.quad(-w / 2, w / 2, 11.2, 13.4, 0.15, mix(eau, S["mur"], 0.15), pr=5)
        if not b.lo:
            n = int(w / 2.8)
            for i in range(n):
                losange(G, -w / 2 + w * (i + 0.5) / n, 12.3, 0.95, 0.9, 0.22, OR if i % 2 else (246, 240, 226))
        if k != "f":
            rang(G, w, 5 if w > 40 else 3, 3.6, 3.0, 5.6, S, "cintre", True, prio=7)
        G.box(-w / 2 - 0.8, w / 2 + 0.8, 15, 16.2, -1, 0.8, S["garni"], "blr", pr=4)
    b.poly("Toit", [(-22, -12, 15.8), (22, -12, 15.8), (22, 18, 15.8), (-22, 18, 15.8)], mul(S["pierre"], 0.95), 2)
    r = 11  # salle chaude : comble octogonal bas à lanterne, deux pavillons devant
    if b.lo:
        lathe(b, "Murs", 0, 4, [(r, 15), (r, 22)], S["mur2"], 6, pr=2)
    else:
        lathe(b, "Murs", 0, 4, [(r, 15), (r, 21.5), (r + 0.9, 22.4)], [S["mur2"], S["garni"]], 8)
        for k in range(8):
            G = rayon(b, 0, 4, r * math.cos(math.pi / 8), k * math.pi / 4, 15)
            for u in (-1.9, 1.9):
                fenetre(G, u, 1.6, 2.2, 3.6, S, "cintre", simple=True)
    if b.lo:
        lathe(b, "Toit", 0, 4, [(r + 1.6, 22), (3.4, 30), (0, 38)], S["toit"], 6, pr=1)
    else:
        lathe(b, "Toit", 0, 4, [(r + 1.6, 22), (8.6, 24.8), (8.4, 25.4), (5.6, 27.8), (5.4, 28.4), (3.0, 30.2)], [S["toit"], mul(S["toit"], 0.7), S["toit"], mul(S["toit"], 0.7), S["toit"]], 8, jit=0.08)
        lathe(b, "Murs", 0, 4, [(3.0, 30), (3.0, 31.0), (2.2, 31.0), (2.2, 34.2)], [S["garni"], S["garni"], eau], 8)
        for k in range(8):
            rayon(b, 0, 4, 2.8, (k + 0.5) * math.pi / 4, 31).box(-0.25, 0.25, 0, 3.2, -0.4, 0.05, S["garni"], "btd")
        lathe(b, "Toit", 0, 4, [(4.0, 34.0), (0, 38.4)], S["toit"], 8)
        for dx, dz, rr in ((3.2, 1.0, 1.1), (4.6, 2.8, 1.5), (5.4, 5.2, 1.1)):  # vapeur
            lathe(b, "Murs", dx, 4, [(0.0, 34 + dz - rr), (rr, 34 + dz), (0.0, 34 + dz + rr)], (244, 246, 248), 6)
    for x in (-15.5, 15.5):
        vol(b, x - 5.5, x + 5.5, -11.6, -0.6, 15, 19.5, S["mur2"], pr=3)
        comble(b, x - 5.5, x + 5.5, -11.6, -0.6, 19.5, 7.5, [(-1.2, -0.1), (9, 1.0)], S, segs=2, pr=2)
        epi(b, x, -6.1, 26.8, 2.6)
    P = F["f"]  # portique à colonnes et bassins
    porte(P, 0, S, 5.0, 8.4, "cintre", False)
    for u in (-17.5, -12.5, -7.5, 7.5, 12.5, 17.5):
        fenetre(P, u, 3.2, 3.0, 5.6, S, "cintre", simple=b.q > 0, prio=5)
    for x in (-10, -5, 5, 10):
        colonne(b, x, -16.2, 0.9, 10.4, 0.8, S)
    P.box(-12, 12, 10.4, 11.8, 0, 5.4, S["garni"], "b", pr=3)
    slope(b, [P.p(-12.4, 11.8, 5.9), P.p(12.4, 11.8, 5.9), P.p(12.4, 14.4, 0), P.p(-12.4, 14.4, 0)], S["toit"], 2, 3, pr=3)
    degres(b, -11, 11, -12, 5.6, 2, S)
    for c in (-1, 1):
        V = Fr(b, (c * 17.4, -15.6, 0), (1, 0, 0), (0, -1, 0))
        V.box(-3.6, 3.6, 0, 1.7, -2.2, 2.2, S["pierre"], "d", pr=6)
        if not b.lo:
            b.poly("Murs", [V.p(-3.0, 1.76, 1.7), V.p(3.0, 1.76, 1.7), V.p(3.0, 1.76, -1.7), V.p(-3.0, 1.76, -1.7)], [eau, eau, mul(eau, 1.2), mul(eau, 1.2)])
    cheminee(b, 16.5, 13.5, 15, 33, S, 2.2, 2, True)  # souche carrée de la chaufferie
    return 0


def theatre(b, S, sp):
    F = vol(b, -16, 16, -6, 22, 0, 26, S["mur"], socle=S["base"])
    for k in "lr":
        for v in (3.6, 14.6):
            rang(F[k], 28, 4, v, 3.0, 6.6, S, "cintre", True, prio=7)
        bandeau(F[k], -14, 14, 12.0, S["garni"], pr=6)
    rang(F["k"], 32, 4, 14.0, 3.0, 6.0, S, "cintre", True, prio=8)
    fenetre(F["k"], -10, 3, 3, 5, S, simple=True)
    F["k"].quad(-3.4, 3.4, 0, 9, 0.2, S["porte"])
    comble(b, -16, 16, -6, 22, 26, 13, "carene", S, segs=3)
    V = vol(b, -10, 10, 7, 21, 27, 46, S["mur2"], pr=2)  # cage de scène
    for k, w, n in (("f", 20, 3), ("l", 14, 2), ("r", 14, 2)):
        rang(V[k], w, n, 12.6, 2.6, 4.4, S, "cintre", True, prio=7)
        bandeau(V[k], -w / 2, w / 2, 18.0, S["garni"], n=0.9)
    comble(b, -10, 10, 7, 21, 46, 9, "cloche", S, segs=2)
    for x in (-2.8, 2.8):
        epi(b, x, 14, 54.8, 4.4)
    r, cy, n = 15.0, -6.0, 12 if not b.lo else 6  # rotonde d'entrée à colonnade

    def avant(t):
        return math.sin(t) < 0.1
    if b.lo:
        lathe(b, "Murs", 0, cy, [(r, 0), (r, 23)], S["mur"], n, 0, pr=1, keep=avant)
        lathe(b, "Murs", 0, cy, [(r + 1.6, 11), (r + 1.6, 12)], S["garni"], n, 0, keep=avant, pr=4)
        lathe(b, "Toit", 0, cy, [(r + 2, 23.2), (r * 0.7, 29), (0, 38.5)], S["toit"], n, 0, pr=1)
    else:
        lathe(b, "Murs", 0, cy, [(r, 0), (r, 12), (r, 23)], [S["base"], S["mur"]], n, 0, keep=avant)
        lathe(b, "Murs", 0, cy, [(r, 10.6), (r + 2.2, 10.8), (r + 2.2, 11.9), (r, 11.9)], S["garni"], n, 0, keep=avant)
        lathe(b, "Murs", 0, cy, [(r, 21.8), (r + 2.2, 22.0), (r + 2.2, 23.4), (r, 23.4)], S["garni"], n, 0, keep=avant)
        lathe(b, "Toit", 0, cy, [(r + 2.4, 23.2), (r * 0.72, 28.0), (r * 0.66, 31.0), (0, 38.5)], S["toit"], n, 0, jit=0.07)
    for k in range(n):
        a = (k + 0.5) * math.tau / n
        if not avant(a):
            continue
        G = rayon(b, 0, cy, r * math.cos(math.pi / n), a)
        if b.lo:
            G.quad(-3, 3, 13.6, 20.6, 0.5, mul(LUEUR, 0.9), pr=5)
            G.quad(-2.4, 2.4, 0, 8.4, 0.5, mul(S["porte"], 0.9), pr=5)
            continue
        if k in (n // 2, n - 1):
            medaillon(G, 0, 6.0, 2.2, S, "soleil")
        else:
            porte(G, 0, S, 4.2, 8.2, "cintre", False)
        fenetre(G, 0, 13.6, 4.4, 7.4, S, "cintre")
    if not b.lo:
        for k in range(n // 2, n + 1):
            t = k * math.tau / n
            colonne(b, math.cos(t) * (r + 1.2), cy + math.sin(t) * (r + 1.2), 11.9, 22.0, 0.75, S, 5)
        G = Fr(b, (0, cy - r * 0.985, 0), (1, 0, 0), (0, -1, 0))
        for s, dy in ((-1, 0.35), (1, -0.35)):  # masques de comédie et de tragédie
            M = G.at(s * 2.6, 26.2, 0.6)
            M.shape([(-1.9, 1.8), (-1.7, -0.7), (0, -2.3), (1.7, -0.7), (1.9, 1.8)], 0.6, OR if s < 0 else (246, 240, 226), dbl=True)
            for q in (-1, 1):
                M.shape([(q * 0.8 - 0.4, 0.5), (q * 0.8 + 0.4, 0.5), (q * 0.8, 1.1)], 0.7, FER)
            M.shape([(-0.9, -0.7 + dy), (0, -1.1 - dy), (0.9, -0.7 + dy), (0, -0.6 - dy)], 0.7, FER)
            M.box(-0.2, 0.2, -4.0, -1.6, 0, 0.5, OR, "bd")
    epi(b, 0, cy, 38.0, 5.0)
    for c in (-1, 1):
        banniere(Fr(b, (c * 12.2, cy - 10.4, 0), (1, 0, 0), (0, -1, 0)), 0, 21, 2.6, 9, BANNIERE)
    return 0


def entrepot(b, S, sp):
    X, Y, he, n = 16, 20, 10.0, 5
    H = RDC + (n - 1) * he
    F = vol(b, -X, X, -Y, Y, 0, H, S["mur"], socle=S["pierre"])
    for i in range(n):
        v = 0 if i == 0 else RDC + (i - 1) * he
        for k, w, m in (("f", 2 * X, 4), ("k", 2 * X, 4), ("l", 2 * Y, 5), ("r", 2 * Y, 5)):
            G = F[k].at(0, v)
            if i:
                bandeau(G, -w / 2, w / 2, 0, S["garni"], 0.7, 0.45, pr=7)
            if k == "f" and i:
                for u in (-13.4, -2.0, 2.0, 13.4):
                    fenetre(G, u, 3.4, 2.0, 3.8, S, "arc", simple=True, prio=6)
            elif k != "f":
                rang(G, w, m, 3.6, 2.4, 3.6, S, "arc", True, prio=8)
        for c in (-1, 1):
            chaine(F["f"].at(0, v), c * X, 0.8, he if i else RDC, S["pierre"], -c)
    for u in (-8, 8):  # deux travées de levage : une porte de charge par niveau
        for i in range(1, n):
            G = F["f"].at(u, RDC + (i - 1) * he)
            G.quad(-2.2, 2.2, 1.0, 7.6, 0.5 if not b.lo else 0.7, (mul(S["porte"], 0.8), mul(S["porte"], 1.02)), pr=5)
            if not b.lo:
                G.box(-2.8, 2.8, 0.3, 1.0, 0, 1.6, S["bois"], "b")
                G.box(-2.7, 2.7, 7.6, 8.3, 0, 0.9, S["garni"], "b")
                for q in (-1, 1):
                    G.box(q * 2.45 - 0.25, q * 2.45 + 0.25, 1.0, 7.6, 0, 0.7, S["garni"], "btd")
                    G.bar(*((-2.0, 1.4, -0.3, 7.2) if q < 0 else (0.3, 7.2, 2.0, 1.4)), 0.4, 0.5, 0.62, mul(S["bois"], 1.3), under=False)
                G.quad(-0.12, 0.12, 1.0, 7.6, 0.6, FER)
        arche(F["f"], u, 8.4, 9.4, S["garni"], (58, 44, 42), 0.8, "arc")
        for q, c in ((-2.2, 1.0), (0.2, 1.25), (2.4, 0.9)):
            F["f"].box(u + q - 1.0, u + q + 1.0, 0, 2.2 * c, 0.2, 2.0, mul((206, 160, 104), c), "bd")
    porte(F["f"], 0, S, 4.0, 7.5, "arc")
    lanterne(F["f"], 3.0, 9.0)
    for c in (-1, 1):  # deux nefs, deux pignons à gradins
        x0, x1 = sorted((0, c * X))
        m = c * X / 2
        slope(b, [(x0, Y + 0.4, H), (x0, -Y + 1, H), (m, -Y + 1, H + 11), (m, Y + 0.4, H + 11)], S["toit"], 5, 3)
        slope(b, [(x1, -Y + 1, H), (x1, Y + 0.4, H), (m, Y + 0.4, H + 11), (m, -Y + 1, H + 11)], S["toit"], 5, 3)
        F["k"].shape([(-m - X / 2, H), (-m + X / 2, H), (-m, H + 11)], 0, S["mur2"], pr=2)
        pignon_mur(Decale(b, m), X, H, S, 11, 2 * Y, 0, "gradins", 4)
        treuil(F["f"].at(m), H + 9.6, S)
    cheminee(b, 0, 10, H - 1, H + 17, S, 1.7, 1, True)
    return 0


def caserne(b, S, sp):
    y0 = -16
    for c in (-1, 1):
        x0, x1 = sorted((c * 12, c * 24))  # ailes
        k = "l" if c < 0 else "r"
        F = vol(b, x0, x1, y0 + 3, 16, 0, 23, S["mur"], socle=S["pierre"])
        for v in (3.6, 14.6):
            rang(F["f"], 12, 2, v, 2.2, 5.0, S, "arc", b.q > 1, prio=6)
            rang(F[k], 29, 4, v, 2.2, 5.0, S, "arc", True, prio=8)
            rang(F["k"], 12, 2, v, 2.2, 5.0, S, "arc", True, prio=8)
        bandeau(F["f"], -6, 6, 11.4, S["garni"])
        bandeau(F[k], -14.5, 14.5, 11.4, S["garni"])
        g, _ = toit2(b, x0, x1, y0 + 3, 16, 23, 9, "y", S)
        fenetre(g, 0, 1.6, 2.4, 3.6, S, "arc", simple=True)
        cheminee(b, c * 21, 9, 26, 38, S, 1.6, 1, True)
        t0, t1 = sorted((c * 5.5, c * 14.5))  # tours crénelées du châtelet
        T = vol(b, t0, t1, y0, y0 + 9, 0, 40, S["mur2"], socle=S["pierre"])
        for q in "f" + k:
            for v in (8, 18, 28):
                if q == "f" and v == 18:
                    continue  # bannière
                T[q].quad(-0.6, 0.6, v, v + 5, 0.14 if not b.lo else 0.5, (44, 40, 48), pr=7)
                if not b.lo:
                    T[q].box(-1.2, 1.2, v - 0.6, v, 0, 0.4, S["garni"], "bd")
                    T[q].box(-1.2, 1.2, v + 5, v + 5.7, 0, 0.4, S["garni"], "bt")
        for q in "flrk":
            for s in (-1, 1):
                chaine(T[q], s * 4.5, 1.2 if q == "f" else 22, 38, S["pierre"], -s)
        creneaux(b, t0, t1, y0, y0 + 9, 40, S["garni2"])
        j = 0 if b.lo else 1.2
        comble(b, t0 + j, t1 - j, y0 + j, y0 + 9 - j, 41 - (1 if b.lo else 0), 13, [(0, 0), (9, 1.0)], S, segs=1)
        epi(b, (t0 + t1) / 2, y0 + 4.5, 53.8, 3.0)
        banniere(T["f"], 0, 27, 3.4, 12, BANNIERE)
    G = vol(b, -5.5, 5.5, y0 + 2.5, 16, 0, 30, S["mur"], socle=S["pierre"])  # corps de porte
    arche(G["f"], 0, 8.4, 12.5, S["garni"], (38, 32, 36), 1.0)
    if b.lo:
        G["f"].shape([(0, 15), (2.2, 17), (0, 19.4), (-2.2, 17)], 0.5, (244, 226, 190), pr=5)
    else:
        for i in range(5):  # herse à demi relevée
            u = -3.4 + i * 1.7
            G["f"].quad(u - 0.2, u + 0.2, 8.0, 12.0 - abs(u) * 0.55, 0.3, FER)
            G["f"].shape([(u - 0.2, 8.0), (u, 7.2), (u + 0.2, 8.0)], 0.3, FER)
        G["f"].quad(-3.9, 3.9, 8.8, 9.2, 0.36, FER)
        medaillon(G["f"], 0, 17.0, 2.6, S, "armurier")
        for u in (-3.6, 0, 3.6):
            fenetre(G["f"], u, 22.0, 2.2, 4.8, S, "arc", simple=True)
        G["k"].quad(-3, 3, 0, 9, 0.2, S["porte"])
    rang(G["k"], 11, 2, 14, 2.4, 5, S, "arc", True, prio=8)
    creneaux(b, -5.5, 5.5, y0 + 2.5, 16, 30, S["garni2"], faces="f" if b.lo else "fklr")
    b.poly("Toit", [(-5.5, y0 + 2.5, 30.4), (5.5, y0 + 2.5, 30.4), (5.5, 16, 30.4), (-5.5, 16, 30.4)], mul(S["toit"], 0.9), 1)
    return 0


def ecole(b, S, sp):
    X, y0, y1, H = 18, -10, 14, RDC + ETAGE
    F = vol(b, -X, X, y0, y1, 0, RDC, S["base"], socle=mul(S["base"], 0.8))
    s2 = dict(sp, travee=7.2, rythme="egal", n=2, motif=["croix"], volets=True, baie="plat", rdc="residence")
    for k, w in (("f", 36), ("k", 36), ("l", 24), ("r", 24)):
        etage(F[k].at(0, RDC), w, S, s2, 1, (2,) if k == "f" else (), simple=k != "f")
        if k != "f":
            rang(F[k], w, 4 if w > 30 else 3, 3.2, 4.2, 5.8, S, "arc", True, prio=7)
    for u in (-14, -8.4, 8.4, 14):
        fenetre(F["f"], u, 3.0, 4.4, 6.2, S, "arc", fleurs=abs(u) > 10, prio=5)
    toit2(b, -X, X, y0, y1, H, 14, "x", S, 1.6)
    for u in (-13, 13):
        lucarne(F["f"].at(0, H), u, 1.4, S, 1.2, 4.6, 4.2)
    P = vol(b, -5.5, 5.5, y0 - 4, y0 + 4, 0, H + 2, S["mur"], "flr", 1, S["base"])  # avant-corps
    porte(P["f"], 0, S, 5.0, 8.2, "arc")
    fenetre(P["f"], 0, 13.4, 5.6, 7.0, S, "plat", prio=4)
    if not b.lo:
        for v in (11.0, 22.6):
            P["f"].box(-5.5, 5.5, v, v + 0.9, 0, 0.5, S["bois"], "blr")
            for k in "lr":
                P[k].box(-4, 4, v, v + 0.9, 0, 0.4, S["bois"], "blr")
        for u in (-5.1, 5.1):
            P["f"].box(u - 0.4, u + 0.4, 0, H + 2, 0, 0.45, S["bois"], "btd")
        P["f"].bar(-4.7, 12.0, -3.2, 15.0, 0.5, 0, 0.3, S["bois"])
        P["f"].bar(3.2, 15.0, 4.7, 12.0, 0.5, 0, 0.3, S["bois"])
        for q in (-1, 1):
            P["f"].box(q * 4.2 - 0.3, q * 4.2 + 0.3, 0, 9.4, 2.3, 2.9, S["bois"], "td")
            for k in range(4):  # clôture basse de la cour
                u = q * (7.4 + k * 3.0)
                F["f"].box(u - 0.25, u + 0.25, 0, 3.2, 3.4, 3.9, S["bois"], "d")
            for v in (1.0, 2.3):
                F["f"].box(*sorted((q * 7.2, q * 16.6)), v, v + 0.4, 3.5, 3.75, mul(S["bois"], 1.3), "")
    g, _ = toit2(b, -5.5, 5.5, y0 - 4, y0 + 10, H + 2, 8.2, "y", S, 1.6, nus="+")
    cadran(g, 0, 3.0, 1.7, S)
    clocheton(b, 0, 2, H + 13.2, S, 2.3, 5.6, 10)
    slope(b, [P["f"].p(-4.6, 9.6, 3.0), P["f"].p(4.6, 9.6, 3.0), P["f"].p(4.6, 11.4, 0), P["f"].p(-4.6, 11.4, 0)], S["toit"], 2, 1, 0.25, pr=5)
    cheminee(b, -15, 6, H + 4, H + 17, S)
    return 0


def temple(b, S, sp):
    X, y0, y1, H = 8, -20, 22, 34
    N = vol(b, -X, X, y0, y1, 0, H, S["mur"], socle=S["base"])
    toit2(b, -X, X, y0 + 1, y1, H, 17, "y", S, 1.0, True, 6, nus="-")
    for c in (-1, 1):  # bas-côtés et contreforts
        x0, x1 = sorted((c * X, c * 14))
        k = "l" if c < 0 else "r"
        A = vol(b, x0, x1, y0 + 4, y1 - 4, 0, 15, S["mur2"], "fk" + k, socle=S["base"])
        q = [(c * 14.8, y1 - 4, 14.2), (c * 14.8, y0 + 4, 14.2), (c * X, y0 + 4, 21), (c * X, y1 - 4, 21)]
        slope(b, q if c < 0 else [q[1], q[0], q[3], q[2]], S["toit"], 3, 3, pr=2)
        for kk, s in (("f", c), ("k", -c)):
            p = [(-3, 15), (3, 15), (-3 * s, 20.6)]
            A[kk].shape(p, 0, S["mur2"], pr=2)
        rang(A[k], 34, 4, 3.4, 2.8, 8.4, S, "ogive", True, prio=6)
        rang(N[k], 34, 4, 22.6, 2.8, 8.6, S, "ogive", True, prio=6)
        fenetre(A["f"], 0, 3.4, 2.8, 8.0, S, "ogive", simple=b.q > 1)
        if not b.lo:
            for i in range(5):
                u = -17 + 34 * i / 4
                A[k].box(u - 0.9, u + 0.9, 0, 17, 0, 1.6, S["garni2"], "d")
                p = A[k].p(u, 17, 0.8)
                lathe(b, "Murs", p[0], p[1], [(1.1, 17), (0.0, 21.5)], S["garni"], 4, math.pi / 4)
        n = 8 if not b.lo else 4  # tourelles d'angle de la façade
        lathe(b, "Murs", c * X, y0 + 0.6, [(2.3, 0), (2.3, 42)], S["garni2"], n, pr=2)
        lathe(b, "Toit", c * X, y0 + 0.6, [(2.8, 41.8), (0, 56)], S["toit"], n, pr=2)
        epi(b, c * X, y0 + 0.6, 55.6, 3.6)
        if not b.lo:
            for v in (14, 28, 41):
                lathe(b, "Murs", c * X, y0 + 0.6, [(2.3, v - 0.3), (2.8, v + 0.2), (2.3, v + 0.8)], S["garni"], 8)
    F = N["f"]
    arche(F, 0, 7.4, 13.0, S["garni"], (52, 42, 54), 1.4, "ogive")
    cz, R = 24.5, 5.0
    o = [(math.cos(k * math.tau / 8), math.sin(k * math.tau / 8)) for k in range(8)]
    if b.lo:
        F.shape([(x * R, cz + y * R) for x, y in o], 0.5, (190, 110, 170), pr=3)
    else:
        cadre(F.at(0, 0, 0.1), baie(5.4, 11.4, "ogive"), 0.6, 0.7, S["garni2"])
        F.quad(-2.5, 2.5, 0.4, 7.8, 0.2, S["porte"])
        F.quad(-0.14, 0.14, 0.4, 7.8, 0.3, FER)
        for v in (2.0, 5.6):
            F.quad(-2.4, 2.4, v, v + 0.4, 0.28, OR)
        for k in range(12):  # rosace
            a0, a1 = k * math.tau / 12, (k + 1) * math.tau / 12
            c, s = math.cos(a0), math.sin(a0)

            def pt(r, a):
                return (math.cos(a) * r, cz + math.sin(a) * r)
            F.shape([pt(R * 0.36, a0), pt(R, a0), pt(R, a1), pt(R * 0.36, a1)], 0.16, [(226, 96, 116), (98, 142, 214), (244, 196, 92)][k % 3], "Vitres")
            F.shape([pt(R, a0), pt(R * 1.2, a0), pt(R * 1.2, a1), pt(R, a1)], 0.5, S["garni"])
            F.shape([(c * R * 0.3 + s * 0.2, cz + s * R * 0.3 - c * 0.2), (c * R + s * 0.2, cz + s * R - c * 0.2), (c * R - s * 0.2, cz + s * R + c * 0.2), (c * R * 0.3 - s * 0.2, cz + s * R * 0.3 + c * 0.2)], 0.3, S["garni"])
        F.shape([(x * R * 0.4, cz + y * R * 0.4) for x, y in o], 0.34, OR)
        bandeau(F, -6, 6, 16.6, S["garni"])
        bandeau(F, -6, 6, 32.0, S["garni"])
    F.shape([(-X, H), (X, H), (0, H + 18.6)], 0, [S["mur"], S["mur"], S["garni"]], pr=1)  # pignon écran
    if not b.lo:
        F.shape([(X, H), (-X, H), (0, H + 18.6)], -1.4, S["mur2"])
        F.bar(X, H, 0, H + 18.6, 1.1, -1.5, 0.5, S["garni"], under="force", dos=True)
        F.bar(0, H + 18.6, -X, H, 1.1, -1.5, 0.5, S["garni"], under="force", dos=True)
        rang(F.at(0, H), 7.5, 3, 1.6, 1.6, 5.0, S, "ogive", True)
        medaillon(F, 0, H + 10.0, 1.5, S, "soleil")
    epi(b, 0, y0 + 0.7, H + 18.2, 5.0)
    clocheton(b, 0, 7, H + 15.4, S, 2.6, 7.0, 22, 8)  # flèche de croisée

    def chevet(t):
        return math.sin(t) > 0.05
    lathe(b, "Murs", 0, y1 - 0.4, [(6.4, 0), (6.4, 26)], S["mur2"], 8, pr=5, keep=chevet)
    lathe(b, "Toit", 0, y1 - 0.4, [(7.2, 25.8), (0, 35)], S["toit"], 8, pr=5, keep=chevet)
    if not b.lo:
        for t in (45, 90, 135):
            fenetre(rayon(b, 0, y1 - 0.4, 5.9, math.radians(t)), 0, 8, 2.4, 12, S, "ogive", simple=True)
    degres(b, -6.5, 6.5, y0, 4.0, 3, S)
    return 0


def bourse(b, S, sp):
    X, he = 16, 12.0
    H = RDC + 2 * he
    F = quatre(b, -X, X, -X, X, 0)
    s2 = dict(sp, he=he, travee=8.0, rythme="egal", n=3, rdc="boutique", baie="cintre", grand="jumelles", raye=True, metier="joaillier")
    for k in "fklr":
        mur(F[k], -X, X, 0, RDC, S["base"], pr=1, pied=0.82)
        if not b.lo:  # bossage
            for v in (2.6, 5.4, 8.2):
                F[k].quad(-X, X, v, v + 0.3, 0.06, mul(S["base"], 0.72))
        if k == "f":
            for u in (-10.4, 10.4):
                fenetre(F[k], u, 2.6, 4.6, 7.0, S, "cintre", prio=5)
        else:
            rang(F[k], 2 * X, 4, 3.4, 3.0, 5.6, S, "cintre", True, prio=8)
        for i in (1, 2):
            etage(F[k].at(0, RDC + (i - 1) * he), 2 * X, S, dict(s2, loggia=2 if k == "f" else None), i, simple=k != "f")
    porte(F["f"], 0, S, 4.8, 8.6, "cintre", False)
    for x in (-4.2, 4.2):
        colonne(b, x, -X - 1.7, 0.6, 10.2, 0.75, S)
    F["f"].box(-5.4, 5.4, 10.2, 11.2, 0, 2.8, S["garni"], "b", pr=5)
    balcon(F["f"].at(0, 10.0), 10.4, dict(S, st="noble"), 2.8)
    creneaux(b, -X, X, -X, X, H, S["garni"], 2.0, 4.0)
    b.poly("Toit", [(-X, -X, H + 0.4), (X, -X, H + 0.4), (X, X, H + 0.4), (-X, X, H + 0.4)], mul(S["pierre"], 0.95), 2)
    for cx in (-1, 1):  # quatre échauguettes
        for cy in (-1, 1):
            tourelle(b, cx * X, cy * X, RDC + he + 0.5, H + 6.5, S, s2, 3.4, 11.0, (-cx, -cy), H - 1)
    r = 9.0  # verrière centrale : la salle des échanges
    if b.lo:
        lathe(b, "Murs", 0, 0, [(r, H), (r, H + 5.4)], S["mur2"], 6, pr=2)
        lathe(b, "Toit", 0, 0, [(r + 1.4, H + 5.2), (r * 0.46, H + 12), (0, H + 23)], S["toit"], 6, pr=1)
    else:
        lathe(b, "Murs", 0, 0, [(r, H), (r, H + 5.0), (r + 0.8, H + 5.6)], [S["mur2"], S["garni"]], 8)
        for k in range(8):
            rayon(b, 0, 0, r * math.cos(math.pi / 8), k * math.pi / 4, H).quad(-2.6, 2.6, 1.2, 4.6, 0.12, (LUEUR, mul(LUEUR, 0.75)), "Vitres")
        lathe(b, "Toit", 0, 0, [(r + 1.4, H + 5.2), (r * 0.72, H + 8.6), (r * 0.46, H + 12.4), (r * 0.42, H + 13), (0, H + 23)], [S["toit"], mul(S["toit"], 1.05), mul(S["toit"], 0.7), S["toit"]], 8, jit=0.07)
    epi(b, 0, 0, H + 22.6, 5.0)
    return 0


def hospice(b, S, sp):
    X, y0, y1, H, h = 24, -14, 14, RDC + 10, 19
    F = vol(b, -X, X, y0 + 4, y1, 0, H, S["mur"], socle=S["base"])
    G = quatre(b, -X, X, y0, y1, 0)["f"]
    n = 8
    p = (2 * X - 1) / n
    for i in range(n + 1):  # galerie de bois sur deux niveaux
        u = -X + 0.5 + p * i
        G.box(u - 0.45, u + 0.45, 0.6, H - 0.8, -0.9, 0, S["bois"], "tdb" if b.lo else "td", pr=5)
        if i < n and not b.lo:
            for v in (RDC - 1.0, H - 0.8):
                G.bar(u, v - 2.4, u + p * 0.3, v, 0.45, -0.7, -0.2, S["bois"])
                G.bar(u + p * 0.7, v, u + p, v - 2.4, 0.45, -0.7, -0.2, S["bois"])
            if b.q < 3:
                for k in range(3):
                    x = u + p * (k + 1) / 4
                    G.quad(x - 0.2, x + 0.2, RDC, RDC + 3, -0.4, mul(S["bois"], 1.15), dbl=True)
    G.box(-X, X, RDC - 1.0, RDC, -4, 0, S["bois"], "b", pr=4)
    G.box(-X, X, RDC + 3.0, RDC + 3.5, -0.8, 0, S["bois"], "", pr=6)
    G.box(-X, X, H - 0.8, H, -1, 0, S["bois"], "blr", pr=5)
    G.box(-X, X, 0, 0.6, -4, 0, S["pierre"], "bd", pr=7)
    porte(F["f"], 0, S, 5.0, 8.4, "arc", False)
    for u in (-20, -14, -8, 8, 14, 20):
        fenetre(F["f"], u, 3.2, 3.2, 5.2, S, "arc", simple=True, prio=6)
        fenetre(F["f"].at(0, RDC), u, 2.6, 2.8, 5.2, S, simple=True, prio=6)
    fenetre(F["f"].at(0, RDC), 0, 2.6, 2.8, 5.2, S, simple=True, prio=6)
    for k, w, m in (("k", 48, 7), ("l", 24, 3), ("r", 24, 3)):
        rang(F[k], w, m, 3.2, 3.0, 5.2, S, "arc", True, prio=8)
        rang(F[k].at(0, RDC), w, m, 2.4, 3.0, 5.2, S, "plat", True, prio=8)
        F[k].box(-w / 2, w / 2, RDC - 0.8, RDC, 0, 0.4, S["bois"], "blr")
    for g in toit2(b, -X, X, y0, y1, H, h, "x", S, 1.6, rangs=6):
        rang(g, 16, 2, 2.4, 2.6, 4.2, S, "plat", True, prio=8)
        fenetre(g, 0, 10, 2.0, 3.0, S, simple=True, prio=9)
    L = math.hypot(h, 14)
    for s in (-1, 1):  # tuiles vernissées en losanges
        for i in range(8):
            for j, t in ((0, 0.42), (1, 0.7)):
                u = -21 + 6 * i + 3 * j
                if u > 22 or (s < 0 and abs(u) < 5):
                    continue

                def pt(du, dt, e):
                    tt = t + dt
                    return (u + du, s * (14 - 14 * tt + h / L * e), H + h * tt + 14 / L * e)
                for k, (a, c, e) in enumerate(((2.6, [(236, 186, 84), (92, 146, 116)][j], 0.62), (1.2, mul(S["toit"], 0.72), 0.74))):
                    if k and (b.lo or b.q > 2):
                        continue
                    q = [pt(-a, 0, e), pt(0, -a * 0.055, e), pt(a, 0, e), pt(0, a * 0.055, e)]
                    b.poly("Toit", q if s < 0 else q[::-1], c, 6 if s < 0 else 9)
    for u in (-18, -9, 9, 18):  # hautes lucarnes à pointe
        lucarne(G.at(0, H), u, 0.4, S, 0.4, 5.4, 4.0)
        epi(b, u, y0 + 0.2, H + 8.2, 2.6)
    clocheton(b, 0, 0, H + h - 0.6, S, 2.0, 5.0, 17, 8)
    G.shape([(-4.4, H - 0.4), (4.4, H - 0.4), (0, H + 7.6)], 0.4, S["mur"], pr=3)
    toit2(b, -4.4, 4.4, y0 - 0.4, y0 + 8, H - 0.4, 8.0, "y", S, 1.2, False, 3, 3, "+")
    medaillon(G.at(0, 0, 0.45), 0, H + 2.4, 1.7, S, "apothicaire")
    for x in (-16, 16):
        cheminee(b, x, 5, H + 10, H + 25, S)
    return 0


def beffroi(b, S, sp):
    r, H = 8.0, 56
    F = vol(b, -r, r, -r, r, 0, H, S["mur"], socle=S["pierre"])
    for k in "fklr":
        G = F[k]
        for s in (-1, 1):
            G.box(*sorted((s * r, s * (r - 2.4))), 0, H - 6, 0, 0.9, mul(S["mur"], 0.88), "btd")
        for v in (14, 34):
            G.box(-r - 0.6, r + 0.6, v, v + 1.0, 0, 1.2, S["garni"], "blr")
            if b.lo:
                G.quad(-r, r, v, v + 1.2, 0.4, S["garni"], pr=6)
        for v in (18, 34):
            if v == 18 and k != "f":
                fenetre(G, 0, v, 2.8, 8.0, S, "arc", simple=k != "f", prio=6, alterne=mul(S["mur"], 1.15))
            if k == "f" and not b.lo:
                for u in (-4.0, 4.0):
                    losange(G, u, 24 if v == 18 else 41, 0.9, 1.8, 0.14, S["garni"])
        cadran(G, 0, 41.0, 3.8, S)
        G.box(-r - 2.4, r + 2.4, H - 7, H, -1, 2.4, S["bois"], "blr" if b.lo else "blr", pr=3)  # hourd de bois
        q = [G.p(-r - 3.6, H - 0.6, 3.6), G.p(r + 3.6, H - 0.6, 3.6), G.p(r + 0.4, H + 3.2, 0.4), G.p(-r - 0.4, H + 3.2, 0.4)]
        slope(b, q, S["toit"], 2, 3, pr=3)
        if not b.lo:
            for i in range(6):
                u = -r + 2 * r * (i + 0.5) / 6
                b.poly("Murs", [G.p(u, H - 10.4, 0), G.p(u, H - 7, 2.4), G.p(u, H - 7, 0)], mul(S["bois"], 0.85), dbl=True)
            for i in range(7):
                u = -r - 2.0 + (2 * r + 4.0) * i / 6
                G.box(u - 0.35, u + 0.35, H - 7, H - 0.6, 2.4, 2.8, mul(S["bois"], 1.35), "btd")
            for u in (-6.7, -3.35, 0, 3.35, 6.7):
                G.quad(u - 1.0, u + 1.0, H - 4.4, H - 1.6, 2.5, (LUEUR, mul(LUEUR, 0.8)), "Vitres")
            b.poly("Murs", [G.p(-r - 2.4, H - 7, 0), G.p(r + 2.4, H - 7, 0), G.p(r + 2.4, H - 7, 2.4), G.p(-r - 2.4, H - 7, 2.4)], mul(S["bois"], 0.55))
    porte(F["f"], 0, S, 5.0, 9.0, "arc")
    for u in (-4.6, 4.6):
        lanterne(F["f"], u, 7.4, 1.8)
    vol(b, -r, r, -r, r, H, H + 6, S["mur2"], pr=2)
    for k, G in quatre(b, -r, r, -r, r, H).items():
        rang(G, 13, 3, 3.6, 1.8, 2.2, S, "arc", True, prio=8)
    comble(b, -r, r, -r, r, H + 6.4, 17, [(-1.4, -0.06), (3.0, 0.34), (5.0, 0.8), (5.4, 1.0)], S, segs=2)
    for s in (-1, 1):
        lucarne(Fr(b, (0, -r * s, H + 6.4), (s, 0, 0), (0, -s, 0)), 0, 0.8, S, 1.4, 4.6, 4.0)
    clocheton(b, 0, 0, H + 23, S, 2.6, 5.5, 10, 8)
    banniere(F["f"], 0, 32.5, 3.6, 12.5, BANNIERE)
    return 0


def fonderie(b, S, sp):
    F = vol(b, -22, 8, -12, 16, 0, 18, S["mur"], socle=S["pierre"])  # halle à lanterneau
    for k, w, m in (("f", 30, 4), ("k", 30, 4), ("l", 28, 4)):
        for i in range(m + 1):
            u = -w / 2 + w * i / m
            if k != "f" or i in (0, 1, 4):
                F[k].box(max(-w / 2, u - 0.8), min(w / 2, u + 0.8), 0, 17, 0, 0.8, mul(S["mur"], 0.86), "btd")
        bandeau(F[k], -w / 2, w / 2, 16.6, S["garni"], pr=6)
        if k != "f":
            rang(F[k], w, m, 6.0, 4.0, 7.6, S, "arc", True, prio=6)
    G = F["f"].at(0)
    arche(G, 0, 11.0, 13.0, S["garni"], (56, 38, 38), 1.2, "arc")
    G.quad(-4.4, 4.4, 1.0, 7.0, 0.6 if b.lo else 0.2, ((255, 206, 104), (216, 84, 40)), "Vitres", pr=3)
    if not b.lo:
        for i in range(5):
            G.quad(-4.16 + i * 2.0, -3.84 + i * 2.0, 1.0, 7.0, 0.3, FER)
        G.box(-5, 5, 7.0, 7.8, 0, 1.0, FER, "b")
        G.box(-5, 5, 0, 1.0, 0, 1.2, S["pierre"], "bd")
        G.box(-0.9, 0.9, 0, 1.6, 2.0, 3.2, S["bois"], "d")
        G.box(-1.9, 1.5, 1.6, 2.6, 1.9, 3.3, (116, 120, 136), "")
        for i, (u, v) in enumerate(((8.6, 0), (10.0, 0), (9.3, 0.8))):  # lingots de cuivre
            G.box(u - 0.6, u + 0.6, v, v + 0.8, 1.0, 3.8, (222, 138, 74), "d")
        for x, y, r, h in ((-20.0, -15.2, 2.4, 2.4), (-17.0, -14.6, 1.7, 1.7)):  # charbon
            lathe(b, "Murs", x, y, [(r, 0), (r * 0.6, h * 0.7), (0, h)], (74, 70, 84), 6, jit=0.16)
    porte(F["f"], -11.6, S, 4.0, 7.5, "arc")
    fenetre(F["f"], 9.6, 6.0, 4.2, 7.0, S, "arc", alterne=mul(S["mur"], 1.15), prio=5)
    toit2(b, -22, 8, -12, 16, 18, 13, "x", S)
    lanterneau(b, -7, 2, 30.0, 18, S)
    for x, y, r, h in ((15.0, -6, 8.2, 48), (16.0, 10.5, 7.0, 39)):  # fours coniques
        prof = [(r, 0), (r, 7), (r * 0.82, h * 0.42), (r * 0.5, h * 0.76), (r * 0.42, h - 2.4), (r * 0.56, h - 2.0), (r * 0.56, h)]
        if b.lo:
            lathe(b, "Murs", x, y, [prof[0], prof[2], (r * 0.45, h), (0, h + 0.1)], [S["mur2"], S["mur2"], (226, 124, 58)], 6, pr=1)
            continue
        n = 10 if y < 0 else 8
        lathe(b, "Murs", x, y, prof, [S["pierre"], S["mur2"], mul(S["mur"], 0.95), S["mur2"], S["garni"], S["garni"]], n, jit=0.07)
        lathe(b, "Vitres", x, y, [(r * 0.56, h), (0, h - 0.1)], (250, 140, 60), n)
        for z, rr in ((7, r), (h * 0.42, r * 0.82), (h * 0.76, r * 0.5)):  # cerclages de fer
            lathe(b, "Murs", x, y, [(rr, z - 0.5), (rr + 0.4, z - 0.3), (rr + 0.4, z + 0.3), (rr - 0.1, z + 0.5)], FER, n)
        if y < 0:
            K = Fr(b, (x, y - r * 0.98, 0), (1, 0, 0), (0, -1, 0))
            arche(K, 0, 4.4, 6.0, S["garni"], (240, 130, 56), 1.0)
            K.shape([(-1.2, 0.3), (1.2, 0.3), (0.7, 2.6), (0, 3.8), (-0.7, 2.6)], 0.3, (255, 220, 130), "Vitres")
    treuil(F["f"].at(-11.6), 14.5, S)
    cheminee(b, -19, 10, 20, 44, S, 2.0, 1, True)
    enseigne(F["f"], -8.4, 9.4, "forgeron", S, 1.8)
    return -18.6


def relais(b, S, sp):
    H, H2 = RDC + ETAGE, RDC + 2 * ETAGE
    A = Fr(b, (-6, -18, 0), (1, 0, 0), (0, -1, 0))  # corps de logis et porche cocher
    s2 = dict(sp, n=2, style="colombage", rdc="cochere", metier=None, travee=7.0, rythme="axe", miroir=-1, motif=["chevron", "croix"], volets=True, metier2="tavernier")
    V = vol(b, -20, 8, -18, 0, 0, H, S["mur"], "kl", socle=S["base"])
    ud = rdc(A, 28, S, s2)
    etage(A.at(0, RDC), 28, S, dict(s2, motif=["losange"]), 1)
    rang(V["l"], 18, 2, 3.2, 3.2, 5.2, S, "arc", True, prio=7)
    etage(V["l"].at(0, RDC), 18, S, s2, 1, simple=True)
    galerie(V["k"].at(0, RDC), 28, S, s2, 4, ETAGE)
    V["k"].quad(-4, 4, 0, 9, 0.2, mul(S["porte"], 0.8))
    toit2(b, -20, 8, -18, 0, H, 11, "x", S, 1.5, nus="+")
    for u in (-7, 3):
        lucarne(A.at(0, H), u, 1.2, S, 1.0, 4.4, 4.0)
    W = vol(b, 8, 20, -18, 18, 0, H2, S["mur2"], "klr", socle=S["base"])  # aile haute à pignon
    D = Fr(b, (14, -18, 0), (1, 0, 0), (0, -1, 0))
    mur(D, -6, 6, 0, RDC, S["base"], pr=1, pied=0.82)
    for u in (-2.8, 2.8):
        fenetre(D, u, 3.0, 3.0, 5.0, S, "arc", fleurs=True)
    for i in (1, 2):
        z = RDC + (i - 1) * ETAGE
        etage(D.at(0, z), 12, S, dict(s2, travee=6.0, n=3, rythme="egal", motif=["croix", "brique"]), i)
        etage(W["r"].at(0, z), 36, S, dict(s2, travee=9.0, n=3), i, simple=True)
        rang(W["k"].at(0, z), 12, 2, 3.2, 2.8, 5.0, S, "plat", True, prio=8)
    rang(W["r"], 36, 4, 3.2, 3.2, 5.2, S, "arc", True, prio=7)
    g, _ = toit2(b, 8, 20, -18, 18, H2, 10, "y", S, 1.7)
    fenetre(g, 0, 2.0, 2.8, 4.2, S)
    galerie(W["l"].at(-9, RDC), 18, S, s2, 3, ETAGE)  # galerie sur cour et écurie
    E = vol(b, -20, -6, 4, 18, 0, 10, S["base"], socle=mul(S["base"], 0.8))
    for u in (-3.4, 3.4):
        E["f"].quad(u - 2, u + 2, 0, 7.4, 0.2, S["porte"])
    toit2(b, -20, -6, 4, 18, 10, 7, "x", S, 1.2)
    tourelle(b, -19.0, -17.0, RDC + 1.5, H + 9, S, s2, 4.6, 12.0, (1, 1), H - 1)  # pigeonnier d'angle
    cheminee(b, 3, -9, H + 9, H + 19, S)
    cheminee(b, 14, 8, H2 + 8, H2 + 16, S)
    enseigne(D, -5.2, 10.0, "tavernier", S, 1.9)
    tonneaux(D, -1.0, S, 2)
    lanterne(D, 5.2, 6.4)
    return -6 + ud


def observatoire(b, S, sp):
    n = 12 if not b.lo else 6
    if b.lo:
        lathe(b, "Murs", 0, 0, [(11, 0), (9.0, 44)], S["mur"], n, 0, pr=1)
    else:
        lathe(b, "Murs", 0, 0, [(11.6, 0), (11.6, 2.0), (10.4, 2.0), (9.6, 24), (9.0, 44)], [S["base"], S["base"], S["mur"], S["mur2"]], n, 0)
    for v, r in ((23.6, 9.6), (43.0, 9.0)):  # deux couronnes à balustrade dorée
        if b.lo:
            continue
        lathe(b, "Murs", 0, 0, [(r, v - 1.4), (r + 2.6, v), (r + 2.6, v + 1.0), (r - 0.2, v + 1.0)], S["garni"], n, 0)
        for k in range(n * 2):
            rayon(b, 0, 0, (r + 2.3) * (1 if k % 2 == 0 else math.cos(math.pi / n)), k * math.pi / n, v + 1).quad(-0.16, 0.16, 0, 2.6, 0, OR, dbl=True)
        lathe(b, "Murs", 0, 0, [(r + 2.1, v + 3.5), (r + 2.5, v + 3.5), (r + 2.5, v + 4.0), (r + 2.1, v + 4.0), (r + 2.1, v + 3.5)], OR, n, 0)
    for k in range(n):
        a = (k + 0.5) * math.tau / n
        s = math.sin(a)
        for v, r, hh in ((5.5, 10.25, 10.0), (28.5, 9.5, 9.5)):
            if s < -0.9 and v < 10 or (b.lo and s > 0.3):
                continue
            fenetre(rayon(b, 0, 0, r * math.cos(math.pi / n), a, v), 0, 0, 2.4, hh, S, "ogive", simple=b.q > 1 or s > 0.1, prio=5)
        if not b.lo:  # frise d'étoiles
            G = rayon(b, 0, 0, 9.75 * math.cos(math.pi / n), a)
            losange(G, 0, 19.6, 1.0, 0.3, 0.35, OR)
            losange(G, 0, 19.6, 0.3, 3.3, 0.36, OR)
    dome(b, 0, 0, 44, 9.8, 11, S, n, fleuron=False)
    lathe(b, "Murs", 0, 0, [(9.95, 43.9), (9.95, 45.2)], OR, n, math.pi / 8, pr=6)
    d, up, o = (0.0, -0.78, 0.63), (0, 0.63, 0.78), (0, -2.0, 47.5)

    def tube(t0, t1, r0, col, pr=None, bout=None):
        m, R = 8 if not b.lo else 4, []
        for t in (t0, t1):
            c = [o[k] + d[k] * t for k in range(3)]
            R.append([(c[0] + math.cos(j * math.tau / m) * r0, c[1] + up[1] * math.sin(j * math.tau / m) * r0, c[2] + up[2] * math.sin(j * math.tau / m) * r0) for j in range(m)])
        for j in range(m):
            i = (j + 1) % m
            b.poly("Murs", [R[0][j], R[0][i], R[1][i], R[1][j]], mul(col, 0.85 + 0.25 * max(0, math.sin((j + 0.5) * math.tau / m))), pr)
        if bout:
            b.poly("Murs", R[1], bout, pr)
    # lunette de laiton : elle sort de la coupole vers l'avant
    tube(3.0, 9.2, 3.4, S["garni"], bout=(44, 46, 66))
    tube(6.0, 16.0, 1.9, OR, 2, OR if b.lo else None)
    tube(15.4, 16.4, 2.3, mul(OR, 1.1), bout=mul(OR, 0.9))
    tube(16.0, 21.0, 1.5, mul(OR, 0.92), 2, (170, 214, 232) if b.lo else None)
    tube(20.2, 21.2, 1.9, mul(OR, 1.1), None, (170, 214, 232))
    epi(b, 0, 0, 54.6, 6.0)
    for c in (-1, 1):  # cabinets bas de part et d'autre
        x0, x1 = sorted((c * 8, c * 14))
        k = "l" if c < 0 else "r"
        F = vol(b, x0, x1, -4, 8, 0, 13, S["mur2"], socle=S["base"])
        rang(F[k], 12, 2, 3.4, 2.6, 6.4, S, "ogive", True, prio=7)
        fenetre(F["f"], c * 1.4, 3.4, 2.2, 6.4, S, "ogive", simple=True, prio=7)
        comble(b, x0, x1, -4, 8, 13, 7, [(-1.0, -0.08), (6, 1.0)], S, (c < 0, c > 0), segs=2, pr=1)
    P = Fr(b, (0, -10.0, 0), (1, 0, 0), (0, -1, 0))  # porche
    P.box(-4.4, 4.4, 0, 11.4, -2, 3.0, S["mur"], "btd", pr=3)
    porte(P.at(0, 0, 3.0), 0, S, 4.6, 8.6, "ogive", False)
    P.box(-5.0, 5.0, 11.4, 12.4, -2, 3.6, S["garni"], "b", pr=5)
    fronton(P, -5.0, 5.0, 12.4, 5.2, S, 3.4, 4, "soleil")
    degres(b, -3.4, 3.4, -13.0, 1.0, 1, S)
    return 0


#: style, largeur, profondeur, étages, constructeur
PUBLICS = {
    "mairie": ("marchand", 44, 32, 3, mairie), "halle": ("colombage", 44, 32, 1, halle), "bibliotheque": ("noble", 48, 36, 2, bibliotheque),
    "bains": ("marchand", 44, 36, 1, bains), "theatre": ("noble", 36, 48, 3, theatre), "entrepot": ("forge", 32, 40, 5, entrepot),
    "caserne": ("forge", 48, 32, 3, caserne), "ecole": ("colombage", 36, 28, 2, ecole), "temple": ("noble", 32, 52, 2, temple),
    "bourse": ("marchand", 32, 32, 3, bourse), "hospice": ("colombage", 48, 28, 2, hospice), "beffroi": ("forge", 20, 20, 5, beffroi),
    "fonderie": ("forge", 48, 36, 1, fonderie), "relais": ("colombage", 40, 36, 3, relais), "observatoire": ("noble", 28, 28, 4, observatoire),
}


def construire(sp, q=0, lo=False):
    b = B(sp["seed"] * 7919 + 13, q, lo)
    S = palette(b, sp)
    b.bois = S["bois"] if sp["style"] == "colombage" else None
    ud = PUBLICS[sp["public"]][4](b, S, sp)
    return b.finish(), ud
