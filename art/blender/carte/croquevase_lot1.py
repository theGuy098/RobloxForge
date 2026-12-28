"""Croquevase, lot 1 : les six maisons répétées (12 à 17 fois chacune), aux silhouettes franchement différentes.
Deux sont visitables (barque retournée, vannier) : leur mobilier est dans un GLB `_interieur` posé à la même origine.

sh tools/blender/file4.sh art/blender/carte/croquevase_lot1.py -- [--only a,b]
sh tools/blender/file4.sh art/blender/carte/croquevase_lot1.py -- --vues nom --angles face,dos,haut
sh tools/blender/file4.sh art/blender/carte/croquevase_lot1.py -- --planche
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import croquevase_outils as C  # noqa: E402
from croquevase_outils import D, H, S, TAU, Matrix, Vector, lerp  # noqa: E402

MODELES, modele = H.catalogue()


def maison(nom, notes, l, p, pieces=None, matieres=None, **kw):
    kw.setdefault("tri", 26000)
    coul = kw.pop("couleurs", {})
    return modele(nom, notes, C.teintes(dict(C.MAISON, **(pieces or {})), matieres, **coul), emprise=(l + .2, p + .2), lods=(1, 2), **kw)


def interieur(nom, notes):
    return modele(nom + "_interieur", notes, C.teintes(dict(C.MAISON, **C.INTERIEUR), _mousse=0, Wood=(100, 80, 60), WoodB=(146, 120, 88)),
                  groupe=nom, tri=16000, pieces=6, emprise=(36, 24))


# ================================================================================================= barque retournée
ZE, LA, LB, BM = 10.9, -17.2, 17.4, 10.25      # plat-bord, poupe, proue, demi-largeur


def _b(t):
    return BM * ((.64 + .36 * math.sin(math.pi * min(t, .5))) if t < .5 else max(.02, 1 - (2 * t - 1) ** 3.2) ** .55)


def _d(t):
    return 9.6 * (1 - .5 * abs(2 * t - 1) ** 3.5)


def _coque(t, v, o=0.0):
    """Point du bordé : t poupe -> proue, v = 0 (plat-bord avant), pi/2 (quille), pi (plat-bord arrière) ; o = décalage vers dehors."""
    b, d = _b(t), _d(t)
    c, s = math.cos(v), max(0, math.sin(v))
    k = c * abs(c) ** -.12 if abs(c) > 1e-6 else 0
    p = Vector((lerp(LA, LB, t), -b * k, ZE + d * s ** .8))
    n = Vector((0, -c * d, s * b + 1e-4)).normalized()
    return p + n * o


def _bordage(m):
    nt = 6 if m.lod > 1 else 9 if m.lod else 18
    nv = 2 if m.lod else 8
    T = [i / nt for i in range(nt + 1)]
    for cote in (0, 1):
        for i in range(nv):
            v0, v1 = i / nv * math.pi / 2 - (.025 if i else 0), (i + 1) / nv * math.pi / 2 + (.02 if i == nv - 1 else 0)
            if cote:
                v0, v1 = math.pi - v1, math.pi - v0
            bas, haut = (v0, v1) if not cote else (v1, v0)
            P, F = [], []
            for t in T:
                j = m.u(-.04, .04) if 0 < t < 1 else 0
                P += [_coque(t, bas, .42 + j), _coque(t, haut, .06), _coque(t, haut, -.36), _coque(t, bas, -.02)]
            for k in range(nt):
                a = 4 * k
                F += [(a + q, a + 4 + q, a + 4 + (q + 1) % 4, a + (q + 1) % 4) for q in range(4)]
            F += [(0, 1, 2, 3), tuple(4 * nt + q for q in (3, 2, 1, 0))]
            m.ajoute("Coque" if i % 3 != 1 else "CoqueB", [tuple(p) for p in P], F)
    # tableau de poupe
    V = [math.pi * i / 10 for i in range(11)]
    sec = [_coque(0, v, .2) for v in V]
    P = [(p.x + dx, p.y, p.z) for dx in (-.1, .55) for p in sec]
    n = len(sec)
    m.ajoute("CoqueB", P, [tuple(range(n)), tuple(range(n, 2 * n))[::-1]] + [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)])


@maison("croquevase_maison_barque", "Une grande barque retournée sert de toit : quille en faîtage, hublots dans la coque, poupe à tableau.", 36, 22,
        visitable=True, interieur="croquevase_maison_barque_interieur")
def barque(m):
    C.debut(m)
    W, Y0, Y1, t = 12.4, -7.4, 7.4, .9
    m.ponton(-W - .8, W + .8, -10.4, 9.4, 0, 8.5)
    porte = (-3, 3, 0, 9)
    fen = [(-10, -6.4, 3.6, 7.6), (6.4, 10, 3.6, 7.6)]
    m.faces(-W, W, Y0, Y1, lambda a, b, o: m.mur_planches(a, b, 0, ZE + .2, o, t), f=[porte, *fen],
            b=[(-7.5, -4, 3.6, 7.6), (4, 7.5, 3.6, 7.6)], d=[(-2, 2, 4, 7.6)], g=[(-2, 2, 4, 7.6)], t=t)
    with m.a(0, Y0):
        for o in fen:
            m.vitre(*o, t, dedans=True)
    with m.a(0, Y1, 0, 180):
        for o in ((-7.5, -4, 3.6, 7.6), (4, 7.5, 3.6, 7.6)):
            m.vitre(*o, t, volets=None, dedans=True)
    for x, rz in ((W, 90), (-W, -90)):
        with m.a(x, 0, 0, rz):
            m.vitre(-2, 2, 4, 7.6, t, dedans=True)
    with m.a(0, Y0):
        m.porte(*porte, t, gond=-1, lanterne=False)
        m.potence_lotus(4.6, 0, 8.6)
    m.angles(-W, W, Y0, Y1, -.2, ZE, 1.0)
    m.ceinture(-W, W, Y0, Y1, ZE - .1, .75)
    # la coque
    _bordage(m)
    quille = [_coque(i / 12, math.pi / 2, .65) for i in range(13)]
    for a, b in zip(quille, quille[1:]):
        m.poutre("Wood", tuple(a), tuple(b + (b - a) * .04), .85, 1.0, g=.03)
    m.poutre("Wood", tuple(quille[-1] - Vector((.2, 0, .4))), (LB + .15, 0, ZE - .6), .8, .9)
    m.poutre("Wood", tuple(quille[-1]), (LB + .2, 0, quille[-1].z + 1.6), .7, .8, fin=.6)
    m.poutre("Wood", tuple(quille[0] + Vector((.3, 0, 0))), (LA - .2, 0, ZE - 1.2), .7, .9)          # étambot et safran
    m.bx("CoqueB", LA - .6, -.2, ZE - 4.4, .5, .4, 4.0)
    for v in (0, math.pi):                                                                          # plat-bord
        P = [_coque(i / 14, v, .5) for i in range(15)]
        for a, b in zip(P, P[1:]):
            m.poutre("Wood", tuple(a), tuple(b + (b - a) * .05), .55, .7)
    if not m.lod:
        for t_ in (.2, .42, .65, .84):                                                               # membrures (vues de dedans)
            P = [_coque(t_, math.pi * i / 10, -.42) for i in range(11)]
            for a, b in zip(P, P[1:]):
                m.poutre("Wood", tuple(a), tuple(b), .5, .4)
        for t_ in (.27, .5, .73):                                                                    # hublots
            for v in (.5, math.pi - .5):
                p = _coque(t_, v, .28)
                n = (_coque(t_, v, 1.0) - _coque(t_, v, 0)).normalized()
                q = Vector((0, -1, 0)).rotation_difference(n).to_matrix().to_4x4()
                with m.a(p.x, p.y, p.z, 0, q):
                    m.anneau("Trim", (0, -.1, 0), 1.0, .2, 12, 4, "Y")
                    m.tour("Glass", [(.02, -.1), (.9, -.1), (.9, .15), (.02, .15)], 12, m=Matrix.Rotation(math.pi / 2, 4, "X"))
                    m.poutre("Trim", (-.95, -.27, 0), (.95, -.27, 0), .14), m.poutre("Trim", (0, -.27, -.95), (0, -.27, .95), .14)
    for x0, x1 in ((-13, -6), (-6, 2), (2, 9), (9, 14)):                                            # collisions de la coque
        ta, tb = (x0 - LA) / (LB - LA), (x1 - LA) / (LB - LA)
        for v0, v1 in ((0, .65), (.65, math.pi / 2)):
            m._pan_col(_coque(ta, v0), _coque(tb, v0), _coque(tb, v1), _coque(ta, v1), .8)
            m._pan_col(_coque(tb, math.pi - v0), _coque(ta, math.pi - v0), _coque(ta, math.pi - v1), _coque(tb, math.pi - v1), .8)
    m.fumee_pot(-7.5, 2.6, 17.0, 25.2, .65)
    # dehors
    m.tonneau(10.8, -9.3), m.tonneau(12.6, -8.9, 0, .85, 2.2)
    m.corde_tour(-11.4, -9.4, 0, 1.0)
    m.rames(-13.0, -8.3, 0, 0, 2, 8.6)
    if not m.lod:
        m.nasse(8.6, -9.6, .9, 3.2, .85, 15)
        m.bol_lampe(-4.3, -10.2, 0)
    m.lumiere(0, -2, 8, 20, .8)


@interieur("croquevase_maison_barque", "Pièce unique sous la coque : lit, table, poêle, coffre et agrès.")
def barque_int(m):
    z = 0
    m.point("pnj", 1.5, 1.0, 0), m.point("lit", -5.6, 2.5, 0), m.point("poele", -5.0, 4.0, 0)
    m.lit(-9.6, 3.0, z, 0, 7.4, 4.2)
    m.coffre(-10.6, -3.6, z, 90, (3.0, 1.7, 1.7))
    m.table(5.6, 1.4, 5.6, 2.8, 0, 3.1)
    m.tabouret(5.0, -1.4), m.tabouret(7.0, 4.2)
    m.bougie(4.4, 1.4, 3.1), m.bol(6.2, 1.0, 3.15), m.chope(7.2, 2.0, 3.1), m.miche(5.6, 1.9, 3.15, .45)
    # poêle de tôle et son tuyau qui monte à la coque
    m.tour("Charbon", [(.5, 0), (.62, .5), (1.2, .7), (1.3, 2.4), (.9, 2.9), (.45, 3.1)], 10, -7.5, 6.0, z)
    m.tour("Trim", [(.38, 0), (.38, 15.0)], 8, -7.5, 6.0, 3.0)
    m.bx("Glow", -8.0, 4.68, 1.0, 1.0, .12, .7)
    m.bloc(-7.5, 6.0, 0, 3.2, 2.5, 2.5)
    m.lumiere(-7.5, 4.0, 2.0, 16, 1.2, (255, 160, 80))
    m.etagere(1.0, 6.8, 5.0, 6.0, 1)
    m.tonneau(11.0, 5.4), m.sac(11.0, 2.8), m.seau(9.2, 5.8), m.panier(10.8, -5.4)
    if not m.lod:
        m.toile("AccentB", [(-7.4, -1.0, .1), (-1.2, -1.4, .1), (-1.0, 4.4, .1), (-7.2, 4.8, .1)], [(0, 1, 2, 3)], .08)
        m.nasse(3.0, 6.0, 1.0, 3.0, .8, 0)
        for x in (2.6, 4.2, 5.8, 7.4):
            m.anguille(x, -2.6, 11.2, m.u(2.0, 3.0))
        m.poutre("Wood", (1.6, -2.6, 11.35), (8.6, -2.6, 11.35), .3)
        for y in (-8.0, 7.8):
            m.poutre("Wood", (8.6, y, 11.0), (8.6, 0, 11.0), .3), m.poutre("Wood", (1.6, y, 11.0), (1.6, 0, 11.0), .3)
    m.poutre("Trim", (-.5, 0, 19.0), (-.5, 0, 10.6), .08)
    m.lotus(-.5, 0, 10.6, 24)


# ================================================================================================= vannier
PV = [(-12.7, 5.6), (-9.4, 10.6), (-4.8, 17.0), (0, 22.6)]     # toit de roseau, faîtage d'avant en arrière


def _tressage(m, a, b, z0, zmax, ouv=(), pas=.66, montant=1.7):
    """Osier : montants et brins qui passent devant puis derrière (repère du mur). zmax = hauteur ou fonction de x."""
    if m.lod:
        return
    zf = zmax if callable(zmax) else (lambda x: zmax)
    n = max(1, round((b - a) / montant))
    X = [lerp(a + .2, b - .2, i / n) for i in range(n + 1)]
    for x in X:
        seg = [(z0, zf(x) - .15)]
        for o in ouv:
            if o[0] - .2 < x < o[1] + .2:
                seg = [q for p, r in seg for q in ((p, min(r, o[2])), (max(p, o[3]), r)) if q[1] - q[0] > .3]
        for p, q in seg:
            m.poutre("Wood", (x, -.2, p), (x, -.2, q), .24)
    z, rang = z0 + pas / 2, 0
    Xm = [a] + [(p + q) / 2 for p, q in zip(X, X[1:])] + [b]
    while z < max(zf(x) for x in Xm) - .3:
        ligne = []
        for i, x in enumerate([a] + X + [b]):
            y = -.33 if (i + rang) % 2 else -.07
            troue = any(o[0] - .15 < x < o[1] + .15 and o[2] - .3 < z < o[3] + .3 for o in ouv) or z > zf(x) - .2
            if troue:
                if len(ligne) > 1:
                    _brin(m, ligne)
                ligne = []
            else:
                ligne.append((x, y, z + m.u(-.08, .08)))
        if len(ligne) > 1:
            _brin(m, ligne)
        z, rang = z + pas, rang + 1


def _brin(m, P):
    """Ruban d'osier épais, un seul volume."""
    V, F = [], []
    for x, y, z in P:
        V += [(x, y - .1, z - .27), (x, y + .1, z - .27), (x, y + .1, z + .27), (x, y - .1, z + .27)]
    for k in range(len(P) - 1):
        a = 4 * k
        F += [(a + q, a + 4 + q, a + 4 + (q + 1) % 4, a + (q + 1) % 4) for q in range(4)]
    F += [(0, 1, 2, 3), tuple(4 * (len(P) - 1) + q for q in (3, 2, 1, 0))]
    m.ajoute("Osier", V, F)


