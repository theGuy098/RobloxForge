"""Archives Ensablées : murs, piliers-sabliers, plafonds, sols, sable, puits, escaliers."""
from archives_base import *  # noqa: F401,F403
from archives_base import D, Matrix, Vector, TAU, math, noise, piece

EP = 6.0     # épaisseur d'un parement
HB = 46.0    # hauteur du mur bas


def frise(k, x0=-40, x1=40, z=40.5, m="Cuivre", dessous="Faience"):
    """Bandeau de faïence et corniche entre mur bas et mur haut ; vaguelettes de cuivre."""
    quad(k, dessous, (x0, -EP - .5, z - 3.2), (x1, -EP - .5, z - 3.2), (x1, -EP - .5, z + .6), (x0, -EP - .5, z + .6))
    moulure_x(k, "GresLisse", x0, x1, -EP, z + .6, 4.9, 2.6)
    n = 16
    L = (x1 - x0) / 4
    for q in range(4):
        pts = [(x0 + L * (q + i / n), -EP - .75, z - 1.3 + 1.05 * math.sin(TAU * i / n)) for i in range(n + 1)]
        D.tube(k, m, pts, .28, 5)


# --- murs bas : 80 x 46 ---------------------------------------------------
@piece("murs")
def mur_rouleaux(k, v=0):
    """Ruche de casiers hexagonaux pleins de rouleaux."""
    r = k.rng
    paroi(k, "Gres", -40, 40, 0, 41, -EP)
    plinthe(k, "GresLisse", -40, 40, -EP, 5, 1.6)
    R, w = 5.7, 5.7 * math.sqrt(3)
    for j in range(4):
        for i in range(7 if j % 2 == 0 else 6):
            cx = (i - (3 if j % 2 == 0 else 2.5)) * w
            cz = 11.2 + j * R * 1.5
            hexa = [(math.sin(TAU * a / 6), math.cos(TAU * a / 6)) for a in range(6)]
            yb = -EP - 3.4
            for a in range(6):
                (xa, za), (xb, zb) = hexa[a], hexa[(a + 1) % 6]
                e, i_ = R, R * .86
                quad(k, "GresLisse", (cx + xa * e, yb, cz + za * e), (cx + xa * i_, yb - .4, cz + za * i_), (cx + xb * i_, yb - .4, cz + zb * i_), (cx + xb * e, yb, cz + zb * e))
                quad(k, "GresLisse", (cx + xa * i_, yb - .4, cz + za * i_), (cx + xa * i_, -EP - .1, cz + za * i_), (cx + xb * i_, -EP - .1, cz + zb * i_), (cx + xb * i_, yb - .4, cz + zb * i_))
                quad(k, "GresLisse", (cx + xa * e, -EP, cz + za * e), (cx + xa * e, yb, cz + za * e), (cx + xb * e, yb, cz + zb * e), (cx + xb * e, -EP, cz + zb * e))
            face(k, "Noir", [(cx + x * R * .86, -EP - .12, cz + z * R * .86) for x, z in hexa], (0, -1, 0))
            g = r.random()
            if g < .10:
                continue
            if g < .17:
                for q in range(3):
                    tablette(k, (cx - 2.4 + 2.3 * q, -EP - 2, cz - .6), (1.1, 3, 6 + r.uniform(-1, .8)), "Papier", 0, r.uniform(-8, 8))
                continue
            lit = [(-1.75, -2.9), (1.75, -2.9), (-3.0, -.2), (0, .1), (3.0, -.2), (-1.6, 3.0), (1.6, 2.9)][:r.choice((3, 5, 6, 7, 7))]
            for x, z in lit:
                rr = r.uniform(1.3, 1.62)
                av = r.uniform(.3, 1.9)
                D.tube(k, "Papier", [(cx + x, -EP - .1, cz + z), (cx + x, yb - av + .2, cz + z), (cx + x, yb - av, cz + z)], lambda t, rr=rr: rr if t < .9 else rr * .9, 8)
                D.tube(k, "Cuivre", [(cx + x, yb - av, cz + z), (cx + x, yb - av - .5, cz + z)], .5, 5)
    frise(k)


@piece("murs")
def mur_tablettes(k, v=0):
    """Trois baies d'étagères inclinées, tablettes d'argile posées une à une."""
    r = k.rng
    plinthe(k, "GresLisse", -40, 40, -EP, 5, 1.6)
    paroi(k, "GresSombre", -40, 40, 0, 41, -EP)
    for x in (-39, -13, 13, 39):
        bloc(k, "Gres", x - 1.4, x + 1.4, -EP - 5, -EP, 4.5, 39, .25)
        bb(k, "GresLisse", (x, -EP - 2.8, 38), (4, 6.4, 1.6), .3)
    for b in (-26, 0, 26):
        for j in range(5):
            z = 5.4 + j * 6.7
            bb(k, "Gres", (b, -EP - 2.6, z), (23.4, 5.2, .8), .15)
            x = b - 11.2
            while x < b + 10.4:
                w = r.uniform(1.5, 3.2)
                if r.random() < .13:
                    x += w
                    continue
                h = r.uniform(3.6, 5.5)
                couche = r.random() < .10 and x < b + 6
                if couche:
                    for q in range(r.randint(2, 4)):
                        tablette(k, (x + 2.3, -EP - 3 + r.uniform(-.3, .3), z + .9 + q * .95), (4.4, 3.4, .8), "Argile" if q % 2 else "Papier", r.uniform(-8, 8), b=.1)
                    x += 5
                    continue
                incl = r.uniform(-3, 3) if r.random() < .8 else r.uniform(8, 15)
                tablette(k, (x + w / 2, -EP - 3.0, z + .4 + h / 2), (w * .92, .9, h), "Argile" if r.random() < .72 else "Papier", 0, incl, 9, .1)
                x += w
    frise(k)


@piece("murs")
def mur_faience(k, v=0):
    """Grand arc aveugle en chaînette, panneau de faïence, disque solaire et applique."""
    c1, c2 = arc_pts(46, 35, 8, 18), arc_pts(38, 30, 7, 18)
    plinthe(k, "GresLisse", -40, -23, -EP, 5, 1.6)
    plinthe(k, "GresLisse", 23, 40, -EP, 5, 1.6)
    paroi(k, "Gres", -40, 40, 0, 41, -EP, [(0, c1)])
    tableau_arc(k, "GresLisse", 0, c1, 0, -EP, -EP + 1.8)
    paroi(k, "Gres", -23, 23, 0, 35.2, -EP + 1.8, [(0, c2)])
    tableau_arc(k, "GresLisse", 0, c2, 0, -EP + 1.8, -EP + 3.6)
    fond_arc(k, "Faience", 0, c2, 0, -EP + 3.6)
    bandeau_arc(k, "GresLisse", 0, c1, 0, -EP, 2.2, 1.2)
    bandeau_arc(k, "Cuivre", 0, c2, 0, -EP + 1.8, .7, .5, None, .15)
    if v == 0:   # soleil de cuivre
        m = TR(0, -EP + 3.2, 20, 0, 90)
        tour(k, "Cuivre", [(0.01, 1.4), (1.6, 1.2), (3.2, .5), (3.4, 0)], 20, m)
        for a in range(16):
            q = TAU * a / 16
            l = 8.6 if a % 2 else 6.2
            face(k, "Cuivre", [(math.cos(q + s) * d, -EP + 3.2 - h, 20 + math.sin(q + s) * d) for d, s, h in ((3.6, -.13, .1), (l, 0, .1), (3.6, 0, .9))], (0, -1, 0))
            face(k, "Cuivre", [(math.cos(q + s) * d, -EP + 3.2 - h, 20 + math.sin(q + s) * d) for d, s, h in ((3.6, .13, .1), (l, 0, .1), (3.6, 0, .9))], (0, -1, 0))
        tore(k, "Cuivre", 9.6, .35, 0, 32, 5, m)
    elif v == 1:  # croissants d'heures
        for j in range(5):
            tore(k, "Cuivre", 4 + 2.6 * j, .32, 0, 20, 5, TR(0, -EP + 3.3, 6, 0, 90), 0.25, math.pi - .25)
        bille(k, "Ambre", (0, -EP + 2.4, 7), 1.5)
    bb(k, "GresLisse", (0, -EP - 1.4, 2.6), (34, 6.4, 1.2), .3)          # banc
    for x in (-14, 0, 14):
        bb(k, "GresLisse", (x, -EP - 1, 1), (3, 5, 2), .25)
    k.col((0, -EP - 1.4, 1.6), (34, 6.4, 3.2))
    for x in (-31, 31):
        applique(k, x, -EP, 22)
    frise(k)


