"""Décors de la carte : mobilier de ville et nature par région. Face vers -Y, base à z = 0.

Usage : blender --background --python art/blender/props.py
"""
import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import EXPORT, PREVIEW, Builder, export_glb, render, reset  # noqa: E402

import bmesh  # noqa: E402
import bpy  # noqa: E402
from mathutils import Matrix, Vector, noise  # noqa: E402

OUT = os.path.join(EXPORT, "decors")
LIMIT = 2000

STONE = (150, 142, 128)
DARK_STONE = (112, 108, 102)
PALE_STONE = (190, 182, 164)
WOOD = (122, 86, 54)
DARK_WOOD = (80, 56, 38)
LIGHT_WOOD = (170, 130, 86)
IRON = (52, 54, 60)
WATER = (74, 138, 162)
CLOTH_RED = (156, 66, 52)
CLOTH_BLUE = (62, 98, 122)
CREAM = (224, 212, 184)
ROPE = (176, 150, 104)
MOSS = (86, 110, 52)
LEAF = (78, 110, 48)
SNOW = (232, 238, 244)


class Prop(Builder):
    """Builder avec des solides fermés (normales recalculées à la fin)."""

    def solid(self, key, rgb, points, faces):
        bm = self.bm(key, rgb)
        verts = [bm.verts.new(p) for p in points]
        for f in faces:
            bm.faces.new([verts[i] for i in f])

    def hexa(self, key, rgb, p):
        """p : 4 points du dessous puis les 4 du dessus, dans le même ordre."""
        self.solid(key, rgb, p, [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4),
                                 (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)])

    def lathe(self, key, rgb, profile, sides=10, matrix=None, pos=(0, 0, 0)):
        """Solide de révolution : profile = [(rayon, z), ...] de bas en haut."""
        m = Matrix.Translation(pos) @ (matrix or Matrix.Identity(4))
        pts = []
        for r, z in profile:
            for i in range(sides):
                t = (i + 0.5) / sides * math.tau
                pts.append(m @ Vector((math.cos(t) * r, math.sin(t) * r, z)))
        faces = []
        for k in range(len(profile) - 1):
            for i in range(sides):
                j = (i + 1) % sides
                a, c = k * sides, (k + 1) * sides
                faces.append((a + i, a + j, c + j, c + i))
        faces.append(tuple(reversed(range(sides))))
        faces.append(tuple(range((len(profile) - 1) * sides, len(profile) * sides)))
        self.solid(key, rgb, pts, faces)

    def annulus(self, key, rgb, r_in, r_out, z0, z1, sides=12, matrix=None, pos=(0, 0, 0)):
        m = Matrix.Translation(pos) @ (matrix or Matrix.Identity(4))
        loop = [(r_out, z0), (r_out, z1), (r_in, z1), (r_in, z0)]
        pts = []
        for r, z in loop:
            for i in range(sides):
                t = (i + 0.5) / sides * math.tau
                pts.append(m @ Vector((math.cos(t) * r, math.sin(t) * r, z)))
        faces = []
        for k in range(4):
            for i in range(sides):
                j = (i + 1) % sides
                a, c = k * sides, (k + 1) % 4 * sides
                faces.append((a + i, a + j, c + j, c + i))
        self.solid(key, rgb, pts, faces)

    def rock(self, key, rgb, center, size, seed=0, rough=0.35, sub=2):
        """Rocher à facettes ; size = demi-dimensions."""
        bm = self.bm(key, rgb)
        geom = bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
        off = Vector((seed * 2.3, seed * 1.1, seed * 3.7))
        c = Vector(center)
        for v in geom["verts"]:
            d = v.co.normalized()
            k = 1 + noise.noise(d * 1.3 + off) * rough * 1.6 + noise.noise(d * 3.1 + off) * rough * 0.5
            v.co = c + Vector((d.x * size[0] * k, d.y * size[1] * k, d.z * size[2] * k))

    def crystal(self, key, rgb, base, direction, length, radius, sides=6):
        """Prisme à pointe."""
        a = Vector(base)
        axis = Vector(direction).normalized()
        u = axis.orthogonal().normalized()
        v = axis.cross(u)
        pts = []
        for h, r in ((0, radius * 0.8), (length * 0.72, radius)):
            for i in range(sides):
                t = i / sides * math.tau
                pts.append(a + axis * h + (u * math.cos(t) + v * math.sin(t)) * r)
        pts.append(a + axis * length)
        faces = [tuple(reversed(range(sides)))]
        for i in range(sides):
            j = (i + 1) % sides
            faces.append((i, j, sides + j, sides + i))
            faces.append((sides + i, sides + j, 2 * sides))
        self.solid(key, rgb, pts, faces)

    def gable(self, key, rgb, x0, x1, depth, z, height, thick=0.25):
        """Toit à deux pentes, faîtage parallèle à X."""
        for s in (-1, 1):
            low, high = Vector((0, s * depth / 2, z)), Vector((0, 0, z + height))
            up = Vector((0, 0, thick))
            quad = [Vector((x0, low.y, low.z)), Vector((x1, low.y, low.z)),
                    Vector((x1, 0, high.z)), Vector((x0, 0, high.z))]
            self.hexa(key, rgb, quad + [p + up for p in quad])


# ---------------------------------------------------------------- ville

def fontaine(b):
    b.lathe("pierre_sombre", DARK_STONE, [(9.4, 0), (9.4, 0.5)], 12)
    b.annulus("pierre", STONE, 7.2, 8.6, 0.5, 2.6, 12)
    b.annulus("margelle", PALE_STONE, 6.9, 9.0, 2.6, 3.1, 12)
    b.lathe("eau", WATER, [(7.3, 0.5), (7.3, 2.2)], 12)
    b.lathe("pierre", STONE, [(1.9, 0.5), (1.2, 1.8), (0.9, 5.0), (1.3, 5.6)], 8)
    b.lathe("margelle", PALE_STONE, [(1.2, 5.6), (3.6, 6.6), (3.8, 7.1)], 12)
    b.lathe("eau", WATER, [(3.3, 7.1), (3.3, 7.25)], 12)
    b.lathe("pierre", STONE, [(0.8, 7.2), (0.5, 9.4), (1.7, 10.0), (1.8, 10.3)], 8)
    b.crystal("margelle", PALE_STONE, (0, 0, 10.3), (0, 0, 1), 2.2, 0.55)
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 4
        d = Vector((math.cos(a), math.sin(a), 0))
        path = [d * 3.5 + Vector((0, 0, 7.0)), d * 4.6 + Vector((0, 0, 6.5)),
                d * 5.3 + Vector((0, 0, 4.7)), d * 5.7 + Vector((0, 0, 2.2))]
        for p, q in zip(path, path[1:]):
            b.tube("eau", WATER, p, q, 0.22, 0.28, 5)


