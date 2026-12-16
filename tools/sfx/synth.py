"""Moteur de synthèse sonore pour RobloxForge (numpy + scipy, mono 44,1 kHz).

Chaque fonction renvoie un tableau float32 mono. `mix` assemble des couches à des instants donnés.
Toutes les fonctions aléatoires prennent une graine (`seed`) : un même appel donne le même son.
"""
from __future__ import annotations
import numpy as np
from scipy import signal

SR = 44100


def _rng(seed: int) -> np.random.Generator:
    return np.random.default_rng(int(seed) & 0xFFFFFFFF)


def n_samples(dur: float) -> int:
    return max(1, int(round(dur * SR)))


def t_axis(dur: float) -> np.ndarray:
    return np.arange(n_samples(dur)) / SR


# ---------------------------------------------------------------- enveloppes
def env_exp(dur: float, attack: float = 0.002, decay: float = 0.2, curve: float = 1.0) -> np.ndarray:
    """Attaque linéaire courte puis décroissance exponentielle (decay = temps pour -60 dB / curve)."""
    t = t_axis(dur)
    a = np.clip(t / max(attack, 1e-4), 0, 1)
    d = np.exp(-t * (6.9 / max(decay, 1e-3)) * curve)
    return (a * d).astype(np.float32)


def env_adsr(dur: float, a: float, d: float, s: float, r: float) -> np.ndarray:
    t = t_axis(dur)
    e = np.zeros_like(t)
    a = max(a, 1e-4)
    r = min(r, dur)
    for i, x in enumerate(t):
        if x < a:
            e[i] = x / a
        elif x < a + d:
            e[i] = 1 - (1 - s) * (x - a) / max(d, 1e-4)
        else:
            e[i] = s
    rel = t > dur - r
    e[rel] *= np.clip((dur - t[rel]) / max(r, 1e-4), 0, 1)
    return e.astype(np.float32)


def env_swell(dur: float, peak: float = 0.5, power: float = 2.0) -> np.ndarray:
    """Monte jusqu'à `peak` (fraction de la durée) puis retombe : pour les « whoosh »."""
    t = np.linspace(0, 1, n_samples(dur))
    up = np.clip(t / max(peak, 1e-3), 0, 1) ** power
    down = np.clip((1 - t) / max(1 - peak, 1e-3), 0, 1) ** (power * 0.8)
    return (np.where(t < peak, up, down)).astype(np.float32)


# ---------------------------------------------------------------- sources
def noise(dur: float, color: str = "white", seed: int = 1) -> np.ndarray:
    n = n_samples(dur)
    w = _rng(seed).standard_normal(n).astype(np.float32)
    if color == "white":
        return w
    spec = np.fft.rfft(w)
    f = np.fft.rfftfreq(n, 1 / SR)
    f[0] = f[1] if len(f) > 1 else 1
    if color == "pink":
        spec = spec / np.sqrt(f)
    elif color == "brown":
        spec = spec / f
    elif color == "blue":
        spec = spec * np.sqrt(f)
    out = np.fft.irfft(spec, n).astype(np.float32)
    return out / (np.max(np.abs(out)) + 1e-9)


def glide(dur: float, f0: float, f1: float, curve: float = 1.0) -> np.ndarray:
    """Courbe de fréquence exponentielle de f0 à f1 (curve > 1 : le gros du mouvement au début)."""
    u = np.linspace(0, 1, n_samples(dur)) ** (1 / max(curve, 1e-3))
    return f0 * (f1 / f0) ** u


def osc(freq, kind: str = "sine", dur: float | None = None, phase: float = 0.0) -> np.ndarray:
    """Oscillateur à fréquence constante (float) ou variable (tableau)."""
    if np.isscalar(freq):
        freq = np.full(n_samples(dur or 1.0), float(freq))
    ph = 2 * np.pi * np.cumsum(freq) / SR + phase
    if kind == "sine":
        return np.sin(ph).astype(np.float32)
    if kind == "saw":
        return (2 * ((ph / (2 * np.pi)) % 1) - 1).astype(np.float32)
    if kind == "square":
        return np.sign(np.sin(ph)).astype(np.float32)
    if kind == "tri":
        return (2 * np.abs(2 * ((ph / (2 * np.pi)) % 1) - 1) - 1).astype(np.float32)
    raise ValueError(kind)


