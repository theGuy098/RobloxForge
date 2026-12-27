"""Lot 4 (demande n° 4 de Studio) : l'écurie du passeur (faîte en selle, porte en fer à cheval, treuil à foin) et le poste de garde
(tourelle de pierre coiffée d'un guet de bois, chaume en vague accroché à la tour). Intérieurs dans `_lot4_interieurs`."""
from val_daube_maisons_c_socle import CHAUME, TAU, Matrix, Vector, cote, lerp, math, modele, plis
from val_daube_maisons_c_lot3 import corolle


# ------------------------------------------------------------------------------------------------- outils du lot
def couvert(m, plan, hf, nx=24, ny=26, ep=1.7, retrait=.86, meches=1.3, cle="Roof", bruit=.16):
    """Toit de chaume fermé de toutes parts : dessus, bord épais arrondi, et un vrai dessous qui suit la pente (visible de la pièce).
    plan(u, v) -> (x, y) pour u, v dans [-1, 1]."""
    from mathutils import noise
    g = Vector((m.u(0, 50), m.u(0, 50), 0))
    res = lambda i, n: math.copysign(abs(2 * i / n - 1) ** .85, 2 * i / n - 1)
    P, F = [], []
    for k in (0, 1):
        for j in range(ny + 1):
            for i in range(nx + 1):
                u, v = res(i, nx), res(j, ny)
                if k:
                    x, y = plan(u * retrait, v * retrait)
                    P.append((x, y, hf(x, y) - ep * .95))
                else:
                    x, y = plan(u, v)
                    n = noise.noise(Vector((x * .22, y * .22, 0)) + g) * bruit * 2 + noise.noise(Vector((x * .9, y * .9, 5)) + g) * bruit * .7
                    P.append((x, y, hf(x, y) + n))
    w, M = nx + 1, (nx + 1) * (ny + 1)
    for j in range(ny):
        for i in range(nx):
            q = (j * w + i, j * w + i + 1, j * w + w + i + 1, j * w + w + i)
            F += [q, tuple(M + a for a in q[::-1])]
    T = [i for i in range(nx)] + [j * w + nx for j in range(ny)] + [ny * w + i for i in range(nx, 0, -1)] + [j * w for j in range(ny, 0, -1)]
    N, prec, brut = len(T), T, [P[k] for k in T]
    for dn, dz in ((.28, -.42 * ep), (-.35, -ep)):
        an = []
        for k in range(N):
            x, y, z = brut[k]
            a, b = brut[k - 1], brut[(k + 1) % N]
            ex, ey = b[1] - a[1], a[0] - b[0]
            l, q = math.hypot(ex, ey) or 1, m.u(-.12, .12)
            an.append(len(P))
            P.append((x + ex / l * (dn + q), y + ey / l * (dn + q), z + dz + q))
        F += [(an[k], an[(k + 1) % N], prec[(k + 1) % N], prec[k]) for k in range(N)]
        prec = an
    F += [(M + T[k], M + T[(k + 1) % N], prec[(k + 1) % N], prec[k]) for k in range(N)]
    m.ajoute(cle, P, F)
    for _ in range(int(N * meches)):                                             # brins qui dépassent du bord
        k = m.rng.randrange(N)
        a, b = brut[k - 1], brut[(k + 1) % N]
        d = Vector((b[0] - a[0], b[1] - a[1], 0)).normalized()
        o = Vector((d.y, -d.x, 0))
        p = Vector(brut[k]) + d * m.u(-.6, .6) + o * m.u(-.05, .15) + Vector((0, 0, -ep * m.u(.45, .85)))
        m.ajoute(cle, [tuple(p - d * .4), tuple(p + o * .2), tuple(p + d * .4), tuple(p + d * m.u(-.3, .3) + Vector((0, 0, -m.u(.3, .6))) + o * m.u(-.1, .1))], ((0, 3, 1), (1, 3, 2), (2, 3, 0), (0, 1, 2)))


def faitage(m, hf, x0, x1, w=2.4, ep=.45, pas=2.1, cle="RoofB"):
    """Selle de chaume festonnée au faîte (axe X), cousue de deux lisses et d'épingles croisées."""
    n, k, P, F = max(2, round((x1 - x0) / pas)) * 2, 6, [], []
    for i in range(n + 1):
        x = lerp(x0, x1, i / n)
        for j in range(k + 1):
            t = 2 * j / k - 1
            y = w * (1 if i % 2 else .7) * t
            P.append((x, y, hf(x, y) + (.04 if j in (0, k) else ep * (1.5 - .5 * abs(t)))))
        P.append((x, 0, hf(x, 0) - .4))
    q = k + 2
    for i in range(n):
        F += [(i * q + j, (i + 1) * q + j, (i + 1) * q + j + 1, i * q + j + 1) for j in range(k)] + [(i * q, i * q + k + 1, (i + 1) * q + k + 1, (i + 1) * q), (i * q + k + 1, i * q + k, (i + 1) * q + k, (i + 1) * q + k + 1)]
    F += [tuple(range(q)), tuple(n * q + j for j in range(q))[::-1]]
    m.ajoute(cle, P, F)
    N = n // 2
    h = lambda x, y: hf(x, y) + ep * 1.42
    for s in (-1, 1):
        for f in (.3, .68):
            m.tube("Wood", [(lerp(x0, x1, i / 9), s * w * f, h(lerp(x0, x1, i / 9), s * w * f)) for i in range(10)], .09, 3)
        for i in range(N):
            a, b = lerp(x0, x1, i / N), lerp(x0, x1, (i + 1) / N)
            f, g = (.3, .68) if i % 2 else (.68, .3)
            m.poutre("Wood", (a, s * w * f, h(a, s * w * f)), (b, s * w * g, h(b, s * w * g)), .13, n=1)


def remplir(m, cle, xs, zb, zh, y0=0, y1=1.2, dedans=None):
    """Mur découpé en lames verticales entre deux lignes zb(x) et zh(x) (repère du mur)."""
    P = [(x, zb(x)) for x in xs] + [(x, zh(x)) for x in xs[::-1]]
    m.prisme(cle, P, y0, y1, dedans)


def plat(m, cle, pts, c, e=1.0, ep=.22, sx=1):
    """Silhouette découpée dans une planche ou une tôle (plan XZ)."""
    P = [(c[0] + sx * x * e, c[2] + z * e) for x, z in pts]
    m.prisme(cle, P, c[1] - ep / 2, c[1] + ep / 2)


TETE = [(0, 0), (.95, 0), (1.05, .5), (1.2, .95), (1.65, .85), (2.1, .55), (2.4, .7), (2.45, 1.0), (2.2, 1.32), (1.62, 1.78), (1.3, 2.05), (1.2, 2.55), (.98, 2.15), (.72, 2.2), (.35, 1.7), (.05, .9)]
TROT = [(-2.05, 1.5), (-1.6, 1.88), (-1.1, 1.98), (-.5, 1.84), (.2, 1.9), (.7, 2.25), (1.0, 2.8), (1.12, 3.2), (1.32, 2.95), (1.85, 2.55), (2.02, 2.2), (1.8, 2.05), (1.42, 2.28), (1.22, 1.9), (1.14, 1.4),
        (1.75, 1.2), (1.85, .55), (1.6, .5), (1.48, .92), (.9, .98), (.78, .5), (1.0, -.1), (.68, -.12), (.48, .45), (.42, 1.02), (-.45, 1.06), (-.9, .8), (-.68, .3), (-.95, -.12), (-1.25, -.08), (-1.02, .35), (-1.35, .72),
        (-1.75, .3), (-2.2, .02), (-2.36, .28), (-1.92, .62), (-1.62, 1.2), (-1.75, 1.42), (-2.3, 1.0), (-2.6, .7), (-2.45, 1.15)]


