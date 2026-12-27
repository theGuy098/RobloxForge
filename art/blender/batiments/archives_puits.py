"""Archives Ensablées : le Grand Puits (anneaux, rampes, ponts, sablier géant, coupole)."""
from archives_base import *  # noqa: F401,F403
from archives_base import D, Matrix, Vector, TAU, math, noise, piece, plan
from archives_structure import moucharabieh, applique  # noqa: F401

RP, RG, RL = plan.RP, plan.RG, plan.RL
DA = TAU / 48          # demi-angle d'un tronçon de 15 degrés


def pol(r, a, z=0.0):
    return (r * math.cos(a), r * math.sin(a), z)


def secteur(k, m, r0, r1, z, n=4, vers=(0, 0, 1), z1=None, a0=-DA, a1=DA):
    """Portion de couronne ; z1 = hauteur au bout a1 (rampe)."""
    z1 = z if z1 is None else z1
    nappe(k, m, lambda u, v: pol(r0 + (r1 - r0) * v, a0 + (a1 - a0) * u, z + (z1 - z) * u), n, 1, vers)


def rive(k, m, r, z0, z1, n=4, dedans=True, dz=0.0, a0=-DA, a1=DA):
    nappe(k, m, lambda u, v: pol(r, a0 + (a1 - a0) * u, z0 + (z1 - z0) * v + dz * u), n, 1, (-1, 0, 0) if dedans else (1, 0, 0))


@piece("puits")
def puits_haut(k, h=63, v=0):
    """Rayonnages courbes au-dessus du mur bas du puits ; h = hauteur jusqu'à la galerie suivante."""
    n = 3 if h < 80 else 4
    he = h / n
    r = k.rng
    for j in range(n):
        z = j * he
        tex = "RayonT" if (j + v) % 3 == 0 else "RayonR"
        nappe(k, tex, lambda u, w: pol(RP + 1, -DA + 2 * DA * u, z + 1 + (he - 2) * w), 4, 1, (-1, 0, 0))
        secteur(k, "GresLisse", RP - 8, RP + 1, z + 1.4)
        secteur(k, "GresLisse", RP - 8, RP + 1, z - .2, vers=(0, 0, -1))
        rive(k, "GresLisse", RP - 8, z - .2, z + 1.4)
        D.tube(k, "Cuivre", [pol(RP - 7.4, -DA + 2 * DA * i / 4, z + 4.8) for i in range(5)], .24, 5, bouts=False)
        for i in range(8):
            a = -DA + 2 * DA * (i + .5) / 8
            D.tube(k, "Cuivre", [pol(RP - 7.4, a, z + 1.4), pol(RP - 7.4, a, z + 4.8)], .17, 4, bouts=False)
        for a in (-DA * .5, 0, DA * .5):
            m = Matrix.Rotation(a, 4, "Z")
            bloc(k, "GresLisse", RP - 4, RP + 1.4, -.9, .9, z, z + he, .15, m)
            D.tube(k, "Cuivre", [m @ Vector((RP - 1, 0, z - 6)), m @ Vector((RP - 5, 0, z - 3.6)), m @ Vector((RP - 7, 0, z - .4))], .5, 5)
        for _ in range(2):
            a = r.uniform(-DA * .85, DA * .85)
            for q in range(4):
                p = Vector(pol(RP, a + q * .0065, z + 2.8 + (1.6 if q == 3 else 0)))
                d = Vector((-1, 0, 0))
                D.tube(k, "Papier", [p, p + d * r.uniform(4, 6.5)], .8, 7)
    x = r.uniform(-DA * .6, DA * .6)
    for s in (-.006, .006):
        D.tube(k, "Cuivre", [pol(RP - 8.6, x + s, 2), pol(RP - 5, x + s, h - 3)], .3, 5)
    for i in range(int(h / 3) - 1):
        t = (i + .5) / (h / 3 - 1)
        D.tube(k, "Cuivre", [pol(RP - 8.6 + 3.6 * t, x - .006, 2 + (h - 5) * t), pol(RP - 8.6 + 3.6 * t, x + .006, 2 + (h - 5) * t)], .2, 4)


