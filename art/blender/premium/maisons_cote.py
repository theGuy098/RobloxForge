"""Maisons premium des villes côtières (Anse-aux-Mouettes, Port de Mareval) : low poly peint, Blender 5.3 / bpy.

Chaque maison reprend EXACTEMENT l'emprise (largeur w, profondeur d), les étages, la porte (décalage x) et l'orientation
de la maison actuelle (mesurées dans Studio le 22 décembre, voir tools/studio/installer_premium_maisons_cote.luau).
Repère : 1 unité = 1 stud, Z haut, origine au centre de l'emprise, sol du chantier à z = 0, plancher à z = 1,
FAÇADE (porte) vers +Y Blender (devient -Z dans Roblox après export glTF, -Z étant l'avant Roblox).
Une maison = 8 pièces au plus (une par matière : Wall Stone Wood Roof Door Glass Trim Accent), colorées dans Studio.

Usage (toujours via le verrou) :
  bash tools/verrou_blender.sh "/c/Program Files/Blender Foundation/Blender 5.3/blender.exe" --background \
      --python art/blender/premium/maisons_cote.py -- --only anse_01 --views front,quart,jeu
  ... -- --export        (écrit les GLB par lot + manifeste)
  ... -- --planche anse  (planche d'un lot)
"""
import json
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ART = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ART, "export", "premium", "villes")
PREV = os.path.join(ART, "preview", "premium", "villes")
SLOTS = ["Wall", "Stone", "Wood", "Roof", "Door", "Glass", "Trim", "Accent", "Leaf"]
STOREY, Z0 = 11.0, 0.8  # contrat brief_villes : étage 11, plancher 0,8 au-dessus du sol (porte 7,5)
V3 = Vector


def mx(*a):
    return max(a)


# ------------------------------------------------------------------------------------------------ palettes
# (Wall, Stone, Wood, Roof, Door, Glass, Trim, Accent)
def pal(*c):
    return dict(zip(SLOTS, c))


PALETTES = {
    # Anse : pierre claire, tuiles chaudes, volets francs
    "calcaire": pal((234, 222, 192), (206, 194, 168), (96, 66, 44), (200, 100, 62), (80, 112, 124), (255, 214, 140), (64, 122, 138), (226, 206, 160)),
    "ocre": pal((228, 192, 132), (198, 178, 144), (104, 68, 44), (182, 86, 56), (128, 58, 48), (255, 214, 140), (60, 112, 98), (236, 224, 196)),
    "blanchi": pal((242, 238, 226), (190, 186, 174), (90, 62, 46), (212, 124, 72), (52, 94, 124), (255, 214, 140), (200, 84, 66), (214, 196, 150)),
    "rose": pal((228, 180, 154), (196, 176, 156), (100, 68, 48), (168, 80, 58), (72, 108, 92), (255, 214, 140), (238, 228, 202), (206, 124, 92)),
    "sauge": pal((198, 208, 174), (190, 184, 160), (94, 66, 46), (194, 108, 66), (156, 102, 58), (255, 214, 140), (92, 136, 152), (230, 214, 170)),
    "miel": pal((238, 208, 144), (200, 184, 150), (108, 72, 46), (172, 82, 52), (68, 102, 114), (255, 214, 140), (130, 66, 54), (224, 200, 150)),
    "guilde": pal((226, 210, 178), (150, 142, 130), (84, 56, 40), (126, 54, 46), (46, 78, 70), (255, 214, 140), (46, 78, 70), (190, 154, 78)),
    # Mareval : bois goudronné, bardage délavé, ardoise
    "bleu": pal((142, 172, 182), (70, 60, 54), (58, 44, 36), (74, 84, 100), (178, 72, 60), (255, 214, 140), (234, 228, 208), (210, 192, 148)),
    "ocre_d": pal((214, 186, 132), (74, 64, 56), (62, 46, 36), (78, 88, 104), (70, 104, 118), (255, 214, 140), (236, 230, 210), (188, 90, 70)),
    "brique_d": pal((184, 98, 80), (72, 62, 56), (56, 42, 34), (70, 78, 94), (226, 214, 184), (255, 214, 140), (226, 220, 200), (214, 190, 140)),
    "vert_d": pal((130, 160, 138), (68, 62, 56), (60, 46, 36), (76, 86, 100), (200, 164, 90), (255, 214, 140), (236, 230, 210), (196, 98, 72)),
    "gris_d": pal((208, 208, 200), (76, 68, 62), (62, 48, 38), (82, 90, 106), (60, 98, 122), (255, 214, 140), (186, 76, 62), (222, 200, 150)),
    "goudron": pal((104, 84, 70), (66, 58, 52), (50, 38, 30), (72, 80, 96), (190, 84, 66), (255, 214, 140), (226, 214, 184), (200, 176, 130)),
    "librairie": pal((224, 206, 178), (86, 76, 70), (70, 48, 38), (92, 72, 118), (78, 56, 112), (255, 214, 140), (236, 222, 190), (178, 62, 70)),
}


