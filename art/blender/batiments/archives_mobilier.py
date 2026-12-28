"""Archives Ensablées : mobilier courant (statues, lampes, rayonnages, jarres, tissus, sabliers, débris)."""
from archives_base import *  # noqa: F401,F403
from archives_base import D, Matrix, Vector, TAU, math, noise, piece


def verre_sablier(k, h, r, z0=0.0, m=None, verre="Verre", plein=.45, n=20):
    """Ampoule double : verre, sable du haut et du bas."""
    def R(t):
        return r * (.10 + .90 * math.sin(min(1, abs(2 * t - 1) * 1.08) * math.pi / 2) ** 1.3)
    tour(k, verre, [(R(i / 16), z0 + h * i / 16) for i in range(17)], n, m, bouchons=False)
    c = z0 + h / 2
    p = plein
    tour(k, "Sable", [(R(i / 16 * p) * .93, z0 + .05 * h * 0 + h * i / 16 * p * 1.0) for i in range(0, 9)] + [(0.01, z0 + h * p * .5 + h * .10)], n, m)
    tour(k, "Sable", [(R(.5 + .5 * i / 8 * .55) * .93, c + h * .5 * i / 8 * .55) for i in range(9)] + [(0.01, c + h * .5 * .55 - h * .06)], n, m)


@piece("mobilier")
def sablier(k, H=16, style=0):
    """Sablier monté : deux plateaux moulurés, montants torsadés, ampoule pleine de sable."""
    e = H / 16
    n = 28 if H > 12 else 18
    R = 5.2 * e
    for s, z in ((1, 0), (-1, H)):
        pr = [(R * 1.02, 0), (R * 1.12, .25 * e), (R * 1.12, .7 * e), (R * .98, 1.0 * e), (R * .98, 1.3 * e), (R * .8, 1.7 * e)]
        pr = [(a, z + s * b) for a, b in pr]
        tour(k, "Cuivre" if style != 1 else "BoisClair", pr if s > 0 else pr[::-1], n)
    verre_sablier(k, H - 3 * e, 4.0 * e, 1.5 * e, None, "Verre", .38 if style != 2 else .2, n)
    for i in range(4 if H < 30 else 6):
        a = TAU * i / (4 if H < 30 else 6)
        c = Vector((R * .92 * math.cos(a), R * .92 * math.sin(a), 0))
        tour(k, "Cuivre", [(.34 * e, 1.6 * e), (.55 * e, 2.4 * e), (.3 * e, 3.4 * e), (.42 * e, H * .3), (.3 * e, H * .46), (.7 * e, H * .5), (.3 * e, H * .54), (.42 * e, H * .7), (.3 * e, H - 3.4 * e), (.55 * e, H - 2.4 * e), (.34 * e, H - 1.6 * e)], 10, Matrix.Translation(c))
    tore(k, "Laiton", 1.0 * e, .28 * e, H / 2, 16, 6)
    k.col((0, 0, H / 2), (R * 1.8, R * 1.8, H))


@piece("mobilier")
def socle(k, L=12, h=4, m="GresLisse"):
    bb(k, m, (0, 0, h * .12), (L + 1.6, L + 1.6, h * .24), .25)
    bb(k, m, (0, 0, h * .5), (L, L, h * .6), .3)
    D.moulure(k, "Faience", [(.06, -.6), (.06, .6)], D.cadre_rect(0, 0, L, L, h * .5), True)
    D.moulure(k, m, D.corniche(h * .2, .8, 4), D.cadre_rect(0, 0, L, L, h * .8), True)
    face(k, m, [(-L / 2 - .8, -L / 2 - .8, h), (L / 2 + .8, -L / 2 - .8, h), (L / 2 + .8, L / 2 + .8, h), (-L / 2 - .8, L / 2 + .8, h)], (0, 0, 1))
    k.col((0, 0, h / 2), (L + 1.6, L + 1.6, h))


