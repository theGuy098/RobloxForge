"""Lots des petits lieux (préfixe lieu_), au format de lots_village.py : les modèles que lieux.py a posés
(docs/plans_lieux/modeles.json), par paquets de 12.

    python3 tools/carte/lieu_lots.py 1 | 2 | ... | tous

Après envoi d'un fichier : python tools/carte/lots_village.py noter <lot>_maillages|<lot> <numéro>, puis relancer le lot.
"""
import json
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import lots_village as lv

CLES = json.loads((pathlib.Path(__file__).resolve().parents[2] / "docs/plans_lieux/modeles.json").read_text("utf-8"))
LOTS = {str(i // 12 + 1): CLES[i:i + 12] for i in range(0, len(CLES), 12)}


def main():
    sys.stdout.reconfigure(encoding="utf-8", newline="")
    voulus = list(LOTS) if sys.argv[1:] == ["tous"] else sys.argv[1:]
    if not voulus or any(n not in LOTS for n in voulus):
        print(__doc__, "lots :", ", ".join(LOTS))
        return 2
    for n in voulus:
        print(f"== lieu_{n}")
        lv.preparer(f"lieu_{n}", LOTS[n])
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