def applique(k, x, y, z, vive=True):
    """Lampe murale : bras de cuivre, coupe, sablier de verre lumineux."""
    chemin(k, "Cuivre", [(x, y, z - 4), (x, y - 1.6, z - 4.6), (x, y - 3, z - 3.4), (x, y - 3, z - 1.6)], .3, 6)
    m = TR(x, y - 3, z)
    tour(k, "Cuivre", [(.2, -1.9), (1.7, -1.5), (1.9, -1.2), (.5, -1)], 10, m)
    tour(k, "Ambre", [(1.4, -1.1), (1.5, -.3), (.42, 1.2), (.42, 1.4), (1.5, 2.9), (1.4, 3.7)], 10, m)
    tour(k, "Cuivre", [(.5, 3.6), (1.9, 3.8), (1.6, 4.3), (.2, 5.2)], 10, m)
    if vive:
        lampe(k, x, y - 5, z + 1, 40, 1.0)


@piece("murs")
def mur_noms(k, v=0):
    """Trois stèles hautes couvertes de noms, cadres de cuivre."""
    paroi(k, "Gres", -40, 40, 0, 41, -EP)
    plinthe(k, "GresLisse", -40, 40, -EP, 5, 1.6)
    for b in (-25.5, 0, 25.5):
        h = 32 if b else 34.5
        c = arc_pts(20, h - 5, 20, 12)
        for (xa, za), (xb, zb) in zip(c, c[1:]):
            quad(k, "GresLisse", (b + xa, -EP - 1.5, 5 + za), (b + xa, -EP, 5 + za), (b + xb, -EP, 5 + zb), (b + xb, -EP - 1.5, 5 + zb))
        fond_arc(k, "EcritBleu" if (b == 0) == (v == 0) else "Ecrit", b, c, 5, -EP - 1.5)
        bandeau_arc(k, "Cuivre", b, c, 5, -EP - 1.2, .8, .8, None, .2)
        bb(k, "GresLisse", (b, -EP - 1.8, 5.2), (23, 3.8, 1.8), .3)
        if v:
            for q in range(4):
                x = b + k.rng.uniform(-8, 8)
                tour(k, "Cuivre", [(.7, 0), (.9, .3), (.6, .8)], 8, TR(x, -EP - 2.4, 6.1))
                flamme(k, x, -EP - 2.4, 6.8, 1.0, .25)
    frise(k)


@piece("murs")
def mur_dunes(k, v=0):
    """Bas-relief : couches de dunes, soleil de cuivre, caravane."""
    r = k.rng
    plinthe(k, "GresLisse", -40, 40, -EP, 5, 1.6)
    couches = 8
    ph = [r.uniform(0, 6) for _ in range(couches)]

    def crete(j, x):
        return 8 + j * 3.7 + 2.3 * math.sin(x * .075 + ph[j]) + 1.1 * math.sin(x * .19 + ph[j] * 2)
    for j in range(couches):
        y = -EP - 3.6 + j * .42
        n = 32
        for i in range(n):
            xa, xb = -40 + 80 * i / n, -40 + 80 * (i + 1) / n
            ba = 3 if j == 0 else crete(j - 1, xa) - .2
            bb_ = 3 if j == 0 else crete(j - 1, xb) - .2
            za, zb = max(crete(j, xa), ba + .1), max(crete(j, xb), bb_ + .1)
            quad(k, "Strates", (xa, y, ba), (xb, y, bb_), (xb, y - .25, zb), (xa, y - .25, za))
            quad(k, "GresLisse", (xa, y - .25, za), (xb, y - .25, zb), (xb, y + .42, zb), (xa, y + .42, za))
    paroi(k, "Gres", -40, 40, 30, 41, -EP)
    sx = -18 if v == 0 else 20
    m = TR(sx, -EP - .1, 32, 0, 90)
    tour(k, "Cuivre", [(5.4, 0), (5.2, .7), (4.4, .9), (4.2, .5), (0.01, .8)], 28, m)
    for a in range(24):
        q = TAU * a / 24
        D.tube(k, "Cuivre", [(sx + 6.4 * math.cos(q), -EP - .25, 32 + 6.4 * math.sin(q)), (sx + (8.4 if a % 2 else 7.4) * math.cos(q), -EP - .2, 32 + (8.4 if a % 2 else 7.4) * math.sin(q))], .18, 4)
    for q in range(6):     # caravane en silhouette
        x = (-8 + q * 8.2) if v == 0 else (-34 + q * 8.2)
        z = crete(4, x) + .4
        y = -EP - 2.3
        prof = [(-2.6, 0), (-2.3, 2.6), (-2.4, 3.6), (-1.5, 4.4), (-.4, 5.6), (.7, 4.5), (1.5, 4.0), (2.1, 4.6), (2.7, 6.0), (3.7, 6.2), (3.8, 5.5), (3.0, 5.2), (2.5, 3.6), (2.0, 2.6), (1.9, 0), (1.3, 0), (1.2, 2.2), (-1.4, 2.2), (-1.9, 0)]
        ctr = [(x + a, z + b) for a, b in prof]
        centre = (x + .1, z + 3.1)
        for (xa, za), (xb, zb) in zip(ctr, ctr[1:] + ctr[:1]):
            quad(k, "GresLisse", (xa, y, za), (xa, y + 1.6, za), (xb, y + 1.6, zb), (xb, y, zb))
        corps = [(-2.6, 0), (-2.3, 2.6), (-1.4, 2.2), (-1.9, 0)], [(-2.3, 2.6), (-2.4, 3.6), (-1.5, 4.4), (-.4, 5.6), (.7, 4.5), (1.5, 4.0), (2.0, 2.6), (1.2, 2.2), (-1.4, 2.2)], [(1.2, 2.2), (2.0, 2.6), (1.9, 0), (1.3, 0)], [(1.5, 4.0), (2.1, 4.6), (2.7, 6.0), (3.7, 6.2), (3.8, 5.5), (3.0, 5.2), (2.5, 3.6), (2.0, 2.6)]
        for c in corps:
            face(k, "GresLisse", [(x + a, y, z + b) for a, b in c], (0, -1, 0))
    frise(k)


@piece("murs")
def mur_niche(k, v=0):
    """Niche profonde de 5 studs, coquille de faïence, socle : reçoit une statue."""
    c = arc_pts(24, 34, 12, 16)
    paroi(k, "Gres", -40, 40, 0, 41, -EP, [(0, c)])
    plinthe(k, "GresLisse", -40, -13.5, -EP, 5, 1.6)
    plinthe(k, "GresLisse", 13.5, 40, -EP, 5, 1.6)
    tableau_arc(k, "GresLisse", 0, c, 0, -EP, -.6)
    fond_arc(k, "Faience", 0, c, 0, -.6)
    bandeau_arc(k, "GresLisse", 0, c, 0, -EP, 2.6, 1.3)
    bandeau_arc(k, "Cuivre", 0, arc_pts(30.5, 38.0, 12, 16), 0, -EP, .6, .7, None, .15)
    bb(k, "GresLisse", (0, -EP - 1.0, 1.5), (22, 11, 3), .4)
    bb(k, "Gres", (0, -EP - 1.0, 3.6), (18, 9, 1.4), .3)
    k.col((0, -EP - 1, 2), (22, 11, 4.3))
    for x in (-29, 29):
        c2 = arc_pts(9, 24, 12, 10)
        for (xa, za), (xb, zb) in zip(c2, c2[1:]):
            quad(k, "GresLisse", (x + xa, -EP - 1, 8 + za), (x + xa, -EP, 8 + za), (x + xb, -EP, 8 + zb), (x + xb, -EP - 1, 8 + zb))
        fond_arc(k, "Ecrit", x, c2, 8, -EP - 1)
        bandeau_arc(k, "Cuivre", x, c2, 8, -EP - .8, .5, .5, None, .12)
    frise(k)


