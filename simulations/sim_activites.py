"""Plan 11.2 : une heure d'activité quelconque donne la même expérience, à 10 % près.

Une ligne par activité (combat, forge, récolte, commerce, exploration, soin, enquête), chacune avec son frein
naturel. Gestes par heure = min(cadence x part active, ressource par heure / ressource par geste) ;
XP d'un geste = xp_par_geste x xp_par_minute(niveau). Le combat est la référence : ses gestes sont les
monstres tués (xp.monstres_par_minute), son XP celui d'un monstre du niveau du joueur.
Le test échoue (code de sortie non nul) si l'écart dépasse la tolérance, à un niveau contrôlé quelconque.
"""

from __future__ import annotations

import copy
import sys

from formules import P, RAPPORTS, xp_par_minute

A = P["activites"]
X = P["xp"]


def gestes_par_heure(ligne: dict) -> tuple[float, str]:
    """Gestes effectifs par heure et nom du frein qui limite."""
    cadence = ligne["cadence_par_heure"] * ligne["part_active"]
    ressource = ligne["ressource_par_heure"] / ligne["ressource_par_geste"]
    if ressource < cadence:
        return ressource, "ressource"
    if ligne["part_active"] < 1.0:
        return cadence, "temps de trajet"
    return cadence, "cadence"


def xp_par_heure(nom: str, ligne: dict | None, niveau: int) -> float:
    if nom == "combat":
        return 60.0 * X["monstres_par_minute"] * xp_par_minute(niveau) / X["monstres_par_minute"]
    assert ligne is not None
    gestes, _ = gestes_par_heure(ligne)
    return gestes * ligne["xp_par_geste"] * xp_par_minute(niveau)


def ecarts(lignes: dict, niveaux: list[int]) -> dict[str, dict[int, float]]:
    """Écart relatif de chaque activité à l'heure de combat, par niveau."""
    sortie: dict[str, dict[int, float]] = {}
    for nom, ligne in lignes.items():
        sortie[nom] = {}
        for n in niveaux:
            ref = xp_par_heure("combat", None, n)
            sortie[nom][n] = xp_par_heure(nom, ligne, n) / ref - 1
    return sortie


def violations(lignes: dict, niveaux: list[int], tolerance: float) -> list[str]:
    """Liste lisible des écarts qui dépassent la tolérance (à la référence de combat, ou entre deux activités)."""
    trouvees = []
    for nom, par_niveau in ecarts(lignes, niveaux).items():
        for n, e in par_niveau.items():
            if abs(e) > tolerance:
                trouvees.append(f"{nom} au niveau {n} : {e * 100:+.1f} % du combat")
    for n in niveaux:
        valeurs = [xp_par_heure(nom, lg, n) for nom, lg in lignes.items()]
        valeurs.append(xp_par_heure("combat", None, n))
        if max(valeurs) / min(valeurs) - 1 > tolerance:
            trouvees.append(f"niveau {n} : entre la plus et la moins généreuse, {(max(valeurs) / min(valeurs) - 1) * 100:.1f} %")
    return trouvees


def main() -> int:
    tolerance = A["tolerance_relative"]
    niveaux = A["niveaux_controles"]
    lignes = A["lignes"]
    l = ["# Rapport : une heure vaut une heure (plan 11.2)", ""]
    l += [
        f"Tolérance : {tolerance * 100:.0f} % autour de l'heure de combat, et entre la plus et la moins généreuse des activités.",
        "Gestes par heure = min(cadence x part active, ressource par heure / ressource par geste). Valeurs [HYPOTHESE] à mesurer en jeu.",
        "",
        "| Activité | Geste | Gestes/h effectifs | Frein qui limite | Frein naturel | XP d'un geste (min de combat) | XP/h équivalent |",
        "|---|---|---|---|---|---|---|",
    ]
    n_ref = X["monstres_par_minute"] * 60
    l.append(f"| combat | un monstre tué | {n_ref:.0f} | cadence | écart de niveau (monstres du niveau du joueur seulement) | {1 / X['monstres_par_minute']:.3f} | 1,00 h |")
    for nom, ligne in lignes.items():
        g, frein = gestes_par_heure(ligne)
        eq = g * ligne["xp_par_geste"] / 60.0
        l.append(f"| {nom} | {ligne['geste']} | {g:.1f} | {frein} | {ligne['frein']} | {ligne['xp_par_geste']} | {eq:.2f} h |".replace(".", ","))
    l += ["", "XP obtenue en une heure, par niveau (écart au combat entre parenthèses) :", ""]
    l += ["| Niveau | combat | " + " | ".join(lignes) + " |", "|---|---|" + "---|" * len(lignes)]
    ec = ecarts(lignes, niveaux)
    for n in niveaux:
        cellules = [f"{xp_par_heure(nom, lg, n):,.0f} ({ec[nom][n] * 100:+.1f} %)".replace(",", " ") for nom, lg in lignes.items()]
        l.append(f"| {n} | {xp_par_heure('combat', None, n):,.0f} | ".replace(",", " ") + " | ".join(cellules) + " |")
    pire = max(abs(e) for par in ec.values() for e in par.values())
    l += ["", f"Écart maximal au combat : {pire * 100:.1f} % (seuil {tolerance * 100:.0f} %).", ""]

    manque = violations(lignes, niveaux, tolerance)
    if manque:
        print("\n".join(l))
        raise SystemExit("Une heure d'activité s'écarte de plus de la tolérance : " + " ; ".join(manque))

    # Le test doit pouvoir échouer : une forge 20 % trop généreuse, ou un frein supprimé, doivent être refusés.
    trop_genereuse = copy.deepcopy(lignes)
    trop_genereuse["forge"]["xp_par_geste"] *= 1.2
    sans_frein = copy.deepcopy(lignes)
    sans_frein["soin"]["ressource_par_heure"] = 10_000
    for nom, variante in (("forge à +20 % d'XP par geste", trop_genereuse), ("soin sans frein de blessés", sans_frein)):
        assert violations(variante, niveaux, tolerance), f"le test laisse passer : {nom}"
    l += ["Contre-épreuve : une forge à +20 % d'XP par geste et un soin sans frein de blessés sont bien refusés par le test.", ""]

    RAPPORTS.mkdir(exist_ok=True)
    (RAPPORTS / "activites.md").write_text("\n".join(l), encoding="utf-8", newline="\n")
    print("\n".join(l))
    return 0


if __name__ == "__main__":
    sys.exit(main())
