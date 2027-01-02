# Noms en anglais

**Drapeau** `nomsAnglais` (éteint). Éteint : rien ne change. Les tables sont dans `src/shared/data/noms/` (et non `textes/` : `TextesEnDur` exige des paires fr/en dans ce dossier). Point d'entrée léger : `noms/Noms.lua` (`Noms.dire(francais)`), seul envoyé en `balade`.

## À ajouter (pilote)
1. `ServerConfig.lua` : `nomsAnglais = false,` dans `features` ; `"nomsAnglais",` dans le profil `tranche`. Au besoin dans `FeatureFlags.spec.lua`.
2. `init.client.lua`, avec les autres `startOptional` (sans ces lignes, rien n'est traduit) :
```lua
	startOptional("nomsAnglais", "NomsController", function()
		return require(script.controllers.NomsController)
	end)
```
Ce module traduit aussi les invites et les étiquettes des habitants posées par le serveur.

## Pages d'autres agents (une ligne chacune, `local Noms = require(Shared.data.noms.Noms)` en tête)
- `ShopPage.lua` : 68 `Noms.dire(Strings.get("consumable_" .. offer.ref))` ; 73 `Noms.dire(piece.name)` ; 76 `Noms.dire(weapon.name)` ; 90 `Noms.dire(piece.skillName)`.
- `CoffrePage.lua` : 51 et 54, entourer le résultat de `Noms.dire(...)`.
- `MarketPage.lua` : 152, 158-160 entourer de `Noms.dire(...)` ; 533, 620, 702 `Noms.dire(row.name)`.
- `QuestJournalPage.lua` : 84, 88, 182, 217, 273 : `Noms.dire(row.title)` / `Noms.dire(row.objective)`.
- `ArbrePage.lua` : 163-169 `Noms.dire(def.name)` et `Noms.dire(def.description)`.
Les noms de matières de ces pages passent déjà par `ItemIcon.materialName`.

## Tests
`NomsAnglais` (9 verts), `TextesEnDur`, `DemarrageEssai`, `InterfaceMobile`.

## Dans Studio (profil tranche, langue anglaise)
Sac, butin, compétences, barre de boss, invite et étiquette d'un habitant, repère de quête. L'anglais est plus long par endroits : vérifier les boutons.

## Reste en français (non fait)
Récit d'objets (`ItemLore`, `MaterialLore1-3`), répliques des habitants (`NpcLines`, `NpcData`, `DialogueTrees`), quêtes d'habitants (`SideQuestData` : seuls les titres passent ; textes de `NpcRoster`), butins propres aux créatures de six régions (`MaterialDropRows`), succès (`AchievementData`), annonces de boss (`BossPhaseData`, `CinematicData`), textes écrits par le serveur avec un nom dedans.
