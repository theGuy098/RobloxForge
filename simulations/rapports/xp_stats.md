# Rapport : XP, stats, avancements, économie

## 1. Courbe d'XP et temps de grind

Temps par niveau : `T(n) = 10 x (1 + (n - 1) / 30) ^ b` minutes pour n <= 300, avec `b` choisi pour que `T(300) = 240` minutes ; **plateau à 240 minutes (4 h) pour tout n >= 300**.
XP requise : `T(n) x xpParMinute(n)`, avec `xpParMinute(n) = 40 + 4n`.

| Niveau n | Minutes pour n -> n+1 | XP requise | XP / monstre | Temps cumulé depuis le niveau 1 |
|---|---|---|---|---|
| 1 | 10.0 min | 440 | 7.3 | 0.0 h |
| 2 | 10.4 min | 501 | 8.0 | 0.2 h |
| 5 | 11.8 min | 708 | 10.0 | 0.7 h |
| 10 | 14.2 min | 1 133 | 13.3 | 1.8 h |
| 25 | 21.8 min | 3 054 | 23.3 | 6.2 h |
| 50 | 36.1 min | 8 674 | 40.0 | 18.1 h |
| 100 | 69.3 min | 30 485 | 73.3 | 61.4 h |
| 150 | 107.0 min | 68 486 | 106.7 | 134.2 h |
| 199 | 2.46 h | 123 331 | 139.3 | 237.6 h |
| 200 | 2.47 h | 124 643 | 140.0 | 240.1 h |
| 300 | 4.00 h | 297 600 | 206.7 | 561.5 h |
| 400 | 4.00 h | 393 600 | 273.3 | 961.5 h |
| 500 | 4.00 h | 489 600 | 340.0 | 1 361.5 h |
| 1000 | 4.00 h | 969 600 | 673.3 | 3 361.5 h |

Temps cumulé jusqu'au niveau 100 : 61.4 h ; niveau 200 : 240.1 h ; niveau 300 : 561.5 h.

## 2. Simulation de grind (2000 joueurs virtuels, kills aléatoires)

| Niveau | Théorie (min) | Simulé (min) | Écart |
|---|---|---|---|
| 1 | 10.0 | 10.0 | +0.49 % |
| 10 | 14.2 | 14.1 | -0.16 % |
| 50 | 36.1 | 36.1 | -0.11 % |
| 100 | 69.3 | 69.5 | +0.25 % |
| 200 | 148.4 | 148.5 | +0.10 % |
| 300 | 240.0 | 239.8 | -0.07 % |

Écart maximal : 0.49 % (seuil 2 %).

## 3. Gain par point de stat

Valeur d'une stat : `base(n) x (1 + c)^p`, avec `base(n) = 10 x (1 + 0,05 x (n - 1))`, `c = 0,35 %` et `p` points investis dans la stat.
Un point apporte donc **+c % de la valeur actuelle de la stat** : gain relatif constant ; gain absolu proportionnel à la valeur, donc croissant avec le niveau.

| Niveau | Points totaux (3 x n + 60 de départ) | Cas | Stat avant | Gain absolu du point suivant | Gain relatif |
|---|---|---|---|---|---|
| 1 | 63 | plafond 60 % dans la stat | 11.4 | 0.040 | 0.350 % |
| 1 | 63 | réparti sur 6 stats | 10.4 | 0.036 | 0.350 % |
| 1 | 63 | aucun point | 10.0 | 0.035 | 0.350 % |
| 10 | 90 | plafond 60 % dans la stat | 17.5 | 0.061 | 0.350 % |
| 10 | 90 | réparti sur 6 stats | 15.3 | 0.053 | 0.350 % |
| 10 | 90 | aucun point | 14.5 | 0.051 | 0.350 % |
| 50 | 210 | plafond 60 % dans la stat | 53.6 | 0.188 | 0.350 % |
| 50 | 210 | réparti sur 6 stats | 39.0 | 0.136 | 0.350 % |
| 50 | 210 | aucun point | 34.5 | 0.121 | 0.350 % |
| 100 | 360 | plafond 60 % dans la stat | 126.6 | 0.443 | 0.350 % |
| 100 | 360 | réparti sur 6 stats | 73.4 | 0.257 | 0.350 % |
| 100 | 360 | aucun point | 59.5 | 0.208 | 0.350 % |
| 200 | 660 | plafond 60 % dans la stat | 436.8 | 1.529 | 0.350 % |
| 200 | 660 | réparti sur 6 stats | 160.8 | 0.563 | 0.350 % |
| 200 | 660 | aucun point | 109.5 | 0.383 | 0.350 % |
| 300 | 960 | plafond 60 % dans la stat | 1193.4 | 4.177 | 0.350 % |
| 300 | 960 | réparti sur 6 stats | 279.0 | 0.976 | 0.350 % |
| 300 | 960 | aucun point | 159.5 | 0.558 | 0.350 % |
| 500 | 1560 | plafond 60 % dans la stat | 6829.7 | 23.904 | 0.350 % |
| 500 | 1560 | réparti sur 6 stats | 643.7 | 2.253 | 0.350 % |
| 500 | 1560 | aucun point | 259.5 | 0.908 | 0.350 % |

