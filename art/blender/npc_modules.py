"""Pièces interchangeables des PNJ d'Orrevane : visages, coiffures, barbes, tenues, coiffes, accessoires.

Usage : blender --background --python art/blender/npc_modules.py [-- --no-render | --modules-only | --population-only]
Toutes les pièces partagent le même squelette (mêmes articulations, même crâne, même cou) : n'importe
quelle combinaison s'emboîte. Chaque objet s'appelle <id>__<PartieR15>__<slot>, origine en (0, 0, 0).
Sorties : art/export/pnj_modules/<categorie>.glb, art/export/pnj_modules.json,
src/shared/data/NpcModules.lua, art/preview/pnj_population.png et pnj_modules.png.
"""
import json
import math
import os
import random
import shutil
import subprocess
import sys
import zlib

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh  # noqa: E402
import bpy  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

import npcs  # noqa: E402
from common import EXPORT, PREVIEW, ROOT, reset  # noqa: E402
from npcs import PARTS, V, Npc, Profile, interp  # noqa: E402

LUA = os.path.join(ROOT, "..", "src", "shared", "data", "NpcModules.lua")
OUT = os.path.join(EXPORT, "pnj_modules")
# triangles par pièce : tenue + visage + coiffure + barbe + 2 accessoires <= 8000
BUDGET = {"faces": 2000, "hairs": 900, "beards": 450, "outfits": 3600, "hats": 450, "accessories": 300}
CHARACTER_MAX = 8000

# ---------------------------------------------------------------- couleurs

SKINS = [(247, 218, 194), (240, 204, 172), (232, 190, 156), (220, 176, 138), (206, 160, 120), (190, 142, 104),
         (170, 122, 86), (146, 101, 70), (122, 84, 62), (98, 66, 48), (80, 54, 40), (226, 184, 140)]
HAIR_COLORS = [(24, 20, 20), (44, 32, 26), (70, 46, 30), (92, 60, 36), (122, 80, 46), (150, 106, 56),
               (182, 140, 82), (214, 184, 120), (150, 66, 40), (186, 94, 48), (108, 104, 102), (150, 148, 146),
               (196, 192, 186), (232, 228, 220)]
EYE_COLORS = [(84, 58, 40), (52, 34, 24), (124, 92, 48), (74, 112, 78), (70, 108, 150), (112, 130, 140),
              (150, 112, 52), (92, 96, 84)]
# (id, tissu principal, tissu secondaire, cuir)
FABRICS = [
    ("lin_ecru", (196, 176, 138), (112, 84, 62), (82, 56, 38)),
    ("brun_terre", (122, 88, 60), (196, 168, 120), (66, 46, 32)),
    ("brique", (160, 76, 56), (222, 204, 168), (72, 48, 34)),
    ("garance", (142, 50, 54), (206, 164, 78), (60, 40, 32)),
    ("vin", (118, 40, 66), (214, 172, 84), (48, 34, 30)),
    ("prune", (96, 66, 112), (196, 164, 96), (58, 42, 36)),
    ("lavande", (138, 120, 164), (232, 224, 208), (84, 62, 48)),
    ("nuit", (52, 62, 100), (190, 150, 74), (44, 34, 30)),
    ("outremer", (56, 90, 150), (226, 216, 190), (70, 48, 34)),
    ("lac", (86, 130, 156), (220, 208, 176), (78, 56, 40)),
    ("givre", (148, 170, 186), (66, 82, 108), (72, 60, 52)),
    ("sapin", (58, 90, 64), (190, 156, 92), (66, 46, 32)),
    ("mousse", (104, 120, 68), (206, 186, 136), (76, 52, 34)),
    ("sauge", (136, 150, 116), (92, 66, 50), (80, 58, 42)),
    ("canard", (62, 118, 116), (214, 178, 100), (62, 44, 34)),
    ("ocre", (186, 134, 62), (96, 62, 46), (74, 50, 34)),
    ("safran", (208, 160, 66), (130, 52, 46), (90, 60, 38)),
    ("sable", (200, 168, 118), (66, 112, 118), (106, 74, 48)),
    ("terre_cuite", (176, 100, 70), (64, 88, 96), (84, 56, 38)),
    ("rouille", (150, 84, 44), (86, 100, 72), (62, 42, 30)),
    ("cendre", (92, 88, 84), (178, 100, 58), (46, 38, 34)),
    ("charbon", (58, 56, 60), (150, 50, 48), (38, 30, 28)),
    ("ardoise", (96, 106, 120), (212, 204, 188), (56, 44, 38)),
    ("craie", (214, 208, 194), (70, 112, 130), (116, 86, 62)),
    ("rose_sec", (172, 112, 110), (232, 220, 196), (82, 58, 44)),
    ("olive", (128, 112, 56), (66, 52, 44), (88, 62, 40)),
    ("marine", (40, 52, 78), (196, 190, 176), (74, 50, 36)),
    ("miel", (190, 148, 86), (78, 96, 62), (92, 64, 42)),
]
BUILDS = [("moyen", 1.00, 1.00, 1.00), ("mince", 0.91, 0.90, 1.00), ("elance", 0.94, 0.93, 1.05),
          ("costaud", 1.13, 1.10, 1.02), ("rond", 1.17, 1.26, 0.98), ("petit", 0.97, 0.97, 0.92),
          ("grand", 1.05, 1.03, 1.07), ("trapu", 1.15, 1.13, 0.93)]
# slots dont la couleur ne vient pas de NpcModules.lua
FIXED = {"blanc": (232, 228, 220), "pupille": (22, 16, 16), "metal": (158, 160, 166), "bois": (122, 86, 54),
         "lin": (224, 214, 190), "paille": (210, 178, 104), "rouge": (176, 54, 60), "vert": (86, 128, 68),
         "bleu": (60, 124, 168), "flamme": (255, 196, 92)}


def slot_colors(skin, hair, eyes, fabric):
    colors = dict(FIXED)
    colors.update(peau=skin, peau_ombre=npcs.mix(skin, (150, 74, 60), 0.16),
                  levres=npcs.mix(skin, (168, 62, 66), 0.40), bouche=npcs.mix(skin, (60, 24, 24), 0.72),
                  cheveux=hair, yeux=eyes, tissu1=fabric[1], tissu2=fabric[2], cuir=fabric[3])
    return colors


SLOT_OF = {
    "skin": "peau", "skin_shade": "peau_ombre", "lips": "levres", "mouth": "bouche", "eye_white": "blanc",
    "iris": "yeux", "pupil": "pupille", "lash": "cheveux", "hair": "cheveux", "hair_shade": "cheveux",
    "brow": "cheveux", "stubble": "cheveux", "cloth": "tissu1", "hat": "tissu1", "cloth_dark": "tissu2",
    "cloth2": "tissu2", "accent": "tissu2", "stitch": "tissu2", "cape": "tissu2", "apron": "lin",
    "linen": "lin", "paper": "lin", "straw": "paille", "bread": "paille", "boots": "cuir", "sole": "cuir",
    "leather": "cuir", "dleather": "cuir", "steel": "metal", "iron": "metal", "gold": "metal",
    "brass": "metal", "fish": "metal", "wood": "bois", "red": "rouge", "green": "vert", "blue": "bleu",
    "flame": "flamme",
}


# ---------------------------------------------------------------- squelette commun

