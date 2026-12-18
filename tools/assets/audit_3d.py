#!/usr/bin/env python3
"""Audit en lecture seule des modèles 3D (GLB) de art/export : cohérence avec les registres d'identifiants.

Usage :
  python3 -I tools/assets/audit_3d.py            # synthèse et anomalies (codes par catégorie)
  python3 -I tools/assets/audit_3d.py --detail   # liste tous les fichiers concernés, sans limite

Ce script ne modifie aucun fichier, n'écrit nulle part (ni dans art/, ni dans src/) et n'effectue aucune
requête réseau. Il ne lit que la racine d'un GLB (en-tête et premier chunk JSON), jamais la géométrie.

Contrôles :
  - fichiers GLB invalides (en-tête, version, chunk JSON) ;
  - nombre de maillages déduit du chunk JSON (champ « meshes ») ;
  - fichiers de plus de 10 Mo ;
  - doublons de nom (même nom de base dans deux dossiers) ;
  - fichiers orphelins : aucun JSON ni module Lua de src/ ne les cite (par chemin, nom ou identifiant) ;
  - identifiants sans fichier : entrées des registres « *model_ids.json » sans GLB du même nom, ou identifiant
    Roblox mal formé ; références « file » / « fichier » vers un GLB absent.

Codes de sortie : 0 aucune erreur (les alertes ne font pas échouer le contrôle), 1 au moins une erreur,
2 dossier art/export introuvable.
"""
import argparse
import collections
import json
import pathlib
import re
import struct
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
ART = ROOT / "art"
EXPORT = ART / "export"
SRC = ROOT / "src"

# Seuil d'alerte de taille : 10 Mo, pris en mébioctets (10 x 1024 x 1024 octets).
SEUIL_TAILLE = 10 * 1024 * 1024
MAGIE_GLB = b"glTF"
VERSION_GLB = 2
TYPE_CHUNK_JSON = 0x4E4F534A  # « JSON » lu en little-endian
RE_IDENTIFIANT = re.compile(r"^(rbxassetid://)?\d+$")
LIMITE_AFFICHAGE = 30  # nombre de lignes par catégorie quand --detail n'est pas demandé


def lister_glb():
    """Tous les GLB de art/export, triés pour une sortie stable."""
    return sorted(p for p in EXPORT.rglob("*.glb") if p.is_file())


def lire_meta_glb(chemin):
    """Taille, validité et nombre de maillages, lus dans l'en-tête et le premier chunk JSON."""
    meta = {"taille": chemin.stat().st_size, "maillages": None, "erreur": None}

    def echec(message):
        # On garde la première erreur rencontrée : elle est la cause, les suivantes en découlent.
        if meta["erreur"] is None:
            meta["erreur"] = message

    try:
        with chemin.open("rb") as f:
            entete = f.read(12)
            if len(entete) < 12 or entete[:4] != MAGIE_GLB:
                echec("en-tête GLB absent")
                return meta
            _, version, longueur = struct.unpack("<4sII", entete)
            if version != VERSION_GLB:
                echec(f"version GLB {version} non prise en charge")
                return meta
            if longueur != meta["taille"]:
                echec(f"longueur déclarée {longueur} différente de la taille {meta['taille']}")
            chunk = f.read(8)
            if len(chunk) < 8:
                echec("chunk JSON absent")
                return meta
            longueur_chunk, type_chunk = struct.unpack("<II", chunk)
            if type_chunk != TYPE_CHUNK_JSON:
                echec("premier chunk non JSON")
                return meta
            donnees = json.loads(f.read(longueur_chunk).decode("utf-8"))
    except (OSError, struct.error, ValueError) as exc:
        echec(f"lecture impossible : {exc}")
        return meta
    if isinstance(donnees, dict):
        meta["maillages"] = len(donnees.get("meshes", []))
    return meta


def jetons_des_sources(racine, motif, prefixe):
    """Chaînes entre guillemets de chaque fichier source : {chemin relatif: ensemble de chaînes}."""
    index = {}
    for chemin in sorted(racine.rglob(motif)):
        if not chemin.is_file():
            continue
        try:
            texte = chemin.read_text(encoding="utf-8")
        except (OSError, UnicodeDecodeError):
            continue
        index[chemin.relative_to(ROOT).as_posix()] = set(re.findall(r'"([^"\n]+)"', texte))
    return index


