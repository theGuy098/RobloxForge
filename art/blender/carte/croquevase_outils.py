"""Formes propres à Croquevase (ville sur pilotis des Basses-Fanges), sur le socle et les outils de Hautépine (importés, pas copiés).

Repère : studs, façade vers -Y, z = 0 au niveau de marche du plan (`sol` du lot ; sur l'eau : 3 studs au-dessus du marais).
Les pieux descendent à z = -9 : sous l'eau sur l'eau, enterrés sur la terre.
Sert aussi de vues et de planches : voir(), planche().
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
import numpy as np  # noqa: E402
import hautepine_outils as H  # noqa: E402
import hautepine_socle as S  # noqa: E402
from hautepine_socle import D, TAU, Matrix, Vector, lerp  # noqa: E402

S.regler("croquevase")
S.BIOMES = ["basses_fanges"]
S.MATIERES.update({
    "Osier": ((150, 122, 78), "Plaster", "torchis", "osier tressé"),
    "Vase": ((118, 106, 84), "Plaster", "torchis", "vase séchée"),
    "Roseau": ((128, 118, 78), "Grass", "chaume", "toit de roseau"),
    "Coque": ((70, 64, 54), "Wood", "bois", "bordé de barque"),
    "CoqueB": ((86, 76, 60), "Wood", "bois", "second bordé"),
    "Lotus": ((232, 122, 156), "Neon", None, "lampe rose lotus"),
    "VertVase": ((128, 214, 122), "Neon", None, "feu et vitres vert de vase"),
    "Anguille": ((64, 68, 46), "SmoothPlastic", None, "anguilles fumées"),
    "Tourbe": ((66, 48, 36), "Ground", "terre", "briques de tourbe"),
    "Brique": ((52, 44, 42), "Slate", "pierre_sombre", "brique noire"),
    "Eau": ((60, 92, 86), "Glass", None, "eau dormante"),
    "Verre": ((168, 206, 196), "Glass", None, "plancher de verre épais"),
    "Fiole": ((110, 170, 140), "Glass", None, "fioles"),
    "Rouille": ((124, 72, 46), "Metal", "metal_martele", "fer rouillé"),
    "Blanc": ((226, 222, 210), "SmoothPlastic", None, "bol, marques de crue"),
})
S.PIECES.update(Osier="Wall", Vase="Wall", Roseau="Roof", Coque="Roof", CoqueB="Roof", Lotus="Glass", VertVase="Glass", Verre="VerreSol",
                Brique="Stone", Eau="Glass", Fiole="Glass")
S.LIBRES.update({"Lotus", "VertVase", "Anguille", "Eau", "Fiole"})

S.MATIERE_PIECE["VerreSol"] = ("Glass", None)
PIEU = -9.0
# Teintes communes : planches noircies, toits gris-vert, vase. `_mousse` modérée.
TEINTES = dict(Wood=(76, 63, 50), WoodB=(112, 97, 76), Sol=(106, 90, 70), Wall=(125, 112, 88), WallB=(148, 134, 106), Rondin=(84, 70, 56),
               Roof=(92, 94, 76), RoofB=(72, 74, 62), Accent=(70, 92, 80), AccentB=(150, 78, 72), Cloth=(188, 176, 150), Glass=(232, 184, 108),
               Paille=(178, 152, 96), Stone=(112, 110, 98), StoneB=(130, 126, 112), _mousse=.2)
INTERIEUR = dict(AccentB="Tissu", Cloth="Tissu")
# Une maison : 6 pièces au plus, le bois rond va avec la charpente.
MAISON = dict(Rondin="Wood", Coupe="Wood", Ecorce="Wood")


def teintes(pieces=None, matieres=None, **kw):
    t = dict(TEINTES, **kw)
    t["_pieces"] = dict(pieces or {})
    if matieres:
        t["_matieres"] = matieres
    return t


forme = H.forme


def debut(m):
    """Les pieux passent sous le sol : on lève la limite basse du socle."""
    m.fond = -10.0


# ------------------------------------------------------------------------------------------------- pieux, pontons
@forme
def pieu(self, x, y, z1, r=.6, col=True):
    self.rond("Rondin", (x + self.u(-.15, .15), y + self.u(-.15, .15), PIEU), (x, y, z1), r * 1.1, r * .95, 8, None)
    if not self.lod:
        self.tour("Trim", [(r * 1.14, 0), (r * 1.2, .12), (r * 1.14, .3)], 8, x, y, min(z1 - 1.2, -1.4), bouchons=False)
    if col:
        self.bloc(x, y, PIEU + 1, z1, 1.8 * r, 1.8 * r)


@forme
def ponton(self, x0, x1, y0, y1, z=0.0, pas=8.0, r=.6, axe="X", trous=(), bras=True, pieux=True):
    """Plancher sur pieux ; trous = [(x0, x1, y0, y1)] laissés ouverts (bassin à barque, trappe)."""
    R = [(x0, x1, y0, y1)]
    for a, b, c, d in trous:
        S2 = []
        for p, q, u, v in R:
            if b <= p or a >= q or d <= u or c >= v:
                S2.append((p, q, u, v))
                continue
            S2 += [e for e in ((p, a, u, v), (b, q, u, v), (max(p, a), min(q, b), u, c), (max(p, a), min(q, b), d, v)) if e[1] - e[0] > .3 and e[3] - e[2] > .3]
        R = S2
    for p, q, u, v in R:
        self.tablier(p, q, u, v, z, axe, larg=1.5, solives=True, pas_s=6.5, rives=False)
    if not pieux:
        return
    nx, ny = max(1, round((x1 - x0 - 1.4) / pas)), max(1, round((y1 - y0 - 1.4) / pas))
    X = [lerp(x0 + .7, x1 - .7, i / nx) for i in range(nx + 1)]
    Y = [lerp(y0 + .7, y1 - .7, j / ny) for j in range(ny + 1)]
    bord = [(x, Y[0]) for x in X] + [(x, Y[-1]) for x in X] + [(x, y) for y in Y[1:-1] for x in (X[0], X[-1])]
    for x, y in bord:
        self.pieu(x, y, z - .5, r)
    if bras and not self.lod:
        for i in range(0, nx, 2):
            for y in (Y[0], Y[-1]):
                self.rond("Wood", (X[i], y, z - 5.0), (X[i + 1], y, z - 1.2), .18, .16, 6, None)


@forme
def pan_bois(self, x0, x1, z0, z1, ouv=(), pas=4.6, y=-.12, w=.55, cle="Wood"):
    """Poteaux et lisses saillants devant un mur (repère du mur), qui évitent les ouvertures."""
    if self.lod > 1:
        return
    n = max(1, round((x1 - x0) / pas))
    for i in range(n + 1):
        x = lerp(x0 + w / 2, x1 - w / 2, i / n)
        if not any(o[0] - w < x < o[1] + w for o in ouv):
            self.poutre(cle, (x, y, z0), (x, y, z1), w, .3, haut=(0, 1, 0), g=.03)
    for z in (z1 - w / 2, z0 + w / 2):
        a = x0
        for o in sorted(o for o in ouv if o[2] - .2 < z < o[3] + .2):
            if o[0] - a > .3:
                self.poutre(cle, (a, y - .02, z), (o[0], y - .02, z), .3, w, g=.02)
            a = o[1]
        if x1 - a > .3:
            self.poutre(cle, (a, y - .02, z), (x1, y - .02, z), .3, w, g=.02)


@forme
def mur_c(self, cle, x0, x1, z0, z1, t=1.0, ouv=(), dedans=None):
    """Mur percé du socle ; au loin, un bloc fermé (jamais une peau seule, qu'on verrait à l'envers)."""
    if self.lod > 1:
        return self.bx(cle, x0, 0, z0, x1 - x0, t, z1 - z0)
    self.mur(cle, x0, x1, z0, z1, t, ouv, dedans)


@forme
def mur_planches(self, x0, x1, z0, z1, ouv=(), t=.9, cle="WoodB", larg=1.5):
    if self.lod:
        return self.mur_c("Wood", x0, x1, z0, z1, t, ouv)
    self.planches(x0, x1, z0, z1, t, ouv, larg, cle, "Wood")


@forme
def faces(self, x0, x1, y0, y1, fn, f=(), b=(), d=(), g=(), t=.9, **kw):
    """Appelle fn(a, b, ouvertures) dans le repère de chacun des quatre murs. f, b : ouvertures en x du monde ; d, g : en y."""
    with self.a(0, y0):
        fn(x0, x1, list(f))
    with self.a(0, y1, 0, 180):
        fn(-x1, -x0, [(-o[1], -o[0], *o[2:]) for o in b])
    with self.a(x1, 0, 0, 90):
        fn(y0 + t - .05, y1 - t + .05, list(d))
    with self.a(x0, 0, 0, -90):
        fn(-y1 + t - .05, -y0 - t + .05, [(-o[1], -o[0], *o[2:]) for o in g])


@forme
def vitre(self, x0, x1, z0, z1, t=.9, volets="Accent", dedans=False, carreaux=(2, 2), auvent=True, lumiere=False):
    self.fenetre(x0, x1, z0, z1, t, volets, carreaux, dedans=dedans, angle=None if volets else 0, lumiere=lumiere)
    if auvent and not self.lod:
        self.poutre("Roof", (x0 - .5, -.55, z1 + .7), (x1 + .5, -.55, z1 + .62), 1.25, .18, haut=(0, -.55, 1), g=.03)


@forme
def angles(self, x0, x1, y0, y1, z0, z1, w=.9):
    for x in (x0, x1):
        for y in (y0, y1):
            self.poutre("Wood", (x, y, z0), (x, y, z1), w, g=.04)


@forme
def ceinture(self, x0, x1, y0, y1, z, w=.7):
    for y in (y0, y1):
        self.poutre("Wood", (x0 - .6, y, z), (x1 + .6, y, z), w, g=.03)
    for x in (x0, x1):
        self.poutre("Wood", (x, y0 - .6, z + .03), (x, y1 + .6, z + .03), w, g=.03)


# ------------------------------------------------------------------------------------------------- toits de roseau
def _surface(x0, x1, prof):
    L = [0.0]
    for a, b in zip(prof, prof[1:]):
        L.append(L[-1] + math.dist(a, b))

    def f(s, v):
        d = max(0, min(1, v)) * L[-1]
        k = next((i for i in range(len(L) - 1) if L[i + 1] >= d - 1e-9), len(L) - 2)
        q = (d - L[k]) / (L[k + 1] - L[k])
        return Vector((lerp(x0, x1, s), lerp(prof[k][0], prof[k + 1][0], q), lerp(prof[k][1], prof[k + 1][1], q)))
    return f, L[-1]


@forme
def nappe(self, cle, F, N, S_, V, bas, haut, ferme=False):
    """Volume fermé entre deux décalages de la surface F : S_ = liste des s, V = liste des v, bas/haut(i, j) = décalage le long de N."""
    ns, nv = len(S_), len(V)
    P = [F(S_[i], V[j]) + N(S_[i], V[j]) * bas(i, j) for j in range(nv) for i in range(ns)]
    P += [F(S_[i], V[j]) + N(S_[i], V[j]) * haut(i, j) for j in range(nv) for i in range(ns)]
    M = ns * nv
    q = []
    for j in range(nv - 1):
        for i in range(ns - 1):
            a = j * ns + i
            q += [(a + ns, a + ns + 1, a + 1, a), (M + a, M + a + 1, M + a + ns + 1, M + a + ns)]
    for i in range(ns - 1):
        a, b = i, (nv - 1) * ns + i
        q += [(a, a + 1, M + a + 1, M + a), (b + 1, b, M + b, M + b + 1)]
    for j in range(nv - 1):
        a, b = j * ns, j * ns + ns - 1
        q += [(a + ns, a, M + a, M + a + ns), (b, b + ns, M + b + ns, M + b)]
    self.ajoute(cle, [tuple(p) for p in P], q)


@forme
def roseaux(self, x0, x1, prof, ep=1.1, rang=2.1, pas=1.15, cle="Roseau", col=True, sous="Wood", onde=None):
    """Un pan de roseau : support fermé, puis des rangs en ressaut au bas irrégulier. prof [(y, z)] de l'égout au faîte ;
    x0 à gauche vu du dehors. onde(x, v) ajoute un relief (toit en vagues)."""
    base, L = _surface(x0, x1, prof)
    F = base if onde is None else (lambda s, v: base(s, v) + Vector((0, 0, onde(lerp(x0, x1, s), v))))

    def N(s, v):
        v, s = min(max(v, .02), .96), min(max(s, .01), .98)
        n = (F(s + .01, v) - F(s, v)).cross(F(s, v + .02) - F(s, v - .02))
        return n.normalized()
    larg = abs(x1 - x0)
    nu = max(2, round(larg / (pas * (4 if self.lod else 1))))
    S_ = [i / nu for i in range(nu + 1)]
    nvs = max(2, (len(prof) - 1) * 2) if onde is None else 8
    self.nappe(sous, F, N, S_ if onde is not None else [i / max(2, nu // 4) for i in range(max(2, nu // 4) + 1)],
               [j / nvs for j in range(nvs + 1)], lambda i, j: -.3, lambda i, j: .12)
    R = max(2, round(L / (rang * (2.2 if self.lod else 1))))
    for k in range(R):
        v0, v1 = k / R, min(1, (k + 1.3) / R)
        jv = [self.u(-.28, .12) / L for _ in S_]
        je = [self.u(.75, 1.2) for _ in S_]
        V = (v0, lerp(v0, v1, .5), v1)
        ns = len(S_)
        P, faces = [], []
        for off in (lambda i, j: (ep * .18, .06, .02)[j], lambda i, j: (ep * je[i], ep * .72, ep * .22)[j]):
            for j, v in enumerate(V):
                for i, s in enumerate(S_):
                    w = v + (jv[i] if j == 0 and k == 0 else jv[i] * .6 if j == 0 else 0)
                    b = F(s, max(0, w)) + (F(s, .02) - F(s, 0)) * min(0, w) / .02
                    P.append(tuple(b + N(s, v) * off(i, j)))
        M = ns * 3
        for j in range(2):
            for i in range(ns - 1):
                a = j * ns + i
                faces += [(a + ns, a + ns + 1, a + 1, a), (M + a, M + a + 1, M + a + ns + 1, M + a + ns)]
        for i in range(ns - 1):
            faces += [(i, i + 1, M + i + 1, M + i), (2 * ns + i + 1, 2 * ns + i, M + 2 * ns + i, M + 2 * ns + i + 1)]
        for j in range(2):
            a, b = j * ns, j * ns + ns - 1
            faces += [(a + ns, a, M + a, M + a + ns), (b, b + ns, M + b + ns, M + b)]
        self.ajoute(cle, P, faces)
        if not self.lod:                                               # brins qui pendent sous chaque rang
            x = self.u(.1, .5) / larg
            while x < .995:
                w = self.u(.14, .26) / larg
                v = max(.001, v0 + .05 / L)
                b = F(x, v)
                d = (F(x, v) - F(x, v + .03)).normalized()
                n = N(x, v)
                p, q = F(x - w, v) + n * ep * .55, F(min(1, x + w), v) + n * ep * .55
                bout = b + d * self.u(.35, .85) + n * ep * self.u(.35, .8)
                self.ajoute(cle, [tuple(p), tuple(q), tuple(b + n * ep * .2), tuple(bout)], ((0, 1, 3), (1, 2, 3), (2, 0, 3), (0, 2, 1)))
                x += self.u(.5, .95) / larg
    if col:
        for a, b in zip(prof, prof[1:]):
            self._pan_col((x0, *a), (x1, *a), (x1, *b), (x0, *b), ep)


@forme
def toit_roseau(self, x0, x1, prof, arriere=None, crete=True, ep=1.1, **kw):
    """Deux pans de roseau, faîtage le long de X ; prof [(y, z)] avant, de l'égout au faîte."""
    yf, zf = prof[-1]
    arriere = arriere or [(2 * yf - y, z) for y, z in prof]
    self.roseaux(x0, x1, prof, ep, **kw), self.roseaux(x1, x0, arriere, ep, **kw)
    if crete:
        self.boudin((x0 - .15, yf, zf + ep * .75), (x1 + .15, yf, zf + ep * .75), ep * .8)


