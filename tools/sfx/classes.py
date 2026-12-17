"""Sons des compétences de classe (136) : un son par famille de mise en scène (VfxMotifs) et par poids.
Noms : cls.<famille>.<poids> (impact de la mise en scène) et cls.<famille>.cast (préparation)."""
from __future__ import annotations
from . import recipes as R, synth as S

WEIGHTS = {"leger": 0.2, "moyen": 0.4, "ample": 0.6, "lourd": 0.8, "ultime": 1.0}


def _fam(f, w, s):
    d = 0.35 + 0.8 * w
    boom = lambda: R.heavy_boom(0.6 + 0.8 * w, 0.4 + 0.6 * w, s, w > 0.5)
    table = {
        "taille": lambda: S.mix([(R.blade_slash(0.25 + 0.2 * w, 0.7, s, w), 0, 0), (R.metal_hit(0.3 + 0.3 * w, w, 0.6, s + 1), 0.12, -4)]),
        "seisme": lambda: S.mix([(boom(), 0, 0), (R.rock_crumble(0.6 + 0.6 * w, s + 1, w), 0.06, -4)]),
        "foudre": lambda: S.mix([(R.electric_zap(d, s, 140, 0.8, 100), 0, 0), (R.thunder_crack(0.6 + 0.8 * w, s + 1, w), 0.08, -5)]),
        "pluie": lambda: S.mix([(R.flesh_impact(0.2, 0.3 + 0.3 * w, s + i), 0.05 * i, -2 - i % 3) for i in range(4 + int(6 * w))]),
        "colonne": lambda: S.mix([(R.magic_release(0.6 + 0.6 * w, s, 520, 0.7), 0, 0), (R.beam_hum(0.5 + 0.8 * w, s + 1, 200, 0.6), 0, -6)]),
        "givre": lambda: S.mix([(R.ice_crack(d, s, 0.85), 0, 0), (R.glass_shatter(0.5 + 0.6 * w, s + 1, 0.8), 0.1, -5)]),
        "flammes": lambda: S.mix([(R.fire_burst(0.5 + 0.7 * w, s, 0.3 + 0.5 * w), 0, 0), (R.fire_whoosh(d, s + 1, 0.5, w), 0, -6)]),
        "vide": lambda: S.mix([(R.dark_drone(0.6 + 0.8 * w, s, 70, 0.5 + 0.4 * w), 0, 0), (R.sub_drop(0.5, 50, s + 1), 0.1, -4)]),
        "vent": lambda: S.mix([(R.wind_swirl(d + 0.2, s, 0.6), 0, 0), (R.whoosh(0.3, 600, 4800, 1.2, 0.8, s + 1), 0.05, -5)]),
        "soin": lambda: S.mix([(R.holy_chime(0.8 + 0.6 * w, s, 660), 0, 0), (R.magic_charge(0.5, s + 1, 400, 1200, 0.9), 0, -8)]),
        "trait": lambda: S.mix([(R.pop_flash(0.3 + 0.2 * w, s, 0.8), 0, 0), (R.shock_ring(0.4 + 0.4 * w, 3200, 400, s + 1, 0.7), 0, -5)]),
        "egide": lambda: S.mix([(R.metal_hit(0.5 + 0.3 * w, 0.4 + 0.5 * w, 0.5, s), 0, 0), (R.shock_ring(0.6, 2200, 250, s + 1, 0.5), 0.02, -5)]),
        "chaines": lambda: S.mix([(R.chain_rattle(0.5 + 0.4 * w, s, 0.5), 0, 0), (R.metal_hit(0.4, 0.3 + 0.5 * w, 0.4, s + 1), 0.2, -4)]),
        "estoc": lambda: S.mix([(R.spear_thrust(0.3, s, 0.6), 0, 0), (R.metal_hit(0.4 + 0.2 * w, 0.3 + 0.5 * w, 0.7, s + 1), 0.1, -3)]),
        "runes": lambda: S.mix([(R.magic_release(0.7 + 0.5 * w, s, 440, 0.6), 0, 0), (R.holy_chime(0.9, s + 1, 330), 0.05, -7)]),
    }
    return table[f]()


def _cast(f, s):
    heavy = {"seisme", "vide", "chaines"}
    if f in heavy:
        return R.magic_charge(0.7, s, 140, 460, 0.4)
    if f in ("flammes",):
        return R.fire_whoosh(0.7, s, 0.4, 0.7)
    if f in ("givre",):
        return R.magic_charge(0.7, s, 600, 2200, 0.95)
    if f in ("vent", "taille", "estoc"):
        return R.wind_swirl(0.5, s, 0.6)
    if f == "soin":
        return R.holy_chime(0.7, s, 520)
    return R.magic_charge(0.7, s, 260, 1100, 0.7)


FAMILIES = ["taille", "seisme", "foudre", "pluie", "colonne", "givre", "flammes", "vide", "vent", "soin",
            "trait", "egide", "chaines", "estoc", "runes"]


def catalog():
    out = {}
    for i, f in enumerate(FAMILIES):
        base = 20000 + 100 * i
        out[f"cls.{f}.cast"] = lambda f=f, base=base: _cast(f, base)
        for j, (wn, w) in enumerate(WEIGHTS.items()):
            out[f"cls.{f}.{wn}"] = lambda f=f, w=w, base=base, j=j: _fam(f, w, base + 10 + 7 * j)
    return out
