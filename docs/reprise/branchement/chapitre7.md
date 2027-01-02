# Chapitre 7 « L'atelier sous la montagne » (c7_01 à c7_10)

Fichiers : `src/server/histoire/Chapitre7.lua`, `tests/Chapitre7.spec.lua`, cette note. Aucun drapeau neuf : l'histoire est déjà derrière `story`.

## Branchement (pilote), **avec ou après les chapitres 4, 5 et 6** (présents dans le dossier au moment de la remise)

Assemblés à l'essai, les chapitres 0 à 8 passent `StoryFlow.validate` sans défaut (après le tri ci-dessous).

`src/server/histoire/Chapitre2Recit.lua`
- avec les `local ChapitreN: any` : `local Chapitre7: any`
- branche jeu : `Chapitre7 = (require :: any)(here.Chapitre7)`
- branche test : `Chapitre7 = (require :: any)("./Chapitre7")`
- dans `assemble` : ajouter `Chapitre7` **après Chapitre6** dans la boucle `for _, chapitre in { ... }` et dans `Recit.build({ ... })`.

`src/server/histoire/RecitComplet.lua`, dans `complete`, juste avant `return whole` (utile tant qu'un chapitre manque : sinon les quêtes « à venir » passent après les écrites et `StoryFlow.validate` refuse les niveaux) :
```lua
	local function byId(a: any, b: any): boolean
		return a.id < b.id
	end
	table.sort(whole.chapters, byId)
	table.sort(whole.quests, byId)
	for index, quest in whole.quests do
		whole.order[quest.id] = index
	end
```
`Suite.lua`, `Drapeaux.lua` : rien à changer (les quêtes écrites remplacent le squelette ; `lame` est écrit en c7_07).

`tests/HistoireSimulation.spec.lua` : ajouter les choix `lame` (et ceux des chapitres 4 à 6) ; il devra savoir jouer le remplaçant de `forge` et la chasse de c7_04/c7_06. Sans cela il échoue (quêtes écrites non atteintes).

Tests : `lune run tools/lune/run_tests --seulement Chapitre7,HistoireRecit,Chapitre3`.

## À regarder dans Studio
- Hauteur et accès des points : Faille d'Ardent (sommet, ~1500 studs), atelier (12400, 7700, à flanc de montagne : aucun bâtiment posé), Cruxmont, Galerie murée. Vérifiés « au sec » seulement.
- Porte de Braise : elle doit s'ouvrir (modèle `porte_braise_fermee` posé ?), sinon le passage se fait à côté ou pas du tout.
- Forger au pied de `atelier_haldren` (il porte `forge`).

## Manquant
- Mise en scène : colosses, genou à terre, arrivée des Veilleurs, départ de Haldren : texte seul.
- Les personnages restent visibles par tous, tout le temps : `val_daube_forgeron` est encore à la forge après sa mort, `atelier_haldren` et « Un visiteur » sont là avant et après. Il faudrait les cacher selon la quête du joueur.
- Modèles et voix d'Ombeline, Kolven, Oda, du visiteur : à faire. Donjons `temple_colosse`, `faille_d_ardent` : une chasse les remplace ; une fois créés, les ajouter à `StoryFlow.DUNGEONS` (le plan de carte nomme le second `faille_ardente` : garder `faille_d_ardent` ou changer les deux).
- « Le feu ne s'éteint plus » et la phrase laissée par les joueurs à la forge (PD §5.11) : non faits.
