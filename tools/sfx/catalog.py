"""Catalogue des sons de combat : une fonction par son, nommé `catégorie.coup.phase`.

Nommage (clé = nom de fichier sans extension) :
  {cat}.m1_{n}.swing | hit      coup n de l'enchaînement (n = dernier : finisher, plus lourd)
  {cat}.{skill}.cast | release | impact      compétence (cast = préparation, release = déclenchement)
  elem.{thème}.swing | hit | cast | impact   couche de timbre propre à l'élément (jouée en plus)
Chaque catégorie a une « identité » (poids, brillance, recettes) ; les numéros de coup font varier
la hauteur, la durée et la graine pour que deux coups ne sonnent jamais pareil."""
from __future__ import annotations
from . import recipes as R, synth as S

# poids 0-1, brillance 0-1, recettes de base
IDENT = {
    "epees":   dict(weight=0.35, bright=0.75, swing="blade_slash", hit="metal_hit", hits=4,),
    "dagues":  dict(weight=0.15, bright=0.9, swing="blade_slash", hit="blade_flesh", hits=5,),
    "lances":  dict(weight=0.45, bright=0.6, swing="spear", hit="metal_hit", hits=4,),
    "haches":  dict(weight=0.7, bright=0.4, swing="axe", hit="heavy_hit", hits=3,),
    "masses":  dict(weight=0.95, bright=0.25, swing="mace", hit="heavy_hit", hits=3,),
    "fleaux":  dict(weight=0.6, bright=0.5, swing="chain", hit="heavy_hit", hits=4,),
    "arcs":    dict(weight=0.2, bright=0.7, swing="bow", hit="arrow_hit", hits=4,),
    "arbaletes": dict(weight=0.5, bright=0.55, swing="crossbow", hit="arrow_hit", hits=4,),
    "batons_feu":     dict(weight=0.5, bright=0.6, swing="staff_cast", hit="magic_hit", hits=4, elem="braise",),
    "batons_givre":   dict(weight=0.4, bright=0.85, swing="staff_cast", hit="magic_hit", hits=4, elem="givre",),
    "batons_lumiere": dict(weight=0.3, bright=0.9, swing="staff_cast", hit="magic_hit", hits=4, elem="lumiere",),
    "batons_damnes":  dict(weight=0.6, bright=0.35, swing="staff_cast", hit="magic_hit", hits=4, elem="ombre",),
}

# Couleur propre à chaque catégorie : (transposition, pente spectrale, saturation).
COLOUR = {
    "epees": (1.0, 0.25, 0.0), "dagues": (1.28, 0.5, 0.0), "lances": (1.05, 0.1, 0.0),
    "haches": (0.82, -0.2, 0.25), "masses": (0.66, -0.5, 0.35), "fleaux": (0.9, 0.0, 0.2),
    "arcs": (1.12, 0.3, 0.0), "arbaletes": (0.95, 0.1, 0.3), "batons_feu": (0.9, -0.1, 0.3),
    "batons_givre": (1.22, 0.6, 0.0), "batons_lumiere": (1.1, 0.4, 0.0), "batons_damnes": (0.76, -0.4, 0.2),
}

SEED = {c: 1000 * (i + 1) for i, c in enumerate(IDENT)}


def _swing(kind, n, last, w, b, seed):
    p = 0.92 + 0.05 * (n % 3)          # variation de hauteur selon le numéro du coup
    d = 0.26 + 0.05 * w + (0.16 if last else 0)
    if kind == "blade_slash":
        return R.blade_slash(d, b, seed, w, True, 1200 * p, 6500 * p)
    if kind == "spear":
        return R.spear_thrust(d, seed, b)
    if kind == "axe":
        return R.axe_swing(d + 0.05, seed, w)
    if kind == "mace":
        return R.mace_swing(d + 0.1, seed, w)
    if kind == "chain":
        return S.mix([(R.whoosh(d + 0.1, 220, 1700 * p, 1.2, b, seed, 0.5, 1.1, 0.8), 0, 0),
                      (R.chain_rattle(d + 0.1, seed + 3, b), 0, -8)])
    if kind == "bow":
        return R.bow_twang(0.35, seed, 150 + 25 * (n % 3), b)
    if kind == "crossbow":
        return R.crossbow_clack(0.3, seed, w)
    if kind == "staff_cast":
        return S.mix([(R.whoosh(d + 0.1, 500, 2800 * p, 1.5, b, seed, 0.4, 1.0, 0.3), 0, -2),
                      (R.pop_flash(0.3, seed + 1, b), d * 0.4, -8)])
    raise ValueError(kind)


