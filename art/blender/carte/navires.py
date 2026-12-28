"""Navires : trois-mâts des Passeurs, cogue marchande, sloop de pêche, trois barques et la barque plate de Croquevase.

Usage (depuis la racine) :
    sh tools/blender/file4.sh art/blender/carte/navires.py -- [--only a,b]          exporte GLB, LOD1, LOD2 et manifeste
    sh tools/blender/file4.sh art/blender/carte/navires.py -- --planche [--cases 0,3]
    sh tools/blender/file4.sh tools/blender/controle_studio.py -- navires

Repère : proue vers +X, passerelle et quai du côté -Y, ligne d'eau à z = 0.
S'appuie sur brechemoulin_outils.py (lu, jamais modifié). Les vues relisent les GLB exportés.
"""
import json
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
import numpy as np  # noqa: E402
import brechemoulin_outils as B  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

O = B.O
DOMAINE = B.DOMAINE = O.DOMAINE = "navires"
SORTIE = B.SORTIE = O.SORTIE = os.path.join(O.ART, "export", "carte", DOMAINE)
BROUILLON = B.BROUILLON = O.BROUILLON = "/tmp/claude-0/s/466780341681/scratchpad/navires"
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
lerp, TAU = B.lerp, math.tau

TEINTES = dict(
    Chene=((150, 96, 58), "Coque"), CheneB=((126, 78, 48), "Coque"), Goudron=((92, 66, 50), "Coque"),
    Bleu=((52, 104, 136), "Coque"), Rouge=((164, 66, 50), "Coque"), Vert=((66, 122, 104), "Coque"), Dore=((226, 176, 82), "Coque"), Blanc=((226, 216, 190), "Coque"),
    Carene=((70, 52, 48), "Carene"),
    Pont=((182, 140, 94), "Pont"), PontB=((160, 118, 78), "Pont"),
    Mat=((134, 92, 56), "Bois"), Wood=((100, 68, 46), "Bois"), WoodB=((170, 124, 80), "Bois"), Paille=((206, 176, 112), "Bois"), Poisson=((148, 176, 190), "Bois"),
    Voile=((232, 218, 186), "Voile"), VoileR=((176, 76, 52), "Voile"), VoileV=((74, 126, 120), "Voile"), Cloth=((214, 196, 158), "Voile"),
    ClothB=((196, 176, 136), "Voile"), Cuivre=((180, 114, 72), "Fer"), Fleur=((200, 120, 90), "Bois"), Foliage=((112, 132, 78), "Bois"),
    Corde=((196, 164, 112), "Corde"), Hauban=((86, 66, 48), "Corde"), Filet=((120, 138, 112), "Corde"),
    Trim=((70, 68, 70), "Fer"), Glow=((236, 176, 96), "Glow"), Glass=((236, 184, 104), "Glow"),
    _matieres=dict(Coque=("WoodPlanks", "bois"), Carene=("Wood", "bois"), Pont=("WoodPlanks", "parquet"), Bois=("Wood", "bois"), Voile=("Fabric", None),
                   Corde=("Fabric", None), Fer=("Metal", None), Glow=("Neon", None)),
    _mousse=0.0, _usure=.8, _ao=.5)

MODELES = []


def modele(nom, type_, notes, **plus):
    def deco(fn):
        MODELES.append(dict(nom=nom, fn=fn, type=type_, notes=notes, plus=plus))
        return fn
    return deco


def borne(a, lo=0.0, hi=1.0):
    return max(lo, min(hi, a))


# ================================================================================================ coque
class Coque:
    """Forme d'une coque : t = 0 à la poupe, 1 à la proue ; v = 0 à la quille, 1 au livet (bord du pont)."""

    def __init__(self, L, b, creux, pont, tonture, tableau=.55, rb=0.0, rs=0.0, quille=.85):
        self.L, self.b, self.creux, self.zp, self.tonture, self.tab, self.rb, self.rs, self.quille = L, b, creux, pont, tonture, tableau, rb, rs, quille

    def demi(self, t):
        if t > .55:
            k = (t - .55) / .45
            return max(.28, self.b * (1 - k ** 2.3) ** .9) if k < 1 else .28
        k = (.55 - t) / .55
        return max(.28, self.b * (self.tab + (1 - self.tab) * (1 - k ** 2.2)))

    def pont(self, t):
        return self.zp + self.tonture * (2 * t - 1) ** 2

    def K(self, t):
        k = borne((abs(2 * t - 1) - .55) / .45)
        return -self.creux * (1 - self.quille * k * k * (1 if t > .5 else .75))

    def x(self, t, z):
        h = borne((z - self.K(t)) / (self.pont(t) - self.K(t)), 0, 1.7)
        return -self.L / 2 + self.L * t + self.rb * borne((t - .65) / .35) ** 2 * h - self.rs * borne((.35 - t) / .35) ** 2 * h

    def t_de(self, x):
        return borne((x + self.L / 2) / self.L)

    def yz(self, t, v):
        return self.demi(t) * (1 - (1 - v) ** 2.3), lerp(self.K(t), self.pont(t), v ** 1.65)

    def normale(self, t, v):
        a, b = self.yz(t, max(0, v - .02)), self.yz(t, min(1, v + .02))
        dy, dz = b[0] - a[0], b[1] - a[1]
        n = math.hypot(dy, dz) or 1
        return (dz / n, -dy / n)


def lisse(m, cle, sections):
    """Barre continue et fermée : sections = [4 points] le long de la barre."""
    P = [p for s in sections for p in s]
    F = [(i * 4 + j, i * 4 + (j + 1) % 4, (i + 1) * 4 + (j + 1) % 4, (i + 1) * 4 + j) for i in range(len(sections) - 1) for j in range(4)]
    n = 4 * (len(sections) - 1)
    m.ajoute(cle, P, F + [(3, 2, 1, 0), (n, n + 1, n + 2, n + 3)])


def borde(m, c, nv, N, ep, clin, cles, sous="Carene"):
    """Bordé à clin : une planche courbe fermée par virure et par bord."""
    V = [(j / nv) for j in range(nv + 1)]
    for j in range(nv):
        v0, v1 = V[j], V[j + 1]
        zm = c.yz(.5, v1)[1]
        cle = sous if zm <= .35 else cles(j, nv)
        for s in (-1, 1):
            S = []
            for i in range(N + 1):
                t = i / N
                sec = []
                for v, d in ((v0, clin), (v1, 0.0), (v1, -ep), (v0, -ep)):
                    y, z = c.yz(t, v)
                    ny, nz = c.normale(t, v)
                    sec.append((c.x(t, z), s * (y + ny * d), z + nz * d))
                S.append(sec)
            lisse(m, cle, S)


def tableau_arriere(m, c, cle, t=0.0, ep=.6, nv=8):
    """Panneau plat qui ferme la poupe (ou la proue)."""
    P = [c.yz(t, j / nv) for j in range(nv + 1)]
    for j in range(nv):
        (y0, z0), (y1, z1) = P[j], P[j + 1]
        x0, x1 = c.x(t, z0), c.x(t, z1)
        k = .12
        m.hexa(cle if (z1 > .35) else "Carene",
               [(x0 - ep / 2, -y0 - k, z0), (x0 + ep / 2, -y0 - k, z0), (x0 + ep / 2, y0 + k, z0), (x0 - ep / 2, y0 + k, z0)],
               [(x1 - ep / 2, -y1 - k, z1), (x1 + ep / 2, -y1 - k, z1), (x1 + ep / 2, y1 + k, z1), (x1 - ep / 2, y1 + k, z1)])


def etrave(m, c, t, w, haut, cle="CheneB"):
    """Étrave ou étambot : pièce courbe de la quille au-dessus du pont."""
    pts = [(0.0, c.K(t) - .2)]
    zs = [lerp(c.K(t), c.pont(t), k / 6) for k in range(1, 7)] + [c.pont(t) + haut]
    pts = [Vector((c.x(t, z), 0, z)) for z in [c.K(t) - .1] + zs]
    for a, b in zip(pts, pts[1:]):
        m.poutre(cle, a, b + (b - a).normalized() * .25, w, w, haut=(0, 1, 0))
    return pts[-1]


def quille(m, c, N, w=.7):
    P = [(c.x(i / N, c.K(i / N)), 0, c.K(i / N) - .15) for i in range(N + 1)]
    for a, b in zip(P, P[1:]):
        m.poutre("Carene", a, b, w, w * 1.3)


def pont(m, c, t0, t1, N, nl, zf=None, marge=.3, ep=.5, col=True, cles=("Pont", "PontB")):
    """Pont de planches courbes entre t0 et t1, à la hauteur zf(t) (défaut : le livet)."""
    zf = zf or c.pont
    T = [lerp(t0, t1, i / N) for i in range(N + 1)]

    def demi(t):
        return max(.15, c.demi(t) - marge)
    for k in range(nl):
        a, b = -1 + 2 * k / nl, -1 + 2 * (k + 1) / nl
        dz = .03 * (k % 2)
        S = []
        for t in T:
            z = zf(t) + dz
            x, h = c.x(t, z), demi(t)
            S.append([(x, a * h + .03, z - ep), (x, b * h - .03, z - ep), (x, b * h - .03, z), (x, a * h + .03, z)])
        lisse(m, cles[k % 2], S)
    S = []                                                   # fond continu sous les joints
    for t in T:
        z = zf(t) - ep * .7
        S.append([(c.x(t, z), -demi(t), z - .2), (c.x(t, z), demi(t), z - .2), (c.x(t, z), demi(t), z), (c.x(t, z), -demi(t), z)])
    lisse(m, "PontB", S)
    if col:
        n = max(1, round((t1 - t0) * c.L / 9))
        for i in range(n):
            a, b = lerp(t0, t1, i / n), lerp(t0, t1, (i + 1) / n)
            za, zb = zf(a), zf(b)
            m.col_rampe((c.x(a, za) - .05, 0, za), (c.x(b, zb) + .05, 0, zb), demi(a) + demi(b), 1.0)


