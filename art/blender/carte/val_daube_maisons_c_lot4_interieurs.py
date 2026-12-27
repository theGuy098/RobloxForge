"""Intérieurs du lot 4 : stalles, sellerie et fenil de l'écurie du passeur ; salle de garde, armurerie et guet du poste."""
from val_daube_maisons_c_interieurs import TEINTES, cadre, chandelle, corbeille, lames, pichet, rideau, tapis_use
from val_daube_maisons_c_lot4 import GX1, GY0, GY1, GH, PZ, TX0, TX1, TY0, TY1, EH, EX0, EX1, EY0, EY1, EZ, _ecurie_def, botte_foin, fer, hf_ecurie, plat
from val_daube_maisons_c_socle import TAU, Matrix, Vector, cote, lerp, math, modele


# ------------------------------------------------------------------------------------------------- foin, planches, harnais
def tas_foin(m, x, y, z, a, b, h, rz=0.0, brins=18, cle="Paille", n=11):
    """Tas de foin : dôme irrégulier et brins qui dépassent."""
    with m.a(x, y, z, rz):
        g, P, R = m.u(0, 9), [], [(1.0, 0), (1.0, .16), (.86, .5), (.62, .8), (.3, .97)]
        for k, q in R:
            for i in range(n):
                t = TAU * i / n
                w = k * (1 + .13 * math.sin(t * 3 + g + q * 3) + m.u(-.06, .06))
                P.append((a * w * math.cos(t), b * w * math.sin(t), h * (q + (m.u(-.05, .05) if q else 0))))
        P.append((m.u(-.1, .1) * a, 0, h))
        F = [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(len(R) - 1) for i in range(n)]
        F += [(4 * n + i, 4 * n + (i + 1) % n, 5 * n) for i in range(n)] + [tuple(range(n))[::-1]]
        m.ajoute(cle, P, F)
        for i in range(brins):
            t, k = m.u(0, TAU), m.u(.15, 1.0)
            q = math.sqrt(max(0, 1 - k * k)) * .92
            m.feuille(cle, (a * k * .96 * math.cos(t), b * k * .96 * math.sin(t), h * q), (math.cos(t) * k + m.u(-.6, .6), math.sin(t) * k + m.u(-.6, .6), m.u(.05, .8)), (math.sin(t), -math.cos(t), .4), m.u(.6, 1.2), .13)


def cloison(m, a, b, h0, h1, z=0.0, cle="WoodB", w=1.25, creux=0.0):
    """Cloison de planches debout entre a et b, haut courbe de h0 à h1, coiffée d'une main courante."""
    L = math.dist(a, b)
    with m.a(a[0], a[1], z, math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))):
        n = max(2, round(L / w))
        H = lambda t: lerp(h0, h1, t * t * (3 - 2 * t)) - creux * math.sin(math.pi * t)
        for i in range(n):
            u, v = i / n, (i + 1) / n
            m.hexa(cle, [(L * u + .03, -.13, .05), (L * v - .03, -.13, .05), (L * v - .03, .13, .05), (L * u + .03, .13, .05)],
                   [(L * u + .03, -.13, H(u)), (L * v - .03, -.13, H(v)), (L * v - .03, .13, H(v)), (L * u + .03, .13, H(u))])
        for i in range(k := 1 if h0 == h1 and not creux else 4):
            m.poutre("Wood", (L * i / k, 0, H(i / k) + .06), (L * (i + 1) / k + .04, 0, H((i + 1) / k) + .06), .46, .26)
        m.bc("Wood", L / 2, 0, .9, L, .5, .4)
        for i in range(3):
            m.boite(L * i / 3, L * (i + 1) / 3, -.2, .2, 0, max(H(i / 3), H((i + 1) / 3)))


def pilier(m, x, y, z0, z1, bras=(), w=.85):
    """Poteau tourné sur dé de pierre, bras de force. bras = [(dx, dy)]."""
    m.biseau("StoneB", (x, y, z0 + .45), (1.5, 1.5, .9), .12), m.poutre("Wood", (x, y, z0 + .8), (x, y, z1), w, g=.03)
    m.biseau("Wood", (x, y, z0 + 1.2), (1.15, 1.15, .4), .1), m.boite(x - .5, x + .5, y - .5, y + .5, z0, z1)
    for dx, dy in bras:
        m.poutre("Wood", (x, y, z1 - 3.4), (x + dx, y + dy, z1 - .3), .5, arc=-.3)


