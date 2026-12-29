# Branchement : réglages sauvés

Drapeau `reglagesSauves`, éteint. Langue, volumes, accessibilité et qualité reviennent avec le joueur.
`DataSchema.lua` inchangé : les champs `settings` suffisent. `settings.options.language` marque « déjà sauvé ».
`LanguageController.lua` inchangé.

## Lignes à ajouter
1. `ServerConfig.lua`, dans `features` : `reglagesSauves = false, -- réglages gardés dans le profil`
   Pour l'essayer : `"reglagesSauves",` dans `profiles.tranche.features`. Jamais dans `balade` (pas de sauvegarde).
2. `RemoteDefinitionsExtra.lua`, fin de `builders` : `require("./remotes/Reglages") :: any,`
3. `init.server.lua`, juste avant le commentaire « 4. Profils des joueurs » :
```lua
if wanted.ProgressionService then
	startFeature("reglagesSauves", "ReglagesService", function()
		return require(script.services.ReglagesService)
	end)
end
```
4. `init.client.lua`, juste après le bloc `startOptional("audioMix", ...)` :
```lua
	startOptional("reglagesSauves", "SettingsScreen", function()
		return require(script.ui.SettingsScreen)
	end)
```

## Comportement
- Envoi 2 s après un changement (panneau, menu ou page unique) et à la fermeture du panneau.
  Un départ dans ces 2 s perd le dernier changement.
- À l'arrivée, un réglage changé avant la réponse du serveur est gardé.

## Tests
`lune run tools/lune/run_tests --seulement ReglagesService SettingsModel TextesEnDur RemotesAudit WiringStatic`
`WiringStatic` (b) reste rouge tant que la ligne 2 manque.

## Studio (non vu, client non testé sous Lune)
Profil `tranche` avec le drapeau : changer langue, musique et taille du texte, quitter, revenir.
La langue reprise arrive après la construction du HUD : vérifier que les textes déjà affichés changent
(sinon, ils ne changent qu'à leur prochaine reconstruction, comme aujourd'hui depuis le panneau).
