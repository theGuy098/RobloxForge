"""lots_village.py pour les livraisons de Mareval : leur manifeste écrit « categorie: vantail » là où l'importeur lit « type ».

    python tools/carte/villes/cote_lots.py preparer cote_9 mareval_ville/mareval_forge ...   (mêmes commandes que lots_village.py)
"""
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))
import importer_modeles as imp  # noqa: E402
import lots_village as lots  # noqa: E402

lire = imp.manifeste.__wrapped__


def manifeste(domaine, connus={}):  # noqa: B006
    if domaine not in connus:
        d = lire(domaine)
        noms = sorted((m["nom"] for m in d["modeles"] if m.get("categorie") not in ("vantail", "interieur")), key=len)
        for m in d["modeles"]:
            if m.get("categorie") == "vantail" and not m.get("vantail_de"):
                m["vantail_de"] = next((n for n in reversed(noms) if m["nom"].startswith(n + "_")), "?")
        connus[domaine] = d
    return connus[domaine]


imp.manifeste = manifeste

if __name__ == "__main__":
    raise SystemExit(lots.main())
