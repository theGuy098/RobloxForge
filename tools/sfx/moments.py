"""Sons des moments du jeu (drapeau sonVivant), synthétisés (numpy seul) : art/export/audio/son_*.ogg.
Usage : python3 -m tools.sfx.moments   (ffmpeg et Pillow requis). Mesures : art/export/audio/mesures_moments.json ;
spectres : art/preview/audio/spectres_moments.png. Aucun son pris ailleurs."""
import json, os, subprocess, tempfile, wave
import numpy as np
from PIL import Image, ImageDraw

from tools.sfx.actions import SR, OUT, noise, hit, place, sine, t

PREVIEW = os.path.join(OUT, "..", "..", "preview", "audio")
PEAK_DB, RMS_ONE, RMS_LOOP = -3.0, -18.0, -24.0


def env(dur, attack, release):
    x = t(dur)
    return np.minimum(x / attack, 1) * np.clip((dur - x) / release, 0, 1)


def tone(freq, dur, partials, attack=0.005, decay=None, release=0.05):
    sig = sum(a * sine(freq * k, dur)[: len(t(dur))] for k, a in partials)
    sig = sig * env(dur, attack, release)
    return sig if decay is None else sig * np.exp(-t(dur) / decay)


def reverb(x, wet, decay, seed, circular=False):
    n = int(decay * SR)
    r = np.random.default_rng(seed).standard_normal(n) * np.exp(-np.arange(n) / SR / (decay / 5))
    r /= np.sqrt(np.sum(r**2))
    size = len(x) if circular else len(x) + n
    y = np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(r, size), size)
    y = y / (np.max(np.abs(y)) + 1e-9) * np.max(np.abs(x))
    dry = x if circular else np.pad(x, (0, n))
    return dry + wet * y


def wrap(dur, grains):
    """Comme `place`, mais ce qui dépasse la fin revient au début : la boucle n'a pas de couture."""
    out = np.zeros(int(dur * SR))
    for at, grain in grains:
        idx = (int(at * SR) + np.arange(len(grain))) % len(out)
        np.add.at(out, idx, grain)
    return out


HORN = ((1, 1), (2, 0.6), (3, 0.45), (4, 0.25), (5, 0.15))
BELL = ((1, 1), (2.01, 0.35), (2.76, 0.2), (5.4, 0.08))


def boss_annonce():
    peau = sine(np.linspace(130, 55, int(0.35 * SR)), 0.35) * hit(0.35, 0.1)
    return place(1.0, [(0.0, peau), (0.0, 0.6 * tone(196, 0.35, HORN, 0.015)), (0.3, 0.8 * tone(277, 0.6, HORN, 0.015, 0.35))])


def boss_phase():
    x = t(1.3)
    montee = sine(np.geomspace(70, 280, len(x)), 1.3) + 0.5 * sine(np.geomspace(105, 420, len(x)), 1.3)
    montee = (montee + 0.8 * noise(1.3, 21, 200, 2500)) * (0.08 + (x / 1.3) ** 2)
    coup = (sine(np.linspace(110, 40, int(0.9 * SR)), 0.9) + 0.4 * noise(0.9, 22, 60, 600)) * hit(0.9, 0.25)
    return reverb(place(2.2, [(0.0, montee * env(1.3, 0.02, 0.03)), (1.28, 1.6 * coup)]), 0.25, 1.0, 23)


def boss_monde():
    x = t(2.4)
    f = np.interp(x, (0, 0.4, 1.4, 2.4), (70, 125, 105, 48))
    f = f * (1 + 0.025 * np.sin(2 * np.pi * 6 * x))
    gorge = sum(a * sine(f * k, 2.4) for k, a in ((1, 0.8), (2, 1), (3, 0.9), (4, 0.7), (5, 0.5), (6, 0.35), (8, 0.25), (11, 0.12)))
    rale = 0.6 + 0.4 * np.sin(2 * np.pi * np.cumsum(np.interp(x, (0, 2.4), (31, 18))) / SR)
    voix = (gorge / 2.5 + 0.12 * noise(2.4, 31, 250, 1600)) * rale
    voix *= np.interp(x, (0, 0.12, 0.5, 1.6, 2.4), (0, 0.8, 1, 0.7, 0))
    return reverb(voix, 0.1, 1.0, 32)


