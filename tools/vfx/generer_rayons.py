"""Texture des rayons de soleil (Beam) : bande blanche à alpha, déterministe.

Sorties dans art/export/premium/lumiere/ :
  rayon_<v>_256x512.png       version « debout » : source en haut, le rayon se dissipe vers le bas
  rayon_<v>_beam_512x256.png  même image tournée de 90 degrés. NE PAS L'ENVOYER : mesuré en Studio (capture 1113),
                              Roblox mappe l'axe horizontal de l'image EN TRAVERS du rayon (bord dur). Envoyer la version
                              « debout » 256x512 : largeur de l'image = largeur du rayon, haut = source.
  apercu_rayons.png           contrôle visuel sur fond sombre (non envoyé)
Deux variantes : A (voile large, stries douces), B (faisceau plus net, stries marquées).
Usage : python tools/vfx/generer_rayons.py
"""
from pathlib import Path

import numpy as np
from PIL import Image

W, H = 256, 512
OUT = Path(__file__).resolve().parents[2] / "art" / "export" / "premium" / "lumiere"


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def value_noise(rng, nx, ny, xs, ys):
    """Bruit de valeur lissé (interpolation bicubique simple) échantillonné aux points (xs, ys) dans [0, 1]."""
    grid = rng.random((ny + 3, nx + 3))
    gx = xs * nx + 1
    gy = ys * ny + 1
    x0 = np.floor(gx).astype(int)
    y0 = np.floor(gy).astype(int)
    fx = smoothstep(0, 1, gx - x0)
    fy = smoothstep(0, 1, gy - y0)
    a = grid[y0, x0]
    b = grid[y0, x0 + 1]
    c = grid[y0 + 1, x0]
    d = grid[y0 + 1, x0 + 1]
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


def build(variant: str) -> np.ndarray:
    rng = np.random.default_rng(7 if variant == "a" else 19)
    x = (np.arange(W) + 0.5) / W * 2 - 1  # -1 à 1 en travers
    t = (np.arange(H) + 0.5) / H  # 0 (source) à 1 (bas)
    X, T = np.meshgrid(x, t)
    if variant == "a":
        core, widen, density, stria_gain, stria_freq, floor = 0.50, 0.55, 1.15, 0.45, 5, 0.55
    else:
        core, widen, density, stria_gain, stria_freq, floor = 0.34, 0.45, 1.5, 0.85, 9, 0.30
    # Le rayon s'élargit en descendant ; le profil en travers est fondu jusqu'à zéro sur les bords.
    scale = widen + (1 - widen) * T
    u = np.abs(X) / scale
    across = np.exp(-((u / core) ** 2)) * (1 - smoothstep(0.65, 1.0, u))
    # Dense près de la source, se dissipe vers le bas ; départ adouci pour qu'aucun bord dur n'apparaisse en haut.
    along = (1 - T) ** density * smoothstep(0.0, 0.05, T)
    # Stries irrégulières : fines en travers, très étirées sur la longueur, qui dérivent un peu avec la descente.
    drift = X + 0.35 * T
    n1 = value_noise(rng, stria_freq, 2, (drift * 0.5 + 0.5) % 1.0, T)
    n2 = value_noise(rng, stria_freq * 2 + 1, 3, (drift * 0.5 + 0.5) % 1.0, T)
    stria = floor + (1 - floor) * np.clip(0.65 * n1 + 0.35 * n2, 0, 1) ** 1.2
    stria = 1 - stria_gain * (1 - stria)
    alpha = across * along * stria
    # Un peu de grain à grande échelle contre les bandes régulières, puis tramage avant la quantification 8 bits.
    grain = value_noise(rng, 24, 40, (X * 0.5 + 0.5) % 1.0, T)
    alpha = alpha * (0.93 + 0.14 * grain)
    alpha = np.clip(alpha * 0.92, 0, 1)
    alpha = np.clip(alpha + (rng.random(alpha.shape) - 0.5) / 255.0, 0, 1)
    return alpha


def save(alpha: np.ndarray, path: Path):
    a = np.round(alpha * 255).astype(np.uint8)
    rgba = np.dstack([np.full_like(a, 255)] * 3 + [a])
    Image.fromarray(rgba, "RGBA").save(path, optimize=True)


def orbe(size: int = 64) -> np.ndarray:
    """Orbe rond et doux : cœur lumineux étroit dans un halo qui tombe à zéro avant le bord."""
    c = (np.arange(size) + 0.5) / size * 2 - 1
    X, Y = np.meshgrid(c, c)
    r = np.sqrt(X * X + Y * Y)
    halo = np.exp(-((r / 0.42) ** 2))
    core = np.exp(-((r / 0.14) ** 2))
    alpha = np.clip((0.75 * halo + 0.55 * core) * (1 - smoothstep(0.7, 1.0, r)), 0, 1)
    rng = np.random.default_rng(3)
    return np.clip(alpha + (rng.random(alpha.shape) - 0.5) / 255.0, 0, 1)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    save(orbe(), OUT / "orbe_doux_64.png")
    previews = []
    for variant in ("a", "b"):
        alpha = build(variant)
        save(alpha, OUT / f"rayon_{variant}_256x512.png")
        # Rotation de 90 degrés antihoraire : la source (haut) passe à gauche, la longueur devient l'axe horizontal.
        save(np.rot90(alpha, k=1), OUT / f"rayon_{variant}_beam_512x256.png")
        previews.append(alpha)
    # Aperçu : chaque variante sur fond sombre bleu-vert, teinte ambre, deux largeurs côte à côte.
    tint = np.array([255, 205, 140], dtype=np.float32) / 255
    bg = np.array([22, 34, 30], dtype=np.float32) / 255
    tiles = []
    for alpha in previews:
        img = bg[None, None, :] * (1 - alpha[..., None]) + tint[None, None, :] * alpha[..., None]
        tiles.append(img)
    sheet = np.concatenate(tiles, axis=1)
    Image.fromarray((np.clip(sheet, 0, 1) * 255).astype(np.uint8)).save(OUT / "apercu_rayons.png")
    for variant, alpha in zip("ab", previews):
        print(variant, "alpha max %.2f moyen %.3f" % (alpha.max(), alpha.mean()))


if __name__ == "__main__":
    main()