def fer(m, cle, c, r, ep=.12, axe="Y", l=None, n=12):
    """Fer à cheval : bande ouverte vers le bas, à section carrée."""
    l = l or r * .32
    A = [math.radians(lerp(-52, 232, i / n)) for i in range(n + 1)]
    P = []
    for a in A:
        k = 1 + .12 * max(0, math.sin(a))
        for q, o in ((r, -ep / 2), (r + l, -ep / 2), (r + l, ep / 2), (r, ep / 2)):
            x, z = q * math.cos(a) * .92, q * math.sin(a) * k
            P.append((c[0] + x, c[1] + o, c[2] + z) if axe == "Y" else (c[0] + o, c[1] + x, c[2] + z))
    F = [(4 * i + j, 4 * i + (j + 1) % 4, 4 * i + 4 + (j + 1) % 4, 4 * i + 4 + j) for i in range(n) for j in range(4)] + [(0, 1, 2, 3), tuple(4 * n + j for j in (3, 2, 1, 0))]
    m.ajoute(cle, P, F)


def tete_cheval(m, cle="StoneB", criniere=None, e=1.0):
    """Tête de cheval sculptée, encolure en (0, 0, 0), museau vers -Y."""
    S = [(0, 0, .95, 1.35), (-.35, 1.0, .85, 1.25), (-.95, 1.9, .72, 1.05), (-1.6, 2.35, .74, .95), (-2.3, 1.95, .58, .72), (-2.9, 1.5, .5, .56), (-3.25, 1.2, .42, .4)]
    D_ = [(0, .25, 1), (0, .35, 1), (0, .8, .7), (0, 1, .1), (0, .95, -.35), (0, .85, -.5), (0, .8, -.6)]   # axe de la hauteur de section
    P, n = [], 8
    for (y, z, w, h), d in zip(S, D_):
        h_ = Vector((0, d[1], d[2])).normalized()
        k = Vector((0, -h_.z, h_.y)) if False else Vector((0, h_.z, -h_.y))
        for i in range(n):
            a = TAU * (i + .5) / n
            p = Vector((0, y, z)) + Vector((1, 0, 0)) * w * .62 * math.cos(a) + k * h * .62 * math.sin(a)
            P.append(tuple(p * e))
    F = [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(len(S) - 1) for i in range(n)] + [tuple(range(n))[::-1], tuple(range((len(S) - 1) * n, len(S) * n))]
    m.ajoute(cle, P, F)
    for s in (-1, 1):
        m.poutre(cle, (s * .34 * e, -1.2 * e, 2.75 * e), (s * .48 * e, -1.05 * e, 3.6 * e), .34 * e, .22 * e, fin=.2)
        m.pierre("Charbon", (s * .47 * e, -1.75 * e, 2.5 * e), (.12 * e, .26 * e, .2 * e))
        m.pierre("Charbon", (s * .2 * e, -3.36 * e, 1.42 * e), (.12 * e, .14 * e, .12 * e))
    for i in range(7):                                                           # crinière
        t = i / 6
        y, z = lerp(.95, -.85, t), lerp(.35, 3.0, t ** .8)
        m.poutre(criniere or cle, (0, y - .35, z), (m.u(-.2, .2), y + .35, z - .25), .3 * e, .62 * e, fin=.5)


# ================================================================================================= 9. l'écurie du passeur
EX0, EX1, EY0, EY1, EH = -12.5, 12.5, -7.0, 14.0, 9.7
EA, EB, EZ = 16.4, 8.2, 14.0                               # demi-largeur du toit, bas du toit, plancher du fenil
ARC, ARZ = 5.6, 7.2                                       # rayon et centre du fer à cheval


def hf_ecurie(x, y):
    """Faîte en selle : pommeau devant, creux au milieu, troussequin derrière ; pans qui s'évasent."""
    zr = 27.2 + 4.9 * ((y - 4.6) / 14.6) ** 2
    t = min(1, abs(x) / EA)
    return EB + (zr - EB) * (1 - t) ** 1.35


def plan_ecurie(u, v):
    k = 1 - abs(u)
    a, b = -9.0 - 3.6 * k ** 1.3, 16.2 + 1.2 * k ** 1.3
    c = 1 - .07 * max(0, abs(v) - .75) / .25 * abs(u) ** 6
    return u * EA * c, lerp(a, b, (v + 1) / 2)


def _ecurie_def(m):
    m.deforme = plis(60, 0, 18, .2, 91, [(0, EY0), (0, EY0 + 3), (0, EY0 - 4)])


def _arche(m, c):
    """Mur percé d'un fer à cheval, puis l'anneau de pierre ferré et ses clous."""
    za, xa, xb = 14.2, c - 7.6, c + 7.6
    zf = ARZ - ARC * math.sin(math.pi / 4)
    pied = ARC * math.cos(math.pi / 4)
    for s, x in ((-1, xa), (1, xb)):
        A = [-math.pi / 4 + i * (math.pi * .75) / 11 for i in range(12)]
        C = [(c + s * pied, .5)] + [(c + s * ARC * math.cos(a), ARZ + ARC * math.sin(a)) for a in A]
        for p, q in zip(C, C[1:]):
            m.prisme("Stone", [(x, p[1]), (p[0], p[1]), (q[0], q[1]), (x, q[1])], 0, 1.2, "WallB")
        m.boite(min(x, c + s * 4.6), max(x, c + s * 4.6), 0, 1.2, .5, za)
        m.boite(min(c + s * 3.9, c + s * 4.7), max(c + s * 3.9, c + s * 4.7), 0, 1.2, .5, 3.4)
        m.boite(min(c + s * 3.0, c + s * 5), max(c + s * 3.0, c + s * 5), 0, 1.2, 11.6, za)
        for k in range(3):                                                       # piédroits
            m.biseau("StoneB", (c + s * (pied + .95 + .08 * (k % 2)), .35, .5 + zf * (k + .5) / 3 - .25), (2.0 + .3 * (k % 2), 1.9, zf / 3 - .06), .09)
        m.biseau("StoneB", (c + s * (pied + .75), .3, zf + .28), (2.7, 2.2, .62), .12)
    m.bx("Stone", xa, 0, ARZ + ARC, xb - xa, 1.2, za - ARZ - ARC), m.boite(c - 5, c + 5, 0, 1.2, 12.9, za)
    n = 15
    for i in range(n):
        a, b = (math.radians(lerp(-40, 220, (i + q) / n)) for q in (.025, .975))
        cle, d = i == n // 2, m.u(-.06, .05)
        r0, r1 = ARC - .12, ARC + (1.95 if cle else m.u(1.32, 1.5))
        q = [(c + r * math.cos(t), ARZ + r * math.sin(t)) for r, t in ((r0, a), (r1, a), (r1, b), (r0, b))]
        m.ajoute("StoneB", [(x, y, z) for y in (-.55 + d - .15 * cle, 1.32) for x, z in q], [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)])
        if not cle and i not in (0, n - 1):
            t = (a + b) / 2
            m.cyl("Trim", (c + (ARC + .62) * math.cos(t), -.5, ARZ + (ARC + .62) * math.sin(t)), (c + (ARC + .62) * math.cos(t), -.84, ARZ + (ARC + .62) * math.sin(t)), .22, .17, 5)
    A = [math.radians(lerp(-38, 218, i / 26)) for i in range(27)]                # rainure de fer entre les clous
    P = [(c + r * math.cos(t), y, ARZ + r * math.sin(t)) for t in A for r, y in ((ARC + .42, -.45), (ARC + .42, -.68), (ARC + .82, -.68), (ARC + .82, -.45))]
    m.ajoute("Trim", P, [(4 * i + j, 4 * i + (j + 1) % 4, 4 * i + 4 + (j + 1) % 4, 4 * i + 4 + j) for i in range(26) for j in range(4)] + [(0, 1, 2, 3), (107, 106, 105, 104)])


