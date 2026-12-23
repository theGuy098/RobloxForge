"""Famille `campagne` : chalets, ermitages, fermes, grandes maisons de campagne, manoirs (générateur à graine fixe).

Usage (depuis la racine, Git Bash) :
  BL="/c/Program Files/Blender Foundation/Blender 5.3/blender.exe"
  bash tools/verrou_blender.sh "$BL" --background --python art/blender/premium_campagne.py -- --pilot            # 8 pilotes + planches
  bash tools/verrou_blender.sh "$BL" --background --python art/blender/premium_campagne.py -- --all --sheets     # 120 + exports + planches
Contrat (docs/brief_villes.md) : 1 stud = 1 unité, façade de porte sur le bord avant (-Z), pivot au sol au centre de l'emprise,
emprise multiple de 4, étage 11, porte 7,5. Sortie : 3 pièces (Mur_<id>, Toit_<id>, Vitres_<id>) à couleurs par sommet
+ version lointaine Loin_<id> (1 pièce, <= 120 triangles). Repère de modélisation : Roblox local (voir premium_mm_lib.py).
"""
import math
import os
import bpy
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import premium_mm_lib as L  # noqa: E402
from premium_mm_lib import G  # noqa: E402

FC = 11.0   # hauteur d'étage (contrat)
F0 = 1.0    # dessus du plancher / seuil
DOOR_H = 7.5
FAMILY = "campagne"
FAR_DY = 40.0  # décalage de la version lointaine dans la scène (Blender y)

# ------------------------------------------------------------------ palettes
WALLS = [(226, 210, 178), (222, 190, 132), (224, 176, 152), (190, 202, 176), (188, 200, 208), (238, 232, 218), (214, 196, 160), (232, 214, 150)]
STONES = [(150, 146, 138), (166, 150, 128), (140, 138, 132), (176, 164, 140), (128, 126, 122)]
BRICKS = [(170, 92, 68), (150, 80, 62), (184, 108, 76), (136, 74, 60)]
WOODS = [(132, 90, 58), (150, 106, 66), (118, 80, 52), (140, 98, 62), (108, 78, 54)]
SHUTS = [(60, 86, 100), (120, 48, 40), (54, 84, 66), (96, 66, 44), (74, 66, 110), (180, 150, 70)]
DOORS = [(96, 62, 40), (60, 86, 100), (120, 48, 40), (54, 84, 66), (150, 110, 60)]
ROOFS = {"ardoise": [(84, 90, 102), (68, 72, 84), (92, 96, 104)], "tuile": [(190, 88, 56), (168, 70, 48), (200, 108, 64), (176, 80, 60)],
         "chaume": [(196, 170, 98), (172, 148, 86), (184, 156, 100)], "mousse": [(96, 110, 82), (86, 104, 80)],
         "bardeau": [(120, 90, 64), (104, 78, 58), (136, 100, 70)], "cuivre": [(86, 126, 112), (92, 130, 104)]}
TRIMS = [(222, 214, 196), (210, 200, 178), (198, 190, 170)]


def pick(r, seq):
    return seq[r.randrange(len(seq))]


def make_pal(r, kind):
    wall = pick(r, WALLS)
    stone = pick(r, STONES if kind != "ferme" or r.random() < 0.6 else BRICKS)
    roofkind = {"chalet": ["bardeau", "ardoise", "mousse", "chaume"], "ermitage": ["chaume", "mousse", "ardoise", "bardeau"],
                "ferme": ["tuile", "tuile", "chaume", "ardoise", "bardeau"], "maison": ["ardoise", "tuile", "tuile", "cuivre", "bardeau"],
                "manoir": ["ardoise", "tuile", "tuile", "cuivre"]}[kind]
    rk = pick(r, roofkind)
    roof = pick(r, ROOFS[rk])
    wood = pick(r, WOODS)
    pal = {"Wall": wall, "Stone": stone, "Trim": pick(r, TRIMS), "Brick": pick(r, BRICKS), "Wood": wood, "Iron": (50, 52, 58), "Cloth": (150, 60, 50),
           "Glow": (255, 170, 80), "Shut": pick(r, SHUTS), "Door": pick(r, DOORS), "Moss": (98, 122, 70), "Roof": roof,
           "RoofB": tuple(int(c * 0.76) for c in roof), "Glass": (250, 214, 140),
           "WoodD": tuple(int(c * 0.68) for c in wood), "StoneD": tuple(int(c * 0.80) for c in stone), "Water": (92, 150, 178), "Ivy": (72, 116, 60), "Hay": (216, 186, 100)}
    return pal, rk


