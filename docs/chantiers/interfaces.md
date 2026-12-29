# Chantier interfaces

**Rien ici n'a tourné dans Roblox Studio.** Vérifié : tests hors ligne, types, et images de `docs/captures/interfaces/`.
Ces images sont des simulations : un mannequin en blocs et un dessin 2D, calculés avec la logique du jeu.

## Actif dès l'envoi, sans drapeau (remplace l'existant)
- **Palette** : `ui/Palette` (jour ivoire, nuit, or, raretés, objets tenus) ; `Theme` est bâti dessus.
- **Menu en rond** : `ui/MarkMenu`, `ui/RadialMenuView`, `logic/RadialMenu`. Touche H, croix haute, ou la marque au
  doigt. Remplace la colonne de `Hud.lua` ; les raccourcis de chaque page restent. Échap range tout.
  La seconde invite des PNJ (forge, atelier, marché) prenait aussi H : elle est passée sur 5 (`NpcData.servicePrompt`), puis sur 7 et clic du stick gauche à la manette (l'écran de forge prend 1 à 6 et L1).
- **Écran vide** : `logic/HudVisibility`, `ui/HudFade`, `ui/CombatPulse`. Vie, énergie et expérience ne se montrent que
  si elles changent ; compétences en combat seulement. Au doigt, attaque et esquive restent.
  Barres de compétences recentrées sur téléphone (celle de classe sortait de l'écran).
- **Fenêtre d'or** : `ui/GoldWindow.show({ title, text, choices, seconds, urgent, closed })`. Attend la fin du combat.
  Personne ne l'appelle encore : à l'histoire de s'en servir, rarement.

## Branché, drapeaux coupés par défaut
- **Gestes d'ouverture** : `controllers/InterfaceGestures`, poses et objets dans `data/GestureData`, règles dans
  `logic/GestureTimeline`. Menu, carte, inventaire, journal, personnage, classes, forge, marché, contrats.
  Sans ce module, les pages s'ouvrent tout de suite.
- **Émotes et phrases** : `controllers/EmoteController`, `data/EmoteData` (12 gestes, 8 phrases). Touche O, croix basse.

`StringsExtra.lua`, dans `packs` :
```lua
Interfaces = require("./textes/Interfaces"),
```
`RemoteDefinitionsExtra.lua`, dans `builders` :
```lua
require("./remotes/Gestes") :: any,
```
`ServerConfig.lua`, dans `features` :
```lua
interfaceGestures = false, -- gestes du corps à l'ouverture des pages : à voir en Studio
emotes = false, -- roue des gestes et des phrases : à voir en Studio
```
`init.client.lua`, avec les autres `startOptional`, donc **avant** `Hud.start()` :
```lua
startOptional("interfaceGestures", "InterfaceGestures", function()
	return require(script.controllers.InterfaceGestures)
end)
startOptional("emotes", "EmoteController", function()
	return require(script.controllers.EmoteController)
end)
```
Relais serveur : `src/server/services/GestureService.lua` (drapeau `emotes`), écrit et branché par la session
principale, vérifié par les types seulement.

## À regarder en Studio
- Place de la page sur l'objet tenu, vitesse des gestes, or vivant, lisibilité sur un vrai téléphone.
- Bulles `TextChatService:DisplayBubble` ; contours coupés par les `CanvasGroup` ; coût des fondus sur mobile.
- Écran de 568 px de large ou moins : les compétences de classe chevauchent les boutons de combat (calcul, non vu).

## Vu ailleurs
- `AccessibilityData.palettes.none` recopie les anciennes couleurs ; `docs/bible_ui.md` décrit l'ancienne palette.
- `CombatHud` et `TouchButtons` : quelques légendes écrites en français dans le code.
- Aperçus : `lune run tools/apercus/exporter <f.json>` puis `python3 tools/apercus/dessiner.py <f.json> <dossier>`.
