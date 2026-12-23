"""Mobilier de village et de ville : fontaine, puits, lavoir, abreuvoir, banc, tonneau, caisse, charrette, enseigne, panneau de quête,
statue de place, kiosque, pots de fleurs, étendoir, tas de bois, clôture. Trois variantes chacun.

Importé par mobilier_premium.py (même registre MODELS, même manifeste). Repère : 1 stud, Z haut, sol à z = 0, avant = -Y, pivot au centre de l'emprise.
Pièces « à teinter » (Part.Color se multiplie avec la couleur de sommet) : Cloth, Petal, Paint, Hay, Sack, Roof (gris clair, le code les teinte).
"""
import math
import random

from mp_core import PAL, PI, TAU, Vector, model

PAL.update({
    "Water": (96, 160, 210), "Cloth": (224, 224, 224), "Petal": (230, 230, 230), "Paint": (222, 222, 222), "Hay": (214, 190, 112),
    "Sack": (206, 188, 150), "Leaf": (84, 134, 70), "Terra": (178, 98, 70), "Paper": (236, 228, 204), "Bronze": (112, 150, 130),
    "Brass": (214, 172, 72),
})

# Teintes prêtes pour les pièces peintes en gris clair (Part.Color se multiplie avec la couleur de sommet) : 4 à 6 par pièce.
TEINTES = {
    "Roof": [(178, 86, 62), (84, 98, 126), (150, 120, 70), (92, 140, 120), (96, 70, 52), (196, 150, 70)],
    "Paint": [(232, 222, 196), (110, 150, 190), (130, 160, 120), (170, 70, 60), (206, 160, 80), (240, 240, 236)],
    "Cloth": [(240, 238, 230), (90, 120, 170), (180, 70, 66), (220, 190, 90), (110, 150, 100), (150, 120, 90)],
    "Petal": [(214, 60, 64), (240, 204, 70), (150, 100, 190), (236, 130, 170), (244, 244, 240), (232, 130, 50)],
    "Hay": [(214, 190, 112), (190, 160, 90), (226, 204, 130), (170, 140, 80)],
    "Sack": [(206, 188, 150), (190, 170, 130), (222, 206, 170), (176, 150, 112)],
}

L_EAU, L_RUE, L_STOCK, L_JARDIN = "lot_mob_eau", "lot_mob_rue", "lot_mob_stock", "lot_mob_jardin"


def reg(name, lot, notes, fn):
    model(name, lot, notes)(fn)


def _tag(fam, lot, notes, fn):
    for v in "abc":
        reg(f"{fam}_{v}", lot, notes, lambda m, v=v: fn(m, v))


# ------------------------------------------------------------------ outils communs
def _cap(m, key, c, r, sides=8, phase=0.0, thick=0.08, rot=(0, 0, 0)):
    """Disque mince plein (eau, bout de bûche, dessus de tonneau) : cylindre court, normales recalculées comme les autres pièces."""
    m.lathe(key, [(r, 0), (r, thick)], sides, c, rot=rot, phase=phase)


def _wheel(m, c, r, key="Wood", w=0.3, spokes=3, hub="Trim"):
    """Roue d'axe X : jante en tube, moyeu, rayons en croix."""
    x, y, z = c
    m.lathe(key, [(r, -w), (r, w), (r - 0.3, w), (r - 0.3, -w)], 8, (x, y, z), rot=(0, PI / 2, 0), closed=True)
    m.lathe(hub, [(0.38, -w * 1.5), (0.38, w * 1.5)], 6, (x, y, z), rot=(0, PI / 2, 0))
    for k in range(spokes):
        a = k * PI / spokes
        dy, dz = math.cos(a) * (r - 0.05), math.sin(a) * (r - 0.05)
        m.beam(key, (x, y - dy, z - dz), (x, y + dy, z + dz), 0.2, 0.2 * 1.3, up=(1, 0, 0))


def _cask(m, c, h, r, key="Wood", sides=8, lying=False, bands="Trim"):
    c = Vector(c)
    rot = (PI / 2, 0, 0) if lying else (0, 0, 0)
    c2 = c + (Vector((0, 0, r)) if lying else Vector((0, 0, 0)))
    m.lathe(key, [(r * 0.82, 0), (r, h * 0.5), (r * 0.82, h)], sides, c2 if lying else c, rot=rot)
    rr = r * 1.02
    for t in (0.22, 0.78):
        zz = h * t
        rad = r * (0.82 + 0.18 * (1 - abs(2 * t - 1) ** 2)) + 0.05
        m.lathe(bands, [(rad - 0.03, zz - 0.09), (rad + 0.04, zz), (rad - 0.03, zz + 0.09)], sides, c2 if lying else c, rot=rot, closed=True)


# ================================================================== Fontaines
def _fontaine(m, v):
    m.col(Stone=(150, 146, 138), Stone2=(190, 186, 176), Water=(96, 160, 210), Trim=(70, 74, 86), Bronze=(112, 150, 130))
    if v == "a":  # fontaine de place à deux vasques
        R = 5.4
        m.lathe("Stone", [(R, 0), (R, 2.0), (R - 0.9, 2.0), (R - 0.9, 1.2)], 12)
        m.box("Stone2", (0, 0, 0.1), (R * 2.2, R * 2.2, 0.2), rz=PI / 12, taper=0.93) if False else None
        _cap(m, "Water", (0, 0, 1.68), R - 1.0, 12, thick=0.1)
        m.lathe("Stone2", [(1.1, 1.2), (0.7, 2.2), (0.7, 4.0)], 10)
        m.lathe("Stone2", [(0.8, 4.0), (2.5, 4.5), (2.7, 5.1), (2.2, 5.1), (0, 4.9)], 10)
        _cap(m, "Water", (0, 0, 4.95), 2.05, 10, thick=0.1)
        m.cone("Water", (0, 0, 5.0), 0.34, 2.8, 6, r2=0.08)
        m.lathe("Bronze", [(0.4, 7.7), (0.55, 8.0), (0, 8.5)], 6)
    elif v == "b":  # fontaine murale à mascaron
        m.box("Stone", (0, 2.0, 3.0), (7.4, 1.4, 6.0), taper=0.97)
        m.box("Stone2", (0, 2.0, 6.25), (8.2, 1.9, 0.5))
        m.box("Stone2", (0, 1.9, 5.4), (4.2, 0.25, 0.4))
        m.box("Trim", (0, 1.15, 4.0), (1.3, 0.5, 1.3))
        m.cone("Trim", (0, 0.9, 3.8), 0.3, 0.9, 6, rot=(PI / 2, 0, 0))
        m.beam("Water", (0, 0.2, 3.7), (0, -1.2, 1.7), 0.35, 0.3)
        m.box("Stone", (0, -0.9, 0.8), (5.6, 3.6, 1.6), taper=0.95)
        m.box("Stone2", (0, -0.9, 1.65), (6.0, 4.0, 0.3))
        m.box("Water", (0, -0.9, 1.72), (4.6, 2.8, 0.14))
        m.box("Stone2", (0, -0.9, 0.12), (7.0, 5.0, 0.24), taper=0.92)
    else:  # fontaine de village : bassin octogonal, pilier et boule, quatre becs
        R = 4.0
        m.lathe("Stone", [(R, 0), (R, 1.8), (R - 0.7, 1.8), (R - 0.7, 1.1)], 8, phase=PI / 8)
        _cap(m, "Water", (0, 0, 1.48), R - 0.8, 8, PI / 8, 0.1)
        m.box("Stone2", (0, 0, 1.2), (2.4, 2.4, 0.5), taper=0.8)
        m.box("Stone2", (0, 0, 3.2), (1.3, 1.3, 3.8), taper=(0.78, 0.78))
        m.box("Stone2", (0, 0, 5.3), (1.9, 1.9, 0.5))
        m.lathe("Stone", [(0.9, 5.5), (0.9, 5.9), (0.5, 6.4), (0, 6.5)], 8)
        for k in range(4):
            a = k * PI / 2
            dx, dy = math.cos(a), math.sin(a)
            m.beam("Trim", (dx * 0.6, dy * 0.6, 3.9), (dx * 1.5, dy * 1.5, 3.9), 0.22, 0.22)
            m.beam("Water", (dx * 1.5, dy * 1.5, 3.85), (dx * 2.2, dy * 2.2, 1.7), 0.2, 0.2)