def lantern(b, x, z):
    b.lathe("fer", IRON, [(0.35, z), (0.75, z + 0.25)], 4, pos=(x, 0, 0))
    b.lathe("lueur", (255, 206, 112), [(0.6, z + 0.25), (0.9, z + 1.7)], 4, pos=(x, 0, 0))
    b.lathe("fer", IRON, [(1.15, z + 1.7), (0.2, z + 2.5)], 4, pos=(x, 0, 0))


def lampadaire(b):
    b.lathe("pierre", DARK_STONE, [(1.0, 0), (0.8, 0.7)], 8)
    b.lathe("fer", IRON, [(0.45, 0.7), (0.35, 2.0), (0.22, 2.3), (0.18, 9.4)], 8)
    b.annulus("fer", IRON, 0.1, 0.4, 6.0, 6.3, 8)
    lantern(b, 0, 9.4)


def lampadaire_double(b):
    b.lathe("pierre", DARK_STONE, [(1.2, 0), (0.95, 0.9)], 8)
    b.lathe("fer", IRON, [(0.5, 0.9), (0.38, 2.4), (0.26, 2.8), (0.2, 12.4), (0.4, 12.8), (0.05, 13.6)], 8)
    for s in (-1, 1):
        b.tube("fer", IRON, (0, 0, 11.4), (s * 2.4, 0, 11.9), 0.16, 0.14, 5)
        b.tube("fer", IRON, (0, 0, 9.6), (s * 1.5, 0, 11.5), 0.11, 0.11, 4)
        b.tube("fer", IRON, (s * 2.4, 0, 11.9), (s * 2.4, 0, 11.2), 0.08, 0.08, 4)
        lantern(b, s * 2.4, 8.7)


def stall(b, cloth, goods):
    for x in (-3.8, 3.8):
        b.box("bois_sombre", DARK_WOOD, (x, -2.2, 3.1), (0.45, 0.45, 6.2))
        b.box("bois_sombre", DARK_WOOD, (x, 2.2, 3.8), (0.45, 0.45, 7.6))
    b.box("bois", WOOD, (0, -1.2, 1.6), (7.6, 2.6, 3.0))
    b.box("planches", LIGHT_WOOD, (0, -1.3, 3.3), (8.2, 3.2, 0.35))
    for i in range(8):
        x0, x1 = -4.4 + i * 1.1, -3.3 + i * 1.1
        key, rgb = ("toile", cloth) if i % 2 == 0 else ("toile_claire", CREAM)
        quad = [Vector((x0, -3.6, 6.0)), Vector((x1, -3.6, 6.0)), Vector((x1, 2.7, 7.7)), Vector((x0, 2.7, 7.7))]
        b.hexa(key, rgb, quad + [p + Vector((0, 0, 0.2)) for p in quad])
        b.solid(key, rgb, [(x0, -3.6, 6.2), (x1, -3.6, 6.2), ((x0 + x1) / 2, -3.65, 5.2),
                           ((x0 + x1) / 2, -3.5, 6.1)], [(0, 1, 2), (0, 2, 3), (1, 3, 2), (0, 3, 1)])
    b.box("bois", WOOD, (0, 2.2, 3.6), (7.4, 0.25, 0.9))
    goods(b)


def etal_fruits(b):
    def goods(b):
        colors = [("rouge", (176, 52, 40)), ("orange", (212, 130, 44)), ("vert", (120, 144, 52))]
        for i, (key, rgb) in enumerate(colors):
            x = -2.6 + i * 2.6
            b.box("bois_sombre", DARK_WOOD, (x, -1.4, 3.7), (2.2, 2.4, 0.5))
            for gx in range(3):
                for gy in range(3):
                    b.rock(key, rgb, (x - 0.65 + gx * 0.65, -2.2 + gy * 0.7, 4.15), (0.34, 0.34, 0.34),
                           rough=0, sub=1)
    stall(b, CLOTH_RED, goods)


def etal_tissus(b):
    def goods(b):
        colors = [("pourpre", (116, 70, 104)), ("ocre", (188, 142, 62)), ("sauge", (104, 128, 104))]
        for i, (key, rgb) in enumerate(colors):
            x = -2.6 + i * 2.6
            for dy, dz in ((-2.0, 3.95), (-0.9, 3.95), (-1.45, 4.8)):
                b.tube(key, rgb, (x - 1.0, dy, dz), (x + 1.0, dy, dz), 0.5, 0.5, 8)
            b.box(key, rgb, (x, 2.0, 3.0), (1.6, 0.15, 2.8))
    stall(b, CLOTH_BLUE, goods)


def banc(b):
    for x in (-2.9, 2.9):
        b.box("pierre", STONE, (x, 0, 0.8), (0.7, 2.0, 1.6))
        b.box("fer", IRON, (x, 1.05, 2.7), (0.3, 0.3, 2.6), tilt=Matrix.Rotation(math.radians(-10), 4, "X"))
        b.box("fer", IRON, (x, -0.1, 2.45), (0.3, 2.1, 0.22))
        b.box("fer", IRON, (x, -0.95, 2.05), (0.25, 0.25, 0.8))
    for y in (-0.72, 0.0, 0.72):
        b.box("bois", WOOD, (0, y, 1.75), (6.8, 0.62, 0.3))
    for z, y in ((2.7, 1.0), (3.55, 1.15)):
        b.box("bois", WOOD, (0, y, z), (6.8, 0.25, 0.65))


def barrel(b, matrix):
    b.lathe("bois", WOOD, [(1.2, 0), (1.52, 0.9), (1.64, 1.75), (1.52, 2.6), (1.2, 3.5)], 12, matrix)
    for z, r in ((0.4, 1.42), (1.0, 1.60), (2.5, 1.60), (3.1, 1.42)):
        b.annulus("fer", IRON, r - 0.2, r, z - 0.13, z + 0.13, 12, matrix)
    b.lathe("couvercle", LIGHT_WOOD, [(1.02, 3.45), (1.02, 3.56)], 12, matrix)


def tonneau(b):
    barrel(b, Matrix.Identity(4))


def tonneaux_pile(b):
    lie = Matrix.Rotation(math.pi / 2, 4, "X")
    for x, z in ((-1.7, 1.64), (1.7, 1.64), (0, 4.45)):
        barrel(b, Matrix.Translation((x, 1.75, z)) @ lie)
    for s in (-1, 1):
        b.solid("cale", DARK_WOOD, [(s * 3.0, -1.2, 0), (s * 4.1, -1.2, 0), (s * 3.0, -1.2, 1.0),
                                    (s * 3.0, 1.2, 0), (s * 4.1, 1.2, 0), (s * 3.0, 1.2, 1.0)],
                [(0, 1, 2), (3, 5, 4), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)])