def chariot(m, x, y, rz):
    """Chariot bâché du passeur ; brancards vers +x."""
    with m.a(x, y, 0, rz):
        for i in range(5):
            m.bc("WoodB", 0, -1.68 + i * .84, 3.3, 8.4, .8, .24, g=.02)
        for s in (-1, 1):
            m.poutre("Wood", (-4.3, s * 2.1, 3.1), (4.3, s * 2.1, 3.1), .36, .5), m.poutre("Accent", (-4.2, s * 2.35, 4.5), (4.2, s * 2.35, 4.6), .2, 1.7, haut=(0, s * -.25, 1))
            m.poutre("Wood", (-4.3, s * 2.55, 5.45), (4.4, s * 2.55, 5.55), .3, .3)
            for q in (-4, -1.4, 1.4, 4):
                m.poutre("Wood", (q, s * 2.2, 3.2), (q, s * 2.62, 5.6), .26)
            m.poutre("Wood", (4.2, s * 1.2, 3.0), (9.2, s * 1.55, 1.6), .3, .34), m.anneau("Trim", (9.0, s * 1.55, 1.75), .22, .06, 8, 3, "X")
            m.roue((-2.6, s * 2.95, 2.45), 2.45, "Y", 9, .36, n=14), m.roue((2.7, s * 2.9, 2.0), 2.0, "Y", 8, .34, n=13)
        for q, r in ((-2.6, 2.45), (2.7, 2.0)):
            m.poutre("Wood", (q, -3.0, r), (q, 3.0, r), .42), m.bc("Wood", q, 0, (r + 3.0) / 2 + .1, .8, 3.4, 3.2 - r + .2)
        for s in (-1, 1):
            m.poutre("Wood", (-4.4, s * .8, 3.6), (-4.4, s * .8, 5.4), .22)
        m.bc("Accent", -4.35, 0, 4.4, .2, 4.4, 1.7), m.bc("WoodB", 3.6, 0, 4.9, 1.2, 4.2, .24), m.poutre("Wood", (9.0, -1.7, 1.65), (9.0, 1.7, 1.65), .24)
        nx, na, P = 8, 8, []                                                     # bâche tendue sur cinq arceaux
        for i in range(nx + 1):
            q = lerp(-4.5, 3.9, i / nx)
            for j in range(na + 1):
                a = math.pi * j / na
                k = 1 - .05 * (i % 2)
                P.append((q + (.35 if i == nx else 0) * math.sin(a), -2.72 * k * math.cos(a), 5.3 + 3.7 * k * max(0, math.sin(a)) ** .8))
        m.toile("Cloth", P, [(i * (na + 1) + j, (i + 1) * (na + 1) + j, (i + 1) * (na + 1) + j + 1, i * (na + 1) + j + 1) for i in range(nx) for j in range(na)], .1)
        for q in (-4.5, 3.9):
            m.tube("Wood", [(q, -2.6 * math.cos(math.pi * j / 8), 5.25 + 3.6 * math.sin(math.pi * j / 8) ** .8) for j in range(9)], .11, 4)
        for s in (-1, 1):                                                        # bande de couleur au bord de la bâche
            m.poutre("AccentB", (-4.5, s * 2.78, 5.62), (4.0, s * 2.78, 5.62), .1, .5)
        m.coffre(-2.6, .3, 3.42, 90, (3.0, 1.7, 1.6)), m.caisse(1.5, -.4, 3.42, (1.8, 1.7, 1.5), 8)
        m.boite(-4.6, 4.4, -3.2, 3.2, 0, 5.5), m.boite(-4.6, 4.2, -2.3, 2.3, 5.5, 8.6), m.boite(4.4, 9.3, -1.8, 1.8, 0, 3)


def abreuvoir(m, x, y, rz=0.0):
    """Bassin de pierre et sa stèle à tête de cheval qui crache l'eau."""
    with m.a(x, y, 0, rz):
        a, b, h = 4.4, 2.2, 2.3
        for c in "SENO":
            with cote(m, c, -a, a, -b, b) as L:
                n = max(2, round(L / 2.3))
                for i in range(n):
                    m.pierre("Stone", (L * (i + .5) / n, .42, (h - 1.6) / 2), (L / n * 1.01, .95, h + 1.6), g=.05)
                m.poutre("StoneB", (-.15, .42, h + .12), (L + .15, .42, h + .12), 1.1, .34, g=.03)
        m.bx("StoneB", -a + .6, -b + .6, -1, 2 * a - 1.2, 2 * b - 1.2, 1.5), m.eau(-a + .7, a - .7, -b + .7, b - .7, 1.85, 4), m.bx("Eau", -a + .7, -b + .7, 1.2, 2 * a - 1.4, 2 * b - 1.4, .55)
        m.boite(-a - .1, a + .1, -b - .1, b + .1, -1, h + .3)
        m.bx("Stone", -1.9, b - .1, -3, 3.8, 1.7, 7.6)
        for i in range(3):
            m.biseau("StoneB", (m.u(-.04, .04), b + .72, .9 + i * 1.5 - .2), (4.3 - .15 * i, 2.1, 1.44), .12)
        m.prisme("StoneB", [(-2.0, 4.45)] + [(-2.0 * math.cos(math.pi * i / 8), 4.45 + 2.5 * math.sin(math.pi * i / 8)) for i in range(1, 8)] + [(2.0, 4.45)], b, b + 1.5)
        m.boite(-2.1, 2.1, b - .3, b + 1.8, 0, 6.6)
        with m.a(0, b + .25, 2.7):
            tete_cheval(m, "StoneB", "Stone", .92)
        m.tube("Eau", [(0, b - 2.75, 3.92), (0, b - 3.05, 3.6), (0, b - 3.2, 2.8), (0, b - 3.24, 1.85)], .15, 6)
        m.anneau("Eau", (0, b - 3.24, 1.92), .5, .07, 12, 3), m.anneau("Eau", (0, b - 3.24, 1.9), .85, .05, 14, 3)
        fer(m, "Trim", (0, b - .06, 5.75), .42)
        m.seau(-a - .9, -.6), m.seau(a - .6, -b - 1.0, 0, .9)


@modele("ecurie_passeur", "Écurie du passeur : grand chaume au faîte en selle, porte en fer à cheval toujours ouverte (deux demi-battants), treuil à foin sous le pignon, chariot bâché, abreuvoir à tête de cheval. "
        "Quatre stalles, sellerie et fenil dans ecurie_passeur_interieur. À poser vers (-545, 7045), façade vers la rue.",
        dict(Roof=(196, 164, 104), RoofB=(150, 116, 70), Wall=(232, 208, 164), Accent=(196, 134, 48), AccentB=(52, 110, 116), Fleur=(240, 196, 88), Rose=((226, 124, 92), "Divers"), _mousse=.2), "passeur", True, 4, matieres=CHAUME, pieces=dict(Trim="Divers", Cuir="Divers"))
