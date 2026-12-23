"""Mobilier « premium » de gameplay : postes de forge et d'atelier, gisements de récolte, étals, navire, lanternes.

Usage (racine du dépôt, Git Bash) :
    bash tools/verrou_blender.sh "/c/Program Files/Blender Foundation/Blender 5.3/blender.exe" --background \
        --python art/blender/premium/mobilier_premium.py -- --only forge_a [--no-render] [--views face,quart,jeu]

Sorties : art/export/premium/mobilier_premium/<lot>.glb + manifeste.json, art/preview/premium/mobilier_premium/<nom>_<vue>.png
Repère : ancien repère local Roblox des modèles remplacés (origine au sol sous le point d'interaction), avant = -Y Blender = -Z Roblox.
Passage Roblox -> Blender : X_b = -X_r, Y_b = Z_r (fonction rb), car l'import GLB retourne l'avant (voir installer).
"""
import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mp_core import *  # noqa: E402,F403
from mp_core import MODELS, OUT, PREV, PI, TAU, Matrix, Vector, bbox_of, build, export_lot, lerp, model, render_views, snapshot  # noqa: E402,F401


def bez3(p0, p1, p2, p3, t):
    u = 1 - t
    return Vector(p0) * u ** 3 + Vector(p1) * 3 * u * u * t + Vector(p2) * 3 * u * t * t + Vector(p3) * t ** 3


def tone(rgb, k):
    """Éclaircit (k>0) ou assombrit (k<0) une couleur RGB 0-255."""
    return tuple(max(0, min(255, int(v + (255 - v) * k if k > 0 else v * (1 + k)))) for v in rgb)


def bar(m, c, h, r, key="Wood", water=False, sides=8):
    """Tonneau léger : fût renflé, deux cerclages, option dessus d'eau."""
    c = Vector(c)
    m.lathe(key, [(r * 0.84, 0), (r, h * 0.5), (r * 0.84, h)], sides, c)
    rr = r + 0.06
    m.lathe("Trim", [(rr - 0.03, h * 0.5 - 0.1), (rr + 0.05, h * 0.5), (rr - 0.03, h * 0.5 + 0.1)], sides, c, closed=True)
    if water:
        m.disc("Glass", c + Vector((0, 0, h - 0.2)), (0, 0, 1), r * 0.78, sides)


# ================================================================== PosteForge
@model("forge_a", "lot_postes", "Poste de forge : enclume sur billot (pièce Anvil = point d'interaction), foyer ouvert et cheminée, auvent d'ardoise.")
def forge_a(m):
    _forge(m, 1)


@model("forge_b", "lot_postes", "Poste de forge, variante : foyer côté opposé, meule d'aiguisage, épée en cours.")
def forge_b(m):
    _forge(m, -1)