@forme
def boudin(self, a, b, r):
    """Faîtage de roseau roulé, lié et chevillé de bois croisés."""
    a, b = Vector(a), Vector(b)
    self.rond("Roseau", tuple(a), tuple(b), r, r, 7, None, 0, 3 if not self.lod else 1)
    if self.lod:
        return
    d = (b - a).normalized()
    s = d.cross(Vector((0, 0, 1))).normalized()
    n = max(2, round((b - a).length / 3.2))
    for i in range(n):
        o = a.lerp(b, (i + .5) / n)
        for k in (-1, 1):
            self.poutre("Wood", tuple(o - s * k * r * 1.3 + Vector((0, 0, -r * .5))), tuple(o + s * k * r * .9 + Vector((0, 0, r * 1.5))), .17)


@forme
def pignon_profil(self, cle, prof, z0, x, rz, t=.9, arriere=None, demi=None):
    """Mur de pignon plein qui suit le profil du toit. Posé à l'abscisse x (rz=90 : face vers +X ; -90 : vers -X).
    prof = profil avant [(y, z)] ; demi = (y0, y1) des murs, z0 = leur haut."""
    arriere = arriere or [(2 * prof[-1][0] - y, z) for y, z in prof]

    def zt(y):
        P = prof if y <= prof[-1][0] else arriere[::-1]
        for (a, za), (b, zb) in zip(P, P[1:]):
            if min(a, b) - 1e-6 <= y <= max(a, b) + 1e-6:
                return lerp(za, zb, (y - a) / (b - a))
        return z0
    y0, y1 = demi
    ys = sorted({y0, y1, *(y for y, _ in prof + arriere if y0 < y < y1)})
    s = 1 if rz > 0 else -1
    with self.a(x, 0, 0, rz):
        for a, b in zip(ys, ys[1:]):
            (p, q) = sorted((a, b), key=lambda y: y * s)
            za, zb = max(zt(p), z0 + .05), max(zt(q), z0 + .05)
            self.hexa(cle, [(p * s, 0, z0), (q * s, 0, z0), (q * s, t, z0), (p * s, t, z0)], [(p * s, 0, za), (q * s, 0, zb), (q * s, t, zb), (p * s, t, za)])
        if not self.lod:
            ya = prof[-1][0]
            self.poutre("Wood", (ya * s, -.12, z0), (ya * s, -.12, zt(ya) - .2), .5, .3, haut=(0, 1, 0))
            self.poutre("Wood", (y0 * s, -.12, z0 + .2), (y1 * s, -.12, z0 + .2), .3, .55)
    # boîtes en gradins
    zmax = max(z for _, z in prof)
    n = max(2, round((zmax - z0) / 3))
    with self.a(x, 0, 0, rz):
        for i in range(n):
            a, b = lerp(z0, zmax, i / n), lerp(z0, zmax, (i + 1) / n)
            q = [y for y in (lerp(y0, y1, k / 40) for k in range(41)) if zt(y) >= (a + b) / 2]
            if q:
                self.col(((q[0] + q[-1]) * s / 2, t / 2, (a + b) / 2), (q[-1] - q[0] + .1, t, b - a))


