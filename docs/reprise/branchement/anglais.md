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

## Deuxième livraison (rien à ajouter dans les fichiers réservés)
Traduit, sous `nomsAnglais` : répliques composées des habitants (`NomsRepliques` : lignes communes, Brèchemoulin, Hautépine), habitants écrits et arbres de dialogue (`NomsDialogues`), Val d'Aube (repris de `textes/Habitants`), titres et remerciements des quêtes d'habitants, textes composés par le serveur et invites (`NomsGabarits`). Appels ajoutés : `DialogueController`, `DialoguePanel`. Tables côté client : le français source est déjà dans `shared/`.
Non affichés dans `tranche`, donc non traduits : le texte long des quêtes d'habitants (titre, objectif et remerciement seulement), les annonces et noms d'attaques de `BossPhaseData`. La Cave a déjà ses annonces en deux langues (`textes/Donjon`).

## Reste en français
- Répliques de lieu et de région des autres villes que Brèchemoulin et Hautépine (`NpcLines.places`, `regions`).
- Récit d'objets (`ItemLore`, `MaterialLore1-3`), butins propres aux créatures de six régions (`MaterialDropRows`), `CinematicData`.
- Messages composés par d'autres services que les quêtes et les trajets : non inventoriés.
- Succès et fiche du personnage : autre session.
