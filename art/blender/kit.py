"""Kit modulaire de bâtiments : rez-de-chaussée + étages empilables + toit.

100 modèles = combinaisons de modules. Étages et couleurs se choisissent dans le jeu.
Usage : blender --background --python art/blender/kit.py
Produit art/export/kit_<largeur>.glb et src/shared/data/BuildingKit.lua.
"""
import math
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import bpy  # noqa: E402
from common import EXPORT, PREVIEW, ROOT, Builder, export_glb, render, reset  # noqa: E402
from mathutils import Matrix  # noqa: E402

WIDTHS = [18, 24, 30, 38]
DEPTH = 26
GROUND_H = 13.0
FLOOR_H = 11.0

# Palettes : une couleur par "slot". Le jeu applique ces couleurs aux meshes.
PALETTE_KEYS = ["mur", "encadrement", "bois", "volets", "toit", "pierre", "vitre", "fer"]
PALETTES = {
    "creme": [(228, 216, 190), (244, 238, 224), (84, 60, 42), (84, 108, 96), (76, 80, 90), (150, 142, 128)],
    "ocre": [(214, 176, 116), (236, 224, 198), (92, 62, 40), (70, 98, 116), (146, 72, 48), (156, 142, 118)],
    "brique": [(162, 88, 66), (224, 212, 190), (70, 48, 34), (62, 86, 70), (64, 70, 82), (138, 128, 116)],
    "rose": [(212, 158, 138), (240, 228, 214), (96, 66, 48), (94, 122, 134), (150, 78, 54), (152, 142, 132)],
    "ardoise": [(176, 182, 184), (232, 232, 226), (60, 52, 46), (112, 46, 42), (58, 66, 78), (126, 124, 120)],
    "sauge": [(178, 190, 160), (236, 232, 214), (88, 64, 44), (150, 108, 52), (66, 92, 108), (140, 136, 122)],
    "azur": [(158, 184, 200), (242, 240, 232), (74, 56, 42), (232, 222, 196), (62, 74, 92), (146, 144, 138)],
    "terre": [(188, 132, 90), (228, 206, 170), (68, 46, 30), (76, 96, 62), (120, 56, 40), (132, 116, 98)],
    "blanc": [(236, 232, 222), (198, 188, 168), (52, 44, 40), (46, 84, 120), (166, 84, 56), (160, 154, 142)],
    "nuit": [(106, 112, 128), (214, 204, 182), (48, 36, 30), (156, 122, 60), (42, 46, 58), (94, 92, 94)],
    "miel": [(226, 192, 124), (246, 236, 208), (110, 74, 44), (126, 60, 48), (90, 70, 62), (162, 148, 120)],
    "pierre": [(184, 172, 150), (214, 206, 188), (78, 58, 42), (96, 40, 38), (72, 78, 84), (122, 116, 104)],
}
GLASS = (74, 96, 112)
IRON = (46, 48, 52)

C = {}  # palette courante


def use_palette(name):
    for key, rgb in zip(PALETTE_KEYS, PALETTES[name] + [GLASS, IRON]):
        C[key] = rgb


def box(b, slot, center, size, **kw):
    b.box(slot, C[slot], center, size, **kw)


def face(b, slot, points):
    b.face(slot, C[slot], points)


def window(b, x, y, z, w, h, facing, shutters=False, arch=False, sill=True):
    box(b, "encadrement", (x, y + facing * 0.2, z), (w + 0.9, 0.4, h + 0.9))
    box(b, "vitre", (x, y + facing * 0.45, z), (w, 0.2, h))
    box(b, "encadrement", (x, y + facing * 0.6, z), (0.22, 0.1, h))
    box(b, "encadrement", (x, y + facing * 0.6, z + h * 0.18), (w, 0.1, 0.22))
    if sill:
        box(b, "encadrement", (x, y + facing * 0.55, z - h / 2 - 0.55), (w + 1.5, 1.1, 0.4))
    if shutters:
        for s in (-1, 1):
            box(b, "volets", (x + s * (w / 2 + 0.95), y + facing * 0.5, z), (0.85, 0.3, h))
    if arch:
        t = z + h / 2 + 0.4
        face(b, "encadrement", [(x - w / 2 - 0.5, y + facing * 0.45, t), (x + w / 2 + 0.5, y + facing * 0.45, t),
                                (x, y + facing * 0.45, t + w * 0.42)])