class Module(Npc):
    """PNJ dont on ne construit qu'une pièce, sur le squelette commun à toutes."""

    def __init__(self, ident, female=False, **kw):
        spec = dict(id=ident, name=ident, sex="f" if female else "m", age=32, skin=SKINS[2],
                    hair=HAIR_COLORS[3], cloth=(120, 90, 70), legs=(60, 50, 40), style=None, top="tunic")
        spec.update(kw)
        super().__init__(spec)

    def _profiles(self):
        super()._profiles()
        self.shoulder = 0.555 if self.female else 0.61
        self.hip_x = 0.235
        # carrure élargie en haut du buste : l'épaule recouvre la tête de manche
        wider = 0.065 if self.female else 0.035
        self.torso = Profile([(z, w + wider * max(0.0, 1 - abs(z - 4.17) / 0.28), f, b)
                              for z, w, f, b in self.torso.table], 2.35)

    def _arm_pose(self):
        self.arm = {}
        for side, prefix in ((-1, "Right"), (1, "Left")):
            x = side * 0.655
            sh, el, wr = V(x, 0.02, 4.08), V(x + side * 0.15, 0.04, 3.27), V(x + side * 0.24, -0.08, 2.54)
            self.arm[prefix] = (sh, el, wr, ((wr - el).normalized(), V(0, -1, 0), V(-side, 0, 0)))

    # ---------------- crâne commun : seul le bas du visage change

    def head_profile(self):
        jaw = self.s.get("jaw", 1.02)
        chin = self.s.get("chin", 1.0)
        rows = [(0.00, .075 * jaw * chin, .245 * chin, .00), (0.05, .150 * jaw * chin, .300 * chin, .07),
                (0.14, .225 * jaw, .305 * (1 + (chin - 1) * .4), .15), (0.25, .285 * jaw, .320, .24),
                (0.37, .325 * (1 + (jaw - 1) * .35), .325, .33), (0.50, .340, .320, .375),
                (0.62, .350, .335, .390), (0.75, .348, .322, .385), (0.86, .305, .265, .335),
                (0.94, .215, .175, .240), (0.985, .105, .080, .120)]
        return Profile([(4.55 + z * 0.92, w, f, b) for z, w, f, b in rows], 2.25)

    def build_eyes(self):
        h = self.p("Head")
        fem, s = self.female, self.s
        gap = s.get("eye_gap", 0.132)
        size = s.get("eye_size", 1.0)
        for side in (-1, 1):
            c = self.on_face(side * gap, 0.515, -0.008)
            rx = 0.070 * size
            rz = (0.044 if fem else 0.040) * size * s.get("eye_open", 1.0)
            slant = s.get("eye_slant", 0.0)
            h.ball("eye_white", c, (rx, 0.030, rz), 2)
            iris = c + V(-side * 0.004, -0.027, -0.001)
            h.path("iris", [iris, iris + V(0, -0.006, 0)], min(0.031 * size, rz * 0.8), 12)
            h.path("pupil", [iris + V(0, -0.006, 0), iris + V(0, -0.009, 0)], 0.015 * size, 8)
            h.ball("eye_white", iris + V(0.010, -0.010, 0.009), 0.005, 1)

            def lid(dz, bulge, out, radius, key, spread=1.12):
                pts, rr = [], []
                for i in range(9):
                    u = i / 8 * 2 - 1
                    arc = 1 - u * u
                    z = c.z + dz * arc + slant * u * side
                    pts.append(V(c.x + u * rx * spread, c.y - bulge * arc - out + 0.012 * u * u, z))
                    rr.append(radius * (0.35 + 0.65 * arc ** 0.5))
                h.path(key, pts, rr, 6)

            lid(rz * 1.22, 0.028, 0.004, 0.012, "skin")
            lid(rz * 0.96, 0.030, 0.012, 0.0075 if fem else 0.0055, "lash", 1.14 if fem else 1.05)
            lid(-rz * 1.05, 0.022, 0.004, 0.008, "skin_shade" if self.age >= 55 else "skin", 1.05)
            tilt, arch = s.get("brow", 0.0), s.get("arch", 1.0)
            thick = s.get("brow_w", 0.75 if fem else 1.05)
            pts, rr = [], []
            for u, lift, r in ((-0.95, 0.000, .007), (-0.4, 0.016, .013), (0.15, 0.025, .015),
                               (0.65, 0.021, .012), (1.05, 0.000, .005)):
                x = side * gap + u * side * 0.080
                pts.append(self.on_face(x, 0.515 + 0.098 + lift * 0.85 * arch + tilt * 0.014 * u, 0.008))
                rr.append(r * thick)
            h.path("brow", pts, rr, 6, 0.7, (0, 1, 0))

    def build_nose(self):
        h = self.p("Head")
        s = self.s
        k = s.get("nose", 0.86 if self.female else 1.05)
        wide = s.get("nose_w", 1.0)
        long = s.get("nose_len", 1.0)
        hook = s.get("nose_hook", 0.0)  # bosse sur l'arête ; négatif : retroussé
        stations = [(0.545, .018, .004), (0.50, .021, .020 + hook * .6), (0.455, .025, .043 + hook),
                    (0.41, .033, .068 + hook * .4), (0.375, .044, .082 - max(0, -hook) * .5),
                    (0.348, .046, .066), (0.332, .030, .020)]
        rings = []
        for rel, w, d in stations:
            rel = 0.545 - (0.545 - rel) * long
            w, d = w * k * wide, d * k
            z = self.hz(rel)
            ring = []
            for i in range(9):
                u = i / 8 * 2 - 1
                x = u * w * 1.35
                ring.append(V(x, self.face_y(x, z) + 0.008 - (d + 0.008) * max(0.0, 1 - abs(u) ** 1.8), z))
            rings.append(ring)
        h.loft("skin", rings, False, False, closed=False)
        drop = 0.545 - (0.545 - 0.362) * long + max(0, -hook) * .4
        for side in (-1, 1):
            h.ball("skin", self.on_face(side * 0.036 * k * wide, drop, 0.022 * k),
                   (0.026 * k * wide, 0.027 * k, 0.022 * k), 2)
            h.ball("mouth", self.on_face(side * 0.022 * k * wide, drop - 0.022, 0.027 * k), (0.011, 0.012, 0.005), 1)

    # ---------------- coiffures

    def build_hair(self, style):
        if style is None:
            return
        HAIR_BUILDERS[style](self)

    def back_bun(self, c, size, tie=True):
        h = self.p("Head")
        c = Vector(c)
        h.ball("hair", c, (size, size * 0.9, size * 0.9), 2)
        pts = [c + V(math.cos(a) * size * .86, size * .3, math.sin(a) * size * .76)
               for a in (i / 12 * math.tau for i in range(13))]
        h.path("hair_shade", pts, size * 0.15, 5)
        if tie:
            h.ball("accent", c + V(0, -size * .75, 0), size * 0.55, 1)

    def side_locks(self, low, radius=0.07, start=0.90):
        for side in (-1, 1):
            self.lock([self.on_face(side * .015, start, .035), self.on_face(side * .16, .835, .065),
                       self.on_face(side * .285, .67, .055), V(side * .36, -.14, self.hz(.42)),
                       V(side * .355, -.10, self.hz(low))], radius)

    def fringe(self, direction):
        for i, (r, drop, rad) in enumerate(((0.915, 0.0, .072), (0.87, 0.03, .058), (0.835, 0.06, .044))):
            self.lock([self.on_face(-direction * (.16 - i * .03), r, .035),
                       self.on_face(direction * (.03 + i * .04), r - .02 - drop * .4, .072 - i * .015),
                       self.on_face(direction * (.19 + i * .035), r - .07 - drop, .048),
                       V(direction * (.345 + i * .006), -.13 + i * .03, self.hz(.68 - drop * 1.6))], rad)

    def straight_fringe(self, rel=0.74):
        for i in range(6):
            x = -0.25 + i * 0.10
            self.lock([self.on_face(x * .6, .93, .03), self.on_face(x * .9, .85, .075),
                       self.on_face(x, rel + abs(x) * .05, .042)], 0.062, flat=0.45)

    def curls(self, count, offset, rmin, rmax, lo_style="short", extra_low=0.0):
        h = self.p("Head")
        for i in range(count):
            v = (i + 0.5) / count
            t = math.atan2(math.sin(i * 2.39996), math.cos(i * 2.39996))
            lo = self.hairline(lo_style, t) + 0.02 - (extra_low if abs(t) > 1.5 else 0)
            rel = lo + (0.96 - lo) * v
            q = self.head.pt(t, self.hz(max(rel, 0.12)), offset)
            q.z += self.hz(rel) - self.hz(max(rel, 0.12)) + 0.03 * v
            h.ball("hair" if i % 3 else "hair_shade", q, self.rng.uniform(rmin, rmax), 1)

    def spikes(self, count, length, rows=(0.88, 0.95, 0.99), spread=1.0, back=0.5):
        h = self.p("Head")
        for i in range(count):
            t = math.atan2(math.sin(i * 2.39996), math.cos(i * 2.39996)) * spread
            rel = rows[i % len(rows)] - self.rng.uniform(0, .05)
            base = self.head.pt(t, self.hz(rel), 0.03)
            out = (base - V(0, 0.05, self.hz(0.55))).normalized() + V(0, back, 0.2)
            h.path("hair", [base, base + out.normalized() * length * self.rng.uniform(.7, 1.2)], [0.065, 0.004], 7)

    def ridge(self, angle_x, rel_pts, radius, key="hair"):
        """Rangée collée au crâne, du front à la nuque."""
        pts = []
        for t, rel in rel_pts:
            q = self.head.pt(t, self.hz(rel), 0.025)
            pts.append(V(q.x * 0.35 + angle_x, q.y, q.z))
        self.p("Head").path(key, pts, radius, 6)

    def dreads(self, count, bottom, radius=0.042):
        h = self.p("Head")
        for i in range(count):
            t = 1.1 + (math.tau - 2.2) * i / (count - 1)
            t = math.atan2(math.sin(t), math.cos(t))
            top = self.head.pt(t, self.hz(0.88), 0.05)
            mid = self.head.pt(t, self.hz(0.60), 0.10)
            low = self.head.pt(t, self.hz(0.30), 0.12)
            end = V(low.x * 1.05, max(low.y, 0.05) + 0.04, bottom + self.rng.uniform(-.1, .1))
            h.path("hair" if i % 2 else "hair_shade", [top, mid, low, end], [radius, radius, radius * .9, radius * .6], 6)


