"""PNJ stylisés d'Orrevane : visage modelé, coiffures volumiques, mains à doigts, tenues de métier.

Usage : blender --background --python art/blender/npcs.py [-- --no-render | --detail-only]
Chaque personnage fait face à -Y, pieds en Z = 0, environ 5,5 studs. Sa droite est du côté -X.
Il est découpé en 15 objets nommés comme les parties R15 ; l'origine de chaque objet est
l'articulation qui le relie à son parent. Un matériau par slot de couleur.
Exports : art/export/pnj/<id>.glb, art/export/pnj.json, art/preview/pnj.png et pnj_detail.png.
"""
import json
import math
import os
import random
import sys
import zlib

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import EXPORT, PREVIEW, reset, srgb_to_linear  # noqa: E402
import bmesh  # noqa: E402
import bpy  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

PARTS = [
    "Head", "UpperTorso", "LowerTorso",
    "LeftUpperArm", "LeftLowerArm", "LeftHand",
    "RightUpperArm", "RightLowerArm", "RightHand",
    "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
    "RightUpperLeg", "RightLowerLeg", "RightFoot",
]
TRI_MIN, TRI_MAX, MESH_MAX = 3000, 8000, 20000
TRI_TARGET = 7900

# couleurs communes
LEATHER = (104, 70, 46)
DLEATHER = (62, 44, 34)
STEEL = (158, 164, 172)
IRON = (86, 88, 94)
GOLD = (214, 170, 70)
BRASS = (176, 138, 74)
WOOD = (122, 86, 54)
LINEN = (224, 214, 190)
STRAW = (210, 178, 104)
BREAD = (196, 132, 62)
PAPER = (232, 220, 188)
GREEN = (86, 128, 68)
GLASS_R = (176, 54, 60)
GLASS_B = (60, 124, 168)
FLAME = (255, 196, 92)
FISH = (126, 150, 160)

# nombre de côtés réellement utilisés pour un tube (budget de triangles)
SIDES = {14: 8, 12: 8, 10: 7, 9: 6, 8: 6, 7: 5, 6: 4, 5: 4, 4: 3, 3: 3, 16: 10}

METALLIC = {"steel": 0.9, "iron": 0.8, "gold": 0.9, "brass": 0.85}


def mix(a, b, k):
    return tuple(int(round(a[i] * (1 - k) + b[i] * k)) for i in range(3))


def shade(c, k):
    return tuple(max(0, min(255, int(round(v * k)))) for v in c)


def V(x, y, z):
    return Vector((x, y, z))


def interp(table, x):
    """Interpolation linéaire dans une table [(x, v1, v2, ...)] triée."""
    if x <= table[0][0]:
        return table[0][1:]
    for a, b in zip(table, table[1:]):
        if x <= b[0]:
            k = (x - a[0]) / (b[0] - a[0])
            return tuple(a[i] + (b[i] - a[i]) * k for i in range(1, len(a)))
    return table[-1][1:]


class Profile:
    """Volume vertical décrit par des sections (z, demi-largeur, avant, arrière). t = 0 devant."""

    def __init__(self, table, n=2.3, cx=0.0, cy=0.0):
        self.table, self.n, self.cx, self.cy = table, n, cx, cy

    @property
    def zs(self):
        return [r[0] for r in self.table]

    def dims(self, z):
        return interp(self.table, z)

    def pt(self, t, z, infl=0.0):
        w, f, b = self.dims(z)
        s, c = math.sin(t), math.cos(t)
        e = 2 / self.n
        x = (w + infl) * math.copysign(abs(s) ** e, s)
        y = -((f if c > 0 else b) + infl) * math.copysign(abs(c) ** e, c)
        return V(self.cx + x, self.cy + y, z)

    def front(self, x, z, infl=0.0):
        """Point de la face avant à l'abscisse x."""
        w, f, _ = self.dims(z)
        k = min(0.98, abs(x - self.cx) / (w + infl))
        return V(x, self.cy - (f + infl) * (1 - k ** self.n) ** (1 / self.n), z)


class Part:
    """Géométrie d'une partie R15, un indice de matériau par slot."""

    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()
        self.slots = []

    def slot(self, key):
        if key not in self.slots:
            self.slots.append(key)
        return self.slots.index(key)

    def faces(self, key, verts_faces):
        idx = self.slot(key)
        for vs in verts_faces:
            try:
                f = self.bm.faces.new(vs)
            except ValueError:
                continue
            f.material_index = idx
            f.smooth = True

    def loft(self, key, rings, cap0=True, cap1=True, closed=True):
        rv = [[self.bm.verts.new(p) for p in ring] for ring in rings]
        n = len(rv[0])
        quads = []
        for a, b in zip(rv, rv[1:]):
            for i in range(n if closed else n - 1):
                j = (i + 1) % n
                quads.append((a[i], a[j], b[j], b[i]))
        if cap0:
            quads.append(tuple(reversed(rv[0])))
        if cap1:
            quads.append(tuple(rv[-1]))
        self.faces(key, quads)

    def path(self, key, points, radii, sides=6, flat=1.0, flat_axis=None, cap=True):
        """Tube le long d'une ligne brisée ; flat écrase la section selon flat_axis."""
        pts = [Vector(p) for p in points]
        if isinstance(radii, (int, float)):
            radii = [radii] * len(pts)
        radii = list(radii)
        sides = SIDES.get(sides, sides)
        if len(pts) >= 9:
            # un point sur deux suffit pour les longues courbes
            keep = sorted(set(range(0, len(pts), 2)) | {len(pts) - 1})
            if len(keep) >= 5:
                pts, radii = [pts[i] for i in keep], [radii[i] for i in keep]
        rings, side = [], None
        for i, p in enumerate(pts):
            d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
            if side is None:
                side = Vector(flat_axis).cross(d) if flat_axis else d.orthogonal()
                if side.length < 1e-4:
                    side = d.orthogonal()
            side = (side - d * side.dot(d)).normalized()
            other = d.cross(side)
            r = radii[i]
            rings.append([p + side * math.cos(a) * r + other * math.sin(a) * r * flat
                          for a in (k / sides * math.tau for k in range(sides))])
        self.loft(key, rings, cap, cap)

    def ball(self, key, center, radii, sub=1, rot=None):
        if isinstance(radii, (int, float)):
            radii = (radii, radii, radii)
        sub = 1 if max(radii) < 0.066 else min(sub, 2)
        m = Matrix.Translation(Vector(center))
        if rot is not None:
            m = m @ rot
        m = m @ Matrix.Diagonal((*radii, 1))
        geom = bmesh.ops.create_icosphere(self.bm, subdivisions=sub, radius=1, matrix=m)
        idx = self.slot(key)
        for v in geom["verts"]:
            for f in v.link_faces:
                f.material_index = idx
                f.smooth = True

    def box(self, key, center, size, rot=None):
        m = Matrix.Translation(Vector(center))
        if rot is not None:
            m = m @ rot
        m = m @ Matrix.Diagonal((*size, 1))
        geom = bmesh.ops.create_cube(self.bm, size=1, matrix=m)
        idx = self.slot(key)
        for v in geom["verts"]:
            for f in v.link_faces:
                f.material_index = idx
                f.smooth = False

    def sheet(self, key, fn, nu, nv, thick=0.025):
        """Étoffe : fn(u, v) -> point, u et v dans [0, 1]. Deux faces et un chant."""
        nu, nv = max(6, round(nu * 0.68)), max(4, round(nv * 0.7))
        grid = [[fn(i / nu, j / nv) for i in range(nu + 1)] for j in range(nv + 1)]
        back = []
        for j in range(nv + 1):
            row = []
            for i in range(nu + 1):
                du = grid[j][min(i + 1, nu)] - grid[j][max(i - 1, 0)]
                dv = grid[min(j + 1, nv)][i] - grid[max(j - 1, 0)][i]
                n = du.cross(dv)
                n = n.normalized() if n.length > 1e-7 else V(0, -1, 0)
                row.append(grid[j][i] + n * thick)
            back.append(row)
        a = [[self.bm.verts.new(p) for p in r] for r in grid]
        b = [[self.bm.verts.new(p) for p in r] for r in back]
        quads = []
        for j in range(nv):
            for i in range(nu):
                quads.append((a[j][i], a[j + 1][i], a[j + 1][i + 1], a[j][i + 1]))
                quads.append((b[j][i], b[j][i + 1], b[j + 1][i + 1], b[j + 1][i]))
        for i in range(nu):
            quads.append((a[0][i], a[0][i + 1], b[0][i + 1], b[0][i]))
            quads.append((a[nv][i + 1], a[nv][i], b[nv][i], b[nv][i + 1]))
        for j in range(nv):
            quads.append((a[j + 1][0], a[j][0], b[j][0], b[j + 1][0]))
            quads.append((a[j][nu], a[j + 1][nu], b[j + 1][nu], b[j][nu]))
        self.faces(key, quads)

    def band(self, key, prof, z, height, infl, sides=18, t0=0.0, t1=math.tau):
        """Ceinture ou galon épousant un profil."""
        full = t1 - t0 >= math.tau - 1e-3
        ts = [t0 + (t1 - t0) * i / sides for i in range(sides if full else sides + 1)]
        rings = [[prof.pt(t, z + dz, infl + di) for t in ts]
                 for dz, di in ((-height / 2, -0.02), (-height * 0.38, 0), (height * 0.38, 0), (height / 2, -0.02))]
        self.loft(key, rings, False, False, closed=full)


# ---------------------------------------------------------------- personnage

