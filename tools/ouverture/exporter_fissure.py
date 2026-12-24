"""Tracé du ciel fendu : docs/refonte/donnees/carte_orrevane.json (clé `fissure`) -> src/shared/data/CielFenduTrace.lua.

Usage : python tools/ouverture/exporter_fissure.py
Le fichier produit part chez le joueur : ni région, ni chapitre, ni destination n'y sont écrits. Les branches portent
un numéro (ordre du JSON) ; le serveur seul sait à quoi il correspond (server/services/CielFenduService.lua).
"""
import json
from pathlib import Path

RACINE = Path(__file__).resolve().parents[2]


def points(liste):
    return ";".join(f"{x},{z}" for x, z in liste)


def main():
    source = RACINE / "docs/refonte/donnees/carte_orrevane.json"
    f = json.loads(source.read_text(encoding="utf-8"))["fissure"]
    lignes = [
        "--!strict",
        "-- GÉNÉRÉ par tools/ouverture/exporter_fissure.py : ne pas éditer à la main.",
        "-- Tracé du ciel fendu, vu d'en haut : « x,z;x,z... » en studs, à l'altitude `altitude`.",
        "",
        "local CielFenduTrace = {",
        f"\taltitude = {f['altitude']},",
        f'\ttronc = "{points(f["tronc"])}",',
        "\tbranches = {",
        *(f'\t\t"{points(b["points"])}",' for b in f["branches"]),
        "\t} :: { string },",
        "}",
        "",
        "return CielFenduTrace",
        "",
    ]
    cible = RACINE / "src/shared/data/CielFenduTrace.lua"
    cible.write_text("\n".join(lignes), encoding="utf-8", newline="")
    print(f"{cible} : tronc {len(f['tronc'])} points, {len(f['branches'])} branches")


if __name__ == "__main__":
    main()