def _forge(m, s):
    rng = random.Random(f"forge{s}")
    m.col(Anvil=(150, 158, 178), Stone=(164, 100, 78), Stone2=(196, 182, 152), Wood=(128, 88, 54), Roof=(70, 84, 110), Roof2=(104, 118, 142),
          Trim=(40, 40, 46), Glow=(255, 150, 60), Glow2=(255, 222, 120), Accent=(122, 74, 48), Glass=(70, 120, 150))
    X = lambda x: s * x  # noqa: E731
    # dalle de travail (assise, évite tout flottement)
    m.box("Stone2", (X(2.5), -0.5, 0.1), (15.6, 11.2, 0.22), taper=0.98)
    m.box("Wood", (X(2.5), -0.5, 0.16), (14.6, 10.2, 0.2), taper=0.98)
    # ossature : 4 poteaux, pieds de pierre, sablières, aisseliers
    posts = [(9, -4, 8.4), (-4, -4, 8.4), (9, 5, 9.9), (-4, 5, 9.9)]
    for x, y, h in posts:
        m.box("Stone", (X(x), y, 0.4), (1.5, 1.5, 0.6), taper=0.8)
        m.box("Wood", (X(x), y, h / 2 + 0.3), (0.85, 0.85, h - 0.2), taper=(0.9, 0.9))
    m.box("Wood", (X(2.5), -4, 8.2), (14.4, 0.6, 0.65))
    m.box("Wood", (X(2.5), 5, 9.7), (14.4, 0.6, 0.65))
    for x in (9, -4):
        m.beam("Wood", (X(x), -4, 8.2), (X(x), 5, 9.7), 0.6, 0.6)
    for x, y, dx, dy, z in ((9, -4, -2.1, 0, 8.2), (-4, -4, 2.1, 0, 8.2), (9, 5, -2.1, 0, 9.7), (-4, 5, 2.1, 0, 9.7)):
        m.beam("Wood", (X(x), y, z - 2.0), (X(x + dx), y, z), 0.4, 0.4)
    # toit d'ardoise : 5 rangs en gradins, deux tons, faîtière
    for i in range(5):
        t = (i + 0.5) / 5
        y = -6.2 + t * 11.6
        z = 8.55 + t * 2.0 + 0.2
        m.box("Roof" if i % 2 == 0 else "Roof2", (X(2.5), y, z), (16.2, 2.75, 0.34), rx=0.2)
    m.box("Wood", (X(2.5), 5.45, 10.85), (16.4, 0.7, 0.5))
    m.box("Wood", (X(2.5), -6.35, 8.5), (16.4, 0.3, 0.7))
    # foyer : table de pierre, bord de braises, hotte et cheminée qui traverse le toit
    hx, hy = 6, 1
    m.box("Stone", (X(hx), hy, 1.5), (5.2, 5.0, 3.0), taper=0.97)
    m.box("Stone2", (X(hx), hy, 1.05), (5.6, 5.4, 0.28))
    m.box("Stone2", (X(hx), hy, 3.0), (5.6, 5.4, 0.3))
    for sx, sy, w, d in ((0, -2.4, 5.0, 0.5), (0, 2.4, 5.0, 0.5), (2.4, 0, 0.5, 4.3)):
        m.box("Stone", (X(hx + sx), hy + sy, 3.5), (w, d, 0.8))
    # lit de braises large, grandes flammes (Glow orange, coeur Glow2 jaune clair)
    m.box("Glow", (X(hx - 0.2), hy, 3.28), (4.2, 4.0, 0.4))
    for k, (fx, fy, fh) in enumerate(((-1.0, -0.9, 2.6), (0.2, 0.9, 3.2), (-0.4, 0.0, 3.8), (-1.4, 1.0, 2.2))):
        m.cone("Glow", (X(hx + fx), hy + fy, 3.45), 0.95 - 0.1 * (k % 2), fh, 6, rot=(0.12 * (k - 1.5), 0.08 * (k - 1), 0))
    m.cone("Glow2", (X(hx - 0.4), hy, 3.5), 0.55, 2.9, 6)
    m.cone("Glow2", (X(hx + 0.2), hy + 0.9, 3.5), 0.4, 2.2, 6)
    m.box("Stone", (X(hx + 1.4), hy, 7.0), (2.3, 3.4, 8.0), taper=0.8)
    m.box("Stone2", (X(hx + 1.4), hy, 11.1), (2.5, 3.5, 0.3))
    m.box("Stone", (X(hx + 1.4), hy, 12.7), (2.0, 3.0, 3.2), taper=0.85)
    m.box("Stone2", (X(hx + 1.4), hy, 14.45), (2.8, 3.5, 0.5))
    m.box("Trim", (X(hx - 2.65), hy, 1.7), (0.3, 2.4, 1.6))
    m.box("Glow", (X(hx - 2.75), hy, 1.2), (0.25, 1.9, 0.5))
    m.box("Stone2", (X(hx - 2.7), hy, 2.7), (0.5, 3.4, 0.4))
    # billot + enclume (pièce Anvil : porte l'étiquette et l'invite)
    m.lathe("Wood", [(1.25, 0), (1.05, 1.6)], 8)
    m.box("Anvil", (0, 0, 1.78), (2.2, 1.3, 0.34), taper=0.88)
    m.box("Anvil", (0, 0, 2.3), (1.1, 0.9, 0.75), taper=1.3)
    m.box("Anvil", (0, 0, 2.85), (3.3, 1.35, 0.6), bev=0.08)
    m.cone("Anvil", (X(-1.6), 0, 2.85), 0.62, 2.0, 6, rot=(0, -s * PI / 2, 0))
    m.box("Anvil", (X(1.7), 0, 2.72), (0.5, 1.0, 0.36))
    # tonneau de trempe
    bar(m, (X(-3.4), -3.4, 0), 2.6, 1.2)
    # soufflet : deux planches (bois), 4 plis de cuir (Trim, sombres) en accordéon, buse vers le foyer, poignée, pied
    bx, by = hx - 0.3, -3.6
    m.box("Wood", (X(bx), by, 1.2), (1.9, 3.4, 0.26), rx=-0.10, taper=0.6)
    m.box("Wood", (X(bx), by - 0.1, 3.3), (1.9, 3.4, 0.26), rx=0.22, taper=0.6)
    for k in range(4):
        z = 1.5 + k * 0.5
        m.box("Trim", (X(bx), by - 0.05 - 0.04 * k, z), (1.55 - 0.05 * k, 2.8 - 0.1 * k, 0.4), rx=0.06 * k - 0.1, taper=0.82)
    m.cone("Trim", (X(bx), by + 1.7, 1.9), 0.34, 1.9, 6, r2=0.14, rot=(-PI / 2, 0, 0))
    m.beam("Wood", (X(bx), by - 1.5, 3.4), (X(bx), by - 2.4, 4.7), 0.22, 0.22)
    m.box("Wood", (X(bx), by - 2.4, 4.8), (0.9, 0.25, 0.25))
    m.box("Wood", (X(bx - 0.7), by + 0.9, 0.6), (0.3, 0.3, 1.2))
    m.box("Wood", (X(bx + 0.7), by - 1.1, 0.6), (0.3, 0.3, 1.2))
    # outils au râtelier (arrière) ou meule (variante b)
    if s == 1:
        m.box("Wood", (X(3.2), 4.55, 5.3), (9.0, 0.3, 0.4))
        for x in (6.2, 3.4):
            m.box("Wood", (X(x), 4.55, 4.35), (0.2, 0.2, 1.7))
            m.box("Trim", (X(x), 4.55, 5.0), (0.75, 0.45, 0.45))
        m.beam("Trim", (X(0.4), 4.55, 5.1), (X(0.9), 4.55, 3.2), 0.16, 0.16)
        m.beam("Trim", (X(1.0), 4.55, 5.1), (X(0.8), 4.55, 3.2), 0.16, 0.16)
        m.box("Trim", (X(-1.6), 4.5, 4.6), (0.7, 0.2, 1.4), rx=0.0)
        for k in range(3):
            m.box("Trim", (X(5.2 + k * 0.5), 3.4 - k * 0.5, 0.35), (0.7, 0.6, 0.6), rz=rng.uniform(0, 1.5))
    else:
        m.lathe("Stone2", [(1.5, -0.35), (1.5, 0.35)], 10, (X(-2.2), 3.6, 2.35), rot=(0, PI / 2, 0))
        for sx in (-1, 1):
            m.beam("Wood", (X(-2.2 + sx * 1.3), 3.6, 0), (X(-2.2 + sx * 0.5), 3.6, 2.5), 0.4, 0.4)
        m.box("Wood", (X(-2.2), 3.6, 0.5), (3.0, 0.4, 0.3))
        m.box("Wood", (X(-0.4), 3.3, 3.5), (0.3, 1.2, 0.3))
        m.box("Anvil", (X(1.3), 4.1, 2.55), (3.2, 0.35, 0.26), rz=0.2)
        m.box("Wood", (X(-0.4), 4.1, 2.35), (0.35, 0.6, 0.6))
        m.box("Wood", (X(1.4), 4.55, 5.2), (7.0, 0.3, 0.4))
        m.beam("Trim", (X(-1.0), 4.55, 5.1), (X(-1.4), 4.55, 3.1), 0.16, 0.16)
        m.box("Trim", (X(3.0), 4.55, 4.6), (0.75, 0.45, 0.45))
        m.box("Wood", (X(3.0), 4.55, 4.0), (0.2, 0.2, 1.5))
        for k in range(3):
            m.box("Trim", (X(3.4 + k * 0.5), 3.0 - k * 0.5, 0.35), (0.7, 0.6, 0.6), rz=rng.uniform(0, 1.5))
    m.collider((X(6), 1, 1.8), (5.6, 5.4, 3.6))  # foyer : seul volume plein hors enclume
    # sol : un peu de suie autour de l'enclume (variation de ton)
    m.box("Trim", (0, 0, 0.27), (4.0, 3.2, 0.04), rz=0.3, taper=0.9)
    # enseigne de forge (potence + plaque en enclume) à l'angle avant
    _sign(m, X(9.0), -4.0, s)