class Npc:
    def __init__(self, spec):
        self.s = spec
        self.female = spec["sex"] == "f"
        self.age = spec["age"]
        self.g = spec.get("girth", 1.0)
        self.parts = {n: Part(n) for n in PARTS}
        self.rng = random.Random(zlib.crc32(spec["id"].encode()))
        skin = spec["skin"]
        hair = spec["hair"]
        self.colors = {
            "skin": skin,
            "skin_shade": mix(skin, (150, 74, 60), 0.16),
            "lips": mix(skin, (168, 62, 66), 0.52 if self.female else 0.3),
            "mouth": mix(skin, (60, 24, 24), 0.72),
            "eye_white": (232, 228, 220),
            "iris": spec.get("eyes", (84, 58, 40)),
            "pupil": (22, 16, 16),
            "lash": mix(hair, (24, 16, 12), 0.65),
            "hair": hair,
            "hair_shade": shade(hair, 0.8),
            "brow": shade(mix(hair, (70, 50, 40), 0.35), 0.8),
            "cloth": spec["cloth"],
            "cloth_dark": shade(spec["cloth"], 0.68),
            "cloth2": spec.get("cloth2", LINEN),
            "accent": spec.get("accent", GOLD),
            "legs": spec["legs"],
            "boots": spec.get("boots", DLEATHER),
            "sole": (34, 28, 26),
            "stitch": mix(spec["cloth"], (236, 220, 180), 0.55),
            "leather": LEATHER, "dleather": DLEATHER, "steel": STEEL, "iron": IRON,
            "gold": GOLD, "brass": BRASS, "wood": WOOD, "linen": LINEN, "straw": STRAW,
            "bread": BREAD, "paper": PAPER, "green": GREEN, "red": GLASS_R, "blue": GLASS_B,
            "flame": FLAME, "fish": FISH,
            "apron": spec.get("apron", LINEN),
            "cape": spec.get("cape", spec["cloth"]),
            "hat": spec.get("hat_color", shade(spec["cloth"], 0.75)),
        }
        self._profiles()
        self._arm_pose()

    def p(self, name):
        return self.parts[name]

    # ---------------- gabarit

    def _profiles(self):
        g = self.g
        belly = self.s.get("belly", 0.0)
        if self.female:
            torso = [(2.98, .38, .23, .24), (3.18, .355, .22, .22), (3.42, .40, .25, .23),
                     (3.68, .45, .34, .25), (3.86, .46, .33, .26), (4.05, .53, .25, .26),
                     (4.20, .52, .20, .23), (4.32, .34, .16, .19), (4.42, .15, .13, .15)]
            hips = [(2.36, .28, .18, .20), (2.56, .49, .27, .32), (2.76, .49, .27, .31), (3.02, .38, .23, .24)]
            self.shoulder, self.hip_x = 0.55, 0.23
        else:
            torso = [(2.98, .44, .26, .26), (3.20, .43, .26, .25), (3.45, .48, .29, .27),
                     (3.72, .57, .34, .30), (3.95, .64, .34, .32), (4.14, .65, .27, .29),
                     (4.28, .49, .22, .25), (4.42, .20, .17, .19)]
            hips = [(2.36, .30, .18, .20), (2.56, .45, .25, .29), (2.78, .46, .26, .28), (3.02, .44, .26, .26)]
            self.shoulder, self.hip_x = 0.67, 0.24

        def fat(z, lo, hi):
            return max(0.0, 1 - abs(z - lo) / hi)

        torso = [(z, w * g + belly * fat(z, 3.15, .6) * .6, f * g + belly * fat(z, 3.15, .65), b * g)
                 for z, w, f, b in torso[:-1]] + [torso[-1]]
        hips = [(z, w * g + belly * fat(z, 3.0, .6) * .6, f * g + belly * fat(z, 3.0, .6), b * g)
                for z, w, f, b in hips]
        self.torso = Profile(torso, 2.35)
        self.hips = Profile(hips, 2.35)
        self.shoulder *= g

    def _arm_pose(self):
        """Points épaule / coude / poignet de chaque bras (côté : -1 droite, +1 gauche)."""
        self.arm = {}
        bent = self.s.get("bent", "")
        for side, letter, prefix in ((-1, "R", "Right"), (1, "L", "Left")):
            x = side * (self.shoulder + 0.045)
            sh = V(x, 0.02, 4.08)
            if letter in bent:
                el = V(x + side * 0.2, 0.05, 3.30)
                wr = V(x + side * 0.24, -0.52, 3.16)
                frame = (V(0, -1, -0.05).normalized(), V(0, 0, 1), V(-side, 0, 0))
            else:
                el = V(x + side * 0.15, 0.04, 3.27)
                wr = V(x + side * 0.24, -0.08, 2.54)
                down = (wr - el).normalized()
                frame = (down, V(0, -1, 0), V(-side, 0, 0))
            self.arm[prefix] = (sh, el, wr, frame)

    def grip(self, prefix):
        """Point où passe la poignée d'un objet tenu."""
        _, _, wr, (down, _, palm) = self.arm[prefix]
        return wr + down * 0.20 + palm * 0.085

    # ---------------- tête et visage

    def head_profile(self):
        s = self.s
        jaw = s.get("jaw", 0.98 if self.female else 1.07)
        wide = s.get("face_w", 1.0) * (0.99 if self.female else 1.02)
        base = 4.55
        rows = [(0.00, .075, .245, .00), (0.05, .150, .300, .07), (0.14, .225 * jaw, .305, .15),
                (0.25, .285 * jaw, .320, .24), (0.37, .325, .325, .33), (0.50, .340, .320, .375),
                (0.62, .350, .335, .390), (0.75, .348, .322, .385), (0.86, .305, .265, .335),
                (0.94, .215, .175, .240), (0.985, .105, .080, .120)]
        return Profile([(base + z * 0.92, w * wide, f, b) for z, w, f, b in rows], 2.25)

    def hz(self, rel):
        return 4.55 + rel * 0.92

    def face_y(self, x, z):
        """Profondeur de la face, orbites et pommettes comprises."""
        p = self.head.front(x, z)
        return p.y + self.face_push(x, z)

    def face_push(self, x, z):
        d = 0.0
        for sx in (-0.135, 0.135):
            d += 0.050 * math.exp(-(((x - sx) / 0.085) ** 2 + ((z - self.hz(0.52)) / 0.062) ** 2))
        for sx in (-0.2, 0.2):
            d -= 0.016 * math.exp(-(((x - sx) / 0.09) ** 2 + ((z - self.hz(0.36)) / 0.07) ** 2))
        if self.age >= 55:
            for sx in (-0.2, 0.2):
                d += 0.018 * math.exp(-(((x - sx) / 0.08) ** 2 + ((z - self.hz(0.25)) / 0.07) ** 2))
        return d

    def on_face(self, x, rel, out=0.0):
        z = self.hz(rel)
        return V(x, self.face_y(x, z) - out, z)

    def build_head(self):
        h = self.p("Head")
        self.head = prof = self.head_profile()
        s = self.s
        n = 28
        # angles resserrés sur la face
        ts = []
        for i in range(n):
            u = i / n * 2 - 1
            ts.append(math.pi * (0.55 * u + 0.45 * u ** 3))
        rels = [0, .03, .07, .13, .20, .255, .31, .37, .43, .475, .515, .555, .61, .68, .76,
                .84, .91, .955, .985]
        rings = []
        for rel in rels:
            z = self.hz(rel)
            ring = []
            for t in ts:
                q = prof.pt(t, z)
                if math.cos(t) > 0:
                    q.y += self.face_push(q.x, z) * min(1.0, math.cos(t) * 1.6)
                ring.append(q)
            rings.append(ring)
        h.loft("skin", rings, True, True)

        nr = 0.13 if self.female else 0.165
        h.path("skin", [V(0, 0.07, 4.28), V(0, 0.045, 4.50), V(0, 0.02, 4.72)],
               [nr * 1.15, nr, nr * 1.05], 12)
        self.build_eyes()
        self.build_nose()
        self.build_mouth()
        self.build_ears()
        if self.age >= 50:
            self.build_wrinkles()
        if s.get("beard"):
            self.build_beard(s["beard"])
        self.build_hair(s["style"])
        if s.get("hat"):
            self.build_hat(s["hat"])
        if s.get("glasses"):
            self.build_glasses()

    def build_eyes(self):
        h = self.p("Head")
        fem = self.female
        for side in (-1, 1):
            cx, rel = side * 0.132, 0.515
            c = self.on_face(cx, rel, -0.008)
            rx, rz = 0.070, 0.044 if fem else 0.040
            h.ball("eye_white", c, (rx, 0.030, rz), 2)
            iris = c + V(-side * 0.004, -0.027, -0.001)
            h.path("iris", [iris, iris + V(0, -0.006, 0)], 0.031, 12)
            h.path("pupil", [iris + V(0, -0.006, 0), iris + V(0, -0.009, 0)], 0.015, 8)
            h.ball("eye_white", iris + V(0.010, -0.010, 0.009), 0.005, 1)

            def lid(dz, bulge, out, radius, key, spread=1.12):
                pts, rr = [], []
                for i in range(9):
                    u = i / 8 * 2 - 1
                    arc = 1 - u * u
                    x = c.x + u * rx * spread
                    z = c.z + dz * arc + (0.004 if u * side > 0 else -0.002) * abs(u)
                    y = c.y - bulge * arc - out + 0.012 * u * u
                    pts.append(V(x, y, z))
                    rr.append(radius * (0.35 + 0.65 * arc ** 0.5))
                h.path(key, pts, rr, 6)

            lid(rz * 1.22, 0.028, 0.004, 0.012, "skin")
            lid(rz * 0.96, 0.030, 0.012, 0.0075 if fem else 0.0055, "lash", 1.14 if fem else 1.05)
            lid(-rz * 1.05, 0.022, 0.004, 0.008, "skin_shade" if self.age >= 55 else "skin", 1.05)
            # sourcil
            tilt = self.s.get("brow", 0.0)
            pts, rr = [], []
            for i, (u, lift, r) in enumerate(((-0.95, 0.000, .007), (-0.4, 0.016, .013), (0.15, 0.025, .015),
                                              (0.65, 0.021, .012), (1.05, 0.000, .005))):
                x = cx + u * side * 0.080
                z_rel = 0.515 + 0.098 + lift * 0.85 + (tilt * 0.014 * u)
                pts.append(self.on_face(x, z_rel, 0.008))
                rr.append(r * (0.72 if fem else 1.0))
            h.path("brow", pts, rr, 6, 0.7, (0, 1, 0))

    def build_nose(self):
        h = self.p("Head")
        k = self.s.get("nose", 0.86 if self.female else 1.05)
        # (hauteur relative, demi-largeur, saillie)
        stations = [(0.545, .018, .004), (0.50, .021, .020), (0.455, .025, .043), (0.41, .033, .068),
                    (0.375, .044, .082), (0.348, .046, .066), (0.332, .030, .020)]
        rings = []
        for rel, w, d in stations:
            w, d = w * k, d * k
            z = self.hz(rel)
            base = self.face_y(0, z)
            ring = []
            for i in range(9):
                u = i / 8 * 2 - 1
                x = u * w * 1.35
                prof = max(0.0, 1 - abs(u) ** 1.8)
                ring.append(V(x, self.face_y(x, z) + 0.008 - (d + 0.008) * prof - 0 * base, z))
            rings.append(ring)
        h.loft("skin", rings, False, False, closed=False)
        for side in (-1, 1):
            h.ball("skin", self.on_face(side * 0.036 * k, 0.362, 0.022 * k), (0.026 * k, 0.027 * k, 0.022 * k), 2)
            h.ball("mouth", self.on_face(side * 0.022 * k, 0.340, 0.027 * k), (0.011, 0.012, 0.005), 1)

    def build_mouth(self):
        h = self.p("Head")
        w = self.s.get("mouth_w", 0.098 if self.female else 0.108)
        smile = self.s.get("smile", 0.35)
        full = self.s.get("lips", 1.15 if self.female else 0.85)

        def line(dz_rel, shape, radius, out, key, flat=0.75, scale=1.0):
            pts, rr = [], []
            for i in range(11):
                u = i / 10 * 2 - 1
                rel = 0.245 + dz_rel * shape(u) + smile * 0.022 * u * u
                pts.append(self.on_face(u * w * scale, rel, out * (1 - u * u * 0.6)))
                rr.append(max(0.003, radius * (1 - abs(u) ** 2.2)))
            h.path(key, pts, rr, 8, flat, (0, 1, 0))

        line(0.017, lambda u: 1 - 0.45 * math.exp(-(u / 0.18) ** 2) - 0.8 * u * u, 0.0135 * full, 0.010, "lips")
        line(-0.023, lambda u: 1 - u * u, 0.0175 * full, 0.007, "lips", scale=0.88)
        line(0.0, lambda u: 0, 0.0055, 0.019, "mouth", 0.7, 1.03)

    def build_ears(self):
        h = self.p("Head")
        z = self.hz(0.47)
        w = self.head.dims(z)[0]
        for side in (-1, 1):
            c = V(side * (w + 0.012), 0.065, z)

            def at(y, dz, x=0.0):
                return c + V(side * (x + max(0, y) * 0.35), y, dz)

            outline = [at(-0.040, -0.045), at(-0.030, 0.045, .008), at(-0.005, 0.100, .018),
                       at(0.045, 0.102, .026), at(0.072, 0.052, .028), at(0.060, -0.015, .022),
                       at(0.022, -0.065, .012), at(-0.012, -0.100, .004)]
            h.path("skin", outline, [.016, .020, .021, .022, .021, .018, .019, .022], 7)
            h.ball("skin", at(0.012, 0.008, -0.004), (0.020, 0.058, 0.085), 2)
            h.ball("skin_shade", at(0.016, 0.014, 0.017), (0.007, 0.028, 0.040), 1)
            h.ball("skin", at(-0.022, -0.018, 0.016), (0.013, 0.017, 0.024), 1)
            if self.s.get("earring"):
                h.ball("gold", at(-0.006, -0.125, 0.012), 0.025, 1)

    def build_wrinkles(self):
        h = self.p("Head")
        for side in (-1, 1):
            h.path("skin_shade", [self.on_face(side * x, r, 0.001) for x, r in
                                  ((.068, .37), (.112, .30), (.132, .225))], [.003, .007, .002], 4)
            h.path("skin_shade", [self.on_face(side * x, r, 0.002) for x, r in
                                  ((.205, .525), (.250, .545))], [.005, .001], 4)
        for rel, w in ((0.72, .14), (0.765, .10)):
            h.path("skin_shade", [self.on_face(u * w, rel + 0.008 * (1 - u * u), 0.0)
                                  for u in (-1, -.5, 0, .5, 1)], [.001, .004, .004, .004, .001], 4)

    def build_beard(self, kind):
        h = self.p("Head")
        key = "hair"
        if kind == "stubble":
            self.colors["stubble"] = mix(self.s["skin"], self.s["hair"], 0.5)
            key = "stubble"
            for rel, w in ((0.14, .13), (0.09, .10), (0.19, .15)):
                for i in range(7):
                    u = (i / 6 * 2 - 1) * w
                    h.ball(key, self.on_face(u, rel + 0.012 * (i % 2), -0.002), 0.008, 1)
        # moustache
        thick = {"stubble": 0.006, "mustache": 0.028, "short": 0.020, "full": 0.027, "long": 0.027,
                 "goatee": 0.017}[kind]
        for side in (-1, 1) if kind != "stubble" else ():
            h.path(key, [self.on_face(side * x, r, 0.028 if x < .1 else 0.015) for x, r in
                         ((.006, .300), (.060, .293), (.112, .262), (.150, .215 if kind != "mustache" else .27))],
                   [thick * 0.8, thick, thick * 0.65, 0.004], 7, 0.7, (0, 1, 0))
        if kind in ("mustache", "stubble"):
            return
        length = {"stubble": 0.0, "short": 0.07, "full": 0.15, "long": 0.52, "goatee": 0.09}[kind]
        vol = {"stubble": 0.004, "short": 0.026, "full": 0.052, "long": 0.058, "goatee": 0.03}[kind]
        span = 0.62 if kind == "goatee" else 1.72
        nu, nv = 26, 7

        def fn(u, v):
            t = (u * 2 - 1) * span
            side_k = abs(t) / span
            top = 0.17 + (0.25 * side_k ** 2.2 if kind != "goatee" else 0.0)
            if abs(t) < 0.45:
                top = 0.205
            rel = top * (1 - v) + 0.01 * v
            z = self.hz(rel)
            edge = math.sin(math.pi * min(1, max(0, v * 0.9 + 0.08))) ** 0.5
            ridge = 1 + (0.28 * math.sin(t * 17 + v * 5) if kind != "stubble" else 0)
            q = self.head.pt(t, z, 0.004 + vol * edge * ridge)
            q.y += self.face_push(q.x, z)
            drop = max(0.0, v - 0.45) / 0.55
            q.z -= length * drop ** 1.3 * (1 - side_k ** 1.5) * (1 + 0.07 * math.sin(t * 13))
            if kind == "long":
                q.x *= 1 - 0.35 * drop
                q.y -= 0.07 * math.sin(drop * 2.2)
            return q

        h.sheet(key, fn, nu, nv, -0.012)

    def hairline(self, style, t):
        a = abs(t)
        table = [(0, .795), (0.55, .80), (0.95, .70), (1.22, .56), (1.38, .62), (1.62, .63),
                 (1.95, .40), (2.45, .24), (math.pi, .20)]
        if style in ("long", "wavy", "bob", "braids", "braid"):
            table = [(0, .795), (0.5, .775), (0.9, .64), (1.2, .45), (1.62, .30), (2.3, .18), (math.pi, .16)]
        if style in ("receding",):
            table = [(0, .93), (0.45, .87), (0.8, .91), (1.1, .60), (1.4, .62), (1.65, .62), (2.2, .30), (math.pi, .22)]
        return interp(table, a)[0]

    @staticmethod
    def rounded_top(rings, rise):
        """Referme le dernier anneau en dôme au lieu d'un disque plat."""
        top = rings[-1]
        mid = sum(top, Vector()) / len(top)
        for k, up in ((0.68, 0.65), (0.32, 0.94)):
            rings.append([mid + (q - mid) * k + V(0, 0, rise * up) for q in top])
        return rings

    def scalp(self, style, vol, ridges=13, amp=0.28, part=0.0, key="hair", floor=0.0, ceil=1.0, top_extra=0.0):
        h = self.p("Head")
        nu, nv = 26, 5
        rings = []
        phase = self.rng.uniform(0, 6)
        for j in range(nv + 1):
            v = j / nv
            ring = []
            for i in range(nu):
                t = -math.pi + i / nu * math.tau
                lo = max(self.hairline(style, t), floor)
                rel = lo + (min(ceil, 0.992) - lo) * v ** 0.85
                z = self.hz(rel)
                grow = min(1.0, 0.18 + v * 3.2)
                ridge = 1 + amp * math.sin(t * ridges + v * 3.5 + phase + part * math.sin(v * 3)) \
                    + 0.12 * math.sin(t * 5 - v * 8)
                extra = top_extra * max(0.0, math.cos(t)) * math.sin(min(1.0, v * 1.4) * math.pi)
                q = self.head.pt(t, z, (vol * ridge + extra) * grow + 0.006)
                if math.cos(t) > 0.5:
                    q.y += self.face_push(q.x, z) * 0.5
                q.z += (vol * 1.1 + extra * 0.5) * v ** 2
                ring.append(q)
            rings.append(ring)
        if ceil >= 0.9:
            self.rounded_top(rings, 0.05)
        h.loft(key, rings, False, True)
        # revers de la lisière
        inner = [self.head.pt(-math.pi + i / nu * math.tau,
                              self.hz(max(self.hairline(style, -math.pi + i / nu * math.tau), floor) + 0.02), -0.004)
                 for i in range(nu)]
        h.loft(key, [inner, rings[0]], False, False)

    def lock(self, pts, radius, key="hair", flat=0.55):
        n = len(pts)
        rr = [radius * (0.55 + 0.6 * math.sin(math.pi * (i + 0.35) / (n + 0.2))) for i in range(n)]
        rr[-1] = radius * 0.12
        self.p("Head").path(key, pts, rr, 10, flat, (0, 1, 0))

    def braid(self, part, start, mid, end, radius, count, key="hair"):
        a, b, c = Vector(start), Vector(mid), Vector(end)
        count += 2  # maillons rapprochés pour une tresse continue
        for i in range(count):
            u = i / (count - 1)
            q = a * (1 - u) ** 2 + b * 2 * u * (1 - u) + c * u * u
            r = radius * (1 - 0.45 * u)
            off = (1 if i % 2 else -1) * r * 0.32
            self.p(part).ball(key, q + V(off, 0, 0), (r * 0.95, r * 0.85, r * 1.25), 1 if r < .07 else 2,
                              Matrix.Rotation(off * 9, 4, "Y"))
        self.p(part).ball("accent", c + V(0, 0, -radius * 0.4), (radius * .55, radius * .55, radius * .28), 1)
        self.p(part).ball(key, c + V(0, 0, -radius * 0.95), (radius * .45, radius * .45, radius * .75), 1)

    def curtain(self, bottom, flare, wave, spread=1.85):
        """Nappe de cheveux dans le dos et sur les côtés."""
        h = self.p("Head")
        phase = self.rng.uniform(0, 6)

        def fn(u, v):
            t = math.pi + (u * 2 - 1) * (math.pi - 1.28) * spread / 1.85
            top = self.hz(0.64)
            z = top + (bottom - top) * v
            ref = max(z, self.hz(0.30))
            q = self.head.pt(t, ref, 0.045 + flare * math.sin(v * 2.4) + wave * math.sin(u * 38 + phase) * (0.4 + v)
                             + wave * 0.7 * math.sin(v * 15 + u * 9))
            q.z = z + 0.05 * math.sin(u * 31) * v ** 4
            if z < 4.5:
                q.y = max(q.y, 0.12 + (4.5 - z) * 0.45)
                q.x *= 1 + (4.5 - z) * 0.25
            return q

        h.sheet("hair", fn, 22, 8, 0.03)

    def build_hair(self, style):
        h = self.p("Head")
        hat = self.s.get("hat")
        covered = hat in ("hood", "coif", "scarf", "helmet")
        if style == "bald":
            # couronne de cheveux sur les côtés et la nuque seulement
            def ring(u, v):
                t = 1.3 + (math.tau - 2.6) * u
                t = math.atan2(math.sin(t), math.cos(t))
                lo = min(0.54, self.hairline("short", t))
                rel = lo + (0.63 - lo) * v
                return self.head.pt(t, self.hz(rel), 0.008 + 0.016 * math.sin(math.pi * v))

            h.sheet("hair", ring, 24, 5, -0.01)
            return
        if covered:
            if style in ("long", "wavy", "braid", "braids"):
                for side in (-1, 1):
                    self.lock([self.on_face(side * .05, .80, .02), self.on_face(side * .22, .74, .035),
                               V(side * .335, -.15, self.hz(.52)), V(side * .34, -.13, self.hz(.25))], 0.045)
            elif hat != "helmet":
                self.lock([self.on_face(-.18, .83, .02), self.on_face(.02, .80, .03), self.on_face(.2, .76, .02)], 0.035)
            if style == "braid":
                self.braid("Head", (-.24, .05, 4.62), (-.42, -.30, 4.35), (-.30, -.42, 3.85), 0.095, 8)
            return
        top = hat in ("brim", "cap", "toque", "straw", "noble")
        ceil = 0.84 if top else 1.0

        def fringe_side(direction):
            for i, (r, drop, rad) in enumerate(((0.915, 0.0, .075), (0.87, 0.03, .06), (0.835, 0.06, .045))):
                self.lock([self.on_face(-direction * (.16 - i * .03), r, .035),
                           self.on_face(direction * (.03 + i * .04), r - .02 - drop * .4, .075 - i * .015),
                           self.on_face(direction * (.19 + i * .035), r - .07 - drop, .05),
                           V(direction * (.345 + i * .006), -.13 + i * .03, self.hz(.68 - drop * 1.6))], rad)

        def curtains(low):
            for side in (-1, 1):
                self.lock([self.on_face(side * .015, .90, .035), self.on_face(side * .16, .835, .07),
                           self.on_face(side * .285, .67, .06), V(side * .365, -.14, self.hz(.40)),
                           V(side * .36, -.10, self.hz(low))], 0.075)

        if style == "crop":
            self.scalp(style, 0.022, 19, 0.2, ceil=ceil)
        elif style == "receding":
            self.scalp(style, 0.026, 15, 0.25, ceil=ceil)
        elif style == "short":
            self.scalp(style, 0.055, 11, 0.32, part=1.5, ceil=ceil, top_extra=0 if top else 0.03)
            if not top:
                fringe_side(1 if self.rng.random() < 0.5 else -1)
        elif style == "swept":
            self.scalp(style, 0.055, 15, 0.3, part=2.5, ceil=ceil, top_extra=0 if top else 0.085)
        elif style == "curly":
            self.scalp(style, 0.05, 9, 0.2, ceil=ceil)
            count = 58
            for i in range(count):
                v = (i + 0.5) / count
                t = i * 2.39996
                t = math.atan2(math.sin(t), math.cos(t))
                lo = self.hairline("short", t) + 0.02
                rel = lo + (0.97 - lo) * v
                if top and rel > 0.82:
                    continue
                q = self.head.pt(t, self.hz(rel), 0.07)
                r = self.rng.uniform(0.055, 0.082)
                h.ball("hair" if i % 3 else "hair_shade", q + V(0, 0, 0.03 * v), r, 1)
        elif style in ("long", "wavy"):
            self.scalp(style, 0.05, 13, 0.28, ceil=ceil)
            self.curtain(3.80 if style == "long" else 4.02, 0.07 if style == "long" else 0.12,
                         0.014 if style == "long" else 0.032)
            curtains(0.12)
        elif style == "bob":
            self.scalp(style, 0.065, 13, 0.22, ceil=ceil)
            self.curtain(4.58, 0.10, 0.012, 2.0)
            fringe_side(1)
        elif style in ("bun", "ponytail"):
            self.scalp("short", 0.045, 17, 0.28, part=2.0, ceil=ceil)
            if not top:
                curtains(0.55 if style == "bun" else 0.42)
            if style == "bun":
                c = V(0, 0.38, self.hz(0.70 if top else 0.86))
                h.ball("hair", c, (0.19, 0.17, 0.17), 2)
                for k in range(2):
                    pts = [c + V(math.cos(a) * (.17 - k * .05), .05 + k * .07, math.sin(a) * (.15 - k * .045))
                           for a in (i / 14 * math.tau for i in range(15))]
                    h.path("hair_shade", pts, 0.028, 5)
            else:
                h.ball("accent", V(0, 0.39, self.hz(0.68)), (0.085, 0.07, 0.085), 1)
                self.p("Head").path("hair", [V(0, .39, self.hz(.69)), V(0, .55, self.hz(.60)),
                                             V(.02, .58, self.hz(.30)), V(.05, .50, 4.40), V(.03, .45, 4.15)],
                                    [.07, .13, .125, .09, .012], 10, 0.75, (0, 1, 0))
        elif style == "braid":
            self.scalp(style, 0.05, 13, 0.28, ceil=ceil)
            curtains(0.38)
            self.braid("Head", (.18, .28, 4.78), (.55, .12, 4.40), (.34, -.40, 3.88), 0.115, 9)
        elif style == "braids":
            self.scalp(style, 0.05, 13, 0.28, ceil=ceil)
            curtains(0.38)
            for side in (-1, 1):
                self.braid("Head", (side * .30, .14, 4.74), (side * .48, -.12, 4.40), (side * .30, -.40, 3.95),
                           0.088, 8)
        elif style == "receding_long":
            self.scalp("receding", 0.035, 13, 0.3, ceil=ceil)
            self.curtain(4.20, 0.08, 0.02)

    def brim(self, key, z, r_in, r_out, droop, wob=0.0, tilt=0.0):
        h = self.p("Head")
        n = 22
        rings = []
        for k, dz in ((0.0, 0.0), (0.55, 0.012), (1.0, 0.0), (1.0, -0.028), (0.0, -0.03)):
            ring = []
            for i in range(n):
                a = i / n * math.tau
                r = r_in + (r_out - r_in) * k
                zz = z + dz - droop * k * k + wob * k * math.sin(a * 3 + 1) + tilt * math.cos(a) * k
                ring.append(V(math.sin(a) * r, 0.05 - math.cos(a) * r * 1.04, zz + (1 - math.cos(a)) * 0.0))
            rings.append(ring)
        h.loft(key, rings, False, False)

    def dome(self, key, levels, n=20, tip=None, lean=0.0, wrinkle=0.0):
        """Coiffe : niveaux (z, rayon)."""
        rings = []
        for j, (z, r) in enumerate(levels):
            ring = []
            for i in range(n):
                a = i / n * math.tau
                rr = r * (1 + wrinkle * math.sin(a * 7 + j * 2.1))
                k = j / (len(levels) - 1)
                ring.append(V(math.sin(a) * rr + lean * k * k, 0.04 - math.cos(a) * rr * 1.04, z))
            rings.append(ring)
        self.p("Head").loft(key, rings, False, True)

    def cowl(self, key, hairline_rel, vol, bottom, face_open):
        """Capuche / guimpe : enveloppe fermée au sommet qui laisse le visage libre."""
        h = self.p("Head")
        nu, nv = 28, 7
        rings = []
        for j in range(nv + 1):
            v = j / nv
            ring = []
            for i in range(nu):
                t = -math.pi + i / nu * math.tau
                k = min(1.0, max(0.0, (abs(t) - face_open + 0.14) / 0.28))
                lo = hairline_rel + (bottom - hairline_rel) * k * k * (3 - 2 * k)
                rel = lo + (0.99 - lo) * v
                z = self.hz(rel)
                fold = 0.014 * math.sin(t * 9) * (1 - v) * k
                q = self.head.pt(t, self.hz(max(rel, 0.28)), vol + fold + 0.025 * (1 - v) ** 3 * k)
                q.z = z + (vol + 0.025) * v ** 3
                ring.append(q)
            rings.append(ring)
        self.rounded_top(rings, 0.065)
        h.loft(key, rings, False, True)
        # revers autour du visage et doublure sous le bord
        inner = [self.head.pt(-math.pi + i / nu * math.tau, rings[0][i].z + 0.015, -0.004) for i in range(nu)]
        for i in range(nu):
            inner[i].z = max(rings[0][i].z + 0.015, self.hz(0.28))
        h.loft(key, [inner, rings[0]], False, False)
        h.path("accent" if key == "steel" else key, rings[0] + [rings[0][0]], 0.022, 6)

    def build_hat(self, kind):
        h = self.p("Head")
        z = self.hz(0.80)
        if kind == "brim":
            self.brim("hat", z + 0.02, 0.34, 0.66, 0.06, 0.025)
            self.dome("hat", [(z - 0.01, .405), (z + .12, .39), (z + .27, .33), (z + .34, .22), (z + .35, .08)],
                      wrinkle=0.015)
            self.dome("leather", [(z + .03, .412), (z + .10, .40)])
        elif kind == "straw":
            self.brim("straw", z + 0.02, 0.34, 0.74, 0.05, 0.018, 0.03)
            self.dome("straw", [(z - 0.01, .40), (z + .15, .36), (z + .25, .28), (z + .30, .12)], wrinkle=0.025)
            self.dome("accent", [(z + .035, .412), (z + .095, .40)])
        elif kind == "cap":
            self.dome("hat", [(z - .035, .395), (z + .04, .445), (z + .13, .435), (z + .22, .32), (z + .26, .1)],
                      lean=0.11, wrinkle=0.035)
            self.dome("leather", [(z - .045, .405), (z + .015, .415)])
        elif kind == "toque":
            self.dome("linen", [(z - .02, .40), (z + .12, .395), (z + .15, .44), (z + .30, .47), (z + .42, .40),
                                (z + .47, .2)], lean=0.08, wrinkle=0.07)
            self.dome("linen", [(z - .03, .415), (z + .11, .41)])
        elif kind == "noble":
            self.brim("hat", z + 0.03, 0.34, 0.56, -0.07, 0.04)
            self.dome("hat", [(z - 0.01, .40), (z + .14, .42), (z + .24, .35), (z + .28, .16)], lean=-0.07)
            self.dome("gold", [(z + .03, .412), (z + .085, .415)])
            quill = [V(.34, -.10, z + .10), V(.47, .08, z + .34), V(.45, .34, z + .50), V(.36, .58, z + .46)]
            h.path("accent", quill, [.03, .095, .07, .006], 8, 0.25, (1, 0, 0))
            h.path("linen", quill, [.014, .012, .008, .003], 5)
        elif kind == "hood":
            self.cowl("cape", 0.90, 0.115, 0.02, 1.05)
            h.path("cape", [V(0, .40, self.hz(.75)), V(0, .55, self.hz(.55)), V(0, .50, self.hz(.2))],
                   [.12, .14, .02], 10, 0.8, (0, 1, 0))
        elif kind == "coif":
            self.cowl("linen", 0.85, 0.045, 0.22, 1.25)
        elif kind == "scarf":
            self.cowl("accent", 0.855, 0.075, 0.30, 1.35)
            knot = V(0.05, 0.43, self.hz(0.33))
            h.ball("accent", knot, (0.09, 0.07, 0.07), 2)
            for dx in (-1, 1):
                h.path("accent", [knot, knot + V(dx * .12, .04, -.17), knot + V(dx * .17, .03, -.34)],
                       [.05, .065, .008], 7, 0.35, (0, 1, 0))
        elif kind == "helmet":
            rim = self.hz(0.745)
            self.dome("steel", [(rim, .405), (rim + .10, .405), (rim + .22, .35), (rim + .32, .23), (rim + .37, .08)])
            self.dome("iron", [(rim - .025, .42), (rim + .04, .425)])
            h.path("iron", [V(0, -.43, rim), V(0, -.38, rim + .2), V(0, -.18, rim + .36), V(0, .05, rim + .40),
                            V(0, .30, rim + .33), V(0, .44, rim + .12)], 0.028, 6)
            h.path("steel", [self.on_face(0, .80, .075), self.on_face(0, .60, .085), self.on_face(0, .44, .105)],
                   [.035, .027, .020], 6, 0.5, (0, 1, 0))
            for i in range(8):
                a = i / 8 * math.tau + 0.39
                h.ball("brass", V(math.sin(a) * .428, .04 - math.cos(a) * .445, rim + .008), 0.022, 1)
            self.cowl("iron", 0.76, 0.04, 0.10, 1.3)
        elif kind == "circlet":
            pts = [self.head.pt(t, self.hz(0.80 + 0.03 * (1 - math.cos(t)) * 0.5), 0.085)
                   for t in (i / 28 * math.tau for i in range(29))]
            h.path("gold", pts, 0.018, 6)
            h.ball("red", pts[0] + V(0, -.015, .01), (0.03, 0.018, 0.038), 2)

    def build_glasses(self):
        h = self.p("Head")
        y = self.face_y(0.0, self.hz(0.5)) - 0.075
        z = self.hz(0.505)
        for side in (-1, 1):
            cx = side * 0.135
            pts = [V(cx + math.cos(a) * .083, y + abs(math.cos(a)) * .004, z + math.sin(a) * .063)
                   for a in (i / 16 * math.tau for i in range(17))]
            h.path("brass", pts, 0.009, 5)
            ex = self.head.dims(z)[0] + 0.035
            h.path("brass", [V(cx + side * .08, y, z + .01), V(side * ex, -.14, z + .03),
                             V(side * ex, .07, z + .06)], 0.008, 4)
        h.path("brass", [V(-.055, y, z + .02), V(0, y - .025, z + .035), V(.055, y, z + .02)], 0.008, 4)

    # ---------------- buste

    def folds(self, prof, z, t, amp, k, phase):
        q = prof.pt(t, z, amp * math.sin(t * k + phase + z * 4.0) * (0.55 + 0.45 * math.sin(z * 9 + t * 2)))
        return q

    def garment(self, part, key, prof, zs, amp, k, n=22, cap0=True, cap1=True, infl=0.0):
        phase = self.rng.uniform(0, 6)
        rings = []
        for z in zs:
            ring = []
            for i in range(n):
                t = i / n * math.tau
                q = self.folds(prof, z, t, amp, k, phase)
                if infl:
                    q += (prof.pt(t, z, infl) - prof.pt(t, z, 0))
                ring.append(q)
            rings.append(ring)
        self.p(part).loft(key, rings, cap0, cap1)

    def seam(self, part, prof, t, z0, z1, infl=0.012, steps=6, key="stitch", radius=0.009):
        pts = [prof.pt(t, z0 + (z1 - z0) * i / steps, infl) for i in range(steps + 1)]
        self.p(part).path(key, pts, radius, 4)

    def stitches(self, part, prof, z, infl, t0, t1, count, key="stitch"):
        p = self.p(part)
        for i in range(count):
            a = t0 + (t1 - t0) * i / count
            b = a + (t1 - t0) / count * 0.55
            p.path(key, [prof.pt(a, z, infl), prof.pt(b, z, infl)], 0.008, 3, cap=False)

    def buckle(self, part, center, w, h, key="brass"):
        p, c = self.p(part), Vector(center)
        for dx, dz, sx, sz in ((0, h / 2, w, .03), (0, -h / 2, w, .03), (-w / 2, 0, .03, h), (w / 2, 0, .03, h)):
            p.box(key, c + V(dx, 0, dz), (sx, 0.045, sz))
        p.box(key, c + V(w * 0.12, -0.02, 0), (w * 0.75, 0.022, 0.022))

    def build_torso(self):
        s = self.s
        top = s["top"]
        base = {"robe": "cloth", "dress": "cloth", "tunic": "cloth", "doublet": "cloth", "vest": "cloth2",
                "armor": "cloth_dark"}[top]
        t = self.torso
        zs = [2.97, 3.1, 3.24, 3.42, 3.6, 3.74, 3.86, 3.98, 4.1, 4.2, 4.30, 4.39]
        self.garment("UpperTorso", base, t, zs, 0.011 if top != "armor" else 0.004, 9)
        u = self.p("UpperTorso")
        neck_t = [(i / 20) * math.tau for i in range(21)]

        def collar(key, z, rad, w, thick):
            u.path(key, [V(math.sin(a) * w, 0.025 - math.cos(a) * w * 0.9, z - 0.05 * max(0, math.cos(a)))
                         for a in neck_t], thick, 7)

        if top == "tunic":
            collar("cloth_dark", 4.39, 0, 0.185, 0.037)
            # encolure lacée
            for x in (-0.07, 0.07):
                u.path("cloth_dark", [t.front(x, 4.30, 0.018), t.front(x * 0.35, 3.86, 0.018)], 0.016, 5)
            for i in range(4):
                z = 4.24 - i * 0.1
                w = 0.058 - i * 0.01
                u.path("leather", [t.front(-w, z, .03), t.front(w, z - .07, .03)], 0.008, 4)
                u.path("leather", [t.front(w, z, .03), t.front(-w, z - .07, .03)], 0.008, 4)
        elif top == "doublet":
            collar("accent", 4.40, 0, 0.19, 0.045)
            self.seam("UpperTorso", t, 0.0, 3.02, 4.25, 0.016, 10, "accent", 0.022)
            for side in (-1, 1):
                self.seam("UpperTorso", t, side * 0.42, 3.02, 4.2, 0.014, 10, "accent", 0.012)
            for i in range(6):
                z = 3.18 + i * 0.19
                for side in (-1, 1):
                    u.ball("gold", t.front(side * 0.075, z, 0.025), 0.028, 1)
        elif top == "robe":
            for side in (-1, 1):
                pts = [V(side * .17, -.10, 4.40), t.front(side * .14, 4.18, .03), t.front(side * .05, 3.80, .03),
                       t.front(0, 3.50, .03), t.front(0, 3.0, .025)]
                u.path("accent", pts, [.035, .05, .048, .045, .045], 7, 0.45, (0, 1, 0))
        elif top == "dress":
            collar("cloth2", 4.34, 0, 0.215, 0.032)
            # corselet lacé
            self.garment("UpperTorso", "cloth_dark", t, [3.0, 3.15, 3.3, 3.45, 3.58], 0.004, 9, infl=0.022,
                         cap0=False, cap1=False)
            u.band("accent", t, 3.58, 0.035, 0.032)
            for i in range(5):
                z = 3.53 - i * 0.105
                u.path("linen", [t.front(-.07, z, .036), t.front(.07, z - .08, .036)], 0.009, 4)
                u.path("linen", [t.front(.07, z, .036), t.front(-.07, z - .08, .036)], 0.009, 4)
        elif top == "vest":
            collar("cloth2", 4.39, 0, 0.18, 0.038)
            phase = self.rng.uniform(0, 6)
            for side in (-1, 1):
                def fn(a, v, side=side):
                    z = 3.0 + 1.28 * v
                    inner = 0.20 + (0.38 * max(0, v - 0.45))
                    ang = inner + (math.pi - inner) * a
                    return self.folds(t, z, side * ang, 0.006, 9, phase) + (t.pt(side * ang, z, 0.035) - t.pt(side * ang, z))

                u.sheet("cloth", fn, 14, 9, 0.014 * side)
                pts = [t.pt(side * (0.20 + 0.38 * max(0, v - 0.45)), 3.0 + 1.28 * v, 0.05)
                       for v in (i / 8 for i in range(9))]
                u.path("cloth_dark", pts, 0.019, 5)
            for i in range(4):
                u.ball("brass", t.front(0.0, 3.12 + i * 0.22, 0.022), 0.025, 1)
        elif top == "armor":
            self.garment("UpperTorso", "steel", t, [3.28, 3.42, 3.6, 3.78, 3.95, 4.08, 4.17], 0.0, 1, infl=0.05)
            u.band("brass", t, 4.17, 0.05, 0.07)
            u.band("iron", t, 3.28, 0.07, 0.068)
            self.seam("UpperTorso", t, 0.0, 3.3, 4.15, 0.058, 8, "iron", 0.014)
            for i in range(3):
                u.band("cloth", t, 3.22 - i * 0.085, 0.085, 0.045 + i * 0.008)
            # blason
            c = t.front(0, 3.80, 0.075)
            u.path("accent", [c, c + V(0, -.02, 0)], 0.115, 6)
            u.path("gold", [c + V(0, -.02, 0), c + V(0, -.035, 0)], 0.05, 4)
            for a in range(-2, 3):
                u.ball("brass", t.front(a * .19, 4.08, .062), 0.022, 1)
            collar("iron", 4.38, 0, 0.21, 0.05)
        if top in ("tunic", "doublet", "vest", "dress"):
            for side in (-1, 1):
                self.seam("UpperTorso", t, side * 1.35, 3.0, 3.95, 0.014)

        self.build_hips(base if top != "vest" else "cloth")
        if s.get("apron_on"):
            self.build_apron(s["apron_on"])
        if s.get("cape_on"):
            self.build_cape(s["cape_on"])
        if s.get("mantle"):
            self.build_mantle()
        if s.get("scarf"):
            for k, z in enumerate((4.40, 4.34)):
                u.path("accent", [V(math.sin(a) * (.22 + k * .05), .02 - math.cos(a) * (.20 + k * .05),
                                    z - .04 * math.cos(a) + .015 * math.sin(a * 5)) for a in neck_t], 0.052, 8)
            u.path("accent", [t.front(-.12, 4.28, .09), t.front(-.17, 3.98, .07), t.front(-.16, 3.66, .06)],
                   [.07, .085, .05], 8, 0.35, (0, 1, 0))

    def skirt_profile(self):
        s = self.s
        hem = s.get("hem")
        if hem is None:
            hem = {"robe": 0.36, "dress": 0.40, "tunic": 1.95, "doublet": 2.12, "armor": 1.90, "vest": None}[s["top"]]
        if hem is None:
            return None, None
        h = self.hips
        w, f, b = h.dims(2.65)
        long = hem < 1.0
        table = [(hem, w + (.30 if long else .07), f + (.28 if long else .08), b + (.28 if long else .07)),
                 ((hem + 2.65) / 2, w + (.16 if long else .05), f + (.13 if long else .05), b + (.15 if long else .05)),
                 (2.65, w + .035, f + .035, b + .035)]
        for z in (2.85, 3.03):
            ww, ff, bb = h.dims(z)
            table.append((z, ww + .028, ff + .028, bb + .028))
        return Profile(table, 2.2), hem

    def build_hips(self, key):
        lt = self.p("LowerTorso")
        h = self.hips
        self.garment("LowerTorso", "legs", h, [2.38, 2.50, 2.68, 2.86, 3.03], 0.004, 7, n=16)
        skirt, hem = self.skirt_profile()
        self.skirt = skirt
        top = self.s["top"]
        if skirt:
            long = hem < 1.0
            zs = [hem + (3.03 - hem) * k for k in
                  ((0, .12, .27, .45, .62, .76, .87, 1) if long else (0, .22, .45, .68, .85, 1))]
            n = 27
            phase = self.rng.uniform(0, 6)
            rings = []
            for z in zs:
                depth = max(0.0, min(1.0, (2.80 - z) / (2.80 - hem)))
                ring = []
                for i in range(n):
                    t = i / n * math.tau
                    wave = math.sin(t * 9 + phase + 0.8 * math.sin(t * 3))
                    amp = (0.055 if long else 0.028) * depth ** 0.7
                    q = skirt.pt(t, z, amp * wave)
                    if not long and abs(math.sin(t)) > 0.97 and z < 2.3:
                        q.z += 0.12  # fente latérale
                    ring.append(q)
                rings.append(ring)
            skirt_key = "cloth" if top != "armor" else "cloth"
            lt.loft(skirt_key, rings, False, False)
            lt.loft("cloth_dark", [[v * 1 + V(0, 0, 0.0) for v in rings[0]],
                                   [V(v.x * 0.86, v.y * 0.86, v.z + 0.05) for v in rings[0]]], False, False)
            # ourlet
            trim = "accent" if top in ("robe", "doublet", "dress", "armor") else "cloth_dark"
            lt.path(trim, rings[0] + [rings[0][0]], 0.024, 5)
            if top == "robe":
                self.seam("LowerTorso", skirt, 0.0, hem + 0.02, 3.0, 0.045, 10, "accent", 0.03)
        belt = skirt or h
        if self.s.get("sash"):
            lt.band("accent", belt, 2.96, 0.19, 0.045)
            lt.ball("accent", belt.pt(0.55, 2.94, 0.075), (0.07, 0.05, 0.075), 2)
            for dx in (0.0, 0.14):
                lt.path("accent", [belt.pt(0.55, 2.90, .07), belt.pt(0.58 + dx, 2.62, .09),
                                   belt.pt(0.55 + dx * 1.6, 2.30, .10)], [.04, .06, .035], 7, 0.3, (0, 1, 0))
        else:
            lt.band("leather", belt, 2.97, 0.15, 0.042, 20)
            self.stitches("LowerTorso", belt, 3.015, 0.052, 0.35, math.tau - 0.35, 14)
            self.buckle("LowerTorso", belt.front(0, 2.97, 0.068), 0.17, 0.17)
            lt.path("leather", [belt.pt(-0.28, 2.96, .06), belt.pt(-0.33, 2.76, .065), belt.pt(-0.34, 2.58, .07)],
                    [.05, .05, .035], 6, 0.3, (0, 1, 0))
            for a in (-1.1, 1.1, 2.6, -2.6):
                lt.box("dleather", belt.pt(a, 2.97, 0.055), (0.08, 0.08, 0.19), Matrix.Rotation(a, 4, "Z"))

    def build_apron(self, kind):
        lt, u = self.p("LowerTorso"), self.p("UpperTorso")
        key = "leather" if kind == "leather" else "apron"
        skirt = self.skirt
        base = skirt or self.hips
        low = 1.25 if kind != "short" else 1.9
        if skirt:
            low = max(low, skirt.zs[0] + 0.12)

        def fn(a, v):
            z = low + (3.0 - low) * v
            t = (a - 0.5) * 2 * (0.82 - 0.14 * v)
            zz = max(z, base.zs[0])
            fold = 0.018 * math.sin(a * 21) * (1 - v)
            q = base.pt(t, zz, 0.085 + fold)
            if z < base.zs[0]:
                q.y -= (base.zs[0] - z) * 0.03
                q.z = z
            if not skirt:
                q.y = min(q.y, -0.34 - 0.02 * (1 - v))
            return q

        lt.sheet(key, fn, 14, 9, 0.022)
        lt.band(key, base, 3.0, 0.08, 0.095)
        for side in (-1, 1):
            c = fn(0.5 + side * 0.22, 0.60) + V(0, -0.035, 0)
            lt.box("dleather" if kind == "leather" else "linen", c, (0.20, 0.025, 0.21))
            lt.path("stitch", [c + V(-.1, -.018, .09), c + V(.1, -.018, .09)], 0.009, 4)
        if kind == "short":
            return
        t = self.torso

        def bib(a, v):
            z = 3.0 + 0.82 * v
            half = 0.30 - 0.09 * v
            return t.front((a - 0.5) * 2 * half, z, 0.07)

        u.sheet(key, bib, 8, 7, 0.022)
        for side in (-1, 1):
            u.path("dleather", [t.front(side * .20, 3.78, .085), t.front(side * .24, 4.10, .06),
                                V(side * .22, -.10, 4.36), V(side * .17, .12, 4.40)],
                   0.032, 6, 0.4, (0, 1, 0))
            u.ball("brass", t.front(side * .19, 3.76, .10), 0.033, 1)

    def build_cape(self, length):
        u = self.p("UpperTorso")
        t = self.torso
        bottom = {"long": 1.0, "mid": 2.0}[length]
        phase = self.rng.uniform(0, 6)

        def fn(a, v):
            z = 4.27 + (bottom - 4.27) * v
            x = (a - 0.5) * 2 * (self.shoulder * 0.86 + 0.28 * v)
            y = t.dims(max(z, 3.6))[2] + 0.075 + 0.30 * v ** 1.3 + 0.06 * math.sin(a * 17 + phase) * (0.25 + v)
            y -= 0.20 * (abs(a - 0.5) * 2) ** 3 * (1 - v * 0.6)
            return V(x, y, z + 0.03 * math.sin(a * 11) * v ** 3)

        u.sheet("cape", fn, 16, 11, 0.025)
        u.path("accent", [fn(i / 16, 1.0) + V(0, .012, 0) for i in range(17)], 0.020, 5)
        for side in (-1, 1):
            top = fn(0.5 + side * 0.48, 0.0)
            u.path("cape", [top, V(side * self.shoulder * .66, -.08, 4.32), t.front(side * .27, 4.14, .07)],
                   0.052, 7, 0.45, (0, 0, 1))
            u.ball("gold", t.front(side * .27, 4.12, .12), (0.065, 0.04, 0.065), 2)
        u.path("gold", [t.front(-.27, 4.11, .12), t.front(0, 4.01, .13), t.front(.27, 4.11, .12)], 0.014, 5)

    def build_mantle(self):
        """Pèlerine courte posée sur les épaules."""
        sw = self.shoulder
        prof = Profile([(3.80, sw + .23, .44, .45), (4.05, sw + .16, .40, .41), (4.24, sw * .80, .32, .34),
                        (4.37, .30, .24, .27), (4.45, .20, .20, .21)], 2.1)
        n = 24
        rings = []
        for z in (3.80, 3.93, 4.08, 4.22, 4.33, 4.45):
            ring = []
            for i in range(n):
                t = i / n * math.tau
                k = max(0.0, (4.3 - z) / 0.5)
                q = prof.pt(t, z, 0.025 * math.sin(t * 8) * k)
                q.z -= 0.14 * k * max(0.0, math.cos(t)) ** 8 - 0.06 * k * abs(math.sin(t))
                ring.append(q)
            rings.append(ring)
        u = self.p("UpperTorso")
        u.loft("cape", rings, False, False)
        u.path("accent", rings[0] + [rings[0][0]], 0.022, 5)
        u.ball("gold", rings[2][0] + V(0, -.03, .0), (0.06, 0.04, 0.06), 2)

    # ---------------- membres

    def limb(self, part, key, a, b, radii, folds=0.0, n=10, rings=9, bias=0.0):
        """Membre : radii = [(k, r)] le long de a -> b ; folds plisse près de bias."""
        a, b = Vector(a), Vector(b)
        d = (b - a).normalized()
        side = d.orthogonal().normalized()
        other = d.cross(side)
        out = []
        phase = self.rng.uniform(0, 6)
        rings = max(4, round(rings * 0.7))
        for j in range(rings):
            k = j / (rings - 1)
            r = interp(radii, k)[0]
            c = a.lerp(b, k)
            ring = []
            for i in range(n):
                t = i / n * math.tau
                w = math.exp(-((k - bias) / 0.22) ** 2)
                rr = r + folds * w * math.sin(k * 38 + 1.6 * math.sin(t * 2 + phase)) \
                    + folds * 0.35 * math.sin(t * 5 + k * 6 + phase)
                ring.append(c + (side * math.cos(t) + other * math.sin(t)) * rr)
            out.append(ring)
        self.p(part).loft(key, out, True, True)

    def cuff(self, part, key, a, b, at, radius, width=0.07):
        a, b = Vector(a), Vector(b)
        d = (b - a).normalized()
        c = a.lerp(b, at)
        self.p(part).path(key, [c - d * width / 2, c - d * width * 0.25, c + d * width * 0.25, c + d * width / 2],
                          [radius * 0.9, radius, radius, radius * 0.9], 14)

    def build_arms(self):
        s = self.s
        sleeves = s.get("sleeves", "long")
        armor = s["top"] == "armor"
        sleeve = "cloth2" if s["top"] == "vest" or s.get("white_sleeves") else "cloth"
        k = self.g * (0.84 if self.female else 1.0) * s.get("arms", 1.0)
        for prefix in ("Right", "Left"):
            sh, el, wr, _ = self.arm[prefix]
            side = -1 if prefix == "Right" else 1
            ua, la = prefix + "UpperArm", prefix + "LowerArm"
            start = sh + V(-side * 0.06, 0, -0.005)
            puff = 0.045 if sleeves == "puff" else 0.0
            self.p(ua).ball(sleeve, sh + V(-side * .035, 0, -.045), (0.145 * k, 0.15 * k, 0.15 * k), 2)
            if sleeves == "short":
                self.limb(ua, "skin", sh, el, [(0, .09 * k), (0.5, .135 * k), (1, .115 * k)])
                self.limb(ua, sleeve, start, sh.lerp(el, .55), [(0, .13 * k), (0.4, .17 * k), (1, .165 * k)], 0.006, rings=6, bias=.8)
                self.cuff(ua, "cloth_dark", sh, el, 0.55, 0.178 * k, 0.06)
            else:
                self.limb(ua, sleeve, start, el,
                          [(0, .125 * k + puff * .4), (0.3, .162 * k + puff), (0.65, .14 * k + puff * .4),
                           (1, .13 * k)], 0.011, rings=11, bias=0.9)
            if sleeves in ("rolled", "short"):
                self.limb(la, "skin", el, wr, [(0, .118 * k), (0.28, .128 * k), (0.7, .095 * k), (1, .072 * k)])
                if sleeves == "rolled":
                    for j, at in enumerate((0.06, 0.16)):
                        self.cuff(la, sleeve, el, wr, at, (0.155 - j * 0.008) * k, 0.095)
                    self.p(la).ball(sleeve, el, 0.13 * k, 2)
                else:
                    self.p(la).ball("skin", el, 0.115 * k, 2)
            else:
                wide = 0.085 if s["top"] == "robe" else puff * 0.6
                self.p(la).ball(sleeve, el, 0.13 * k, 2)
                self.limb(la, sleeve, el, wr.lerp(el, 0.04),
                          [(0, .135 * k), (0.4, .125 * k + wide * .35), (0.85, .10 * k + wide), (1, .095 * k + wide)],
                          0.010, rings=10, bias=0.12)
                self.p(la).ball("skin", wr, 0.066 * k, 1)
                cuff_key = "accent" if s["top"] in ("robe", "doublet") else "cloth_dark"
                self.cuff(la, cuff_key, el, wr, 0.93, (0.112 + wide) * k, 0.085)
            if armor:
                for j in range(3):
                    c = sh + V(side * (0.015 + j * 0.03), 0, 0.07 - j * 0.11)
                    self.p(ua).ball("steel", c, (0.235 - j * .018, 0.245 - j * .018, 0.12), 2,
                                    Matrix.Rotation(side * (0.35 + j * 0.18), 4, "Y"))
                self.p(ua).ball("brass", sh + V(side * .06, -.20, .09), 0.03, 1)
                self.limb(la, "steel", el.lerp(wr, .30), el.lerp(wr, .92),
                          [(0, .15 * k), (0.2, .145 * k), (1, .108 * k)], rings=5)
                for at in (0.36, 0.88):
                    self.cuff(la, "iron", el, wr, at, (0.162 - at * 0.045) * k, 0.05)
            elif s.get("bracers"):
                self.limb(la, "leather", el.lerp(wr, .42), el.lerp(wr, .95),
                          [(0, .138 * k), (1, .105 * k)], rings=5)
                for at in (0.52, 0.72, 0.9):
                    self.cuff(la, "dleather", el, wr, at, (0.158 - at * 0.052) * k, 0.032)
            self.build_hand(prefix)

    def build_hand(self, prefix):
        part = prefix + "Hand"
        h = self.p(part)
        _, _, wr, (down, width, palm) = self.arm[prefix]
        k = (0.9 if self.female else 1.08) * min(1.12, self.g)
        key = self.s.get("gloves") or "skin"
        grip = prefix[0] in self.s.get("bent", "") or prefix[0] in self.s.get("holds", "")

        def at(d, w, p):
            return wr + (down * d + width * w + palm * p) * k

        rings = []
        for d, hw, ht in ((-0.03, .062, .050), (0.04, .088, .053), (0.11, .108, .048), (0.175, .108, .038),
                          (0.195, .095, .022)):
            rings.append([at(d, math.cos(a) * hw, math.sin(a) * ht)
                          for a in (i / 8 * math.tau for i in range(8))])
        h.loft(key, rings)
        for i, (w, length) in enumerate(((0.074, .17), (0.025, .192), (-0.025, .183), (-0.073, .145))):
            if grip:
                pts = [at(.165, w, .005), at(.262, w, .028), at(.268, w, .118), at(.185, w, .150), at(.13, w, .125)]
            else:
                bend = 0.012 + i * 0.012
                pts = [at(.165, w, .0), at(.165 + length * .45, w * 1.05, bend * .4),
                       at(.165 + length * .78, w * 1.08, bend), at(.165 + length, w * 1.08, bend * 2.2)]
            rad = [.027 * k, .0255 * k, .023 * k, .019 * k, .017 * k][:len(pts)]
            h.path(key, pts, rad, 7)
            h.ball(key, pts[-1], rad[-1] * 1.02, 1)
        thumb = ([at(.035, .07, .02), at(.095, .135, .055), at(.15, .13, .115), at(.185, .095, .145)] if grip
                 else [at(.035, .07, .015), at(.105, .135, .035), at(.175, .155, .05), at(.23, .155, .06)])
        h.path(key, thumb, [.042 * k, .032 * k, .026 * k, .019 * k], 7)
        h.ball(key, thumb[-1], .0195 * k, 1)

    def build_legs(self):
        s = self.s
        k = self.g * (0.9 if self.female else 1.0)
        boot = s.get("boot", "high")
        skirt_long = self.skirt is not None and self.skirt.zs[0] < 1.0
        for side, prefix in ((-1, "Right"), (1, "Left")):
            ul, ll, foot = prefix + "UpperLeg", prefix + "LowerLeg", prefix + "Foot"
            x = side * self.hip_x * self.g
            hip = V(x, 0.01, 2.62)
            knee = V(x + side * 0.035, -0.01, 1.47)
            ankle = V(x + side * 0.06, 0.04, 0.30)
            self.limb(ul, "legs", hip, knee, [(0, .235 * k), (0.25, .235 * k), (0.75, .18 * k), (1, .16 * k)],
                      0.009, rings=8 if skirt_long else 11, bias=0.92)
            self.p(ul).ball("legs", knee, 0.158 * k, 2)
            self.limb(ll, "legs", knee, ankle, [(0, .165 * k), (0.28, .17 * k), (0.75, .115 * k), (1, .10 * k)],
                      0.008, rings=8, bias=0.15)
            if boot in ("high", "mid"):
                top = {"high": 0.20, "mid": 0.55}[boot]
                self.limb(ll, "boots", knee.lerp(ankle, top), ankle,
                          [(0, .20 * k), (0.3, .19 * k), (0.8, .135 * k), (1, .14 * k)],
                          0.007, rings=8, bias=0.85)
                self.cuff(ll, "leather", knee, ankle, top + 0.025, 0.225 * k, 0.11)
                for at in ((0.66,) if boot == "high" else (0.78,)):
                    c = knee.lerp(ankle, at)
                    self.cuff(ll, "dleather", knee, ankle, at, interp([(0, .20), (1, .138)], at)[0] * k + .02, 0.05)
                    self.buckle(ll, c + V(0, -(0.19 * k + .015), 0), 0.09, 0.085)
            else:
                self.cuff(ll, "boots", knee, ankle, 0.96, 0.145 * k, 0.14)
            # soulier : sections le long de -Y
            fx = ankle.x
            rings, soles = [], []
            for y, hw, top_z in ((0.23, .09, .26), (0.19, .15, .35), (0.04, .17, .41), (-0.10, .162, .34),
                                 (-0.25, .172, .25), (-0.38, .155, .21), (-0.45, .09, .165)):
                hw *= k
                ring = []
                for i in range(10):
                    a = i / 10 * math.tau
                    cz = max(0.0, math.sin(a))
                    xx = math.copysign(abs(math.cos(a)) ** 0.75, math.cos(a)) * hw
                    zz = 0.085 + (top_z - 0.085) * cz ** 0.8 if math.sin(a) > 0 else 0.085 + math.sin(a) * 0.03
                    ring.append(V(fx + xx + side * max(0, -y) * 0.08, y, zz))
                rings.append(ring)
                cx = fx + side * max(0, -y) * 0.08
                yy = y * 1.03
                soles.append([V(cx - hw * 1.08, yy, 0.0), V(cx + hw * 1.08, yy, 0.0),
                              V(cx + hw * 1.1, yy, 0.07), V(cx - hw * 1.1, yy, 0.07)])
            self.p(foot).loft("boots", rings)
            self.p(foot).loft("sole", soles)
            self.p(foot).path("dleather", [rings[3][i] + V(0, 0, 0.006) for i in range(6)], 0.013, 4)

    # ---------------- assemblage

    def build(self):
        self.build_head()
        # proportions stylisées : tête un peu plus grande, cou raccourci
        neck = V(0, 0.02, 4.50)
        bmesh.ops.transform(self.p("Head").bm, verts=self.p("Head").bm.verts,
                            matrix=Matrix.Translation(neck + V(0, 0, -0.075)) @ Matrix.Scale(1.07, 4)
                            @ Matrix.Translation(-neck))
        self.build_torso()
        self.build_arms()
        self.build_legs()
        for item in self.s.get("items", []):
            ITEMS[item](self)

    def pivots(self):
        out = {
            "Head": V(0, 0.02, 4.45), "UpperTorso": V(0, 0, 3.0), "LowerTorso": V(0, 0, 2.7),
        }
        for side, prefix in ((-1, "Right"), (1, "Left")):
            sh, el, wr, _ = self.arm[prefix]
            x = side * self.hip_x * self.g
            out[prefix + "UpperArm"] = sh
            out[prefix + "LowerArm"] = el
            out[prefix + "Hand"] = wr
            out[prefix + "UpperLeg"] = V(x, 0.01, 2.62)
            out[prefix + "LowerLeg"] = V(x + side * 0.035, -0.01, 1.47)
            out[prefix + "Foot"] = V(x + side * 0.06, 0.04, 0.30)
        return out


