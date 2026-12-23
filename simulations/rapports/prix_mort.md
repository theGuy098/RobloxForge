# Rapport : prix de référence, vente des matériaux de monstres, coût d'une mort

## 1. Écus par heure (plan 16.2)

| Niveau | Cible du plan | Formule `H(n)` | Écart |
|---|---|---|---|
| 10 | 450 | 450 | +0.0 % |
| 30 | 750 | 750 | +0.0 % |
| 60 | 1 200 | 1 200 | +0.0 % |
| 100 | 1 800 | 1 800 | +0.0 % |
| 150 | 2 550 | 2 550 | +0.0 % |
| 200 | 3 300 | 3 300 | +0.0 % |

Un objet commun de son niveau coûte 1,5 h de revenu (plan 16.2), la réattribution complète 2,0 h.

## 2. Vente des matériaux de monstres aux PNJ

Un monstre ordinaire est tué 360 fois par heure (6 par minute) ; il donne `H(n) / 360` écus d'or. Ses matériaux (espérance exacte des tirages de `LootService.monsterDrop`, mesurée par `tools/lune/mesure_butin_materiaux.luau`) se vendent au marchand à 40 % de leur valeur (`artisanat.ratio_vente_pnj`).

| Niveau | Revenu cible | Or direct | Valeur des matériaux par mort | Vente PNJ par heure | Vente / cible | Revenu total | Total / cible |
|---|---|---|---|---|---|---|---|
| 10 | 450 | 450 | 5,5 | 792 | 176 % | 1 242 | 276 % |
| 30 | 750 | 750 | 8,5 | 1 220 | 163 % | 1 970 | 263 % |
| 60 | 1 200 | 1 200 | 26,7 | 3 850 | 321 % | 5 050 | 421 % |
| 100 | 1 800 | 1 800 | 39,8 | 5 732 | 318 % | 7 532 | 418 % |
| 150 | 2 550 | 2 550 | 62,5 | 9 000 | 353 % | 11 550 | 453 % |
| 200 | 3 300 | 3 300 | 72,5 | 10 437 | 316 % | 13 737 | 416 % |

**Constat** : la vente des matériaux seule dépasse le revenu visé aux niveaux 10, 30, 60, 100, 150, 200 (tous les niveaux contrôlés). Le revenu d'un chasseur serait donc de 2,6 à 4,5 fois la cible du plan 16.2, sans compter le butin d'équipement.

### Réglage appliqué

**Or direct des monstres x 0,55** (`economie.facteur_or_monstre`, arrondi au hasard pour garder la moyenne exacte) et **ratio de vente PNJ des matériaux de monstres = 0,065** (`artisanat.ratio_vente_pnj_butin_monstre`, sources creature, monstre), au lieu de 0.4. Le ratio 0.4 reste celui des autres matériaux. Un matériau vendu rapporte au moins 1 écu ; la mesure ci-dessous applique cet arrondi (`vente_par_mort`).

| Niveau | Or direct | Vente des matériaux | Revenu total | Écart à la cible | Part des matériaux |
|---|---|---|---|---|---|
| 10 | 248 | 252 | 500 | +11.0 % | 50 % |
| 30 | 413 | 268 | 681 | -9.2 % | 39 % |
| 60 | 660 | 506 | 1 166 | -2.8 % | 43 % |
| 100 | 990 | 751 | 1 741 | -3.3 % | 43 % |
| 150 | 1 402 | 1 326 | 2 728 | +7.0 % | 49 % |
| 200 | 1 815 | 1 613 | 3 428 | +3.9 % | 47 % |

Écart maximal : 11.0 % (seuil 12 %). Il ne descend pas plus bas pour deux raisons : au niveau 10, la plupart des matériaux valent moins d'un écu au ratio dédié et sont relevés à 1 écu ; la valeur des matériaux par mort est multipliée par 3,2 entre les niveaux 30 et 60 alors que le revenu visé ne l'est que par 1,6. Aplatir les valeurs par tranche dans `MaterialStats` serait le vrai remède.

## 3. Dépenses par heure et net (réglage appliqué)

Hypothèses [HYPOTHESE] : 30 % du revenu repasse en marchandises vendues au marché (taxe 14.5 %) ; 0,50 mort par heure de chasse (réparation : 10 minutes de revenu chacune).

| Niveau | Revenu | Réparations | Taxe de marché | Net par heure | Objet commun | Heures de chasse pour l'acheter |
|---|---|---|---|---|---|---|
| 10 | 450 | 38 | 20 | 393 | 675 | 1,72 h |
| 30 | 750 | 62 | 33 | 655 | 1 125 | 1,72 h |
| 60 | 1 200 | 100 | 52 | 1 048 | 1 800 | 1,72 h |
| 100 | 1 800 | 150 | 78 | 1 572 | 2 700 | 1,72 h |
| 150 | 2 550 | 212 | 111 | 2 227 | 3 825 | 1,72 h |
| 200 | 3 300 | 275 | 144 | 2 881 | 4 950 | 1,72 h |

## 4. Coût d'une mort (plan 14.1)

Perte : 33 % d'un niveau ; avant le niveau 100 la barre s'arrête à zéro (perte moyenne 27.6 % d'un niveau, position dans la barre supposée uniforme) ; réparation : 4 objets x 10 points = 40 points sur 240 par heure de revenu = 10 minutes de revenu. Soirée normale : 2 h de chasse. Temps de retour au dernier feu non compté.

| Niveau | Minutes par niveau | Perte d'expérience | Réparation | Coût d'une mort | Coût en écus (réparation) | Part de la soirée à 0.25 mort/h | à 0.5 mort/h | à 1.0 mort/h |
|---|---|---|---|---|---|---|---|---|
| 10 | 7,9 | 2,2 min | 10 min | 12,2 min | 75 | 5 % | 10 % | 20 % |
| 30 | 24,5 | 6,8 min | 10 min | 16,8 min | 125 | 7 % | 14 % | 28 % |
| 60 | 42,3 | 11,7 min | 10 min | 21,7 min | 200 | 9 % | 18 % | 36 % |
| 100 | 69,3 | 22,9 min | 10 min | 32,9 min | 300 | 14 % | 27 % | 55 % |
| 150 | 107,0 | 35,3 min | 10 min | 45,3 min | 425 | 19 % | 38 % | 76 % |
| 200 | 148,4 | 49,0 min | 10 min | 59,0 min | 550 | 25 % | 49 % | 98 % |

Au rythme normal (0.5 mort/h), la mort dépasse 25 % de la soirée aux niveaux 100 (27 %), 150 (38 %), 200 (49 %) : la perte d'expérience croît avec la durée d'un niveau, pas la réparation. Hypothèse à confirmer par la mesure du nombre réel de morts par heure.
