"""Lot 2 : la Montee des Pelerins. Refuge des Trois-Feux, chapelle de col, escaliers tailles en modules,
chaussures rangees au bord du chemin, mats a cloches."""
import math

from couronne_confins_lib import (TAU, pal, reg, wall, window, door, roof, gable, chimney, plank_floor, table,
                                  bench, stool, bed, chest, shelf, hearth, rug, lantern, herbs, woodpile,
                                  barrel, hip_roof, dormer)
from couronne_confins_vigile import corners, FLOOR, T

# ----------------------------------------------------------------------------- Refuge des Trois-Feux


def refuge(m):
    m.gros, m.grain = 1.3, 0.8
    lx, ly = 52, 30
    hx, hy = lx / 2, ly / 2
    door_u = hx
    wins_f = [8.0, 16.5, 35.5, 44.0]
    front = [(door_u - 3.0, door_u + 3.0, FLOOR, FLOOR + 8.7)] + [(u - 1.7, u + 1.7, 4.0, 8.6) for u in wins_f]
    walls = [((-hx, -hy), (hx, -hy), front, wins_f), ((hx, -hy), (hx, hy), [(3.0, 6.4, 4.0, 8.6), (ly - 6.4, ly - 3.0, 4.0, 8.6)], [4.7, ly - 4.7]),
             ((hx, hy), (-hx, hy), [(8.0, 11.0, 5.0, 8.4), (lx - 11.0, lx - 8.0, 5.0, 8.4)], [9.5, lx - 9.5]),
             ((-hx, hy), (-hx, -hy), [(3.0, 6.4, 4.0, 8.6), (ly - 6.4, ly - 3.0, 4.0, 8.6)], [4.7, ly - 4.7])]
    for i, (p0, p1, holes, wins) in enumerate(walls):
        (x, y, yaw), L_ = wall(m, p0, p1, 0, 14.0, holes, "pierre", inner=True, T=T)
        with m.at(x, y, 0, yaw):
            for u in wins:
                window(m, u, 5.0 if i == 2 else 4.0, 3.0 if i == 2 else 3.4, 3.4 if i == 2 else 4.6, T, volets=i != 2)
            if i == 0:
                door(m, door_u, FLOOR, 6.0, 8.7, T, ouverte=True)
                m.door_at(door_u, T / 2, FLOOR, 6.0, 8.7)
                for s in (-1, 1):
                    lantern(m, door_u + s * 4.6, -0.9, 7.2)
                    m.box("Trim", door_u + s * 4.6, -0.45, 8.9, 0.2, 1.1, 0.2)
                m.drift(0.3, door_u - 5.5, -2.8, -0.2, 1.8)
                m.drift(door_u + 5.5, L_ - 0.3, -2.4, -0.2, 1.4)
            else:
                m.drift(0.5, L_ - 0.5, -3.2 if i == 2 else -2.2, -0.15, 2.6 if i == 2 else 1.6)
    corners(m, lx, ly, 14.0)
    # trois feux : un au fond, un a chaque bout
    chim = [(0.0, hy - 2.0), (-hx + 2.0, 0.0), (hx - 2.0, 0.0)]
    m.melt = [(x, y, 3.0) for x, y in chim]
    hip_roof(m, 0, 0, 14.0, lx, ly, 19.0, over=2.6, neige=1.15)
    m.melt = []
    dormer(m, -12.0, -hy * 0.7, 14.0, 19.0, hy, 14.0, w=4.6, h=3.8)
    dormer(m, 12.0, -hy * 0.7, 14.0, 19.0, hy, 14.0, w=4.6, h=3.8)
    for x, y in chim:
        chimney(m, x, y, 14.5, 34.0 if x == 0 else 30.0, 3.2)
    plank_floor(m, -hx + 0.4, hx - 0.4, -hy + 0.4, hy - 0.4, FLOOR, w=2.4)
    x = -hx + 6.0
    while x < hx - 4:
        m.box("Wood", x, 0, 13.55, 1.0, ly - T, 1.0, 0.07)
        x += 8.0
    plank_floor(m, -hx + 0.3, hx - 0.3, -hy + 0.3, hy - 0.3, 14.3, th=0.3, w=3.0, collide=False)
    # les trois atres
    hearth(m, 0.0, hy - T, FLOOR, 0, 10.0, 13.2)
    hearth(m, -hx + T, 0.0, FLOOR, math.pi / 2, 8.0, 13.2, marmite=False)
    hearth(m, hx - T, 0.0, FLOOR, -math.pi / 2, 8.0, 13.2)
    for i, (x, y) in enumerate(((0, hy - 7), (-hx + 7, 0), (hx - 7, 0))):
        m.pt("repos", x, y, FLOOR, f"feu_{i + 1}")
    rug(m, 0, hy - 7.5, FLOOR, 10.0, 5.0)
    rug(m, -hx + 7.0, 0, FLOOR, 5.0, 8.0, "Trim")
    rug(m, hx - 7.0, 0, FLOOR, 5.0, 8.0)
    # grande table commune
    table(m, -9.0, -1.0, FLOOR, 11.0, 4.0)
    bench(m, -9.0, -4.4, FLOOR, 10.0)
    bench(m, -9.0, 2.4, FLOOR, 10.0)
    # chalits superposes le long du mur avant droit et du fond
    for x in (7.5, 12.5, 17.5):
        bed(m, x, -hy + T + 4.2, FLOOR, math.pi, "Accent", 7.6, 3.6)
        with m.at(0, 0, 4.6):
            m.box("Wood", x, -hy + T + 4.2, 0.2, 3.6, 7.6, 0.4, 0.03)
            m.box("Snow", x, -hy + T + 4.2, 0.65, 3.0, 6.8, 0.5, 0.08)
            m.pad("Trim", lambda u, v: (x - 1.6 + 3.2 * u, -hy + T + 2.0 + 5.4 * v, 0.9), 3, 4, 0.25, 0.3)
        for sy in (0.6, 8.0):
            for sx in (-1.6, 1.6):
                m.box("Wood", x + sx, -hy + T + sy, 3.4, 0.4, 0.4, 6.8, 0.03)
        m.pt("lit", x, -hy + T + 4.2, FLOOR + 2.8)
    shelf(m, 10.0, hy - T - 0.8, FLOOR, 7.0, 4, 0)
    shelf(m, -11.0, hy - T - 0.8, FLOOR, 7.0, 4, 0)
    chest(m, 17.5, hy - T - 1.4, FLOOR, 0, 1.1)
    chest(m, -18.0, hy - T - 1.4, FLOOR, 0, 0.9)
    woodpile(m, -hx + 8.0, -hy + T + 1.5, FLOOR, 8.0, 4, 0, neige=False)
    barrel(m, hx - 4.0, hy - 4.0, FLOOR, 1.2, 2.6)
    herbs(m, -16, 16, -hy * 0.2, 12.4, 14)
    for x in (-9.0, 9.0):
        lantern(m, x, -1.0, 9.6, 3.2)
    for x, y in ((-3.6, hy - 7.0), (3.6, hy - 7.0), (-hx + 8, 5.0), (hx - 8, -5.0)):
        stool(m, x, y, FLOOR)
    # l'enclume d'Haldren dehors, sous la neige
    ax, ay = 16.0, -hy - 9.0
    m.lathe("Wood", ax, ay, [(0, 1.5), (1.8, 1.3)], 10, wob=0.08)
    m.box("Trim", ax, ay, 2.15, 1.3, 1.1, 0.7, 0.05)
    m.box("Trim", ax, ay, 2.9, 2.9, 1.4, 0.8, 0.06)
    m.frust("Trim", ax + 2.1, ay, 2.6, 0.7, 0.4, 3.2, 0.7, 0.2)
    m.col(ax - 1.6, ay - 1.2, 0, 4.0, 2.4, 3.3, "enclume")
    m.pt("forge", ax, ay - 2.5, 0, "septieme_feu")
    m.lathe("Stone", ax - 6, ay + 1, [(0, 2.2), (0.9, 2.0)], 9, wob=0.15)
    m.flame(ax - 6, ay + 1, 0.9, 2.6, 1.3, 6)
    m.pt("feu", ax - 6, ay + 1, 1.5)
    # enseigne : trois flammes gravees au-dessus de la porte
    m.box("Wood", 0, -hy - 0.7, 11.6, 9.0, 0.5, 3.4, 0.08)
    for i in (-1, 0, 1):
        x, s = i * 2.6, 1.0 if i == 0 else 0.8
        m.prism_y("Glow", -hy - 1.08, -hy - 0.95, [(x, 10.4), (x + 0.9 * s, 11.2), (x, 10.4 + 2.5 * s), (x - 0.9 * s, 11.2)])


