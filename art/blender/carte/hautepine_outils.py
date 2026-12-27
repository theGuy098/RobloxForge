"""Formes propres à Hautépine, ajoutées à la classe Modele du socle : murs de rondins, planches de pignon, troncs et souches, pilotis,
tabliers, bois de cerf, fourrures, lanternes à brume, pièces mobiles. Même repère que le socle (façade vers -Y, z = 0 au sol)."""
import math

import hautepine_socle as S
from hautepine_socle import (D, TAU, Matrix, Vector, bornes, ciel, cote, exporter, lampes, lerp, lire_manifeste, matiere_blender,  # noqa: F401
                             noise, penche, poser, rendre, sol, vers_meshes)
from hautepine_socle import Modele

PONT = 6.0                      # hauteur commune des tabliers et des passerelles du bourg
VERT_BRUME, ORANGE = (150, 240, 200), (255, 170, 96)
INTERIEUR = dict(AccentB="Tissu", Cloth="Tissu", Peau="Peau", FourB="Peau", FourG="Peau", FourR="Peau", FourN="Peau", FourC="Peau")
PEAUX = {k: "Peau" for k in ("Peau", "FourB", "FourG", "FourR", "FourN", "FourC")}
CLAIR = dict(Wood=(100, 76, 56), WoodB=(150, 116, 82), Sol=(138, 106, 76), _mousse=0)      # bois des intérieurs, plus clair : jamais mouillé
S.MATIERE_PIECE["Peau"] = ("Fabric", "fourrure")


def catalogue():
    """Rend (MODELES, modele) : `@modele("nom", "notes", teintes, tri=..., pieces=..., lods=..., ...)`."""
    liste = []

    def modele(nom, notes, teintes=None, **kw):
        def deco(fn):
            liste.append(dict(dict(nom=nom, fn=fn, notes=notes, teintes=teintes or {}, groupe=nom, visitable=False, interieur=None, metier=None, sol=None,
                                   lot=None, tri=20000, pieces=6, emprise=(40.2, 44.2), lods=()), **kw))
            return fn
        return deco
    return liste, modele


def forme(fn):
    setattr(Modele, fn.__name__, fn)
    return fn


# ------------------------------------------------------------------------------------------------- pièces mobiles
@forme
def mobile(self, nom, fn, x=0.0, y=0.0, z=0.0, rz=0.0, **infos):
    """Pièce livrée à part (roue, cloche, lame) : fn(v) la construit autour de l'origine, posée au pivot (x, y, z) du repère courant."""
    if not hasattr(self, "mobiles"):
        self.mobiles = []
    v = Modele(f"{self.nom}_{nom}", self.teintes)
    v.mousse = 0
    v.fond = -999.0
    fn(v)
    p, a = self.T @ Vector((x, y, z)), self.T.to_3x3() @ Vector((1, 0, 0))
    self.mobiles.append((v, dict(nom=nom, fichier=v.nom + ".glb", pivot=[round(q, 3) for q in p], rot_z=round(math.degrees(math.atan2(a.y, a.x)) + rz, 2), **infos)))


# ------------------------------------------------------------------------------------------------- bois rond
@forme
def rond(self, cle, a, b, r, r1=None, n=8, bouts="Coupe", arc=0.0, seg=1):
    """Rondin de a vers b, bouts coupés clairs, un peu tordu."""
    a, b, r1 = Vector(a), Vector(b), r if r1 is None else r1
    if self.lod:
        n, seg = 5, 1
    d = (b - a).normalized()
    s = d.orthogonal().normalized()
    q = d.cross(s)
    ph, pts, faces = self.u(0, 1), [], []
    for i in range(seg + 1):
        t = i / seg
        o = a.lerp(b, t) + Vector((0, 0, arc * math.sin(math.pi * t)))
        if 0 < i < seg:
            o += (s * self.u(-1, 1) + q * self.u(-1, 1)) * r * .07
        for k in range(n):
            w = TAU * (k + ph) / n
            pts.append(tuple(o + (s * math.cos(w) + q * math.sin(w)) * lerp(r, r1, t) * (1 + .045 * math.sin(3 * w + 5 * t + ph * 9))))
    for i in range(seg):
        faces += [(i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k) for k in range(n)]
    faces += [tuple(range(n))[::-1], tuple(range(seg * n, (seg + 1) * n))]
    self.ajoute(cle, pts, faces)
    if bouts and not self.lod:
        for o, rr, k in ((a, r, -1), (b, r1, 1)):
            c = [tuple(o + d * k * .03 + (s * math.cos(TAU * j / 7) + q * math.sin(TAU * j / 7)) * rr * .86) for j in range(7)]
            f = tuple(range(7)) if k > 0 else tuple(range(7))[::-1]           # disque posé sur le bout plein : une seule face, tournée dehors
            self.ajoute(bouts, c, [f])


@forme
def rondins(self, x0, x1, z0, z1, t=1.2, ouv=(), r=.64, bout=1.0, decal=False, col=True, cle="Rondin", cadre=True, bouts=(True, True)):
    """Mur de rondins empilés (repère du mur : dehors en -y, axe en y = t/2). Les bouts dépassent aux angles ; decal = rangs croisés avec le mur voisin."""
    pas = r * 1.74
    n = max(1, round((z1 - z0) / pas))
    pas = (z1 - z0) / n
    ouv = [tuple(o[:4]) for o in ouv]
    for i in range(n + (1 if decal else 0)):
        z = z0 + pas * (i + (0 if decal else .5))
        a, b = x0 - (bout + self.u(-.25, .25) if bouts[0] else 0), x1 + (bout + self.u(-.25, .25) if bouts[1] else 0)
        if z > z1 - pas * 1.2:                          # les derniers rangs restent sous l'égout
            a, b = max(a, x0 - .25), min(b, x1 + .25)
        rr = r * self.u(.95, 1.07)
        bords = [(a, b)]
        for o in ouv:
            if o[2] - r * .35 < z < o[3] + r * .35:
                bords = [q for p, q_ in bords for q in ((p, min(q_, o[0])), (max(p, o[1]), q_)) if q[1] - q[0] > .25]
        for p, q in bords:
            dy = self.u(-.04, .04)
            self.rond(cle, (p, t / 2 + dy, z), (q, t / 2 - dy, z + self.u(-.03, .03)), rr, rr * self.u(.93, 1.0), 8, "Coupe" if p == a or q == b else None,
                      seg=1)
    if cadre:
        for o in ouv:                                   # tableaux de bois qui ferment les bouts coupés
            for x in (o[0] - .16, o[1] + .16):
                self.bc("Wood", x, t / 2, (o[2] + o[3]) / 2, .34, t + .5, o[3] - o[2] + .3)
            for z, k in ((o[2] - .16, -1), (o[3] + .16, 1)):
                if z > z0 + .3:
                    self.bc("Wood", (o[0] + o[1]) / 2, t / 2, z, o[1] - o[0] + .6, t + .56, .34)
                    b = max(z0, min(z1, z + k * 1.0))       # calage plein jusqu'au rondin entier voisin
                    if abs(b - z) > .1:
                        self.bc("Wood", (o[0] + o[1]) / 2, t / 2, (z + b) / 2, o[1] - o[0] + .3, t * .72, abs(b - z))
    if col and not self.masse:                          # la boîte suit les bouts qui dépassent aux angles
        self._col_ouv(x0 - (bout - .15 if bouts[0] else 0), x1 + (bout - .15 if bouts[1] else 0), z0, z1, 0, t, ouv, z0)