def ecurie(m):
    _ecurie_def(m)
    x0, x1, y0, y1, H = EX0, EX1, EY0, EY1, EH
    m.fleur = lambda p, r, cle="Fleur": corolle(m, p, (m.u(-.5, .5), m.u(-1, -.2), m.u(.3, 1)), r * 1.05, "simple", cle)
    m.socle(x0, x1, y0, y1, sauf=("S",))
    h = lambda x, y: hf_ecurie(x, y) - .85
    # ---------------------------------------------------------------- façade
    with cote(m, "S", x0, x1, y0, y1) as L:
        c = L / 2
        zh = lambda x: h(x - c, y0 + .6)
        for a in (0, c + 7.6):
            b = a + c - 7.6
            f = (a + 1.2, b - 1.0, 5.2, 8.2)
            for q in (0, 1, 2):
                m.pierre("Stone", (a + (b - a) * (q + .5) / 3, -.1, -1.4), ((b - a) / 3, .9, 3.2), g=.05)
            m.mur("Stone", a, b, 0, 4, 1.2, [], "WallB"), m.soubassement(a, b, 2.0), m.mur("Wall", a, b, 4, H, 1.2, [f], "WallB"), m.pans(a, b, 4, H, [f], "echarpe")
            m.fenetre(*f, 1.2, carreaux=(2, 2), fleurs=True)
            xs = [lerp(a, b, i / 3) for i in range(4)]
            remplir(m, "Wall", xs, lambda x: H - .02, zh, 0, 1.2, "WallB"), m.boite(a, b, 0, 1.2, H, zh((a + b) / 2) - .6)
        _arche(m, c)
        # pignon : torchis et pans de bois, porte du fenil
        fo = (c - 2.6, c + 2.6, EZ + .5, 21.4)
        for s in (-1, 1):
            xs = [c + s * q for q in (7.6, 5.9, 4.2, 2.6)]
            remplir(m, "Wall", xs, lambda x: 14.18, zh, .1, 1.2, "WallB")
        m.bx("Wall", fo[0], .1, 14.18, 5.2, 1.1, EZ + .5 - 14.18), remplir(m, "Wall", [c - 2.6, c - 1.3, c, c + 1.3, c + 2.6], lambda x: 21.4, zh, .1, 1.2, "WallB")
        for z0, z1, w in ((14.2, 17, 6.8), (17, 20, 5), (20, 24, 3.4), (24, 28, 1.6)):
            for s in (-1, 1):
                if z0 < 21:
                    m.boite(min(c + s * 2.6, c + s * w), max(c + s * 2.6, c + s * w), 0, 1.2, z0, z1)
                else:
                    m.boite(min(c, c + s * w), max(c, c + s * w), 0, 1.2, max(z0, 21.4), z1)
        m.poutre("Wood", (c - 8.2, -.2, 14.35), (c + 8.2, -.2, 14.35), .8, .9, g=.03)
        for s in (-1, 1):
            m.poutre("Wood", (c + s * 3.0, -.12, 14.6), (c + s * 3.0, -.12, 23.4), .55, .75, haut=(1, 0, 0), g=.02)
            m.poutre("Wood", (c + s * 3.2, -.1, 18.1), (c + s * 6.1, -.1, 18.1), .5, .6, g=.02), m.poutre("Wood", (c + s * 6.9, -.1, 14.7), (c + s * 3.3, -.1, 17.9), .45, .6, arc=.35 * s)
            P = [(c + s * q, -.35, zh(c + s * q) + .1) for q in (12.6, 9.5, 6.5, 3.4, 0)]   # rives cintrées
            for a, b in zip(P, P[1:]):
                m.poutre("Wood", a, b, .5, .8, haut=(0, 0, 1))
            with m.a(c + s * 2.72, -.25, fo[2], (-1 if s > 0 else 1) * 28 + (0 if s > 0 else 180)):   # volets du fenil, rabattus
                m.volet("Accent", 2.5, 6.6, s)
        m.poutre("Wood", (c - 3.4, -.15, 21.7), (c + 3.4, -.15, 21.7), .7, .7, g=.02), m.bc("Wood", c, -.35, EZ + .3, 6.2, 1.3, .4)
        # treuil : poutre, poulie, corde et botte de foin
        zt = 24.2
        m.poutre("Wood", (c, 1.4, zt), (c, -4.0, zt), .75, .9, g=.02), m.poutre("Wood", (c, -.1, zt - 2.6), (c, -2.6, zt - .4), .45), m.boite(c - .4, c + .4, -4, 0, zt - .45, zt + .45)
        for q in (-.22, .22):
            m.bc("Trim", c + q, -3.4, zt - .95, .08, .5, 1.3)
        m.roue((c, -3.4, zt - 1.25), .68, "X", 5, .26, False, n=12)
        m.tube("Paille", [(c, -4.02, zt - 1.2), (c, -4.05, 19), (c, -4.0, 15.3)], .08, 4), m.tube("Paille", [(c, -2.76, zt - 1.2), (c + .5, -1.6, 19), (c + 1.9, -.5, 15.4)], .07, 4)
        botte_foin(m, c, -4.0, 13.4, 14, 1.1), m.boite(c - 1.6, c + 1.6, -5, -3, 12.2, 14.6)
        # enseigne : cheval au trot dans un fer, sur potence
        ex, ez = 4.0, 12.6
        m.poutre("Trim", (ex, .1, ez), (ex, -4.8, ez), .18), m.tube("Trim", [(ex, 0, ez - 1.6), (ex, -2.0, ez - .9), (ex, -3.4, ez - .05)], .08, 4)
        with m.a(ex, -2.9, ez - 2.6, 90):
            m.cyl("Accent", (0, -.14, 0), (0, .14, 0), 1.9, n=18), m.anneau("Trim", (0, 0, 0), 1.9, .13, 18, 4, "Y")
            for s in (-1, 1):
                plat(m, "WoodB", TROT, (.1 * s, s * .18, -1.25), .78, .12, s)
        for q in (-1.4, 1.4):
            m.poutre("Trim", (ex, -2.9 + q, ez), (ex, -2.9 + q, ez - 1.35), .07)
        for s in (-1, 1):                                                        # lanternes de part et d'autre de la porte
            with m.a(c + s * 8.2, -.5, 9.2):
                m.potence(1.5, 1.25)
    # demi-battants ouverts : deux vantaux bas, à part
    for s in (-1, 1):
        fich = f"{m.nom}_porte_{'g' if s < 0 else 'd'}"
        m.vantaux.append(dict(fichier=fich, lw=3.75, h=5.0, cle="Accent", s=-s, style="croix"))
        m.portes.append(dict(nom="porte_" + ("g" if s < 0 else "d"), position=[0, y0, .5], devant=[0, y0 - 3.5, 0], largeur=7.9, hauteur=11.9, vantail=fich + ".glb", pivot=[s * 3.86, y0 + .55, .56],
                             rot_z=0.0, sens=-s, angle_ouvert=-s * 92, vantail_largeur=3.75, ouverte_par_defaut=True))
        m.cyl("Trim", (s * 3.95, y0 + .5, 1.0), (s * 3.95, y0 + .5, 1.5), .2, n=6), m.cyl("Trim", (s * 3.95, y0 + .5, 4.4), (s * 3.95, y0 + .5, 4.9), .2, n=6)
    # ---------------------------------------------------------------- côtés : une fenêtre par stalle, volet du bas fermé
    for co, st in (("E", ((3.9, 7.1), (10.0, 13.2), (16.0, 19.2))), ("O", ((1.8, 5.0), (8.0, 11.2), (15.0, 18.0)))):
        with cote(m, co, x0, x1, y0, y1) as L:
            fs = [(a, b, 4.9, 8.4) for a, b in st]
            m.mur("Stone", 0, L, 0, 4.2, 1.2, [], "WallB"), m.soubassement(0, L, 2.6), m.mur("Wall", 0, L, 4.2, H, 1.2, fs, "WallB")
            m.poutre("Wood", (0, -.12, 4.3), (L, -.12, 4.3), .6, .6, g=.02), m.poutre("Wood", (0, -.12, 9.0), (L, -.12, 9.0), .6, .7, g=.02)
            for q in [0.3, L - .3] + [q for a, b in st for q in (a - .3, b + .3)]:
                m.poutre("Wood", (q, -.12, 4.3), (q, -.12, 9.0), .5, .55, haut=(1, 0, 0), g=.02)
            for i, (a, b, z0, z1) in enumerate(fs):
                m.bc("Wood", (a + b) / 2, -.2, z0 - .1, b - a + .9, 1.2, .35)
                if co == "O" and i:
                    m.fenetre(a, b, z0, z1, 1.2, carreaux=(2, 2), volets=None)
                else:                                                            # ouverture à cheval : deux volets rabattus, mangeoire de fer
                    for s in (-1, 1):
                        an = m.u(12, 26) * s
                        with m.a(a - .06 if s < 0 else b + .06, -.2, z0 - .05, -an if s > 0 else 180 - an):
                            m.volet("Accent", (b - a) / 2, z1 - z0 + .1, s)
                fer(m, "Trim", ((a + b) / 2, -.45, z1 + .42), .24, .1, n=8)
    with cote(m, "N", x0, x1, y0, y1) as L:
        c = L / 2
        zh = lambda x: h(x - c, y1 - .6)
        m.mur("Stone", 0, L, 0, 5.4, 1.2, [], "WallB"), m.soubassement(0, L, 2.8), m.mur("Wall", 0, L, 5.4, H, 1.2, [], "WallB"), m.pans(0, L, 5.4, H, [], "echarpe")
        xs = [lerp(0, L, i / 12) for i in range(13)]
        remplir(m, "Wall", xs, lambda x: H - .02, zh, 0, 1.2, "WallB")
        for z0, z1, w in ((H, 13, 9.8), (13, 17, 6.6), (17, 21, 4.4), (21, 26, 2)):
            m.boite(c - w, c + w, 0, 1.2, z0, z1)
        m.poutre("Wood", (0, -.15, H), (L, -.15, H), .7, .8, g=.03), m.poutre("Wood", (c - 6.6, -.15, 16), (c + 6.6, -.15, 16), .6, .7, g=.02)
        for q in (-4.2, 0, 4.2):
            m.poutre("Wood", (c + q, -.12, H + .3), (c + q, -.12, zh(c + q) - .3), .5, .6, haut=(1, 0, 0), g=.02)
        m.fenetre(c - 1.9, c + 1.9, 17.2, 20.8, applique=True, volets="Accent")
        for s in (-1, 1):
            P = [(c + s * q, -.35, zh(c + s * q) + .1) for q in (12.6, 9.5, 6.5, 3.4, 0)]
            for a, b in zip(P, P[1:]):
                m.poutre("Wood", a, b, .5, .8)
    for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1)):
        m.chaine(x + (.45 if x < 0 else -.45), y + (.45 if y < 0 else -.45), 0, 4.2)
    # ---------------------------------------------------------------- toit
    couvert(m, plan_ecurie, hf_ecurie, 18, 22, 1.75, meches=1.1)
    for s in (-1, 1):
        for k in range(4):
            t0, t1 = k / 4, (k + 1) / 4
            m.col_pan(lambda u, v, s=s: (s * EA * (1 - lerp(t0, t1, v)), lerp(-9.6, 16.2, u), hf_ecurie(EA * (1 - lerp(t0, t1, v)), lerp(-9.6, 16.2, u))), 1, 3, 1.5, -.7)
    with m.a(0, 0, 0, 90):
        faitage(m, lambda x, y: hf_ecurie(-y, x), -12.3, 17.2, 2.3)
    # têtes de cheval croisées aux deux bouts du faîte
    for y, z in ((-12.0, hf_ecurie(0, -12) + .2), (16.9, hf_ecurie(0, 16.9) + .1)):
        for s in (-1, 1):
            with m.a(-s * .55, y + s * .14, z - .4, 0, Matrix.Rotation(s * .34, 4, "Y")):
                plat(m, "WoodB", TETE, (-.3 * s, 0, 0), 1.35, .24, s)
                m.poutre("Wood", (.35 * s, 0, -2.4), (.35 * s, 0, .3), .26, 1.1, haut=(1, 0, 0))
        m.boite(-1.6, 1.6, y - .8, y + .8, z - 1.5, z + 4.5)
    # lanterneau et girouette, dans le creux de la selle
    ly, lz = 4.6, 27.0
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.poutre("Wood", (sx * 1.35, ly + sy * 1.7, lz - 2.2), (sx * 1.35, ly + sy * 1.7, lz + 3.2), .38)
        for i in range(4):
            m.poutre("WoodB", (sx * 1.3, ly - 1.7, lz + .9 + i * .55), (sx * 1.3, ly + 1.7, lz + .9 + i * .55), .5, .1, haut=(sx * -.7, 0, 1))
    for sy in (-1, 1):
        for i in range(4):
            m.poutre("WoodB", (-1.3, ly + sy * 1.65, lz + .9 + i * .55), (1.3, ly + sy * 1.65, lz + .9 + i * .55), .5, .1, haut=(0, sy * -.7, 1))
    m.bx("Charbon", -1.05, ly - 1.4, lz - 1, 2.1, 2.8, 4.1), m.boite(-1.5, 1.5, ly - 1.9, ly + 1.9, lz, lz + 3.2)
    with m.a(0, ly, 0):
        couvert(m, lambda u, v: (u * 2.5, v * 3.0), lambda x, y: lz + 3.3 + 2.9 * max(0, 1 - max(abs(x) / 2.5, abs(y) / 3.0)) ** 1.15, 4, 4, .8, .8, .8)
    m.poutre("Trim", (0, ly, lz + 5.6), (0, ly, lz + 9.0), .16), m.tour("Cuivre", [(.05, -.3), (.34, 0), (.05, .3)], 8, 0, ly, lz + 6.7)
    with m.a(0, ly, lz + 8.0, -24):
        plat(m, "Cuivre", TROT, (0, 0, .1), .74, .14), m.poutre("Trim", (-2.4, 0, 0), (2.4, 0, 0), .1), m.poutre("Trim", (2.1, 0, 0), (2.9, 0, 0), .1, .6, fin=.1)
    # ---------------------------------------------------------------- cour
    m.dallage(-5.2, 5.2, -14.2, -7.0, .34), m.hexa("StoneB", [(-3.9, -8.0, 0), (3.9, -8.0, 0), (3.9, -6.6, 0), (-3.9, -6.6, 0)], [(-3.9, -7.9, .36), (3.9, -7.9, .36), (3.9, -5.7, .52), (-3.9, -5.7, .52)])
    m.pas_japonais([(-1.7, -15.8, 1.35), (1.6, -16.4, 1.45), (-.5, -18.7, 1.35), (2.4, -19.6, 1.2), (-2.6, -20.6, 1.2)])
    chariot(m, -13.6, -13.6, -78), abreuvoir(m, 13.4, -14.4, 0)
    # barre d'attache et montoir
    for x in (6.6, 10.8):
        m.poutre("Wood", (x, -9.9, -3), (x, -9.9, 3.9), .6, g=.04), m.anneau("Trim", (x, -10.28, 3.1), .27, .07, 8, 4, "Y")
    m.poutre("WoodB", (6.0, -9.9, 3.6), (11.4, -9.9, 3.7), .42, arc=.08, g=.03), m.boite(6.2, 11.2, -10.2, -9.6, 0, 4)
    m.tube("Paille", [(8.2, -9.9, 3.9), (8.3, -10.25, 3.4), (8.5, -10.2, 1.9), (8.9, -10.15, 2.1), (9.0, -10.2, 3.5), (9.1, -9.9, 3.9)], .08, 4)
    for i, w in enumerate((2.9, 1.7)):
        m.biseau("StoneB", (-7.4 - .6 * i, -10.4, .5 + i * .95), (w, 2.4, 1.0), .1)
    m.boite(-8.85, -5.95, -11.6, -9.2, 0, 1), m.boite(-8.85, -7.15, -11.6, -9.2, 1, 1.95)
    # sous les longs pans : foin, brouette, bûches, tonneaux
    for i, (y, z, r) in enumerate(((-3.6, 1.05, 4), (.2, 1.05, -5), (-1.8, 3.1, 86))):
        botte_foin(m, 14.4, y, z, r + 90, 1.25)
    m.boite(13.2, 15.7, -5.6, 2.2, 0, 2.1), m.boite(13.3, 15.6, -3.4, -.2, 2.1, 4.2)
    brouette(m, 15.2, 7.0, -96), m.tonneau(14.2, 11.8)
    for i, y in enumerate((5.4, 8.2)):
        botte_foin(m, -14.4, y, 1.05, 90 + 7 * (1 - 2 * i), 1.25)
    m.boite(-15.7, -13.2, 3.5, 10.1, 0, 2.1)
    m.tonneau(-14.2, -1.6, 0, 1.05, 2.6), m.seau(-14.4, -4.0)
    for i in range(3):
        m.poutre("WoodB", (-13.0 - .1 * i, 11.6 + i * .55, 0), (-12.75, 11.8 + i * .5, 7.4), .16)
        if i == 0:
            m.bc("WoodB", -12.72, 11.8, 7.9, .3, 1.2, .16)
        for q in ((-.4, 0, .4) if i != 1 else (0,)):
            m.poutre("Trim", (-12.75, 11.8 + i * .5 + q, 7.3 + .5 * (i == 0)), (-12.7, 11.8 + i * .5 + q, 8.7), .1 if i != 1 else .6, .1)
    # clôtures : la cour reste ouverte sur la rue
    m.palissade([(-19.3, -21), (-19.3, 20.8), (19.3, 20.8), (19.3, -21)], 3.3), m.palissade([(-19.3, -21), (-11.4, -21)], 3.3), m.palissade([(9.4, -21), (19.3, -21)], 3.3)
    for x in (-10.4, 8.4):
        _borne(m, x, -21)
    m.bac(7.2, 12.4, -19.8, -17.8, .8, "pierre", "fleurs", ("Fleur", "Rose"), .9)
    for i in range(26):                                                          # brins de paille dans la cour
        a, d = m.u(0, TAU), m.u(0, 1) ** .6 * 5.4
        m.feuille("Paille", (d * math.cos(a), -10.6 + .75 * d * math.sin(a), .42), (m.u(-1, 1), m.u(-1, 1), .05), (0, 0, 1), m.u(.8, 1.5), .13)
    m.point("passeur", 6.8, -12.4, 0), m.point("client_passeur", 3.4, -12.6, .34), m.point("cheval_attache_1", 7.8, -13.0, 0), m.point("cheval_attache_2", 10.0, -7.6, 0), m.point("cheval_chariot", -11.2, -24.0, 0)
    m.point("abreuvoir", 13.4, -18.2, 0), m.point("treuil", 0, -11, 12.2), m.point("enseigne", -8.5, -9.9, 10)
    m.lumiere(0, -2, 9, 26, 1.3, (255, 190, 110))