reg("montee_refuge_trois_feux", "montee", refuge,
    "Refuge des Trois-Feux (chapitre 6), visitable : trois atres, table commune, chalits, enclume de Haldren dehors.",
    pal(Stone=(84, 80, 86), Accent=(162, 70, 46)), visit=True, budget=50000, typ="batiment_unique")


# ----------------------------------------------------------------------------- chapelle de col


def chapelle(m):
    lx, ly, z1 = 24, 34, 15.0
    hx, hy = lx / 2, ly / 2
    door_u = hx
    front = [(door_u - 2.8, door_u + 2.8, FLOOR, FLOOR + 8.8)]
    slits = [(u - 0.9, u + 0.9, 4.0, 11.5) for u in (9.0, 17.0, 25.0)]
    walls = [((-hx, -hy), (hx, -hy), front), ((hx, -hy), (hx, hy), slits), ((hx, hy), (-hx, hy), []), ((-hx, hy), (-hx, -hy), slits)]
    for i, (p0, p1, holes) in enumerate(walls):
        (x, y, yaw), L_ = wall(m, p0, p1, 0, z1, holes, "pierre", inner=False, T=1.6)
        with m.at(x, y, 0, yaw):
            if i == 0:
                door(m, door_u, FLOOR, 5.6, 8.8, 1.6, ouverte=True)
                m.door_at(door_u, 0.8, FLOOR, 5.6, 8.8)
                for k in range(9):  # voussure
                    a0, a1 = math.pi * (1 - k / 9), math.pi * (1 - (k + 1) / 9)
                    m.beam("Trim", (door_u + math.cos(a0) * 4.0, -0.4, 9.6 + math.sin(a0) * 3.2),
                           (door_u + math.cos(a1) * 4.0, -0.4, 9.6 + math.sin(a1) * 3.2), 1.0, 0.9, (0, 1, 0))
                m.drift(0.3, door_u - 5, -2.4, -0.2, 1.5)
                m.drift(door_u + 5, L_ - 0.3, -2.4, -0.2, 1.3)
            else:
                m.drift(0.5, L_ - 0.5, -2.6, -0.15, 1.8)
            for u0, u1, z0, zz in holes:
                if i in (1, 3):
                    c = (u0 + u1) / 2
                    cols = ("Glow", "Accent", "Glow", "Glow")
                    for k in range(6):
                        m.bx(cols[(k + i) % 4], u0, 0.8, z0 + k * (zz - z0) / 6 + 0.1, u1 - u0, 0.12, (zz - z0) / 6 - 0.2)
                    m.bx("Trim", c - 0.08, 0.55, z0, 0.16, 0.2, zz - z0)
                    for s in (-1, 1):
                        m.beam("Trim", (c + s * 1.25, -0.1, zz - 0.2), (c, -0.1, zz + 1.6), 0.55, 0.7, (0, 1, 0))
                    m.box("Stone", c, -0.3, z0 - 0.3, 2.6, 1.2, 0.6, 0.06)
    corners(m, lx, ly, z1)
    # contreforts
    for sx in (-1, 1):
        for y in (-ly / 2 + 4.0, -4.0, 4.0, ly / 2 - 4.0):
            x = sx * (hx + 0.9)
            for k, (w, h) in enumerate(((2.4, 5.0), (1.7, 4.0), (1.1, 3.2))):
                z = sum((5.0, 4.0, 3.2)[:k])
                m.box("Stone", x - sx * (2.4 - w) / 2, y, z + h / 2, w, 2.0, h - 0.1, 0.1)
                m.box("Snow", x - sx * (2.4 - w) / 2 + sx * 0.1, y, z + h + 0.1, w * 0.9, 2.1, 0.35, 0.12)
            m.col(x - 1.2, y - 1.0, 0, 2.4, 2.0, 12.0, "contrefort")
    H = 21.0
    with m.at(0, 0, 0, math.pi / 2):
        roof(m, 0, 0, z1, ly, lx, H, over=1.8, neige=1.1)
    # pignons de pierre a redents
    for y, s in ((-hy, -1), (hy - 1.4, 1)):
        rows = 10 if not m.lod else 4
        for k in range(rows):
            za = z1 + k * H / rows
            w = lx * (1 - (k + 0.55) / rows)
            n = max(1, int(w / 3.4))
            for j in range(n):
                xa = -w / 2 + j * w / n
                m.stone("Stone", xa + 0.06, xa + w / n - 0.06, za + 0.05, za + H / rows - 0.05, y, y + 1.4, 0.16, 0.06)
    # rosace
    cz = z1 + 7.0
    m.cylx("Glow", (0, -hy - 0.15, cz), (0, -hy - 0.05, cz), 2.6, 2.6, 16)
    for k in range(16):
        a, b = k / 16 * TAU, (k + 1) / 16 * TAU
        m.beam("Trim", (math.cos(a) * 2.9, -hy - 0.4, cz + math.sin(a) * 2.9), (math.cos(b) * 2.9, -hy - 0.4, cz + math.sin(b) * 2.9), 0.7, 0.6, (0, 1, 0))
        if k % 2 == 0:
            m.beam("Trim", (0, -hy - 0.3, cz), (math.cos(a) * 2.8, -hy - 0.3, cz + math.sin(a) * 2.8), 0.22, 0.2, (0, 1, 0))
    # clocheton sur le pignon avant
    zb = z1 + H - 2.0
    for sx in (-2.2, 2.2):
        m.box("Stone", sx, -hy + 0.7, zb + 3.6, 1.3, 1.6, 7.6, 0.1)
    m.box("Stone", 0, -hy + 0.7, zb + 7.8, 6.4, 1.9, 0.8, 0.08)
    m.box("Wood", 0, -hy + 0.7, zb + 6.6, 3.4, 0.5, 0.5)
    m.lathe("Trim", 0, -hy + 0.7, [(zb + 2.6, 1.45), (zb + 3.0, 1.25), (zb + 4.8, 0.85), (zb + 5.9, 0.65), (zb + 6.3, 0.15)], 12)
    m.pt("cloche", 0, -hy + 0.7, zb + 4.0)
    for s in (-1, 1):
        a, b = (s * 4.0, zb + 7.8), (0, zb + 12.0)
        pts = [(a[0], -hy - 0.6, a[1]), (b[0], -hy - 0.6, b[1]), (b[0], -hy + 2.0, b[1]), (a[0], -hy + 2.0, a[1])]
        m.hexa("Trim", pts, [(p[0], p[1], p[2] + 0.45) for p in pts])
        m.pad("Snow", lambda u, v, a=a, b=b: (a[0] + (b[0] - a[0]) * v, -hy - 0.7 + 2.8 * u, a[1] + (b[1] - a[1]) * v + 0.45), 3, 4, 0.8, 0.3)
    m.lathe("Trim", 0, -hy + 0.7, [(zb + 12.0, 0.35), (zb + 13.0, 0.55), (zb + 15.0, 0)], 6)
    # interieur : bancs, autel, cierges
    plank_floor(m, -hx + 0.6, hx - 0.6, -hy + 0.6, hy - 0.6, FLOOR, w=2.8, k="Stone")
    for i in range(5):
        y = -hy + 7.0 + i * 4.4
        for x in (-6.2, 6.2):
            bench(m, x, y, FLOOR, 7.4, 0, dossier=False)
    m.box("Accent", 0, -2.0, FLOOR + 0.06, 3.6, 26.0, 0.08)
    for i, (w, h) in enumerate(((12.0, 0.5), (9.0, 1.0))):
        m.box("Stone", 0, hy - 4.6 + i * 0.6, FLOOR + h / 2, w, 6.0 - i * 1.5, h, 0.08)
    m.box("Stone", 0, hy - 3.4, FLOOR + 2.4, 6.0, 2.4, 2.8, 0.1)
    m.box("Snow", 0, hy - 3.4, FLOOR + 3.9, 6.6, 2.8, 0.3, 0.04)
    m.box("Accent", 0, hy - 4.7, FLOOR + 2.8, 2.4, 0.15, 2.0)
    m.col(-3.0, hy - 4.6, FLOOR, 6.0, 2.4, 4.0, "autel")
    m.pt("autel", 0, hy - 7.0, FLOOR)
    for i in range(11):
        x = -2.8 + i * 0.56
        h = m.rng.uniform(0.5, 1.6)
        m.lathe("Snow", x, hy - 3.6 + (i % 2) * 0.6, [(FLOOR + 4.05, 0.18), (FLOOR + 4.05 + h, 0.16)], 6)
        m.flame(x, hy - 3.6 + (i % 2) * 0.6, FLOOR + 4.05 + h, 0.55, 0.3, 1)
    for x in (-7.5, 7.5):
        m.lathe("Trim", x, hy - 4.0, [(FLOOR, 0.9), (FLOOR + 0.4, 0.25), (FLOOR + 4.4, 0.2), (FLOOR + 4.9, 0.8)], 8)
        m.flame(x, hy - 4.0, FLOOR + 4.9, 1.2, 0.6, 3)
        m.pt("lumiere", x, hy - 4.0, FLOOR + 5.6)
        m.col(x - 0.8, hy - 4.8, FLOOR, 1.6, 1.6, 5.0, "torchere")
    # soleil des Veilleurs au chevet
    cz = 10.5
    m.cylx("Accent", (0, hy - 1.75, cz), (0, hy - 1.95, cz), 1.6, 1.6, 14)
    for k in range(12):
        a = k / 12 * TAU
        m.beam("Accent", (math.cos(a) * 1.9, hy - 1.85, cz + math.sin(a) * 1.9), (math.cos(a) * 3.3, hy - 1.85, cz + math.sin(a) * 3.3), 0.3, 0.2, (0, 1, 0))
    for y in (-8.0, 4.0):
        m.box("Wood", 0, y, z1 + 0.2, lx - 1.6, 0.9, 1.0, 0.08)
        lantern(m, 0, y, 9.6, 4.0)


