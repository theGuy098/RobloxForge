# Rapport W13_T3_fiche

Tâche : fiche de personnage et pastille de comparaison, pages client, drapeau désactivé.

## 1. Fichiers créés ou modifiés

Créés (aucun fichier existant modifié) :

- `/home/user/RobloxForge/src/shared/logic/SheetViewModel.lua` (logique pure)
- `/home/user/RobloxForge/tests/SheetViewModel.spec.lua` (26 tests)
- `/home/user/RobloxForge/src/client/ui/pages/CharacterSheetPage.lua` (page, `id = "characterSheet"`)
- `/home/user/RobloxForge/src/client/ui/ItemCompareBadge.lua` (pastille, non branchée)
- `/home/user/RobloxForge/docs/fiche_integration.md` (branchement détaillé)
- `/home/user/RobloxForge/docs/rapports_agents/W13_T3_fiche.md` (ce rapport)

Note : ces fichiers ont déjà été inclus dans le commit `853e4fc` par l'orchestrateur. Je n'ai rien commité.

Lus en entier pour la tâche, sans modification : `CharacterSheet.lua`, `ItemCompare.lua`, `TrainingDummy.lua`, leurs tests,
`docs/personnage_interface.md`, `docs/rapports_agents/W6_T2_personnage.md`, `docs/bible_ui.md`, `ItemDetail.lua` (lecture seule),
`ClassesPage.lua`, `CharacterPage.lua`, `PageManager.lua`, `Theme.lua`, `State.lua`, `Hud.lua`, `MenuEntries.lua`.

## 2. Comportement

- **SheetViewModel** (pur, sans Roblox, sans texte français) :
  - `formatSigned(value, decimals?)` et `formatPercent(fraction, decimals?)` : « +12 », « −3 », « 0 », « +5 % ». Un nombre
    qui s'arrondit à zéro s'affiche « 0 » sans signe, ton neutre. Moitié arrondie vers le haut. Renvoie `nil` si la valeur n'est pas finie.
  - `sortStats(values, order)` : ordre canonique d'abord, inconnues ensuite par ordre alphabétique. Valeurs non finies écartées.
  - `equipmentState(equipment, slots)` : arme et emplacements d'armure, `empty` quand rien n'est porté, liste des emplacements libres.
  - `build(sections, omitted)` : transforme la sortie de `CharacterSheet.build` en vue (ton `positif`/`negatif`/`neutre`
    par ligne, clé `titleKey` par section, notes). Une entrée invalide donne `valid = false` sans erreur.
- **CharacterSheetPage** : lit `State.player`, `State.forge`, `State.classes`, `State.destiny`. Construit les descripteurs
  d'équipement depuis `forge.items`, `forge.equipment` et `forge.equippedWeaponId`. Crée `Stats` et `Classes` une fois
  (même données que `BalanceSim`). Cadence de l'arme prise dans `CombatConfig.autoAttack` par catégorie. Affiche l'équipement
  puis les cinq sections de `CharacterSheet`, et les valeurs non calculées dans une carte à part. Aucun appel serveur.
  Un toucher sur une ligne ouvre son explication ; un second toucher la referme. Les lignes font au moins 44 px (`Theme.touchSize`).
  État vide : « Rien n'est équipé… » et « Aucune donnée pour cette section ». Chargement : « Chargement… ».
- **ItemCompareBadge** : `build(parent, formatted, order?)` crée une pastille cuir avec texte crème (contraste 7,02 : 1)
  et liseré coloré selon le ton. La couleur n'est jamais le seul signe : le texte porte déjà « + » ou « − ».

## 3. Lignes de branchement pour l'orchestrateur (rien n'a été écrit dans ces fichiers)

1. `src/shared/data/ServerConfig.lua`, dans `features`, après `social = false, ...` :
   `characterSheet = false, -- fiche du personnage : à valider en Studio`
2. `tests/FeatureFlags.spec.lua` (autre tâche) : ajouter `"characterSheet"` dans `RISKY_FLAGS` et dans `EXPECTED_FLAGS`
   (la liste passe à 15). Sans cela, ce test échoue. Même ajout dans `tools/lune/check_flags.luau`.
3. `src/shared/logic/MenuEntries.lua`, table `SPECS` :
   `{ id = "characterSheet", key = "menu_fiche", shortcut = "G", feature = "characterSheet" },`
4. `src/client/ui/Hud.lua`, table `OPTIONAL_PAGES` (vers la ligne 102), après `achievements` :
   `characterSheet = function() return require(script.Parent.pages.CharacterSheetPage) end,`
