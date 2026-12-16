"""Recettes sonores de haut niveau (couches prêtes à l'emploi) construites sur synth.py.

Chaque recette renvoie un signal mono float32, SANS normalisation finale (voir synth.finish).
Les paramètres communs : `dur` (s), `seed`, `bright` (0-1, brillance), `weight` (0-1, poids/grave).
"""
from __future__ import annotations
import numpy as np
from . import synth as S


def whoosh(dur=0.3, f0=500, f1=3500, q=1.6, bright=0.5, seed=1, peak=0.45, curve=1.0, body=0.4):
    """Souffle d'air balayé : bruit rose filtré (bande qui glisse) + léger corps grave."""
    n = S.noise(dur, "pink", seed)
    a = S.sweep_filter(n, f0, f1, q=q, curve=curve) * S.env_swell(dur, peak, 1.6)
    low = S.sweep_filter(S.noise(dur, "brown", seed + 9), f0 * 0.3, f1 * 0.25, q=0.9) * S.env_swell(dur, peak, 2.2)
    hi = S.highpass(S.noise(dur, "white", seed + 4), 5000) * S.env_swell(dur, peak * 0.9, 2.6) * (0.15 + 0.5 * bright)
    return a * 1.0 + low * body + hi * 0.5


def blade_slash(dur=0.28, bright=0.6, seed=2, weight=0.3, ring=True, f0=1200, f1=6500):
    """Coup de lame dans l'air : sifflement bref + « shing » métallique."""
    w = whoosh(dur, f0, f1, q=2.4, bright=bright, seed=seed, peak=0.35, curve=1.4, body=0.15 + weight * 0.5)
    layers = [(w, 0.0, 0)]
    if ring:
        shing = S.partials(0.5, 2400 + 1800 * bright, S.METAL_RATIOS, decay=0.32, tilt=0.65, seed=seed)
        shing = S.highpass(shing, 1800) * S.env_exp(0.5, 0.001, 0.3)
        layers.append((shing, dur * 0.28, -10 - (1 - bright) * 6))
    return S.mix(layers)


def metal_hit(dur=0.45, weight=0.5, bright=0.6, seed=3, f=None):
    """Choc d'acier : clic sec + résonance inharmonique + corps."""
    f = f or (900 - 500 * weight)
    click = S.highpass(S.noise(0.03, "white", seed), 2500) * S.env_exp(0.03, 0.0005, 0.012)
    ring = S.partials(dur, f, S.METAL_RATIOS, decay=0.18 + 0.5 * (1 - weight), tilt=0.72, seed=seed)
    thump = S.osc(S.glide(0.12, 160 - 60 * weight, 55), "sine") * S.env_exp(0.12, 0.001, 0.09)
    return S.mix([(click, 0, -2), (ring, 0, -9 + 4 * bright), (thump, 0, -4 + 4 * weight)])


def flesh_impact(dur=0.25, weight=0.5, seed=4):
    """Impact sourd (monstre/corps) : thump + bruit brun filtré."""
    th = S.osc(S.glide(0.18, 130 - 50 * weight, 42, 1.5), "sine") * S.env_exp(0.18, 0.001, 0.13)
    nz = S.lowpass(S.noise(dur, "brown", seed), 900 + 800 * (1 - weight)) * S.env_exp(dur, 0.001, 0.1)
    sl = S.highpass(S.noise(0.05, "white", seed + 2), 1800) * S.env_exp(0.05, 0.0005, 0.03)
    return S.mix([(th, 0, 0), (nz, 0, -6), (sl, 0, -9)])


def heavy_boom(dur=1.1, weight=0.8, seed=5, debris=True):
    """Impact lourd/choc au sol : sous-grave descendant + souffle + débris."""
    sub = S.osc(S.glide(dur, 95 - 30 * weight, 28, 2.0), "sine") * S.env_exp(dur, 0.003, dur * 0.7)
    sub = S.saturate(sub * 1.3, 1.6)
    blast = S.lowpass(S.noise(dur * 0.7, "pink", seed), 2800) * S.env_exp(dur * 0.7, 0.001, dur * 0.35)
    layers = [(sub, 0, 0), (blast, 0, -5)]
    if debris:
        d = S.crackle(dur * 0.6, 70, seed + 1, 1400) * S.env_exp(dur * 0.6, 0.02, dur * 0.4)
        layers.append((d, 0.05, -8))
    return S.reverb(S.mix(layers), wet=0.18, size=0.5 + 0.3 * weight, damp=3000, seed=seed)