def _hit(kind, n, last, w, b, seed):
    ww = min(1.0, w + (0.3 if last else 0))
    if kind == "metal_hit":
        return R.metal_hit(0.4 + 0.2 * last, ww, b, seed)
    if kind == "blade_flesh":
        return S.mix([(R.blood_slice(0.3, seed), 0, 0), (R.metal_hit(0.25, 0.2, b, seed + 1), 0, -9)])
    if kind == "heavy_hit":
        return S.mix([(R.flesh_impact(0.3, ww, seed), 0, 0), (R.metal_hit(0.5, ww, b * 0.7, seed + 1), 0, -7),
                      (R.heavy_boom(0.7, ww, seed + 2, False), 0.01, -10 if not last else -4)])
    if kind == "arrow_hit":
        return S.mix([(R.flesh_impact(0.2, 0.2, seed), 0, 0), (R.highpass_tick(seed) if hasattr(R, "highpass_tick") else R.blood_slice(0.15, seed + 2), 0, -6)])
    if kind == "magic_hit":
        return S.mix([(R.flesh_impact(0.25, 0.4, seed), 0, -2), (R.pop_flash(0.35, seed + 1, b), 0, -4),
                      (R.shock_ring(0.45, 3000, 400, seed + 2, b), 0, -9)])
    raise ValueError(kind)