_tag("fontaine", L_EAU, "Fontaine : a = place à deux vasques (11 studs), b = murale à mascaron, c = village octogonale. Pièce Water = eau.", _fontaine)


# ================================================================== Puits
def _puits(m, v):
    m.col(Stone=(150, 144, 134), Stone2=(188, 182, 170), Wood=(122, 86, 54), Roof=(188, 188, 188), Trim=(62, 66, 78), Water=(70, 110, 150), Brass=(200, 160, 70))
    ring = [(2.3, 0), (2.3, 2.5), (1.6, 2.5), (1.6, 1.4)]
    m.lathe("Stone", ring, 10, phase=0.15)
    _cap(m, "Water", (0, 0, 0.92), 1.55, 10, thick=0.1)
    for k in range(5):  # appareil de pierre : joints suggérés par un liseré
        pass
    m.lathe("Stone2", [(2.45, 2.45), (2.45, 2.75), (1.55, 2.75), (1.55, 2.45)], 10, phase=0.15, closed=True)
    if v == "a":  # toit à deux pans, manivelle et seau
        for sx in (-1, 1):
            m.box("Wood", (sx * 2.0, 0, 3.6), (0.5, 0.5, 4.2), taper=0.9)
        m.beam("Wood", (-2.6, 0, 6.0), (2.6, 0, 6.0), 0.5, 0.5)
        for sy in (-1, 1):
            m.box("Roof", (0, sy * 1.5, 6.4), (6.2, 3.2, 0.3), rx=sy * -0.62)
        m.box("Roof", (0, 0, 7.4), (6.3, 0.5, 0.35))
        m.beam("Trim", (-2.2, 0, 4.4), (2.2, 0, 4.4), 0.3, 0.3)
        m.beam("Wood", (2.2, 0, 4.4), (2.9, 0, 3.4), 0.25, 0.25)
        m.beam("Trim", (0, 0, 4.4), (0, 0, 2.4), 0.07, 0.07)
        m.lathe("Wood", [(0.55, 0), (0.7, 0.9)], 7, (0, 0, 1.6))
    elif v == "b":  # arche de fer forgé, petit toit conique, seau posé
        for sx in (-1, 1):
            m.beam("Trim", (sx * 2.0, 0, 2.6), (sx * 1.9, 0, 5.2), 0.28, 0.28)
        m.beam("Trim", (-1.9, 0, 5.2), (0, 0, 6.5), 0.28, 0.28)
        m.beam("Trim", (1.9, 0, 5.2), (0, 0, 6.5), 0.28, 0.28)
        m.beam("Trim", (-2.0, 0, 5.0), (2.0, 0, 5.0), 0.2, 0.2)
        m.lathe("Roof", [(1.9, 6.9), (0.5, 7.9), (0, 8.4)], 8, (0, 0, 0)) if False else None
        m.lathe("Roof", [(1.1, 5.4), (0, 6.7)], 8, (0, 0, 1.0))
        m.lathe("Brass", [(0.14, 7.7), (0.1, 8.2)], 5)
        m.lathe("Wood", [(0.5, 0), (0.65, 0.8)], 7, (1.9, 1.6, 2.5))
        m.beam("Trim", (0, 0, 5.0), (0, 0, 3.4), 0.07, 0.07)
    else:  # puits à bascule
        m.box("Wood", (3.0, 0, 3.4), (0.55, 0.55, 6.8), taper=0.85)
        m.beam("Wood", (-3.6, 0, 5.2), (4.2, 0, 7.4), 0.4, 0.4)
        m.box("Stone", (-3.9, 0, 4.9), (1.0, 1.0, 1.0), rz=0.3)
        m.beam("Trim", (-3.6, 0, 5.1), (-3.6, 0, 3.4), 0.07, 0.07)
        m.beam("Trim", (4.2, 0, 7.3), (4.2, 0, 3.0), 0.07, 0.07)
        m.lathe("Wood", [(0.5, 0), (0.65, 0.8)], 7, (4.2, 0, 2.3))
        m.box("Stone2", (3.0, 0, 0.3), (1.6, 1.6, 0.6))


_tag("puits", L_EAU, "Puits : a = toit à deux pans et manivelle, b = arche de fer forgé, c = à bascule. Pièce Water = eau.", _puits)


