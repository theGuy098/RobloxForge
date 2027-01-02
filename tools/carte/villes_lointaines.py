"""Fichiers LOD à envoyer pour chaque ville (client : controllers/VilleLodController, drapeau `villesLointaines`) et
gain calculé pour Port-de-Mareval. Lit les plans de pose et les manifestes ; n'écrit que la liste.

    python3 tools/carte/villes_lointaines.py     (sorties : docs/plans_villes/villes_lointaines.{json,md})
"""
import collections
import json
import math
import pathlib
import sys

ICI = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(ICI))
import importer_modeles as imp
import mareval_ville as mrv

R = imp.RACINE
PLANS = R / "docs/plans_villes"

MODELES = {}
for manifeste in sorted(imp.CARTE.glob("*/manifeste.json")):
    for m in imp.manifeste(manifeste.parent.name)["modeles"]:
        MODELES.setdefault(m["nom"], (manifeste.parent.name, m))


def noms_de(ville):
    """Nombre de poses de chaque modèle dans une ville."""
    compte = collections.Counter()
    if ville in ("mareval", "anse"):
        plan = R / f"art/export/envoi/cote/{ville}_plan.json"
        compte.update(q["cle"].split("/")[1] for q in json.loads(plan.read_text(encoding="utf-8"))["poses"])
    pose = PLANS / ville / "pose.json"
    if ville != "mareval" and pose.exists():
        d = json.loads(pose.read_text(encoding="utf-8"))
        for cle in ("poses", "meubles", "arbres"):
            for e in d.get(cle, []):
                compte[e.split()[0] if isinstance(e, str) else e[0]] += 1
    texte = PLANS / ville / "poses.txt"
    if texte.exists():
        for ligne in texte.read_text(encoding="utf-8").splitlines():
            if ligne.split()[:1] and ligne.split()[0] in MODELES:
                compte[ligne.split()[0]] += 1
    return compte


def fichiers(nom):
    if nom not in MODELES:
        return None
    domaine, m = MODELES[nom]
    sortie = []
    for suffixe in ("_LOD1", "_LOD2"):
        f = imp.CARTE / domaine / m["fichier"].replace(".glb", suffixe + ".glb")
        sortie.append(str(f.relative_to(R)) if f.exists() else None)
    return sortie


def gain_mareval(echelle):
    """Triangles vus (pire direction) : tout proche, puis avec l'échange du client."""
    L = mrv.poses()
    lods = {p.nom: fichiers(p.nom) or [None, None] for p in L}
    sortie = {}
    for vue, oeil in mrv.VUES.items():
        pire = [0, 0]
        for cap in range(0, 360, 15):
            ux, uz = math.sin(math.radians(cap)), -math.cos(math.radians(cap))
            total = [0, 0]
            for p in L:
                dx, dz = p.x - oeil[0], p.z - oeil[1]
                d, r = math.hypot(dx, dz), math.hypot(p.emprise.a, p.emprise.b)
                if d > r and (dx * ux + dz * uz) < d * math.cos(math.radians(54)) - r:
                    continue
                entier = p.f["tris"][0] + p.f["dedans"]
                total[0] += entier
                bord = max(d - min(max(p.emprise.a, p.emprise.b), 60), 0)
                rang = 2 if bord > max(350 * echelle, 110) else 1 if bord > max(150 * echelle, 110) else 0
                if rang == 2 and not lods[p.nom][1]:
                    rang = 1
                if rang and not lods[p.nom][0] and not (rang == 2 and lods[p.nom][1]):
                    rang = 0
                total[1] += p.f["tris"][rang] if rang else entier
            pire = [max(a, b) for a, b in zip(pire, total)]
        sortie[vue] = pire
    return sortie


def main():
    villes, tous = {}, {1: set(), 2: set()}
    for dossier in sorted(PLANS.iterdir()):
        if not dossier.is_dir():
            continue
        compte = noms_de(dossier.name)
        if not compte:
            continue
        envoi, manque, inconnus = {}, [], []
        for nom in sorted(compte):
            f = fichiers(nom)
            if f is None:
                inconnus.append(nom)
            elif not f[0] and not f[1]:
                manque.append(nom)
            else:
                envoi[nom] = {"poses": compte[nom], "lod1": f[0], "lod2": f[1]}
                for rang in (1, 2):
                    if f[rang - 1]:
                        tous[rang].add(f[rang - 1])
        villes[dossier.name] = {"envoi": envoi, "sans_lod": manque, "hors_manifeste": inconnus}
    gains = {e: gain_mareval(e) for e in (1.0, 0.5)}
    (PLANS / "villes_lointaines.json").write_text(json.dumps(
        {"villes": villes, "gain_mareval": {str(k): v for k, v in gains.items()}}, ensure_ascii=False, indent=1),
        encoding="utf-8")
    md = ["# Versions lointaines : fichiers à envoyer par ville", "",
          "Généré par `tools/carte/villes_lointaines.py`. Dans la place : `ReplicatedStorage.ModelesLointains.lod1.<nom>` "
          "et `.lod2.<nom>` (Model, même nom et même repère que le modèle proche). Un fichier partagé ne s'envoie qu'une fois.",
          "", f"Total sans doublon : {len(tous[1])} fichiers LOD1, {len(tous[2])} fichiers LOD2."]
    for ville, v in villes.items():
        md += ["", f"## {ville} ({len(v['envoi'])} modèles)", ""]
        for nom, e in v["envoi"].items():
            faits = " + ".join(x.removeprefix("art/export/carte/") for x in (e["lod1"], e["lod2"]) if x)
            md.append(f"- `{nom}` : {faits}")
        if v["sans_lod"]:
            md += ["", "Sans version lointaine (reste proche) : " + ", ".join(v["sans_lod"]) + "."]
        if v["hors_manifeste"]:
            md += ["", "Hors manifeste des modèles de la carte : " + ", ".join(v["hors_manifeste"]) + "."]
    (PLANS / "villes_lointaines.md").write_text("\n".join(md) + "\n", encoding="utf-8")
    for ville, v in villes.items():
        print(ville, len(v["envoi"]), "à envoyer,", len(v["sans_lod"]), "sans LOD,", len(v["hors_manifeste"]), "hors manifeste")
    print(len(tous[1]), len(tous[2]))
    print(json.dumps(gains, ensure_ascii=False, indent=1))


if __name__ == "__main__":
    main()