def sabot(seed, grave):
    choc = noise(0.09, seed, 90, 900 if grave else 1500) * hit(0.09, 0.018, 0.001)
    corne = sine(np.linspace(190 if grave else 260, 90, int(0.09 * SR)), 0.09) * hit(0.09, 0.025, 0.001)
    return choc + 0.8 * corne


def sabots():
    """Trot en boucle : deux temps réguliers, quatre foulées."""
    pas = 0.32
    grains = []
    for i in range(8):
        grains += [(i * pas, (1.0 if i % 2 == 0 else 0.75) * sabot(40 + i, i % 2 == 0)), (i * pas + 0.028, 0.45 * sabot(60 + i, False))]
    return wrap(8 * pas, grains)


def monture_appel():
    def siffle(depart, arrivee, dur):
        f = np.geomspace(depart, arrivee, int(dur * SR))
        return (sine(f, dur) + 0.08 * noise(dur, 51, 1500, 4000)) * env(dur, 0.025, 0.05)

    return place(0.75, [(0.0, siffle(1250, 1900, 0.22)), (0.27, siffle(1900, 1450, 0.36))])


def notes(dur, liste, partials, decay):
    return place(dur, [(at, g * tone(f, dur - at, partials, 0.004, decay)) for at, f, g in liste])


def quete_finie():
    return reverb(notes(1.2, [(0.0, 523.25, 0.8), (0.13, 659.25, 0.85), (0.26, 783.99, 0.9), (0.42, 1046.5, 1)], BELL, 0.3), 0.25, 0.9, 52)


def quete_rare():
    gamme = (880, 1174.7, 1318.5, 1760, 1568, 2093)
    return reverb(notes(1.5, [(i * 0.11, f, 0.7) for i, f in enumerate(gamme)], BELL, 0.35), 0.5, 1.4, 53)


def fanfare(dur, liste, seed):
    out = place(dur, [(at, g * tone(f, long, HORN, 0.035, None, 0.09)) for at, f, long, g in liste])
    return reverb(out, 0.22, 0.8, seed)


def faction_rejointe():
    return fanfare(1.25, [(0.0, 261.6, 0.22, 0.8), (0.22, 392, 0.22, 0.9), (0.44, 523.25, 0.75, 1), (0.44, 392, 0.75, 0.5)], 54)


def rang_gagne():
    suite = [(0.0, 392, 0.14, 0.7), (0.15, 392, 0.14, 0.7), (0.3, 523.25, 0.2, 0.9), (0.52, 659.25, 0.9, 1), (0.52, 523.25, 0.9, 0.6), (0.52, 392, 0.9, 0.4)]
    return fanfare(1.5, suite, 55)


def recompense():
    r = np.random.default_rng(56)
    pieces = [(i * 0.055 + r.uniform(0, 0.015), 0.5 * tone(float(r.uniform(2400, 4200)), 0.16, ((1, 1), (1.47, 0.6), (2.09, 0.35)), 0.001, 0.035)) for i in range(9)]
    return place(1.05, pieces + [(0.5, tone(1318.5, 0.55, BELL, 0.004, 0.18))])


def recharge():
    sec = lambda f, s: (tone(f, 0.06, ((1, 1), (2.4, 0.3)), 0.002, 0.018) + 0.3 * noise(0.06, s, 300, 1500) * hit(0.06, 0.01))
    return place(0.17, [(0.0, sec(220, 57)), (0.08, 0.7 * sec(175, 58))])


def goutte(f):
    return sine(np.geomspace(f, f * 2.1, int(0.07 * SR)), 0.07) * hit(0.07, 0.022, 0.002)


def pluie():
    """Boucle : un fond doux et des gouttes séparées de tailles différentes."""
    dur = 6.0
    r = np.random.default_rng(61)
    fond = noise(dur, 62, 400, 3500)
    fines = [noise(0.01, 100 + i, 1500, 8000) * hit(0.01, 0.002) for i in range(40)]
    gouttes = [(float(at), float(r.uniform(0.2, 1.0) ** 2) * fines[i % 40]) for i, at in enumerate(r.uniform(0, dur, 1400))]
    grosses = [(float(at), float(r.uniform(0.1, 0.35)) * goutte(float(r.uniform(500, 1600)))) for at in r.uniform(0, dur, 70)]
    return 0.1 * fond + wrap(dur, gouttes + grosses)