reg("montee_chapelle_col", "montee", chapelle,
    "Chapelle de col, visitable : toit tres pentu, pignons de pierre, contreforts, rosace, clocheton, vitraux, autel aux cierges.",
    pal(Stone=(104, 100, 108), Accent=(188, 150, 80)), visit=True, budget=45000, typ="batiment_unique")


# ----------------------------------------------------------------------------- escaliers tailles
SW = 10.0
RISE, RUN, NS = 0.9, 1.4, 10


def _poteau(m, x, y, z, h=4.6):
    m.box("Wood", x, y, z + h / 2 - 0.3, 0.6, 0.6, h + 0.6, 0.07)
    m.box("Trim", x, y, z + h - 0.7, 0.8, 0.8, 0.25)
    m.pad("Snow", lambda u, v: (x - 0.45 + 0.9 * u, y - 0.45 + 0.9 * v, z + h), 2, 2, 0.4, 0.3)


def _corde(m, a, b, k="Accent"):
    n = 5
    pts = []
    for i in range(n + 1):
        t = i / n
        pts.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t - math.sin(math.pi * t) * 0.8))
    for p, q in zip(pts, pts[1:]):
        m.cylx("Trim", p, q, 0.12, n=5, caps=False)
    if not m.lod:
        for i in (1, 3):
            p = pts[i]
            m.box(k, p[0], p[1], p[2] - 0.75, 0.55, 0.12, 1.3, 0.02)