def _hairs():
    def cap(m, style, vol, ridges=13, amp=0.28, **kw):
        m.scalp(style, vol, ridges, amp, **kw)

    def rase(m):
        cap(m, "crop", 0.006, 23, 0.1)

    def ras_haut(m):
        cap(m, "receding", 0.012, 19, 0.15)

    def couronne(m):
        def ring(u, v):
            t = 1.3 + (math.tau - 2.6) * u
            t = math.atan2(math.sin(t), math.cos(t))
            lo = min(0.54, m.hairline("short", t))
            return m.head.pt(t, m.hz(lo + (0.63 - lo) * v), 0.008 + 0.018 * math.sin(math.pi * v))

        m.p("Head").sheet("hair", ring, 24, 5, -0.01)

    def tonsure(m):
        def ring(u, v):
            t = -math.pi + math.tau * u
            lo = m.hairline("short", t)
            hi = max(lo + 0.03, 0.80 if abs(t) < 0.6 else 0.78)
            return m.head.pt(t, m.hz(lo + (hi - lo) * v), 0.012 + 0.045 * math.sin(math.pi * v))

        m.p("Head").sheet("hair", ring, 36, 5, -0.012)

    def court(m):
        cap(m, "short", 0.05, 11, 0.32, part=1.5, top_extra=0.025)
        m.fringe(1)

    def court_raie(m):
        cap(m, "short", 0.045, 15, 0.22, part=3.0, top_extra=0.02)
        m.fringe(-1)

    def brosse(m):
        cap(m, "crop", 0.04, 27, 0.45, top_extra=0.02)
        m.spikes(26, 0.09, (0.90, 0.95, 0.98), 0.9, 0.1)

    def arriere(m):
        cap(m, "swept", 0.055, 15, 0.3, part=2.5, top_extra=0.08)

    def plaque(m):
        cap(m, "swept", 0.026, 21, 0.2, part=0.4, top_extra=0.012)

    def meche(m):
        cap(m, "short", 0.04, 13, 0.3, top_extra=0.05)
        m.lock([m.on_face(-.12, .91, .04), m.on_face(.02, .93, .12), m.on_face(.20, .84, .09),
                m.on_face(.28, .70, .035)], 0.095)

    def ebouriffe(m):
        cap(m, "short", 0.05, 9, 0.4)
        m.spikes(34, 0.17, (0.78, 0.88, 0.97), 1.0, 0.55)
        m.fringe(1)

    def herisse(m):
        cap(m, "crop", 0.03, 17, 0.3)
        m.spikes(24, 0.19, (0.90, 0.95, 0.99), 0.8, -0.1)

    def crete(m):
        cap(m, "crop", 0.008, 23, 0.1)
        for i, (t, rel, ln) in enumerate(((0, .84, .10), (0, .91, .14), (0, .97, .15), (math.pi, .985, .15),
                                          (math.pi, .93, .14), (math.pi, .83, .12), (math.pi, .70, .10))):
            base = m.head.pt(t, m.hz(rel), 0.0)
            out = (base - V(0, 0.04, m.hz(0.5))).normalized()
            m.p("Head").path("hair", [base - out * .02, base + out * ln * .6, base + out * ln + V(0, .05, 0)],
                             [.085, .07, .008], 8, 0.5, (1, 0, 0))

    def bol(m):
        cap(m, "short", 0.065, 17, 0.14)
        m.straight_fringe(0.745)
        m.curtain(m.hz(0.38), 0.045, 0.008, 1.9)

    def boucles_courtes(m):
        cap(m, "short", 0.04, 9, 0.2)
        m.curls(30, 0.06, 0.07, 0.092)

    def boucles_rondes(m):
        cap(m, "short", 0.06, 9, 0.2)
        m.curls(32, 0.095, 0.095, 0.12)

    def boucles_longues(m):
        cap(m, "wavy", 0.05, 11, 0.25)
        m.curls(34, 0.085, 0.085, 0.115, "long", 0.14)

    def ondule_court(m):
        cap(m, "short", 0.065, 8, 0.5, part=4.0, top_extra=0.03)
        m.fringe(1)

    def mi_long(m):
        cap(m, "long", 0.05, 13, 0.28)
        m.curtain(4.38, 0.08, 0.016)
        m.side_locks(0.20)

    def long_lisse(m):
        cap(m, "long", 0.048, 15, 0.2)
        m.curtain(3.75, 0.06, 0.008)
        m.side_locks(0.10)

    def long_ondule(m):
        cap(m, "wavy", 0.055, 13, 0.3)
        m.curtain(3.85, 0.11, 0.034)
        m.side_locks(0.14, 0.078)

    def long_frange(m):
        cap(m, "long", 0.05, 15, 0.22)
        m.curtain(3.9, 0.075, 0.012)
        m.straight_fringe(0.74)

    def long_cote(m):
        cap(m, "long", 0.05, 13, 0.28)
        m.curtain(3.95, 0.07, 0.018)
        m.fringe(-1)
        m.lock([V(.30, -.08, m.hz(.75)), V(.40, -.17, m.hz(.42)), V(.36, -.24, 4.45), V(.30, -.36, 4.05)], 0.12)

    def long_homme(m):
        cap(m, "receding", 0.035, 13, 0.3)
        m.curtain(4.20, 0.08, 0.02)

    def carre(m):
        cap(m, "bob", 0.065, 13, 0.22)
        m.curtain(4.58, 0.10, 0.012, 2.0)
        m.fringe(1)

    def carre_frange(m):
        cap(m, "bob", 0.065, 17, 0.16)
        m.curtain(4.55, 0.085, 0.006, 2.0)
        m.straight_fringe(0.75)

    def chignon_haut(m):
        cap(m, "short", 0.042, 17, 0.28, part=2.0)
        m.side_locks(0.55, 0.055)
        m.back_bun((0, 0.30, m.hz(0.93)), 0.155)

    def chignon_bas(m):
        cap(m, "long", 0.045, 17, 0.25, part=2.0)
        m.side_locks(0.38, 0.065)
        m.back_bun((0, 0.40, m.hz(0.28)), 0.19)

    def deux_chignons(m):
        cap(m, "short", 0.045, 15, 0.26)
        m.straight_fringe(0.76)
        for side in (-1, 1):
            m.back_bun((side * 0.34, 0.24, m.hz(0.66)), 0.13, False)

    def chignon_homme(m):
        cap(m, "swept", 0.028, 19, 0.28)
        m.back_bun((0, 0.38, m.hz(0.74)), 0.11)

    def queue_haute(m):
        cap(m, "short", 0.045, 17, 0.28, part=2.0)
        m.side_locks(0.42, 0.05)
        h = m.p("Head")
        h.ball("accent", V(0, 0.40, m.hz(0.74)), (0.085, 0.07, 0.085), 1)
        h.path("hair", [V(0, .39, m.hz(.75)), V(0, .58, m.hz(.66)), V(.02, .61, m.hz(.34)), V(.05, .52, 4.38),
                        V(.03, .46, 4.12)], [.07, .135, .13, .09, .012], 10, 0.75, (0, 1, 0))

    def queue_basse(m):
        cap(m, "swept", 0.045, 15, 0.26, top_extra=0.025)
        h = m.p("Head")
        h.ball("accent", V(0, 0.37, m.hz(0.30)), (0.08, 0.07, 0.07), 1)
        h.path("hair", [V(0, .36, m.hz(.32)), V(0, .46, 4.62), V(0, .47, 4.36), V(0, .43, 4.12)],
               [.065, .10, .075, .01], 10, 0.75, (0, 1, 0))

    def couettes(m):
        cap(m, "short", 0.045, 15, 0.28)
        m.fringe(1)
        h = m.p("Head")
        for side in (-1, 1):
            h.ball("accent", V(side * .37, .17, m.hz(.52)), 0.075, 1)
            h.path("hair", [V(side * .37, .17, m.hz(.53)), V(side * .47, .18, m.hz(.43)),
                            V(side * .52, .16, m.hz(.24)), V(side * .50, .11, 4.55), V(side * .51, .06, 4.40),
                            V(side * .45, .02, 4.28)],
                   [.05, .10, .105, .09, .07, .012], 12)

    def tresse_cote(m):
        cap(m, "braid", 0.05, 13, 0.28)
        m.side_locks(0.38)
        m.braid("Head", (.18, .28, 4.78), (.55, .12, 4.40), (.34, -.40, 3.88), 0.115, 9)

    def tresse_dos(m):
        cap(m, "braid", 0.05, 13, 0.28)
        m.side_locks(0.45, 0.055)
        m.braid("Head", (0, .38, 4.80), (0, .62, 4.35), (0, .47, 3.75), 0.12, 9)

    def deux_tresses(m):
        cap(m, "braids", 0.05, 13, 0.28)
        m.side_locks(0.38)
        for side in (-1, 1):
            m.braid("Head", (side * .30, .14, 4.74), (side * .48, -.12, 4.40), (side * .30, -.40, 3.95), 0.088, 8)

    def couronne_tressee(m):
        cap(m, "short", 0.04, 13, 0.25)
        m.side_locks(0.50, 0.045)
        for i in range(22):
            t = i / 22 * math.tau
            q = m.head.pt(t, m.hz(0.83 + 0.03 * (1 - math.cos(t)) * 0.5), 0.055)
            m.p("Head").ball("hair" if i % 2 else "hair_shade", q, (0.062, 0.062, 0.052), 1)
        m.back_bun((0, 0.38, m.hz(0.34)), 0.14, False)

    def demi_attache(m):
        cap(m, "wavy", 0.05, 13, 0.28)
        m.curtain(3.95, 0.09, 0.022)
        m.side_locks(0.55, 0.05)
        m.back_bun((0, 0.42, m.hz(0.72)), 0.11)

    def locks_longues(m):
        cap(m, "short", 0.035, 23, 0.35)
        m.dreads(15, 4.12)

    def locks_courtes(m):
        cap(m, "short", 0.035, 23, 0.35)
        m.dreads(15, 4.65, 0.048)
        m.curls(12, 0.05, 0.06, 0.075)

    def nattes_collees(m):
        cap(m, "short", 0.008, 9, 0.1)
        for x in (-.24, -.12, 0, .12, .24):
            m.ridge(x, [(0, .81), (0, .91), (0, .975), (math.pi, .97), (math.pi, .80), (math.pi, .55),
                        (math.pi, .30)], 0.036)
        m.back_bun((0, 0.39, m.hz(0.22)), 0.12)

    return {k: v for k, v in locals().items() if k != "cap" and callable(v)}


HAIR_BUILDERS = _hairs()

HAIR_SEX = {
    "rase": "homme", "ras_haut": "homme", "couronne": "homme", "tonsure": "homme", "court": "tous",
    "court_raie": "homme", "brosse": "homme", "arriere": "tous", "plaque": "homme", "meche": "tous",
    "ebouriffe": "tous", "herisse": "homme", "crete": "tous", "bol": "tous", "boucles_courtes": "tous",
    "boucles_rondes": "tous", "boucles_longues": "femme", "ondule_court": "tous", "mi_long": "tous",
    "long_lisse": "femme", "long_ondule": "femme", "long_frange": "femme", "long_cote": "femme",
    "long_homme": "homme", "carre": "femme", "carre_frange": "femme", "chignon_haut": "femme",
    "chignon_bas": "femme", "deux_chignons": "femme", "chignon_homme": "homme", "queue_haute": "femme",
    "queue_basse": "tous", "couettes": "femme", "tresse_cote": "femme", "tresse_dos": "tous",
    "deux_tresses": "femme", "couronne_tressee": "femme", "demi_attache": "femme", "locks_longues": "tous",
    "locks_courtes": "tous", "nattes_collees": "tous",
}


def fit_under_hats(part, m):
    """Le dessus de toute coiffure reste dans le volume que les chapeaux recouvrent."""
    line, top = m.hz(0.80), m.hz(0.99) + 0.12
    for v in part.bm.verts:
        co = v.co
        if co.z <= line:
            continue
        r = math.hypot(co.x, (co.y - 0.04) / 1.05)
        limit = 0.455 - max(0.0, co.z - line - 0.12) * 0.35
        if r > limit:
            co.x *= limit / r
            co.y = 0.04 + (co.y - 0.04) * limit / r
        co.z = min(co.z, top)


# ---------------------------------------------------------------- barbes

def _beard(kind):
    return lambda m: m.build_beard(kind)


def _moustache(m, pts, thick):
    for side in (-1, 1):
        m.p("Head").path("hair", [m.on_face(side * x, r, o) for x, r, o in pts],
                         [thick * 0.8, thick, thick * 0.6, 0.004], 7, 0.7, (0, 1, 0))


def _tuft(m, pts, radii):
    m.p("Head").path("hair", pts, radii, 9, 0.6, (0, 1, 0))


def beard_guidon(m):
    _moustache(m, [(.006, .300, .03), (.075, .285, .032), (.150, .262, .025), (.19, .33, .012)], 0.027)


def beard_fine(m):
    _moustache(m, [(.006, .296, .024), (.045, .292, .024), (.085, .272, .018), (.112, .245, .01)], 0.012)


def beard_tombante(m):
    _moustache(m, [(.006, .300, .03), (.080, .285, .033), (.135, .205, .025), (.140, .06, .02)], 0.028)


def beard_mouche(m):
    m.p("Head").ball("hair", m.on_face(0, 0.165, 0.005), (0.034, 0.022, 0.045), 2)


def beard_bouc_pointu(m):
    beard_fine(m)
    _tuft(m, [m.on_face(0, .17, .0), m.on_face(0, .07, .03), V(0, -.35, 4.53), V(0, -.35, 4.42)],
          [.05, .095, .055, .006])


def beard_collier(m):
    pts = []
    for i in range(21):
        u = i / 20 * 2 - 1
        t = u * 1.5
        rel = 0.045 + 0.40 * abs(u) ** 2.4
        q = m.head.pt(t, m.hz(rel), 0.006)
        q.y += m.face_push(q.x, q.z)
        pts.append(q)
    m.p("Head").path("hair", pts, [0.016] + [0.042] * 19 + [0.016], 8, 0.55, (0, 1, 0))


def beard_favoris(m):
    for side in (-1, 1):
        pts = []
        for t, rel in ((1.35, .60), (1.28, .45), (1.15, .31), (0.88, .21), (0.55, .20)):
            q = m.head.pt(side * t, m.hz(rel), 0.012)
            pts.append(q)
        m.p("Head").path("hair", pts, [.025, .05, .062, .05, .008], 8, 0.45, (0, 1, 0))


def beard_fourchue(m):
    m.build_beard("full")
    for side in (-1, 1):
        _tuft(m, [V(side * .08, -.31, 4.57), V(side * .15, -.37, 4.40), V(side * .20, -.37, 4.18)],
              [.085, .068, .006])


