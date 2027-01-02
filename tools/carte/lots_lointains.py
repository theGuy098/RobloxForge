"""Réunit les versions lointaines (LOD) des villes en quelques envois, comme lots_village.py le fait pour les modèles
entiers. Chaque lot : un grand .glb (les maillages, pièces « <fichier>_LODn__<pièce> ») et un .rbxm (noms, repères,
couleurs et matières). Dans Studio, tools/studio/installer_lointains.luau les range dans
ReplicatedStorage.ModelesLointains.lod1 et lod2. Aucun numéro d'envoi n'est nécessaire avec l'importateur 3D.

    python3 tools/carte/lots_lointains.py          vérifie les noms et repères, puis écrit art/export/envoi/loin/
"""
import json
import pathlib
import subprocess
import sys

import numpy as np

ICI = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(ICI))
import importer_modeles as imp
import lots_village as lv

R = imp.RACINE
SORTIE = R / "art/export/envoi/loin"
LISTE = R / "docs/plans_villes/villes_lointaines.json"
OCTETS_LOT = 17 * 1024 * 1024  # marge sous les 20 Mo d'un envoi
PRIORITE = ["mareval"]  # les villes posées d'abord ; les autres suivent par ordre de nom
ECART = 0.12  # part de la taille du modèle entier tolérée entre son centre et celui de sa version lointaine


def boite(pieces):
    bas = np.min([p["centre"] - p["taille"] / 2 for p in pieces.values()], 0)
    haut = np.max([p["centre"] + p["taille"] / 2 for p in pieces.values()], 0)
    return (bas + haut) / 2, haut - bas


def fiche(domaine, m, niveau, chemin):
    """Description d'une version lointaine, et ce qui cloche (liste vide : bon)."""
    pieces, erreurs = imp.pieces_glb(chemin)
    entier, _ = imp.pieces_glb(imp.CARTE / domaine / m["fichier"])
    (c, t), (ce, te) = boite(pieces), boite(entier)
    ecart = float(np.abs(c - ce).max() / max(te.max(), 1))
    douteux = False
    inconnus = {r.split("__")[-1] for r in pieces} - {r.split("__")[-1] for r in entier}
    if inconnus:
        erreurs.append(f"pièces absentes du modèle entier : {sorted(inconnus)}")
    if ecart > ECART or float(np.abs(t - te).max() / max(te.max(), 1)) > 3 * ECART:
        douteux = True
        erreurs.append(f"repère douteux : centre à {np.abs(c - ce).max():.1f} stud, taille {np.round(t, 1).tolist()} "
                       f"contre {np.round(te, 1).tolist()}")
    mat = imp.matieres(domaine, m)
    envers = imp.registre()["controles"].get(f"{domaine}/{m['fichier']}", {}).get("envers", [])
    liste = []
    for role, p in sorted(pieces.items()):
        nom = role.split("__")[-1]
        couleur, matiere, variante = mat.get(nom) or ([150, 150, 150], imp.MATIERES.get(nom, "SmoothPlastic"), None)
        fondu = (m.get("transparence") or {}).get(nom, -1)
        if nom == "Glass" and fondu < 0:
            fondu = 0.35
        liste.append({"nom": nom, "centre": p["centre"].tolist(), "taille": p["taille"].tolist(),
                      "couleur": list(couleur), "matiere": matiere, "variante": variante or "",
                      "double": nom in envers, "transparence": fondu})
    return {"nom": m["nom"], "niveau": niveau, "maillage": chemin.stem, "empreinte": imp.empreinte(chemin)[:12],
            "pieces": liste}, erreurs, douteux


