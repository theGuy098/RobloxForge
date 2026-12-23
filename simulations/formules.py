"""Courbes et formules de la phase 2 (logique pure, sans dépendance à Roblox).

Ces formules seront reprises telles quelles en Luau (phases 4 à 8).
"""

from __future__ import annotations

import json
import math
from pathlib import Path

ICI = Path(__file__).resolve().parent
RAPPORTS = ICI / "rapports"
SORTIE = ICI / "out"


def charger_params() -> dict:
    with open(ICI / "params.json", encoding="utf-8-sig") as f:
        return json.load(f)


P = charger_params()
_X = P["xp"]

# Exposant b tel que T(niveau_reference) = minutes_niveau_300.
_B = math.log(_X["minutes_niveau_300"] / _X["minutes_niveau_1"]) / math.log(
    1 + (_X["niveau_reference"] - 1) / _X["echelle_s"]
)


def facteur_acceleration(niveau: float) -> float:
    """Facteur de vitesse du début de partie : constant jusqu'au niveau d'accélération, puis retour linéaire à 1."""
    a = _X["acceleration"]
    if niveau <= a["jusqu_au_niveau"]:
        return a["facteur"]
    if niveau >= a["retour_au_niveau"]:
        return 1.0
    part = (niveau - a["jusqu_au_niveau"]) / (a["retour_au_niveau"] - a["jusqu_au_niveau"])
    return a["facteur"] + (1.0 - a["facteur"]) * part


def minutes_courbe_de_base(niveau: float) -> float:
    """Courbe de base, avant l'accélération du début de partie (T(1) = 10 min, T(300) = 240 min)."""
    n = min(niveau, _X["plateau_apres_niveau"])  # au-delà : plateau constant (4 h par niveau)
    return _X["minutes_niveau_1"] * (1 + (n - 1) / _X["echelle_s"]) ** _B


def minutes_par_niveau(niveau: float) -> float:
    """Temps de référence (min) pour passer du niveau `niveau` au suivant."""
    return minutes_courbe_de_base(niveau) * facteur_acceleration(niveau)


def heures_cumulees(jusqu_a: int) -> float:
    """Heures de jeu pour atteindre le niveau `jusqu_a` depuis le niveau 1."""
    return sum(minutes_par_niveau(n) for n in range(1, jusqu_a)) / 60.0


def xp_par_minute(niveau: float) -> float:
    """XP/min d'un joueur qui farme à son niveau."""
    return _X["xp_par_minute_base"] + _X["xp_par_minute_par_niveau"] * niveau


def xp_requise(niveau: int) -> int:
    """XP pour passer de `niveau` à `niveau + 1`."""
    return round(minutes_par_niveau(niveau) * xp_par_minute(niveau))


def xp_par_monstre(niveau: float) -> float:
    return xp_par_minute(niveau) / _X["monstres_par_minute"]


def multiplicateur_ecart(niveau_joueur: int, niveau_monstre: int) -> float:
    """Multiplicateur d'XP selon l'écart joueur - monstre (monstre trop faible : malus ; plus fort : bonus)."""
    g = _X["ecart_niveau"]
    ecart = niveau_joueur - niveau_monstre
    if ecart > g["gratuit_en_dessous"]:
        return max(g["plancher"], 1 - g["malus_par_niveau"] * (ecart - g["gratuit_en_dessous"]))
    if ecart < 0:
        return 1 + min(g["bonus_max"], g["bonus_par_niveau"] * -ecart)
    return 1.0


def revenu_horaire(niveau: float) -> float:
    e = P["economie"]
    return e["revenu_horaire_base"] * (1 + niveau / e["revenu_horaire_niveau_pivot"])


def or_par_monstre(niveau: float) -> float:
    return revenu_horaire(niveau) / (60.0 * _X["monstres_par_minute"])


S = P["stats"]


def base_stat(niveau: int) -> float:
    return S["base_stat"] * (1 + S["croissance_base_par_niveau"] * (niveau - 1))


def valeur_stat(niveau: int, points: int) -> float:
    """Valeur d'une stat : base de niveau x (1 + c)^points investis."""
    return base_stat(niveau) * (1 + S["gain_relatif_par_point"]) ** points


def gain_absolu_point(niveau: int, points: int) -> float:
    return valeur_stat(niveau, points + 1) - valeur_stat(niveau, points)


def gain_relatif_point(niveau: int, points: int) -> float:
    return gain_absolu_point(niveau, points) / valeur_stat(niveau, points)


A = P["avancements"]


def bonus_avancement(n: int) -> float:
    return min(A["bonus_max"], A["bonus_depart"] + A["bonus_pas"] * (n - 1))


def stat_avancement(n: int) -> str:
    return A["rotation_stats"][(n - 1) % len(A["rotation_stats"])]


def poids_equipement(forge_effective: float) -> dict[str, float]:
    """Poids de rareté d'un objet forgé selon le niveau de forge effectif."""
    e = P["equipement"]
    base = e["poids_base"]
    sat = forge_effective / (forge_effective + e["forge_demi_saturation"])
    poids = {"commun": 0.0}
    for rarete in ("rare", "epique", "legendaire"):
        poids[rarete] = base[rarete] * (1 + e["forge_gain_max"][rarete] * sat)
    poids["commun"] = 1.0 - sum(poids[r] for r in ("rare", "epique", "legendaire"))
    return poids


def points_totaux(niveau: int) -> int:
    """Points totaux d'un joueur : 3 par niveau, plus les points de départ offerts dans chaque stat."""
    return S["points_par_niveau"] * niveau + S["points_depart_par_stat"] * len(S["noms"])


def points_max_par_stat(niveau: int) -> int:
    """Plafond de points dans une même stat (60 % des points totaux, points de départ compris)."""
    return int(points_totaux(niveau) * S["plafond_part_par_stat"])


def multiplicateur_investissement(points: int) -> float:
    """r = (1 + c)^p : rapport entre la stat investie et la stat sans point."""
    return (1 + S["gain_relatif_par_point"]) ** points


def effet_combat(points: int, affinite: float) -> float:
    """Multiplicateur d'effet en combat (non plafonné) : 1 + (r - 1) x affinité de classe."""
    return 1 + (multiplicateur_investissement(points) - 1) * affinite


def effet_activite(points: int, affinite: float, bonus_max: float) -> float:
    """Bonus d'une stat dans une activité hors combat : saturant, donc borné par bonus_max."""
    r_eff = 1 + (multiplicateur_investissement(points) - 1) * affinite
    return bonus_max * (1 - 1 / r_eff)