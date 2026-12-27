"""Rendus des arbres de la Côte et de givre : les outils de conifere_planche.py, pointés sur ce domaine.

    sh tools/blender/file4.sh art/blender/vegetation/cote_givre_planche.py -- <dossier_sortie> <vue> ...
    vues : pres:<nom> s60:<nom> s200:<nom> niveaux:<nom> bosquet deux_cents
    python3 art/blender/vegetation/cote_givre_planche.py <dossier> [...] <sortie.png>   (planche finale)
"""
import os
import sys
import tempfile

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, ICI)
import conifere_planche as cp  # noqa: E402

VEG = os.path.abspath(os.path.join(ICI, "..", "..", "export", "vegetation"))
# conifere_planche lit <VEG>/../carte/coniferes : une arborescence de liens lui présente ce domaine à cette place
FAUX = tempfile.mkdtemp(prefix="cote_givre_")
os.makedirs(os.path.join(FAUX, "vegetation"))
os.makedirs(os.path.join(FAUX, "carte"))
for n in ("rameaux_d.png", "ecorces_couleur.png", "ecorces_relief.png"):
    os.symlink(os.path.join(VEG, n), os.path.join(FAUX, "vegetation", n))
os.symlink(os.path.join(VEG, "..", "carte", "arbres_cote_givre"), os.path.join(FAUX, "carte", "coniferes"))
cp.VEG = os.path.join(FAUX, "vegetation")

if __name__ == "__main__":
    if "--" in sys.argv:
        a = sys.argv[sys.argv.index("--") + 1:]
        lire = cp.json.load

        def cadrer(f):  # le pin penché sort du cadre centré sur son pied : cadrage élargi, pour le rendu seulement
            man = lire(f)
            for m in man["modeles"]:
                if m["nom"] == "pin_maritime_penche":
                    m["taille"][0] *= 1.45
            return man

        cp.json.load = cadrer
        cp.rendre(a[0], a[1:])
    else:
        cp.assembler(sys.argv[1:-1], sys.argv[-1])