def beard_tressee(m):
    m.build_beard("full")
    m.braid("Head", (0, -.33, 4.53), (0, -.43, 4.32), (0, -.42, 4.08), 0.082, 5)


BEARDS = {
    "naissante": _beard("stubble"), "moustache": _beard("mustache"), "guidon": beard_guidon,
    "fine": beard_fine, "tombante": beard_tombante, "mouche": beard_mouche, "bouc": _beard("goatee"),
    "bouc_pointu": beard_bouc_pointu, "collier": beard_collier, "favoris": beard_favoris,
    "courte": _beard("short"), "fournie": _beard("full"), "longue": _beard("long"),
    "fourchue": beard_fourchue, "tressee": beard_tressee,
}


# ---------------------------------------------------------------- visages

def F(ident, female, age, **kw):
    return (ident, female, age, kw)


FACES = [
    F("f_douce", True, "jeune", jaw=.97, nose=.80, eye_size=1.08, lips=1.15, smile=.7),
    F("f_vive", True, "jeune", jaw=.96, chin=1.05, nose=.82, nose_hook=-.014, eye_slant=.008, smile=.9, brow=.4),
    F("f_ronde", True, "jeune", jaw=1.06, chin=.92, nose=.84, nose_w=1.15, eye_size=1.04, lips=1.25, smile=.6),
    F("f_fiere", True, "jeune", jaw=.99, chin=1.06, nose=.90, nose_len=1.06, eye_open=.88, arch=1.5, smile=.1),
    F("f_reveuse", True, "jeune", jaw=.98, nose=.78, nose_w=.9, eye_size=1.1, eye_gap=.140, eye_slant=-.006,
      mouth_w=.088, lips=1.2, smile=.3),
    F("f_franche", True, "adulte", jaw=1.05, nose=.94, eye_gap=.136, brow_w=.95, mouth_w=.110, smile=.5),
    F("f_aquiline", True, "adulte", jaw=.99, chin=1.04, nose=.98, nose_hook=.018, nose_len=1.08, eye_open=.9,
      smile=.15, brow=-.3),
    F("f_large", True, "adulte", jaw=1.08, chin=.95, nose=.92, nose_w=1.3, lips=1.35, eye_size=.98, smile=.8),
    F("f_fine", True, "adulte", jaw=.95, nose=.80, nose_w=.85, eye_slant=.011, eye_open=.85, lips=.95,
      mouth_w=.090, smile=.2, brow_w=.6),
    F("f_severe", True, "adulte", jaw=1.01, nose=.95, eye_open=.82, brow=-1.0, arch=.6, lips=.8, smile=-.3),
    F("f_joviale", True, "adulte", jaw=1.07, chin=.96, nose=.90, nose_hook=-.008, mouth_w=.115, smile=1.1,
      arch=1.3, eye_size=.96),
    F("f_mure", True, "age", jaw=1.02, nose=.94, eye_open=.86, lips=.9, smile=.4),
    F("f_doyenne", True, "age", jaw=.98, chin=1.05, nose=1.02, nose_hook=.012, nose_len=1.08, eye_size=.92,
      lips=.7, smile=.55, brow_w=.6),
    F("f_ancienne", True, "age", jaw=1.05, chin=.93, nose=1.0, nose_w=1.18, eye_open=.78, lips=.72, smile=.7,
      eye_slant=-.007),
    F("h_jeune", False, "jeune", jaw=1.00, nose=.95, eye_size=1.04, brow_w=.9, smile=.5),
    F("h_carre", False, "jeune", jaw=1.09, chin=.98, nose=1.05, brow=-.5, eye_open=.9, smile=.15),
    F("h_maigre", False, "jeune", jaw=.95, chin=1.07, nose=1.0, nose_len=1.12, nose_w=.85, eye_gap=.126,
      smile=.4, brow=.3),
    F("h_rond", False, "jeune", jaw=1.08, chin=.92, nose=.92, nose_hook=-.012, eye_size=1.06, smile=.9),
    F("h_beau", False, "jeune", jaw=1.04, chin=1.04, nose=.98, eye_slant=.006, arch=1.2, smile=.35, lips=1.0),
    F("h_solide", False, "adulte", jaw=1.09, nose=1.15, nose_w=1.15, brow_w=1.3, brow=-.6, smile=.05),
    F("h_aigle", False, "adulte", jaw=1.00, chin=1.07, nose=1.18, nose_hook=.024, nose_len=1.1, eye_open=.86,
      brow=-.8, smile=-.1),
    F("h_bonhomme", False, "adulte", jaw=1.07, chin=.94, nose=1.22, nose_w=1.25, mouth_w=.120, smile=1.0,
      arch=1.3),
    F("h_calme", False, "adulte", jaw=1.02, nose=1.04, eye_open=.82, eye_slant=-.007, brow_w=.85, smile=.2),
    F("h_large", False, "adulte", jaw=1.08, nose=1.08, nose_w=1.4, lips=1.15, eye_gap=.140, smile=.55),
    F("h_ruse", False, "adulte", jaw=.97, chin=1.08, nose=1.05, eye_slant=.012, eye_open=.8, brow=.9,
      mouth_w=.115, smile=.8),
    F("h_buriné", False, "age", jaw=1.08, nose=1.2, nose_hook=.014, eye_open=.78, brow_w=1.35, brow=-.5, smile=0),
    F("h_sage", False, "age", jaw=1.00, nose=1.1, nose_len=1.1, eye_size=.93, arch=1.25, smile=.5),
    F("h_ancien", False, "age", jaw=1.03, chin=.92, nose=1.25, nose_w=1.2, eye_open=.75, eye_slant=-.008,
      lips=.65, smile=.6),
]
FACE_IDS = [(i.replace("é", "e"), f, a, kw) for i, f, a, kw in FACES]
AGES = {"jeune": 24, "adulte": 40, "age": 67}


def build_face(ident, female, age, kw):
    m = Module(ident, female, age=AGES[age], **kw)
    m.build_head()
    return m


# ---------------------------------------------------------------- coiffes

def _crown(m, key, levels, **kw):
    z = m.hz(0.80)
    m.dome(key, [(z + dz, r) for dz, r in levels], **kw)


TALL = [(-.02, .475), (.12, .47), (.27, .40), (.36, .26), (.38, .08)]


def hat_brim(m, key="hat", r=0.72, droop=0.06):
    z = m.hz(0.80)
    m.brim(key, z + 0.02, 0.40, r, droop, 0.025)
    _crown(m, key, TALL, wrinkle=0.012)
    _crown(m, "leather", [(.03, .488), (.11, .485)])


def hat_large(m):
    hat_brim(m, "hat", 0.86, 0.12)


def hat_straw(m):
    z = m.hz(0.80)
    m.brim("straw", z + 0.02, 0.40, 0.80, 0.05, 0.018, 0.03)
    _crown(m, "straw", TALL, wrinkle=0.02)
    _crown(m, "accent", [(.035, .49), (.10, .487)])


def hat_conical(m):
    z = m.hz(0.80)
    m.dome("straw", [(z - .04, .88), (z + .08, .66), (z + .22, .46), (z + .36, .24), (z + .50, .02)], wrinkle=0.012)
    m.brim("straw", z - 0.03, 0.40, 0.88, 0.01)
    _crown(m, "accent", [(.17, .515), (.23, .45)])


def hat_beret(m):
    _crown(m, "hat", [(-.04, .465), (.05, .54), (.17, .53), (.29, .39), (.36, .1)], lean=0.10, wrinkle=0.03)
    _crown(m, "leather", [(-.05, .478), (.02, .485)])


def hat_beret_feather(m):
    hat_beret(m)
    z = m.hz(0.80)
    quill = [V(.45, -.10, z + .08), V(.56, .08, z + .34), V(.52, .34, z + .52), V(.42, .58, z + .48)]
    m.p("Head").path("accent", quill, [.03, .095, .07, .006], 8, 0.25, (1, 0, 0))
    m.p("Head").path("linen", quill, [.014, .012, .008, .003], 5)


def hat_beanie(m):
    _crown(m, "hat", [(-.06, .475), (.10, .485), (.26, .40), (.36, .24), (.42, .06)], wrinkle=0.025)
    _crown(m, "accent", [(-.08, .49), (-.04, .505), (.05, .498), (.08, .48)])
    m.p("Head").ball("accent", V(0, .05, m.hz(.80) + .46), 0.11, 2)


def hat_fur(m):
    _crown(m, "leather", [(.05, .485), (.22, .48), (.35, .36), (.39, .1)])
    _crown(m, "hat", [(-.09, .49), (-.04, .555), (.10, .56), (.15, .49)], wrinkle=0.045, n=26)
    for side in (-1, 1):
        m.p("Head").path("hat", [V(side * .47, .08, m.hz(.74)), V(side * .46, .06, m.hz(.48)),
                                 V(side * .40, .02, m.hz(.28))], [.10, .105, .05], 9, 0.45, (1, 0, 0))


def hat_toque(m):
    _crown(m, "linen", [(-.02, .475), (.14, .47), (.18, .53), (.34, .56), (.47, .46), (.52, .2)],
           lean=0.08, wrinkle=0.06)
    _crown(m, "linen", [(-.03, .49), (.12, .488)])


def hat_noble(m):
    z = m.hz(0.80)
    m.brim("hat", z + 0.03, 0.40, 0.66, -0.07, 0.04)
    _crown(m, "hat", TALL, lean=-0.06)
    _crown(m, "gold", [(.03, .488), (.09, .486)])
    quill = [V(.44, -.10, z + .10), V(.58, .08, z + .36), V(.55, .34, z + .52), V(.45, .58, z + .48)]
    m.p("Head").path("accent", quill, [.03, .095, .07, .006], 8, 0.25, (1, 0, 0))


def hat_tall(m):
    z = m.hz(0.80)
    m.brim("hat", z + 0.02, 0.40, 0.62, 0.0)
    _crown(m, "hat", [(-.02, .475), (.20, .45), (.45, .44), (.60, .47), (.62, .2)])
    _crown(m, "accent", [(.03, .49), (.14, .475)])


def hat_pointed(m):
    z = m.hz(0.80)
    m.brim("hat", z + 0.02, 0.40, 0.76, 0.09, 0.03)
    _crown(m, "hat", [(-.02, .475), (.14, .45), (.36, .30), (.60, .18), (.82, .09), (.98, .015)], lean=0.28,
           wrinkle=0.025)
    _crown(m, "accent", [(.04, .488), (.11, .472)])


def hat_tricorn(m):
    _crown(m, "hat", TALL)
    z = m.hz(0.80)
    corners = [V(0, -.76, z + .08), V(.70, .38, z + .10), V(-.70, .38, z + .10)]
    for i in range(3):
        a, b = corners[i], corners[(i + 1) % 3]
        mid = (a + b) / 2
        mid = V(mid.x * 0.98, mid.y, z + .22)

        def fn(u, v, a=a, b=b, mid=mid):
            edge = a * (1 - u) ** 2 + mid * 2 * u * (1 - u) + b * u * u
            ang = math.atan2(edge.x, -(edge.y - .04))
            inner = V(math.sin(ang) * .45, .04 - math.cos(ang) * .47, z + .02)
            return inner.lerp(edge, v)

        m.p("Head").sheet("hat", fn, 14, 5, 0.025)
        m.p("Head").path("gold", [fn(j / 8, 1.0) for j in range(9)], 0.018, 5)