def shock_ring(dur=0.7, f0=2600, f1=160, seed=6, bright=0.5):
    """Onde de choc : balayage descendant de bruit résonnant + souffle."""
    n = S.noise(dur, "pink", seed)
    b = S.sweep_filter(n, f0, f1, q=3.0, curve=1.6) * S.env_exp(dur, 0.004, dur * 0.55)
    return b + S.highpass(S.noise(dur, "white", seed + 1), 6000) * S.env_exp(dur, 0.002, dur * 0.2) * 0.2 * bright


def electric_zap(dur=0.5, seed=7, buzz=140, bright=0.7, density=90):
    """Foudre : craquements + bourdonnement FM déchiré + flash."""
    cr = S.crackle(dur, density, seed, 2600) * S.env_exp(dur, 0.001, dur * 0.7)
    f = buzz * (1 + 0.15 * np.sin(2 * np.pi * 37 * S.t_axis(dur)))
    bz = S.saturate(S.fm(dur, f, 3.01, 4.0 * (0.4 + bright)), 3.0) * S.env_exp(dur, 0.002, dur * 0.5)
    bz = S.bandpass(bz, 400, 7000, 2)
    sn = S.sweep_filter(S.noise(dur * 0.4, "white", seed + 2), 9000, 1500, q=1.2) * S.env_exp(dur * 0.4, 0.001, 0.12)
    return S.mix([(cr, 0, -1), (bz, 0, -8), (sn, 0, -4)])


def thunder_crack(dur=1.2, seed=8, weight=0.8):
    sn = S.highpass(S.noise(0.12, "white", seed), 1200) * S.env_exp(0.12, 0.0005, 0.06)
    rum = S.lowpass(S.noise(dur, "brown", seed + 1), 400 + 300 * (1 - weight)) * S.env_exp(dur, 0.02, dur * 0.7)
    zap = electric_zap(0.4, seed + 2, 110, 0.9, 140)
    return S.reverb(S.mix([(sn, 0, 0), (zap, 0, -5), (rum, 0.04, -4)]), wet=0.22, size=0.8, damp=2500, seed=seed)


def fire_whoosh(dur=0.5, seed=9, bright=0.5, weight=0.5):
    """Souffle enflammé : bruit large + roulement grave + crépitement."""
    w = whoosh(dur, 350, 2200, q=0.9, bright=bright, seed=seed, peak=0.4, body=0.8)
    w = S.saturate(w * 1.5, 1.5)
    cr = S.crackle(dur, 110, seed + 3, 1800) * S.env_swell(dur, 0.5, 1.2)
    return S.mix([(w, 0, -2), (cr, 0, -9)])


def fire_burst(dur=0.9, seed=10, weight=0.6):
    """Explosion de flammes : coup grave + gerbe de bruit + braises."""
    boom = heavy_boom(dur, weight, seed, debris=False)
    flame = S.saturate(S.lowpass(S.noise(dur, "pink", seed + 1), 3500) * S.env_exp(dur, 0.01, dur * 0.5), 2.0)
    emb = S.crackle(dur, 140, seed + 2, 2200) * S.env_exp(dur, 0.05, dur * 0.8)
    return S.mix([(boom, 0, -2), (flame, 0, -5), (emb, 0.05, -10)])


def ice_crack(dur=0.55, seed=11, bright=0.8):
    """Givre : craquements secs + tintement cristallin descendant."""
    cr = S.crackle(dur * 0.6, 55, seed, 4500) * S.env_exp(dur * 0.6, 0.001, 0.25)
    tinkle = S.partials(dur, 2600 + 1400 * bright, S.BELL_RATIOS, decay=0.4, tilt=0.6, seed=seed)
    tinkle = S.highpass(tinkle, 1500) * S.env_exp(dur, 0.001, dur * 0.7)
    snap = S.highpass(S.noise(0.04, "white", seed + 3), 3500) * S.env_exp(0.04, 0.0005, 0.02)
    return S.mix([(snap, 0, -2), (cr, 0, -4), (tinkle, 0.01, -10)])


def glass_shatter(dur=0.9, seed=12, bright=0.8):
    cr = S.crackle(dur, 160, seed, 3800) * S.env_exp(dur, 0.001, dur * 0.5)
    parts = []
    r = np.random.default_rng(seed)
    for i in range(7):
        p = S.partials(0.35, r.uniform(3000, 7500), S.METAL_RATIOS[:3], decay=0.22, tilt=0.5, seed=seed + i)
        parts.append((S.highpass(p, 2500) * S.env_exp(0.35, 0.001, 0.2), r.uniform(0, dur * 0.7), -12 - i))
    return S.mix([(cr, 0, -3)] + parts)


