"""Planche de jugement du relief : carte ombrée et cinq profils. Sortie : docs/captures/terrain_monde/planche_relief.jpg.

Les profils sont à la vraie proportion verticale x 3 ; chaque bande grise au-dessus d'un sommet cite sa hauteur.
"""
import json
import os

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
import numpy as np  # noqa: E402
from scipy import ndimage as ndi  # noqa: E402

RACINE = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
SORTIE = os.path.join(RACINE, "simulations", "carte", "sortie")
E = 33000.0
H = np.load(os.path.join(SORTIE, "hauteur.npy")).astype(float) * 0.5
EAU = np.load(os.path.join(SORTIE, "eau.npy"))
C = 2 * E / (H.shape[0] - 1)
STOPS = [(0, (126, 156, 98)), (200, (166, 176, 116)), (500, (190, 165, 120)), (900, (150, 126, 106)), (1400, (152, 147, 147)), (1900, (236, 239, 246)), (2800, (255, 255, 255))]
PROFILS = [  # nom, trajet (x, z), ce qu'il faut y voir
    ("Du Val d'Aube au Mont Ardent", [(-4500, 7150), (-250, 7150), (3000, 6500), (11000, 5250), (15000, 5250)]),
    ("Auréval, lac Miroir, chaîne du nord, mer", [(-1000, 1500), (-1000, -3000), (-4500, -6500), (-9000, -14000), (-9000, -27500)]),
    ("De Vigile à la cathédrale, puis la jungle", [(4000, -21900), (7000, -20400), (11000, -19400), (11000, -17100), (9500, -16500), (16000, -11000), (27000, -8250)]),
    ("Route de l'Ouest : steppes, chaîne, côte de Mareval", [(-1000, -1000), (-9000, -2500), (-19000, -4300), (-27450, 1000), (-30500, 1200)]),
    ("Midi : col, dunes de Cantelame, rivage", [(-2950, 5050), (-4500, 11500), (-1500, 20300), (2500, 24500), (4000, 28500)]),
]


def lire(a, x, z, order=1):
    return ndi.map_coordinates(a, [(np.asarray(z) + E) / C, (np.asarray(x) + E) / C], order=order, mode="nearest")


def ombrer(n=1600):
    xs = np.linspace(-E, E, n)
    Z, X = np.meshgrid(xs, xs, indexing="ij")
    h, w = lire(H, X, Z, 3), lire(EAU, X, Z, 0)
    gz, gx = np.gradient(h, 2 * E / n)
    lum = 0
    for az, al, part in ((315, 40, 0.75), (45, 60, 0.25)):
        a, b = np.radians(az), np.radians(al)
        lum = lum + part * np.clip((-1.4 * gx * np.sin(a) * np.cos(b) + 1.4 * gz * np.cos(a) * np.cos(b) + np.sin(b)) / np.sqrt(1.96 * (gx**2 + gz**2) + 1), 0, 1)
    rgb = np.stack([np.interp(h, [a for a, _ in STOPS], [c[i] for _, c in STOPS]) for i in range(3)], -1) * (0.27 + lum[..., None])
    rgb[(h < 0) | (w == 2) | (w == 3)] = (70, 118, 158)
    return np.clip(rgb, 0, 255).astype(np.uint8)


def main():
    officiel = json.load(open(os.path.join(RACINE, "docs", "refonte", "donnees", "carte_orrevane.json"), encoding="utf-8"))
    routes = json.load(open(os.path.join(RACINE, "docs", "carte", "routes.json"), encoding="utf-8"))
    fig = plt.figure(figsize=(20, 12.4), dpi=100, facecolor="#f6f3ec")
    ax = fig.add_axes([0.01, 0.02, 0.585, 0.94])
    ax.imshow(ombrer(), extent=[-E, E, E, -E])
    for r in routes.values():
        p = np.array(r["points"])
        ax.plot(p[:, 0], p[:, 1], color="#5b2c12", lw=1.5 if r["type"] == "principale" else 0.9)
    for v in officiel["villes"]:
        ax.plot(v["x"], v["z"], "o", color="#c0392b", ms=5, mec="white", mew=0.8)
        ax.text(v["x"] + 450, v["z"] - 350, v["nom"], fontsize=9, color="#1d1a16", bbox={"fc": "white", "alpha": 0.72, "ec": "none", "pad": 1.2})
    couleurs = ["#8e24aa", "#0b5fa5", "#b8860b", "#00695c", "#c2185b"]
    for k, (nom, trajet) in enumerate(PROFILS):
        p = np.array(trajet, float)
        ax.plot(p[:, 0], p[:, 1], "--", color=couleurs[k], lw=1.8)
        ax.text(p[0, 0], p[0, 1], str(k + 1), fontsize=11, color="white", ha="center", va="center", bbox={"fc": couleurs[k], "ec": "none", "boxstyle": "circle,pad=0.25"})
    ax.set_xlim(-31500, 31500)
    ax.set_ylim(29500, -29500)
    ax.axis("off")
    ax.set_title("Continent d'Orrevane : relief ombré, 18 routes, 14 villes, tracé des cinq profils", fontsize=13)
    for k, (nom, trajet) in enumerate(PROFILS):
        p = np.array(trajet, float)
        s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))])
        t = np.arange(0, s[-1], 40.0)
        h = lire(H, np.interp(t, s, p[:, 0]), np.interp(t, s, p[:, 1]), 3)
        b = fig.add_axes([0.64, 0.815 - k * 0.19, 0.345, 0.14])
        b.fill_between(t / 1000, np.minimum(h, 0) - 200, h, color="#8d8f6a", lw=0)
        b.fill_between(t / 1000, np.minimum(h, 0), 0, where=h < 0, color="#467a9e", lw=0)
        b.plot(t / 1000, h, color=couleurs[k], lw=1.2)
        b.axhspan(1400, 1600, color="#9db4c8", alpha=0.25, lw=0)
        b.set_ylim(-120, 2950)
        b.set_xlim(0, t[-1] / 1000)
        i = int(h.argmax())
        b.annotate(f"{h[i]:.0f}", (t[i] / 1000, h[i]), textcoords="offset points", xytext=(0, 4), ha="center", fontsize=9)
        b.set_title(f"{k + 1}. {nom}", fontsize=10, loc="left", color=couleurs[k])
        b.tick_params(labelsize=8)
        b.set_facecolor("#fbfaf6")
        if k == 4:
            b.set_xlabel("distance (milliers de studs) ; hauteur en studs ; bande bleue : mer de nuages", fontsize=9)
    dossier = os.path.join(RACINE, "docs", "captures", "terrain_monde")
    os.makedirs(dossier, exist_ok=True)
    fig.savefig(os.path.join(dossier, "planche_relief.jpg"), pil_kwargs={"quality": 88})


if __name__ == "__main__":
    main()
