"""Lots de Vigile-sur-Neige (préfixe vgl_), au format de lots_village.py : mobilier, forge, tente et arbres.
Les bâtiments et les mâts sont déjà dans nord_1 à nord_3 (villes/nord_habiller.py).

    python3 tools/carte/vigile_lots.py 1          prépare vgl_1 (1 à 3)
    python3 tools/carte/vigile_lots.py tous       les trois, l'un après l'autre

Après envoi d'un fichier : python tools/carte/lots_village.py noter <lot>_maillages|<lot> <numéro>, puis relancer le lot.
"""
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import lots_village as lv

LOTS = {
    "1": [f"mobilier_ville/{n}" for n in ("lanterne_bois", "banc_bois", "panneau_affichage", "abri_voyageur",
                                          "tas_de_bois", "tonneaux_caisses", "charrette", "etal_etoffes",
                                          "etal_poteries", "etal_fruits", "puits_couvert", "abreuvoir",
                                          "poteau_indicateur")] + ["meubles_villes/foyer_marmite"],
    "2": [f"mobilier_services/{n}" for n in ("enclume_forge", "foyer_forge", "etabli_artisan", "bac_trempe")]
         + ["aride/tente_toile_b"],
    "3": ["coniferes/sapin_neige_grand", "coniferes/sapin_neige_petit", "arbres_cote_givre/givre_grand",
          "arbres_cote_givre/givre_tordu", "arbres_cote_givre/givre_buisson"],
}


def main():
    sys.stdout.reconfigure(encoding="utf-8", newline="")
    voulus = list(LOTS) if sys.argv[1:] == ["tous"] else sys.argv[1:]
    if not voulus or any(n not in LOTS for n in voulus):
        print(__doc__)
        return 2
    for n in voulus:
        print(f"== vgl_{n}")
        lv.preparer(f"vgl_{n}", LOTS[n])
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
