# Branchement : confort de lecture (daltonisme et taille du texte)

Drapeau `confortLecture`, éteint. Éteint : rien ne change. Allumé avec les réglages par défaut : rien n'est suivi ni modifié.

Constat avant : `Acces_textScale` n'était lu nulle part, les palettes `status` non plus ; seule `RarityFrame` lisait la palette de rareté, à la construction.

Fichiers : `src/client/ui/ConfortLecture.lua`, `src/shared/logic/ConfortLecture.lua`, `tests/ConfortLecture.spec.lua`, `tools/interface/controler_confort.luau` ; `RarityFrame.lua` (rend la main au nouveau module) et `HitFeelController.lua` (dégâts reçus : « - » et couleur), sous drapeau.

## Lignes à ajouter
- `ServerConfig.lua`, `features` : `confortLecture = false,`
- `init.client.lua`, avec les autres `startOptional` :
  `startOptional("confortLecture", "ConfortLecture", function()`
  `	return require(script.ui.ConfortLecture)`
  `end)`
- `FeatureFlags.spec.lua` : le nom, si la liste y est fermée.
- Pour garder les réglages d'une partie à l'autre : `reglagesSauves`.

## Choix
- Texte agrandi tant qu'il tient dans sa boîte (sinon on s'arrête avant, jamais sous la taille d'origine) ; 40 points au plus ; les textes `TextScaled` ne bougent pas. Dans les petites boîtes fixes, le gain est donc faible ou nul.
- Les palettes d'`AccessibilityData` sont retouchées en clarté (contraste 4,5 : 1). La nuit, le commun (gris) et le légendaire (or) restent.
- Onglet ou filtre choisi (vert parmi des bruns) : un trait en plus.

## Contrôle
`lune run tools/lune/run_tests ConfortLecture` ; `lune run tools/interface/controler_confort <taille> <fr|en>` (long : l'atelier à lui seul prend plusieurs minutes, donner la liste des scènes en 5e argument).

Résultat (outil, hors Roblox) : 0 faute nouvelle au texte x1,3 en deutéranopie, toutes les scènes, 640x360, 844x390, 1280x720, français et anglais ; 0 aussi à x0,9 en tritanopie (640x360, français, sans l'atelier).

## Reste, non traité
- Couleur seule : repère de cible verrouillée (`Verrouillage.lua`), points d'étape de la forge, barres de récolte.
- Zones de danger au sol : déjà en couleurs Okabe-Ito avec motif, inchangées. Jauges et or : inchangés.
- Bouton survolé à la souris : teinte d'origine éclaircie le temps du survol.

## À regarder dans Studio (rien n'y a été essayé)
Changer les deux réglages page ouverte, revenir au défaut ; barre de capacités et chiffres de dégâts au texte le plus grand ; fluidité à l'ouverture du sac.