@forme
def planches(self, x0, x1, z0, haut, t=.7, ouv=(), larg=1.35, cle="WoodB", cle2="Wood", col=True, couvre=True, y=0.0, pas_col=3.4, dents=0.0):
    """Mur de planches verticales ; haut = hauteur ou fonction haut(x) (pignon). Couvre-joints sombres devant."""
    H = haut if callable(haut) else (lambda x: haut)
    n = max(1, round((x1 - x0) / larg))
    X = [lerp(x0, x1, i / n) + (self.u(-.16, .16) * larg if 0 < i < n else 0) for i in range(n + 1)]
    pic = max(X, key=H)
    m = (x0 + x1) / 2
    if callable(haut) and H(m) > H(pic) and min(abs(v - m) for v in X) > .02:
        X = sorted(X + [m])
    X = sorted(set(X) | {v for o in ouv for v in o[:2] if x0 < v < x1})
    for a, b in zip(X, X[1:]):
        c = (a + b) / 2
        zs = [(z0 - (self.u(0, dents) if dents else 0), None)]
        for o in sorted(ouv, key=lambda o: o[2]):
            if o[0] - .01 <= c <= o[1] + .01:
                zs = zs[:-1] + ([(zs[-1][0], o[2])] if o[2] > zs[-1][0] + .1 else []) + [(o[3], None)]
        e = self.u(-.06, .06)
        for p, q in zs:
            ha, hb = (H(a), H(b)) if q is None else (q, q)
            if max(ha, hb) - p < .08:
                continue
            ha, hb = max(ha, p + .03), max(hb, p + .03)
            self.hexa(cle, [(a, y + e, p), (b, y + e, p), (b, y + t, p), (a, y + t, p)], [(a, y + e, ha), (b, y + e, hb), (b, y + t, hb), (a, y + t, ha)])
        if couvre and not self.lod and a > x0 + .01 and not any(o[0] - .3 < a < o[1] + .3 for o in ouv):
            self.bx(cle2, a - .11, y - .16, z0 + .02, .22, .2, max(.1, H(a) - z0 - .06))
    if col and not self.masse:
        if callable(haut):
            Hm, z = max(H(v) for v in X), z0
            while z < Hm - .3:
                z2 = min(Hm, z + pas_col)
                q = [v for v in [lerp(x0, x1, i / 60) for i in range(61)] if H(v) >= (z + z2) / 2]
                if q:
                    self._col_ouv(q[0], q[-1], z, z2, y, t, ouv, z0)
                z = z2
        else:
            self._col_ouv(x0, x1, z0, haut, y, t, ouv, z0)


@forme
def _col_ouv(self, x0, x1, z0, z1, y, t, ouv, pied):
    a = x0
    for o in sorted(o for o in ouv if o[2] <= pied + 1.2 and o[3] > z0 + .1):
        if o[0] - a > .1:
            self.col(((a + o[0]) / 2, y + t / 2, (z0 + z1) / 2), (o[0] - a, t, z1 - z0))
        if z1 - o[3] > .1:
            self.col(((o[0] + o[1]) / 2, y + t / 2, (o[3] + z1) / 2), (o[1] - o[0], t, z1 - o[3]))
        a = o[1]
    if x1 - a > .1:
        self.col(((a + x1) / 2, y + t / 2, (z0 + z1) / 2), (x1 - a, t, z1 - z0))


