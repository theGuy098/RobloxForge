"""Spectrogramme + forme d'onde d'un ou plusieurs sons (contrôle visuel). Usage : python -m tools.sfx.preview out.png a.wav b.wav"""
import sys
import numpy as np
import soundfile as sf
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt


def sheet(out, paths, cols=3):
    rows = (len(paths) + cols - 1) // cols
    fig, axes = plt.subplots(rows * 2, cols, figsize=(5 * cols, 2.6 * rows * 2 / 1.0), squeeze=False,
                             gridspec_kw={"height_ratios": [1, 1.6] * rows})
    for i, p in enumerate(paths):
        r, c = divmod(i, cols)
        x, sr = sf.read(p)
        t = np.arange(len(x)) / sr
        a = axes[r * 2][c]
        a.plot(t, x, lw=0.4, color="#1d3557")
        a.set_title(p.split("/")[-1], fontsize=8)
        a.set_xlim(0, t[-1]); a.set_ylim(-1, 1); a.tick_params(labelsize=6)
        b = axes[r * 2 + 1][c]
        b.specgram(x, NFFT=1024, Fs=sr, noverlap=768, cmap="magma", vmin=-110, vmax=-20)
        b.set_ylim(0, 12000); b.tick_params(labelsize=6)
    for j in range(len(paths), rows * cols):
        axes[(j // cols) * 2][j % cols].axis("off"); axes[(j // cols) * 2 + 1][j % cols].axis("off")
    fig.tight_layout()
    fig.savefig(out, dpi=70)


if __name__ == "__main__":
    sheet(sys.argv[1], sys.argv[2:])
