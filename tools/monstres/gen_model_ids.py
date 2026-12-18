#!/usr/bin/env python3
"""Génère src/shared/data/MonsterModelIds.lua à partir des exports de monstres.

Entrées :
- art/export/monstres_model_ids.json : zone -> « rbxassetid://<n> » (un GLB par zone, envoyé sur Roblox) ;
- art/export/monstres.json : manifeste des 297 monstres (clé « Monstre_<id> », champs « file » et « region ») ;
- art/export/monstres/<zone>.glb : en-tête JSON de chaque GLB, lu pour vérifier les noms de nœuds réels.

Sortie : une entrée par zone, avec le numéro d'asset et les nœuds « Monstre_<id> » que le GLB contient.
Les pièces d'un monstre (« Monstre_<id>_corps », « …_detail », etc.) ne sont pas listées : seul le nœud
racine de chaque monstre sert à le retrouver dans le modèle chargé.

Le script s'arrête sans rien écrire si une incohérence bloque la génération (asset mal formé, monstre du
manifeste absent de son GLB, zone sans GLB). Un nœud « Monstre_ » du GLB absent du manifeste n'arrête pas
la génération : il est signalé en avertissement.

Usage : python3 tools/monstres/gen_model_ids.py
"""
import json
import pathlib
import re
import struct
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
ENTREE_ASSETS = ROOT / "art" / "export" / "monstres_model_ids.json"
ENTREE_MANIFESTE = ROOT / "art" / "export" / "monstres.json"
DOSSIER_GLB = ROOT / "art" / "export"
SORTIE = ROOT / "src" / "shared" / "data" / "MonsterModelIds.lua"

PREFIXE = "Monstre_"
# Identifiant de zone : nom de région tel que dans Bestiary.lua (« rives », « champs_de_sel »…).
ID_ZONE = re.compile(r"[a-z][a-z_]*")
# Nom de nœud racine : Monstre_ suivi d'un identifiant en minuscules, sans chiffre ni espace.
ID_NOEUD = re.compile(r"Monstre_[a-z][a-z_]*")
ID_ROBLOX = re.compile(r"rbxassetid://([0-9]{1,16})")
# Au-delà de 2^53, un nombre Lua perd sa précision : on refuse.
LIMITE = 2**53
MAGIC_GLB = b"glTF"
CHUNK_JSON = 0x4E4F534A


def noeuds_du_glb(chemin):
    """Noms des nœuds (« nodes[].name ») lus dans l'en-tête JSON d'un GLB 2.0."""
    octets = chemin.read_bytes()
    if len(octets) < 20 or octets[:4] != MAGIC_GLB:
        raise ValueError("fichier GLB invalide")
    version, _longueur = struct.unpack("<II", octets[4:12])
    if version != 2:
        raise ValueError(f"version GLB {version} non prise en charge")
    longueur_json, type_chunk = struct.unpack("<II", octets[12:20])
    if type_chunk != CHUNK_JSON:
        raise ValueError("le premier chunk n'est pas le JSON")
    entete = json.loads(octets[20:20 + longueur_json].decode("utf-8"))
    return [noeud.get("name", "") for noeud in entete.get("nodes", [])]