@maison("croquevase_maison_vannier", "Murs d'osier tressé sur vase séchée, grand toit de roseau qui descend bas, paniers et bottes.", 28, 24,
        matieres={"Roof": S.CHAUME}, visitable=True, interieur="croquevase_maison_vannier_interieur",
        couleurs=dict(Osier=(172, 138, 84), Vase=(112, 98, 78), Roseau=(140, 126, 80)))
def vannier(m):
    C.debut(m)
    W, Y0, Y1, t, HM = 9.4, -7.6, 9.0, .9, 10.2
    m.ponton(-11.6, 11.6, -11.3, 10.4, 0, 7.5)
    porte = (-3, 3, 0, 9)
    fen_b, fen_g = [(-2.2, 2.2, 3.8, 7.4)], [(-2.6, 1.4, 3.6, 7.0)]
    fen_f = [(-7.9, -5.0, 3.8, 7.2), (5.0, 7.9, 3.8, 7.2)]

    def mur(a, b, o):
        m.mur_c("Vase", a, b, 0, HM, t, o, "WallB")
    m.faces(-W, W, Y0, Y1, mur, f=[porte, *fen_f], b=fen_b, d=fen_g, g=fen_g, t=t)
    m.faces(-W, W, Y0, Y1, lambda a, b, o: _tressage(m, a, b, 2.2, HM - .2, o),
            f=[porte, *fen_f], b=fen_b, d=fen_g, g=fen_g, t=t)
    with m.a(0, Y0):
        for q in fen_f:
            m.vitre(*q, t, dedans=True, volets=None)
    with m.a(0, Y1, 0, 180):
        m.vitre(*fen_b[0], t, dedans=True, volets=None)
    for x, rz in ((W, 90), (-W, -90)):
        with m.a(x, 0, 0, rz):
            m.vitre(*fen_g[0], t, dedans=True, volets=None)
    with m.a(0, Y0):
        m.porte(*porte, t, gond=-1, lanterne=False)
        m.potence_lotus(4.0, 0, 9.6, 1.5)
    m.angles(-W, W, Y0, Y1, -.2, HM, 1.0)
    m.ceinture(-W, W, Y0, Y1, HM - .2, .6)
    # toit : pans vers ±X, faîtage d'avant en arrière
    with m.a(0, 0, 0, 90):
        m.toit_roseau(-10.6, 11.0, PV, ep=1.15, rang=2.3, pas=1.25)
    # pignons de vase et de roseau sous le toit
    for y, rz, k in ((Y0 + .0, 0, 1), (Y1, 180, -1)):
        with m.a(0, y, 0, rz):
            def zt(x):
                x = -abs(x)
                for (a, za), (b, zb) in zip(PV, PV[1:]):
                    if x <= b:
                        return lerp(za, zb, (x - a) / (b - a))
                return PV[-1][1]
            P = [(-W, HM), (W, HM), (W, zt(W)), (4.8, zt(4.8)), (0, zt(0)), (-4.8, zt(4.8)), (-W, zt(W))]
            m.bardage("Vase", P, .02, t)
            _tressage(m, -W + .3, W - .3, HM + .4, lambda x: zt(x) - .2, [(-1.9, 1.9, 13.0, 16.6)], .72, 1.9)
            m.fenetre(-1.6, 1.6, 13.3, 16.3, t, None, (2, 2), applique=True)
            for i in range(4):
                a, b = HM + i * 3.1, HM + (i + 1) * 3.1
                larg = max(1, lerp(W, 0, (a - HM) / (zt(0) - HM)))
                m.col((0, t / 2, (a + b) / 2), (2 * larg, t, b - a))
    for y in (-10.55, 10.95):                                          # rives croisées
        for s in (-1, 1):
            for (a, za), (b, zb) in zip(PV, PV[1:]):
                m.poutre("Wood", (s * -a, y, za + .9), (s * -b, y, zb + .9), .4, .6, g=.04)
            m.poutre("Wood", (s * 1.0, y, 22.4), (s * -1.5, y, 26.2), .35, .45, fin=.6)
    # habillage : paniers et bottes
    for x, y, z, e, c in ((-10.4, -9.0, 0, 1.5, "Paille"), (-10.3, -9.2, 1.45, 1.1, "Fleur"), (-8.4, -10.3, 0, 1.2, None), (10.6, -8.2, 0, 1.3, "FoliageB")):
        m.panier(x, y, z, c, e)
    m.bloc(-10.0, -9.4, 0, 2.6, 3.2, 2.6)
    m.bottes(7.2, -9.2, 0, 3, 5.6)
    with m.a(10.3, 2.0, 0, 90):
        m.bottes(0, 0, 0, 4, 4.6)
    if not m.lod:
        m.nasse(-10.6, 4.0, 2.2, 3.6, .9, 90)
        m.nasse(-10.7, 6.0, 1.0, 3.0, .8, 90)
        m.poutre("Wood", (-10.8, -6.6, 6.4), (-9.6, -6.6, 6.4), .25)
        m.panier(-10.6, -6.6, 4.6, None, .9)
    m.fumee_pot(5.2, 4.6, 15.0, 22.0, .6)
    m.lumiere(0, -2, 8, 20, .8)


