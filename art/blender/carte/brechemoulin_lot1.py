"""Lot 1 : le grand moulin (extérieur, intérieur, pièces mobiles) et la bouche de la cave."""
import math

import brechemoulin_outils as B
import brechemoulin_roche as Ro
from mathutils import Matrix, Vector

D, lerp, TAU = B.D, B.lerp, math.tau
MODELES = []
RX = Matrix.Rotation(math.pi / 2, 4, "X")
MOYEU, QUEUE = (0, -21.4, 70), (0, 23.0, 75.5)
H, EP, INCL = 64.0, 2.2, 6.6
Z1, Z2, Z3 = 16.0, 32.0, 48.0
# baies libres de la tour : (angle, demi-angle, bas, haut) ; fenêtres : (angle, bas, largeur, hauteur)
BAIES = [(-90, 8.6, .3, 10.0), (0, 8.6, Z1 + .3, 25.8), (0, 8.4, Z2 + .3, 41.0)]
FEN = [(135, 5.5, 3.0, 4.5), (52, 5.5, 3.0, 4.5), (-125, 5.5, 2.6, 4.5), (-90, 19.6, 3.2, 5.0), (100, 19.6, 3.0, 5.0), (222, 19.6, 3.0, 5.0), (-90, 36.0, 3.0, 5.0), (75, 36.0, 2.6, 5.0),
       (165, 36.0, 2.6, 5.0), (120, 52.0, 2.4, 4.4), (215, 52.0, 2.4, 4.4), (20, 52.0, 2.4, 4.4)]


def modele(nom, type_, notes, teintes=None, **k):
    def deco(fn):
        MODELES.append(dict(nom=nom, fn=fn, type=type_, notes=notes, teintes=teintes or B.teintes(), **k))
        return fn
    return deco


def R(z):
    return 20 - INCL * max(z, 0) / H


def pol(r, a, z=0.0):
    a = math.radians(a)
    return (r * math.cos(a), r * math.sin(a), z)


def breche(a, z):
    """Vrai dans la grande fente de la tour, qui s'élargit vers le haut."""
    if z < 20 or z > 59.5:
        return False
    c, d = fente(z)
    return abs((a - c + 180) % 360 - 180) < d


def fente(z):
    return -117 + 5 * math.sin(z * .33), 4.5 + 8.5 * max(0, (z - 20) / 40)


def coupes(a, b, pts, pas):
    s = sorted({a, b, *(p for p in pts if a < p < b)})
    r = [s[0]]
    for v in s[1:]:
        k = max(1, math.ceil((v - r[-1]) / pas - 1e-6))
        q = r[-1]
        r += [lerp(q, v, (i + 1) / k) for i in range(k)]
    return r


def fut(m):
    """Fût conique percé, d'un seul tenant (parements, tableaux, arases)."""
    ouv = BAIES + [(a, math.degrees(math.asin(w / 2 / R(z))), z, z + h) for a, z, w, h in FEN]
    ouv = [((a + 170) % 360 - 170, d, z0, z1) for a, d, z0, z1 in ouv]
    if m.lod == 2:
        ouv = []
    A = coupes(-170, 190, [a + s * d for a, d, _, _ in ouv for s in (-1, 1)], 7.5 if not m.lod else 15 * m.lod)[:-1]
    Z = coupes(-m.prof, H, [z for o in ouv for z in o[2:]] + [0], 3.8 if not m.lod else 16 * m.lod)
    n = len(A)
    P, ix = [], {}
    for q in (0, 1):
        for j, z in enumerate(Z):
            for i, a in enumerate(A):
                g = m.u(-.07, .07) if not m.lod and 0 < j < len(Z) - 1 else 0
                ix[q, j, i] = len(P)
                P.append(pol(R(z) - q * EP + g, a, z))
    vide = set()
    for j in range(len(Z) - 1):
        for i in range(n):
            a, z = (A[i] + (A[i + 1] if i < n - 1 else 190)) / 2, (Z[j] + Z[j + 1]) / 2
            if any(abs(a - o[0]) < o[1] and o[2] < z < o[3] for o in ouv) or (m.lod < 2 and breche(a, z)):
                vide.add((j, i))
    F = []
    for j in range(len(Z) - 1):
        for i in range(n):
            k = (i + 1) % n
            if (j, i) in vide:
                for dj, di, p, q in ((0, -1, (j, i), (j + 1, i)), (0, 1, (j + 1, k), (j, k)), (-1, 0, (j, k), (j, i)), (1, 0, (j + 1, i), (j + 1, k))):
                    if (j + dj, (i + di) % n) not in vide:
                        F.append((ix[(0, *p)], ix[(0, *q)], ix[(1, *q)], ix[(1, *p)]))
                continue
            F.append((ix[0, j, i], ix[0, j, k], ix[0, j + 1, k], ix[0, j + 1, i]))
            F.append((ix[1, j, k], ix[1, j, i], ix[1, j + 1, i], ix[1, j + 1, k]))
    t = len(Z) - 1
    for i in range(n):
        k = (i + 1) % n
        F += [(ix[0, 0, k], ix[0, 0, i], ix[1, 0, i], ix[1, 0, k]), (ix[0, t, i], ix[0, t, k], ix[1, t, k], ix[1, t, i])]
    m.ajoute("Stone", P, F)
    # collisions : secteurs inclinés, coupés aux trois baies
    ph = -math.atan(INCL / H)

    def pan(a0, a1, z0, z1):
        k = max(1, math.ceil((a1 - a0) / 15))
        for i in range(k):
            a, d, zm = lerp(a0, a1, (i + .5) / k), math.radians((a1 - a0) / k / 2), (z0 + z1) / 2
            r = R(zm) - EP / 2
            m.col(pol(r, a, zm), (2 * (r + EP * .3) * math.tan(d), EP, (z1 - z0) / math.cos(ph)), a + 90, ph)
    pan(-81.4, -8.6, -3, H), pan(8.6, 261.4, -3, H), pan(-98.6, -81.4, 10, H)
    pan(-8.6, 8.6, -3, Z1 + .3), pan(-8.6, 8.6, 25.8, Z2 + .3), pan(-8.6, 8.6, 41, H)


def calotte(s, v):
    a, v = TAU * s, max(0.0, min(1.0, v))
    r = 15.4 * max(0, math.cos(v * math.pi / 2)) ** .82
    return r * math.cos(a), (r + 5.0 * v) * math.sin(a), 64.6 + 16.5 * math.sin(v * math.pi / 2) ** .92


MOULIN = B.teintes(pieces=dict(Trim="Trim", Etain="Trim", Or="Trim", WoodB="WoodB", Sol="WoodB", Accent="WoodB", AccentC="WoodB"),
                   Roof=(128, 160, 186), RoofB=(98, 130, 160), RoofC=((226, 186, 146), "Roof"), Tuile=((212, 158, 116), "Roof"), TuileB=((192, 128, 92), "Roof"), _mousse=.02,
                   Wall=((238, 223, 190), "StoneB"), WallB=((244, 236, 216), "StoneB"), StoneB=((236, 212, 164), "StoneB"), StoneC=((206, 168, 112), "StoneB"), StoneD=((214, 196, 160), "StoneB"),
                   _matieres=dict(B.TEINTES["_matieres"], Roof=("Wood", "bois"), StoneB=("Limestone", "pierre_lisse")))
NOTE = ("Grand moulin de Brèchemoulin, repère du bourg. Tour de pierre blonde fendue par une grande brèche, recousue de planches et d'agrafes de fer ; galerie de bois à 16 studs, calotte de bardeaux bleu passé, "
        "quai de chargement à l'ouest. Visitable : trois planchers (16, 32, 48) dans `grand_moulin_interieur`. Pièces mobiles dans `mobiles` : ailes et gouvernail.")


@modele("grand_moulin", "repere", NOTE, MOULIN, lod=True, visitable=True, maxi=60000, pieces=8, plus=dict(
    interieur="grand_moulin_interieur.glb",
    mobiles=[dict(nom="ailes", fichier="grand_moulin_ailes.glb", pivot=list(MOYEU), axe="Y", angle=12, tours_minute=4), dict(nom="gouvernail", fichier="grand_moulin_gouvernail.glb", pivot=list(QUEUE), axe="X", tours_minute=11)]))
