"""Description paramétrique des 108 pièces d'armure : liste de primitives par os de la poupée R15.
Un seul jeu de données pour deux sorties : le jeu (src/shared/data/ArmorLooks.lua, construit en Parts sur
le personnage et dans l'inventaire) et Blender (tools/armor/blender_export.py : maillages .glb).
Coordonnées en FRACTION de la taille de l'os (x largeur, y hauteur, z profondeur ; +Y haut, -Z devant).
Couleurs : main (matière+thème), trim (accent du thème), glow (lueur), dark (ombre), cloth (tissu du
thème, saturé), gold (liseré doré), metal (acier).
Chaque pièce combine une base propre à (emplacement, matière) et une variante propre au thème
(épaulières, cimier, cape, tabard, gemme...), pour que les 12 pièces d'un groupe diffèrent de silhouette.
Usage : python3 -m tools.armor.spec"""
import math
import os

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "src", "shared", "data", "ArmorLooks.lua")
MATERIALS = ["tissu", "cuir", "plaque"]
SLOTS = ["casque", "plastron", "bottes"]
THEMES = ["braise", "givre", "foudre", "ombre", "lumiere", "sang", "vent", "nature", "pierre", "acier", "arcane", "venin"]

H, U, L = "Head", "UpperTorso", "LowerTorso"
LA, RA = "LeftUpperArm", "RightUpperArm"
LFA, RFA = "LeftLowerArm", "RightLowerArm"
LH, RH = "LeftHand", "RightHand"
LUL, RUL = "LeftUpperLeg", "RightUpperLeg"
LLL, RLL = "LeftLowerLeg", "RightLowerLeg"
LF, RF = "LeftFoot", "RightFoot"


def P(bone, shape, pos, size, col="main", rot=(0, 0, 0), glow=False):
    return dict(bone=bone, shape=shape, pos=tuple(pos), size=tuple(size), col=col, rot=tuple(rot), glow=glow)


def B(bone, pos, size, col="main", rot=(0, 0, 0), glow=False):
    return P(bone, "block", pos, size, col, rot, glow)


def O(bone, pos, size, col="main", rot=(0, 0, 0), glow=False):
    return P(bone, "ball", pos, size, col, rot, glow)


def W(bone, pos, size, col="main", rot=(0, 0, 0), glow=False):
    return P(bone, "wedge", pos, size, col, rot, glow)


def ring(bone, y, w, d, h, col="trim", glow=False):
    """Anneau vertical autour d'un membre : cylindre d'axe Y de diamètres (w, d) et d'épaisseur h."""
    return P(bone, "cylinder", (0, y, 0), (h, w, d), col, (0, 0, 90), glow)


def mirror(parts):
    """Recopie les pièces des os Left* sur les os Right* (symétrie en x)."""
    out = []
    for p in parts:
        out.append(p)
        if p["bone"].startswith("Left"):
            q = dict(p)
            q["bone"] = p["bone"].replace("Left", "Right")
            q["pos"] = (-p["pos"][0], p["pos"][1], p["pos"][2])
            r = p["rot"]
            q["rot"] = (r[0], -r[1], -r[2])
            out.append(q)
    return out


def arc(bone, start, size, shrink, n, step, angle, dangle, plane="xy", side=1, col="trim", glow=False, shape="block"):
    """Chaîne de segments qui rétrécissent en suivant un arc : cornes, panaches, ergots (pointes empilées).
    plane xy : courbe dans le plan frontal (side=+1 vers +x) ; plane yz : vers l'arrière (+z)."""
    out = []
    x, y, z = start
    sx, sy, sz = size
    a = angle
    for _ in range(n):
        r = math.radians(a)
        if plane == "xy":
            rot = (0, 0, -a * side)
            out.append(P(bone, shape, (x, y, z), (sx, sy, sz), col, rot, glow))
            x += math.sin(r) * step * side
            y += math.cos(r) * step
        else:
            rot = (a, 0, 0)
            out.append(P(bone, shape, (x, y, z), (sx, sy, sz), col, rot, glow))
            z += math.sin(r) * step
            y += math.cos(r) * step
        sx, sy, sz = sx * shrink, sy * shrink, sz * shrink
        a += dangle
    return out