@piece("puits")
def puits_nervure(k, h=104):
    """Pile engagée entre deux tronçons, demi-sablier et lanterne."""
    m = TR(RP - 2, 0, 0)
    f = D.cannelures(16, .05)
    zc = 26
    tour(k, "GresLisse", [(9, 0), (9, 2.4), (8, 3), (7.6, 5), (6, 12), (3.4, zc - 3)], 18, m, f)
    tour(k, "Cuivre", [(3.2, zc - 3.4), (4.4, zc - 3.2), (4.4, zc - 2.2), (2.8, zc - 1.8)], 16, m)
    tour(k, "Ambre", [(2.5, zc - 1.9), (2.7, zc - 1), (1, zc), (2.7, zc + 1), (2.5, zc + 1.9)], 12, m)
    tour(k, "Cuivre", [(2.8, zc + 1.8), (4.4, zc + 2.2), (4.4, zc + 3.2), (3.2, zc + 3.4)], 16, m)
    tour(k, "GresLisse", [(3.4, zc + 3), (4.2, zc + 18), (5.4, h * .7), (8.6, h - 12), (10, h - 5), (12, h - 1)], 18, m, f)
    lampe(k, RP - 12, 0, zc, 54, 1.0)
    k.col((RP - 2, 0, h / 2), (14, 13, h))


@piece("puits")
def puits_galerie(k, garde=1):
    """Galerie en anneau : dalles, bande de faïence, encorbellement de trois rangs, garde-corps ajouré."""
    secteur(k, "Dalle", RG + 5, RP, 0)
    secteur(k, "Faience", RG + 1.6, RG + 5, 0.0)
    secteur(k, "GresLisse", RG, RG + 1.6, 0)
    rive(k, "GresLisse", RG, -3, 0)
    secteur(k, "GresSombre", RG, RP, -3, vers=(0, 0, -1))
    rive(k, "Cuivre", RG - .15, -2.2, -.9)
    for i in range(3):
        a = -DA + 2 * DA * (i + .5) / 3
        m = Matrix.Rotation(a, 4, "Z")
        for q, (x0, z0) in enumerate(((RG + 2, -6), (RG + 10, -9), (RG + 19, -12.5))):
            bloc(k, "GresLisse", x0, RP, -2.2 + q * .35, 2.2 - q * .35, z0, z0 + 3.2, .3, m)
    if garde:
        for i in range(7):
            a = -DA + 2 * DA * (i + .5) / 7
            tour(k, "GresLisse", [(.9, 0), (.9, .5), (.32, 1.9), (.32, 2.1), (.9, 3.5), (.9, 3.9)], 8, TR(*pol(RG + 1, a)))
        D.tube(k, "Cuivre", [pol(RG + 1, -DA + 2 * DA * i / 4, 4.3) for i in range(5)], .55, 6)
        k.col((RG + .8, 0, 2.4), (1.8, 2 * RG * math.tan(DA) + .8, 4.8))
    k.col(((RG + RP) / 2 + 1, 0, -2), (RP - RG + 2, 2 * RP * math.tan(DA) + .6, 4))


@piece("puits")
def puits_palier(k):
    """Palier sur la voie des rampes."""
    secteur(k, "Dalle", RL + 1.6, RG, 0)
    secteur(k, "Faience", RL, RL + 1.6, 0)
    secteur(k, "GresSombre", RL, RG, -3, vers=(0, 0, -1))
    rive(k, "GresLisse", RL, -3, 0)
    rive(k, "GresLisse", RG + .1, -3, 0, dedans=False)
    _garde_rampe(k, RL + 1, 0, 0)
    for a in (-DA, DA):
        face(k, "GresLisse", [pol(RL, a, 0), pol(RG, a, 0), pol(RG, a, -3), pol(RL, a, -3)], (0, a, 0))
    _console(k)
    c = (RL + RG) / 2
    k.col((c, 0, -2), (RG - RL + 1, 2 * RG * math.tan(DA) + .6, 4))


def _console(k, z0=-3, z1=-3):
    for s in (-.5, .5):
        a, z = s * DA * 1.2, z0 + (z1 - z0) * (s * .6 + .5)
        m = Matrix.Rotation(a, 4, "Z")
        D.tube(k, "Cuivre", [m @ Vector(p) for p in ((RG + 4, 0, z - 26), (RG - 6, 0, z - 20), (RL + 8, 0, z - 9), (RL + 2, 0, z))], lambda t: 1.3 - .5 * t, 8)
        D.tube(k, "Cuivre", [m @ Vector(p) for p in ((RG + 2, 0, z - .6), (RL + 2, 0, z - .6))], .8, 6)
        bille(k, "Cuivre", tuple(m @ Vector((RL + 1.6, 0, z - 1.4))), 1.4, 10)