# ---------------------------------------------------------------- accessoires de métier

def ring_pts(c, rx, ry, n=16):
    c = Vector(c)
    return [c + V(math.cos(a) * rx, math.sin(a) * ry, 0) for a in (i / n * math.tau for i in range(n + 1))]


def pouch(n, t=-1.25, key="leather", size=1.0):
    lt = n.p("LowerTorso")
    base = n.skirt or n.hips
    c = base.pt(t, 2.72, 0.15)
    lt.ball(key, c, (0.15 * size, 0.13 * size, 0.17 * size), 2)
    lt.ball("dleather", c + V(0, 0, .09 * size), (0.155 * size, 0.135 * size, 0.07 * size), 2)
    lt.ball("brass", c + V(math.sin(t) * .13, -math.cos(t) * .13, .05) * 1, 0.028, 1) if False else None
    lt.ball("brass", c + V(math.sin(t), -math.cos(t), 0) * 0.15 * size + V(0, 0, .04), 0.028, 1)
    lt.path("dleather", [base.pt(t, 2.97, .05), c + V(0, 0, .14)], 0.025, 5)


def satchel(n):
    u, lt = n.p("UpperTorso"), n.p("LowerTorso")
    t = n.torso
    u.path("leather", [V(.38, -.06, 4.30), t.front(.27, 4.05, .085), t.front(.03, 3.62, .09),
                       t.front(-.27, 3.18, .09), t.pt(-1.2, 3.0, .12)], 0.045, 6, 0.35, (0, 1, 0))
    u.path("leather", [V(.38, -.06, 4.30), V(.30, .22, 4.30), t.pt(2.7, 3.8, .09), t.pt(-2.5, 3.2, .1),
                       t.pt(-1.5, 3.0, .12)], 0.045, 6, 0.35, (0, 1, 0))
    base = n.skirt or n.hips
    c = base.pt(-1.45, 2.55, 0.22)
    rot = Matrix.Rotation(-0.25, 4, "Z")
    lt.ball("leather", c, (0.16, 0.30, 0.27), 2, rot)
    lt.ball("dleather", c + V(-.05, -.01, .10), (0.15, 0.31, 0.15), 2, rot)
    lt.ball("brass", c + V(-.21, -.03, .02), 0.035, 1)


