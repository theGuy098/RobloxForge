"""Socle des maisons C du Val d'Aube : ajoute à l'outil commun (importé en lecture seule) ce que Studio réclame :
soubassement enfoui de 3 studs, portes livrées à part, collisions exactes en degrés, jardin solide, six pièces au plus.
Repère : 1 unité = 1 stud, Z haut, façade vers -Y, sol à z = 0 (la maison descend à z = -3)."""
import math
import os
import sys
from contextlib import contextmanager

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
import val_daube_maisons_outils as O  # noqa: E402
from mathutils import Matrix, Vector, noise  # noqa: E402

O.DOMAINE = "val_daube_maisons_c"
O.SORTIE = os.path.join(O.ART, "export", "carte", O.DOMAINE)
O.BROUILLON = "/tmp/claude-0/s/466780341681/scratchpad/val_daube_maisons_c"
lerp, smin, TAU = O.lerp, O.smin, math.tau
FOND = 3.0                                                  # studs sous le sol
BOIS = ("Wood", "WoodB", "Accent", "Sol", "Trim", "Cuir", "Etain", "Bronze")
PIECES = dict({k: "Divers" for k in O.MATIERES}, Wall="Wall", WallB="Wall", Stone="Stone", StoneB="Stone", Charbon="Stone", Terre="Stone",
              Roof="Roof", RoofB="Roof", Glass="Glass", Glow="Glass", **{k: "Wood" for k in BOIS})
MATIERE = dict(Wood=("Wood", "bois"), Divers=("SmoothPlastic", None))
CHAUME = dict(Roof=O.CHAUME)
TUILE = dict(Roof=("Plaster", "torchis"))                   # terre cuite : grain fin
LAUZE = dict(Roof=("Limestone", "pierre_lisse"))
MODELES = []


def modele(nom, notes, teintes=None, metier="", interieur=False, lot=1, pieces=None, matieres=None):
    def deco(fn):
        t = dict(dict(Eau=((112, 146, 148), "Divers"), Bleu=((120, 142, 178), "Divers"), Or=(214, 158, 72)), **(teintes or {}), _pieces=dict(PIECES, **(pieces or {})), _matieres=dict(MATIERE, **(matieres or {})))
        MODELES.append(dict(nom=nom, fn=fn, notes=notes, teintes=t, metier=metier, interieur=interieur, lot=lot))
        return fn
    return deco


def plis(h0, creux=.5, lx=20.0, dev=.25, graine=0.0, portes=()):
    """Comme O.penche, mais le mur reste droit autour des portes (x, y) : le vantail livré à part doit tomber juste."""
    f = O.penche(h0, creux, lx, dev, graine)

    def g(p):
        q = f(p)
        k = 1.0
        for x, y in portes:
            d = math.hypot(p.x - x, p.y - y) + max(0, p.z - 10) * 1.5
            k = min(k, max(0, min(1, (d - 5) / 6)))
        return Vector((lerp(p.x, q.x, k), lerp(p.y, q.y, k), q.z))
    return g


@contextmanager
def cote(m, c, x0, x1, y0, y1, z=0.0):
    """Côté de maison : x le long du mur (de gauche à droite vu du dehors), -y vers le dehors."""
    X = {"S": (x0, y0, 0, x1 - x0), "E": (x1, y0, 90, y1 - y0), "N": (x1, y1, 180, x1 - x0), "O": (x0, y1, 270, y1 - y0)}[c]
    with m.a(X[0], X[1], z, X[2]):
        yield X[3]


