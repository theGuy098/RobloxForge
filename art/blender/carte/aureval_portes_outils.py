"""Outils des portes et de l'enceinte d'Auréval : pierre claire et chaude, ardoise bleue, bronze patiné, ligne d'or fendue.

Tout est construit en volumes fermés (coques, portails, lofts, balayages). S'appuie sur aureval_portes_socle.py.
Repère : 1 unité = 1 stud, Z vers le haut, dehors vers -Y, sol à z = 0 ; fondations jusqu'à z = -20.
"""
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, ICI)
import aureval_portes_socle as O  # noqa: E402

D, lerp, TAU = O.D, O.lerp, math.tau
DOMAINE, SORTIE, APERCU, BROUILLON = O.DOMAINE, O.SORTIE, O.APERCU, O.BROUILLON
FOND = 20.0                 # fondations sous le sol
ZC = 48.0                   # chemin de ronde de toute l'enceinte
ME, MI = -7.0, 7.0          # nus du mur au chemin de ronde (dehors, dedans)
BAT = 3.0                   # fruit du mur au pied, côté dehors

TEINTES = dict(
    Stone=(248, 226, 184), StoneC=((230, 202, 156), "Stone"), StoneD=((240, 224, 194), "Stone"), StoneB=((255, 240, 208), "StoneB"), Statue=((250, 242, 224), "Statue"),
    StoneE=((206, 186, 152), "StoneB"), Charbon=((62, 56, 54), "StoneB"), Terre=((150, 122, 88), "Stone"),
    Roof=(92, 118, 158), RoofB=((74, 98, 138), "Roof"),
    Bronze=((132, 130, 106), "Bronze"), BronzeB=((178, 142, 92), "Bronze"), Fer=((86, 88, 92), "Bronze"),
    Or=((236, 184, 74), "Or"),
    Cloth=((52, 82, 146), "Cloth"), ClothB=((236, 224, 194), "Cloth"), ClothC=((150, 58, 50), "Cloth"), Papier=((240, 224, 188), "Papier"), Cuir=((96, 58, 40), "Wood"),
    Wood=((112, 80, 54), "Wood"), WoodB=((156, 116, 76), "Wood"), Sol=((146, 108, 72), "Wood"),
    Glow=((255, 196, 112), "Glow"), Glass=((255, 206, 128), "Glow"),
    Foliage=((92, 124, 70), "Cloth"), FoliageB=((130, 150, 88), "Cloth"), Paille=((206, 176, 112), "Cloth"), Cuivre=((186, 116, 72), "Bronze"), Trim=((86, 88, 92), "Bronze"),
    Etain=((168, 172, 176), "Bronze"),
    Metal=((92, 94, 100), "Metal"),
    _matieres=dict(Stone=("Limestone", "pierre_taille"), StoneB=("Limestone", "pierre_lisse"), Roof=("Slate", "ardoise"), Bronze=("CorrodedMetal", "cuivre"), Or=("Metal", "metal_brosse"),
                   Cloth=("Fabric", "tapis"), Wood=("Wood", "bois"), Glow=("Neon", None), Statue=("Marble", "marbre"), Papier=("SmoothPlastic", None), Metal=("Metal", "metal_martele")),
    _mousse=0, _usure=.8, _ao=.48)


def teintes(**kw):
    r = dict(TEINTES)
    for k, p in kw.pop("pieces", {}).items():
        v = r[k]
        r[k] = ((v[0] if isinstance(v[0], tuple) else v), p)
    r.update(kw)
    return r


def arche(w, zs, f, n=8):
    """Points (x, z) d'un arc de demi-largeur w, de la naissance zs gauche à la droite. f >= w : brisé ; f < w : anse."""
    P = []
    if f > w * 1.001:
        R = (w * w + f * f) / (2 * w)
        tm = math.asin(f / R)
        d = [(w - R + R * math.cos(tm * i / n), zs + R * math.sin(tm * i / n)) for i in range(n + 1)]
    else:
        d = [(w * math.cos(math.pi / 2 * i / n), zs + f * math.sin(math.pi / 2 * i / n)) for i in range(n + 1)]
    P = [(-x, z) for x, z in d] + d[-2::-1]
    P[n] = (0.0, zs + f)
    return P


