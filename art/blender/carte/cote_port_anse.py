"""Lot 3 : Anse-aux-Mouettes. Cinq maisons de pêcheur basses et penchées contre le vent, fumoir, chapelle des marins."""
import math
from contextlib import contextmanager

from mathutils import Matrix, Vector

import cote_port_formes as F
import cote_port_mareval as M
import cote_port_meubles as B
from cote_port_lieux import bloc, chaines, croupe, motif_barque
from cote_port_mareval import V
from cote_port_outils import PI, TAU, lerp, rot


@contextmanager
def penche(a, kx=0.0, ky=0.0):
    """Tout ce qui est construit dedans penche : x += kx.z, y += ky.z. Les pieds restent à leur place."""
    t = a.T.copy()
    a.T = t @ Matrix(((1, 0, kx, 0), (0, 1, ky, 0), (0, 0, 1, 0), (0, 0, 0, 1)))
    try:
        yield
    finally:
        a.T = t


class Barque:
    """Coque retournée, quille en l'air, tableau arrière en façade (-Y), étrave au fond. t : arrière -> avant, v : plat-bord -> quille."""

    def __init__(self, L, l, H, z):
        self.L, self.l, self.H, self.z = L, l, H, z

    def pt(self, t, v, s, e=0.0):
        w = self.l / 2 * (.84 + .16 * math.sin(PI * min(1, t * 1.5))) * max(0.0, 1 - max(0, (t - .45) / .55) ** 2.5) ** .75
        h = self.H * (1 + .22 * (2 * t - .9) ** 2)
        c, n = math.cos(v * PI / 2), math.sin(v * PI / 2)
        y = -self.L / 2 + t * self.L - (.05 * self.L * v if t > .9 else 0) * (t - .9) * 10
        return Vector((s * ((w + e) * c ** .72), y, self.z + (h + e) * n ** .92 + .5 * (1 - v) * (2 * t - 1) ** 2))


def carene(a, b, p="WoodB", virures=8, membrures=True, manque=0.0, liston="Accent"):
    """Bordé à clins de la coque retournée, quille, étrave, tableau (à percer dessous), membrures visibles par dedans."""
    n, m = (12, virures) if a.d else (6, 4)
    for s in (-1, 1):
        for i in range(m):
            for k in range(n):
                t0, t1, v0, v1 = k / n, (k + 1) / n, i / m, (i + 1) / m
                if manque and a.d and a.rng.random() < manque and i:
                    continue
                q = [b.pt(t0, v0, s, .2), b.pt(t1, v0, s, .2), b.pt(t1, v1, s, .02), b.pt(t0, v1, s, .02)]
                nn = Vector((s * (1 - v0), 0, .3 + v0))
                a.face(p, q, nn)                                    # quadrilatère jusqu'à l'étrave : le triangle y laissait des trous
                a.face(p, [q[0], q[1], b.pt(t1, v0, s, 0), b.pt(t0, v0, s, 0)], Vector((s * .3 * v0, 0, -1)))
                # doublure intérieure partout : on voit dedans par l'étrave et sous la coque qui déborde
                d = [b.pt(t0, v0, s, -.1), b.pt(t1, v0, s, -.1), b.pt(t1, v1, s, -.1), b.pt(t0, v1, s, -.1)]
                a.face(p, d, -nn)
        a.tube(liston, [b.pt(t / 10, .0, s, .3) for t in range(11)], .24, 5)
        a.tube("Wood", [b.pt(t / 10, .34, s, .22) for t in range(11)], .15, 4)
    # quille et étrave
    for k in range(n):
        q0, q1 = b.pt(k / n, 1, 1, .3), b.pt((k + 1) / n, 1, 1, .3)
        a.poutre("Wood", q0, q1 + (q1 - q0) * .04, .7, 1.1)
    et = [b.pt(1, v, 1, .2) for v in (1, .75, .5, .25, 0)]
    for q0, q1 in zip(et, et[1:]):
        a.poutre("Wood", q0, q1 + (q1 - q0) * .05, .7, .9, haut=(1, 0, 0))


def tableau(a, b, trou=None, p="Wood"):
    """Tableau arrière : grand arc plein, planches verticales, fenêtre ronde, gouvernail resté en place."""
    N = 14 if a.d else 6
    arc = [b.pt(0, v / N, -1) for v in range(N + 1)] + [b.pt(0, 1 - v / N, 1) for v in range(1, N + 1)]
    prof = [(q.x, q.z) for q in arc]
    pr, last = [], -1e9
    for x, z in prof:
        if x > last + 1e-4:
            pr.append((x, z))
            last = x
    y = -b.L / 2 + .3
    a.mur(p, pr[0][0], pr[-1][0], pr, .5, [trou] if trou else [], z0=b.z, y=y, dos=False, dessus=False, bouts=False)
    if a.d:
        x = pr[0][0] + .3
        while x < pr[-1][0] - .6:
            w = a.u(1.0, 1.5)
            c = x + w / 2
            zt = max((z for (xa, z), (xb, _) in zip(pr, pr[1:]) if xa <= c <= xb), default=b.z) - .25
            zb = b.z
            if trou and trou[0] - .3 < c < trou[1] + .3:
                zb = trou[3] + .3
            if zt - zb > .4:
                a.boite(p, (c, y - .1, (zt + zb) / 2), (w - .08, a.u(.16, .3), zt - zb), j=.03, sans="y+")
            x += w
    a.tube("Accent", [q + Vector((0, .05, 0)) for q in arc], .3, 5)


def amarres(a, b, ts=(.22, .5, .76), y0=0.0):
    """Cordes passées par-dessus la coque, tendues par des pierres trouées : le toit ne s'envole pas."""
    for t in ts:
        pts = [b.pt(t, v, -1, .34) for v in (0, .25, .5, .75)] + [b.pt(t, 1, 1, .95)] + [b.pt(t, v, 1, .34) for v in (.75, .5, .25, 0)]
        g, d = pts[0] + Vector((-.6, 0, -1.8)), pts[-1] + Vector((.6, 0, -1.8))
        a.tube("Rope", [g] + pts + [d], .13, 4)
        for q, s in ((g, -1), (d, 1)):
            a.revol("Stone", q + Vector((0, 0, -1.2)), [(.3, 0), (.75, .3), (.7, .9), (.25, 1.3)], 7, mod=lambda t_, z_: 1 + .12 * math.sin(3 * t_ + 1))


