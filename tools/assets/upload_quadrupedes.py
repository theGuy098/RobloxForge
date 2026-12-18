#!/usr/bin/env python3
"""Envoi des quadrupèdes découpés (art/export/rigs/quadrupedes_split/) vers Roblox (Open Cloud Assets API).

Calqué sur tools/assets/upload.py, mais la liste des fichiers vient de manifest.json (produit par
tools/monstres/split_quadrupedes.py) et non d'un motif de noms. Chaque fichier est envoyé comme Model.

Usage :
  ROBLOX_API_KEY=... ROBLOX_CREATOR_ID=... python3 tools/assets/upload_quadrupedes.py [--group] [--liste]

  --group : l'asset appartient à un groupe (ROBLOX_CREATOR_ID est alors un identifiant de groupe).
  --liste : affiche le plan (fichiers, tailles, déjà envoyés) sans rien envoyer et sans clé.

La clé et l'identifiant créateur ne sont JAMAIS écrits dans un fichier : ils viennent de l'environnement.
Résultat : art/export/quadrupedes_model_ids.json (fichier -> « rbxassetid://<n> »). Relancer reprend là où
l'envoi s'est arrêté : un fichier déjà présent dans ce JSON n'est pas renvoyé.
"""
import json, os, pathlib, sys, time, urllib.error, urllib.request, uuid

ROOT = pathlib.Path(__file__).resolve().parents[2]
DOSSIER = ROOT / "art" / "export" / "rigs" / "quadrupedes_split"
MANIFESTE = DOSSIER / "manifest.json"
SORTIE = ROOT / "art" / "export" / "quadrupedes_model_ids.json"
API = "https://apis.roblox.com/assets/v1/assets"
API_OPERATIONS = "https://apis.roblox.com/assets/v1/"
TYPE_ASSET = "Model"
MIME = "model/gltf-binary"
# L'API refuse au-delà d'environ 10 Mo ; on garde la même marge que la découpe (7,5 Mo).
LIMITE_OCTETS = 10_000_000
TENTATIVES_429 = 8
ATTENTES_OPERATION = 40  # interrogations de l'opération asynchrone, 1,5 s entre deux


def charger_ids():
    """Identifiants déjà envoyés ; un JSON absent ou vide repart de zéro."""
    if SORTIE.exists() and SORTIE.read_text(encoding="utf-8").strip():
        return json.loads(SORTIE.read_text(encoding="utf-8"))
    return {}


def enregistrer_ids(ids):
    """Écriture atomique : un arrêt en plein envoi ne corrompt pas le JSON existant."""
    temporaire = SORTIE.with_suffix(".json.tmp")
    temporaire.write_text(json.dumps(ids, indent=1, sort_keys=True) + "\n", encoding="utf-8")
    os.replace(temporaire, SORTIE)


def requete(url, cle, donnees=None, entetes=None, methode="GET"):
    h = {"x-api-key": cle, **(entetes or {})}
    r = urllib.request.Request(url, data=donnees, headers=h, method=methode)
    with urllib.request.urlopen(r, timeout=60) as reponse:
        return json.loads(reponse.read() or b"{}")


def envoyer(chemin, cle, identifiant, groupe):
    """Envoie un fichier GLB et renvoie son numéro d'asset une fois l'opération terminée."""
    limite = uuid.uuid4().hex
    proprietaire = {"groupId": identifiant} if groupe else {"userId": identifiant}
    meta = {"assetType": TYPE_ASSET, "displayName": chemin.stem[:50], "description": "RobloxForge quadrupedes",
            "creationContext": {"creator": proprietaire}}
    corps = (f'--{limite}\r\nContent-Disposition: form-data; name="request"\r\nContent-Type: application/json\r\n\r\n'
             f'{json.dumps(meta)}\r\n--{limite}\r\nContent-Disposition: form-data; name="fileContent"; '
             f'filename="{chemin.name}"\r\nContent-Type: {MIME}\r\n\r\n').encode() + chemin.read_bytes() + f"\r\n--{limite}--\r\n".encode()
    operation = None
    for essai in range(TENTATIVES_429):
        try:
            operation = requete(API, cle, corps, {"Content-Type": f"multipart/form-data; boundary={limite}"}, "POST")
            break
        except urllib.error.HTTPError as e:
            # 429 : trop de requêtes, on attend de plus en plus longtemps. Toute autre erreur remonte.
            if e.code != 429 or essai == TENTATIVES_429 - 1:
                raise
            time.sleep(min(60, 5 * 2 ** essai))
    time.sleep(1.5)  # cadence modérée entre deux envois, comme upload.py
    for _ in range(ATTENTES_OPERATION):
        if operation.get("done"):
            if "error" in operation:
                raise RuntimeError(f"opération refusée pour {chemin.name} (code {operation['error'].get('code', '?')})")
            return operation["response"]["assetId"]
        time.sleep(1.5)
        operation = requete(API_OPERATIONS + operation["path"], cle)
    raise RuntimeError(f"délai dépassé : {chemin.name}")


def fichiers_a_envoyer():
    """Fichiers du manifeste, dans l'ordre du manifeste, avec leur taille vérifiée sur le disque."""
    manifeste = json.loads(MANIFESTE.read_text(encoding="utf-8"))
    plan = []
    for entree in manifeste["files"]:
        chemin = DOSSIER / entree["name"]
        if not chemin.is_file():
            raise FileNotFoundError(f"fichier du manifeste absent : {chemin.name}")
        taille = chemin.stat().st_size
        if taille != entree["bytes"]:
            raise ValueError(f"{chemin.name} : {taille} octets sur le disque, {entree['bytes']} dans le manifeste")
        plan.append((chemin, taille))
    return plan


def main():
    groupe = "--group" in sys.argv
    plan = fichiers_a_envoyer()
    ids = charger_ids()

    if "--liste" in sys.argv:
        for chemin, taille in plan:
            etat = ids.get(chemin.name, "à envoyer")
            print(f"{chemin.name} {taille} octets {etat}")
        return 0

    cle, identifiant = os.environ.get("ROBLOX_API_KEY"), os.environ.get("ROBLOX_CREATOR_ID")
    if not cle or not identifiant:
        sys.exit("Définir ROBLOX_API_KEY et ROBLOX_CREATOR_ID dans l'environnement.")
    try:
        identifiant = int(identifiant)
    except ValueError:
        sys.exit("ROBLOX_CREATOR_ID doit être un entier.")

    echecs = []
    for chemin, taille in plan:
        if chemin.name in ids:
            continue  # déjà envoyé lors d'un passage précédent : on reprend sans renvoyer
        if taille >= LIMITE_OCTETS:
            echecs.append(chemin.name)
            print("REFUSÉ", chemin.name, f"{taille} octets, limite {LIMITE_OCTETS}")
            continue
        try:
            numero = envoyer(chemin, cle, identifiant, groupe)
            ids[chemin.name] = f"rbxassetid://{numero}"
            enregistrer_ids(ids)
            print("ok", chemin.name, ids[chemin.name])
        except Exception as e:  # on continue : relancer reprend où ça s'est arrêté
            echecs.append(chemin.name)
            print("ÉCHEC", chemin.name, type(e).__name__, e)
    if echecs:
        print("À relancer :", ", ".join(echecs))
        return 1
    print("Terminé :", len(ids), "fichiers dans", SORTIE.relative_to(ROOT))
    return 0


if __name__ == "__main__":
    sys.exit(main())
