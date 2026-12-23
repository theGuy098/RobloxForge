"""Plan 16.2 et 14.1 : revenus et dépenses par heure, vente des matériaux de monstres, coût d'une mort.

- Revenu horaire de référence : formules.revenu_horaire, comparé aux cibles du plan 16.2.
- Matériaux de monstres : valeur mesurée par tools/lune/mesure_butin_materiaux.luau (reference/butin_monstres.json),
  vendue aux PNJ au ratio artisanat.ratio_vente_pnj. On mesure ce que cette vente ajoute au revenu d'or des monstres
  et on cherche le réglage (ratio de vente des matériaux de monstres + facteur d'or direct) qui garde le total
  à la cible, tolérance prix_reference.tolerance_relative.
- Mort : -33 % d'un niveau (la barre s'arrête à zéro avant le niveau 100), réparation en 10 minutes de revenu.
"""

from __future__ import annotations

import json
import sys

from formules import ICI, P, RAPPORTS, minutes_par_niveau, revenu_horaire

PR = P["prix_reference"]
M = P["mort"]
X = P["xp"]
E = P["economie"]
ART = P["artisanat"]
NIVEAUX = PR["niveaux"]
TOLERANCE = PR["tolerance_relative"]
MORTS_PAR_HEURE = M["morts_par_heure_normal"]


def fr(valeur: float, chiffres: int = 0) -> str:
    texte = f"{valeur:,.{chiffres}f}".replace(",", " ")
    return texte.replace(".", ",")


def mesures_butin() -> list[dict]:
    chemin = ICI / "reference" / "butin_monstres.json"
    if not chemin.exists():
        raise SystemExit("reference/butin_monstres.json absent : lancer `lune run tools/lune/mesure_butin_materiaux`")
    with open(chemin, encoding="utf-8-sig") as f:
        return json.load(f)["niveaux"]


def valeur_base_par_mort(niveau: float, mesures: list[dict]) -> float:
    """Valeur (écus de base, avant le ratio de vente) des matériaux d'un monstre au niveau donné, interpolée."""
    pts = sorted(mesures, key=lambda m: m["niveau"])
    if niveau <= pts[0]["niveau"]:
        return pts[0]["valeur_base_par_mort"]
    for bas, haut in zip(pts, pts[1:]):
        if niveau <= haut["niveau"]:
            t = (niveau - bas["niveau"]) / (haut["niveau"] - bas["niveau"])
            return bas["valeur_base_par_mort"] + t * (haut["valeur_base_par_mort"] - bas["valeur_base_par_mort"])
    return pts[-1]["valeur_base_par_mort"]


MONSTRES_PAR_HEURE = 60.0 * X["monstres_par_minute"]  # monstres tués en une heure


def valeur_vendue_par_mort(niveau: float, mesures: list[dict]) -> float:
    """Écus touchés par mort en vendant ses matériaux au ratio dédié (arrondi à l'écu, au moins 1), interpolés."""
    pts = sorted(mesures, key=lambda m: m["niveau"])
    if niveau <= pts[0]["niveau"]:
        return pts[0]["vente_par_mort"]
    for bas, haut in zip(pts, pts[1:]):
        if niveau <= haut["niveau"]:
            t = (niveau - bas["niveau"]) / (haut["niveau"] - bas["niveau"])
            return bas["vente_par_mort"] + t * (haut["vente_par_mort"] - bas["vente_par_mort"])
    return pts[-1]["vente_par_mort"]


def cout_mort(niveau: int) -> dict:
    """Coût d'une mort en minutes de jeu (au rythme de référence) : expérience perdue + réparation."""
    f = M["xp_fraction"]
    if niveau < M["niveau_protege_en_dessous"]:
        fraction = 0.0
    elif niveau < M["niveau_perdu_a_partir_de"]:
        # La barre s'arrête à zéro : perte = min(f, position dans la barre), position uniforme -> f - f^2 / 2.
        fraction = f - f * f / 2
    else:
        fraction = f  # dès le niveau 100, on peut redescendre d'un niveau : la perte entière est subie
    minutes_xp = fraction * minutes_par_niveau(niveau)
    points = M["usure_pourcent"] * M["objets_portes"]
    minutes_reparation = points / M["points_reparables_par_heure"] * 60.0
    return {
        "fraction": fraction,
        "minutes_xp": minutes_xp,
        "minutes_reparation": minutes_reparation,
        "minutes": minutes_xp + minutes_reparation,
        "ecus_reparation": minutes_reparation / 60.0 * revenu_horaire(niveau),
    }