def selle(m, x, y, z, rz=0.0, cle="Cuir", tapis="AccentB", e=1.0):
    """Selle sur son tapis, étriers pendants ; à cheval sur une barre le long de x."""
    with m.a(x, y, z, rz, e=e):
        def nappe(c, X, r, d, ep, na=8, creux=0.0, amp=104):
            P = []
            for i, (q, k) in enumerate(X):
                for j in range(na + 1):
                    a = math.radians(lerp(-amp, amp, j / na))
                    P.append((q, (r + d) * k * math.sin(a), (r + d) * math.cos(a) * (1 if abs(a) < 1.57 else 3.0) + creux * abs(math.cos(a)) * (abs(i - (len(X) - 1) / 2) / ((len(X) - 1) / 2)) ** 2.2))
            m.toile(c, P, [(i * (na + 1) + j, (i + 1) * (na + 1) + j, (i + 1) * (na + 1) + j + 1, i * (na + 1) + j + 1) for i in range(len(X) - 1) for j in range(na)], ep)
        nappe(tapis, [(-1.35, 1.0), (1.35, 1.0)], .6, .0, .08, 6, 0, 112)
        nappe(cle, [(-1.05, .8), (-.75, .96), (-.25, 1), (.3, 1), (.75, .92), (1.0, .7)], .6, .14, .16, 6, .52, 100)
        for s in (-1, 1):
            m.poutre(cle, (.15, s * .72, .5), (.2, s * .86, -.75), .22, .07), m.anneau("Trim", (.2, s * .88, -1.0), .24, .05, 8, 3, "X")
        m.tour("Laiton", [(.12, 0), (.16, .12), (.05, .26)], 6, .98, 0, 1.2)


def bride(m, x, y, z, rz=0.0, cle="Cuir", grelots=False):
    """Bride pendue à sa patère (mur derrière, en +Y)."""
    with m.a(x, y, z, rz):
        m.poutre("Wood", (0, 0, 0), (0, -.5, .1), .2)
        m.tube(cle, [(0, -.35, .1), (-.42, -.25, -.7), (-.38, -.22, -1.7), (-.1, -.25, -2.3), (.3, -.22, -1.75), (.42, -.25, -.7), (0, -.35, .1)], .07, 3), m.tube(cle, [(-.42, -.24, -.75), (0, -.34, -.95), (.42, -.24, -.75)], .06, 3)
        for s in (-1, 1):
            m.anneau("Laiton", (s * .38, -.28, -1.75), .14, .04, 6, 3, "Y")
        m.tube(cle, [(.38, -.25, -1.8), (.7, -.2, -2.9), (.15, -.25, -3.3), (-.3, -.22, -2.6), (-.38, -.25, -1.8)], .05, 3)
        for i in range(5 if grelots else 0):
            m.tour("Laiton", [(.03, -.12), (.12, 0), (.03, .12)], 5, lerp(-.36, .36, i / 4), -.34, -.92 - .12 * math.sin(math.pi * i / 4))


def collier(m, x, y, z, rz=0.0, cle="Cuir"):
    """Collier d'attelage rembourré et ses attelles de bois."""
    with m.a(x, y, z, rz):
        P = [(1.0 * math.sin(t) * (1 + .12 * math.cos(t)), 0, 1.45 * math.cos(t)) for t in [TAU * i / 14 for i in range(15)]]
        m.tube(cle, P, .27, 6, False), m.poutre("Wood", (0, .3, 1.4), (0, .3, 1.9), .22)
        for s in (-1, 1):
            m.tube("WoodB", [(s * .25, -.22, 1.75), (s * 1.02, -.24, .55), (s * 1.05, -.24, -.5), (s * .3, -.22, -1.5)], .11, 4), m.tour("Laiton", [(.05, 0), (.14, .14), (.04, .28)], 6, s * .25, -.22, 1.75)


def litiere(m, x0, x1, y0, y1, z=0.0):
    """Paille de litière : nappe bombée, plus haute contre les murs."""
    nx, ny, P = 5, 4, []
    for j in range(ny + 1):
        for i in range(nx + 1):
            u, v = i / nx, j / ny
            P.append((lerp(x0, x1, u), lerp(y0, y1, v), z + .1 + .5 * max(0, u - .55) ** 1.2 + .3 * abs(2 * v - 1) ** 4 + m.u(0, .13)))
    m.toile("Paille", P, [(j * (nx + 1) + i, j * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i) for j in range(ny) for i in range(nx)], .1)
    for _ in range(15):
        m.feuille("Paille", (m.u(x0, x1), m.u(y0, y1), z + .22), (m.u(-1, 1), m.u(-1, 1), m.u(.05, .35)), (0, 0, 1), m.u(.7, 1.4), .13)