def hand_tool(n, prefix, length=0.8):
    """Manche horizontal tenu dans une main pendante ; renvoie (part, point, direction avant)."""
    g = n.grip(prefix)
    p = n.p(prefix + "Hand")
    p.path("wood", [g + V(0, 0.22, 0), g + V(0, -length, 0)], 0.045, 8)
    return p, g


def hammer(n):
    p, g = hand_tool(n, "Right", 0.62)
    c = g + V(0, -0.64, 0)
    p.box("iron", c, (0.22, 0.20, 0.34))
    p.box("steel", c + V(0, 0, .21), (0.25, 0.23, 0.09))
    p.box("steel", c + V(0, 0, -.21), (0.25, 0.23, 0.09))
    p.path("leather", [g + V(0, .18, 0), g + V(0, -.16, 0)], 0.054, 8)


def tongs(n):
    lt = n.p("LowerTorso")
    base = n.skirt or n.hips
    for dx in (-0.05, 0.05):
        top = base.pt(1.15, 3.05, 0.10) + V(dx, -.02, .1)
        low = base.pt(1.15, 2.45, 0.16) + V(-dx * 1.4, -.03, 0)
        lt.path("iron", [top, top.lerp(low, .5) + V(0, -.02, 0), low, low + V(dx, 0, -.18)],
                [.022, .028, .022, .018], 5)
    lt.ball("steel", base.pt(1.15, 2.74, 0.15), 0.04, 1)


