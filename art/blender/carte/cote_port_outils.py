"""Socle du domaine cote_port : formes, composants de bord de mer, exports, LOD, manifeste, rendus relus depuis les GLB.

1 unité = 1 stud, Z vers le haut, façade vers -Y, base à z = 0. Une pièce = une matière (Wall, Stone, Roof...).
Repère local d'une façade : x le long du mur, y vers l'intérieur (l'extérieur est vers -Y), z vers le haut.
Toutes les faces sont orientées (Roblox ne dessine pas le dos des faces) ; les rendus d'aperçu montrent ces défauts.
"""
import json
import math
import os
import random
import sys
import time
from contextlib import contextmanager

import bpy  # doit précéder bmesh avec le module Python
import bmesh
from mathutils import Matrix, Vector

ICI = os.path.dirname(os.path.abspath(__file__))
ART = os.path.dirname(os.path.dirname(ICI))
sys.path.insert(0, os.path.join(ART, "blender", "batiments"))
OUT = os.path.join(ART, "export", "carte", "cote_port")
PREVIEW = os.path.join(ART, "preview", "carte")
TAU, PI = math.tau, math.pi
TRI_PIECE = 10000

# Couleurs de la région (REFONTE_CARTE §6.3) : craie D8D3C4, ardoise 3E4E59, accent phare E8A24A.
COUL = {
    "Wall": (236, 230, 216), "Stone": (240, 231, 210), "Roof": (74, 92, 104), "Wood": (172, 158, 138), "WoodB": (104, 88, 74),
    "Trim": (62, 64, 68), "Rope": (190, 168, 128), "Accent": (138, 158, 146), "Glow": (255, 170, 78), "Glass": (170, 196, 200),
    "Moss": (96, 118, 70), "Sail": (226, 214, 190), "Sand": (216, 200, 166), "Foliage_A": (120, 132, 84), "Foliage_B": (186, 180, 120),
}
# Texture (MaterialVariant RF_<nom>, art/blender/batiments/textures.py) proposée pour chaque pièce.
TEX = {"Wall": "platre", "Stone": "pierre_taille", "Roof": "pierre_lisse", "Wood": "bois", "WoodB": "bois", "Trim": "metal_martele",
       "Rope": None, "Accent": "cuivre", "Glow": None, "Glass": None, "Moss": "gazon", "Sail": "papier", "Sand": "platre",
       "Foliage_A": None, "Foliage_B": None}
PIECES = {
    "Wall": "chaux ou craie lisse", "Stone": "craie appareillée", "Roof": "ardoise (sur les maisons : aussi les petites ferrures)",
    "Wood": "bois flotté blanchi", "WoodB": "bois sombre, coques goudronnées", "Trim": "fer noir", "Rope": "cordages et filets",
    "Accent": "cuivre verdi, bois peint", "Glow": "lumière (Neon)", "Glass": "vitres transparentes", "Moss": "algues, coquillages",
    "Sail": "toile, papier, drapeaux", "Sand": "sable", "Foliage_A": "herbe, dessous", "Foliage_B": "herbe, dessus",
}


def lerp(a, b, t):
    return a + (b - a) * t


def rot(rx=0.0, ry=0.0, rz=0.0):
    """Rotation 3x3, en degrés."""
    r = math.radians
    return Matrix.Rotation(r(rz), 3, "Z") @ Matrix.Rotation(r(ry), 3, "Y") @ Matrix.Rotation(r(rx), 3, "X")