# ---- variantes de thème ----------------------------------------------------------------------------
# pauldron : dome | spike | wing | tier | horn ; crest : plume | horns | fin | crown | halo | antlers | gem
# cape : none | long | short | split ; tabard : bool ; gem : emplacement de la lueur
VARIANT = {
    "braise": dict(pauldron="spike", crest="horns", cape="long", tabard=True),
    "givre": dict(pauldron="tier", crest="crown", cape="short", tabard=False),
    "foudre": dict(pauldron="wing", crest="fin", cape="split", tabard=True),
    "ombre": dict(pauldron="horn", crest="horns", cape="long", tabard=False),
    "lumiere": dict(pauldron="wing", crest="halo", cape="long", tabard=True),
    "sang": dict(pauldron="spike", crest="crown", cape="split", tabard=True),
    "vent": dict(pauldron="wing", crest="plume", cape="short", tabard=False),
    "nature": dict(pauldron="horn", crest="antlers", cape="short", tabard=False),
    "pierre": dict(pauldron="tier", crest="fin", cape="none", tabard=True),
    "acier": dict(pauldron="dome", crest="plume", cape="long", tabard=True),
    "arcane": dict(pauldron="dome", crest="gem", cape="split", tabard=False),
    "venin": dict(pauldron="spike", crest="antlers", cape="short", tabard=False),
}


def pauldrons(kind, big):
    """Épaulière gauche (mirror la duplique) : dôme + lames + ornement selon le type."""
    s = 0.86 if big else 0.7
    out = [O(LA, (0.12, 0.42, 0), (1.5 * s, 0.95 * s, 1.5 * s), "main"),
           ring(LA, 0.3, 1.55 * s, 1.55 * s, 0.14, "gold"),
           B(LA, (0.14, 0.12, 0), (1.35 * s, 0.22, 1.4 * s), "main"),
           B(LA, (0.12, -0.08, 0), (1.25 * s, 0.14, 1.3 * s), "dark")]
    if kind == "dome":
        out += [O(LA, (0.12, 0.72, 0), (0.5 * s, 0.4, 0.5 * s), "gold")]
    elif kind == "spike":
        out += arc(LA, (0.12, 0.8, 0), (0.3 * s, 0.32, 0.3 * s), 0.72, 3, 0.28, 12, 6, "xy", 1, "trim", True)
    elif kind == "wing":
        out += [W(LA, (0.5, 0.55, 0), (0.12, 0.7 * s, 0.9 * s), "trim", (0, 0, -55), True),
                W(LA, (0.4, 0.35, 0), (0.12, 0.6 * s, 0.8 * s), "main", (0, 0, -70))]
    elif kind == "tier":
        out += [B(LA, (0.14, 0.62, 0), (1.15 * s, 0.2, 1.2 * s), "trim"),
                B(LA, (0.14, 0.8, 0), (0.85 * s, 0.2, 0.9 * s), "main"),
                B(LA, (0.14, 0.98, 0), (0.55 * s, 0.18, 0.6 * s), "trim")]
    else:  # horn
        out += arc(LA, (0.3, 0.7, 0), (0.34 * s, 0.34, 0.34 * s), 0.78, 4, 0.3, 40, 18, "xy", 1, "trim")
    return out


