"""Rend aux lots de la Côte les matières de leur manifeste (`textures`, que l'importeur ne lit pas pour ce domaine).

    python tools/carte/lots_village.py preparer cote_1 cote_port/...      (puis envoi et note des maillages, puis de nouveau)
    python tools/carte/villes/cote_habiller.py cote_1 [cote_2 ...]        -> réécrit <lot>.json et <lot>.rbxm
"""
import json
import pathlib
import subprocess
import sys

RACINE = pathlib.Path(__file__).resolve().parents[3]
sys.path.insert(0, str(RACINE / "tools/carte"))
import importer_modeles as imp  # noqa: E402

ENVOI = RACINE / "art/export/envoi/pose"
# pièce : (matière de base, variante installée dans MaterialService)
HABITS = {
    "Wall": ("Plaster", "RF_platre"), "Stone": ("Limestone", "RF_pierre_taille"), "Roof": ("Slate", "RF_pierre_lisse"),
    "Wood": ("Wood", "RF_bois"), "WoodB": ("Wood", "RF_bois"), "Trim": ("Metal", "RF_metal_martele"), "Accent": ("Metal", "RF_cuivre"),
    "Rope": ("Fabric", ""), "Sail": ("Fabric", ""), "Moss": ("Grass", ""), "Glow": ("Neon", ""), "Glass": ("Glass", ""),
    "Sand": ("Sand", ""),
}
# Volets et enseignes peints des maisons : le cuivre y serait faux une fois teintés.
PEINTS = {"Accent": ("Wood", "RF_bois")}
DOMAINES = {"cote_port", "cote_derives", "mareval_ville", "navires", "ouvrages", "mobilier_ville"}
TELS_QUELS = {"navires", "ouvrages", "mobilier_ville"}  # leur manifeste donne déjà matières et textures


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    ou = {m["nom"]: d for d in DOMAINES for m in imp.manifeste(d)["modeles"]}
    for lot in sys.argv[1:]:
        p = ENVOI / f"{lot}.json"
        fiches = json.loads(p.read_text(encoding="utf-8"))
        for f in fiches:
            if f["nom"] not in ou:
                continue
            for q in f["pieces"]:
                table = {} if ou[f["nom"]] in TELS_QUELS else HABITS | (PEINTS if f["nom"].startswith("mareval_maison") or ou[f["nom"]] == "cote_derives" else {})
                if q["nom"] in table:
                    q["matiere"], q["variante"] = table[q["nom"]]
                # Cordes, voiles, mousse : trop minces pour arrêter quelqu'un, et la collision d'un filet coûte cher.
                if q["nom"] in ("Rope", "Sail", "Moss", "Glow", "Corde", "Voile", "Fer") and q["solidite"] == "maillage":
                    q["solidite"] = "libre"
        for f in fiches:  # collisions entières au manifeste : les maillages restent libres (rampe sur les marches, ponts)
            if ou.get(f["nom"]) in ("navires", "ouvrages") and f["boites"]:
                for q in f["pieces"]:
                    if q["solidite"] == "maillage":
                        q["solidite"] = "libre"
        sans = [f["nom"] for f in fiches if not f["id"]]
        imp.ecrire(p, json.dumps(fiches, ensure_ascii=False))
        if sans:
            print(lot, ": maillages pas encore en ligne :", ", ".join(sans))
            continue
        subprocess.run(["lune", "run", str(RACINE / "tools/carte/ecrire_lot.luau"), str(p), str(p.with_suffix(".rbxm"))], check=True)


if __name__ == "__main__":
    main()