def crate(b, center, s, rot):
    c = Vector(center)
    m = Matrix.Rotation(rot, 4, "Z")
    b.box("planches", LIGHT_WOOD, c, (s * 0.9, s * 0.9, s * 0.9), rot)
    t, h = s * 0.12, s / 2 - s * 0.06
    for a in (-1, 1):
        for c2 in (-1, 1):
            b.box("bois", WOOD, c + m @ Vector((a * h, c2 * h, 0)), (t, t, s), rot)
            b.box("bois", WOOD, c + m @ Vector((0, a * h, c2 * h)), (s, t, t), rot)
            b.box("bois", WOOD, c + m @ Vector((a * h, 0, c2 * h)), (t, s, t), rot)
    for a in (-1, 1):
        b.box("bois", WOOD, c + m @ Vector((0, a * s * 0.46, 0)), (s * 1.15, t * 0.6, t), rot,
              tilt=Matrix.Rotation(math.radians(45), 4, "Y"))


def caisse(b):
    crate(b, (0, 0, 1.5), 3.0, 0)


def caisses_pile(b):
    crate(b, (-1.8, 0, 1.5), 3.0, 0.08)
    crate(b, (1.7, 0.3, 1.3), 2.6, -0.15)
    crate(b, (-0.5, 0.1, 4.1), 2.2, 0.4)
    crate(b, (2.2, -2.1, 0.9), 1.8, 0.6)


def wheel(b, x, y, z, r):
    n = 12
    for i in range(n):
        a0, a1 = i / n * math.tau, (i + 1) / n * math.tau
        pts = []
        for xx in (x - 0.22, x + 0.22):
            for a, rr in ((a0, r - 0.4), (a1, r - 0.4), (a1, r), (a0, r)):
                pts.append((xx, y + math.cos(a) * rr, z + math.sin(a) * rr))
        b.hexa("bois_sombre", DARK_WOOD, pts)
    for i in range(8):
        a = i / 8 * math.tau
        b.tube("bois", WOOD, (x, y, z), (x, y + math.cos(a) * (r - 0.3), z + math.sin(a) * (r - 0.3)), 0.16, 0.14, 4)
    b.tube("fer", IRON, (x - 0.45, y, z), (x + 0.45, y, z), 0.45, 0.45, 8)


def charrette(b):
    for s in (-1, 1):
        wheel(b, s * 3.1, 0.8, 2.2, 2.2)
        for z in (3.15, 4.05):
            b.box("bois", WOOD, (s * 2.45, 0.5, z), (0.28, 7.0, 0.65))
        for y in (-2.8, 0.5, 3.8):
            b.box("bois_sombre", DARK_WOOD, (s * 2.65, y, 3.45), (0.25, 0.35, 2.1))
        b.tube("bois_sombre", DARK_WOOD, (s * 1.7, -2.8, 2.45), (s * 1.3, -7.6, 1.5), 0.24, 0.2, 6)
    b.tube("fer", IRON, (-3.1, 0.8, 2.2), (3.1, 0.8, 2.2), 0.2, 0.2, 6)
    b.box("planches", LIGHT_WOOD, (0, 0.5, 2.6), (5.0, 7.0, 0.35))
    b.box("bois", WOOD, (0, 3.95, 3.5), (5.0, 0.28, 1.6))
    b.box("bois_sombre", DARK_WOOD, (0, -7.4, 1.6), (3.0, 0.3, 0.3))
    b.box("bois_sombre", DARK_WOOD, (0, -2.6, 1.2), (0.4, 0.4, 2.5))
    for x, y, r in ((-1.1, 2.3, 1.2), (1.1, 1.9, 1.15), (0.1, 0.2, 1.3), (-0.9, -1.5, 1.0)):
        b.rock("sacs", ROPE, (x, y, 3.5), (r, r, r * 0.85), seed=int(r * 20), rough=0.12)


def puits(b):
    b.annulus("pierre", STONE, 2.7, 3.7, 0, 2.7, 10)
    b.annulus("margelle", PALE_STONE, 2.55, 3.95, 2.7, 3.2, 10)
    b.lathe("eau", (44, 84, 100), [(2.75, 0), (2.75, 1.6)], 10)
    for x in (-3.3, 3.3):
        b.box("bois_sombre", DARK_WOOD, (x, 0, 6.0), (0.55, 0.55, 5.8))
    b.tube("bois", WOOD, (-3.7, 0, 6.8), (3.7, 0, 6.8), 0.32, 0.32, 8)
    b.tube("corde", ROPE, (0.4, 0, 6.8), (0.4, 0, 4.9), 0.1, 0.1, 4)
    b.lathe("seau", LIGHT_WOOD, [(0.55, 3.9), (0.75, 4.9)], 8, pos=(0.4, 0, 0))
    b.annulus("fer", IRON, 0.6, 0.8, 4.55, 4.75, 8, pos=(0.4, 0, 0))
    b.tube("fer", IRON, (3.7, 0, 6.8), (4.4, 0, 6.8), 0.12, 0.12, 4)
    b.tube("fer", IRON, (4.4, 0, 6.8), (4.4, 0, 5.9), 0.12, 0.12, 4)
    b.gable("toit", (128, 60, 44), -4.4, 4.4, 6.4, 8.6, 2.4, 0.4)
    b.box("bois_sombre", DARK_WOOD, (0, 0, 8.9), (7.2, 0.45, 0.45))


def panneau_indicateur(b):
    for i in range(7):
        a = i / 7 * math.tau
        b.rock("pierre", STONE, (math.cos(a) * 0.9, math.sin(a) * 0.9, 0.3), (0.55, 0.55, 0.45), seed=i, sub=1)
    b.tube("bois_sombre", DARK_WOOD, (0, 0, 0), (0, 0, 8.4), 0.38, 0.3, 7)
    b.lathe("fer", IRON, [(0.45, 8.4), (0.05, 9.1)], 6)
    for z, a, key, rgb in ((7.4, 0.0, "planches", LIGHT_WOOD), (6.1, math.pi - 0.35, "bois", WOOD),
                           (4.8, 0.55, "planches", LIGHT_WOOD)):
        m = Matrix.Rotation(a, 4, "Z")
        outline = [(0.2, -0.5), (3.2, -0.5), (3.9, 0), (3.2, 0.5), (0.2, 0.5)]
        pts = [m @ Vector((x, y, z + h)) for y in (-0.45, -0.2) for x, h in outline]
        b.solid(key, rgb, pts, [(0, 1, 2, 3, 4), (9, 8, 7, 6, 5)] +
                [(i, i + 5, (i + 1) % 5 + 5, (i + 1) % 5) for i in range(5)])
        for k in range(4):
            b.box("fer", IRON, m @ Vector((1.0 + k * 0.55, -0.5, z)), (0.3, 0.08, 0.35), a)