def _borne(m, x, y):
    """Borne d'entrée ferrée d'un fer à cheval."""
    m.biseau("StoneB", (x, y, .3), (1.7, 1.7, 5.4), .16), m.biseau("StoneB", (x, y, 3.2), (2.1, 2.1, .5), .14), m.tour("StoneB", [(.75, 3.4), (.85, 3.8), (.5, 4.4), (.1, 4.6)], 8, x, y)
    fer(m, "Trim", (x, y - .9, 1.9), .42, .12), m.boite(x - .9, x + .9, y - .9, y + .9, -1, 4.4)


def botte_foin(m, x, y, z, rz=0.0, e=1.0):
    """Botte de foin carrée, renflée entre ses deux liens."""
    with m.a(x, y, z, rz, e=e):
        S = [(-1.45, .8), (-1.05, .96), (-.62, .84), (0, 1.0), (.62, .84), (1.05, .96), (1.45, .8)]
        n, P = 8, []
        for q, k in S:
            for i in range(n):
                a = TAU * (i + .5) / n
                c, s = math.cos(a), math.sin(a)
                P.append((q + m.u(-.06, .06), k * .95 * math.copysign(abs(c) ** .55, c) + m.u(-.05, .05), k * .85 * math.copysign(abs(s) ** .55, s) + m.u(-.05, .05)))
        m.ajoute("Paille", P, [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(len(S) - 1) for i in range(n)] + [tuple(range(n))[::-1], tuple(range(n * (len(S) - 1), n * len(S)))])
        for q in (-.62, .62):
            m.anneau("Cuir", (q, 0, 0), 1.02, .06, 8, 3, "X", math.pi / 8, TAU + math.pi / 8)
        for i in range(9):
            s = m.rng.choice((-1, 1))
            m.feuille("Paille", (m.u(-1.3, 1.3), m.u(-.8, .8), .72) if i % 2 else (s * 1.35, m.u(-.7, .7), m.u(-.6, .6)), (m.u(-.6, .6) + (s if i % 2 == 0 else 0), m.u(-.6, .6), m.u(.1, .6)), (.2, .3, 1), m.u(.5, .9), .11)


