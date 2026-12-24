"""Synthèse des sons du Val d'Aube : ambiances en boucle, cloche, feu, eau, pas, forge.

Tout est calculé ici (numpy, scipy) : aucun enregistrement, aucun son d'une autre oeuvre, aucun envoi.
Les boucles sont construites de façon circulaire (bruit filtré dans le domaine fréquentiel, modulations
à nombre entier de cycles, grains qui bouclent sur eux-mêmes) : le raccord fin/début est donc continu
par construction, puis il est mesuré sur le fichier .ogg décodé.

Usage :  python art/audio/outils/synthese_val.py [--sortie DOSSIER] [--seulement préfixe]
Sortie par défaut : art/export/audio/  (fichiers .ogg + mesures.json). Aucun nom ne dévoile l'histoire.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import subprocess
import tempfile
from pathlib import Path

import numpy as np
from scipy.io import wavfile

SR = 44100
RACINE = Path(__file__).resolve().parents[3]


# --------------------------------------------------------------------------- outils


def rng(nom: str) -> np.random.Generator:
    graine = int(hashlib.sha1(nom.encode()).hexdigest()[:8], 16)
    return np.random.default_rng(graine)


def bande(x: np.ndarray, bas: float | None, haut: float | None, ordre: int = 2) -> np.ndarray:
    """Filtre en bande par FFT, circulaire : ne crée aucune couture. Pentes douces (ordre)."""
    n = len(x)
    f = np.fft.rfftfreq(n, 1 / SR)
    gain = np.ones_like(f)
    if haut is not None:
        gain *= 1 / np.sqrt(1 + (f / haut) ** (2 * ordre))
    if bas is not None:
        g = np.zeros_like(f)
        nz = f > 0
        g[nz] = 1 / np.sqrt(1 + (bas / f[nz]) ** (2 * ordre))
        gain *= g
    return np.fft.irfft(np.fft.rfft(x) * gain, n)


def bruit(r: np.random.Generator, n: int) -> np.ndarray:
    return r.standard_normal(n)


def rose(r: np.random.Generator, n: int, bas: float, haut: float) -> np.ndarray:
    """Bruit rose (-3 dB par octave) borné en fréquences, circulaire."""
    spectre = np.fft.rfft(r.standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / SR)
    f[0] = 1
    y = np.fft.irfft(spectre / np.sqrt(f / 100.0), n)
    return bande(y, bas, haut)


def temps(n: int) -> np.ndarray:
    return np.arange(n) / SR


def modulation(n: int, cycles: list[int], profondeur: list[float], r: np.random.Generator) -> np.ndarray:
    """Enveloppe lente périodique sur la durée de la boucle (nombres entiers de cycles)."""
    t = np.arange(n) / n
    env = np.ones(n)
    for k, p in zip(cycles, profondeur):
        env += p * np.sin(2 * np.pi * (k * t + r.random()))
    return np.clip(env, 0.05, None)


def ajouter_circulaire(cible: np.ndarray, grain: np.ndarray, debut: int) -> None:
    """Ajoute `grain` à `cible` à partir de `debut` en rebouclant : un grain qui dépasse revient au début."""
    n = len(cible)
    idx = (np.arange(len(grain)) + debut) % n
    np.add.at(cible, idx, grain)


def rms_db(x: np.ndarray) -> float:
    return float(20 * np.log10(np.sqrt(np.mean(x**2)) + 1e-12))


def regler_rms(x: np.ndarray, cible_db: float, pic_max: float = 0.7) -> np.ndarray:
    """Amène le niveau efficace à `cible_db` sans dépasser `pic_max` (gain réduit si besoin)."""
    x = x - np.mean(x)
    g = 10 ** (cible_db / 20) / (np.sqrt(np.mean(x**2)) + 1e-12)
    y = x * g
    pic = np.max(np.abs(y))
    if pic > pic_max:
        y *= pic_max / pic
    return y


def regler_pic(x: np.ndarray, pic: float = 0.7) -> np.ndarray:
    return x * (pic / (np.max(np.abs(x)) + 1e-12))


def fondu_bords(x: np.ndarray, entree: float = 0.002, sortie: float = 0.01) -> np.ndarray:
    y = x.copy()
    a, b = int(entree * SR), int(sortie * SR)
    if a:
        y[:a] *= np.linspace(0, 1, a)
    if b:
        y[-b:] *= np.linspace(1, 0, b)
    return y


# --------------------------------------------------------------------------- boucles


def vent_herbe() -> np.ndarray:
    r = rng("vent_herbe")
    n = SR * 24
    souffle = rose(r, n, 280, 3600)
    grave = bande(bruit(r, n), 70, 380)
    env = modulation(n, [1, 2, 3, 5], [0.38, 0.26, 0.2, 0.12], r)
    env2 = modulation(n, [1, 3, 4], [0.3, 0.22, 0.15], r)
    x = souffle * env**1.4 + 0.55 * grave * env2
    return regler_rms(x, -27.0)


def vent_feuilles() -> np.ndarray:
    r = rng("vent_feuilles")
    n = SR * 22
    # Froissement : bruit clair dont chaque grain naît d'un bruit lent seuillé.
    lent = bande(bruit(r, n), None, 28, 2)
    lent = lent / (np.std(lent) + 1e-12)
    grains = np.clip(lent - 0.2, 0, None) ** 1.6
    clair = bande(bruit(r, n), 1800, 9000)
    fond = rose(r, n, 200, 1500) * 0.35
    env = modulation(n, [1, 2, 4], [0.4, 0.25, 0.15], r)
    x = (clair * grains + fond) * env**1.3
    return regler_rms(x, -28.0)


def riviere_loin() -> np.ndarray:
    r = rng("riviere_loin")
    n = SR * 20
    base = rose(r, n, 70, 950)
    clapot = bande(bruit(r, n), 300, 1300) * modulation(n, [3, 7, 11], [0.25, 0.2, 0.15], r)
    env = modulation(n, [1, 2], [0.1, 0.06], r)
    x = (base + 0.45 * clapot) * env
    return regler_rms(x, -27.0)


def riviere_pres() -> np.ndarray:
    r = rng("riviere_pres")
    n = SR * 16
    base = rose(r, n, 200, 7000)
    bulles = np.zeros(n)
    for _ in range(int(16 * 85)):
        debut = int(r.integers(0, n))
        f0 = r.uniform(450, 2600)
        d = r.uniform(0.012, 0.035)
        m = int(d * 6 * SR)
        t = np.arange(m) / SR
        phase = 2 * np.pi * (f0 * t + 0.5 * (f0 * 1.9 / d) * t**2 * np.exp(-t / d))
        grain = np.sin(phase) * np.exp(-t / d) * r.uniform(0.05, 0.4)
        ajouter_circulaire(bulles, grain, debut)
    env = modulation(n, [2, 5, 9], [0.12, 0.1, 0.08], r)
    x = (base * 0.5 + bulles * 1.0) * env
    x = bande(x, 150, 9000)
    return regler_rms(x, -26.0)


def feu() -> np.ndarray:
    r = rng("feu")
    n = SR * 12
    craquements = np.zeros(n)
    for _ in range(int(12 * 26)):
        debut = int(r.integers(0, n))
        amp = r.exponential(1.0) ** 1.6
        m = int(r.uniform(0.003, 0.012) * SR)
        t = np.arange(m) / SR
        grain = r.standard_normal(m) * np.exp(-t / (m / SR / 4)) * amp
        ajouter_circulaire(craquements, grain, debut)
    craquements = bande(craquements, 1200, 7500)
    rugissement = rose(r, n, 70, 520) * modulation(n, [3, 5, 8], [0.25, 0.2, 0.15], r)
    x = 0.7 * craquements / (np.std(craquements) + 1e-9) + 0.9 * rugissement / (np.std(rugissement) + 1e-9)
    return regler_rms(x, -25.0)


def forge_braise() -> np.ndarray:
    r = rng("forge_braise")
    n = SR * 24
    # Soufflet : respiration de 6 s (4 cycles dans 24 s).
    souffle = modulation(n, [4, 8], [0.45, 0.12], r)
    rugissement = rose(r, n, 60, 650) * souffle**1.6
    claquements = np.zeros(n)
    for _ in range(int(24 * 9)):
        debut = int(r.integers(0, n))
        m = int(0.006 * SR)
        t = np.arange(m) / SR
        grain = r.standard_normal(m) * np.exp(-t / 0.0016) * r.exponential(1.0)
        ajouter_circulaire(claquements, grain, debut)
    claquements = bande(claquements, 900, 6000)
    x = rugissement / (np.std(rugissement) + 1e-9) + 0.45 * claquements / (np.std(claquements) + 1e-9)
    return regler_rms(x, -25.0)


def nuit_grillons() -> np.ndarray:
    r = rng("nuit_grillons")
    n = SR * 20
    x = np.zeros(n)
    # Quatre individus ; un nombre entier de chants dans la boucle pour qu'elle se referme.
    for porteuse, cadence, amp in [(4300, 52, 1.0), (4650, 62, 0.8), (4950, 74, 0.6), (4100, 86, 0.5)]:
        pas_chant = n / cadence
        for k in range(cadence):
            debut = k * pas_chant + r.normal(0, pas_chant * 0.02)
            for p in range(4):
                s = int(debut + p * 0.019 * SR)
                m = int(0.011 * SR)
                t = np.arange(m) / SR
                fenetre = np.hanning(m)
                grain = np.sin(2 * np.pi * porteuse * t) * fenetre * amp * (1 - 0.08 * p) * r.uniform(0.85, 1.0)
                ajouter_circulaire(x, grain, s)
    air = rose(r, n, 120, 1500) * 0.012
    x = bande(x, 2500, 7000) * 0.5 + air
    return regler_rms(x, -33.0, 0.5)


def cave_air() -> np.ndarray:
    r = rng("cave_air")
    n = SR * 28
    grave = rose(r, n, 35, 320) * modulation(n, [1, 2, 3], [0.3, 0.2, 0.12], r)
    souffle = bande(bruit(r, n), 1800, 6500) * modulation(n, [2, 5], [0.5, 0.3], r) ** 2 * 0.06
    t = temps(n)
    battement = 0.05 * (np.sin(2 * np.pi * 71 * t) + np.sin(2 * np.pi * 73.5 * t))
    x = grave / (np.std(grave) + 1e-9) + souffle / (np.std(souffle) + 1e-9) * 0.12 + battement
    return regler_rms(x, -29.0)


def colosse() -> np.ndarray:
    r = rng("colosse")
    n = SR * 30
    t = temps(n)
    # Respiration lente de la pierre (2 cycles en 30 s) ; harmoniques au-dessus de 120 Hz pour les petits haut-parleurs.
    resp = modulation(n, [2, 4], [0.35, 0.12], r)
    tonal = (
        np.sin(2 * np.pi * 46 * t)
        + 0.8 * np.sin(2 * np.pi * 46.8 * t + 1.1)
        + 0.5 * np.sin(2 * np.pi * 92 * t + 0.4)
        + 0.5 * np.sin(2 * np.pi * 138.5 * t + 2.0)
        + 0.3 * np.sin(2 * np.pi * 184 * t + 0.7)
    )
    souffle = rose(r, n, 60, 600)
    x = (tonal / (np.std(tonal) + 1e-9) * 0.7 + souffle / (np.std(souffle) + 1e-9)) * resp
    return regler_rms(x, -27.0)


# --------------------------------------------------------------------------- événements


def cloche(variante: str) -> np.ndarray:
    """`fendue` : battements et grésillement ; `lointaine` : même cloche étouffée ; `juste` : sans défaut."""
    r = rng("cloche_" + variante)
    duree = 8.0
    n = int(duree * SR)
    t = temps(n)
    f0 = 220.0
    ratios = [0.5, 1.0, 1.183, 1.506, 2.0, 2.514, 2.662, 3.011, 4.166, 5.433, 6.796]
    amps = [0.5, 1.0, 0.7, 0.55, 0.6, 0.35, 0.3, 0.28, 0.2, 0.12, 0.08]
    chute = [6.5, 5.6, 4.4, 3.6, 3.0, 2.3, 2.0, 1.6, 1.1, 0.7, 0.5]
    fendue = variante in ("fendue", "lointaine")
    x = np.zeros(n)
    for rap, a, d in zip(ratios, amps, chute):
        f = f0 * rap
        glisse = 1 + 0.004 * np.exp(-t / 0.35) if fendue else 1.0
        x += a * np.sin(2 * np.pi * f * t * glisse + r.uniform(0, 6.28)) * np.exp(-t / d)
        if fendue and rap >= 1.0:
            # Seconde voix désaccordée : battement de 2 à 7 Hz selon la partielle, plus un flottement d'amplitude.
            ecart = 1 + 0.0135 + 0.004 * rap
            flottement = 1 + 0.35 * np.sin(2 * np.pi * 6.5 * t + r.uniform(0, 6.28)) * (rap > 1.5)
            x += 0.62 * a * np.sin(2 * np.pi * f * ecart * t + r.uniform(0, 6.28)) * np.exp(-t / (d * 0.8)) * flottement
    if fendue:
        grisaille = bande(bruit(r, n), 700, 2800) * np.exp(-t / 0.55) * 0.05
        grisaille *= 1 + 0.6 * np.sin(2 * np.pi * 9 * t)
        x += grisaille * np.max(np.abs(x))
    # Frappe : claquement bref de métal.
    m = int(0.02 * SR)
    claque = bande(bruit(r, n), 1500, 8000)
    claque[m:] = 0
    x += claque * np.exp(-t / 0.004) * 0.35 * (np.max(np.abs(x)))
    attaque = np.minimum(1, t / 0.004)
    x *= attaque
    if variante == "lointaine":
        x = bande(x, None, 1100, 2)
        x *= np.minimum(1, t / 0.08)
    x *= np.minimum(1, (duree - t) / 0.6)
    return regler_pic(x, 0.72)


def enclume(i: int) -> np.ndarray:
    r = rng(f"enclume_{i}")
    n = int(1.6 * SR)
    t = temps(n)
    f0 = [610, 690, 545][i % 3] * r.uniform(0.98, 1.02)
    x = np.zeros(n)
    for rap, a, d in [(1.0, 1.0, 0.9), (2.76, 0.7, 0.5), (5.40, 0.45, 0.22), (8.93, 0.25, 0.1)]:
        x += a * np.sin(2 * np.pi * f0 * rap * t + r.uniform(0, 6.28)) * np.exp(-t / d)
    x += 0.5 * bande(bruit(r, n), 1200, 9000) * np.exp(-t / 0.006)
    x += 0.3 * np.sin(2 * np.pi * 95 * t) * np.exp(-t / 0.05)
    x *= np.minimum(1, t / 0.0015)
    return fondu_bords(regler_pic(x, 0.72), 0.001, 0.05)


def trempe() -> np.ndarray:
    r = rng("trempe")
    n = int(2.2 * SR)
    t = temps(n)
    sif = bande(bruit(r, n), 2500, 10000) * np.minimum(1, t / 0.03) * np.exp(-t / 0.9)
    sif *= 1 + 0.25 * np.sin(2 * np.pi * 14 * t)
    bouillon = bande(bruit(r, n), 150, 900) * np.exp(-t / 0.5) * 0.35
    return fondu_bords(regler_pic(sif + bouillon, 0.6), 0.002, 0.15)


def etincelle(i: int) -> np.ndarray:
    r = rng(f"etincelle_{i}")
    n = int(0.55 * SR)
    x = np.zeros(n)
    nb = int(r.integers(9, 16))
    for k in range(nb):
        debut = int((r.exponential(0.09)) * SR)
        if debut >= n - 200:
            continue
        m = int(r.uniform(0.0015, 0.004) * SR)
        t = np.arange(m) / SR
        grain = r.standard_normal(m) * np.exp(-t / (m / SR / 3.5)) * r.uniform(0.3, 1)
        x[debut : debut + m] += grain[: n - debut]
    x = bande(x, 2600, 10500)
    return fondu_bords(regler_pic(x, 0.55), 0.001, 0.05)


def goutte(i: int) -> np.ndarray:
    r = rng(f"goutte_{i}")
    n = int(2.4 * SR)
    t = temps(n)
    f0 = [1250, 1500, 1050, 1750][i % 4] * r.uniform(0.96, 1.04)
    d = 0.022
    m = int(0.2 * SR)
    tt = t[:m]
    phase = 2 * np.pi * (f0 * tt + 0.5 * (f0 * 2.2 / d) * tt**2 * np.exp(-tt / d))
    sec = np.zeros(n)
    sec[:m] = np.sin(phase) * np.exp(-tt / d) * 0.9
    sec[:60] += r.standard_normal(60) * 0.15
    # Écho de cave : réponse impulsionnelle de bruit décroissant, assombrie.
    ir_n = int(2.0 * SR)
    ti = np.arange(ir_n) / SR
    ir = bande(r.standard_normal(ir_n), 150, 3200) * np.exp(-ti / 0.55)
    ir[: int(0.012 * SR)] *= np.linspace(0, 1, int(0.012 * SR))
    ir /= np.sqrt(np.sum(ir**2))
    mouille = np.convolve(sec, ir)[:n]
    x = sec * 0.55 + mouille * 0.9
    return fondu_bords(regler_pic(x, 0.62), 0.001, 0.3)


# --------------------------------------------------------------------------- pas


def pas(famille: str, i: int) -> np.ndarray:
    r = rng(f"pas_{famille}_{i}")
    n = int(0.5 * SR)
    t = temps(n)
    v = r.uniform(0.93, 1.07)  # variation de hauteur propre à chaque variante
    if famille == "herbe":
        env = np.minimum(1, t / 0.012) * np.exp(-t / (0.085 * v))
        x = bande(bruit(r, n), 700 * v, 5200) * env
        x += 0.5 * bande(bruit(r, n), 250, 700) * np.exp(-t / 0.05) * np.minimum(1, t / 0.004)
    elif famille == "terre":
        talon = np.sin(2 * np.pi * 105 * v * t) * np.exp(-t / 0.035)
        gravier = np.zeros(n)
        for _ in range(int(r.integers(7, 13))):
            s = int(r.exponential(0.035) * SR)
            if s < n - 300:
                m = int(r.uniform(0.002, 0.006) * SR)
                gravier[s : s + m] += r.standard_normal(m) * np.exp(-np.arange(m) / (m / 3)) * r.uniform(0.2, 0.8)
        x = 0.8 * talon + bande(gravier, 900, 5500) * 1.1
        x += 0.3 * bande(bruit(r, n), 150, 600) * np.exp(-t / 0.06)
    elif famille == "pierre":
        clac = bande(bruit(r, n), 1200 * v, 7500) * np.exp(-t / 0.014) * np.minimum(1, t / 0.0008)
        toc = np.sin(2 * np.pi * 150 * v * t) * np.exp(-t / 0.03)
        x = clac + 0.7 * toc
        x += 0.25 * bande(bruit(r, n), 300, 1500) * np.exp(-t / 0.09)
    elif famille == "bois":
        x = np.zeros(n)
        for f, a, d in [(190 * v, 1.0, 0.075), (330 * v, 0.6, 0.06), (560 * v, 0.35, 0.04)]:
            x += a * np.sin(2 * np.pi * f * t + r.uniform(0, 6)) * np.exp(-t / d)
        x += 0.5 * bande(bruit(r, n), 700, 4200) * np.exp(-t / 0.008)
    elif famille == "eau":
        env = np.minimum(1, t / 0.01) * np.exp(-t / 0.16)
        x = bande(bruit(r, n), 350, 4200) * env
        for _ in range(int(r.integers(4, 8))):
            s = int(r.uniform(0.01, 0.2) * SR)
            f0 = r.uniform(500, 1800)
            m = int(0.05 * SR)
            tt = np.arange(m) / SR
            d = 0.012
            ph = 2 * np.pi * (f0 * tt + 0.5 * (f0 * 1.8 / d) * tt**2 * np.exp(-tt / d))
            x[s : s + m] += np.sin(ph) * np.exp(-tt / d) * r.uniform(0.2, 0.5)
    else:
        raise ValueError(famille)
    return fondu_bords(regler_pic(x, 0.6), 0.001, 0.03)[: int(0.45 * SR)]


# --------------------------------------------------------------------------- catalogue

# Chaque entrée : nom du fichier, fonction, boucle ou non, rôle (français, pour le journal et le manque).
def catalogue() -> dict[str, dict]:
    c: dict[str, dict] = {}

    def ajout(nom: str, fn, boucle: bool, role: str):
        c[nom] = {"fn": fn, "boucle": boucle, "role": role}

    ajout("amb_vent_herbe", vent_herbe, True, "vent dans l'herbe haute, accordé à Wind.calm et Wind.gust")
    ajout("amb_vent_feuilles", vent_feuilles, True, "vent dans les feuilles, sous les arbres et les haies")
    ajout("amb_riviere_loin", riviere_loin, True, "rivière entendue de loin : grondement sourd")
    ajout("amb_riviere_pres", riviere_pres, True, "rivière proche : clapot et bulles")
    ajout("amb_feu", feu, True, "feu de camp ou de cheminée : craquements et ronflement")
    ajout("amb_forge_braise", forge_braise, True, "braise de forge qui respire au rythme du soufflet")
    ajout("amb_nuit_grillons", nuit_grillons, True, "nuit d'été : grillons seuls, très bas")
    ajout("amb_cave_air", cave_air, True, "air froid et grave d'une cave ou d'une grotte")
    ajout("amb_colosse", colosse, True, "présence grave près du Colosse tombé")
    ajout("amb_cloche_a", lambda: cloche("fendue"), False, "cloche du village : note fausse et belle (signature)")
    ajout("amb_cloche_b", lambda: cloche("lointaine"), False, "même cloche entendue de loin, étouffée")
    ajout("amb_cloche_c", lambda: cloche("juste"), False, "même cloche sans défaut (réservée au dernier acte)")
    for i in range(3):
        ajout(f"amb_enclume_{i + 1}", lambda i=i: enclume(i), False, "marteau sur l'enclume")
    ajout("amb_trempe", trempe, False, "pièce plongée dans l'eau : sifflement")
    for i in range(3):
        ajout(f"amb_etincelle_{i + 1}", lambda i=i: etincelle(i), False, "gerbe d'étincelles")
    for i in range(4):
        ajout(f"amb_goutte_{i + 1}", lambda i=i: goutte(i), False, "goutte dans une cave, avec écho")
    for famille in ["herbe", "terre", "pierre", "bois", "eau"]:
        for i in range(4):
            ajout(f"pas_{famille}_{i + 1}", lambda f=famille, i=i: pas(f, i), False, f"pas sur sol de type {famille}")
    return c


# --------------------------------------------------------------------------- mesures et écriture


def ecrire_ogg(x: np.ndarray, chemin: Path, tmp: Path) -> None:
    wav = tmp / (chemin.stem + ".wav")
    wavfile.write(wav, SR, (np.clip(x, -1, 1) * 32767).astype(np.int16))
    subprocess.run(
        ["ffmpeg", "-v", "error", "-y", "-i", str(wav), "-c:a", "libvorbis", "-q:a", "4", "-ac", "1", str(chemin)],
        check=True,
    )


def decoder(chemin: Path, tmp: Path) -> np.ndarray:
    wav = tmp / (chemin.stem + "_dec.wav")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(chemin), "-ac", "1", "-ar", str(SR), str(wav)], check=True)
    _, y = wavfile.read(wav)
    return y.astype(np.float64) / 32768.0


def raccord(x: np.ndarray) -> dict:
    """Qualité du bouclage : saut entre le dernier et le premier échantillon, comparé aux sauts ordinaires,
    et écart de niveau entre les 200 dernières et les 200 premières millisecondes."""
    saut = abs(x[0] - x[-1])
    usuel = np.percentile(np.abs(np.diff(x)), 99) + 1e-12
    m = int(0.2 * SR)
    ecart = abs(rms_db(x[:m]) - rms_db(x[-m:]))
    return {"saut_sur_p99": round(float(saut / usuel), 2), "ecart_niveau_db": round(float(ecart), 2)}


def mesurer(nom: str, x: np.ndarray, boucle: bool, role: str, y: np.ndarray, taille: int) -> dict:
    pic = float(np.max(np.abs(y)))
    m = {
        "role": role,
        "boucle": boucle,
        "duree_s": round(len(x) / SR, 3),
        "duree_ogg_s": round(len(y) / SR, 3),
        "niveau_rms_dbfs": round(rms_db(y), 1),
        "pic_dbfs": round(float(20 * np.log10(pic + 1e-12)), 1),
        "taille_octets": taille,
        "ok_finite": bool(np.isfinite(x).all()),
    }
    if boucle:
        m["raccord_pcm"] = raccord(x)
        m["raccord_ogg"] = raccord(y)
    return m


def main() -> None:
    p = argparse.ArgumentParser()
    p.add_argument("--sortie", default=str(RACINE / "art" / "export" / "audio"))
    p.add_argument("--seulement", default="")
    a = p.parse_args()
    sortie = Path(a.sortie)
    sortie.mkdir(parents=True, exist_ok=True)
    mesures_chemin = sortie / "mesures.json"
    mesures = json.loads(mesures_chemin.read_text(encoding="utf-8")) if mesures_chemin.exists() else {}
    with tempfile.TemporaryDirectory() as td:
        tmp = Path(td)
        for nom, d in catalogue().items():
            if a.seulement and not nom.startswith(a.seulement):
                continue
            x = d["fn"]().astype(np.float64)
            x = np.clip(x, -0.98, 0.98)
            chemin = sortie / f"{nom}.ogg"
            ecrire_ogg(x, chemin, tmp)
            y = decoder(chemin, tmp)
            mesures[nom] = mesurer(nom, x, d["boucle"], d["role"], y, chemin.stat().st_size)
            print(nom, mesures[nom]["duree_s"], mesures[nom]["niveau_rms_dbfs"], mesures[nom]["pic_dbfs"])
    mesures_chemin.write_text(json.dumps(mesures, indent=1, sort_keys=True, ensure_ascii=False), encoding="utf-8")
    print(len(mesures), "sons mesurés ->", mesures_chemin)


if __name__ == "__main__":
    main()
