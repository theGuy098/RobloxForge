"""Morceaux communs aux maisons de Brèchemoulin : perrons, balcons, auvents de toile, cheminées, cuisines, chambres."""
import math

import brechemoulin_outils as B
from mathutils import Matrix, Vector

lerp, TAU = B.lerp, math.tau
P = (5.2, 8.9)                       # largeur et hauteur courantes d'une porte de maison


def registre():
    L = []

    def modele(nom, type_, notes, teintes=None, **k):
        def deco(fn):
            L.append(dict(nom=nom, fn=fn, type=type_, notes=notes, teintes=teintes or B.teintes(), **k))
            return fn
        return deco
    return L, modele


def maison(modele, nom, notes, dedans=None, teintes=None, **k):
    """Déclare une maison (six pièces, 20 000 triangles) ; dedans = fonction de l'intérieur, livré à part."""
    def deco(fn):
        plus = dict(k.pop("plus", {}))
        if dedans:
            plus["interieur"] = nom + "_interieur.glb"
        modele(nom, "maison", notes, teintes, visitable=bool(dedans), plus=plus, **k)(fn)
        if dedans:
            modele(nom + "_interieur", "maison_interieur", "Intérieur, même origine que " + nom + ".", B.teintes(pieces=B.INTERIEUR), groupe=nom, visitable=True, prof=0.0)(dedans)
        return fn
    return deco


def pignons(m, b, h, zf, redents=0, cotes="EO", plus=1.5, cle="Stone"):
    for c in cotes:
        with m.cote(b, c) as d:
            m.pignon_leve(-d, d, h, zf, 1.2, redents, cle, plus=plus)


def cheminee(m, x, y, z0, z1, w=3.0, d=2.6, pots=2):
    m.cheminee(x, y, z0, z1, w, d, pots)
    m.col((x, y, (z0 + z1) / 2 + .2), (w * 1.05, d * 1.05, z1 - z0 + .5))


def perron(m, xa, xb, y0, y1, z1, palier=6.0, garde=True):
    """Escalier de pierre le long d'une façade, de xa (bas) vers xb (haut), puis palier plein de `palier` studs. y1 = nu du mur."""
    s = 1 if xb > xa else -1
    n = max(2, round(z1 / .95))
    for i in range(n):
        x, z = lerp(xa, xb, i / n), z1 * (i + 1) / n
        L = abs(xb - xa) / n
        a, c = sorted((x, x + s * L))
        if m.lod:
            continue
        m.bx("Stone", a, y0 + .1, -m.prof if i < 2 else 0, L, y1 - y0, z - .3 + (m.prof if i < 2 else 0))
        m.bx(m.rng.choice(("StoneB", "StoneD")), a - .12, y0 - .1, z - .32, L + .24, y1 - y0 + .1, .32, g=.03)
    a, c = sorted((xb, xb + s * palier))
    m.bx("Stone", a, y0 + .05, -m.prof, c - a, y1 - y0, z1 + m.prof - .35), m.bx("StoneB", a - .2, y0 - .25, z1 - .35, c - a + .4, y1 - y0 + .3, .35)
    with m.a((a + c) / 2, y0 + .05):
        m.appareil(-(c - a) / 2, (c - a) / 2, 0, z1 - .4, (), .5)
    m.col(((a + c) / 2, (y0 + y1) / 2, z1 / 2), (c - a, y1 - y0, z1))
    m.col_rampe((xa - s * .6, (y0 + y1) / 2, 0), (xb, (y0 + y1) / 2, z1), y1 - y0, .8)
    for i in range(3):
        u = (i + .5) / 3
        m.col((lerp(xa, xb, u + .12), (y0 + y1) / 2, z1 * u / 2 - .3), (abs(xb - xa) / 3 * .76, y1 - y0, max(.4, z1 * u - .6)))
    if garde:                                                 # parapet rampant, puis droit
        k = 5
        for i in range(k):
            u0, u1 = i / k, (i + 1) / k
            X0, X1, z = lerp(xa, xb, u0), lerp(xa, xb, u1), z1 * u1
            q0, q1 = sorted((X0, X1))
            m.bx("Stone", q0 + .02, y0 - .1, 0, q1 - q0 - .04, .8, z + 2.6), m.bx("StoneB", q0 - .1, y0 - .25, z + 2.6, q1 - q0 + .2, 1.1, .35, g=.02)
            m.col(((q0 + q1) / 2, y0 + .3, (z + 2.9) / 2), (q1 - q0, .9, z + 2.9))
        m.bx("Stone", a, y0 - .1, z1 - .1, c - a, .8, 2.9), m.bx("StoneB", a - .1, y0 - .25, z1 + 2.8, c - a + .2, 1.1, .35, g=.02)
        m.col(((a + c) / 2, y0 + .3, z1 + 1.5), (c - a, .9, 3.2))


