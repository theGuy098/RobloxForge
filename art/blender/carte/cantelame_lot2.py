"""Cantelame, lot 2 : les huit lieux uniques de priorité 1.

    sh tools/blender/file4.sh art/blender/carte/cantelame_lot2.py -- [--only a,b]           GLB, LOD1 et manifeste
    sh tools/blender/file4.sh art/blender/carte/cantelame_lot2.py -- --planche [--cases 0,3]

Socle commun (teintes, portes, fenêtres, coupoles, export, rendus) : cantelame_lot1.py. Contrôle : cantelame_lot1.py --controle.
"""
import math
import os
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, ICI)
import cantelame_lot1 as C  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

B, lerp, TAU, ARGS = C.B, C.lerp, math.tau, C.ARGS
ARCS = dict(G1=(196, 70, 60), G2=(224, 140, 46), G3=(224, 196, 70), G4=(92, 164, 90), G5=(52, 160, 172), G6=(62, 96, 184), G7=(146, 90, 168))
C.COULEURS.update(ARCS, Farine=(236, 222, 190), Ble=(214, 170, 90))
C._PIECE.update({k: "Glass" for k in ARCS})
UNIQUE = C.teintes()
UNIQUE["_matieres"] = dict(C.MATIERES)
DEDANS = C.teintes(dict(Wall="Stone", Eau="Faience"))                 # Stone, Wood, Cuivre, Faience, Cloth, Glow, Glass
MODELES = []


def unique(nom, notes, teint=UNIQUE, type_="batiment_unique", **plus):
    return C.modele(nom, type_, notes, teint, (1,) if type_ == "batiment_unique" else (), MODELES, **plus)


def partie(nom, parent, notes, teint=UNIQUE, lods=(1,), type_="partie", **plus):
    return C.modele(nom, type_, notes + " Même origine que " + parent + ".", teint, lods, MODELES, groupe=parent, **plus)


def passage(m, nom, x, y, z, rz=0.0, largeur=8.0, hauteur=10.0):
    """Passage libre sans vantail, contrôlé à 6 x 9."""
    m.ouvertures = getattr(m, "ouvertures", [])
    p = m.T @ Vector((x, y, z))
    m.ouvertures.append(dict(nom=nom, position=[round(v, 2) for v in p], rot_z=round(rz, 2), largeur=largeur, hauteur=hauteur))


def battants(m, x, y, w, h, nom, cle="Wood", ouvert=True):
    """Deux vantaux livrés à part (repère du mur)."""
    for k in (-1, 1):
        f = f"{m.nom}_{nom}_{'gauche' if k < 0 else 'droit'}"
        p = m.T @ Vector((x + k * (w / 2 - .1), y, .05))
        m.portes.append(dict(nom=nom + ("_gauche" if k < 0 else "_droite"), position=[round(v, 2) for v in m.T @ Vector((x, y - .5, 0))], largeur=round(w - .4, 2),
                             hauteur=h, vantail=f + ".glb", pivot=[round(v, 2) for v in p], rot_z=round(math.degrees(m.T.to_euler("XYZ").z), 2), sens=1 if k < 0 else -1))
        m.vantaux[f] = (w / 2 - .15, h - .1, cle, k, "planches")


def lampe(m, x, y, z, chaine=2.0, e=1.0, portee=26, inten=1.4):
    m.cyl("Cuivre", (x, y, z + chaine), (x, y, z + 1.2 * e), .07, n=5)
    m.tour("Glow", [(.18, 0), (.7, .55), (.5, 1.2), (.12, 1.35)], 8, x, y, z - .15) if e == 1 else m.tour("Glow", [(.18 * e, 0), (.7 * e, .55 * e), (.5 * e, 1.2 * e), (.12 * e, 1.35 * e)], 8, x, y, z - .15)
    m.tour("Cuivre", [(.85 * e, 1.05 * e), (.1, 1.55 * e)], 8, x, y, z)
    m.lumiere(x, y, z, portee, inten)


def sol_pave(m, x0, x1, y0, y1, z=.3, pas=4.5, col=True):
    m.bx("StoneD", x0, y0, -3, x1 - x0, y1 - y0, 3 + z - .06)
    nx, ny = max(1, round((x1 - x0) / pas)), max(1, round((y1 - y0) / pas))
    w, h = (x1 - x0) / nx, (y1 - y0) / ny
    for i in range(nx if not m.lod else 0):
        for j in range(ny):
            m.bx("StoneB" if (i + j) % 2 else "Stone", x0 + i * w + .06, y0 + j * h + .06, z - .1, w - .12, h - .12, .1)
    if col:
        m.col(((x0 + x1) / 2, (y0 + y1) / 2, (z - 3) / 2), (x1 - x0, y1 - y0, z + 3))


def dalle_trouee(m, x0, x1, y0, y1, z0, z1, trous, cle="StoneD", col=True):
    """Dalle avec des trous carrés (cx, cy, demi-côté), découpée en bandes."""
    xs = sorted({x0, x1, *(t[0] + s * t[2] for t in trous for s in (-1, 1))})
    ys = sorted({y0, y1, *(t[1] + s * t[2] for t in trous for s in (-1, 1))})
    for i in range(len(ys) - 1):
        a, b = ys[i], ys[i + 1]
        deb = None
        for j in range(len(xs) - 1):
            x = (xs[j] + xs[j + 1]) / 2
            vide = any(abs(x - t[0]) < t[2] and abs((a + b) / 2 - t[1]) < t[2] for t in trous)
            if not vide and deb is None:
                deb = xs[j]
            if deb is not None and (vide or j == len(xs) - 2):
                fin = xs[j] if vide else xs[j + 1]
                m.bx(cle, deb, a, z0, fin - deb, b - a, z1 - z0)
                if col:
                    m.col(((deb + fin) / 2, (a + b) / 2, (z0 + z1) / 2), (fin - deb, b - a, z1 - z0))
                deb = None


def coque(m, x, y, z, r, h, cle, t=.4, n=16, nervures=True):
    """Coupole creuse sur tambour creux : on voit le verre d'en dessous."""
    n = 10 if m.lod else n
    D = [(r * 1.05, 0), (r * 1.05, 1.4), (r - t, 1.4), (r - t, 0), (r * 1.05, 0)]
    m.tour("StoneB", D, n, x, y, z)
    A = [math.pi / 2 * i / 6 for i in range(6)]
    P = [(r * math.cos(a), h * math.sin(a)) for a in A] + [(.06, h)]
    Q = [(.06, h - t)] + [((r - t) * math.cos(a), (h - t) * math.sin(a)) for a in A[::-1]]
    m.tour(cle, P + Q + [P[0]], n, x, y, z + 1.4)
    if nervures and not m.lod:
        for i in range(6):
            a = TAU * i / 6
            m.tube("Cuivre", [(x + q * 1.015 * math.cos(a), y + q * 1.015 * math.sin(a), z + 1.4 + w) for q, w in P[:-1]] + [(x, y, z + 1.4 + h)], .14, 4)
    m.tour("Cuivre", [(.4, -.1), (.15, .4), (.55, .9), (.1, 1.5), (.02, 2.6)], 8, x, y, z + 1.35 + h)


def tablette(m, x, z, w=1.8, h=2.4, n=5):
    """Tablette de cuivre gravée de traits (repère du mur)."""
    m.bx("Cuivre" if m.rng.random() < .75 else "VertGris", x - w / 2, -.22, z, w, .22, h, g=.02)
    for i in range(0 if m.lod else n):
        zz = z + .35 + i * (h - .7) / max(1, n - 1)
        a = x - w / 2 + .2
        m.poutre("Noir", (a, -.24, zz), (a + m.u(.5, w - .4), -.24, zz + m.u(-.08, .08)), .07, .05, haut=(0, 1, 0))


# ================================================================================================ 1. la tour de midi
ETAGES = ((0, 30, 15.0), (30, 60, 14.25), (60, 90, 13.5), (90, 120, 12.75))
CA, CL = 10.3, 4.5                    # escalier : bord extérieur et largeur


@unique("tour_de_midi", "Aiguille du cadran : tour carrée en retraits, escalier intérieur praticable jusqu'au balcon à 120, lentille de verre et lame de cuivre au sommet (168).",
        visitable=True, interieur="tour_de_midi_interieur.glb", avec=["tour_de_midi_sommet"])
def tour_midi(m):
    for z0, z1, a in ETAGES:
        b = (-a, a, -a, a)
        ouv = {}
        for c in "SENO":
            zz = [z0 + 7, z0 + 19]
            ouv[c] = [("f", 0 if i else -4, z, 2.0, 4.6) for i, z in enumerate(zz)]
        if z0 == 0:
            ouv["S"] = [("p", 0, 0, 6.6, 11.3, dict(cle="Accent")), ("f", 0, 19, 3.0, 5.6)]
        C.bloc(m, b, z0, z1, ouv, t=1.5, creux=True, toit=False, briques=.02, assise=z0 == 0, angles=False)
        for x, y in ((-a, -a), (a, -a), (a, a), (-a, a)):
            m.tour("Stone", [(1.5, z0 - (3 if z0 == 0 else .4)), (1.25, z1 - 1), (1.55, z1 - .6), (1.2, z1 + .5)], 8, x, y, 0)
        C.corniche(m, b, z1 - .5)
    # portail du pied
    for s in (-1, 1):
        m.bx("Wall", s * 6.2 - 1.3, -17, -3, 2.6, 2.2, 17, g=.04), m.col((s * 6.2, -15.9, 5.5), (2.6, 2.2, 17))
        m.bx("StoneB", s * 6.2 - 1.5, -17.2, 13.8, 3.0, 2.6, .5)
    m.bx("Wall", -7.5, -17, 14.3, 15, 2.1, 2.4), m.bx("StoneB", -7.8, -17.3, 16.7, 15.6, 2.6, .5)
    for i in range(8):
        a = math.pi * i / 7
        x, z = -3.6 * math.cos(a), 14.6 + 1.6 * math.sin(a) * .9
        m.plaque("Cuivre", [(x - .12, z - .3), (x + .12, z - .3), (x + .04, z + .6), (x - .04, z + .6)], .15, Matrix.Translation((0, -17.1, 0)))
    for x, y in ((-12, -16), (12.5, -15.8)):
        C.jarre(m, x, y, 0, 1.1, "Terre", True), C.sable(m, x * .8, -15.3, 4.0, 1.4)


