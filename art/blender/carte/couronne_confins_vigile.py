"""Lot 1 : Vigile-sur-Neige. 7 maisons (2 meublees), maison de soins de Lunne, poste des Veilleurs,
galerie couverte en modules, bains de vapeur."""
import math

from couronne_confins_lib import (TAU, pal, reg, wall, window, door, gable, roof, chimney, plank_floor, table,
                                  bench, stool, bed, chest, shelf, hearth, rug, lantern, banner, herbs, woodpile,
                                  barrel, crate, hip_roof, dormer)

T = 1.2
FLOOR = 0.6


def corners(m, lx, ly, z1):
    """Chaines d'angle : gros blocs alternes."""
    for sx in (-1, 1):
        for sy in (-1, 1):
            z, i = 0.0, 0
            while z < z1 - 0.3:
                h = min(1.75 if not m.lod else 7.0, z1 - z)
                a, b = (2.3, 1.5) if i % 2 else (1.5, 2.3)
                x, y = sx * lx / 2, sy * ly / 2
                m.box("Stone", x - sx * (a / 2 - 0.28), y - sy * (b / 2 - 0.28), z + h / 2, a, b, h - 0.1, 0.07)
                z += h
                i += 1


def ceiling(m, lx, ly, z=14.0):
    """Poutres apparentes et plancher haut."""
    x = -lx / 2 + 3.5
    while x < lx / 2 - 2:
        m.box("Wood", x, 0, z - 0.45, 0.9, ly - T, 0.9, 0.06)
        x += 6.0
    plank_floor(m, -lx / 2 + 0.3, lx / 2 - 0.3, -ly / 2 + 0.3, ly / 2 - 0.3, z + 0.3, th=0.3, w=2.6, collide=False)