def _rochers(m, x, y, z, s):
    r = m.rng.uniform
    m.rock("Stone", x, y, z - s * 0.5, s, s * r(0.9, 1.4), s * r(1.2, 1.9))
    m.pad("Snow", lambda u, v: (x - s * 0.55 + s * 1.1 * u, y - s * 0.55 + s * 1.1 * v, z - s * 0.5 + s * 1.25), 3, 3, 0.5, 0.5)


def volee(m):
    """Dix marches de 0,9 x 1,4 montant vers +Y, de y = -7 a y = 7."""
    y0 = -NS * RUN / 2
    for i in range(NS):
        y, z = y0 + i * RUN, (i + 1) * RISE
        x = -SW / 2
        while x < SW / 2 - 0.1:
            w = m.rng.uniform(2.4, 4.4)
            if SW / 2 - x - w < 1.4:
                w = SW / 2 - x
            dz = m.rng.uniform(-0.06, 0.03)
            m.box("Stone", x + w / 2, y + RUN / 2 + m.rng.uniform(-0.05, 0.05), z - 0.55 + dz, w - 0.08, RUN + 0.1, 1.1, 0.07)
            x += w
        m.box("Stone", 0, y + RUN / 2, max(0.1, z - 1.1) / 2, SW - 0.6, RUN, max(0.1, z - 1.1), 0.02)
        if not m.lod:
            for s in (-1, 1):
                if m.rng.random() < 0.8:
                    m.pad("Snow", lambda u, v: (s * (SW / 2 - 0.1) - s * (0.2 + m.rng.random() * 0.05 + 1.5 * u), y + 0.15 + (RUN - 0.3) * v, z), 3, 2, 0.32, 0.6)
    m.ramp(-SW / 2, y0, 0, SW, NS * RUN, NS * RISE)
    for s in (-1, 1):
        for i in range(5):
            y = y0 + 1.4 + i * 2.9
            _rochers(m, s * (SW / 2 + m.rng.uniform(0.8, 1.5)), y, (y - y0) / RUN * RISE, m.rng.uniform(1.4, 2.0))
        ps = [(s * (SW / 2 - 0.35), y0 + i * RUN * 4.5 + 0.7, int(i * 4.5 + 1) * RISE) for i in range(3)]
        for p in ps:
            _poteau(m, *p)
            m.col(p[0] - 0.3, p[1] - 0.3, p[2], 0.6, 0.6, 4.6, "poteau")
        for a, b in zip(ps, ps[1:]):
            _corde(m, (a[0], a[1], a[2] + 3.9), (b[0], b[1], b[2] + 3.9))