def pavois(m, c, t0, t1, N, H, zf=None, trou=None, lisse_cle="Dore", planche="Chene", bas=-.35, poteaux=True, col=True, hcol=None):
    """Pavois au-dessus du pont : deux planches, des montants et une lisse ; trou = (xa, xb) côté -Y (passerelle)."""
    zf = zf or c.pont
    for s in (-1, 1):
        coupes = [(t0, t1)]
        if trou and s < 0:
            coupes = [(t0, c.t_de(trou[0])), (c.t_de(trou[1]), t1)]
        for a, b in coupes:
            n = max(1, round(N * (b - a) / (t1 - t0)))
            T = [lerp(a, b, i / n) for i in range(n + 1)]

            def barre(cle, z0, z1, yi, ye):
                S = []
                for t in T:
                    z, h = zf(t), c.demi(t)
                    S.append([(c.x(t, z + z0), s * (h + yi), z + z0), (c.x(t, z + z0), s * (h + ye), z + z0),
                              (c.x(t, z + z1), s * (h + ye), z + z1), (c.x(t, z + z1), s * max(.0, h + yi), z + z1)])
                lisse(m, cle, S)
            barre(planche, bas, H * .55, -.3, .08)
            if H > 1.4:
                barre("CheneB", H * .62, H - .2, -.26, .02)
            barre(lisse_cle, H - .25, H + .12, -.45, .25)
            if poteaux and not m.lod:
                k = max(1, round((b - a) * c.L / 4.5))
                for i in range(k + 1):
                    t = lerp(a, b, i / k)
                    z = zf(t)
                    m.bc("CheneB", c.x(t, z + H / 2), s * max(0, c.demi(t) - .28), z + H / 2, .5, .45, H + .1)
            if col:
                k = max(1, round((b - a) * c.L / 8))
                for i in range(k):
                    ta, tb = lerp(a, b, i / k), lerp(a, b, (i + 1) / k)
                    pa = Vector((c.x(ta, zf(ta)), s * c.demi(ta), 0))
                    pb = Vector((c.x(tb, zf(tb)), s * c.demi(tb), 0))
                    d, o = pb - pa, (pa + pb) / 2
                    zz, hh = (zf(ta) + zf(tb)) / 2, hcol or max(H + .2, 3.0)
                    m.col((o.x, o.y, zz + hh / 2 - .2), (d.length + .2, .6, hh + .4), math.degrees(math.atan2(d.y, d.x)))


def chateau(m, c, t0, t1, zc, N, nl, bout, escaliers=(), largeur_esc=4.5, H=2.8, creneaux=False, portes=True, paroi="Chene", accent="Bleu"):
    """Superstructure (dunette ou gaillard) : murs de planches, pont à z = zc, cloison du côté `bout` (+1 : vers la proue)."""
    n = max(2, round(N * (t1 - t0)))
    T = [lerp(t0, t1, i / n) for i in range(n + 1)]
    z0 = max(c.pont(t0), c.pont(t1)) - .2
    nb = 2 if m.lod else max(2, round((zc - z0) / 1.4))
    for k in range(nb):
        for s in (-1, 1):
            S = []
            for t in T:
                za, zb = lerp(c.pont(t) - .3, zc, k / nb), lerp(c.pont(t) - .3, zc, (k + 1) / nb)
                h = c.demi(t)
                S.append([(c.x(t, za), s * (h - .35), za), (c.x(t, za), s * (h + .2), za), (c.x(t, zb), s * (h + .06), zb), (c.x(t, zb), s * (h - .35), zb)])
            lisse(m, accent if k == nb - 1 else (paroi if k % 2 else "CheneB"), S)
    for s in (-1, 1):                                        # collisions des murs
        k = max(1, round((t1 - t0) * c.L / 8))
        for i in range(k):
            a, b = lerp(t0, t1, i / k), lerp(t0, t1, (i + 1) / k)
            pa, pb = Vector((c.x(a, zc), s * c.demi(a), 0)), Vector((c.x(b, zc), s * c.demi(b), 0))
            d, o = pb - pa, (pa + pb) / 2
            bas = c.pont((a + b) / 2)
            m.col((o.x, o.y, (bas + zc) / 2), (d.length + .2, .7, zc - bas), math.degrees(math.atan2(d.y, d.x)))
    pont(m, c, t0, t1, n, nl, lambda t: zc, marge=.2)
    pavois(m, c, t0, t1, n, H, lambda t: zc, lisse_cle="Dore", planche=paroi, bas=-.1, hcol=3.2)
    if creneaux:
        for s in (-1, 1):
            k = max(1, round((t1 - t0) * c.L / 3.2))
            for i in range(k):
                t = lerp(t0, t1, (i + .5) / k)
                m.bc("Rouge" if i % 2 else "Blanc", c.x(t, zc + H + .7), s * (c.demi(t) - .1), zc + H + .65, 1.7, .5, 1.2)
    te = t0 if bout > 0 else t1                             # bout fermé à l'autre extrémité (la poupe a son tableau)
    if te > .001:
        xe, he = c.x(te, zc), c.demi(te)
        m.bc("CheneB", xe, 0, (c.pont(te) + zc) / 2 - .15, .45, 2 * he, zc - c.pont(te) + .3)
        rambarde(m, (xe, -he + .2, zc), (xe, he - .2, zc), 2.8)
    # cloison vers le pont principal
    tb = t1 if bout > 0 else t0
    xb, h, bas = c.x(tb, zc), c.demi(tb), c.pont(tb) - .3
    k = max(3, round(2 * h / 1.6))
    for i in range(k):
        y = -h + 2 * h * (i + .5) / k
        m.bc(paroi if i % 2 else "CheneB", xb - bout * .3, y, (bas + zc) / 2, .5, 2 * h / k - .05, zc - bas)
    m.col((xb - bout * .3, 0, (bas + zc) / 2), (.6, 2 * h, zc - bas))
    m.poutre(accent, (xb, -h, zc - .25), (xb, h, zc - .25), .5, .5)
    libre = h - (largeur_esc + .8 if escaliers else .4)      # porte close et hublots entre les escaliers
    if portes and not m.lod:
        zs = c.pont(tb)
        for y, w, hh in ((0.0, 3.0, min(4.6, zc - zs - .7)),):
            m.bc("Wood", xb + bout * .02, y, zs + hh / 2, .3, w + .7, hh + .3)
            for i in range(4):
                m.bc(accent, xb + bout * .16, y - w / 2 + w / 4 * (i + .5), zs + hh / 2, .2, w / 4 - .06, hh)
            for dz in (.25, .75):
                m.bc("Trim", xb + bout * .3, y, zs + hh * dz, .1, w, .25)
        if libre > 3.4:
            for y in (-3.4, 3.4):
                m.bc("Dore", xb + bout * .02, y, zs + 3.2, .3, 1.9, 1.9)
                m.bc("Glow", xb + bout * .1, y, zs + 3.2, .3, 1.4, 1.4)
                m.bc("Wood", xb + bout * .2, y, zs + 3.2, .2, .14, 1.4), m.bc("Wood", xb + bout * .2, y, zs + 3.2, .2, 1.4, .14)
    # rambarde du haut de cloison, ouverte devant les escaliers
    trous = [(y - largeur_esc / 2, y + largeur_esc / 2) for y in escaliers]
    y = -h + .3
    for a, b in sorted(trous) + [(h - .3, h)]:
        if a - y > .8:
            rambarde(m, (xb - bout * .2, y, zc), (xb - bout * .2, a, zc), 2.8)
        y = b
    for ye in escaliers:
        zs = c.pont(tb)
        escalier(m, (xb + bout * (zc - zs) * 1.45, ye, zs), (xb, ye, zc), largeur_esc)


def rambarde(m, a, b, h=2.8, col=True, cle="Dore"):
    a, b = Vector(a), Vector(b)
    d = b - a
    n = max(1, round(d.length / 1.7))
    if m.lod < 2:
        for i in range(n + 1):
            p = a + d * (i / n)
            if i in (0, n):
                m.bc("CheneB", p.x, p.y, p.z + h / 2, .45, .45, h)
            elif not m.lod:
                m.tour("CheneB", [(.14, 0), (.24, h * .3), (.12, h * .6), (.16, h - .2)], 6, p.x, p.y, p.z)
    m.poutre(cle, a + Vector((0, 0, h)), b + Vector((0, 0, h)), .4, .35)
    if col:
        m.col(tuple((a + b) / 2 + Vector((0, 0, h / 2 + .1))), (d.length + .2, .4, h + .2), math.degrees(math.atan2(d.y, d.x)))


def escalier(m, pied, haut, w):
    """Escalier droit le long de X, du pont (pied) au pont supérieur (haut), avec limons et mains courantes."""
    a, b = Vector(pied), Vector(haut)
    n = max(3, round((b.z - a.z) / .75))
    for i in range(n):
        p = a.lerp(b, (i + .5) / n)
        z = lerp(a.z, b.z, (i + 1) / n)
        m.bc("PontB" if i % 2 else "Pont", p.x, p.y, z - .2, abs(b.x - a.x) / n + .15, w, .4)
    for s in (-1, 1):
        q = Vector((0, s * (w / 2 + .1), 0))
        m.poutre("CheneB", a + q + Vector((0, 0, .1)), b + q + Vector((0, 0, -.3)), .4, 1.1)
        if m.lod < 2:
            for k in (.08, .52, .95):
                p = a.lerp(b, k) + q
                m.bc("CheneB", p.x, p.y, p.z + 1.5, .35, .35, 2.9)
            m.poutre("Dore", a.lerp(b, .08) + q + Vector((0, 0, 2.9)), b.lerp(a, .05) + q + Vector((0, 0, 2.9)), .35, .35)
        m.col_rampe(tuple(a + q * 1.1 + Vector((0, 0, 3.0))), tuple(b + q * 1.1 + Vector((0, 0, 3.0))), .35, 3.0)
    m.col_rampe(tuple(a), tuple(b), w, .8)