def _headring(m, key, rel, lift, offset, radius, n=28):
    pts = [m.head.pt(t, m.hz(rel + lift * (1 - math.cos(t)) * 0.5), offset)
           for t in (i / n * math.tau for i in range(n + 1))]
    m.p("Head").path(key, pts, radius, 6)
    return pts


def hat_circlet(m):
    pts = _headring(m, "gold", 0.80, 0.03, 0.105, 0.018)
    m.p("Head").ball("red", pts[0] + V(0, -.015, .01), (0.03, 0.018, 0.038), 2)


def hat_headband(m):
    pts = _headring(m, "accent", 0.805, -0.03, 0.095, 0.038)
    knot = pts[len(pts) // 2]
    for dx in (-1, 1):
        m.p("Head").path("accent", [knot, knot + V(dx * .08, .09, -.13), knot + V(dx * .12, .10, -.28)],
                         [.035, .045, .008], 6, 0.35, (0, 1, 0))


def hat_flowers(m):
    _headring(m, "green", 0.845, 0.01, 0.10, 0.022)
    for i in range(13):
        t = i / 13 * math.tau
        q = m.head.pt(t, m.hz(0.845 + 0.005 * (1 - math.cos(t))), 0.125)
        key = ("red", "linen", "accent")[i % 3]
        m.p("Head").ball(key, q, 0.052, 1)
        m.p("Head").ball("straw", q + (q - V(0, .04, q.z)).normalized() * .045, 0.02, 1)


def hat_hood(m):
    m.cowl("cloth", 0.90, 0.135, 0.02, 1.05)
    m.p("Head").path("cloth", [V(0, .40, m.hz(.75)), V(0, .57, m.hz(.55)), V(0, .52, m.hz(.2))],
                     [.12, .14, .02], 10, 0.8, (0, 1, 0))


def hat_fur_hood(m):
    m.cowl("leather", 0.90, 0.135, 0.02, 1.05)
    pts = []
    for i in range(25):
        u = i / 24 * 2 - 1
        t = u * 1.07
        rel = 0.915 - max(0.0, abs(u) - 0.45) / 0.55 * 0.86
        if abs(u) > 0.999:
            rel = 0.04
        pts.append(m.head.pt(t, m.hz(max(rel, .06)), 0.15))
    m.p("Head").path("linen", pts, 0.062, 8)


def hat_coif(m):
    m.cowl("linen", 0.86, 0.095, 0.20, 1.25)


def hat_scarf(m):
    m.cowl("accent", 0.865, 0.105, 0.28, 1.35)
    knot = V(0.05, 0.47, m.hz(0.33))
    m.p("Head").ball("accent", knot, (0.09, 0.07, 0.07), 2)
    for dx in (-1, 1):
        m.p("Head").path("accent", [knot, knot + V(dx * .12, .04, -.17), knot + V(dx * .17, .03, -.34)],
                         [.05, .065, .008], 7, 0.35, (0, 1, 0))


def hat_turban(m):
    m.cowl("hat", 0.80, 0.095, 0.42, 1.35)
    for k, (rel, lift, off) in enumerate(((0.82, 0.06, .12), (0.89, -0.05, .12), (0.93, 0.02, .09))):
        _headring(m, "hat" if k != 1 else "accent", rel, lift, off, 0.07, 20)
    m.p("Head").ball("gold", m.head.pt(0, m.hz(.86), .21), (0.05, 0.03, 0.065), 2)


def hat_veil(m):
    m.cowl("linen", 0.87, 0.10, 0.20, 1.2)

    def fn(u, v):
        t = math.pi + (u * 2 - 1) * 1.7
        z = m.hz(0.60) - v * 0.85
        q = m.head.pt(t, max(z, m.hz(.28)), 0.12 + 0.12 * v + 0.025 * math.sin(u * 30) * v)
        q.z = z
        if z < 4.5:
            q.y = max(q.y, 0.2 + (4.5 - z) * 0.6)
        return q

    m.p("Head").sheet("linen", fn, 20, 8, 0.02)
    _headring(m, "accent", 0.815, 0.0, 0.125, 0.028)


def hat_helmet(m):
    m.build_hat("helmet")


def hat_kettle(m):
    m.cowl("iron", 0.84, 0.085, 0.08, 1.2)
    z = m.hz(0.80)
    m.brim("steel", z + 0.04, 0.44, 0.70, 0.10)
    _crown(m, "steel", [(.02, .49), (.18, .46), (.32, .32), (.40, .12)])
    _crown(m, "iron", [(.04, .502), (.09, .50)])


def hat_leather_helmet(m):
    m.cowl("leather", 0.82, 0.10, 0.12, 1.25)
    _headring(m, "iron", 0.84, 0.0, 0.12, 0.028)
    m.p("Head").path("iron", [m.head.pt(0, m.hz(.84), .13), V(0, -.18, m.hz(1.0) + .13),
                              V(0, .10, m.hz(1.0) + .15), V(0, .40, m.hz(.90) + .08)], 0.028, 6)


def hat_miner(m):
    _crown(m, "leather", [(-.04, .475), (.14, .47), (.28, .39), (.36, .22), (.38, .05)])
    _crown(m, "iron", [(-.05, .49), (.04, .495)])
    c = V(0, -.51, m.hz(.80) + .13)
    p = m.p("Head")
    p.path("brass", [c + V(0, 0, -.07), c + V(0, 0, -.03)], 0.075, 8)
    p.path("flame", [c + V(0, 0, -.02), c + V(0, 0, .05), c + V(0, 0, .13)], [.035, .045, .003], 7)


# (constructeur, cache les cheveux, métiers)
HATS = {
    "feutre": (hat_brim, False, ["voyageur", "colporteur", "chasseur", "berger", "cartographe"]),
    "grand_bord": (hat_large, False, []),
    "paille": (hat_straw, False, ["jardinier", "berger", "pecheur", "porteur_eau", "vannier"]),
    "conique": (hat_conical, False, ["pecheur", "porteur_eau", "jardinier", "voyageur"]),
    "beret": (hat_beret, False, ["crieur", "ramoneur", "cordonnier", "tonnelier", "epicier", "quincaillier", "macon"]),
    "beret_plume": (hat_beret_feather, False, ["crieur", "conteur", "cartographe", "drapier"]),
    "bonnet_laine": (hat_beanie, False, []),
    "toque_fourrure": (hat_fur, False, ["fourreur", "chasseur", "veilleur", "voyageur"]),
    "toque_blanche": (hat_toque, False, ["boulanger", "aubergiste"]),
    "chapeau_noble": (hat_noble, False, ["intendant", "drapier", "epicier"]),
    "haut_de_forme": (hat_tall, False, ["fossoyeur", "intendant", "chandelier"]),
    "pointu": (hat_pointed, False, ["apothicaire", "conteur", "lanternier", "chandelier"]),
    "tricorne": (hat_tricorn, False, ["crieur", "cartographe", "colporteur"]),
    "diademe": (hat_circlet, False, []),
    "bandeau": (hat_headband, False, ["forgeron", "contremaitre", "charpentier", "potier", "lavandier"]),
    "couronne_fleurs": (hat_flowers, False, ["herboriste", "jardinier", "vannier"]),
    "capuche": (hat_hood, True, []),
    "capuche_fourrure": (hat_fur_hood, True, ["fourreur", "chasseur", "voyageur", "garde"]),
    "coiffe_lin": (hat_coif, True, []),
    "fichu": (hat_scarf, True, ["lavandier", "tisserand", "epicier", "vannier", "potier", "couturier", "poissonnier"]),
    "turban": (hat_turban, True, ["epicier", "apothicaire", "voyageur", "quincaillier", "porteur_eau"]),
    "voile": (hat_veil, True, ["guerisseur", "scribe"]),
    "casque": (hat_helmet, True, ["garde"]),
    "chapel_de_fer": (hat_kettle, True, ["garde"]),
    "casque_cuir": (hat_leather_helmet, True, ["garde", "chasseur", "contremaitre"]),
    "casque_mineur": (hat_miner, False, ["contremaitre", "forgeron", "macon"]),
}


# ---------------------------------------------------------------- tenues

def O(ident, sex, jobs, top, legs="cuir", **kw):
    return dict(id=ident, sex=sex, jobs=jobs.split(), top=top, legs_slot=legs, **kw)


OUTFITS = [
    # métiers du feu et du bâtiment
    O("forge_h", "homme", "forgeron", "tunic", apron_on="leather", sleeves="rolled"),
    O("forge_f", "femme", "forgeron", "tunic", apron_on="leather", sleeves="short", bracers=True),
    O("chantier_h", "homme", "macon charpentier contremaitre tonnelier", "vest", sleeves="rolled", bracers=True),
    O("chantier_f", "femme", "macon charpentier contremaitre tonnelier", "vest", "tissu1", sleeves="rolled",
      bracers=True),
    O("atelier_h", "homme", "charpentier cordonnier tonnelier potier forgeron", "tunic", "tissu2",
      apron_on="leather", sleeves="short", boot="mid"),
    O("atelier_f", "femme", "cordonnier potier vannier chandelier charpentier", "dress", apron_on="leather",
      sleeves="rolled", boot="mid"),
    O("contremaitre_manteau", "tous", "contremaitre macon", "doublet", cape_on="mid", gloves="leather"),
    # bouche et boutique
    O("fournil_h", "homme", "boulanger aubergiste chandelier", "tunic", "tissu2", apron_on="cloth",
      sleeves="rolled", boot="mid"),
    O("fournil_f", "femme", "boulanger aubergiste chandelier", "dress", apron_on="cloth", sleeves="rolled"),
    O("comptoir_h", "homme", "epicier quincaillier aubergiste poissonnier", "vest", apron_on="short", boot="mid"),
    O("comptoir_f", "femme", "epicier quincaillier aubergiste poissonnier", "dress", apron_on="short",
      sleeves="puff", white_sleeves=True),
    O("etal_h", "homme", "poissonnier porteur_eau potier", "tunic", apron_on="cloth", sleeves="short"),
    O("etal_f", "femme", "poissonnier porteur_eau lavandier", "dress", apron_on="cloth", sleeves="short", sash=True),
    O("marchand_riche_h", "homme", "drapier intendant epicier", "doublet", cape_on="mid", hem=1.7),
    O("marchand_riche_f", "femme", "drapier intendant epicier", "dress", sleeves="puff", white_sleeves=True,
      mantle=True, sash=True),
    # étoffes et soin
    O("tailleur_h", "homme", "couturier drapier tisserand cordonnier", "vest", "tissu1", scarf=True, boot="mid"),
    O("tailleur_f", "femme", "couturier drapier tisserand", "dress", sleeves="puff", white_sleeves=True,
      apron_on="short", boot="mid"),
    O("lavoir_h", "homme", "lavandier tisserand vannier", "tunic", "tissu2", sleeves="rolled", sash=True, boot="mid"),
    O("lavoir_f", "femme", "lavandier tisserand vannier couturier", "dress", apron_on="cloth", sleeves="rolled"),
    O("simples_h", "homme", "herboriste apothicaire guerisseur", "robe", sash=True, sleeves="rolled"),
    O("simples_f", "femme", "herboriste apothicaire guerisseur", "dress", mantle=True, apron_on="short"),
    O("soignant", "tous", "guerisseur apothicaire", "robe", mantle=True, sash=True),
    O("alchimie_f", "femme", "apothicaire herboriste", "robe", apron_on="short", bracers=True),
    # lettres et charges
    O("lettre_h", "homme", "scribe cartographe intendant", "doublet", hem=1.5, boot="mid"),
    O("lettre_f", "femme", "scribe cartographe intendant conteur", "robe", mantle=True, sash=True),
    O("erudit", "tous", "scribe cartographe conteur", "robe", mantle=True),
    O("conteur_h", "homme", "conteur crieur chandelier", "doublet", "tissu2", cape_on="mid", sash=True),
    O("crieur_f", "femme", "crieur conteur", "doublet", "tissu2", scarf=True),
    O("crieur_h", "homme", "crieur", "doublet", "tissu2", scarf=True, boot="mid"),
    # dehors
    O("berger_h", "homme", "berger jardinier palefrenier", "tunic", mantle=True),
    O("berger_f", "femme", "berger jardinier palefrenier", "dress", mantle=True, boot="mid"),
    O("potager_h", "homme", "jardinier vannier porteur_eau", "vest", "tissu1", sleeves="rolled", boot="mid"),
    O("potager_f", "femme", "jardinier vannier porteur_eau berger", "dress", apron_on="cloth", sleeves="rolled",
      boot="mid"),
    O("ecurie_f", "femme", "palefrenier voyageur", "vest", bracers=True, gloves="leather"),
    O("pecheur_h", "homme", "pecheur porteur_eau poissonnier", "tunic", "tissu2", sleeves="rolled", scarf=True),
    O("pecheur_f", "femme", "pecheur", "tunic", "tissu2", sleeves="rolled", scarf=True, bracers=True),
    O("chasse_h", "homme", "chasseur fourreur", "tunic", cape_on="mid", bracers=True, gloves="leather"),
    O("chasse_f", "femme", "chasseur fourreur", "tunic", cape_on="mid", bracers=True, gloves="leather"),
    O("peaux", "tous", "fourreur chasseur voyageur", "tunic", fur=True, bracers=True, gloves="leather", hem=1.6),
    O("route_h", "homme", "voyageur colporteur cartographe", "vest", scarf=True, bracers=True),
    O("route_f", "femme", "voyageur colporteur cartographe", "tunic", cape_on="mid", scarf=True),
    O("caravane", "tous", "voyageur colporteur epicier", "robe", sash=True, scarf=True, hem=0.9),
    # garde et nuit
    O("garde_h", "homme", "garde", "armor", gloves="leather"),
    O("garde_f", "femme", "garde", "armor", gloves="leather"),
    O("officier", "tous", "garde", "armor", cape_on="long", gloves="leather"),
    O("milice", "tous", "garde veilleur", "doublet", bracers=True, gloves="leather", hem=1.6),
    O("ronde_h", "homme", "veilleur lanternier fossoyeur", "robe", cape_on="mid"),
    O("ronde_f", "femme", "veilleur lanternier fossoyeur", "dress", cape_on="long", gloves="leather"),
    O("suie_h", "homme", "ramoneur lanternier fossoyeur", "tunic", "tissu2", scarf=True, gloves="leather"),
    O("suie_f", "femme", "ramoneur lanternier", "vest", "tissu1", scarf=True, gloves="leather"),
    O("cire_f", "femme", "chandelier lanternier", "dress", apron_on="cloth", sleeves="puff"),
    O("deuil", "tous", "fossoyeur", "robe", cape_on="long", gloves="leather"),
    # civils, du plus pauvre au plus noble, froid et chaud
    O("pauvre_h", "homme", "", "tunic", "tissu2", sleeves="short", boot="low", patches=True),
    O("pauvre_f", "femme", "", "dress", sleeves="short", boot="low", patches=True),
    O("simple_h", "homme", "", "tunic", boot="mid"),
    O("simple_f", "femme", "", "dress", boot="mid"),
    O("quotidien_h", "homme", "", "vest", "tissu1", sleeves="rolled"),
    O("quotidien_f", "femme", "", "dress", sash=True, white_sleeves=True),
    O("bourgeois_h", "homme", "", "doublet", "tissu2", boot="mid"),
    O("bourgeois_f", "femme", "", "dress", sleeves="puff", mantle=True),
    O("noble_h", "homme", "", "doublet", cape_on="long", hem=1.55, medal=True),
    O("noble_f", "femme", "", "dress", sleeves="puff", white_sleeves=True, cape_on="long", sash=True, medal=True),
    O("grand_froid_h", "homme", "", "robe", fur=True, cape_on="mid", gloves="leather", hem=0.9),
    O("grand_froid_f", "femme", "", "dress", fur=True, cape_on="long", gloves="leather"),
    O("desert_h", "homme", "", "robe", sash=True, sleeves="rolled", boot="low", scarf=True),
    O("desert_f", "femme", "", "dress", sash=True, sleeves="short", boot="low", scarf=True),
    O("ete", "tous", "", "tunic", "tissu2", sleeves="short", sash=True, boot="low"),
]


def fur_collar(m):
    u = m.p("UpperTorso")
    rng = random.Random(7)
    for ring, (z, wx, wy, r) in enumerate(((4.35, .29, .26, .14), (4.23, .52, .34, .16))):
        n = 11 + ring * 5
        for i in range(n):
            a = i / n * math.tau
            x, y = math.sin(a) * wx, 0.02 - math.cos(a) * wy
            u.ball("linen", V(x, y, z - 0.07 * max(0, math.cos(a)) * ring + rng.uniform(-.015, .015)),
                   (r, r, r * 0.65), 1)
    lt = m.p("LowerTorso")
    skirt = m.skirt or m.hips
    hem = skirt.zs[0]
    lt.path("linen", [skirt.pt(i / 24 * math.tau, hem + 0.03, 0.04) for i in range(25)], 0.065, 6)
    for prefix in ("Right", "Left"):
        _, el, wr, _ = m.arm[prefix]
        m.cuff(prefix + "LowerArm", "linen", el, wr, 0.90, 0.15, 0.12)


def patches(m):
    for part, prof, t, z in (("UpperTorso", m.torso, 0.55, 3.45), ("LowerTorso", m.skirt or m.hips, -0.55, 2.45),
                             ("UpperTorso", m.torso, 2.6, 3.8)):
        c = prof.pt(t, max(z, prof.zs[0]), 0.045)
        rot = Matrix.Rotation(t, 4, "Z") @ Matrix.Rotation(0.2, 4, "Y")
        m.p(part).box("accent", c, (0.22, 0.03, 0.19), rot)
        for dx in (-.09, 0, .09):
            m.p(part).box("leather", c + rot @ V(dx, -.025, .095), (0.014, 0.014, 0.06), rot)


def build_outfit(spec):
    female = spec["sex"] == "femme"
    kw = {k: v for k, v in spec.items() if k not in ("id", "sex", "jobs", "legs_slot", "fur", "patches", "medal")}
    m = Module(spec["id"], female, holds="RL", **kw)
    if spec["sex"] == "tous":
        # carrure intermédiaire
        m.torso = Profile([tuple((a + b) / 2 for a, b in zip(r, interp_row(Module("x", True).torso, r[0])))
                           for r in m.torso.table], 2.35)
        m.shoulder = 0.585
    if spec["top"] == "vest":
        # sans jupe, le bassin est resserré pour que le pantalon tombe droit
        m.hips = Profile([(z, w * (0.93 if z < 2.8 else 1.0), f * (0.94 if z < 2.8 else 1.0), b)
                          for z, w, f, b in m.hips.table], 2.35)
    m.build_torso()
    m.build_arms()
    m.build_legs()
    if spec.get("fur"):
        fur_collar(m)
    if spec.get("patches"):
        patches(m)
    if spec.get("medal"):
        npcs.medallion(m)
    return m


def interp_row(prof, z):
    return (z, *interp(prof.table, z))


# ---------------------------------------------------------------- accessoires

def envelope(ident, vertical=False):
    """Corps enveloppe : les accessoires posés dessus dépassent de toutes les tenues."""
    m = Module(ident)
    m.hips = Profile([(z, w + 0.075, f + 0.085, b + 0.075) for z, w, f, b in m.hips.table], 2.35)
    m.torso = Profile([(z, w + 0.01, f + (0.04 if 3.0 < z < 4.0 else 0.025), b + 0.025)
                       for z, w, f, b in m.torso.table], 2.35)
    m.skirt = None
    if vertical:
        base = m.grip
        # les hampes passent juste devant le coude
        m.grip = lambda prefix: base(prefix) + V(-0.03 if prefix == "Right" else 0.03, -0.15, 0)
    return m


def glasses(m):
    m.head = m.head_profile()
    m.build_glasses()


def necklace(m):
    u, t = m.p("UpperTorso"), m.torso
    pts = [t.front(x, z, 0.07) for x, z in ((-.24, 4.22), (-.17, 4.05), (-.08, 3.95), (0, 3.91), (.08, 3.95),
                                            (.17, 4.05), (.24, 4.22))]
    for i in range(len(pts) - 1):
        for k in (0.25, 0.75):
            u.ball("red", pts[i].lerp(pts[i + 1], k), 0.032, 1)
    u.ball("gold", t.front(0, 3.82, 0.085), (0.055, 0.03, 0.075), 2)


def water_skin(m):
    lt = m.p("LowerTorso")
    c = m.hips.pt(1.9, 2.50, 0.19)
    lt.ball("leather", c, (0.17, 0.15, 0.26), 2)
    lt.path("leather", [c + V(0, 0, .24), c + V(0, 0, .36)], [.075, .05], 8)
    lt.path("wood", [c + V(0, 0, .35), c + V(0, 0, .43)], 0.055, 8)
    lt.path("leather", [m.hips.pt(1.9, 3.0, .05), c + V(0, 0, .32)], 0.028, 5)


VERTICAL = {"spear", "staff", "crook", "lamp_pole", "boat_pole", "pitchfork", "shovel", "broom", "rod", "peel", "cane"}

# (id exporté, fonction de npcs.ITEMS ou locale, métiers)
ACCESSORIES = {
    "marteau": ("hammer", ["forgeron", "contremaitre", "cordonnier"]),
    "pinces": ("tongs", ["forgeron"]),
    "bourse": ("pouch", []),
    "sacoche": ("satchel", ["voyageur", "scribe", "cartographe", "colporteur", "guerisseur"]),
    "pelle_a_pain": ("peel", ["boulanger"]),
    "panier_pain": ("basket_bread", ["boulanger", "aubergiste", "epicier"]),
    "panier_fruits": ("basket_fruit", ["epicier", "jardinier", "vannier"]),
    "panier_herbes": ("basket_herbs", ["herboriste", "jardinier", "vannier", "guerisseur"]),
    "lance": ("spear", ["garde"]),
    "bouclier": ("shield", ["garde"]),
    "epee": ("sword", ["garde", "chasseur"]),
    "baton_cristal": ("staff", ["apothicaire", "conteur"]),
    "houlette": ("crook", ["berger", "herboriste", "conteur"]),
    "perche_lanterne": ("lamp_pole", ["veilleur", "lanternier"]),
    "perche": ("boat_pole", ["pecheur", "voyageur"]),
    "lanterne": ("lamp", ["veilleur", "lanternier", "fossoyeur", "chandelier", "colporteur"]),
    "livre": ("book", ["scribe", "intendant", "guerisseur", "conteur"]),
    "parchemin": ("scroll", ["scribe", "crieur", "cartographe"]),
    "etui_cartes": ("scroll_case", ["cartographe", "crieur", "scribe"]),
    "fioles": ("potions", ["apothicaire", "guerisseur"]),
    "herbes": ("herbs", ["herboriste", "guerisseur", "apothicaire"]),
    "fourche": ("pitchfork", ["palefrenier", "jardinier"]),
    "beche": ("shovel", ["fossoyeur", "jardinier", "macon"]),
    "balai": ("broom", ["ramoneur", "lavandier"]),
    "canne_a_peche": ("rod", ["pecheur"]),
    "poissons": ("fish", ["pecheur", "poissonnier"]),
    "maillet": ("mallet", ["tonnelier", "charpentier"]),
    "scie": ("saw", ["charpentier"]),
    "canne": ("cane", ["intendant", "drapier"]),
    "trousseau": ("keys", ["intendant", "aubergiste", "quincaillier"]),
    "medaillon": ("medallion", ["intendant", "drapier"]),
    "carquois": ("quiver", ["chasseur", "fourreur"]),
    "arc": ("bow", ["chasseur"]),
    "cisailles": ("shears", ["couturier", "drapier", "tisserand", "jardinier"]),
    "metre_ruban": ("tape", ["couturier", "drapier"]),
    "seau": ("bucket", ["porteur_eau", "lavandier", "palefrenier", "poissonnier"]),
    "cloche": ("bell", ["crieur"]),
    "chope": ("tankard", ["aubergiste", "tonnelier"]),
    "hotte": ("pack", ["colporteur", "voyageur", "quincaillier", "fourreur"]),
    "pioche": ("pickaxe", ["contremaitre", "macon"]),
    "lunettes": (glasses, ["scribe", "apothicaire", "cartographe", "intendant", "couturier"]),
    "collier": (necklace, []),
    "gourde": (water_skin, []),
    "besace_droite": ("pouch_right", []),
}


def build_accessory(ident, source):
    m = envelope(ident, source in VERTICAL)
    (npcs.ITEMS[source] if isinstance(source, str) else source)(m)
    return m


JOBS = ["boulanger", "lavandier", "charpentier", "potier", "berger", "pecheur", "scribe", "tisserand",
        "porteur_eau", "lanternier", "macon", "conteur", "palefrenier", "cordonnier", "jardinier", "veilleur",
        "tonnelier", "ramoneur", "vannier", "couturier", "fossoyeur", "crieur", "epicier", "herboriste",
        "quincaillier", "apothicaire", "fourreur", "drapier", "poissonnier", "colporteur", "aubergiste",
        "chandelier", "garde", "chasseur", "intendant", "guerisseur", "cartographe", "contremaitre", "forgeron",
        "voyageur"]


# ---------------------------------------------------------------- objets Blender

def head_transform(part):
    """Même agrandissement de tête que les personnages complets."""
    neck = V(0, 0.02, 4.50)
    bmesh.ops.transform(part.bm, verts=part.bm.verts,
                        matrix=Matrix.Translation(neck + V(0, 0, -0.075)) @ Matrix.Scale(1.07, 4)
                        @ Matrix.Translation(-neck))


def tri_count(mesh):
    mesh.calc_loop_triangles()
    return len(mesh.loop_triangles)


def realise(category, ident, module):
    """Maillages de la pièce : un objet par (partie R15, slot), dans le repère commun."""
    legs_slot = None
    if category == "outfits":
        legs_slot = next(o["legs_slot"] for o in OUTFITS if o["id"] == ident)
    wanted = {}
    for name in PARTS:
        part = module.parts[name]
        if not part.bm.faces:
            part.bm.free()
            continue
        if name == "Head":
            head_transform(part)
        bm = part.bm
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.normal_update()
        for e in bm.edges:
            if len(e.link_faces) == 2 and e.calc_face_angle(0.0) > math.radians(55):
                e.smooth = False
        bmesh.ops.triangulate(bm, faces=bm.faces)
        mesh = bpy.data.meshes.new("tmp")
        bm.to_mesh(mesh)
        bm.free()
        for _ in part.slots:
            mesh.materials.append(None)
        obj = bpy.data.objects.new("tmp", mesh)
        bpy.context.scene.collection.objects.link(obj)
        wanted[name] = (obj, part.slots)

    # simplification jusqu'au budget de la catégorie
    budget = BUDGET[category]
    count = {n: tri_count(o.data) for n, (o, _) in wanted.items()}
    for _ in range(4):
        total = sum(count.values())
        if total <= budget:
            break
        weight = {n: (0.65 if n.endswith("Hand") else 1.0) for n in count}
        cut = (total - budget * 0.985) / sum(count[n] * weight[n] for n in count)
        for name, (obj, _) in wanted.items():
            mod = obj.modifiers.new("budget", "DECIMATE")
            mod.ratio = max(0.1, 1 - cut * weight[name])
            graph = bpy.context.evaluated_depsgraph_get()
            mesh = bpy.data.meshes.new_from_object(obj.evaluated_get(graph))
            old = obj.data
            obj.modifiers.clear()
            obj.data = mesh
            bpy.data.meshes.remove(old)
            count[name] = tri_count(mesh)

    objects, total = [], 0
    for name, (obj, slots) in wanted.items():
        groups = {}
        for index, key in enumerate(slots):
            slot = (legs_slot or "cuir") if key == "legs" else SLOT_OF[key]
            groups.setdefault(slot, set()).add(index)
        for slot, indices in groups.items():
            bm = bmesh.new()
            bm.from_mesh(obj.data)
            bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index not in indices], context="FACES")
            if not bm.faces:
                bm.free()
                continue
            for f in bm.faces:
                f.material_index = 0
            mesh = bpy.data.meshes.new(f"{ident}__{name}__{slot}")
            bm.to_mesh(mesh)
            bm.free()
            mesh.materials.clear()
            mesh.materials.append(slot_material(slot, DEFAULT_COLORS[slot]))
            new = bpy.data.objects.new(f"{ident}__{name}__{slot}", mesh)
            bpy.context.scene.collection.objects.link(new)
            assert new.name == f"{ident}__{name}__{slot}", new.name
            objects.append((name, slot, new))
            total += tri_count(mesh)
        old = obj.data
        bpy.data.objects.remove(obj)
        bpy.data.meshes.remove(old)
    assert objects, ident
    return objects, total


