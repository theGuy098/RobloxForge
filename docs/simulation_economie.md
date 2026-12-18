# Simulation économique

> Généré par `lune run tools/lune/simulation_economie` (depuis la racine du dépôt). Ne pas éditer à la main : relancer le script. Les valeurs marquées [HYPOTHESE] dans `EconomySim.DEFAULTS` ne viennent pas des données de jeu.

Population : 1 000 joueurs, 30 jours, graine 1. Taxes de base : vente 12,0 %, annonce 2,5 % (MarketData.rates.standard).

## Hypothèses

| Paramètre | Valeur | Origine |
|---|---|---|
| Revenu horaire de farm | 300 × (1 + niveau / 20) | ProgressionData.economy |
| Coût de réattribution complète | 2,0 heures de farm | ProgressionData.economy |
| Courbe de niveaux | Progression.minutesPerLevel | ProgressionData.xp |
| Part du farm en quêtes | 15 % | [HYPOTHESE] |
| Part du farm en marchandises | 30 % | [HYPOTHESE] |
| Revente aux PNJ sans hôtel | 10 % de la valeur | [HYPOTHESE] |
| Réparations | 10 % du farm | [HYPOTHESE] |
| Boutique et recettes | 20 % du farm | [HYPOTHESE] |
| Réattribution par jour (profil régulier) | 1,0 % | [HYPOTHESE] |
| Amplitude du temps de jeu quotidien | ± 30 % | [HYPOTHESE] |
| Profil « casual » | 50 % de la population, 0,5 h par jour, réattribution × 0,5 | [HYPOTHESE] |
| Profil « intensive » | 15 % de la population, 3,5 h par jour, réattribution × 1,5 | [HYPOTHESE] |
| Profil « regular » | 35 % de la population, 1,5 h par jour, réattribution × 1,0 | [HYPOTHESE] |

## Résultats par scénario

| Scénario | Sources (écus) | Puits (écus) | Puits / sources | Taxes | Masse finale | Croissance 7 j | Médiane | 90e centile | P90 / médiane |
|---|---|---|---|---|---|---|---|---|---|
| Base (taux de MarketData) | 52 939 853 | 16 280 015 | 30,8 % | 2 002 507 | 36 659 838 | 47,1 % | 20 275 | 125 487 | 6,19 |
| Taxes doublées | 52 939 853 | 18 281 893 | 34,5 % | 4 005 015 | 34 657 960 | 47,1 % | 19 114 | 118 698 | 6,21 |
| Sans hôtel des ventes | 54 320 893 | 14 278 423 | 26,3 % | 0 | 40 042 470 | 47,1 % | 22 225 | 136 923 | 6,16 |

Stabilité sur 5 graines (scénario de base) : ratio puits/sources entre 30,8 % et 31,0 %, croissance 7 jours entre 46,8 % et 47,1 %.

## Masse monétaire par jour

| Jour | Base | Taxes doublées | Sans hôtel |
|---|---|---|---|
| 5 | 2 784 702 | 2 633 160 | 3 040 903 |
| 10 | 7 479 681 | 7 071 891 | 8 168 853 |
| 15 | 13 421 283 | 12 688 429 | 14 659 702 |
| 20 | 20 323 884 | 19 213 623 | 22 199 988 |
| 25 | 28 113 702 | 26 577 641 | 30 709 265 |
| 30 | 36 659 838 | 34 657 960 | 40 042 470 |

## Analyse

- Le ratio puits/sources du scénario de base est de 30,8 %, sous la cible de 60 à 70 % de docs/economie.md §7.
- Doubler les taxes porte ce ratio à 34,5 %, toujours sous la cible.
- Les taxes représentent 12,3 % des puits de base ; les réparations et la boutique en représentent 84,8 %.
- Sans hôtel, la masse finale atteint 40 042 470 écus contre 36 659 838 avec hôtel (+9,2 %) : la revente aux PNJ crée 1 381 040 écus.
- La masse de base croît de 47,1 % sur les 7 derniers jours : les puits ne compensent pas les sources, la masse ne se stabilise pas.
- Sur 5 graines, le ratio de base reste entre 30,8 % et 31,0 % : le bruit du modèle ne change pas la conclusion.
- La richesse est concentrée : le 90e centile vaut 6,2 fois la médiane (125 487 contre 20 275 écus).
- Un joueur intensif finit à 128 801 écus en médiane, soit 15,7 fois un joueur occasionnel.
- Chaque point de taxe totale (1 % du volume de marchandises) rapporte 138 104 écus sur 30 jours.
- Les parts de marchandises (30 %) et de boutique ne sont pas validées : elles pilotent le résultat et sont à mesurer en phase 8.

## Recommandations de réglage

- Taux total de taxe pour atteindre 65 % de puits : **145,8 %** (actuellement 14,5 %). Répartition conservée : vente 120,6 %, annonce 25,1 %.
- Plage acceptable (60 % à 70 %) : taux total entre 126,6 % et 165,0 %.
- Au-delà de 100 % de taxe sur les marchandises, les taxes seules ne suffisent pas : ajouter un puits hors marché.
- Sans changer les taxes, il manque 18 130 890 écus de puits sur 30 jours, soit 604,36 écus par joueur et par jour, à trouver dans la boutique ou les services.
- Ces réglages supposent que le volume de marchandises ne réagit pas aux taxes. Vérifier ce comportement en réel avant d'appliquer un taux.

## Limites

- Modèle agrégé : pas de loot, pas de boss, pas de transport entre villes, pas de forge ; les prix PNJ ne sont pas modélisés.
- MaterialData ne porte aucun prix : la simulation n'en tient pas compte.
- Les hypothèses [HYPOTHESE] dominent le résultat ; la phase 8 doit les remplacer par les journaux de transactions réels.
- Le rapport est déterministe pour une graine donnée ; la stabilité sur plusieurs graines est donnée ci-dessus.

