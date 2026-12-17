"""Textures propres à chacune des 108 pièces d'armure (PNG 256x256, répétables sans couture).
Chaque pièce combine : un tissage / grain / métal martelé selon la matière, un motif gravé propre à son
thème (fissures de braise, facettes de givre, zigzags de foudre, volutes d'ombre, rayons, gouttes, vagues,
nervures, strates, plaques, runes, bulles) et une variation tirée de son numéro.
Sortie : art/armor/textures/<id>.png, puis src/shared/data/ArmorTextures.lua (identifiants Roblox une fois
les images envoyées avec tools/assets/upload.py armor).
Usage : python3 -m tools.armor.textures"""
import json
import os
import zlib
import numpy as np
from PIL import Image
from . import spec
from .blender_export import PAL, BASE  # palettes (sRGB 0-1) partagées avec les maillages

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
OUT = os.path.join(ROOT, "art", "armor", "textures")
N = 256
yy, xx = np.mgrid[0:N, 0:N] / N  # coordonnées 0..1 (périodiques)
TAU = 2 * np.pi


def periodic_noise(rng, octaves=4):
    """Bruit périodique : somme de sinusoïdes à fréquences entières (donc sans couture)."""
    out = np.zeros((N, N))
    for o in range(octaves):
        for _ in range(3):
            fx, fy = rng.integers(1, 3 * (o + 1) + 2, 2)
            out += np.sin(TAU * (fx * xx + fy * yy) + rng.uniform(0, TAU)) / (o + 1)
    out -= out.min()
    return out / out.max()


def motif(theme, rng):
    """Masque (0..1) du motif gravé du thème."""
    if theme == "braise":  # fissures incandescentes
        n = periodic_noise(rng, 3)
        return np.clip(1 - np.abs(n - 0.5) * 22, 0, 1)
    if theme == "givre":  # facettes cristallines
        a = np.abs(np.sin(TAU * (3 * xx + 2 * yy))) * np.abs(np.sin(TAU * (2 * xx - 3 * yy)))
        return np.clip(1 - a * 6, 0, 1)
    if theme == "foudre":  # zigzags
        z = np.abs(((xx * 4 + np.abs(((yy * 6) % 1) - 0.5) * 0.9) % 1) - 0.5)
        return np.clip(1 - z * 30, 0, 1)
    if theme == "ombre":  # volutes
        n = np.sin(TAU * (xx * 2 + 0.3 * np.sin(TAU * yy * 3))) * np.sin(TAU * (yy * 2 + 0.3 * np.sin(TAU * xx * 3)))
        return np.clip(1 - np.abs(n) * 8, 0, 1)
    if theme == "lumiere":  # rayons
        return np.clip(np.abs(np.sin(TAU * (xx * 6))) ** 12 * np.abs(np.sin(TAU * yy * 2)), 0, 1)
    if theme == "sang":  # gouttes qui coulent
        d = np.exp(-(((xx * 5) % 1 - 0.5) ** 2) * 60) * (np.sin(TAU * yy * 2) > 0.2)
        return np.clip(d, 0, 1)
    if theme == "vent":  # vagues
        return np.clip(1 - np.abs(np.sin(TAU * (yy * 7 + 0.15 * np.sin(TAU * xx * 2)))) * 6, 0, 1)
    if theme == "nature":  # nervures de feuille
        v = np.abs(((xx * 6 + np.abs(((yy * 8) % 1) - 0.5) * 0.7) % 1) - 0.5)
        return np.clip(1 - v * 10, 0, 1) * 0.8
    if theme == "pierre":  # strates
        n = periodic_noise(rng, 2)
        return np.clip(1 - np.abs(np.sin(TAU * (yy * 6 + n * 0.6))) * 5, 0, 1) * 0.7
    if theme == "acier":  # plaques rivetées
        g = (np.abs(np.sin(TAU * xx * 4)) < 0.04) | (np.abs(np.sin(TAU * yy * 4)) < 0.04)
        return g.astype(float)
    if theme == "arcane":  # runes en cercles
        r = np.sqrt((((xx * 3) % 1) - 0.5) ** 2 + (((yy * 3) % 1) - 0.5) ** 2)
        return np.clip(1 - np.abs(r - 0.32) * 40, 0, 1) + np.clip(1 - np.abs(r - 0.18) * 50, 0, 1) * 0.7
    # venin : bulles
    r = np.sqrt((((xx * 5) % 1) - 0.5) ** 2 + (((yy * 5) % 1) - 0.5) ** 2)
    return np.clip(1 - np.abs(r - 0.28) * 30, 0, 1)