MATERIALS = {}
MATERIAL_KIND = {"peau": "skin", "peau_ombre": "skin", "levres": "lips", "blanc": "eye_white", "yeux": "iris",
                 "pupille": "pupil", "cheveux": "hair", "cuir": "leather", "metal": "steel", "flamme": "flame"}


def slot_material(slot, rgb):
    key = (slot, tuple(rgb))
    if key not in MATERIALS:
        MATERIALS[key] = npcs.make_material(f"{slot}_{rgb[0]:02x}{rgb[1]:02x}{rgb[2]:02x}",
                                            MATERIAL_KIND.get(slot, slot), rgb)
    return MATERIALS[key]


DEFAULT_COLORS = slot_colors(SKINS[2], HAIR_COLORS[3], EYE_COLORS[0], FABRICS[1])


def build_catalog():
    catalog = {}

    def add(category, ident, module):
        objects, tris = realise(category, ident, module)
        catalog.setdefault(category, {})[ident] = {"objects": objects, "tris": tris}

    for ident, female, age, kw in FACE_IDS:
        add("faces", ident, build_face(ident, female, age, kw))
    for ident in HAIR_SEX:
        m = Module(hair_id(ident))
        m.head = m.head_profile()
        HAIR_BUILDERS[ident](m)
        fit_under_hats(m.p("Head"), m)
        add("hairs", hair_id(ident), m)
    for ident, builder in BEARDS.items():
        m = Module("barbe_" + ident)
        m.head = m.head_profile()
        builder(m)
        add("beards", "barbe_" + ident, m)
    for spec in OUTFITS:
        add("outfits", spec["id"], build_outfit(spec))
    for ident, (builder, _, _) in HATS.items():
        m = Module("coiffe_" + ident)
        m.head = m.head_profile()
        builder(m)
        add("hats", "coiffe_" + ident, m)
    for ident, (source, _) in ACCESSORIES.items():
        add("accessories", "acc_" + ident, build_accessory("acc_" + ident, source))
    return catalog


