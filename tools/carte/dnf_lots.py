"""Lots de Dernier-Feu (préfixe dnf_), au format de lots_village.py. Un lot par appel.

    python3 tools/carte/dnf_lots.py 1          prépare dnf_1 (1 à 8)
    python3 tools/carte/dnf_lots.py tous       les huit, l'un après l'autre

Après envoi d'un fichier : python tools/carte/lots_village.py noter <lot>_maillages|<lot> <numéro>, puis relancer le lot.
"""
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import importer_modeles as imp
import lots_village as lv

_solidite = lv.solidite


def solidite(domaine, m, voisines, ouvert):
    """Les boîtes d'Atelier sont la collision voulue des abris (marche simulée par leur auteur) : pas de collision de
    maillage en plus, qui boucherait les entrées sous les toiles."""
    etat, neuves, notes = _solidite(domaine, m, voisines, ouvert)
    if domaine == "dernier_feu" and imp.boites(domaine, m):
        etat = {k: "libre" if v == "libre" else "boites" for k, v in etat.items()}
    return etat, neuves, notes


lv.solidite = solidite

D, G = "dernier_feu/dernier_feu_", "ruines_bataille/"
LOTS = {
    "1": [D + n for n in ("tente_de_tarn", "marmite_commune", "etal_des_reliques")],
    "2": [D + n for n in ("tente_des_blesses", "piquet_des_montures", "tour_de_guet", "forge_bachee")],
    "3": [D + n for n in ("tente_rapiecee", "abri_bouclier", "hutte_ossements", "abri_chariot")],
    "4": [D + n for n in ("yourte_grise", "hutte_dalles", "tente_longue", "abri_lances")],
    "5": [D + "foyer_commun", D + "enclos_sans_poids", "mobilier/brasero"],
    "6": [G + n for n in ("palissade_droite", "palissade_brisee", "epee_geante_droite", "crane_titan_penche")],
    "7": [G + n for n in ("banniere_double_dechiree", "bouclier_geant_rond", "chariot_renverse", "cairn_tombe_epee",
                          "lance_geante")],
    "8": [f"terres_corrompues/arbre_tordu_{k}" for k in "abc"] + ["rochers/rocher_moyen_b"],
}


def main():
    sys.stdout.reconfigure(encoding="utf-8", newline="")
    voulus = list(LOTS) if sys.argv[1:] == ["tous"] else sys.argv[1:]
    if not voulus or any(n not in LOTS for n in voulus):
        print(__doc__)
        return 2
    for n in voulus:
        print(f"== dnf_{n}")
        lv.preparer(f"dnf_{n}", LOTS[n])
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
