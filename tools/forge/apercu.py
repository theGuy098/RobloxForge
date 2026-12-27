"""Planches des gestes de la forge (simulation : blocs, sans textures ni lumière du jeu).
Usage : python tools/forge/apercu.py <fichier.json> <dossier>"""
import json, os, sys
# dessiner.py lance son programme à la lecture : on ne prend que ses fonctions.
source = open(os.path.join(os.path.dirname(__file__), "..", "apercus", "dessiner.py"), encoding="utf8").read()
dessiner = {"__name__": "dessiner"}
exec(source[: source.rindex("main()")].rsplit("\nif __name__", 1)[0], dessiner)
data = json.load(open(sys.argv[1]))
os.makedirs(sys.argv[2], exist_ok=True)
for nom, geste in data.items():
    dessiner["sheet"]("forge_" + nom, geste, sys.argv[2])
