"""Val d'Aube et Marches Sylvestres : lieux de l'histoire et campagne (domaine val_daube_nature).

    sh tools/blender/file4.sh art/blender/carte/val_daube_nature.py -- --lot colosse            exporte un lot
    ... -- --only cloture_droite,meule_a        seulement ces modèles
    ... -- --vue colosse                        rendus de contrôle (dossier --dans, par défaut art/preview/carte)
Lots : colosse, aube (tour, ferme, pont), lueurs, voiture, sylve. Rendus lus depuis les GLB. Contrôle : val_daube_nature_controle.py.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import val_daube_nature_socle as S  # noqa: E402

A = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []


def opt(n, d=None):
    return A[A.index(n) + 1] if n in A else d


def lot_colosse(only):
    import val_daube_nature_colosse as K
    b = ["prairie_vallonnee", "bocage_agricole"]
    notes = "Colosse tombé, partie {} : cinq modèles partagent la même origine (haut, bas, tete, main_fermee ou main_ouverte), à poser au même endroit (x -100, z 7450)."
    for g in ("haut", "bas", "tete"):
        if not only or f"colosse_{g}" in only:
            S.vider()
            S.exporter(K.modele_tombe(g), b, notes.format(g), usage="unique, repère géant", repere_de="colosse")
    for o in (False, True):
        n = "main_ouverte" if o else "main_fermee"
        if not only or f"colosse_{n}" in only:
            S.vider()
            S.exporter(K.modele_main(o), b, notes.format(n), usage="unique, repère géant", repere_de="colosse")


def lot_debout(only):
    """Pose `debout`, pour le Jardin des Idoles : pas exportée par défaut (--lot debout --sortie <dossier>)."""
    import val_daube_nature_colosse as K
    for g in K.GROUPES:
        S.vider()
        S.exporter(K.modele_debout(g), ["jungle"], "Colosse debout, bras ouverts, même repère pour les quatre parties.", repere_de="colosse_debout")


LOTS = {"colosse": lot_colosse}
for nom in ("lieux", "lueurs", "voiture", "sylve", "campagne"):
    try:
        m = __import__(f"val_daube_nature_{nom}")
        LOTS.update(m.LOTS)
    except ModuleNotFoundError:
        pass

if __name__ == "__main__":
    S.SORTIE = opt("--sortie", S.SORTIE)
    only = set(opt("--only").split(",")) if "--only" in A else None
    if "--lot" in A or not {"--vue", "--planche"} & set(A):
        for l in (opt("--lot").split(",") if "--lot" in A else LOTS):
            {**LOTS, "debout": lot_debout}[l](only)
    if "--vue" in A:
        import val_daube_nature_vues as VUES
        VUES.faire(opt("--vue").split(","), opt("--dans"))
    if "--planche" in A:
        import val_daube_nature_vues as VUES
        VUES.planche_vues(opt("--planche").split(","), opt("--dans"))