def house(m, lx, ly, etages=1, ridge="x", H=None, visit=False, chimneys=((0.3, 0.2),), porche=False,
          balcon=False, appentis=False, tas=True, door_x=0.0, accent="Accent", croupe=False, lucarnes=(),
          over=0.7, haut="rondins", peint=False, porte=True, neige_sol=True):
    z1 = 14.0
    ztop = z1 + (11.0 if etages == 2 else 0.0)
    hx, hy = lx / 2, ly / 2
    du = hx + door_x
    front = [(du - 2.7, du + 2.7, FLOOR, FLOOR + 8.5)] if porte else []
    wins_front = [u for u in (lx * 0.17, lx * 0.83) if not porte or abs(u - du) > 5.0]
    front += [(u - 1.7, u + 1.7, 4.0, 8.6) for u in wins_front]
    side = [(ly / 2 - 1.7, ly / 2 + 1.7, 4.0, 8.6)]
    back = [(lx * 0.18 - 1.5, lx * 0.18 + 1.5, 4.5, 8.5)]
    walls = [((-hx, -hy), (hx, -hy), front, wins_front), ((hx, -hy), (hx, hy), side, [ly / 2]),
             ((hx, hy), (-hx, hy), back, [lx * 0.18]), ((-hx, hy), (-hx, -hy), side, [ly / 2])]
    for i, (p0, p1, holes, wins) in enumerate(walls):
        (x, y, yaw), _ = wall(m, p0, p1, 0, z1, holes, "pierre", inner=visit, T=T)
        with m.at(x, y, 0, yaw):
            for u in wins:
                h = 4.6 if i != 2 else 4.0
                window(m, u, 4.0 if i != 2 else 4.5, 3.4 if i != 2 else 3.0, h, T, volets=i != 2, accent=accent)
            if i == 0 and porte:
                door(m, du, FLOOR, 5.4, 8.5, T, ouverte=visit, accent=accent)
                m.door_at(du, T / 2, FLOOR, 5.4, 8.5)
                lantern(m, du + 3.9, -0.9, 7.2)
                m.box("Trim", du + 3.9, -0.45, 8.9, 0.2, 1.1, 0.2)
                if neige_sol:
                    m.drift(0.2, du - 4.5, -2.4, -0.2, 1.3)
                    if du + 5 < lx - 1:
                        m.drift(du + 4.8, lx - 0.2, -2.0, -0.2, 1.1)
            elif neige_sol:
                m.drift(0.5, p_len(p0, p1) - 0.5, -2.2, -0.15, m.rng.uniform(1.0, 1.8))
    corners(m, lx, ly, z1)
    ex = over if etages == 2 else 0.0
    if etages == 2:
        ux, uy = hx + over, hy + over
        x = -hx + 1.2
        while x < hx - 0.6:
            for s in (-1, 1):
                m.box("Wood", x, s * (hy + over / 2), z1 - 0.1, 0.7, over + 0.9, 0.8, 0.05)
                if over > 1.2:
                    m.beam("Wood", (x, s * (hy + 0.1), z1 - 3.2), (x, s * (hy + over - 0.3), z1 - 0.3), 0.55)
            x += 3.2
        up = [((-ux, -uy), (ux, -uy), [2 * ux * 0.27, 2 * ux * 0.73]), ((ux, -uy), (ux, uy), [uy]),
              ((ux, uy), (-ux, uy), [ux]), ((-ux, uy), (-ux, -uy), [uy])]
        for i, (p0, p1, wins) in enumerate(up):
            holes = [(u - 1.6, u + 1.6, z1 + 3.4, z1 + 7.6) for u in wins]
            (x, y, yaw), L_ = wall(m, p0, p1, z1 + 0.3, ztop, holes, haut, inner=False, T=T, collide=True)
            with m.at(x, y, 0, yaw):
                for u in wins:
                    window(m, u, z1 + 3.4, 3.2, 4.2, T, volets=True, accent=accent)
                m.box("Wood", L_ / 2, 0.1, z1 + 0.45, L_ + 1.2, 1.0, 0.8, 0.05)
                if haut == "planches":  # colombage : poteaux et decharges
                    m.box("Wood", L_ / 2, -0.2, ztop - 0.4, L_ + 0.6, 0.6, 0.8, 0.04)
                    edges = [0.4] + [v for u in wins for v in (u - 2.6, u + 2.6)] + [L_ - 0.4]
                    for v in edges:
                        m.box("Wood", v, -0.22, (z1 + ztop) / 2, 0.6, 0.5, ztop - z1, 0.04)
                    for a_, b_ in zip(edges[::2], edges[1::2]):
                        m.beam("Wood", (a_, -0.2, z1 + 1.0), (b_, -0.2, ztop - 1.0), 0.45, 0.3, (0, 1, 0))
    ridge_x = ridge == "x"
    half = (hy + ex) if ridge_x else (hx + ex)
    H = H or half * 1.42
    # cheminees d'abord : la neige fond autour d'elles
    chem = []
    for fx, fy in chimneys:
        x, y = fx * hx, fy * hy
        d = abs(y) if ridge_x else abs(x)
        if croupe:
            d = max(abs(y), abs(x) - (lx - ly) / 2)
        zroof = ztop + H * max(0.0, 1 - d / half)
        chem.append((x, y, zroof))

    def melt(yaw90):
        m.melt = [((y, -x, 2.8) if yaw90 else (x, y, 2.8)) for x, y, _ in chem]
    if croupe:
        melt(False)
        hip_roof(m, 0, 0, ztop, lx + ex * 2, ly + ex * 2, H, over=1.9)
    elif ridge_x:
        melt(False)
        roof(m, 0, 0, ztop, lx + ex * 2, ly + ex * 2, H, over=1.9)
        gable(m, (hx + ex, -hy - ex), (hx + ex, hy + ex), ztop, H)
        gable(m, (-hx - ex, hy + ex), (-hx - ex, -hy - ex), ztop, H)
    else:
        melt(True)
        with m.at(0, 0, 0, math.pi / 2):
            roof(m, 0, 0, ztop, ly + ex * 2, lx + ex * 2, H, over=1.9)
        gable(m, (-hx - ex, -hy - ex), (hx + ex, -hy - ex), ztop, H)
        gable(m, (hx + ex, hy + ex), (-hx - ex, hy + ex), ztop, H)
        if peint:
            painted_gable(m, lx + 2 * ex, -hy - ex, ztop, H, accent)
    m.melt = []
    for x, y, zroof in chem:
        chimney(m, x, y, (z1 + 0.5) if visit else zroof - 3.5, max(zroof + 4.5, ztop + H * 0.9), 2.8)
    for x in lucarnes:
        dormer(m, x, -(hy + ex) * 0.72, ztop, H, hy + ex, ztop, accent=accent)
    if porche:
        zp = 10.4
        for s in (-1, 1):
            px = door_x + s * 4.6
            m.box("Stone", px, -hy - 4.2, 0.45, 1.2, 1.2, 0.9, 0.1)
            m.box("Wood", px, -hy - 4.2, zp / 2 + 0.4, 0.75, 0.75, zp - 0.6, 0.05)
            m.beam("Wood", (px, -hy - 4.2, zp - 2.4), (px - s * 1.9, -hy - 4.2, zp - 0.2), 0.45)
            m.col(px - 0.5, -hy - 4.7, 0, 1.0, 1.0, zp, "poteau")
        m.beam("Wood", (door_x - 5.4, -hy - 4.2, zp), (door_x + 5.4, -hy - 4.2, zp), 0.7, 0.8)
        m.hexa("Trim", [(door_x - 5.6, -hy - 5.4, zp + 0.1), (door_x + 5.6, -hy - 5.4, zp + 0.1), (door_x + 5.6, -hy, zp + 2.6), (door_x - 5.6, -hy, zp + 2.6)],
               [(door_x - 5.6, -hy - 5.4, zp + 0.55), (door_x + 5.6, -hy - 5.4, zp + 0.55), (door_x + 5.6, -hy, zp + 3.05), (door_x - 5.6, -hy, zp + 3.05)])
        m.pad("Snow", lambda u, v: (door_x - 5.6 + 11.2 * u, -hy - 5.4 + 5.3 * v, zp + 0.55 + 2.45 * v), 6, 3, 1.1, 0.3)
        m.icicles(door_x - 5.4, door_x + 5.4, -hy - 5.3, zp + 0.1, 0.9, 1.4)
    if balcon:
        y = -hy - ex
        zb = z1 + 0.6
        plank_floor(m, -hx * 0.75, hx * 0.75, y - 3.0, y, zb + 0.4, th=0.4, w=1.4, collide=False)
        x = -hx * 0.75
        while x <= hx * 0.75 + 0.1:
            m.box("Wood", x, y - 2.75, zb + 1.9, 0.35, 0.35, 3.0, 0.03)
            if not m.lod and x < hx * 0.75 - 1:
                m.beam("Wood", (x + 0.2, y - 2.75, zb + 0.9), (x + 1.8, y - 2.75, zb + 2.9), 0.2)
                m.beam("Wood", (x + 1.8, y - 2.75, zb + 0.9), (x + 0.2, y - 2.75, zb + 2.9), 0.2)
            x += 2.0
        m.box("Wood", 0, y - 2.75, zb + 3.5, hx * 1.5 + 0.5, 0.6, 0.4, 0.03)
        m.pad("Snow", lambda u, v: (-hx * 0.75 + hx * 1.5 * u, y - 3.15 + 0.8 * v, zb + 3.7), int(hx), 2, 0.5, 0.4)
        for s in (-1, 0, 1):
            m.beam("Wood", (s * hx * 0.6, -hy - 0.2, z1 - 3.0), (s * hx * 0.6, y - 2.4, zb), 0.5)
    if appentis:
        x0 = hx + 0.2
        for y in (-hy + 1.0, hy - 1.0):
            m.box("Wood", x0 + 6.5, y, 3.8, 0.7, 0.7, 7.6, 0.05)
        m.beam("Wood", (x0 + 6.5, -hy, 7.6), (x0 + 6.5, hy, 7.6), 0.6)
        with m.at(x0, 0, 0, math.pi / 2):
            m.hexa("Trim", [(-hy - 0.5, -7.6, 7.8), (hy + 0.5, -7.6, 7.8), (hy + 0.5, 0, 11.2), (-hy - 0.5, 0, 11.2)],
                   [(-hy - 0.5, -7.6, 8.2), (hy + 0.5, -7.6, 8.2), (hy + 0.5, 0, 11.6), (-hy - 0.5, 0, 11.6)])
            m.pad("Snow", lambda u, v: (-hy - 0.5 + (ly + 1.0) * u, -7.6 + 7.4 * v, 8.2 + 3.3 * v), 8, 4, 1.1, 0.35)
            m.icicles(-hy, hy, -7.5, 7.8, 0.9, 1.6)
        woodpile(m, x0 + 3.2, 0, 0, ly - 4.0, 5, math.pi / 2, neige=False)
    elif tas:
        woodpile(m, -hx - 2.0, hy * 0.25, 0, min(8.0, ly - 5), 4, math.pi / 2)
    if not m.lod and tas:
        bx_ = hx + 1.6 if not appentis else -hx - 1.6
        barrel(m, bx_, -hy + 1.8, 0, 1.2, 2.6)
        m.pad("Snow", lambda u, v: (bx_ - 1.0 + 2.0 * u, -hy + 0.8 + 2.0 * v, 2.6), 3, 3, 0.45, 0.3)
    if visit:
        plank_floor(m, -hx + 0.4, hx - 0.4, -hy + 0.4, hy - 0.4, FLOOR)
        ceiling(m, lx, ly, z1)


def painted_gable(m, lx, yf, z0, H, accent="Accent"):
    """Decor peint sur le pignon avant : bandes de couleur, rosace, chevrons blancs."""
    y = yf - 0.22
    for s in (-1, 1):
        a, b = (s * (lx / 2 - 1.4), y, z0 + 1.0), (0, y, z0 + H - 2.4)
        m.beam(accent, a, b, 1.2, 0.18, (0, 1, 0))
        n = int(H / 2.0)
        for i in range(n):
            t = (i + 0.5) / n
            m.diamond("Snow", a[0] * (1 - t), y - 0.1, a[2] + (b[2] - a[2]) * t, 0.34, 0.45, 0.08)
    m.bx(accent, -lx / 2 + 0.6, y - 0.12, z0 + 0.6, lx - 1.2, 0.14, 0.9)
    x = -lx / 2 + 1.4
    while x < lx / 2 - 1.0:
        m.diamond("Snow", x, y - 0.14, z0 + 1.05, 0.4, 0.42, 0.08)
        x += 1.5
    cz = z0 + H * 0.34
    for i in range(12):
        a0 = i / 12 * TAU
        m.beam(accent if i % 2 else "Snow", (math.cos(a0) * 1.7, y - 0.12, cz + math.sin(a0) * 1.7),
               (math.cos(a0) * 3.1, y - 0.12, cz + math.sin(a0) * 3.1), 0.7, 0.14, (0, 1, 0))


