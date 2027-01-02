#!/usr/bin/env python3
"""Envoie sur Roblox les sons de art/export/audio/a_envoyer_sons.txt, dans l'ordre de la liste.

Usage :
  python3 tools/assets/envoyer_sons.py             essai : montre ce qui partirait, n'envoie rien
  python3 tools/assets/envoyer_sons.py --envoyer   envoie pour de vrai (--group : au nom du groupe)

La clé est lue dans l'environnement du PC (ROBLOX_API_KEY, ROBLOX_CREATOR_ID), comme pour upload.py : elle
n'est ni écrite ni affichée. On s'arrête à 100 envois sur 30 jours ; relancer plus tard reprend la suite.
Les numéros vont dans src/shared/data/AudioIds.lua (lu par AudioAssets), puis pour les voix et les sons de
combat dans les mêmes fichiers qu'upload.py.
"""
import datetime, importlib.util, json, os, pathlib, re, subprocess, sys, urllib.error

ROOT = pathlib.Path(__file__).resolve().parents[2]
LISTE = ROOT / "art/export/audio/a_envoyer_sons.txt"
JOURNAL = ROOT / "art/export/audio/envois.json"
IDS_LUA = ROOT / "src/shared/data/AudioIds.lua"
LIMITE, JOURS = 100, 30
VOIX = ROOT / "art/audio/voix_packs/asset_ids.json"
COMBAT = ROOT / "art/audio/asset_ids.json"


def lire_json(chemin):
    return json.loads(chemin.read_text(encoding="utf-8")) if chemin.exists() else {}


def lire_ids():
    if not IDS_LUA.exists():
        return {}
    return dict(re.findall(r'^\t(\w+) = "(rbxassetid://\d+)",$', IDS_LUA.read_text(encoding="utf-8"), re.M))


def ecrire_ids(ids):
    lignes = "".join(f'\t{nom} = "{ids[nom]}",\n' for nom in sorted(ids))
    table = "{\n" + lignes + "}" if ids else "{}"
    IDS_LUA.write_text(
        "--!strict\n-- Écrit par tools/assets/envoyer_sons.py : identifiants des sons envoyés (clé : nom du fichier).\n"
        f"return {table} :: {{ [string]: string }}\n",
        encoding="utf-8",
    )


def liste():
    """(genre, nom, fichier) dans l'ordre de a_envoyer_sons.txt."""
    sorties, vus, dossier = [], set(), None
    for ligne in LISTE.read_text(encoding="utf-8").splitlines():
        titre = re.match(r"\d+\. Dossier (\S+)", ligne)
        if titre:
            dossier = titre.group(1).rstrip(":")
            if dossier == "art/audio/sfx":
                sorties += [("combat", f.stem, f) for f in sorted((ROOT / dossier).glob("*.ogg"))]
                dossier = None
        if dossier is None:
            continue
        genre = "voix" if dossier.endswith("voix_packs") else "son"
        for nom in re.findall(r"\b(?:act|son|amb|bande|musique|pack)_[a-z0-9_]+", ligne):
            fichier = ROOT / dossier / (nom + (".mp3" if genre == "voix" else ".ogg"))
            if nom not in vus and fichier.is_file():
                vus.add(nom)
                sorties.append((genre, nom, fichier))
    return sorties


def deja(genre, nom, fichier):
    if genre == "son":
        return nom in lire_ids()
    if genre == "voix":
        return fichier.name in lire_json(VOIX)
    return nom in lire_json(COMBAT)


def ranger(genre, nom, fichier, numero):
    if genre == "son":
        ids = lire_ids()
        ids[nom] = f"rbxassetid://{numero}"
        ecrire_ids(ids)
        return
    # Mêmes formats qu'upload.py : numéro nu pour les voix, « rbxassetid:// » pour le combat.
    chemin, cle, valeur = (VOIX, fichier.name, str(numero)) if genre == "voix" else (COMBAT, nom, f"rbxassetid://{numero}")
    ids = lire_json(chemin)
    ids[cle] = valeur
    chemin.write_text(json.dumps(ids, indent=1, sort_keys=True), encoding="utf-8")


def recents(journal):
    debut = (datetime.date.today() - datetime.timedelta(days=JOURS)).isoformat()
    return sum(1 for jour in journal.values() if jour > debut)


def charger_upload():
    spec = importlib.util.spec_from_file_location("upload", ROOT / "tools/assets/upload.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def main():
    envoyer = "--envoyer" in sys.argv[1:]
    journal = lire_json(JOURNAL)
    reste = [e for e in liste() if not deja(*e)]
    place = max(0, LIMITE - recents(journal))
    lot = reste[:place]
    print(f"Reste à envoyer : {len(reste)}. Envois possibles maintenant : {place}. Ce tour : {len(lot)}.")
    if not envoyer:
        for _, nom, fichier in lot:
            print("  partirait :", nom, f"({fichier.parent.relative_to(ROOT)})")
        print("ESSAI : rien n'a été envoyé. Pour envoyer : python3 tools/assets/envoyer_sons.py --envoyer")
        return
    cle, createur = os.environ.get("ROBLOX_API_KEY"), os.environ.get("ROBLOX_CREATOR_ID")
    if not cle or not createur:
        sys.exit("Il manque ROBLOX_API_KEY ou ROBLOX_CREATOR_ID sur cet ordinateur. Rien n'a été envoyé.")
    upload = charger_upload()
    echecs, faits, genres = 0, 0, set()
    for genre, nom, fichier in lot:
        mime = "audio/mpeg" if genre == "voix" else "audio/ogg"
        try:
            numero = upload.upload(fichier, "Audio", mime, cle, int(createur), "--group" in sys.argv)
        except Exception as erreur:
            print("ÉCHEC", nom, erreur)
            echecs += 1
            refus = isinstance(erreur, urllib.error.HTTPError) and erreur.code in (401, 403, 429)
            if refus or echecs >= 3:
                print("Arrêt : Roblox refuse (clé, droit ou limite atteinte). Relancer plus tard reprendra ici.")
                break
            continue
        echecs = 0
        ranger(genre, nom, fichier, int(numero))
        journal[nom] = datetime.date.today().isoformat()
        JOURNAL.write_text(json.dumps(journal, indent=1, sort_keys=True), encoding="utf-8")
        faits += 1
        genres.add(genre)
        print("ok", nom)
    if "voix" in genres:
        subprocess.run([sys.executable, str(ROOT / "tools/audio/gen_npc_voices.py")], cwd=ROOT)
    if "combat" in genres:
        subprocess.run([sys.executable, str(ROOT / "tools/sfx/export_lua.py")], cwd=ROOT)
    print(f"Envoyés : {faits}. Il en reste {len(reste) - faits}.")


if __name__ == "__main__":
    main()