# ------------------------------------------------------------------------------------------------- objets du marais
@forme
def lotus(self, x, y, z, portee=16, e=1.0, fil=.5):
    """Lampe rose : suspendue à (x, y, z), globe et collerette de pétales."""
    with self.a(x, y, z, 0, None, e):
        zc = -fil - .55
        self.poutre("Trim", (0, 0, 0), (0, 0, -fil), .09)
        self.tour("Trim", [(.05, -fil + .05), (.34, -fil - .08), (.36, -fil - .16)], 6)
        self.tour("Lotus", [(.2, zc - .42), (.46, zc - .12), (.44, zc + .2), (.24, zc + .4)], 8)
        if not self.lod:
            for i in range(6):
                a = TAU * i / 6
                c = Vector((math.cos(a), math.sin(a), 0))
                self.feuille("Fleur", tuple(c * .2 + Vector((0, 0, zc - .5))), c * .8 + Vector((0, 0, .55)), c * -.4 + Vector((0, 0, 1)), .75, .55)
    self.lumiere(x, y, z - (fil + .5) * e, portee, 1.0, (255, 150, 180))


@forme
def potence_lotus(self, x, y, z, lg=1.4, portee=16):
    """Bras de bois sortant d'un mur (repère du mur) et sa lampe."""
    self.poutre("Wood", (x, .1, z), (x, -lg, z + .1), .28)
    self.poutre("Wood", (x, .1, z - 1.0), (x, -lg * .7, z), .18)
    self.lotus(x, -lg + .1, z, portee)


