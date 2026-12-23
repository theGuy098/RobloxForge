#!/usr/bin/env python3
"""Dessine en PNG les positions écrites par exporter.luau.

Usage : python3 tools/apercus/dessiner.py <fichier.json> <dossier> [filtre]
Simulation : le corps est fait de blocs aux proportions du rig, sans les vêtements, textures ni lumières du jeu.
"""
import json
import math
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

SIZES = {  # tailles approchées des membres (studs)
    "UpperTorso": (1.5, 1.55, 0.85), "LowerTorso": (1.45, 0.72, 0.85), "Head": (1.05, 1.15, 1.05),
    "RightUpperArm": (0.5, 1.15, 0.55), "RightLowerArm": (0.45, 1.05, 0.5), "RightHand": (0.4, 0.55, 0.45),
    "RightUpperLeg": (0.72, 1.5, 0.75), "RightLowerLeg": (0.62, 1.05, 0.68), "RightFoot": (0.62, 0.5, 1.05),
}
for _name in list(SIZES):
    if _name.startswith("Right"):
        SIZES["Left" + _name[5:]] = SIZES[_name]
COLORS = {
    "UpperTorso": (92, 104, 128), "LowerTorso": (74, 62, 52), "Head": (214, 172, 138),
    "UpperArm": (92, 104, 128), "LowerArm": (206, 164, 130), "Hand": (214, 172, 138),
    "UpperLeg": (74, 62, 52), "LowerLeg": (74, 62, 52), "Foot": (56, 42, 32),
}
FLOOR = -3.733
BACK = (58, 62, 70)


def font(size, title=False):
    for path in ("/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf" if title else "",
                 "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"):
        try:
            return ImageFont.truetype(path, size)
        except OSError:
            continue
    return ImageFont.load_default()


class Camera:
    def __init__(self, eye, target, fov, width, height):
        self.eye = np.array(eye, float)
        forward = np.array(target, float) - self.eye
        self.f = forward / np.linalg.norm(forward)
        self.r = np.cross(self.f, (0, 1, 0))
        self.r /= np.linalg.norm(self.r)
        self.u = np.cross(self.r, self.f)
        self.k = height / 2 / math.tan(math.radians(fov) / 2)
        self.w, self.h = width, height

    def project(self, points):
        d = np.asarray(points, float) - self.eye
        z = d @ self.f
        return np.stack([self.w / 2 + d @ self.r / z * self.k, self.h / 2 - d @ self.u / z * self.k, z], 1)


class Canvas:
    """Petit moteur de rendu : triangles, tampon de profondeur, une lumière."""

    def __init__(self, camera):
        self.cam = camera
        self.rgb = np.tile(np.array(BACK, float), (camera.h, camera.w, 1))
        self.depth = np.full((camera.h, camera.w), 1e9)

    def triangle(self, pts, color, clear=0.0, write=True):
        p = self.cam.project(pts)
        if (p[:, 2] < 0.1).any():
            return
        x0, x1 = max(0, int(p[:, 0].min())), min(self.cam.w - 1, int(p[:, 0].max()) + 1)
        y0, y1 = max(0, int(p[:, 1].min())), min(self.cam.h - 1, int(p[:, 1].max()) + 1)
        if x0 > x1 or y0 > y1:
            return
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
        (ax, ay, az), (bx, by, bz), (cx, cy, cz) = p
        area = (bx - ax) * (cy - ay) - (by - ay) * (cx - ax)
        if abs(area) < 1e-6:
            return
        w1 = ((bx - gx) * (cy - gy) - (by - gy) * (cx - gx)) / area
        w2 = ((cx - gx) * (ay - gy) - (cy - gy) * (ax - gx)) / area
        w3 = 1 - w1 - w2
        z = 1 / np.maximum(1e-9, w1 / az + w2 / bz + w3 / cz)
        sub = self.depth[y0:y1 + 1, x0:x1 + 1]
        hit = (w1 >= 0) & (w2 >= 0) & (w3 >= 0) & (z < sub)
        area_rgb = self.rgb[y0:y1 + 1, x0:x1 + 1]
        area_rgb[hit] = area_rgb[hit] * clear + np.array(color, float) * (1 - clear)
        if write:
            sub[hit] = z[hit]

    def box(self, f, size, color, glow=False, clear=0.0):
        p, x, y, z = (np.array(f[k], float) for k in "pxyz")
        hx, hy, hz = x * size[0] / 2, y * size[1] / 2, z * size[2] / 2
        light = np.array((0.45, 0.8, -0.35)) / np.linalg.norm((0.45, 0.8, -0.35))
        for a, b, c, n in ((hx, hy, hz, z), (hy, hz, hx, x), (hz, hx, hy, y)):
            for side in (1, -1):
                normal = n * side
                shade = 1.0 if glow else 0.5 + 0.32 * max(0, normal @ light) + 0.18 * abs(normal @ -self.cam.f)
                q = [p + c * side + a * i + b * j for i, j in ((1, 1), (-1, 1), (-1, -1), (1, -1))]
                col = np.clip(np.array(color) * shade, 0, 255)
                self.triangle(np.array(q[:3]), col, clear, clear < 0.5)
                self.triangle(np.array([q[0], q[2], q[3]]), col, clear, clear < 0.5)

    def cylinder(self, f, size, color, clear=0.0):
        # Couché sur x, comme dans Roblox : trois blocs croisés suffisent pour la silhouette.
        for angle in (0, 30, 60):
            a = math.radians(angle)
            y, z = np.array(f["y"]), np.array(f["z"])
            g = {"p": f["p"], "x": f["x"], "y": y * math.cos(a) + z * math.sin(a),
                 "z": z * math.cos(a) - y * math.sin(a)}
            self.box(g, (size[0], size[1] * 0.9, size[2] * 0.9), color, clear=clear)

    def image(self):
        return Image.fromarray(np.clip(self.rgb, 0, 255).astype("uint8"))


