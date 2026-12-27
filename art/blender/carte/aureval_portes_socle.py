"""Socle des portes d'Auréval : copie de brechemoulin_socle.py (lui-même copié des maisons du Val d'Aube), réglée pour les grands ouvrages.

Repère : 1 unité = 1 stud, Z vers le haut, façade vers -Y, sol à z = 0 ; les fondations descendent à z = -prof.
Couleur vue = couleur de pièce x couleur de sommet (sRGB direct). Volumes fermés et tournés vers l'extérieur, contrôlés îlot par îlot.
"""
import json
import math
import os
import random
import sys
import time
from contextlib import contextmanager

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector, noise

ICI = os.path.dirname(os.path.abspath(__file__))
BLENDER = os.path.dirname(ICI)
ART = os.path.dirname(BLENDER)
sys.path[:0] = [ICI, BLENDER, os.path.join(BLENDER, "batiments")]
import numpy as np  # noqa: E402
from mathutils.bvhtree import BVHTree  # noqa: E402

import details as D  # noqa: E402
import val_daube_village_textures as TX  # noqa: E402

DOMAINE = "aureval_portes"
SORTIE = os.path.join(ART, "export", "carte", DOMAINE)
APERCU = os.path.join(ART, "preview", "carte")
TEX_BATIMENTS = os.path.join(ART, "export", "batiments", "textures")
BROUILLON = os.environ.get("AP_BROUILLON", "/tmp/claude-0/s/466780341681/scratchpad/aureval_portes")
TAU = math.tau
TRI_PIECE = 10000
BIOMES = ["prairie_vallonnee", "bocage_agricole"]

# clé : (couleur, matière Roblox, texture RF_ ou None, usage)
MATIERES = {
    "Wall": ((226, 205, 164), "Plaster", "torchis", "torchis des façades"),
    "WallB": ((236, 226, 204), "Plaster", "torchis", "enduit clair (intérieurs, second ton)"),
    "Stone": ((178, 166, 146), "Cobblestone", "pierre_champs", "pierre des champs"),
    "StoneB": ((172, 162, 144), "Limestone", "pierre_lisse", "pierre taillée : seuils, appuis, chaînes d'angle"),
    "Roof": ((182, 150, 100), "Grass", "chaume", "chaume, ou bardeaux de bois selon le modèle"),
    "RoofB": ((146, 118, 78), "Grass", "chaume", "faîtage, ou bardeaux d'un second ton"),
    "Wood": ((96, 66, 44), "Wood", "poutre", "charpente sombre"),
    "WoodB": ((150, 112, 74), "Wood", "bois", "planches claires"),
    "Trim": ((74, 70, 68), "Metal", "metal_martele", "ferrures"),
    "Glass": ((255, 206, 128), "Glass", None, "vitres (la nuit : Neon)"),
    "Glow": ((255, 184, 92), "Neon", None, "lumière : flamme, papier éclairé"),
    "Accent": ((86, 118, 112), "Wood", "bois", "bois peint : volets, portes"),
    "AccentB": ((168, 74, 52), "Fabric", "tapis", "tissu, rubans"),
    "Cloth": ((222, 208, 180), "Fabric", "tapis", "toile, draps, papier"),
    "Foliage": ((92, 124, 62), "LeafyGrass", None, "feuillage"),
    "FoliageB": ((146, 170, 92), "LeafyGrass", None, "feuillage clair, choux"),
    "Fleur": ((226, 120, 110), "Fabric", None, "fleurs, fruits"),
    "Paille": ((196, 164, 106), "Grass", "chaume", "paille, corde, osier"),
    "Cuivre": ((190, 112, 66), "Metal", "metal_martele", "cuivre, terre cuite vernie"),
    "Terre": ((112, 84, 58), "Ground", "terre", "terre retournée"),
    "Sol": ((150, 116, 80), "WoodPlanks", "parquet", "plancher"),
    "Cuir": ((112, 70, 44), "Leather", "cuir", "cuir"),
    "Etain": ((168, 172, 176), "Metal", "metal_brosse", "acier, étain (coutures grises de Haldren)"),
    "Or": ((236, 184, 74), "Metal", "metal_brosse", "or : une seule chose"),
    "Charbon": ((40, 37, 36), "Slate", "pierre_sombre", "charbon, suie"),
    "Bronze": ((150, 112, 62), "Metal", "metal_martele", "bronze de cloche"),
    "Papier": ((240, 216, 168), "Fabric", None, "papier de lanterne"),
    "Pain": ((198, 138, 72), "SmoothPlastic", None, "pain, farine, fromage"),
}
# Pièce qui reçoit chaque teinte. Une maison peut en changer (clé `_pieces` de ses teintes).
PIECES = dict(Wall="Wall", WallB="Wall", Stone="Stone", StoneB="Stone", Charbon="Stone", Roof="Roof", RoofB="Roof", Wood="Wood", Trim="Wood",
              Glass="Glass", Glow="Glass")
PIECE_DEFAUT = "WoodB"          # planches, bois peint, toile, terre cuite, feuilles : tout le petit monde coloré
MATIERE_PIECE = dict(Wall=("Plaster", "torchis"), Stone=("Cobblestone", "pierre_champs"), Roof=("Wood", "bois"), Wood=("Wood", "poutre"),
                     WoodB=("Wood", "bois"), Glass=("Glass", None), Foliage=("LeafyGrass", None))
CHAUME = ("Grass", "chaume")
MOUSSE, HUMIDE = (150, 150, 120), (186, 168, 132)
BARDEAU = dict(Roof=(132, 104, 78), RoofB=(108, 92, 72))


def smin(a, b, k):
    h = max(k - abs(a - b), 0) / k
    return min(a, b) - h * h * k / 4


def lerp(a, b, t):
    return a + (b - a) * t