def surface(material, rng):
    """Valeur 0..1 de la matière : tissage, grain de cuir ou métal brossé."""
    n = periodic_noise(rng, 5)
    if material == "tissu":
        weave = 0.5 + 0.5 * np.sin(TAU * xx * 48) * np.sin(TAU * yy * 48)
        brocade = 0.5 + 0.5 * np.sin(TAU * (xx + yy) * 6) * np.sin(TAU * (xx - yy) * 6)
        return 0.55 * weave + 0.25 * brocade + 0.2 * n
    if material == "cuir":
        grain = periodic_noise(rng, 6)
        stitch = (np.abs(np.sin(TAU * yy * 2)) < 0.02) * (np.sin(TAU * xx * 24) > 0)
        return np.clip(0.7 * grain + 0.3 * n - 0.35 * stitch, 0, 1)
    brushed = 0.5 + 0.5 * np.sin(TAU * yy * 90 + n * 8)
    rivet = np.exp(-(((xx * 4) % 1 - 0.5) ** 2 + ((yy * 4) % 1 - 0.5) ** 2) * 900)
    return np.clip(0.45 * brushed + 0.4 * n + 0.35 * rivet, 0, 1)


def make(piece_id, material, theme, index):
    rng = np.random.default_rng(zlib.crc32(f"{material}/{theme}/{index}".encode()))
    pal = PAL[theme]
    base = np.array(BASE[material]) * (0.5 if material != "plaque" else 0.78) + np.array(pal[0]) * (0.45 if material != "plaque" else 0.22)
    surf = surface(material, rng)
    m = motif(theme, rng)
    img = base[None, None, :] * (0.7 + 0.5 * surf[:, :, None])
    trim = np.array(pal[1])
    glow = np.array(pal[2])
    # motif gravé : liseré d'accent, avec lueur pour les thèmes lumineux
    glowing = theme in ("braise", "foudre", "lumiere", "arcane", "venin", "givre", "sang")
    img = img * (1 - 0.55 * m[:, :, None]) + trim[None, None, :] * 0.55 * m[:, :, None]
    if glowing:
        img = img + glow[None, None, :] * 0.35 * (m[:, :, None] ** 2)
    # bandes de bordure répétées : numéro de la pièce -> position/épaisseur légèrement différentes
    band = (np.abs(((yy * 2 + index * 0.07) % 1) - 0.5) > 0.47).astype(float)
    img = img * (1 - 0.5 * band[:, :, None]) + np.array([0.84, 0.69, 0.31])[None, None, :] * 0.5 * band[:, :, None]
    return (np.clip(img, 0, 1) * 255).astype(np.uint8)


def main():
    os.makedirs(OUT, exist_ok=True)
    ids = {}
    for mat in spec.MATERIALS:
        for slot in spec.SLOTS:
            for i, theme in enumerate(spec.THEMES, 1):
                pid = f"armure_{mat}_{slot}_{i:02d}"
                # le slot décale la graine : casque, plastron et bottes d'une tenue ne sont pas identiques
                Image.fromarray(make(pid, mat, theme, i + spec.SLOTS.index(slot) * 31)).save(os.path.join(OUT, pid + ".png"))
                ids[pid] = True
    # Lua : un identifiant Roblox par pièce dès que les images sont envoyées.
    ids_path = os.path.join(ROOT, "art", "armor", "texture_ids.json")
    sent = json.load(open(ids_path)) if os.path.exists(ids_path) else {}
    lines = ["--!strict",
             "-- GÉNÉRÉ par tools/armor/textures.py : ne pas modifier à la main.",
             "-- Textures propres à chaque pièce (art/armor/textures). `ids` ne contient que celles déjà envoyées",
             "-- sur Roblox (art/armor/texture_ids.json) ; sans identifiant, la pièce garde sa matière Roblox.",
             "", "local ArmorTextures = {}", "", "ArmorTextures.ids = {} :: { [string]: string }"]
    for pid in sorted(sent):
        if pid in ids:
            lines.append(f'ArmorTextures.ids["{pid}"] = "{sent[pid]}"')
    lines += ["", "return ArmorTextures", ""]
    open(os.path.join(ROOT, "src", "shared", "data", "ArmorTextures.lua"), "w").write("\n".join(lines))
    print(len(ids), "textures,", len([p for p in sent if p in ids]), "avec identifiant")


if __name__ == "__main__":
    main()
