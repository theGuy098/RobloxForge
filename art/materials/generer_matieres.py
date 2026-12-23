"""Génère 5 matières raccordables de 512 px (couleur, normale, rugosité) et leur aperçu en mosaïque 3 x 3.

Usage :  python art/materials/generer_matieres.py
Sortie (dans ce dossier) :
  <matiere>_color.png, <matiere>_normal.png (convention OpenGL, Y+ vers le haut), <matiere>_roughness.png
  apercu_<matiere>_3x3.png : la couleur répétée 3 x 3 pour vérifier qu'on ne voit pas le raccord
  rapport_raccord.txt      : écart moyen au raccord comparé à l'écart moyen ailleurs dans l'image
Tout est périodique par construction (bruit filtré dans l'espace de Fourier, cellules de Voronoï avec
repliement, motifs dont le nombre de répétitions divise 512) : aucun raccord. Aucun envoi à Roblox ici.
Matières : herbe, paves, tuiles, enduit, bois. Graine fixe : résultat identique à chaque lancement.
"""
import os
import numpy as np
from PIL import Image

SIZE = 512
OUT = os.path.dirname(os.path.abspath(__file__))


def rng(seed):
    return np.random.default_rng(seed)


def pnoise(seed, beta=2.0, sx=1.0, sy=1.0, size=SIZE, fmin=4):
    """Bruit périodique normalisé dans [0, 1] : spectre en 1/f^beta, étiré par (sx, sy)."""
    r = rng(seed)
    fx = np.fft.fftfreq(size)[None, :] * sx
    fy = np.fft.fftfreq(size)[:, None] * sy
    f = np.sqrt(fx**2 + fy**2)
    f[0, 0] = 1.0
    amp = 1.0 / f**beta
    amp[0, 0] = 0.0
    # Pas de variation plus lente que `fmin` périodes par motif : sinon une grande tache se répète à l'oeil nu.
    amp[f * size < fmin] = 0.0
    phase = r.uniform(0, 2 * np.pi, (size, size))
    field = np.real(np.fft.ifft2(amp * np.exp(1j * phase)))
    field -= field.min()
    return field / field.max()


def lerp(a, b, t):
    return a + (b - a) * t[..., None]


def color(rgb):
    return np.array(rgb, dtype=np.float32) / 255.0


def voronoi(seed, cells, size=SIZE, jitter=0.4):
    """Cellules de Voronoï périodiques : (distance au centre le plus proche, distance au 2e, identifiant)."""
    r = rng(seed)
    gx, gy = np.meshgrid(np.arange(cells), np.arange(cells))
    px = (gx + 0.5 + r.uniform(-jitter, jitter, gx.shape)) / cells
    py = (gy + 0.5 + r.uniform(-jitter, jitter, gy.shape)) / cells
    ys, xs = (np.arange(size) + 0.5) / size, (np.arange(size) + 0.5) / size
    X, Y = np.meshgrid(xs, ys)
    cx, cy = (X * cells).astype(int), (Y * cells).astype(int)
    d1 = np.full((size, size), 9.0, np.float32)
    d2 = np.full((size, size), 9.0, np.float32)
    ident = np.zeros((size, size), np.int32)
    for oy in (-1, 0, 1):
        for ox in (-1, 0, 1):
            ix, iy = (cx + ox) % cells, (cy + oy) % cells
            wrapx = np.where(cx + ox < 0, -1, np.where(cx + ox >= cells, 1, 0))
            wrapy = np.where(cy + oy < 0, -1, np.where(cy + oy >= cells, 1, 0))
            qx = px[iy, ix] + wrapx
            qy = py[iy, ix] + wrapy
            d = np.sqrt((X - qx) ** 2 + (Y - qy) ** 2) * cells
            closer = d < d1
            d2 = np.where(closer, d1, np.minimum(d2, d))
            ident = np.where(closer, iy * cells + ix, ident)
            d1 = np.where(closer, d, d1)
    return d1, d2, ident


def normal_from_height(h, strength):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5
    n = np.stack([-dx * strength, dy * strength, np.ones_like(h)], axis=-1)  # Y+ vers le haut (OpenGL)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return n * 0.5 + 0.5


def save(name, col, height, rough, strength):
    def img(a):
        return Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8))

    img(col).save(os.path.join(OUT, f"{name}_color.png"))
    img(normal_from_height(height, strength)).save(os.path.join(OUT, f"{name}_normal.png"))
    img(rough).save(os.path.join(OUT, f"{name}_roughness.png"))
    tile = np.tile(col, (3, 3, 1))
    img(tile).save(os.path.join(OUT, f"apercu_{name}_3x3.png"))
    return col


def seam_ratio(col, px=1, py=1):
    """Écart moyen au raccord / écart moyen aux frontières internes de même phase (motif de période px, py).

    Proche de 1 = le raccord ne se distingue pas d'une frontière interne du motif, donc invisible.
    """
    g = col.mean(axis=-1)
    seam_x = np.abs(g[:, 0] - g[:, -1]).mean()
    seam_y = np.abs(g[0, :] - g[-1, :]).mean()
    inner_x = np.mean([np.abs(g[:, k] - g[:, k - 1]).mean() for k in range(px, SIZE, px)])
    inner_y = np.mean([np.abs(g[k, :] - g[k - 1, :]).mean() for k in range(py, SIZE, py)])
    return (seam_x + seam_y) / (inner_x + inner_y), (inner_x + inner_y) / 2


