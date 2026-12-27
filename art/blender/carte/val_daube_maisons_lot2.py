"""Lot 2 : trois maisons au toit crevé par les éclats du Colosse, chacune en deux états (abîmée, réparée) sur les mêmes murs et la même origine.

a : la maison de l'école (toit brisé à deux pentes, clocheton, préau), avec intérieur ;
b : la maison du charron (haute maison carrée, toit en pavillon à égouts retroussés, hangar à roues) ;
c : la maison du pêcheur (toit en coque de barque retournée, figure de proue, filets).
"""
import math

import val_daube_maisons_outils as O
from val_daube_maisons_outils import Matrix, Vector, cote, lerp, noise, penche
from val_daube_village_maisons import outils_jardin

MODELES, modele = O.catalogue()
TAU = math.tau


def etats(nom, notes_a, notes_r, teintes, **kw):
    """Inscrit les deux versions d'une maison : fn(m, abimee)."""
    def deco(fn):
        for etat, autre, notes in (("abimee", "reparee", notes_a), ("reparee", "abimee", notes_r)):
            modele(f"{nom}_{etat}", notes, teintes, groupe=nom, etat=etat, autre_etat=f"{nom}_{autre}", **kw)(lambda m, e=etat: fn(m, e == "abimee"))
        return fn
    return deco


def creve(s0, v0, a, b, graine=0.0, bord=.34):
    """Trou aux bords déchirés, centré en (s0, v0), demi-axes a et b."""
    def f(s, v):
        x, y = (s - s0) / a, (v - v0) / b
        t = math.atan2(y, x)
        return x * x + y * y < 1 + bord * noise.noise(Vector((math.cos(t) * 1.7 + graine, math.sin(t) * 1.7, graine)) * 1.6) * 2
    return f


def large(s0, v0, a, b):
    """Zone de tuiles neuves : le trou et un peu autour."""
    return lambda s, v: ((s - s0) / (a * 1.3)) ** 2 + ((v - v0) / (b * 1.3)) ** 2 < 1


def chevrons_casses(m, P, X, bas, haut, w=.5):
    """Chevrons brisés dans le trou. P(x, v) = point du dessous du toit ; pour chaque x, un moignon d'en bas (jusqu'à bas) et un d'en haut."""
    for i, x in enumerate(X):
        a, b, c, d = (Vector(P(x, v)) for v in (bas[0], bas[1] + m.u(-.03, .05), haut[0] - m.u(-.03, .05), haut[1]))
        m.poutre("Wood", a, b, w, w * 1.2, fin=.45, g=.03)
        for k in range(2):          # échardes
            e = (b - a).normalized()
            m.poutre("WoodB", b - e * .3, b + e * m.u(.4, .9) + Vector((m.u(-.25, .25), 0, m.u(-.1, .3))), .16, fin=.15)
        if i % 2:
            m.poutre("Wood", d, c, w, w * 1.2, fin=.45, g=.03)
        else:                        # celui-ci pend
            m.poutre("Wood", d, d + (c - d) * .4 + Vector((m.u(-.3, .3), .3, -2.2)), w, w * 1.2, fin=.6, g=.03)


def debris(m, pts, cle="Roof", larg=1.5, n=5, r=1.6):
    """Tas de tuiles tombées autour de chaque point."""
    for x, y in pts:
        for i in range(n):
            a, q = m.u(0, TAU), r * math.sqrt(m.u(0, 1))
            m.tuile_libre(x + q * math.cos(a), y + q * math.sin(a), .02 + .13 * (i % 3), m.u(0, 360), larg * m.u(.75, 1), cle, m.u(-.18, .3))


def bache(m, f, s0, s1, v0, v1, cle="Cloth", nu=9, nv=6, leve=.75, pli=.22):
    """Toile tendue sur le toit f(s, v), plis et coin qui bâille ; cordes au bord."""
    P = []
    for j in range(nv + 1):
        for i in range(nu + 1):
            s, v = lerp(s0, s1, i / nu), lerp(v0, v1, j / nv)
            p = Vector(f(s, v))
            n = (Vector(f(s + .02, v)) - p).cross(Vector(f(s, min(1, v + .02))) - p).normalized()
            k = leve + pli * math.sin(i * 2.4 + j * .8) + .35 * noise.noise(p * .5)
            if i == 0 and j < 2:
                k += 1.3 - .6 * j
            P.append(tuple(p + n * k))
    m.toile(cle, P, [(j * (nu + 1) + i, j * (nu + 1) + i + 1, (j + 1) * (nu + 1) + i + 1, (j + 1) * (nu + 1) + i) for j in range(nv) for i in range(nu)], .12)
    return P


def corde(m, a, b, creux=.4, r=.06):
    m.tube("Paille", [(lerp(a[0], b[0], t / 6), lerp(a[1], b[1], t / 6), lerp(a[2], b[2], t / 6) - creux * math.sin(math.pi * t / 6)) for t in range(7)], r, 4)


# ================================================================================================= a. la maison de l'école
ECOLE = dict(Wall=(238, 226, 200), Accent=(66, 98, 134), AccentB=(190, 72, 54), Wood=(120, 76, 50), WoodB=(170, 126, 82), Roof=(186, 92, 62), RoofB=(154, 74, 54), RoofN=(222, 128, 84),
             Jaune=((236, 190, 90), "Divers"), Bleu=((92, 132, 176), "Divers"), Ardoise=((58, 66, 66), "Divers"), _mousse=.18)
EA = (-12.5, 12.5, -8, 9)
EH = 11.5
E_AV = [(-10.6, 9.6), (-8.6, 12.4), (-5.4, 21), (.5, 26)]
E_AR = [(11.6, 9.6), (9.6, 12.4), (6.4, 21), (.5, 26)]
E_TROU = (.71, .50, .17, .25)


def _ecole_def(m):
    m.deforme = penche(15, .4, 16, .2, 31, portes=[(-7, -8)])


@etats("maison_toit_a", "Maison de l'école, toit crevé par un éclat du Colosse : trou béant au-dessus de la classe, chevrons brisés, bâche mal nouée, tuiles au sol.",
       "Maison de l'école réparée : tuiles neuves plus claires à l'endroit du trou, éclat du Colosse devenu banc dans la cour.",
       ECOLE, visitable=True, interieur="maison_toit_a_interieur", metier="maître d'école", sol=(-12.5, 12.5, -8, 9))
