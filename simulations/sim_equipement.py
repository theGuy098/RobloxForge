"""Simulation Monte Carlo des raretés d'équipement (99 / 0,8 / 0,19 / 0,01) et de la forge.

1. Taux de base : 10 millions de tirages à ± 0,05 point.
2. Modulation par le niveau de forge : plus de raretés hautes quand le forgeron monte.
"""

from __future__ import annotations

import sys

import numpy as np

from formules import P, RAPPORTS, poids_equipement

GRAINE = 20261210
E = P["equipement"]
RARETES = ["commun", "rare", "epique", "legendaire"]


def tirer(rng: np.random.Generator, poids: dict[str, float], n: int) -> np.ndarray:
    cumul = np.cumsum([poids[r] for r in RARETES])
    cumul[-1] = 1.0
    return np.bincount(np.searchsorted(cumul, rng.random(n), side="right"), minlength=4) / n * 100


def main() -> None:
    rng = np.random.default_rng(GRAINE)
    rapport = ["# Rapport : raretés d'équipement et forge", "", "## 1. Taux de base (10 000 000 de tirages, forge 0)", ""]
    n = 10_000_000
    obtenu = tirer(rng, poids_equipement(0), n)
    rapport += ["| Rareté | Cible | Obtenu | Écart (points) | Verdict |", "|---|---|---|---|---|"]
    ok = True
    for i, r in enumerate(RARETES):
        cible = E["poids_base"][r] * 100
        ecart = obtenu[i] - cible
        bon = abs(ecart) <= E["tolerance_points"]
        ok &= bon
        rapport.append(f"| {r} | {cible:.2f} % | {obtenu[i]:.4f} % | {ecart:+.4f} | {'OK' if bon else 'ÉCHEC'} |")
    rapport.append("")
    if not ok:
        raise SystemExit("Taux d'équipement de base hors tolérance")

    rapport += ["## 2. Modulation par le niveau de forge effectif (5 000 000 de tirages par ligne)", ""]
    rapport += ["| Forge effective | Commun | Rare | Épique | Légendaire |", "|---|---|---|---|---|"]
    forge_prec: int | None = None
    croissant = True
    for forge in (0, 25, 50, 100, 200, 400, 1000):
        t = tirer(rng, poids_equipement(forge), 5_000_000)
        rapport.append(f"| {forge} | {t[0]:.3f} % | {t[1]:.3f} % | {t[2]:.4f} % | {t[3]:.4f} % |")
        if forge_prec is not None:
            # compare les poids exacts (pas les estimations) pour éviter le bruit
            croissant &= all(poids_equipement(forge)[r] >= poids_equipement(forge_prec)[r] for r in RARETES[1:])
        forge_prec = forge
    rapport += ["", f"Poids théoriques croissants avec la forge pour rare, épique et légendaire : {'oui' if croissant else 'NON'}.", ""]
    if not croissant:
        raise SystemExit("Les raretés hautes ne croissent pas avec la forge")

    rapport += ["## 3. Effet de la classe du forgeron (forge 100)", ""]
    rapport += ["| Classe | Bonus de forge | Forge effective | Rare | Épique | Légendaire |", "|---|---|---|---|---|---|"]
    for nom, bonus in E["bonus_classe_forge"].items():
        p = poids_equipement(100 + bonus)
        rapport.append(f"| {nom} | +{bonus} | {100 + bonus} | {p['rare'] * 100:.3f} % | {p['epique'] * 100:.4f} % | {p['legendaire'] * 100:.4f} % |")
    rapport.append("")
    RAPPORTS.mkdir(exist_ok=True)
    (RAPPORTS / "equipement.md").write_text("\n".join(rapport), encoding="utf-8")
    print("\n".join(rapport))


if __name__ == "__main__":
    sys.exit(main())
