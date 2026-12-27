"""Lot 3 : la veuve au jardin (toute petite chaumière à paupière, banc rond, deux chaises), la chaume haute (meule de chaume sur
murs trapus, lucarnes en paupière, escalier extérieur ; on y prépare les bottes pour les toits du village)."""
from val_daube_maisons_c_socle import CHAUME, TAU, Matrix, Vector, cote, lerp, math, modele, plis


def rond(m, x, y, r, tons, h=.9, n=10, trou=0.0):
    """Plate-bande ronde bordée de galets."""
    k = max(8, int(TAU * r / 1.35))
    for i in range(k):
        a = TAU * i / k
        with m.a(x + r * math.cos(a), y + r * math.sin(a), 0, math.degrees(a)):
            m.pierre("Stone", (0, 0, (h - 1.6) / 2), (.72, TAU * r / k * 1.04, h + 1.6 + m.u(-.2, .15)), g=.05)
    m.tour("Terre", [(r - .1, -1), (r - .15, h - .3), (r * .5, h - .02), (.05, h + .05)], 14, x, y, 0)
    m.boite(x - r * .72, x + r * .72, y - r * .72, y + r * .72, -1, h)
    massif(m, lambda u, v: (x + (trou + (r - .55 - trou) * math.sqrt(u)) * math.cos(v), y + (trou + (r - .55 - trou) * math.sqrt(u)) * math.sin(v)),
           math.pi * ((r - .5) ** 2 - trou ** 2), h - .12, tons, n)


# ------------------------------------------------------------------------------------------------- fleurs du jardin, vues de tout près
def petale(m, cle, p, e, t, d, r0, r1, w, z0, z1, rond_=True):
    """Pétale creux, volume fermé : part du cœur (r0), s'élargit (demi-largeur w), se relève de z0 à z1."""
    q = lambda r, l, z: tuple(p + e * r + t * l + d * z)
    mil, zm = lerp(r0, r1, .58), lerp(z0, z1, .3)
    if rond_:
        m.ajoute(cle, [q(r0, 0, z0), q(mil, w, zm), q(r1, w * .5, z1), q(r1, -w * .5, z1), q(mil, -w, zm)], ((0, 1, 2), (0, 2, 3), (0, 3, 4), (4, 1, 0), (4, 3, 1), (3, 2, 1)))
    else:
        m.ajoute(cle, [q(r0, 0, z0), q(mil, w, zm), q(r1, 0, z1), q(mil, -w, zm)], ((0, 1, 2), (0, 2, 3), (3, 1, 0), (3, 2, 1)))


def tige(m, a, b, r=.028, cle="Foliage"):
    """Tige à trois pans, sans bouts (6 triangles)."""
    P = [(c[0] + k * r * math.cos(TAU * i / 3), c[1] + k * r * math.sin(TAU * i / 3), c[2]) for c, k in ((a, 1.25), (b, .8)) for i in range(3)]
    m.ajoute(cle, P, [(i, (i + 1) % 3, 3 + (i + 1) % 3, 3 + i) for i in range(3)])


def corolle(m, p, d, r, forme, ton, coeur="Fleur"):
    """Fleur ouverte vers d : rose (double), marguerite, pensee ou simple."""
    p, d = Vector(p), Vector(d).normalized()
    s = d.orthogonal().normalized()
    q = d.cross(s)
    if forme == "pensee":                                                        # le grand pétale regarde vers le bas
        s = Vector((d.y, -d.x, 0)).normalized() if abs(d.z) < .99 else s
        q = d.cross(s)
        q, s = (q, s) if q.z > 0 else (-q, -s)
    a0 = m.u(0, TAU)

    def tour(n, a0, cle, *k, **kw):
        for i in range(n):
            a = a0 + TAU * i / n + m.u(-.07, .07)
            petale(m, cle, p, s * math.cos(a) + q * math.sin(a), q * math.cos(a) - s * math.sin(a), d, *k, **kw)
    if forme == "rose":
        tour(5, a0, ton, r * .1, r, r * .42, 0, r * .34)
        tour(4, a0 + .5, ton + "B" if ton + "B" in m.mat else ton, r * .08, r * .5, r * .32, r * .1, r * .62, rond_=False)
        c, zc = .16, .42
    elif forme == "marguerite":
        tour(8, a0, ton, r * .16, r, r * .2, r * .04, r * .14, rond_=False)
        c, zc = .3, .26
    elif forme == "pensee":
        for a, l, w, k in ((62, 1, .44, ton), (118, 1, .44, ton), (172, .86, .36, ton), (8, .86, .36, ton), (270, .95, .56, "Petale" if ton != "Petale" else "Mauve")):
            a = math.radians(a)
            petale(m, k, p, s * math.cos(a) + q * math.sin(a), q * math.cos(a) - s * math.sin(a), d, r * .06, r * l, r * w, 0, r * .2)
        c, zc = .17, .2
    else:
        tour(5, a0, ton, r * .12, r, r * .36, 0, r * .36, rond_=False)
        c, zc = .24, .3
    R = [tuple(p + (s * math.cos(a) + q * math.sin(a)) * r * c + d * r * .06) for a in (0, TAU / 4, TAU / 2, TAU * .75)]
    m.ajoute(coeur, R + [tuple(p + d * r * zc)], ((0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4), (3, 2, 1, 0)))


