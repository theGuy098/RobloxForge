#!/usr/bin/env python3
"""Vérification des registres d'identifiants d'assets Roblox (sans dépendance externe).

Usage :
  python3 tools/assets/verify_assets.py --offline
      Contrôle local : cohérence JSON <-> modules Lua générés, doublons, identifiants non numériques,
      fichiers listés absents du disque, fichiers sans identifiant. Aucune clé n'est requise.

  ROBLOX_API_KEY=... python3 tools/assets/verify_assets.py [--limite N]
      Contrôle en ligne : interroge GET https://apis.roblox.com/assets/v1/assets/{id} pour repérer les
      assets supprimés, introuvables ou modérés. La clé est lue dans l'environnement uniquement : elle
      n'est jamais écrite dans un fichier ni affichée. Limitation de débit et reprise via un cache hors
      du dépôt (~/.cache/robloxforge/verify_assets.json).

Dans les deux cas, le rapport est écrit dans docs/assets_registre.md. Code de sortie 1 si une anomalie
(incohérence, doublon, identifiant invalide, fichier manquant) est trouvée ; les assets simplement non
encore envoyés sont signalés comme avertissements et ne font pas échouer le contrôle.
"""
import argparse
import datetime
import json
import os
import pathlib
import re
import sys
import time
import urllib.error
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parents[2]
REPORT = ROOT / "docs" / "assets_registre.md"
CACHE = pathlib.Path.home() / ".cache" / "robloxforge" / "verify_assets.json"
API = "https://apis.roblox.com/assets/v1/assets/{}"

# Registres : nom, fichier JSON, module Lua généré, dossier des fichiers source, motif de fichier, format.
REGISTRES = [
    {
        "nom": "Voix des PNJ",
        "json": ROOT / "art/audio/voix/assets.json",
        "lua": ROOT / "src/shared/data/NpcVoices.lua",
        "dossier": ROOT / "art/audio/voix",
        "motif": "**/*.mp3",
        "format": "nu",
    },
    {
        "nom": "Maillages d'armure",
        "json": ROOT / "art/armor/model_ids.json",
        "lua": ROOT / "src/shared/data/ArmorModelIds.lua",
        "dossier": ROOT / "art/armor/glb",
        "motif": "*.glb",
        "format": "rbxassetid",
    },
    {
        "nom": "Maillages de monstres",
        "json": ROOT / "art/export/monstres_model_ids.json",
        "lua": ROOT / "src/shared/data/MonsterModelIds.lua",
        "dossier": ROOT / "art/export/monstres",
        "motif": "*.glb",
        "format": "monstre",
    },
]

RE_NUMERIQUE = re.compile(r"^\d+$")
RE_LUA_ARMURE = re.compile(r'\["([^"]+)"\]\s*=\s*(\d+),')
RE_LUA_MONSTRE = re.compile(r'\["([^"]+)"\]\s*=\s*\{\s*assetId\s*=\s*(\d+)')
RE_LUA_VOIX = re.compile(r'file = "([^"]+)",\s*text = "(?:[^"\\]|\\.)*",\s*asset = "([^"]*)"')


def charger_json(chemin):
    """Charge un JSON et signale les clés en double, que json.load écrase en silence."""
    doublons = []

    def paires(items):
        vues = {}
        for cle, valeur in items:
            if cle in vues:
                doublons.append(cle)
            vues[cle] = valeur
        return vues

    with open(chemin, encoding="utf-8") as f:
        return json.load(f, object_pairs_hook=paires), doublons


def chiffres(valeur):
    """Identifiant nu, sans préfixe rbxassetid://. Chaîne vide si la valeur est absente."""
    if valeur is None:
        return ""
    return str(valeur).replace("rbxassetid://", "").strip()


def lire_lua(registre):
    """Identifiants du module Lua généré : clé -> identifiant nu."""
    texte = registre["lua"].read_text(encoding="utf-8")
    if registre["format"] == "nu":
        return {nom: id_ for nom, id_ in RE_LUA_VOIX.findall(texte)}
    if registre["format"] == "monstre":
        # Les espèces quadrupèdes ont leur propre registre : on s'arrête avant ce bloc.
        texte = texte.split("quadrupedes = {")[0]
        return {nom: id_ for nom, id_ in RE_LUA_MONSTRE.findall(texte)}
    return {nom: id_ for nom, id_ in RE_LUA_ARMURE.findall(texte)}


def fichiers_du_disque(registre):
    """Fichiers source présents, identifiés par leur chemin relatif au dossier."""
    return {
        str(p.relative_to(registre["dossier"])).replace("\\", "/")
        for p in registre["dossier"].glob(registre["motif"])
    }


def cle_fichier(registre, cle):
    """Chemin du fichier source correspondant à une clé de registre."""
    if registre["format"] == "nu":
        return registre["dossier"] / cle
    return registre["dossier"] / f"{cle}.glb"