@interieur("croquevase_maison_vannier", "Atelier et logis du vannier : établi d'osier, brins, paniers finis, lit et foyer bas.")
def vannier_int(m):
    m.point("pnj", 1.0, .5, 0), m.point("lit", -2.8, 3.6, 0), m.point("etabli", 2.4, -4.6, 0)
    m.lit(-6.0, 4.0, 0, 0, 7.4, 4.0)
    m.table(5.6, -2.4, 5.4, 2.8, 90, 2.9)
    m.tabouret(2.8, -2.4)
    for i in range(3):
        m.panier(5.4, -4.2 + i * 1.8, 2.9, ("Pain", None, "Fleur")[i], .85)
    m.bougie(6.4, -.2, 2.9)
    for x, y, z, e in ((7.0, 6.4, 0, 1.5), (7.0, 6.4, 1.4, 1.2), (5.0, 6.8, 0, 1.2), (-7.0, -5.6, 0, 1.4), (-5.2, -5.8, 0, 1.0)):
        m.panier(x, y, z, None, e)
    for i in range(14):                                                # brins qui trempent et brins posés
        x, y = -7.6 + m.u(-.5, .5), -2.0 + m.u(-.6, .6)
        m.poutre("Paille", (x, y, .2), (x + m.u(-1, 1), y + m.u(-1, 1), m.u(4, 6.4)), .14)
    m.tour("WoodB", [(1.0, 0), (1.25, 1.6), (1.1, 1.6), (.9, .4)], 12, -7.6, -2.0, 0)
    m.bloc(-7.6, -2.0, 0, 1.7, 2.3, 2.3)
    m.pierre("Charbon", (0, 6.6, .2), (3.6, 2.4, .5))
    m.feu(0, 6.6, .3, .8)
    m.tour("Trim", [(1.5, 0), (.5, 1.8), (.45, 14.0)], 8, 0, 6.6, 5.2)
    m.marmite(0, 6.6, 1.7, .6)
    m.bloc(0, 6.6, 0, 3.0, 3.0, 2.6)
    m.etagere(5.4, 8.0, 4.4, 3.6, 2, 1.6)
    if not m.lod:
        m.toile("AccentB", [(-3.0, -3.8, .1), (2.4, -4.0, .1), (2.6, 2.4, .1), (-2.8, 2.6, .1)], [(0, 1, 2, 3)], .08)
        m.poutre("Wood", (-9.0, -.6, 9.6), (9.0, -.6, 9.6), .35)
        m.poutre("Wood", (-9.0, 3.6, 9.8), (9.0, 3.6, 9.8), .35)
        for x in (-7.4, -5.8, 5.4, 7.0):
            m.pendus(x, -.6, 9.5, 1.4, "herbes", 1)
    m.poutre("Trim", (0, -.6, 9.5), (0, -.6, 9.0), .08)
    m.lotus(0, -.6, 9.0, 24)