# ================================================================== Lavoir
def _lavoir(m, v):
    m.col(Stone=(152, 146, 136), Stone2=(190, 184, 172), Wood=(120, 84, 52), Roof=(188, 188, 188), Water=(96, 160, 210), Trim=(64, 68, 80))
    if v == "a":  # lavoir couvert : grand bassin, quatre poteaux, toit à pans
        m.box("Stone", (0, 0, 0.9), (11.0, 5.0, 1.8))
        m.box("Stone2", (0, 0, 1.85), (11.6, 5.6, 0.3))
        m.box("Water", (0, 0, 1.92), (9.8, 3.8, 0.12))
        for sx in (-1, 1):
            for sy in (-1, 1):
                m.box("Wood", (sx * 5.2, sy * 2.3, 4.1), (0.5, 0.5, 4.5))
        m.beam("Wood", (-5.3, -2.3, 6.2), (5.3, -2.3, 6.2), 0.4, 0.4)
        m.beam("Wood", (-5.3, 2.3, 6.2), (5.3, 2.3, 6.2), 0.4, 0.4)
        for sy in (-1, 1):
            m.box("Roof", (0, sy * 1.7, 7.0), (12.6, 3.6, 0.3), rx=sy * -0.5)
        m.box("Roof", (0, 0, 7.95), (12.8, 0.5, 0.35))
        for sx in (-1, 1):
            m.box("Stone2", (sx * 4.0, -2.9, 1.6), (2.4, 0.5, 0.35), rx=0.5)
    elif v == "b":  # vrai bassin : margelle haute, eau visible, dalle à laver sur le bord, muret et étagère
        m.box("Stone", (0, 0, 0.8), (9.4, 4.8, 1.6))
        for sy in (-1, 1):  # margelle : quatre bords surélevés autour de l'eau
            m.box("Stone2", (0, sy * 2.05, 2.0), (9.8, 0.7, 0.8))
        for sx in (-1, 1):
            m.box("Stone2", (sx * 4.55, 0, 2.0), (0.7, 4.8, 0.8))
        m.box("Water", (0, 0, 1.78), (8.0, 3.4, 0.14))
        m.box("Stone2", (0, -3.1, 1.1), (7.2, 1.6, 0.3), rx=0.45)
        m.box("Stone", (0, 3.0, 2.2), (10.2, 0.7, 4.4), taper=0.97)
        m.box("Stone2", (0, 3.0, 4.5), (10.6, 1.0, 0.3))
        m.box("Wood", (0, 2.5, 3.2), (8.4, 0.2, 0.2))
        for k in range(4):
            m.box("Wood", (-3.3 + k * 2.2, 2.4, 2.9), (0.14, 0.14, 0.7))
        m.box("Wood", (5.8, 0.0, 0.4), (1.2, 4.0, 0.8))
        m.lathe("Wood", [(0.55, 0), (0.7, 0.9)], 7, (5.8, 1.0, 0.8))
        m.beam("Trim", (5.8, 1.0, 0.9), (5.8, 1.0, 1.6), 0.08, 0.08)
    else:  # lavoir adossé couvert d'un appentis
        m.box("Stone", (0, 2.6, 3.4), (11.0, 0.9, 6.8), taper=0.97)
        m.box("Stone2", (0, 2.6, 6.9), (11.4, 1.2, 0.3))
        m.box("Stone", (0, -0.2, 0.8), (10.4, 4.0, 1.6))
        m.box("Stone2", (0, -0.2, 1.65), (10.8, 4.4, 0.3))
        m.box("Water", (0, -0.2, 1.72), (9.4, 3.2, 0.12))
        for x in (-5.0, 0.0, 5.0):
            m.box("Wood", (x, -2.2, 3.6), (0.5, 0.5, 4.0))
        m.beam("Wood", (-5.3, -2.2, 5.6), (5.3, -2.2, 5.6), 0.4, 0.4)
        m.box("Roof", (0, 0.2, 6.55), (11.8, 5.6, 0.3), rx=0.52)
        for x in (-3.0, 3.0):
            m.box("Stone2", (x, -2.6, 1.5), (2.6, 0.9, 0.3), rx=0.5)


_tag("lavoir", L_EAU, "Lavoir : a = couvert (11 x 5), b = bassin adossé à dalle inclinée, c = adossé sous appentis. Pièce Water = eau.", _lavoir)


# ================================================================== Abreuvoir
def _abreuvoir(m, v):
    m.col(Wood=(122, 88, 56), Wood2=(150, 112, 74), Stone=(150, 144, 134), Water=(96, 160, 210), Trim=(64, 68, 80), Hay=(214, 190, 112))
    if v == "a":  # auge de bois sur pieds
        m.box("Wood", (0, 0, 1.2), (6.4, 1.8, 0.4))
        for sy in (-1, 1):
            m.box("Wood", (0, sy * 0.85, 1.7), (6.4, 0.25, 1.1), rx=sy * 0.12)
        for sx in (-1, 1):
            m.box("Wood", (sx * 3.1, 0, 1.7), (0.3, 1.8, 1.1))
            m.box("Wood2", (sx * 2.7, 0, 0.6), (0.5, 1.6, 1.2), taper=0.85)
        m.box("Water", (0, 0, 2.0), (5.8, 1.3, 0.12))
    elif v == "b":  # auge de pierre et pompe
        m.box("Stone", (0, 0, 1.1), (6.4, 2.2, 2.2), taper=0.96)
        m.box("Water", (0, 0, 2.05), (5.4, 1.4, 0.12)) if False else None
        m.box("Stone", (0, 0, 2.3), (6.6, 2.4, 0.3))
        m.box("Water", (0, 0, 2.43), (5.6, 1.5, 0.1))
        m.box("Stone", (3.9, 0, 1.2), (1.4, 1.4, 2.4), taper=0.9)
        m.beam("Trim", (3.9, 0, 2.4), (3.9, 0, 5.2), 0.5, 0.5)
        m.beam("Trim", (3.9, 0, 4.9), (2.9, 0, 4.0), 0.3, 0.3)
        m.beam("Trim", (3.9, 0, 5.1), (4.9, 0, 5.8), 0.2, 0.2)
        m.box("Trim", (3.9, 0, 5.4), (0.9, 0.9, 0.3))
    else:  # tronc creusé et foin
        m.lathe("Wood2", [(1.0, -3.3), (1.0, 3.3)], 7, (0, 0, 1.0), rot=(PI / 2, 0, 0))
        m.box("Water", (0, 0, 1.98), (1.3, 5.4, 0.1))
        m.box("Hay", (-0.4, 4.3, 0.7), (2.4, 1.6, 1.4), rz=0.3, taper=0.7)
        m.box("Wood", (0, 2.4, 0.4), (2.4, 0.4, 0.8))
        m.box("Wood", (0, -2.4, 0.4), (2.4, 0.4, 0.8))
        m.beam("Wood", (3.0, 0, 0.3), (3.0, 3.0, 0.3), 0.4, 0.4)


_tag("abreuvoir", L_EAU, "Abreuvoir : a = auge de bois, b = pierre avec pompe, c = tronc creusé et foin. Pièce Water = eau.", _abreuvoir)


# ================================================================== Banc
def _banc(m, v):
    m.col(Wood=(142, 100, 62), Wood2=(176, 138, 92), Stone=(154, 148, 138), Trim=(56, 60, 72), Paint=(222, 222, 222))
    if v == "a":  # banc de village à dossier
        for sx in (-1, 1):
            m.box("Wood", (sx * 2.5, 0, 1.0), (0.45, 1.8, 2.0), taper=0.9)
            m.beam("Wood", (sx * 2.5, 0.8, 1.8), (sx * 2.5, 1.2, 3.1), 0.4, 0.4)
        for k in range(3):
            m.box("Paint", (0, -0.55 + k * 0.55, 2.05), (6.0, 0.48, 0.22))
        for z in (2.8, 3.4):
            m.box("Paint", (0, 1.15, z), (6.0, 0.22, 0.4), rx=-0.12)
        m.beam("Wood", (-2.5, -0.6, 1.4), (2.5, -0.6, 1.4), 0.2, 0.2)
    elif v == "b":  # banc de pierre sur deux dalles
        for sx in (-1, 1):
            m.box("Stone", (sx * 2.3, 0, 0.9), (0.9, 1.9, 1.8), taper=0.92)
        m.box("Stone", (0, 0, 1.95), (6.2, 1.9, 0.3), bev=0.05)
        m.box("Wood", (0, -0.2, 2.2), (5.2, 1.2, 0.2))
    else:  # banc de parc à pieds de fonte
        for sx in (-2.4, 2.4):
            m.beam("Trim", (sx, -0.7, 0), (sx, -0.7, 1.9), 0.3, 0.3)
            m.beam("Trim", (sx, 0.9, 0), (sx, 0.9, 1.9), 0.3, 0.3)
            m.beam("Trim", (sx, 0.9, 1.9), (sx, 1.2, 3.5), 0.3, 0.3)
            m.beam("Trim", (sx, -0.7, 1.9), (sx, 0.9, 1.9), 0.3, 0.3)
            m.beam("Trim", (sx, 0.0, 1.9), (sx, 0.0, 2.7), 0.25, 0.25)
        for k in range(4):
            m.box("Paint", (0, -0.75 + k * 0.5, 2.0), (5.9, 0.42, 0.18))
        for z in (2.7, 3.3):
            m.box("Paint", (0, 1.1, z), (5.9, 0.2, 0.46), rx=-0.15)
        m.beam("Trim", (-2.4, -0.1, 2.7), (2.4, -0.1, 2.7), 0.15, 0.15) if False else None