def person(canvas, shot):
    for i in range(-3, 4):  # damier au sol, pour lire les appuis
        for j in range(-3, 4):
            c = (74, 80, 86) if (i + j) % 2 else (66, 71, 78)
            q = [(i - .5, FLOOR, j - .5), (i + .5, FLOOR, j - .5), (i + .5, FLOOR, j + .5), (i - .5, FLOOR, j + .5)]
            canvas.triangle(np.array(q[:3]), c)
            canvas.triangle(np.array([q[0], q[2], q[3]]), c)
    for name, f in shot["bones"].items():
        if name in SIZES:
            short = name.replace("Right", "").replace("Left", "")
            color = np.array(COLORS[short], float)
            if name.startswith("Left"):
                color = color * 0.88
            canvas.box(f, SIZES[name], color)
            if name == "Head":  # visage : deux yeux, pour lire le regard
                p, x, y, z = (np.array(f[k]) for k in "pxyz")
                for side in (-0.2, 0.2):
                    eye = dict(f, p=p + x * side + y * 0.1 - z * 0.54)
                    canvas.box(eye, (0.12, 0.2, 0.04), (40, 30, 26))
                hair = dict(f, p=p + y * 0.42 + z * 0.08)
                canvas.box(hair, (1.15, 0.45, 1.1), (88, 58, 38))
    for part in sorted(shot["parts"], key=lambda e: e["clear"]):
        if part["clear"] >= 0.98:
            continue
        if part["shape"] == "cylinder":
            canvas.cylinder(part, part["size"], part["color"], part["clear"])
        else:
            canvas.box(part, part["size"], part["color"], part["glow"], part["clear"])


VIEWS = {
    "face": ((4.6, 1.6, -8.6), (0, -0.9, -0.4), 46),
    "jeu": ((2.4, 2.9, 8.5), (1.2, 0.6, -4.0), 46),
}


def sheet(name, data, folder):
    w, h, shots = 236, 260, data["shots"]
    out = Image.new("RGB", (w * len(shots), h * len(VIEWS) + 26), (30, 32, 36))
    d = ImageDraw.Draw(out)
    for row, (view, (eye, target, fov)) in enumerate(VIEWS.items()):
        for col, shot in enumerate(shots):
            canvas = Canvas(Camera(eye, target, fov, w, h))
            person(canvas, shot)
            cell = canvas.image()
            if view == "jeu" and shot["corners"] and shot["t"] >= data["reveal"] - 0.05:
                p = canvas.cam.project(np.array(shot["corners"]))
                ImageDraw.Draw(cell).rectangle(
                    (p[:, 0].min(), p[:, 1].min(), p[:, 0].max(), p[:, 1].max()), outline=(255, 90, 70))
            out.paste(cell, (w * col, 26 + h * row))
    for col, shot in enumerate(shots):
        mark = "  page" if shot["t"] >= data["reveal"] else ""
        d.text((w * col + 6, 6), f"{shot['t']:.2f} s{mark}", fill=(230, 224, 210), font=font(13))
    out.save(f"{folder}/{name}.png")