@forme
def fut(self, cle, P, R, n=16, cotes=7, relief=.09, racines=0, evase=1.1, h_evase=3.0, torsion=.12, fin="coupe", dents=1.6, col=True, bas_ferme=True):
    """Tronc ou souche le long des points P (rayons R) : écorce côtelée, pied à contreforts, tête coupée net (cernes), cassée ou en pointe."""
    P = [Vector(p) for p in P]
    if self.lod:
        n = max(7, n // 2)
    o = Vector([self.u(0, 50) for _ in range(3)])
    ph = self.u(0, TAU)
    pts, faces = [], []
    zb = P[0].z
    L = [0.0]
    for a, b in zip(P, P[1:]):
        L.append(L[-1] + (b - a).length)
    ref = Vector((1, 0, 0))
    for i, p in enumerate(P):
        d = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized()
        s = (ref - d * ref.dot(d)).normalized()
        q = d.cross(s)
        for k in range(n):
            w = TAU * k / n + torsion * L[i] * .3
            m = 1 + relief * math.sin(cotes * w + ph) + relief * 1.6 * noise.noise(Vector((math.cos(w) * 1.7, math.sin(w) * 1.7, L[i] * .22)) + o)
            if racines:
                e = math.exp(-max(0, p.z - max(zb, 0)) / h_evase * 2.2)
                m += evase * e * max(0, math.cos(racines * (w - torsion * L[i] * .3) / 2 + ph)) ** 6 + .16 * e
            c = p + (s * math.cos(w) + q * math.sin(w)) * R[i] * m
            if fin == "cassee" and i == len(P) - 1:
                c = c + d * dents * (.5 + .5 * math.sin(k * 2.1 + ph) + self.u(-.3, .5))
            pts.append(tuple(c))
    for i in range(len(P) - 1):
        faces += [(i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k) for k in range(n)]
    faces.append(tuple(range(n))[::-1])
    t = (len(P) - 1) * n
    d = (P[-1] - P[-2]).normalized()
    if fin == "cassee":
        pts.append(tuple(P[-1] - d * dents * .5))
        faces += [(t + k, t + (k + 1) % n, len(pts) - 1) for k in range(n)]
    else:
        faces.append(tuple(range(t, t + n)))
    self.ajoute(cle, pts, faces)
    if fin == "coupe":
        with self.a(m=Matrix.Translation(P[-1]) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()):
            r = R[-1]
            self.tour("Coupe", [(r * .93, -.12), (r * .93, .07), (r * .74, .07), (r * .72, .0), (r * .5, .0), (r * .48, .07), (r * .2, .07), (.02, .03)] if not self.lod else
                      [(r * .9, -.12), (r * .9, .07)], n)
    if col:
        for a, b, r0, r1 in zip(P, P[1:], R, R[1:]):
            if (b - a).length < .05:
                continue
            r = (r0 + r1) / 2 * 1.03
            c = (a + b) / 2
            for k in ((0, 45) if r > 1.6 else (0,)):
                self.col(tuple(c), (r * (1.62 if r > 1.6 else 1.76),) * 2 + (abs(b.z - a.z) + .02,), k)


@forme
def racine(self, p, a, lg, r=.5, cle="Ecorce", serre=.5):
    """Racine qui court au sol depuis p dans la direction a (degrés), et s'enfonce."""
    a = math.radians(a)
    P, x, y = [], p[0], p[1]
    for i in range(6):
        t = i / 5
        P.append((x, y, lerp(p[2], -.45, t ** .6) + .25 * math.sin(i * 2)))
        a += self.u(-serre, serre) * .7
        x, y = x + math.cos(a) * lg / 5, y + math.sin(a) * lg / 5
    D.tube(self, cle, P, lambda t: r * (1 - .8 * t), 5, self.T)


@forme
def champignons(self, x, y, z, rz=0.0, n=3, e=1.0, cle="Champi", pas=.8):
    """Champignons en console, étagés sur un tronc (dos vers +Y)."""
    for i in range(n):
        r = e * self.u(.45, .85)
        with self.a(x + self.u(-.5, .5) * e, y, z + i * pas * e, rz):
            k = 7
            bord = [(r * math.cos(math.pi * (1 + j / (k - 1))) * 1.05, r * math.sin(math.pi * (1 + j / (k - 1)))) for j in range(k)]
            an = [(1.0, .02), (.93, .2), (.5, .46), (.8, -.1), (.3, -.62)]          # bord, lèvre, bosse ; dessous en console
            pts = [(a * q, b * q + .15, h * (.55 + .45 * r / e)) for q, h in an for a, b in bord]
            f = [(o * k + j, o * k + j + 1, h * k + j + 1, h * k + j) for o, h in ((0, 1), (1, 2), (3, 0), (4, 3)) for j in range(k - 1)]
            f += [tuple(range(2 * k, 3 * k)), tuple(range(4 * k, 5 * k))[::-1], (0, k, 2 * k, 3 * k - 1, 2 * k - 1, k - 1, 4 * k - 1, 5 * k - 1, 4 * k, 3 * k)]
            self.ajoute(cle, pts, f)


@forme
def coussin(self, x, y, z, r=.7, cle="Mousse", h=.45):
    """Coussin de mousse bombé, contour irrégulier."""
    j = [self.u(.7, 1.15) for _ in range(9)]
    self.tour(cle, [(r, -.1), (r * .95, h * .35), (r * .6, h * .8), (.03, h)], 9, x, y, z, module=lambda a, t, h_: j[int(a / TAU * 9 + .5) % 9])


# ------------------------------------------------------------------------------------------------- pilotis et tabliers
@forme
def pilotis(self, pts, z1, r=.55, croix=(), z0=0.0, pierre=True):
    """Pieux de rondin sur grosses pierres moussues ; croix = paires d'indices à contreventer."""
    for x, y in pts:
        if pierre:
            self.pierre("Stone", (x, y, z0 - .7), (r * 3.6, r * 3.6, 3.0), self.u(0, 60), .06)
        self.rond("Rondin", (x + self.u(-.1, .1), y, z0 + (.4 if pierre else -2.9)), (x, y, z1), r * 1.08, r, 8, None)
        self.bloc(x, y, z0 - 1, z1, 1.8 * r, 1.8 * r)
        if pierre:
            self.bloc(x, y, z0 - 1, z0 + .75, 3.0 * r, 3.0 * r)
    for i, j in croix:
        (a, b), (c, d) = pts[i], pts[j]
        h = z1 - z0
        self.rond("Wood", (a, b, z0 + h * .22), (c, d, z0 + h * .88), .2, .17, 6, None), self.rond("Wood", (c, d, z0 + h * .22), (a, b, z0 + h * .88), .2, .17, 6, None)
        self.col_rampe((a, b, z0 + h * .22 + .2), (c, d, z0 + h * .88 + .2), .4, .4), self.col_rampe((c, d, z0 + h * .22 + .2), (a, b, z0 + h * .88 + .2), .4, .4)


@forme
def tablier(self, x0, x1, y0, y1, z, axe="X", larg=1.25, solives=True, cle="WoodB", rives=True, col=True, ep=.34, jeu=.05, pas_s=4.5):
    """Plancher de grosses planches ; z = dessus ; axe = direction des planches. Solives rondes et longerons dessous."""
    L, l_ = (y1 - y0, x1 - x0) if axe == "X" else (x1 - x0, y1 - y0)
    n = max(1, round(L / larg))
    for i in range(n):
        a, b = L * i / n + jeu / 2, L * (i + 1) / n - jeu / 2
        e, f = self.u(-.12, .16), self.u(-.12, .16)
        dz = self.u(-.035, .02)
        if axe == "X":
            self.bx(cle, x0 - e, y0 + a, z - ep + dz, x1 - x0 + e + f, b - a, ep, .012)
        else:
            self.bx(cle, x0 + a, y0 - e, z - ep + dz, b - a, y1 - y0 + e + f, ep, .012)
    if solives:
        k = max(2, round(l_ / pas_s) + 1)
        for i in range(k):
            q = lerp(.45, l_ - .45, i / (k - 1))
            if axe == "X":
                self.rond("Rondin", (x0 + q, y0 - .55, z - ep - .36), (x0 + q, y1 + .55, z - ep - .36), .36, .34, 8)
            else:
                self.rond("Rondin", (x0 - .55, y0 + q, z - ep - .36), (x1 + .55, y0 + q, z - ep - .36), .36, .34, 8)
    if col:
        self.bloc((x0 + x1) / 2, (y0 + y1) / 2, z - 1, z, x1 - x0, y1 - y0)


@forme
def rambarde(self, a, b, h=3.4, pas=4.6, col=True, poteaux=(True, True), corde=False):
    """Garde-corps de branches de a à b (points 3D au niveau du pied) : poteaux ronds coupés en biais, lisse tordue, branches croisées."""
    a, b = Vector(a), Vector(b)
    L = math.hypot(b.x - a.x, b.y - a.y)
    n = max(1, round(L / pas))
    up = Vector((0, 0, 1))
    P = [a.lerp(b, i / n) for i in range(n + 1)]
    for i, p in enumerate(P):
        if (i > 0 or poteaux[0]) and (i < n or poteaux[1]):
            self.rond("Rondin", tuple(p - up * .5), tuple(p + up * (h + self.u(.25, .5))), .24, .21, 7, "Coupe")
    for i, (p, q) in enumerate(zip(P, P[1:])):
        if corde:
            for z, f in ((h, .5), (h * .5, .4)):
                D.tube(self, "Paille", [tuple(p.lerp(q, k / 6) + up * (z - f * math.sin(math.pi * k / 6))) for k in range(7)], .11, 5, self.T)
            continue
        self.rond("Wood", tuple(p + up * h), tuple(q + up * (h + self.u(-.08, .08))), .19, .17, 7, None, self.u(-.12, .12), 2)
        d = (q - p).normalized()
        self.rond("Wood", tuple(p + up * .45 + d * .15), tuple(q + up * (h - .3) - d * .15), .12, .1, 6, None, self.u(-.2, .2), 2)
        self.rond("Wood", tuple(q + up * .45 - d * .15), tuple(p + up * (h - .3) + d * .15), .12, .1, 6, None, self.u(-.2, .2), 2)
    if col:
        c, d = (a + b) / 2, b - a
        g = abs(d.z)
        self.col((c.x, c.y, c.z + h / 2), (max(.3, L), .45, h + (0 if g < .5 else min(1.2, g * .3))), math.degrees(math.atan2(d.y, d.x)))


@forme
def montee(self, a, b, larg=5.0, rampe=(-1, 1), poteaux=True, n=None):
    """Escalier de demi-rondins de a (bas) vers b (haut), limons ronds, rambardes de branches ; collision en rampe et garde-corps en boîtes."""
    a, b = Vector(a), Vector(b)
    d = b - a
    H = Vector((d.x, d.y, 0))
    run = H.length
    n = n or max(2, round(d.z / .95))
    with self.a(*a, math.degrees(math.atan2(-H.x, H.y))):
        for i in range(n):
            y, z = run * i / n, d.z * (i + 1) / n
            self.bx("WoodB", -larg / 2 + .1, y - .12, z - .34, larg - .2, run / n + .22, .34, .02)
        for s in (-1, 1):
            self.rond("Rondin", (s * (larg / 2 - .25), -.5, -.75), (s * (larg / 2 - .25), run + .1, d.z - .75), .36, .34, 8, None)
        for s in rampe:
            x = s * (larg / 2 - .1)
            self.rambarde((x, 0, 0), (x, run, d.z), 3.2, 4.4, col=False)
            m = max(1, round(d.z / 2.2))
            for i in range(m):
                self.col((x, run * (i + .5) / m, d.z * (i + .5) / m + 1.7), (.45, run / m, 3.4 + d.z / m * .6))
        self.col_rampe((0, -.6 * run / max(run, 1), 0), (0, run, d.z), larg)


# ------------------------------------------------------------------------------------------------- la bête et sa peau
@forme
def bois_cerf(self, x, y, z, e=1.0, rz=0.0, incl=0.0, cors=4, cle="Os", ecart=1.0, n=5):
    """Paire de bois ; pied à l'origine, montent vers +Z, s'ouvrent selon X, andouillers vers -Y."""
    with self.a(x, y, z, rz, Matrix.Rotation(math.radians(incl), 4, "X"), e):
        for s in (-1, 1):
            k = ecart * self.u(.94, 1.06)
            P = [(.16, 0, 0), (.42 * k, .08, .42), (.92 * k, .16, .95), (1.28 * k, .1, 1.6), (1.36 * k, -.08, 2.3), (1.16 * k, -.3, 2.95)]
            P = [Vector((s * a, b, c)) for a, b, c in P]
            D.tube(self, cle, [tuple(p) for p in P], lambda t: .15 * (1 - .78 * t), 3 if self.lod else n, self.T)
            if self.lod > 1:
                continue
            for i in range(cors):
                t = (.16, .4, .62, .82, .93)[i % 5]
                j = min(4, int(t * 5))
                p = P[j].lerp(P[j + 1], t * 5 - j)
                l_ = (.75, .95, .85, .65, .5)[i % 5] * self.u(.85, 1.15)
                v = Vector((s * (.1 if i else -.05), -.8, .55)) if i < 2 else Vector((s * (.75 if i % 2 else -.25), -.25, .9))
                D.tube(self, cle, [tuple(p), tuple(p + v * l_ * .55 + Vector((0, 0, -.05))), tuple(p + v * l_ + Vector((0, .02, .22 * l_)))], lambda t: .1 * (1 - .8 * t), 3 if self.lod else 4, self.T)


@forme
def loft(self, cle, secs, n=10, haut=(0, 0, 1), bouts=True):
    """Volume lisse le long de sections (point, demi-largeur, demi-hauteur)."""
    H, pts, faces = Vector(haut), [], []
    C = [Vector(q[0]) for q in secs]
    if self.lod:
        n = max(5, n // 2)
    for i, (_, a, b) in enumerate(secs):
        d = (C[min(i + 1, len(C) - 1)] - C[max(i - 1, 0)]).normalized()
        s = d.cross(H)
        s = s.normalized() if s.length > 1e-4 else Vector((1, 0, 0))
        v = s.cross(d).normalized()
        pts += [tuple(C[i] + s * a * math.cos(TAU * k / n) + v * b * math.sin(TAU * k / n)) for k in range(n)]
    for i in range(len(secs) - 1):
        faces += [(i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k) for k in range(n)]
    faces += [tuple(range(n))[::-1], tuple(range((len(secs) - 1) * n, len(secs) * n))]
    self.ajoute(cle, pts, faces)


@forme
def tete_cerf(self, x, y, z, e=1.0, rz=0.0, poil="FourB", cors=4):
    """Trophée mural : écu de bois, encolure, tête tournée vers -Y, oreilles, bois."""
    with self.a(x, y, z, rz, None, e):
        self.ajoute("Wood", [(a, b, c) for b in (-.25, 0) for a, c in ((-.9, .9), (.9, .9), (1.0, -.2), (0, -1.5), (-1.0, -.2))],
                    [(0, 4, 3, 2, 1), (5, 6, 7, 8, 9), (0, 1, 6, 5), (1, 2, 7, 6), (2, 3, 8, 7), (3, 4, 9, 8), (4, 0, 5, 9)])
        self.loft(poil, [((0, -.2, -.35), .62, .85), ((0, -.7, .1), .5, .66), ((0, -1.15, .75), .42, .5), ((0, -1.45, 1.15), .42, .46), ((0, -1.95, 1.05), .33, .36), ((0, -2.5, .75), .22, .24), ((0, -2.75, .62), .16, .17)], 9)
        self.tour("FourN", [(.02, -.1), (.13, -.05), (.13, .05), (.02, .1)], 6, 0, -2.8, .64)
        for s in (-1, 1):
            self.loft(poil, [((s * .32, -1.3, 1.45), .1, .16), ((s * .72, -1.25, 1.62), .08, .2), ((s * 1.08, -1.2, 1.7), .02, .03)], 5)
            self.tour("FourN", [(.01, -.07), (.075, 0), (.01, .07)], 5, s * .34, -1.72, 1.22)
        self.bois_cerf(0, -1.25, 1.5, .95, 0, -8, cors)


PEAU = [(0, 1.0), (.15, .97), (.2, .86), (.56, .8), (.66, .68), (.38, .58), (.33, .1), (.38, -.25), (.68, -.42), (.66, -.56), (.3, -.6), (.12, -.7), (.07, -1.0), (.01, -1.08)]


@forme
def peau(self, cle, x, y, z, w=2.6, h=4.0, m=None, rz=0.0, creux=.18, dos=None, ep=.13):
    """Peau de bête à plat dans le plan XZ (face vers -Y) : contour à pattes et queue. dos = teinte de la bande du dos."""
    j = [self.u(.92, 1.08) for _ in PEAU]
    with self.a(x, y, z, rz, m):
        for k, c, dy in ((1.0, cle, 0.0),) + (((.5, dos, -.09),) if dos else ()):
            P = []
            for (a, b), q in zip(PEAU, j):
                a = a * (1 if k == 1 else min(1, .42 / max(a, .42)) * .62)
                b = b * (1 if k == 1 else .86)
                g = creux * (1 - b * b) * .8
                P += [(-a * w * q, dy, b * h / 2), (-a * w * .45, dy - g * .7, b * h / 2), (0, dy - g, b * h / 2), (a * w * .45, dy - g * .7, b * h / 2), (a * w * q, dy, b * h / 2)][::1 if w > 1.05 else 2]
            nc = 5 if w > 1.05 else 3                   # les petites peaux se contentent de trois colonnes
            F = [(i * nc + s, i * nc + nc + s, i * nc + nc + 1 + s, i * nc + 1 + s) for i in range(len(PEAU) - 1) for s in range(nc - 1)]
            self.toile(c, P, F, ep)


@forme
def peau_tendue(self, cle, x, y, z, w=3.2, h=5.0, rz=0.0, incl=0.0, dos=None, pieds=0.0):
    """Peau lacée dans un cadre de perches ; z = bas du cadre ; pieds = longueur des perches sous le cadre."""
    with self.a(x, y, z, rz, Matrix.Rotation(math.radians(incl), 4, "X")):
        for s in (-1, 1):
            self.rond("Rondin", (s * w / 2, 0, -pieds), (s * w / 2 * .94, 0, h + .6), .17, .14, 7)
        for q in (.1, h):
            self.rond("Rondin", (-w / 2 - .5, .05, q), (w / 2 + .5, .05, q + self.u(-.1, .1)), .14, .13, 7)
        self.peau(cle, 0, 0, h / 2 + .02, w * .62, h * .8, dos=dos, creux=.1)
        for (a, b) in PEAU[2:12:2] + [PEAU[0], PEAU[-1]]:
            for s in (-1, 1):
                p = (s * a * w * .6, 0, h / 2 + b * h * .4)
                q = (s * w / 2 * .97, 0, p[2] + self.u(-.3, .3)) if .2 < a else (p[0], 0, h if b > 0 else .1)
                self.poutre("Paille", p, q, .06)


# ------------------------------------------------------------------------------------------------- lumière de brume
@forme
def lanterne_brume(self, e=1.0, portee=20, col=False):
    """Lanterne à brume, pend de l'origine : chape de fer pointue, globe étiré vert froid, griffes de corne, culot. col = à portée de saut."""
    if col:
        self.bloc(0, 0, -2.0 * e, -.3 * e, 1.05 * e, 1.05 * e)
    with self.a(e=e):
        if self.lod:
            self.tour("Brume", [(.16, -1.5), (.4, -1.0), (.2, -.5)], 6)
        else:
            self.anneau("Trim", (0, 0, -.1), .12, .035, 7, 4, "Y")
            self.tour("Trim", [(.62, -.72), (.66, -.62), (.3, -.36), (.1, -.2), (.05, -.16)], 8)
            self.tour("Brume", [(.12, -1.72), (.32, -1.5), (.42, -1.1), (.34, -.78), (.26, -.66)], 8)
            for i in range(4):
                a = TAU * (i + .5) / 4
                c, s = math.cos(a), math.sin(a)
                D.tube(self, "Os", [(.5 * c, .5 * s, -.62), (.6 * c, .6 * s, -1.05), (.44 * c, .44 * s, -1.55), (.12 * c, .12 * s, -1.86)], lambda t: .075 * (1 - .4 * t), 4, self.T)
            self.tour("Trim", [(.02, -2.08), (.13, -1.94), (.2, -1.78), (.1, -1.68)], 7)
    self.lumiere(0, 0, -1.1 * e, portee * e, 1.1, VERT_BRUME)


@forme
def potence(self, lg=1.5, e=1.0, col=True):
    """Branche fourchue sortant du mur et sa lanterne à brume (remplace la potence de fer du socle)."""
    D.tube(self, "Ecorce", [(0, .1, -.5), (0, -lg * .45, -.1), (0, -lg * .8, .55), (0, -lg * 1.05, 1.0), (0, -lg * 1.3, 1.02)], lambda t: .17 * (1 - .55 * t), 5, self.T)
    D.tube(self, "Ecorce", [(0, -lg * .8, .55), (.12, -lg * 1.0, .3), (.2, -lg * 1.3, .35)], lambda t: .09 * (1 - .6 * t), 4, self.T)
    self.tube("Trim", [(0, -lg * 1.15, 1.05), (0, -lg * 1.15, .62)], .035, 4)
    with self.a(0, -lg * 1.15, .72):
        self.lanterne_brume(e, col=col)


@forme
def falot(self, e=1.0, eteint=False):
    self.lanterne_brume(e)


@forme
def _vantail(self, v, lw, h, s, cle, style):
    """Vantail de refends : planches épaisses, pentures en branche de fer, poignée en andouiller. Styles : planches, losange, chevron."""
    n = 4
    X = [0] + [lw * (i + v.u(-.12, .12)) / n for i in range(1, n)] + [lw]
    X = [x if s > 0 else -x for x in X]
    for a, b in zip(X, X[1:]):
        a, b = min(a, b), max(a, b)
        v.bx(cle, a + .02, -.16, .02, b - a - .04, .28, h - v.u(.02, .1), .012)
    for z in (h * .14, h * .84):
        v.bc("Wood", s * lw / 2, .2, z, lw - .3, .18, .6)
    v.poutre("Wood", (s * .3, .2, h * .2), (s * (lw - .3), .2, h * .79), .18, .45)
    for z in (h * .16, h * .82):
        v.tube("Trim", [(s * .05, -.2, z), (s * lw * .4, -.23, z + .05), (s * lw * .8, -.21, z)], .07, 4)
        v.tube("Trim", [(s * lw * .35, -.22, z + .04), (s * lw * .52, -.22, z + .3), (s * lw * .68, -.2, z + .42)], .05, 4)
        v.tube("Trim", [(s * lw * .42, -.22, z + .04), (s * lw * .56, -.22, z - .24), (s * lw * .7, -.2, z - .34)], .05, 4)
    if style == "losange":
        z = h * .64
        for cl, a, b, y in (("Wood", .85, 1.2, -.2), ("Glass", .62, .95, -.27)):
            v.ajoute(cl, [(s * lw / 2 + p * a, y + q, z + r * b) for q in (0, .2) for p, r in ((-1, 0), (0, -1), (1, 0), (0, 1))],
                     [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)])
        v.bc("Wood", s * lw / 2, -.3, z, .1, .08, 1.9), v.bc("Wood", s * lw / 2, -.3, z, 1.2, .08, .1)
    if style == "chevron":
        for i in range(4):
            z = h * .3 + i * h * .13
            for q in (-1, 1):
                v.poutre("Accent", (s * lw / 2 + q * .02, -.2, z), (s * lw / 2 + q * lw * .4, -.2, z + .7), .12, .34)
    x = s * lw * .86
    v.tube("Os", [(x, -.2, h * .36), (x, -.46, h * .4), (x + s * .05, -.42, h * .47), (x - s * .02, -.2, h * .5)], .075, 5)
    v.bc("Trim", x, .32, h * .43, .18, .26, .6)


@forme
def croix_faitage(self, x, y, z, e=1.0, rz=0.0, cors=3):
    """Épi de faîtage : tête de poutre et bois de cerf dressés."""
    with self.a(x, y, z, rz):
        self.poutre("Wood", (0, 0, -1.6 * e), (0, 0, 1.0 * e), .5 * e, fin=.7)
        self.bois_cerf(0, 0, .7 * e, 1.0 * e, 0, 0, cors)


@forme
def fenetre_bois(self, x0, x1, z0, z1, t=1.2, volets="Accent", carreaux=(2, 2), chapeau=True, dedans=False, applique=False, angle=None):
    """Fenêtre du bourg : petits carreaux du socle sous un chevron de bardeaux et un appui de rondin refendu."""
    self.fenetre(x0, x1, z0, z1, t, volets, carreaux, applique=applique, dedans=dedans, angle=angle)
    if chapeau:
        c, w = (x0 + x1) / 2, (x1 - x0) / 2 + .75
        for s in (-1, 1):
            self.poutre("Wood", (c, -.55, z1 + 1.35), (c + s * w, -.55, z1 + .35), 1.15, .2, g=.02)
            for i in range(3):
                p, q = lerp(-.1, 1.02, i / 3), lerp(-.1, 1.02, (i + 1.15) / 3)
                self.poutre("Roof", (c + s * w * p, -.62, z1 + 1.55 - p), (c + s * w * q, -.62, z1 + 1.48 - q), 1.5, .16, g=.03)
        self.poutre("Wood", (c, -.3, z1 + .2), (c, -.3, z1 + 1.3), .3)


@forme
def bardeaux(self, x0, x1, profil, col=True, **kw):
    """Pan de toit courbe aux réglages du bourg : bardeaux étroits, irréguliers."""
    kw = dict(dict(rang=1.75, larg=1.35, forme="bardeau", ep=.3, autre=.3), **kw)
    self.pan_courbe(x0, x1, profil, col=col, **kw)


@forme
def grand_toit(self, x0, x1, profil, arriere=None, epi=True, faite=None, rives=True, col=True, **kw):
    """Toit à deux pans très pointu, faîtage le long de X ; profil [(y, z)] de l'égout avant au faîte. Rives qui se croisent, épis de bois de cerf."""
    arriere = arriere or [(2 * profil[-1][0] - a, b) for a, b in profil]
    self.bardeaux(x0, x1, profil, col, **kw), self.bardeaux(x1, x0, arriere, col, **kw)
    yf, zf = profil[-1]
    (ya, za) = profil[-2]
    p = (zf - za) / abs(yf - ya)
    self.faitage((x0 - .1, yf, zf + .75), (x1 + .1, yf, zf + .75), .75, p, pas=2.0)
    if rives:
        for x in (x0 + .1, x1 - .1):
            for P in (profil, arriere):
                for a, b in zip(P, P[1:]):
                    self.poutre("Wood", (x, a[0], a[1] + .1), (x, b[0], b[1] + .1), .4, .95, g=.03)
                d = Vector((0, P[-1][0] - P[-2][0], P[-1][1] - P[-2][1])).normalized()
                self.poutre("Wood", (x, yf - d.y * .5, zf - d.z * .5 + .1), (x, yf + d.y * 2.3, zf + d.z * 2.3 + .1), .42, .8, fin=.45)
    if epi:
        for x, s in ((x0, -90), (x1, 90)):
            self.bois_cerf(x + (.1 if s < 0 else -.1), yf, zf + .9, 1.15, 90, 0, 3)


def ytoit(profil):
    """Fonction z -> y du dessous du toit (profil de l'égout au faîte)."""
    def f(z):
        for (a, za), (b, zb) in zip(profil, profil[1:]):
            if z <= zb:
                return lerp(a, b, (z - za) / (zb - za))
        return profil[-1][0]
    return f


def ztoit(profil):
    """Fonction y -> z du dessous du toit, symétrique autour du faîte."""
    yf = profil[-1][0]

    def f(y):
        y = yf - abs(y - yf)
        for (a, za), (b, zb) in zip(profil, profil[1:]):
            if y <= b:
                return lerp(za, zb, (y - a) / (b - a))
        return profil[-1][1]
    return f


@forme
def galet(self, cle, c, w, h, ep=.3, rz=0.0, incl=0.0, n=7):
    """Pierre des champs à plat contre un parement (face vers -Y local) : contour arrondi irrégulier, bord adouci. incl = fruit du parement en degrés."""
    j = [self.u(.86, 1.06) for _ in range(n)]
    ph = self.u(0, 1)
    P = []
    for k, y in ((1.0, .12), (.97, -ep * .55), (.74, -ep)):
        for i in range(n):
            a = TAU * (i + ph) / n
            x, z = math.cos(a), math.sin(a)
            q = (abs(x) ** 2.6 + abs(z) ** 2.6) ** (-1 / 2.6)              # entre le rond et le carré
            P.append((x * q * w / 2 * k * j[i], y, z * q * h / 2 * k * j[i]))
    F = [(a * n + i, a * n + (i + 1) % n, (a + 1) * n + (i + 1) % n, (a + 1) * n + i) for a in range(2) for i in range(n)] + [tuple(range(n))[::-1], tuple(range(2 * n, 3 * n))]
    with self.a(*c, rz, Matrix.Rotation(math.radians(-incl), 4, "X")):
        self.ajoute(cle, P, F)


@forme
def parement(self, f, haut, rang=1.35, larg=1.9, cle="Stone", ep=.3, cle2="StoneB", n=7):
    """Couvre un parement de galets en rangs, sans qu'un seul dépasse du mur. f(z) = (demi-largeur, y du parement) ; z de 0 à haut, centré en x = 0."""
    k = max(1, round(haut / rang))
    for i in range(k):
        z = haut * (i + .5) / k
        w, y = f(z)
        w2, y2 = f(min(haut, z + .5))
        incl = math.degrees(math.atan2(y2 - y, .5)) if haut > z + .5 else 0
        m = max(1, round(2 * w / larg))
        X = [-w] + [lerp(-w, w, (q + self.u(-.2, .2)) / m) for q in range(1, m)] + [w]
        for a, b in zip(X, X[1:]):
            self.galet(cle2 if self.rng.random() < .3 else cle, ((a + b) / 2, y, z), (b - a) * .97, haut / k * self.u(.93, 1.0), ep * self.u(.75, 1.15), 0, incl, n)


@forme
def atre_bois(self, x, y, z, rz, haut, w=7.0, prof=3.2, feu=True, marmite=True, rang=1.35, n=7):
    """Grande cheminée de pierres des champs (foyer vers -Y, mur derrière en +Y à y = 0) : jambages, linteau en tronc, hotte qui s'amincit."""
    with self.a(x, y, z, rz):
        for s in (-1, 1):
            cx = s * (w / 2 - .75)
            self.bc("Stone", cx, -prof / 2, 2.75, 1.5, prof, 5.5)
            with self.a(cx, 0):
                self.parement(lambda h: (.75, -prof), 5.4, rang, 1.6, n=n)
            with self.a(s * w / 2, -prof / 2, 0, 90 * s):
                self.parement(lambda h: (prof / 2 - .05, 0), 5.4, rang * 1.1, 1.8, ep=.22, n=n)
        self.bx("Charbon", -w / 2 + 1, -.35, 0, w - 2, .3, 5.8)
        self.biseau("StoneB", (0, -prof * .68, .14), (w + .7, prof * 1.36, .34), .1)
        self.rond("Ecorce", (-w / 2 - .7, -prof + .1, 5.95), (w / 2 + .7, -prof + .1, 5.95), .72, .66, 10)
        k = haut - z
        self.hexa("Stone", [(-w / 2, -prof - .1, 6.4), (w / 2, -prof - .1, 6.4), (w / 2, 0, 6.4), (-w / 2, 0, 6.4)], [(-w * .28, -prof * .72, k), (w * .28, -prof * .72, k), (w * .28, 0, k), (-w * .28, 0, k)])
        H = k - 6.5
        with self.a(0, 0, 6.5):
            self.parement(lambda h: (w * lerp(.5, .28, min(1, h / H)), -prof * lerp(1.03, .72, min(1, h / H))), H, rang * 1.15, 2.2, ep=.26, n=n)
        if feu:
            self.feu(0, -prof * .5, .3, 1.0)
        if marmite:
            self.chaudron(0, -prof * .55, 2.5, .95, 5.6)
        self.col((0, -prof / 2, k / 2), (w, prof, k))


@forme
def chaudron(self, x, y, z, r=1.0, pend=0.0, cle="Trim"):
    """Chaudron noirci à trois pieds, ventru, lèvre épaisse, soupe sombre ; pend = hauteur (repère courant) où s'accroche sa crémaillère."""
    with self.a(x, y, z):
        self.tour(cle, [(.05, 0), (r * .55, r * .06), (r * .92, r * .42), (r, r * .82), (r * .86, r * 1.22), (r * .8, r * 1.36), (r * .97, r * 1.5), (r * .95, r * 1.6), (r * .78, r * 1.56), (r * .72, r * 1.3)], 14)
        self.tour("Cuir", [(r * .8, r * 1.24), (r * .4, r * 1.3), (.02, r * 1.28)], 12, bouchons=False)
        for i in range(3):
            a = TAU * i / 3 + .5
            self.poutre(cle, (r * .62 * math.cos(a), r * .62 * math.sin(a), r * .3), (r * .8 * math.cos(a), r * .8 * math.sin(a), -r * .28), r * .16, fin=.7)
        for s in (-1, 1):
            self.anneau(cle, (s * r * .98, 0, r * 1.42), r * .13, r * .05, 8, 4, "X")
        if pend:
            self.anneau(cle, (0, 0, r * 1.42), r * 1.0, r * .055, 12, 4, "Y", 0, math.pi)
            self.crochet(0, 0, r * 2.42, pend - z)


@forme
def crochet(self, x, y, z0, z1):
    """Crémaillère : lame de fer à crans, crochet en bas."""
    self.bc("Trim", x, y, (z0 + .3 + z1) / 2, .22, .1, z1 - z0 - .3)
    k = max(2, int((z1 - z0) / .45))
    for i in range(k):
        self.bc("Trim", x + .17, y, lerp(z0 + .5, z1 - .2, i / k), .2, .12, .13)
    self.tube("Trim", [(x, y, z0 + .4), (x, y - .16, z0 + .12), (x, y, z0 - .02), (x, y + .16, z0 + .1)], .05, 4)


@forme
def langue(self, cle, x, y, z, h, r, penche_=(0, 0), n=6):
    """Langue de flamme : ventre bas, pointe qui ondule."""
    ph, dx, dy = self.u(0, TAU), penche_[0], penche_[1]
    P, k = [], 6
    for i in range(k + 1):
        t = i / k
        o = .16 * h * t * math.sin(t * 4.2 + ph)
        P.append((x + dx * t ** 1.5 + o * math.cos(ph), y + dy * t ** 1.5 + o * math.sin(ph), z + h * t))
    D.tube(self, cle, P, lambda t: max(.012, r * (.55 + 1.9 * t) * (1 - t) ** 1.15 * 1.05), n, self.T)


@forme
def feu(self, x, y, z, e=1.0):
    """Foyer vif : lit de cendre et de braises, chenets, bûches entamées, une dizaine de langues à deux teintes."""
    with self.a(x, y, z, e=e):
        self.tour("Charbon", [(1.55, -.05), (1.4, .12), (.8, .2), (.02, .22)], 12, module=lambda a, t, h: 1 + .1 * math.sin(3 * a + 1))
        for i in range(16):
            a, q = self.u(0, TAU), 1.25 * math.sqrt(self.u(.02, 1))
            self.pierre(("Braise", "Charbon", "Braise", "Glow")[i % 4], (q * math.cos(a), q * math.sin(a), .24), (self.u(.24, .42), self.u(.22, .4), self.u(.2, .32)), self.u(0, 90), .1)
        for s in (-1, 1):                                # chenets
            self.poutre("Trim", (s * 1.05, .9, .34), (s * 1.05, -1.15, .34), .13), self.poutre("Trim", (s * 1.05, -1.1, 0), (s * 1.05, -1.1, 1.05), .15), self.pierre("Trim", (s * 1.05, -1.1, 1.12), (.28, .28, .26), 45, .02)
        for a, b, q in (((-1.6, -.45, .55), (1.55, -.3, .6), .25), ((-1.45, .4, .58), (1.6, .5, .56), .27), ((-1.35, -.1, .98), (1.3, .2, 1.02), .24), ((-.9, .55, .95), (.7, -.6, 1.2), .17)):
            self.rond("Ecorce", a, b, q, q * .9, 8), self.rond("Charbon", tuple(Vector(a).lerp(Vector(b), .3)), tuple(Vector(a).lerp(Vector(b), .72)), q * 1.06, q * .98, 8, None)
        for i in range(8):
            a, q = TAU * i / 8 + self.u(-.3, .3), self.u(.45, .95)
            h = self.u(1.0, 1.9)
            self.langue("Flamme", q * 1.15 * math.cos(a), q * .55 * math.sin(a), self.u(.55, .95), h, self.u(.17, .26), (-.35 * math.cos(a), -.2 * math.sin(a)))
        for i, (a, h) in enumerate(((-.38, 2.1), (.12, 2.7), (.5, 1.9))):
            self.langue("Flamme", a, .1 * (i - 1), .85, h, .3), self.langue("Glow", a, -.16 + .1 * (i - 1), .8, h * .58, .2)
    self.lumiere(x, y, z + 1.6 * e, 30, 2.2, (255, 160, 80))


@forme
def lampe_huile(self, x, y, z, lg=1.2, portee=18, k=.9):
    """Petite lampe à huile chaude, pendue à lg sous (x, y, z)."""
    with self.a(x, y, z - lg):
        self.tube("Trim", [(0, 0, lg), (0, 0, .85)], .035, 4), self.anneau("Trim", (0, 0, .42), .44, .035, 10, 4, "Y", 0, math.pi)
        self.tour("Cuivre", [(.02, -.2), (.3, -.12), (.42, .08), (.34, .24), (.12, .3)], 10), self.tour("Trim", [(.5, .8), (.46, .88), (.1, 1.02), (.03, 1.0)], 10)
        self.langue("Glow", 0, 0, .28, .42, .085, n=5)
    self.lumiere(x, y, z - lg + .3, portee, k, ORANGE)


@forme
def table_souche(self, x, y, z=0.0, r=1.5, h=3.0):
    """Table taillée dans une souche."""
    with self.a(x, y, z):
        self.fut("Ecorce", [(0, 0, 0), (0, 0, h * .5), (0, 0, h)], [r * .8, r * .74, r * .95], 14, 6, .08, 5, .5, 1.2, col=False)
    self.bloc(x, y, z, z + h, r * 1.7, r * 1.7)


@forme
def hache(self, x, y, z, rz=0.0, incl=0.0, e=1.0):
    """Hache ; origine au tranchant, manche vers +X et le haut (incl en degrés)."""
    with self.a(x, y, z, rz, Matrix.Rotation(math.radians(-incl), 4, "Y"), e):
        self.poutre("Coupe", (-.25, 0, .55), (3.2, 0, .7), .2, .28, arc=.12)
        self.ajoute("Trim", [(-.5, -.16, .95), (.12, -.16, .85), (.12, .16, .85), (-.5, .16, .95), (-.62, -.02, -.15), (.5, -.02, -.1), (.5, .02, -.1), (-.62, .02, -.15)],
                    [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)])


