"""Dessine les textures de l'eau (art/eau/*.png), répétables le long du courant (axe X de l'image).

courant.png : filets clairs étirés dans le sens du courant (blanc + alpha), fondus sur les deux bords.
rive.png    : haut-fond sable et galets, plein côté rive (haut de l'image), fondu vers le milieu.
ecume.png   : dentelle d'écume (blanc + alpha).
Usage : python tools/eau/textures_eau.py
"""
import numpy as np
from pathlib import Path
from PIL import Image
from scipy.ndimage import gaussian_filter

OUT = Path(__file__).resolve().parents[2] / "art" / "eau"
ENVOI = OUT.parents[0] / "export" / "envoi" / "eau"
W, H = 512, 256
rng = np.random.default_rng(1207)


def bruit(w, h, fx, fy, octaves=4, graine=0):
    """Bruit périodique par spectre filtré : fx, fy = fréquence dominante en cycles par image."""
    r = np.random.default_rng(graine)
    s = np.zeros((h, w))
    kx = np.fft.fftfreq(w) * w
    ky = np.fft.fftfreq(h) * h
    gx, gy = np.meshgrid(kx, ky)
    for o in range(octaves):
        m = 2 ** o
        d = np.hypot(gx / (fx * m), gy / (fy * m))
        filtre = np.exp(-((d - 1) ** 2) / 0.12)
        n = np.real(np.fft.ifft2(np.fft.fft2(r.standard_normal((h, w))) * filtre))
        s += n / n.std() / m
    return s / s.std()


def doux(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def sauver(nom, rgb, alpha):
    img = np.dstack([np.clip(rgb, 0, 1), np.clip(alpha, 0, 1)[..., None]])
    im = Image.fromarray((img * 255 + 0.5).astype(np.uint8), "RGBA")
    im.save(OUT / nom)
    # Un Beam lit la HAUTEUR de l'image le long de son trajet (vu dans Studio) : on envoie donc l'image tournée,
    # bord « haut » (la terre, pour rive) à gauche.
    im.transpose(Image.Transpose.TRANSPOSE).save(ENVOI / f"eau_{nom[:-4]}_v2.png")


OUT.mkdir(parents=True, exist_ok=True)
ENVOI.mkdir(parents=True, exist_ok=True)
v = (np.arange(H) + 0.5)[:, None] / H  # 0 en haut, 1 en bas
bord = doux(0, 0.22, v) * doux(0, 0.22, 1 - v)

# Courant : crêtes fines là où deux champs s'annulent (réseau de lumière), étirées dans le sens de l'eau.
a = bruit(W, H, 5, 9, 3, 1)
b = bruit(W, H, 4, 11, 3, 2)
crete = np.exp(-(np.abs(a) / 0.16) ** 1.4) * 0.6 + np.exp(-(np.abs(a * 0.6 + b) / 0.14) ** 1.4) * 0.6
plages = doux(-0.3, 1.1, bruit(W, H, 2, 3, 2, 3))
courant = np.clip(crete, 0, 1) * (0.15 + 0.85 * plages) * bord
# Adouci : sans cela les crêtes ressemblent à des éclairs.
courant = 0.55 * gaussian_filter(courant, (1.0, 2.2), mode="wrap") + 0.9 * gaussian_filter(courant, (4, 9), mode="wrap")
sauver("courant.png", np.ones((H, W, 3)), courant)

# Rive : sable, puis galets, sous une eau qui s'épaissit vers le milieu.
sable = np.array([0.70, 0.60, 0.44])
vert = np.array([0.22, 0.40, 0.38])
grain = bruit(W, H, 40, 20, 2, 5)[..., None] * 0.035
yy, xx = np.mgrid[0:H, 0:W]
pts = rng.random((330, 2)) * [W, H]
taille = 0.55 + 1.5 * rng.random(330) ** 2.2  # beaucoup de petits galets, quelques gros
d1 = np.full((H, W), 1e9)
ident = np.zeros((H, W), int)
lum = np.zeros((H, W))
for i, (px, py) in enumerate(pts):
    dx = xx - px
    dx = dx - W * np.round(dx / W)
    dy = yy - py
    d = np.hypot(dx * 0.8, dy) / taille[i]
    m = d < d1
    d1[m] = d[m]
    ident[m] = i
    lum[m] = (-(dx * 0.8 + dy) / taille[i] / 9)[m]
ton = 0.70 + 0.42 * rng.random(330)
chaud = rng.random(330)
volume = ton[ident] * (1 + 0.22 * np.clip(lum, -1, 1))
galet = np.dstack([(0.56 + 0.12 * chaud[ident]) * volume, 0.54 * volume, (0.52 - 0.10 * chaud[ident]) * volume])
forme = (1 - doux(6.4, 8.0, d1))[..., None]
creux = (doux(6.4, 7.5, d1) * (1 - doux(7.5, 11.0, d1)))[..., None]  # ombre au pied de chaque galet
part = doux(0.0, 0.40, v + 0.10 * bruit(W, H, 4, 3, 2, 7))[..., None]
fond = sable + grain
fond = fond * (1 - 0.35 * creux * part)
fond = fond * (1 - forme * part * 0.95) + galet * forme * part * 0.95
eau = doux(0.0, 0.9, v)[..., None]
fond = fond * (1 - 0.55 * eau) + vert * 0.55 * eau
ligne = v + 0.07 * bruit(W, H, 3, 2, 3, 9)
alpha = (1 - doux(0.18, 0.95, ligne)) * doux(0.0, 0.06, v)
sauver("rive.png", fond, alpha * 0.9)

# Écume : cellules, bords blancs, trous irréguliers.
e1, e2 = bruit(W, H, 9, 7, 3, 11), bruit(W, H, 14, 10, 3, 12)
dentelle = np.exp(-(np.abs(e1) / 0.28) ** 1.6) + 0.7 * np.exp(-(np.abs(e2) / 0.2) ** 1.6)
ecume = np.clip(dentelle, 0, 1) * doux(-0.5, 0.8, bruit(W, H, 3, 3, 2, 13)) * bord
sauver("ecume.png", np.ones((H, W, 3)), ecume)

planche = Image.new("RGB", (W, H * 3), (14, 60, 74))
for i, n in enumerate(["courant", "rive", "ecume"]):
    im = Image.open(OUT / f"{n}.png")
    planche.paste(im, (0, H * i), im)
planche.save(OUT / "apercu.jpg", quality=90)
print("ok", OUT)