# ================================================================================================= anguilles
@maison("croquevase_maison_anguilles", "Maison du fumeur d'anguilles : large cheminée de brique noire, long auvent aux perches chargées, toit dissymétrique.",
        30, 24, pieces={"Charbon": "Stone", "StoneB": "Stone"}, matieres={"Stone": ("Slate", "pierre_sombre")})
def anguilles(m):
    C.debut(m)
    X0, X1, Y0, Y1, t, HM = -13.0, 9.2, -4.6, 8.0, .9, 11.0
    m.ponton(-14.3, 14.3, -11.2, 10.4, 0, 9.0)
    porte = (-5, 1, 0, 9)
    fen = [(-11.2, -7.8, 3.6, 7.4), (3.2, 7.0, 3.6, 7.4)]
    m.faces(X0, X1, Y0, Y1, lambda a, b, o: m.mur_planches(a, b, 0, HM, o, t, "Wood"), f=[porte, *fen],
            b=[(-8, -4.4, 3.6, 7.4), (2, 5.6, 3.6, 7.4)], g=[(-.4, 3.4, 3.8, 7.4)], t=t)
    with m.a(0, Y0):
        for o in fen:
            m.vitre(*o, t, auvent=False)
        m.porte(*porte, t, dedans=False, lanterne=False, cle="Accent")
    with m.a(0, Y1, 0, 180):
        m.vitre(-5.6, -2, 3.6, 7.4, t), m.vitre(4.4, 8, 3.6, 7.4, t)
    with m.a(X0, 0, 0, -90):
        m.vitre(-3.4, .4, 3.8, 7.4, t)
    m.angles(X0, X1, Y0, Y1, -.2, HM, 1.0)
    m.ceinture(X0, X1, Y0, Y1, HM - .1, .7)
    # toit : court devant, qui descend loin derrière
    AV = [(-5.8, 10.9), (-2.4, 15.2), (1.8, 21.0)]
    AR = [(11.4, 7.6), (7.0, 13.0), (1.8, 21.0)]
    m.bardeaux(X0 - 1.6, X1 + 1.4, AV, rang=1.6, larg=1.5), m.bardeaux(X1 + 1.4, X0 - 1.6, AR, rang=1.7, larg=1.6)
    m.faitage((X0 - 1.7, 1.8, 21.75), (X1 + 1.5, 1.8, 21.75), 1.2, 1.3)
    m.pignon_profil("Wall", AV, HM, X0, -90, t, AR, (Y0, Y1))
    m.pignon_profil("Wall", AV, HM, X1, 90, t, AR, (Y0, Y1))
    for x in (X0 - 1.5, X1 + 1.3):
        for P in (AV, AR):
            for a, b in zip(P, P[1:]):
                m.poutre("Wood", (x, a[0], a[1] + .3), (x, b[0], b[1] + .3), .35, .8)
    with m.a(X0, 0, 0, -90):
        m.fenetre(-3.4, -.6, 12.6, 15.4, t, None, (2, 2), applique=True)
    # auvent des perches
    AU = [(-11.6, 9.6), (-5.2, 11.6)]
    m.bardeaux(X0 - .8, X1 + .4, AU, rang=1.6, larg=1.7, nv=2)
    for x in (X0 - .2, -7.4, 3.6, X1 - .2):
        m.poteau(x, -10.9, 0, 9.6, .6, socle=False)
        m.poutre("Wood", (x, -10.9, 7.6), (x, -9.2, 9.5), .3)
    m.poutre("Wood", (X0 - .9, -10.9, 9.5), (X1 + .5, -10.9, 9.5), .55)
    for y, z in ((-9.6, 9.2), (-7.4, 9.6)):
        for a, b in ((X0, -5.6), (2.2, X1)):
            m.poutre("Wood", (a, y, z), (b, y, z), .28)
            x = a + .5
            while x < b - .3:
                m.anguille(x, y, z - .1, m.u(2.0, 3.0))
                x += m.u(.75, 1.05) * (3 if m.lod else 1)
    with m.a(0, Y0):
        m.potence_lotus(2.2, 0, 9.0, 1.1)
    # la grande cheminée de brique noire
    cx, cy = 12.0, 1.0
    z = -.2
    i = 0
    while z < 27.6:
        w, d = (5.4, 6.6) if z < 11 else (4.6, 5.0) if z < 14 else (3.6, 4.0)
        h = 1.15 if not m.lod else 4.6
        if m.lod:
            m.bc("Brique", cx, cy, z + h / 2, w, d, h)
        else:
            m.bc("Brique", cx, cy, z + h / 2, w - .22, d - .22, h + .02)
            for s in (-1, 1):                                          # briques saillantes, à joints croisés
                for k in range(3):
                    a = -w / 2 + w * (k + (.5 if i % 2 else 0)) / 3
                    if a + w / 3 <= w / 2 + .01:
                        m.bc("Brique", cx + a + w / 6, cy + s * (d / 2 - .1), z + h / 2, w / 3 - .14, .3, h - .14, g=.03)
                        m.bc("Brique", cx + s * (w / 2 - .1), cy + a * d / w + d / 6, z + h / 2, .3, d / 3 - .14, h - .14, g=.03)
        z, i = z + h, i + 1
    m.biseau("StoneB", (cx, cy, z + .25), (4.4, 4.8, .6), .12)
    for s in (-1, 1):
        m.tour("Cuivre", [(.55, 0), (.45, .9), (.6, 1.0), (.4, 1.0)], 8, cx, cy + s * 1.1, z + .5)
    m.point("fumee", cx, cy, z + 2.5)
    m.bloc(cx, cy, 0, 11, 5.4, 6.6), m.bloc(cx, cy, 11, z + .6, 4.4, 4.8)
    m.bx("Charbon", cx - 1.3, cy - 3.42, .4, 2.6, .25, 2.4)            # gueule du fumoir
    m.bx("Glow", cx - .8, cy - 3.5, .6, 1.6, .1, .7)
    m.lumiere(cx, cy - 4.4, 1.6, 12, 1.0, (255, 150, 70))
    m.tonneau(-11.8, -8.6), m.tonneau(-10.2, -7.0, 0, .9, 2.4), m.caisse(7.4, -7.0, 0, (2.4, 1.8, 1.4))
    if not m.lod:
        m.buches(10.0, -6.4, 4.0, 3.2, 1.8)
        m.nasse(12.6, -9.0, .9, 3.4, .9, 30), m.nasse(11.0, -10.3, .8, 3.0, .75, -20)
    m.lumiere(-2, -8, 8, 18, .8)