def embleme(m, x, y, z, rz, i):
    """Écusson peint d'une stalle : étoile, lune, soleil, trèfle."""
    with m.a(x, y, z, rz):
        m.cyl("Wood", (0, .02, 0), (0, -.14, 0), .78, n=10), m.cyl(("AccentB", "Bleu", "Accent", "Vert")[i], (0, -.1, 0), (0, -.2, 0), .66, n=10)
        if i == 0:
            m.prisme("Papier", [(.5 * k * math.sin(TAU * q / 10), .5 * k * math.cos(TAU * q / 10)) for q, k in ((q, 1 if q % 2 == 0 else .42) for q in range(10))][::-1], -.28, -.18)
        elif i == 1:
            A = [math.radians(lerp(55, 305, q / 8)) for q in range(9)]
            m.prisme("Papier", [(.48 * math.cos(a), .48 * math.sin(a)) for a in A] + [(.17 + .36 * math.cos(a), .36 * math.sin(a)) for a in A[7:0:-1]], -.28, -.18)
        elif i == 2:
            m.cyl("Laiton", (0, -.18, 0), (0, -.3, 0), .26, n=9)
            for q in range(8):
                a = TAU * q / 8
                m.poutre("Laiton", (.32 * math.cos(a), -.23, .32 * math.sin(a)), (.54 * math.cos(a), -.23, .54 * math.sin(a)), .1)
        else:
            for a in (90, 210, 330):
                m.cyl("Papier", (.22 * math.cos(math.radians(a)), -.18, .22 * math.sin(math.radians(a)) + .06), (.22 * math.cos(math.radians(a)), -.28, .22 * math.sin(math.radians(a)) + .06), .21, n=8)
            m.poutre("Papier", (0, -.23, 0), (.1, -.23, -.5), .08)


def fourche(m, a, b, dents=3):
    """Fourche à foin, de a (bas) à b (haut, dents)."""
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    s = Vector((0, 0, 1)).cross(d).normalized()
    m.poutre("WoodB", tuple(a), tuple(b), .16), m.poutre("Trim", tuple(b - s * .4), tuple(b + s * .4), .12)
    for i in range(dents):
        q = lerp(-.4, .4, i / (dents - 1))
        m.poutre("Trim", tuple(b + s * q), tuple(b + s * q * 1.1 + d * 1.3), .09, fin=.4)


# ================================================================================================= l'écurie
@modele("ecurie_passeur_interieur", "Écurie du passeur : quatre stalles à écusson (étoile, lune, soleil, trèfle), sellerie et table des routes, réserve d'avoine, escalier de meunier, fenil avec son treuil et la couchette du passeur. À montrer de près.",
        dict(Accent=(196, 134, 48), AccentB=(52, 110, 116), WoodB=(166, 126, 82), Bleu=(84, 100, 150), Vert=((108, 142, 84), "Divers"), Cuir=((138, 82, 48), "Divers"), CuirB=((92, 56, 38), "Divers"), **TEINTES), "passeur", True, 4)