def tonnerre():
    dur = 3.4
    x = t(dur)
    claque = noise(0.25, 71, 300, 5000) * hit(0.25, 0.06, 0.003)
    roule = noise(dur, 72, 25, 220)
    bosses = np.interp(x, (0, 0.08, 0.5, 0.75, 1.2, 1.7, 2.4, dur), (0.3, 1, 0.45, 0.85, 0.4, 0.55, 0.2, 0))
    return reverb(roule * bosses + place(dur, [(0.0, 0.8 * claque)]), 0.3, 1.2, 73)


def hou(dur, f0):
    x = t(dur)
    f = f0 * np.interp(x, (0, 0.06, dur), (0.9, 1.03, 0.94)) * (1 + 0.012 * np.sin(2 * np.pi * 7 * x))
    sig = sine(f, dur) + 0.16 * sine(f * 2, dur) + 0.04 * sine(f * 3, dur) + 0.07 * noise(dur, 81, 250, 900)
    return sig * env(dur, 0.06, 0.12)


def chouette():
    return reverb(place(1.6, [(0.0, hou(0.34, 390)), (0.52, 0.5 * hou(0.16, 370)), (0.75, hou(0.65, 380))]), 0.3, 1.0, 82)


def clapotis():
    """Trois petites vagues faites de bulles (notes montantes très brèves) sur un souffle discret."""
    r = np.random.default_rng(91)
    grains = []
    for depart, force in ((0.0, 1.0), (0.45, 0.7), (0.85, 0.45)):
        grains.append((depart, 0.22 * force * noise(0.4, 92, 300, 1500) * np.sin(np.pi * t(0.4) / 0.4) ** 2))
        for _ in range(22):
            at = depart + float(r.beta(2, 3)) * 0.38
            grains.append((at, float(r.uniform(0.15, 0.6)) * force * goutte(float(r.uniform(350, 1100)))))
    return place(1.35, grains)


def goutte_echo():
    une = goutte(900)
    return reverb(place(1.1, [(0.0, une), (0.23, 0.45 * une), (0.48, 0.2 * une)]), 0.12, 0.6, 94)


def echo_pierre():
    choc = noise(0.08, 95, 300, 2500) * hit(0.08, 0.015, 0.001)
    return reverb(place(1.0, [(0.0, choc), (0.27, 0.4 * choc), (0.55, 0.17 * choc)]), 0.1, 0.5, 96)


def vent_grave():
    dur = 3.5
    x = t(dur)
    enfle = np.sin(np.pi * x / dur) ** 1.5
    souffle = noise(dur, 97, 80, 420) + 0.35 * sine(110 + 14 * np.sin(2 * np.pi * x / dur), dur)
    return souffle * (0.05 + enfle)


# nom : (fabrique, boucle). Écartés (pas convaincants en synthèse) : foule de ville, mouettes.
SONS = {
    "son_boss_annonce": (boss_annonce, False),
    "son_boss_phase": (boss_phase, False),
    "son_boss_monde": (boss_monde, False),
    "son_monture_appel": (monture_appel, False),
    "son_sabots": (sabots, True),
    "son_quete_finie": (quete_finie, False),
    "son_quete_rare": (quete_rare, False),
    "son_faction_rejointe": (faction_rejointe, False),
    "son_rang_gagne": (rang_gagne, False),
    "son_recompense": (recompense, False),
    "son_recharge": (recharge, False),
    "son_pluie": (pluie, True),
    "son_tonnerre": (tonnerre, False),
    "son_chouette": (chouette, False),
    "son_clapotis": (clapotis, False),
    "son_goutte_echo": (goutte_echo, False),
    "son_echo_pierre": (echo_pierre, False),
    "son_vent_grave": (vent_grave, False),
}

SEUIL = 10 ** (-45 / 20)


def actif_rms(x):
    """Niveau moyen des tranches de 50 ms qui s'entendent : les silences ne comptent pas."""
    n = int(0.05 * SR)
    tranches = np.array([np.sqrt(np.mean(x[i : i + n] ** 2)) for i in range(0, max(1, len(x) - n + 1), n)])
    forts = tranches[tranches > max(SEUIL, tranches.max() * 10 ** (-20 / 20))]
    return float(np.sqrt(np.mean(forts**2)))