def balcon(m, x0, x1, z, prof=3.6, toit=None, cle="Accent"):
    """Galerie de bois en façade (repère du mur) : consoles, plancher, balustres peints ; toit = hauteur des poteaux si couverte."""
    n = max(2, round((x1 - x0) / 5.5))
    m.bx("WoodB", x0, -prof, z - .3, x1 - x0, prof, .3), m.col(((x0 + x1) / 2, -prof / 2, z - .2), (x1 - x0, prof, .5))
    for i in range(n + 1):
        x = lerp(x0 + .3, x1 - .3, i / n)
        m.poutre("Wood", (x, .6, z - .65), (x, -prof - .3, z - .65), .5, .7), m.poutre("Wood", (x, 0, z - 3.4), (x, -prof * .75, z - .9), .45, arc=0 if m.lod else .3)
        m.poutre("Wood", (x, -prof + .25, z - .3), (x, -prof + .25, z + (toit or 3.9)), .45)
    for zz, w in ((3.6, .4), (.5, .28)):
        m.poutre("Wood", (x0, -prof + .25, z + zz), (x1, -prof + .25, z + zz), w, .36)
    k = 0 if m.lod else round((x1 - x0) / .85)
    for i in range(k):
        x = lerp(x0, x1, (i + .5) / k)
        m.poutre(cle, (x, -prof + .25, z + .5), (x, -prof + .25, z + 3.5), .14, .4, haut=(1, 0, 0))
    for x in (x0 + .2, x1 - .2):
        m.poutre("Wood", (x, -prof + .3, z + 3.6), (x, 0, z + 3.6), .34, .34), m.poutre("Wood", (x, -prof + .3, z + .5), (x, 0, z + .5), .26, .26)
        for i in range(0 if m.lod else 3):
            m.poutre(cle, (x, -prof + .9 + i * .9, z + .5), (x, -prof + .9 + i * .9, z + 3.5), .4, .14, haut=(1, 0, 0))
        m.col((x, -prof / 2, z + 2), (.4, prof, 4))
    m.col(((x0 + x1) / 2, -prof + .25, z + 2), (x1 - x0, .4, 4))