@partie("tour_de_midi_sommet", "tour_de_midi", "Balcon à 120, chambre haute, lanterne de la lentille et lame de cuivre.")
def tour_sommet(m):
    # balcon à 120
    z = 120.0
    for c in "SENO":
        with m.cote((-12.75, 12.75, -12.75, 12.75), c) as d:
            for i in range(6):
                x = lerp(-d + 1.0, d - 1.0, i / 5)
                m.poutre("StoneB", (x, .2, z - 5.2), (x, -2.6, z - .8), .8, .9)
    for x0, x1, y0, y1 in ((-15.6, 15.6, -15.6, -11.9), (-15.6, 15.6, 11.9, 15.6), (-15.6, -11.9, -11.9, 11.9), (11.9, 15.6, -11.9, 11.9)):
        m.bx("StoneB", x0, y0, z - .8, x1 - x0, y1 - y0, .8), m.col(((x0 + x1) / 2, (y0 + y1) / 2, z - .4), (x1 - x0, y1 - y0, .8))
    C.parapet(m, (-15.5, 15.5, -15.5, 15.5), z, 3.2, merlons=True)
    # chambre haute et ses portes sur le balcon
    b = (-12, 12, -12, 12)
    C.bloc(m, b, z, 137, {c: [("a", 0, z, 7.4, 11.4, dict(fl=2.4)), ("f", -8, z + 4, 2.0, 4), ("f", 8, z + 4, 2.0, 4)] for c in "SENO"}, t=1.2, creux=True, toit=False, briques=0, assise=False, angles=True)
    for c in "SENO":
        with m.cote(b, c):
            passage(m, "balcon_" + c, 0, .6, z, {"S": 0, "E": 90, "N": 180, "O": -90}[c], 6.0, 9.0)
    C.corniche(m, b, 137)
    m.bx("StoneD", -12.3, -12.3, 137.3, 24.6, 24.6, .8), m.col((0, 0, 137.7), (24.6, 24.6, .8))
    C.parapet(m, (-12.3, 12.3, -12.3, 12.3), 138.0, 1.2, merlons=True)
    # lanterne de la lentille, coupole, lame
    for x in (-7, 7):
        for y in (-7, 7):
            m.tour("WallB", [(1.6, 138), (1.2, 139), (1.05, 149), (1.5, 150)], 8, x, y, 0)
    m.bx("StoneB", -8.6, -8.6, 149.8, 17.2, 17.2, 1.0)
    C.coupole(m, 0, 0, 150.8, 6.2, 4.6, "Turq", "Bleu", tambour=.8, pointe=False, n=16)
    zc = 144.0
    for r, cle in ((5.2, "Cuivre"), (6.0, "Or")):
        m.anneau(cle, (0, -7.6 - (r - 5.2) * .2, zc), r, .32, 20, 6, "Y")
    m.tour("Glass", [(.05, -.9), (3.0, -.55), (5.0, 0), (3.0, .55), (.05, .9)], 20, 0, -7.7, zc, m=Matrix.Rotation(math.pi / 2, 4, "X"))
    for s in (-1, 1):
        m.poutre("Cuivre", (s * 6.0, -7.7, zc), (s * 7.0, -7.0, zc), .5)
    m.plaque("Cuivre", [(-2.4, 156.6), (2.4, 156.6), (1.6, 160), (.25, 168), (-.25, 168), (-1.0, 162)], .5, Matrix.Translation((0, 0, 0)))
    m.plaque("Or", [(-.3, 157), (.3, 157), (.06, 165), (-.06, 165)], .7)
    m.tour("Cuivre", [(1.4, 155.6), (.7, 156.4), (.9, 156.9), (.3, 157.2)], 10)
    for s in (-1, 1):
        m.ruban((s * 12.3, -12.3, 140.0), (s, -.3, 0), 6.0, 1.2, "Safran")
    m.lumiere(0, -10, zc, 40, 2.0, (255, 226, 170))
    m.point("haut_lentille", 0, -7.7, zc), m.point("balcon", 0, -13.8, z), m.point("devant", 0, -21, 0)


@partie("tour_de_midi_interieur", "tour_de_midi", "Escalier en carré autour d'un noyau, 16 volées, jusqu'au plancher de la chambre haute.", DEDANS, (), "interieur", visitable=True, prof=.4)
def tour_midi_int(m):
    a, l = CA, CL
    ci = a - l
    sol_pave(m, -13.4, 13.4, -13.4, 13.4, .3, 4.5)
    m.bx("Stone", -ci, -ci, 0, 2 * ci, 2 * ci, 119.2), m.col((0, 0, 59.6), (2 * ci, 2 * ci, 119.2))
    for k in range(1, 12):
        for x, y, dx, dy in ((0, -ci, 2 * ci + .4, .3), (0, ci, 2 * ci + .4, .3), (-ci, 0, .3, 2 * ci), (ci, 0, .3, 2 * ci)):
            m.bc("Turq", x, y, k * 10.0, dx, dy, .7)
    mil = ci + l / 2
    coins = [(mil, -mil), (mil, mil), (-mil, mil), (-mil, -mil)]
    H = 7.5
    for i in range(16):
        (x0, y0), (x1, y1) = coins[i % 4], coins[(i + 1) % 4]
        d = Vector((x1 - x0, y1 - y0, 0)).normalized()
        za, zb = i * H + (.3 if i == 0 else 0), (i + 1) * H
        p, q = Vector((x0, y0, za)) + d * (l / 2), Vector((x1, y1, zb)) - d * (l / 2)
        s = Vector((-d.y, d.x, 0)) * l / 2
        n = 9
        L = (Vector((q.x, q.y, 0)) - Vector((p.x, p.y, 0))).length
        for j in range(n):
            u = p.xy + d.xy * (L * j / n)
            v = p.xy + d.xy * (L * (j + 1) / n)
            zz = za + (zb - za) * (j + 1) / n
            m.hexa("Stone", [(*(u + s.xy), zz - 1.5), (*(u - s.xy), zz - 1.5), (*(v - s.xy), zz - 1.5), (*(v + s.xy), zz - 1.5)],
                   [(*(u + s.xy), zz - .2), (*(u - s.xy), zz - .2), (*(v - s.xy), zz - .2), (*(v + s.xy), zz - .2)])
            m.hexa("Wood", [(*(u + s.xy), zz - .2), (*(u - s.xy), zz - .2), (*(v - s.xy), zz - .2), (*(v + s.xy), zz - .2)],
                   [(*(u + s.xy), zz), (*(u - s.xy), zz), (*(v - s.xy), zz), (*(v + s.xy), zz)])
        m.col_rampe((p.x - d.x * L / n * .5, p.y - d.y * L / n * .5, za), (q.x - d.x * L / n * .5, q.y - d.y * L / n * .5, zb), l, 1.0)
        m.col((*(q.xy - d.xy * L / n * .25), zb - .5), (abs(d.x) * L / n * .5 + abs(d.y) * l, abs(d.y) * L / n * .5 + abs(d.x) * l, 1.0))
        # palier d'angle
        if i < 15:
            m.bx("StoneB", x1 - l / 2, y1 - l / 2, zb - .9, l, l, .9), m.col((x1, y1, zb - .45), (l, l, .9))
            if not i % 2:
                lampe(m, x1 * 1.12, y1 * 1.12, zb + 5.6, .8, .8, 24, 1.2)
        # rampe de corde côté mur
        dehors = Vector((x0 + x1, y0 + y1, 0)).normalized() * (l / 2 - .2)
        m.poutre("Wood", (p.x + dehors.x, p.y + dehors.y, za + 3.2), (q.x + dehors.x, q.y + dehors.y, zb + 3.2), .25)
        for u in (.02, .5, .98):
            o = p.lerp(q, u) + dehors
            m.poutre("Wood", (o.x, o.y, o.z - .3), (o.x, o.y, o.z + 3.2), .22)
        m.col_rampe((p.x + dehors.x * 1.05, p.y + dehors.y * 1.05, za + 3.3), (q.x + dehors.x * 1.05, q.y + dehors.y * 1.05, zb + 3.3), .3, 3.3)
    # plancher de la chambre haute, trémie au-dessus de la dernière volée (côté sud)
    z = 120.0
    for x0, x1, y0, y1 in ((-11.0, 11.0, -ci, 11.0), (ci, 11.0, -11.0, -ci), (-11.0, -ci, -11.0, -ci)):
        m.bx("Wood", x0, y0, z - .8, x1 - x0, y1 - y0, .8), m.col(((x0 + x1) / 2, (y0 + y1) / 2, z - .4), (x1 - x0, y1 - y0, .8))
    m.bx("Wood", -ci, -11.0, z - .8, 2 * ci, 1.2, .8), m.col((0, -10.4, z - .4), (2 * ci, 1.2, .8))
    for x in (-4.0, 0.0, 4.0):
        m.poutre("Wood", (x, -ci, z), (x, -ci, z + 3.4), .3)
    m.poutre("Wood", (-ci, -ci, z + 3.4), (ci - 1.0, -ci, z + 3.4), .35), m.col((-.5, -ci, z + 1.8), (2 * ci - 1.0, .35, 3.6))
    # la lunette du veilleur
    m.tour("Cuivre", [(1.6, 0), (.4, .6), (.35, 3.0), (.9, 3.2)], 10, 0, 3.0, z), m.col((0, 3.0, z + 1.8), (3.2, 3.2, 3.6))
    m.cyl("Or", (-2.2, 3.0, z + 3.9), (2.4, 3.0, z + 4.8), .75, .55, 10)
    m.coffre(7.6, 8.0, z, 0, (3.0, 1.8, 1.8))
    lampe(m, 0, 0, z + 12, 4.0)
    m.point("haut_chambre", 6.0, -8.0, z), m.point("pied", 0, -9.5, .3), m.point("chambre", 0, 8.0, z)