# ================================================================================================= double
@maison("croquevase_maison_double", "Deux logis inégaux (planches à pignon sur rue, vase sous roseau) reliés par un porche où l'on amarre.",
        44, 24, matieres={"Roof": ("Wood", "bois")})
def double(m):
    C.debut(m)
    t = .9
    m.ponton(-21.4, 21.4, -11.3, -5.6, 0, 8.5)                           # quai de façade
    m.ponton(-21.4, -5.4, -5.6, 10, 0, 8.5), m.ponton(5.4, 21.4, -5.6, 10, 0, 8.5)
    m.ponton(-5.4, 5.4, 8.2, 10.4, 0, 8.0, .5)
    # logis de gauche : haut, planches, pignon sur rue
    X0, X1, Y0, Y1 = -20.2, -7.4, -6.0, 8.4
    porte = (-16.8, -10.8, 0, 9)
    m.faces(X0, X1, Y0, Y1, lambda a, b, o: m.mur_planches(a, b, 0, 12.4, o, t), f=[porte], d=[(-1, 3, 3.8, 7.6)], g=[(-1, 3, 3.8, 7.6)],
            b=[(-15.6, -12, 3.8, 7.6)], t=t)
    with m.a(0, Y0):
        m.porte(*porte, t, dedans=False, lanterne=False)
        m.potence_lotus(-9.0, 0, 8.6, 1.2)
    with m.a(X1, 0, 0, 90):
        m.vitre(-1, 3, 3.8, 7.6, t)
    with m.a(X0, 0, 0, -90):
        m.vitre(-3, 1, 3.8, 7.6, t)
    with m.a(0, Y1, 0, 180):
        m.vitre(12, 15.6, 3.8, 7.6, t)
    m.angles(X0, X1, Y0, Y1, -.2, 12.4, .9), m.ceinture(X0, X1, Y0, Y1, 10.2, .55)
    xm = (X0 + X1) / 2
    PA = [(-8.0, 11.0), (-4.6, 17.6), (0, 24.6)]
    with m.a(xm, 0, 0, 90):
        m.bardeaux(Y0 - 1.8, Y1 + 1.4, PA, rang=1.7, larg=1.5), m.bardeaux(Y1 + 1.4, Y0 - 1.8, [(-y, z) for y, z in PA], rang=1.7, larg=1.5)
        m.faitage((Y0 - 1.9, 0, 25.35), (Y1 + 1.5, 0, 25.35), 1.1, 1.5)
    for y, s in ((Y0, 1), (Y1, -1)):
        P = [(X0, 12.2), (X1, 12.2), (X1, 13.0), (xm, 24.6), (X0, 13.0)]
        m.bardage("WoodB", P, y if s > 0 else y - t, t)
        with m.a(0, y + (0 if s > 0 else .08)):
            x = X0 + 1.0
            while x < X1 - .5 and not m.lod:
                h = 24.6 - abs(x - xm) * 11.6 / 6.4 - .5
                if h > 12.8:
                    m.poutre("Wood", (x, -.14 * s, 12.3), (x, -.14 * s, h), .24)
                x += 1.5
        for i in range(4):
            a = 12.4 + 3 * i
            m.col((xm, y + s * t / 2, a + 1.5), (max(1.4, 2 * (24.6 - a) / 11.6 * 6.4), t, 3))
    with m.a(0, Y0):
        m.fenetre(xm - 1.7, xm + 1.7, 14.4, 17.6, t, "Accent", (2, 2), applique=True)
    for y in (Y0 - 1.6, Y1 + 1.2):
        for s in (-1, 1):
            for a, b in zip(PA, PA[1:]):
                m.poutre("Wood", (xm + s * -a[0], y, a[1] + .25), (xm + s * -b[0], y, b[1] + .25), .35, .8)
    # logis de droite : bas et large, vase et roseau, faîtage le long de la façade
    X0, X1, Y0, Y1 = 7.4, 19.8, -5.6, 8.0
    porte = (10.6, 16.6, 0, 9)
    m.faces(X0, X1, Y0, Y1, lambda a, b, o: m.mur_c("Vase", a, b, 0, 10.6, t, o), f=[porte], d=[(-.6, 3.0, 3.6, 7.0)], g=[(-.6, 3.0, 3.6, 7.0)],
            b=[(11.8, 15.4, 3.6, 7.0)], t=t)
    with m.a(0, Y0):
        m.porte(*porte, t, dedans=False, lanterne=False)
        m.pan_bois(X0, X1, .2, 10.6, [porte], 3.2)
    m.faces(X0, X1, Y0, Y1, lambda a, b, o: m.pan_bois(a, b, .2, 10.6, o, 4.4), d=[(-.6, 3.0, 3.6, 7.0)], g=[(-.6, 3.0, 3.6, 7.0)], b=[(11.8, 15.4, 3.6, 7.0)], t=t)
    for x, rz in ((X1, 90), (X0, -90)):
        with m.a(x, 0, 0, rz):
            m.vitre(*((-.6, 3.0) if rz > 0 else (-3.0, .6)), 3.6, 7.0, t, volets=None)
    with m.a(0, Y1, 0, 180):
        m.vitre(-15.4, -11.8, 3.6, 7.0, t, volets=None)
    PB = [(-7.6, 9.9), (-4.2, 14.2), (1.2, 18.8)]
    AR = [(10.0, 9.9), (6.6, 14.2), (1.2, 18.8)]
    m.toit_roseau(X0 - 1.2, X1 + 1.4, PB, AR, ep=1.05, cle="Roof")
    m.pignon_profil("Vase", PB, 10.5, X0, -90, t, AR, (Y0, Y1))
    m.pignon_profil("Vase", PB, 10.5, X1, 90, t, AR, (Y0, Y1))
    m.fumee_pot(16.8, 3.2, 15.5, 23.0, .6)
    # le porche : toit sur quatre poteaux, au-dessus du bassin d'amarrage
    PC = [(-6.6, 11.0), (1.0, 14.6)]
    PD = [(8.6, 11.0), (1.0, 14.6)]
    m.bardeaux(-8.4, 8.6, PC, rang=1.7, larg=1.8), m.bardeaux(8.6, -8.4, PD, rang=1.7, larg=1.8)
    m.faitage((-8.4, 1.0, 15.3), (8.6, 1.0, 15.3), 1.0, .5)
    for x in (-5.4, 5.4):
        for y in (-5.8, 8.2):
            m.poteau(x, y, -.2, 11.4, .65, socle=False)
        m.poutre("Wood", (x, -6.6, 11.0), (x, 8.8, 11.0), .5)
        m.poutre("Wood", (x, 1.0, 11.0), (x, 1.0, 14.4), .4)
    m.poutre("Wood", (-6.2, -5.8, 10.8), (6.2, -5.8, 10.8), .55)
    for s in (-1, 1):
        m.poutre("Wood", (s * 5.4, -5.8, 8.6), (s * 3.4, -5.8, 10.7), .3)
    m.lotus(0, -5.8, 10.5, 18)
    for x, y in ((-4.2, -4.8), (4.2, -4.8), (-4.2, 2.4), (4.2, 2.4)):   # bittes et amarres
        m.pieu(x + (.3 if x < 0 else -.3), y, 1.8, .34, False)
        m.corde_tour(x + (.3 if x < 0 else -.3), y, .9, .5, 3)
    m.rames(-6.4, 6.4, 0, 90, 3, 8.4)
    m.tonneau(-19.6, -8.0), m.panier(19.0, -7.6, 0, "FoliageB", 1.3), m.caisse(7.8, -7.6, 0, (2.2, 1.6, 1.4), 15)
    if not m.lod:
        m.nasse(19.4, -9.8, .9, 3.4, .9, 20), m.bol_lampe(-7.0, -10.8, 0)
        for x in (8.4, 9.6, 18.2):
            m.anguille(x, -6.4, 9.6, 2.4)
    m.lumiere(0, 2, 9, 20, .8)


