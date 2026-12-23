# Chantier histoire

État : prologue et chapitre 1 écrits et jouables **en simulation**, éteints par défaut (`story`).
**Rien n'a tourné dans Roblox Studio** : ni les services, ni l'invite, ni le panneau, ni les positions. Lire PD §3 (secret d'auteur) avant d'écrire.

## Ce qui existe
- **Faits de jeu** : `GameEventMap.plan`, émis par `GameEvents.emit` depuis `NpcService` (conversation, arrivée), `WorldService` (monstre avec zone, espèce et région ; récolte), `QuestService` (remise). `GameEvents` prévient `QuestService` puis `StoryService`.
- **Dialogues** : `DialogueTree` (conditions, négation `!`, `flag:x=valeur`, départs conditionnels), `DialogueFlow.applyEffects` (effets tout ou rien, une seule fois, choix définitif), `DialogueService.play` (scène de l'histoire), `DialogueController` et `DialoguePanel`.
- **Moteur** : `StoryFlow` (pur). `apply(récit, profil, évènement, extra)` est le seul point d'écriture de `mainQuest`. 14 types d'objectifs, embranchements `when`, `validate`.
- **Service** : `StoryService` place les personnages, joue les scènes, contrôle les gestes (bon point, distance, hauteur), suit les trajets, verse les récompenses, alimente journal et flèche.
- **Récit** (`src/shared/data/histoire/`) : `Prologue` (c0_00 à c0_10), `Chapitre1` (c1_01 à c1_08), `Gens`, `Lieux` (seules coordonnées du récit), `Ecriture`, `Recit` (assemblage). Côté serveur seulement (`src/server/histoire/`) : `Suite` (squelette des 62 quêtes des chapitres 2 à 8), `Drapeaux` (11 choix : où écrits, où relus), `RecitComplet`. Textes d'interface : `textes/Histoire.lua`.
- `NpcService` : un PNJ `forge = true` porte les étiquettes de forge et d'atelier (elles n'existaient que dans le monde de test : forger était impossible sur le continent).

## Branchement exact
**Fait** (étapes 1 à 5, drapeau `story` éteint).
1. `ServerConfig.features` : `story = false, -- histoire : demande aussi quests et dialogue`
2. `tests/FeatureFlags.spec.lua` : ajouter `"story"` à la liste et augmenter le compte de un.
3. `RemoteDefinitionsExtra`, `builders` : `require("./remotes/Story") :: any,`
4. `StringsExtra`, `packs` : `Histoire = require("./textes/Histoire"),`
5. `init.server.lua`, juste après le bloc `startFeature("dialogue", …)`, donc avant `NpcService.spawnWorld()` :
```lua
startFeature("story", "StoryService", function()
	return require(script.services.StoryService)
end)
```
6. Côté client, rien : `DialogueController` écoute `StoryState` si `story` est vrai.
7. Pour jouer : `story`, `quests`, `dialogue` à `true` (et `guide` pour la flèche). `story` remplace l'ancien prologue. Si une pièce manque, `StoryService` écrit un avertissement et ne démarre pas : il n'y a alors aucune quête principale.

Les étapes 1, 3, 4 et 5 ont été essayées dans une copie du dépôt : suite complète verte, sauf `FeatureFlags` (étape 2, non faite dans la copie) et `WiringStatic` (remote d'un autre chantier).

## Tests
`StoryFlow` 21, `HistoireRecit` 17, `HistoireSimulation` 8, `DialogueEffets` 16, `MainQuestParcours` 8 ; anciens tests verts. Règle changée exprès dans `GameEventMap.spec` : `weaponForged` émet aussi `forge`.
La simulation joue tout, 16 combinaisons de choix × 12 classes, avec départs en pleine conversation, faits parasites et profil revalidé à chaque pas : aucun blocage, aucune récompense double, chaque réplique vue, chaque drapeau relu. Elle utilise les fonctions pures du serveur, **pas `StoryService` lui-même**. Les relectures des chapitres 2 à 8 ne sont que des étapes annoncées.

## Reste à faire (session Studio)
**D'abord, pour jouer le prologue et le chapitre 1**
1. Faire le branchement, jouer du début à la fin en Studio, corriger ce que la simulation ne voit pas (invite, hauteur du sol, taille des textes, ordre des fenêtres, téléphone).
2. Reposer `Lieux.lua` et `Gens.lua` sur la nouvelle carte. Le Val d'Aube y est provisoirement `anse_aux_mouettes` ; les points n'ont jamais été vus en place.
3. **Fait** : `Suite.lua` et `Drapeaux.lua` sont dans `src/server/histoire/`, avec `RecitComplet.lua` (chapitres écrits + suite), que joue `StoryService`. `shared/data/histoire/Recit` ne contient plus que les chapitres écrits, dont le client lit les textes. Un test refuse tout titre de la suite dans `shared/` ou `client/`. À terme, envoyer aussi les textes au fil du récit.
4. Donjons `cave_qui_respire` et `souterrains_de_la_sylve` : une chasse les remplace. Quand ils existent, émettre `GameEvents.emit(player, "dungeonCleared", { target = id })`, puis retirer `standIn`.
5. Récolte : les quêtes acceptent toute herbe ou tout arbre sauvage (`GatherService`), car `herbe_pale` et `bois_cendre` n'ont pas de point de récolte propre sur le continent (seulement le dossier `Ressources` d'un monde préparé, et quelques coffres de lieux). À poser près du Val si l'on veut la vraie plante.
6. Langue : le journal, la flèche et les messages de quête partent traduits du serveur, donc en français pour tous. Envoyer les clés et traduire dans `QuestController`. Les scènes, elles, suivent la langue du joueur.
7. Corps et visages propres pour Haldren, Odile, Nils, Brune, Pélagie, Morvane ; scènes sans corps aujourd'hui (Mahaut, Bastien, Nell à sa charrette, Lison, Aubin) : le texte s'ouvre sur un point.

**Mise en scène absente** (seul le texte existe) : la chute du géant et la Fête des Lueurs (PD §4), la charrette qui roule vraiment, le cerf blanc, le repos et la nuit, les toits qui changent, les poules, la voiture blanche, la brume et le son des cloches. Une ouverture filmée peut poser `lanterne` elle-même : le choix sera sauté.

**Conséquences écrites en texte seulement** : après `cachette`, la brume, les prix et le service de Morvane ne changent pas dans le monde ; après `dormeur`, le moulin non plus. La réputation ne descend pas sous zéro : un joueur sans réputation à Hautépine ne perd rien.

**Chapitres à écrire** : 62 quêtes, plan en PD §5.6 à §5.12, étapes et embranchements dans `Suite.lua`.
- 2 (`c2_01` à `08`, niv. 30, choix `phare`) ; 3 (`c3_01` à `08`, niv. 42, `oreille`) ; 4 (`c4_01` à `08`, niv. 58, `serment`) ; 5 (`c5_01` à `08`, niv. 75, `eau`) ; 6 (`c6_01` à `08`, niv. 100, `pelerinage`) ; 7 (`c7_01` à `10`, niv. 125, `lame`) ; 8 (`c8_01` à `12`, niv. 165, `severin` et `marques`).
- Pour en écrire un : créer `ChapitreN.lua` sur le modèle de `Chapitre1.lua`, l'ajouter à la liste de `Recit.lua`, retirer ses quêtes et son titre de `Suite.lua`, ajouter ses gens et ses lieux, étendre la simulation. `HistoireRecit` signale ce qui manque.
- Les niveaux et récompenses écrits sont des propositions, jamais équilibrés en jeu.

**Défauts vus ailleurs** : `NpcLines` donne à des habitants quelconques des prénoms réservés au récit ; aucun poste de cuisine sur le continent.