def _sign(m, x, y, s):
    """Enseigne de forge : potence qui part du poteau vers l'extérieur, plaque de bois face à l'avant, enclume claire."""
    o = s * 1.0
    m.box("Wood", (x + o * 1.9, y, 7.2), (3.8, 0.3, 0.3))
    m.beam("Wood", (x + o * 0.4, y, 5.8), (x + o * 1.9, y, 7.1), 0.25, 0.25)
    for dx in (1.2, 2.8):
        m.beam("Trim", (x + o * dx, y, 7.1), (x + o * dx, y, 6.2), 0.07, 0.07)
    m.box("Wood", (x + o * 2.0, y, 5.4), (3.0, 0.28, 1.7))
    m.box("Anvil", (x + o * 2.0, y - 0.2, 5.65), (2.0, 0.14, 0.42))
    m.box("Anvil", (x + o * 2.0, y - 0.2, 5.15), (0.9, 0.14, 0.5))
    m.cone("Anvil", (x + o * 0.9, y - 0.2, 5.65), 0.21, 0.9, 5, rot=(0, o * PI / 2, 0))


# ================================================================== PosteAtelier
@model("atelier_a", "lot_postes", "Établi d'atelier : plateau en planches (pièce Top = point d'interaction), étau, fioles, panneau d'outils au dos.")
def atelier_a(m):
    _atelier(m, "a")


@model("atelier_b", "lot_postes", "Établi d'atelier, variante : étagère de livres et de pots sur le côté, grimoire et parchemin.")
def atelier_b(m):
    _atelier(m, "b")


def _flask(m, key, c, h, r, cheap=False):
    """Fiole ronde : panse arrondie, col étroit. cheap = 6 côtés (étagères)."""
    r *= 0.9
    if cheap:
        m.lathe(key, [(0, 0), (r, h * 0.38), (r * 0.3, h)], 6, c)
        return
    m.lathe(key, [(0, 0), (r * 0.78, h * 0.06), (r, h * 0.3), (r * 0.74, h * 0.56), (r * 0.3, h * 0.72), (r * 0.3, h)], 8, c)


def _atelier(m, v):
    rng = random.Random("atelier" + v)
    m.col(Top=(186, 138, 88), Wood=(112, 76, 50), Trim=(78, 84, 98), Glass=(64, 150, 160), Glass2=(190, 70, 92), Wall=(236, 224, 192))
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.box("Wood", (sx * 2.7, sy * 1.15, 1.45), (0.62, 0.62, 2.9), taper=0.88)
    for i in range(3):
        m.box("Top", (0, -1.05 + i * 1.05, 2.85), (6.5, 1.0, 0.5))
    m.box("Wood", (0, -1.2, 2.3), (5.2, 0.22, 0.6))
    m.box("Wood", (0, 1.2, 2.3), (5.2, 0.22, 0.6))
    m.box("Wood", (0, 0, 0.9), (5.4, 2.3, 0.26))
    for sy in (-1, 1):
        m.box("Wood", (0, sy * 1.15, 1.55), (5.2, 0.2, 0.2))
    # étau (coin avant gauche) et outils
    m.box("Trim", (-2.6, -1.0, 3.45), (0.9, 0.8, 0.8))
    m.box("Trim", (-2.6, -1.55, 3.45), (0.9, 0.3, 0.7))
    m.beam("Trim", (-2.6, -1.5, 3.4), (-2.6, -2.5, 3.4), 0.18, 0.18)
    m.box("Trim", (-2.6, -2.5, 3.4), (0.9, 0.16, 0.16))
    m.beam("Wood", (0.9, -0.9, 3.15), (2.2, -0.7, 3.15), 0.22, 0.22)
    m.box("Trim", (2.35, -0.68, 3.28), (0.55, 0.42, 0.4))
    # fioles (verre teinté), grimoire, rouleau
    for i, (x, h, r, key) in enumerate(((-1.3, 1.1, 0.46, "Glass"), (-0.4, 1.5, 0.52, "Glass2"), (0.5, 1.2, 0.42, "Glass"))):
        _flask(m, key, Vector((x, 0.7, 3.1)), h, r)
    m.box("Wall", (1.9, 0.6, 3.35), (1.4, 1.0, 0.5), rz=0.25)
    m.box("Wood", (1.9, 0.6, 3.1 + 0.04), (1.5, 1.1, 0.16), rz=0.25)
    m.beam("Wall", (0.6, -0.1, 3.3), (1.6, -0.2, 3.3), 0.4, 0.4)
    if v == "a":
        m.box("Wood", (0, 1.85, 4.45), (6.0, 0.25, 2.6))
        m.box("Wood", (0, 1.7, 5.85), (6.4, 0.45, 0.3))
        for x, h in ((-2.2, 1.7), (-1.3, 1.3), (-0.4, 1.5)):
            m.box("Trim", (x, 1.6, 5.2 - h / 2 + 0.2), (0.22, 0.12, h), taper=0.6)
        m.box("Trim", (0.8, 1.6, 4.5), (1.5, 0.1, 0.45))
        for k in range(5):
            m.box("Trim", (0.2 + k * 0.32, 1.6, 4.2), (0.14, 0.1, 0.28))
        m.box("Trim", (2.2, 1.6, 4.6), (0.5, 0.12, 0.9), taper=0.7)
        for x in (-1.4, 0.6, 2.4):
            m.box("Trim", (x, 1.62, 5.3), (0.1, 0.18, 0.1))
    else:
        for z in (4.4, 5.6):
            m.box("Wood", (-2.6, 1.7, z), (2.6, 0.9, 0.2))
        m.box("Wood", (-3.8, 1.7, 5.0), (0.2, 0.9, 1.6))
        for i, (x, key) in enumerate(((-3.4, "Wall"), (-3.0, "Glass2"), (-2.6, "Wall"), (-2.2, "Glass"))):
            m.box(key, (x, 1.7, 4.5 + 0.45), (0.3, 0.7, 0.9 + 0.1 * (i % 2)))
        _flask(m, "Glass2", Vector((-1.5, 1.7, 5.7)), 0.95, 0.4)
        _flask(m, "Glass", Vector((-2.6, 1.7, 5.7)), 0.8, 0.36)
        m.box("Wall", (3.4, 1.0, 3.2), (0.8, 0.8, 0.3), rz=0.5)
        m.box("Trim", (-3.6, 0.4, 3.12), (0.9, 0.9, 0.3), taper=0.8)