def magic_charge(dur=0.9, seed=13, f0=220, f1=880, bright=0.6):
    """Montée d'énergie : partiels qui grimpent + souffle filtré + tremblement."""
    fr = S.glide(dur, f0, f1, 0.7)
    a = S.osc(fr, "sine") + 0.5 * S.osc(fr * 2.005, "sine") + 0.25 * S.osc(fr * 3.01, "tri")
    a = S.tremolo(a, 9 + 10 * bright, 0.35) * S.env_swell(dur, 0.95, 1.4)
    n = S.sweep_filter(S.noise(dur, "pink", seed), f0 * 2, f1 * 5, q=2.0) * S.env_swell(dur, 0.95, 1.6)
    return S.mix([(a, 0, -8), (n, 0, -6)])


def magic_release(dur=0.9, seed=14, f=520, bright=0.6):
    """Libération : claquement lumineux + accord inharmonique + queue réverbérée."""
    pop = S.highpass(S.noise(0.05, "white", seed), 900) * S.env_exp(0.05, 0.0005, 0.03)
    ch = S.partials(dur, f, S.BELL_RATIOS, decay=0.8, tilt=0.7, seed=seed) * S.env_exp(dur, 0.002, dur * 0.8)
    sw = shock_ring(0.5, 3500, 300, seed + 2, bright)
    return S.reverb(S.mix([(pop, 0, -1), (ch, 0, -7), (sw, 0, -7)]), wet=0.3, size=0.7, seed=seed)


def holy_chime(dur=1.2, seed=15, f=660):
    ch = S.partials(dur, f, (1, 1.5, 2, 3, 4.2, 5.8), decay=1.0, tilt=0.65, seed=seed) * S.env_exp(dur, 0.003, dur * 0.85)
    sh = S.highpass(S.noise(dur, "white", seed), 7000) * S.env_swell(dur, 0.2, 1.5) * 0.12
    return S.reverb(S.mix([(ch, 0, -4), (sh, 0, -6)]), wet=0.35, size=0.8, seed=seed)


def dark_drone(dur=1.0, seed=16, f=70, weight=0.7):
    a = S.saturate(S.osc(S.glide(dur, f * 1.6, f, 1.3), "saw"), 2.0)
    a = S.lowpass(a, 600 + 500 * (1 - weight)) * S.env_exp(dur, 0.01, dur * 0.7)
    n = S.sweep_filter(S.noise(dur, "brown", seed), 800, 120, q=1.4) * S.env_exp(dur, 0.01, dur * 0.6)
    w = S.partials(dur, f * 3.3, (1, 1.01, 1.5, 2.02), decay=0.6, tilt=0.6, seed=seed) * S.env_exp(dur, 0.01, 0.5)
    return S.reverb(S.mix([(a, 0, -3), (n, 0, -5), (w, 0.02, -12)]), wet=0.3, size=0.8, damp=1800, seed=seed)


def bow_twang(dur=0.35, seed=17, f=180, bright=0.6):
    s = S.partials(dur, f, (1, 2, 3, 4, 5, 6, 7), decay=0.22, tilt=0.8, seed=seed)
    s = S.lowpass(s, 3500) * S.env_exp(dur, 0.0005, 0.22)
    sn = S.highpass(S.noise(0.02, "white", seed), 3000) * S.env_exp(0.02, 0.0005, 0.008)
    arrow = whoosh(0.25, 2500, 6500, 2.2, bright, seed + 1, peak=0.3, body=0.05)
    return S.mix([(s, 0, -2), (sn, 0, -6), (arrow, 0.015, -8)])


def crossbow_clack(dur=0.3, seed=18, weight=0.6):
    c = S.highpass(S.noise(0.04, "white", seed), 1500) * S.env_exp(0.04, 0.0005, 0.02)
    t = S.osc(S.glide(0.1, 320, 90, 1.5), "tri") * S.env_exp(0.1, 0.0005, 0.06)
    sp = S.partials(dur, 420, S.METAL_RATIOS[:4], decay=0.15, tilt=0.6, seed=seed) * S.env_exp(dur, 0.0005, 0.15)
    return S.mix([(c, 0, -1), (t, 0, -4), (sp, 0, -12)])


def dash_burst(dur=0.45, seed=19, bright=0.7, f1=5000):
    """Ruée : « pop » d'air + souffle montant/descendant + traînée sifflante."""
    pop = S.lowpass(S.noise(0.08, "pink", seed), 1800) * S.env_exp(0.08, 0.001, 0.05)
    w = whoosh(dur, 400, f1, 1.3, bright, seed + 1, peak=0.25, curve=1.8, body=0.5)
    return S.mix([(pop, 0, -2), (w, 0.02, 0)])