def moulin(m):
    fut(m)
    m.tour("Stone", [(20.5, -3), (20.5, .25), (.05, .26)], 40)                                         # dallage du rez-de-chaussée
    m.col_disque(20.4, -3, .25)
    det = not m.lod
    # cordons de pierre et pierres de taille en relief
    for z, s in ((14.4, .55), (30.6, .4), (45.8, .4), (61.6, .7)):
        for a0, a1 in ((-81, -8), (8, 200), (200, 279)):
            if z > 20 and a0 > 200:                                                                       # le cordon s'arrête à la brèche
                c, d = fente(z)
                for q0, q1 in ((-160, c - d - 1), (c + d + 1, -81)):
                    m.anneau_plat("Stone", R(z) - .4, R(z) + s, z, z + .9, q0, q1, max(1, round((q1 - q0) / 9)) if det else 2, .12 if det else 0)
            else:
                m.anneau_plat("Stone", R(z) - .4, R(z) + s, z, z + .9, a0, a1, max(1, round((a1 - a0) / (9 if det else 24))), .12 if det else 0)
        m.anneau_plat("Stone", R(z) - .4, R(z) + s, z, z + .9, -8, 8, 2)
    libres = [(a, d + 3, z0, z1) for a, d, z0, z1 in BAIES] + [(a, math.degrees(w / 2 / R(z)) + 5.5, z - .6, z + h + 1.2) for a, z, w, h in FEN]
    if det:
        for j in range(39):
            z = .8 + j * 1.6
            a = m.u(0, 9)
            while a < 360:
                w = m.u(1.7, 3.4)
                da = math.degrees(w / R(z))
                b = (a + da / 2 + 180) % 360 - 180
                k = B.O.noise.noise(Vector((math.cos(math.radians(b)) * 1.6, math.sin(math.radians(b)) * 1.6, z * .09)))
                pris = breche(b - da / 2 - 1, z + .8) or breche(b + da / 2 + 1, z + .8) or any(abs((b - o[0] + 180) % 360 - 180) < o[1] + da / 2 and o[2] - 1.2 < z < o[3] + .4 for o in libres)
                if k > .32 + m.u(-.12, .12) and not pris and not 13.2 < z < 16.6:
                    with m.a(0, -0, 0, b + 90):
                        s, y0, y1 = m.u(.1, .24), -R(z) + .35, -R(z + 1.5) + .35
                        P = [(-w / 2, y0, z), (w / 2, y0, z), (w / 2, y1, z + 1.5), (-w / 2, y1, z + 1.5)]
                        Q = [(x * .94, y - .35 - s, zz + (.07 if i < 2 else -.07)) for i, (x, y, zz) in enumerate(P)]
                        m.ajoute(m.rng.choice(("StoneB", "StoneB", "StoneC", "StoneD")), P + Q, ((0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)))
                a += da + .3
        # pied de la tour
        for i in range(38):
            a = i * 360 / 38
            if abs((a + 90 + 180) % 360 - 180) > 14 and abs(a - 180) > 22:
                with m.a(0, 0, 0, a + 90):
                    m.bx(m.rng.choice(("Stone", "StoneC", "StoneD")), -1.7, -20.9 - m.u(0, .3), -3, 3.4, 1.6, 3 + m.u(1.5, 2.5), .06)
    # contreforts
    for a in (-128, -52, 52, 128):
        with m.a(0, 0, 0, a + 90):
            m.hexa("Stone", [(-1.7, -25.0, -3), (1.7, -25.0, -3), (1.7, -18.5, -3), (-1.7, -18.5, -3)], [(-1.4, -23.8, 6.5), (1.4, -23.8, 6.5), (1.4, -18, 6.5), (-1.4, -18, 6.5)])
            m.hexa("StoneB", [(-1.7, -24.2, 6.5), (1.7, -24.2, 6.5), (1.7, -18, 6.5), (-1.7, -18, 6.5)], [(-1.5, -19.6, 12.6), (1.5, -19.6, 12.6), (1.5, -18, 12.6), (-1.5, -18, 12.6)])
            m.col((0, -21.6, 2), (3.2, 6.2, 10)), m.col((0, -20.2, 9.4), (3.2, 2.6, 5))
    portail(m)
    couture(m)
    for a, z, w, h in FEN:
        with m.a(0, 0, 0, a + 90), m.a(0, -R(z + h / 2) - .02, 0):
            m.encadrement(-w / 2, w / 2, z, z + h, s=.42, l=.75, appui=False)
            m.fenetre(-w / 2, w / 2, z, z + h, 1.6, volets="Accent" if z < 50 else None, fleurs=z == 19.6, angle=12)
    galerie(m)
    lucarne(m)
    toiture(m)
    quai(m)
    if det:
        abords(m)


def portail(m):
    """Portail de pierre, meule encastrée au-dessus de la porte à deux vantaux."""
    with m.a(0, -20.6, 0):
        for s in (-1, 1):
            m.chaine(s * 3.75, .3, 0, 10.2, 1.55)
            m.bc("StoneB", s * 3.75, .6, -1.4, 2.0, 2.4, 3.2)
            m.col((s * 3.75, .4, 5), (1.7, 2, 10.4))
        m.col((0, .35, 11.6), (9.6, 2.2, 3.2)), m.col((0, .1, 13.8), (3.6, 1, 2.4))
        n = 7
        for i in range(n):
            a0, a1 = math.pi * i / n, math.pi * (i + 1) / n
            P = [(-math.cos(a) * r * 1.0, 10.0 + math.sin(a) * r * k) for a, r, k in ((a0, 2.95, .32), (a1, 2.95, .32), (a1, 4.7, .62), (a0, 4.7, .62))]
            m.ajoute("StoneB" if i % 2 else "Stone", [(x, y, z) for y in (-.75 - (.2 if i == 3 else 0), 1.6) for x, z in P], ((0, 1, 2, 3), (7, 6, 5, 4), (4, 5, 1, 0), (5, 6, 2, 1), (6, 7, 3, 2), (7, 4, 0, 3)))
        m.bx("Stone", -2.95, .1, 9.9, 5.9, 1.4, 1.2)
        m.porte(-2.95, 2.95, .3, 10.0, 3.2, cle="Accent", nom="porte", double=True, lanterne=False, style="croix")
        for s in (-1, 1):
            with m.a(s * 5.3, .4, 9.2):
                m.potence(1.5, 1.3)
        with m.a(0, -.2, 12.6):
            m.meule(0, 0, 0, 1.9, .7, RX @ Matrix.Translation((0, 0, -.3)))
        for i in range(3):                                                                                # marches usées
            m.pierre("StoneB", (m.u(-.2, .2), -2.2 - i * 1.6, .1 - i * .06), (7 - i * .6, 2.0, .5), 0, .04)


def couture(m):
    """Fond de planches dans l'épaisseur de la brèche, rapiéçage dessus et grandes agrafes de fer."""
    if m.lod == 2:
        return
    z = 20.0
    while z < 60:
        h = m.u(.95, 1.3) if not m.lod else 4
        c, d = fente(z + h / 2)
        a0, a1, r = c - d - 9, c + d + 9, R(z) - 1.0
        m.poutre("WoodB", pol(r, a0, z + h / 2), pol(r, a1, z + h / 2 + m.u(-.1, .1)), .24, h - .05)
        z += h
    if m.lod:
        return
    z = 21.5
    while z < 59:
        c, d = fente(z)
        r = R(z) + .2
        if m.rng.random() < .62:
            w, inc = m.u(3, 6), m.u(-1.0, 1.0)
            a, b = Vector(pol(r, c - d - w, z - inc)), Vector(pol(r, c + d + w, z + inc))
            m.poutre(m.rng.choice(("WoodB", "Wood", "Sol")), tuple(a), tuple(b), .3, m.u(.8, 1.3), g=.05)
            for p, q in ((a, b), (b, a)):
                e = p.lerp(q, .07) + Vector((p.x, p.y, 0)).normalized() * .2
                m.bc("Trim", *e, .26, .26, .26)
        z += m.u(1.2, 2.1)
    for z in (24, 31.4, 38.5, 46.6, 54.5):
        c, d = fente(z)
        A = [pol(R(z) + .62, lerp(c - d - 8, c + d + 8, i / 8), z + .4) for i in range(9)]
        D.tube(m, "Trim", A, .26, 6, m.T)
        for q in (A[0], A[-1]):
            m.poutre("Trim", (q[0], q[1], q[2] - 1.5), (q[0], q[1], q[2] + 1.5), .5, .4)
    for j in range(44):                                                                                   # pierres arrachées sur les bords
        z = m.u(20, 59)
        c, d = fente(z)
        a = c + m.rng.choice((-1, 1)) * (d + m.u(.5, 3))
        with m.a(0, 0, 0, a + 90):
            m.pierre(m.rng.choice(("Stone", "StoneC", "StoneD")), (0, -R(z) + .1, z), (m.u(1, 2), m.u(.8, 1.2), m.u(.7, 1.3)), 0, .16)


