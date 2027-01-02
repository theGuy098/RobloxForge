"""Lots de Selvent (préfixe slv_), au format de lots_village.py. Un lot par appel.

    python3 tools/carte/selvent_lots.py 1          prépare slv_1 (1 à 8)
    python3 tools/carte/selvent_lots.py tous       les huit, l'un après l'autre

Après envoi d'un fichier : python tools/carte/lots_village.py noter <lot>_maillages|<lot> <numéro>, puis relancer le lot.
"""
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import importer_modeles as imp
import lots_village as lv

_solidite = lv.solidite


def solidite(domaine, m, voisines, ouvert):
    """Les boîtes d'Atelier sont la collision voulue des tentes (marche simulée, docs/chantiers/selvent.md) : pas de
    collision de maillage en plus, qui boucherait les portes de feutre. Les rubans du mât se traversent."""
    etat, neuves, notes = _solidite(domaine, m, voisines, ouvert)
    if "_rubans_" in m["nom"]:
        etat = dict.fromkeys(etat, "libre")
    elif domaine == "selvent" and imp.boites(domaine, m):
        etat = {k: "libre" if v == "libre" else "boites" for k, v in etat.items()}
    return etat, neuves, notes


lv.solidite = solidite

S = "selvent/selvent_"
LOTS = {
    "1": [S + n for n in ("yourte_famille", "yourte_aieule", "yourte_chef")],
    "2": [S + n for n in ("yourte_double", "tente_noire", "chariot_maison", "chariot_yourte", "enclos_clan")],
    "3": [f"selvent/{n}" for n in ("yourte_du_serment", "auberge_des_essieux", "forge_de_la_khane", "haras_bairek")],
    "4": [f"selvent/{n}" for n in ("marche_sous_la_voile", "puits_a_sec", "tour_de_guet_pliante", "chariot_cousu",
                                   "tente_des_contes", "yourte_blanche")],
    "5": [S + n for n in ("yourte_auvent", "sellier", "feutrier", "tente_perches", "tente_longue", "yourte_guerrier",
                          "sechoir_viande")],
    "6": ["aride/yourte_nomade_b", "aride/tente_toile_b", "ouvrages/brise_vent_gauche", "ouvrages/brise_vent_milieu",
          "ouvrages/brise_vent_droit", "ouvrages/cale_de_yourte", "mobilier_ville/lanterne_bois",
          "meubles_villes/foyer_marmite"],
    "7": [f"reperes_villes/{n}" for n in ("mat_des_rubans", "mat_des_rubans_pied", "mat_des_rubans_rubans_bas",
                                          "mat_des_rubans_rubans_haut")],
    "8": ["arbres_a/Arbre_saule_tetard_02", "steppe_desert/acacia_parasol_a", "steppe_desert/acacia_parasol_d"],
}


def main():
    sys.stdout.reconfigure(encoding="utf-8", newline="")
    voulus = list(LOTS) if sys.argv[1:] == ["tous"] else sys.argv[1:]
    if not voulus or any(n not in LOTS for n in voulus):
        print(__doc__)
        return 2
    for n in voulus:
        print(f"== slv_{n}")
        lv.preparer(f"slv_{n}", LOTS[n])
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
