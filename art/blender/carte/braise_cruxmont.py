"""Chantier braise_cruxmont : Porte de Braise, Brasillon, Cruxmont, Forge ancienne d'Ardent, Nid du Phénix.

Usage (depuis la racine) :
    sh tools/blender/file4.sh art/blender/carte/braise_cruxmont.py -- --only porte_braise_fermee --no-render
    sh tools/blender/file4.sh art/blender/carte/braise_cruxmont.py -- --lot 2 --no-render
    sh tools/blender/file4.sh art/blender/carte/braise_cruxmont.py -- --vue porte_fermee,brasillon_ville
Options : --only a,b · --lot n · --no-export · --no-render · --vue v1,v2 · --fast · --sortie <dossier> · --liste
Les vues relisent les GLB exportés : ce qu'on voit est ce qui est livré. Contrôle : braise_cruxmont_controle.py.
"""
import importlib
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import braise_cruxmont_kit as K  # noqa: E402

for _n in ("porte", "brasillon", "cruxmont", "anciens", "petits", "vues"):
    if os.path.exists(os.path.join(K.ICI, f"braise_cruxmont_{_n}.py")):
        importlib.import_module(f"braise_cruxmont_{_n}")


def main():
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    val = lambda n, d="": a[a.index(n) + 1] if n in a else d  # noqa: E731
    if "--liste" in a:
        print("\n".join(K.MODELES))
        return
    noms = [s for s in val("--only").split(",") if s]
    if val("--lot"):
        noms += [n for n, d in K.MODELES.items() if str(d["lot"]) in val("--lot").split(",")]
    vues = [s for s in val("--vue").split(",") if s]
    if not noms and not vues:
        noms = list(K.MODELES)
    inconnus = [n for n in noms if n not in K.MODELES]
    assert not inconnus, f"modèles inconnus : {inconnus}"
    if "--no-export" not in a and noms:
        K.exporter(noms)
    if "--no-render" not in a:
        import braise_cruxmont_vues as W
        dossier = val("--sortie", K.APERCU)
        os.makedirs(dossier, exist_ok=True)
        for v in vues:
            W.vue(v, dossier)
        if noms and not vues:
            W.fiches(noms, dossier)


main()