def palier(m):
    """Palier 14 x 14 au sol (z = 1 marche), banc de pierre et cairn."""
    plank_floor(m, -7, 7, -7, 7, RISE, th=RISE, w=3.2, k="Stone", collide=True)
    for s in (-1, 1):
        for i in range(3):
            _rochers(m, s * m.rng.uniform(7.6, 8.4), -4.5 + i * 4.5, 0.4, m.rng.uniform(1.4, 2.2))
    z = RISE
    for i, r in enumerate((1.6, 1.3, 1.05, 0.8, 0.55)):
        m.rock("Stone", 4.6, 4.6, z, r, r, r * 0.9, 7, 2)
        z += r * 0.75
    m.pad("Snow", lambda u, v: (4.0 + 1.2 * u, 4.0 + 1.2 * v, z + 0.1), 3, 3, 0.35, 0.3)
    m.col(3.0, 3.0, RISE, 3.2, 3.2, 4.0, "cairn")
    m.box("Stone", -4.8, 1.0, RISE + 1.5, 1.8, 6.0, 0.6, 0.12)
    for y in (-1.2, 3.2):
        m.box("Stone", -4.8, y, RISE + 0.6, 1.4, 1.0, 1.4, 0.12)
    m.col(-5.7, -2.0, RISE, 1.8, 6.0, 1.8, "banc")
    _poteau(m, 6.2, -6.2, RISE, 6.5)
    lantern(m, 6.2, -7.0, RISE + 3.6)
    m.box("Wood", 6.2, -6.6, RISE + 5.3, 0.25, 1.0, 0.25)
    m.pt("repos", -2.5, 1.0, RISE)