# ================================================================== Etal
@model("etal_a", "lot_etals", "Étal d'apothicaire : comptoir (pièce Counter = point d'interaction), auvent rayé, fioles, herbes séchées, enseigne à fiole.")
def etal_a(m):
    _etal(m, "a")


@model("etal_b", "lot_etals", "Étal d'apothicaire, variante : étagère de fioles au dos, mortier, ail suspendu, caisse à gauche.")
def etal_b(m):
    _etal(m, "b")


def _etal(m, v):
    rng = random.Random("etal" + v)
    m.col(Counter=(160, 112, 68), Wood=(100, 70, 44), Roof=(150, 70, 56), Wall=(228, 216, 188), Glass=(80, 160, 210), Glass2=(206, 84, 112), Blade=(110, 150, 84))
    m.box("Counter", (0, 0, 1.55), (8.0, 2.4, 3.1))
    m.box("Counter", (0, 0, 3.27), (8.7, 3.0, 0.3))
    for z in (0.7, 1.55, 2.4):
        m.box("Counter", (0, -1.23, z), (7.5, 0.1, 0.22))
    m.box("Wood", (0, 0, 0.1), (8.4, 2.7, 0.2))
    # ossature : poteaux avant bas, arrière hauts, sablières et lisses pentues
    for sx in (-1, 1):
        m.box("Wood", (sx * 4.35, -1.9, 3.9), (0.5, 0.5, 7.8), taper=0.9)
        m.box("Wood", (sx * 4.35, 3.5, 4.7), (0.5, 0.5, 9.4), taper=0.9)
        m.beam("Wood", (sx * 4.35, -1.9, 7.6), (sx * 4.35, 3.5, 9.3), 0.4, 0.4)
        m.beam("Wood", (sx * 4.35, -1.9, 5.6), (sx * 3.2, -1.9, 7.6), 0.28, 0.28)
    m.box("Wood", (0, -1.9, 7.5), (9.2, 0.4, 0.4))
    m.box("Wood", (0, 3.5, 9.2), (9.2, 0.4, 0.4))
    # auvent : 6 bandes alternées, festons à l'avant
    ang = math.atan2(9.2 - 7.6, 3.5 + 1.9)
    for i in range(6):
        x0, x1 = -4.8 + i * 1.6, -4.8 + (i + 1) * 1.6
        key = "Roof" if i % 2 == 0 else "Wall"
        m.box(key, ((x0 + x1) / 2, 0.75, 8.55), (1.58, 6.9, 0.2), rx=ang)
        m.extrude(key, [(x0 + 0.02, -2.72, 7.55), (x1 - 0.02, -2.72, 7.55), ((x0 + x1) / 2, -2.72, 6.45)], (0, -0.2, 0))
    # marchandises
    if v == "a":
        for x, h, r, key in ((-3.2, 1.2, 0.5, "Glass"), (-2.1, 1.6, 0.55, "Glass2"), (-0.9, 1.1, 0.45, "Glass"), (0.4, 1.5, 0.5, "Glass2"), (1.6, 1.2, 0.5, "Glass"), (2.8, 1.7, 0.55, "Glass2")):
            _flask(m, key, Vector((x, -0.2 + rng.uniform(-0.3, 0.3), 3.42)), h, r)
        for x in (-3.0, -0.2, 2.4):
            m.cone("Blade", (x, -1.7, 7.3), 0.42, 1.5, 4, rot=(PI, 0, 0))
        m.box("Wood", (3.3, 2.7, 5.0), (3.0, 0.8, 0.22))
        m.box("Wood", (-1.2, 2.9, 6.6), (6.0, 0.5, 0.22))
        for x in (2.5, 3.3, 4.0):
            _flask(m, "Glass", Vector((x, 2.7, 5.1)), 0.9, 0.3, cheap=True)
    else:
        for x, h, r, key in ((-3.4, 1.4, 0.5, "Glass2"), (-2.4, 1.0, 0.4, "Glass"), (2.4, 1.3, 0.5, "Glass"), (3.4, 1.0, 0.45, "Glass2")):
            _flask(m, key, Vector((x, -0.1, 3.42)), h, r)
        m.lathe("Wood", [(0.55, 0), (0.85, 0.7)], 6, (0.4, -0.3, 3.42))
        m.beam("Wood", (0.3, -0.3, 3.8), (-0.3, -0.3, 4.7), 0.2, 0.2)
        for z, key in ((4.5, "Glass"), (5.9, "Glass2")):
            m.box("Wood", (0, 2.95, z), (8.0, 0.8, 0.22))
            for x in (-3.2, -2.0, -0.6, 0.9, 2.2, 3.3):
                _flask(m, key if rng.random() < 0.6 else ("Glass2" if key == "Glass" else "Glass"), Vector((x, 2.95, z + 0.1)), 0.9, 0.3, cheap=True)
        for x in (-3.4, 0.0, 3.4):
            m.cone("Blade", (x, -1.7, 7.3), 0.4, 1.3, 4, rot=(PI, 0, 0))
        m.box("Wood", (-6.0, 0.4, 0.8), (1.9, 1.9, 1.6), rz=0.2)
        m.box("Blade", (-6.0, 0.4, 1.7), (1.4, 1.4, 0.35), rz=0.2, taper=0.8)
    # enseigne à fiole, suspendue à droite de l'auvent
    m.box("Wood", (4.7, -1.9, 6.35), (1.9, 0.14, 1.5))
    for dx in (-0.7, 0.7):
        m.beam("Wood", (4.7 + dx, -1.9, 7.5), (4.7 + dx, -1.9, 7.05), 0.07, 0.07)
    m.box("Glass2" if v == "a" else "Glass", (4.7, -2.02, 6.3), (0.95, 0.1, 1.0), taper=0.4)


