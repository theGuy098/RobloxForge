"""Générateur de textures d'effets (numpy + Pillow). Toutes en blanc/niveaux de gris + alpha :
Roblox les teinte par `Color`/`ColorSequence`. Sortie RGBA, canal alpha = forme, RGB = blanc
(sauf `*_rgb` : dégradé couleur à teindre). Graines fixes : sortie reproductible."""
from __future__ import annotations
import numpy as np
from PIL import Image

def grid(n):
    y, x = np.mgrid[0:n, 0:n].astype(np.float32)
    return (x + 0.5) / n * 2 - 1, (y + 0.5) / n * 2 - 1  # [-1, 1]

def smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0 + 1e-9), 0, 1)
    return t * t * (3 - 2 * t)

def fbm(n, octaves=5, seed=1, base=4, persistence=0.5, tile=True):
    rng = np.random.default_rng(seed)
    out = np.zeros((n, n), np.float32)
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        g = base * 2 ** o
        v = rng.random((g, g)).astype(np.float32)
        if not tile:
            v = rng.random((g + 1, g + 1)).astype(np.float32)
        im = Image.fromarray(v).resize((n, n), Image.BICUBIC) if tile else Image.fromarray(v).resize((n, n), Image.BICUBIC)
        out += amp * np.asarray(im)
        tot += amp
        amp *= persistence
    out /= tot
    return (out - out.min()) / (out.max() - out.min() + 1e-9)

def to_rgba(alpha, rgb=None):
    a = np.clip(alpha, 0, 1)
    if rgb is None:
        c = np.ones(a.shape + (3,), np.float32)
    else:
        c = rgb
    return np.dstack([c, a])