def basket(n, filled="bread"):
    p = n.p("LeftHand")
    g = n.grip("Left")
    c = g + V(0.06, -0.02, -0.55)
    levels = [(-0.20, .17), (-0.17, .23), (-0.08, .265), (0.03, .29), (0.10, .31)]
    for key, scale in (("straw", 1.0),):
        p.loft(key, [[c + V(math.cos(a) * r * (1 + 0.05 * math.sin(a * 10 + j * math.pi)),
                            math.sin(a) * r * 1.2 * (1 + 0.05 * math.sin(a * 10 + j * math.pi)), z)
                      for a in (i / 20 * math.tau for i in range(20))] for j, (z, r) in enumerate(levels)],
               True, True)
    p.path("wood", ring_pts(c + V(0, 0, .11), .315, .378, 20), 0.032, 6)
    p.path("wood", [c + V(0, -.35, .10), g + V(0.02, -.2, -.06), g, g + V(0.02, .2, -.06), c + V(0, .35, .10)],
           0.030, 6)
    for i, (dx, dy) in enumerate(((-.1, -.16), (.1, -.02), (-.07, .17), (.12, .2), (.08, -.22))):
        q = c + V(dx, dy, 0.13)
        if filled == "bread":
            p.ball("bread", q, (0.11, 0.15, 0.085), 2, Matrix.Rotation(i * 1.1, 4, "Z"))
        elif filled == "fruit":
            p.ball("red" if i % 2 else "green", q, 0.105, 2)
        else:
            p.ball("green", q, (0.12, 0.12, 0.08), 1)
            p.ball("linen" if i % 2 else "red", q + V(.03, -.04, .09), 0.04, 1)


