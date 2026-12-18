# Localisation FR / EN

Statut : le routage est en place pour `Strings.get` (langue réglée par `Strings.setLanguage`), et le contrôleur client choisit la langue au démarrage. Le français reste la langue par défaut : tant que rien n'a choisi l'anglais, `Strings.get` renvoie exactement ce qu'il renvoyait avant. Les branchements restants (ligne d'appel dans `init.client.lua`, routage du marché) sont listés dans « Branchements à faire ».

## Fichiers

| Fichier | Rôle |
|---|---|
| `src/shared/data/Strings.lua` | Table française de l'interface. Référence. Ne pas éditer pour une traduction. `get` lit la langue active ; `setLanguage` / `getLanguage` la règlent. |
| `src/shared/data/StringsEn.lua` | Table anglaise : mêmes clés, mêmes spécificateurs de format. |
| `src/shared/data/MarketStrings.lua` | Textes français du marché (69 clés). Pas encore routé par langue. |
| `src/shared/data/MarketStringsEn.lua` | Textes anglais du marché : mêmes clés. |
| `src/shared/logic/Locale.lua` | Module pur : langues prises en charge (`SUPPORTED`, `isSupported`), choix de la langue (`resolve`), lecture avec repli (`get`), contrôle (`verify`, `specifiers`, `parseTable`). |
| `src/client/controllers/LanguageController.lua` | Choix de la langue côté client au démarrage (`start`), puis `getLanguage` / `setLanguage`. Ne dépend d'aucun autre contrôleur. |
| `tests/Locale.spec.lua` | Tests du module Locale, dont la comparaison réelle FR/EN des quatre tables. |
| `tests/StringsRouting.spec.lua` | Tests du routage de `Strings.get` : langue, repli, formatage, langue invalide. |
| `tests/UiStringsCoverage.spec.lua` | Couverture des écrans traduits (préfixes `ui_quetes_`, `ui_succes_`, `ui_recompense_`, `ui_reglages_`) : chaque clé existe en FR et EN, non vide, mêmes paramètres de format. Sous Lune, balaye aussi `Strings.lua`. |
| `tools/lune/verifier_traductions.luau` | Contrôle de complétude, à lancer avant chaque livraison de texte. |

## Langue active