def pont_pierre(b):
    """Pont en arche : on le traverse selon Y. Longueur 40, largeur 14."""
    n = 20

    def deck(y):
        return 1.0 + 7.0 * math.cos(y / 20 * math.pi / 2) ** 2

    def under(y):
        return max(0.0, 5.6 * math.sqrt(max(0.0, 1 - (y / 11) ** 2)))

    for i in range(n):
        y0, y1 = -20 + i * 2, -18 + i * 2

        def seg(key, rgb, x0, x1, lo0, lo1, hi0, hi1):
            b.hexa(key, rgb, [(x0, y0, lo0), (x1, y0, lo0), (x1, y1, lo1), (x0, y1, lo1),
                              (x0, y0, hi0), (x1, y0, hi0), (x1, y1, hi1), (x0, y1, hi1)])

        seg("pierre", STONE, -6, 6, under(y0), under(y1), deck(y0), deck(y1))
        seg("paves", PALE_STONE, -5.4, 5.4, deck(y0), deck(y1), deck(y0) + 0.25, deck(y1) + 0.25)
        for s in (-1, 1):
            seg("pierre", STONE, s * 6.4 - 0.6, s * 6.4 + 0.6, deck(y0) - 0.8, deck(y1) - 0.8,
                deck(y0) + 2.0, deck(y1) + 2.0)
            seg("pierre_sombre", DARK_STONE, s * 6.4 - 0.8, s * 6.4 + 0.8, deck(y0) + 2.0, deck(y1) + 2.0,
                deck(y0) + 2.5, deck(y1) + 2.5)
    for s in (-1, 1):
        for k in range(11):
            a = k / 10 * math.pi
            y, z = math.cos(a) * 11.4, math.sin(a) * 6.0
            b.box("pierre_sombre", DARK_STONE, (s * 6.15, y, z + 0.1), (0.6, 2.0, 1.2),
                  tilt=Matrix.Rotation(math.atan2(math.cos(a) * 11.4, -math.sin(a) * 6.0) + math.pi, 4, "X"))
        for y in (-20, 20):
            b.box("pierre_sombre", DARK_STONE, (s * 6.4, y, 2.2), (2.2, 2.2, 4.4))
            b.lathe("paves", PALE_STONE, [(1.5, 4.4), (0.1, 5.6)], 4, pos=(s * 6.4, y, 0))


def ponton(b):
    """Ponton de bois : on y entre par -Y. Tablier à z = 3."""
    for i in range(18):
        y = -13.6 + i * 1.6
        key, rgb = ("planches", LIGHT_WOOD) if i % 3 else ("bois", WOOD)
        b.box(key, rgb, (random.uniform(-0.15, 0.15), y, 3.0), (8.0, 1.45, 0.4), random.uniform(-0.02, 0.02))
    for x in (-3.4, 3.4):
        b.box("bois_sombre", DARK_WOOD, (x, 0, 2.55), (0.6, 28.4, 0.6))
        for i, y in enumerate((-13, -4.4, 4.4, 13)):
            top = 5.0 if i % 2 else 3.9
            b.tube("bois_sombre", DARK_WOOD, (x * 1.2, y, 0), (x * 1.2, y, top), 0.65, 0.55, 8)
            b.annulus("corde", ROPE, 0.4, 0.75, top - 0.9, top - 0.35, 8, pos=(x * 1.2, y, 0))
    b.annulus("corde", ROPE, 0.5, 1.1, 3.2, 3.5, 10, pos=(-2.4, 10.5, 0))
    crate(b, (2.2, 8.5, 4.2), 2.0, 0.3)


def pierre_teleportation(b):
    """Monument des villages-relais : monolithe runique, lueur turquoise visible de loin."""
    glow = (92, 236, 232)
    b.lathe("pierre_sombre", DARK_STONE, [(10, 0), (9.6, 0.8)], 12)
    b.lathe("pierre", STONE, [(7.6, 0.8), (7.3, 1.6)], 12)
    b.annulus("lueur", glow, 5.4, 6.1, 1.55, 1.75, 24)
    b.lathe("pierre_sombre", DARK_STONE, [(3.9, 1.6), (3.4, 3.0)], 8)
    b.lathe("monolithe", (86, 92, 110), [(3.3, 3.0), (2.9, 11), (2.1, 17.5), (0.2, 21.0)], 6)
    for z, r in ((6.0, 3.34), (10.5, 3.08), (15.0, 2.6)):
        b.annulus("lueur", glow, r - 0.5, r, z, z + 0.45, 6)
    for z, w in ((7.6, 1.0), (8.9, 0.65), (12.5, 0.8), (13.6, 0.45)):
        r = 2.95 - max(0, z - 11) * 0.12
        b.box("lueur", glow, (0, -r * 0.93, z), (w * 1.3, 0.4, 0.8))
    b.lathe("lueur", glow, [(0.05, 21.8), (2.5, 25.0), (0.05, 29.0)], 6)
    b.annulus("or", (212, 172, 80), 3.6, 4.4, 24.6, 25.3, 16)
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 4
        x, y = math.cos(a) * 8.0, math.sin(a) * 8.0
        b.lathe("pierre", STONE, [(1.2, 0.5), (0.85, 5.2), (0.2, 6.2)], 5, pos=(x, y, 0))
        b.crystal("lueur", glow, (x, y, 6.6), (0, 0, 1), 1.8, 0.5)


# ---------------------------------------------------------------- nature

def rocher_petit(b):
    b.rock("roche", (124, 118, 108), (0, 0, 0.8), (1.7, 1.4, 1.2), seed=3)
    b.rock("roche_sombre", (98, 94, 88), (1.7, -0.7, 0.35), (0.8, 0.7, 0.55), seed=5, sub=1)


def rocher_moyen(b):
    b.rock("roche", (124, 118, 108), (0, 0, 2.2), (3.6, 3.0, 3.1), seed=11)
    b.rock("roche_sombre", (98, 94, 88), (3.4, -1.0, 1.0), (2.0, 1.8, 1.6), seed=7)
    b.rock("roche_sombre", (98, 94, 88), (-3.2, -1.8, 0.5), (1.2, 1.1, 0.8), seed=2, sub=1)