def crest(kind, theme_glow=True):
    """Cimier posé sur la tête (os Head, fraction de 1,3)."""
    if kind == "plume":
        return arc(H, (0, 0.62, 0.05), (0.22, 0.34, 0.4), 0.93, 7, 0.34, 25, 14, "yz", 1, "cloth") + \
               [B(H, (0, 0.62, 0), (0.26, 0.2, 0.9), "gold")]
    if kind == "horns":
        return arc(H, (0.5, 0.5, 0), (0.24, 0.3, 0.24), 0.82, 5, 0.26, 25, 15, "xy", 1, "trim") + \
               arc(H, (-0.5, 0.5, 0), (0.24, 0.3, 0.24), 0.82, 5, 0.26, 25, 15, "xy", -1, "trim")
    if kind == "fin":
        return [B(H, (0, 0.72, 0.0), (0.12, 0.38, 1.0), "trim"), B(H, (0, 0.95, 0.15), (0.1, 0.34, 0.7), "trim"),
                B(H, (0, 1.14, 0.3), (0.08, 0.28, 0.4), "glow", (0, 0, 0), True)]
    if kind == "crown":
        out = [ring(H, 0.55, 1.12, 1.12, 0.14, "gold")]
        for i in range(6):
            a = math.radians(i * 60)
            out.append(B(H, (0.52 * math.cos(a), 0.78, 0.52 * math.sin(a)), (0.14, 0.34 + 0.08 * (i % 2), 0.14), "gold"))
        return out
    if kind == "halo":
        return [P(H, "cylinder", (0, 1.0, 0.05), (0.06, 1.5, 1.5), "glow", (0, 0, 90), True),
                P(H, "cylinder", (0, 1.0, 0.05), (0.05, 1.2, 1.2), "gold", (0, 0, 90))]
    if kind == "antlers":
        return arc(H, (0.3, 0.6, 0), (0.12, 0.3, 0.12), 0.9, 6, 0.26, 20, 8, "xy", 1, "dark") + \
               arc(H, (-0.3, 0.6, 0), (0.12, 0.3, 0.12), 0.9, 6, 0.26, 20, 8, "xy", -1, "dark") + \
               [B(H, (0.62, 0.95, 0), (0.1, 0.28, 0.1), "dark", (0, 0, -50)), B(H, (-0.62, 0.95, 0), (0.1, 0.28, 0.1), "dark", (0, 0, 50))]
    # gem
    return [O(H, (0, 0.78, -0.4), (0.3, 0.3, 0.2), "glow", (0, 0, 0), True), B(H, (0, 0.62, -0.5), (0.5, 0.12, 0.1), "gold")]


def cape(kind, wide=1.0):
    """Cape dans le dos (UpperTorso + LowerTorso + cuisses) : panneaux étagés qui s'évasent."""
    if kind == "none":
        return []
    z = 0.62
    if kind == "short":
        return [B(U, (0, 0.1, z), (1.35 * wide, 1.25, 0.08), "cloth", (8, 0, 0)),
                B(U, (0, -0.55, z + 0.08), (1.45 * wide, 0.3, 0.08), "cloth", (12, 0, 0)),
                B(U, (0, -0.7, z + 0.12), (1.48 * wide, 0.06, 0.1), "gold", (12, 0, 0))]
    out = [B(U, (0, 0.15, z), (1.3 * wide, 1.2, 0.08), "cloth", (6, 0, 0)),
           B(L, (0, -0.4, z + 0.18), (1.45 * wide, 1.6, 0.08), "cloth", (9, 0, 0)),
           B(LUL, (0.0, 0.05, 0.85), (1.4 * wide, 1.0, 0.08), "cloth", (12, 0, 0)),
           B(LUL, (0.0, -0.5, 1.0), (1.5 * wide, 0.14, 0.1), "gold", (12, 0, 0))]
    if kind == "split":  # queue fendue : deux pans
        out[-2] = B(LUL, (0.48, 0.05, 0.85), (0.8, 1.0, 0.08), "cloth", (12, 0, -4))
        out.insert(-1, B(LUL, (-0.48, 0.05, 0.85), (0.8, 1.0, 0.08), "cloth", (12, 0, 4)))
    return out


def tabard(long=True):
    """Pan de tissu devant, de la ceinture aux genoux, avec liseré et emblème."""
    out = [B(L, (0, -0.25, -0.62), (0.7, 1.1, 0.06), "cloth", (-3, 0, 0)),
           B(L, (0.34, -0.25, -0.65), (0.06, 1.1, 0.07), "gold", (-3, 0, 0)),
           B(L, (-0.34, -0.25, -0.65), (0.06, 1.1, 0.07), "gold", (-3, 0, 0)),
           B(U, (0, -0.1, -0.58), (0.3, 0.3, 0.05), "glow", (0, 0, 45), True)]
    if long:
        out += [B(LUL, (0, 0.0, -0.58), (0.72, 0.9, 0.06), "cloth", (-6, 0, 0)),
                B(LUL, (0, -0.45, -0.62), (0.76, 0.1, 0.08), "gold", (-6, 0, 0)),
                W(LUL, (0, -0.65, -0.6), (0.7, 0.3, 0.06), "cloth", (180, 0, 0))]
    return out