# ================================================================== Gisements
def _crystal(m, key, c, h, r, lean=(0, 0)):
    m.lathe(key, [(r, 0), (r, h * 0.68), (0, h)], 5, c, rot=(lean[0], lean[1], 0))


def _ore(m, seed, n_cr):
    rng = random.Random(seed)
    m.col(Stone=(106, 114, 132), Stone2=(160, 168, 184), Ore=(160, 70, 48), Ore2=(214, 130, 88))
    big = [((0, 0), (4.8, 3.9, 3.5), 0.6), ((2.5, 0.9), (3.0, 2.7, 2.4), 0.7), ((-2.4, -0.6), (2.9, 2.6, 2.1), 0.68), ((0.4, -2.3), (2.2, 1.7, 1.3), 0.75)]
    tops = []
    for (x, y), sz, t in big:
        x += rng.uniform(-0.3, 0.3)
        y += rng.uniform(-0.2, 0.2)
        m.chunk("Stone", (x, y, 0), sz, rng, taper=t, rz=rng.uniform(0, 3), sink=0.35)
        tops.append((x, y, sz[2] * 0.9))
    m.chunk("Stone2", (0.1, 0.1, 3.0), (2.6, 2.1, 1.0), rng, taper=0.55, rz=rng.uniform(0, 3))
    # veines de fer : bandes d'oxyde sur la face avant et cristaux qui sortent de la roche
    m.chunk("Ore", (1.5, -2.1, 0), (2.6, 2.0, 1.7), rng, taper=0.7, rz=rng.uniform(0, 3), sink=0.2)
    m.chunk("Ore", (-1.8, -2.0, 0), (2.2, 1.8, 1.4), rng, taper=0.72, rz=rng.uniform(0, 3), sink=0.2)
    m.chunk("Ore2", (0.2, -2.6, 0), (1.3, 1.1, 0.8), rng, taper=0.7, rz=rng.uniform(0, 3), sink=0.1)
    for i, (z, w) in enumerate(((1.2, 3.2), (2.1, 2.2))):
        m.box("Ore", (rng.uniform(-0.4, 0.4), -1.93 + 0.04 * i, z), (w, 0.22, 0.34), rz=rng.uniform(-0.08, 0.08))
    for k in range(n_cr):
        x, y, z = tops[k % len(tops)]
        x += rng.uniform(-0.9, 0.9)
        y += rng.uniform(-0.8, 0.8)
        h = rng.uniform(1.5, 2.5) if k else 3.5
        _crystal(m, "Ore2" if k % 3 == 0 else "Ore", (x, y, z), h, rng.uniform(0.42, 0.62) if k else 0.75, (rng.uniform(-0.35, 0.35), rng.uniform(-0.35, 0.35)))


@model("gisement_minerai_a", "lot_gisements", "Affleurement de minerai de fer : roche bleu-gris, veines d'oxyde orange et cristaux (PrimaryPart = Stone).")
def gisement_minerai_a(m):
    _ore(m, "mina", 6)


@model("gisement_minerai_b", "lot_gisements", "Affleurement de minerai, variante haute.")
def gisement_minerai_b(m):
    _ore(m, "minb", 7)


@model("gisement_minerai_c", "lot_gisements", "Affleurement de minerai, variante basse et large.")
def gisement_minerai_c(m):
    _ore(m, "minc", 5)


def _log(m, c, L, r, rz=0.0, sides=7, key="Wood", tilt=0.0, ring=True):
    """Bûche couchée le long de Y (bout coupé face au joueur) : tube + disques de coupe, cernes sur le bout avant."""
    c = Vector(c)
    with m.at(c, rz=rz, rx=-PI / 2 + tilt):
        m.lathe(key, [(r, -L / 2), (r * 0.96, L / 2)], sides, phase=0.3)
    d = Matrix.Rotation(rz, 3, "Z") @ Matrix.Rotation(-PI / 2 + tilt, 3, "X") @ Vector((0, 0, 1))
    m.disc("Cut", c - d * (L / 2 + 0.03), -d, r * 0.93, sides, 0.3)
    m.disc("Cut", c + d * (L / 2 + 0.03), d, r * 0.93, sides, 0.3)
    if ring:
        m.disc("Wood2", c - d * (L / 2 + 0.06), -d, r * 0.55, sides, 0.3)
        m.disc("Cut", c - d * (L / 2 + 0.09), -d, r * 0.22, sides, 0.3)