def peel(n):
    """Pelle à pain tenue debout."""
    p = n.p("RightHand")
    g = n.grip("Right")
    p.path("wood", [V(g.x, g.y, 0.9), V(g.x, g.y, 4.7)], 0.043, 8)
    p.ball("wood", V(g.x, g.y, 5.05), (0.27, 0.045, 0.40), 2)
    p.ball("bread", V(g.x, g.y - .12, 5.05), (0.19, 0.11, 0.24), 2)


def spear(n):
    p = n.p("RightHand")
    g = n.grip("Right")
    p.path("wood", [V(g.x, g.y, 0.05), V(g.x, g.y, 6.0)], 0.048, 8)
    p.path("brass", [V(g.x, g.y, 5.88), V(g.x, g.y, 6.08)], 0.07, 8)
    p.path("steel", [V(g.x, g.y, 6.05), V(g.x, g.y, 6.28), V(g.x, g.y, 6.65)], [.05, .15, .004], 4, 0.3, (0, 1, 0))
    p.path("accent", [V(g.x - .06, g.y, 5.86), V(g.x - .17, g.y, 5.6), V(g.x - .2, g.y, 5.34)],
           [.05, .08, .01], 6, 0.3, (0, 1, 0))
    p.path("iron", [V(g.x, g.y, 0.0), V(g.x, g.y, 0.16)], 0.062, 8)


def shield(n):
    p = n.p("LeftLowerArm")
    _, el, wr, _ = n.arm["Left"]
    c = el.lerp(wr, 0.6) + V(0.24, -0.04, 0)
    rot = Matrix.Rotation(0.5, 3, "Z")

    def at(x, y, z):
        return c + rot @ V(x, y, z)

    def outline(k, d):
        pts = [(-.40, .45), (0, .50), (.40, .45), (.40, .08), (.29, -.30), (0, -.60), (-.29, -.30), (-.40, .08)]
        return [at(d, y * k, z * k) for y, z in pts]

    p.loft("iron", [outline(1.08, -0.02), outline(1.08, 0.05)])
    p.loft("accent", [outline(1.0, 0.05), outline(0.93, 0.095), outline(0.5, 0.125)], False, True)
    p.ball("gold", at(.14, 0, 0), (0.07, 0.12, 0.12), 2)
    for y, z in ((-.33, .36), (.33, .36), (0, -.46), (-.30, -.05), (.30, -.05)):
        p.ball("brass", at(.10, y, z), 0.032, 1)


def sword(n):
    lt = n.p("LowerTorso")
    base = n.skirt or n.hips
    top = base.pt(1.55, 2.88, 0.14)
    d = V(0.10, 0.42, -1.0).normalized()
    lt.path("dleather", [top, top + d * 0.7, top + d * 1.35], [.085, .072, .05], 8, 0.45, (1, 0, 0))
    lt.path("brass", [top + d * 1.30, top + d * 1.46], [.058, .02], 8, 0.5, (1, 0, 0))
    lt.path("brass", [top - d * .02, top + d * .08], 0.095, 8, 0.5, (1, 0, 0))
    guard = top - d * 0.06
    lt.path("brass", [guard + V(0, -.17, -.07), guard, guard + V(0, .17, .07)], [.025, .045, .025], 6)
    lt.path("leather", [guard, guard - d * 0.28], 0.038, 8)
    lt.ball("brass", guard - d * 0.33, 0.062, 1)


def staff(n, head="crystal"):
    p = n.p("RightHand")
    g = n.grip("Right")
    pts = [V(g.x + .02, g.y, 0.03), V(g.x - .02, g.y, 1.6), V(g.x, g.y, g.z), V(g.x + .03, g.y, 4.4),
           V(g.x - .02, g.y, 5.25)]
    p.path("wood", pts, [.038, .048, .05, .058, .05], 8)
    top = pts[-1]
    if head == "crystal":
        p.path("brass", ring_pts(top + V(0, 0, .02), .09, .09, 12), 0.028, 5)
        p.path("blue", [top, top + V(0, 0, .22), top + V(0, 0, .52)], [.03, .15, .004], 6)
        for a in (0.4, 2.5, 4.6):
            d = V(math.cos(a), math.sin(a), 0)
            p.path("wood", [top, top + d * .16 + V(0, 0, .14), top + d * .10 + V(0, 0, .32)], [.035, .028, .008], 6)
    elif head == "crook":
        p.path("wood", [top, top + V(0, 0, .30), top + V(-.18, 0, .46), top + V(-.36, 0, .32),
                        top + V(-.33, 0, .12)], [.05, .05, .048, .042, .035], 8)
    elif head == "lantern":
        p.path("iron", [top, top + V(0, -.12, .20), top + V(0, -.34, .18), top + V(0, -.36, .02)], 0.03, 6)
        lamp(n, p, top + V(0, -.36, -.22))
    elif head == "pole":
        p.path("iron", [top, top + V(0, 0, .4)], [.065, .04], 8)
        p.path("iron", [top + V(0, 0, .2), top + V(-.2, 0, .24), top + V(-.24, 0, .08)], [.04, .03, .012], 6)


def lamp(n, p, c):
    p.path("flame", [c + V(0, 0, -.14), c + V(0, 0, 0), c + V(0, 0, .13)], [.07, .11, .07], 8)
    for z, r in ((-.17, .13), (.16, .14)):
        p.path("iron", [c + V(0, 0, z - .025), c + V(0, 0, z + .025)], r, 8)
    p.path("iron", [c + V(0, 0, .17), c + V(0, 0, .29)], [.12, .015], 8)
    for i in range(4):
        a = i / 4 * math.tau + .78
        d = V(math.cos(a) * .12, math.sin(a) * .12, 0)
        p.path("iron", [c + d + V(0, 0, -.17), c + d + V(0, 0, .17)], 0.014, 4)


def hand_lamp(n):
    p = n.p("LeftHand")
    g = n.grip("Left")
    p.path("iron", [g + V(0, -.1, 0), g + V(0, 0, .03), g + V(0, .1, 0), g + V(0, 0, -.16), g + V(0, -.1, 0)],
           0.018, 5)
    lamp(n, p, g + V(0.02, 0, -0.48))


def book(n):
    p = n.p("LeftHand")
    g = n.grip("Left")
    c = g + V(0.02, -0.06, 0.04)
    rot = Matrix.Rotation(0.12, 4, "X")
    p.box("accent", c + V(-.095, 0, 0), (0.035, 0.46, 0.60), rot)
    p.box("accent", c + V(.095, 0, 0), (0.035, 0.46, 0.60), rot)
    p.box("paper", c, (0.155, 0.43, 0.56), rot)
    p.box("accent", c + V(0, .225, -.027), (0.20, 0.035, 0.60), rot)
    for dz in (-.22, .22):
        p.box("gold", c + V(.118, 0, dz), (0.012, 0.47, 0.035), rot)
    p.ball("gold", c + V(.12, 0, 0), (0.02, 0.08, 0.1), 1)


def scroll(n):
    p, g = n.p("RightHand"), n.grip("Right")
    p.path("paper", [g + V(0, .28, 0), g + V(0, -.42, 0)], 0.075, 12)
    for y in (.28, -.42):
        p.path("wood", [g + V(0, y + .04, 0), g + V(0, y - .04, 0)], 0.095, 10)
    p.path("red", [g + V(0, -.22, 0), g + V(0, -.28, 0)], 0.085, 12)


def scroll_case(n):
    u = n.p("UpperTorso")
    a, b = V(-.50, .55, 3.05), V(.30, .52, 4.45)
    u.path("leather", [a, b], 0.12, 12)
    for k in (0.0, 0.22, 0.78, 1.0):
        d = (b - a).normalized()
        u.path("brass", [a.lerp(b, k) - d * .03, a.lerp(b, k) + d * .03], 0.135, 12)
    for dx in (-.05, .06):
        u.path("paper", [b + V(dx, 0, 0), b + V(dx + .1, 0, .22)], 0.04, 8)
    t = n.torso
    u.path("leather", [t.front(.42, 4.22, .05), t.front(0, 3.68, .09), t.front(-.40, 3.15, .08)],
           0.035, 6, 0.35, (0, 1, 0))


def flask(n, part, c, liquid, s=1.0):
    p, c = n.p(part), Vector(c)
    p.ball(liquid, c, 0.11 * s, 2)
    p.path("linen", [c + V(0, 0, .09 * s), c + V(0, 0, .21 * s)], [.045 * s, .036 * s], 8)
    p.path("wood", [c + V(0, 0, .20 * s), c + V(0, 0, .27 * s)], 0.046 * s, 8)


def potions(n):
    base = n.skirt or n.hips
    for t, key in ((0.55, "red"), (0.95, "blue"), (-0.75, "green")):
        c = base.pt(t, 2.74, 0.14)
        flask(n, "LowerTorso", c, key, 0.85)
        n.p("LowerTorso").path("dleather", [base.pt(t, 2.97, .06), c + V(0, 0, .2)], 0.022, 5)
    g = n.grip("Left")
    flask(n, "LeftHand", g + V(0, -.03, .08), "green", 1.35)


def herbs(n):
    base = n.skirt or n.hips
    lt = n.p("LowerTorso")
    root = base.pt(0.9, 2.90, 0.12)
    for i in range(7):
        d = V((i - 3) * .045, -.02 - (i % 2) * .03, -.38 - (i % 3) * .05)
        lt.path("green", [root, root + d * .6, root + d], [.012, .014, .004], 4)
        lt.ball("green", root + d, (0.045, 0.025, 0.075), 1)
        if i % 3 == 0:
            lt.ball("accent", root + d * .8 + V(0, -.03, 0), 0.032, 1)
    lt.ball("straw", root, (0.07, 0.05, 0.05), 1)


def pitchfork(n):
    p, g = n.p("RightHand"), n.grip("Right")
    p.path("wood", [V(g.x, g.y, 0.04), V(g.x, g.y, 5.2)], 0.046, 8)
    p.path("iron", [V(g.x - .24, g.y, 5.28), V(g.x, g.y, 5.18), V(g.x + .24, g.y, 5.28)], 0.036, 6)
    for dx in (-.24, 0, .24):
        p.path("iron", [V(g.x + dx, g.y, 5.18 if not dx else 5.27), V(g.x + dx, g.y - .02, 5.65),
                        V(g.x + dx, g.y - .07, 5.95)], [.032, .026, .003], 6)


def shovel(n):
    p, g = n.p("RightHand"), n.grip("Right")
    p.path("wood", [V(g.x, g.y, 0.75), V(g.x, g.y, 4.2)], 0.046, 8)
    p.path("wood", [V(g.x - .13, g.y, 4.22), V(g.x + .13, g.y, 4.22)], 0.042, 8)
    p.path("iron", [V(g.x, g.y, 0.80), V(g.x, g.y, 0.55), V(g.x, g.y, 0.25), V(g.x, g.y, 0.02)],
           [.06, .25, .23, .09], 8, 0.16, (0, 1, 0))


def broom(n):
    p, g = n.p("RightHand"), n.grip("Right")
    p.path("wood", [V(g.x, g.y, 0.55), V(g.x, g.y, 4.5)], 0.042, 8)
    p.path("straw", [V(g.x, g.y, 4.45), V(g.x, g.y, 4.65)], [.07, .13], 10)
    for i in range(22):
        a = i * 2.4
        r = 0.06 + 0.2 * ((i % 7) / 7)
        p.path("dleather", [V(g.x, g.y, 4.55), V(g.x + math.cos(a) * r, g.y + math.sin(a) * r, 5.0 + (i % 3) * .07)],
               [.03, .006], 4)


def rod(n):
    p, g = n.p("RightHand"), n.grip("Right")
    tip = V(g.x - .15, g.y - .75, 6.35)
    p.path("wood", [V(g.x + .02, g.y + .1, 1.6), V(g.x, g.y, g.z), V(g.x - .03, g.y - .15, 4.8), tip],
           [.055, .048, .028, .010], 7)
    p.path("leather", [V(g.x, g.y + .02, g.z - .22), V(g.x, g.y - .02, g.z + .22)], 0.058, 8)
    p.path("linen", [tip, tip + V(-.1, -.05, -1.0), tip + V(-.12, -.05, -2.4)], 0.007, 3)
    p.ball("red", tip + V(-.12, -.05, -2.45), (0.06, 0.06, 0.09), 1)


def fish(n):
    p, g = n.p("LeftHand"), n.grip("Left")
    p.path("linen", [g, g + V(.02, 0, -.2)], 0.01, 4)
    for dx, dz, s in ((0.07, -0.24, 1.0), (-0.07, -0.30, 0.8)):
        top = g + V(dx, 0, dz)
        p.path("fish", [top, top + V(0, 0, -.1 * s), top + V(0, 0, -.32 * s), top + V(0, 0, -.52 * s),
                        top + V(0, 0, -.62 * s)], [.02, .09 * s, .11 * s, .055 * s, .018], 10, 0.45, (0, 1, 0))
        p.path("fish", [top + V(0, 0, -.60 * s), top + V(0, 0, -.76 * s)], [.015, .11 * s], 8, 0.15, (0, 1, 0))
        for side in (-1, 1):
            p.ball("pupil", top + V(side * .03, -.075 * s, -.1 * s), 0.017, 1)


def mallet(n):
    p, g = hand_tool(n, "Right", 0.55)
    c = g + V(0, -0.57, 0)
    p.path("wood", [c + V(0, 0, -.22), c + V(0, 0, -.18), c + V(0, 0, .18), c + V(0, 0, .22)],
           [.12, .14, .14, .12], 12)
    for dz in (-.12, .12):
        p.path("iron", [c + V(0, 0, dz - .025), c + V(0, 0, dz + .025)], 0.148, 12)


def saw(n):
    p, g = n.p("RightHand"), n.grip("Right")
    p.path("wood", [g + V(0, .12, .1), g + V(0, .14, -.04), g + V(0, -.12, -.04), g + V(0, -.1, .1),
                    g + V(0, .12, .1)], 0.036, 6)
    pts = [(-.1, .08), (-.95, -.12), (-.95, -.26)] + [(-.95 + i * .085, -.28 - (i % 2) * .05 + i * .002)
                                                      for i in range(1, 11)] + [(-.1, -.2)]
    p.loft("steel", [[g + V(dx, y, z) for y, z in pts] for dx in (-.012, .012)])


def cane(n):
    p, g = n.p("RightHand"), n.grip("Right")
    p.path("dleather", [V(g.x, g.y, 0.05), V(g.x, g.y, g.z + .18)], [.032, .045], 8)
    p.path("gold", [V(g.x, g.y, g.z + .16), V(g.x, g.y, g.z + .24)], 0.06, 10)
    p.ball("red", V(g.x, g.y, g.z + .32), 0.095, 2)


def keys(n):
    base = n.skirt or n.hips
    lt = n.p("LowerTorso")
    c = base.pt(-0.65, 2.78, 0.13)
    lt.path("iron", [c + V(math.cos(a) * .09, 0, math.sin(a) * .09) for a in (i / 12 * math.tau for i in range(13))],
            0.015, 5)
    for i, dx in enumerate((-.07, .01, .08)):
        end = c + V(dx * 1.5, -.01, -.30 - i * .02)
        lt.path("brass", [c + V(dx * .5, 0, -.07), end], 0.016, 5)
        lt.box("brass", end + V(.03, 0, .02), (0.06, 0.02, 0.045))
        lt.path("brass", ring_pts(c + V(dx * .5, 0, -.08), .03, .012, 8), 0.011, 4)


def medallion(n):
    u, t = n.p("UpperTorso"), n.torso
    pts = [t.front(x, z, 0.085) for x, z in ((-.30, 4.16), (-.22, 3.98), (-.12, 3.85), (0, 3.78), (.12, 3.85),
                                              (.22, 3.98), (.30, 4.16))]
    u.path("gold", pts, 0.018, 6)
    c = t.front(0, 3.69, 0.095)
    u.path("gold", [c, c + V(0, -.03, 0)], 0.10, 12)
    u.ball("red", c + V(0, -.038, 0), (0.045, 0.025, 0.045), 2)