def ecole(m, abime):
    m.souche("maison_toit_a:murs")
    _ecole_def(m)
    x0, x1, y0, y1 = EA
    m.fondation(x0, x1, y0, y1)
    po, fs = (3.2, 7.8, .5, 9.2), [(11, 15.4, 4, 9), (17.8, 22.2, 4, 9)]
    with cote(m, "S", *EA) as L:
        m.mur("Wall", 0, L, .5, EH + 1.4, 1.1, [po] + fs, "WallB")
        m.pans(0, L, 3, EH + .6, [(po[0], po[1], 0, po[3])] + fs, "grille", w=.7, bas=False), m.soubassement(0, L, 3, .5, sauf=[(po[0] - .8, po[1] + .8)])
        m.porte(*po, 1.1, "Accent", style="clous")
        for f in fs:
            m.fenetre(*f, 1.1, carreaux=(3, 3), fleurs=True, dedans=True)
    with cote(m, "N", *EA) as L:
        f = (10, 15, 4.4, 9)
        m.mur("Wall", 0, L, .5, EH + 1.4, 1.1, [f], "WallB"), m.soubassement(0, L, 3, .5), m.fenetre(*f, 1.1, carreaux=(3, 3), dedans=True)
        m.pans(0, L, 3, EH + .6, [f], "grille", w=.7, bas=False), m.buches(1.6, -2.4, 6, 4.2)
    for c in "EO":
        with cote(m, c, *EA) as L:
            m.mur("Wall", 0, L, .5, EH, 1.1, [], "WallB"), m.soubassement(0, L, 3, .5)
            m.pans(0, L, 3, EH, [], "croix", w=.7, bas=False)
            f = (lambda y: y - y0) if c == "E" else (lambda y: y1 - y)
            P = [(f(y), z) for y, z in ((y0, EH - .05), (-7.0, 15.2), (-5.6, 19.4), (.5, 24.9), (6.6, 19.4), (8, 15.2), (y1, EH - .05))]
            P = P if c == "E" else P[::-1]
            n = len(P)
            m.ajoute("Wall", [(x, y, z) for y in (0, 1.1) for x, z in P], [tuple(range(n)), tuple(range(n, 2 * n))[::-1]] + [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)])
            m.bloc(L / 2, .55, EH, 16, L - 2, 1.1), m.bloc(L / 2, .55, 16, 20.5, L - 5, 1.1), m.bloc(L / 2, .55, 20.5, 23.4, 5, 1.1)
            m.poutre("Wood", (.2, -.1, EH + .1), (L - .2, -.1, EH + .1), .6, .9, g=.03), m.poutre("Wood", (L / 2 - 6, -.1, 19.4), (L / 2 + 6, -.1, 19.4), .5, .8, g=.03)
            m.poutre("Wood", (L / 2, -.1, 19.8), (L / 2, -.1, 24.4), .5, .7, haut=(1, 0, 0))
            for s in (-1, 1):
                m.poutre("Wood", (L / 2 + s * 5.8, -.1, EH + .6), (L / 2 + s * 2.4, -.1, 19), .45, .7)
            m.fenetre(L / 2 - 1.6, L / 2 + 1.6, 13.2, 17.4, volets="Accent" if c == "E" else None, applique=True, carreaux=(2, 3))
    m.cheminee(8.6, 6.0, 15, 31, 3.2, 3.0, 1)
    # préau sur le côté de la porte : auvent à la cloche
    m.versant((-11.2, -13.2, 9.4), (-2.8, -13.2, 9.4), (-2.8, -8.2, 11.6), (-11.2, -8.2, 11.6), 1.6, 1.5, .3, forme="tuile")
    for x in (-10.4, -3.6):
        m.poteau(x, -12.4, 0, 9.4, .7), m.poutre("Wood", (x, -12.4, 6.8), (x + (1.9 if x < -7 else -1.9), -12.4, 9.2), .4)
    m.poutre("Wood", (-11, -12.4, 9.4), (-3, -12.4, 9.4), .6, .7, g=.03), m.fondation(-10.8, -3.2, -12.4, -8, .4, .3, "StoneB")
    with m.a(-11.0, -10.2, 0, -90):
        m.banc(0, -.2, 3.4, z=.4)
    # clocheton sur le faîte
    with m.a(-7, .5, 26.2):
        for sx in (-1, 1):
            for sy in (-1, 1):
                m.poutre("Wood", (sx * 1.3, sy * 1.3, -1.8), (sx * 1.3, sy * 1.3, 3.6), .4)
        m.bc("WoodB", 0, 0, .3, 3.2, 3.2, .3)
        m.bloc(0, 0, -1, 4.4, 3, 3), m.bloc(0, 0, 4.4, 7.2, 1.7, 1.7)
        m.pavillon([(2.3, 3.2), (1.4, 4.2), (.7, 6.4), (.04, 8.6)], rang=1.1, larg=1.2, ep=.22, epais=.2, forme="ecaille", col=False)
        m.poutre("Trim", (0, 0, 8.4), (0, 0, 10.6), .14), m.bc("Or", .5, 0, 10.1, 1.2, .08, .5)
        m.tour("Or", [(.78, .9), (.7, 1.1), (.5, 1.7), (.42, 2.2), (.1, 2.45)], 12), m.poutre("Wood", (-1.3, 0, 2.6), (1.3, 0, 2.6), .25), m.tour("Trim", [(.02, .62), (.16, .7), (.12, 1.0), (.02, 1.1)], 6)
    m.tube("Paille", [(-7, -1.0, 25.4), (-7, -8.8, 12.4), (-7, -13.4, 9.0), (-7, -13.5, 5.2)], .05, 4)
    # cour : balançoire, marelle, clôture, potager des élèves
    m.poutre("Wood", (8.4, -17.6, 8.6), (16.4, -17.6, 8.6), .5, .6)
    for x in (8.6, 16.2):
        for s in (-1, 1):
            m.poutre("Wood", (x, -17.6 + s * 2.0, -1), (x, -17.6 - s * .15, 8.9), .42), m.bloc(x, -17.6 + s * 1.5, 0, 4, .5, 1.2)
    for x, d in ((10.8, 0), (13.9, .7)):
        for s in (-.75, .75):
            m.tube("Paille", [(x + s, -17.6, 8.4), (x + s, -17.6 + d, 2.2)], .06, 4)
        m.bc("Accent", x, -17.6 + d, 2.1, 1.9, .8, .18)
    for i, (a, b) in enumerate(((0, 0), (0, 1), (-.55, 2), (.55, 2), (0, 3), (-.55, 4), (.55, 4), (0, 5))):
        m.bc("StoneB", 3.6 + a * 1.75, -20.4 + b * 1.6, .02, 1.5, 1.4, .3, m.u(-3, 3))
    m.dalles([(-7.2, -14.8, 1.3), (-6.7, -17.2, 1.2), (-7.4, -19.6, 1.3)])
    m.palissade([(-19.4, -21.2), (-9.6, -21.2)], 3, "Accent"), m.palissade([(-4.6, -21.2), (19.2, -21.2)], 3, "Accent")
    m.palissade([(-19.4, -21.2), (-19.4, -6)], 3, "Accent"), m.palissade([(19.2, -21.2), (19.2, -6)], 3, "Accent")
    with m.a(-15.6, -13.6, 0, 90):
        m.potager(0, 0, 10, 4.4, False)
    m.tonneau(14.0, -9.0, 0, 1.1, 2.9), m.panier(-16.6, -6.6, 0, "Pain")
    # toit
    m.souche("maison_toit_a:toit")
    L = lambda x: (x - x0 + 1.5) / (x1 - x0 + 3)
    t = creve(*E_TROU, 2.0) if abime else None
    kw = dict(rang=1.9, larg=1.75, forme="tuile", ep=.32, autre=.2)
    m.pan_courbe(x0 - 1.5, x1 + 1.5, E_AV, trou=t, neuf=None if abime else large(*E_TROU), **kw)
    m.pan_courbe(x1 + 1.5, x0 - 1.5, E_AR, **kw)
    m.faitage((x0 - 1.6, .5, 26.75), (x1 + 1.6, .5, 26.75), 1.2, .9)
    for x in (x0 - 1.4, x1 + 1.4):
        for P in (E_AV, E_AR):
            for a, b in zip(P, P[1:]):
                m.poutre("Accent", (x, a[0], a[1] + .1), (x, b[0], b[1] + .1), .35, .9, g=.02)
    m.point("maitre", -7, -10.4, .5), m.point("cour", 0, -16, 0), m.point("toit_trou", 7.6, -5.6, 19)
    # état
    m.souche("maison_toit_a:etat")

    def pt(x, v):
        Y = [0]
        for a, b in zip(E_AV, E_AV[1:]):
            Y.append(Y[-1] + math.dist(a, b))
        d = v * Y[-1]
        k = next(i for i in range(3) if Y[i + 1] >= d - 1e-9)
        q = (d - Y[k]) / (Y[k + 1] - Y[k])
        return x, lerp(E_AV[k][0], E_AV[k + 1][0], q), lerp(E_AV[k][1], E_AV[k + 1][1], q) - .2
    if abime:
        chevrons_casses(m, pt, (3.4, 5.4, 7.4, 9.2), (.12, .36), (.68, .93))
        m.poutre("Wood", (2.6, -5.1, 20.6), (5.2, -5.0, 20.0), .8, .9, fin=.6), m.poutre("Wood", (12, -5.2, 20.6), (9.4, -5.0, 21.0), .8, .9, fin=.6)
        f = lambda s, v: (lerp(x0 - 1.5, x1 + 1.5, s), pt(0, v)[1], pt(0, v)[2] + .5)
        P = bache(m, f, .42, .62, .30, .95, nu=8, nv=7, leve=1.15)
        corde(m, P[0], (-3.6, -12.6, 9.2), .5), corde(m, P[8], (4.5, -10.4, 10), .2), corde(m, P[-1], (4.6, 6, 22), .2)
        # dans la classe : l'éclat, la poutre tombée, le ciel
        m.rocher(7.2, -2.2, .55, 1.9)
        m.poutre("Wood", (3.4, -5.6, .9), (9.6, 1.0, 2.7), .6, .75, g=.05), m.poutre("Wood", (9.4, -5.4, .85), (4.8, -1.4, 1.6), .5, .6, fin=.5)
        with m.a(0, 0, .58):
            debris(m, [(5.2, -3.6), (9.2, -3.4), (6.6, .8)], n=6)
        m.rocher(14.6, -12.8, -.4, 1.5), debris(m, [(8, -10.6), (11.2, -11.6), (15.6, -10.8)], n=7, r=1.9), debris(m, [(2.6, -10.6)], n=4)
        m.poutre("Wood", (10.2, -12.6, .3), (6.4, -14.4, .3), .5, .6, g=.04, fin=.6)
        m.echelle((-1.2, -13.8, 0), (.4, -8.9, 13.2), 1.6, 11)
    else:
        with m.a(13.6, -12.2):           # l'éclat, taillé en banc par les enfants
            m.rocher(-1.8, .2, -.7, 1.15), m.rocher(1.8, 0, -.8, 1.1), m.bc("WoodB", 0, 0, 1.5, 5.6, 1.6, .35, g=.03), m.bloc(0, 0, 0, 1.7, 5.6, 1.6)
        for i in range(5):               # tuiles neuves en réserve
            for k in range(3):
                m.bc("RoofN", 1.2 + i * .34, -9.7 - k * .02, .85 + k * .02, .24, 1.5, 1.6, 0)
        m.bloc(1.9, -9.7, 0, 1.6, 1.9, 1.5)
        m.massif(16, -9.6, 3, 4, 12, ["Jaune", "Fleur"], 1.3)