_tag("banc", L_RUE, "Banc : a = village à dossier, b = pierre, c = parc à pieds de fonte. Pièce Paint teintable.", _banc)


# ================================================================== Tonneau
def _tonneau(m, v):
    m.col(Wood=(132, 92, 56), Trim=(58, 60, 70), Water=(96, 160, 210), Wood2=(160, 120, 80))
    if v == "a":
        _cask(m, (0, 0, 0), 3.0, 1.35, sides=10)
        _cap(m, "Wood2", (0, 0, 2.96), 1.0, 10, thick=0.08)
    elif v == "b":  # trois tonneaux, deux au sol et un dessus
        _cask(m, (-1.4, 0, 0), 2.8, 1.25, sides=8)
        _cask(m, (1.4, 0.1, 0), 2.8, 1.25, sides=8)
        _cask(m, (0, 0.05, 2.8), 2.8, 1.25, sides=8)
        m.box("Wood2", (0, -1.0, 0.1), (4.6, 0.3, 0.2)) if False else None
    else:  # tonneau couché sur chantier avec robinet
        for sx in (-1, 1):
            m.box("Wood", (sx * 1.1, 0, 0.55), (0.5, 3.4, 1.1), taper=0.9)
            m.box("Wood", (sx * 1.1, 0, 1.15), (0.6, 3.0, 0.3), ry=0.0)
        m.lathe("Wood", [(1.1, 0), (1.35, 1.7), (1.1, 3.4)], 10, (0, -1.7, 2.1), rot=(-PI / 2, 0, 0))
        for yy in (-1.15, 1.15):
            rad = 1.36
            m.lathe("Trim", [(rad - 0.03, -0.09), (rad + 0.04, 0), (rad - 0.03, 0.09)], 10, (0, yy, 2.1), rot=(-PI / 2, 0, 0), closed=True)
        m.beam("Trim", (0, -1.9, 1.7), (0, -2.6, 1.5), 0.2, 0.2)
        _cap(m, "Wood2", (0, -1.64, 2.1), 1.05, 10, thick=0.08, rot=(PI / 2, 0, 0))


_tag("tonneau", L_STOCK, "Tonneau : a = debout, b = trois empilés, c = couché sur chantier avec robinet.", _tonneau)


# ================================================================== Caisse
def _crate(m, c, s, key="Wood", rz=0.0, lid=True):
    x, y, z = c
    m.box(key, (x, y, z + s / 2), (s, s, s), rz=rz, bev=0.04)
    m.box("Wood2", (x, y, z + s + 0.08), (s * 1.04, s * 1.04, 0.16), rz=rz) if lid else None
    for dz in (0.14, s - 0.14):
        pass


def _caisse(m, v):
    m.col(Wood=(150, 108, 66), Wood2=(176, 136, 90), Trim=(60, 62, 72), Sack=(210, 192, 156), Hay=(214, 190, 112))
    rng = random.Random("caisse" + v)
    if v == "a":  # caisse à lattes, couvercle entrouvert
        m.box("Wood", (0, 0, 1.2), (2.8, 2.2, 2.4), bev=0.05)
        for sy in (-1, 1):
            m.box("Wood2", (0, sy * 1.13, 1.2), (2.8, 0.1, 0.35), rz=0.0)
            m.box("Wood2", (0, sy * 1.13, 0.5), (2.8, 0.1, 0.3))
            m.box("Wood2", (0, sy * 1.13, 1.9), (2.8, 0.1, 0.3))
        m.box("Wood2", (0.4, 0.1, 2.5), (2.6, 2.0, 0.2), rz=0.1, rx=0.1)
        m.box("Hay", (-0.3, 0.0, 2.3), (1.8, 1.4, 0.5), taper=0.7)
    elif v == "b":  # pile de trois caisses
        _crate(m, (-1.2, 0, 0), 2.4, rz=0.05)
        _crate(m, (1.4, 0.2, 0), 2.0, rz=-0.1)
        _crate(m, (-0.5, 0.0, 2.55), 2.0, rz=0.3)
        m.box("Trim", (-1.2, -1.25, 1.2), (2.2, 0.1, 0.2), rz=0.05)
    else:  # caisses et sacs de grain
        _crate(m, (-1.4, 0, 0), 2.2, rz=0.08)
        for k, (x, y, rz) in enumerate(((1.2, -0.4, 0.2), (2.3, 0.8, -0.4), (1.5, 0.9, 0.5))):
            m.blob("Sack", (x, y, 0.85 + (1.0 if k == 2 else 0)), (0.95, 0.75, 0.85), 3, 7, rough=0.08, seed=k) if hasattr(m, "blob") else None
        m.box("Trim", (1.2, -0.4, 1.65), (0.5, 0.2, 0.1))


_tag("caisse", L_STOCK, "Caisses : a = ouverte avec foin, b = pile de trois, c = caisse et sacs de grain.", _caisse)


