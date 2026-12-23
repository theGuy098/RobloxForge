"""Courbe d'XP, temps de grind, gain par point de stat, avancements, économie de référence.

Vérifie :
- T(1) = 10 min et T(300) = 240 min ;
- une simulation stochastique de kills colle à la courbe (écart moyen < 2 %) ;
- le gain relatif par point est constant entre bas et haut niveau.
"""

from __future__ import annotations

import sys

import numpy as np

from formules import (
    P,
    RAPPORTS,
    SORTIE,
    base_stat,
    bonus_avancement,
    gain_absolu_point,
    effet_activite,
    effet_combat,
    gain_relatif_point,
    heures_cumulees,
    minutes_courbe_de_base,
    minutes_par_niveau,
    or_par_monstre,
    points_max_par_stat,
    points_totaux,
    revenu_horaire,
    stat_avancement,
    xp_par_monstre,
    xp_requise,
)

GRAINE = 20261211
X = P["xp"]
S = P["stats"]
NIVEAUX_ECHANTILLON = (1, 2, 5, 10, 25, 50, 100, 150, 199, 200, 300, 400, 500, 1000)


def tableau_courbe() -> list[str]:
    assert abs(minutes_courbe_de_base(1) - X["minutes_niveau_1"]) < 1e-9
    assert abs(minutes_courbe_de_base(X["niveau_reference"]) - X["minutes_niveau_300"]) < 1e-6
    assert abs(minutes_par_niveau(600) - X["minutes_niveau_300"]) < 1e-6  # plateau après 300, accélération finie
    l = ["## 1. Courbe d'XP et temps de grind", ""]
    l += [
        "Temps par niveau : `T(n) = 10 x (1 + (n - 1) / 30) ^ b x a(n)` minutes pour n <= 300, avec `b` choisi pour que la courbe de base vale 240 minutes au niveau 300 ; **plateau à 240 minutes (4 h) pour tout n >= 300**.",
        f"Accélération `a(n)` (plan 11.1) : x{X['acceleration']['facteur']} jusqu'au niveau {X['acceleration']['jusqu_au_niveau']}, retour linéaire à x1 au niveau {X['acceleration']['retour_au_niveau']}, x1 ensuite.",
        "XP requise : `T(n) x xpParMinute(n)`, avec `xpParMinute(n) = 40 + 4n`.",
        "",
        "| Niveau n | Minutes pour n -> n+1 | XP requise | XP / monstre | Temps cumulé depuis le niveau 1 |",
        "|---|---|---|---|---|",
    ]
    for n in NIVEAUX_ECHANTILLON:
        m = minutes_par_niveau(n)
        duree = f"{m:.1f} min" if m < 120 else f"{m / 60:.2f} h"
        l.append(f"| {n} | {duree} | {xp_requise(n):,} | {xp_par_monstre(n):.1f} | {heures_cumulees(n):,.1f} h |".replace(",", " "))
    l += [
        "",
        f"Temps cumulé jusqu'au niveau 100 : {heures_cumulees(100):.1f} h ; niveau 200 : {heures_cumulees(200):.1f} h ; "
        f"niveau 300 : {heures_cumulees(300):.1f} h.",
        "",
    ]
    return l


def tableau_heures_visees() -> list[str]:
    """Plan 11.1 : heures cumulées visées et obtenues ; échoue si un niveau s'écarte de plus de la tolérance."""
    cibles = X["heures_visees"]
    tolerance = cibles["tolerance_relative"]
    l = ["## 1 bis. Vitesse : heures visées (plan 11.1) et obtenues", ""]
    l += [
        f"Tolérance : {tolerance * 100:.0f} % (les cibles du plan sont arrondies).",
        "",
        "| Niveau | Heures visées | Heures obtenues | Écart |",
        "|---|---|---|---|",
    ]
    pire = 0.0
    for cle, vise in cibles.items():
        if not cle.isdigit():
            continue
        obtenu = heures_cumulees(int(cle))
        ecart = (obtenu - vise) / vise
        pire = max(pire, abs(ecart))
        l.append(f"| {cle} | {vise:g} | {obtenu:.2f} | {ecart * 100:+.1f} % |")
    l.append("")
    l.append(f"Écart maximal : {pire * 100:.1f} % (seuil {tolerance * 100:.0f} %).")
    l.append("")
    if pire > tolerance:
        raise SystemExit("Vitesse de progression hors des heures visées du plan 11.1")
    return l


