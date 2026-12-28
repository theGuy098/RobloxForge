"""Port-de-Mareval : douze maisons de plus et les services (criée, forge, écurie, hospice, poste de garde, maison d'Oreline).

    sh tools/blender/file4.sh art/blender/carte/mareval_ville.py -- --lot A [--only a,b]
    sh tools/blender/file4.sh art/blender/carte/mareval_ville.py -- --vues a,b          (brouillons, depuis les GLB)
    sh tools/blender/file4.sh art/blender/carte/mareval_ville.py -- --planche A
    python3 -I art/blender/carte/mareval_ville_controle.py                              (portes, marche, pièces)
"""
import importlib
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mareval_ville_outils as V  # noqa: E402

for _m in ("mareval_ville_maisons", "mareval_ville_services"):
    if os.path.exists(os.path.join(os.path.dirname(os.path.abspath(__file__)), _m + ".py")):
        importlib.import_module(_m)


def main():
    arg = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []

    def val(n, d=None):
        return arg[arg.index(n) + 1] if n in arg else d
    os.makedirs(V.SORTIE, exist_ok=True)
    os.makedirs(V.BROUILLON, exist_ok=True)
    only = set((val("--only") or "").split(",")) - {""}
    lot = val("--lot")
    if only or lot:
        noms = [m["nom"] for m in V.MODELES]
        n = 0
        for m in V.MODELES:
            if (only and m["nom"].removesuffix("_interieur") not in only) or (lot and m["lot"] != lot):
                continue
            r = V.produire(m)
            V.manifeste(r, noms)
            n += 1
        print(f"== {n} modèles")
    if val("--vues") or val("--planche"):
        import mareval_ville_vues as W
        W.vues(val("--vues"), val("--planche"), val("--cases"))


if __name__ == "__main__":
    main()