class Modele(O.Modele):
    prof = FOND

    def __init__(self, *a, **k):
        super().__init__(*a, **k)
        self.vantaux, self.raccords, self.compte = {}, {}, {}

    def ajoute(self, cle, pts, faces):
        if "--compte" in sys.argv:                 # où passent les triangles : pièce, fonctions appelantes
            f, noms = sys._getframe(1), []
            while f and len(noms) < 4:
                if f.f_code.co_name not in ("ajoute", "hexa", "bx", "bc", "prisme", "balayer", "<lambda>", "exporter"):
                    noms.append(f.f_code.co_name)
                f = f.f_back
            k = (self.piece(cle), " < ".join(noms[:2]))
            self.compte[k] = self.compte.get(k, 0) + sum(len(q) - 2 for q in faces)
        return super().ajoute(cle, pts, faces)

    def _mesure(self, cle, faire):
        """Compte aussi ce qui passe par les révolutions et les tubes (option --compte)."""
        if "--compte" not in sys.argv:
            return faire()
        bm = self.bm(cle)
        n = sum(len(f.verts) - 2 for f in bm.faces)
        r = faire()
        f, noms = sys._getframe(2), []
        while f and len(noms) < 3:
            if f.f_code.co_name not in ("<lambda>", "exporter"):
                noms.append(f.f_code.co_name)
            f = f.f_back
        k = (self.piece(cle), "rond " + " < ".join(noms[:2]))
        self.compte[k] = self.compte.get(k, 0) + sum(len(q.verts) - 2 for q in bm.faces) - n
        return r

    def tour(self, cle, *a, **k):
        return self._mesure(cle, lambda: super(Modele, self).tour(cle, *a, **k))

    def tube(self, cle, *a, **k):
        return self._mesure(cle, lambda: super(Modele, self).tube(cle, *a, **k))

    def anneau(self, cle, *a, **k):
        return self._mesure(cle, lambda: super(Modele, self).anneau(cle, *a, **k))

    # ------------------------------------------------------------ surfaces fermées
    def ns(self, n, mini=3):
        """Nombre de facettes selon la distance."""
        return max(mini, round(n / (1, 2, 3)[self.lod]))

    def coque(self, cle, f, U, V, trous=(), ferme=False, garde=None):
        """Mur épais fermé. f(u, v, w) : w = 0 dehors, 1 dedans ; u va vers la droite vu du dehors. trous = [(u0, u1, v0, v1)]."""
        if self.lod == 2:
            trous = ()
        U = sorted({round(u, 5) for u in list(U) + [q for t in trous for q in t[:2]] if U[0] - 1e-6 <= u <= U[-1] + 1e-6})
        V = sorted({round(v, 5) for v in list(V) + [q for t in trous for q in t[2:4]] if V[0] - 1e-6 <= v <= V[-1] + 1e-6})
        nu, nv = len(U) - 1, len(V) - 1
        plein = {(i, j) for i in range(nu) for j in range(nv)
                 if not any(t[0] - 1e-5 < (U[i] + U[i + 1]) / 2 < t[1] + 1e-5 and t[2] - 1e-5 < (V[j] + V[j + 1]) / 2 < t[3] + 1e-5 for t in trous)}
        P, num, F = [], {}, []

        def s(i, j, w):
            if ferme:
                i %= nu
            if (i, j, w) not in num:
                num[i, j, w] = len(P)
                P.append(tuple(f(U[i], V[j], w)))
            return num[i, j, w]
        for i, j in plein:
            F.append((s(i, j, 0), s(i + 1, j, 0), s(i + 1, j + 1, 0), s(i, j + 1, 0)))
            F.append((s(i, j + 1, 1), s(i + 1, j + 1, 1), s(i + 1, j, 1), s(i, j, 1)))
            for di, dj, a, b in ((-1, 0, (i, j + 1), (i, j)), (1, 0, (i + 1, j), (i + 1, j + 1)), (0, 1, (i + 1, j + 1), (i, j + 1)), (0, -1, (i, j), (i + 1, j))):
                k = ((i + di) % nu if ferme else i + di, j + dj)
                if k not in plein:
                    F.append((s(*b, 0), s(*a, 0), s(*a, 1), s(*b, 1)))
        self.ajoute(cle, P, F)

    def mur_rond(self, cle, x, y, R, r, zs, n=24, trous=(), a0=0.0, a1=360.0):
        """Mur courbe : R et r = rayons dehors et dedans (nombres ou fonctions de z). trous = [(a0, a1, z0, z1)] en degrés."""
        R_, r_ = (q if callable(q) else (lambda z, q=q: q) for q in (R, r))
        n = self.ns(n, 8)
        if self.lod:
            zs = [zs[0], *([z for z in zs[1:-1]][:: self.lod + 1]), zs[-1]]
        ferme = abs(a1 - a0 - 360) < 1e-6

        def f(a, z, w):
            t, q = math.radians(a), (r_ if w else R_)(z)
            return x + q * math.cos(t), y + q * math.sin(t), z
        self.coque(cle, f, [lerp(a0, a1, i / n) for i in range(n + 1)], zs, trous, ferme)

    def mur_plat(self, cle, x0, x1, z0, z1, y0, y1, trous=(), pas=9.0):
        """Mur droit épais de y0 (dehors) à y1."""
        nx, nz = (1, 1) if self.lod else (max(1, round((x1 - x0) / pas)), max(1, round((z1 - z0) / pas)))
        self.coque(cle, lambda u, v, w: (u, (y0, y1)[w], v), [lerp(x0, x1, i / nx) for i in range(nx + 1)], [lerp(z0, z1, i / nz) for i in range(nz + 1)], trous)

    def prisme(self, cle, poly, y0, y1, m=None):
        """Contour (x, z) extrudé de y0 à y1 (contour quelconque : triangulé par Blender)."""
        n = len(poly)
        P = [(x, y, z) for y in (y0, y1) for x, z in poly]
        F = [tuple(range(n)), tuple(range(n, 2 * n))[::-1]] + [(i + n, (i + 1) % n + n, (i + 1) % n, i) for i in range(n)]
        if m is None:
            self.ajoute(cle, P, F)
        else:
            with self.a(m=m):
                self.ajoute(cle, P, F)

    def plaque(self, cle, poly, ep=.14, m=None):
        self.prisme(cle, poly, -ep / 2, ep / 2, m)

    def portail(self, cle, w, zs, f, X, T, y0, y1, n=8, z0=None):
        """Tranche de mur [-X, X] x [z0, T] percée d'une arche ; volume fermé (dessous de l'arche compris)."""
        z0 = -self.prof if z0 is None else z0
        n = self.ns(n, 3)
        A, zi = arche(w, zs, f, n), zs / 2 if z0 < 0 else (z0 + zs) / 2
        dedans = [(-w, z0), *([(-w, zi)] if not self.lod else []), *A, *([(w, zi)] if not self.lod else []), (w, z0)]
        dehors = [(-X, z0), *([(-X, zi)] if not self.lod else []), (-X, zs), *[(x if abs(x) < w * .99 else math.copysign(X, x), T) for x, _ in A[1:-1]], (X, zs), *([(X, zi)] if not self.lod else []), (X, z0)]
        k = [i for i, (x, z) in enumerate(dehors) if z == T]
        dehors[k[0]], dehors[k[-1]] = (-X, T), (X, T)
        N = len(dedans)
        P = [(x, y, z) for y in (y0, y1) for L in (dedans, dehors) for x, z in L]
        F = []
        for i in range(N - 1):
            a, b, c, d = i, i + 1, N + i + 1, N + i
            F += [(a, b, c, d), (d + 2 * N, c + 2 * N, b + 2 * N, a + 2 * N), (b, a, a + 2 * N, b + 2 * N), (d, c, c + 2 * N, d + 2 * N)]
        F += [(0, N, 3 * N, 2 * N), (2 * N - 1, N - 1, 3 * N - 1, 4 * N - 1)]
        self.ajoute(cle, P, F)

    def balayer(self, cle, chemin, section, ferme=False, haut=(0, 0, 1)):
        """Section fermée [(saillie à droite du chemin, hauteur)] tirée le long d'un chemin ; onglets justes."""
        P, H = [Vector(p) for p in chemin], Vector(haut)
        n, k, Q = len(P), len(section), []
        for i, p in enumerate(P):
            d1 = (p - P[i - 1]).normalized() if ferme or i else None
            d2 = (P[(i + 1) % n] - p).normalized() if ferme or i < n - 1 else None
            d1, d2 = d1 or d2, d2 or d1
            n1, n2 = d1.cross(H).normalized(), d2.cross(H).normalized()
            b = (n1 + n2).normalized()
            b /= max(.35, b.dot(n1))
            v = b.cross((d1 + d2).normalized()).normalized() if abs((d1 + d2).normalized().dot(H)) > .02 else H
            Q += [tuple(p + b * s + v * h) for s, h in section]
        F = [(i * k + j, (i + 1) % n * k + j, (i + 1) % n * k + (j + 1) % k, i * k + (j + 1) % k) for i in range(n if ferme else n - 1) for j in range(k)]
        if not ferme:
            F += [tuple(range(k))[::-1], tuple((n - 1) * k + j for j in range(k))]
        self.ajoute(cle, Q, F)

    MOULURE = [(-.6, 0), (.4, .1), (.95, .75), (.95, 1.4), (-.6, 1.6)]
    LISTEL = [(-.5, 0), (.6, .15), (.6, .75), (-.5, .9)]

    def ceinture(self, cle, x, y, r, z, e=1.0, n=24, profil=None, a0=0.0, a1=360.0):
        """Moulure circulaire autour d'une tour."""
        n = self.ns(n, 8)
        ferme = abs(a1 - a0 - 360) < 1e-6
        C = [(x + r * math.cos(math.radians(lerp(a0, a1, i / n))), y + r * math.sin(math.radians(lerp(a0, a1, i / n))), z) for i in range(n + (0 if ferme else 1))]
        S = [(s * e, h * e) for s, h in (profil or self.MOULURE)]
        if self.lod:
            S = [(-.5 * e, 0), (.9 * e, .3 * e), (.9 * e, 1.5 * e), (-.5 * e, 1.6 * e)]
        self.balayer(cle, C, S, ferme)

    def moulure(self, cle, pts, e=1.0, profil=None, ferme=False):
        """Moulure le long d'un chemin horizontal ; saillie à droite du chemin (mur de façade : aller de -x vers +x)."""
        S = [(s * e, h * e) for s, h in (profil or self.MOULURE)]
        if self.lod:
            S = [(-.5 * e, 0), (.9 * e, .3 * e), (.9 * e, 1.5 * e), (-.5 * e, 1.6 * e)]
        self.balayer(cle, pts, S, ferme)

    def nervure(self, cle, chemin, larg, ri, angle, x=0.0, y=0.0, fin=1.0):
        """Contrefort rayonnant : chemin [(r, z)] du dos, `ri` = rayon où il s'enfonce, largeur tangentielle."""
        if self.lod == 2:
            chemin = [chemin[0], chemin[len(chemin) // 2], chemin[-1]]
        n, P, F = len(chemin), [], []
        for i, (r, z) in enumerate(chemin):
            w = larg / 2 * lerp(1, fin, i / (n - 1))
            P += [(r, -w * .72, z), (r, w * .72, z), (min(ri, r - .4), w, z), (min(ri, r - .4), -w, z)]
        for i in range(n - 1):
            F += [(4 * i + j, 4 * i + (j + 1) % 4, 4 * i + 4 + (j + 1) % 4, 4 * i + 4 + j) for j in range(4)]
        F += [(3, 2, 1, 0), tuple(4 * (n - 1) + j for j in range(4))]
        with self.a(x, y, 0, angle):
            self.ajoute(cle, P, F)

    def loft(self, cle, sections, n=20, plis=None):
        """Volume par tranches (z, cx, cy, rx, ry) ; plis(t, i) multiplie le rayon (draperies, creux)."""
        n = self.ns(n, 7)
        if self.lod:
            sections = [sections[0], *sections[1:-1][::self.lod + 1], sections[-1]]
        k, P = len(sections), []
        for i, (z, cx, cy, rx, ry) in enumerate(sections):
            for j in range(n):
                t = TAU * j / n
                q = plis(t, i / (k - 1)) if plis else 1
                P.append((cx + rx * q * math.cos(t), cy + ry * q * math.sin(t), z))
        F = [(i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j) for i in range(k - 1) for j in range(n)]
        self.ajoute(cle, P, F + [tuple(range(n))[::-1], tuple((k - 1) * n + j for j in range(n))])

    def toile(self, cle, pts, faces, ep=.09):
        """Nappe mince fermée : deux peaux et un ourlet."""
        P, bord = [Vector(p) for p in pts], {}
        N = [Vector() for _ in P]
        for f in faces:
            for a, b in zip(f, f[1:] + f[:1]):
                bord[(a, b)] = 1
            o = sum((P[a] for a in f), Vector()) / len(f)
            n = sum(((P[a] - o).cross(P[b] - o) for a, b in zip(f, f[1:] + f[:1])), Vector())
            for a in f:
                N[a] += n
        N = [n.normalized() if n.length > 1e-9 else Vector((0, 0, 1)) for n in N]
        k = len(P)
        Q = [tuple(p + n * ep / 2) for p, n in zip(P, N)] + [tuple(p - n * ep / 2) for p, n in zip(P, N)]
        F = [tuple(f) for f in faces] + [tuple(i + k for i in f)[::-1] for f in faces]
        F += [(a + k, b + k, b, a) for a, b in bord if (b, a) not in bord]
        self.ajoute(cle, Q, F)

    def tour(self, cle, profil, n=16, x=0.0, y=0.0, z=0.0, module=None, bouchons=True, m=None):
        """Révolution toujours fermée ; profil bouclé = tore."""
        if profil[0] == profil[-1] and len(profil) > 3:
            n, Q = self.ns(n, 6), profil[:-1]
            k, M = len(Q), Matrix.Translation((x, y, z)) @ (m or Matrix.Identity(4))
            P = [tuple(M @ Vector((r * math.cos(TAU * i / n), r * math.sin(TAU * i / n), h))) for i in range(n) for r, h in Q]
            return self.ajoute(cle, P, [(i * k + j, (i + 1) % n * k + j, (i + 1) % n * k + (j + 1) % k, i * k + (j + 1) % k) for i in range(n) for j in range(k)])
        super().tour(cle, profil, n, x, y, z, module, True, m)

    def dalle(self, cle, x0, x1, y0, y1, z0, z1, trous=(), pas=12.0):
        """Plancher épais percé de trémies [(x0, x1, y0, y1)]."""
        nx, ny = (1, 1) if self.lod else (max(1, round((x1 - x0) / pas)), max(1, round((y1 - y0) / pas)))
        self.coque(cle, lambda u, v, w: (u, v, (z1, z0)[w]), [lerp(x0, x1, i / nx) for i in range(nx + 1)], [lerp(y0, y1, i / ny) for i in range(ny + 1)], trous)

    # ------------------------------------------------------------ collisions
    def col_anneau(self, x, y, r0, r1, z0, z1, a0=0.0, a1=360.0, n=12):
        for i in range(n):
            t = math.radians(lerp(a0, a1, (i + .5) / n))
            d = math.radians((a1 - a0) / n) / 2
            rm = (r0 + r1) / 2
            self.col((x + rm * math.cos(t), y + rm * math.sin(t), (z0 + z1) / 2), (2 * rm * math.tan(d) * 1.02, r1 - r0, z1 - z0), math.degrees(t) + 90)

    def col_disque(self, x, y, r, z0, z1, n=3):
        """Cercle plein par n boîtes tournées (3 : hexagone étoilé, écart de 4 %)."""
        for k in range(n):
            a = math.pi / (2 * n)
            self.col((x, y, (z0 + z1) / 2), (2 * r * math.cos(a), 2 * r * math.sin(a) * 1.02, z1 - z0), 180 * k / n)

    # ------------------------------------------------------------ maçonnerie et décor
    def pierres(self, x0, x1, z0, z1, ouv=(), dens=.3, h=3.2, saillie=.22, tons=("Stone", "StoneC", "StoneD"), larg=(4.2, 8.0)):
        """Pierres de taille en relief, par plaques, sur l'assise de la texture (3,2 studs) ; repère du mur, dehors vers -Y."""
        if self.lod:
            return
        gr = Vector((self.u(0, 90), self.u(0, 90), 0))
        for j in range(max(1, round((z1 - z0) / h))):
            x, z = x0 - self.u(0, 3), z0 + j * h
            while x < x1 - .8:
                w = self.u(*larg)
                a, b = max(x, x0), min(x + w, x1)
                x += w
                if b - a < 1.6 or z + h > z1 + .1 or any(a < o[1] + .3 and b > o[0] - .3 and z < o[3] + .3 and z + h > o[2] - .3 for o in ouv):
                    continue
                if O.noise.noise(Vector(((a + b) * .05, z * .07, 0)) + gr) + self.u(-.16, .16) < .5 - dens * 1.25:
                    continue
                s, g, e = saillie * self.u(.6, 1.6), .06, .22
                P = [(a + g, .1, z + g), (b - g, .1, z + g), (b - g, .1, z + h - g), (a + g, .1, z + h - g)]
                Q = [(a + e, -s, z + e), (b - e, -s, z + e), (b - e, -s, z + h - e), (a + e, -s, z + h - e)]
                self.ajoute(self.rng.choice(tons), P + Q, ((0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)))

    def pierres_rond(self, x, y, R, z0, z1, dens=.3, h=3.2, saillie=.25, a0=0.0, a1=360.0, sauf=(), tons=("Stone", "StoneC", "StoneD"), larg=5.0):
        """Pierres en relief sur une tour ; R = fonction de z ; sauf = [(a0, a1, z0, z1)]."""
        if self.lod:
            return
        gr = Vector((self.u(0, 90), self.u(0, 90), 0))
        for j in range(max(1, round((z1 - z0) / h))):
            z = z0 + j * h
            a = a0 + self.u(0, 12)
            while a < a1 - 4:
                da = math.degrees(larg / R(z)) * self.u(.75, 1.3)
                b = min(a + da, a1)
                c, a_ = (a + b) / 2, a
                a = b
                if any(c + da / 2 > o[0] - 1 and c - da / 2 < o[1] + 1 and z < o[3] + .3 and z + h > o[2] - .3 for o in sauf):
                    continue
                if O.noise.noise(Vector((math.cos(math.radians(c)) * 1.6, math.sin(math.radians(c)) * 1.6, z * .06)) + gr) + self.u(-.16, .16) < .5 - dens * 1.25:
                    continue
                s, P = saillie * self.u(.6, 1.6), []
                for k, e in ((-.25, .3), (s, .9)):
                    for t, zz in ((a_, z), (b, z), (b, z + h), (a_, z + h)):
                        t += e * math.degrees(.25 / R(z)) * (1 if t == a_ else -1)
                        zz += e * .22 * (1 if zz == z else -1)
                        q = R(zz) + k
                        P.append((x + q * math.cos(math.radians(t)), y + q * math.sin(math.radians(t)), zz))
                self.ajoute(self.rng.choice(tons), P, ((3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)))

    def claveaux(self, cle, w, zs, f, ep, y0, y1, n=11, cle2=None, clef=1.5, gros=None):
        """Bandeau de claveaux autour d'une arche, de y0 (dehors) à y1 ; clé centrale plus haute."""
        if self.lod:
            n = max(5, n // (2 * self.lod)) | 1
        N = 24
        A = arche(w, zs, f, N)
        lg = [0.0]
        for p, q in zip(A, A[1:]):
            lg.append(lg[-1] + math.dist(p, q))

        def en(s):
            s = max(0, min(lg[-1], s))
            i = next(i for i in range(len(lg) - 1) if lg[i + 1] >= s - 1e-9)
            t = (s - lg[i]) / (lg[i + 1] - lg[i])
            p = (lerp(A[i][0], A[i + 1][0], t), lerp(A[i][1], A[i + 1][1], t))
            d = Vector((A[i + 1][0] - A[i][0], A[i + 1][1] - A[i][1])).normalized()
            return p, (-d.y, d.x)
        for i in range(n):
            j = .05 if not self.lod else 0
            k = clef if i == n // 2 else 1
            (p, a), (q, b) = en(lg[-1] * i / n + j), en(lg[-1] * (i + 1) / n - j)
            if i == n // 2:
                a, b = (Vector(v).lerp(Vector((0, 1)), .7).normalized() for v in (a, b))
            C = [p, q, (q[0] + b[0] * ep * k, q[1] + b[1] * ep * k), (p[0] + a[0] * ep * k, p[1] + a[1] * ep * k)]
            yy = y0 - (.5 if k > 1 else self.u(0, .12))
            self.ajoute(cle2 if cle2 and i % 2 and k == 1 else cle, [(x, y, z) for y in (yy, y1) for x, z in C], ((0, 1, 2, 3), (7, 6, 5, 4), (4, 5, 1, 0), (5, 6, 2, 1), (6, 7, 3, 2), (7, 4, 0, 3)))

    def jambage(self, cle, x, z0, z1, l, y0, y1, h=3.2, cle2=None):
        """Montant harpé d'une arche ; x = arête intérieure, l signé vers la masse."""
        n = 1 if self.lod else max(1, round((z1 - z0) / h))
        for i in range(n):
            a, b = lerp(z0, z1, i / n), lerp(z0, z1, (i + 1) / n)
            w = l * (1 if i % 2 else .72) if not self.lod else l
            self.bx(cle2 if cle2 and i % 2 else cle, min(x, x + w), y0 - (0 if self.lod else self.u(0, .12)), a + .04, abs(w), y1 - y0, b - a - .08)

    def ligne_or(self, pts, larg=.7, sail=.22, y=0.0, cle="Or", fin=.25):
        """Filet d'or incrusté [(x, z)] sur un parement en y : une seule lame brisée, qui s'effile aux deux bouts."""
        Q = [Vector(p) for p in pts]
        n = len(Q)
        G, H = [], []
        for i, p in enumerate(Q):
            d1 = (p - Q[i - 1]).normalized() if i else (Q[1] - p).normalized()
            d2 = (Q[i + 1] - p).normalized() if i < n - 1 else d1
            n1, n2 = Vector((-d1.y, d1.x)), Vector((-d2.y, d2.x))
            v = (n1 + n2).normalized()
            v *= larg / 2 / max(.5, v.dot(n1)) * (fin if i in (0, n - 1) else 1)
            G.append(p + v), H.append(p - v)
        P = [(q.x, yy, q.y) for yy in (y - sail, y + .3) for L in (G, H) for q in L]
        F = []
        for i in range(n - 1):
            a, b, c, d = i, i + 1, n + i + 1, n + i
            F += [(a, b, c, d), (d + 2 * n, c + 2 * n, b + 2 * n, a + 2 * n), (b, a, a + 2 * n, b + 2 * n), (d, c, c + 2 * n, d + 2 * n)]
        self.ajoute(cle, P, F + [(0, n, 3 * n, 2 * n), (2 * n - 1, n - 1, 3 * n - 1, 4 * n - 1)])

    def merlons(self, x0, x1, z, y=0.0, ep=1.9, pas=7.1, h0=3.0, h=7.4, col=True, coiffe=True, base=True):
        """Parapet d'Auréval (repère du mur, nu dehors en y) : muret, puis merlons fendus en deux lames inégales, coiffés d'ardoise."""
        n = max(1, round((x1 - x0) / pas))
        p = (x1 - x0) / n
        if base:
            self.bx("Stone", x0, y, z - .6, x1 - x0, ep, h0 + .6)
            if not self.lod:
                self.bx("StoneB", x0, y - .22, z + h0 - .02, x1 - x0, ep + .44, .4)
        for i in range(n):
            c = x0 + (i + .5) * p
            w = p * .33
            k = 1 if i % 2 else -1
            for s in (-1, 1):
                g = .3 if self.lod < 2 else 0
                a, b = c + s * g, c + s * w
                hi, lo = (h, h - 1.5) if s == k else (h - 1.0, h - 2.2)
                Q = [(a, z + h0 - .1), (b, z + h0 - .1), (b, z + lo), (a, z + hi)]
                self.prisme("StoneB" if s == k else "Stone", Q if s > 0 else Q[::-1], y + .12, y + ep - .12)
                if coiffe and self.lod < 2:
                    C = [(a - s * .12, z + hi - .02), (b + s * .35, z + lo - .25), (b + s * .35, z + lo + .25), (a - s * .12, z + hi + .5)]
                    self.prisme("RoofB", C if s > 0 else C[::-1], y - .28, y + ep + .28)
        if col:
            self.col(((x0 + x1) / 2, y + ep / 2, z + h0 / 2 - .1), (x1 - x0, ep + .3, h0 + 1.0))
            for i in range(n):
                self.col((x0 + (i + .5) * p, y + ep / 2, z + (h0 + h - .6) / 2), (p * .68, ep, h - .6 - h0))

    def garde(self, x0, x1, z, y=0.0, h=3.6, ep=.9, col=True, pas=6.0):
        """Garde-corps de pierre à jour, main courante de bronze (repère du mur)."""
        n = max(1, round((x1 - x0) / pas))
        self.bx("StoneB", x0, y, z - .1, x1 - x0, ep, .7)
        self.bx("StoneB", x0, y - .08, z + h - .6, x1 - x0, ep + .16, .6)
        if self.lod == 2:
            return self.bx("StoneB", x0, y + .1, z + .5, x1 - x0, ep - .2, h - 1)
        for i in range(n + 1):
            x = lerp(x0 + .5, x1 - .5, i / n)
            self.bx("StoneB", x - .5, y - .05, z, 1.0, ep + .1, h - .3)
            if i < n and not self.lod:
                L = (x1 - x0 - 1) / n
                for k in (1, 2, 3):
                    q = x + L * k / 4
                    self.poutre("StoneB", (q, y + ep / 2, z + .5), (q, y + ep / 2, z + h - .5), .42, .5)
        if self.lod:
            self.bx("StoneB", x0, y + .1, z + .5, x1 - x0, ep - .2, h - 1)
        if col:
            self.col(((x0 + x1) / 2, y + ep / 2, z + h / 2), (x1 - x0, ep, h))

    def lancette(self, x, z, w, h, y=0.0, cadre=.8, sail=.5, croisillon=True, vitre="Glass", appui=True, fond=None):
        """Fenêtre haute en arc brisé, posée sur un parement (repère du mur) ; éclairée de l'intérieur."""
        zs = z + h - w * .75
        A = arche(w / 2, zs, w * .75, 3 if not self.lod else 1)
        C = [(x + p, q) for p, q in A]
        self.prisme(vitre, [(x - w / 2, z), *C, (x + w / 2, z)][::-1], y - .12, y + .3)
        if self.lod == 2:
            return
        self.balayer("StoneB", [(x - w / 2, y, z - .1), *[(p, y, q) for p, q in C], (x + w / 2, y, z - .1)], [(.05, -.3), (.05, sail), (-cadre * .7, sail), (-cadre, -.3)], haut=(0, -1, 0))
        if appui:
            self.bx("StoneB", x - w / 2 - cadre * 1.2, y - sail - .35, z - .8, w + cadre * 2.4, sail + .6, .75)
        if croisillon and not self.lod:
            self.bx("Bronze", x - .13, y - .28, z, .26, .22, h - .3)
            for k in range(1, max(2, round(h / 3))):
                zz = z + (h - w * .6) * k / max(2, round(h / 3))
                self.bx("Bronze", x - w / 2, y - .26, zz, w, .18, .22)

    def archere(self, x, z, h=5.0, y=0.0):
        """Fente de tir, bordée de deux montants (repère du mur)."""
        self.bx("Charbon", x - .35, y - .08, z, .7, .4, h)
        if self.lod < 2:
            for s in (-1, 1):
                self.hexa("StoneB", [(x + s * .35, y - .35, z - .5), (x + s * 1.1, y - .3, z - .5), (x + s * 1.1, y + .4, z - .5), (x + s * .35, y + .4, z - .5)][::s], [(x + s * .35, y - .35, z + h), (x + s * 1.1, y - .3, z + h - .6), (x + s * 1.1, y + .4, z + h - .6), (x + s * .35, y + .4, z + h)][::s])
            self.hexa("StoneB", [(x - 1.3, y - .5, z - .9), (x + 1.3, y - .5, z - .9), (x + 1.3, y + .4, z - .9), (x - 1.3, y + .4, z - .9)], [(x - 1.1, y - .3, z), (x + 1.1, y - .3, z), (x + 1.1, y + .4, z), (x - 1.1, y + .4, z)])
            self.hexa("StoneB", [(x - 1.1, y - .4, z + h - .3), (x + 1.1, y - .4, z + h - .3), (x + 1.1, y + .4, z + h - .3), (x - 1.1, y + .4, z + h - .3)], [(x - .2, y - .4, z + h + 1), (x + .2, y - .4, z + h + 1), (x + .2, y + .4, z + h + 1), (x - .2, y + .4, z + h + 1)])

    def pinacle(self, x, y, z, w=2.4, h=9.0):
        """Petit clocheton : dé de pierre, flèche d'ardoise, bouton d'or."""
        self.bx("Stone", x - w / 2, y - w / 2, z - .5, w, w, h * .42 + .5)
        a, q = w / 2 + .3, z + h * .42
        self.bx("StoneB", x - a, y - a, q, 2 * a, 2 * a, .6)
        self.hexa("Roof", [(x - w * .52, y - w * .52, q + .6), (x + w * .52, y - w * .52, q + .6), (x + w * .52, y + w * .52, q + .6), (x - w * .52, y + w * .52, q + .6)], [(x - .1, y - .1, z + h), (x + .1, y - .1, z + h), (x + .1, y + .1, z + h), (x - .1, y + .1, z + h)])
        if not self.lod:
            self.tour("Or", [(.05, -.3), (.42, .1), (.3, .5), (.05, 1.5)], 6, x, y, z + h)

    def clou(self, cle, x, y, z, r, s=-1):
        """Tête de clou à quatre pans, tournée vers s * Y."""
        P = [(x - r, y, z - r), (x + r, y, z - r), (x + r, y, z + r), (x - r, y, z + r), (x, y + s * r * .8, z)]
        F = [(3, 2, 1, 0), (0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)]
        self.ajoute(cle, P, F)

    def banniere(self, x, z, w, h, y=-1.2, cle="Cloth", vent=0.0, signe=True, barre=True, cle2="ClothB", dos=False):
        """Longue bannière en deux pointes, bordée, frappée de la ligne d'or fendue (repère du mur, haut en z)."""
        nx, nz = (4, 7) if not self.lod else (2, 4) if self.lod == 1 else (2, 1)

        def f(u, v):
            q = v * v
            return x + (u - .5) * w * (1 - .05 * math.sin(math.pi * v)) + vent * q * 2, y - .5 * math.sin(v * 5 + u * 2.2) * (.25 + v) - .5 * math.sin(u * TAU * 1.0 + v * 2) * .5 * v - vent * q, z - h * v
        P = []
        for j in range(nz + 1):
            for i in range(nx + 1):
                u, v = i / nx, j / nz
                if j == nz:
                    v = 1 - .11 * (1 - abs(2 * u - 1) * 1.0) * (1 if nx > 2 or i == 1 else 0) + .0
                P.append(f(u, v))
        F = {}
        for j in range(nz):
            for i in range(nx):
                k = j * (nx + 1) + i
                F.setdefault(cle2 if (i in (0, nx - 1) and nx > 2) else cle, []).append((k, k + nx + 1, k + nx + 2, k + 1))
        for c, L in F.items():
            util = sorted({i for t in L for i in t})
            num = {i: n for n, i in enumerate(util)}
            self.toile(c, [P[i] for i in util], [tuple(num[i] for i in t) for t in L], .16)
        if signe and self.lod < 2:
            for s in ((-1, 1) if dos and not self.lod else (-1,)):       # deux faces si elle pend dans le vide
                L, N = [(.5, .06), (.5, .34), (.44, .4), (.56, .5), (.5, .56), (.5, .84)], []
                M_ = []
                for (u0, v0), (u1, v1) in zip(L, L[1:]):
                    m_ = 1 if self.lod else max(1, round((v1 - v0) * 7))
                    M_ += [(lerp(u0, u1, i / m_), lerp(v0, v1, i / m_)) for i in range(m_)]
                M_.append(L[-1])
                for u, v in M_:
                    a, b = f(u - .035, v), f(u + .035, v)
                    N += [(a[0], a[1] + s * .22, a[2]), (b[0], b[1] + s * .22, b[2])]
                self.toile("Or", N, [(2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1) for i in range(len(M_) - 1)], .1)
        if barre:
            self.cyl("Bronze", (x - w / 2 - .7, y, z + .1), (x + w / 2 + .7, y, z + .1), .22, n=6)
            if not self.lod:
                for s in (-1, 1):
                    self.tour("Or", [(.05, -.45), (.4, -.1), (.4, .2), (.05, .7)], 6, x + s * (w / 2 + .8), y, z)
                    self.poutre("Bronze", (x + s * w * .3, y, z + .2), (x + s * w * .3, .4, z + 1.4), .22)

    def main(self, p, d, haut, e=1.0, cle="Statue", ferme=.8):
        """Main de statue : paume et quatre doigts repliés, pouce ; d = direction des doigts, haut = dos de la main."""
        d, h = Vector(d).normalized(), Vector(haut).normalized()
        c = d.cross(h).normalized()
        h, p = c.cross(d), Vector(p)
        P = lambda a, b, k: tuple(p + (d * a + c * b + h * k) * e)
        self.hexa(cle, [P(-.3, -.42, -.18), P(-.3, .42, -.18), P(.75, .5, -.18), P(.75, -.5, -.18)], [P(-.3, -.36, .2), P(-.3, .36, .2), P(.75, .44, .22), P(.75, -.44, .22)])
        if self.lod:
            return
        for i in range(4):
            b = -.38 + .255 * i
            L = (.85, 1.0, .95, .75)[i]
            self.tube(cle, [P(.6, b, .02), P(.6 + L * .55, b, .02 - .15 * ferme), P(.6 + L * (1 - .55 * ferme), b, -.3 - .55 * ferme)], .125 * e, 4)
        self.tube(cle, [P(.0, -.4, -.05), P(.45, -.78, -.2), P(.85, -.72, -.45)], .14 * e, 4)

    def statue(self, x, y, z, h=26.0, rz=0.0, objet="lanterne"):
        """Figure debout, robe à grands plis, manteau, capuche ourlée d'où sort un visage ; elle lève une lanterne ou tient un registre."""
        e = h / 26.0
        with self.a(x, y, z, rz, e=e):
            def plis(t, v):
                k = max(0, 1 - v * 1.05)
                a = 7 * t + .8 * math.sin(2 * t + 1) + v * .9
                return 1 + k ** .7 * (.17 * (abs(math.cos(a)) * 1.7 - 1.05) + .04 * math.cos(5 * t + 2))
            self.loft("Statue", [(0, 0, 0, 3.9, 3.45), (.5, 0, 0, 3.8, 3.35), (4, .1, .05, 3.2, 2.75), (8, .15, .1, 2.75, 2.3), (12, .1, .1, 2.35, 1.9), (14.4, 0, 0, 2.1, 1.65),
                                 (16.8, 0, 0, 2.5, 1.8), (19, 0, .1, 2.6, 1.6), (20.6, 0, .15, 1.5, 1.2)], 42, plis)

            def manteau(t, v):                                      # ouvert devant : deux longs pans, épaules carrées
                av = math.exp(-((math.sin(t) + 1) / .42) ** 2)
                k = max(0, 1 - v)
                return (1 + .10 * k * (abs(math.cos(5.5 * t + .4)) * 1.8 - 1)) * (1 - .42 * av)
            self.loft("Statue", [(.9, 0, .7, 4.5, 3.9), (1.4, 0, .7, 4.5, 3.9), (6, 0, .7, 3.85, 3.2), (11, 0, .55, 3.3, 2.7), (15, 0, .45, 3.15, 2.35), (18.0, 0, .35, 3.35, 2.2), (19.4, 0, .35, 3.1, 1.95), (20.7, 0, .4, 1.9, 1.5)], 33, manteau)
            # ceinture, étole frappée de la ligne d'or
            self.tour("Bronze", [(2.12, 13.9), (2.3, 14.1), (2.3, 14.8), (2.12, 15)], 14, m=Matrix.Diagonal((1.03, .84, 1, 1)))
            q = [(14.2, -1.95, .8), (10.5, -2.35, .95), (6, -2.95, 1.1), (2.2, -3.55, 1.25)]
            P = [(s * w, y_ - .12, z_) for z_, y_, w in q for s in (-1, 1)] + [(0, q[-1][1] - .2, 1.2)]
            self.toile("Statue", P, [(2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1) for i in range(3)] + [(6, 8, 7)], .3)
            if self.lod < 2:
                L = [(0, 13.6), (0, 10.4), (-.35, 9.2), (.4, 7.6), (0, 6.4), (0, 3)]
                yy = lambda z_: O.np.interp(z_, [2.2, 6, 10.5, 14.2], [-3.55, -2.95, -2.35, -1.95]) - .36
                self.toile("Or", [(a + s * .2, float(yy(z_)), z_) for a, z_ in L for s in (-1, 1)], [(2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1) for i in range(5)], .12)
            # tête : visage, puis capuche en coque ourlée
            self.loft("Statue", [(20.2, 0, -.1, .75, .75), (21.2, 0, -.35, .72, .85), (21.7, 0, -.55, .95, 1.0), (22.6, 0, -.55, 1.1, 1.1), (23.5, 0, -.45, 1.05, 1.05), (24.2, 0, -.2, .7, .8)], 14)
            if not self.lod:                                         # nez, arcades, bouche
                self.hexa("Statue", [(-.2, -1.92, 22.05), (.2, -1.92, 22.05), (.2, -1.4, 22.0), (-.2, -1.4, 22.0)], [(-.09, -1.68, 23.0), (.09, -1.68, 23.0), (.12, -1.4, 23.0), (-.12, -1.4, 23.0)])
                for s in (-1, 1):
                    self.hexa("Statue", [(s * .08, -1.72, 22.95), (s * .8, -1.42, 22.9), (s * .8, -1.0, 22.9), (s * .08, -1.2, 22.95)][::s], [(s * .08, -1.66, 23.2), (s * .8, -1.36, 23.1), (s * .8, -1.0, 23.1), (s * .08, -1.2, 23.2)][::s])
                self.bx("StoneE", -.3, -1.6, 21.62, .6, .3, .1)
            A = [(20.5, 1.35, -1.0), (21.6, 1.5, -1.5), (22.8, 1.55, -1.75), (23.9, 1.2, -1.8), (24.8, 0, -1.75)]     # ourlet : (z, x, y)
            B_ = [(20.3, 2.0, .3), (21.6, 2.05, .35), (22.8, 2.0, .45), (24.2, 1.65, .5), (25.6, 0, .45)]
            C = [(20.2, 1.3, 1.7), (21.6, 1.35, 1.95), (22.8, 1.2, 2.05), (24.0, .9, 1.9), (25.0, 0, 1.6)]
            H = []
            for k in range(3):
                L = (A, B_, C)[k]
                H.append([(-x_, y_, z_) for z_, x_, y_ in L] + [(x_, y_, z_) for z_, x_, y_ in L[-2::-1]])
            P = [p_ for L in H for p_ in L] + [(0, 2.2, 20.3), (0, 2.45, 22.2), (0, 2.2, 24)]
            F = [(k * 9 + i, k * 9 + i + 1, (k + 1) * 9 + i + 1, (k + 1) * 9 + i) for k in range(2) for i in range(8)]
            F += [(18, 19, 28, 27), (19, 20, 28), (20, 21, 29, 28), (21, 22, 29), (22, 23, 29), (23, 24, 28, 29), (24, 25, 28), (25, 26, 27, 28)]
            self.toile("Statue", P, F, .34)
            self.tube("Statue", [(x_, y_ - .05, z_) for x_, y_, z_ in H[0]], .24, 5)

            def bras(P, r0=1.15, r1=1.0, r2=1.45):                    # épaule, coude, manche évasée
                self.tube("Statue", P, (lambda t: lerp(r0, r1, t * 2) if t < .5 else lerp(r1, r2, t * 2 - 1)) if not self.lod else r0, 10)
                a, b = Vector(P[-2]), Vector(P[-1])
                d = (b - a).normalized()
                self.tube("Statue", [tuple(b - d * .6), tuple(b + d * .75)], .5, 6)
            if objet == "lanterne":
                bras([(-2.5, .2, 19), (-3.6, -.5, 17.7), (-4.4, -1.8, 18.2), (-4.6, -3.0, 20.0), (-4.55, -3.6, 21.9)])
                bras([(2.5, .2, 19), (3.6, -.3, 17.0), (3.5, -1.5, 15.2), (2.3, -2.7, 14.8), (1.3, -3.2, 14.9)])
                self.main((-4.55, -3.85, 23.0), (0, -.5, 1), (0, 1, .4), 1.25)
                self.main((.75, -3.45, 14.95), (-1, -.15, 0), (0, -1, .2), 1.2, ferme=1.0)
                self.tube("Bronze", [(-4.55, -4.3, 24.1), (-4.55, -4.7, 24.7), (-4.55, -5.1, 24.2), (-4.55, -5.1, 22.6)], .13, 5)
                with self.a(-4.55, -5.1, 18.6):
                    self.fanal(1.3)
                self.tube("Bronze", [(.1, -3.75, 17.4), (.1, -3.95, 8), (.1, -4.15, .2)], .26, 6)               # bâton de veilleur
                self.anneau("Or", (.1, -3.75, 18.7), 1.2, .22, 14, 5, "Y", .35, TAU - .35)
            else:
                bras([(-2.5, .2, 19), (-3.6, -.4, 17.0), (-3.6, -1.6, 15.6), (-2.7, -2.9, 15.0), (-1.9, -3.7, 15.0)])
                bras([(2.5, .2, 19), (3.7, -.5, 17.4), (3.9, -1.8, 16.8), (3.2, -3.1, 17.6), (2.5, -3.9, 18.5)])
                for q in (-1, 1):                                # registre ouvert
                    self.hexa("StoneB", [(0, -6.0, 15.7), (q * 2.9, -6.0, 16.3), (q * 2.9, -3.2, 17.0), (0, -3.2, 16.4)][::q], [(0, -6.1, 16.4), (q * 2.9, -6.1, 16.85), (q * 2.9, -3.3, 17.55), (0, -3.3, 17.1)][::q])
                    self.hexa("Bronze", [(0, -6.2, 15.4), (q * 3.1, -6.2, 16.0), (q * 3.1, -3.0, 16.8), (0, -3.0, 16.2)][::q], [(0, -6.2, 15.65), (q * 3.1, -6.2, 16.25), (q * 3.1, -3.0, 17.05), (0, -3.0, 16.45)][::q])
                if self.lod < 2:
                    self.toile("Or", [(-.1, -6.35, 15.8), (-.1, -6.4, 13.6), (.35, -6.4, 13.2), (.35, -6.35, 15.8)], [(0, 1, 2, 3)], .12)
                self.main((-1.45, -4.3, 15.1), (.75, -.55, .1), (0, .3, -1), 1.25, ferme=.5)
                self.main((2.1, -4.4, 19.1), (-.5, -.8, .1), (.3, 0, 1), 1.2)
                self.toile("Or", [(1.35, -4.9, 17.5), (1.75, -5.1, 19.6), (2.6, -4.9, 22.2), (3.3, -4.4, 23.4), (3.1, -4.4, 21.6), (2.3, -4.7, 19.4)], [(0, 1, 5), (1, 2, 4, 5), (2, 3, 4)], .16)
        self.col((x, y + .1, z + h / 2 - .4), (6.8 * e, 6.4 * e, h * .94), rz)

    def fanal(self, e=1.0, feu=True):
        """Lanterne de bronze à huit côtés, coiffée, suspendue ou posée ; base à z = 0, hauteur 4,6."""
        with self.a(e=e):
            n = 6 if not self.lod and e >= .9 else 4
            self.tour("Bronze", [(.5, 0), (1.25, .25), (.95, .6)], n)
            self.tour("Glow" if feu else "Glass", [(.6, .55), (.95, 1.8), (.8, 3)], n)
            for i in range(0 if self.lod else n):
                a = TAU * i / n
                self.poutre("Bronze", (.98 * math.cos(a), .98 * math.sin(a), .5), (1.08 * math.cos(a), 1.08 * math.sin(a), 3.05), .2)
            self.tour("Bronze", [(1.3, 2.95), (1.38, 3.2), (.62, 3.9), (.05, 4.7)], n)
            if not self.lod:
                self.tour("Or", [(.03, 4.5), (.22, 4.75), (.03, 5.1)], 5)

    def colonne(self, x, y, z0, z1, r, n=10, cle="StoneB", galbe=.12, chapiteau=True):
        """Colonne à base et chapiteau évasé."""
        h = z1 - z0
        e = r * 1.0
        p = [(r * 1.45, 0), (r * 1.45, .35 * e), (r * 1.15, .7 * e), (r, 1.0 * e), (r * (1 + galbe * .5), h * .4), (r * (1 - galbe), h - 2.0 * e), (r * 1.1, h - 1.7 * e), (r * 1.0, h - 1.5 * e), (r * 1.55, h - .4 * e), (r * 1.6, h)]
        if self.lod:
            p = [p[0], p[3], p[5], p[-1]]
        self.tour(cle, p, n, x, y, z0)

    def roue_dentee(self, c, r, ep, n=14, cle="Bronze", moyeu="BronzeB"):
        """Roue dentée d'axe X."""
        M = Matrix.Translation(c) @ Matrix.Rotation(math.pi / 2, 4, "Y")
        self.tour(cle, [(r * .72, -ep / 2), (r * .95, -ep / 2), (r * .95, ep / 2), (r * .72, ep / 2), (r * .72, -ep / 2)], 12, m=M)
        self.tour(moyeu, [(r * .24, -ep * .8), (r * .24, ep * .8)], 8, m=M)
        with self.a(m=M):
            for i in range(n - 4):
                a = TAU * i / (n - 4)
                self.poutre(cle, (r * .92 * math.cos(a), r * .92 * math.sin(a), 0), (r * 1.12 * math.cos(a), r * 1.12 * math.sin(a), 0), .34, ep * .9, fin=.7)
            for i in range(4):
                a = TAU * i / 4
                self.poutre(cle, (0, 0, 0), (r * .8 * math.cos(a), r * .8 * math.sin(a), 0), .36, ep * .6)

    def bougie(self, x, y, z, h=.7, cle="Papier", allume=True):
        super().bougie(x, y, z, h, cle, allume)

    def livre_ouvert(self, x, y, z, rz=0.0, e=1.0):
        """Grand registre ouvert : couverture, deux cahiers bombés, signet d'or."""
        with self.a(x, y, z, rz, e=e):
            self.bx("Cuir", -1.35, -.95, 0, 2.7, 1.9, .1)
            for s in (-1, 1):
                X = [0, .35, .8, 1.25]
                H = [.16, .34, .3, .2]
                P = [(s * a, y_, h) for y_ in (-.85, .85) for a, h in [*zip(X, H), (1.25, .1), (0, .1)]]
                F = [tuple(range(6)), tuple(range(6, 12))[::-1]] + [(i + 6, (i + 1) % 6 + 6, (i + 1) % 6, i) for i in range(6)]
                self.ajoute("Papier", P, F if s < 0 else [f[::-1] for f in F])
            self.bx("Or", .05, -1.2, .18, .12, 1.2, .05)

    def bloc(self, cle, c, t, b=.15, rz=0.0):
        self.biseau(cle, c, t, b, rz)


# ================================================================================================ export
def exporter(nom, fn, teint, chemin, lod=0, plafond=None, couleurs=None, prof=FOND, humide=True):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    m = Modele(nom, teint, lod)
    m.prof, m.sol_humide = prof, humide
    fn(m)
    for k, n in sorted(m.compte.items(), key=lambda q: -q[1])[:22]:
        print("COMPTE", nom, n, *k)
    tri = m.finir(plafond, couleurs)
    print("== enfouis retirés", nom, getattr(m, "retires", 0))
    _, objs = O.poser(nom, O.vers_meshes(m))
    for o in objs:
        o.data.materials.clear()
        mm = bpy.data.materials.new(o.name)
        mm.use_nodes = True
        mm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*[O._lin(v) for v in m.mailles[o.name][3]], 1)
        o.data.materials.append(mm)
    b = O.bornes(objs)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=chemin, export_format="GLB", use_selection=True, export_yup=True, export_texcoords=False,
                              export_animations=False, export_image_format="NONE", export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    return m, tri, b