5. Textes : ajouter dans `Strings.lua` et `StringsEn.lua` les 20 clés du tableau ci-dessous.
   Ce fichier ne les modifie pas.
6. Plus tard, dans `ItemDetail.lua`, pour la comparaison (voir `docs/fiche_integration.md`, section 4) :
   `ItemCompareBadge.build(box, ItemCompare.format(line), index)` pour chaque ligne de `ItemCompare.diff(...).lines`.

Clés à ajouter (FR / EN) :

| Clé | Français | Anglais |
|---|---|---|
| `menu_fiche` | Fiche | Sheet |
| `ui_fiche_loading` | Chargement… | Loading… |
| `ui_fiche_header` | Niveau %d  ·  %s | Level %d  ·  %s |
| `ui_fiche_no_class` | Sans classe | No class |
| `ui_fiche_invalid` | Fiche indisponible pour le moment. | Sheet unavailable for now. |
| `ui_fiche_section_equipment` | Équipement | Equipment |
| `ui_fiche_section_attributs` | Attributs | Attributes |
| `ui_fiche_section_offense` | Offense | Offense |
| `ui_fiche_section_defense` | Défense | Defense |
| `ui_fiche_section_resistances` | Résistances | Resistances |
| `ui_fiche_section_utilitaire` | Utilitaire | Utility |
| `ui_fiche_empty_section` | Aucune donnée pour cette section. | No data for this section. |
| `ui_fiche_empty_equipment` | Rien n'est équipé. Équipe une arme et des pièces d'armure depuis l'inventaire pour voir leurs effets. | Nothing is equipped. Equip a weapon and armour pieces from the inventory to see their effects. |
| `ui_fiche_slot_weapon` | Arme | Weapon |
| `ui_fiche_slot_casque` | Casque | Helmet |
| `ui_fiche_slot_plastron` | Plastron | Chestplate |
| `ui_fiche_slot_bottes` | Bottes | Boots |
| `ui_fiche_slot_free` | Emplacement libre | Empty slot |
| `ui_fiche_notes_title` | Valeurs non calculées | Values not computed |
| `ui_fiche_not_computed` | Non calculé : %s | Not computed: %s |

Tant que ces clés manquent, `Strings.get` renvoie la clé elle-même. Le contrôle `tools/lune/verifier_traductions`
signalera les écarts.

## 4. Résultats des commandes

- `lune run tools/lune/run_tests SheetViewModel` : **26 passés, 0 échoué**.
- `stylua --check` sur les 4 fichiers Lua : OK.
- `selene` sur les 4 fichiers Lua : **0 erreur, 0 avertissement**.
- `luau-lsp analyze` sur `SheetViewModel.lua`, `ItemCompareBadge.lua`, `CharacterSheetPage.lua` : **0 erreur**.

Les tests de la page et de la pastille ne sont pas écrits : elles touchent à l'interface Roblox, qui ne se teste pas sous Lune.

## 5. Limites, points fragiles, à valider en Studio

- **Rien n'a été testé dans Roblox Studio.** Mise en page, tailles réelles des lignes, ouverture des explications au toucher,
  contraste réel et lisibilité en taille 1,3 sont à valider sur téléphone et sur ordinateur.
- **Vie de référence absente.** « Vie de référence » et « Vie effective » ne peuvent pas être calculées côté client : la
  pool de vie vit dans `CombatService.healthPool` côté serveur et n'est pas dans `StateChanged`. La fiche les liste comme
  « non calculées ». Pour les afficher, il faut ajouter le champ à la photographie de `ProgressionService`.
- **Libellés français dans `CharacterSheet.lua`.** Ses libellés (« Dégâts de base », « Points non dépensés », etc.) sont
  écrits en dur et ne passent pas par `Strings`. Ce fichier n'est pas dans ma liste, je ne l'ai pas modifié.
- **Résistances et statuts.** Aucun statut actif n'est lu côté client : multiplicateur de dégâts reçus à 1, résistances omises.
- **Bug existant hors périmètre** : `ItemDetail.lua`, ligne 194, passe le niveau de l'objet à `ItemStats` au lieu du numéro de modèle
  (déjà signalé dans `W6_T2_personnage.md`). À corriger avant d'utiliser la pastille dans l'infobulle.
- **Constantes de conception** : aucune nouvelle constante n'a été introduite. Les cadences et le critique viennent de `CombatConfig`.