def hair_id(name):
    return "cheveux_" + name


def export_catalog(catalog):
    os.makedirs(OUT, exist_ok=True)
    for category, pieces in catalog.items():
        bpy.ops.object.select_all(action="DESELECT")
        for piece in pieces.values():
            for _, _, obj in piece["objects"]:
                obj.select_set(True)
        bpy.context.view_layer.update()
        bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, category + ".glb"), export_format="GLB",
                                  use_selection=True)


# ---------------------------------------------------------------- données

def lua(value):
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, str):
        return json.dumps(value, ensure_ascii=False)
    if isinstance(value, (int, float)):
        return ("%g" % value)
    if isinstance(value, dict):
        inner = ", ".join(f"{k} = {lua(v)}" for k, v in value.items())
        return "{ " + inner + " }" if inner else "{}"
    inner = ", ".join(lua(v) for v in value)
    return "{ " + inner + " }" if inner else "{}"


def tables():
    return {
        "builds": [dict(id=i, width=w, depth=d, height=h) for i, w, d, h in BUILDS],
        "skins": [list(c) for c in SKINS],
        "hairColors": [list(c) for c in HAIR_COLORS],
        "eyeColors": [list(c) for c in EYE_COLORS],
        "fabrics": [dict(id=i, tissu1=list(a), tissu2=list(b), cuir=list(c)) for i, a, b, c in FABRICS],
        "faces": [dict(id=i, sex="femme" if f else "homme", age=a) for i, f, a, _ in FACE_IDS],
        "hairs": [dict(id=hair_id(i), sex=s) for i, s in HAIR_SEX.items()],
        "beards": [dict(id="barbe_" + i) for i in BEARDS],
        "outfits": [dict(id=o["id"], sex=o["sex"], jobs=o["jobs"]) for o in OUTFITS],
        "hats": [dict(id="coiffe_" + i, jobs=j, hidesHair=hides) for i, (_, hides, j) in HATS.items()],
        "accessories": [dict(id="acc_" + i, jobs=j) for i, (_, j) in ACCESSORIES.items()],
    }


