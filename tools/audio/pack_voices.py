#!/usr/bin/env python3
"""Regroupe les répliques pas encore envoyées en quelques gros fichiers audio (« planches »).

Roblox limite le nombre d'envois audio par mois : une planche contient des dizaines de répliques séparées par un
silence, et le jeu ne joue que la portion voulue (TimePosition + durée). Sortie :
  art/audio/voix_packs/pack_N.mp3  et  art/audio/voix_packs/packs.json
  (fichier source -> {pack, start, length}), repris par gen_npc_voices.py une fois la planche envoyée
  (tools/assets/upload.py voixpacks -> art/audio/voix_packs/asset_ids.json).
"""
import json, os, subprocess, sys, tempfile

RACINE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
VOIX = os.path.join(RACINE, "art", "audio", "voix")
SORTIE = os.path.join(RACINE, "art", "audio", "voix_packs")
PLANCHES = int(sys.argv[1]) if len(sys.argv) > 1 else 3
SILENCE = 0.35


def duree(chemin: str) -> float:
    r = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", chemin],
                       capture_output=True, text=True, check=True)
    return float(r.stdout.strip())


def main() -> None:
    manifeste = json.load(open(os.path.join(VOIX, "manifest.json"), encoding="utf-8"))
    envoyes = json.load(open(os.path.join(VOIX, "assets.json"), encoding="utf-8"))
    restants = [f for f in sorted(manifeste) if f not in envoyes]
    print(len(restants), "répliques à regrouper")
    os.makedirs(SORTIE, exist_ok=True)
    paquets = [restants[i::PLANCHES] for i in range(PLANCHES)]
    packs = {}
    with tempfile.TemporaryDirectory() as tmp:
        silence = os.path.join(tmp, "silence.wav")
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "lavfi", "-i", "anullsrc=r=44100:cl=mono",
                        "-t", str(SILENCE), silence], check=True)
        for n, fichiers in enumerate(paquets, 1):
            liste, t = [], 0.0
            for i, f in enumerate(fichiers):
                chemin = os.path.join(tmp, f"p{n}_{i}.wav")  # décodage en wav : formats identiques, durées exactes
                subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", os.path.join(VOIX, f), "-ar", "44100",
                                "-ac", "1", "-c:a", "pcm_s16le", chemin], check=True)
                d = duree(chemin)
                packs[f] = {"pack": f"pack_{n}", "start": round(t, 3), "length": round(d, 3)}
                liste += [chemin, silence]
                t += d + SILENCE
            fichier_liste = os.path.join(tmp, f"liste_{n}.txt")
            with open(fichier_liste, "w") as out:
                for c in liste:
                    out.write("file '" + c.replace("'", "'\\''") + "'\n")
            sortie = os.path.join(SORTIE, f"pack_{n}.mp3")
            subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "concat", "-safe", "0", "-i", fichier_liste,
                            "-ar", "44100", "-ac", "1", "-b:a", "128k", sortie], check=True)
            print(f"pack_{n}.mp3 : {len(fichiers)} répliques, {t:.1f} s, {os.path.getsize(sortie)//1024} Ko")
    json.dump(packs, open(os.path.join(SORTIE, "packs.json"), "w"), indent=1, ensure_ascii=False)


if __name__ == "__main__":
    main()
