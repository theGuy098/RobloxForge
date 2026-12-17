#!/usr/bin/env python3
"""Génère src/shared/data/ArmorModelIds.lua à partir de art/armor/model_ids.json.

Le JSON associe chaque identifiant de pièce à son asset Roblox (« rbxassetid://<n> ») ; le module Lua
ne garde que le numéro, sous forme de nombre. Chaque clé doit suivre le format des pièces de
src/shared/data/ArmorData.lua : armure_<matière>_<emplacement>_<NN>, NN de 01 à 12.

Usage : python3 tools/armor/gen_model_ids.py
"""
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
ENTREE = ROOT / "art" / "armor" / "model_ids.json"
SORTIE = ROOT / "src" / "shared" / "data" / "ArmorModelIds.lua"

# Identique à ArmorData.materials, ArmorData.slots et aux 12 thèmes (index 01 à 12).
ID_PIECE = re.compile(r"armure_(tissu|cuir|plaque)_(casque|plastron|bottes)_(0[1-9]|1[0-2])")
ID_ROBLOX = re.compile(r"rbxassetid://([0-9]{1,16})")
# Au-delà de 2^53, un nombre Lua perd sa précision : on refuse.
LIMITE = 2**53


def verifier(donnees):
    """Renvoie la liste des erreurs trouvées dans le JSON (vide si tout est correct)."""
    if not isinstance(donnees, dict):
        return ["le JSON doit être un objet {identifiant: rbxassetid}"]
    erreurs = []
    for cle, valeur in donnees.items():
        if not ID_PIECE.fullmatch(cle):
            erreurs.append(f"identifiant de pièce inattendu : {cle}")
        correspondance = ID_ROBLOX.fullmatch(valeur) if isinstance(valeur, str) else None
        if correspondance is None:
            erreurs.append(f"valeur non « rbxassetid://<n> » pour {cle} : {valeur!r}")
        elif int(correspondance.group(1)) >= LIMITE:
            erreurs.append(f"numéro d'asset trop grand pour {cle} : {valeur}")
    return erreurs


def generer(donnees):
    """Texte du module ArmorModelIds.lua, clés triées."""
    lignes = [
        "--!strict",
        "-- GÉNÉRÉ par tools/armor/gen_model_ids.py : ne pas modifier à la main.",
        "-- Identifiants numériques des maillages d'armure uploadés, par identifiant de pièce.",
        "-- Source : art/armor/model_ids.json. Lu par ArmorModelLoader (serveur : ArmorModelService).",
        "",
        "local ArmorModelIds: { [string]: number } = {",
    ]
    for cle in sorted(donnees):
        numero = ID_ROBLOX.fullmatch(donnees[cle]).group(1)
        lignes.append(f'\t["{cle}"] = {int(numero)},')
    lignes += ["}", "", "return ArmorModelIds", ""]
    return "\n".join(lignes)


def main():
    donnees = json.loads(ENTREE.read_text(encoding="utf-8"))
    erreurs = verifier(donnees)
    if erreurs:
        for erreur in erreurs:
            print("ERREUR :", erreur, file=sys.stderr)
        return 1
    SORTIE.write_text(generer(donnees), encoding="utf-8")
    print(f"{len(donnees)} identifiants écrits dans {SORTIE.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