@forme
def nasse(self, x, y, z, lg=3.4, r=.85, rz=0.0, incl=0.0):
    """Nasse d'osier à anguilles : cône à claire-voie, axe le long de X."""
    with self.a(x, y, z, rz, Matrix.Rotation(math.radians(incl), 4, "Y")):
        n = 5 if self.lod else 9
        prof = [(0, r * .45), (lg * .18, r), (lg * .55, r * .92), (lg, r * .18)]
        for i in range(n):
            a = TAU * i / n
            self.tube("Paille", [(t - lg / 2, q * math.cos(a), q * math.sin(a)) for t, q in prof], .055, 3)
        if not self.lod:
            for t, q in prof[:3]:
                self.anneau("Paille", (t - lg / 2, 0, 0), q, .08, 9, 3, "X")
            self.anneau("Paille", (-lg / 2 + .5, 0, 0), r * .3, .06, 7, 3, "X")


@forme
def bottes(self, x, y, z=0.0, n=3, h=5.0, rz=0.0, incl=10.0):
    """Bottes de roseau dressées contre un mur (mur en +Y)."""
    with self.a(x, y, z, rz):
        for i in range(n):
            bx = (i - (n - 1) / 2) * 1.35 + self.u(-.15, .15)
            with self.a(bx, self.u(-.2, .2), 0, 0, Matrix.Rotation(math.radians(-incl), 4, "X")):
                hh = h * self.u(.85, 1.1)
                self.tour("Paille", [(.52, 0), (.62, .3), (.42, hh * .55), (.62, hh * .9), (.75, hh), (.1, hh * .93)], 8,
                          module=lambda a, t, k: 1 + .12 * math.sin(7 * a + k * 3))
                self.anneau("Trim", (0, 0, hh * .55), .46, .07, 8, 3)
        self.bloc(0, 0, 0, h, n * 1.35, 1.5)