def rosette(m, x, y, z, r=.8, n=6, i=0):
    """Feuillage bas : un coussin sombre dentelé et des feuilles étalées. Cache la terre."""
    k, a0 = 6, m.u(0, TAU)
    P = [(x + r * (.98 if j % 2 else .7) * math.cos(a0 + TAU * j / k), y + r * (.98 if j % 2 else .7) * math.sin(a0 + TAU * j / k), z + (.05 if j % 2 else .1)) for j in range(k)]
    m.ajoute("HerbeB", P + [(x, y, z + .3)], [(j, (j + 1) % k, k) for j in range(k)])
    for j in range(n):
        a = a0 + j * TAU / n + m.u(-.25, .25)
        e = m.u(.16, .6)
        d = (math.cos(a), math.sin(a), e)
        m.feuille("Herbe" if (i + j) % 3 else "HerbeB", (x + .1 * d[0], y + .1 * d[1], z + .16), d, (-d[0] * e, -d[1] * e, 1), r * m.u(.85, 1.15), r * m.u(.42, .56))


FORMES = ("rose", "marguerite", "pensee")


def massif(m, place, aire, z, tons, n):
    """Tapis de rosettes puis n fleurs sur tige. place(u, v) : u dans [0, 1], v angle ; tons = [(forme, teinte)]."""
    k = max(3, round(aire / 1.06))
    for i in range(k):
        rosette(m, *place(((i + .5) / k) ** .92 * 1.1, i * 2.39996), z, m.u(.78, .92), 6, i)
    for i in range(n):
        x, y = place((i + .4) / n, i * 2.39996 + 1.1)
        pousse(m, x, y, z, *tons[(i * 2 + i // 3) % len(tons)])


def pousse(m, x, y, z, forme, ton):
    h, a, k = m.u(.62, 1.18), m.u(0, TAU), m.u(.1, .55) if forme != "pensee" else m.u(.6, 1.1)
    d = Vector((math.cos(a) * k, math.sin(a) * k, 1)).normalized()
    t = (x + m.u(-.16, .16), y + m.u(-.16, .16), z + h)
    tige(m, (x, y, z + .05), t)
    corolle(m, t, d, dict(rose=.24, marguerite=.25, pensee=.22)[forme] * m.u(.88, 1.04), forme, ton)


def lavande(m, x, y, z, n=9):
    """Gerbe de lavande : tiges fines en éventail, épis de petits grains."""
    for j in range(7):
        a = TAU * j / 7 + m.u(-.3, .3)
        m.feuille("Herbe" if j % 2 else "HerbeB", (x, y, z), (math.cos(a), math.sin(a), m.u(.5, 1.2)), (-math.cos(a), -math.sin(a), 1), m.u(.6, .85), .15)
    for j in range(n):
        a, k = j * 2.39996 + m.u(-.2, .2), .52 * math.sqrt((j + .3) / n)
        d = Vector((k * math.cos(a), k * math.sin(a), 1)).normalized()
        b, L = Vector((x + .16 * d.x, y + .16 * d.y, z)), m.u(1.15, 1.6)
        tige(m, tuple(b), tuple(b + d * L), .02)
        s = d.orthogonal().normalized()
        q = d.cross(s)
        for g in range(7):                                                       # grains en quinconce autour de la tige
            t = g * 2.1 + j
            e = s * math.cos(t) + q * math.sin(t)
            f = q * math.cos(t) - s * math.sin(t)
            c, w = b + d * (L - .5 + g * .088), .05 * (1 - g * .06)
            m.ajoute("Lavande" if (g + j) % 3 else "Mauve", [tuple(c - d * .05 - e * .02 + f * w), tuple(c - d * .05 - e * .02 - f * w), tuple(c + e * .08), tuple(c + d * .13 + e * .02)], ((0, 1, 3), (1, 2, 3), (2, 0, 3), (2, 1, 0)))


def paupiere(m, y0, y1, r, h, z0, ep=.95, cle="Roof", n=9):
    """Capuche de chaume au-dessus d'une lucarne : demi-anneau de y0 (dehors) à y1 (sous le toit), axe Y."""
    A = [math.pi * i / n for i in range(n + 1)]
    P, S = [], [(y0, 1.0, 0), (y0 + .5, 1.0, ep), (lerp(y0, y1, .5), .97, ep), (y1, .9, ep)]
    for y, k, e in S:
        for a in A:
            P.append(((r * k + e) * math.cos(a) * -1, y + (0 if e else -.25 * math.sin(a)), z0 + (h * k + e) * math.sin(a) - (.35 if e else 0) + m.u(-.05, .05)))
    for a in A:                                                                  # intrados
        P.append((-r * .9 * math.cos(a), y1, z0 + h * .9 * math.sin(a)))
    w = n + 1
    F = [(j * w + i, (j + 1) * w + i, (j + 1) * w + i + 1, j * w + i + 1) for j in range(4) for i in range(n)]
    F += [(4 * w + i, i, i + 1, 4 * w + i + 1) for i in range(n)]
    F += [(0, 4 * w, 3 * w, 2 * w, w), (n, w + n, 2 * w + n, 3 * w + n, 4 * w + n)]
    m.ajoute(cle, [Vector(p) for p in P], [f[::-1] for f in F])


# ================================================================================================= 7. la veuve au jardin
@modele("maison_veuve_au_jardin", "Toute petite chaumière au fond d'un grand jardin : chaume qui se soulève en paupière, banc rond autour d'un arbre fleuri (posé par Studio au point `arbre`), "
        "deux chaises dont une seule sert encore, bassin aux nénuphars, clôture blanche.",
        dict(Roof=(164, 146, 108), RoofB=(134, 112, 78), Wall=(232, 206, 184), Accent=(150, 178, 160), AccentB=(196, 104, 104), Fleur=(240, 206, 110), Blanc=((234, 230, 216), "Wood"),
             Rose=((228, 138, 150), "Divers"), Mauve=((168, 134, 190), "Divers"), Petale=((250, 236, 232), "Divers"), RoseB=((206, 96, 118), "Divers"), Creme=((250, 214, 160), "Divers"),
             CremeB=((236, 172, 112), "Divers"), Lavande=((136, 112, 186), "Divers"), Herbe=((118, 154, 74), "Roof"), HerbeB=((80, 116, 58), "Roof"), _mousse=.3), "veuve", lot=3, matieres=CHAUME)
def veuve(m):
    x0, x1, y0, y1, H = -5, 12, 6, 17.5, 8.6
    m.deforme = plis(12, .5, 14, .2, 61, [(3.6, 6)])
    # toutes les petites fleurs (jardinière, pots, mur, bassin) sont de vraies corolles
    m.fleur = lambda p, r, cle="Creme": corolle(m, p, (m.u(-.5, .5), m.u(-1, -.2), m.u(.3, 1)), r, "simple", "Creme" if cle == "Fleur" else cle)
    m.socle(x0, x1, y0, y1)
    po, f, oe = (1.4, 6, .5, 8.3), (9.6, 14, 3.6, 7.2), (10.2, 13.2, 9.6, 12.4)
    with cote(m, "S", x0, x1, y0, y1) as L:
        m.mur("Stone", 0, L, 0, 3, 1.15, [(po[0], po[1], .5, 3)]), m.mur("Wall", 0, L, 3, H + .8, 1, [(po[0], po[1], 3, po[3]), f], portes=False)
        m.pans(0, L, 2.9, H + .4, [(po[0], po[1], 0, 8.3), f], "echarpe", bas=False), m.soubassement(0, L, 2.2, sauf=[po[:2]])
        m.porte_c(*po, 1, style="jour", lanterne=1), m.fenetre(*f, fleurs=True)
        m.prisme("Wall", [(7.6, H + .5), (15.6, H + .5), (14.8, 12.2), (13, 13.6), (10.4, 13.6), (8.4, 12.2)], 0, .9)
        m.fenetre(*oe, applique=True, volets=None, carreaux=(2, 2)), m.boite(8, 15.4, -.2, .9, H, 13.4)
        m.lierre([(7.3, -.3, 0), (7.5, -.4, 4), (7.2, -.5, 8), (5.4, -.7, 9.0), (2.6, -.7, 9.0), (.5, -.5, 8.4)], 44, .8)
        for i in range(22):
            t = i / 21
            m.fleur((7.4 - max(0, t - .45) * 12 + m.u(-.5, .5), -.8 + m.u(-.3, .1), min(9, 1 + t * 18) + m.u(-.5, .5)), m.u(.19, .25), "Rose" if i % 3 else "Petale")
    for c, fs in (("O", [(4, 7.2, 3.8, 7.2)]), ("E", [(4.4, 7.6, 3.8, 7.2)]), ("N", [(6.6, 10, 3.8, 7.2)])):
        with cote(m, c, x0, x1, y0, y1) as L:
            m.mur("Stone", 0, L, 0, 3, 1.15), m.mur("Wall", 0, L, 3, H + .8, 1, fs, portes=False), m.pans(0, L, 2.9, H + .4, fs, "croix", bas=False), m.soubassement(0, L, 1.8)
            for q in fs:
                m.fenetre(*q)
    m.boite(4.0, 9.4, 3.8, 8.4, 13.2, 15.4)
    # chaume à croupes, soulevé au-dessus de l'œil
    xc, yc, lx, ly, ze, zf = 3.5, 11.7, 10.9, 8.2, 8.2, 22.6

    def base(x, y):
        a, b = max(0, abs(x) - 3.4) / (lx - 3.4), abs(y) / ly
        d = (a ** 5 + b ** 5) ** .2
        return zf - (zf - ze) * d ** 1.08 + .4 * math.cos(x * .5) * (1 - d)

    def hf(x, y):
        return base(x, y) + 4.5 * math.exp(-((x - 3.2) / 3.0) ** 4) * max(0, min(1, (-y / ly - .3) / .55)) ** 1.3
    with m.a(xc, yc):
        m.chaume(lx, ly, hf, 28, 16, 1.6, 3.2, .16)
        m.crete(hf, -4.2, 4.2, 2.3)
        for s in (-1, 1):
            m.col_pan(lambda u, v, s=s: (s * lerp(lx, 3.4, v), s * lerp(-ly, ly, u) * (1 - v * .96), base(s * lerp(lx, 3.4, v), 0)), 3, 1, 1.5, .1)
            m.col_pan(lambda u, v, s=s: (-s * lerp(-1, 1, u) * lerp(lx, 3.4, v), s * ly * (1 - v), base(0, s * ly * (1 - v))), 3, 1, 1.5, .1)
    m.cheminee(-2.4, 12.6, 14, 26.4, 2.8, 2.6, 1)
    m.dallage(-.6, 7.6, 2.2, 6, .28), m.pot(-4.7, 4.9, 0, 1.0, "Mauve"), m.pot(8.2, 5.0, 0, 1.15, "Rose"), m.pot(9.7, 4.9, 0, .85, "Fleur")
    # banc rond autour d'un cercle de terre : l'arbre est posé par Studio au point `arbre`
    ax, ay = -11.2, -5.6
    m.tour("Terre", [(1.42, -1), (1.42, .22), (1.0, .36), (.1, .42)], 12, ax, ay)
    m.point("arbre", ax, ay, 0)
    m.a_poser = [dict(point="arbre", position=[ax, ay, 0], hauteur=22, rayon_tronc_max=1.4, rayon_houppier_max=8, description="arbre fleuri rose et blanc")]
    for i in range(8):
        with m.a(ax, ay, 0, i * 45):
            m.hexa("WoodB", [(1.5, -.62, 1.65), (3.0, -1.24, 1.65), (3.0, 1.24, 1.65), (1.5, .62, 1.65)], [(1.5, -.62, 1.88), (3.0, -1.24, 1.88), (3.0, 1.24, 1.88), (1.5, .62, 1.88)])
            m.poutre("Wood", (2.6, 0, -.5), (2.6, 0, 1.7), .34)
    m.boite(ax - 2.7, ax + 2.7, ay - 2.7, ay + 2.7, 0, 1.88)
    for i in range(24):                                                          # pétales tombés
        a, d = m.u(0, TAU), m.u(3.4, 6.4)
        e = Vector((math.cos(i * 2.1), math.sin(i * 2.1), 0))
        petale(m, "Rose" if i % 4 == 0 else "Petale", Vector((ax + d * math.cos(a), ay + d * math.sin(a), .07)), e, Vector((-e.y, e.x, 0)), Vector((0, 0, 1)), 0, .3, .12, 0, .07)
    # deux chaises, une table : une seule tasse
    with m.a(11.6, -4.4, 0, 0):
        m.tour("StoneB", [(3.9, -1), (3.9, .22), (3.7, .3)], 16), m.boite(-3.4, 3.4, -3.4, 3.4, -1, .3)
        m.tour("WoodB", [(1.35, 2.7), (1.4, 2.8), (1.35, 2.95)], 12, 0, 0, .3), m.poutre("Wood", (0, 0, .3), (0, 0, 3), .4), m.col((0, 0, 1.7), (2.2, 2.2, 2.9))
        m.chaise(-2.3, .2, 90, .3, "Paille"), m.chaise(2.3, .2, -90, .3, "Paille")
        m.bol(-.6, .2, 3.25, .3, "Bleu"), m.cruche(.1, .55, 3.25, .55, "Bleu")
        m.bc("AccentB", 2.35, .2, 2.45, 1.3, 1.2, .22, 4), m.touffe("Foliage", (2.3, .2, 2.6), .4, 7, .6, .9)     # la chaise vide : un plaid plié, un bouquet
        for a in range(5):
            corolle(m, (2.3 + .32 * math.cos(a * 1.3), .2 + .32 * math.sin(a * 1.3), 3.08), (.5 * math.cos(a * 1.3), .5 * math.sin(a * 1.3), 1), .24, "marguerite" if a % 2 else "rose", "Petale" if a % 2 else "Rose")
    # bassin aux nénuphars
    bx, by = -11.2, 11.4
    for i in range(12):
        a = TAU * i / 12
        with m.a(bx + 3.5 * math.cos(a), by + 3.5 * math.sin(a), 0, math.degrees(a)):
            m.pierre("Stone", (0, 0, -.6), (1.1, 1.9, 2.5 + m.u(-.15, .2)), g=.06)
    m.tour("Eau", [(3.2, -1), (3.2, .22), (1.6, .26)], 12, bx, by), m.boite(bx - 2.9, bx + 2.9, by - 2.9, by + 2.9, -1, .6)
    for i in range(6):
        a, d = i * 2.4, 1.0 + .3 * i
        m.tour("Foliage", [(.55, .3), (.5, .34)], 7, bx + d * math.cos(a), by + d * math.sin(a))
        if i % 2:
            m.fleur((bx + d * math.cos(a), by + d * math.sin(a), .5), .25, "Rose")
    for i in range(12):
        m.feuille("Foliage", (bx - 2.6 + m.u(-.4, .4), by + 1.8 + m.u(-.6, .6), .4), (m.u(-.3, .3), m.u(-.3, .3), 1), (1, 0, .2), m.u(2.2, 3.6), .3)
    # plates-bandes et allée
    R, M, P = "rose", "marguerite", "pensee"
    rond(m, 11.8, -15, 3.5, ((R, "Rose"), (M, "Petale"), (R, "Creme"), (P, "Mauve")), n=37), rond(m, -13.4, -16.2, 3.3, ((P, "Mauve"), (M, "Petale"), (P, "Bleu"), (R, "Rose")), n=33)
    rond(m, 2.2, -9.6, 2.4, ((M, "Petale"), (P, "Creme"), (R, "Creme")), n=14, trou=.85)
    m.tour("StoneB", [(.6, .6), (.42, 1.0), (.36, 2.7), (.7, 2.9), (.75, 3.2)], 9, 2.2, -9.6), m.cyl("Cuivre", (2.2, -9.6, 3.2), (2.2, -9.6, 3.28), .6, n=10), m.hexa("Trim", [(2.15, -9.9, 3.28), (2.25, -9.9, 3.28), (2.25, -9.2, 3.28), (2.15, -9.2, 3.28)], [(2.15, -9.3, 3.9), (2.25, -9.3, 3.9), (2.25, -9.2, 3.9), (2.15, -9.2, 3.9)])
    m.bac(-7.6, -1.6, -20, -17.4, .7, "pierre", "rien")
    for i in range(6):
        lavande(m, -6.75 + i * .86, -18.7 + (.42 if i % 2 else -.42), .5)
    for i in range(9):
        rosette(m, -6.95 + i * .59, -18.7 + (-.5 if i % 2 else .5), .46, .78, 5, i)
    m.bac(15, 17.8, 3, 13, .7, "pierre", "rien")
    for i in range(16):
        rosette(m, 15.85 + (i % 2) * 1.05, 3.8 + (i // 2) * 1.2, .5, .84, 6, i)
    for i in range(17):
        pousse(m, 15.75 + (i % 3) * .62 + m.u(-.15, .15), 3.8 + i * .53, .5, *((R, "Rose"), (M, "Petale"), (P, "Mauve"), (R, "Creme"))[(i * 3 + i // 4) % 4])
    m.pas_japonais([(1, -20.4, 1.35), (1.4, -17.4, 1.4), (.6, -14.4, 1.3), (-1.4, -11.8, 1.2), (-1.7, -8.8, 1.25), (-.8, -5.8, 1.3), (1.2, -3.4, 1.35), (3.4, -.6, 1.4), (5.6, -3.4, 1.1), (-4.4, -3.2, 1.1)])
    m.palissade([(-1, -21.2), (-19, -21.2), (-19, 19)], 2.8, "Blanc", "piquets"), m.palissade([(3, -21.2), (19, -21.2), (19, 19)], 2.8, "Blanc", "piquets")
    m.muret([(-19, 20.2), (19, 20.2)], 2.4)
    m.point("chaise_veuve", 9.3, -4.2, 2.2), m.point("chaise_vide", 13.9, -4.2, 2.2), m.point("banc_rond", -11.2, -8, 1.9), m.point("bassin", -7, 9.6, 0)


# ================================================================================================= 8. la chaume haute
def meule(m, cx, cy, a, b, faite, prof, n=40, p=3.0, etages=(), ep=1.5, ressaut=.55):
    """Toit de chaume en meule : plan en carré rond (demi-côtés a, b) resserré vers un faîte court (demi-longueur faite, axe X).
    prof = [(échelle, z)] du bas au faîte ; etages = rangs dont le bord fait un ressaut. Rend r(angle, z)."""
    def plan(t, k):
        c, s = math.cos(t), math.sin(t)
        q = (abs(c) ** p + abs(s) ** p) ** (-1 / p)
        mx = faite * (1 - k)
        x, y = c * q * (a * k) + (mx * max(-1, min(1, c * 1.6))), s * q * b * k
        return x, y
    gr = [m.u(-.14, .14) for _ in range(n)]
    P, R = [], []

    def anneau(k, z, d=0.0, g=.0, cree=True):
        R.append(len(P))
        for i in range(n):
            t = TAU * i / n
            x, y = plan(t, k)
            l = math.hypot(x, y) or 1
            e = d + gr[(i * 3) % n] * .8 + m.u(-g, g)
            P.append((cx + x + x / l * e, cy + y + y / l * e, z + m.u(-g, g) * 1.6))
    k0, z0 = prof[0]
    anneau(k0, z0 - ep * .2, -2.6), anneau(k0, z0 - ep, -.3, .1), anneau(k0, z0 - ep * .45, .25, .12)
    for j, (k, z) in enumerate(prof):
        if j in etages:                                                          # bord du rang supérieur, qui coiffe celui du dessous
            anneau(k, z - .1, -.05, .02), anneau(k, z - .75, ressaut, .2), anneau(k, z - .1, ressaut + .12, .06)
        else:
            anneau(k, z, 0, .05)
    F = [(R[j] + i, R[j] + (i + 1) % n, R[j + 1] + (i + 1) % n, R[j + 1] + i) for j in range(len(R) - 1) for i in range(n)]
    F += [tuple(R[-1] + i for i in range(n)), tuple(R[0] + i for i in range(n))[::-1]]
    m.ajoute("Roof", P, F)
    for (k0, z0), (k1, z1) in zip(prof, prof[1:]):                               # collisions : un bloc par rang
        k = lerp(k0, k1, .7)
        lx, ly = a * k + faite * (1 - k), b * k
        m.boite(cx - lx * .98, cx + lx * .98, cy - ly * .8, cy + ly * .8, z0 - (1.2 if z0 == prof[0][1] else 0), z1), m.boite(cx - lx * .8, cx + lx * .8, cy - ly * .98, cy + ly * .98, z0 - (1.2 if z0 == prof[0][1] else 0), z1)
    return lambda t, k: plan(t, k)


def gerbe(m, x, y, z=0.0, h=4.2, r=.8, inc=(0, 0)):
    """Botte de roseaux liée, debout."""
    M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(inc[0], 4, "X") @ Matrix.Rotation(inc[1], 4, "Y")
    m.tour("Paille", [(r * .92, 0), (r * .62, h * .45), (r * .72, h * .7), (r * 1.12, h), (r * .3, h + .25)], 8, m=M, module=lambda a, t, q: 1 + .08 * math.sin(a * 5))
    m.tour("Wood", [(r * .7, h * .42), (r * .7, h * .5)], 8, m=M)


@modele("maison_chaume_haute", "La chaume haute : une meule de chaume à trois rangs, plus haute que les murs, percée de lucarnes en paupière ; escalier de pierre et porte d'étage sous une capuche, "
        "échelle de couvreur, bottes de roseaux et petite roselière.",
        dict(Roof=(206, 170, 104), RoofB=(158, 118, 68), Wall=(236, 222, 190), Accent=(64, 104, 116), AccentB=(186, 96, 58), Fleur=(236, 150, 76), _mousse=.1), "chaumier", lot=3, matieres=CHAUME)
def chaume_haute(m):
    x0, x1, y0, y1, H = -9.4, 7.4, -4.6, 11.4, 11.4
    m.deforme = plis(18, .35, 16, .2, 71, [(-1, -4.6), (8.4, 4.6)])
    m.socle(x0, x1, y0, y1)
    po, f0, f1 = (6, 11, .5, 9), (1.6, 4.4, 4.2, 7.8), (12.8, 15.4, 4.2, 7.8)
    with cote(m, "S", x0, x1, y0, y1) as L:
        m.mur("Wall", 0, L, 0, H + 1, 1.3, [po, f0, f1]), m.soubassement(0, L, 3.2, sauf=[po[:2]])
        m.porte_c(*po, 1.3, style="panneaux", linteau="pierre", lanterne=1)
        for f in (f0, f1):
            m.fenetre(*f, 1.3, fleurs=True, carreaux=(2, 2))
    for c, fs in (("O", [(3.4, 6.2, 4.2, 7.8), (10, 12.8, 4.2, 7.8)]), ("N", [(7, 10, 4.2, 7.8)]), ("E", [])):
        with cote(m, c, x0, x1, y0, y1) as L:
            m.mur("Wall", 0, L, 0, H + 1, 1.3, fs), m.soubassement(0, L, 2.8)
            for q in fs:
                m.fenetre(*q, 1.3, carreaux=(2, 2))
    for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1)):
        m.chaine(x + (.45 if x < 0 else -.45), y + (.45 if y < 0 else -.45), 0, H - .4)
    cx, cy, a, b = -1, 3.4, 10.7, 10.3
    prof = [(1.14, 10.9), (1.03, 12.3), (.94, 14.6), (.86, 17.6), (.8, 20.2), (.72, 23.4), (.63, 26.8), (.55, 29.6), (.45, 32.6), (.33, 35.4), (.2, 37.6), (.1, 38.4)]
    meule(m, cx, cy, a, b, 3.6, prof, 40, 3.0, (4, 7), 1.9)
    # chapeau du faîte : rouleau, épingles croisées, deux oiseaux de paille
    m.tube("RoofB", [(cx - 4.7, cy, 37.2), (cx - 3.9, cy, 38.3), (cx, cy, 38.7), (cx + 3.9, cy, 38.3), (cx + 4.7, cy, 37.2)], lambda t: (.7, 1.25, 1.2, 1.25, .7)[int(t * 4 + .5)], 9)
    for i in range(6):
        x = cx - 3.5 + i * 1.4
        for s in (-1, 1):
            m.poutre("Wood", (x, cy + s * 2.0, 36.6), (x - s * .5, cy - s * .5, 40.3), .22)
    with m.a(cx + 2.4, cy, 39.7, 0):                                             # l'oiseau du chaumier
        m.poutre("Wood", (0, 0, -.6), (0, 0, 1.0), .14), m.tour("Paille", [(.05, -.9), (.45, -.35), (.5, .2), (.2, .8), (.02, 1.0)], 7, m=Matrix.Translation((0, 0, 1.4)) @ Matrix.Rotation(math.pi / 2 - .15, 4, "Y"))
        m.poutre("Paille", (.7, 0, 1.6), (1.05, 0, 2.1), .4), m.poutre("AccentB", (1.05, 0, 2.1), (1.65, 0, 2.05), .2, fin=.2), m.poutre("Paille", (-.8, 0, 1.5), (-2.0, 0, 2.2), .5, .14, fin=1.5)
        for s in (-1, 1):
            m.poutre("Paille", (-.1, s * .35, 1.6), (-.9, s * 1.2, 2.2), .7, .12, fin=.6)
    # lucarnes en paupière
    for rz, x, y, z, r, w in ((0, -1, -7.0, 16.2, 3.0, 2.0), (270, -11.4, 3.2, 16.2, 2.5, 1.6), (180, -1, 13.6, 16.2, 2.6, 1.7), (0, -1, -4.0, 26.2, 1.9, 1.1)):
        with m.a(x, y, z, rz):
            m.prisme("Wall", [(-r + .1, -2.4)] + [(r - .1, -2.4)] + [((r - .05) * math.cos(math.pi * i / 6), (r - .05) * 1.25 * math.sin(math.pi * i / 6)) for i in range(7)], .5, 1.3)
            with m.a(0, .5):
                m.fenetre(-w, w, -1.5, r * .82, applique=True, volets=None, fleurs=w > 1.2, carreaux=(2, 2) if w < 1.8 else (3, 3))
            paupiere(m, -.6, 7.5 if w > 1.2 else 6, r, r * 1.25, -.2, .9), m.boite(-r - .6, r + .6, -.6, 5, -2.2, r * 1.25 + .5)
            for s in (-1, 1):
                m.poutre("Wood", (s * (r - .15), .3, -2.3), (s * (r - .15), .3, .4), .4)
    # porte d'étage sous sa capuche, palier et escalier
    zp = 12.6
    with m.a(9.0, 4.6, 0, 90):
        m.mur("Wall", -3.3, 3.3, zp - 2.4, zp + 9, 1.1, [(-2.2, 2.2, zp, zp + 8)])
        m.porte_c(-2.2, 2.2, zp, zp + 8, 1.1, style="jour", nom="etage", lanterne=1)
        paupiere(m, -2.2, 6, 3.7, 4.0, zp + 6.4, 1.0)
        for s in (-1, 1):
            m.poutre("Wood", (s * 3.4, -1.6, zp), (s * 3.4, -1.6, zp + 6.6), .5), m.boite(s * 3.4 - .25, s * 3.4 + .25, -1.85, -1.35, zp, zp + 6.6), m.bx("Wall", s * 3.3 - .45, 0, zp - 2.4, .9, 3, 9.4)
        m.boite(-4, 4, -2, 5, zp + 8.8, zp + 11)
    # palier
    m.bx("Sol", 9, .4, zp - .35, 6.6, 8.4, .35), m.boite(9, 15.6, .4, 8.8, zp - .8, zp)
    for y in (.8, 4.6, 8.4):
        m.poutre("Wood", (9, y, zp - .7), (15.4, y, zp - .7), .5, .7)
    for y in (.8, 8.4):
        m.poutre("Wood", (15, y, -3), (15, y, zp + 3.4), .7, g=.04), m.boite(14.65, 15.35, y - .35, y + .35, 0, zp + 3.4), m.poutre("Wood", (15, y, 8.8), (12, y, zp - .9), .45)
    m.garde_corps((15.2, .6), (15.2, 8.6), 3.4, zp, croix=True), m.garde_corps((15.2, 8.6), (9.4, 8.6), 3.4, zp, croix=True)
    m.escalier((12.4, -14.2, 0), (12.4, .5, zp), 4.2, rampe=(-1, 1))
    for s in (-1, 1):
        m.col_rampe((12.4 + s * 2.05, -14.2, 3.4), (12.4 + s * 2.05, .5, zp + 3.4), .35, 3)
    m.boite(cx - 4.4, cx + 4.4, cy - .9, cy + .9, 38.2, 40)
    for y, z in ((-8.6, 4.3), (-3.6, 8.6)):
        for s in (-1, 1):
            m.poutre("Wood", (12.4 + s * 1.9, y, -3), (12.4 + s * 1.9, y, z), .5), m.boite(12.4 + s * 1.9 - .25, 12.4 + s * 1.9 + .25, y - .25, y + .25, 0, z)
    m.dallage(9.8, 15, -17.2, -14.2, .22)
    for i in range(5):                                                           # bottes au sec sous le palier
        gerbe(m, 10.4 + (i % 3) * 1.75, 3 + (i // 3) * 2.2, 0, 4.4 + .3 * (i % 2), .82)
    m.boite(9.6, 14.8, 2.2, 4, 0, 4.6), m.boite(9.6, 13, 4, 6, 0, 4.6)
    # cheminée
    m.cheminee(-6.6, 9.4, 22, 38.6, 3, 2.8, 1)
    # échelle de couvreur sur le chaume
    m.echelle((-9.0, -11.0, 0), (-8.0, -5.2, 17.0), 1.7, 10), m.boite(-9.9, -8.0, -11.4, -9.6, 0, 4), m.boite(-9.6, -7.6, -9.6, -7.6, 3, 9)
    # cour : bottes en faisceau, chevalet, roselière
    for i in range(6):
        a = TAU * i / 6
        gerbe(m, -14.4 + 1.25 * math.cos(a), -5.6 + 1.25 * math.sin(a), 0, 5.2, .72, (math.sin(a) * .2, -math.cos(a) * .2))
    m.boite(-16.2, -12.6, -7.4, -3.8, 0, 5)
    with m.a(4.4, -13.2, 0, 12):                                                 # banc à peigner les roseaux
        for s in (-1, 1):
            m.poutre("Wood", (s * 2.2, -1.0, 0), (s * 2.2, .3, 3.0), .36), m.poutre("Wood", (s * 2.2, 1.0, 0), (s * 2.2, -.3, 3.0), .36)
        m.bc("WoodB", 0, 0, 2.7, 5.6, 1.1, .3), m.boite(-2.8, 2.8, -.9, .9, 0, 2.9)
        for i in range(9):
            m.poutre("Trim", (-.8 + i * .2, 0, 2.8), (-.8 + i * .2, 0, 3.7), .09, fin=.3)
        m.tour("Paille", [(.5, -2.4), (.34, -.6), (.42, .8), (.75, 2.2), (.2, 2.4)], 8, m=Matrix.Translation((.4, 0, 3.3)) @ Matrix.Rotation(math.pi / 2, 4, "Y"))
        for i in range(12):
            m.feuille("Paille", (m.u(-3, 3), m.u(-2.4, 2.4), .08), (m.u(-1, 1), m.u(-1, 1), .05), (0, 0, 1), m.u(1, 1.8), .16)
    rx0, rx1, ry0, ry1 = -18, -6.4, -20.2, -13.4                                 # roselière
    m.eau(rx0 + .5, rx1 - .5, ry0 + .5, ry1 - .5, -.02, 5), m.bx("Terre", rx0 + .4, ry0 + .4, -1.6, rx1 - rx0 - .8, ry1 - ry0 - .8, .5)
    for c in "SENO":
        with cote(m, c, rx0, rx1, ry0, ry1) as L:
            x = 0
            while x < L - .3:
                w = min(m.u(1.6, 2.9), L - x)
                m.pierre("Stone", (x + w / 2, .3, -1.1), (w * 1.04, 1.3, 2.9 + m.u(-.2, .3)), g=.07)
                x += w
    m.boite(rx0, rx1, ry0, ry1, -1.4, .05)
    for i in range(15):
        x, y = lerp(rx0 + 1.2, rx1 - 1.2, (i % 8) / 7) + m.u(-.5, .5), (ry1 - 1.5 if i < 8 else ry1 - 3.0) + m.u(-.5, .5)
        for _ in range(4):
            m.feuille("Foliage" if _ else "FoliageB", (x, y, -.1), (m.u(-.25, .25), m.u(-.25, .25), 1), (1, .3, .1), m.u(3.0, 4.8), .3)
        h = m.u(3.8, 5.2)
        m.poutre("Paille", (x, y, -.1), (x + .1, y, h), .09), m.cyl("Cuir", (x + .1, y, h - .9), (x + .12, y, h), .17, n=6)
    m.bac(-18, -12, 2, 8.4, .8, "bois", "choux", dens=.72), m.bac(-18, -12, 10.6, 17.6, .8, "bois", "fleurs", ("Fleur", "AccentB", "Cloth"), .68)
    m.pas_japonais([(-1.2, -8, 1.4), (-1, -11, 1.35), (-.4, -14, 1.35), (.2, -17.2, 1.3), (.2, -20.2, 1.3), (6.6, -16.6, 1.1)])
    m.dallage(-4.6, 2.8, -6.8, -4.6, .25), m.tonneau(5.9, -6.0), m.pot(4.4, -6.0, 0, 1.0, "Fleur")
    m.claie([(-18.9, -8), (-18.9, 20.4), (18.4, 20.4), (18.4, -6)], 2.8, 2.8), m.buches(-3, 11.9, 6, 4)
    m.point("chaumier", 4.4, -15.6, 0), m.point("palier", 12.4, 3, zp), m.point("roseliere", -4.6, -16.4, 0)
