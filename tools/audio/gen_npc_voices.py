#!/usr/bin/env python3
"""Génère src/shared/data/NpcVoices.lua à partir des voix générées.

Entrées : art/audio/voix/manifest*.json (fichier -> texte, voix, catégorie) et, facultatif,
art/audio/voix/assets.json (fichier -> identifiant d'asset Roblox, rempli après l'envoi des
audios avec tools/assets/upload.py). Sans identifiant, la ligne reste muette en jeu.
"""
import glob
import json
import os
import sys

RACINE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
VOIX = os.path.join(RACINE, "art", "audio", "voix")
SORTIE = os.path.join(RACINE, "src", "shared", "data", "NpcVoices.lua")


def charger() -> dict:
    manifeste: dict = {}
    for chemin in sorted(glob.glob(os.path.join(VOIX, "manifest*.json"))):
        with open(chemin, encoding="utf-8") as f:
            manifeste.update(json.load(f))
    return manifeste


def lua(texte: str) -> str:
    return '"' + texte.replace("\\", "\\\\").replace('"', '\\"') + '"'


def main() -> int:
    manifeste = charger()
    assets: dict = {}
    chemin_assets = os.path.join(VOIX, "assets.json")
    if os.path.exists(chemin_assets):
        with open(chemin_assets, encoding="utf-8") as f:
            assets = json.load(f)
    # Répliques regroupées en planches : fichier -> {pack, start, length} ; identifiant de la planche dans voix_packs/asset_ids.json.
    packs: dict = {}
    ids_planches: dict = {}
    dossier_packs = os.path.join(RACINE, "art", "audio", "voix_packs")
    if os.path.exists(os.path.join(dossier_packs, "packs.json")):
        with open(os.path.join(dossier_packs, "packs.json"), encoding="utf-8") as f:
            packs = json.load(f)
    if os.path.exists(os.path.join(dossier_packs, "asset_ids.json")):
        with open(os.path.join(dossier_packs, "asset_ids.json"), encoding="utf-8") as f:
            ids_planches = json.load(f)
    for fichier, info in packs.items():
        if fichier not in assets and ids_planches.get(info["pack"] + ".mp3") or ids_planches.get(info["pack"]):
            assets[fichier] = ids_planches.get(info["pack"] + ".mp3") or ids_planches.get(info["pack"])
    dedies = set(json.load(open(chemin_assets, encoding="utf-8"))) if os.path.exists(chemin_assets) else set()
    # archetype -> voix -> catégorie -> lignes
    arbre: dict = {}
    for fichier, info in sorted(manifeste.items()):
        if not os.path.exists(os.path.join(VOIX, fichier)):
            continue
        archetype = fichier.split("/")[0]
        arbre.setdefault(archetype, {}).setdefault(info["voice"], {}).setdefault(
            info["category"], []
        ).append((fichier, info["text"], assets.get(fichier, ""), packs.get(fichier)))
    sortie = [
        "--!strict",
        "-- GÉNÉRÉ par tools/audio/gen_npc_voices.py : ne pas modifier à la main.",
        "-- Répliques parlées des PNJ (anglais ; accent ou mots français pour les PNJ d'origine française).",
        "-- Chaque ligne : fichier source, texte, identifiant d'asset Roblox (vide tant que l'audio n'est pas envoyé).",
        "",
        "export type Line = { file: string, text: string, asset: string, start: number?, length: number? }",
        "export type Voice = { name: string, lines: { [string]: { Line } } }",
        "",
        "local NpcVoices: { [string]: { Voice } } = {",
    ]
    total = 0
    for archetype, voix in sorted(arbre.items()):
        sortie.append(f"\t{archetype} = {{")
        for nom, cats in sorted(voix.items()):
            sortie.append(f"\t\t{{ name = {lua(nom)}, lines = {{")
            for cat, lignes in sorted(cats.items()):
                sortie.append(f"\t\t\t{cat} = {{")
                for fichier, texte, asset, planche in lignes:
                    total += 1
                    extra = ""
                    if planche and fichier not in dedies:
                        extra = f", start = {planche['start']}, length = {planche['length']}"
                    sortie.append(
                        f"\t\t\t\t{{ file = {lua(fichier)}, text = {lua(texte)}, asset = {lua(str(asset))}{extra} }},"
                    )
                sortie.append("\t\t\t},")
            sortie.append("\t\t} },")
        sortie.append("\t},")
    sortie += ["}", "", "return NpcVoices", ""]
    with open(SORTIE, "w", encoding="utf-8") as f:
        f.write("\n".join(sortie))
    print(f"{total} lignes, {len(arbre)} archétypes -> {os.path.relpath(SORTIE, RACINE)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
