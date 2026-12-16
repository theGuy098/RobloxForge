"""Simulation Monte Carlo des taux de classes (99 / 0,6 / 0,3 / 0,1).

1. Tirage direct : 10 millions de tirages, chaque rareté doit tomber à ± 0,05 point.
2. Répartition à l'intérieur d'une rareté : uniforme entre les classes.
3. Population : le budget de quêtes (1 par semaine pour 50 joueurs actifs) et la
   probabilité de livre par quête donnent-ils ~1 % de détenteurs non communs ?
"""

from __future__ import annotations

import sys

import numpy as np

from formules import P, RAPPORTS

N_TIRAGES = 10_000_000
GRAINE = 20261209
C = P["classes"]
RARETES = ["commune", "rare", "epique", "legendaire"]


def tirage_direct(rng: np.random.Generator) -> list[str]:
    lignes = ["## 1. Tirage direct (10 000 000 de tirages)", ""]
    poids = np.array([C["poids_tirage"][r] for r in RARETES])
    cumul = np.cumsum(poids)
    cumul[-1] = 1.0
    tirages = np.searchsorted(cumul, rng.random(N_TIRAGES), side="right")
    comptes = np.bincount(tirages, minlength=4)
    lignes += ["| Rareté | Cible | Obtenu | Écart (points) | Verdict |", "|---|---|---|---|---|"]
    ok = True
    for i, r in enumerate(RARETES):
        cible = poids[i] * 100
        obtenu = comptes[i] / N_TIRAGES * 100
        ecart = obtenu - cible
        bon = abs(ecart) <= C["tolerance_points"]
        ok &= bon
        lignes.append(f"| {r} | {cible:.2f} % | {obtenu:.4f} % | {ecart:+.4f} | {'OK' if bon else 'ÉCHEC'} |")
    lignes.append("")
    lignes.append(f"Graine {GRAINE}, tolérance ± {C['tolerance_points']} point.")
    lignes.append("")
    if not ok:
        raise SystemExit("Taux de classes hors tolérance")
    return lignes


def repartition_interne(rng: np.random.Generator) -> list[str]:
    lignes = ["## 2. Probabilité par classe (tirage uniforme dans la rareté)", ""]
    lignes += ["| Rareté | Classes | Probabilité par classe |", "|---|---|---|"]
    for r in RARETES:
        n = C["nombre"][r]
        lignes.append(f"| {r} | {n} | {C['poids_tirage'][r] / n * 100:.4f} % |")
    # vérification empirique de l'uniformité (rare : 20 classes)
    n = C["nombre"]["rare"]
    tirages = rng.integers(0, n, 2_000_000)
    freq = np.bincount(tirages, minlength=n) / len(tirages)
    ecart_max = float(np.max(np.abs(freq - 1 / n)) * 100)
    lignes += ["", f"Uniformité (classes rares, 2 000 000 de tirages) : écart max {ecart_max:.4f} point.", ""]
    return lignes


def population(rng: np.random.Generator) -> list[str]:
    lignes = ["## 3. Population : budget de quêtes et détenteurs non communs", ""]
    serveurs = 200_000
    semaines = 208
    joueurs = C["joueurs_actifs_par_quete"]
    lam_quetes = joueurs / C["joueurs_actifs_par_quete"] * C["quetes_par_semaine_et_par_groupe"]
    q = C["probabilite_livre_par_quete"]
    duree = C["duree_detention_moyenne_semaines"]
    livres = rng.poisson(lam_quetes * q * semaines, serveurs)
    total = int(livres.sum())
    naissance = rng.uniform(0, semaines, total)
    vie = rng.exponential(duree, total)
    vivant = (naissance + vie) > semaines
    # répartition des raretés conditionnelle aux non communes
    poids_nc = np.array([C["poids_tirage"][r] for r in RARETES[1:]])
    poids_nc = poids_nc / poids_nc.sum()
    rarete_livre = rng.choice(3, total, p=poids_nc)
    detenteurs = np.bincount(rarete_livre[vivant], minlength=3) / (serveurs * joueurs) * 100
    lignes += [
        f"Modèle : {serveurs} serveurs de {joueurs} joueurs actifs, {semaines} semaines, "
        f"{lam_quetes:.0f} quête(s) rare(s) par semaine, livre de classe dans {q * 100:.1f} % des quêtes, "
        f"détention moyenne {duree} semaines.",
        "",
        "| Rareté | Part des joueurs détenteurs | Cible |",
        "|---|---|---|",
    ]
    for i, r in enumerate(RARETES[1:]):
        lignes.append(f"| {r} | {detenteurs[i]:.3f} % | {C['poids_tirage'][r] * 100:.1f} % |")
    lignes.append(f"| **total non commun** | **{detenteurs.sum():.3f} %** | 1,0 % |")
    lignes.append("")
    if not 0.8 <= detenteurs.sum() <= 1.2:
        raise SystemExit("Détenteurs non communs hors de la plage 0,8 à 1,2 %")
    return lignes


def main() -> None:
    rng = np.random.default_rng(GRAINE)
    rapport = ["# Rapport : taux de classes", ""]
    rapport += tirage_direct(rng)
    rapport += repartition_interne(rng)
    rapport += population(rng)
    RAPPORTS.mkdir(exist_ok=True)
    (RAPPORTS / "classes.md").write_text("\n".join(rapport), encoding="utf-8")
    print("\n".join(rapport))


if __name__ == "__main__":
    sys.exit(main())