@forme
def anguille(self, x, y, z, lg=3.0):
    """Anguille pendue par la tête à (x, y, z)."""
    ph = self.u(0, TAU)
    n = 3 if self.lod else 7
    P = [(x + .2 * math.sin(ph + i / n * 6) * i / n, y + .1 * math.cos(ph + i / n * 5) * i / n, z - .25 - lg * i / n) for i in range(n + 1)]
    self.tube("Anguille", P, lambda t: .2 * (1 - .72 * t) + .02, 5)
    self.poutre("Paille", (x, y, z + .1), (x, y, z - .3), .07)


@forme
def bol_lampe(self, x, y, z, r=.6):
    """Bol éclairé des Murmures."""
    self.tour("Cuivre", [(r * .4, 0), (r * .92, r * .45), (r, r * .75), (r * .86, r * .75), (r * .4, r * .35)], 8, x, y, z)
    self.tour("Cire", [(.12, r * .35), (.1, r * .9), (.03, r * .95)], 6, x, y, z)
    self.flamme(x, y, z + r * .95, .3)


@forme
def corde_tour(self, x, y, z, r=.9, tours=3):
    for i in range(1 if self.lod else tours):
        self.anneau("Paille", (x, y, z + .14 + .22 * i), r - .07 * i, .13, 10, 4)


