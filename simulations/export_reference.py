"""Exporte les valeurs de référence que les modules Luau doivent reproduire exactement.

Usage : python simulations/export_reference.py  (à relancer si params.json change).
Le test tests/Consistency.spec.lua compare le Luau à ce fichier.
"""

from __future__ import annotations

import json
import sys

from formules import (
    ICI,
    P,
    base_stat,
    bonus_avancement,
    effet_activite,
    effet_combat,
    multiplicateur_ecart,
    points_max_par_stat,
    revenu_horaire,
    stat_avancement,
    valeur_stat,
    xp_par_monstre,
    xp_requise,
)

NIVEAUX_MAX = 1100
NIVEAUX_ECHANTILLON = [1, 2, 10, 50, 99, 100, 101, 200, 299, 300, 301, 500, 1000]


def construire() -> dict:
    e = P["economie"]
    return {
        "_commentaire": "Généré par simulations/export_reference.py. Ne pas modifier à la main.",
        "xpRequise": [xp_requise(n) for n in range(1, NIVEAUX_MAX + 1)],
        "xpParMonstre": {str(n): xp_par_monstre(n) for n in NIVEAUX_ECHANTILLON},
        "baseStat": {str(n): base_stat(n) for n in NIVEAUX_ECHANTILLON},
        "valeurStat": [
            {"niveau": n, "points": p, "valeur": valeur_stat(n, p)}
            for n in NIVEAUX_ECHANTILLON
            for p in (0, 10, 100)
        ],
        "pointsMax": {str(n): points_max_par_stat(n) for n in NIVEAUX_ECHANTILLON},
        "avancements": [
            {"n": n, "bonus": bonus_avancement(n), "stat": stat_avancement(n)} for n in range(1, 13)
        ],
        "ecart": [
            {"joueur": j, "monstre": m, "mult": multiplicateur_ecart(j, m)}
            for j, m in [(50, 50), (50, 40), (50, 39), (50, 30), (50, 10), (50, 1), (50, 51), (50, 60), (50, 90), (1, 200)]
        ],
        "reattribution": [
            {
                "niveau": n,
                "toutes": e["reattribution_complete_en_heures_de_farm"] * revenu_horaire(n),
                "une": e["reattribution_une_stat_en_heures_de_farm"] * revenu_horaire(n),
            }
            for n in (1, 50, 100, 300, 500)
        ],
        "effets": [
            {
                "points": p,
                "affinite": a,
                "combat": effet_combat(p, a),
                "activite": effet_activite(p, a, 0.25),
            }
            for p in (0, 50, 180, 540)
            for a in (0.4, 0.7, 1.0)
        ],
    }


def main() -> int:
    dossier = ICI / "reference"
    dossier.mkdir(exist_ok=True)
    (dossier / "progression_ref.json").write_text(
        json.dumps(construire(), indent=1, ensure_ascii=False) + "\n", encoding="utf-8", newline="\n"
    )
    print("référence écrite :", dossier / "progression_ref.json")
    return 0


if __name__ == "__main__":
    sys.exit(main())