@modele("maison_toit_a_interieur", "La classe : quatre pupitres doubles, bureau du maître, tableau noir, poêle, bibliothèque, mappemonde, boulier. La place sous le trou reste libre. À montrer de près.",
        dict(ECOLE, _pieces=O.INTERIEUR, _mousse=0), groupe="maison_toit_a", visitable=True)
def ecole_int(m):
    _ecole_def(m)
    m.bx("Sol", -11.4, -6.9, .5, 22.8, 14.8, .1), m.bloc(0, .5, .1, .6, 22.8, 14.8)
    for i in range(1, 9):
        m.bx("Wood", -11.4, -6.9 + i * 1.64, .58, 22.8, .05, .04)
    for x in (-3.8, 1.6):           # entraits, écartés du trou
        m.poutre("Wood", (x, -7, 12.2), (x, 8, 12.2), .8, 1.0, g=.03), m.bloc(x, .5, 11.7, 12.8, .8, 15)
        for y, s in ((-6.9, 1), (7.9, -1)):
            m.poutre("Wood", (x, y, 9.8), (x, y + s * 2.4, 12), .45, .55), m.poutre("Wood", (x, y + s * .2, 12.6), (x, y + s * 1.9, 19.2), .6, .7)
        m.poutre("Wood", (x, -5, 19.4), (x, 6, 19.4), .6, .7)
    with m.a(0, 0, .6):
        # tableau noir et estrade du maître, contre le pignon ouest
        with m.a(-11.3, 1.6, 0, 90):
            m.bc("Wood", 0, -.2, 5.6, 7.4, .25, 4.6, g=.02), m.bc("Ardoise", 0, -.36, 5.6, 6.7, .1, 3.9), m.bc("WoodB", 0, -.6, 3.25, 6.9, .6, .18)
            for i, (a, b, c, d) in enumerate(((-2.6, 6.6, -1.2, 6.7), (-2.6, 6.0, -.4, 6.0), (-2.6, 5.4, -1.6, 5.4), (1.0, 6.9, 1.7, 5.5), (1.7, 5.5, 2.4, 6.9), (1.25, 6.3, 2.15, 6.3), (-2.4, 4.6, 2.2, 4.6))):
                m.poutre("Cire", (a, -.44, b), (c, -.44, d), .05, .09)
            m.bc("WoodB", 0, -2.6, .25, 8.4, 5.0, .5, g=.02), m.bloc(0, -2.6, 0, .5, 8.4, 5.0)
        m.table(-7.6, 1.6, 4.6, 2.3, 90, z=.5), m.chaise(-9.4, 1.6, 90, .5)
        for i, c in enumerate(("Bleu", "AccentB", "Jaune")):
            m.bc(c if c != "AccentB" else "Accent", -7.5, 3.0 + .04 * i, 3.85 + i * .22, .95, 1.3, .2, 8 * i)
        m.bougie(-7.8, .2, 3.7), m.tour("Cuivre", [(.02, 0), (.3, .05), (.34, .35), (.1, .7), (.02, .75)], 8, -7.3, 1.4, 3.7)
        # pupitres
        for x, y in ((-2.6, -1.6), (-2.6, 4.2), (2.0, 4.2), (6.6, 4.6)):
            with m.a(x, y, 0, 90):
                m.hexa("WoodB", [(-1.9, -.75, 2.7), (1.9, -.75, 2.7), (1.9, .75, 2.35), (-1.9, .75, 2.35)][::1], [(-1.9, -.75, 2.95), (1.9, -.75, 2.95), (1.9, .75, 2.6), (-1.9, .75, 2.6)])
                for s in (-1, 1):
                    m.bc("Wood", s * 1.7, 0, 1.25, .25, 1.2, 2.4, g=.02)
                m.bloc(0, 0, 0, 2.8, 3.8, 1.5), m.banc(0, -1.75 + 3.4, 3.4)
                for s in (-1, 1):
                    m.bc("Ardoise", s * .95, .05, 2.86, .95, .7, .06), m.poutre("Cire", (s * .95 + .6, -.2, 2.95), (s * .95 + .65, .2, 2.85), .06)
        # poêle de fonte
        with m.a(9.7, 6.2):
            m.tour("Trim", [(.5, .35), (1.0, .5), (1.05, 3.0), (.85, 3.3), (.4, 3.5)], 12), m.bc("Glow", 0, -1.03, 1.4, .9, .12, .7), m.bc("Trim", 0, -1.06, 1.85, 1.2, .12, .14)
            for i in range(3):
                m.poutre("Trim", (.7 * math.cos(TAU * i / 3), .7 * math.sin(TAU * i / 3), 0), (.6 * math.cos(TAU * i / 3), .6 * math.sin(TAU * i / 3), .6), .2)
            m.tube("Trim", [(0, 0, 3.3), (0, 0, 9), (-.6, 0, 9.8), (-1.1, 0, 10.2), (-1.1, 0, 15.6)], .3, 8), m.bloc(0, 0, 0, 3.6, 2.1, 2.1), m.lumiere(0, -1.8, 2, 14, 1, (255, 150, 80))
        # bibliothèque
        with m.a(-1.0, 7.8):
            m.bc("Wood", 0, -.1, 2.0, 4.4, .2, 4.0), m.bloc(0, -.6, 0, 4.1, 4.4, 1.3)
            for s in (-1, 1):
                m.bc("Wood", s * 2.15, -.65, 2.0, .2, 1.2, 4.0)
            for z in (.2, 1.4, 2.6, 3.95):
                m.bc("WoodB", 0, -.65, z, 4.4, 1.2, .16)
                q = -1.95
                while z < 3.5 and q < 1.8:
                    e = m.u(.16, .3)
                    m.bc(m.rng.choice(("Bleu", "Jaune", "Cuivre", "Cuir", "Foliage")), q + e / 2, -.6, z + .5, e, .75, m.u(.75, .98)), m.bc("Cire", q + e / 2, -.62, z + .45, e * .7, .78, .7) if m.rng.random() < .2 else None
                    q += e + .03
            m.tour("Trim", [(.4, 4.03), (.42, 4.1), (.08, 4.2), (.08, 4.5)], 8, -1.1, -.6), m.tour("Bleu", [(.02, 4.45), (.4, 4.6), (.62, 5.0), (.62, 5.2), (.4, 5.6), (.02, 5.75)], 12, -1.1, -.6)
            m.anneau("Or", (-1.1, -.6, 5.1), .72, .05, 14, 4, "Y")
        # boulier, manteaux, carte
        with m.a(4.4, 7.8):
            m.bc("Wood", 0, -.15, 7.0, 4.8, .14, 3.4), m.bc("Cire", 0, -.26, 7.0, 4.5, .08, 3.1)
            for x, z, a, b, c in ((-1.1, 7.4, 1.5, 1.4, "Foliage"), (.6, 6.6, 1.8, 1.7, "Jaune"), (1.4, 7.7, .8, .7, "Foliage"), (-.4, 6.3, .5, 1.1, "Bleu")):
                m.bc(c, x, -.33, z, a, .05, b, 0, .12)
        with m.a(9.0, -6.7, 0, 180):
            m.bc("WoodB", 0, -.12, 6.2, 5, .2, .6)
            for i, c in enumerate(("AccentB", "Cloth", "AccentB")):
                m.poutre("Trim", (-1.6 + i * 1.6, -.2, 6.2), (-1.6 + i * 1.6, -.6, 6.4), .1)
                m.toile(c, [(-1.6 + i * 1.6 + q * (.35 + .3 * k), -.42 - .12 * abs(q), 6.2 - 2.7 * k) for k in (0, 1) for q in (-1, 0, 1)], [(3, 4, 1, 0), (4, 5, 2, 1)], .16)
        m.poteau(-3.2, -5.6, 0, 3.0, .22, socle=False), m.poteau(-.4, -5.6, 0, 3.0, .22, socle=False)
        for i in range(4):
            m.poutre("Trim", (-3.2, -5.6, .8 + i * .6), (-.4, -5.6, .8 + i * .6), .06)
            for k in range(6):
                m.tour(("Jaune", "Bleu", "Fleur", "Foliage")[i], [(.02, -.17), (.2, 0), (.02, .17)], 6, -2.9 + k * .32 + (.7 if (i + k) % 5 > 2 else 0), -5.6, .8 + i * .6)
    with m.a(-1.1, .6, 11.6):
        m.tube("Trim", [(0, 0, 0), (0, 0, -1.6)], .05, 4)
        with m.a(0, 0, -1.6):
            m.falot(1.4)
    m.lumiere(1, 1, 9.4, 26, 1.5)
    m.point("maitre_tableau", -8.6, -1.6, 1.1), m.point("eleve_1", 0, -1.6, .6), m.point("eleve_2", 0, 4.2, .6), m.point("eleve_3", 4.6, 4.2, .6)