def _wood(m, v):
    rng = random.Random("bois" + v)
    m.col(Wood=(126, 108, 90), Wood2=(176, 142, 100), Cut=(238, 218, 172), Trim=(86, 92, 106))
    L = {"a": 6.2, "b": 6.6, "c": 5.8}[v]
    r = 0.95
    row = (-1.95, 0.0, 1.95) if v != "c" else (-1.0, 1.0)
    for i, x in enumerate(row):
        _log(m, (x, rng.uniform(-0.2, 0.2), r), L + rng.uniform(-0.4, 0.4), r, rng.uniform(-0.04, 0.04), key="Wood")
    top = (-0.97, 0.97) if v != "c" else (0.0,)
    for x in top:
        _log(m, (x, rng.uniform(-0.2, 0.2), r * 2.75), L - 0.5 + rng.uniform(-0.3, 0.3), r * 0.97, rng.uniform(-0.05, 0.05), key="Wood")
    if v == "b":
        _log(m, (-1.0, -4.3, r * 0.9), L - 1.6, r * 0.88, 0.5, key="Wood")
        for x in (-2.9, 2.9):
            m.box("Trim", (x * 0.0 + 0.0, 0.0, r * 2.9), (6.3, 0.3, 0.2)) if False else None
        m.box("Trim", (0, -1.0, r * 3.8), (5.6, 0.22, 0.22))
    if v == "c":
        for k in range(3):
            m.box("Wood2", (-1.6 + k * 1.4, -4.2, 0.8), (0.7, 0.7, 1.6), rz=rng.uniform(-0.4, 0.4), taper=0.85)
            m.disc("Cut", (-1.6 + k * 1.4, -4.2, 1.62), (0, 0, 1), 0.34, 4, 0.3)
    # billot de fendage et hache plantée
    sx, sy = (4.6, -1.8) if v != "c" else (-4.2, -1.6)
    m.lathe("Wood", [(1.0, 0), (0.88, 1.35), (0, 1.35)], 7, (sx, sy, 0), phase=0.2)
    m.disc("Cut", (sx, sy, 1.38), (0, 0, 1), 0.86, 7, 0.2)
    m.disc("Wood2", (sx, sy, 1.41), (0, 0, 1), 0.45, 7, 0.2)
    m.beam("Wood2", (sx - 0.1, sy, 1.4), (sx - 0.7, sy, 4.2), 0.3, 0.26)
    m.box("Trim", (sx - 0.1, sy, 1.95), (1.15, 0.16, 0.8), taper=0.9)


for _v in "abc":
    model(f"gisement_bois_{_v}", "lot_gisements", "Tas de bûches de bois cendré, billot et hache (PrimaryPart = Wood).")(lambda m, v=_v: _wood(m, v))


def _blade(m, key, x, y, h, w, az, lean, rng):
    """Brin d'herbe : ruban courbe à 3 rangs, double face (affiché par les deux côtés)."""
    ca, sa = math.cos(az), math.sin(az)
    rows = []
    for t, k in ((0.0, 1.0), (0.45, 0.8), (0.8, 0.45), (1.0, 0.0)):
        off = lean * h * t * t
        cx, cy = x + ca * off, y + sa * off
        px, py = -sa * w * k / 2, ca * w * k / 2
        rows.append(((cx - px, cy - py, h * t), (cx + px, cy + py, h * t)))
    for (a0, a1), (b0, b1) in zip(rows[:2], rows[1:3]):
        m.quad2(key, a0, a1, b1, b0)
    (a0, a1), (b0, _) = rows[2], rows[3]
    m.tri2(key, a0, a1, b0)


def _herb(m, v):
    with m.at((0, 0, 0), s=1.3):
        _herb_body(m, v)


def _herb_body(m, v):
    rng = random.Random("herbe" + v)
    m.col(Blade=(146, 184, 128), Blade2=(206, 226, 164), Bud=(196, 120, 190), Earth=(94, 104, 66))
    n = {"a": 16, "b": 19, "c": 14}[v]
    m.blob("Earth", (0, 0, 0.25), (1.3, 1.3, 0.5), 3, 7, rough=0.1, seed=3)
    for i in range(n):
        a = rng.uniform(0, TAU)
        d = rng.uniform(0.1, 0.95)
        h = rng.uniform(1.7, 3.0)
        _blade(m, "Blade2" if i % 3 == 0 else "Blade", math.cos(a) * d, math.sin(a) * d, h, rng.uniform(0.34, 0.5), a + rng.uniform(-0.5, 0.5), rng.uniform(0.15, 0.4), rng)
    for i in range(5 if v != "c" else 4):
        a = i / 5 * TAU + rng.uniform(-0.3, 0.3)
        d = rng.uniform(0.5, 1.3)
        x, y, h = math.cos(a) * d, math.sin(a) * d, rng.uniform(2.6, 3.7)
        m.beam("Blade", (x, y, 0.2), (x + math.cos(a) * 0.5, y + math.sin(a) * 0.5, h), 0.1, 0.1)
        bx, by = x + math.cos(a) * 0.5, y + math.sin(a) * 0.5
        m.lathe("Bud", [(0.12, h - 0.1), (0.42, h + 0.25), (0.34, h + 0.65), (0, h + 1.25)], 5, (bx, by, 0))


for _v in "abc":
    model(f"gisement_herbe_{_v}", "lot_gisements", "Touffe d'herbe pâle à fleurs lilas (PrimaryPart = Blade).")(lambda m, v=_v: _herb(m, v))


