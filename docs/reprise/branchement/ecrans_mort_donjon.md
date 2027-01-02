# Branchement : écran de mort et fenêtre de donjon

**Drapeaux** : `ecranMort` (neuf, éteint) pour l'écran de mort ; la fenêtre suit `dungeons` (éteint). `death` doit aussi être allumé pour que le serveur envoie `DeathState`.

## Lignes à ajouter (fichiers réservés)
- `ServerConfig.lua`, `features` : `ecranMort = false, -- écran de mort côté joueur` (et `"ecranMort",` dans le profil où est `"death"`).
- `src/client/init.client.lua`, après le bloc `startOptional("death", ...)` :
  ```lua
  startOptional("ecranMort", "EcranMortController", function()
  	return require(script.controllers.EcranMortController)
  end)
  ```
- `StringsExtra.lua`, table `packs` : `EcranMort = optional("EcranMort", "ecranMort"),` et `FenetreDonjon = optional("FenetreDonjon", "dungeons"),`.
- `FeatureFlags.spec.lua` : déclarer `ecranMort` si la liste l'exige.
- Rien pour la fenêtre : `DungeonController.start()` démarre `FenetreDonjonController`.

## Fichiers
`src/client/ui/EcranMort.lua`, `src/client/ui/FenetreDonjon.lua`, `src/client/controllers/EcranMortController.lua`, `src/client/controllers/FenetreDonjonController.lua`, `src/client/controllers/DungeonController.lua` (ajout du démarrage), `src/shared/data/donjons/Vitrine.lua`, `src/shared/data/textes/{EcranMort,FenetreDonjon}.lua`, `tests/{EcranMort,FenetreDonjon}.spec.lua`, `tools/interface/scene_mort_donjon.luau`.

## Tests
`lune run tools/lune/run_tests --seulement EcranMort`, puis `FenetreDonjon`.

## À savoir
- `Vitrine` ne décrit que trois donjons (Cave, Sylve, Phare). Un donjon ajouté doit y avoir sa fiche, sinon ses trois pierres restent comme avant.
- La réapparition est celle de Roblox : le bouton « Revenir au feu » attend le nouveau personnage, puis ferme.
- Le client ne connaît ni les difficultés finies ni les potions : ces refus s'écrivent sur le bouton après la demande.
- Se déconnecter mort : la peine est déjà comptée, aucun écran au retour.

## À regarder dans Studio
Monde gris puis couleurs au retour ; un seul repère « Voir le donjon » (les pierres ne se déclenchent plus) ; bouton « Quitter » face au boss.

## Non testé
Aucun essai dans Studio ni image regardée. La déconnexion est simulée côté client seulement.
