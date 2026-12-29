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

**Points de la lame équipée** (serveur, `ForgeFeux.effetsDe`, lus une fois par objet) : dureté = dégâts, tranchant = critique, poids = recul, éclat = étourdissement du coup final, souplesse = usure à la chute. La « vente » est retirée : rien ne rachète un objet.

**Modèle des armes trouvées** (`LootService.capModel`) : plafonné à celui qu'un forgeron atteint au même niveau avec la meilleure matière (niveau 10 : modèle 8). Butin neuf seulement. Le marchand garde son offre affichée.

**Recommencer** : bouton en bas à gauche dès qu'un geste est fait ; rien n'est pris.

**Échange** : dernier geste, `ForgeFree` et `Craft` répondent `in_trade` si les matières sont promises (avec ou sans le drapeau).

**Tests** : `ForgeGestes`, `ForgeGestesCombat`, `ForgeGestesCoupures`, `ForgeGestesQualite`, `ForgePremiere`, `ForgeAnim`, `ButinEnAttente` ; `lune run tools/forge/controler tout tout`.

**Dans Studio** (téléphone) : enclume → Forge → « Forger à la main » → cinq gestes → nom → « La prendre en main » ; « Recommencer » ; frapper avec deux lames différentes ; fiche du sac.

**Non testé** : Studio, corps 3D, page Forge et fiche du sac à l'écran, coupure d'un vrai ProfileStore.
