"""Lots de Brasillon (préfixe brs_), au format de lots_village.py, avec la traduction du manifeste de braise_lots.py.

    python3 tools/carte/brs_lots.py 1          prépare brs_1 (1 à 6)
    python3 tools/carte/brs_lots.py tous       les six, l'un après l'autre

Après envoi d'un fichier : python tools/carte/lots_village.py noter <lot>_maillages|<lot> <numéro>, puis relancer le lot.
"""
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import brasillon_ville as bv  # boîtes hautes et manifeste traduit, comme au contrôle

bl, lv = bv.bl, bv.bl.lv
B = f"{bl.DOMAINE}/brasillon_"
LOTS = {
    "1": [B + f"maison_{n}" for n in ("canal", "forgeron", "haute", "jumelle", "orgue", "tablee")],
    "2": [B + n for n in ("forge_kolven", "bains", "halle_enclumes")],
    "3": [f"{bl.DOMAINE}/{n}" for n in ("canal_droit", "canal_virage", "canal_croix", "canal_tete", "pont_basalte",
                                         "pont_grille")],
    "4": [f"{bl.DOMAINE}/{n}" for n in ("muraille_cendre_a", "muraille_cendre_b", "muraille_cendre_c", "wagonnet_vide",
                                         "wagonnet_plein")],
    "5": [f"volcan/{n}" for n in bv.DECOR_VOLCAN],
    "6": ["arbres_regions/arbre_brule", "arbres_regions/souche_brulee"]
    + [f"mobilier/{n}" for n in ("lampadaire_fer", "brasero", "banc_pierre", "tonneaux_pile", "caisses_pile")],
}


def main():
    sys.stdout.reconfigure(encoding="utf-8", newline="")
    voulus = list(LOTS) if sys.argv[1:] == ["tous"] else sys.argv[1:]
    if not voulus or any(n not in LOTS for n in voulus):
        print(__doc__)
        return 2
    for m in bl.manifeste(bl.DOMAINE)["modeles"]:
        if m.get("visitable") and m["nom"].startswith("brasillon_"):
            m["collisions"] += bv.hautes(m)
    for n in voulus:
        print(f"== brs_{n}")
        lv.preparer(f"brs_{n}", LOTS[n])
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