def brouette(m, x, y, rz):
    with m.a(x, y, 0, rz):
        m.roue((2.3, 0, 1.0), 1.0, "Y", 7, .28, n=14)
        for s in (-1, 1):
            m.poutre("Wood", (2.4, s * .4, 1.1), (-3.0, s * 1.15, 2.2), .24, .3), m.poutre("Wood", (-.9, s * .95, 1.7), (-1.1, s * 1.05, 0), .26)
            m.hexa("WoodB", [(-1.3, s * .85 - .08, 1.8), (1.5, s * .6 - .08, 1.4), (1.5, s * .6 + .08, 1.4), (-1.3, s * .85 + .08, 1.8)], [(-1.5, s * 1.25 - .08, 3.3), (1.9, s * .95 - .08, 3.1), (1.9, s * .95 + .08, 3.1), (-1.5, s * 1.25 + .08, 3.3)])
        m.hexa("WoodB", [(-1.3, -.85, 1.6), (1.5, -.6, 1.25), (1.5, .6, 1.25), (-1.3, .85, 1.6)], [(-1.3, -.85, 1.8), (1.5, -.6, 1.45), (1.5, .6, 1.45), (-1.3, .85, 1.8)])
        m.hexa("WoodB", [(1.4, -.65, 1.4), (1.58, -.65, 1.4), (1.58, .65, 1.4), (1.4, .65, 1.4)], [(1.8, -1, 3.2), (1.98, -1, 3.2), (1.98, 1, 3.2), (1.8, 1, 3.2)])
        m.tour("Paille", [(1.05, 1.9), (1.2, 2.8), (.95, 3.5), (.3, 3.9)], 9, module=lambda a, t, z: 1 + .12 * math.sin(a * 3 + z * 4))
        m.boite(-1.6, 2.6, -1.2, 1.2, 0, 3.3)


# ================================================================================================= 10. le poste de garde
TX0, TX1, TY0, TY1 = -15.0, -4.0, -4.5, 6.0              # tour (dehors), murs de 1,2
GX1, GY0, GY1, GH = 15.0, -5.0, 9.0, 10.8                # corps de garde : de TX1 à GX1
PZ = 22.1                                               # plancher du guet (dessus)
GPORTE = (1.8, 6.4, .5, 8.9)                            # porte de rue, en x
TPORTE = (-3.0, 1.6, .5, 8.8)                           # passage vers l'armurerie, en y
GYC, GA, GEB = 2.0, 10.2, 9.6                           # axe, demi-portée et bas du toit


def hf_garde(x, y):
    """Chaume en vague qui monte s'accrocher à la tour et se relève au pignon."""
    r = 19.0 + 3.2 * math.exp(-((x + 4) / 6.5) ** 2) + 1.4 * math.exp(-((x - 15) / 4.5) ** 2)
    t = min(1, abs(y - GYC) / GA)
    return GEB + (r - GEB) * (1 - t) ** 1.12


