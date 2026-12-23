"""Outils de la passe premium Brechemoulin (agent maisons_moulin).

On modélise directement en repère ROBLOX LOCAL : x droite, y haut, z vers l'arrière, façade = -Z, origine au sol au centre.
Conversion vers Blender (Z haut, façade -Y) : (x, y, z) -> (-x, z, y). C'est une rotation propre (déterminant +1),
vérifiée sur un modèle déjà envoyé (sylvestres_escalier) : x_roblox = -x_blender, z_roblox = y_blender.
Une pièce par matière (slot) : Wall, Stone, Roof, Wood, Iron, Glass, Glow, Cloth.
"""
import json
import math
import os
import sys

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from common import Builder, material, reset  # noqa: E402

ART = os.path.dirname(HERE)
EXPORT = os.path.join(ART, "export", "premium", "maisons_moulin")
PREVIEW = os.path.join(ART, "preview", "premium", "maisons_moulin")

PAL = {  # couleurs par défaut des slots (l'installeur les remplace par palette)
    "Wall": (222, 206, 176), "Stone": (160, 150, 134), "Roof": (84, 88, 98), "Wood": (96, 66, 44),
    "Iron": (52, 54, 60), "Trim": (218, 208, 186), "Brick": (156, 84, 62), "Shut": (96, 66, 44), "Door": (96, 66, 44), "Moss": (98, 122, 70), "RoofB": (70, 72, 84), "Glass": (255, 206, 128), "Glow": (255, 140, 52), "Cloth": (230, 218, 190),
    "WoodD": (70, 48, 32), "StoneD": (126, 118, 106), "Water": (96, 150, 176), "Ivy": (70, 112, 58), "Hay": (214, 184, 98),
}
AX = {"px": (1, 0, 0), "nx": (-1, 0, 0), "py": (0, 1, 0), "ny": (0, -1, 0), "pz": (0, 0, 1), "nz": (0, 0, -1)}


def sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def add(a, b):
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def mul(a, k):
    return (a[0] * k, a[1] * k, a[2] * k)


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