def turret(m, x, y, r, zt, accent="Accent"):
    """Tourelle d'angle ronde : assises de pierre, fenetres, toit en cone enneige."""
    n = 12
    z = 0.0
    k = 0
    while z < zt - 0.1:
        h = min(1.75 if not m.lod else 7.0, zt - z)
        for i in range(n):
            a = (i + 0.5 * (k % 2)) / n * TAU
            with m.at(x, y, 0, a + math.pi / 2):
                w = r * math.tan(math.pi / n)
                m.stone("Stone", -w + 0.05, w - 0.05, z + 0.05, z + h - 0.05, -r - 0.1, -r + 0.7, 0.14, 0.05)
        z += h
        k += 1
    m.lathe("Stone", x, y, [(0, r - 0.55), (zt, r - 0.55)], n)
    m.lathe("Wood", x, y, [(zt - 0.2, r + 0.2), (zt + 0.5, r + 0.9), (zt + 1.0, r + 0.9)], n)
    for wz in (5.0, 17.0, zt - 6.0):
        for a in (-math.pi / 2 - 0.3, -0.1):
            with m.at(x + math.cos(a) * r, y + math.sin(a) * r, 0, a + math.pi / 2):
                window(m, 0, wz, 1.8, 3.4, 0.6, volets=False, givre=True, accent=accent)
    H = r * 2.6
    m.lathe("Trim", x, y, [(zt + 0.9, r + 1.6), (zt + 1.5, r + 1.3), (zt + H, 0.25)], n)
    m.lathe("Snow", x, y, [(zt + 2.3, r + 1.25), (zt + 2.75, r + 1.55), (zt + 3.6, r + 1.05), (zt + H * 0.6, r * 0.66),
                           (zt + H - 0.8, 0.75), (zt + H + 0.3, 0.2)], n + 4, wob=0.05)
    m.lathe("Wood", x, y, [(zt + H, 0.3), (zt + H + 1.2, 0.5), (zt + H + 1.8, 0.15), (zt + H + 3.6, 0)], 6)
    for i in range(n):
        a = i / n * TAU
        m.icicle(x + math.cos(a) * (r + 1.45), y + math.sin(a) * (r + 1.45), zt + 0.9, m.rng.uniform(0.5, 1.6))
    m.col(x - r * 0.9, y - r * 0.9, 0, r * 1.8, r * 1.8, zt, "tourelle")


def cellar_house(m, lx, ly, sub=8.5, accent="Accent", **kw):
    """Maison haut perchee sur ses caves : soubassement vouté, escalier exterieur et palier devant la porte."""
    hx, hy = lx / 2, ly / 2
    door_x = kw.get("door_x", 0.0)
    for p0, p1, holes in (((-hx - 0.5, -hy - 0.5), (hx + 0.5, -hy - 0.5), [(lx * 0.62, lx * 0.62 + 5.0, 0, 6.0)]),
                          ((hx + 0.5, -hy - 0.5), (hx + 0.5, hy + 0.5), [(ly / 2 - 1.0, ly / 2 + 1.0, 3.0, 5.2)]),
                          ((hx + 0.5, hy + 0.5), (-hx - 0.5, hy + 0.5), []), ((-hx - 0.5, hy + 0.5), (-hx - 0.5, -hy - 0.5), [])):
        (x, y, yaw), L_ = wall(m, p0, p1, 0, sub, holes, "pierre", inner=False, T=1.6)
        with m.at(x, y, 0, yaw):
            for u0, u1, z0, z1 in holes:
                c, w = (u0 + u1) / 2, (u1 - u0) / 2
                m.bx("Wood" if z0 == 0 else "Glow", u0, 0.7, z0, u1 - u0, 0.2, z1 - z0)
                for i in range(8):  # arc de claveaux
                    a0, a1 = math.pi * (1 - i / 8), math.pi * (1 - (i + 1) / 8)
                    m.beam("Trim", (c + math.cos(a0) * (w + 0.3), -0.2, z1 - w * 0.55 + math.sin(a0) * (w * 0.55 + 0.3)),
                           (c + math.cos(a1) * (w + 0.3), -0.2, z1 - w * 0.55 + math.sin(a1) * (w * 0.55 + 0.3)), 0.9, 0.9, (0, 1, 0))
            m.drift(0.4, L_ - 0.4, -2.0, -0.1, 1.2)
    with m.at(0, 0, sub):
        house(m, lx, ly, accent=accent, tas=False, neige_sol=False, **kw)
        plank_floor(m, -hx - 0.5, hx + 0.5, -hy - 0.5, -hy, 0.3, collide=False)
    # palier devant la porte et volee droite le long de la facade
    y1 = -hy - 0.5
    px0, px1 = door_x - 4.0, door_x + 4.0
    zf = sub + 0.6
    plank_floor(m, px0, px1, y1 - 5.0, y1, zf, th=0.5, w=1.4)
    for x in (px0 + 0.4, px1 - 0.4):
        m.box("Wood", x, y1 - 4.6, zf / 2, 0.8, 0.8, zf, 0.06)
        m.beam("Wood", (x, y1 - 4.6, zf - 3.0), (x, y1 - 0.4, zf - 0.6), 0.5)
    run = 1.35 * 11
    for i in range(11):
        x = px0 - run + i * 1.35
        z = zf * (i + 1) / 12
        m.box("Stone", x + 0.7, y1 - 2.6, z / 2, 1.42, 4.6, z, 0.07)
        m.pad("Snow", lambda u, v: (x + 0.1 + 1.1 * u, y1 - 4.9 + 0.9 * v, z - 0.02), 2, 2, 0.3, 0.4)
    with m.at(px0 - run, y1 - 2.6, 0, -math.pi / 2):
        m.ramp(-2.3, 0, 0, 4.6, run, zf)
    for x0, z0, x1, z1 in ((px0 - run + 0.7, 1.0, px0, zf), (px0, zf, px1, zf)):
        m.beam("Wood", (x0, y1 - 4.8, z0 + 3.4), (x1, y1 - 4.8, z1 + 3.4), 0.4)
        for i in range(5):
            t = i / 4
            m.box("Wood", x0 + (x1 - x0) * t, y1 - 4.8, z0 + (z1 - z0) * t + 1.7, 0.4, 0.4, 3.4, 0.03)
    barrel(m, hx - 2.0, -hy - 2.0, 0, 1.3, 2.8)
    woodpile(m, -hx - 2.2, 2.0, 0, 8.0, 4, math.pi / 2)


def p_len(a, b):
    return math.hypot(b[0] - a[0], b[1] - a[1])