def virage(m):
    """Quart de tour : arrive par -Y, repart vers +X, trois marches en eventail."""
    plank_floor(m, -SW / 2, SW / 2, -7, -1.0, RISE, th=RISE, w=2.0, k="Stone")
    cx, cy = SW / 2, -1.0
    for i in range(3):
        a0, a1 = math.pi - i * math.pi / 6, math.pi - (i + 1) * math.pi / 6
        z = RISE * (2 + i)
        pts = [(cx, cy), (cx + math.cos(a1) * SW, cy + math.sin(a1) * SW), (cx + math.cos((a0 + a1) / 2) * SW * 1.04, cy + math.sin((a0 + a1) / 2) * SW * 1.04),
               (cx + math.cos(a0) * SW, cy + math.sin(a0) * SW)]
        m.prism_z("Stone", z - 1.4, z, pts)
        m.prism_z("Stone", 0, z - 1.4, [(p[0], p[1]) for p in pts])
        mid = (a0 + a1) / 2
        with m.at(cx, cy, 0, mid):
            m.col(1.0, -SW * 0.22, 0, SW - 1.5, SW * 0.44, z, "plancher")
        _rochers(m, cx + math.cos(mid) * (SW + 1.6), cy + math.sin(mid) * (SW + 1.6), z, 1.9)
    ps = [(cx + math.cos(a) * (SW - 0.4), cy + math.sin(a) * (SW - 0.4), z) for a, z in ((math.pi, RISE * 2), (math.pi * 0.72, RISE * 3), (math.pi * 0.52, RISE * 4))]
    for p in ps:
        _poteau(m, *p)
    for a, b in zip(ps, ps[1:]):
        _corde(m, (a[0], a[1], a[2] + 3.9), (b[0], b[1], b[2] + 3.9))
    lantern(m, cx - 0.6, cy - 0.6, RISE * 4 + 1.0)
    _poteau(m, cx - 0.6, cy - 0.6, RISE * 4 - 3.0, 4.0)


ENOTE = "Module d'escalier taille de la Montee des Pelerins (largeur 10)."
reg("montee_escalier_volee", "montee", volee, ENOTE + " Volee droite : +9 de haut sur 14 vers +Y.", pal(Stone=(112, 110, 122)), typ="module", visit=False)
reg("montee_escalier_palier", "montee", palier, ENOTE + " Palier 14 x 14 avec banc, cairn et lanterne.", pal(Stone=(112, 110, 122)), typ="module")
reg("montee_escalier_virage", "montee", virage, ENOTE + " Quart de tour a marches en eventail (+3,6).", pal(Stone=(112, 110, 122)), typ="module")


# ----------------------------------------------------------------------------- les chaussures


