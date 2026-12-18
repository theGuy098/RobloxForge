# Fiche du personnage : branchement

Tâches W13_T3 (fichiers livrés) et W14_T2 (branchement au menu). La fiche est branchée au HUD derrière le drapeau
`characterSheet`, qui vaut `false` : sans drapeau actif, le menu est strictement identique à avant.

## 1. Fichiers

- `src/shared/logic/SheetViewModel.lua` : logique pure. Formats signés, tri des stats, état de l'équipement, vue de la
  fiche à partir de `CharacterSheet.build`. Aucun texte français : les titres sortent sous forme de clés `ui_fiche_section_*`.
- `tests/SheetViewModel.spec.lua` : 26 tests.
- `src/client/ui/pages/CharacterSheetPage.lua` : la page (`id = "characterSheet"`, `start` vide, `build`).
- `src/client/ui/ItemCompareBadge.lua` : pastille « +x / −x » pour une ligne d'`ItemCompare.format`. Pas encore branchée.
- `src/shared/logic/MenuEntries.lua` : entrée `characterSheet` (touche P, clé `menu_fiche`).
- `tests/HudMenuEntries.spec.lua` : tests de l'entrée fiche, touches réservées (HUD et combat) incluses.
- `src/shared/data/ServerConfig.lua` : `characterSheet = false` dans `features`.
- `src/client/ui/Hud.lua` : `OPTIONAL_PAGES.characterSheet`. La page apparaît après « Quêtes » et « Succès », juste après « Classes ».
- `src/shared/data/Strings.lua`, `StringsEn.lua` : 20 clés `ui_fiche_*` et `menu_fiche`, FR et EN.
- `tests/FeatureFlags.spec.lua`, `tools/lune/check_flags.luau` : `characterSheet` ajouté aux listes de drapeaux risqués.
- `src/client/ui/ItemDetail.lua` : correction du numéro de modèle (section 4).

## 2. Activation

Passer `characterSheet` à `true` dans `ServerConfig.features`, après validation en Studio. Il faut alors aussi
retirer `"characterSheet"` de `RISKY_FLAGS` dans `tests/FeatureFlags.spec.lua` et de `RISQUES` dans
`tools/lune/check_flags.luau`, sinon les garde-fous échouent (comportement voulu : activer un drapeau risqué
doit se faire volontairement).

## 3. Touche

La fiche utilise la touche **P**. Ce n'est pas G, comme le proposait le rapport W13 : G est l'ultime du combat
(`CombatController`) et la touche du planeur de monture (`MountController`). Les touches déjà prises par le HUD et le
combat (I, C, K, N, F, J, M, B, T, Q, R, G, V) et par l'armure (Z, X, Y) sont listées dans `HudMenuEntries.spec.lua`.

## 4. Correction dans ItemDetail.lua

Ligne 194 : le « Bonus du modèle » recevait le niveau d'objet de l'armure (`piece.level`, égal à 2 × index) au lieu
du numéro de modèle (`piece.index`, 1 à 26). `ItemCompare` utilise déjà `piece.index`. Pour une arme, le catalogue
range le numéro de modèle dans `itemLevel` (vérifié : les 208 variantes ont le numéro de l'identifiant égal au
niveau), donc la ligne d'arme est correcte et n'a pas été modifiée.

## 5. Branchement futur : pastille de comparaison

`ItemDetail.lua` n'appelle pas encore `ItemCompare`. Quand l'infobulle comparera deux objets :

```lua
local ItemCompare = require(Shared.logic.ItemCompare)
local ItemCompareBadge = require(script.Parent.ItemCompareBadge)
-- ...
local result = ItemCompare.diff(equipped, candidate, playerLevel)
if result ~= nil then
	for index, line in result.lines do
		ItemCompareBadge.build(box, ItemCompare.format(line), index)
	end
end
```

## 6. Limites connues

- **Vie de référence absente côté client.** « Vie effective » et « Vie de référence » sont listées comme
  « non calculées ». La pool de vie vit dans `CombatService.healthPool`, hors de `StateChanged`. Pour l'afficher,
  il faut ajouter le champ à la photographie de `ProgressionService` (tâche serveur).
- **Libellés français de `CharacterSheet.lua`.** Les libellés de ligne (« Dégâts de base », « Points non dépensés », etc.)
  sont écrits en dur et ne passent pas par `Strings`. Ce fichier n'appartient pas à la tâche W14_T2 : à traiter dans une tâche dédiée.
- **Résistances et états.** Aucun statut actif n'est lu côté client : multiplicateur de dégâts reçus à 1, résistances omises.
- **Aucun test Studio.** Mise en page, taille des zones tactiles (44 px minimum), ouverture des explications au toucher,
  couleurs et ordre dans le menu restent à valider en Studio, sur téléphone et sur ordinateur.