# ================================================================================================= haute
@maison("croquevase_maison_haute", "Étroite, trois niveaux qui débordent l'un sur l'autre, échelle de crue peinte sur l'angle.", 22, 24)
def haute(m):
    C.debut(m)
    t = .9
    m.ponton(-10.3, 10.3, -11.3, 10.6, 0, 8.0)
    E = [(-6.6, -5.8, 7.8, 0, 11.6), (-7.8, -7.6, 8.8, 12.2, 22.2), (-9.0, -9.4, 9.8, 22.8, 31.6)]   # demi-largeur (-x), y0, y1, z0, z1
    porte = (-3, 3, 0, 9)
    for i, (x0, y0, y1, z0, z1) in enumerate(E):
        x1 = -x0
        if i == 0:
            of, ob, od, og = [porte], [(-1.8, 1.8, 3.8, 7.6)], [(.4, 3.8, 3.8, 7.6)], [(-2.6, .8, 3.8, 7.6)]
        else:
            h = z0 + 3.0
            of = [(-4.8, -1.4, h, h + 4.4), (1.4, 4.8, h, h + 4.4)]
            ob, od, og = [(-1.8, 1.8, h, h + 4.0)], [(-.4, 3.0, h, h + 4.0)], [(-3.6, -.2, h, h + 4.0)]
        if i == 1:
            m.faces(x0, x1, y0, y1, lambda a, b, o: m.mur_c("Wall", a, b, z0, z1, t, o, "Wall"), f=of, b=ob, d=od, g=og, t=t)
            m.faces(x0, x1, y0, y1, lambda a, b, o: m.pan_bois(a, b, z0, z1, o, 3.8), f=of, b=ob, d=od, g=og, t=t)
        else:
            m.faces(x0, x1, y0, y1, lambda a, b, o: m.mur_planches(a, b, z0, z1, o, t, "WoodB" if i == 0 else "Wood"), f=of, b=ob, d=od, g=og, t=t)
        with m.a(0, y0):
            for o in of:
                if o != porte:
                    m.vitre(*o, t, volets="Accent")
        with m.a(0, y1, 0, 180):
            m.vitre(*ob[0], t, volets=None)
        with m.a(x1, 0, 0, 90):
            m.vitre(*od[0], t, volets=None)
        with m.a(x0, 0, 0, -90):
            m.vitre(-og[0][1], -og[0][0], *og[0][2:], t, volets=None)
        m.angles(x0, x1, y0, y1, z0 - .2, z1, .85)
        if i:                                                          # plancher en encorbellement, solives et jambes de force
            m.bx("Wood", x0 - .1, y0 - .1, z0 - .65, x1 - x0 + .2, y1 - y0 + .2, .68)
            m.col((0, (y0 + y1) / 2, z0 - .3), (x1 - x0, y1 - y0, .7))
            px0, py0 = E[i - 1][0], E[i - 1][1]
            for x in (x0 + .7, -2.4, 2.4, x1 - .7):
                m.poutre("Wood", (x, py0 + .6, z0 - .9), (x, y0 - .35, z0 - .9), .6)
                m.poutre("Wood", (x if abs(x) < 3 else math.copysign(-px0 - .1, x), py0 - .05, z0 - 3.4), (x, y0 + .2, z0 - 1.1), .38)
            m.ceinture(x0, x1, y0, y1, z0 - .35, .65)
    with m.a(0, E[0][1]):
        m.porte(*porte, t, dedans=False, lanterne=False)
        m.potence_lotus(5.0, 0, 8.4, 1.5)
    # toit à pignon sur rue
    x0, y0, y1 = E[2][0], E[2][1], E[2][2]
    P = [(-10.45, 30.6), (-6.0, 35.6), (0, 43.6)]
    with m.a(0, 0, 0, 90):
        m.bardeaux(y0 - 1.9, y1 + 1.6, P, rang=1.6, larg=1.4), m.bardeaux(y1 + 1.6, y0 - 1.9, [(-y, z) for y, z in P], rang=1.6, larg=1.4)
        m.faitage((y0 - 2.0, 0, 44.35), (y1 + 1.7, 0, 44.35), .9, 1.3)
    for y, s in ((y0, 1), (y1, -1)):
        m.bardage("Wall", [(x0, 31.4), (-x0, 31.4), (-x0, 32.3), (0, 43.6), (x0, 32.3)], y if s > 0 else y - t, t)
        for i in range(4):
            a = 31.6 + 3 * i
            m.col((0, y + s * t / 2, a + 1.5), (max(1.4, 2 * (43.6 - a) / 11.3 * 9), t, 3))
        with m.a(0, y + (0 if s > 0 else .06)):
            Y = -.14 * s
            for a, b in (((x0, 32), (-x0, 32)), ((0, 32), (0, 43)), ((x0 + 1.6, 32.2), (0, 37.6)), ((-x0 - 1.6, 32.2), (0, 37.6))):
                m.poutre("Wood", (a[0], Y, a[1]), (b[0], Y, b[1]), .45, .25, haut=(0, 1, 0))
        for k in (-1, 1):
            for a, b in zip(P, P[1:]):
                m.poutre("Wood", (k * -a[0], y - s * 1.7, a[1] + .25), (k * -b[0], y - s * 1.7, b[1] + .25), .35, .8)
    with m.a(0, y0):
        m.fenetre(-1.5, 1.5, 33.4, 36.4, t, None, (2, 2), applique=True)
    m.poutre("Wood", (0, y0 - 1.9, 43.2), (0, y0 - 2.4, 45.6), .45, .55, fin=.5)
    m.fumee_pot(4.6, 3.6, 36.0, 45.0, .55)
    # échelle de crue : planche à l'angle avant gauche, traits et bandes, sans chiffres
    x = E[0][0] + .15
    m.bx("Blanc", x - .55, E[0][1] - .62, .3, 1.3, .2, 10.9)
    for i in range(13):
        z = .9 + i * .8
        long_ = i % 4 == 0
        m.bx("AccentB" if long_ else "Charbon", x - .5, E[0][1] - .72, z, 1.2 if long_ else .65, .14, .34 if long_ else .16)
    # dehors : tonneau, corde, seau, lanterne haute, linge
    m.tonneau(8.6, -7.6), m.corde_tour(-8.8, -8.4, 0, 1.0), m.seau(6.6, -8.0)
    m.poutre("Wood", (6.0, E[1][1] - .2, 21.0), (9.8, E[1][1] - 2.4, 21.6), .3)
    m.lotus(9.8, E[1][1] - 2.4, 21.6, 18, 1.0, 1.8)
    if not m.lod:
        m.poutre("Paille", (-7.6, -10.6, 14.6), (7.0, -10.6, 14.2), .1)
        for i, (xx, c) in enumerate(((-6.0, "Cloth"), (-3.0, "AccentB"), (2.8, "Cloth"), (5.4, "Cloth"))):
            z = 14.55 - (xx + 7.6) * .027
            m.toile(c, [(xx - 1.0, -10.6, z), (xx + 1.0, -10.6, z - .05), (xx + .9, -10.75, z - 2.2), (xx - .9, -10.55, z - 2.0)], [(0, 1, 2, 3)], .09)
        for s in (-1, 1):
            m.poutre("Wood", (s * 7.6, -7.0, 14.5), (s * 7.6 - (0 if s < 0 else .6), -10.8, 14.6 - (0 if s < 0 else .4)), .25)
    m.lumiere(0, -8, 8, 18, .8)