@piece("statues")
def compteur(k, geste="tablette", m="GresLisse"):
    """Gardien des archives, 18 studs : longue robe plissée, capuche, un sablier à la place du visage."""
    r = k.rng
    plis = lambda a, t, z: 1 + (.055 * math.sin(a * 11 + 1.5 * math.sin(z * .35)) + .03 * math.sin(a * 23)) * max(0, 1 - z / 11.5)
    c = Matrix.Diagonal((1, .78, 1, 1))
    tour(k, m, [(3.9, 0), (3.95, .3), (3.5, 1.2), (3.0, 3.5), (2.6, 6), (2.35, 8), (2.45, 9.5), (2.95, 11.4), (3.05, 12.4), (2.5, 13.4), (1.3, 14.0)], 46, c, plis)
    # écharpe et ceinture de cuivre
    D.tube(k, "Cuivre", [c @ Vector((2.62 * math.cos(a), 2.62 * math.sin(a), 8.1 + .3 * math.sin(a))) for a in (TAU * i / 24 for i in range(25))], .26, 6)
    bb(k, "Cuivre", (0, -2.1, 5.2), (1.5, .35, 5.6), .1)
    for i in range(4):
        bb(k, "Cuivre", (0, -2.34, 3.4 + i * 1.2), (1.0, .3, .5), .08)
    # capuche ouverte devant
    def cap(u, v):
        a = -math.pi / 2 + (.32 + u * (TAU - .64))
        q = 1.75 * math.sin(math.pi * (.16 + .78 * v)) ** .7
        return (q * math.cos(a), q * math.sin(a) * 1.05 + .25 * v, 13.2 + 4.7 * v)
    nappe(k, m, cap, 20, 9, lambda p: Vector((p.x, p.y, .2)))
    nappe(k, m, lambda u, v: tuple(Vector(cap(u, v)) * 1 - Vector((cap(u, v)[0] * .13, cap(u, v)[1] * .13, 0))), 20, 9, lambda p: Vector((-p.x, -p.y, 0)))
    # tête : sablier
    mt = Matrix.Translation((0, -.25, 13.9))
    tour(k, "Cuivre", [(1.0, 0), (1.05, .3), (.8, .5)], 14, mt)
    tour(k, "Ambre", [(.72, .5), (.8, 1.0), (.2, 1.75), (.2, 1.85), (.8, 2.6), (.72, 3.0)], 14, mt)
    tour(k, "Cuivre", [(.8, 3.0), (1.05, 3.2), (1.0, 3.5), (.1, 3.7)], 14, mt)
    # bras et mains
    for s in (-1, 1):
        if geste == "tablette":
            pts = [(s * 2.6, 0, 12.4), (s * 3.5, -.8, 10.2), (s * 2.9, -2.6, 8.9), (s * 1.7, -3.5, 9.3)]
        elif geste == "leve":
            pts = [(s * 2.6, 0, 12.4), (s * 4.0, -.9, 12.6), (s * 4.4, -1.8, 15), (s * 3.6, -2.2, 17.6)]
        else:
            pts = [(s * 2.6, 0, 12.4), (s * 3.4, -.7, 10), (s * 3.0, -1.8, 7.6), (s * 2.7, -2.4, 5.6)]
        q = [Vector(p) for p in pts]
        fin = [q[0].lerp(q[1], .5), q[1], q[1].lerp(q[2], .5), q[2], q[2].lerp(q[3], .6)]
        D.tube(k, m, [q[0]] + fin, lambda t: .95 + .35 * t, 12)
        d = (q[3] - q[2]).normalized()
        D.tube(k, m, [q[3] - d * 1.0, q[3] - d * .1, q[3] + d * .5], lambda t: .42 - .05 * t, 8)
        for f in range(4):
            o = Vector((.16 * (f - 1.5), 0, .1 * f)) if geste != "leve" else Vector((.17 * (f - 1.5), 0, 0))
            D.tube(k, m, [q[3] + d * .3 + o, q[3] + d * 1.0 + o * 1.4 + Vector((0, -.12, .1)), q[3] + d * 1.35 + o * 1.4 + Vector((0, -.05, .35))], .13, 5)
    if geste == "tablette":
        tablette(k, (0, -3.9, 10.6), (3.8, .5, 5.0), "Ecrit", 0, 0, 14)
    elif geste == "leve":
        tore(k, "Cuivre", 3.4, .22, 0, 28, 6, TR(0, -2.4, 19.4, 0, 90))
        bille(k, "Ambre", (0, -2.4, 19.4), 1.1, 12)
    k.col((0, 0, 7), (6.5, 5.2, 14))


@piece("mobilier")
def lampe_pied(k):
    """Torchère de cuivre : trépied griffu, fût torsadé, coupe et ampoule-sablier."""
    for i in range(3):
        a = TAU * i / 3
        D.tube(k, "Cuivre", [(math.cos(a) * q, math.sin(a) * q, z) for q, z in ((.3, 2.6), (1.5, 2.2), (2.3, .9), (2.9, .25), (3.4, .5))], lambda t: .34 - .1 * t, 7)
    tour(k, "Cuivre", [(.55, 2), (.8, 2.6), (.4, 3.2), (.34, 5), (.6, 5.4), (.34, 5.8), (.3, 9.2), (.7, 9.6), (.5, 10), (1.9, 11.2), (2.1, 11.7), (1.3, 11.8)], 16)
    tour(k, "Ambre", [(1.2, 11.8), (1.35, 12.6), (.35, 14), (.35, 14.2), (1.35, 15.6), (1.2, 16.4)], 14)
    tour(k, "Cuivre", [(1.3, 16.3), (1.7, 16.5), (1.3, 17), (.4, 17.6), (.1, 18.6)], 14)
    for i in range(4):
        a = TAU * i / 4
        tube(k, "Cuivre", (1.5 * math.cos(a), 1.5 * math.sin(a), 11.6), (1.5 * math.cos(a), 1.5 * math.sin(a), 16.6), .1, None, 5)
    lampe(k, 0, 0, 14, 50, 1.3)
    k.col((0, 0, 6), (3, 3, 12))


