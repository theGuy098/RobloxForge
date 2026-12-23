"""Générateurs renforcés de la famille campagne : chalets, fermes (cour en L ou en U) et 16 ermitages tous différents.

Chargé par premium_campagne.py (`ext.bind(globals())` puis `GEN.update(ext.GEN)`), pour réutiliser la classe B et les palettes.
Repère : Roblox local (x droite, y haut, z arrière, façade = -Z), pivot au sol au centre de l'emprise.
"""
import math
import random

B = pick = F0 = FC = DOOR_H = L = G = None


def bind(ns):
    globals().update({k: ns[k] for k in ("B", "pick", "F0", "FC", "DOOR_H", "L", "G")})


# ------------------------------------------------------------------ briques communes
def pseudo(b, cx, cz, w, d, top, roof="gable", rh=3.0, ridge="x", floors=1, door=True, rad=None):
    """Enveloppe d'un élément sans `wing` (sert à l'emprise, à la porte du catalogue et à la version lointaine)."""
    rec = dict(cx=cx, cz=cz, w=w, d=d, floors=floors, top=top, ridge=ridge, roof=roof, pitch=1, door_u=0.0 if door else None, fh=FC, rh=rh, y0=top, jetty=0.0, pseudo=True)
    if rad:
        rec["rad"] = rad
    b.wings.append(rec)
    return rec


def rock(g, cx, cz, rx, rz, h, rings, sides, seed, y0=-2.0, mossy=0.15):
    """Rocher à facettes irrégulières (anneaux bruités), faces Stone / StoneD / Moss."""
    rnd = random.Random(seed)
    rp = []
    for k in range(rings + 1):
        t = k / rings
        sc = 0.0 if k == rings else (1.0 - t ** 2.2) ** 0.55
        y = y0 + (h - y0) * t
        pts = []
        for i in range(sides):
            a = i / sides * math.tau
            j = 1 + rnd.uniform(-0.16, 0.16)
            pts.append((cx + math.cos(a) * rx * sc * j, y + (rnd.uniform(-0.35, 0.35) if 0 < k < rings else 0.0), cz + math.sin(a) * rz * sc * j))
        rp.append(pts)
    for k in range(rings):
        for i in range(sides):
            j = (i + 1) % sides
            a, b_, c_, d_ = rp[k][i], rp[k][j], rp[k + 1][j], rp[k + 1][i]
            roll = rnd.random()
            slot = "Moss" if (k >= rings - 2 and roll < mossy * 2.2) else ("StoneD" if roll < 0.3 else "Stone")
            g.quad(slot, [a, b_, c_, d_], ((a[0] + c_[0]) / 2 - cx, 0.35, (a[2] + c_[2]) / 2 - cz))


def wheel(g, slot, cx, cy, cz, r, th, sides=10, hub=True):
    """Roue à axe selon x."""
    ring = [(math.cos(i / sides * math.tau) * r, math.sin(i / sides * math.tau) * r) for i in range(sides)]
    for sx in (-1, 1):
        g.poly(slot, [(cx + sx * th / 2, cy + p[0], cz + p[1]) for p in ring], (sx, 0, 0))
    for i in range(sides):
        j = (i + 1) % sides
        a, b_ = ring[i], ring[j]
        g.quad(slot, [(cx - th / 2, cy + a[0], cz + a[1]), (cx + th / 2, cy + a[0], cz + a[1]), (cx + th / 2, cy + b_[0], cz + b_[1]), (cx - th / 2, cy + b_[0], cz + b_[1])],
               (0, a[0] + b_[0], a[1] + b_[1]))
    if hub:
        g.box("Iron", (cx, cy, cz), (th + 0.5, r * 0.35, r * 0.35), skip=())


def ivy(g, cx, cz, R, y0, y1, n, seed, slot="Ivy", sides_tangent=(1.6, 3.4)):
    """Plaques de lierre sur un fût de rayon R."""
    rnd = random.Random(seed)
    for _ in range(n):
        a = rnd.uniform(0, math.tau)
        wt = rnd.uniform(*sides_tangent)
        ht = rnd.uniform(2.0, 6.0)
        y = rnd.uniform(y0, max(y0 + 0.1, y1 - ht))
        t_ = (-math.sin(a), 0, math.cos(a))
        n_ = (math.cos(a), 0, math.sin(a))
        c = (cx + n_[0] * (R + 0.12), y + ht / 2, cz + n_[2] * (R + 0.12))
        g.obox(slot, c, (wt, ht, 0.3), (t_, (0, 1, 0), n_), skip=("ny", "nz", "px", "nx"))


def planks(b, rec, floor, step=1.7, faces=("front", "back", "left", "right")):
    g, w, d = b.g, rec["w"], rec["d"]
    fh, jj = rec["fh"], (rec.get("jetty", 0.0) if floor > 0 else 0.0)
    v0, v1 = F0 + floor * fh + 0.8, F0 + (floor + 1) * fh - 0.05
    if b.level >= 2:
        step *= 1.6
    with g.at(rec["cx"], 0, rec["cz"]):
        for face in faces:
            Lf = w if face in ("front", "back") else d
            n = max(3, int(Lf / step))
            for i in range(n):
                if i % 2:
                    continue
                u = -Lf / 2 + (i + 0.5) * Lf / n
                g.flat("WoodD", face, w + jj, d + jj, u - 0.14, u + 0.14, v0, v1, 0.08)


def courses(b, rec, step=2.7):
    """Assises de pierre en relief léger sur le rez-de-chaussée (joints sombres + quelques pierres claires)."""
    g, w, d, r = b.g, rec["w"], rec["d"], b.rnd
    if b.level >= 2:
        return
    with g.at(rec["cx"], 0, rec["cz"]):
        for face in ("front", "back", "left", "right"):
            Lf = w if face in ("front", "back") else d
            for k in range(3):
                v = F0 + 1.9 + k * step
                g.flat("StoneD", face, w, d, -Lf / 2 + 0.3, Lf / 2 - 0.3, v, v + 0.3, 0.06)
                for _ in range(3):
                    u = r.uniform(-Lf / 2 + 1.5, Lf / 2 - 1.5)
                    g.flat("StoneD", face, w, d, u - 0.12, u + 0.12, v - step + 0.3, v, 0.06)