class A:
    """Un modèle en cours : pièces (bmesh), pile de transformations, hasard à graine fixe, collisions, points utiles."""

    def __init__(self, nom, coul=None, tex=None, alias=None, lod=0, petit=False):
        """lod : 0 complet, 1 moyen (d = False), 2 lointain (loin = True : silhouette seule, le menu détail n'est pas construit)."""
        self.nom, self.lod, self.d, self.loin = nom, lod, not lod, lod == 2 and not petit
        self.coul, self.tex = {**COUL, **(coul or {})}, {**TEX, **(tex or {})}
        self.alias = alias or {}
        self.bms, self.cols, self.points, self.porte = {}, [], [], None
        self.T, self.ouv = Matrix.Identity(4), []
        self.rng = random.Random(f"{nom}-1")

    # -- transformations ----------------------------------------------------------------------
    @contextmanager
    def at(self, x=0.0, y=0.0, z=0.0, rz=0.0, rx=0.0, ry=0.0, e=1.0):
        t = self.T
        self.T = t @ Matrix.Translation((x, y, z)) @ rot(rx, ry, rz).to_4x4() @ Matrix.Scale(e, 4)
        try:
            yield self
        finally:
            self.T = t

    def u(self, a, b):
        return self.rng.uniform(a, b)

    def bm(self, p):
        p = self.alias.get(p, p)
        if p not in self.bms:
            assert p in self.coul, p
            self.bms[p] = bmesh.new()
        return self.bms[p]

    def tris(self):
        return {p: sum(len(f.verts) - 2 for f in b.faces) for p, b in self.bms.items() if b.faces}

    # -- informations de jeu ------------------------------------------------------------------
    def col(self, c, s, rz=0.0, pente=0.0):
        """Boîte de collision : centre et taille locaux, rz en degrés, pente (degrés) autour de l'axe X local."""
        w = self.T @ Vector(c)
        ang = math.degrees(self.T.to_euler().z)
        self.cols.append({"centre": [round(v, 2) for v in w], "taille": [round(v, 2) for v in s], "rz": round(ang + rz, 1),
                          "pente": round(pente, 1)})

    def rampe(self, a, b, larg, ep=0.6):
        """Collision en pente de a vers b (points locaux, dessus de la rampe) ; monte vers +Y local de la boîte."""
        a, b = self.T @ Vector(a), self.T @ Vector(b)
        d = b - a
        hor = math.hypot(d.x, d.y)
        rz, pe = math.atan2(-d.x, d.y), math.atan2(d.z, hor)
        n = Matrix.Rotation(rz, 3, "Z") @ Matrix.Rotation(pe, 3, "X") @ Vector((0, 0, 1))
        c = (a + b) / 2 - n * (ep / 2)
        self.cols.append({"centre": [round(v, 2) for v in c], "taille": [larg, round(d.length, 2), ep], "rz": round(math.degrees(rz), 1),
                          "pente": round(math.degrees(pe), 1)})

    def point(self, nom, typ, x, y, z=0.0, **kw):
        w = self.T @ Vector((x, y, z))
        self.points.append({"nom": nom, "type": typ, "pos": [round(v, 2) for v in w], **kw})

    # -- faces --------------------------------------------------------------------------------
    def petit_(self, pts, k=1.0):
        """Vrai si l'ensemble de points est trop menu pour la version lointaine."""
        e = sorted(max(q[i] for q in pts) - min(q[i] for q in pts) for i in range(3))
        return self.loin and (e[2] < 2.2 * k or e[1] < 0.9 * k)

    def face(self, p, pts, n=None):
        """Face orientée : n = direction locale vers laquelle elle regarde. Une vitre allumée reçoit un fond de bois opaque."""
        pts = [Vector(q) for q in pts]
        if self.loin and p == "Glass":
            p = "Roof"
        if n is not None and (p == "Glow" or (p == "Glass" and self.lod)):
            e = Vector(n).normalized() * 0.05
            self.face("Wood" if p == "Glow" else "Roof", [q - e for q in pts], n)
        if n is not None:
            m = Vector()
            for i, q in enumerate(pts):
                m += q.cross(pts[(i + 1) % len(pts)])
            if m.dot(Vector(n)) < 0:
                pts.reverse()
        bm = self.bm(p)
        try:
            bm.faces.new([bm.verts.new(self.T @ q) for q in pts])
        except ValueError:
            pass

    def deux(self, p, pts, ep=0.03):
        """Feuille mince à deux faces, écartées de ep pour ne jamais se confondre."""
        pts = [Vector(q) for q in pts]
        if self.petit_(pts):
            return
        m = Vector()
        for i, q in enumerate(pts):
            m += q.cross(pts[(i + 1) % len(pts)])
        e = m.normalized() * ep / 2
        self.face(p, [q + e for q in pts])
        self.face(p, [q - e for q in reversed(pts)])

    def brin(self, p, a, b, t, ep=0.06):
        """Ruban épais de a vers b (t = demi-largeur) : section en triangle, fermée sur ses trois côtés.
        Deux feuilles dos à dos laissaient voir leur envers par la tranche."""
        a, b, t = Vector(a), Vector(b), Vector(t)
        o = t.cross(b - a)
        if o.length < 1e-6:
            return
        o = o.normalized() * ep
        self.solide(p, [a - t, a + t, a + o, b - t, b + t, b + o], [(0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)])

    def solide(self, p, pts, faces, sans=()):
        """Solide convexe : faces tournées vers l'extérieur."""
        pts = [Vector(q) for q in pts]
        if self.petit_(pts):
            return
        c = sum(pts, Vector()) / len(pts)
        bm = self.bm(p)
        vs = [bm.verts.new(self.T @ q) for q in pts]
        for k, f in enumerate(faces):
            if k in sans:
                continue
            m = Vector()
            for i in range(len(f)):
                m += pts[f[i]].cross(pts[f[(i + 1) % len(f)]])
            g = sum((pts[i] for i in f), Vector()) / len(f)
            bm.faces.new([vs[i] for i in (f if m.dot(g - c) >= 0 else f[::-1])])

    CUBE = [(-1, -1, -1), (1, -1, -1), (1, 1, -1), (-1, 1, -1), (-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)]
    CUBE_F = {"z-": (0, 3, 2, 1), "z+": (4, 5, 6, 7), "y-": (0, 1, 5, 4), "x+": (1, 2, 6, 5), "y+": (2, 3, 7, 6), "x-": (3, 0, 4, 7)}

    def boite(self, p, c, s, r=None, j=0.0, sans="", haut=None):
        """Boîte de centre c. j = irrégularité des coins (studs). sans = faces cachées, ex. "y+ z-". haut = section haute (sx, sy)."""
        sx, sy, sz = (v / 2 for v in s)
        hx, hy = (haut[0] / 2, haut[1] / 2) if haut else (sx, sy)
        c, u = Vector(c), self.rng.uniform
        pts = []
        for x, y, z in self.CUBE:
            q = Vector((x * (sx if z < 0 else hx), y * (sy if z < 0 else hy), z * sz))
            if j:
                q += Vector((u(-j, j), u(-j, j), u(-j, j)))
            pts.append(c + (r @ q if r else q))
        ks = list(self.CUBE_F)
        self.solide(p, pts, list(self.CUBE_F.values()), [ks.index(k) for k in sans.split()])

    def poutre(self, p, a, b, l, h=None, ch=0.0, haut=(0, 0, 1), j=0.0, l2=None, h2=None):
        """Poutre de a vers b, largeur l, hauteur h ; ch = chanfrein des quatre arêtes ; l2, h2 = section au bout b."""
        h = h or l
        l2, h2 = l2 or l, h2 or h
        a, b = Vector(a), Vector(b)
        d = (b - a).normalized()
        up = Vector(haut)
        if abs(d.dot(up)) > 0.97:
            up = Vector((0, 1, 0)) if abs(d.y) < 0.9 else Vector((1, 0, 0))
        s = d.cross(up).normalized()
        v = s.cross(d)
        ch = ch if self.d else 0

        def sec(o, ll, hh):
            x, y = ll / 2, hh / 2
            q = [(-x, -y), (x, -y), (x, y), (-x, y)] if not ch else [(-x + ch, -y), (x - ch, -y), (x, -y + ch), (x, y - ch), (x - ch, y), (-x + ch, y), (-x, y - ch), (-x, -y + ch)]
            return [o + s * (m + self.u(-j, j)) + v * (n + self.u(-j, j)) for m, n in q]
        A_, B_ = sec(a, l, h), sec(b, l2, h2)
        n = len(A_)
        self.solide(p, A_ + B_, [tuple(range(n)), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)])

    def extrude(self, p, poly, vec, bouts=(True, True)):
        """Polygone plan (concave permis) tiré suivant vec."""
        P, v = [Vector(q) for q in poly], Vector(vec)
        if self.petit_(P + [q + v for q in P], 1.4):
            return
        m = Vector()
        for i, q in enumerate(P):
            m += q.cross(P[(i + 1) % len(P)])
        if m.dot(v) > 0:
            P.reverse()
        bm = self.bm(p)
        A_, B_ = [bm.verts.new(self.T @ q) for q in P], [bm.verts.new(self.T @ (q + v)) for q in P]
        if bouts[0]:
            bm.faces.new(A_)
        if bouts[1]:
            bm.faces.new(B_[::-1])
        for i in range(len(P)):
            j = (i + 1) % len(P)
            bm.faces.new((A_[j], A_[i], B_[i], B_[j]))

    def revol(self, p, c, prof, n=12, r=None, mod=None, bouts=True):
        """Révolution d'un profil [(rayon, z)] de bas en haut (extérieur à droite du profil). r = rotation 3x3. mod(angle, z).
        Un profil fermé (premier point = dernier) donne un anneau."""
        bouts = bouts and prof[0] != prof[-1]
        n = n if self.d else max(5, int(n * 0.55))
        if self.loin:
            if max(q[0] for q in prof) < 1.3:
                return
            n = max(5, int(n * 0.8))
        bm, c = self.bm(p), Vector(c)
        an = []
        for rr, z in prof:
            if rr < 1e-4:
                q = Vector((0, 0, z))
                an.append([bm.verts.new(self.T @ (c + (r @ q if r else q)))])
                continue
            ring = []
            for i in range(n):
                t = TAU * i / n
                k = rr * (mod(t, z) if mod else 1)
                q = Vector((k * math.cos(t), k * math.sin(t), z))
                ring.append(bm.verts.new(self.T @ (c + (r @ q if r else q))))
            an.append(ring)
        for X, Y in zip(an, an[1:]):
            for i in range(n):
                k = (i + 1) % n
                vs = (X[0], Y[k], Y[i]) if len(X) == 1 else (X[i], X[k], Y[0]) if len(Y) == 1 else (X[i], X[k], Y[k], Y[i])
                if len(X) > 1 or len(Y) > 1:
                    bm.faces.new(vs)
        if bouts and len(an[0]) > 1:
            bm.faces.new(an[0][::-1])
        if bouts and len(an[-1]) > 1:
            bm.faces.new(an[-1])

    def tube(self, p, pts, r, n=6, bouts=True, ferme=False):
        """Tube le long d'une ligne ; r = rayon ou fonction de t (0..1)."""
        n = n if self.d else max(3, n - 3)
        P = [Vector(q) for q in pts]
        if self.loin:
            if (max(r(0), r(1)) if callable(r) else r) < 0.45:
                return
            P = P if ferme or len(P) < 4 else [P[0], P[len(P) // 3], P[2 * len(P) // 3], P[-1]]
        if not self.d and len(P) > 5:
            P = P[::2] + ([P[-1]] if len(P) % 2 == 0 and not ferme else [])
        rr = r if callable(r) else (lambda t: r)
        bm, m, ref, an = self.bm(p), len(P), None, []
        if ferme:                                                   # boucle plane : la section suit la normale du plan, sans vrille
            ref = sum((q.cross(P[(i + 1) % m]) for i, q in enumerate(P)), Vector())
            ref = ref.normalized() if ref.length > 1e-6 else None
        for i, q in enumerate(P):
            d = (P[(i + 1) % m] - P[i - 1]) if ferme else (P[min(i + 1, m - 1)] - P[max(i - 1, 0)])
            d.normalize()
            if ref is None:
                ref = d.orthogonal()
            ref = (ref - d * ref.dot(d))
            ref = ref.normalized() if ref.length > 1e-5 else d.orthogonal().normalized()
            o, e = d.cross(ref), rr(i / max(1, m - 1))
            an.append([bm.verts.new(self.T @ (q + (ref * math.cos(TAU * k / n) + o * math.sin(TAU * k / n)) * e)) for k in range(n)])
        for i in range(m if ferme else m - 1):
            X, Y = an[i], an[(i + 1) % m]
            for k in range(n):
                bm.faces.new((X[k], X[(k + 1) % n], Y[(k + 1) % n], Y[k]))
        if bouts and not ferme:
            bm.faces.new(an[0][::-1])
            bm.faces.new(an[-1])

    def nappe(self, p, g, deux=True, ferme_v=False):
        """Surface g[i][j] ; deux = visible des deux côtés (deux feuilles écartées de 0,03)."""
        g = [[Vector(q) for q in l] for l in g]
        if self.petit_([q for l in g for q in l], 2):
            return
        bm = self.bm(p)
        I, J = len(g), len(g[0])

        def nor(i, j):
            du = g[min(i + 1, I - 1)][j] - g[max(i - 1, 0)][j]
            dv = g[i][(j + 1) % J if ferme_v else min(j + 1, J - 1)] - g[i][j - 1 if ferme_v else max(j - 1, 0)]
            return dv.cross(du).normalized() * 0.015
        for s in ((0, 1) if deux else (0,)):
            v = [[bm.verts.new(self.T @ (q + (nor(i, j) * (1 - 2 * s) if deux else Vector()))) for j, q in enumerate(l)] for i, l in enumerate(g)]
            for i in range(len(g) - 1):
                for j in range(len(g[0]) - (0 if ferme_v else 1)):
                    k = (j + 1) % len(g[0])
                    f = (v[i][j], v[i][k], v[i + 1][k], v[i + 1][j])
                    try:
                        bm.faces.new(f if s == 0 else f[::-1])
                    except ValueError:
                        pass

    # -- couvertures et parements ---------------------------------------------------------------
    def pan(self, p, a, b, c, d, rang=1.15, larg=1.3, ep=0.26, sous=0.35, manque=0.012, desordre=0.10, pointe=0.0):
        """Pan d'ardoises ou d'essentes : a-b = bas (gauche, droite vus du dehors), d-c = haut. Chaque tuile a sa tranche.
        sous = épaisseur du support plein dessous (0 : aucun)."""
        a, b, c, d = map(Vector, (a, b, c, d))
        n = (b - a).cross(d - a)
        n = (n if n.length > 1e-6 else (b - a).cross(c - a)).normalized()
        if sous:
            self.solide(p, [a, b, c, d] + [q - n * sous for q in (a, b, c, d)], [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)])
        if not self.d:
            if not sous:
                self.face(p, [a, b, c, d], n)
            return
        H = max((d - a).length, (c - b).length)
        nr = max(1, round(H / rang))
        u = self.rng.uniform
        for i in range(nr):
            t0, t1 = i / nr, (i + 1) / nr
            g0, d0, g1, d1 = a.lerp(d, t0), b.lerp(c, t0), a.lerp(d, t1), b.lerp(c, t1)
            L = (d0 - g0).length
            m = max(1, round(L / larg))
            dec = 0.5 if i % 2 else 0.0
            bas = (g0 - g1).normalized() if (g0 - g1).length > 1e-6 else Vector((0, 0, -1))
            for k in range(m + (1 if dec else 0)):
                s0, s1 = max(0.0, (k - dec) / m), min(1.0, (k + 1 - dec) / m)
                if s1 - s0 < 0.02 or (self.rng.random() < manque and i):
                    continue
                e, r1, r2 = ep * u(0.8, 1.2), u(-desordre, desordre) if i else 0, u(-desordre, desordre) if i else 0
                q0, q1 = g0.lerp(d0, s0) + bas * r1 + n * e, g0.lerp(d0, s1) + bas * r2 + n * e
                h1, h0 = g1.lerp(d1, s1) + n * 0.03, g1.lerp(d1, s0) + n * 0.03
                if pointe:
                    qm = (q0 + q1) / 2 + bas * pointe
                    self.face(p, [q0, qm, q1, h1, h0], n)
                    self.face(p, [q0, qm, qm - n * e, q0 - n * e], bas)
                    self.face(p, [qm, q1, q1 - n * e, qm - n * e], bas)
                else:
                    self.face(p, [q0, q1, h1, h0], n)
                    self.face(p, [q0, q1, q1 - n * e, q0 - n * e], bas)

    def mur(self, p, x0, x1, haut, ep=1.0, trous=(), z0=0.0, y=0.0, dos=True, dessus=True, bouts=True, joue=None):
        """Mur vertical en x, face extérieure en y (vers -Y), épaisseur ep. haut = nombre ou profil [(x, z)...].
        trous = (xa, xb, za, zb[, arc]) : arc > 0 = cintre de cette flèche ; arc = "rond" = oculus. joue = pièce des tableaux."""
        prof = haut if isinstance(haut, (list, tuple)) else [(x0, haut), (x1, haut)]
        joue = joue or p
        if self.loin:                                               # de loin, seuls les grands passages restent ouverts
            trous = [t for t in trous if t[1] - t[0] > 7]

        def interp(pr, x):
            for (xa, za), (xb, zb) in zip(pr, pr[1:]):
                if xa - 1e-6 <= x <= xb + 1e-6:
                    return lerp(za, zb, (x - xa) / (xb - xa)) if xb > xa else max(za, zb)
            return pr[-1][1]
        H, xs = [], {x0, x1} | {x for x, _ in prof}
        for t in trous:
            xa, xb, za, zb, arc = (*t, 0)[:5]
            m = (8 if self.d else 4) if arc else 1
            ech = [xa + (xb - xa) * (0.5 - 0.5 * math.cos(PI * i / m)) for i in range(m + 1)] if arc else [xa, xb]
            cx, r = (xa + xb) / 2, (xb - xa) / 2
            q = [math.sqrt(max(0, 1 - ((x - cx) / r) ** 2)) for x in ech]
            if arc == "rond":
                cz = (za + zb) / 2
                H.append((xa, xb, [(x, cz - r * k) for x, k in zip(ech, q)], [(x, cz + r * k) for x, k in zip(ech, q)]))
            else:
                H.append((xa, xb, [(x, za) for x in ech], [(x, zb + (arc * k if arc else 0)) for x, k in zip(ech, q)]))
            xs |= set(ech)
        xs = sorted(xs)
        xs = [x for i, x in enumerate(xs) if i == 0 or x - xs[i - 1] > 1e-5]
        for u, v in zip(xs, xs[1:]):
            mid = (u + v) / 2
            ici = sorted((h for h in H if h[0] < mid < h[1]), key=lambda h: interp(h[2], mid))
            basu, basv = z0, z0
            hu, hv = self._cotes(prof, u, v, interp)
            for h in ici + [None]:
                tu, tv = (interp(h[2], u), interp(h[2], v)) if h else (hu, hv)
                if tu - basu > 1e-4 or tv - basv > 1e-4:
                    q = [(u, basu), (v, basv), (v, tv), (u, tu)]
                    q = [k for i, k in enumerate(q) if (Vector(k) - Vector(q[i - 1])).length > 1e-5]
                    if len(q) > 2:
                        self.face(p, [(a, y, b) for a, b in q], (0, -1, 0))
                        if dos:
                            self.face(p, [(a, y + ep, b) for a, b in q], (0, 1, 0))
                if h:
                    zu, zv = interp(h[3], u), interp(h[3], v)
                    if tu > z0 + 1e-4:
                        self.face(joue, [(u, y, tu), (v, y, tv), (v, y + ep, tv), (u, y + ep, tu)], (0, 0, 1))
                    self.face(joue, [(u, y, zu), (v, y, zv), (v, y + ep, zv), (u, y + ep, zu)], (0, 0, -1))
                    basu, basv = zu, zv
            if dessus:
                self.face(p, [(u, y, hu), (v, y, hv), (v, y + ep, hv), (u, y + ep, hu)], (0, 0, 1))
        for xa, xb, bas, ht in H:
            for x, s, i in ((xa, 1, 0), (xb, -1, -1)):
                if ht[i][1] - bas[i][1] > 1e-3:
                    self.face(joue, [(x, y, bas[i][1]), (x, y + ep, bas[i][1]), (x, y + ep, ht[i][1]), (x, y, ht[i][1])], (s, 0, 0))
        if bouts:
            for x, s, z in ((x0, -1, prof[0][1]), (x1, 1, prof[-1][1])):
                self.face(p, [(x, y, z0), (x, y + ep, z0), (x, y + ep, z), (x, y, z)], (s, 0, 0))

    @staticmethod
    def _cotes(prof, u, v, interp):
        """Hauteurs à gauche et à droite d'une tranche (les profils à redents ont deux hauteurs au même x)."""
        for (xa, za), (xb, zb) in zip(prof, prof[1:]):
            if xb - xa > 1e-6 and xa - 1e-6 <= (u + v) / 2 <= xb + 1e-6:
                return lerp(za, zb, (u - xa) / (xb - xa)), lerp(za, zb, (v - xa) / (xb - xa))
        return interp(prof, u), interp(prof, v)

    def redents(self, p, prof, ep, y):
        """Contremarches verticales d'un profil à redents (le mur ne les dessine pas)."""
        for (xa, za), (xb, zb) in zip(prof, prof[1:]):
            if abs(xb - xa) < 1e-6:
                self.face(p, [(xa, y, za), (xa, y + ep, za), (xa, y + ep, zb), (xa, y, zb)], (-1 if zb > za else 1, 0, 0))

    # -- éclaboussures de détail ------------------------------------------------------------------
    def moellons(self, p, x0, x1, z0, z1, y, nb, ep=0.14, lx=(1.0, 2.2), lz=0.75):
        """Pierres qui affleurent sous la chaux tombée : petites plaques groupées sur une façade."""
        if not self.d:
            return
        for _ in range(nb * 3):
            cx, cz = self.u(x0, x1), self.u(z0, z1)
            if any(t[0] - 2.6 < cx < t[1] + 2.6 and t[2] - 2.2 < cz < t[3] + 2.6 for t in self.ouv):
                continue
            for k in range(self.rng.randint(2, 4)):
                l = self.u(*lx)
                self.boite(p, (cx + self.u(-0.8, 0.8), y - ep / 2, cz + (k - 1) * (lz + 0.08)), (l, ep, lz), j=0.05, sans="y+")

    def clous(self, p, pts, n, r=0.09):
        if not self.d:
            return
        n = Vector(n).normalized()
        a, = (n.orthogonal().normalized(),)
        b = n.cross(a)
        for q in pts:
            q = Vector(q)
            c = [q + a * r, q + b * r, q - a * r, q - b * r]
            for i in range(4):
                self.face(p, [c[i], c[(i + 1) % 4], q + n * r * 0.8], n)


# ----------------------------------------------------------------------------------------------
# Production : pièces -> objets, GLB, LOD
# ----------------------------------------------------------------------------------------------


def vide():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def _objets(a, nom):
    rac = bpy.data.objects.new(nom, None)
    bpy.context.scene.collection.objects.link(rac)
    for p, bm in a.bms.items():
        if not bm.faces:
            continue
        bmesh.ops.triangulate(bm, faces=bm.faces[:])
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_area() < 1e-6], context="FACES_ONLY")
        me = bpy.data.meshes.new(p)
        bm.to_mesh(me)
        me.shade_smooth()
        me.set_sharp_from_angle(angle=math.radians(38))
        mat = bpy.data.materials.new(p)
        mat.use_nodes = True
        mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*[lin(v / 255) for v in a.coul[p]], 1)
        me.materials.append(mat)
        o = bpy.data.objects.new(p, me)
        o.parent = rac
        bpy.context.scene.collection.objects.link(o)
    return rac


def lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def _glb(chemin):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=chemin, export_format="GLB", use_selection=True, export_yup=True, export_texcoords=False)


def produire(md, sans_lod=False):
    """Construit, vérifie, exporte GLB, LOD1 (environ 30 %) et LOD2 (environ 5 %), et rend la fiche du manifeste."""
    t0 = time.time()
    nom, fiche = md["nom"], {}
    for lod in (0, 1, 2):
        if lod and (sans_lod or not md["lod"]):
            continue
        a = A(nom, md.get("coul"), md.get("tex"), md.get("alias"), lod, petit=md["cat"] == "petit" or md.get("fin", False))
        md["fn"](a)
        zs = [v.co.z for b in a.bms.values() for v in b.verts]
        z0 = min(zs)
        if md.get("base", True):
            assert abs(z0) < 2.0, f"{nom} : base à {z0:.2f}"
            for b in a.bms.values():
                for v in b.verts:
                    if v.co.z < 0.0:
                        v.co.z = 0.0
                    elif z0 > 0:
                        v.co.z = 0.0 if v.co.z < z0 + 1e-4 else v.co.z
        vide()
        rac = _objets(a, nom)
        tr = {o.name.split(".")[0]: len(o.data.polygons) for o in rac.children}
        if lod:
            cible = (md.get("ratio", 0.32) if lod == 1 else md.get("ratio2", 0.075)) * fiche["triangles"]["total"]
            if sum(tr.values()) > cible:
                k = cible / sum(tr.values())
                for o in rac.children:
                    if len(o.data.polygons) < 24:
                        continue
                    mod = o.modifiers.new("lod", "DECIMATE")
                    mod.ratio = max(0.08, k)
                    ev = o.evaluated_get(bpy.context.evaluated_depsgraph_get())
                    me = bpy.data.meshes.new_from_object(ev)
                    me.validate()
                    o.modifiers.remove(mod)
                    o.data = me
                    tr[o.name.split(".")[0]] = len(me.polygons)
        if lod and md.get("repare"):                # la simplification ouvre les volumes minces : retourner ou doubler
            from braise_cruxmont_kit import reparer
            tr, _ = reparer(rac)
        fic = nom + ("", "_LOD1", "_LOD2")[lod] + ".glb"
        _glb(os.path.join(OUT, fic))
        poids = os.path.getsize(os.path.join(OUT, fic))
        trs = {"total": sum(tr.values()), **tr}
        if lod:
            fiche.update({("lod_fichier", "lod2_fichier")[lod - 1]: fic, f"triangles_lod{lod}": trs})
            print(f"   LOD{lod} {trs['total']} tris ({trs['total'] / fiche['triangles']['total']:.0%}) {len(tr)}p {poids // 1024} Ko")
            continue
        co = [v.co for o in rac.children for v in o.data.vertices]
        b = [(min(c[i] for c in co), max(c[i] for c in co)) for i in range(3)]
        trop = {k: v for k, v in tr.items() if v > TRI_PIECE}
        assert not trop, f"{nom} : pièces trop lourdes {trop}"
        assert len(tr) <= md.get("max_pieces", 6), f"{nom} : {len(tr)} pièces {tr}"
        fiche = {
            "nom": nom, "titre": md["titre"], "lot": md["lot"], "categorie": md["cat"], "fichier": fic, "facade": "-Y", "triangles": trs,
            "taille": [round(q[1] - q[0], 1) for q in b], "emprise": {k: [round(v, 2) for v in q] for k, q in zip("xyz", b)},
            "couleurs_defaut": {p: list(a.coul[p]) for p in tr}, "textures": {p: "RF_" + a.tex[p] for p in tr if a.tex.get(p)},
            "biomes": md["biomes"], "notes": md["notes"], "poids_ko": poids // 1024,
            **({"porte": a.porte} if a.porte else {}), **({"collisions": a.cols} if a.cols else {}), **({"points": a.points} if a.points else {}),
            **md.get("plus", {}),
        }
        print(f"{nom:28s} {trs['total']:6d} tris {fiche['taille']} {poids // 1024} Ko {tr} {time.time() - t0:.1f}s", flush=True)
    return fiche


