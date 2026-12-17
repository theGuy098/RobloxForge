"""Génère src/shared/data/combat/fx/slots/<catégorie>.lua : la signature de R, F et G de chaque catégorie.
Chaque touche a une ouverture (cast, avant la chaîne de briques) et une finale (impact, après la dernière
brique). Archétype de mouvement + identité de la catégorie (accent, échelle, angle) => 12 x 3 x 2 phases
toutes différentes. Usage : python3 -m tools.vfx.slots"""
import os

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "src", "shared", "data", "combat", "fx", "slots")

# archétype de R, F, G ; accent ; échelle ; angle de base ; ancrage de l'anneau ; teinte d'écran
CATS = {
    "epees": dict(kinds=("dash", "wave", "charged"), acc="secondary", sc=1.0, ang=0, ring="front", tint="primary"),
    "dagues": dict(kinds=("dash", "flurry", "spin"), acc="dark", sc=0.7, ang=25, ring="self", tint="dark"),
    "lances": dict(kinds=("dash", "spin", "charged"), acc="glow", sc=1.1, ang=-10, ring="front", tint="primary"),
    "haches": dict(kinds=("spin", "slam", "charged"), acc="secondary", sc=1.25, ang=55, ring="ground_front", tint="primary"),
    "masses": dict(kinds=("slam", "charged", "slam"), acc="dark", sc=1.5, ang=0, ring="ground_front", tint="dark"),
    "fleaux": dict(kinds=("spin", "wave", "spin"), acc="secondary", sc=1.2, ang=-45, ring="self", tint="secondary"),
    "arcs": dict(kinds=("rain", "charged", "rain"), acc="glow", sc=0.9, ang=10, ring="tip", tint="primary"),
    "arbaletes": dict(kinds=("dash", "flurry", "charged"), acc="secondary", sc=0.95, ang=-20, ring="tip", tint="secondary"),
    "batons_feu": dict(kinds=("slam", "beam", "slam"), acc="secondary", sc=1.3, ang=0, ring="ground_front", tint="primary"),
    "batons_givre": dict(kinds=("spin", "beam", "slam"), acc="glow", sc=1.1, ang=15, ring="ground_front", tint="glow"),
    "batons_lumiere": dict(kinds=("slam", "beam", "summon"), acc="glow", sc=1.2, ang=0, ring="front", tint="glow"),
    "batons_damnes": dict(kinds=("summon", "wave", "summon"), acc="dark", sc=1.25, ang=-30, ring="ground_front", tint="dark"),
}
ORDER = list(CATS)


def f(v):
    return ("%g" % round(v, 3))


def L(fx, t, **kw):
    body = ", ".join(f"{k} = {('\"%s\"' % v) if isinstance(v, str) else f(v)}" for k, v in kw.items())
    return f'L("{fx}", {f(t)}, {{ {body} }})'


def clamp(v, lo, hi):
    return max(lo, min(hi, v))