def galerie(m):
    r0, r1, n = R(Z1) - .3, 27.0, 24
    m.anneau_plat("Sol", r0, r1, Z1 - .35, Z1, 0, 360, 84 if not m.lod else 12, .1 if not m.lod else 0)
    m.col_anneau(r0, r1, Z1 - .8, Z1)
    m.col_anneau(r1 - .7, r1 - .2, Z1, Z1 + 4.2)
    for i in range(n if not m.lod else 12):
        a = 360 * (i + .5) / (n if not m.lod else 12)
        m.poutre("Wood", pol(R(Z1) - .5, a, Z1 - .8), pol(r1 + .2, a, Z1 - .8), .6, .8)
        m.poutre("Wood", pol(R(9.5) - .2, a, 9.6), pol(r1 - 1.6, a, Z1 - 1.1), .6, .7, arc=0 if m.lod else .5)
        if not m.lod:
            with m.a(0, 0, 0, a + 90):
                m.pierre("StoneB", (0, -R(9.3) - .2, 9.2), (1.2, 1.3, 1.2), 0, .05)
        m.poutre("Wood", pol(r1 - .45, a, Z1), pol(r1 - .45, a, Z1 + 4.1), .5)
        b = a + 360 / (n if not m.lod else 12)
        for z, w in ((Z1 + 3.8, .45), (Z1 + 2.1, .26), (Z1 + .6, .26)):
            m.poutre("Wood" if w > .4 else "WoodB", pol(r1 - .45, a, z), pol(r1 - .45, b, z), w, w)
    for i in range(0 if m.lod else 9):                                                                    # rubans noués : ils montrent le vent
        a = (-150 + i * 37) % 360
        m.ruban(pol(r1 - .3, a, Z1 + 3.8), (.9, .45, .05), m.u(3, 4.6), .6, "AccentB" if i % 2 else "Cloth")
    with m.a(0, 0, Z1, 90), m.a(0, -R(20) + .1, 0):                                                        # porte de la galerie
        m.encadrement(-2.55, 2.55, .3, 9.6, s=.45, l=.9, appui=False)
        m.porte(-2.6, 2.6, .3, 9.7, 1.8, cle="Accent", nom="porte_galerie", lanterne=True)
    for p in ((-70, 1), (-62, 1.1), (-66, .9)):
        m.sac(*pol(22.5 + p[1], p[0])[:2], Z1, p[1])
    m.caisse(*pol(21.5, 60)[:2], Z1, (2.4, 2, 1.8), 30, "Paille"), m.tonneau(*pol(21, 72)[:2], Z1)


def lucarne(m):
    """Baie de levage du deuxième plancher : volets ouverts, potence, corde et sac au-dessus de la galerie."""
    with m.a(0, 0, 0, 90), m.a(0, -R(36) + .1, 0):
        w, z0, z1 = 2.3, Z2 + .3, 41.0
        m.encadrement(-w, w, z0, z1, s=.5, l=.8)
        if m.lod < 2:
            for s in (-1, 1):
                with m.a(s * (w + .1), -.45, z0, 14 if s < 0 else -14):
                    m.volet("Accent", 2.2, z1 - z0, 1) if s > 0 else None
                if s < 0:
                    with m.a(-w - .1, -.45, z0, 180 + 14):
                        m.volet("Accent", 2.2, z1 - z0, -1)
        m.poulie(0, .4, z1 + 1.6, 11.5, 4.4)


def toiture(m):
    z = H
    m.tour("Wood", [(13.2, z - 1.0), (15.0, z - .5), (15.9, z + .1), (15.9, z + .8), (13.0, z + .9), (13.2, z - 1.0)], 40, bouchons=False)
    m.couverture(calotte, 24, 8, 2.15, 2.15, "ecaille", .24, "WoodB", "Roof", "RoofB", .3, .3, ferme=True)
    m.poutre("RoofB", (0, -5.6, 81.4), (0, 5.6, 81.4), 1.3, .8, n=3, g=0 if m.lod else .06)
    m.tour("Trim", [(.5, 0), (.8, .8), (.35, 1.4), (.6, 2.0), (.15, 3.0)], 10, 0, -1, 81.4)
    m.girouette(0, -1, 84.2, 2.2, "epi", 35, "Or")
    for i, (v, k) in enumerate(((.0, 1.0), (.2, .97), (.42, .85), (.62, .68), (.8, .48))):
        r, zz = 15.0 * k, 64.6 + 16.5 * math.sin(v * math.pi / 2) ** .92
        hh = 16.5 * (math.sin((v + .2) * math.pi / 2) ** .92 - math.sin(v * math.pi / 2) ** .92) if v else 5.1
        if i < 4:
            m.col_anneau(r * .82 - 1.4, r * 1.01, zz, zz + hh, pas=22.5)
        else:
            m.col_disque(r, zz, zz + hh)
    # poitrail d'où sort l'arbre des ailes
    m.bc("Wood", 0, -14.4, 70, 6.6, 6.4, 8.4, g=0)
    if not m.lod:
        for i in range(7):
            m.bx("WoodB", -3.45 + i * .99, -17.85, 65.7, .92, .35, 8.6 + m.u(-.1, .1))
        for s in (-1, 1):
            m.poutre("Wood", (s * 3.4, -17.8, 65.6), (s * 3.4, -17.8, 74.6), .6)
            for i in range(6):
                m.bx("WoodB", s * 3.3 - (.0 if s > 0 else .3), -17.5 + i * 1.02, 65.8, .3, .95, 8.5)
        m.tour("Trim", [(1.9, -.25), (1.9, .1), (1.25, .2)], 16, 0, -18.0, 70, m=RX)
    for s in (-1, 1):
        a, b = (-18.8, -10.5) if s < 0 else (-10.5, -18.8)
        m.versant((s * 4.3, a if s < 0 else b, 73.6), (s * 4.3, b if s < 0 else a, 73.6), (0, b if s < 0 else a, 77.4), (0, a if s < 0 else b, 77.4), 1.6, 1.7, ep=.24, sous="Wood") if s > 0 else \
            m.versant((-4.3, -10.5, 73.6), (-4.3, -18.8, 73.6), (0, -18.8, 77.4), (0, -10.5, 77.4), 1.6, 1.7, ep=.24, sous="Wood")
    m.ajoute("Wood", [(x, y, z) for y in (-18.0, -17.4) for x, z in ((-3.6, 74), (3.6, 74), (0, 77.2))], ((0, 1, 2), (5, 4, 3), (3, 4, 1, 0), (4, 5, 2, 1), (5, 3, 0, 2)))
    m.cyl("Wood", (0, -16.5, 70), (0, -20.4, 70), 1.05, .95, 12)
    m.col((0, -15.8, 70.6), (7, 5.6, 9.6))
    # charpente du gouvernail, à l'arrière
    for s in (-1, 1):
        m.poutre("Wood", (s * 2.4, 12.5, 67.5), (s * 1.1, 23.0, 75.4), .6, .8), m.poutre("Wood", (s * 2.4, 11.5, 74), (s * 1.1, 22.6, 76), .5)
        m.poutre("Wood", (s * 1.1, 23.0, 74.4), (s * 1.1, 23.0, 76.8), .5)
    m.poutre("Wood", (-2.0, 18, 71.8), (2.0, 18, 71.8), .4)