def simulation_stochastique() -> list[str]:
    """Simule des kills (Poisson, 6/min en moyenne) et mesure le temps réel par niveau."""
    rng = np.random.default_rng(GRAINE)
    joueurs = 2000
    l = ["## 2. Simulation de grind (2000 joueurs virtuels, kills aléatoires)", ""]
    l += ["| Niveau | Théorie (min) | Simulé (min) | Écart |", "|---|---|---|---|"]
    ecarts = []
    for n in (1, 10, 50, 100, 200, 300):
        besoin = xp_requise(n)
        gain = xp_par_monstre(n)
        # nombre de kills nécessaires, temps = somme d'intervalles exponentiels (taux 6/min)
        kills = int(np.ceil(besoin / gain))
        temps = rng.gamma(shape=kills, scale=1.0 / X["monstres_par_minute"], size=joueurs)
        sim = float(np.mean(temps))
        th = minutes_par_niveau(n)
        ecart = (sim - th) / th * 100
        ecarts.append(abs(ecart))
        l.append(f"| {n} | {th:.1f} | {sim:.1f} | {ecart:+.2f} % |")
    l.append("")
    if max(ecarts) > 2.0:
        raise SystemExit("Simulation de grind trop éloignée de la courbe")
    l.append(f"Écart maximal : {max(ecarts):.2f} % (seuil 2 %).")
    l.append("")
    return l