def cast_layers(kind, big, p, ci, si):
    sc, acc, ang, tint = p["sc"], p["acc"], p["ang"], p["tint"]
    r = clamp(4 + 3 * sc + ci * 0.15, 3, 16) * (1.3 if big else 1)
    r = clamp(r, 3, 16)
    out = []
    if kind in ("dash", "flurry"):
        out += [L("afterimage", 0), L("streaks", 0, at="self", count=10 + ci, length=4 + sc * 2, spread=clamp(14 + ci * 3, 5, 60), speed=95, life=0.18, c="glow"),
                L("circle", 0.02, at="ground_front", n=0, radius=r * 0.7, life=0.5, c="primary"),
                L("light", 0, at="self", range=clamp(14 + 6 * sc, 8, 44), brightness=3, life=0.2, c="glow")]
        if kind == "flurry":
            out.append(L("sparks", 0.05, at="tip", count=12, speed=60, spread=40, life=0.2, c=acc, c2="white"))
    elif kind in ("spin",):
        out += [L("ring", 0, at="self", radius=r, life=0.5, flat=1, c="primary", c2="glow"),
                L("ring", 0.1, at="self", radius=r * 0.7, life=0.45, flat=0, c=acc, c2="white"),
                L("streaks", 0.04, at="self", count=18, length=5, spread=170, speed=70, life=0.3, c="glow"),
                L("dust", 0.05, at="ground_front", n=0, count=8 + ci % 4, size=3 * sc + 1, speed=12, life=0.6, c="secondary")]
    elif kind in ("slam", "charged"):
        out += [L("circle", 0, at="ground_front", n=0 if kind == "slam" else 4, radius=r, life=0.9, c=acc),
                L("charge", 0, life=0.7),
                L("fov", 0, amount=-6 - ci % 3, life=0.3),
                L("dust", 0.1, at="ground_front", n=0, count=10, size=3 + sc, speed=10, life=0.7, c="secondary"),
                L("light", 0.1, at="self", range=clamp(16 + 8 * sc, 8, 44), brightness=3 + sc, life=0.35, c="primary")]
    elif kind in ("wave", "beam"):
        out += [L("flash", 0, at="tip", size=clamp(3 + 2 * sc, 1, 14), life=0.14, c="white", c2="glow"),
                L("sparks", 0, at="tip", count=14, speed=40, spread=clamp(35 + ci * 4, 5, 180), life=0.25, c="primary", c2="glow", gravity=-6),
                L("circle", 0.03, at="ground_front", n=2, radius=r * 0.8, life=0.6, c=acc),
                L("streaks", 0.05, at="front", n=3, count=8, length=3 + sc, spread=22, speed=100, life=0.2, c="primary")]
    elif kind in ("rain",):
        out += [L("circle", 0, at="ground_target", radius=r, life=0.8, c="primary"),
                L("streaks", 0, at="tip", count=10, length=5, spread=18, speed=110, life=0.2, c="glow"),
                L("ring", 0.05, at="tip", radius=3 + sc * 2, life=0.25, flat=0, c=acc, c2="white"),
                L("light", 0, at="self", range=16, brightness=3, life=0.25, c="glow")]
    else:  # summon
        out += [L("circle", 0, at="ground_front", n=3, radius=r, life=1.1, c=acc),
                L("summon", 0.1, radius=clamp(r, 5, 11), count=4 + ci % 4),
                L("vignette", 0, strength=0.25 + 0.05 * (ci % 3), life=0.5),
                L("sparks", 0.1, at="ground_front", n=3, count=14, speed=20, spread=90, life=0.5, gravity=-10, c="primary", c2="white")]
    if big:
        out += [L("vignette", 0, strength=0.4, life=0.7) if kind != "summon" else L("tint", 0, strength=0.2, life=0.5),
                L("ring", 0.12, at=p["ring"] if p["ring"] != "tip" else "self", n=0, radius=r * 1.2, life=0.6, flat=1, c=acc, c2="white"),
                L("light", 0.05, at="self", range=34, brightness=5, life=0.5, c="primary")]
    return out