class Maison(O.Modele):
    def __init__(self, nom, teintes=None, lod=0):
        super().__init__(nom, teintes, lod)
        self.vantaux = []

    # ------------------------------------------------------------ collisions
    def boite(self, x0, x1, y0, y1, z0, z1):
        self.col(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (x1 - x0, y1 - y0, z1 - z0))

    def col_pan(self, f, k=1, ns=1, ep=.9, leve=.55):
        """Pan de toit f(s, v) couvert de k x ns dalles inclinées."""
        F = lambda s, v: Vector(f(s, v))
        for i in range(ns):
            for j in range(k):
                s0, s1, v0, v1 = i / ns, (i + 1) / ns, j / k, (j + 1) / k
                a, b = (F(s0, v0) + F(s1, v0)) / 2, (F(s0, v1) + F(s1, v1)) / 2
                la = ((F(s1, v0) - F(s0, v0)).length + (F(s1, v1) - F(s0, v1)).length) / 2
                n = (F(s1, (v0 + v1) / 2) - F(s0, (v0 + v1) / 2)).cross(b - a)
                n = n.normalized() * leve if n.length > 1e-6 else Vector((0, 0, leve))
                if n.z < 0:
                    n = -n
                self.col_rampe(a + n, b + n, la * self._echelle(), ep)

    def col_pignon(self, x0, x1, z0, zf, t=1.0, k=4, xf=None):
        """Pignon en gradins (repère du mur)."""
        xf = (x0 + x1) / 2 if xf is None else xf
        for i in range(k):
            q = (i + .5) / k
            self.boite(lerp(x0, xf, q), lerp(x1, xf, q), 0, t, lerp(z0, zf, i / k), lerp(z0, zf, (i + 1) / k))

    def segment(self, a, b, ep, z0, z1):
        """Boîte droite entre deux points du sol."""
        L = math.dist(a, b)
        self.col(((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (z0 + z1) / 2), (L, ep, z1 - z0), math.degrees(math.atan2(b[1] - a[1], b[0] - a[0])))

    # ------------------------------------------------------------ correctifs : solides et sans envers
    def fleur(self, p, r, cle="Fleur"):
        d = Vector((self.u(-.4, .4), self.u(-.9, .1), .8)).normalized()
        s = d.orthogonal().normalized()
        q = d.cross(s)
        P = [tuple(Vector(p) + d * r * .55), tuple(Vector(p) - d * r * .3)] + [tuple(Vector(p) + (s * math.cos(TAU * i / 5) + q * math.sin(TAU * i / 5)) * r) for i in range(5)]
        self.ajoute(cle, P, [f for i in range(5) for f in ((0, i + 2, (i + 1) % 5 + 2), (1, (i + 1) % 5 + 2, i + 2))])

    def cheminee(self, x, y, z0, z1, w=3.4, d=3.0, pots=2, cle="Stone"):
        n = max(3, round((z1 - z0) / 2.7))
        for i in range(n):
            h, k = (z1 - z0) / n, 1 + .06 * math.sin(i * 2.3) - .10 * i / n
            z = z0 + i * h
            self.bc(cle, x + self.u(-.06, .06), y + self.u(-.06, .06), z + h / 2, w * k, d * k, h + .02, g=.06)
            for s in (-1, 1):
                if (i + (s > 0)) % 2:
                    self.pierre(cle, (x + self.u(-.3, .3) * w, y + s * d * k / 2, z + h * self.u(.25, .75)), (self.u(1, 1.7), .4, self.u(.6, 1.0)))
                else:
                    self.pierre(cle, (x + s * w * k / 2, y + self.u(-.3, .3) * d, z + h * self.u(.25, .75)), (.4, self.u(1, 1.7), self.u(.6, 1.0)))
        self.biseau("StoneB", (x, y, z1 + .2), (w * 1.18, d * 1.2, .5), .12)
        for i in range(pots):
            self.tour("Cuivre", [(.46, .4), (.42, 1.3 + .3 * i), (.52, 1.35 + .3 * i), (.5, 1.6 + .3 * i), (.36, 1.6 + .3 * i)], 8, x + (i - (pots - 1) / 2) * 1.35, y, z1)
        self.point("fumee", x, y, z1 + 2)
        self.boite(x - w / 2, x + w / 2, y - d / 2, y + d / 2, z0, z1 + .5)

    def tonneau(self, x, y, z=0.0, r=1.05, h=2.7, couche=0.0, plein=None):
        m = Matrix.Rotation(math.radians(90), 4, "X") if couche else Matrix.Identity(4)
        with self.a(x, y, z, couche, m):
            self.tour("WoodB", [(r * .8, 0), (r, h * .5), (r * .8, h), (r * .7, h), (r * .7, h - .12)], 10)
            for q in (.2, .8):
                k = .8 + .2 * math.sin(math.pi * q) + .02
                self.tour("Trim", [(r * k, h * q - .13), (r * (k + .035), h * q), (r * k, h * q + .13)], 10, bouchons=False)
            if plein:
                self.touffe(plein, (0, 0, h), r * .7, 12, .5)
        with self.a(x, y, z, couche):
            self.col((0, -h / 2 if couche else 0, 0 if couche else h / 2), (r * 1.7, h if couche else r * 1.7, r * 1.7 if couche else h))

    def miche(self, x, y, z, r=.5):
        self.tour("Pain", [(r * .85, 0), (r, r * .3), (r * .62, r * .66)], 7, x, y, z)

    def panier(self, x, y, z=0.0, plein="Fleur", e=1.0):
        with self.a(x, y, z, self.u(0, 180), e=e):
            for i in range(3):
                self.anneau("Paille", (0, 0, .15 + .25 * i), .57 + .08 * i, .16, 9, 3)
            self.tour("Paille", [(.5, .02), (.55, .1)], 8)
            self.anneau("Paille", (0, 0, .7), .72, .08, 6, 3, "Y", 0, math.pi)
            if plein:
                self.tas(plein, 1.05, 1.05, .62, .26)
        self.col((x, y, z + .4 * e), (1.4 * e, 1.4 * e, .8 * e))

    def volet(self, cle, w, h, s=1):
        for i in range(2):
            self.bx(cle, i * w / 2 + .02, -.09, self.u(0, .06), w / 2 - .04, .16, h - self.u(0, .1))
        for z in (h * .2, h * .8):
            self.bx("Trim", 0, -.2 if s > 0 else .07, z - .11, w * .92, .13, .22)

    def soubassement(self, x0, x1, h=1.6, saillie=.45, cle="Stone", sauf=()):
        x = x0
        while x < x1 - .3:
            w = min(self.u(2.2, 4.3), x1 - x)
            c = [p for p in sauf if p[0] - .2 < x + w / 2 < p[1] + .2]
            for a, b in ([(x, w)] if not c else [(x, c[0][0] - x), (c[0][1], x + w - c[0][1])]):
                if b > .5:
                    self.pierre(cle, (a + b / 2, .05 - saillie * .35, h * .45), (b * .99, saillie * 1.5, h * self.u(.75, 1.15)), g=.06)
            x += w

    def caisse(self, x, y, z=0.0, t=(2, 1.6, 1.5), rz=0.0, plein=None):
        super().caisse(x, y, z, t, rz, plein)
        with self.a(x, y, z, rz):
            self.col((0, 0, t[2] / 2), t)

    def sac(self, x, y, z=0.0, e=1.0, ouvert=None):
        super().sac(x, y, z, e, ouvert)
        self.col((x, y, z + e), (1.5 * e, 1.5 * e, 2 * e))

    def banc(self, x, y, lg=6, rz=0.0, dossier=False, z=0.0):
        super().banc(x, y, lg, rz, dossier, z)
        with self.a(x, y, z, rz):
            self.col((0, 0, 1.05), (lg, 1.1, 2.1))

    def buches(self, x, y, w, h, prof=2.2, rz=0.0):
        """Bûcher : rondins, bouts clairs vers -Y."""
        with self.a(x, y, 0, rz):
            r, z, k = .56, .5, 0
            while z < h:
                q = r + (k % 2) * r
                while q < w - r * .5:
                    R, s, d = r * self.u(.8, 1.06), self.u(-.18, .15), self.u(0, 1)
                    c = [(math.cos(TAU * i / 6 + d) * R, math.sin(TAU * i / 6 + d) * R) for i in range(6)]
                    self.ajoute("Wood", [(q + a, yy, z + b) for yy in (s, prof + s) for a, b in c], [(6 + i, 6 + (i + 1) % 6, (i + 1) % 6, i) for i in range(6)] + [tuple(range(11, 5, -1))])
                    self.ajoute("WoodB", [(q + a * .97, s, z + b * .97) for a, b in c], (tuple(range(6)),))
                    q += r * 2.02
                z, k = z + r * 1.72, k + 1
            for q in (-.15, w + .15):
                self.poutre("Wood", (q, prof / 2, -1), (q, prof / 2, h + .5), .3)
            self.boite(-.2, w + .2, 0, prof, 0, h)

    def chaise(self, x, y, rz=0.0, z=0.0, cle="Paille"):
        super().chaise(x, y, rz, z, cle)
        with self.a(x, y, z, rz):
            self.col((0, 0, 1.05), (1.6, 1.6, 2.1))

    def tabouret(self, x, y, z=0.0, h=1.9, r=.72):
        super().tabouret(x, y, z, h, r)
        self.col((x, y, z + h / 2), (1.4, 1.4, h))

    def pignon(self, cle, x0, x1, z0, zf, t=1.0, xf=None, dedans=None, coupe=None):
        """Le pignon de l'outil, sur une sablière qui ferme le joint avec le mur du dessous."""
        super().pignon(cle, x0, x1, z0, zf, t, xf, dedans, coupe)
        self.poutre("Wood", (x0 + .15, t / 2, z0), (x1 - .15, t / 2, z0), t + .14, .55)

    # ------------------------------------------------------------ portes : dormant ici, vantail dans un autre fichier
    def porte_c(self, x0, x1, z0, z1, t=1.0, cle="Accent", gond=-1, nom="porte", style="planches", lanterne=1, linteau="bois", double=False, plein=True, ferme=None):
        """Dormant et seuil. gond = -1 à gauche vu du dehors. plein : fond noir et solide derrière (maison fermée). ferme : hauteur du
        vantail si ce n'est pas toute l'ouverture."""
        w, h, f = x1 - x0, z1 - z0, .6
        for x in (x0 - f * .3, x1 + f * .3):
            self.poutre("Wood", (x, .12, z0), (x, .12, z1 + .1), .7, f, haut=(1, 0, 0), g=.03)
        if linteau == "bois":
            self.poutre("Wood", (x0 - .7, .1, z1 + .3), (x1 + .7, .1, z1 + .3), .8, .8, arc=.22, g=.03)
        elif linteau == "pierre":
            for i in range(5):
                a = (i - 2) / 2
                self.bc("StoneB", (x0 + x1) / 2 + a * w * .5, 0, z1 + .62 - abs(a) * .12, w * .25, .8, 1.25 + .3 * (i == 2), g=.04)
        self.biseau("StoneB", ((x0 + x1) / 2, -.55, z0 - .2), (w + 1.1, 2.0, .42), .1)
        self.biseau("StoneB", ((x0 + x1) / 2, -2.2, z0 - .5), (w + .4, 2.0, .42), .1)
        self.boite(x0 - .5, x1 + .5, -1.5, 0, z0 - 1, z0)
        if plein:
            self.bx("Charbon", x0 - .1, t + .02, z0 - .1, w + .2, .3, h + .2)
            self.boite(x0, x1, .1, t, z0, z1)
        n, rz = 2 if double else 1, math.degrees(self.T.to_euler("XYZ").z)
        lw = (w - .3) / n - (.04 if double else 0)
        for i in range(n):
            g = gond if not double else (-1, 1)[i]
            p = self.T @ Vector((x0 + .15 if g < 0 else x1 - .15, t * .45, z0 + .06))
            fich = f"{self.nom}_porte" + (f"_{nom}" if nom != "porte" else "") + (("_g", "_d")[i] if double else "")
            self.vantaux.append(dict(fichier=fich, lw=lw, h=(ferme or h) - .2, cle=cle, s=-g, style=style))
            c = self.T @ Vector(((x0 + x1) / 2, 0, z0))
            dv = self.T @ Vector(((x0 + x1) / 2, -3.5, 0))
            self.portes.append(dict(nom=nom + (("_g", "_d")[i] if double else ""), position=[round(v, 2) for v in c], devant=[round(v, 2) for v in dv],
                                    largeur=round(w, 2), hauteur=round(h, 2), vantail=fich + ".glb", pivot=[round(v, 3) for v in p], rot_z=round(rz, 2),
                                    sens=-g, angle_ouvert=-g * 100, vantail_largeur=round(lw, 2)))
        if lanterne:
            with self.a(x1 + 1.5 if lanterne > 0 else x0 - 1.5, 0, z0 + h * .82):
                self.potence(1.3)

    # ------------------------------------------------------------ sol et jardin, tous enfoncés de 3 studs
    def socle(self, x0, x1, y0, y1, top=.5, deb=.35, cle="Stone", sauf=()):
        """Soubassement plein sous la maison ; un rang de grosses pierres couvre ce qui sort si le terrain descend."""
        self.bx(cle, x0 - deb * .4, y0 - deb * .4, -FOND, x1 - x0 + deb * .8, y1 - y0 + deb * .8, FOND + top - .02)
        self.boite(x0, x1, y0, y1, -FOND, top)
        for c in "SENO":
            if c in sauf:
                continue
            with cote(self, c, x0, x1, y0, y1) as L:
                x = 0
                while x < L - .3:
                    w = min(self.u(2.8, 5.2), L - x)
                    self.pierre(cle, (x + w / 2, -deb * .5, -1.4), (w * .98, deb * 2.4, self.u(2.7, 3.1)), g=.04)
                    x += w

    def dallage(self, x0, x1, y0, y1, top=.25, pas=2.5, cle="StoneB", rz=0.0):
        """Terrasse : massif enfoui et dalles irrégulières."""
        cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
        with self.a(cx, cy, 0, rz):
            a, b = (x1 - x0) / 2, (y1 - y0) / 2
            self.bx("Stone", -a, -b, -FOND, 2 * a, 2 * b, FOND + top - .14)
            self.boite(-a, a, -b, b, -FOND, top)
            nx, ny = max(1, round(2 * a / pas)), max(1, round(2 * b / pas))
            G = [[(lerp(-a, a, i / nx) + (self.u(-.3, .3) if 0 < i < nx else self.u(-.12, .12)), lerp(-b, b, j / ny) + (self.u(-.3, .3) if 0 < j < ny else self.u(-.12, .12)))
                  for i in range(nx + 1)] for j in range(ny + 1)]
            for j in range(ny):
                for i in range(nx):
                    q = [G[j][i], G[j][i + 1], G[j + 1][i + 1], G[j + 1][i]]
                    c = (sum(p[0] for p in q) / 4, sum(p[1] for p in q) / 4)
                    z = top + self.u(-.05, .05)
                    B, H = [], []
                    for p in q:
                        d = Vector((c[0] - p[0], c[1] - p[1])).normalized()
                        B.append((p[0] + d.x * .06, p[1] + d.y * .06, top - .5))
                        H.append((p[0] + d.x * .14, p[1] + d.y * .14, z))
                    self.ajoute(cle, B + H, self.HEX[1:])

    def pas_japonais(self, pts):
        for x, y, r in pts:
            with self.a(x, y, 0, self.u(0, 60)):
                e = self.u(.8, 1.2)
                self.tour("StoneB", [(r * .9, -1.6), (r, 0), (r * .95, .17), (r * .84, .22)], 7, module=lambda a, t, z: 1 + .13 * math.sin(a * 2 + r * 7) * e)
                self.col((0, 0, -.65), (r * 1.6, r * 1.6, 1.7))

    def muret(self, pts, h=2.6, ep=1.3, cle="Stone", chape=True):
        """Mur de pierres sèches le long d'une ligne brisée, avec sa collision."""
        for a, b in zip(pts, pts[1:]):
            L = math.dist(a, b)
            with self.a(a[0], a[1], 0, math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))):
                self.bx(cle, 0, -ep / 2 + .12, -FOND, L, ep - .24, FOND + h - .25)
                self.boite(-.1, L + .1, -ep / 2, ep / 2, -FOND, h + (.25 if chape else 0))
                for k in range(2):                          # deux assises, la première à moitié enfouie
                    zz, hh = [(-.35, h * .5 + 1.5), (h * .68, h * .56)][k]
                    x = -.15
                    while x < L:
                        w = min(self.u(1.9, 3.9), L + .15 - x)
                        self.pierre(cle, (x + w / 2, 0, zz), (w * 1.02, ep * self.u(.96, 1.1), hh), g=.045)
                        x += w
                if chape:
                    x = -.2
                    while x < L:
                        w = min(self.u(1.8, 3.3), L + .3 - x)
                        self.pierre("StoneB", (x + w / 2, self.u(-.08, .08), h + .08), (w * .97, ep * 1.12, self.u(.4, .62)), self.u(-4, 4), g=.05)
                        x += w

    def palissade(self, pts, h=3.0, cle="WoodB", style="lisses"):
        """Barrière : pieux enfoncés de 3 studs ; style lisses ou piquets."""
        for a, b in zip(pts, pts[1:]):
            L = math.dist(a, b)
            with self.a(a[0], a[1], 0, math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))):
                n = max(1, round(L / 5))
                for i in range(n + 1):
                    x = L * i / n
                    self.poutre("Wood", (x, 0, -FOND), (x + self.u(-.1, .1), 0, h * self.u(1.0, 1.12)), .46, g=.04)
                for z in (h * .3, h * .78):
                    self.poutre(cle, (0, .05, z), (L, .05, z + self.u(-.12, .12)), .2, .36, g=.03)
                if style == "piquets":
                    k = max(2, round(L / .95))
                    for i in range(k):
                        x, hh, w = (i + .5) * L / k, h * self.u(.88, 1.04), .62
                        self.ajoute(cle, [(x + p, y, z) for y in (-.24, -.08) for p, z in ((-w / 2, -.5), (w / 2, -.5), (w / 2, hh - .35), (0, hh), (-w / 2, hh - .35))],
                                    [(0, 1, 2, 3, 4), (9, 8, 7, 6, 5)] + [(i_, i_ + 5, (i_ + 1) % 5 + 5, (i_ + 1) % 5) for i_ in range(5)])
                self.boite(-.2, L + .2, -.3, .3, -1, h)

    def claie(self, pts, h=3.0, pas=1.6):
        """Clôture d'osier tressé, solide."""
        super().clayonnage(pts, h, pas)
        for a, b in zip(pts, pts[1:]):
            self.segment(a, b, .5, -1, h)

    def bac(self, x0, x1, y0, y1, h=.9, bord="pierre", genre="fleurs", tons=("Fleur",), dens=1.0, terre=None):
        """Plate-bande bordée, terre bombée, plantée. genre : fleurs, choux, poireaux, lavande, simples, rosiers, rien."""
        if bord == "pierre":
            for c in "SENO":
                with cote(self, c, x0, x1, y0, y1) as L:
                    x = 0
                    while x < L - .2:
                        w = min(self.u(1.5, 2.9), L - x)
                        self.pierre("Stone", (x + w / 2, .2, (h - 2) / 2), (w * 1.03, .8, h + 2 + self.u(-.15, .2)), g=.05)
                        x += w
        else:
            for c in "SENO":
                with cote(self, c, x0, x1, y0, y1) as L:
                    self.bx("WoodB", 0, 0, -FOND, L, .22, FOND + h, g=.02)
                    self.bx("Wood", -.15, -.12, -FOND, .4, .4, FOND + h + .25)
        z = h - .18
        self.hexa("Terre", [(x0 + .1, y0 + .1, -FOND), (x1 - .1, y0 + .1, -FOND), (x1 - .1, y1 - .1, -FOND), (x0 + .1, y1 - .1, -FOND)],
                  [(x0 + .2, y0 + .2, z), (x1 - .2, y0 + .2, z + .1), (x1 - .2, y1 - .2, z), (x0 + .2, y1 - .2, z + .06)])
        self.boite(x0, x1, y0, y1, -1, h)
        lx, ly = x1 - x0 - 1.3, y1 - y0 - 1.3
        cx, cy = (x0 + x1) / 2, (y0 + y1) / 2

        def grille(pas):
            nx, ny = max(1, int(lx / pas) + 1), max(1, int(ly / pas) + 1)
            for i in range(nx):
                for j in range(ny):
                    yield (cx + (lerp(-lx / 2, lx / 2, i / (nx - 1)) if nx > 1 else 0) + self.u(-.12, .12) * pas,
                           cy + (lerp(-ly / 2, ly / 2, j / (ny - 1)) if ny > 1 else 0) + self.u(-.12, .12) * pas, i, j)
        if genre == "choux":
            for x, y, i, j in grille(1.75 / dens):
                self.chou(x, y, z, self.u(.62, .85), "FoliageB" if (i + j) % 3 else "Foliage")
        elif genre == "poireaux":
            for x, y, i, j in grille(1.15 / dens):
                for _ in range(4):
                    self.feuille("Foliage", (x, y, z), (self.u(-.5, .5), self.u(-.5, .5), 1), (1, .3, 0), self.u(1.0, 1.7), .26)
        elif genre == "ble":
            for x, y, i, j in grille(.92 / dens):
                h_, dx, dy = self.u(2.3, 3.1), self.u(-.3, .3), self.u(-.3, .3)
                self.feuille("Paille", (x, y, z), (dx, dy, h_), (1, .4, 0), h_, .2)
                self.poutre("Pain", (x + dx, y + dy, z + h_ - .1), (x + dx * 1.6, y + dy * 1.6, z + h_ + .8), .3, .24, fin=.3)
        elif genre == "lavande":
            for x, y, i, j in grille(1.5 / dens):
                self.touffe("Foliage", (x, y, z), .5, 7, .55, 1.0)
                for _ in range(4):
                    d = Vector((self.u(-.45, .45), self.u(-.45, .45), 1)).normalized()
                    p = Vector((x, y, z + .3)) + d * self.u(.5, .8)
                    self.poutre(tons[self.rng.randrange(len(tons))], tuple(p), tuple(p + d * self.u(.7, 1.05)), .24, .24, fin=.35)
        elif genre in ("fleurs", "simples"):
            for x, y, i, j in grille(1.25 / dens):
                self.touffe("Foliage" if (i + j) % 2 else "FoliageB", (x, y, z), .5, 6, .62, 1.1)
                t = tons[(i if genre == "simples" else i + j) % len(tons)]
                for _ in range(3):
                    self.fleur((x + self.u(-.5, .5), y + self.u(-.5, .5), z + self.u(.75, 1.35)), self.u(.17, .26), t)
        elif genre == "rosiers":
            for x, y, i, j in grille(2.6 / dens):
                self.rosier(x, y, z, 1.0, tons[(i + j) % len(tons)])

    def rosier(self, x, y, z, e=1.0, ton="Fleur"):
        for k in range(3):
            a = TAU * k / 3 + self.u(0, 1)
            self.poutre("Wood", (x, y, z), (x + .55 * e * math.cos(a), y + .55 * e * math.sin(a), z + 1.4 * e), .14)
        self.touffe("Foliage", (x, y, z + 1.3 * e), .95 * e, 18, .62, .9)
        for _ in range(7):
            a, h = self.u(0, TAU), self.u(.5, 1)
            self.fleur((x + .95 * e * math.cos(a) * h, y + .95 * e * math.sin(a) * h, z + 1.3 * e + self.u(-.1, .9) * e), .3 * e, ton)

    def pot(self, x, y, z=0.0, e=1.0, ton="Fleur", genre="fleurs"):
        """Pot de terre cuite planté."""
        self.tour("Cuivre", [(.42 * e, 0), (.66 * e, .85 * e), (.76 * e, .9 * e), (.76 * e, 1.1 * e), (.6 * e, 1.1 * e), (.55 * e, .9 * e)], 9, x, y, z)
        self.touffe("Foliage", (x, y, z + 1.05 * e), .55 * e, 11, .55 * e, 1.1)
        if genre == "fleurs":
            for _ in range(6):
                self.fleur((x + self.u(-.5, .5) * e, y + self.u(-.5, .5) * e, z + self.u(1.35, 1.95) * e), .2 * e, ton)
        self.col((x, y, z + .55 * e), (1.3 * e, 1.3 * e, 1.1 * e))

    def lierre(self, pts, n=40, r=1.0, ton=None, cle="Foliage"):
        """Plante grimpante le long de points posés contre un mur (repère du mur, -y dehors)."""
        P = [Vector(p) for p in pts]
        self.tube("Wood", [tuple(p) for p in P], lambda t: .13 * (1 - .6 * t), 4)
        for i in range(n):
            t = self.rng.random() * (len(P) - 1)
            p = P[int(t)].lerp(P[min(int(t) + 1, len(P) - 1)], t % 1)
            k = r * (.4 + .6 * t / (len(P) - 1))
            q = p + Vector((self.u(-k, k), self.u(-.28, -.02), self.u(-k, k) * .8))
            self.feuille(cle if i % 3 else "FoliageB", tuple(q), (self.u(-.6, .6), self.u(-.7, -.2), self.u(-1, .2)), (0, -1, .5), self.u(.42, .7), self.u(.34, .5))
            if ton and i % 4 == 0:
                self.fleur(tuple(q + Vector((0, -.22, 0))), .24, ton)

    def enseigne(self, x, z, lg=3.2, r=1.25):
        """Potence de fer et disque de bois peint (repère du mur). Rend le centre du disque, à décorer."""
        self.poutre("Trim", (x, .1, z), (x, -lg, z), .16)
        self.tube("Trim", [(x, 0, z - 1.5), (x, -lg * .35, z - .9), (x, -lg * .62, z - .05)], .07, 4)
        self.anneau("Trim", (x, -lg - .05, z + .22), .22, .05, 8, 4, "X")
        for y in (-lg + .35, -lg + 1.9):
            self.poutre("Trim", (x, y, z), (x, y, z - .5), .06)
        c = (x, -lg + 1.12, z - .45 - r)
        self.cyl("Accent", (x - .12, c[1], c[2]), (x + .12, c[1], c[2]), r, n=14)
        self.anneau("Trim", c, r, .1, 14, 4, "X")
        return c

    def drap(self, a, b, z, h, cle="Cloth", k=8, plis=.2, bas=.0, ep=None):
        """Drap pendu entre a et b (x, y), hauteur h, volume mince fermé."""
        A, B = Vector((*a, z)), Vector((*b, z))
        d = (B - A).normalized()
        o = Vector((-d.y, d.x, 0))
        P, f1 = [], self.u(0, 6)
        for c in (0, .07):
            for j in range(3):
                for i in range(k + 1):
                    p = A.lerp(B, i / k) + o * (plis * j / 2 * math.sin(i * 1.9 + f1) + c) - Vector((0, 0, h * j / 2 + (bas * math.sin(i * .8 + f1) if j == 2 else 0)))
                    P.append(tuple(p))
        n, M = k + 1, 3 * (k + 1)
        F = [(j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i) for j in range(2) for i in range(k)]
        F += [tuple(M + q for q in f[::-1]) for f in F]
        F += [(i + 1, i, M + i, M + i + 1) for i in range(k)] + [(2 * n + i, 2 * n + i + 1, M + 2 * n + i + 1, M + 2 * n + i) for i in range(k)]
        for j in range(2):
            F += [(j * n, (j + 1) * n, M + (j + 1) * n, M + j * n), ((j + 1) * n + k, j * n + k, M + j * n + k, M + (j + 1) * n + k)]
        self.ajoute(cle, P, F)

    def voute(self, cle, c, rx, rz, n=7, l=.8, y0=-.4, y1=.4, axe=0.0):
        """Arc de claveaux taillés en coin, dans le plan XZ, du dehors (y0) au dedans (y1)."""
        with self.a(*c, axe):
            for i in range(n):
                a, b = math.pi * (i + .03) / n, math.pi * (i + .97) / n
                e = l * (1.25 if i == n // 2 else self.u(.9, 1.1))
                q = [((rx + k) * math.cos(t), (rz + k) * math.sin(t)) for t, k in ((a, 0), (a, e), (b, e), (b, 0))]
                d = self.u(-.06, .06)
                self.ajoute(cle, [(x, y0 + d, z) for x, z in q] + [(x, y1, z) for x, z in q], self.HEX)

    def lampe(self, x, y, z, e=1.0, lg=1.0, portee=26, intensite=1.6):
        """Lanterne pendue au plafond (z), pour l'intérieur."""
        self.poutre("Trim", (x, y, z), (x, y, z - lg), .07)
        with self.a(x, y, z - lg):
            self.falot(e)
        self.lumieres[-1].update(portee=portee, intensite=intensite)

    def toit_rue(self, x0, x1, y0, y1, ze, zf, deb=1.6, debp=1.5, **kw):
        """Toit à deux pans, faîtage perpendiculaire à la rue, sablières et collisions comprises."""
        xf, p = (x0 + x1) / 2, (zf - ze) / ((x1 - x0) / 2)
        with self.a(0, 0, 0, 90):
            for y in (-x1 + .45, -x0 - .45):
                self.poutre("Wood", (y0 + .3, y, ze + .35), (y1 - .3, y, ze + .35), .9, 1.0)
            self.deux_pans(y0, y1, -x1, -x0, ze, zf, deb, debp, **kw)
        h = (x1 - x0) / 2 + deb
        for s in (-1, 1):
            self.col_pan(lambda u, v, s=s: (xf + s * h * (1 - v), lerp(y0 - debp, y1 + debp, u), lerp(ze - deb * p, zf, v)))

    def botte(self, x, y, z, lg=1.4, ton="Mauve"):
        """Bouquet de simples pendu la tête en bas."""
        self.poutre("Paille", (x, y, z), (x, y, z - .3), .08)
        for i in range(6):
            a = TAU * i / 6
            d = (.3 * math.cos(a), .3 * math.sin(a), -1)
            self.feuille("Foliage", (x, y, z - .25), d, (math.cos(a), math.sin(a), .3), lg, .3)
        self.tour(ton, [(.02, -lg * 1.05), (.34, -lg * .82), (.26, -lg * .5), (.08, -lg * .35)], 6, x, y, z - .2, bouchons=False)

    def cadran(self, x, y, z, r=1.4):
        """Cadran solaire peint sur le mur."""
        self.cyl("StoneB", (x, y + .05, z), (x, y - .1, z), r, n=14)
        for i in range(7):
            a = math.pi * (1 + (i + .5) / 7)
            self.poutre("Wood", (x + .75 * r * math.cos(a), y - .12, z + .75 * r * math.sin(a)), (x + .95 * r * math.cos(a), y - .12, z + .95 * r * math.sin(a)), .1)
        self.poutre("Trim", (x, y - .1, z + .3), (x, y - 1.1, z - .35), .08)

    def cheval(self, x, y, z=0.0, rz=0.0):
        """Cheval de bois à bascule."""
        with self.a(x, y, z, rz):
            for s in (-1, 1):
                self.tube("AccentB", [(-2, s * .7, .75), (-1.1, s * .7, .3), (0, s * .7, .15), (1.1, s * .7, .3), (2, s * .7, .75)], .15, 5)
                self.poutre("WoodB", (-.95, s * .65, .3), (-.7, s * .3, 1.9), .26), self.poutre("WoodB", (.95, s * .65, .3), (.7, s * .3, 1.9), .26)
            self.biseau("WoodB", (0, 0, 2.15), (2.3, .85, .8), .2)
            self.poutre("WoodB", (.85, 0, 2.2), (1.55, 0, 3.6), .5, .7), self.poutre("WoodB", (1.35, 0, 3.7), (2.3, 0, 3.25), .42, .55, fin=.7)
            for i in range(4):
                self.poutre("AccentB", (.75 + i * .17, 0, 2.7 + i * .33), (.4 + i * .17, 0, 2.85 + i * .33), .14, .3)
            self.poutre("AccentB", (-1.1, 0, 2.3), (-1.7, 0, 1.5), .16, .3), self.poutre("AccentB", (1.35, -.6, 3.4), (1.35, .6, 3.4), .13), self.biseau("AccentB", (-.1, 0, 2.6), (.9, .95, .16), .05)
            self.boite(-1.4, 1.8, -.8, .8, 0, 3.2)

    def bardage_c(self, x0, x1, z0, haut, ouv=(), cle="WoodB", w=1.15, y=-.14, joints=True):
        """Planches verticales devant un mur ; haut = hauteur ou fonction de x ; ouv = [(x0, x1, z0, z1)]."""
        n = max(1, round((x1 - x0) / w))
        for i in range(n):
            a, b = lerp(x0, x1, i / n) + .03, lerp(x0, x1, (i + 1) / n) - .03
            H = (haut(a), haut(b)) if callable(haut) else (haut, haut)
            o = [q for q in ouv if q[0] < (a + b) / 2 < q[1]]
            bas = z0 + self.u(-.15, .1)
            e = self.u(-.05, .05)
            def planche(z, h0, h1):
                if min(h0, h1) - z > .2:
                    self.hexa(cle, [(a, y + e, z), (b, y + e, z), (b, .05, z), (a, .05, z)], [(a, y + e, h0), (b, y + e, h1), (b, .05, h1), (a, .05, h0)])
            for q in sorted(o, key=lambda q: q[2]):
                planche(bas, q[2], q[2])
                bas = q[3]
            planche(bas, *H)

    def prisme(self, cle, pts, y0, y1, dedans=None):
        """Mur plein de profil quelconque (x, z), du dehors y0 au dedans y1."""
        n = len(pts)
        self.ajoute(cle, [(x, y, z) for y in (y0, y1) for x, z in pts], [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [((i + 1) % n, i, n + i, n + (i + 1) % n) for i in range(n)])
        if dedans:
            self.ajoute(dedans, [(x, y, z) for y in (y1 + .01, y1 + .06) for x, z in pts], [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [((i + 1) % n, i, n + i, n + (i + 1) % n) for i in range(n)])

    def eau(self, x0, x1, y0, y1, z, n=6):
        """Nappe d'eau à peine ridée, volume fermé."""
        P = [(lerp(x0, x1, i / n), lerp(y0, y1, j / n), z + .05 * math.sin(i * 1.7 + j * 2.3)) for j in range(n + 1) for i in range(n + 1)]
        w = n + 1
        F = [(j * w + i, j * w + i + 1, j * w + w + i + 1, j * w + w + i) for j in range(n) for i in range(n)]
        self.ajoute("Eau", P, F)

    def roue(self, c, r, axe="Y", rayons=10, ep=.32, cercle=True, cle="WoodB", n=16):
        """Roue de charrette : jante à section carrée, rayons, moyeu, bandage de fer. axe = direction de l'essieu."""
        m = {"Y": Matrix.Identity(4), "X": Matrix.Rotation(math.pi / 2, 4, "Z"), "Z": Matrix.Rotation(math.pi / 2, 4, "X")}[axe] if isinstance(axe, str) else axe
        with self.a(*c, 0, m):
            def cerceau(k, r0, r1, e):
                P = [(q * math.cos(TAU * i / n), y, q * math.sin(TAU * i / n)) for i in range(n) for q, y in ((r0, -e), (r1, -e), (r1, e), (r0, e))]
                self.ajoute(k, P, [(4 * i + j, 4 * i + (j + 1) % 4, 4 * ((i + 1) % n) + (j + 1) % 4, 4 * ((i + 1) % n) + j) for i in range(n) for j in range(4)])
            cerceau(cle, r * .84, r * .97, ep / 2)
            if cercle:
                cerceau("Trim", r * .965, r, ep / 2 + .03)
            for i in range(rayons):
                a = TAU * (i + .5) / rayons
                self.poutre(cle, (r * .12 * math.cos(a), 0, r * .12 * math.sin(a)), (r * .87 * math.cos(a), 0, r * .87 * math.sin(a)), ep * .55, ep * .5, fin=.8)
            self.cyl("Wood", (0, -ep * 1.1, 0), (0, ep * 1.1, 0), r * .19, r * .16, 9)
            self.cyl("Trim", (0, -ep * 1.35, 0), (0, -ep * 1.05, 0), r * .1, r * .13, 8)


# ------------------------------------------------------------------------------------------------- vantaux
def vantail(m, lw, h, cle="Accent", s=1, style="planches", **_):
    """Battant, gonds en (0, 0, 0). s = 1 : il s'étend vers +x. Le dehors est vers -y."""
    X = lambda a: s * a

    def b(k, x0, x1, y0, y1, z0, z1, g=0.0):
        m.bx(k, min(X(x0), X(x1)), y0, z0, abs(x1 - x0), y1 - y0, z1 - z0, g)
    n = 5
    if style == "jour":                                     # petit carreau en haut
        zc = h * .64
        for i in range(n):
            b(cle, i * lw / n + .02, (i + 1) * lw / n - .02, -.14, .14, m.u(0, .05), zc)
        b(cle, 0, lw * .24, -.14, .14, zc, h), b(cle, lw * .76, lw, -.14, .14, zc, h), b(cle, lw * .24, lw * .76, -.14, .14, h * .9, h)
        b("Glass", lw * .24, lw * .76, -.05, .05, zc, h * .9)
        b("Wood", lw * .48, lw * .52, -.1, .1, zc, h * .9), b("Wood", lw * .24, lw * .76, -.1, .1, h * .765, h * .785)
    else:
        for i in range(n):
            b(cle, i * lw / n + .02, (i + 1) * lw / n - .02, -.14 + m.u(-.02, .02), .14, m.u(0, .05), h - m.u(0, .04))
    fers = (h * .15, h * .5 if style != "jour" else h * .58, h * .84 if style != "jour" else h * .95)
    if style == "croix":                                    # écharpes en Z au dehors
        for z in (h * .12, h * .5, h * .88):
            b("Wood", .1, lw - .1, -.28, -.13, z - .24, z + .24, .015)
        for z0, z1 in ((h * .15, h * .46), (h * .53, h * .84)):
            m.poutre("Wood", (X(.35), -.2, z0), (X(lw - .35), -.2, z1), .13, .42)
        fers = (h * .12, h * .88)
    if style == "panneaux":
        for z0, z1 in ((h * .05, h * .4), (h * .46, h * .94)):
            for a in (.06, .53):
                m.biseau("WoodB", (X(lw * (a + .205)), -.16, (z0 + z1) / 2), (lw * .37, .16, z1 - z0), .07)
    for z in fers:
        b("Trim", 0, lw * (.55 if style == "panneaux" else .82), -.36 if style == "croix" else -.23, -.12, z - .12, z + .12)
        b("Trim", 0, lw * .3, .13, .2, z - .1, z + .1)
        m.cyl("Trim", (0, -.05, z - .25), (0, -.05, z + .25), .1, n=6)
        if style != "panneaux":
            for q in (.15, .42, .69):
                b("Trim", lw * q, lw * q + .13, -.42 if style == "croix" else -.28, -.2, z - .06, z + .06)
    m.anneau("Trim", (X(lw * .88), -.3, h * .43), .25, .05, 8, 4, "Y")
    b("Trim", lw * .84, lw * .92, -.24, .22, h * .49, h * .53)
    for z in (h * .2, h * .78):                             # barres au dedans
        b(cle, .08, lw - .08, .12, .26, z - .2, z + .2)


# ------------------------------------------------------------------------------------------------- export
def exporter(nom, fn, teintes, sous=""):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    m = Maison(nom, teintes)
    fn(m)
    if "--detail" in sys.argv:
        print("   ", sorted(((sum(len(f.verts) - 2 for f in b.faces), k) for k, b in m.groupes.items()), reverse=True)[:14])
    tri = m.finir()
    racine, objs = O.poser(nom, O.vers_meshes(m))
    for o in objs:
        o.data.materials.clear()
        mm = bpy.data.materials.new(o.name)
        mm.use_nodes = True
        mm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*[O._lin(v) for v in m.mailles[o.name][3]], 1)
        o.data.materials.append(mm)
    mn, mx = O.bornes(objs)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.join(O.SORTIE, nom + ".glb"), export_format="GLB", use_selection=True, export_yup=True, export_texcoords=False,
                              export_animations=False, export_image_format="NONE", export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    return m, tri, (mn, mx)