class G:
    """Géométrie d'un modèle : faces par slot, repère Roblox local, miroir et rotation de yaw optionnels."""

    def __init__(self, name):
        self.name = name
        self.faces = {}  # slot -> [(pts, rgb)]
        self.mirror = False
        self.yaw = 0.0
        self.off = (0.0, 0.0, 0.0)
        self.under = True  # sous-faces des toits (inutiles pour la famille campagne)
        self.edge_slot = None  # matière des chants de pignon (planche de rive)
        self.fascia = None     # matière de la planche d'égout
        self.colors = {}

    class _At:
        def __init__(self, g, off, yaw):
            self.g, self.off, self.yaw = g, off, yaw

        def __enter__(self):
            self.saved = (self.g.off, self.g.yaw)
            self.g.off = add(self.g.off, self.off)
            self.g.yaw = self.g.yaw + self.yaw
            return self.g

        def __exit__(self, *a):
            self.g.off, self.g.yaw = self.saved

    def at(self, dx=0.0, dy=0.0, dz=0.0, yaw_deg=0.0):
        """Contexte : tout ce qui est dessiné dedans est décalé (dx,dy,dz) puis tourné de yaw (autour de Y, avant décalage)."""
        return G._At(self, (dx, dy, dz), math.radians(yaw_deg))

    # --- transformation courante -------------------------------------------------
    def T(self, p):
        x, y, z = p
        if self.yaw:
            c, s = math.cos(self.yaw), math.sin(self.yaw)
            x, z = x * c + z * s, -x * s + z * c
        x, y, z = x + self.off[0], y + self.off[1], z + self.off[2]
        if self.mirror:
            x = -x
        return (x, y, z)

    def Tdir(self, d):
        x, y, z = d
        if self.yaw:
            c, s = math.cos(self.yaw), math.sin(self.yaw)
            x, z = x * c + z * s, -x * s + z * c
        if self.mirror:
            x = -x
        return (x, y, z)

    # --- primitives --------------------------------------------------------------
    def quad(self, slot, pts, out):
        """Quadrilatère ou triangle ; `out` = direction extérieure souhaitée (le sens est corrigé tout seul)."""
        pts = [self.T(p) for p in pts]
        ded = []
        for q in pts:  # points confondus (pyramide, cône) : on les fusionne
            if not ded or sum((q[k] - ded[-1][k]) ** 2 for k in range(3)) > 1e-8:
                ded.append(q)
        if len(ded) > 1 and sum((ded[0][k] - ded[-1][k]) ** 2 for k in range(3)) <= 1e-8:
            ded.pop()
        pts = ded
        if len(pts) < 3:
            return
        o = self.Tdir(out)
        n = cross(sub(pts[1], pts[0]), sub(pts[2], pts[0]))
        if dot(n, n) < 1e-9:
            return  # face dégénérée
        if dot(n, o) < 0:
            pts = pts[::-1]
        self.faces.setdefault(slot, []).append(pts)

    def quad2(self, slot, pts, out):
        """Quadrilatère visible des deux côtés (auvent, toit plat)."""
        self.quad(slot, pts, out)
        self.quad(slot, pts[::-1], (-out[0], -out[1], -out[2]))

    def obox(self, slot, c, size, axes=None, skip=()):
        """Boîte orientée. axes = (ax, ay, az) vecteurs unitaires ; skip = faces à omettre (px, nx, py, ny, pz, nz)."""
        ax, ay, az = axes or ((1, 0, 0), (0, 1, 0), (0, 0, 1))
        hx, hy, hz = size[0] / 2, size[1] / 2, size[2] / 2
        if "ny" in skip and size[0] * size[2] >= 1.2:
            skip = tuple(k for k in skip if k != "ny")  # posée au sol : on ferme le dessous, Roblox ne dessine pas l'envers des faces

        def pt(i, j, k):
            return add(add(add(c, mul(ax, i * hx)), mul(ay, j * hy)), mul(az, k * hz))

        faces = {
            "px": ([(1, -1, -1), (1, -1, 1), (1, 1, 1), (1, 1, -1)], ax),
            "nx": ([(-1, -1, -1), (-1, -1, 1), (-1, 1, 1), (-1, 1, -1)], mul(ax, -1)),
            "py": ([(-1, 1, -1), (1, 1, -1), (1, 1, 1), (-1, 1, 1)], ay),
            "ny": ([(-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1)], mul(ay, -1)),
            "pz": ([(-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)], az),
            "nz": ([(-1, -1, -1), (1, -1, -1), (1, 1, -1), (-1, 1, -1)], mul(az, -1)),
        }
        for name, (corners, normal) in faces.items():
            if name in skip:
                continue
            self.quad(slot, [pt(*k) for k in corners], normal)

    def box(self, slot, c, size, skip=("ny",)):
        self.obox(slot, c, size, None, skip)

    def tube(self, slot, c, r0, r1, y0, y1, sides, rot=0.0, cap_top=False, cap_bot=False, inner=False):
        """Tronc de cône vertical centré sur c=(x,z). inner=True : faces vers l'intérieur."""
        cx, cz = c
        big = max(r0, r1) >= 2.0
        if not inner and y0 <= 0.5 and max(r0, r1) >= 1.0:
            cap_bot = True  # base posée au sol : on ferme le dessous
        if not inner and big and slot in ("Roof", "RoofB") and r0 >= r1 * 0.999 and (y1 - y0) <= 2.6:
            cap_bot = True  # débord de toit conique : on ferme le dessous
        if not inner and big and slot not in ("Roof", "RoofB") and (y1 - y0) <= 2.6:
            cap_top = cap_bot = True  # bagues et corbeaux : Roblox ne dessine pas l'envers des faces
        ring0 = [(cx + math.cos(rot + i / sides * math.tau) * r0, y0, cz + math.sin(rot + i / sides * math.tau) * r0) for i in range(sides)]
        ring1 = [(cx + math.cos(rot + i / sides * math.tau) * r1, y1, cz + math.sin(rot + i / sides * math.tau) * r1) for i in range(sides)]
        for i in range(sides):
            j = (i + 1) % sides
            mid = (cx + math.cos(rot + (i + 0.5) / sides * math.tau), 0, cz + math.sin(rot + (i + 0.5) / sides * math.tau))
            out = (mid[0] - cx, 0.0, mid[2] - cz)
            if inner:
                out = mul(out, -1)
            self.quad(slot, [ring0[i], ring0[j], ring1[j], ring1[i]], out)
        if cap_top:
            for i in range(sides):
                j = (i + 1) % sides
                self.quad(slot, [(cx, y1, cz), ring1[i], ring1[j]], (0, 1, 0))
        if cap_bot:
            for i in range(sides):
                j = (i + 1) % sides
                self.quad(slot, [(cx, y0, cz), ring0[i], ring0[j]], (0, -1, 0))

    def cone(self, slot, c, r, y0, y1, sides, rot=0.0):
        cx, cz = c
        for i in range(sides):
            a0 = rot + i / sides * math.tau
            a1 = rot + (i + 1) / sides * math.tau
            am = (a0 + a1) / 2
            self.quad(slot, [(cx + math.cos(a0) * r, y0, cz + math.sin(a0) * r), (cx + math.cos(a1) * r, y0, cz + math.sin(a1) * r), (cx, y1, cz)],
                      (math.cos(am), 0.5, math.sin(am)))

    def poly(self, slot, pts, out):
        """Polygone convexe (éventail)."""
        for i in range(1, len(pts) - 1):
            self.quad(slot, [pts[0], pts[i], pts[i + 1]], out)

    # --- toit à deux pans, faîtage selon X (tourner avec self.yaw pour l'autre sens) -----------
    def gable(self, w, d, y0, h, ox, oz, t, slot_roof="Roof", slot_wall="Wall", wall_inset=0.0, caps=True, ridge=True, bands=0):
        """Prisme de toit. w selon x (faîtage), d selon z. y0 = égout. Pignons remplis en slot_wall."""
        x0, x1 = -w / 2 - ox, w / 2 + ox
        zf, zb = d / 2 + oz, d / 2 + oz  # avant et arrière
        # profil sous-face (bas) et face supérieure (haut) en (z, y)
        # pente identique : le faîtage monte de h sur d/2, le débord prolonge la pente vers le bas
        slope = h / (d / 2)
        lo = [(-zf, y0 - oz * slope), (0, y0 + h), (zb, y0 - oz * slope)]
        up = [(z, y + t) for z, y in lo]
        for (a, b, ua, ub, nrm) in (
            (lo[0], lo[1], up[0], up[1], (0, slope, -1)),
            (lo[1], lo[2], up[1], up[2], (0, slope, 1)),
        ):
            # dessus
            self.quad(slot_roof, [(x0, ua[1], ua[0]), (x1, ua[1], ua[0]), (x1, ub[1], ub[0]), (x0, ub[1], ub[0])], nrm)
            # dessous
            if self.under:
                self.quad(slot_roof, [(x0, a[1], a[0]), (x1, a[1], a[0]), (x1, b[1], b[0]), (x0, b[1], b[0])], (0, -slope, -nrm[2]))
            # tranches gauche et droite
            for xx, sgn in ((x0, -1), (x1, 1)):
                self.quad(self.edge_slot or slot_roof, [(xx, a[1], a[0]), (xx, b[1], b[0]), (xx, ub[1], ub[0]), (xx, ua[1], ua[0])], (sgn, 0, 0))
        # chants d'égout avant et arrière
        for s, (a, ua) in ((-1, (lo[0], up[0])), (1, (lo[2], up[2]))):
            if self.fascia:
                self.box(self.fascia, (0, (a[1] + ua[1]) / 2 - 0.15, a[0] + s * 0.05), (x1 - x0 + 0.1, ua[1] - a[1] + 0.5, 0.35), skip=("ny", "pz" if s < 0 else "nz"))
            self.quad(slot_roof, [(x0, a[1], a[0]), (x1, a[1], a[0]), (x1, ua[1], ua[0]), (x0, ua[1], ua[0])], (0, 0, s))
        # pignons remplis
        if slot_wall:
            for xx, sgn in ((-w / 2 + wall_inset, -1), (w / 2 - wall_inset, 1)):
                self.quad(slot_wall, [(xx, y0, -d / 2), (xx, y0, d / 2), (xx, y0 + h + t * 0.5, 0)], (sgn, 0, 0))
                self.quad(slot_wall, [(xx, y0, -d / 2), (xx, y0, d / 2), (xx, y0 + h + t * 0.5, 0)], (-sgn, 0, 0))
        if bands:
            nl = math.hypot(slope, 1.0)
            lift = 0.24
            for side, (a, b) in enumerate(((up[0], up[1]), (up[2], up[1]))):
                n = (0, slope / nl, (-1 if side == 0 else 1) / nl)
                sl = math.hypot(b[0] - a[0], b[1] - a[1])
                tz, ty = (a[0] - b[0]) / sl, (a[1] - b[1]) / sl  # sens de la pente descendante
                for k in range(bands):
                    s0, s1 = k / bands + 0.02, k / bands + 0.64 / bands
                    pa = (a[0] + (b[0] - a[0]) * s0, a[1] + (b[1] - a[1]) * s0)
                    pb = (a[0] + (b[0] - a[0]) * s1, a[1] + (b[1] - a[1]) * s1)
                    la = (pa[0] + n[2] * lift, pa[1] + n[1] * lift)
                    lb = (pb[0] + n[2] * lift, pb[1] + n[1] * lift)
                    xa, xb = x0 + 0.05, x1 - 0.05
                    self.quad("RoofB", [(xa, la[1], la[0]), (xb, la[1], la[0]), (xb, lb[1], lb[0]), (xa, lb[1], lb[0])], n)
                    self.quad("RoofB", [(xa, pa[1], pa[0]), (xb, pa[1], pa[0]), (xb, la[1], la[0]), (xa, la[1], la[0])], (0, ty, tz))
        if ridge:
            self.box(slot_roof, (0, y0 + h + t + 0.12, 0), (w + 2 * ox + 0.4, 0.5, 0.9), skip=("ny", "px", "nx"))

    # --- éléments de façade -----------------------------------------------------
    def fpt(self, face, w, d, u, v, o=0.0):
        """Point sur la face, u le long de la face, v la hauteur, o le décalage vers l'extérieur."""
        if face == "front":
            return (u, v, -d / 2 - o)
        if face == "back":
            return (-u, v, d / 2 + o)
        if face == "left":
            return (-w / 2 - o, v, u)
        return (w / 2 + o, v, -u)

    NORM = {"front": (0, 0, -1), "back": (0, 0, 1), "left": (-1, 0, 0), "right": (1, 0, 0)}
    INW = {"front": "pz", "back": "nz", "left": "px", "right": "nx"}

    def flat(self, slot, face, w, d, u0, u1, v0, v1, o=0.04):
        """Quad collé contre la face (2 triangles)."""
        pts = [self.fpt(face, w, d, u0, v0, o), self.fpt(face, w, d, u1, v0, o), self.fpt(face, w, d, u1, v1, o), self.fpt(face, w, d, u0, v1, o)]
        self.quad(slot, pts, self.NORM[face])

    def relief(self, slot, face, w, d, u0, u1, v0, v1, depth, skip=()):
        a = self.fpt(face, w, d, u0, v0, -0.02)
        b = self.fpt(face, w, d, u1, v1, depth)
        c = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2)
        s = (abs(a[0] - b[0]) or 0.0, abs(a[1] - b[1]), abs(a[2] - b[2]) or 0.0)
        s = (max(s[0], 0.001), s[1], max(s[2], 0.001))
        self.box(slot, c, s, skip=tuple(skip) + ("ny", self.INW[face]))

    def window(self, face, w, d, u, v, ww=2.0, hh=2.8, shutters=True, sill=True, lintel=False, flower=False, arch=False):
        """Fenêtre : cadre en relief, vitre, croisillons, volets plaqués, linteau, appui, jardinière."""
        self.relief("Wood", face, w, d, u - ww / 2 - 0.25, u + ww / 2 + 0.25, v - hh / 2 - 0.25, v + hh / 2 + 0.25, 0.28)
        self.flat("Glass", face, w, d, u - ww / 2, u + ww / 2, v - hh / 2, v + hh / 2, 0.31)
        self.flat("Wood", face, w, d, u - 0.07, u + 0.07, v - hh / 2, v + hh / 2, 0.34)
        self.flat("Wood", face, w, d, u - ww / 2, u + ww / 2, v + hh * 0.12 - 0.07, v + hh * 0.12 + 0.07, 0.34)
        if shutters:
            for s in (-1, 1):
                uu0 = u + s * (ww / 2 + 0.3)
                uu1 = u + s * (ww / 2 + 0.3 + ww * 0.5)
                self.flat("Shut", face, w, d, min(uu0, uu1), max(uu0, uu1), v - hh / 2 - 0.2, v + hh / 2 + 0.2, 0.06)
                a, b = min(uu0, uu1), max(uu0, uu1)
                for k in (0.3, 0.7):
                    self.flat("Wood", face, w, d, a, b, v - hh / 2 - 0.2 + (hh + 0.4) * k - 0.06, v - hh / 2 - 0.2 + (hh + 0.4) * k + 0.06, 0.1)
        if lintel:
            self.relief("Trim", face, w, d, u - ww / 2 - 0.7, u + ww / 2 + 0.7, v + hh / 2 + 0.25, v + hh / 2 + 0.75, 0.55)
        if sill:
            self.relief("Stone", face, w, d, u - ww / 2 - 0.6, u + ww / 2 + 0.6, v - hh / 2 - 0.55, v - hh / 2 - 0.25, 0.7)
        if flower:
            self.relief("Wood", face, w, d, u - ww / 2 - 0.1, u + ww / 2 + 0.1, v - hh / 2 - 0.95, v - hh / 2 - 0.3, 0.8)
            self.relief("Cloth", face, w, d, u - ww / 2 + 0.1, u + ww / 2 - 0.1, v - hh / 2 - 0.35, v - hh / 2 + 0.2, 0.7)

    def door(self, face, w, d, u, v0=1.0, ww=3.6, hh=6.4, slot_frame="Stone"):
        self.relief(slot_frame, face, w, d, u - ww / 2 - 0.55, u + ww / 2 + 0.55, v0, v0 + hh + 0.5, 0.45)
        self.flat("Door", face, w, d, u - ww / 2, u + ww / 2, v0, v0 + hh, 0.5)
        for s in (-1, 1):
            self.flat("Iron", face, w, d, u + s * ww * 0.3 - 0.12, u + s * ww * 0.3 + 0.12, v0 + 0.8, v0 + hh - 0.8, 0.54)
        self.flat("Iron", face, w, d, u - 0.07, u + 0.07, v0, v0 + hh, 0.55)
        self.relief("Stone", face, w, d, u - ww / 2 - 0.9, u + ww / 2 + 0.9, v0 - 1.0, v0, 1.5)  # perron

    def chimney(self, x, z, y0, y1, sx=2.2, sz=2.2, soot=True, body="Brick"):
        self.box(body, (x, (y0 + y1) / 2, z), (sx, y1 - y0, sz), skip=("ny", "py"))
        self.box("Stone", (x, y1 - 0.9, z), (sx + 0.5, 0.45, sz + 0.5), skip=("ny",))
        self.box(body, (x, y1 + 0.3, z), (sx + 0.1, 1.0, sz + 0.1), skip=("ny",))
        self.box("Stone", (x, y1 + 0.95, z), (sx + 0.7, 0.35, sz + 0.7), skip=("ny",))
        self.box("Iron" if soot else "Stone", (x, y1 + 1.35, z), (sx - 0.5, 0.45, sz - 0.5), skip=("ny",))

    def hip(self, w, d, y0, h, o, slot="Roof"):
        """Toit en croupe (ou pyramide si w==d). Faîtage selon x. Surfaces supérieures seulement + chants fins."""
        hw, hd = w / 2 + o, d / 2 + o
        slope = h / (d / 2)
        yb = y0 - o * slope
        rl = max(0.0, (w - d) / 2)
        A, B_, C, D = (-hw, yb, -hd), (hw, yb, -hd), (hw, yb, hd), (-hw, yb, hd)
        r0, r1 = (-rl, y0 + h, 0), (rl, y0 + h, 0)
        self.quad(slot, [A, B_, r1, r0], (0, slope, -1))
        self.quad(slot, [C, D, r0, r1], (0, slope, 1))
        sl2 = h / (w / 2) if w > 0 else slope
        self.quad(slot, [B_, C, r1], (1, sl2 if rl == 0 else 0.7, 0))
        self.quad(slot, [D, A, r0], (-1, sl2 if rl == 0 else 0.7, 0))
        if rl == 0:  # pyramide : les deux triangles latéraux deviennent des faces pleines (r0 == r1)
            pass
        # jupe d'égout
        for a, b in ((A, B_), (B_, C), (C, D), (D, A)):
            mid = ((a[0] + b[0]) / 2, 0, (a[2] + b[2]) / 2)
            self.quad(slot, [a, b, (b[0], b[1] - 0.5, b[2]), (a[0], a[1] - 0.5, a[2])], mid)

    # --- sortie ----------------------------------------------------------------
    def tris(self):
        return sum(len(p) - 2 for fs in self.faces.values() for p in fs)

    def build(self, origin=(0, 0, 0), colors=None):
        """Crée les objets Blender. Retourne (racine, rapport)."""
        b = Builder(self.name)
        cols = dict(PAL)
        cols.update(colors or {})
        for slot, fs in self.faces.items():
            for pts in fs:
                bp = [(-p[0], p[2], p[1]) for p in pts]  # roblox -> blender
                b.face(slot, cols[slot], bp)
        root, rep = b.finish(origin)
        # rapport : boîte englobante dans le repère roblox
        mn = [1e9] * 3
        mx = [-1e9] * 3
        slots = {}
        for slot, fs in self.faces.items():
            smn = [1e9] * 3
            smx = [-1e9] * 3
            for pts in fs:
                for p in pts:
                    for k in range(3):
                        smn[k] = min(smn[k], p[k]); smx[k] = max(smx[k], p[k])
                        mn[k] = min(mn[k], p[k]); mx[k] = max(mx[k], p[k])
            slots[slot] = {"tris": rep[slot]["tris"], "rgb": list(cols[slot]),
                           "center": [round((smn[k] + smx[k]) / 2, 3) for k in range(3)],
                           "size": [round(smx[k] - smn[k], 3) for k in range(3)]}
        info = {"tris": sum(s["tris"] for s in slots.values()), "pieces": len(slots), "slots": slots,
                "center": [round((mn[k] + mx[k]) / 2, 3) for k in range(3)], "size": [round(mx[k] - mn[k], 3) for k in range(3)]}
        return root, info


