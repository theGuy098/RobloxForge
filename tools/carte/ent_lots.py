"""Lots des entrées de donjon (ent_1, ent_2, ...) au format de lots_village.py.

    python3 tools/carte/ent_lots.py 1 2     prépare ent_1 et ent_2
    python3 tools/carte/ent_lots.py tous

Après envoi d'un fichier : python tools/carte/lots_village.py noter ent_N_maillages|ent_N <numéro>, puis relancer le lot.
Tous se fabriquent dans la même bibliothèque : bib = "ModelesEntrees".
"""
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import lots_village as lv

LOTS = {
    "1": ["tropical/portail_racines", "tropical/arche_temple", "tropical/colonnes_ruinees", "rochers/falaise_arche_b",
          "rochers/menhir_grave", "ruines_champs/arche_brisee", "ruines_champs/mur_eboule",
          "brechemoulin/maison_ancien_moulin"],
    "2": ["ruines_bataille/cote_titan_arc", "terres_corrompues/arbre_tordu_c", "terres_corrompues/monolithe_runique",
          "aride/ruine_arche_sable", "aride/obelisque_balise", "glace_cristaux/arche_glace_a",
          "glace_cristaux/arche_glace_b"],
    "3": ["volcan/forge_naturelle", "volcan/fumerolle_cheminee", "volcan/basalte_colonnes_a",
          "ruines_bataille/porte_col_ruinee"],
    "4": ["reperes_a/Repere_PharBrisants", "reperes_a/Repere_KourganeKhan"],
    "5": ["reperes_a/Repere_SphingeSable", "reperes_b/temple_colosse"],
}

if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8", newline="")
    voulus = list(LOTS) if sys.argv[1:] == ["tous"] else sys.argv[1:]
    if not voulus:
        print(__doc__)
    for n in voulus:
        print(f"== ent_{n}")
        lv.preparer("ent_" + n, LOTS[n])