class Modele:
    prof = 0.0                      # profondeur des fondations sous z = 0
    porte_ombre = 6.0
    sol_humide = True

    def __init__(self, nom, teintes=None, lod=0):
        self.nom, self.lod = nom, int(lod)
        self.rng = random.Random(f"{nom}-1")
        self.mat = {k: v[0] for k, v in MATIERES.items()}
        teintes = dict(teintes or {})
        self.pieces = dict(PIECES, **teintes.pop("_pieces", {}))
        self.mat_piece = dict(MATIERE_PIECE, **teintes.pop("_matieres", {}))
        self.mousse, self.usure, self.ao = teintes.pop("_mousse", .25), teintes.pop("_usure", 1.0), teintes.pop("_ao", .55)
        for k, v in teintes.items():        # teinte neuve : (rgb, pièce) ou rgb
            if isinstance(v[0], (tuple, list)):
                self.mat[k], self.pieces[k] = tuple(v[0]), v[1]
            else:
                self.mat[k] = tuple(v)
        self.groupes, self.T, self._pile = {}, Matrix.Identity(4), []
        self.collisions, self.points, self.lumieres, self.portes = [], {}, [], []
        self.deforme = None
        self.masse = False  # vrai : les murs ne créent pas de collision (boîte unique posée à la main)
        self.ouverts = {}

    # ---------------------------------------------------------------- socle
    def bm(self, cle, rgb=None):
        if cle not in self.groupes:
            assert cle in self.mat, cle
            self.groupes[cle] = bmesh.new()
        return self.groupes[cle]

    def piece(self, cle):
        return self.pieces.get(cle, PIECE_DEFAUT)

    @contextmanager
    def a(self, x=0.0, y=0.0, z=0.0, rz=0.0, m=None, e=1.0):
        """Repère local : translation, rotation en degrés autour de Z, matrice et échelle en option."""
        self._pile.append(self.T)
        self.T = self.T @ Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(rz), 4, "Z")
        if m is not None:
            self.T = self.T @ m
        if e != 1.0:
            self.T = self.T @ Matrix.Scale(e, 4)
        try:
            yield self
        finally:
            self.T = self._pile.pop()

    def u(self, a, b):
        return self.rng.uniform(a, b)

    def ajoute(self, cle, pts, faces):
        bm = self.bm(cle)
        vs = [bm.verts.new(self.T @ Vector(p)) for p in pts]
        vus = set()
        for f in faces:
            k = frozenset(f)
            if k in vus:  # feuille mince : l'autre face est décalée, jamais confondue
                c = [vs[i].co for i in f]
                n = (c[1] - c[0]).cross(c[2] - c[0])
                n = n.normalized() * .035 if n.length > 1e-9 else Vector()
                bm.faces.new([bm.verts.new(p + n) for p in c])
            else:
                vus.add(k)
                bm.faces.new([vs[i] for i in f])
        return vs

    def _echelle(self):
        return self.T.to_scale().x

    def col(self, c, t, rz=0.0, pente=0.0):
        """Boîte de collision ; c = centre local, rz en degrés, pente en radians autour de X local."""
        e = self._echelle()
        a = self.T.to_euler("XYZ").z
        self.collisions.append((tuple(self.T @ Vector(c)), tuple(v * e for v in t), a + math.radians(rz), pente))

    def col_rampe(self, a, b, largeur, ep=1.0):
        a, b = self.T @ Vector(a), self.T @ Vector(b)
        d = b - a
        rz, pente = math.atan2(-d.x, d.y), math.atan2(d.z, math.hypot(d.x, d.y))
        n = Matrix.Rotation(rz, 3, "Z") @ Matrix.Rotation(pente, 3, "X") @ Vector((0, 0, 1))
        self.collisions.append((tuple((a + b) / 2 - n * ep / 2), (largeur, d.length, ep), rz, pente))

    def point(self, nom, x=0.0, y=0.0, z=0.0):
        self.points[nom] = [round(v, 2) for v in self.T @ Vector((x, y, z))]

    def lumiere(self, x, y, z, portee=24, intensite=1.4, rgb=(255, 190, 110)):
        self.lumieres.append(dict(position=[round(v, 2) for v in self.T @ Vector((x, y, z))], couleur=list(rgb),
                                  portee=portee, intensite=intensite))

    # ---------------------------------------------------------------- volumes simples
    HEX = ((3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7))

    def hexa(self, cle, bas, haut):
        self.ajoute(cle, list(bas) + list(haut), self.HEX)

    def bx(self, cle, x, y, z, dx, dy, dz, g=0.0):
        """Boîte par son coin ; g = gigue des sommets (bois et pierre jamais parfaits)."""
        p = [(x + a * dx, y + b * dy, z + c * dz) for c in (0, 1) for a, b in ((0, 0), (1, 0), (1, 1), (0, 1))]
        if g:
            p = [tuple(v + self.u(-g, g) for v in q) for q in p]
        self.ajoute(cle, p, self.HEX)

    def bc(self, cle, cx, cy, cz, dx, dy, dz, rz=0.0, g=0.0):
        if rz:
            with self.a(cx, cy, cz, rz):
                self.bx(cle, -dx / 2, -dy / 2, -dz / 2, dx, dy, dz, g)
        else:
            self.bx(cle, cx - dx / 2, cy - dy / 2, cz - dz / 2, dx, dy, dz, g)

    def biseau(self, cle, c, t, b=0.1, rz=0.0):
        if self.lod:
            return self.bc(cle, *c, *t, rz)
        D.boite(self, cle, c, t, b, math.radians(rz), self.T, seg=1)

    def poutre(self, cle, a, b, w, h=None, haut=(0, 0, 1), arc=0.0, g=0.0, n=None, fin=1.0):
        """Pièce de bois de a vers b. arc = flèche (vers `haut`), fin = facteur de section au bout."""
        a, b, h = Vector(a), Vector(b), w if h is None else h
        d = b - a
        if d.length < 1e-4:
            return
        d.normalize()
        H = Vector(haut)
        if abs(d.dot(H)) > 0.97:
            H = Vector((0, 1, 0)) if abs(d.y) < 0.9 else Vector((1, 0, 0))
        s = d.cross(H).normalized()
        v = s.cross(d).normalized()
        n = n or (1 if not arc else (2 if self.lod else 4))
        if n == 1 and not self.lod and self.deforme:
            n = max(1, round((b - a).length / 11))       # suit la déformation de la maison
        pts, faces = [], []
        for i in range(n + 1):
            t = i / n
            o = a.lerp(b, t) + v * arc * math.sin(math.pi * t)
            k = lerp(1, fin, t)
            for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                pts.append(tuple(o + s * sx * w / 2 * k + v * sy * h / 2 * k + Vector([self.u(-g, g) if g else 0 for _ in range(3)])))
        for i in range(n):
            for j in range(4):
                p, q = i * 4 + j, i * 4 + (j + 1) % 4
                faces.append((p, q, q + 4, p + 4))
        faces += [(3, 2, 1, 0), tuple(n * 4 + j for j in range(4))]
        self.ajoute(cle, pts, faces)

    def cyl(self, cle, a, b, r0, r1=None, n=8, bouts=True):
        a, b, r1 = Vector(a), Vector(b), r0 if r1 is None else r1
        d = (b - a).normalized()
        s = d.orthogonal().normalized()
        q = d.cross(s)
        n = max(4, n // 2) if self.lod else n
        pts = [tuple(o + (s * math.cos(TAU * i / n) + q * math.sin(TAU * i / n)) * r) for o, r in ((a, r0), (b, r1)) for i in range(n)]
        faces = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
        if bouts:
            faces += [tuple(range(n))[::-1], tuple(range(n, 2 * n))]
        self.ajoute(cle, pts, faces)

    def tour(self, cle, profil, n=16, x=0.0, y=0.0, z=0.0, module=None, bouchons=True, m=None):
        """Révolution d'un profil [(rayon, z)]."""
        if self.lod:
            n = max(6, n // 2)
        M = self.T @ Matrix.Translation((x, y, z))
        D.tour(self, cle, profil, n, M @ m if m is not None else M, module, bouchons)

    def tube(self, cle, pts, r, n=6, bouts=True):
        if self.lod:
            n = 3
            pts = pts[::2] + ([pts[-1]] if len(pts) % 2 == 0 else [])
        D.tube(self, cle, pts, r, n, self.T, bouts)

    def anneau(self, cle, c, R, r, n=12, k=5, axe="Z", debut=0.0, fin=TAU):
        """Anneau (ou arc) de rayon R, section r."""
        ferme = abs(fin - debut - TAU) < 1e-6
        P = []
        for i in range(n + 1):
            t = debut + (fin - debut) * i / n
            a, b = R * math.cos(t), R * math.sin(t)
            P.append(tuple(Vector(c) + Vector({"Z": (a, b, 0), "Y": (a, 0, b), "X": (0, a, b)}[axe])))
        D.tube(self, cle, P, r, 3 if self.lod else k, self.T, not ferme)

    def pierre(self, cle, c, t, rz=0.0, g=0.12):
        """Pierre brute : bloc aux arêtes tombantes, dessus plus étroit (12 triangles)."""
        dx, dy, dz = (v / 2 for v in t)
        e = self.u(0.72, 0.9)
        p = [(-dx, -dy, -dz), (dx, -dy, -dz), (dx, dy, -dz), (-dx, dy, -dz), (-dx * e, -dy * e, dz), (dx * e, -dy * e, dz), (dx * e, dy * e, dz), (-dx * e, dy * e, dz)]
        p = [(a + self.u(-g, g) * dx * 2, b + self.u(-g, g) * dy * 2, h + self.u(-g, g) * dz) for a, b, h in p]
        with self.a(*c, rz):
            self.ajoute(cle, p, self.HEX)

    # ---------------------------------------------------------------- végétal de potager, fleurs
    def feuille(self, cle, p, d, nor, lg, la):
        p, d = Vector(p), Vector(d).normalized()
        s = d.cross(Vector(nor)).normalized() * la / 2
        mil = p + d * lg * 0.5 + Vector(nor).normalized() * lg * 0.08
        pts = [tuple(p), tuple(mil + s), tuple(p + d * lg), tuple(mil - s)]
        self.ajoute(cle, pts, ((0, 1, 2, 3), (3, 2, 1, 0)))

    def touffe(self, cle, c, r, n, taille, aplat=0.8):
        c = Vector(c)
        if self.lod:
            n, taille = max(3, n // 5), taille * 1.9
        for _ in range(n):
            d = Vector((self.rng.gauss(0, 1), self.rng.gauss(0, 1), abs(self.rng.gauss(0, 1)) * 0.9 + 0.1)).normalized()
            p = c + Vector((d.x, d.y, d.z * aplat)) * r * self.u(0.3, 0.85)
            self.feuille(cle, p, d + Vector((self.u(-.6, .6), self.u(-.6, .6), self.u(-.3, .5))), (d.y + .3, -d.x, .4), taille * self.u(.7, 1.3), taille * self.u(.45, .7))

    def chou(self, x, y, z=0.0, r=0.8, cle="FoliageB"):
        k = 5 if self.lod else 9
        for i in range(k):
            a, h = TAU * i / k * (1.62 if not self.lod else 1), i / k
            d = (math.cos(a), math.sin(a), 0.25 + 1.3 * h)
            self.feuille(cle, (x, y, z + 0.1), d, (-d[0], -d[1], 1.2), r * (1.15 - 0.45 * h), r * 0.95)
        if not self.lod:
            self.tour(cle, [(r * .3, 0), (r * .42, r * .3), (r * .28, r * .62), (0.01, r * .7)], 6, x, y, z, bouchons=False)

    # ---------------------------------------------------------------- murs
    def mur(self, cle, x0, x1, z0, z1, t=1.0, ouv=(), dedans=None, col=True, g=0.05, pas=4.2, portes=True):
        """Mur percé. Repère local : parement extérieur en y = 0, intérieur en y = t. ouv = [(x0, x1, z0, z1)]."""
        dedans = dedans or cle
        ouv = [tuple(o[:4]) for o in ouv] if self.lod < 2 else []

        def coupes(a, b, s, p):
            s = sorted({a, b, *(v for v in s if a < v < b)})
            r = [s[0]]
            for v in s[1:]:
                k = 1 if self.lod else max(1, math.ceil((v - r[-1]) / p))
                r += [lerp(r[-1], v, (i + 1) / k) for i in range(k)] if k > 1 else [v]
            return r
        X = coupes(x0, x1, [v for o in ouv for v in o[:2]], pas)
        Z = coupes(z0, z1, [v for o in ouv for v in o[2:]], pas)
        plein = {(i, j): not any(o[0] - 1e-4 <= (X[i] + X[i + 1]) / 2 <= o[1] and o[2] - 1e-4 <= (Z[j] + Z[j + 1]) / 2 <= o[3] for o in ouv)
                 for i in range(len(X) - 1) for j in range(len(Z) - 1)}
        bord = {v for o in ouv for v in o}
        A, B = {}, {}
        ba, bb = self.bm(cle), self.bm(dedans)

        def sommet(d, bm, i, j, y, s):
            if (i, j) not in d:
                q = 0 if (X[i] in bord or i in (0, len(X) - 1)) else self.u(-g, g) * 2
                d[(i, j)] = bm.verts.new(self.T @ Vector((X[i], y + q * s, Z[j])))
            return d[(i, j)]

        def quad(bm, p):
            bm.faces.new([bm.verts.new(v) for v in p])

        def juste(q, i, j):
            a, b = i if abs(q[0] - X[i]) < 1e-6 else i + 1, j if abs(q[2] - Z[j]) < 1e-6 else j + 1
            return (sommet(A, ba, a, b, 0, 1) if q[1] == 0 else sommet(B, bb, a, b, t, -1)).co.copy()
        for (i, j), ok in plein.items():
            if not ok:
                continue
            ba.faces.new([sommet(A, ba, a, b, 0, 1) for a, b in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))])
            bb.faces.new([sommet(B, bb, a, b, t, -1) for a, b in ((i + 1, j), (i, j), (i, j + 1), (i + 1, j + 1))])
            for di, dj, p in ((-1, 0, ((X[i], t, Z[j]), (X[i], 0, Z[j]), (X[i], 0, Z[j + 1]), (X[i], t, Z[j + 1]))),
                              (1, 0, ((X[i + 1], 0, Z[j]), (X[i + 1], t, Z[j]), (X[i + 1], t, Z[j + 1]), (X[i + 1], 0, Z[j + 1]))),
                              (0, 1, ((X[i], 0, Z[j + 1]), (X[i + 1], 0, Z[j + 1]), (X[i + 1], t, Z[j + 1]), (X[i], t, Z[j + 1]))),
                              (0, -1, ((X[i], t, Z[j]), (X[i + 1], t, Z[j]), (X[i + 1], 0, Z[j]), (X[i], 0, Z[j])))):
                if not plein.get((i + di, j + dj)):
                    quad(ba, [juste(q, i, j) for q in p])
        if col and not self.masse:
            pl = sorted(o for o in ouv if portes and o[2] <= z0 + 1.2)
            a = x0
            for o in pl:
                if o[0] - a > 0.1:
                    self.col(((a + o[0]) / 2, t / 2, (z0 + z1) / 2), (o[0] - a, t, z1 - z0))
                if z1 - o[3] > 0.1:
                    self.col(((o[0] + o[1]) / 2, t / 2, (o[3] + z1) / 2), (o[1] - o[0], t, z1 - o[3]))
                a = o[1]
            if x1 - a > 0.1:
                self.col(((a + x1) / 2, t / 2, (z0 + z1) / 2), (x1 - a, t, z1 - z0))

    def pignon(self, cle, x0, x1, z0, zf, t=1.0, xf=None, dedans=None, coupe=None):
        """Triangle de pignon ; coupe = hauteur où il est rogné (croupe)."""
        xf = (x0 + x1) / 2 if xf is None else xf
        if coupe:
            k = (coupe - z0) / (zf - z0)
            P = [(x0, z0), (x1, z0), (lerp(x1, xf, k), coupe), (lerp(x0, xf, k), coupe)]
        else:
            P = [(x0, z0), (x1, z0), (xf, zf)]
        n = len(P)
        pts = [(x, y, z) for y in (0, t) for x, z in P]
        self.ajoute(cle, pts, [tuple(range(n))] + [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)])
        self.ajoute(dedans or cle, pts[n:], [tuple(range(n))[::-1]])

    def soubassement(self, x0, x1, h=1.6, saillie=0.45, cle="Stone", sauf=()):
        """Rang de grosses pierres au pied d'un mur (repère du mur), quelques-unes plus haut."""
        if self.lod:
            return self.bx(cle, x0, -saillie, 0, x1 - x0, saillie + 0.1, h * 0.8)
        x = x0
        while x < x1 - 0.3:
            w = min(self.u(1.5, 3.2), x1 - x)
            hh = h * self.u(0.7, 1.15)
            if not any(a - 0.2 < x + w / 2 < b + 0.2 for a, b in sauf):
                self.pierre(cle, (x + w / 2, 0.05 - saillie * 0.35, hh / 2 - 0.05), (w * 0.99, saillie * 1.5, hh), g=0.07)
            x += w

    def chaine(self, x, y, z0, z1, l=1.7, cle="StoneB"):
        """Chaîne d'angle : blocs alternés, légèrement saillants."""
        if self.lod:
            return self.bc(cle, x, y, (z0 + z1) / 2, l, l, z1 - z0)
        z, i = z0, 0
        while z < z1 - 0.2:
            h = min(self.u(1.0, 1.7), z1 - z)
            a, b = (l * 1.35, l * 0.95) if i % 2 else (l * 0.95, l * 1.35)
            self.bc(cle, x, y, z + h / 2, a * self.u(.92, 1.06), b * self.u(.92, 1.06), h * 0.96, g=0.05)
            z, i = z + h, i + 1

    def pans(self, x0, x1, z0, z1, ouv=(), motif="echarpe", w=0.75, ep=0.32, pas=5.5, mi=None, cle="Wood", bords=True, haut=True, bas=True):
        """Colombage appliqué devant un mur : sablières, poteaux, traverses et décharges selon le motif."""
        W = w
        g = 0.04

        def piece(a, b, l=W, arc=0.0):
            self.poutre(cle, (a[0], -ep / 2 + 0.06, a[1]), (b[0], -ep / 2 + 0.06, b[1]), ep + 0.12 + self.u(-.05, .05), l * self.u(.9, 1.1), haut=(-(b[1] - a[1]), 0, b[0] - a[0]) if arc else (1, 0, 0) if abs(b[0] - a[0]) < 1e-3 else (0, 0, 1), arc=arc, g=0 if self.lod else g)
        if bas:
            piece((x0, z0 + W / 2), (x1, z0 + W / 2))
        if haut:
            piece((x0, z1 - W / 2), (x1, z1 - W / 2), W * 1.15)
        zb, zt = z0 + (W if bas else 0), z1 - (W if haut else 0)
        xs = set()
        if bords:
            xs |= {x0 + W / 2, x1 - W / 2}
        for o in ouv:
            xs |= {o[0] - W / 2, o[1] + W / 2}
        xs = sorted(xs) or [x0, x1]
        tous = [xs[0]]
        for v in xs[1:]:
            a = tous[-1]
            if v - a < W * 0.9:
                continue
            if not any(o[0] - 0.1 <= (a + v) / 2 <= o[1] + 0.1 for o in ouv):
                n = max(1, round((v - a) / pas))
                tous += [lerp(a, v, i / n) for i in range(1, n)]
            tous.append(v)
        for x in tous:
            piece((x, zb), (x + self.u(-.1, .1), zt))
        k = 0
        for a, b in zip(tous, tous[1:]):
            m = (a + b) / 2
            o = next((o for o in ouv if o[0] - 0.1 <= m <= o[1] + 0.1), None)
            A, B = a + W / 2, b - W / 2
            if o:
                if o[2] > zb + W:
                    piece((A, o[2] - W / 2), (B, o[2] - W / 2))
                    if o[2] - zb > 3 and not self.lod:
                        piece((m, zb), (m, o[2] - W), W * 0.8)
                if o[3] < zt - W * 0.6:
                    piece((A, o[3] + W / 2), (B, o[3] + W / 2))
                continue
            zm = mi if mi else (zb + zt) / 2
            k += 1
            if B - A < 1.4:
                continue
            if motif == "echarpe":
                piece((A, zb) if k % 2 else (A, zt), (B, zt) if k % 2 else (B, zb), W * .85)
            elif motif == "croix":
                piece((A, zb), (B, zt), W * .8)
                piece((A, zt), (B, zb), W * .75)
            elif motif == "grille":
                piece((A, zm), (B, zm), W * .85)
                if k % 2:
                    piece((A, zb), (B, zm - W * .4), W * .75)
                else:
                    piece((A, zm - W * .4), (B, zb), W * .75)
            elif motif == "courbe":
                piece((A, zm + self.u(-.2, .2)), (B, zm), W * .8)
                s = 1 if k % 2 else -1
                a0, b0 = ((A, zb), (B, zm - W * .4)) if s > 0 else ((B, zb), (A, zm - W * .4))
                piece(a0, b0, W * .8, arc=0.7)
                if not self.lod:
                    a0, b0 = ((B, zt), (A, zm + W * .4)) if s > 0 else ((A, zt), (B, zm + W * .4))
                    piece(a0, b0, W * .7, arc=0.6)
            elif motif == "epi":
                piece((A, zb), (m, zm), W * .75)
                piece((B, zb), (m, zm), W * .75)
                piece((A, zm), (m, zt), W * .75)
                piece((B, zm), (m, zt), W * .75)

    # ---------------------------------------------------------------- ouvertures (repère du mur)
    def fenetre(self, x0, x1, z0, z1, t=1.0, volets="Accent", carreaux=(2, 3), fleurs=False, applique=False, angle=None, lumiere=False):
        """Fenêtre à petits carreaux dans une ouverture, ou en applique sur un pignon."""
        y = -0.12 if applique else min(0.45, t * 0.45)
        f, w, h = 0.32, x1 - x0, z1 - z0
        self.bx("Glass", x0 + .05, y if self.lod < 2 else -.14, z0 + .05, w - .1, 0.12, h - .1)
        if self.lod:
            if volets and self.lod < 2:
                for s in (-1, 1):
                    self.bc(volets, x0 - w * .26 if s < 0 else x1 + w * .26, -.3, (z0 + z1) / 2, w * .48, .2, h)
            return
        yf = y - 0.16
        for a, b in (((x0, z0 + f / 2), (x1, z0 + f / 2)), ((x0, z1 - f / 2), (x1, z1 - f / 2))):
            self.poutre("Wood", (a[0], yf, a[1]), (b[0], yf, b[1]), 0.34, f, g=.02)
        for x in (x0 + f / 2, x1 - f / 2):
            self.poutre("Wood", (x, yf, z0), (x, yf, z1), 0.32, f, haut=(1, 0, 0), g=.02)
        for i in range(1, carreaux[0]):
            x = lerp(x0, x1, i / carreaux[0])
            self.bc("Wood", x, y - .05, (z0 + z1) / 2, .16, .16, h - .2)
        for i in range(1, carreaux[1]):
            self.bc("Wood", (x0 + x1) / 2, y - .04, lerp(z0, z1, i / carreaux[1]), w - .2, .13, .13)
        self.bc("Wood", (x0 + x1) / 2, -.32, z0 - .16, w + .9, .85, .32, g=.03)
        if fleurs:
            self.jardiniere((x0 + x1) / 2, -.62, z0 + .02, w + .5)
        if volets:
            for s in (-1, 1):
                an = (angle if angle is not None else self.u(8, 34)) * s
                with self.a(x0 - .06 if s < 0 else x1 + .06, -.2, z0 - .05, -an if s > 0 else 180 - an):
                    self.volet(volets, w * .5, h + .1, 1 if s > 0 else -1)
        if lumiere:
            self.lumiere((x0 + x1) / 2, -1.5, (z0 + z1) / 2, 14, .7)

    def volet(self, cle, w, h, s=1):
        n = 3
        for i in range(n):
            self.bx(cle, i * w / n + .02, -.09, self.u(0, .06), w / n - .04, .16, h - self.u(0, .1))
        for z in (h * .18, h * .8):
            self.bx(cle, .05, -.2 if s > 0 else .07, z - .16, w - .1, .13, .32)
            self.bx("Trim", 0, -.25 if s > 0 else .2, z - .06, w * .7, .06, .12)

    def porte(self, x0, x1, z0, z1, t=1.0, cle="Accent", ouverte=0.0, seuil=True, gond=-1, nom="porte", marche=0.0, lanterne=True):
        """Porte de planches ferrées ; ouverte = angle en degrés (vers l'intérieur)."""
        w, h = x1 - x0, z1 - z0
        f = 0.6
        for x in (x0 - f * .3, x1 + f * .3):
            self.poutre("Wood", (x, .12, z0), (x, .12, z1 + .1), .7, f, haut=(1, 0, 0), g=.03)
        self.poutre("Wood", (x0 - .7, .1, z1 + .3), (x1 + .7, .1, z1 + .3), .8, .8, arc=0 if self.lod else .22, g=.03)
        if seuil:
            self.biseau("StoneB", ((x0 + x1) / 2, -.55, z0 - .16 + marche / 2), (w + 1.1, 2.0, .42), .1)
        if self.lod == 2:
            return self.bc(cle, (x0 + x1) / 2, -.1, (z0 + z1) / 2, w, .3, h)
        gx = x0 + .05 if gond < 0 else x1 - .05
        with self.a(gx, t * .45, z0 + .06, (ouverte if gond < 0 else -ouverte)):
            s = 1 if gond < 0 else -1
            n = 1 if self.lod else 5
            lw = w - .1
            for i in range(n):
                a = i * lw / n + .02
                self.bx(cle, a if s > 0 else -a - lw / n + .04, -.14, self.u(0, .05), lw / n - .04, .28 + self.u(-.03, .03), h - .16)
            if not self.lod:
                for z in (h * .16, h * .5, h * .83):
                    self.bx("Trim", 0 if s > 0 else -lw * .82, -.22, z - .13, lw * .82, .09, .26)
                    self.bc("Trim", s * lw * .82, -.18, z, .34, .09, .34)
                    for q in (.12, .4, .68):
                        self.bc("Trim", s * lw * q, -.26, z, .13, .08, .13)
                self.anneau("Trim", (s * lw * .86, -.32, h * .43), .26, .05, 8, 4, "Y")
        if nom:
            p = self.T @ Vector(((x0 + x1) / 2, -2.5, z0))
            self.portes.append(dict(nom=nom, position=[round(v, 2) for v in p], largeur=round(w, 2), hauteur=round(h, 2)))
        if lanterne and not self.lod:
            with self.a(x1 + 1.5, 0, z0 + h * .82):
                self.potence(1.3)

    def potence(self, lg=1.3, e=1.0):
        """Petite potence de fer et sa lanterne (repère du mur)."""
        self.tube("Trim", [(0, 0, .5), (0, -lg * .5, .72), (0, -lg, .6)], .06, 5)
        self.tube("Trim", [(0, 0, -.2), (0, -lg * .35, .15), (0, -lg * .6, .66)], .05, 4)
        with self.a(0, -lg, .55):
            self.falot(e)

    def falot(self, e=1.0, eteint=False):
        """Lanterne de maison : cage de bois, toit de tôle, flamme (pend de l'origine)."""
        with self.a(e=e):
            if self.lod:
                return self.bc("Glow", 0, 0, -.75, .55, .55, .8)
            self.anneau("Trim", (0, 0, -.08), .1, .03, 6, 3, "Y")
            self.tour("Trim", [(.06, -.12), (.14, -.2), (.5, -.4), (.52, -.47)], 6)
            self.tour("Glow" if not eteint else "Papier", [(.27, -1.12), (.31, -.8), (.27, -.47)], 6)
            for i in range(6):
                a = TAU * i / 6
                self.poutre("Trim", (.4 * math.cos(a), .4 * math.sin(a), -1.16), (.4 * math.cos(a), .4 * math.sin(a), -.44), .06)
            self.tour("Trim", [(.44, -1.22), (.44, -1.14), (.3, -1.1)], 6)
        if not eteint:
            self.lumiere(0, 0, -.8 * e, 14 * e, .9)

    def jardiniere(self, x, y, z, w):
        self.bc("WoodB", x, y, z + .3, w, .75, .6, g=.03)
        if self.lod:
            return self.bc("Foliage", x, y, z + .75, w * .95, .8, .5, g=.1)
        n = int(w * 3.2)
        for i in range(n):
            px = x - w / 2 + w * (i + .5) / n
            d = Vector((self.u(-.5, .5), self.u(-1, .15), self.u(.2, 1)))
            self.feuille("Foliage", (px, y, z + .5), d, (0.2, 1, .3), self.u(.5, .85), .36)
            if i % 2:
                self.fleur((px + self.u(-.1, .1), y - self.u(.05, .5), z + self.u(.7, 1.15)), .17)

    def fleur(self, p, r, cle="Fleur"):
        d = Vector((self.u(-.4, .4), -.8, .7)).normalized()
        s = d.orthogonal().normalized()
        q = d.cross(s)
        P = [tuple(Vector(p) + d * r * .5)] + [tuple(Vector(p) + (s * math.cos(TAU * i / 5) + q * math.sin(TAU * i / 5)) * r) for i in range(5)]
        self.ajoute(cle, P, [(0, i + 1, (i + 1) % 5 + 1) for i in range(5)])

    # ---------------------------------------------------------------- toits
    def couverture(self, f, nu=1, nv=1, rang=2.0, larg=2.2, forme="bardeau", ep=.36, sous="WoodB", cle="Roof", cle2="RoofB", autre=.16,
                   epais=.3, trou=None, ferme=False):
        """Couvre la surface f(s, v) : s de gauche à droite vu du dehors, v de l'égout au faîte. Un support fermé, puis des rangs de
        tuiles ; formes : bardeau, ecaille (bout rond), tuile (canal), lauze (dalle irrégulière). trou(s, v) = tuile manquante."""
        F = lambda s, v: Vector(f(s, v))

        def N(s, v):
            v, s = min(v, .96), min(max(s, .01), .99)
            n = (F(s + .01, v) - F(s - .01, v)).cross(F(s, min(1, v + .02)) - F(s, max(0, v - .02)))
            return n.normalized() if n.length > 1e-12 else Vector((0, 0, 1))
        if self.lod:
            nu, nv = max(1, round(nu / (2 * self.lod))) if nu > 1 else 1, max(1, round(nv / (2 * self.lod))) if nv > 1 else 1
            if ferme:
                nu = max(nu, 6)
        # support : coque fermée
        P0 = [F(i / nu, j / nv) + N(i / nu, j / nv) * k for k in (0, epais - .06) for j in range(nv + 1) for i in range(nu + 1)]
        w, M = nu + 1, (nu + 1) * (nv + 1)
        Q = []
        for j in range(nv):
            for i in range(nu):
                q = j * w + i
                Q += [(q + w, q + w + 1, q + 1, q), (M + q, M + q + 1, M + q + w + 1, M + q + w)]
        for i in range(nu):
            Q += [(i, i + 1, M + i + 1, M + i), (nv * w + i + 1, nv * w + i, M + nv * w + i, M + nv * w + i + 1)]
        for j in range(nv):
            Q += [(j * w + w, j * w, M + j * w, M + j * w + w), (j * w + nu, j * w + nu + w, M + j * w + nu + w, M + j * w + nu)]
        self.ajoute(sous, [tuple(p) for p in P0], Q)
        # rangs, à pas constant le long de la pente
        K = 24
        lg = [0.0]
        for i in range(K):
            lg.append(lg[-1] + (F(.5, (i + 1) / K) - F(.5, i / K)).length)
        L = lg[-1]

        def vde(d):
            d = max(0, min(L, d))
            k = next(i for i in range(K) if lg[i + 1] >= d - 1e-9)
            return (k + (d - lg[k]) / max(1e-9, lg[k + 1] - lg[k])) / K
        rangs = max(2, round(L / rang))
        if self.lod:
            rangs = max(2, rangs // (2 * self.lod))
        ns = 8 if nu > 1 or ferme else 1
        for i in range(rangs):
            v0, v1 = vde(L * i / rangs), vde(min(L, L * (i + 1.14) / rangs))
            if self.lod:
                m_ = max(1, nu)
                for q in range(m_):
                    a, b = q / m_, (q + 1) / m_
                    p = [(a, v0, .02), (b, v0, .02), (b, v0, ep), (a, v0, ep), (b, v1, .03), (a, v1, .03)]
                    self.ajoute(cle, [tuple(F(s, v) + N(s, v) * (epais + k)) for s, v, k in p], ((0, 1, 2, 3), (3, 2, 4, 5), (0, 5, 4, 1), (0, 3, 5), (1, 4, 2)))
                continue
            A = [F(k / ns, v0) for k in range(ns + 1)]
            w = sum((q - p).length for p, q in zip(A, A[1:]))
            if w < .25:
                continue
            x, bornes = (self.u(-.5, 0) * larg if forme != "tuile" else 0.0), []
            pas = larg if forme != "tuile" else w / max(1, round(w / larg))
            while x < w - (.35 * larg if forme != "tuile" else .3 * pas):
                bornes.append(max(0, x / w))
                x += pas * (self.u(.62, 1.32) if forme in ("bardeau", "lauze") else self.u(.93, 1.07) if forme == "ecaille" else 1)
            bornes.append(1.0)
            for a, b in zip(bornes, bornes[1:]):
                if trou and trou((a + b) / 2, (v0 + v1) / 2):
                    continue
                self._tuile(F, N, a, b, v0, v1, w, L, epais, ep, forme, cle2 if self.rng.random() < autre else cle, i == 0)

    def _tuile(self, F, N, a, b, v0, v1, w, L, epais, ep, forme, cle, bas):
        j = .05 / max(w, 1)
        c = (a + b) / 2
        n = N(c, (v0 + v1) / 2)
        monte = (F(c, v1) - F(c, v0)).normalized()
        d = -monte * self.u(-.12, .22)

        def P(s, v, k, g=1):
            return F(s, v) + n * (epais + k) + d * g
        if forme == "tuile":        # canal : arc de trois facettes
            h, S = (b - a) * w * .34, (a, a + (b - a) * .28, a + (b - a) * .72, b)
            H = (0, h, h, 0)
            p = [P(s, v0, q + ep * .5) for s, q in zip(S, H)] + [P(s, v1, q * .8 + .04, .3) for s, q in zip(S, H)] + [P(s, v0, max(-.02, q - .22)) for s, q in zip(S, H)]
            f = [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (8, 9, 1, 0), (9, 10, 2, 1), (10, 11, 3, 2), (8, 0, 4), (11, 7, 3)]
            f += [(11, 10, 9, 8), (4, 5, 6, 7), (8, 4, 7, 11)] if bas else []
            return self.ajoute(cle, [tuple(q) for q in p], f)
        if forme == "ecaille":
            e = ep * self.u(.8, 1.2)
            q = [(0, .3), (.22, .06), (.5, -.03), (.78, .06), (1, .3)]
            S = [(a + j + (b - a - 2 * j) * t, v0 + (v1 - v0) * r) for t, r in q]
            p = [P(s, v, .0) for s, v in S] + [P(s, v, e) for s, v in S] + [P(b - j, v1, .05), P(a + j, v1, .05)]
            f = [(i, i + 1, i + 6, i + 5) for i in range(4)] + [(5, 6, 7, 8, 9, 10, 11), (4, 10, 9), (0, 5, 11)]
            f += [(4, 3, 2, 1, 0, 11, 10)] if bas else []
            return self.ajoute(cle, [tuple(q_) for q_ in p], f)
        e = ep * (self.u(.75, 1.35) if forme == "bardeau" else self.u(.6, 1.9))
        g = 0 if forme == "bardeau" else (v1 - v0) * .22
        va, vb = v0 + self.u(-g, g * .3) if g else v0, v0 + self.u(-g, g * .3) if g else v0
        va, vb = max(0, va), max(0, vb)
        q = [P(a + j, va, 0), P(b - j, vb, 0), P(b - j, vb, e), P(a + j, va, e * self.u(.85, 1.1)), P(b - j, v1, .05), P(a + j, v1, .05)]
        self.ajoute(cle, [tuple(p) for p in q], ((0, 1, 2, 3), (3, 2, 4, 5), (1, 4, 2), (0, 3, 5)) + (((0, 5, 4, 1),) if bas else ()))

    def versant(self, e0, e1, r1, r0, rang=2.0, larg=2.2, ep=0.36, sous="WoodB", cle="Roof", cle2="RoofB", autre=0.16, epais=0.3, forme="bardeau", trou=None):
        """Pan plan. e0 -> e1 = égout de gauche à droite vu du dehors ; r0, r1 = haut du pan au-dessus de e0, e1."""
        e0, e1, r1, r0 = (Vector(p) for p in (e0, e1, r1, r0))
        L = (((r0 + r1) - (e0 + e1)) / 2).length
        self.couverture(lambda s, v: e0.lerp(r0, v).lerp(e1.lerp(r1, v), s), max(1, round((e1 - e0).length / 5)), max(1, round(L / 7)),
                        rang, larg, forme, ep, sous, cle, cle2, autre, epais, trou)

    def faitage(self, a, b, larg=1.3, pente=1.0, cle="RoofB", ep=.28, pas=2.4):
        """Planches faîtières en V renversé, à recouvrement."""
        a, b = Vector(a), Vector(b)
        d = b - a
        L = d.length
        d.normalize()
        s = d.cross(Vector((0, 0, 1))).normalized()
        n = 1 if self.lod else max(1, round(L / pas))
        for i in range(n):
            p, q = a + d * L * i / n - d * .12, a + d * L * (i + 1) / n + d * .12
            e = .05 + (.09 if i % 2 else 0)
            for k in (1, -1):
                ch = [Vector((0, 0, e)), s * k * larg + Vector((0, 0, e - larg * pente)), s * k * larg + Vector((0, 0, e - larg * pente + ep)), Vector((0, 0, e + ep * 1.25))]
                P = [tuple(o + c) for o in (p, q) for c in ch]
                f = ((3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6))
                self.ajoute(cle, P, f if k < 0 else [t[::-1] for t in f])

    def rive(self, e, f, croise=1.2, w=.42, h=1.0):
        """Planche de rive du bas e vers le faîte f, qui dépasse en croisillon."""
        e, f = Vector(e), Vector(f)
        d = (f - e).normalized()
        self.poutre("Wood", tuple(e - d * .3), tuple(f + d * croise), w, h, g=.03, fin=.8)

    def deux_pans(self, x0, x1, y0, y1, ze, zf, deb=2.0, debp=1.6, yf=None, rang=2.0, larg=2.2, chevrons=True, rives=True, **kw):
        """Toit à deux pans de bardeaux, faîtage le long de X. ze = haut des murs, zf = faîte (dessous du toit)."""
        yf = (y0 + y1) / 2 if yf is None else yf
        pa, pb = (zf - ze) / (yf - y0), (zf - ze) / (y1 - yf)
        X0, X1 = x0 - debp, x1 + debp
        A, B = (y0 - deb, ze - deb * pa), (y1 + deb, ze - deb * pb)
        self.versant((X0, A[0], A[1]), (X1, A[0], A[1]), (X1, yf, zf), (X0, yf, zf), rang, larg, **kw)
        self.versant((X1, B[0], B[1]), (X0, B[0], B[1]), (X0, yf, zf), (X1, yf, zf), rang, larg, **kw)
        self.faitage((X0 - .1, yf, zf + .75), (X1 + .1, yf, zf + .75), pente=(pa + pb) / 2)
        if rives:
            for x in (X0 + .1, X1 - .1):
                for (y, z) in (A, B):
                    self.rive((x, y, z + .15), (x, yf, zf + .35))
        if chevrons and not self.lod:
            n = max(2, round((x1 - x0) / 3.4))
            for i in range(n + 1):
                x = lerp(x0 + .3, x1 - .3, i / n)
                for (y, z), p, s in ((A, pa, 1), (B, pb, -1)):
                    self.poutre("Wood", (x, y + s * .2, z - .22 + .2 * p), (x, y + s * (deb + .8), z - .22 + (deb + .8) * p), .42, .5)
        return A, B

    def croupe(self, x0, x1, y0, y1, ze, zf, deb=2.0, retrait=None, rang=2.0, larg=2.2, **kw):
        """Toit à quatre pans de bardeaux (faîtage le long de X, ou pointe si retrait = moitié de la longueur)."""
        ym = (y0 + y1) / 2
        X0, X1, Y0, Y1 = x0 - deb, x1 + deb, y0 - deb, y1 + deb
        r = retrait if retrait is not None else (Y1 - Y0) / 2
        a, b = (X0 + r, ym, zf), (X1 - r, ym, zf)
        zb = ze - deb * (zf - ze) / (ym - y0)
        c = [(X0, Y0, zb), (X1, Y0, zb), (X1, Y1, zb), (X0, Y1, zb)]
        self.versant(c[0], c[1], b, a, rang, larg, **kw)
        self.versant(c[2], c[3], a, b, rang, larg, **kw)
        self.versant(c[1], c[2], b, b, rang, larg, **kw)
        self.versant(c[3], c[0], a, a, rang, larg, **kw)
        n = Vector((0, 0, .62))
        for p, q in ((c[0], a), (c[1], b), (c[2], b), (c[3], a)):
            self.poutre("RoofB", tuple(Vector(p) + n * .8), tuple(Vector(q) + n), .95, .4, n=1 if self.lod else 5, g=0 if self.lod else .07)
        if (Vector(b) - Vector(a)).length > .5:
            self.faitage((a[0] - .3, ym, zf + .7), (b[0] + .3, ym, zf + .7), pente=(zf - ze) / (ym - y0))
        return zb

    def chaume(self, lx, ly, hf, nx=38, ny=20, ep=1.7, coin=3.5, bruit=0.16, cle="Roof", meches=True, fond=3.2):
        """Toit de chaume : champ de hauteur hf(x, y) sur un rectangle aux coins ronds (demi-côtés lx, ly), bord épais et arrondi."""
        if self.lod:
            nx, ny = max(6, nx // (1 + 2 * self.lod)), max(6, ny // (1 + 2 * self.lod))
        gr = Vector((self.u(0, 50), self.u(0, 50), 0))

        def plan(u, v, k=1.0):
            x, y = u * lx * k, v * ly * k
            a, b = (abs(x) - (lx - coin)) / coin, (abs(y) - (ly - coin)) / coin
            if a > 0 and b > 0:
                a, b = min(a, 1), min(b, 1)
                x = math.copysign(lx - coin + coin * a * math.sqrt(1 - b * b / 2), x)
                y = math.copysign(ly - coin + coin * b * math.sqrt(1 - a * a / 2), y)
            return x, y

        def z(x, y):
            return hf(x, y) + noise.noise(Vector((x * .22, y * .22, 0)) + gr) * bruit * 2 + noise.noise(Vector((x * .9, y * .9, 5)) + gr) * bruit * .7
        def res(i, n):  # plus de points vers les bords
            t = 2 * i / n - 1
            return math.copysign(abs(t) ** .85, t)
        pts, idx, faces = [], {}, []
        for j in range(ny + 1):
            for i in range(nx + 1):
                x, y = plan(res(i, nx), res(j, ny))
                idx[i, j] = len(pts)
                pts.append((x, y, z(x, y)))
        for j in range(ny):
            for i in range(nx):
                faces.append((idx[i, j], idx[i + 1, j], idx[i + 1, j + 1], idx[i, j + 1]))
        tour = [(i, 0) for i in range(nx)] + [(nx, j) for j in range(ny)] + [(i, ny) for i in range(nx, 0, -1)] + [(0, j) for j in range(ny, 0, -1)]
        prev = [idx[c] for c in tour]
        N = len(tour)
        brut = [pts[k] for k in prev]
        for dn, dz in ((.28, -.42 * ep), (-.35, -ep), (-fond, None)):
            an = []
            for k in range(N):
                x, y, zz = brut[k]
                a, b = brut[k - 1], brut[(k + 1) % N]
                nx_, ny_ = b[1] - a[1], -(b[0] - a[0])
                l = math.hypot(nx_, ny_) or 1
                g = 0 if self.lod else self.u(-.12, .12)
                X, Y = x + nx_ / l * (dn + g), y + ny_ / l * (dn + g)
                an.append(len(pts))
                pts.append((X, Y, zz + dz + g if dz is not None else hf(X, Y) - ep * .95))
            for k in range(N):
                q = (k + 1) % N
                faces.append((an[k], an[q], prev[q], prev[k]))
            prev = an
        pts.append((0, 0, hf(0, 0) - ep * 1.3))          # dessous fermé, en cône sous le faîte
        faces += [(prev[(k + 1) % N], prev[k], len(pts) - 1) for k in range(N)]
        self.ajoute(cle, pts, faces)
        if meches and not self.lod:
            for _ in range(int(N * 1.3)):
                k = self.rng.randrange(N)
                x, y, zz = brut[k]
                a, b = brut[k - 1], brut[(k + 1) % N]
                d = Vector((b[0] - a[0], b[1] - a[1], 0)).normalized()
                o = Vector((d.y, -d.x, 0))
                p = Vector((x, y, zz)) + d * self.u(-.8, .8) + o * self.u(-.1, .18) + Vector((0, 0, -ep * self.u(.45, .85)))
                self.ajoute(cle, [tuple(p - d * .42), tuple(p + o * .2), tuple(p + d * .42), tuple(p + d * self.u(-.3, .3) + Vector((0, 0, -self.u(.35, .7))) + o * self.u(-.15, .15))], ((0, 3, 1), (1, 3, 2), (2, 3, 0), (0, 1, 2)))
        return z

    def crete(self, hf, x0, x1, w=2.6, cle="RoofB", ep=.42, yc=0.0):
        """Faîtage de chaume : selle épaisse à bord festonné, tenue par des baguettes croisées."""
        n = max(3, int((x1 - x0) / 1.5)) * 2
        if self.lod:
            n = 6
        k = 6
        pts, faces = [], []
        for i in range(n + 1):
            x = lerp(x0, x1, i / n)
            ww = w * (1.0 if i % 2 else .72)
            for j in range(k + 1):
                t = 2 * j / k - 1
                y = yc + ww * t
                bord = abs(t) > .99
                pts.append((x, y, hf(x, y) + (.04 if bord else ep * (1 + .5 * (1 - abs(t))))))
        for i in range(n):
            for j in range(k):
                a = i * (k + 1) + j
                faces.append((a, a + k + 1, a + k + 2, a + 1))
        faces.append(tuple(range(k + 1)))
        faces.append(tuple(n * (k + 1) + j for j in range(k + 1))[::-1])
        nb = len(pts)                                   # dessous : la selle est un volume plein
        for i in range(n + 1):
            x = lerp(x0, x1, i / n)
            pts.append((x, yc, hf(x, yc) - .35))
        for i in range(n):
            faces += [(i * (k + 1), nb + i, nb + i + 1, (i + 1) * (k + 1)), (nb + i, i * (k + 1) + k, (i + 1) * (k + 1) + k, nb + i + 1)]
        faces += [tuple(reversed((0, *range(k, k + 1), nb))), tuple((n * (k + 1), n * (k + 1) + k, nb + n))]
        self.ajoute(cle, pts, faces)
        if self.lod:
            return
        for s in (-1, 1):
            for q in (.3, .66):
                self.tube("Wood", [(lerp(x0, x1, i / 10), yc + s * w * q, hf(lerp(x0, x1, i / 10), yc + s * w * q) + ep * 1.42) for i in range(11)], .09, 4)
            m = max(2, int((x1 - x0) / 2.6))
            for i in range(m):
                a, b = lerp(x0 + .3, x1 - .3, i / m), lerp(x0 + .3, x1 - .3, (i + 1) / m)
                for p, q in ((a, b), (b, a)):
                    self.poutre("Wood", (p, yc + s * w * .3, hf(p, yc + s * w * .3) + ep * 1.5), (q, yc + s * w * .66, hf(q, yc + s * w * .66) + ep * 1.5), .12)

    def cheminee(self, x, y, z0, z1, w=3.4, d=3.0, pots=2, cle="Stone"):
        """Souche en assises irrégulières, dalle de couronnement et mitres de terre cuite."""
        z, i = z0, 0
        n = 2 if self.lod else max(3, int((z1 - z0) / 2.2))
        for i in range(n):
            h = (z1 - z0) / n
            k = 1 + .06 * math.sin(i * 2.3) - .10 * i / n
            self.bc(cle, x + self.u(-.06, .06), y + self.u(-.06, .06), z + h / 2, w * k, d * k, h + .02, g=0 if self.lod else .06)
            if not self.lod:
                for _ in range(3):
                    s = self.rng.choice((-1, 1))
                    if self.rng.random() < .5:
                        self.pierre(cle, (x + self.u(-.35, .35) * w, y + s * d * k / 2, z + h * self.u(.2, .8)), (self.u(.8, 1.4), .4, self.u(.5, .8)))
                    else:
                        self.pierre(cle, (x + s * w * k / 2, y + self.u(-.35, .35) * d, z + h * self.u(.2, .8)), (.4, self.u(.8, 1.4), self.u(.5, .8)))
            z += h
        self.biseau("StoneB", (x, y, z1 + .2), (w * 1.18, d * 1.2, .5), .12)
        for i in range(pots):
            px = x + (i - (pots - 1) / 2) * 1.35
            self.tour("Cuivre", [(.46, .4), (.42, 1.3 + .3 * i), (.52, 1.35 + .3 * i), (.5, 1.6 + .3 * i), (.36, 1.6 + .3 * i)], 8, px, y, z1)
        self.point("fumee", x, y, z1 + 2)

    # ---------------------------------------------------------------- petits objets de village
    def tonneau(self, x, y, z=0.0, r=1.05, h=2.7, couche=0.0, plein=None):
        m = Matrix.Rotation(math.radians(90), 4, "X") if couche else Matrix.Identity(4)
        with self.a(x, y, z, couche, m):
            self.tour("WoodB", [(r * .8, 0), (r * .95, h * .25), (r, h * .5), (r * .95, h * .75), (r * .8, h), (r * .72, h), (r * .72, h - .12)], 12)
            if not self.lod:
                for q in (.1, .3, .7, .9):
                    k = .8 + .2 * math.sin(math.pi * q) + .025
                    self.tour("Trim", [(r * k, h * q - .1), (r * (k + .025), h * q), (r * k, h * q + .1)], 12, bouchons=False)
            if plein:
                self.touffe(plein, (0, 0, h), r * .7, 12, .5)

    def caisse(self, x, y, z=0.0, t=(2, 1.6, 1.5), rz=0.0, plein=None):
        with self.a(x, y, z, rz):
            a, b, c = t
            if self.lod:
                return self.bc("WoodB", 0, 0, c / 2, a, b, c)
            self.bc("WoodB", 0, 0, .15, a - .1, b - .1, .2)
            for i in range(3):
                zz = c * (.18 + .32 * i)
                for s in (-1, 1):
                    self.bc("WoodB", 0, s * b / 2, zz, a, .13, c * .27, g=.015)
                    self.bc("WoodB", s * a / 2, 0, zz, .13, b, c * .27, g=.015)
            for sx in (-1, 1):
                for sy in (-1, 1):
                    self.bc("Wood", sx * (a / 2 - .12), sy * (b / 2 - .12), c / 2, .2, .2, c)
            if plein:
                self.tas(plein, a - .3, b - .3, c * .8)

    def tas(self, cle, a, b, z, r=.27):
        """Petit tas de fruits ou de légumes ronds."""
        nx, ny = max(1, int(a / (r * 1.8))), max(1, int(b / (r * 1.8)))
        for k in range(2):
            for i in range(nx - k):
                for j in range(ny - k):
                    p = ((i + .5 * k + .5) / nx - .5) * a, ((j + .5 * k + .5) / ny - .5) * b
                    q = r * self.u(.8, 1.1)
                    self.tour(cle, [(.02, -q), (q * .8, -q * .55), (q, 0), (q * .75, q * .6), (.03, q * .85)], 6, p[0] + self.u(-.04, .04), p[1], z + k * r * 1.1, bouchons=False)

    def sac(self, x, y, z=0.0, e=1.0, ouvert=None):
        with self.a(x, y, z, self.u(0, 360), e=e):
            j = [self.u(.9, 1.1) for _ in range(9)]
            self.tour("Cloth", [(.55, 0), (.85, .3), (.92, .9), (.72, 1.5), (.42 if not ouvert else .62, 1.8), (.52 if not ouvert else .7, 2.05)], 9,
                      module=lambda a, t, h: j[int(a / TAU * 9 + .5) % 9], bouchons=not ouvert)
            if ouvert:
                self.tour(ouvert, [(.66, 1.62), (.4, 1.85), (.02, 1.95)], 8, bouchons=False)
            else:
                self.anneau("Paille", (0, 0, 1.78), .43, .06, 8, 4)

    def seau(self, x, y, z=0.0, e=1.0):
        with self.a(x, y, z, e=e):
            self.tour("WoodB", [(.5, 0), (.66, 1.05), (.58, 1.05), (.5, .3)], 10)
            for q in (.2, .8):
                self.tour("Trim", [(.52 + .15 * q, q - .07), (.55 + .15 * q, q), (.52 + .15 * q, q + .07)], 10, bouchons=False)
            self.anneau("Trim", (0, 0, 1.0), .62, .04, 8, 3, "Y", 0, math.pi)

    def panier(self, x, y, z=0.0, plein="Fleur", e=1.0):
        with self.a(x, y, z, self.u(0, 180), e=e):
            for i in range(1 if self.lod else 4):
                self.anneau("Paille", (0, 0, .12 + .2 * i), .55 + .07 * i, .13, 10, 4)
            self.tour("Paille", [(.5, .02), (.55, .1)], 8)
            self.anneau("Paille", (0, 0, .7), .72, .07, 8, 4, "Y", 0, math.pi)
            if plein:
                self.tas(plein, 1.05, 1.05, .62, .22)

    def buches(self, x, y, w, h, prof=2.2, rz=0.0):
        """Bûcher : rangées de rondins, bouts clairs vers -Y."""
        with self.a(x, y, 0, rz):
            if self.lod:
                return self.bx("Wood", 0, 0, 0, w, prof, h)
            r, z, k = .42, .42, 0
            while z < h:
                q = r + (k % 2) * r
                while q < w - r * .5:
                    rr = r * self.u(.78, 1.08)
                    s = self.u(-.15, .15)
                    self.cyl("Wood", (q, s, z), (q + self.u(-.05, .05), prof + s, z), rr, n=6)
                    d = self.u(0, 1)
                    self.ajoute("WoodB", [(q + rr * .98 * math.cos(TAU * i / 6 + d), s - .03, z + rr * .98 * math.sin(TAU * i / 6 + d)) for i in range(6)], (tuple(range(6)),))
                    q += r * 2.02
                z, k = z + r * 1.72, k + 1
            for q in (-.15, w + .15):
                self.poutre("Wood", (q, prof / 2, 0), (q, prof / 2, h + .5), .3)

    def echelle(self, a, b, larg=1.6, n=8):
        a, b = Vector(a), Vector(b)
        d = (b - a).normalized()
        s = Vector((0, 0, 1)).cross(d).normalized() * larg / 2 if abs(d.z) < .99 else Vector((larg / 2, 0, 0))
        for k in (-1, 1):
            self.poutre("WoodB", tuple(a + s * k), tuple(b + s * k * .85), .2, .3)
        for i in range(1, n + 1):
            p = a.lerp(b, i / (n + 1))
            self.poutre("WoodB", tuple(p - s), tuple(p + s), .15)

    def clayonnage(self, pts, h=3.0, pas=1.5):
        """Clôture d'osier tressé le long d'une ligne brisée (chaque segment)."""
        for a, b in zip(pts, pts[1:]):
            a, b = Vector((*a, 0)), Vector((*b, 0))
            L = (b - a).length
            n = max(1, round(L / pas))
            d = (b - a).normalized()
            o = Vector((-d.y, d.x, 0))
            if self.lod:
                self.poutre("Paille", tuple(a + Vector((0, 0, h * .45))), tuple(b + Vector((0, 0, h * .45))), .2, h * .75)
                continue
            for i in range(n + 1):
                p = a.lerp(b, i / n)
                self.poutre("Wood", tuple(p), tuple(p + Vector((self.u(-.12, .12), self.u(-.12, .12), h * self.u(1.0, 1.18)))), .22)
            k = 4
            for j in range(k):
                z = h * (.2 + .7 * j / (k - 1))
                P = [tuple(a.lerp(b, i / n) + o * (.17 if (i + j) % 2 else -.17) + Vector((0, 0, z + self.u(-.07, .07)))) for i in range(n + 1)]
                if len(P) > 1:
                    D.tube(self, "Paille", P, .15, 4, self.T)

    def palissade(self, pts, h=3.0, cle="WoodB"):
        """Barrière rustique : pieux et deux lisses."""
        for a, b in zip(pts, pts[1:]):
            L = math.dist(a, b)
            n = max(1, round(L / 4))
            for i in range(n + 1):
                x, y = lerp(a[0], b[0], i / n), lerp(a[1], b[1], i / n)
                self.poutre("Wood", (x, y, 0), (x + self.u(-.1, .1), y, h * self.u(.95, 1.1)), .42, g=.04)
            for z in (h * .42, h * .82):
                self.poutre(cle, (*a, z), (*b, z + self.u(-.15, .15)), .22, .42, g=.05)

    def potager(self, x, y, w, d, cloture=True):
        """Carrés de légumes : choux, poireaux, haricots sur perches."""
        with self.a(x, y):
            n = max(2, int(d / 2.6))
            for i in range(n):
                yy = lerp(-d / 2 + 1.3, d / 2 - 1.3, i / max(1, n - 1))
                P = []
                self.hexa("Terre", [(-w / 2 + .6, yy - 1.0, 0), (w / 2 - .6, yy - 1.0, 0), (w / 2 - .6, yy + 1.0, 0), (-w / 2 + .6, yy + 1.0, 0)],
                          [(-w / 2 + .8, yy - .55, .42), (w / 2 - .8, yy - .55, .5), (w / 2 - .8, yy + .55, .42), (-w / 2 + .8, yy + .55, .48)])
                m = int((w - 2) / 1.7)
                genre = i % 3
                if genre == 2 and self.lod:
                    continue
                for k in range(m + 1):
                    xx = lerp(-w / 2 + 1.4, w / 2 - 1.4, k / max(1, m))
                    if genre == 0:
                        self.chou(xx, yy + self.u(-.12, .12), .42, self.u(.62, .85))
                    elif genre == 1:
                        for _ in range(2 if self.lod else 5):
                            self.feuille("Foliage", (xx, yy, .4), (self.u(-.5, .5), self.u(-.4, .4), 1), (1, .3, 0), self.u(1.0, 1.7), .26)
                    elif k % 2 == 0:
                        s = (xx, yy, 4.6)
                        for q in (-1, 1):
                            self.poutre("WoodB", (xx + q * .5, yy + q * .3, .3), s, .11)
                        for _ in range(9):
                            t = self.u(.15, .95)
                            self.feuille("Foliage", (xx + self.u(-.45, .45) * (1 - t), yy + self.u(-.3, .3), .4 + 4.2 * t), (self.u(-1, 1), self.u(-1, 1), -.3), (0, 0, 1), .75, .55)
            if cloture:
                a, b = w / 2 + .4, d / 2 + .6
                self.clayonnage([(-a, b), (-a, -b), (-a * .1 - 1.4, -b)], 2.6, 1.9)
                self.clayonnage([(a * .1 + 1.4, -b), (a, -b), (a, b)], 2.6, 1.9)

    def banc(self, x, y, lg=6, rz=0.0, dossier=False, z=0.0):
        with self.a(x, y, z, rz):
            for k in ((-.28, .3) if not self.lod else (0,)):
                self.bc("WoodB", 0, k, 2.0, lg, .52 if not self.lod else 1.1, .26, g=.025)
            for s in (-1, 1):
                self.poutre("Wood", (s * lg * .38, -.35, 0), (s * lg * .36, -.2, 1.9), .3, .45)
                self.poutre("Wood", (s * lg * .38, .4, 0), (s * lg * .36, .25, 1.9), .3, .45)
            if not self.lod:
                self.poutre("Wood", (-lg * .37, 0, .9), (lg * .37, 0, .9), .2, .3)
            if dossier:
                for s in (-1, 1):
                    self.poutre("Wood", (s * lg * .42, .55, 1.8), (s * lg * .44, .95, 4.1), .28)
                self.poutre("WoodB", (-lg * .46, .85, 3.6), (lg * .46, .85, 3.6), .2, .7, g=.03)

    def table(self, x, y, lg=6, la=2.6, rz=0.0, h=3.2, z=0.0, treteau=True, col=True):
        with self.a(x, y, z, rz):
            n = 1 if self.lod else 4
            for i in range(n):
                self.bc("WoodB", self.u(-.08, .08), (i + .5) / n * la - la / 2, h - .15, lg, la / n - .04, .3, g=.02)
            for s in (-1, 1):
                X = s * (lg / 2 - .9)
                if treteau:
                    for q in (-1, 1):
                        self.poutre("Wood", (X, q * la * .42, 0), (X, -q * la * .12, h - .3), .3, .42)
                    self.poutre("Wood", (X, -la * .42, h - .45), (X, la * .42, h - .45), .34, .34)
                else:
                    for q in (-1, 1):
                        self.poutre("Wood", (X, q * (la / 2 - .35), 0), (X, q * (la / 2 - .35), h - .3), .42, g=.02)
            if not self.lod:
                self.poutre("Wood", (-lg / 2 + .9, 0, .95), (lg / 2 - .9, 0, .95), .28, .36)
            if col:
                self.col((0, 0, h / 2), (lg, la, h))

    def tabouret(self, x, y, z=0.0, h=1.9, r=.72):
        with self.a(x, y, z, self.u(0, 120)):
            self.tour("WoodB", [(r * .92, h - .26), (r, h - .16), (r, h - .04), (r * .9, h)], 10)
            for i in range(3):
                a = TAU * i / 3
                self.poutre("Wood", (r * 1.05 * math.cos(a), r * 1.05 * math.sin(a), 0), (r * .5 * math.cos(a), r * .5 * math.sin(a), h - .2), .2)

    def chaise(self, x, y, rz=0.0, z=0.0, cle="Paille"):
        with self.a(x, y, z, rz):
            for sx in (-1, 1):
                self.poutre("Wood", (sx * .7, -.7, 0), (sx * .7, -.7, 1.9), .22)
                self.poutre("Wood", (sx * .7, .7, 0), (sx * .72, .92, 4.3), .22)
                self.poutre("Wood", (sx * .7, -.7, .9), (sx * .7, .72, .9), .14)
            self.bc(cle, 0, 0, 1.98, 1.6, 1.6, .24, g=.03)
            for q in (2.8, 3.7):
                self.poutre("WoodB", (-.7, .82, q), (.7, .82, q), .13, .42, arc=.12)

    def marmite(self, x, y, z, r=.8, cle="Trim", soupe=True):
        self.tour(cle, [(r * .3, 0), (r * .85, r * .35), (r, r * .8), (r * .82, r * 1.3), (r * .95, r * 1.42), (r * .86, r * 1.42), (r * .8, r * 1.15)], 12, x, y, z)
        if soupe:
            self.tour("Cuivre", [(r * .8, r * 1.18), (.02, r * 1.2)], 10, x, y, z, bouchons=False)
        self.anneau("Trim", (x, y, z + r * 1.3), r * .9, .05, 10, 4, "Y", 0, math.pi)

    def bougie(self, x, y, z, h=.7, cle="Cloth", allume=True):
        self.tour("Trim", [(.38, 0), (.4, .08), (.14, .12), (.14, .3)], 8, x, y, z)
        self.tour(cle, [(.13, .1), (.13, .1 + h), (.05, .14 + h)], 7, x, y, z)
        if allume:
            self.flamme(x, y, z + h + .12, .3)
            self.lumiere(x, y, z + h + .5, 12, .7)

    def flamme(self, x, y, z, h=.4, r=None):
        r = r or h * .3
        self.tour("Glow", [(.01, 0), (r, h * .3), (r * .6, h * .65), (.01, h)], 6, x, y, z, bouchons=False)

    def feu(self, x, y, z, e=1.0):
        """Foyer ouvert : bûches en croix, braises, langues de flamme."""
        with self.a(x, y, z, e=e):
            for i in range(5):
                a = TAU * i / 5 + .2
                self.cyl("Wood", (1.15 * math.cos(a), 1.15 * math.sin(a), .2), (-.2 * math.cos(a), -.2 * math.sin(a), .75), .22, .17, 6)
            for i in range(9):
                a, q = self.u(0, TAU), self.u(.1, .9)
                self.pierre("Glow" if i % 2 else "Charbon", (q * math.cos(a), q * math.sin(a), .18), (.5, .45, .35), self.u(0, 90))
            for i in range(5):
                a = TAU * i / 5
                q = .35 if i else 0
                self.flamme(q * math.cos(a), q * math.sin(a), .45, self.u(1.1, 1.7) if i else 2.1, .28 if i else .4)
        self.lumiere(x, y, z + 1.6 * e, 30, 2.2, (255, 160, 80))

    def bol(self, x, y, z, r=.34, cle="Cuivre"):
        self.tour(cle, [(r * .4, 0), (r * .9, r * .5), (r, r * .75), (r * .88, r * .75), (r * .4, r * .3)], 8, x, y, z)

    def chope(self, x, y, z, e=1.0):
        self.tour("WoodB", [(.24 * e, 0), (.27 * e, .6 * e), (.2 * e, .6 * e), (.2 * e, .45 * e)], 8, x, y, z)
        self.anneau("Trim", (x + .3 * e, y, z + .32 * e), .16 * e, .04 * e, 6, 4, "Y")

    def miche(self, x, y, z, r=.5):
        self.tour("Pain", [(r * .9, 0), (r, r * .28), (r * .7, r * .62), (.02, r * .72)], 9, x, y, z)

    def cruche(self, x, y, z, e=1.0, cle="Cuivre"):
        self.tour(cle, [(.3 * e, 0), (.52 * e, .4 * e), (.5 * e, .8 * e), (.24 * e, 1.15 * e), (.3 * e, 1.4 * e), (.22 * e, 1.4 * e)], 10, x, y, z)
        self.anneau(cle, (x + .42 * e, y, z + .95 * e), .26 * e, .05 * e, 7, 4, "Y")

    def etagere(self, x, y, z, lg, n=1, pas=1.8, prof=1.1, garnir=True):
        """Tablettes murales garnies (repère : mur derrière, en +Y)."""
        with self.a(x, y, z):
            for i in range(n):
                zz = i * pas
                self.bc("WoodB", 0, -prof / 2, zz, lg, prof, .2, g=.02)
                for s in (-1, 1):
                    self.poutre("Wood", (s * lg * .38, 0, zz - .85), (s * lg * .38, -prof * .8, zz - .1), .18)
                if garnir:
                    q = -lg / 2 + .5
                    while q < lg / 2 - .4:
                        g = self.rng.randrange(5)
                        p = (q, -prof * .5, zz + .1)
                        if g == 0:
                            self.cruche(*p, self.u(.55, .8), self.rng.choice(("Cuivre", "Cloth", "StoneB")))
                        elif g == 1:
                            self.bol(*p, .36)
                            self.bol(p[0], p[1], p[2] + .16, .33, "WoodB")
                        elif g == 2:
                            self.tour("StoneB", [(.3, 0), (.36, .5), (.26, .8), (.3, .92)], 8, *p)
                            self.tour("Cloth", [(.34, .86), (.3, 1.02), (.02, 1.06)], 8, *p)
                        elif g == 3:
                            self.chope(*p, 1.0)
                        else:
                            self.miche(*p, .42)
                        q += self.u(.95, 1.35)

    def lit(self, x, y, z=0.0, rz=0.0, lg=7.6, la=4.4, couleur="AccentB"):
        """Lit de bois, tête en +Y."""
        with self.a(x, y, z, rz):
            for sx in (-1, 1):
                self.poutre("Wood", (sx * la / 2, lg / 2, 0), (sx * la / 2, lg / 2, 4.6), .45, g=.02)
                self.poutre("Wood", (sx * la / 2, -lg / 2, 0), (sx * la / 2, -lg / 2, 2.8), .45, g=.02)
                self.poutre("WoodB", (sx * la / 2, -lg / 2, 1.3), (sx * la / 2, lg / 2, 1.3), .25, .6)
            for i in range(3):
                self.bc("WoodB", 0, lg / 2, 1.7 + i * .95, la - .3, .22, .88, g=.02)
            self.bc("WoodB", 0, -lg / 2, 1.7, la - .3, .2, 1.1, g=.02)
            self.biseau("Cloth", (0, .1, 1.75), (la - .4, lg - .5, .8), .25)
            self.biseau(couleur, (0, -.9, 2.02), (la - .15, lg - 2.6, .7), .28)
            self.biseau("Cloth", (0, lg / 2 - 1.05, 2.4), (la - 1.1, 1.4, .6), .28)
            self.col((0, 0, 1.2), (la, lg, 2.4))

    def coffre(self, x, y, z=0.0, rz=0.0, t=(3.2, 1.8, 1.8)):
        with self.a(x, y, z, rz):
            a, b, c = t
            self.biseau("WoodB", (0, 0, c * .36), (a, b, c * .7), .08)
            n = 5
            pts = [(s * a / 2, b / 2 * math.cos(math.pi * i / n), c * .73 + b * .34 * math.sin(math.pi * i / n)) for s in (-1, 1) for i in range(n + 1)]
            self.ajoute("WoodB", pts, [(i + 1, i, n + 1 + i, n + 2 + i) for i in range(n)] + [tuple(range(n + 1)), tuple(range(n + 1, 2 * n + 2))[::-1], (0, n, 2 * n + 1, n + 1)])
            for sx in (-.36, .36):
                self.bc("Trim", sx * a, -b / 2 - .02, c * .4, .24, .08, c * .78)
                self.tube("Trim", [(sx * a, b / 2 * 1.03 * math.cos(math.pi * i / n), c * .73 + b * .37 * math.sin(math.pi * i / n)) for i in range(n + 1)], .07, 4)
            self.bc("Trim", 0, -b / 2 - .08, c * .68, .42, .14, .5)
            self.col((0, 0, c / 2), (a, b, c))

    def armoire(self, x, y, z=0.0, rz=0.0, w=4.6, h=7.4, d=1.9, cle="WoodB"):
        """Armoire à deux portes panneautées, corniche (dos en +Y)."""
        with self.a(x, y, z, rz):
            self.bc(cle, 0, 0, h / 2 + .2, w, d, h - .4)
            for s in (-1, 1):
                self.bc("Wood", s * (w / 2 - .12), -d / 2, h / 2, .34, .3, h, g=.01)
                for q, hh in ((h * .3, h * .38), (h * .72, h * .38)):
                    self.biseau("Wood", (s * w * .235, -d / 2 - .06, q), (w * .4, .16, hh), .07)
                    self.biseau(cle, (s * w * .235, -d / 2 - .13, q), (w * .28, .14, hh * .72), .06)
                self.bc("Trim", s * .28, -d / 2 - .2, h * .5, .14, .14, .5)
            D.moulure(self, "Wood", D.corniche(.7, .5, 3), D.cadre_rect(0, 0, w, d, h - .1), True, self.T)
            self.bc("Wood", 0, 0, .2, w + .15, d + .15, .4)
            self.col((0, 0, h / 2), (w, d, h))

    def pendus(self, x, y, z, lg, genre="oignons", n=None):
        """Aulx, herbes ou jambons pendus à une poutre."""
        n = n or max(2, int(lg / 1.1))
        for i in range(n):
            px = x - lg / 2 + lg * (i + .5) / n
            L = self.u(.3, .6)
            self.poutre("Paille", (px, y, z), (px, y, z - L), .06)
            if genre == "herbes":
                for _ in range(7):
                    self.feuille("Foliage", (px, y, z - L), (self.u(-.35, .35), self.u(-.35, .35), -1), (1, 0, 0), self.u(.8, 1.2), .24)
            elif genre == "jambon":
                self.tour("Cuir", [(.05, 0), (.14, -.3), (.42, -.95), (.4, -1.3), (.02, -1.5)][::-1], 9, px, y, z - L, bouchons=False)
            else:
                for k in range(4):
                    a = k * 2.4
                    self.tour("Pain" if genre == "oignons" else "Fleur", [(.02, -.2), (.2, -.06), (.17, .12), (.03, .26)], 6, px + .13 * math.cos(a), y + .13 * math.sin(a), z - L - .25 - k * .27, bouchons=False)

    def escalier(self, a, b, larg=4.0, n=None, rampe=(-1,), cle="WoodB", col=True, plein=False):
        """Escalier droit de a (bas, milieu) vers b (haut, milieu), limons et garde-corps ; collision en rampe."""
        a, b = Vector(a), Vector(b)
        d = b - a
        H = Vector((d.x, d.y, 0))
        run = H.length
        rz = math.degrees(math.atan2(-H.x, H.y))
        n = n or round(d.z / 1.0)
        with self.a(*a, rz):
            for i in range(n):
                y, z = run * i / n, d.z * (i + 1) / n
                self.bx(cle, -larg / 2 + .2, y - .15, z - .24, larg - .4, run / n + .3, .24, .015)
                if plein:
                    self.bx("StoneB", -larg / 2 + .2, y, 0, larg - .4, run / n, z - .24)
            for s in (-1, 1):
                self.poutre("Wood", (s * (larg / 2 - .1), -.3, .15), (s * (larg / 2 - .1), run + .1, d.z - .25), .3, 1.1)
            for s in rampe:
                X = s * (larg / 2 - .12)
                self.poutre("Wood", (X, 0, 0), (X, 0, 4.0), .42)
                self.poutre("Wood", (X, 0, 3.7), (X, run, d.z + 3.5), .28, .4)
                m = max(2, n // 2)
                for i in range(1, m):
                    self.poutre("WoodB", (X, run * i / m, d.z * i / m), (X, run * i / m, d.z * i / m + 3.6), .16)
            if col:
                self.col_rampe((0, -.6, 0), (0, run, d.z), larg)

    def garde_corps(self, a, b, h=3.6, z=0.0, col=True, croix=False):
        (x0, y0), (x1, y1) = a, b
        L = math.dist(a, b)
        n = max(1, round(L / 5))
        for i in range(n + 1):
            x, y = lerp(x0, x1, i / n), lerp(y0, y1, i / n)
            self.poutre("Wood", (x, y, z), (x, y, z + h + .2), .42)
        self.poutre("Wood", (x0, y0, z + h), (x1, y1, z + h), .36, .36)
        self.poutre("Wood", (x0, y0, z + .5), (x1, y1, z + .5), .24, .28)
        m = 0 if self.lod else round(L / (2.2 if croix else 1.05))
        for i in range(m):
            t, t2 = (i + .5) / m, (i + 1) / m
            if croix:
                p, q = (lerp(x0, x1, i / m), lerp(y0, y1, i / m)), (lerp(x0, x1, t2), lerp(y0, y1, t2))
                self.poutre("WoodB", (*p, z + .6), (*q, z + h - .2), .18)
                self.poutre("WoodB", (*q, z + .6), (*p, z + h - .2), .16)
            else:
                self.poutre("WoodB", (lerp(x0, x1, t), lerp(y0, y1, t), z + .5), (lerp(x0, x1, t), lerp(y0, y1, t), z + h - .1), .2)
        if col:
            self.col(((x0 + x1) / 2, (y0 + y1) / 2, z + 2), (max(.6, abs(x1 - x0)), max(.6, abs(y1 - y0)), 4))

    def plafond(self, x0, x1, y0, y1, z, pas=4.0, ep=.8, axe="Y", cle="Sol", trou=None, col=True):
        """Plancher haut : dalle de planches et solives visibles dessous. z = dessus. trou = (x0, x1, y0, y1)."""
        z0 = z - .35
        if trou:
            a, b, c, d = trou
            Q = [(x0, a, y0, y1), (b, x1, y0, y1), (a, b, y0, c), (a, b, d, y1)]
        else:
            Q = [(x0, x1, y0, y1)]
        for a, b, c, d in Q:
            if b - a > .05 and d - c > .05:
                self.bx(cle, a, c, z0, b - a, d - c, .35)
                if col:
                    self.col(((a + b) / 2, (c + d) / 2, z - .5), (b - a, d - c, 1))
        if axe == "Y":
            n = round((x1 - x0) / pas)
            for i in range(1, n):
                x = lerp(x0, x1, i / n)
                if trou and trou[0] - .2 < x < trou[1] + .2:
                    for c, d in ((y0, trou[2]), (trou[3], y1)):
                        if d - c > .3:
                            self.poutre("Wood", (x, c, z0 - ep / 2), (x, d, z0 - ep / 2), .6, ep, g=.03)
                else:
                    self.poutre("Wood", (x, y0, z0 - ep / 2), (x, y1, z0 - ep / 2), .6, ep, g=.03)

    # ---------------------------------------------------------------- finition
    def finir(self, plafond=None, couleurs=None):
        """Déforme, ferme, retourne, élague (LOD), peint et fond les teintes en pièces. Rend {pièce: triangles}."""
        ilots, fermes = [], []                              # (clé, sommets, triangles, aire)
        for cle, bm in list(self.groupes.items()):
            if self.deforme:
                for v in bm.verts:
                    v.co = self.deforme(v.co)
            for v in bm.verts:
                v.co.z = max(-self.prof, v.co.z)
            bmesh.ops.triangulate(bm, faces=bm.faces[:])
            mort = [f for f in bm.faces if f.calc_area() < 1e-7]
            if mort:
                bmesh.ops.delete(bm, geom=mort, context="FACES_ONLY")
            bm.verts.index_update()
            pere = list(range(len(bm.verts)))

            def tete(i):
                while pere[i] != i:
                    pere[i] = pere[pere[i]]
                    i = pere[i]
                return i
            for f in bm.faces:
                a = tete(f.verts[0].index)
                for v in f.verts[1:]:
                    pere[tete(v.index)] = a
            par = {}
            for f in bm.faces:
                par.setdefault(tete(f.verts[0].index), []).append(f)
            for fs in par.values():
                num, V, T = {}, [], []
                for f in fs:
                    t = []
                    for v in f.verts:
                        if v.index not in num:
                            num[v.index] = len(V)
                            V.append(v.co.copy())
                        t.append(num[v.index])
                    T.append(t)
                ar = {}
                for t in T:
                    for q in range(3):
                        ar[t[q], t[(q + 1) % 3]] = ar.get((t[q], t[(q + 1) % 3]), 0) + 1
                if any(n > 1 for n in ar.values()):         # faces désaccordées : on les accorde
                    b2 = bmesh.new()
                    vv = [b2.verts.new(q) for q in V]
                    for t in T:
                        try:
                            b2.faces.new([vv[q] for q in t])
                        except ValueError:
                            pass
                    bmesh.ops.recalc_face_normals(b2, faces=b2.faces[:])
                    b2.verts.index_update()
                    T = [[q.index for q in f.verts] for f in b2.faces]
                    b2.free()
                    ar = {}
                    for t in T:
                        for q in range(3):
                            ar[t[q], t[(q + 1) % 3]] = ar.get((t[q], t[(q + 1) % 3]), 0) + 1
                ouvert = sum(1 for (a, b), n in ar.items() if ar.get((b, a), 0) != n)
                c = sum(V, Vector()) / len(V)
                vol = sum((V[a] - c).dot((V[b] - c).cross(V[d] - c)) for a, b, d in T) / 6
                if not ouvert and vol < -1e-6:
                    T = [t[::-1] for t in T]
                aire = sum((V[b] - V[a]).cross(V[d] - V[a]).length for a, b, d in T) / 2
                if ouvert:
                    self.ouverts[cle] = self.ouverts.get(cle, 0) + 1
                ilots.append((cle, V, T, aire))
                fermes.append(not ouvert)
            bm.free()
        self.groupes = {}
        ilots = self._enfouis(ilots, fermes)
        if plafond:
            poids = dict(Glass=5, Wall=30, Accent=1.5, Trim=.2)
            ilots.sort(key=lambda i: -i[3] * poids.get(i[0], 1) / len(i[2]) ** .35)
            garde, tot = [], 0
            for i in ilots:
                if tot + len(i[2]) <= plafond:
                    garde.append(i)
                    tot += len(i[2])
            ilots = garde
        return self._peindre(ilots, couleurs or {})

    def _enfouis(self, ilots, fermes):
        """Retire les triangles noyés dans un autre volume plein (dos des pierres, abouts dans les murs) : invisibles, donc sans effet à l'image."""
        V, T = [], []
        for (cle, v, t, _), f in zip(ilots, fermes):
            if f and self.piece(cle) not in ("Glass", "Glow"):
                b = len(V)
                V += v
                T += [(x + b, y + b, z + b) for x, y, z in t]
        if not T:
            return ilots
        arbre = BVHTree.FromPolygons(V, T, epsilon=0.0)
        D_ = [Vector(d).normalized() for d in ((.31, .17, .93), (-.62, .71, .33))]

        def dedans(p):                                     # nombre de volumes qui contiennent p : sorties moins entrées
            for d in D_:
                o, n = p, 0
                for _ in range(60):
                    q, nor, i, _d = arbre.ray_cast(o, d)
                    if q is None:
                        break
                    n += 1 if nor.dot(d) > 0 else -1
                    o = q + d * 1e-4
                if n < 1:
                    return False
            return True
        r, self.retires = [], 0
        for cle, v, t, aire in ilots:
            garde = []
            for a, b, c in t:
                A, B_, C = v[a], v[b], v[c]
                n = (B_ - A).cross(C - A)
                if n.length < 1e-9:
                    continue
                n = n.normalized() * .015
                k = max(3, min(14, int(max((B_ - A).length, (C - A).length, (C - B_).length) / 1.2) + 2))
                G = (A + B_ + C) / 3
                cache = dedans(G + n)
                if cache:
                    pts = [(i / k, j / k) for i in range(k + 1) for j in range(k + 1 - i)]
                    cache = all(dedans((A * (1 - x - y) + B_ * x + C * y).lerp(G, .02) + n) for x, y in pts)
                if not cache:
                    garde.append((a, b, c))
            self.retires += len(t) - len(garde)
            if garde:
                util = sorted({i for q in garde for i in q})
                num = {i: k for k, i in enumerate(util)}
                r.append((cle, [v[i] for i in util], [tuple(num[i] for i in q) for q in garde], aire))
        return r

    def _peindre(self, ilots, couleurs):
        V, T = [], []
        for _, v, t, _ in ilots:
            b = len(V)
            V += v
            T += [(x + b, y + b, z + b) for x, y, z in t]
        ombre = self._ombre(V, T, ilots)
        brut, r, base = {}, random.Random(self.nom + "-teinte"), 0
        for cle, v, t, aire in ilots:
            p = self.piece(cle)
            P, F, C = brut.setdefault(p, ([], [], []))
            rgb = self.mat[cle]
            u = self.usure if p != "Glass" else 0
            ton, chaud = 1 + r.uniform(-.13, .09) * u, r.uniform(-.03, .03) * u
            if p == "Glass":
                ton = r.uniform(.86, 1.0)
            b = len(P)
            for i, q in enumerate(v):
                n = noise.noise(q * .16 + Vector((3, 7, 1))) + .5 * noise.noise(q * .45)
                k = ton * (1 + .07 * n * u) * ombre[base + i]
                c = [rgb[0] * k * (1 + chaud), rgb[1] * k, rgb[2] * k * (1 - chaud)]
                if p == "Roof" and self.mousse:              # mousse par plaques, surtout au nord et en bas
                    m = noise.noise(q * .13 + Vector((11, 2, 5))) + .45 * noise.noise(q * .6) + .12 * (q.y > 0) + self.mousse - .42
                    m = max(0, min(.75, m * 2.2))
                    c = [lerp(a, d * k, m) for a, d in zip(c, MOUSSE)]
                elif p in ("Wall", "Stone", "StoneB") and u and self.sol_humide:           # pied de mur humide
                    m = max(0, min(.45, .45 - max(0, q.z) * .05 + .3 * n))
                    c = [lerp(a, d * k * (.95 if p == "Wall" else .8), m) for a, d in zip(c, HUMIDE)]
                elif p == "Wood" and u and q.z < 2.5:
                    c = [x * lerp(.82, 1, max(0, q.z) / 2.5) for x in c]
                C.append([max(4, min(255, x)) for x in c])
                P.append(tuple(q))
            F += [(x + b, y + b, z + b) for x, y, z in t]
            base += len(v)
        self.mailles = {}
        for p, (P, F, C) in brut.items():
            C = np.array(C)
            coul = np.percentile(C, 99.5, axis=0) if p != "Glass" else C.max(0)
            coul = np.array(couleurs.get(p, np.maximum(coul, C.mean(0)).round()), float)
            self.mailles[p] = (P, F, np.clip(C / coul, 0, 1), tuple(int(x) for x in coul), tuple(int(x) for x in C.mean(0)))
        return {p: len(m[1]) for p, m in self.mailles.items()}

    def _ombre(self, V, T, ilots):
        """Ombre de contact cuite aux sommets (rayons courts). Un rayon qui part d'un sommet enfoui dans une autre pièce ne compte pas."""
        if not self.ao or not T:
            return [1.0] * len(V)
        arbre = BVHTree.FromPolygons(V, T, epsilon=0.0)
        nor = [Vector() for _ in V]
        for a, b, c in T:
            n = (V[b] - V[a]).cross(V[c] - V[a])
            if n.length > 1e-9:
                n.normalize()
                for q in (a, b, c):
                    nor[q] += n
        nb = 14 if not self.lod else 8
        D_ = []
        for i in range(nb):
            z = 1 - (i + .5) / nb * .92
            a = i * 2.39996
            D_.append(Vector((math.cos(a) * math.sqrt(1 - z * z), math.sin(a) * math.sqrt(1 - z * z), z)))
        r = []
        porte = self.porte_ombre
        for p, n in zip(V, nor):
            if n.length < 1e-6:
                r.append(1.0)
                continue
            n = n.normalized()
            q = n.to_track_quat("Z", "Y")
            o = p + n * .12
            s = k = 0
            for d in D_:
                e = q @ d
                if o.z + e.z * porte < 0 and e.z < 0:
                    k += 1
                    s += .5 * (1 - min(1, (max(0.0, o.z) / -e.z) / porte))      # le sol
                    continue
                h = arbre.ray_cast(o, e, porte)
                if h[0] is None:
                    k += 1
                elif h[1].dot(e) < 0:
                    k += 1
                    s += 1 - (h[3] / porte) ** .7
            r.append(1 - self.ao * (s / k) ** .8 if k > nb * .3 else 1 - self.ao * .3)
        return r


def penche(h0, creux=0.5, lx=20.0, dev=0.25, graine=0.0):
    """Déformation douce : faîte qui creuse, murs qui ondulent. h0 = hauteur où le creux commence."""
    def f(p):
        k = max(0.0, min(1.0, (p.z - h0 * .5) / h0))
        s = max(0.0, 1 - (p.x / lx) ** 2)
        n = noise.noise(Vector((p.x * .05 + graine, p.y * .05, p.z * .07)))
        n2 = noise.noise(Vector((p.x * .05, p.y * .05 + 9 + graine, p.z * .07)))
        b = min(1.0, p.z / 6)
        return Vector((p.x + dev * n * b * 2, p.y + dev * n2 * b * 2, p.z - creux * k * s))
    return f


# ------------------------------------------------------------------------------------------ Blender : objets et matières
def _lin(c):
    c /= 255
    return c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4


def _couleur_sommet(mat, coul):
    """Couleur de pièce x couleur de sommet, les deux en sRGB comme dans Roblox, rendue en linéaire pour Blender."""
    n, li = mat.node_tree.nodes, mat.node_tree.links
    at, mu, ga = n.new("ShaderNodeVertexColor"), n.new("ShaderNodeMix"), n.new("ShaderNodeGamma")
    at.layer_name = "Color"
    mu.data_type, mu.blend_type = "RGBA", "MULTIPLY"
    mu.inputs["Factor"].default_value = 1
    e = [s for s in mu.inputs if s.type == "RGBA"]
    e[0].default_value = coul
    ga.inputs["Gamma"].default_value = 2.2
    li.new(at.outputs["Color"], ga.inputs["Color"])
    li.new(ga.outputs["Color"], e[1])
    return [s for s in mu.outputs if s.type == "RGBA"][0]


def matiere_blender(cle, d, soir, sommets=False):
    rgb, rob, tex = d
    nom = f"{cle}_{rob}_{tex}_{rgb}_{int(soir)}_{int(sommets)}"
    if nom in bpy.data.materials:
        return bpy.data.materials[nom]
    mat = bpy.data.materials.new(nom)
    mat.use_nodes = True
    b = mat.node_tree.nodes["Principled BSDF"]
    coul = (*[_lin(v) for v in rgb], 1)
    b.inputs["Base Color"].default_value = coul
    b.inputs["Roughness"].default_value = .8
    if rob == "Metal":
        b.inputs["Metallic"].default_value, b.inputs["Roughness"].default_value = .7, .42
    if cle in ("Glass", "Glow"):
        b.inputs["Emission Color"].default_value = coul
        b.inputs["Emission Strength"].default_value = {"Glass": (.35, 1.7), "Glow": (2.2, 5.0)}[cle][soir]
        b.inputs["Roughness"].default_value = .25
    if cle == "Papier":
        b.inputs["Emission Color"].default_value, b.inputs["Emission Strength"].default_value = coul, .08
    if sommets and not tex:
        s_ = _couleur_sommet(mat, coul)
        mat.node_tree.links.new(s_, b.inputs["Base Color"])
        if cle in ("Glass", "Glow"):
            mat.node_tree.links.new(s_, b.inputs["Emission Color"])
    if tex:
        n, li = mat.node_tree.nodes, mat.node_tree.links
        if tex in TX.TEXTURES:
            dos, (_, st, force) = TX.SORTIE, TX.TEXTURES[tex]
        else:
            import textures
            dos, (_, st, force) = TEX_BATIMENTS, textures.TEXTURES[tex]
        co, ma = n.new("ShaderNodeTexCoord"), n.new("ShaderNodeMapping")
        ma.inputs["Scale"].default_value = (1 / st,) * 3
        li.new(co.outputs["Object"], ma.inputs["Vector"])

        def image(s):
            t = n.new("ShaderNodeTexImage")
            t.image = bpy.data.images.load(os.path.join(dos, f"{tex}_{s}.png"), check_existing=True)
            t.image.colorspace_settings.name = "sRGB" if s == "couleur" else "Non-Color"
            t.projection, t.projection_blend = "BOX", .15
            li.new(ma.outputs["Vector"], t.inputs["Vector"])
            return t.outputs["Color"]
        mul = n.new("ShaderNodeMix")
        mul.data_type, mul.blend_type = "RGBA", "MULTIPLY"
        mul.inputs["Factor"].default_value = 1
        e = [s for s in mul.inputs if s.type == "RGBA"]
        e[1].default_value = coul
        li.new(image("couleur"), e[0])
        if sommets:
            li.new(_couleur_sommet(mat, coul), e[1])
        li.new([s for s in mul.outputs if s.type == "RGBA"][0], b.inputs["Base Color"])
        li.new(image("rugosite"), b.inputs["Roughness"])
        bo = n.new("ShaderNodeBump")
        bo.inputs["Strength"].default_value, bo.inputs["Distance"].default_value = .8, force * st / 256
        li.new(image("hauteur"), bo.inputs["Height"])
        li.new(bo.outputs["Normal"], b.inputs["Normal"])
    return mat


def vers_meshes(m, soir=False):
    """Crée les meshes Blender d'un modèle fini : [(pièce, mesh)]."""
    r = []
    for p, (P, F, C, coul, _) in m.mailles.items():
        me = bpy.data.meshes.new(f"{m.nom}__{p}")
        me.from_pydata(P, [], F)
        at = me.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
        at.data.foreach_set("color", np.concatenate([C, np.ones((len(C), 1))], 1).ravel().astype("f"))
        me.color_attributes.active_color = at
        me.shade_smooth()
        me.set_sharp_from_angle(angle=math.radians(24 if p == "Rock" else 40))
        me.materials.append(matiere_blender(p, (coul, *m.mat_piece[p]), soir, True))
        r.append((p, me))
    return r


def poser(nom, meshes, M=None):
    racine = bpy.data.objects.new(nom, None)
    bpy.context.scene.collection.objects.link(racine)
    racine.matrix_world = M or Matrix.Identity(4)
    objs = []
    for cle, me in meshes:
        o = bpy.data.objects.new(cle, me)
        bpy.context.scene.collection.objects.link(o)
        o.parent = racine
        objs.append(o)
    return racine, objs


def bornes(objs):
    P = [v.co for o in objs for v in o.data.vertices]
    return [min(p[i] for p in P) for i in range(3)], [max(p[i] for p in P) for i in range(3)]


def exporter(nom, fn, teintes, chemin, lod=0, plafond=None, couleurs=None):
    """Construit fn(m), écrit le GLB et rend (modèle, triangles, bornes). plafond = triangles au plus (les plus petits îlots partent)."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    m = Modele(nom, teintes, lod)
    fn(m)
    tri = m.finir(plafond, couleurs)
    racine, objs = poser(nom, vers_meshes(m))
    for o in objs:  # une pièce = un nom exact, sans texture ni image dans le fichier
        o.data.materials.clear()
        mm = bpy.data.materials.new(o.name)
        mm.use_nodes = True
        mm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*[_lin(v) for v in m.mailles[o.name][3]], 1)
        o.data.materials.append(mm)
    b = bornes(objs)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=chemin, export_format="GLB", use_selection=True, export_yup=True, export_texcoords=False,
                              export_animations=False, export_image_format="NONE", export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    return m, tri, b


# ------------------------------------------------------------------------------------------ rendus
def ciel(soir, force=None):
    sc = bpy.context.scene
    w = bpy.data.worlds.new("ciel")
    w.use_nodes = True
    n, li = w.node_tree.nodes, w.node_tree.links
    bg = n["Background"]
    co, sep, ra = n.new("ShaderNodeTexCoord"), n.new("ShaderNodeSeparateXYZ"), n.new("ShaderNodeValToRGB")
    li.new(co.outputs["Generated"], sep.inputs[0])
    li.new(sep.outputs["Z"], ra.inputs[0])
    li.new(ra.outputs[0], bg.inputs["Color"])
    arrets = [(0, (.62, .30, .17)), (.06, (.72, .34, .20)), (.2, (.34, .20, .30)), (.5, (.075, .075, .20)), (1, (.02, .03, .10))] if soir else \
             [(0, (.80, .80, .74)), (.08, (.78, .82, .82)), (.35, (.40, .60, .82)), (1, (.16, .34, .66))]
    el = ra.color_ramp.elements
    while len(el) < len(arrets):
        el.new(.5)
    for e, (p, c) in zip(el, arrets):
        e.position, e.color = p, (*c, 1)
    bg.inputs["Strength"].default_value = force or (.62 if soir else .85)
    sc.world = w
    d = bpy.data.lights.new("soleil", "SUN")
    d.energy, d.color, d.angle = (.9, (1, .52, .30), .06) if soir else (3.6, (1, .90, .74), .03)
    o = bpy.data.objects.new("soleil", d)
    o.rotation_euler = Euler((math.radians(76 if soir else 52), 0, math.radians(-52 if soir else -38)))
    sc.collection.objects.link(o)


def sol(cle="Terre", rgb=(104, 116, 66), t=900, z=0.0, tex="terre"):
    me = bpy.data.meshes.new("sol")
    me.from_pydata([(-t, -t, z), (t, -t, z), (t, t, z), (-t, t, z)], [], [(0, 1, 2, 3)])
    me.materials.append(matiere_blender("Sol_vue", (rgb, "Ground", tex), False))
    o = bpy.data.objects.new("sol", me)
    bpy.context.scene.collection.objects.link(o)
    return o


def lampes(liste, k=1.0, maxi=60):
    """liste = [(position monde, dict lumiere)]."""
    for p, l in liste[:maxi]:
        d = bpy.data.lights.new("l", "POINT")
        d.energy, d.color, d.shadow_soft_size = l["intensite"] * l["portee"] ** 2 * .55 * k, tuple(_lin(v) for v in l["couleur"]), .4
        o = bpy.data.objects.new("l", d)
        o.location = p
        bpy.context.scene.collection.objects.link(o)


def rendre(chemin, cam, cible, focale=35, res=(1280, 720), ech=24, coupe=.1, expo=0.0, ortho=None):
    sc = bpy.context.scene
    sc.render.engine, sc.cycles.device, sc.cycles.samples = "CYCLES", "CPU", ech
    sc.render.threads_mode, sc.render.threads = "FIXED", 2
    sc.cycles.use_denoising = True
    sc.cycles.max_bounces, sc.cycles.transparent_max_bounces = 3, 6
    sc.cycles.use_adaptive_sampling = True
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.view_settings.view_transform = "AgX" if "AgX" in [i.identifier for i in sc.view_settings.bl_rna.properties["view_transform"].enum_items] else "Filmic"
    try:
        sc.view_settings.look = "AgX - Medium High Contrast"
    except TypeError:
        pass
    sc.view_settings.exposure = expo
    c = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    sc.collection.objects.link(c)
    c.location = cam
    c.data.lens, c.data.clip_start, c.data.clip_end = focale, coupe, 6000
    if ortho:
        c.data.type, c.data.ortho_scale = "ORTHO", ortho
    c.rotation_euler = (Vector(cible) - Vector(cam)).to_track_quat("-Z", "Y").to_euler()
    sc.camera = c
    sc.render.filepath = chemin
    t = time.time()
    bpy.ops.render.render(write_still=True)
    print(f"RENDU {chemin} {time.time() - t:.0f} s", flush=True)


def lire_manifeste():
    p = os.path.join(SORTIE, "manifeste.json")
    if os.path.exists(p):
        with open(p, encoding="utf-8") as f:
            return json.load(f)
    return {}
