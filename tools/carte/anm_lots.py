"""Lots d'Anse-aux-Mouettes (préfixe anm_), au format de lots_village.py.

    python3 tools/carte/anm_lots.py 1 | 2 | tous

Après envoi d'un fichier : python tools/carte/lots_village.py noter <lot>_maillages|<lot> <numéro>, puis relancer le lot.
"""
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import lots_village as lv

LOTS = {
    "1": [f"cote_port/anse_{n}" for n in ("maison_1", "maison_2", "maison_3", "maison_4", "maison_5", "chapelle",
                                          "fumoir", "sechoir_filets", "sechoir_poisson", "dune_a", "dune_b")]
         + [f"cote_derives/{n}" for n in ("barque", "ponton", "caisses", "tonneaux")],
    "2": [f"mobilier_ville/{n}" for n in ("puits_couvert", "poteau_indicateur", "banc_bois", "tonneaux_caisses",
                                          "charrette", "abreuvoir", "lanterne_bois")]
         + ["mobilier_services/foyer_forge", "mobilier_services/bac_trempe", "val_daube_champs/tas_de_bois",
            "cotes/ancre_12", "cotes/bouees_flotteurs", "cotes/bouee_cloche_15"],
}


def main():
    sys.stdout.reconfigure(encoding="utf-8", newline="")
    voulus = list(LOTS) if sys.argv[1:] == ["tous"] else sys.argv[1:]
    if not voulus or any(n not in LOTS for n in voulus):
        print(__doc__)
        return 2
    for n in voulus:
        print(f"== anm_{n}")
        lv.preparer(f"anm_{n}", LOTS[n])
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