# ================================================================== Navire des Passeurs
@model("navire_passeurs", "lot_navire", "Navire des Passeurs : coque effilée à liston bleu, château arrière, deux mâts, voiles gonflées, lanternes. Proue à -Y.")
def navire(m):
    m.col(Hull=(104, 70, 44), Hull2=(52, 100, 128), Deck=(188, 150, 102), Wood=(134, 96, 62), Sail=(234, 226, 200), Rope=(196, 168, 120), Trim=(56, 56, 66), Glow=(255, 196, 110))
    ys = [28, 24, 16, 6, -4, -14, -22, -27, -30.5]
    bs = [6.4, 7.6, 8.8, 9.0, 8.6, 7.2, 4.8, 2.1, 0.25]
    zt = [8.8, 8.3, 7.9, 7.7, 7.7, 8.0, 8.7, 9.6, 10.8]
    zk = [3.4, 2.1, 0.9, 0.5, 0.6, 1.2, 2.7, 4.8, 7.2]
    rings, bands, decks = [], [], []
    for y, b, t, k in zip(ys, bs, zt, zk):
        d = t - k
        pts = [(-b, y, t), (-b * 0.97, y, t - d * 0.42), (-b * 0.62, y, k + d * 0.16), (0, y, k), (b * 0.62, y, k + d * 0.16), (b * 0.97, y, t - d * 0.42), (b, y, t)]
        rings.append([Vector(p) for p in pts])
        sx = 1.03
        bands.append([Vector((-b * sx, y, t + 0.02)), Vector((-b * 0.97 * sx, y, t - d * 0.3)), Vector((b * 0.97 * sx, y, t - d * 0.3)), Vector((b * sx, y, t + 0.02))])
        decks.append([Vector((-b + 0.2, y, t - 0.2)), Vector((b - 0.2, y, t - 0.2))])
    m.loft("Hull", rings, cap=True)
    for side in (-1, 1):
        m.ribbon("Hull2", [[r[0], r[1]] if side < 0 else [r[3], r[2]] for r in bands])
    m.ribbon("Deck", decks)
    cen = Vector((0, 0, 4))
    m.orient["Hull"] = lambda c, n: (n.y * (1 if c.y > 0 else -1)) if (c.y > 27.9 or c.y < -30.4) else n.dot(Vector((c.x, 0, c.z - 4)).normalized() if abs(c.x) + abs(c.z - 4) > 0.05 else n)
    m.orient["Hull2"] = lambda c, n: n.dot(Vector((c.x, 0, c.z - 4)).normalized())
    m.orient["Deck"] = lambda c, n: n.z
    # bastingage (liston) le long du plat-bord, des deux bords
    for side in (-1, 1):
        pts = [Vector((side * (b - 0.1), y, t + 0.35)) for y, b, t in zip(ys, bs, zt)]
        m.sweep("Wood", pts, [0.26] * len(pts), 4)
    # château arrière : caisse, toit, fenêtres, lanternes
    m.collider((0, 23.2, 11.0), (10.6, 7.6, 5.0))
    m.box("Wood", (0, 23.2, 11.0), (10.6, 7.6, 5.0))
    m.box("Deck", (0, 23.2, 13.65), (11.6, 8.6, 0.4))
    m.box("Hull2", (0, 23.2, 8.9), (10.9, 7.9, 0.5))
    for x in (-3.0, 0.0, 3.0):
        m.box("Glow", (x, 27.05, 11.1), (1.5, 0.2, 1.3))
    for side in (-1, 1):
        m.box("Glow", (side * 5.3, 22.0, 11.1), (0.2, 1.5, 1.3))
        m.beam("Trim", (side * 5.6, 27.2, 13.8), (side * 5.6, 27.2, 15.3), 0.2, 0.2)
        m.box("Glow", (side * 5.6, 27.2, 15.9), (0.9, 0.9, 1.2), taper=0.8)
        m.box("Trim", (side * 5.6, 27.2, 16.7), (1.1, 1.1, 0.3), taper=0.5)
    for k in range(5):
        m.box("Wood", (-5.4 + k * 2.7, 27.35, 14.35), (0.2, 0.2, 0.9))
    m.box("Wood", (0, 27.35, 14.85), (11.4, 0.22, 0.22))
    # mâts, vergues, voiles gonflées vers la proue
    for my, mh, yards in ((6.0, 50.0, ((32.0, 24.0, 10.5), (44.0, 17.0, 7.5))), (-12.0, 44.0, ((29.0, 20.0, 9.5), (40.0, 14.0, 6.5)))):
        m.lathe("Wood", [(0.85, 8.0), (0.5, mh)], 6, (0, my, 0))
        for zy, ln, sh in yards:
            m.beam("Wood", (-ln / 2, my - 0.2, zy), (ln / 2, my - 0.2, zy), 0.4, 0.4)
            grid = []
            for r_ in range(3):
                t = r_ / 2
                row = []
                for c_ in range(4):
                    u = c_ / 3
                    bulge = -2.0 * math.sin(PI * u) * (0.35 + 0.65 * math.sin(PI * min(1, t + 0.15)))
                    row.append(Vector((lerp(-ln / 2 + 0.6, ln / 2 - 0.6, u) * (1 + 0.1 * t), my - 0.6 + bulge, zy - 0.4 - t * (sh - 0.4))))
                grid.append(row)
            m.cloth("Sail", grid, 0.2)
        for side in (-1, 1):
            for dy in (-1.8, 1.8):
                m.beam("Rope", (side * 0.2, my + dy * 0.2, mh - 1.0), (side * 8.6, my + dy * 1.1, 8.6), 0.14, 0.14)
    m.beam("Rope", (0, -12, 43.0), (0, -33.5, 12.5), 0.14, 0.14)
    m.beam("Rope", (0, 6, 49.0), (0, -12, 43.5), 0.14, 0.14)
    m.beam("Rope", (0, 6, 49.0), (0, 23, 14.0), 0.14, 0.14)
    # beaupré, lanterne de proue, ancre, panneau d'écoutille, tonneaux
    m.beam("Wood", (0, -29.0, 9.2), (0, -38.0, 14.2), 0.6, 0.6)
    m.box("Glow", (0, -30.6, 11.9), (1.0, 1.0, 1.4), taper=0.8)
    m.box("Trim", (0, -30.6, 12.8), (1.2, 1.2, 0.3), taper=0.5)
    m.box("Wood", (0, 2.0, 8.7), (4.0, 3.0, 0.9))
    m.box("Trim", (0, 2.0, 9.2), (4.2, 3.2, 0.12))
    for x, y in ((-5.4, 12.0), (5.0, 14.0)):
        m.lathe("Wood", [(0.95, 0), (1.2, 1.2), (0.95, 2.4)], 6, (x, y, 8.1))
    m.box("Trim", (6.9, -17.5, 7.6), (0.3, 0.3, 3.2), rx=0.15)
    m.box("Trim", (6.9, -17.5, 9.2), (1.8, 0.25, 0.25))
    m.beam("Trim", (6.9, -17.5, 6.2), (7.8, -17.5, 6.9), 0.25, 0.25)
    m.beam("Trim", (6.9, -17.5, 6.2), (6.0, -17.5, 6.9), 0.25, 0.25)


# ================================================================== Lanternes de ville
def _lantern_head(m, c, s=1.0):
    c = Vector(c)
    m.lathe("Glow", [(0.62 * s, 0), (0.72 * s, 0.45 * s), (0.72 * s, 1.25 * s), (0.5 * s, 1.7 * s)], 6, c + Vector((0, 0, 0.25 * s)))
    m.lathe("Trim", [(0.55 * s, 0.0), (0.82 * s, 0.12 * s), (0.6 * s, 0.25 * s)], 6, c, closed=True)
    m.lathe("Roof", [(0.9 * s, 0), (0.5 * s, 0.35 * s), (0.12 * s, 0.75 * s)], 6, c + Vector((0, 0, 1.95 * s)))
    for k in range(3):
        a = k / 3 * TAU + 0.5
        m.beam("Trim", c + Vector((math.cos(a) * 0.68 * s, math.sin(a) * 0.68 * s, 0.3 * s)), c + Vector((math.cos(a) * 0.68 * s, math.sin(a) * 0.68 * s, 1.95 * s)), 0.09 * s, 0.09 * s)