@forme
def grumes(self, x, y, rz=0.0, lg=14.0, r=1.0, base=4, rangs=3, cle="Ecorce"):
    """Tas de troncs couchés le long de X local, calés par des pieux ; bouts clairs."""
    with self.a(x, y, 0, rz):
        for k in range(rangs):
            for i in range(base - k):
                rr = r * self.u(.84, 1.08)
                yy, z = (i - (base - k - 1) / 2) * r * 2.04, r * .92 + k * r * 1.74
                a, b = self.u(-.8, .8), self.u(-.8, .8)
                self.rond(cle, (-lg / 2 + a, yy, z), (lg / 2 + b, yy + self.u(-.12, .12), z), rr, rr * .9, 10)
        for k in range(rangs):
            self.bloc(0, 0, k * r * 1.74, (k + 1) * r * 1.74 + .1, lg + .4, (base - k) * r * 2.04)
        for s in (-1, 1):
            for q in (-1, 1):
                self.rond("Rondin", (s * lg * .3, q * (base * r * 1.02 + .2), -2), (s * lg * .3, q * (base * r * 1.02 + .35), r * 2.4), .24, .2, 7)


@forme
def toit_conique(self, x, y, profil, z=0.0, n=14, col=True, rang=1.7, larg=1.35, courbe=(0, 0), **kw):
    """Flèche ronde de bardeaux ; profil [(rayon, z)] de l'égout à la pointe ; courbe = déport de la pointe (bonnet tordu)."""
    L = [0.0]
    for a, b in zip(profil, profil[1:]):
        L.append(L[-1] + math.dist(a, b))

    def f(s, v):
        d = v * L[-1]
        k = next((i for i in range(len(L) - 1) if L[i + 1] >= d - 1e-9), len(L) - 2)
        t = (d - L[k]) / (L[k + 1] - L[k])
        r, h = max(.02, lerp(profil[k][0], profil[k + 1][0], t)), lerp(profil[k][1], profil[k + 1][1], t)
        o = max(0, (v - .35) / .65) ** 2
        return r * math.cos(TAU * s) + courbe[0] * o, r * math.sin(TAU * s) + courbe[1] * o, h
    with self.a(x, y, z):
        self.couverture(f, n, (len(profil) - 1) * 2, ferme=True, **dict(dict(rang=rang, larg=larg, forme="bardeau", ep=.3, autre=.3), **kw))
        if col:
            for (a, za), (b, zb) in zip(profil, profil[1:]):
                k = max(1, round((zb - za) / 5))
                for i in range(k):
                    r = lerp(a, b, (i + .5) / k)
                    if r > .5:
                        for w in ((0, 45) if r > 2 else (0,)):
                            self.bloc(0, 0, lerp(za, zb, i / k), lerp(za, zb, (i + 1) / k), 1.62 * r, 1.62 * r, w)


