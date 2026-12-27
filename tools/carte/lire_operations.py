"""Relève les envois faits par open_cloud_invoke dans les journaux de session de Claude Code et note les numéros.

    python tools/carte/lire_operations.py <domaine> <journal.jsonl>     GLB du domaine : nom affiché = nom du fichier

Évite de recopier à la main opérations et numéros. Seules les réponses terminées et approuvées sont notées.
"""
import json
import re
import sys

import importer_modeles as imp


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    domaine, journal = sys.argv[1:3]
    texte = open(journal, encoding="utf-8").read().replace("\\", "")
    faits = dict(re.findall(r'"assetId":"(\d+)","displayName":"([\w]+)"', texte))  # numéro -> nom
    lances = set(re.findall(r'"displayName":"([\w]+)"', texte))
    ids = {}
    for numero, nom in faits.items():
        ids[nom] = int(numero)  # le dernier lu l'emporte
    r = imp.registre()
    notes = []
    for m in imp.manifeste(domaine)["modeles"]:
        nom, cle = m["fichier"].removesuffix(".glb"), f"{domaine}/{m['fichier']}"
        if nom in ids and r["fichiers"].get(cle, {}).get("numero") != ids[nom]:
            r["fichiers"][cle] = {"sha256": imp.empreinte(imp.CARTE / cle), "numero": ids[nom]}
            notes.append(nom)
    imp.garder(r)
    print(len(notes), "notés :", ", ".join(notes))
    print("lancés sans réponse lue :", ", ".join(sorted(lances - set(ids))))


if __name__ == "__main__":
    main()