def furnish_a(m, lx, ly):
    """Salle commune : atre au fond, grande table, lit, etagere, herbes."""
    hx, hy = lx / 2, ly / 2
    hearth(m, hx * 0.3, hy - T, FLOOR, 0, 8.0, 13.2)
    table(m, -hx * 0.28, -0.6, FLOOR, 7.0, 3.6)
    bench(m, -hx * 0.28, -3.6, FLOOR, 6.4)
    bench(m, -hx * 0.28, 2.4, FLOOR, 6.4)
    bed(m, -hx + T + 2.3, hy - T - 4.0, FLOOR, 0, "Accent")
    shelf(m, hx - T - 0.8, -1.0, FLOOR, 6.0, 3, -math.pi / 2)
    chest(m, hx - T - 1.3, hy - T - 3.2, FLOOR, math.pi / 2)
    rug(m, hx * 0.3, hy - T - 5.4, FLOOR, 7.5, 5.0)
    bench(m, hx * 0.3 - 4.6, hy - T - 5.0, FLOOR, 4.2, math.pi / 2, dossier=True)
    stool(m, hx * 0.3 + 4.0, hy - T - 4.6, FLOOR)
    lantern(m, -hx * 0.28, -0.6, 9.0, 3.6)
    herbs(m, -hx + 3, hx - 9, hy - T - 0.8, 11.5, 7)
    woodpile(m, hx - 5.0, -hy + T + 1.5, FLOOR, 5.0, 3, 0.0, neige=False)
    barrel(m, hx - 2.8, -hy + T + 4.6, FLOOR, 1.0, 2.2)
    chest(m, -hx + T + 1.3, -hy + T + 4.0, FLOOR, -math.pi / 2, 0.9)
    rug(m, 0.0, -hy + 4.0, FLOOR, 4.6, 3.0, "Trim")


def furnish_b(m, lx, ly):
    """Atelier de laine chaude : atre a gauche, metier a tisser, deux lits."""
    hx, hy = lx / 2, ly / 2
    hearth(m, -hx + T, 0.5, FLOOR, math.pi / 2, 7.5, 13.2)
    bed(m, hx - T - 2.3, hy - T - 4.0, FLOOR, 0, "Accent")
    bed(m, hx - T - 7.0, hy - T - 3.3, FLOOR, 0, "Trim", 6.2, 3.4)
    table(m, 1.5, -hy * 0.35, FLOOR, 5.4, 3.0)
    stool(m, -0.5, -hy * 0.35 - 2.6, FLOOR)
    stool(m, 3.0, -hy * 0.35 + 2.6, FLOOR)
    # metier a tisser
    with m.at(-hx * 0.15, hy - T - 2.2, FLOOR):
        for sx in (-2.6, 2.6):
            m.box("Wood", sx, 0, 3.4, 0.45, 0.45, 6.8, 0.04)
            m.beam("Wood", (sx, 0, 3.6), (sx, -2.4, 0), 0.4)
        for z in (0.9, 3.3, 6.6):
            m.cylx("Wood", (-2.9, 0, z), (2.9, 0, z), 0.3, n=8)
        x = -2.2
        while x < 2.3:
            m.cylx("Snow", (x, -0.3, 0.9), (x, -0.3, 6.6), 0.05, n=4, caps=False)
            x += 0.42
        m.box("Accent", 0, -0.3, 2.1, 4.6, 0.18, 2.2, 0.02)
        m.box("Trim", 0, -0.42, 1.8, 4.6, 0.06, 0.35)
        m.col(-3, -2.4, 0, 6, 3.0, 6.8, "metier")
    shelf(m, -hx + T + 0.8, -hy + T + 3.0, FLOOR, 4.6, 3, math.pi / 2)
    chest(m, hx - T - 1.3, -hy + T + 3.0, FLOOR, math.pi / 2, 0.9)
    rug(m, -hx + 8.0, 0.5, FLOOR, 5.0, 6.5, "Accent")
    lantern(m, 1.5, -hy * 0.35, 8.8, 3.8)
    for i in range(3):
        m.lathe(("Accent", "Snow", "Trim")[i], 5.6 + i * 0.3, hy - T - 7.0 - i * 1.5, [(FLOOR, 0.6), (FLOOR + 0.6, 0.85), (FLOOR + 1.2, 0.5)], 9, wob=0.12)


def interieur(fn, **kw):
    def f(m):
        house(m, visit=True, **kw)
        fn(m, kw["lx"], kw["ly"])
    return f


# --- les 7 maisons : sept plans et sept toits differents --------------------------------------
VOLETS = [(158, 52, 44), (38, 108, 112), (196, 142, 46), (70, 98, 152), (98, 124, 66), (132, 66, 120), (178, 92, 42)]
PIERRES = [(86, 82, 90), (104, 88, 78), (72, 82, 100), (96, 92, 88), (112, 96, 84), (66, 66, 76), (92, 78, 92)]


def _reg_house(i, nom, fn, notes, visit=False):
    reg(f"vigile_maison_{i}_{nom}", "vigile", fn, notes, pal(Accent=VOLETS[i - 1], Stone=PIERRES[i - 1]), visit=visit,
        budget=30000 if visit else 27000, typ="maison")


def en_l(m):
    """Plan en L : corps principal et aile en avant, a pignon peint."""
    with m.at(-3, 3, 0):
        house(m, 26, 18, etages=1, ridge="x", H=14, chimneys=((-0.7, 0.3),), door_x=-3.0, tas=False)
    with m.at(9.5, -11.5, 0):
        house(m, 14, 18, etages=2, ridge="y", H=13, chimneys=(), porte=False, tas=False, haut="planches", over=0.5, peint=True)
    woodpile(m, -18.5, 3.0, 0, 9.0, 4, math.pi / 2)


def tourelle(m):
    house(m, 22, 18, etages=2, ridge="x", H=14, chimneys=((-0.55, 0.35),), door_x=-2.0, haut="planches", tas=False)
    turret(m, 12.0, -9.0, 4.6, 30.0)
    woodpile(m, -13.2, 1.0, 0, 7.0, 4, math.pi / 2)


_reg_house(1, "foyer", interieur(furnish_a, lx=28, ly=22, etages=1, ridge="x", chimneys=((0.3, 0.86),), porche=True,
                                 lucarnes=(-8.0, 8.0)),
           "Maison du foyer, visitable et meublee : porche couvert et deux lucarnes. Volets rouges.", True)
_reg_house(2, "tisserande", interieur(furnish_b, lx=24, ly=22, etages=2, ridge="y", chimneys=((-0.86, 0.0),), door_x=1.0,
                                      over=2.4, haut="planches", peint=True),
           "Maison de la tisserande, visitable : etage en encorbellement a colombage, pignon peint sur rue.", True)
_reg_house(3, "tourelle", tourelle, "Maison a tourelle d'angle ronde au toit en cone, etage a colombage.")
_reg_house(4, "croupe", lambda m: house(m, 36, 20, etages=1, ridge="x", H=15, croupe=True, chimneys=((-0.45, 0.2), (0.5, -0.1)),
                                        door_x=-5.0, lucarnes=(-11.0, 4.0, 11.0)),
           "Maison longue a toit en croupe (quatre pans), trois lucarnes, deux cheminees. Volets bleus.")