@forme
def raccord(self, x, y, z, rz):
    """Bord de tablier libre où une passerelle se branche ; rz = direction de sortie en degrés (repère local)."""
    if not hasattr(self, "raccords"):
        self.raccords = []
    p, a = self.T @ Vector((x, y, z)), self.T.to_3x3() @ Vector((math.cos(math.radians(rz)), math.sin(math.radians(rz)), 0))
    self.raccords.append(dict(position=[round(q, 2) for q in p], rot_z=round(math.degrees(math.atan2(a.y, a.x)) % 360, 1), largeur=6.0))


def lame(v, r=4.0, dents=26, ep=.16, moyeu=True, cle="Etain"):
    """Lame de scie ronde, axe X, centrée sur l'origine."""
    n = dents * 2
    P = []
    for i in range(n):
        q = r if i % 2 else r * .885
        a = TAU * (i + (.75 if i % 2 else 0)) / n
        P.append((q * math.cos(a), q * math.sin(a)))
    v.ajoute(cle, [(x, a, b) for x in (-ep / 2, ep / 2) for a, b in P] + [(-ep / 2, 0, 0), (ep / 2, 0, 0)],
             [((i + 1) % n, i, 2 * n) for i in range(n)] + [(n + i, n + (i + 1) % n, 2 * n + 1) for i in range(n)] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)])
    if moyeu:
        m = Matrix.Rotation(math.pi / 2, 4, "Y")
        v.tour("Trim", [(.02, -.3), (r * .2, -.3), (r * .24, -.2), (r * .24, .2), (r * .2, .3), (.02, .3)], 12, m=m)
        for i in range(6):
            a = TAU * i / 6
            v.bc("Trim", 0, r * .52 * math.cos(a), r * .52 * math.sin(a), ep + .1, .3, .3)