def rocher_grand(b):
    b.rock("roche", (124, 118, 108), (0, 0, 5.5), (6.5, 5.5, 8.0), seed=21, sub=3)
    b.rock("roche_sombre", (98, 94, 88), (6.0, -1.5, 2.8), (4.2, 3.8, 4.4), seed=9)
    b.rock("roche_sombre", (98, 94, 88), (-5.8, -2.5, 1.6), (3.2, 2.8, 2.6), seed=13)
    b.rock("mousse", MOSS, (-0.5, 0.3, 12.0), (3.6, 3.0, 1.2), seed=21, rough=0.25)


def rocher_mousse(b):
    b.rock("roche", (106, 106, 96), (0, 0, 1.6), (3.8, 3.0, 2.4), seed=31)
    b.rock("mousse", MOSS, (-0.3, 0.1, 3.0), (3.2, 2.6, 1.3), seed=31, rough=0.3)
    b.rock("mousse", MOSS, (2.9, -1.4, 0.5), (1.4, 1.2, 0.8), seed=4, sub=1)
    for x, y, h in ((-3.4, -1.8, 1.0), (-2.8, -2.6, 0.7)):
        b.tube("pied", CREAM, (x, y, 0), (x, y, h), 0.18, 0.14, 5)
        b.lathe("chapeau", (166, 70, 50), [(0.55, h), (0.4, h + 0.3), (0.05, h + 0.45)], 8, pos=(x, y, 0))


def bush(b, rgb, spots, cards=40, key="feuillage"):
    for i, (x, y, z, r) in enumerate(spots):
        b.blob(key, rgb, (x, y, z), r, 0.8, 0.2, seed=i + 2)
        b.leaves(key, rgb, (x, y, z), r * 1.08, cards, r * 0.22, 0.8)


BUSH_SPOTS = [(0, 0, 1.8, 2.2), (2.0, 0.3, 1.1, 1.5), (-1.9, -0.2, 1.2, 1.6), (0.3, -1.5, 0.9, 1.3)]


def buisson(b):
    bush(b, LEAF, BUSH_SPOTS)


def buisson_baies(b):
    bush(b, (64, 98, 54), BUSH_SPOTS)
    for x, y, z, r in BUSH_SPOTS:
        for _ in range(9):
            d = Vector((random.gauss(0, 1), -abs(random.gauss(0, 1)), random.uniform(0, 1.4))).normalized()
            p = Vector((x, y, z)) + Vector((d.x, d.y, d.z * 0.8)) * r * 1.2
            b.rock("baies", (172, 44, 54), p, (0.24, 0.24, 0.24), rough=0, sub=1)


def buisson_sec(b):
    wood = (140, 108, 72)
    for k in range(13):
        a = k * 2.4
        mid = Vector((math.cos(a) * random.uniform(0.6, 1.6), math.sin(a) * random.uniform(0.6, 1.6),
                      random.uniform(1.0, 2.4)))
        b.tube("bois_sec", wood, (0, 0, 0), mid, 0.24, 0.12, 4)
        for _ in range(3):
            tip = mid + Vector((random.uniform(-1.2, 1.2), random.uniform(-1.2, 1.2), random.uniform(0.2, 1.4)))
            b.tube("bois_sec", wood, mid, tip, 0.11, 0.03, 3)
            if random.random() < 0.55:
                b.leaves("feuilles_seches", (168, 148, 88), tip, 0.35, 4, 0.34)


def blade(b, key, rgb, base, tip, width):
    p, t = Vector(base), Vector(tip)
    u = Vector((width, 0, 0))
    v = Vector((0, width * 0.55, 0))
    b.solid(key, rgb, [p - u, p + v, p + u, p - v, t],
            [(0, 3, 2, 1), (0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)])


def reeds(b, count, spread, heads):
    for i in range(count):
        a, r = random.random() * math.tau, math.sqrt(random.random()) * spread
        p = Vector((math.cos(a) * r, math.sin(a) * r, 0))
        h = random.uniform(2.6, 6.0)
        lean = Vector((random.uniform(-1, 1), random.uniform(-1, 1), 0))
        key, rgb = ("tige", (112, 128, 62)) if i % 3 else ("tige_seche", (162, 148, 88))
        blade(b, key, rgb, p, p + lean + Vector((0, 0, h)), 0.22)
    for _ in range(heads):
        a, r = random.random() * math.tau, math.sqrt(random.random()) * spread * 0.8
        p = Vector((math.cos(a) * r, math.sin(a) * r, 0))
        top = p + Vector((random.uniform(-0.5, 0.5), random.uniform(-0.5, 0.5), random.uniform(5.0, 7.0)))
        b.tube("tige", (112, 128, 62), p, top, 0.12, 0.08, 4)
        up = (top - p).normalized()
        b.tube("quenouille", (96, 62, 40), top - up * 1.4, top, 0.3, 0.3, 6)
        b.tube("tige_seche", (162, 148, 88), top, top + up * 0.7, 0.07, 0.02, 3)


def roseaux(b):
    reeds(b, 55, 2.6, 9)


def roseaux_touffe(b):
    reeds(b, 40, 1.5, 0)
    b.rock("vase", (82, 70, 52), (0, 0, 0.15), (2.2, 2.0, 0.5), seed=6, sub=1)


def mushroom(b, x, y, h, r, key, rgb, lean=(0, 0)):
    top = Vector((x + lean[0], y + lean[1], h))
    mid = Vector((x + lean[0] * 0.3, y + lean[1] * 0.3, h * 0.5))
    b.tube("pied", (214, 204, 178), (x, y, 0), mid, r * 0.32, r * 0.2, 8)
    b.tube("pied", (214, 204, 178), mid, top, r * 0.2, r * 0.17, 8)
    b.lathe("lamelles", (168, 150, 124), [(r * 0.2, h - r * 0.18), (r * 0.96, h)], 12, pos=(top.x, top.y, 0))
    b.lathe(key, rgb, [(r, h), (r * 0.93, h + r * 0.24), (r * 0.66, h + r * 0.48),
                       (r * 0.3, h + r * 0.62), (r * 0.03, h + r * 0.66)], 12, pos=(top.x, top.y, 0))
    for k in range(7):
        a = k * 2.4
        d = 0.35 + 0.45 * (k % 3) / 2
        z = h + r * (0.64 - 0.45 * d * d)
        b.rock("taches", CREAM, (top.x + math.cos(a) * r * d, top.y + math.sin(a) * r * d, z),
               (r * 0.12, r * 0.12, r * 0.07), rough=0, sub=1)


def champignon_geant(b):
    mushroom(b, 0, 0, 13, 7, "chapeau", (122, 72, 112), (1.0, 0))
    mushroom(b, -4.2, -2.4, 4.5, 2.4, "chapeau", (122, 72, 112), (-0.7, -0.3))