_reg_house(5, "en_l", en_l, "Maison en L : corps bas et aile haute a pignon peint.")
_reg_house(6, "caves", lambda m: cellar_house(m, 22, 20, etages=1, ridge="y", H=17, chimneys=((0.55, 0.4),), door_x=4.0),
           "Maison perchee sur ses caves : porte de cave voutee, escalier exterieur et palier.")
_reg_house(7, "doyenne", lambda m: house(m, 30, 20, etages=2, ridge="x", H=16, chimneys=((-0.6, 0.2), (0.6, 0.2)), croupe=True,
                                         balcon=True, over=1.8, haut="rondins", lucarnes=(0.0,)),
           "Grande maison de la doyenne : etage en encorbellement, long balcon, toit en croupe a lucarne.")


# --- maison de soins de Lunne ------------------------------------------------------------------
def soins(m):
    lx, ly = 42, 28
    house(m, lx, ly, etages=1, ridge="x", H=18, visit=True, chimneys=((-0.55, 0.86), (0.72, 0.86)), porche=True, tas=True)
    hx, hy = lx / 2, ly / 2
    # cinq lits separes par des rideaux
    xs = [-hx + 4.2 + i * 6.6 for i in range(4)]
    for i, x in enumerate(xs):
        bed(m, x, hy - T - 4.2, FLOOR, 0, "Trim" if i % 2 else "Accent", 7.6, 3.6)
        m.pt("patient", x, hy - T - 4.2, FLOOR + 2.8, f"lit_{i + 1}")
        if i:
            xr = x - 3.3
            m.cylx("Trim", (xr, hy - T - 0.2, 9.0), (xr, hy - T - 8.2, 9.0), 0.1, n=5)
            m.box("Wood", xr, hy - T - 8.3, 4.5, 0.35, 0.35, 9.0, 0.02)
            y = hy - T - 0.4
            k = 0
            while y > hy - T - (7.8 if i != 2 else 4.0):
                m.box("Snow", xr + (0.22 if k % 2 else -0.22), y - 0.45, 5.2, 0.16, 0.85, 7.4, 0.08)
                y -= 0.8
                k += 1
        m.box("Wood", x + 2.4, hy - T - 1.2, FLOOR + 1.0, 1.2, 1.2, 2.0, 0.04)
        m.lathe("Stone", x + 2.4, hy - T - 1.2, [(FLOOR + 2.0, 0.25), (FLOOR + 2.7, 0.45), (FLOOR + 2.9, 0.3)], 8)
    bed(m, -hx + T + 4.0, -hy + T + 2.5, FLOOR, -math.pi / 2, "Accent", 7.4, 3.6)
    m.pt("patient", -hx + T + 4.0, -hy + T + 2.5, FLOOR + 2.8, "lit_5")
    hearth(m, hx - T, -2.0, FLOOR, -math.pi / 2, 8.0, 13.2)
    for y, L_ in ((hy - 6.0, 8.0),):
        shelf(m, hx - T - 0.8, y, FLOOR, L_, 4, -math.pi / 2)
    shelf(m, hx - 9.0, hy - T - 0.8, FLOOR, 7.0, 4, 0)
    table(m, 8.0, -hy * 0.25, FLOOR, 6.4, 3.4)
    stool(m, 6.0, -hy * 0.25 - 2.7, FLOOR)
    bench(m, -5.5, -hy + T + 1.3, FLOOR, 6.0, 0)
    # cuve a linge et linge qui seche
    barrel(m, -hx + 3.2, 1.5, FLOOR, 1.6, 2.4)
    m.lathe("Trim", -hx + 3.2, 1.5, [(FLOOR + 2.25, 1.35), (FLOOR + 2.45, 1.35)], 12)
    m.col(-hx + 1.6, -0.1, FLOOR, 3.2, 3.2, 2.5, "cuve")
    herbs(m, -12, 6, -hy + T + 1.2, 12.0, 12)
    herbs(m, 3, 14, -hy * 0.25, 12.0, 8)
    rug(m, 0, -2.0, FLOOR, 14.0, 5.0, "Accent")
    for x in (-10, 8):
        lantern(m, x, -2.0, 9.2, 3.6)
    m.pt("pnj", 8.0, -hy * 0.25 + 3.0, FLOOR, "Guerisseuse Lunne")
    # enseigne : feuille d'or pale dans un cercle
    with m.at(9.0, -hy - 0.4, 0):
        m.beam("Trim", (0, 0, 12.2), (0, -3.4, 12.2), 0.28)
        m.cylx("Wood", (0, -2.6, 10.0), (0.35, -2.6, 10.0), 1.7, 1.7, 14)
        for i in range(9):
            t = i / 9
            m.diamond("Snow", 0.55, -2.6 + math.sin(t * TAU) * 0.0, 9.0 + t * 2.1, 0.02, 0.02)
        for sx in (-0.02, 0.4):
            with m.at(sx, -2.6, 10.0, math.pi / 2):
                m.prism_y("Snow", -0.06, 0.06, [(0, -1.25), (0.75, -0.2), (0.55, 0.7), (0, 1.3), (-0.55, 0.7), (-0.75, -0.2)])
                m.prism_y("Accent", -0.09, 0.09, [(-0.07, -1.45), (0.07, -1.45), (0.05, 1.0), (-0.05, 1.0)])
        m.cylx("Trim", (0.17, -2.6, 11.7), (0.17, -2.6, 12.2), 0.08, n=4)


reg("vigile_maison_soins_lunne", "vigile", soins,
    "Maison de soins de la guerisseuse Lunne, visitable : cinq lits, rideaux, apothicairerie, atre, cuve a linge.",
    pal(Accent=(62, 128, 122)), visit=True, budget=45000, typ="batiment_unique")