def engrenage(v, x, r, dents, ep=.5, cle="WoodB"):
    """Roue dentée de bois, axe X : couronne, croisillon, dents."""
    n = 16
    with v.a(x, 0, 0, 0, Matrix.Rotation(math.pi / 2, 4, "Y")):
        P = [(r * .72, -ep / 2), (r * .94, -ep / 2), (r * .94, ep / 2), (r * .72, ep / 2)]
        pts = [(a * math.cos(TAU * i / n), a * math.sin(TAU * i / n), z) for i in range(n) for a, z in P]
        v.ajoute(cle, pts, [(i * 4 + j, (i + 1) % n * 4 + j, (i + 1) % n * 4 + (j + 1) % 4, i * 4 + (j + 1) % 4) for i in range(n) for j in range(4)])
        for i in range(2):
            v.bc("Wood", 0, 0, 0, r * 1.75, .5, ep * .8, 90 * i)
        for i in range(dents):
            with v.a(0, 0, 0, 360 * i / dents):
                v.bc("Coupe", r * .98, 0, 0, r * .16, .32, ep * .7)


# ------------------------------------------------------------------------------------------------- souche habitée
@forme
def souche_creuse(self, x, y, R, ep, z0, z1, ouv=(), racines=9, evase=2.6, h_evase=3.4, relief=.05, nz=8, pas=10.0, cle="Ecorce", dedans="WoodB", col=True, elargi=0.0):
    """Mur rond taillé dans une souche géante. ouv = [(angle0, angle1, bas, haut)] en degrés ; le pied à contreforts s'efface devant les ouvertures basses."""
    A = sorted({round(360 * i / round(360 / pas), 3) for i in range(round(360 / pas))} | {q % 360 for o in ouv for q in o[:2]})
    A = [a for i, a in enumerate(A) if i == 0 or a - A[i - 1] > 1.2 or any(abs(a - q % 360) < 1e-6 for o in ouv for q in o[:2])]
    zp = max(0.0, z0)
    Z = sorted({z0, z1, *([zp + .9, zp + 2.0] if evase else []), *(lerp(zp, z1, i / nz) for i in range(1, nz)), *(q for o in ouv for q in o[2:4] if z0 < q < z1)})
    Z = [q for i, q in enumerate(Z) if i == 0 or q - Z[i - 1] > .35 or q in (z1,) or any(abs(q - w) < 1e-6 for o in ouv for w in o[2:4])]
    n, o_ = len(A), Vector([self.u(0, 50) for _ in range(3)])
    ph = self.u(0, 360)

    def dans(a, z):
        return any(((a - o[0]) % 360) < (o[1] - o[0]) % 360 and o[2] < z < o[3] for o in ouv)

    def rayon(a, z):
        w = math.radians(a)
        pr = 1.0                                        # effacement près d'une porte
        for o in ouv:
            if o[2] < zp + 1.5:
                c = (o[0] + ((o[1] - o[0]) % 360) / 2) % 360
                d = abs((a - c + 180) % 360 - 180) - ((o[1] - o[0]) % 360) / 2
                pr = min(pr, max(0.0, min(1.0, (d - 1) / 14)))
        e = math.exp(-max(0, z - zp) / h_evase * 1.6)
        k = relief * (math.sin(racines * w * 2 + ph) + 1.5 * noise.noise(Vector((math.cos(w) * 2.4, math.sin(w) * 2.4, z * .13)) + o_))
        g = max(0, math.cos(racines * (w - .04 * z) / 2 + ph)) ** 4
        return R * (1 + k * (.35 + .65 * pr)) + pr * evase * e * (.25 + .95 * g) + elargi * ((z - z0) / (z1 - z0)) ** 2
    for c, r0, r1 in ((cle, None, lambda a, z: R - ep + .22), (dedans, lambda a, z: R - ep + .2, lambda a, z: R - ep + .06 * noise.noise(Vector((a * .2, z * .2, 3)))) if dedans else (None, None, None)):
        if not c:
            continue
        r0 = r0 or rayon
        pts, num, F = [], {}, []

        def P(i, j, k):
            i %= n
            if (i, j, k) not in num:
                q = (r0 if k == 0 else r1)(A[i], Z[j])
                num[i, j, k] = len(pts)
                pts.append((x + q * math.cos(math.radians(A[i])), y + q * math.sin(math.radians(A[i])), Z[j]))
            return num[i, j, k]
        plein = lambda i, j: 0 <= j < len(Z) - 1 and not dans((A[i % n] + ((A[(i + 1) % n] - A[i % n]) % 360) / 2) % 360, (Z[j] + Z[j + 1]) / 2)
        for i in range(n):
            for j in range(len(Z) - 1):
                if not plein(i, j):
                    continue
                F += [(P(i, j, 0), P(i + 1, j, 0), P(i + 1, j + 1, 0), P(i, j + 1, 0)), (P(i + 1, j, 1), P(i, j, 1), P(i, j + 1, 1), P(i + 1, j + 1, 1))]
                for di, dj, a, b in ((-1, 0, (i, j + 1), (i, j)), (1, 0, (i + 1, j), (i + 1, j + 1)), (0, -1, (i, j), (i + 1, j)), (0, 1, (i + 1, j + 1), (i, j + 1))):
                    if not plein(i + di, j + dj):
                        F.append((P(*a, 0), P(*a, 1), P(*b, 1), P(*b, 0))[::-1])
        self.ajoute(c, pts, F)
    if col:
        B = sorted({q % 360 for o in ouv for q in o[:2]}) or [0.0]
        rm = R - ep / 2 + .15
        for a, b in zip(B, B[1:] + [B[0] + 360]):
            k = max(1, round((b - a) / 27))
            for i in range(k):
                c, d = lerp(a, b, (i + .5) / k), (b - a) / k
                w = 2 * (rm + ep * .35) * math.tan(math.radians(d / 2))
                bas = [(z0, z1)]
                for o in ouv:
                    if ((c - o[0]) % 360) < (o[1] - o[0]) % 360:
                        bas = [q for p, h in bas for q in ((p, min(h, o[2])), (max(p, o[3]), h)) if q[1] - q[0] > .2]
                for p, h in bas:
                    self.bloc(x + rm * math.cos(math.radians(c)), y + rm * math.sin(math.radians(c)), p, h, w, ep + .3, c + 90)