def quai(m):
    """Quai de chargement : halle basse de pierre à arcades, sous la galerie."""
    b = (-37, -18.5, -8, 8)
    m.bx("Stone", -37.2, -8.2, -3, 20, 16.4, 3.25), m.col((-27.2, 0, -1.4), (20, 16.4, 3.3))
    m.corps(b, 9.2, dict(S=[("a", -4.6, .25, 7.0, 7.9, dict(fleche=2.4)), ("a", 4.3, .25, 7.0, 7.9, dict(fleche=2.4))], O=[("a", 0, .25, 9, 7.9, dict(fleche=2.6))], N=[("f", -3, 3.5, 2.6, 3.6), ("f", 4, 3.5, 2.6, 3.6)]),
            creux=True, sauf="E", dedans="Wall", dens=.3)
    kw = dict(cle="Tuile", cle2="TuileB")
    pan0 = m.versant

    def versant(*p, **k):
        k.update(kw)
        return pan0(*p, **k)
    m.versant = versant
    g, m.genoise = m.genoise, lambda *p, **k: None
    m.toit2(-37, -18.8, -8, 8, 9.2, 13.4, .9, .4, bord="chevrons", cales=False)
    m.versant, m.genoise = pan0, g
    for c, xq in (("O", -37.1),):
        with m.cote(b, c):
            m.pignon("Stone", -8, 8, 9.2, 13.3, 1.2), m.col((0, .6, 10.3), (12, 1.2, 2.2)), m.col((0, .6, 12), (5, 1.2, 1.6))
    if m.lod:
        return
    m.charrette(-24.6, .5, .25, 8, "sacs", .95)
    m.pile_sacs(-34.4, 3.4, .25, 2, 3, 90, 1), m.pile_sacs(-30.0, 5.8, .25, 2, 2, 0)
    m.tonneau(-35, -5.4, .25)
    m.lumiere(-28, 0, 7.5, 22, 1.2)
    with m.a(-27.9, -8.1, 7.2):
        m.potence(1.2, 1.1)


def abords(m):
    m.meule(9.4, -23.4, 0.0, 3.1, 1.0, Matrix.Rotation(-.0, 4, "X")), m.col((9.4, -23.4, .5), (5.4, 5.4, 1.1))
    m.meule(12.2, -20.9, 3.2, 3.0, 1.0, Matrix.Rotation(math.radians(38), 4, "Z") @ Matrix.Rotation(math.radians(-104), 4, "X") @ Matrix.Translation((0, 0, -.5)))
    m.col((12.0, -20.6, 3.1), (5.6, 1.4, 6.2), 38)
    m.pile_sacs(-9.6, -23.2, 0, 3, 3, 22, 1)
    for p in ((-6.2, -25.0, 1.1), (7.0, -26.2, 1.0), (-12.6, -25.6, .95)):
        m.sac(p[0], p[1], 0, p[2])
    m.sac(-7.6, -27.0, 0, 1.05, "Farine")
    for p in ((0, -25, 3.4), (-7, -26, 2.4), (6, -24.4, 2.0), (-27, -10.5, 3.2), (-21, -11, 2.0)):
        m.tas_farine(*p[:2], .02, p[2], .22)
    m.banc(16.8, -17.6, 5.4, 42)
    m.tonneau(-15.4, -19.8), m.caisse(-17.6, -17.6, 0, (2.2, 2, 1.7), 30, "Ble")
    m.point("meuniere", 6.4, -28.5, 0), m.point("charrette", -27, -18, 0)


@modele("grand_moulin_ailes", "piece_mobile", "Six ailes entoilées. Origine au moyeu, tourner autour de Y (axe de façade) ; à poser au point donné par `mobiles` de grand_moulin.", B.teintes(pieces=dict(Trim="Trim")),
        groupe="grand_moulin", prof=80.0, maxi=12000, lod=True, plus=dict(axe="Y", hors_sol=True))
def ailes(m):
    m.cyl("Wood", (0, 1.6, 0), (0, -1.6, 0), 1.5, 1.35, 14), m.cyl("Trim", (0, -1.4, 0), (0, -2.4, 0), .9, .5, 12)
    for y in (-.9, .9):
        m.tour("Trim", [(1.3, -.2), (1.62, -.2), (1.62, .2), (1.3, .2)], 16, 0, y, 0, m=RX)
    L = 42.0
    for i in range(6):
        with m.a(0, 0, 0, 0, Matrix.Rotation(TAU * i / 6, 4, "Y")):
            m.poutre("Wood", (0, 0, .8), (0, -.5, L), 1.1, 1.0, haut=(0, 1, 0), fin=.45, g=.02, n=2)
            pas = 14 if not m.lod else 4
            for x, w in ((-1.6, .26), (3.1, .24), (6.2, .3)):
                m.poutre("WoodB", (x, .25 - .16 * x, 7), (x * .95, -.25 - .12 * x, L - .8), w, w)
            for k in range(pas):
                z = lerp(7.3, L - 1.2, k / (pas - 1))
                m.poutre("WoodB", (-1.8, .5 - z * .01, z), (6.4, -.75 - z * .008, z), .22, .3)
            zf = L - 1.6 if i != 4 else 27.0                                                                 # une toile est à moitié ferlée
            nu, nv = (4, 7) if not m.lod else (1, 2)
            for u0, u1, cle in ((0, .72, "Cloth"), (.72, 1, "AccentB")):                                       # lé bleu passé au bord
                P, F = [], []
                for v in range(nv + 1):
                    z = lerp(7.6, zf, v / nv)
                    for u in range(nu + 1):
                        q = lerp(u0, u1, u / nu)
                        P.append((6.3 * q, .02 - .16 * 6.3 * q - .012 * z - .32 - .55 * math.sin(math.pi * q) * (.6 + .4 * math.sin(v * 1.9)), z))
                for v in range(nv):
                    for u in range(nu):
                        a = v * (nu + 1) + u
                        F.append((a, a + 1, a + nu + 2, a + nu + 1))
                m.toile(cle, P, F, .12)
            if i == 4:
                m.tube("Cloth", [(q, -.9 - .16 * q - .12 * math.sin(q * 3), zf + .45) for q in (0, 1.2, 2.4, 3.6, 4.8, 6.2)], .62, 7)
            if not m.lod:
                for u, z in ((1.6, 14 + i * 3.1), (3.6, 31 - i * 2.3)):                                         # pièces cousues
                    m.bc(("ClothB", "AccentB", "Rouge")[(i + int(z)) % 3], u, -.98 - .16 * u - .012 * z, z, 1.7, .22, 2.1, g=.05)
    m.point("axe", 0, 0, 0)


@modele("grand_moulin_gouvernail", "piece_mobile", "Petit rotor arrière qui oriente la calotte. Origine au moyeu, tourner autour de X.", B.teintes(pieces=dict(Trim="Trim", WoodB="WoodB", Accent="WoodB")),
        groupe="grand_moulin", prof=20.0, plus=dict(axe="X", hors_sol=True))
def gouvernail(m):
    m.cyl("Wood", (-1.2, 0, 0), (1.2, 0, 0), .55, .55, 12), m.cyl("Trim", (-1.5, 0, 0), (1.5, 0, 0), .2, .2, 8)
    for i in range(8):
        with m.a(0, 0, 0, 0, Matrix.Rotation(TAU * i / 8, 4, "X")):
            m.poutre("Wood", (0, 0, .3), (0, 0, 5.8), .3, .3)
            m.hexa("Accent" if i % 2 else "WoodB", [(-.35, -.5, 1.9), (.25, .5, 1.9), (.35, .44, 1.9), (-.25, -.56, 1.9)], [(-.6, -1.2, 6.0), (.5, 1.2, 6.0), (.6, 1.14, 6.0), (-.5, -1.26, 6.0)])


# ================================================================================================ intérieur du moulin
def dedans(z):
    return R(z) - EP


