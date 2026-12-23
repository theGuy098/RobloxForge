"""Boîte à outils du chantier braise_cruxmont : géométrie, manifeste, exports, rendus.

Un modèle = une fonction décorée par @modele(...) qui reçoit un `Mo` et y verse des formes, rangées par pièce.
Pièces (6 au plus par GLB) : Stone, Wall, Roof, Wood, Trim, Glass, Glow, Accent.
Repère : 1 unité = 1 stud, Z haut, façade vers -Y, origine au centre de la base (z = 0).
Un modèle visitable a deux GLB posés au même endroit : `<nom>.glb` (dehors) et `<nom>_interieur.glb` (dedans).
"""
import json
import math
import os
import random
import sys
import time
from contextlib import contextmanager

import bpy  # avant bmesh : le module bpy autonome l'exige
import bmesh
import numpy as np
from mathutils import Matrix, Vector, noise
from mathutils.bvhtree import BVHTree

ICI = os.path.dirname(os.path.abspath(__file__))
BLENDER = os.path.dirname(ICI)
RACINE = os.path.dirname(os.path.dirname(BLENDER))
sys.path[:0] = [ICI, BLENDER, os.path.join(BLENDER, "batiments")]
import details as D  # noqa: E402
from common import reset, srgb_to_linear  # noqa: E402

OUT = os.path.join(RACINE, "art/export/carte/braise_cruxmont")
APERCU = os.path.join(RACINE, "art/preview/carte")
TEX = os.path.join(RACINE, "art/export/batiments/textures")
TAU = math.tau
V = Vector
TRI_PIECE, TRI_COURANT, TRI_UNIQUE, PIECES_MAX = 10000, 20000, 60000, 6

# couleur, matière Roblox, variante RF_ (textures.py) ou None, studs par carreau de la variante
STYLES = {
    "brasillon": {
        "Stone": ((66, 59, 62), "Basalt", None), "Wall": ((96, 84, 80), "Basalt", None),
        "Roof": ((44, 38, 50), "Marble", "marbre_noir"), "Trim": ((176, 92, 50), "Metal", "metal_martele"),
        "Wood": ((92, 58, 40), "Wood", "bois"), "Accent": ((158, 40, 32), "Leather", "cuir"),
        "Glow": ((255, 122, 38), "Neon", None), "Glass": ((58, 46, 58), "Glass", "verre_souffle"),
    },
    "cruxmont": {
        "Stone": ((102, 112, 122), "Rock", None), "Wall": ((138, 142, 144), "Limestone", "pierre_taille"),
        "Roof": ((92, 88, 92), "Metal", "metal_martele"), "Trim": ((176, 96, 58), "CorrodedMetal", "metal_martele"),
        "Wood": ((122, 88, 58), "Wood", "bois"), "Accent": ((196, 142, 58), "Fabric", "tapis"),
        "Glow": ((255, 196, 104), "Neon", None), "Glass": ((130, 176, 190), "Glass", "verre_souffle"),
    },
    "porte": {
        "Stone": ((58, 52, 56), "Basalt", None), "Wall": ((88, 78, 78), "Basalt", None),
        "Roof": ((36, 31, 42), "Marble", "marbre_noir"), "Trim": ((150, 80, 48), "Metal", "metal_martele"),
        "Accent": ((214, 158, 66), "Metal", "metal_martele"), "Glow": ((255, 112, 34), "Neon", None),
    },
    "cendre": {
        "Stone": ((62, 56, 60), "Basalt", None), "Wall": ((92, 86, 86), "Basalt", None),
        "Roof": ((38, 33, 44), "Marble", "marbre_noir"), "Trim": ((122, 74, 54), "CorrodedMetal", "cuivre"),
        "Accent": ((228, 150, 60), "Fabric", "plumes"), "Glow": ((255, 122, 38), "Neon", None),
        "Wood": ((78, 62, 56), "Wood", "ecorce"),
    },
}
ROLES = {"Stone": "roche, basalte, gros œuvre", "Wall": "second ton de pierre", "Roof": "couverture, obsidienne ou tôle",
         "Trim": "cuivre, ferrures, métal", "Wood": "bois, charpente", "Accent": "cuir, linge, dorure ou décor coloré",
         "Glow": "lave, feux, fenêtres allumées (Neon)", "Glass": "verre"}
BIOMES = {"brasillon": ["volcan_actif", "plaine_cendres", "champs_geothermiques"], "porte": ["plaine_cendres", "volcan_actif"],
          "cendre": ["volcan_actif", "plaine_cendres"], "cruxmont": ["hauts_pics_enneiges", "lacs_altitude", "foret_nuages"]}

# Six pièces au plus par GLB : les pièces en trop d'un style se fondent dans une autre.
FUSIONS = {("brasillon", False): {"Wall": "Stone", "Glass": "Roof"}, ("brasillon", True): {"Roof": "Stone"}, ("bains", True): {"Roof": "Stone", "Wall": "Stone"},
           ("cruxmont", False): {"Accent": "Trim", "Glass": "Glow"}, ("cruxmont", True): {"Roof": "Trim", "Glass": "Glow"}}

MODELES = {}


def modele(nom, style, lot, categorie, notes, unique=False, lod2=False, interieur=None, lod=True):
    def deco(fn):
        MODELES[nom] = dict(nom=nom, style=style, lot=lot, categorie=categorie, notes=notes, unique=unique, lod2=lod2 or categorie in ("maison", "bâtiment unique") or nom == "cruxmont_ascenseur_tour", fn=fn,
                            interieur=interieur, lod=lod)
        return fn
    return deco


def rad(a):
    return math.radians(a)


def melange(a, b, t):
    return a + (b - a) * t