def human(offset=(0, 0, 0), yaw=0.0):
    """Silhouette de 5 studs (repère roblox local) pour l'échelle, en Blender directement."""
    g = G("Humain")
    ox, oy, oz = offset
    g.box("Wood", (ox, oy + 0.9, oz), (1.3, 1.8, 0.8))
    g.box("Wall", (ox, oy + 2.5, oz), (1.9, 2.0, 1.0))
    g.box("Roof", (ox, oy + 4.3, oz), (1.1, 1.1, 1.1))
    g.box("Glow", (ox + 1.3, oy + 2.5, oz), (0.6, 1.8, 0.7))
    g.box("Glow", (ox - 1.3, oy + 2.5, oz), (0.6, 1.8, 0.7))
    return g


def render_view(path, target, cam, lens=40, res=(450, 420), sun_yaw=35, samples=24):
    """Rend la scène courante depuis `cam` vers `target` (coordonnées BLENDER)."""
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = True
    scene.render.resolution_x, scene.render.resolution_y = res
    for ob in [o for o in bpy.data.objects if o.name in ("soleil", "camera", "sol")]:
        bpy.data.objects.remove(ob, do_unlink=True)
    world = bpy.data.worlds.get("ciel") or bpy.data.worlds.new("ciel")
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.5, 0.65, 0.9, 1)
    bg.inputs["Strength"].default_value = 0.9
    scene.world = world
    sun = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
    sun.data.energy = 3.2
    sun.rotation_euler = (math.radians(52), 0, math.radians(sun_yaw))
    scene.collection.objects.link(sun)
    ground = bpy.data.meshes.new("sol")
    s = 1500
    ground.from_pydata([(-s, -s, 0), (s, -s, 0), (s, s, 0), (-s, s, 0)], [], [(0, 1, 2, 3)])
    ground.materials.append(material("sol", (92, 122, 64)))
    scene.collection.objects.link(bpy.data.objects.new("sol", ground))
    camd = bpy.data.cameras.new("camera")
    camd.lens = lens
    camd.clip_end = 4000
    cam_ob = bpy.data.objects.new("camera", camd)
    cam_ob.location = cam
    cam_ob.rotation_euler = (Vector(target) - Vector(cam)).to_track_quat("-Z", "Y").to_euler()
    scene.collection.objects.link(cam_ob)
    scene.camera = cam_ob
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def view_cam(center_b, dist, az_deg, height, look_h):
    """Caméra devant (côté -Y Blender = façade) tournée de az autour de la cible."""
    a = math.radians(az_deg)
    tx, ty, _ = center_b
    return (tx + math.sin(a) * dist, ty - math.cos(a) * dist, height), (tx, ty, look_h)