def save(path, arr):
    Image.fromarray((np.clip(arr, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(path, optimize=True)

# ------------------------------------------------------------------ formes
def glow_soft(n=256, power=2.2):
    x, y = grid(n); r = np.hypot(x, y)
    return to_rgba((1 - np.clip(r, 0, 1)) ** power)

def glow_core(n=256):
    """Cœur blanc dur + halo doux : étincelle/éclat."""
    x, y = grid(n); r = np.hypot(x, y)
    return to_rgba(np.clip(np.clip(1 - r, 0, 1) ** 3.2 + 0.9 * smooth(0.18, 0.0, r), 0, 1))

def flare_star(n=512, spikes=4, length=1.0, sharp=40):
    x, y = grid(n); r = np.hypot(x, y) + 1e-6; th = np.arctan2(y, x)
    spike = np.zeros_like(r)
    for k in range(spikes):
        d = np.abs(np.sin((th - np.pi * k / spikes)))  # distance angulaire à l'axe
        spike = np.maximum(spike, np.exp(-d * sharp) * np.exp(-r * 2.2 / length))
    core = np.exp(-r * 7)
    return to_rgba(np.clip(spike + core, 0, 1) * (1 - smooth(0.85, 1.0, r)))

def ring(n=512, radius=0.8, width=0.08, soft=0.5, inner_fade=True):
    """Anneau fin à bord net côté extérieur (onde de choc) et traîne douce vers l'intérieur."""
    x, y = grid(n); r = np.hypot(x, y)
    d = r - radius
    outer = 1 - smooth(0, width * 0.35, d)
    inner = np.exp(-np.clip(-d, 0, None) / (width * (0.4 + 3 * soft))) if inner_fade else smooth(-width, 0, d)
    a = np.where(d > 0, outer, inner) * (1 - smooth(0.96, 1.0, r))
    return to_rgba(a)

def ring_double(n=512):
    a = ring(n, 0.82, 0.05, 0.3)[..., 3] + 0.55 * ring(n, 0.6, 0.04, 0.6)[..., 3]
    return to_rgba(np.clip(a, 0, 1))

def shock_gradient(n=512):
    """Disque au sol pour onde de choc : bord brillant fin + dégradé radial + stries."""
    x, y = grid(n); r = np.hypot(x, y); th = np.arctan2(y, x)
    edge = np.exp(-np.abs(r - 0.9) * 45)
    body = (1 - smooth(0.0, 0.9, r)) * 0.28 * (0.6 + 0.4 * np.sin(th * 24 + r * 9) ** 2)
    return to_rgba(np.clip(edge + body, 0, 1) * (1 - smooth(0.93, 1.0, r)))

def crescent(n=512, thickness=0.30, sweep=0.92, taper=1.6, edge=0.015, streak=0.0, seed=1):
    """Croissant de taille : pointes effilées, bord extérieur très net, dégradé de traîne à l'intérieur.
    Orientation : arc ouvert vers la gauche, centré ; la tête (la plus brillante) est en haut à droite."""
    x, y = grid(n)
    # on dessine la différence de deux disques décalés
    r_out = np.hypot(x, y)
    r_in = np.hypot(x + thickness, y)
    outer = 1 - smooth(1 - edge, 1.0, r_out)
    inner = smooth(1 - edge, 1.0, r_in * (1.0 / sweep))
    body = np.clip(outer * inner, 0, 1)
    # dégradé de la pointe de queue (bas) vers la tête (haut)
    th = np.arctan2(y, x)
    head = np.clip(0.25 + 0.75 * (np.sin(th * 0.5 + 0.6) * 0.5 + 0.5) ** taper, 0, 1)
    depth = np.clip((r_out - r_in * 0.2), 0, 1)
    a = body * head
    if streak > 0:
        rng = np.random.default_rng(seed)
        s = np.sin(th * rng.uniform(40, 60) + r_out * 30 * rng.random()) * 0.5 + 0.5
        a *= 1 - streak * (1 - s) * 0.6
    return to_rgba(a)

def slash_streak(n=512, seed=1, taper=2.4):
    """Trait horizontal effilé aux deux bouts, cœur blanc, stries fines : coup de lame droit."""
    x, y = grid(n)
    ax = 1 - np.abs(x)
    w = np.exp(-np.abs(y) / (0.035 + 0.05 * (1 - ax) ** 1.2) * 1.0) * np.clip(ax, 0, 1) ** taper
    rng = np.random.default_rng(seed)
    st = 0.75 + 0.25 * np.sin(y * rng.uniform(60, 90) + x * 3)
    core = np.exp(-np.abs(y) * 30) * np.clip(ax, 0, 1) ** 1.2
    return to_rgba(np.clip(w * st + core * 0.6, 0, 1))

def speed_lines(n=512, count=90, seed=2):
    """Traits de vitesse rayonnants (manga) : bande centrale vide, rayons fins."""
    x, y = grid(n); r = np.hypot(x, y) + 1e-6; th = np.arctan2(y, x)
    rng = np.random.default_rng(seed)
    a = np.zeros_like(r)
    for _ in range(count):
        ang = rng.uniform(-np.pi, np.pi); wd = rng.uniform(0.004, 0.02); r0 = rng.uniform(0.25, 0.7); ln = rng.uniform(0.2, 0.55)
        d = np.abs(((th - ang + np.pi) % (2 * np.pi)) - np.pi) * r
        along = smooth(r0, r0 + 0.05, r) * (1 - smooth(r0 + ln - 0.1, r0 + ln, r))
        a = np.maximum(a, (1 - smooth(0, wd, d)) * along)
    return to_rgba(a * (1 - smooth(0.95, 1.0, r)))

def lightning(n=512, seed=1, branches=4, glow=0.35, jag=0.09):
    """Éclair vertical (haut → bas) à branches : à étirer ou tourner."""
    rng = np.random.default_rng(seed)
    img = np.zeros((n, n), np.float32)
    def bolt(x0, y0, x1, y1, depth, width):
        pts = [(x0, y0), (x1, y1)]
        for _ in range(7):
            new = []
            for (a, b), (c, d) in zip(pts[:-1], pts[1:]):
                mx, my = (a + c) / 2, (b + d) / 2
                ln = np.hypot(c - a, d - b)
                nx, ny = -(d - b) / (ln + 1e-9), (c - a) / (ln + 1e-9)
                off = rng.normal(0, jag * ln)
                new += [(a, b), (mx + nx * off, my + ny * off)]
            new.append(pts[-1]); pts = new
        for (a, b), (c, d) in zip(pts[:-1], pts[1:]):
            L = int(max(2, np.hypot(c - a, d - b) * n * 1.2))
            for t in np.linspace(0, 1, L):
                px, py = (a + (c - a) * t), (b + (d - b) * t)
                ix, iy = int((px + 1) / 2 * n), int((py + 1) / 2 * n)
                rad = max(1, int(width))
                if 0 <= ix < n and 0 <= iy < n:
                    img[max(0, iy - rad):iy + rad + 1, max(0, ix - rad):ix + rad + 1] = 1
        if depth > 0:
            for _ in range(branches // (4 - depth) + 1):
                i = rng.integers(len(pts) // 4, len(pts) * 3 // 4)
                px, py = pts[i]
                ang = rng.uniform(-0.9, 0.9)
                ln = rng.uniform(0.25, 0.55) / (1 + (2 - depth))
                bolt(px, py, np.clip(px + np.sin(ang) * ln, -0.95, 0.95), np.clip(py + np.cos(ang) * ln, -0.95, 0.95), depth - 1, max(1, width * 0.6))
    bolt(rng.uniform(-0.15, 0.15), -0.98, rng.uniform(-0.2, 0.2), 0.98, 2, 2.0)
    core = np.asarray(Image.fromarray((img * 255).astype(np.uint8)).filter(__import__("PIL.ImageFilter", fromlist=["x"]).GaussianBlur(0.8))) / 255.0
    halo = np.asarray(Image.fromarray((img * 255).astype(np.uint8)).filter(__import__("PIL.ImageFilter", fromlist=["x"]).GaussianBlur(n / 40))) / 255.0
    return to_rgba(np.clip(core * 1.2 + halo * glow * 2.2, 0, 1))

def smoke_cell(n, seed, soft=1.0):
    f = fbm(n, 6, seed, 3, 0.55)
    x, y = grid(n); r = np.hypot(x, y)
    a = smooth(0.35, 0.8, f) * (1 - smooth(0.35, 0.95, r)) ** soft
    return a

def smoke_flipbook(frames=4, cell=256, seed=3):
    """Planche de fumée frames×frames (frame 0 = naissance, dernière = dissipation)."""
    sheet = np.zeros((cell * frames, cell * frames, 4), np.float32)
    total = frames * frames
    for i in range(total):
        r, c = divmod(i, frames)
        a = smoke_cell(cell, seed + i // 2, 1.0) * (1 - 0.5 * i / total)
        shade = 0.55 + 0.45 * fbm(cell, 4, seed + 50 + i, 3)
        sheet[r * cell:(r + 1) * cell, c * cell:(c + 1) * cell] = np.dstack([np.repeat(shade[..., None], 3, 2), a])
    return sheet

def fire_flipbook(frames=4, cell=256, seed=5):
    sheet = np.zeros((cell * frames, cell * frames, 4), np.float32)
    x, y = grid(cell)
    total = frames * frames
    for i in range(total):
        r, c = divmod(i, frames)
        f = fbm(cell, 5, seed + i, 3, 0.6)
        flame = np.clip(1 - np.abs(x) * (1.5 - y * 0.7) - (1 - y) * 0.42 + (f - 0.5) * 0.9, 0, 1) ** 1.3 * (1 - smooth(0.85, 1.0, np.abs(x)))
        flame *= 1 - 0.45 * i / total
        heat = np.clip(flame * 1.5, 0, 1)
        sheet[r * cell:(r + 1) * cell, c * cell:(c + 1) * cell] = np.dstack([np.ones_like(heat), 0.35 + 0.65 * heat, 0.1 + 0.9 * heat ** 2, np.clip(flame * 1.8, 0, 1)])
    return sheet

def energy_swirl(n=512, arms=3, seed=1):
    x, y = grid(n); r = np.hypot(x, y) + 1e-6; th = np.arctan2(y, x)
    a = (np.sin(th * arms + r * 9) * 0.5 + 0.5) ** 3 * (1 - smooth(0.1, 0.98, r)) * smooth(0.0, 0.18, r)
    a += fbm(n, 4, seed, 4) * 0.25 * (1 - smooth(0.2, 0.95, r))
    return to_rgba(np.clip(a, 0, 1))

def magic_circle(n=1024, seed=1):
    from PIL import ImageDraw
    im = Image.new("L", (n, n), 0); d = ImageDraw.Draw(im); c = n // 2
    rng = np.random.default_rng(seed)
    for rad, w in [(0.96, 8), (0.9, 3), (0.62, 5), (0.58, 2), (0.3, 4)]:
        d.ellipse([c - rad * c, c - rad * c, c + rad * c, c + rad * c], outline=255, width=w)
    k = 6
    pts = [(c + 0.9 * c * np.cos(2 * np.pi * i / k), c + 0.9 * c * np.sin(2 * np.pi * i / k)) for i in range(k)]
    for i in range(k):
        d.line([pts[i], pts[(i + 2) % k]], fill=255, width=4)
    for i in range(36):  # runes : petits traits
        ang = 2 * np.pi * i / 36
        r0, r1 = 0.65 * c, 0.84 * c
        ox, oy = np.cos(ang), np.sin(ang)
        for _ in range(rng.integers(1, 3)):
            a0 = rng.uniform(r0, r1); a1 = a0 + rng.uniform(0.03, 0.09) * c
            sh = rng.uniform(-0.03, 0.03) * c
            d.line([(c + a0 * ox - oy * sh, c + a0 * oy + ox * sh), (c + a1 * ox + oy * sh, c + a1 * oy - ox * sh)], fill=255, width=3)
    arr = np.asarray(im.filter(__import__("PIL.ImageFilter", fromlist=["x"]).GaussianBlur(1.2))) / 255.0
    halo = np.asarray(im.filter(__import__("PIL.ImageFilter", fromlist=["x"]).GaussianBlur(10))) / 255.0
    return to_rgba(np.clip(arr + halo * 0.8, 0, 1))

def crack_ground(n=512, seed=4):
    """Fissures rayonnantes au sol avec lueur interne."""
    rng = np.random.default_rng(seed)
    img = np.zeros((n, n), np.float32)
    def line(x0, y0, ang, ln, w, depth):
        x1, y1 = x0 + np.cos(ang) * ln, y0 + np.sin(ang) * ln
        for t in np.linspace(0, 1, int(ln * n)):
            px, py = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
            ix, iy = int((px + 1) / 2 * n), int((py + 1) / 2 * n)
            ww = max(1, int(w * (1 - t * 0.7)))
            if 0 <= ix < n and 0 <= iy < n:
                img[max(0, iy - ww):iy + ww + 1, max(0, ix - ww):ix + ww + 1] = 1
        if depth > 0:
            for _ in range(2):
                t = rng.uniform(0.3, 0.8)
                line(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, ang + rng.uniform(-0.9, 0.9), ln * 0.45, w * 0.7, depth - 1)
    for k in range(9):
        line(0, 0, 2 * np.pi * k / 9 + rng.uniform(-0.2, 0.2), rng.uniform(0.55, 0.95), 2.5, 2)
    from PIL import ImageFilter
    im = Image.fromarray((img * 255).astype(np.uint8))
    core = np.asarray(im.filter(ImageFilter.GaussianBlur(0.9))) / 255.0
    halo = np.asarray(im.filter(ImageFilter.GaussianBlur(5))) / 255.0
    x, y = grid(n); fade = 1 - smooth(0.7, 1.0, np.hypot(x, y))
    return to_rgba(np.clip(core + halo * 0.9, 0, 1) * fade)

def shard_burst(n=512, count=26, seed=7):
    """Éclats effilés qui rayonnent (Void Rend / glace) : triangles fins."""
    from PIL import ImageDraw
    rng = np.random.default_rng(seed)
    im = Image.new("L", (n, n), 0); d = ImageDraw.Draw(im); c = n / 2
    for _ in range(count):
        ang = rng.uniform(0, 2 * np.pi); r0 = rng.uniform(0.08, 0.3) * c; ln = rng.uniform(0.3, 0.92) * c; w = rng.uniform(0.012, 0.045) * c
        ox, oy = np.cos(ang), np.sin(ang)
        p0 = (c + ox * r0 - oy * w, c + oy * r0 + ox * w); p1 = (c + ox * r0 + oy * w, c + oy * r0 - ox * w); p2 = (c + ox * (r0 + ln), c + oy * (r0 + ln))
        d.polygon([p0, p1, p2], fill=int(rng.uniform(190, 255)))
    return to_rgba(np.asarray(im) / 255.0)

def vortex_ribbon(n=512, turns=2.2, seed=1):
    """Ruban en spirale effilé (tornade, rubans noirs du Void Rend)."""
    x, y = grid(n); r = np.hypot(x, y) + 1e-6; th = np.arctan2(y, x)
    phase = (th / (2 * np.pi) * 1.0 + r * turns)
    band = np.abs(((phase % 1.0) - 0.5)) * 2
    a = (1 - smooth(0.0, 0.35 * (1 - r * 0.6), band)) * smooth(0.05, 0.25, r) * (1 - smooth(0.7, 1.0, r))
    return to_rgba(np.clip(a, 0, 1))

def impact_burst(n=512, seed=3, rays=14):
    """Éclat d'impact : étoile irrégulière + noyau blanc (frame principale d'un coup)."""
    x, y = grid(n); r = np.hypot(x, y) + 1e-6; th = np.arctan2(y, x)
    rng = np.random.default_rng(seed)
    star = np.zeros_like(r)
    for k in range(rays):
        ang = 2 * np.pi * k / rays + rng.uniform(-0.15, 0.15); ln = rng.uniform(0.55, 1.0)
        d = np.abs(((th - ang + np.pi) % (2 * np.pi)) - np.pi)
        star = np.maximum(star, np.exp(-d * 28 * (0.4 + r)) * (1 - smooth(0.0, ln, r)))
    core = np.exp(-r * 6)
    return to_rgba(np.clip(star * 0.9 + core, 0, 1) * (1 - smooth(0.95, 1.0, r)))

def vignette_dark(n=512):
    x, y = grid(n); r = np.hypot(x, y)
    return to_rgba(smooth(0.35, 1.25, r) ** 1.5)

def dust_puff(n=256, seed=11):
    return to_rgba(smoke_cell(n, seed, 0.8) * 0.9)

def sparks_dot(n=64):
    x, y = grid(n); r = np.hypot(x, y)
    return to_rgba(np.clip(np.clip(1 - r, 0, 1) ** 1.6 * 1.6, 0, 1))

def streak_trail(n=512):
    """Traînée de lame/projectile (texture de Trail/Beam) : dégradé longitudinal, cœur blanc."""
    x, y = grid(n)
    along = smooth(-1, 0.85, x) ** 1.5
    prof = np.exp(-np.abs(y) * 5.0) * 0.7 + np.exp(-np.abs(y) * 22) * 0.7
    return to_rgba(np.clip(along * prof, 0, 1))

def beam_core(n=512):
    x, y = grid(n)
    prof = np.exp(-np.abs(y) * 4) * 0.55 + np.exp(-np.abs(y) * 18)
    pulse = 0.82 + 0.18 * np.sin(x * 24)
    return to_rgba(np.clip(prof * pulse, 0, 1))

# ------------------------------------------------------------------ météo et éclats d'armures
def _poly(x, y, points, bord=0.03):
    """Forme pleine à bords doux d'un polygone convexe (points dans le sens trigonométrique, y vers le bas)."""
    d = np.full(x.shape, -1e9, np.float32)
    for (ax, ay), (bx, by) in zip(points, points[1:] + points[:1]):
        nx, ny = by - ay, ax - bx
        norme = np.hypot(nx, ny)
        d = np.maximum(d, ((x - ax) * nx + (y - ay) * ny) / norme)
    return 1 - smooth(-bord, bord, d)

def shard_single(n=256):
    """Un seul éclat pointu, une face plus claire : glace, pierre, métal."""
    x, y = grid(n)
    gauche = _poly(x, y, [(0.06, -0.9), (0.02, 0.85), (-0.3, 0.32), (-0.22, -0.3)])
    droite = _poly(x, y, [(0.06, -0.9), (0.34, -0.06), (0.22, 0.5), (0.02, 0.85)])
    return to_rgba(np.clip(np.maximum(gauche, 0.62 * droite), 0, 1))

def leaf(n=256):
    x, y = grid(n)
    demi = 0.44 * np.clip(1 - (x / 0.86) ** 2, 0, 1) ** 0.9 * (1 - 0.25 * x)
    corps = smooth(-0.025, 0.025, demi - np.abs(y)) * (np.abs(x) < 0.86)
    nervure = np.exp(-np.abs(y) * 60) * 0.45
    tige = np.exp(-np.abs(y) * 40) * ((x > -0.98) & (x <= -0.82))
    return to_rgba(np.clip(corps * (0.9 - nervure) + tige * 0.9, 0, 1))

def feather(n=256):
    x, y = grid(n)
    axe = y - 0.12 * x * x
    demi = 0.3 * np.clip(1 - ((x - 0.05) / 0.85) ** 2, 0, 1) ** 0.7
    barbes = 0.6 + 0.4 * smooth(-0.3, 0.5, np.sin((x - np.abs(axe) * 1.4) * 38))
    corps = smooth(-0.04, 0.04, demi - np.abs(axe)) * barbes * (demi > 0)
    tige = np.exp(-np.abs(axe) * 55) * ((x > -0.97) & (x < 0.8))
    return to_rgba(np.clip(corps * 0.85 + tige, 0, 1))

def frost_flake(n=256):
    """Flocon à six branches : neige et givre."""
    x, y = grid(n); r = np.hypot(x, y); th = np.arctan2(y, x)
    a = (th + np.pi / 6) % (np.pi / 3) - np.pi / 6  # replié sur une branche
    u, v = r * np.cos(a), np.abs(r * np.sin(a))
    branche = (1 - smooth(0.03, 0.065, v)) * (1 - smooth(0.82, 0.9, u))
    for depart, longueur in ((0.34, 0.24), (0.58, 0.18)):
        w = u - depart - v * 0.75  # petite branche en biais
        branche = np.maximum(branche, (1 - smooth(0.025, 0.055, np.abs(w))) * (1 - smooth(longueur * 0.8, longueur, v)))
    coeur = 1 - smooth(0.1, 0.16, r)
    return to_rgba(np.clip(branche + coeur + 0.25 * np.exp(-r * 5), 0, 1))

def rain_drop(n=256):
    """Goutte de pluie qui file : trait vertical fin, plus dense en bas."""
    x, y = grid(n)
    long = smooth(-0.95, 0.75, y) * (1 - smooth(0.8, 0.95, y))
    return to_rgba(np.clip(np.exp(-np.abs(x) * 22) * long * 1.15, 0, 1))

def ash_flake(n=256, seed=17):
    """Flocon de cendre : petite plaque déchiquetée et trouée."""
    x, y = grid(n); r = np.hypot(x, y)
    bruit = fbm(n, 5, seed, 5)
    bord = 0.55 + 0.6 * (fbm(n, 4, seed + 1, 4) - 0.5)
    forme = smooth(-0.04, 0.04, bord - r) * (0.45 + 0.55 * smooth(0.28, 0.55, bruit))
    return to_rgba(np.clip(forme, 0, 1))

NOUVELLES = ("shard_single", "leaf", "feather", "frost_flake", "rain_drop", "ash_flake")

LIBRARY = {
    "glow_soft": (glow_soft, {}), "glow_core": (glow_core, {}), "flare_star4": (flare_star, {"spikes": 4}),
    "flare_star6": (flare_star, {"spikes": 6, "sharp": 55}), "ring_sharp": (ring, {"radius": 0.86, "width": 0.05, "soft": 0.2}),
    "ring_soft": (ring, {"radius": 0.7, "width": 0.22, "soft": 1.0}), "ring_double": (ring_double, {}),
    "shock_gradient": (shock_gradient, {}),
    "crescent_a": (crescent, {"thickness": 0.16, "sweep": 0.985, "streak": 0.0}), "crescent_b": (crescent, {"thickness": 0.10, "sweep": 0.99, "streak": 0.7, "seed": 2}),
    "crescent_c": (crescent, {"thickness": 0.26, "sweep": 0.97, "streak": 0.4, "seed": 3}),
    "slash_streak_a": (slash_streak, {"seed": 1}), "slash_streak_b": (slash_streak, {"seed": 4, "taper": 1.6}),
    "speed_lines": (speed_lines, {}), "lightning_a": (lightning, {"seed": 1}), "lightning_b": (lightning, {"seed": 5, "branches": 6}),
    "lightning_c": (lightning, {"seed": 9, "branches": 3, "jag": 0.12}), "energy_swirl": (energy_swirl, {}),
    "magic_circle": (magic_circle, {}), "crack_ground": (crack_ground, {}), "shard_burst": (shard_burst, {}),
    "vortex_ribbon": (vortex_ribbon, {}), "impact_burst_a": (impact_burst, {"seed": 3}), "impact_burst_b": (impact_burst, {"seed": 8, "rays": 9}),
    "vignette_dark": (vignette_dark, {}), "dust_puff": (dust_puff, {}), "spark_dot": (sparks_dot, {}),
    "streak_trail": (streak_trail, {}), "beam_core": (beam_core, {}),
    "shard_single": (shard_single, {}), "leaf": (leaf, {}), "feather": (feather, {}), "frost_flake": (frost_flake, {}),
    "rain_drop": (rain_drop, {}), "ash_flake": (ash_flake, {}),
    "smoke_flipbook_4x4": (smoke_flipbook, {}), "fire_flipbook_4x4": (fire_flipbook, {}),
}

def build_all(outdir):
    import os
    os.makedirs(outdir, exist_ok=True)
    for name, (fn, kw) in LIBRARY.items():
        save(f"{outdir}/{name}.png", fn(**kw))
    return list(LIBRARY)

def contact_sheet(outdir, out, tile=200):
    import os, glob
    files = sorted(glob.glob(outdir + "/*.png"))
    cols = 8; rows = (len(files) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * tile, rows * tile), (24, 28, 40))
    from PIL import ImageDraw
    d = ImageDraw.Draw(sheet)
    for i, f in enumerate(files):
        im = Image.open(f).convert("RGBA"); im.thumbnail((tile - 6, tile - 6))
        bg = Image.new("RGBA", im.size, (20, 70, 110, 255))  # fond bleu : voir l'alpha teinté
        a = im.split()[3]
        tint = Image.new("RGBA", im.size, (120, 220, 255, 255)); bg.paste(tint, mask=a)
        bg2 = Image.new("RGB", im.size, (20, 24, 36)); bg2.paste(tint.convert("RGB"), mask=a)
        sheet.paste(bg2, ((i % cols) * tile + 3, (i // cols) * tile + 3))
        d.text(((i % cols) * tile + 6, (i // cols) * tile + 4), os.path.basename(f)[:-4], fill=(255, 255, 255))
    sheet.save(out)

if __name__ == "__main__":
    import sys
    names = build_all(sys.argv[1] if len(sys.argv) > 1 else "art/vfx/textures")
    contact_sheet(sys.argv[1] if len(sys.argv) > 1 else "art/vfx/textures", "art/vfx/preview/textures_sheet.png")
    print(len(names), "textures")