def _soulier(m, x, y, z, s, cuir, yaw, lacet=True, revers=True):
    """Une bottine : semelle, empeigne en tranches arrondies, tige, revers de fourrure, lacets. s = longueur."""
    with m.at(x, y, z, yaw):
        w = s * 0.42
        prof = [(-0.5, 0.36, 0.34), (-0.36, 0.48, 0.40), (-0.1, 0.44, 0.34), (0.14, 0.5, 0.29), (0.34, 0.48, 0.22), (0.46, 0.36, 0.16), (0.52, 0.14, 0.10)]
        bm = m.P(cuir).bm
        rings = []
        n = 9
        for fy, fw, fh in prof:
            ring = []
            for i in range(n):
                a = math.pi * i / (n - 1)
                ring.append(m._v(bm, (math.cos(a) * w * fw, fy * s, s * 0.08 + math.sin(a) ** 0.7 * s * fh)))
            rings.append(ring)
        for a, b in zip(rings, rings[1:]):
            for i in range(n - 1):
                bm.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
            bm.faces.new((a[n - 1], a[0], b[0], b[n - 1]))
        bm.faces.new(rings[0])
        bm.faces.new(rings[-1][::-1])
        m.prism_z("Trim", 0, s * 0.09, [(math.cos(a) * w * 0.53 * (1.0 if math.sin(a) > 0 else 0.92), math.sin(a) * s * 0.55) for a in (i / 10 * TAU for i in range(10))])
        cy = -s * 0.26
        m.lathe(cuir, 0, cy, [(s * 0.28, w * 0.40), (s * 0.55, w * 0.42), (s * 0.74, w * 0.48)], 10)
        m.lathe("Trim", 0, cy, [(s * 0.735, w * 0.36), (s * 0.75, w * 0.36)], 10)
        m.lathe("Trim", 0, cy, [(s * 0.44, w * 0.2), (s * 0.66, w * 0.3)], 8)
        if revers:
            m.torus("Snow", 0, cy, [(s * 0.69, w * 0.50), (s * 0.73, w * 0.62), (s * 0.8, w * 0.56), (s * 0.81, w * 0.38), (s * 0.7, w * 0.34)], 10, wob=0.05)
        if lacet and not m.lod:
            for i in range(3):
                fy, fz = -0.04 + i * 0.1, 0.43 - i * 0.04
                for d in (-1, 1):
                    m.beam("Snow", (-w * 0.2 * d, fy * s, fz * s - s * 0.01), (w * 0.2 * d, (fy + 0.08) * s, (fz - 0.04) * s), s * 0.025)
            for d in (-1, 1):
                m.beam("Snow", (0, -0.07 * s, 0.46 * s), (d * w * 0.55, 0.06 * s, 0.36 * s), s * 0.025)


def chaussures(m, tailles, L_):
    """Paires rangees sur une bordure de dalles, pointes vers le chemin (-Y)."""
    x = -L_ / 2
    while x < L_ / 2 - 0.1:
        w = min(L_ / 2 - x, m.rng.uniform(2.0, 3.4))
        m.stone("Stone", x + 0.04, x + w - 0.04, 0.0, 0.55, -1.3, 1.3, 0.12, 0.07)
        x += w
    total = sum(s * 1.5 for s in tailles)
    x = -total / 2
    for i, s in enumerate(tailles):
        x += s * 0.75
        cuir = ("Wood", "Trim", "Wood", "Accent")[i % 4]
        for d in (-1, 1):
            _soulier(m, x + d * s * 0.23, m.rng.uniform(-0.1, 0.1), 0.55, s, cuir, math.pi + m.rng.uniform(-0.07, 0.07), revers=i % 3 != 1)
        x += s * 0.75
    if not m.lod:
        for i in range(8):
            px = m.rng.uniform(-L_ / 2 + 0.5, L_ / 2 - 0.5)
            m.pad("Snow", lambda u, v: (px - 0.5 + u, 0.75 + 0.6 * v, 0.55), 2, 2, 0.22, 0.6)
    m.drift(-L_ / 2 - 0.5, L_ / 2 + 0.5, 1.2, 2.6, 0.8)
    m.pt("examiner", 0, -2.0, 0, "chaussures")
    m.col(-L_ / 2, -1.3, 0, L_, 2.6, 0.55, "plancher")


CNOTE = "Chaussures bien rangees au bord de la Montee, de plus en plus petites."
CPAL = pal(Wood=(112, 74, 46), Trim=(44, 36, 36), Accent=(160, 56, 50), Stone=(112, 110, 122))
reg("montee_chaussures_adultes", "montee", lambda m: chaussures(m, [2.0, 1.95, 1.85, 1.75, 1.7, 1.6], 17.5), CNOTE + " Rang 1 : adultes.", CPAL, typ="objet")
reg("montee_chaussures_jeunes", "montee", lambda m: chaussures(m, [1.55, 1.45, 1.35, 1.25, 1.15, 1.05], 12.5), CNOTE + " Rang 2 : les jeunes.", CPAL, typ="objet")
reg("montee_chaussures_enfants", "montee", lambda m: chaussures(m, [0.95, 0.85, 0.75, 0.66, 0.58, 0.5], 7.5), CNOTE + " Rang 3 : les enfants.", CPAL, typ="objet")


# ----------------------------------------------------------------------------- mats a cloches