def _garde_rampe(k, r, z0, z1):
    n = 7
    for i in range(n):
        t = (i + .5) / n
        tour(k, "Cuivre", [(.34, 0), (.22, .4), (.22, 3.6), (.34, 4)], 6, TR(*pol(r, -DA + 2 * DA * t, z0 + (z1 - z0) * t)))
    for h in (2, 4.2):
        D.tube(k, "Cuivre", [pol(r, -DA + 2 * DA * i / 4, z0 + (z1 - z0) * i / 4 + h) for i in range(5)], .42 if h > 3 else .22, 6)
    L = 2 * r * math.sin(DA)
    p = math.atan2(z1 - z0, L)
    k.col((r, 0, (z0 + z1) / 2 + 2.6), (1.4, L / math.cos(p) + .5, 5.2), 0.0, p)


@piece("puits")
def puits_rampe(k, sens=1, drop=26):
    """Tronçon de rampe tournante : 26 marches ; sens = 1 descend vers les angles croissants."""
    z0, z1 = (0, -drop) if sens > 0 else (-drop, 0)
    for i in range(drop):
        u0, u1 = i / drop, (i + 1) / drop
        z = z0 - i if sens > 0 else z0 + i + 1
        a0, a1 = -DA + 2 * DA * u0, -DA + 2 * DA * u1
        nappe(k, "GresLisse", lambda u, v: pol(RL + (RG - RL) * v, a0 + (a1 - a0) * u, z), 1, 1, (0, 0, 1))
        ab, zb = (a1, z - 1) if sens > 0 else (a0, z - 1)
        face(k, "Gres", [pol(RL, ab, z), pol(RG, ab, z), pol(RG, ab, zb), pol(RL, ab, zb)], (0, sens, 0))
    ep = 4.5
    secteur(k, "GresSombre", RL, RG, z0 - ep, 4, (0, 0, -1), z1 - ep)
    for r_, d in ((RL, True), (RG, False)):
        nappe(k, "GresLisse", lambda u, v: pol(r_, -DA + 2 * DA * u, z0 + (z1 - z0) * u - ep + (ep + 1.2) * v), 4, 1, (-1, 0, 0) if d else (1, 0, 0))
    secteur(k, "GresLisse", RL - .1, RL + 1.6, z0 + 1.2, 4, (0, 0, 1), z1 + 1.2)
    secteur(k, "GresLisse", RG - 1.6, RG + .1, z0 + 1.2, 4, (0, 0, 1), z1 + 1.2)
    _garde_rampe(k, RL + .8, z0 + 1, z1 + 1)
    _garde_rampe(k, RG - .8, z0 + 1, z1 + 1)
    _console(k, z0 - ep, z1 - ep)
    c = (RL + RG) / 2
    L = 2 * c * math.tan(DA)
    a, b = (c, -L / 2, z0), (c, L / 2, z1)
    if sens > 0:
        k.col_rampe(b, a, RG - RL + 4, 3)
    else:
        k.col_rampe(a, b, RG - RL + 4, 3)


@piece("puits")
def pont(k, L=69):
    """Pont suspendu : tablier de planches, câbles de cuivre en chaînette, suspentes ; le long de X."""
    n = int(L / 2.3)
    r = k.rng
    for i in range(n):
        x = -L / 2 + L * (i + .5) / n
        if r.random() < .04:
            continue
        bb(k, "Planche", (x, r.uniform(-.2, .2), -.45), (L / n - .22, 15 + r.uniform(-.5, .5), .7), .12, r.uniform(-1, 1))
    for y in (-6.4, 6.4):
        bb(k, "BoisClair", (0, y, -1.3), (L, 1, 1), .15)
        D.tube(k, "Cuivre", [(-L / 2 + L * i / 10, y * 1.12, 4.2 + 7 * (2 * i / 10 - 1) ** 2) for i in range(11)], .5, 7)
        for i in range(9):
            x = -L / 2 + L * (i + .5) / 9
            D.tube(k, "Cuivre", [(x, y * 1.08, -1), (x, y * 1.12, 4.2 + 7 * (2 * x / L) ** 2)], .18, 5, bouts=False)
        D.tube(k, "Corde", [(-L / 2 + L * i / 6, y * 1.09, 2.2) for i in range(7)], .2, 5, bouts=False)
        k.col((0, y * 1.12, 2.4), (L, 1.4, 5))
    k.col((0, 0, -1), (L, 15, 2))


