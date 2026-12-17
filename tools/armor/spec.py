"""Description paramétrique des 108 pièces d'armure : liste de primitives par os de la poupée R15.
Un seul jeu de données pour deux sorties : le jeu (src/shared/data/ArmorLooks.lua, construit en Parts sur
le personnage et dans l'inventaire) et Blender (tools/armor/blender_export.py : maillages .glb).
Coordonnées en FRACTION de la taille de l'os (x largeur, y hauteur, z profondeur ; +Y haut, -Z devant).
Couleurs : main (matière), trim (accent), glow (lueur du thème), dark (ombre/cuir sombre).
Usage : python3 -m tools.armor.spec"""
import os

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "src", "shared", "data", "ArmorLooks.lua")
MATERIALS = ["tissu", "cuir", "plaque"]
SLOTS = ["casque", "plastron", "bottes"]
THEMES = ["braise", "givre", "foudre", "ombre", "lumiere", "sang", "vent", "nature", "pierre", "acier", "arcane", "venin"]


def P(bone, shape, pos, size, col="main", rot=(0, 0, 0), glow=False):
    return dict(bone=bone, shape=shape, pos=pos, size=size, col=col, rot=rot, glow=glow)


# ---- formes de base : (emplacement, matière) -------------------------------------------------------
def base(slot, mat):
    H, U, L = "Head", "UpperTorso", "LowerTorso"
    LA, RA = "LeftUpperArm", "RightUpperArm"
    if slot == "casque":
        if mat == "tissu":  # capuche : dôme enveloppant, pan de nuque, ourlet
            return [P(H, "ball", (0, 0.08, 0.1), (1.32, 1.3, 1.34)),
                    P(H, "ball", (0, -0.45, 0.42), (1.0, 0.8, 0.7), "dark"),
                    P(H, "block", (0, -0.62, 0.1), (1.08, 0.2, 1.1), "trim"),
                    P(H, "ball", (0, 0.05, -0.5), (0.78, 0.62, 0.3), "dark"),
                    P(H, "wedge", (0, 0.72, 0.28), (0.34, 0.5, 0.34), "trim", (0, 0, 0))]
        if mat == "cuir":  # coiffe : calotte, bandeau, rabats d'oreilles, visière
            return [P(H, "ball", (0, 0.2, 0), (1.18, 0.95, 1.18)),
                    P(H, "block", (0, 0.1, 0), (1.18, 0.2, 1.18), "dark"),
                    P(H, "block", (0.6, -0.12, 0), (0.1, 0.5, 0.7)),
                    P(H, "block", (-0.6, -0.12, 0), (0.1, 0.5, 0.7)),
                    P(H, "block", (0, 0.2, -0.62), (0.9, 0.1, 0.3), "trim"),
                    P(H, "block", (0, -0.05, 0.6), (0.9, 0.7, 0.1))]
        return [P(H, "ball", (0, 0.22, 0), (1.2, 1.0, 1.2)),  # heaume : dôme, garde de nuque, visière
                P(H, "block", (0, -0.1, 0), (1.18, 0.7, 1.18)),
                P(H, "block", (0, 0.0, -0.6), (0.86, 0.16, 0.05), "dark"),
                P(H, "block", (0, -0.2, -0.6), (0.14, 0.5, 0.05), "dark"),
                P(H, "block", (0, 0.58, 0), (0.18, 0.3, 1.1), "trim"),
                P(H, "block", (0, -0.55, 0.15), (1.0, 0.16, 1.0), "trim")]
    if slot == "plastron":
        if mat == "tissu":  # robe : buste, jupe évasée, ceinture, épaulettes douces
            return [P(U, "block", (0, 0.02, 0), (1.06, 0.98, 1.1)),
                    P(U, "block", (0, 0.05, -0.56), (0.26, 0.9, 0.05), "trim"),
                    P(L, "block", (0, -0.05, 0), (1.12, 1.1, 1.14), "dark"),
                    P(L, "block", (0, -1.0, 0), (1.22, 0.9, 1.2)),
                    P(L, "block", (0, -1.75, 0), (1.34, 0.7, 1.28)),
                    P(L, "block", (0, -2.15, 0), (1.42, 0.14, 1.36), "trim"),
                    P(LA, "ball", (0, 0.35, 0), (1.15, 0.7, 1.15), "dark"),
                    P(RA, "ball", (0, 0.35, 0), (1.15, 0.7, 1.15), "dark")]
        if mat == "cuir":  # veste : buste, sangles croisées, ceinture, épaulières souples
            return [P(U, "block", (0, 0.02, 0), (1.06, 0.98, 1.1)),
                    P(U, "block", (0.3, 0.05, -0.56), (0.14, 0.95, 0.05), "dark", (0, 0, -18)),
                    P(U, "block", (-0.3, 0.05, -0.56), (0.14, 0.95, 0.05), "dark", (0, 0, 18)),
                    P(L, "block", (0, 0.05, 0), (1.1, 0.8, 1.14), "dark"),
                    P(L, "block", (0, 0.05, -0.59), (0.34, 0.5, 0.05), "trim"),
                    P(LA, "ball", (0, 0.4, 0), (1.25, 0.8, 1.25)),
                    P(RA, "ball", (0, 0.4, 0), (1.25, 0.8, 1.25))]
        return [P(U, "block", (0, 0.02, 0), (1.1, 1.0, 1.12)),  # cuirasse : plastron bombé, dos, tassettes, spallières
                P(U, "ball", (0, 0.1, -0.35), (0.95, 0.9, 0.6), "trim"),
                P(U, "block", (0, -0.1, 0.56), (1.0, 0.9, 0.06), "trim"),
                P(L, "block", (0, 0, 0), (1.14, 0.85, 1.16), "dark"),
                P(L, "block", (0, -0.55, -0.58), (0.95, 0.5, 0.06), "trim"),
                P(LA, "ball", (0, 0.45, 0), (1.45, 0.9, 1.4)),
                P(RA, "ball", (0, 0.45, 0), (1.45, 0.9, 1.4)),
                P(LA, "block", (0, 0.5, 0), (1.5, 0.15, 1.45), "trim"),
                P(RA, "block", (0, 0.5, 0), (1.5, 0.15, 1.45), "trim")]
    # bottes
    LF, LL = "LeftFoot", "LeftLowerLeg"
    if mat == "tissu":  # sandales : semelle, lanières montantes
        parts = [P(LF, "block", (0, -0.15, -0.08), (1.05, 0.4, 1.25), "dark"),
                 P(LF, "block", (0, 0.35, -0.2), (1.02, 0.25, 0.5), "trim"),
                 P(LL, "block", (0, -0.35, 0), (1.06, 0.12, 1.06), "trim"),
                 P(LL, "block", (0, -0.05, 0), (1.06, 0.12, 1.06), "trim"),
                 P(LL, "block", (0, 0.25, 0), (1.06, 0.12, 1.06), "trim")]
    elif mat == "cuir":  # bottes : tige, bout arrondi, revers
        parts = [P(LL, "block", (0, -0.05, 0), (1.12, 0.9, 1.12)),
                 P(LF, "block", (0, 0.05, -0.05), (1.12, 1.2, 1.22)),
                 P(LF, "ball", (0, 0.1, -0.55), (1.0, 0.9, 0.5)),
                 P(LL, "block", (0, 0.5, 0), (1.22, 0.22, 1.22), "trim"),
                 P(LL, "block", (0, -0.4, -0.56), (0.4, 0.3, 0.05), "dark")]
    else:  # solerets : grève, genouillère, sabaton à pointe
        parts = [P(LL, "block", (0, 0, 0), (1.18, 0.95, 1.18)),
                 P(LL, "ball", (0, 0.5, -0.3), (0.9, 0.5, 0.6), "trim"),
                 P(LF, "block", (0, 0.05, -0.05), (1.16, 1.2, 1.26)),
                 P(LF, "wedge", (0, 0.0, -0.78), (0.9, 0.6, 0.5), "trim", (90, 0, 0)),
                 P(LL, "block", (0, -0.5, 0), (1.26, 0.15, 1.26), "trim")]
    return _both_feet(parts)