# ================================================================================================= sur pilotis
@maison("croquevase_maison_pilotis", "Sur six grands pieux : galerie devant et son escalier, trappe à barque dessous, nasses, lanternes et bols.", 28, 24)
def pilotis(m):
    C.debut(m)
    Z, t = 6.0, .9
    for x in (-11.2, 0, 11.2):
        for y in (-6.6, 8.4):
            m.pieu(x, y, Z - .4, 1.0)
    for a, b in ((-11.2, 0), (0, 11.2)):
        m.rond("Wood", (a, 8.4, -1), (b, 8.4, 4.8), .24, .22, 6, None), m.rond("Wood", (b, 8.4, -1), (a, 8.4, 4.8), .24, .22, 6, None)
    m.ponton(-13.0, 13.0, -8.0, 10.6, Z, pieux=False, trous=[(6.6, 10.6, -7.0, -3.4)])
    for x in (-12.0, 12.0):
        m.poutre("Wood", (x, -7.4, Z - 1.0), (x, 10.0, Z - 1.0), .7)
    W, Y0, Y1 = 10.0, -2.2, 9.2
    porte = (-3, 3, Z, Z + 9)
    fen = [(-8.4, -5.0, Z + 3.4, Z + 7.4), (5.0, 8.4, Z + 3.4, Z + 7.4)]
    m.faces(-W, W, Y0, Y1, lambda a, b, o: m.mur_planches(a, b, Z, Z + 11.4, o, t, "WoodB"), f=[porte, *fen],
            b=[(-6, -2.6, Z + 3.4, Z + 7.4), (2.6, 6, Z + 3.4, Z + 7.4)], d=[(2, 5.4, Z + 3.4, Z + 7.4)], g=[(2, 5.4, Z + 3.4, Z + 7.4)], t=t)
    with m.a(0, Y0):
        for o in fen:
            m.vitre(*o, t, auvent=False)
        m.porte(*porte, t, dedans=False, lanterne=False)
        m.potence_lotus(4.0, 0, Z + 8.6, 1.2)
    with m.a(0, Y1, 0, 180):
        m.vitre(-6, -2.6, Z + 3.4, Z + 7.4, t), m.vitre(2.6, 6, Z + 3.4, Z + 7.4, t)
    for x, rz, o in ((W, 90, (2, 5.4)), (-W, -90, (-5.4, -2))):
        with m.a(x, 0, 0, rz):
            m.vitre(*o, Z + 3.4, Z + 7.4, t)
    m.angles(-W, W, Y0, Y1, Z - .2, Z + 11.4, .9)
    m.ceinture(-W, W, Y0, Y1, Z + 11.2, .7)
    # toit à quatre pans, coiffé d'un lanterneau
    m.croupe(-W, W, Y0, Y1, Z + 11.4, Z + 21.6, 2.22, rang=1.7, larg=1.6)
    ym = (Y0 + Y1) / 2
    for x in (-3.4, 3.4):
        m.poutre("Wood", (x, ym, Z + 21.8), (x, ym, Z + 24.6), .4, fin=.7)
        m.tour("Trim", [(.5, 0), (.12, .9)], 6, x, ym, Z + 24.5)
    # auvent de galerie
    AU = [(-8.4, Z + 9.9), (-2.4, Z + 11.3)]
    m.bardeaux(-11.6, 11.6, AU, rang=1.7, larg=1.8, nv=2)
    for x in (-11.4, -5.6, 4.6, 11.4):
        m.poteau(x, -7.6, Z, Z + 9.9, .55, socle=False)
    m.poutre("Wood", (-11.8, -7.6, Z + 9.8), (11.8, -7.6, Z + 9.8), .5)
    # escalier le long de la façade, du sol à droite vers la galerie à gauche
    m.montee((5.0, -9.9, 0), (-6.4, -9.9, Z), 3.7, rampe=(1,))
    m.ponton(-10.4, -6.4, -11.4, -8.0, Z, pieux=False)
    m.pieu(-10.0, -10.9, Z - .4, .55), m.pieu(-6.8, -10.9, Z - .4, .55)
    m.rambarde((-10.3, -11.2, Z), (-6.5, -11.2, Z), 3.2), m.rambarde((-10.3, -8.1, Z), (-10.3, -11.2, Z), 3.2)
    for a, b in (((-6.4, -7.8), (6.4, -7.8)), ((10.8, -7.8), (12.8, -7.8)), ((12.8, -7.8), (12.8, 10.4)), ((-12.8, -7.8), (-12.8, 10.4)), ((-12.8, -7.8), (-10.3, -7.8))):
        m.rambarde((*a, Z), (*b, Z), 3.2)
    # trappe à barque : abattant pendu, échelle, potence à poulie
    m.bc("Wood", 8.6, -3.3, Z - 1.7, 3.8, .3, 3.4)
    for x in (7.4, 9.8):
        m.bc("Trim", x, -3.5, Z - 1.4, .25, .1, 2.6)
    m.echelle((10.0, -6.6, -3.0), (10.0, -5.0, Z + .2), 1.6, 9)
    m.poutre("Wood", (12.2, -6.0, Z), (12.2, -6.0, Z + 7.6), .5), m.poutre("Wood", (12.2, -6.0, Z + 7.4), (8.6, -5.2, Z + 7.6), .4)
    m.anneau("Trim", (8.6, -5.2, Z + 7.0), .45, .12, 10, 4, "Y")
    m.poutre("Paille", (8.6, -5.2, Z + 6.7), (8.6, -5.2, 1.0), .12), m.anneau("Trim", (8.6, -5.2, .6), .4, .1, 8, 4, "Y", math.pi, TAU)
    # habillage : nasses sous la galerie, lanternes et bols sur la lisse
    for x, z, rz in ((-9.0, 3.6, 0), (-4.0, 3.2, 20), (2.6, 3.8, -15)):
        m.nasse(x, -7.6, z, 3.8, 1.0, rz)
        m.poutre("Paille", (x, -7.6, z + .8), (x, -7.6, Z - .3), .1)
    if not m.lod:
        with m.a(-W - .9, 5.0, Z + 8.0, 90):
            m.poutre("Wood", (-3.6, -.2, .8), (3.6, -.2, .8), .25)
            for x in (-2.2, 2.2):
                m.nasse(x, -.5, -1.0, 3.0, .8, 0, 90)
        for x in (-3.6, -.8, 2.0, 4.8):
            m.bol_lampe(x, -7.8, Z + 3.45, .5)
        m.panier(-9.6, -5.4, Z, "FoliageB", 1.2), m.tonneau(11.4, 8.8, Z, .9, 2.4)
        m.corde_tour(9.8, -1.6 - 1.6, Z, .8)
    for x in (-8.6, 8.6):
        m.lotus(x, -8.2, Z + 9.6, 16, .9, .8)
    m.lumiere(0, -6, Z + 7, 18, .8)


VUES = [(n, a, o) for n, a, o in (
    ("croquevase_maison_barque", "face", False), ("croquevase_maison_barque", "cam:44;-30;26;0;0;9;40", False),
    ("croquevase_maison_barque_interieur", "cam:-1.5;-6.6;7.6;-4;5;5;17", False), ("croquevase_maison_barque_interieur", "cam:-9;-4;7;8;3;5.5;17", False),
    ("croquevase_maison_vannier", "face", False), ("croquevase_maison_vannier", "autre", False),
    ("croquevase_maison_vannier_interieur", "cam:-1;-6.4;7.4;2;6;3.6;16", False), ("croquevase_maison_vannier_interieur", "cam:6.5;6.5;8;-4;-4;2.6;16", False),
    ("croquevase_maison_anguilles", "face", False), ("croquevase_maison_anguilles", "dos", False),
    ("croquevase_maison_double", "face", False), ("croquevase_maison_double", "haut", False),
    ("croquevase_maison_haute", "face", False), ("croquevase_maison_haute", "autre", False),
    ("croquevase_maison_pilotis", "face", False), ("croquevase_maison_pilotis", "autre", False))]

if __name__ == "__main__":
    C.lancer(1, VUES)
