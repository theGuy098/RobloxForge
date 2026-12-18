#!/usr/bin/env python3
"""Génère src/shared/data/MonsterModelIds.lua à partir des exports de monstres.

Entrées :
- art/export/monstres_model_ids.json : zone -> « rbxassetid://<n> » (un GLB par zone, envoyé sur Roblox) ;
- art/export/monstres.json : manifeste des 297 monstres (clé « Monstre_<id> », champs « file » et « region ») ;
- art/export/monstres/<zone>.glb : en-tête JSON de chaque GLB, lu pour vérifier les noms de nœuds réels.

- art/export/quadrupedes_model_ids.json : fichier découpé -> « rbxassetid://<n> » (9 GLB de quadrupèdes envoyés) ;
- art/export/rigs/quadrupedes_split/manifest.json : fichier découpé -> liste des espèces qu'il contient.

Sortie : deux familles dans le module.
- « zones » : une entrée par zone, avec le numéro d'asset et les nœuds « Monstre_<id> » que le GLB contient.
  Les pièces d'un monstre (« Monstre_<id>_corps », « …_detail », etc.) ne sont pas listées : seul le nœud
  racine de chaque monstre sert à le retrouver dans le modèle chargé.
- « quadrupedes » : une entrée par espèce quadrupède, avec le numéro d'asset du fichier qui la contient, ce
  fichier et le nœud racine « Monstre_<id> » à l'intérieur (les quadrupèdes sont découpés en fichiers séparés).

Le script s'arrête sans rien écrire si une incohérence bloque la génération (asset mal formé, monstre du
manifeste absent de son GLB, zone sans GLB, espèce quadrupède absente de son fichier découpé ou présente
deux fois). Un nœud « Monstre_ » du GLB absent du manifeste n'arrête pas la génération : il est signalé en
avertissement.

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
ENTREE_QUADRUPEDES_ASSETS = ROOT / "art" / "export" / "quadrupedes_model_ids.json"
DOSSIER_QUADRUPEDES = ROOT / "art" / "export" / "rigs" / "quadrupedes_split"
ENTREE_QUADRUPEDES_MANIFESTE = DOSSIER_QUADRUPEDES / "manifest.json"
SORTIE = ROOT / "src" / "shared" / "data" / "MonsterModelIds.lua"

PREFIXE = "Monstre_"
# Identifiant de zone : nom de région tel que dans Bestiary.lua (« rives », « champs_de_sel »…).
# Le même format vaut pour une espèce quadrupède (« limier_de_marbre »).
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


def quadrupedes_par_espece(assets_fichiers, manifeste_split, manifeste_monstres):
    """Pour chaque espèce quadrupède : (assetId, fichier découpé, nœud racine), plus la liste des erreurs.

    Le manifeste découpé dit quel fichier contient quelle espèce ; le JSON des assets donne le numéro d'asset
    de chaque fichier. Le nœud racine « Monstre_<espèce> » est cherché dans le GLB lui-même, car c'est lui que
    le chargeur retrouvera une fois le modèle inséré.
    """
    erreurs = []
    resultat = {}
    fichiers = manifeste_split.get("files", [])
    noms_manifeste = {fichier["name"] for fichier in fichiers}
    if noms_manifeste != set(assets_fichiers):
        erreurs.append(
            "fichiers quadrupèdes différents entre quadrupedes_model_ids.json et le manifeste découpé : "
            f"{sorted(noms_manifeste ^ set(assets_fichiers))}"
        )

    for fichier in fichiers:
        nom = fichier["name"]
        valeur = assets_fichiers.get(nom)
        correspondance = ID_ROBLOX.fullmatch(valeur) if isinstance(valeur, str) else None
        if correspondance is None:
            erreurs.append(f"asset non « rbxassetid://<n> » pour {nom} : {valeur!r}")
            continue
        numero = int(correspondance.group(1))
        if numero <= 0 or numero >= LIMITE:
            erreurs.append(f"numéro d'asset hors limites pour {nom} : {numero}")
            continue

        chemin = DOSSIER_QUADRUPEDES / nom
        if not chemin.is_file():
            erreurs.append(f"fichier découpé absent : {chemin.relative_to(ROOT)}")
            continue
        try:
            noeuds = set(noeuds_du_glb(chemin))
        except (ValueError, json.JSONDecodeError) as exc:
            erreurs.append(f"GLB quadrupède illisible pour {nom} : {exc}")
            continue

        for espece in fichier["species"]:
            noeud = PREFIXE + espece
            if not ID_ZONE.fullmatch(espece):
                erreurs.append(f"identifiant d'espèce quadrupède inattendu : {espece}")
            if espece in resultat:
                erreurs.append(f"espèce quadrupède « {espece} » listée dans deux fichiers")
                continue
            if noeud not in manifeste_monstres:
                erreurs.append(f"« {noeud} » absent de art/export/monstres.json")
            if noeud not in noeuds:
                erreurs.append(f"« {noeud} » absent du GLB {nom}")
                continue
            resultat[espece] = (numero, nom, noeud)
    return resultat, erreurs


def generer(contenu, quadrupedes):
    """Texte du module MonsterModelIds.lua : zones triées, puis espèces quadrupèdes triées."""
    lignes = [
        "--!strict",
        "-- GÉNÉRÉ par tools/monstres/gen_model_ids.py : ne pas modifier à la main.",
        "-- « zones » : un GLB par zone de monstres (numéro d'asset Roblox et nœuds « Monstre_<id> » qu'il contient).",
        "-- « quadrupedes » : une entrée par espèce quadrupède (numéro d'asset du fichier découpé qui la contient,",
        "-- nom de ce fichier et nœud racine « Monstre_<id> » à l'intérieur).",
        "-- Sources : art/export/monstres_model_ids.json, art/export/monstres.json,",
        "-- art/export/quadrupedes_model_ids.json et art/export/rigs/quadrupedes_split/manifest.json.",
        "-- Lu par MonsterModelLoader (serveur : MonsterModelService).",
        "",
        "local MonsterModelIds: {",
        "\tzones: { [string]: { assetId: number, monsters: { string } } },",
        "\tquadrupedes: { [string]: { assetId: number, fichier: string, noeud: string } },",
        "} = {",
        "\tzones = {",
    ]
    for zone in sorted(contenu):
        numero, monstres = contenu[zone]
        lignes.append(f'\t\t["{zone}"] = {{')
        lignes.append(f"\t\t\tassetId = {numero},")
        lignes.append("\t\t\tmonsters = {")
        for nom in monstres:
            lignes.append(f'\t\t\t\t"{nom}",')
        lignes.append("\t\t\t},")
        lignes.append("\t\t},")
    lignes.append("\t},")
    lignes.append("\tquadrupedes = {")
    for espece in sorted(quadrupedes):
        numero, fichier, noeud = quadrupedes[espece]
        lignes.append(f'\t\t["{espece}"] = {{')
        lignes.append(f"\t\t\tassetId = {numero},")
        lignes.append(f'\t\t\tfichier = "{fichier}",')
        lignes.append(f'\t\t\tnoeud = "{noeud}",')
        lignes.append("\t\t},")
    lignes += ["\t},", "}", "", "return MonsterModelIds", ""]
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

    quadrupedes_assets = json.loads(ENTREE_QUADRUPEDES_ASSETS.read_text(encoding="utf-8"))
    quadrupedes_manifeste = json.loads(ENTREE_QUADRUPEDES_MANIFESTE.read_text(encoding="utf-8"))
    quadrupedes, erreurs_quadrupedes = quadrupedes_par_espece(
        quadrupedes_assets, quadrupedes_manifeste, manifeste
    )
    erreurs += erreurs_quadrupedes

    for avertissement in avertissements:
        print("AVERTISSEMENT :", avertissement, file=sys.stderr)
    if erreurs:
        for erreur in erreurs:
            print("ERREUR :", erreur, file=sys.stderr)
        return 1
    SORTIE.write_text(generer(contenu, quadrupedes), encoding="utf-8")
    nombre = sum(len(monstres) for _, monstres in contenu.values())
    print(
        f"{len(contenu)} zones et {nombre} monstres, {len(quadrupedes)} espèces quadrupèdes "
        f"écrits dans {SORTIE.relative_to(ROOT)}"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
