# Remappage des touches : branchement

Fonctionnalité désactivée (`ServerConfig.features.keyBindings = false`). Rien ne démarre tant que le drapeau
n'est pas activé. Tout le code est nouveau ; aucun fichier existant n'est modifié par cette tâche.

Fichiers :
- `src/shared/data/KeyBindingData.lua` : actions remappables, contextes, touches par défaut, actions figées, touches réservées.
- `src/shared/logic/KeyBindings.lua` : logique pure (affectation, conflits, échange, réinitialisation, validation, format compact).
- `src/client/controllers/KeyBindController.lua` : registre client `keyFor(action)`, persistance par attributs `Touche_<action>`.
- `tests/KeyBindings.spec.lua` : 38 tests.

## 1. Règles

- Un **contexte** regroupe les actions déclenchables par la même situation de jeu. Deux actions d'un même
  contexte ne partagent jamais une touche. Contextes : `menus`, `combat`, `mount`.
- Un conflit dans le même contexte n'est pas appliqué : `assign` renvoie `conflict` avec l'action concurrente.
  Pour échanger, rappeler `assign(..., true)` : statut `swapped`, les deux actions échangent leurs touches.
- Touches refusées : `Escape`, `Tab`, `Return`, `Slash`, `Backspace`, `Unknown`, `PrintScreen`, `Pause`, `ScrollLock`.
- Actions figées (non remappables, avec raison dans `KeyBindingData.fixedKeys`) : clic souris, garde à la souris,
  pavé numérique, Espace et Entrée (cinématique), Échap, Ctrl (modificateur), Alt et Maj (souris), F9, T (Studio).
- Sauvegarde locale : une touche modifiée devient l'attribut `Touche_<action>` du joueur local. Une touche par
  défaut n'a pas d'attribut. Session seulement : la sauvegarde serveur n'est pas branchée.

## 2. Lignes de branchement (à faire par l'orchestrateur)

1. `src/shared/data/ServerConfig.lua`, bloc `features`, après la ligne `audioMix = false, ...` :
   ```lua
   keyBindings = false, -- remappage des touches (KeyBindController) : à valider en Studio
   ```
2. `src/client/init.client.lua`, après le bloc `startOptional("audioMix", ...)` (lignes 79 à 81) :
   ```lua
   startOptional("keyBindings", "KeyBindController", function()
   	return require(script.controllers.KeyBindController)
   end)
   ```
   `startOptional` appelle `start()` : le registre relit alors les attributs `Touche_*`. Sans ce bloc, `keyFor`
   renvoie les touches par défaut.

Aucune autre ligne n'est nécessaire pour le registre lui-même. Les lignes ci-dessous rendent le remappage effectif
en jeu : elles touchent des fichiers existants et restent à faire, une par une, après validation.

## 3. Branchement des contrôleurs existants

Chaque remplacement suppose `local KeyBindController = require(...)` au même niveau que les autres imports.

| Fichier | Lignes actuelles | Remplacement |
|---|---|---|
| `src/client/ui/Hud.lua` | 328 : `input.KeyCode == entry.shortcut` | `input.KeyCode == (KeyBindController.keyCodeFor(entry.id) or entry.shortcut)` |
| `src/client/ui/Hud.lua` | 248 : `entry.shortcut.Name` dans la légende | nom issu de `KeyBindController.keyFor(entry.id)`, repli sur `entry.shortcut.Name` |
| `src/client/ui/SkillBar.lua` | 19 : `KEYS` ; 222 : `KEYS[index]` | `KeyBindController.keyCodeFor("skill" .. index)` ; `KEYPAD` (ligne 20) reste fixe |
| `src/client/ui/ArmorSkillBar.lua` | 19 : `KEYS` ; 93 : libellé `KEYS[index].Name` ; 160 : `KEYS[index]` | `keyCodeFor("armorSkill" .. index)` ; libellé via `keyFor` |
| `src/client/controllers/combat/CombatController.lua` | 36 à 43 : table `bindings` ; 865 à 900 : `bind()` (boucle ligne 869) | `skill1`, `skill2`, `ultimate`, `guard`, `dodge` lisent `combatSkill1`, `combatSkill2`, `combatUltimate`, `combatGuard`, `combatDodge`. `bind()` n'est appelé qu'une fois : il faut reconstruire les `InputBinding` dans `KeyBindController.onChange`. `attack` reste fixe. |
| `src/client/ui/CombatHud.lua` | 62 : `CombatController.bindings[action]` | même correspondance d'identifiants que ci-dessus |
| `src/client/controllers/MountController.lua` | 24 : `SUMMON_KEY` ; 25 : `GLIDER_KEY` ; 100 et 107 : comparaisons | `keyCodeFor("mountSummon")` et `keyCodeFor("mountGlider")`, lus à chaque entrée |

