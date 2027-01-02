"""Prépare les huit lots de Cantelame (tools/carte/lots_village.py), ou un seul : python3 tools/carte/cantelame_lots.py [cnt_3]

Les vantaux de Cantelame n'ont pas de couleurs dans leur manifeste : ils prennent celles de leur bâtiment (même nom de
pièce), ce que lots_village.py ne sait pas faire seul. Après « noter <lot>_maillages <numéro> », relancer le même lot.
"""
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import importer_modeles as imp
import lots_village as lv

MAISONS = "cantelame/cantelame_maison_"
LOTS = {
    "cnt_1": [MAISONS + n for n in ("cour", "double", "terrasse", "moucharabieh", "marchand", "arcade")],
    "cnt_2": [MAISONS + n for n in ("tour", "verrier", "graveur", "angle", "badgir", "colombier")],
    "cnt_3": [MAISONS + "porteur", MAISONS + "ecrasee", "cantelame/cantelame_echoppe", "cantelame/forge_cantelame",
              "cantelame/maison_des_ombres", "cantelame/maison_de_la_huitieme_heure"],
    "cnt_4": ["cantelame/tour_de_midi", "cantelame/atelier_mina", "cantelame/comptoir_de_l_eau"],
    "cnt_5": ["cantelame/caravanserail_cantelame", "cantelame/souk_des_lentilles", "cantelame/parc_des_dromadaires"],
    "cnt_6": ["cantelame/citerne_aux_marches", "cantelame/porte_du_pont", "cantelame/porte_des_dunes"],
    "cnt_7": ["mobilier/rempart_droit", "mobilier/rempart_tour"] + ["mobilier_ville/" + n for n in (
        "lampadaire_pierre_fer", "puits_couvert", "fontaine_vasques", "etal_etoffes", "etal_poteries", "etal_fruits",
        "banc_pierre", "panneau_affichage", "abreuvoir")],
    "cnt_8": ["steppe_desert/palmier_" + n for n in ("bouquet", "droit", "mort", "penche")]
             + ["aride/cactus_candelabre", "aride/cactus_raquettes"],
}

matieres_de_base = imp.matieres


def matieres(domaine, m):
    if domaine == "cantelame" and m.get("type") == "vantail" and "couleurs_defaut" not in m:
        tous = {x["nom"]: x for x in imp.manifeste(domaine)["modeles"]}
        parent = matieres_de_base(domaine, tous[m["nom"].rsplit("_porte", 1)[0]])
        pieces = imp.pieces_glb(imp.CARTE / domaine / m["fichier"])[0]
        return {k: parent.get(k, ((150, 110, 74), "Wood", None)) for k in pieces}
    return matieres_de_base(domaine, m)


imp.matieres = matieres

if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8", newline="")
    for lot in sys.argv[1:] or LOTS:
        print(f"== {lot}", flush=True)
        lv.preparer(lot, LOTS[lot])