def passerelle(m, c, x, zq=5.0, lg=4.6):
    """Planche à tasseaux entre le pavois (-Y) et le quai à z = zq."""
    t = c.t_de(x)
    z0, y0 = c.pont(t), -c.demi(t) + .2
    ya = y0 - 3.0 - lg - .8 if z0 >= zq else -(c.b + 3.8)      # pont sous le quai : la planche s'arrête au bord
    a, b = Vector((x, ya, zq + .2)), Vector((x, y0, z0 + .08))
    W = 4.4
    for i in range(5):
        dx = -W / 2 + W / 5 * (i + .5)
        m.poutre("Pont" if i % 2 else "PontB", a + Vector((dx, 0, -.18)), b + Vector((dx, 0, -.18)), W / 5 - .06, .36)
    if m.lod < 2:
        n = int((b - a).length / 1.2)
        for i in range(1, n):
            p = a.lerp(b, i / n)
            m.bc("Wood", p.x, p.y, p.z + .06, W, .28, .16)
        for s in (-1, 1):
            q = Vector((s * (W / 2 + .15), 0, 0))
            m.poutre("CheneB", a + q + Vector((0, 0, -.2)), b + q + Vector((0, 0, -.2)), .35, .6)
            for k in (.04, .5, .96):
                p = a.lerp(b, k) + q
                m.tour("Mat", [(.2, 0), (.18, 2.9), (.3, 3.0), (.05, 3.3)], 6, p.x, p.y, p.z - .2)
            m.tube("Corde", [tuple(a.lerp(b, k) + q + Vector((0, 0, 2.6 - .35 * abs(math.sin(k * TAU))))) for k in (.04, .16, .28, .39, .5, .62, .73, .84, .96)], .13, 4)
    m.col_rampe(tuple(a), tuple(b), W, .6)
    for s in (-1, 1):
        q = Vector((s * (W / 2 + .2), 0, 2.8))
        m.col_rampe(tuple(a + q), tuple(b + q), .3, 2.6)
    m.point("passerelle_quai", a.x, a.y, zq), m.point("passerelle_bord", b.x, b.y, z0)


# ================================================================================================ gréement et objets
def corde(m, a, b, r=.12, fleche=0.0, cle="Hauban", n=None):
    a, b = Vector(a), Vector(b)
    n = n or (1 if not fleche else 6)
    if m.lod:
        n = min(n, 2)
    P = [tuple(a.lerp(b, i / n) - Vector((0, 0, fleche * math.sin(math.pi * i / n)))) for i in range(n + 1)]
    m.tube(cle, P, r, 3)


def haubans(m, c, x, zh, zp, H, nb=3, pas=3.2, recul=1.0):
    """Haubans des deux bords, avec leurs enfléchures."""
    for s in (-1, 1):
        haut = Vector((x, s * .7, zh))
        pieds = []
        for i in range(nb):
            xx = x - recul - i * pas
            t = c.t_de(xx)
            pieds.append(Vector((c.x(t, zp(t) + H), s * (c.demi(t) + .15), zp(t) + H)))
        for p in pieds:
            corde(m, p, haut, .14)
            if not m.lod:
                m.bc("Trim", p.x, p.y, p.z - .1, .5, .5, .8)
        if not m.lod:
            a, b = pieds[0], pieds[-1]
            k = int((zh - a.z) / 3.2)
            for j in range(1, k):
                u = j / k
                corde(m, a.lerp(haut, u), b.lerp(haut, u), .08)


def ferlee(m, a, b, r, cle="Voile", cle2=None, liens=7):
    """Voile roulée sous une vergue : boudin irrégulier étranglé par ses rabans."""
    a, b = Vector(a), Vector(b)
    n = liens * (1 if m.lod == 2 else 2 if m.lod else 4)
    cotes = 5 if m.lod else 6

    def gonfle(u):
        q = abs(math.sin(math.pi * u * liens))
        return r * (.78 + .2 * q ** .5) * (.55 + .45 * math.sin(math.pi * u) ** .5)
    for j in range(liens):
        u0, u1 = j / liens, (j + 1) / liens
        k = n // liens
        P = [tuple(a.lerp(b, lerp(u0, u1, i / k)) - Vector((0, 0, .25 * math.sin(math.pi * i / k)))) for i in range(k + 1)]
        m.tube(cle2 if (cle2 and j % 3 == 1) else cle, P, lambda t, u0=u0, u1=u1: gonfle(lerp(u0, u1, t)), cotes)
        if not m.lod and j:
            d = (b - a).normalized()
            s = d.orthogonal().normalized()
            q = d.cross(s)
            o = a.lerp(b, u0)
            m.tube("Corde", [tuple(o + (s * math.cos(TAU * i / 8) + q * math.sin(TAU * i / 8)) * r * .74) for i in range(9)], .11, 3, False)


def vergue(m, x, z, demi, rz, r=.55, voile=1.4, cle="Voile", cle2=None, haut=None):
    """Vergue brassée (rz degrés) avec sa voile ferlée dessous et ses balancines."""
    u = Vector((math.sin(math.radians(rz)), math.cos(math.radians(rz)), 0))
    o = Vector((x + .9, 0, z))
    for s in (-1, 1):
        m.cyl("Mat", o, o + u * s * demi, r, r * .55, 8)
        if not m.lod:
            m.tour("Trim", [(r * .62, 0), (r * .62, .35)], 8, *(o + u * s * (demi - .2) - Vector((0, 0, .15))))
        if haut and m.lod < 2:
            corde(m, o + u * s * (demi - .3), (x, 0, haut), .09)
    ferlee(m, o - u * demi * .86 - Vector((0, 0, r + voile * .55)), o + u * demi * .86 - Vector((0, 0, r + voile * .55)), voile, cle, cle2,
           liens=max(4, round(demi / 2.4)))


def mat(m, x, zb, zt, r, hune=None, col=True):
    """Mât (bas mât, hune, mât de hune) avec ses cercles de fer et sa pomme dorée."""
    zm = hune or lerp(zb, zt, .62)
    m.cyl("Mat", (x, 0, zb - .5), (x, 0, zm + 1.6), r, r * .78, 10)
    m.cyl("Mat", (x + r * .9, 0, zm - .4), (x + r * .9, 0, zt), r * .62, r * .34, 8)
    m.tour("Dore", [(r * .35, 0), (r * .62, .4), (r * .4, .9), (.05, 1.15)], 8, x + r * .9, 0, zt - .05)
    if m.lod < 2:
        for k in range(int((zm - zb) / 7)):
            m.tour("Trim", [(r * .98, 0), (r * 1.08, .25), (r * .98, .5)], 10, x, 0, zb + 5 + k * 7)
    if hune:
        m.tour("CheneB", [(r, -.5), (r * 2.6, 0), (r * 2.8, .5), (r * 2.5, .5), (r * .8, .45)], 10, x + .3, 0, zm)
        if not m.lod:
            for i in range(10):
                a = TAU * i / 10
                m.bc("CheneB", x + .3 + r * 2.65 * math.cos(a), r * 2.65 * math.sin(a), zm + 1.3, .22, .22, 1.8)
            m.anneau("Dore", (x + .3, 0, zm + 2.2), r * 2.65, .16, 10, 4)
    if col:
        m.col((x, 0, (zb + min(zm, zb + 20)) / 2), (r * 1.8, r * 1.8, min(zm, zb + 20) - zb))


def fanion(m, x, z, lg, h, cle="VoileR"):
    n = 3 if m.lod else 8
    P, F = [], []
    for i in range(n + 1):
        u = i / n
        y = .8 * math.sin(u * 7) * u
        w = h * (1 - .8 * u)
        zz = z - .7 * u * u
        P += [(x - lg * u, y, zz - w / 2), (x - lg * u, y, zz + w / 2)]
    F = [(2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1) for i in range(n)]
    m.toile(cle, P, F, .12)


def lanterne(m, x, y, z, e=1.0, pied=0.0, lumiere=True):
    """Lanterne : cage de fer, cœur qui brille, chapeau ; `pied` = hauteur d'un poteau dessous."""
    if pied:
        m.cyl("Trim", (x, y, z - pied), (x, y, z), .14 * e, .14 * e, 6)
    m.tour("Trim", [(.25 * e, 0), (.55 * e, .12 * e), (.55 * e, .25 * e)], 8, x, y, z)
    m.tour("Glow", [(.4 * e, .22 * e), (.55 * e, .7 * e), (.42 * e, 1.25 * e)], 8, x, y, z)
    if m.lod < 2:
        for i in range(4):
            a = TAU * (i + .5) / 4
            m.poutre("Trim", (x + .46 * e * math.cos(a), y + .46 * e * math.sin(a), z + .2 * e), (x + .48 * e * math.cos(a), y + .48 * e * math.sin(a), z + 1.3 * e), .1 * e)
    m.tour("Trim", [(.68 * e, 1.2 * e), (.45 * e, 1.5 * e), (.12 * e, 1.75 * e), (.18 * e, 1.95 * e), (.03, 2.05 * e)], 8, x, y, z)
    if lumiere:
        m.lumiere(x, y, z + .7 * e, 20, 1.2)