def auvent(m, x0, x1, z, prof=5.0, chute=2.0, rayures=6, poteaux=True, creux=.35):
    """Auvent de toile rayée bleu passé et crème, lambrequin (repère du mur)."""
    n = rayures
    for i in range(n):
        a, b = lerp(x0, x1, i / n), lerp(x0, x1, (i + 1) / n)
        P_, F = [], []
        k = 2 if m.lod else 5
        for j in range(k + 1):
            t = j / k
            for x in (a, b):
                P_.append((x, -prof * t, z - chute * t - creux * math.sin(math.pi * t)))
        zb = z - chute
        P_ += [(a, -prof - .05, zb - .75), ((a + b) / 2, -prof - .05, zb - 1.05), (b, -prof - .05, zb - .75)]
        for j in range(k):
            F.append((2 * j, 2 * j + 2, 2 * j + 3, 2 * j + 1))
        q = 2 * (k + 1)
        F.append((2 * k, q, q + 1, q + 2, 2 * k + 1))
        m.toile("AccentB" if i % 2 else "Cloth", P_, F, .1)
    m.poutre("Wood", (x0 - .3, -prof, z - chute - .15), (x1 + .3, -prof, z - chute - .15), .3), m.poutre("Wood", (x0 - .2, -.15, z + .1), (x1 + .2, -.15, z + .1), .35)
    if poteaux:
        for x in (x0, x1):
            m.poutre("Wood", (x, -prof, -.5), (x, -prof, z - chute), .42), m.col((x, -prof, (z - chute) / 2), (.45, .45, z - chute))


def linge(m, a, b, n=5, e=1.0):
    """Corde et toiles de sac qui sèchent, gonflées par le vent."""
    a, b = Vector(a), Vector(b)
    m.tube("Paille", [tuple(a.lerp(b, i / 6) - Vector((0, 0, .9 * math.sin(math.pi * i / 6)))) for i in range(7)], .06, 4)
    d = (b - a).normalized()
    v = Vector((-d.y, d.x, 0))
    for i in range(n):
        t = (i + .5) / n
        o = a.lerp(b, t) - Vector((0, 0, .9 * math.sin(math.pi * t)))
        w, h = (b - a).length / n * .4, m.u(2.2, 3.2) * e
        P_ = [tuple(o + d * w * s - Vector((0, 0, h * q)) + v * (1.1 * q * q * (1 + .3 * s))) for q in (0, .35, .7, 1) for s in (-1, 1)]
        m.toile(m.rng.choice(("Cloth", "ClothB", "AccentB")), P_, [(2 * j, 2 * j + 2, 2 * j + 3, 2 * j + 1) for j in range(3)], .09)


def lit(m, x, y, z, rz=0.0, couleur="AccentB"):
    m.lit(x, y, z, rz, couleur=couleur)


def atre(m, w=7.0, h=5.0, haut=12.0):
    """Grande cheminée de cuisine contre un mur (repère du mur intérieur : mur en +Y, on regarde vers +Y)."""
    for s in (-1, 1):
        m.bc("Stone", s * (w / 2 + .5), -1.3, h / 2, 1.2, 2.6, h, g=.04)
        m.bc("StoneB", s * (w / 2 + .5), -1.4, h - .35, 1.6, 3.0, .7, g=.04), m.col((s * (w / 2 + .5), -1.3, h / 2), (1.2, 2.6, h))
    m.poutre("Wood", (-w / 2 - 1.5, -2.5, h + .45), (w / 2 + 1.5, -2.5, h + .45), .9, .9)
    m.hexa("Stone", [(-w / 2 - 1.1, -2.7, h), (w / 2 + 1.1, -2.7, h), (w / 2 + 1.1, 0, h), (-w / 2 - 1.1, 0, h)], [(-1.7, -1.6, haut), (1.7, -1.6, haut), (1.7, 0, haut), (-1.7, 0, haut)])
    m.col((0, -1.2, (h + haut) / 2), (w * .75, 2.2, haut - h)), m.col((0, -1.4, h + .5), (w + 3, 2.6, 1))
    m.bx("Charbon", -w / 2, -.25, 0, w, .25, h), m.bx("StoneB", -w / 2 - .4, -3.6, -.1, w + .8, 3.6, .45), m.col((0, -1.8, .15), (w + .8, 3.6, .4))
    m.feu(0, -1.5, .35, .95)
    m.tube("Trim", [(-w / 2 + .3, -1.6, 3.9), (.2, -1.6, 4.1)], .08, 5), m.cyl("Trim", (0, -1.6, 4.1), (0, -1.6, 3.1), .05, n=5), m.marmite(0, -1.6, 1.9, .72)
    for x in (-2.6, -1.2, 1.4, 2.5):
        m.cruche(x, -2.6, h + .9, .5, m.rng.choice(("Cuivre", "StoneB", "Accent")))