def lisse(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


class Mo:
    """Un modèle en cours de construction. `lod` : 0 plein détail, 1 distant, 2 silhouette."""

    def __init__(self, nom, style, lod=0):
        self.nom, self.style, self.lod = nom, style, lod
        self.pal = STYLES[style]
        self.parts = {}
        self.T = Matrix.Identity(4)
        self.r = random.Random(f"{nom}-1")
        self.info = {"collisions": [], "points": []}
        self.fusion = FUSIONS.get(("bains" if nom == "brasillon_bains_interieur" else style, nom.endswith("_interieur")), {})
        self.cadre = {"brasillon": "Trim", "cruxmont": "Wood"}.get(style, "Wall")   # encadrements de portes et fenêtres

    # --- repères ---------------------------------------------------------------------------
    def bm(self, k):
        k = self.fusion.get(k, k)
        if k not in self.parts:
            assert k in self.pal, k
            self.parts[k] = bmesh.new()
        return self.parts[k]

    @contextmanager
    def at(self, x=0.0, y=0.0, z=0.0, rz=0.0, mat=None, e=1.0):
        avant = self.T
        self.T = avant @ Matrix.Translation((x, y, z)) @ Matrix.Rotation(rad(rz), 4, "Z")
        if mat is not None:
            self.T = self.T @ mat
        if e != 1.0:
            self.T = self.T @ Matrix.Scale(e, 4)
        try:
            yield self
        finally:
            self.T = avant

    def j(self, a):
        return self.r.uniform(-a, a)

    def n(self, a, bas=4):
        """Nombre de côtés, réduit avec la distance."""
        return a if not self.lod else max(bas, int(a * (0.5 if self.lod == 1 else 0.34)))

    # --- manifeste -------------------------------------------------------------------------
    def col(self, c, t, rz=0.0, pente=0.0):
        """Boîte de collision : centre, taille, rotation Z et pente (autour de X local) en degrés."""
        if self.lod:
            return
        p = self.T @ V(c)
        a = math.degrees(self.T.to_euler().z)
        self.info["collisions"].append([round(q, 2) for q in (*p, *t, (rz + a) % 360, pente)])

    def rampe(self, a, b, larg, ep=1.0):
        """Rampe de collision dont le dessus passe par a (bas) et b (haut)."""
        a, b = V(a), V(b)
        d = b - a
        rz, pe = math.atan2(-d.x, d.y), math.atan2(d.z, math.hypot(d.x, d.y))
        n = Matrix.Rotation(rz, 3, "Z") @ Matrix.Rotation(pe, 3, "X") @ V((0, 0, 1))
        self.col((a + b) / 2 - n * ep / 2, (larg, d.length, ep), math.degrees(rz), math.degrees(pe))

    def point(self, genre, x, y, z=0.0, rz=0.0, **plus):
        if self.lod:
            return
        p = self.T @ V((x, y, z))
        a = math.degrees(self.T.to_euler().z)
        self.info["points"].append(dict(genre=genre, pos=[round(q, 2) for q in p], rz=round((rz + a) % 360, 1), **plus))

    def ouverture(self, x, y, z, larg, haut, rz=0.0, nom="entree"):
        if self.lod:
            return
        p = self.T @ V((x, y, z))
        self.info.setdefault("porte", []).append(dict(nom=nom, pos=[round(q, 2) for q in p], largeur=larg, hauteur=haut,
                                                      rz=round((rz + math.degrees(self.T.to_euler().z)) % 360, 1)))

    # --- formes ----------------------------------------------------------------------------
    def v(self, k, p):
        return self.bm(k).verts.new(self.T @ V(p))

    def faces(self, k, pts, faces):
        vs = [self.v(k, p) for p in pts]
        bm = self.bm(k)
        for f in faces:
            try:
                bm.faces.new([vs[i] for i in f])
            except ValueError:
                pass

    def hexa(self, k, b, h):
        """8 coins : 4 dessous et 4 dessus, dans le même ordre."""
        self.faces(k, list(b) + list(h), [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)])

    def bloc(self, k, c, t, rot=(0, 0, 0), ch=0.0, haut=1.0, haut_y=None):
        """Boîte centrée, arêtes chanfreinées (ch), dessus réduit (haut). rot en degrés (x, y, z)."""
        M = Matrix.Translation(c) @ Matrix.Rotation(rad(rot[2]), 4, "Z") @ Matrix.Rotation(rad(rot[1]), 4, "Y") @ Matrix.Rotation(rad(rot[0]), 4, "X")
        x, y, z = t[0] / 2, t[1] / 2, t[2] / 2
        hy = haut if haut_y is None else haut_y
        if ch < ECO.get(self.nom, 1e-6) or self.lod:   # modèles lourds : les petits chanfreins sautent
            b = [M @ V(p) for p in ((-x, -y, -z), (x, -y, -z), (x, y, -z), (-x, y, -z))]
            h = [M @ V(p) for p in ((-x * haut, -y * hy, z), (x * haut, -y * hy, z), (x * haut, y * hy, z), (-x * haut, y * hy, z))]
            return self.hexa(k, b, h)
        ch = min(ch, min(t) * 0.4)
        idx, pts = {}, []
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    f, g = (haut, hy) if sz > 0 else (1, 1)
                    for a in range(3):
                        p = V((sx * (x * f - (ch if a != 0 else 0)), sy * (y * g - (ch if a != 1 else 0)), sz * (z - (ch if a != 2 else 0))))
                        idx[sx, sy, sz, a] = len(pts)
                        pts.append(M @ p)
        F, I = [], idx
        for s in (-1, 1):
            F.append([I[s, a, b, 0] for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
            F.append([I[a, s, b, 1] for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
            F.append([I[a, b, s, 2] for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
            for u in (-1, 1):
                F.append([I[s, u, -1, 0], I[s, u, 1, 0], I[s, u, 1, 1], I[s, u, -1, 1]])
                F.append([I[s, -1, u, 0], I[s, 1, u, 0], I[s, 1, u, 2], I[s, -1, u, 2]])
                F.append([I[-1, s, u, 1], I[1, s, u, 1], I[1, s, u, 2], I[-1, s, u, 2]])
                for w in (-1, 1):
                    F.append([I[s, u, w, 0], I[s, u, w, 1], I[s, u, w, 2]])
        self.faces(k, pts, F)

    def poutre(self, k, a, b, l, h=None, ch=0.0, roulis=0.0):
        """Poutre de a vers b, section l x h."""
        a, b = V(a), V(b)
        d = b - a
        if d.length < 1e-4:
            return
        q = d.to_track_quat("Y", "Z").to_matrix().to_4x4()
        M = Matrix.Translation((a + b) / 2) @ q @ Matrix.Rotation(roulis, 4, "Y")
        with self.at(mat=M):
            self.bloc(k, (0, 0, 0), (l, d.length, h or l), ch=ch)

    def prisme(self, k, pts, z0, z1, dt=(0, 0), e=1.0, ztop=None, fond=False):
        """Prisme vertical ; le dessus peut être décalé (dt), réduit (e) et avoir une hauteur par sommet (ztop)."""
        n = len(pts)
        cx, cy = sum(p[0] for p in pts) / n, sum(p[1] for p in pts) / n
        z0s = z0 if isinstance(z0, (list, tuple)) else [z0] * n
        zt = ztop or [z1] * n
        b = [(p[0], p[1], z) for p, z in zip(pts, z0s)]
        h = [(cx + (p[0] - cx) * e + dt[0], cy + (p[1] - cy) * e + dt[1], z) for p, z in zip(pts, zt)]
        F = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)] + [tuple(range(n, 2 * n))]
        if fond:
            F.append(tuple(range(n - 1, -1, -1)))
        self.faces(k, b + h, F)

    def orgue(self, k, x, y, z0, z1, r, n=6, seg=1, pente=0.3, dt=(0, 0), k2=None, ang=None):
        """Colonne de basalte : fûts empilés légèrement tournés, tête cassée en biais."""
        g = self.r
        a0 = g.uniform(0, TAU) if ang is None else ang
        cot = [(math.cos(a0 + TAU * i / n) * r * g.uniform(0.9, 1.1), math.sin(a0 + TAU * i / n) * r * g.uniform(0.9, 1.1)) for i in range(n)]
        if self.lod:
            seg = 1
        cz = [z0] + sorted(z0 + (z1 - z0) * (i + g.uniform(-0.3, 0.3)) / seg for i in range(1, seg)) + [z1]
        pa = g.uniform(0, TAU)
        for i in range(seg):
            f0, f1 = (cz[i] - z0) / (z1 - z0), (cz[i + 1] - z0) / (z1 - z0)
            q = g.uniform(0.95, 1.05) if seg > 1 else 1
            ox, oy = x + dt[0] * f0 + (self.j(0.05) * r if seg > 1 else 0), y + dt[1] * f0 + (self.j(0.05) * r if seg > 1 else 0)
            pts = [(ox + cx * q, oy + cy * q) for cx, cy in cot]
            zt = None
            if i == seg - 1:
                zt = [z1 + pente * (cx * math.cos(pa) + cy * math.sin(pa)) for cx, cy in cot]
            kk = k2 if (k2 and g.random() < 0.3) else k
            self.prisme(kk, pts, cz[i] - (0.02 if i else 0), cz[i + 1], (dt[0] * (f1 - f0), dt[1] * (f1 - f0)), 0.985, zt)

    def tour(self, k, prof, n=16, c=(0, 0, 0), mat=None, module=None, bouchons=True):
        """Révolution [(rayon, z)]."""
        M = self.T @ Matrix.Translation(c) @ (mat or Matrix())
        D.tour(self, k, prof, self.n(n), M, module, bouchons)

    def tube(self, k, pts, r, n=8):
        if self.lod and len(pts) > 6:
            pts = pts[::2] + ([pts[-1]] if len(pts) % 2 == 0 else [])
        D.tube(self, k, pts, r, self.n(n, 3), self.T)

    def cyl(self, k, a, b, r, n=10, r2=None):
        r2 = r if r2 is None else r2
        D.tube(self, k, [a, b], lambda t: r + (r2 - r) * t, self.n(n), self.T)

    def moulure(self, k, prof, chemin, ferme=False, haut=(0, 0, 1)):
        D.moulure(self, k, prof, chemin, ferme, self.T, haut)

    def grille(self, k, f, nu, nv, ferme=False):
        if self.lod:
            nu, nv = max(2, nu // 2), max(1, nv // 2)
        D.grille(self, k, f, nu, nv, self.T, ferme)

    def nappe(self, k, f, nu, nv, sens):
        """Feuille simple dont la face regarde du côté de sens(u, v) (vecteur du repère local)."""
        if self.lod:
            nu, nv = max(2, nu // 2), max(1, nv // 2)
        bm = self.bm(k)
        fixe = bm.faces.layers.int.get("fixe") or bm.faces.layers.int.new("fixe")
        g = [[self.v(k, f(i / nu, j / nv)) for i in range(nu + 1)] for j in range(nv + 1)]
        R3 = self.T.to_3x3()
        for j in range(nv):
            for i in range(nu):
                Q = [g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]]
                n = (Q[2].co - Q[0].co).cross(Q[3].co - Q[1].co)
                q = bm.faces.new(Q if n.dot(R3 @ V(sens((i + .5) / nu, (j + .5) / nv))) >= 0 else Q[::-1])
                q[fixe] = 1

    def rivet(self, k, p, d=(0, -1, 0), r=0.22, n=5):
        if self.lod:
            return
        d = V(d).normalized()
        a = d.orthogonal().normalized()
        b = d.cross(a)
        p = V(p)
        pts = [p + (a * math.cos(TAU * i / n) + b * math.sin(TAU * i / n)) * r for i in range(n)]
        pts += [p + d * r * 0.6 + (a * math.cos(TAU * i / n) + b * math.sin(TAU * i / n)) * r * 0.55 for i in range(n)]
        self.faces(k, pts, [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)] + [tuple(range(n, 2 * n))])

    def roc(self, k, c, t, nb=12, graine=None, plat=False):
        """Rocher anguleux : enveloppe convexe de points tirés au hasard. t = demi-tailles."""
        g = self.r if graine is None else random.Random(graine)
        b2 = bmesh.new()
        for i in range(nb if self.lod < 2 else 7):
            d = V((g.gauss(0, 1), g.gauss(0, 1), g.gauss(0, 1))).normalized() * g.uniform(0.82, 1.1)
            z = d.z * t[2]
            if plat:
                z = max(z, -0.2 * t[2])
            b2.verts.new((d.x * t[0], d.y * t[1], z))
        bmesh.ops.convex_hull(b2, input=b2.verts)
        for v in [v for v in b2.verts if not v.link_faces]:
            b2.verts.remove(v)
        D.verser(self, k, b2, self.T @ Matrix.Translation(c))

    def planches(self, k, o, u, w, lu, lw, n, ep=0.35, jeu=0.06, rel=0.12, bout=0.25, u_len=True):
        """n planches côte à côte le long de u, longues de lw selon w, épaisses de ep vers u x w... (face visible)."""
        o, u, w = V(o), V(u).normalized(), V(w).normalized()
        nr = u.cross(w)
        if self.lod:
            n = max(1, n // (3 if self.lod == 1 else 9))
        pas = lu / n
        for i in range(n):
            a, b = i * pas + jeu / 2, (i + 1) * pas - jeu / 2
            e = ep + self.j(rel) * ep
            b0, b1 = self.r.uniform(0, bout) if bout else 0, self.r.uniform(0, bout) if bout else 0
            p = [o + u * a + w * b0, o + u * b + w * b0, o + u * b + w * (lw - b1), o + u * a + w * (lw - b1)]
            self.hexa(k, p, [q + nr * e for q in p])

    def ecailles(self, k, P, nu, nv, ep=0.35, sous=None, ep_sous=0.6, recouvre=0.55, desordre=0.05, pointe=1.0):
        """Toit en écailles lourdes sur la surface P(u, v) : u le long de l'égout, v de l'égout au faîte."""
        if self.lod:
            f = 0.5 if self.lod == 1 else 0.28
            nu, nv = max(2, round(nu * f)), max(2, round(nv * f))
        P2 = lambda u, v: V(P(max(0, min(1, u)), max(0, min(1, v))))  # noqa: E731

        def nor(u, v):
            u, v = max(0.02, min(0.98, u)), max(0.02, min(0.98, v))
            a = P2(u + 0.01, v) - P2(u - 0.01, v)
            b = P2(u, v + 0.01) - P2(u, v - 0.01)
            n = a.cross(b)
            n.normalize()
            return n if n.z >= 0 else -n
        for j in range(nv):
            for i in range(-1 if j % 2 else 0, nu):
                u0, u1 = (i + (0.5 if j % 2 else 0)) / nu, (i + 1 + (0.5 if j % 2 else 0)) / nu
                u0, u1 = max(0, u0), min(1, u1)
                if u1 - u0 < 0.2 / nu:
                    continue
                jj = self.j(desordre)
                va, vb = (j + jj) / nv, min(1.0, (j + 1 + recouvre) / nv)
                um, vm = (u0 + u1) / 2, va + (vb - va) * 0.34
                e = ep * (1 + self.j(0.3))
                N = nor(um, vm)
                g = (u1 - u0) * 0.03
                a, c = P2(u0 + g, vb) + N * 0.05, P2(u1 - g, vb) + N * 0.05
                bb = (a + c) / 2 + N * ep * 0.35
                fl, dl = P2(u0 + g, vm) + N * e, P2(u1 - g, vm) + N * e
                va2 = va + (vm - va) * (1 - pointe)
                pt = P2(um, va2) + N * e * 1.05 + (V((0, 0, 0)) if va2 > 0 else (P2(um, 0) - P2(um, 0.03)) * (0.9 / max(1, nv) * 10))
                gm = P2(um, vm) + N * e * 1.75
                bas = [q - N * (e + 0.12) for q in (a, fl, pt, dl, c)]
                pts = [a, bb, c, dl, pt, fl, gm] + bas
                self.faces(k, pts, [(0, 5, 6, 1), (5, 4, 6), (1, 6, 3, 2), (6, 4, 3), (0, 7, 8, 5), (5, 8, 9, 4), (4, 9, 10, 3), (3, 10, 11, 2)])
        # sous-face (planches vues d'en dessous) et corps du toit
        m = max(4, nu // 3)
        s = sous or k
        self.dalle(k, s, P2, nor, ep_sous, m, 5)

    def dalle(self, k, s, P2, nor, ep, nu, nv):
        """Corps d'un toit : dessus en k, dessous et chants en s, chaque feuille tournée vers le dehors."""
        self.nappe(k, P2, nu, nv, nor)
        self.nappe(s, lambda u, v: P2(u, v) - nor(u, v) * ep, nu, nv, lambda u, v: -nor(u, v))
        for w0 in (0, 1):
            e = 1 - .02 if w0 else .02
            self.nappe(s, lambda u, t: P2(u, w0) - nor(u, w0) * ep * (1 - t), nu, 1, lambda u, t: (P2(u, w0) - P2(u, e)))
            self.nappe(s, lambda v, t: P2(w0, v) - nor(w0, v) * ep * (1 - t), nv, 1, lambda v, t: (P2(w0, v) - P2(e, v)))

    def drap(self, k, a, b, h, onde=0.35, nb=3, nu=10, nv=4, ep=0.14, effile=0.0, pli=None, creux=0.4):
        """Linge ou cuir pendu entre a et b, hauteur h ; bas ondulé et irrégulier."""
        a, b = V(a), V(b)
        d = (b - a)
        n = d.cross(V((0, 0, 1))).normalized()
        ph = self.r.uniform(0, TAU)
        bas = [self.r.uniform(0.86, 1.05) for _ in range(nu + 1)]

        def f(u, v, s):
            uu = 0.5 + (u - 0.5) * (1 - effile * v)
            z = -h * v * (bas[min(nu, int(u * nu + 0.5))] if v > 0 else 1) - creux * math.sin(math.pi * u) * (1 - v)
            return a + d * uu + V((0, 0, z)) + n * (math.sin(u * nb * TAU + ph) * onde * (0.35 + 0.65 * v) + s * ep / 2)
        self.grille(k, lambda u, v: f(u, 1 - v, 1), nu, nv)
        self.grille(k, lambda u, v: f(1 - u, 1 - v, -1), nu, nv)
        self.grille(k, lambda u, t: f(u, 1, 1 - 2 * t), nu, 1)
        for uu in (0, 1):
            self.grille(k, lambda v, t: f(uu, v, 1 - 2 * t), nv, 1)

    def flamme(self, k, c, h, r, nb=5):
        """Langues de feu torsadées (le moteur ajoute les particules)."""
        c = V(c)
        for i in range(nb if self.lod < 2 else 1):
            a = TAU * i / max(1, nb - 1) + self.j(0.4)
            q = 0 if i == 0 else r * self.r.uniform(0.4, 0.75)
            hh = h * (1 if i == 0 else self.r.uniform(0.45, 0.8))
            rr = r * (0.62 if i == 0 else self.r.uniform(0.3, 0.42))
            b = c + V((math.cos(a) * q, math.sin(a) * q, 0))
            ph, amp = self.r.uniform(0, TAU), rr * 0.55
            pts = [b + V((math.cos(ph + t * 4) * amp * t, math.sin(ph + t * 4) * amp * t, hh * t)) for t in (0, 0.12, 0.3, 0.5, 0.7, 0.86, 1)]
            self.tube(k, pts, lambda t: max(0.015, rr * (0.55 + 1.8 * t) * (1 - t) ** 1.1), 7)

    def lanterne(self, x, y, z, s=1.0, metal="Trim", bouton=True):
        """Lanterne à cage, z = haut de l'anneau de suspension."""
        with self.at(x, y, z, e=s):
            if not self.lod:
                self.tube(metal, [(0.3 * math.cos(t), 0, -0.3 + 0.3 * math.sin(t)) for t in [TAU * i / 8 for i in range(9)]], 0.06, 4)
            self.tour(metal, [(0.12, -0.6), (0.95, -1.15), (1.02, -1.3), (0.8, -1.35)][::-1], 6)
            self.tour("Glow", [(0.3, -2.75), (0.55, -2.2), (0.42, -1.5), (0.1, -1.3)], 6)
            self.tour(metal, [(0.5, -3.15), (0.9, -3.0), (0.9, -2.8), (0.3, -2.72)], 6)
            if not self.lod:
                for i in range(6):
                    a = TAU * i / 6
                    self.poutre(metal, (0.82 * math.cos(a), 0.82 * math.sin(a), -2.85), (0.82 * math.cos(a), 0.82 * math.sin(a), -1.3), 0.12)

    def chaine(self, k, a, b, mou=0.0, pas=0.9, r=0.1):
        a, b = V(a), V(b)
        n = max(2, int((b - a).length / pas))
        P = [a.lerp(b, i / n) - V((0, 0, 4 * mou * (i / n) * (1 - i / n))) for i in range(n + 1)]
        if self.lod:
            return self.tube(k, P[:: max(1, n // 3)] if n > 4 else [P[0], P[-1]], r * 1.6, 3)
        for i in range(n):
            d = (P[i + 1] - P[i])
            s = d.orthogonal().normalized()
            if i % 2:
                s = d.normalized().cross(s)
            c, l = (P[i] + P[i + 1]) / 2, d * 0.68
            w = s * r * 2.6
            self.tube(k, [c - l + w * .4, c - l * .4 + w, c + l * .4 + w, c + l + w * .4, c + l - w * .4, c + l * .4 - w, c - l * .4 - w, c - l - w * .4, c - l + w * .4], r, 3)

    # --- fin -------------------------------------------------------------------------------
    def tris(self):
        return {k: sum(len(f.verts) - 2 for f in b.faces) for k, b in self.parts.items() if b.faces}


# --------------------------------------------------------------------------------------------
# Matières d'aperçu
# --------------------------------------------------------------------------------------------

def matiere(style, k, force=5.0):
    nom = f"{style}_{k}"
    mat = bpy.data.materials.get(nom)
    if mat:
        return mat
    rgb, roblox, tex = STYLES[style][k]
    mat = bpy.data.materials.new(nom)
    mat.use_nodes = True
    n, li = mat.node_tree.nodes, mat.node_tree.links
    b = n["Principled BSDF"]
    col = tuple(srgb_to_linear(c / 255) for c in rgb) + (1,)
    b.inputs["Base Color"].default_value = col
    b.inputs["Roughness"].default_value = 0.8
    if k == "Glow":
        b.inputs["Emission Color"].default_value = col
        b.inputs["Emission Strength"].default_value = force
        return mat
    if tex and os.path.exists(os.path.join(TEX, f"{tex}_couleur.png")):
        import commun
        commun._texturer(mat, b, tex, col)
        if tex == "marbre_noir":
            for l in list(li):
                if l.to_socket == b.inputs["Base Color"]:
                    pass
        return mat
    # basalte et roche : grain, taches larges et fissures
    co = n.new("ShaderNodeTexCoord")
    g1, g2 = n.new("ShaderNodeTexNoise"), n.new("ShaderNodeTexNoise")
    g1.inputs["Scale"].default_value, g1.inputs["Detail"].default_value = 0.16, 3
    g2.inputs["Scale"].default_value, g2.inputs["Detail"].default_value = 1.6, 4
    add = n.new("ShaderNodeMath")
    add.operation = "MULTIPLY_ADD"
    add.inputs[1].default_value, add.inputs[2].default_value = 0.6, 0.12
    r = n.new("ShaderNodeValToRGB")
    e = r.color_ramp.elements
    e[0].position, e[1].position = 0.3, 0.75
    e[0].color = tuple(c * 0.5 for c in col[:3]) + (1,)
    e[1].color = tuple(min(1, c * 1.45) for c in col[:3]) + (1,)
    for g in (g1, g2):
        li.new(co.outputs["Object"], g.inputs["Vector"])
    li.new(g1.outputs["Fac"], add.inputs[0])
    mx = n.new("ShaderNodeMath")
    mx.operation = "MULTIPLY_ADD"
    mx.inputs[1].default_value = 0.4
    li.new(g2.outputs["Fac"], mx.inputs[0])
    li.new(add.outputs[0], mx.inputs[2])
    li.new(mx.outputs[0], r.inputs["Fac"])
    li.new(r.outputs["Color"], b.inputs["Base Color"])
    bo = n.new("ShaderNodeBump")
    bo.inputs["Strength"].default_value, bo.inputs["Distance"].default_value = 0.5, 0.35
    li.new(g2.outputs["Fac"], bo.inputs["Height"])
    li.new(bo.outputs["Normal"], b.inputs["Normal"])
    return mat


# --------------------------------------------------------------------------------------------
# Construction, exports
# --------------------------------------------------------------------------------------------

def objets(m, nom, mats=True):
    """Crée l'objet racine et ses pièces. Rend (racine, {pièce: triangles})."""
    racine = bpy.data.objects.new(nom, None)
    bpy.context.scene.collection.objects.link(racine)
    tr = {}
    for k in sorted(m.parts):
        bm = m.parts[k]
        if not bm.faces:
            bm.free()
            continue
        if "sous_sol" not in m.info:   # rien ne dépasse sous la base : rochers et talus sont coupés à z = 0
            for v in bm.verts:
                v.co.z = max(0.0, v.co.z)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0004)
        fixe = bm.faces.layers.int.get("fixe")
        bmesh.ops.recalc_face_normals(bm, faces=[f for f in bm.faces if not (fixe and f[fixe])])
        bmesh.ops.triangulate(bm, faces=bm.faces)
        bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=0.0004)
        bmesh.ops.triangulate(bm, faces=bm.faces)
        me = bpy.data.meshes.new(k)
        bm.to_mesh(me)
        bm.free()
        me.validate()
        me.shade_smooth()
        me.set_sharp_from_angle(angle=rad(34))
        o = bpy.data.objects.new(k, me)
        if mats:
            me.materials.append(matiere(m.style, k))
        o.parent = racine
        bpy.context.scene.collection.objects.link(o)
        tr[k] = len(me.polygons)
    m.parts = {}
    return racine, tr


def regarder(racine, interieur=False, grille=96):
    """Lance des rayons comme les verrait un joueur (Roblox ne dessine pas l'envers des faces).
    Rend (triangles, vus de face, vus de dos), un compte par triangle ; triangles = [(objet, indice)]."""
    P, T, ou, lueur = [], [], [], []
    for o in racine.children:
        base = len(P)
        P += [v.co[:] for v in o.data.vertices]
        for f in o.data.polygons:
            T.append([base + i for i in f.vertices])
            ou.append((o, f.index))
            lueur.append(o.data.name.startswith("Glow"))
    arbre = BVHTree.FromPolygons(P, T, epsilon=0.0)
    face, dos = np.zeros(len(T), int), np.zeros(len(T), int)
    A = np.array(P)
    bas, haut = A.min(0), A.max(0)
    c, t = (bas + haut) / 2, haut - bas
    R = np.linalg.norm(t) / 2 + 1

    def tirer(o, d, noter=True):
        for _ in range(6):   # une lueur n'arrête pas le regard : on contrôle aussi ce qu'il y a derrière
            q, n, i, _d = arbre.ray_cast(o, d)
            if i is None:
                return 0
            e = n.dot(d) > .001
            if noter:
                (dos if e else face)[i] += 1
            if not lueur[i]:
                return -1 if e else 1
            o = q + d * .01
        return 0
    if not interieur:
        dirs = [(math.cos(k * TAU / 16 + .03), math.sin(k * TAU / 16 + .03), -.12) for k in range(16)]
        dirs += [(math.cos(k * TAU / 8 + .4), math.sin(k * TAU / 8 + .4), -1.0) for k in range(8)] + [(.02, .01, -1)]
        for d in dirs:
            d = V(d).normalized()
            u = d.cross(V((0, 0, 1))).normalized()
            w = u.cross(d)
            eu, ew = (sum(abs(x[i]) * t[i] / 2 for i in range(3)) for x in (u, w))
            for a in np.linspace(-eu, eu, grille):
                for b in np.linspace(-ew, ew, grille):
                    tirer(V(c) - d * R * 1.2 + u * a + w * b, d)
        r0 = math.hypot(t[0], t[1]) / 2 + 6
        yeux = [V((c[0] + r0 * math.cos(k * TAU / 16 + .2), c[1] + r0 * math.sin(k * TAU / 16 + .2), bas[2] + 5)) for k in range(16)]
        for o in yeux:
            v = V((c[0], c[1], o.z)) - o
            l = v.cross(V((0, 0, 1))).normalized()
            for a in np.linspace(-r0, r0, 60):
                for h in np.linspace(bas[2] + .6, haut[2], 60):
                    q = V((c[0], c[1], h)) + l * a - o
                    tirer(o, q.normalized())
    else:   # dedans : des yeux répartis dans les pièces, sauf ceux qui tombent dans un volume plein
        n = 1500
        D_ = [V((math.cos(i * 2.39996) * math.sqrt(1 - z * z), math.sin(i * 2.39996) * math.sqrt(1 - z * z), z)) for i in range(n) for z in (1 - 2 * (i + .5) / n,)]
        for i in range(1, 7):
            for j in range(1, 7):
                for z in np.arange(bas[2] + 6.6, haut[2], 7):
                    o = V((bas[0] + t[0] * i / 7, bas[1] + t[1] * j / 7, z))
                    e = [tirer(o, d, False) for d in D_[::25]]
                    if e.count(-1) < .12 * len(e):
                        for d in D_:
                            tirer(o, d)
    return ou, face, dos


def reparer(racine, interieur=False):
    """Retourne les faces vues seulement de dos, double celles qui se voient des deux côtés."""
    ou, face, dos = regarder(racine, interieur)
    faits = [0, 0]
    for o in racine.children:
        I = [(i, face[g], dos[g]) for g, (q, i) in enumerate(ou) if q is o and dos[g]]
        if not I:
            continue
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bm.faces.ensure_lookup_table()
        anciennes = list(bm.faces)
        for i, a, b in I:
            f = anciennes[i]
            if a:
                g = bm.faces.new([bm.verts.new(v.co - f.normal * .03) for v in reversed(f.verts)])   # une vraie petite épaisseur
                g.smooth, g.material_index = f.smooth, f.material_index
                faits[1] += 1
            else:
                f.normal_flip()
                faits[0] += 1
        bm.to_mesh(o.data)
        bm.free()
        o.data.set_sharp_from_angle(angle=rad(34))
    return {o.data.name.split(".")[0]: len(o.data.polygons) for o in racine.children}, faits


def alleger(racine, tr, cible):
    """Version lointaine : on retire d'abord les morceaux qu'on ne voit presque pas, puis on simplifie s'il le faut."""
    total = sum(tr.values())
    if total <= cible:
        return tr
    ou, face, dos = regarder(racine, grille=64)
    vu = face + dos
    debut, morceaux = 0, []
    for o in racine.children:
        n = len(o.data.polygons)
        pere = list(range(len(o.data.vertices)))

        def chef(i):
            while pere[i] != i:
                pere[i] = pere[pere[i]]
                i = pere[i]
            return i
        for f in o.data.polygons:
            a = chef(f.vertices[0])
            for v in f.vertices[1:]:
                pere[chef(v)] = a
        g = {}
        for f in o.data.polygons:
            g.setdefault(chef(f.vertices[0]), []).append(f.index)
        for F in g.values():
            morceaux.append((sum(vu[debut + i] for i in F) / len(F) ** .5, o, F, sum(vu[debut + i] for i in F)))
        debut += n
    morceaux.sort(key=lambda q: q[0])
    perdu, limite, out = 0, .07 * vu.sum(), {}
    for _, o, F, w in morceaux:
        if total <= cible or perdu + w > limite:
            break
        out.setdefault(o.name, set()).update(F)
        perdu += w
        total -= len(F)
    for o in list(racine.children):
        if o.name in out:
            bm = bmesh.new()
            bm.from_mesh(o.data)
            bm.faces.ensure_lookup_table()
            bmesh.ops.delete(bm, geom=[bm.faces[i] for i in out[o.name]], context="FACES")
            bm.to_mesh(o.data)
            bm.free()
        if not o.data.polygons:
            bpy.data.objects.remove(o)
            continue
        if total > cible * 1.1:
            md = o.modifiers.new("d", "DECIMATE")
            md.ratio = max(.05, cible / total)
            bpy.context.view_layer.objects.active = o
            bpy.ops.object.modifier_apply(modifier="d")
            o.data.validate()
    return {o.data.name.split(".")[0]: len(o.data.polygons) for o in racine.children}


def etendue(racine):
    bpy.context.view_layer.update()
    P = [o.matrix_world @ V(c) for o in racine.children for c in o.bound_box]
    return [min(p[i] for p in P) for i in range(3)], [max(p[i] for p in P) for i in range(3)]


def glb(racine, chemin):
    # les noms doivent être exacts dans le fichier : on les libère d'abord
    for o in racine.children:
        k = o.data.name.split(".")[0]
        o.data.name, o.name = k, k
        for mt in o.data.materials:
            mt.name = mt.name.split(".")[0]
    bpy.ops.object.select_all(action="DESELECT")
    racine.select_set(True)
    for o in racine.children:
        o.select_set(True)
    bpy.context.view_layer.update()
    bpy.ops.export_scene.gltf(filepath=chemin, export_format="GLB", use_selection=True, export_yup=True, export_texcoords=False,
                              export_animations=False, export_image_format="NONE", export_materials="NONE")


# modèles trop lourds : seuil de chanfrein sous lequel on fait une boîte simple
ECO = {"brasillon_maison_jumelle": .16, "brasillon_maison_canal": .19, "brasillon_maison_forgeron": .06, "brasillon_forge_kolven": .22, "brasillon_forge_kolven_interieur": .1,
       "brasillon_halle_enclumes": .1, "cruxmont_fonderie_oda": .1}


def fabriquer(d, lod=0, suffixe=""):
    fn = d["interieur"] if suffixe == "_interieur" else d["fn"]
    m = Mo(d["nom"] + suffixe, d["style"], lod)
    fn(m)
    return m


def manifeste(entrees):
    chemin = os.path.join(OUT, "manifeste.json")
    vieux = {}
    if os.path.exists(chemin):
        with open(chemin, encoding="utf-8") as f:
            vieux = {e["nom"]: e for e in json.load(f)["modeles"]}
    vieux.update({e["nom"]: e for e in entrees})
    ordre = list(MODELES)
    mods = [e for n, e in vieux.items()]
    mods.sort(key=lambda e: ordre.index(e["nom"]) if e["nom"] in ordre else 999)
    data = {
        "domaine": "braise_cruxmont",
        "unite": "1 unité = 1 stud, origine au centre de la base (z = 0), Z haut, façade vers -Y (GLB : Y haut, façade vers +Z). "
                 "Toutes les positions ci-dessous sont en (x, y, z) Blender ; en Roblox : (x, z, -y).",
        "collisions": "[cx, cy, cz, tx, ty, tz, rz, pente] : centre, taille, rotation autour de Z puis pente autour de X local, en degrés",
        "interieur": "`interieur` : second GLB à poser au même endroit, à charger seulement de près",
        "pieces": ROLES,
        "styles": {s: {k: {"couleur": list(c), "matiere": mt, "variante": f"RF_{t}" if t else None} for k, (c, mt, t) in p.items()} for s, p in STYLES.items()},
        "modeles": mods,
    }
    with open(chemin, "w", encoding="utf-8", newline="\n") as f:
        json.dump(data, f, ensure_ascii=False, indent=1)


def entree(d, tr, mn, mx, m, fichier):
    return {"nom": d["nom"], "fichier": fichier, "style": d["style"], "lot": d["lot"], "categorie": d["categorie"], "unique": d["unique"],
            "triangles": {**tr, "total": sum(tr.values())}, "taille": [round(b - a, 1) for a, b in zip(mn, mx)],
            "emprise": {"min": [round(v, 1) for v in mn], "max": [round(v, 1) for v in mx]},
            "couleurs_defaut": {k: list(STYLES[d["style"]][k][0]) for k in tr}, "biomes": BIOMES[d["style"]],
            "notes": d["notes"], **{k: v for k, v in m.info.items() if v}}


def budget(nom, tr, lim):
    if len(tr) > PIECES_MAX or max(tr.values()) > TRI_PIECE or sum(tr.values()) > lim:
        print(f"!!! HORS BUDGET {nom} : {len(tr)} pièces, {sum(tr.values())} triangles, {tr}", flush=True)


def exporter(noms):
    os.makedirs(OUT, exist_ok=True)
    res = []
    for nom in noms:
        d, t0 = MODELES[nom], time.time()
        reset()
        m = fabriquer(d)
        rac, tr = objets(m, nom)
        tr, fait = reparer(rac)
        tot = sum(tr.values())
        lim = TRI_UNIQUE if d["unique"] else TRI_COURANT
        budget(nom, tr, lim)
        mn, mx = etendue(rac)
        if mn[2] < -1.5 and "sous_sol" not in m.info or mn[2] > 0.3:
            print(f"!!! BASE {nom} : z = {mn[2]:.2f}", flush=True)
        glb(rac, os.path.join(OUT, nom + ".glb"))
        e = entree(d, tr, mn, mx, m, nom + ".glb")
        if d["interieur"]:
            reset()
            mi = fabriquer(d, suffixe="_interieur")
            ri, ti = objets(mi, nom + "_interieur")
            ti, fait_i = reparer(ri, True)
            budget(nom + "_interieur", ti, TRI_UNIQUE if d["unique"] else TRI_COURANT)
            glb(ri, os.path.join(OUT, nom + "_interieur.glb"))
            e["interieur"] = {"fichier": nom + "_interieur.glb", "triangles": {**ti, "total": sum(ti.values())}}
            for c in ("collisions", "points"):
                e[c] = e.get(c, []) + mi.info[c]
        if d["lod"]:
            for niv, part, cle in ((1, 0.30, "lod_fichier"), (2, 0.05, "lod2_fichier")):
                if niv == 2 and not d["lod2"]:
                    continue
                reset()
                rl, tl = objets(fabriquer(d, niv), nom)
                tl = alleger(rl, tl, max(60, part * tot))
                tl, _ = reparer(rl)
                f = f"{nom}_LOD{niv}.glb"
                glb(rl, os.path.join(OUT, f))
                e[cle], e[f"triangles_lod{niv}"] = f, {**tl, "total": sum(tl.values())}
        res.append(e)
        ko = os.path.getsize(os.path.join(OUT, nom + ".glb")) // 1024
        print(f"{nom:34s} {tot:6d} tris {tr} lod {e.get('triangles_lod1', {}).get('total')}/{e.get('triangles_lod2', {}).get('total')} faces {fait} int {e.get('interieur', {}).get('triangles', {}).get('total')} "
              f"taille {e['taille']} {ko} Ko {time.time() - t0:.1f}s", flush=True)
        manifeste(res)
    return res


# --------------------------------------------------------------------------------------------
# Scènes et rendus
# --------------------------------------------------------------------------------------------

def figure(x, y, z=0.0, rz=0.0):
    """Silhouette d'échelle (5 studs de haut), dans les aperçus seulement."""
    if bpy.data.materials.get("figure") is None:
        mt = bpy.data.materials.new("figure")
        mt.use_nodes = True
        mt.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.8, 0.62, 0.42, 1)
    b = bmesh.new()
    for c, t in (((0, 0, 3), (2, 1, 2)), ((-.5, 0, 1), (.95, 1, 2)), ((.5, 0, 1), (.95, 1, 2)), ((-1.5, 0, 3), (.95, 1, 2)), ((1.5, 0, 3), (.95, 1, 2)), ((0, 0, 4.6), (1.2, 1.1, 1.2))):
        bmesh.ops.create_cube(b, size=1, matrix=Matrix.Translation(c) @ Matrix.Diagonal((*t, 1)))
    me = bpy.data.meshes.new("figure")
    b.to_mesh(me)
    b.free()
    me.materials.append(bpy.data.materials["figure"])
    o = bpy.data.objects.new("figure", me)
    o.location, o.rotation_euler = (x, y, z), (0, 0, rad(rz))
    bpy.context.scene.collection.objects.link(o)


def relire(nom, x=0.0, y=0.0, z=0.0, rz=0.0, e=1.0, interieur=False, lod=0, _cache={}):
    """Pose dans la scène le GLB réellement exporté (ce qu'on voit est ce qu'on livre)."""
    style = MODELES[nom]["style"]
    f = nom + ("_interieur" if interieur else f"_LOD{lod}" if lod else "") + ".glb"
    cle = "RF:" + f
    meshes = [me for me in bpy.data.meshes if me.get("rf") == cle]
    if not meshes:
        avant = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(OUT, f))
        for o in set(bpy.data.objects) - avant:
            if o.type == "MESH":
                k = o.name.split(".")[0]
                o.data.materials.clear()
                o.data.materials.append(matiere(style, k))
                o.data["rf"] = cle
                bpy.context.view_layer.update()
                o.data.transform(o.matrix_world)
                meshes.append(o.data)
        for o in set(bpy.data.objects) - avant:
            bpy.data.objects.remove(o)
    M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(rad(rz), 4, "Z") @ Matrix.Scale(e, 4)
    for me in meshes:
        o = bpy.data.objects.new(nom, me)
        o.matrix_world = M
        bpy.context.scene.collection.objects.link(o)


def sol(rgb=(74, 68, 68), z=0.0, taille=6000, relief=0.0, graine=0):
    me = bpy.data.meshes.new("sol")
    if relief:
        n, s = 120, taille / 2
        P = [(-s + 2 * s * i / n, -s + 2 * s * j / n) for j in range(n + 1) for i in range(n + 1)]
        me.from_pydata([(x, y, z + relief * noise.noise((x * 0.012, y * 0.012, graine)) - relief * 0.6) for x, y in P], [],
                       [(j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i) for j in range(n) for i in range(n)])
    else:
        s = taille / 2
        me.from_pydata([(-s, -s, z), (s, -s, z), (s, s, z), (-s, s, z)], [], [(0, 1, 2, 3)])
    STYLES.setdefault("sol", {})["Stone"] = (rgb, "Ground", None)
    for vieux in [mt for mt in bpy.data.materials if mt.name == "sol_Stone"]:
        bpy.data.materials.remove(vieux)
    me.materials.append(matiere("sol", "Stone"))
    o = bpy.data.objects.new("sol", me)
    bpy.context.scene.collection.objects.link(o)


def lampe(p, e, rgb=(1, 0.5, 0.2), r=2.0):
    d = bpy.data.lights.new("lampe", "POINT")
    d.energy, d.color, d.shadow_soft_size = e, rgb, r
    o = bpy.data.objects.new("lampe", d)
    o.location = p
    bpy.context.scene.collection.objects.link(o)


CIELS = {"jour": ((0.50, 0.66, 0.95), 0.75, (1, 0.90, 0.74), 3.4), "braise": ((0.62, 0.44, 0.42), 0.6, (1, 0.72, 0.48), 3.2),
         "soir": ((0.30, 0.30, 0.52), 0.55, (1, 0.62, 0.40), 2.0), "nuit": ((0.10, 0.13, 0.28), 0.5, (0.6, 0.7, 1.0), 0.55),
         "dedans": ((0.55, 0.42, 0.36), 0.5, (1, 0.8, 0.6), 1.0)}


def rendre(fichier, camera, cible, focale=35, res=(1280, 720), ech=20, ciel="jour", soleil=(52, 0, -38), ortho=None, halo=0.55, brume=None, coupe=0.2):
    sc = bpy.context.scene
    sc.render.engine, sc.cycles.device, sc.cycles.samples = "CYCLES", "CPU", 8 if "--fast" in sys.argv else ech
    sc.render.threads_mode, sc.render.threads = "FIXED", 2
    sc.cycles.use_denoising = True
    sc.cycles.max_bounces, sc.cycles.diffuse_bounces, sc.cycles.transparent_max_bounces = 3, 2, 4
    sc.cycles.sample_clamp_indirect = 3
    sc.render.resolution_x, sc.render.resolution_y = res if "--fast" not in sys.argv else (res[0] * 3 // 4, res[1] * 3 // 4)
    sc.view_settings.view_transform = "Standard"
    c, f, cs, fs = CIELS[ciel]
    w = bpy.data.worlds.new("ciel")
    w.use_nodes = True
    nt = w.node_tree
    bg = nt.nodes["Background"]
    bg.inputs["Strength"].default_value = f
    # dégradé horizon clair -> zénith
    co, sep, ra = nt.nodes.new("ShaderNodeTexCoord"), nt.nodes.new("ShaderNodeSeparateXYZ"), nt.nodes.new("ShaderNodeValToRGB")
    nt.links.new(co.outputs["Generated"], sep.inputs[0])
    nt.links.new(sep.outputs["Z"], ra.inputs["Fac"])
    ra.color_ramp.elements[0].color = tuple(min(1, v * 1.35 + 0.1) if ciel != "nuit" else v * 1.8 for v in c) + (1,)
    ra.color_ramp.elements[1].color, ra.color_ramp.elements[1].position = c + (1,), 0.45
    nt.links.new(ra.outputs["Color"], bg.inputs["Color"])
    sc.world = w
    s = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
    s.data.energy, s.data.color, s.data.angle = fs, cs, 0.02
    s.rotation_euler = [rad(a) for a in soleil]
    sc.collection.objects.link(s)
    cam = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    sc.collection.objects.link(cam)
    cam.location, cam.data.lens, cam.data.clip_end, cam.data.clip_start = camera, focale, 30000, coupe
    if ortho:
        cam.data.type, cam.data.ortho_scale = "ORTHO", ortho
    cam.rotation_euler = (V(cible) - V(camera)).to_track_quat("-Z", "Y").to_euler()
    sc.camera = cam
    sc.render.filepath = fichier
    t0 = time.time()
    bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(cam)
    bpy.data.objects.remove(s)
    try:
        import numpy as np
        from PIL import Image, ImageFilter
        im = Image.open(fichier).convert("RGB")
        a = np.asarray(im).astype("float32")
        clair = np.clip((a[..., 0:1] - 215) / 40, 0, 1) * np.clip((a[..., 0:1] - a[..., 2:3] - 60) / 90, 0, 1) * a
        fl = sum(np.asarray(Image.fromarray(clair.astype("uint8")).filter(ImageFilter.GaussianBlur(q))).astype("float32") for q in (4, 12, 30))
        a = 255 - (255 - a) * (255 - np.clip(fl * halo, 0, 255)) / 255
        Image.fromarray(np.clip(a, 0, 255).astype("uint8")).save(fichier, optimize=True)
    except ImportError:
        pass
    print(f"RENDU {fichier} {time.time() - t0:.0f} s", flush=True)