@forme
def rames(self, x, y, z, rz=0.0, n=2, lg=8.0):
    """Rames dressées contre un mur (en +Y)."""
    with self.a(x, y, z, rz):
        for i in range(n):
            bx = i * .9 + self.u(-.1, .1)
            self.poutre("WoodB", (bx, -.5, 0), (bx, -.05, lg - 1.8), .2)
            self.poutre("WoodB", (bx, -.08, lg - 2.0), (bx, .02, lg), .75, .14, haut=(0, 1, 0), fin=.6)


@forme
def fumee_pot(self, x, y, z0, z1, r=.8, verte=False, cle="Trim"):
    """Conduit de tôle coudé et son chapeau."""
    self.tour(cle, [(r, 0), (r, z1 - z0 - .6), (r * 1.25, z1 - z0 - .5), (r * 1.25, z1 - z0 - .2), (r * .7, z1 - z0 - .2)], 8, x, y, z0)
    if not self.lod:
        for q in (.25, .6):
            self.tour(cle, [(r * 1.1, -.12), (r * 1.14, 0), (r * 1.1, .12)], 8, x, y, lerp(z0, z1, q), bouchons=False)
    self.tour(cle, [(r * 1.4, .35), (.05, .95)], 8, x, y, z1 - .2)
    for s in (-1, 1):
        self.poutre(cle, (x + s * r * .7, y, z1 - .4), (x + s * r * .9, y, z1 + .2), .12)
    if verte:
        self.tour("VertVase", [(r * .72, 0), (r * .5, .14)], 8, x, y, z1 - .2)
    self.bloc(x, y, z0, z1, 1.8 * r, 1.8 * r)
    self.point("fumee_verte" if verte else "fumee", x, y, z1 + 1.5)