def _skill(kind, phase, w, b, seed, elem=None):
    """Compétences : trois phases (préparation, déclenchement, impact) par type de mouvement."""
    if phase == "cast":
        return {
            "dash": lambda: R.wind_swirl(0.35, seed, b), "wave": lambda: R.magic_charge(0.6, seed, 260, 760, b),
            "spin": lambda: R.wind_swirl(0.55, seed, b), "slam": lambda: R.magic_charge(0.7, seed, 140, 420, b),
            "charged": lambda: R.magic_charge(0.9, seed, 200, 900, b), "flurry": lambda: R.wind_swirl(0.3, seed, b),
            "rain": lambda: R.magic_charge(0.6, seed, 300, 700, b), "beam": lambda: R.magic_charge(0.8, seed, 220, 1000, b),
            "summon": lambda: R.summon_pulse(0.9, seed, 80),
        }[kind]()
    if phase == "release":
        return {
            "dash": lambda: R.dash_burst(0.5, seed, b), "wave": lambda: S.mix([(R.blade_slash(0.4, b, seed, w, True, 700, 5200), 0, 0), (R.shock_ring(0.6, 3200, 300, seed + 1, b), 0.03, -5)]),
            "spin": lambda: S.mix([(R.whoosh(0.7, 250, 2600, 1.4, b, seed, 0.5, 1.0, 0.6), 0, 0), (R.blade_slash(0.3, b, seed + 2, w), 0.15, -6), (R.blade_slash(0.3, b, seed + 3, w), 0.38, -6)]),
            "slam": lambda: S.mix([(R.whoosh(0.35, 150, 1200, 1.1, 0.3, seed, 0.7, 1.0, 0.9), 0, 0), (R.sub_drop(0.5, 55, seed), 0.28, -3)]),
            "charged": lambda: S.mix([(R.pop_flash(0.35, seed, b), 0, -2), (R.shock_ring(0.7, 3500, 220, seed + 1, b), 0, -4)]),
            "flurry": lambda: S.mix([(R.blade_slash(0.2, b, seed + i, w, False), 0.09 * i, -3 * (i % 2)) for i in range(5)]),
            "rain": lambda: S.mix([(R.bow_twang(0.3, seed + i, 160 + 20 * i, b), 0.06 * i, -2) for i in range(5)]),
            "beam": lambda: R.beam_hum(1.2, seed, 160, b),
            "summon": lambda: S.mix([(R.dark_drone(1.0, seed, 60, 0.9), 0, 0), (R.shock_ring(0.8, 1800, 120, seed + 1, 0.3), 0.1, -4)]),
        }[kind]()
    if phase == "impact":
        return {
            "dash": lambda: R.metal_hit(0.5, 0.5 + 0.3 * w, b, seed),
            "wave": lambda: S.mix([(R.heavy_boom(0.9, 0.5 + w * 0.4, seed, True), 0, 0), (R.shock_ring(0.6, 2600, 200, seed + 1, b), 0, -6)]),
            "spin": lambda: S.mix([(R.metal_hit(0.45, 0.5 + 0.3 * w, b, seed), 0, 0), (R.flesh_impact(0.3, 0.6, seed + 1), 0, -4)]),
            "slam": lambda: S.mix([(R.heavy_boom(1.2, 0.7 + 0.3 * w, seed, True), 0, 0), (R.rock_crumble(0.9, seed + 1, w), 0.08, -5)]),
            "charged": lambda: S.mix([(R.heavy_boom(1.0, 0.6 + 0.4 * w, seed, True), 0, 0), (R.shock_ring(0.7, 3000, 200, seed + 2, b), 0, -4)]),
            "flurry": lambda: S.mix([(R.metal_hit(0.3, 0.3, b, seed + i), 0.07 * i, -4) for i in range(4)]),
            "rain": lambda: S.mix([(R.flesh_impact(0.2, 0.3, seed + i), 0.05 * i, -3) for i in range(6)]),
            "beam": lambda: S.mix([(R.heavy_boom(0.8, 0.6, seed, False), 0, -2), (R.electric_zap(0.5, seed + 1, 150, b, 70), 0, -8)]),
            "summon": lambda: S.mix([(R.heavy_boom(1.1, 0.8, seed, True), 0, -3), (R.dark_drone(1.0, seed + 1, 55, 0.8), 0.05, -4)]),
        }[kind]()
    raise ValueError(phase)


# Type de mouvement sonore de R, F et G pour chaque catégorie (d'après leurs compétences).
SLOT_KIND = {
    "epees": ("dash", "wave", "charged"), "dagues": ("dash", "flurry", "spin"),
    "lances": ("dash", "spin", "charged"), "haches": ("spin", "slam", "charged"),
    "masses": ("slam", "charged", "slam"), "fleaux": ("spin", "wave", "spin"),
    "arcs": ("rain", "charged", "rain"), "arbaletes": ("dash", "flurry", "charged"),
    "batons_feu": ("wave", "slam", "slam"), "batons_givre": ("wave", "beam", "slam"),
    "batons_lumiere": ("beam", "wave", "summon"), "batons_damnes": ("summon", "wave", "summon"),
}


def _slot(index, phase, kind, w, b, seed):
    """Signature d'une touche : le mouvement de base + un accent propre à R, F ou G (G : le plus grand)."""
    base = _skill(kind, phase, w, b, seed)
    if index < 2:
        accent = (R.pop_flash(0.3, seed + 5, b) if index == 0 else R.shock_ring(0.5, 3600, 500, seed + 5, b))
        return S.mix([(base, 0, 0), (accent, 0.02 if phase == "cast" else 0.0, -5)])
    if phase == "cast":
        return S.mix([(base, 0, 0), (R.summon_pulse(1.2, seed + 6, 70), 0, -4), (R.magic_charge(1.2, seed + 7, 200, 1400, b), 0, -6)])
    return S.mix([(base, 0, 0), (R.heavy_boom(1.4, 0.9, seed + 6, True), 0, -3), (R.thunder_crack(1.4, seed + 7, 0.7), 0.05, -7),
                  (R.holy_chime(1.6, seed + 8, 440 + 90 * b), 0.1, -10)])