def railing(b, x, y, z, w, facing):
    box(b, "encadrement", (x, y + facing * 1.2, z), (w, 2.4, 0.55))
    for i in range(max(2, int(w // 1.8))):
        box(b, "fer", (x - w / 2 + 0.4 + i * (w - 0.8) / max(1, int(w // 1.8) - 1), y + facing * 2.25, z + 1.5), (0.18, 0.18, 2.4))
    box(b, "fer", (x, y + facing * 2.25, z + 2.75), (w, 0.22, 0.22))


def bays(w, spacing):
    n = max(2, int(w // spacing))
    return [-w / 2 + w / n * (i + 0.5) for i in range(n)], w / n


# ---------------------------------------------------------------- étages (hauteur 11)

def floor_base(b, w):
    box(b, "mur", (0, 0, FLOOR_H / 2), (w, DEPTH, FLOOR_H))
    box(b, "encadrement", (0, 0, 0.35), (w + 1.0, DEPTH + 1.0, 0.7))
    for s in (-1, 1):
        for y in (-DEPTH / 4, DEPTH / 4):
            box(b, "encadrement", (s * (w / 2 + 0.2), y, 5.8), (0.4, 4.2, 6.4))
            box(b, "vitre", (s * (w / 2 + 0.45), y, 5.8), (0.2, 3.2, 5.4))


def both(fn):
    for facing in (-1, 1):
        fn(facing * DEPTH / 2, facing)


def quoins(b, w):
    for s in (-1, 1):
        for k in range(4):
            box(b, "encadrement", (s * (w / 2 - 0.5), -DEPTH / 2 - 0.15, 1.8 + k * 2.7), (2.2 if k % 2 else 1.4, 0.4, 1.6))


def f_classique(b, w):
    xs, step = bays(w, 7)
    both(lambda y, f: [window(b, x, y, 5.8, min(step * 0.52, 4.2), 6.0, f) for x in xs])
    quoins(b, w)


def f_balcons(b, w):
    xs, step = bays(w, 7)
    both(lambda y, f: [window(b, x, y, 5.2, min(step * 0.52, 4.2), 7.4, f, sill=False) for x in xs])
    railing(b, 0, -DEPTH / 2, 0.9, w - 1.5, -1)


def f_bandeaux(b, w):
    both(lambda y, f: (box(b, "vitre", (0, y + f * 0.25, 6.0), (w - 3, 0.3, 5.4)),
                       box(b, "encadrement", (0, y + f * 0.4, 9.2), (w - 2, 0.7, 0.8)),
                       box(b, "encadrement", (0, y + f * 0.4, 2.9), (w - 2, 0.9, 0.8)),
                       [box(b, "bois", (x, y + f * 0.5, 6.0), (0.45, 0.25, 5.4)) for x in bays(w - 3, 4.5)[0]]))


def f_volets(b, w):
    xs, step = bays(w, 8)
    both(lambda y, f: [window(b, x, y, 5.8, min(step * 0.4, 3.4), 5.8, f, shutters=True) for x in xs])


def f_colombage(b, w):
    xs, step = bays(w, 8)
    both(lambda y, f: [window(b, x, y, 6.0, min(step * 0.42, 3.4), 4.8, f) for x in xs])
    y = -DEPTH / 2 - 0.2
    for i in range(len(xs) + 1):
        box(b, "bois", (-w / 2 + i * step, y, 5.5), (0.8, 0.4, FLOOR_H))
    for z in (0.5, 2.8, 9.4):
        box(b, "bois", (0, y, z), (w, 0.38, 0.55))
    for i, x in enumerate(xs):
        for s in (-1, 1):
            box(b, "bois", (x + s * step * 0.35, y, 6.0), (0.5, 0.32, 7.2),
                tilt=Matrix.Rotation(math.radians(24 * s * (1 if i % 2 else -1)), 4, "Y"))


def f_brique(b, w):
    xs, step = bays(w, 7)
    both(lambda y, f: [window(b, x, y, 5.6, min(step * 0.46, 3.6), 5.8, f, arch=True) for x in xs])
    for z in (2.0, 9.9):
        box(b, "pierre", (0, 0, z), (w + 0.5, DEPTH + 0.5, 0.45))


def f_arches(b, w):
    xs, step = bays(w, 9)
    both(lambda y, f: [window(b, x, y, 5.0, min(step * 0.6, 5.4), 6.0, f, arch=True) for x in xs])
    for i in range(len(xs) + 1):
        box(b, "encadrement", (-w / 2 + i * step, -DEPTH / 2 - 0.25, 5.5), (0.9, 0.6, FLOOR_H))


def f_grandes(b, w):
    xs, step = bays(w, 10)
    both(lambda y, f: [window(b, x, y, 5.9, step * 0.68, 7.4, f) for x in xs])


def f_jumelles(b, w):
    xs, step = bays(w, 10)
    ww = min(step * 0.27, 2.6)
    both(lambda y, f: [(window(b, x - ww * 0.8, y, 5.8, ww, 6.0, f, sill=False),
                        window(b, x + ww * 0.8, y, 5.8, ww, 6.0, f, sill=False),
                        box(b, "encadrement", (x, y + f * 0.55, 2.2), (ww * 3.6, 1.1, 0.45))) for x in xs])


def f_loggia(b, w):
    xs, step = bays(w, 9)
    both(lambda y, f: [window(b, x, y, 5.8, min(step * 0.5, 4.4), 6.2, f) for x in (xs[0], xs[-1])])
    inner = w - 2 * step
    if inner > 3:
        y = -DEPTH / 2
        box(b, "vitre", (0, y - 0.15, 5.6), (inner, 0.2, 8.4))
        for x in [-inner / 2 + i * inner / 3 for i in range(4)]:
            box(b, "bois", (x, y - 1.9, 5.5), (0.7, 0.7, FLOOR_H))
        railing(b, 0, y, 0.9, inner, -1)
    else:
        window(b, 0, -DEPTH / 2, 5.8, 3, 6.2, -1)
    both(lambda y, f: [window(b, x, y, 5.8, 3.4, 6.0, f) for x in xs] if f > 0 else None)


# ---------------------------------------------------------------- rez-de-chaussée (hauteur 13)

def ground_base(b, w, slot="pierre"):
    box(b, slot, (0, 0, GROUND_H / 2 - 2), (w + 0.8, DEPTH + 0.8, GROUND_H + 4))
    box(b, "encadrement", (0, 0, GROUND_H - 0.4), (w + 1.6, DEPTH + 1.6, 0.8))
    xs, step = bays(w, 7)
    for x in xs:
        window(b, x, DEPTH / 2 + 0.4, 6.2, min(step * 0.45, 3.4), 4.8, 1)


def door(b, x, width=4.6, height=9.0):
    y = -DEPTH / 2 - 0.55
    box(b, "encadrement", (x, y + 0.15, height / 2), (width + 1.2, 0.5, height + 1.0))
    box(b, "bois", (x, y - 0.15, height / 2 - 0.2), (width, 0.3, height - 0.4))
    box(b, "fer", (x + width * 0.22, y - 0.4, 4.2), (0.35, 0.3, 0.35))
    box(b, "pierre", (x, y - 1.2, 0.2), (width + 2.4, 2.4, 0.6))


def g_boutiques(b, w):
    ground_base(b, w)
    xs, step = bays(w, 8)
    y = -DEPTH / 2 - 0.4
    for i, x in enumerate(xs):
        if i == len(xs) // 2:
            door(b, x, min(step - 3, 4.6))
            continue
        box(b, "bois", (x, y - 0.15, 5.0), (step - 1.8, 0.5, 9.0))
        box(b, "vitre", (x, y - 0.45, 5.6), (step - 3.0, 0.2, 6.2))
        box(b, "volets", (x, y - 1.7, 10.2), (step - 1.2, 3.2, 0.35), tilt=Matrix.Rotation(math.radians(24), 4, "X"))


def g_arcades(b, w):
    xs, step = bays(w, 9)
    box(b, "pierre", (0, 3, GROUND_H / 2 - 2), (w + 0.8, DEPTH - 6, GROUND_H + 4))
    box(b, "pierre", (0, -DEPTH / 2 + 3, GROUND_H - 1.6), (w + 0.8, 6.8, 3.2))
    box(b, "encadrement", (0, 0, GROUND_H - 0.3), (w + 1.6, DEPTH + 1.6, 0.6))
    for i in range(len(xs) + 1):
        x = -w / 2 + i * step
        box(b, "pierre", (x, -DEPTH / 2 + 0.6, 4), (1.8, 1.8, 12))
    y = -DEPTH / 2 - 0.4
    for x in xs:
        for s in (-1, 1):
            face(b, "pierre", [(x + s * step / 2, y, GROUND_H - 3), (x + s * step / 2, y, GROUND_H - 7), (x + s * step * 0.12, y, GROUND_H - 3)])
        box(b, "vitre", (x, -DEPTH / 2 + 5.8, 4.8), (step * 0.55, 0.3, 6.6))


def g_cochere(b, w):
    ground_base(b, w)
    door(b, 0, 7.4, 10.4)
    face(b, "encadrement", [(-4.6, -DEPTH / 2 - 0.75, 10.8), (4.6, -DEPTH / 2 - 0.75, 10.8), (0, -DEPTH / 2 - 0.75, 12.6)])
    for s in (-1, 1):
        if w >= 22:
            window(b, s * (w / 2 - 4), -DEPTH / 2 - 0.4, 6.2, 3.4, 5.4, -1)


def g_taverne(b, w):
    ground_base(b, w, "mur")
    y = -DEPTH / 2 - 0.5
    door(b, -w / 4, 4.4, 8.6)
    window(b, w / 5, y + 0.1, 5.2, w * 0.3, 4.6, -1)
    box(b, "toit", (0, y - 2.2, 10.4), (w + 0.6, 4.8, 0.5), tilt=Matrix.Rotation(math.radians(20), 4, "X"))
    for x in (-w / 2 + 0.8, 0, w / 2 - 0.8):
        box(b, "bois", (x, y - 3.9, 4.6), (0.6, 0.6, 9.4))
    box(b, "bois", (w / 2 - 3, y - 1.6, 8.6), (0.3, 3.2, 0.3))
    box(b, "volets", (w / 2 - 3, y - 3.0, 6.9), (0.35, 2.8, 2.6))


def g_residence(b, w):
    ground_base(b, w)
    door(b, 0, 4.4, 8.4)
    y = -DEPTH / 2 - 0.4
    for s in (-1, 1):
        window(b, s * (w / 4 + 1.2), y, 6.4, min(w / 5, 4.2), 5.2, -1, shutters=w >= 24)
    box(b, "toit", (0, y - 1.3, 10.4), (7.6, 2.8, 0.45), tilt=Matrix.Rotation(math.radians(18), 4, "X"))


def g_atelier(b, w):
    ground_base(b, w)
    y = -DEPTH / 2 - 0.45
    box(b, "fer", (-w / 6, y, 4.6), (w * 0.5, 0.2, 9.0))
    box(b, "bois", (-w / 6, y - 0.2, 9.6), (w * 0.56, 0.8, 1.0))
    for s in (-1, 1):
        box(b, "bois", (-w / 6 + s * w * 0.27, y - 0.2, 4.6), (1.0, 0.8, 9.2))
    door(b, w / 3, 3.6, 8.0)
    for i in range(3):
        box(b, "bois", (-w / 3 + i * 2.6, y - 2.2, 1.2), (2.2, 2.2, 2.4))


# ---------------------------------------------------------------- toits (base en z = 0)

def cornice(b, w):
    box(b, "encadrement", (0, 0, 0.35), (w + 1.2, DEPTH + 1.2, 0.7))


def chimney(b, x, y, z):
    box(b, "pierre", (x, y, z), (2.2, 2.2, 8))
    box(b, "fer", (x, y, z + 4.6), (1.3, 1.3, 1.3))


def r_pignon(b, w):
    cornice(b, w)
    h, hw, hd = DEPTH * 0.48, w / 2 + 0.8, DEPTH / 2 + 1.5
    face(b, "toit", [(-hw, -hd, 0.6), (hw, -hd, 0.6), (hw, 0, h), (-hw, 0, h)])
    face(b, "toit", [(hw, hd, 0.6), (-hw, hd, 0.6), (-hw, 0, h), (hw, 0, h)])
    for s in (-1, 1):
        x = s * (w / 2 - 0.05)
        pts = [(x, -DEPTH / 2, 0.6), (x, DEPTH / 2, 0.6), (x, 0, h - 0.4)]
        face(b, "mur", pts if s > 0 else pts[::-1])
    box(b, "toit", (0, 0, h), (w + 1.8, 1.0, 0.8))
    chimney(b, w / 3, 3, h - 1)


def r_pignon_rue(b, w):
    """Pignon face à la rue."""
    cornice(b, w)
    h, hw, hd = min(w * 0.62, 17), w / 2 + 0.9, DEPTH / 2 + 0.9
    face(b, "toit", [(-hw, hd, 0.6), (-hw, -hd, 0.6), (0, -hd, h), (0, hd, h)])
    face(b, "toit", [(hw, -hd, 0.6), (hw, hd, 0.6), (0, hd, h), (0, -hd, h)])
    for s in (-1, 1):
        y = s * DEPTH / 2
        pts = [(-w / 2, y, 0.6), (w / 2, y, 0.6), (0, y, h - 0.5)]
        face(b, "mur", pts if s < 0 else pts[::-1])
    window(b, 0, -DEPTH / 2, h * 0.38, 3.0, 3.6, -1)
    box(b, "bois", (0, -DEPTH / 2 - 0.2, h * 0.68), (w * 0.34, 0.4, 0.55))
    chimney(b, w / 4, 5, h * 0.6)


def hip(b, key, lo, hi):
    for i in range(4):
        j = (i + 1) % 4
        face(b, key, [lo[i], lo[j], hi[j], hi[i]])


def rect(hw, hd, z):
    return [(-hw, -hd, z), (hw, -hd, z), (hw, hd, z), (-hw, hd, z)]


def r_croupe(b, w):
    cornice(b, w)
    top = rect(max(w / 2 - 9, 0.3), 0.3, 12)
    hip(b, "toit", rect(w / 2 + 1.1, DEPTH / 2 + 1.1, 0.6), top)
    face(b, "toit", top)
    chimney(b, -w / 4, 2, 9)
    chimney(b, w / 4, -2, 9)


def r_mansarde(b, w):
    cornice(b, w)
    mid = rect(w / 2 - 1.2, DEPTH / 2 - 3.2, 9)
    top = rect(w / 2 - 5, 1.2, 12.4)
    hip(b, "toit", rect(w / 2 + 0.6, DEPTH / 2 + 0.6, 0.6), mid)
    hip(b, "toit", mid, top)
    face(b, "toit", top)
    for facing in (-1, 1):
        for x in bays(w, 9)[0]:
            y = facing * (DEPTH / 2 - 1.2)
            box(b, "encadrement", (x, y, 4.4), (3.4, 2.8, 4.2))
            box(b, "vitre", (x, y + facing * 1.45, 4.4), (2.1, 0.2, 3.0))
            box(b, "toit", (x, y, 6.8), (4.2, 3.6, 0.6))
    chimney(b, -w / 3, 0, 12)
    chimney(b, w / 3, 0, 12)


def r_terrasse(b, w):
    cornice(b, w)
    box(b, "toit", (0, 0, 0.9), (w, DEPTH, 0.6))
    for s in (-1, 1):
        box(b, "encadrement", (0, s * (DEPTH / 2 - 0.4), 2.2), (w, 0.8, 2.4))
        box(b, "encadrement", (s * (w / 2 - 0.4), 0, 2.2), (0.8, DEPTH, 2.4))
    box(b, "mur", (w / 5, 4, 4.4), (7, 7, 6.4))
    box(b, "toit", (w / 5, 4, 8), (8, 8, 0.8))
    chimney(b, -w / 4, -3, 4)


def r_tourelle(b, w):
    r_croupe(b, w)
    x, y = -w / 2 + 4.2, -DEPTH / 2 + 4.2
    box(b, "mur", (x, y, 7), (8.4, 8.4, 14))
    box(b, "encadrement", (x, y, 14.2), (9.4, 9.4, 0.7))
    window(b, x, y - 4.2, 8.5, 3.0, 4.6, -1, arch=True)
    ring = rect(4.9, 4.9, 14.5)
    for i in range(4):
        a, c = ring[i], ring[(i + 1) % 4]
        face(b, "toit", [(a[0] + x, a[1] + y, a[2]), (c[0] + x, c[1] + y, c[2]), (x, y, 27)])


FLOORS = {"classique": f_classique, "balcons": f_balcons, "bandeaux": f_bandeaux, "volets": f_volets,
          "colombage": f_colombage, "brique": f_brique, "arches": f_arches, "grandes": f_grandes,
          "jumelles": f_jumelles, "loggia": f_loggia}
GROUNDS = {"boutiques": g_boutiques, "arcades": g_arcades, "cochere": g_cochere, "taverne": g_taverne,
           "residence": g_residence, "atelier": g_atelier}
ROOFS = {"pignon": r_pignon, "pignon_rue": r_pignon_rue, "croupe": r_croupe, "mansarde": r_mansarde,
         "terrasse": r_terrasse, "tourelle": r_tourelle}


def module_fn(kind, style):
    if kind == "etage":
        return lambda b, w: (floor_base(b, w), FLOORS[style](b, w))
    return {"rdc": GROUNDS, "toit": ROOFS}[kind][style]


def make_models(count=100):
    """100 combinaisons distinctes ; chaque module est utilisé plusieurs fois."""
    rng = random.Random(2026)
    styles, grounds, roofs = list(FLOORS), list(GROUNDS), list(ROOFS)
    seen, models = set(), []
    i = 0
    while len(models) < count:
        style = styles[i % len(styles)]
        width = WIDTHS[(i // len(styles) + i) % len(WIDTHS)]
        ground, roof = rng.choice(grounds), rng.choice(roofs)
        i += 1
        if style == "colombage" and roof in ("terrasse", "mansarde"):
            roof = rng.choice(["pignon", "pignon_rue"])
        if style == "bandeaux" and roof in ("pignon_rue", "tourelle"):
            roof = "terrasse"
        key = (style, width, ground, roof)
        if key in seen:
            continue
        seen.add(key)
        low = 1 if style in ("colombage", "volets") else 2
        high = 3 if style == "colombage" or width == 18 else (5 if width < 38 else 6)
        models.append({"id": f"bat_{len(models) + 1:03d}", "width": width, "floor": style,
                       "ground": ground, "roof": roof, "min": low, "max": high})
    return models


def module_name(kind, style, width):
    return f"{kind}_{style}_{width}"


def build_instance(model, floors, palette, x, y, yaw, tag):
    """Assemble un bâtiment complet dans la scène (aperçu)."""
    use_palette(palette)
    w = model["width"]
    stack = [("rdc", model["ground"], 0.0)]
    stack += [("etage", model["floor"], GROUND_H + i * FLOOR_H) for i in range(floors)]
    stack.append(("toit", model["roof"], GROUND_H + floors * FLOOR_H))
    parent = bpy.data.objects.new(tag, None)
    bpy.context.scene.collection.objects.link(parent)
    parent.location = (x, y, 0)
    parent.rotation_euler = (0, 0, yaw)
    for n, (kind, style, z) in enumerate(stack):
        b = Builder(f"{tag}_{n}")
        module_fn(kind, style)(b, w)
        root, _ = b.finish((0, 0, z))
        root.parent = parent


def fmt(v):
    return "{ " + ", ".join(f"{round(x, 3):g}" for x in v) + " }"


def write_lua(modules, models):
    out = ["--!nocheck", "-- FICHIER GÉNÉRÉ par art/blender/kit.py : ne pas modifier à la main.", "",
           "local BuildingKit = {", f"\tgroundHeight = {GROUND_H:g},", f"\tfloorHeight = {FLOOR_H:g},",
           f"\tdepth = {DEPTH},", "\tpalettes = {"]
    for name, colors in PALETTES.items():
        full = dict(zip(PALETTE_KEYS, colors + [GLASS, IRON]))
        body = ", ".join(f"{k} = {fmt(v)}" for k, v in full.items())
        out.append(f"\t\t{name} = {{ {body} }},")
    out.append("\t},")
    out.append("\tpaletteOrder = { " + ", ".join(f'"{p}"' for p in PALETTES) + " },")
    out.append("\t-- Pour chaque module : une liste { couleur, centre (x, y, z), taille (x, y, z) }")
    out.append("\tmodules = {")
    for name, parts in modules.items():
        out.append(f"\t\t{name} = {{")
        for slot, center, size in parts:
            out.append(f'\t\t\t{{ "{slot}", {fmt(center)}, {fmt(size)} }},')
        out.append("\t\t},")
    out.append("\t},")
    out.append("\tmodels = {")
    for m in models:
        out.append(f'\t\t{{ id = "{m["id"]}", width = {m["width"]}, floor = "{m["floor"]}", ground = "{m["ground"]}", '
                   f'roof = "{m["roof"]}", min = {m["min"]}, max = {m["max"]} }},')
    out += ["\t},", "}", "", "return BuildingKit", ""]
    with open(os.path.join(os.path.dirname(ROOT), "src", "shared", "data", "BuildingKit.lua"), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(out))


def export_kit():
    reset()
    use_palette("creme")
    modules = {}
    total_tris = 0
    for width in WIDTHS:
        roots = []
        row = 0
        for kind, table in (("rdc", GROUNDS), ("etage", FLOORS), ("toit", ROOFS)):
            for style in table:
                name = module_name(kind, style, width)
                b = Builder(name)
                module_fn(kind, style)(b, width)
                # centre et taille de chaque mesh, convertis en axes Roblox (x, z, -y)
                parts = []
                for slot, (bm, _) in b.groups.items():
                    lo = [min(v.co[i] for v in bm.verts) for i in range(3)]
                    hi = [max(v.co[i] for v in bm.verts) for i in range(3)]
                    c = [(lo[i] + hi[i]) / 2 for i in range(3)]
                    s = [max(hi[i] - lo[i], 0.05) for i in range(3)]
                    parts.append((slot, (c[0], c[2], -c[1]), (s[0], s[2], s[1])))
                modules[name] = parts
                root, report = b.finish((row * 48, 0, 0))
                total_tris += sum(v["tris"] for v in report.values())
                roots.append(root)
                row += 1
        bpy.ops.object.select_all(action="DESELECT")
        for root in roots:
            root.select_set(True)
            for child in root.children:
                child.select_set(True)
        bpy.ops.export_scene.gltf(filepath=os.path.join(EXPORT, f"kit_{width}.glb"), export_format="GLB", use_selection=True)
        for root in roots:
            for child in list(root.children):
                bpy.data.objects.remove(child)
            bpy.data.objects.remove(root)
    return modules, total_tris


def preview_street(models):
    reset()
    rng = random.Random(5)
    picks = rng.sample(models, 36)
    n = 0
    for row, y in enumerate((0, 75, 150)):
        x = -190.0
        while x < 190 and n < len(picks):
            m = picks[n]
            floors = rng.randint(m["min"], m["max"])
            build_instance(m, floors, rng.choice(list(PALETTES)), x + m["width"] / 2, y, 0, f"p{n}")
            x += m["width"] + 1.5
            n += 1
    render(os.path.join(PREVIEW, "kit_rues.png"), (0, 55, 25), 330, 150)
    return n


def main():
    os.makedirs(EXPORT, exist_ok=True)
    models = make_models()
    modules, tris = export_kit()
    write_lua(modules, models)
    shown = preview_street(models)
    meshes = sum(len(p) for p in modules.values())
    print(f"KIT modeles={len(models)} modules={len(modules)} meshes={meshes} triangles={tris} apercu={shown}")


main()
