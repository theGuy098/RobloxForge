"""Sert le projet à Studio depuis une copie miroir, pour que Rojo ne plante plus.

Rojo 7.7.1 plante quand un fichier apparaît puis disparaît dans un dossier surveillé (écriture par fichier temporaire
des éditeurs, `sed -i`...). Ici, Rojo surveille .claude/rojo_miroir ; ce programme y recopie chaque seconde les
fichiers modifiés, une fois stables, par écriture directe. Il relance aussi Rojo s'il s'arrête.
Arrêt : créer .claude/STOP_ROJO.
"""
import json
import os
import subprocess
import sys
import time

RACINE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MIROIR = os.path.join(RACINE, ".claude", "rojo_miroir")
PROJET = "fusion.project.json"
STOP = os.path.join(RACINE, ".claude", "STOP_ROJO")
JOURNAL = os.path.join(RACINE, ".claude", "rojo_redemarrages.log")
STABLE = 0.8  # secondes sans modification avant de recopier : un fichier en cours d'écriture n'est jamais lu
IGNORES = (".tmp", ".neuf", "~", ".swp", ".bak")


def chemins(noeud, sortie):
    if isinstance(noeud, dict):
        for cle, valeur in noeud.items():
            if cle == "$path":
                sortie.append(valeur if isinstance(valeur, str) else valeur["optional"])
            else:
                chemins(valeur, sortie)
    return sortie


def ignore(nom):
    return ".tmp." in nom or nom.endswith(IGNORES) or (nom.startswith("sed") and "." not in nom)


def releve(base, sources):
    fichiers = {}
    for source in sources:
        plein = os.path.join(base, source)
        if os.path.isfile(plein):
            candidats = [plein]
        else:
            candidats = [os.path.join(d, f) for d, _, fs in os.walk(plein) for f in fs if not ignore(f)]
        for c in candidats:
            try:
                st = os.stat(c)
            except OSError:
                continue
            fichiers[os.path.relpath(c, base)] = (st.st_mtime_ns, st.st_size)
    return fichiers


def synchroniser(sources, connus):
    maintenant = time.time_ns()
    actuels = releve(RACINE, sources + [PROJET])
    copies = 0
    for rel, marque in actuels.items():
        if connus.get(rel) == marque or maintenant - marque[0] < STABLE * 1e9:
            continue
        try:
            with open(os.path.join(RACINE, rel), "rb") as f:
                contenu = f.read()
        except OSError:
            continue
        cible = os.path.join(MIROIR, rel)
        try:
            with open(cible, "rb") as f:
                pareil = f.read() == contenu
        except OSError:
            pareil = False
        if not pareil:
            os.makedirs(os.path.dirname(cible), exist_ok=True)
            with open(cible, "wb") as f:
                f.write(contenu)
            copies += 1
        connus[rel] = marque
    for rel in [r for r in connus if r not in actuels]:
        # Absent deux relevés de suite : vraiment supprimé, et non en cours de remplacement.
        time.sleep(0.3)
        if not os.path.exists(os.path.join(RACINE, rel)):
            try:
                os.remove(os.path.join(MIROIR, rel))
            except OSError:
                pass
            connus.pop(rel)
    return copies


def orphelins(sources):
    """Au démarrage : retire du miroir ce qui n'existe plus dans le dépôt."""
    actuels = releve(RACINE, sources + [PROJET])
    for rel in releve(MIROIR, sources + [PROJET]):
        if rel not in actuels:
            os.remove(os.path.join(MIROIR, rel))


def main():
    with open(os.path.join(RACINE, PROJET), encoding="utf-8") as f:
        sources = chemins(json.load(f)["tree"], [])
    connus = {}
    print("miroir :", synchroniser(sources, connus), "fichiers copiés,", len(connus), "suivis", flush=True)
    orphelins(sources)
    if "--une-fois" in sys.argv:
        return
    rojo = None
    while not os.path.exists(STOP):
        if rojo is None or rojo.poll() is not None:
            if rojo is not None:
                with open(JOURNAL, "a", encoding="utf-8") as f:
                    f.write(time.strftime("%F %T") + " Rojo arrêté : redémarrage\n")
                time.sleep(2)
            rojo = subprocess.Popen(["rojo", "serve", PROJET, "--port", "34872"], cwd=MIROIR)
        try:
            synchroniser(sources, connus)
        except Exception as erreur:  # le miroir ne doit jamais s'arrêter pour un fichier illisible
            print("synchronisation :", erreur, flush=True)
        time.sleep(1)
    rojo.terminate()


if __name__ == "__main__":
    main()