# ================================================================================================= b. le charron
CHARRON = dict(Wall=(214, 178, 132), Accent=(126, 58, 46), AccentB=(206, 160, 90), Cloth=(176, 170, 140), Wood=(84, 62, 48), WoodB=(168, 122, 78), Roof=(112, 92, 78), RoofB=(92, 76, 66),
               RoofN=(178, 136, 92), Rouge=((176, 62, 48), "Wood"), _mousse=.3)
BC = (4.6, 0)           # centre de la tour carrée
B_PROFIL = [(12.0, 17.2), (9.6, 19.6), (5.6, 27.5), (.05, 40)]
B_TROU = (.36, .36, .2, .17)


def roue(m, r=2.0, cle="Wood", n=10):
    """Roue de charrette debout dans le plan XZ, centre à r du sol."""
    m.anneau("WoodB" if cle == "Wood" else cle, (0, 0, r), r - .16, .2, 20, 4, "Y"), m.anneau("Trim", (0, 0, r), r, .09, 20, 4, "Y")
    m.cyl(cle, (0, -.42, r), (0, .42, r), .42, n=8), m.cyl("Trim", (0, -.5, r), (0, .5, r), .16, n=6)
    for i in range(n):
        a = TAU * i / n
        m.poutre(cle if cle != "Wood" else "WoodB", (.35 * math.cos(a), 0, r + .35 * math.sin(a)), ((r - .2) * math.cos(a), 0, r + (r - .2) * math.sin(a)), .2, .28)


@etats("maison_toit_b", "Maison du charron, haut toit en pavillon éventré sur la rue : chevrons brisés, bâche rapiécée, éclat tombé dans la cour, clôture écrasée.",
       "Maison du charron réparée : bardeaux neufs plus clairs, épi redressé, charrette finie dans la cour.",
       CHARRON, metier="charron", sol=(-4.4, 13.6, -9, 9))