def belt(kind):
    out = [B(L, (0, 0.1, 0), (1.12, 0.35, 1.14), "dark"), B(L, (0, 0.1, -0.6), (0.34, 0.34, 0.08), "gold"),
           O(L, (0, 0.1, -0.66), (0.2, 0.2, 0.1), "glow", (0, 0, 0), True)]
    if kind == "pouches":
        out += [B(L, (0.5, 0.0, -0.45), (0.22, 0.4, 0.22), "dark"), B(L, (-0.5, 0.0, -0.45), (0.22, 0.4, 0.22), "dark")]
    return out


# ---- plastron --------------------------------------------------------------------------------------
def plastron(mat, v):
    out = []
    if mat == "plaque":  # armure complète : cuirasse bombée, tassettes, spallières, brassards, gantelets
        out += [B(U, (0, 0.02, 0), (1.1, 1.0, 1.12), "main"),
                B(U, (0.27, 0.2, -0.56), (0.5, 0.55, 0.12), "main", (-8, 0, 0)), B(U, (-0.27, 0.2, -0.56), (0.5, 0.55, 0.12), "main", (-8, 0, 0)),
                B(U, (0.27, 0.2, -0.63), (0.54, 0.06, 0.05), "gold"), B(U, (-0.27, 0.2, -0.63), (0.54, 0.06, 0.05), "gold"),
                B(U, (0, 0.0, -0.62), (0.16, 0.95, 0.16), "trim", (0, 45, 0)),
                B(U, (0.0, -0.58, -0.58), (0.95, 0.1, 0.08), "gold"),
                B(U, (0, -0.15, 0.56), (1.0, 0.9, 0.06), "dark"), B(U, (0, 0.2, 0.58), (0.6, 0.5, 0.05), "trim"),
                ring(U, 0.48, 0.85, 0.7, 0.2, "gold"),  # gorgerin
                O(U, (0, 0.58, 0), (0.95, 0.4, 0.7), "main"),
                B(U, (0.0, -0.3, -0.56), (0.8, 0.12, 0.06), "dark"), B(U, (0.0, -0.45, -0.56), (0.9, 0.12, 0.06), "main"),
                B(L, (0, 0, 0), (1.14, 0.9, 1.16), "dark"), B(L, (0, 0.05, -0.58), (0.9, 0.3, 0.06), "main"),
                B(L, (0.56, -0.3, 0), (0.1, 0.5, 0.9), "main", (0, 0, 12)), B(L, (-0.56, -0.3, 0), (0.1, 0.5, 0.9), "main", (0, 0, -12)),
                # brassards et gantelets
                B(LFA, (0, 0.05, 0), (1.08, 0.85, 1.08), "main"), ring(LFA, 0.5, 1.14, 1.14, 0.16, "gold"),
                B(LFA, (0, -0.05, -0.56), (0.3, 0.7, 0.06), "trim"), ring(LFA, -0.45, 1.14, 1.14, 0.12, "gold"),
                B(LH, (0, 0.1, 0), (1.12, 1.2, 1.12), "main"), B(LH, (0, 0.55, -0.4), (1.0, 0.3, 0.3), "trim")]
        out += pauldrons(v["pauldron"], True)
        out += belt("plain")
        for k in range(5):  # jupe de lanières de tissu sous la cuirasse
            x = -0.8 + 0.4 * k
            out.append(B(L, (x, -0.5, -0.58), (0.36, 0.8, 0.05), "cloth", (-4, 0, 0)))
            out.append(B(L, (x, -0.95, -0.6), (0.36, 0.08, 0.06), "gold", (-4, 0, 0)))
        if v["tabard"]:
            out += tabard()
        out += cape(v["cape"])
    elif mat == "cuir":  # veste de maraudeur : buste, sangles, pans, épaule asymétrique, cape courte
        out += [B(U, (0, 0.02, 0), (1.06, 0.98, 1.1), "main"),
                B(U, (0.3, 0.05, -0.56), (0.15, 1.0, 0.05), "dark", (0, 0, -20)), B(U, (-0.3, 0.05, -0.56), (0.15, 1.0, 0.05), "dark", (0, 0, 20)),
                O(U, (0, 0.2, -0.56), (0.18, 0.18, 0.08), "gold"),
                B(U, (0, 0.55, 0), (1.1, 0.3, 1.08), "dark"),  # col relevé
                B(U, (0, 0.62, -0.3), (0.6, 0.3, 0.4), "main"),
                B(L, (0, 0.05, 0), (1.1, 0.8, 1.14), "main"),
                B(L, (0.42, -0.55, -0.3), (0.34, 0.8, 0.06), "dark", (0, 0, 6)), B(L, (-0.42, -0.55, -0.3), (0.34, 0.8, 0.06), "dark", (0, 0, -6)),
                B(L, (0.12, -0.6, -0.4), (0.34, 0.9, 0.06), "main"), B(L, (-0.12, -0.6, -0.4), (0.34, 0.9, 0.06), "main"),
                B(L, (0.0, -0.6, 0.58), (1.0, 0.9, 0.06), "main"),
                B(LFA, (0, 0.1, 0), (1.12, 0.7, 1.12), "dark"), ring(LFA, 0.3, 1.16, 1.16, 0.12, "trim"), ring(LFA, -0.1, 1.16, 1.16, 0.12, "trim"),
                B(LH, (0, 0.1, 0), (1.1, 1.1, 1.1), "dark")]
        out += pauldrons("dome" if v["pauldron"] in ("tier", "dome") else v["pauldron"], False)
        out += belt("pouches")
        out += cape("short" if v["cape"] == "none" else v["cape"], 0.9)
        if v["tabard"]:
            out += tabard(False)
    else:  # robe d'érudit : buste, jupe longue en strates, manches évasées, mantelet, écharpe
        out += [B(U, (0, 0.02, 0), (1.08, 0.98, 1.1), "cloth"),
                B(U, (0.25, 0.1, -0.57), (0.12, 1.1, 0.05), "gold", (0, 0, -30)), B(U, (-0.25, 0.1, -0.57), (0.12, 1.1, 0.05), "gold", (0, 0, 30)),
                B(U, (0, -0.1, -0.6), (0.16, 0.16, 0.05), "glow", (0, 0, 45), True),
                B(U, (0.46, 0.05, -0.56), (0.08, 1.0, 0.06), "gold"), B(U, (-0.46, 0.05, -0.56), (0.08, 1.0, 0.06), "gold"),
                B(U, (0, 0.62, 0), (1.15, 0.3, 1.15), "gold"),  # haut col
                O(U, (0, 0.68, -0.2), (1.0, 0.45, 0.8), "cloth"),  # mantelet
                B(L, (0, -0.05, 0), (1.12, 1.1, 1.14), "main"),
                B(L, (0, -1.0, 0), (1.25, 0.9, 1.22), "cloth"), B(L, (0, -1.85, 0), (1.4, 0.8, 1.3), "main"),
                B(L, (0, -2.4, 0), (1.52, 0.18, 1.4), "gold"),
                B(L, (0, -0.4, -0.62), (0.34, 1.9, 0.05), "gold", (-2, 0, 0)),
                B(L, (0, -0.4, -0.66), (0.2, 1.8, 0.05), "trim", (-2, 0, 0)),
                B(L, (0, 0.1, 0), (1.14, 0.3, 1.18), "trim"),  # ceinture/écharpe
                B(L, (0.55, -0.5, -0.5), (0.18, 1.3, 0.05), "cloth", (0, 0, 4)),
                # manches évasées
                B(LFA, (0, -0.1, 0), (1.2, 1.0, 1.2), "cloth"), B(LFA, (0, -0.65, 0), (1.38, 0.16, 1.38), "gold"),
                B(LFA, (0, -0.52, 0), (1.3, 0.25, 1.3), "main")]
        out += pauldrons("dome" if v["pauldron"] in ("spike", "tier") else v["pauldron"], False)
        out += cape(v["cape"] if v["cape"] != "none" else "short", 0.9)
    return mirror_arms(out)