# --- poste des Veilleurs -------------------------------------------------------------------------
def poste(m):
    # corps de garde visitable (x -22..8) et tour de guet (x 8..24)
    with m.at(-7, 0, 0):
        house(m, 30, 22, etages=1, ridge="x", H=15, visit=True, chimneys=((-0.55, 0.86),), tas=False, door_x=2.0)
        hx, hy = 15, 11
        hearth(m, -hx * 0.55, hy - T, FLOOR, 0, 7.0, 13.2, marmite=True)
        table(m, 3.0, 0.5, FLOOR, 9.0, 4.4, vaisselle=False)
        m.box("Snow", 3.0, 0.5, FLOOR + 3.22, 6.0, 3.2, 0.06)
        for i in range(10):
            m.box("Accent", 0.6 + i * 0.5, 0.5 + math.sin(i * 1.3) * 1.0, FLOOR + 3.29, 0.3, 0.3, 0.08)
        m.lathe("Trim", 6.6, 1.6, [(FLOOR + 3.2, 0.4), (FLOOR + 4.1, 0.15)], 8)
        for x in (0.5, 5.5):
            bench(m, x, -3.2, FLOOR, 4.0)
            bench(m, x, 4.2, FLOOR, 4.0)
        bed(m, hx - T - 2.3, hy - T - 4.0, FLOOR, 0, "Accent")
        bed(m, hx - T - 6.8, hy - T - 4.0, FLOOR, 0, "Accent")
        chest(m, -hx + T + 1.3, -hy + T + 3.0, FLOOR, -math.pi / 2)
        # ratelier de lances et boucliers
        with m.at(-hx + T + 0.8, 1.0, FLOOR, math.pi / 2):
            m.box("Wood", 0, 0, 1.0, 7.0, 0.9, 0.4, 0.02)
            m.box("Wood", 0, 0, 5.0, 7.0, 0.5, 0.35, 0.02)
            for i in range(6):
                x = -3.0 + i * 1.2
                m.cylx("Wood", (x, -0.2, 0.2), (x, 0.2, 8.4), 0.14, 0.12, 6)
                m.lathe("Trim", x, 0.2, [(8.3, 0.16), (8.7, 0.36), (9.8, 0)], 4)
            m.col(-3.5, -0.5, 0, 7.0, 1.0, 9.0, "ratelier")
        for x in (6.0, 10.0):
            m.cylx("Trim", (x, hy - T - 0.1, 8.4), (x, hy - T - 0.5, 8.4), 1.5, 1.5, 12)
            m.cylx("Accent", (x, hy - T - 0.5, 8.4), (x, hy - T - 0.65, 8.4), 1.15, 1.15, 12)
            m.diamond("Snow", x, hy - T - 0.65, 8.4, 0.5, 0.8, 0.12)
        lantern(m, 3.0, 0.5, 9.4, 3.2)
        rug(m, -hx * 0.55, hy - T - 5.0, FLOOR, 6.0, 4.0)
        m.pt("pnj", 3.0, 4.0, FLOOR, "Marechale Thessa")
    # tour
    with m.at(16.5, 1.0, 0):
        s, zt = 15.0, 32.0
        h = s / 2
        for i, (p0, p1) in enumerate((((-h, -h), (h, -h)), ((h, -h), (h, h)), ((h, h), (-h, h)), ((-h, h), (-h, -h)))):
            slits = [(h - 0.7, h + 0.7, z, z + 3.0) for z in (8.0, 18.0)] if i != 3 else []
            (x, y, yaw), _ = wall(m, p0, p1, 0, zt, slits, "pierre", inner=False, T=1.4, stone_k="Trim")
            with m.at(x, y, 0, yaw):
                for u0, u1, z0, z1 in slits:
                    m.bx("Glow", u0, 0.7, z0, u1 - u0, 0.1, z1 - z0)
                    m.box("Stone", h, -0.1, z1 + 0.35, 2.4, 0.9, 0.7, 0.05)
                    m.box("Stone", h, -0.2, z0 - 0.25, 2.2, 1.0, 0.5, 0.05)
                if i == 0:
                    banner(m, h, -0.6, 28.0, 3.6, 11.0)
                m.drift(0.5, s - 0.5, -2.2, -0.1, 1.2)
        corners(m, s, s, zt)
        plank_floor(m, -h - 1.6, h + 1.6, -h - 1.6, h + 1.6, zt + 0.5, th=0.6, w=2.2, collide=False)
        for x in (-h + 1, 0, h - 1):
            for sgn in (-1, 1):
                m.beam("Wood", (x, sgn * (h - 0.2), zt - 3.0), (x, sgn * (h + 1.4), zt - 0.1), 0.6)
        for sx in (-1, 0, 1):
            for sy in (-1, 0, 1):
                if sx or sy:
                    m.box("Wood", sx * (h - 0.6), sy * (h - 0.6), zt + 5.5, 0.9, 0.9, 10.0, 0.06)
        for side in range(4):
            with m.at(0, 0, 0, side * math.pi / 2):
                m.box("Wood", 0, -h - 1.2, zt + 3.6, s + 2.4, 0.5, 0.5, 0.03)
                x = -h - 1.0
                while x < h + 1.1:
                    m.box("Wood", x, -h - 1.2, zt + 2.0, 0.8, 0.25, 3.0, 0.04)
                    x += 1.5
                m.box("Wood", 0, -h + 0.6, zt + 10.2, s, 0.8, 0.9, 0.05)
                for sgn in (-1, 1):
                    m.beam("Wood", (sgn * (h - 0.8), -h + 0.6, zt + 7.6), (sgn * (h - 3.2), -h + 0.6, zt + 9.9), 0.5)
        # cloche d'alarme
        m.box("Wood", 0, 0, zt + 10.0, s - 1, 0.8, 0.8, 0.05)
        m.lathe("Trim", 0, 0, [(zt + 4.8, 2.3), (zt + 5.3, 2.05), (zt + 7.6, 1.45), (zt + 8.8, 1.1), (zt + 9.3, 0.3)], 14)
        m.cylx("Trim", (0, 0, zt + 9.2), (0, 0, zt + 10.0), 0.3, n=6)
        m.pt("cloche", 0, 0, zt + 6.0)
        # fleche a quatre pans enneigee
        zr = zt + 10.6
        e = h + 2.2
        apex = (0, 0, zr + 17)
        for side in range(4):
            with m.at(0, 0, 0, side * math.pi / 2):
                m.hexa("Trim", [(-e, -e, zr), (e, -e, zr), (0.2, -0.2, apex[2]), (-0.2, -0.2, apex[2])],
                       [(-e, -e, zr + 0.5), (e, -e, zr + 0.5), (0.2, -0.2, apex[2] + 0.5), (-0.2, -0.2, apex[2] + 0.5)])
                m.pad("Snow", lambda u, v: ((-e + (2 * e) * u) * (1 - (0.12 + 0.86 * v)), -e * (1 - (0.12 + 0.86 * v)), zr + 0.6 + 17 * (0.12 + 0.86 * v)), 6, 7, 0.75, 0.5)
                m.beam("Wood", (-e - 0.2, -e - 0.2, zr), (0, 0, apex[2] + 0.4), 0.55)
                m.icicles(-e + 0.5, e - 0.5, -e, zr + 0.05, 1.1, 1.8)
        m.lathe("Trim", 0, 0, [(apex[2], 0.7), (apex[2] + 1.0, 0.25), (apex[2] + 1.8, 0.6), (apex[2] + 2.4, 0.15), (apex[2] + 4.5, 0)], 8)
    # brasero devant la porte
    bx_, by_ = -14.0, -16.0
    for i in range(3):
        a = i / 3 * TAU
        m.beam("Trim", (bx_ + math.cos(a) * 1.6, by_ + math.sin(a) * 1.6, 0), (bx_ + math.cos(a) * 0.8, by_ + math.sin(a) * 0.8, 3.2), 0.3)
    m.lathe("Trim", bx_, by_, [(2.9, 0.7), (3.5, 1.6), (4.1, 1.75)], 12)
    m.flame(bx_, by_, 3.9, 3.0, 1.4, 6)
    m.pt("feu", bx_, by_, 4.5)
    m.col(bx_ - 1.6, by_ - 1.6, 0, 3.2, 3.2, 4.0, "brasero")