# ------------------------------------------------------------------------------------------------- vues et planches
def _importer(nom, e, soir, M=None):
    avant = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(S.SORTIE, nom + ".glb"))
    objs = [o for o in bpy.data.objects if o not in avant]
    for o in objs:
        if o.type != "MESH":
            continue
        p = o.name.split(".")[0]
        o.data.color_attributes[0].name = "Color"
        o.data.color_attributes.active_color = o.data.color_attributes[0]
        o.data.materials.clear()
        tex = e["textures"].get(p)
        o.data.materials.append(S.matiere_blender(p, (tuple(e["couleurs_defaut"][p]), e["matieres"][p], tex[3:] if tex else None), soir, True))
        if p == "VerreSol":
            b = o.data.materials[0].node_tree.nodes["Principled BSDF"]
            b.inputs["Transmission Weight"].default_value, b.inputs["Roughness"].default_value = .92, .06
    if M is not None:
        for o in objs:
            if not o.parent:
                o.matrix_world = M @ o.matrix_world
    return objs


def temoin(x, y, z=0.0):
    """Personnage de 5,5 studs."""
    m = S.Modele("temoin", {"_ao": 0, "Accent": (186, 70, 52), "Cire": (222, 180, 140)})
    for s in (-1, 1):
        m.bx("Stone", x + s * .55 - .42, y - .45, z, .84, .9, 2.2)
    m.bx("Accent", x - 1.1, y - .55, z + 2.2, 2.2, 1.1, 2.0)
    for s in (-1, 1):
        m.bx("Accent", x + s * 1.45 - .35, y - .4, z + 2.1, .7, .8, 2.05)
    m.tour("Cire", [(.3, 0), (.62, .25), (.64, .9), (.35, 1.3)], 10, x, y, z + 4.2)
    m.finir()
    S.poser("temoin", S.vers_meshes(m))


def voir(nom, ang, chemin, res=(800, 540), ouvertes=False, soir=False):
    """Une image d'un modèle livré. ang = face, autre, dos, haut, eau, ou cam:x;y;z;tx;ty;tz[;focale]."""
    d = {e["nom"]: e for e in S.lire_manifeste()["modeles"]}
    e = d[nom]
    dedans = "interieur" in nom
    bpy.ops.wm.read_factory_settings(use_empty=True)
    g = d[e["groupe"]] if dedans else e
    _importer(g["nom"], g, soir)
    if dedans:
        _importer(nom, e, soir)
    for p in g.get("portes", []):
        R = Matrix.Translation(p["pivot"]) @ Matrix.Rotation(math.radians(p["rot_z"] + (p["angle_ouvert"] if ouvertes else 0)), 4, "Z")
        _importer(p["vantail"][:-4], p, soir, R)
    S.ciel(soir)
    S.sol("Sol_vue", (44, 66, 60), z=-3.0)
    mn, mx = Vector(g["emprise"]["min"]), Vector(g["emprise"]["max"])
    mn.z = 0
    c = (mn + mx) / 2
    lum = g["lumieres"] + (e["lumieres"] if dedans else [])
    if ang.startswith("cam:"):
        v = [float(q) for q in ang[4:].split(";")]
        cam, cible, foc = Vector(v[:3]), Vector(v[3:6]), v[6] if len(v) > 6 else 28
    else:
        az, el, k = dict(face=(-30, 9, 1.0), autre=(40, 12, 1.0), dos=(150, 18, 1.05), haut=(-35, 40, 1.15), droit=(0, 6, 1.0))[ang]
        az, el = math.radians(az), math.radians(el)
        R = max((mx - mn).length * .5, 14)
        cible = Vector((c.x, c.y, mx.z * .42))
        cam = cible + Vector((math.sin(az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el))) * R * 2.45 * k
        foc = 40
        p = Vector(g.get("porte") or (0, mn.y, 0))
        temoin(p.x - 4.5, max(mn.y + .6, p.y - 1.5), p.z)
    if dedans:
        S.lampes(sorted([(Vector(q["position"]), q) for q in lum], key=lambda q: (q[0] - cam).length), 4.5, 16)
        for dp in (Vector(cam),):
            S.lampes([(dp, dict(portee=16, intensite=.7, couleur=[255, 214, 170]))], 1.0, 1)
    elif soir:
        S.lampes([(Vector(q["position"]), q) for q in lum], 1.0, 20)
    S.rendre(chemin, cam, cible, foc, res, 10, expo=.3 if soir else 1.4 if dedans else .15)


