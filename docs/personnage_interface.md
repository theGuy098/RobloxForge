# Personnage : création, comparaison, tableau de bord, mannequin, spectateur

Ce document décrit les cinq modules purs livrés par la tâche W6_T2 et le contrat que doit suivre
l'interface (écrans, contrôleurs) pour les utiliser. Aucun de ces modules n'est encore appelé par le jeu :
le branchement se fait dans des fichiers réservés à l'orchestrateur (voir `docs/rapports_agents/W6_T2_personnage.md`).

Tous les modules sont dans `src/shared/logic/`, sans appel à un service Roblox. Les tests sont dans `tests/`.

## 1. CharacterCreation (création de personnage)

- `CharacterCreation.normalizeName(raw) -> string` : retire les espaces de début et de fin, ramène l'apostrophe
  typographique à l'apostrophe droite.
- `CharacterCreation.validateName(raw, extraReserved?) -> { code }` : liste des codes d'erreur du nom, vide si valide.
  Codes : `name_length` (3 à 20 caractères), `name_chars`, `name_double_space`, `name_separator`, `name_edge`
  (lettre requise au début et à la fin), `name_reserved`.
- `CharacterCreation.validate(choices) -> ok, { { field, code, message } }` : valide `{ name, classId, look = { material, theme } }`.
  - Classe : seules les classes **communes** sont proposées à la création (`startableClasses()`).
    Les rares, épiques et légendaires s'obtiennent en jeu ; les laisser au choix contournerait leurs taux de tirage.
  - Apparence : `look.material` (tissu, cuir, plaque) et `look.theme` (les 12 thèmes d'`ArmorData`).
    Ce sont les seuls réglages d'apparence que le jeu sait rendre : `MenuCharacter` copie l'avatar Roblox du joueur
    et ne possède aucun paramètre de visage ou de coiffure. Les palettes de `NpcLook` servent aux PNJ, pas aux joueurs.
- `CharacterCreation.defaults(seed)` : personnage de départ déterministe (nom « Voyageur »).
- `CharacterCreation.randomize(seed)` : tirage déterministe (nom, classe, tenue) parmi des valeurs valides.
- `CharacterCreation.summary(choices) -> string` : récapitulatif en français (nom, classe, stats favorisées avec leur bonus
  réel, points de départ, tenue).

Le tirage utilise un générateur de Park-Miller seedé, jamais `math.random` : une même graine donne toujours le même personnage.

## 2. ItemCompare (comparaison d'équipement)

- `ItemCompare.resolve(descriptor) -> Item | nil, raison` : résout `{ kind = "weapon" | "armor", id, itemLevel?, rarity?, damaged? }`
  en objet complet (catalogue `WeaponCatalog` ou `ArmorData`).
- `ItemCompare.diff(equipped, candidate, playerLevel?) -> Result | nil, raison` : `equipped` ou `candidate` peuvent être `nil`
  (emplacement vide, retrait). `Result = { lines, verdict, score, note? }`.
  - Lignes numériques, dans l'ordre fixe : `Puissance` (`ItemStats.effectivePower`), `Dégâts` (armes uniquement,
    `ItemStats.damageFactor`), `Niveau d'objet`. Chaque ligne porte `from`, `to`, `delta`, `pct` (absent si la valeur de départ est nulle).
  - Ligne `Tenue` (texte) quand la tenue change. Aucune valeur n'est chiffrée pour un bonus de tenue : les données n'en contiennent pas.
  - `verdict` : `meilleur`, `équivalent`, `inférieur` ou `mixte`. `score` : somme pondérée des écarts relatifs de
    `Puissance` et `Dégâts` (`Niveau d'objet` ne compte pas).
  - `playerLevel` bride le niveau des objets comme le fait `ItemStats`. Sans lui, chaque objet est comparé à son propre niveau.
  - `note` : types ou catégories différents, objet abîmé (son état n'entre pas dans les stats).
- `ItemCompare.format(line) -> { text, tone }` : texte en français (`Puissance : 20 → 32 (+12, +60 %)`) et couleur logique
  `positif`, `negatif` ou `neutre`. L'interface traduit le ton en couleur. Le module n'utilise pas de `Color3`.
- `ItemCompare.formatNumber(value, decimals?)` : nombres à la française (espaces de milliers, virgule, signe moins U+2212).

## 3. CharacterSheet (tableau de bord)

- `CharacterSheet.build(profile, equipment, derived) -> sections, omis`.
  - `profile` : `{ level, classId?, stats = { [stat] = points }, unspentPoints?, ecus? }`.
  - `equipment` : `{ weapon = descripteur?, armor = { casque?, plastron?, bottes? } }`.
  - `derived` : `{ stats, classes, destin?, damageTakenMul?, speedMul?, resistances?, referenceHp?, cooldown?, criticalChance?, criticalMultiplier? }`.
    `stats` et `classes` sont les instances de `Stats.new` et `Classes.new` ; le reste est fourni par l'appelant.
  - Sections, toujours dans cet ordre : `Attributs`, `Offense`, `Défense`, `Résistances`, `Utilitaire`.
    Chaque ligne : `{ label, value, tooltip }`, `value` déjà formaté.
  - `omis` : libellés des valeurs qui n'ont pas pu être calculées, avec la raison. L'interface ne doit pas les afficher à 0.
- Formules reprises, sans invention :
  - Attribut = `Stats.effectiveValue` x (1 + bonus de classe), comme `BalanceSim`.
  - Dégâts de base = Force x `ItemStats.damageFactor` ; DPS = dégâts de base x (1 + critique x (multiplicateur - 1)) / cadence.
  - Vie effective = vie de référence / multiplicateur de dégâts reçus. L'armure n'entre pas dans ce calcul : les données ne
    contiennent aucune réduction chiffrée (`BalanceSim` le dit déjà).

## 4. TrainingDummy (mannequin d'entraînement)

- `TrainingDummy.new(config?) -> dummy`. Config : `resetAfter` (8 s), `shortWindow` (5 s), `longWindow` (15 s), `barHealth` (1000, cosmétique).
- `dummy:hit(damage, now) -> events` : événements `hit`, `record` (nouveau maximum), `reset` (réinitialisation préalable
  après une pause), `invalid` (dégât négatif ou non fini, temps qui recule). Rien ne change en cas d'`invalid`.
- `dummy:tick(now) -> events` : à appeler à chaque image ou à intervalle régulier pour réinitialiser pendant une pause.
- `dummy:snapshot(now) -> { total, hits, maxHit, dps5, dps15, combatSeconds, barPercent }`.
  - DPS = dégâts de la fenêtre / durée écoulée bornée par la fenêtre, et d'au moins 1 s.
- `TrainingDummy.report(dummy) -> string` : texte français du combat.
- Le mannequin ne meurt jamais. `barPercent` se vide puis se remplit en boucle, uniquement pour l'affichage.

## 5. Spectate (spectateur et relance)

- `Spectate.candidates(deadPlayer, allies, groupMembers) -> { { id, source, distance? } }` : d'abord le groupe vivant
  (même lointain), puis les alliés vivants dans `Spectate.RANGE`. Tri par distance puis identifiant. Pas de doublon, le mort exclu.
- `Spectate.next(list, currentId?)` et `Spectate.prev(list, currentId?)` : parcours en boucle. Renvoient un identifiant, ou `nil` si la liste est vide.
- `Spectate.respawnOptions(context) -> { { id, label, delaySeconds } }`, dans cet ordre :
  - `repos` (si un point de repos est connu) : délai restant `REST_DELAY` - secondes de mort ;
  - `ville` (toujours) : délai restant `TOWN_DELAY` - secondes de mort ;
  - `sur_place` : seulement si boss, groupe vivant et au moins `ON_SITE_DELAY` secondes de mort, délai 0.
  - Les délais restants sont bornés entre 0 et `MAX_TIMER`.

Constantes à valider en jeu (valeurs de conception, pas issues des données) : `Spectate.RANGE` (150), `REST_DELAY` (5),
`TOWN_DELAY` (15), `ON_SITE_DELAY` (20), `MAX_TIMER` (120).

## Branchement prévu (hors périmètre de cette tâche)

- Écran de création : `CharacterCreation.startableClasses()`, `validateName`, `validate`, `summary`, `randomize`.
- Infobulle d'équipement : `ItemCompare.diff` puis `ItemCompare.format` pour chaque ligne. Voir la remarque sur `variant` dans le rapport.
- Panneau de personnage : `CharacterSheet.build` avec les instances de `Stats` et `Classes` du serveur ou du client.
- Mannequin : une instance de `TrainingDummy` par joueur côté client, alimentée par les dégâts validés par le serveur.
- Mort : `Spectate.candidates` puis `Spectate.respawnOptions` à la mort, `Spectate.next` et `prev` pour le parcours.