def clear_scene():
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    for me in list(bpy.data.meshes):
        bpy.data.meshes.remove(me)


def export_lot(roots, path):
    bpy.ops.object.select_all(action="DESELECT")
    for r in roots:
        r.select_set(True)
        for ch in r.children:
            ch.select_set(True)
    bpy.context.view_layer.update()
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True)
    return os.path.getsize(path)


def write_json(path, data):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=1)


# ----------------------------------------------------------------------------------------------
# Sortie en 3 pièces à couleurs par sommet (famille campagne) et version lointaine
import bmesh  # noqa: E402
import random  # noqa: E402

PIECE_OF = {"Wall": "Mur", "Stone": "Mur", "Trim": "Mur", "Brick": "Mur", "Wood": "Mur", "Iron": "Mur", "Cloth": "Mur", "Glow": "Mur", "Shut": "Mur",
            "Door": "Mur", "Moss": "Mur", "Roof": "Toit", "RoofB": "Toit", "Glass": "Vitres",
            "WoodD": "Mur", "StoneD": "Mur", "Water": "Mur", "Ivy": "Mur", "Hay": "Toit"}


def _vc_material():
    mat = bpy.data.materials.get("vc_mat")
    if mat is None:
        mat = bpy.data.materials.new("vc_mat")
        mat.use_nodes = True
        nt = mat.node_tree
        bsdf = nt.nodes["Principled BSDF"]
        bsdf.inputs["Roughness"].default_value = 0.9
        attr = nt.nodes.new("ShaderNodeAttribute")
        attr.attribute_name = "Col"
        nt.links.new(attr.outputs["Color"], bsdf.inputs["Base Color"])
    return mat