def _lamp(m, v):
    m.col(Stone=(150, 142, 128), Trim=(58, 62, 74), Wood=(120, 84, 52), Roof=(150, 70, 56), Glow=(255, 200, 118))
    m.lathe("Stone", [(1.25, 0), (1.0, 0.5), (0.85, 1.4)], 6, phase=0.3)
    if v == "c":
        m.box("Wood", (0, 0, 4.3), (0.7, 0.7, 8.6), taper=0.8)
        m.beam("Wood", (0, 0, 8.0), (1.7, 0, 9.0), 0.26, 0.26)
        m.beam("Wood", (0, 0, 6.2), (1.3, 0, 8.0), 0.2, 0.2)
        m.beam("Trim", (1.7, 0, 9.0), (1.7, 0, 8.4), 0.06, 0.06)
        _lantern_head(m, (1.7, 0, 6.5), 1.0)
    elif v == "b":
        m.lathe("Trim", [(0.45, 1.2), (0.28, 3.0), (0.22, 8.3)], 6)
        m.lathe("Trim", [(0.55, 1.2), (0.7, 1.6), (0.38, 2.0)], 6)
        m.lathe("Trim", [(0.75, 8.2), (0.3, 8.6)], 6)
        _lantern_head(m, (0, 0, 8.6), 1.15)
        m.box("Trim", (0, 0, 11.4), (0.14, 0.14, 0.9))
    else:
        m.lathe("Trim", [(0.4, 1.2), (0.26, 3.0), (0.2, 9.0)], 6)
        m.lathe("Trim", [(0.55, 1.2), (0.7, 1.6), (0.38, 2.0)], 6)
        for sx in (1,):
            m.beam("Trim", (0, 0, 8.6), (2.0, 0, 9.4), 0.2, 0.2)
            m.beam("Trim", (0, 0, 6.7), (1.4, 0, 8.6), 0.16, 0.16)
            m.beam("Trim", (2.0, 0, 9.4), (2.0, 0, 8.7), 0.06, 0.06)
        _lantern_head(m, (2.0, 0, 6.9), 1.0)


for _v in "abc":
    model(f"lanterne_ville_{_v}", "lot_navire", "Lampadaire de ville léger (Glow = lanterne, PointLight recréée par l'installateur).")(lambda m, v=_v: _lamp(m, v))


from mobilier_village import TEINTES  # noqa: E402  (enregistre aussi le mobilier de village dans le même registre)


# ================================================================== main
def cli():
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []

    def val(n, d=None):
        return a[a.index(n) + 1] if n in a and a.index(n) + 1 < len(a) else d
    only = {s for s in (val("--only") or "").split(",") if s}
    return dict(only=only or None, no_render="--no-render" in a, views=set((val("--views") or "").split(",")) - {""} or None)


def main():
    opt = cli()
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(PREV, exist_ok=True)
    built, lots = [], {}
    for md in MODELS:
        if opt["only"] and md["name"] not in opt["only"]:
            continue
        parts, tris, rgb = build(md)
        snap = snapshot(parts)
        box = bbox_of(snap)
        pieces = {}
        for k, p in parts.items():
            if p.empty():
                continue
            pts = [v.co for v in p.bm.verts]
            lo = [min(c[i] for c in pts) for i in range(3)]
            hi = [max(c[i] for c in pts) for i in range(3)]
            pieces[k] = dict(tris=tris[k], centre=[round((lo[i] + hi[i]) / 2, 3) for i in range(3)], taille=[round(hi[i] - lo[i], 3) for i in range(3)], rgb=list(p.rgb))
        total = sum(tris.values())
        for k_ in pieces:
            if k_ in TEINTES and md["lot"].startswith("lot_mob"):
                pieces[k_]["teintes"] = [list(t) for t in TEINTES[k_]]
        print(f"{md['name']:16s} {total:5d} tris  {len(tris)} pièces  taille {[round(box[1]-box[0],1), round(box[3]-box[2],1), round(box[5]-box[4],1)]}  {tris}", flush=True)
        built.append(dict(md=md, parts=parts, snap=snap, box=box, pieces=pieces, total=total))
    # manifeste (fusion avec l'existant : un lancement partiel ne perd pas les autres modèles)
    mpath = os.path.join(OUT, "manifeste.json")
    old = {}
    if os.path.exists(mpath):
        old = {e["nom"]: e for e in json.load(open(mpath, encoding="utf-8"))["modeles"]}
    for b in built:
        old[b["md"]["name"]] = dict(nom=b["md"]["name"], lot=b["md"]["lot"], triangles=b["total"], pieces=b["pieces"], notes=b["md"]["notes"],
                                    bbox=[round(v, 3) for v in b["box"]], colliders=[[list(c), list(z)] for c, z in b["md"].get("colliders", [])])
    json.dump(dict(version=1, unite="stud", axes="Blender Z haut, avant -Y", modeles=sorted(old.values(), key=lambda e: (e["lot"], e["nom"]))),
              open(mpath, "w", encoding="utf-8"), indent=1, ensure_ascii=False)
    # GLB : un par lot (reconstruit les modèles du lot à partir du manifeste si lancement partiel -> on exporte ce qui vient d'être construit)
    by_lot = {}
    for b in built:
        by_lot.setdefault(b["md"]["lot"], []).append(b)
    for lot, items in by_lot.items():
        path = export_lot(lot, [(b["md"]["name"], b["parts"]) for b in items])
        print("GLB", path, round(os.path.getsize(path) / 1024), "Ko", flush=True)
    if not opt["no_render"]:
        for b in built:
            render_views(b["snap"], b["box"], b["md"]["name"], os.path.join(PREV, b["md"]["name"]), only=opt["views"])


main()