@modele("poste_de_garde", "Poste de garde : tourelle de pierre coiffée d'un guet de bois, corps de garde sous un chaume en vague accroché à la tour, barrière rayée et brasero. "
        "Salle de garde, armurerie et escalier du guet dans poste_de_garde_interieur. À poser vers (-500, 6775), façade vers la rue.",
        dict(Roof=(188, 156, 98), RoofB=(146, 112, 68), Wall=(230, 212, 176), Accent=(62, 92, 140), AccentB=(172, 62, 48), _mousse=.3), "garde", True, 4, matieres=CHAUME)
def poste(m):
    m.socle(TX0, TX1, TY0, TY1, sauf=("E",)), m.socle(TX1, GX1, GY0, GY1, sauf=("O",))
    # ---------------------------------------------------------------- tour
    meurt = lambda x, z: (x - .8, x + .8, z, z + 2.8)
    for co, L_, ouv in (("S", TX1 - TX0, [meurt(5.5, 5), meurt(4, 14)]), ("N", TX1 - TX0, [meurt(5.5, 10)]), ("O", TY1 - TY0, [meurt(5.2, 6), meurt(5.2, 16)])):
        with cote(m, co, TX0, TX1, TY0, TY1) as L:
            m.mur("Stone", 0, L, 0, PZ - .5, 1.2, ouv, "WallB"), m.soubassement(0, L, 2.6)
            for f in ouv:
                m.fenetre(*f, 1.2, volets=None, carreaux=(1, 2), dedans=True)
                m.bc("StoneB", (f[0] + f[1]) / 2, -.2, f[3] + .35, 2.6, .8, .6, g=.05)
            for _ in range(16):
                x, z = m.u(1.2, L - 1.2), m.u(2.5, PZ - 2)
                if not any(a - 1.4 < x < b + 1.4 and c - 1.2 < z < d + 1.2 for a, b, c, d in ouv):
                    m.pierre("StoneB", (x, -.05, z), (m.u(1.2, 2.2), .35, m.u(.7, 1.1)))
    with cote(m, "E", TX0, TX1, TY0, TY1) as L:
        p = (TPORTE[0] - TY0, TPORTE[1] - TY0, .5, 8.8)
        m.mur("Stone", 0, L, 0, PZ - .5, 1.2, [p], "WallB")
        for x in (p[0] - .25, p[1] + .25):
            m.poutre("Wood", (x, 1.28, .5), (x, 1.28, 8.9), .4, .5, haut=(1, 0, 0))
    for x, y in ((TX0 + .4, TY0 + .4), (TX1 - .4, TY0 + .4), (TX0 + .4, TY1 - .4), (TX1 - .4, TY1 - .4)):
        m.chaine(x, y, 0, PZ - .6)
    # ---------------------------------------------------------------- guet de bois
    a0, a1, b0, b1 = TX0 - 1.7, TX1 + 1.7, TY0 - 1.7, TY1 + 1.7
    trou = (-11.7, -7.3, .9, 4.8)
    for x0, x1, y0, y1 in ((a0, trou[0], b0, b1), (trou[1], a1, b0, b1), (trou[0], trou[1], b0, trou[2]), (trou[0], trou[1], trou[3], b1)):
        m.bx("WoodB", x0, y0, PZ - .45, x1 - x0, y1 - y0, .45), m.boite(x0, x1, y0, y1, PZ - .45, PZ)
    for y in (b0 + .3, TY0 + .3, TY1 - .3, b1 - .3):
        m.poutre("Wood", (a0 - .3, y, PZ - .8), (a1 + .3, y, PZ - .8), .6, .7)
    for x in (a0 + .3, a1 - .3):
        m.poutre("Wood", (x, b0 - .2, PZ - .7), (x, b1 + .2, PZ - .7), .6, .6)
    for x in (TX0 + 1.5, TX1 - 1.5):
        for y, s in ((TY0, -1), (TY1, 1)):
            m.poutre("Wood", (x, y, PZ - 4.4), (x, y + s * 1.6, PZ - 1.0), .55, .6, arc=.2)
    for y in (TY0 + 1.5, TY1 - 1.5):
        m.poutre("Wood", (TX0, y, PZ - 4.4), (TX0 - 1.6, y, PZ - 1.0), .55, .6, arc=.2)
    cx, cy = (a0 + a1) / 2, (b0 + b1) / 2
    for x in (a0 + .45, a1 - .45):
        for y in (b0 + .45, b1 - .45):
            m.poteau(x, y, PZ, PZ + 9.2, .8, socle=False)
    for a, b in (((a0 + .45, b0 + .45), (a1 - .45, b0 + .45)), ((a1 - .45, b0 + .45), (a1 - .45, b1 - .45)), ((a1 - .45, b1 - .45), (a0 + .45, b1 - .45)), ((a0 + .45, b1 - .45), (a0 + .45, b0 + .45))):
        m.garde_corps(a, b, 3.3, PZ, croix=True)
        m.poutre("Wood", (*a, PZ + 8.7), (*b, PZ + 8.7), .6, .7)
    hx, hy = (a1 - a0) / 2 + 1.6, (b1 - b0) / 2 + 1.6
    hg = lambda x, y: PZ + 9.6 + 8.0 * max(0, 1 - max(abs(x) / hx, abs(y) / hy)) ** 1.1
    with m.a(cx, cy, 0):
        couvert(m, lambda u, v: (u * hx, v * hy), hg, 12, 12, 1.4, .8, 1.0)
        for s in (-1, 1):
            for k in range(3):
                t0, t1 = k / 3, (k + 1) / 3
                f = lambda u, v, s=s, t0=t0, t1=t1: (s * hx * (1 - lerp(t0, t1, v)), lerp(-1, 1, u) * hy * (1 - (t0 + t1) / 2), PZ + 9.6 + 8 * lerp(t0, t1, v) ** 1.1)
                g = lambda u, v, s=s, t0=t0, t1=t1: (lerp(-1, 1, u) * hx * (1 - (t0 + t1) / 2), s * hy * (1 - lerp(t0, t1, v)), PZ + 9.6 + 8 * lerp(t0, t1, v) ** 1.1)
                m.col_pan(f, 1, 1, 1.2, -.6), m.col_pan(g, 1, 1, 1.2, -.6)
    m.poutre("Trim", (cx, cy, PZ + 17), (cx, cy, PZ + 21.4), .2)
    m.drap((cx + .15, cy), (cx + 4.4, cy), PZ + 21.2, 2.4, "AccentB", 8, .3, .2)
    with m.a(a1 - 2.2, b0 + 2.2, PZ):                                             # brasero du guet
        m.tour("Trim", [(.35, 0), (.15, 1.6), (.9, 2.0), (1.0, 2.7), (.8, 2.7), (.7, 2.2)], 9), m.tour("Glow", [(.7, 2.3), (.45, 2.9), (.05, 3.5)], 7), m.boite(-1, 1, -1, 1, 0, 2.7)
    m.lumiere(a1 - 2.2, b0 + 2.2, PZ + 3.6, 34, 1.6)
    m.anneau("Cuivre", (a0 + 3, b0 + .7, PZ + 6.4), .9, .24, 10, 5, "Y", 0, math.pi * 1.5), m.poutre("Trim", (a0 + 3, b0 + .7, PZ + 7.3), (a0 + 3, b0 + .5, PZ + 8.4), .09)
    # ---------------------------------------------------------------- corps de garde
    zh_long = lambda y: hf_garde(GX1 - .6, y) - .85
    with cote(m, "S", TX1, GX1, GY0, GY1) as L:
        p = (GPORTE[0] - TX1, GPORTE[1] - TX1, .5, 8.9)
        fs = [(1.4, 4.2, 4.6, 8.2), (12.4, 16.8, 4.6, 8.2)]
        m.mur("Stone", 0, L, 0, 3.6, 1.2, [p], "WallB"), m.mur("Wall", 0, L, 3.6, GH, 1.2, [p] + fs, "WallB")
        m.soubassement(0, L, 2.2, sauf=[p[:2]]), m.pans(0, L, 3.6, GH, [p] + fs, "echarpe", haut=False, bas=False)
        for a, b in ((0, p[0] - .4), (p[1] + .4, L)):
            m.poutre("Wood", (a, -.12, 3.7), (b, -.12, 3.7), .6, .6)
        m.poutre("Wood", (0, -.12, GH - .2), (L, -.12, GH - .2), .6, .7)
        for f in fs:
            m.fenetre(*f, 1.2, carreaux=(2, 2), dedans=True)
        m.porte_c(*p, 1.2, "Accent", style="clous", plein=False, lanterne=1)
        for x in (p[0] - 1.6,):                                                  # avis cloués
            m.bc("WoodB", x, -.25, 5.6, 2.0, .2, 2.8)
            for z, w in ((6.2, 1.3), (5.0, 1.0)):
                m.bc("Papier", x + m.u(-.2, .2), -.4, z, w, .08, 1.0, m.u(-6, 6))
    with cote(m, "N", TX1, GX1, GY0, GY1) as L:
        fs = [(12.6, 15.4, 4.6, 8.2)]
        m.mur("Stone", 0, L, 0, 3.6, 1.2, [], "WallB"), m.mur("Wall", 0, L, 3.6, GH, 1.2, fs, "WallB"), m.soubassement(0, L, 2.2), m.pans(0, L, 3.6, GH, fs, "echarpe")
        m.fenetre(*fs[0], 1.2, carreaux=(2, 2), dedans=True)
    with cote(m, "E", TX1, GX1, GY0, GY1) as L:
        fs = [(5.4, 8.6, 4.6, 8.2)]
        m.mur("Stone", 0, L, 0, 3.6, 1.2, [], "WallB"), m.mur("Wall", 0, L, 3.6, GH, 1.2, fs, "WallB"), m.soubassement(0, L, 2.2), m.pans(0, L, 3.6, GH, fs, "echarpe")
        m.fenetre(*fs[0], 1.2, carreaux=(2, 2), dedans=True)
        xs = [lerp(0, L, i / 12) for i in range(13)]
        remplir(m, "Wall", xs, lambda x: GH - .02, lambda x: max(GH, zh_long(GY0 + x)), 0, 1.2, "WallB")
        for z0, z1, w in ((GH, 13.5, 4.4), (13.5, 16.5, 2.8), (16.5, 19, 1.2)):
            m.boite(L / 2 - w, L / 2 + w, 0, 1.2, z0, z1)
        for q in (-3, 0, 3):
            m.poutre("Wood", (L / 2 + q, -.12, GH), (L / 2 + q, -.12, zh_long(GYC + q) - .3), .5, .6, haut=(1, 0, 0))
        P = [(L / 2 + s, -.35, zh_long(GYC + s) + .1) for s in (-8.6, -5.5, -2.8, 0, 2.8, 5.5, 8.6)]
        for a, b in zip(P, P[1:]):
            m.poutre("Wood", a, b, .5, .8)
    with cote(m, "O", TX1, GX1, GY0, GY1) as L:                                  # retours du mur ouest, de part et d'autre de la tour
        for a, b in ((0, GY1 - TY1), (GY1 - TY0, L)):
            m.mur("Stone", a, b, 0, 3.6, 1.2, [], "WallB"), m.mur("Wall", a, b, 3.6, GH, 1.2, [], "WallB")
            xs = [lerp(a, b, i / 3) for i in range(4)]
            zh = lambda x: max(GH, hf_garde(TX1 + .6, GY1 - x) - .85)
            remplir(m, "Wall", xs, lambda x: GH - .02, zh, 0, 1.2, "WallB"), m.boite(a, b, 0, 1.2, GH, zh((a + b) / 2) - .3)
    for x, y in ((GX1 - .45, GY0 + .45), (GX1 - .45, GY1 - .45)):
        m.chaine(x, y, 0, 3.6)
    couvert(m, lambda u, v: (lerp(-4.3, 17.2, (u + 1) / 2), GYC + v * GA), hf_garde, 18, 18, 1.7, meches=1.0)
    for s in (-1, 1):
        for k in range(4):
            t0, t1 = k / 4, (k + 1) / 4
            f = lambda u, v, s=s, t0=t0, t1=t1: (lerp(-4.2, 17.0, u), GYC + s * GA * (1 - lerp(t0, t1, v)), hf_garde(lerp(-4.2, 17.0, u), GYC + s * GA * (1 - lerp(t0, t1, v))))
            m.col_pan(f, 1, 4, 1.5, -.7)
    with m.a(0, GYC, 0):
        faitage(m, lambda x, y: hf_garde(x, y + GYC), -3.6, 17.3, 2.0)
    m.cheminee(8.0, GY1 + 1.1, 0, 23.5, 3.2, 2.4, 2)
    # ---------------------------------------------------------------- cour : barrière, brasero, cible, tonneaux
    m.dallage(-.4, 8.6, -12.6, GY0, .34)
    for x in (-13.5, -3.0):
        m.poutre("Wood", (x, -15.5, -3), (x, -15.5, 4.2), .9, g=.04), m.boite(x - .5, x + .5, -16, -15, 0, 4.2)
    for i in range(10):
        a, b = lerp(-13.5, -3.0, i / 10), lerp(-13.5, -3.0, (i + 1) / 10)
        m.poutre("AccentB" if i % 2 else "Papier", (a, -16.1, 3.5), (b, -16.1, 3.5), .5)
    m.boite(-13.5, -3.0, -16.4, -15.8, 3.2, 3.8), m.pierre("StoneB", (-14.4, -16.1, 3.5), (1.3, .9, 1.3))
    with m.a(11.0, -11.0, 0):
        m.tour("Trim", [(.4, 0), (.2, 1.8), (1.0, 2.3), (1.15, 3.1), (.9, 3.1), (.8, 2.5)], 9), m.tour("Glow", [(.8, 2.6), (.5, 3.3), (.05, 4.0)], 7), m.boite(-1.1, 1.1, -1.1, 1.1, 0, 3.1)
    m.lumiere(11.0, -11.0, 4.2, 22, 1.4, (255, 150, 80))
    for s in (-1, 1):                                                            # cible de tir sur chevalet
        m.poutre("Wood", (-17.2, -8 + s * 1.3, 0), (-17.6, -8 + s * .4, 6), .3)
    with m.a(-17.3, -8, 4.0, 0):
        for r, cle, x in ((1.9, "Paille", 0), (1.3, "Papier", .12), (.8, "AccentB", .2), (.3, "Paille", .28)):
            m.cyl(cle, (-.2 + x, 0, 0), (.2 + x, 0, 0), r, n=14)
        m.boite(-.5, .5, -1.9, 1.9, -4, 1.9)
    m.tonneau(13.0, -7.0), m.tonneau(15.2, -6.6, 0, .9, 2.4), m.banc(11.5, -5.9, 3.6), m.buches(16.0, 2.0, 5.0, 3.0, 1.8, 90)
    for x in (-.8, 8.8):                                                         # bannières de part et d'autre de la porte
        m.poutre("Trim", (x, GY0, 9.6), (x, GY0 - 1.8, 9.6), .16), m.drap((x, GY0 - .25), (x, GY0 - 1.7), 9.5, 3.8, "AccentB" if x > 0 else "Accent", 5, .15, .1)
    m.palissade([(-19.3, -15), (-19.3, 14), (19.3, 14), (19.3, -15)], 3.3)
    m.point("garde_porte", -1.0, -9, 0), m.point("garde_barriere", -8.2, -18.5, 0), m.point("garde_guet", cx - 3, cy - 3, PZ), m.point("avis", -.4, -7.6, .34), m.point("brasero", 11.0, -13.2, 0)