def mirror_arms(parts):
    return mirror(parts)


# ---- casque ----------------------------------------------------------------------------------------
def casque(mat, v):
    if mat == "plaque":  # grand heaume : dôme, faces, visière à fente lumineuse, protège-nuque, cimier
        out = [O(H, (0, 0.18, 0), (1.22, 1.05, 1.22), "main"),
               B(H, (0, -0.15, 0), (1.2, 0.72, 1.2), "main"),
               B(H, (0, 0.0, -0.62), (0.9, 0.14, 0.05), "dark"), B(H, (0, 0.0, -0.64), (0.82, 0.07, 0.05), "glow", (0, 0, 0), True),
               B(H, (0, -0.2, -0.62), (0.16, 0.55, 0.06), "trim"), B(H, (0.3, -0.25, -0.62), (0.3, 0.4, 0.06), "dark"), B(H, (-0.3, -0.25, -0.62), (0.3, 0.4, 0.06), "dark"),
               B(H, (0, 0.56, 0), (0.16, 0.18, 1.1), "trim"),
               ring(H, -0.52, 1.25, 1.25, 0.18, "gold"),
               B(H, (0, -0.5, 0.55), (1.05, 0.5, 0.1), "dark"),
               B(H, (0.62, 0.1, 0), (0.08, 0.7, 0.9), "dark"), B(H, (-0.62, 0.1, 0), (0.08, 0.7, 0.9), "dark"),
               ring(H, 0.34, 1.26, 1.26, 0.1, "gold")]
    elif mat == "cuir":  # capuchon de rôdeur masqué : capuche, masque, yeux lumineux, pointe, mantelet
        out = [O(H, (0, 0.1, 0.1), (1.34, 1.3, 1.36), "main"),
               B(H, (0, -0.3, -0.5), (0.95, 0.4, 0.3), "dark"),  # masque
               B(H, (0, 0.1, -0.52), (0.95, 0.12, 0.2), "dark"),
               B(H, (0.25, 0.1, -0.64), (0.2, 0.06, 0.04), "glow", (0, 0, 8), True), B(H, (-0.25, 0.1, -0.64), (0.2, 0.06, 0.04), "glow", (0, 0, -8), True),
               B(H, (0, 0.0, -0.58), (1.0, 0.05, 0.1), "trim"),
               O(H, (0, -0.5, 0.45), (1.1, 0.9, 0.7), "main"),
               B(H, (0, -0.68, 0), (1.2, 0.2, 1.2), "dark"),
               B(H, (0, 0.42, 0.62), (0.4, 0.5, 0.3), "main", (-25, 0, 0)),
               B(H, (0, 0.55, 0.82), (0.26, 0.4, 0.26), "dark", (-40, 0, 0))]
    else:  # tissu : chapeau pointu (indices pairs) ou capuche à diadème (impairs) selon le thème
        idx = THEMES.index(v["_theme"])
        if idx % 2 == 0:
            out = [ring(H, 0.35, 1.9, 1.9, 0.1, "main"), ring(H, 0.4, 1.9, 1.9, 0.06, "gold"),
                   ring(H, 0.55, 1.15, 1.15, 0.3, "cloth"), ring(H, 0.8, 0.95, 0.95, 0.3, "cloth"), ring(H, 1.05, 0.75, 0.75, 0.3, "cloth"),
                   ring(H, 1.3, 0.55, 0.55, 0.3, "cloth"), ring(H, 1.55, 0.36, 0.36, 0.3, "cloth"), ring(H, 1.78, 0.2, 0.2, 0.25, "cloth"),
                   ring(H, 0.5, 1.2, 1.2, 0.12, "gold"), O(H, (0, 0.52, -0.6), (0.22, 0.22, 0.12), "glow", (0, 0, 0), True),
                   B(H, (0, 0.0, 0.5), (1.15, 1.0, 0.25), "cloth")]
        else:
            out = [O(H, (0, 0.08, 0.1), (1.34, 1.3, 1.34), "cloth"),
                   O(H, (0, -0.42, 0.42), (1.05, 0.85, 0.7), "main"),
                   B(H, (0, -0.64, 0.1), (1.12, 0.22, 1.12), "gold"),
                   B(H, (0, 0.38, -0.58), (0.9, 0.1, 0.1), "gold"), O(H, (0, 0.38, -0.66), (0.2, 0.2, 0.12), "glow", (0, 0, 0), True),
                   B(H, (0, 0.2, -0.5), (0.7, 0.6, 0.12), "dark"),  # ombre du visage
                   B(H, (0.55, 0.2, -0.2), (0.12, 0.8, 0.5), "cloth"), B(H, (-0.55, 0.2, -0.2), (0.12, 0.8, 0.5), "cloth")]
    if not (mat == "tissu" and THEMES.index(v["_theme"]) % 2 == 0):
        out += crest(v["crest"])
    return out