@piece("puits")
def plateforme(k, r0=70, r1=98):
    """Un douzième de la couronne suspendue autour du sablier."""
    d = TAU / 24
    secteur(k, "GresLisse", r0, r1, 0, 4, a0=-d, a1=d)
    secteur(k, "Faience", r0 + 8, r1 - 8, .08, 4, a0=-d, a1=d)
    secteur(k, "GresSombre", r0, r1, -3, 4, (0, 0, -1), a0=-d, a1=d)
    rive(k, "Cuivre", r0, -3, 0, 4, True, a0=-d, a1=d)
    rive(k, "Cuivre", r1, -3, 0, 4, False, a0=-d, a1=d)
    for r in (r0 + .6,):
        for i in range(4):
            a = -d + 2 * d * (i + .5) / 4
            tour(k, "Cuivre", [(.34, 0), (.22, .4), (.22, 3.6), (.34, 4)], 6, TR(*pol(r, a)))
        D.tube(k, "Cuivre", [pol(r, -d + 2 * d * i / 4, 4.2) for i in range(5)], .4, 6)
        k.col((r, 0, 2.5), (1.4, 2 * r * math.tan(d) + .5, 5))
    k.col(((r0 + r1) / 2, 0, -1.5), (r1 - r0, 2 * r1 * math.tan(d) + .4, 3))
    D.tube(k, "Cuivre", [pol(r1 - 2, -d, 0), pol(r1 + 2, -d, 60), pol(r1 - 14, -d, 128)], .5, 6)


@piece("puits")
def plateforme_garde(k, r1=98):
    d = TAU / 24
    for i in range(5):
        a = -d + 2 * d * (i + .5) / 5
        tour(k, "GresLisse", [(.8, 0), (.8, .5), (.3, 1.9), (.3, 2.1), (.8, 3.5), (.8, 3.9)], 8, TR(*pol(r1 - 1, a)))
    D.tube(k, "Cuivre", [pol(r1 - 1, -d + 2 * d * i / 4, 4.3) for i in range(5)], .5, 6)
    k.col((r1 - 1, 0, 2.5), (1.6, 2 * r1 * math.tan(d) + .4, 5))


# --- le sablier géant : z = 0 au col -------------------------------------
HA = 172.0      # demi-hauteur
RA = 58.0


def _bulbe(t):
    """Rayon de l'ampoule à la fraction t (0 au col, 1 au bout)."""
    return 5 + (RA - 5) * math.sin(min(1, t * 1.06) * math.pi / 2) ** 1.35 * (1 - .10 * max(0, t - .7) / .3)


@piece("sablier")
def sablier_verre(k, sens=1):
    """Moitié de l'ampoule : verre bullé, sable dedans (s'écoule en haut, monte en cône en bas), cerclages."""
    n = 44
    prof = [(_bulbe(i / 18), sens * HA * i / 18) for i in range(19)]
    nappe(k, "VerreSable" if False else "Verre", lambda u, v: (prof[round(v * 18)][0] * math.cos(TAU * u), prof[round(v * 18)][0] * math.sin(TAU * u), prof[round(v * 18)][1]), n, 18, lambda p: Vector((p.x, p.y, 0)), None, True)
    if sens > 0:      # sable du haut : paroi et entonnoir
        q = .52
        nappe(k, "Sable", lambda u, v: ((_bulbe(q * v) - .8) * math.cos(TAU * u), (_bulbe(q * v) - .8) * math.sin(TAU * u), HA * q * v), n, 9, lambda p: Vector((p.x, p.y, 0)), None, True)
        R = _bulbe(q) - .8
        nappe(k, "Sable", lambda u, v: (R * v * math.cos(TAU * u), R * v * math.sin(TAU * u), HA * q - 26 * (1 - v) ** 1.3), n, 6, (0, 0, 1), None, True)
    else:
        q0 = .42
        nappe(k, "Sable", lambda u, v: ((_bulbe(q0 + (1 - q0) * v) - .8) * math.cos(TAU * u), (_bulbe(q0 + (1 - q0) * v) - .8) * math.sin(TAU * u), -HA * (q0 + (1 - q0) * v)), n, 9, lambda p: Vector((p.x, p.y, 0)), None, True)
        R = _bulbe(q0) - .8
        nappe(k, "Sable", lambda u, v: (R * v * math.cos(TAU * u), R * v * math.sin(TAU * u), -HA * q0 + 24 * (1 - v)), n, 6, (0, 0, 1), None, True)
        tour(k, "SableChute", [(1.6, -HA * q0 + 24), (1.2, -20), (1.0, 0)], 10)