def engrenage(m, r, n, ep=.9, cle="Wood", dent="WoodB", rayons=4, couronne=1.0, dl=.7, face=False):
    """Roue dentée d'axe Z local ; face : dents perpendiculaires au plan (rouet)."""
    m.tour(cle, [(r - couronne, -ep / 2), (r, -ep / 2), (r, ep / 2), (r - couronne, ep / 2), (r - couronne, -ep / 2)], 36, bouchons=False)
    if not m.lod:
        m.tour("Trim", [(r - couronne * .5 - .14, ep / 2 - .02), (r - couronne * .5 + .14, ep / 2 - .02), (r - couronne * .5 + .14, ep / 2 + .1), (r - couronne * .5 - .14, ep / 2 + .1), (r - couronne * .5 - .14, ep / 2 - .02)], 36, bouchons=False)
    for i in range(n):
        a = TAU * i / n
        with m.a(0, 0, 0, math.degrees(a)):
            if face:
                m.bx(dent, r - couronne * .75, -.2, ep / 2, couronne * .5, .4, dl)
            else:
                m.bx(dent, r - .1, -.22, -ep * .36, dl, .44, ep * .72)
    for i in range(rayons):
        a = math.pi * i / rayons
        c, s = math.cos(a) * (r - couronne * .5), math.sin(a) * (r - couronne * .5)
        m.poutre(cle, (-c, -s, (i % 2) * .12), (c, s, (i % 2) * .12), .75, .6)


def planche_ok(z, trou, r0=0.0):
    ri = dedans(z) + .35

    def ok(x, y):
        r = math.hypot(x, y)
        if r > ri or r < r0:
            return False
        if trou and r > trou[2]:
            a = math.degrees(math.atan2(y, x))
            return not (trou[0] < (a - trou[0]) % 360 + trou[0] < trou[1])
        return True
    return ok, ri


def plancher(m, z, trou, r0=0.0, tremies=()):
    """Plancher de planches découpé au cercle ; trou = (angle0, angle1, rayon) pour l'escalier. Collisions par bandes de deux studs."""
    ok, ri = planche_ok(z, trou, r0)

    def bandes(larg, pas=.25):
        n = math.ceil(2 * ri / larg)
        for i in range(n):
            x0 = -ri + i * larg
            y, deb = -ri, None
            while y < ri + pas:
                v = all(ok(x, y) for x in (x0 + larg * .25, x0 + larg * .75))
                if v and deb is None:
                    deb = y
                if not v and deb is not None:
                    if y - deb > .6:
                        yield x0, deb - pas / 2, y - pas / 2
                    deb = None
                y += pas
    for x, a, b in bandes(1.15):
        cc = [a] + ([lerp(a, b, m.u(.3, .7))] if b - a > 12 else []) + [b]
        for p, q in zip(cc, cc[1:]):
            m.bx("Sol", x + .03, p + .02, z - .35 + m.u(-.03, .03), 1.09, q - p - .04, .35)
    for x, a, b in bandes(2.0):
        m.col((x + 1, (a + b) / 2, z - .4), (2, b - a, .8))
    for k in range(-3, 4):                                                                                    # solives
        y = k * 4.4 + .6
        x, deb = -ri, None
        while x < ri + .3:
            v = ok(x, y)
            if v and deb is None:
                deb = x
            if not v and deb is not None:
                m.poutre("Wood", (deb, y, z - .95), (x, y, z - .95), .7, 1.1, g=.03)
                deb = None
            x += .3
    if trou:                                                                                                  # chevêtre et garde-corps de la trémie
        a0, a1, r = trou
        arc(m, r + .1, a0, a1, z - .5, "Wood", .5, 1.1)
        rambarde(m, r - .1, a0 - 1, a1 - 12, z)
        p, q = pol(r, a0, z), pol(ri - .4, a0, z)
        m.garde_corps(p[:2], q[:2], 3.6, z, col=False)
        c = (Vector(p) + Vector(q)) / 2
        m.col((c.x, c.y, z + 2), ((Vector(q) - Vector(p)).length, .5, 4), a0)


def arc(m, r, a0, a1, z, cle, w, h):
    n = max(1, round((a1 - a0) / 9))
    for i in range(n):
        m.poutre(cle, pol(r, lerp(a0, a1, i / n), z), pol(r, lerp(a0, a1, (i + 1.04) / n), z), w, h)


def rambarde(m, r, a0, a1, z, h=3.7, col=True):
    n = max(1, round((a1 - a0) / 15))
    for i in range(n + 1):
        m.poutre("Wood", pol(r, lerp(a0, a1, i / n), z), pol(r, lerp(a0, a1, i / n), z + h + .2), .4)
    arc(m, r, a0, a1, z + h, "Wood", .34, .34), arc(m, r, a0, a1, z + .6, "WoodB", .22, .26), arc(m, r, a0, a1, z + 2.1, "WoodB", .22, .26)
    if col:
        m.col_anneau(r - .25, r + .25, z, z + 4, a0, a1)


def helice(m, a0, a1, z0, z1, larg=3.9, n=16):
    """Escalier tournant le long du mur (sens direct) : marches pleines, limon, main courante, rampes de collision."""
    def rr(z):
        return dedans(z + 1.5) - .1
    for i in range(n):
        a, b, z = lerp(a0, a1, i / n), lerp(a0, a1, (i + 1.3) / n), z0 + (z1 - z0) * (i + 1) / n
        r = rr(z)
        m.anneau_plat("Sol", r - larg, r + .1, z - .28, z, a, b, 1)
        m.anneau_plat("Wood", r - larg + .15, r, z - (z1 - z0) / n - .1, z - .28, a, a + .7, 1)
    k = 8
    for i in range(k):
        t0, t1 = i / k, (i + 1) / k
        za, zb = lerp(z0, z1, t0), lerp(z0, z1, t1)
        p, q = pol(rr(za) - larg, lerp(a0, a1, t0), za), pol(rr(zb) - larg, lerp(a0, a1, t1), zb)
        m.poutre("Wood", p, q, .32, 1.2)
        m.poutre("Wood", (*p[:2], za), (*p[:2], za + 4.3), .32), m.poutre("Wood", (*p[:2], za + 4.2), (*q[:2], zb + 4.2), .26, .36)
        m.poutre("WoodB", (*p[:2], za + 2.4), (*q[:2], zb + 2.4), .16, .2)
        ma, mb = rr(za) - larg / 2, rr(zb) - larg / 2
        m.col_rampe(pol(ma, lerp(a0, a1, t0) - (3 if i == 0 else .6), za - (.3 if i == 0 else 0)), pol(mb, lerp(a0, a1, t1) + .6, zb), larg, .8)
        p2, q2 = Vector(p), Vector(q)
        c = (p2 + q2) / 2
        if i:
            m.col((c.x, c.y, c.z + 2.4), (.3, (q2 - p2).to_2d().length, 3.2), (lerp(a0, a1, t0) + lerp(a0, a1, t1)) / 2)


VOLEES = [(18, 122, .25, Z1), (150, 256, Z1, Z2), (282, 402, Z2, Z3)]
TREMIES = [(58, 124, 11.6), (190, 258, 10.1), (322, 404, 8.6)]
DEDANS = B.teintes(pieces=B.INTERIEUR)
ROUES = "Roues dentées en bois, à faire tourner avec les ailes : "