# ================================================================== Charrette
def _charrette(m, v):
    m.col(Wood=(138, 96, 58), Wood2=(172, 130, 86), Trim=(58, 60, 70), Hay=(214, 190, 112), Sack=(210, 192, 156), Paint=(222, 222, 222))
    if v == "a":  # charrette à bras, chargée de foin
        m.box("Wood", (0, 0.4, 2.0), (4.0, 5.0, 0.3))
        for sx in (-1, 1):
            m.box("Wood", (sx * 1.9, 0.4, 2.7), (0.2, 5.0, 1.2))
            m.beam("Wood", (sx * 1.2, -2.0, 1.9), (sx * 1.2, -5.8, 2.6), 0.3, 0.3)
        m.beam("Wood", (-1.2, -5.8, 2.6), (1.2, -5.8, 2.6), 0.3, 0.3)
        m.box("Wood", (0, 2.9, 2.7), (4.0, 0.2, 1.2))
        m.box("Hay", (0, 0.5, 3.5), (3.6, 4.4, 1.6), rz=0.02, taper=0.85)
        _wheel(m, (-2.35, 0.4, 1.7), 1.7)
        _wheel(m, (2.35, 0.4, 1.7), 1.7)
        m.beam("Trim", (-2.35, 0.4, 1.7), (2.35, 0.4, 1.7), 0.2, 0.2)
    elif v == "b":  # chariot de ferme à quatre roues, ridelles
        m.box("Wood", (0, 0, 2.4), (4.6, 10.0, 0.3))
        for sx in (-1, 1):
            m.box("Wood2", (sx * 2.2, 0, 3.4), (0.2, 10.0, 1.8))
        for sy in (-1, 1):
            m.box("Wood2", (0, sy * 4.9, 3.4), (4.6, 0.2, 1.8))
        m.box("Hay", (0, 0.3, 4.6), (4.0, 8.6, 1.6), taper=0.8)
        for yy in (-3.2, 3.2):
            m.beam("Trim", (-2.7, yy, 1.5), (2.7, yy, 1.5), 0.2, 0.2)
            _wheel(m, (-2.7, yy, 1.5), 1.5, w=0.25)
            _wheel(m, (2.7, yy, 1.5), 1.5, w=0.25)
        m.beam("Wood", (0, -4.9, 2.3), (0, -8.8, 2.0), 0.4, 0.4)
    else:  # brouette de marché, caisses de légumes
        m.box("Wood", (0, 0.3, 1.7), (2.6, 3.2, 0.25))
        for sx in (-1, 1):
            m.box("Wood2", (sx * 1.2, 0.3, 2.2), (0.15, 3.2, 0.9), rx=0.0)
            m.beam("Wood", (sx * 0.9, -1.2, 1.6), (sx * 0.9, -4.6, 2.4), 0.25, 0.25)
        m.box("Wood2", (0, 1.95, 2.2), (2.6, 0.15, 0.9))
        m.box("Sack", (0.1, 0.5, 2.5), (2.0, 2.2, 0.9), taper=0.6)
        _wheel(m, (0, -1.6, 1.0), 1.0, w=0.22, spokes=2)
        for sx in (-1, 1):
            m.beam("Wood", (sx * 0.9, 1.7, 1.6), (sx * 0.9, 1.9, 0.0), 0.25, 0.25)


_tag("charrette", L_STOCK, "Charrette : a = à bras avec foin, b = chariot à quatre roues, c = brouette de marché. Pièce Hay / Sack teintable.", _charrette)


# ================================================================== Enseignes
def _enseigne(m, v):
    m.col(Wood=(110, 76, 48), Paint=(222, 222, 222), Trim=(56, 58, 68), Brass=(214, 172, 72), Terra=(178, 98, 70))
    # potence : platine au mur (x = 0 -> mur à y = +0.2), bras sortant vers -Y
    m.box("Trim", (0, 0.1, 5.2), (0.9, 0.2, 1.3))
    m.beam("Wood", (0, 0.2, 5.0), (0, -3.6, 5.6), 0.35, 0.35)
    m.beam("Wood", (0, 0.2, 3.9), (0, -2.0, 5.1), 0.25, 0.25)
    m.box("Trim", (0, -3.6, 5.4), (0.18, 0.18, 0.5)) if False else None
    for yy in (-1.2, -3.2):
        m.beam("Trim", (0, yy, 5.45 + (-yy) * 0.0), (0, yy, 4.7), 0.07, 0.07)
    # plaque suspendue
    m.box("Paint", (0, -2.2, 3.7), (0.3, 3.4, 2.1))
    m.box("Wood", (0, -2.2, 4.8), (0.4, 3.6, 0.18))
    m.box("Wood", (0, -2.2, 2.6), (0.4, 3.6, 0.18))
    if v == "a":  # taverne : chope à anse et mousse
        m.lathe("Brass", [(0.5, 0), (0.56, 0.2), (0.56, 1.25)], 8, (0.25, -2.2, 2.85), rot=(0, 0, 0))
        m.lathe("Paint", [(0.56, 1.25), (0.64, 1.5), (0.45, 1.7)], 8, (0.25, -2.2, 2.85))
        m.torus("Brass", (0.25, -1.55, 3.45), 0.34, 0.09, 8, 4, rot=(0, PI / 2, 0))
    elif v == "b":  # boulangerie : miche scarifiée
        m.blob("Terra", (0.25, -2.2, 3.5), (0.3, 1.35, 0.8), 3, 8, rough=0.04, seed=1)
        for k in range(3):
            m.box("Brass", (0.52, -2.75 + k * 0.55, 3.75), (0.08, 0.14, 0.7), rz=0.0, ry=0.0, rx=0.5)
    else:  # apothicaire : fiole ronde et bouchon
        m.blob("Terra", (0.25, -2.2, 3.4), (0.3, 0.85, 0.85), 4, 8, rough=0.0, seed=0)
        m.box("Terra", (0.25, -2.2, 4.2), (0.3, 0.4, 0.5))
        m.box("Brass", (0.25, -2.2, 4.55), (0.34, 0.5, 0.16))


_tag("enseigne", L_RUE, "Enseigne de façade à potence : a = taverne (chope), b = boulangerie (miche), c = apothicaire (fiole). Plaque Paint teintable.", _enseigne)