@forme
def sol_rond(self, x, y, R, z, larg=1.5, cle="Sol", ep=.14):
    """Plancher rond de planches coupées à l'arc ; z = dessus."""
    k = round(2 * R / larg)
    for i in range(k):
        a, b = -R + 2 * R * i / k, -R + 2 * R * (i + 1) / k
        wa, wb = math.sqrt(max(0, R * R - a * a)), math.sqrt(max(0, R * R - b * b))
        P = [(x - wa, y + a + .02), (x + wa, y + a + .02), (x + wb, y + b - .02), (x - wb, y + b - .02)]
        dz = self.u(-.02, 0)
        self.hexa(cle, [(*p, z - ep) for p in P], [(*p, z + dz) for p in P])


@forme
def enseigne(self, x, y, z, motif, rz=0.0, w=2.6, h=2.2, bras=3.4):
    """Panneau pendu à une branche ; motif(m) dessine sur ses deux faces autour de l'origine (plan XZ, face vers -Y)."""
    with self.a(x, y, z, rz):
        D.tube(self, "Ecorce", [(0, .2, .1), (0, -bras * .5, .6), (0, -bras, .5), (0, -bras - .7, .95)], lambda t: .26 * (1 - .6 * t), 6, self.T)
        with self.a(0, -bras * .62, -h / 2 - .55, 90):
            for s in (-1, 1):
                self.tube("Trim", [(s * w * .36, 0, h / 2 - .1), (s * w * .34, 0, h / 2 + .95)], .04, 4)
            n = 5
            for i in range(n):
                a = -w / 2 + w * i / n
                dz = .16 * math.cos((i + .5 - n / 2) * 1.1)
                self.bx("WoodB", a + .02, -.13, -h / 2 - dz, w / n - .04, .26, h + dz * 2, .015)
            for q in (-.32, .32):
                self.bc("Wood", 0, 0, q * h, w + .1, .36, .2)
            motif(self)
            with self.a(0, 0, 0, 180):
                motif(self)
            self.bloc(0, 0, -h / 2, h / 2, w, .5)