def main() -> int:
    mesures = mesures_butin()
    ratio_pnj = ART["ratio_vente_pnj"]
    cibles = {int(k): v for k, v in PR["revenu_horaire_cible"].items()}
    l = ["# Rapport : prix de référence, vente des matériaux de monstres, coût d'une mort", ""]

    # --- 1. Revenu horaire de référence --------------------------------------------------------------------
    l += ["## 1. Écus par heure (plan 16.2)", "", "| Niveau | Cible du plan | Formule `H(n)` | Écart |", "|---|---|---|---|"]
    for n in NIVEAUX:
        h = revenu_horaire(n)
        ecart = h / cibles[n] - 1
        l.append(f"| {n} | {fr(cibles[n])} | {fr(h)} | {ecart * 100:+.1f} % |")
        if abs(ecart) > TOLERANCE:
            raise SystemExit(f"Revenu horaire au niveau {n} hors de la cible du plan 16.2")
    l.append("")
    l += [
        f"Un objet commun de son niveau coûte {fr(E['prix_base_en_heures_de_farm'], 1)} h de revenu (plan 16.2), "
        f"la réattribution complète {fr(E['reattribution_complete_en_heures_de_farm'], 1)} h.",
        "",
    ]

    # --- 2. Vente des matériaux de monstres ----------------------------------------------------------------
    l += ["## 2. Vente des matériaux de monstres aux PNJ", ""]
    l += [
        f"Un monstre ordinaire est tué {MONSTRES_PAR_HEURE:.0f} fois par heure ({X['monstres_par_minute']:.0f} par minute) ; "
        f"il donne `H(n) / {MONSTRES_PAR_HEURE:.0f}` écus d'or. Ses matériaux (espérance exacte des tirages de `LootService.monsterDrop`, "
        f"mesurée par `tools/lune/mesure_butin_materiaux.luau`) se vendent au marchand à {ratio_pnj * 100:.0f} % de leur valeur (`artisanat.ratio_vente_pnj`).",
        "",
        "| Niveau | Revenu cible | Or direct | Valeur des matériaux par mort | Vente PNJ par heure | Vente / cible | Revenu total | Total / cible |",
        "|---|---|---|---|---|---|---|---|",
    ]
    lignes = []
    for n in NIVEAUX:
        h = revenu_horaire(n)
        valeur = valeur_base_par_mort(n, mesures)
        vente = valeur * ratio_pnj * MONSTRES_PAR_HEURE
        lignes.append((n, h, valeur, vente))
        l.append(f"| {n} | {fr(h)} | {fr(h)} | {fr(valeur, 1)} | {fr(vente)} | {vente / h * 100:.0f} % | {fr(h + vente)} | {(h + vente) / h * 100:.0f} % |")
    depasse = [n for n, h, _, vente in lignes if vente > h]
    l += [
        "",
        f"**Constat** : la vente des matériaux seule dépasse le revenu visé aux niveaux {', '.join(map(str, depasse))} "
        f"({'tous les niveaux contrôlés' if len(depasse) == len(NIVEAUX) else 'une partie des niveaux'}). "
        f"Le revenu d'un chasseur serait donc de {fr(min((h + v) / h for _, h, _, v in lignes), 1)} à {fr(max((h + v) / h for _, h, _, v in lignes), 1)} fois la cible du plan 16.2, sans compter le butin d'équipement.",
        "",
    ]

    # Réglage appliqué (params.json) : or direct x g, matériaux de monstres vendus au ratio dédié, arrondi à l'écu, jamais 0.
    g = E["facteur_or_monstre"]
    r = ART["ratio_vente_pnj_butin_monstre"]
    tol_butin = PR["tolerance_butin"]
    l += [
        "### Réglage appliqué",
        "",
        f"**Or direct des monstres x {fr(g, 2)}** (`economie.facteur_or_monstre`, arrondi au hasard pour garder la moyenne exacte) et "
        f"**ratio de vente PNJ des matériaux de monstres = {fr(r, 3)}** (`artisanat.ratio_vente_pnj_butin_monstre`, sources "
        f"{', '.join(ART['sources_butin_monstre'])}), au lieu de {ratio_pnj}. Le ratio {ratio_pnj} reste celui des autres matériaux. "
        "Un matériau vendu rapporte au moins 1 écu ; la mesure ci-dessous applique cet arrondi (`vente_par_mort`).",
        "",
        "| Niveau | Or direct | Vente des matériaux | Revenu total | Écart à la cible | Part des matériaux |",
        "|---|---|---|---|---|---|",
    ]
    pire = 0.0
    for n, h, valeur, _ in lignes:
        direct = g * h
        vente = valeur_vendue_par_mort(n, mesures) * MONSTRES_PAR_HEURE
        total = direct + vente
        ecart = total / h - 1
        pire = max(pire, abs(ecart))
        l.append(f"| {n} | {fr(direct)} | {fr(vente)} | {fr(total)} | {ecart * 100:+.1f} % | {vente / total * 100:.0f} % |")
    l += [
        "",
        f"Écart maximal : {pire * 100:.1f} % (seuil {tol_butin * 100:.0f} %). Il ne descend pas plus bas pour deux raisons : "
        "au niveau 10, la plupart des matériaux valent moins d'un écu au ratio dédié et sont relevés à 1 écu ; "
        f"la valeur des matériaux par mort est multipliée par {fr(lignes[2][2] / lignes[1][2], 1)} entre les niveaux {lignes[1][0]} et {lignes[2][0]} "
        f"alors que le revenu visé ne l'est que par {fr(lignes[2][1] / lignes[1][1], 1)}. Aplatir les valeurs par tranche dans `MaterialStats` serait le vrai remède.",
        "",
    ]
    if pire > tol_butin:
        raise SystemExit("Le réglage du butin des monstres s'écarte du revenu visé de plus que la tolérance")

    # --- 3. Dépenses et pouvoir d'achat --------------------------------------------------------------------
    l += ["## 3. Dépenses par heure et net (réglage appliqué)", ""]
    taxe = E["taxe_vente"] + E["frais_annonce"]
    l += [
        f"Hypothèses [HYPOTHESE] : {PR['part_marchandises_vendues'] * 100:.0f} % du revenu repasse en marchandises vendues au marché (taxe {taxe * 100:.1f} %) ; "
        f"{fr(MORTS_PAR_HEURE, 2)} mort par heure de chasse (réparation : {M['reparation_cible_minutes']} minutes de revenu chacune).",
        "",
        "| Niveau | Revenu | Réparations | Taxe de marché | Net par heure | Objet commun | Heures de chasse pour l'acheter |",
        "|---|---|---|---|---|---|---|",
    ]
    for n, h, _, _ in lignes:
        mort = cout_mort(n)
        reparations = MORTS_PAR_HEURE * mort["ecus_reparation"]
        taxes = h * PR["part_marchandises_vendues"] * taxe
        net = h - reparations - taxes
        prix_objet = E["prix_base_en_heures_de_farm"] * h
        l.append(f"| {n} | {fr(h)} | {fr(reparations)} | {fr(taxes)} | {fr(net)} | {fr(prix_objet)} | {fr(prix_objet / net, 2)} h |")
    l.append("")

    # La réparation visée : 10 minutes de revenu.
    ecart_rep = cout_mort(NIVEAUX[0])["minutes_reparation"] - M["reparation_cible_minutes"]
    if abs(ecart_rep) > 1e-9:
        raise SystemExit("La réparation d'une mort ne vaut pas la cible de 10 minutes de revenu")

    # --- 4. Coût d'une mort --------------------------------------------------------------------------------
    soiree = PR["heures_de_jeu_par_soiree"]
    l += ["## 4. Coût d'une mort (plan 14.1)", ""]
    l += [
        f"Perte : {M['xp_fraction'] * 100:.0f} % d'un niveau ; avant le niveau {M['niveau_perdu_a_partir_de']} la barre s'arrête à zéro "
        f"(perte moyenne {(M['xp_fraction'] - M['xp_fraction'] ** 2 / 2) * 100:.1f} % d'un niveau, position dans la barre supposée uniforme) ; "
        f"réparation : {M['objets_portes']} objets x {M['usure_pourcent']} points = {M['objets_portes'] * M['usure_pourcent']} points sur {M['points_reparables_par_heure']} par heure de revenu = "
        f"{cout_mort(10)['minutes_reparation']:.0f} minutes de revenu. "
        f"Soirée normale : {soiree:g} h de chasse. Temps de retour au dernier feu non compté.",
        "",
        "| Niveau | Minutes par niveau | Perte d'expérience | Réparation | Coût d'une mort | Coût en écus (réparation) | "
        f"Part de la soirée à {M['morts_par_heure_prudent']} mort/h | à {MORTS_PAR_HEURE} mort/h | à {M['morts_par_heure_risque']} mort/h |",
        "|---|---|---|---|---|---|---|---|---|",
    ]
    depassements = []
    for n in NIVEAUX:
        c = cout_mort(n)
        parts = [m * soiree * c["minutes"] / (soiree * 60.0) for m in (M["morts_par_heure_prudent"], MORTS_PAR_HEURE, M["morts_par_heure_risque"])]
        l.append(
            f"| {n} | {fr(minutes_par_niveau(n), 1)} | {fr(c['minutes_xp'], 1)} min | {fr(c['minutes_reparation'], 0)} min | "
            f"{fr(c['minutes'], 1)} min | {fr(c['ecus_reparation'])} | {parts[0] * 100:.0f} % | {parts[1] * 100:.0f} % | {parts[2] * 100:.0f} % |"
        )
        if parts[1] > M["part_soiree_acceptable"]:
            depassements.append((n, parts[1]))
    l.append("")
    if depassements:
        l.append(
            f"Au rythme normal ({MORTS_PAR_HEURE} mort/h), la mort dépasse {M['part_soiree_acceptable'] * 100:.0f} % de la soirée aux niveaux "
            + ", ".join(f"{n} ({p * 100:.0f} %)" for n, p in depassements)
            + " : la perte d'expérience croît avec la durée d'un niveau, pas la réparation. Hypothèse à confirmer par la mesure du nombre réel de morts par heure."
        )
    else:
        l.append(f"La mort reste sous {M['part_soiree_acceptable'] * 100:.0f} % de la soirée à tous les niveaux contrôlés.")
    l.append("")

    RAPPORTS.mkdir(exist_ok=True)
    (RAPPORTS / "prix_mort.md").write_text("\n".join(l), encoding="utf-8", newline="\n")
    print("\n".join(l))
    return 0


if __name__ == "__main__":
    sys.exit(main())