def herbe():
    """Herbe sans motif isolé : aucune tache, aucun seuil. Brins fins, grain, et une variation large de faible contraste."""
    broad = pnoise(1, 1.4, fmin=3)  # variation large (quelques périodes), douce
    blades = pnoise(2, 1.0, sx=0.45, sy=1.3, fmin=10)  # brins étirés, échelle fine : rien ne se détache
    fine = pnoise(3, 0.8, fmin=16)
    dark, light = color((54, 88, 40)), color((112, 146, 64))
    t = np.clip(0.5 + 1.1 * (blades - 0.5) + 0.8 * (fine - 0.5) + 0.3 * (broad - 0.5), 0, 1)
    col = lerp(np.broadcast_to(dark, (SIZE, SIZE, 3)), np.broadcast_to(light, (SIZE, SIZE, 3)), t)
    h = 0.6 * blades + 0.4 * fine
    rough = np.clip(0.86 + 0.08 * (fine - 0.5), 0, 1)
    return col, h, rough, 2.5


def paves():
    d1, d2, ident = voronoi(11, 8, jitter=0.32)
    edge = np.clip((d2 - d1) * 7.0, 0, 1)  # 0 au joint, 1 au coeur de la pierre
    r = rng(12)
    tint = r.uniform(0, 1, 64)[ident]
    warm, cool, brown = color((150, 132, 108)), color((128, 126, 122)), color((112, 96, 80))
    stone = lerp(lerp(cool, warm, tint), np.broadcast_to(brown, (SIZE, SIZE, 3)), np.clip(pnoise(13, 2.5) * 0.7, 0, 1))
    grain = pnoise(14, 1.0)
    stone = stone * (0.84 + 0.3 * grain)[..., None]
    mortar = lerp(color((66, 60, 54)), color((88, 80, 70)), pnoise(15, 1.2))
    col = lerp(mortar, stone, np.clip(edge * 1.4, 0, 1))
    shade = (0.9 + 0.2 * edge)[..., None]
    col = col * shade
    h = np.clip(edge * 1.3, 0, 1) * (0.8 + 0.2 * pnoise(16, 1.5)) + 0.08 * grain
    rough = lerp(np.full((SIZE, SIZE, 1), 0.97), np.full((SIZE, SIZE, 1), 0.78), edge)[..., 0]
    return col, h, rough, 5.0


def tuiles():
    """Tuiles rondes en écailles : rangées décalées, chaque rangée recouvre la suivante, ombre portée dessous."""
    cols, rows = 8, 16  # 8 tuiles par rangée, 16 rangées de 32 px : divisent 512
    tw, th = SIZE // cols, SIZE // rows
    length, cap = 50, 18  # longueur du rectangle de la tuile (th + cap), hauteur de l'arrondi du bas
    ys, xs = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32)
    r = rng(21)
    tints = r.uniform(0, 1, (rows, cols))
    mottle = pnoise(22, 1.6)
    speck = pnoise(23, 0.9)
    a, b, c = color((150, 64, 42)), color((184, 98, 60)), color((118, 52, 40))
    col = np.broadcast_to(color((60, 30, 24)), (SIZE, SIZE, 3)).copy()  # fond : joint sombre
    height = np.zeros((SIZE, SIZE), np.float32)
    # Toile non périodique en hauteur : rangées -2 à rows+1 (les rangées hors cadre reprennent celles du cycle),
    # du bas vers le haut : la rangée haute recouvre la basse. Le cadre est donc raccordé en hauteur.
    for rr in range(rows + 1, -3, -1):
        row = rr % rows
        cy0 = rr * th + th  # bas du rectangle de la tuile
        for cx_i in range(cols):
            cx = cx_i * tw + tw / 2 + (row % 2) * (tw / 2)
            dx = ((xs - cx + SIZE / 2) % SIZE) - SIZE / 2
            dy = ys - cy0
            half = tw / 2 - 1.2
            rect = (np.abs(dx) <= half) & (dy <= 0) & (dy >= -length)
            ell = ((dx / half) ** 2 + (np.maximum(dy, 0) / cap) ** 2 <= 1) & (dy > 0)
            mask = rect | ell
            # Ombre portée sur ce qui est dessous (décalée vers le bas).
            sh = ((dx / (half + 2)) ** 2 + (np.maximum(dy - 5, 0) / (cap + 3)) ** 2 <= 1) & (dy > -4) & (dy - 5 > -4) & ~mask
            col[sh] *= 0.55
            t = tints[row, cx_i]
            base = lerp(lerp(c, a, np.full((1,), np.clip(t * 1.6, 0, 1))), b, np.full((1,), np.clip((t - 0.55) * 2.0, 0, 1)))[0]
            v = np.clip((dy + length) / (length + cap), 0, 1)  # 0 en haut de la tuile, 1 au bout arrondi
            edge = np.clip(1 - np.abs(dx) / half, 0, 1)
            light = (0.62 + 0.5 * v) * (0.7 + 0.3 * np.clip(edge * 6, 0, 1))
            tone = (0.88 + 0.26 * mottle + 0.08 * speck)[..., None]
            tile_col = base[None, None, :] * (light * tone[..., 0])[..., None]
            col[mask] = tile_col[mask]
            height[mask] = (v * (0.5 + 0.5 * np.clip(edge * 5, 0, 1)))[mask]
    moss = np.clip((pnoise(24, 1.0) - 0.74) * 5.0, 0, 0.5) * np.clip(pnoise(25, 1.6, fmin=6) * 1.6, 0, 1)
    col = lerp(col, np.broadcast_to(color((84, 100, 52)), col.shape), moss * 0.55)
    rough = np.clip(0.8 + 0.12 * mottle, 0, 1)
    return col, height, rough, 4.0


