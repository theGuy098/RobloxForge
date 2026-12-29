"""Quatre boucles de musique du jeu, composées ici par synthèse (numpy seul, aucun emprunt).
Usage : python3 -m tools.audio.gen_musique [noms...]   (ffmpeg requis ; sans nom : tout refaire).
Sortie : art/export/audio/musique_*.ogg et musique_mesures.json.
Bouclage : chaque note, chaque nappe et la réverbération s'écrivent « en rond » (la queue de la fin revient
au début), le signal est donc périodique. Le saut au raccord est mesuré sur le fichier OGG décodé."""

import json
import os
import subprocess
import sys
import tempfile
import wave

import numpy as np

from tools.sfx.actions import SR, mesure, noise

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "art", "export", "audio")
RMS_DB = -22.0  # niveau discret, le même pour les quatre
PEAK_MAX_DB = -6.0


def hz(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


class Boucle:
    """Tampon circulaire de `dur` secondes."""

    def __init__(self, dur):
        self.x = np.zeros(int(round(dur * SR)))

    def add(self, at, sig, gain=1.0):
        i = (int(round(at * SR)) + np.arange(len(sig))) % len(self.x)
        np.add.at(self.x, i, sig * gain)

    def reverb(self, wet, decay, seed=5):
        """Convolution circulaire avec un bruit décroissant : la queue retombe au début."""
        t = np.arange(int(decay * SR)) / SR
        ir = noise(decay, seed, 150, 3500)[: len(t)] * np.exp(-t * 6.9 / decay) * np.minimum(t / 0.01, 1)
        ir /= np.sqrt(np.sum(ir**2))
        tail = np.fft.irfft(np.fft.rfft(self.x) * np.fft.rfft(ir, len(self.x)), len(self.x))
        self.x = (1 - wet) * self.x + wet * tail


def note(midi, dur, partials=((1, 1.0), (2, 0.35), (3, 0.12)), attack=0.01, decay=None, release=0.08):
    """Note additive : attaque douce, décroissance (pincé) ou tenue (nappe), relâchement."""
    t = np.arange(int(dur * SR)) / SR
    env = np.minimum(t / attack, 1) * np.minimum((dur - t) / release, 1)
    if decay:
        env *= np.exp(-t / decay)
    return env * sum(a * np.sin(2 * np.pi * hz(midi) * k * t) for k, a in partials)


def nappe(midi, dur):
    doux = ((1, 1.0), (2, 0.25), (3, 0.08))
    return note(midi, dur, doux, attack=1.4, release=1.6) + note(midi + 0.07, dur, doux, attack=1.4, release=1.6)


def pince(midi, dur=1.6, decay=0.45):
    return note(midi, dur, ((1, 1.0), (2, 0.4), (3, 0.18), (4, 0.07)), attack=0.008, decay=decay)


def cloche(midi):
    return note(midi, 4.0, ((1, 1.0), (2.01, 0.3), (2.76, 0.12)), attack=0.02, decay=1.1, release=0.4)


def melodie(accords, gamme, seed, temps, densite):
    """Phrase tirée au sort (graine fixe) : une note de l'accord au premier temps, puis des pas voisins."""
    r = np.random.default_rng(seed)
    rang = len(gamme) // 2
    for mesure_no, accord in enumerate(accords):
        for battement in range(temps):
            if battement == 0:
                proches = [i for i, n in enumerate(gamme) if n % 12 in {a % 12 for a in accord}]
                rang = min(proches, key=lambda i: abs(i - rang) + r.random())
            elif r.random() > densite:
                continue
            else:
                rang = int(np.clip(rang + r.choice((-2, -1, 1, 2)), 0, len(gamme) - 1))
            yield mesure_no * temps + battement, gamme[rang]


def jour():
    """Val d'Aube : ré majeur, 72 à la minute, 16 mesures (53 s). Nappe, basse et cordes pincées."""
    beat = 60 / 72
    accords = [(50, 57, 66), (55, 59, 62), (50, 57, 66), (57, 61, 64), (47, 54, 62), (55, 59, 62), (52, 59, 67), (57, 61, 64)] * 2
    b = Boucle(len(accords) * 4 * beat)
    for i, accord in enumerate(accords):
        at = i * 4 * beat
        for n in accord:
            b.add(at - 0.5, nappe(n, 4 * beat + 1.4), 0.11)
        b.add(at, pince(accord[0] - 12, 2.4, 0.9), 0.35)
        for k in range(4):
            b.add(at + (k + 0.5) * beat, pince(accord[(k + 1) % 3] + 12, 1.0, 0.25), 0.09)
    for i, n in melodie(accords, [62, 64, 66, 69, 71, 74, 76, 78], 21, 4, 0.45):
        if (i // 16) % 4 != 3:  # une phrase sur quatre se tait : la musique respire
            b.add(i * beat, pince(n, 1.8, 0.6), 0.28)
    b.reverb(0.25, 1.8)
    return b.x


def nuit():
    """Nuit : la mineur, 60 à la minute, 12 mesures (48 s). Nappe lente et quelques clochettes."""
    accords = [(45, 52, 60), (41, 48, 57), (48, 55, 64), (43, 50, 59), (45, 52, 60), (38, 50, 57), (41, 48, 57), (40, 47, 56)]
    accords += accords[:4]
    b = Boucle(len(accords) * 4.0)
    for i, accord in enumerate(accords):
        for n in accord:
            b.add(i * 4.0 - 0.8, nappe(n, 6.0), 0.14)
    for i, n in melodie(accords, [69, 72, 74, 76, 79, 81], 33, 4, 0.12):
        b.add(i * 1.0, cloche(n), 0.13)
    b.reverb(0.4, 3.0, 6)
    return b.x


def combat():
    """Combat : ré mineur, 100 à la minute, 24 mesures (58 s). Tambour grave, ostinato, rien de criard."""
    beat = 0.6
    tour = [(38, 45, 53), (38, 45, 53), (34, 41, 50), (36, 43, 52), (38, 45, 53), (43, 50, 58), (34, 41, 50), (33, 45, 49)]
    accords = tour * 3
    b = Boucle(len(accords) * 4 * beat)
    t = np.arange(int(0.45 * SR)) / SR
    tambour = np.sin(2 * np.pi * np.cumsum(55 + 65 * np.exp(-t / 0.03)) / SR) * np.exp(-t / 0.13) * np.minimum(t / 0.004, 1)
    claque = noise(0.12, 4, 900, 5000) * np.exp(-np.arange(int(0.12 * SR)) / SR / 0.03)
    claque *= np.minimum(np.arange(len(claque)) / SR / 0.003, 1)
    for i, accord in enumerate(accords):
        at = i * 4 * beat
        for k in (0, 1.5, 2, 3):
            b.add(at + k * beat, tambour, 0.6 if k in (0, 2) else 0.35)
        for k in (1, 3):
            b.add(at + k * beat, claque, 0.14)
        for k, degre in enumerate((0, 0, 1, 0, 2, 0, 1, 0)):
            b.add(at + k * beat / 2, pince(accord[degre] + 12, 0.5, 0.16), 0.24)
        for n in accord:
            b.add(at - 0.1, note(n + 12, 4 * beat + 0.3, ((1, 1), (2, 0.4), (3, 0.2)), attack=0.25, release=0.4), 0.07)
    for i, n in melodie(accords, [62, 65, 67, 69, 72, 74], 47, 4, 0.3):
        if i >= 32:  # le thème entre après huit mesures
            b.add(i * beat, note(n, 0.7, ((1, 1), (2, 0.5), (3, 0.25), (4, 0.1)), attack=0.05, release=0.25), 0.14)
    b.reverb(0.18, 1.2, 8)
    return b.x


def cave():
    """La Cave qui respire : bourdon grave qui enfle au rythme du souffle (12,5 s), 4 souffles (50 s)."""
    souffle, n = 12.5, 4
    b = Boucle(souffle * n)
    for i in range(n):
        at = i * souffle
        for midi, gain in ((38, 0.3), (45, 0.14), (50 if i % 2 == 0 else 51, 0.07)):
            b.add(at - 1.0, nappe(midi, souffle + 2.6), gain)
        dur = 11.0
        t = np.arange(int(dur * SR)) / SR
        # Inspire 4 s, retient 3 s, expire 4 s (comme data/donjons/CaveQuiRespire).
        env = np.interp(t, (0, 4, 7, 11), (0, 1.0, 0.45, 0))
        b.add(at, noise(dur, 60 + i, 120, 700)[: len(t)] * env**2, 0.09)
    r = np.random.default_rng(71)
    for at in np.sort(r.uniform(0, souffle * n, 11)):
        b.add(at, cloche(int(r.choice((74, 77, 81, 82)))), 0.05)
    b.reverb(0.5, 3.5, 9)
    return b.x


MORCEAUX = {"musique_jour": jour, "musique_nuit": nuit, "musique_combat": combat, "musique_cave": cave}


def decode(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-"], check=True, capture_output=True).stdout
    return np.frombuffer(raw, "<f4")


def main():
    chemin = f"{OUT}/musique_mesures.json"
    noms = sys.argv[1:] or list(MORCEAUX)
    mesures = {}
    if sys.argv[1:] and os.path.exists(chemin):
        with open(chemin) as f:
            mesures = json.load(f)
    with tempfile.TemporaryDirectory() as tmp:
        for name in noms:
            x = MORCEAUX[name]()
            x = x - np.mean(x)
            x *= min(10 ** (RMS_DB / 20) / np.sqrt(np.mean(x**2)), 10 ** (PEAK_MAX_DB / 20) / np.max(np.abs(x)))
            wav, ogg = f"{tmp}/{name}.wav", f"{OUT}/{name}.ogg"
            with wave.open(wav, "wb") as w:
                w.setnchannels(1)
                w.setsampwidth(2)
                w.setframerate(SR)
                w.writeframes((x * 32767).astype("<i2").tobytes())
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", wav, "-c:a", "libvorbis", "-q:a", "4", ogg], check=True)
            y = decode(ogg)
            ordinaire = float(np.percentile(np.abs(np.diff(y)), 99.9))
            mesures[name] = mesure(y) | {
                "rms_dbfs": round(float(20 * np.log10(np.sqrt(np.mean(y**2)))), 1),
                "echantillons_en_trop": int(len(y) - len(x)),
                # Saut entre le dernier et le premier échantillon, rapporté aux grands pas ordinaires (< 1 : pas de clic).
                "saut_boucle": round(float(abs(y[0] - y[-1])) / ordinaire, 3),
                "ko": round(os.path.getsize(ogg) / 1024),
            }
            print(name, mesures[name])
    with open(chemin, "w") as f:
        json.dump(mesures, f, indent=1, sort_keys=True)
        f.write("\n")


if __name__ == "__main__":
    main()