def charron(m, abime):
    m.souche("maison_toit_b:murs")
    m.deforme = penche(26, .2, 30, .22, 53, portes=[(6.8, -9)])
    A = (BC[0] - 9, BC[0] + 9, -9, 9)
    h1 = 9.8
    m.fondation(*A)
    po, f1 = (8.9, 13.5, .5, 9.1), (2.4, 6.4, 4, 8)
    for c in "SENO":
        with cote(m, c, *A) as L:
            o = [po, f1] if c == "S" else [(7, 11, 4, 8)] if c == "E" else []
            m.mur("Stone", 0, L, .5, h1, 1.1, o), m.soubassement(0, L, 2.2, .45, sauf=[(po[0] - .8, po[1] + .8)] if c == "S" else [])
            for f in o:
                if f is po:
                    m.porte(*po, 1.1, "Accent", dedans=False)
                else:
                    m.fenetre(*f, 1.1, fleurs=c == "S")
    for x, y in ((A[0], A[2]), (A[1], A[2]), (A[1], A[3]), (A[0], A[3])):
        m.chaine(x + (.45 if x == A[0] else -.45), y + (.45 if y == A[2] else -.45), .4, h1 - .2)
    H = (A[0] - .9, A[1] + .9, A[2] - .9, A[3] + .9)      # étage en encorbellement
    m.plafond(*[v + (.8 if i % 2 == 0 else -.8) for i, v in enumerate(H)], h1 + .5, col=False), m.bloc(BC[0], 0, h1, h1 + .5, 19.6, 19.6)
    for c, mo in (("S", "croix"), ("E", "epi"), ("N", "echarpe"), ("O", "echarpe")):
        with cote(m, c, *H) as L:
            fs = [(3.0, 6.6, 13, 17), (13.2, 16.8, 13, 17)] if c in "SE" else [(8, 11.8, 13, 17)]
            m.mur("Wall", 0, L, h1 + .2, 19.0, 1.0, fs), m.pans(0, L, h1 + .2, 19.0, fs, mo, w=.8)
            for f in fs:
                m.fenetre(*f, volets="Accent", fleurs=c == "S")
            for i in range(7):
                x = lerp(.8, L - .8, i / 6)
                m.poutre("Wood", (x, -.35, h1), (x, 1.6, h1), .55, .7)
    # enseigne : une roue rouge au milieu de la façade
    with m.a(BC[0], H[2] - .62, 11.6):
        roue(m, 2.1, "Rouge", 8)
    # hangar à roues
    X0 = -19.2
    m.versant((X0 - .2, -8.6, 8.8), (-5.0, -8.6, 8.8), (-5.0, 8.6, 14.6), (X0 - .2, 8.6, 14.6), 2.1, 2.2, autre=.25)
    for x in (X0 + .6, -12.2):
        m.poteau(x, -7.4, 0, 8.9, .8), m.poteau(x, 7.6, 0, 13.8, .8)
        m.poutre("Wood", (x, -8.2, 9.0), (x, 8.2, 14.0), .6, .8, g=.03)
        for s in (-1, 1):
            m.poutre("Wood", (x, -7.4, 6.4), (x + s * (2.0 if x > X0 + 1 else max(0, s) * 2), -7.4, 8.8), .4)
    m.poutre("Wood", (X0, -7.4, 9.0), (-5.4, -7.4, 9.0), .7, .8, g=.04), m.poutre("Wood", (X0, 7.6, 13.9), (-5.4, 7.6, 13.9), .7, .8, g=.04)
    n = 10
    for i in range(n):         # fond du hangar : planches
        m.bx("WoodB", X0 + .4 + i * 1.36, 7.7, 0, 1.3, .3, 13.2 + m.u(-.3, .1), .02)
    m.bloc(X0 + 7, 7.85, 0, 13.4, 13.6, .5)
    for i, (x, r) in enumerate(((-17.4, 2.0), (-13.2, 1.7), (-9.6, 2.1))):
        with m.a(x, 7.0, 0, 0, Matrix.Rotation(-.12, 4, "X")):
            roue(m, r)
        m.bloc(x, 6.7, 0, 2 * r, 2 * r, .7)
    with m.a(-8.2, 1.2):          # établi et bandages
        m.table(0, 0, 5.6, 2.4, 90, 3.3), m.bc("Trim", .2, 1.2, 3.6, .8, .5, .6), m.poutre("WoodB", (-.4, -1.6, 3.5), (.5, .4, 3.5), .2), m.bc("Trim", .5, .5, 3.6, .7, .35, .35, 30)
    m.anneau("Trim", (-15.4, 2.6, .25), 2.0, .16, 20, 4), m.anneau("Trim", (-15.2, 2.4, .5), 1.8, .14, 20, 4)
    m.buches(-18.6, 3.6, 3.4, 2.2, 2.4)
    for i in range(6):            # bois de charronnage
        m.poutre("WoodB", (-6.0 + m.u(-.2, .2), -5.6, .3 + (i // 3) * .55), (-6.2 + m.u(-.2, .2), 5.6, .3 + (i // 3) * .55 + m.u(-.05, .1)), .5, .5) if i % 3 == 0 else m.poutre("WoodB", (-5.4 - (i % 3) * .62, 3.4, .3 + (i // 3) * .55), (-5.4 - (i % 3) * .62, 6.8, .3 + (i // 3) * .55), .5, .5)
    m.bloc(-6.1, 0, 0, 1.2, .9, 11.4)
    # cour
    m.dalles([(6.6, -12.4, 1.4), (7.2, -14.9, 1.25), (6.4, -17.4, 1.3), (7.0, -19.8, 1.2)])
    m.palissade([(-19, -21), (-14, -21)], 3), m.palissade([(9.6, -21), (18.6, -21)], 3), m.palissade([(18.6, -21), (18.6, 4)], 3)
    m.tonneau(12.4, -11, 0, 1.2, 3.1), m.banc(2.4, -11.2, 4.6), m.massif(14.4, -17.6, 6.6, 3, 20, ["Fleur", "AccentB"], 1.4)
    with m.a(BC[0], 9.2, 0, 180):
        outils_jardin(m, -6, -.4), m.buches(-1, -2.2, 6, 4)
    m.cheminee(BC[0] + 5.4, 4.4, 20, 37.5, 3.0, 3.0)
    # toit
    m.souche("maison_toit_b:toit")
    with m.a(*BC):
        m.pavillon(B_PROFIL, rang=2.0, larg=2.15, autre=.2, trous=dict(S=creve(*B_TROU, 7.3)) if abime else None, neufs=None if abime else dict(S=large(*B_TROU)))
        m.plafond(-9.4, 9.4, -9.4, 9.4, 19.0, 4.7)
        inc = Matrix.Rotation(math.radians(24 if abime else 0), 4, "Y")
        with m.a(0, 0, 39.6, 0, inc):
            m.tour("Trim", [(.5, -.5), (.62, 0), (.3, .4), (.2, 1.6), (.42, 1.9), (.16, 2.3), (.03, 4.2)], 8)
            m.anneau("Trim", (0, 0, 3.0), .62, .08, 12, 4, "Y")
    m.point("charron", -11.6, -1.6, 0), m.point("porte", 6.8, -11.6, .5), m.point("toit_trou", BC[0] - 3, -8.4, 22)
    m.souche("maison_toit_b:etat")

    def f(s, v):
        L = [0]
        for a, b in zip(B_PROFIL, B_PROFIL[1:]):
            L.append(L[-1] + math.dist(a, b))
        d = v * L[-1]
        k = next(i for i in range(3) if L[i + 1] >= d - 1e-9)
        q = (d - L[k]) / (L[k + 1] - L[k])
        r, z = lerp(B_PROFIL[k][0], B_PROFIL[k + 1][0], q), lerp(B_PROFIL[k][1], B_PROFIL[k + 1][1], q)
        return BC[0] + lerp(-r, r, s), -r, z
    if abime:
        chevrons_casses(m, lambda x, v: (x, f(.5, v)[1] + .3, f(.5, v)[2] - .1), (-1.0, .9, 2.8, 4.6), (.13, .25), (.5, .72))
        m.poutre("Wood", (-3.6, -7.6, 22.4), (-.6, -7.4, 21.8), .75, .85, fin=.5), m.poutre("Wood", (9.0, -7.6, 22.4), (6.0, -7.2, 22.8), .75, .85, fin=.5)
        m.rocher(2.0, -5.2, 19.2, 1.7)
        P = bache(m, f, .5, .84, .16, .6, nu=9, nv=7, leve=1.2)
        for k, q in ((0, (4, -11.6, 17)), (9, (14.8, -11, 16)), (-1, (12, -4.4, 26))):
            corde(m, P[k], q, .3)
        for q in (P[23], P[45]):      # pièces cousues
            with m.a(q[0], q[1] - .06, q[2] + .03, 0, Matrix.Rotation(-1.1, 4, "X")):
                m.bc("AccentB", 0, 0, 0, 1.5, 1.3, .1, 14)
        m.rocher(-2.6, -15.4, -.5, 2.3), m.rocher(-6.6, -18.8, -.5, 1.2)
        debris(m, [(-.6, -12.2), (-4.6, -11.8), (-1.6, -18.4), (3.0, -13.6)], n=7, r=2.0, larg=1.9)
        m.poutre("Wood", (-6.6, -13.4, .3), (-1.0, -12.0, 1.0), .6, .7, g=.05, fin=.6), m.poutre("Wood", (1.2, -16.8, .3), (4.0, -13.0, .4), .5, .6, g=.05, fin=.6)
        for i in range(4):            # barrière écrasée
            m.poutre("Wood", (-13 + i * 1.7, -21 + m.u(-.6, .6), .2), (-11.4 + i * 1.7, -20.6 + m.u(-.6, .6), .3), .4, .3, fin=.6)
        with m.a(-11.6, -14.2, 0, 24, Matrix.Rotation(1.35, 4, "X")):
            roue(m, 1.9)
        m.echelle((9.6, -13.4, 0), (9.0, -11.2, 16.8), 1.6, 14)
    else:
        m.palissade([(-14, -21), (3.4, -21)], 3)
        with m.a(-9.0, -14.6, 0, 12):       # la charrette finie
            for i in range(5):
                m.bc("WoodB", -2.0 + i, 0, 3.0, .95, 8.2, .3, g=.02)
            for s in (-1, 1):
                m.poutre("Rouge", (s * 2.5, -4.2, 3.2), (s * 2.5, 4.2, 3.2), .3, .5), m.poutre("Rouge", (s * 2.7, -4.2, 5.0), (s * 2.7, 4.2, 5.0), .22, .3)
                for i in range(7):
                    m.poutre("WoodB", (s * 2.5, -3.9 + i * 1.3, 3.2), (s * 2.7, -3.9 + i * 1.3, 5.0), .18)
                m.poutre("Wood", (s * 1.1, -4, 2.8), (s * 1.0, -8.4 if False else -7.0, 1.0), .28, .36)
                with m.a(s * 3.1, .4, 0, 90):
                    roue(m, 2.3, "Rouge")
            m.cyl("Wood", (-3.1, .4, 2.3), (3.1, .4, 2.3), .26, n=6), m.bloc(0, 0, 0, 5, 6.6, 8.6), m.poutre("Wood", (-1.8, 3.9, 0), (-1.8, 3.9, 2.8), .3), m.poutre("Wood", (1.8, 3.9, 0), (1.8, 3.9, 2.8), .3)
            m.sac(-.9, 1.6, 3.15), m.sac(.9, 2.0, 3.15, .9), m.tonneau(0, -1.6, 3.15, .9, 2.2)


# ================================================================================================= c. le pêcheur
PECHE = dict(Wall=(222, 214, 196), Accent=(58, 112, 118), AccentB=(196, 84, 52), Cloth=(226, 208, 170), Wood=(104, 82, 64), WoodB=(164, 134, 98), Roof=(120, 108, 92), RoofB=(96, 84, 72),
             RoofN=(186, 148, 104), Bleu=((70, 116, 138), "Wood"), Poisson=((168, 178, 182), "Divers"), _mousse=.22)
C_TROU = (.38, .55, .12, .22)
CX0, CX1 = -16.5, 16.5


def coque(s, v, devant=True, d=0.0):
    """Demi-coque retournée : s de gauche à droite vu du dehors, v du plat-bord (0) à la quille (1). d = retrait vers l'intérieur."""
    x = lerp(CX0, CX1, s) if devant else lerp(CX1, CX0, s)
    k = max(0.0, (x - 3) / (CX1 - 3))
    w = (9.9 - d) * (1 - k ** 2.3 * .96) * (1 - .12 * max(0, (-x - 6) / 10.5) ** 2)
    e = 1.9 * (x / 16) ** 2 + 2.6 * k ** 2
    a = v * math.pi / 2
    y = w * math.cos(a) ** .82
    return x, -y if devant else y, 10.2 + e * (1 - .35 * v) + (12.6 - d) * math.sin(a) ** .92


@etats("maison_toit_c", "Maison du pêcheur, toit en coque de barque retournée enfoncé par un éclat resté coincé : bordés arrachés, voile en guise de bâche, filets.",
       "Maison du pêcheur réparée : bordés neufs, voile remise à sécher sur son mât, l'éclat sert de bitte d'amarrage.",
       PECHE, metier="pêcheur de rivière", sol=(-14, 9, -7.6, 7.6))
def pecheur(m, abime):
    m.souche("maison_toit_c:murs")
    m.deforme = penche(30, 0, 30, .16, 71, portes=[(-1.2, -7.6)])
    A = (-14, 9, -7.6, 7.6)
    h = 11.4
    m.fondation(*A)
    po, fs = (10.5, 15.1, .5, 9.2), [(3.4, 7.4, 4, 8.2), (17.6, 21, 4, 8.2)]
    for c in "SENO":
        with cote(m, c, *A) as L:
            o = [po] + fs if c == "S" else [(5.6, 9.6, 4, 8.2)] if c != "E" else [(4.4, 7.4, 4, 8.2)]
            m.mur("Stone", 0, L, .5, 3.6, 1.2, [(q[0], q[1], q[2] if q is po else 9, q[3]) for q in o if q is po])
            m.mur("Wall", 0, L, 3.6, h + (2.6 if c in "SN" else 1.4), 1.0, o, portes=True) if c != "S" else m.mur("Wall", 0, L, 3.6, h + 2.0, 1.0, [(q[0], q[1], 3.4 if q is po else q[2], q[3]) for q in o])
            m.soubassement(0, L, 1.8, .4, sauf=[(po[0] - .8, po[1] + .8)] if c == "S" else [])
            m.pans(0, L, 3.4, h + .4, [(q[0], q[1], 0 if q is po else q[2], q[3]) for q in o], "echarpe" if c in "SN" else "croix", w=.65, pas=7, bas=False)
            for q in o:
                if q is po:
                    m.porte(*q, 1.1, "Accent", dedans=False)
                else:
                    m.fenetre(*q, volets="Accent", fleurs=c == "S")
    # tableau arrière : planches peintes en éventail, hublot, nom de barque
    with cote(m, "O", *A) as L:
        nb = 9
        for i in range(nb):
            a, b = lerp(-1, 1, i / nb), lerp(-1, 1, (i + 1) / nb)
            z = lambda t: 11.0 + 11.6 * math.sqrt(max(0, 1 - t * t)) ** .9
            xa, xb = L / 2 + a * 8.9, L / 2 + b * 8.9
            m.hexa("Bleu" if i % 4 == 1 else "WoodB", [(xa + .03, -1.4, 11), (xb - .03, -1.4, 11), (xb - .03, -.6, 11), (xa + .03, -.6, 11)],
                   [(xa + .03, -1.4, z(a) + .1), (xb - .03, -1.4, z(b) + .1), (xb - .03, -.6, z(b) + .1), (xa + .03, -.6, z(a) + .1)])
        m.bloc(L / 2, -1, 11, 18, 16, .8), m.bloc(L / 2, -1, 18, 22, 8.6, .8), m.bx("Wood", -.9, -1.6, 10.7, L + 1.8, 2.6, .5)
        m.anneau("Wood", (L / 2, -1.5, 16.6), 1.5, .28, 14, 5, "Y"), m.tour("Glass", [(1.35, -.06), (1.35, .06)], 14, L / 2, -1.5, 16.6, m=Matrix.Rotation(math.pi / 2, 4, "X"))
        m.bc("Wood", L / 2, -1.55, 16.6, .16, .16, 2.7), m.bc("Wood", L / 2, -1.55, 16.6, 2.7, .16, .16)
        m.bc("Accent", L / 2, -1.55, 13.2, 6.4, .2, 1.1), m.poutre("Wood", (L / 2 + 7.2, -1.6, 5), (L / 2 + 7.2, -1.6, 13), .4)
        for x in (-.6, L + .6):
            m.poutre("Wood", (x, .4, 6.8), (x, -1.2, 10.7), .45)
    m.cheminee(-10.4, 3.4, 16, 28.4, 2.8, 2.8, 1)
    # terrasse sous l'étrave
    m.bx("WoodB", 9, -7.4, -.3, 9.6, 14.8, .7)
    for i in range(1, 12):
        m.bx("Wood", 9, -7.4 + i * 1.23, .4, 9.6, .06, .03)
    m.bloc(13.8, 0, -1, .4, 9.6, 14.8)
    for x, y in ((10, -6.8), (18, -6.8), (18, 6.8), (10, 6.8), (14, -6.8), (14, 6.8)):
        m.cyl("Wood", (x, y, FOND), (x, y, .3), .45, .4, 7)
    m.poteau(15.8, 0, .4, 13.6, .9, socle=False), m.poutre("Wood", (15.8, 0, 9.4), (12.4, 0, 12.4), .5), m.poutre("Wood", (12.2, -4.4, 11.4), (12.2, 4.4, 11.4), .6, .8), m.poutre("Wood", (9, 0, 12.2), (17, 0, 14.0), .6, .8)
    m.table(12.6, 3.4, 4.6, 2.4, 0, z=.4), m.tabouret(10.8, 1.2, .4), m.tabouret(14.6, 1.2, .4)
    for i in range(4):
        poisson(m, 11.2 + i * .9, 3.4, 3.75, 80 + m.u(-9, 9), .8)
    with m.a(12.2, -3.4, 10.9):
        m.falot(1.3)
    # filets et poissons à sécher
    sechoir(m, (-18.7, -12.4), (-11.4, -17.8), 6.4)
    m.poteau(5.2, -12.6, 0, 5.6, .35, socle=False), m.poteau(11.6, -12.6, 0, 5.6, .35, socle=False), m.poutre("Wood", (4.6, -12.6, 5.5), (12.2, -12.6, 5.5), .24)
    for i in range(8):
        with m.a(5.7 + i * .78, -12.6, 5.35, 0, Matrix.Rotation(math.pi / 2, 4, "Y")):
            poisson(m, .85, 0, 0, 0, .75)
    # barque retournée et rames
    with m.a(-10.6, -20.0, 0, 6):
        barque(m)
    m.poutre("WoodB", (-14.6, -7.9, .1), (-13.9, -8.0, 9.4), .2), m.bc("Accent", -13.9, -8.05, 9.3, .7, .12, 2.0, 0), m.poutre("WoodB", (-13.6, -8.2, .1), (-13.4, -8.05, 9.0), .2), m.bc("Accent", -13.4, -8.1, 8.9, .7, .12, 2.0)
    m.dalles([(-1.4, -10.8, 1.3), (-.8, -13.2, 1.2), (-1.5, -15.6, 1.3), (-.9, -18, 1.2), (-1.4, -20.4, 1.2)])
    m.tonneau(6.6, -9.4, 0, 1.0, 2.7), m.panier(4.6, -9.6, 0, "Poisson", 1.1), m.panier(16.4, -5.6, .4, "Poisson", 1.0), m.caisse(8.4, -10.2, 0, plein="Poisson")
    m.massif(13.6, -17.8, 8, 3, 18, ["Fleur", "Cloth"], 1.4), m.touffe("Foliage", (-17.4, -9.6, .2), 1.3, 40, .5, .7), m.touffe("Foliage", (18.2, -10, .2), 1.1, 32, .5, .7)
    # toit : la coque
    m.souche("maison_toit_c:toit")
    t = creve(*C_TROU, 4.6) if abime else None
    kw = dict(nu=12, nv=8, rang=1.75, larg=5.4, ep=.3, autre=.3, epais=.32, sous="RoofB")
    m.couverture(lambda s, v: coque(s, v), trou=t, neuf=None if abime else large(*C_TROU), **kw), m.couverture(lambda s, v: coque(s, v, False), **kw)
    m._col_surface(lambda s, v: coque(s, v), 10, 6, .75, t), m._col_surface(lambda s, v: coque(s, v, False), 5, 5, .75)
    Q = [(x := lerp(CX0 - .4, CX1 + .3, i / 12), 0, coque((x - CX0) / (CX1 - CX0), 1)[2] + .55) for i in range(13)]
    for a, b in zip(Q, Q[1:]):
        m.poutre("RoofB", a, b, .7, 1.1, g=.03)
    m.poutre("RoofB", (CX1 + .1, 0, 11.6), (CX1 + .3, 0, Q[-1][2] + .5), .6, .9, haut=(1, 0, 0))
    # figure de proue : un héron doré
    with m.a(CX1 + .5, 0, 14.4, e=1.35):
        m.tube("Or", [(-.4, 0, 0), (.6, 0, .9), (.9, 0, 2.2), (.4, 0, 3.4), (.7, 0, 4.4), (1.2, 0, 4.7)], lambda q: .55 * (1 - .62 * q), 7)
        m.poutre("Cuivre", (1.1, 0, 4.7), (2.9, 0, 4.3), .22, fin=.2), m.bloc(.6, 0, 0, 4.8, 1.4, .8)
        for s in (-1, 1):
            m.toile("Or", [(-.2, s * .4, .4), (.7, s * .5, 1.6), (-1.6, s * 1.2, 2.6), (-2.4, s * .9, 1.0)], [(0, 1, 2, 3)], .2)
    m.point("pecheur", 12.6, 1.0, .4), m.point("porte", -1.2, -10, .5), m.point("toit_trou", -3.6, -6, 19), m.point("filets", -13, -12.4, 0)
    m.souche("maison_toit_c:etat")
    m.plafond(-13, 8, -6.6, 6.6, 12.2, 3.5)
    if abime:
        for i, s in enumerate((.29, .345, .40, .455)):      # membrures brisées
            for v0, v1 in ((.2, .42 + m.u(-.03, .05)), (.95, .72 + m.u(-.05, .03))):
                P = [Vector(coque(s, lerp(v0, v1, k / 3), True, .5)) for k in range(4)]
                for a, b in zip(P, P[1:]):
                    m.poutre("Wood", a, b, .5, .6, g=.02, fin=.96 if b is not P[-1] else .35)
        c = coque(C_TROU[0], C_TROU[1] - .05)
        m.rocher(c[0] + .4, c[1] + 2.4, c[2] - 2.6, 2.0)
        for i in range(6):            # bordés arrachés qui rebiquent
            s, v = C_TROU[0] - m.u(.10, .14), lerp(.40, .76, i / 5)
            a = Vector(coque(s, v))
            m.poutre("Roof", a + Vector((-1.2, -.3, .3)), a + Vector((m.u(.7, 1.9), -m.u(.5, 1.5), m.u(.3, 1.2))), 1.1, .22, fin=.7)
        P = bache(m, lambda s, v: coque(s, v), .44, .64, .16, .97, nu=9, nv=8, leve=1.35)
        corde(m, P[0], (-2.2, -8.6, 9.8), .3), corde(m, P[9], (6.4, -9.2, 9.8), .3), corde(m, P[-1], (5, 5, 21), .1)
        debris(m, [(-6.4, -11.6), (-3.8, -13.6)], n=3)
        for i in range(8):
            a, x, y = m.u(0, math.pi), m.u(-8.6, 1.6), m.u(-14.6, -10.4)
            m.poutre("Roof", (x - 1.6 * math.cos(a), y - 1.6 * math.sin(a), .15 + .12 * (i % 3)), (x + 1.6 * math.cos(a), y + 1.6 * math.sin(a), .2 + m.u(0, .5)), 1.1, .2, g=.04, fin=m.u(.6, 1))
        m.rocher(-6.2, -13.4, -.4, 1.4), m.rocher(2.6, -15.8, -.4, .9), m.echelle((4.2, -12.0, 0), (3.4, -9.6, 11.6), 1.5, 9)
    else:
        m.poteau(18.4, -13.0, 0, 15, .5), m.poutre("Wood", (18.4, -13, 14.2), (10.4, -13.6, 15.4), .24)      # la voile sèche sur son mât
        nu, nv = 6, 5
        P = [(lerp(18.2, lerp(10.8, 13.8, j / nv), i / nu), -13.0 - .8 * math.sin(math.pi * i / nu) - .1 * j - .6 * i / nu, lerp(lerp(14.0, 15.2, i / nu), 7.2 + .7 * (i / nu), j / nv)) for j in range(nv + 1) for i in range(nu + 1)]
        m.toile("Cloth", P, [(j * (nu + 1) + i, j * (nu + 1) + i + 1, (j + 1) * (nu + 1) + i + 1, (j + 1) * (nu + 1) + i) for j in range(nv) for i in range(nu)], .12)
        m.rocher(4.0, -17.6, -.5, 1.5), m.anneau("Paille", (4.0, -17.6, .7), 1.5, .14, 12, 5), m.anneau("Paille", (4.0, -17.6, .95), 1.42, .14, 12, 5)


def poisson(m, x, y, z, rz=0, e=1.0):
    with m.a(x, y, z, rz, e=e):
        P = [(-1, 0), (-.55, .28), (0, .36), (.55, .2), (.8, .05)]
        for a, b in zip(P, P[1:]):
            m.hexa("Poisson", [(a[0], -a[1] * .4 - .01, 0), (b[0], -b[1] * .4 - .01, 0), (b[0], b[1] * .4 + .01, 0), (a[0], a[1] * .4 + .01, 0)],
                   [(a[0], -a[1] * .15 - .01, a[1] + .02), (b[0], -b[1] * .15 - .01, b[1] + .02), (b[0], b[1] * .15 + .01, b[1] + .02), (a[0], a[1] * .15 + .01, a[1] + .02)])
        m.ajoute("Poisson", [(.75, -.04, .05), (1.25, -.04, .36), (1.1, -.04, .05), (1.25, -.04, -.26), (.75, .04, .05), (1.25, .04, .36), (1.1, .04, .05), (1.25, .04, -.26)],
                 [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)])


def sechoir(m, a, b, h):
    """Filet tendu entre deux perches : mailles de corde et flotteurs."""
    for p in (a, b):
        m.poteau(*p, 0, h + .5, .4, socle=False)
    f = lambda s, t: (lerp(a[0], b[0], s) + .25 * math.sin(t * 5 + s * 9), lerp(a[1], b[1], s), h - (1.1 * math.sin(math.pi * s)) - t * (h - 1.8 - 1.1 * math.sin(math.pi * s)))
    m.tube("Paille", [f(i / 8, 0) for i in range(9)], .09, 4)
    n, k = 9, 5
    for i in range(n):
        for j in range(k):
            p, q, r, s = f(i / n, j / k), f((i + 1) / n, (j + 1) / k), f((i + 1) / n, j / k), f(i / n, (j + 1) / k)
            m.poutre("Paille", p, q, .07), m.poutre("Paille", r, s, .07)
    for i in range(0, n + 1, 2):
        m.tour("AccentB", [(.02, -.22), (.24, 0), (.02, .22)], 7, *f(i / n, 0))


def barque(m, L=8.4, w=1.7, h=1.5):
    """Barque retournée sur deux tréteaux bas."""
    n, k = 8, 6
    def p(i, j, d=0):
        s = 2 * i / n - 1
        ww = (w - d) * (1 - abs(s) ** 2.6 * .93)
        a = math.pi * j / k
        return s * L / 2, -ww * math.cos(a), .7 + (h - d) * math.sin(a) ** .8 * (1 - .12 * s * s) + .35 * s * s
    pts = [p(i, j) for i in range(n + 1) for j in range(k + 1)]
    q = lambda i, j: i * (k + 1) + j
    F = [(q(i, j), q(i + 1, j), q(i + 1, j + 1), q(i, j + 1)) for i in range(n) for j in range(k)] + [(q(i, k), q(i + 1, k), q(i + 1, 0), q(i, 0)) for i in range(n)]
    F += [tuple(q(0, j) for j in range(k + 1)), tuple(q(n, j) for j in range(k + 1))[::-1]]
    m.ajoute("Bleu", pts, F)
    for i in range(n):
        for j in (0, k):
            m.poutre("WoodB", p(i, j), p(i + 1, j), .24, .3)
        a, b = p(i, k // 2), p(i + 1, k // 2)
        m.poutre("Wood", (a[0], a[1], a[2] + .1), (b[0], b[1], b[2] + .1), .26, .34)
    for x in (-2.4, 2.4):
        m.poutre("Wood", (x, -1.9, .45), (x, 1.9, .45), .4, .5), m.bc("Wood", x, -1.5, .1, .4, .4, .6), m.bc("Wood", x, 1.5, .1, .4, .4, .6)
    m.bloc(0, 0, 0, 2.1, L * .86, 2.9)


FOND = O.FOND