def contenu_des_zones(assets, manifeste):
    """Pour chaque zone : (assetId, liste triée des nœuds racines), plus la liste des erreurs et avertissements."""
    erreurs, avertissements = [], []
    contenu = {}
    for zone in sorted(assets):
        if not ID_ZONE.fullmatch(zone):
            erreurs.append(f"nom de zone inattendu : {zone}")
            continue
        correspondance = ID_ROBLOX.fullmatch(assets[zone]) if isinstance(assets[zone], str) else None
        if correspondance is None:
            erreurs.append(f"asset non « rbxassetid://<n> » pour {zone} : {assets[zone]!r}")
            continue
        numero = int(correspondance.group(1))
        if numero <= 0 or numero >= LIMITE:
            erreurs.append(f"numéro d'asset hors limites pour {zone} : {numero}")
            continue

        fichier_glb = DOSSIER_GLB / "monstres" / f"{zone}.glb"
        if not fichier_glb.is_file():
            erreurs.append(f"GLB absent pour {zone} : {fichier_glb.relative_to(ROOT)}")
            continue
        try:
            noeuds = noeuds_du_glb(fichier_glb)
        except (ValueError, json.JSONDecodeError) as exc:
            erreurs.append(f"GLB illisible pour {zone} : {exc}")
            continue

        attendus = sorted(
            cle for cle, valeur in manifeste.items()
            if valeur.get("file") == f"monstres/{zone}.glb"
        )
        for cle in attendus:
            if not ID_NOEUD.fullmatch(cle):
                erreurs.append(f"nom de monstre inattendu dans le manifeste : {cle}")
            if cle not in noeuds:
                erreurs.append(f"« {cle} » du manifeste absent du GLB {zone}")
            if manifeste[cle].get("region") != zone:
                erreurs.append(f"« {cle} » déclaré dans la région {manifeste[cle].get('region')}, pas {zone}")

        # Nœuds « Monstre_… » qui ne sont ni une racine du manifeste ni une de ses pièces (« <racine>_<rôle> »).
        racines = set(attendus)
        for nom in noeuds:
            if not nom.startswith(PREFIXE):
                continue
            if nom in racines or any(nom.startswith(racine + "_") for racine in racines):
                continue
            avertissements.append(f"nœud « {nom} » du GLB {zone} absent du manifeste")

        contenu[zone] = (numero, attendus)
    return contenu, erreurs, avertissements


def generer(contenu):
    """Texte du module MonsterModelIds.lua, zones triées."""
    lignes = [
        "--!strict",
        "-- GÉNÉRÉ par tools/monstres/gen_model_ids.py : ne pas modifier à la main.",
        "-- Un GLB par zone de monstres : numéro d'asset Roblox et nœuds « Monstre_<id> » qu'il contient.",
        "-- Sources : art/export/monstres_model_ids.json (assets) et art/export/monstres.json (contenu).",
        "-- Lu par MonsterModelLoader (serveur : MonsterModelService).",
        "",
        "local MonsterModelIds: { [string]: { assetId: number, monsters: { string } } } = {",
    ]
    for zone in sorted(contenu):
        numero, monstres = contenu[zone]
        lignes.append(f'\t["{zone}"] = {{')
        lignes.append(f"\t\tassetId = {numero},")
        lignes.append("\t\tmonsters = {")
        for nom in monstres:
            lignes.append(f'\t\t\t"{nom}",')
        lignes.append("\t\t},")
        lignes.append("\t},")
    lignes += ["}", "", "return MonsterModelIds", ""]
    return "\n".join(lignes)


def main():
    assets = json.loads(ENTREE_ASSETS.read_text(encoding="utf-8"))
    manifeste = json.loads(ENTREE_MANIFESTE.read_text(encoding="utf-8"))
    contenu, erreurs, avertissements = contenu_des_zones(assets, manifeste)

    # Chaque monstre du manifeste doit appartenir à une zone qui a un asset.
    zones_avec_asset = set(assets)
    for cle, valeur in manifeste.items():
        if valeur.get("region") not in zones_avec_asset:
            erreurs.append(f"« {cle} » dans une zone sans asset : {valeur.get('region')}")

    for avertissement in avertissements:
        print("AVERTISSEMENT :", avertissement, file=sys.stderr)
    if erreurs:
        for erreur in erreurs:
            print("ERREUR :", erreur, file=sys.stderr)
        return 1
    SORTIE.write_text(generer(contenu), encoding="utf-8")
    nombre = sum(len(monstres) for _, monstres in contenu.values())
    print(f"{len(contenu)} zones et {nombre} monstres écrits dans {SORTIE.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
