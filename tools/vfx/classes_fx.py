"""Génère src/shared/data/combat/fx/classes.lua : mises en scène « vidéo » des compétences de classe.
Une entrée par famille de motif (VfxMotifs : 15) et par poids (normal, _big) ; phases cast (préparation,
sur le lanceur) et impact (sur la cible). Les couleurs viennent de la classe (primary/secondary/glow).
Usage : python3 -m tools.vfx.classes_fx"""
import os
from .slots import L, cast_layers, impact_layers, clamp

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "src", "shared", "data", "combat", "fx", "classes")

# famille -> (archétype, accent, échelle, angle, ancrage anneau, teinte, extras cast, extras impact)
FAM = {
    "taille":  ("dash", "secondary", 1.0, 20, "front", "primary"),
    "seisme":  ("slam", "dark", 1.4, 0, "ground_front", "dark"),
    "foudre":  ("beam", "glow", 1.1, 0, "front", "glow"),
    "pluie":   ("rain", "glow", 1.0, 0, "tip", "primary"),
    "colonne": ("slam", "glow", 1.2, 0, "ground_front", "glow"),
    "givre":   ("spin", "glow", 1.0, 10, "ground_front", "glow"),
    "flammes": ("slam", "secondary", 1.2, 0, "ground_front", "primary"),
    "vide":    ("summon", "dark", 1.2, -30, "ground_front", "dark"),
    "vent":    ("spin", "glow", 0.9, 30, "self", "glow"),
    "soin":    ("summon", "glow", 1.0, 0, "self", "glow"),
    "trait":   ("wave", "glow", 0.9, 0, "front", "primary"),
    "egide":   ("spin", "secondary", 1.0, 0, "self", "secondary"),
    "chaines": ("spin", "secondary", 1.1, -45, "self", "secondary"),
    "estoc":   ("dash", "glow", 1.0, 0, "front", "primary"),
    "runes":   ("summon", "secondary", 1.1, 0, "ground_front", "secondary"),
}
ORDER = list(FAM)

EXTRA_IMPACT = {
    "foudre": [L("bolt", 0, at="target", length=22, count=5, jitter=0.3, width=0.3, life=0.2, spread=70, c="white", c2="primary")],
    "flammes": [L("scorch", 0.05, at="ground_target", radius=6), L("sparks", 0.1, at="target", count=18, speed=26, spread=100, life=0.6, gravity=-14, c="secondary", c2="white")],
    "givre": [L("shards", 0.02, at="target", count=26, length=5, speed=38, life=0.5, c="glow")],
    "colonne": [L("beam", 0, at="target", range=36, width=4, life=0.5, c="glow", c2="white")],
    "soin": [L("sparks", 0.05, at="target", count=22, speed=18, spread=120, life=0.7, gravity=-18, c="glow", c2="white")],
    "egide": [L("ring", 0.04, at="self", radius=9, life=0.5, flat=0, c="secondary", c2="white")],
    "chaines": [L("ring", 0.03, at="target", radius=8, life=0.4, flat=0, c="secondary", c2="white")],
    "runes": [L("cross", 0.02, at="ground_target", length=18, life=0.45, c="secondary", c2="white")],
    "vent": [L("streaks", 0, at="target", count=26, length=6, spread=170, speed=90, life=0.3, c="glow")],
    "estoc": [L("streaks", 0, at="front", n=4, count=10, length=7, spread=8, speed=130, life=0.2, c="white")],
    "vide": [L("circle", 0, at="ground_target", radius=8, life=0.8, c="dark")],
    "trait": [L("slash", 0, at="target", length=20, width=0.3, roll=0, life=0.2, c="white", c2="primary")],
}


def phase(layers):
    return "P(nil, {\n\t\t" + ",\n\t\t".join(layers[:14]) + ",\n\t})"


GROUPS = [ORDER[i:i + 3] for i in range(0, len(ORDER), 3)]


def build(families):
    out = ["--!strict",
           "-- Mises en scène des compétences de classe : une entrée par famille de motif (VfxMotifs), et",
           "-- « famille_big » pour les compétences lourdes et les ultimes. cast = préparation (sur le lanceur),",
           "-- impact = arrivée (sur la cible). Généré par tools/vfx/classes_fx.py puis retravaillé.",
           'local FxDsl = require("../../FxDsl")', "local P, L = FxDsl.P, FxDsl.L", "", "return {"]
    for fam in families:
        i = ORDER.index(fam)
        kind, acc, sc, ang, ring, tint = FAM[fam]
        p = dict(sc=sc, acc=acc, ang=ang, ring=ring, tint=tint)
        for big in (False, True):
            c = cast_layers(kind, big, p, i, 2 if big else 0)
            im = impact_layers(kind, big, p, i, 2 if big else 0)
            extra = EXTRA_IMPACT.get(fam, [])
            # les extras prennent la place des dernières couches ordinaires (max 14)
            im = (im[: max(0, 14 - len(extra))] if len(im) + len(extra) > 14 else im) + extra
            key = fam + ("_big" if big else "")
            out.append(f"\t{key} = {{\n\t\tcast = {phase(c)},\n\t\timpact = {phase(im)},\n\t}},")
    out.append("}")
    return "\n".join(out) + "\n"


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for n, fams in enumerate(GROUPS, 1):
        open(os.path.join(OUT, f"groupe{n}.lua"), "w").write(build(fams))
    print(len(GROUPS), "fichiers")