@piece("mobilier")
def lustre(k, Rr=14, L=20):
    """Couronne suspendue : trois anneaux gradués inclinés, ampoules d'ambre, tige."""
    tube(k, "Cuivre", (0, 0, 0), (0, 0, L), .35, None, 8)
    tour(k, "Cuivre", [(.4, -4), (1.6, -3), (2.0, -1.8), (.8, -1), (.8, 1), (1.6, 2), (.4, 3)], 14)
    for q, (r, inc, rz) in enumerate(((Rr, 0, 0), (Rr * .72, 16, 40), (Rr * .46, -22, 100))):
        m = TR(0, 0, -2 + q * 1.5, rz, inc)
        nappe(k, "Cuivre", lambda u, v: (r * math.cos(TAU * u), r * math.sin(TAU * u), -.8 + 1.6 * v), 40, 1, lambda p: Vector((p.x, p.y, 0)), m, True)
        nappe(k, "Cuivre", lambda u, v: ((r - .4) * math.cos(TAU * u), (r - .4) * math.sin(TAU * u), -.8 + 1.6 * v), 40, 1, lambda p: Vector((-p.x, -p.y, 0)), m, True)
        for z, up in ((.8, 1), (-.8, -1)):
            disque(k, "Cuivre", (0, 0, z), r, 40, (0, 0, up), m, r - .4)
        if q == 0:
            for i in range(8):
                a = TAU * i / 8
                c = (r * math.cos(a), r * math.sin(a))
                tour(k, "Cuivre", [(.2, -.9), (1.0, -.2), (1.1, .4), (.6, .5)], 10, TR(*c, .8))
                tour(k, "Ambre", [(.7, .4), (.8, .9), (.2, 1.6), (.8, 2.4), (.65, 2.9), (.05, 3.3)], 10, TR(*c, .8))
                tube(k, "Cuivre", (*c, -1.2), (0, 0, 8), .12, None, 4)
    lampe(k, 0, 0, -8, 60, 1.7)


@piece("mobilier")
def ilot(k, H=40, L=56, v=0):
    """Rayonnage libre à double face : base, casiers pleins, corniche, échelle, rouleaux qui dépassent."""
    r = k.rng
    P_ = 7.0
    bb(k, "Bois", (0, 0, 1), (L + 2, 2 * P_ + 2, 2), .3)
    n = round(L / 14)
    for i in range(n + 1):
        x = -L / 2 + L * i / n
        bb(k, "Bois", (x, 0, 2 + (H - 5) / 2), (1.3, 2 * P_, H - 5), .2)
    ne = max(3, round((H - 6) / 8))
    he = (H - 6) / ne
    for j in range(ne + 1):
        bb(k, "Bois", (0, 0, 2.4 + he * j), (L, 2 * P_ + .4, .8), .15)
    tex = "RayonR" if v != 1 else "RayonT"
    for s in (-1, 1):
        nappe(k, tex, lambda u, w: (-L / 2 + L * u, s * (P_ - 2.4), 2.8 + (H - 6) * w), 1, 1, (0, s, 0))
        for j in range(ne):
            if 2.8 + he * j > 30 and r.random() < .6:
                continue
            for i in range(n):
                x = -L / 2 + L * i / n + 1.4
                while x < -L / 2 + L * (i + 1) / n - 2:
                    g = r.random()
                    if g < .45:
                        for q in range(3):
                            rr = r.uniform(.75, 1.05)
                            a = r.uniform(.2, 1.6)
                            zz = 2.8 + he * j + 1 + (1.7 if q == 2 else 0)
                            xx = x + (1.0 if q == 2 else 2.0 * q)
                            D.tube(k, "Papier", [(xx, s * (P_ - 2.5), zz), (xx, s * (P_ + a - .6), zz)], rr, 7)
                        x += 4.4
                    elif g < .6 and v != 0:
                        for q in range(3):
                            tablette(k, (x + .8 + q * 1.5, s * (P_ - 1), 2.8 + he * j + 2.4), (1.1, 2.6, 4 + r.uniform(-.8, .6)), "Argile", 0, r.uniform(-6, 6), b=.08)
                        x += 5
                    else:
                        x += r.uniform(2, 5)
    D.moulure(k, "Bois", D.corniche(2.6, 2.0, 4), D.cadre_rect(0, 0, L, 2 * P_, H - 3), True)
    face(k, "Bois", [(-L / 2 - 2, -P_ - 2, H - .4), (L / 2 + 2, -P_ - 2, H - .4), (L / 2 + 2, P_ + 2, H - .4), (-L / 2 - 2, P_ + 2, H - .4)], (0, 0, 1))
    for s in (-1, 1):
        nappe(k, "Bois", lambda u, w: (s * (L / 2 + .7), -P_ + 2 * P_ * u, 2 + (H - 5) * w), 1, 1, (s, 0, 0))
        m = TR(s * (L / 2 + .8), 0, 9, 90 * s, 0)
        bb(k, "Cuivre", (0, -.3, 0), (6, .5, 8), .15, 0, m)
        quad(k, "Ecrit", (-2.5, -.6, -3.4), (2.5, -.6, -3.4), (2.5, -.6, 3.4), (-2.5, -.6, 3.4), m)
    k.col((0, 0, H / 2), (L + 2, 2 * P_ + 1, H))


