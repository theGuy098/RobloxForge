# Contrôles du pilote sur les fiches

Ce qui a été relu dans le code, le 29 décembre 2026. En cas de désaccord avec une fiche, ce fichier gagne. Aucun test lancé pour ces points : lecture seulement.

| Lot | Affirmation de la fiche | Verdict | Preuve |
|---|---|---|---|
| 01 | `towns_visited` compté deux fois | **faux** | `NpcService.lua:1121-1125` émet `placeReached` sans champ `town`, donc `GameEventMap.lua:148` ne s'applique pas |
| 01 | `ArsenalEquip` ouvert en ligne | **gardé** | `LoadoutService.lua:803` appelle `canUseArsenal` à chaque appel et note les refus. Contenu de `canUseArsenal` non relu |
| 02 | Réparation qui rend le profil invalide | **vrai** | `DataHealth.lua:1232-1235` corrige `level`, `unspentPoints` et les stats séparément ; `DataSchema.lua:1165` exige ensuite un total exact |
| 02 | `storage` vidé vers `townStorage` | **voulu** | `DataSchema.lua:388-413` : déplacement vers le coffre du Val d'Aube, sans perte. `HouseService` voit alors un coffre vide |
| 03 | Bâtons mal nommés | **vrai** | `ClassData.lua:133,140,147,154` (`baton_*`) contre `LoadoutService.lua:152-155` et `DestinyData.lua:177-204` (`batons_*`) |
| 03 | `DeathService` mélange deux horloges | **vrai**, sans effet connu en jeu | `DeathService.lua:336` contre `:85` et `:138` |
| 03 | `Mastery.lua` endormi | **vrai** | aucun `require` dans `src` |
| 20 | `Accessibility.defaultBindings()` n'est pas une fonction | **faux** | `Accessibility.lua:205` (fiche corrigée) |

## À corriger après la porte 1
1. **Sauvegarde** : après une réparation du niveau ou des points, refaire le total avant la validation. À traiter avec la version 12 (stats automatiques). Test d'abord.
2. **Bâtons** : un seul nom de catégorie, avec un test qui vérifie que chaque `weaponCategory` existe dans `LoadoutService` et `DestinyData`.
3. **Horloge** de `DeathService.lua:336` : `currentTime()`.

## Reste à contrôler
Lots 19, 21 et 22 : rien n'a encore été relu par le pilote.