def controler(registre):
    """Contrôle local d'un registre. Renvoie un dictionnaire de résultats."""
    json_ids, doublons_json = charger_json(registre["json"])
    lua_ids = lire_lua(registre)
    disque = fichiers_du_disque(registre)

    res = {
        "nom": registre["nom"],
        "entrees": len(json_ids),
        "avec_id": 0,
        "sans_id": [],
        "doublons_cle": doublons_json,
        "doublons_id": [],
        "non_numeriques": [],
        "absents_disque": [],
        "sans_entree": [],
        "lua_entrees": len(lua_ids),
        "incoherences": [],
        "lua_sans_json": [],
        "lua_vides_hors_json": 0,
        "sans_id_total": 0,
        "fichiers_disque": len(disque),
    }

    par_id = {}
    for cle, valeur in json_ids.items():
        nu = chiffres(valeur)
        if nu == "":
            res["sans_id"].append(cle)
            continue
        res["avec_id"] += 1
        if not RE_NUMERIQUE.match(nu):
            res["non_numeriques"].append(cle)
        par_id.setdefault(nu, []).append(cle)
        if not cle_fichier(registre, cle).exists():
            res["absents_disque"].append(cle)

    for nu, cles in par_id.items():
        if len(cles) > 1:
            res["doublons_id"].append((nu, cles))

    # Le module Lua doit reprendre exactement le registre JSON. Une entrée Lua vide et absente du JSON
    # est un asset pas encore envoyé : un avertissement, pas une anomalie.
    for cle, valeur in json_ids.items():
        nu = chiffres(valeur)
        if cle not in lua_ids:
            res["incoherences"].append(f"{cle} : absent du module Lua")
        elif lua_ids[cle] == "":
            if nu:
                res["incoherences"].append(f"{cle} : id dans le JSON, vide dans le Lua (à régénérer)")
        elif nu and lua_ids[cle] != nu:
            res["incoherences"].append(f"{cle} : JSON {nu} != Lua {lua_ids[cle]}")
    for cle, valeur in lua_ids.items():
        if cle in json_ids:
            continue
        if valeur == "":
            res["lua_vides_hors_json"] += 1
        else:
            res["lua_sans_json"].append(cle)
    res["sans_id_total"] = len(res["sans_id"]) + res["lua_vides_hors_json"]

    # Fichiers présents sur le disque mais absents du registre.
    for fichier in sorted(disque):
        cle = fichier if registre["format"] == "nu" else pathlib.PurePosixPath(fichier).stem
        if cle not in json_ids:
            res["sans_entree"].append(fichier)

    return res


def en_ligne(ids, limite):
    """Interroge l'API Assets pour chaque identifiant unique. Reprise depuis le cache, débit limité."""
    cle_api = os.environ.get("ROBLOX_API_KEY")
    if not cle_api:
        sys.exit("ROBLOX_API_KEY absent de l'environnement : utiliser --offline pour un contrôle local.")
    CACHE.parent.mkdir(parents=True, exist_ok=True)
    cache = json.loads(CACHE.read_text(encoding="utf-8")) if CACHE.exists() else {}

    a_faire = [i for i in ids if i not in cache][: limite or None]
    for index, id_ in enumerate(a_faire, 1):
        cache[id_] = interroger(id_, cle_api)
        CACHE.write_text(json.dumps(cache, indent=1, sort_keys=True), encoding="utf-8")
        print(f"[{index}/{len(a_faire)}] {id_} : {cache[id_]['statut']}")
        time.sleep(0.7)  # cadence modérée : l'API limite le nombre de requêtes par minute
    return cache


def interroger(id_, cle_api):
    """Une requête avec reprise : attente progressive sur 429 et erreurs serveur."""
    requete = urllib.request.Request(API.format(id_), headers={"x-api-key": cle_api})
    for essai in range(5):
        try:
            with urllib.request.urlopen(requete, timeout=30) as reponse:
                donnees = json.loads(reponse.read() or b"{}")
            modere = (donnees.get("moderationResult") or {}).get("moderationState")
            return {
                "statut": "ok",
                "modération": modere or "non renseignée",
                "type": donnees.get("assetType", "inconnu"),
            }
        except urllib.error.HTTPError as erreur:
            if erreur.code in (429, 500, 502, 503, 504) and essai < 4:
                time.sleep(2 ** (essai + 1))
                continue
            if erreur.code == 404:
                return {"statut": "introuvable", "modération": "-", "type": "-"}
            if erreur.code in (401, 403):
                return {"statut": "accès refusé", "modération": "-", "type": "-"}
            return {"statut": f"HTTP {erreur.code}", "modération": "-", "type": "-"}
        except urllib.error.URLError:
            if essai < 4:
                time.sleep(2 ** (essai + 1))
                continue
            return {"statut": "réseau indisponible", "modération": "-", "type": "-"}
    return {"statut": "abandonné", "modération": "-", "type": "-"}