@piece("mobilier")
def ilot_penche(k, H=80, L=56):
    """Rayonnage effondré : même meuble, étagères vides, cassé, à incliner par la pose (repère au pied)."""
    r = k.rng
    m = TR(0, 0, 0, 0, -33)
    P_ = 7
    for i in range(5):
        x = -L / 2 + L * i / 4
        bb(k, "Bois", (x, 0, H / 2), (1.4, 2 * P_, H), .2, 0, m)
    for j in range(10):
        z = 2 + (H - 4) * j / 9
        for i in range(4):
            if r.random() < .18:
                continue
            bb(k, "Bois", (-L / 2 + L * (i + .5) / 4, r.uniform(-.3, .3), z), (L / 4 - .6, 2 * P_, .9), .15, r.uniform(-2, 2), m)
            if r.random() < .5:
                for q in range(r.randint(2, 5)):
                    a = Vector((-L / 2 + L * i / 4 + 2 + q * 2, -P_ + 1, z + 1.4))
                    D.tube(k, "Papier", [m @ a, m @ (a + Vector((0, 10, 0)))], .95, 7)
    nappe(k, "RayonR", lambda u, w: (-L / 2 + L * u, .4, 2 + (H * .55) * w), 1, 1, (0, -1, 0), m)
    nappe(k, "RayonR", lambda u, w: (-L / 2 + L * u, .5, 2 + (H * .55) * w), 1, 1, (0, 1, 0), m)
    bb(k, "Bois", (0, 0, H), (L + 3, 2 * P_ + 3, 2.4), .4, 0, m)
    a = math.radians(-33)
    c = m @ Vector((0, 0, H / 2))
    k.collisions.append((tuple(c), (L, 2 * P_, H), 0.0, a))


@piece("mobilier")
def rouleaux_tombes(k, v=0):
    """Rouleaux répandus, un déroulé à demi."""
    r = k.rng
    for _ in range(13):
        a, q = r.uniform(0, TAU), 9 * math.sqrt(r.random())
        c = Vector((q * math.cos(a), q * math.sin(a), .75))
        d = Vector((math.cos(a * 3 + 1), math.sin(a * 3 + 1), r.uniform(-.05, .05))) * r.uniform(2.4, 4)
        rouleau(k, c - d, c + d, r.uniform(.55, .8), "Papier", "Cuivre")
    m = TR(r.uniform(-3, 3), r.uniform(-3, 3), .12, r.uniform(0, 180))
    f = lambda u, w: (-2.6 + 5.2 * u, -7 + 13 * w, .12 + .35 * math.sin(w * 9) ** 2 * (1 - w))
    nappe(k, "Papier", f, 4, 12, (0, 0, 1), m)
    rouleau(k, (-2.7, 6.3, .8), (2.7, 6.3, .8), .85, "Papier", "Cuivre", m)


@piece("mobilier")
def pile_tablettes(k, v=0):
    r = k.rng
    for q, (x, y, n) in enumerate(((0, 0, 7), (5.2, 1, 4), (-4.8, 1.6, 5), (1, 5, 3))):
        for i in range(n):
            tablette(k, (x + r.uniform(-.35, .35), y + r.uniform(-.35, .35), .55 + i * 1.05), (4.4, 3.3, .95), "Argile" if r.random() < .7 else "Papier", r.uniform(-14, 14), b=.18)
    for _ in range(4):
        a = r.uniform(0, TAU)
        tablette(k, (7 * math.cos(a), 6 * math.sin(a), .5), (3.8, 2.6, .8), "Argile", r.uniform(0, 180), b=.15)
    k.col((0, 1, 2.5), (12, 7, 5))


@piece("mobilier")
def jarres(k, v=0):
    """Trois jarres ventrues, col, anses, bande peinte ; une est fendue et perd son sable."""
    r = k.rng
    for q, (x, y, e) in enumerate(((0, 0, 1.0), (4.6, 1.6, .78), (-3.4, 3.0, .66))):
        if v == 1 and q == 2:
            continue
        m = TR(x, y, 0, r.uniform(0, 90), 0, 0, e)
        pr = [(1.3, 0), (1.5, .2), (2.6, 2.4), (3.0, 4.2), (2.7, 6), (1.7, 7.4), (1.3, 8), (1.35, 8.8), (1.8, 9.3), (1.8, 9.6), (1.4, 9.5), (1.2, 8.6)]
        tour(k, "ArgileCrue" if (q + v) % 2 else "GresLisse", pr, 22, m, bouchons=False)
        disque(k, "Noir", (0, 0, 8.7), 1.2, 14, (0, 0, 1), m)
        for z, rr in ((4.4, 3.02), (5.4, 2.86)):
            nappe(k, "Turquoise" if z < 5 else "Bleu", lambda u, w: ((rr + .04 - .1 * w) * math.cos(TAU * u), (rr + .04 - .1 * w) * math.sin(TAU * u), z + .5 * w), 22, 1, lambda p: Vector((p.x, p.y, 0)), m, True)
        for s in (-1, 1):
            D.tube(k, "ArgileCrue" if (q + v) % 2 else "GresLisse", [m @ Vector((s * a, 0, z)) for a, z in ((1.4, 8.5), (2.6, 8.7), (3.1, 7.4), (2.4, 6.2))], .3 * e, 7)
    if v == 2:
        nappe(k, "Sable", lambda u, w: (-1 + 4.6 * w * math.cos(TAU * u), -3 + 3.2 * w * math.sin(TAU * u), 1.5 * (1 - w) ** 1.4 if w < 1 else -.1), 14, 4, (0, 0, 1), None, True)
    k.col((0.4, 1.2, 4), (9.6, 6, 8))


