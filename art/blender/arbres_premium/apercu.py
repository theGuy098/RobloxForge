"""Rendu rapide des arbres (Node, trame.js), sans Blender ni file d'attente.

Éclairage volontairement proche de Roblox : soleil + ambiance, pas de rebond. Même cadrage que la référence.
"""
import json
import math
import os
import subprocess
import tempfile

import numpy as np
from PIL import Image, ImageDraw

ICI = os.path.dirname(os.path.abspath(__file__))
SOLEIL = [v / math.sqrt(0.50**2 + 0.60**2 + 0.66**2) for v in (-0.50, -0.60, 0.66)]
OMBRE = ("Tronc", "Tronc_clair", "Feuilles_milieu")  # seules ces pièces portent une ombre : elle devient tachetée, et coûte trois fois moins
JOUEUR = ((-0.5, 1, 0.9, 2, (70, 110, 80)), (0.5, 1, 0.9, 2, (70, 110, 80)), (0, 3, 2, 2, (46, 110, 190)), (-1.5, 3, 0.9, 2, (235, 200, 160)), (1.5, 3, 0.9, 2, (235, 200, 160)), (0, 4.5, 1.1, 1, (235, 200, 160)))


def lin(c):
    c = np.asarray(c, float) / 255
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def rendre(arbres, W=667, H=1179, vue=35.3, dist=62.0, oeil=4.6, horizon=873 / 1179, ss=2, texture=None, soleil=2.1, ambiant=0.95, x_cam=0.0, joueur=None):
    """arbres : [(Arbre, (x, y), lacet en degrés, palette {rôle: rgb})]. joueur : (x, y) d'un repère de 5 studs."""
    S, T, dec = [], [], 0
    for a, (px, py), lacet, pal in arbres:
        ca, sa = math.cos(math.radians(lacet)), math.sin(math.radians(lacet))
        R = np.array([[ca, -sa, 0], [sa, ca, 0], [0, 0, 1]])
        for role, p in a.pieces.items():
            if not p.I:
                continue
            C = (np.clip(np.array(p.C), 0, 1) ** 2.2)[:, None] * lin(pal[role])
            UV = np.array(p.UV) if p.UV else np.full((len(p.P), 2), -1.0)
            S.append(np.concatenate([np.array(p.P) @ R.T + [px, py, 0], np.array(p.N) @ R.T, C, UV, np.full((len(p.P), 1), float(role in OMBRE))], 1))
            T.append(np.array(p.I) + dec)
            dec += len(p.P)
    if joueur:
        for dx, z, sx, sz, rgb in JOUEUR:
            q = np.array([[joueur[0] + dx + s * sx / 2, joueur[1], z + t * sz / 2] for s, t in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
            S.append(np.concatenate([q, np.tile([-0.3, -0.9, 0.3], (4, 1)), np.tile(lin(rgb), (4, 1)), np.full((4, 2), -1.0), np.ones((4, 1))], 1))
            T.append(np.array([[0, 1, 2], [0, 2, 3]]) + dec)
            dec += 4
    S, T = np.concatenate(S).astype(np.float32), np.concatenate(T).astype(np.float32)
    J = dict(nv=len(S), nt=len(T), W=W * ss, H=H * ss, k=H * ss / vue, dist=dist, oeil=oeil, horizon=horizon, xcam=x_cam, soleil=soleil, ambiant=ambiant, L=SOLEIL)
    with tempfile.TemporaryDirectory() as d:
        f = lambda n: os.path.join(d, n)
        if texture:
            t = np.asarray(Image.open(texture).convert("RGBA"))
            t[..., [0, 3]].tofile(f("t"))
            J.update(tex=f("t"), tw=t.shape[1], th=t.shape[0])
        with open(f("s"), "wb") as h:
            h.write(S.tobytes() + T.tobytes())
        json.dump(J, open(f("j"), "w"))
        subprocess.run(["node", os.path.join(ICI, "trame.js"), f("s"), f("j"), f("o")], check=True)
        im = Image.fromarray(np.fromfile(f("o"), np.uint8).reshape(H * ss, W * ss, 3))
    return im.resize((W, H), Image.LANCZOS) if ss > 1 else im


def cote_a_cote(ims, h=900, legendes=None):
    ims = [i.convert("RGB").resize((round(i.width * h / i.height), h), Image.LANCZOS) for i in ims]
    out = Image.new("RGB", (sum(i.width for i in ims) + 6 * (len(ims) - 1), h), "white")
    x = 0
    for j, i in enumerate(ims):
        out.paste(i, (x, 0))
        if legendes:
            ImageDraw.Draw(out).text((x + 8, 6), legendes[j], fill="white", font_size=18)
        x += i.width + 6
    return out