def fm(dur: float, carrier, ratio: float = 2.0, index=3.0) -> np.ndarray:
    """Synthèse FM : carrier en Hz (float ou tableau), index de modulation (float ou tableau)."""
    if np.isscalar(carrier):
        carrier = np.full(n_samples(dur), float(carrier))
    if np.isscalar(index):
        index = np.full(len(carrier), float(index))
    mod = np.sin(2 * np.pi * np.cumsum(carrier * ratio) / SR)
    return np.sin(2 * np.pi * np.cumsum(carrier) / SR + index * mod).astype(np.float32)


METAL_RATIOS = (1.0, 2.76, 5.40, 8.93, 13.34, 18.64)  # partiels de plaque/cloche inharmoniques
BELL_RATIOS = (1.0, 2.0, 2.4, 3.0, 4.07, 5.43, 6.8)


def partials(dur: float, f0, ratios, decay: float = 0.6, tilt: float = 0.7, seed: int = 1,
             detune: float = 0.002) -> np.ndarray:
    """Somme de partiels qui décroissent plus vite en montant (métal, cloche, cristal)."""
    r = _rng(seed)
    t = t_axis(dur)
    out = np.zeros_like(t)
    for i, ratio in enumerate(ratios):
        f = f0 * ratio * (1 + r.uniform(-detune, detune))
        d = decay / (1 + i * 0.9)
        out += (tilt ** i) * np.sin(2 * np.pi * f * t + r.uniform(0, 6.28)) * np.exp(-t * 6.9 / d)
    return (out / (np.max(np.abs(out)) + 1e-9)).astype(np.float32)


# ---------------------------------------------------------------- filtres
def _sos(kind: str, freq, order: int = 4):
    nyq = SR / 2
    if kind == "band":
        lo, hi = freq
        return signal.butter(order, [max(lo, 20) / nyq, min(hi, nyq * 0.98) / nyq], "band", output="sos")
    return signal.butter(order, min(max(freq, 20), nyq * 0.98) / nyq, kind, output="sos")


def lowpass(x, fc, order=4):
    return signal.sosfilt(_sos("low", fc, order), x).astype(np.float32)


def highpass(x, fc, order=4):
    return signal.sosfilt(_sos("high", fc, order), x).astype(np.float32)


def bandpass(x, lo, hi, order=3):
    return signal.sosfilt(_sos("band", (lo, hi), order), x).astype(np.float32)


def sweep_filter(x: np.ndarray, f0: float, f1: float, q: float = 2.0, kind: str = "band",
                 curve: float = 1.0, block: int = 256) -> np.ndarray:
    """Filtre résonant (biquad) dont la fréquence glisse de f0 à f1 : le « whoosh » classique."""
    n = len(x)
    fc = glide(n / SR, f0, f1, curve)
    out = np.zeros(n, np.float32)
    zi = None
    for s in range(0, n, block):
        f = float(np.clip(fc[min(s, n - 1)], 30, SR * 0.45))
        w0 = 2 * np.pi * f / SR
        alpha = np.sin(w0) / (2 * q)
        cw = np.cos(w0)
        if kind == "band":
            b = [alpha, 0, -alpha]
        elif kind == "low":
            b = [(1 - cw) / 2, 1 - cw, (1 - cw) / 2]
        else:
            b = [(1 + cw) / 2, -(1 + cw), (1 + cw) / 2]
        a = [1 + alpha, -2 * cw, 1 - alpha]
        b = np.array(b) / a[0]
        a = np.array(a) / a[0]
        if zi is None:
            zi = signal.lfilter_zi(b, a) * 0
        seg, zi = signal.lfilter(b, a, x[s:s + block], zi=zi)
        out[s:s + block] = seg
    return out


# ---------------------------------------------------------------- effets
def saturate(x, drive: float = 2.0):
    return (np.tanh(x * drive) / np.tanh(drive)).astype(np.float32)


def bitcrush(x, bits: int = 8, down: int = 1):
    q = 2 ** (bits - 1)
    y = np.round(x * q) / q
    if down > 1:
        y = np.repeat(y[::down], down)[: len(x)]
    return y.astype(np.float32)


def reverb(x, wet: float = 0.25, size: float = 0.6, damp: float = 4000, seed: int = 7):
    """Réverbération par réponse impulsionnelle synthétique (bruit filtré, décroissant)."""
    d = 0.15 + size * 1.4
    ir = noise(d, "white", seed) * np.exp(-t_axis(d) * 6.9 / d)
    ir = lowpass(ir, damp, 2)
    ir[: int(0.004 * SR)] *= np.linspace(0, 1, int(0.004 * SR))
    ir /= np.sqrt(np.sum(ir ** 2)) + 1e-9
    y = signal.fftconvolve(x, ir)[: len(x) + len(ir)]
    out = np.zeros(len(y), np.float32)
    out[: len(x)] += x * (1 - wet)
    out += y.astype(np.float32) * wet
    return out