def murets(a, l, L, h, baies=None, ep=1.2):
    """Murs bas de galets et de craie, largeur l (x), longueur L (y)."""
    bloc(a, 0, 0, l, L, 0, h, baies or {}, "pierre", dessus=True, ep=ep)
    if a.d:
        for c, (rz, w, d) in {"e": (90, L, l), "o": (270, L, l), "n": (180, l, L)}.items():
            with a.at(rz=rz):
                for _ in range(int(w * h / 5)):
                    s = a.u(.7, 1.5)
                    a.boite("Stone", (a.u(-w / 2 + .8, w / 2 - .8), -d / 2 - .06, a.u(.4, h - .5)), (s, .3, s * .62), j=.1, sans="y+")


def dune(a, l, prof, h, touffes, sd=0.0):
    """Bourrelet de sable adossé à un mur (le mur est en +Y) : crête molle, pied qui file vers -Y, rides, touffes d'oyats."""
    nx, ny = (18, 8) if a.d else (8, 4) if not a.loin else (4, 2)

    def P(u, v):
        x = l * (u - .5)
        k = max(0.0, math.sin(PI * u)) ** .7 * (.82 + .18 * math.sin(7 * u + sd))
        p_ = prof * (.55 + .45 * math.sin(PI * u)) * (1 + .12 * math.sin(5 * u + sd))
        z = h * k * (1 - v) ** 1.6 + .09 * math.sin(v * 24 + 5 * u) * k * (1 - v) * v * 3
        return Vector((x + .8 * math.sin(3 * v + sd) * v, -p_ * v, max(0.0, z)))
    g = [[P(i / nx, k / ny) for k in range(ny + 1)] for i in range(nx + 1)]
    a.nappe("Sand", g, deux=False)
    for q0, q1 in zip(g, g[1:]):                                    # dos vertical, fermé contre le mur
        a.face("Sand", [(q0[0].x, 0, 0), (q1[0].x, 0, 0), q1[0], q0[0]], (0, 1, 0))
    for _ in range(touffes if a.d else touffes // 3):
        q = P(a.u(.1, .9), a.u(.02, .75))
        herbe(a, q, a.u(1.5, 2.8), 7 if a.d else 4)


def dune_a(a):
    dune(a, 26, 9, 6.0, 26, .4)


def dune_b(a):
    dune(a, 15, 6, 3.0, 13, 2.1)


def herbe(a, c, h, n, p="Moss", vent=.55):
    c = Vector(c)
    for _ in range(n):
        t = a.u(0, TAU)
        d = Vector((math.cos(t), math.sin(t), 0))
        q = c + d * a.u(0, .45)
        s = Vector((-d.y, d.x, 0)) * .09
        k = h * a.u(.65, 1.1)
        m, e = q + d * .2 * k + Vector((vent * .3 * k, 0, k * .62)), q + d * .35 * k + Vector((vent * k, 0, k * .92))
        lame(a, p, q, m, e, s)


def lame(a, p, q, m, e, s, ep=.07):
    """Brin d'oyat épais : section en triangle du pied à mi-hauteur, puis une pointe."""
    o = s.cross(m - q).normalized() * ep
    a.solide(p, [q - s, q + s, q + o, m - s * .7, m + s * .7, m + o * .7], [(0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5), (0, 2, 1)])
    a.solide(p, [m - s * .7, m + s * .7, m + o * .7, e], [(0, 1, 3), (1, 2, 3), (2, 0, 3)])


def bouees(a, x, y, z, n, pas=1.0, chute=.8):
    """Guirlande de flotteurs pendus à un mur."""
    for i in range(n):
        q = (x + i * pas, y, z - (.5 + chute * a.rng.random()))
        a.tube("Rope", [(q[0], y + .1, z), (q[0], y, q[2])], .05, 3)
        F.bouee(a, q[0], y, q[2] - .7, .42, "Accent" if i % 2 else "Sail")


def pied(a, x, y, n=3):
    """Menu désordre de seuil : casiers, tonneau, corde."""
    F.casier(a, x, y, 0, rz=8)
    if n > 1:
        F.casier(a, x + .2, y + .1, 1.75, rz=-14)
    if n > 2:
        F.tonneau(a, x + 3.4, y + .2, 0, 1.05, 2.7)
    F.glene(a, x - 2.9, y - .3, 0, .9)


def poutrelle(a, x, y, z, n, L, s=1):
    """Perches de séchage dépassant du mur avec poissons pendus par la queue."""
    for i in range(n):
        F.poisson(a, x + i * L / n, y, z, a.u(1.5, 2.0), "Sail" if i % 3 else "Accent")


def anse_1(a):
    """La grande barque retournée : tableau en façade, porte dans le tableau, gouvernail au-dessus."""
    with penche(a, .05):
        murets(a, 15, 25, 4.6, {"s": [dict(t="porte", x=0, z=.2, l=4.4, h=4.4, marche=True)], "e": [], "o": [], "n": []})
        b = Barque(30, 19, 12.5, 4.4)
        with a.at(0, 1.4, 0):
            carene(a, b)
            tableau(a, b, (-2.6, 2.6, 4.4, 8.9, 1.2))
            amarres(a, b)
            y = -b.L / 2
            F.fenetre(a, -5.6, 7.0, 2.4, 2.6, y=y + .2, arc=.8, tour=None, appui="Wood", carreaux=(2, 2))
            F.fenetre(a, 5.6, 7.0, 2.4, 2.6, y=y + .2, arc=.8, tour=None, appui="Wood", carreaux=(2, 2))
            M.oculus(a, 0, 13.0, 1.2, y + .2)
            a.poutre("Wood", (0, y - .4, 14.6), (0, y - .4, 18.8), .5, 1.6, ch=.1)         # gouvernail et sa barre
            a.poutre("Trim", (0, y - .1, 15.6), (0, y - 1.4, 15.6), .5, .22)
            a.poutre("Trim", (0, y - .1, 17.6), (0, y - 1.4, 17.6), .5, .22)
            with a.at(-2.3, y + .6, .5):
                a.boite("WoodB", (2.3, 0, 4.0), (4.5, .3, 8.2))
                for z in (1.6, 6.4):
                    a.boite("Trim", (1.7, -.2, z), (3.2, .14, .34))
                a.revol("Trim", (3.9, -.3, 4), [(.2, -.2), (.34, 0), (.2, .2)], 6, rot(90))
            for s in (-1, 1):
                a.poutre("Wood", (s * 2.75, y + .2, 0), (s * 2.75, y + .2, 10), .7, .7, ch=.1)
            a.poutre("Wood", (-3.6, y + .1, 10.2), (3.6, y + .1, 10.2), .9, .8, ch=.12)
        F.cheminee(a, 3.4, 8, 11.5, 8.4, l=2.4, p=2.2, pots=1, fume=True)
        F.potence(a, -3.9, -13.6, 9.6, lg=1.8, e=.9)
        bouees(a, 3.8, -13.9, 9.6, 5, .95)
    F.filet(a, [(9.8, -8, 6.0), (9.8, 6, 6.0), (12.4, 5.4, .7), (12.4, -7.4, .7)], 10, 7, .4, l=.11, flotteurs=8, bruit=.14)
    for y in (-8, 6):
        a.poutre("Wood", (9.8, y, 0), (9.8, y, 6.6), .4)
    a.poutre("Wood", (9.8, -8.6, 6.2), (9.8, 6.6, 6.2), .3)
    pied(a, -7.4, -15.4)
    B.banc(a, 5.6, -14.8, 0, 4)
    a.col((0, 0, 8), (16, 27, 16))


def anse_2(a):
    """Les Jumelles : deux petites barques côte à côte sur un mur de bois flotté, cheminée de galets entre les deux."""
    with penche(a, .07):
        bs = {"s": [dict(t="porte", x=-5.4, z=.2, l=4.2, h=7.4, pp="Accent"), V(1.6, 3.2, 3.0, 3.6, tour=None, appui="Wood"), V(7.4, 3.2, 3.0, 3.6, tour=None, appui="Wood")],
              "e": [V(-4, 3.2, 2.8, 3.4, tour=None, appui="Wood")], "o": [V(3, 3.2, 2.8, 3.4, tour=None, appui="Wood")], "n": []}
        bloc(a, 0, 0, 23, 17, 0, 8.4, bs, "planches")
        for x in (-11.4, -2, 4.6, 11.4):
            a.poutre("Wood", (x, -8.8, 0), (x + a.u(-.2, .2), -8.8, 8.6), .8, .7, ch=.1, j=.05)
        a.poutre("Wood", (-12.4, -9, 8.3), (12.4, -9, 8.3), 1.0, 1.0, ch=.12)
        for x, H, dy in ((-6.2, 8.2, 0), (6.2, 7.2, 1.0)):
            b = Barque(22.5, 13.2, H, 8.4)
            with a.at(x, 1.0 + dy, 0):
                carene(a, b, "WoodB", 7)
                tableau(a, b)
                M.oculus(a, 0, 11.9, 1.1, -b.L / 2 + .2)
                amarres(a, b, (.3, .68))
                a.tube("Wood", [(0, -b.L / 2 - .1, 14.6 + H - 8), (0, -b.L / 2 - 1.6, 15.4 + H - 8)], .3, 6)
                F.lanterne(a, 0, -b.L / 2 - 1.5, 15.2 + H - 8, .9)
        a.boite("Roof", (0, 1.6, 9.4), (2.4, 20, .4), rot(3))
        F.cheminee(a, 0, 3.6, 8, 12.6, l=2.8, p=2.6, pots=2, fume=True)
        F.gouttiere(a, 0, -9.0, 9.2, .4)
        F.filet(a, [(5.0, -9.6, 8.0), (11.6, -9.6, 8.0), (11.6, -9.9, 6.2), (5.0, -9.9, 6.4)], 7, 2, .5, l=.1, flotteurs=5)
        F.potence(a, -8.8, -8.6, 8.0, lg=1.8, e=.9)
    F.tonneau(a, 0, -10.6, 0, 1.2, 3.0)
    pied(a, 9.4, -11.4, 2)
    for x in (-3.0, -2.2):                                          # avirons appuyés
        a.tube("Wood", [(x, -10.4, .1), (x + .5, -9.2, 9.6)], .16, 5)
        a.boite("Wood", (x + .08, -10.2, 1.6), (.7, .12, 2.8), rot(-7), j=.02)
    a.col((0, 0, 8), (24, 19, 16))


def anse_3(a):
    """La Haute-Paille : cabane sur pilotis, escalier, séchoir à poissons sous le plancher, demi-coque en auvent."""
    zp = 9.0
    for x in (-8.4, 0, 8.4):
        for y in (-7, 1, 8):
            a.tube("Wood", [(x + a.u(-.5, .5), y + a.u(-.3, .3), 0), (x, y, zp - .6)], lambda t: .75 - .15 * t, 7)
            if a.d:
                F.algues(a, [(x + .5 * math.cos(k * 1.6), y - .5, 2.4) for k in range(4)], (.6, 1.6), .3)
    for s in (-1, 1):
        a.poutre("Wood", (s * 8.4, -7, 1.6), (s * 8.4, 8, 7.6), .5, .6)
        a.poutre("Wood", (-8.4, s * 7.4, 1.4), (0, s * 7.4, 7.6), .5, .6)
    for y in (-7, 1, 8):
        a.poutre("Wood", (-9.6, y, zp - .9), (9.6, y, zp - .9), .9, 1.0, ch=.1)
    F.planches(a, "Wood", -9.8, 9.8, -12.4, 9.6, zp, 1.2, .35, sens="y", sans="", lg=(6, 12))
    for x in (-9, 9):
        a.poutre("Wood", (x, -7, 4.5), (x, -11.8, zp - .5), .6, .7)
    a.col((0, -1.4, zp - .2), (19.6, 22, .4))
    F.garde_corps(a, (-9.6, -12.2, zp), (3.4, -12.2, zp), 3.2)
    F.garde_corps(a, (-9.6, -12.2, zp), (-9.6, -6.4, zp), 3.2)
    F.garde_corps(a, (9.6, -12.2, zp), (9.6, -6.4, zp), 3.2)
    with a.at(6.4, -12.4, 0):
        F.escalier(a, -2.4, 2.4, -10.6, 0, 0, zp, garde="gd")
    with a.at(0, 1.4, zp), penche(a, .09):
        bs = {"s": [dict(t="porte", x=3.8, z=.1, l=4.2, h=8.0, tour=None, marche=False, pp="Accent"), V(-3.8, 3, 4.6, 4.2, tour=None, appui="Wood", volets="Accent")],
              "e": [V(0, 3, 3, 4, tour=None, appui="Wood")], "o": [V(-1, 3, 3, 4, tour=None, appui="Wood")]}
        bloc(a, 0, 0, 18, 15, 0, 9.4, bs, "planches")
        for sx in (-1, 1):
            for sy in (-1, 1):
                a.poutre("Wood", (sx * 9, sy * 7.5, 0), (sx * 9, sy * 7.5, 9.6), .9, .9, ch=.12)
        croupe(a, 0, 0, 18, 15, 9.4, 8.2, deb=1.2, rang=1.25, larg=1.4)
        F.lucarne(a, -3.6, -6.4, 10.6, 3.0, 3.6, 4.0)
        F.cheminee(a, 5.2, 2.6, 13, 7.4, l=2.0, p=2.0, pots=1, fume=True)
        # auvent : avant de barque scié en deux au-dessus de la porte
        n, m = (8, 5) if a.d else (4, 2)

        def P(u, v, e=0.0):
            t = PI * v
            k = 1 - max(0, (u - .3) / .7) ** 2.2
            return Vector((3.8 + (3.3 + e) * k * math.cos(t), -7.4 - 4.2 * u, 8.7 + (1.8 + e) * k ** .5 * math.sin(t) + .7 * u))
        for i in range(n):
            for k in range(2 * m):
                q = [P(i / n, k / (2 * m), .1), P((i + 1) / n, k / (2 * m), .1), P((i + 1) / n, (k + 1) / (2 * m), .1), P(i / n, (k + 1) / (2 * m), .1)]
                if i == n - 1:
                    q = [q[0], q[1], q[3]]
                a.deux("WoodB", q)
        for s in (0, 1):
            a.tube("Accent", [P(i / 8, s, .1) for i in range(9)], .16, 4)
            a.poutre("Wood", (3.8 + (1 - 2 * s) * 2.9, -7.5, 5.6), (3.8 + (1 - 2 * s) * 2.6, -10.2, 9.0), .35)
        F.lanterne(a, 3.8, -9.6, 9.8, .9)
        bouees(a, -8.4, -7.9, 8.4, 3, 1.0)
    # poissons pendus sous la terrasse
    for y in (-10.6, -8.8):
        a.tube("Wood", [(-8.8, y, 7.4), (3.2, y, 7.5)], .14, 5)
        poutrelle(a, -8.2, y, 7.2, 9 if a.d else 4, 11)
    pied(a, -4.6, -1, 3)
    a.col((0, 1.4, zp + 5), (18, 15, 10))


def anse_4(a):
    """La Courbée : craie et ardoise basse, étayée de côtes de baleine, à demi mangée par la dune ; oyats sur le toit."""
    with penche(a, .16):
        bs = {"s": [dict(t="porte", x=1, z=.2, l=4.4, h=6.8, arc=1.2, pp="Accent"), V(-6.4, 2.6, 3, 3.4, arc=.8), V(7.6, 2.6, 3, 3.4, arc=.8, volets="Accent")], "e": [V(0, 2.6, 3, 3.4, arc=.8)], "n": [V(3, 2.8, 2.6, 3)]}
        bloc(a, 0, 0, 24, 16, 0, 8.6, bs, "chaux")
        chaines(a, 0, 0, 24, 16, 0, 8.6)
        if a.d:
            a.ouv = [(-8, -5, 2, 7, 0), (-1.6, 3.6, 0, 8, 0), (6, 9.2, 2, 7, 0)]
            a.moellons("Stone", -10, 10, 1, 7.6, -8, 6)
        croupe(a, 0, 0, 24, 16, 8.6, 10.5, deb=1.5, rang=1.35, larg=1.5)
        F.lucarne(a, -5, -7.6, 9.4, 3.4, 4.2, 5.0, forme="cuivre")
        F.lucarne(a, 6, -7.6, 9.4, 3.4, 4.2, 5.0, forme="cuivre")
        F.cheminee(a, 7.6, 1.6, 12, 11.4, l=2.6, p=2.4, pots=2, fume=True)
        if a.d:
            for _ in range(22):
                x, t = a.u(-9, 1), a.u(.1, .75)
                herbe(a, (x, -9.5 * (1 - t), 8.7 + 10.5 * t + .2), a.u(.9, 1.6), 3)
        F.potence(a, 4.6, -8, 7.8, lg=1.8, e=.9)
        F.enseigne(a, -2.2, -8, 8.2, F.motif_poisson, lg=2.6, l=2.6, h=2.0)
    # côtes de baleine en arcs-boutants, côté sous le vent
    for y in (-6.6, -2.2, 2.2, 6.6):
        a.tube("Sail", [(12 + 7.4 * math.cos(PI / 2 * k / 7) ** .9, y, 10.4 * math.sin(PI / 2 * k / 7)) for k in range(8)], lambda t: .62 - .3 * t, 6)
        a.boite("Stone", (19.4, y, .4), (1.8, 1.6, .8), j=.12)
    pied(a, 9.6, -10.4, 2)
    B.banc(a, -3.4, -9.6, 0, 3.6)
    a.col((.6, 0, 9), (25, 17, 18))
    a.col((-14, 0, 2.4), (4, 18, 4.8))


def anse_5(a):
    """Le Château-de-poupe : arrière d'un navire échoué redressé en maison, galerie de fenêtres, mât scié en cheminée et vigie."""
    with penche(a, -.05):
        murets(a, 17, 17, 3.0, {"s": [dict(t="porte", x=0, z=.2, l=4.4, h=2.8, tour="Stone")], "n": [], "e": [], "o": []})
        # deux ponts évasés
        nv = [(3.0, 8.4, 8.2, 8.2), (10.4, 9.8, 8.6, 9.2), (18.0, 8.6, 7.6, 10.2)]
        for (z0, x0, y0, f0), (z1, x1, y1, f1) in zip(nv, nv[1:]):
            q = [(-x0, -f0, z0), (x0, -f0, z0), (x0, y0, z0), (-x0, y0, z0), (-x1, -f1, z1), (x1, -f1, z1), (x1, y1, z1), (-x1, y1, z1)]
            a.solide("WoodB", q, [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7), (0, 1, 2, 3)])
            n = 7 if a.d else 0
            for i in range(n):                                      # préceintes horizontales
                t = (i + .5) / n
                xx, ff, yy, zz = lerp(x0, x1, t), lerp(f0, f1, t), lerp(y0, y1, t), lerp(z0, z1, t)
                for s in (-1, 1):
                    a.poutre("WoodB", (s * (xx + .06), -ff, zz), (s * (xx + .06), yy, zz), .18, (z1 - z0) / n - .1)
                a.poutre("WoodB", (-xx, yy + .06, zz), (xx, yy + .06, zz), .18, (z1 - z0) / n - .1)
            a.poutre("Accent", (-x1 - .3, -f1 - .2, z1), (x1 + .3, -f1 - .2, z1), .7, .8, ch=.14)
            for s in (-1, 1):
                a.poutre("Accent", (s * (x1 + .15), -f1 - .3, z1), (s * (x1 + .15), y1, z1), .6, .7, ch=.12)
        # galerie de fenêtres, colonnettes torses
        for x in (-7.0, -3.5, 0, 3.5, 7.0):
            F.fenetre(a, x * .98, 11.6, 2.5, 4.6, y=-9.75, arc=.8, tour=None, appui="Accent", carreaux=(2, 3), prof=.5)
        for x in (-8.7, -5.2, -1.75, 1.75, 5.2, 8.7):
            a.revol("Accent", (x, -10.1, 11), [(.4, 0), (.4, .3), (.24, .5), (.32, 3), (.22, 5.6), (.42, 6), (.42, 6.4)], 7)
        for x in (-5.8, 5.8):
            F.fenetre(a, x, 4.8, 2.4, 3.2, y=-8.75, tour=None, appui="Wood", carreaux=(2, 2), prof=.5)
        a.boite("WoodB", (0, -8.85, 4.6), (4.4, .3, 8.4))
        for z in (2.4, 7.0):
            a.boite("Trim", (-.5, -9.05, z), (3.2, .14, .34))
        for s in (-1, 1):
            a.poutre("Wood", (s * 2.6, -9, 0), (s * 2.6, -9.2, 9.2), .7, .7, ch=.1)
        a.poutre("Wood", (-3.3, -9.3, 9.3), (3.3, -9.3, 9.3), .9, .7, ch=.1)
        # cartouche sculpté : soleil levant de cuivre et nom gratté
        a.extrude("Accent", [(-9.4, -10.4, 18.4), (9.4, -10.4, 18.4), (7.6, -10.4, 20.2), (3.2, -10.4, 21.0), (0, -10.4, 22.6), (-3.2, -10.4, 21.0), (-7.6, -10.4, 20.2)], (0, .5, 0))
        a.revol("Sail", (0, -10.4, 20.2), [(0, 0), (1.1, 0), (.9, .4), (0, .6)], 10, rot(90))
        for k in range(9 if a.d else 0):
            t = PI * k / 8
            a.poutre("Sail", (1.3 * math.cos(t), -10.55, 20.2 + 1.3 * math.sin(t) * .8), (2.4 * math.cos(t), -10.55, 20.2 + 2.1 * math.sin(t) * .8), .3, .14, haut=(0, 1, 0), l2=.08)
        for s in (-1, 1):
            F.lanterne(a, s * 8.2, -10.6, 23.4, 1.5)
            a.tube("Trim", [(s * 8.2, -10.4, 18.4), (s * 8.2, -11.2, 21), (s * 8.2, -10.6, 23.5)], .13, 5)
        # toit : pont goudronné, claire-voie, mât scié et nid-de-pie
        F.planches(a, "Wood", -8.6, 8.6, -10, 7.6, 18.6, 1.2, .3, sens="y")
        F.garde_corps(a, (-8.4, 7.4, 18.6), (8.4, 7.4, 18.6), 2.8, "Wood", col=False)
        for s in (-1, 1):
            F.garde_corps(a, (s * 8.4, -9.8, 18.6), (s * 8.4, 7.4, 18.6), 2.8, "Wood", col=False)
        with a.at(-2.6, -2, 18.6):
            a.boite("Wood", (0, 0, 1), (5, 4, 2), sans="z-")
            for s in (-1, 1):
                a.pan("Glow", (-2.4, s * 2, 2), (2.4, s * 2, 2), (2.4, 0, 3.6), (-2.4, 0, 3.6), 9, 9, sous=.1) if s < 0 else a.face("Glow", [(-2.4, 2, 2), (2.4, 2, 2), (2.4, 0, 3.6), (-2.4, 0, 3.6)], (0, 1, 1))
        a.tube("Wood", [(4, 1, 18), (4.2, 1, 36)], lambda t: .9 - .3 * t, 9)
        a.revol("Wood", (4.15, 1, 31.2), [(.8, 0), (1.8, .4), (2.1, 2.6), (1.9, 2.6), (1.6, .7), (.6, .7)], 10)
        for x, y in ((-8, 7), (8, 7), (8, -9.6), (-8, -9.6)):
            a.tube("Rope", [(x, y, 19), (4.15, 1, 31)], .1, 4)
        F.cheminee(a, -5.6, 5, 18, 7, l=2.2, p=2.0, pots=1, fume=True)
        gt = [[(4.2 + 4.2 * u + .2 * v, 1 + .8 * math.sin(3 * u) * (1 - v), 30.4 - 1.5 * v - 5.6 * v * 1.0 - .5 * math.sin(PI * u)) for u in (0, .25, .5, .75, 1)] for v in (0, .5, 1)]
        a.nappe("Sail", gt)
    F.filet(a, [(-9.6, -8, 9.6), (-9.6, 6, 9.6), (-12.4, 6, .6), (-12.4, -8, .6)], 9, 8, .4, l=.11, flotteurs=7, bruit=.16)
    pied(a, 7.0, -11.6, 3)
    a.col((0, -1, 10), (20, 19, 20))


