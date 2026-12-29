"""Sept bruitages d'action courts (numpy seul, sans scipy) : art/export/audio/act_*.ogg.
Usage : python -m tools.sfx.actions   (ffmpeg requis). Mesures : art/export/audio/mesures_actions.json."""
import json, os, subprocess, tempfile, wave
import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "art", "export", "audio")
PEAK = 0.7


def t(dur):
    return np.arange(int(dur * SR)) / SR


def noise(dur, seed, low, high):
    """Bruit filtré par FFT entre `low` et `high` Hz, bords doux."""
    x = np.random.default_rng(seed).standard_normal(int(dur * SR))
    spec = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    spec *= 1 / (1 + (low / np.maximum(f, 1)) ** 4) / (1 + (f / high) ** 4)
    y = np.fft.irfft(spec, len(x))
    return y / np.max(np.abs(y))


def hit(dur, decay, attack=0.002):
    x = t(dur)
    return np.minimum(x / attack, 1) * np.exp(-x / decay)


def place(dur, grains):
    out = np.zeros(int(dur * SR))
    for at, grain in grains:
        i = int(at * SR)
        n = min(len(grain), len(out) - i)
        out[i : i + n] += grain[:n]
    return out


def sine(freq, dur):
    return np.sin(2 * np.pi * np.cumsum(np.broadcast_to(freq, t(dur).shape)) / SR)


def refus():
    note = lambda f: (sine(f, 0.09) + 0.3 * sine(3 * f, 0.09)) * hit(0.09, 0.05, 0.004)
    return place(0.22, [(0.0, note(330)), (0.1, note(247))])


def boire():
    gorgee = sine(np.linspace(260, 620, int(0.09 * SR)), 0.09) * np.sin(np.pi * t(0.09) / 0.09)
    eau = noise(0.09, 1, 300, 1800) * np.sin(np.pi * t(0.09) / 0.09)
    return place(0.45, [(at, gorgee + 0.25 * eau) for at in (0.0, 0.14, 0.29)])


def soufflet():
    x = t(0.6)
    enflure = np.sin(np.pi * np.minimum(x / 0.6, 1)) ** 2
    return noise(0.6, 2, 120, 900) * enflure + 0.4 * noise(0.6, 3, 900, 4000) * enflure**3


def polissage():
    va = lambda seed: noise(0.2, seed, 1800, 7000) * np.sin(np.pi * t(0.2) / 0.2)
    return place(0.62, [(0.0, va(4)), (0.21, 0.8 * va(5)), (0.42, va(6))])


def grille():
    r = np.random.default_rng(7)
    fond = noise(0.9, 8, 2500, 9000) * 0.35 * np.minimum(t(0.9) / 0.03, 1) * np.minimum((0.9 - t(0.9)) / 0.2, 1)
    pops = [(at, noise(0.012, 9 + i, 800, 6000) * hit(0.012, 0.003)) for i, at in enumerate(r.uniform(0.02, 0.8, 26))]
    return fond + place(0.9, pops)


def manger():
    croc = lambda seed: noise(0.11, seed, 500, 3500) * hit(0.11, 0.035) * (0.6 + 0.4 * np.sin(2 * np.pi * 45 * t(0.11)))
    return place(0.5, [(0.0, croc(40)), (0.19, 0.75 * croc(41)), (0.36, 0.55 * croc(42))])


def trinquer():
    verre = lambda f: sum(a * sine(f * k, 0.5) for k, a in ((1, 1), (2.32, 0.5), (3.9, 0.25))) * hit(0.5, 0.09, 0.001)
    return place(0.55, [(0.0, verre(1580)), (0.025, 0.8 * verre(1970))])


SONS = {
    "act_refus": refus,
    "act_boire": boire,
    "act_soufflet": soufflet,
    "act_polissage": polissage,
    "act_grille": grille,
    "act_manger": manger,
    "act_trinquer": trinquer,
}


def mesure(x):
    seuil = 10 ** (-45 / 20)
    return {
        "duree_s": round(len(x) / SR, 3),
        "pic_dbfs": round(float(20 * np.log10(np.max(np.abs(x)) + 1e-9)), 1),
        "silence_debut_ms": round(float(np.argmax(np.abs(x) > seuil)) / SR * 1000, 1),
    }


def main():
    mesures = {}
    with tempfile.TemporaryDirectory() as tmp:
        for name, fn in SONS.items():
            x = fn()
            x = x / np.max(np.abs(x)) * PEAK
            fin = int(0.008 * SR)
            x[-fin:] *= np.linspace(1, 0, fin)
            wav, ogg = f"{tmp}/{name}.wav", f"{OUT}/{name}.ogg"
            with wave.open(wav, "wb") as w:
                w.setnchannels(1)
                w.setsampwidth(2)
                w.setframerate(SR)
                w.writeframes((x * 32767).astype("<i2").tobytes())
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", wav, "-c:a", "libvorbis", "-q:a", "5", ogg], check=True)
            # Mesuré sur le fichier envoyé, pas sur le signal d'origine.
            raw = subprocess.run(["ffmpeg", "-v", "error", "-i", ogg, "-f", "f32le", "-"], check=True, capture_output=True).stdout
            mesures[name] = mesure(np.frombuffer(raw, "<f4"))
            print(name, mesures[name])
    with open(f"{OUT}/mesures_actions.json", "w") as f:
        json.dump(mesures, f, indent=1, sort_keys=True)


if __name__ == "__main__":
    main()