THEMES = {
    "acier": dict(swing=lambda s: R.blade_slash(0.2, 0.9, s, 0.1, True, 3000, 9000), hit=lambda s: R.metal_hit(0.3, 0.25, 0.95, s, 1800),
                  cast=lambda s: R.magic_charge(0.5, s, 500, 1600, 0.8), impact=lambda s: R.shock_ring(0.5, 5000, 800, s, 1.0)),
    "braise": dict(swing=lambda s: R.fire_whoosh(0.35, s, 0.6), hit=lambda s: R.fire_burst(0.5, s, 0.3),
                   cast=lambda s: R.fire_whoosh(0.8, s, 0.4, 0.8), impact=lambda s: R.fire_burst(0.9, s, 0.7)),
    "givre": dict(swing=lambda s: R.ice_crack(0.35, s, 0.9), hit=lambda s: R.ice_crack(0.5, s, 0.8),
                  cast=lambda s: S.mix([(R.magic_charge(0.7, s, 600, 2400, 0.95), 0, -4), (R.ice_crack(0.3, s + 1), 0.4, -6)]),
                  impact=lambda s: R.glass_shatter(0.9, s, 0.9)),
    "lumiere": dict(swing=lambda s: R.holy_chime(0.6, s, 880), hit=lambda s: R.holy_chime(0.8, s, 1100),
                    cast=lambda s: R.magic_charge(0.8, s, 400, 1800, 0.95), impact=lambda s: R.holy_chime(1.3, s, 660)),
    "ombre": dict(swing=lambda s: R.dark_drone(0.4, s, 120, 0.4), hit=lambda s: R.dark_drone(0.6, s, 90, 0.6),
                  cast=lambda s: R.summon_pulse(0.9, s, 70), impact=lambda s: R.dark_drone(1.2, s, 50, 0.9)),
    "sang": dict(swing=lambda s: R.blood_slice(0.3, s), hit=lambda s: S.mix([(R.blood_slice(0.3, s), 0, 0), (R.flesh_impact(0.3, 0.7, s + 1), 0, -3)]),
                 cast=lambda s: R.dark_drone(0.7, s, 100, 0.5), impact=lambda s: S.mix([(R.flesh_impact(0.4, 0.9, s), 0, 0), (R.blood_slice(0.4, s + 1), 0, -4)])),
    "foudre": dict(swing=lambda s: R.electric_zap(0.3, s, 160, 0.8, 120), hit=lambda s: R.electric_zap(0.5, s, 140, 0.9, 100),
                   cast=lambda s: S.mix([(R.magic_charge(0.8, s, 300, 1500, 0.9), 0, -5), (R.electric_zap(0.8, s + 1, 120, 0.6, 50), 0, -6)]),
                   impact=lambda s: R.thunder_crack(1.2, s, 0.9)),
    "vent": dict(swing=lambda s: R.wind_swirl(0.4, s, 0.7), hit=lambda s: R.whoosh(0.35, 800, 5200, 1.2, 0.9, s, 0.3),
                 cast=lambda s: R.wind_swirl(0.9, s, 0.5), impact=lambda s: R.shock_ring(0.8, 4000, 300, s, 0.6)),
    "nature": dict(swing=lambda s: S.mix([(R.whoosh(0.3, 400, 2400, 1.0, 0.4, s), 0, 0), (R.crackle_leaf(s) if hasattr(R, 'crackle_leaf') else R.rock_crumble(0.25, s, 0.1), 0, -8)]),
                   hit=lambda s: R.rock_crumble(0.4, s, 0.2), cast=lambda s: R.wind_swirl(0.7, s, 0.3), impact=lambda s: R.rock_crumble(0.8, s, 0.5)),
    "pierre": dict(swing=lambda s: R.mace_swing(0.35, s, 0.9), hit=lambda s: R.rock_crumble(0.5, s, 0.9), cast=lambda s: R.sub_drop(0.6, 70, s),
                   impact=lambda s: S.mix([(R.heavy_boom(1.0, 1.0, s, True), 0, 0), (R.rock_crumble(1.0, s + 1, 1.0), 0.05, -3)])),
}