def wind_swirl(dur=0.8, seed=20, bright=0.4):
    n = S.noise(dur, "pink", seed)
    a = S.sweep_filter(n, 300, 1600, q=3.0, curve=0.7) * S.env_swell(dur, 0.5, 1.4)
    b = S.sweep_filter(S.noise(dur, "pink", seed + 1), 1800, 500, q=3.0) * S.env_swell(dur, 0.45, 1.4)
    return S.tremolo(a + b * 0.8, 6.5, 0.4)


def rock_crumble(dur=0.8, seed=21, weight=0.6):
    d = S.crackle(dur, 180, seed, 500) * S.env_exp(dur, 0.005, dur * 0.5)
    r = S.lowpass(S.noise(dur, "brown", seed + 1), 700) * S.env_exp(dur, 0.01, dur * 0.4)
    return S.mix([(d, 0, -3), (r, 0, -6)])


def sub_drop(dur=0.7, f=60, seed=22):
    s = S.osc(S.glide(dur, f * 2.2, f * 0.45, 2.2), "sine") * S.env_exp(dur, 0.002, dur * 0.8)
    return S.saturate(s, 1.8)


def chain_rattle(dur=0.5, seed=23, bright=0.5):
    r = np.random.default_rng(seed)
    layers = []
    for i in range(14):
        p = S.partials(0.12, r.uniform(1500, 3200) * (0.7 + 0.6 * bright), S.METAL_RATIOS[:4], 0.08, 0.6, seed + i)
        layers.append((S.highpass(p, 900) * S.env_exp(0.12, 0.0005, 0.07), r.uniform(0, dur * 0.8) ** 1.0, -8 - r.uniform(0, 8)))
    return S.mix(layers)


def blood_slice(dur=0.3, seed=24):
    w = S.lowpass(S.noise(dur, "pink", seed), 2500) * S.env_exp(dur, 0.002, 0.14)
    sl = S.highpass(S.noise(0.06, "white", seed + 1), 2200) * S.env_exp(0.06, 0.0005, 0.03)
    return S.mix([(w, 0, -5), (sl, 0, -4)])


def spear_thrust(dur=0.3, seed=25, bright=0.5):
    w = whoosh(dur, 900, 4200, 2.8, bright, seed, peak=0.45, curve=1.0, body=0.2)
    tip = S.highpass(S.partials(0.3, 3200, S.METAL_RATIOS[:3], 0.18, 0.6, seed), 2000) * S.env_exp(0.3, 0.001, 0.14)
    return S.mix([(w, 0, 0), (tip, dur * 0.5, -10)])


def mace_swing(dur=0.42, seed=26, weight=0.8):
    w = whoosh(dur, 120, 900, 1.1, 0.3, seed, peak=0.55, curve=1.0, body=1.2)
    return S.saturate(w * 1.4, 1.4)


def axe_swing(dur=0.4, seed=27, weight=0.7):
    w = whoosh(dur, 200, 1800, 1.4, 0.4, seed, peak=0.5, curve=1.2, body=0.9)
    return w


def beam_hum(dur=1.2, seed=28, f=180, bright=0.6):
    a = S.fm(dur, f, 2.0, 2.0 * bright) + 0.5 * S.fm(dur, f * 2.01, 3.0, 1.0)
    a = S.tremolo(a, 28, 0.4) * S.env_adsr(dur, 0.06, 0.1, 0.8, 0.35)
    n = S.sweep_filter(S.noise(dur, "pink", seed), 2000, 5000, q=2.0) * S.env_adsr(dur, 0.05, 0.1, 0.5, 0.3)
    return S.mix([(a, 0, -7), (n, 0, -9)])


def summon_pulse(dur=1.0, seed=29, f=90):
    d = dark_drone(dur, seed, f, 0.8)
    r = S.crackle(dur * 0.7, 40, seed + 1, 800) * S.env_exp(dur * 0.7, 0.01, dur * 0.5)
    return S.mix([(d, 0, 0), (r, 0.05, -10)])


def pop_flash(dur=0.35, seed=30, bright=0.8):
    p = S.highpass(S.noise(0.05, "white", seed), 800) * S.env_exp(0.05, 0.0005, 0.03)
    s = S.osc(S.glide(dur, 4200 * (0.6 + 0.4 * bright), 600, 2.0), "sine") * S.env_exp(dur, 0.001, dur * 0.5)
    return S.mix([(p, 0, -2), (s, 0, -8)])
