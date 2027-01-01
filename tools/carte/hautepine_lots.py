"""Lots de Hautépine, au format des derniers lots (lots_village.py). Un lot par appel : moins de 100 s chacun.

    python tools/carte/hautepine_lots.py 1          prépare hautepine_1 (1 à 7)
    python tools/carte/hautepine_lots.py arbres     grands arbres, vieux chêne et pins, en trois distances
    python tools/carte/hautepine_lots.py tous       les huit

Après envoi d'un fichier : python tools/carte/lots_village.py noter <lot>_maillages|<lot> <numéro>, puis relancer le lot.
"""
import json
import pathlib
import subprocess
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import importer_modeles as imp
import lots_vegetation as veg
import lots_village as lv

H = "hautepine/hautepine_"
LOTS = {
    "1": [H + n for n in ("maison_archer", "maison_pilotis", "maison_miel", "maison_double", "maison_charbonnier",
                          "fumoir")],
    "2": [H + n for n in ("maison_cordiere", "maison_tronc", "maison_bardeaux", "remise", "maison_bucheron")],
    "3": [H + n for n in ("maison_racines", "maison_tanneur", "maison_conteuse", "maison_veilleur", "maison_trois_toits")],
    "4": [f"hautepine/{n}" for n in ("auberge_hautepine", "halle_aux_bois", "clocher_brume", "fourreur_osvin",
                                     "hautepine_passerelle_escalier")],
    "5": [f"hautepine/{n}" for n in ("scierie_maelis", "pavillon_chasse", "forge_seve", "ecurie_brume")],
    "6": [f"hautepine/{n}" for n in ("poste_forestiers", "hospice_mousses", "maison_des_dix_lits",
                                     "tribune_grande_chasse", "porte_hautepine")],
    "7": [f"val_daube_champs/{n}" for n in ("tas_de_bois", "brouette_outils", "abreuvoir_pre", "parcelle_choux",
                                            "parcelle_sillons", "cloture_bois_16", "cloture_tressee")]
    + [f"val_daube_village/{n}" for n in ("banc_fete", "puits_village", "etal_fruits_village", "etal_soupe")]
    + ["val_daube_route/pont_midi"],
}
ARBRES = {"arbres_villes": ["hautepine_grand_arbre_a", "hautepine_grand_arbre_b", "hautepine_grand_arbre_c",
                            "vieux_chene_hautepine"],
          "coniferes": ["pin_sylvestre_droit"]}


def arbres():
    lot, fiches, manque = "hautepine_arbres", [], []
    for domaine, noms in ARBRES.items():
        tous = {x["nom"]: x for x in imp.manifeste(domaine)["modeles"]}
        for nom in noms:
            for niveau in range(3):
                cle, f = veg.fiche(domaine, tous[nom], niveau)
                fiches.append(f)
                if not f["id"]:
                    manque.append(cle)
    lv.SORTIE.mkdir(parents=True, exist_ok=True)
    imp.ecrire(lv.SORTIE / f"{lot}.json", json.dumps(fiches, ensure_ascii=False))
    if manque:
        p, poids = lv.fondre(lot, dict.fromkeys(manque))
        print(f"À ENVOYER D'ABORD : {p} ({poids / 2**20:.1f} Mo), puis : lots_village.py noter {lot}_maillages <numéro>, "
              "et relancer ce lot")
        return 1
    subprocess.run(["lune", "run", str(imp.RACINE / "tools/carte/ecrire_lot.luau"), str(lv.SORTIE / f"{lot}.json"),
                    str(lv.SORTIE / f"{lot}.rbxm")], check=True)
    print(f"{lot}.rbxm écrit : à envoyer, puis noter")
    return 0


def main():
    sys.stdout.reconfigure(encoding="utf-8", newline="")
    voulus = [*LOTS, "arbres"] if sys.argv[1:] == ["tous"] else sys.argv[1:]
    if not voulus:
        print(__doc__)
        return 2
    for n in voulus:
        print(f"== hautepine_{n}")
        arbres() if n == "arbres" else lv.preparer(f"hautepine_{n}", LOTS[n])
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