def normalise(x, loop):
    x = x - np.mean(x)
    if not loop:
        # Rogne le silence du début et la queue inaudible, puis ferme sans clic.
        audible = np.nonzero(np.abs(x) > np.max(np.abs(x)) * 10 ** (-40 / 20))[0]
        x = x[max(0, audible[0] - 44) : audible[-1] + 1].copy()
        a, z = 44, min(int(0.02 * SR), len(x) // 4)
        x[:a] *= np.linspace(0, 1, a)
        x[-z:] *= np.linspace(1, 0, z)
    peak = 10 ** (PEAK_DB / 20)
    cible = 10 ** ((RMS_LOOP if loop else RMS_ONE) / 20)
    gain = cible / actif_rms(x)
    for _ in range(12):
        # Limiteur doux : les pointes sont arrondies au lieu de tirer tout le son vers le bas.
        y = peak * np.tanh(x * gain / peak)
        gain *= min(cible / actif_rms(y), 1.4)
    return peak * np.tanh(x * gain / peak)


def spectre(x, largeur=420, hauteur=150):
    n, pas = 1024, max(1, (len(x) - 1024) // largeur)
    cols = [np.abs(np.fft.rfft(x[i : i + n] * np.hanning(n), n)) for i in range(0, max(1, len(x) - n), pas)]
    m = 20 * np.log10(np.array(cols).T / (n / 4) + 1e-9)
    # Fréquences en échelle logarithmique, 40 Hz en bas, 16 kHz en haut.
    f = np.geomspace(40, 16000, hauteur)
    lignes = np.clip((f / SR * n).astype(int), 0, n // 2)
    img = np.clip((m[lignes][::-1] + 80) / 70, 0, 1)
    return Image.fromarray((img * 255).astype(np.uint8)).resize((largeur, hauteur))


def decode(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-"], check=True, capture_output=True).stdout
    return np.frombuffer(raw, "<f4")


def main():
    mesures, images = {}, []
    with tempfile.TemporaryDirectory() as tmp:
        for name, (fabrique, loop) in SONS.items():
            x = normalise(fabrique(), loop)
            wav, ogg = f"{tmp}/{name}.wav", f"{OUT}/{name}.ogg"
            with wave.open(wav, "wb") as w:
                w.setnchannels(1)
                w.setsampwidth(2)
                w.setframerate(SR)
                w.writeframes((x * 32767).astype("<i2").tobytes())
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", wav, "-c:a", "libvorbis", "-q:a", "5", ogg], check=True)
            y = decode(ogg)
            # Mesuré sur le fichier envoyé, pas sur le signal d'origine.
            m = {
                "duree_s": round(len(y) / SR, 3),
                "pic_dbfs": round(float(20 * np.log10(np.max(np.abs(y)))), 1),
                "rms_actif_dbfs": round(float(20 * np.log10(actif_rms(y))), 1),
                "boucle": loop,
                "echantillons_en_trop": int(len(y) - len(x)),
            }
            if loop:
                ordinaire = float(np.percentile(np.abs(np.diff(y)), 99.9))
                m["saut_boucle"] = round(float(abs(y[0] - y[-1])) / ordinaire, 3)
            else:
                m["silence_debut_ms"] = round(float(np.argmax(np.abs(y) > SEUIL)) / SR * 1000, 1)
            mesures[name] = m
            images.append((name, m, spectre(y)))
            print(name, m)
    with open(f"{OUT}/mesures_moments.json", "w") as f:
        json.dump(mesures, f, indent=1, sort_keys=True)
    os.makedirs(PREVIEW, exist_ok=True)
    planche = Image.new("L", (3 * 430, ((len(images) + 2) // 3) * 170), 40)
    d = ImageDraw.Draw(planche)
    for i, (name, m, img) in enumerate(images):
        at = (i % 3 * 430 + 5, i // 3 * 170 + 16)
        d.text((at[0], at[1] - 13), f"{name}  {m['duree_s']} s", fill=255)
        planche.paste(img, at)
    planche.save(f"{PREVIEW}/spectres_moments.png")


if __name__ == "__main__":
    main()