@piece("mobilier")
def coffre(k, ouvert=0):
    """Coffre de voyage : planches, ferrures de cuivre, couvercle bombé, serrure-cadran."""
    bb(k, "Bois", (0, 0, 2.0), (7, 4.2, 3.4), .15)
    m = TR(0, 2.1, 3.7, 0, 100 if ouvert else 0)
    nappe(k, "Bois", lambda u, w: (-3.5 + 7 * w, -2.1 - 2.1 * math.cos(math.pi * u), 1.5 * math.sin(math.pi * u)), 10, 1, (0, 0, 1), m)
    if ouvert:
        nappe(k, "TissuRouge", lambda u, w: (-3.4 + 6.8 * w, -2.1 - 1.95 * math.cos(math.pi * u), 1.35 * math.sin(math.pi * u)), 10, 1, (0, 0, -1), m)
    for x in (-3.5, 3.5):
        pts = [(x, -2.1 - 2.1 * math.cos(math.pi * i / 10), 1.5 * math.sin(math.pi * i / 10)) for i in range(11)]
        face(k, "Bois", [m @ Vector(p) for p in pts], m.to_3x3() @ Vector((x, 0, 0)))
    for x in (-2.8, 0, 2.8):
        bb(k, "Cuivre", (x, 0, 2.0), (.7, 4.4, 3.6), .08)
        D.tube(k, "Cuivre", [m @ Vector((x, -2.1 - 2.18 * math.cos(math.pi * i / 10), 1.58 * math.sin(math.pi * i / 10))) for i in range(11)], .22, 5)
    tour(k, "Laiton", [(.9, 0), (.9, .25), (.5, .4)], 16, TR(0, -2.15, 3.0, 0, 90))
    for x in (-3.3, 3.3):
        for y in (-1.9, 1.9):
            bb(k, "Cuivre", (x, y, .3), (.9, .9, .7), .12)
    if ouvert:
        r = k.rng
        for _ in range(16):
            rouleau(k, (r.uniform(-3, 2), r.uniform(-1.6, 1.6), 3.7), (r.uniform(-1, 3), r.uniform(-1.6, 1.6), 4.1 + r.uniform(0, .8)), .4, "Papier", "Laiton", None, 6)
    k.col((0, 0, 2.4), (7.2, 4.6, 4.8))


@piece("mobilier")
def ballots(k, v=0):
    """Ballots de toile cordés et caisses."""
    r = k.rng
    for q in range(6):
        x, y, z = ((-4.2, 0, 2), (1.2, .4, 2), (6.2, -.4, 1.8), (-1.6, .3, 5.6), (3.4, 0, 5.3), (0, 4.6, 1.8))[q]
        t = (5 + r.uniform(-.6, .6), 4 + r.uniform(-.5, .5), 3.9 + r.uniform(-.3, .2))
        rz = r.uniform(-10, 10)
        if (q + v) % 3 == 2:
            bb(k, "BoisClair", (x, y, z), t, .1, rz)
            for s in (-1, 1):
                bb(k, "Bois", (x + s * (t[0] / 2 - .5), y, z), (.7, t[1] + .4, t[2] + .3), .08, rz)
        else:
            m = TR(x, y, z, rz)
            D.boite(k, ("Lin", "TissuBleu", "TissuRouge", "Lin")[(q + v) % 4], (0, 0, 0), t, 1.0, 0, m, 3)
            for s in (-1.2, 1.2):
                D.tube(k, "Corde", [m @ Vector((s, a * (t[1] / 2 + .05), b * (t[2] / 2 + .05))) for a, b in ((-1, -.7), (-1, .7), (-.7, 1), (.7, 1), (1, .7), (1, -.7), (.7, -1), (-.7, -1), (-1, -.7))], .16, 5)
    k.col((1, .4, 3.6), (15.5, 6, 7.2))


@piece("mobilier")
def tapis(k, L=30, l=18, m="TapisR"):
    """Tapis brodé, bordure, franges, un coin replié."""
    nappe(k, m, lambda u, w: (-L / 2 + L * u, -l / 2 + l * w, .10 + .12 * max(0, noise.noise(Vector((u * 4, w * 4, L))))), 10, 6, (0, 0, 1))
    b = "TissuBleu" if m == "TapisR" else "TissuRouge"
    for s in (-1, 1):
        face(k, b, [(-L / 2, s * l / 2 - .7, .24), (L / 2, s * l / 2 - .7, .24), (L / 2, s * l / 2 + .7, .22), (-L / 2, s * l / 2 + .7, .22)], (0, 0, 1))
        face(k, b, [(s * L / 2 - .7, -l / 2 - .7, .25), (s * L / 2 + .7, -l / 2 - .7, .23), (s * L / 2 + .7, l / 2 + .7, .23), (s * L / 2 - .7, l / 2 + .7, .25)], (0, 0, 1))
        for i in range(int(l / 1.2)):
            y = -l / 2 + 1.2 * i + .6
            face(k, "Corde", [(s * (L / 2 + .7), y - .18, .2), (s * (L / 2 + 2), y - .1, .06), (s * (L / 2 + 2), y + .1, .06), (s * (L / 2 + .7), y + .18, .2)], (0, 0, 1))