def fumoir(a):
    """Fumoir : haute cheminée de planches noircies, volets d'aération, rangées de poissons visibles par la porte ouverte."""
    with penche(a, .04):
        bloc(a, 0, 0, 12, 12, 0, 3, {"s": [dict(t="arche", x=0, z=0, l=5, h=3, tour=None)]}, "pierre", visite=True, dessus=True)
        nv = [(3, 6), (15, 5.1), (24, 3.4)]
        tr = [(-2.5, 2.5, 3, 10.4, 1.0)]
        for (z0, r0), (z1, r1) in zip(nv, nv[1:]):
            for k in range(4):
                with a.at(rz=90 * k):
                    if k == 0 and z0 == 3:
                        a.mur("WoodB", -r1, r1, z1, .5, tr, z0=z0, y=-r0 + .45, bouts=True)
                        M.bardage(a, "WoodB", -r1, r1, z0, z1, -r0 + .45, tr)
                    else:
                        a.face("WoodB", [(-r0, -r0, z0), (r0, -r0, z0), (r1, -r1, z1), (-r1, -r1, z1)], (0, -1, .1))
                        a.face("WoodB", [(-r0 + .4, -r0 + .4, z0), (r0 - .4, -r0 + .4, z0), (r1 - .4, -r1 + .4, z1), (-r1 + .4, -r1 + .4, z1)], (0, 1, 0))
                        for i in range(8 if a.d else 0):            # couvre-joints
                            t = -1 + 2 * (i + .5) / 8
                            a.poutre("WoodB", (t * r0, -r0 - .06, z0), (t * r1, -r1 - .06, z1 + .1), .4 + .3 * a.rng.random(), .2, haut=(0, 1, 0))
            for sx in (-1, 1):
                for sy in (-1, 1):
                    a.poutre("Wood", (sx * r0, sy * r0, z0), (sx * r1, sy * r1, z1), .7, .7, ch=.1)
            for k in range(4):
                with a.at(rz=90 * k):
                    a.poutre("Wood", (-r1 - .3, -r1 - .1, z1), (r1 + .3, -r1 - .1, z1), .6, .8, ch=.1)
        # lanterneau à abat-son
        for k in range(4):
            with a.at(rz=90 * k):
                for i in range(4):
                    a.boite("Wood", (0, -2.9, 24.7 + i * .8), (5.6, .7, .14), rot(-38))
                a.poutre("Wood", (-3, -3, 24), (-3, -3, 27.8), .5, .5)
        if a.loin:                                              # de loin les abat-son disparaissent : lanterneau plein
            a.boite("WoodB", (0, 0, 25.8), (6, 6, 3.8))
        croupe(a, 0, 0, 6, 6, 27.6, 4.6, deb=1.1, rang=1.1, larg=1.2)
        for z in (12.6, 9.2):                                       # poissons en rangs, dedans
            for y in (-3.2, -1.2, 1):
                a.tube("Wood", [(-4.4, y, z), (4.4, y, z)], .12, 4)
                for i in range(7 if a.d else 3):
                    F.poisson(a, -3.6 + i * (1.2 if a.d else 3), y, z - .1, 1.9, "Accent" if (i + int(z)) % 2 else "Sail")
        a.boite("Stone", (0, .6, .5), (6, 5, 1), j=.1, sans="z-")
        a.boite("Glow", (0, .6, 1.06), (4, 3, .14), j=.12, sans="z-")
        for i in range(5):
            a.tube("Wood", [(a.u(-2, 2), a.u(-1, 0), 1.2), (a.u(-2, 2), a.u(1, 2), 1.5)], .26, 5)
        with a.at(-2.6, -5.7, .4, rz=-112):                         # porte grande ouverte
            F.vantail(a, 5, 9.6, "Wood", planches=5)
    a.point("braises", "feu", 0, .6, 2.4, portee=20, couleur=[255, 130, 60])
    a.point("fumee", "fumee", 1, 0, 28)
    a.point("fumeur", "pnj", 3.8, -9.6, 0, regard="-Y")
    for i in range(12 if a.d else 4):                               # bûcher
        a.tube("Wood", [(6.8 + (i % 4) * 1.0, -3 + a.u(-.2, .2), .5 + (i // 4) * .9), (6.8 + (i % 4) * 1.0, 1 + a.u(-.2, .2), .5 + (i // 4) * .9)], .48, 6)
    for i in range(2):
        F.tonneau(a, -7.6, -3.4 + i * 2.7, 0, 1.2, 3)
        F.poisson(a, -7.6, -3.6 + i * 2.7, 3.6, 1.8, "Accent", incl=20)
    B.table(a, 7.6, -8.2, 0, 5, 2.6, h=3.2, tourne=False)
    for i in range(4):
        F.poisson(a, 6.2 + i * .9, -7.4, 3.36, 1.7, "Sail" if i % 2 else "Accent", rz=90, incl=0)
    a.col((0, 0, 14), (11, 11, 28))


def chapelle(a):
    """Chapelle des marins : nef basse de craie sous une coque retournée, clocher-mur à deux cloches, porche aux ex-voto."""
    with penche(a, .03):
        bs = {"s": [], "e": [V(x, 4, 2.2, 5.4, arc=1.1, carreaux=(2, 4)) for x in (-7, 0, 7)], "o": [V(x, 4, 2.2, 5.4, arc=1.1, carreaux=(2, 4)) for x in (-7, 0, 7)], "n": [V(0, 5, 3.0, 4.6, arc=1.5)]}
        bloc(a, 0, 0, 16, 28, 0, 11, bs, "pierre", dessus=True)
        for s in (-1, 1):                                           # contreforts
            for y in (-10.6, -3.5, 3.5, 10.6):
                a.boite("Stone", (s * 8.9, y, 4.2), (2.2, 2.0, 8.4), j=.06 * a.d, haut=(.9, 1.7), sans="z-")
        b = Barque(32, 19.5, 13, 10.8)
        with a.at(0, 1.4, 0):
            carene(a, b, "Roof", 9)
            tableau(a, b)                                           # arrière fermé, derrière le clocher-mur
            amarres(a, b, (.34, .66))
        # façade à clocher-mur
        y = -15.2
        tr = [(-2.8, 2.8, .3, 8.8, 2.0), (-1.9, 1.9, 13.6, 17.4, "rond"), (-4.2, -1.0, 27, 31, 1.6), (1.0, 4.2, 27, 31, 1.6)]
        prof = [(-9.4, 12), (-7.6, 12), (-5.8, 25.4), (5.8, 25.4), (7.6, 12), (9.4, 12)]
        a.mur("Stone", -9.4, 9.4, prof, 1.8, tr[:2], y=y, dessus=True)
        a.mur("Stone", -5.8, 5.8, [(-5.8, 34), (0, 38.6), (5.8, 34)], 1.8, tr[2:], z0=25.4, y=y)
        if a.d:
            a.ouv = tr
            a.moellons("Stone", -7, 7, 2, 24, y, 12, .16)
            a.moellons("Stone", -5, 5, 26, 33, y, 3, .16)
        for x0, x1, z in ((-9.8, 9.8, 12.2), (-6.2, 6.2, 25.5)):
            a.poutre("Stone", (x0, y - .1, z), (x1, y - .1, z), .8, .9, ch=.14) if z > 13 else [a.poutre("Stone", (u, y + .9, z), (v, y + .9, z), 2.4, .8, ch=.14) for u, v in ((-9.8, -7.2), (7.2, 9.8))]
        for s in (-1, 1):
            a.poutre("Stone", (s * 6.4, y + .9, 33.6), (0, y + .9, 38.9), 2.5, .7, ch=.12)
            with a.at(s * 2.6, y + .9, 27.6):                       # cloches
                a.revol("Accent", (0, 0, 0), [(1.15, 0), (1.2, .2), (.9, .7), (.72, 1.8), (.6, 2.4), (.2, 2.7)], 10)
                a.revol("Trim", (0, 0, -.5), [(0, 0), (.26, .2), (.2, .5), (.08, 1.4)], 6)
                a.poutre("Wood", (-1.8, 0, 3.0), (1.8, 0, 3.0), .5, .6)
        a.tube("Rope", [(2.6, y + .6, 27.2), (2.9, y - .4, 18), (3.6, y - .5, 6)], .08, 4)
        a.revol("Accent", (0, y + .9, 38.8), [(.6, 0), (.3, .8), (.16, 1), (.16, 3.2)], 7)
        a.extrude("Accent", [(-1.4, y + .9, 42), (1.6, y + .9, 42), (1.1, y + .9, 41.2), (-.9, y + .9, 41.2)], (0, .2, 0))          # girouette barque
        a.extrude("Accent", [(.1, y + .9, 42.1), (.1, y + .9, 44), (1.4, y + .9, 42.2)], (0, .2, 0))
        # rosace en gouvernail
        n = 16 if a.d else 8
        a.face("Glow", [(1.9 * math.cos(TAU * i / n), y + .8, 15.5 + 1.9 * math.sin(TAU * i / n)) for i in range(n)], (0, -1, 0))
        a.revol("Wood", (0, y + .3, 15.5), [(1.5, -.15), (2.1, -.15), (2.1, .2), (1.5, .2), (1.5, -.15)], 16, rot(90))
        for k in range(8):
            t = TAU * k / 8
            a.poutre("Wood", (.3 * math.cos(t), y + .3, 15.5 + .3 * math.sin(t)), (2.5 * math.cos(t), y + .3, 15.5 + 2.5 * math.sin(t)), .22, .24, haut=(0, 1, 0))
        a.revol("Accent", (0, y + .1, 15.5), [(.6, -.1), (.6, .2), (.2, .4)], 8, rot(90))
        F.porte(a, 0, .3, 5.6, 8.5, 2.0, y=y, prof=1.3, pp="Accent")
        # porche : deux étraves de barque dressées face à face, ex-voto pendus
        for s in (-1, 1):
            pts = [(s * (4.9 - 4.7 * (k / 8) ** 2.2), y - 4.4, .3 + 13.2 * math.sin(PI / 2 * k / 8) ** 1.0) for k in range(9)]
            a.tube("Wood", pts, .5, 6)
            for i in range(8 if a.d else 3):
                j = i if a.d else i * 3
                q0, q1 = Vector(pts[j]), Vector(pts[min(8, j + (1 if a.d else 3))])
                o = Vector((0, 4.4, 0))
                e = Vector((s * .25, 0, .1))
                if j > 1:
                    a.deux("WoodB", [q0 + e, q1 + e, q1 + o + e, q0 + o + e])
            a.boite("Stone", (s * 4.9, y - 4.4, .5), (1.8, 1.8, 1), j=.08 * a.d)
        for x, z, e in ((-1.9, 9.8, 1.0), (1.8, 9.2, .8), (0, 10.8, 1.3)):
            with a.at(x, y - 2.6, z, e=e, rz=12 * x):
                motif_barque(a, "Accent" if x else "Sail")
            a.tube("Rope", [(x, y - 2.6, z + .8 * e), (x * .7, y - 2.6, 12.4)], .04, 3)
        F.lanterne(a, -3.2, y - 3.6, 8.6, 1.0)
        F.lanterne(a, 3.2, y - 3.6, 8.6, 1.0)
        F.planches(a, "Wood", -5, 5, y - 5, y - .1, .3, 1.2, .3, sens="x")
    # stèles des disparus : rames plantées, noms
    for i, (x, h) in enumerate(((-13.4, 6.4), (-15.2, 5.2), (13.6, 5.8), (15.6, 6.8), (17.2, 4.9))):
        with a.at(x, -9 + 3 * (i % 3), 0, rx=a.u(-6, 6), ry=a.u(2, 9)):
            a.tube("Wood", [(0, 0, -.3), (0, 0, h * .62)], .17, 5)
            a.boite("Wood", (0, 0, h * .8), (.95, .16, h * .42), j=.05, haut=(.7, .12))
        herbe(a, (x, -9 + 3 * (i % 3), 0), 1.4, 5)
    for i in range(3):
        B.bougie(a, -2 + 4 * (i % 2) + .5 * i, -19.6 + .4 * i, .3, .8 + .2 * i)
    a.col((0, 0, 11), (17, 30, 22))
    a.point("seuil_chapelle", "interaction", 0, -21, 0)
    a.point("cloche_du_large", "son", 0, -14, 28)


def sechoir_poisson_loin(a):
    """Versions lointaines : construites à part, la simplification ouvrait les perches et les poissons."""
    for x in (-6, 0, 6):
        for s in (-1, 1):
            a.poutre("Wood", (x, s * 3.0, 0), (x, -s * .5, 8.6), .5)
    n = 8 if a.lod == 1 else 3
    for i, (y, z) in enumerate(((0, 7.4), (-1.05, 5.4), (1.05, 5.4), (-1.75, 3.4), (1.75, 3.4))):
        a.poutre("Wood", (-7.4, y, z), (7.4, y, z), .3)
        for k in range(n):                                          # poisson : losange fermé à six faces
            x, l, e = -6.6 + (k + .5) * 14.5 / n - .7, 1.7, .3 if a.lod == 1 else .5
            q = [(x - e, y, z - l * .6), (x, y - .14, z - l * .6), (x + e, y, z - l * .6), (x, y + .14, z - l * .6), (x, y, z), (x, y, z - l)]
            a.solide("Sail" if (k + i) % 3 else "Accent", q, [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4), (1, 0, 5), (2, 1, 5), (3, 2, 5), (0, 3, 5)])
    a.boite("Wood", (8.6, -1.4, .85), (3.4, 2.2, 1.7), rot(0, 0, 20), sans="z-")
    a.col((0, 0, 4.2), (13, 3, 8.4))


def sechoir_poisson(a):
    """Séchoir en A : perches et cinquante poissons fendus, claquant au vent."""
    if a.lod:
        return sechoir_poisson_loin(a)
    for x in (-6, 0, 6):
        for s in (-1, 1):
            a.tube("Wood", [(x + a.u(-.2, .2), s * 3.0, 0), (x, -s * .5, 8.6)], .26, 5)
    for i, (y, z) in enumerate(((0, 7.4), (-1.05, 5.4), (1.05, 5.4), (-1.75, 3.4), (1.75, 3.4))):
        a.tube("Wood", [(-7.4, y, z + a.u(-.1, .1)), (7.4, y, z + a.u(-.1, .1))], .16, 5)
        for k in range(10 if a.d else 4):
            F.poisson(a, -6.6 + k * (1.45 if a.d else 4.2), y, z - .1, a.u(1.4, 1.85), "Sail" if (k + i) % 3 else "Accent", rz=a.u(-25, 25), incl=90)
    F.casier(a, 8.6, -1.4, 0, rz=20)
    a.col((0, 0, 4.2), (13, 3, 8.4))


def sechoir_filets_loin(a):
    """Versions lointaines : mâts pleins et filets réduits à quelques brins épais (fermés)."""
    for x in (-10, 0, 10):
        a.poutre("Wood", (x, 0, 0), (x + .5, .2, 11), .7)
        a.col((x + .2, 0, 5.5), (1, 1, 11))
    a.poutre("Rope", (-9.5, .2, 10.4), (10.5, .2, 10.4), .25)
    nu, nv = (14, 10) if a.lod == 1 else (5, 3)
    for coins in ([(-9.4, .2, 10.2), (.2, .2, 10.2), (-.6, -2.6, 1.0), (-8.8, -2.2, 1.4)], [(.9, .2, 10.2), (10.2, .2, 10.2), (9.6, 2.4, 2.2), (1.6, 2.8, 1.2)]):
        c0, c1, c2, c3 = map(Vector, coins)
        P = lambda u, v: c0.lerp(c1, u).lerp(c3.lerp(c2, u), v)      # noqa: E731
        for i in range(nu + 1):
            a.brin("Rope", P(i / nu, 0), P(i / nu, 1), (.09 if a.lod == 1 else .2, 0, 0))
        for j in range(1, nv + 1):
            q0, q1 = P(0, j / nv), P(1, j / nv)
            a.brin("Rope", q0, q1, (0, 0, .09 if a.lod == 1 else .2))


def sechoir_filets(a):
    """Trois mâts et filets tendus à sécher, avec flotteurs."""
    if a.lod:
        return sechoir_filets_loin(a)
    for x in (-10, 0, 10):
        a.tube("Wood", [(x, 0, 0), (x + .5, .2, 11)], lambda t: .42 - .14 * t, 6)
        for s in (-1, 1):
            a.tube("Rope", [(x + .4, .2, 9.6), (x + .3, s * 5, .1)], .07, 3)
            a.boite("Wood", (x + .3, s * 5, .3), (.3, .3, .8), rot(s * 20))
    a.tube("Rope", [(-10 + .5, .2, 10.4), (-5, .2, 9.8), (.5, .2, 10.4), (5.4, .2, 9.7), (10.5, .2, 10.4)], .1, 4)
    F.filet(a, [(-9.4, .2, 10.2), (.2, .2, 10.2), (-.6, -2.6, 1.0), (-8.8, -2.2, 1.4)], 10, 9, 1.0, l=.11, flotteurs=9, bruit=.3)
    F.filet(a, [(.9, .2, 10.2), (10.2, .2, 10.2), (9.6, 2.4, 2.2), (1.6, 2.8, 1.2)], 10, 9, 1.2, l=.11, flotteurs=9, bruit=.3)
    F.casier(a, 4.0, -3.4, 0, rz=30)
    for x in (-10, 0, 10):
        a.col((x + .2, 0, 5.5), (1, 1, 11))
