"""Production du domaine cote_port : architecture de la Côte des Brisants.

    sh tools/blender/file4.sh art/blender/carte/cote_port.py -- --lot 1 [--only a,b] [--sans-lod]
    sh tools/blender/file4.sh art/blender/carte/cote_port.py -- --scene rue [--ech 16] [--sortie /chemin.png]
    python3 -I art/blender/carte/cote_port_controle.py          (relecture des GLB, sans Blender)

Construire (--lot, --only, --tout) et rendre (--scene) sont deux lancements séparés : les rendus relisent les GLB exportés.
"""
import importlib
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cote_port_outils as O  # noqa: E402

MODELES = []
for _m in ("cote_port_registre",):
    MODELES += importlib.import_module(_m).MODELES


def main():
    arg = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []

    def val(n, d=None):
        return arg[arg.index(n) + 1] if n in arg else d
    os.makedirs(O.OUT, exist_ok=True)
    noms = [m["nom"] for m in MODELES]
    assert len(set(noms)) == len(noms), "noms en double"
    only = set((val("--only") or "").split(",")) - {""}
    assert only <= set(noms), only - set(noms)
    lot = val("--lot")
    if only or lot or "--tout" in arg:
        fiches = []
        for m in MODELES:
            if (only and m["nom"] not in only) or (lot and str(m["lot"]) != lot):
                continue
            fiches.append(O.produire(m, "--sans-lod" in arg))
            O.manifeste(fiches, noms)
        print(f"== {len(fiches)} modèles, {sum(f['triangles']['total'] for f in fiches)} triangles")
    if val("--scene"):
        import cote_port_scenes
        cote_port_scenes.rendre(val("--scene"), val("--sortie"), int(val("--ech", 12)))


if __name__ == "__main__":
    main()