def manifeste(fiches, ordre):
    ch = os.path.join(OUT, "manifeste.json")
    anc = {}
    if os.path.exists(ch):
        anc = {e["nom"]: e for e in json.load(open(ch, encoding="utf-8"))["modeles"]}
    for f in fiches:
        anc[f["nom"]] = f
    d = {
        "version": 1, "domaine": "cote_port",
        "unite": "1 unite = 1 stud, Z haut dans Blender (GLB : Y haut, donc x, z, -y), base a z = 0, facade vers -Y",
        "origine": "centre de la parcelle au sol ; l'emprise donne les debords",
        "collisions": "boites : centre, taille, rz (degres autour de Z), pente (degres autour de l'axe X local, monte vers +Y local)",
        "textures": "MaterialVariant de art/blender/batiments/textures.py, projetees sans UV",
        "pieces": PIECES, "modeles": [anc[n] for n in ordre if n in anc],
    }
    json.dump(d, open(ch, "w", encoding="utf-8"), indent=1, ensure_ascii=False)


# ----------------------------------------------------------------------------------------------
# Rendus : la scène est refaite à partir des GLB exportés, avec les textures du dépôt
# ----------------------------------------------------------------------------------------------

LUM = {
    "jour": dict(ciel=(0.50, 0.66, 0.86), force=0.75, soleil=3.4, teinte=(1, 0.93, 0.80), angle=(50, 0, -38), brume=(0.70, 0.80, 0.88), dens=0.0005, glow=0.9),
    "interieur": dict(ciel=(0.55, 0.62, 0.74), force=0.9, soleil=2.4, teinte=(1, 0.88, 0.72), angle=(52, 0, -30), brume=(0.7, 0.75, 0.8), dens=0.0002, glow=2.2),
    "crepuscule": dict(ciel=(0.36, 0.36, 0.58), force=0.55, soleil=2.6, teinte=(1, 0.55, 0.30), angle=(76, 0, -62), brume=(0.62, 0.42, 0.44), dens=0.0032, glow=7.0),
    "fond": dict(ciel=(0.10, 0.36, 0.42), force=0.9, soleil=1.8, teinte=(0.55, 0.95, 0.90), angle=(22, 0, -30), brume=(0.08, 0.34, 0.40), dens=0.0065, glow=3.0),
}