# ================================================================================================ 2. atelier de Mina
@unique("atelier_mina", "Atelier de l'archiviste : grande salle sous coupole de verre turquoise, ailes basses, porche à trois arcs, cheminée du four à sable. Visitable.",
        visitable=True, interieur="atelier_mina_interieur.glb")
def atelier(m):
    b = (-22, 22, -17, 20)
    C.bloc(m, b, 0, 22.0, dict(S=[("p", 0, 0, 10.0, 15.0, dict(fl=3.0, cle="Accent")), ("f", -14.5, 5, 3.6, 6.4), ("f", 14.5, 5, 3.6, 6.4), ("f", -14.5, 15, 2.4, 3.6), ("f", 14.5, 15, 2.4, 3.6)],
                              E=[("f", -9, 12, 3, 6), ("f", 4, 12, 3, 6)], O=[("f", -9, 12, 3, 6), ("f", 4, 12, 3, 6)], N=[("f", -12, 12, 3, 6), ("f", 12, 12, 3, 6)]),
           t=1.5, creux=True, toit=False, briques=.07)
    dalle_trouee(m, -21.4, 21.4, -16.4, 19.4, 21.2, 22.0, [(0, 2.0, 8.4)])
    C.corniche(m, b, 22.0)
    C.parapet(m, b, 22.4, 2.0)
    # tambour carré puis coupole creuse
    for x0, x1, y0, y1 in ((-11, 11, -9, -6.4), (-11, 11, 10.4, 13), (-11, -8.4, -6.4, 10.4), (8.4, 11, -6.4, 10.4)):
        m.bx("Wall", x0, y0, 22.0, x1 - x0, y1 - y0, 3.6), m.col(((x0 + x1) / 2, (y0 + y1) / 2, 23.8), (x1 - x0, y1 - y0, 3.6))
    C.corniche(m, (-11, 11, -9, 13), 25.2)
    dalle_trouee(m, -11, 11, -9, 13, 25.6, 26.0, [(0, 2.0, 7.4)], "StoneB", False)
    coque(m, 0, 2.0, 25.9, 10.4, 11.0, "Glass", .45, 24)
    for x, y in ((-17, -12), (17, -12), (-17, 15), (17, 15)):
        C.coupole(m, x, y, 22.0, 3.0, 2.6, "Turq", "Blanc", tambour=1.0, n=10)
    # cheminée du four (angle nord-est)
    m.tour("Stone", [(3.0, 22), (2.4, 34), (2.2, 36), (2.9, 36.5), (2.9, 38), (2.0, 38.2)], 14, 16, 8, 0)
    for h in (26, 31):
        m.tour("Turq", [(2.75, h), (2.85, h + .4), (2.7, h + .8)], 14, 16, 8, 0)
    m.col((16, 8, 30), (5, 5, 16))
    with m.cote(b, "S"):
        C.auvent_raye(m, -18.5, -10.5, 14.0, 3.2, 1.4, "Indigo", "Cloth", 6), C.auvent_raye(m, 10.5, 18.5, 14.0, 3.2, 1.4, "Indigo", "Cloth", 6)
        for s in (-1, 1):
            m.bx("Stone", s * 7.6 - 1.2, -2.2, -3, 2.4, 2.2, 19.0, g=.03), m.col((s * 7.6, -1.1, 6.5), (2.4, 2.2, 19))
            C.lanterne(m, s * 7.6, -2.2, 11.0, 1.3)
            C.jarre(m, s * 11.0, -1.6, 0, 1.2, "Turq", True), C.jarre(m, s * 19.0, -1.5, 0, 1.0, "Terre", True)
        m.bx("StoneB", -9.2, -2.6, 16.0, 18.4, 2.8, .7)
        # enseigne : un sablier de cuivre
        for z in (17.0, 20.2):
            m.bx("Cuivre", -1.6, -1.2, z, 3.2, .8, .3)
        m.plaque("Glow", [(-1.1, 17.3), (1.1, 17.3), (.1, 18.75), (1.1, 20.2), (-1.1, 20.2), (-.1, 18.75)], .3, Matrix.Translation((0, -.8, 0)))
        for s in (-1, 1):
            m.poutre("Cuivre", (s * 1.4, -.8, 17.2), (s * 1.4, -.8, 20.3), .18)
        C.sable(m, -17, -.3, 4.0, 1.2)
    C.rondins(m, b, 19.4, "EO", 5.0)
    m.point("devant", 0, -23, 0)


@partie("atelier_mina_interieur", "atelier_mina", "Four à sable à gueule de verre, quatre tables de gravure, murs de tablettes de cuivre, couche, jarres de sable.", DEDANS, (), "interieur",
        visitable=True, prof=.4)
def atelier_int(m):
    x0, x1, y0, y1 = -20.5, 20.5, -15.5, 18.5
    sol_pave(m, x0, x1, y0, y1, .3, 4.2)
    C.tapis(m, 0, -2.0, .32, 9.0, 16.0, "Indigo", "AccentB")
    # plafond de poutres autour de la trémie
    for y in (-13.5, -10, 13.5, 17):
        m.poutre("Wood", (x0, y, 20.7), (x1, y, 20.7), .8, 1.0)
    for x in (-18, -14, -10, 10, 14, 18):
        m.poutre("Wood", (x, -8.0, 20.7), (x, 12.0, 20.7), .7, 1.0)
    # quatre piliers
    for x in (-10.5, 10.5):
        for y in (-7.5, 11.5):
            m.tour("Stone", [(1.6, .3), (1.6, 1.2), (.95, 1.8), (.9, 18.0), (1.7, 19.6), (1.8, 21.2)], 10, x, y, 0), m.col((x, y, 10.6), (2.2, 2.2, 21))
            m.tour("Turq", [(.99, 9), (1.04, 9.5), (.97, 10)], 10, x, y, 0)
    # four à sable au fond
    m.tour("Stone", [(6.0, .3), (5.8, 4.5), (4.6, 7.4), (2.4, 9.2), (1.2, 9.6)], 20, 0, 14.0, 0), m.col((0, 14.0, 5.0), (11.0, 8.4, 9.6))
    for r, z in ((6.0, 1.6), (5.8, 4.5), (4.6, 7.4)):
        m.anneau("Cuivre", (0, 14.0, z), r, .22, 22, 5)
    m.plaque("Charbon", [(-2.6, 0), (2.6, 0), (2.6, 2.4), (1.4, 4.0), (-1.4, 4.0), (-2.6, 2.4)], .7, Matrix.Translation((0, 8.45, 1.4)))
    m.plaque("Glow", [(-1.9, .3), (1.9, .3), (1.9, 2.2), (1.0, 3.3), (-1.0, 3.3), (-1.9, 2.2)], .2, Matrix.Translation((0, 8.0, 1.4)))
    m.anneau("Glass", (0, 7.9, 3.4), 2.7, .4, 22, 6, "Y")
    m.cyl("Cuivre", (0, 14, 9.4), (0, 14, 20.8), 1.0, .8, 10)
    m.lumiere(0, 5.5, 4, 30, 2.2, (255, 160, 70))
    # tables de gravure
    for x in (-14.5, 14.5):
        for y in (-7.0, 3.0):
            m.table(x, y, 7.0, 3.6, 90, 3.2, .3, False), m.col((x, y, 2.05), (3.6, 7.0, 3.5))
            m.bx("Cuivre", x - 1.2, y - 2.4, 3.5, 2.4, 3.0, .14)
            for i in range(6):
                m.poutre("Noir", (x - .9, y - 2.1 + i * .45, 3.66), (x + m.u(.0, .9), y - 2.1 + i * .45, 3.66), .07, .04)
            m.bol(x + .8, y + 1.6, 3.5, .55, "Cuivre"), m.cruche(x - .9, y + 2.4, 3.5, .7), m.bougie(x + 1.1, y + 2.8, 3.5)
            for k in range(3):
                m.poutre("Cuivre", (x - 1.1 + k * .35, y + .9, 3.56), (x - .7 + k * .35, y + 1.9, 3.56), .12)
            m.tabouret(x - 2.8 * (1 if x > 0 else -1), y, .3)
    # murs de tablettes
    for c, y_, rz, lg in (("O", 0, 90, 26), ("E", 0, -90, 26)):
        x = x0 if c == "O" else x1
        with m.a(x, 1.5, .3, rz):
            for j, z in enumerate((5.2, 8.0)):
                for i in range(11):
                    tablette(m, -12.5 + i * 2.5, z + (i % 2) * .2, 2.0, 2.4)
                m.bx("Wood", -14.0, -.7, z - .3, 28, .7, .3)
    with m.a(0, y1, .3, 0):
        for x in (-17.0, -14.2, -11.4, 11.4, 14.2, 17.0):
            for z in (2.0, 4.8, 7.6):
                tablette(m, x, z, 2.2, 2.5)
    # étagères à sable et sabliers, couche, coffres
    for x, y, e in ((18.6, 16.5, 1.4), (16.0, 16.8, 1.0), (18.8, 13.6, 1.0), (-18.6, -13.4, 1.3), (18.4, -13.6, 1.1), (15.8, -13.9, .8)):
        C.jarre(m, x, y, .3, e, "Terre", True)
    for x in (-8.5, 8.5):                                    # grands sabliers sur pied
        for z in (.3, 1.6, 7.4):
            m.tour("Cuivre", [(1.5, z), (1.5, z + .35)], 12, x, 15.6, 0)
        m.tour("Glass", [(1.0, 1.95), (1.15, 3.0), (.16, 4.6), (1.15, 6.3), (1.0, 7.4)], 12, x, 15.6, 0)
        for k in range(3):
            a = TAU * k / 3
            m.poutre("Wood", (x + 1.35 * math.cos(a), 15.6 + 1.35 * math.sin(a), 1.8), (x + 1.35 * math.cos(a), 15.6 + 1.35 * math.sin(a), 7.5), .25)
        m.col((x, 15.6, 4.0), (3.0, 3.0, 7.6))
    m.lit(-16.5, 13.0, .3, 90, couleur="AccentB"), m.coffre(-18.4, 8.0, .3, 90, (3.4, 1.9, 1.9)), m.coffre(12.0, -13.8, .3, 0, (3.4, 1.9, 1.9))
    for x, y, z in ((-7.0, -8.0, 12), (7.0, -8.0, 12), (-10.5, 4.0, 11), (10.5, 4.0, 11), (0, 2.0, 16)):
        lampe(m, x, y, z, 20.6 - z - 1.2 if (x, y) != (0, 2.0) else 17.0, 1.2, 32, 1.5)
    m.point("mina", -6.0, 3.0, .3), m.point("four", 0, 5.0, .3), m.point("tablettes", -17.0, -2.0, .3)