def quiver(n):
    u = n.p("UpperTorso")
    a, b = V(.34, .46, 3.05), V(-.30, .50, 4.25)
    u.path("leather", [a, b], [.11, .15], 12)
    d = (b - a).normalized()
    u.path("dleather", [b - d * .04, b + d * .05], 0.165, 12)
    for i, (dx, dy) in enumerate(((-.08, 0), (.02, .06), (.08, -.02), (0, -.07))):
        end = b + d * (0.50 + i * .03) + V(dx * 1.6, dy, 0)
        u.path("wood", [b + V(dx, dy, 0), end], 0.016, 5)
        u.path("accent", [end - d * .22, end - d * .1, end + d * .04], [.012, .07, .008], 6, 0.2, (0, 1, 0))
    t = n.torso
    u.path("leather", [t.front(-.42, 4.22, .05), t.front(0, 3.70, .09), t.front(.40, 3.15, .08)],
           0.04, 6, 0.35, (0, 1, 0))


def bow(n):
    p, g = n.p("LeftHand"), n.grip("Left")
    pts = [g + V(0, y, z) for y, z in ((.42, 1.55), (-.02, 1.25), (-.10, .55), (0, 0), (-.10, -.55),
                                       (-.02, -1.25), (.42, -1.55))]
    p.path("wood", pts, [.018, .038, .052, .06, .052, .038, .018], 7)
    p.path("linen", [pts[0], pts[-1]], 0.008, 4)
    p.path("leather", [g + V(0, 0, -.18), g + V(0, 0, .18)], 0.072, 8)


def shears(n):
    p, g = n.p("RightHand"), n.grip("Right")
    for dz in (-.06, .06):
        p.path("steel", [g + V(0, .06, dz), g + V(0, -.2, 0), g + V(0, -.62, -dz * .8)], [.026, .035, .004], 5)
        p.path("iron", [g + V(0, .06 + math.cos(a) * .09, dz * 1.7 + math.sin(a) * .07)
                        for a in (i / 10 * math.tau for i in range(11))], 0.02, 5)
    p.ball("brass", g + V(0, -.2, 0), 0.035, 1)


def tape(n):
    u, t = n.p("UpperTorso"), n.torso
    for side, low in ((-1, 3.25), (1, 3.55)):
        pts = [V(0, .17, 4.43), V(side * .17, .02, 4.46), t.front(side * .19, 4.24, .07),
               t.front(side * .21, 3.90, .085), t.front(side * .20, low, .08)]
        u.path("straw", pts, 0.034, 6, 0.3, (0, 1, 0))


def bucket(n):
    p, g = n.p("LeftHand"), n.grip("Left")
    c = g + V(.10, 0, -.62)
    p.path("wood", [c + V(0, 0, -.24), c + V(0, 0, .24)], [.20, .26], 16)
    for z, r in ((-.17, .225), (.17, .27)):
        p.path("iron", [c + V(0, 0, z - .025), c + V(0, 0, z + .025)], r, 16)
    p.path("blue", [c + V(0, 0, .235), c + V(0, 0, .255)], 0.23, 16)
    p.path("iron", [c + V(0, -.26, .2), g + V(.02, -.1, -.08), g, g + V(.02, .1, -.08), c + V(0, .26, .2)], 0.018, 5)


def bell(n):
    p, g = n.p("RightHand"), n.grip("Right")
    p.path("wood", [g + V(0, 0, .2), g + V(0, 0, -.2)], 0.045, 8)
    p.path("brass", [g + V(0, 0, .19), g + V(0, 0, .30), g + V(0, 0, .50), g + V(0, 0, .60)],
           [.06, .14, .18, .27], 14)
    p.ball("iron", g + V(0, 0, .62), 0.06, 1)


def tankard(n):
    p, g = n.p("RightHand"), n.grip("Right")
    p.path("wood", [g + V(0, 0, -.18), g + V(0, 0, .26)], [.13, .115], 12)
    for dz in (-.12, .18):
        p.path("iron", [g + V(0, 0, dz - .02), g + V(0, 0, dz + .02)], 0.138, 12)
    p.ball("linen", g + V(0, 0, .28), (0.125, 0.125, 0.065), 2)


def pack(n):
    """Hotte de colporteur."""
    u = n.p("UpperTorso")
    u.ball("leather", V(0, .66, 3.65), (0.55, 0.36, 0.62), 3)
    u.path("linen", [V(-.58, .62, 4.35), V(.58, .62, 4.35)], 0.19, 14)
    for x in (-.34, .34):
        u.path("dleather", [V(x, .62, 4.35 + math.sin(a) * .205) + V(0, math.cos(a) * .205, 0)
                            for a in (i / 14 * math.tau for i in range(15))], 0.03, 5)
    u.box("dleather", V(0, 1.0, 3.52), (0.55, 0.09, 0.40))
    u.ball("iron", V(.58, .66, 3.45), (0.17, 0.17, 0.15), 2)
    t = n.torso
    for side in (-1, 1):
        u.path("dleather", [V(side * .34, .38, 4.15), V(side * .33, 0, 4.37), t.front(side * .34, 4.0, .075),
                            t.front(side * .36, 3.45, .08), t.pt(side * 1.9, 3.15, .09)], 0.048, 6, 0.35, (0, 1, 0))


def pickaxe(n):
    p, g = n.p("RightHand"), n.grip("Right")
    p.path("wood", [g + V(0, .2, 0), g + V(0, -.85, 0)], 0.052, 8)
    c = g + V(0, -.82, 0)
    p.path("iron", [c + V(0, .16, -.55), c + V(0, -.07, -.28), c, c + V(0, -.07, .28), c + V(0, .16, .55)],
           [.006, .055, .085, .055, .006], 8)


ITEMS = {
    "hammer": hammer, "tongs": tongs, "pouch": pouch, "satchel": satchel, "peel": peel,
    "basket_bread": lambda n: basket(n, "bread"), "basket_fruit": lambda n: basket(n, "fruit"),
    "basket_herbs": lambda n: basket(n, "herbs"), "spear": spear, "shield": shield, "sword": sword,
    "staff": lambda n: staff(n, "crystal"), "crook": lambda n: staff(n, "crook"),
    "lamp_pole": lambda n: staff(n, "lantern"), "boat_pole": lambda n: staff(n, "pole"), "lamp": hand_lamp,
    "book": book, "scroll": scroll, "scroll_case": scroll_case, "potions": potions, "herbs": herbs,
    "pitchfork": pitchfork, "shovel": shovel, "broom": broom, "rod": rod, "fish": fish, "mallet": mallet,
    "saw": saw, "cane": cane, "keys": keys, "medallion": medallion, "quiver": quiver, "bow": bow,
    "shears": shears, "tape": tape, "bucket": bucket, "bell": bell, "tankard": tankard, "pack": pack,
    "pickaxe": pickaxe, "pouch_right": lambda n: pouch(n, 1.25, size=0.85),
}


# ---------------------------------------------------------------- distribution

S1, S2, S3, S4, S5, S6 = ((234, 196, 162), (214, 170, 132), (190, 142, 104), (160, 114, 82), (122, 84, 62),
                          (244, 212, 184))
BLACK, BROWN, CHESTNUT, BLOND, RED, GREY, WHITE = ((44, 32, 26), (92, 60, 36), (150, 106, 56), (206, 172, 108),
                                                   (150, 66, 40), (130, 128, 126), (224, 220, 212))


def C(id, name, job, role, sex, age, skin, hair, style, top, cloth, legs, **kw):
    return dict(id=id, name=name, job=job, role=role, sex=sex, age=age, skin=skin, hair=hair, style=style,
                top=top, cloth=cloth, legs=legs, **kw)


CAST = [
    C("forgeron", "Kolven", "Forge-maître", "donneur", "m", 46, S3, BLACK, "crop", "tunic", (122, 84, 70),
      (66, 54, 44), beard="full", apron_on="leather", sleeves="rolled", bracers=False, girth=1.14, arms=1.14,
      jaw=1.16, nose=1.18, brow=-0.7, smile=0.0, items=["hammer", "tongs"], holds="R", height=1.03),
    C("marchande", "Daria", "Épicière", "marchand", "f", 34, S2, BROWN, "braid", "dress", (78, 134, 92),
      (66, 54, 44), apron_on="cloth", sleeves="puff", hat="scarf", accent=(196, 98, 62), earring=True,
      smile=0.9, eyes=(90, 112, 70), items=["basket_fruit", "pouch_right"], holds="L"),
    C("garde", "Ulric", "Sergent des Veilleurs", "donneur", "m", 38, S1, BROWN, "short", "armor", (142, 58, 56),
      (52, 58, 70), hat="helmet", beard="stubble", accent=(150, 52, 50), girth=1.08, jaw=1.14, brow=-0.8,
      smile=-0.1, bent="R", gloves="leather", eyes=(70, 100, 128), items=["spear", "shield", "sword"],
      height=1.03),
    C("boulanger", "Brenn", "Boulanger", "habitant", "m", 52, S6, CHESTNUT, "receding", "tunic", (196, 160, 112),
      (88, 76, 60), hat="toque", beard="mustache", apron_on="cloth", sleeves="rolled", belly=0.16, girth=1.1,
      face_w=1.08, nose=1.2, smile=1.0, boot="mid", items=["peel", "basket_bread"], bent="R", holds="L",
      height=0.98),
    C("erudite", "Verane", "Grande Archiviste", "habitant", "f", 68, S1, WHITE, "bun", "robe", (92, 82, 118),
      (52, 58, 70), mantle=True, cape=(64, 54, 92), glasses=True, sash=True, accent=(196, 164, 92),
      eyes=(100, 116, 130), smile=0.3, items=["book", "scroll_case"], holds="L", height=0.97),
    C("passeur", "Aldo", "Passeur", "passeur", "m", 57, S4, GREY, "short", "vest", (70, 90, 140), (66, 54, 44),
      beard="short", hat="brim", hat_color=(92, 72, 52), sleeves="rolled", scarf=True, accent=(168, 76, 56),
      bent="R", bracers=True, items=["boat_pole", "pouch"], girth=1.02),
    C("paysanne", "Honorine", "Paysanne", "habitant", "f", 41, S3, CHESTNUT, "braids", "dress", (150, 120, 90),
      (88, 76, 60), hat="straw", apron_on="cloth", sleeves="rolled", accent=(168, 82, 66), bent="R",
      items=["pitchfork", "pouch"], boot="mid", smile=0.5, girth=1.06),
    C("noble", "Aliénor", "Dame des Halles", "habitant", "f", 29, S6, BLACK, "wavy", "dress", (128, 42, 66),
      (44, 44, 46), hat="circlet", cape_on="long", cape=(48, 40, 78), accent=(214, 170, 70), earring=True,
      sleeves="puff", white_sleeves=True, sash=True, eyes=(70, 108, 130), items=["medallion"], smile=0.25,
      cloth2=(236, 226, 208)),
    C("pecheur", "Anselme", "Pêcheur", "habitant", "m", 63, S2, WHITE, "receding_long", "tunic", (76, 112, 132),
      (44, 44, 46), beard="long", hat="cap", hat_color=(150, 84, 54), sleeves="long", boot="high",
      boots=(66, 72, 58), bent="R", holds="L", items=["rod", "fish", "pouch_right"], nose=1.15, smile=0.4,
      height=0.97),
    C("alchimiste", "Ysmé", "Apothicaire", "donneur", "f", 36, S5, BLACK, "bun", "robe", (72, 122, 122),
      (52, 58, 70), apron_on="short", apron=(110, 76, 54), glasses=True, bracers=True, accent=(190, 150, 80),
      eyes=(70, 120, 80), items=["potions", "satchel"], holds="L", earring=True),
    C("bucheronne", "Maëlis", "Bûcheronne", "habitant", "f", 33, S2, RED, "ponytail", "vest", (96, 98, 62),
      (94, 62, 48), cloth2=(158, 74, 60), sleeves="rolled", bracers=True, accent=(80, 110, 70), girth=1.1,
      arms=1.1, eyes=(80, 110, 70), brow=-0.3, items=["saw", "pouch"], holds="R", height=1.03),
    C("chasseuse", "Rédan", "Chasseuse", "donneur", "f", 27, S4, BLACK, "braid", "tunic", (86, 102, 62),
      (66, 54, 44), hat="hood", cape=(66, 76, 46), cape_on="mid", bracers=True, gloves="dleather",
      accent=(176, 100, 58), holds="L", items=["bow", "quiver", "pouch_right"], brow=-0.5, smile=0.05),
    C("noble_homme", "Paolo Reis", "Maître des Halles", "marchand", "m", 48, S2, BLACK, "swept", "doublet",
      (52, 70, 112), (44, 44, 46), hat="noble", hat_color=(110, 40, 52), cape_on="mid", cape=(120, 44, 56),
      beard="goatee", accent=(214, 170, 70), items=["cane", "medallion"], holds="R", belly=0.06,
      boots=(40, 32, 30), smile=0.6, brow=0.5),
    C("herboriste", "Corvane", "Herboriste", "marchand", "f", 72, S3, GREY, "long", "dress", (96, 128, 74),
      (88, 76, 60), hat="hood", mantle=True, cape=(110, 94, 62), accent=(186, 108, 140), bent="R",
      items=["crook", "herbs", "basket_herbs"], holds="L", nose=1.12, lips=0.75, smile=0.6, height=0.92),
    C("guerisseuse", "Lunne", "Guérisseuse", "donneur", "f", 45, S6, BLOND, "long", "robe", (190, 188, 176),
      (88, 76, 60), hat="coif", mantle=True, cape=(70, 108, 132), accent=(70, 124, 142), sash=True,
      eyes=(70, 112, 150), items=["pouch", "herbs"], smile=0.6),
    C("scribe", "Remi", "Scribe", "habitant", "m", 24, S1, CHESTNUT, "curly", "doublet", (92, 82, 118),
      (52, 58, 70), glasses=True, accent=(188, 156, 82), girth=0.9, jaw=0.94, boot="mid", smile=0.5,
      items=["scroll", "satchel"], holds="R", height=0.98),
    C("tisserande", "Oriane", "Lavandière", "habitant", "f", 55, S5, GREY, "bun", "dress", (130, 160, 190),
      (66, 54, 44), hat="scarf", accent=(224, 214, 190), apron_on="cloth", sleeves="rolled", belly=0.08,
      girth=1.12, items=["bucket"], holds="L", smile=0.8, height=0.96),
    C("colporteur", "Tam", "Colporteur", "marchand", "m", 31, S3, BROWN, "short", "vest", (158, 118, 66),
      (94, 62, 48), hat="brim", hat_color=(104, 78, 50), beard="stubble", scarf=True, accent=(78, 120, 92),
      items=["pack", "lamp", "pouch_right"], holds="L", smile=1.0, brow=0.4, girth=0.95),
    C("eclaireur", "Joss", "Éclaireur", "passeur", "m", 26, S4, BLACK, "ponytail", "tunic", (112, 96, 66),
      (64, 74, 58), cape_on="mid", cape=(72, 86, 56), bracers=True, gloves="leather", scarf=True,
      accent=(178, 130, 62), items=["sword", "satchel"], girth=0.95, smile=0.3),
    C("sentinelle", "Thessa", "Maréchale", "donneur", "f", 44, S2, BLOND, "braid", "armor", (62, 78, 106),
      (44, 44, 46), accent=(56, 86, 140), cape_on="long", cape=(40, 56, 96), gloves="dleather",
      items=["sword", "shield"], girth=1.06, brow=-0.5, smile=0.0, eyes=(90, 130, 160), height=1.03),
    C("aubergiste", "Ruben", "Cantinier", "marchand", "m", 58, S1, RED, "bald", "vest", (152, 74, 66),
      (66, 54, 44), beard="full", apron_on="cloth", sleeves="rolled", belly=0.24, girth=1.14, face_w=1.1,
      items=["tankard", "keys"], bent="R", smile=1.0, nose=1.22, boot="mid", height=0.98),
    C("charpentiere", "Isaure", "Charpentière", "habitant", "f", 39, S6, CHESTNUT, "bob", "tunic", (140, 102, 66),
      (52, 58, 70), apron_on="leather", sleeves="short", accent=(70, 100, 132), bracers=True,
      items=["mallet", "pouch"], holds="R", smile=0.4),
    C("veilleur", "Dorn", "Veilleur de nuit", "habitant", "m", 66, S5, WHITE, "crop", "robe", (64, 72, 98),
      (44, 44, 46), hat="hood", cape=(46, 52, 74), cape_on="mid", beard="full", accent=(186, 140, 62),
      bent="R", items=["lamp_pole", "keys"], height=0.99, smile=0.1),
    C("contremaitre", "Barrak", "Chef de fosse", "donneur", "m", 50, S4, BLACK, "bald", "vest", (160, 102, 54),
      (66, 54, 44), beard="long", cloth2=(96, 90, 82), sleeves="short", bracers=True, girth=1.18, arms=1.15,
      jaw=1.18, items=["pickaxe", "pouch"], holds="R", brow=-0.9, smile=-0.2, height=0.95, earring=True),
    C("couturiere", "Cyra", "Drapière", "marchand", "f", 23, S3, BLACK, "curly", "dress", (128, 78, 134),
      (66, 54, 44), apron_on="short", apron=(232, 200, 120), sleeves="puff", white_sleeves=True,
      accent=(232, 188, 92), cloth2=(238, 228, 212), earring=True, items=["tape", "shears", "pouch"],
      holds="R", smile=0.8, boot="mid"),
    C("jardinier", "Pell", "Saunier", "habitant", "m", 70, S2, WHITE, "receding", "tunic", (170, 150, 112),
      (88, 76, 60), hat="straw", beard="short", sleeves="rolled", accent=(88, 128, 74), scarf=True,
      bent="R", items=["shovel", "pouch"], girth=0.92, height=0.95, smile=0.7, boot="mid"),
    C("crieuse", "Ilda", "Crieuse publique", "habitant", "f", 31, S1, RED, "ponytail", "doublet", (176, 78, 52),
      (52, 58, 70), hat="cap", hat_color=(60, 72, 108), accent=(224, 190, 100), items=["bell", "scroll_case"],
      holds="R", smile=0.7, eyes=(80, 114, 80)),
    C("ramoneur", "Yuu", "Cendrier", "habitant", "m", 21, S1, BLACK, "swept", "tunic", (78, 72, 70),
      (44, 44, 46), hat="cap", hat_color=(46, 42, 42), scarf=True, accent=(196, 98, 52), gloves="dleather",
      bent="R", items=["broom", "pouch_right"], girth=0.9, jaw=0.96, height=0.97, smile=0.6),
    C("fossoyeuse", "Moire", "Intendante", "donneur", "f", 61, S4, GREY, "bun", "doublet", (108, 76, 118),
      (44, 44, 46), hem=1.0, mantle=True, cape=(62, 48, 70), glasses=True, accent=(196, 164, 92),
      items=["keys", "book", "pouch_right"], holds="L", smile=-0.2, brow=-0.3, lips=0.8),
]