reg("vigile_poste_veilleurs", "vigile", poste,
    "Poste des Veilleurs d'Aube : corps de garde visitable (table a carte, rateliers, lits) et tour de guet a cloche, banniere.",
    pal(Accent=(196, 160, 82), Stone=(96, 94, 104), Trim=(62, 62, 76)), visit=True, budget=50000, typ="batiment_unique")


# --- galerie couverte en modules (grille 16) -------------------------------------------------------
GW = 9.0


def _travee(m, x0, x1, gardes=(True, True), neige=True):
    """Troncon de galerie selon X, centre en y = 0, plancher a 1.6."""
    plank_floor(m, x0, x1, -GW / 2, GW / 2, 1.6, th=0.5, w=1.5)
    for x in (x0 + 0.5, x1 - 0.5):
        for sy in (-1, 1):
            y = sy * (GW / 2 - 0.4)
            if not m.first(x, y, "poteau"):
                continue
            m.box("Stone", x, y, 0.55, 1.4, 1.4, 1.1, 0.12)
            m.box("Wood", x, y, 6.6, 0.8, 0.8, 11.4, 0.05)
            m.col(x - 0.4, y - 0.4, 1.6, 0.8, 0.8, 10.6, "poteau")
    for sy, g in zip((-1, 1), gardes):
        y = sy * (GW / 2 - 0.4)
        m.beam("Wood", (x0, y, 12.0), (x1, y, 12.0), 0.7, 0.8)
        for x, d in ((x0 + 0.8, 1), (x1 - 0.8, -1)):
            m.beam("Wood", (x, y, 9.4), (x + d * 2.2, y, 11.8), 0.45)
        if g:
            m.beam("Wood", (x0, y, 5.0), (x1, y, 5.0), 0.45, 0.4)
            x = x0 + 1.6
            while x < x1 - 1.0:
                m.box("Accent" if int((x - x0) / 1.6) % 4 == 0 else "Wood", x, y, 3.3, 0.9, 0.22, 3.0, 0.05)
                x += 1.6
            m.col(x0, y - 0.25, 1.6, x1 - x0, 0.5, 3.6, "garde_corps")
            m.drift(x0 + 0.5, x1 - 0.5, sy * (GW / 2 + 1.6) if sy < 0 else GW / 2 - 0.2, -GW / 2 + 0.2 if sy < 0 else GW / 2 + 1.6, 0.9)


def _toit_galerie(m, x0, x1, H=5.6):
    half, z0 = GW / 2 + 1.2, 12.3
    for sy in (-1, 1):
        a, b = (x0, sy * half, z0 - 0.5), (x1, sy * half, z0 - 0.5)
        c, d = (x1, 0, z0 + H), (x0, 0, z0 + H)
        m.hexa("Trim", [a, b, c, d], [(p[0], p[1], p[2] + 0.45) for p in (a, b, c, d)])
        m.pad("Snow", lambda u, v: (x0 + (x1 - x0) * u, sy * half * (1 - 0.08 - 0.9 * v), z0 - 0.5 + (H + 0.5) * (0.08 + 0.9 * v) + 0.45),
              int((x1 - x0) / 2), 3, 0.8, 0.45, False)
        m.icicles(x0 + 0.3, x1 - 0.3, sy * half, z0 - 0.45, 1.0, 1.6)
        m.beam("Wood", (x0, sy * (half - 0.3), z0 - 0.55), (x1, sy * (half - 0.3), z0 - 0.55), 0.35)
    x = x0 + 0.5
    while x <= x1 - 0.4:
        for sy in (-1, 1):
            m.beam("Wood", (x, sy * (GW / 2 - 0.4), 12.1), (x, 0, z0 + H - 0.5), 0.4)
        m.beam("Wood", (x, -GW / 2 + 0.4, 12.0), (x, GW / 2 - 0.4, 12.0), 0.5)
        x += (x1 - x0 - 1.0) / 2
    m.beam("Wood", (x0, 0, z0 + H + 0.2), (x1, 0, z0 + H + 0.2), 0.55)


def galerie_droite(m):
    _travee(m, -8, 8)
    _toit_galerie(m, -8, 8)
    lantern(m, 0, 0, 9.4, 1.4)


def galerie_angle(m):
    """Coude : entre par -X, sort par -Y."""
    h = GW / 2
    plank_floor(m, -8, h, -h, h, 1.6, th=0.5, w=1.5)
    plank_floor(m, -h, h, -8, -h, 1.6, th=0.5, w=1.5)
    for x, y in ((-7.5, h - 0.4), (-7.5, -h + 0.4), (h - 0.4, h - 0.4), (h - 0.4, -7.5), (-h + 0.4, -7.5), (-h + 0.4, -h + 0.4)):
        m.box("Stone", x, y, 0.55, 1.4, 1.4, 1.1, 0.12)
        m.box("Wood", x, y, 6.6, 0.8, 0.8, 11.4, 0.05)
        m.col(x - 0.4, y - 0.4, 1.6, 0.8, 0.8, 10.6, "poteau")
    for a, b in (((-8, h - 0.4), (h - 0.4, h - 0.4)), ((h - 0.4, h - 0.4), (h - 0.4, -8))):
        m.beam("Wood", (*a, 5.0), (*b, 5.0), 0.45, 0.4)
        m.beam("Wood", (*a, 12.0), (*b, 12.0), 0.7, 0.8)
        n = 7
        for i in range(1, n):
            m.box("Wood", a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n, 3.3, 0.6, 0.6, 3.0, 0.05)
        m.col(min(a[0], b[0]) - 0.25, min(a[1], b[1]) - 0.25, 1.6, abs(b[0] - a[0]) + 0.5, abs(b[1] - a[1]) + 0.5, 3.6, "garde_corps")
    for a, b in (((-8, -h + 0.4), (-h + 0.4, -h + 0.4)), ((-h + 0.4, -h + 0.4), (-h + 0.4, -8))):
        m.beam("Wood", (*a, 12.0), (*b, 12.0), 0.7, 0.8)
    # toit en pavillon
    half, z0, H = h + 1.2, 12.3, 6.6
    apex = (0, 0, z0 + H)
    cs = [(-half, -half), (half, -half), (half, half), (-half, half)]
    for i in range(4):
        a, b = cs[i], cs[(i + 1) % 4]
        m.hexa("Trim", [(*a, z0 - 0.4), (*b, z0 - 0.4), (b[0] * 0.03, b[1] * 0.03, apex[2]), (a[0] * 0.03, a[1] * 0.03, apex[2])],
               [(*a, z0), (*b, z0), (b[0] * 0.03, b[1] * 0.03, apex[2] + 0.4), (a[0] * 0.03, a[1] * 0.03, apex[2] + 0.4)])
        m.pad("Snow", lambda u, v: ((a[0] + (b[0] - a[0]) * u) * (0.9 - 0.86 * v), (a[1] + (b[1] - a[1]) * u) * (0.9 - 0.86 * v), z0 + (H + 0.4) * (0.1 + 0.86 * v)), 5, 3, 0.8, 0.45, False)
        m.beam("Wood", (*a, z0 - 0.3), (0, 0, apex[2] + 0.3), 0.5)
    for (x0, x1, yaw, ox) in ((-8, -half + 0.6, 0.0, 0),):
        _toit_galerie(m, x0, x1)
    with m.at(0, 0, 0, math.pi / 2):
        _toit_galerie(m, -8, -half + 0.6)
    lantern(m, 0, 0, 9.4, 2.6)