def echo(x, delay: float = 0.12, feedback: float = 0.35, taps: int = 4, damp: float = 5000):
    out = np.zeros(len(x) + int(delay * SR * taps) + 1, np.float32)
    cur = x.copy()
    for i in range(taps + 1):
        o = int(i * delay * SR)
        out[o:o + len(cur)] += cur
        cur = lowpass(cur, damp, 1) * feedback
    return out


def tremolo(x, rate: float, depth: float = 0.5):
    t = np.arange(len(x)) / SR
    return (x * (1 - depth + depth * (0.5 + 0.5 * np.sin(2 * np.pi * rate * t)))).astype(np.float32)


def crackle(dur: float, density: float = 60, seed: int = 3, tone: float = 3000) -> np.ndarray:
    """Claquements aléatoires (électricité, braises, givre qui craque)."""
    r = _rng(seed)
    out = np.zeros(n_samples(dur), np.float32)
    count = max(1, int(density * dur))
    for _ in range(count):
        p = int(r.uniform(0, 1) * (len(out) - 600))
        ln = int(r.uniform(0.0008, 0.006) * SR)
        click = r.standard_normal(ln) * np.exp(-np.arange(ln) / (ln * 0.25))
        click = highpass(click.astype(np.float32), tone * r.uniform(0.4, 1.4), 2) if ln > 40 else click
        out[p:p + ln] += click[: len(out) - p] * r.uniform(0.3, 1.0)
    return out


# ---------------------------------------------------------------- mixage
def fit(x, dur: float | None):
    if dur is None:
        return x
    n = n_samples(dur)
    return np.pad(x, (0, max(0, n - len(x))))[:n]


def fade(x, fade_in: float = 0.0, fade_out: float = 0.01):
    x = x.copy()
    fi, fo = int(fade_in * SR), int(fade_out * SR)
    if fi > 0:
        x[:fi] *= np.linspace(0, 1, min(fi, len(x)))
    if fo > 0:
        x[-fo:] *= np.linspace(1, 0, min(fo, len(x)))
    return x


def gain_db(x, db: float):
    return x * (10 ** (db / 20))


def mix(layers, tail: float = 0.0):
    """layers : liste de (signal, instant_en_secondes, gain_db). Retourne un mono float32."""
    end = max(int(round(t * SR)) + len(s) for s, t, _ in layers) + int(tail * SR)
    out = np.zeros(end, np.float32)
    for s, t, g in layers:
        o = int(round(t * SR))
        out[o:o + len(s)] += gain_db(s, g)
    return out


def finish(x, peak_db: float = -1.0, fade_out: float = 0.02, highpass_hz: float = 30.0, trim: bool = True):
    """Retire le décalage continu, coupe les infra-graves, borne à peak_db, découpe le silence final."""
    x = x - np.mean(x)
    x = highpass(x, highpass_hz, 2)
    if trim:
        a = np.abs(x)
        idx = np.where(a > 10 ** (-60 / 20) * (a.max() + 1e-9))[0]
        if len(idx):
            x = x[: min(len(x), idx[-1] + int(0.02 * SR))]
    x = fade(x, 0.0005, fade_out)
    m = np.max(np.abs(x)) + 1e-9
    return (x / m * 10 ** (peak_db / 20)).astype(np.float32)


def write_wav(path: str, x: np.ndarray):
    import soundfile as sf
    sf.write(path, x, SR, subtype="PCM_16")


def colour(x, pitch: float = 1.0, tilt: float = 0.0, drive: float = 0.0):
    """Couleur propre à une catégorie : transposition (rééchantillonnage), pente spectrale
    (tilt > 0 : plus brillant, < 0 : plus sourd) et saturation légère. Appliquée en dernier."""
    from math import gcd
    if abs(pitch - 1.0) > 0.005:
        num, den = int(round(pitch * 1000)), 1000
        g = gcd(num, den)
        x = signal.resample_poly(x, den // g, num // g).astype(np.float32)
    if tilt > 0:
        x = x + 0.6 * tilt * highpass(x, 3500, 2)
    elif tilt < 0:
        x = x * (1 + tilt * 0.4) + (-tilt) * 0.9 * lowpass(x, 900, 2)
    if drive > 0:
        x = saturate(x, 1 + drive * 3)
    return x.astype(np.float32)
