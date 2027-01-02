"""Lots de Brèchemoulin (brm_5 à brm_10), la liste de branchement/brechemoulin.md en une commande.

    python3 tools/carte/brm_lots.py tous        ou un seul numéro : 5 à 10

AVANT : envoyer et noter brm_2, brm_3, brm_4, brm_6 et brm_10 (_maillages.glb). brm_1 est déjà noté.
Après envoi d'un fichier : python tools/carte/lots_village.py noter <lot> <numéro>, puis relancer le lot.
"""
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import lots_village as lv

B = "brechemoulin/"
LOTS = {
    "5": [B + n for n in ("grand_moulin", "cave_entree")],
    "6": [B + n for n in ("auberge_de_la_meule", "forge_du_rhabilleur", "ecurie_de_nell", "poste_d_ulric")],
    "7": [B + n for n in ("halle_au_grain", "bascule_a_grain", "grenier_sur_pilotis", "pile_de_sacs", "girouette_chat",
                          "girouette_coq", "girouette_epi", "girouette_moulinet", "maison_ancien_moulin",
                          "maison_au_pigeonnier")],
    "8": [B + f"maison_{n}" for n in ("charretier", "des_girouettes", "des_toiles", "des_veilleurs", "du_four")],
    "9": [B + f"maison_{n}" for n in ("du_tailleur_de_meules", "grainetiere", "haute", "longue", "meuniere")],
    "10": ["val_daube_village/moulin_brechemoulin"],
}


def main():
    sys.stdout.reconfigure(encoding="utf-8", newline="")
    voulus = list(LOTS) if sys.argv[1:] == ["tous"] else sys.argv[1:]
    if not voulus or any(n not in LOTS for n in voulus):
        print(__doc__)
        return 2
    for n in voulus:
        print(f"== brm_{n}")
        lv.preparer(f"brm_{n}", LOTS[n])
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
