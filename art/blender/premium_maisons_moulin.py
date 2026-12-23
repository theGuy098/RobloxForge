"""Brechemoulin premium : Guilde des Enclumes, moulin, kit de maisons, modules de rempart.

Usage (depuis la racine, Git Bash) :
    bash tools/verrou_blender.sh "/c/Program Files/Blender Foundation/Blender 5.3/blender.exe" --background --python art/blender/premium_maisons_moulin.py -- --only guilde --sheet
    ... -- --all            (exports GLB + manifeste + planches)
Repère de travail : Roblox local (façade -Z), voir premium_mm_lib.py.
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import premium_mm_lib as L  # noqa: E402
from premium_mm_lib import G  # noqa: E402

FH = 7.5  # hauteur d'étage (comme l'existant)
F0 = 1.0  # dessus du plancher


# ---------------------------------------------------------------------------------------------
def guilde(variant=0):
    """Guilde des Enclumes : 26 x 16, deux niveaux, porte en x=+9 (comme l'existante), grande forge qui luit à gauche."""
    w, d = 26.0, 16.0
    g = G("GuildeDesEnclumes")
    top1 = F0 + FH  # 8.5
    top2 = top1 + 7.1  # 15.6
    # socle chanfreiné + rez-de-chaussée en pierre
    g.box("Stone", (0, -2.0, 0), (w + 1.6, 6.0, d + 1.6), skip=("ny",))
    g.box("Trim", (0, 1.25, 0), (w + 1.0, 0.5, d + 1.0), skip=("ny",))
    g.box("Stone", (0, F0 + FH / 2 + 0.25, 0), (w, FH - 0.5, d), skip=("ny", "py"))
    # chaînages d'angle alternés (pierre de taille claire)
    for sx in (-1, 1):
        for sz in (-1, 1):
            for k in range(4):
                lw = 1.9 if k % 2 == 0 else 1.2
                g.box("Trim", (sx * (w / 2 - lw / 2 + 0.2), F0 + 0.95 + k * 1.9, sz * (d / 2 - 0.95 + 0.2)), (lw, 1.82, 1.9), skip=("ny", "py"))
    # poutre-sablière + étage à encorbellement léger
    g.box("Wood", (0, top1 + 0.2, 0), (w + 1.1, 0.8, d + 1.1), skip=("ny",))
    g.box("Wall", (0, (top1 + 0.6 + top2) / 2, 0), (w + 0.5, top2 - top1 - 0.6, d + 0.5), skip=("ny", "py"))
    for sx in (-1, 1):
        for sz in (-1, 1):
            g.box("Wood", (sx * (w / 2 + 0.25), (top1 + 0.6 + top2) / 2, sz * (d / 2 + 0.25)), (1.0, top2 - top1 - 0.6, 1.0), skip=("ny", "py"))
    for face, span in (("front", w), ("back", w)):
        for u in (-11.0, -6.2, 0.0, 6.2, 11.0):
            g.flat("Wood", face, w + 0.5, d + 0.5, u - 0.2, u + 0.2, top1 + 0.6, top2, 0.05)
        g.flat("Wood", face, w + 0.5, d + 0.5, -w / 2, w / 2, top2 - 0.6, top2, 0.06)
    # assises de pierre et pilastres : cassent les grands aplats
    for face, ww, dd in (("front", w, d), ("back", w, d), ("left", d, w), ("right", d, w)):
        for v in (F0 + 2.5, F0 + 5.0):
            g.flat("Trim", face, w, d, -ww / 2 + 0.3, ww / 2 - 0.3, v, v + 0.3, 0.03)
    for face, us in (("back", (-4.0, 4.0)), ("left", (-6.0, 0.0, 6.0)), ("right", (-6.0, 0.0, 6.0))):
        for u in us:
            g.relief("Trim", face, w, d, u - 0.55, u + 0.55, F0, top1 + 0.2, 0.35)
    # contre-fiches de colombage (étage, avant et arrière)
    for face in ("front", "back"):
        for u0, u1 in ((-11.0, -6.2), (6.2, 11.0)):
            g.quad("Wood", [g.fpt(face, w + 0.5, d + 0.5, u0, top1 + 0.7, 0.07), g.fpt(face, w + 0.5, d + 0.5, u0 + 0.45, top1 + 0.7, 0.07),
                            g.fpt(face, w + 0.5, d + 0.5, u1, top2 - 0.7, 0.07), g.fpt(face, w + 0.5, d + 0.5, u1 - 0.45, top2 - 0.7, 0.07)], G.NORM[face])
    # façade avant : porte (x=+9), forge, fenêtre, enseigne, lanterne
    g.door("front", w, d, 9.0, v0=F0, ww=3.8, hh=6.2, slot_frame="Trim")
    gx = -3.6  # centre de la forge
    for sg in (-1, 1):
        g.relief("Brick", "front", w, d, gx + sg * 3.5 - 0.6, gx + sg * 3.5 + 0.6, F0, F0 + 5.8, 0.75)
    g.relief("Brick", "front", w, d, gx - 4.2, gx + 4.2, F0 + 5.8, F0 + 6.9, 0.9)
    g.flat("Iron", "front", w, d, gx - 2.9, gx + 2.9, F0, F0 + 5.3, 0.1)
    glow = [g.fpt("front", w, d, gx - 2.7, F0 + 0.3, 0.2), g.fpt("front", w, d, gx + 2.7, F0 + 0.3, 0.2), g.fpt("front", w, d, gx + 2.7, F0 + 3.9, 0.2),
            g.fpt("front", w, d, gx, F0 + 4.9, 0.2), g.fpt("front", w, d, gx - 2.7, F0 + 3.9, 0.2)]
    g.poly("Glow", glow, (0, 0, -1))
    core = [g.fpt("front", w, d, gx - 1.5, F0 + 0.6, 0.24), g.fpt("front", w, d, gx + 1.5, F0 + 0.6, 0.24), g.fpt("front", w, d, gx + 1.5, F0 + 2.8, 0.24),
            g.fpt("front", w, d, gx, F0 + 3.6, 0.24), g.fpt("front", w, d, gx - 1.5, F0 + 2.8, 0.24)]
    g.poly("Glass", core, (0, 0, -1))
    g.box("Iron", (gx, F0 + 0.35, -d / 2 - 0.9), (4.4, 0.7, 1.4), skip=("ny",))  # seuil de forge
    # billot et enclume devant la forge
    g.box("Wood", (gx + 5.6, F0 + 0.7, -d / 2 - 2.6), (1.7, 1.4, 1.7))
    g.box("Iron", (gx + 5.6, F0 + 1.65, -d / 2 - 2.6), (2.6, 0.55, 1.1))
    g.box("Iron", (gx + 5.6, F0 + 1.35, -d / 2 - 2.6), (1.2, 0.4, 0.8))
    g.window("front", w, d, -10.4, F0 + 3.9, ww=1.6, hh=2.4, shutters=False)
    # fenêtres de l'étage
    for u in (-9.6, -3.2, 3.2, 9.6):
        g.window("front", w + 0.5, d + 0.5, u, (top1 + top2) / 2 + 0.3, ww=2.0, hh=2.8)
    # enseigne en potence (enclume) entre la forge et la porte
    sx = 4.6
    g.box("Iron", (sx, F0 + 7.2, -d / 2 - 1.5), (0.28, 0.28, 3.0), skip=())
    g.box("Iron", (sx, F0 + 6.1, -d / 2 - 2.6), (0.18, 1.8, 0.18), skip=())
    g.box("Wood", (sx, F0 + 5.3, -d / 2 - 2.6), (2.8, 2.1, 0.3), skip=())
    anv = [(sx + 1.0, F0 + 5.9), (sx + 0.55, F0 + 5.9), (sx + 0.5, F0 + 5.35), (sx + 0.85, F0 + 5.2), (sx + 0.85, F0 + 4.8), (sx - 0.85, F0 + 4.8),
           (sx - 0.85, F0 + 5.2), (sx - 0.5, F0 + 5.35), (sx - 0.55, F0 + 5.9), (sx - 1.15, F0 + 5.8)]
    g.poly("Iron", [(p[0], p[1], -d / 2 - 2.78) for p in anv], (0, 0, -1))
    g.box("Iron", (11.9, F0 + 6.9, -d / 2 - 0.9), (0.2, 0.2, 1.4))
    g.box("Glow", (11.9, F0 + 6.3, -d / 2 - 1.4), (0.7, 1.0, 0.7))
    g.box("Iron", (11.9, F0 + 6.9, -d / 2 - 1.4), (0.9, 0.2, 0.9), skip=("ny",))
    # côtés et arrière
    for u in (-4.0, 4.0):
        g.window("left", w, d, u, (top1 + top2) / 2 + 0.3, ww=2.0, hh=2.8)
        g.window("right", w, d, u, (top1 + top2) / 2 + 0.3, ww=2.0, hh=2.8)
    g.window("left", w, d, 0.0, F0 + 3.9, ww=1.6, hh=2.4, shutters=False)
    for u in (-8.0, 0.0, 8.0):
        g.window("back", w + 0.5, d + 0.5, u, (top1 + top2) / 2 + 0.3, ww=2.0, hh=2.8)
    for u in (-8.0, 8.0):
        g.window("back", w, d, u, F0 + 3.9, ww=1.6, hh=2.4, shutters=False)
    # tas de charbon et billot d'enclume contre le mur droit
    g.box("Iron", (w / 2 + 1.2, F0 + 0.7, -d / 2 + 3.0), (2.4, 1.4, 3.0), skip=("ny", "nx"))
    g.box("Iron", (w / 2 + 0.9, F0 + 1.6, -d / 2 + 3.0), (1.4, 0.5, 1.8), skip=("ny", "nx"))
    g.box("Wood", (w / 2 + 1.6, F0 + 0.8, d / 2 - 3.2), (1.9, 1.6, 1.9))
    g.box("Iron", (w / 2 + 1.6, F0 + 1.85, d / 2 - 3.2), (2.4, 0.7, 1.2))
    # toit : ardoise raide à fort débord
    y0 = top2 + 0.2
    g.gable(w, d, y0, 8.2, 1.3, 1.4, 0.75, "Roof", "Wall", wall_inset=0.0, bands=5)
    # deux lucarnes en façade
    for x in (-6.4, 6.4):
        with g.at(x, 0, 0):
            g.box("Wall", (0, y0 + 2.6, -4.9), (3.0, 3.4, 2.4), skip=("ny", "py", "pz"))
            g.window("front", 3.0, 12.2, 0.0, y0 + 2.7, ww=1.4, hh=1.9, shutters=False, sill=False)
        with g.at(x, y0 + 4.3, -4.9, 90):
            g.gable(2.4, 3.0, 0.0, 1.8, 0.5, 0.5, 0.35, "Roof", "Wall")
    # cheminées : grosse souche de forge (fumée) et petite
    g.chimney(-10.6, 0.0, y0 - 2.0, y0 + 12.4, 3.6, 3.2)
    g.chimney(7.2, 0.0, y0 - 2.0, y0 + 9.6, 2.4, 2.4)
    # clocheton de la guilde sur le faîtage (cloche de fer, toit pyramidal)
    cx, yb = 1.2, y0 + 8.9
    g.box("Wood", (cx, yb + 1.15, 0), (2.2, 2.3, 2.2), skip=("ny", "py"))
    g.box("Trim", (cx, yb + 0.12, 0), (2.8, 0.3, 2.8), skip=("ny",))
    g.box("Trim", (cx, yb + 2.42, 0), (2.8, 0.3, 2.8), skip=("ny",))
    with g.at(cx, 0, 0):
        for fc in ("front", "back", "left", "right"):
            g.flat("Iron", fc, 2.2, 2.2, -0.62, 0.62, yb + 0.5, yb + 2.0, 0.04)
    g.box("Iron", (cx, yb + 1.25, 0), (0.9, 0.9, 0.9), skip=())
    g.cone("Roof", (cx, 0), 2.3, yb + 2.57, yb + 5.0, 4, rot=math.pi / 4)
    g.box("Iron", (cx, yb + 5.6, 0), (0.14, 1.4, 0.14), skip=())
    g.box("Iron", (cx, yb + 6.0, 0), (1.5, 0.35, 0.14), skip=())
    # auvent de la porte
    cxl, cxr, yw, yo, zf = 6.7, 11.3, F0 + 7.15, F0 + 6.55, -d / 2 - 1.9
    g.quad2("Roof", [(cxl, yw, -d / 2), (cxr, yw, -d / 2), (cxr, yo, zf), (cxl, yo, zf)], (0, 1, -0.3))
    g.quad("Roof", [(cxl, yo, zf), (cxr, yo, zf), (cxr, yo - 0.35, zf), (cxl, yo - 0.35, zf)], (0, 0, -1))
    for xx, sg in ((cxl, -1), (cxr, 1)):
        g.quad("Roof", [(xx, yw, -d / 2), (xx, yo, zf), (xx, yo - 0.35, zf), (xx, yw - 0.35, -d / 2)], (sg, 0, 0))
        g.box("Wood", (xx + 0.35 * -sg, (yo + F0) / 2 - 0.2, zf + 0.35), (0.35, yo - F0 - 0.2, 0.35), skip=("ny", "py"))
    return g


# ---------------------------------------------------------------------------------------------
# ---------------------------------------------------------------------------------------------
def ap(y):
    """Apothème (centre -> facette) de la tour du moulin à la hauteur y, 12 pans."""
    r = 9.4 - (y + 3.0) * 0.0615 if y < 10.0 else 8.0 - (y - 10.0) * (2.8 / 21.5)
    return r * math.cos(math.pi / 12)


def moulin_tour():
    """Tour du grand moulin de Brèchemoulin. Origine au sol au centre ; ailes sur la face -Z, porte sur +X."""
    g = G("MoulinBrechemoulin")
    rot = -math.pi / 12  # une facette centrée sur chaque axe
    g.tube("Stone", (0, 0), 9.4, 8.6, -3.0, 10.0, 12, rot)  # socle en pierre
    g.tube("Trim", (0, 0), 8.95, 8.95, 9.4, 10.5, 12, rot)  # bandeau
    g.tube("Wall", (0, 0), 8.0, 5.2, 10.0, 31.5, 12, rot)  # fût enduit
    g.tube("Wood", (0, 0), 7.0, 6.2, 19.6, 20.5, 12, rot)  # ceinture de bois
    g.tube("Wood", (0, 0), 6.1, 6.9, 31.0, 31.8, 12, rot)  # corbeau de galerie
    g.tube("Wood", (0, 0), 6.9, 6.9, 31.8, 33.0, 12, rot)  # garde-corps plein
    g.tube("Roof", (0, 0), 6.9, 5.9, 33.0, 36.0, 12, rot)  # jupe du toit
    g.cone("Roof", (0, 0), 5.9, 36.0, 43.5, 12, rot)
    for i in range(1, 6):  # rangs de bardeaux en relief
        y = 36.0 + i * 1.25
        rc = 5.9 * (43.5 - y) / 7.5
        g.tube("RoofB", (0, 0), rc + 0.4, rc + 0.4, y, y + 0.4, 12, rot)
        g.tube("RoofB", (0, 0), rc + 0.4, 5.9 * (43.5 - (y + 1.0)) / 7.5 + 0.02, y + 0.4, y + 1.0, 12, rot)
    g.box("Iron", (0, 44.6, 0), (0.16, 2.4, 0.16), skip=())
    g.box("Iron", (0, 45.4, 0), (1.8, 0.35, 0.16), skip=())
    # arbre moteur et moyeu
    g.box("Wood", (0, 33.0, -6.9), (1.6, 1.6, 4.2))
    g.box("Iron", (0, 33.0, -8.45), (2.4, 2.4, 0.9))
    # porte côté +X et perron de bois
    w0 = 2 * ap(4.0)
    g.door("right", w0, w0, 0.0, v0=0.0, ww=3.2, hh=6.4, slot_frame="Trim")
    g.box("Glow", (w0 / 2 + 0.55, 7.3, 2.3), (0.7, 0.9, 0.7), skip=())
    g.box("Iron", (w0 / 2 + 0.25, 7.9, 2.0), (0.9, 0.18, 0.18), skip=())
    for k in range(2):
        g.box("Wood", (w0 / 2 + 1.9 + k * 0.7, 0.5 + 0.0, 0.0), (0.9, 1.0 - k * 0.5 + 0.0, 4.2), skip=("ny",))
    # sacs de farine
    g.box("Cloth", (w0 / 2 + 1.2, 0.9, -3.4), (1.6, 1.8, 1.2))
    g.box("Cloth", (w0 / 2 + 1.0, 0.8, 3.6), (1.3, 1.6, 1.2))
    # anneaux de chaînage (casse le grand fût lisse) et fenêtres étagées
    def rr(y):
        return 8.0 - (y - 10.0) * (2.8 / 21.5)
    for y in (13.5, 25.5, 29.0):
        g.tube("Trim", (0, 0), rr(y) + 0.3, rr(y + 0.5) + 0.3, y, y + 0.5, 12, rot)
    for y, face in ((15.5, "back"), (15.5, "left"), (20.5, "back"), (21.0, "left"), (25.0, "back"), (24.5, "left"), (27.0, "right")):
        wv = 2 * ap(y)
        g.window(face, wv, wv, 0.0, y, ww=1.9, hh=2.8, shutters=True, sill=True, lintel=True)
    g.window("right", 2 * ap(20.0), 2 * ap(20.0), 0.0, 21.0, ww=1.9, hh=2.8, shutters=True, sill=True, lintel=True)
    return g


def sails_into(g, rot_deg=35.0):
    """Quatre ailes en treillis et toile dans le plan XY, centre = moyeu (0,0,0). Face avant -Z."""
    for i in range(4):
        th = math.radians(rot_deg + 90 * i)
        ax = (math.cos(th), math.sin(th), 0.0)
        ay = (-math.sin(th), math.cos(th), 0.0)
        az = (0.0, 0.0, 1.0)

        def P(u, v, z=0.0):
            return (ax[0] * u + ay[0] * v, ax[1] * u + ay[1] * v, z)
        g.obox("Wood", P(11.2, 0.0), (19.8, 0.75, 0.6), (ax, ay, az), skip=())  # vergue
        g.obox("Wood", P(12.4, 4.6), (16.8, 0.32, 0.32), (ax, ay, az))  # montant extérieur
        for k in range(5):
            u = 4.8 + k * 3.4
            g.obox("Wood", P(u, 2.3), (0.3, 4.5, 0.3), (ax, ay, az), skip=())
        for k in range(4):
            u0, u1 = 4.8 + k * 3.4 + 0.2, 4.8 + (k + 1) * 3.4 - 0.2
            g.obox("Cloth", P((u0 + u1) / 2, 2.425), (u1 - u0, 4.05, 0.1), (ax, ay, az), skip=())  # toile : volume fermé, visible des deux côtés
    g.box("Iron", (0, 0, 0), (2.2, 2.2, 1.1), skip=())


def ailes():
    g = G("AilesDuMoulin")
    sails_into(g)
    return g


def moulin_complet():
    g = moulin_tour()
    with g.at(0, 33.0, -8.65):
        sails_into(g)
    return g


# ---------------------------------------------------------------------------------------------
RING_R = 122.0  # rayon de l'enceinte (comme l'existant)
SEG_DEG = 7.5   # 48 segments


def seg_frame(phi_deg):
    p = math.radians(phi_deg)
    t = (math.cos(p), 0.0, -math.sin(p))
    n = (math.sin(p), 0.0, math.cos(p))
    c = (RING_R * math.sin(p), 0.0, -RING_R + RING_R * math.cos(p))
    return c, t, n


class Fr:
    """Repère local d'un segment de rempart : u le long du mur, y en hauteur, k vers l'extérieur."""

    def __init__(self, g, phi):
        self.g = g
        self.c, self.t, self.n = seg_frame(phi)

    def P(self, u, y, k=0.0):
        return (self.c[0] + self.t[0] * u + self.n[0] * k, y, self.c[2] + self.t[2] * u + self.n[2] * k)

    def box(self, slot, u, y, k, su, sy, sk, skip=()):
        self.g.obox(slot, self.P(u, y, k), (su, sy, sk), (self.t, (0, 1, 0), self.n), skip)

    def _out(self, out):
        return (self.t[0] * out[0] + self.n[0] * out[2], out[1], self.t[2] * out[0] + self.n[2] * out[2])

    def quad(self, slot, pts, out):
        self.g.quad(slot, [self.P(*p) for p in pts], self._out(out))

    def poly(self, slot, pts, out):
        self.g.poly(slot, [self.P(*p) for p in pts], self._out(out))


def wall_segment(g, phi, free_l=False, free_r=False, buttress=True):
    f = Fr(g, phi)
    ends = ()  # joints fermés : le polygone s'ouvre en coin entre deux segments
    f.box("Stone", 0, 4.0, 0, 16.0, 18.0, 4.0, skip=("ny", "py") + ends)  # de -5 à 13
    f.box("Stone", 0, -1.5, 0, 16.0, 7.0, 4.9, skip=("ny",) + ends)  # empattement
    f.box("Trim", 0, 7.0, 0, 16.0, 0.5, 4.5, skip=ends)
    f.box("Trim", 0, 13.1, 0, 16.0, 0.7, 4.7, skip=("ny",) + ends)  # chemin de ronde
    for off in (-6.0, -2.0, 2.0, 6.0):  # créneaux : merlons, chaperons, meurtrières
        f.box("Stone", off, 14.7, 0, 3.0, 2.6, 4.2, skip=("ny",))
        f.box("Trim", off, 16.2, 0, 3.4, 0.4, 4.6, skip=("ny",))
        f.quad("Iron", [(off - 0.2, 14.0, 2.13), (off + 0.2, 14.0, 2.13), (off + 0.2, 15.6, 2.13), (off - 0.2, 15.6, 2.13)], (0, 0, 1))
    for sg in (1, -1):  # les deux faces : le rempart se voit de la ville comme du dehors
        for y in (-3.6, -0.6):  # assises du soubassement
            f.quad("StoneD", [(-7.8, y, sg * 2.47), (7.8, y, sg * 2.47), (7.8, y + 0.28, sg * 2.47), (-7.8, y + 0.28, sg * 2.47)], (0, 0, sg))
        for j in range(5):  # assises du fût, joints décalés
            y = 2.7 + j * 2.1
            f.quad("StoneD", [(-7.8, y, sg * 2.04), (7.8, y, sg * 2.04), (7.8, y + 0.26, sg * 2.04), (-7.8, y + 0.26, sg * 2.04)], (0, 0, sg))
            for q in range(2):
                u = -5.6 + ((q * 6.4 + (j % 2) * 3.2) % 11.5)
                f.quad("StoneD", [(u - 0.11, y + 0.26, sg * 2.04), (u + 0.11, y + 0.26, sg * 2.04), (u + 0.11, y + 2.1, sg * 2.04), (u - 0.11, y + 2.1, sg * 2.04)], (0, 0, sg))
    if buttress:  # contrefort
        f.box("Stone", 0, -1.0, 3.2, 3.0, 8.0, 2.6, skip=("ny", "nz"))
        f.box("Stone", 0, 5.5, 2.9, 2.6, 7.0, 1.8, skip=("ny", "nz"))
        f.box("Trim", 0, 9.2, 2.9, 2.9, 0.5, 2.0, skip=("ny", "nz"))
        f.quad("Stone", [(-1.3, 9.45, 3.9), (1.3, 9.45, 3.9), (1.3, 12.6, 2.0), (-1.3, 12.6, 2.0)], (0, 1, 1))
        for sg in (-1, 1):
            f.quad("Stone", [(sg * 1.3, 9.45, 3.9), (sg * 1.3, 9.45, 2.0), (sg * 1.3, 12.6, 2.0)], (sg, 0, 0))
    for off in (-4.0, 4.0):  # meurtrières encadrées
        f.box("Trim", off, 7.6, 2.05, 1.1, 3.6, 0.1, skip=("nz",))
        f.box("Iron", off, 7.6, 2.12, 0.5, 3.0, 0.1, skip=("nz",))
        f.box("Trim", off, 7.6, -2.05, 1.1, 3.6, 0.1, skip=("pz",))
        f.box("Iron", off, 7.6, -2.12, 0.5, 3.0, 0.1, skip=("pz",))


def tower_r(y):
    return 6.4 - (y + 5.0) * (0.9 / 24.0)


def wall_tower(g, phi=0.0, style="toit"):
    c, t, n = seg_frame(phi)
    cx, cz = c[0], c[2]
    rot = -math.pi / 8
    g.tube("StoneD", (cx, cz), 7.4, 6.5, -5.0, 0.5, 8, rot)
    g.tube("Stone", (cx, cz), 6.4, 5.5, -5.0, 19.0, 8, rot)
    for y in (4.0, 8.5, 13.0, 16.5):
        g.tube("StoneD", (cx, cz), tower_r(y) + 0.14, tower_r(y) + 0.14, y, y + 0.5, 8, rot)
    g.tube("Trim", (cx, cz), 5.5, 6.8, 19.0, 21.0, 8, rot)
    for i in range(8):  # corbeaux
        a = rot + (i + 0.5) / 8 * math.tau
        g.obox("Stone", (cx + math.cos(a) * 6.3, 19.6, cz + math.sin(a) * 6.3), (1.4, 1.5, 1.6), ((-math.sin(a), 0, math.cos(a)), (0, 1, 0), (math.cos(a), 0, math.sin(a))), skip=("ny",))
    if style == "toit":
        g.tube("Stone", (cx, cz), 6.8, 6.8, 21.0, 23.6, 8, rot)
        g.tube("Roof", (cx, cz), 7.6, 7.6, 23.6, 24.4, 8, rot)
        g.cone("Roof", (cx, cz), 7.6, 24.4, 33.5, 8, rot)
        for i in range(1, 5):
            y = 24.4 + i * 1.7
            rc = 7.6 * (33.5 - y) / 9.1
            g.tube("RoofB", (cx, cz), rc + 0.4, rc + 0.4, y, y + 0.4, 8, rot)
            g.tube("RoofB", (cx, cz), rc + 0.4, 7.6 * (33.5 - y - 1.0) / 9.1 + 0.02, y + 0.4, y + 1.0, 8, rot)
        top = 33.5
    else:  # hourds de bois en encorbellement
        g.tube("Stone", (cx, cz), 6.8, 6.8, 21.0, 21.6, 8, rot)
        g.tube("Wood", (cx, cz), 7.8, 7.8, 21.6, 26.0, 8, rot)
        g.tube("WoodD", (cx, cz), 7.95, 7.95, 21.6, 22.3, 8, rot)
        g.tube("WoodD", (cx, cz), 7.95, 7.95, 25.3, 26.0, 8, rot)
        for i in range(8):
            a = rot + (i + 0.5) / 8 * math.tau
            ap = 7.8 * math.cos(math.pi / 8)
            ax_ = ((-math.sin(a), 0, math.cos(a)), (0, 1, 0), (math.cos(a), 0, math.sin(a)))
            g.obox("Iron", (cx + math.cos(a) * (ap + 0.05), 23.9, cz + math.sin(a) * (ap + 0.05)), (1.5, 1.2, 0.2), ax_, skip=("nz",))
            g.obox("WoodD", (cx + math.cos(a) * (ap + 0.1), 23.9, cz + math.sin(a) * (ap + 0.1)), (0.3, 4.0, 0.3), ax_, skip=("nz",))
        g.tube("Roof", (cx, cz), 8.4, 8.4, 26.0, 26.8, 8, rot, cap_bot=False)
        g.cone("Roof", (cx, cz), 8.4, 26.8, 35.0, 8, rot)
        for i in range(1, 5):
            y = 26.8 + i * 1.6
            rc = 8.4 * (35.0 - y) / 8.2
            g.tube("RoofB", (cx, cz), rc + 0.4, rc + 0.4, y, y + 0.4, 8, rot)
            g.tube("RoofB", (cx, cz), rc + 0.4, 8.4 * (35.0 - y - 1.0) / 8.2 + 0.02, y + 0.4, y + 1.0, 8, rot)
        top = 35.0
    g.box("Iron", (cx, top + 1.2, cz), (0.16, 2.4, 0.16), skip=())
    g.box("Cloth", (cx + 0.9, top + 1.6, cz), (1.6, 0.9, 0.08), skip=())
    a5 = 5.45 * math.cos(math.pi / 8)
    for dx, dz in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        for y in (9.5, 15.0):
            px, pz = cx + dx * a5, cz + dz * a5
            if dz:
                g.quad("Iron", [(px - 0.3, y, pz + dz * 0.04), (px + 0.3, y, pz + dz * 0.04), (px + 0.3, y + 3.0, pz + dz * 0.04), (px - 0.3, y + 3.0, pz + dz * 0.04)], (0, 0, dz))
            else:
                g.quad("Iron", [(px + dx * 0.04, y, cz - 0.3), (px + dx * 0.04, y, cz + 0.3), (px + dx * 0.04, y + 3.0, cz + 0.3), (px + dx * 0.04, y + 3.0, cz - 0.3)], (dx, 0, 0))


def mur(k, tower=False, style="toit"):
    """k segments (1 à 3) alignés sur le cercle ; tower : tour au centre (k=3)."""
    g = G(("MurTour" + ("H" if style != "toit" else "") if tower else "Mur") + str(k))
    phis = [(j - (k - 1) / 2.0) * SEG_DEG for j in range(k)]
    for j, ph in enumerate(phis):
        wall_segment(g, ph, free_l=(j == 0), free_r=(j == k - 1), buttress=not (tower and j == k // 2))
    if tower:
        wall_tower(g, phis[k // 2], style)
    return g


def gate_tower(g, phi, hourds=True):
    c, t, n = seg_frame(phi)
    cx, cz = c[0], c[2]
    rot = -math.pi / 8
    S = 8
    R0, R1 = 8.2, 7.0
    g.tube("StoneD", (cx, cz), 9.2, 8.3, -5.0, 1.0, S, rot)
    g.tube("Stone", (cx, cz), R0, R1, -5.0, 22.0, S, rot)
    rr = lambda y: R0 - (y + 5.0) * (R0 - R1) / 27.0
    for y in (3.0, 8.0, 13.0, 18.0):
        g.tube("StoneD", (cx, cz), rr(y) + 0.14, rr(y) + 0.14, y, y + 0.5, S, rot)
    g.tube("Trim", (cx, cz), R1, R1 + 1.4, 22.0, 24.0, S, rot)
    for i in range(S):
        a = rot + (i + 0.5) / S * math.tau
        ax_ = ((-math.sin(a), 0, math.cos(a)), (0, 1, 0), (math.cos(a), 0, math.sin(a)))
        g.obox("Stone", (cx + math.cos(a) * (R1 + 0.9), 22.8, cz + math.sin(a) * (R1 + 0.9)), (1.5, 1.6, 1.7), ax_, skip=("ny",))
        ap = rr(10.0) * math.cos(math.pi / S)
        g.obox("Iron", (cx + math.cos(a) * (ap + 0.05), 11.0, cz + math.sin(a) * (ap + 0.05)), (0.5, 3.2, 0.1), ax_, skip=("nz",))
    if hourds:
        g.tube("Wood", (cx, cz), R1 + 1.9, R1 + 1.9, 24.0, 29.0, S, rot)
        g.tube("WoodD", (cx, cz), R1 + 2.05, R1 + 2.05, 24.0, 24.8, S, rot)
        g.tube("WoodD", (cx, cz), R1 + 2.05, R1 + 2.05, 28.2, 29.0, S, rot)
        for i in range(S):
            a = rot + (i + 0.5) / S * math.tau
            ap = (R1 + 1.9) * math.cos(math.pi / S)
            ax_ = ((-math.sin(a), 0, math.cos(a)), (0, 1, 0), (math.cos(a), 0, math.sin(a)))
            g.obox("Iron", (cx + math.cos(a) * (ap + 0.05), 26.6, cz + math.sin(a) * (ap + 0.05)), (1.6, 1.3, 0.2), ax_, skip=("nz",))
        g.tube("Roof", (cx, cz), R1 + 2.8, R1 + 2.8, 29.0, 30.0, S, rot, cap_bot=False)
        g.cone("Roof", (cx, cz), R1 + 2.8, 30.0, 42.0, S, rot)
        for i in range(1, 7):
            y = 30.0 + i * 1.6
            rc = (R1 + 2.8) * (42.0 - y) / 12.0
            g.tube("RoofB", (cx, cz), rc + 0.45, rc + 0.45, y, y + 0.45, S, rot)
            g.tube("RoofB", (cx, cz), rc + 0.45, (R1 + 2.8) * (42.0 - y - 1.0) / 12.0 + 0.02, y + 0.45, y + 1.0, S, rot)
        top = 42.0
    g.box("Iron", (cx, top + 1.4, cz), (0.18, 2.8, 0.18), skip=())
    g.box("Cloth", (cx + 1.1, top + 2.0, cz), (2.0, 1.1, 0.08), skip=())


def porte():
    """Porte de ville : deux tours à hourds, passage voûté, herse relevée, vantaux ouverts, corps de garde crénelé à mâchicoulis, bannières."""
    g = G("PorteBrechemoulin")
    for sgn in (-1, 1):
        gate_tower(g, sgn * SEG_DEG)
    f = Fr(g, 0.0)
    HW, YS, RAD = 6.0, 7.0, 6.0  # demi-largeur, naissance de l'arc, rayon
    K = 3.6  # demi-profondeur du corps de garde
    # piles et massif de part et d'autre du passage (de -5 à 13.4)
    for sg in (-1, 1):
        f.box("Stone", sg * 7.9, 4.2, 0, 3.8, 18.4, 2 * K, skip=("ny", "py", "nx" if sg < 0 else "px"))
        f.box("Trim", sg * 7.9, 13.6, 0, 4.2, 0.6, 2 * K + 0.4, skip=("ny",))
        f.box("StoneD", sg * 7.9, -4.0, 0, 4.2, 2.0, 2 * K + 0.8, skip=("ny",))
        for j in range(5):  # assises
            y = 1.6 + j * 2.2
            for kk, o in ((K + 0.03, 1), (-K - 0.03, -1)):
                f.quad("StoneD", [(sg * 7.9 - 1.8, y, kk), (sg * 7.9 + 1.8, y, kk), (sg * 7.9 + 1.8, y + 0.26, kk), (sg * 7.9 - 1.8, y + 0.26, kk)], (0, 0, o))
    # arc : voussoirs sur les deux faces, intrados, tympan
    nseg = 10
    for k in range(nseg):
        a0, a1 = math.pi * k / nseg, math.pi * (k + 1) / nseg
        ri, ro = RAD, RAD + 1.7
        for kk, o in ((K, 1), (-K, -1)):
            f.quad("Trim" if k % 2 else "Stone", [(math.cos(a0) * ri, YS + math.sin(a0) * ri, kk), (math.cos(a1) * ri, YS + math.sin(a1) * ri, kk),
                                                  (math.cos(a1) * ro, YS + math.sin(a1) * ro, kk), (math.cos(a0) * ro, YS + math.sin(a0) * ro, kk)], (0, 0, o))
        f.quad("StoneD", [(math.cos(a0) * ri, YS + math.sin(a0) * ri, -K), (math.cos(a1) * ri, YS + math.sin(a1) * ri, -K),
                          (math.cos(a1) * ri, YS + math.sin(a1) * ri, K), (math.cos(a0) * ri, YS + math.sin(a0) * ri, K)], (-math.cos((a0 + a1) / 2), -math.sin((a0 + a1) / 2), 0))
    for sg in (-1, 1):  # montants du passage
        f.quad("StoneD", [(sg * HW, -5.0, -K), (sg * HW, -5.0, K), (sg * HW, YS, K), (sg * HW, YS, -K)], (-sg, 0, 0))
    f.quad("StoneD", [(-HW, 0.05, -K), (HW, 0.05, -K), (HW, 0.05, K), (-HW, 0.05, K)], (0, 1, 0))
    f.quad("StoneD", [(-HW, 0.05, -K), (HW, 0.05, -K), (HW, 0.05, K), (-HW, 0.05, K)], (0, -1, 0))
    for kk, o in ((K - 0.02, 1), (-K + 0.02, -1)):  # écoinçons (deux triangles-éventails par côté)
        for sg in (-1, 1):
            pts = [(sg * (RAD + 1.7), YS + 0.0, kk), (sg * (RAD + 1.7), 15.2, kk), (0, 15.2, kk)]
            arc = [(sg * math.cos(math.pi * m / 10) * (RAD + 1.7) * 0 + sg * math.cos(math.pi * (m / 10) / 1.0 * 0.5 + 0.0) * (RAD + 1.7), YS + math.sin(math.pi * (m / 10) * 0.5) * (RAD + 1.7), kk) for m in range(11)]
            f.poly("Stone", pts + arc[::-1], (0, 0, o))
    f.box("Stone", 0, 17.6, 0, 2 * (HW + 3.8), 4.8, 2 * K, skip=("ny", "py"))  # corps de garde
    f.box("Trim", 0, 15.0, 0, 2 * (HW + 3.8) + 0.4, 0.5, 2 * K + 0.5, skip=("ny",))
    f.box("Trim", 0, 20.2, 0, 2 * (HW + 3.8) + 0.5, 0.7, 2 * K + 0.6, skip=("ny",))
    # clef d'arc et écu
    f.box("Trim", 0, YS + RAD + 0.9, K + 0.2, 1.4, 1.9, 0.5, skip=("ny", "nz"))
    f.poly("Cloth", [(-1.5, 16.2, K + 0.12), (1.5, 16.2, K + 0.12), (1.5, 18.2, K + 0.12), (0, 19.2, K + 0.12), (-1.5, 18.2, K + 0.12)][::-1], (0, 0, 1))
    f.poly("Glow", [(-0.7, 16.9, K + 0.2), (0.7, 16.9, K + 0.2), (0.7, 18.0, K + 0.2), (-0.7, 18.0, K + 0.2)], (0, 0, 1))
    # fenêtres du corps de garde
    for u in (-6.5, 6.5):
        f.box("Trim", u, 17.6, K + 0.15, 2.8, 3.4, 0.3, skip=("ny", "nz"))
        f.quad("Glass", [(u - 1.0, 16.2, K + 0.32), (u + 1.0, 16.2, K + 0.32), (u + 1.0, 19.0, K + 0.32), (u - 1.0, 19.0, K + 0.32)], (0, 0, 1))
        f.box("Wood", u, 17.6, K + 0.36, 0.14, 2.8, 0.05, skip=())
        for s2 in (-1, 1):
            f.box("Shut", u + s2 * 1.6, 17.6, K + 0.22, 1.0, 3.3, 0.14, skip=("nz",))
    # mâchicoulis : corbeaux sous le parapet et parapet en saillie
    for i in range(11):
        u = -9.0 + i * 1.8
        f.box("Stone", u, 20.8, K + 0.8, 1.1, 1.8, 1.6, skip=("ny", "nz"))
    f.box("Stone", 0, 22.2, K + 0.6, 2 * (HW + 3.8) + 0.8, 1.6, 2.0, skip=("ny",))
    f.box("Stone", 0, 22.2, -K + 0.2, 2 * (HW + 3.8) + 0.2, 1.6, 1.0, skip=("ny",))
    for i in range(7):
        u = -9.0 + i * 3.0
        f.box("Stone", u, 24.2, K + 0.6, 2.0, 2.6, 1.6, skip=("ny",))
        f.box("Trim", u, 25.7, K + 0.6, 2.4, 0.4, 2.0, skip=("ny",))
        f.box("Stone", u, 24.2, -K + 0.4, 2.0, 2.6, 1.2, skip=("ny",))
    # herse relevée (barreaux à pointes) et ses rainures
    for i in range(11):
        u = -5.0 + i
        yt = YS + math.sqrt(max(0.0, RAD * RAD - u * u)) - 0.2
        f.box("Iron", u, yt - 2.2, 1.4, 0.34, 4.6, 0.34, skip=("py",))
        f.quad("Iron", [(u - 0.17, yt - 4.5, 1.4), (u + 0.17, yt - 4.5, 1.4), (u, yt - 5.6, 1.4)], (0, 0, 1))
    f.box("Iron", 0, YS + 2.2, 1.4 + 0.3, 11.4, 0.3, 0.3, skip=())
    f.box("Iron", 0, YS + 5.0, 1.4 + 0.3, 8.0, 0.3, 0.3, skip=())
    # vantaux ouverts plaqués sur les montants, ferrures
    for sg in (-1, 1):
        f.box("Door", sg * (HW - 0.4), 4.0, 0.2, 0.5, 8.6, 5.6, skip=("ny",))
        for y in (1.2, 4.0, 6.8):
            f.box("Iron", sg * (HW - 0.78), y, 0.2, 0.12, 0.45, 5.7, skip=())
        f.box("WoodD", sg * (HW - 0.78), 4.0, 2.4, 0.12, 8.0, 0.5, skip=())
    # bannières et lanternes
    for u in (-3.6, 3.6):
        f.box("Cloth", u, 11.0, K + 0.5, 2.6, 7.0, 0.14, skip=())
        f.box("Wood", u, 14.6, K + 0.7, 3.2, 0.3, 0.3, skip=())
        f.quad("Glow", [(u - 0.6, 10.0, K + 0.62), (u + 0.6, 10.0, K + 0.62), (u + 0.6, 12.0, K + 0.62), (u - 0.6, 12.0, K + 0.62)], (0, 0, 1))
        f.box("Iron", u + 0.0, 9.9, K + 0.5, 0.3, 0.3, 0.3, skip=()) if False else None
    for u in (-HW - 0.9, HW + 0.9):
        f.box("Iron", u, 11.8, K + 0.9, 0.2, 0.2, 1.8, skip=())
        f.box("Glow", u, 11.0, K + 1.6, 0.8, 1.0, 0.8, skip=())
    return g


BUILD = {"guilde": guilde, "moulin": moulin_complet, "ailes": ailes, "mur3": lambda: mur(3), "murtour3": lambda: mur(3, True), "murtourh3": lambda: mur(3, True, "hourds"), "porte": porte}


def stage(name, fn, x, colors=None):
    g = fn()
    return g.build((x, 0, 0), colors)


def sheet(models, path, title):
    """Planche : face, trois quarts, distance de jeu avec humain de 5 studs, arrière."""
    os.makedirs(os.path.dirname(path), exist_ok=True)
    tmp = []
    for name, g in models:
        w = g.size_hint[0]
        d = g.size_hint[1]
        h = g.size_hint[2]
        shots = [
            ("face", 0, max(w, h) * 1.9, h * 0.55, h * 0.45, 45),
            ("34", 38, max(w, d, h) * 1.9, h * 0.6, h * 0.42, 45),
            ("jeu25", 16, d / 2 + 25, 7.5, 7.0, 28),
            ("arriere", 180 - 28, max(w, h) * 1.9, h * 0.55, h * 0.45, 45),
        ]
        for tag, az, dist, ch, lh, lens in shots:
            L.clear_scene()
            root, info = g.build((0, 0, 0))
            hum = G("Humain")
            hx = 0.35 * w
            hum.box("Wood", (hx, 0.9 + 1.0, -d / 2 - 4.5), (1.3, 1.8, 0.8))
            hum.box("Wall", (hx, 2.9 + 0.5, -d / 2 - 4.5), (1.9, 2.0, 1.0))
            hum.box("Roof", (hx, 4.4 + 0.5, -d / 2 - 4.5), (1.1, 1.1, 1.1))
            hum.build((0, 0, 0))
            cam, tgt = L.view_cam((0, 0, 0), dist, az, ch, lh)
            p = os.path.join(os.path.dirname(path), f"_t_{name}_{tag}.png")
            L.render_view(p, tgt, cam, lens=lens, res=(450, 400))
            tmp.append(p)
    # l'assemblage de la planche se fait hors Blender (PIL) : python art/blender/premium_mm_compose.py <planche.png>
    with open(path + '.tiles', 'w', encoding='utf-8') as f:
        f.write('\n'.join(tmp))


def export_all():
    """Exporte 2 lots GLB à couleurs par sommet (sRGB brut, contrat brief_villes) et le manifeste (boîtes englobantes pour l'installeur).
    Pièces par modèle : Mur_<nom>, Toit_<nom>, Vitres_<nom> ; les ailes tiennent en une seule pièce Voile_<nom>."""
    L.clear_scene()
    mill_cols = {"Roof": (176, 72, 50), "Wall": (232, 206, 164), "Stone": (150, 140, 124), "Wood": (104, 72, 48), "Shut": (60, 96, 110)}
    gate_cols = {"Cloth": (126, 44, 40)}
    sail_cols = {"Wood": (110, 78, 50), "Cloth": (232, 222, 196)}
    sails_piece = {s_: "Voile" for s_ in L.PAL}
    lots = {
        "lot01": [("GuildeDesEnclumes", guilde, None, None), ("MoulinBrechemoulin", moulin_tour, mill_cols, None), ("AilesDuMoulin", ailes, sail_cols, sails_piece)],
        "lot02": [("Mur1", lambda: mur(1), None, None), ("Mur2", lambda: mur(2), None, None), ("Mur3", lambda: mur(3), None, None), ("MurTour3", lambda: mur(3, True), None, None),
                  ("MurTourH3", lambda: mur(3, True, "hourds"), None, None),
                  ("PorteBrechemoulin", porte, gate_cols, None)],
    }
    manifest = {}
    for lot, items in lots.items():
        roots = []
        for i, (name, fn, cols, pieces) in enumerate(items):
            g = fn()
            pal = dict(L.PAL)
            pal.update(cols or {})
            root, info = L.build_vc(g, name, pal, (i * 90, 0, 0), pieces=pieces, seed=7 + i, linear=False)
            bb = info["bbox"]
            info["center"] = [round((bb["min"][k] + bb["max"][k]) / 2, 3) for k in range(3)]
            info["size"] = [round(bb["max"][k] - bb["min"][k], 3) for k in range(3)]
            info["lot"] = lot
            manifest[name] = info
            roots.append(root)
            print("EXPORT", lot, name, "tris", info["tris"], "pieces", info["pieces"], "taille", info["size"])
        os.makedirs(L.EXPORT, exist_ok=True)
        path = os.path.join(L.EXPORT, f"maisons_moulin_{lot}.glb")
        size = L.export_lot_vc(roots, path)
        print("GLB", path, size)
    L.write_json(os.path.join(L.EXPORT, "manifest.json"), manifest)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    only = None
    if "--only" in argv:
        only = argv[argv.index("--only") + 1].split(",")
    if "--export" in argv:
        export_all()
        return
    names = only or list(BUILD)
    models = []
    for n in names:
        g = BUILD[n]()
        _, info = g.build((0, 0, 0))
        g.size_hint = (info["size"][0], info["size"][2], info["size"][1])
        print("MODELE", n, "tris", info["tris"], "pieces", info["pieces"], "taille", info["size"], "centre", info["center"])
        models.append((n, g))
    if "--sheet" in argv:
        sheet(models, os.path.join(L.PREVIEW, "_".join(names) + ".png"), "")


if __name__ == "__main__":
    main()