def ecurie_int(m):
    _ecurie_def(m)
    x0, x1, y0, y1, Z, F = -11.3, 11.3, -5.8, 12.8, .6, 4.9
    YR = (y0, 1.0, 6.8, y1)
    # sol : dalles usées dans l'allée, terre battue sous les stalles
    m.bx("Terre", x0, y0, .48, x1 - x0, y1 - y0, .06)
    for j in range(8):
        for i in range(4):
            m.bc("StoneB", lerp(-F, F, (i + .5) / 4), lerp(y0 - .2, y1, (j + .5) / 8), .5 + m.u(-.03, .03), 2 * F / 4 - .1, (y1 - y0) / 8 - .1, .22, m.u(-1.6, 1.6), .04)
    # fenêtres et volets vus du dedans
    for c, st in (("E", ((3.9, 7.1), (10.0, 13.2), (16.0, 19.2))), ("O", ((1.8, 5.0), (8.0, 11.2), (15.0, 18.0)))):
        with cote(m, c, EX0, EX1, EY0, EY1):
            for i, (a, b) in enumerate(st):
                if c == "O" and i:
                    cadre(m, a, b, 4.9, 8.4, 1.2)
                else:
                    for p, q in (((a, 4.9), (b, 4.9)), ((a, 8.4), (b, 8.4)), ((a, 4.9), (a, 8.4)), ((b, 4.9), (b, 8.4))):
                        m.poutre("Wood", (p[0], 1.2, p[1]), (q[0], 1.2, q[1]), .3, .42, haut=(0, 0, 1) if p[1] == q[1] else (1, 0, 0))
    with cote(m, "S", EX0, EX1, EY0, EY1):
        for a in (0, 20.1):
            cadre(m, a + 1.2, a + 3.9, 5.2, 8.2, 1.2)
    # charpente : deux fermes, pannes
    sous = lambda x, y: hf_ecurie(x, y) - 1.75
    for y in YR[1:3]:
        for s in (-1, 1):
            pilier(m, s * F, y, .5, 17.6, [(-s * 3.2, 0)])
            m.poutre("Wood", (s * F, y, 9.9), (s * 11.4, y, 9.6), .6, .8, g=.02)
            for a, b in ((11.4, 7.4), (7.4, 3.6), (3.6, .0)):
                m.poutre("Wood", (s * a, y, sous(a, y) - .32), (s * b, y, sous(b, y) - .32), .6, .7)
                m.col_rampe((s * a, y, sous(a, y) - .32), (s * b, y, sous(b, y) - .32), .6, .7)
        m.poutre("Wood", (-F - .6, y, 17.4), (F + .6, y, 17.4), .8, 1.0, g=.03), m.poutre("Wood", (0, y, 17.6), (0, y, sous(0, y) - .4), .65), m.boite(-F, F, y - .4, y + .4, 16.9, 17.9)
        for s in (-1, 1):
            m.poutre("Wood", (s * .2, y, 19.2), (s * 2.6, y, sous(2.6, y) - .5), .42)
    for s in (-1, 1):
        for x in (2.6, 6.0, 9.2):
            P = [(s * x, y, sous(x, y) - .12) for y in (y0, .2, 6.4, y1)]
            for a, b in zip(P, P[1:]):
                m.poutre("Wood", a, b, .4, .5)
                m.col_rampe(a, b, .4, .5)
    # ------------------------------------------------ fenil avant
    m.plafond(-8.4, 8.4, y0, YR[1], EZ, 2.4, trou=(-4.5, -.9, -1.5, 1.0)), m.poutre("Wood", (-F, YR[1], EZ - 1.1), (F, YR[1], EZ - 1.1), .8, 1.1, g=.03)
    m.escalier((-2.7, 9.2, Z), (-2.7, -1.5, EZ), 3.4, rampe=(-1,))
    m.col_rampe((-1.1, 9.2, 4.0), (-1.1, -1.5, EZ + 3.4), .3, 2.6)
    m.garde_corps((-.8, 1.0), (8.3, 1.0), 3.3, EZ, croix=True), m.garde_corps((-4.6, -1.5), (-4.6, 1.0), 3.3, EZ), m.garde_corps((-.8, -1.5), (-.8, 1.0), 3.3, EZ)
    with m.a(0, 0, EZ):
        tas_foin(m, -6.0, -3.4, 0, 2.4, 2.5, 3.0, 10, 34), tas_foin(m, -7.0, -.6, 0, 1.6, 1.8, 1.6, 0, 14), m.boite(-8.2, -4.4, -5.6, 1, 0, 2)
        botte_foin(m, -3.0, -4.9, .92, 4, 1.05), m.boite(-4.5, -1.5, -5.7, -4, 0, 1.8)
        with m.a(5.3, -3.6, 0, 90):                                              # couchette du passeur
            m.bc("WoodB", 0, 0, .3, 6.4, 3.0, .5, g=.03), m.biseau("Paille", (0, 0, .8), (6.1, 2.8, .6), .2), m.biseau("Cloth", (2.3, 0, 1.2), (1.2, 2.2, .45), .16), m.biseau("AccentB", (-.9, 0, 1.12), (4.2, 3.0, .32), .12), m.biseau("Accent", (.9, 0, 1.2), (.7, 3.06, .3), .1)
            m.boite(-3.2, 3.2, -1.5, 1.5, 0, 1.2)
        m.coffre(4.0, .0, 0, 0, (2.6, 1.4, 1.4)), chandelle(m, 3.4, 0, 1.65), pichet(m, 4.6, .05, 1.65, .5, "Bleu"), m.sac(6.4, .0, 0, .7)
        fourche(m, (2.4, -5.2, 0), (2.2, -5.6, 5.0)), m.anneau("Paille", (-1.0, -5.5, .2), .62, .13, 10, 4), m.anneau("Paille", (-1.0, -5.5, .42), .55, .13, 10, 4)
    m.lampe(1.4, -2.0, 20.6, 1.1, 2.2, 26, 1.9)
    # chat roulé dans le foin
    with m.a(-5.6, -1.9, EZ + 2.35, 30):
        m.tour("Laiton", [(.3, 0), (.62, .2), (.55, .45), (.2, .6)], 9), m.tour("Laiton", [(.1, 0), (.27, .18), (.24, .36), (.06, .48)], 7, .52, -.2, .22), m.tube("Laiton", [(-.4, .35, .2), (.1, .62, .18), (.6, .35, .2), (.72, -.1, .18)], .1, 5)
        for s in (-1, 1):
            m.poutre("Laiton", (.55 + s * .12, -.2, .6), (.57 + s * .15, -.2, .82), .13, fin=.2)
    # ------------------------------------------------ stalles
    def stalle(i, s, ya, yb, pa, pb, ouvre):
        """s = côté, pa..pb = portillon le long de l'allée."""
        X = s * F
        litiere(m, min(X + s * .5, s * 11.2), max(X + s * .5, s * 11.2), ya + .3, yb - .3, Z)
        for a, b in ((ya, pa), (pb, yb)):
            if b - a > .6:
                cloison(m, (X, a), (X, b), 4.6, 4.6, Z, "WoodB", .9)
        for y in (pa, pb):
            if abs(y - ya) > .3 and abs(y - yb) > .3:
                m.poutre("Wood", (X, y, .5), (X, y, 6.2), .55, g=.02), m.tour("Wood", [(.2, 0), (.42, .25), (.3, .6), (.05, .75)], 7, X, y, 6.2), m.boite(X - .3, X + .3, y - .3, y + .3, .5, 6.5)
        w = pb - pa - .5
        with m.a(X, pa + .25, Z + .3, 90 + ouvre):                               # portillon : cadre, écharpe, planches
            for k in range(4):
                m.bc("Accent", w * (k + .5) / 4, 0, 1.9, w / 4 - .04, .2, 3.7)
            for z in (.4, 2.0, 3.6):
                m.bc("Wood", w / 2, 0, z, w, .42, .4)
            m.poutre("Wood", (.2, 0, .5), (w - .2, 0, 3.5), .4, .36, haut=(0, 1, 0))
            m.boite(0, w, -.2, .2, 0, 3.9)
            embleme(m, w / 2, -.2, 2.35, 0, i)
        # mangeoire garnie sous la fenêtre, seau, longe
        yc = (ya + yb) / 2
        with m.a(s * 11.25, yc, Z, -90 * s):
            m.hexa("WoodB", [(-2.2, -1.0, 2.0), (2.2, -1.0, 2.0), (2.2, 0, 2.0), (-2.2, 0, 2.0)], [(-2.3, -1.55, 3.6), (2.3, -1.55, 3.6), (2.3, 0, 3.6), (-2.3, 0, 3.6)]), m.poutre("Wood", (-2.4, -1.5, 3.6), (2.4, -1.5, 3.6), .3)
            tas_foin(m, 0, -.75, 3.5, 2.0, .7, .75, 0, 14, n=9), m.boite(-2.4, 2.4, -1.7, 0, 1.6, 4)
            for q in (-1.9, 1.9):
                m.poutre("Wood", (q, -.8, 0), (q, -.8, 2.1), .32)
            m.anneau("Trim", (-2.8, -.25, 4.6), .24, .06, 8, 3, "Y"), m.tube("Paille", [(-2.8, -.35, 4.4), (-2.9, -.5, 3.0), (-2.7, -.6, 1.4), (-2.4, -1.3, .4)], .07, 4)
        m.point(f"stalle_{i + 1}", s * 7.9, yc, Z)
    for i, (pa, pb) in enumerate(((-2.2, .7), (1.5, 4.6), (8.6, 11.8))):
        stalle(i, 1, YR[i], YR[i + 1], pa, pb, 0 if i else 0)
        if i < 2:
            cloison(m, (F, YR[i + 1]), (11.3, YR[i + 1]), 4.8, 7.4, Z)
    stalle(3, -1, YR[2], y1, 9.4, 12.5, 78)
    cloison(m, (-F, YR[2]), (-11.3, YR[2]), 4.8, 7.4, Z), cloison(m, (-F, YR[1]), (-11.3, YR[1]), 8.2, 8.2, Z)
    # couvertures et licols sur les cloisons
    for x, y, z, c in ((7.6, 1.0, 6.1, "AccentB"), (7.4, 6.8, 6.05, "Accent")):
        with m.a(x, y, z + Z):
            P = [(q, .34 * k[0], k[1]) for q in (-1.1, 0, 1.1) for k in ((-1, -2.0 + .1 * q), (-1, -.4), (-.6, .1), (.6, .1), (1, -.4), (1, -1.7))]
            m.toile(c, P, [(i * 6 + j, (i + 1) * 6 + j, (i + 1) * 6 + j + 1, i * 6 + j + 1) for i in range(2) for j in range(5)], .1)
    for y in (1.0, 6.8):
        with m.a(F - .45, y, 7.4, -90):
            bride(m, 0, 0, 0, 0, "Cuir", y > 5)
    # fenil bas au-dessus des stalles : le foin déborde
    for y in (-3.6, .9, 4.0, 6.9, 10.2):
        m.poutre("Wood", (F, y, 9.9), (11.3, y, 9.8), .45, .6)
    m.bx("Sol", F - .3, y0, 10.2, 11.3 - F + .1, y1 - y0, .3), m.boite(F - .3, 11.3, y0, y1, 9.9, 10.5)
    for x, y, a, b, h in ((7.4, 3.6, 2.7, 2.6, 3.7), (7.5, 8.6, 2.8, 2.9, 4.4), (7.0, 11.4, 2.2, 1.5, 3.4)):
        tas_foin(m, x, y, 10.4, a, b, h, m.u(-15, 15), 26), m.boite(x - a * .8, x + a * .7, y - b * .8, y + b * .8, 10.4, 10.4 + h * .7)
    for i in range(16):
        m.feuille("Paille", (F - .35, m.u(1.6, 12.4), 10.45), (-1, m.u(-.6, .6), m.u(-1.4, .2)), (0, .3, 1), m.u(.8, 1.7), .14)
    # ------------------------------------------------ réserve d'avoine (gauche, milieu)
    with m.a(-8.2, 3.9, Z):
        m.bc("WoodB", -1.9, 0, 1.2, 2.2, 4.2, 2.4, g=.03), m.bc("Wood", -1.9, 0, .15, 2.4, 4.4, .3), m.hexa("WoodB", [(-3.0, -2.2, 2.4), (-2.8, -2.2, 2.4), (-2.8, 2.2, 2.4), (-3.0, 2.2, 2.4)], [(-3.0, -2.2, 4.4), (-2.8, -2.2, 4.4), (-2.8, 2.2, 4.4), (-3.0, 2.2, 4.4)])
        m.biseau("Croute", (-1.85, 0, 2.38), (1.8, 3.8, .24), .1), m.tour("WoodB", [(.32, 0), (.38, .5), (.32, .5), (.28, .1)], 8, -1.7, .7, 2.5), m.boite(-3.1, -.8, -2.2, 2.2, 0, 2.6)
        for x, y, e in ((.6, 1.7, 1.0), (1.9, 1.9, .9), (.9, -1.9, 1.0)):
            m.sac(x, y, 0, e, "Croute" if x == .9 else None)
        m.tonneau(2.2, -1.9, 0, .8, 2.0, plein=None)
        fourche(m, (-.2, -2.3, 0), (-.3, -2.62, 5.4)), m.poutre("WoodB", (.6, -2.2, 0), (.55, -2.6, 5.0), .15), m.tour("Paille", [(.15, 0), (.5, -.9), (.55, -1.3)][::-1], 7, .55, -2.6, 6.2)
    m.pendus(-8.2, 3.9, 9.2, 4.4, "herbes", 3), m.poutre("Wood", (-F, 3.9, 9.4), (-11.3, 3.9, 9.3), .5, .6)
    # ------------------------------------------------ sellerie et table des routes
    cloison(m, (-F, y0), (-F, -2.7), 4.4, 4.4, Z)
    m.poutre("Wood", (-F, -2.6, .5), (-F, -2.6, 9.6), .6), m.boite(-F - .3, -F + .3, -2.9, -2.3, .5, 9.6), m.poutre("Wood", (-F, y0, 9.6), (-F, 1, 9.6), .6, .8)
    with m.a(-8.1, .72, Z):                                                      # mur aux selles
        for x, z, c, t in ((-1.8, 2.4, "Cuir", "AccentB"), (1.4, 2.4, "CuirB", "Accent"), (-1.8, 5.5, "CuirB", "Bleu"), (1.4, 5.5, "Cuir", "Vert")):
            with m.a(x, -1.25, z - .3, 90):
                m.poutre("Wood", (1.3, 0, .3), (-1.3, 0, .3), .3), selle(m, 0, 0, .05, 180, c, t, .86)
            m.poutre("Wood", (x, .1, z - 1.6), (x, -1.6, z - .1), .24), m.boite(x - .9, x + .9, -2.3, 0, z - 1, z + .9)
        bride(m, -.2, -.1, 7.4), bride(m, 2.9, -.1, 7.4, 0, "CuirB", True), bride(m, -3.0, -.1, 6.4, 0, "CuirB")
    with m.a(-11.25, -2.5, Z, 90):                                               # table des routes, sous la fenêtre
        m.table(0, -1.2, 4.6, 2.2, 0, 3.0), m.bc("Papier", -.2, -1.2, 3.03, 2.9, 1.7, .05, 3)
        for a, b in (((-1.4, -1.7), (-.4, -1.0)), ((-.4, -1.0), (.5, -1.5)), ((-.4, -1.0), (.2, -.6)), ((.5, -1.5), (1.0, -.8))):
            m.poutre("AccentB", (*a, 3.07), (*b, 3.07), .07, .03)
        for x, y, c in ((-1.4, -1.7, "Fleur"), (-.4, -1.0, "Laiton"), (.5, -1.5, "Fleur"), (.2, -.6, "Fleur"), (1.0, -.8, "Fleur")):
            m.cyl(c, (x, y, 3.05), (x, y, 3.24), .09, .05, 5)
        chandelle(m, 1.8, -.6, 3.0), m.bc("Cuir", 1.75, -1.6, 3.12, .8, 1.0, .24, 12), m.bc("Papier", 1.75, -1.6, 3.2, .7, .9, .16, 12), m.bol(-1.9, -.7, 3.0, .28), m.tour("Bronze", [(.34, 0), (.3, .18), (.16, .42), (.05, .5)], 8, -1.9, -1.7, 3.0)
    m.tabouret(-7.6, -2.6, Z)
    with cote(m, "S", EX0, EX1, EY0, EY1):                                       # carte des routes et clefs, sur le mur de façade
        with m.a(5.5, 1.2, 0, 180):
            m.bc("Wood", 0, -.1, 6.2, 2.9, .16, 3.5), m.bc("Papier", 0, -.2, 6.2, 2.6, .08, 3.2)
            for a, b in (((-1.0, 5.0), (-.3, 5.9)), ((-.3, 5.9), (.6, 6.2)), ((-.3, 5.9), (-.6, 7.1)), ((.6, 6.2), (.9, 7.3)), ((.6, 6.2), (.8, 5.2))):
                m.poutre("AccentB", (a[0], -.26, a[1]), (b[0], -.26, b[1]), .09, .05)
            for x, z in ((-1.0, 5.0), (-.3, 5.9), (.6, 6.2), (-.6, 7.1), (.9, 7.3), (.8, 5.2)):
                m.cyl("Fleur", (x, -.22, z), (x, -.34, z), .12, n=6)
    collier(m, -F + .42, -4.2, 7.4, 90)
    # brosses, fers, seau à l'entrée des stalles
    with m.a(-F + .42, 1.0, Z, 90):
        for i in range(3):
            fer(m, "Trim", (-.0, -.42 - .02 * i, 3.0 + i * 1.05), .3, .1, n=8)
    m.seau(3.6, 7.6, Z)
    for x, y, z in ((1.7, 3.6, 17.0), (1.7, 10.6, 19.4)):
        m.lampe(x, y, z, 1.25, 4.6, 30, 2.2)
    m.lampe(-7.9, -2.4, 9.8, 1.0, 1.4, 20, 1.7), m.lampe(8.2, 9.8, 9.8, .9, 1.2, 18, 1.3), m.lampe(-8.2, 9.8, 9.6, .9, 1.2, 18, 1.3)
    m.a_poser = [dict(type="cheval", point=f"stalle_{i + 1}", longueur_max=6.5, hauteur_max=8, tete="vers la fenêtre ou vers l'allée") for i in range(4)]
    m.point("passeur_sellerie", -8.0, -2.0, Z), m.point("carte_des_routes", -7.0, -4.2, Z), m.point("allee", 1.6, 2, Z), m.point("escalier_bas", -2.7, 11.0, Z), m.point("fenil", 1.4, -2.6, EZ), m.point("couchette", 3.0, -3.6, EZ)


