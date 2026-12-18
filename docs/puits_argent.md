# Puits d'argent : réparations et frais de craft proportionnels à la rareté

Décision de l'utilisateur : les **réparations**, les **frais de craft** et les **achats PNJ** sont des puits d'Écus. Le coût d'un service est le **coût normal** multiplié par un facteur selon la rareté de l'objet concerné.

| Rareté | Multiplicateur | Exemple (coût normal 100 Écus) |
|---|---|---|
| commun | × 1 | 100 |
| rare | × 2 | 200 |
| épique | × 4 | 400 |
| légendaire | × 8 | 800 |

Les multiplicateurs vivent dans `src/shared/data/SinkTuning.lua`. La règle de calcul vit dans `src/shared/logic/SinkCosts.lua` (pur, sans service Roblox) :

- `SinkCosts.repairCost(baseCost, rarity)` et `SinkCosts.craftFee(baseFee, rarity)` renvoient `(montant, nil)` ou `(nil, raison)`.
- Le montant est arrondi **au supérieur** : le joueur ne paie jamais moins que le théorique.
- Raisons de refus : `invalid_base` (négatif, NaN, infini, non numérique, ou au-delà de `maxBaseCost`), `unknown_rarity` (rareté absente de la table, ou non texte).

## Bases de coût

- **Réparation** : `repairBaseCostPerPoint = 4` écus par point de durabilité, repris de `Durability.DEFAULT_CONFIG.repairCostPerPoint` (valeur existante). Le niveau de l'objet reste géré par `Durability.repairCost` (`levelGrowth`) ; `baseCost` est donc le coût déjà calculé par l'appelant.
- **Frais de craft** : `craftBaseFee = 10` écus. **[HYPOTHESE]** : aucune table de jeu ne porte de frais de craft aujourd'hui.
- **Achats PNJ** : pas de nouvelle formule. Les prix d'équipement sont déjà multipliés par rareté via `EquipmentData.priceMultiplier` (rare 6, épique 30, légendaire 150) ; les appliquer une seconde fois compterait deux fois la rareté.

## Effet sur la part des taxes (docs/simulation_economie.md)

Scénario de base du rapport : sources 52 939 853 écus, puits 16 280 015 écus, soit **30,8 %**. Cible : **60 à 70 %**.

Le levier rareté seul est faible. Hypothèses : réparations = 10 % du farm, farm = sources / 1,15 (quêtes 15 %), rareté des objets réparés suivant `EquipmentData.baseWeights` (99 % commun, 0,8 % rare, 0,19 % épique, 0,01 % légendaire). Le multiplicateur moyen sur les réparations vaut alors **≈ 1,014** : +66 000 écus environ, soit une part de puits de **≈ 30,9 %**.

La cible n'est donc pas atteinte par ces puits. L'écart restant (18 130 890 écus, soit 604 écus par joueur et par jour) doit venir d'un puits hors marché, comme le rapport le signale déjà. Les frais de craft et les achats PNJ ne sont pas quantifiables avec les données actuelles.

## Limites

- Aucun service ne répare aujourd'hui : `Durability.repairCost` n'est appelé nulle part. Le puits « réparations » reste donc théorique tant qu'un service de réparation n'existe pas.
- La rareté d'un objet fabriqué n'est connue qu'après le tirage : les frais de craft sont prélevés après un succès, sur la rareté produite.
- Les valeurs `[HYPOTHESE]` (base de craft, plafond de sécurité, distribution de rareté) sont à remplacer par les journaux de transactions en phase 8.
- Non testé en Studio : tout est vérifié sous Lune.
