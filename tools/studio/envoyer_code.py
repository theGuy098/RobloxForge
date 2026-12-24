"""Prépare le code d'un profil de démarrage pour la place Orrevane, par lots, sans Rojo.

    python tools/studio/envoyer_code.py balade            # écrit .claude/envoi/balade/
    python tools/studio/envoyer_code.py balade --servir   # puis sert ce dossier à Studio, sur ce PC seulement

Dossier produit : manifeste.json, lot_01.json..., et quatre scripts prêts pour Studio (1_poser, 2_verifier,
3_activer, retirer). Studio lit les lots sur http://127.0.0.1 : 3 Mo de code ne se collent pas à la main. Il faut pour
cela « Allow HTTP Requests » (réglages du jeu, Security), à éteindre ensuite. Sans cela, `code_<profil>.rbxm` contient
la même chose, à insérer à la main (clic droit > Insert from File) puis à ranger.
Seuls partent les modules du manifeste (tools/demarrage/manifeste.luau).
"""
import argparse
import functools
import http.server
import json
import os
import re
import subprocess
import sys

RACINE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PORT = 8793
TAILLE_LOT = 400_000  # octets par lot : une réponse HTTP courte, un écran Studio qui ne gèle pas
MAX_SCRIPT = 190_000  # Roblox refuse un script de plus de 200 000 caractères
PROFILE_STORE = "ServerPackages/_Index/lm-loleris_profilestore@1.0.3/profilestore/ProfileStore.luau"


def lire(chemin):
    with open(os.path.join(RACINE, chemin), encoding="utf-8", newline="") as f:
        return f.read()


def destination(chemin):
    """src/shared/data/X.lua -> (ReplicatedStorage/Shared/data/X, ModuleScript)."""
    if chemin == "src/server/init.server.lua":
        return "ServerScriptService/Server", "Script"
    if chemin == "src/client/init.client.lua":
        return "StarterPlayer/StarterPlayerScripts/Client", "LocalScript"
    sans = re.sub(r"(/init)?\.lua$", "", chemin)
    for source, cible in (
        ("src/shared", "ReplicatedStorage/Shared"),
        ("src/server", "ServerScriptService/Server"),
        ("src/client", "StarterPlayer/StarterPlayerScripts/Client"),
    ):
        if sans.startswith(source + "/"):
            return cible + sans[len(source):], "ModuleScript"
    raise SystemExit("chemin inattendu : " + chemin)


def alleger(texte):
    """Retire retraits, lignes vides et commentaires de ligne entière (l'entête --! reste)."""
    lignes = [ligne.strip() for ligne in texte.split("\n")]
    return "\n".join(x for x in lignes if x and (x.startswith("--!") or not x.startswith("--"))) + "\n"


def decouper(chemin, texte):
    """Table de données trop longue : ses entrées de premier niveau vont dans des modules enfants, réunis ici."""
    m = re.search(r"^return \{\n(.*)\n\}\s*$", texte, re.S | re.M)
    if not m or not re.match(r"\s*(--[^\n]*\n\s*)*return \{", texte):
        raise SystemExit(f"{chemin} : trop long et pas découpable ({len(texte)} caractères)")
    entrees = [e for e in re.split(r"\n(?=\t[\w\[])", m.group(1)) if e.strip()]
    parts, courant = [], []
    for e in entrees:
        courte = alleger(e).rstrip("\n")
        if courant and sum(map(len, courant)) + len(courte) > MAX_SCRIPT - 5000:
            parts.append(courant)
            courant = []
        courant.append(courte)
    parts.append(courant)
    principal = (
        "--!nocheck\n-- Réuni à l'envoi (envoyer_code.py) : le fichier d'origine dépasse la limite de Roblox.\n"
        "local tout = {}\n"
        f"for i = 1, {len(parts)} do\n\tfor cle, valeur in require(script[\"Partie\" .. i]) do\n"
        "\t\ttout[cle] = valeur\n\tend\nend\nreturn tout\n"
    )
    return principal, ["--!nocheck\nreturn {\n" + "\n".join(p) + "\n}\n" for p in parts]