def planche(lot, vues, col=4, res=(480, 340)):
    """vues = [(modèle, angle, portes ouvertes)] -> art/preview/carte/croquevase_lot<lot>.png. Une vue plus récente que son modèle est gardée."""
    lignes = (len(vues) + col - 1) // col
    P = np.zeros((lignes * res[1], col * res[0], 4), "f")
    P[..., :3], P[..., 3] = .02, 1
    os.makedirs(S.BROUILLON, exist_ok=True)
    for i, (nom, ang, ouv) in enumerate(vues):
        f = os.path.join(S.BROUILLON, f"planche{lot}_{nom}_{abs(hash_(ang))}.png")
        glb = os.path.join(S.SORTIE, nom + ".glb")
        if not os.path.exists(f) or os.path.getmtime(f) < os.path.getmtime(glb):
            voir(nom, ang, f, res, ouv)
        im = bpy.data.images.load(f)
        a = np.empty(res[0] * res[1] * 4, "f")
        im.pixels.foreach_get(a)
        x, y = i % col * res[0], (lignes - 1 - i // col) * res[1]
        P[y:y + res[1], x:x + res[0]] = a.reshape(res[1], res[0], 4)
        bpy.data.images.remove(im)
    im = bpy.data.images.new("planche", col * res[0], lignes * res[1])
    im.pixels.foreach_set(P.ravel())
    im.filepath_raw, im.file_format = os.path.join(S.APERCU, f"croquevase_lot{lot}.png"), "PNG"
    im.save()
    print("== planche", im.filepath_raw)


def hash_(s):
    return sum((i + 1) * ord(c) for i, c in enumerate(s))


def lancer(lot, vues):
    """Point d'entrée d'un script de lot : production par le lanceur de Hautépine (manifeste, LOD, vantaux, collisions), vues ou planche."""
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []

    def opt(n, d=None):
        return a[a.index(n) + 1] if n in a else d
    if "--vues" in a:
        os.makedirs(S.BROUILLON, exist_ok=True)
        for nom in opt("--vues").split(","):
            for i, ang in enumerate((opt("--angles") or "face,dos").split(",")):
                k = ang if ang[:4] != "cam:" else f"cam{i}"
                voir(nom, ang, os.path.join(S.BROUILLON, f"{nom}_{k}.png"), (600, 410), "--ouvertes" in a)
    elif "--planche" in a:
        planche(lot, vues)
    else:
        sys.argv += ["--modules", "croquevase_lot1,croquevase_lot2"] + ([] if "--only" in a else ["--lot", str(lot)])
        import hautepine  # noqa: F401  (produit à l'import)
        m = S.lire_manifeste()
        m.pop("hauteur_passerelles", None)
        m["niveau"] = "z = 0 : `sol` du lot (sur l'eau, 19,5 = marais + 3) ; les pieux descendent à z = -9"
        m["textures_source"] = "art/export/carte/val_daube_village/textures et art/export/batiments/textures"
        import json
        for e in m["modeles"]:
            if "VerreSol" in e["matieres"]:
                e["transparence"] = {"VerreSol": .6}
        with open(os.path.join(S.SORTIE, "manifeste.json"), "w", encoding="utf-8") as f:
            json.dump(m, f, indent=1, ensure_ascii=False)