# ------------------------------------------------------------------ constructeur
class B:
    def __init__(self, bid, kind, seed, level=0):
        self.id, self.kind, self.seed, self.level = bid, kind, seed, level
        self.rnd = random.Random(seed)
        self.g = G(bid)
        self.g.under = True
        self.pal, self.roofkind = make_pal(self.rnd, kind)
        self.g.edge_slot = "Trim" if self.rnd.random() < 0.6 else "Wood"
        self.g.fascia = "Wood" if self.rnd.random() < 0.6 else "Trim"
        self.pal["Glass"] = (250, 214, 140) if self.rnd.random() < 0.4 else (138, 182, 214)
        self.wings = []
        self.sig = []
        self.door = (0.0, 0.0)
        self.chim = []
        self.notes = []

    # fenêtre avec dégradation par niveau (budget de triangles)
    def win(self, face, w, d, u, v, ww=2.8, hh=4.4, shut=True, sill=True, tall=False):
        lv = self.level
        r = self.rnd
        self.g.window(face, w, d, u, v, ww=ww, hh=hh + (1.2 if tall else 0), shutters=shut and lv < 2, sill=sill and lv < 1,
                      lintel=lv < 1 and r.random() < 0.6, flower=lv < 1 and r.random() < 0.22)

    def wing(self, cx, cz, w, d, floors, ridge, roof, pitch, gslot, uslot, door_u=None, hidden=(), jetty=0.0, timber=False, ox=1.3, oz=1.5,
             windows=True, fh=FC, corner=True, win_style=None, tall_ground=False, base=True):
        g, r = self.g, self.rnd
        top = F0 + floors * fh
        rec = dict(cx=cx, cz=cz, w=w, d=d, floors=floors, top=top, ridge=ridge, roof=roof, pitch=pitch, door_u=door_u, fh=fh, jetty=jetty)
        self.notes.append(("wg", w, d, floors, roof, ridge, pitch, gslot, uslot, bool(timber), jetty > 0))
        self.wings.append(rec)
        with g.at(cx, 0, cz):
            if base:
                g.box("Stone", (0, -1.0, 0), (w + 0.8, 4.0, d + 0.8), skip=("ny",))
            g.box(gslot, (0, F0 + fh / 2, 0), (w, fh, d), skip=("ny", "py"))
            for f in range(1, floors):
                jj = jetty
                g.box("Wood", (0, F0 + f * fh, 0), (w + jj + 0.5, 0.7, d + jj + 0.5), skip=("ny",))
                g.box(uslot, (0, F0 + f * fh + fh / 2 + 0.35, 0), (w + jj, fh - 0.7, d + jj), skip=("ny", "py"))
            if corner:
                for sx in (-1, 1):
                    for sz in (-1, 1):
                        g.box("Wood" if timber or gslot == "Wall" else "Trim", (sx * (w / 2 + 0.02), F0 + (top - F0) / 2, sz * (d / 2 + 0.02)),
                              (0.8, top - F0, 0.8), skip=("ny", "py"))
            if timber:
                self.frame_timber(w, d, floors, fh, jetty, hidden, gslot, uslot)
            if windows:
                for face in ("front", "back", "left", "right"):
                    if face in hidden:
                        continue
                    Lf = w if face in ("front", "back") else d
                    n = max(1, int(Lf // 6.0))
                    for f in range(floors):
                        jj = jetty if f > 0 else 0.0
                        for i in range(n):
                            u = -Lf / 2 + (i + 0.5) * Lf / n
                            if face == "front" and f == 0 and door_u is not None and abs(u - door_u) < 3.7:
                                continue
                            if face != "front" and f == 0 and r.random() < 0.3:
                                continue
                            v = F0 + f * fh + fh * 0.56 + (0.35 if f else 0.0)
                            self.win(face, w + jj, d + jj, u, v, shut=(win_style != "bare"), tall=tall_ground and f == 0)
            if door_u is not None:
                g.door("front", w, d, door_u, v0=F0, ww=3.8, hh=DOOR_H, slot_frame="Trim")
            self.roof_of(rec, gslot, uslot, ox, oz)
        return rec

    def frame_timber(self, w, d, floors, fh, jetty, hidden, gslot, uslot):
        """Colombage : sablière, lisse, poteaux et décharges en bois sombre sur l'enduit, sur les quatre faces."""
        g, r = self.g, self.rnd
        for face in ("front", "back", "left", "right"):
            if face in hidden:
                continue
            Lf = w if face in ("front", "back") else d
            for f in range(floors):
                if (gslot if f == 0 else uslot) != "Wall":
                    continue
                jj = jetty if f > 0 else 0.0
                v0 = F0 + f * fh + (0.7 if f else 0.0)
                v1 = F0 + (f + 1) * fh - 0.05
                n = max(2, int(Lf // 4.0))
                o = 0.1
                g.flat("Wood", face, w + jj, d + jj, -Lf / 2, Lf / 2, v0, v0 + 0.55, o)
                g.flat("Wood", face, w + jj, d + jj, -Lf / 2, Lf / 2, v1 - 0.55, v1, o)
                for i in range(1, n):
                    u = -Lf / 2 + i * Lf / n
                    g.flat("Wood", face, w + jj, d + jj, u - 0.22, u + 0.22, v0, v1, o)
                if self.level < 2:
                    for i in range(n):
                        if r.random() < 0.7:
                            ua, ub = -Lf / 2 + i * Lf / n, -Lf / 2 + (i + 1) * Lf / n
                            sg = 1 if (i + f) % 2 == 0 else -1
                            ya, yb = v0 + 0.5, v1 - 0.5
                            if sg < 0:
                                ua, ub = ub, ua
                            pa, pb = g.fpt(face, w + jj, d + jj, ua + sg * 0.3, ya, o), g.fpt(face, w + jj, d + jj, ub - sg * 0.3, yb, o)
                            hw = 0.2
                            q = [g.fpt(face, w + jj, d + jj, ua + sg * 0.3 - hw, ya, o), g.fpt(face, w + jj, d + jj, ua + sg * 0.3 + hw, ya, o),
                                 g.fpt(face, w + jj, d + jj, ub - sg * 0.3 + hw, yb, o), g.fpt(face, w + jj, d + jj, ub - sg * 0.3 - hw, yb, o)]
                            g.quad("Wood", q, g.NORM[face])

    def roof_of(self, rec, gslot, uslot, ox, oz):
        g, w, d = self.g, rec["w"], rec["d"]
        y0 = rec["top"] + 0.2
        kind = rec["roof"]
        wall_slot = uslot if rec["floors"] > 1 else gslot
        if kind == "gable":
            if rec["ridge"] == "x":
                g.gable(w, d, y0, rec["pitch"] * d / 2, ox, oz, 0.7, "Roof", wall_slot, bands=max(3, int(math.hypot(d / 2 + oz, rec["pitch"] * d / 2) / 1.5)))
                rec["rh"] = rec["pitch"] * d / 2
            else:
                with g.at(0, 0, 0, 90):
                    g.gable(d, w, y0, rec["pitch"] * w / 2, ox, oz, 0.7, "Roof", wall_slot, bands=max(3, int(math.hypot(w / 2 + oz, rec["pitch"] * w / 2) / 1.5)))
                rec["rh"] = rec["pitch"] * w / 2
        elif kind == "hip":
            if w >= d:
                g.hip(w, d, y0, rec["pitch"] * d / 2, ox)
                rec["rh"] = rec["pitch"] * d / 2
            else:
                with g.at(0, 0, 0, 90):
                    g.hip(d, w, y0, rec["pitch"] * w / 2, ox)
                rec["rh"] = rec["pitch"] * w / 2
        rec["y0"] = y0

    # ---- accessoires
    def chimney(self, rec, x=None, z=0.0, body=None, tall=2.4, size=2.4):
        r = self.rnd
        self.notes.append(("ch", body, size))
        if x is None:
            span = (rec["w"] if rec["ridge"] == "x" else rec["d"]) / 2 - 2.5
            x = r.uniform(-span, span)
        px, pz = (x, 0.0) if rec["ridge"] == "x" else (0.0, x)
        with self.g.at(rec["cx"], 0, rec["cz"]):
            self.g.chimney(px, pz, rec["y0"] - 2.0, rec["y0"] + rec["rh"] + tall, size, size, body=body or ("Brick" if r.random() < 0.5 else "Stone"))
        self.chim.append((rec["cx"] + px, rec["cz"] + pz, rec["y0"] + rec["rh"] + tall))

    def porch(self, rec, kind, u):
        self.notes.append(("po", kind))
        g, w, d = self.g, rec["w"], rec["d"]
        zf = rec["cz"] - d / 2
        y_top = F0 + DOOR_H + 1.3
        with g.at(rec["cx"] + u, 0, zf):
            if kind == "canopy":
                for sx in (-1, 1):
                    g.box("Wood", (sx * 2.5, (y_top + F0) / 2 - 0.3, -2.2), (0.4, y_top - F0, 0.4), skip=("ny", "py"))
                g.quad2("Roof", [(-3.3, y_top + 0.5, 0), (3.3, y_top + 0.5, 0), (3.3, y_top - 0.2, -3.0), (-3.3, y_top - 0.2, -3.0)], (0, 1, -0.3))
                g.quad("Roof", [(-3.3, y_top - 0.2, -3.0), (3.3, y_top - 0.2, -3.0), (3.3, y_top - 0.6, -3.0), (-3.3, y_top - 0.6, -3.0)], (0, 0, -1))
                for sx in (-1, 1):
                    g.quad("Roof", [(sx * 3.3, y_top + 0.5, 0), (sx * 3.3, y_top - 0.2, -3.0), (sx * 3.3, y_top - 0.6, -3.0), (sx * 3.3, y_top + 0.1, 0)], (sx, 0, 0))
            elif kind == "gable":
                for sx in (-1, 1):
                    g.box("Wood", (sx * 2.6, (y_top + F0) / 2 - 0.4, -3.4), (0.5, y_top - F0 - 0.8, 0.5), skip=("ny", "py"))
                g.box("Wood", (0, y_top - 0.5, -3.4), (5.8, 0.5, 0.5), skip=("ny",))
                with g.at(0, y_top - 0.2, -1.7, 90):
                    g.gable(3.4, 5.4, 0.0, 2.0, 0.5, 0.5, 0.45, "Roof", "Wall", bands=1)
                g.box("Stone", (0, 0.1, -2.2), (6.2, 1.2, 4.0), skip=("ny",))
            elif kind == "columns":
                for sx in (-1, 1):
                    g.tube("Trim", (sx * 3.0, -3.6), 0.55, 0.45, F0, F0 + DOOR_H + 2.2, 6, 0.0, cap_top=True)
                g.box("Trim", (0, F0 + DOOR_H + 2.6, -2.2), (7.6, 0.7, 4.6), skip=("ny",))
                g.box("Stone", (0, 0.1, -2.2), (7.6, 1.2, 4.6), skip=("ny",))
                g.box("Stone", (0, F0 + DOOR_H + 3.4, -2.2), (7.8, 0.7, 4.8), skip=("ny",))

    def dormers(self, rec, n, slot="Wall"):
        self.notes.append(("do", n))
        g = self.g
        if rec["ridge"] != "x" or rec["roof"] != "gable":
            return
        w, d = rec["w"], rec["d"]
        for i in range(n):
            x = -w / 2 + (i + 0.5) * w / n
            zz = -d / 2 + d * 0.22
            y_roof = rec["y0"] + rec["rh"] * 0.44
            with g.at(rec["cx"] + x, 0, rec["cz"]):
                g.box(slot, (0, y_roof + 1.4, zz), (3.4, 3.4, 2.2), skip=("ny", "py", "pz"))
                g.window("front", 3.4, 2 * (-zz) + 2.2, 0.0, y_roof + 1.5, ww=1.5, hh=2.0, shutters=False, sill=False)
            with g.at(rec["cx"] + x, y_roof + 3.1, rec["cz"] + zz, 90):
                g.gable(2.4, 3.4, 0.0, 1.8, 0.4, 0.5, 0.35, "Roof", slot)

    def balcony(self, rec, f, width, depth=3.2):
        self.notes.append(("ba", f, width))
        g, d = self.g, rec["d"]
        y = F0 + f * rec["fh"]
        with g.at(rec["cx"], 0, rec["cz"] - d / 2):
            g.box("Wood", (0, y + 0.1, -depth / 2), (width, 0.5, depth), skip=("ny",))
            n = max(3, int(width // 2.4))
            for i in range(n + 1):
                x = -width / 2 + 0.25 + i * (width - 0.5) / n
                g.box("Wood", (x, y + 1.6, -depth + 0.3), (0.28, 2.6, 0.28), skip=("ny", "py"))
            g.box("Wood", (0, y + 3.0, -depth + 0.3), (width, 0.35, 0.4), skip=("ny",))
            for sx in (-1, 1):
                g.box("Wood", (sx * (width / 2 - 0.25), y + 1.6, -depth / 2), (0.28, 2.6, depth), skip=("ny", "py"))

    def lean_to(self, rec, side, depth, h):
        """Appentis contre un pignon ou le dos (side : left right back)."""
        self.notes.append(("lt", side))
        g = self.g
        w, d = rec["w"], rec["d"]
        if side == "back":
            span, cx, cz = w * 0.8, rec["cx"], rec["cz"] + d / 2 + depth / 2
        else:
            span, cx, cz = d * 0.7, rec["cx"] + (w / 2 + depth / 2) * (1 if side == "right" else -1), rec["cz"]
        with g.at(cx, 0, cz, 0 if side == "back" else 90 if side == "left" else -90):
            sw, sd = span, depth
            g.box("Wood", (0, F0 + h / 2 - 0.5, 0), (sw, h - 0.4, sd), skip=("ny", "py"))
            g.quad2("Roof", [(-sw / 2 - 0.5, F0 + h, sd / 2 + 0.6 if side != "back" else sd / 2 + 0.6), (sw / 2 + 0.5, F0 + h, sd / 2 + 0.6),
                            (sw / 2 + 0.5, F0 + h + 2.2, -sd / 2 - 0.2), (-sw / 2 - 0.5, F0 + h + 2.2, -sd / 2 - 0.2)], (0, 1, 0.4))
            for i in range(3):
                g.box("Wood", (-sw / 3 + i * sw / 3, F0 + h * 0.4, sd / 2 + 0.05), (0.5, h * 0.8, 0.3), skip=("ny",))

    def tower(self, cx, cz, r, h, sides, roof_h, wall="Stone", rot=-math.pi / 8):
        self.notes.append(("tw", sides, r, h, roof_h))
        g = self.g
        g.tube(wall, (cx, cz), r, r * 0.9, -3.0, h, sides, rot)
        g.tube("Trim", (cx, cz), r * 0.9, r * 1.18, h, h + 1.4, sides, rot)
        g.tube("Roof", (cx, cz), r * 1.3, r * 1.3, h + 1.4, h + 2.2, sides, rot)
        g.cone("Roof", (cx, cz), r * 1.3, h + 2.2, h + 2.2 + roof_h, sides, rot)
        g.box("Iron", (cx, h + 2.2 + roof_h + 1.1, cz), (0.16, 2.2, 0.16), skip=())
        a = r * 0.93 * math.cos(math.pi / sides)
        for yy in (F0 + 6.0, h - 5.0):
            for dx, dz in ((0, -1), (1, 0), (-1, 0)):
                px, pz = cx + dx * a, cz + dz * a
                if dz:
                    g.quad("Glass", [(px - 0.45, yy, pz - 0.04), (px + 0.45, yy, pz - 0.04), (px + 0.45, yy + 2.8, pz - 0.04), (px - 0.45, yy + 2.8, pz - 0.04)], (0, 0, -1))
                else:
                    g.quad("Glass", [(px + dx * 0.04, yy, cz - 0.45), (px + dx * 0.04, yy, cz + 0.45), (px + dx * 0.04, yy + 2.8, cz + 0.45), (px + dx * 0.04, yy + 2.8, cz - 0.45)], (dx, 0, 0))

    def woodpile(self, x, z):
        self.notes.append(("wp",))
        g = self.g
        for i in range(3):
            for k in range(3 - i):
                g.box("Wood", (x + (k - (2 - i) / 2) * 0.9, F0 + 0.4 + i * 0.8, z), (0.85, 0.75, 2.6), skip=("ny",))

    def finish_info(self):
        xs = [(wg["cx"] - wg["w"] / 2, wg["cx"] + wg["w"] / 2) for wg in self.wings]
        zs = [(wg["cz"] - wg["d"] / 2, wg["cz"] + wg["d"] / 2) for wg in self.wings]
        return min(a for a, b in xs), max(b for a, b in xs), min(a for a, b in zs), max(b for a, b in zs)


# ------------------------------------------------------------------ recentrage (pivot au centre de l'emprise)
def recentre(b):
    x0, x1, z0, z1 = b.finish_info()
    cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
    return cx, cz, x1 - x0, z1 - z0


def build_house(kind, seed, level=0):
    """Construit un bâtiment de la famille dans un repère local ; renvoie B."""
    return GEN[kind](seed, level)


# ------------------------------------------------------------------ types
def stairs_ext(b, rec, side):
    """Escalier extérieur plein en bois le long de la façade, vers un balcon (étage 1)."""
    g = b.g
    b.notes.append(("st", side))
    n = 8
    w, d = rec["w"], rec["d"]
    x0 = side * (w / 2 - 1.0)
    with g.at(rec["cx"], 0, rec["cz"] - d / 2):
        for k in range(n):
            h = (k + 1) * (rec["fh"] / n)
            g.box("Wood", (x0 - side * (k + 0.5) * 1.1, F0 + h / 2, -1.6), (1.1, h, 2.6), skip=("ny",))
        g.box("Wood", (x0 - side * (n + 0.5) * 1.1 + side * 0.2, F0 + rec["fh"] / 2, -1.6), (0.3, rec["fh"] + 2.0, 2.8), skip=("ny",))


def gen_chalet(seed, level):
    b = B(f"chalet_{seed}", "chalet", seed, level)
    r, g = b.rnd, b.g
    w, d = pick(r, (8, 12, 12, 16, 20)), pick(r, (8, 12, 12))
    fl = pick(r, (1, 1, 2, 2))
    if fl == 2:
        w, d = max(w, 12), max(d, 12)
    ridge = "z" if r.random() < 0.4 else "x"
    if ridge == "z" and w > d:
        w, d = d, w
    rf = "hip" if (ridge == "x" and r.random() < 0.18) else "gable"
    gs = "Stone" if r.random() < 0.7 else pick(r, ("Wall", "Wood"))
    us = "Wood" if r.random() < 0.7 else "Wall"
    du = pick(r, (0.0, -w / 4, w / 4)) if ridge == "x" else 0.0
    pitch = pick(r, (0.36, 0.45, 0.55, 0.7)) if fl == 1 else pick(r, (0.4, 0.5, 0.6))
    rec = b.wing(0, 0, w, d, fl, ridge, rf, pitch, gs, us, door_u=du, timber=(us == "Wall" or r.random() < 0.25), ox=2.2, oz=2.6, jetty=0.0 if fl == 1 else pick(r, (0.0, 0.6, 1.0)))
    plan = r.choice(("rect", "rect", "L", "wing", "T")) if d >= 8 else "rect"
    if plan in ("L", "T") and ridge == "x" and rf == "gable":
        ww, wd = pick(r, (8, 12)), pick(r, (8, 12))
        ox_ = -(w - ww) / 2 if plan == "L" and r.random() < 0.5 else ((w - ww) / 2 if plan == "L" else 0.0)
        b.wing(ox_, d / 2 + wd / 2, ww, wd, max(1, fl - 1) if fl > 1 else 1, "z", "gable", pitch, gs, us, hidden=("front",), ox=1.8, oz=2.2)
    elif plan == "wing":
        ww = pick(r, (8, 12))
        side = r.choice((-1, 1))
        b.wing(side * (w / 2 + ww / 2), 0, ww, d, 1, "x" if ridge == "x" else "z", "gable", 0.45, gs, us, hidden=("left" if side > 0 else "right",), ox=1.6, oz=2.0)
    if fl > 1 and r.random() < 0.8:
        bw = min(w - 1.0, pick(r, (6.0, 8.0, 10.0))) if ridge == "x" else w - 1.0
        b.balcony(rec, 1, bw)
        if r.random() < 0.35 and w >= 12:
            stairs_ext(b, rec, r.choice((-1, 1)))
    b.chimney(rec, size=2.6, body="Stone")
    if r.random() < 0.55:
        b.woodpile(r.choice((-1, 1)) * (w / 2 - 2.0), -d / 2 - 1.8)
    if r.random() < 0.45:
        b.lean_to(rec, r.choice(("left", "right", "back")), 4.0, 6.5)
    if r.random() < 0.4:
        b.porch(rec, r.choice(("canopy", "gable")), du)
    b.sig = [("chalet", w, d, fl, ridge, rf, gs, us, plan)]
    return b


def gen_ermitage(seed, level):
    b = B(f"ermitage_{seed}", "ermitage", seed, level)
    r, g = b.rnd, b.g
    v = r.choice(("cabane", "tour", "chapelle", "abri", "grotte", "calvaire", "cabane"))
    pal = b.pal
    if v == "tour":
        rad = pick(r, (3.2, 4.0))
        h = pick(r, (13.0, 17.0))
        b.tower(0, 0, rad, h, 6, pick(r, (6.0, 8.0)), wall="Stone", rot=-math.pi / 6)
        with g.at(0, 0, 0):
            g.door("front", 2 * rad * 0.84, 2 * rad * 0.84, 0.0, v0=F0, ww=2.8, hh=6.2, slot_frame="Stone")
        b.wings.append(dict(cx=0, cz=0, w=8, d=8, floors=1, top=h, ridge="x", roof="cone", pitch=1, door_u=0, fh=FC, rh=8.0, y0=h + 2.2))
        b.door = (0.0, -4.0)
        g.box("Stone", (rad + 1.2, F0 + 0.3, -rad - 0.5), (2.0, 1.0, 1.2))
        if r.random() < 0.7:
            b.lean_to(dict(cx=0, cz=0, w=8, d=8), "right", 3.0, 5.0)
        b.sig = [("ermitage", v, rad, h)]
        return b
    if v in ("grotte", "calvaire"):
        return ermitage_special(b, v)
    w, d = pick(r, (8, 8, 12)), pick(r, (8, 8, 12))
    if v == "cabane" and d > w:
        w, d = d, w
    ridge = "x" if w >= d else "z"
    fl = 1
    rec = b.wing(0, 0, w, d, fl, ridge, "gable", pick(r, (0.55, 0.7, 0.85)), "Stone", "Stone", door_u=0.0, ox=1.0, oz=1.2, fh=9.5 if v != "chapelle" else 11.0, win_style="bare", corner=False)
    if v == "chapelle":
        # clocheton en façade : deux piliers, arc et petite cloche
        with g.at(0, 0, 0):
            g.box("Stone", (0, rec["top"] + rec["rh"] + 1.8, -d / 2 + 0.6), (3.2, 3.6, 1.2), skip=("ny",))
            g.box("Iron", (0, rec["top"] + rec["rh"] + 2.0, -d / 2 + 0.2), (1.0, 1.2, 0.6))
            g.quad("Stone", [(-1.8, rec["top"] + rec["rh"] + 3.6, -d / 2 + 0.6), (1.8, rec["top"] + rec["rh"] + 3.6, -d / 2 + 0.6), (0, rec["top"] + rec["rh"] + 5.4, -d / 2 + 0.6)], (0, 0, -1))
            g.box("Iron", (0, rec["top"] + rec["rh"] + 6.0, -d / 2 + 0.6), (0.14, 1.6, 0.14), skip=())
            g.box("Iron", (0, rec["top"] + rec["rh"] + 6.3, -d / 2 + 0.6), (0.9, 0.14, 0.14), skip=())
    else:
        b.chimney(rec, size=2.0, body="Stone")
    if v == "abri":
        b.lean_to(rec, r.choice(("left", "right")), 4.0, 5.5)
        b.woodpile(w / 2 + 1.5, -d / 2 + 1.0)
    elif r.random() < 0.6:
        b.lean_to(rec, "back", 4.0, 5.0)
    for _ in range(3):  # plaques de mousse au pied
        face = r.choice(("front", "back", "left", "right"))
        u = r.uniform(-w / 3, w / 3)
        g.flat("Moss", face, w, d, u - 1.2, u + 1.2, F0, F0 + r.uniform(1.0, 2.2), 0.06)
    b.door = (0.0, -d / 2)
    b.sig = [("ermitage", v, w, d, ridge)]
    return b


def ermitage_special(b, v):
    """Grotte : monticule de roche avec porte de bois et lanterne ; calvaire : chapelle ouverte, croix de pierre et banc."""
    r, g = b.rnd, b.g
    if v == "grotte":
        rad = pick(r, (4.0, 5.0, 6.0))
        sides = pick(r, (7, 8, 9))
        g.tube("Stone", (0, 1.0), rad * 1.15, rad * 0.8, -3.0, 6.0, sides, 0.3)
        g.tube("Stone", (0.5, 1.4), rad * 0.8, rad * 0.4, 6.0, 9.5 + r.randrange(0, 4), sides, 0.9)
        g.cone("Stone", (0.5, 1.4), rad * 0.4, 9.5, 12.0 + r.randrange(0, 3), sides, 0.9)
        g.tube("Moss", (0, 1.0), rad * 0.95, rad * 0.8, 4.0, 6.05, sides, 0.3)
        zs = -(0.87 * rad - 1.0) - 0.9
        g.box("Stone", (0, 3.9, zs + 1.0), (4.6, 7.6, 2.0), skip=("ny",))
        g.door("front", 8.0, -2 * zs, 0.0, v0=F0, ww=3.0, hh=5.8, slot_frame="Trim")
        g.box("Glow", (2.6, 6.2, zs - 0.5), (0.6, 0.9, 0.6), skip=())
        g.box("Wood", (-3.0, 0.9, zs - 1.5), (1.6, 1.6, 1.6))
        b.wings.append(dict(cx=0, cz=0, w=8, d=8, floors=1, top=10.0, ridge="x", roof="cone", pitch=1, door_u=0, fh=FC, rh=3.0, y0=10.0))
        b.notes.append(("grotte", rad, sides))
    else:
        w, d = pick(r, (8, 12)), 8
        g.box("Stone", (0, -1.0, 0), (w + 0.8, 4.0, d + 0.8), skip=("ny",))
        for sx in (-1, 1):
            for sz in (-1, 1):
                g.box("Stone", (sx * (w / 2 - 0.8), F0 + 4.0, sz * (d / 2 - 0.8)), (1.6, 8.0, 1.6), skip=("ny",))
        for sx in (-1, 1):
            g.box("Stone", (sx * (w / 2 - 0.8), F0 + 8.4, 0), (1.6, 1.0, d - 1.0), skip=("ny",))
        g.box("Stone", (0, F0 + 3.0, d / 2 - 0.9), (w - 1.6, 6.0, 1.6), skip=("ny",))
        g.gable(w, d, F0 + 8.9, pick(r, (3.2, 4.2)), 0.8, 1.0, 0.6, "Roof", "Wall", bands=2)
        g.box("Stone", (0, F0 + 0.7, -0.5), (w * 0.4, 1.4, 1.6), skip=("ny",))  # autel
        g.box("Trim", (0, F0 + 3.0, 0.2), (0.8, 3.2, 0.8), skip=("ny",))
        g.box("Trim", (0, F0 + 3.6, 0.2), (2.4, 0.8, 0.8), skip=())
        g.box("Wood", (-w / 2 - 1.5, F0 + 0.7, -1.0), (1.4, 1.4, 3.6))
        b.wings.append(dict(cx=0, cz=0, w=w, d=d, floors=1, top=F0 + 8.9, ridge="x", roof="gable", pitch=0.5, door_u=0, fh=FC, rh=3.5, y0=F0 + 8.9))
        b.notes.append(("calvaire", w))
    b.door = (0.0, -4.0)
    b.sig = [("ermitage", v)]
    return b


def gen_ferme(seed, level):
    b = B(f"ferme_{seed}", "ferme", seed, level)
    r, g = b.rnd, b.g
    mw, md = pick(r, (12, 16, 20)), pick(r, (8, 12))
    fl = pick(r, (1, 2, 2)) if md >= 12 else 1
    gs = "Stone" if r.random() < 0.6 else "Brick"
    us = pick(r, ("Wall", "Wall", "Wood"))
    du = pick(r, (0.0, -mw / 4, mw / 4))
    plan = r.choice(("rect", "L", "T", "barn", "barn", "U"))
    rec = b.wing(0, 0, mw, md, fl, "x", "gable", pick(r, (0.6, 0.75)), gs, us, door_u=du, timber=(us == "Wall" and r.random() < 0.6), hidden=(), ox=1.4, oz=1.6)
    b.chimney(rec, body="Brick" if gs == "Brick" else "Stone")
    sig = ["ferme", mw, md, fl, gs, us, plan]
    if plan in ("L", "T", "U"):
        ww, wd = pick(r, (8, 12)), pick(r, (8, 12, 16))
        offs = {"L": (-(mw - ww) / 2,), "T": (0.0,), "U": (-(mw - ww) / 2, (mw - ww) / 2)}[plan]
        for ox_ in offs:
            wr = b.wing(ox_, md / 2 + wd / 2, ww, wd, max(1, fl - 1), "z", "gable", 0.7, gs, us, hidden=("front",), ox=1.2, oz=1.4, windows=r.random() < 0.7)
        sig += [ww, wd]
    elif plan == "barn":
        bw, bd = pick(r, (12, 16)), pick(r, (12, 16))
        side = r.choice((-1, 1))
        bx = side * (mw / 2 + bw / 2)
        wr = b.wing(bx, -md / 2 + bd / 2, bw, bd, 1, "x", "gable", 0.75, "Wood", "Wood", hidden=("left", "right", "front", "back"), windows=False, ox=1.2, oz=1.4, corner=False, fh=14.0)
        with g.at(bx, 0, -md / 2):
            for sx in (-1, 1):
                g.flat("Door", "front", bw, bd, sx * 3.0 - 2.8 if sx < 0 else 0.2, sx * 3.0 if sx < 0 else 5.8, F0, F0 + 9.0, 0.12)
            g.flat("Wood", "front", bw, bd, -3.0, 3.0, F0 + 8.4, F0 + 8.8, 0.18)
            for sx, (a, bb) in ((-1, (-2.8, 0.0)), (1, (0.0, 2.8))):
                g.quad("Wood", [g.fpt("front", bw, bd, a, F0, 0.14), g.fpt("front", bw, bd, a + 0.4, F0, 0.14), g.fpt("front", bw, bd, bb, F0 + 9.0, 0.14),
                                g.fpt("front", bw, bd, bb - 0.4, F0 + 9.0, 0.14)], (0, 0, -1))
            g.flat("Glass", "front", bw, bd, -1.0, 1.0, F0 + 10.2, F0 + 12.2, 0.12)
        sig += [bw, bd, side]
    if r.random() < 0.45:
        sx = r.choice((-1, 1)) * (mw / 2 + 6.5) if plan != "barn" else None
        if sx is not None:
            b.tower(sx, md / 2 + 2.0, 3.2, 15.0, 8, 4.0, wall="Wood")
            sig.append("silo")
    if r.random() < 0.5:
        b.lean_to(rec, r.choice(("left", "right", "back")) if plan not in ("barn",) else "back", 4.0, 6.0)
    if r.random() < 0.5:
        b.porch(rec, "canopy", du)
    b.sig = sig
    return b


def gen_maison(seed, level):
    b = B(f"maison_{seed}", "maison", seed, level)
    r, g = b.rnd, b.g
    mw, md = pick(r, (16, 20, 24)), pick(r, (12, 12, 16))
    fl = pick(r, (2, 2, 3)) if mw >= 20 else 2
    gs = pick(r, ("Stone", "Wall", "Brick"))
    us = "Brick" if gs == "Brick" else pick(r, ("Wall", "Wall", "Stone"))
    rf = pick(r, ("gable", "hip", "hip"))
    ridge = "x"
    du = pick(r, (0.0, 0.0, -4.0, 4.0)) if mw >= 12 else 0.0
    plan = r.choice(("rect", "L", "T", "wing", "U"))
    front = (mw >= 16 and r.random() < 0.5)
    rec = b.wing(0, 0, mw, md, fl, ridge, rf if not front else "gable", pick(r, (0.6, 0.8)), gs, us, door_u=None if front else du, timber=(us == "Wall" and r.random() < 0.35),
                 ox=1.4, oz=1.6, jetty=0.0, win_style=None, tall_ground=True)
    sig = ["maison", mw, md, fl, gs, us, rf, plan, front]
    prec = rec
    if front:
        fw_ = pick(r, (8, 12))
        prec = b.wing(du, -md / 2, fw_, 8, fl, "z", "gable", 0.85, gs, us, door_u=0.0, hidden=("back",), ox=1.2, oz=1.4, tall_ground=True)
        sig += [fw_]
    if plan in ("L", "T", "U"):
        ww, wd = pick(r, (8, 12)), pick(r, (8, 12, 16))
        offs = {"L": (-(mw - ww) / 2,), "T": (0.0,), "U": (-(mw - ww) / 2, (mw - ww) / 2)}[plan]
        for ox_ in offs:
            b.wing(ox_, md / 2 + wd / 2, ww, wd, max(2, fl - 1), "z", rf if rf != "hip" else "gable", 0.7, gs, us, hidden=("front",), ox=1.2, oz=1.4, tall_ground=True)
        sig += [ww, wd]
    elif plan == "wing":
        ww = pick(r, (8, 12))
        side = r.choice((-1, 1))
        b.wing(side * (mw / 2 + ww / 2), 0, ww, md, max(1, fl - 1), "x", "gable", 0.7, gs, us, hidden=("left" if side > 0 else "right",), ox=1.2, oz=1.4)
        sig += [ww, side]
    b.chimney(rec, size=2.6, tall=2.8)
    if mw >= 16 and r.random() < 0.7:
        b.chimney(rec, size=2.4, tall=2.2)
    pk = r.choice(("canopy", "gable", "columns", "gable", "canopy"))
    b.porch(prec, pk, 0.0 if front else du)
    if rf == "gable" and not front and r.random() < 0.7:
        b.dormers(rec, 2 if mw < 16 else 3, "Wall")
    if fl > 2 and r.random() < 0.5:
        b.balcony(rec, 2, 8.0, 2.6)
    sig += [pk]
    b.sig = sig
    return b


def gen_manoir(seed, level):
    b = B(f"manoir_{seed}", "manoir", seed, level)
    r, g = b.rnd, b.g
    mw, md = pick(r, (20, 24, 28)), pick(r, (12, 16))
    fl = pick(r, (2, 2, 3))
    gs = pick(r, ("Stone", "Brick", "Stone"))
    us = gs if r.random() < 0.6 else "Wall"
    front = r.random() < 0.6
    rf = "hip" if (r.random() < 0.65 and not front) else "gable"
    du = 0.0
    rec = b.wing(0, 0, mw, md, fl, "x", rf, pick(r, (0.7, 0.9)), gs, us, door_u=None if front else du, timber=(us == "Wall" and r.random() < 0.4), ox=1.4, oz=1.6, tall_ground=True)
    prec = rec
    if front:
        prec = b.wing(0, -md / 2, pick(r, (8, 12, 12)), 8, fl, "z", "gable", 0.9, gs, us, door_u=0.0, hidden=("back",), ox=1.2, oz=1.4, tall_ground=True)
    plan = r.choice(("L", "T", "U", "U", "wings"))
    sig = ["manoir", mw, md, fl, gs, us, rf, plan, front]
    wd = pick(r, (12, 16))
    ww = pick(r, (8, 12))
    wrecs = []
    if plan in ("L", "U", "T", "wings"):
        offs = {"L": (-(mw - ww) / 2,), "T": (0.0,), "U": (-(mw - ww) / 2, (mw - ww) / 2), "wings": (-(mw - ww) / 2, (mw - ww) / 2)}[plan]
        for ox_ in offs:
            wrecs.append(b.wing(ox_, md / 2 + wd / 2, ww, wd, fl, "z", rf if rf == "gable" else "hip", 0.8, gs, us, hidden=("front",), ox=1.2, oz=1.4, tall_ground=True))
        sig += [ww, wd]
    tw = r.choice(("round", "square", "none", "round"))
    if tw != "none":
        tx = r.choice((-1, 1)) * (mw / 2 - 2.0)
        if tw == "round":
            b.tower(tx, -md / 2 + 0.2, 5.0, F0 + fl * FC + 4.0, 8, 10.0, wall=gs)
        else:
            b.wing(tx, -md / 2 - 2.0 + 4.0, 8, 8, fl + 1, "x", "hip", 1.4, gs, us, hidden=("back",), ox=0.8, oz=0.8, windows=True)
        sig.append(tw)
    b.chimney(rec, size=3.0, tall=3.0)
    b.chimney(rec, size=2.6, tall=2.4)
    b.porch(prec, r.choice(("columns", "gable")) if not front else r.choice(("canopy", "gable")), 0.0)
    if rf == "gable" and not front:
        b.dormers(rec, 3, us)
    b.sig = sig
    return b


GEN = {"chalet": gen_chalet, "ermitage": gen_ermitage, "ferme": gen_ferme, "maison": gen_maison, "manoir": gen_manoir}
CAP = {"chalet": 1200, "ermitage": 800, "ferme": 1200, "maison": 1300, "manoir": 2500}
PLAN = [("chalet", 24), ("ermitage", 16), ("ferme", 28), ("maison", 28), ("manoir", 24)]
MIN = {"chalet": 950, "ermitage": 0, "ferme": 1150, "maison": 0, "manoir": 0}

import premium_campagne_ext as ext  # noqa: E402
ext.bind(globals())
GEN.update({"chalet": ext.gen_chalet2, "ferme": ext.gen_ferme2})
CAP.update({"chalet": 1200, "ermitage": 1000, "ferme": 1500})


# ------------------------------------------------------------------ version lointaine
def far_version(b, cx, cz, chim=True, ridge=True):
    """<= 120 triangles : boîtes de mur + toits simples + cheminée, mêmes teintes."""
    g = G(b.id + "_loin")
    g.under = True
    pal = b.pal
    for wg in b.wings:
        if wg["roof"] == "cone":
            rad = wg.get("rad", 3.6)
            g.tube("Stone", (wg["cx"] - cx, wg["cz"] - cz), rad, rad * 0.9, 0, wg["top"], 6, 0.0)
            g.cone("Roof", (wg["cx"] - cx, wg["cz"] - cz), rad + 1.0, wg["top"], wg["top"] + wg["rh"], 6, 0.0)
            continue
        with g.at(wg["cx"] - cx, 0, wg["cz"] - cz):
            slot = "Wall"
            g.box(slot, (0, (wg["top"] - 2.0) / 2, 0), (wg["w"], wg["top"] + 2.0, wg["d"]), skip=("ny", "py"))
            if wg["roof"] == "none":
                pass
            elif wg["roof"] == "gable":
                if wg["ridge"] == "x":
                    g.gable(wg["w"], wg["d"], wg["top"], wg["rh"], 1.0, 1.0, 0.5, "Roof", "Wall", ridge=False)
                else:
                    with g.at(0, 0, 0, 90):
                        g.gable(wg["d"], wg["w"], wg["top"], wg["rh"], 1.0, 1.0, 0.5, "Roof", "Wall", ridge=False)
            else:
                if wg["w"] >= wg["d"]:
                    g.hip(wg["w"], wg["d"], wg["top"], wg["rh"], 1.0)
                else:
                    with g.at(0, 0, 0, 90):
                        g.hip(wg["d"], wg["w"], wg["top"], wg["rh"], 1.0)
    for x, z, y in (b.chim[:2] if chim else []):
        g.box("Brick", (x - cx, y - 3.0, z - cz), (2.4, 6.0, 2.4), skip=("ny",))
    return g


# ------------------------------------------------------------------ série
def generate(kind, n, start_seed):
    """Produit n bâtiments distincts (signature unique) sous le budget de triangles."""
    if kind == "ermitage":
        out = []
        for k in range(min(n, len(ext.IDEAS))):
            for level in (0, 1, 2):
                b = ext.gen_ermitage_k(k, start_seed + k, level)
                if b.g.tris() <= CAP[kind]:
                    break
            b.tris = b.g.tris()
            out.append(b)
        return out
    out, sigs, seed = [], set(), start_seed
    while len(out) < n and seed < start_seed + n * 60:
        seed += 1
        for level in (0, 1, 2):
            b = build_house(kind, seed, level)
            tris = b.g.tris()
            if tris <= CAP[kind]:
                break
        else:
            continue
        cx_, cz_, fw_, fd_ = recentre(b)
        top_ = max(wg["top"] for wg in b.wings)
        if kind != "ermitage" and top_ / max(1.0, min(fw_, fd_)) > 1.9:
            continue  # trop étroit et haut : silhouette de tour
        key = tuple(b.sig) + tuple(b.notes)
        if key in sigs:
            continue
        sigs.add(key)
        if tris < MIN[kind] and seed < start_seed + n * 40:
            continue
        b.tris = tris
        out.append(b)
    return out


def instantiate(b, idx, origin, linear=True):
    """Construit les objets Blender d'un bâtiment (pivot au centre de l'emprise) + sa version lointaine. Retourne (racine, loin, info)."""
    cx, cz, fw, fd = recentre(b)
    fw4, fd4 = int(math.ceil(fw / 4.0) * 4), int(math.ceil(fd / 4.0) * 4)
    gid = f"{FAMILY}_{idx:03d}"
    # recentrage : tout décaler de (-cx, -cz) en réécrivant les points
    gs = G(b.g.name)
    for slot, fs in b.g.faces.items():
        gs.faces[slot] = [[(p[0] - cx, p[1], p[2] - cz) for p in pts] for pts in fs]
    root, info = L.build_vc(gs, gid, b.pal, origin, seed=b.seed, linear=linear)
    far = far_version(b, cx, cz)
    if far.tris() > 120:
        far = far_version(b, cx, cz, chim=False)
    if far.tris() > 120:
        saved = b.wings
        b.wings = saved[:2]
        far = far_version(b, cx, cz, chim=False)
        b.wings = saved
    if far.tris() > 120:
        saved = b.wings
        b.wings = saved[:1]
        far = far_version(b, cx, cz, chim=False)
        b.wings = saved
    far_ids = L.build_vc(far, gid + "_loin", b.pal, (origin[0] + 0, origin[1] + FAR_DY, origin[2]), pieces={s: "Loin" for s in far.faces}, seed=b.seed, linear=linear, amp=0.0)
    froot, finfo = far_ids
    top = max(wg["top"] + wg.get("rh", 0) for wg in b.wings)
    cand = [wg for wg in b.wings if wg.get("door_u") is not None and wg.get("roof") != "cone"]
    mainw = min(cand, key=lambda wg: wg["cz"] - wg["d"] / 2) if cand else b.wings[0]
    meta = {"id": gid, "famille": FAMILY, "style": b.kind, "emprise": [fw4, fd4], "hauteur": round(top + 2.0, 1), "etages": max(wg["floors"] for wg in b.wings),
            "triangles": info["tris"], "triangles_loin": finfo["tris"], "pieces": info["pieces"], "porte": [round(mainw["cx"] - cx + (mainw["door_u"] or 0.0), 1), round(-fd / 2, 1)],
            "variante": getattr(b, "idea", None), "toit": b.roofkind, "plan": [list(map(str, b.sig[:8]))], "climats": CLIMATS[b.kind], "graine": b.seed}
    return root, froot, meta


CLIMATS = {"chalet": ["montagne", "foret", "taiga"], "ermitage": ["foret", "montagne", "collines", "marais"], "ferme": ["plaine", "bocage", "collines"],
           "maison": ["plaine", "bocage", "riviere"], "manoir": ["plaine", "collines", "bocage"]}


def lot_positions(n, cols, sp):
    return [((k % cols) * sp, -(k // cols) * sp * 1.25, 0) for k in range(n)]


def sheet_scene(batch, path, cols, sp, res=(900, 760), lens=50):
    L.clear_scene()
    pos = lot_positions(len(batch), cols, sp)
    for (i, b), o in zip(batch, pos):
        _r, froot, _m = instantiate(b, i, o, linear=True)
        for ch in list(froot.children):
            bpy.data.objects.remove(ch, do_unlink=True)
        bpy.data.objects.remove(froot, do_unlink=True)
    rows = (len(batch) + cols - 1) // cols
    cx_, cy_ = (cols - 1) * sp / 2, -(rows - 1) * sp * 1.25 / 2
    dist = cols * sp * lens / 36.0 * 0.98
    cam, tgt = L.view_cam((cx_, cy_ + 6, 0), dist, 6, dist * 0.55, 8)
    L.render_view(path, tgt, cam, lens=lens, res=res, samples=16)


def export_lot_glb(batch, path, sp=80):
    L.clear_scene()
    roots, metas = [], []
    for k, ((i, b), o) in enumerate(zip(batch, lot_positions(len(batch), 6, sp))):
        root, froot, meta = instantiate(b, i, o, linear=False)
        roots += [root, froot]
        metas.append(meta)
    size = L.export_lot_vc(roots, path)
    # contrôle : COLOR_0 présent dans le GLB ?
    import struct, json as _j
    with open(path, "rb") as f:
        f.read(12)
        ln, _t = struct.unpack("<II", f.read(8))
        js = _j.loads(f.read(ln))
    colored = sum(1 for m in js.get("meshes", []) for pr in m["primitives"] if "COLOR_0" in pr["attributes"])
    total = sum(len(m["primitives"]) for m in js.get("meshes", []))
    print("GLB", os.path.basename(path), size, "octets", "primitives avec COLOR_0:", colored, "/", total)
    return metas


def main():
    import json
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    os.makedirs(L.PREVIEW, exist_ok=True)
    counts = {k: n for k, n in PLAN}
    picks = argv[argv.index("--pick") + 1].split(",") if "--pick" in argv else None
    if picks:
        counts = {k: picks.count(k) for k, _ in PLAN}
    batch, idx = [], 1
    for kind, _ in PLAN:
        if counts[kind]:
            for b in generate(kind, counts[kind], hash_seed(kind)):
                batch.append((idx, b))
                idx += 1
    for i, b in batch:
        print("BAT", f"{FAMILY}_{i:03d}", b.kind, "tris", b.tris)
    if picks:
        cols_ = 3 if len(batch) <= 6 else 4
        sheet_scene(batch, os.path.join(L.PREVIEW, "pilote_planche.png"), cols_, 56 if cols_ == 4 else 52, res=(1200, 900) if cols_ == 4 else (900, 620), lens=34 if cols_ == 3 else 40)
        print("PLANCHE pilote")
        return
    vdir = os.path.join(L.ART, "export", "premium", "villes")
    pdir = os.path.join(L.ART, "preview", "premium", "villes")
    os.makedirs(vdir, exist_ok=True)
    os.makedirs(pdir, exist_ok=True)
    allmeta = []
    chunks = [batch[k:k + 30] for k in range(0, len(batch), 30)]
    if "--sheets" in argv:
        small = [batch[k:k + 15] for k in range(0, len(batch), 15)]
        for n, ch in enumerate(small, 1):
            spx = max(max(0, 0), 48)
            sheet_scene(ch, os.path.join(pdir, f"campagne_planche_{n:02d}.png"), 5, 52)
            print("PLANCHE", n)
    for n, ch in enumerate(chunks, 1):
        allmeta += export_lot_glb(ch, os.path.join(vdir, f"campagne_{n:02d}.glb"))
        for m in allmeta[-len(ch):]:
            m["fichier"] = f"campagne_{n:02d}.glb"
    L.write_json(os.path.join(vdir, "campagne.json"), allmeta)
    print("CATALOGUE", len(allmeta), "batiments", "tris moyen", sum(m["triangles"] for m in allmeta) // max(1, len(allmeta)))


def hash_seed(kind):
    return {"chalet": 1000, "ermitage": 2000, "ferme": 3000, "maison": 4000, "manoir": 5000}[kind]


if __name__ == "__main__":
    main()