Identifiants du Hud : `Hud.lua` lignes 44 à 87 et `MenuEntries.lua` (L, U, P) correspondent aux ids `inventory`,
`character`, `classes`, `destiny`, `forge`, `workshop`, `market`, `arsenal`, `quests`, `achievements`, `characterSheet`.
La page `test` (T) n'est pas remappable.

Non traité ici : `src/client/ui/MainMenu.lua`, lignes 25 à 43, contient une liste codée en dur des mêmes touches. Son rôle
(navigation du menu ou filtre) n'est pas établi ; à lire avant de la modifier.

`src/client/ui/pages/SettingsPage.lua` (écrit déjà `Touche_<action>`) s'appuie sur `Accessibility.rebind`. Il faudrait le
faire passer par `KeyBindings.assign` : `Accessibility` ne connaît ni les contextes, ni les touches réservées, ni les
actions de combat.

## 4. Doublons existants à arbitrer (constatés par lecture)

- **F** : `forge` (menus, `Hud.lua` ligne 58, page cachée) et `combatSkill2` (`CombatController.lua` ligne 39). Contextes
  distincts, donc pas de conflit détecté. Un appui sur F ouvre la forge et déclenche la capacité 2 si la forge est visible.
- **G** : `combatUltimate` (`CombatController.lua` ligne 40) et `mountGlider` (`MountController.lua` ligne 25). Les montures
  sont désactivées par défaut.
- **M** : `market` (`Hud.lua` ligne 79) et `mountSummon` (`MountController.lua` ligne 24). Même remarque.
- **Esquive** : `AccessibilityData.defaultBindings.dodge` vaut `LeftControl`, alors que l'esquive réelle est `Q`
  (`combatDodge`). `AccessibilityData.defaultBindings` doit être aligné ou retiré.

## 5. Textes (nouvelles clés, à ajouter dans `Strings.lua` et `StringsEn.lua` par l'orchestrateur)

Tant que les clés n'existent pas, `KeyBindController.labelOf` renvoie le libellé français de `KeyBindingData`.

| Clé | Français | English |
|---|---|---|
| keybind_inventory | Inventaire | Inventory |
| keybind_character | Personnage | Character |
| keybind_classes | Classes | Classes |
| keybind_destiny | Destin | Destiny |
| keybind_forge | Forge | Forge |
| keybind_workshop | Atelier | Workshop |
| keybind_market | Marché | Market |
| keybind_arsenal | Arsenal | Arsenal |
| keybind_quests | Quêtes | Quests |
| keybind_achievements | Succès | Achievements |
| keybind_characterSheet | Fiche du personnage | Character sheet |
| keybind_combatSkill1 | Capacité 1 (combat) | Combat skill 1 |
| keybind_combatSkill2 | Capacité 2 (combat) | Combat skill 2 |
| keybind_combatUltimate | Ultime | Ultimate |
| keybind_combatGuard | Garde | Guard |
| keybind_combatDodge | Esquive | Dodge |
| keybind_skill1 à keybind_skill4 | Compétence 1 à 4 | Skill 1 to 4 |
| keybind_armorSkill1 à keybind_armorSkill3 | Compétence d'armure 1 à 3 | Armor skill 1 to 3 |
| keybind_mountSummon | Invoquer la monture | Summon mount |
| keybind_mountGlider | Planeur | Glider |

## 6. À valider en Studio

- `GetAttributeChangedSignal` et `SetAttribute(nom, nil)` sur le joueur local.
- `Enum.KeyCode[nom]` résolu par `pcall` : un nom inconnu renvoie `nil` sans erreur.
- Rebinding des `InputAction` de CombatController après un changement (`onChange`).
- Aucun contrôleur n'appelle encore `keyFor` : le remappage est sans effet en jeu tant que la section 3 n'est pas faite.