# Champs qui citent un GLB : « file » et « fichier » (dossier du JSON), « chemin » et « chemin_lod » (chemin
# complet depuis art/export, ex. inventaire de la carte), « lod_fichier » (nom nu du LOD).
CLES_FICHIER = ("file", "fichier", "chemin", "chemin_lod", "lod_fichier")


def refs_fichier(donnees, place="racine"):
    """Valeurs « .glb » des champs de CLES_FICHIER d'un JSON, avec leur place dans le document."""
    trouvees = []
    if isinstance(donnees, dict):
        for cle, valeur in donnees.items():
            if cle in CLES_FICHIER and isinstance(valeur, str) and valeur.endswith(".glb"):
                trouvees.append((f"{place}.{cle}", valeur))
            else:
                trouvees += refs_fichier(valeur, f"{place}.{cle}")
    elif isinstance(donnees, list):
        for indice, valeur in enumerate(donnees):
            trouvees += refs_fichier(valeur, f"{place}[{indice}]")
    return trouvees


def dossier_de(glb):
    """Dossier du GLB relatif à art/export, « (racine) » pour les fichiers posés directement dedans."""
    parent = glb.relative_to(EXPORT).parent.as_posix()
    return "(racine)" if parent == "." else parent


def main():
    parser = argparse.ArgumentParser(description="Audit des GLB de art/export (lecture seule).")
    parser.add_argument("--detail", action="store_true", help="liste tous les fichiers concernés")
    args = parser.parse_args()

    if not EXPORT.is_dir():
        print(f"Dossier introuvable : {EXPORT}", file=sys.stderr)
        return 2

    glbs = lister_glb()
    relatif = {g: g.relative_to(EXPORT).as_posix() for g in glbs}
    metas = {g: lire_meta_glb(g) for g in glbs}

    # Sources qui peuvent citer un GLB : JSON du dossier art/ et modules Lua de src/.
    json_src = jetons_des_sources(ART, "*.json", "art/")
    lua_src = jetons_des_sources(SRC, "*.lua", "src/")

    erreurs = collections.defaultdict(list)
    alertes = collections.defaultdict(list)

    # Fichiers invalides, trop lourds, orphelins.
    par_nom = collections.defaultdict(list)
    orphelins = []
    for glb in glbs:
        meta = metas[glb]
        if meta["erreur"]:
            erreurs["GLB invalide"].append(f"{relatif[glb]} : {meta['erreur']}")
        if meta["taille"] > SEUIL_TAILLE:
            alertes["Fichier supérieur à 10 Mo"].append(f"{relatif[glb]} : {meta['taille'] / 1048576:.1f} Mo")
        par_nom[glb.stem].append(relatif[glb])

        cles = {relatif[glb], glb.name, glb.stem}
        sources_json = [s for s, jetons in json_src.items() if jetons & cles]
        sources_lua = [s for s, jetons in lua_src.items() if jetons & cles]
        if not sources_json and not sources_lua:
            orphelins.append(relatif[glb])

    for nom, chemins in sorted(par_nom.items()):
        if len(chemins) > 1:
            alertes["Doublon de nom"].append(f"{nom} : {', '.join(chemins)}")
    if orphelins:
        alertes["Fichier orphelin (cité par aucun JSON ni module Lua)"] = orphelins

    # Registres « *model_ids.json » : chaque identifiant doit avoir son GLB et un identifiant Roblox valide.
    par_radical = collections.defaultdict(list)
    for glb in glbs:
        par_radical[glb.stem].append(relatif[glb])
    registres = sorted(p for p in EXPORT.rglob("*.json") if "model_ids" in p.name)
    comptes_registre = {}
    for registre in registres:
        nom_registre = registre.relative_to(ROOT).as_posix()
        try:
            donnees = json.loads(registre.read_text(encoding="utf-8"))
        except (OSError, ValueError) as exc:
            erreurs["JSON illisible"].append(f"{nom_registre} : {exc}")
            continue
        if not isinstance(donnees, dict):
            erreurs["Registre non conforme"].append(f"{nom_registre} : racine non objet")
            continue
        sans_id = 0
        for cle, valeur in donnees.items():
            radical = cle[:-4] if cle.endswith(".glb") else cle
            cibles = par_radical.get(radical, [])
            if not cibles:
                erreurs["Identifiant sans fichier"].append(f"{nom_registre} : {cle}")
            elif len(cibles) > 1:
                alertes["Identifiant ambigu (plusieurs GLB du même nom)"].append(
                    f"{nom_registre} : {cle} -> {', '.join(cibles)}"
                )
            if valeur in (None, ""):
                sans_id += 1
            elif not isinstance(valeur, str) or not RE_IDENTIFIANT.match(valeur):
                erreurs["Identifiant Roblox mal formé"].append(f"{nom_registre} : {cle} = {valeur!r}")
        comptes_registre[nom_registre] = (len(donnees), sans_id)

    # Références « file » / « fichier » dans les JSON de art/export vers un GLB absent.
    # Une référence est résolue, dans l'ordre, par rapport au dossier du JSON, à art/export, puis par nom de
    # fichier seul dans art/export (cas des inventaires qui citent le nom nu, dossier implicite dans le champ
    # « domaine » ou « chemin » voisin). Seule l'absence de toute correspondance est une erreur.
    noms_seuls = {g.name for g in glbs}
    for json_fichier in sorted(EXPORT.rglob("*.json")):
        try:
            donnees = json.loads(json_fichier.read_text(encoding="utf-8"))
        except (OSError, ValueError) as exc:
            erreurs["JSON illisible"].append(f"{json_fichier.relative_to(ROOT).as_posix()} : {exc}")
            continue
        for place, valeur in refs_fichier(donnees):
            # « chemin » et « chemin_lod » sont relatifs à la racine du dépôt, les autres à art/export.
            if any((base / valeur).is_file() for base in (json_fichier.parent, EXPORT, ROOT)):
                continue
            if pathlib.PurePosixPath(valeur).name in noms_seuls and "/" not in valeur:
                alertes.setdefault("Référence par nom seul (dossier implicite, à vérifier)", []).append(
                    f"{json_fichier.relative_to(ROOT).as_posix()} : {place} = {valeur}"
                )
                continue
            erreurs["Référence vers un GLB absent"].append(
                f"{json_fichier.relative_to(ROOT).as_posix()} : {place} = {valeur}"
            )

    # Synthèse par dossier.
    par_dossier = collections.OrderedDict()
    for glb in glbs:
        dossier = dossier_de(glb)
        ligne = par_dossier.setdefault(dossier, {"fichiers": 0, "octets": 0, "maillages": 0, "invalides": 0})
        ligne["fichiers"] += 1
        ligne["octets"] += metas[glb]["taille"]
        if metas[glb]["maillages"] is not None:
            ligne["maillages"] += metas[glb]["maillages"]
        if metas[glb]["erreur"]:
            ligne["invalides"] += 1

    total_octets = sum(m["taille"] for m in metas.values())
    total_maillages = sum(m["maillages"] or 0 for m in metas.values())
    nb_inconnus = sum(1 for m in metas.values() if m["maillages"] is None)

    print("AUDIT 3D : art/export (lecture seule, hors ligne)")
    print("")
    print("== Synthèse ==")
    print(f"GLB : {len(glbs)} fichiers, {total_octets / 1048576:.1f} Mo au total")
    print(f"Maillages déduits des chunks JSON : {total_maillages} (fichiers sans chunk exploitable : {nb_inconnus})")
    print(f"Registres « model_ids » contrôlés : {len(registres)}")
    for nom, (entrees, sans_id) in comptes_registre.items():
        print(f"  - {nom} : {entrees} entrée(s), {sans_id} sans identifiant")
    print("")

    print("== Par dossier ==")
    print(f"{'Dossier':<40} {'Fichiers':>8} {'Mo':>9} {'Maillages':>10} {'Invalides':>10}")
    for dossier, ligne in par_dossier.items():
        print(
            f"{dossier:<40} {ligne['fichiers']:>8} {ligne['octets'] / 1048576:>9.1f} "
            f"{ligne['maillages']:>10} {ligne['invalides']:>10}"
        )
    print("")

    def afficher(titre, categories):
        print(f"== {titre} ==")
        if not categories:
            print("  (aucun)")
        for categorie, lignes in categories.items():
            print(f"[{categorie}] {len(lignes)} cas")
            limite = len(lignes) if args.detail else LIMITE_AFFICHAGE
            for ligne in lignes[:limite]:
                print(f"  - {ligne}")
            if len(lignes) > limite:
                print(f"  ... {len(lignes) - limite} de plus (relancer avec --detail)")
        print("")

    afficher("Erreurs (à corriger)", erreurs)
    afficher("Alertes (à examiner)", alertes)

    return 1 if erreurs else 0


if __name__ == "__main__":
    sys.exit(main())