# ================================================================================================ 3. souk des lentilles
AILES = [-30 + 10 * i for i in range(7)]


@unique("souk_des_lentilles", "Halle à sept petites coupoles de verre, une couleur par allée ; arcades ouvertes sur rue, salle du coffre au fond. On y marche.",
        marchable=True, avec=["souk_des_lentilles_etals"])
def souk(m):
    b = (-35.4, 35.4, -18, 19)
    sol_pave(m, -35.4, 35.4, -18, 19, .3, 5.0)
    arcs = [("a", x, 0, 8.4, 13.4, dict(fl=3.2)) for x in AILES]
    with m.cote(b, "S") as d:
        C.mur_perce(m, d, 0, 18.0, 1.6, arcs, col=True, briques=.04, assise=False)
        # un chapiteau d'un seul tenant par pilier : les retombées de deux arcs voisins ne laissent aucune ouverture noire
        for a_, c_ in [(x + 3.55, x + 6.45) for x in AILES[:-1]] + [(-35.3, -33.55), (33.55, 35.3)]:
            m.bx("StoneB", a_, -.42, 9.45, c_ - a_, 2.44, 1.7)
        for x in AILES:
            passage(m, f"arcade_{int(x)}", x, .8, .3, 0, 7.0, 10.0)
    for c, ouv in (("E", [("a", -6, 0, 8.4, 13.4, dict(fl=3.2))]), ("O", [("a", 6, 0, 8.4, 13.4, dict(fl=3.2))]), ("N", [("f", x, 9, 2.6, 4.6) for x in AILES])):
        with m.cote(b, c) as d:
            C.mur_perce(m, d if c == "N" else (-d + 1.6, d - 1.6), 0, 18.0, 1.6 if c != "N" else 1.4, ouv, col=True, briques=.05)
    # mur de la salle du fond, à porte en arc
    with m.a(0, 9.0):
        C.mur_perce(m, (-33.8, 33.8), 0, 17.2, 1.0, [("a", -22, 0, 7.6, 12.6, dict(fl=2.6)), ("a", 0, 0, 8.6, 13.0, dict(fl=3.0)), ("a", 22, 0, 7.6, 12.6, dict(fl=2.6))], col=True, briques=0, assise=False)
    passage(m, "salle_du_coffre", 0, 9.5, .3, 0, 7.0, 10.0)
    dalle_trouee(m, -35.0, 35.0, -17.6, 18.6, 17.2, 18.0, [(x, -4.0, 2.9) for x in AILES])
    C.corniche(m, b, 18.0)
    C.parapet(m, b, 18.4, 1.8, merlons=True)
    for i, x in enumerate(AILES):
        coque(m, x, -4.0, 18.0, 4.5, 4.4 + (1.6 if i == 3 else 0), f"G{i + 1}", .4, 14)
        with m.cote(b, "S"):
            C.auvent_raye(m, x - 4.0, x + 4.0, 17.0, 3.0, 1.4, ("Rouge", "Safran", "Safran", "Vert", "Turq", "Indigo", "Violet")[i] if i != 4 else "Indigo", "Cloth", 5)
    for x, y in ((-35.4, -18), (35.4, -18), (35.4, 19), (-35.4, 19)):
        sx, sy = (1 if x < 0 else -1), (1 if y < 0 else -1)
        m.tour("Wall", [(2.0, -3), (1.7, 22), (2.1, 22.4), (2.1, 23.4), (1.5, 23.6)], 12, x + sx * .9, y + sy * .9, 0)
        C.coupole(m, x + sx * .9, y + sy * .9, 23.4, 1.6, 1.6, "Turq", "Bleu", tambour=.3, n=8)
    for x in (-35.0, -25, -15, -5, 5, 15, 25, 35.0):
        if abs(x) < 34:
            C.lanterne(m, x, -18.0, 10.0, 1.1, lum=abs(x) == 5)
    m.point("devant", 0, -23, 0), m.point("salle_coffre", 0, 12.0, .3)


@partie("souk_des_lentilles_etals", "souk_des_lentilles", "Étals d'une couleur par allée, sacs, jarres, lampes et le coffre de ville dans la salle du fond.", UNIQUE, ())
def etals(m):
    for i, x in enumerate(AILES):
        c = f"G{i + 1}"
        t = ("Rouge", "Safran", "Safran", "Vert", "Turq", "Indigo", "Violet")[i]
        t = "Indigo" if t == "Turq" else t
        C.tapis(m, x, -6.0, .3, 4.6, 18.0, t, "Cloth")
        lampe(m, x, -4.0, 12.5, 6.0, 1.0, 22, 1.0) if i % 2 == 0 else lampe(m, x, -12.0, 12.0, 4.0, 1.0, 22, 1.0)
        # étal au fond de l'allée, adossé au mur de la salle
        if abs(x) > 4 and abs(abs(x) - 22) > 8:
            with m.a(x, 6.6, .3):
                m.bx("Wood", -3.4, -1.2, 0, 6.8, 2.4, 2.8), m.bx("WoodB", -3.6, -1.5, 2.8, 7.2, 3.0, .3), m.col((0, -.1, 1.6), (7.2, 3.0, 3.2))
                for k in range(4):
                    q = -2.6 + k * 1.75
                    m.tour("Paille", [(.55, 0), (.8, .7), (.72, .75), (.55, .7)], 8, q, -.3, 3.1)
                    m.tour(("Lentille", "Datte", "Safran", "Lentille")[(k + i) % 4], [(.66, .62), (.35, 1.0), (.04, 1.2)], 8, q, -.3, 3.1)
                m.bx(t, -3.5, -1.55, 1.2, 7.0, .1, 1.6)
        # colonnes de sacs et jarres entre deux allées
        if i < 6:
            xx = x + 5
            m.sac(xx, -7.0, .3, 1.3, "Lentille", cle="ClothB"), m.sac(xx + .2, -5.0, .3, 1.0, ("Datte", "Safran")[i % 2], cle="Cloth")
            C.jarre(m, xx, 1.0, .3, 1.1, ("Terre", "Turq", "Bleu")[i % 3], True)
    # salle du fond : le coffre de ville, les registres, deux râteliers
    with m.a(0, 15.4, .3):
        m.bx("Stone", -5.0, -2.4, 0, 10, 4.8, .7), m.col((0, 0, .35), (10, 4.8, .7))
        m.bx("Wood", -3.6, -1.7, .7, 7.2, 3.4, 3.2), m.col((0, 0, 2.9), (7.4, 3.6, 4.4))
        m.hexa("Wood", [(-3.6, -1.7, 3.9), (3.6, -1.7, 3.9), (3.6, 1.7, 3.9), (-3.6, 1.7, 3.9)], [(-3.5, -1.0, 5.0), (3.5, -1.0, 5.0), (3.5, 1.0, 5.0), (-3.5, 1.0, 5.0)])
        for x in (-3.3, -1.1, 1.1, 3.3):
            m.bx("Cuivre", x - .25, -1.85, .75, .5, 3.7, 3.25), m.bx("Cuivre", x - .25, -1.15, 3.95, .5, 2.3, 1.15)
        m.plaque("Or", [(-.6, 2.4), (0, 1.8), (.6, 2.4), (0, 3.4)], .2, Matrix.Translation((0, -1.95, 0)))
    for x in (-30, -18, 18, 30):
        with m.a(x, 17.4, .3):
            for z in (1.6, 4.2, 6.8):
                m.bx("WoodB", -3.2, -1.4, z, 6.4, 1.4, .25)
                for k in range(5):
                    C.jarre(m, -2.6 + k * 1.3, -.7, z + .25, .4, m.rng.choice(("Terre", "Turq", "Cuivre")))
            for s in (-3.2, 3.2):
                m.poutre("Wood", (s, -.7, 0), (s, -.7, 8.4), .35)
            m.col((0, -.7, 4.2), (6.8, 1.5, 8.4))
    m.table(-9.0, 13.5, 5.0, 2.4, 0, 3.0, .3, False), m.col((-9, 13.5, 1.8), (5.0, 2.4, 3.0)), m.balance(-9.8, 13.5, 3.3, .8), m.livre_compte(-7.8, 13.5, 3.3)
    lampe(m, 0, 13.0, 11.0, 5.0, 1.3, 30, 1.6)
    m.point("coffre", 0, 11.5, .3), m.point("marchand", -15.0, 2.0, .3), m.point("tresorier", -9.0, 11.2, .3)


