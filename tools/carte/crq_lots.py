"""Lots de Croquevase (crq_1 à crq_7), la liste de branchement/croquevase.md en une commande (les accolades de cette
note ne marchent pas sous Windows).

    python tools/carte/crq_lots.py tous        ou un seul numéro : 1 à 7

Après envoi d'un fichier : python tools/carte/lots_village.py noter <lot>_maillages|<lot> <numéro>, puis relancer le lot.
"""
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import lots_village as lv

M = "croquevase/croquevase_maison_"
LOTS = {
    "1": [M + n for n in ("barque", "vannier", "anguilles", "double", "haute", "pilotis")],
    "2": [M + n for n in ("souche", "champignon", "alambic", "equerre", "penchee")],
    "3": [M + n for n in ("tourbier", "galerie", "noyee")]
    + ["croquevase/croquevase_hangar_barque", "croquevase/croquevase_sechoir", "cotes/cabane_marais_pilotis"],
    "4": [f"croquevase/{n}" for n in ("auberge_croquevase", "halle_aux_remedes", "embarcadere_passeur",
                                      "forge_croquevase")],
    "5": [f"croquevase/{n}" for n in ("officine_ysme", "poste_de_la_levee", "maison_des_draps", "maison_sans_pont",
                                      "tour_aux_roseaux")],
    "6": ["reperes_b/souche_noyee"],
    "7": [f"arbres_a/Arbre_saule_tetard_0{n}" for n in (1, 2, 3)]
    + ["terres_corrompues/arbre_tordu_c", "fantastique/champi_cloche_geant", "arbres_villes/croquevase_aulne_noye"],
}


def main():
    sys.stdout.reconfigure(encoding="utf-8", newline="")
    voulus = list(LOTS) if sys.argv[1:] == ["tous"] else sys.argv[1:]
    if not voulus or any(n not in LOTS for n in voulus):
        print(__doc__)
        return 2
    for n in voulus:
        print(f"== crq_{n}")
        lv.preparer(f"crq_{n}", LOTS[n])
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