def enduit():
    """Enduit sans tache ni fissure isolée : grain fin et variation large de faible contraste."""
    broad = pnoise(31, 1.5, fmin=3)
    mid = pnoise(32, 1.2, fmin=12)
    fine = pnoise(33, 0.5, fmin=24)
    a, b = color((224, 206, 172)), color((206, 184, 148))
    col = lerp(np.broadcast_to(a, (SIZE, SIZE, 3)), np.broadcast_to(b, (SIZE, SIZE, 3)), np.clip(0.5 + 0.5 * (broad - 0.5), 0, 1))
    col = col * (0.95 + 0.07 * (mid - 0.5) + 0.05 * (fine - 0.5))[..., None]
    h = 0.5 * mid + 0.5 * fine
    rough = np.clip(0.85 + 0.08 * (fine - 0.5), 0, 1)
    return col, h, rough, 2.0


def bois():
    """Planches verticales (8 par motif), deux planches bout à bout par colonne, fil et nodosités propres à chaque pièce."""
    planks, segments = 8, 2
    pw, sl = SIZE // planks, SIZE // segments
    ys, xs = np.mgrid[0:SIZE, 0:SIZE]
    r = rng(41)
    offsets = r.integers(0, sl, planks)  # décalage des joints de bout, par colonne
    seg = ((ys - offsets[xs // pw]) % SIZE) // sl  # numéro de segment dans la colonne
    idx = (xs // pw) * segments + seg
    u = (xs % pw) / pw
    tone = r.uniform(0, 1, planks * segments)[idx]
    phase = r.uniform(0, 1, planks * segments)[idx]
    freq = r.uniform(3, 7, planks * segments)[idx]
    warp = pnoise(42, 2.0, sx=1.0, sy=0.3) * 2.0 - 1.0
    ring = np.sin((u * freq + phase * 6 + warp * 3.5) * np.pi * 2) * 0.5 + 0.5
    streak = pnoise(43, 0.9, sx=1.0, sy=0.05)
    pore = pnoise(44, 0.6, sx=1.0, sy=0.12)
    knot = 0.0
    light, dark = color((176, 128, 80)), color((84, 54, 32))
    mix = np.clip(0.08 + 0.62 * tone + 0.3 * ring + 0.22 * streak, 0, 1)
    base = lerp(np.broadcast_to(dark, (SIZE, SIZE, 3)), np.broadcast_to(light, (SIZE, SIZE, 3)), mix)
    base = base * (0.84 + 0.22 * pore)[..., None]
    side = np.clip(np.minimum(u, 1 - u) * 22, 0, 1)
    seg_pos = ((ys - offsets[xs // pw]) % SIZE) % sl
    butt = np.clip(np.minimum(seg_pos, sl - 1 - seg_pos) / 1.5, 0, 1)
    gap = np.minimum(side, butt)
    col = base * (0.3 + 0.7 * gap)[..., None]
    h = gap * (0.6 + 0.25 * ring + 0.15 * pore)
    rough = np.clip(0.74 + 0.16 * pore, 0, 1)
    return col, h, rough, 3.5


PERIODES = {"herbe": (1, 1), "paves": (1, 1), "tuiles": (32, 32), "enduit": (1, 1), "bois": (64, 1)}
MATIERES = {"herbe": herbe, "paves": paves, "tuiles": tuiles, "enduit": enduit, "bois": bois}


def main():
    lines = ["matière ; écart au raccord / écart aux frontières internes de même phase (1 = invisible) ; écart interne moyen"]
    for name, make in MATIERES.items():
        col, h, rough, strength = make()
        col = np.clip(col.astype(np.float32), 0, 1)
        save(name, col, h.astype(np.float32), rough.astype(np.float32), strength)
        ratio, inner = seam_ratio(col, *PERIODES[name])
        lines.append(f"{name} ; {ratio:.2f} ; {inner:.4f}")
        print(lines[-1])
    with open(os.path.join(OUT, "rapport_raccord.txt"), "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")


if __name__ == "__main__":
    main()