# ================================================================================================ 4. caravansérail des Trois Soifs
COUR = (-27, 27, -17, 17)


@unique("caravanserail_cantelame", "Caravansérail des Trois Soifs : enceinte de 80 x 60, grande porte pour les bêtes, tours d'angle à coupoles. On y marche.",
        marchable=True, avec=["caravanserail_cantelame_galeries"])
def caravanserail(m):
    b = (-39, 39, -29, 29)
    fen = lambda xs: [("f", x, 7, 1.8, 4) for x in xs] + [("f", x, 18, 3.0, 5) for x in xs]
    with m.cote(b, "S") as d:
        C.mur_perce(m, (-d, -9.5), 0, 27, 1.4, fen((-32, -23, -15)), col=True, briques=.05)
        C.mur_perce(m, (9.5, d), 0, 27, 1.4, fen((15, 23, 32)), col=True, briques=.05)
    for c in "ENO":
        with m.cote(b, c) as d:
            xs = (-28, -14, 0, 14, 28) if c == "N" else (-16, 0, 16)
            C.mur_perce(m, d if c == "N" else (-d + 1.4, d - 1.4), 0, 27, 1.4, [("f", x, 18, 2.4, 4.4) for x in xs], col=True, briques=.06)
    C.corniche(m, b, 27.0, cotes="ENO")
    C.parapet(m, b, 27.4, 1.8, trous=[("S", -10, 10)])
    with m.cote(b, "S") as d:
        for s0, s1 in ((-d, -9.5), (9.5, d)):
            m.bx("StoneB", s0, -.3, 27.0, s1 - s0, .5, .45)
        # pavillon d'entrée : haut arc en saillie
        for s in (-1, 1):
            m.bx("Wall", s * 8.6 - 2.1, -2.6, -3, 4.2, 4.2, 32.6, g=.04), m.col((s * 8.6, -.5, 13.3), (4.2, 4.2, 32.6))
            m.bx("StoneB", s * 8.6 - 2.4, -2.9, 29.6, 4.8, 4.8, .5)
            C.coupole(m, s * 8.6, -.5, 30.0, 1.7, 1.6, "Turq", "Blanc", tambour=.3, n=8)
            C.lanterne(m, s * 8.6, -2.6, 12.0, 1.4)
        with m.a(0, -2.0):
            m.arc(-6.5, 6.5, 15.0, 3.6, cle="StoneB", mur="Wall", fleche=6.0, ep=1.3, s=.35, n=13)
            m.bx("Wall", -6.5, 0, 21.0, 13.0, 3.6, 7.6), m.bx("StoneB", -6.6, -.4, 28.4, 13.2, 4.2, .6)
            for i in range(9):
                x = -5.6 + i * 1.4
                m.plaque("Turq" if i % 2 else "Bleu", [(x - .65, 23.5), (x, 22.6), (x + .65, 23.5), (x, 24.4)], .2, Matrix.Translation((0, -.12, 0)))
        m.col((0, -.2, 24.8), (13, 3.6, 7.6))
        passage(m, "porte_des_betes", 0, 0, .3, 0, 12.0, 15.0)
        battants(m, 0, 2.0, 13.0, 15.0, "porte")
    sol_pave(m, -6.5, 6.5, -30.0, -17.0, .3, 4.3)
    for x in (-6.5, 6.5):                                    # murs du passage d'entrée
        m.bx("Wall", x - .5 + (.5 if x > 0 else -.5), -27.6, -3, 1.0, 10.6, 30), m.col((x + (.5 if x > 0 else -.5), -22.3, 12), (1.0, 10.6, 30))
    m.bx("Wood", -7.0, -26.4, 17.0, 14, 9.4, .8), m.col((0, -21.7, 17.4), (14, 9.4, .8))
    for y in (-25, -22, -19):
        m.poutre("Wood", (-6.5, y, 16.6), (6.5, y, 16.6), .7, .8)
    lampe(m, 0, -22, 12.5, 3.5, 1.3)
    for x, y in ((-39, -29), (39, -29), (39, 29), (-39, 29)):
        sx, sy = (1 if x < 0 else -1), (1 if y < 0 else -1)
        cx, cy = x + sx * 2.4, y + sy * 2.4
        m.tour("Wall", [(3.8, -3), (3.3, 29), (3.9, 29.6), (3.9, 31), (3.2, 31.2)], 14, cx, cy, 0), m.col_disque(3.6, -3, 31, cx, cy)
        C.coupole(m, cx, cy, 31.0, 3.0, 2.8, "Turq", "Bleu", tambour=.6, n=12)
    for x, c in ((-30, "Safran"), (27, "Indigo")):
        with m.cote(b, "S"):
            C.auvent_raye(m, x - 4, x + 4, 14.5, 3.0, 1.4, c, "Cloth", 6)
    m.point("devant", 0, -34, 0)