def champignons_grappe(b):
    for x, y, h, r, lean in ((0, 0.5, 6, 2.8, (0.3, 0.3)), (2.8, -0.8, 3.8, 2.0, (0.8, -0.2)),
                             (-2.4, -1.2, 2.8, 1.6, (-0.6, -0.3)), (0.5, -2.8, 1.5, 0.9, (0, -0.2))):
        mushroom(b, x, y, h, r, "chapeau", (64, 126, 128), lean)


def cactus_part(b, pts, r):
    green = (88, 122, 72)
    for p, q in zip(pts, pts[1:]):
        b.tube("cactus", green, p, q, r, r, 9)
    for p in pts[1:]:
        b.rock("cactus", green, p, (r, r, r), rough=0, sub=2)


def cactus_colonne(b):
    cactus_part(b, [(0, 0, 0), (0, 0, 11)], 1.3)
    cactus_part(b, [(0, 0, 4.2), (3.0, 0, 4.8), (3.0, 0, 8.4)], 0.85)
    cactus_part(b, [(0, 0, 6.0), (-2.6, 0, 6.6), (-2.6, 0, 9.2)], 0.75)
    for p in ((0, 0, 12.3), (3.0, 0, 9.25)):
        b.lathe("fleur", (212, 100, 108), [(0.25, p[2] - 0.15), (0.7, p[2] + 0.3), (0.1, p[2] + 0.4)], 7,
                pos=(p[0], p[1], 0))
    b.rock("sable", (196, 176, 134), (0, 0, 0), (2.6, 2.4, 0.5), seed=2, sub=1)


def cactus_rond(b):
    for x, y, r in ((0, 0, 1.8), (2.5, -0.7, 1.15), (-1.9, -1.4, 0.8)):
        b.rock("cactus", (96, 128, 70), (x, y, r * 0.8), (r, r, r * 0.92), rough=0, sub=2)
        for k in range(9):
            a = k / 9 * math.tau
            for el in (0.2, 0.75):
                d = Vector((math.cos(a) * math.cos(el), math.sin(a) * math.cos(el), math.sin(el)))
                p = Vector((x, y, r * 0.8)) + d * r * 0.93
                b.crystal("epines", CREAM, p, d, 0.4, 0.07, 3)
        b.lathe("fleur", (212, 100, 108), [(0.15, r * 1.65), (r * 0.35, r * 1.9), (0.08, r * 1.97)], 7, pos=(x, y, 0))


def cluster(b, key, rgb, items):
    for x, y, h, r, tx, ty in items:
        b.crystal(key, rgb, (x, y, 0.1), (tx, ty, 1), h, r)


def cristal_sel(b):
    cluster(b, "sel", (236, 226, 218), [(0, 0, 5.0, 1.0, 0.1, 0.05), (1.2, -0.5, 3.0, 0.7, 0.55, -0.2),
                                         (-1.1, -0.3, 2.4, 0.65, -0.6, -0.1)])
    cluster(b, "sel_rose", (222, 184, 176), [(0.2, -1.3, 1.8, 0.55, 0.1, -0.6), (-0.5, 1.0, 3.2, 0.6, -0.3, 0.45)])
    b.rock("croute", (206, 198, 182), (0, 0, 0.1), (2.6, 2.3, 0.55), seed=8, sub=1)


def cristal_sel_amas(b):
    for i in range(16):
        a, r = i * 2.4, 0.6 + i * 0.27
        x, y = math.cos(a) * r, math.sin(a) * r
        s = random.uniform(0.7, 1.7) * (1.25 - i / 22)
        key, rgb = ("sel", (236, 226, 218)) if i % 3 else ("sel_rose", (222, 184, 176))
        b.box(key, rgb, (x, y, s * 0.6), (s * 1.4, s * 1.4, s * 1.4), random.random() * 3,
              tilt=Matrix.Rotation(random.uniform(-0.45, 0.45), 4, "X"))
    cluster(b, "sel", (236, 226, 218), [(0, 0, 5.5, 0.9, 0.12, 0), (1.0, 0.8, 3.8, 0.65, 0.45, 0.3)])
    b.rock("croute", (206, 198, 182), (0, 0, 0), (5.0, 4.6, 0.55), seed=12)


def cristal_glace(b):
    cluster(b, "glace", (150, 206, 236), [(0, 0, 11.0, 1.4, 0.06, 0.04), (1.7, -0.4, 6.5, 0.95, 0.45, -0.1)])
    cluster(b, "glace_claire", (206, 236, 248), [(-1.6, -0.5, 5.0, 0.85, -0.5, -0.2), (0.3, -1.7, 3.0, 0.6, 0.1, -0.6)])
    b.rock("neige", SNOW, (0, 0, 0.1), (3.4, 3.0, 0.9), seed=14)


def cristal_glace_amas(b):
    for i in range(11):
        a = i * 2.4
        r = 0.5 + i * 0.34
        d = Vector((math.cos(a), math.sin(a), 0))
        key, rgb = ("glace", (150, 206, 236)) if i % 2 else ("glace_claire", (206, 236, 248))
        tilt = 0.12 + i * 0.065
        b.crystal(key, rgb, d * r, (d.x * tilt, d.y * tilt, 1), 7.5 - i * 0.48, 0.95 - i * 0.045)
    b.rock("neige", SNOW, (0, 0, 0), (5.0, 4.6, 0.9), seed=17)


def rocher_neige(b):
    b.rock("roche", (104, 112, 124), (0, 0, 2.4), (4.2, 3.4, 3.4), seed=41)
    b.rock("roche", (104, 112, 124), (3.6, -1.2, 1.0), (2.0, 1.7, 1.6), seed=43)
    b.rock("neige", SNOW, (-0.2, 0.1, 4.7), (3.5, 2.9, 1.5), seed=41, rough=0.28)
    b.rock("neige", SNOW, (3.6, -1.2, 2.25), (1.6, 1.35, 0.7), seed=43, rough=0.25)


def pools(b, spots):
    for i, (x, y, r) in enumerate(spots):
        b.lathe("lave", (255, 108, 28), [(r, 0), (r * 0.8, 0.16)], 7, Matrix.Rotation(i * 1.3, 4, "Z"), (x, y, 0))
        b.rock("basalte", (52, 46, 46), (x - r * 0.8, y + 0.2, 0.2), (r * 0.45, r * 0.4, 0.4), seed=i + 60, sub=1)