# ------------------------------------------------------------------------------------------------ géométrie
class House:
    def __init__(self, name):
        self.name = name
        self.bm = {k: bmesh.new() for k in SLOTS}

    # -- instantané pour le budget
    def snap(self):
        return {k: b.copy() for k, b in self.bm.items()}

    def restore(self, s):
        for k in SLOTS:
            self.bm[k].free()
        self.bm = s

    def tris(self):
        return sum(len(f.verts) - 2 for b in self.bm.values() for f in b.faces)

    def tris_by(self):
        return {k: sum(len(f.verts) - 2 for f in b.faces) for k, b in self.bm.items()}

    def bounds(self):
        pts = [v.co for b in self.bm.values() for v in b.verts]
        lo = V3((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
        hi = V3((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
        return lo, hi

    # -- faces
    def face(self, slot, pts, centre):
        pts = [V3(p) for p in pts]
        n = V3((0, 0, 0))
        for i, p in enumerate(pts):
            q = pts[(i + 1) % len(pts)]
            n.x += (p.y - q.y) * (p.z + q.z)
            n.y += (p.z - q.z) * (p.x + q.x)
            n.z += (p.x - q.x) * (p.y + q.y)
        if n.length < 1e-6:
            return
        fc = sum(pts, V3()) / len(pts)
        if n.dot(fc - centre) < 0:
            pts.reverse()
        b = self.bm[slot]
        try:
            b.faces.new([b.verts.new(p) for p in pts])
        except ValueError:
            pass

    def solid(self, slot, poly, vec, skip=()):
        """Prisme convexe : polygone poly extrudé de vec. skip : 'c0','c1' (bouchons) ou 's<i>' (arête i -> i+1)."""
        poly = [V3(p) for p in poly]
        vec = V3(vec)
        allp = poly + [p + vec for p in poly]
        centre = sum(allp, V3()) / len(allp)
        if "c0" not in skip:
            self.face(slot, poly, centre)
        if "c1" not in skip:
            self.face(slot, [p + vec for p in poly], centre)
        n = len(poly)
        for i in range(n):
            if f"s{i}" in skip:
                continue
            a, b = poly[i], poly[(i + 1) % n]
            self.face(slot, [a, b, b + vec, a + vec], centre)

    def box(self, slot, lo, hi, skip=()):
        x0, y0, z0 = lo
        x1, y1, z1 = hi
        m = {"-z": "c0", "+z": "c1", "-y": "s0", "+x": "s1", "+y": "s2", "-x": "s3"}
        sk = {m[s] for s in skip}
        self.solid(slot, [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)], (0, 0, z1 - z0), sk)

    def beam(self, slot, a, b, wd, dp, ref, skip=(), hide_back=True):
        """Poutre a -> b, section wd x dp ; dp est mesurée selon ref (normale du mur). Le côté tourné vers le mur est omis."""
        a, b, ref = V3(a), V3(b), V3(ref).normalized()
        d = (b - a).normalized()
        side = d.cross(ref)
        if side.length < 1e-4:
            side = d.cross(V3((0, 0, 1)))
        side.normalize()
        oth = side.cross(d).normalized()
        if oth.dot(ref) < 0:
            oth = -oth
        poly = [a - side * wd / 2, a + side * wd / 2, a + side * wd / 2 + oth * dp, a - side * wd / 2 + oth * dp]
        sk = set(skip)
        if hide_back:
            sk.add("s3")  # l'arête 3 -> 0 est la face du côté du mur (oth croissant = hors du mur)
        self.solid(slot, poly, b - a, sk)

    def tri(self, slot, a, b, c, centre):
        self.face(slot, [a, b, c], V3(centre))

    # -- UV : projection en boîte, 1 unité UV = 8 studs
    def to_mesh(self, name, slot):
        b = self.bm[slot]
        bm = b.copy()
        bmesh.ops.triangulate(bm, faces=bm.faces[:])
        uv = bm.loops.layers.uv.new("UVMap")
        for f in bm.faces:
            n = f.normal
            ax = max(range(3), key=lambda i: abs(n[i]))
            for lp in f.loops:
                p = lp.vert.co
                if ax == 0:
                    lp[uv].uv = (p.y / 8, p.z / 8)
                elif ax == 1:
                    lp[uv].uv = (p.x / 8, p.z / 8)
                else:
                    lp[uv].uv = (p.x / 8, p.y / 8)
        me = bpy.data.meshes.new(name)
        bm.to_mesh(me)
        bm.free()
        return me


FACES = {"front": ((0, 1, 0), (1, 0, 0)), "back": ((0, -1, 0), (-1, 0, 0)), "right": ((1, 0, 0), (0, 1, 0)), "left": ((-1, 0, 0), (0, -1, 0))}


class Fa:
    """Façade : u le long du mur, v la hauteur, n la distance au mur (vers l'extérieur)."""

    def __init__(self, h, face, half, c=(0.0, 0.0)):
        self.h, self.face, self.half, self.c = h, face, half, c
        self.n, self.t = V3(FACES[face][0]), V3(FACES[face][1])

    def p(self, u, v, n):
        q = self.t * u + self.n * (self.half + n)
        return V3((q.x + self.c[0], q.y + self.c[1], v))

    def _sgn(self, vec):
        return ("+" if (vec.x + vec.y) > 0 else "-") + ("x" if abs(vec.x) > 0.5 else "y")

    def box(self, slot, u0, u1, v0, v1, n0, n1, skip=()):
        a, b = self.p(u0, v0, n0), self.p(u1, v1, n1)
        m = {"in": self._sgn(-self.n), "out": self._sgn(self.n), "l": self._sgn(-self.t), "r": self._sgn(self.t), "t": "+z", "b": "-z"}
        # Roblox ne dessine pas l'envers : un dessous omis se voit « percé » d'en bas. On ne le saute qu'au sol (plaque de fond).
        self.h.box(slot, (min(a.x, b.x), min(a.y, b.y), v0), (max(a.x, b.x), max(a.y, b.y), v1), {m[s] for s in skip if not (s == "b" and min(v0, v1) > 0.05)})

    def quad(self, slot, u0, u1, v0, v1, n):
        c = self.p((u0 + u1) / 2, (v0 + v1) / 2, n - 1)
        self.h.face(slot, [self.p(u0, v0, n), self.p(u1, v0, n), self.p(u1, v1, n), self.p(u0, v1, n)], c)

    def prof(self, slot, u0, u1, pts, skip=()):
        """Profil (n, v) extrudé de u0 à u1. skip : 'l','r' ou 'e<i>' (arête i -> i+1)."""
        poly = [self.p(u0, v, n) for n, v in pts]
        sk = set()
        for s in skip:
            sk.add({"l": "c0", "r": "c1"}.get(s, "s" + s[1:]))
        self.h.solid(slot, poly, self.t * (u1 - u0), sk)

    def beam(self, slot, u0, v0, u1, v1, n, wd, dp, skip=()):
        self.h.beam(slot, self.p(u0, v0, n), self.p(u1, v1, n), wd, dp, self.n, skip)


# ------------------------------------------------------------------------------------------------ éléments
def window(fa, u, v, wd=2.8, ht=4.6, shut=False, bars=True, sill=True, flower=False):
    fa.box("Trim", u - wd / 2 - 0.3, u + wd / 2 + 0.3, v - ht / 2 - 0.3, v + ht / 2 + 0.3, 0, 0.35, {"in", "b", "l", "r"})
    fa.quad("Glass", u - wd / 2, u + wd / 2, v - ht / 2, v + ht / 2, 0.38)
    if bars:
        fa.box("Wood", u - 0.09, u + 0.09, v - ht / 2, v + ht / 2, 0.35, 0.5, {"in", "b", "t", "l", "r"})
        fa.box("Wood", u - wd / 2, u + wd / 2, v + 0.2, v + 0.38, 0.35, 0.5, {"in", "b", "t", "l", "r"})
    if sill:
        fa.box("Stone", u - wd / 2 - 0.55, u + wd / 2 + 0.55, v - ht / 2 - 0.65, v - ht / 2 - 0.3, 0, 0.8, {"in", "b", "l", "r"})
    if shut:
        for s in (-1, 1):
            a = u + s * (wd / 2 + 0.3)
            fa.box("Trim", min(a, a + s * 0.95), max(a, a + s * 0.95), v - ht / 2 - 0.3, v + ht / 2 + 0.3, 0, 0.25, {"in", "b"})
    if flower:
        fa.box("Wood", u - wd / 2 - 0.2, u + wd / 2 + 0.2, v - ht / 2 - 1.1, v - ht / 2 - 0.4, 0.3, 1.0, {"in", "b"})
        fa.box("Leaf", u - wd / 2 - 0.1, u + wd / 2 + 0.1, v - ht / 2 - 0.4, v - ht / 2 + 0.2, 0.35, 0.95, {"in", "b"})
        for k_, du in enumerate((-0.95, 0.0, 0.95)):
            fa.box("Accent" if k_ % 2 == 0 else "Door", u + du - 0.3, u + du + 0.3, v - ht / 2 + 0.15, v - ht / 2 + 0.75, 0.5, 0.88, {"in", "b"})


def door(fa, u, wd=4.0, ht=7.5, hood=None, arch=False, steps=True):
    z = Z0
    fa.box("Wood", u - wd / 2 - 0.55, u - wd / 2, z, z + ht + 0.6, 0, 0.5, {"in", "b"})
    fa.box("Wood", u + wd / 2, u + wd / 2 + 0.55, z, z + ht + 0.6, 0, 0.5, {"in", "b"})
    fa.box("Wood", u - wd / 2 - 0.55, u + wd / 2 + 0.55, z + ht, z + ht + 0.6, 0, 0.5, {"in", "b"})
    fa.box("Door", u - wd / 2, u + wd / 2, z, z + ht, 0, 0.3, {"in", "b", "t"})
    fa.box("Wood", u - wd / 2 + 0.2, u + wd / 2 - 0.2, z + 3.0, z + 3.35, 0.3, 0.42, {"in", "b", "t", "l", "r"})  # ferrure
    fa.box("Trim", u + wd / 2 - 0.9, u + wd / 2 - 0.6, z + 3.2, z + 3.9, 0.3, 0.55, {"in", "b"})  # poignée
    if steps:
        fa.box("Stone", u - wd / 2 - 1.0, u + wd / 2 + 1.0, -3, z - 0.15, 0, 1.7, {"in", "b"})
        fa.box("Stone", u - wd / 2 - 1.4, u + wd / 2 + 1.4, -3, z - 0.9, 1.7, 2.9, {"in", "b"})
    if hood:
        # auvent à deux consoles
        hb = z + ht + 1.4
        fa.prof("Roof", u - wd / 2 - 1.0, u + wd / 2 + 1.0, [(0, hb + 0.9), (2.6, hb - 0.3), (2.6, hb - 0.9), (0, hb + 0.3)], {"e3", "e1"})
        for s in (-1, 1):
            fa.box("Wood", u + s * (wd / 2 + 0.5) - 0.17, u + s * (wd / 2 + 0.5) + 0.17, hb - 2.0, hb - 0.9, 0, 2.3, {"in", "b", "t", "l", "r"})


def quoins(fa, zb, zt, L, k=3):
    h = (zt - zb) / (2 * k)
    for s in (-1, 1):
        for i in range(2 * k):
            ln = 1.15 if i % 2 else 0.75
            u0, u1 = (s * L - (ln if s > 0 else 0) , s * L + (0 if s > 0 else ln))
            fa.box("Stone", min(u0, u1), max(u0, u1), zb + i * h, zb + (i + 1) * h - 0.12, 0, 0.28, {"in", "b"})


def oriel(h, fa, u, zb, wd=4.6):
    """Fenêtre en saillie sur consoles, petit toit."""
    z0, z1 = zb + 2.2, zb + 9.4
    pj = 1.5
    fa.box("Wall", u - wd / 2, u + wd / 2, z0, z1, 0, pj, {"in", "b", "t"})
    fb = Fa(h, fa.face, fa.half + pj, fa.c)
    window_fn(fb, u, zb + 6.2, wd=3.0, ht=4.4, shut=False, bars=True, sill=False)
    fa.box("Wood", u - wd / 2 - 0.15, u + wd / 2 + 0.15, z0 - 0.5, z0, 0, pj + 0.15, {"in"})
    fa.prof("Roof", u - wd / 2 - 0.4, u + wd / 2 + 0.4, [(0, z1 + 2.0), (pj + 0.5, z1 - 0.1), (pj + 0.5, z1 - 0.65), (0, z1 + 1.4)], {"e3", "e1"})


def timber(fa, zb, zt, L, posts, wins=(), post=0.55):
    """Colombage d'un étage : sablière, lisse, poteaux d'angle et entre baies, croix sous les fenêtres (jamais dans une baie)."""
    d = 0.3
    fa.box("Wood", -L, L, zb, zb + 0.6, 0, d, {"in", "b"})
    fa.box("Wood", -L, L, zt - 0.6, zt, 0, d, {"in", "b"})
    for u in [-L + post / 2, L - post / 2] + list(posts):
        fa.box("Wood", u - post / 2, u + post / 2, zb + 0.6, zt - 0.6, 0, d, {"in", "b", "t"})
    for u, wd, vb in wins:  # croix de Saint-André sous l'appui de fenêtre
        v0, v1 = zb + 0.6, vb
        if v1 - v0 > 1.2:
            hw = min(wd / 2 + 0.3, 2.0)
            fa.beam("Wood", u - hw, v0, u + hw, v1, d / 2 + 0.01, 0.38, d - 0.02)
            fa.beam("Wood", u + hw, v0, u - hw, v1, d / 2 + 0.01, 0.38, d - 0.02)


def gable_timber(fa, ze, rh, hd, window=True):
    """Pignon colombé : entrait, deux poteaux jusqu'au rampant, petite fenêtre de comble entre eux."""
    d = 0.3
    fa.box("Wood", -hd, hd, ze, ze + 0.55, 0, d, {"in", "b"})
    for sd in (-1, 1):
        u = sd * hd * 0.56
        top = ze + rh * (1 - 0.56) - 0.25
        fa.box("Wood", u - 0.25, u + 0.25, ze + 0.55, top, 0, d, {"in", "b", "t"})
    if window:
        window_fn(fa, 0, ze + 2.6, wd=1.8, ht=2.2, shut=False, bars=False, sill=False)


def dormer(h, rf, ux, hd, wall="Wall"):
    """Lucarne à deux pans posée sur la pente avant (faîtage selon x)."""
    yf = hd - 2.6
    zf = rf.top(yf) - rf.t
    z0, z1 = zf - 0.3, zf + 3.9
    h.box(wall, (ux - 1.7, yf - 3.0, z0), (ux + 1.7, yf, z1), {"-z", "+z"})
    h.tri(wall, (ux - 1.7, yf, z1), (ux + 1.7, yf, z1), (ux, yf, z1 + 1.6), (ux, yf - 1, z1))
    for s in (-1, 1):
        h.solid("Roof", [(ux + s * 2.2, yf + 0.6, z1 - 0.15), (ux, yf + 0.6, z1 + 1.9), (ux, yf + 0.6, z1 + 1.5), (ux + s * 2.2, yf + 0.6, z1 - 0.55)], (0, -3.7, 0), {"s1"})
    fa = Fa(h, "front", yf)
    window_fn(fa, ux, z0 + 2.1, wd=2.0, ht=2.8, shut=False, bars=True, sill=False)


def corbels(fa, zb, us):
    """Consoles sous l'encorbellement."""
    for u in us:
        fa.prof("Wood", u - 0.22, u + 0.22, [(0, zb - 2.6), (0.85, zb - 0.55), (0, zb - 0.55)], set())


def chimney(h, x, y, zb, zt, s=2.3, cap=True, kind=0):
    """Quatre formes : fût de pierre à couronnement et deux conduits ; fût de brique haut et mince ; conduit rond ; souche double."""
    if kind == 0:
        h.box("Stone", (x - s / 2, y - s / 2, zb), (x + s / 2, y + s / 2, zt - 0.9), {"-z"})
        h.box("Stone", (x - s / 2 - 0.35, y - s / 2 - 0.35, zt - 0.9), (x + s / 2 + 0.35, y + s / 2 + 0.35, zt - 0.3), {"-z"})
        h.box("Wood", (x - s / 2 - 0.1, y - s / 2 - 0.1, zt - 0.3), (x + s / 2 + 0.1, y + s / 2 + 0.1, zt), {"-z"})
        for dx in (-0.5, 0.5):
            h.box("Roof", (x + dx - 0.32, y - 0.32, zt), (x + dx + 0.32, y + 0.32, zt + 0.95), {"-z"})
    elif kind == 1:
        s2 = s * 0.8
        h.box("Stone", (x - s2 / 2 - 0.4, y - s2 / 2 - 0.4, zb), (x + s2 / 2 + 0.4, y + s2 / 2 + 0.4, zb + 3.0), {"-z"})
        h.box("Stone", (x - s2 / 2, y - s2 / 2, zb + 3.0), (x + s2 / 2, y + s2 / 2, zt + 1.2), {"-z"})
        h.box("Wood", (x - s2 / 2 - 0.25, y - s2 / 2 - 0.25, zt + 1.2), (x + s2 / 2 + 0.25, y + s2 / 2 + 0.25, zt + 1.7), {"-z"})
        h.box("Roof", (x - 0.35, y - 0.35, zt + 1.7), (x + 0.35, y + 0.35, zt + 2.5), {"-z"})
    elif kind == 2:
        frustum(h, "Stone", x, y, s * 0.62, zb, s * 0.5, zt, n=6, caps=())
        frustum(h, "Wood", x, y, s * 0.7, zt, s * 0.7, zt + 0.55, n=6, caps=("top",))
        frustum(h, "Roof", x, y, s * 0.42, zt + 0.55, s * 0.3, zt + 1.5, n=6, caps=("top",))
    else:
        for dx in (-1.35, 1.35):
            h.box("Stone", (x + dx - 0.85, y - 1.0, zb), (x + dx + 0.85, y + 1.0, zt + 0.5), {"-z"})
            h.box("Wood", (x + dx - 1.05, y - 1.2, zt + 0.5), (x + dx + 1.05, y + 1.2, zt + 0.95), {"-z"})
            h.box("Roof", (x + dx - 0.3, y - 0.3, zt + 0.95), (x + dx + 0.3, y + 0.3, zt + 1.7), {"-z"})
        h.box("Stone", (x - 1.4, y - 0.8, zt - 1.6), (x + 1.4, y + 0.8, zt - 0.7), {"-z"})


def vane(h, x, y, z):
    """Girouette : mât, croix des vents, flèche, queue."""
    h.box("Wood", (x - 0.1, y - 0.1, z), (x + 0.1, y + 0.1, z + 3.8), {"-z"})
    h.box("Wood", (x - 0.7, y - 0.06, z + 2.25), (x + 0.7, y + 0.06, z + 2.4), {"-z"})
    h.box("Wood", (x - 1.35, y - 0.07, z + 3.5), (x + 1.35, y + 0.07, z + 3.65), {"-z"})
    h.solid("Wood", [(x + 1.35, y, z + 3.95), (x + 1.35, y, z + 3.2), (x + 2.2, y, z + 3.575)], (0, 0.1, 0), set())
    h.solid("Wood", [(x - 1.35, y, z + 4.2), (x - 1.35, y, z + 2.95), (x - 2.0, y, z + 3.575)], (0, 0.1, 0), set())


def porch(fa, u, wd=7.4, n=4.8, hb=9.6, rows=3):
    """Porche à poteaux : deux poteaux sur dés de pierre, linteau, écharpes, appentis à rangs de tuiles."""
    for s_ in (-1, 1):
        uu = u + s_ * (wd / 2 - 0.4)
        fa.box("Wood", uu - 0.38, uu + 0.38, Z0 - 0.1, hb, n - 0.8, n - 0.05, {"b"})
        fa.box("Stone", uu - 0.7, uu + 0.7, Z0 - 0.35, Z0 + 0.5, n - 1.1, n + 0.25, {"b"})
        fa.beam("Wood", uu, hb - 2.6, uu - s_ * 2.0, hb - 0.4, n - 0.4, 0.34, 0.34, set())
    fa.box("Wood", u - wd / 2 - 0.3, u + wd / 2 + 0.3, hb - 0.1, hb + 0.6, n - 0.9, n + 0.1, {"b"})
    fa.prof("Roof", u - wd / 2 - 0.5, u + wd / 2 + 0.5, [(0, hb + 2.4), (n + 0.8, hb + 0.55), (n + 0.8, hb + 0.0), (0, hb + 1.85)], {"e3", "e1"})
    for k in range(rows):
        t0, t1 = k / rows, (k + 1) / rows
        nn = lambda t: (n + 0.8) * (1 - t)
        vv = lambda t: hb + 0.55 + (2.4 - 0.55) * t
        fa.prof("Roof", u - wd / 2 - 0.5, u + wd / 2 + 0.5, [(nn(t0), vv(t0)), (nn(t1), vv(t1)), (nn(t1) + 0.05, vv(t1) + 0.25), (nn(t0) + 0.05, vv(t0) + 0.25)], {"e1", "e2", "e3", "l", "r"})
    fa.box("Stone", u - wd / 2 + 0.6, u + wd / 2 - 0.6, Z0 - 0.45, Z0 - 0.05, 1.5, n + 0.2, {"b"})


def lean_to(h, wg, side, y0, y1, depth, hw, hl, slot, rows=4):
    """Appentis adossé à un long pan : murs, toit à une pente couvert de rangs, porte sur la face avant."""
    xi = wg.x1 if side > 0 else wg.x0
    xo = xi + side * depth
    h.solid(slot, [(xi, y0, 0.0), (xo, y0, 0.0), (xo, y0, hl), (xi, y0, hw)], (0, y1 - y0, 0), {"s2", "s3"})
    ov = 1.0
    xe = xo + side * ov
    ze = hl - (hw - hl) / depth * ov
    ya, yb = y0 - 0.8, y1 + 0.8
    h.solid("Roof", [(xi, ya, hw + 0.15), (xe, ya, ze + 0.15), (xe, ya, ze - 0.4), (xi, ya, hw - 0.4)], (0, yb - ya, 0), {"s3"})
    a0, a1, b0, b1 = V3((xe, ya, ze + 0.15)), V3((xe, yb, ze + 0.15)), V3((xi, ya, hw + 0.15)), V3((xi, yb, hw + 0.15))
    nrm = (a1 - a0).cross(b0 - a0)
    if nrm.z < 0:
        nrm = -nrm
    roof_rows(h, a0, a1, b0, b1, rows, 0.28, nrm)
    xd = (xi + xo) / 2
    h.box("Wood", (xd - 1.7, y1 - 0.03, Z0 - 0.7), (xd + 1.7, y1 + 0.12, Z0 + 5.4), {"-z", "-y"})
    h.box("Door", (xd - 1.3, y1 + 0.05, Z0 - 0.7), (xd + 1.3, y1 + 0.2, Z0 + 5.0), {"-z", "-y"})


def outer_stair(h, wg, side, ys, rise_to, style, run, wd=2.5, ldg=3.6):
    """Escalier extérieur le long d'un mur latéral, palier, garde-corps et porte à l'étage. Retourne l'extrémité (y) occupée."""
    xw = wg.x1 if side > 0 else wg.x0
    n_st = max(6, int(rise_to / 0.95))
    rs = rise_to / n_st
    slot = "Stone" if style == "cote" else "Wood"
    xa, xb = (xw, xw + wd) if side > 0 else (xw - wd, xw)
    inner = "-x" if side > 0 else "+x"
    for i in range(n_st):
        ya, yb = ys - i * run, ys - (i + 1) * run
        h.box(slot, (xa, yb, -0.3), (xb, ya, 0.5 + (i + 1) * rs), {"-z", "-y", inner})
    y_end = ys - n_st * run
    xl0, xl1 = (xw, xw + wd + 0.5) if side > 0 else (xw - wd - 0.5, xw)
    h.box(slot, (xl0, y_end - ldg, -0.3), (xl1, y_end, rise_to + 0.5), {"-z", inner})
    xo = xw + side * (wd + 0.35)
    for yy, z0_, z1_ in ((ys, 0.5, 3.6), (y_end, rise_to + 0.5, rise_to + 3.6), (y_end - ldg + 0.2, rise_to + 0.5, rise_to + 3.6)):
        h.box("Wood", (xo - 0.17, yy - 0.17, z0_), (xo + 0.17, yy + 0.17, z1_), {"-z"})
    h.beam("Wood", V3((xo, ys, 3.5)), V3((xo, y_end, rise_to + 3.5)), 0.3, 0.3, V3((side, 0, 0)), set(), hide_back=False)
    h.box("Wood", (xo - 0.15, y_end - ldg + 0.2, rise_to + 3.35), (xo + 0.15, y_end, rise_to + 3.65), {"-z"})
    yc = y_end - ldg / 2
    zf = rise_to + 0.5
    if side > 0:
        h.box("Wood", (xw, yc - 2.3, zf), (xw + 0.45, yc + 2.3, zf + 7.5), {"-z", "-x"})
        h.box("Door", (xw + 0.2, yc - 1.8, zf), (xw + 0.65, yc + 1.8, zf + 6.9), {"-z", "-x"})
    else:
        h.box("Wood", (xw - 0.45, yc - 2.3, zf), (xw, yc + 2.3, zf + 7.5), {"-z", "+x"})
        h.box("Door", (xw - 0.65, yc - 1.8, zf), (xw - 0.2, yc + 1.8, zf + 6.9), {"-z", "+x"})
    return y_end - ldg


def turret(h, cx, cy, ztop, R, wall, roof_h):
    """Tourelle d'escalier octogonale : socle de pierre, fût, corniche, fentes, toit conique."""
    rot = math.pi / 8
    frustum(h, "Stone", cx, cy, R + 0.35, -3.0, R + 0.2, Z0 + 3.6, n=8, rot=rot, caps=())
    frustum(h, "Stone", cx, cy, R + 0.55, Z0 + 3.6, R + 0.55, Z0 + 4.1, n=8, rot=rot, caps=("top",))
    frustum(h, wall, cx, cy, R, Z0 + 4.1, R, ztop, n=8, rot=rot, caps=())
    frustum(h, "Wood", cx, cy, R + 0.35, ztop, R + 0.85, ztop + 0.8, n=8, rot=rot, caps=())
    frustum(h, "Wood", cx, cy, R + 0.85, ztop + 0.8, R + 0.85, ztop + 1.1, n=8, rot=rot, caps=())
    frustum(h, "Roof", cx, cy, R + 1.35, ztop + 1.1, 0.25, ztop + 1.1 + roof_h, n=8, rot=rot, caps=())
    for k, zz in enumerate((Z0 + 8.5, Z0 + 15.0)):
        for j in range(4):
            ang = j * math.pi / 2 + (math.pi / 4 if k % 2 else 0.0)
            rot_box(h, "Glass", cx, cy, ang, -0.38, 0.38, R * 0.924 - 0.05, R * 0.924 + 0.06, zz - 1.3, zz + 1.3, {"in", "b", "t", "l", "r"})
            rot_box(h, "Wood", cx, cy, ang, -0.7, 0.7, R * 0.924 - 0.2, R * 0.924 + 0.2, zz + 1.3, zz + 1.65, {"in", "b"})
    h.box("Wood", (cx - 0.1, cy - 0.1, ztop + 1.1 + roof_h - 0.2), (cx + 0.1, cy + 0.1, ztop + 1.1 + roof_h + 2.6), {"-z"})


def stone_courses(fa, L, r, avoid, courses=2, n=0.3):
    """Soubassement irrégulier : assises de pierres de largeurs inégales, en saillie ; on laisse libre le passage de la porte."""
    for c in range(courses):
        u = -L / 2 + r.uniform(0, 1.2) * (1 if c % 2 else 0.2)
        v0 = Z0 + 0.6 + c * 1.35
        while u < L / 2 - 0.9:
            w = min(r.uniform(1.7, 3.5), L / 2 - u)
            if u + w > avoid[0] and u < avoid[1]:
                u += w
                continue
            hh = 1.25 + r.uniform(-0.1, 0.12)
            fa.box("Stone", u, u + w - 0.14, v0, v0 + hh, 0, n + r.uniform(0.0, 0.16), {"in", "b", "l", "r"})
            u += w


def ivy(fa, u0, u1, vmax, r, n=0.28):
    u = u0
    while u < u1:
        w = r.uniform(0.9, 1.7)
        top = vmax * r.uniform(0.35, 1.0)
        fa.box("Leaf", u, u + w, Z0 + 0.5, Z0 + 0.5 + top, 0, n + r.uniform(0.04, 0.22), {"in", "b", "l", "r"})
        fa.box("Leaf", u + w * 0.2, u + w * 0.8 + 0.3, Z0 + 0.5 + top, Z0 + 0.5 + top + r.uniform(1.0, 2.2), 0, n + 0.1, {"in", "b", "l", "r"})
        u += w + r.uniform(-0.1, 0.45)


def woodpile(fa, u, r):
    for row, cnt in enumerate((5, 4, 3)):
        for k in range(cnt):
            x = u + (k - (cnt - 1) / 2) * 1.12
            fa.box("Wood", x - 0.55, x + 0.55, row * 1.05, 1.05 + row * 1.05, 0.15, 2.5, {"in", "b", "l", "r"})


def buoys(fa, u, v):
    fa.box("Wood", u - 2.3, u + 2.3, v, v + 0.25, 0.3, 0.6, {"in", "b"})
    for k_, du in enumerate((-1.5, 0.0, 1.5)):
        fa.box("Wood", u + du - 0.03, u + du + 0.03, v - 0.8, v, 0.4, 0.45, {"in", "b", "l", "r"})
        fa.box("Door" if k_ % 2 == 0 else "Trim", u + du - 0.55, u + du + 0.55, v - 2.0, v - 0.8, 0.3, 1.4, {"in", "b"})
        fa.box("Wood", u + du - 0.57, u + du + 0.57, v - 1.5, v - 1.3, 0.28, 1.42, {"in", "b"})


def stilts_build(h, wg, lift, r, ud, fa_front):
    """Pilotis : rive de bois sous le plancher, poteaux, croix de Saint-André en façade, ponton et escalier vers la porte."""
    x0, x1, y0, y1 = wg.x0, wg.x1, wg.y0, wg.y1
    zt = Z0 + lift
    h.box("Wood", (x0 - 0.45, y0 - 0.45, zt - 1.0), (x1 + 0.45, y1 + 0.45, zt), {"+z", "-z"})
    nx, ny = max(1, round((x1 - x0) / 5.0)), max(1, round((y1 - y0) / 5.0))
    xs = [x0 + i * (x1 - x0) / nx for i in range(nx + 1)]
    ys = [y0 + i * (y1 - y0) / ny for i in range(ny + 1)]
    for x in xs:
        for y in (y0, y1):
            h.box("Wood", (x - 0.5, y - 0.5, 0.0), (x + 0.5, y + 0.5, zt - 1.0), {"-z", "+z"})
    for y in ys[1:-1]:
        for x in (x0, x1):
            h.box("Wood", (x - 0.5, y - 0.5, 0.0), (x + 0.5, y + 0.5, zt - 1.0), {"-z", "+z"})
    for i in range(nx):
        for a, b in (((xs[i], 1.0), (xs[i + 1], zt - 1.0)), ((xs[i + 1], 1.0), (xs[i], zt - 1.0))):
            h.beam("Wood", V3((a[0], y1 + 0.5, a[1])), V3((b[0], y1 + 0.5, b[1])), 0.38, 0.3, V3((0, 1, 0)), set(), hide_back=False)
    fa_front.box("Wood", ud - 3.2, ud + 3.2, zt - 0.5, zt - 0.05, 0, 2.6, {"in"})
    n_st = 7
    rise = (zt - 0.4) / n_st
    for i in range(n_st):
        fa_front.box("Wood", ud - 1.9, ud + 1.9, 0.0, zt - 0.5 - (i + 1) * rise + rise, 2.6 + i * 0.85, 2.6 + (i + 1) * 0.85, {"in", "b"})
    for s_ in (-1, 1):
        fa_front.box("Wood", ud + s_ * 3.0 - 0.17, ud + s_ * 3.0 + 0.17, zt - 0.05, zt + 3.0, 2.2, 2.55, {"b"})


def shift_up(h, dz):
    for b in h.bm.values():
        for v in b.verts:
            v.co.z += dz




def barrel(h, x, y, z=0.0, r=0.95, ht=1.9):
    """Tonneau : deux troncs de cône hexagonaux (ventre), sans fond."""
    def ring(rr, zz):
        return [(x + rr * math.cos(i * math.tau / 6), y + rr * math.sin(i * math.tau / 6), zz) for i in range(6)]
    lo, mid, hi = ring(r * 0.82, z), ring(r, z + ht / 2), ring(r * 0.82, z + ht)
    c = V3((x, y, z + ht / 2))
    for a_, b_ in ((lo, mid), (mid, hi)):
        for i in range(6):
            h.face("Wood", [a_[i], a_[(i + 1) % 6], b_[(i + 1) % 6], b_[i]], c)
    h.face("Wood", hi, c)


def crate(h, x, y, s=1.7, z=0.0):
    h.box("Wood", (x - s / 2, y - s / 2, z), (x + s / 2, y + s / 2, z + s), {"-z"})


def net_rack(fa, u, wd=4.2, ht=6.4, n=1.7, floats=True):
    for s in (-1, 1):
        fa.box("Wood", u + s * wd / 2 - 0.2, u + s * wd / 2 + 0.2, -1.5, ht, n - 0.2, n + 0.2, {"b"})
    fa.box("Wood", u - wd / 2 - 0.2, u + wd / 2 + 0.2, ht - 0.35, ht + 0.15, n - 0.18, n + 0.18, {"b"})
    top, bot = ht - 0.35, ht - 3.8
    pts = [(u - wd / 2, top), (u + wd / 2, top), (u + wd / 2 - 0.2, bot + 0.6), (u + wd / 4, bot), (u, bot + 0.7), (u - wd / 4, bot + 0.1), (u - wd / 2 + 0.2, bot + 0.8)]
    c = fa.p(u, top - 1, n - 1)
    for sign in (1, -1):
        sp = [fa.p(a, b, n + 0.05 * sign) for a, b in pts]
        if sign == 1:
            for i in range(1, len(sp) - 1):
                fa.h.face("Accent", [sp[0], sp[i], sp[i + 1]], fa.p(u, top - 1, n + 1))
        else:
            for i in range(1, len(sp) - 1):
                fa.h.face("Accent", [sp[0], sp[i], sp[i + 1]], fa.p(u, top - 1, n - 1))
    if floats:
        for k in (-1, 0, 1):
            fa.box("Trim", u + k * 1.3 - 0.3, u + k * 1.3 + 0.3, top - 0.9, top - 0.3, n - 0.3, n + 0.3, {"b"})


def sign_board(fa, u, v, w=2.4, hgt=1.6, n=2.6, slot="Trim"):
    arm = v + hgt / 2 + 0.75
    fa.box("Wood", u - 0.15, u + 0.15, arm, arm + 0.3, 0, n, {"in", "b"})
    for s_ in (-1, 1):
        fa.box("Wood", u + s_ * (w / 2 - 0.35) - 0.06, u + s_ * (w / 2 - 0.35) + 0.06, v + hgt / 2, arm, n - 0.45, n - 0.33, {"b", "t"})
    fa.box(slot, u - w / 2, u + w / 2, v - hgt / 2, v + hgt / 2, n - 0.5, n - 0.25, {"b"})


def lantern(fa, u, v):
    """Lanterne suspendue à un bras : bras, chapeau, verre."""
    fa.box("Wood", u - 0.16, u + 0.16, v, v + 0.32, 0, 1.7, {"in", "b"})
    fa.box("Wood", u - 0.55, u + 0.55, v - 0.25, v, 0.95, 1.7, {"b"})
    fa.box("Glass", u - 0.42, u + 0.42, v - 1.35, v - 0.25, 1.0, 1.65, {"t"})


def awning(fa, u0, u1, v, depth=3.0):
    fa.prof("Accent", u0, u1, [(0, v + 1.1), (depth, v - 0.2), (depth, v - 0.55), (0, v + 0.75)], {"e3", "e1"})
    for u in (u0 + 0.2, u1 - 0.2):
        fa.box("Wood", u - 0.17, u + 0.17, Z0, v - 0.55, depth - 0.45, depth - 0.1, {"b"})


def balcony(fa, u0, u1, zb, n=1.5):
    fa.box("Wood", u0, u1, zb - 0.45, zb + 0.15, 0, n, {"in", "b"})
    rail = zb + 2.4
    for u in [u0 + 0.15 + (u1 - u0 - 0.3) * i / max(2, int((u1 - u0) / 1.5)) for i in range(max(2, int((u1 - u0) / 1.5)) + 1)]:
        fa.box("Wood", u - 0.12, u + 0.12, zb + 0.15, rail, n - 0.25, n - 0.01, {"b", "t"})
    fa.box("Wood", u0, u1, rail, rail + 0.25, n - 0.3, n, {"b"})
    for s, (a, b) in ((0, (u0, u0 + 0.25)), (1, (u1 - 0.25, u1))):
        fa.box("Wood", a, b, zb + 0.15, rail, 0.0, n, {"in", "b", "t"})


window_fn = window


# ------------------------------------------------------------------------------------------------ toit
def tile_rows(n, th, alt=0.7):
    """n rangs de tuiles posés l'un sur l'autre : chaque rang est une bande en relief dont la lèvre inférieure fait l'ombre."""
    return tuple((k / n, (k + 1) / n, th if k % 2 == 0 else th * alt) for k in range(n))


def roof_layers(kind, span, rh, ov):
    pan = math.hypot(span + ov, rh)
    if kind == "thatch":
        return tile_rows(max(3, int(pan / 3.0)), 0.6, 0.7)
    return tile_rows(max(4, int(pan / 1.8)), 0.3, 0.7)


def roof_rows(h, a0, a1, b0, b1, n, th, up, slot="Roof"):
    """Rangs en relief sur un pan plan : a0-a1 = égout, b0-b1 = faîte, up = normale sortante."""
    up = V3(up).normalized()
    a0, a1, b0, b1 = V3(a0), V3(a1), V3(b0), V3(b1)
    for k in range(n):
        t0, t1 = k / n, (k + 1) / n
        p0, p1, q0, q1 = a0.lerp(b0, t0), a1.lerp(b1, t0), a0.lerp(b0, t1), a1.lerp(b1, t1)
        h.solid(slot, [p0, p1, q1, q0], up * (th if k % 2 == 0 else th * 0.7), {"c0", "s1", "s2", "s3"})


class Roof:
    def __init__(self, h, w, d, ze, ridge, rh, ov_s, ov_e, thick, hw=None, hd=None, c=(0.0, 0.0)):
        self.c = c
        self.h, self.ze, self.ridge, self.rh, self.t = h, ze, ridge, rh, thick
        hw = hw if hw is not None else w / 2
        hd = hd if hd is not None else d / 2
        # a : le long du faîtage, b : travers
        self.hs = hd if ridge == "x" else hw  # demi-portée
        self.hl = hw if ridge == "x" else hd  # demi-longueur du faîtage
        self.ov_s, self.ov_e = ov_s, ov_e
        self.slope = rh / self.hs
        self.zr = ze + rh + thick  # dessus du faîtage

    def P(self, a, b, z):
        return (self.c[0] + a, self.c[1] + b, z) if self.ridge == "x" else (self.c[0] + b, self.c[1] + a, z)

    def top(self, b):  # z du dessus à la distance b du faîtage (b >= 0)
        return self.zr - b * self.slope

    def slab(self, s, layer=None):
        """Pente s (+1/-1). layer = (t0, t1, epaisseur) : bande posée sur la pente (de la gouttière vers le faîtage)."""
        L = self.hl + self.ov_e
        bo = self.hs + self.ov_s
        if layer is None:
            pts = [(s * bo, self.top(bo)), (0, self.zr), (0, self.zr - self.t), (s * bo, self.top(bo) - self.t)]
            skip = {"s1"}
        else:
            t0, t1, th = layer
            nrm = V3((self.slope, 1.0)).normalized()  # normale de la pente (travers, z), côté +b
            def pt(t):
                b = bo * (1 - t)
                return (b, self.top(b))
            p0, p1 = pt(t0), pt(t1)
            o = (nrm.x * th, nrm.y * th)
            pts = [(s * (p0[0] + o[0]), p0[1] + o[1]), (s * (p1[0] + o[0]), p1[1] + o[1]), (s * p1[0], p1[1]), (s * p0[0], p0[1])]
            skip = {"s1", "s2", "c0", "c1"}
        poly = [self.P(-L, b, z) for b, z in pts]
        vec = (2 * L, 0, 0) if self.ridge == "x" else (0, 2 * L, 0)
        self.h.solid("Roof", poly, vec, skip)

    def build(self, layers=(), ridge_cap=True, barge=True, thatch=False):
        for s in (-1, 1):
            self.slab(s)
            for lay in layers:
                self.slab(s, lay)
        L = self.hl + self.ov_e
        if ridge_cap:
            z = self.zr
            if thatch:  # faîtage de chaume : gros boudin, bords en escalier
                poly = [self.P(-L - 0.3, -1.5, z - 0.9), self.P(-L - 0.3, -1.05, z + 0.55), self.P(-L - 0.3, 0, z + 1.15), self.P(-L - 0.3, 1.05, z + 0.55), self.P(-L - 0.3, 1.5, z - 0.9)]
                slot = "Roof"
            else:      # faîtière : tuiles arrondies, sombres
                poly = [self.P(-L - 0.2, -1.15, z - 0.35), self.P(-L - 0.2, -0.65, z + 0.55), self.P(-L - 0.2, 0.65, z + 0.55), self.P(-L - 0.2, 1.15, z - 0.35)]
                slot = "Wood"
            vec = (2 * L + 0.6, 0, 0) if self.ridge == "x" else (0, 2 * L + 0.6, 0)
            self.h.solid(slot, poly, vec, {"s%d" % (len(poly) - 1)})
        if barge:  # planches de rive sur les pignons (4 pentes) : fines, foncées
            bo = self.hs + self.ov_s
            for e in (-1, 1):
                for s in (-1, 1):
                    a0, a1 = e * (L - 0.05), e * (L + 0.3)
                    pts = [(s * bo, self.top(bo) + 0.35), (0, self.zr + 0.35), (0, self.zr - 0.25), (s * bo, self.top(bo) - self.t - 0.45)]
                    poly = [self.P(a0, b, z) for b, z in pts]
                    vec = (a1 - a0, 0, 0) if self.ridge == "x" else (0, a1 - a0, 0)
                    self.h.solid("Wood", poly, vec, {"s1"})

    def rafters(self, sides=(1,), step=2.1):
        """Bouts de chevrons sous l'avant-toit."""
        bo = self.hs + self.ov_s
        under = lambda b: self.top(b) - self.t
        n = int((2 * self.hl) / step)
        for sd in sides:
            pts = [(sd * (bo + 0.1), under(bo + 0.1)), (sd * (bo - 1.2), under(bo - 1.2)), (sd * (bo - 1.2), under(bo - 1.2) - 0.5), (sd * (bo + 0.1), under(bo + 0.1) - 0.5)]
            for i in range(n):
                a = -self.hl + (2 * self.hl) * (i + 0.5) / n
                poly = [self.P(a - 0.17, b, z) for b, z in pts]
                vec = (0.34, 0, 0) if self.ridge == "x" else (0, 0.34, 0)
                self.h.solid("Wood", poly, vec, {"s0"})

    def gables(self, wall_slot):
        """Triangles de pignon sous le toit (indépendant du sens du faîtage)."""
        for e in (-1, 1):
            self.h.tri(wall_slot, self.P(e * self.hl, -self.hs, self.ze), self.P(e * self.hl, self.hs, self.ze), self.P(e * self.hl, 0, self.ze + self.rh), self.P(0, 0, self.ze))


# ================================================================================================ FAMILLE « village »
# Générateur à graine fixe : plan (rectangle, L, T), étages, toiture (pignon ou croupe), façade, annexes ; trois styles
# (cote = Anse, port = Mareval, plaine). Sortie : 3 pièces (Murs, Toit, Vitres), couleurs par sommet, version lointaine.
def pick(r, seq):
    return seq[r.randrange(len(seq))]


def cyc(r, seq):
    """Choix qui parcourt la liste selon l'indice du modèle (variété garantie sur une série)."""
    return seq[(getattr(r, "idx", 0) + getattr(r, "sx", 0)) % len(seq)]


STY = {
    "cote": dict(W=[12, 16, 16, 20, 24], D=[8, 12, 12, 16], fl=[1, 1, 2, 2, 3], pL=0.42, hip=0.08, jet=0.4, timber=0.5, quoin=0.45, stonebase=0.65, shut=0.9, thatch=0.0,
                 extras=["net", "barrels", "crate", "lantern", "sign", "buoys", "ivy", "flowers"], climats="côte, bourg côtier, falaises"),
    "port": dict(W=[12, 16, 16, 20, 24], D=[8, 12, 12, 16], fl=[1, 2, 2, 3], pL=0.35, hip=0.0, jet=0.3, timber=0.0, quoin=0.0, stonebase=0.0, shut=0.7, thatch=0.0,
                 extras=["net", "barrels", "crate", "lantern", "hoist", "ropes", "sign", "buoys", "barrels"], climats="port, quais, estuaire"),
    "plaine": dict(W=[16, 16, 20, 24], D=[12, 12, 16], fl=[1, 1, 2], pL=0.38, hip=0.4, jet=0.0, timber=0.55, quoin=0.1, stonebase=0.3, shut=0.8, thatch=0.5,
                   extras=["barrels", "crate", "lantern", "woodpile", "haystack", "sign", "ivy", "woodpile"], climats="plaine, village agricole, campagne"),
}
PALS = {
    "cote": dict(Wall=[(238, 214, 150), (232, 170, 120), (170, 204, 220), (244, 232, 204), (212, 176, 100), (190, 214, 176), (226, 150, 122), (240, 238, 226)],
                 Stone=[(206, 194, 168), (198, 178, 144), (190, 186, 174), (196, 176, 156)], Wood=[(96, 66, 44), (104, 68, 44), (88, 60, 44)],
                 Roof=[(204, 92, 54), (186, 76, 50), (218, 118, 60), (170, 70, 52), (196, 100, 58)],
                 Door=[(80, 112, 124), (128, 58, 48), (52, 94, 124), (72, 108, 92), (156, 102, 58)],
                 Trim=[(64, 122, 138), (60, 112, 98), (200, 84, 66), (92, 136, 152), (70, 100, 150), (236, 226, 200)], Accent=[(226, 206, 160), (206, 124, 92), (214, 196, 150)]),
    "port": dict(Wall=[(142, 172, 182), (214, 186, 132), (184, 98, 80), (130, 160, 138), (208, 208, 200), (104, 84, 70), (198, 150, 120), (160, 176, 196)],
                 Stone=[(70, 60, 54), (66, 58, 52)], Wood=[(84, 64, 50), (78, 60, 48), (90, 70, 54)],
                 Roof=[(98, 110, 130), (108, 116, 132), (88, 102, 124), (112, 100, 98)],
                 Door=[(178, 72, 60), (70, 104, 118), (226, 214, 184), (200, 164, 90), (60, 98, 122)],
                 Trim=[(234, 228, 208), (226, 220, 200), (200, 80, 64), (240, 232, 214)], Accent=[(210, 192, 148), (200, 176, 130), (188, 90, 70)]),
    "plaine": dict(Wall=[(236, 222, 190), (186, 108, 82), (222, 190, 120), (176, 200, 160), (230, 200, 150), (206, 160, 108)],
                   Stone=[(150, 142, 130), (138, 130, 120), (160, 150, 132)], Wood=[(84, 60, 44), (72, 52, 38), (92, 66, 46)],
                   Roof=[(186, 80, 54), (158, 66, 50), (132, 84, 56), (200, 108, 62)], Door=[(104, 68, 44), (60, 96, 70), (120, 56, 48), (70, 100, 120)],
                   Trim=[(88, 120, 84), (70, 104, 130), (140, 70, 58), (226, 214, 180)], Accent=[(228, 214, 170), (180, 140, 80), (196, 100, 70)]),
}
THATCH = [(196, 164, 96), (176, 142, 80), (206, 178, 110)]
GLASS = (255, 214, 140)


def style_pal(style, r, thatch=False):
    P = {k: pick(r, v) for k, v in PALS[style].items()}
    P["Glass"] = GLASS
    P["Leaf"] = pick(r, [(84, 122, 66), (98, 134, 70), (72, 110, 70), (110, 136, 64)])
    if thatch:
        P["Roof"] = pick(r, THATCH)
    if style == "port" and sum(P["Wall"]) < 330:  # mur goudronné : huisseries claires obligatoires
        P["Trim"] = (226, 214, 184)
    return P


class Wing:
    def __init__(s, x0, x1, y0, y1, fl, ridge, rh, roof="gable", jet=0.0, walls=("Wall",), roof_y=None):
        s.x0, s.x1, s.y0, s.y1, s.fl, s.ridge, s.rh, s.roof, s.jet, s.walls = x0, x1, y0, y1, fl, ridge, rh, roof, jet, walls
        s.cx, s.cy, s.w, s.d = (x0 + x1) / 2, (y0 + y1) / 2, x1 - x0, y1 - y0
        s.roof_y = roof_y  # (ycut0, ycut1) : portion de toit réellement construite le long de y pour une aile à faîtage y
        s.ze = Z0 + STOREY * fl

    def inside(s, x, y, m=0.0):
        return s.x0 - m < x < s.x1 + m and s.y0 - m < y < s.y1 + m


def hip_roof(h, wg, ov, t, rh, rows=None):
    ze = wg.ze
    hw, hd = wg.w / 2, wg.d / 2
    slope = rh / min(hw, hd)
    zo = ze - ov * slope
    x0, x1, y0, y1 = wg.x0 - ov, wg.x1 + ov, wg.y0 - ov, wg.y1 + ov
    zr = ze + rh + t
    if wg.w >= wg.d:
        a = (wg.w - wg.d) / 2
        R0, R1 = V3((wg.cx - a, wg.cy, zr)), V3((wg.cx + a, wg.cy, zr))
    else:
        a = (wg.d - wg.w) / 2
        R0, R1 = V3((wg.cx, wg.cy - a, zr)), V3((wg.cx, wg.cy + a, zr))
    c = V3((wg.cx, wg.cy, ze))
    A, B, C_, D_ = V3((x0, y0, zo + t)), V3((x1, y0, zo + t)), V3((x1, y1, zo + t)), V3((x0, y1, zo + t))
    for quad in ([D_, C_, R1, R0], [B, A, R0, R1], [A, D_, R0], [C_, B, R1]):
        h.face("Roof", quad, c)
    for p0, p1 in ((A, B), (B, C_), (C_, D_), (D_, A)):  # jupe d'avant-toit : épaisseur
        h.face("Roof", [p0, p1, p1 - V3((0, 0, t + 0.2)), p0 - V3((0, 0, t + 0.2))], c)
    h.face("Roof", [A - V3((0, 0, t + 0.2)), B - V3((0, 0, t + 0.2)), C_ - V3((0, 0, t + 0.2)), D_ - V3((0, 0, t + 0.2))], V3((wg.cx, wg.cy, ze + 20)))
    if rows:
        n, th = rows
        for a0, a1, b0, b1 in ((D_, C_, R0, R1), (B, A, R1, R0), (A, D_, R0, R0), (C_, B, R1, R1)):
            nrm = (a1 - a0).cross(b0 - a0)
            fc = (a0 + a1 + b0 + b1) / 4
            if nrm.length < 1e-6:
                nrm = (a1 - a0).cross(((b0 + b1) / 2) - a0)
            if nrm.dot(fc - c) < 0:
                nrm = -nrm
            roof_rows(h, a0, a1, b0, b1, n, th, nrm)
    return zr


def roof_z(wg, x, y, rf):
    """Hauteur du dessus du toit en (x, y) pour une aile."""
    if wg.roof == "hip":
        sl = wg.rh / min(wg.w / 2, wg.d / 2)
        return wg.ze + 0.55 + min(wg.rh, sl * min(x - wg.x0, wg.x1 - x, y - wg.y0, wg.y1 - y))
    b = abs(y - wg.cy) if wg.ridge == "x" else abs(x - wg.cx)
    return rf.top(min(b, rf.hs))


def build_wing(h, wg, ov_s, ov_e, t, layers):
    x0, x1, y0, y1 = wg.x0, wg.x1, wg.y0, wg.y1
    if not getattr(wg, "stilts", False):
        h.box("Stone", (x0 - 0.5, y0 - 0.5, -3), (x1 + 0.5, y1 + 0.5, Z0), {"-z"})
        h.box("Stone", (x0 - 0.3, y0 - 0.3, Z0), (x1 + 0.3, y1 + 0.3, Z0 + 0.6), {"-z"})
    for i in range(wg.fl):
        zb, zt = Z0 + STOREY * i, Z0 + STOREY * (i + 1)
        j = wg.jet if i >= 1 else 0.0
        slot = wg.walls[0] if i == 0 else wg.walls[-1]
        h.box(slot, (x0, y0 - j, zb), (x1, y1 + j, zt), {"+z"})
        if i >= 1 and j:
            h.box("Wood", (x0 - 0.25, y0 - j - 0.25, zb - 0.55), (x1 + 0.25, y1 + j + 0.25, zb + 0.25), set())
    belt = getattr(wg, "belt", None)
    if belt and wg.fl >= 2 and not wg.jet:
        for i in range(1, wg.fl):
            zb = Z0 + STOREY * i
            h.box(belt, (x0 - 0.25, y0 - 0.25, zb - 0.3), (x1 + 0.25, y1 + 0.25, zb + 0.3), set())
    cor = getattr(wg, "corners", None)
    if cor:
        for cxp, cyp, sx_, sy_ in ((x0, y0, 1, 1), (x1, y0, -1, 1), (x0, y1, 1, -1), (x1, y1, -1, -1)):
            ax, bx = sorted((cxp - sx_ * 0.12, cxp + sx_ * 0.6))
            ay, by = sorted((cyp - sy_ * 0.12, cyp + sy_ * 0.6))
            h.box(cor, (ax, ay, Z0 + 0.6), (bx, by, wg.ze), {"-z", "+z"})
    jj = wg.jet if wg.fl > 1 else 0.0
    thatch_k = layers if isinstance(layers, str) else None
    if wg.roof == "hip":
        rows = None
        if thatch_k:
            pan = math.hypot(min(wg.w, wg.d) / 2 + ov_s, wg.rh)
            rows = (max(3, int(pan / 3.0)), 0.6) if thatch_k == "thatch" else (max(4, int(pan / 1.8)), 0.3)
        hip_roof(h, wg, ov_s, t, wg.rh, rows)
        return None
    if wg.ridge == "x":
        w_, d_, c_ = wg.w, wg.d + 2 * jj, (wg.cx, wg.cy)
        rf = Roof(h, w_, d_, wg.ze, "x", wg.rh, ov_s, ov_e, t, w_ / 2, d_ / 2, c_)
    else:
        ya, yb = wg.roof_y if wg.roof_y else (y0 - jj, y1 + jj)
        w_, d_, c_ = wg.w, yb - ya, (wg.cx, (ya + yb) / 2)
        rf = Roof(h, w_, d_, wg.ze, "y", wg.rh, ov_s, ov_e, t, w_ / 2, d_ / 2, c_)
    if thatch_k:
        layers = roof_layers(thatch_k, rf.hs, wg.rh, ov_s)
    rf.build(layers=layers, thatch=(thatch_k == "thatch"))
    rf.gables(wg.walls[-1])
    return rf


def dormer2(h, rf, wg, ux, wall):
    yf = wg.cy + rf.hs - 2.8
    zf = rf.top(yf - wg.cy) - rf.t
    z0, z1 = zf - 0.3, zf + 3.9
    h.box(wall, (ux - 1.8, yf - 3.0, z0), (ux + 1.8, yf, z1), {"-z", "+z"})
    h.tri(wall, (ux - 1.8, yf, z1), (ux + 1.8, yf, z1), (ux, yf, z1 + 1.7), (ux, yf - 1, z1))
    for s_ in (-1, 1):
        h.solid("Roof", [(ux + s_ * 2.3, yf + 0.6, z1 - 0.15), (ux, yf + 0.6, z1 + 2.0), (ux, yf + 0.6, z1 + 1.6), (ux + s_ * 2.3, yf + 0.6, z1 - 0.55)], (0, -3.7, 0), {"s1"})
    window(Fa(h, "front", yf), ux, z0 + 2.1, wd=2.0, ht=2.8, shut=False, bars=True, sill=False)


def ribs(fa, zb, zt, L):
    k = int((zt - zb - 1.2) / 1.7)
    for i in range(k):
        v = zb + 1.0 + i * 1.7
        fa.box("Wood", -L / 2 + 0.2, L / 2 - 0.2, v, v + 0.3, 0, 0.14, {"in", "b", "l", "r"})


def haystack(h, x, y, r=1.9):
    ring = lambda rr, zz: [(x + rr * math.cos(i * math.tau / 6), y + rr * math.sin(i * math.tau / 6), zz) for i in range(6)]
    a, b, c = ring(r, 0), ring(r * 0.95, r * 0.9), ring(0.2, r * 1.9)
    cen = V3((x, y, 1.2))
    for p, q in ((a, b), (b, c)):
        for i in range(6):
            h.face("Accent", [p[i], p[(i + 1) % 6], q[(i + 1) % 6], q[i]], cen)


def hoist(fa, u, zt):
    fa.box("Wood", u - 0.25, u + 0.25, zt - 0.3, zt + 0.3, 0, 3.4, {"in", "b"})
    fa.box("Accent", u - 0.08, u + 0.08, zt - 4.8, zt - 0.3, 3.1, 3.25, {"b", "t"})
    fa.box("Wood", u - 0.5, u + 0.5, zt - 5.7, zt - 4.8, 2.7, 3.6, {"b"})


def ropes(fa, u0, u1, v):
    fa.box("Accent", u0, u1, v, v + 0.25, 0.1, 0.5, {"in", "b"})
    for u in (u0 + 0.5, (u0 + u1) / 2, u1 - 0.5):
        fa.box("Accent", u - 0.14, u + 0.14, v - 1.2, v, 0.1, 0.5, {"in", "b", "t"})


def gen_house(style, r, kind="maison", force=None):
    """Retourne (House, info). kind : maison | boutique."""
    S = STY[style]
    f = force or {}
    W, D, fl = f.get("W", pick(r, S["W"])), f.get("D", pick(r, S["D"])), f.get("fl", pick(r, S["fl"]))
    if kind == "boutique":
        fl = max(fl, 2) if r.random() < 0.7 else fl
        W = max(W, 16)
    shape = f.get("shape")
    if shape is None:
        shape = "rect"
        if W >= 16 and D >= 12 and r.random() < S["pL"]:
            shape = pick(r, ["L", "L", "T"])
    pitch = r.uniform(0.8, 1.05)
    thatch = r.random() < S["thatch"]
    P = style_pal(style, r, thatch)
    P.update(f.get("pal", {}))
    jet = S["jet"] if (r.random() < S["jet"] and fl >= 2 and shape == "rect") else 0.0
    jet = 0.6 if (jet or f.get("jet")) and shape == "rect" else 0.0
    stone = r.random() < S["stonebase"] and fl >= 1
    walls = ("Stone", "Wall") if stone and fl > 1 else ("Wall",)
    if stone and fl == 1 and r.random() < 0.3:
        walls = ("Stone",)
    ridge = "x" if (W >= D and r.random() < 0.7) or (W < D and r.random() < 0.3) else "y"
    hip = ridge == ("x" if W >= D else "y") and shape == "rect" and r.random() < S["hip"] and not jet
    wings = []
    if shape == "rect":
        hs = (D / 2 + jet) if ridge == "x" else W / 2
        wings.append(Wing(-W / 2, W / 2, -D / 2, D / 2, fl, ridge, pitch * hs, "hip" if hip else "gable", jet, walls))
        door_w = wings[0]
    else:
        proj = pick(r, [4, 8]) if D >= 16 else 4
        ym = D / 2 - proj
        main = Wing(-W / 2, W / 2, -D / 2, ym, fl, "x", pitch * (ym + D / 2) / 2, "gable", 0.0, walls)
        Ww = pick(r, [8, 8, 12]) if W >= 20 else 8
        fl_w = fl if (fl == 1 or r.random() < 0.55) else fl - 1
        if shape == "L":
            side = pick(r, [-1, 1])
            xa = -W / 2 if side < 0 else W / 2 - Ww
        else:
            xa = -Ww / 2 + 2 * pick(r, [-1, 0, 1]) if W >= 20 else -Ww / 2
        rh_w = min(pitch * Ww / 2, (main.rh * 0.86 if fl_w == fl else main.rh * 1.4))
        ycut = main.cy if fl_w == fl else ym
        wing = Wing(xa, xa + Ww, ym - 4, D / 2, fl_w, "y", rh_w, "gable", 0.0, walls[-1:] if fl_w == 1 else walls, roof_y=(ycut, D / 2))
        wings = [main, wing]
        door_w = wing
    for wg_ in wings:
        wg_.belt = "Trim" if style == "port" else "Wood"
        wg_.corners = "Trim" if style == "port" else None
    lift = 0.0
    if style == "port" and shape == "rect" and fl <= 2 and not jet and kind != "boutique" and f.get("stilts", r.random() < 0.38):
        lift = 3.4
        wings[0].stilts = True
    Hh = House(f"{style}_{kind}")
    ov_s, ov_e = (1.7, 1.2) if not thatch else (2.0, 1.4)
    t = 1.1 if thatch else 0.55
    layers = "thatch" if thatch else "tile"
    for wg_ in wings:
        wg_.stilts = bool(getattr(wg_, "stilts", False))
    rfs = [build_wing(Hh, wg, ov_s, ov_e, t, layers) for wg in wings]
    mainw, mrf = wings[0], rfs[0]
    # porte sur le bord avant, dans l'aile la plus avancée
    Lw = door_w.w
    ud = 0.0 if Lw < 10 else pick(r, [-1, 1]) * r.randrange(1, int(Lw / 2 - 3.5) + 1) * 1.0
    if kind == "boutique":
        ud = pick(r, [-1, 1]) * (Lw / 2 - 4.5)
    jetd = door_w.jet if door_w.fl > 1 else 0.0
    front_fa = lambda wg, st: Fa(Hh, "front", wg.d / 2 + (wg.jet if st >= 1 else 0.0), (wg.cx, wg.cy))
    use_porch = (not lift) and kind == "maison" and r.random() < 0.3 and door_w.fl >= 1
    door(front_fa(door_w, 0), ud, hood=(not use_porch) and bool(not jetd and fl == 1 or r.random() < 0.3), steps=not lift)
    door_x = door_w.cx + ud
    # ------------------------------------------------ éléments facultatifs, par priorité, sous budget
    budget = f.get("budget", 900 if (fl == 1 and W * D <= 192 and shape == "rect") else 1200)
    feats = []
    info_budget = budget
    budget -= int(os.environ.get("BF_RESERVE", "150"))  # réserve : fond, doubles d'envers (backfix) ajoutés à l'export
    if lift:
        budget -= 120  # réserve pour les poteaux et l'escalier, posés après coup
    annex, volumes = [], []
    mw = wings[0]
    if shape == "rect" and not lift:
        pa, pe, pt = {"cote": (0.34, 0.3, 0.22), "port": (0.5, 0.34, 0.0), "plaine": (0.6, 0.14, 0.05)}[style]
        ds = 1 if door_x >= 0 else -1
        used = set()
        if kind == "maison" and W >= 16 and D >= 12 and r.random() < pt:
            used.add("tourelle")
        if fl >= 2 and D >= 12 and r.random() < pe:
            used.add("escalier")
        if W >= 12 and r.random() < pa:
            used.add("appentis")
        if len(used) > 2:
            used.discard("tourelle")
        if "tourelle" in used:
            R = 3.2
            tx, ty = -ds * (W / 2 - 0.4), mw.y1 - 0.4
            ztop_t = mw.ze + 3.2
            annex.append(Wing(tx - R - 0.5, tx + R + 0.5, ty - R - 0.5, ty + R + 0.5, 9, "x", 1, "gable"))
            feats.append(("tourelle", lambda tx=tx, ty=ty, R=R, zt_=ztop_t: turret(Hh, tx, ty, zt_, R, walls[-1], R * 2.6)))
            volumes.append("tourelle")
        sside = ds if "tourelle" in used else pick(r, [-1, 1])
        if "escalier" in used:
            run = max(0.5, min(0.74, (D - 1.0 - 3.2 - 2.2) / max(6, int((Z0 + STOREY) / 0.95))))
            ys_ = mw.y1 - 1.6
            nst = max(6, int((Z0 + STOREY) / 0.95))
            y_end = ys_ - nst * run - 3.6
            xw_ = mw.x1 if sside > 0 else mw.x0
            if y_end > mw.y0 + 0.6:
                annex.append(Wing(min(xw_, xw_ + sside * 3.4) - 0.1, max(xw_, xw_ + sside * 3.4) + 0.1, y_end - 0.3, ys_ + 0.3, 9, "x", 1, "gable"))
                feats.append(("escalier", lambda: outer_stair(Hh, mw, sside, ys_, Z0 + STOREY - 0.5, style, run)))
                volumes.append("escalier")
            else:
                used.discard("escalier")
        if "appentis" in used:
            lside = -sside if "escalier" in used else pick(r, [-1, 1])
            if "tourelle" in used and lside == -ds:
                lside = ds
            if not ("escalier" in used and lside == sside):
                ly1 = mw.y1 - 3.8
                ly0 = max(mw.y0 + 1.2, ly1 - min(10.0, D * 0.62))
                if ly1 - ly0 >= 5.0:
                    dep = pick(r, [4.8, 5.6])
                    xw_ = mw.x1 if lside > 0 else mw.x0
                    annex.append(Wing(min(xw_, xw_ + lside * dep) - 0.1, max(xw_, xw_ + lside * dep) + 0.1, ly0, ly1, 1, "x", 1, "gable"))
                    lslot = "Wood" if style != "cote" else "Wall"
                    feats.append(("appentis", lambda lside=lside, ly0=ly0, ly1=ly1, dep=dep, lslot=lslot: lean_to(Hh, mw, lside, ly0, ly1, dep, 9.2, 7.2, lslot)))
                    volumes.append("appentis")
    if use_porch:
        feats.append(("porche", lambda: porch(front_fa(door_w, 0), ud)))
        volumes.append("porche")
    nch = 1 if W < 20 else r.choice([1, 2])
    for _ in range(nch):
        cx_ = mainw.cx + r.uniform(-mainw.w / 2 + 3, mainw.w / 2 - 3)
        cy_ = mainw.cy + (r.uniform(-1, 1) if mainw.ridge == "x" else 0)
        if mainw.ridge == "y":
            cx_, cy_ = mainw.cx + r.uniform(-1, 1), mainw.cy + r.uniform(-mainw.d / 2 + 3, mainw.d / 2 - 3)
        zr = roof_z(mainw, cx_, cy_, mrf)
        top = (mrf.zr if mrf else zr) + 3.3
        ck = r.randrange(4)
        feats.append(("cheminee", lambda cx_=cx_, cy_=cy_, zr=zr, top=top, ck=ck: chimney(Hh, cx_, cy_, zr - 3.0, max(top, zr + 3.0), kind=ck)))
    if mrf is not None and r.random() < 0.4:
        sg = pick(r, [-1, 1])
        if mainw.ridge == "x":
            feats.append(("girouette", lambda: vane(Hh, mainw.cx + sg * (mainw.w / 2 - 0.4), mainw.cy, mrf.zr + 0.2)))
        else:
            feats.append(("girouette", lambda: vane(Hh, mainw.cx, mrf.c[1] + sg * (mrf.hl - 0.4), mrf.zr + 0.2)))
    # fenêtres : grille serrée (une baie tous les ~5 studs), comme les façades de référence
    shut = r.random() < S["shut"]
    flowers = r.random() < (0.65 if style != "port" else 0.3)
    wl, groups = [], {}
    for wi, wg in enumerate(wings):
        for face in ("front", "right", "left", "back"):
            L = wg.w if face in ("front", "back") else wg.d
            n = max(1, int((L - 1.6) // 5.0))
            for st in range(wg.fl):
                half = (wg.d / 2 + (wg.jet if st >= 1 else 0.0)) if face in ("front", "back") else wg.w / 2
                fa = Fa(Hh, face, half, (wg.cx, wg.cy))
                for k in range(n):
                    u = -L / 2 + (k + 0.5) * L / n
                    q = fa.p(u, 0, 0)
                    if any(o.inside(q.x, q.y, 1.9) for oi, o in enumerate(wings + annex) if oi != wi and not (o.fl < wg.fl and st >= o.fl)):
                        continue
                    if face == "front" and st == 0 and wg is door_w and abs(q.x - door_x) < (5.4 if use_porch else 3.8):
                        continue
                    if kind == "boutique" and face == "front" and st == 0 and wg is door_w:
                        continue
                    wl.append([0 if face == "front" else 1, face, wi, st, fa, u, Z0 + STOREY * st + 6.2, L])
                    groups.setdefault((wi, face, st), []).append(u)
    # oriel (fenêtre en saillie) sur un étage de la façade avant
    if fl >= 2 and r.random() < 0.38:
        cand = [e for e in wl if e[1] == "front" and e[3] >= 1 and e[2] == wings.index(door_w)]
        if cand:
            e = pick(r, cand)
            wl.remove(e)
            groups[(e[2], "front", e[3])].remove(e[5])
            feats.append(("oriel", lambda e=e: oriel(Hh, e[4], e[5], Z0 + STOREY * e[3])))
    for prio, face, wi, st, fa, u, zc, L in sorted(wl, key=lambda e: e[0]):
        mf = face == "front"
        feats.append((f"fen_{face}{wi}{st}", lambda fa=fa, u=u, zc=zc, mf=mf: window(fa, u, zc, shut=shut and mf, bars=True, sill=True, flower=(flowers and mf and zc > Z0 + 3 and r.random() < 0.75))))
    if kind == "boutique":
        feats.insert(1, ("devanture", lambda: shopfront(Hh, front_fa(door_w, 0), ud, Lw, P, r)))
    # colombage sur toutes les faces d'étages en enduit
    if S["timber"] and r.random() < S["timber"] + 0.4:
        for (wi, face, st), us in sorted(groups.items(), key=lambda kv: (kv[0][1] != "front", kv[0][2], kv[0][0])):
            wg = wings[wi]
            if wg.walls[min(st, len(wg.walls) - 1)] != "Wall":
                continue
            L = wg.w if face in ("front", "back") else wg.d
            half = (wg.d / 2 + (wg.jet if st >= 1 else 0.0)) if face in ("front", "back") else wg.w / 2
            fa = Fa(Hh, face, half, (wg.cx, wg.cy))
            us = sorted(us)
            posts = [(us[k] + us[k + 1]) / 2 for k in range(len(us) - 1)]
            zb, zt = Z0 + STOREY * st, Z0 + STOREY * (st + 1)
            feats.insert(len(feats) // 3 if face != "front" else 1, (f"colombage_{face}{wi}{st}", lambda fa=fa, zb=zb, zt=zt, L=L, posts=posts, us=us: timber(fa, zb, zt, L / 2, posts, [(u, 2.8, zb + 6.2 - 2.3 - 0.65) for u in us])))
    if style == "port" and r.random() < 0.8:
        for i in range(fl):
            feats.append((f"bardage{i}", lambda i=i: ribs(front_fa(mainw, i), Z0 + STOREY * i, Z0 + STOREY * (i + 1), mainw.w)))
    if mrf and mainw.ridge == "x" and wings == [mainw]:
        nd = 1 if mainw.w < 16 else (2 if mainw.w < 24 else 3)
        if r.random() < 0.7:
            for k in range(nd):
                ux = -mainw.w / 2 + (k + 0.5) * mainw.w / nd
                feats.append((f"lucarne{k}", lambda ux=ux: dormer2(Hh, mrf, mainw, mainw.cx + ux, mainw.walls[-1])))
    if S["quoin"] and r.random() < S["quoin"]:
        feats.append(("quoins", lambda: quoins(front_fa(mainw, 0), Z0 + 0.7, Z0 + STOREY, mainw.w / 2, 3)))
    if mrf and jet:
        feats.append(("corbeaux", lambda: corbels(front_fa(mainw, 0), Z0 + STOREY, [-mainw.w / 2 + 1.8, -mainw.w / 2 + 5.4, mainw.w / 2 - 5.4, mainw.w / 2 - 1.8])))
    if stone and walls[0] == "Wall" and style != "port":
        feats.append(("soubassement", lambda: stone_courses(front_fa(door_w, 0), Lw, r, (ud - 3.3, ud + 3.3))))
    xs = list(S["extras"])
    r.shuffle(xs)
    fa0 = Fa(Hh, "front", door_w.d / 2, (door_w.cx, door_w.cy))
    for xname in xs[:4]:
        side = pick(r, [-1, 1])
        uu = ud + side * (r.uniform(4.6, 6.2))
        uu = max(-Lw / 2 + 1.8, min(Lw / 2 - 1.8, uu))
        if abs(uu - ud) < 4.0 and xname in ("net", "barrels", "crate", "buoys", "woodpile", "sign", "ropes", "lantern"):
            continue
        if xname == "net":
            feats.append(("net", lambda uu=uu: net_rack(fa0, uu)))
        elif xname == "barrels":
            feats.append(("barrels", lambda uu=uu: [barrel(Hh, fa0.p(uu + k * 1.9, 0, 1.8).x, fa0.p(uu + k * 1.9, 0, 1.8).y) for k in range(r.choice([1, 2]))]))
        elif xname == "crate":
            feats.append(("crate", lambda uu=uu: (crate(Hh, fa0.p(uu, 0, 1.7).x, fa0.p(uu, 0, 1.7).y), crate(Hh, fa0.p(uu, 0, 1.7).x + 0.2, fa0.p(uu, 0, 1.7).y, 1.2, 1.7))))
        elif xname == "lantern":
            feats.append(("lantern", lambda: lantern(fa0, ud + (3.2 if r.random() < 0.5 else -3.2), 7.2)))
        elif xname == "sign" and kind != "boutique":
            feats.append(("sign", lambda uu=uu: sign_board(fa0, uu, 9.4, slot="Trim")))
        elif xname == "hoist" and door_w.fl >= 2:
            feats.append(("hoist", lambda: hoist(Fa(Hh, "front", door_w.d / 2 + (door_w.jet or 0), (door_w.cx, door_w.cy)), -ud * 0.0 + (-Lw / 4), door_w.ze - 1.0)))
        elif xname == "ropes":
            feats.append(("ropes", lambda uu=uu: ropes(fa0, uu - 1.5, uu + 1.5, 6.6)))
        elif xname == "buoys":
            feats.append(("bouees", lambda uu=uu: buoys(fa0, uu, 7.4)))
        elif xname == "woodpile":
            feats.append(("bois", lambda uu=uu: woodpile(fa0, uu, r)))
        elif xname == "ivy":
            ia = -Lw / 2 if (ud > 0) else Lw / 2 - 6.0
            feats.append(("lierre", lambda ia=ia: ivy(fa0, ia, ia + 6.0, 9.0 + 0.0, r)))
        elif xname == "haystack":
            feats.append(("haystack", lambda: haystack(Hh, door_w.cx + (Lw / 2 + 2.6) * pick(r, [-1, 1]), door_w.cy)))
    if r.random() < 0.5 and mrf is not None and mainw.ridge == "x":
        feats.append(("chevrons", lambda: mrf.rafters((1,))))
    for name, fn in feats:
        snap = Hh.snap()
        fn()
        if Hh.tris() > budget:
            Hh.restore(snap)
            Hh.skipped = getattr(Hh, "skipped", []) + [name]
        else:
            for b in snap.values():
                b.free()
    if lift:
        shift_up(Hh, lift)
        stilts_build(Hh, wings[0], lift, r, ud, front_fa(door_w, 0))
    # version lointaine
    Lh = House("lod")
    for wg in wings:
        Lh.box("Wall", (wg.x0, wg.y0, 0), (wg.x1, wg.y1, wg.ze), {"-z"})
        if wg.roof == "hip":
            hip_roof(Lh, wg, 1.0, 0.4, wg.rh)
        else:
            rf_l = Roof(Lh, wg.w, (wg.roof_y[1] - wg.roof_y[0]) if (wg.roof_y and wg.ridge == "y") else wg.d, wg.ze, wg.ridge, wg.rh, 1.0, 1.0, 0.4, wg.w / 2,
                        ((wg.roof_y[1] - wg.roof_y[0]) / 2 if (wg.roof_y and wg.ridge == "y") else wg.d / 2),
                        (wg.cx, (sum(wg.roof_y) / 2 if (wg.roof_y and wg.ridge == "y") else wg.cy)))
            rf_l.build(layers=(), ridge_cap=False, barge=False)
    if lift:
        shift_up(Lh, lift)
        Lh.box("Wood", (wings[0].x0 + 0.6, wings[0].y0 + 0.6, 0), (wings[0].x1 - 0.6, wings[0].y1 - 0.6, lift + 0.3), {"-z"})
    if "tourelle" in volumes:
        Lh.box("Wall", (tx - R, ty - R, 0), (tx + R, ty + R, mw.ze + 3.2), {"-z"})
    Hh.plates = Lh.plates = [(min(w_.x0 for w_ in wings) - 9.5, min(w_.y0 for w_ in wings) - 6.5, max(w_.x1 for w_ in wings) + 9.5, max(w_.y1 for w_ in wings) + 11.0)]
    xmin = min(w_.x0 for w_ in wings)
    info = dict(kind=kind, style=style, W=W, D=D, fl=fl, shape=shape, hip=hip, thatch=thatch, jet=bool(jet), wings=len(wings), door=[round(door_x, 2), -D / 2],
                height=round(max(w_.ze + w_.rh for w_ in wings) + 3.3 + lift, 1), pal=P, climats=S["climats"], budget=info_budget, volumes=volumes, pilotis=lift)
    return Hh, Lh, info


def shopfront(h, fa, ud, Lw, P, r):
    """Devanture : grande vitrine, soubassement, auvent rayé, enseigne."""
    side = -1 if ud > 0 else 1
    cu = ud + side * 5.2
    cu = max(-Lw / 2 + 3.2, min(Lw / 2 - 3.2, cu))
    ww = 5.6
    fa.box("Wood", cu - ww / 2 - 0.4, cu + ww / 2 + 0.4, Z0 + 1.6, Z0 + 6.9, 0, 0.4, {"in", "b"})
    fa.quad("Glass", cu - ww / 2, cu + ww / 2, Z0 + 2.3, Z0 + 6.4, 0.43)
    for k in (-1, 0, 1):
        fa.box("Wood", cu + k * ww / 3 - 0.08, cu + k * ww / 3 + 0.08, Z0 + 2.3, Z0 + 6.4, 0.4, 0.55, {"in", "b", "t", "l", "r"})
    fa.box("Wood", cu - ww / 2 - 0.4, cu + ww / 2 + 0.4, Z0, Z0 + 1.6, 0, 0.55, {"in", "b"})
    u0, u1 = cu - ww / 2 - 1.3, cu + ww / 2 + 1.3
    nstr = 4
    for k in range(nstr):
        a, b = u0 + (u1 - u0) * k / nstr, u0 + (u1 - u0) * (k + 1) / nstr
        fa.prof("Accent" if k % 2 else "Trim", a, b, [(0, Z0 + 9.2), (2.6, Z0 + 7.9), (2.6, Z0 + 7.5), (0, Z0 + 8.8)], {"e3", "e1"})
    for u in (u0 + 0.15, u1 - 0.15):
        fa.box("Wood", u - 0.15, u + 0.15, Z0, Z0 + 7.5, 2.3, 2.6, {"b", "t"})
    sign_board(fa, ud, Z0 + 9.9, w=3.0, hgt=1.5, n=1.4, slot="Accent")


# ------------------------------------------------------------------------------------------------ rendu
def srgb(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def mat(name, rgb, rough=0.85):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*[srgb(v / 255) for v in rgb], 1)
    b.inputs["Roughness"].default_value = rough
    return m


def human(x, y, rot=0.0):
    """Silhouette de 5 studs pour juger l'échelle (rendu seulement)."""
    root = bpy.data.objects.new("humain", None)
    bpy.context.scene.collection.objects.link(root)
    root.location = (x, y, 0)
    root.rotation_euler = (0, 0, rot)

    def b(name, lo, hi, rgb):
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts:
            v.co = ((lo[0] + hi[0]) / 2 + v.co.x * (hi[0] - lo[0]), (lo[1] + hi[1]) / 2 + v.co.y * (hi[1] - lo[1]), (lo[2] + hi[2]) / 2 + v.co.z * (hi[2] - lo[2]))
        me = bpy.data.meshes.new(name)
        bm.to_mesh(me)
        bm.free()
        me.materials.append(mat(name, rgb))
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        ob.parent = root
    b("jambeG", (-0.9, -0.4, 0), (-0.05, 0.4, 2.0), (60, 56, 70))
    b("jambeD", (0.05, -0.4, 0), (0.9, 0.4, 2.0), (60, 56, 70))
    b("torse", (-1.0, -0.5, 2.0), (1.0, 0.5, 3.9), (196, 66, 52))
    b("brasG", (-1.6, -0.4, 2.1), (-1.0, 0.4, 3.8), (214, 170, 134))
    b("brasD", (1.0, -0.4, 2.1), (1.6, 0.4, 3.8), (214, 170, 134))
    b("tete", (-0.6, -0.55, 3.9), (0.6, 0.55, 5.0), (214, 170, 134))
    return root


def stage(ground_rgb):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 32
    sc.cycles.device = "CPU"
    sc.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("ciel")
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs["Color"].default_value = (0.55, 0.72, 0.95, 1)
    sc.world = w
    sun = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
    sun.data.energy = 3.6
    sun.data.angle = math.radians(4)
    sun.rotation_euler = (math.radians(52), math.radians(8), math.radians(-38))
    sc.collection.objects.link(sun)
    g = bpy.data.meshes.new("sol")
    k = 600
    g.from_pydata([(-k, -k, 0), (k, -k, 0), (k, k, 0), (-k, k, 0)], [], [(0, 1, 2, 3)])
    g.materials.append(mat("sol", ground_rgb, 1.0))
    sc.collection.objects.link(bpy.data.objects.new("sol", g))
    return sc


def camera(sc, loc, target, lens=40):
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.lens = lens
    cam.data.clip_end = 3000
    cam.location = loc
    cam.rotation_euler = (V3(target) - V3(loc)).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(cam)
    sc.camera = cam


def shoot(sc, path, res):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


# ------------------------------------------------------------------------------------------------ maillages à couleurs par sommet
JIT = {"Leaf": 0.14, "Wall": 0.05, "Stone": 0.10, "Roof": 0.10, "Wood": 0.06, "Door": 0.03, "Glass": 0.0, "Trim": 0.04, "Accent": 0.06}
PIECES = {"Murs": ["Wall", "Stone", "Wood", "Door", "Trim", "Accent", "Leaf"], "Toit": ["Roof"], "Vitres": ["Glass"]}


def lin(c):
    """Valeur transmise telle quelle à Blender : la couche d'octets est lue en sRGB et exportée en linéaire dans le GLB."""
    return c / 255


def colored_mesh(h, slots, pal, name, seed=0, flip=False):
    """Fusionne les matières `slots` en un seul maillage ; chaque face reçoit la teinte de sa matière, avec un léger écart (3 à 5 tons)."""
    rnd = random.Random(seed)
    bm = bmesh.new()
    for slot in slots:
        src = h.bm[slot]
        if not src.faces:
            continue
        tmp = src.copy()
        lay = tmp.loops.layers.float_color.new("Color") if "Color" not in tmp.loops.layers.float_color else tmp.loops.layers.float_color["Color"]
        base = pal.get(slot) or (86, 124, 68)
        for f in tmp.faces:
            k = 1 + rnd.uniform(-JIT[slot], JIT[slot])
            nz = f.normal.z
            if slot != "Glass":
                k *= 1.10 if nz > 0.8 else (0.70 if nz < -0.5 else (0.95 if abs(f.normal.x) > abs(f.normal.y) else 1.0))
            for lp in f.loops:
                kz = k
                if slot in ("Wall", "Stone", "Wood", "Leaf", "Accent", "Trim") and abs(nz) < 0.5:
                    z = lp.vert.co.z
                    kz *= 0.80 + 0.20 * min(1.0, max(0.0, z / 9.0))  # salissure au pied des murs
                lp[lay] = (min(1, lin(base[0] * kz)), min(1, lin(base[1] * kz)), min(1, lin(base[2] * kz)), 1.0)
        me = bpy.data.meshes.new("t")
        tmp.to_mesh(me)
        tmp.free()
        bm.from_mesh(me)
        bpy.data.meshes.remove(me)
    if not bm.faces:
        bm.free()
        return None
    if flip:  # avant à +Z dans le GLB (Studio retourne à -Z) : demi-tour autour de la verticale
        for v_ in bm.verts:
            v_.co.x, v_.co.y = -v_.co.x, -v_.co.y
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    uv = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        n = f.normal
        ax = max(range(3), key=lambda i: abs(n[i]))
        for lp in f.loops:
            q = lp.vert.co
            lp[uv].uv = ((q.y, q.z) if ax == 0 else (q.x, q.z) if ax == 1 else (q.x, q.y))
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    if "Color" in me.color_attributes:
        me.color_attributes.active_color = me.color_attributes["Color"]
        me.color_attributes.default_color_name = "Color"
    return me


def vcol_material():
    m = bpy.data.materials.get("vcol")
    if m:
        return m
    m = bpy.data.materials.new("vcol")
    m.use_nodes = True
    nt = m.node_tree
    a = nt.nodes.new("ShaderNodeAttribute")
    a.attribute_name = "Color"
    b = nt.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = 0.85
    g = nt.nodes.new("ShaderNodeGamma")
    g.inputs["Gamma"].default_value = 2.2  # Roblox lit COLOR_0 comme du sRGB : on reproduit ce rendu
    nt.links.new(a.outputs["Color"], g.inputs["Color"])
    nt.links.new(g.outputs["Color"], b.inputs["Base Color"])
    return m


def seal_bottom(h):
    """Plaque de fond sous l'emprise (face vers le bas) : vu d'en dessous, Roblox ne doit pas montrer l'envers des boîtes ouvertes."""
    if getattr(h, "sealed", False):
        return
    lo, hi = h.bounds()
    z = lo.z
    rects = getattr(h, "plates", None) or [(lo.x - 0.2, lo.y - 0.2, hi.x + 0.2, hi.y + 0.2)]
    for x0, y0, x1, y1 in rects:
        h.face("Stone", [(x0, y0, z), (x0, y1, z), (x1, y1, z), (x1, y0, z)], V3(((x0 + x1) / 2, (y0 + y1) / 2, z + 20)))
        h.face("Stone", [(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], V3(((x0 + x1) / 2, (y0 + y1) / 2, z - 20)))  # dessus : vu d'en haut, jamais l'envers
    h.sealed = True


def _vues26():
    for x in (-1, 0, 1):
        for y in (-1, 0, 1):
            for z in (-1, 0, 1):
                if (x, y, z) != (0, 0, 0):
                    d = [x + 0.07, y + 0.05, z + 0.09]
                    n = math.sqrt(sum(c * c for c in d))
                    yield [c / n for c in d]


def _percees(tri, d, grille=160):
    """Même rastérisation que tools/verifier_faces.py : indices des triangles vus par leur envers (Roblox ne les dessine pas)."""
    import numpy as np
    d = np.array(d)
    haut = np.array([0, 1, 0.0]) if abs(d[1]) < 0.9 else np.array([1.0, 0, 0])
    u = np.cross(haut, d)
    u /= np.linalg.norm(u)
    v = np.cross(d, u)
    p = np.stack([tri @ u, tri @ v, tri @ d], -1)
    mini = p[..., :2].reshape(-1, 2).min(0)
    ech = (grille - 1) / max((p[..., :2].reshape(-1, 2).max(0) - mini).max(), 1e-6)
    p[..., :2] = (p[..., :2] - mini) * ech
    aire = (p[:, 1, 0] - p[:, 0, 0]) * (p[:, 2, 1] - p[:, 0, 1]) - (p[:, 2, 0] - p[:, 0, 0]) * (p[:, 1, 1] - p[:, 0, 1])
    fond = np.full((grille, grille), -np.inf)
    qui = np.full((grille, grille), -1)
    for i in np.flatnonzero(np.abs(aire) > 1e-6):
        a, b, c = p[i]
        x0, y0 = np.maximum(np.ceil(p[i, :, :2].min(0)), 0).astype(int)
        x1, y1 = np.minimum(np.floor(p[i, :, :2].max(0)), grille - 1).astype(int)
        if x1 < x0 or y1 < y0:
            continue
        X, Y = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
        w1 = ((X - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (Y - a[1])) / aire[i]
        w2 = ((b[0] - a[0]) * (Y - a[1]) - (X - a[0]) * (b[1] - a[1])) / aire[i]
        dedans = (w1 >= 0) & (w2 >= 0) & (w1 + w2 <= 1)
        prof = a[2] + w1 * (b[2] - a[2]) + w2 * (c[2] - a[2])
        z = fond[y0:y1 + 1, x0:x1 + 1]
        q = qui[y0:y1 + 1, x0:x1 + 1]
        gagne = dedans & (prof > z + (-1e-4 if aire[i] > 0 else 1e-4))
        z[gagne] = prof[gagne]
        q[gagne] = i
    vus = qui[qui >= 0]
    return set(np.unique(vus[aire[vus] < 0]).tolist())


def backfix(h):
    """Contrôle d'envers (cf. tools/verifier_faces.py) : toute face vue par son envers depuis l'une des 26 directions reçoit un double inversé.
    Seules les rares faces concernées (petits dessous d'auvents, tranches de rebords) sont doublées."""
    import numpy as np
    tris, owner = [], []
    for slot, b in h.bm.items():
        b.faces.ensure_lookup_table()
        for lt in b.calc_loop_triangles():
            tris.append([(-l.vert.co.x, l.vert.co.z, l.vert.co.y) for l in lt])  # repère GLB : demi-tour (flip) puis Y haut
            owner.append((slot, lt[0].face))
    if not tris:
        return 0
    tri = np.array(tris, float)
    bad = set()
    for d in _vues26():
        bad |= _percees(tri, d)
    faces = {}
    for i in bad:
        slot, f = owner[i]
        faces[(slot, f.index)] = (slot, f)
    n = 0
    if os.environ.get("BF_DEBUG"):
        for (sl_, fi_), (sl2, f2) in list(faces.items())[:0]:
            pass
        small = [(sl, round(f.calc_area(), 1), tuple(round(c, 1) for c in f.calc_center_median()), len(f.verts), f.index) for sl, f in faces.values() if f.calc_area() <= 14]
        print("BACKFIXSMALL", h.name, small[:30])
        print("BACKFIX", h.name, len(bad), "triangles ->", len(faces), "faces", sorted(((round(f.calc_area(), 1), sl, tuple(round(c, 1) for c in f.calc_center_median()), tuple(round(c, 1) for c in f.normal)) for sl, f in faces.values()), reverse=True)[:16])
    for slot, f in faces.values():
        if f.calc_area() > float(os.environ.get("BF_AREA", "8")):
            continue
        pts = [v.co.copy() for v in f.verts]
        b = h.bm[slot]
        try:
            b.faces.new([b.verts.new(q) for q in reversed(pts)])
            n += 1
        except ValueError:
            pass
    return n


def place(h, lh, pal, nid, seed, loc=(0, 0, 0), far=False, flip=False):  # far : False = proche seul, True = loin seul, None = les deux (export)
    """Crée les objets Blender : <id> (Murs, Toit, Vitres) et <id>_loin. Retourne (racine, nb triangles proche, nb triangles loin)."""
    root = bpy.data.objects.new(nid, None)
    bpy.context.scene.collection.objects.link(root)
    root.location = loc
    if far is None:
        seal_bottom(h)
        h.fixed = backfix(h) + backfix(h)
        if lh is not None:
            seal_bottom(lh)
            lh.fixed = backfix(lh)
    tp = 0
    for piece, slots in PIECES.items():
        me = colored_mesh(h, slots, pal, f"{nid}__{piece}", seed, flip)
        if me is None:
            continue
        me.materials.append(vcol_material())
        ob = bpy.data.objects.new(f"{nid}__{piece}", me)
        bpy.context.scene.collection.objects.link(ob)
        ob.parent = root
        tp += len(me.polygons)
    tl = 0
    if lh is not None:
        me = colored_mesh(lh, ["Wall", "Roof", "Wood", "Stone"], pal, f"{nid}_loin", seed, flip)
        me.materials.append(vcol_material())
        ob = bpy.data.objects.new(f"{nid}_loin", me)
        bpy.context.scene.collection.objects.link(ob)
        ob.location = loc
        tl = len(me.polygons)
        if far is False:
            ob.hide_render = True
        elif far is True:
            for c in root.children:
                c.hide_render = True
    return root, tp, tl


def geo_sig(h):
    pts = sorted((round(v.co.x, 1), round(v.co.y, 1), round(v.co.z, 1)) for b in h.bm.values() for v in b.verts)
    return hash(tuple(pts[:: max(1, len(pts) // 60)]))


def render_grid(items, path, cols=5, res=(900, 640), samples=16, ground=(112, 132, 82), gap=None):
    """items : liste de (House, pal, info, nom). Vue 3/4 orthographique de haut."""
    sc = stage(ground)
    sc.cycles.samples = samples
    gap = gap or (max(max(i[3]["W"], i[3]["D"]) for i in items) + 14)
    rows = math.ceil(len(items) / cols)
    for k, (h, lh, pal, info, nm) in enumerate(items):
        r_, c_ = divmod(k, cols)
        x, y = (c_ - (cols - 1) / 2) * gap, -r_ * gap * 1.45
        place(h, lh, pal, nm, k, (x, y, 0))
        human(x + info["door"][0] + 4.2, y + info["D"] / 2 + 3.4, math.pi)
    cy = -(rows - 1) * gap / 2
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = max(cols * gap * 0.95, rows * gap * 1.3) + 6
    el = math.radians(42)
    tgt = V3((0, cy, 6))
    cam.location = tgt + V3((0, 300 * math.cos(el), 300 * math.sin(el)))
    cam.rotation_euler = (tgt - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.data.clip_end = 2000
    sc.collection.objects.link(cam)
    sc.camera = cam
    shoot(sc, path, res)


def render_one(h, lh, pal, info, nm, views, far=False):
    os.makedirs(PREV, exist_ok=True)
    for v in views:
        sc = stage((112, 132, 82) if info["style"] != "port" else (112, 106, 98))
        place(h, lh, pal, nm, 1, far=far)
        d, w = info["D"], info["W"]
        human(info["door"][0] + 4.2, d / 2 + 3.4, math.pi)
        top = info["height"] * 0.55
        if v == "front":
            camera(sc, (0, d / 2 + 50, 11), (0, 0, top * 0.8), 42)
        elif v == "quart":
            a = math.radians(-38)
            camera(sc, (math.sin(a) * 56, math.cos(a) * 56 + d / 2, 19), (0, 0, top * 0.7), 42)
        elif v == "arriere":
            a = math.radians(150)
            camera(sc, (math.sin(a) * 56, math.cos(a) * 56, 19), (0, 0, top * 0.7), 42)
        else:
            a = math.radians(-18)  # hauteur d'homme : l'oeil du joueur est à ~4,5 studs
            dist = max(36, info["height"] * 1.75)
            camera(sc, (math.sin(a) * dist + 4, d / 2 + math.cos(a) * dist, 5.0), (0, 0, min(14, info["height"] * 0.42)), 34)
        shoot(sc, os.path.join(PREV, f"{nm}_{v}.png"), (900, 560))


# ------------------------------------------------------------------------------------------------ autres types : moulins, granges, puits, lavoirs, clôtures, champs
def ngon(cx, cy, rr, z, n=8, rot=0.0):
    return [(cx + rr * math.cos(rot + i * math.tau / n), cy + rr * math.sin(rot + i * math.tau / n), z) for i in range(n)]


def frustum(h, slot, cx, cy, r0, z0, r1, z1, n=8, rot=0.0, caps=("top",)):
    a, b = ngon(cx, cy, r0, z0, n, rot), ngon(cx, cy, r1, z1, n, rot)
    c = V3((cx, cy, (z0 + z1) / 2))
    for i in range(n):
        h.face(slot, [a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]], c)
    if "top" in caps:
        h.face(slot, b, c)
    if "bot" in caps:
        h.face(slot, a, c)


def rot_box(h, slot, cx, cy, ang, u0, u1, n0, n1, z0, z1, skip=()):
    """Boîte orientée : u le long de la tangente, n le long de la normale d'angle ang."""
    nv, tv = V3((math.cos(ang), math.sin(ang), 0)), V3((-math.sin(ang), math.cos(ang), 0))
    c = V3((cx, cy, z0))
    pts = [c + tv * u0 + nv * n0, c + tv * u1 + nv * n0, c + tv * u1 + nv * n1, c + tv * u0 + nv * n1]
    sk = {"in": "s0", "r": "s1", "out": "s2", "l": "s3", "b": "c0", "t": "c1"}
    h.solid(slot, pts, (0, 0, z1 - z0), {sk[k] for k in skip})


def shift(h, dx, dy):
    for b in h.bm.values():
        for v in b.verts:
            v.co.x += dx
            v.co.y += dy


def base_info(kind, style, W, D, fl, door, height, P, climats, **kw):
    return dict(kind=kind, style=style, W=W, D=D, fl=fl, shape=kw.pop("shape", "rond"), door=door, height=round(height, 1), pal=P, climats=climats, **kw)


def gen_windmill(style, r):
    P = style_pal(style, r)
    R0 = pick(r, [4.6, 5.2, 5.6])
    Ht = pick(r, [24, 28, 33])
    R1 = R0 * r.uniform(0.58, 0.68)
    h, lh = House("moulin"), House("lod")
    ra = lambda z: R0 + (R1 - R0) * (z - Z0 - 3) / (Ht - Z0 - 3)
    frustum(h, "Stone", 0, 0, R0 + 0.8, -3, R0 + 0.5, Z0 + 3.2, caps=())
    frustum(h, "Wall", 0, 0, R0, Z0 + 3, R1, Ht, rot=math.pi / 8, caps=())
    frustum(h, "Wall", 0, 0, R0 + 0.5, Z0 + 3, R0, Z0 + 3.3, rot=math.pi / 8, caps=())
    zg = Ht * 0.52
    frustum(h, "Wood", 0, 0, ra(zg) + 1.6, zg, ra(zg) + 1.6, zg + 0.5, rot=math.pi / 8, caps=("top",))
    frustum(h, "Wood", 0, 0, ra(zg) + 1.6, zg - 0.7, ra(zg) + 0.8, zg, rot=math.pi / 8, caps=())
    for k in range(8):  # garde-corps : poteaux
        a = k * math.tau / 8 + math.pi / 8
        rr = ra(zg) + 1.4
        h.box("Wood", (rr * math.cos(a) - 0.15, rr * math.sin(a) - 0.15, zg + 0.5), (rr * math.cos(a) + 0.15, rr * math.sin(a) + 0.15, zg + 2.3), {"-z", "+z"})
    frustum(h, "Wood", 0, 0, R1 + 1.0, Ht, R1 + 1.0, Ht + 0.9, rot=math.pi / 8, caps=())
    top = Ht + 0.9 + R1 * pick(r, [1.5, 1.8, 2.1])
    frustum(h, "Roof", 0, 0, R1 + 1.4, Ht + 0.9, 0.25, top, rot=math.pi / 8, caps=())
    ang = math.pi / 2
    a_door = ra(Z0 + 3.5) * math.cos(math.pi / 8)
    rot_box(h, "Wood", 0, 0, ang, -2.55, 2.55, a_door - 0.5, a_door + 0.55, Z0 + 2.4, Z0 + 8.4, {"in", "b"})
    rot_box(h, "Door", 0, 0, ang, -2.0, 2.0, a_door - 0.5, a_door + 0.7, Z0 + 2.6, Z0 + 8.1, {"in", "b", "t"})
    rot_box(h, "Stone", 0, 0, ang, -2.6, 2.6, a_door - 0.2, a_door + 1.6, -3, Z0 + 2.4, {"in", "b"})
    for k, (zz, off) in enumerate([(Ht * 0.30, 0), (Ht * 0.70, 0), (Ht * 0.30, 3), (Ht * 0.45, 5), (Ht * 0.70, 4), (Ht * 0.62, 7)]):
        a = ang + off * math.pi / 4
        ad = ra(zz) * math.cos(math.pi / 8)
        rot_box(h, "Wood", 0, 0, a, -1.4, 1.4, ad - 0.4, ad + 0.3, zz - 1.7, zz + 1.7, {"in", "b"})
        rot_box(h, "Glass", 0, 0, a, -1.0, 1.0, ad + 0.32, ad + 0.34, zz - 1.2, zz + 1.2, {"in", "b", "t", "l", "r"})
        rot_box(h, "Trim", 0, 0, a, 1.5, 2.2, ad - 0.1, ad + 0.3, zz - 1.7, zz + 1.7, {"in", "b"})
        rot_box(h, "Trim", 0, 0, a, -2.2, -1.5, ad - 0.1, ad + 0.3, zz - 1.7, zz + 1.7, {"in", "b"})
    # axe et ailes (face à +y)
    yh = ra(Ht - 4) + 1.6
    zh = Ht - 4.5
    h.box("Wood", (-0.7, 0, zh - 0.7), (0.7, yh + 0.8, zh + 0.7), set())
    t0 = r.uniform(0.2, 0.7)
    L = pick(r, [14, 16, 18])
    for k in range(4):
        th = t0 + k * math.pi / 2
        dx, dz = math.cos(th), math.sin(th)
        tipx, tipz = dx * L, dz * L
        yy = yh + 0.9
        h.beam("Wood", (0, yy, zh), (tipx, yy, zh + tipz), 0.8, 0.6, (0, 1, 0), set(), hide_back=False)
        nx, nz = -dz, dx
        a0, a1 = 3.2, L - 0.4
        q = [(dx * a0 + nx * 0.4, yy + 0.35, zh + dz * a0 + nz * 0.4), (dx * a1 + nx * 0.4, yy + 0.35, zh + dz * a1 + nz * 0.4), (dx * a1 + nx * 3.0, yy + 0.35, zh + dz * a1 + nz * 3.0), (dx * a0 + nx * 3.0, yy + 0.35, zh + dz * a0 + nz * 3.0)]
        h.solid("Accent", [V3(p) for p in q], (0, 0.18, 0), set())
        for fr in (0.35, 0.7):
            aa = a0 + (a1 - a0) * fr
            h.beam("Wood", (dx * aa + nx * 0.4, yy + 0.4, zh + dz * aa + nz * 0.4), (dx * aa + nx * 3.0, yy + 0.4, zh + dz * aa + nz * 3.0), 0.3, 0.25, (0, 1, 0), set(), hide_back=False)
    # lointain : tour + cône + ailes en croix
    frustum(lh, "Wall", 0, 0, R0 + 0.3, 0, R1, Ht, caps=())
    frustum(lh, "Roof", 0, 0, R1 + 1.4, Ht, 0.25, top, caps=())
    for k in range(2):
        th = t0 + k * math.pi / 2
        lh.beam("Wood", (-math.cos(th) * L, yh + 1, zh - math.sin(th) * L), (math.cos(th) * L, yh + 1, zh + math.sin(th) * L), 1.2, 0.8, (0, 1, 0), set(), hide_back=False)
    return h, lh, base_info("moulin", style, 12, 12, 2, [0, -(R0 + 1.6)], top + 1, P, "plaine, collines, vent" if style != "port" else "marais, estuaire", sous_type="moulin à vent", saillie_pales=L)


def wheel(h, cx, cy, cz, rr, width, n=12):
    h.solid("Wood", [(cx, cy + rr * 0.8 * math.cos(i * math.tau / n), cz + rr * 0.8 * math.sin(i * math.tau / n)) for i in range(n)], (0.35, 0, 0), set())
    h.solid("Wood", [(cx + width - 0.35, cy + rr * 0.8 * math.cos(i * math.tau / n), cz + rr * 0.8 * math.sin(i * math.tau / n)) for i in range(n)], (0.35, 0, 0), set())
    for i in range(n):
        a = i * math.tau / n
        py, pz = cy + rr * math.cos(a), cz + rr * math.sin(a)
        poly = []
        for du, dn in ((-0.3, -0.5), (0.3, -0.5), (0.3, 0.7), (-0.3, 0.7)):
            ty, tz = -math.sin(a), math.cos(a)
            ny, nz = math.cos(a), math.sin(a)
            poly.append((cx, py + ty * du + ny * dn, pz + tz * du + nz * dn))
        h.solid("Trim" if i % 2 else "Wood", poly, (width, 0, 0), set())


def gen_watermill(style, r):
    h, lh, info = gen_house(style, r, "maison", {"W": 16, "D": 12, "fl": 2, "shape": "rect", "budget": 700})
    P = info["pal"]
    shift(h, -2, 0)
    shift(lh, -2, 0)
    wheel(h, 6.1, 0, 6.2, 5.4, 2.6)
    h.box("Stone", (5.8, -4.6, -3), (9.4, 4.6, 0.9), {"-z"})
    h.box("Accent", (6.0, -4.2, 0.9), (9.2, 4.2, 1.1), {"-z"})
    lh.box("Wood", (6.1, -5.0, 0.8), (8.7, 5.0, 11.4), {"-z"})
    info.update(W=20, D=12, door=[info["door"][0] - 2, -6], kind="moulin", sous_type="moulin à eau", climats="rivière, vallée, plaine")
    return h, lh, info


def gen_barn(style, r):
    P = style_pal(style, r, thatch=(style == "plaine" and r.random() < 0.4))
    W, D = pick(r, [16, 20, 24]), pick(r, [16, 20])
    rh = pick(r, [8.0, 9.0, 10.0])
    h, lh = House("grange"), House("lod")
    ridge = pick(r, ["y", "y", "x"])
    if ridge == "x":
        W, D, rh = pick(r, [20, 24]), 12, pick(r, [6.4, 7.4])
    wg = Wing(-W / 2, W / 2, -D / 2, D / 2, 1, ridge, rh, "gable", 0.0, ("Wall",))
    thatch = P["Roof"] in THATCH
    rfb = build_wing(h, wg, 1.8, 1.4, 1.1 if thatch else 0.55, () if thatch else ((0.0, 0.5, 0.32),))
    fa = Fa(h, "front", D / 2)
    dw = pick(r, [8, 10])
    ud = pick(r, [0, 0, -3, 3])
    z = Z0
    fa.box("Wood", ud - dw / 2 - 0.6, ud + dw / 2 + 0.6, z, z + 9.6, 0, 0.5, {"in", "b"})
    fa.box("Door", ud - dw / 2, ud + dw / 2, z, z + 9.0, 0.5, 0.75, {"in", "b"})

    fa.box("Wood", ud - 0.15, ud + 0.15, z, z + 9.0, 0.75, 0.95, {"in", "b", "t"})
    for s_ in (-1, 1):
        x0 = ud + (0.2 if s_ > 0 else -dw / 2 + 0.2)
        fa.beam("Wood", x0, z + 0.5, x0 + dw / 2 - 0.4, z + 8.5, 0.55, 0.3, 0.74, set(), )
        fa.beam("Wood", x0 + dw / 2 - 0.4, z + 0.5, x0, z + 8.5, 0.55, 0.3, 0.74, set(), )
    ze = Z0 + STOREY
    hy = ze + rh * 0.46
    if ridge == "y":
        fa.box("Wood", -1.9, 1.9, hy - 1.9, hy + 1.9, 0, 0.4, {"in", "b"})
        fa.box("Door", -1.5, 1.5, hy - 1.5, hy + 1.5, 0.4, 0.62, {"in", "b"})
        fa.beam("Wood", -1.5, hy - 1.5, 1.5, hy + 1.5, 0.45, 0.25, 0.62, set())
        hoist(fa, 0, hy + 3.3)
    else:
        dormer2(h, rfb, wg, ud + pick(r, [-1, 1]) * 6.5, "Wall")
        h.box("Accent", (ud - 2.4, D / 2 + 0.5, 0), (ud + 2.4, D / 2 + 3.1, 2.0), {"-z"})  # charrette de foin
    for sd in ("right", "left"):
        f2 = Fa(h, sd, W / 2)
        for u in (-D / 4, D / 4):
            f2.box("Wood", u - 0.7, u + 0.7, z + 5, z + 9, 0, 0.3, {"in", "b"})
            f2.quad("Glass", u - 0.4, u + 0.4, z + 5.4, z + 8.6, 0.33)
    ann = pick(r, [0, 0, 4])
    if ann:
        sd = pick(r, [-1, 1])
        x0 = sd * W / 2
        xa, xb = (x0, x0 + sd * ann) if sd > 0 else (x0 - ann, x0)
        h.box("Wall", (xa, -D / 2 + 3, 0), (xb, D / 2 - 3, ze - 3.4), {"-z", "+z"})
        pts = [(x0, ze - 2.2), (x0 + sd * (ann + 1.2), ze - 4.6), (x0 + sd * (ann + 1.2), ze - 5.2), (x0, ze - 2.8)]
        h.solid("Roof", [(px, -D / 2 + 2, pz) for px, pz in pts], (0, D - 4, 0), set())
        shift(h, -sd * ann / 2, 0)
        W2 = W + ann
    else:
        W2 = W
    if style == "plaine":
        haystack(h, -(W / 2 + 2.6) * (1 if ud <= 0 else -1) - (ann * 0 if not ann else 0), D / 2 - 1.5)
    if style == "port":
        net_rack(Fa(h, "front", D / 2), ud + pick(r, [-1, 1]) * (dw / 2 + 4.0), wd=4.4)
    Lw = wg
    h2 = lh
    h2.box("Wall", (-W / 2, -D / 2, 0), (W / 2, D / 2, ze), {"-z"})
    rl = Roof(h2, W, D, ze, ridge, rh, 1.0, 1.0, 0.4, W / 2, D / 2)
    rl.build(layers=(), ridge_cap=False, barge=False)
    if ann:
        shift(h2, -sd * ann / 2, 0)
    return h, lh, base_info("grange", style, W2 if W2 % 4 == 0 else math.ceil(W2 / 4) * 4, D, 1, [ud - (sd * ann / 2 if ann else 0), -D / 2], ze + rh + 3, P, STY[style]["climats"], shape="rect")


def gen_well(style, r):
    P = style_pal(style, r)
    P["Trim"] = (84, 140, 168)  # eau
    h, lh = House("puits"), House("lod")
    typ = cyc(r, ["toit", "balancier", "arche", "toit", "balancier", "toit"])
    W = D = 8 if typ in ("toit", "balancier") else 4
    ro, ri = 2.1, 1.45
    n = pick(r, [8, 8, 6])
    outer, inner = ngon(0, 0, ro, 0, n, math.pi / n), ngon(0, 0, ri, 0, n, math.pi / n)
    zt = 2.8
    frustum(h, "Stone", 0, 0, ro + 0.3, -2, ro, zt, n=n, rot=math.pi / n, caps=())
    c = V3((0, 0, zt))
    for i in range(n):
        o0, o1, i0, i1 = outer[i], outer[(i + 1) % n], inner[i], inner[(i + 1) % n]
        h.face("Stone", [V3((o0[0], o0[1], zt)), V3((o1[0], o1[1], zt)), V3((i1[0], i1[1], zt)), V3((i0[0], i0[1], zt))], V3((0, 0, 0)))
        h.face("Stone", [V3((i0[0], i0[1], zt)), V3((i1[0], i1[1], zt)), V3((i1[0], i1[1], zt - 1.6)), V3((i0[0], i0[1], zt - 1.6))], V3((0, 0, zt)))
    h.face("Trim", [V3((i[0], i[1], zt - 1.2)) for i in inner], V3((0, 0, 0)))
    px = 2.9
    if typ == "toit":
        for s_ in (-1, 1):
            h.box("Wood", (s_ * px - 0.3, -0.3, -1), (s_ * px + 0.3, 0.3, 8.6), {"-z"})
        h.box("Wood", (-px - 0.4, -0.25, 6.4), (px + 0.4, 0.25, 7.0), set())
        h.box("Wood", (px + 0.4, -0.7, 6.1), (px + 1.5, 0.7, 6.4), {"-z"})  # manivelle
        h.box("Accent", (-0.06, -0.06, zt - 0.9), (0.06, 0.06, 6.4), set())
        h.box("Wood", (-0.6, -0.6, zt - 1.6), (0.6, 0.6, zt - 0.8), {"+z"})
        rf = Roof(h, 8.0, 5.6, 8.4, "x", 2.9, 0.9, 0.9, 0.5, 3.4, 2.8)
        rf.build(layers=(), ridge_cap=True, barge=False)
        rf.gables("Wood")
        top, hh = 8.4 + 2.9 + 1.1, 12.5
    elif typ == "balancier":
        h.box("Wood", (-3.1, -0.3, -1), (-2.5, 0.3, 9.2), {"-z"})
        h.beam("Wood", (-6.0, 0, 5.6), (3.6, 0, 10.4), 0.5, 0.5, (0, 1, 0), set(), hide_back=False)
        h.box("Stone", (-7.4, -0.8, 3.6), (-5.6, 0.8, 5.5), {"-z"})
        h.beam("Accent", (3.6, 0, 10.0), (3.6, 0, 3.6), 0.14, 0.14, (0, 1, 0), set(), hide_back=False)
        h.box("Wood", (3.2, -0.5, 2.6), (4.0, 0.5, 3.6), {"+z"})
        top, hh = 11, 11
    else:
        for s_ in (-1, 1):
            h.beam("Wood", (s_ * 2.8, 0, -1), (s_ * 2.8, 0, 6.2), 0.5, 0.5, (0, 1, 0), set(), hide_back=False)
        h.beam("Wood", (-2.8, 0, 6.2), (2.8, 0, 6.2), 0.5, 0.6, (0, 1, 0), set(), hide_back=False)
        h.box("Accent", (-0.06, -0.06, zt - 0.9), (0.06, 0.06, 6.2), set())
        h.box("Wood", (-0.6, -0.6, zt - 1.6), (0.6, 0.6, zt - 0.8), {"+z"})
        h.solid("Stone", ngon(0, 0, 0.5, 6.4, 6), (0, 0, 0.8), set())
        top, hh = 7.6, 7.6
    frustum(lh, "Stone", 0, 0, ro + 0.3, 0, ro, zt, n=n, rot=math.pi / n)
    lh.box("Wood", (-px - 0.4, -0.3, zt), (px + 0.4, 0.3, 7.0), set()) if typ != "balancier" else lh.box("Wood", (-4, -0.4, zt), (4, 0.4, 9), set())
    return h, lh, base_info("puits", style, W, D, 1, [0, -D / 2], hh, P, STY[style]["climats"], sous_type=typ)


def gen_lavoir(style, r):
    P = style_pal(style, r, thatch=(style == "plaine" and r.random() < 0.5))
    P["Trim"] = (96, 150, 176)
    W, D = pick(r, [12, 16]), 8
    h, lh = House("lavoir"), House("lod")
    zr = 6.4
    xs = [-W / 2 + 0.6, W / 2 - 0.6] + ([0] if W > 12 else [])
    for x in xs:
        for y in (-D / 2 + 0.6, D / 2 - 0.6):
            h.box("Wood" if style != "cote" else "Stone", (x - 0.4, y - 0.4, -1), (x + 0.4, y + 0.4, zr), {"-z"})
    h.box("Wood", (-W / 2 + 0.2, -D / 2 + 0.2, zr - 0.5), (W / 2 - 0.2, D / 2 - 0.2, zr + 0.1), {"+z", "-z"})
    bw, bd = W - 3.0, 3.6
    h.box("Stone", (-bw / 2, -bd / 2, 0), (bw / 2, bd / 2, 1.7), {"-z"})
    h.box("Stone", (-bw / 2 + 0.55, -bd / 2 + 0.55, 1.7), (bw / 2 - 0.55, bd / 2 - 0.55, 1.75), {"-z", "+z"})
    h.face("Trim", [V3((-bw / 2 + 0.55, -bd / 2 + 0.55, 1.2)), V3((bw / 2 - 0.55, -bd / 2 + 0.55, 1.2)), V3((bw / 2 - 0.55, bd / 2 - 0.55, 1.2)), V3((-bw / 2 + 0.55, bd / 2 - 0.55, 1.2))], V3((0, 0, 0)))
    for s_ in (-1, 1):
        h.beam("Stone", (-bw / 2 + 0.6, s_ * (bd / 2 + 1.0), 0.2), (bw / 2 - 0.6, s_ * (bd / 2 + 1.0), 0.2), 1.4, 0.7, (0, 0, 1), set(), hide_back=False)
        h.box("Wood", (-bw / 2 + 0.8, s_ * (bd / 2 + 0.2) - 0.35, 1.9), (-bw / 2 + 2.6, s_ * (bd / 2 + 0.2) + 0.35, 2.15), {"-z"})
    thatch = P["Roof"] in THATCH
    rf = Roof(h, W, D, zr + 0.1, "x", pick(r, [3.4, 4.0]), 1.0, 1.2, 1.1 if thatch else 0.55, W / 2, D / 2)
    rf.build(layers=() if thatch else ((0.0, 0.5, 0.3),), ridge_cap=True, barge=False)
    rf.gables("Wood")
    h.box("Accent", (W / 2 - 2.2, -1.1, 0), (W / 2 - 0.9, 1.1, 1.3), {"-z"})
    lh.box("Wood", (-W / 2, -D / 2, 0), (W / 2, D / 2, zr), {"-z"})
    rl = Roof(lh, W, D, zr, "x", rf.rh, 1.0, 1.0, 0.4, W / 2, D / 2)
    rl.build(layers=(), ridge_cap=False, barge=False)
    return h, lh, base_info("lavoir", style, W, D, 1, [0, -D / 2], zr + rf.rh + 1, P, STY[style]["climats"])


def gen_fence(style, r):
    P = style_pal(style, r)
    W, D = pick(r, [8, 12]), 4
    typ = cyc(r, ["piquets", "muret", "clayonnage", "portail", "lisses"])
    h, lh = House("cloture"), House("lod")
    n = W // 2
    zt = 3.8
    if typ in ("piquets", "lisses", "portail"):
        for i in range(n + 1):
            x = -W / 2 + 0.4 + i * (W - 0.8) / n
            h.box("Wood", (x - 0.28, -0.28, -1), (x + 0.28, 0.28, zt + 0.5), {"-z"})
        if typ == "piquets":
            for i in range(n * 3):
                x = -W / 2 + 1.0 + i * (W - 2.0) / (n * 3 - 1)
                h.box("Accent", (x - 0.2, -0.12, 0.2), (x + 0.2, 0.12, zt - 0.4), {"-z", "+z"})
                h.solid("Accent", [(x - 0.2, 0.12, zt - 0.4), (x + 0.2, 0.12, zt - 0.4), (x, 0.12, zt)], (0, -0.24, 0), {"s0"})
            h.box("Wood", (-W / 2, -0.15, 0.8), (W / 2, 0.15, 1.2), {"-z", "+z"})
        else:
            for zz in (1.0, 2.5):
                h.box("Wood", (-W / 2 + 0.2, -0.17, zz), (W / 2 - 0.2, 0.17, zz + 0.4), set())
        if typ == "portail":
            gx = pick(r, [-1, 1]) * 0
            h.box("Door", (-1.5, -0.12, 0.4), (1.5, 0.12, 3.4), set())
            h.beam("Wood", (-1.5, 0.15, 0.4), (1.5, 0.15, 3.4), 0.4, 0.2, (0, 1, 0), set(), hide_back=False)
    elif typ == "clayonnage":
        for i in range(n * 4 + 1):
            x = -W / 2 + 0.3 + i * (W - 0.6) / (n * 4)
            h.box("Wood", (x - 0.14, -0.2, 0), (x + 0.14, 0.2, zt - (0.7 if i % 2 else 0)), {"-z"})
        for k in range(5):
            h.box("Accent", (-W / 2 + 0.2, -0.3 + (k % 2) * 0.2 - 0.05, 0.5 + k * 0.65), (W / 2 - 0.2, 0.1 + (k % 2) * 0.2, 0.9 + k * 0.65), {"-z", "+z"})
    else:
        h.box("Stone", (-W / 2, -0.8, -1), (W / 2, 0.8, 2.8), {"-z", "+z"})
        for i in range(n * 2):
            x0 = -W / 2 + i * W / (n * 2)
            h.box("Stone", (x0 + 0.05, -1.0, 2.8), (x0 + W / (n * 2) - 0.05, 1.0, 3.5 + 0.25 * ((i * 7) % 3) / 2), {"-z"})
        for i in range(8):
            x0 = -W / 2 + 0.6 + i * (W - 1.2) / 8
            h.box("Wall", (x0, -0.9, 0.5 + (i % 3) * 0.8), (x0 + 0.9, -0.8, 1.2 + (i % 3) * 0.8), set())
    lh.box("Wood", (-W / 2, -0.4, 0), (W / 2, 0.4, zt), {"-z"})
    return h, lh, base_info("cloture", style, W, D, 1, [0, -D / 2], zt, P, STY[style]["climats"], sous_type=typ)


def gen_field(style, r):
    P = style_pal(style, r)
    W, D = pick(r, [12, 16, 20]), pick(r, [12, 16])
    crop = cyc(r, ["ble", "choux", "vigne", "potager", "paturage"])
    soil = pick(r, [(104, 76, 52), (118, 88, 60), (92, 70, 50)])
    P["Wall"] = soil
    P["Accent"] = {"ble": pick(r, [(222, 186, 84), (206, 168, 70)]), "choux": (108, 156, 76), "vigne": (96, 140, 66), "potager": (120, 164, 80), "paturage": (126, 170, 84)}[crop]
    h, lh = House("champ"), House("lod")
    h.box("Wall", (-W / 2, -D / 2, -1.5), (W / 2, D / 2, 0.5), {"-z"})
    rows = int((W - 2.4) // 2.2)
    x0 = -(rows - 1) * 2.2 / 2
    if crop == "ble":
        for i in range(rows):
            x = x0 + i * 2.2
            h.solid("Accent", [(x - 0.9, -D / 2 + 1.0, 0.5), (x + 0.9, -D / 2 + 1.0, 0.5), (x + 0.5, -D / 2 + 1.0, 2.6), (x - 0.5, -D / 2 + 1.0, 2.6)], (0, D - 2.0, 0), set())
        for k in range(3):
            sx, sy = pick(r, [-1, 1]) * (W / 2 - 1.2), -D / 2 + 3 + k * (D - 6) / 2
            frustum(h, "Accent", sx, sy, 0.9, 0.5, 0.25, 3.0, n=6, caps=())
            frustum(h, "Wood", sx, sy, 0.95, 1.2, 0.95, 1.4, n=6, caps=())
    elif crop == "choux":
        for i in range(rows):
            x = x0 + i * 2.2
            for j in range(int((D - 2.0) // 2.4)):
                y = -D / 2 + 1.8 + j * 2.4
                frustum(h, "Accent", x, y, 0.95, 0.5, 0.6, 1.9, n=5, caps=("top",))
    elif crop == "vigne":
        for i in range(0, rows, 2):
            x = x0 + i * 2.2
            for y in (-D / 2 + 1.2, D / 2 - 1.2, 0):
                h.box("Wood", (x - 0.2, y - 0.2, 0.5), (x + 0.2, y + 0.2, 4.4), {"-z"})
            h.box("Wood", (x - 0.08, -D / 2 + 1.0, 3.8), (x + 0.08, D / 2 - 1.0, 3.95), set())
            h.solid("Accent", [(x - 0.9, -D / 2 + 1.0, 0.5), (x + 0.9, -D / 2 + 1.0, 0.5), (x + 0.5, -D / 2 + 1.0, 3.9), (x - 0.5, -D / 2 + 1.0, 3.9)], (0, D - 2.0, 0), set())
    elif crop == "potager":
        cols = [P["Accent"], P["Trim"], P["Door"], P["Roof"]]
        for i in range(rows // 2):
            for j in range(2):
                bx = x0 + i * 4.4 + 1.1
                by = -D / 2 + 1.6 + j * (D / 2 - 0.6)
                h.box("Wood", (bx - 1.9, by - 0.15, 0.5), (bx + 1.9, by + D / 2 - 3.0, 1.2), {"-z", "+z"})
                h.box(["Accent", "Trim", "Door", "Roof"][(i + j) % 4], (bx - 1.7, by + 0.05, 1.0), (bx + 1.7, by + D / 2 - 3.2, 1.9), {"-z"})
        P["Trim"], P["Door"] = (210, 170, 90), (150, 60, 50)
    else:
        for i in range(3):
            haystack(h, -W / 2 + 3 + i * 3.4, D / 2 - 3, 1.5)
        h.box("Wood", (W / 2 - 5, -2, 0.5), (W / 2 - 1.5, -1.0, 1.8), {"-z"})
        h.box("Trim", (W / 2 - 4.7, -1.8, 1.6), (W / 2 - 1.8, -1.2, 1.8), set())
    if crop in ("ble", "paturage", "choux"):
        for sx in (-1, 1):
            for sy in (-1, 1):
                h.box("Wood", (sx * (W / 2 - 0.3) - 0.25, sy * (D / 2 - 0.3) - 0.25, 0.5), (sx * (W / 2 - 0.3) + 0.25, sy * (D / 2 - 0.3) + 0.25, 3.2), {"-z"})
        for zz in (1.2, 2.3):
            for s_ in (-1, 1):
                h.box("Wood", (-W / 2 + 0.3, s_ * (D / 2 - 0.3) - 0.1, zz), (W / 2 - 0.3, s_ * (D / 2 - 0.3) + 0.1, zz + 0.3), set())
                h.box("Wood", (s_ * (W / 2 - 0.3) - 0.1, -D / 2 + 0.3, zz), (s_ * (W / 2 - 0.3) + 0.1, D / 2 - 0.3, zz + 0.3), set())
    if crop in ("ble", "choux", "potager"):  # épouvantail
        sx, sy = -W / 2 + 1.6, -D / 2 + 1.6
        h.box("Wood", (sx - 0.15, sy - 0.15, 0.5), (sx + 0.15, sy + 0.15, 5.0), {"-z"})
        h.box("Wood", (sx - 1.4, sy - 0.12, 3.5), (sx + 1.4, sy + 0.12, 3.8), set())
        h.box("Door", (sx - 0.6, sy - 0.4, 3.0), (sx + 0.6, sy + 0.4, 4.6), {"-z"})
        h.box("Roof", (sx - 0.9, sy - 0.9, 5.0), (sx + 0.9, sy + 0.9, 5.3), {"-z"})
    lh.box("Wall", (-W / 2, -D / 2, 0), (W / 2, D / 2, 0.5), {"-z"})
    lh.box("Roof", (-W / 2 + 0.6, -D / 2 + 0.6, 0.5), (W / 2 - 0.6, D / 2 - 0.6, 1.6 if crop != "vigne" else 3.6), {"-z"})
    P["Roof"] = P["Accent"]
    return h, lh, base_info("champ", style, W, D, 1, [0, -D / 2], 5.3, P, STY[style]["climats"], sous_type=crop)


# ------------------------------------------------------------------------------------------------ catalogue de la famille
import zlib  # noqa: E402

SEEN = set()
def hero_banners(h, door_x, D, jet):
    """Deux bannières de guilde, sous la corniche de l'étage, de part et d'autre de la porte (mât en potence, étoffe, galon)."""
    fa = Fa(h, "front", D / 2)
    cand = [-9.4, 9.4, -4.6, 4.6]
    pos = [u for u in cand if abs(u - door_x) > 4.4][:2]
    for u in pos:
        zt = Z0 + 10.4
        fa.box("Wood", u - 1.2, u + 1.2, zt, zt + 0.45, 0, 1.9, {"in", "b"})
        fa.box("Trim", u - 1.1, u + 1.1, zt - 7.4, zt, 1.55, 1.75, {"b", "t"})
        fa.box("Accent", u - 1.1, u + 1.1, zt - 1.0, zt - 0.3, 1.75, 1.85, {"b", "t"})
        fa.prof("Accent", u - 1.1, u + 1.1, [(1.65, zt - 7.4), (1.85, zt - 7.4), (1.75, zt - 8.6)], {"e1"})
    return pos


def gen_guild(style, r):
    h, lh, info = gen_house("cote", r, "maison", {"W": 24, "D": 16, "fl": 2, "shape": "rect", "budget": 2300, "jet": True,
                                                  "pal": {"Wall": (226, 210, 178), "Stone": (170, 160, 146), "Roof": (126, 54, 46), "Door": (46, 78, 70), "Trim": (46, 78, 70), "Accent": (196, 160, 80)}})
    hero_banners(h, info["door"][0], info["D"], info["jet"])
    info.update(kind="guilde", sous_type="maison de guilde")
    return h, lh, info


def gen_library(style, r):
    h, lh, info = gen_house("port", r, "boutique", {"W": 20, "D": 16, "fl": 2, "shape": "rect", "budget": 2300, "jet": True,
                                                    "pal": {"Wall": (224, 206, 178), "Roof": (92, 72, 118), "Door": (78, 56, 112), "Trim": (236, 222, 190), "Accent": (178, 62, 70), "Stone": (86, 76, 70)}})
    u = info["door"][0]
    us = -6.0 if u > 0 else 6.0
    fa = Fa(h, "front", info["D"] / 2)
    sign_board(fa, us, Z0 + 9.6, w=4.2, hgt=2.6, n=2.2, slot="Accent")
    # étagère de livres en vitrine extérieure : caisses à livres sous l'auvent
    fa.box("Wood", us - 2.4, us + 2.4, 0.0, 3.0, 1.0, 2.6, {"in", "b"})
    for k in range(4):
        fa.box(("Accent", "Trim", "Door", "Accent")[k], us - 2.2 + k * 1.1, us - 1.3 + k * 1.1, 3.0, 4.6 - 0.3 * (k % 2), 1.2, 2.2, {"in", "b"})
    info.update(kind="librairie", sous_type="librairie")
    return h, lh, info


MAKERS = {"guilde": gen_guild, "librairie": gen_library, "maison": lambda st, r: gen_house(st, r, "maison"), "boutique": lambda st, r: gen_house(st, r, "boutique"), "moulin_vent": gen_windmill,
          "moulin_eau": gen_watermill, "grange": gen_barn, "puits": gen_well, "lavoir": gen_lavoir, "cloture": gen_fence, "champ": gen_field}


def make(kind, style, nn):
    seed = zlib.crc32(f"{kind}/{style}/{nn}".encode())
    for attempt in range(8):
        r = random.Random(seed + attempt * 7919)
        r.idx, r.sx = nn, {"cote": 0, "port": 2, "plaine": 4}[style]
        h, lh, info = MAKERS[kind](style, r)
        sig = geo_sig(h)
        if sig not in SEEN:
            SEEN.add(sig)
            break
    info["tris_near_slots"] = h.tris_by()
    info["skipped"] = getattr(h, "skipped", [])
    return h, lh, info["pal"], info, f"village_{style}_{kind}_{nn:02d}"


def lot_plan():
    L1 = [("maison", st, i) for st in ("cote", "port", "plaine") for i in range(10)]
    L2 = [("maison", "cote", i) for i in range(10, 22)] + [("maison", "port", i) for i in range(10, 20)] + [("maison", "plaine", i) for i in range(10, 20)]
    L3 = ([("boutique", "cote", i) for i in range(7)] + [("boutique", "port", i) for i in range(7)] + [("boutique", "plaine", i) for i in range(6)]
          + [("moulin_vent", "cote", 0), ("moulin_vent", "plaine", 0), ("moulin_vent", "plaine", 1), ("moulin_vent", "port", 0), ("moulin_eau", "plaine", 0), ("moulin_eau", "cote", 0)]
          + [("grange", "plaine", 0), ("grange", "plaine", 1), ("grange", "cote", 0), ("grange", "port", 0)])
    L4 = ([("grange", "plaine", 2), ("grange", "plaine", 3), ("grange", "plaine", 4), ("grange", "cote", 1), ("grange", "port", 1), ("grange", "port", 2)]
          + [("puits", st, i) for st in ("cote", "port", "plaine") for i in range(2)] + [("lavoir", st, i) for st in ("cote", "port", "plaine") for i in range(2)]
          + [("cloture", st, i) for st in ("cote", "port", "plaine") for i in range(2)] + [("champ", "plaine", 0), ("champ", "plaine", 1), ("champ", "cote", 0), ("champ", "port", 0)])
    return [L1, L2, L3, L4, [("guilde", "cote", 0), ("librairie", "port", 0)]]


CAP = {"guilde": 2500, "librairie": 2500, "maison": 900, "boutique": 900, "moulin_vent": 1200, "moulin_eau": 1500, "grange": 1200, "puits": 900, "lavoir": 900, "cloture": 900, "champ": 900}
BUILT = {}


def cap_of(info):
    """Plafond de triangles du modèle proche : celui de sa classe (contrat : maison 900, chalet/ferme 1200, remarquable 2500)."""
    k = info["kind"]
    if k in ("guilde", "librairie"):
        return 2500
    if k in ("maison", "boutique"):
        return info.get("budget", 900)
    return {"moulin": 1500, "moulin_vent": 1200, "grange": 1200}.get(k, 900)


def build_lot(n):
    """Construit (dans l'ordre, pour que le contrôle des doublons soit identique à chaque exécution) les lots 1..n."""
    plan = lot_plan()
    for k in range(1, n + 1):
        if k in BUILT:
            continue
        BUILT[k] = [make(kind, st, i) for kind, st, i in plan[k - 1]]
    return BUILT[n]


def patch_glb(path):
    """Renomme les nœuds <id>__Murs/Toit/Vitres en Murs/Toit/Vitres (noms uniques dans Blender, noms contractuels dans le GLB)."""
    import struct
    b = open(path, "rb").read()
    ln, typ = struct.unpack("<II", b[12:20])
    js = json.loads(b[20:20 + ln].decode("utf-8"))
    for nd in js.get("nodes", []):
        nm = nd.get("name", "")
        if "__" in nm:
            nd["name"] = nm.split("__", 1)[1]
    raw = json.dumps(js, separators=(",", ":")).encode("utf-8")
    raw += b" " * ((4 - len(raw) % 4) % 4)
    rest = b[20 + ln:]
    out = b[:8] + struct.pack("<I", 12 + 8 + len(raw) + len(rest)) + struct.pack("<II", len(raw), typ) + raw + rest
    open(path, "wb").write(out)
    return js


def export_items(items, fname, cat_name="village.json", register=True):
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    entries = []
    for k, (h, lh, pal, info, nid) in enumerate(items):
        root, tp, tl = place(h, lh, pal, nid, k, far=None, flip=True)
        lo, hi = h.bounds()
        entries.append(dict(
            id=nid, famille="village", style=info["style"], type=info["kind"], sous_type=info.get("sous_type", info.get("shape")), fichier=fname,
            emprise=[info["W"], info["D"]], hauteur=info["height"], etages=info["fl"], triangles_proche=tp, triangles_loin=tl,
            porte=[round(info["door"][0], 2), round(info["door"][1], 2)], pieces=[pc for pc in PIECES if any(h.bm[sl].faces for sl in PIECES[pc])],
            boite_mesuree=[round(hi.x - lo.x, 1), round(hi.y - lo.y, 1)], quartiers=info["climats"], loin=f"{nid}_loin",
            volumes=info.get("volumes", []), pilotis=info.get("pilotis", 0),
            couleurs={k2: list(v) for k2, v in pal.items()}, budget=cap_of(info), saute=info["skipped"]))
        if tp > cap_of(info) + 4:
            print("DEPASSE", nid, tp, cap_of(info))
        assert tl <= 120, (nid, tl)
    bpy.ops.object.select_all(action="SELECT")
    path = os.path.join(OUT, fname)
    kw = dict(filepath=path, export_format="GLB", use_selection=True, export_yup=True, export_apply=True)
    try:
        bpy.ops.export_scene.gltf(**kw, export_vertex_color="ACTIVE")
    except TypeError:
        bpy.ops.export_scene.gltf(**kw)
    js = patch_glb(path)
    has_col = any("COLOR_0" in pr.get("attributes", {}) for m_ in js.get("meshes", []) for pr in m_["primitives"])
    print("GLB", fname, os.path.getsize(path) // 1024, "ko", "COLOR_0" if has_col else "PAS DE COULEUR PAR SOMMET", len(js["nodes"]), "noeuds")
    if register:
        cat = os.path.join(OUT, cat_name)
        old = json.load(open(cat, encoding="utf-8"))["batiments"] if os.path.exists(cat) else []
        ids = {e["id"] for e in entries}
        old = [e for e in old if e["id"] not in ids]
        json.dump({"famille": "village", "unites": "1 stud ; Roblox : avant (porte) = -Z ; pivot au sol, centre de l'emprise ; emprise = murs (l'avant-toit déborde de 1,7 à 2,2 ; accessoires jusqu'à 2 de plus)",
                   "batiments": old + entries}, open(cat, "w", encoding="utf-8"), indent=1, ensure_ascii=False)
    return entries


def export_lot(n):
    return export_items(build_lot(n), f"village_{n:02d}.glb")


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    arg = lambda k, d=None: argv[argv.index(k) + 1] if k in argv else d
    if "--lot" in argv:
        n = int(arg("--lot"))
        items = build_lot(n)
        a, c = int(arg("--from", 0)), int(arg("--count", len(items)))
        sel = items[a:a + c]
        for h, lh, pal, info, nm in sel:
            print(f"{nm:34s} {info.get('shape', ''):4s} {info['W']:2d}x{info['D']:2d} fl{info['fl']} tris {h.tris():4d} loin {lh.tris():3d} saute={info['skipped']}")
        if "--export" in argv:
            export_lot(n)
        if "--no-render" not in argv:
            render_grid(sel, os.path.join(PREV, arg("--out", f"lot{n}_{a}") + ".png"), cols=int(arg("--cols", 5)), samples=int(arg("--samples", 16)))
    if "--export-all" in argv:
        for n in range(1, 6):
            print(n, len(export_lot(n)), "bâtiments exportés")
    if "--pgrid" in argv:
        items = [make(k_, st_, int(n_)) for k_, st_, n_ in (x.split(":") for x in arg("--pgrid").split(","))]
        for h, lh, pal, info, nm in items:
            print(f"{nm:34s} {info.get('shape', ''):4s} {info['W']:2d}x{info['D']:2d} fl{info['fl']} tris {h.tris():4d} loin {lh.tris():3d} vol={info.get('volumes')} saute={info['skipped']}")
        render_grid(items, os.path.join(PREV, arg("--out", "pgrid") + ".png"), cols=int(arg("--cols", 4)), samples=int(arg("--samples", 12)))
    if "--pilglb" in argv:
        items = [make(k_, st_, int(n_)) for k_, st_, n_ in (x.split(":") for x in arg("--pilglb").split(","))]
        export_items(items, arg("--name", "village_pilotes.glb"), "village_pilotes.json")
    if "--pil" in argv:
        for spec_ in arg("--pil").split(","):
            k_, st_, n_ = spec_.split(":")
            h, lh, pal, info, nm = make(k_, st_, int(n_))
            print(nm, h.tris(), lh.tris(), info["skipped"], info.get("volumes"))
            render_one(h, lh, pal, info, nm, arg("--views", "jeu,quart").split(","))
    if "--one" in argv:
        for spec_ in arg("--one").split(","):
            n, idx = [int(x) for x in spec_.split(":")]
            h, lh, pal, info, nm = build_lot(n)[idx]
            print(nm, h.tris(), lh.tris(), info["skipped"])
            render_one(h, lh, pal, info, nm, arg("--views", "quart,jeu").split(","))


main()
