"""Prépare les lots de Cruxmont (tools/carte/lots_village.py), ou un seul : python3 tools/carte/cruxmont_lots.py [crx_3]

Après « noter <lot>_maillages <numéro> », relancer le même lot pour écrire son .rbxm.
"""
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import lots_village as lv

CRUX = "braise_cruxmont/"
LOTS = {
    "crx_1": [CRUX + "cruxmont_maison_" + n for n in ("double", "wagons", "echelles", "chevalement", "encastree")],
    "crx_2": [CRUX + n for n in ("cruxmont_bouche_mine", "cruxmont_fonderie_oda")],
    "crx_3": [CRUX + n for n in ("brasillon_halle_enclumes", "brasillon_maison_tablee")],
    "crx_4": [CRUX + n for n in ("brasillon_bains", "brasillon_maison_haute")],
    "crx_5": [CRUX + n for n in ("cruxmont_ascenseur_tour", "cruxmont_ascenseur_cabine", "cruxmont_ascenseur_contrepoids",
                                 "rail_droit", "wagonnet_vide", "wagonnet_plein")]
             + ["rochers_regions/falaise_granit", "rochers_regions/falaise_granit_b"],
    "crx_6": ["mobilier_ville/" + n for n in (
        "lampadaire_pierre_fer", "puits_couvert", "etal_poteries", "etal_fruits", "banc_pierre", "panneau_affichage",
        "abreuvoir", "charrette", "tonneaux_caisses", "tas_de_bois")]
        + ["coniferes/" + n for n in ("pin_sylvestre_droit", "pin_sylvestre_tordu", "cedre_jeune", "conifere_mort")],
}

if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8", newline="")
    for lot in sys.argv[1:] or LOTS:
        print(f"== {lot}", flush=True)
        lv.preparer(lot, LOTS[lot])