def entrees():
    """[(ville, domaine, modèle, niveau, chemin)] sans doublon, villes posées d'abord."""
    villes = json.loads(LISTE.read_text(encoding="utf-8"))["villes"]
    modeles = {}
    for manifeste in sorted(imp.CARTE.glob("*/manifeste.json")):
        for m in imp.manifeste(manifeste.parent.name)["modeles"]:
            modeles.setdefault(m["nom"], (manifeste.parent.name, m))
    vus, sortie = set(), []
    for ville in PRIORITE + [v for v in sorted(villes) if v not in PRIORITE]:
        for nom, e in villes[ville]["envoi"].items():
            for niveau, f in ((1, e["lod1"]), (2, e["lod2"])):
                if f and f not in vus:
                    vus.add(f)
                    sortie.append((ville, *modeles[nom], niveau, R / f))
    return sortie


def decouper(liste):
    """Lots : la ville prioritaire seule, puis des villes entières tant que le fichier reste envoyable."""
    par_ville = {}
    for e in liste:
        par_ville.setdefault(e[0], []).append(e)
    lots, courant, poids = [], [], 0
    for ville, es in par_ville.items():
        p = sum(e[4].stat().st_size for e in es)
        if courant and (poids + p > OCTETS_LOT or courant[-1][0] in PRIORITE):
            lots.append(courant)
            courant, poids = [], 0
        for e in es:  # une ville plus grosse qu'un lot est coupée
            if courant and poids + e[4].stat().st_size > OCTETS_LOT:
                lots.append(courant)
                courant, poids = [], 0
            courant.append(e)
            poids += e[4].stat().st_size
    return lots + [courant] if courant else lots


def main():
    sys.stdout.reconfigure(encoding="utf-8", newline="")
    SORTIE.mkdir(parents=True, exist_ok=True)
    lv.SORTIE = SORTIE
    fautes, sommaire, ecartes, gardes = [], [], [], []
    # Une très lointaine qui ne ressemble plus à son modèle n'est pas envoyée : le jeu garde alors la lointaine.
    for e in entrees():
        if e[3] == 2 and fiche(*e[1:])[2]:
            ecartes.append(e[4].stem)
        else:
            gardes.append(e)
    for k, lot in enumerate(decouper(gardes), 1):
        villes = list(dict.fromkeys(e[0] for e in lot))
        nom = f"loin_{k:02d}"
        fiches = []
        for ville, domaine, m, niveau, chemin in lot:
            f, erreurs, _ = fiche(domaine, m, niveau, chemin)
            fautes += [f"{chemin.stem} : {x}" for x in erreurs]
            fiches.append(f)
        doubles = {(f["nom"], f["niveau"]) for f in fiches}
        if len(doubles) != len(fiches) or len({f["maillage"] for f in fiches}) != len(fiches):
            fautes.append(f"{nom} : deux modèles au même nom")
        p, poids = lv.fondre(nom, [str(e[4].relative_to(imp.CARTE)) for e in lot])
        imp.ecrire(SORTIE / f"{nom}.json", json.dumps(fiches, ensure_ascii=False))
        subprocess.run(["lune", "run", str(ICI / "ecrire_lointains.luau"), str(SORTIE / f"{nom}.json"),
                        str(SORTIE / f"{nom}.rbxm"), nom], check=True, stdin=subprocess.DEVNULL)
        sommaire.append({"lot": nom, "villes": villes, "mo": round(poids / 2**20, 1),
                         "lod1": sum(f["niveau"] == 1 for f in fiches), "lod2": sum(f["niveau"] == 2 for f in fiches),
                         "maillages": sum(len(f["pieces"]) for f in fiches)})
        print(sommaire[-1])
    imp.ecrire(SORTIE / "sommaire.json", json.dumps({"lots": sommaire, "ecartes": ecartes, "fautes": fautes}, ensure_ascii=False, indent=1))
    print("LOD1", sum(s["lod1"] for s in sommaire), "LOD2", sum(s["lod2"] for s in sommaire))
    print("écartés :", ecartes)
    print(f"{len(fautes)} point(s) à relire" + "".join("\n  " + x for x in fautes[:40]))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