# ---- bottes ----------------------------------------------------------------------------------------
def bottes(mat, v):
    out = []
    if mat == "plaque":  # cuissardes, genouillères à ergot, grèves, solerets, plaques de hanche
        out += [B(LUL, (0, 0.0, 0), (1.16, 1.0, 1.16), "main"), ring(LUL, -0.45, 1.22, 1.22, 0.14, "gold"),
                O(LLL, (0, 0.55, -0.35), (0.95, 0.6, 0.6), "trim"), W(LLL, (0, 0.55, -0.62), (0.2, 0.34, 0.3), "gold", (90, 0, 0)),
                B(LLL, (0, -0.05, 0), (1.2, 0.95, 1.2), "main"), B(LLL, (0, -0.1, -0.6), (0.2, 0.8, 0.06), "trim"),
                ring(LLL, -0.5, 1.26, 1.26, 0.16, "gold"),
                B(LF, (0, 0.0, -0.05), (1.16, 1.3, 1.26), "main"),
                B(LF, (0, 0.2, -0.62), (0.8, 0.5, 0.4), "dark"), B(LF, (0, -0.1, -0.85), (0.8, 0.45, 0.4), "main"),
                B(LF, (0, 0.35, 0.5), (1.0, 0.5, 0.2), "trim"),
                B(L, (0.58, -0.4, 0), (0.12, 0.8, 1.0), "main", (0, 0, 14))]
    elif mat == "cuir":  # hautes bottes lacées, revers, sangles, genouillères souples, bandes de cuisse
        out += [B(LUL, (0, 0.05, 0), (1.12, 0.9, 1.12), "dark"), B(LUL, (0, -0.2, -0.57), (0.5, 0.12, 0.05), "trim"),
                B(LUL, (0, 0.2, -0.57), (0.5, 0.12, 0.05), "trim"),
                B(LLL, (0, 0.0, 0), (1.12, 1.0, 1.12), "main"), B(LLL, (0, 0.55, 0), (1.26, 0.25, 1.26), "dark"),
                ring(LLL, 0.72, 1.3, 1.3, 0.08, "gold"),
                B(LLL, (0, -0.1, -0.58), (0.3, 0.8, 0.04), "dark"), B(LLL, (0, 0.1, -0.6), (0.4, 0.07, 0.05), "gold"), B(LLL, (0, -0.2, -0.6), (0.4, 0.07, 0.05), "gold"),
                B(LLL, (0, -0.55, 0), (1.18, 0.12, 1.18), "trim"),
                B(LF, (0, 0.05, -0.05), (1.12, 1.2, 1.24), "main"), O(LF, (0, 0.05, -0.6), (1.0, 0.95, 0.5), "main"),
                B(LF, (0, 0.55, -0.35), (0.6, 0.25, 0.3), "dark"), B(LF, (0, -0.45, 0.0), (1.16, 0.2, 1.3), "dark")]
    else:  # tissu : pantalon ample, jambières bandées, chaussons à bout recourbé, liens de sagesse
        out += [B(LUL, (0, 0.0, 0), (1.12, 1.0, 1.12), "cloth"), B(LUL, (0, -0.55, 0), (1.2, 0.12, 1.2), "gold"),
                B(LLL, (0, 0.2, 0), (1.14, 0.8, 1.14), "cloth"), B(LLL, (0, -0.35, 0), (1.18, 0.5, 1.18), "main"),
                ring(LLL, -0.15, 1.22, 1.22, 0.1, "gold"), ring(LLL, -0.4, 1.22, 1.22, 0.1, "gold"), ring(LLL, -0.62, 1.22, 1.22, 0.1, "gold"),
                B(LF, (0, 0.0, -0.05), (1.08, 1.0, 1.2), "dark"), B(LF, (0, 0.2, -0.62), (0.7, 0.6, 0.35), "dark"),
                B(LF, (0, 0.55, -0.85), (0.5, 0.5, 0.3), "dark", (-25, 0, 0)), O(LF, (0, 0.9, -0.95), (0.3, 0.3, 0.3), "glow", (0, 0, 0), True),
                B(LF, (0, 0.5, 0.0), (1.1, 0.2, 1.2), "trim")]
    return mirror(out)