@partie("caravanserail_cantelame_galeries", "caravanserail_cantelame", "Cour à deux étages de galeries, deux escaliers, bassin, tableau des contrats, ballots.", UNIQUE, (1,))
def galeries(m):
    x0, x1, y0, y1 = COUR
    X0, X1, Y0, Y1 = -37.6, 37.6, -27.6, 27.6
    sol_pave(m, x0, x1, y0, y1, .3, 6.0)
    for a, c, d, e in ((X0, -6.5, Y0, y0), (6.5, X1, Y0, y0), (X0, X1, y1, Y1), (X0, x0, y0, y1), (x1, X1, y0, y1)):
        sol_pave(m, a, c, d, e, .3, 7.5)
    for z, h in ((0, 13.0), (13.0, 25.6)):
        for cote, (lg, o, rz, xs) in dict(S=(27, (0, y0), 180, 5), N=(27, (0, y1), 0, 5), E=(17, (x1, 0), -90, 3), O=(17, (x0, 0), 90, 3)).items():
            n = xs
            w = 2 * lg / n
            with m.a(o[0], o[1], 0, rz):
                for i in range(n + 1):
                    x = -lg + i * w
                    if cote in "EO" and i in (0, n):
                        continue                              # les piliers d'angle viennent des côtés nord et sud
                    m.bx("Stone", x - .75, -.75, z, 1.5, 1.5, h - z - 5.0, g=.02), m.col((x, 0, (z + h) / 2), (1.5, 1.5, h - z))
                    m.bx("StoneB", x - 1.0, -1.0, h - 5.2, 2.0, 2.0, .5)
                    m.bx("StoneB", x - .95, -.95, z + (.3 if z == 0 else 0), 1.9, 1.9, .7)
                with m.a(0, -.6):
                    for i in range(n):
                        a = -lg + i * w
                        m.arc(a + .75, a + w - .75, h - 5.0, 1.2, cle="StoneB", mur="Wall", fleche=3.6, ep=.8, s=.2, n=9)
                        m.bx("Wall", a - .75 if i == 0 and cote in "SN" else a, .02, h - 1.4, w + (.75 if (i in (0, n - 1) and cote in "SN") else 0), 1.16, 1.4)
                        for q in (a, a + w - .75):
                            m.bx("Wall", q, .02, h - 5.0, .75, 1.16, 3.6)
                if z > 0:
                    for i in range(n):
                        a = -lg + i * w
                        m.poutre("Wood", (a + .8, 0, z + 3.4), (a + w - .8, 0, z + 3.4), .4), m.col((a + w / 2, 0, z + 1.8), (w - 1.4, .4, 3.6))
                        for k in range(int(w / 1.3) - 1 if not m.lod else 0):
                            m.poutre("Wood", (a + 1.5 + k * 1.3, 0, z), (a + 1.5 + k * 1.3, 0, z + 3.3), .2)
    # planchers des galeries hautes et toit
    for z, cle in ((12.6, "Wood"), (25.6, "StoneD")):
        for a, c, d, e in ((X0, X1, Y0, y0), (X0, X1, y1, Y1), (X0, x0, y0, y1), (x1, X1, y0, y1)):
            if z < 20 and c - a < 12:                           # trémies des deux escaliers
                tx = (a + c) / 2
                for s0, s1, t0, t1 in ((a, tx - 2.6, d, e), (tx + 2.6, c, d, e), (tx - 2.6, tx + 2.6, d, -8.0 if tx < 0 else -12.5),
                                       (tx - 2.6, tx + 2.6, 12.5 if tx < 0 else 8.0, e)):
                    if s1 - s0 > .2 and t1 - t0 > .2:
                        m.bx(cle, s0, t0, z, s1 - s0, t1 - t0, .7), m.col(((s0 + s1) / 2, (t0 + t1) / 2, z + .35), (s1 - s0, t1 - t0, .7))
                continue
            m.bx(cle, a, d, z, c - a, e - d, .7), m.col(((a + c) / 2, (d + e) / 2, z + .35), (c - a, e - d, .7))
    C.escalier_gres(m, (-32.3, -8.0, .3), (-32.3, 12.5, 13.3), 5.0)
    C.escalier_gres(m, (32.3, 8.0, .3), (32.3, -12.5, 13.3), 5.0)
    # portes des chambres sur les murs du fond
    for z in (.3, 13.3):
        for o, rz, xs in (((0, Y1), 0, (-24, -12, 0, 12, 24)), ((X0, 0), 90, (-20, 20)), ((X1, 0), -90, (-20, 20)), ((0, Y0), 180, (-24, -14, 14, 24))):
            with m.a(o[0], o[1], 0, rz):
                for x in xs:
                    m.bx("Noir", x - 2.0, -.25, z, 4.0, .3, 8.0)
                    with m.a(0, -.25):
                        m.arc(x - 2.0, x + 2.0, z + 6.4, .3, cle="StoneB", mur="Wall", fleche=1.6, ep=.7, s=.15, n=7)
                    C.rideau(m, x - 1.9, x + 1.9, z, z + 7.6, -.5, m.rng.choice(("Indigo", "AccentB", "Safran", "Violet"))) if (x + z) % 3 > 1 else m.bx("Accent", x - 1.9, -.45, z, 3.8, .2, 7.4)
    # bassin
    for a, c, d, e in ((-7, 7, -6, -4.6), (-7, 7, 4.6, 6), (-7, -5.6, -4.6, 4.6), (5.6, 7, -4.6, 4.6)):
        m.bx("StoneB", a, d, .2, c - a, e - d, 2.0), m.col(((a + c) / 2, (d + e) / 2, 1.2), (c - a, e - d, 2.0))
        m.bx("Turq", a + .1, d - .06, 1.2, c - a - .2, e - d + .12, .5)
    m.bx("Eau", -5.6, -4.6, .3, 11.2, 9.2, 1.2), m.col((0, 0, .9), (11.2, 9.2, 1.2))
    m.tour("StoneB", [(1.4, .3), (.8, 1.2), (.6, 3.4), (2.0, 3.8), (2.1, 4.3), (.3, 4.4), (.2, 5.4)], 14, 0, 0, 0), m.col((0, 0, 2.8), (2.4, 2.4, 5.2))
    # tableau des contrats, près de l'entrée
    with m.a(-15.0, -13.0, .3, 180):
        for s in (-3.4, 3.4):
            m.poutre("Wood", (s, 0, 0), (s, 0, 8.4), .5)
        m.bx("WoodB", -3.2, -.2, 2.8, 6.4, .4, 4.8), m.col((0, 0, 4.2), (7.2, .6, 8.4))
        m.bx("Cuivre", -3.8, -.6, 7.9, 7.6, 1.2, .3)
        for i in range(8):
            x, z = -2.6 + (i % 4) * 1.45 + m.u(-.15, .15), 3.2 + (i // 4) * 2.1 + m.u(-.15, .15)
            m.bx("Papier", x, .2, z, 1.1, .08, 1.5, g=.03), m.bc("Cuivre", x + .55, .3, z + 1.4, .2, .12, .2)
    m.point("contrats", -15.0, -9.5, .3)
    # ballots, jarres, claies et perches
    for x, y in ((15, -12), (18, -11.5), (16.5, -12.2), (-19, 9), (21, 10)):
        m.caisse(x, y, .3, (2.6, 2.2, 2.0), m.u(0, 40))
    for x, y in ((23, -13), (24.5, -10.5), (-23, 13), (-24, -13), (12, 13)):
        C.jarre(m, x, y, .3, 1.2, "Terre", True)
    C.claie(m, -13, 12, .3), C.tapis(m, 14, 9, .32, 8, 6)
    for x, y in ((-20, -10), (20, 6), (0, 12)):
        m.lumiere(x, y, 9, 34, 1.0)
    for x, y in ((-14, -17.0), (14, -17.0), (-14, 17.0), (14, 17.0)):
        lampe(m, x, y + (1.4 if y < 0 else -1.4), 8.0, 1.0, .9, 20, .9)
    m.point("aubergiste", 10.0, -10.0, .3), m.point("bassin", 0, -9.0, .3), m.point("galerie", -20.0, 22.0, 13.3), m.point("galerie_sud", 20.0, -22.0, 13.3)


# ================================================================================================ 5. citerne aux marches
@unique("citerne_aux_marches", "Grand bassin élevé : escalier de façade, margelle à 11,2, quatorze marches redescendant vers l'eau ; les quatre du bas, plus claires, sont neuves.",
        marchable=True)
def citerne(m):
    Z, N, H, R = 11.2, 14, .8, .95
    ex, ey0, ey1 = 30.0, -14.0, 26.0
    ix, iy0, iy1 = 24.5, -10.0, 22.5
    ym = (iy0 + iy1) / 2
    # corps : quatre massifs sous la margelle
    for a, c, d, e in ((-ex, ex, ey0, iy0), (-ex, ex, iy1, ey1), (-ex, -ix, iy0, iy1), (ix, ex, iy0, iy1)):
        m.bx("Wall", a, d, -3, c - a, e - d, Z + 2.6, g=.03), m.col(((a + c) / 2, (d + e) / 2, (Z - 3.4) / 2), (c - a, e - d, Z + 2.6))
        m.bx("StoneB", a, d, Z - .4, c - a, e - d, .4), m.col(((a + c) / 2, (d + e) / 2, Z - .2), (c - a, e - d, .4))
    b = (-ex, ex, ey0, ey1)
    for c in "SENO":
        with m.cote(b, c) as d:
            for i in range(int(d / 4) + 1):
                x = lerp(-d + 1.4, d - 1.4, i / max(1, int(d / 4)))
                if c == "S" and abs(x) < 9:
                    continue
                m.bx("Stone", x - 1.1, -.8, -3, 2.2, .9, Z + 2.4, g=.03), m.col((x, -.35, Z / 2 - 1.8), (2.2, .9, Z + 2.4))
                m.bx("StoneB", x - 1.35, -1.0, Z - .9, 2.7, 1.1, .5)
            m.appareil(-d, d, 1.0, Z - 1.2, [(-9, 9, 0, 12)] if c == "S" else [], .2, h=.9)
        C.corniche(m, b, Z - 1.6, cotes=c)
    C.parapet(m, b, Z, 2.0, trous=[("S", -6.5, 6.5)], merlons=True)
    # escalier de façade : 14 marches
    C.escalier_gres(m, (0, -26.0, 0), (0, -14.0, Z), 12.0, N)
    for s in (-1, 1):
        for i in range(4):
            y0_, y1_ = -26 + i * 3, -23 + i * 3
            h = Z * (i + 1) / 4
            m.bx("Wall", s * 7.2 - 1.2, y0_, -3, 2.4, 3.0, h + 4.0), m.col((s * 7.2, (y0_ + y1_) / 2, (h - 2) / 2), (2.4, 3.0, h + 4.0))
            m.bx("StoneB", s * 7.2 - 1.45, y0_, h + 1.0, 2.9, 3.0, .45)
        C.jarre(m, s * 10.0, -24.5, 0, 1.5, "Turq", True)
        C.sable(m, s * 20, -14.8, 6.0, 2.2)
    # marches vers l'eau, en anneaux ; les quatre du bas sont neuves
    for i in range(N):
        z = Z - H * (i + 1)
        a, c, d, e = -ix + R * i, ix - R * i, iy0 + R * i, iy1 - R * i
        cle = "StoneB" if i >= N - 4 else ("Stone", "StoneD")[i % 2]
        for p, q, r_, s_ in ((a, c, d, d + R), (a, c, e - R, e), (a, a + R, d + R, e - R), (c - R, c, d + R, e - R)):
            m.bx("StoneC" if i < N - 4 else "StoneD", p, r_, -3, q - p, s_ - r_, z + 2.75)
            m.bx(cle, p, r_, z - .25, q - p, s_ - r_, .25)
            m.col(((p + q) / 2, (r_ + s_) / 2, (z - 3) / 2), (q - p, s_ - r_, z + 3))
    a, c, d, e = -ix + R * N, ix - R * N, iy0 + R * N, iy1 - R * N
    m.bx("StoneC", a, d, -3, c - a, e - d, 2.4), m.col((0, ym, -1.8), (c - a, e - d, 2.4))
    m.bx("Eau", a, d, -.6, c - a, e - d, 1.0)
    # échelle de crue et kiosques d'angle
    m.bx("StoneB", -.6, iy1 - .9, 0, 1.2, .9, Z), m.col((0, iy1 - .45, Z / 2), (1.2, .9, Z))
    for i in range(14):
        m.bx("Turq" if i < 10 else "Blanc", -.7, iy1 - 1.0, .7 + i * .72, 1.4, .12, .3)
    for x, y in ((-29.5, -13.4), (29.5, -13.4), (-29.5, 25.4), (29.5, 25.4)):
        m.tour("StoneB", [(1.8, Z), (1.8, Z + .5), (1.45, Z + .7), (1.45, Z + 2.7), (1.75, Z + 2.9)], 12, x, y, 0), m.col_disque(1.6, Z, Z + 4.4, x, y)
        C.coupole(m, x, y, Z + 2.7, 1.45, 1.4, "Turq", "Blanc", tambour=0, pointe=False, n=12)
    for x, y in ((-28, 4), (28, 8), (-10, 24)):
        C.jarre(m, x, y, Z, 1.1, "Terre", True)
    for x in (-6.8, 6.8):
        m.cyl("Cuivre", (x, -13.4, Z), (x, -13.4, Z + 5.4), .2, n=6), m.tour("Glow", [(.2, 0), (.6, .5), (.45, 1.1), (.1, 1.3)], 8, x, -13.4, Z + 5.4)
        m.tour("Cuivre", [(.75, 1.15), (.08, 1.6)], 8, x, -13.4, Z + 5.4), m.lumiere(x, -13.4, Z + 6, 22, 1.0), m.col((x, -13.4, Z + 3), (.5, .5, 6))
    m.point("devant", 0, -29, 0), m.point("margelle", -28.0, 12.0, Z), m.point("bord_eau", 0, d - .4, Z - H * N), m.point("eau", 0, ym, .4)


# ================================================================================================ 6. forge du Demi-Jour
@unique("forge_cantelame", "Forge du Demi-Jour : atelier à demi sous le sable, voûtes basses, grande baie de forge ouverte (foyer, enclume), double cheminée.", marchable=True)
def forge(m):
    b = (-18, 18, -3, 14)
    C.bloc(m, b, 0, 15.0, dict(S=[("p", -11.5, 0, 6.6, 11.3, dict(cle="Accent")), ("f", 11.5, 4.5, 3.4, 4.4)], E=[("f", 0, 8, 2.4, 3.2)], O=[("f", 0, 8, 2.4, 3.2)], N=[]), briques=.2)
    C.corniche(m, b, 15.0)
    C.parapet(m, b, 15.4, 1.2, merlons=False)
    for x in (-10.0, 4.0):
        C.coupole(m, x, 6.5, 15.0, 6.2, 4.0, "WallB", "Turq", tambour=.8, pointe=True, n=14)
    # la grande baie de forge : voûte en avant de la façade
    for x in (-5.0, 7.0, 17.0):
        m.bx("Stone", x - 1.1, -16, -3, 2.2, 2.6, 12.6, g=.04), m.col((x, -14.7, 3.3), (2.2, 2.6, 12.6))
        m.bx("StoneB", x - 1.3, -16.2, 9.4, 2.6, 3.0, .5)
    with m.a(0, -15.8):
        for a, c in ((-3.9, 5.9), (8.1, 15.9)):
            m.arc(a, c, 9.8, 2.0, cle="StoneB", mur="Wall", fleche=3.4, ep=.9, s=.25)
            m.bx("Wall", a - .6, .02, 13.2, c - a + 1.2, 1.96, 1.4)
            for q in (a - 1.0, c):
                m.bx("Wall", q, .02, 9.8, 1.0, 1.96, 3.4)
    m.bx("StoneB", -6.4, -16.3, 14.6, 24.8, 3.0, .5)
    passage(m, "forge", 1.0, -15.0, .2, 0, 7.0, 9.6)
    m.bx("Wood", -6.0, -13.8, 14.6, 24, 10.8, .5), m.col((6, -8.4, 14.85), (24, 10.8, .5))
    for x in (-3.0, 2.0, 7.0, 12.0, 16.0):
        m.poutre("Wood", (x, -14.2, 14.3), (x, -3.0, 14.3), .7, .7)
    for x in (-5.6, 17.6):
        m.bx("Wall", x - .5, -13.6, -3, 1.0, 10.6, 17.8), m.col((x, -8.3, 5.9), (1.0, 10.6, 17.8))
    sol_pave(m, -6.0, 18.0, -16.0, -3.0, .2, 4.0)
    # foyer, hotte, enclume, trempe, râtelier
    m.bx("Stone", 9.0, -7.4, .2, 6.6, 3.8, 3.0, g=.03), m.bx("StoneB", 8.7, -7.7, 3.2, 7.2, 4.4, .45), m.col((12.3, -5.5, 2.0), (7.2, 4.4, 3.7))
    for i in range(16):
        m.pierre("Glow" if i % 3 else "Charbon", (m.u(10, 14.5), m.u(-6.8, -4.4), 3.8), (.7, .65, .5), m.u(0, 90))
    for i in range(3):
        m.flamme(m.u(11, 13), m.u(-6, -5), 3.8, m.u(1.0, 1.8), .35)
    m.lumiere(12.0, -7.5, 6.0, 30, 2.4, (255, 130, 55))
    m.hexa("Cuivre", [(8.6, -7.8, 8.6), (15.6, -7.8, 8.6), (15.6, -3.0, 8.6), (8.6, -3.0, 8.6)], [(10.8, -5.6, 12.6), (13.4, -5.6, 12.6), (13.4, -3.0, 12.6), (10.8, -3.0, 12.6)])
    m.col((12.1, -5.4, 10.6), (7.0, 4.8, 4.0))
    with m.a(4.0, -7.0, .2):
        m.tour("Wood", [(1.25, 0), (1.05, 1.7), (1.1, 1.9)], 10)
        m.bx("Noir", -.6, -.5, 1.9, 1.2, 1.0, .7), m.bx("Noir", -1.2, -.6, 2.6, 2.4, 1.2, .7)
        m.hexa("Noir", [(1.2, -.45, 2.8), (2.7, -.05, 3.05), (2.7, .05, 3.05), (1.2, .45, 2.8)], [(1.2, -.45, 3.3), (2.7, -.05, 3.2), (2.7, .05, 3.2), (1.2, .45, 3.3)])
        m.bc("Glow", -.3, 0, 3.4, 1.5, .3, .16), m.col((0, 0, 1.7), (2.8, 2.0, 3.4))
    m.tonneau(1.0, -5.0, .2, 1.3, 2.6), m.bx("Eau", .2, -5.8, 2.6, 1.6, 1.6, .2)
    with m.a(-2.0, -3.0, .2):
        m.bx("WoodB", -3.0, -.35, 4.0, 6.0, .35, 4.6), m.col((0, -.2, 6.3), (6.0, .5, 4.6))
        for i in range(7):
            x = -2.4 + i * .8
            m.poutre("Wood", (x, -.6, 8.2), (x, -.6, 6.0 - .3 * (i % 3)), .16), m.bc("Noir" if i % 2 else "Cuivre", x, -.6, 5.8 - .3 * (i % 3), .7, .35, .45)
        m.poutre("Cuivre", (-2.8, -.5, 8.4), (2.8, -.5, 8.4), .18)
    m.table(15.0, -11.5, 4.6, 2.2, 90, 3.0, .2, False), m.col((15, -11.5, 1.7), (2.2, 4.6, 3.0))
    for k in range(4):
        m.anneau("Cuivre", (15.0, -13.0 + k * 1.1, 3.35), .55, .12, 10, 4)
    lampe(m, -1.0, -10, 9.5, 3.8)
    # double cheminée
    for x, h in ((10.0, 30.0), (15.0, 27.0)):
        m.tour("Stone", [(2.3, 12), (1.8, h - 2.4), (2.3, h - 2.0), (2.3, h - .6), (1.5, h - .4), (1.5, h)], 12, x, -.5 + (x - 10) * .5, 0)
        m.tour("Cuivre", [(2.02, h - 6), (2.14, h - 5.6), (2.0, h - 5.2)], 12, x, -.5 + (x - 10) * .5, 0)
        m.col((x, -.5 + (x - 10) * .5, (15 + h) / 2), (3.6, 3.6, h - 15))
    # sable amoncelé contre les murs : la forge est à demi enterrée
    for x, y, rx, h, ap in ((-18, 5, 2.2, 7.5, 4.0), (18, 7, 2.0, 6.5, 3.5), (-7, 14.5, 10, 8.0, .25), (8, 14.5, 9, 6.0, .27)):
        j = [m.u(.8, 1.2) for _ in range(14)]
        with m.a(x, y, 0, 0, Matrix.Diagonal((1, ap, 1, 1))):
            m.tour("Sable", [(rx, -3), (rx * .92, h * .2), (rx * .6, h * .7), (rx * .25, h * .95), (.05, h)], 14, module=lambda a, t, q: lerp(j[int(a / TAU * 14 + .5) % 14], 1, t * .7))
        for f, hh in ((.82, .3), (.55, .65), (.28, .9)):
            m.col((x, y, h * hh / 2 - 1.5), (2 * rx * f, 2 * rx * f * ap, h * hh + 3))
    with m.cote(b, "S"):
        C.linteau_grave(m, -11.5, 11.8, 5.0), C.lanterne(m, -6.6, 0, 9.0)
    C.jarre(m, -16.6, -5.0, 0, 1.0, "Terre", True), m.buches(-4.0, -13.0, 3.0, 2.0, 2.0, 0)
    m.point("devant", 0, -21, 0), m.point("forgeron", 4.0, -10.0, .2)


# ================================================================================================ 7. la maison de la huitième heure
@unique("maison_de_la_huitieme_heure", "Façade haute sans aucune fenêtre, porte sans poignée ; au-dessus, un demi-cadran gravé de huit traits.")
def huitieme(m):
    b = (-15, 15, -13, 13)
    C.bloc(m, b, 0, 30.0, dict(S=[("p", 0, 0, 7.4, 13.0, dict(fl=2.6, cle="Noir", vantail=False))]), briques=.025)
    # vantail livré à part : une dalle de cèdre lisse, sans poignée ni anneau
    f = m.nom + "_porte"
    m.portes.append(dict(nom="porte", position=[0, -13, 0], largeur=7.1, hauteur=10.3, vantail=f + ".glb", pivot=[-3.45, -12.5, .05], rot_z=0, sens=1))
    m.vantaux[f] = (7.05, 10.3, "Wood", -1, "lisse")
    C.parapet(m, b, 30.0, 1.6, merlons=False)
    with m.cote(b, "S"):
        for i, (w, z) in enumerate(((12.0, -0.0), (9.6, .9))):
            m.bx("StoneB", -w / 2, -1.6 + i * .7, -3, w, 1.6 - i * .7, 3.2 + z * .4)
        m.col((0, -.8, -1.3), (12, 1.6, 3.0))
        for s in (-1, 1):
            m.bx("Stone", s * 6.4 - 1.1, -1.2, -3, 2.2, 1.4, 33.5, g=.02), m.col((s * 6.4, -.5, 15.0), (2.2, 1.4, 31))
            m.tour("StoneB", [(1.5, 0), (1.2, .6), (.1, 2.6)], 8, s * 6.4, -.5, 30.5)
        cz, R = 17.4, 4.6
        m.plaque("StoneB", [(R * 1.12 * math.cos(math.pi * i / 16), cz + R * 1.12 * math.sin(math.pi * i / 16)) for i in range(17)], .5, Matrix.Translation((0, -.15, 0)))
        for i in range(8):
            a = math.pi * (i + .5) / 8
            c, s = math.cos(a), math.sin(a)
            cle = "Cuivre" if i != 7 else "Or"
            m.poutre(cle, (c * .9, -.5, cz + s * .9), (c * R * .92, -.5, cz + s * R * .92), .3, .2, haut=(0, 1, 0))
            m.bc(cle, c * R, -.45, cz + s * R, .45, .3, .45)
        m.tour("Cuivre", [(.7, -.3), (.5, .2), (.05, .5)], 10, 0, -.45, cz, m=Matrix.Rotation(math.pi / 2, 4, "X"))
        m.bx("StoneB", -6.6, -.9, cz - .6, 13.2, 1.0, .55)
        C.traits(m, -12.6, -8.4, 3, 26, [], 9), C.traits(m, 8.4, 12.6, 3, 26, [], 9)
        C.sable(m, -12, -.4, 4.0, 1.5), C.sable(m, 10, -.4, 3.0, .9)
    # attique aveugle et aiguille
    h = (-8, 8, -8, 8)
    C.bloc(m, h, 30.0, 35.0, {}, assise=False, briques=0, cle="Ocre")
    C.corniche(m, b, 29.6)
    C.coupole(m, 0, 0, 35.0, 5.2, 3.0, "Bleu", "Noir", tambour=.3, pointe=False, n=12)
    m.plaque("Cuivre", [(-.6, 38.0), (.6, 38.0), (.08, 40.5), (-.08, 40.5)], .3)
    m.point("devant", 0, -18, 0), m.point("porte_fermee", 0, -14.5, 0)


# ================================================================================================ 8. porte du pont
@unique("porte_du_pont", "Porte de la ville : deux tours, passage de 18, chaîne du péage d'eau relevée, poste de garde dans la tour est.", marchable=True)
def porte_pont(m):
    for s in (-1, 1):
        b = (9, 23, -11, 11) if s > 0 else (-23, -9, -11, 11)
        C.bloc(m, b, 0, 33.0, dict(S=[("f", 0, 11, 1.4, 4), ("f", 0, 22, 2.6, 4.6)],
                                  N=[("f", 0, 8, 2.6, 4.4), ("f", 0, 22, 2.6, 4.6)], **{("E" if s > 0 else "O"): [("f", 0, 22, 2.4, 4)]}), t=1.4, briques=.08)
        C.corniche(m, b, 33.0)
        for i in range(5):
            for y, q in ((-11, -1), (11, 1)):
                x = lerp(b[0] + 1.2, b[1] - 1.2, i / 4)
                m.poutre("StoneB", (x, y - q * .2, 31.0), (x, y + q * 1.0, 33.3), .8, .8)
        C.parapet(m, (b[0] - .8, b[1] + .8, -12, 12), 33.4, 2.8)
        m.bx("StoneD", b[0] - .7, -11.9, 33.0, b[1] - b[0] + 1.4, 23.8, .5)
        cx = (b[0] + b[1]) / 2
        C.coupole(m, cx, 0, 33.4, 5.4, 5.0, "Turq", "Bleu", tambour=2.0, fenetres=True, n=16)
        m.ruban((cx, 0, 43.0), (s, -.2, 0), 6.0, 1.2, "Safran")
        with m.a(cx, -11):
            C.lanterne(m, -s * 3.0, 0, 9.0, 1.4)
            C.sable(m, s * 4.5, -.4, 3.5, 1.3)
    # la courtine au-dessus du passage
    for y, rz in ((-8, 0), (8, 180)):
        with m.a(0, y, 0, rz):
            m.arc(-9, 9, 15.0, 2.2, cle="StoneB", mur="Wall", fleche=7.0, ep=1.6, s=.4, n=15)
            m.bx("Wall", -9, 0, 22.0, 18, 2.2, 7.0), m.bx("StoneB", -9, -.4, 28.6, 18, 2.6, .5)
            for i in range(11):
                x = -7.5 + i * 1.5
                m.plaque("Turq" if i % 2 else "Bleu", [(x - .7, 25.5), (x, 24.6), (x + .7, 25.5), (x, 26.4)], .2, Matrix.Translation((0, -.12, 0)))
            for x in (-4.5, 4.5):
                m.bx("Noir", x - .6, -.15, 26.8, 1.2, .2, 1.5)
    m.bx("Wood", -9, -5.8, 27.0, 18, 11.6, 2.1), m.col((0, 0, 25.6), (18, 16, 7.0))
    for y in (-4.5, -1.5, 1.5, 4.5):
        m.poutre("Wood", (-9, y, 26.6), (9, y, 26.6), .8, 1.0)
    C.parapet(m, (-9, 9, -8, 8), 29.1, 2.2, trous=[("E", -9, 9), ("O", -9, 9)])
    lampe(m, 0, 0, 16.0, 9.5, 1.8, 36, 1.6)
    sol_pave(m, -9, 9, -11, 11, .25, 4.5)
    passage(m, "passage", 0, -9.0, .25, 0, 18.0, 14.0)
    # chaîne du péage : relevée, elle pend au-dessus des têtes
    pts = [Vector((lerp(-9, 9, i / 22), -10.4, 15.0 - 3.6 * math.sin(math.pi * i / 22))) for i in range(23)]
    for i in range(22):
        a, c = pts[i], pts[i + 1]
        o = (a + c) / 2
        ang = math.atan2(c.z - a.z, c.x - a.x)
        with m.a(o.x, o.y, o.z, 0, Matrix.Rotation(-ang, 4, "Y")):
            m.anneau("Noir", (0, 0, 0), .52, .13, 8, 4, "Y" if i % 2 else "Z")
    for s in (-1, 1):
        m.tour("Cuivre", [(.9, 0), (.7, .5), (.5, .6)], 10, s * 9.0, -10.4, 15.0, m=Matrix.Rotation(-s * math.pi / 2, 4, "Y"))
    # guérite et balance à eau du garde
    with m.a(12.0, -13.0):
        m.table(0, 0, 4.0, 2.2, 0, 3.0, 0, False), m.col((0, 0, 1.6), (4.0, 2.2, 3.2)), m.balance(-.8, 0, 3.1, 1.0), m.livre_compte(1.1, 0, 3.1)
    for x, y in ((-12, -12.6), (-15, -12.9), (-13.4, -14.4)):
        C.jarre(m, x, y, 0, 1.1, "Terre", True)
    m.point("garde", 12.0, -16.0, 0), m.point("peage", 0, -13.0, .25), m.point("devant", 0, -20, 0), m.point("derriere", 0, 16, 0)


# ================================================================================================ vantail lisse, export, planche
_vantail = B.vantail


def vantail(m, w, h, cle, gond, style):
    if style != "lisse":
        return _vantail(m, w, h, cle, gond, style)
    for i in range(6):
        m.bx(cle, i * w / 6 + .01, -.2, .02, w / 6 - .02, .4, h - .02)
    for z in (.4, h - .8):
        m.bx("Noir", .1, -.26, z, w - .2, .52, .4)
    m.col((w / 2, 0, h / 2), (w, .4, h))


B.vantail = vantail

T = "tour_de_midi"
A = "atelier_mina"
S, SE = "souk_des_lentilles", "souk_des_lentilles_etals"
K, KG = "caravanserail_cantelame", "caravanserail_cantelame_galeries"
V = C.vue
CASES = [
    V([T, T + "_sommet"], (-150, -270, 90), (0, 0, 82), 48, ((3, -20, 0),)),                                                             # 0
    V([T, T + "_sommet", T + "_interieur"], (9.5, -9.5, 17), (-4, 9, 7), 17, ((8.0, 0, 6.0),), 2.3, ouvrir=(T,)),                       # 1
    V([A], (-52, -84, 40), (0, 0, 16), 45, ((0, -24, 0),)),                                                               # 2
    V([A, A + "_interieur"], (13, -14, 12), (-4, 8, 6), 17, ((3, -2, .3),), .7),                                          # 3
    V([S, SE], (-46, -90, 46), (0, 0, 10), 45, ((0, -24, 0),)),                                                           # 4
    V([S, SE], (-32, -14.5, 9), (6, 2, 5), 18, ((-18, -6, .3), (-6, -9, .3)), .9),                                        # 5
    V([K, KG], (-72, -112, 76), (0, 0, 8), 45, ((0, -36, 0),)),                                                           # 6
    V([K, KG], (24, -15, 20), (-14, 8, 8), 18, ((-6, -4, .3), (-20, 22, 13.3)), .3),                                      # 7
    V(["citerne_aux_marches"], (-46, -66, 48), (0, -1, 4), 40, ((0, -29, 0), (-10, -12, 11.2), (0, -1.5, .5))),           # 8
    V(["forge_cantelame"], (-30, -66, 28), (2, 0, 10), 45, ((-2, -18, 0),), .2),                                          # 9
    V(["maison_de_la_huitieme_heure"], (-22, -70, 16), (0, 0, 19), 45, ((3, -18, 0),)),                                   # 10
    V(["porte_du_pont"], (-34, -76, 24), (0, 0, 19), 40, ((0, -15, 0), (4, -2, .25))),                                    # 11
]

if __name__ == "__main__":
    if "--planche" in ARGS:
        C.planche(CASES, os.path.join(C.RACINE, "art", "preview", "carte", "cantelame_lot2.png"))
    else:
        C.produire(MODELES, ARGS[ARGS.index("--only") + 1].split(",") if "--only" in ARGS else None)