def moucharabieh(k, m, x0, x1, z0, z1, y, pas=5.0, r=.32, dans=None):
    """Claustra en étoiles : croix, losanges et anneaux de cuivre."""
    nx, nz = max(1, round((x1 - x0) / pas)), max(1, round((z1 - z0) / pas))
    px, pz = (x1 - x0) / nx, (z1 - z0) / nz
    for i in range(nx):
        for j in range(nz):
            cx, cz = x0 + px * (i + .5), z0 + pz * (j + .5)
            if dans and not dans(cx, cz):
                continue
            s = [(cx + px * .5 * a, y, cz + pz * .5 * b) for a, b in ((-1, 0), (0, -1), (1, 0), (0, 1))]
            for a in range(4):
                D.tube(k, m, [s[a], s[(a + 1) % 4]], r, 4, bouts=False)
            q = [(cx + px * .5 * a, y, cz + pz * .5 * b) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            D.tube(k, m, [q[0], q[2]], r * .7, 4, bouts=False)
            D.tube(k, m, [q[1], q[3]], r * .7, 4, bouts=False)


@piece("murs")
def mur_claustra(k, v=0):
    """Grande baie de cuivre ajouré devant une lumière d'ambre."""
    c = arc_pts(40, 34, 8, 18)
    paroi(k, "Gres", -40, 40, 0, 41, -EP, [(0, c)])
    plinthe(k, "GresLisse", -40, -22, -EP, 5, 1.6)
    plinthe(k, "GresLisse", 22, 40, -EP, 5, 1.6)
    tableau_arc(k, "GresLisse", 0, c, 0, -EP, -1)
    fond_arc(k, "VerreSable", 0, c, 0, -1.4)
    fond_arc(k, "Jour", 0, c, 0, -.8)
    bandeau_arc(k, "GresLisse", 0, c, 0, -EP, 2.4, 1.3)

    def dans(x, z):
        return z < 8 or z < 8 + chainette(min(1, abs(x) / 20 + .10), 40, 26)[1]
    moucharabieh(k, "Cuivre", -20, 20, 5, 35, -4.2, 5.0, .3, dans)
    bb(k, "GresLisse", (0, -4, 2.5), (40, 5.4, 5), .4)
    lampe(k, 0, -14, 18, 55, 1.5, (255, 214, 150))
    frise(k)


@piece("murs")
def mur_brut(k, v=0):
    """Mur éventré : briques à nu, brèche, sable qui coule."""
    r = k.rng
    paroi(k, "GresSombre", -40, 40, 0, 41, -EP + 1)
    contour = [(-40, 0)] + [(-40 + 80 * i / 14, max(6, 22 + 13 * math.sin(i * 1.1 + v * 2) + r.uniform(-4, 4))) for i in range(15)] + [(40, 0)]
    for (xa, za), (xb, zb) in zip(contour[1:], contour[2:]):       # enduit restant en haut
        if abs(xb - xa) > .1:
            quad(k, "GresLisse", (xa, -EP - .2, za), (xb, -EP - .2, zb), (xb, -EP - .2, 41), (xa, -EP - .2, 41))
            quad(k, "GresLisse", (xa, -EP + 1, za), (xb, -EP + 1, zb), (xb, -EP - .2, zb), (xa, -EP - .2, za))
    for _ in range(34):       # briques saillantes
        x, z = r.uniform(-38, 38), r.uniform(1, 30)
        l = r.uniform(3, 5)
        bb(k, "GresSombre", (x, -EP + .6 - r.uniform(0, 1), z), (l, 2, 1.5), .12, r.uniform(-4, 4))
    for _ in range(9):
        bb(k, "Gres", (r.uniform(-36, 36), -EP - r.uniform(2, 9), r.uniform(.4, 1)), (r.uniform(2, 5), r.uniform(1.6, 3), 1.6), .2, r.uniform(0, 90))
    frise(k)


@piece("murs")
def mur_citerne(k, v=0):
    """Gros blocs, contreforts, règle de cuivre et traits d'eau datés."""
    paroi(k, "Roche", -40, 40, 0, 46, -EP)
    D.moulure(k, "GresSombre", [(0, 0), (4.5, 0), (4, 6), (1.2, 9), (0, 9.5)], [(-40, -EP, 0), (40, -EP, 0)])
    for x in (-24, 24):
        D.moulure(k, "GresSombre", [(-5, 0), (-4, 3.4), (4, 3.4), (5, 0)], [(x, -EP, 0), (x, -EP, 46)], haut=(1, 0, 0)) if False else bloc(k, "GresSombre", x - 4, x + 4, -EP - 3.4, -EP, 0, 44, .5)
        bb(k, "GresSombre", (x, -EP - 2, 45), (10.5, 5.5, 2), .4)
    for j, z in enumerate((13, 18, 22, 27, 31, 36)):
        quad(k, "Boue", (-40, -EP - .07 - j * .002, z), (40, -EP - .07, z), (40, -EP - .07, z + .5 + .35 * (j % 3)), (-40, -EP - .07, z + .5 + .35 * (j % 3)))
        bb(k, "Cuivre", (0, -EP - .4, z + .4), (7 - j * .5, .5, 1.7), .1)
        for q in range(3 + j % 3):
            bb(k, "Cuivre", (-14 + q * 1.3 + 0, -EP - .25, z + 1.8), (.3, .3, 1.4), .05)
    if v:
        tour(k, "GresSombre", [(4.2, 0), (4.6, 1), (4.6, 2), (3.4, 2.4), (3.3, .4)], 16, TR(0, -EP, 7, 0, 90))
        disque(k, "Noir", (0, 0, 0.3), 3.4, 16, (0, 0, 1), TR(0, -EP, 7, 0, 90))


@piece("murs")
def mur_carriere(k, v=0):
    """Front de taille : gradins de roche, encoches, coins de bois, blocs dessinés à la corde."""
    r = k.rng
    marches = [(0, 11, 4.5), (11, 20, 2.8), (20, 33, 1.2), (33, 46, 0)]
    for z0, z1, s in marches:
        x = -40
        while x < 40 - 1:
            l = min(40 - x, r.uniform(12, 24))
            if 40 - x - l < 6:
                l = 40 - x
            d = s + r.uniform(-.7, .9)
            y = -EP - max(0, d)
            nappe(k, "Roche", lambda u, w, x=x, l=l, y=y, z0=z0, z1=z1: (x + l * u, y - .35 * noise.noise(Vector((x + l * u, z0 + w * 3, 5))) * (0 < u < 1) * 2, z0 + (z1 - z0) * w), 5, 4, (0, -1, 0))
            for a, b, c, d_ in (((x, y, z1), (x + l, y, z1), (x + l, -1, z1), (x, -1, z1)), ((x, y, z0), (x, y, z1), (x, -1, z1), (x, -1, z0)), ((x + l, y, z1), (x + l, y, z0), (x + l, -1, z0), (x + l, -1, z1))):
                quad(k, "Roche", a, b, c, d_)
            if r.random() < .6:
                for q in range(int(l // 3)):
                    bb(k, "BoisClair", (x + 1.6 + q * 3, y - .4, z1 - r.uniform(.6, 1)), (.8, 1.2, .5), .08)
            x += l
    if v:
        for z in (15.5, 26):
            chemin(k, "Corde", [(-38 + 76 * i / 10, -EP - 3.3 + z * .06 - (.5 if i % 2 else 0), z - 1.4 * math.sin(math.pi * i / 10)) for i in range(11)], .22, 5)


@piece("murs")
def mur_miroirs(k, v=0):
    """Hauts miroirs de cuivre poli dans des cadres gradués."""
    paroi(k, "Gres", -40, 40, 0, 41, -EP)
    plinthe(k, "GresLisse", -40, 40, -EP, 5, 1.6)
    for q, b in enumerate((-26, 0, 26)):
        c = arc_pts(19, 32, 16, 14)
        fond_arc(k, "Laiton", b, c, 5, -EP - .7)
        bandeau_arc(k, "Cuivre", b, c, 5, -EP, 1.6, 1.7, None, .4)
        for i in range(13):
            t = -1 + 2 * i / 12
            x, z = chainette(t, 23.4, 18)
            bille(k, "Turquoise" if i % 3 else "Ambre", (b + x, -EP - 1.4, 5 + 16 + z), .55 if i % 3 else .7, 8)
        bb(k, "GresLisse", (b, -EP - 1.6, 4.8), (22, 3.4, 1.6), .3)
    frise(k)


@piece("murs")
def mur_noeuds(k, v=0):
    """Mur des promesses : rideau de fils de cuivre noués, étiquettes d'argile."""
    r = k.rng
    c = arc_pts(66, 36, 10, 20)
    paroi(k, "Gres", -40, 40, 0, 41, -EP, [(0, c)])
    tableau_arc(k, "GresLisse", 0, c, 0, -EP, -1)
    fond_arc(k, "Bleu", 0, c, 0, -1)
    bandeau_arc(k, "GresLisse", 0, c, 0, -EP, 2.2, 1.2)
    bb(k, "GresLisse", (0, -EP - .5, 2), (68, 7, 4), .4)
    for i in range(27):
        x = -31 + 62 * i / 26
        zt = 10 + chainette(x / 33, 66, 26)[1] - .5
        zb = r.uniform(4.6, 12)
        D.tube(k, "Cuivre", [(x + r.uniform(-.2, .2), -4.2, zt + (zb - zt) * q / 3) for q in range(4)], .13, 4, bouts=False)
        z = zb
        while z < zt - 2:
            bille(k, "Cuivre", (x, -4.2, z), r.uniform(.34, .55), 6)
            if r.random() < .22:
                bb(k, "Argile", (x, -4.7, z - 1.5), (1.5, .35, 2.1), .08, r.uniform(-10, 10))
            z += r.uniform(1.8, 4.2)
    frise(k)


@piece("murs")
def mur_peint(k, v=0):
    """Fresque peinte sur enduit : bande bleue, constellations de cuivre, caravane d'étoiles."""
    r = k.rng
    paroi(k, "Gres", -40, 40, 0, 41, -EP)
    plinthe(k, "GresLisse", -40, 40, -EP, 5, 1.6)
    quad(k, "Bleu", (-36, -EP - .5, 8), (36, -EP - .5, 8), (36, -EP - .5, 36), (-36, -EP - .5, 36))
    D.moulure(k, "Cuivre", [(0, 0), (.4, .8), (1.2, .8), (1.5, 0)], [(-36, -EP - .4, 8), (36, -EP - .4, 8), (36, -EP - .4, 36), (-36, -EP - .4, 36)], True, haut=(0, -1, 0))
    pts = [(-32 + 64 * i / 11 + r.uniform(-2, 2), 22 + 9 * math.sin(i * .9 + v) + r.uniform(-2, 2)) for i in range(12)]
    for (xa, za), (xb, zb) in zip(pts, pts[1:]):
        D.tube(k, "Cuivre", [(xa, -EP - .7, za), (xb, -EP - .7, zb)], .12, 4, bouts=False)
    for x, z in pts + [(r.uniform(-34, 34), r.uniform(10, 34)) for _ in range(26)]:
        g = r.uniform(.5, 1.4)
        for a in range(4):
            q = TAU * a / 4
            face(k, "Papier", [(x + g * math.cos(q) * .25 - g * .12 * math.sin(q), -EP - .75, z + g * math.sin(q) * .25 + g * .12 * math.cos(q)), (x + g * math.cos(q), -EP - .75, z + g * math.sin(q)), (x + g * math.cos(q) * .25 + g * .12 * math.sin(q), -EP - .75, z + g * math.sin(q) * .25 - g * .12 * math.cos(q))], (0, -1, 0))
    for x in (-38, 38):
        pass
    frise(k)


@piece("murs")
def porte(k, genre="p24", style="Gres"):
    """Mur bas percé d'une porte en chaînette ; encorbellements en gradins et cadran au sommet."""
    w, h, pied = {"p24": (24, 30, 13), "p40": (40, 38, 14), "voie": (20, 28, 11), "secret": (12, 17, 8)}[genre]
    c = arc_pts(w, h, pied, 18)
    paroi(k, style, -40, 40, 0, 41, -EP, [(0, c)])
    tableau_arc(k, "GresLisse", 0, c, 0, -EP, 0)
    if genre == "secret":
        for x0, x1 in ((-40, -w / 2 - 1), (w / 2 + 1, 40)):
            plinthe(k, "GresLisse", x0, x1, -EP, 5, 1.6)
        # panneau de casiers entrouvert
        m = TR(-w / 2 - .5, -EP - .8, 0, -72)
        bb(k, "GresSombre", (w / 2, 0, h / 2), (w, 1.4, h), .2, 0, m)
        quad(k, "RayonR", *[tuple(p) for p in ((1, -.8, 1), (w - 1, -.8, 1), (w - 1, -.8, h - 1), (1, -.8, h - 1))], m)
        frise(k)
    else:
        for x0, x1 in ((-40, -w / 2 - 4.4), (w / 2 + 4.4, 40)):
            plinthe(k, "GresLisse", x0, x1, -EP, 5, 1.6)
        for q, (e, s, m) in enumerate(((0, 2.6, "GresLisse"), (2.2, 1.7, "Faience"), (4.6, 1.1, "GresLisse"))):
            hh = min(h + e * .85, 40.6)
            bandeau_arc(k, m, 0, arc_pts(w + 2 * e, hh, pied, 18), 0, -EP, 2.2 if m != "Faience" else 2.4, s, None, .4 if m != "Faience" else .1)
        for s in (-1, 1):
            bb(k, "GresLisse", (s * (w / 2 + 3.4), -EP - 1.8, 2.2), (7.4, 4, 4.4), .4)
        if genre == "voie":
            m = TR(0, -EP - 1.8, 35.5, 0, 90)
            tore(k, "Cuivre", 3.4, .5, 0, 24, 6, m)
            for a in range(3):
                q = TAU * a / 3 + math.pi / 2
                bille(k, ("Ambre", "VerreVif", "Jour")[a], (2.0 * math.cos(q), -EP - 2.2, 35.5 + 2.0 * math.sin(q)), 1.0, 10)
        z = 41
        quad(k, "Faience", (-40, -EP - .5, 38.4), (-w / 2 - 9, -EP - .5, 38.4), (-w / 2 - 9, -EP - .5, 41), (-40, -EP - .5, 41))
        quad(k, "Faience", (w / 2 + 9, -EP - .5, 38.4), (40, -EP - .5, 38.4), (40, -EP - .5, 41), (w / 2 + 9, -EP - .5, 41))
        moulure_x(k, "GresLisse", -40, 40, -EP, 41.1, 4.9, 2.6)
        for s in (-1, 1):
            x = s * (w / 2 + (40 - w / 2) / 2 + 3)
            applique(k, x, -EP, 20)


# --- murs hauts : 80 x h, posés à z = 46 ----------------------------------
@piece("murs")
def haut(k, style="rouleaux", h=14):
    r = k.rng
    y = -EP
    if h <= 20:
        if style in ("citerne", "roche"):
            paroi(k, "Roche", -40, 40, 0, h, y)
            D.moulure(k, "GresSombre", [(0, 0), (1.2, .4), (1.6, 2), (0, 2.4)], [(-40, y, h - 4), (40, y, h - 4)])
            return
        paroi(k, "Gres", -40, 40, 0, h, y)
        for i in range(8):
            c = arc_pts(6.6, h - 4.4, 3, 8)
            fond_arc(k, "Bleu" if i % 2 else "Turquoise", -35 + 10 * i, c, 1.2, y - .15)
            bandeau_arc(k, "GresLisse", -35 + 10 * i, c, 1.2, y, .9, .9, None, .2)
        moulure_x(k, "GresLisse", -40, 40, y, h - 2.6, 2.6, 2.2)
        return
    n = 3 if h > 60 else 2
    he = h / n
    if style in ("rouleaux", "tablettes"):
        tex = "RayonR" if style == "rouleaux" else "RayonT"
        for j in range(n):
            z = j * he
            paroi(k, tex, -40, 40, z + 1, z + he - 1, y + 2.2)
            for x in (-38.8, -20, 0, 20, 38.8):
                bloc(k, "Gres", x - 1.2, x + 1.2, y - 1, y + 2.4, z, z + he, .2)
            bb(k, "GresLisse", (0, y - 1.2, z + .8), (80, 7.2, 1.6), .3)          # coursive de service
            for x in (-30, -10, 10, 30):
                chemin(k, "Cuivre", [(x, y + .6, z - 4), (x, y - 2.4, z - 2.6), (x, y - 4.4, z)], .4, 5) if j or True else 0
            D.tube(k, "Cuivre", [(-40, y - 4.4, z + 4.6), (40, y - 4.4, z + 4.6)], .2, 5, bouts=False)
            for i in range(9):
                D.tube(k, "Cuivre", [(-40 + 10 * i, y - 4.4, z + 1.6), (-40 + 10 * i, y - 4.4, z + 4.6)], .16, 4, bouts=False)
            for _ in range(3):   # objets en relief sur l'étagère
                x = r.choice((-29, -10, 10, 29)) + r.uniform(-4, 4)
                for q in range(4):
                    rouleau(k, (x - 2.2 + q * 1.5, y + 2, z + 2.7), (x - 2.2 + q * 1.5, y - 1.4 - r.random(), z + 2.7), .8, "Papier", "Cuivre", None, 6, False)
        x = r.choice((-10, 10, 30))            # échelle de service
        for s in (-1.4, 1.4):
            D.tube(k, "Bois", [(x + s, y - 5, 1.6), (x + s, y - 1.6, h - 2)], .26, 5)
        for i in range(int(h / 3) - 1):
            t = (i + .5) / (h / 3)
            D.tube(k, "Bois", [(x - 1.4, y - 5 + 3.4 * t, 1.6 + (h - 4) * t), (x + 1.4, y - 5 + 3.4 * t, 1.6 + (h - 4) * t)], .16, 4)
    elif style == "arcs":
        for j in range(n):
            z = j * he
            trous = [(x, arc_pts(20, he - 5, (he - 5) * .4, 12)) for x in (-26.7, 0, 26.7)]
            paroi(k, "Gres", -40, 40, z, z + he, y, [(x, c) for x, c in trous])
            for i, (x, c) in enumerate(trous):
                tableau_arc(k, "GresLisse", x, c, z, y, y + 3.4)
                fond_arc(k, "Faience" if (i + j) % 2 == 0 else "Ecrit", x, c, z, y + 3.4)
                bandeau_arc(k, "GresLisse", x, c, z, y, 1.6, 1.1, None, .3)
                bandeau_arc(k, "Cuivre", x, arc_pts(15, he - 9, (he - 9) * .4, 12), z, y + 3.4, .4, .4, None, .1)
            moulure_x(k, "GresLisse", -40, 40, y, z + he - 2.4, 2.4, 2.0)
    elif style == "claustra":
        c = arc_pts(50, h - 6, (h - 6) * .45, 20)
        paroi(k, "Gres", -40, 40, 0, h, y, [(0, c)])
        tableau_arc(k, "GresLisse", 0, c, 0, y, y + 4)
        fond_arc(k, "Jour", 0, c, 0, y + 4.6)
        bandeau_arc(k, "GresLisse", 0, c, 0, y, 2.6, 1.6)
        p, hh = (h - 6) * .45, (h - 6) * .55
        moucharabieh(k, "Cuivre", -25, 25, 0, h - 6, y + 2.4, 7.2, .42, lambda x, z: z < p or z < p + chainette(min(1, abs(x) / 25 + .12), 50, hh)[1])
        moulure_x(k, "GresLisse", -40, 40, y, h - 2.6, 2.6, 2.2)
        lampe(k, 0, y - 12, h * .5, 60, 1.6, (255, 220, 160))
    elif style in ("citerne", "roche"):
        nu, nv = 8, max(3, int(h / 9))
        amp = 3.2 if style == "roche" else .5
        nappe(k, "Roche", lambda u, v: (-40 + 80 * u, y - (0 if u in (0, 1) else amp * (1 + noise.noise(Vector((u * 5, v * h / 14, 2)))) * .6), h * v), nu, nv, (0, -1, 0))
        if style == "citerne":
            for x in (-24, 24):
                bloc(k, "GresSombre", x - 4, x + 4, y - 3, y, 0, h, .5)
            for q in range(4):
                z = 4 + q * (h - 8) / 4
                quad(k, "Boue", (-40, y - .8, z), (40, y - .8, z), (40, y - .8, z + 1), (-40, y - .8, z + 1))


@piece("murs")
def pilastre(k, H=60, style="g"):
    """Demi-colonne sablier engagée dans le mur, taille de cuivre, ampoule d'ambre."""
    zc = 23 if H <= 60 else H * .36
    c = "GresSombre" if style == "c" else "GresLisse"
    f = D.cannelures(14, .05)

    def demi(m, prof, n=14, mod=None):
        g = []
        bm = k.bm(m)
        for r_, z in prof:
            an = []
            for i in range(n + 1):
                a = math.pi + math.pi * i / n
                q = r_ * (mod(a, 0, z) if mod else 1)
                an.append(bm.verts.new((q * math.cos(a), -EP + q * math.sin(a), z)))
            g.append(an)
        for a, b in zip(g, g[1:]):
            for i in range(n):
                D._f(bm, [a[i], a[i + 1], b[i + 1], b[i]])
    demi(c, [(8.6, 0), (8.6, 2.2), (7.6, 2.8), (7.6, 4.2), (8.0, 4.6), (7.2, 5.6)])
    demi(c, [(6.9, 5.6), (6.2, 9), (4.6, zc * .62), (3.2, zc * .86), (2.6, zc - 1.6)], mod=f)
    demi("Cuivre", [(2.4, zc - 2), (3.5, zc - 1.8), (3.5, zc - 1.1), (1.2, zc - .6), (1.0, zc), (1.2, zc + .6), (3.5, zc + 1.1), (3.5, zc + 1.8), (2.4, zc + 2)])
    d = H - zc
    demi(c, [(2.6, zc + 1.6), (3.2, zc + d * .12), (4.4, zc + d * .4), (6, zc + d * .75), (8.4, H - 5)], mod=f)
    demi("Cuivre", [(8.4, H - 5), (9.2, H - 4.8), (9.2, H - 4), (8.6, H - 3.6)])
    demi(c, [(8.6, H - 3.6), (10.4, H - 1.4), (10.4, H)])
    k.col((0, -EP - 3, H / 2), (12, 8, H))


@piece("structure")
def colonne(k, H=60, style="g"):
    """Pilier-sablier : deux cônes de grès cannelé, ampoule de sable lumineux dans une cage de cuivre à la taille."""
    zc = {60: 21.0, 92: 30.0, 118: 36.0}.get(H, H * .32)
    e = {60: 1.0, 92: 1.25, 118: 1.5}.get(H, 1.5)
    R0 = 8.5 * e
    m1 = {"g": "GresLisse", "c": "GresSombre", "r": "Roche"}[style]
    oc = [(R0 * 1.12, 0), (R0 * 1.12, 1.6), (R0, 2.2), (R0, 4), (R0 * 1.05, 4.4), (R0 * 1.05, 5.2), (R0 * .92, 6)]
    tour(k, m1, oc, 8 if style == "r" else 24)
    f = D.cannelures(18, .055)
    b = 3.4 * e       # demi-hauteur de l'ampoule
    tour(k, m1, [(R0 * .9, 6), (R0 * .72, 6 + (zc - 6) * .3), (R0 * .48, 6 + (zc - 6) * .68), (R0 * .36, zc - b)], 36, None, f)
    tour(k, "Cuivre", [(R0 * .34, zc - b - .6), (R0 * .47, zc - b - .5), (R0 * .47, zc - b + .4), (R0 * .3, zc - b + .8)], 20)
    tour(k, "Cuivre", [(R0 * .3, zc + b - .8), (R0 * .47, zc + b - .4), (R0 * .47, zc + b + .5), (R0 * .34, zc + b + .6)], 20)
    if style != "c":
        tour(k, "Ambre", [(R0 * .27, zc - b + .7), (R0 * .3, zc - b * .5), (R0 * .09, zc - .2), (R0 * .09, zc + .2), (R0 * .3, zc + b * .5), (R0 * .27, zc + b - .7)], 16)
        for i in range(6):
            a = TAU * i / 6
            D.tube(k, "Cuivre", [(R0 * .42 * math.cos(a), R0 * .42 * math.sin(a), zc - b), (R0 * .36 * math.cos(a + .3), R0 * .36 * math.sin(a + .3), zc), (R0 * .42 * math.cos(a), R0 * .42 * math.sin(a), zc + b)], .22 * e, 5)
        lampe(k, R0 * 1.4, 0, zc, 46 if H < 100 else 58, 1.1)
    else:
        tour(k, "GresSombre", [(R0 * .32, zc - b), (R0 * .3, zc), (R0 * .32, zc + b)], 18)
    Dv = {60: 26, 92: 36, 118: 44}.get(H, 44)
    zt = H - Dv + 2
    tour(k, m1, [(R0 * .36, zc + b), (R0 * .42, zc + b + (zt - zc - b) * .35), (R0 * .56, zc + b + (zt - zc - b) * .75), (R0 * .78, zt)], 36, None, f)
    if style == "c":   # traits d'eau
        for z, r_ in ((12, .8), (17, .66), (24, .52)):
            tore(k, "Cuivre", R0 * r_, .3, z, 28, 5)
    k.col((0, 0, 3), (R0 * 1.7, R0 * 1.7, 6))
    k.col((0, 0, H / 2), (R0 * .95, R0 * .95, H))


# --- plafonds : 80 x 80, z = 0 au plafond ----------------------------------
@piece("structure")
def eventail(k, Dv=26, style="g"):
    """Quart de trompe : le pilier (coin -40, -40) s'épanouit jusqu'au plafond, anneaux de faïence."""
    na, nr = 8, 9
    m1 = "Roche" if style == "c" else "GresLisse"
    f = lambda q: -Dv * (1 - q) ** 2.3
    rr = [.0, .10, .2, .3, .42, .5, .56, .7, .85, 1.0]
    for j in range(nr):
        mat = m1 if style == "c" or j != 5 else "Faience"
        q0, q1 = rr[j], rr[j + 1]
        nappe(k, mat, lambda u, v: (-40 + 80 * (q0 + (q1 - q0) * v) * math.cos(u * TAU / 4), -40 + 80 * (q0 + (q1 - q0) * v) * math.sin(u * TAU / 4), f(q0 + (q1 - q0) * v)), na, 1, (0, 0, -1))
    # nervures
    for i in range(0, na + 1, 2):
        a = TAU / 4 * i / na
        D.tube(k, m1 if style == "c" else "Cuivre", [(-40 + 80 * q * math.cos(a), -40 + 80 * q * math.sin(a), f(q) - .25) for q in (.1, .2, .32, .46, .6, .8, 1)], .42 if style != "c" else .9, 4, bouts=False)
    # écoinçon plat
    bord = [(-40 + 80 * math.cos(TAU / 4 * i / na), -40 + 80 * math.sin(TAU / 4 * i / na)) for i in range(na + 1)]
    for (xa, ya), (xb, yb) in zip(bord, bord[1:]):
        face(k, "GresSombre" if style != "c" else "Roche", [(xa, ya, 0), (xb, yb, 0), (40, 40, 0)], (0, 0, -1))
    if style != "c":
        face(k, "Faience", [(40 - 17, 40 - 5, -.2), (40 - 11, 40 - 11, -.2), (40 - 5, 40 - 17, -.2), (40, 40 - 11, -.2), (40, 40, -.2), (40 - 11, 40, -.2)], (0, 0, -1))


@piece("structure")
def caissons(k, style="g"):
    """Plafond plat : seize caissons en gradins, cabochons de faïence."""
    for i in range(4):
        for j in range(4):
            cx, cy = -30 + 20 * i, -30 + 20 * j
            for (a, b, za, zb, m) in ((10, 8, 0, 0, "Gres"), (8, 8, 0, 1.6, "GresSombre"), (8, 5.6, 1.6, 1.6, "GresLisse"), (5.6, 5.6, 1.6, 3.4, "GresSombre"), (5.6, 0, 3.4, 3.4, "Faience")):
                qa = [(cx + s * a, cy + t * a, za) for s, t in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
                if b == 0:
                    face(k, m, qa, (0, 0, -1))
                    continue
                qb = [(cx + s * b, cy + t * b, zb) for s, t in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
                for q in range(4):
                    mil = Vector(qa[q]) + Vector(qa[(q + 1) % 4])
                    face(k, m, [qa[q], qa[(q + 1) % 4], qb[(q + 1) % 4], qb[q]], (cx - mil.x / 2, cy - mil.y / 2, -1) if za != zb else (0, 0, -1))


@piece("structure")
def lanterneau(k, haut_=18, actif_=1):
    """Case de plafond percée : gradins ronds, puits de lumière, anneau de cuivre et rayon."""
    R = 30
    n = 32
    carre = []
    for i in range(n):
        a = TAU * i / n
        c, s = math.cos(a), math.sin(a)
        q = 40 / max(abs(c), abs(s))
        carre.append((q * c, q * s, 0))
    for i in range(n):
        a, b = TAU * i / n, TAU * (i + 1) / n
        face(k, "GresLisse", [carre[i], carre[(i + 1) % n], (R * math.cos(b), R * math.sin(b), 0), (R * math.cos(a), R * math.sin(a), 0)], (0, 0, -1))
    prof = [(R, 0, "GresLisse"), (R, 3, "Faience"), (R - 4, 3, "GresLisse"), (R - 4, 6, "GresLisse"), (R - 8, 6, "GresLisse"), (R - 8, haut_, "GresLisse")]
    for (r0, z0, m), (r1, z1, _) in zip(prof, prof[1:]):
        nappe(k, m, lambda u, v: ((r0 + (r1 - r0) * v) * math.cos(TAU * u), (r0 + (r1 - r0) * v) * math.sin(TAU * u), z0 + (z1 - z0) * v), n, 1,
              (lambda p: Vector((-p.x, -p.y, 0))) if z1 != z0 else (0, 0, -1), None, True)
    tore(k, "Cuivre", R + .6, .8, -.3, 40, 6)
    if actif_:
        disque(k, "Jour", (0, 0, haut_ - .1), R - 8, 24, (0, 0, -1))
        lampe(k, 0, 0, -8, 60, 2.6, (255, 232, 190))
        for a in range(4):
            q = TAU * a / 4 + .4
            D.tube(k, "Cuivre", [((R - 8) * math.cos(q), (R - 8) * math.sin(q), haut_ - 3), (-(R - 8) * math.cos(q), -(R - 8) * math.sin(q), haut_ - 3)], .5, 5) if a < 2 else 0


@piece("structure")
def rayon(k, h=60, r=20, incl=0):
    """Faisceau de jour : trois cônes emboîtés presque transparents (z = 0 au sol)."""
    for q, (a, b) in enumerate(((1, 1.35), (.62, .8), (.3, .42))):
        nappe(k, "Rayon", lambda u, v: (r * (b + (a - b) * v) * math.cos(TAU * u) + incl * (1 - v), r * (b + (a - b) * v) * math.sin(TAU * u), .4 + h * v), 20, 1, lambda p: Vector((p.x, p.y, 0)), None, True)


@piece("structure")
def plafond_rond(k, L=400, P_=400, R=160):
    """Plafond d'une salle entière percé d'un cercle ; voussures en gradins vers la coupole."""
    n = 64
    for i in range(n):
        a, b = TAU * i / n, TAU * (i + 1) / n

        def bord(t):
            c, s = math.cos(t), math.sin(t)
            q = min(L / 2 / max(abs(c), 1e-6), P_ / 2 / max(abs(s), 1e-6))
            return (q * c, q * s, 0)
        pa, pb = bord(a), bord(b)
        pts = [pa, pb]
        for sx in (-1, 1):
            for sy in (-1, 1):
                t = math.atan2(sy * P_ / 2, sx * L / 2) % TAU
                if a < t < b:
                    pts = [pa, (sx * L / 2, sy * P_ / 2, 0), pb]
        face(k, "GresLisse", pts + [(R * math.cos(b), R * math.sin(b), 0), (R * math.cos(a), R * math.sin(a), 0)], (0, 0, -1))
    for sx in (-1, 1):
        for sy in (-1, 1):
            cx, cy = sx * (L / 2 + R * .72) / 2, sy * (P_ / 2 + R * .72) / 2
            m = TR(cx, cy, 0)
            tore(k, "Cuivre", 13, .8, -.4, 28, 6, m)
            disque(k, "Faience", (0, 0, -.3), 12.6, 24, (0, 0, -1), m)
            tour(k, "Cuivre", [(0.01, -2.6), (2, -2.2), (3.4, -1.2), (4, -.3)], 14, m)
    tore(k, "GresLisse", R + 1, 2.4, -.4, 64, 8)


def etoile(k, r, m, mat="Laiton", n=8):
    """Étoile en relief, face vers +Z."""
    for i in range(n):
        a = TAU * i / n
        for s in (-1, 1):
            face(k, mat, [m @ Vector(p) for p in ((0, 0, r * .28), (r * math.cos(a), r * math.sin(a), .15), (r * .42 * math.cos(a + s * math.pi / n), r * .42 * math.sin(a + s * math.pi / n), .15))], m.to_3x3() @ Vector((0, 0, 1)))


@piece("structure")
def coupole(k, R=160, h=110, crevee=0):
    """Un seizième de coupole côtelée, vue de l'intérieur : quartiers bombés, nervures, étoiles de faïence, oculus."""
    a0, a1 = -TAU / 32, TAU / 32
    r_oc = .16

    def pt(u, v, b=0):
        t = v * math.pi / 2 * (1 - r_oc * .64)
        q = R * math.cos(t) ** .92 + b * math.sin(math.pi * u)
        a = a0 + (a1 - a0) * u
        return (q * math.cos(a), q * math.sin(a), h * math.sin(t) ** 1.02 if t else 0)
    nv = 14
    bandes = {0: "Faience", 1: "EcritBleu", 2: "Gres", 3: "Gres", 4: "Gres", 5: "Faience", 6: "Bleu", 7: "Bleu", 8: "Bleu", 9: "Faience", 10: "Turquoise", 11: "Bleu", 12: "Bleu", 13: "Faience"}
    for j in range(nv):
        nappe(k, bandes.get(j, "GresLisse"), lambda u, v: pt(u, (j + v) / nv, R * .035), 5, 1, lambda p: Vector((-p.x, -p.y, -p.z)))
    D.tube(k, "GresLisse", [pt(0, j / nv) for j in range(nv + 1)], lambda t: R * .016 * (1 - .4 * t), 6)
    for j in (3, 7, 10):
        p, q = Vector(pt(.5, j / nv, R * .035)), Vector((0, 0, 0))
        etoile(k, R * .045, Matrix.Translation(p) @ (-p).to_track_quat("Z", "Y").to_matrix().to_4x4())
    D.tube(k, "Cuivre", [pt(i / 5, 1) for i in range(6)], R * .014, 6)
    D.tube(k, "Cuivre", [pt(i / 5, 1 / nv, R * .02) for i in range(6)], R * .006, 5)


# --- sols : 80 x 80 -------------------------------------------------------
@piece("structure")
def sol(k, genre="dalle", v=0):
    r = k.rng
    up = (0, 0, 1)
    if genre in ("dalle", "faience"):
        m = "Dalle"
        face(k, m, [(-40, -40, 0), (40, -40, 0), (40, 40, 0), (-40, 40, 0)], up)
        z = .06
        b = "Faience" if genre == "faience" else "Gres"
        for q in range(4):   # bande en bordure de case, bouts à 45 degrés
            M_ = Matrix.Rotation(TAU / 4 * q, 4, "Z")
            face(k, b, [M_ @ Vector(p) for p in ((-40, -40, z), (40, -40, z), (36.5, -36.5, z), (-36.5, -36.5, z))], up)
    elif genre == "brique":
        face(k, "Gres", [(-40, -40, 0), (40, -40, 0), (40, 40, 0), (-40, 40, 0)], up)
        for x in (-20, 20):
            face(k, "GresSombre", [(x - 1.2, -40, .05), (x + 1.2, -40, .05), (x + 1.2, 40, .05), (x - 1.2, 40, .05)], up)
    elif genre in ("sable", "boue", "roche"):
        m = {"sable": "Sable", "boue": "Boue", "roche": "Roche"}[genre]
        amp = {"sable": 1.3, "boue": .5, "roche": .8}[genre]
        s = r.uniform(0, 50)
        nappe(k, m, lambda u, w: (-40 + 80 * u, -40 + 80 * w, amp * (max(0, noise.noise(Vector((u * 3 + s, w * 3, 1))) + .25)) * min(1, 6 * min(u, 1 - u, w, 1 - w))), 10, 10, up)
    elif genre == "planche":
        face(k, "Planche", [(-40, -40, 0), (40, -40, 0), (40, 40, 0), (-40, 40, 0)], up)


@piece("structure")
def rosace(k, R=60, v=0):
    """Cadran au sol : anneaux de faïence, vingt-quatre lignes d'heures en laiton, étoile."""
    n = 72
    for r0, r1, m, z in ((R * .93, R, "Faience", .12), (R * .86, R * .93, "GresSombre", .14), (R * .30, R * .34, "Laiton", .16), (0, R * .30, "Bleu" if v == 0 else "Turquoise", .14), (R * .62, R * .645, "Laiton", .16)):
        disque(k, m, (0, 0, z), r1, n, r0=r0)
    for i in range(24):
        a = TAU * i / 24
        c, s = math.cos(a), math.sin(a)
        l = R * (.86 if i % 2 == 0 else .62)
        e = .5 if i % 6 else .9
        face(k, "Laiton", [(R * .34 * c - e * s, R * .34 * s + e * c, .18), (R * .34 * c + e * s, R * .34 * s - e * c, .18), (l * c + e * .5 * s, l * s - e * .5 * c, .18), (l * c - e * .5 * s, l * s + e * .5 * c, .18)], (0, 0, 1))
        tour(k, "Laiton", [(R * .022, .1), (R * .022, .3), (R * .012, .45)], 8, TR(R * .75 * c, R * .75 * s))
    for i in range(16):
        a, l = TAU * i / 16, R * (.28 if i % 2 == 0 else .17)
        w = .13
        p0, p1 = (l * math.cos(a), l * math.sin(a)), (R * .07 * math.cos(a + w * 1.5), R * .07 * math.sin(a + w * 1.5))
        p2 = (R * .07 * math.cos(a - w * 1.5), R * .07 * math.sin(a - w * 1.5))
        face(k, "Laiton", [(0, 0, .2), (*p2, .2), (*p0, .2)], (0, 0, 1))
        face(k, "Papier", [(0, 0, .2), (*p0, .2), (*p1, .2)], (0, 0, 1))


# --- sable -----------------------------------------------------------------
@piece("sable")
def tas(k, r=20, h=8, v=0):
    """Dune ronde aux pentes ridées, crête décalée."""
    s = v * 7.3 + r

    def f(u, w):
        a = TAU * u
        q = w * r * (1 + .16 * math.sin(2 * a + s) + .08 * math.sin(3 * a + 2 * s))
        d = (.22 + .1 * v % .1) * r * (1 - w)
        z = h * (1 - w) ** 1.45 * (1 + .12 * noise.noise(Vector((math.cos(a) * 2, math.sin(a) * 2, s))))
        return (q * math.cos(a) + d, q * math.sin(a), z if w < 1 else -.3)
    nappe(k, "Sable", f, 28, 8, (0, 0, 1), None, True)
    if h > 2:
        e = r * .62
        for a in range(4):
            c, s_ = math.cos(TAU * a / 4), math.sin(TAU * a / 4)
            k.col_rampe((r * .92 * c + .1 * r, r * .92 * s_, 0), (r * .25 * c + .2 * r, r * .25 * s_, h * .72), r * 1.1, 2)


@piece("sable")
def dune_mur(k, h=14, p=30, v=0):
    """Dune poussée contre un mur : longueur 80, haute au mur, bords fondus."""
    def f(u, w):
        x = -40 + 80 * u
        env = math.sin(math.pi * min(1, max(0, u))) ** .55
        hh = h * env * (1 + .22 * math.sin(u * 9 + v * 2))
        q = w * (p * (.6 + .4 * env) * (1 + .15 * math.sin(u * 13 + v)))
        return (x, -1 - q, hh * (1 - w) ** 1.5 + (.0 if w < 1 else -.3))
    nappe(k, "Sable", f, 22, 9, (0, -1, 1))
    k.col_rampe((0, -p * .92, 0), (0, -5, h * .78), 60, 2)


@piece("sable")
def dune_coin(k, r=44, h=22):
    """Dune de coin (coin à l'origine, salle vers -X et -Y)."""
    def f(u, w):
        a = math.pi + u * math.pi / 2
        q = w * r * (1 + .12 * math.sin(4 * a))
        return (q * math.cos(a), q * math.sin(a), h * (1 - w) ** 1.4 if w < 1 else -.3)
    nappe(k, "Sable", f, 14, 8, (0, 0, 1))
    k.col_rampe((-r * .62, -r * .62, 0), (-6, -6, h * .75), r * 1.1, 2)


@piece("sable")
def chute(k, h=60, r=3.0):
    """Cascade de sable : voiles minces qui s'ouvrent en tombant, filets isolés, nuage bas."""
    g = k.rng
    for q in range(5):
        a0, x0, y0 = g.uniform(0, math.pi), g.uniform(-r * .5, r * .5), g.uniform(-r * .3, r * .3)
        l0, l1, p = r * g.uniform(.25, .45), r * g.uniform(.6, 1.0), g.uniform(0, 6)

        def v(u, w):
            l = l0 + (l1 - l0) * w ** 1.3
            d = (u - .5) * 2 * l
            o = .35 * math.sin(u * 9 + p + w * 5) * (.3 + w)
            return (x0 * (1 + w) + d * math.cos(a0) - o * math.sin(a0), y0 * (1 + w) + d * math.sin(a0) + o * math.cos(a0), h * (1 - w))
        for sg in (1, -1):
            nappe(k, "SableChute", v, 6, max(4, int(h / 22)), (-math.sin(a0) * sg, math.cos(a0) * sg, 0))
    for i in range(9):
        a, q = g.uniform(0, TAU), r * g.uniform(.5, 1.5)
        z0 = h * g.uniform(.5, 1)
        D.tube(k, "SableChute", [(q * .5 * math.cos(a), q * .5 * math.sin(a), z0), (q * math.cos(a), q * math.sin(a), 0)], lambda t: .10 + .12 * t, 4)
    nappe(k, "SableChute", lambda u, w: ((r * (1 + 1.5 * w)) * math.cos(TAU * u), (r * (1 + 1.5 * w)) * math.sin(TAU * u), 7 * (1 - w) ** 2 + .3), 18, 3, (0, 0, 1), None, True)
    return
    s = k.rng.uniform(0, 9)

    def f(u, w):
        a = TAU * u
        q = r * (.55 + .75 * w ** .8) * (1 + .22 * math.sin(5 * a + s) + .10 * math.sin(11 * a + 3 * w))
        return (q * math.cos(a), q * .55 * math.sin(a), h * (1 - w))
    nappe(k, "SableChute", f, 28, max(4, int(h / 14)), lambda p: Vector((p.x, p.y, 0)), None, True)
    for i in range(7):
        a = TAU * i / 7 + s
        q = r * k.rng.uniform(1.0, 1.7)
        D.tube(k, "SableChute", [(q * .6 * math.cos(a), q * .4 * math.sin(a), h * .98), (q * .95 * math.cos(a), q * .6 * math.sin(a), h * .4), (q * 1.3 * math.cos(a), q * .8 * math.sin(a), 0)], lambda t: r * .08 * (1 - .5 * t), 4)


# --- escaliers -------------------------------------------------------------
@piece("structure")
def volee(k, L=80, n=26, giron=1.85, garde=1):
    """Volée droite : descend de y = 0 (z = 0) vers y = n x giron (z = -n) ; limons sculptés et mains courantes."""
    run = n * giron
    for i in range(n):
        z, y = -i, i * giron
        quad(k, "GresLisse", (-L / 2, y, z), (L / 2, y, z), (L / 2, y + giron, z), (-L / 2, y + giron, z)) if False else face(k, "GresLisse", [(-L / 2, y, z), (L / 2, y, z), (L / 2, y + giron + .15, z), (-L / 2, y + giron + .15, z)], (0, 0, 1))
        face(k, "Gres", [(-L / 2, y + giron, z), (L / 2, y + giron, z), (L / 2, y + giron, z - 1), (-L / 2, y + giron, z - 1)], (0, 1, 0))
        if i % 2 == 0:
            face(k, "Laiton", [(-L / 2 + 3, y + giron - .55, z + .03), (L / 2 - 3, y + giron - .55, z + .03), (L / 2 - 3, y + giron - .25, z + .03), (-L / 2 + 3, y + giron - .25, z + .03)], (0, 0, 1))
    if garde:
        for s in (-1, 1):
            x = s * (L / 2 + 1.5)
            a, b = Vector((x, 0, 2.2)), Vector((x, run, -n + 2.2))
            prof = [(-1.7, -6), (-1.7, 0), (-1.2, .6), (1.2, .6), (1.7, 0), (1.7, -6)]
            bm = k.bm("GresLisse")
            ra, rb = [[bm.verts.new((p.x + u, p.y, p.z + w)) for u, w in prof] for p in (a, b)]
            for j in range(6):
                D._f(bm, [ra[j], ra[(j + 1) % 6], rb[(j + 1) % 6], rb[j]])
            D._f(bm, ra)
            D._f(bm, rb[::-1])
            for q in range(5):
                p = a.lerp(b, (q + .5) / 5)
                tour(k, "Cuivre", [(.5, .4), (.3, 1), (.55, 2), (.3, 3.2), (.5, 3.8)], 8, Matrix.Translation(p))
            D.tube(k, "Cuivre", [a + Vector((0, 0, 4)), b + Vector((0, 0, 4))], .42, 8)
            k.collisions.append(__import__("commun")._boite_rampe((x, 0, 6.4), (x, run, -n + 6.4), 3.2, 12))
    k.col_rampe((0, run, -n), (0, 0, 0), L, 2)


@piece("structure")
def garde_corps(k, L=40):
    """Garde-corps de pierre ajourée et main courante de cuivre, centré, le long de X."""
    bb(k, "GresLisse", (0, 0, .5), (L, 1.8, 1), .2)
    n = max(2, round(L / 5))
    for i in range(n):
        x = -L / 2 + L * (i + .5) / n
        tour(k, "GresLisse", [(.75, 1), (.75, 1.4), (.28, 2.3), (.28, 2.5), (.75, 3.4), (.75, 3.8)], 8, TR(x))
    bb(k, "Cuivre", (0, 0, 4.1), (L, 1.7, .6), .2)
    k.col((0, 0, 2.4), (L, 1.8, 4.8))


@piece("structure")
def voie(k, L=80):
    """Le fil bleu : bande d'émail et de laiton qui suit le chemin de l'histoire (le long de Y), un trait par pas compté."""
    up = (0, 0, 1)
    for x0, x1, m, z in ((-8, 8, "GresSombre", .10), (-6.6, 6.6, "Faience", .14), (-3.4, 3.4, "Bleu", .18), (-.45, .45, "Laiton", .24)):
        face(k, m, [(x0, -L / 2, z), (x1, -L / 2, z), (x1, L / 2, z), (x0, L / 2, z)], up)
    n = int(L / 5)
    for i in range(n):
        y = -L / 2 + 5 * (i + .5)
        l = 3 if i % 4 == 0 else 1.5
        face(k, "Laiton", [(-l, y - .16, .22), (l, y - .16, .22), (l, y + .16, .22), (-l, y + .16, .22)], up)
