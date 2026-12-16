"""Bâtiments de grande ville. Façade vers -Y. Usage : blender --background --python art/blender/buildings.py"""
import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import EXPORT, PREVIEW, Builder, export_glb, render, reset  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

STONE = (150, 142, 128)
DARK_STONE = (118, 112, 102)
TRIM = (222, 214, 196)
WOOD = (82, 58, 40)
GLASS = (74, 96, 112)
IRON = (46, 48, 52)
FLOOR = 11.0
GROUND = 13.0


def windows(b, w, y, z, count, facing, tall=6.0, shutters=None, balcony=False):
    """Rangée de fenêtres sur une façade perpendiculaire à Y (facing = -1 devant, +1 derrière)."""
    step = w / count
    for i in range(count):
        x = -w / 2 + step * (i + 0.5)
        ww = min(step * 0.52, 4.4)
        b.box("encadrement", TRIM, (x, y + facing * 0.2, z), (ww + 1.0, 0.4, tall + 1.0))
        b.box("vitre", GLASS, (x, y + facing * 0.45, z), (ww, 0.2, tall))
        b.box("encadrement", TRIM, (x, y + facing * 0.6, z), (0.25, 0.1, tall))
        b.box("encadrement", TRIM, (x, y + facing * 0.6, z + tall * 0.18), (ww, 0.1, 0.25))
        b.box("encadrement", TRIM, (x, y + facing * 0.55, z - tall / 2 - 0.6), (ww + 1.6, 1.1, 0.45))
        if shutters:
            for s in (-1, 1):
                b.box("volets", shutters, (x + s * (ww / 2 + 0.95), y + facing * 0.5, z), (0.85, 0.3, tall))
    if balcony:
        b.box("encadrement", TRIM, (0, y + facing * 1.3, z - tall / 2 - 0.9), (w - 2, 2.6, 0.6))
        for i in range(int(w - 2) // 2):
            b.box("fer", IRON, (-w / 2 + 2 + i * 2, y + facing * 2.45, z - tall / 2 + 0.7), (0.2, 0.2, 2.6))
        b.box("fer", IRON, (0, y + facing * 2.45, z - tall / 2 + 2.1), (w - 2, 0.25, 0.25))


def gable_roof(b, w, d, z, height, rgb, wall):
    hw, hd = w / 2 + 0.8, d / 2 + 1.4
    ridge = z + height
    b.face("toit", rgb, [(-hw, -hd, z), (hw, -hd, z), (hw, 0, ridge), (-hw, 0, ridge)])
    b.face("toit", rgb, [(hw, hd, z), (-hw, hd, z), (-hw, 0, ridge), (hw, 0, ridge)])
    for s in (-1, 1):
        x = s * (w / 2 - 0.05)
        b.face("mur", wall, [(x, -d / 2, z), (x, d / 2, z), (x, 0, ridge - 0.4)] if s > 0
               else [(x, d / 2, z), (x, -d / 2, z), (x, 0, ridge - 0.4)])
    b.box("toit", rgb, (0, 0, ridge), (w + 1.8, 1.0, 0.8))


def mansard_roof(b, w, d, z, height, rgb):
    """Toit brisé : pente raide puis terrasson, avec lucarnes."""
    lo = [(-w / 2 - 0.6, -d / 2 - 0.6, z), (w / 2 + 0.6, -d / 2 - 0.6, z),
          (w / 2 + 0.6, d / 2 + 0.6, z), (-w / 2 - 0.6, d / 2 + 0.6, z)]
    mid = [(x * (1 - 2.2 / w), y * (1 - 6.0 / d), z + height * 0.75) for x, y, _ in lo]
    top = [(x * 0.55, y * 0.12, z + height) for x, y, _ in lo]
    for a, c in ((lo, mid), (mid, top)):
        for i in range(4):
            j = (i + 1) % 4
            b.face("toit", rgb, [a[i], a[j], c[j], c[i]])
    b.face("toit", rgb, top)
    count = max(2, int(w // 9))
    for facing in (-1, 1):
        for i in range(count):
            x = -w / 2 + w / count * (i + 0.5)
            y = facing * (d / 2 - 1.2)
            zz = z + height * 0.34
            b.box("encadrement", TRIM, (x, y, zz), (3.6, 2.8, 4.2))
            b.box("vitre", GLASS, (x, y + facing * 1.45, zz), (2.2, 0.2, 3.0))
            b.box("toit", rgb, (x, y, zz + 2.4), (4.4, 3.6, 0.6))


def flat_roof(b, w, d, z, rgb):
    b.box("toit", rgb, (0, 0, z + 0.4), (w, d, 0.8))
    for s in (-1, 1):
        b.box("encadrement", TRIM, (0, s * (d / 2 - 0.4), z + 1.9), (w, 0.8, 2.4))
        b.box("encadrement", TRIM, (s * (w / 2 - 0.4), 0, z + 1.9), (0.8, d, 2.4))


def chimneys(b, w, d, z, n):
    for i in range(n):
        x = random.uniform(-w / 2 + 3, w / 2 - 3)
        y = random.uniform(-d / 5, d / 5)
        b.box("pierre", DARK_STONE, (x, y, z), (2.4, 2.4, 9))
        b.box("fer", IRON, (x, y, z + 5.1), (1.4, 1.4, 1.4))


def townhouse(b, w, d, floors, wall, roof, kind, shutters=None, balcony_floor=None, timber=False):
    """Immeuble de rue : rez-de-chaussée en pierre avec boutiques, étages, corniches, toit."""
    b.box("pierre", STONE, (0, 0, GROUND / 2 - 2), (w + 0.8, d + 0.8, GROUND + 4))
    height = GROUND + floors * FLOOR
    b.box("mur", wall, (0, 0, (GROUND + height) / 2), (w, d, height - GROUND))
    front = -d / 2 - 0.4
    bays = max(2, int(w // 9))
    step = w / bays
    door_bay = random.randrange(bays)
    for i in range(bays):
        x = -w / 2 + step * (i + 0.5)
        ww = step - 2.6
        b.box("bois", WOOD, (x, front - 0.15, 5.0), (ww, 0.5, 9.2))
        if i == door_bay:
            b.box("fer", IRON, (x + 0.9, front - 0.5, 4.4), (0.4, 0.4, 0.4))
            b.box("encadrement", TRIM, (x, front - 0.45, 4.8), (0.2, 0.1, 8.6))
        else:
            b.box("vitre", GLASS, (x, front - 0.45, 5.6), (ww - 1.2, 0.2, 6.4))
            b.box("store", (random.choice([(142, 52, 44), (46, 84, 96), (84, 98, 50), (150, 112, 48)])),
                  (x, front - 1.7, 10.2), (ww + 0.6, 3.2, 0.35), tilt=Matrix.Rotation(math.radians(24), 4, "X"))
        b.box("encadrement", TRIM, (x, front - 0.2, 10.4), (ww + 1.4, 0.6, 1.0))
    for f in range(floors + 1):
        z = GROUND + f * FLOOR
        b.box("encadrement", TRIM, (0, 0, z), (w + 1.2, d + 1.2, 0.75))
    for f in range(floors):
        z = GROUND + f * FLOOR + FLOOR * 0.52
        for facing in (-1, 1):
            windows(b, w, facing * d / 2, z, max(2, int(w // 7)), facing,
                    shutters=shutters, balcony=(f == balcony_floor and facing == -1))
        for s in (-1, 1):
            for y in (-d / 4, d / 4):
                b.box("encadrement", TRIM, (s * (w / 2 + 0.2), y, z), (0.4, 4.4, 6.6))
                b.box("vitre", GLASS, (s * (w / 2 + 0.45), y, z), (0.2, 3.4, 5.6))
        if timber:
            for i in range(int(w // 7) + 1):
                x = -w / 2 + i * w / int(w // 7)
                b.box("bois", WOOD, (x, -d / 2 - 0.15, GROUND + f * FLOOR + FLOOR / 2), (0.8, 0.4, FLOOR))
    if not timber:
        for s in (-1, 1):
            for k in range(int(height - GROUND) // 3):
                b.box("encadrement", TRIM, (s * (w / 2 - 0.5), -d / 2 - 0.15, GROUND + 1.6 + k * 3),
                      (2.2 if k % 2 else 1.4, 0.4, 1.7))
    if kind == "mansard":
        mansard_roof(b, w, d, height + 0.35, 12, roof)
        chimneys(b, w, d, height + 12, 3)
    elif kind == "gable":
        gable_roof(b, w, d, height + 0.35, d * 0.46, roof, wall)
        chimneys(b, w, d, height + d * 0.4, 2)
    else:
        flat_roof(b, w, d, height + 0.35, roof)
        chimneys(b, w, d, height + 4, 3)


def pyramid(b, key, rgb, x, y, z, radius, height, sides=4, spin=math.pi / 4):
    ring = [(x + math.cos(spin + i / sides * math.tau) * radius,
             y + math.sin(spin + i / sides * math.tau) * radius, z) for i in range(sides)]
    for i in range(sides):
        b.face(key, rgb, [ring[i], ring[(i + 1) % sides], (x, y, z + height)])


def cathedrale(b):
    wall, roof = (178, 168, 148), (70, 84, 96)
    b.box("pierre", wall, (0, 0, 24), (44, 96, 52))
    b.box("pierre", wall, (0, 10, 18), (78, 28, 40))
    for y0, length, half, z, h in ((0, 98, 23.5, 50, 24),):
        b.face("toit", roof, [(-half, y0 - length / 2, z), (0, y0 - length / 2, z + h), (0, y0 + length / 2, z + h), (-half, y0 + length / 2, z)])
        b.face("toit", roof, [(half, y0 + length / 2, z), (0, y0 + length / 2, z + h), (0, y0 - length / 2, z + h), (half, y0 - length / 2, z)])
        for s in (-1, 1):
            y = y0 + s * 47.9
            b.face("pierre", wall, [(-22, y, z), (22, y, z), (0, y, z + h - 1)])
    b.face("toit", roof, [(-39, -4.5, 38), (39, -4.5, 38), (39, 10, 52), (-39, 10, 52)])
    b.face("toit", roof, [(39, 24.5, 38), (-39, 24.5, 38), (-39, 10, 52), (39, 10, 52)])
    for s in (-1, 1):
        x = s * 21
        b.box("pierre", wall, (x, -52, 48), (17, 17, 100))
        for z in (30, 56, 82, 98):
            b.box("encadrement", TRIM, (x, -52, z), (18.4, 18.4, 1.4))
        b.box("vitre", GLASS, (x, -60.7, 70), (5, 0.4, 17))
        b.box("vitre", GLASS, (x, -60.7, 91), (7, 0.4, 9))
        pyramid(b, "toit", roof, x, -52, 98.6, 12, 46)
        for y in range(-30, 46, 15):
            b.box("pierre", DARK_STONE, (s * 24.5, y, 18), (5, 3.4, 40))
            pyramid(b, "encadrement", TRIM, s * 24.5, y, 38, 3, 9)
            if not -4 < y < 24:
                b.box("vitre", GLASS, (s * 22.2, y + 7.5, 28), (0.4, 5.5, 22))
    b.box("bois", WOOD, (0, -48.4, 9), (11, 0.8, 18))
    pyramid(b, "encadrement", TRIM, 0, -49, 18, 9, 9)
    for i in range(14):
        a = i / 14 * math.tau
        b.box("encadrement", TRIM, (math.cos(a) * 7, -48.5, 38 + math.sin(a) * 7), (3.3, 0.8, 1.2),
              tilt=Matrix.Rotation(-a - math.pi / 2, 4, "Y"))
    b.box("vitre", (96, 80, 130), (0, -48.2, 38), (10, 0.4, 10))


def hotel_de_ville(b):
    wall, roof = (204, 188, 158), (62, 74, 90)
    townhouse(b, 64, 34, 3, wall, roof, "mansard", balcony_floor=0)
    b.box("mur", wall, (0, -15, 48), (18, 16, 56))
    b.box("encadrement", TRIM, (0, -15, 76.5), (20, 18, 1.6))
    pyramid(b, "toit", roof, 0, -15, 77, 13, 26)
    for i in range(16):
        a = i / 16 * math.tau
        b.box("fer", IRON, (math.cos(a) * 4.6, -23.4, 66 + math.sin(a) * 4.6), (1.9, 0.5, 0.7),
              tilt=Matrix.Rotation(-a - math.pi / 2, 4, "Y"))
    b.box("encadrement", TRIM, (0, -23.15, 66), (8, 0.3, 8))
    b.box("fer", IRON, (0, -23.5, 67.5), (0.4, 0.2, 3.4))
    b.box("fer", IRON, (1.2, -23.5, 66), (2.6, 0.2, 0.4))


def halle(b):
    """Halle de marché ouverte."""
    roof = (136, 70, 50)
    b.box("pierre", STONE, (0, 0, 0), (66, 40, 2))
    for x in range(-30, 31, 12):
        for y in (-17, 0, 17):
            b.box("bois", WOOD, (x, y, 9), (1.8, 1.8, 18))
        b.box("bois", WOOD, (x, 0, 17.5), (1.2, 37, 1.2))
    for y in (-17, 17):
        b.box("bois", WOOD, (0, y, 17.5), (62, 1.2, 1.2))
    gable_roof(b, 66, 38, 18.2, 17, roof, (178, 150, 110))


def grand_moulin(b):
    wall, roof = (218, 208, 188), (130, 62, 46)
    sides = 12
    for z0, z1, r0, r1 in ((-2, 12, 20, 18.5), (12, 60, 17, 10.5)):
        b.tube("mur" if z0 > 0 else "pierre", wall if z0 > 0 else STONE, (0, 0, z0), (0, 0, z1), r0, r1, sides)
    pyramid(b, "toit", roof, 0, 0, 59, 14, 18, sides, 0)
    b.box("bois", WOOD, (0, -17.8, 5), (7, 1.4, 11))
    for z in (24, 38, 50):
        b.box("vitre", GLASS, (0, -(17 - (z - 12) * 0.135) - 0.1, z), (3, 0.8, 4.5))
    hub = Vector((0, -16, 56))
    b.box("bois", WOOD, (0, -13.5, 56), (3, 7, 3))
    for i in range(4):
        rot = Matrix.Rotation(i * math.pi / 2 + 0.5, 4, "Y")
        def at(x, z, y=0.0):
            return hub + rot @ Vector((x, y, z))
        b.box("bois", WOOD, at(0, 18), (1.2, 0.8, 36), tilt=rot)
        for k in range(9):
            b.box("bois", WOOD, at(4, 9 + k * 3.2), (8.4, 0.4, 0.4), tilt=rot)
        b.box("toile", (226, 216, 194), at(4.2, 22, 0.4), (7.6, 0.2, 27), tilt=rot)


def rempart(b):
    """Segment de rempart de 48 studs."""
    b.box("pierre", STONE, (0, 0, 14), (48, 9, 34))
    b.box("pierre", DARK_STONE, (0, 0, 1), (48.4, 12, 8))
    b.box("pierre", DARK_STONE, (0, 0, 31.4), (48.4, 11.4, 1.2))
    for s in (-1, 1):
        for i in range(6):
            b.box("pierre", STONE, (-20 + i * 8, s * 4.8, 34.5), (4.6, 1.6, 5))


def tour(b):
    """Tour de rempart ronde à toit conique."""
    b.tube("pierre", STONE, (0, 0, -3), (0, 0, 52), 14, 12.6, 14)
    b.tube("pierre", DARK_STONE, (0, 0, 46), (0, 0, 54), 15, 15, 14)
    pyramid(b, "toit", (70, 84, 96), 0, 0, 54, 17, 28, 14, 0)
    for z in (18, 34):
        for a in range(4):
            t = a * math.pi / 2
            b.box("vitre", (30, 32, 36), (math.cos(t) * 13.2, math.sin(t) * 13.2, z), (1.4, 1.4, 6), rot_z=t)


def porte(b):
    """Porte de ville : passage de 22 studs entre deux tours carrées."""
    for s in (-1, 1):
        x = s * 20
        b.box("pierre", STONE, (x, 0, 25), (18, 22, 56))
        b.box("pierre", DARK_STONE, (x, 0, 53), (20.5, 24.5, 4))
        pyramid(b, "toit", (70, 84, 96), x, 0, 55, 16, 22)
        b.box("toile", (126, 44, 40), (x, -11.4, 32), (6, 0.3, 20))
    b.box("pierre", STONE, (0, 0, 36), (23, 15, 16))
    for i in range(5):
        b.box("pierre", STONE, (-9 + i * 4.5, -6.5, 46), (2.8, 2, 4))
    for i in range(7):
        b.box("fer", IRON, (-9 + i * 3, 0, 27), (0.7, 0.7, 4))


ROOF_SLATE, ROOF_TILE, ROOF_BLUE = (76, 80, 90), (146, 72, 48), (60, 86, 108)

BUILDINGS = {
    "Immeuble_ocre": lambda b: townhouse(b, 30, 28, 3, (214, 180, 126), ROOF_SLATE, "mansard", balcony_floor=0),
    "Immeuble_creme": lambda b: townhouse(b, 38, 30, 4, (228, 216, 190), ROOF_SLATE, "mansard", balcony_floor=1),
    "Immeuble_brique": lambda b: townhouse(b, 26, 28, 4, (164, 92, 70), ROOF_BLUE, "gable", shutters=(60, 82, 70)),
    "Immeuble_rose": lambda b: townhouse(b, 22, 26, 3, (210, 156, 136), ROOF_TILE, "gable", shutters=(92, 116, 128)),
    "Immeuble_gris": lambda b: townhouse(b, 34, 28, 5, (180, 180, 176), (92, 92, 96), "flat", balcony_floor=2),
    "Immeuble_colombage": lambda b: townhouse(b, 24, 26, 3, (222, 206, 174), ROOF_TILE, "gable", timber=True),
    "Maison_bourgeoise": lambda b: townhouse(b, 44, 30, 2, (196, 204, 192), ROOF_BLUE, "mansard", shutters=(80, 66, 50), balcony_floor=0),
    "Cathedrale": cathedrale,
    "HotelDeVille": hotel_de_ville,
    "Halle": halle,
    "GrandMoulin": grand_moulin,
    "Rempart": rempart,
    "Tour": tour,
    "PorteDeVille": porte,
}


def main():
    reset()
    os.makedirs(EXPORT, exist_ok=True)
    os.makedirs(PREVIEW, exist_ok=True)
    layout = {
        "Immeuble_ocre": (-100, 0), "Immeuble_creme": (-62, 0), "Immeuble_brique": (-26, 0),
        "Immeuble_rose": (2, 0), "Immeuble_gris": (34, 0), "Immeuble_colombage": (68, 0),
        "Maison_bourgeoise": (108, 0), "Cathedrale": (-20, 170), "HotelDeVille": (-110, 100),
        "Halle": (70, 80), "GrandMoulin": (140, 120), "Rempart": (80, 240), "Tour": (125, 240),
        "PorteDeVille": (-120, 240),
    }
    manifest = {}
    for i, (name, fn) in enumerate(BUILDINGS.items()):
        random.seed(200 + i)
        b = Builder(name)
        fn(b)
        x, y = layout[name]
        root, report = b.finish((x, y, 0))
        export_glb(root, os.path.join(EXPORT, name + ".glb"))
        manifest[name] = report
        print("BAT", name, sum(v["tris"] for v in report.values()))
    with open(os.path.join(EXPORT, "batiments.json"), "w", encoding="utf-8") as f:
        json.dump(manifest, f, indent=1)
    render(os.path.join(PREVIEW, "batiments.png"), (0, 70, 35), 400, 150)


main()
