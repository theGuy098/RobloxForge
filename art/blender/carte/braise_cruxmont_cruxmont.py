"""Lot 3 : Cruxmont, ville minière dans la montagne.

Façades encastrées dans la roche, charpentes de mine, tôles rivetées, passerelles, ascenseur à contrepoids, wagonnets,
lampes de mineur, et partout des carillons de barres : ici, le métal chante.
"""
from braise_cruxmont_elements import *  # noqa: F401,F403
from braise_cruxmont_brasillon import collision_murs

C = "cruxmont"


def falaise(m, x0, x1, h, y=0.0, trous=(), prof=14.0, pas=5.0, relief=3.2, graine=0.0, crete=None, avance=0.0, arriere=1e9):
    """Pan de montagne à facettes, face vers -Y au plan y, volume fermé (dos, flancs, dessous).
    trous = [(xa, xb, za, zb, fond)] : niches creusées jusqu'au plan y = fond. avance = surplomb du haut.
    arriere = y le plus grand permis au dos (la taille au manifeste ne doit pas grossir)."""
    if m.lod:
        pas *= 1.7 if m.lod == 1 else 3.4

    def lignes(a, b, bords):
        n = max(3, round((b - a) / pas))
        L = [a + (b - a) * i / n for i in range(n + 1)]
        bords = {max(a, q) for q in bords}
        return sorted({q for q in L if all(abs(q - r) > pas * .4 for r in bords) or q in (a, b)} | bords), bords
    X, bx = lignes(x0, x1, [q for t in trous for q in t[:2]])
    Z, bz = lignes(0.0, h, [q for t in trous for q in t[2:4]])
    G = V((graine, graine * .37, 3.1))
    crete = crete or (lambda x: 1.0)
    nx, nz = len(X) - 1, len(Z) - 1

    def p(i, j):
        x, z = X[i], Z[j]
        if 0 < i < nx and x not in bx:
            x += pas * .28 * noise.noise(V((x * .31, z * .29, 7)) + G) * (j > 0)
        if j > 0 and z not in bz:
            z += pas * .28 * noise.noise(V((x * .27, z * .33, 17)) + G)
        ou = 1.0
        for a, b, c, d, _f in trous:   # près d'une façade, la roche reste sage
            dd = max(a - x, x - b, c - z, z - d)
            ou = min(ou, max(0.15, min(1, (dd + 1) / 7)))
        d = noise.fractal(V((x * .045, z * .06, 0)) + G, 0.9, 2.1, 4) * relief * 2.1 * ou
        strate = 1.1 * ((z * .13 + noise.noise(V((x * .03, z * .02, 5)) + G)) % 1 - .5) * ou
        yy = y - d - strate * 1.6 + 5.0 * (z / h) ** 2 - avance * lisse((z / h - .55) / .35)
        return V((x, yy, z * (1 + (crete(x) - 1) * z / h)))
    pts = [p(i, j) for j in range(nz + 1) for i in range(nx + 1)]
    F, creux = [], set()
    I = lambda i, j: j * (nx + 1) + i  # noqa: E731
    for j in range(nz):
        for i in range(nx):
            cx, cz = (X[i] + X[i + 1]) / 2, (Z[j] + Z[j + 1]) / 2
            t = next((k for k, q in enumerate(trous) if q[0] < cx < q[1] and q[2] < cz < q[3]), None)
            if t is not None:
                creux.add((i, j, t))
                continue
            q = [I(i, j), I(i + 1, j), I(i + 1, j + 1), I(i, j + 1)]
            F += [(q[0], q[1], q[2]), (q[0], q[2], q[3])] if (i + j) % 2 else [(q[0], q[1], q[3]), (q[1], q[2], q[3])]
    # niches : parois et fond ; le fond reprend la même trame, à plat
    plein = {(i, j): t for i, j, t in creux}
    fond = {}

    def au_fond(i, j, t):
        if (i, j, t) not in fond:
            q = pts[I(i, j)]
            fond[i, j, t] = len(pts)
            pts.append(V((q.x, trous[t][4], q.z)))
        return fond[i, j, t]
    for (i, j), t in plein.items():
        F.append((au_fond(i, j, t), au_fond(i + 1, j, t), au_fond(i + 1, j + 1, t), au_fond(i, j + 1, t)))
        for (di, dj), (a, b) in (((-1, 0), ((i, j), (i, j + 1))), ((1, 0), ((i + 1, j), (i + 1, j + 1))), ((0, 1), ((i, j + 1), (i + 1, j + 1))), ((0, -1), ((i, j), (i + 1, j)))):
            if plein.get((i + di, j + dj)) != t and j + dj >= 0:
                F.append((I(*a), I(*b), au_fond(*b, t), au_fond(*a, t)))
    # dessus, dos, flancs
    B = {}
    for j in range(nz + 1):
        for i in range(nx + 1):
            if j in (0, nz) or i in (0, nx):
                q = pts[I(i, j)]
                B[i, j] = len(pts)
                pts.append(V((X[i], min(arriere, y + prof - 2.5 * (q.z / h) ** 2 + .8 * noise.noise(V((i * .9, j * .7, 1)) + G)), q.z * (1 - .07 * (j == nz)))))
    F += [(I(i, nz), I(i + 1, nz), B[i + 1, nz], B[i, nz]) for i in range(nx)]
    F += [(I(i, j), I(i, j + 1), B[i, j + 1], B[i, j]) for i in (0, nx) for j in range(nz)]
    dos = len(pts)
    pts.append(V(((x0 + x1) / 2, min(arriere, y + prof + 1.5), h * .5)))
    tour_ = [B[i, 0] for i in range(nx + 1)] + [B[nx, j] for j in range(1, nz + 1)] + [B[i, nz] for i in range(nx - 1, -1, -1)] + [B[0, j] for j in range(nz - 1, 0, -1)]
    F += [(tour_[i], tour_[(i + 1) % len(tour_)], dos) for i in range(len(tour_))]
    m.faces("Stone", pts, F)


def levres(m, a, b, c, d, y, n=14, t=2.4):
    """Blocs de roche qui mordent sur le bord d'une façade."""
    if m.lod == 2:
        return
    per = [(a, melange(c, d, i / 4)) for i in range(5)] + [(melange(a, b, i / 4), d) for i in range(1, 4)] + [(b, melange(d, c, i / 4)) for i in range(5)]
    for x, z in per:
        s = t * m.r.uniform(.6, 1.25)
        m.roc("Stone", (x + m.j(.7), y + m.r.uniform(.2, 1.4), max(.5, z + m.j(.8))), (s, s * .9, s * 1.15), 9)