@piece("sablier")
def sablier_cage(k):
    """Cage de cuivre : deux couronnes moulurées, six montants torsadés, col serti, graduations."""
    for s in (-1, 1):
        z = s * HA
        m = Matrix.Translation((0, 0, z)) @ (Matrix() if s > 0 else Matrix.Rotation(math.pi, 4, "X"))
        tour(k, "Cuivre", [(RA * .74, -4), (RA + 8, -4), (RA + 12, -1), (RA + 12, 3), (RA + 8, 6), (RA + 8, 9), (RA + 2, 12), (RA - 4, 12), (RA - 6, 4), (RA * .74, 3)], 64, m, bouchons=False)
        tore(k, "Laiton", RA + 12.4, 1.1, z + s, 64, 8)
        for i in range(24):
            a = TAU * i / 24
            bille(k, "VerreVif" if i % 4 else "Ambre", pol(RA + 12.2, a, z + s * 1), 2.2 if i % 4 == 0 else 1.4, 8)
        for i in range(12):
            a = TAU * i / 12
            D.tube(k, "Cuivre", [pol(RA * .9, a, z - s * 3), pol(RA * .82, a, z - s * 16), pol(RA * .55, a, z - s * 18 * 0 - s * 0)], .9, 6) if False else 0
    for i in range(6):
        a = TAU * (i + .5) / 6
        for q in (0, math.pi):
            D.tube(k, "Cuivre", [pol(RA + 8, a, -HA + 2 * HA * j / 44) if False else (Vector(pol(RA + 8, a, -HA + 2 * HA * j / 44)) + Vector((1.5 * math.cos(j * .8 + q), 1.5 * math.sin(j * .8 + q), 0))) for j in range(45)], 1.15, 6, bouts=False)
        for z in (-HA * .5, 0, HA * .5):
            tour(k, "Laiton", [(2.8, -3), (3.6, -2), (3.6, 2), (2.8, 3)], 12, TR(*pol(RA + 8, a, z)))
    for z, r in ((0, 6.2), (-9, 7.4), (9, 7.4)):
        tour(k, "Laiton", [(r, z - 2.4), (r + 2, z - 1.6), (r + 2, z + 1.6), (r, z + 2.4)], 28, bouchons=False)
    for t in (.3, .55, .8):
        for s in (-1, 1):
            tore(k, "Cuivre", _bulbe(t) + .5, 1.0, s * HA * t, 48, 7)
    for i in range(3):
        a = TAU * i / 3
        D.tube(k, "Cuivre", [pol(8, a, 0), pol(RA * .7, a, 10), pol(RA + 7, a + .52, 0)], 1.0, 6)
        D.tube(k, "Cuivre", [pol(8, a + 1.05, 0), pol(RA * .7, a + 1.05, -10), pol(RA + 7, a + .52, 0)], 1.0, 6)


@piece("sablier")
def chaine(k, L=120):
    """Chaîne de suspension à gros maillons."""
    n = int(L / 9)
    for i in range(n):
        m = TR(0, 0, 4.5 + i * L / n, 90 * (i % 2), 90)
        D.tube(k, "Cuivre", [m @ Vector((2.2 * math.cos(a), 5.6 * math.sin(a), 0)) for a in (TAU * j / 12 for j in range(13))], .9, 6, bouts=False)


