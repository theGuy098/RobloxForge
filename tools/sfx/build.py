"""Rend tout le catalogue : WAV (aperçu) + OGG (envoi Roblox) + manifeste JSON.
Usage : python -m tools.sfx.build [--only préfixe] [--no-ogg]"""
import json, os, subprocess, sys, hashlib
import numpy as np
import soundfile as sf
from . import synth as S
from .catalog import catalog

ROOT = os.path.join(os.path.dirname(__file__), "..", "..", "art", "audio")
LIMITS = {"min_dur": 0.12, "max_dur": 3.0}

def main():
    only = sys.argv[sys.argv.index("--only") + 1] if "--only" in sys.argv else ""
    ogg = "--no-ogg" not in sys.argv
    wav_dir, ogg_dir = f"{ROOT}/wav", f"{ROOT}/sfx"
    os.makedirs(wav_dir, exist_ok=True); os.makedirs(ogg_dir, exist_ok=True)
    manifest = {}
    for name, fn in sorted(catalog().items()):
        if only and not name.startswith(only):
            continue
        x = S.finish(fn(), peak_db=-1.5)
        # loudness : rms cible -17 dBFS borné par le pic, via limiteur doux
        rms = np.sqrt(np.mean(x ** 2)) + 1e-9
        g = min(10 ** (-17 / 20) / rms, 3.0)
        x = np.tanh(x * g * 1.2) * 0.93
        dur = len(x) / S.SR
        peak = float(np.max(np.abs(x))); x = x.astype(np.float32)
        ok = LIMITS["min_dur"] <= dur <= LIMITS["max_dur"] and peak < 0.99 and np.isfinite(x).all()
        S.write_wav(f"{wav_dir}/{name}.wav", x)
        if ogg:
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", f"{wav_dir}/{name}.wav", "-c:a", "libvorbis", "-q:a", "5", f"{ogg_dir}/{name}.ogg"], check=True)
        manifest[name] = {"file": f"sfx/{name}.ogg", "duration": round(dur, 3), "peak": round(peak, 3), "rms_db": round(float(20 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-9)), 1), "ok": bool(ok),
                          "sha1": hashlib.sha1(x.tobytes()).hexdigest()[:12]}
        if not ok:
            print("ATTENTION", name, dur, peak)
    path = f"{ROOT}/manifest.json"
    old = json.load(open(path)) if os.path.exists(path) and only else {}
    old.update(manifest)
    json.dump(old, open(path, "w"), indent=1, sort_keys=True)
    print(len(manifest), "sons rendus")

if __name__ == "__main__":
    main()