# ================================================================== Panneau de quête
def _quete(m, v):
    m.col(Wood=(118, 82, 52), Paint=(222, 222, 222), Paper=(236, 228, 204), Trim=(60, 62, 72), Roof=(188, 188, 188), Cloth=(224, 224, 224))
    rng = random.Random("quete" + v)
    if v == "a":  # grand panneau couvert sur deux poteaux
        for sx in (-1, 1):
            m.box("Wood", (sx * 3.0, 0, 3.6), (0.55, 0.55, 7.2), taper=0.92)
        m.box("Paint", (0, -0.1, 4.2), (6.0, 0.3, 3.8))
        m.beam("Wood", (-3.4, 0, 6.2), (3.4, 0, 6.2), 0.45, 0.45)
        for sy in (-1, 1):
            m.box("Roof", (0, sy * 0.9, 6.9), (7.6, 1.9, 0.25), rx=sy * -0.55)
        for k in range(6):
            m.box("Paper", (-2.3 + (k % 3) * 2.3 + rng.uniform(-0.2, 0.2), -0.3, 5.0 - (k // 3) * 1.7), (1.5, 0.05, 1.2), ry=rng.uniform(-0.1, 0.1))
        m.box("Trim", (0, -0.3, 2.45), (6.0, 0.1, 0.12)) if False else None
    elif v == "b":  # panneau double face, petit auvent
        m.box("Wood", (0, 0, 3.1), (0.5, 0.5, 6.2), taper=0.9)
        m.box("Paint", (0, 0, 4.2), (4.2, 0.35, 3.0))
        for sy in (-1, 1):
            for k in range(3):
                m.box("Paper", (-1.3 + k * 1.3, sy * 0.22, 4.4 - (k % 2) * 0.9), (1.0, 0.05, 1.2), ry=rng.uniform(-0.1, 0.1))
        m.box("Wood", (0, 0, 6.0), (4.8, 1.2, 0.3), taper=0.9)
        m.box("Wood", (0, 0, 2.2), (4.4, 0.5, 0.3))
        m.box("Trim", (0, 0, 0.3), (2.4, 2.4, 0.6), taper=0.8)
    else:  # poteau de carrefour : planche de quêtes et flèches
        m.box("Wood", (0, 0, 3.5), (0.6, 0.6, 7.0), taper=0.9)
        m.box("Paint", (0, -0.45, 4.6), (3.4, 0.25, 2.6))
        m.box("Paper", (-0.7, -0.62, 4.9), (1.2, 0.05, 1.3))
        m.box("Paper", (0.8, -0.62, 4.5), (1.0, 0.05, 1.5), ry=0.1)
        for k, (z, ry) in enumerate(((6.4, 0.2), (7.2, -0.3))):
            m.box("Wood", (0.9 * (1 - 2 * (k % 2)), 0, z), (2.2, 0.2, 0.7), rz=ry)
        m.box("Trim", (0, 0, 0.3), (1.8, 1.8, 0.6), taper=0.8)


_tag("panneau_quete", L_RUE, "Panneau de quêtes : a = couvert à deux poteaux, b = double face à auvent, c = carrefour avec flèches. Paint teintable.", _quete)


# ================================================================== Statue de place
def _statue(m, v):
    m.col(Stone=(160, 156, 148), Stone2=(198, 194, 184), Bronze=(112, 150, 130), Trim=(70, 72, 84), Brass=(214, 172, 72))
    # socle large à trois degrés
    m.box("Stone", (0, 0, 0.6), (6.4, 6.4, 1.2), taper=0.95)
    m.box("Stone2", (0, 0, 1.55), (5.0, 5.0, 0.7), taper=0.92)
    m.box("Stone", (0, 0, 3.5), (3.6, 3.6, 3.2), taper=(0.86, 0.86))
    m.box("Stone2", (0, 0, 5.3), (4.2, 4.2, 0.4))
    z0 = 5.5
    if v == "a":  # chevalier : cape, bouclier, épée
        with m.at((0, 0, z0), s=1.6):
            m.lathe("Bronze", [(1.15, 0), (1.2, 1.4), (1.0, 3.0), (1.1, 3.4)], 8)  # jupe d'armure
            m.box("Bronze", (0, 0, 3.5), (2.7, 1.1, 0.7), bev=0.05)  # épaules
            m.blob("Bronze", (0, 0, 4.4), (0.6, 0.6, 0.72), 3, 7, seed=2)
            m.box("Bronze", (0, 0, 5.15), (0.9, 0.9, 0.3), taper=0.6)  # cimier
            m.box("Bronze", (0, 0.95, 2.4), (2.5, 0.35, 4.6), rx=-0.1, taper=(0.55, 1.0))  # cape tombante
            m.box("Bronze", (0, 1.25, 0.5), (3.0, 0.4, 1.0), rx=-0.18)  # plis au sol
            m.beam("Bronze", (1.25, 0, 3.3), (1.55, -0.45, 2.1), 0.5, 0.5)
            m.beam("Bronze", (-1.25, 0, 3.3), (-1.5, -0.45, 2.3), 0.5, 0.5)
            m.box("Bronze", (-1.7, -0.6, 2.4), (0.25, 1.4, 2.0), taper=0.8)  # bouclier
            m.beam("Brass", (1.55, -0.55, 0.9), (1.55, -0.55, 5.8), 0.2, 0.34)
            m.box("Brass", (1.55, -0.55, 2.2), (1.2, 0.22, 0.2))
    elif v == "b":  # femme drapée à la cruche
        with m.at((0, 0, z0), s=1.6):
            m.lathe("Bronze", [(1.5, 0), (1.35, 0.9), (1.0, 2.2), (0.75, 3.2), (0.85, 3.5)], 8)  # robe évasée
            m.box("Bronze", (0, 0, 3.4), (2.3, 1.0, 0.45), bev=0.05)  # châle sur les épaules
            m.box("Bronze", (0.3, -0.52, 2.5), (1.6, 0.2, 1.8), rx=0.1, rz=0.15, taper=0.8)  # drapé avant
            m.blob("Bronze", (0, 0, 4.25), (0.55, 0.52, 0.65), 3, 7, seed=4)
            m.box("Bronze", (0, 0.5, 4.6), (1.1, 0.5, 0.8), rx=-0.2)  # voile retombant
            m.beam("Bronze", (0.95, 0, 3.4), (1.7, -0.45, 4.4), 0.45, 0.45)
            m.lathe("Brass", [(0.55, 0), (0.75, 0.5), (0.55, 1.0), (0.28, 1.3)], 8, (1.85, -0.5, 4.2))
            m.beam("Bronze", (-0.95, 0, 3.3), (-1.3, -0.4, 2.0), 0.45, 0.45)
    else:  # colonne commémorative flanquée de deux étendards de bronze
        with m.at((0, 0, z0), s=1.0):
            m.box("Stone2", (0, 0, 3.8), (2.2, 2.2, 7.6), taper=(0.82, 0.82))
            m.box("Stone", (0, 0, 7.8), (2.9, 2.9, 0.5))
            m.blob("Bronze", (0, 0, 9.0), (1.25, 1.25, 1.25), 3, 8, seed=1)
            m.lathe("Brass", [(0.28, 10.1), (0.45, 10.7), (0, 12.2)], 5)
            for sx in (-1, 1):
                m.box("Bronze", (sx * 2.4, 0, 2.2), (0.3, 2.2, 4.0), rz=0.0, taper=(1.0, 0.7))
                m.beam("Brass", (sx * 2.4, 0, 4.6), (sx * 2.4, 0, 7.0), 0.18, 0.18)
            m.box("Stone", (0, 0, 0.5), (4.6, 2.4, 1.0), taper=0.9)


_tag("statue_place", L_RUE, "Statue de place sur socle large : a = chevalier à cape et bouclier, b = femme drapée à la cruche, c = colonne commémorative à étendards (13 studs).", _statue)


# ================================================================== Kiosque de parc
def _kiosque(m, v):
    m.col(Stone=(168, 162, 150), Wood=(236, 232, 220), Roof=(188, 188, 188), Trim=(60, 64, 76), Paint=(222, 222, 222), Brass=(214, 172, 72), Stone2=(196, 190, 178))
    if v == "a":  # kiosque à musique octogonal
        m.lathe("Stone", [(7.2, 0), (7.2, 1.6), (6.6, 1.6)], 8, phase=PI / 8)
        m.lathe("Stone2", [(6.6, 1.6), (6.6, 1.9), (0, 1.9)], 8, phase=PI / 8, cap=False)
        for k in range(8):
            a = k * TAU / 8 + PI / 8
            x, y = math.cos(a) * 5.9, math.sin(a) * 5.9
            m.box("Wood", (x, y, 5.1), (0.55, 0.55, 6.4), taper=0.9)
            b = (k + 1) * TAU / 8 + PI / 8
            if k != 0:
                m.beam("Paint", (x, y, 2.9), (math.cos(b) * 5.9, math.sin(b) * 5.9, 2.9), 0.25, 0.25)
        m.lathe("Roof", [(7.6, 8.2), (6.0, 8.7), (0.0, 12.2)], 8, phase=PI / 8)
        m.lathe("Brass", [(0.25, 12.1), (0.4, 12.6), (0, 13.6)], 5)
        for sy in (-1,):  # escalier avant
            for st in range(3):
                m.box("Stone", (0, -7.5 - st * 0.0 + st * -0.8 + 0.0, 0.45 + (2 - st) * -0.0 + 0.0), (3.0, 0.9, 0.6 + (2 - st) * 0.5 - 0.0 if False else 0.5)) if False else None
        for st in range(3):
            m.box("Stone", (0, -7.3 - st * 0.8, 0.5 - st * 0.0 + (2 - st) * 0.0), (3.4, 0.8, 1.6 - st * 0.5))
    elif v == "b":  # pavillon carré à toit à quatre pans
        m.box("Stone", (0, 0, 0.8), (13.0, 13.0, 1.6), taper=0.97)
        for sx in (-1, 1):
            for sy in (-1, 1):
                m.box("Wood", (sx * 5.4, sy * 5.4, 5.0), (0.7, 0.7, 6.8), taper=0.9)
        for z, w in ((8.2, 0.5),):
            m.beam("Paint", (-5.4, -5.4, z), (5.4, -5.4, z), w, w)
            m.beam("Paint", (-5.4, 5.4, z), (5.4, 5.4, z), w, w)
            m.beam("Paint", (-5.4, -5.4, z), (-5.4, 5.4, z), w, w)
            m.beam("Paint", (5.4, -5.4, z), (5.4, 5.4, z), w, w)
        m.lathe("Roof", [(9.6, 8.5), (0.0, 12.4)], 4, phase=PI / 4)
        m.beam("Wood", (-5.4, -5.4, 3.2), (5.4, -5.4, 3.2), 0.25, 0.25) if False else None
        for sx in (-1, 1):
            m.beam("Paint", (sx * 5.4, -5.4, 3.4), (sx * 5.4, 5.4, 3.4), 0.3, 0.3)
        m.beam("Paint", (-5.4, 5.4, 3.4), (5.4, 5.4, 3.4), 0.3, 0.3)
        m.lathe("Brass", [(0.2, 12.3), (0.3, 12.8), (0, 13.8)], 5)
    else:  # gloriette ronde à lanterne
        m.lathe("Stone", [(6.0, 0), (6.0, 1.2), (5.4, 1.2)], 10)
        for k in range(6):
            a = k * TAU / 6
            x, y = math.cos(a) * 5.0, math.sin(a) * 5.0
            m.beam("Trim", (x, y, 1.2), (x, y, 8.0), 0.4, 0.4)
            b = (k + 1) * TAU / 6
            m.beam("Trim", (x, y, 8.0), (math.cos(b) * 5.0, math.sin(b) * 5.0, 8.0), 0.3, 0.3)
            m.beam("Trim", (x, y, 8.0), (0, 0, 10.6), 0.2, 0.2)
        m.lathe("Roof", [(6.4, 8.0), (5.0, 8.4), (0.6, 11.4)], 6)
        m.lathe("Brass", [(0.5, 11.2), (0.5, 12.0), (0.25, 12.4), (0, 12.8)], 6)
        m.lathe("Paint", [(5.2, 2.5), (5.2, 3.0)], 6, closed=False, cap=False) if False else None


_tag("kiosque", L_RUE, "Kiosque de parc : a = à musique octogonal, b = pavillon carré, c = gloriette ronde. Paint et Roof teintables.", _kiosque)


# ================================================================== Pots de fleurs
def _fleur(m, c, h, rng, key="Petal"):
    x, y, z = c
    m.beam("Leaf", (x, y, z), (x + rng.uniform(-0.2, 0.2), y + rng.uniform(-0.2, 0.2), z + h), 0.1, 0.1)
    top = (x, y, z + h)
    m.lathe(key, [(0.0, 0), (0.42, 0.18), (0.3, 0.45), (0, 0.55)], 5, (top[0], top[1], top[2] - 0.05))


def _pots(m, v):
    m.col(Terra=(178, 98, 70), Leaf=(84, 134, 70), Petal=(230, 230, 230), Wood=(130, 92, 58), Trim=(58, 60, 70), Stone=(150, 144, 134))
    rng = random.Random("pots" + v)
    if v == "a":  # pot unique, haut
        m.lathe("Terra", [(0.7, 0), (1.1, 0.4), (1.3, 1.8), (1.45, 2.1), (1.2, 2.2), (1.15, 2.0)], 8)
        m.blob("Leaf", (0, 0, 2.7), (1.2, 1.2, 0.8), 3, 7, rough=0.1, seed=3)
        for k in range(5):
            a = k * TAU / 5
            _fleur(m, (math.cos(a) * 0.55, math.sin(a) * 0.55, 2.8), rng.uniform(0.7, 1.3), rng)
        _fleur(m, (0, 0, 2.9), 1.6, rng)
    elif v == "b":  # jardinière de fenêtre
        m.box("Wood", (0, 0, 0.7), (5.4, 1.2, 1.4), taper=0.92)
        m.box("Trim", (0, -0.62, 0.45), (5.5, 0.06, 0.14))
        m.box("Trim", (0, -0.62, 1.0), (5.5, 0.06, 0.14))
        m.blob("Leaf", (0, 0, 1.55), (2.6, 0.55, 0.45), 3, 7, rough=0.1, seed=5)
        for k in range(7):
            _fleur(m, (-2.2 + k * 0.72, rng.uniform(-0.2, 0.2), 1.6), rng.uniform(0.6, 1.1), rng)
    else:  # étagère à trois pots
        m.box("Stone", (0, 0, 0.6), (4.8, 1.6, 1.2), taper=0.95)
        for k, x in enumerate((-1.6, 0, 1.6)):
            hh = 1.0 + 0.2 * k
            m.lathe("Terra", [(0.4, 0), (0.7, 0.2), (0.75, hh)], 7, (x, 0, 1.2))
            m.blob("Leaf", (x, 0, 1.2 + hh + 0.25), (0.7, 0.7, 0.5), 3, 6, rough=0.1, seed=k)
            for j in range(2 + k):
                _fleur(m, (x + (j - 1) * 0.3, 0.1 * j, 1.2 + hh + 0.3), rng.uniform(0.5, 1.0), rng)


_tag("pots_fleurs", L_JARDIN, "Pots de fleurs : a = grand pot, b = jardinière, c = muret à trois pots. Petal teintable (gris clair).", _pots)


# ================================================================== Étendoir
def _etendoir(m, v):
    m.col(Wood=(130, 92, 58), Cloth=(224, 224, 224), Trim=(58, 60, 70), Rope=(196, 168, 120))
    rng = random.Random("etend" + v)

    def sheet(x0, x1, y, ztop, drop, sag=0.3):
        from mp_core import Vector as V
        grid = []
        for r in range(3):
            t = r / 2
            row = []
            for c in range(4):
                u = c / 3
                row.append(V((x0 + (x1 - x0) * u, y + 0.12 * math.sin(u * PI) * (1 if r else 0), ztop - t * drop - sag * math.sin(u * PI) * (1 - t))))
            grid.append(row)
        m.cloth("Cloth", grid, 0.1)
    if v == "a":  # deux poteaux, une corde, trois linges
        for sx in (-1, 1):
            m.box("Wood", (sx * 3.6, 0, 3.4), (0.4, 0.4, 6.8), taper=0.85)
        m.beam("Rope", (-3.6, 0, 6.5), (3.6, 0, 6.5), 0.08, 0.08)
        for k, (x0, x1, d) in enumerate(((-3.2, -1.7, 3.0), (-1.3, 0.5, 2.2), (0.9, 3.1, 3.6))):
            sheet(x0, x1, 0.0, 6.4, d)
    elif v == "b":  # séchoir en A
        for sy in (-1, 1):
            for sx in (-1, 1):
                m.beam("Wood", (sx * 3.0, sy * 1.6, 0), (sx * 3.0, 0, 6.0), 0.3, 0.3)
        m.beam("Wood", (-3.0, 0, 6.0), (3.0, 0, 6.0), 0.3, 0.3)
        for z in (2.2, 4.1):
            for sy in (-1, 1):
                m.beam("Wood", (-3.0, sy * (1.6 * (1 - z / 6)), z), (3.0, sy * (1.6 * (1 - z / 6)), z), 0.2, 0.2)
        for k in range(2):
            sheet(-2.4 + k * 2.8, 0.0 + k * 2.8, -0.12, 6.1, 3.2, 0.1)
    else:  # trois poteaux et deux cordes, linge varié
        for x in (-5.0, 0, 5.0):
            m.box("Wood", (x, 0, 3.3), (0.4, 0.4, 6.6), taper=0.85)
        for z in (6.2, 4.2):
            m.beam("Rope", (-5.0, 0, z), (5.0, 0, z), 0.08, 0.08)
        for x0, x1, z, d in ((-4.6, -2.8, 6.1, 2.6), (-2.2, -0.4, 6.1, 3.2), (0.6, 2.4, 6.1, 2.4), (3.0, 4.6, 6.1, 3.0), (-4.2, -2.6, 4.1, 1.8), (-1.4, 0.4, 4.1, 2.0)):
            sheet(x0, x1, 0.0, z, d, 0.15)


_tag("etendoir", L_JARDIN, "Étendoir à linge : a = deux poteaux, b = séchoir en A, c = trois poteaux et deux cordes. Cloth teintable (gris clair).", _etendoir)


# ================================================================== Tas de bois
def _bois_log(m, c, L, r, key="Wood", sides=5):
    x, y, z = c
    m.lathe(key, [(r, -L / 2), (r * 0.97, L / 2)], sides, (x, y, z), rot=(-PI / 2, 0, 0))
    _cap(m, "Cut", (x, y - L / 2 + 0.02, z), r * 0.9, sides, thick=0.06, rot=(PI / 2, 0, 0))


def _tas_bois(m, v):
    m.col(Wood=(128, 92, 62), Cut=(236, 214, 168), Wood2=(170, 134, 92), Roof=(150, 120, 84), Trim=(70, 72, 84))
    rng = random.Random("tas" + v)
    if v == "a":  # corde de bois sous appentis
        L, r = 6.0, 0.42
        for row in range(4):
            n = 6 - (row % 2)
            for k in range(n):
                _bois_log(m, (-2.6 + k * 1.05 + (0.5 if row % 2 else 0), 0, 0.5 + row * 0.9), L, r + 0.05)
        for sx in (-1, 1):
            m.box("Wood2", (sx * 3.9, 0, 2.6), (0.4, 0.4, 5.2))
        m.box("Roof", (0, 0.0, 5.4), (9.2, 7.6, 0.3), rx=-0.18)
    elif v == "b":  # pile en tas ordonné de bûches fendues
        L, r = 4.0, 0.5
        for row in range(4):
            for k in range(6 - row):
                _bois_log(m, (-2.5 + row * 0.5 + k * 1.0, 0, 0.5 + row * 0.9), L, r)
        for sx in (-1, 1):
            m.box("Wood2", (sx * 3.6, 0, 1.6), (0.35, 0.35, 3.2))
    else:  # bûches en vrac, billot et hache
        for k in range(8):
            _bois_log(m, (rng.uniform(-2.0, 2.0), rng.uniform(-1.6, 1.6), 0.45 + (0.8 if k > 4 else 0)), rng.uniform(3.4, 4.6), 0.45)
        m.lathe("Wood", [(1.0, 0), (0.9, 1.5)], 7, (4.2, -1.5, 0))
        _cap(m, "Cut", (4.2, -1.5, 1.46), 0.88, 7, thick=0.08)
        m.beam("Wood2", (4.1, -1.5, 1.5), (3.5, -1.5, 4.0), 0.3, 0.25)
        m.box("Trim", (4.05, -1.5, 3.2), (1.0, 0.15, 0.7))


_tag("tas_bois", L_STOCK, "Tas de bois : a = corde sous appentis, b = pile de bûches fendues, c = vrac avec billot et hache.", _tas_bois)


# ================================================================== Clôtures
def _cloture(m, v):
    m.col(Wood=(150, 110, 70), Paint=(222, 222, 222), Stone=(156, 150, 140), Trim=(54, 58, 70), Wood2=(124, 90, 58))
    if v == "a":  # clôture à piquets, module de 8 studs
        for k in range(9):
            x = -4.0 + k * 1.0
            m.box("Paint", (x, 0, 1.6), (0.5, 0.2, 3.2), taper=(0.9, 1.0)) if False else None
            m.box("Paint", (x, 0, 1.6), (0.5, 0.2, 3.0))
            m.box("Paint", (x, 0, 3.15), (0.5, 0.2, 0.3), taper=0.4)
        for z in (0.9, 2.2):
            m.box("Wood", (0, 0.2, z), (8.6, 0.2, 0.3))
        for x in (-4.2, 4.2):
            m.box("Wood2", (x, 0.1, 1.8), (0.5, 0.5, 3.6))
    elif v == "b":  # lisse et poteaux (pâture)
        for x in (-4.0, 0, 4.0):
            m.box("Wood2", (x, 0, 2.0), (0.6, 0.6, 4.0), taper=0.9)
        for z in (1.5, 2.8, 3.6):
            m.beam("Wood", (-4.0, 0.0, z), (4.0, 0.0, z), 0.3, 0.3)
        m.beam("Wood", (-4.0, 0.0, 1.5), (0, 0, 3.6), 0.2, 0.2) if False else None
        m.beam("Wood", (0, 0, 0.5), (4.0, 0, 3.4), 0.2, 0.2)
    else:  # muret et grille de fer (ville)
        m.box("Stone", (0, 0, 0.9), (8.4, 1.1, 1.8), taper=0.97)
        m.box("Stone", (0, 0, 1.9), (8.8, 1.3, 0.25))
        for x in (-4.0, 4.0):
            m.box("Stone", (x, 0, 3.2), (1.0, 1.0, 4.4), taper=0.9)
            m.lathe("Stone", [(0.6, 5.3), (0.3, 5.9), (0, 6.2)], 4, (x, 0, 0), phase=PI / 4)
        for k in range(8):
            x = -3.15 + k * 0.9
            m.beam("Trim", (x, 0, 2.0), (x, 0, 4.8), 0.14, 0.14)
            m.lathe("Trim", [(0.14, 4.8), (0, 5.2)], 4, (x, 0, 0))
        for z in (2.5, 4.4):
            m.beam("Trim", (-4.0, 0, z), (4.0, 0, z), 0.12, 0.12)


_tag("cloture", L_JARDIN, "Clôture, module de 8 studs : a = piquets, b = lisses de pâture, c = muret et grille de fer. Paint teintable.", _cloture)
