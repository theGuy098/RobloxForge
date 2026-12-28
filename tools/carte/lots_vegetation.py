"""Lots de la végétation du continent, avec les outils de lots_village.py : GLB réunis de 20 Mo au plus et fiches
`art/export/envoi/pose/veg_*.{json,rbxm}`. Chaque modèle existe en trois niveaux : « nom », « nom_LOD1 », « nom_LOD2 ».

    python tools/carte/lots_vegetation.py          (re)prépare tous les lots ; relançable
    python tools/carte/lots_village.py noter veg_<x>_maillages <numéro>   après envoi, puis relancer ce script

Les arbres à troncs gardent les boîtes du manifeste (on ne traverse pas un tronc) ; le feuillage, les buissons et les
plantes se traversent. La découpe des feuilles vient des planches (textures), posées par
tools/studio/installer_vegetation_continent.luau. Seuls les modèles retenus sur planche sont ici.
"""
import json
import pathlib
import subprocess
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import importer_modeles as imp
import lots_village as lv

# Retenus après examen des planches (art/preview/carte). Écartés : palmiers, cyprès, contreforts, fromager, palétuvier,
# oliviers, tamaris (grandes feuilles ou masses pleines au loin), noisetier, houx, hortensia, fougères en massif,
# massif de jungle (grandes feuilles), nénuphars et iris (formes à facettes).
LOTS = {
    "veg_coniferes_a": ("coniferes", ["epicea_grand", "epicea_moyen", "epicea_elance", "sapin_grand", "sapin_jeune",
                                      "melese_dore"]),
    "veg_coniferes_b": ("coniferes", ["sapin_neige_grand", "sapin_neige_petit", "pin_sylvestre_droit",
                                      "pin_sylvestre_tordu", "cedre_grand", "cedre_jeune", "conifere_mort"]),
    "veg_cote_givre": ("arbres_cote_givre", ["pin_maritime_parasol", "pin_maritime_penche", "givre_grand",
                                             "givre_tordu", "givre_buisson"]),
    "veg_regions": ("arbres_regions", ["acacia_parasol", "acacia_bas", "bambous_geants", "bambous_petits",
                                       "arbre_marais_mousses", "arbre_brule", "souche_brulee", "arbre_corrompu"]),
    "veg_buissons": ("buissons_pre", ["buisson_rond_a", "buisson_rond_b", "buisson_haut", "ronces_mures", "genet",
                                      "rosier_eglantine", "buisson_sec_steppe", "epineux_desert",
                                      "buisson_corrompu"]),
    "veg_plantes": ("plantes_pre", ["herbe_haute", "herbe_seche", "graminees_epis", "trefles_pissenlits",
                                    "marguerites", "coquelicots_bleuets", "lavande_sauge", "roseaux",
                                    "fleurs_aube"]),
}
NIVEAUX = ["", "_LOD1", "_LOD2"]


def fiche(domaine, m, niveau):
    """Une fiche au format de ecrire_lot.luau. `niveau` 0 à 2 : proche, moyen, loin."""
    m = {"fichier": f"{m['nom']}.glb"} | m  # buissons et plantes : le manifeste ne nomme pas le fichier
    fichier = m["fichier"].replace(".glb", f"{NIVEAUX[niveau]}.glb")
    cle = f"{domaine}/{fichier}"
    sha = imp.empreinte(imp.CARTE / cle)
    connu = imp.registre()["fichiers"].get(cle, {})
    pieces, _ = imp.pieces_glb(imp.CARTE / cle)
    pieces = {k.split("__")[-1]: v for k, v in pieces.items()}
    mat = imp.matieres(domaine, m)
    # Le tronc n'arrête personne par sa maille : ses boîtes du manifeste le font, au niveau proche et moyen.
    boites = imp.boites(domaine, m) if niveau < 2 else []
    nom = m["nom"] + NIVEAUX[niveau]
    return cle, {
        "nom": nom, "id": connu["numero"] if connu.get("sha256") == sha else 0, "empreinte": sha[:12],
        "sol": m.get("enfoncement", 0), "triangles": sum(x["triangles"] for x in pieces.values()),
        "genre": "plante", "mobiles": [], "interieurs": [], "portes": [], "points": [],
        "pieces": [{"nom": k, "centre": x["centre"].tolist(), "taille": x["taille"].tolist(),
                    "couleur": list(mat[k][0]), "matiere": mat[k][1], "variante": "", "solidite": "libre",
                    "double": bool(m.get("double_face")), "transparence": -1} for k, x in sorted(pieces.items())],
        "boites": [{"cadre": lv.cadre(rot, c), "taille": [round(float(x), 3) for x in t], "rampe": False}
                   for c, t, rot, _ in boites]}


def preparer(lot, domaine, noms):
    tous = {x["nom"]: x for x in imp.manifeste(domaine)["modeles"]}
    fiches, manque = [], []
    for nom in noms:
        for niveau in range(len(NIVEAUX)):
            cle, f = fiche(domaine, tous[nom], niveau)
            fiches.append(f)
            if not f["id"]:
                manque.append(cle)
    lv.SORTIE.mkdir(parents=True, exist_ok=True)
    imp.ecrire(lv.SORTIE / f"{lot}.json", json.dumps(fiches, ensure_ascii=False))
    poids = 0
    if manque:
        _, poids = lv.fondre(lot, dict.fromkeys(manque))
    subprocess.run(["lune", "run", str(imp.RACINE / "tools/carte/ecrire_lot.luau"), str(lv.SORTIE / f"{lot}.json"),
                    str(lv.SORTIE / f"{lot}.rbxm")], check=True, capture_output=True)
    triangles = [sum(f["triangles"] for f in fiches[i::3]) for i in range(3)]
    print(f"{lot} : {len(noms)} modèles x 3, GLB à envoyer {poids / 2**20:.1f} Mo, rbxm "
          f"{(lv.SORTIE / f'{lot}.rbxm').stat().st_size // 1024} Ko, triangles proche/moyen/loin {triangles}")
    return poids <= imp.OCTETS_MAX


def main():
    sys.stdout.reconfigure(encoding="utf-8", newline="")
    bons = [preparer(lot, domaine, noms) for lot, (domaine, noms) in LOTS.items()]
    return 0 if all(bons) else 1


if __name__ == "__main__":
    raise SystemExit(main())