def toles(m, P, nu, nv, k="Roof", ep=.16, sous="Wood", ep_sous=.45, rouille="Trim"):
    """Toit de tôles rivetées, posées de travers, joints debout ; quelques pièces rouillées."""
    if m.lod:
        f = .55 if m.lod == 1 else .3
        nu, nv = max(2, round(nu * f)), max(1, round(nv * f))
    P2 = lambda u, v: V(P(max(0, min(1, u)), max(0, min(1, v))))  # noqa: E731

    def nor(u, v):
        u, v = max(.02, min(.98, u)), max(.02, min(.98, v))
        n = (P2(u + .01, v) - P2(u - .01, v)).cross(P2(u, v + .01) - P2(u, v - .01)).normalized()
        return n if n.z >= 0 else -n
    for j in range(nv):
        for i in range(nu):
            u0, u1 = i / nu, (i + 1) / nu
            v0, v1 = max(0, (j + m.j(.05)) / nv - (.03 if j == 0 else 0)), min(1, (j + 1.18) / nv)
            N = nor((u0 + u1) / 2, (v0 + v1) / 2)
            e = ep * m.r.uniform(1, 2.2)
            a, b, c, d = P2(u0, v0) + N * (.28 + m.r.uniform(0, .2)), P2(u1 + .006, v0) + N * (.28 + m.r.uniform(0, .2)), P2(u1 + .006, v1) + N * .1, P2(u0, v1) + N * .1
            kk = rouille if m.r.random() < .13 else k
            m.hexa(kk, [a, b, c, d], [a + N * e, b + N * e, c + N * e, d + N * e])
            if not m.lod:
                m.poutre(kk, a + N * (e + .16), d + N * (e + .16), .22, .42)
                for t in (.25, .75):
                    m.rivet(kk, a.lerp(b, t) + N * e + (d - a) * .06, N, .17, 4)
    m.dalle(k, sous, P2, nor, ep_sous, max(3, nu // 2), 4)


def pan(x0, x1, ya, za, yb, zb, bombe=0.0, vrille=0.0):
    """Surface d'un pan de toit de l'égout (ya, za) au faîte (yb, zb)."""
    return lambda u, v: (melange(x0, x1, u), melange(ya, yb, v), melange(za, zb, v) + bombe * math.sin(math.pi * v) + vrille * (u - .5))


def carillon(m, a, b, n=7, l0=2.0, l1=4.6, r=.16):
    """Barres de métal accordées, pendues à une traverse : elles chantent dans le vent de la mine."""
    a, b = V(a), V(b)
    m.poutre("Wood", a, b, .4, .5)
    for i in range(n if m.lod < 2 else 2):
        nn = n if m.lod < 2 else 2
        p = a.lerp(b, (i + .5) / nn) - V((0, 0, .3))
        L = melange(l0, l1, (i + .5) / nn)
        if not m.lod:
            m.cyl("Trim", p, p - V((0, 0, .7)), .04, 3)
        m.cyl("Trim", p - V((0, 0, .7)), p - V((0, 0, .7 + L)), r if not m.lod else r * 1.6, 6)
    m.point("carillon", *a.lerp(b, .5))


def lampe_mineur(m, x, y, z, s=1.0, rz=0.0, bras=0.0):
    """Lampe de mineur : cage, réflecteur et crochet ; (x, y, z) = crochet."""
    with m.at(x, y, z, rz, e=s):
        if bras:
            m.tube("Trim", [(0, 0, -1.2), (0, -bras * .5, .1), (0, -bras, 0)], .12, 5)
        with m.at(0, -bras, 0):
            if not m.lod:
                m.tube("Trim", [(.35 * math.cos(t), 0, -.35 + .35 * math.sin(t)) for t in [TAU * i / 8 for i in range(9)]], .06, 4)
            m.tour("Trim", [(.75, -1.3), (.95, -1.15), (.5, -.85), (.2, -.65)], 10)
            m.tour("Glow", [(.45, -2.5), (.5, -1.9), (.42, -1.25)], 8)
            m.tour("Trim", [(.6, -3.1), (.8, -2.95), (.8, -2.55), (.5, -2.45)], 10)
            if not m.lod:
                for i in range(5):
                    a = TAU * i / 5
                    m.poutre("Trim", (.66 * math.cos(a), .66 * math.sin(a), -2.6), (.66 * math.cos(a), .66 * math.sin(a), -1.2), .1)
                m.tour("Roof", [(.85, -2.4), (1.15, -1.8), (1.0, -1.3)], 8, (0, .18, 0), bouchons=False)
            m.point("lampe", 0, 0, -2)


def etai(m, x, y, z, h, larg, rz=0.0, ep=1.2, coins=True):
    """Cadre de mine : deux montants inclinés, chapeau, coins de bois."""
    with m.at(x, y, z, rz):
        for s in (-1, 1):
            m.poutre("Wood", (s * (larg / 2 + .5), 0, 0), (s * (larg / 2 - .1), 0, h), ep, ep, ch=.14)
            if coins and m.lod < 2:
                m.poutre("Wood", (s * (larg / 2 - .1), 0, h * .72), (s * (larg / 2 - h * .24), 0, h), ep * .7, ep * .7, ch=.08)
                m.bloc("Trim", (s * (larg / 2 - .1), 0, h - .6), (ep + .3, ep + .3, .5), ch=.06)
        m.bloc("Wood", (0, 0, h + ep * .5), (larg + 3.2, ep * 1.15, ep * 1.1), (0, m.j(.8), 0), ch=.16)


def echelle(m, a, b, l=1.6):
    a, b = V(a), V(b)
    d = (b - a)
    s = V((1, 0, 0)) if abs(d.x) < abs(d.y) + .01 or d.length < .1 else V((0, 1, 0))
    for q in (-1, 1):
        m.poutre("Wood", a + s * q * l / 2, b + s * q * l / 2, .26, .4)
    n = int(d.length / 1.25)
    for i in range(n if not m.lod else n // 3):
        nn = n if not m.lod else n // 3
        p = a.lerp(b, (i + .5) / nn)
        m.cyl("Wood", p - s * l / 2, p + s * l / 2, .13 if not m.lod else .2, 5)
    c = (a + b) / 2
    m.point("echelle", c.x, c.y, a.z, haut=round(d.z, 1))


def garde_corps(m, a, b, h=3.6, pas=3.2, corde=False):
    a, b = V(a), V(b)
    n = max(1, round((b - a).length / pas))
    if m.lod:
        n = max(1, n // 3)
    for i in range(n + 1):
        p = a.lerp(b, i / n)
        m.poutre("Wood", p, p + V((m.j(.06), m.j(.06), h)), .38)
    if corde:
        for zz in (.55, .95):
            m.tube("Trim", [a.lerp(b, i / 8) + V((0, 0, h * zz - .3 * abs(math.sin(i / 8 * math.pi * n)))) for i in range(9)], .09, 4)
    else:
        for zz in (.5, .97):
            m.poutre("Wood" if zz > .6 else "Trim", a + V((0, 0, h * zz)), b + V((0, 0, h * zz)), .3 if zz > .6 else .2, .36 if zz > .6 else .2)


def roue(m, x, y, z, r, rz=0.0, k="Trim", ep=.7, n=8):
    """Molette à gorge et rayons, axe horizontal selon Y local."""
    with m.at(x, y, z, rz, mat=Matrix.Rotation(rad(90), 4, "X")):
        m.tour(k, [(r * .9, -ep), (r, -ep), (r * .95, 0), (r, ep), (r * .9, ep), (r * .86, 0), (r * .9, -ep)], 28, bouchons=False)
        m.tour(k, [(r * .16, -ep * 1.6), (r * .2, 0), (r * .16, ep * 1.6)], 10)
        for i in range(n if m.lod < 2 else 4):
            a = TAU * i / (n if m.lod < 2 else 4)
            m.poutre(k, (r * .15 * math.cos(a), r * .15 * math.sin(a), 0), (r * .88 * math.cos(a), r * .88 * math.sin(a), 0), r * .07, ep * .8)


def tuyau_poele(m, x, y, z, h, r=.75, coude=None):
    P = [(x, y, z), (x, y, z + h)] if not coude else [coude, (x, y, coude[2]), (x, y, coude[2] + 1), (x, y, z + h)]
    tuyau(m, P, r)
    m.tour("Roof", [(r * 1.9, h + .5), (r * 2, h + .7), (r * .4, h + 1.8), (.05, h + 2)], 8, (x, y, z))
    for i in range(3 if not m.lod else 0):
        a = TAU * i / 3
        m.poutre("Trim", (x + r * math.cos(a), y + r * math.sin(a), z + h - .2), (x + r * 1.4 * math.cos(a), y + r * 1.4 * math.sin(a), z + h + .6), .12)
    m.point("fumee", x, y, z + h + 2)


# ----------------------------------------------------------------------------------------------
# Six maisons
# ----------------------------------------------------------------------------------------------

def encastree(m):
    falaise(m, -29, 29, 46, 3, [(-16, 16, -1, 29, 23.4)], 23, 4.6, 2.6, 1.0)
    levres(m, -16.4, 16.4, 0, 29, 0)
    # façade : soubassement de pierre, deux niveaux, grand linteau de charpente
    m.bloc("Wall", (0, -1.4, .5), (35, 6, 1), ch=.2)
    mur(m, (-16, -.5), (16, -.5), 1, 14, 2, [(9, 5.4, -.5, 9), (23.5, 7, 3.6, 5.4)], k="Wall", k2="Stone", pas=3.4, creux=.35, bandeau="Wood")
    mur_bois(m, (-16, -1.6), (16, -1.6), 15.4, 12.4, [(6, 4, 3.4, 5.4), (16, 5, .8, 8.6), (26, 4, 3.4, 5.4)])
    baie(m, -7, -.8, 1, 5.4, 8.6, porte="ouverte")
    m.ouverture(-7, -.5, 1, 5.4, 8.6)
    fenetre(m, 7.5, -1.2, 4.6, 6.8, 5.4, croix=(3, 1))
    for x in (-10, 10):
        fenetre(m, x, -1.9, 18.8, 3.8, 5.4, volets=True)
    baie(m, 0, -1.8, 15.9, 5, 8.2, porte="fermee", seuil=False, ep=1.4)
    # galerie sur consoles
    m.planches("Wood", (-15, -7.6, 15.1), (0, 1, 0), (1, 0, 0), 6, 30, 5, .5, bout=.4)
    for x in (-13, -4.4, 4.4, 13):
        m.poutre("Wood", (x, -1.2, 9.4), (x, -7, 15), .8, .9, ch=.1)
        m.poutre("Wood", (x, -1.2, 14.8), (x, -7.8, 14.8), .7, .8, ch=.1)
    garde_corps(m, (-15, -7.4, 15.6), (15, -7.4, 15.6))
    toles(m, pan(-19, 19, -10, 27.6, 3.6, 34.4, .5, .8), 12, 4)
    for x in (-15, -5, 5, 15):
        m.poutre("Wood", (x, -1.4, 23), (x, -8.6, 27.8), .7, .8, ch=.1)
    carillon(m, (-5.6, -8.8, 27.2), (5.6, -8.8, 27.4), 11)
    lampe_mineur(m, -3.2, -2.0, 11.6, 1.2, bras=1.8)
    lampe_mineur(m, 14, -7.6, 21, 1.1)
    tuyau_poele(m, 12, -1, 30, 14)
    tonneau(m, 13.6, -4.6)
    caisse(m, 2, -4.6, 0, 2.2, 10)
    banc(m, 7.6, -4.6, 0, 6)
    for x in (-16.2, 16.2):   # deux gros étais tiennent la montagne
        m.poutre("Wood", (x * 1.05, -4.2, 0), (x, -1, 29), 1.6, 1.8, ch=.2)
    m.bloc("Wood", (0, -1.2, 29), (36, 2, 2), ch=.25)
    collision_murs(m, -16, -.5, 16, 22, 0, 28, [(-7, 5.4, 9.8)])
    m.col((0, -1.4, .5), (35, 6, 1))
    m.col((0, -4.6, 15.3), (30, 6, .8))
    for s in (-1, 1):
        m.col((s * 23, 8, 23), (12, 12, 46))
    m.info["adosse"] = "à enfoncer dans la pente : le rocher, fermé, va de y = 0 à +26 et contient la salle creusée"


def encastree_in(m):
    x1, y1 = 15.5, 21
    dallage(m, "Wall", -x1, .4, x1, y1, 1, 4.4, .6, k2="Stone")
    m.col((0, 10.5, .5), (31, 22, 1))
    # salle taillée dans la roche : voûte à coups de pic
    def voute(u, v):
        a = math.pi * u
        x = -(x1 + .2) * math.copysign(abs(math.cos(a)) ** .55, math.cos(a))
        z = 1 + 12.4 * math.sin(a) ** .55
        n = noise.noise(V((x * .35, v * 7, z * .35))) * .7
        return (x * (1 - n * .02), .4 + (y1 - .2) * v, z - abs(n) * (1 if z > 8 else .2))
    m.grille("Stone", voute, 22, 9)
    m.grille("Stone", lambda u, v: (voute(u, 1)[0] * v if v else 0, y1 + .2 + .5 * noise.noise(V((u * 9, v * 5, 2))), 1 + (voute(u, 1)[2] - 1) * v), 22, 5)
    for y in (3, 10, 17):
        etai(m, 0, y, 1, 11.4, 29, ep=1.1)
    # alcôves-lits dans la paroi du fond
    for s in (-1, 1):
        m.bloc("Wood", (s * 9.6, 19.2, 2.4), (8.6, 4, .5), ch=.1)
        m.grille("Accent", lambda u, v: (s * 9.6 + (u - .5) * 8, 17.6 + 3.2 * v, 2.9 + .2 * math.sin(u * 11) * math.sin(v * 6)), 10, 4)
        m.bloc("Wall", (s * 12.6, 19.4, 3.2), (1.6, 2.6, .7), ch=.24)
        for q in (-1, 1):
            m.bloc("Wood", (s * 9.6 + q * 4.4, 17.4, 5), (.6, .6, 8), ch=.08)
        m.bloc("Wood", (s * 9.6, 17.4, 9), (9.6, .7, .8), ch=.1)
        m.drap("Accent", (s * 9.6 - 4, 17.3, 8.6), (s * 9.6 - 1.4, 17.3, 8.6), 6, .22, 2, 7, 4, creux=0)
        m.col((s * 9.6, 19.2, 1.9), (8.6, 4, 1.8))
    atre(m, 0, 19.4, 1, 6.4, 6, 0, "Wall", conduit=5)
    # table faite d'un wagonnet
    with m.at(7, 7.4, 1):
        m.hexa("Trim", [(-2, -1.2, .9), (2, -1.2, .9), (2, 1.2, .9), (-2, 1.2, .9)], [(-2.8, -1.7, 2.8), (2.8, -1.7, 2.8), (2.8, 1.7, 2.8), (-2.8, 1.7, 2.8)])
        for x in (-1.4, 1.4):
            roue(m, x, -1.3, .7, .7, ep=.16, n=5)
            roue(m, x, 1.3, .7, .7, ep=.16, n=5)
        m.bloc("Wood", (0, 0, 3.0), (7.4, 4.2, .4), ch=.12)
        for i in range(3):
            chope(m, -2.4 + 2.2 * i, m.j(1), 3.2)
        m.col((0, 0, 1.6), (7, 4, 3.2))
    for x, y in ((3, 6), (3, 9), (11.4, 6), (11.4, 9)):
        tabouret(m, x, y, 1)
    tapis(m, -6, 9, 1, 8, 6)
    etagere(m, -14, 6, 1, 6, 6.4, -90)
    etagere(m, 14, 13.6, 1, 5, 6.4, 90)
    coffre(m, -11.6, 14.6, 1, 0)
    # outils de mine
    for i in range(3):
        m.cyl("Wood", (12.6 + i * .8, 1.4, 1), (12.9 + i * .8, .9, 6.4), .14, 6)
        m.tube("Trim", [(11.4 + i * .8, .9, 5.9), (12.4 + i * .8, .85, 6.5), (13.4 + i * .8, .9, 6.5), (14.2 + i * .8, .95, 5.9)], lambda t: .06 + .2 * math.sin(math.pi * t), 5)
    for i in range(5):
        m.roc("Trim", (-12.8 + m.j(1.6), 2.2 + m.j(.7), 1.3), (.6, .5, .5), 8)
    lampe_mineur(m, 0, 10, 12.2, 1.2)
    lampe_mineur(m, 7, 3, 12.2, 1)
    m.point("pnj", -4, 6, 1, 180, role="mineur")


modele("cruxmont_maison_encastree", C, 3, "maison", "Façade de pierre et de charpente encastrée dans la roche, galerie sur consoles ; dedans, une salle taillée au pic, étayée, avec lits en alcôve et table-wagonnet.",
       interieur=encastree_in)(encastree)


@modele("cruxmont_maison_encorbellement", C, 3, "maison", "Maison suspendue au-dessus du vide par quatre grandes contrefiches ; escalier accroché à la paroi et monte-charge à panier.")
def encorbellement(m):
    falaise(m, -26, 26, 62, 4, [], 12, 5, 3.4, 5.0, arriere=16)
    z = 27
    for x in (-10, -3.4, 3.4, 10):
        m.poutre("Wood", (x * .7, 2, 8), (x, -15.4, z), 1.4, 1.6, ch=.18)
        m.poutre("Wood", (x * .85, 0, 17), (x, -8, z), 1.0, 1.2, ch=.14)
        m.bloc("Trim", (x * .7, 1, 8), (2.4, 3, 2.4), ch=.2)
    for y in (-15.4, -9, -2):
        m.poutre("Wood", (-13, y, z + .3), (13, y, z + .3), 1.3, 1.4, ch=.16)
    m.planches("Wood", (-13.4, -17.4, z + .8), (0, 1, 0), (1, 0, 0), 19, 26.8, 10, .5, bout=.3)
    zz = z + 1.3
    mur_bois(m, (-11, -14), (11, -14), zz, 12, [(6, 4, 3.4, 5.2), (15, 6, 3.4, 5.2)])
    mur_bois(m, (11, -14), (11, 3), zz, 12, [(8, 3.4, 3.4, 5)])
    mur_bois(m, (-11, 3), (-11, -14), zz, 12, [(9, 5, 0, 8.8)])
    fenetre(m, -5, -14.2, zz + 3.4, 3.8, 5.2, volets=True)
    fenetre(m, 4, -14.2, zz + 3.4, 5.8, 5.2, croix=(2, 1))
    fenetre(m, 11.2, -6, zz + 3.4, 3.2, 5, 90)
    baie(m, -11.2, -6, zz, 5, 8.6, -90, porte="fermee", seuil=False, ep=1.6)
    m.ouverture(-11.2, -6, zz, 5, 8.6, -90)
    toles(m, pan(-14, 14, -18, zz + 11.6, 4, zz + 18.4, .8, 1.2), 9, 5)
    for x in (-10.4, 10.4):
        n = 5 if not m.lod else 2
        for i in range(n):
            ya, yb = -14 + 17 * i / n, -14 + 17 * (i + 1) / n
            f = lambda y: zz + 11.4 + 6.8 * (y + 18) / 22  # noqa: E731
            m.hexa("Wood", [(x - .4, ya, zz + 11.6), (x + .4, ya, zz + 11.6), (x + .4, yb - .1, zz + 11.6), (x - .4, yb, zz + 11.6)], [(x - .4, ya, f(ya)), (x + .4, ya, f(ya)), (x + .4, yb - .1, f(yb)), (x - .4, yb, f(yb))])
    # palier et escalier le long de la paroi
    m.planches("Wood", (-21, -9, zz - .5), (1, 0, 0), (0, 1, 0), 7.6, 9, 5, .5, bout=.3)
    garde_corps(m, (-21, -8.8, zz), (-13.8, -8.8, zz))
    garde_corps(m, (-21, -8.8, zz), (-21, 0, zz))
    m.poutre("Wood", (-20, 2, 15), (-20, -7.6, zz - .6), 1, 1.2, ch=.1)
    m.poutre("Wood", (-15, 2, 15), (-15, -7.6, zz - .6), 1, 1.2, ch=.1)
    # montée : volée à quai du mur, de droite (sol) à gauche (palier)
    escalier(m, 15.6, -4.6, 0, 4, 34, zz - .02, 90, n=26)
    for x in (4, -8):
        zb = zz * (15.6 - x) / 34
        m.poutre("Wood", (x, -2, 0), (x, -3.6, zb - .8), .9, ch=.1)
    m.col((-17.4, -4.4, zz - .3), (7.6, 9.2, .6))
    # monte-charge
    m.poutre("Wood", (13, -12, zz + 10.4), (20, -12, zz + 11), .9, 1.1, ch=.1)
    roue(m, 19, -12, zz + 9.4, 1.2, 0, ep=.25, n=5)
    m.cyl("Trim", (20.2, -12, zz + 9.4), (20.2, -12, 9), .09, 4)
    m.tour("Wood", [(1.6, 0), (2.1, 2.4), (1.95, 2.4), (1.5, .3)], 10, (20.2, -12, 5.2))
    for i in range(4):
        a = TAU * i / 4
        m.cyl("Trim", (20.2 + 2 * math.cos(a), -12 + 2 * math.sin(a), 7.5), (20.2, -12, 9.4), .07, 3)
    carillon(m, (-6.8, -17.4, zz + 11), (-3.2, -17.4, zz + 11.2), 5)
    lampe_mineur(m, -13.4, -11.4, zz + 10.6, 1.1)
    lampe_mineur(m, 8, -17.2, zz + 11, 1.1)
    tuyau_poele(m, 14.4, -2, 0, 52, .75, (10, -2, zz + 7))
    garde_corps(m, (-13.2, -17.2, zz), (13.2, -17.2, zz))
    m.col((0, -5.5, zz + 6), (23, 18, 13))
    m.col((0, 9, 31), (52, 11, 62))
    m.info["adosse"] = "falaise de 62 studs ; roche de y = 0 à +16"


@modele("cruxmont_maison_echelles", C, 3, "maison", "Trois logis empilés de guingois contre la paroi, reliés par des échelles et des paliers ; une lampe par étage, le linge entre deux.")
def echelles(m):
    falaise(m, -24, 24, 66, 5, [], 12, 5, 3.2, 9.0, arriere=17)
    E = ((-3, 22, 15, 0, "Wall"), (4, 19, 13, 17.4, "Wood"), (-4, 18, 12, 34, "Wood"))
    for i, (cx, lx, ly, z, mat) in enumerate(E):
        y0 = 4 - ly
        rz = (-1.5, 2, -2.5)[i]
        with m.at(cx, 0, z, rz):
            a, b = -lx / 2, lx / 2
            if i:
                m.planches("Wood", (a - 3, y0 - 5, 0), (0, 1, 0), (1, 0, 0), ly + 5, lx + 6, 9, .6, bout=.4)
                for x in (a, 0, b):
                    m.poutre("Wood", (x, 3, -7), (x, y0 - 4.4, -.1), 1.0, 1.2, ch=.12)
                garde_corps(m, (a - 2.8, y0 - 4.8, .6), (b + 2.8, y0 - 4.8, .6))
                m.col((0, y0 + ly / 2 - 2.5, .3), (lx + 6, ly + 5, .6))
            else:
                beton_wall(m, a - .8, y0 - .8, b + .8, 4)
            zz = .6 if i else 1
            tr = {"S": [(lx * .3, 4.8, -.4 if not i else 0, 8.8), (lx * .72, 4.6, 3.4, 5)]}
            if mat == "Wall":
                enceinte(m, a, y0, b, 4, zz, 14, {**tr, "N": None}, angle=None, k="Wall", k2="Stone", pas=3.4, creux=.35, bandeau="Wood")
            else:
                mur_bois(m, (a, y0), (b, y0), zz, 13, tr["S"])
                mur_bois(m, (b, y0), (b, 4), zz, 13)
                mur_bois(m, (a, 4), (a, y0), zz, 13)
            baie(m, a + lx * .3, y0 - .2, zz, 4.8, 8.6, porte="fermee", seuil=not i, ep=1.8)
            m.ouverture(a + lx * .3, y0, zz, 4.8, 8.6, nom=f"logis_{i + 1}")
            fenetre(m, a + lx * .72, y0 - .3, zz + 3.4, 4.4, 5, volets=i == 1)
            lampe_mineur(m, a + lx * .5, y0 - .6, zz + 11, 1.05, bras=1.4)
            m.col((0, y0 + ly / 2, zz + 7), (lx, ly, 14))
            if i == 2:
                toles(m, pan(a - 3, b + 3, y0 - 5, zz + 12.6, 5, zz + 18.6, .6, 1), 8, 4)
                for s in (-1, 1):
                    m.hexa("Wood", [(s * (lx / 2 - .4), y0, zz + 12.8), (s * (lx / 2 + .3), y0, zz + 12.8), (s * (lx / 2 + .3), 4, zz + 12.8), (s * (lx / 2 - .4), 4, zz + 12.8)],
                           [(s * (lx / 2 - .4), y0, zz + 14.6), (s * (lx / 2 + .3), y0, zz + 14.6), (s * (lx / 2 + .3), 4, zz + 17.6), (s * (lx / 2 - .4), 4, zz + 17.6)])
                carillon(m, (a, y0 - 4.6, zz + 12.2), (a + 7, y0 - 4.6, zz + 12.4), 7)
            else:
                m.bloc("Wood", (0, y0 + ly / 2, zz + 14 - (0 if not i else .8)), (lx + 1.4, ly + 1, .9), ch=.12)
                toles(m, pan(a - .6, b + .6, y0 - 3.4, zz + 11.2, y0, zz + 13.2), 6, 1)
    echelle(m, (15.4, -13.4, 0), (14.6, -12.2, 21.5))
    echelle(m, (-15.4, -12.6, 18), (-13.8, -11.8, 38))
    tuyau_poele(m, 12.4, 1, 17, 40, .7, (10, 1, 26))
    corde_linge(m, (-19, -4, 33), (-6.6, -13.4, 32.6), 4, 3.6, k="Trim", corde="Trim", mou=1.2)
    tonneau(m, 10.4, -10)
    caisse(m, -16.4, -10.6, 0, 2.6, 12)
    m.col((0, 10, 33), (48, 11, 66))
    m.info["adosse"] = "falaise de 66 studs ; roche de y = 0 à +17"


def beton_wall(m, x0, y0, x1, y1, h=1.0):
    n = max(2, round((x1 - x0) / 4)) if not m.lod else 1
    for i in range(n):
        w = (x1 - x0) / n
        m.bloc("Wall", (x0 + w * (i + .5), (y0 + y1) / 2, h / 2), (w - .06, y1 - y0 + m.j(.4), h + m.j(.12)), ch=.18)


def chevalement(m):
    beton_wall(m, -18, -14, 18, 14)
    # quatre jambes d'un ancien chevalement et sa molette
    H = 58
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.poutre("Wood", (sx * 16, sy * 15, 0), (sx * 4.4, sy * 4, H), 1.8, 1.8, ch=.22)
            m.bloc("Trim", (sx * 16, sy * 15, 1), (3.4, 3.4, 2), ch=.25)
    P = lambda sx, sy, z: (sx * melange(16, 4.4, z / H), sy * melange(15, 4, z / H), z)  # noqa: E731
    for z0, z1 in ((17, 30), (30, 43), (43, 56)):
        for a, b in (((-1, -1), (1, -1)), ((1, -1), (1, 1)), ((1, 1), (-1, 1)), ((-1, 1), (-1, -1))):
            m.poutre("Wood", P(*a, z1), P(*b, z1), 1.0, 1.2, ch=.12)
            m.poutre("Wood", P(*a, z0), P(*b, z1), .7, .8)
            if m.lod < 2:
                m.poutre("Wood", P(*b, z0), P(*a, z1), .7, .8)
                for q in (a, b):
                    m.rivet("Trim", V(P(*q, z1)) + V((0, q[1] * 1.1, 0)), (0, q[1], 0), .4, 6)
    m.bloc("Wood", (0, 0, H + .4), (12, 12, 1.2), ch=.2)
    for s in (-1, 1):
        m.bloc("Wood", (0, s * 1.8, H + 4), (1.4, 1, 7), ch=.12)
        m.poutre("Wood", (s * 5, 0, H + 1), (0, s * 1.8, H + 7), .7)
    roue(m, 0, 0, H + 7, 6, 0, ep=.7)
    m.cyl("Trim", (6, 0, H + 7), (6.4, 0, 20), .16, 5)
    m.cyl("Trim", (-6, 0, H + 7), (-24, 0, 1.5), .16, 5)
    m.bloc("Wood", (-25, 0, 1.6), (4, 6, 3), ch=.2)
    m.cyl("Trim", (-25, -2.4, 3.6), (-25, 2.4, 3.6), 1.1, 12)
    # maison fermée au pied, deux niveaux
    enceinte(m, -14, -11, 14, 11, 1, 13, {"S": [(8, 5.4, -.5, 9), (20.5, 6, 3.6, 5.2)], "E": [(11, 4, 3.6, 5.2)], "O": [(7, 3.6, 3.6, 5.2)], "N": [(14, 4, 3.6, 5.2)]}, angle="Wall", k="Wall", k2="Stone", pas=3.4, creux=.35, bandeau="Wood")
    baie(m, -6, -11.3, 1, 5.4, 8.6, porte="ouverte")
    m.ouverture(-6, -11, 1, 5.4, 8.6)
    fenetre(m, 6.5, -11.4, 4.6, 5.8, 5.2, croix=(2, 1))
    fenetre(m, 14.4, 0, 4.6, 3.8, 5.2, 90)
    fenetre(m, -14.4, 4, 4.6, 3.4, 5.2, -90)
    fenetre(m, 0, 11.4, 4.6, 3.8, 5.2, 180)
    z = 15
    for i, (a, b) in enumerate((((-12.4, -11), (12.4, -11)), ((12.4, -11), (12.4, 11)), ((12.4, 11), (-12.4, 11)), ((-12.4, 11), (-12.4, -11)))):
        mur_bois(m, a, b, z, 11, [((12.4, 5, 3, 5)) if i % 2 == 0 else (11, 4, 3, 5)])
    fenetre(m, 0, -11.2, z + 3, 4.8, 5, volets=True)
    fenetre(m, 0, 11.2, z + 3, 4.8, 5, 180)
    fenetre(m, 12.6, 0, z + 3, 3.8, 5, 90)
    fenetre(m, -12.6, 0, z + 3, 3.8, 5, -90)
    for s in (-1, 1):
        toles(m, lambda u, v: ((2 * u - 1) * 16.6, s * (14.4 - 14.4 * v), z + 10.2 + 9.6 * v ** 1.1), 9, 4)
        n = 6 if not m.lod else 3
        for i in range(n):
            ya, yb = -11 + 22 * i / n, -11 + 22 * (i + 1) / n
            f = lambda y: z + 9.8 + 9.6 * (1 - abs(y) / 14.4) ** 1.1  # noqa: E731
            m.hexa("Wood", [(s * 12, ya, z + 10.8), (s * 12.8, ya, z + 10.8), (s * 12.8, yb - .1, z + 10.8), (s * 12, yb, z + 10.8)], [(s * 12, ya, f(ya)), (s * 12.8, ya, f(ya)), (s * 12.8, yb - .1, f(yb)), (s * 12, yb, f(yb))])
    m.tube("Trim", [(-16.8, 0, z + 20.2), (16.8, 0, z + 20.2)], .6, 6)
    tuyau_poele(m, 9, 7, 26, 20)
    carillon(m, (2, -13.6, 25), (11, -13.6, 25), 9)
    lampe_mineur(m, -2, -11.6, 12.4, 1.2, bras=1.8)
    lampe_mineur(m, 14.4, -13.6, 24.6, 1.1)
    with m.at(20, -6):
        wagonnet_geo(m, plein=True)
    tonneau(m, -16.6, -16.8)
    collision_murs(m, -14, -11, 14, 11, 1, 25, [(-6, 5.4, 9)])
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.col((sx * 15.4, sy * 14.4, 5), (3, 3, 10))


def chevalement_in(m):
    dallage(m, "Wall", -13, -10, 13, 10, 1.25, 4.4, .5, k2="Stone")
    m.col((0, 0, .6), (26, 20, 1.25))
    # l'ancien puits, couvert d'une grille vitrée de lumière : on voit la mine
    m.tour("Wall", [(4, 1.2), (4.2, 1.6), (4, 3.2), (3.3, 3.4), (3.1, 1.6)], 16)
    m.tour("Glow", [(3.1, 1.7), (.01, 1.75)], 14, bouchons=False)
    for i in range(-3, 4):
        w = math.sqrt(3.4 ** 2 - (i * .95) ** 2)
        m.poutre("Trim", (i * .95, -w, 3.1), (i * .95, w, 3.1), .22)
        m.poutre("Trim", (-w, i * .95, 3.15), (w, i * .95, 3.15), .22)
    m.cyl("Trim", (0, 0, 3.2), (0, 0, 26), .14, 5)
    m.col((0, 0, 2.2), (7.6, 7.6, 2.2))
    m.point("lampe", 0, 0, 4)
    atre(m, 9.4, 8.2, 1.25, 6, 5.6, 0, "Wall", conduit=6)
    table(m, 8, -4, 1.25, 7, 3.8, 0, 4)
    banc(m, 8, -7, 1.25, 6)
    banc(m, 8, -1.2, 1.25, 6)
    etagere(m, 12.2, 1.6, 1.25, 4.6, 6.4, 90)
    etagere(m, -3, 9.2, 1.25, 6, 6.6, 0)
    coffre(m, 2.6, 8.8, 1.25, 0, 3)
    tapis(m, -8, -4, 1.25, 7, 5)
    escalier(m, -10.4, -8, 1.25, 4, 16.6, 14, 0, garde=True)
    for y in (-6, 0, 6):
        m.bloc("Wood", (0, y, 14.2), (26, .8, 1), ch=.1)
    plancher(m, "Wood", -12.4, -10.4, 12.4, 10.4, 15.6, 12, .5, (-12.4, -4.5, -8.2, 8.8), "y")
    with m.at(0, 0, 15.6):
        garde_corps(m, (-8, -4.4, 0), (-8, 8.6, 0))
        m.col((-8, 2, 1.8), (.5, 13, 3.6))
        lit(m, 8.4, 6, 0, 0, 7, 4.6)
        lit(m, -1, 6.2, 0, 0, 6.6, 3.8)
        coffre(m, 4, 9, 0)
        tapis(m, 5, -3, 0, 7, 5)
        table(m, 9.4, -7, 0, 4.6, 3, 0, 1)
        tabouret(m, 9.4, -4.4)
        etagere(m, 1, -9.6, 0, 5, 5.4, 180)
        lampe_mineur(m, 2, 0, 9.8, 1.2)
    lampe_mineur(m, 6, -4, 13, 1.1)
    lampe_mineur(m, -6, -8, 13, 1.1)
    m.point("pnj", 5.4, 3.6, 1.25, 180, role="porion")


def wagonnet_geo(m, plein=False, k="Trim", rivets=(.08, .36, .64, .92), cotes=14):
    """Wagonnet de mine : caisse évasée rivetée, châssis de bois, roues à boudin. Voie de 4 studs, longueur selon Y."""
    b = [(-1.5, -2.5, 1.9), (1.5, -2.5, 1.9), (1.5, 2.5, 1.9), (-1.5, 2.5, 1.9)]
    h = [(-2.4, -3.5, 5), (2.4, -3.5, 5), (2.4, 3.5, 5), (-2.4, 3.5, 5)]
    e = .22
    for i in range(4):
        j = (i + 1) % 4
        ip = [V(q) - V((math.copysign(e, q[0]), math.copysign(e, q[1]), 0)) for q in (b[i], b[j], h[j], h[i])]
        ex = [V(q) for q in (b[i], b[j], h[j], h[i])]
        m.hexa(k, ex, ip)
        if not m.lod:
            n = (ex[1] - ex[0]).cross(ex[3] - ex[0]).normalized()
            for u in rivets:
                for v in (.12, .88):
                    m.rivet(k, ex[0].lerp(ex[1], u).lerp(ex[3].lerp(ex[2], u), v), n, .13, 4)
        m.poutre(k, h[i], h[j], .4, .36, ch=.05)
        m.poutre(k, V(b[i]) + V((0, 0, 0)), V(h[i]), .42, .42, ch=.05)
    m.bloc(k, (0, 0, 1.95), (3, 5, .25))
    for s in (-1, 1):
        m.bloc("Wood", (s * 1.1, 0, 1.45), (.6, 6.4, .7), ch=.08)
        m.bloc("Wood", (0, s * 3.4, 1.45), (3, .6, .8), ch=.08)
        m.tour(k, [(.5, 0), (.42, .5), (.6, .6), (.55, .8)], 8, (0, s * 3.7, 1.45), Matrix.Rotation(rad(90 * s), 4, "X"))
        for y in (-1.7, 1.7):
            with m.at(s * 1.75, y, .85, mat=Matrix.Rotation(rad(90 * s), 4, "Y")):
                m.tour(k, [(.95, -.22), (.95, -.1), (.78, -.08), (.76, .28), (.3, .3), (.2, .42)], cotes)
        m.cyl(k, (-1.7, s * 1.7, .85), (1.7, s * 1.7, .85), .16, 6)
    if plein:
        for i in range(16 if not m.lod else 4):
            t = m.r.uniform(.5, .95) * (1.5 if m.lod else 1)
            m.roc("Stone" if i % 4 else k, (m.j(1.5), m.j(2.5), 4.5 + m.r.uniform(0, .9)), (t, t, t * .8), 8)
        for i in range(3 if not m.lod else 1):
            m.roc("Glow", (m.j(1.2), m.j(2), 5.4), (.28, .26, .5), 6)


modele("cruxmont_maison_chevalement", C, 3, "maison", "Maison d'un porion installée dans un ancien chevalement : la grande molette tourne encore au-dessus du toit, le puits éclaire le salon.",
       interieur=chevalement_in)(chevalement)


@modele("cruxmont_maison_wagons", C, 3, "maison", "Logis sous un surplomb de roche, fait de trois vieux wagons à minerai couchés côte à côte ; toits de tôle cintrée.")
def wagons(m):
    falaise(m, -30, 30, 44, 9, [], 12, 5, 3, 13.0, avance=8, arriere=19)
    # surplomb
    for i in range(7 if m.lod < 2 else 3):
        x = -24 + 8 * i if m.lod < 2 else -20 + 20 * i
        m.roc("Stone", (x + m.j(2), 3 + m.j(1.5), 34 + m.j(2)), (6.5, 7, 5.5), 14)
    beton_wall(m, -27, -11, 27, 8, 1.2)
    m.col((0, -1.5, .6), (54, 19, 1.2))
    for q, (cx, h, k) in enumerate(((-17.5, 14, "Trim"), (0, 18, "Roof"), (17.5, 13, "Trim"))):
        with m.at(cx, 0, 1.2):
            r = 7.6
            # corps cintré : couples et tôles
            for y in (-9, -4.5, 0, 4.5) if m.lod < 2 else (-9,):
                P = [(r * math.cos(a) * 1.02, y, h - r + r * math.sin(a) * 1.02) for a in [math.pi * i / 10 for i in range(11)]]
                m.tube("Trim" if k == "Roof" else "Roof", [(r * 1.02, y, 0)] + P + [(-r * 1.02, y, 0)], .42, 5)
            n = 14 if not m.lod else 8
            A = [(r, 0)] + [(r * math.cos(math.pi * i / n), h - r + r * math.sin(math.pi * i / n)) for i in range(n + 1)] + [(-r, 0)]
            N = len(A)
            m.faces(k, [(x, yy, z) for yy in (-8.8, 9.5) for x, z in A], [(i, (i + 1) % N, N + (i + 1) % N, N + i) for i in range(N)] + [tuple(range(N)), tuple(range(2 * N - 1, N - 1, -1))])
            for s in (-1, 1):
                m.bloc(k, (s * r, -1.5, (h - r) / 2), (.5, 15, h - r))
                m.planches("Wood", (s * (r + .1), -9 if s > 0 else 6, .4), (0, s, 0), (0, 0, 1), 15, 4, 8, .3, bout=.4)
            # façade de planches en demi-lune
            n = 10 if not m.lod else 5
            for i in range(n):
                x0, x1 = -r + 2 * r * i / n, -r + 2 * r * (i + 1) / n
                f = lambda x: h - r + math.sqrt(max(0, r * r - x * x)) - .2  # noqa: E731
                xm = (x0 + x1) / 2
                zb = 9 if abs(xm + (1.6 if q != 1 else 0)) < 2.6 else 0
                m.hexa("Wood", [(x0 + .05, -9.3, zb), (x1 - .05, -9.3, zb), (x1 - .05, -8.7, zb), (x0 + .05, -8.7, zb)], [(x0 + .05, -9.3, f(x0)), (x1 - .05, -9.3, f(x1)), (x1 - .05, -8.7, f(x1)), (x0 + .05, -8.7, f(x0))])
            x = -1.6 if q != 1 else 0
            baie(m, x, -9.3, 0, 4.6, 8.4, porte="fermee", ep=1.6)
            m.ouverture(x, -9.3, 0, 4.6, 8.4, nom=f"wagon_{q + 1}")
            if q != 1:
                fenetre(m, 4.4, -9.4, 3.6, 2.6, 4, croix=(1, 0))
            else:
                m.tour("Trim", [(2.2, -.3), (2.4, .2), (1.7, .4), (1.6, -.3)], 14, (0, -9.4, 13.6), Matrix.Rotation(rad(90), 4, "X"), bouchons=False)
                m.tour("Glow", [(1.7, 0), (.01, .1)], 12, (0, -9.4, 13.6), Matrix.Rotation(rad(90), 4, "X"), bouchons=False)
            m.col((0, -1.5, h / 2), (15.4, 15.6, h))
            lampe_mineur(m, 4.2 if q != 1 else 5, -9.6, 10.4, 1, bras=1.2)
            # roues démontées, posées en décor
            roue(m, -5.4 if q else 6, -10.6, 1.8, 1.8, 8, ep=.3, n=6)
    tuyau_poele(m, -9, -2, 12, 14, .7, (-12, -2, 11))
    tuyau_poele(m, 9, 1, 12, 16, .7, (12, 1, 11))
    toles(m, pan(-8, 8, -14.6, 11.4, -9.2, 13, .3), 6, 1)
    for s in (-1, 1):
        m.poutre("Wood", (s * 7, -14, 0), (s * 7, -14, 11.4), .8, ch=.1)
    carillon(m, (-6, -14.2, 11), (6, -14.2, 11), 11, 1.6, 4.2)
    banc(m, -10, -13, 0, 6)
    tonneau(m, 10.4, -13)
    m.col((0, 15, 22), (60, 11, 44))
    m.info["adosse"] = "falaise de 44 studs avec surplomb ; roche de y = +5 à +19"


@modele("cruxmont_maison_double", C, 3, "maison", "Deux façades en arc autour d'un escalier taillé qui monte dans la roche ; grande galerie commune et le plus grand carillon de la rue.")
def double(m):
    falaise(m, -36, 36, 52, 3, [(-29, -6.5, -1, 25, 4.5), (6.5, 29, -1, 25, 4.5), (-5, 5, -1, 17, 14.4)], 14, 4.6, 2.8, 21.0, arriere=15)
    for s in (-1, 1):
        with m.at(s * 17.6):
            levres(m, -11.4, 11.4, 0, 25, 0, t=2)
            beton_wall(m, -11, -4, 11, 2)
            mur(m, (-11, -.8), (11, -.8), 1, 13, 2, [(7 if s > 0 else 15, 5, -.5, 8.9), (16 if s > 0 else 6, 4, 3.4, 5)], k="Wall", k2="Stone", pas=3.2, creux=.35, bandeau="Wood")
            baie(m, -4 * s, -1, 1, 5, 8.6, porte="fermee")
            m.ouverture(-4 * s, -1, 1, 5, 8.6, nom=f"logis_{'gauche' if s < 0 else 'droit'}")
            fenetre(m, 5 * s, -1.4, 4.4, 3.8, 5, volets=True)
            # niveau haut : arc de voussoirs et verrière
            n = 9 if m.lod < 2 else 4
            for i in range(n):
                a0, a1 = math.pi * i / n + .01, math.pi * (i + 1) / n - .01
                f = lambda a, r: V((r * 1.12 * math.cos(a), 0, 15.6 + r * .92 * math.sin(a)))  # noqa: E731
                p = [f(a0, 7.6), f(a0, 10), f(a1, 10), f(a1, 7.6)]
                m.hexa("Wall" if i % 2 else "Stone", [q + V((0, -2.4 - (.4 if i == n // 2 else 0), 0)) for q in p], [q + V((0, 1.4, 0)) for q in p])
            m.faces("Glow", [(0, -.6, 15.6)] + [(8.4 * math.cos(math.pi * i / 12), -.6, 15.6 + 6.9 * math.sin(math.pi * i / 12)) for i in range(13)], [(0, i, i + 1) for i in range(1, 13)])
            for i in range(1, 6):
                a = math.pi * i / 6
                m.poutre("Wood", (0, -.9, 15.6), (8.4 * math.cos(a), -.9, 15.6 + 6.9 * math.sin(a)), .4)
            m.tube("Wood", [(4.4 * math.cos(math.pi * i / 10), -.9, 15.6 + 3.6 * math.sin(math.pi * i / 10)) for i in range(11)], .24, 5)
            lampe_mineur(m, 0, -2, 12.6, 1.15, bras=1.6)
            m.col((0, 2, 13), (23, 6, 26))
    # escalier taillé
    for i in range(12):
        m.bloc("Wall", (0, -3 + i * 1.5, .6 + i * .55), (9 - (i % 2) * .2, 1.6, 1.2 + i * 1.1), ch=.12)
    m.rampe((0, -4, 0), (0, 14, 13), 9)
    etai(m, 0, -1.8, 0, 15.4, 9.6, ep=1.5)
    m.bloc("Glow", (0, 13.4, 13), (8.4, .3, 8))
    # galerie commune
    m.planches("Wood", (-29, -8.2, 14.4), (0, 1, 0), (1, 0, 0), 6.4, 58, 5, .55, bout=.4)
    m.col((0, -5, 14.7), (58, 6.4, .7))
    for x in (-27, -17.6, -8, 8, 17.6, 27):
        m.poutre("Wood", (x, -1.4, 8), (x, -7.6, 14.3), .9, 1, ch=.1)
        m.bloc("Wood", (x, -7.6, 20.4), (.8, .8, 11.4), ch=.1)
    garde_corps(m, (-29, -8, 15), (29, -8, 15))
    toles(m, pan(-31, 31, -11, 25.6, 2.6, 31, .5, 0), 18, 3)
    carillon(m, (-7, -9, 25.2), (7, -9, 25.2), 13, 2.2, 6.6, .22)
    corde_linge(m, (8.4, -8.6, 23), (17.6, -8.6, 23), 3, 4, mou=.6)
    tuyau_poele(m, -25, -1, 28, 15)
    tuyau_poele(m, 24, -1, 28, 13)
    caisse(m, 27, -5.6, 0, 2.6, 8)
    tonneau(m, -26.6, -5.8)
    m.info["adosse"] = "falaise de 52 studs ; l'escalier central mène à un palier ou à une galerie du terrain, z = 13"


# ----------------------------------------------------------------------------------------------
# Fonderie d'Oda
# ----------------------------------------------------------------------------------------------

def fonderie(m):
    X, Y = 38, 26
    beton_wall(m, -X - 2, -Y - 2, X + 2, Y + 2, 1.4)
    m.rampe((0, -Y - 9, 0), (0, -Y - 1, 1.4), 26)
    for i in range(2):
        m.bloc("Wall", (0, -Y - 3.2 - i * 2.2, .95 - .5 * i), (26, 2.3, .95), ch=.15)
    enceinte(m, -X, -Y, X, Y, 1.4, 22, {"S": [(X, 18, -.4, 15.4), (13, 9, 6, 9), (63, 9, 6, 9)], "E": [(13, 8, 6, 9), (39, 8, 6, 9)], "O": [(13, 8, 6, 9), (39, 8, 6, 9)]},
             angle="Wall", k="Wall", k2="Stone", pas=4.2, creux=.45, ep=2.4, fruit=.02, bandeau="Trim")
    for x in (-25, 25):
        fenetre(m, x, -Y - .6, 7.4, 8.6, 9, croix=(3, 2))
    for s in (-1, 1):
        for y in (-13, 13):
            fenetre(m, s * (X + .6), y, 7.4, 7.6, 9, s * 90, croix=(3, 2))
        for y in (-Y, 0, Y):
            m.poutre("Wood", (s * (X + 7), y, 0), (s * (X + .6), y, 21), 1.6, 1.8, ch=.2)
    etai(m, 0, -Y - 1.4, 1.4, 15.6, 18, ep=2)
    m.ouverture(0, -Y, 1.4, 18, 15)
    # trois sheds de tôle, verrières au nord... côté rue
    for i in range(3):
        y0 = -Y - 2.4 + i * 18.6
        toles(m, pan(-X - 3, X + 3, y0 + 18.6, 24, y0, 37, .4), 17, 4)
        m.bloc("Glow", (0, y0 + 1, 30), (2 * X - 1, .3, 10.4))
        for j in range(17 if not m.lod else 5):
            n = 16 if not m.lod else 4
            m.bloc("Trim", (-X + 2 * X * j / n, y0 + .7, 30), (.4, .5, 11))
        for z in (24.8, 30, 35.6):
            m.bloc("Trim", (0, y0 + .7, z), (2 * X + 1, .5, .6))
        for s in (-1, 1):
            m.faces("Wood", [(s * (X + .4), y0 + 1, 23.6), (s * (X + .4), y0 + 18.4, 23.6), (s * (X + .4), y0 + 1, 36.2), (s * (X - .4), y0 + 1, 23.6), (s * (X - .4), y0 + 18.4, 23.6), (s * (X - .4), y0 + 1, 36.2)], [(0, 1, 2), (3, 5, 4), (1, 4, 5, 2), (0, 2, 5, 3)])
    # haut fourneau, au flanc droit : tour cerclée, couronne de feu
    fx, fy = X + 15, 6
    with m.at(fx, fy):
        m.tour("Wall", [(13, 0), (13.4, 1.4), (12, 3), (11.4, 14), (12.6, 24), (12, 32), (9.4, 48), (7.6, 62), (8.2, 64)], 16)
        for z, r in ((4, 12.1), (14, 11.7), (24, 12.9), (33, 12), (42, 10.6), (52, 9), (61, 7.9)):
            m.tour("Trim", [(r, -.8), (r + .55, -.5), (r + .55, .5), (r, .8)], 16, (0, 0, z), bouchons=False)
            for i in range(8 if not m.lod else 0):
                a = TAU * i / 8
                m.rivet("Trim", ((r + .5) * math.cos(a), (r + .5) * math.sin(a), z), (math.cos(a), math.sin(a), 0), .42, 4)
        for i in range(8 if m.lod < 2 else 0):
            a = TAU * i / 8 + .2
            m.poutre("Trim", (12 * math.cos(a), 12 * math.sin(a), 4), (12.9 * math.cos(a), 12.9 * math.sin(a), 24), .8)
            m.poutre("Trim", (12.9 * math.cos(a), 12.9 * math.sin(a), 24), (8 * math.cos(a), 8 * math.sin(a), 61), .7)
        m.tour("Trim", [(8, 63.4), (10.4, 65), (10.8, 67), (9, 67.4), (7.4, 65.6)], 16, bouchons=False)
        m.tour("Glow", [(8.4, 65.8), (3, 67.4), (.01, 68)], 14, bouchons=False)
        m.flamme("Glow", (0, 0, 66), 13, 5.4, 6)
        m.point("feu", 0, 0, 69)
        m.point("fumee", 0, 0, 78)
        # tuyère annulaire
        m.tour("Trim", [(15.6 + 1.3 * math.cos(TAU * i / 8), 18 + 1.3 * math.sin(TAU * i / 8)) for i in range(9)], 18, bouchons=False)
        for i in range(6):
            a = TAU * i / 6
            tuyau(m, [(15.6 * math.cos(a), 15.6 * math.sin(a), 17), (14.6 * math.cos(a), 14.6 * math.sin(a), 11), (12 * math.cos(a), 12 * math.sin(a), 8.4)], .6)
            if i % 2:
                m.tour("Glow", [(.9, -.2), (.9, .3), (.01, .5)], 8, (12.2 * math.cos(a), 12.2 * math.sin(a), 6), Matrix.Rotation(a, 4, "Z") @ Matrix.Rotation(rad(90), 4, "Y"))
        m.col((0, 0, 32), (22, 22, 64))
    # rampe à wagonnets jusqu'au gueulard
    a, b = V((fx - 2, fy + 46, 0)), V((fx - 2, fy + 8.6, 60))
    for s in (-1, 1):
        m.poutre("Wood", a + V((s * 2.4, 0, 0)), b + V((s * 2.4, 0, 0)), 1, 1.6, ch=.1)
        m.poutre("Trim", a + V((s * 2, 0, 1)), b + V((s * 2, 0, 1)), .3, .4)
    for i in range(16 if not m.lod else 5):
        p = a.lerp(b, (i + .5) / (16 if not m.lod else 5)) + V((0, 0, .6))
        m.bloc("Wood", p, (6, .9, .5))
    for t in (.3, .55, .8):
        p = a.lerp(b, t)
        for s in (-1, 1):
            m.poutre("Wood", (p.x + s * 5, p.y + 2, 0), (p.x + s * 2, p.y, p.z - .6), 1, ch=.1)
        m.poutre("Wood", (p.x - 4, p.y + 1.4, p.z * .45), (p.x + 4, p.y + 1.4, p.z * .45), .7)
    with m.at(mat=Matrix.Translation(a.lerp(b, .42) + V((0, 0, 1.3))) @ Matrix.Rotation(-math.atan2(60, 37.4), 4, "X")):
        wagonnet_geo(m, True, rivets=(.08, .5, .92), cotes=11)
    # le grand jeu de cloches d'Oda : elle accorde chaque coulée
    for s in (-1, 1):
        m.poutre("Wood", (s * 13.4, -Y - 6, 0), (s * 13.4, -Y - 6, 21), 1.4, ch=.18)
    m.poutre("Wood", (-15, -Y - 6, 21), (15, -Y - 6, 21), 1.4, 1.5, ch=.18)
    for i in range(9 if m.lod < 2 else 4):
        x = -12 + 24 * i / (8 if m.lod < 2 else 3)
        if abs(x) < 7.5:
            continue
        L = 5 + 7 * i / 8
        m.cyl("Trim", (x, -Y - 6, 20), (x, -Y - 6, 19.2), .1, 4)
        m.tour("Trim", [(.62, -L), (.7, -L + .3), (.6, -.4), (.3, 0)], 10, (x, -Y - 6, 19.2))
    m.point("carillon", 0, -Y - 6, 17, note="Oda accorde chaque coulée à l'oreille")
    for s in (-1, 1):
        lampe_mineur(m, s * 11, -Y - 2, 15, 1.6, bras=2)
        with m.at(s * 22, -Y - 8, 0, 80):
            wagonnet_geo(m, s > 0, rivets=(.08, .5, .92), cotes=11)
        m.col((s * 22, -Y - 8, 2.5), (7, 5, 5))
    collision_murs(m, -X, -Y, X, Y, 1.4, 22, [(0, 18, 15.4)], 3)


def fonderie_in(m):
    X, Y, z = 37, 25, 1.6
    dallage(m, "Stone", -X, -Y, X, Y, z, 7, .6, k2="Wall")
    m.col((0, 0, .8), (2 * X, 2 * Y, 1.6))
    with m.at(0, 0, z):
        # trou de coulée, rigole et lit de sable avec barres-notes en train de refroidir
        with m.at(32, 6):
            m.tour("Wall", [(6, 0), (5.6, 12), (4.4, 14)], 12)
            m.bloc("Glow", (-5.4, 0, 2.4), (1.2, 2.4, 2.6))
            for s in (-1, 1):
                m.bloc("Wall", (-5.8, s * 2, 2.6), (1.8, 1.6, 5.2), ch=.2)
            m.bloc("Wall", (-5.8, 0, 5), (2, 5.6, 1.6), ch=.25)
            m.col((0, 0, 6), (11, 11, 12))
            m.point("feu", -7, 0, 3)
        for i in range(8):
            for s in (-1, 1):
                m.bloc("Wall", (24.5 - i * 2.6, 6 + s * 1.7, .7), (2.5, 1, 1.4 + m.j(.12)), ch=.14)
        m.grille("Glow", lambda u, v: (5.4 + 21 * u, 6 + (v - .5) * 2.5, .9 + .06 * math.sin(u * 30)), 16, 2)
        m.bloc("Wall", (-8, 6, .5), (27, 21, 1), ch=.2)
        m.col((-8, 6, .5), (27, 21, 1))
        for i in range(7):
            x = -19 + i * 3.6
            L = 8 + i * 1.5
            m.bloc("Trim", (x, 6, 1.1), (2.2, L + 1, .3))
            m.bloc("Glow" if i > 3 else "Trim", (x, 6, 1.3), (1.3, L, .4), ch=.08)
        m.grille("Glow", lambda u, v: (-6 + 12 * u, 17.8 + (v - .5) * 1.2, 1.12), 6, 1)
        m.bloc("Glow", (5, 11.9, 1.12), (1.2, 12, .14))
        # pont roulant et poche
        for y in (-14, 21):
            m.bloc("Trim", (0, y, 17.6), (72, 1.2, 1.6), ch=.15)
            for x in (-34, -17, 0, 17, 34):
                m.bloc("Wood", (x, y + (1.2 if y > 0 else -1.2), 9), (1.6, 1.6, 18), ch=.2)
                m.poutre("Wood", (x, y + (1.2 if y > 0 else -1.2), 12), (x + 4 * (1 if x < 0 else -1), y, 17), .9, 1)
                m.col((x, y + (1.2 if y > 0 else -1.2), 9), (2, 2, 18))
        for x in (12.6, 16.6):
            m.bloc("Trim", (x, 3.5, 19), (1.1, 37, 1.8), ch=.15)
        m.bloc("Trim", (14.6, 6, 20.2), (6, 4, 1.4), ch=.2)
        roue(m, 14.6, 4.6, 21.6, 1.3, ep=.4, n=5)
        roue(m, 14.6, 7.4, 21.6, 1.3, ep=.4, n=5)
        for s in (-1, 1):
            m.chaine("Trim", (14.6 + s * 2.4, 6, 19.4), (14.6 + s * 2.4, 6, 12.6), pas=.9, r=.12)
        m.tour("Trim", [(1.9, 6.4), (2.4, 7), (2.9, 11), (3.2, 11.4), (2.9, 11.6), (2.6, 10.4)], 16, (14.6, 6, 0))
        m.tour("Glow", [(2.6, 10.8), (.01, 11)], 14, (14.6, 6, 0), bouchons=False)
        m.poutre("Trim", (11.4, 6, 10.4), (17.8, 6, 10.4), .7)
        m.point("feu", 14.6, 6, 12)
        # établi d'Oda, face au mur muré : des barres étiquetées, un diapason géant
        with m.at(-28, -16):
            table(m, 0, 0, 0, 11, 4.6, 0, 3, 3.4)
            for i in range(6):
                m.cyl("Trim", (-4.6 + i * 1.3, -1.4, 3.7), (-4.6 + i * 1.3, 1.5, 3.7), .2, 6)
            m.col((0, 0, 1.8), (11, 4.6, 3.6))
            m.point("pnj", 0, 4, 0, 0, role="Oda")
            m.tour("Wall", [(1.8, 0), (1.6, 1)], 8, (8.6, 0, 0))
            m.cyl("Trim", (8.6, 0, .9), (8.6, 0, 4), .3, 8)
            for s in (-1, 1):
                m.tube("Trim", [(8.6, 0, 4), (8.6 + s * .9, 0, 4.4), (8.6 + s * 1.1, 0, 5.4), (8.6 + s * 1.1, 0, 10)], .28, 8)
            m.point("diapason", 8.6, -2, 0)
        carillon(m, (-36.6, -8, 13), (-36.6, 12, 13), 14, 3, 9, .3)
        ratelier(m, 24, -23, 0, 180, 6, 8)
        for i in range(4):
            tonneau(m, 34, -20 + i * 3.4, 0, 1.4, 3)
        for i in range(10):   # lingots empilés
            m.bloc("Trim", (30 - (i % 4) * 1.7, -20.6 + (i // 4) * .2, .4 + (i // 4) * .72), (1.5, 3.4, .66), ch=.12, haut=.8)
        outils(m, 0, 24, 9, 14, 0, 12)
        etagere(m, 12, 23.6, 0, 8, 8, 0)
        etagere(m, 21, 23.6, 0, 7, 8, 0)
        for x in (-6, 6):
            banc(m, x, -20, 0, 7)
        with m.at(4, -9, 0, 30):
            wagonnet_geo(m, True)
            m.col((0, 0, 2.5), (5, 7, 5))
        for x, y in ((-26, -8), (-26, 14), (0, -8), (24, -10), (0, 18)):
            lampe_mineur(m, x, y, 17, 1.7)
        for x in (-25, 0, 25):
            m.poutre("Wood", (x, -25, 21.8), (x, 25, 21.8), 1.3, 1.5, ch=.15)
        m.point("coulee", 14.6, -2, 0, note="fête de la Coulée : la poche se vide dans les moules, chaque barre donne sa note")


modele("cruxmont_fonderie_oda", C, 3, "bâtiment unique", "Fonderie de la Fondeuse Oda : haut fourneau cerclé de 68 studs, rampe à wagonnets, sheds de tôle, pont roulant, lit de coulée où chaque barre donne une note.",
       unique=True, interieur=fonderie_in)(fonderie)


# ----------------------------------------------------------------------------------------------
# Bouche de mine, ascenseur, voies, passerelles
# ----------------------------------------------------------------------------------------------

@modele("cruxmont_bouche_mine", C, 3, "bâtiment unique", "Entrée de la mine du Fer-Chantant : portail étayé de 22 studs, double voie, treuils et lampes ; à droite, la Galerie murée d'où vient un son sous les pioches.", unique=True)
def bouche(m):
    falaise(m, -58, 58, 84, 4, [(-15, 15, -1, 25, 32.6), (28, 42, -1, 16, 9)], 32, 6, 5, 33.0, crete=lambda x: 1 + .18 * math.cos(x * .05))
    levres(m, -15, 15, 0, 25, 1, t=3.4)
    levres(m, 28, 42, 0, 16, 2, t=2.4)
    for i, y in enumerate((-9, -2, 8, 18, 28)):
        etai(m, 0, y, 0, 21 - i * .4, 23, ep=2.2 if i < 2 else 1.6)
    for s in (-1, 1):       # flancs du boyau et boisage
        m.planches("Wood", (s * 12.6, 0 if s < 0 else 30, 0), (0, 1 if s < 0 else -1, 0), (0, 0, 1), 30, 20, 11, .5, .5, bout=1.4)
        m.col((s * 14, 15, 11), (3, 32, 22))
    m.planches("Wood", (-12, 0, 21.6), (0, 1, 0), (1, 0, 0), 30, 24, 10, .4, .4, bout=1)
    m.bloc("Glow", (0, 31.8, 7), (3, .3, 3.4))
    # fronton : plaque, grande barre qu'on frappe à chaque relève
    m.bloc("Wood", (0, -10.6, 26.4), (26, 1.2, 5.4), ch=.3)
    m.bloc("Trim", (0, -11.4, 26.4), (22, .5, 3.8), ch=.12)
    for i in range(9 if not m.lod else 0):   # pioches croisées et rivets
        m.rivet("Trim", (-10 + 2.5 * i, -11.7, 28), (0, -1, 0), .24, 5)
    for s in (-1, 1):
        m.poutre("Wood", (-s * 4, -12.2, 22.8), (s * 4, -12.2, 31.6), .55)
        q = V((s * 4, -12.2, 31.6))
        m.tube("Trim", [q + V((-3.2, 0, -.6 * s * s)), q + V((-1.2, 0, .9)), q + V((1, 0, .8)), q + V((3, 0, -.8))], lambda t: .1 + .5 * math.sin(math.pi * t), 6)
        for y in (-14, -2, 10, 22):
            lampe_mineur(m, s * 10.4, y, 18.6, 1.5) if y > -14 else None
        m.poutre("Wood", (s * 15, -12, 0), (s * 12.6, -9, 22), 1.8, 2, ch=.2)
        lampe_mineur(m, s * 17, -13, 13.4, 1.8)
        m.poutre("Wood", (s * 17, -13, 0), (s * 17, -13, 13.6), .8, ch=.1)
    carillon(m, (-9, -11.6, 22), (9, -11.6, 22), 9, 2, 3.4, .22)
    # double voie
    for x in (-5, 5):
        with m.at(x, 3):
            voie(m, 48)
    with m.at(-5, -14, .9):
        wagonnet_geo(m, True)
        m.col((0, 0, 2.6), (5, 7.4, 5))
    with m.at(5, 12, .9):
        wagonnet_geo(m, False)
    # Galerie murée
    for i in range(6 if m.lod < 2 else 3):
        zz = 2.6 * i if m.lod < 2 else 5 * i
        for j in range(5 if m.lod < 2 else 2):
            w = 13.4 / (5 if m.lod < 2 else 2)
            x = 28.4 + w * (j + .5) + (.6 if i % 2 else 0)
            if zz > 10 and abs(x - 35) > 4.6:
                continue
            m.bloc("Wall", (x, 3.4 + m.j(.4), zz + 1.3), (w - .12, 2.6, 2.5 if m.lod < 2 else 4.9), (m.j(2), 0, m.j(2)), ch=.24)
    etai(m, 35, 1.2, 0, 14.4, 12.4, ep=1.5)
    for a, b in (((29.6, .4, 3), (40.6, .2, 11)), ((29.8, .2, 11.4), (40.4, 0, 3.4)), ((29, .3, 7.2), (41, .1, 6.8))):
        m.poutre("Wood", a, b, 1.5, .5, ch=.08)
    m.tube("Glow", [(33.6, 1.9, 4.6), (34.4, 1.85, 5.6), (34, 1.85, 6.4), (35.2, 1.85, 7.8)], .1, 4)   # une fente laisse passer une lueur
    m.point("galerie_muree", 35, -3, 0, 180, note="sonne sous les pioches (c7_01) ; le mari d'Oda est derrière le mur")
    # offrandes : lampes et casques
    for i in range(5):
        x = 30.6 + i * 2.2
        m.tour("Trim", [(.9, 0), (.95, .12), (.62, .2), (.58, .55), (.3, .82), (.02, .9)], 10, (x, -1.8 - (i % 2) * 1.1, 0))
    lampe_mineur(m, 35, -2.6, 3.2, 1)
    # treuil et tas de minerai
    with m.at(-28, -10):
        for s in (-1, 1):
            m.poutre("Wood", (s * 3, -2.6, 0), (s * 3, 0, 6.4), .9, ch=.1)
            m.poutre("Wood", (s * 3, 2.6, 0), (s * 3, 0, 6.4), .9, ch=.1)
        m.cyl("Wood", (-3.4, 0, 6), (3.4, 0, 6), 1.5, 12)
        for i in range(6 if not m.lod else 0):
            m.tour("Trim", [(1.55, -.18), (1.7, 0), (1.55, .18)], 12, (-2 + i * .8, 0, 6), Matrix.Rotation(rad(90), 4, "Y"), bouchons=False)
        roue(m, 4.4, 0, 6, 2.6, 90, ep=.25, n=6)
        m.col((0, 0, 3.4), (8, 6, 7))
    for i in range(22 if not m.lod else 7):
        a, q = m.r.uniform(0, TAU), m.r.uniform(0, 1) ** .6
        t = m.r.uniform(1, 2.4)
        m.roc("Stone" if i % 5 else "Trim", (-43 + 9 * q * math.cos(a), -8 + 6 * q * math.sin(a), 4.6 * (1 - q)), (t, t, t * .8), 9)
    m.ouverture(0, -9, 0, 22, 20, nom="mine")
    m.col((-37, 12, 42), (44, 16, 84))
    m.col((37, 12, 42), (44, 16, 84))
    m.col((35, 3.4, 8), (14, 3, 16))
    m.col((0, 12, 54), (30, 16, 60))
    m.col((0, 32, 11), (28, 2, 22))
    m.info["adosse"] = "falaise de 84 à 99 studs ; la galerie s'enfonce jusqu'à y = +32"


def voie(m, L, k="Trim"):
    """Voie de 4 studs d'écartement, selon Y, traverses et rails ; dessus du rail à 0,9."""
    n = max(2, round(L / 3))
    if m.lod:
        n = max(1, n // 2)
    for i in range(n):
        m.bloc("Wood", (m.j(.15), -L / 2 + L * (i + .5) / n, .25), (6.2 + m.j(.3), 1.0, .5), (0, 0, m.j(2)), ch=.08)
    for s in (-1, 1):
        m.bloc(k, (s * 2, 0, .56), (.62, L, .14))
        m.bloc(k, (s * 2, 0, .72), (.2, L, .24))
        m.bloc(k, (s * 2, 0, .88), (.4, L, .14))
        if not m.lod:
            for i in range(0, n):
                m.rivet(k, (s * 2.4, -L / 2 + L * (i + .5) / n, .5), (0, 0, 1), .15, 4)


@modele("cruxmont_ascenseur_tour", C, 3, "machine", "Ascenseur à contrepoids : tour de charpente de 96 studs, molette de tête, guides, paliers à z = 1,2, 46 et 84. Cabine et contrepoids sont deux modèles à part, à animer en sens inverse.", unique=True)
def ascenseur(m):
    H = 92
    m.bloc("Wall", (0, 0, .6), (24, 20, 1.2), ch=.2)
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.bloc("Wood", (sx * 8.4, sy * 6.8, H / 2 + 1), (1.7, 1.7, H), ch=.22)
            m.bloc("Trim", (sx * 8.4, sy * 6.8, 2), (2.8, 2.8, 2), ch=.25)
    zs = [1.6, 15, 30, 45, 60, 75, 90]
    for z0, z1 in zip(zs, zs[1:]):
        for a, b in (((-8.4, 6.8), (8.4, 6.8)), ((-8.4, -6.8), (-8.4, 6.8)), ((8.4, 6.8), (8.4, -6.8))):
            m.poutre("Wood", (*a, z1), (*b, z1), 1.0, 1.2, ch=.12)
            m.poutre("Wood", (*a, z0), (*b, z1), .7, .8)
            m.poutre("Wood", (*b, z0), (*a, z1), .7, .8)
            if not m.lod:
                for q in (a, b):
                    n = V((q[0], q[1], 0)).normalized()
                    m.rivet("Trim", V((*q, z1)) + n * 1.2, n, .4, 5)
        if z1 not in (45, 90):
            m.poutre("Wood", (-8.4, -6.8, z1), (8.4, -6.8, z1), 1.0, 1.2, ch=.12)
    for s in (-1, 1):    # guides de cabine et de contrepoids
        m.bloc("Trim", (s * 6.2, 0, H / 2 + 1), (.5, .7, H - 2))
        m.bloc("Trim", (s * 2.2, 6.0, H / 2 + 1), (.4, .5, H - 2))
    # paliers
    for z in (45.4, 83.4):
        m.planches("Wood", (-8.6, -17.4, z), (1, 0, 0), (0, 1, 0), 17.2, 10.4, 10, .6, bout=.4)
        for x in (-7, 7):
            m.poutre("Wood", (x, -7, z - 9), (x, -16.4, z - .2), 1, 1.2, ch=.12)
        garde_corps(m, (-8.4, -17, z + .6), (-8.4, -7.6, z + .6))
        garde_corps(m, (8.4, -17, z + .6), (8.4, -7.6, z + .6))
        lampe_mineur(m, -8.4, -8.4, z + 11, 1.3, bras=1.6)
        lampe_mineur(m, 8.4, -8.4, z + 11, 1.3, bras=1.6)
        m.col((0, -12.2, z + .3), (17.2, 10.4, .6))
        m.point("palier", 0, -14, z + .6, 180)
    m.point("palier", 0, -12, 1.2, 180)
    # tête : plate-forme, molette, toit de tôle
    m.bloc("Wood", (0, 0, H + 1), (20, 16.4, 1.2), ch=.2)
    for s in (-1, 1):
        m.bloc("Wood", (s * 1.6, 2.6, H + 6), (1, 1.6, 9), ch=.12)
        m.poutre("Wood", (s * 1.6, -4, H + 1.6), (s * 1.6, 2, H + 9.6), .8, 1)
    with m.at(0, 2.6, H + 9.4, 90):
        roue(m, 0, 0, 0, 5.8, ep=.6)
    for y in (-3.2, 8.4):
        m.cyl("Trim", (0, y, H + 9.4), (0, y if y > 0 else 0, 14 if y < 0 else 60), .16, 5)
    for s in (-1, 1):
        toles(m, lambda u, v: ((2 * u - 1) * 12, 2 + s * (11 - 11 * v), H + 13.4 + 6.4 * v), 6, 3)
    for x in (-9, 9):
        for y in (-6.4, 7):
            m.bloc("Wood", (x, y, H + 7.6), (.9, .9, 12.4), ch=.1)
    carillon(m, (-8, -7.6, H + 13), (8, -7.6, H + 13), 11, 2, 5, .2)
    # treuil au pied
    m.bloc("Wood", (16, 3, 1.4), (7, 6, 2.8), ch=.2)
    m.cyl("Trim", (13.2, 3, 4), (18.8, 3, 4), 1.6, 12)
    roue(m, 20, 3, 4, 3, 90, ep=.3, n=6)
    m.point("pnj", 16, -2, 0, 180, role="liftier")
    m.col((16, 3, 2.4), (8, 6, 4.8))
    for sx in (-1, 1):
        m.col((sx * 8.4, 0, 47), (1.8, 15.4, 92))
    m.col((0, 6.9, 47), (17, 1.8, 92))
    m.col((0, 0, .6), (24, 20, 1.2))
    m.info["animation"] = {"cruxmont_ascenseur_cabine": {"pos_bas": [0, -.6, 1.2], "pos_haut": [0, -.6, 84]}, "cruxmont_ascenseur_contrepoids": {"pos_haut": [0, 5.2, 78], "pos_bas": [0, 5.2, 2]},
                           "note": "TweenService côté client, plate-forme de collision côté serveur ; 12 à 16 s de bas en haut"}


@modele("cruxmont_ascenseur_cabine", C, 3, "machine", "Cabine grillagée de l'ascenseur, porte de 8,6 studs ouverte vers -Y ; dessus de plancher à z = 0,6.")
def cabine(m):
    m.planches("Wood", (-5.6, -5, 0), (1, 0, 0), (0, 1, 0), 11.2, 9, 8, .6, bout=0.05)
    for sx in (-1, 1):
        for y in (-4.7, 3.7):
            m.bloc("Trim", (sx * 5.3, y, 6), (.6, .6, 11.4), ch=.08)
        for i in range(8 if not m.lod else 2):   # grillage croisé
            y0 = -4.4 + i * 1.05
            m.poutre("Trim", (sx * 5.3, y0, .8), (sx * 5.3, min(3.6, y0 + 4), .8 + 8 * (min(3.6, y0 + 4) - y0) / 4), .14)
            m.poutre("Trim", (sx * 5.3, 3.6 - i * 1.05, .8), (sx * 5.3, max(-4.4, 3.6 - i * 1.05 - 4), .8 + 8 * (3.6 - i * 1.05 - max(-4.4, 3.6 - i * 1.05 - 4)) / 4), .14)
        for z in (.9, 4, 9):
            m.poutre("Trim", (sx * 5.3, -4.7, z), (sx * 5.3, 3.7, z), .32)
        m.bloc("Trim", (sx * 5.95, -.5, 6), (.7, 1.6, 3), ch=.12)
    m.planches("Wood", (5.4, 3.8, .6), (-1, 0, 0), (0, 0, 1), 10.8, 10.8, 9, .3, bout=.1)
    toles(m, lambda u, v: ((2 * u - 1) * 6.2, -5.4 + 9.8 * v, 11.4 + 1.8 * math.sin(math.pi * v)), 5, 3, sous="Wood", ep_sous=.3)
    m.tour("Trim", [(.7, 12.8), (.9, 13.4), (.3, 14.6), (.3, 15.6)], 8, (0, -.4, 0))
    m.cyl("Trim", (5, -3, .6), (5, -3, 4.2), .14, 6)
    m.tour("Trim", [(.4, 0), (.4, .3), (.05, .5)], 8, (5, -3, 4.2))
    lampe_mineur(m, 0, 0, 11.2, 1.1)
    m.point("levier", 4.2, -2.4, .6, 90)
    m.col((0, -.5, .3), (11.2, 9, .6))
    for sx in (-1, 1):
        m.col((sx * 5.3, -.5, 6), (.6, 9, 11))
    m.col((0, 3.8, 6), (10.8, .6, 11))
    m.ouverture(0, -4.7, .6, 10, 10, nom="cabine")


@modele("cruxmont_ascenseur_contrepoids", C, 3, "machine", "Contrepoids : cage de fer remplie de blocs de minerai et de vieux lingots.")
def contrepoids(m):
    for sx in (-1, 1):
        for y in (-.8, .8):
            m.bloc("Trim", (sx * 1.7, y, 4.6), (.4, .4, 9.2), ch=.06)
        m.bloc("Trim", (sx * 2.0, 0, 4.6), (.5, .8, 2), ch=.08)
    for z in (.3, 4.6, 9):
        m.bloc("Trim", (0, 0, z), (3.9, 2.1, .5), ch=.08)
    for i in range(6 if not m.lod else 2):
        z = .6 + i * 1.32
        if m.lod:
            m.bloc("Stone", (0, 0, 2.4 + i * 4), (2.8, 1.5, 3.6))
        else:
            m.bloc("Stone" if i % 3 else "Trim", (m.j(.1), m.j(.06), z + .66), (2.9, 1.5, 1.2), (0, 0, m.j(3)), ch=.14)
    m.tube("Trim", [(.7 * math.cos(t), 0, 9.8 + .7 * math.sin(t)) for t in [TAU * i / 10 for i in range(11)]], .2, 6)


@modele("rail_droit", C, 3, "module de voie", "Voie de mine droite, 24 studs selon Y, écartement 4, dessus du rail à 0,9.")
def rail_droit(m):
    voie(m, 24)
    m.col((0, 0, .3), (6.2, 24, .6))
    m.info["raccord"] = "extrémités à y = ±12"


@modele("rail_courbe", C, 3, "module de voie", "Voie courbe à 45 degrés, rayon 28 : entre à l'origine vers +Y.")
def rail_courbe(m):
    R, n = 28, 8 if not m.lod else 4
    P = lambda a, d, z: (R - (R - d) * math.cos(a), (R - d) * math.sin(a), z)  # noqa: E731
    for i in range(n):
        a = math.pi / 4 * (i + .5) / n
        m.bloc("Wood", P(a, 0, .25), (6.2 + m.j(.3), 1.0, .5), (0, 0, -math.degrees(a) + m.j(2)), ch=.08)
    N = 10 if not m.lod else 4
    for d in (-2, 2):
        for w, z0, z1 in ((.31, .49, .63), (.1, .6, .84), (.2, .81, .95)):
            for i in range(N):
                a, b = math.pi / 4 * i / N, math.pi / 4 * (i + 1) / N
                m.hexa("Trim", [P(a, d - w, z0), P(a, d + w, z0), P(b, d + w, z0), P(b, d - w, z0)], [P(a, d - w, z1), P(a, d + w, z1), P(b, d + w, z1), P(b, d - w, z1)])
    m.info["raccord"] = "sortie en (%.2f, %.2f), direction tournée de 45 degrés vers +X" % P(math.pi / 4, 0, 0)[:2]


@modele("rail_butoir", C, 3, "module de voie", "Fin de voie : heurtoir de grosses poutres, tôle tordue par les chocs et lanterne.")
def rail_butoir(m):
    with m.at(0, -4):
        voie(m, 8)
    for s in (-1, 1):
        m.poutre("Wood", (s * 2, 5, 0), (s * 2, 0, 3.8), 1.2, 1.3, ch=.14)
        m.bloc("Wood", (s * 2, 0, 2.2), (1.3, 1.3, 4.4), ch=.16)
        m.tour("Trim", [(.8, 0), (.7, .5), (1, .7), (.9, 1)], 10, (s * 1.6, -1.2, 2.6), Matrix.Rotation(rad(90), 4, "X"))
    m.bloc("Wood", (0, -.7, 2.7), (6.6, 1.1, 1.7), (0, 1.5, 0), ch=.2)
    m.bloc("Trim", (0, -1.35, 2.7), (5.6, .2, 1.2), (3, 0, 0), ch=.05)
    m.poutre("Wood", (3, 1, 0), (3, 1, 7.6), .5)
    lampe_mineur(m, 3, 1, 7.6, 1, bras=1)
    m.col((0, 1.6, 2), (6.6, 6, 4))


@modele("wagonnet_vide", C, 3, "machine", "Wagonnet de mine riveté, vide ; roule sur une voie de 4 (poser à z = 0,9 sur les rails).")
def wagonnet_vide(m):
    wagonnet_geo(m)
    m.col((0, 0, 2.6), (4.8, 7.4, 5))


@modele("wagonnet_plein", C, 3, "machine", "Wagonnet chargé de minerai, quelques géodes luisent.")
def wagonnet_plein(m):
    wagonnet_geo(m, True)
    m.col((0, 0, 3), (4.8, 7.4, 6))


@modele("wagonnet_renverse", C, 3, "machine", "Wagonnet renversé, minerai répandu.")
def wagonnet_renverse(m):
    with m.at(0, 0, 2.95, mat=Matrix.Rotation(rad(104), 4, "Y") @ Matrix.Translation((0, 0, -3))):
        wagonnet_geo(m)
    for i in range(18 if not m.lod else 6):
        t = m.r.uniform(.4, 1.1)
        m.roc("Stone" if i % 4 else "Trim", (2.8 + abs(m.r.gauss(0, 2)), m.r.gauss(0, 2.2), t * .4), (t, t, t * .75), 8)
    m.col((0, 0, 2.2), (5, 7.4, 4.4))


def _passerelle(m, L, larg=7.0, z=0.0, pas=1.3):
    """Tablier selon X, dessus à z."""
    n = max(3, round(L / pas))
    if m.lod:
        n = max(2, n // 3)
    for i in range(n):
        m.bloc("Wood", (-L / 2 + L * (i + .5) / n, m.j(.15), z - .2 + m.j(.03)), (L / n - .1, larg + m.j(.5), .4), (0, 0, m.j(1.2)), ch=.06)
    for s in (-1, 1):
        m.poutre("Wood", (-L / 2, s * larg * .36, z - .9), (L / 2, s * larg * .36, z - .9), .7, 1.0, ch=.1)
    m.col((0, 0, z - .3), (L, larg, .6))


@modele("passerelle_droite", C, 3, "module de passerelle", "Passerelle accrochée à la paroi : 24 studs selon X, 7 de large, contrefiches vers la roche (+Y). Origine sous les contrefiches, tablier à z = 10.")
def passerelle_droite(m):
    _passerelle(m, 24, 7, 10)
    garde_corps(m, (-12, -3.4, 10), (12, -3.4, 10))
    for x in (-8, 0, 8):
        m.poutre("Wood", (x, 3.8, .4), (x, -2.8, 8.8), .9, 1, ch=.1)
        m.poutre("Wood", (x, 4.2, 8.6), (x, -3.4, 8.6), .7, .8, ch=.08)
        m.bloc("Trim", (x, 3.9, .8), (1.6, .8, 1.6), ch=.12)
    m.poutre("Wood", (0, -3.4, 13), (0, -3.4, 18.6), .5)
    lampe_mineur(m, 0, -3.4, 18.4, 1.1, bras=1)
    m.info["raccord"] = "extrémités à x = ±12, tablier z = 10, largeur 7 ; paroi au plan y = +4"


@modele("passerelle_escalier", C, 3, "module de passerelle", "Volée d'escalier de passerelle : monte de 14 studs sur 18, paliers à z = 10 et z = 24.")
def passerelle_escalier(m):
    escalier(m, -9, 0, 10, 6, 18, 14, -90, n=13, garde=False)
    for s in (-1, 1):
        garde_corps(m, (-9, s * 2.9, 10.4), (9, s * 2.9, 24.4))
    for t in (.12, .5, .88):
        x, z = -9 + 18 * t, 10 + 14 * t
        m.poutre("Wood", (x, 3.8, z - 11), (x, -2.4, z - 1.2), .9, 1, ch=.1)
        m.bloc("Trim", (x, 3.9, z - 10.98), (1.6, .8, 1.4), ch=.12)
    m.info["raccord"] = "bas à x = -9 (z = 10), haut à x = +9 (z = 24) ; paroi au plan y = +4"


@modele("passerelle_palier", C, 3, "module de passerelle", "Palier d'angle sur un pilier d'étais : 12 x 12, tablier à z = 10, relie des passerelles à angle droit.")
def passerelle_palier(m):
    for i in range(9 if not m.lod else 3):
        n = 9 if not m.lod else 3
        m.bloc("Wood", (-6 + 12 * (i + .5) / n, 0, 9.8), (12 / n - .1, 12 + m.j(.4), .4), ch=.06)
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.poutre("Wood", (sx * 5.8, sy * 5.8, 0), (sx * 4.6, sy * 4.6, 9.4), 1.1, ch=.14)
            m.bloc("Trim", (sx * 5.8, sy * 5.8, .5), (1.8, 1.8, 1), ch=.14)
        m.poutre("Wood", (sx * 5.7, -5.7, 1), (sx * 4.7, 4.7, 8.6), .6)
        m.poutre("Wood", (-5.7, sx * 5.7, 1), (4.7, sx * 4.7, 8.6), .6)
        m.poutre("Wood", (sx * 5, -6, 9.2), (sx * 5, 6, 9.2), .8, 1, ch=.1)
    garde_corps(m, (-5.8, -5.8, 10), (5.8, -5.8, 10))
    garde_corps(m, (5.8, -5.8, 10), (5.8, 5.8, 10))
    m.poutre("Wood", (5.6, -5.6, 13), (5.6, -5.6, 19), .5)
    lampe_mineur(m, 5.6, -5.6, 18.8, 1.2, 45, bras=1.2)
    carillon(m, (-5.4, -5.9, 9), (5.4, -5.9, 9), 9, 1.5, 4)
    m.col((0, 0, 9.7), (12, 12, .6))
    m.info["raccord"] = "ouvert vers -X et +Y ; tablier z = 10"


@modele("passerelle_pont", C, 3, "module de passerelle", "Pont suspendu de 48 studs selon X, creux de 3 studs, chaînes et poteaux ; tablier aux deux bouts à z = 10.")
def passerelle_pont(m):
    f = lambda x: 10 - 3 * (1 - (x / 24) ** 2)  # noqa: E731
    n = 36 if not m.lod else 12
    for i in range(n):
        x = -24 + 48 * (i + .5) / n
        if i in (11, 23) and not m.lod:
            continue
        m.bloc("Wood", (x, m.j(.2), f(x) - .15), (48 / n - .16, 6 + m.j(.5), .3), (m.j(2), math.degrees(-math.atan(6 * x / 576)), m.j(2)), ch=.05)
    N = 16 if not m.lod else 6
    for s in (-1, 1):
        m.tube("Trim", [(-24 + 48 * i / N, s * 2.6, f(-24 + 48 * i / N) - .42) for i in range(N + 1)], .16, 5)
        P = [V((-24 + 48 * i / N, s * 3.1, 14.8 - 4.2 * (1 - (2 * i / N - 1) ** 2))) for i in range(N + 1)]
        m.tube("Trim", P, .15, 5)
        for p in P[1:-1]:
            m.cyl("Trim", p, (p.x, s * 2.7, f(p.x) - .3), .07, 3)
        for e in (-1, 1):
            m.poutre("Wood", (e * 24, s * 3.4, 3), (e * 24.4, s * 3.4, 16.4), 1.1, ch=.14)
            m.poutre("Wood", (e * 29, s * 3.4, 0), (e * 24.4, s * 3.4, 14.8), .8, ch=.1)
            m.tour("Trim", [(.8, 0), (.9, .3), (.3, .9)], 8, (e * 24.4, s * 3.4, 16.4))
    for e in (-1, 1):
        m.bloc("Wood", (e * 24.2, 0, 9.4), (1.4, 8.4, 1.1), ch=.12)
        m.poutre("Wood", (e * 24, -3.4, 0), (e * 24, -3.4, 9), 1.1, ch=.1)
        m.poutre("Wood", (e * 24, 3.4, 0), (e * 24, 3.4, 9), 1.1, ch=.1)
        lampe_mineur(m, e * 24.4, -3.4, 15.4, 1.1, bras=1.3)
    for a, b in ((-24, -12), (-12, 0)):
        m.rampe((b, 0, f(b)), (a, 0, f(a)), 6, .5)
        m.rampe((-b, 0, f(b)), (-a, 0, f(a)), 6, .5)
    m.info["raccord"] = "extrémités à x = ±24, tablier z = 10"