def rocher_volcanique(b):
    b.rock("basalte", (52, 46, 46), (0, 0, 2.4), (4.0, 3.4, 3.5), seed=51, rough=0.45)
    b.rock("basalte", (52, 46, 46), (3.6, -1.5, 1.0), (2.1, 1.8, 1.7), seed=53, rough=0.45)
    # fissures de lave : des coulées qui épousent la surface
    bm = b.bm("basalte", (52, 46, 46))
    bm.verts.ensure_lookup_table()
    bm.normal_update()
    for start in (Vector((-1.6, -3.2, 4.2)), Vector((1.4, -3.0, 2.8)), Vector((-3.4, -0.8, 3.0))):
        p = min(bm.verts, key=lambda v: (v.co - start).length)
        for _ in range(4):
            lower = [e.other_vert(p) for e in p.link_edges if e.other_vert(p).co.z < p.co.z - 0.05]
            if not lower:
                break
            q = random.choice(lower)
            b.tube("lave", (255, 108, 28), p.co + p.normal * 0.1, q.co + q.normal * 0.1, 0.27, 0.22, 4)
            p = q
    pools(b, [(-3.4, -3.0, 1.5), (-1.8, -3.7, 1.0), (1.6, -3.6, 0.8), (4.8, 0.6, 1.1)])


def colonnes_basalte(b):
    spots = [(0, 0, 10.0), (2.1, 0.2, 7.6), (-2.1, 0.1, 8.4), (1.0, -1.85, 5.2), (-1.1, -1.8, 3.4),
             (1.1, 1.85, 8.8), (-1.0, 1.9, 6.2), (3.2, -1.7, 2.4), (-3.2, -1.6, 1.6), (0.1, -3.6, 1.5)]
    for i, (x, y, h) in enumerate(spots):
        key, rgb = ("basalte", (58, 52, 52)) if i % 2 else ("basalte_clair", (80, 72, 70))
        b.lathe(key, rgb, [(1.22, 0), (1.18, h - 0.25), (0.95, h)], 6, pos=(x, y, 0))
    pools(b, [(-3.0, -3.0, 1.3), (-1.6, -4.0, 0.8), (3.9, 0.4, 1.0), (2.4, -3.4, 0.7)])


def column(b, x, y, height, broken=True):
    b.box("pierre_sombre", DARK_STONE, (x, y, 0.45), (3.8, 3.8, 0.9))
    b.lathe("pierre", PALE_STONE, [(1.65, 0.9), (1.4, 1.5)], 10, pos=(x, y, 0))
    z, i = 1.5, 0
    while z < height - 0.01:
        h = min(2.2, height - z)
        b.lathe("pierre", PALE_STONE, [(1.3, z + 0.08), (1.26, z + h)], 10,
                pos=(x + random.uniform(-0.1, 0.1), y + random.uniform(-0.1, 0.1), 0))
        z += h
        i += 1
    if broken:
        b.rock("pierre", PALE_STONE, (x + 0.2, y, height), (1.1, 1.0, 0.8), seed=int(height), rough=0.5, sub=1)


def ruine_colonne(b):
    column(b, 0, 0, 11.5)
    b.tube("pierre", PALE_STONE, (2.6, -2.2, 1.15), (5.8, -3.2, 1.15), 1.25, 1.2, 10)
    b.tube("pierre", PALE_STONE, (6.5, -2.6, 0.9), (7.9, -1.4, 0.9), 1.2, 1.2, 10)
    for i, (x, y) in enumerate(((-2.8, -1.8), (-1.2, -3.2), (3.2, 1.8))):
        b.rock("pierre_sombre", DARK_STONE, (x, y, 0.4), (0.9, 0.8, 0.6), seed=i, sub=1)
    b.rock("mousse", MOSS, (-1.3, -1.3, 0.9), (1.2, 1.1, 0.45), seed=6, sub=1)


def ruine_arche(b):
    column(b, -6, 0, 12, False)
    column(b, 6, 0, 12, False)
    for x in (-6, 6):
        b.box("pierre_sombre", DARK_STONE, (x, 0, 12.4), (3.6, 3.6, 0.8))
    n = 13
    for i in range(n):
        if i in (8, 9):
            continue
        a0, a1 = math.pi - i / n * math.pi, math.pi - (i + 0.94) / n * math.pi
        pts = []
        for y in (-1.3, 1.3):
            for a, r in ((a0, 4.7), (a1, 4.7), (a1, 7.3), (a0, 7.3)):
                pts.append((math.cos(a) * r, y, 12.8 + math.sin(a) * r))
        key, rgb = ("pierre", PALE_STONE) if i % 2 else ("pierre_claire", (204, 196, 178))
        b.hexa(key, rgb, pts)
    for i, (x, y, s) in enumerate(((2.0, -2.0, 1.4), (3.6, 1.4, 1.0), (0.4, -3.0, 0.8))):
        b.box("pierre_claire", (204, 196, 178), (x, y, s * 0.55), (s * 1.8, s * 1.3, s * 1.2), i * 0.8,
              tilt=Matrix.Rotation(0.2, 4, "X"))
    b.rock("mousse", MOSS, (-6.8, -1.6, 0.8), (1.6, 1.2, 0.8), seed=9, sub=1)


def ruine_mur(b):
    heights = [7, 8, 8, 6, 3, 2, 4, 5, 2]
    for col, rows in enumerate(heights):
        for row in range(rows):
            if col in (1, 2) and 3 <= row <= 5:
                continue  # fenêtre
            offset = 0.5 if row % 2 else 0.0
            key, rgb = ("pierre", STONE) if (col * 3 + row) % 4 else ("pierre_claire", PALE_STONE)
            b.box(key, rgb, (-8 + col * 2.0 + offset, random.uniform(-0.12, 0.12), 0.6 + row * 1.2),
                  (1.9, 2.0, 1.15), random.uniform(-0.03, 0.03))
    b.box("pierre_claire", PALE_STONE, (-5.0, 0, 7.45), (4.6, 2.3, 0.55))
    for i, (x, y) in enumerate(((0.2, -2.4), (2.5, -3.6), (4.2, -2.1), (6.0, -3.9), (8.4, -2.6))):
        b.box("pierre", STONE, (x, y, 0.4 + i * 0.03), (1.7, 1.1, 0.8 + i * 0.06), i * 1.1)
    b.rock("mousse", MOSS, (-7.6, -1.0, 0.5), (1.7, 0.9, 0.9), seed=3, sub=1)


BARK = (92, 68, 48)
CUT = (182, 142, 96)


