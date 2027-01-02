"""Prépare les lots d'Auréval (tools/carte/lots_village.py), ou un seul : python3 tools/carte/aureval_lots.py [aur_3]

Après « noter <lot>_maillages <numéro> », relancer le même lot pour écrire son .rbxm.
"""
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import lots_village as lv

P = "aureval_portes/"
LOTS = {
    "aur_1": [P + n for n in ("porte_sud_bas", "porte_sud_haut", "porte_sud_interieur")],
    "aur_2": [P + n for n in ("porte_nord_bas", "porte_nord_haut", "porte_ouest_bas", "porte_ouest_haut")],
    "aur_3": [P + n for n in ("muraille_travee", "muraille_tour", "corps_de_garde_aureval", "bureau_inscription")],
    "aur_4": ["reperes_villes/halle_des_echos" + s for s in ("", "_toit", "_etals", "_decor")],
    "aur_5": ["arbres_a/" + n for n in ("Arbre_marronnier_01", "Arbre_orme_01", "Arbre_frene_01")],
}

if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8", newline="")
    for lot in sys.argv[1:] or LOTS:
        print(f"== {lot}", flush=True)
        lv.preparer(lot, LOTS[lot])
