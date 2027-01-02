# Branchement : fiche du personnage (`characterSheet`) et succès (`rewards`)

Aucun nouveau drapeau : la fiche reste derrière `characterSheet`, les faits de succès n'agissent que si `rewards` est allumé.
Fichiers : `logic/CharacterSheet`, `logic/Achievements`, `logic/SuccesFaits` (neuf), `data/textes/Succes` (neuf), `tests/FicheVerite` et `tests/SuccesGagnables` (neufs).
Tests : `lune run tools/lune/run_tests --seulement FicheVerite CharacterSheet SheetViewModel Achievements SuccesGagnables StringsExtra`.

## 1. Textes : `data/StringsExtra.lua`, dans `packs`
`Succes = optional("Succes", "rewards"),`

## 2. `client/ui/pages/AchievementsPage.lua`, ligne 113
`local definitions: { any } = require(Shared.logic.Achievements).localize(AchievementData.achievements, Strings.get, Strings.has)`

## 3. `client/ui/pages/CharacterSheetPage.lua` (sans ces lignes la fiche reste fausse)
- `descriptorOf`, dans la table rendue : `upgrade = item.upgrade, quality = item.quality, smithName = item.smithName, durability = item.durability, lame = item.lame,`
- `derived` : `branches = if destiny then destiny.branches else nil,` ; `referenceHp = CharacterSheet.healthPool(stats, player.level),` ;
  `attributs = game:GetService("Players").LocalPlayer:GetAttributes(),`. La page ne se redessine pas quand un attribut change seul.

## 4. `services/GameEvents.lua`, dans `emit` (après le bloc qui ajoute la zone)
Remplacer `local plan, reason = GameEventMap.plan(eventName, payload)` par :
```lua
local plan, reason
if SuccesFaits.NOUVEAUX[eventName] then
	plan = { quests = {}, stats = {} }
else
	plan, reason = GameEventMap.plan(eventName, payload)
end
```
puis, après le test `plan == nil` : `for _, s in SuccesFaits.signals(eventName, payload) do table.insert(plan.stats, s) end`
(`local SuccesFaits = require(Shared.logic.SuccesFaits)` en tête). `GameEventMap` ne change pas.
La zone déduite pour `monsterKilled` (monde local) doit aussi l'être pour les nouveaux faits à champ `zone`.

## 5. Faits à émettre (`pcall(GameEvents.emit, joueur, nom, charge)`, chemins sous `server/services`)
| Fait et charge | Où |
|---|---|
| `playerDied {zone, boss?}` | DeathService:444 |
| `damageDealt {amount, boss?}`, cumulé et envoyé toutes les 2 s au plus | CombatActionService:238 |
| `damageTaken {amount}`, cumulé de même | CombatService:266 |
| `comboHit {amount}` | CombatActionService:415 (coup final touché) |
| `parried` / `perfectDodge {boss?}` | CombatActionService:697 (`parried` vrai) / :666 (invulnérable) |
| `walked {amount, zone}` (mètres), `zoneEntered {zone}` | NpcService:1110 et 1129 |
| `poiReached {zone}`, une fois par lieu (lieu neuf) | NpcService:1129, boucle `found` |
| `bossEngaged {target}`, `bossPhaseCleared {target}`, une fois par combat | BossPhaseService:308-313 |
| `bossKilled` + `solo` (#winners == 1), `duration`, `downed`, `finalBlow` | WorldService:1070, ReperesMonstresService:212 |
| `monsterKilled` + `elite`, `night` | WorldService:1055 (`fact`) |
| `lootCollected {boss}` | WorldService:1088 (boss : aujourd'hui aucun fait) |
| `resourceGathered` + `zone` | GatherService:118, WorldService:200, GatherRegionService:387 |
| `chestOpened` + `zone` | ChestService:108 |
| `goldEarned {amount, zone?}` | ProgressionService:173 |
| `wildlifeSeen {zone}` | WorldService, mort d'une bête (`Wildlife`) |
| `forgeLevel {value}` | ForgeService:462 et 493, ForgeGestesService:111 |
| `skillLevel {value}` | CraftingService:164 (niveau de cuisine) |
| `partyJoined` / `guildJoined` | PartyService:139 / GuildeJoueursService:659 |
| `marketSale` (au vendeur) | MarketService:440 |
| `citiesAllied {value}` | ReputationService:157 |
| `introSeen` | ProgressionService:257, OuvertureService:214 et 292 |
| `destinyXp {amount}` | DestinyService:77 |
| `classChosen` / `bookObtained` | ClassService:135 / :90 (succès seulement) |
| `weaponsOwned {value}` (modèles distincts), `armorOwned {value}` | ForgeService:596 et 689, LootService |
| `legendaryObtained` | LootService:97, ForgeService:452-522 |

## Reste et limites
- Aujourd'hui 246 succès sur 294 n'avancent jamais ; après branchement il en reste 1 : `carnet_du_chasseur` (le profil ne garde pas les espèces vues).
- « Harnais complet » (cibles 10 et 30) ne peut pas compter 3 pièces portées : il compte les pièces d'armure différentes possédées.
- Les boss de donjon n'émettent pas `bossKilled` (DungeonService n'émet que `dungeonCleared`).
- Non vérifié : assez de lieux et de villes pour les derniers paliers ; rejoindre/quitter un groupe en boucle paierait « Compagnons ».
- Studio : page Succès en anglais, fiche sur téléphone. Le DPS n'est pas comparé à un vrai enchaînement (dégâts et défense le sont).