def souche(b):
    b.lathe("ecorce", BARK, [(2.5, 0), (1.85, 0.8), (1.7, 2.6)], 11)
    b.lathe("coupe", CUT, [(1.5, 2.55), (1.5, 2.75)], 11)
    b.annulus("cerne", (138, 100, 66), 0.85, 1.0, 2.72, 2.79, 11)
    b.annulus("cerne", (138, 100, 66), 0.3, 0.42, 2.72, 2.79, 11)
    for k in range(5):
        a = k * math.tau / 5 + 0.4
        b.tube("ecorce", BARK, (math.cos(a) * 1.2, math.sin(a) * 1.2, 1.1),
               (math.cos(a) * 3.8, math.sin(a) * 3.8, 0.1), 0.75, 0.18, 6)
    b.crystal("ecorce", BARK, (-1.2, 0.7, 2.4), (-0.15, 0.1, 1), 1.7, 0.45, 4)
    b.rock("mousse", MOSS, (1.4, -1.2, 1.2), (0.9, 0.8, 0.6), seed=5, sub=1)


def tronc_couche(b):
    b.tube("ecorce", BARK, (-7, 0, 1.6), (7, 0, 1.4), 1.7, 1.4, 11)
    for x, r, z, s in ((-7.0, 1.4, 1.6, -1), (7.0, 1.15, 1.4, 1)):
        b.tube("coupe", CUT, (x, 0, z), (x + s * 0.12, 0, z), r, r, 11)
        b.tube("cerne", (138, 100, 66), (x + s * 0.1, 0, z), (x + s * 0.17, 0, z), r * 0.5, r * 0.5, 11)
    for a, c in (((-2.5, 0, 2.2), (-3.8, -0.6, 4.7)), ((2.8, -0.5, 1.8), (4.6, -3.2, 2.4)),
                 ((0.8, 0.5, 2.0), (1.8, 2.4, 3.8))):
        b.tube("ecorce", BARK, a, c, 0.6, 0.25, 7)
    for x, s in ((-4.6, 1.7), (-0.4, 1.3), (4.4, 1.0)):
        b.rock("mousse", MOSS, (x, 0, 2.85), (s, 0.9, 0.45), seed=int(s * 10), sub=1)
    for x, z in ((1.6, 1.5), (2.6, 1.1)):
        b.lathe("champignon", (206, 150, 90), [(0.75, z), (0.5, z + 0.25), (0.08, z + 0.32)], 8, pos=(x, -1.55, 0))


# nom -> fonction ; l'ordre est celui de la planche (ville puis nature par région)
PROPS = {
    "Fontaine": fontaine, "Lampadaire": lampadaire, "Lampadaire_double": lampadaire_double,
    "Etal_fruits": etal_fruits, "Etal_tissus": etal_tissus, "Banc": banc, "Puits": puits,
    "Tonneau": tonneau, "Tonneaux_pile": tonneaux_pile, "Caisse": caisse, "Caisses_pile": caisses_pile,
    "Charrette": charrette, "Panneau_indicateur": panneau_indicateur, "Pont_pierre": pont_pierre,
    "Ponton": ponton, "Pierre_teleportation": pierre_teleportation,
    "Rocher_petit": rocher_petit, "Rocher_moyen": rocher_moyen, "Rocher_grand": rocher_grand,
    "Rocher_mousse": rocher_mousse, "Buisson": buisson, "Buisson_baies": buisson_baies,
    "Buisson_sec": buisson_sec, "Roseaux": roseaux, "Roseaux_touffe": roseaux_touffe,
    "Champignon_geant": champignon_geant, "Champignons_grappe": champignons_grappe,
    "Cactus_colonne": cactus_colonne, "Cactus_rond": cactus_rond, "Cristal_sel": cristal_sel,
    "Cristal_sel_amas": cristal_sel_amas, "Cristal_glace": cristal_glace,
    "Cristal_glace_amas": cristal_glace_amas, "Rocher_neige": rocher_neige,
    "Rocher_volcanique": rocher_volcanique, "Colonnes_basalte": colonnes_basalte,
    "Ruine_colonne": ruine_colonne, "Ruine_arche": ruine_arche, "Ruine_mur": ruine_mur,
    "Souche": souche, "Tronc_couche": tronc_couche,
}


def ground_and_measure(b):
    """Coupe tout à z = 0, oriente les faces vers l'extérieur, renvoie les dimensions."""
    verts = [v for bm, _ in b.groups.values() for v in bm.verts]
    for v in verts:
        if v.co.z < 0:
            v.co.z = 0
    low = min(v.co.z for v in verts)
    assert low < 0.05, f"{b.name} flotte à z = {low:.2f}"
    for bm, _ in b.groups.values():
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        # les faces à plat sur le sol sont invisibles et scintillent quand elles se superposent
        flat = [f for f in bm.faces if all(v.co.z < 1e-4 for v in f.verts)]
        bmesh.ops.delete(bm, geom=flat, context="FACES")
    verts = [v for bm, _ in b.groups.values() for v in bm.verts]
    return [round(max(v.co[i] for v in verts) - min(v.co[i] for v in verts), 2) for i in range(3)]


def glow_materials():
    for mat in bpy.data.materials:
        if mat.name.endswith(("_lueur", "_lave")):
            bsdf = mat.node_tree.nodes["Principled BSDF"]
            bsdf.inputs["Emission Color"].default_value = bsdf.inputs["Base Color"].default_value
            bsdf.inputs["Emission Strength"].default_value = 1.2


def main():
    reset()
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(PREVIEW, exist_ok=True)
    manifest, roots = {}, []
    for i, (name, fn) in enumerate(PROPS.items()):
        random.seed(300 + i)
        b = Prop(name)
        fn(b)
        dims = ground_and_measure(b)
        root, report = b.finish()
        tris = sum(v["tris"] for v in report.values())
        assert tris < LIMIT, f"{name}: {tris} triangles"
        glow_materials()
        export_glb(root, os.path.join(OUT, name + ".glb"))
        manifest[name] = {"triangles": tris, "dimensions": dims,
                          "couleurs": {k: v["rgb"] for k, v in report.items()}}
        roots.append((root, dims))
        print("DECOR", name, tris, dims)
    with open(os.path.join(EXPORT, "decors.json"), "w", encoding="utf-8") as f:
        json.dump(manifest, f, indent=1)
    # Planche catalogue : chaque modèle est mis à l'échelle de sa case.
    cols = 7
    for i, (root, (dx, dy, dz)) in enumerate(roots):
        s = min(2.2, 11.5 / max(dx, dy * 0.8, dz))
        root.scale = (s, s, s)
        root.location = ((i % cols - (cols - 1) / 2) * 15, (len(roots) // cols - (i // cols) - 0.5) * 18, 0.04)
        root.rotation_euler.z = math.radians(28)
    render(os.path.join(PREVIEW, "decors.png"), (0, 38, 1), 150, 116, res=(2000, 1350))
    print("TOTAL", len(roots))


main()