@piece("puits")
def fond_puits(k):
    """Sol du fond, un huitième : dalles rayonnantes, rigole de faïence, sable tombé."""
    d = TAU / 16
    for r0, r1, m, z in ((0.1, 60, "Sable", 0), (60, 74, "GresSombre", .05), (74, 80, "Faience", .08), (80, 150, "GresLisse", .0), (150, 158, "Laiton", .05), (158, 236, "Dalle", 0), (236, 244, "Faience", .06), (244, RP, "GresLisse", 0)):
        secteur(k, m, r0, r1, z, 6, a0=-d, a1=d)
    for i in range(3):
        a = -d + 2 * d * (i + .5) / 3
        m = Matrix.Rotation(a, 4, "Z")
        face(k, "Laiton", [m @ Vector(p) for p in ((82, -.6, .07), (148, -1, .07), (148, 1, .07), (82, .6, .07))], (0, 0, 1))
        face(k, "Ecrit", [m @ Vector(p) for p in ((162, -10, .1), (232, -10, .1), (232, 10, .1), (162, 10, .1))], (0, 0, 1))


@piece("puits")
def coin_puits(k, h=104):
    """Bouche les angles entre le cercle du puits et son carré : rien n'est visible, simple fond."""
    face(k, "GresSombre", [(RP + 8, -36, 0), (RP + 8, 36, 0), (RP + 8, 36, h), (RP + 8, -36, h)], (-1, 0, 0))


@piece("puits")
def coupole_puits(k, creve=0):
    """Un vingt-quatrième de la grande coupole, vu de l'intérieur ; creve = 1 : quartier ouvert sur le ciel."""
    R, h, nv = RP + 4, 236.0, 22
    roc = .135

    def pt(u, v, b=0.0):
        t = v * math.pi / 2 * (1 - roc * .64)
        q = R * math.cos(t) ** .86 + b * math.sin(math.pi * u)
        return pol(q, -DA + 2 * DA * u, h * math.sin(t) ** 1.05 if t else 0.0)
    b = {0: "Faience", 1: "Ecrit", 2: "Ecrit", 3: "Faience", 7: "Bleu", 8: "Bleu", 9: "Bleu", 10: "Bleu", 11: "Faience", 15: "Turquoise", 16: "Turquoise", 17: "Bleu", 18: "Bleu", 19: "Bleu", 20: "Bleu", 21: "Faience"}
    r = k.rng
    for j in range(nv):
        for i in range(6):
            if creve and 4 <= j <= 12 and abs(i - 2.5) < 1.2 + 1.7 * math.sin((j - 3) / 10 * math.pi) + r.uniform(-.5, .5):
                continue
            nappe(k, b.get(j, "GresLisse"), lambda u, v: pt((i + u) / 6, (j + v) / nv, 9), 1, 1, lambda p: Vector((-p.x, -p.y, -p.z)))
    D.tube(k, "GresLisse", [pt(0, j / nv) for j in range(nv + 1)], lambda t: 4.6 * (1 - .45 * t), 7)
    D.tube(k, "Cuivre", [Vector(pt(0, j / nv)) * .982 for j in range(nv + 1)], lambda t: 1.0 * (1 - .4 * t), 5)
    for j in (3, 7, 11, 15):
        D.tube(k, "Cuivre", [pt(i / 6, j / nv, 9) for i in range(7)], .8, 5)
    for j, (n_, e) in {5: (3, 3.4), 9: (4, 2.6), 13: (2, 3.0), 18: (2, 2.2)}.items():
        if creve and j < 13:
            continue
        for i in range(n_):       # étoiles de cuivre
            p = Vector(pt((i + .5) / n_, (j + .5) / nv, 9))
            m = Matrix.Translation(p * .994) @ (-p).to_track_quat("Z", "Y").to_matrix().to_4x4()
            for a in range(8):
                q, l = TAU * a / 8, e * (1 if a % 2 else .62)
                face(k, "Laiton", [m @ Vector((0, 0, .7)), m @ Vector((e * .3 * math.cos(q - .39), e * .3 * math.sin(q - .39), .2)), m @ Vector((l * math.cos(q), l * math.sin(q), .1)), m @ Vector((e * .3 * math.cos(q + .39), e * .3 * math.sin(q + .39), .2))], tuple(-p))
    D.tube(k, "Cuivre", [pt(i / 4, 1) for i in range(5)], 2.6, 8)