def filet(m, A, B_, C, D, nu=8, nv=6, creux=1.0, r=.07, lieges=True, cle="Filet"):
    """Filet tendu entre quatre coins (A-B en haut, D-C en bas)."""
    A, B_, C, D = (Vector(p) for p in (A, B_, C, D))
    if m.lod:
        nu, nv = max(2, nu // 2), max(2, nv // 2)
        r *= 1.5

    def p(u, v):
        return A.lerp(B_, u).lerp(D.lerp(C, u), v) - Vector((0, 0, creux * math.sin(math.pi * u) * math.sin(math.pi * (.2 + .8 * v))))
    for i in range(nu + 1):
        m.tube(cle, [tuple(p(i / nu, j / nv)) for j in range(nv + 1)], r, 3)
    for j in range(nv + 1):
        m.tube(cle, [tuple(p(i / nu, j / nv)) for i in range(nu + 1)], r * (1.8 if not j else 1), 3)
    if lieges and not m.lod:
        for i in range(0, nu + 1, 2):
            q = p(i / nu, 0)
            m.tour("WoodB", [(.05, -.28), (.28, 0), (.05, .28)], 6, q.x, q.y, q.z)


def ecoutille(m, x, z, lx, ly):
    """Écoutille fermée : surbau et caillebotis."""
    for s in (-1, 1):
        m.biseau("CheneB", (x, s * ly / 2, z + .45), (lx + .5, .5, .9), .08)
        m.biseau("CheneB", (x + s * lx / 2, 0, z + .45), (.5, ly - .5, .9), .08)
    m.bc("Wood", x, 0, z + .4, lx - .4, ly - .4, .5)
    if not m.lod:
        for i in range(int(lx / .9)):
            m.bc("WoodB", x - lx / 2 + .7 + i * .9, 0, z + .73, .35, ly - .5, .14)
        for i in range(int(ly / .9)):
            m.bc("WoodB", x, -ly / 2 + .7 + i * .9, z + .78, lx - .5, .3, .12)
    m.col((x, 0, z + .45), (lx + .5, ly + .5, .9))


def tonneaux(m, pts, z, r=1.05, h=2.7):
    for x, y in pts:
        n = 8 if r < .9 else 10
        m.tour("WoodB", [(r * .8, -.05), (r, h * .5), (r * .8, h)], n, x, y, z)
        if m.lod < 2:
            for q in (.2, .8):
                k = r * (.8 + .4 * min(q, 1 - q)) + .03
                m.tour("Trim", [(k - .02, h * q - .11), (k + .03, h * q + .11)], n, x, y, z, bouchons=True)
        m.bc("Wood", x, y, z + h + .03, r * 1.05, r * 1.05, .1, 25)
        m.col((x, y, z + h / 2), (r * 1.8, r * 1.8, h))


def caisses(m, L, z):
    for x, y, t, rz in L:
        m.caisse(x, y, z - .05, t, rz)
        m.col((x, y, z + t[2] / 2), t, rz)


def rouleau(m, x, y, z, r=1.0, tours=3):
    """Glène de cordage."""
    if m.lod == 2:
        return
    for i in range(tours):
        m.anneau("Corde", (x, y, z + .14 + i * .22), r - i * .09, .14, 10, 3)


def amarre(m, c, x, H, xq, yq, zq=5.0, nom="amarre"):
    t = c.t_de(x)
    z = c.pont(t)
    y = -c.demi(t)
    bitte = (x, y + 1.0, z)
    m.tour("Wood", [(.35, 0), (.3, .9), (.5, 1.1), (.1, 1.35)], 8, *bitte)
    m.tube("Corde", [(x, y + 1.0, z + .9), (x, y - .4, z + H + .25)], .2, 4)
    corde(m, (x, y - .4, z + H + .25), (xq, yq, zq + .15), .2, 1.4, "Corde", 8)
    m.point(nom + "_bord", *bitte), m.point(nom + "_quai", xq, yq, zq)


def ancre(m, x, y, z, e=1.0):
    with m.a(x, y, z, e=e):
        m.poutre("Trim", (0, 0, -3), (0, 0, 2), .4)
        m.poutre("Wood", (-1.6, 0, 1.4), (1.6, 0, 1.4), .45)
        for s in (-1, 1):
            m.poutre("Trim", (0, 0, -3), (s * 1.6, 0, -1.9), .4)
            m.poutre("Trim", (s * 1.6, 0, -1.9), (s * 1.75, 0, -1.0), .3)
        m.anneau("Trim", (0, 0, 2.4), .45, .13, 8, 4, "Y")


def gouvernail(m, c, h):
    y0 = c.x(0, 0)
    m.hexa("Carene", [(y0 - 2.6, -.3, c.K(0) + .2), (c.x(0, c.K(0)) - .2, -.3, c.K(0)), (c.x(0, c.K(0)) - .2, .3, c.K(0)), (y0 - 2.6, .3, c.K(0) + .2)],
           [(y0 - 1.4, -.3, h), (y0 - .4, -.3, h), (y0 - .4, .3, h), (y0 - 1.4, .3, h)])
    if not m.lod:
        for z in (.5, h * .6):
            m.bc("Trim", y0 - .9, 0, z, 1.6, .8, .35)


def bloc_collisions_coque(m, c, t0=.08, t1=.92, n=6):
    """Le volume sous le pont, plein (personne n'y entre)."""
    for i in range(n):
        a, b = lerp(t0, t1, i / n), lerp(t0, t1, (i + 1) / n)
        t = (a + b) / 2
        bas, haut = c.K(t) * .7, c.pont(t) - 1.1
        m.col((c.x(t, 0), 0, (bas + haut) / 2), ((b - a) * c.L, (c.demi(a) + c.demi(b)) * .86, haut - bas))


# ================================================================================================ trois-mâts
@modele("trois_mats_passeurs", "navire", "Grand trois-mâts des Passeurs : pont praticable, deux escaliers vers la dunette, deux vers le gaillard d'avant ; écoutilles et portes closes.",
        longueur_coque=124, largeur=30, tirant_eau=9)
def trois_mats(m):
    L2 = m.lod == 2
    c = Coque(124, 15.0, 9.0, 7.0, 1.0, tableau=.6, rb=6.0, rs=4.0)
    N = (22, 14, 8)[m.lod]
    borde(m, c, (11, 6, 4)[m.lod], N, .6, .14, lambda j, n: "Dore" if j == n - 2 and n > 4 else ("Bleu" if j == n - 1 else ("Chene" if j % 2 else "CheneB")))
    quille(m, c, max(6, N // 2), 1.1)
    tableau_arriere(m, c, "CheneB", 0.0, .8, 5 if m.lod else 9)
    etrave(m, c, 1.0, 1.4, 4.5)
    pont(m, c, 0.0, .985, N, (12, 6, 4)[m.lod])
    bloc_collisions_coque(m, c)
    gx = 9.0
    t_du, t_ga = c.t_de(-32), c.t_de(35)
    pavois(m, c, t_du, t_ga, N, 3.0, trou=(gx - 2.6, gx + 2.6))
    pavois(m, c, t_ga, .99, N, 0.6, col=False, poteaux=False)
    zu, zf = 13.5, 11.8
    chateau(m, c, 0.0, t_du, zu, N, (10, 5, 4)[m.lod], +1, escaliers=(-8.6, 8.6), accent="Bleu")
    chateau(m, c, t_ga, .965, zf, N, (8, 4, 3)[m.lod], -1, escaliers=(-6.0, 6.0), largeur_esc=4.0, portes=True, accent="Bleu")
    # poupe : tableau haut, fenêtres éclairées, filets dorés, trois fanaux
    x0 = c.x(0, zu) - .1
    h = c.demi(0)
    for i in range(10 if not L2 else 4):
        k = 10 if not L2 else 4
        y = -h + 2 * h * (i + .5) / k
        m.bc("Chene" if i % 2 else "CheneB", x0 + .2, y, (c.pont(0) + zu + 3.0) / 2 - .2, .7, 2 * h / k - .05, zu + 3.0 - c.pont(0) + .2)
    m.col((x0 + .2, 0, (c.pont(0) + zu + 3.0) / 2), (.8, 2 * h, zu + 3.0 - c.pont(0)))
    for z in (c.pont(0) + .2, zu - .4, zu + 3.0):
        m.poutre("Dore", (x0 - .15, -h - .3, z), (x0 - .15, h + .3, z), .6, .6)
    if not L2:
        for y in (-6.0, -3.0, 0.0, 3.0, 6.0):
            m.bc("Dore", x0 - .15, y, 10.6, .3, 2.4, 3.2)
            m.bc("Glow", x0 - .3, y, 10.6, .2, 1.8, 2.6)
            m.bc("Wood", x0 - .42, y, 10.6, .14, .18, 2.6), m.bc("Wood", x0 - .42, y, 10.6, .14, 1.8, .18)
    for y, z in ((-h + .8, zu + 3.2), (0.0, zu + 4.4), (h - .8, zu + 3.2)):
        lanterne(m, x0, y, z, 1.6, pied=1.4 if y == 0 else 0)
    gouvernail(m, c, 4.0)
    # mâts, vergues, voiles ferlées
    zmg, zmm, zma = 46.0, 41.0, 37.0
    mat(m, -5.0, c.pont(.46), 98.0, 1.55, zmg)
    mat(m, 24.0, c.pont(.7), 85.0, 1.4, zmm)
    mat(m, -42.0, zu, 70.0, 1.15, zma)
    for x, z, demi, r, v, hh in ((-5, 31, 22, .75, 1.7, 46), (-5, 61, 16, .6, 1.3, 78), (-5, 80, 11, .45, .95, 95),
                                 (24, 28, 20, .7, 1.6, 41), (24, 54, 14.5, .55, 1.2, 70), (24, 70, 10, .4, .9, 82),
                                 (-42, 46, 12.5, .5, 1.1, 60)):
        vergue(m, x, z, demi, 24, r, v, "Voile", None, hh)
    # voile d'artimon (corne et gui) ferlée
    m.cyl("Mat", (-43, 0, zu + 7.5), (-59, 0, zu + 8.5), .5, .35, 8)
    ferlee(m, (-44, 0, zu + 8.7), (-57, 0, zu + 9.5), 1.0, "Voile", liens=5)
    # beaupré et focs
    zb0 = c.pont(1.0) + 2.0
    B0, B1 = Vector((c.x(1, zb0) - 8, 0, zb0 + .6)), Vector((c.x(1, zb0) + 27, 0, zb0 + 12))
    m.cyl("Mat", B0, B1, 1.0, .4, 9)
    for k, (x, z) in zip((.98, .75, .52), ((-5 + 0, 60), (24, 78), (24, 56))):
        if x == 24:
            corde(m, B0.lerp(B1, k), (x + 1.2, 0, z), .15)
    ferlee(m, B0.lerp(B1, .5) + Vector((0, 0, 1.2)), B0.lerp(B1, .94) + Vector((0, 0, 1.0)), .75, "Voile", liens=5)
    corde(m, B1, (c.x(1, 2), 0, 2.0), .16)
    # étais
    corde(m, (24, 0, zmm), (-5, 0, c.pont(.5) + 28), .16), corde(m, (-4, 0, 96), (25, 0, 70), .12), corde(m, (-5, 0, zmg), (-42, 0, zu + 16), .16)
    corde(m, (-42, 0, 68), (-5, 0, 78), .1), corde(m, (-42, 0, 68), (c.x(0, zu) - 1, 0, zu + 3.2), .12)
    zp = c.pont
    haubans(m, c, -5.0, zmg - .5, zp, 3.0, 4, 2.8)
    haubans(m, c, 24.0, zmm - .5, zp, 3.0, 3, 2.8)
    haubans(m, c, -42.0, zma - .5, lambda t: zu, 2.8, 3, 2.6)
    fanion(m, -3.6, 101.0, 17, 3.4, "VoileR"), fanion(m, 25.2, 87.5, 11, 2.4, "VoileV"), fanion(m, -40.9, 72.5, 9, 2.2, "Voile")
    # figure de proue : la mouette des Passeurs
    p = Vector((c.x(1, c.pont(1)) + 1.6, 0, c.pont(1) + 1.2))
    m.tour("Blanc", [(.1, -1.6), (.75, -.6), (.85, .4), (.45, 1.2), (.6, 1.8), (.05, 2.4)], 8, p.x, 0, p.z, m=Matrix.Rotation(math.radians(45), 4, "Y"))
    for s in (-1, 1):
        m.toile("Blanc", [(p.x - .2, s * .6, p.z), (p.x - 3.6, s * 2.6, p.z + 2.6), (p.x - 4.8, s * 1.6, p.z + .9), (p.x - 2.0, s * .6, p.z - .6)], [(0, 1, 2, 3)], .3)
    m.tour("Dore", [(.02, 0), (.3, .5), (.02, 1.2)], 6, p.x + 1.55, 0, p.z + 1.6, m=Matrix.Rotation(math.radians(90), 4, "Y"))
    # pont : écoutilles, cabestan, barre, chaloupe, cargaison, filets, fanaux
    ecoutille(m, 13.0, c.pont(c.t_de(13)), 7.0, 8.0)
    ecoutille(m, -14.0, c.pont(c.t_de(-14)), 6.0, 7.0)
    zc = c.pont(c.t_de(2))
    m.tour("CheneB", [(1.9, 0), (1.9, .5), (1.0, .8), (.8, 2.3), (1.35, 2.6), (1.35, 3.3), (.5, 3.5)], 10, 2.5, 0, zc)
    m.col((2.5, 0, zc + 1.7), (3.0, 3.0, 3.4))
    if not L2:
        for i in range(6):
            a = TAU * i / 6
            m.poutre("WoodB", (2.5, 0, zc + 2.95), (2.5 + 3.0 * math.cos(a), 3.0 * math.sin(a), zc + 2.95), .28)
        # barre à roue sur la dunette
        m.bc("CheneB", -36.0, 0, zu + 1.4, 1.0, 1.4, 2.8)
        m.anneau("Dore", (-35.2, 0, zu + 3.0), 1.7, .2, 14, 5, "X")
        for i in range(8):
            a = TAU * i / 8
            m.poutre("WoodB", (-35.2, 0, zu + 3.0), (-35.2, 2.2 * math.cos(a), zu + 3.0 + 2.2 * math.sin(a)), .2)
        m.col((-35.6, 0, zu + 2.0), (1.6, 3.4, 4.0))
        lanterne(m, -32.2, -11.2, zu + 2.95, 1.0), lanterne(m, -32.2, 11.2, zu + 2.95, 1.0)
        lanterne(m, 35.2, -9.0, zf + 2.95, 1.0), lanterne(m, 35.2, 9.0, zf + 2.95, 1.0)
    lanterne(m, gx + 3.4, -c.demi(c.t_de(gx + 3.4)) + .2, c.pont(.5) + 3.2, 1.1)
    z = c.pont(.55)
    tonneaux(m, ((18.5, 11.2), (20.8, 11.0), (19.6, 8.9)), z)
    tonneaux(m, ((-19.0, -11.6), (-21.4, -11.4)), c.pont(.33))
    tonneaux(m, ((43.0, 2.6), (45.2, 1.2)), zf)
    caisses(m, ((-18.0, 11.0, (3.0, 2.6, 2.4), 8), (-21.5, 10.8, (2.2, 2.2, 1.8), -12), (1.5, 11.3, (2.6, 2.2, 2.0), 3)), c.pont(.4))
    if not L2:
        for x, y in ((-6.0, 11.5), (28.0, -9.5)):
            rouleau(m, x, y, c.pont(c.t_de(x)), 1.4)
        m.sac(-19.5, 8.2, c.pont(.34), 1.2)
        filet(m, (13.0, 13.6, c.pont(.6) + 3.2), (22.0, 13.0, c.pont(.68) + 3.2), (21.0, 12.2, c.pont(.68) + .2), (14.0, 12.8, c.pont(.6) + .2), 8, 4, .3)
        ancre(m, 44.0, -c.demi(c.t_de(44)) - .9, 5.0, 1.3), ancre(m, 44.0, c.demi(c.t_de(44)) + .9, 5.0, 1.3)
    passerelle(m, c, gx)
    yq = -(c.b + 4.5)
    amarre(m, c, -28.0, 3.0, -38.0, yq, nom="amarre_arriere")
    amarre(m, c, 30.0, 3.0, 42.0, yq, nom="amarre_avant")
    m.point("barre", -38.0, 0, zu), m.point("capitaine", -38.0, 4.0, zu), m.point("accueil", gx, -8.0, c.pont(.57)), m.point("gaillard", 42.0, 0, zf)
    m.point("milieu_pont", 6.0, 0, c.pont(.55))


# ================================================================================================ cogue
@modele("cogue_marchande", "navire", "Cogue ronde à clin, un grand mât, châteaux crénelés ; cargaison sur le pont.", longueur_coque=70, largeur=25, tirant_eau=6)
def cogue(m):
    L2 = m.lod == 2
    c = Coque(70, 12.5, 6.0, 6.0, 2.2, tableau=.22, rb=5.0, rs=3.5, quille=.7)
    N = (20, 11, 7)[m.lod]
    borde(m, c, (8, 5, 3)[m.lod], N, .55, .42, lambda j, n: "Rouge" if j == n - 1 else ("Goudron" if j % 2 else "Chene"))
    quille(m, c, max(6, N // 2), 1.0)
    tableau_arriere(m, c, "CheneB", 0.0, .8, 4 if m.lod else 7)
    pont(m, c, 0.0, .985, N, (10, 5, 3)[m.lod])
    bloc_collisions_coque(m, c)
    haut_av = etrave(m, c, 1.0, 1.6, 9.0)
    haut_ar = etrave(m, c, 0.0, 1.6, 8.5)
    for p in (haut_av, haut_ar):
        m.tour("Dore", [(.7, 0), (1.15, .5), (.55, 1.2), (.8, 1.7), (.05, 2.3)], 8, p.x, 0, p.z - .2)
    gx = -2.0
    ta, tf = c.t_de(-17), c.t_de(21)
    pavois(m, c, ta, tf, N, 2.8, trou=(gx - 2.6, gx + 2.6), lisse_cle="CheneB")
    pavois(m, c, tf, .97, N, 1.0, col=False)
    zu, zf = 12.0, 11.0
    chateau(m, c, .02, ta, zu, N, (8, 4, 3)[m.lod], +1, escaliers=(-6.2,), largeur_esc=4.0, H=2.6, creneaux=not L2, paroi="Goudron", accent="Rouge")
    chateau(m, c, tf, .9, zf, N, (6, 4, 3)[m.lod], -1, escaliers=(5.4,), largeur_esc=3.6, H=2.4, creneaux=not L2, portes=False, paroi="Goudron", accent="Rouge")
    m.poutre("CheneB", (c.x(.02, zu), -c.demi(.02), zu + 2.6), (c.x(.02, zu), c.demi(.02), zu + 2.6), .5)
    rambarde(m, (c.x(.025, zu), -c.demi(.025), zu), (c.x(.025, zu), c.demi(.025), zu), 2.6)
    gouvernail(m, c, c.pont(0) + 1.0)
    m.poutre("WoodB", (c.x(0, c.pont(0)) - .6, 0, c.pont(0) + 1.0), (c.x(0, zu) + 7, 0, zu + 1.6), .5)
    mat(m, 3.0, c.pont(.54), 62.0, 1.35, 46.0)
    vergue(m, 3.0, 36.0, 19.0, 28, .7, 2.1, "VoileR", "Voile", 54.0)
    haubans(m, c, 3.0, 45.0, c.pont, 2.8, 3, 2.8)
    corde(m, (3, 0, 57), haut_av + Vector((0, 0, 1)), .17), corde(m, (3, 0, 57), haut_ar + Vector((0, 0, 1)), .17)
    fanion(m, 4.2, 64.5, 13, 3.0, "VoileR")
    lanterne(m, c.x(.03, zu), -c.demi(.03) + .1, zu + 2.65, 1.3), lanterne(m, c.x(.03, zu), c.demi(.03) - .1, zu + 2.65, 1.3)
    lanterne(m, gx + 3.6, -c.demi(c.t_de(gx + 3.6)) + .2, c.pont(.5) + 3.1, 1.0)
    z = c.pont(.5)
    ecoutille(m, 8.0, z, 6.0, 7.0)
    tonneaux(m, ((-9.0, 8.6), (-6.6, 9.2), (-8.0, 6.4), (13.5, -7.8), (15.6, -7.0)), z + .05)
    tonneaux(m, ((14.0, 7.2),), z, 1.4, 3.4)
    caisses(m, ((-11.5, 3.0, (3.2, 3.0, 2.8), 6), (-11.0, -.4, (2.6, 2.4, 2.2), -9), (2.0, 8.8, (3.0, 2.4, 2.2), 2)), z)
    if not L2:
        m.caisse(-11.4, 2.8, z + 2.8, (2.2, 2.0, 1.6), 24)
        for i, (x, y) in enumerate(((-4.5, 8.6), (-3.0, 9.8), (-2.2, 7.6), (-9.0, -6.0))):
            m.sac(x, y, z, 1.25 - .05 * i)
        rouleau(m, 14.0, 1.0, z, 1.5), rouleau(m, -9.5, -8.6, z, 1.1)
        ancre(m, 24.0, -c.demi(c.t_de(24)) - .9, 4.2, 1.1)
        for s in (-1, 1):                                    # défenses de bois sur le flanc
            for x in (-14, 7, 16):
                t = c.t_de(x)
                m.poutre("Wood", (x, s * (c.demi(t) + .5), c.pont(t) + .3), (x, s * (c.demi(t) - .2), .8), .7, .6, haut=(0, s, 0))
    passerelle(m, c, gx)
    yq = -(c.b + 4.5)
    amarre(m, c, -14.0, 2.8, -22.0, yq, nom="amarre_arriere")
    amarre(m, c, 17.0, 2.8, 26.0, yq, nom="amarre_avant")
    m.point("marchand", -6.0, 0, z), m.point("chateau_arriere", -28.0, 0, zu), m.point("accueil", gx, -7.0, z)


# ================================================================================================ sloop
@modele("sloop_peche", "navire", "Sloop de pêche : voile à corne ferlée sur la bôme, foc roulé, filets qui sèchent, paniers de poisson.", longueur_coque=46, largeur=16, tirant_eau=4)
def sloop(m):
    L2 = m.lod == 2
    c = Coque(46, 8.0, 4.0, 3.4, 1.5, tableau=.68, rb=4.5, rs=2.0)
    N = (17, 10, 6)[m.lod]
    borde(m, c, (7, 4, 3)[m.lod], N, .45, .18, lambda j, n: "Vert" if j == n - 1 else ("Blanc" if j == n - 2 else ("Chene" if j % 2 else "CheneB")))
    quille(m, c, max(5, N // 2), .7)
    tableau_arriere(m, c, "Vert", 0.0, .6, 4 if m.lod else 6)
    etrave(m, c, 1.0, .9, 2.4)
    pont(m, c, 0.0, .975, N, (8, 4, 3)[m.lod])
    bloc_collisions_coque(m, c, n=4)
    gx = -4.0
    pavois(m, c, 0.0, .965, N, 1.8, trou=(gx - 2.5, gx + 2.5), lisse_cle="Blanc", hcol=2.8)
    rambarde(m, (c.x(.012, c.pont(0)), -c.demi(.012) + .2, c.pont(0)), (c.x(.012, c.pont(0)), c.demi(.012) - .2, c.pont(0)), 2.0, cle="Blanc")
    gouvernail(m, c, c.pont(0) + 1.4)
    z = c.pont(.5)
    m.poutre("WoodB", (c.x(0, z) - .5, 0, c.pont(0) + 1.4), (c.x(0, z) + 6, 0, c.pont(0) + 2.6), .45)
    # rouf bas, porte close
    m.biseau("CheneB", (-11.5, 0, z + 1.3), (7.0, 6.4, 2.6), .2)
    m.biseau("Vert", (-11.5, 0, z + 2.85), (7.8, 7.2, .55), .2)
    m.col((-11.5, 0, z + 1.55), (7.6, 7.0, 3.2))
    if not L2:
        for y in (-2.0, 2.0):
            m.bc("Blanc", -7.9, y, z + 1.6, .2, 1.5, 1.3), m.bc("Glow", -7.8, y, z + 1.6, .2, 1.1, .9)
        m.bc("Wood", -7.92, 0, z + 1.15, .25, 1.8, 2.2), m.bc("Trim", -7.75, .55, z + 1.2, .15, .25, .25)
    # mât, bôme, corne, voile, foc
    zm = z + 36.0
    mat(m, 4.0, c.pont(.6), zm, .85, col=True)
    m.cyl("Mat", (3.2, 0, z + 6.0), (-18.0, 0, z + 7.0), .48, .36, 8)
    ferlee(m, (2.4, 0, z + 7.2), (-17.0, 0, z + 8.0), 1.35, "VoileV", "Voile", liens=7)
    m.cyl("Mat", (3.4, 0, z + 9.6), (-12.0, 0, z + 14.0), .34, .24, 7)
    corde(m, (-12, 0, z + 14), (4.6, 0, zm - 4), .1), corde(m, (-4, 0, z + 11.7), (4.6, 0, zm - 8), .1), corde(m, (-18, 0, z + 7), (4.6, 0, zm - 1), .1)
    B0, B1 = Vector((c.x(.93, c.pont(.93)), 0, c.pont(.93) + 1.6)), Vector((c.x(1, c.pont(1)) + 13, 0, c.pont(1) + 5.2))
    m.cyl("Mat", B0, B1, .5, .25, 8)
    etai = Vector((4.6, 0, zm - 5))
    corde(m, B1, etai, .11), corde(m, B1.lerp(B0, .35), (4.6, 0, zm - 13), .1), corde(m, B1, (c.x(1, .5), 0, .5), .1)
    ferlee(m, B1.lerp(etai, .03), B1.lerp(etai, .36), .65, "Voile", liens=5)
    haubans(m, c, 4.0, zm - 6, c.pont, 1.8, 2, 2.4, recul=.4)
    fanion(m, 4.6, zm + 2.4, 8, 1.8, "VoileR")
    # filet qui sèche sur une perche, filet en tas, paniers
    for x in (7.5, 16.0):
        t = c.t_de(x)
        m.cyl("Mat", (x, c.demi(t) - 1.0, c.pont(t)), (x, c.demi(t) - .7, c.pont(t) + 9.0), .28, .2, 7)
    y0, y1 = c.demi(c.t_de(7.5)) - .7, c.demi(c.t_de(16)) - .7
    m.cyl("Mat", (6.8, y0, z + 9.0), (16.8, y1, z + 9.3), .22, .22, 6)
    filet(m, (7.6, y0, z + 8.9), (15.9, y1, z + 9.2), (16.4, y1 + 1.6, z + 2.6), (7.2, y0 + 1.4, z + 2.4), 7, 6, .5)
    if not L2:
        filet(m, (-1.0, 3.0, z + .7), (3.0, 2.6, z + 1.1), (3.4, 6.0, z + .2), (-1.4, 6.2, z + .2), 6, 6, -.5, .09, True)
        for x, y in ((9.0, -4.2), (11.6, -3.4), (9.8, 1.6)):
            m.tour("Paille", [(.8, 0), (1.15, 1.2), (1.25, 1.35), (1.05, 1.4), (.9, 1.2)], 9, x, y, c.pont(c.t_de(x)))
            m.col((x, y, z + .7), (2.0, 2.0, 1.4))
            for i in range(5):
                a = TAU * i / 5 + x
                p = Vector((x + .45 * math.cos(a), y + .45 * math.sin(a), c.pont(c.t_de(x)) + 1.3))
                d = Vector((-math.sin(a), math.cos(a), .15)) * .65
                m.tube("Poisson", [tuple(p - d), tuple(p - d * .3), tuple(p + d * .4), tuple(p + d)], lambda t: .06 + .24 * math.sin(math.pi * t) ** .6, 5)
        rouleau(m, 14.5, -.5, c.pont(.82), 1.1)
        lanterne(m, -15.4, 0, z + 5.0, .9, pied=2.0)
    ecoutille(m, -.5, z, 3.4, 3.6)
    tonneaux(m, ((-17.5, 3.8), (-19.2, 2.0)), c.pont(.1), .9, 2.3)
    lanterne(m, gx + 3.3, -c.demi(c.t_de(gx + 3.3)) + .2, c.pont(c.t_de(gx + 3.3)) + 1.85, .8)
    lanterne(m, c.x(.015, z) + .2, c.demi(.015) - .2, c.pont(0) + 1.9, 1.0)
    passerelle(m, c, gx)
    yq = -(c.b + 4.5)
    amarre(m, c, -17.0, 1.8, -23.0, yq, nom="amarre_arriere")
    amarre(m, c, 12.0, 1.8, 20.0, yq, nom="amarre_avant")
    m.point("pecheur", 8.0, -1.0, c.pont(.67)), m.point("accueil", gx, -4.5, z)


# ================================================================================================ barques
def rames(m, x, b, z, rentrees=True):
    for s in (-1, 1):
        a, q = Vector((x - 4.6, s * (b * .45), z)), Vector((x + 4.2, s * (b * .55), z + .15))
        m.cyl("WoodB", a, q, .13, .13, 6)
        d = (q - a).normalized()
        m.poutre("Paille", q - d * .2, q + d * 2.0, .7, .12)
        m.cyl("Trim", a.lerp(q, .15), a.lerp(q, .22), .18, .18, 6)


def barque_coque(m, c, teinte, plat_arriere=True, nv=5, N=10):
    N = N if not m.lod else (7 if m.lod == 1 else 5)
    nv = nv if not m.lod else (3 if m.lod == 1 else 2)
    borde(m, c, nv, N, .22, .09, lambda j, n: teinte if j == n - 1 else ("Chene" if j % 2 else "CheneB"), sous="Carene" if not m.lod else "CheneB")
    quille(m, c, max(4, N // 2), .35)
    if plat_arriere:
        tableau_arriere(m, c, "CheneB", 0.0, .35, 4)
    for s in (-1, 1):                                        # plat-bord
        S = []
        for i in range(N + 1):
            t = i / N
            z, h = c.pont(t), c.demi(t)
            S.append([(c.x(t, z - .05), s * (h - .38), z - .05), (c.x(t, z - .05), s * (h + .2), z - .05),
                      (c.x(t, z + .24), s * (h + .2), z + .24), (c.x(t, z + .24), s * (h - .38), z + .24)])
        lisse(m, "WoodB", S)
    for t in (.14, .3, .46, .62, .78):                       # membrures
        if m.lod:
            break
        for s in (-1, 1):
            P = []
            for v in (.12, .35, .6, .97):
                y, z = c.yz(t, v)
                ny, nz = c.normale(t, v)
                P.append((c.x(t, z), s * (y - ny * .27), z - nz * .27))
            for a, b in zip(P, P[1:]):
                m.poutre("WoodB", a, b, .28, .16, haut=(1, 0, 0))


def plancher(m, c, z, t0=.06, t1=.9):
    """Plancher au-dessus de l'eau (z > 0) ajusté à la coque."""
    def demi_a(t):
        K, D = c.K(t), c.pont(t)
        v = borne((z - K) / (D - K)) ** (1 / 1.65)
        return max(.15, c.yz(t, v)[0] - .15)
    n = 8 if not m.lod else 4
    T = [lerp(t0, t1, i / n) for i in range(n + 1)]
    nl = 4 if not m.lod else 2
    for k in range(nl):
        a, b = -1 + 2 * k / nl, -1 + 2 * (k + 1) / nl
        S = []
        for t in T:
            h, x = demi_a(t), c.x(t, z)
            S.append([(x, a * h + .03, z - .3), (x, b * h - .03, z - .3), (x, b * h - .03, z + .02 * (k % 2)), (x, a * h + .03, z + .02 * (k % 2))])
        lisse(m, "Pont" if k % 2 else "PontB", S)


def bancs(m, c, ts, z):
    for t in ts:
        v = borne((z - c.K(t)) / (c.pont(t) - c.K(t))) ** (1 / 1.65)
        h = c.yz(t, v)[0]
        m.biseau("Pont", (c.x(t, z), 0, z), (1.1, 2 * h - .1, .28), .05)
        m.col((c.x(t, z), 0, z - .1), (1.1, 2 * h, .4))


def col_barque(m, c, z):
    for i in range(3):
        a, b = lerp(.08, .92, i / 3), lerp(.08, .92, (i + 1) / 3)
        t = (a + b) / 2
        x = c.x(t, 0)
        m.col((x, 0, z - .5), ((b - a) * c.L, c.demi(t) * 1.5, 1.0))
        for s in (-1, 1):
            d = c.demi(b) - c.demi(a)
            m.col((x, s * (c.demi(t) - .15), (z + c.pont(t)) / 2), ((b - a) * c.L + .2, .35, c.pont(t) - z + .3), s * math.degrees(math.atan2(d, (b - a) * c.L)))


@modele("barque_rames", "barque", "Barque à rames pointue, bordage bleu : rames rentrées, seau, glène.", longueur_coque=15, largeur=5.6, tirant_eau=.8)
def barque_a(m):
    c = Coque(15, 2.8, .85, 1.45, .75, tableau=.45, rb=1.2, rs=.3, quille=.75)
    barque_coque(m, c, "Bleu")
    p = etrave(m, c, 1.0, .4, .8)
    plancher(m, c, .2)
    bancs(m, c, (.2, .48, .72), 1.05)
    rames(m, -.2, 2.4, 1.35)
    if m.lod < 2:
        m.seau(4.0, .4, .2, .8), rouleau(m, -4.2, -.3, .25, .75, 2)
        lanterne(m, p.x - .5, 0, p.z - .1, .5, lumiere=True)
    col_barque(m, c, .2)
    m.point("rameur", -.3, 0, 1.2), m.point("passager", -4.5, 0, 1.2), m.point("amarre", p.x, 0, p.z)


@modele("barque_mat", "barque", "Barque de pêche à petit mât, voile rouge ferlée, casiers et filet sur le bordage.", longueur_coque=17, largeur=6.4, tirant_eau=1.0)
def barque_b(m):
    c = Coque(17, 3.2, 1.05, 1.7, .8, tableau=.68, rb=1.6, rs=.5)
    barque_coque(m, c, "Rouge", N=9)
    etrave(m, c, 1.0, .42, .9)
    plancher(m, c, .2)
    bancs(m, c, (.16, .58), 1.2)
    m.cyl("Mat", (2.0, 0, .1), (2.0, 0, 13.5), .32, .18, 8)
    m.col((2.0, 0, 4.0), (.7, .7, 8.0))
    m.cyl("Mat", (2.3, 0, 4.2), (-6.0, 0, 4.7), .2, .16, 6)
    ferlee(m, (1.6, 0, 5.1), (-5.6, 0, 5.5), .62, "VoileR", liens=5)
    corde(m, (2, 0, 13.2), (-6, 0, 4.7), .07), corde(m, (2, 0, 13.2), (c.x(1, 1.7), 0, 2.4), .07), corde(m, (2, 0, 12), (-1, 2.9, 1.8), .06), corde(m, (2, 0, 12), (-1, -2.9, 1.8), .06)
    fanion(m, 1.9, 13.2, 2.8, .9, "Voile")
    if m.lod < 2:
        for x, y in ((4.4, -.9), (4.6, .9)):
            for i in range(4):
                m.bc("Paille", x - .75 + i * .5, y, .95, .14, 1.4, 1.4)
            m.bc("WoodB", x, y, .3, 1.9, 1.5, .15), m.bc("WoodB", x, y, 1.65, 1.9, 1.5, .15)
        filet(m, (-3.4, 3.35, 2.1), (.6, 3.55, 2.1), (.4, 3.5, .5), (-3.0, 3.3, .5), 3, 2, .1, .06)
        lanterne(m, -7.6, 0, 3.0, .55, pied=1.6)
    col_barque(m, c, .2)
    m.point("rameur", -1.5, 0, 1.35), m.point("passager", -5.5, 0, 1.35), m.point("amarre", c.x(1, 1.7), 0, 2.4)


@modele("barque_tableau", "barque", "Canot large à tableau, bordage vert : tonnelets, caisse, perche à lanterne.", longueur_coque=13, largeur=6.8, tirant_eau=.75)
def barque_c(m):
    c = Coque(13, 3.4, .8, 1.55, .45, tableau=.82, rb=.9, quille=.55)
    barque_coque(m, c, "Vert")
    etrave(m, c, 1.0, .5, .45)
    plancher(m, c, .2)
    bancs(m, c, (.14, .55), 1.1)
    rames(m, .4, 2.6, 1.45)
    tonneaux(m, ((3.0, .9),), .2, .7, 1.7)
    if m.lod < 2:
        tonneaux(m, ((2.8, -.8),), .2, .6, 1.4)
        m.caisse(-2.4, -1.1, .2, (1.7, 1.4, 1.1), 12)
        m.sac(-2.6, 1.0, .2, .65), rouleau(m, -4.6, .2, .25, .8, 2)
    m.cyl("Mat", (-5.6, 1.4, .1), (-5.9, 1.5, 5.0), .14, .12, 6)
    lanterne(m, -5.9, 1.5, 5.0, .6)
    col_barque(m, c, .2)
    m.point("rameur", -.6, 0, 1.25), m.point("passager", -4.6, 0, 1.25), m.point("amarre", c.x(1, 1.5), 0, 2.0)


@modele("barque_plate_croquevase", "barque", "Barque plate de Croquevase (6 x 16) : quatre places assises et un rameur debout à la perche ou à l'aviron ; lanterne sous 6 studs.",
        longueur_coque=16, largeur=6, tirant_eau=.6)
def plate(m):
    X = [-8.0, -6.6, -4.8, 0.0, 4.8, 6.6, 8.0]
    Zb = [.45, -.15, -.6, -.6, -.6, -.15, .45]               # fond relevé aux deux bouts
    W = [2.05, 2.4, 2.6, 2.7, 2.6, 2.4, 2.05]                # demi-largeur au fond
    ZH = [2.05, 1.7, 1.45, 1.4, 1.45, 1.7, 2.05]
    n = 4 if m.lod < 2 else 2
    for s in (-1, 1):                                        # flancs : planches évasées à clin
        for j in range(n):
            a, b = j / n, (j + 1) / n
            S = []
            for i in range(len(X)):
                def p(u, d):
                    return (X[i], s * (W[i] + .42 * u + d), lerp(Zb[i], ZH[i], u))
                S.append([p(a, .08), p(b, 0), p(b, -.24), p(a, -.24)])
            lisse(m, ("Chene" if j % 2 else "CheneB") if j < n - 1 else "Vert", S)
        lisse(m, "Blanc", [[(X[i], s * (W[i] + .1), ZH[i] - .05), (X[i], s * (W[i] + .66), ZH[i] - .05), (X[i], s * (W[i] + .66), ZH[i] + .22), (X[i], s * (W[i] + .1), ZH[i] + .22)] for i in range(len(X))])
    nl = 6 if not m.lod else 3
    for k in range(nl):                                      # fond
        a, b = -1 + 2 * k / nl, -1 + 2 * (k + 1) / nl
        lisse(m, "Carene" if k % 2 else "Goudron", [[(X[i], a * W[i], Zb[i]), (X[i], b * W[i], Zb[i]), (X[i], b * W[i], Zb[i] + .3), (X[i], a * W[i], Zb[i] + .3)] for i in range(len(X))])
    for s in (-1, 1):                                        # tableaux relevés des deux bouts
        for j in range(3):
            z0, z1 = lerp(.4, 2.1, j / 3), lerp(.4, 2.1, (j + 1) / 3)
            w = 2.05 + .42 * (j + .5) / 3
            m.biseau("CheneB" if j % 2 else "Chene", (s * 8.0, 0, (z0 + z1) / 2), (.4, 2 * w + .1, z1 - z0), .05)
        m.biseau("Blanc", (s * 8.0, 0, 2.22), (.6, 5.3, .28), .06)
        m.biseau("Pont", (s * 7.1, 0, 1.55), (1.5, 4.6, .24), .05)
    for k in range(5):                                       # caillebotis au-dessus de l'eau
        y = -1.9 + k * .95
        m.bc("Pont" if k % 2 else "PontB", 0, y, .12, 11.6, .88, .26)
    for x in (-3.9, -1.3, 1.3, 3.9):                         # quatre places
        m.biseau("PontB", (x, 0, 1.05), (1.15, 5.45, .26), .05)
        if not m.lod:
            for y in (-2.0, 2.0):
                m.bc("Wood", x, y, .6, .4, .4, .75)
            m.biseau("VoileR" if x < 0 else "VoileV", (x, .1, 1.28), (1.0, 2.2, .22), .08)
        m.col((x, 0, .9), (1.15, 5.4, .55))
    if not m.lod:
        for s in (-1, 1):
            for x in (-5.4, -2.6, 0.0, 2.6, 5.4):
                m.poutre("WoodB", (x, s * 2.55, -.2), (x, s * 2.95, 1.4), .3, .18, haut=(1, 0, 0))
            m.cyl("Trim", (-5.8, s * 3.1, 1.55), (-5.8, s * 3.1, 2.3), .1, .1, 6)
    m.cyl("WoodB", (-7.4, 2.2, 1.95), (1.6, 2.45, 1.75), .14, .14, 6)        # perche rangée
    m.cyl("WoodB", (-6.0, -3.15, 1.9), (-11.0, -4.0, .15), .15, .15, 6)       # aviron de godille
    m.poutre("Paille", (-10.6, -3.93, .3), (-12.4, -4.25, -.35), .75, .12)
    m.cyl("Mat", (7.2, -1.4, .3), (7.35, -1.4, 4.3), .16, .13, 6)
    m.tube("Trim", [(7.35, -1.4, 4.2), (7.9, -1.4, 4.75), (8.6, -1.4, 4.6)], .1, 4)
    lanterne(m, 8.6, -1.4, 3.3, .62)
    if m.lod < 2:
        m.seau(5.6, 1.2, .25, .9)
        rouleau(m, 5.4, -.6, .28, .65, 2)
    m.col((0, 0, -.2), (13.6, 5.6, .9))
    for s in (-1, 1):
        m.col((0, s * 3.0, .9), (13.0, .4, 1.6)), m.col((s * 7.9, 0, 1.2), (.5, 5.0, 1.9))
    for i, x in enumerate((-3.9, -1.3, 1.3, 3.9)):
        m.point(f"place_{i + 1}", x, 0, 1.2)
    m.point("rameur", -6.4, 0, .25), m.point("amarre_avant", 8.0, 0, 2.3), m.point("amarre_arriere", -8.0, 0, 2.3)


# ================================================================================================ export
BUDGET = dict(trois_mats_passeurs=(20000, 30000), cogue_marchande=(9000, 18000), sloop_peche=(6000, 12000))


def arr(v, n=2):
    return [round(float(x), n) for x in v]


def produire(seuls):
    os.makedirs(SORTIE, exist_ok=True)
    anciens = {x["nom"]: x for x in O.lire_manifeste().get("modeles", [])}
    for r in MODELES:
        nom = r["nom"]
        if seuls and nom not in seuls:
            continue
        f = os.path.join(SORTIE, nom + ".glb")
        m, tri, bo = B.exporter(nom, r["fn"], dict(TEINTES), f, prof=14.0)
        couleurs = {p: m.mailles[p][3] for p in tri}
        mn, mx = bo
        tot = sum(tri.values())
        e = dict(nom=nom, type=r["type"], fichier=nom + ".glb", facade="-Y", proue="+X", visitable=nom == "trois_mats_passeurs", ligne_d_eau=0.0,
                 triangles=dict(total=tot, **tri), taille=arr([mx[i] - mn[i] for i in range(3)]), emprise=dict(min=arr(mn), max=arr(mx)),
                 couleurs_defaut={k: list(m.mailles[k][3]) for k in tri}, couleurs_moyennes={k: list(m.mailles[k][4]) for k in tri},
                 matieres={k: m.mat_piece[k][0] for k in tri}, textures={k: "RF_" + m.mat_piece[k][1] for k in tri if m.mat_piece[k][1]}, notes=r["notes"])
        e["collisions"] = [dict(centre=arr(c), taille=arr(s), rot_z=round(math.degrees(rz), 2), pente=round(math.degrees(p), 2)) for c, s, rz, p in m.collisions]
        e["points"], e["lumieres"] = m.points, m.lumieres
        e.update(r["plus"])
        e["lod"] = []
        for lod, part in ((1, int(tot * .33)), (2, max(150, int(tot * .055)))):
            fl = f"{nom}_LOD{lod}.glb"
            _, tl, _ = B.exporter(nom, r["fn"], dict(TEINTES), os.path.join(SORTIE, fl), lod, part, couleurs, prof=14.0)
            e["lod"].append(dict(fichier=fl, triangles=sum(tl.values())))
        anciens[nom] = e
        mini, maxi = BUDGET.get(nom, (1500, 3000))
        print(f"MODELE {nom:24s} {tot:5d} tri LOD {[x['triangles'] for x in e['lod']]} {os.path.getsize(f) // 1024:4d} Ko {e['taille']} z={mn[2]:.1f}..{mx[2]:.1f} "
              f"{len(tri)}p {tri} {len(m.collisions)} col ouverts={m.ouverts}{'' if tot <= maxi else '  HORS BUDGET'}", flush=True)
    d = dict(version=1, domaine=DOMAINE, unite="1 unité = 1 stud, Z haut, proue vers +X, flanc à quai vers -Y (GLB : Y haut, -Y devient +Z). z = 0 à la ligne d'eau.",
             angles="degres", rotation="rot_z tourne autour de la verticale ; pente tourne ensuite autour de l'axe X local de la boîte.",
             couleurs="Couleur vue = couleurs_defaut de la pièce x couleur de sommet (COLOR_0, sRGB direct). La pièce Glow est un Neon.",
             quai=dict(dessus=5.0, note="Les passerelles et amarres supposent un quai dont le dessus est 5 studs au-dessus de l'eau."),
             modeles=[anciens[r["nom"]] for r in MODELES if r["nom"] in anciens])
    with open(os.path.join(SORTIE, "manifeste.json"), "w", encoding="utf-8") as f:
        json.dump(d, f, indent=1, ensure_ascii=False)


# ================================================================================================ planche
def poser(d, nom, x=0.0, y=0.0, z=0.0, rz=0.0):
    e = d[nom]
    M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(rz), 4, "Z")
    avant = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(SORTIE, nom + ".glb"))
    for o in [o for o in bpy.data.objects if o not in avant]:
        if o.type == "MESH":
            p = o.name.split(".")[0]
            o.data.color_attributes[0].name = "Color"
            o.data.materials.clear()
            tex = e["textures"].get(p)
            o.data.materials.append(O.matiere_blender(p, (tuple(e["couleurs_defaut"][p]), e["matieres"][p], tex[3:] if tex else None), False, True))
        if not o.parent:
            o.matrix_world = M @ o.matrix_world
    O.lampes([(M @ Vector(l["position"]), l) for l in e.get("lumieres", [])], k=.6, maxi=10)


def temoin(x, y, z):
    m = O.Modele("temoin", {"_ao": 0})
    m.tour("AccentB", [(.5, 0), (.75, 1.6), (.95, 3.4), (.55, 3.9), (.35, 4.0), (.6, 4.3), (.62, 4.8), (.3, 5.2)], 12, 0, 0, 0)
    m.finir()
    O.poser("temoin", O.vers_meshes(m), Matrix.Translation((x, y, z)))


def bloc_quai(x0, x1, y0, y1, z=5.0):
    """Quai témoin de la planche : dalles de pierre."""
    m = O.Modele("quai", {"_ao": .3})
    n = max(1, int((x1 - x0) / 8))
    for i in range(n):
        a = x0 + (x1 - x0) * i / n
        m.bc("StoneB", a + (x1 - x0) / n / 2, (y0 + y1) / 2, 0, (x1 - x0) / n - .15, y1 - y0, 2 * z - .05 * (i % 2))
    m.finir()
    O.poser("quai", O.vers_meshes(m))


EAU = (52, 112, 128)
NAVIRES = ("trois_mats_passeurs", "cogue_marchande", "sloop_peche")


def seul(nom, cam, cible, foc, rz=0.0, quai=True, gens=()):
    def f(d):
        poser(d, nom, rz=rz)
        e = d[nom]
        if quai:
            b = e["largeur"] / 2
            bloc_quai(e["emprise"]["min"][0] * .8, e["emprise"]["max"][0] * .8, -b - 16, -b - 3)
        for p in gens:
            temoin(*p)
        return cam, cible, foc
    return f


def flotte(d):
    poser(d, "trois_mats_passeurs", -5, 30), poser(d, "cogue_marchande", 110, 6), poser(d, "sloop_peche", -108, -2)
    bloc_quai(-145, 160, -26, -9 - 4)
    return (90, -250, 75), (6, 0, 34), 46


def barques(d):
    poser(d, "barque_rames", -1, -7.5, rz=8), poser(d, "barque_mat", 2, 2, rz=-6), poser(d, "barque_tableau", -3, 11, rz=14)
    return (24, -28, 17), (0, 1, 2.6), 46


def croquevase(d):
    poser(d, "barque_plate_croquevase")
    for x in (-3.9, -1.3, 1.3, 3.9):
        temoin(x, .2 if x % 2 else -.3, -1.4)
    temoin(-6.4, 0, .25)
    return (19, -20, 13), (-.6, 0, 1.8), 48


CASES = [seul("trois_mats_passeurs", (150, -185, 92), (6, 0, 38), 46),
         seul("trois_mats_passeurs", (40, -30, 34), (-22, 2, 10), 30, quai=False, gens=((-15, -8, 7.3), (-37, -5, 13.5), (9, -8, 7.2))),
         seul("trois_mats_passeurs", (-150, -105, 40), (-12, 0, 24), 52, quai=False),
         seul("cogue_marchande", (78, -92, 42), (0, 0, 22), 46, gens=((-2, -17, 5), (-7, 4, 6))),
         seul("sloop_peche", (50, -60, 30), (0, 0, 14), 46, gens=((-4, -13, 5), (5, -2, 3.4))),
         flotte,
         seul("cogue_marchande", (-62, -48, 36), (-2, 0, 9), 38, quai=False),
         barques,
         croquevase]


def planche():
    os.makedirs(BROUILLON, exist_ok=True)
    os.makedirs(O.APERCU, exist_ok=True)
    lw, lh = 560, 440
    f = [os.path.join(BROUILLON, f"case{i}.png") for i in range(9)]
    choix = [int(k) for k in ARGS[ARGS.index("--cases") + 1].split(",")] if "--cases" in ARGS else range(9)
    for i in choix:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        d = {e["nom"]: e for e in O.lire_manifeste()["modeles"]}
        cam, cible, foc = CASES[i](d)
        O.ciel(False)
        O.sol("Eau", EAU, t=1500, z=0.0, tex=None)
        O.rendre(f[i], cam, cible, foc, (lw, lh), 10)
    if not all(os.path.exists(q) for q in f):
        return
    T = np.full((3 * lh, 3 * lw, 4), 1, "f")
    for i, q in enumerate(f):
        im = bpy.data.images.load(q)
        a = np.empty(lw * lh * 4, "f")
        im.pixels.foreach_get(a)
        y = (2 - i // 3) * lh
        T[y:y + lh, (i % 3) * lw:(i % 3 + 1) * lw] = a.reshape(lh, lw, 4)
    s = bpy.data.images.new("planche", 3 * lw, 3 * lh)
    s.pixels.foreach_set(T.ravel())
    s.filepath_raw, s.file_format = os.path.join(O.APERCU, "navires.png"), "PNG"
    s.save()
    print("PLANCHE", s.filepath_raw)


if "--planche" in ARGS:
    planche()
else:
    produire(ARGS[ARGS.index("--only") + 1].split(",") if "--only" in ARGS else None)