# ================================================================================================= poste de garde
@modele("poste_de_garde_interieur", "Poste de garde : salle avec table de garde, couchettes, âtre et râteliers ; armurerie au pied de la tour ; escalier à cinq volées jusqu'au guet. À montrer de près.",
        dict(Accent=(62, 92, 140), AccentB=(172, 62, 48), WoodB=(160, 120, 80), Cuir=((138, 82, 48), "Divers"), **TEINTES), "garde", True, 4)
def poste_int(m):
    # planchers
    lames(m, TX1, GX1 - 1.2, GY0 + 1.2, GY1 - 1.2, .48, 12), lames(m, TX0 + 1.2, TX1, TY0 + 1.2, TY1 - 1.2, .48, 8)
    # ------------------------------------------------ escalier de la tour : cinq volées, paliers aux deux bouts
    xo, xe, y0, y1, ym = -11.6, -7.4, TY0 + 1.2, TY1 - 1.2, .75
    h = (PZ - .6) / 5
    for i in range(5):
        z0, z1 = .6 + i * h, .6 + (i + 1) * h
        yc = (ym + y1) / 2 if i % 2 == 0 else (y0 + ym) / 2
        a, b = ((xe, yc, z0), (xo, yc, z1)) if i % 2 == 0 else ((xo, yc, z0), (xe, yc, z1))
        m.escalier(a, b, 3.6, rampe=())
        if i < 4:
            px0, px1 = (TX0 + 1.2, xo) if i % 2 == 0 else (xe, TX1 - 1.2)
            m.bx("WoodB", px0, y0, z1 - .4, px1 - px0, y1 - y0, .4), m.boite(px0, px1, y0, y1, z1 - .4, z1)
            x = xo - .15 if i % 2 == 0 else xe + .15
            m.poutre("Wood", (x, y0, z1 - .55), (x, y1, z1 - .55), .4, .5)
    m.bx("WoodB", TX0 + 1.2, y0, PZ - .45, xo - TX0 - 1.2, y1 - y0, .45), m.boite(TX0 + 1.2, xo, y0, y1, PZ - .45, PZ)
    # armurerie sous l'escalier
    for i in range(5):
        x = -12.6 + i * .55
        m.poutre("Wood", (x, y0 + .9, .6), (x, y0 + .3, 7.0), .14), m.cyl("Trim", (x, y0 + .3, 7.0), (x, y0 + .24, 7.9), .22, .02, 5)
    m.poutre("Wood", (-12.9, y0 + .5, 4.4), (-10.0, y0 + .5, 4.4), .25), m.boite(-12.9, -10.0, y0, y0 + 1.1, .6, 6)
    for i, x in enumerate((-9.4, -7.4)):
        m.cyl("AccentB" if i else "Accent", (x, y0 + .05, 3.4), (x, y0 + .35, 3.4), 1.0, n=10), m.cyl("Trim", (x, y0 + .35, 3.4), (x, y0 + .55, 3.4), .3, .15, 8)
    m.coffre(-12.4, 2.6, .6, 90, (2.6, 1.5, 1.6)), m.tonneau(-12.5, .1, .6, .8, 2.2)
    m.lampe(-9.4, .8, 6.4, .8, 1.0, 18, 1.2)
    # ------------------------------------------------ salle de garde
    m.bc("WoodB", 8.6, 0, 3.4, 5.2, 2.8, .3, g=.03), m.boite(6.0, 11.2, -1.4, 1.4, .5, 3.55)
    for sx in (-2.2, 2.2):
        for sy in (-1.0, 1.0):
            m.poutre("Wood", (8.6 + sx, sy, .5), (8.6 + sx, sy, 3.3), .35)
    m.banc(8.6, -2.5, 4.6, 0, z=.55), m.banc(8.6, 2.5, 4.6, 0, z=.55)
    chandelle(m, 7.4, .2, 3.55), pichet(m, 9.8, -.3, 3.55, .5, "Bleu"), m.miche(8.8, .5, 3.55, .5)
    for i in range(5):
        m.bc("Papier", 8.0 + m.u(-.5, 1.4), -.6 + m.u(-.3, .3), 3.58, .45, .65, .03, m.u(-40, 40))
    for z in (.9, 4.4):                                                          # couchettes superposées, contre le pignon
        m.bc("WoodB", 12.3, 4.4, z, 2.8, 6.0, .45, g=.03), m.biseau("Paille", (12.3, 4.4, z + .5), (2.6, 5.8, .55), .18), m.biseau("Cloth", (12.3, 6.6, z + .9), (2.0, 1.1, .4), .15)
        m.biseau("Accent", (12.3, 3.4, z + .88), (2.82, 3.6, .25), .1), m.boite(10.9, 13.7, 1.4, 7.4, z - .2, z + .8)
    for x in (11.0, 13.6):
        for y in (1.55, 7.25):
            m.poutre("Wood", (x, y, .5), (x, y, 6.6), .35)
    # âtre contre le mur du fond
    for s in (-1, 1):
        m.biseau("StoneB", (8.0 + s * 2.0, 7.1, 2.4), (1.0, 1.4, 3.8), .12), m.boite(8.0 + s * 2.0 - .5, 8.0 + s * 2.0 + .5, 6.4, 7.8, .5, 4.3)
    m.biseau("StoneB", (8.0, 7.0, 4.7), (5.6, 1.8, .8), .14), m.boite(5.2, 10.8, 6.1, 7.8, 4.3, 5.1)
    m.bx("Charbon", 6.6, 7.6, .5, 2.8, .2, 3.8), m.bx("StoneB", 5.6, 6.0, .5, 4.8, 1.8, .2)
    for r in (-24, 24):
        m.cyl("Wood", (7.0, 6.9 + r * .008, .95), (9.0, 6.9 - r * .008, .95), .24, n=6)
    m.tour("Glow", [(.6, 0), (.45, .7), (.04, 1.6)], 7, 8.0, 6.9, 1.0)
    m.lumiere(8.0, 6.0, 2.4, 20, 1.5, (255, 140, 70))
    # râtelier de lances et boucliers
    for i in range(5):
        x = -2.8 + i * .7
        m.poutre("Wood", (x, 6.9, .6), (x, 7.6, 7.4), .15), m.cyl("Trim", (x, 7.6, 7.4), (x, 7.66, 8.3), .24, .02, 5)
    m.poutre("Wood", (-3.3, 7.3, 4.6), (.5, 7.3, 4.6), .28), m.boite(-3.3, .5, 6.8, 7.8, .5, 7)
    for i, x in enumerate((2.0, 4.2)):
        m.cyl("Accent" if i else "AccentB", (x, 7.8, 6.6), (x, 7.45, 6.6), 1.0, n=10), m.cyl("Trim", (x, 7.45, 6.6), (x, 7.25, 6.6), .3, .15, 8)
    tapis_use(m, 4.1, .2, 3.6, 6.0, 0)
    # plafond : solives
    for x in (-1.5, 3.0, 7.5, 12.0):
        m.poutre("Wood", (x, GY0 + 1.2, GH - .3), (x, GY1 - 1.2, GH - .3), .6, .7)
        m.boite(x - .3, x + .3, GY0 + 1.2, GY1 - 1.2, GH - .65, GH + .05)
    m.lampe(5.0, .5, 9.2, 1.0, 1.4, 24, 1.7)
    m.point("garde_table", 8.6, -4.4, .6), m.point("sergent", 1.0, 3.0, .6), m.point("armurerie", -7.0, -1.2, .6)