def meules(m, a, ouvert=False):
    """Paire de meules : bâti, archure cerclée, trémie de grain, petit fer et lanterne qui engrène le hérisson."""
    x, y, _ = pol(6.9, a)
    with m.a(x, y, Z1, a + 90):
        for s in (-1, 1):
            for q in (-1, 1):
                m.poutre("Wood", (s * 2.6, q * 2.6, 0), (s * 2.6, q * 2.6, 1.3), .8)
            m.poutre("Wood", (s * 2.6, -3.1, 1.3), (s * 2.6, 3.1, 1.3), .7, .8), m.poutre("Wood", (-3.1, s * 2.6, 1.35), (3.1, s * 2.6, 1.35), .7, .8)
        m.meule(0, 0, 1.55, 2.9, 1.0, cle="StoneB")
        if ouvert:                                                                                             # meule levée pour être rhabillée
            m.meule(0, 1.2, 6.3, 2.85, .9, Matrix.Rotation(math.radians(98), 4, "X") @ Matrix.Translation((0, 0, -.4)), cle="StoneB")
            m.poutre("Wood", (-4.0, 1.4, 0), (-4.0, 1.4, 11.2), .8), m.poutre("Wood", (-4.2, 1.4, 11), (1.2, 1.4, 11), .7, .9), m.poutre("Wood", (-4.0, 1.4, 7.4), (-1.6, 1.4, 10.8), .5)
            m.cyl("Trim", (0, 1.4, 11), (0, 1.4, 9.3), .14, n=6), m.anneau("Trim", (0, 1.35, 6.3), 3.0, .16, 20, 5, "Y")
            m.bc("WoodB", 1.6, -1.6, 2.75, .3, 1.4, .24, 30), m.bc("Trim", 1.9, -1.2, 2.8, .8, .3, .34, 30)       # marteau à rhabiller
            m.col((0, 0, 1.3), (6, 6, 2.6)), m.col((0, 1.2, 6.2), (5.8, 1.3, 6)), m.col((-4, 1.4, 5.6), (.9, .9, 11.2)), m.col((-1.5, 1.4, 11), (5.4, .8, 1))
        else:
            m.tour("WoodB", [(3.35, 1.5), (3.4, 1.6), (3.3, 4.0), (3.1, 4.15), (.6, 4.2)], 22)
            for q in (1.9, 3.6):
                m.tour("Trim", [(3.32, q - .15), (3.47, q - .15), (3.44, q + .15), (3.28, q + .15), (3.32, q - .15)], 22, bouchons=False)
            for s in (-1, 1):
                for q in (-1, 1):
                    m.poutre("Wood", (s * 1.9, q * 1.9, 4.1), (s * 1.75, q * 1.75, 7.4), .32)
                m.poutre("Wood", (s * 1.75, -1.9, 6.6), (s * 1.75, 1.9, 6.6), .3), m.poutre("Wood", (-1.9, s * 1.75, 6.6), (1.9, s * 1.75, 6.6), .3)
            c = [(-.45, -.45, 4.7), (.45, -.45, 4.7), (.45, .45, 4.7), (-.45, .45, 4.7)]
            h = [(-2.0, -2.0, 7.9), (2.0, -2.0, 7.9), (2.0, 2.0, 7.9), (-2.0, 2.0, 7.9)]
            m.hexa("WoodB", c, h)
            m.hexa("Ble", [(p[0] * .9, p[1] * .9, 7.7) for p in h], [(p[0] * .45, p[1] * .45, 8.45) for p in h])
            for p, q in zip(h, h[1:] + h[:1]):
                m.poutre("Wood", p, q, .26, .5)
            m.cyl("Trim", (0, 0, 8), (0, 0, 12.6), .22, n=8)
            with m.a(0, 0, 12.6):                                                                                # lanterne
                for z in (-.7, .6):
                    m.tour("Wood", [(1.25, z), (1.25, z + .25), (.05, z + .25)], 14)
                for i in range(8):
                    m.cyl("WoodB", (.95 * math.cos(TAU * i / 8), .95 * math.sin(TAU * i / 8), -.5), (.95 * math.cos(TAU * i / 8), .95 * math.sin(TAU * i / 8), .7), .15, n=5)
            m.col((0, 0, 2.1), (6.4, 6.4, 4.2)), m.col((0, 0, 6.2), (4, 4, 4)), m.col((0, 0, 12.6), (2.4, 2.4, 1.8)), m.col((0, 0, 10), (.6, .6, 4))


@modele("grand_moulin_interieur", "interieur", "Intérieur du grand moulin, même origine que grand_moulin : farine et sacs au sol, meules à 16, greniers à 32, coursive des engrenages à 48. Pièces mobiles : rouet (axe Y) et grand arbre (axe Z).",
        DEDANS, groupe="grand_moulin", maxi=40000, pieces=8, visitable=True, prof=0.0,
        plus=dict(mobiles=[dict(nom="rouet", fichier="grand_moulin_rouet.glb", pivot=[0, 0, 70], axe="Y", rapport=1.0), dict(nom="arbre", fichier="grand_moulin_arbre.glb", pivot=[0, 0, 0], axe="Z", rapport=2.9)]))
