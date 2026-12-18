# Rapport W6_T2_personnage

Tâche : création de personnage, comparaison d'équipement, tableau de bord, mannequin d'entraînement,
mode spectateur (suggestions #21, #84, #86, #27, #37).

## 1. Fichiers créés (aucun fichier existant modifié)

Modules purs :
- `/home/user/RobloxForge/src/shared/logic/CharacterCreation.lua`
- `/home/user/RobloxForge/src/shared/logic/ItemCompare.lua`
- `/home/user/RobloxForge/src/shared/logic/CharacterSheet.lua`
- `/home/user/RobloxForge/src/shared/logic/TrainingDummy.lua`
- `/home/user/RobloxForge/src/shared/logic/Spectate.lua`

Tests :
- `/home/user/RobloxForge/tests/CharacterCreation.spec.lua` (40 tests)
- `/home/user/RobloxForge/tests/ItemCompare.spec.lua` (35 tests)
- `/home/user/RobloxForge/tests/CharacterSheet.spec.lua` (26 tests)
- `/home/user/RobloxForge/tests/TrainingDummy.spec.lua` (28 tests)
- `/home/user/RobloxForge/tests/Spectate.spec.lua` (32 tests)

Documentation :
- `/home/user/RobloxForge/docs/personnage_interface.md`
- `/home/user/RobloxForge/docs/rapports_agents/W6_T2_personnage.md` (ce fichier)

Fichier régénéré (artefact de vérification, pas de source) : `/home/user/RobloxForge/sourcemap.json`, par `rojo sourcemap`.

## 2. Comportement résumé

- **CharacterCreation** : nom de 3 à 20 caractères (lettres ASCII et accentuées du français, chiffres, espaces simples,
  tirets, apostrophes), lettre requise au début et à la fin, mots réservés (`admin`, `roblox`, etc., liste extensible).
  Classes proposées : les communes uniquement (les autres s'obtiennent en jeu). Apparence : matière et thème de tenue
  (`ArmorData`). Tirages déterministes par graine (Park-Miller, pas de `math.random`). Récapitulatif en français avec les
  stats favorisées et leur bonus réel.
- **ItemCompare** : résout des armes (`WeaponCatalog`) et des armures (`ArmorData`). Compare `Puissance` (ItemStats),
  `Dégâts` (ItemStats.damageFactor, armes seulement) et `Niveau d'objet`, plus une ligne `Tenue` si la tenue change.
  Verdict `meilleur`, `équivalent`, `inférieur` ou `mixte`. Format `+12`, `−3`, `+8 %`, couleur logique `positif`/`negatif`/`neutre`.
- **CharacterSheet** : cinq sections (Attributs, Offense, Défense, Résistances, Utilitaire). Chaque valeur vient d'un module
  existant. Les valeurs impossibles à calculer sont omises et listées dans le second retour.
- **TrainingDummy** : compte les dégâts, DPS sur 5 s et 15 s, durée, record, réinitialisation après 8 s sans coup,
  barre cosmétique, jamais de mort, rapport en français.
- **Spectate** : candidats (groupe d'abord, puis alliés à portée), parcours suivant/précédent en boucle, options de relance
  (repos, ville, sur place après 20 s contre un boss avec groupe vivant), minuteurs bornés.

## 3. Lignes de branchement pour l'orchestrateur

Aucune ligne obligatoire : les modules ne sont appelés par aucun fichier existant. Rien n'a été ajouté dans
`src/client/init.client.lua`, `src/server/init.server.lua`, `default.project.json`, `RemoteDefinitions.lua` ni `docs/journal.md`.

Branchements possibles dans une tâche suivante (UI, serveur) :
- Écran de création : `require` de `logic/CharacterCreation` ; appels `startableClasses`, `validateName`, `validate`, `summary`, `randomize`.
- Infobulle d'équipement (`ItemDetail.lua`) : `ItemCompare.diff(equipped, candidate, playerLevel)` puis `ItemCompare.format` par ligne.
- Panneau personnage : `CharacterSheet.build(profile, equipment, derived)`, avec `derived.stats` et `derived.classes` issus de `Stats.new` et `Classes.new`.
- Mort : `Spectate.candidates` et `Spectate.respawnOptions` ; parcours `Spectate.next` / `prev`.
- Mannequin : une instance `TrainingDummy.new()` par joueur, alimentée par les dégâts validés côté serveur.

## 4. Résultats des commandes

- `lune run tools/lune/run_tests` par filtre : CharacterCreation 40/40, ItemCompare 35/35, CharacterSheet 26/26,
  TrainingDummy 28/28, Spectate 32/32. Total 161 tests, 0 échec.
- `stylua` appliqué aux 5 modules et aux 5 specs.
- `selene` : 0 erreur, 0 avertissement sur les 10 fichiers.
- `luau-lsp analyze` : aucune erreur de typage dans mes fichiers. Les seuls messages restants sont des `UnknownGlobal`
  (`describe`, `it`, `expect`) dans les specs, les mêmes que dans les specs existantes (globales TestEZ absentes des définitions).

## 5. Points fragiles, limites, à valider

- **Rien n'a été testé dans Roblox Studio.** Les modules sont purs, mais l'intégration (UI, services) reste à valider.
- **Défense** : les données d'armure n'ont aucune réduction chiffrée (`BalanceSim` le confirme). « Vie effective » ne
  tient donc compte que du multiplicateur de dégâts reçus fourni par l'appelant. Le bonus de défense du destin s'affiche
  tel quel, sans effet sur le calcul.
- **Bonus de tenue** : aucune valeur dans les données. Le module signale seulement le changement de tenue (ligne `Tenue`, sans chiffre).
- **Apparence** : `MenuCharacter` copie l'avatar Roblox du joueur et n'a aucun paramètre applicable. Seules la matière et le
  thème de tenue sont proposés, car le rendu d'armure les sait appliquer. Les palettes de `NpcLook` (PNJ) n'ont pas été
  reprises pour les joueurs.
- **Classes au départ** : seules les communes sont proposées. C'est une règle de conception déduite de `Classes.rollClass`, à confirmer.
- **Constantes de conception** (à valider en jeu, non tirées des données) : `Spectate.RANGE` 150 studs, `REST_DELAY` 5 s,
  `TOWN_DELAY` 15 s, `ON_SITE_DELAY` 20 s, `MAX_TIMER` 120 s ; `TrainingDummy` : `barHealth` 1000 (cosmétique),
  fenêtres 5 s et 15 s, réinitialisation 8 s (imposée par la tâche).
- **DPS** : formule reprise de `BalanceSim` (Force x facteur x critique / cadence). La cadence d'arme n'existe pas dans
  les données : elle doit être fournie par l'appelant, sinon le DPS est omis (signalé).
- **Verdict `mixte`** : avec le catalogue seul, niveau et modèle évoluent ensemble, donc `mixte` n'apparaît pas. Il survient
  avec des objets forgés, dont le niveau ne suit pas le numéro de modèle. Le cas est couvert par un test.
- **Incohérence existante, hors de mon périmètre** : `src/client/ui/ItemDetail.lua`, ligne 194, passe à `ItemStats` le niveau
  de l'objet (`piece.level` ou `weapon.itemLevel`) à la place du numéro de modèle. Le « Bonus du modèle » affiché est donc
  faux (par exemple, une arme de niveau 10 affiche le bonus d'un modèle 10). `ItemCompare` utilise le bon numéro de modèle
  (`piece.index` ou les chiffres de l'identifiant). À corriger par l'orchestrateur ou une tâche UI : les deux affichages
  divergeraient sinon.
- Les modules d'accessibilité (`Accessibility.lua`) et d'effets de statut (`StatusEffects.lua`) n'ont été utilisés que pour la
  limite de résistance (`StatusEffects.RESISTANCE_CAP`). Les couleurs ne sont pas décidées ici : la logique renvoie des tons,
  l'interface choisit les couleurs.
- `ItemCompare.diff` et `formatNumber` utilisent des espaces simples pour les milliers, et non l'espace insécable fine
  française, qui peut manquer dans la police Roblox.