# Briques de chaque famille (data/combat/Bricks.lua) et type de mouvement sonore associé.
BRICK_KIND = {
    "melee": {"dash_slash": "dash", "leap_slam": "slam", "whirlwind": "spin", "flurry": "flurry",
              "wave": "wave", "charged_strike": "charged", "rising": "charged", "pierce": "dash"},
    "bow": {"volley": "flurry", "charged_shot": "charged", "backflip_shot": "dash", "rain": "rain",
            "fan_shot": "flurry", "kneel_shot": "charged", "spin_shot": "spin", "ground_shot": "slam"},
    "staff": {"bolt": "wave", "channel": "beam", "nova": "slam", "meteor": "slam", "beam": "beam",
              "whirl": "spin", "leap_cast": "dash", "summon": "summon"},
}
BRICK_KIND["crossbow"] = BRICK_KIND["bow"]
FAMILY = {"epees": "melee", "dagues": "melee", "lances": "melee", "haches": "melee", "masses": "melee",
          "fleaux": "melee", "arcs": "bow", "arbaletes": "crossbow", "batons_feu": "staff",
          "batons_givre": "staff", "batons_lumiere": "staff", "batons_damnes": "staff"}


def coloured(cat, fn):
    pitch, tilt, drive = COLOUR[cat]
    return lambda: S.colour(fn(), pitch, tilt, drive)


def catalog():
    """Renvoie {nom: fonction() -> signal}. Les noms sont stables : ils servent de clés dans le jeu."""
    out = {}
    for cat, d in IDENT.items():
        base = SEED[cat]
        w, b = d["weight"], d["bright"]
        n = d["hits"]
        for i in range(1, n + 1):
            last = i == n
            out[f"{cat}.m1_{i}.swing"] = coloured(cat, lambda i=i, last=last: _swing(d["swing"], i, last, w, b, base + i))
            out[f"{cat}.m1_{i}.hit"] = coloured(cat, lambda i=i, last=last: _hit(d["hit"], i, last, w, b, base + 50 + i))
        for j, (brick, kind) in enumerate(BRICK_KIND[FAMILY[cat]].items()):
            for k, phase in enumerate(("cast", "release", "impact")):
                out[f"{cat}.{brick}.{phase}"] = coloured(cat, lambda kind=kind, phase=phase, j=j, k=k:
                                                 _skill(kind, phase, w, b, base + 200 + 10 * j + (k * 3), d.get("elem")))
    for cat, d in IDENT.items():
        base, w, b = SEED[cat] + 700, d["weight"], d["bright"]
        for si, slot in enumerate(("slot_r", "slot_f", "slot_g")):
            out[f"{cat}.{slot}.cast"] = coloured(cat, lambda si=si, base=base, w=w, b=b: _slot(si, "cast", SLOT_KIND[cat][si], w, b, base + 40 * si))
            out[f"{cat}.{slot}.impact"] = coloured(cat, lambda si=si, base=base, w=w, b=b: _slot(si, "impact", SLOT_KIND[cat][si], w, b, base + 40 * si + 11))
    for t, fns in THEMES.items():
        for k, (phase, fn) in enumerate(fns.items()):
            out[f"elem.{t}.{phase}"] = (lambda fn=fn, k=k, t=t: fn(9000 + 17 * k + len(t)))
    from . import classes
    out.update(classes.catalog())
    return out
