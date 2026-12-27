"""Archives Ensablées : escaliers en vis carrée, arène, et mobilier de chaque salle (une fonction par lieu)."""
from archives_base import *  # noqa: F401,F403
from archives_base import P, D, Matrix, Vector, TAU, bat, math, piece, plan, random, zlib
import archives_base as B
import archives_coques as C
from archives_puits import RP, DA, secteur, pol
import archives_mobilier  # noqa: F401
import archives_heros  # noqa: F401

SALLE = {}


def salle(s):
    def deco(f):
        SALLE[s] = f
        return f
    return deco


class Lieu:
    """Pose en coordonnées de la salle (centre à 0, 0) et garde la liste des places prises."""

    def __init__(self, s):
        self.s = s
        self.cx, self.cy = plan.centre(s)
        x0, y0, x1, y1 = plan.rect(s)
        self.W, self.L, self.z, self.H = (x1 - x0) / 2, (y1 - y0) / 2, plan.sol(s), plan.haut(s)
        self.rng = random.Random(zlib.crc32(("m" + s).encode()))
        self.pris, self.portes = [], []
        for (cote, c), (z, genre) in C.portes_de(s).items():
            if abs(z - self.z) > 1:
                continue
            x, y = {"N": (c * 80 - self.cx, self.L), "S": (c * 80 - self.cx, -self.L), "E": (self.W, c * 80 - self.cy), "O": (-self.W, c * 80 - self.cy)}[cote]
            self.portes.append((x, y, cote))
            ax, ay = {"N": (0, -1), "S": (0, 1), "E": (-1, 0), "O": (1, 0)}[cote]
            for d in range(0, 100, 12):
                self.pris.append((x + ax * d, y + ay * d, 17 if d < 60 else 12))
        c0, r0, c1, r1 = plan.SALLES[s][2]
        d = C.R.get(s, {})
        if d.get("plafond") == "eventail" and d.get("piliers", True) is not False:
            nx, ny = C.NOEUDS[c1 - c0 + 1], C.NOEUDS[r1 - r0 + 1]
            for a in {q for q in nx if q not in (None, 0, len(nx))}:
                for b in {q for q in ny if q not in (None, 0, len(ny))}:
                    if d.get("piliers", True) is True or (a, b) in d["piliers"]:
                        self.pris.append((a * 80 - self.W, b * 80 - self.L, 13))
        for al in plan.AILES:
            if al[3] == s:
                self.pris += [(x, y, 26) for x, y, _ in al[4]]
        for sa, _, _, pts in plan.DONJON:
            if sa == s:
                self.pris += [(x, y, 26) for x, y, _ in pts]

    def p(self, nom, *a, x=0.0, y=0.0, z=0.0, rot=0.0, e=1.0, r=0.0):
        P(nom, *a, x=self.cx + x, y=self.cy + y, z=self.z + z, rot=rot, e=e)
        if r:
            self.pris.append((x, y, r))
        return self

    def libre(self, x, y, r):
        return abs(x) + r < self.W - 7 and abs(y) + r < self.L - 7 and all((x - a) ** 2 + (y - b) ** 2 > (r + c) ** 2 for a, b, c in self.pris)

    def semer(self, quoi, n, r, zone=None, rot=None, essais=60):
        """Pose n pièces prises tour à tour dans `quoi` (tuples (nom, args...)) là où il reste de la place."""
        fait = 0
        x0, y0, x1, y1 = zone or (-self.W, -self.L, self.W, self.L)
        for i in range(n):
            for _ in range(essais):
                x, y = self.rng.uniform(x0, x1), self.rng.uniform(y0, y1)
                if self.libre(x, y, r):
                    q = quoi[fait % len(quoi)]
                    self.p(q[0], *q[1:], x=x, y=y, rot=self.rng.uniform(0, 360) if rot is None else rot, r=r)
                    fait += 1
                    break
        return self

    def bord(self, cote, t, d):
        """(x, y, rot) d'une pièce adossée : t le long du mur, d = distance au parement ; la face -Y regarde la salle."""
        return {"N": (t, self.L - 6 - d, 0), "S": (t, -self.L + 6 + d, 180), "E": (self.W - 6 - d, t, -90), "O": (-self.W + 6 + d, t, 90)}[cote]

    def mur(self, nom, *a, c="N", t=0.0, d=4.0, r=0.0, z=0.0, e=1.0, drot=0.0):
        x, y, rot = self.bord(c, t, d)
        return self.p(nom, *a, x=x, y=y, z=z, rot=rot + drot, e=e, r=r)

    def tour(self, quoi, pas=80.0, d=5.0, r=9.0, dec=0.0, cotes="NESO", z=0.0, saute=0):
        """Suit les murs : une pièce tous les `pas`, quand la place est libre."""
        i = 0
        for c in cotes:
            l = (self.W if c in "NS" else self.L)
            n = int((2 * l - 2 * dec) / pas + .01)
            for q in range(n):
                t = -l + dec + pas * (q + .5)
                x, y, rot = self.bord(c, t, d)
                if saute and (i + 1) % saute == 0:
                    i += 1
                    continue
                if any((x - a) ** 2 + (y - b) ** 2 < (r + s_) ** 2 for a, b, s_ in self.pris):
                    continue
                k = quoi[i % len(quoi)]
                self.p(k[0], *k[1:], x=x, y=y, z=z, rot=rot, r=r)
                i += 1
        return self

    def pilastres(self, quoi, z=40.0, d=2.0, un_sur=1):
        """Accroche aux joints des cases (bannières)."""
        i = 0
        for c in "NESO":
            l = self.W if c in "NS" else self.L
            for q in range(1, int(2 * l / 80)):
                x, y, rot = self.bord(c, -l + 80 * q, d)
                if i % un_sur == 0:
                    k = quoi[(i // un_sur) % len(quoi)]
                    self.p(k[0], *k[1:], x=x, y=y, z=z, rot=rot)
                i += 1
        return self

    def anneau(self, quoi, n, R, a0=0.0, vers=90.0, r=0.0, e=1.0, z=0.0, sauf=()):
        """n pièces en cercle ; vers = 90 : la face -Y regarde le centre."""
        for i in range(n):
            if i in sauf:
                continue
            a = a0 + 360 / n * i
            k = quoi[i % len(quoi)]
            self.p(k[0], *k[1:], x=R * math.cos(math.radians(a)), y=R * math.sin(math.radians(a)), z=z, rot=a + vers - 180, r=r, e=e)
        return self

    def coins(self, r=44, h=22, lesquels="NE NO SE SO"):
        for n, sx, sy, rot in (("NE", 1, 1, 0), ("NO", -1, 1, 90), ("SO", -1, -1, 180), ("SE", 1, -1, 270)):
            if n in lesquels.split():
                self.p("dune_coin", r, h, x=sx * (self.W - 6), y=sy * (self.L - 6), rot=rot)
                self.pris.append((sx * (self.W - r * .5), sy * (self.L - r * .5), r * .62))
        return self

    def dune(self, c, t, h=14, p=30, v=0):
        x, y, rot = self.bord(c, t, 0)
        self.p("dune_mur", h, p, v, x=x, y=y, rot=rot)
        for s in (-22, 0, 22):
            a, b, _ = self.bord(c, t + s, p * .4)
            self.pris.append((a, b, p * .5))
        return self

    def cascade(self, x, y, r=3, tas=(22, 9, 0)):
        """Sable qui tombe du plafond sur son tas."""
        self.p("chute", int(self.H) + 4, r, x=x, y=y)
        self.p("tas", *tas, x=x, y=y, r=tas[0] * .95)
        return self

    def lustres(self, pts, Rr=14, L=20):
        for x, y in pts:
            self.p("lustre", Rr, L, x=x, y=y, z=self.H - L)
        return self

    def point(self, x=0.0, y=0.0, nom=None):
        bat.point(nom or plan.SALLES[self.s][0], self.cx + x, self.cy + y, self.z)


def meubler(s):
    B.COURANTE[0] = s
    if s in plan.VIS or s == "dernier_rayon":
        return
    q = Lieu(s)
    if s in SALLE:
        SALLE[s](q)
    else:
        q.point()
        print("SALLE SANS MOBILIER", s)


# --- petites pièces propres à une salle -----------------------------------
@piece("mobilier")
def lit(k, v=0):
    """Lit de camp : cadre sanglé, matelas creusé, couverture, oreiller, malle au pied."""
    for x in (-2.6, 2.6):
        bb(k, "Bois", (x, 0, 1.5), (.5, 9, .6), .1)
        for y in (-4.2, 4.2):
            tour(k, "Bois", [(.4, 0), (.3, 1.4), (.45, 2.2), (.3, 2.6), (.1, 3)], 8, TR(x, y))
    D.boite(k, "Lin", (0, 0, 2.1), (4.8, 8.6, .9), .35, 0, None, 3)
    D.boite(k, "Lin", (0, 3.2, 2.9), (3.6, 1.7, .8), .35, 0, None, 3)
    nappe(k, "TissuRouge" if v else "TissuBleu", lambda u, w: (-2.7 + 5.4 * u, -4.4 + 5.6 * w, 2.75 + .12 * math.sin(u * 9 + w * 5) - (1.2 * max(0, abs(2 * u - 1) - .85) / .15)), 12, 6, (0, 0, 1))
    k.col((0, 0, 1.6), (5.6, 9.2, 3.2))


@piece("mobilier")
def tableau_cles(k):
    """Panneau du portier : cinquante clés de cuivre à leur crochet, une place vide."""
    r = k.rng
    bb(k, "Bois", (0, 1, 10), (20, 1, 13), .2)
    D.moulure(k, "Cuivre", [(0, -.4), (.7, -.4), (.7, .4), (0, .4)], [(-10, .5, 3.6), (10, .5, 3.6)], False)
    for j in range(4):
        for i in range(12):
            if (i, j) == (7, 1):
                continue
            x, z = -9 + 1.64 * i, 15.4 - 3.1 * j
            m = TR(x, .2, z, 0, 0, r.uniform(-7, 7))
            tore(k, "Cuivre", .45, .12, 0, 10, 5, m @ TR(0, 0, 0, 0, 90))
            tube(k, "Cuivre", (0, 0, -.45), (0, 0, -2.2), .12, None, 5, m)
            bb(k, "Cuivre", (.3, 0, -1.95), (.6, .16, .5), .04, 0, m)
    k.col((0, 1, 6), (20, 1.4, 12))


@piece("mobilier")
def porte_gourdes(k):
    """Portique à gourdes de cuir, cuves et louches."""
    r = k.rng
    for x in (-8, 8):
        tour(k, "Bois", [(1.6, 0), (1.6, .8), (.5, 1.4), (.45, 12), (.9, 12.8)], 10, TR(x))
    for z in (12, 7.4):
        tube(k, "Bois", (-9, 0, z), (9, 0, z), .3, None, 7)
        for i in range(7):
            x = -6.6 + 2.2 * i
            m = TR(x, 0, z - 1, r.uniform(-30, 30))
            tube(k, "Corde", (0, 0, 1), (0, 0, -.4), .08, None, 4, m)
            tour(k, ("Cuir", "TissuRouge", "Cuir")[i % 3], [(.12, -3.2), (.75, -2.7), (.95, -1.9), (.6, -1), (.24, -.6), (.3, -.3)], 10, m @ Matrix.Diagonal((1, .6, 1, 1)))
    k.col((0, 0, 6), (18, 3, 12))


@piece("heros")
def pousse(k):
    """La seule plante verte : jeune arbre dans une vasque de faïence, terre noire, tuteur de cuivre."""
    r = k.rng
    for i, (R, h) in enumerate(((24, 1), (20, 2))):
        tour(k, "GresLisse", [(R, h - 1), (R, h - .3), (R - .4, h)], 40)
        k.col((0, 0, h - .5), (R * 1.75, R * 1.75, 1))
    tour(k, "Faience", [(12, 2), (13.4, 3), (14, 5.4), (13.4, 6), (12.6, 5.6)], 36, bouchons=False)
    disque(k, "Boue", (0, 0, 5.2), 12.9, 30)
    tube(k, "Cuivre", (2, 0, 5), (2.4, 0, 22), .22, None, 6)
    D.tube(k, "Bois", [(0, 0, 5), (.6, .3, 10), (0, 0, 15), (.4, -.2, 20), (.2, 0, 27)], lambda t: .8 - .55 * t, 9)
    b = k.bm("Vert")
    for z, n in ((13, 5), (17, 6), (21, 6), (25, 5)):
        for i in range(n):
            a = TAU * i / n + z
            q = r.uniform(4, 8) * (1.25 - (z - 13) / 26)
            e = Vector((q * math.cos(a), q * math.sin(a), z + r.uniform(1.5, 4)))
            D.tube(k, "Bois", [(0, 0, z), tuple(e * .5 + Vector((0, 0, z * .5 + .5))), tuple(e)], lambda t: .28 - .2 * t, 5)
            for _ in range(26):
                p = e + Vector((r.gauss(0, 1.7), r.gauss(0, 1.7), r.gauss(0, 1.2)))
                ax = Vector((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-.7, .4))).normalized()
                co = ax.cross(Vector((0, 0, 1))).normalized() * r.uniform(.4, .7)
                l = r.uniform(1.3, 2.3)
                for s in (1, -1):
                    face(k, "Vert", [p, p + ax * l * .5 + co, p + ax * l, p + ax * l * .5 - co], (0, 0, s))
    k.lumiere((0, 0, 34), (255, 244, 206), 60, 2.4)
    k.col((0, 0, 4), (24, 24, 6))


@piece("heros")
def vitrine_page(k):
    """Une page sous cloche de verre, sur un pupitre bas ; deux semelles d'enfant à côté."""
    tour(k, "GresLisse", [(9, 0), (9, 1), (7, 1.6), (3, 3), (2.6, 5), (4, 7), (6, 7.6), (6, 8)], 28)
    tour(k, "Cuivre", [(6.2, 8), (6.2, 8.6), (5.6, 8.8)], 28)
    m = TR(0, 0, 9.4, 0, 24)
    nappe(k, "Papier", lambda u, w: (-2.2 + 4.4 * u, -3 + 6 * w, .3 * math.sin(u * 4 + w * 3)), 8, 8, (0, 0, 1), m)
    for j in range(8):
        bb(k, "Noir", (-.2 + .2 * (j % 3), 2.2 - .6 * j, .42), (3.2 - .5 * (j % 3), .14, .06), 0, 0, m)
    tour(k, "Verre", [(5.4, 8.8), (5.4, 13), (4.6, 15.6), (2.6, 17.4), (.1, 18)], 28, bouchons=False)
    bille(k, "Cuivre", (0, 0, 18.4), .7, 10)
    for s in (-1, 1):
        nappe(k, "Cuir", lambda u, w: (s * 1.0 + 5 + (.42 + .16 * math.sin(math.pi * w)) * math.cos(TAU * u), -7 + 1.7 * w * 1 + .5 * math.sin(TAU * u), 1.3 if False else .2 + .12 * math.sin(math.pi * u)), 12, 4, (0, 0, 1), None, True)
    lampe(k, 0, -3, 15, 44, 1.6)
    k.col((0, 0, 5), (12, 12, 10))


@piece("mobilier")
def filet(k, L=40):
    """Filet de pêche pendu entre deux mâts, flotteurs de terre cuite, trous reprisés."""
    for x in (-L / 2, L / 2):
        tour(k, "Bois", [(1.2, 0), (.6, 1), (.5, 17), (.9, 18)], 9, TR(x))
        k.col((x, 0, 9), (1.4, 1.4, 18))
    f = lambda x: 16 - 4 * (1 - (2 * x / L) ** 2)
    n = 14
    for i in range(n + 1):
        for s in (1, -1):
            x0 = -L / 2 + L * i / n
            pts = []
            for j in range(6):
                x = x0 + s * 2.2 * j
                if abs(x) > L / 2:
                    break
                pts.append((x, .5 * math.sin(x * .4 + j), f(x) - 2.1 * j))
            if len(pts) > 1:
                D.tube(k, "Corde", pts, .09, 3, bouts=False)
    D.tube(k, "Corde", [(-L / 2 + L * i / 12, 0, f(-L / 2 + L * i / 12)) for i in range(13)], .22, 5)
    for i in range(9):
        x = -L / 2 + L * (i + .5) / 9
        bille(k, "Argile", (x, 0, f(x)), .7, 8)


# --- escaliers en vis carrée ----------------------------------------------
@piece("escaliers")
def vis_volee(k, run=126, drop=26):
    """Volée de 44 de large, descend vers +Y ; limon et garde-corps côté puits (+X)."""
    n = round(drop)
    g, h = run / n, drop / n
    for i in range(n):
        z, y = -h * i, g * i
        face(k, "GresLisse", [(-22, y, z), (22, y, z), (22, y + g + .15, z), (-22, y + g + .15, z)], (0, 0, 1))
        face(k, "Gres", [(-22, y + g, z), (22, y + g, z), (22, y + g, z - h), (-22, y + g, z - h)], (0, 1, 0))
        if i % 2 == 0:
            face(k, "Laiton", [(-18, y + g - .55, z + .03), (18, y + g - .55, z + .03), (18, y + g - .2, z + .03), (-18, y + g - .2, z + .03)], (0, 0, 1))
    nappe(k, "GresSombre", lambda u, v: (-22 + 44 * v, run * u, -drop * u - 4), 1, 1, (0, 0, -1))
    nappe(k, "GresLisse", lambda u, v: (22, run * u, -drop * u - 4 + 5.4 * v), 1, 1, (1, 0, 0))
    nappe(k, "GresLisse", lambda u, v: (20.4, run * u, -drop * u - .5 + 1.9 * v), 1, 1, (-1, 0, 0))
    nappe(k, "GresLisse", lambda u, v: (20.4 + 1.6 * v, run * u, -drop * u + 1.4), 1, 1, (0, 0, 1))
    nappe(k, "Faience", lambda u, v: (22.06, run * u, -drop * u - 2.8 + 2.4 * v), 6, 1, (1, 0, 0))
    m = round(run / 6)
    for i in range(m):
        t = (i + .5) / m
        tour(k, "Cuivre", [(.34, 0), (.5, .8), (.2, 1.6), (.2, 2.4), (.34, 3.2)], 6, TR(21.2, run * t, -drop * t + 1.4))
    D.tube(k, "Cuivre", [(21.2, 0, 4.8), (21.2, run, -drop + 4.8)], .5, 7)
    for i in range(4):           # corbeaux dessous
        t = (i + .5) / 4
        D.tube(k, "GresLisse", [(-22, run * t, -drop * t - 22), (-6, run * t, -drop * t - 16), (12, run * t, -drop * t - 5)], lambda q: 2.4 - 1.0 * q, 7)
    k.col_rampe((0, run, -drop), (0, 0, 0), 44, 2.5)
    k.collisions.append(commun._boite_rampe((21.2, 0, 6.6), (21.2, run, -drop + 6.6), 1.6, 9))


@piece("escaliers")
def vis_palier(k, c=44):
    """Palier d'angle carré ; épaisseur 4, consoles de cuivre."""
    h = c / 2
    face(k, "Dalle", [(-h, -h, 0), (h, -h, 0), (h, h, 0), (-h, h, 0)], (0, 0, 1))
    disque(k, "Faience", (0, 0, .07), h * .62, 28, r0=h * .5)
    disque(k, "Laiton", (0, 0, .07), h * .2, 16)
    face(k, "GresSombre", [(-h, -h, -4), (h, -h, -4), (h, h, -4), (-h, h, -4)], (0, 0, -1))
    for x, y, a in ((h, 0, 0), (0, h, 90), (-h, 0, 180), (0, -h, 270)):
        m = TR(x, y, 0, a)
        quad(k, "GresLisse", *[(0, -h, -4), (0, h, -4), (0, h, 0), (0, -h, 0)], m)
        quad(k, "Cuivre", *[(.06, -h, -2.6), (.06, h, -2.6), (.06, h, -1.4), (.06, -h, -1.4)], m)
    k.col((0, 0, -2), (c, c, 4))


@piece("escaliers")
def grappe(k, v=0):
    """Grappe suspendue dans le vide central : v 0 = lanternes-sabliers, v 1 = filet de ballots. z = 0 en haut, 90 de long."""
    r = k.rng
    if v == 0:
        tube(k, "Cuivre", (0, 0, -90), (0, 0, 0), .5, None, 7)
        for i in range(7):
            a, q = i * 2.4, 6 + 2.4 * (i % 4)
            z = -14 - 11 * i
            c = (q * math.cos(a), q * math.sin(a))
            tube(k, "Cuivre", (0, 0, z + 5), (*c, z + 5), .3, None, 6)
            tube(k, "Cuivre", (*c, z + 5), (*c, z), .18, None, 5)
            m = TR(*c, z - 6)
            tour(k, "Cuivre", [(1.6, 0), (1.9, .4), (1.4, .9)], 12, m)
            tour(k, "Ambre", [(1.2, .9), (1.4, 1.8), (.35, 3.2), (1.4, 4.6), (1.2, 5.4)], 12, m)
            tour(k, "Cuivre", [(1.4, 5.3), (1.9, 5.7), (.5, 7), (.2, 7.4)], 12, m)
        lampe(k, 0, 0, -20, 60, 1.8)
        lampe(k, 0, 0, -66, 60, 1.8)
    else:
        tube(k, "Corde", (0, 0, -62), (0, 0, 0), .5, None, 7)
        for i in range(12):
            a = TAU * i / 12
            D.tube(k, "Corde", [(0, 0, -62), (8 * math.cos(a), 8 * math.sin(a), -72), (9.4 * math.cos(a + .3), 9.4 * math.sin(a + .3), -82), (3 * math.cos(a + .5), 3 * math.sin(a + .5), -91)], .25, 4)
            D.tube(k, "Corde", [(0, 0, -62), (8 * math.cos(a), 8 * math.sin(a), -72), (9.4 * math.cos(a - .3), 9.4 * math.sin(a - .3), -82), (3 * math.cos(a - .5), 3 * math.sin(a - .5), -91)], .25, 4)
        for i in range(9):
            a, q = i * 2.3, 1.5 + 3.8 * (i % 2)
            D.boite(k, ("Lin", "TissuRouge", "BoisClair", "TissuBleu")[i % 4], (q * math.cos(a), q * math.sin(a), -87 + 2.6 * (i // 2)), (6, 5, 4.4), .7, a, None, 2)
        tour(k, "Cuivre", [(1, -30), (3, -29), (3, -27), (1, -26)], 14)
        lampe(k, 0, 0, -56, 60, 1.6)


VIS_ETAGES = ((4, 130, (46, 38)), (3, 130, (46, 38)), (2, 104, (46, 14)), (1, 78, (38,)), (0, 58, (14,)))
VIS_PIL = {130: 130, 104: 108, 78: 78, 58: 60}


def vis(s):
    """Cage de 240 x 240 : paliers d'angle, quatre volées par étage, vide central, portes au sud à chaque niveau."""
    cx, cy = plan.centre(s)
    ouest = s == "escalier_o"
    st = ["noms", "tablettes", "noms:1", "faience"] if ouest else ["brut", "claustra", "brut:1", "dunes"]
    n = 0
    zb = plan.Z[4]
    H = 500
    bat.creuser((cx, cy, zb / 2 - 2), (240, 240, -zb + 4))
    for niv, h, reste in VIS_ETAGES:
        z = plan.Z[niv]
        for cote, rot, cases in C.cotes(s):
            for i, (c, x, y) in enumerate(cases):
                if cote == "S" and i == 0:
                    P("porte", "p24", "Gres", x=x, y=y, z=z, rot=rot)
                    C.boite_mur(x, y, "S", 28, z + 29, z + h)
                else:
                    a, _, v = st[n % len(st)].partition(":")
                    P("mur_" + a, int(v or 0), x=x, y=y, z=z, rot=rot)
                    n += 1
                zz = z + 46
                for hh in reste:
                    P("haut", "arcs", hh, x=x, y=y, z=zz, rot=rot)
                    zz += hh
            for (c, x, y), (c2, x2, y2) in zip(cases, cases[1:]):
                P("pilastre", VIS_PIL[h], "g", x=(x + x2) / 2, y=(y + y2) / 2, z=z, rot=rot)
        # paliers et volées
        d = 38 if niv == 4 else 70
        if niv < 4:
            P("vis_palier", 70, x=cx - 85, y=cy - 85, z=z)
            P("garde_corps", 26, x=cx - 63, y=cy - 51, z=z)
            if niv == 0:
                P("garde_corps", 70, x=cx - 51, y=cy - 85, z=z, rot=90)
            else:
                P("garde_corps", 26, x=cx - 51, y=cy - 63, z=z, rot=90)
            ch = plan.Z[niv] - plan.Z[niv + 1]
            q = ch / 4
            for i, (x, y, rot, run) in enumerate(((-98, -50, 0, 126), (-76, 98, -90, 152), (98, 76, 180, 152), (76, -98, 90, 126))):
                P("vis_volee", run, q if q % 1 else int(q), x=cx + x, y=cy + y, z=z - q * i, rot=rot)
            for i, (x, y) in enumerate(((-98, 98), (98, 98), (98, -98))):
                P("vis_palier", 44, x=cx + x, y=cy + y, z=z - q * (i + 1))
            P("lampe_pied", x=cx - 112, y=cy - 58, z=z)
            P("jarres" if niv % 2 else "ballots", 0, x=cx + 108, y=cy + 108, z=z - 2 * q)
            P("banc", x=cx - 100, y=cy + 114, z=z - q)
            P("lampe_pied", x=cx + 113, y=cy - 113, z=z - 3 * q)
            P("grappe", 0 if ouest else 1, x=cx, y=cy, z=z - 6)
            if ch > 100:
                P("grappe", 0, x=cx + (0 if ouest else 26), y=cy + (0 if ouest else 20), z=z - 60, rot=70)
        bat.point(f"{plan.SALLES[s][0]}, niveau {niv}", cx - 85, cy - 85, z)
    # murs pleins : trois côtés d'un bloc, sud percé d'une colonne de portes
    for cote, xx, yy in (("N", cx, cy + 120), ("E", cx + 120, cy), ("O", cx - 120, cy)):
        C.boite_mur(xx, yy, cote, 240, zb - 4, zb + H)
    C.boite_mur(cx - 106, cy - 120, "S", 28, zb - 4, zb + H)
    C.boite_mur(cx + 26, cy - 120, "S", 188, zb - 4, zb + H)
    for niv, h, _ in VIS_ETAGES:      # entre une porte et le sol de la suivante, rien : linteau posé plus haut
        pass
    for i in range(3):
        for j in range(3):
            x, y = cx - 80 + 80 * i, cy - 80 + 80 * j
            P("sol", "dalle" if ouest else "brique", 0, x=x, y=y, z=zb)
            P("lanterneau" if i == j == 1 else "caissons", *((3.4,) if i == j == 1 else ("g",)), x=x, y=y, z=zb + H)
    bat.col((cx, cy, zb - 2), (240, 240, 4))
    P("bassin", 30, 0 if ouest else 1, x=cx, y=cy, z=zb)
    if ouest:
        P("compteur", "leve", x=cx, y=cy, z=zb + .3, e=1.9)
    else:
        P("cage_ascenseur", x=cx, y=cy, z=zb + 4, e=.8)
    P("tas", 30, 13, 0, x=cx + 74, y=cy + 74, z=zb)
    P("gravats", 0, x=cx + 60, y=cy - 60, z=zb)
    for x, y in ((-58, 60), (58, 4), (-20, -58)):
        P("jarres", 2, x=cx + x, y=cy + y, z=zb, rot=x * 3)


# --- le Dernier Rayon ------------------------------------------------------
@piece("arene")
def sol_arene(k):
    """Un seizième du sol : anneaux d'écriture, rayons de laiton, marches de sable."""
    d = TAU / 32
    for r0, r1, m, z in ((0.1, 34, "Bleu", .02), (34, 38, "Laiton", .04), (38, 92, "GresLisse", 0), (92, 100, "Faience", .04), (100, 128, "Ecrit", .02), (128, 131, "Laiton", .04), (131, 196, "Dalle", 0), (196, 206, "Faience", .04), (206, RP, "GresSombre", 0)):
        secteur(k, m, r0, r1, z, 3, a0=-d, a1=d)
    face(k, "Laiton", [(40, -.5, .06), (90, -1.1, .06), (90, 1.1, .06), (40, .5, .06)], (0, 0, 1))
    face(k, "Turquoise", [(134, 0, .06), (164, -9, .06), (194, 0, .06), (164, 9, .06)], (0, 0, 1))
    face(k, "Laiton", [(140, 0, .1), (164, -7, .1), (188, 0, .1), (164, 7, .1)], (0, 0, 1))
    face(k, "Dalle", [(148, 0, .14), (164, -5, .14), (180, 0, .14), (164, 5, .14)], (0, 0, 1))


@piece("arene")
def sablier_brise(k):
    """Ampoule basse du grand sablier : 90 studs de large, éclatée, son sable répandu en vague."""
    R, H = 46, 74
    n = 48
    bord = [.62 + .20 * math.sin(3 * TAU * i / n + .6) + .08 * math.sin(7 * TAU * i / n) + .05 * math.sin(17 * TAU * i / n) for i in range(n)]

    def f(u, w, e=0.0):
        i = round(u * n) % n
        t = w * bord[i]
        q = (R - e) * math.sin(math.pi * min(.97, .16 + .72 * t)) ** .75
        return (q * math.cos(TAU * u), q * math.sin(TAU * u), 7 + H * t)
    nappe(k, "Verre", f, n, 14, lambda p: Vector((p.x, p.y, 0)), None, True)
    nappe(k, "Verre", lambda u, w: f(u, w, 1.2), n, 14, lambda p: Vector((-p.x, -p.y, 0)), None, True)
    D.tube(k, "VerreVif", [f(i / n, 1, .6) for i in range(n + 1)], .7, 6)
    tour(k, "Cuivre", [(R * .95, 0), (R * 1.06, 0), (R * 1.12, 2), (R * 1.12, 4), (R * 1.0, 7), (R * .86, 9), (R * .7, 7)], 56, bouchons=False)
    for i in range(24):
        a = TAU * i / 24
        bille(k, "VerreVif" if i % 4 else "Ambre", pol(R * 1.13, a, 3), 1.5, 8)
    nappe(k, "Sable", lambda u, w: (R * .84 * w * math.cos(TAU * u), R * .84 * w * math.sin(TAU * u), 9 + 26 * (1 - w) ** .8), 36, 6, (0, 0, 1), None, True)
    for i in range(6):         # montants tordus de la cage
        a = TAU * (i + .5) / 6
        L = (70, 30, 92, 58, 24, 80)[i]
        w = (.0, .5, -.1, .3, .9, -.3)[i]
        D.tube(k, "Cuivre", [pol(R * 1.05, a, 4), pol(R * 1.12, a + w * .1, L * .35), pol(R * 1.12 + 14 * abs(w), a + w * .35, L * .7), pol(R * 1.1 + 34 * abs(w), a + w * .7, L * (1 - .3 * abs(w)))], lambda t: 2.4 - .9 * t, 9)
        tour(k, "Laiton", [(2.8, -3), (3.6, -2), (3.6, 2), (2.8, 3)], 12, TR(*pol(R * 1.08, a, 12)))
    k.lumiere((0, 0, 46), (255, 214, 140), 60, 3)
    k.col((0, 0, 20), (R * 1.7, R * 1.7, 40))
    k.col((0, 0, 20), (R * 1.7, R * 1.7, 40), math.pi / 4)
    k.col((0, 0, 4), (R * 2.05, R * 2.05, 8), math.pi / 8)


@piece("arene")
def eclat_geant(k, v=0):
    """Éclat de verre planté dans le sol, 30 à 44 studs, bords vifs, serti d'un reste de cuivre."""
    H = (44, 32, 38)[v % 3]
    w = H * .36
    pr = [(-w * .5, 0), (w * .5, 0), (w * .62, H * .45), (w * .2, H * .72), (w * .28, H), (-w * .2, H * .8), (-w * .55, H * .5)]
    m = TR(0, 0, -1, 0, 14, 6)
    for s in (-1, 1):
        def q(x, z, d):
            return m @ Vector((x * d, s * (1.6 if d < 1 else .25), z if d == 1 else z * .9 + H * .04))
        face(k, "VerreVif", [q(x, z, .72) for x, z in pr], m.to_3x3() @ Vector((0, s, 0)))
        for (xa, za), (xb, zb) in zip(pr, pr[1:] + pr[:1]):
            face(k, "Verre", [q(xa, za, 1), q(xb, zb, 1), q(xb, zb, .72), q(xa, za, .72)], m.to_3x3() @ Vector((0, s, 0)))
    nappe(k, "Sable", lambda u, t: (w * 1.5 * t * math.cos(TAU * u), w * t * math.sin(TAU * u), 4.6 * (1 - t) ** 1.3 if t < 1 else -.1), 20, 4, (0, 0, 1), None, True)
    D.tube(k, "Cuivre", [m @ Vector((x * 1.02, 0, z)) for x, z in pr[2:5]], .7, 7)
    k.col((0, 0, H * .35), (w * 1.1, 4, H * .7))


@piece("arene")
def vitrage_tribune(k, L=234):
    """Baie de la tribune : meneaux de cuivre en chaînettes, verre pâle, appui de pierre."""
    bb(k, "GresLisse", (0, 0, 1.6), (L, 4, 3.2), .4)
    n = 9
    e = L / n
    for i in range(n + 1):
        x = -L / 2 + e * i
        tour(k, "Cuivre", [(1.4, 3), (1.4, 4), (.7, 5), (.6, 34), (1.2, 35)], 10, TR(x))
    for i in range(n):
        x = -L / 2 + e * (i + .5)
        D.tube(k, "Cuivre", [(x + a, 0, 26 + b) for a, b in (chainette(-1 + j / 6, e, 13) for j in range(13))], .7, 7)
        for s in (-1, 1):
            face(k, "Verre", [(x - e / 2, s * .1, 3.2), (x + e / 2, s * .1, 3.2), (x + e / 2, s * .1, 26), (x - e / 2, s * .1, 26)], (0, s, 0))
        for z in (10, 18):
            tube(k, "Cuivre", (x - e / 2, 0, z), (x + e / 2, 0, z), .25, None, 5)
    bb(k, "GresLisse", (0, 0, 42.6), (L, 5, 7), .4)
    # fronton jusqu'au plafond : sans lui on voyait le ciel par-dessus la coupole de l'arène
    for m, z0, z1, y in (("Gres", 46, 120, 0), ("Faience", 58, 66, -.3), ("Faience", 100, 106, -.3)):
        face(k, m, [(-L / 2 - 4, y, z0), (L / 2 + 4, y, z0), (L / 2 + 4, y, z1), (-L / 2 - 4, y, z1)], (0, -1, 0))
    for z in (57, 67, 99, 107):
        bb(k, "GresLisse", (0, -.8, z), (L + 8, 1.6, 2), .3)
    k.col((0, 0, 22), (L, 3, 44))


@piece("arene")
def joint_baie(k):
    """Relie la tribune (bord droit) au cercle de l'arène : appui, joues et linteau. Origine : centre de l'arène, z = tribune."""
    y0 = -280
    n = 12
    f = lambda t: (-120 + 240 * t, -math.sqrt(RP ** 2 - (-120 + 240 * t) ** 2) + 3)
    for z, v in ((0, 1), (41, -1)):
        for i in range(n):
            (xa, ya), (xb, yb) = f(i / n), f((i + 1) / n)
            face(k, "GresLisse", [(xa, y0, z), (xb, y0, z), (xb, yb, z), (xa, ya, z)], (0, 0, v))
    for s in (0, 1):
        x, y = f(s)
        face(k, "GresLisse", [(x, y0, 0), (x, y, 0), (x, y, 41), (x, y0, 41)], (1 if s == 0 else -1, 0, 0))
    for i in range(n):
        (xa, ya), (xb, yb) = f(i / n), f((i + 1) / n)
        face(k, "Faience", [(xa, ya, 41), (xb, yb, 41), (xb, yb, 47), (xa, ya, 47)], (0, 1, 0))
        face(k, "Faience", [(xa, ya, -4), (xb, yb, -4), (xb, yb, 0), (xa, ya, 0)], (0, 1, 0))


def arene(s):
    cx, cy = plan.centre(s)
    z = plan.sol(s)
    rng = random.Random(9)
    ouv = {270: "p40", 90: "p40", 0: "p24"}
    bas = ["noms", "niche", "tablettes", "noms:1", "brut", "niche"]
    n = 0
    for q in range(24):
        a = 15 * q
        ra = math.radians(a)
        rr = RP + 5
        x, y = cx + rr * math.cos(ra), cy + rr * math.sin(ra)
        if a in ouv:
            g = ouv[a]
            P("porte", g, "Gres", x=x, y=y, z=z, rot=a - 90, e=.89)
            w, h = [v * .89 for v in C.LARG[g]]
            for sg in (-1, 1):
                l = (72 - w) / 2
                bat.col((x - sg * (w / 2 + l / 2) * math.sin(ra), y + sg * (w / 2 + l / 2) * math.cos(ra), z + 65), (6, l, 130), ra)
            bat.col((x, y, z + (h + 130) / 2), (6, w, 130 - h), ra)
            P("seuil_puits", x=cx, y=cy, z=z, rot=a)
        else:
            st, _, v = bas[n % len(bas)].partition(":")
            n += 1
            P("mur_" + st, int(v or 0), x=x, y=y, z=z, rot=a - 90, e=.89)
            if st == "niche":
                P("compteur", ("tablette", "bas")[n % 2], x=cx + (RP - 2.5) * math.cos(ra), y=cy + (RP - 2.5) * math.sin(ra), z=z + 3.8, rot=a - 90, e=1.35)
            bat.col((cx + (RP + 2) * math.cos(ra), cy + (RP + 2) * math.sin(ra), z + 65), (6, 74, 130), ra)
        P("puits_haut", 89, q % 2, x=cx, y=cy, z=z + 41, rot=a)
        P("puits_nervure", 130, x=cx, y=cy, z=z, rot=a + 7.5)
        P("puits_galerie", 0, x=cx, y=cy, z=z + 130, rot=a)
        if a not in (255, 270, 285):
            P("mur_" + ("claustra" if q % 2 else "peint"), q % 2 if q % 2 == 0 else 0, x=x, y=y, z=z + 130, rot=a - 90, e=.89)
            P("compteur", "leve", x=cx + 262 * math.cos(ra), y=cy + 262 * math.sin(ra), z=z + 130, rot=a - 90, e=1.25) if q % 2 == 0 else None
    for q in range(16):
        P("sol_arene", x=cx, y=cy, z=z, rot=22.5 * q)
        P("coupole", 272, 63, x=cx, y=cy, z=z + 172, rot=22.5 * q)
    P("lanterneau_oculus", 272, 63, x=cx, y=cy, z=z + 172)
    P("joint_baie", x=cx, y=cy, z=z + 130)
    bat.col((cx, cy, z - 2), (560, 560, 4))
    bat.creuser((cx, cy, z + 118), (566, 566, 244))
    P("rayon", 232, 40, x=cx, y=cy, z=z)
    # trône au nord, sablier éclaté derrière l'épaule du gardien
    P("trone_tablettes", x=cx, y=cy + 176, z=z)
    P("sablier_brise", x=cx - 118, y=cy + 128, z=z, rot=30)
    P("tas", 62, 26, 1, x=cx - 172, y=cy + 98, z=z, rot=150)
    P("tas", 40, 14, 0, x=cx - 88, y=cy + 74, z=z, rot=200)
    for i, (x, y) in enumerate(((120, 134), (160, 86), (-52, 116))):
        P("eclat_geant", i, x=cx + x, y=cy + y, z=z, rot=40 * i)
    for i in range(8):
        a = math.radians(22.5 + 45 * i)
        R_ = 156
        if i == 3:
            continue
        P("abri", i % 3, x=cx + R_ * math.cos(a), y=cy + R_ * math.sin(a), z=z, rot=math.degrees(a) + 90)
    P("abri", 1, x=cx - 40, y=cy + 30, z=z, rot=20)
    for a in (15, 60, 120, 165, 195, 225, 315, 345):       # dunes au pied du mur, là où la lumière n'arrive plus
        ra = math.radians(a)
        P("dune_mur", 20, 40, a % 2, x=cx + (RP - 4) * math.cos(ra), y=cy + (RP - 4) * math.sin(ra), z=z, rot=a - 90)
    for i, a in enumerate((30, 75, 105, 150, 210, 240, 300, 330)):
        ra = math.radians(a + 7.5)
        P("lampe_pied", x=cx + 222 * math.cos(ra), y=cy + 222 * math.sin(ra), z=z)
        P(("pile_tablettes", "colonne_tombee", "gravats", "pile_tablettes")[i % 4], *((60,) if i % 4 == 1 else (0,)), x=cx + 218 * math.cos(ra - .12), y=cy + 218 * math.sin(ra - .12), z=z, rot=a * 3)
    for a in (45, 135, 250, 292):
        ra = math.radians(a)
        P("chute", 170, 4, x=cx + 214 * math.cos(ra), y=cy + 214 * math.sin(ra), z=z)
        P("tas", 22, 9, 0, x=cx + 214 * math.cos(ra), y=cy + 214 * math.sin(ra), z=z)
    for x in (-60, 60):
        P("tenture", 60, 16, "TissuRouge", x=cx + x, y=cy - 268 + abs(x) * .1, z=z + 126, rot=180)
    bat.point("Le Dernier Rayon", cx + 20, cy - 60, z)
    bat.point("Le Dernier Rayon, trône", cx + 60, cy + 176, z)


import archives_salles  # noqa: E402,F401  (une fonction par salle)