def interieur(m):
    for v, t in zip(VOLEES, TREMIES):
        helice(m, *v)
    plancher(m, Z1, TREMIES[0]), plancher(m, Z2, TREMIES[1], 1.6), plancher(m, Z3, TREMIES[2], 7.4)
    rambarde(m, 7.6, 44, 322, Z3)
    for y in (-1.5, 1.5):                                                                                       # croisée qui tient le grand arbre
        m.poutre("Wood", (-12.6, y, Z3 - .8), (12.6, y, Z3 - .8), .9, 1.3)
    m.col((0, 0, Z3 - .8), (25, 4, 1.4)), m.col((0, 0, 44), (1.8, 1.8, 36))
    for y in (-9.4, 9.0):
        x = math.sqrt(13.3 ** 2 - y * y)
        m.poutre("Wood", (-x, y, 68.2), (x, y, 68.2), 1.2, 1.5)
        m.bc("Stone", 0, y, 69.0, 2.4, 1.3, .7), m.col((0, y, 68.2), (2 * x, 1.2, 1.5))
    # ---- rez-de-chaussée
    for a in (210, 330):                                                                                        # conduits de farine et maies
        x, y, _ = pol(6.9, a)
        m.poutre("WoodB", (x, y, Z1 - .3), (x, y, 6.0), 1.2, 1.2), m.poutre("Cloth", (x, y, 6.2), (x, y, 4.2), .9, .9, fin=.8)
        m.col((x, y, 10), (1.3, 1.3, 12))
        for z in (7, 10.5, 14):
            m.bc("Trim", x, y, z, 1.34, 1.34, .22)
        with m.a(x, y, .25, 90):
            m.hexa("WoodB", [(-1.9, -1.2, .5), (1.9, -1.2, .5), (1.9, 1.2, .5), (-1.9, 1.2, .5)], [(-2.4, -1.7, 3.0), (2.4, -1.7, 3.0), (2.4, 1.7, 3.0), (-2.4, 1.7, 3.0)])
            for p, q in (((-2.4, -1.7), (2.4, -1.7)), ((2.4, -1.7), (2.4, 1.7)), ((2.4, 1.7), (-2.4, 1.7)), ((-2.4, 1.7), (-2.4, -1.7))):
                m.poutre("Wood", (*p, 3.05), (*q, 3.05), .34, .4)
            m.hexa("Farine", [(-2.2, -1.5, 2.9), (2.2, -1.5, 2.9), (2.2, 1.5, 2.9), (-2.2, 1.5, 2.9)], [(-.7, -.5, 4.1), (.7, -.5, 4.1), (.7, .5, 4.1), (-.7, .5, 4.1)])
            for s in (-1, 1):
                for q in (-1, 1):
                    m.poutre("Wood", (s * 2.1, q * 1.4, 0), (s * 2.3, q * 1.6, 2.8), .36)
            m.col((0, 0, 1.7), (4.8, 3.4, 3.4))
    m.table(-1.5, 11.6, 8, 3, 0, 3.3, .25), m.bougie(1.2, 11.4, 3.55), m.livre_compte(-2.6, 11.2, 3.58), m.tabouret(-2.4, 8.9, .25)
    m.balance(-.6, 12, 3.55)
    m.pile_sacs(-14.2, -5.4, .25, 3, 5, 112), m.pile_sacs(-15.2, 2.4, .25, 3, 4, 82), m.pile_sacs(-12.6, 9.0, .25, 2, 3, 58)
    m.pile_sacs(13.2, -6.8, .25, 2, 2, -118)
    for p in ((-9.4, -9.6), (-8.4, -12.0), (10.6, -10.6)):
        m.sac(*p, .25)
    m.sac(-4.0, -7.6, .25, 1.0, "Farine"), m.sac(9.8, -1.2, .25, 1.0, "Farine")
    for p in ((-6, -3.4, 3.2), (6, -3.4, 3.0), (0, 6, 2.4), (-3, -10, 1.8)):
        m.tas_farine(*p[:2], .26, p[2], .16)
    with m.a(*pol(17.3, 196)[:2], .25, 196 - 90):
        m.poutre("WoodB", (0, -.4, 0), (.6, -.1, 6.4), .16), m.tour("Paille", [(.75, 0), (.55, .9), (.16, 1.5)], 8, 0, -.4, 0)      # balai
    for a, z in ((-60, 10.5), (-120, 10.5), (165, 10.5)):
        applique(m, a, z)
    for a, z, lg, n in ((150, 6.2, 6.5, 2), (238, 6.4, 5.0, 1), (-42, 6.0, 5.0, 2)):
        rayonnage(m, a, z, lg, n)
    outils(m, 172, .25), outils(m, -62, .25), tamis(m, 188, 9.5), tamis(m, 196, 8.2, .9), tamis(m, 126, 11.4)
    outils(m, 128, Z1), rayonnage(m, -32, Z1 + 6, 5, 2), tamis(m, 137, Z1 + 8.6), tamis(m, 14, Z1 + 11, .9)
    rayonnage(m, 122, Z2 + 6, 4.5, 2), outils(m, 178, Z2), tamis(m, 188, Z2 + 8, .9)
    # ---- plancher des meules
    meules(m, 330), meules(m, 210), meules(m, 90, True)
    m.pile_sacs(*pol(12.6, 296)[:2], Z1, 2, 2, 296 + 90)
    m.sac(*pol(11.6, 262)[:2], Z1, 1.0, "Ble"), m.sac(*pol(12.8, 36)[:2], Z1), m.sac(*pol(13.4, 44)[:2], Z1, .9)
    m.tas_farine(3.4, -8.6, Z1 + .01, 2.4, .14), m.tas_farine(-9, -7.6, Z1 + .01, 1.8, .14)
    for a in (-60, 130, 255):
        applique(m, a, Z1 + 9)
    # ---- greniers
    for a, r in ((20, 7.0), (100, 7.2), (320, 7.4)):
        x, y, _ = pol(r, a)
        with m.a(x, y, Z2, a + 90):
            m.coffre_grain(5.2, 4.4, 4.6)
    m.pile_sacs(*pol(10.6, 150)[:2], Z2, 2, 3, 150 + 90), m.pile_sacs(*pol(10.8, 60)[:2], Z2, 2, 2, 60 + 90)
    with m.a(*pol(5.4, 268)[:2], Z2, 0):                                                                               # treuil du monte-sacs
        for s in (-1, 1):
            m.poutre("Wood", (s * 2.2, -.9, 0), (s * 2.2, 0, 4.2), .4), m.poutre("Wood", (s * 2.2, .9, 0), (s * 2.2, 0, 4.2), .4)
        m.cyl("Wood", (-2.6, 0, 4.0), (2.6, 0, 4.0), .55, n=10), m.cyl("Paille", (-1.3, 0, 4.0), (1.3, 0, 4.0), .72, n=10)
        m.roue(3.0, 0, 4.0, 1.7, 6), m.col((0, 0, 2.4), (6, 2, 4.8))
    with m.a(*pol(10.2, -62)[:2], Z2, -62 + 90):                                                                       # paillasse du garçon meunier
        m.bx("WoodB", -3.2, -1.6, .2, 6.4, 3.2, .5), m.biseau("Cloth", (0, 0, 1.0), (6.0, 3.0, .8), .25), m.biseau("AccentB", (.8, 0, 1.45), (4.2, 3.2, .4), .15), m.biseau("Cloth", (-2.4, 0, 1.6), (1.1, 2.2, .5), .2)
        m.col((0, 0, .8), (6.4, 3.2, 1.6))
    for a in (-100, 85, 185):
        applique(m, a, Z2 + 9)
    # ---- coursive des engrenages
    m.caisse(*pol(10.4, 120)[:2], Z3, (2.2, 1.7, 1.5), 30), m.seau(*pol(10.3, 137)[:2], Z3), m.tabouret(*pol(10.2, 250)[:2], Z3)
    m.bougie(*pol(10.4, 118)[:2], Z3 + 1.5)
    for a in (60, 175, 290):
        applique(m, a, Z3 + 8, 26)
    m.point("meules", 0, -8, Z1), m.point("grenier", 0, 6, Z2), m.point("engrenages", *pol(10.2, 200)[:2], Z3)


def rayonnage(m, a, z, lg, n):
    with m.a(0, 0, 0, a - 90):
        m.etagere(0, dedans(z) - .35, z, lg, n, 2.2, 1.3)
        m.col((0, dedans(z) - 1.0, z + (n - 1) * 1.1), (lg, 1.3, .4 + (n - 1) * 2.2))


def tamis(m, a, z, r=1.2):
    """Tamis de meunier accroché au mur."""
    with m.a(0, 0, 0, a - 90), m.a(0, dedans(z) - .05, z, 0, RX):
        m.tour("WoodB", [(r - .12, 0), (r, 0), (r, .55), (r - .12, .55), (r - .12, 0)], 16, bouchons=False), m.tour("Cloth", [(r - .1, .1), (r - .1, .18)], 14)


def outils(m, a, z):
    """Râtelier : pelle à farine, balai, crochet."""
    with m.a(0, 0, 0, a - 90), m.a(0, dedans(z + 4) - .2, z):
        m.bc("Wood", 0, -.1, 5.4, 4.4, .3, .5)
        for x, g in ((-1.5, 0), (0, 1), (1.4, 0)):
            m.poutre("WoodB", (x, -.7, .9), (x + .1, -.35, 6.4), .18)
            if g:
                m.tour("Paille", [(.62, 0), (.5, .8), (.14, 1.4)], 8, x, -.75, 0)
            else:
                m.hexa("WoodB", [(x - .55, -1.05, 0), (x + .55, -1.05, 0), (x + .55, -.9, 0), (x - .55, -.9, 0)], [(x - .45, -.75, 1.6), (x + .45, -.75, 1.6), (x + .45, -.55, 1.6), (x - .45, -.55, 1.6)])
        m.col((0, -.6, 3.2), (4.2, 1, 6.4))


def applique(m, a, z, portee=30):
    with m.a(0, 0, 0, a - 90), m.a(0, dedans(z) + .1, z):
        m.potence(1.4, 1.2)
    m.lumiere(*pol(dedans(z) - 2.2, a, z - .5), portee, 1.5)


@modele("grand_moulin_rouet", "piece_mobile", ROUES + "arbre des ailes et rouet, origine sur l'axe, tourner autour de Y.", DEDANS, groupe="grand_moulin", prof=20.0, plus=dict(axe="Y", hors_sol=True))
def rouet(m):
    m.cyl("Wood", (0, -14.2, 0), (0, 10.4, 0), 1.0, .85, 12)
    for y in (-9.4, -4.4, -1.6, 9.0):
        m.cyl("Trim", (0, y - .25, 0), (0, y + .25, 0), 1.08, n=14)
    with m.a(0, -3.0, 0, 0, Matrix.Rotation(-math.pi / 2, 4, "X")):
        engrenage(m, 7.0, 44, 1.0, dl=.75, face=True, couronne=1.3)
        m.tour("Trim", [(7.0, -.5), (7.14, -.5), (7.14, .3), (7.0, .3), (7.0, -.5)], 36, bouchons=False)


@modele("grand_moulin_arbre", "piece_mobile", ROUES + "grand arbre debout, petite couronne en haut et hérisson des meules en bas, origine au sol, tourner autour de Z.", DEDANS, groupe="grand_moulin", prof=0.0, plus=dict(axe="Z", hors_sol=True))
def arbre(m):
    m.tour("Wood", [(.95, 27.2), (.95, 62.2)], 8), m.cyl("Trim", (0, 0, 26.4), (0, 0, 27.4), .35, n=8), m.cyl("Trim", (0, 0, 62), (0, 0, 65), .3, n=8)
    for z in (30.5, 46.2, 50, 58):
        m.tour("Trim", [(.9, z - .25), (1.05, z - .25), (1.05, z + .25), (.9, z + .25), (.9, z - .25)], 8, bouchons=False)
    with m.a(0, 0, 28.6):
        engrenage(m, 5.3, 34, 1.0, dl=.55, couronne=1.0)
    with m.a(0, 0, 61.4):
        engrenage(m, 2.5, 16, .9, dl=.45, couronne=.8, rayons=2)