Gain relatif : min 0.3500 %, max 0.3500 %, dispersion 0.000 % de la moyenne.

### Puissance d'un build spécialisé (stat principale plafonnée à 60 %) au niveau n

| Niveau | Points max dans la stat | Spécialisé | Réparti sur 6 stats | Rapport |
|---|---|---|---|---|
| 1 | 37 | 11 | 10 | x1.10 |
| 50 | 126 | 54 | 39 | x1.37 |
| 100 | 216 | 127 | 73 | x1.72 |
| 200 | 396 | 437 | 161 | x2.72 |
| 300 | 576 | 1193 | 279 | x4.28 |
| 500 | 936 | 6830 | 644 | x10.61 |

Jusqu'au niveau 300, le plafond de 60 % limite l'avantage d'un build spécialisé à x4.28 (contre x12,4 sans plafond). **Au-delà de 300, cet avantage continue de croître** (la différence de points croît linéairement, l'effet est exponentiel) : à surveiller, voir `design_systemes.md` §2.3.

## 3 bis. Effet d'une stat selon la classe et l'activité

Combat : multiplicateur `1 + (r - 1) x affinité` (non plafonné). Activité hors combat : bonus saturant `bonusMax x (1 - 1 / r_eff)`, donc borné par `bonusMax`. `r = 1,0035^points`.

Exemple au niveau 100 (300 points au total) : 180 points (60 %) dans **Endurance**.

| Classe | Activité | Affinité | Effet de l'Endurance |
|---|---|---|---|
| Épéiste (combat) | Combat (PV et résistance) | 1.0 | PV x1.88 |
| Épéiste (combat) | Forge (puissance de l'objet, max +10 %) | 0.4 | +2.59 % de puissance sur l'objet forgé |
| Forgeron (métier) | Combat (PV et résistance) | 0.6 | PV x1.53 |
| Forgeron (métier) | Forge (puissance de l'objet, max +10 %) | 1.0 | +4.67 % de puissance sur l'objet forgé |

- 60 points en Endurance : bonus de forge d'un forgeron = +1.89 % (borné à +10 %).
- 180 points en Endurance : bonus de forge d'un forgeron = +4.67 % (borné à +10 %).
- 540 points en Endurance : bonus de forge d'un forgeron = +8.48 % (borné à +10 %).

## 4. Avancements (niveaux 100, 200, 300...)

| Avancement | Niveau | Stat renforcée | Bonus | Continent débloqué |
|---|---|---|---|---|
| 1 | 100 | Force | +15 % | - |
| 2 | 200 | Agilite | +18 % | Ysmark |
| 3 | 300 | Intelligence | +21 % | - |
| 4 | 400 | Endurance | +24 % | Sahrane |
| 5 | 500 | Esprit | +27 % | - |
| 6 | 600 | Concentration | +30 % | Thornavel |
| 7 | 700 | Force | +30 % | - |
| 8 | 800 | Agilite | +30 % | Oryndel |
| 9 | 900 | Intelligence | +30 % | - |
| 10 | 1000 | Endurance | +30 % | - |

## 5. Économie de référence

Revenu horaire de référence : `H(n) = 300 x (1 + n / 20)` Écus par heure de farm au niveau n.

| Niveau | Écus / heure | Écus / monstre | Boss de zone (x15) | Réattribution complète | Réattribution d'une stat | Livre commun |
|---|---|---|---|---|---|---|
| 1 | 315 | 0.9 | 13 | 630 | 189 | 300 |
| 10 | 450 | 1.2 | 19 | 900 | 270 | 300 |
| 50 | 1 050 | 2.9 | 44 | 2 100 | 630 | 300 |
| 100 | 1 800 | 5.0 | 75 | 3 600 | 1 080 | 300 |
| 200 | 3 300 | 9.2 | 138 | 6 600 | 1 980 | 300 |
| 300 | 4 800 | 13.3 | 200 | 9 600 | 2 880 | 300 |