def _both_feet(parts):
    """Les parties de l'os gauche sont recopiées sur l'os droit (Left* -> Right*)."""
    out = []
    for p in parts:
        out.append(p)
        q = dict(p)
        q["bone"] = p["bone"].replace("Left", "Right")
        q["pos"] = (-p["pos"][0], p["pos"][1], p["pos"][2])
        out.append(q)
    return out


# ---- ornements : (thème, emplacement) --------------------------------------------------------------
def spikes(bone, n, radius, y, length, col, glow=False, z=0.0):
    out = []
    import math
    for i in range(n):
        a = math.radians(-60 + 120 * i / max(1, n - 1)) if n > 1 else 0
        out.append(P(bone, "wedge", (radius * math.sin(a), y, z), (0.16, length, 0.16), col, (0, 0, math.degrees(a) * -1), glow))
    return out


def ornament(theme, slot):
    H, U, L = "Head", "UpperTorso", "LowerTorso"
    pos = {"casque": (H, 0.62), "plastron": (U, 0.55), "bottes": ("LeftLowerLeg", 0.4)}[slot]
    bone, top = pos
    if theme == "braise":
        o = spikes(bone, 5, 0.5, top, 0.7, "glow", True)
    elif theme == "givre":
        o = [P(bone, "wedge", (x, top + 0.1, 0.0), (0.18, 0.8 - abs(x), 0.18), "glow", (0, 0, 0), True) for x in (-0.4, -0.15, 0.1, 0.35)]
    elif theme == "foudre":
        o = [P(bone, "block", (0.2 * s, top + 0.25 * i, 0), (0.12, 0.3, 0.12), "glow", (0, 0, 30 * s * (1 if i % 2 else -1)), True) for i in range(3) for s in (1, -1)]
    elif theme == "ombre":
        o = [P(bone, "wedge", (0.45 * s, top + 0.1, 0), (0.18, 0.8, 0.18), "dark", (0, 0, -25 * s)) for s in (1, -1)]
    elif theme == "lumiere":
        o = [P(bone, "cylinder", (0, top + 0.5, 0), (1.1, 0.06, 1.1), "glow", (90, 0, 0), True)]
    elif theme == "sang":
        o = spikes(bone, 3, 0.3, top, 0.55, "trim") + [P(bone, "ball", (0, top - 0.1, -0.5), (0.22, 0.22, 0.12), "glow", (0, 0, 0), True)]
    elif theme == "vent":
        o = [P(bone, "wedge", (0.6 * s, top - 0.1, 0.25), (0.08, 0.7, 0.5), "glow", (0, 0, -35 * s), True) for s in (1, -1)]
    elif theme == "nature":
        o = [P(bone, "wedge", (0.35 * s, top + 0.2 * i, 0), (0.1, 0.55, 0.3), "glow", (0, 0, -40 * s)) for i in range(2) for s in (1, -1)]
    elif theme == "pierre":
        o = [P(bone, "block", (0.4 * s * j, top + 0.05, 0.4 * k), (0.22, 0.22, 0.22), "trim") for j in (-1, 1) for k in (-1, 1) for s in (1,)]
    elif theme == "acier":
        o = [P(bone, "block", (0, top + 0.06, -0.3), (0.8, 0.12, 0.5), "trim"), P(bone, "block", (0, top + 0.06, 0.3), (0.8, 0.12, 0.5), "trim")]
    elif theme == "arcane":
        o = [P(bone, "ball", (0, top + 0.55, 0), (0.3, 0.3, 0.3), "glow", (0, 0, 0), True),
             P(bone, "block", (0, top + 0.2, 0), (0.08, 0.5, 0.08), "trim")]
    else:  # venin
        o = [P(bone, "wedge", (0.2 * s, top - 0.35, -0.55), (0.1, 0.5, 0.1), "glow", (180, 0, 0), True) for s in (1, -1)] + \
            [P(bone, "ball", (0, top, 0), (0.25, 0.25, 0.25), "glow", (0, 0, 0), True)]
    if slot == "bottes":
        return _both_feet(o)
    if slot == "plastron":  # épaulières : duplique l'ornement sur les bras
        return o + [P("LeftUpperArm", p["shape"], (p["pos"][0] * 0.3, 0.45, p["pos"][2]), tuple(s * 0.8 for s in p["size"]), p["col"], p["rot"], p["glow"]) for p in o[:2]] + \
               [P("RightUpperArm", p["shape"], (p["pos"][0] * 0.3, 0.45, p["pos"][2]), tuple(s * 0.8 for s in p["size"]), p["col"], p["rot"], p["glow"]) for p in o[:2]]
    return o


def pieces():
    out = {}
    for mat in MATERIALS:
        for slot in SLOTS:
            for i, theme in enumerate(THEMES, 1):
                parts = base(slot, mat) + ornament(theme, slot)
                out[f"armure_{mat}_{slot}_{i:02d}"] = parts
    return out


def fmt(v):
    return "%g" % round(v, 3)


def vec(t):
    return "{ " + ", ".join(fmt(x) for x in t) + " }"


def lua():
    lines = ["--!nocheck",
             "-- Primitives des 108 armures par os R15 (généré par tools/armor/spec.py ; ne pas éditer à la main).",
             "-- pos/size : fraction de la taille de l'os ; rot : degrés ; col : main | trim | glow | dark.",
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
