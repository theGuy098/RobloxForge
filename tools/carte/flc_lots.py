"""Lots de Feuillancre (flc_1, flc_2, ...) au format de lots_village.py. Les consoles des arbres porteurs sont décrites
comme pièces « mobiles » dans le manifeste (sans axe : lots_village les refuse) : on en fait ici des modèles à part, que
la pose monte à la hauteur de chaque plancher.

    python3 tools/carte/flc_lots.py 1 2     prépare flc_1 et flc_2 (un lot par appel de moins de 100 s au besoin)
    python3 tools/carte/flc_lots.py tous

Après envoi d'un fichier : python tools/carte/lots_village.py noter flc_N_maillages|flc_N <numéro>, puis relancer le lot.
"""
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import importer_modeles as imp
import lots_village as lv

D = "feuillancre"
M = "feuillancre_maison_"
LOTS = {
    "1": [M + n for n in ("nid", "goutte", "bambou", "racine")],
    "2": [M + n for n in ("feuille", "etages", "soie", "teinturier")],
    "3": [M + n for n in ("cosse", "double", "cordier", "ruche")],
    "4": [M + "serre", M + "champignon", "feuillancre_appentis", "feuillancre_appentis_cordes",
          "feuillancre_appentis_paniers"],
    "5": ["arbre_pilier_a", "arbre_pilier_b", "arbre_pilier_c", "arbre_pilier_a_consoles", "arbre_pilier_b_consoles",
          "arbre_pilier_c_consoles", "feuillancre_passerelle_18", "feuillancre_passerelle_6"],
    "6": ["auberge_feuillancre", "halle_aux_encres", "atelier_ombeline", "maison_des_baumes"],
    "7": ["guet_de_la_tige", "maison_etreinte", "tribune_floraison", "ecurie_des_racines", "forge_du_sol"],
    "8": ["fleur_mere"],
}


def preparer_manifeste():
    """Retire les « mobiles » des manifestes lus en mémoire et ajoute les consoles comme modèles. Aucun fichier changé."""
    liste = imp.manifeste(D)["modeles"]
    connus = {m["nom"] for m in liste}
    for m in list(liste):
        for q in m.pop("mobiles", []):
            nom = pathlib.Path(q["fichier"]).stem
            if nom.endswith("_consoles") and nom not in connus:
                connus.add(nom)
                liste.append({"nom": nom, "fichier": q["fichier"], "triangles": {"total": q.get("triangles", 0)},
                              **{k: q[k] for k in ("couleurs_defaut", "matieres", "textures") if k in q}})


def main():
    sys.stdout.reconfigure(encoding="utf-8", newline="")
    voulus = list(LOTS) if sys.argv[1:] == ["tous"] else sys.argv[1:]
    if not voulus:
        print(__doc__)
        return 2
    preparer_manifeste()
    for n in voulus:
        print(f"== flc_{n}")
        lv.preparer(f"flc_{n}", [f"{D}/{x}" for x in LOTS[n]])
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