# ---------------------------------------------------------------- matériaux, objets, export

def make_material(name, slot, rgb):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    linear = (*[srgb_to_linear(v / 255) for v in rgb], 1)
    bsdf.inputs["Base Color"].default_value = linear
    rough = {"skin": 0.62, "skin_shade": 0.65, "lips": 0.45, "eye_white": 0.3, "iris": 0.2, "pupil": 0.15,
             "hair": 0.55, "hair_shade": 0.55, "leather": 0.6, "dleather": 0.55, "boots": 0.55}.get(slot, 0.85)
    metal = METALLIC.get(slot, 0.0)
    if metal:
        rough = 0.38
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if slot == "flame":
        bsdf.inputs["Emission Color"].default_value = linear
        bsdf.inputs["Emission Strength"].default_value = 2.5
    mat.diffuse_color = linear
    return mat


def fit_budget(objects):
    """Simplifie les maillages si le personnage dépasse le budget ; visage et mains préservés."""
    count = {n: len(o.data.polygons) for n, o in objects.items()}
    for _ in range(3):
        total = sum(count.values())
        if total <= TRI_TARGET:
            break
        # la tête et les mains absorbent deux fois moins la réduction que le reste
        weight = {n: (0.25 if n == "Head" else 0.6 if n.endswith("Hand") else 1.0) for n in count}
        cut = (total - TRI_TARGET) / sum(count[n] * weight[n] for n in count)
        for name, obj in objects.items():
            mod = obj.modifiers.new("budget", "DECIMATE")
            mod.ratio = 1 - cut * weight[name]
            mod.use_collapse_triangulate = True
            graph = bpy.context.evaluated_depsgraph_get()
            mesh = bpy.data.meshes.new_from_object(obj.evaluated_get(graph))
            old = obj.data
            obj.modifiers.clear()
            obj.data = mesh
            name_old = old.name
            bpy.data.meshes.remove(old)
            mesh.name = name_old
            mesh.calc_loop_triangles()
            count[name] = len(mesh.loop_triangles)
    return count


def realise(spec):
    npc = Npc(spec)
    npc.build()
    cid = spec["id"]
    root = bpy.data.objects.new(cid, None)
    bpy.context.scene.collection.objects.link(root)
    pivots = npc.pivots()
    scale = spec.get("height", 1.0) * (0.975 if npc.female else 1.0)
    materials, report, objects, slots = {}, {}, {}, {}
    low_z, high_z = 1e9, -1e9
    for name in PARTS:
        part = npc.parts[name]
        bm = part.bm
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.normal_update()
        for e in bm.edges:
            if len(e.link_faces) == 2 and e.calc_face_angle(0.0) > math.radians(55):
                e.smooth = False
        bmesh.ops.triangulate(bm, faces=bm.faces)
        tris = len(bm.faces)
        assert 0 < tris <= MESH_MAX, f"{cid}/{name}: {tris} triangles"
        mesh = bpy.data.meshes.new(f"{cid}_{name}")
        bm.to_mesh(mesh)
        bm.free()
        for slot in part.slots:
            if slot not in materials:
                materials[slot] = make_material(f"{cid}_{slot}", slot, npc.colors[slot])
                slots[slot] = list(npc.colors[slot])
            mesh.materials.append(materials[slot])
        pivot = pivots[name] * scale
        mesh.transform(Matrix.Translation(-pivot) @ Matrix.Scale(scale, 4))
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        obj.parent = root
        obj.location = pivot
        objects[name] = obj
        zs = [v.co.z + pivot.z for v in mesh.vertices]
        low_z, high_z = min(low_z, min(zs)), max(high_z, max(zs))
        if name == "Head":
            head_top = max(zs)
        report[name] = {"tris": tris, "slots": part.slots, "pivot": [round(v, 3) for v in pivot]}
    for name, tris in fit_budget(objects).items():
        report[name]["tris"] = tris
    # pieds exactement à z = 0
    for obj in objects.values():
        obj.location.z -= low_z
    for name in PARTS:
        report[name]["pivot"][2] = round(report[name]["pivot"][2] - low_z, 3)
    total = sum(r["tris"] for r in report.values())
    entry = {
        "name": spec["name"], "job": spec["job"], "role": spec["role"], "sex": spec["sex"], "age": spec["age"],
        "file": f"pnj/{cid}.glb", "tris": total, "height_studs": round(head_top - low_z, 2),
        "slots": slots, "parts": report,
    }
    return root, objects, entry


def export(root, objects, path):
    bpy.ops.object.select_all(action="DESELECT")
    root.select_set(True)
    for obj in objects.values():
        obj.select_set(True)
    bpy.context.view_layer.update()
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True)


# ---------------------------------------------------------------- rendus

def label(text, location, size, color=(236, 230, 214)):
    curve = bpy.data.curves.new(text, "FONT")
    curve.body = text
    curve.size = size
    curve.align_x = "CENTER"
    mat = bpy.data.materials.new("texte")
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    bsdf = nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (0, 0, 0, 1)
    bsdf.inputs["Emission Color"].default_value = (*[srgb_to_linear(v / 255) for v in color], 1)
    bsdf.inputs["Emission Strength"].default_value = 1.0
    curve.materials.append(mat)
    obj = bpy.data.objects.new(text, curve)
    obj.location = location
    obj.rotation_euler = (math.radians(90), 0, 0)
    obj.visible_shadow = False
    bpy.context.scene.collection.objects.link(obj)
    return obj


def stage():
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 20
    scene.cycles.use_denoising = True
    scene.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("fond")
    world.use_nodes = True
    nt = world.node_tree
    bg = nt.nodes["Background"]
    bg.inputs["Color"].default_value = (0.75, 0.80, 0.92, 1)
    bg.inputs["Strength"].default_value = 0.55
    flat = nt.nodes.new("ShaderNodeBackground")
    flat.inputs["Color"].default_value = (*[srgb_to_linear(v / 255) for v in (58, 62, 74)], 1)
    ray = nt.nodes.new("ShaderNodeLightPath")
    switch = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(ray.outputs["Is Camera Ray"], switch.inputs["Fac"])
    nt.links.new(bg.outputs["Background"], switch.inputs[1])
    nt.links.new(flat.outputs["Background"], switch.inputs[2])
    nt.links.new(switch.outputs["Shader"], nt.nodes["World Output"].inputs["Surface"])
    scene.world = world
    for name, energy, rx, rz, color, angle in (("cle", 2.6, 52, -32, (1.0, 0.93, 0.82), 12),
                                               ("remplissage", 0.7, 75, 48, (0.82, 0.88, 1.0), 30),
                                               ("contre", 2.0, 55, 150, (1.0, 0.85, 0.7), 8)):
        light = bpy.data.lights.new(name, "SUN")
        light.energy, light.color, light.angle = energy, color, math.radians(angle)
        obj = bpy.data.objects.new(name, light)
        obj.rotation_euler = (math.radians(rx), 0, math.radians(rz))
        scene.collection.objects.link(obj)


def shoot(path, center, width, height, res_x, elevation=6.0):
    scene = bpy.context.scene
    cam = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = max(width, height)
    cam.data.clip_end = 2000
    el = math.radians(elevation)
    forward = V(0, math.cos(el), -math.sin(el))
    cam.location = Vector(center) - forward * 300
    cam.rotation_euler = (math.radians(90) - el, 0, 0)
    scene.collection.objects.link(cam)
    scene.camera = cam
    scene.render.resolution_x = res_x
    scene.render.resolution_y = int(res_x * height / width)
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def pedestal(x, z, radius):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=40, radius1=radius, radius2=radius * 0.96, depth=0.16,
                          matrix=Matrix.Translation((x, 0, z - 0.081)))
    mesh = bpy.data.meshes.new("socle")
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(make_material("socle", "socle", (104, 100, 96)))
    obj = bpy.data.objects.new("socle", mesh)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def copy_character(objects, location, scale, turn):
    root = bpy.data.objects.new("copie", None)
    bpy.context.scene.collection.objects.link(root)
    root.location = location
    root.scale = (scale,) * 3
    root.rotation_euler = (0, 0, math.radians(turn))
    for obj in objects.values():
        dup = obj.copy()
        dup.parent = root
        bpy.context.scene.collection.objects.link(dup)
    return root


def render_board(cast, path):
    cols = 8
    cell_x, cell_z = 4.0, 8.3
    rows = math.ceil(len(cast) / cols)
    extras = []
    for i, (spec, root, objects) in enumerate(cast):
        col, row = i % cols, i // cols
        x, z = col * cell_x, (rows - 1 - row) * cell_z
        root.location = (x, 0, z)
        root.rotation_euler = (0, 0, math.radians(16))
        extras.append(pedestal(x, z, 1.15))
        extras.append(label(spec["name"], (x, -1.4, z - 0.62), 0.42))
        extras.append(label(spec["job"], (x, -1.4, z - 1.05), 0.28, (176, 180, 190)))
    width = cols * cell_x + 0.6
    height = rows * cell_z + 0.5
    shoot(path, ((cols - 1) * cell_x / 2, 0, (rows - 1) * cell_z / 2 + 2.7), width, height, 2400, 4.0)
    for obj in extras:
        bpy.data.objects.remove(obj)


def render_detail(cast, ids, path):
    """En haut, quatre portraits ; en bas, les mêmes en pied."""
    for _, root, _ in cast:
        root.location = (0, 500, 0)
    chosen = [next(c for c in cast if c[0]["id"] == i) for i in ids]
    cell = 4.6
    for i, (spec, _, objects) in enumerate(chosen):
        x = i * cell
        copy_character(objects, (x, 0, 0), 1.0, 18)
        pedestal(x, 0, 1.3)
        label(spec["name"] + " — " + spec["job"], (x, -1.6, -0.75), 0.30)
        # portrait : copie agrandie, coupée sous la poitrine par une bande de fond
        k = 2.9
        head_z = objects["Head"].location.z + 0.52 * spec.get("height", 1.0)
        bust = bpy.data.objects.new("buste", None)
        bpy.context.scene.collection.objects.link(bust)
        bust.location = (x, 0, 9.65 - head_z * k)
        bust.scale = (k, k, k)
        bust.rotation_euler = (0, 0, math.radians(14))
        dup = objects["Head"].copy()
        dup.parent = bust
        bpy.context.scene.collection.objects.link(dup)
        # haut du buste, coupé sous les clavicules
        torso = objects["UpperTorso"]
        cut = bmesh.new()
        cut.from_mesh(torso.data)
        limit = objects["Head"].location.z - 0.42 - torso.location.z
        bmesh.ops.bisect_plane(cut, geom=cut.verts[:] + cut.edges[:] + cut.faces[:], plane_co=(0, 0, limit),
                               plane_no=(0, 0, 1), clear_inner=True)
        mesh = torso.data.copy()
        cut.to_mesh(mesh)
        cut.free()
        shoulders = bpy.data.objects.new("epaules", mesh)
        shoulders.location = torso.location
        shoulders.parent = bust
        bpy.context.scene.collection.objects.link(shoulders)
    shoot(path, (1.5 * cell, 0, 4.9), 4 * cell + 0.4, 13.6, 2000, 2.0)


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    reset()
    out = os.path.join(EXPORT, "pnj")
    os.makedirs(out, exist_ok=True)
    os.makedirs(PREVIEW, exist_ok=True)
    manifest, cast = {}, []
    for spec in CAST:
        root, objects, entry = realise(spec)
        export(root, objects, os.path.join(out, spec["id"] + ".glb"))
        # libère les noms R15 pour le personnage suivant
        for name, obj in objects.items():
            obj.name = f"{spec['id']}__{name}"
        manifest[spec["id"]] = entry
        cast.append((spec, root, objects))
        print("PNJ", spec["id"], entry["tris"], "tris, hauteur", entry["height_studs"])
    with open(os.path.join(EXPORT, "pnj.json"), "w", encoding="utf-8") as f:
        json.dump(manifest, f, indent=1, ensure_ascii=False)
    counts = [v["tris"] for v in manifest.values()]
    print("TOTAL", len(manifest), "PNJ, triangles", min(counts), "-", max(counts),
          "; plus gros mesh", max(p["tris"] for v in manifest.values() for p in v["parts"].values()))
    bad = {k: v["tris"] for k, v in manifest.items() if not TRI_MIN <= v["tris"] <= TRI_MAX}
    if bad:
        print("HORS BUDGET", bad)
    if "--no-render" in args:
        return
    stage()
    if "--detail-only" not in args:
        render_board(cast, os.path.join(PREVIEW, "pnj.png"))
    render_detail(cast, ["forgeron", "erudite", "marchande", "garde"], os.path.join(PREVIEW, "pnj_detail.png"))


if __name__ == "__main__":
    main()