- Défaut : `fr`. `Strings.get` ne change pas tant qu'on n'a pas réglé `en`.
- `Strings.setLanguage(code)` accepte `fr` ou `en` (casse ignorée). Une autre valeur renvoie `false` et ne change rien.
- Avec `en`, `Strings.get` lit d'abord `StringsEn`, puis `MarketStringsEn`. Une clé absente de ces tables reprend le français, comme avant. Une clé absente partout renvoie la clé elle-même, comme avant.
- Avec `en`, des arguments de format incompatibles renvoient le gabarit anglais brut (pas d'erreur). Le français garde son comportement d'origine.
- Les noms d'armes, de matériaux et de consommables ajoutés depuis les catalogues ne sont pas dans `StringsEn` : ils restent en français.
- `LanguageController.start()` choisit la langue ainsi : attribut joueur `Language` (si valide), puis `LocalizationService.RobloxLocaleId` (lu sous `pcall`), puis `fr`. Le choix est appliqué à `Strings` ; un second appel est sans effet.
- Le contrôleur ne relit pas la langue en cours de partie : les textes déjà affichés ne changent pas avant le prochain rafraîchissement de l'interface.

## Vérifier

Depuis la racine du dépôt :

```
lune run tools/lune/verifier_traductions   # code 0 = aucun écart
lune run tools/lune/run_tests Locale       # tests du module
```

Le vérificateur relit `Strings.lua` et `MarketStrings.lua` comme texte, car ces modules n'exposent que `get` et `has` et ne permettent pas d'énumérer leurs clés. Le même principe est utilisé par `Locale.parseTable`. Dans Studio, les tests qui relisent le fichier français sont passés sans rien vérifier : la vérification complète se fait sous Lune.

## Règles de traduction

1. **Mêmes clés, rien en plus, rien en moins.** `Locale.verify` le contrôle.
2. **Spécificateurs de format identiques** : même nombre, même ordre, mêmes types (`%d`, `%s`, `%.1f`). Un `%%` français reste `%%`.
3. **Pas de traduction littérale** : le texte anglais doit se lire comme un jeu vidéo anglophone (« Pas assez d'Écus. » devient « Not enough Écus. »).
4. **Noms propres du monde conservés en français** : Orrevane, Gélatin, villes (Brèchemoulin, Hautepine, Croquevase, Cruxmont, Aureval, Cantelame, Brasillon, Vigile-sur-Neige), **Écus**, noms de classes (Épéiste, Hacheur…), titre « O R R E V A N E ». Raison : ce sont des identifiants de design (`docs/classes.md`, `docs/bible_monde.md`) et des noms de lieux ; les traduire demanderait une décision de direction artistique (à trancher par l'auteur du jeu, voir « Questions ouvertes »).
5. **Identifiants de code non traduits** : exemples de saisie contenant des identifiants (`fer_brut:3,lingot_fer:2`) restent tels quels.
6. **Un `%` isolé** (non suivi d'un `%`) est lu par Luau comme un spécificateur de format (`% d`, `% a`). Dans un gabarit formaté, écrire `%%`. Un gabarit jamais formaté peut contenir un `%` simple, mais il doit alors être listé dans `Locale.FORMAT_EXCEPTIONS` (voir ci-dessous).

## Écrans traduits (W12_T6)

Ces écrans n'ont plus de texte en dur : chaque libellé passe par `Strings.get("<clé>")`, et le français reste identique.

| Écran | Fichier | Préfixe de clé |
|---|---|---|
| Journal de quêtes | `src/client/ui/pages/QuestJournalPage.lua` | `ui_quetes_` |
| Succès | `src/client/ui/pages/AchievementsPage.lua` | `ui_succes_` |
| Récompense quotidienne | `src/client/ui/DailyRewardPopup.lua` | `ui_recompense_` |
| Réglages | `src/client/ui/SettingsScreen.lua` | `ui_reglages_` |

- `src/client/ui/LoadingScreenView.lua` ne contient aucun texte affiché (seulement des journaux de débogage). Le titre de `LoadingScreen.lua` (« ORREVANE ») est un nom propre et reste tel quel.
- Les noms des langues (« Français », « English ») restent écrits dans leur propre langue, comme dans tous les sélecteurs de langue.
- Les libellés « X », « + », « - » sont des symboles : ils ne sont pas traduits.
- Les libellés de réglages (volumes, qualité, daltonisme) sont lus au moment de l'affichage, pas à l'ouverture du module : un changement de langue est donc pris en compte à la prochaine ouverture du panneau.
- Les messages `warn` (journaux de débogage) restent en français, selon la convention du projet.

## Glossaire FR -> EN

| Français | Anglais | Note |
|---|---|---|
| Écus | Écus | Monnaie du monde (glossaire : « Écu »). Nom propre, non traduit. |
| Classe / livre de classe | Class / class book | |
| Commune, Rare, Épique, Légendaire | Common, Rare, Epic, Legendary | Raretés. |
| Forge / Forgeron | Forge / Blacksmith | |
| Atelier | Workshop | Lieu de fabrication. |
| Marchand | Merchant | |
| Bibliothécaire | Librarian | PNJ vendeur de livres. |
| Marché / annonce / dépôt | Market / listing / storage | « Mon dépôt » = « My storage ». |
| Taxe de vente | Sales tax | |
| Quête | Quest | |
| Niveau / niv. | Level / lv. | |
| Points à répartir | Points to spend | |
| Force, Agilité, Intelligence, Endurance, Esprit, Concentration | Strength, Agility, Intelligence, Endurance, Spirit, Focus | Stats du joueur. |
| Énergie | Energy | Ressource des compétences. |
| Métiers / Recettes / Consommables | Trades / Recipes / Consumables | |
| Matériaux | Materials | |
| Filon de fer / Herbes pâles | Iron Vein / Pale Herbs | Points de récolte. |
| Slime | Slime | Monstre (nom commun gardé). |
| Crabe de roche / Loup gris | Rock Crab / Grey Wolf | |
| Inventaire / Arsenal / Personnage | Inventory / Arsenal / Character | |
| Rendre la quête / Accepter / Abandonner | Turn in quest / Accept / Abandon | |
| Pas assez de… | Not enough… | |

## Procédure d'ajout d'une langue

1. Créer `src/shared/data/StringsXx.lua` et `src/shared/data/MarketStringsXx.lua` avec exactement les clés de la table française.
2. Ajouter la langue à la liste `available` passée à `Locale.resolve`, et à la table de tables utilisée par `Locale.get`.
3. Ajouter la paire (fichier FR, table traduite) dans `tools/lune/verifier_traductions.luau`.
4. Lancer `lune run tools/lune/verifier_traductions` jusqu'à 0 écart.
5. Ajouter l'option de langue dans les réglages.

## Branchements à faire (orchestrateur)

Fait (W9_T2) : `Strings.lua` route par langue avec `StringsEn` / `MarketStringsEn`, et `Locale.get` n'est pas utilisé pour `Strings` : son repli `[clé]` aurait changé l'affichage des clés absentes. Le repli d'origine (clé nue) est conservé.

Reste à brancher :

1. **`src/client/init.client.lua`** : ajouter `local LanguageController = require(script.controllers.LanguageController)` avec les autres `require` de contrôleurs, puis `pcall(LanguageController.start)` juste après `pcall(DiagnosticController.start)` (avant tout texte affiché). Le module ne dépend d'aucun autre contrôleur.
2. **`src/shared/data/MarketStrings.lua`** : même principe que pour `Strings` (table anglaise `MarketStringsEn`, choix de langue via `Strings.getLanguage`, repli sur le français, clé nue si absente). Non traité en W9_T2, car hors périmètre. Ne pas utiliser `Locale.get` pour la même raison que ci-dessus.
3. **Réglage de langue joueur** : le contrôleur lit l'attribut `Language`. Le poser côté serveur (par exemple `player:SetAttribute("Language", "en")`) quand un réglage de langue existera dans l'écran de réglages. Aucune remote n'est nécessaire pour le choix initial.
4. **Vérification à faire dans Studio** : la lecture de `LocalizationService.RobloxLocaleId` côté client (pcall, repli sur le français).
5. Aucun autre fichier à brancher pour les tests : `tests/Locale.spec.lua` et `tests/StringsRouting.spec.lua` sont découverts automatiquement par `tools/lune/run_tests`.

## Textes non traduits (hors périmètre de cette tâche)

Volumes approximatifs, comptés par guillemets dans les fichiers. Ils restent en français dans la version anglaise : `Locale.get` se replie sur le français pour ces clés (ou sur le texte du catalogue, qui n'est pas passé par `Strings`).

| Source | Volume | Contenu |
|---|---|---|
| `src/shared/data/MaterialLore.lua` | environ 1 300 descriptions | Lore des matériaux, généré par `tools/gen/gen_lore.py`. |
| `src/shared/data/MaterialCatalog.lua` | environ 7 500 lignes (4 300 chaînes) | Noms et métadonnées des matériaux générés. |
| `src/shared/data/NpcLines.lua` | environ 1 170 chaînes | Noms, métiers, tenues et répliques des PNJ générés. |
| `src/shared/data/SkillData.lua` | environ 300 chaînes | Noms et descriptions de compétences. |
| `src/shared/data/ItemLore.lua` | environ 57 chaînes | Catégories d'armes, compétences d'arme, raretés. |
| `src/shared/data/WeaponCatalog.lua` | 31 noms | Noms des armes hors armes de départ (les départs sont dans `Strings`). |
| `src/shared/data/ConsumableData.lua` | 11 noms | Noms des consommables (les principaux sont dans `Strings`). |
| `src/shared/data/NpcVoices.lua` | 315 répliques | Déjà en anglais côté voix (fichiers audio). Le texte affiché à l'écran reste à aligner. |
| `src/shared/logic/QuestViewModel.lua` | quelques dizaines de chaînes | Titres de sections (« Verrouillées », « Terminées », « Périodique », « Récolte »), étiquettes de statut et « Série : N jours ». Construits dans la logique, hors périmètre de W12_T6 : ils restent en français en anglais. |

Ces contenus massifs demandent un traitement par lot (génération ou relecture), pas une table à la main. Ils sont à traiter dans une tâche dédiée.

## Problèmes relevés dans le français (non corrigés ici)

- `Strings.lua`, `hud_error_cap_reached` : « Plafond de 60 % atteint » contient un `%` isolé. Sans argument, le gabarit est renvoyé tel quel, donc il s'affiche correctement ; le texte anglais garde la même forme pour que la comparaison de format reste vraie.
- `Strings.lua`, `forge_failure_lose` : « perdre 40 % des matériaux » contient un `%` isolé que Luau lit comme `% d`. Ce gabarit n'est jamais formaté (il est passé en argument à `forge_failure_choice`). Il est donc listé dans `Locale.FORMAT_EXCEPTIONS`. Correction propre : écrire `40 %%` seulement si le gabarit est formaté, puis retirer la clé de l'exception.

## Questions ouvertes

- Faut-il traduire les noms de classes (63 entrées) ? Choix retenu : non, noms propres du monde.
- Les noms de monstres « Gélatin » et le personnage du même nom restent-ils identiques en anglais ? Choix retenu : oui.