def tableau(resultats):
    lignes = [
        "| Registre | Entrées JSON | Avec id | Sans id | Lua | Fichiers disque | Absents du disque | Doublons | Non numériques | Incohérences |",
        "|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|",
    ]
    for r in resultats:
        lignes.append(
            f"| {r['nom']} | {r['entrees']} | {r['avec_id']} | {r['sans_id_total']} | {r['lua_entrees']} "
            f"| {r['fichiers_disque']} | {len(r['absents_disque'])} | {len(r['doublons_id']) + len(r['doublons_cle'])} "
            f"| {len(r['non_numeriques'])} | {len(r['incoherences']) + len(r['lua_sans_json'])} |"
        )
    return "\n".join(lignes)


def listes(resultats):
    """Détail des anomalies et avertissements, un registre après l'autre."""
    sortie = []
    for r in resultats:
        sortie.append(f"### {r['nom']}")
        sortie.append("")
        anomalies = []
        anomalies += [f"doublon de clé dans le JSON : {c}" for c in r["doublons_cle"]]
        anomalies += [f"même identifiant {nu} pour : {', '.join(cles)}" for nu, cles in r["doublons_id"]]
        anomalies += [f"identifiant non numérique : {c}" for c in r["non_numeriques"]]
        anomalies += [f"fichier listé absent du disque : {c}" for c in r["absents_disque"]]
        anomalies += r["incoherences"]
        anomalies += [f"entrée Lua sans entrée JSON : {c}" for c in r["lua_sans_json"]]
        sortie.append(f"Anomalies : {len(anomalies)}")
        for a in anomalies[:50]:
            sortie.append(f"- {a}")
        if len(anomalies) > 50:
            sortie.append(f"- … {len(anomalies) - 50} autres")
        avertissements = []
        avertissements.append(f"{r['sans_id_total']} entrée(s) sans identifiant (pas encore envoyées)")
        avertissements.append(f"{len(r['sans_entree'])} fichier(s) du disque absents du registre")
        sortie.append("")
        sortie.append("Avertissements : " + " ; ".join(avertissements))
        sortie.append("")
    return "\n".join(sortie)


def ecrire_rapport(resultats, mode, online=None):
    date = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%d %H:%M UTC")
    bloc = [
        "# Registre des identifiants d'assets",
        "",
        f"Généré par `tools/assets/verify_assets.py` le {date}. Mode : {mode}.",
        "",
        "Ce document ne contient aucune clé. Il liste les registres d'identifiants du dépôt, leur",
        "cohérence avec les modules Lua générés, et les anomalies à corriger avant de publier.",
        "",
        "## Comptes par registre",
        "",
        tableau(resultats),
        "",
        "## Détail",
        "",
        listes(resultats),
    ]
    if online is not None:
        bloc += ["## Contrôle en ligne", "", tableau_en_ligne(online), ""]
    else:
        bloc += [
            "## Contrôle en ligne",
            "",
            "Non exécuté. Lancer avec `ROBLOX_API_KEY` dans l'environnement (sans `--offline`) pour",
            "vérifier si les assets sont supprimés ou modérés.",
            "",
        ]
    REPORT.write_text("\n".join(bloc), encoding="utf-8")


def tableau_en_ligne(cache):
    comptes = {}
    for valeur in cache.values():
        comptes[valeur["statut"]] = comptes.get(valeur["statut"], 0) + 1
    lignes = ["| Statut | Nombre d'identifiants |", "|---|---:|"]
    for statut, nombre in sorted(comptes.items()):
        lignes.append(f"| {statut} | {nombre} |")
    return "\n".join(lignes)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--offline", action="store_true", help="contrôle local uniquement, sans clé")
    parser.add_argument("--limite", type=int, default=0, help="nombre maximal de requêtes en ligne (0 = tout)")
    args = parser.parse_args()

    resultats = [controler(r) for r in REGISTRES]
    anomalies = sum(
        len(r["incoherences"]) + len(r["doublons_id"]) + len(r["doublons_cle"])
        + len(r["non_numeriques"]) + len(r["absents_disque"]) + len(r["lua_sans_json"])
        for r in resultats
    )

    online = None
    mode = "hors ligne"
    if not args.offline:
        ids = sorted({
            chiffres(v)
            for r in REGISTRES
            for v in charger_json(r["json"])[0].values()
            if chiffres(v)
        })
        online = en_ligne(ids, args.limite)
        mode = "hors ligne + en ligne"
        perdus = [i for i, v in online.items() if v["statut"] != "ok"]
        anomalies += len(perdus)

    ecrire_rapport(resultats, mode, online)
    print(tableau(resultats))
    print(f"Rapport écrit : {REPORT}")
    print(f"Anomalies : {anomalies}")
    return 1 if anomalies else 0


if __name__ == "__main__":
    sys.exit(main())
