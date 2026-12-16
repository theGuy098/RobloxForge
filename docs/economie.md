# Économie

> Phase 2. Chiffres issus de `simulations/params.json` et des rapports de `simulations/rapports/` (lancer `python simulations/run_all.py`). La monnaie s'appelle l'**Écu** (nom proposé). Monétisation : **abonnement VIP mensuel** qui réduit les taxes de marché (voir §6) ; le reste du modèle n'est pas décidé.

---

## 1. Principes
1. **Le serveur calcule tout** : gains, taxes, prix de référence.
2. **Un seul indicateur d'étalon : le revenu horaire de farm `H(n)`**. Tous les prix et coûts de service s'expriment en « heures de farm » à un niveau donné, ce qui garde l'économie lisible à tout niveau, sans plafond.
3. **Ce qui entre doit pouvoir sortir** : chaque source d'Écus a un puits (taxes, services).
4. **Aucun loot sur les monstres normaux** : le loot vient des boss, des coffres et des marchés (pas de farm de drop).

---

## 2. Courbe d'XP et temps de grind

`T(n) = 10 × (1 + (n − 1)/30)^1,327` minutes par niveau jusqu'au niveau 300, puis **plateau à 240 minutes (4 h) par niveau** pour tous les niveaux au-delà (décision validée) ; XP requise `T(n) × (40 + 4n)`.

| Niveau n | Durée n → n+1 | XP requise | XP / monstre | Temps cumulé depuis le niveau 1 |
|---|---|---|---|---|
| 1 | 10,0 min | 440 | 7,3 | 0 h |
| 2 | 10,4 min | 501 | 8,0 | 0,2 h |
| 5 | 11,8 min | 708 | 10,0 | 0,7 h |
| 10 | 14,2 min | 1 133 | 13,3 | 1,8 h |
| 25 | 21,8 min | 3 054 | 23,3 | 6,2 h |
| 50 | 36,1 min | 8 674 | 40,0 | 18,1 h |
| 100 | 69,3 min | 30 485 | 73,3 | 61,4 h |
| 150 | 107,0 min | 68 486 | 106,7 | 134,2 h |
| 199 | 2,46 h | 123 331 | 139,3 | 237,6 h |
| 200 | 2,47 h | 124 643 | 140,0 | 240,1 h |
| 300 | 4,00 h | 297 600 | 206,7 | 561,5 h |
| 400 | 4,00 h | 393 600 | 273,3 | 961,5 h |
| 500 | 4,00 h | 489 600 | 340,0 | 1 361,5 h |
| 1 000 | 4,00 h | 969 600 | 673,3 | 3 361,5 h |

**Repères respectés** : 10 min au niveau 1 ; exactement 4 h au niveau 300 (`T(300) = 240,0 min`).

**Simulation de grind** (2 000 joueurs virtuels, kills aléatoires à 6 par minute) : écart entre durée simulée et courbe ≤ **0,49 %** aux niveaux 1, 10, 50, 100, 200, 300 (seuil 2 %).

**Décision validée** : le jeu doit durer plusieurs mois, voire années. Niveau 100 ≈ 61 h, niveau 200 (fin de Valdrenne, premier déblocage de continent) ≈ 240 h, niveau 300 ≈ 561 h de farm de référence, puis **+4 h par niveau** (niveau 400 ≈ 962 h, niveau 1 000 ≈ 3 362 h). Une session de 30 minutes fait gagner environ 3 niveaux au départ.

---

## 3. Gain par point de stat

Valeur d'une stat `base(n) × (1,0035)^p`, avec un **plafond de 60 % des points dans une même stat**. Détail et effets selon la classe et l'activité : `design_systemes.md` §2.

| Niveau | Gain relatif d'un point | Gain absolu (stat sans point) | Gain absolu (stat au plafond) |
|---|---|---|---|
| 1 | 0,350 % | 0,035 | 0,035 |
| 10 | 0,350 % | 0,051 | 0,054 |
| 50 | 0,350 % | 0,121 | 0,165 |
| 100 | 0,350 % | 0,208 | 0,391 |
| 200 | 0,350 % | 0,383 | 1,348 |
| 300 | 0,350 % | 0,558 | 3,683 |
| 500 | 0,350 % | 0,908 | 21,079 |

Dispersion du gain relatif entre bas et haut niveau : **0,000 %** (critère « presque constant » : atteint). Avantage d'un build spécialisé sur un build réparti : ×1,57 (niveau 100), ×2,48 (200), ×3,91 (300), mais ×9,69 au niveau 500 : à surveiller.

---
## 4. Taux de rareté

### Classes (tirage direct, 10 000 000 de tirages)
| Rareté | Cible | Obtenu | Écart (points) |
|---|---|---|---|
| Commune | 99 % | 98,9976 % | −0,0024 |
| Rare | 0,6 % | 0,5997 % | −0,0003 |
| Épique | 0,3 % | 0,3019 % | +0,0019 |
| Légendaire | 0,1 % | 0,1008 % | +0,0008 |

Tolérance ± 0,05 point : **OK**. Population simulée (200 000 serveurs × 50 joueurs actifs, 4 ans) : 1,024 % de détenteurs non communs.

### Équipement (forge 0, 10 000 000 de tirages)
| Rareté | Cible | Obtenu | Écart (points) |
|---|---|---|---|
| Commun | 99 % | 99,0057 % | +0,0057 |
| Rare | 0,8 % | 0,7964 % | −0,0036 |
| Épique | 0,19 % | 0,1882 % | −0,0018 |
| Légendaire | 0,01 % | 0,0097 % | −0,0003 |

Tolérance ± 0,05 point : **OK**. Un forgeron de forge supérieure produit **toujours** plus de raretés hautes (vérifié de 0 à 1 000).

