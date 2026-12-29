# Branchement : forge en cinq gestes (`forgeGestes`)

**Branché par le pilote** (drapeau, service, contrôleur, textes). Aucune ligne à ajouter dans un fichier réservé.

**Règle (plan §15.1), drapeau allumé**
- Épées, haches, lances, dagues, masses, fléaux : faits seulement à la main. `ForgeFree`, `Craft`, `BuyWeapon` et `shop` les refusent.
- Arcs, arbalètes, bâtons : ancien chemin. Armures : inchangées.
- Armes trouvées (butin, coffres, boss, marchands) : elles restent.

**Qualité** (`item.quality`, 0 à 100, multiplie la puissance par 0,90 à 1,10 dans `ItemStats.itemBonus`, un seul endroit ; absente : rien)
- Forgée : 40, +12 par geste juste (chauffe selon le métal, façon selon le cœur, trempe selon la chauffe, finition selon le manche), +12 au plus avec le niveau de forge. Sans hasard. Haldren dit après chaque geste s'il était juste.
- Trouvée : 20 à 60. À modèle égal, la pire arme forgée bat la meilleure trouvée (signature 1,1).
- Barème : `ForgeGestesData.qualite`.

**Échange** : le dernier geste répond `in_trade` si les matières sont promises ; rien n'est pris.

**Tests** : `ForgeGestes`, `ForgeGestesCoupures`, `ForgeGestesQualite`, `ForgePremiere`, `ForgeAnim`, `ButinEnAttente` ; `lune run tools/forge/controler tout tout`.

**Dans Studio** (téléphone) : enclume → Forge → « Forger à la main » → cinq gestes → nom → « La prendre en main » ; ligne « Qualité » qui se resserre ; fiche du sac ; sous le bouton, l'ancienne forge (arcs, bâtons, armures).

**Non testé** : Studio, corps 3D, page Forge et fiche du sac à l'écran, coupure d'un vrai ProfileStore.

**Restes à décider**
- Les cinq qualités en points (dégâts, critiques, usure, recul) sont affichées mais aucun combat ne les lit.
- Le modèle d'une arme trouvée (1 à 26, jusqu'à +25 %) peut dépasser celui d'une arme forgée.
- `ForgeFree` et `Craft` ne regardent pas les matières promises dans un échange.
- Après un geste validé, aucun bouton pour recommencer (`Forge5Ouvrir "abandonner"` existe).