def check_data(data):
    for job in JOBS:
        for sex in ("femme", "homme"):
            assert any(job in o["jobs"] and o["sex"] in (sex, "tous") for o in data["outfits"]), (job, sex)
    for key in ("outfits", "hats", "accessories"):
        for entry in data[key]:
            unknown = set(entry["jobs"]) - set(JOBS)
            assert not unknown, (entry["id"], unknown)
    ids = [e["id"] for k in ("faces", "hairs", "beards", "outfits", "hats", "accessories") for e in data[k]]
    assert len(ids) == len(set(ids)), "identifiants en double"


def write_lua(data):
    header = []
    with open(LUA, encoding="utf-8") as f:
        for line in f:
            if line.startswith("return"):
                break
            header.append(line)
    header = [h.replace("art/blender/npcs.py", "art/blender/npc_modules.py") for h in header]
    lines = ["return {"]
    for key, entries in data.items():
        lines.append(f"\t{key} = {{")
        for entry in entries:
            lines.append(f"\t\t{lua(entry)},")
        lines.append("\t},")
    lines.append("}")
    with open(LUA, "w", encoding="utf-8", newline="\n") as f:
        f.write("".join(header) + "\n".join(lines) + "\n")
    stylua = shutil.which("stylua") or shutil.which("stylua", path=os.path.expanduser("~/.rokit/bin"))
    if stylua:
        subprocess.run([stylua, LUA], check=False, cwd=os.path.join(ROOT, ".."))


# ---------------------------------------------------------------- assemblage et rendus

def population(data, count, seed=2027):
    rng = random.Random(seed)
    people, seen = [], set()
    jobs = JOBS[:]
    rng.shuffle(jobs)
    outfit_uses = {}
    while len(people) < count:
        i = len(people)
        sex = "femme" if i % 2 else "homme"
        job = jobs[i % len(jobs)] if i % 4 != 3 else None  # un quart de civils
        face = rng.choice([f for f in data["faces"] if f["sex"] == sex])
        fits = [o for o in data["outfits"] if o["sex"] in (sex, "tous")
                and (job in o["jobs"] if job else not o["jobs"])]
        outfit = min(rng.sample(fits, len(fits)), key=lambda o: outfit_uses.get(o["id"], 0))
        hair = rng.choice([h for h in data["hairs"] if h["sex"] in (sex, "tous")])
        beard = rng.choice(data["beards"]) if sex == "homme" and rng.random() < 0.55 else None
        hats = [h for h in data["hats"] if (job in h["jobs"] if job else not h["jobs"])]
        hat = rng.choice(hats) if hats and rng.random() < 0.55 else None
        items = [a for a in data["accessories"] if (job in a["jobs"] if job else not a["jobs"])]
        accessory = rng.choice(items) if items and rng.random() < 0.85 else None
        old = face["age"] == "age"
        color = rng.choice(range(10, 14) if old else range(0, 10))
        person = dict(face=face["id"], hair=hair["id"], beard=beard and beard["id"], outfit=outfit["id"],
                      hat=hat and hat["id"], hides=bool(hat and hat["hidesHair"]),
                      accessory=accessory and accessory["id"], skin=rng.randrange(len(SKINS)), color=color,
                      eyes=rng.randrange(len(EYE_COLORS)), fabric=rng.randrange(len(FABRICS)),
                      build=rng.randrange(len(BUILDS)), job=job or "habitant")
        key = (person["face"], person["hair"], person["outfit"])
        if key in seen:
            continue
        seen.add(key)
        outfit_uses[outfit["id"]] = outfit_uses.get(outfit["id"], 0) + 1
        people.append(person)
    return people


def assemble(catalog, person, location, scale=1.0, turn=14, head_only=False):
    colors = slot_colors(SKINS[person["skin"]], HAIR_COLORS[person["color"]], EYE_COLORS[person["eyes"]],
                         FABRICS[person["fabric"]])
    build = BUILDS[person["build"]]
    root = bpy.data.objects.new("pnj", None)
    bpy.context.scene.collection.objects.link(root)
    root.location = location
    root.rotation_euler = (0, 0, math.radians(turn))
    root.scale = (build[1] * scale, build[2] * scale, build[3] * scale)
    chosen = [("faces", person["face"])]
    if person.get("hair") and not person.get("hides"):
        chosen.append(("hairs", person["hair"]))
    for category, key in (("beards", "beard"), ("outfits", "outfit"), ("hats", "hat"), ("accessories", "accessory")):
        if person.get(key):
            chosen.append((category, person[key]))
    total = 0
    for category, ident in chosen:
        piece = catalog[category][ident]
        total += piece["tris"]
        for part, slot, obj in piece["objects"]:
            if head_only and part != "Head":
                continue
            dup = obj.copy()
            dup.data = obj.data.copy()
            dup.data.materials[0] = slot_material(slot, colors[slot])
            dup.parent = root
            bpy.context.scene.collection.objects.link(dup)
    return root, total


def hide_catalog(catalog):
    for pieces in catalog.values():
        for piece in pieces.values():
            for _, _, obj in piece["objects"]:
                obj.hide_render = True
                obj.hide_viewport = True


def clear_scene(keep):
    for obj in list(bpy.context.scene.collection.objects):
        if obj.name not in keep:
            bpy.data.objects.remove(obj)


def shown(root):
    for child in root.children:
        child.hide_render = False
        child.hide_viewport = False


def render_population(catalog, people, path):
    cols, cell_x, cell_z = 12, 3.0, 7.4
    rows = math.ceil(len(people) / cols)
    totals = []
    for i, person in enumerate(people):
        x, z = (i % cols) * cell_x, (rows - 1 - i // cols) * cell_z
        root, total = assemble(catalog, person, (x, 0, z), turn=(-14, 6, 18)[i % 3])
        shown(root)
        totals.append(total)
        npcs.pedestal(x, z, 0.95)
        npcs.label(person["job"], (x, -1.2, z - 0.6), 0.34, (190, 192, 200))
    npcs.shoot(path, ((cols - 1) * cell_x / 2, 0, (rows - 1) * cell_z / 2 + 2.75), cols * cell_x + 0.4,
               rows * cell_z + 0.2, 2600, 3.0)
    return totals


def render_modules(catalog, data, path):
    """Tous les visages (nus) puis toutes les coiffures, en portraits."""
    cols, cell_x, cell_z, k = 10, 2.5, 3.5, 1.7
    entries = []
    for i, face in enumerate(data["faces"]):
        young = face["age"] != "age"
        entries.append((face["id"], dict(face=face["id"], hair=None, skin=(i * 5) % 12,
                                         color=(i * 3) % 10 if young else 11 + i % 3, eyes=i % 8)))
    faces_rows = math.ceil(len(entries) / cols)
    hairs = []
    for i, hair in enumerate(data["hairs"]):
        female = hair["sex"] == "femme" or (hair["sex"] == "tous" and i % 2)
        pool = [f for f in data["faces"] if f["sex"] == ("femme" if female else "homme")]
        hairs.append((hair["id"].replace("cheveux_", ""),
                      dict(face=pool[(i * 3) % len(pool)]["id"], hair=hair["id"], skin=(i * 7) % 12,
                           color=(i * 3 + 1) % 14, eyes=i % 8)))
    rows = faces_rows + math.ceil(len(hairs) / cols)
    for block, start in ((entries, 0), (hairs, faces_rows)):
        for i, (name, person) in enumerate(block):
            row, col = start + i // cols, i % cols
            x, z = col * cell_x, (rows - 1 - row) * cell_z
            person.update(fabric=(i * 5) % len(FABRICS), build=0)
            # le centre de la tête (z ≈ 5,0) est ramené au milieu de la case
            root, _ = assemble(catalog, person, (x, 0, z - 5.0 * k + 1.9), k, 16, head_only=True)
            shown(root)
            npcs.label(name, (x, -1.2, z - 0.05), 0.24)
    npcs.shoot(path, ((cols - 1) * cell_x / 2, 0, (rows - 1) * cell_z / 2 + 1.35), cols * cell_x + 0.3,
               rows * cell_z + 0.35, 2000, 0.0)


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    reset()
    data = tables()
    check_data(data)
    catalog = build_catalog()
    export_catalog(catalog)
    write_lua(data)
    def biggest(category):
        return max(p["tris"] for p in catalog[category].values())

    worst = (biggest("faces") + biggest("hairs") + biggest("beards") + biggest("outfits") + biggest("hats")
             + 2 * biggest("accessories"))
    for category, pieces in catalog.items():
        print("PIECES", category, len(pieces), "max", biggest(category))
    print("PIRE PERSONNAGE (tout cumulé, 2 accessoires)", worst)
    assert worst <= CHARACTER_MAX
    manifest = {
        "slots_fixes": {k: list(v) for k, v in FIXED.items()},
        "slots_derives_de_la_peau": ["peau_ombre", "levres", "bouche"],
        "pivots": {name: [round(v, 3) for v in p] for name, p in Module("p").pivots().items()},
        "pieces": {c: {i: {"tris": p["tris"], "objects": [o.name for _, _, o in p["objects"]]}
                       for i, p in pieces.items()} for c, pieces in catalog.items()},
    }
    with open(os.path.join(EXPORT, "pnj_modules.json"), "w", encoding="utf-8") as f:
        json.dump(manifest, f, indent=1, ensure_ascii=False)
    if "--no-render" in args:
        return
    hide_catalog(catalog)
    keep = {o.name for o in bpy.context.scene.collection.objects}
    npcs.stage()
    keep |= {o.name for o in bpy.context.scene.collection.objects}
    os.makedirs(PREVIEW, exist_ok=True)
    if "--population-only" not in args:
        render_modules(catalog, data, os.path.join(PREVIEW, "pnj_modules.png"))
    if "--modules-only" in args:
        return
    clear_scene(keep)
    totals = render_population(catalog, population(data, 60), os.path.join(PREVIEW, "pnj_population.png"))
    print("POPULATION triangles", min(totals), "-", max(totals))
    assert max(totals) <= CHARACTER_MAX


if __name__ == "__main__":
    main()
