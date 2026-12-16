"""Maîtrise de catégorie d'arme, spécialisation d'arme et spécialisation de craft.

Vérifie :
- le temps total pour atteindre le niveau maximum colle aux cibles de params.json ;
- la puissance effective est croissante et le rapport maîtrise max / aucune maîtrise est assez grand
  pour qu'une arme non spécialisée ne tienne pas en PvP face à une arme spécialisée ;
- les seuils de capacités et du passif / ultime sont dans l'ordre.
"""

from __future__ import annotations

import sys

from formules import P, RAPPORTS

M = P["maitrise"]


def _poids(niveau: int) -> float:
    return (1 + (niveau - 1) / M["echelle_courbe"]) ** M["exposant_courbe"]


def heures_par_niveau(total_heures: float) -> list[float]:
    """Heures pour passer du niveau L au niveau L+1, L = 1..niveau_max-1, somme = total_heures."""
    poids = [_poids(n) for n in range(1, M["niveau_max"])]
    echelle = total_heures / sum(poids)
    return [w * echelle for w in poids]


def heures_cumulees(total_heures: float) -> list[float]:
    cumul, somme = [0.0], 0.0
    for h in heures_par_niveau(total_heures):
        somme += h
        cumul.append(somme)
    return cumul  # cumul[k] = heures pour atteindre le niveau k + 1


def puissance(maitrise: int, specialisation: int) -> float:
    part = (
        M["poids_maitrise"] * maitrise + M["poids_specialisation"] * specialisation
    ) / M["niveau_max"]
    return M["puissance_min"] + (1 - M["puissance_min"]) * part


def niveau_apres(heures: float, total_heures: float) -> int:
    cumul = heures_cumulees(total_heures)
    niveau = 1
    for k, c in enumerate(cumul):
        if heures >= c:
            niveau = k + 1
    return niveau


def tableau_temps() -> list[str]:
    lignes = ["## Temps de jeu par niveau", "", "| Niveau | Maîtrise (h cumulées) | Spécialisation arme (h) | Spécialisation craft (h) |", "|---|---|---|---|"]
    cm = heures_cumulees(M["heures_maitrise_categorie"])
    cs = heures_cumulees(M["heures_specialisation_arme"])
    cc = heures_cumulees(M["heures_specialisation_craft"])
    for n in (1, 10, 25, 30, 45, 60, 70, 90, 100):
        lignes.append(f"| {n} | {cm[n - 1]:.1f} | {cs[n - 1]:.1f} | {cc[n - 1]:.1f} |")
    lignes.append("")
    return lignes


def tableau_puissance() -> list[str]:
    lignes = ["## Puissance effective selon la progression", "", "| Heures sur l'arme | Maîtrise | Spécialisation | Puissance | Rapport à l'état initial |", "|---|---|---|---|---|"]
    base = puissance(1, 1)
    for h in (0, 5, 10, 20, 40, 60, 100):
        m = niveau_apres(h, M["heures_maitrise_categorie"])
        s = niveau_apres(h, M["heures_specialisation_arme"])
        pw = puissance(m, s)
        lignes.append(f"| {h} | {m} | {s} | {pw:.3f} | x{pw / base:.2f} |")
    lignes.append("")
    return lignes


def tableau_parcours() -> list[str]:
    s, m = M["heures_specialisation_arme"], M["heures_maitrise_categorie"]
    n = M["nombre_armes"]
    lignes = [
        "## Parcours d'un joueur",
        "",
        f"- Première arme au maximum : {s} h de jeu avec elle (la maîtrise de catégorie est finie à {m} h).",
        f"- Deuxième arme de la même catégorie : {s} h, mais elle démarre avec la maîtrise acquise "
        f"(puissance de départ {puissance(M['niveau_max'], 1):.3f} au lieu de {puissance(1, 1):.3f}).",
        f"- Arme d'une autre catégorie : {s} h, avec une maîtrise de départ à 1.",
        f"- Spécialiser les {n} armes : {n * s:,.0f} h (objectif de fin de jeu, jamais atteint par un joueur normal).",
        f"- Spécialisation de craft par type d'objet : {M['heures_specialisation_craft']} h.",
        "",
    ]
    return lignes


def verifier() -> list[str]:
    erreurs: list[str] = []
    for nom, total in (
        ("maîtrise", M["heures_maitrise_categorie"]),
        ("spécialisation arme", M["heures_specialisation_arme"]),
        ("spécialisation craft", M["heures_specialisation_craft"]),
    ):
        obtenu = heures_cumulees(total)[-1]
        if abs(obtenu - total) > 0.01 * total:
            erreurs.append(f"{nom} : {obtenu:.2f} h au lieu de {total} h")
    rapport = puissance(M["niveau_max"], M["niveau_max"]) / puissance(1, 1)
    if rapport < M["rapport_min_max_sur_zero"]:
        erreurs.append(f"rapport max / zéro trop faible : {rapport:.2f}")
    precedent = 0.0
    for niveau in range(1, M["niveau_max"] + 1):
        valeur = puissance(niveau, niveau)
        if valeur <= precedent:
            erreurs.append(f"puissance non croissante au niveau {niveau}")
            break
        precedent = valeur
    seuils = M["seuils_capacites"]
    if seuils != sorted(set(seuils)) or seuils[-1] != M["niveau_max"]:
        erreurs.append("seuils de capacités mal ordonnés ou dernier seuil différent du niveau max")
    if not 1 < M["seuil_passif"] < M["seuil_ultime"] < M["niveau_max"]:
        erreurs.append("seuils passif / ultime hors ordre")
    return erreurs


def main() -> int:
    rapport = ["# Rapport : maîtrise et spécialisation", ""]
    rapport += tableau_temps()
    rapport += tableau_puissance()
    rapport += tableau_parcours()
    erreurs = verifier()
    rapport.append("## Garde-fous")
    rapport.append("")
    rapport += [f"- ÉCHEC : {e}" for e in erreurs] or ["- Tous les garde-fous sont respectés."]
    RAPPORTS.mkdir(exist_ok=True)
    (RAPPORTS / "maitrise.md").write_text("\n".join(rapport), encoding="utf-8")
    print("\n".join(rapport))
    return 1 if erreurs else 0


if __name__ == "__main__":
    sys.exit(main())
