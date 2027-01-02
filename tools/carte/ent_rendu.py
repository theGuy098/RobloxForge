"""Petit rendu sans Blender des entrées de donjon (ent_) : projection en perspective, tri des faces par distance.
Repère Roblox (y en haut). `scene(ax, faces, couleurs, oeil, cible)` dessine dans un axe matplotlib."""
import numpy as np
import matplotlib
matplotlib.use("Agg")
from matplotlib.collections import PolyCollection


def boite(cx, cy, cz, sx, sy, sz, lacet=0.0, pente=0.0):
    """12 triangles d'une boîte ; lacet et pente comme CFrame.Angles(0, lacet) puis (pente, 0, 0)."""
    p = np.array([[i, j, k] for i in (-1, 1) for j in (-1, 1) for k in (-1, 1)], float) * [sx / 2, sy / 2, sz / 2]
    a, b = np.radians(lacet), np.radians(pente)
    ry = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])
    rx = np.array([[1, 0, 0], [0, np.cos(b), -np.sin(b)], [0, np.sin(b), np.cos(b)]])
    p = p @ (ry @ rx).T + [cx, cy, cz]
    q = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    return np.array([p[list(t)] for f in q for t in ((f[0], f[1], f[2]), (f[0], f[2], f[3]))])


def scene(ax, faces, couleurs, oeil, cible, focale=1.2, fond="#bcd3e8", rapport=1.5):
    oeil, cible = np.array(oeil, float), np.array(cible, float)
    f = cible - oeil
    f /= np.linalg.norm(f)
    d = np.cross(f, [0, 1, 0])
    d /= np.linalg.norm(d)
    h = np.cross(d, f)
    v = faces - oeil
    z = v @ f
    devant = (z > 2).all(1)
    v, z, couleurs, faces = v[devant], z[devant], couleurs[devant], faces[devant]
    xy = np.stack([v @ d, v @ h], -1) / z[..., None] * focale
    dedans = (np.abs(xy[..., 0]).min(1) < rapport) & (np.abs(xy[..., 1]).min(1) < 1.0)
    xy, z, couleurs, faces = xy[dedans], z[dedans], couleurs[dedans], faces[dedans]
    n = np.cross(faces[:, 1] - faces[:, 0], faces[:, 2] - faces[:, 0])
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    lum = 0.45 + 0.55 * np.abs(n @ (np.array([0.4, 0.8, 0.45]) / 1.0))
    c = np.clip(couleurs * lum[:, None] / 255, 0, 1)
    ordre = np.argsort(-z.mean(1))
    ax.set_facecolor(fond)
    ax.add_collection(PolyCollection(xy[ordre], facecolors=c[ordre], edgecolors=c[ordre], linewidths=0.2))
    ax.set_xlim(-rapport, rapport)
    ax.set_ylim(-1.0, 1.0)
    ax.set_aspect("equal")
    ax.set_xticks([])
    ax.set_yticks([])