def preparer(profil):
    liste = json.loads(
        subprocess.run(
            ["lune", "run", "tools/demarrage/lister", profil],
            cwd=RACINE, check=True, capture_output=True, encoding="utf-8",
        ).stdout
    )
    modules, transformes = [], []
    chemins = [m["chemin"] for m in liste["modules"]]
    for chemin in chemins:
        cible, classe = destination(chemin)
        texte = lire(chemin)
        if "\r" in texte:
            raise SystemExit(chemin + " : fins de ligne Windows")
        if len(texte.encode()) > MAX_SCRIPT:
            court = alleger(texte)
            transformes.append(chemin)
            if len(court.encode()) <= MAX_SCRIPT:
                texte = court
            else:
                texte, parts = decouper(chemin, texte)
                for i, p in enumerate(parts, 1):
                    modules.append({"chemin": f"{cible}/Partie{i}", "classe": "ModuleScript", "source": p})
        modules.append({"chemin": cible, "classe": classe, "source": texte})
    if "src/server/persistence/DataService.lua" in chemins:
        base = "ServerScriptService/ServerPackages"
        modules.append({"chemin": base + "/ProfileStore", "classe": "ModuleScript",
                        "source": lire("ServerPackages/ProfileStore.lua")})
        modules.append({"chemin": base + "/_Index/lm-loleris_profilestore@1.0.3/profilestore",
                        "classe": "ModuleScript", "source": lire(PROFILE_STORE).replace("\r\n", "\n")})
    for m in modules:
        if len(m["source"].encode()) > MAX_SCRIPT:
            raise SystemExit(m["chemin"] + " : encore trop long")
    # Les parents d'abord : un module qui a des enfants existe avant eux.
    modules.sort(key=lambda m: (m["chemin"].count("/"), m["chemin"]))
    return modules, transformes


def ecrire(profil, modules):
    dossier = os.path.join(RACINE, ".claude", "envoi", profil)
    os.makedirs(dossier, exist_ok=True)
    for nom in os.listdir(dossier):
        if re.fullmatch(r"lot_\d+\.json", nom):
            os.remove(os.path.join(dossier, nom))

    def poser(nom, contenu):
        with open(os.path.join(dossier, nom), "w", encoding="utf-8", newline="") as f:
            f.write(contenu)

    lots, courant, poids = [], [], 0
    for m in modules:
        n = len(m["source"].encode())
        if courant and poids + n > TAILLE_LOT:
            lots.append(courant)
            courant, poids = [], 0
        courant.append(m)
        poids += n
    lots.append(courant)
    for i, lot in enumerate(lots, 1):
        poser(f"lot_{i:02d}.json", json.dumps(lot, ensure_ascii=False))
    poser("manifeste.json", json.dumps({
        "profil": profil,
        "lots": len(lots),
        "modules": [{"chemin": m["chemin"], "classe": m["classe"], "taille": len(m["source"].encode())}
                    for m in modules],
    }, ensure_ascii=False))
    modele = lire("tools/studio/envoyer_code.luau")
    for nom, action in (("1_poser", "poser"), ("2_verifier", "verifier"), ("3_activer", "activer"),
                        ("retirer", "retirer")):
        poser(nom + ".luau", modele.replace("@ACTION@", action).replace("@PROFIL@", profil)
              .replace("@PORT@", str(PORT)))
    return dossier, len(lots)


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument("profil", choices=["balade", "val_daube"])  # « ancien » ne part jamais dans cette place
    a.add_argument("--servir", action="store_true")
    options = a.parse_args()
    modules, transformes = preparer(options.profil)
    dossier, lots = ecrire(options.profil, modules)
    controle = subprocess.run(["lune", "run", "tools/demarrage/controler_envoi", options.profil, *transformes],
                              cwd=RACINE, capture_output=True, encoding="utf-8")
    print(controle.stdout.strip() or controle.stderr.strip())
    if controle.returncode != 0:
        raise SystemExit("envoi refusé : le contrôle a échoué")
    total = sum(len(m["source"].encode()) for m in modules)
    print(f"{options.profil} : {len(modules)} modules, {total / 1e6:.2f} Mo, {lots} lots, dans {dossier}")
    if options.servir:
        gestionnaire = functools.partial(http.server.SimpleHTTPRequestHandler, directory=dossier)
        print(f"Studio peut lire http://127.0.0.1:{PORT}/ (Ctrl+C pour arrêter)")
        http.server.ThreadingHTTPServer(("127.0.0.1", PORT), gestionnaire).serve_forever()


if __name__ == "__main__":
    main()