AMP = {"Roof": 0.10, "RoofB": 0.10, "Stone": 0.08, "Brick": 0.07, "Wall": 0.045, "Wood": 0.06, "Trim": 0.03}


def jitter(rgb, rnd, amp=0.035):
    k = 1.0 + rnd.uniform(-amp, amp)
    return tuple(max(0, min(255, int(round(c * k)))) for c in rgb)


def build_vc(g, name, pal, origin=(0, 0, 0), pieces=None, seed=1, linear=True, amp=0.035):
    """Crée racine + une pièce par groupe (Mur, Toit, Vitres) avec couleur par sommet.
    pal : slot -> rgb. linear=True pour le rendu Blender (les valeurs sont converties), False pour l'export (valeurs sRGB brutes)."""
    rnd = random.Random(seed)
    pieces = pieces or PIECE_OF
    groups = {}
    for slot, fs in g.faces.items():
        groups.setdefault(pieces[slot], []).extend((slot, f) for f in fs)
    root = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(root)
    root.location = origin
    info = {"pieces": {}, "tris": 0}
    mn, mx = [1e9] * 3, [-1e9] * 3
    for piece, fs in groups.items():
        bm = bmesh.new()
        lay = bm.loops.layers.float_color.new("Col")
        tris = 0
        for slot, pts in fs:
            col = jitter(pal[slot], rnd, AMP.get(slot, amp))
            c = [(srgb_to_lin(v / 255) if linear else v / 255) for v in col] + [1.0]
            verts = [bm.verts.new((-p[0], p[2], p[1])) for p in pts]
            f = bm.faces.new(verts)
            for loop in f.loops:
                loop[lay] = c
            tris += len(pts) - 2
            for p in pts:
                for k in range(3):
                    mn[k] = min(mn[k], p[k]); mx[k] = max(mx[k], p[k])
        mesh = bpy.data.meshes.new(f"{piece}_{name}")
        bmesh.ops.triangulate(bm, faces=bm.faces)
        bm.to_mesh(mesh)
        bm.free()
        mesh.materials.append(_vc_material())
        ca = mesh.color_attributes.get("Col")
        if ca is not None:
            mesh.color_attributes.active_color = ca
            mesh.color_attributes.render_color_index = list(mesh.color_attributes).index(ca)
        ob = bpy.data.objects.new(f"{piece}_{name}", mesh)
        bpy.context.scene.collection.objects.link(ob)
        ob.parent = root
        info["pieces"][piece] = tris
        info["tris"] += tris
    info["bbox"] = {"min": [round(v, 2) for v in mn], "max": [round(v, 2) for v in mx]}
    return root, info


def srgb_to_lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def export_lot_vc(roots, path):
    bpy.ops.object.select_all(action="DESELECT")
    for r in roots:
        r.select_set(True)
        for ch in r.children:
            ch.select_set(True)
    bpy.context.view_layer.update()
    last = None
    for kw in ({"export_vertex_color": "ACTIVE"}, {"export_vertex_color": "MATERIAL"}, {"export_active_vertex_color_when_no_material": True}, {}):
        try:
            bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, **kw)
            print("EXPORT_OPTIONS", kw)
            break
        except (TypeError, RuntimeError) as e:  # option absente de cette version de Blender
            last = e
            print("EXPORT_OPTION_REFUSEE", kw, str(e)[:120])
    return os.path.getsize(path)