---

## 5. Revenus de référence et prix

**Revenu horaire de farm** `H(n) = 300 × (1 + n / 20)` Écus par heure à son niveau ; Écus par monstre `H(n) / 360` ; boss de zone ×15 ; quête de combat ×1,5 sur les kills demandés.

| Niveau | Écus / heure | Écus / monstre | Boss de zone | Réattribution complète | Réattribution d'une stat |
|---|---|---|---|---|---|
| 1 | 315 | 0,9 | 13 | 630 | 189 |
| 10 | 450 | 1,2 | 19 | 900 | 270 |
| 50 | 1 050 | 2,9 | 44 | 2 100 | 630 |
| 100 | 1 800 | 5,0 | 75 | 3 600 | 1 080 |
| 200 | 3 300 | 9,2 | 138 | 6 600 | 1 980 |
| 300 | 4 800 | 13,3 | 200 | 9 600 | 2 880 |

### Prix de référence (estimation initiale, sans historique de marché)
- **Livre de classe commune** : **300 Écus** chez les PNJ, achat illimité.
- **Objet** de niveau `n` : `1,5 × H(n) × coefficientRareté`, avec coefficient **commun 1, rare 6, épique 30, légendaire 150**.

| Niveau d'objet | Commun | Rare | Épique | Légendaire |
|---|---|---|---|---|
| 1 | 473 | 2 835 | 14 175 | 70 875 |
| 50 | 1 575 | 9 450 | 47 250 | 236 250 |
| 100 | 2 700 | 16 200 | 81 000 | 405 000 |
| 200 | 4 950 | 29 700 | 148 500 | 742 500 |
| 300 | 7 200 | 43 200 | 216 000 | 1 080 000 |

Ces prix servent d'**a priori** ; sur le marché, l'**estimation de valeur** devient la médiane des 20 dernières ventes comparables (même catégorie, rareté, tranche de niveau), pondérée par l'ancienneté, affichée avec une fourchette (25e à 75e percentile). Le prix « jouable » d'un livre rare, épique ou légendaire est entièrement fixé par le marché.

---

## 6. Taxes et frais

| Poste | Valeur | Nature |
|---|---|---|
| Taxe de vente (marché) | **12 %** du prix, payée par le vendeur (**6 %** pour un VIP) | Puits (détruite) ; couvre aussi le Courrier d'Écho inter-serveurs |
| Frais d'annonce | **2,5 %** du prix affiché, non remboursé (**1 %** pour un VIP) | Puits |
| Durée d'une annonce | **48 h**, renouvelable | Anti-encombrement |
| Annonces actives par joueur | 20 (proposé) | Anti-monopole **[À VALIDER, phase 8]** |
| Réattribution de stats | 2 h de farm (complète) / 0,6 h (une stat) | Puits |
| Billets de bateau entre continents | ≈ 8 h de farm au niveau de déblocage **[À VALIDER, phase 10]** | Puits |
| Relais de caravane | ≈ 10 min de farm par trajet **[À VALIDER]** | Puits |

Plancher de taxe : 1 Écu par vente (empêche l'évasion fiscale par micro-ventes).

**Abonnement VIP** (mensuel, décision validée) : seul avantage = les taux réduits ci-dessus. Pas d'avantage de stats, de loot ni de rareté. Détails : `design_systemes.md` §11.1.

Exemple : une vente à 100 000 Écus rapporte 85 500 Écus au vendeur standard (taxe 12 000 + annonce 2 500), 93 000 à un VIP (taxe 6 000 + annonce 1 000).

---

## 7. Sources et puits

| Sources d'Écus | Puits d'Écus |
|---|---|
| Monstres normaux | Taxe de vente et frais d'annonce |
| Boss de zone, de donjon, de monde | Réattribution de stats |
| Quêtes de combat | Matériaux et services PNJ (forge, recettes) |
| Revente d'objets aux PNJ (prix plancher bas) | Billets de bateau, Relais de caravane |
| Coffres | Achat de livres communs |

**Cible anti-inflation** : les puits représentent **60 à 70 %** des sources en moyenne sur un serveur actif. Avec les taxes doublées (12 % + 2,5 %), la part du marché dans les puits augmente ; elle se mesure en phase 8 en séparant VIP et non-VIP. À mesurer en phase 8 sur journal de transactions ; si la masse monétaire par joueur actif dérive de plus de 10 % par semaine, on règle la taxe de vente ou les prix PNJ. Journaux conservés : toute transaction, tout loot rare, toute création/destruction d'objet.

---

## 8. Risques économiques et garde-fous

- **Duplication** : chaque objet et livre a un identifiant unique, une transaction est atomique (phase 8), un seul propriétaire à la fois.
- **Monopole** : plafond d'annonces par joueur, détection d'anomalies (prix hors fourchette, ventes circulaires).
- **Flambée du prix des livres non communs** : offre contrôlée (1 quête rare par semaine pour 50 joueurs actifs, livre dans 1 % des cas) ; l'offre est donc rare et le prix vient du marché ; on garde la taxe fixe pour ne pas encourager les contournements.
- **Inflation à long terme** : pas de niveau maximum ⇒ `H(n)` croît linéairement ; les prix sont définis en heures de farm, donc suivent la progression sans réajustement manuel.
- **Monde trop vide** (risque cité) : les marchés inter-serveurs et les zones de farm larges, avec spawns concentrés autour des joueurs, compensent un serveur peu peuplé.

---

## 9. Reproduction

```powershell
python simulations/run_all.py
```

Code de sortie non nul si un taux dépasse la tolérance de ± 0,05 point ou si la simulation de grind s'écarte de plus de 2 % de la courbe. La CI exécute ce script à chaque push.