def galerie_escalier(m):
    """Bout de galerie : travee courte et marches descendant vers +X."""
    _travee(m, -8, 0)
    _toit_galerie(m, -8, 1.2)
    for i in range(4):
        m.box("Stone", 0.9 + i * 1.5, 0, (1.6 - (i + 1) * 0.4) / 2 + 0.02, 1.6, GW - 1.0, max(0.1, 1.6 - (i + 1) * 0.4 + 0.02), 0.08)
    with m.at(0, 0, 0, math.pi / 2):
        m.ramp(-GW / 2 + 0.5, -6.4, 0, GW - 1.0, 6.4, 1.6)
    for sy in (-1, 1):
        m.box("Wood", 6.3, sy * (GW / 2 - 0.4), 2.0, 0.7, 0.7, 4.0, 0.05)
        m.beam("Wood", (-0.5, sy * (GW / 2 - 0.4), 5.0), (6.3, sy * (GW / 2 - 0.4), 3.6), 0.4)
        lantern(m, 6.3, sy * (GW / 2 - 0.4), 4.0)


GNOTE = "Module de galerie couverte (grille 16 en X, largeur 9, plancher a 1.6) entre les maisons de Vigile."
reg("vigile_galerie_droite", "vigile", galerie_droite, GNOTE + " Travee droite.", pal(), visit=True, typ="module")
reg("vigile_galerie_angle", "vigile", galerie_angle, GNOTE + " Coude : ouvertures -X et -Y.", pal(), visit=True, typ="module")
reg("vigile_galerie_escalier", "vigile", galerie_escalier, GNOTE + " Bout avec marches vers +X.", pal(), visit=True, typ="module")


# --- bains de vapeur ------------------------------------------------------------------------------
def bains(m):
    m.alias["Trim"] = "Wood"  # 6 pieces : bardeaux et fer prennent le bois, Glass = eau
    lx, ly = 36, 28
    hx, hy = lx / 2, ly / 2
    house(m, lx, ly, etages=1, ridge="x", H=14, visit=True, chimneys=((0.62, 0.86), (0.0, 0.3)), tas=True, door_x=-9.0)
    # deux bassins : margelle de pierre et eau
    for cx, cy, rx, ry in ((7.0, 5.0, 7.5, 5.5), (-9.5, 6.5, 4.5, 4.0)):
        n = 22 if rx > 6 else 16
        for i in range(n):
            a, b = i / n * TAU, (i + 1) / n * TAU
            pa = (cx + math.cos(a) * rx, cy + math.sin(a) * ry, FLOOR + 0.75)
            pb = (cx + math.cos(b) * rx, cy + math.sin(b) * ry, FLOOR + 0.75)
            m.beam("Stone", pa, pb, 1.3 + m.rng.uniform(-0.15, 0.15), 1.5 + m.rng.uniform(-0.1, 0.15))
        bm_ = m.P("Glass").bm
        ring = [m._v(bm_, (cx + math.cos(i / n * TAU) * rx, cy + math.sin(i / n * TAU) * ry, FLOOR + 1.0)) for i in range(n)]
        bm_.faces.new(ring)
        m.col(cx - rx - 0.6, cy - ry - 0.6, FLOOR, 2 * rx + 1.2, 2 * ry + 1.2, 1.5, "bassin")
        m.pt("vapeur", cx, cy, FLOOR + 1.3, surface=[2 * rx, 2 * ry])
        m.pt("bain", cx, cy - ry - 1.6, FLOOR)
    # poele a pierres chaudes
    with m.at(hx * 0.68, -5.0, FLOOR):
        for k in range(10):
            a = k / 10 * TAU
            m.rock("Stone", math.cos(a) * 2.0, math.sin(a) * 2.0, 0, 0.9, 0.9, 1.6, 6, 2)
        m.lathe("Trim", 0, 0, [(0.2, 1.5), (1.9, 1.6)], 12)
        m.lathe("Glow", 0, 0, [(1.9, 1.35), (2.05, 1.35)], 12)
        for k in range(11):
            m.rock("Stone", m.rng.uniform(-1, 1), m.rng.uniform(-1, 1), 1.9, 0.55, 0.55, 0.7, 6, 2)
        m.col(-2.8, -2.8, 0, 5.6, 5.6, 2.8, "poele")
        m.pt("feu", 0, 0, 2.5)
        m.pt("vapeur", 0, 0, 3.0)
    # gradins de sudation contre le mur de droite et du fond
    for i in range(2):
        h = 1.6 + i * 1.6
        m.box("Wood", hx - T - 1.2 - (1 - i) * 2.2, 5.0, FLOOR + h - 0.2, 2.2, 13.0, 0.4, 0.03)
        for y in (-1.0, 5.0, 11.0):
            m.box("Wood", hx - T - 1.2 - (1 - i) * 2.2, y, FLOOR + (h - 0.4) / 2, 0.5, 0.5, h - 0.4, 0.03)
        m.col(hx - T - 2.3 - (1 - i) * 2.2, -1.5, FLOOR, 2.2, 13.0, h, "gradin")
    # vestiaire : cloison a claire-voie, pateres, linge, seaux
    x = -hx + T + 0.5
    while x < -4.6:
        m.box("Wood", x, -3.0, FLOOR + 4.0, 0.7, 0.35, 8.0, 0.04)
        x += 1.15
    m.box("Wood", (-hx + T - 4.6) / 2, -3.0, FLOOR + 8.3, hx - T - 4.6, 0.7, 0.6, 0.03)
    m.col(-hx + T, -3.3, FLOOR, hx - T - 4.3, 0.6, 8.0, "cloison")
    bench(m, -hx + T + 1.2, -8.0, FLOOR, 8.0, math.pi / 2)
    for i in range(6):
        y = -12.0 + i * 1.5
        m.box("Trim", -hx + T + 0.15, y, FLOOR + 6.4, 0.5, 0.25, 0.25)
        if i % 3 != 2:
            m.box(("Snow", "Accent", "Snow")[i % 3], -hx + T + 0.45, y, FLOOR + 4.9, 0.25, 1.1, 2.8, 0.1)
    shelf(m, -3.0, -hy + T + 0.8, FLOOR, 6.0, 3, math.pi, fioles=True)
    for x, y in ((13.0, -10.0), (-2.5, 9.0), (3.0, -3.0)):
        barrel(m, x, y, FLOOR, 0.8, 1.3)
    for x in (-10, 6):
        lantern(m, x, -1.0, 9.4, 3.4)
    rug(m, -9.0, -9.0, FLOOR, 6.0, 4.0)
    m.pt("pnj", -5.0, -8.0, FLOOR, "tenancier des bains")


reg("vigile_bains_vapeur", "vigile", bains,
    "Bains de vapeur : deux bassins (piece Glass = eau), poele a pierres chaudes, gradins, vestiaire. Visitable.",
    pal(Accent=(66, 104, 148), Glass=(104, 190, 196)), visit=True, budget=45000, typ="batiment_unique")