# ---- ornements de thème (lueur) --------------------------------------------------------------------
def glow_accents(theme, slot):
    """Détails lumineux propres au thème, discrets : veines, runes, gemmes."""
    out = []
    if slot == "casque":
        out += []
    elif slot == "plastron":
        out += [O(U, (0, 0.15, -0.6), (0.22, 0.22, 0.1), "glow", (0, 0, 0), True),
                ]
    else:
        out += [O(LLL, (0, 0.55, -0.55), (0.16, 0.16, 0.1), "glow", (0, 0, 0), True)]
    if theme in ("braise", "sang", "venin") and slot == "plastron":
        out += [B(U, (0.3 * s, -0.15, -0.6), (0.08, 0.5, 0.05), "glow", (0, 0, 20 * s), True) for s in (1, -1)]
    if theme in ("givre", "arcane", "lumiere") and slot == "plastron":
        out += [B(U, (0, -0.2, -0.6), (0.5, 0.06, 0.05), "glow", (0, 0, 0), True)]
    return mirror(out)


def pieces():
    out = {}
    for mat in MATERIALS:
        for slot in SLOTS:
            for i, theme in enumerate(THEMES, 1):
                v = dict(VARIANT[theme])
                v["_theme"] = theme
                fn = {"casque": casque, "plastron": plastron, "bottes": bottes}[slot]
                parts = fn(mat, v) + glow_accents(theme, slot)
                out[f"armure_{mat}_{slot}_{i:02d}"] = parts
    return out


def fmt(v):
    return "%g" % round(v, 3)


def vec(t):
    return "{ " + ", ".join(fmt(x) for x in t) + " }"


def lua():
    lines = ["--!nocheck",
             "-- Primitives des 108 armures par os R15 (généré par tools/armor/spec.py ; ne pas éditer à la main).",
             "-- pos/size : fraction de la taille de l'os ; rot : degrés ; col : main | trim | glow | dark | cloth | gold | metal.",
             "return {"]
    for pid, parts in pieces().items():
        lines.append(f"\t{pid} = {{")
        for p in parts:
            g = ", glow = true" if p["glow"] else ""
            r = f", rot = {vec(p['rot'])}" if any(p["rot"]) else ""
            lines.append(f'\t\t{{ bone = "{p["bone"]}", shape = "{p["shape"]}", pos = {vec(p["pos"])}, size = {vec(p["size"])}, col = "{p["col"]}"{r}{g} }},')
        lines.append("\t},")
    lines.append("}")
    return "\n".join(lines) + "\n"


if __name__ == "__main__":
    text = lua()
    open(OUT, "w").write(text)
    n = sum(len(p) for p in pieces().values())
    print(len(pieces()), "pièces,", n, "primitives")
