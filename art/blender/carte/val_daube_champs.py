"""Campagne du Val d'Aube (domaine val_daube_champs) : modules qui se raccordent, meules et outils, parcelles.

sh tools/blender/file4.sh art/blender/carte/val_daube_champs.py -- --lot 1 [--only nom,nom] [--no-build]
                                                                    [--vues nom,nom | --no-render]
Modules : longueurs 16 et 32 studs, bouts nets, 3 studs enterrés (manifeste : niveau_sol).
"""
import importlib
import os
import subprocess
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, ICI)
import val_daube_champs_kit as K  # noqa: E402


def opt(n, d=None):
    a = sys.argv
    return a[a.index(n) + 1] if n in a else d


def main():
    lot = int(opt("--lot", "1"))
    mod = importlib.import_module(f"val_daube_champs_lot{lot}")
    seuls = opt("--only")
    if "--no-build" not in sys.argv:
        for nom, f in mod.MODELES.items():
            if not seuls or nom in seuls.split(","):
                f()
    if "--no-render" in sys.argv:
        return
    dossier = os.path.join(K.BROUILLON, f"lot{lot}")
    os.makedirs(dossier, exist_ok=True)
    vues = opt("--vues")
    for nom, f in mod.VUES.items():
        if not vues or nom in vues.split(","):
            f(os.path.join(dossier, nom + ".png"))
            print("VUE", nom, flush=True)
    vl = [(n, os.path.join(dossier, n + ".png")) for n in mod.VUES]  # PIL : hors de Blender
    code = f"import sys; sys.path.insert(0, {ICI!r}); from val_daube_champs_planche import planche; planche({vl!r}, {os.path.join(K.S.APERCU, f'val_daube_champs_lot{lot}.png')!r})"
    subprocess.run(["python3", "-c", code], check=True)


main()
