"""Lots des routes (préfixe rte_), au format de lots_village.py : mobilier de bord de route et ponts d'Atelier.

    python3 tools/carte/rte_lots.py 1 | 2 | tous

Après envoi d'un fichier : python tools/carte/lots_village.py noter <lot>_maillages|<lot> <numéro>, puis relancer le lot.
"""
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import lots_village as lv

LOTS = {
    "1": [f"mobilier_ville/{n}" for n in ("borne_pierre", "poteau_indicateur", "lanterne_bois", "abri_voyageur",
                                          "banc_bois", "tas_de_bois", "abreuvoir", "charrette", "tonneaux_caisses")]
         + ["meubles_villes/foyer_marmite", "aride/tente_toile_b"],
    "2": [f"ponts_route/{n}" for n in ("pont_arc_travee", "pont_arc_culee", "pont_couvert_travee",
                                       "pont_couvert_culee")],
}


def main():
    sys.stdout.reconfigure(encoding="utf-8", newline="")
    voulus = list(LOTS) if sys.argv[1:] == ["tous"] else sys.argv[1:]
    if not voulus or any(n not in LOTS for n in voulus):
        print(__doc__)
        return 2
    for n in voulus:
        print(f"== rte_{n}")
        lv.preparer(f"rte_{n}", LOTS[n])
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