# ================================================================================================ bouche de la cave
CAVE = B.teintes(pieces=dict(Trim="Trim", WoodB="WoodB", Glow="Glow", Glass="Glow", Papier="Cloth"), Rock=((226, 200, 152), "Rock"), RockB=((206, 176, 128), "Rock"), Brume=((232, 236, 238), "Brume"),
                 Stone=((214, 188, 142), "Rock"), StoneB=((228, 206, 162), "Rock"), StoneC=((204, 172, 122), "Rock"), StoneD=((214, 198, 166), "Rock"), Terre=((176, 148, 108), "Rock"), Charbon=((58, 52, 50), "Rock"), _ao=.5)


@modele("cave_entree", "entree_donjon", "Bouche de la cave, sous la butte du moulin : strates de pierre blonde, trois cadres d'étais, brume rasante (pièce Brume, à rendre transparente) et rubans tirés vers l'extérieur par le souffle. Passage libre de 10,6 x 12,3 studs. "
        "Poser contre un talus : l'arrière est un rocher fermé. Le fond du couloir est noir ; point `donjon` pour le passage.", CAVE, maxi=30000, pieces=8, visitable=True, lod=True,
        plus=dict(transparence=dict(Brume=.82), sans_collision=["Brume", "Cloth"]))
def cave(m):
    V, F, boites = Ro.rocher(m.lod)
    B.bmesh_vers(m, "Rock", V, F)
    m.post["Rock"] = Ro.teinte
    for c, t in boites:
        m.col(c, t)
    # étais : trois cadres, coins, lambris de planches
    det = not m.lod
    for i, (y, w, h, inc) in enumerate(((-14.8, 6.1, 13.2, .25), (-7.4, 6.0, 13.0, -.2), (0, 5.9, 12.9, .15))):
        for s in (-1, 1):
            m.poutre("Wood", (s * (w + .1), y, -1), (s * w, y + inc, h), 1.15, 1.2, g=.06, n=2)
            m.col((s * w, y, h / 2), (1.15, 1.2, h))
            if det:
                m.poutre("Wood", (s * (w - .3), y + inc * .8, h - 3.0), (s * (w - 2.6), y + inc, h - .2), .6, .7)
                m.pierre("StoneD", (s * (w + .5), y - .7, .3), (1.9, 1.6, 1.3), m.u(0, 90))
                for z in (3.2, 7.6):
                    m.bc("Trim", s * w, y + inc * z / h, z, 1.32, 1.36, .3)
        m.col((0, y, h + .5), (2 * w + 3.3, 1.3, 1.3))
        m.poutre("Wood", (-w - 1.6, y + inc, h + .55), (w + 1.7, y + inc, h + .4 + inc), 1.25, 1.3, g=.05, n=3)
        if det:
            for s in (-1, 1):
                m.bc("WoodB", s * (w - .1), y + inc, h + 1.35, 1.3, 1.0, .5, 8 * s, .05)
    if det:
        for y0 in (-14.0, -6.6):
            for s in (-1, 1):
                m.col((s * 6.9, y0 + 3.2, 6.5), (.8, 8.2, 11))
                for k in range(5):
                    if m.rng.random() < .8:
                        z = 2.4 + k * 2.2 + m.u(-.3, .3)
                        m.poutre("WoodB", (s * 6.75, y0 - .8, z), (s * 6.7, y0 + 7.2, z + m.u(-.35, .35)), .25, m.u(1.1, 1.6), g=.06)
            m.col((0, y0 + 3.4, 14.6), (12.6, 8.8, .8))
            for k in range(6):
                x = -5.2 + k * 2.1
                m.poutre("WoodB", (x, y0 - 1, 14.45), (x + m.u(-.3, .3), y0 + 7.4, 14.3), m.u(1.3, 1.8), .25, haut=(0, 0, 1), g=.05)
    souffle(m)


def souffle(m):
    """Tout ce qui montre que la cave expire : rubans et toiles tendus vers dehors, falots penchés, brume qui coule sur le sol."""
    d = (.05, -1, .02)
    for i, (x, y, z, lg, la, c) in enumerate(((-4.6, -15.5, 12.7, 6.4, 1.0, "AccentB"), (-2.9, -15.5, 12.8, 4.6, .8, "Cloth"), (-.9, -15.5, 12.9, 7.4, 1.1, "Cloth"), (1.3, -15.5, 12.8, 5.2, .8, "AccentB"),
                                              (3.0, -15.5, 12.7, 6.8, 1.0, "ClothB"), (4.7, -15.5, 12.6, 4.4, .8, "Cloth"), (-5.4, -15.4, 7.4, 3.6, .6, "Rouge"), (5.5, -15.4, 8.6, 4.0, .6, "AccentB"),
                                              (-3.6, -8.0, 12.5, 4.6, .8, "Cloth"), (2.2, -8.0, 12.5, 5.4, .9, "AccentB"))):
        m.ruban((x, y, z), d, lg, la, c, 8, .55, .3)
    if not m.lod:
        for s in (-1, 1):                                                                                        # falots couchés par le souffle
            with m.a(s * 5.0, -15.7, 11.6, 0, Matrix.Rotation(-.75, 4, "X")):
                m.cyl("Trim", (0, 0, .4), (0, 0, 1.3), .05, n=5), m.falot(1.25)
        for s, y0 in ((-1, -13.5), (1, -5.5)):
            with m.a(s * 4.9, y0, 11.4, 0, Matrix.Rotation(-.6, 4, "X")):
                m.falot(1.1)
        # offrandes de la meunière : sacs ouverts, pains, traînée de farine vers le fond
        m.sac(9.0, -21.6, 0, 1.1, "Farine"), m.sac(11.0, -21.8, 0, 1.0), m.sac(9.8, -23.6, 0, .95), m.pile_sacs(-10.6, -22.4, 0, 2, 2, 24)
        for i in range(8):
            m.tas_farine(3.2 * math.sin(i * 1.3) * .6, -22 + i * 3.6, .2, m.u(.6, 1.2), .14)
        m.caisse(4.0, -14.2, .15, (2.2, 1.6, 1.2), 12, None)
        for i in range(3):
            m.miche(3.4 + i * .62, -14.2 + .2 * (i % 2), 1.36, .48)
        # girouette de fortune plantée devant, qui pointe à contre-vent
        m.poutre("Wood", (-9.6, -24.6, -1), (-9.4, -24.8, 7.2), .4), m.girouette(-9.4, -24.8, 7.0, .8, "fleche", -90)
        m.poutre("WoodB", (14.4, -22.8, -1), (14.2, -22.9, 5.2), .4)
        m.bc("Accent", 14.2, -23.2, 4.3, 3.6, .25, 1.9, 6, .05), m.bc("Cloth", 14.2, -23.42, 4.3, 2.6, .1, 1.1, 6)
    for x, y, z, rx, ry, h, a in ((-1.4, -13, .7, 1.5, 10.0, .7, 3), (1.8, -19, .55, 1.7, 9.0, .6, -6), (-3.4, -22, .45, 1.2, 7.0, .5, 9), (3.8, -11, 1.2, 1.1, 8.0, .7, -3), (.2, -2, 1.8, 1.8, 7.0, .9, 0), (-2.6, -6, 3.0, .9, 6.0, .5, -4),
                                 (2.4, -27, .35, 1.3, 4.5, .4, -16)):
        Ro.brume(m, x, y, z, rx, ry, h, a)
    m.point("donjon", 0, 8.0, .4)
    m.point("brume", 0, -14, .6), m.point("souffle", 0, 4, 6), m.point("bouche", 0, -20, .2)
    m.lumieres.append(dict(position=[0, 4, 4], couleur=[150, 190, 230], portee=18, intensite=.5))