def impact_layers(kind, big, p, ci, si):
    sc, acc, ang, tint = p["sc"], p["acc"], p["ang"], p["tint"]
    r = clamp(6 + 4 * sc, 3, 30) * (1.5 if big else 1)
    r = clamp(r, 3, 30)
    anchor = "target"
    out = [L("flash", 0, at=anchor, size=clamp(6 + 3 * sc + (4 if big else 0), 1, 14), life=0.16, c="white", c2="glow")]
    if kind in ("dash", "flurry", "charged"):
        out += [L("cross", 0, at=anchor, length=clamp(12 + 8 * sc, 4, 34), life=0.3, c="primary", c2="white"),
                L("slash", 0, at=anchor, length=clamp(14 + 8 * sc, 3, 34), width=0.35, roll=clamp(ang + 30 * (si - 1), -90, 90), life=0.2, c=acc, c2="white"),
                L("shards", 0.02, at=anchor, count=14 + 4 * si, length=4 + sc, speed=44, life=0.4, c="primary")]
    if kind in ("spin", "wave", "beam"):
        out += [L("ring", 0, at=anchor, radius=r, life=0.4, flat=1, c="primary", c2="glow"),
                L("ring", 0.07, at=anchor, radius=r * 0.7, life=0.35, flat=0, c=acc, c2="white"),
                L("streaks", 0, at=anchor, count=22, length=5, spread=clamp(120 + 20 * si, 5, 180), speed=85, life=0.25, c="glow")]
    if kind in ("slam", "summon"):
        out += [L("shock", 0, at="ground_target", radius=clamp(r, 3, 30)),
                L("fissure", 0, at="ground_target", length=clamp(12 + 6 * sc, 4, 34), branches=5 + si),
                L("debris", 0.03, at="ground_target", count=18 + 4 * si, power=clamp(30 + 8 * sc, 8, 60)),
                L("ring", 0.05, at="ground_target", radius=r * 0.8, life=0.4, flat=1, c="primary", c2="glow")]
    if kind == "rain":
        out += [L("ring", 0, at="ground_target", radius=r, life=0.45, flat=1, c="primary", c2="glow"),
                L("shock", 0.03, at="ground_target", radius=clamp(r * 0.8, 3, 30)),
                L("shards", 0.02, at="ground_target", count=20, length=4, speed=40, life=0.45, c="primary"),
                L("streaks", 0, at="target", count=16, length=6, spread=60, speed=100, life=0.22, c="glow")]
    out += [L("sparks", 0.03, at=anchor, count=clamp(20 + 4 * si + int(sc * 6), 3, 60), speed=clamp(50 + 6 * si, 8, 90), spread=clamp(60 + 15 * si, 5, 180), life=0.35, c="primary", c2="glow"),
            L("light", 0, at=anchor, range=clamp(20 + 8 * sc + (10 if big else 0), 8, 44), brightness=clamp(4 + si, 1, 7), life=0.3, c="glow"),
            L("dust", 0.08, at="ground_target", count=10, size=3.5 + sc, speed=12, life=0.7, c="secondary"),
            L("shake", 0, power=clamp(0.22 + 0.06 * sc + (0.18 if big else 0), 0.04, 0.55), life=0.22),
            L("hitstop", 0, life=0.06 + (0.04 if big else 0))]
    if big:
        out += [L("vignette", 0.05, strength=0.45, life=0.6) if p["tint"] != "glow" else L("fov", 0, amount=7, life=0.3),
                L("scorch", 0.06, at="ground_target", radius=clamp(r * 0.4, 2, 14)) if False else L("ring", 0.14, at="ground_target", radius=clamp(r * 1.2, 2, 36), life=0.6, flat=1, c=acc, c2="white")]
    return out


def phase(layers):
    layers = layers[:14]
    return "P(nil, {\n\t\t" + ",\n\t\t".join(layers) + ",\n\t})"


def build(cat):
    p = CATS[cat]
    ci = ORDER.index(cat)
    lines = ["--!strict",
             f"-- Signature des touches R, F et G de la catégorie {cat} : ouverture (cast) avant la chaîne de briques,",
             "-- finale (impact) après la dernière. Généré par tools/vfx/slots.py ; palette de l'arme au rendu.",
             'local FxDsl = require("../../FxDsl")', "local P, L = FxDsl.P, FxDsl.L", "", "return {"]
    for si, (slot, kind) in enumerate(zip(("slot_r", "slot_f", "slot_g"), p["kinds"])):
        big = si == 2
        c = cast_layers(kind, big, p, ci + si * 3, si)
        i = impact_layers(kind, big, p, ci + si * 3, si)
        lines.append(f"\t{slot} = {{\n\t\tcast = {phase(c)},\n\t\timpact = {phase(i)},\n\t}},")
    lines.append("}")
    return "\n".join(lines) + "\n"


if __name__ == "__main__":
    for cat in ORDER:
        open(os.path.join(OUT, f"{cat}.lua"), "w").write(build(cat))
    print(len(ORDER), "fichiers")