def _matiere(p, rgb, tex, lum, cache):
    cle = (p, tuple(rgb), tex)
    if cle in cache:
        return cache[cle]
    import textures
    m = bpy.data.materials.new(p)
    m.use_nodes = True
    nt = m.node_tree
    n, li = nt.nodes, nt.links
    b, sortie = n["Principled BSDF"], n["Material Output"]
    c = (*[lin(v / 255) for v in rgb], 1)
    b.inputs["Base Color"].default_value = c
    b.inputs["Roughness"].default_value = 0.8
    if tex:
        st, force = textures.TEXTURES[tex][1:]
        co, ma = n.new("ShaderNodeTexCoord"), n.new("ShaderNodeMapping")
        ma.inputs["Scale"].default_value = (1 / st,) * 3
        li.new(co.outputs["Object"], ma.inputs["Vector"])

        def im(s):
            t = n.new("ShaderNodeTexImage")
            t.image = bpy.data.images.load(os.path.join(ART, "export/batiments/textures", f"{tex}_{s}.png"), check_existing=True)
            t.image.colorspace_settings.name = "sRGB" if s == "couleur" else "Non-Color"
            t.projection, t.projection_blend = "BOX", 0.15
            li.new(ma.outputs["Vector"], t.inputs["Vector"])
            return t.outputs["Color"]
        mu = n.new("ShaderNodeMix")
        mu.data_type, mu.blend_type = "RGBA", "MULTIPLY"
        mu.inputs["Factor"].default_value = 1
        e = [s for s in mu.inputs if s.type == "RGBA"]
        e[1].default_value = c
        li.new(im("couleur"), e[0])
        li.new([s for s in mu.outputs if s.type == "RGBA"][0], b.inputs["Base Color"])
        li.new(im("rugosite"), b.inputs["Roughness"])
        bo = n.new("ShaderNodeBump")
        bo.inputs["Strength"].default_value, bo.inputs["Distance"].default_value = 0.8, force * st / 256
        li.new(im("hauteur"), bo.inputs["Height"])
        li.new(bo.outputs["Normal"], b.inputs["Normal"])
    if p == "Glow":
        b.inputs["Emission Color"].default_value, b.inputs["Emission Strength"].default_value = c, lum["glow"]
    if p == "Glass":
        b.inputs["Alpha"].default_value, b.inputs["Roughness"].default_value = 0.35, 0.1
    if p == "Trim":
        b.inputs["Metallic"].default_value = 0.4
    # brume selon la distance, et dos des faces invisible comme dans Roblox
    cam, mt, em, mx = n.new("ShaderNodeCameraData"), n.new("ShaderNodeMath"), n.new("ShaderNodeEmission"), n.new("ShaderNodeMixShader")
    mt.operation = "MULTIPLY"
    mt.inputs[1].default_value = -lum["dens"]
    ex, un = n.new("ShaderNodeMath"), n.new("ShaderNodeMath")
    ex.operation, un.operation = "EXPONENT", "SUBTRACT"
    un.inputs[0].default_value = 1
    li.new(cam.outputs["View Distance"], mt.inputs[0])
    li.new(mt.outputs[0], ex.inputs[0])
    li.new(ex.outputs[0], un.inputs[1])
    em.inputs["Color"].default_value = (*lum["brume"], 1)
    lp, mu2 = n.new("ShaderNodeLightPath"), n.new("ShaderNodeMath")
    mu2.operation = "MULTIPLY"
    li.new(un.outputs[0], mu2.inputs[0])
    li.new(lp.outputs["Is Camera Ray"], mu2.inputs[1])
    li.new(mu2.outputs[0], mx.inputs[0])
    li.new(b.outputs[0], mx.inputs[1])
    li.new(em.outputs[0], mx.inputs[2])
    ge, tr, mz = n.new("ShaderNodeNewGeometry"), n.new("ShaderNodeBsdfTransparent"), n.new("ShaderNodeMixShader")
    li.new(ge.outputs["Backfacing"], mz.inputs[0])
    li.new(mx.outputs[0], mz.inputs[1])
    li.new(tr.outputs[0], mz.inputs[2])
    li.new(mz.outputs[0], sortie.inputs["Surface"])
    cache[cle] = m
    return m