def menu(data, palette, day, gold, folder):
    k = 2  # suréchantillonnage : bords lisses
    w, h = data["width"], data["height"]
    img = Image.new("RGB", (w * k, h * k), (96, 112, 92))
    d = ImageDraw.Draw(img)
    for i in range(h * k):  # ciel et sol, pour juger la lisibilité sur le monde
        t = i / (h * k)
        c = (150 - 60 * t, 172 - 60 * t, 190 - 110 * t) if t < 0.52 else (104, 118 - 30 * t, 74)
        d.line((0, i, w * k, i), fill=tuple(int(v) for v in c))
    veil = Image.new("RGB", img.size, (0, 0, 0))
    img = Image.blend(img, veil, 0.38)

    def disc(x, y, r, color, alpha, outline, width):
        layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
        ImageDraw.Draw(layer).ellipse([(x - r) * k, (y - r) * k, (x + r) * k, (y + r) * k],
                                      fill=(*color, int(255 * alpha)), outline=tuple(outline) + (255,),
                                      width=int(width * k))
        img.paste(layer, (0, 0), layer)

    ink, soft = tuple(palette["ink"]), tuple(palette["inkSoft"])
    chosen = next((i for i in data["items"] if i["selected"]), None)
    disc(data["x"], data["y"], data["core"] * 0.7, tuple(palette["paper"]), 0.72, gold["core"], 1.5)
    for item in data["items"]:
        for s in item["crack"]:
            ImageDraw.Draw(img).line([s["x1"] * k, s["y1"] * k, s["x2"] * k, s["y2"] * k], fill=tuple(gold["core"]),
                                     width=max(1, int(s["width"] * k)))
        on = item["selected"]
        r = item["size"] / 2 * (1.12 if on else 1)
        disc(item["x"], item["y"], r, tuple(day["paper"] if on else palette["paper"]), 1 if on else 0.88,
             gold["core"] if on else palette["trim"], 2.5 if on else 1.5)
        glyph(ImageDraw.Draw(img), item, r * 2 * 0.52, tuple(day["ink"]) if on else ink, k, data)
        if item.get("caption"):
            c = item["caption"]
            anchor = {"left": "lm", "right": "rm", "center": "mm"}[item["align"]]
            x = {"left": c["x"], "right": c["x"] + c["w"], "center": c["x"] + c["w"] / 2}[item["align"]]
            ImageDraw.Draw(img).text((x * k, (c["y"] + c["h"] / 2) * k), item["text"], anchor=anchor,
                                     fill=tuple(gold["light"]) if on else ink, font=font(14 * k),
                                     stroke_width=k, stroke_fill=tuple(palette["paper"]))
    text = chosen["text"] if chosen else data["centre"]
    size = 17 if data["core"] > 60 else 13
    while size > 9 and font(size * k, True).getlength(text) > data["core"] * 1.25 * k:
        size -= 1
    ImageDraw.Draw(img).text((data["x"] * k, data["y"] * k), text, anchor="mm", fill=ink if chosen else soft,
                             font=font(size * k, True))
    img.resize((w, h), Image.LANCZOS).save(f"{folder}/menu_{data['name']}.png")


def gold_window(data, palette, gold, folder):
    k, w, h = 2, data["width"] + 120, data["height"] + 90
    img = Image.new("RGB", (w * k, h * k), (92, 108, 96))
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    d.rounded_rectangle([60 * k, 45 * k, (w - 60) * k, (h - 45) * k], 4 * k, fill=(*palette["paper"], 219))
    for s in data["crack"]:
        d.line([(s["x1"] + 60) * k, (s["y1"] + 45) * k, (s["x2"] + 60) * k, (s["y2"] + 45) * k],
               fill=(*gold["core"], 255), width=max(1, round(s["width"] * k)))
    img.paste(layer, (0, 0), layer)
    d = ImageDraw.Draw(img)
    d.text((w * k / 2, 96 * k), "La marque s'éveille", anchor="mm", fill=tuple(gold["light"]), font=font(24 * k, True))
    d.multiline_text((w * k / 2, 142 * k), "Elle a déjà brûlé une main avant la tienne.\nTu sais laquelle.", anchor="mm",
                     align="center", fill=tuple(palette["ink"]), font=font(16 * k, True), spacing=8 * k)
    img.resize((w, h), Image.LANCZOS).save(f"{folder}/fenetre_or.png")


def glyph(d, item, size, color, k, data):
    s = size / data["unit"]
    ox, oy = item["x"] - size / 2, item["y"] - size / 2
    width = max(1, round(max(1.4, data["stroke"] * s) * k))

    def at(x, y):
        return ((ox + x * s) * k, (oy + y * s) * k)

    for shape in item["shapes"]:
        kind, v = shape[0], shape[1:]
        if kind == "l":
            pts = [at(v[i], v[i + 1]) for i in range(0, len(v), 2)]
            d.line(pts, fill=color, width=width, joint="curve")
        elif kind in "od":
            r = v[2] * s * k
            cx, cy = at(v[0], v[1])
            box = [cx - r, cy - r, cx + r, cy + r]
            d.ellipse(box, fill=color if kind == "d" else None, outline=color, width=width)
        elif kind == "r":
            d.rounded_rectangle([*at(v[0], v[1]), *at(v[0] + v[2], v[1] + v[3])], v[4] * s * k, outline=color,
                                width=width)


def main():
    data = json.load(open(sys.argv[1]))
    folder, only = sys.argv[2], sys.argv[3] if len(sys.argv) > 3 else ""
    for group, prefix in (("gestes", "geste_"), ("emotes", "emote_")):
        if isinstance(data[group], dict):
            for name, value in data[group].items():
                if only in prefix + name:
                    sheet(prefix + name, value, folder)
    if only in "fenetre_or":
        gold_window(data["or_fenetre"], data["palette"], data["or_"], folder)
    for value in data["menus"]:
        if only in "menu_" + value["name"]:
            menu(value, data["palette"], data["jour"], data["or_"], folder)


main()