@piece("mobilier")
def coussins(k, v=0):
    r = k.rng
    for q in range(5):
        a = TAU * q / 5 + r.uniform(-.2, .2)
        m = TR(4.6 * math.cos(a), 4.6 * math.sin(a), .75, r.uniform(0, 90))
        t = 1.9
        nappe(k, ("TissuBleu", "TissuRouge", "Lin")[(q + v) % 3], lambda u, w: _coussin(u, w, t, 1), 8, 8, (0, 0, 1), m)
        nappe(k, ("TissuBleu", "TissuRouge", "Lin")[(q + v) % 3], lambda u, w: _coussin(u, w, t, -1), 8, 8, (0, 0, -1), m)
    tour(k, "Cuivre", [(2.2, .1), (2.6, .5), (2.7, .7), (2.3, .6)], 22)
    tour(k, "Cuivre", [(.5, .6), (.9, 1.1), (.8, 1.9), (.3, 2.3), (.3, 2.6), (.08, 2.9)], 12)
    for a in (0, 2, 4):
        tour(k, "Papier", [(.22, .65), (.34, .9), (.36, 1.2)], 8, TR(1.5 * math.cos(a), 1.5 * math.sin(a)))


def _coussin(u, w, t, s):
    a, b = 2 * u - 1, 2 * w - 1
    f = (1 - a ** 4) * (1 - b ** 4)
    return (a * t * (1 - .10 * b * b * 0 + .08 * (a * a * b * b)), b * t, s * .7 * max(0, f) ** .5)


@piece("mobilier")
def pupitre(k, etat=0):
    """Pupitre de copiste : pieds tournés, plateau incliné, tablette ou rouleau, encrier, tabouret. etat 1 = renversé."""
    m = Matrix() if etat != 1 else TR(1, 0, 1.6, 0, 0, 84)
    r = k.rng
    for x in (-2.6, 2.6):
        for y in (-1.3, 1.3):
            tour(k, "Bois", [(.34, 0), (.42, .3), (.22, .7), (.3, 1.6), (.2, 2.4), (.34, 3), (.3, 3.4)], 10, m @ TR(x, y))
    bb(k, "Bois", (0, 1.3, .8), (5, .4, .4), .08, 0, m)
    bb(k, "Bois", (0, 0, 3.6), (6.6, 3.8, .5), .12, 0, m)
    mi = m @ TR(0, 0, 4.4, 0, 16)
    bb(k, "Sculpte" if False else "Planche", (0, -.1, 0), (6.8, 3.7, .35), .1, 0, mi)
    bb(k, "Bois", (0, -1.9, .35), (6.8, .3, .5), .08, 0, mi)
    if etat != 1:
        if etat == 2:
            tablette(k, (-.6, .1, .5), (2.6, 2.6, .5), "Argile", 4, mm=mi)
            tube(k, "Cuivre", (1.4, -.6, .5), (2.4, .9, .55), .07, .02, 5, mi)
        else:
            nappe(k, "Papier", lambda u, w: (-2.3 + 3.6 * u, -1.2 + 2.6 * w, .24 + .12 * math.sin(math.pi * u)), 6, 2, (0, 0, 1), mi)
            rouleau(k, (-2.4, -1.2, .5), (-2.4, 1.4, .5), .32, "Papier", "Cuivre", mi, 7)
            rouleau(k, (1.4, -1.2, .5), (1.4, 1.4, .5), .26, "Papier", "Cuivre", mi, 7)
        tour(k, "Cuivre", [(.4, 0), (.46, .3), (.26, .6), (.32, .7)], 10, m @ TR(2.8, 1.5, 3.86))
        tube(k, "Os", (2.8, 1.5, 4.1), (3.3, 1.9, 5.7), .05, .12, 5, m)
    ts = TR(0, -4, 0, r.uniform(-15, 15)) if etat != 1 else TR(-3, -4, .9, 40, 90)
    tour(k, "Cuir", [(1.25, 2.0), (1.35, 2.2), (1.2, 2.5), (.1, 2.6)], 14, ts)
    for a in range(3):
        q = TAU * a / 3
        tube(k, "Bois", (.7 * math.cos(q), .7 * math.sin(q), 2.0), (1.2 * math.cos(q), 1.2 * math.sin(q), 0), .16, .2, 6, ts)
    if etat != 1:
        k.col((0, 0, 2.3), (6.6, 3.8, 4.6))
    else:
        k.col((1, 0, 1.8), (6, 5, 3.6))


@piece("mobilier")
def table_longue(k, v=0):
    """Table d'atelier de 18 studs, encombrée."""
    r = k.rng
    for x in (-7.4, 0, 7.4):
        for y in (-2, 2):
            bb(k, "Bois", (x, y, 1.6), (.8, .8, 3.2), .12)
        bb(k, "Bois", (x, 0, .7), (.6, 4, .5), .08)
    for q in range(4):
        bb(k, "Planche", (r.uniform(-.2, .2), -2.1 + 1.4 * q, 3.4), (18, 1.34, .5), .08)
    for _ in range(5):
        x = r.uniform(-7.5, 7.5)
        rouleau(k, (x, -1.8, 4.1), (x + r.uniform(-1.4, 1.4), 1.6, 4.1), .42, "Papier", "Cuivre", None, 7)
    for _ in range(4):
        tablette(k, (r.uniform(-7, 7), r.uniform(-1.4, 1.4), 4.05), (2.6, 2, .6), "Argile", r.uniform(-30, 30))
    m = TR(5.4, .6, 3.65, 0, 0, 0, .18)
    verre_sablier(k, 13, 4, 1.5, m, "Verre", .4, 12)
    for z in (0, 14.6):
        tour(k, "Cuivre", [(5, z), (5.4, z + .6), (5, z + 1.4)], 12, m)
    tour(k, "Cuivre", [(1.0, 3.66), (1.2, 4), (.4, 4.4), (.35, 5.2)], 12, TR(-5.6, .8))
    flamme(k, -5.6, .8, 5.2, 1.0, .26)
    lampe(k, -5.6, .8, 7, 34, .9)
    k.col((0, 0, 1.9), (18, 5.6, 3.8))