def rideau(m, x0, x1, z0, z1, cle="AccentB"):
    """Deux pans de rideau devant une fenêtre (repère du mur intérieur, mur en +Y)."""
    m.poutre("Wood", (x0 - .8, -.35, z1 + .4), (x1 + .8, -.35, z1 + .4), .16)
    for s, x in ((1, x0 - .5), (-1, x1 + .5)):
        n = 5
        P_ = [(x + s * 1.15 * i / n * (1 if h else .72), -.35 - .16 * (i % 2), z) for h, z in ((1, z1 + .35), (0, z0 - .5)) for i in range(n + 1)]
        m.toile(cle, P_, [(i, i + 1, n + 2 + i, n + 1 + i) for i in range(n)], .08)


def plafonnier(m, x, y, z, lg=1.4):
    m.cyl("Trim", (x, y, z), (x, y, z - lg), .05, n=5)
    with m.a(x, y, z - lg):
        m.falot(1.3)
    m.lumiere(x, y, z - lg - 1, 34, 1.7)


def pigeonnier(m, x0, x1, z0, rangs=2, cols=4):
    """Boulins : cases sombres cintrées et planche d'envol (repère du mur)."""
    for j in range(rangs):
        for i in range(cols):
            x, z = lerp(x0, x1, (i + .5) / cols), z0 + j * 2.0
            m.plaque("Charbon", [(-.42, 0), (.42, 0), (.42, .7), (.25, 1.0), (-.25, 1.0), (-.42, .7)], .1, Matrix.Translation((x, -.1, z)))
        m.bc("WoodB", (x0 + x1) / 2, -.45, z0 + j * 2.0 - .1, x1 - x0, .9, .18)


def pigeon(m, x, y, z, rz=0.0, cle="Cloth"):
    with m.a(x, y, z, rz, e=.75):
        m.hexa(cle, [(-.22, -.3, 0), (.22, -.3, 0), (.18, .5, .1), (-.18, .5, .1)], [(-.16, -.45, .62), (.16, -.45, .62), (.1, .8, .34), (-.1, .8, .34)])
        m.tour(cle, [(.05, 0), (.2, .12), (.18, .3), (.05, .42)], 7, 0, -.42, .55), m.poutre("Paille", (0, -.55, .78), (0, -.85, .72), .08, fin=.3)


def pot(m, x, y, z=0.0, e=1.0, fleur="Fleur"):
    m.tour("Cuivre", [(.45 * e, 0), (.62 * e, .8 * e), (.7 * e, .85 * e), (.7 * e, 1.0 * e), (.5 * e, 1.0 * e)], 9, x, y, z)
    m.touffe("Foliage", (x, y, z + 1.0 * e), .6 * e, 14, .62 * e), m.touffe(fleur, (x, y, z + 1.35 * e), .5 * e, 7, .4 * e)


def lierre(m, x0, x1, z0, z1, n=70, cle="Foliage"):
    """Vigne ou glycine sur un mur (repère du mur) : un cep et des feuilles."""
    for s in range(3):
        x = lerp(x0, x1, .2 + .3 * s)
        m.tube("Wood", [(x, -.12, z0), (x + .5, -.18, lerp(z0, z1, .35)), (x - .4, -.16, lerp(z0, z1, .7)), (x + .3, -.15, z1)], .09, 4)
    for _ in range(n if not m.lod else 0):
        t = m.rng.random()
        m.feuille(cle if m.rng.random() < .75 else "FoliageB", (lerp(x0, x1, m.rng.random()), -.2 - m.u(0, .25), lerp(z0, z1, t ** .8)), (m.u(-.6, .6), -.5, -.8), (0, -1, .3), m.u(.4, .62), .42)