def scene(fichier, poses, camera, cible, focale=35, ambiance="jour", res=(1280, 720), ech=20, sol=(150, 146, 134), sol_tex="pave", mer=None,
          coupe=0.1, ortho=None, perso=(), lampes=14, sol_z=0.0, soleil=None):
    """poses = [(nom | (domaine, nom), x, y, z, rz[, échelle])]. mer = altitude de l'eau. perso = positions de silhouettes de 5 studs."""
    t0 = time.time()
    vide()
    lum = dict(LUM[ambiance])
    if soleil:
        lum["angle"] = soleil
    fiches, protos, cache, feux = {}, {}, {}, []
    sc = bpy.context.scene
    for pose in poses:
        q, x, y, z, rz = pose[:5]
        e = pose[5] if len(pose) > 5 else 1.0
        dom, nom = q if isinstance(q, tuple) else ("cote_port", q)
        if dom not in fiches:
            d = json.load(open(os.path.join(ART, "export", "carte", dom, "manifeste.json"), encoding="utf-8"))
            fiches[dom] = {m["nom"]: m for m in d["modeles"]}
        lod = nom.endswith("_LOD1")
        f = fiches[dom][nom.removesuffix("_LOD1")]
        if (dom, nom) not in protos:
            av = set(bpy.data.objects)
            bpy.ops.import_scene.gltf(filepath=os.path.join(ART, "export", "carte", dom, f["lod_fichier" if lod else "fichier"]))
            pr = []
            for o in [o for o in bpy.data.objects if o not in av]:
                if o.type == "MESH":
                    p = o.data.materials[0].name.split(".")[0]
                    t = f.get("textures", {}).get(p, "RF_" + (TEX.get(p) or "")).removeprefix("RF_") or None
                    if lod and p == "Roof":
                        t = "ardoise"
                    o.data.materials.clear()
                    o.data.materials.append(_matiere(p, f["couleurs_defaut"][p], t, lum, cache))
                    pr.append(o.data)
                bpy.data.objects.remove(o)
            protos[(dom, nom)] = pr
        M = Matrix.Translation((x, y, z)) @ (rot(*rz) if isinstance(rz, tuple) else rot(0, 0, rz)).to_4x4() @ Matrix.Scale(e, 4)
        for me in protos[(dom, nom)]:
            o = bpy.data.objects.new("o", me)
            o.matrix_world = M
            sc.collection.objects.link(o)
        for pt in f.get("points", []):
            if pt["type"] == "feu":
                feux.append((Matrix.Translation((x, y, z)) @ (rot(*rz) if isinstance(rz, tuple) else rot(0, 0, rz)).to_4x4()) @ Vector(pt["pos"]))
    cib = Vector(cible)

    def lampe(typ, pos, en, co, ray=0.4):
        d = bpy.data.lights.new("l", typ)
        d.energy, d.color = en, co
        if typ == "POINT":
            d.shadow_soft_size = ray
        o = bpy.data.objects.new("l", d)
        o.location = pos
        sc.collection.objects.link(o)
        return o
    s = lampe("SUN", (0, 0, 0), lum["soleil"], lum["teinte"])
    s.data.angle = math.radians(2)
    s.rotation_euler = [math.radians(v) for v in lum["angle"]]
    for q in sorted(feux, key=lambda v: (v - cib).length)[:lampes]:
        lampe("POINT", q, {"jour": 900, "interieur": 420}.get(ambiance, 2600), (1, 0.55, 0.22))
    w = bpy.data.worlds.new("ciel")
    w.use_nodes = True
    nt = w.node_tree
    bg = nt.nodes["Background"]
    bg.inputs["Strength"].default_value = lum["force"]
    tc, sep, ramp = nt.nodes.new("ShaderNodeTexCoord"), nt.nodes.new("ShaderNodeSeparateXYZ"), nt.nodes.new("ShaderNodeValToRGB")
    nt.links.new(tc.outputs["Generated"], sep.inputs[0])
    nt.links.new(sep.outputs["Z"], ramp.inputs[0])
    ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[1].position = 0.0, 0.5
    ramp.color_ramp.elements[0].color, ramp.color_ramp.elements[1].color = (*[v / lum["force"] for v in lum["brume"]], 1), (*lum["ciel"], 1)
    if ambiance == "crepuscule":
        k = ramp.color_ramp.elements.new(0.12)
        k.color = (1.35, 0.62, 0.42, 1)
    nt.links.new(ramp.outputs[0], bg.inputs["Color"])
    sc.world = w

    def plan(z, mat, r=3000):
        me = bpy.data.meshes.new("sol")
        me.from_pydata([(-r, -r, z), (r, -r, z), (r, r, z), (-r, r, z)], [], [(0, 1, 2, 3)])
        me.materials.append(mat)
        o = bpy.data.objects.new("sol", me)
        sc.collection.objects.link(o)
    if sol:
        plan(sol_z, _matiere("Sol", sol, sol_tex, lum, cache))
    if mer is not None:
        m = _matiere("Mer", (46, 84, 94), None, lum, cache)
        n, li = m.node_tree.nodes, m.node_tree.links
        b = n["Principled BSDF"]
        b.inputs["Roughness"].default_value = 0.08
        no, bo, co = n.new("ShaderNodeTexNoise"), n.new("ShaderNodeBump"), n.new("ShaderNodeTexCoord")
        no.inputs["Scale"].default_value, no.inputs["Detail"].default_value = 0.09, 4
        li.new(co.outputs["Object"], no.inputs["Vector"])
        bo.inputs["Strength"].default_value, bo.inputs["Distance"].default_value = 0.35, 3
        li.new(no.outputs[0], bo.inputs["Height"])
        li.new(bo.outputs[0], b.inputs["Normal"])
        plan(mer, m)
    if perso:                                       # silhouette de joueur (5 studs), pour juger l'échelle
        mp = _matiere("Perso", (196, 96, 60), None, lum, cache)
        for x, y, z in perso:
            a = A("perso", {"P": (196, 96, 60)})
            a.boite("P", (0, 0, 3), (2, 1, 2))
            a.boite("P", (0, 0, 4.5), (1.2, 1.1, 1.0))
            for s_ in (-1, 1):
                a.boite("P", (s_ * 0.52, 0, 1), (0.95, 0.95, 2))
                a.boite("P", (s_ * 1.5, 0, 3), (0.9, 0.95, 2))
            me = bpy.data.meshes.new("perso")
            a.bms["P"].to_mesh(me)
            me.materials.append(mp)
            o = bpy.data.objects.new("perso", me)
            o.location = (x, y, z)
            sc.collection.objects.link(o)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.location = camera
    cam.data.lens, cam.data.clip_start, cam.data.clip_end = focale, coupe, 20000
    if ortho:
        cam.data.type, cam.data.ortho_scale = "ORTHO", ortho
    cam.rotation_euler = (cib - Vector(camera)).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(cam)
    sc.camera = cam
    sc.render.engine, sc.cycles.device, sc.cycles.samples = "CYCLES", "CPU", ech
    sc.cycles.use_denoising = True
    sc.cycles.max_bounces, sc.cycles.transparent_max_bounces, sc.cycles.diffuse_bounces = 3, 12, 2
    sc.cycles.sample_clamp_indirect = 4
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.view_settings.view_transform = "Standard"
    sc.render.filepath = fichier if os.path.isabs(fichier) else os.path.join(PREVIEW, fichier)
    bpy.ops.render.render(write_still=True)
    print(f"RENDU {sc.render.filepath} {time.time() - t0:.0f}s", flush=True)