@piece("mobilier")
def banc(k):
    bb(k, "GresLisse", (0, 0, 2.0), (13, 3.4, .7), .2)
    for x in (-4.6, 4.6):
        tour(k, "GresLisse", [(1.3, 0), (1.3, .3), (.6, 1.0), (1.3, 1.7)], 14, TR(x))
    bb(k, "TissuBleu", (0, 0, 2.5), (12, 3, .5), .22)
    k.col((0, 0, 1.3), (13, 3.4, 2.6))


@piece("mobilier")
def echelle(k, h=40):
    """Échelle roulante de bibliothèque, appuyée (repère au pied, monte vers +Y)."""
    d = h * .26
    for x in (-1.7, 1.7):
        tube(k, "Bois", (x, 0, .8), (x, d, h), .34, .28, 7)
        tour(k, "Cuivre", [(.7, -.25), (.8, 0), (.7, .25)], 14, TR(x, 0, .8, 0, 0, 90))
        tube(k, "Cuivre", (x, d, h - .4), (x, d + 1.6, h + .4), .2, None, 6)
    n = int(h / 1.9)
    for i in range(n):
        t = (i + .8) / n
        tube(k, "BoisClair", (-1.7, d * t, .8 + (h - .8) * t), (1.7, d * t, .8 + (h - .8) * t), .17, None, 6)


@piece("mobilier")
def tenture(k, h=30, l=12, m="TissuBleu"):
    """Longue bannière suspendue à une tringle : plis, frange, emblème du grain (sablier dans un anneau)."""
    f = lambda u, w: (-l / 2 + l * u, -.35 * math.sin(u * 13 + w * 2) * (.3 + w) - .2, -h * w + (1.9 * abs(2 * u - 1) - 1.9) * (w > .999))
    nappe(k, m, f, 16, 7, (0, -1, 0))
    nappe(k, m, lambda u, w: tuple(Vector(f(u, w)) + Vector((0, .12, 0))), 16, 7, (0, 1, 0))
    tube(k, "Cuivre", (-l / 2 - 1.4, 0, .4), (l / 2 + 1.4, 0, .4), .4, None, 8)
    for s in (-1, 1):
        bille(k, "Cuivre", (s * (l / 2 + 1.8), 0, .4), .8, 10)
        face(k, "Laiton", [(s * (l / 2 - .9), -.85, -.6), (s * (l / 2 - 1.5), -.85, -.6), (s * (l / 2 - 1.5), -.95, -h + 2), (s * (l / 2 - .9), -.95, -h + 2)], (0, -1, 0))
    c = TR(0, -1.0, -h * .42, 0, 90)
    tore(k, "Laiton", l * .27, .22, 0, 28, 5, c)
    for s in (-1, 1):
        a = l * .15
        face(k, "Laiton", [(-a, -1.0, -h * .42 + s * a * 1.35), (a, -1.0, -h * .42 + s * a * 1.35), (.12, -1.0, -h * .42), (-.12, -1.0, -h * .42)], (0, -1, 0))


@piece("mobilier")
def feu_repos(k):
    """Feu de repos : vasque de cuivre sur pierres levées, tapis en couronne, bouilloire."""
    tour(k, "GresLisse", [(5.4, 0), (5.4, .6), (4.6, 1), (4.4, 1.5), (3.6, 1.6)], 24)
    tour(k, "Cuivre", [(1.2, 1.5), (2.4, 2.2), (3.6, 3.4), (4.0, 4.2), (4.2, 4.3), (3.8, 4.4), (3.2, 3.6), (.1, 3.4)], 28)
    r = k.rng
    for i in range(7):
        a = TAU * i / 7
        tube(k, "Bois", (2.2 * math.cos(a), 2.2 * math.sin(a), 3.7), (.3 * math.cos(a + .5), .3 * math.sin(a + .5), 6.2), .42, .28, 7)
        flamme(k, 1.4 * math.cos(a + .3), 1.4 * math.sin(a + .3), 3.9, r.uniform(2.6, 4), .8)
    flamme(k, 0, 0, 4, 6, 1.3)
    for i in range(12):
        a = TAU * i / 12
        bille(k, "Turquoise" if i % 3 else "Ambre", (4.2 * math.cos(a), 4.2 * math.sin(a), 4.0), .45, 8)
    lampe(k, 0, 0, 9, 60, 2.2, (255, 170, 90))
    k.col((0, 0, 2.2), (8.6, 8.6, 4.4))