def balcony2(b, rec, width, depth=3.4, fl=1):
    """Balcon de bois ajouré : plancher sur solives, consoles en V, balustres, lisses."""
    g, d, jj = b.g, rec["d"], rec.get("jetty", 0.0)
    b.notes.append(("ba2", fl, width))
    y = F0 + fl * rec["fh"]
    zf = -(d + jj) / 2
    with g.at(rec["cx"], 0, rec["cz"] + zf):
        g.box("Wood", (0, y + 0.1, -depth / 2), (width, 0.45, depth), skip=("ny",))
        nj = max(3, int(width // 3.2))
        for i in range(nj + 1):
            x = -width / 2 + 0.4 + i * (width - 0.8) / nj
            g.box("WoodD", (x, y - 0.45, -depth / 2), (0.45, 0.5, depth), skip=("py",))
        for sx in (-1, 1):
            x = sx * (width / 2 - 1.0)
            ln = math.hypot(3.0, depth)
            az = (0, 3.0 / ln, -depth / ln)
            ay = (0, depth / ln, 3.0 / ln)
            g.obox("Wood", (x, y - 1.7, -depth / 2), (0.45, 0.45, ln), ((1, 0, 0), ay, az))
        nb = int((width - 0.6) // 1.4)
        for i in range(nb + 1):
            x = -width / 2 + 0.3 + i * (width - 0.6) / nb
            g.box("Wood", (x, y + 1.7, -depth + 0.3), (0.24, 2.6, 0.24), skip=("ny", "py"))
        for yy in (y + 1.2, y + 3.0):
            g.box("Wood", (0, yy, -depth + 0.3), (width, 0.3, 0.38), skip=("ny",))
        for sx in (-1, 1):
            for yy in (y + 1.2, y + 3.0):
                g.box("Wood", (sx * (width / 2 - 0.3), yy, -depth / 2), (0.38, 0.3, depth), skip=("ny",))
            g.box("Wood", (sx * (width / 2 - 0.3), y + 1.7, -depth + 0.3), (0.5, 3.2, 0.5), skip=("ny",))
            g.box("Wood", (sx * (width / 2 - 0.3), y + 1.7, -0.3), (0.5, 3.2, 0.5), skip=("ny",))


def woodpile2(b, x, z, length=7.0, rot_yaw=0):
    """Gros tas de bûches sous auvent : bloc, bouts de bûches visibles, petit toit, billot et hache."""
    g, r = b.g, b.rnd
    b.notes.append(("wp2", round(length)))
    with g.at(x, 0, z, rot_yaw):
        g.box("Wood", (0, F0 + 1.9, 0), (length, 3.8, 2.6), skip=("ny", "nz"))
        n = int(length / 1.1)
        for i in range(n):
            for j in range(3):
                if r.random() < 0.82:
                    u = -length / 2 + 0.55 + i * (length - 1.1) / max(1, n - 1)
                    g.quad("WoodD" if (i + j) % 2 else "Wall", [(u - 0.4, F0 + 0.5 + j * 1.1, -1.32), (u + 0.4, F0 + 0.5 + j * 1.1, -1.32),
                                                            (u + 0.4, F0 + 1.3 + j * 1.1, -1.32), (u - 0.4, F0 + 1.3 + j * 1.1, -1.32)], (0, 0, -1))
        for sx in (-1, 1):
            g.box("Wood", (sx * (length / 2 + 0.2), F0 + 2.4, -1.5), (0.4, 4.8, 0.4), skip=("ny",))
        g.quad2("Roof", [(-length / 2 - 0.8, F0 + 4.9, 1.4), (length / 2 + 0.8, F0 + 4.9, 1.4), (length / 2 + 0.8, F0 + 4.0, -2.2), (-length / 2 - 0.8, F0 + 4.0, -2.2)], (0, 1, -0.4))
        g.tube("WoodD", (length / 2 + 2.2, -2.4), 0.9, 0.9, F0, F0 + 1.5, 7, 0.0, cap_top=True)
        g.box("Iron", (length / 2 + 2.2, F0 + 1.75, -2.4), (0.9, 0.25, 0.25), skip=())


def side_chimney(b, rec, side, body="Stone"):
    """Souche extérieure adossée au pignon, qui dépasse du faîtage."""
    g = b.g
    b.notes.append(("sc", side))
    w, d = rec["w"], rec["d"]
    top = rec["y0"] + rec["rh"] + 3.4
    with g.at(rec["cx"] + side * (w / 2 + 1.5), 0, rec["cz"]):
        g.box(body, (0, (top - 0.5) / 2 + 0.2, 0), (3.0, top + 1.1, 4.4), skip=("ny", "py"))
        g.box("Trim", (0, F0 + 5.0, 0), (3.3, 0.5, 4.7), skip=("ny",))
        g.box("Trim", (0, rec["y0"] - 0.3, 0), (3.3, 0.5, 4.7), skip=("ny",))
        g.box(body, (0, top + 0.5, 0), (3.5, 0.8, 5.0), skip=("ny",))
        g.box("Iron", (0, top + 1.0, 0), (1.8, 0.4, 2.6), skip=("ny",))
        for k in range(5):
            g.flat("StoneD", "right" if side > 0 else "left", w, d, -2.0, 2.0, F0 + 1.5 + k * 1.9, F0 + 1.8 + k * 1.9, 0.0) if False else None


def lantern(b, x, z, y=None, face_dir=-1):
    g = b.g
    y = F0 + 7.2 if y is None else y
    g.box("Iron", (x, y + 0.4, z), (0.2, 0.2, 1.0), skip=())
    g.box("Glow", (x, y - 0.2, z + face_dir * 0.4), (0.7, 0.9, 0.7), skip=())


# ------------------------------------------------------------------ CHALET
def gen_chalet2(seed, level):
    b = B(f"chalet_{seed}", "chalet", seed, level)
    r, g = b.rnd, b.g
    w, d = pick(r, (16, 20, 20, 24)), pick(r, (12, 12, 16))
    pitch = pick(r, (0.5, 0.6, 0.7))
    jet = pick(r, (0.0, 0.9, 1.3))
    du = pick(r, (0.0, 0.0, -w / 4, w / 4))
    rf = "gable"
    rec = b.wing(0, 0, w, d, 2, "x", rf, pitch, "Stone", "Wood", door_u=du, timber=False, ox=3.8, oz=3.8, jetty=jet)
    courses(b, rec)
    planks(b, rec, 1)
    sig = ["chalet", w, d, pitch, jet]
    plan = r.choice(("rect", "rect", "L", "wing"))
    if plan == "L":
        ww, wd = pick(r, (8, 12)), pick(r, (8, 12))
        sx = r.choice((-1, 1))
        wr = b.wing(sx * (w / 2 - ww / 2), d / 2 + wd / 2, ww, wd, 2, "z", "gable", pitch + 0.1, "Stone", "Wood", hidden=("front",), ox=2.4, oz=2.6, jetty=jet)
        courses(b, wr)
        planks(b, wr, 1, faces=("back", "left", "right"))
        sig += ["L", ww, wd]
    elif plan == "wing":
        ww = pick(r, (8, 12))
        sx = r.choice((-1, 1))
        wr = b.wing(sx * (w / 2 + ww / 2), 0, ww, d - 4, 1, "x", "gable", 0.55, "Stone", "Stone", hidden=("left" if sx > 0 else "right",), ox=2.2, oz=2.4)
        courses(b, wr)
        sig += ["wing", ww]
    bw = min(w - 4.0, pick(r, (10.0, 14.0, 16.0)))
    balcony2(b, rec, bw)
    sx = r.choice((-1, 1))
    woodpile2(b, sx * (w / 2 - 3.8), -d / 2 - 2.6, length=pick(r, (6.0, 8.0)), rot_yaw=0)
    if r.random() < 0.6:
        side_chimney(b, rec, -sx if plan != "wing" else sx * -1)
    else:
        b.chimney(rec, size=3.0, tall=3.0, body="Stone")
        b.chimney(rec, size=2.4, tall=2.2, body="Stone")
    if r.random() < 0.7:
        b.dormers(rec, 2 if w < 20 else 3, "Wood")
    if r.random() < 0.55:
        b.porch(rec, pick(r, ("canopy", "gable")), du)
    lantern(b, du + 3.0, -d / 2 - 0.6)
    b.sig = sig
    return b


# ------------------------------------------------------------------ FERME
def barn_doors(b, rec, face, u=0.0, ww=8.0, hh=9.5):
    """Grande porte de grange à deux vantaux : chambranle, vantaux contreventés en Z, ferrures, seuil de pierre, lucarne de fenil."""
    g, w, d = b.g, rec["w"], rec["d"]
    b.notes.append(("bd", face))
    with g.at(rec["cx"], 0, rec["cz"]):
        g.relief("Trim", face, w, d, u - ww / 2 - 0.8, u + ww / 2 + 0.8, F0, F0 + hh + 0.9, 0.55)
        for s in (-1, 1):
            a, c = (u - ww / 2 + 0.1, u - 0.06) if s < 0 else (u + 0.06, u + ww / 2 - 0.1)
            g.flat("Door", face, w, d, a, c, F0 + 0.1, F0 + hh, 0.62)
            for v in (F0 + 1.4, F0 + hh * 0.5, F0 + hh - 1.4):
                g.flat("Iron", face, w, d, a, c, v, v + 0.4, 0.68)
            g.flat("WoodD", face, w, d, a + 0.3, c - 0.3, F0 + hh - 1.8, F0 + hh - 1.4, 0.7)
            diag = [g.fpt(face, w, d, a + 0.3, F0 + 1.8, 0.7), g.fpt(face, w, d, a + 1.0, F0 + 1.8, 0.7),
                    g.fpt(face, w, d, c - 0.3, F0 + hh - 1.9, 0.7), g.fpt(face, w, d, c - 1.0, F0 + hh - 1.9, 0.7)]
            if s > 0:
                diag = [g.fpt(face, w, d, c - 0.3, F0 + 1.8, 0.7), g.fpt(face, w, d, c - 1.0, F0 + 1.8, 0.7),
                        g.fpt(face, w, d, a + 0.3, F0 + hh - 1.9, 0.7), g.fpt(face, w, d, a + 1.0, F0 + hh - 1.9, 0.7)]
            g.quad("WoodD", diag, g.NORM[face])
        g.relief("Stone", face, w, d, u - ww / 2 - 1.2, u + ww / 2 + 1.2, F0 - 0.8, F0, 1.3)
        yl = F0 + hh + 3.6
        g.relief("Trim", face, w, d, u - 1.9, u + 1.9, yl - 0.2, yl + 3.6, 0.5)
        g.flat("Door", face, w, d, u - 1.5, u + 1.5, yl, yl + 3.2, 0.58)
        g.flat("Iron", face, w, d, u - 0.07, u + 0.07, yl, yl + 3.2, 0.62)


def silo(b, x, z, r_, h):
    g = b.g
    b.notes.append(("silo", r_, h))
    g.tube("Stone", (x, z), r_ + 0.5, r_ + 0.3, -3.0, 2.0, 10, 0.0)
    g.tube("Wall", (x, z), r_, r_ * 0.92, 2.0, h, 10, 0.0)
    for y in (6.0, 11.0, 16.0, 21.0):
        if y < h - 1:
            rr = r_ - (y - 2.0) * (r_ * 0.08 / (h - 2.0))
            g.tube("Iron", (x, z), rr + 0.18, rr + 0.18, y, y + 0.45, 10, 0.0)
    g.tube("Roof", (x, z), r_ * 0.92 + 0.5, r_ * 0.92 + 0.5, h, h + 0.8, 10, 0.0)
    g.cone("Roof", (x, z), r_ * 0.92 + 0.5, h + 0.8, h + 0.8 + r_ * 0.9, 10, 0.0)
    g.box("Iron", (x, h + r_ * 0.9 + 1.6, z), (0.2, 1.6, 0.2), skip=())
    g.box("Door", (x, F0 + 2.0, z - r_ - 0.05), (2.2, 4.0, 0.3), skip=())
    g.box("Iron", (x, F0 + 5.2, z - r_ + 0.1), (1.0, 1.0, 0.4), skip=())


def well(b, x, z):
    g = b.g
    g.tube("Stone", (x, z), 2.1, 2.0, 0.0, 2.6, 8, 0.0)
    g.tube("StoneD", (x, z), 2.2, 2.2, 2.6, 3.0, 8, 0.0, cap_top=True)
    for sx in (-1, 1):
        g.box("Wood", (x + sx * 1.9, 4.6, z), (0.4, 4.8, 0.4), skip=("ny",))
    g.box("Wood", (x, 7.0, z), (4.6, 0.4, 0.4), skip=("ny",))
    with g.at(x, 0, z, 90):
        g.gable(3.4, 5.2, 7.1, 1.6, 0.4, 0.4, 0.3, "Roof", "Wall", bands=1)
    g.box("Wood", (x, 5.0, z), (0.7, 0.9, 0.7), skip=())


def haystack(b, x, z, rad=3.4):
    g = b.g
    g.tube("Hay", (x, z), rad, rad * 0.95, 0, 2.4, 8, 0.2)
    g.cone("Hay", (x, z), rad * 0.95, 2.4, 2.4 + rad * 1.2, 8, 0.2)


def cart(b, x, z):
    g = b.g
    g.box("Wood", (x, 2.3, z), (4.4, 0.6, 7.0), skip=("ny",))
    for sx in (-1, 1):
        g.box("WoodD", (x + sx * 2.2, 3.2, z), (0.3, 1.6, 7.0), skip=("ny",))
        wheel(g, "Wood", x + sx * 2.7, 2.1, z + 1.0, 2.1, 0.4, 10)
    g.box("WoodD", (x, 2.0, z - 5.5), (0.4, 0.4, 4.0), skip=())
    for i in range(4):
        g.box("Hay", (x + (i % 2 - 0.5) * 1.8, 3.4, z + (i // 2 - 0.5) * 2.6), (1.7, 1.2, 2.2))


def gen_ferme2(seed, level):
    b = B(f"ferme_{seed}", "ferme", seed, level)
    r, g = b.rnd, b.g
    layout = pick(r, ("L", "U", "L", "U"))
    hw, hd = pick(r, (20, 24)), 12
    gs = pick(r, ("Stone", "Stone", "Brick"))
    us = "Brick" if gs == "Brick" else pick(r, ("Wall", "Wall", "Stone"))
    du = pick(r, (0.0, -4.0, 4.0))
    house = b.wing(0, 0, hw, hd, 2, "x", "gable", pick(r, (0.6, 0.75)), gs, us, door_u=du, timber=(us == "Wall" and r.random() < 0.6), ox=2.2, oz=2.4)
    courses(b, house)
    if us == "Wall":
        pass
    bw, bd = pick(r, (12, 16)), pick(r, (20, 24))
    side = r.choice((-1, 1))
    bx = side * (hw / 2 - bw / 2)
    bslot = pick(r, ("Wood", "Brick", "Wood"))
    barn = b.wing(bx, hd / 2 + bd / 2, bw, bd, 1, "z", "gable", 0.62, "Stone", bslot, hidden=("front",), ox=2.2, oz=2.4, fh=15.0, windows=False, corner=True)
    if bslot == "Wood":
        planks(b, barn, 0, step=2.0, faces=("left", "right", "back"))
    sig = ["ferme", hw, bw, bd, layout, gs, bslot]
    court_face = "right" if side < 0 else "left"
    barn_doors(b, barn, court_face, u=-bd / 4 if court_face == "left" else bd / 4, ww=8.0)
    sx_ = hw - bw
    cx_c = -side * (bw / 2) + (0 if layout == "L" else 0.0)
    court_x0, court_x1 = (-hw / 2, hw / 2 - bw) if side > 0 else (-hw / 2 + bw, hw / 2)
    z_end = hd / 2 + bd
    if layout == "U":
        sw, sd = pick(r, (8, 12)), pick(r, (14, 18))
        sx = -side * (hw / 2 - sw / 2)
        st = b.wing(sx, hd / 2 + sd / 2, sw, sd, 1, "z", "gable", 0.6, "Stone", "Wood", hidden=("front", "left" if sx > 0 else "right"), ox=1.8, oz=2.0, fh=10.0, windows=False)
        planks(b, st, 0, step=2.0, faces=("right" if sx < 0 else "left",)) if False else None
        stf = "right" if sx < 0 else "left"
        with g.at(st["cx"], 0, st["cz"]):
            for k in range(2):
                u = (-sd / 4 + k * sd / 2) * (1 if stf == "left" else -1)
                g.door(stf, sw, sd, u, v0=F0, ww=3.6, hh=7.0, slot_frame="Trim")
                g.window(stf, sw, sd, u + (3.6 if k == 0 else -3.6) * 0, F0 + 8.8, ww=1.8, hh=1.6, shutters=False, sill=False) if False else None
        court_x0, court_x1 = (-hw / 2 + sw, hw / 2 - bw) if side > 0 else (-hw / 2 + bw, hw / 2 - sw)
        z_end = hd / 2 + max(bd, sd)
        sig += ["U", sw, sd]
    # cour : sol de gravier, mur du fond avec portail, puits, meule
    cw = court_x1 - court_x0
    ccx = (court_x0 + court_x1) / 2
    g.quad("StoneD", [(court_x0, 0.14, hd / 2), (court_x1, 0.14, hd / 2), (court_x1, 0.14, z_end), (court_x0, 0.14, z_end)], (0, 1, 0))
    if layout == "U" or r.random() < 0.5:
        gap = 7.0
        for sg in (-1, 1):
            x0_ = ccx + sg * (gap / 2 + (cw - gap) / 4)
            g.box("Stone", (x0_, 2.0, z_end - 0.6), ((cw - gap) / 2, 4.0, 1.2), skip=("ny",))
            g.box("Trim", (x0_, 4.2, z_end - 0.6), ((cw - gap) / 2 + 0.3, 0.5, 1.6), skip=("ny",))
            g.box("Stone", (ccx + sg * gap / 2, 3.0, z_end - 0.6), (1.6, 6.0, 1.8), skip=("ny",))
        sig.append("mur")
    well(b, ccx, hd / 2 + 6.5)
    haystack(b, ccx + pick(r, (-3.0, 3.0)), z_end - 5.0, 3.2)
    # silo
    sxx = bx + side * (bw / 2 + 3.8)
    szz = hd / 2 + pick(r, (6.0, 10.0))
    silo(b, sxx, szz, 3.6, 24.0)
    pseudo(b, sxx, szz, 7.6, 7.6, 24.0, roof="cone", rh=3.5, floors=1, door=False, rad=3.8)
    # pigeonnier
    px = -side * (hw / 2 + 3.2)
    pg = b.wing(px, hd / 2 - 3.0, 6, 6, 2, "x", "hip", 1.6, "Stone", "Wall", windows=False, corner=True, ox=0.8, oz=0.8, fh=10.0)
    with g.at(px, 0, hd / 2 - 3.0):
        for k in range(4):
            g.flat("Iron", "front", 6, 6, -1.8 + k * 1.2, -1.2 + k * 1.2, F0 + 15.0, F0 + 16.2, 0.1)
        g.box("Trim", (0, F0 + 9.6, 0), (6.5, 0.5, 6.5), skip=("ny",))
        g.box("Trim", (0, F0 + 13.4, 0), (6.5, 0.4, 6.5), skip=("ny",))
        g.window("front", 6, 6, 0.0, F0 + 6.0, ww=1.6, hh=2.4, shutters=False, sill=True)
    b.chimney(house, size=2.8, tall=3.0, body="Brick")
    if hw >= 24 or r.random() < 0.5:
        b.chimney(house, size=2.4, tall=2.2, body="Brick")
    if r.random() < 0.6:
        b.porch(house, pick(r, ("canopy", "gable")), du)
    if r.random() < 0.5:
        b.dormers(house, 2, "Wall")
    if r.random() < 0.55:
        cart(b, ccx - 5.0 * side, z_end - 9.0)
    lantern(b, du + 3.0, -hd / 2 - 0.6)
    b.sig = sig
    return b


# ------------------------------------------------------------------ ERMITAGES
def _hut(b, w, d, slot_g="Wood", slot_u="Wood", roof="gable", pitch=0.6, door_u=0.0, ox=2.0, oz=2.2, base=False, **kw):
    return b.wing(0, 0, w, d, 1, "x", roof, pitch, slot_g, slot_u, door_u=door_u, ox=ox, oz=oz, base=base, **kw)


def erm_souche(b, r):
    g = b.g
    R, sides = 7.0, 8
    rot = -math.pi / 2 - math.pi / 8
    for k in range(7):  # racines
        a = k / 7 * math.tau + 0.3
        ax = (math.cos(a), 0, math.sin(a))
        ay = (0, 1, 0)
        az = (-math.sin(a), 0, math.cos(a))
        g.obox("WoodD", (math.cos(a) * (R + 1.8), 0.6, math.sin(a) * (R + 1.8)), (5.0, 1.8, 1.8), (ax, ay, az), skip=("ny",))
        g.obox("Wood", (math.cos(a) * (R + 3.8), 0.2, math.sin(a) * (R + 3.8)), (3.0, 1.0, 1.1), (ax, ay, az), skip=("ny",))
    g.tube("Wood", (0, 0), R * 1.2, R, -1.0, 4.0, sides, rot)
    g.tube("WoodD", (0, 0), R, R * 0.96, 4.0, 5.4, sides, rot)
    g.tube("Wood", (0, 0), R * 0.96, R * 0.92, 5.4, 14.0, sides, rot)
    for i in range(sides):  # écorce en lamelles
        a = rot + (i + 0.5) / sides * math.tau
        t_ = (-math.sin(a), 0, math.cos(a))
        n_ = (math.cos(a), 0, math.sin(a))
        ap = R * 0.94 * math.cos(math.pi / sides)
        for off, hgt in ((-1.8, 7.0), (0.0, 9.0), (1.8, 6.0)):
            c = (n_[0] * (ap + 0.2) + t_[0] * off, 9.5 + (hgt - 8.0) * 0.1, n_[2] * (ap + 0.2) + t_[2] * off)
            g.obox("WoodD", c, (0.7, hgt, 0.4), (t_, (0, 1, 0), n_), skip=("ny", "nz"))
    g.tube("Hay", (0, 0), R * 0.92 + 0.5, R * 0.92 + 0.5, 13.2, 14.2, sides, rot)
    ap = 2 * R * 0.94 * math.cos(math.pi / sides)
    g.door("front", ap, ap, 0.0, v0=0.0, ww=3.6, hh=6.6, slot_frame="Wood")
    g.window("left", ap, ap, 0.0, 8.5, ww=2.0, hh=2.8, shutters=True, sill=True, lintel=True)
    g.window("right", ap, ap, 0.0, 8.5, ww=2.0, hh=2.8, shutters=True, sill=True, flower=True)
    g.window("back", ap, ap, 0.0, 8.5, ww=2.0, hh=2.8, shutters=True, sill=False)
    # toit de champignon en chaume à rangs
    g.tube("Hay", (0, 0), R * 1.5, R * 1.4, 14.2, 15.4, sides, rot)
    g.cone("Hay", (0, 0), R * 1.4, 15.4, 22.0, sides, rot)
    for i in range(1, 6):
        y = 15.4 + i * 1.1
        rc = R * 1.4 * (22.0 - y) / 6.6
        g.tube("RoofB", (0, 0), rc + 0.45, rc + 0.45, y, y + 0.45, sides, rot)
        g.tube("RoofB", (0, 0), rc + 0.45, R * 1.4 * (22.0 - y - 0.9) / 6.6 + 0.02, y + 0.45, y + 0.9, sides, rot)
    g.tube("Iron", (R * 0.5, -R * 0.5), 0.45, 0.4, 18.0, 25.0, 6, 0.0, cap_top=True)
    for k in range(5):  # champignons
        a = 0.6 + k * 1.3
        x, z = math.cos(a) * (R + 4.5), math.sin(a) * (R + 4.5)
        g.tube("Wall", (x, z), 0.4, 0.4, 0.0, 1.0 + (k % 2), 5, 0.0)
        g.cone("Cloth", (x, z), 1.1, 1.0 + (k % 2), 1.9 + (k % 2), 6, 0.0)
    g.box("Stone", (0, 0.3, -R - 3.0), (4.0, 0.6, 3.0), skip=("ny",))
    g.box("Wood", (R + 2.2, 5.5, 1.0), (0.3, 11.0, 0.3), skip=("ny",))
    for k in range(6):
        g.box("Wood", (R + 2.2, 1.5 + k * 1.7, 1.0), (1.8, 0.2, 0.3), skip=())
    lantern(b, 3.0, -R * 0.94 - 0.2, y=9.2)
    pseudo(b, 0, 0, 14.0, 14.0, 14.0, roof="cone", rh=8.0, door=True, rad=7.0)


def erm_grotte(b, r):
    g = b.g
    rock(g, 0, 3.0, 11.0, 9.0, 17.0, 5, 9, b.seed, y0=-3.0)
    rock(g, -7.0, 5.0, 6.0, 5.0, 11.0, 4, 8, b.seed + 1, y0=-3.0)
    rock(g, 8.0, 6.0, 5.0, 5.0, 9.0, 4, 8, b.seed + 2, y0=-3.0)
    # mur de pierre qui mure l'entrée, avec porte, fenêtre et auvent
    zf = -4.4
    g.box("Stone", (0, 5.0, zf), (11.0, 11.0, 2.2), skip=("ny", "py"))
    g.box("StoneD", (0, 11.2, zf), (11.6, 0.9, 2.6), skip=("ny",))
    for k in range(4):
        v = 2.0 + k * 2.4
        g.flat("StoneD", "front", 11.0, 2 * (-zf) - 2.2 + 0.0, -5.2, 5.2, v, v + 0.28, 0.08)
    w0, d0 = 11.0, -2 * zf
    g.door("front", w0, d0, -2.0, v0=F0, ww=3.6, hh=7.0, slot_frame="Trim")
    g.window("front", w0, d0, 3.0, 7.0, ww=2.4, hh=3.0, shutters=True, sill=True, lintel=True)
    g.box("Wood", (-2.0, F0 + 8.8, zf - 1.8), (6.4, 0.5, 3.4), skip=("ny",))
    g.quad2("Roof", [(-5.4, F0 + 9.6, zf + 0.2), (1.4, F0 + 9.6, zf + 0.2), (1.4, F0 + 8.9, zf - 3.6), (-5.4, F0 + 8.9, zf - 3.6)], (0, 1, -0.3))
    for sx in (-1, 1):
        g.box("Wood", (-2.0 + sx * 3.0, F0 + 4.3, zf - 3.3), (0.4, 8.6, 0.4), skip=("ny",))
    g.tube("Iron", (4.5, 6.0), 0.5, 0.45, 9.0, 19.5, 6, 0.0, cap_top=True)
    lantern(b, -4.4, zf - 0.8, y=F0 + 7.4)
    ivy(g, 0, 3.0, 9.0, 9.0, 16.0, 6, b.seed)
    g.box("Wood", (5.0, 0.9, zf - 2.0), (1.8, 1.8, 1.8))
    g.tube("WoodD", (-6.2, zf - 2.4), 1.0, 1.0, 0.0, 1.8, 7, 0.0, cap_top=True)
    for k in range(3):
        g.box("Stone", (-1.0 + k * 1.6, 0.25 + 0.2 * (2 - k), zf - 3.6 - 0.8 * k), (4.8 - k * 0.6, 0.5, 1.5), skip=("ny",))
    pseudo(b, 0, 2.0, 20.0, 18.0, 14.0, roof="none", rh=3.0, door=True)


def erm_tour_lierre(b, r):
    g = b.g
    R, sides, h = 6.4, 8, 30.0
    rot = -math.pi / 2 - math.pi / 8
    g.tube("StoneD", (0, 0), R + 1.0, R + 0.4, -3.0, 3.0, sides, rot)
    g.tube("Stone", (0, 0), R, R * 0.88, 3.0, h, sides, rot)
    for y in range(7, int(h), 5):
        rr = R - (y - 3.0) * (R * 0.12 / (h - 3.0))
        g.tube("StoneD", (0, 0), rr + 0.12, rr + 0.12, y, y + 0.5, sides, rot)
    g.tube("Trim", (0, 0), R * 0.88, R * 1.18, h, h + 1.6, sides, rot)
    g.tube("Stone", (0, 0), R * 1.18, R * 1.18, h + 1.6, h + 4.0, sides, rot)
    for i in range(sides):  # merlons
        a = rot + (i + 0.5) / sides * math.tau
        if i % 2 == 0:
            g.obox("Stone", ((R * 1.1) * math.cos(a), h + 5.0, (R * 1.1) * math.sin(a)), (3.4, 2.0, 1.2), ((-math.sin(a), 0, math.cos(a)), (0, 1, 0), (math.cos(a), 0, math.sin(a))), skip=("ny",))
    g.cone("Roof", (0, 0), R * 0.9, h + 4.0, h + 12.0, sides, rot)
    for i in range(1, 5):
        y = h + 4.0 + i * 1.5
        rc = R * 0.9 * (h + 12.0 - y) / 8.0
        g.tube("RoofB", (0, 0), rc + 0.4, rc + 0.4, y, y + 0.4, sides, rot)
    g.box("Iron", (0, h + 13.4, 0), (0.18, 2.6, 0.18), skip=())
    ap = 2 * R * 0.9 * math.cos(math.pi / sides)
    g.door("front", ap, ap, 0.0, v0=F0, ww=3.6, hh=7.0, slot_frame="Trim")
    for y, face in ((13.0, "left"), (13.0, "right"), (20.0, "back"), (22.0, "left"), (22.0, "right"), (26.0, "front")):
        g.window(face, ap, ap, 0.0, y, ww=1.8, hh=3.2, shutters=(face != "front"), sill=True, lintel=True)
    ivy(g, 0, 0, R * 0.9, 2.0, h, 34, b.seed)
    ivy(g, 0, 0, R * 1.2, h + 1.6, h + 4.0, 5, b.seed + 5, sides_tangent=(2.0, 3.0))
    lantern(b, 3.6, -R * 0.9 - 0.3, y=F0 + 7.4)
    g.box("Stone", (0, 0.3, -R - 2.0), (5.0, 0.6, 3.0), skip=("ny",))
    for k in range(4):
        g.box("Stone", (R + 3.0 + k, 0.4 - 0.1 * k, 2.0 - k), (2.0, 0.8, 1.4), skip=("ny",))
    pseudo(b, 0, 0, 13.0, 13.0, h, roof="cone", rh=12.0, door=True, rad=6.6)


def erm_pilotis(b, r):
    g = b.g
    g.box("Water", (0, -0.28, 0), (30.0, 0.4, 26.0), skip=("ny",))
    for sx in (-1, 0, 1):
        for sz in (-1, 1):
            g.tube("WoodD", (sx * 6.0, sz * 4.5), 0.75, 0.6, -3.0, 6.4, 6, 0.0, cap_top=True)
    for sx in (-1, 1):
        for sz in (-1, 1):
            g.box("WoodD", (sx * 6.0, 2.0, sz * 4.5 * 0 + sz * 4.5), (11.5 if False else 0.4, 0.4, 0.4), skip=())
    g.box("WoodD", (0, 6.0, 0), (15.0, 0.7, 12.0), skip=("ny",))
    for k in range(7):
        g.box("Wood", (-7.0 + k * 2.4 + 1.0, 6.55, 0), (2.2, 0.2, 11.8), skip=("ny",))
    with g.at(0, 6.5, 0):
        rec = b.wing(0, 0, 11.0, 8.0, 1, "x", "gable", 0.7, "Wood", "Wood", door_u=0.0, ox=2.6, oz=3.0, base=False, fh=10.0)
    planks(b, dict(rec, cz=0, cx=0), 0, step=1.6) if False else None
    with g.at(0, 6.5, 0):
        for face in ("front", "back", "left", "right"):
            Lf = 11.0 if face in ("front", "back") else 8.0
            n = int(Lf / 1.6)
            for i in range(0, n, 2):
                u = -Lf / 2 + (i + 0.5) * Lf / n
                g.flat("WoodD", face, 11.0, 8.0, u - 0.14, u + 0.14, F0 + 0.8, F0 + 9.9, 0.08)
        b_ = b
        b_.chimney(rec, size=2.4, tall=2.4, body="Stone")
    # ponton et échelle
    g.box("Wood", (0, 6.15, -9.5), (4.4, 0.5, 6.0), skip=("ny",))
    for sx in (-1, 1):
        g.tube("WoodD", (sx * 2.0, -12.0), 0.5, 0.45, -3.0, 7.6, 6, 0.0, cap_top=True)
        g.box("Wood", (sx * 2.0, 7.2, -9.0), (0.3, 0.3, 5.4), skip=())
    # escalier du ponton à l'eau
    for k in range(6):
        g.box("Wood", (-6.0, 0.4 + k * 0.95, -4.0 - k * 1.1), (2.0, 0.4, 1.1), skip=("ny",)) if False else None
    for k in range(6):
        g.box("Wood", (10.4, 0.6 + k * 1.0, 3.0 - k * 1.0), (2.6, 0.4, 1.0), skip=("ny",))
    # barque
    with g.at(-10.0, 0.0, -4.0, 20):
        g.gable(7.0, 3.0, 0.5, 1.0, 0.3, 0.3, 0.3, "Wood", "WoodD")
        g.box("WoodD", (0, 1.0, 0), (5.0, 0.3, 2.0), skip=("ny",))
    # filets, bouées, lanterne
    g.box("Cloth", (-7.0, 7.7, -4.2), (0.2, 2.2, 5.0), skip=())
    for k in range(3):
        g.box("Roof" if False else "Cloth", (7.6, 7.4, -3.0 + k * 1.2), (0.3, 0.9, 0.9), skip=())
    g.tube("WoodD", (7.0, 4.0), 0.9, 0.9, 6.5, 8.0, 7, 0.0, cap_top=True)
    lantern(b, 2.8, -4.6, y=6.5 + F0 + 7.0)
    pseudo(b, 0, 0, 16.0, 12.0, 10.0, roof="gable", rh=5.0, door=True)


def erm_chapelle(b, r):
    g = b.g
    w, d = 12.0, 18.0
    rec = b.wing(0, 0, w, d, 1, "z", "gable", 0.95, "Stone", "Stone", door_u=0.0, ox=1.4, oz=1.6, fh=13.0, corner=True, windows=False)
    courses(b, rec, step=2.8)
    with g.at(0, 0, 0):
        for sz in (-4.5, 0.5, 5.5):
            for sx in (-1, 1):
                g.window("left" if sx < 0 else "right", w, d, sz, F0 + 7.2, ww=1.8, hh=5.2, shutters=False, sill=True, lintel=True)
                g.box("Stone", (sx * (w / 2 + 0.8), 5.0, sz + 2.4), (1.6, 9.0, 1.4), skip=("ny", "py"))
                g.quad("Stone", [(sx * (w / 2 + 1.6), 9.5, sz + 1.7), (sx * (w / 2 + 1.6), 9.5, sz + 3.1), (sx * (w / 2 + 0.0), 11.0, sz + 3.1), (sx * (w / 2 + 0.0), 11.0, sz + 1.7)], (sx, 1, 0))
        g.window("front", w, d, 0.0, F0 + 13.5 + 0.0, ww=2.4, hh=4.6, shutters=False, sill=False, lintel=True)
        g.flat("Glow", "front", w, d, -0.9, 0.9, F0 + 11.2, F0 + 15.8, 0.34)
    # abside
    g.tube("Stone", (0, d / 2 + 2.0), 5.0, 4.6, -3.0, 12.0, 6, math.pi / 6)
    g.cone("Roof", (0, d / 2 + 2.0), 5.8, 12.0, 17.0, 6, math.pi / 6)
    # clocheton de façade et croix
    zt = -d / 2 + 2.5
    top = rec["y0"] + rec["rh"]
    g.box("Stone", (0, top + 1.0, zt), (4.6, 4.0, 4.0), skip=("ny", "py"))
    for sx in (-1, 1):
        g.box("Iron", (sx * 2.31, top + 1.8, zt), (0.1, 2.2, 1.6), skip=())
    g.box("Iron", (0, top + 1.8, zt - 2.01), (1.6, 2.2, 0.1), skip=())
    g.cone("Roof", (0, zt), 3.6, top + 3.0, top + 8.0, 4, math.pi / 4)
    g.box("Iron", (0, top + 9.2, zt), (0.2, 2.6, 0.2), skip=())
    g.box("Iron", (0, top + 9.6, zt), (1.4, 0.2, 0.2), skip=())
    g.cone("Iron", (0, zt), 0.7, top + 0.0, top + 1.4, 5, 0.0)
    g.box("Stone", (0, 0.2, -d / 2 - 3.0), (8.0, 1.0, 5.0), skip=("ny",))
    g.box("Stone", (0, 0.7, -d / 2 - 2.0), (6.4, 0.6, 3.0), skip=("ny",))
    for sx in (-1, 1):
        g.box("Wood", (sx * 3.8, 1.4, -d / 2 - 5.6), (1.2, 2.0, 1.2), skip=())
        g.box("Glow", (sx * 3.8, 3.0, -d / 2 - 5.6), (0.8, 1.0, 0.8), skip=())
    g.box("Stone", (-9.0, 2.0, 1.0), (2.4, 4.0, 0.9), skip=("ny",))
    g.box("Stone", (-9.0, 4.4, 1.0), (1.6, 0.9, 0.9), skip=())
    g.box("Stone", (-9.0, 3.6, 1.0), (0.9, 3.6, 0.9), skip=()) if False else None
    ivy(g, 0, 0, 0.0, 0, 0, 0, 0)
    pseudo(b, 0, 2.0, 12.0, 22.0, 13.0, roof="none", rh=0.0, door=False)
    b.wings[-1]["roof"] = "none"


def erm_roulotte(b, r):
    g = b.g
    wl, wd = 8.0, 14.0
    y0 = 3.2
    g.box("Door" if False else "Wood", (0, y0 + 0.2, 0), (wl + 0.6, 0.7, wd + 0.6), skip=("ny",))
    body_h = 6.8
    col = "Shut"
    g.box(col, (0, y0 + 0.55 + body_h / 2, 0), (wl, body_h, wd), skip=("ny", "py"))
    g.box("Trim", (0, y0 + 0.9, 0), (wl + 0.2, 0.5, wd + 0.2), skip=("ny", "py"))
    g.box("Trim", (0, y0 + 0.55 + body_h - 0.3, 0), (wl + 0.2, 0.5, wd + 0.2), skip=("ny", "py"))
    yt = y0 + 0.55 + body_h
    g.gable(wd, wl, yt, 2.6, 0.9, 0.9, 0.4, "Roof", "Wall", bands=3) if False else None
    with g.at(0, 0, 0, 90):
        g.gable(wd, wl, yt, 2.8, 0.9, 0.9, 0.45, "Roof", col, bands=4)
    for sx in (-1, 1):
        for k in range(2):
            z = -3.0 + k * 6.0
            wheel(g, "Wood", sx * (wl / 2 + 0.6), 3.4 if k == 0 else 3.0, z, 3.4 if k == 0 else 3.0, 0.8, 12)
            g.box("Iron", (sx * (wl / 2 + 0.0), 3.4 if k == 0 else 3.0, z), (0.7, 0.4, 0.4), skip=())
    # porte avant (façade -Z) avec escalier
    g.door("front", wl, wd, 0.0, v0=y0 + 0.55, ww=3.4, hh=5.6, slot_frame="Trim")
    for k in range(4):
        g.box("Wood", (0, 0.5 + k * 0.78, -wd / 2 - 1.0 - (3 - k) * 0.9), (3.6, 0.45, 1.0), skip=("ny",))
    for sx in (-1, 1):
        g.window("left" if sx < 0 else "right", wl, wd, -3.5, y0 + 4.2, ww=2.2, hh=2.4, shutters=True, sill=False, lintel=True)
        g.window("left" if sx < 0 else "right", wl, wd, 3.5, y0 + 4.2, ww=2.2, hh=2.4, shutters=True, sill=False, flower=True)
    g.window("front", wl, wd, -2.8, y0 + 5.0, ww=1.2, hh=1.6, shutters=False, sill=False) if False else None
    # timon, tuyau, lanterne
    for sx in (-1, 1):
        g.box("WoodD", (sx * 1.4, 1.8, wd / 2 + 4.0), (0.4, 0.4, 8.5), skip=())
    g.box("WoodD", (0, 1.8, wd / 2 + 8.4), (3.2, 0.4, 0.4), skip=())
    g.tube("Iron", (2.2, 4.0), 0.5, 0.45, yt, yt + 4.4, 6, 0.0, cap_top=True)
    lantern(b, 2.4, -wd / 2 - 0.6, y=y0 + 7.0)
    # tente d'appoint, caisses, feu de camp
    g.tube("WoodD", (-9.0, -6.0), 1.2, 1.4, 0.0, 0.7, 7, 0.0, cap_top=True)
    for k in range(5):
        a = k / 5 * math.tau
        g.box("Stone", (-9.0 + math.cos(a) * 2.0, 0.4, -6.0 + math.sin(a) * 2.0), (1.0, 0.8, 1.0), skip=("ny",))
    g.cone("Glow", (-9.0, -6.0), 0.9, 0.7, 2.4, 5, 0.0)
    for k in range(3):
        g.box("Wood", (8.5 + (k % 2) * 1.0, 0.9 + (k // 2) * 1.8, 2.0 - k * 0.2), (2.0, 1.8, 2.0))
    g.box("Cloth", (-6.5, 3.3, wd / 2 - 1.0), (0.3, 0.2, 0.3), skip=()) if False else None
    pseudo(b, 0, 2.0, 10.0, 22.0, 10.5, roof="gable", rh=3.0, ridge="z", door=True)


def erm_perchee(b, r):
    g = b.g
    H = 22.0
    g.tube("WoodD", (0, 0), 5.8, 3.6, -3.0, 4.0, 8, 0.2)
    g.tube("Wood", (0, 0), 3.6, 3.2, 4.0, H + 2.0, 8, 0.2)
    for i in range(8):
        a = i / 8 * math.tau + 0.2 + 0.39
        g.obox("WoodD", (math.cos(a) * 3.5, 12.0, math.sin(a) * 3.5), (0.8, 18.0, 0.8), ((-math.sin(a), 0, math.cos(a)), (0, 1, 0), (math.cos(a), 0, math.sin(a))), skip=("ny", "nz"))
    for k in range(6):  # racines
        a = k / 6 * math.tau
        g.obox("WoodD", (math.cos(a) * 5.4, 0.6, math.sin(a) * 5.4), (4.0, 1.6, 1.6), ((math.cos(a), 0, math.sin(a)), (0, 1, 0), (-math.sin(a), 0, math.cos(a))), skip=("ny",))
    # plate-forme
    g.box("WoodD", (0, H, 0), (16.0, 0.8, 14.0), skip=("ny",))
    for k in range(8):
        g.box("Wood", (-7.0 + k * 2.0 + 1.0, H + 0.5, 0), (1.8, 0.2, 13.8), skip=("ny",))
    for sx in (-1, 1):
        for sz in (-1, 1):
            ln = math.hypot(6.5, 7.0)
            ax = (1, 0, 0)
            g.obox("Wood", (sx * 5.0, H - 3.0, sz * 4.6), (0.7, 0.7, ln), ((0, 0, 1) if False else (1, 0, 0), (0, 7.0 / ln, -6.5 / ln * sz * 0 + 6.5 / ln), (0, 6.5 / ln * -1 if False else 0, 1.0)) if False else None, skip=()) if False else None
    for sx in (-1, 1):  # jambes de force
        for sz in (-1, 1):
            g.obox("Wood", (sx * 5.2, H - 3.2, sz * 3.2), (0.7, 7.0, 0.7), None, skip=())
    with g.at(0, H + 0.6, 0.0):
        rec = b.wing(0, 1.0, 11.0, 9.0, 1, "x", "gable", 0.7, "Wood", "Wood", door_u=0.0, ox=2.2, oz=2.4, base=False, fh=10.0)
        for face in ("front", "back", "left", "right"):
            Lf = 11.0 if face in ("front", "back") else 9.0
            n = int(Lf / 1.6)
            with g.at(0, 0, 1.0):
                for i in range(0, n, 2):
                    u = -Lf / 2 + (i + 0.5) * Lf / n
                    g.flat("WoodD", face, 11.0, 9.0, u - 0.14, u + 0.14, F0 + 0.8, F0 + 9.9, 0.08)
    # escalier en colimaçon autour du tronc et garde-corps de rondins
    for k in range(18):
        a = -1.2 + k * 0.52
        rr = 4.6
        g.obox("Wood", (math.cos(a) * rr, 1.0 + k * 1.1, math.sin(a) * rr), (3.0, 0.4, 1.8), ((-math.sin(a) * 0 + math.cos(a), 0, math.sin(a)), (0, 1, 0), (-math.sin(a), 0, math.cos(a))), skip=("ny",))
    for sx in (-1, 1):
        for k in range(7):
            g.box("Wood", (-8.0 + k * 2.6 + 0 * sx, H + 2.2, 7.0 * sx), (0.3, 3.0, 0.3), skip=("ny", "py"))
        g.box("Wood", (0, H + 3.6, 7.0 * sx), (16.0, 0.3, 0.3), skip=("ny",))
    # frondaisons derrière et autour
    for (x, z, rr, h0, hh) in ((-7.0, 6.0, 9.0, H + 2.0, 12.0), (8.0, 7.0, 8.0, H + 0.0, 11.0), (0.0, 9.0, 8.0, H + 8.0, 12.0), (-9.0, -4.0, 6.0, H + 5.0, 9.0)):
        g.tube("Moss", (x, z), rr * 0.7, rr, h0, h0 + hh * 0.3, 7, 0.1)
        g.cone("Moss", (x, z), rr, h0 + hh * 0.3, h0 + hh, 7, 0.1)
    g.box("Wood", (0, H + 0.2, -8.3), (3.0, 0.5, 2.8), skip=("ny",))
    g.box("Cloth", (-4.5, H + 9.2, -4.0), (0.2, 2.6, 2.4), skip=())
    g.box("WoodD", (-4.5, H + 7.8, -4.0), (0.25, 4.6, 0.25), skip=())
    lantern(b, 3.0, -4.6, y=H + 7.4)
    pseudo(b, 0, 0, 16.0, 14.0, 24.0, roof="cone", rh=10.0, door=True, rad=6.0)


def erm_calvaire(b, r):
    g = b.g
    w, d = 12.0, 12.0
    g.box("Stone", (0, -1.0, 0), (w + 1.6, 4.0, d + 1.6), skip=("ny",))
    g.box("StoneD", (0, 1.2, 0), (w + 2.4, 0.6, d + 2.4), skip=("ny",))
    for sx in (-1, 1):
        for sz in (-1, 1):
            g.box("Stone", (sx * (w / 2 - 0.8), F0 + 4.8, sz * (d / 2 - 0.8)), (1.8, 9.6, 1.8), skip=("ny", "py"))
            g.box("Trim", (sx * (w / 2 - 0.8), F0 + 9.8, sz * (d / 2 - 0.8)), (2.2, 0.6, 2.2), skip=("ny",))
    for sx in (-1, 1):
        g.box("Stone", (sx * (w / 2 - 0.8), F0 + 10.4, 0), (1.8, 1.4, d - 0.6), skip=("ny",))
    g.box("Stone", (0, F0 + 10.4, d / 2 - 0.8), (w - 0.6, 1.4, 1.8), skip=("ny",))
    g.box("Stone", (0, F0 + 3.5, d / 2 - 0.8), (w - 1.8, 7.0, 1.4), skip=("ny", "py"))
    with g.at(0, 0, 0):
        g.gable(w, d, F0 + 11.1, 5.6, 1.2, 1.4, 0.6, "Roof", "Wall", bands=5)
    g.box("Stone", (0, F0 + 0.9, -0.5), (6.0, 1.8, 2.0), skip=("ny",))
    g.box("Trim", (0, F0 + 1.9, -0.5), (6.8, 0.4, 2.6), skip=("ny",))
    g.box("Trim", (0, F0 + 5.2, 0.0), (0.9, 6.0, 0.9), skip=())
    g.box("Trim", (0, F0 + 6.6, 0.0), (3.6, 0.9, 0.9), skip=())
    g.box("Glow", (-2.5, F0 + 2.5, -0.5), (0.5, 0.9, 0.5), skip=())
    g.box("Glow", (2.5, F0 + 2.5, -0.5), (0.5, 0.9, 0.5), skip=())
    for sx in (-1, 1):
        g.box("Wood", (sx * 2.8, 1.5, -d / 2 - 1.4), (3.2, 1.0, 1.4), skip=("ny",))
    for k in range(3):
        g.box("Stone", (0, 0.5 - 0.15 * k, -d / 2 - 1.8 - k * 1.0), (8.0 - k, 0.8, 1.2), skip=("ny",))
    g.tube("Iron", (4.0, 4.5), 0.35, 0.3, 11.0, 17.0, 6, 0.0, cap_top=True) if False else None
    g.box("Wood", (w / 2 + 2.0, 2.0, 0), (1.6, 0.4, 5.0), skip=("ny",))
    for sz in (-1, 1):
        g.box("Wood", (w / 2 + 2.0, 1.0, sz * 2.0), (1.6, 2.0, 0.4), skip=("ny",))
    g.box("Cloth", (0, F0 + 8.0, d / 2 - 1.55), (4.0, 3.0, 0.15), skip=())
    ivy(g, 0, 0, 0.0, 0, 0, 0, 0)
    for k in range(6):  # tombes et stèles
        g.box("Stone", (-11.0 + (k % 3) * 2.2, 1.4 + (k % 2) * 0.5, 4.0 + (k // 3) * 3.0), (1.1, 2.4 + (k % 2), 0.5), skip=("ny",))
    pseudo(b, 0, 0, 12.0, 12.0, F0 + 11.1, roof="gable", rh=5.6, door=True)


def erm_bergerie(b, r):
    g = b.g
    rock(g, 6.0, 8.0, 12.0, 8.0, 18.0, 5, 9, b.seed + 3, y0=-3.0)
    with g.at(-4.0, 0, -2.0):
        rec = b.wing(0, 0, 14.0, 10.0, 1, "x", "gable", 0.55, "Stone", "Wood", door_u=3.0, ox=2.4, oz=2.6, fh=11.0)
        courses(b, dict(rec, cx=0, cz=0))
    with g.at(-4.0, 0, -2.0):
        b.chimney(dict(rec, cx=0, cz=0), size=2.6, tall=2.4, body="Stone")
    # enclos : poteaux + deux lisses autour d'un parc
    x0, x1, z0, z1 = -20.0, -1.0, -16.0, -8.0
    ptsf = []
    n = 9
    for i in range(n + 1):
        ptsf.append((x0 + (x1 - x0) * i / n, z0))
        ptsf.append((x0 + (x1 - x0) * i / n, z1))
    for i in range(1, 4):
        ptsf.append((x0, z0 + (z1 - z0) * i / 4))
        ptsf.append((x1, z0 + (z1 - z0) * i / 4))
    for (x, z) in ptsf:
        g.box("WoodD", (x, 2.0, z), (0.5, 4.0, 0.5), skip=("ny",))
    for yy in (1.5, 3.1):
        g.box("Wood", ((x0 + x1) / 2, yy, z0), (x1 - x0, 0.3, 0.3), skip=())
        g.box("Wood", ((x0 + x1) / 2, yy, z1), (x1 - x0, 0.3, 0.3), skip=())
        for xx in (x0, x1):
            g.box("Wood", (xx, yy, (z0 + z1) / 2), (0.3, 0.3, z1 - z0), skip=())
    for k in range(5):  # moutons
        x, z = x0 + 3.0 + (k % 3) * 5.0, z0 + 2.0 + (k // 3) * 3.4
        g.box("Wall", (x, 1.5, z), (2.4, 1.6, 1.5))
        g.box("WoodD", (x + 1.4, 1.9, z), (0.8, 0.8, 0.7))
    haystack(b, 8.0, -9.0, 3.0)
    g.box("Wood", (-8.0, 1.4, 6.0), (4.0, 1.2, 1.2))
    g.box("Wood", (-8.0, 0.5, 6.0), (4.0, 1.0, 0.3)) if False else None
    ivy(g, 6.0, 8.0, 9.0, 4.0, 14.0, 6, b.seed + 2, sides_tangent=(2.0, 4.0)) if False else None
    lantern(b, 6.0, -7.2, y=F0 + 7.2)
    pseudo(b, -8.0, -2.0, 32.0, 28.0, 9.0, roof="none", rh=0.0, door=False)
    b.wings.insert(0, dict(b.wings[0]))
    b.wings[0] = dict(cx=-4.0, cz=-2.0, w=14.0, d=10.0, floors=1, top=F0 + 11.0, ridge="x", roof="gable", pitch=0.55, door_u=3.0, fh=11.0, rh=3.8, y0=F0 + 11.0, jetty=0.0)
    b.wings.pop(1)


def erm_guet(b, r):
    g = b.g
    H = 24.0
    for sx in (-1, 1):
        for sz in (-1, 1):
            g.box("WoodD", (sx * 5.4, H / 2 - 1.5, sz * 5.4), (1.3, H + 3.0, 1.3), skip=("ny",))
    for lv, (y0_, y1_) in enumerate(((1.0, 11.0), (11.0, 21.0))):
        for face in range(4):
            for s in (-1, 1):
                if face % 2 == 0:
                    pa, pb = (-5.4, y0_, s * 5.4), (5.4, y1_, s * 5.4)
                    pc, pd_ = (5.4, y0_, s * 5.4), (-5.4, y1_, s * 5.4)
                    nrm = (0, 0, s)
                    q = [(-5.4, y0_, s * 5.4 + 0.0), (-4.6, y0_, s * 5.4), (5.4, y1_, s * 5.4), (4.6, y1_, s * 5.4)]
                    g.quad("Wood", q, nrm)
                    q2 = [(5.4, y0_, s * 5.4), (4.6, y0_, s * 5.4), (-5.4, y1_, s * 5.4), (-4.6, y1_, s * 5.4)]
                    g.quad("Wood", q2, nrm)
                else:
                    q = [(s * 5.4, y0_, -5.4), (s * 5.4, y0_, -4.6), (s * 5.4, y1_, 5.4), (s * 5.4, y1_, 4.6)]
                    g.quad("Wood", q, (s, 0, 0))
                    q2 = [(s * 5.4, y0_, 5.4), (s * 5.4, y0_, 4.6), (s * 5.4, y1_, -5.4), (s * 5.4, y1_, -4.6)]
                    g.quad("Wood", q2, (s, 0, 0))
            break
    for y in (11.0, 21.0):
        g.box("Wood", (0, y, 0), (12.6, 0.7, 12.6), skip=("ny",))
        for sx in (-1, 1):
            g.box("WoodD", (sx * 5.4, y, 0), (0.6, 0.6, 11.0), skip=())
            g.box("WoodD", (0, y, sx * 5.4), (11.0, 0.6, 0.6), skip=())
    g.box("Wood", (0, 21.4, 0), (14.0, 0.8, 14.0), skip=("ny",))
    # cabine
    for sz in (-1, 1):
        g.box("Wood", (0, 25.2, sz * 6.6), (14.0, 6.0, 0.6), skip=("ny", "py"))
    for sx in (-1, 1):
        g.box("Wood", (sx * 6.6, 25.2, 0), (0.6, 6.0, 14.0), skip=("ny", "py"))
    g.quad("Glass", [(-3.5, 24.0, -6.95), (3.5, 24.0, -6.95), (3.5, 27.0, -6.95), (-3.5, 27.0, -6.95)], (0, 0, -1))
    g.hip(14.0, 14.0, 28.2, 6.0, 1.6)
    for k in range(5):
        g.box("WoodD", (-6.0 + k * 3.0, 22.5, -7.4), (0.3, 1.4, 0.3), skip=())
    g.box("WoodD", (0, 23.3, -7.4), (14.0, 0.3, 0.3), skip=())
    g.box("Wood", (0, 34.6, 0), (0.25, 5.0, 0.25), skip=())
    g.box("Cloth", (1.6, 36.0, 0), (3.0, 1.8, 0.1), skip=())
    # échelle
    for sx in (-1, 1):
        g.box("Wood", (sx * 1.0, 11.0, -6.2), (0.3, 22.0, 0.3), skip=("ny",))
    for k in range(14):
        g.box("Wood", (0, 1.5 + k * 1.5, -6.2), (2.0, 0.25, 0.3), skip=())
    g.box("Stone", (0, 0.3, -6.0), (14.0, 0.6, 14.0), skip=("ny",))
    lantern(b, 3.0, -6.4, y=F0 + 6.5)
    g.tube("WoodD", (9.0, 4.0), 1.0, 1.0, 0.0, 2.2, 7, 0.0, cap_top=True)
    pseudo(b, 0, 0, 14.0, 14.0, 28.0, roof="hip", rh=6.0, door=True)


def erm_dolmen(b, r):
    g = b.g
    # pierres dressées en chambre : trois dalles verticales, une table de couverture, mur de façade avec porte
    g.box("Stone", (-7.0, 6.0, 3.0), (3.0, 14.0, 9.0), skip=("ny",))
    g.box("Stone", (7.0, 5.5, 3.0), (3.0, 13.0, 9.0), skip=("ny",))
    g.box("StoneD", (0, 6.5, 8.2), (13.0, 15.0, 2.6), skip=("ny",))
    g.box("Stone", (0, 13.8, 2.0), (19.0, 3.0, 14.0), skip=("ny",))
    g.box("StoneD", (0, 15.6, 2.0), (16.0, 1.0, 11.0), skip=("ny",))
    g.box("Moss", (0, 16.4, 2.0), (12.0, 0.8, 8.0), skip=("ny",))
    # mur de façade de la chambre
    zf = -2.0
    g.box("Stone", (0, 5.5, zf), (11.0, 11.0, 2.0), skip=("ny", "py"))
    for k in range(4):
        g.flat("StoneD", "front", 11.0, -2 * zf, -5.2, 5.2, 2.0 + k * 2.4, 2.28 + k * 2.4, 0.08)
    g.door("front", 11.0, -2 * zf, -1.0, v0=F0, ww=3.6, hh=7.0, slot_frame="Wood")
    g.window("front", 11.0, -2 * zf, 3.8, 7.5, ww=1.8, hh=2.4, shutters=False, sill=True)
    # cercle de petites pierres
    for k in range(9):
        a = k / 9 * math.tau + 0.3
        x, z = math.cos(a) * 14.0, 3.0 + math.sin(a) * 13.0
        if z < -5.0:
            continue
        g.box("Stone" if k % 2 else "StoneD", (x, 2.6 + (k % 3), z), (2.0 + (k % 2), 5.2 + (k % 3) * 2, 1.6), skip=("ny",))
    g.box("Stone", (0, 0.3, -6.0), (8.0, 0.6, 5.0), skip=("ny",))
    g.tube("StoneD", (0, -9.0), 1.6, 1.8, 0.0, 1.0, 8, 0.0, cap_top=True)
    g.cone("Glow", (0, -9.0), 0.8, 1.0, 2.8, 5, 0.0)
    for k in range(4):
        g.flat("Iron", "front", 11.0, -2 * zf, -4.6 + k * 0.5, -4.35 + k * 0.5, 8.0, 9.4 - (k % 2) * 0.6, 0.12)
    lantern(b, 3.2, zf - 0.8, y=F0 + 7.2)
    ivy(g, 0, 2.0, 9.6, 2.0, 12.0, 0, 0)
    pseudo(b, 0, 3.0, 19.0, 14.0, 16.0, roof="none", rh=0.0, door=True)


def erm_moulin_eau(b, r):
    g = b.g
    rec = b.wing(0, 0, 14.0, 10.0, 2, "x", "gable", 0.65, "Stone", "Wall", door_u=-3.0, timber=True, ox=2.0, oz=2.2, fh=10.0)
    courses(b, rec)
    b.chimney(rec, size=2.6, tall=2.4, body="Stone")
    # ruisseau et roue à aubes côté +x
    g.box("Water", (11.0, -0.28, 0), (6.4, 0.5, 40.0), skip=("ny",))
    g.box("Stone", (14.6, 0.6, 0), (1.2, 2.4, 40.0), skip=("ny",))
    wheel(g, "WoodD", 8.6, 6.0, 0.0, 6.0, 1.4, 12)
    wheel(g, "Wood", 8.6 + 1.4, 6.0, 0.0, 5.6, 0.5, 12) if False else None
    for i in range(12):
        a = i / 12 * math.tau
        g.obox("Wood", (8.6, 6.0 + math.sin(a) * 6.2, math.cos(a) * 6.2), (1.8, 1.4, 0.4), ((1, 0, 0), (0, math.cos(a), -math.sin(a)) if False else (0, math.cos(a), math.sin(a)), (0, -math.sin(a), math.cos(a))), skip=())
    for k in range(6):
        a = k / 6 * math.tau
        g.obox("WoodD", (8.6, 6.0 + math.sin(a) * 2.9, math.cos(a) * 2.9), (0.5, 5.8, 0.4), ((1, 0, 0), (0, math.cos(a), math.sin(a)), (0, -math.sin(a), math.cos(a))), skip=())
    # bief en bois sur pilotis qui amène l'eau à la roue
    for z in (-12.0, -6.0):
        g.box("WoodD", (8.6, 6.0 + (z + 12) * 0.0, z), (0.8, 12.0, 0.8), skip=("ny",)) if False else None
    g.box("WoodD", (8.6, 13.0, -9.0), (2.4, 0.5, 12.0), skip=("ny",))
    for sx in (-1, 1):
        g.box("Wood", (8.6 + sx * 1.3, 13.6, -9.0), (0.3, 1.2, 12.0), skip=("ny",))
    for z in (-14.0, -9.0, -4.0):
        g.box("WoodD", (8.6, 6.0, z), (0.9, 12.0, 0.9), skip=("ny",))
    g.box("Water", (8.6, 13.4, -9.0), (1.8, 0.2, 11.8), skip=("ny",))
    for sx in (-1, 1):
        g.box("WoodD", (8.6 + sx * 3.0, 6.0, 0.0), (0.6, 0.6, 3.0), skip=()) if False else None
    # pont de planches et lanterne, sacs de farine
    g.box("Wood", (11.0, 0.9, 10.0), (6.8, 0.4, 3.0), skip=("ny",))
    g.box("Wood", (11.0, 1.9, 11.4), (6.8, 0.25, 0.25), skip=())
    for k in range(3):
        g.box("Cloth", (-9.5 + k * 1.4, 1.0, -5.5 + (k % 2) * 0.6), (1.4, 1.8, 1.2))
    g.window("left", 14.0, 10.0, 0.0, F0 + 14.0, ww=2.4, hh=3.0, shutters=True, sill=True, lintel=True)
    g.box("Wood", (-3.0, F0 + 15.0, -7.0), (0.5, 0.5, 3.5), skip=()) if False else None
    # poulie et trappe de chargement sous le pignon
    g.box("Wood", (0, F0 + 18.2, -rec["d"] / 2 - 2.0), (0.4, 0.4, 4.0), skip=())
    g.box("Iron", (0, F0 + 17.5, -rec["d"] / 2 - 3.6), (0.7, 0.7, 0.3), skip=())
    lantern(b, 1.0, -rec["d"] / 2 - 0.6, y=F0 + 7.4)
    pseudo(b, 8.0, 0.0, 20.0, 12.0, F0 + 22.0, roof="none", rh=0.0, door=False)


def erm_ruine(b, r):
    g = b.g
    rnd = random.Random(b.seed + 99)
    # murs de ruine en L, hauteurs irrégulières, arche brisée
    def wallrun(x0, x1, z, th, hmax):
        n = max(2, int((x1 - x0) / 2.0))
        for k in range(n):
            xa = x0 + (x1 - x0) * k / n
            xb = x0 + (x1 - x0) * (k + 1) / n
            hh = max(2.0, hmax - rnd.uniform(0, hmax * 0.55) * (1 if k not in (0, n - 1) else 0.2))
            g.box("Stone" if (k % 2) else "StoneD", ((xa + xb) / 2, hh / 2 - 1.0, z), (xb - xa, hh + 2.0, th), skip=("ny",))
            if hh > 5:
                g.box("Moss", ((xa + xb) / 2, hh + 0.2, z), (xb - xa - 0.3, 0.5, th - 0.3), skip=("ny",))
    wallrun(-14.0, 14.0, 8.0, 2.4, 15.0)
    wallrun(-14.0, -14.0 + 2.4, 0.0, 2.4, 0.1) if False else None
    for sx in (-1, 1):
        n = 5
        for k in range(n):
            za, zb = 8.0 - 16.0 * k / n, 8.0 - 16.0 * (k + 1) / n
            hh = max(2.0, 13.0 - rnd.uniform(0, 8.0) - k * 0.6)
            g.box("Stone" if k % 2 else "StoneD", (sx * 14.0, hh / 2 - 1.0, (za + zb) / 2), (2.4, hh + 2.0, abs(za - zb)), skip=("ny",))
    # arche dans le mur du fond
    for sx in (-1, 1):
        g.box("Trim", (sx * 4.0, 7.0, 8.0), (2.2, 14.0, 3.0), skip=("ny",))
    for k in range(6):
        a0, a1 = math.pi * k / 6, math.pi * (k + 1) / 6
        pa = (math.cos(a0) * 3.1, 14.0 + math.sin(a0) * 3.1)
        pb = (math.cos(a1) * 3.1, 14.0 + math.sin(a1) * 3.1)
        pc = (math.cos(a1) * 5.2, 14.0 + math.sin(a1) * 5.2)
        pd_ = (math.cos(a0) * 5.2, 14.0 + math.sin(a0) * 5.2)
        if k in (0, 5) or k == 3:
            g.quad("Trim", [(pa[0], pa[1], 6.5), (pb[0], pb[1], 6.5), (pc[0], pc[1], 6.5), (pd_[0], pd_[1], 6.5)], (0, 0, -1))
            g.quad("Trim", [(pa[0], pa[1], 9.5), (pb[0], pb[1], 9.5), (pc[0], pc[1], 9.5), (pd_[0], pd_[1], 9.5)], (0, 0, 1))
            g.quad("Trim", [(pd_[0], pd_[1], 6.5), (pc[0], pc[1], 6.5), (pc[0], pc[1], 9.5), (pd_[0], pd_[1], 9.5)], (0, 1, 0))
            g.quad("Trim", [(pa[0], pa[1], 6.5), (pb[0], pb[1], 6.5), (pb[0], pb[1], 9.5), (pa[0], pa[1], 9.5)], (0, -1, 0))
    # cabane abritée dans la ruine
    with g.at(0, 0, 3.0):
        rec = b.wing(0, 0, 14.0, 8.0, 1, "x", "gable", 0.55, "Wood", "Wood", door_u=0.0, ox=1.6, oz=1.8, fh=10.0, base=False)
        for face in ("front", "back"):
            for i in range(0, 8, 2):
                u = -6.5 + i * 1.7
                g.flat("WoodD", face, 14.0, 8.0, u - 0.14, u + 0.14, F0 + 0.8, F0 + 9.9, 0.08)
    b.chimney(dict(rec, cx=0, cz=3.0), size=2.4, tall=2.2, body="Stone")
    # pierres tombées, lierre, feu
    for k in range(7):
        a = k * 0.9 + 0.2
        g.box("Stone" if k % 2 else "StoneD", (math.cos(a) * 12.0, 0.9, -6.0 + math.sin(a) * 4.0), (2.4 - (k % 3) * 0.4, 1.8, 1.8), skip=("ny",))
    for sx in (-1, 1):
        ivy(g, sx * 14.0 - sx * 1.3, 4.0, 0.0, 0, 0, 0, 0)
    for k in range(4):
        g.box("Ivy", (-12.0 + k * 7.0, 8.0 + k, 6.7), (3.2, 5.0 + k, 0.3), skip=("ny", "nz"))
    lantern(b, 3.0, -1.4 + 3.0 - 4.0 - 0.6, y=F0 + 7.2)
    pseudo(b, 0, 2.0, 30.0, 16.0, 15.0, roof="none", rh=0.0, door=True)


def erm_yourte(b, r):
    g = b.g
    R, sides, h = 8.0, 8, 9.5
    rot = -math.pi / 2 - math.pi / 8
    g.tube("StoneD", (0, 0), R + 0.8, R + 0.4, -2.0, 2.0, sides, rot)
    g.tube("Wall", (0, 0), R, R, 2.0, h, sides, rot)
    for y in (4.0, 9.0):
        g.tube("Wood", (0, 0), R + 0.25, R + 0.25, y, y + 0.7, sides, rot)
    for i in range(sides):
        a = rot + i / sides * math.tau
        g.obox("Wood", (math.cos(a) * (R + 0.1), 5.5, math.sin(a) * (R + 0.1)), (0.9, h - 1.0, 0.9), ((-math.sin(a), 0, math.cos(a)), (0, 1, 0), (math.cos(a), 0, math.sin(a))), skip=("ny", "py"))
    ap = 2 * R * math.cos(math.pi / sides)
    g.door("front", ap, ap, 0.0, v0=F0, ww=3.8, hh=7.0, slot_frame="Wood")
    for face in ("left", "right", "back"):
        g.window(face, ap, ap, 0.0, 6.0, ww=2.2, hh=3.0, shutters=True, sill=True, lintel=True)
    g.tube("Roof", (0, 0), R + 2.4, R + 2.2, h, h + 1.0, sides, rot)
    g.cone("Roof", (0, 0), R + 2.2, h + 1.0, h + 10.0, sides, rot)
    for i in range(1, 7):
        y = h + 1.0 + i * 1.25
        rc = (R + 2.2) * (h + 10.0 - y) / 9.0
        g.tube("RoofB", (0, 0), rc + 0.45, rc + 0.45, y, y + 0.45, sides, rot)
        g.tube("RoofB", (0, 0), rc + 0.45, (R + 2.2) * (h + 10.0 - y - 0.9) / 9.0 + 0.02, y + 0.45, y + 0.9, sides, rot)
    g.tube("Iron", (0, 0), 0.9, 0.8, h + 9.0, h + 13.0, 6, 0.0, cap_top=True)
    g.tube("Iron", (0, 0), 1.5, 1.5, h + 8.4, h + 9.0, 6, 0.0, cap_top=True)
    # auvent en façade, tapis, billots, bûcher
    g.quad2("Roof", [(-4.4, F0 + 9.4, -R + 0.2), (4.4, F0 + 9.4, -R + 0.2), (4.4, F0 + 8.2, -R - 3.6), (-4.4, F0 + 8.2, -R - 3.6)], (0, 1, -0.4))
    for sx in (-1, 1):
        g.box("Wood", (sx * 4.2, F0 + 4.0, -R - 3.4), (0.45, 8.0, 0.45), skip=("ny",))
    g.box("Cloth", (0, 0.4, -R - 2.0), (5.0, 0.3, 3.0), skip=("ny",))
    for k in range(3):
        g.tube("WoodD", (-R - 3.0 + k * 1.6, -3.0 + k * 3.0), 0.9, 0.9, 0.0, 1.2, 6, 0.0, cap_top=True)
    woodpile2(b, R + 4.5, 2.0, length=5.0, rot_yaw=90)
    lantern(b, 3.4, -ap / 2 - 0.5, y=F0 + 7.2)
    pseudo(b, 0, 0, 16.0, 16.0, h, roof="cone", rh=10.0, door=True, rad=8.4)


def erm_clocher(b, r):
    g = b.g
    # porte-sanctuaire : deux piliers, arc en plein cintre, clocheton, niche à bougies
    for sx in (-1, 1):
        g.box("Stone", (sx * 6.0, 7.0, 0), (5.0, 14.0, 6.0), skip=("ny", "py"))
        g.box("Trim", (sx * 6.0, 14.2, 0), (5.6, 0.7, 6.6), skip=("ny",))
        g.box("Trim", (sx * 6.0, 0.6, 0), (5.6, 1.2, 6.6), skip=("ny",))
        for k in range(4):
            g.flat("StoneD", "front", 5.0, 6.0, -2.4, 2.4, 2.4 + k * 2.8, 2.68 + k * 2.8, 0.06) if False else None
    for k in range(8):
        a0, a1 = math.pi * k / 8, math.pi * (k + 1) / 8
        ri, ro = 3.4, 5.6
        for zz, nz in ((-3.0, -1), (3.0, 1)):
            q = [(math.cos(a0) * ri, 14.2 + math.sin(a0) * ri, zz), (math.cos(a1) * ri, 14.2 + math.sin(a1) * ri, zz),
                 (math.cos(a1) * ro, 14.2 + math.sin(a1) * ro, zz), (math.cos(a0) * ro, 14.2 + math.sin(a0) * ro, zz)]
            g.quad("Trim" if k % 2 else "Stone", q, (0, 0, nz))
        g.quad("Stone", [(math.cos(a0) * ri, 14.2 + math.sin(a0) * ri, -3.0), (math.cos(a1) * ri, 14.2 + math.sin(a1) * ri, -3.0),
                         (math.cos(a1) * ri, 14.2 + math.sin(a1) * ri, 3.0), (math.cos(a0) * ri, 14.2 + math.sin(a0) * ri, 3.0)], (-math.cos((a0 + a1) / 2), -math.sin((a0 + a1) / 2), 0))
        g.quad("Stone", [(math.cos(a0) * ro, 14.2 + math.sin(a0) * ro, -3.0), (math.cos(a1) * ro, 14.2 + math.sin(a1) * ro, -3.0),
                         (math.cos(a1) * ro, 14.2 + math.sin(a1) * ro, 3.0), (math.cos(a0) * ro, 14.2 + math.sin(a0) * ro, 3.0)], (math.cos((a0 + a1) / 2), math.sin((a0 + a1) / 2), 0))
    g.box("Stone", (0, 20.4, 0), (13.0, 2.4, 6.0), skip=("ny",)) if False else None
    g.box("Stone", (0, 21.0, 0), (14.4, 3.2, 6.2), skip=("ny",))
    g.box("Trim", (0, 22.8, 0), (15.0, 0.7, 6.8), skip=("ny",))
    for sx in (-1, 1):
        g.box("Stone", (sx * 3.0, 25.4, 0), (2.0, 5.0, 4.0), skip=("ny",))
    g.box("Stone", (0, 25.4, 0), (4.0, 5.0, 4.0), skip=("ny", "py")) if False else None
    g.box("Trim", (0, 28.4, 0), (8.4, 0.8, 4.8), skip=("ny",))
    g.gable(8.4, 4.8, 28.8, 3.4, 1.0, 1.0, 0.5, "Roof", "Wall", bands=3)
    g.cone("Iron", (0, 0), 1.0, 22.9, 26.0, 6, 0.0)
    g.box("Iron", (0, 33.0, 0), (0.2, 3.0, 0.2), skip=())
    g.box("Iron", (0, 33.4, 0), (1.4, 0.2, 0.2), skip=())
    # murs d'enceinte, niche et bougies, bancs
    for sx in (-1, 1):
        for k in range(2):
            g.box("Stone" if k else "StoneD", (sx * (11.0 + 6.0 * k + 1.5), 3.6 - 0.8 * k, 0), (6.0 if k == 0 else 6.0, 7.2 - 1.6 * k, 2.4), skip=("ny",))
            g.box("Moss", (sx * (11.0 + 6.0 * k + 1.5), 7.3 - 1.6 * k, 0), (5.6, 0.4, 2.0), skip=("ny",))
    g.box("StoneD", (0, 0.4, 0), (10.0, 0.8, 6.0), skip=("ny",))
    g.box("StoneD", (0, 1.0, -4.0 - 0.0), (8.0, 0.6, 2.0), skip=("ny",))
    g.box("Stone", (-8.4, 5.0, -3.6), (2.4, 5.0, 1.2), skip=("ny",))
    g.box("Wood", (-8.4, 5.4, -4.3), (1.2, 2.0, 0.3), skip=())
    g.box("Glow", (-8.4, 6.8, -4.1), (0.5, 0.6, 0.4), skip=())
    for sx in (-1, 1):
        g.box("Wood", (sx * 4.0, 1.2, -6.5), (4.0, 0.5, 1.4), skip=("ny",))
        g.box("WoodD", (sx * 4.0, 0.4, -6.5), (0.5, 0.8, 1.2), skip=("ny",))
    g.box("Cloth", (0, 11.5, -3.1), (1.4, 3.6, 0.12), skip=())
    ivy(g, 0, 0, 0.0, 0, 0, 0, 0)
    for k in range(3):
        g.box("Ivy", (-6.0 - k * 0.6, 4.0 + k * 2.6, -3.05), (1.8, 3.4, 0.25), skip=("ny", "nz"))
    lantern(b, 6.4 - 12.8, -3.4, y=F0 + 7.0)
    pseudo(b, 0, 0, 32.0, 7.0, 22.8, roof="gable", rh=11.0, door=True)


def erm_secherie(b, r):
    g = b.g
    rec = b.wing(0, 0, 14.0, 10.0, 1, "x", "gable", 0.5, "Wood", "Wood", door_u=-3.0, ox=3.2, oz=3.4, fh=11.0, base=False)
    for face in ("front", "back", "left", "right"):
        Lf = 14.0 if face in ("front", "back") else 10.0
        n = int(Lf / 1.6)
        for i in range(0, n, 2):
            u = -Lf / 2 + (i + 0.5) * Lf / n
            g.flat("WoodD", face, 14.0, 10.0, u - 0.14, u + 0.14, F0 + 0.8, F0 + 10.9, 0.08)
    g.box("Stone", (0, -0.6, 0), (14.6, 2.4, 10.6), skip=("ny",))
    g.box("StoneD", (0, 1.0, 0), (15.0, 0.5, 11.0), skip=("ny",))
    b.chimney(rec, size=2.6, tall=2.4, body="Stone")
    b.porch(rec, "canopy", -3.0)
    # séchoirs à poissons (portiques) et filets
    for x in (11.0, 17.0):
        for sz in (-1, 1):
            g.box("WoodD", (x, 4.5, sz * 3.0), (0.6, 9.0, 0.6), skip=("ny",))
        g.box("Wood", (x, 8.8, 0), (0.5, 0.5, 7.0), skip=())
        g.box("Wood", (x, 5.8, 0), (0.4, 0.4, 7.0), skip=())
        for k in range(7):
            g.box("Wall" if k % 2 else "Cloth", (x, 7.4, -3.0 + k * 1.0), (0.3, 2.6, 0.3), skip=())
    g.box("Cloth", (-12.0, 3.6, 3.0), (0.2, 4.6, 5.0), skip=()) if False else None
    for k in range(5):
        g.box("WoodD", (-9.5 + k * 0.0, 1.0 + k * 0.0, 8.0 + 0), (0.1, 0.1, 0.1), skip=()) if False else None
    # barque retournée sur des tréteaux
    with g.at(-13.0, 3.4, 2.0, 90):
        g.gable(10.0, 4.2, 0.0, 1.8, 0.4, 0.4, 0.4, "Wood", "WoodD")
        g.box("WoodD", (0, 0.2, 0), (9.4, 0.4, 3.6), skip=("py",))
    for sz in (-1, 1):
        g.box("WoodD", (-13.0, 1.6, 2.0 + sz * 3.0), (2.8, 3.2, 0.5), skip=("ny",))
    for k in range(4):
        g.tube("Wood", (-6.0 + k * 1.6, -9.5), 1.2, 1.1, 0.0, 2.4, 7, 0.0, cap_top=True)
        g.tube("Iron", (-6.0 + k * 1.6, -9.5), 1.25, 1.25, 0.6, 0.9, 7, 0.0)
        g.tube("Iron", (-6.0 + k * 1.6, -9.5), 1.15, 1.15, 1.7, 2.0, 7, 0.0)
    g.box("Wood", (-2.0, 0.5, -10.0), (7.0, 0.5, 4.0), skip=("ny",)) if False else None
    g.box("Cloth", (8.0, 0.2, -8.0), (6.0, 0.2, 3.0), skip=("ny",))
    lantern(b, 3.0, -5.6, y=F0 + 7.4)
    pseudo(b, 0, 0, 14.0, 10.0, F0 + 11.0, roof="gable", rh=3.5, door=True)
    pseudo(b, 7.0, 0.0, 34.0, 20.0, 9.0, roof="none", rh=0.0, door=False)


def erm_ravin(b, r):
    """Ermitage de falaise : cabane suspendue sur consoles contre une paroi de rocher, escalier taillé."""
    g = b.g
    rock(g, 0, 12.0, 20.0, 10.0, 26.0, 6, 10, b.seed + 7, y0=-3.0)
    g.box("Stone", (0, 4.5, -1.0), (14.0, 9.0, 2.0), skip=("ny",))
    g.box("StoneD", (0, 9.4, -1.0), (14.8, 0.8, 2.6), skip=("ny",))
    with g.at(0, 9.8, -6.0):
        rec = b.wing(0, 0, 12.0, 9.0, 1, "x", "gable", 0.6, "Wood", "Wood", door_u=0.0, ox=2.0, oz=2.4, base=False, fh=10.0)
        for face in ("front", "left", "right"):
            Lf = 12.0 if face == "front" else 9.0
            n = int(Lf / 1.6)
            for i in range(0, n, 2):
                u = -Lf / 2 + (i + 0.5) * Lf / n
                g.flat("WoodD", face, 12.0, 9.0, u - 0.14, u + 0.14, F0 + 0.8, F0 + 9.9, 0.08)
    g.box("WoodD", (0, 9.8, -5.0), (14.0, 0.7, 11.0), skip=("ny",))
    for sx in (-1, 0, 1):
        ln = math.hypot(6.0, 6.0)
        g.obox("Wood", (sx * 5.6, 6.6, -7.0), (0.8, 0.8, ln), ((1, 0, 0), (0, 0.7071, 0.7071), (0, -0.7071, 0.7071)), skip=())
        g.tube("WoodD", (sx * 5.6, -11.0), 0.7, 0.7, -3.0, 9.8, 6, 0.0)
    for k in range(12):  # escalier taillé dans le rocher puis planches
        g.box("StoneD" if k % 2 else "Stone", (-10.5 + k * 0.5, 0.4 + k * 0.78, -3.0 - k * 0.0 - 9.0 + k * 0.5), (2.6, 0.5, 2.2), skip=("ny",))
    g.box("Wood", (0, 11.5, -12.3), (6.0, 0.3, 0.3), skip=()) if False else None
    g.box("Wood", (-6.8, 11.2, -10.0), (0.3, 3.0, 0.3), skip=())
    b.chimney(dict(rec, cx=0, cz=-6.0, y0=rec["y0"] + 9.8), size=2.4, tall=2.2, body="Stone") if False else None
    g.tube("Iron", (3.0, 0.0), 0.5, 0.45, 20.0, 31.0, 6, 0.0, cap_top=True)
    for k in range(4):
        g.box("Cloth", (-4.2 + k * 2.8, 16.0 if k % 2 == 0 else 13.5, -12.2), (0.5, 1.6, 0.2), skip=()) if False else None
    ivy(g, 0, 12.0, 14.0, 6.0, 20.0, 8, b.seed + 4, sides_tangent=(2.0, 4.0)) if False else None
    g.box("Ivy", (-8.0, 16.0, 0.5), (4.0, 7.0, 0.3), skip=("ny", "nz"))
    g.box("Ivy", (7.0, 13.0, 0.4), (3.0, 6.0, 0.3), skip=("ny", "nz"))
    lantern(b, 3.2, -10.8, y=10.0 + F0 + 7.0)
    pseudo(b, 0, 0, 24.0, 22.0, 24.0, roof="none", rh=0.0, door=True)


IDEAS = [erm_souche, erm_grotte, erm_tour_lierre, erm_pilotis, erm_chapelle, erm_roulotte, erm_perchee, erm_calvaire,
         erm_bergerie, erm_guet, erm_dolmen, erm_moulin_eau, erm_ruine, erm_yourte, erm_clocher, erm_secherie]
NAMES = ["souche", "grotte", "tour_lierre", "pilotis", "chapelle", "roulotte", "perchee", "calvaire",
         "bergerie", "guet", "dolmen", "moulin_eau", "ruine", "yourte", "clocher", "secherie"]


def gen_ermitage_k(k, seed, level):
    b = B(f"ermitage_{NAMES[k]}", "ermitage", seed, level)
    IDEAS[k](b, b.rnd)
    ps = [w_ for w_ in b.wings if w_.get("pseudo")]
    if ps:
        b.wings = ps
        b.chim = []
    b.sig = ["ermitage", NAMES[k]]
    b.idea = NAMES[k]
    return b


GEN = {}
