"""Boîte à outils du village du Val d'Aube : géométrie rurale (murs percés, colombage, chaume, bardeaux, meubles...),
exports GLB, contrôle et rendus. Repère : 1 unité = 1 stud, Z vers le haut, façade vers -Y, base à z = 0.

`Modele` range la géométrie par pièce (une pièce = une matière uniforme = un MeshPart) avec une pile de transformations.
`lod=1` construit la version moyenne (détails sautés, toits simplifiés), `lod=2` la silhouette lointaine.

`teintes["_alias"] = {source: pièce}` fond plusieurs matières dans une seule pièce (un MeshPart). La couleur de chaque source est
gardée aux sommets (COLOR_0, sRGB direct) : couleur vue = couleur de la pièce (manifeste) x couleur du sommet.
`porte()` et `vantail()` ne soudent jamais un battant : il part dans `m.vantaux` et devient un GLB à part, origine sur les gonds, au sol.
Murs, pans de toit, chaume, pignons et souches posent eux-mêmes leurs boîtes de collision ; `finir()` les décale comme le maillage.
`finir()` retourne vers l'extérieur chaque îlot de faces ; tout ce qui est mince passe par `toile()`, qui lui donne une épaisseur.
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
import details as D  # noqa: E402
import val_daube_village_textures as TX  # noqa: E402

DOMAINE = "val_daube_village"
SORTIE = os.path.join(ART, "export", "carte", DOMAINE)
APERCU = os.path.join(ART, "preview", "carte")
TEX_BATIMENTS = os.path.join(ART, "export", "batiments", "textures")
BROUILLON = os.environ.get("VDA_BROUILLON", "/tmp/claude-0/s/466780341681/scratchpad/val_daube_village")
TAU = math.tau
TRI_PIECE = 10000
ATTRIBUT = "Couleur"
BIOMES = ["prairie_vallonnee", "bocage_agricole", "vallee_fluviale"]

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
    "Foliage": ((92, 124, 62), "Fabric", None, "feuillage"),
    "FoliageB": ((146, 170, 92), "Fabric", None, "feuillage clair, choux"),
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
    "Papier": ((240, 216, 168), "SmoothPlastic", None, "papier, cire, pages, pain, fleurs : tout ce qui n'a pas de trame"),
    "Cire": ((222, 208, 180), "SmoothPlastic", None, "cire de bougie, feuilles de papier, pages, faïence"),
    "Pain": ((198, 138, 72), "SmoothPlastic", None, "pain, farine, fromage"),
}

# Fusions par matière (`teintes["_alias"]`), communes aux villages du Val d'Aube. La couleur propre de chaque source reste aux sommets.
_TISSU = {k: "Foliage" for k in ("FoliageB", "Fleur", "Cloth", "AccentB", "Papier", "Cire", "Pain", "Cuir")}
_BASE = dict(StoneB="Stone", Charbon="Stone", WallB="Wall", Terre="Wall", RoofB="Roof", Glow="Glass")
# maisons, six pièces : Stone, Wall, Roof, Wood, Foliage (plantes, fleurs, linge), Glass
ALIAS_CHAUME = dict(_BASE, **_TISSU, Cuivre="Wall", Paille="Roof", WoodB="Wood", Accent="Wood", Trim="Wood", Etain="Wood", Sol="Wood")
ALIAS_BARDEAU = dict(_BASE, **_TISSU, Cuivre="Wall", Paille="Foliage", WoodB="Roof", Accent="Roof", Trim="Wood", Etain="Wood", Sol="Roof")
# intérieurs, sept pièces : StoneB, WoodB, Wood, Trim (métaux), Cloth (tissus, cuir, paille), Papier (papier, cire, pages, pain, plantes), Glow
ALIAS_INTERIEUR = dict(Stone="StoneB", Charbon="StoneB", Wall="StoneB", WallB="StoneB", Sol="WoodB", Accent="WoodB", Roof="WoodB", RoofB="WoodB", Etain="Trim",
                       Or="Trim", Cuivre="Trim", Glass="Glow", **{k: "Cloth" for k in ("AccentB", "Paille", "Cuir", "Terre")},
                       **{k: "Papier" for k in ("Cire", "Pain", "Foliage", "FoliageB", "Fleur")})
# bâtiments uniques, huit pièces au plus : métaux (Trim) et tissus (Cloth) à part
_UNIQUE = dict(Trim="Trim", Etain="Trim", Cuivre="Trim", AccentB="Cloth", Cuir="Cloth", Cloth="Cloth")
LISSE = dict(Foliage=((92, 124, 62), "SmoothPlastic", None))      # Foliage reçoit aussi papier, cire et pains : pas de trame
ALIAS_UNIQUE_CHAUME = {k: v for k, v in dict(ALIAS_CHAUME, **_UNIQUE).items() if k != v}
ALIAS_UNIQUE_BARDEAU = {k: v for k, v in dict(ALIAS_BARDEAU, **_UNIQUE, Paille="Cloth").items() if k != v}
# décors de fête, huit pièces au plus : Wood, Cloth, Trim, Foliage (plantes, fleurs, fruits, pains, papier, cire ; sans trame), Glow, Stone, Roof, Wall
ALIAS_FETE = dict(StoneB="Stone", WallB="Wall", RoofB="Roof", WoodB="Wood", Terre="Wood", Accent="Cloth", AccentB="Cloth", Papier="Foliage", Cire="Foliage", Paille="Cloth", Cuir="Cloth",
                  Etain="Trim", Charbon="Trim", Cuivre="Trim", Pain="Foliage", Fleur="Foliage", FoliageB="Foliage", Glass="Glow")
BARDEAU = dict(Roof=((132, 104, 78), "Wood", "bois"), RoofB=((108, 92, 72), "Wood", "bois"))


FEUILLAGE = {"Foliage", "FoliageB", "Fleur"}     # cartes de feuilles : deux faces, sans épaisseur
# nuance d'un îlot à l'autre (planche, bardeau, pierre) : rien n'est d'une seule couleur
NUANCE = {"Roof": .2, "RoofB": .16, "Wood": .12, "WoodB": .18, "Stone": .16, "StoneB": .12, "Accent": .12, "Cloth": .06, "Foliage": .28,
          "FoliageB": .2, "Fleur": .22, "Pain": .18, "Paille": .14, "Papier": .05, "Cire": .05, "Cuivre": .1, "Terre": .12}


def smin(a, b, k):
    h = max(k - abs(a - b), 0) / k
    return min(a, b) - h * h * k / 4


def lerp(a, b, t):
    return a + (b - a) * t


class Modele:
    def __init__(self, nom, teintes=None, lod=False):
        self.nom, self.lod = nom, lod
        self.rng = random.Random(f"{nom}-1")
        self.rng_teinte = random.Random(f"{nom}-teinte")
        self.mat = {k: v[:3] for k, v in MATIERES.items()}
        teintes = dict(teintes or {})
        self.alias = teintes.pop("_alias", {})  # pièces fondues dans une autre : moins de MeshParts
        for k, v in teintes.items():
            self.mat[k] = v if isinstance(v[0], tuple) else (tuple(v), *self.mat[k][1:])
        self.groupes, self.T, self._pile = {}, Matrix.Identity(4), []
        self.collisions, self.points, self.lumieres, self.portes, self.vantaux = [], {}, [], [], []
        self.deforme = None
        self.masse = False  # vrai : les murs ne créent pas de collision (boîte unique posée à la main)

    # ---------------------------------------------------------------- socle
    def bm(self, cle, rgb=None):
        if cle not in self.groupes:
            assert cle in self.mat, cle
            self.groupes[cle] = bmesh.new()
        return self.groupes[cle]

    def piece(self, cle):
        """Pièce (MeshPart) où la matière cle est fondue."""
        while cle in self.alias:
            cle = self.alias[cle]
        return cle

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
        """Ajoute des faces ; une face donnée aussi à l'envers rend la surface épaisse (`toile`), sauf pour le feuillage."""
        vus, uni, dbl = set(), [], []
        for f in faces:
            k = frozenset(f)
            (dbl if k in vus else uni).append(tuple(f))
            vus.add(k)
        if dbl and cle not in FEUILLAGE and len(dbl) == len(uni):
            return self.toile(cle, pts, uni)
        bm = self.bm(cle)
        vs = [bm.verts.new(self.T @ Vector(p)) for p in pts]
        for f in uni:
            bm.faces.new([vs[i] for i in f])
        for f in dbl:
            bm.faces.new([bm.verts.new(vs[i].co) for i in f])
        return vs

    def toile(self, cle, pts, faces, ep=0.09):
        """Nappe mince fermée (tissu, ruban, papier) : deux peaux et un ourlet. ep = épaisseur."""
        ep = min(ep, .008) if self.lod > 1 else ep
        P = [Vector(p) for p in pts]
        N = [Vector() for _ in P]
        bord = {}
        for f in faces:
            n = Vector()
            for a, b in zip(f, f[1:] + f[:1]):
                n += P[a].cross(P[b])
                bord[(a, b)] = 1
            for a in f:
                N[a] += n
        N = [n.normalized() if n.length > 1e-9 else Vector((0, 0, 1)) for n in N]
        k = len(P)
        Q = [tuple(p + n * ep / 2) for p, n in zip(P, N)] + [tuple(p - n * ep / 2) for p, n in zip(P, N)]
        F = [tuple(f) for f in faces] + [tuple(i + k for i in f)[::-1] for f in faces]
        ourlet = [(a + k, b + k, b, a) for a, b in bord if (b, a) not in bord]
        F += ourlet if self.lod < 2 else ourlet[:1]     # au loin, un seul raccord : les deux peaux restent ou partent ensemble
        bm = self.bm(cle)
        vs = [bm.verts.new(self.T @ Vector(p)) for p in Q]
        for f in F:
            q = bm.faces.new([vs[i] for i in f])
            q.tag = self.lod > 1        # sans ourlet, chaque peau garde son sens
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

    def col_pan(self, e0, e1, r1, r0, ep=.8, monte=.33):
        """Dalle inclinée sous un pan de toit (e0 -> e1 = égout, r0, r1 = haut) ; un trapèze est découpé en bandes."""
        if self.lod:
            return
        e0, e1, r1, r0 = (self.T @ Vector(p) for p in (e0, e1, r1, r0))
        x = (e1 - e0).normalized()
        w0, w1 = (e1 - e0).length, (r1 - r0).length
        n = max(1, math.ceil(abs(w0 - w1) / 4)) if abs(w0 - w1) > .6 else 1
        v = ((r0 + r1) - (e0 + e1)) / 2
        v -= x * v.dot(x)
        rz, pente = math.atan2(x.y, x.x), math.atan2(v.z, math.hypot(v.x, v.y))
        nor = x.cross(v).normalized() * self._echelle()
        for i in range(n):
            a, b = i / n, (i + 1) / n
            t = (a + b) / 2
            c = (e0.lerp(r0, t) + e1.lerp(r1, t)) / 2 + nor * monte
            self.collisions.append((tuple(c), (lerp(w0, w1, t), v.length / n, ep * self._echelle()), rz, pente))

    def col_champ(self, hf, lx, ly, ep=1.1, pas=4.2):
        """Collision d'un toit défini par sa hauteur hf(x, y) sur ±lx, ±ly : dalles inclinées, réunies quand elles se prolongent."""
        if self.lod:
            return
        nx, ny = max(4, round(2 * lx / pas)), 2 * max(2, round(ly / pas))
        a, b = 2 * lx / nx, 2 * ly / ny
        for j in range(ny):
            suite = None
            for i in range(nx + 1):
                c = None
                if i < nx:
                    x, y = -lx + (i + .5) * a, -ly + (j + .5) * b
                    h = [hf(x + p * a / 2, y + q * b / 2) for p, q in ((-1, 0), (1, 0), (0, -1), (0, 1))]
                    c = (x, y, sum(h) / 4, (h[1] - h[0]) / a, (h[3] - h[2]) / b)
                droit = c and abs(c[4]) >= 4 * abs(c[3])
                if suite and droit and abs(c[2] - suite[2]) < .3 and abs(c[4] - suite[4]) < .12:
                    suite[1] = c[0]
                    continue
                if suite:
                    self._dalle((suite[0] + suite[1]) / 2, suite[3], suite[2], 0, suite[4], suite[1] - suite[0] + a, b, ep)
                    suite = None
                if droit:
                    suite = [c[0], c[0], c[2], c[1], c[4]]
                elif c:
                    self._dalle(c[0], c[1], c[2], c[3], c[4], a, b, ep)

    def _dalle(self, x, y, z, gx, gy, a, b, ep):
        g = math.hypot(gx, gy)
        if abs(gx) * 4 <= abs(gy):
            gx = 0
        elif abs(gy) * 4 <= abs(gx):
            gy = 0
        rz, p = (math.atan2(-gx, gy), math.atan(g)) if g > 1e-6 else (0.0, 0.0)
        c, s = abs(math.cos(rz)), abs(math.sin(rz))
        k = 1 if min(c, s) < 1e-3 else .8
        n = Vector((math.sin(rz) * math.sin(p), -math.cos(rz) * math.sin(p), math.cos(p)))
        self.col(Vector((x, y, z)) - n * ep / 2, ((a * c + b * s) * k, (a * s + b * c) * k / math.cos(p), ep), math.degrees(rz), p)

    def col_seg(self, a, b, h, ep=.6, z=0.0):
        """Boîte dressée le long d'un segment (barrière, mur bas)."""
        d = (b[0] - a[0], b[1] - a[1])
        self.col(((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, z + h / 2), (math.hypot(*d) + ep, ep, h), math.degrees(math.atan2(d[1], d[0])))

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

    def poutre(self, cle, a, b, w, h=None, haut=(0, 0, 1), arc=0.0, g=0.0, n=None, fin=1.0, col=False):
        """Pièce de bois de a vers b. arc = flèche (vers `haut`), fin = facteur de section au bout. col = boîte de collision le long."""
        if col and not self.lod:
            A, B, e = self.T @ Vector(a), self.T @ Vector(b), self._echelle()
            v = B - A
            q = math.hypot(v.x, v.y)
            rz, pente = (math.atan2(-v.x, v.y), math.atan2(v.z, q)) if q > .05 * v.length else (self.T.to_euler("XYZ").z, math.pi / 2)
            self.collisions.append((tuple((A + B) / 2), (w * e, v.length, (h or w) * e), rz, pente))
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
        """Pierre brute : bloc aux arêtes tombantes, dessus plus étroit (10 triangles, dessous ouvert)."""
        dx, dy, dz = (v / 2 for v in t)
        e = self.u(0.72, 0.9)
        p = [(-dx, -dy, -dz), (dx, -dy, -dz), (dx, dy, -dz), (-dx, dy, -dz), (-dx * e, -dy * e, dz), (dx * e, -dy * e, dz), (dx * e, dy * e, dz), (-dx * e, dy * e, dz)]
        p = [(a + self.u(-g, g) * dx * 2, b + self.u(-g, g) * dy * 2, h + self.u(-g, g) * dz) for a, b, h in p]
        with self.a(*c, rz):
            self.ajoute(cle, p, self.HEX[1:])

    # ---------------------------------------------------------------- végétal de potager, fleurs
    def feuille(self, cle, p, d, nor, lg, la):
        p, d = Vector(p), Vector(d).normalized()
        s = d.cross(Vector(nor)).normalized() * la / 2
        mil = p + d * lg * 0.5 + Vector(nor).normalized() * lg * 0.08
        pts = [tuple(p), tuple(mil + s), tuple(p + d * lg), tuple(mil - s)]
        self.ajoute(cle, pts, ((0, 1, 2, 3),))
        if cle not in FEUILLAGE:        # brins de paille : deux peaux à peine écartées
            n = (Vector(pts[1]) - Vector(pts[0])).cross(Vector(pts[2]) - Vector(pts[0]))
            pts = [tuple(Vector(q) - n.normalized() * .02) for q in pts]
        self.ajoute(cle, pts, ((3, 2, 1, 0),))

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
    def mur(self, cle, x0, x1, z0, z1, t=1.0, ouv=(), dedans=None, col=True, g=0.05, pas=6.0, portes=True):
        """Mur percé. Repère local : parement extérieur en y = 0, intérieur en y = t. ouv = [(x0, x1, z0, z1)]."""
        dedans = dedans or cle
        ouv = [tuple(o[:4]) for o in ouv]
        trous, avant = ouv, {}
        if self.lod == 2:
            trous = []

        def coupes(a, b, s, p):
            s = sorted({a, b, *(v for v in s if a < v < b)})
            r = [s[0]]
            for v in s[1:]:
                k = 1 if self.lod else max(1, math.ceil((v - r[-1]) / p))
                r += [lerp(r[-1], v, (i + 1) / k) for i in range(k)] if k > 1 else [v]
            return r
        X = coupes(x0, x1, [v for o in trous for v in o[:2]], pas)
        Z = coupes(z0, z1, [v for o in trous for v in o[2:]], pas)
        plein = {(i, j): not any(o[0] - 1e-4 <= (X[i] + X[i + 1]) / 2 <= o[1] and o[2] - 1e-4 <= (Z[j] + Z[j + 1]) / 2 <= o[3] for o in trous)
                 for i in range(len(X) - 1) for j in range(len(Z) - 1)}
        bord = {v for o in trous for v in o}
        A, B = {}, {}
        ba, bb = self.bm(cle), self.bm(dedans)
        nv = [(b, len(b.verts), len(b.faces)) for b in {id(ba): ba, id(bb): bb}.values()]

        def sommet(d, bm, i, j, y, s):
            if (i, j) not in d:
                q = 0 if (X[i] in bord or i in (0, len(X) - 1)) else self.u(-g, g) * 2
                d[(i, j)] = bm.verts.new(self.T @ Vector((X[i], y + q * s, Z[j])))
            return d[(i, j)]

        def quad(bm, p):
            bm.faces.new([bm.verts.new(self.T @ Vector(q)) for q in p])
        for (i, j), ok in plein.items():
            if not ok:
                continue
            ba.faces.new([sommet(A, ba, a, b, 0, 1) for a, b in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))])
            bb.faces.new([sommet(B, bb, a, b, t, -1) for a, b in ((i + 1, j), (i, j), (i, j + 1), (i + 1, j + 1))])
            for di, dj, p in ((-1, 0, ((X[i], t, Z[j]), (X[i], 0, Z[j]), (X[i], 0, Z[j + 1]), (X[i], t, Z[j + 1]))),
                              (1, 0, ((X[i + 1], 0, Z[j]), (X[i + 1], t, Z[j]), (X[i + 1], t, Z[j + 1]), (X[i + 1], 0, Z[j + 1]))),
                              (0, 1, ((X[i], 0, Z[j + 1]), (X[i + 1], 0, Z[j + 1]), (X[i + 1], t, Z[j + 1]), (X[i], t, Z[j + 1]))),
                              (0, -1, ((X[i], t, Z[j]), (X[i + 1], t, Z[j]), (X[i + 1], 0, Z[j]), (X[i], 0, Z[j])))):
                if not plein.get((i + di, j + dj)) and not (dj == -1 and j == 0 and z0 < 1):
                    quad(ba, p)
        for b, v, f in nv:      # un seul îlot soudé, orienté à la main
            for q in list(b.faces)[f:]:
                q.tag = True
            bmesh.ops.remove_doubles(b, verts=list(b.verts)[v:], dist=1e-4)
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
        if not self.lod:        # bandes empilées
            haut, wh = P[2][1], (P[2][0] - P[3][0]) if coupe else 0
            k = max(2, math.ceil((x1 - x0 - wh) / 4.5))
            for i in range(k):
                q = (i + .5) / k
                self.col(((lerp(x0, P[-1][0], q) + lerp(x1, P[2][0], q)) / 2, t / 2, lerp(z0, haut, q)), (lerp(x1 - x0, wh, q), t, (haut - z0) / k))
        pts = [(x, y, z) for y in (0, t) for x, z in P]
        F = [tuple(range(n))] + [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)]
        if self.lod or dedans in (None, cle):       # volume fermé d'un seul tenant
            return self.ajoute(cle, pts, F + [tuple(range(n, 2 * n))[::-1]])
        self.ajoute(cle, pts, F[:1] + F[2:])
        self.ajoute(dedans, pts[n:], [tuple(range(n))[::-1]])

    def soubassement(self, x0, x1, h=1.6, saillie=0.45, cle="Stone", sauf=()):
        """Rang de grosses pierres au pied d'un mur (repère du mur), quelques-unes plus haut."""
        if self.lod:
            return self.bx(cle, x0, -saillie, 0, x1 - x0, saillie + 0.1, h * 0.8)
        x = x0
        while x < x1 - 0.3:
            w = min(self.u(1.5, 3.2), x1 - x)
            hh = h * self.u(0.7, 1.15)
            u, v = x, x + w
            for a, b in sauf:       # rien ne déborde dans une porte
                if u < b + .4 and v > a - .4:
                    u, v = (u, a - .4) if a - .4 - u > v - b - .4 else (b + .4, v)
            if v - u > .5:
                self.pierre(cle, ((u + v) / 2, 0.05 - saillie * 0.35, hh / 2 - 0.05), ((v - u) * 0.99, saillie * 1.5, hh), g=0.07)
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
        if bas:         # la sablière basse s'arrête aux portes
            x = x0
            for o in sorted(o for o in ouv if o[2] <= z0 + W * .8) + [(x1,)]:
                if o[0] - x > .3:
                    piece((x, z0 + W / 2), (o[0], z0 + W / 2))
                x = o[1] if len(o) > 1 else x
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
        y = -0.12 if applique or self.lod == 2 else min(0.45, t * 0.45)
        f, w, h = 0.32, x1 - x0, z1 - z0
        self.bx("Glass", x0 + .05, y, z0 + .05, w - .1, 0.12, h - .1)
        if self.lod:
            if volets and self.lod == 1:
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

    def porte(self, x0, x1, z0, z1, t=1.0, cle="Accent", ouverte=0.0, seuil=True, gond=-1, nom="porte", marche=0.0, lanterne=True, ouvrable=None):
        """Porte de planches ferrées ; ouverte = angle en degrés (vers l'intérieur). Le battant est livré à part (`vantail`)."""
        w, h = x1 - x0, z1 - z0
        f = 0.6
        if self.lod == 2:
            return self.bc(cle, (x0 + x1) / 2, -.1, (z0 + z1) / 2, w, .3, h)
        for x in (x0 - f * .3, x1 + f * .3):
            self.poutre("Wood", (x, .12, z0), (x, .12, z1 + .1), .7, f, haut=(1, 0, 0), g=.03)
        self.poutre("Wood", (x0 - .7, .1, z1 + .3), (x1 + .7, .1, z1 + .3), .8, .8, arc=0 if self.lod else .22, g=.03)
        if seuil:
            self.biseau("StoneB", ((x0 + x1) / 2, -.55, z0 - .16 + marche / 2), (w + 1.1, 2.0, .42), .1)
        s = 1 if gond < 0 else -1
        lw, lh = w - .1, h - .1
        if not self.lod:        # garde le tirage au sort des versions précédentes
            [self.u(0, 1) for _ in range(10)]
        self.vantail(nom, x0 + .05 if gond < 0 else x1 - .05, t * .45, z0, lw, lh, s, lambda v: battant(v, cle, lw, lh, s), ouverte or 80, ouvrable, largeur=w, hauteur=h, forme=cle)
        if lanterne and not self.lod:
            with self.a(x1 + 1.5, 0, z0 + h * .82):
                self.potence(1.3)

    def vantail(self, nom, x, y, z, lw, lh, sens, dessin, angle=80, ouvrable=None, largeur=None, hauteur=None, rz=0.0, forme="", vers=None):
        """Battant à part. Gonds en (x, y, z) du repère courant, z = sol. dessin(v) le dessine fermé, façade vers -Y, vers +X si sens > 0,
        vers -X sinon. sens = signe de la rotation (vue de dessus, sens inverse des aiguilles) qui ouvre ; vers = côté du battant s'il diffère
        (porte qui s'ouvre dehors). ouvrable=None : oui si le bâtiment se visite."""
        vers = vers or sens
        with self.a(x, y, z, rz):
            if self.lod:
                return dessin(self)
            a = self.T.to_euler("XYZ").z
            c = {k: tuple(v) for k, v in self.mat.items()}
            self.vantaux.append(dict(nom=nom or "porte", pivot=self.T.translation.copy(), rz=a, sens=sens, vers=vers, angle=angle, dessin=dessin, mat=c, ouvrable=ouvrable,
                                     cle=(round(lw, 2), round(lh, 2), vers, forme), largeur=largeur or lw, hauteur=hauteur or lh,
                                     devant=self.T @ Vector((lw / 2 * (1 if vers > 0 else -1), -2.5 - y, 0))))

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
        F = [(0, i + 1, (i + 1) % 5 + 1) for i in range(5)]
        self.ajoute(cle, P, F + [f[::-1] for f in F] if not self.lod else F)

    # ---------------------------------------------------------------- toits
    def versant(self, e0, e1, r1, r0, rang=2.0, larg=2.2, ep=0.36, sous="WoodB", cle="Roof", cle2="RoofB", autre=0.16, epais=0.3):
        """Pan de bardeaux. e0 -> e1 = égout de gauche à droite vu du dehors ; r0, r1 = haut du pan au-dessus de e0, e1."""
        self.col_pan(e0, e1, r1, r0)
        e0, e1, r1, r0 = (Vector(p) for p in (e0, e1, r1, r0))
        n = (e1 - e0).cross(((r0 + r1) - (e0 + e1)) / 2).normalized()
        L = (((r0 + r1) - (e0 + e1)) / 2).length
        rangs = max(2, round(L / rang))
        if self.lod:
            rangs = max(2, rangs // 2)
        if self.lod == 2:
            k = epais + ep * .6
            if (r1 - r0).length < 0.05:
                p = [tuple(q) for q in (e0, e1, r0, e0 + n * k, e1 + n * k, r0 + n * k)]
                self.ajoute(cle, p, ((2, 1, 0), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)))
            else:
                self.hexa(cle, [tuple(q) for q in (e0, e1, r1, r0)], [tuple(q + n * k) for q in (e0, e1, r1, r0)])
            return
        bas, haut = [e0, e1, r1, r0], [p + n * epais for p in (e0, e1, r1, r0)]
        if (r1 - r0).length < 0.05:
            self.ajoute(sous, [tuple(p) for p in (e0, e1, r0, haut[0], haut[1], haut[3])], ((2, 1, 0), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)))
        else:       # voliges découpées : le support creuse comme les bardeaux posés dessus
            nu, nv = (1, 1) if self.lod else (max(1, round((e1 - e0).length / 5)), max(1, round(L / 7)))
            F, P0 = [], []
            for k in (0, epais - .06):
                P0 += [tuple(e0.lerp(r0, j / nv).lerp(e1.lerp(r1, j / nv), i / nu) + n * k) for j in range(nv + 1) for i in range(nu + 1)]
            w, N = nu + 1, (nu + 1) * (nv + 1)
            for j in range(nv):
                for i in range(nu):
                    q = j * w + i
                    F += [(q + w, q + w + 1, q + 1, q), (N + q, N + q + 1, N + q + w + 1, N + q + w)]
            for i in range(nu):
                F += [(i, i + 1, N + i + 1, N + i), (nv * w + i + 1, nv * w + i, N + nv * w + i, N + nv * w + i + 1)]
            for j in range(nv):
                F += [(j * w + w, j * w, N + j * w, N + j * w + w), (j * w + nu, j * w + nu + w, N + j * w + nu + w, N + j * w + nu)]
            self.ajoute(sous, P0, F)
        monte = (((r0 + r1) - (e0 + e1)) / 2).normalized()

        def P(s, v, k):
            return e0.lerp(r0, v).lerp(e1.lerp(r1, v), s) + n * (epais + k)
        for i in range(rangs):
            v0, v1 = i / rangs, min(1.0, (i + 1.12) / rangs)
            w = (e1.lerp(r1, v0) - e0.lerp(r0, v0)).length
            if self.lod:
                self.ajoute(cle, [tuple(P(0, v0, .02)), tuple(P(1, v0, .02)), tuple(P(1, v0, ep)), tuple(P(0, v0, ep)), tuple(P(1, v1, .03)), tuple(P(0, v1, .03))],
                            ((0, 1, 2, 3), (3, 2, 4, 5)))
                continue
            x, bornes = 0.0, [0.0]
            while x < w - larg * .7:
                x += larg * self.u(.62, 1.32)
                bornes.append(min(1.0, x / w))
            bornes[-1] = 1.0
            if len(bornes) == 1:
                bornes = [0.0, 1.0]
            for a, b in zip(bornes, bornes[1:]):
                j = .05 / max(w, 1)
                e = ep * self.u(.75, 1.35)
                d = -monte * self.u(-.12, .22) if i or 1 else Vector()
                q = [P(a + j, v0, 0) + d, P(b - j, v0, 0) + d, P(b - j, v0, e) + d, P(a + j, v0, e * self.u(.85, 1.1)) + d, P(b - j, v1, .05), P(a + j, v1, .05)]
                self.ajoute(cle2 if self.rng.random() < autre else cle, [tuple(p) for p in q], ((0, 1, 2, 3), (3, 2, 4, 5), (1, 4, 2), (0, 3, 5)))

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

    def chaume(self, lx, ly, hf, nx=38, ny=20, ep=1.7, coin=3.5, bruit=0.16, cle="Roof", meches=True, fond=3.2, dessous=False):
        """Toit de chaume : champ de hauteur hf(x, y) sur un rectangle aux coins ronds (demi-côtés lx, ly), bord épais et arrondi."""
        if coin < .8 * min(lx, ly):
            self.col_champ(hf, lx, ly)
        else:       # toit rond : douze secteurs, quatre rangs
            for i in range(12):
                a, b = TAU * i / 12, TAU * (i + 1) / 12
                for r0, r1 in ((1.04, .82), (.82, .6), (.6, .34), (.34, .06)):
                    P = [(lx * r * math.cos(t), ly * r * math.sin(t)) for r, t in ((r0, a), (r0, b), (r1, b), (r1, a))]
                    self.col_pan(*[(x, y, sum(hf(*q) for q in (P[:2] if k < 2 else P[2:])) / 2) for k, (x, y) in enumerate(P)], ep=1.5, monte=-.7)
        if self.lod:
            nx, ny = max(8, nx // 3), max(8, ny // 3)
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
        if dessous:         # doublure sous la paille, de la sous-face jusqu'au faîte
            f = [len(pts) + k for k in range(N)]
            xm = max(abs(pts[k][0]) for k in prev) - .5
            pts += [(max(-xm, min(xm, pts[k][0])), 0, hf(max(-xm, min(xm, pts[k][0])), 0) - ep) for k in prev]
            faces += [(f[k], f[(k + 1) % N], prev[(k + 1) % N], prev[k]) for k in range(N)]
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
        self.col((x, y, (z0 + z1) / 2 + .2), (w * 1.02, d * 1.02, z1 - z0 + .4))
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
            if not couche:
                self.col((0, 0, h / 2), (r * 1.7, r * 1.7, h))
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
            self.col((0, 0, c / 2), (a, b, c))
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
            self.col((0, 0, .9), (1.5, 1.5, 1.8))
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
            self.col((w / 2, prof / 2, h / 2), (w + .6, prof, h))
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
                    self.ajoute("WoodB", [(q + rr * .98 * math.cos(TAU * i / 6 + d), s + .01, z + rr * .98 * math.sin(TAU * i / 6 + d)) for i in range(6)], (tuple(range(6)),))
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
            self.col_seg(a, b, h)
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
            self.col_seg(a, b, h)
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
            self.col((0, 0, 1.05), (lg, 1.1, 2.1))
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
            self.col((0, 0, h / 2), (r * 1.7, r * 1.7, h))
            self.tour("WoodB", [(r * .92, h - .26), (r, h - .16), (r, h - .04), (r * .9, h)], 10)
            for i in range(3):
                a = TAU * i / 3
                self.poutre("Wood", (r * 1.05 * math.cos(a), r * 1.05 * math.sin(a), 0), (r * .5 * math.cos(a), r * .5 * math.sin(a), h - .2), .2)

    def chaise(self, x, y, rz=0.0, z=0.0, cle="Paille"):
        with self.a(x, y, z, rz):
            self.col((0, 0, 1.05), (1.6, 1.6, 2.1)), self.col((0, .82, 3.1), (1.6, .4, 2.2))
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

    def bougie(self, x, y, z, h=.7, cle="Cire", allume=True):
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
                            self.cruche(*p, self.u(.55, .8), self.rng.choice(("Cuivre", "Cire", "StoneB")))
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
                    self.col(((a + b) / 2, (c + d) / 2, z - .5), (b - a + .3, d - c + .3, 1))      # recouvrement : la déformation écarte un peu les boîtes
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

    # ---------------------------------------------------------------- lanterne du ciel, objet signature
    def lanterne_ciel(self, allumee=True, ruban="AccentB", e=1.0, pose=False, simple=False):
        """Lanterne du ciel : ballon de papier à huit côtes, bouche d'osier, coupelle de cire, ruban au nom, couture grise.
        Origine = bas de la coupelle ; environ 2,4 studs de haut à e = 1."""
        papier = "Glow" if allumee else "Papier"
        with self.a(e=e):
            z = .42
            prof = [(.44, z), (.62, z + .3), (.8, z + .75), (.86, z + 1.15), (.76, z + 1.5), (.48, z + 1.78), (.16, z + 1.9), (.02, z + 1.92)]
            fin = simple or self.lod
            self.tour(papier, prof if not fin else prof[::2] + [prof[-1]], 8 if fin else 24,
                      module=None if fin else (lambda a, t, h: 1 - .07 * (1 - abs(math.cos(a * 4)) ** .6)), bouchons=False)
            if fin:
                self.tour("Paille", [(.45, z - .12), (.5, z - .06), (.45, z - .015), (.4, z - .06), (.45, z - .12)], 8, bouchons=False)
                return
            for i in range(8):
                a = TAU * i / 8
                self.tube("Paille", [((r + .033) * math.cos(a), (r + .033) * math.sin(a), h) for r, h in prof[:-1]], .018, 3)      # osier posé sur le papier, sans le traverser
            self.anneau("Paille", (0, 0, z - .065), .45, .05, 16, 5)
            self.anneau("Paille", (0, 0, z + 1.15), .915, .018, 16, 3)
            for i in range(4):
                a = TAU * i / 4 + .4
                self.poutre("Trim", (.44 * math.cos(a), .44 * math.sin(a), z), (.13 * math.cos(a), .13 * math.sin(a), .16), .025)
            self.tour("Etain", [(.07, 0), (.17, .05), (.19, .17), (.15, .17), (.12, .09)], 10)
            self.tour("Cire", [(.14, .1), (.12, .2), (.02, .21)], 8, bouchons=False)
            if allumee:
                self.flamme(0, 0, .2, .3, .08)
            # couture d'étain : une déchirure recousue
            P = [(.9 * math.cos(-1.9 + q * .25), .9 * math.sin(-1.9 + q * .25), z + .75 + q * .62 + .07 * math.sin(q * 9)) for q in (0, .2, .4, .6, .8, 1)]
            self.tube("Etain", P, .026, 4)
            for p in P[1:-1]:
                self.poutre("Etain", (p[0], p[1], p[2] - .08), (p[0] * 1.01, p[1] * 1.01, p[2] + .08), .03)
            # ruban noué à la bouche, deux pans
            for s, lg in ((-1, 1.25), (1, .95)):
                a = -1.35 + s * .12
                P = [(.48 * math.cos(a), .48 * math.sin(a), z)]
                for i in range(1, 6):
                    P.append((P[0][0] + s * .05 * i, P[0][1] - .05 - .05 * math.sin(i * 1.5), z - lg * i / 5 * (0.32 if pose else 1)))
                for p, q in zip(P, P[1:]):
                    A = [(p[0] - .07, p[1], p[2]), (p[0] + .07, p[1], p[2]), (q[0] + .07, q[1], q[2]), (q[0] - .07, q[1], q[2])]
                    self.toile(ruban, A, ((0, 1, 2, 3),), .03)
            self.tour(ruban, [(.02, -.08), (.09, 0), (.02, .08)], 6, .48 * math.cos(-1.35), .48 * math.sin(-1.35) - .04, z, bouchons=False)
        if allumee:
            self.lumiere(0, 0, 1.3 * e, 16 * e, 1.1)

    # ---------------------------------------------------------------- finition
    @staticmethod
    def _ilots(bm):
        """Îlots de faces reliées par leurs sommets."""
        vus, r = set(), []
        for f0 in bm.faces:
            if f0 in vus:
                continue
            vus.add(f0)
            pile, il = [f0], []
            while pile:
                f = pile.pop()
                il.append(f)
                for v in f.verts:
                    for g in v.link_faces:
                        if g not in vus:
                            vus.add(g)
                            pile.append(g)
            r.append(il)
        return r

    @staticmethod
    def _orienter(bm, il):
        """Normales d'un îlot vers l'extérieur : faces accordées entre elles, puis volume signé positif."""
        if len(il) == 1:
            return
        E = {}
        for f in il:
            for q in f.loops:
                k = (q.vert, q.link_loop_next.vert)
                E[k] = E.get(k, 0) + 1
        if any(n > 1 for n in E.values()):
            bmesh.ops.recalc_face_normals(bm, faces=il)
        for f in il:
            f.normal_update()
        aire = sum(f.calc_area() for f in il) or 1
        c = sum((f.calc_center_median() * f.calc_area() for f in il), Vector()) / aire
        vol = sum((f.calc_center_median() - c).dot(f.normal) * f.calc_area() for f in il)
        if vol < -.004 * aire ** 1.5:
            bmesh.ops.reverse_faces(bm, faces=il)

    def finir(self, plafond=None, couleurs=None):
        """Oriente, déforme (murs et faîtes jamais droits), triangule, fond les matières par pièce. Rend {pièce: triangles}.
        plafond = triangles gardés (les plus petits îlots partent) ; couleurs = {pièce: rgb} imposées aux versions lointaines."""
        if self.deforme:
            def suit(c, t, a, p):       # une boîte droite garde ses deux bouts sur le maillage déformé
                if c[2] <= .8:
                    return c, t, a, p
                if p:
                    return tuple(self.deforme(Vector(c))), t, a, p
                b, h = (self.deforme(Vector((c[0], c[1], c[2] + s * t[2] / 2))) for s in (-1, 1))
                return tuple((b + h) / 2), (t[0], t[1], h.z - b.z), a, p
            self.collisions = [suit(*q) for q in self.collisions]
            for v in self.vantaux:
                v["pivot"] = self.deforme(v["pivot"])
        lots = []
        rt = self.rng_teinte
        for cle, bm in list(self.groupes.items()):
            bm.faces.ensure_lookup_table()
            for il in self._ilots(bm):
                if not il[0].tag:
                    self._orienter(bm, il)
                aire = sum(f.calc_area() for f in il)
                if aire > 1e-6:
                    lots.append((aire, cle, il, 1 - rt.random() * NUANCE.get(cle, 0), sum(len(f.verts) - 2 for f in il)))
        if plafond and sum(q[4] for q in lots) > plafond:
            tot, garde = 0, []
            for q in sorted(lots, key=lambda q: -q[0]):
                if tot + q[4] <= plafond:
                    tot += q[4]
                    garde.append(q)
            lots = garde
        sortie = {}
        for aire, cle, il, nuance, _ in lots:
            d = sortie.setdefault(self.piece(cle), ([], [], []))
            rgb, chaume, idx = self.mat[cle][0], self.mat[cle][2] == "chaume" and len(il) > 60, {}
            pied = cle in ("Wall", "WallB")
            for f in il:
                for v in f.verts:
                    if v not in idx:
                        idx[v] = len(d[0])
                        p = v.co
                        k = nuance if not chaume else 1 - .16 * abs(noise.noise(p * .12)) - .16 * (.5 + .5 * noise.noise(p * .5 + Vector((9, 0, 0))))
                        c = [x * k for x in rgb]
                        if pied and p.z < 5:        # murs mouillés au pied
                            t = max(0, 1 - p.z / 5)
                            c = [x * (1 - t * q) for x, q in zip(c, (.2, .16, .22))]
                        d[0].append(self.deforme(p) if self.deforme else p.copy())
                        d[2].append(c)
                d[1].append([idx[v] for v in f.verts])
        for bm in self.groupes.values():
            bm.free()
        r, self.groupes = {}, {}
        for cle, (P, F, C) in sortie.items():
            M = (couleurs or {}).get(cle) or tuple(max(1, math.ceil(max(c[i] for c in C))) for i in range(3))
            self.mat[cle] = (tuple(M), *self.mat[cle][1:])
            bm = bmesh.new()
            lay = bm.verts.layers.float_color.new(ATTRIBUT)
            vs = []
            for p, c in zip(P, C):
                v = bm.verts.new(p)
                v[lay] = (*(min(1, x / y) for x, y in zip(c, M)), 1)
                vs.append(v)
            for f in F:
                bm.faces.new([vs[i] for i in f])
            bmesh.ops.triangulate(bm, faces=bm.faces[:])
            mort = [f for f in bm.faces if f.calc_area() < 1e-7]
            if mort:
                bmesh.ops.delete(bm, geom=mort, context="FACES_ONLY")
            bm.normal_update()
            self.groupes[cle], r[cle] = bm, len(bm.faces)
        return r


def battant(v, cle, lw, lh, s, n=5):
    """Battant de planches ferrées, fermé : gonds à l'origine, au sol ; planches vers +X (s > 0) ou -X. Barres et clenche au dos."""
    n = 1 if v.lod else n
    for i in range(n):
        a = i * lw / n + .02
        v.bx(cle, a if s > 0 else -a - lw / n + .04, -.14, .06 + v.u(0, .05), lw / n - .04, .28 + v.u(-.03, .03), lh - .1)
    if v.lod:
        return
    v.bx(cle, .03 if s > 0 else -lw + .03, .02, .14, lw - .06, .08, lh - .26)     # couvre-joint : pas de jour entre les planches
    for z in (lh * .16, lh * .5, lh * .83):
        v.bx("Trim", 0 if s > 0 else -lw * .82, -.22, z - .07, lw * .82, .09, .26)
        v.bc("Trim", s * lw * .82, -.18, z + .06, .34, .09, .34)
        for q in (.12, .4, .68):
            v.bc("Trim", s * lw * q, -.26, z + .06, .13, .08, .13)
    v.anneau("Trim", (s * lw * .86, -.32, lh * .43), .26, .05, 8, 4, "Y"), v.anneau("Trim", (s * lw * .86, .36, lh * .43), .24, .05, 8, 4, "Y")
    v.bc("Trim", s * lw * .86, -.2, lh * .43 + .26, .2, .16, .2), v.bc("Trim", s * lw * .86, .22, lh * .43 + .26, .2, .22, .2)
    for z in (lh * .2, lh * .79):
        v.bx(cle, .15 if s > 0 else -lw + .15, .08, z - .3, lw - .3, .16, .6, .01)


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


def matiere_blender(cle, d, soir):
    rgb, rob, tex = d
    nom = f"{cle}_{rob}_{tex}_{rgb}_{int(soir)}"
    if nom in bpy.data.materials:
        return bpy.data.materials[nom]
    mat = bpy.data.materials.new(nom)
    mat.use_nodes = True
    b = mat.node_tree.nodes["Principled BSDF"]
    coul = (*[_lin(v) for v in rgb], 1)
    n, li = mat.node_tree.nodes, mat.node_tree.links

    def mixe(a, c):
        q = n.new("ShaderNodeMix")
        q.data_type, q.blend_type = "RGBA", "MULTIPLY"
        q.inputs["Factor"].default_value = 1
        e = [s for s in q.inputs if s.type == "RGBA"]
        for s, v in zip(e, (a, c)):
            if isinstance(v, tuple):
                s.default_value = v
            else:
                li.new(v, s)
        return [s for s in q.outputs if s.type == "RGBA"][0]
    if cle.startswith("Sol_vue"):
        teinte = coul
    else:       # couleur de la pièce x couleur du sommet
        at, ga = n.new("ShaderNodeAttribute"), n.new("ShaderNodeGamma")
        at.attribute_name = ATTRIBUT
        ga.inputs["Gamma"].default_value = 2.2
        li.new(at.outputs["Color"], ga.inputs["Color"])
        teinte = mixe(coul, ga.outputs["Color"])
        li.new(teinte, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = .8
    if rob == "Metal":
        b.inputs["Metallic"].default_value, b.inputs["Roughness"].default_value = .7, .42
    if cle in ("Glass", "Glow"):
        li.new(teinte, b.inputs["Emission Color"])
        b.inputs["Emission Strength"].default_value = {"Glass": (.35, 1.7), "Glow": (2.2, 5.0)}[cle][soir]
        b.inputs["Roughness"].default_value = .25
    if cle == "Papier":
        li.new(teinte, b.inputs["Emission Color"])
        b.inputs["Emission Strength"].default_value = .08
    if tex:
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
        li.new(mixe(image("couleur"), teinte), b.inputs["Base Color"])
        li.new(image("rugosite"), b.inputs["Roughness"])
        bo = n.new("ShaderNodeBump")
        bo.inputs["Strength"].default_value, bo.inputs["Distance"].default_value = .8, force * st / 256
        li.new(image("hauteur"), bo.inputs["Height"])
        li.new(bo.outputs["Normal"], b.inputs["Normal"])
    return mat


def vers_meshes(m, soir=False):
    """Crée les meshes Blender d'un modèle fini : [(clé, mesh)]."""
    r = []
    for cle, bm in m.groupes.items():
        me = bpy.data.meshes.new(f"{m.nom}__{cle}")
        bm.to_mesh(me)
        me.shade_smooth()
        me.set_sharp_from_angle(angle=math.radians(40))
        a = me.color_attributes.get(ATTRIBUT)
        me.color_attributes.active_color = a
        me.color_attributes.render_color_index = me.color_attributes.find(ATTRIBUT)
        me.materials.append(matiere_blender(cle, m.mat[cle], soir))
        r.append((cle, me))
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
    """Construit fn(m), écrit le GLB et rend (modèle, triangles, bornes). plafond = triangles visés en version lointaine."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    m = Modele(nom, teintes, int(lod))
    fn(m)
    tri = m.finir(plafond, couleurs)
    racine, objs = poser(nom, vers_meshes(m))
    for o in objs:  # une pièce = un nom exact, sans texture ni image dans le fichier
        o.data.materials.clear()
        mm = bpy.data.materials.new(o.name)
        mm.use_nodes = True
        mm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*[_lin(v) for v in m.mat[o.name][0]], 1)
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