def tableau_stats() -> list[str]:
    c = S["gain_relatif_par_point"]
    l = ["## 3. Gain par point de stat", ""]
    l += [
        "Valeur d'une stat : `base(n) x (1 + c)^p`, avec `base(n) = 10 x (1 + 0,05 x (n - 1))`, `c = 0,35 %` et `p` points investis dans la stat.",
        "Un point apporte donc **+c % de la valeur actuelle de la stat** : gain relatif constant ; gain absolu proportionnel à la valeur, donc croissant avec le niveau.",
        "",
        "| Niveau | Points totaux (3 x n + 60 de départ) | Cas | Stat avant | Gain absolu du point suivant | Gain relatif |",
        "|---|---|---|---|---|---|",
    ]
    rel = []
    for n in (1, 10, 50, 100, 200, 300, 500):
        total = points_totaux(n)
        for cas, p in (
            ("plafond 60 % dans la stat", points_max_par_stat(n)),
            ("réparti sur 6 stats", total // 6),
            ("aucun point", 0),
        ):
            val = base_stat(n) * (1 + c) ** p
            g = gain_absolu_point(n, p)
            r = gain_relatif_point(n, p)
            rel.append(r)
            l.append(f"| {n} | {total} | {cas} | {val:.1f} | {g:.3f} | {r * 100:.3f} % |")
    l.append("")
    ecart = (max(rel) - min(rel)) / np.mean(rel) * 100
    l.append(f"Gain relatif : min {min(rel) * 100:.4f} %, max {max(rel) * 100:.4f} %, dispersion {ecart:.3f} % de la moyenne.")
    l.append("")
    if ecart > 0.5:
        raise SystemExit("Gain relatif par point non constant")

    l += ["### Puissance d'un build spécialisé (stat principale plafonnée à 60 %) au niveau n", ""]
    l += ["| Niveau | Points max dans la stat | Spécialisé | Réparti sur 6 stats | Rapport |", "|---|---|---|---|---|"]
    rapports = []
    for n in (1, 50, 100, 200, 300, 500):
        total = points_totaux(n)
        pmax = points_max_par_stat(n)
        a = base_stat(n) * (1 + c) ** pmax
        b = base_stat(n) * (1 + c) ** (total // 6)
        if n <= 300:
            rapports.append(a / b)
        l.append(f"| {n} | {pmax} | {a:.0f} | {b:.0f} | x{a / b:.2f} |")
    l += [
        "",
        f"Jusqu'au niveau 300, le plafond de 60 % limite l'avantage d'un build spécialisé à x{max(rapports):.2f} "
        "(contre x12,4 sans plafond). **Au-delà de 300, cet avantage continue de croître** "
        "(la différence de points croît linéairement, l'effet est exponentiel) : à surveiller, voir `design_systemes.md` §2.3.",
        "",
    ]
    if max(rapports) > 4.5:
        raise SystemExit("Avantage du build spécialisé trop élevé jusqu'au niveau 300 malgré le plafond")
    return l


def tableau_effets_classe() -> list[str]:
    """Une même stat a des effets différents selon la classe et l'activité."""
    aff = S["affinite_classe"]
    l = ["## 3 bis. Effet d'une stat selon la classe et l'activité", ""]
    l += [
        "Combat : multiplicateur `1 + (r - 1) x affinité` (non plafonné). Activité hors combat : bonus saturant "
        "`bonusMax x (1 - 1 / r_eff)`, donc borné par `bonusMax`. `r = 1,0035^points`.",
        "",
        "Exemple au niveau 100 (300 points au total) : 180 points (60 %) dans **Endurance**.",
        "",
        "| Classe | Activité | Affinité | Effet de l'Endurance |",
        "|---|---|---|---|",
    ]
    cas = [
        ("Épéiste (combat)", "Combat (PV et résistance)", aff["specialite"], "combat"),
        ("Épéiste (combat)", "Forge (puissance de l'objet, max +10 %)", aff["hors_domaine"], "forge"),
        ("Forgeron (métier)", "Combat (PV et résistance)", aff["metier_en_combat"], "combat"),
        ("Forgeron (métier)", "Forge (puissance de l'objet, max +10 %)", aff["specialite"], "forge"),
    ]
    for classe, activite, a, type_ in cas:
        if type_ == "combat":
            effet = f"PV x{effet_combat(180, a):.2f}"
        else:
            effet = f"+{effet_activite(180, a, 0.10) * 100:.2f} % de puissance sur l'objet forgé"
        l.append(f"| {classe} | {activite} | {a:.1f} | {effet} |")
    l.append("")
    for pts in (60, 180, 540):
        l.append(
            f"- {pts} points en Endurance : bonus de forge d'un forgeron = +{effet_activite(pts, 1.0, 0.10) * 100:.2f} %"
            f" (borné à +10 %)."
        )
    l.append("")
    return l


def tableau_avancements() -> list[str]:
    l = ["## 4. Avancements (niveaux 100, 200, 300...)", ""]
    l += ["| Avancement | Niveau | Stat renforcée | Bonus | Continent débloqué |", "|---|---|---|---|---|"]
    continents = {2: "Ysmark", 4: "Sahrane", 6: "Thornavel", 8: "Oryndel"}
    for n in range(1, 11):
        l.append(f"| {n} | {100 * n} | {stat_avancement(n)} | +{bonus_avancement(n) * 100:.0f} % | {continents.get(n, '-')} |")
    l.append("")
    return l


def tableau_economie() -> list[str]:
    e = P["economie"]
    l = ["## 5. Économie de référence", ""]
    l += [
        f"Revenu horaire de référence : `H(n) = {e['revenu_horaire_base']:.0f} x (1 + n / {e['revenu_horaire_niveau_pivot']:.0f})` Écus par heure de farm au niveau n.",
        "",
        "| Niveau | Écus / heure | Écus / monstre | Boss de zone (x15) | Réattribution complète | Réattribution d'une stat | Livre commun |",
        "|---|---|---|---|---|---|---|",
    ]
    for n in (1, 10, 50, 100, 200, 300):
        h = revenu_horaire(n)
        l.append(
            f"| {n} | {h:,.0f} | {or_par_monstre(n):.1f} | {or_par_monstre(n) * e['multiplicateur_boss_zone']:,.0f} | "
            f"{h * e['reattribution_complete_en_heures_de_farm']:,.0f} | {h * e['reattribution_une_stat_en_heures_de_farm']:,.0f} | {e['prix_livre_commun']} |".replace(",", " ")
        )
    l.append("")
    return l


def graphiques() -> None:
    try:
        import matplotlib

        matplotlib.use("Agg")
        import matplotlib.pyplot as plt
    except ImportError:
        return
    SORTIE.mkdir(exist_ok=True)
    niveaux = list(range(1, 401))
    fig, ax = plt.subplots(1, 2, figsize=(11, 4))
    ax[0].plot(niveaux, [minutes_par_niveau(n) / 60 for n in niveaux])
    ax[0].set(title="Heures par niveau", xlabel="Niveau", ylabel="Heures")
    ax[1].plot(niveaux, [heures_cumulees(n) for n in niveaux])
    ax[1].set(title="Heures cumulées", xlabel="Niveau", ylabel="Heures")
    fig.tight_layout()
    fig.savefig(SORTIE / "courbe_xp.png", dpi=120)


def main() -> None:
    rapport = ["# Rapport : XP, stats, avancements, économie", ""]
    rapport += tableau_courbe()
    rapport += tableau_heures_visees()
    rapport += simulation_stochastique()
    rapport += tableau_stats()
    rapport += tableau_effets_classe()
    rapport += tableau_avancements()
    rapport += tableau_economie()
    RAPPORTS.mkdir(exist_ok=True)
    (RAPPORTS / "xp_stats.md").write_text("\n".join(rapport), encoding="utf-8")
    graphiques()
    print("\n".join(rapport))


if __name__ == "__main__":
    sys.exit(main())