@piece("mobilier")
def stele(k, h=22, v=0):
    """Stèle libre gravée des deux côtés, cadre de cuivre, socle, offrandes."""
    c = arc_pts(9, h - 3, h * .55, 12)
    for s in (-1, 1):
        m = TR(0, 0, 0, 0 if s < 0 else 180)
        fond_arc(k, "EcritBleu", 0, c, 3, -1.1, m)
        bandeau_arc(k, "Cuivre", 0, arc_pts(8.6, h - 3.3, h * .55, 12), 3, -1.0, .5, .4, m, .12)
    for (xa, za), (xb, zb) in zip(c, c[1:]):
        quad(k, "GresLisse", (xb, -1.1, 3 + zb), (xb, 1.1, 3 + zb), (xa, 1.1, 3 + za), (xa, -1.1, 3 + za))
    bb(k, "GresLisse", (0, 0, .8), (13, 6, 1.6), .3)
    bb(k, "Gres", (0, 0, 2.3), (11, 4, 1.5), .3)
    for i in range(3):
        x = -3 + 3 * i
        tour(k, "Cuivre", [(.4, 3), (.55, 3.2), (.4, 3.6)], 8, TR(x, -1.7))
        flamme(k, x, -1.7, 3.6, .9, .22)
    k.col((0, 0, h / 2), (10, 3.6, h))
    k.col((0, 0, .8), (13, 6, 1.6))


@piece("mobilier")
def gravats(k, v=0):
    """Pierres tombées, briques, éclats de faïence, sable."""
    r = k.rng
    for _ in range(9):
        a, q = r.uniform(0, TAU), 8 * math.sqrt(r.random())
        t = (r.uniform(1.5, 4.5), r.uniform(1.5, 3.2), r.uniform(1.2, 2.6))
        m = TR(q * math.cos(a), q * math.sin(a), t[2] * .4, r.uniform(0, 180), r.uniform(-18, 18), r.uniform(-18, 18))
        bb(k, "Gres", (0, 0, 0), t, .3, 0, m)
    for _ in range(9):
        a, q = r.uniform(0, TAU), 10 * math.sqrt(r.random())
        bb(k, "Faience", (q * math.cos(a), q * math.sin(a), .25), (r.uniform(.7, 1.8), r.uniform(.6, 1.4), .3), .06, r.uniform(0, 180))
    nappe(k, "Sable", lambda u, w: (12 * w * math.cos(TAU * u) * (1 + .15 * math.sin(3 * TAU * u + v)), 11 * w * math.sin(TAU * u), 1.9 * (1 - w) ** 1.3 if w < 1 else -.1), 20, 4, (0, 0, 1), None, True)
    k.col((0, 0, 1), (9, 9, 2))


@piece("mobilier")
def colonne_tombee(k, H=60):
    """Pilier-sablier abattu en trois tronçons."""
    f = D.cannelures(18, .055)
    y = 0
    for (r0, r1, L, dx, rz) in ((8, 3.4, 18, 0, 0), (3.4, 5.2, 14, 3, 14), (5.4, 9, 16, -4, -10)):
        m = TR(dx, y, max(r0, r1) * .82, rz, -90 - 6)
        tour(k, "GresLisse", [(r0, 0), ((r0 + r1) / 2 * .96, L / 2), (r1, L)], 30, m, f)
        y += L + 3
    tour(k, "Cuivre", [(2.6, 0), (4, .4), (4, 1.6), (2.6, 2)], 16, TR(7, 21, 1.4, 0, 70))
    k.col((0, 24, 4), (14, 50, 8))


@piece("mobilier")
def aiguille(k, H=40, v=0):
    """Aiguille d'heure : monolithe à six pans vrillé, bague de cuivre, œilleton de verre."""
    n = 14
    R0, R1 = H * .085, H * .05
    vr = .7 if v == 0 else .35
    prof = [(R0 * 1.25, 0, 0), (R0 * 1.25, H * .03, 0), (R0, H * .045, 0)] + [(R0 + (R1 - R0) * i / n, H * (.045 + .80 * i / n), vr * i / n) for i in range(1, n + 1)]
    bm = k.bm("Strates")
    an = [[bm.verts.new((r * math.cos(TAU * i / 6 + a), r * math.sin(TAU * i / 6 + a), z)) for i in range(6)] for r, z, a in prof]
    for a, b in zip(an, an[1:]):
        for i in range(6):
            bm.faces.new((a[i], a[(i + 1) % 6], b[(i + 1) % 6], b[i]))
    zt = H * .845
    tour(k, "Cuivre", [(R1 * 1.1, zt - H * .02), (R1 * 1.5, zt - H * .012), (R1 * 1.5, zt), (R1 * 1.2, zt + H * .012), (R1 * 1.0, zt + H * .03), (R1 * .5, zt + H * .05)], 24)
    tore(k, "Cuivre", R1 * 1.5, R1 * .22, 0, 28, 8, TR(0, 0, zt + H * .05 + R1 * 1.5, 90 * v, 90))
    bille(k, "VerreVif", (0, 0, zt + H * .05 + R1 * 1.5), R1 * .85, 16)
    tour(k, "Cuivre", [(R1 * .5, zt + H * .05 + R1 * 2.9), (R1 * .3, zt + H * .05 + R1 * 3.4), (.02, zt + H * .05 + R1 * 4.6)], 12)
    for t in (.12, .4, .66):
        z = H * t
        r = R0 + (R1 - R0) * (t - .045) / .8
        tore(k, "Cuivre", r * 1.0, H * .006, z, 24, 5)
    k.col((0, 0, H * .45), (R0 * 1.9, R0 * 1.9, H * .9))
