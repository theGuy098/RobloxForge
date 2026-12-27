"""Refait le plan d'un lieu : python tools/plans_villes/fabriquer.py hautepine [...]   (ou « tout »)

Écrit docs/plans_villes/<lieu>/plan.json, plan.png et plan.md. Le contrôle passe avant l'image : s'il reste une erreur,
l'image est faite quand même (pour voir le défaut) et le programme finit en 1.
"""
import importlib
import json
import pathlib
import sys

import controle
import dessin
import moteur
import texte

SORTIE = controle.RACINE / "docs/plans_villes"
# Les huit autres lieux sont dessinés par Studio.
LIEUX = ("hautepine", "croquevase", "selvent", "cantelame", "feuillancre", "dernier_feu")


def sortir(v, dossier, image=True):
    f = SORTIE / dossier
    f.mkdir(parents=True, exist_ok=True)
    moteur.ecrire(f / "plan.json", v.donnees())
    d = json.loads((f / "plan.json").read_text(encoding="utf-8"))
    p = controle.Plan(d, d.get("releve") or d["ville"])
    E, A, s = controle.controler(p)
    print(f"== {v.nom} : {len(E)} erreur(s), {len(A)} avis ;", {k: q for k, q in s.items() if k != "vues"})
    print("   vues :", ", ".join(f"{q['repere']} {q['distance']} ({100 * q['part']:.0f} %)" for q in s["vues"]))
    for g, t in E[:40]:
        print("   ERREUR", g, ":", t)
    for g, t in A[:6]:
        print("   avis", g, ":", t)
    (f / "plan.md").write_text(texte.page(d, s, A), encoding="utf-8", newline="")
    if image:
        dessin.dessiner(d, f / "plan.png")
    return len(E)


def main():
    noms = [a for a in sys.argv[1:] if not a.startswith("-")]
    noms = LIEUX if noms == ["tout"] else noms
    mauvais = 0
    for n in noms:
        nom, _, sous = n.partition("/")
        r = importlib.import_module(f"villes.{nom}").dessiner(*([sous] if sous else []))
        for v, dossier in (r if isinstance(r, list) else [(r, nom)]):
            mauvais += sortir(v, dossier, "--sans-image" not in sys.argv)
    return 1 if mauvais else 0


if __name__ == "__main__":
    raise SystemExit(main())