def _cloche(m, x, y, z, r, corde=1.0):
    m.cylx("Trim", (x, y, z), (x, y, z - corde), 0.08, n=4)
    z -= corde
    # cloche epaisse : paroi interieure, levre, paroi exterieure
    m.lathe("Accent", x, y, [(z - r * 0.4, 0), (z - r * 0.7, r * 0.42), (z - r * 1.55, r * 0.82), (z - r * 1.55, r),
                             (z - r * 1.35, r * 0.88), (z - r * 0.55, r * 0.64), (z - r * 0.15, r * 0.45), (z, 0)], 10)
    m.torus("Trim", x, y, [(z - r * 1.62, r * 0.9), (z - r * 1.62, r * 1.08), (z - r * 1.44, r * 1.02), (z - r * 1.48, r * 0.9)], 10)
    m.cylx("Trim", (x, y, z - r * 0.7), (x, y, z - r * 1.95), 0.06, n=4)
    m.box("Trim", x, y, z - r * 1.98, r * 0.3, r * 0.3, r * 0.3)
    m.pt("cloche", x, y, z - r)


def mat(m, h, bras, cloches, fanions=True):
    """bras = [(hauteur, demi-largeur)] ; cloches = rayon."""
    z = 0.0
    for i, r in enumerate((2.6, 2.1, 1.7)):
        for k in range(int(6 - i)):
            a = k / (6 - i) * TAU + i
            m.rock("Stone", math.cos(a) * r * 0.62, math.sin(a) * r * 0.62, z, r * 0.55, r * 0.55, 1.1, 6, 2)
        z += 0.8
    m.lathe("Wood", 0, 0, [(0, 0.75), (h * 0.5, 0.6), (h, 0.38)], 9, wob=0.05)
    for k in (0.2, 0.55, 0.85):
        m.lathe("Trim", 0, 0, [(h * k, 0.82 - 0.4 * k), (h * k + 0.45, 0.8 - 0.4 * k)], 9)
    for j, (zz, demi) in enumerate(bras):
        with m.at(0, 0, 0, j * 0.9):
            m.box("Wood", 0, 0, zz, demi * 2, 0.55, 0.6, 0.06)
            for s in (-1, 1):
                m.beam("Wood", (s * demi * 0.55, 0, zz - 0.2), (s * 0.3, 0, zz - demi * 0.6), 0.3)
                _cloche(m, s * (demi - 0.35), 0, zz - 0.3, cloches, 0.6)
                if demi > 3.0:
                    _cloche(m, s * demi * 0.5, 0, zz - 0.3, cloches * 0.7, 1.1)
                m.lathe("Wood", s * demi, 0, [(zz + 0.3, 0.2), (zz + 0.8, 0.34), (zz + 1.3, 0)], 6)
            m.pad("Snow", lambda u, v, zz=zz, demi=demi: (-demi + 2 * demi * u, -0.34 + 0.68 * v, zz + 0.3), int(demi), 1, 0.35, 0.5)
    m.lathe("Trim", 0, 0, [(h, 0.55), (h + 0.5, 0.2), (h + 1.3, 0.6), (h + 2.6, 0)], 8)
    if fanions:
        ztop = bras[0][0]
        for a in (0.5, 2.6, 4.4):
            end = (math.cos(a) * 7.0, math.sin(a) * 7.0, 0.3)
            m.cylx("Trim", (0, 0, ztop), end, 0.07, n=4, caps=False)
            n = 9 if not m.lod else 4
            for i in range(1, n):
                t = i / n
                p = (end[0] * t, end[1] * t, ztop + (end[2] - ztop) * t)
                with m.at(p[0], p[1], p[2], a):
                    k = ("Accent", "Snow", "Trim")[i % 3]
                    m.hexa(k, [(-0.4, -0.05, -1.5), (0.35, -0.05, -1.3), (0.35, 0.05, -1.3), (-0.4, 0.05, -1.5)],
                           [(-0.4, -0.05, -0.1), (0.35, -0.05, -0.1), (0.35, 0.05, -0.1), (-0.4, 0.05, -0.1)])
            m.box("Wood", end[0], end[1], 0.5, 0.4, 0.4, 1.2, 0.08)
    m.col(-2.4, -2.4, 0, 4.8, 4.8, 3.0, "socle")


MPAL = pal(Accent=(206, 158, 68), Stone=(112, 110, 122))
MNOTE = "Mat a cloches de la Montee : fanions, cloches de laiton (points `cloche` pour le son)."
reg("montee_mat_cloches_a", "montee", lambda m: mat(m, 22.0, [(18.5, 4.5), (14.0, 3.2)], 0.9), MNOTE + " Grand, deux vergues.", MPAL, typ="objet")
reg("montee_mat_cloches_b", "montee", lambda m: mat(m, 16.0, [(13.0, 3.6)], 1.1), MNOTE + " Moyen, une vergue.", MPAL, typ="objet")
reg("montee_mat_cloches_c", "montee", lambda m: mat(m, 11.0, [(9.0, 2.2), (6.8, 1.6)], 0.55, fanions=False), MNOTE + " Petit, sans fanions.", MPAL, typ="objet")
