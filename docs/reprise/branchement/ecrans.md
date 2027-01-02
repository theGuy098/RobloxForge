# Écrans du profil `tranche` sur téléphone

Aucun drapeau neuf, rien à ajouter dans les fichiers réservés.

**Contrôle** : `lune run tools/interface/controler_tranche [taille] [fr|en] [scène]` (tous les drapeaux de `tranche` ; sans argument : 667x375 avec et sans bords, 814x380, 844x390, 932x430, 1280x720, en français et en anglais, 35 à 75 s). `IMAGES=<dossier>` écrit les scènes en JSON. Images : `art/preview/interface/tranche_*.jpg` (aperçus faits hors Roblox : polices et retours à la ligne approchés ; l'outil qui les dessine était temporaire, sur la base de `apercu_carte.py`).

**Corrigé** : annonce d'ultime et compteur de coups montés dans la bande de la barre Roblox au doigt (ils couvraient boss et butin) ; au bureau, compteur descendu, touches de combat à 12 points, guide caché sous la roue.

## À appliquer (hors de mon territoire) : le contrôle reste en échec sans cela
Avec ces deux correctifs, essayés sur une copie : **0 faute**.

`src/client/controllers/RecolteController.lua` (le panneau couvrait compétences, garde, guide et nom du lieu ; « Pêcher » couvrait les compétences)
1. En tête : `HudCurtain`, `LootToast` (`script.Parent.Parent.ui.…`) et `CombatPulse`.
2. `closeGui`, après `gui = nil` : `HudCurtain.cover("Recolte", false)`.
3. `openPanel`, après `gui = screen` : `HudCurtain.cover("Recolte", true)`.
4. `showResult(text)` : tout le corps devient `closeGui()` puis `LootToast.announce(text)` (il passait sur le joystick).
5. `watchWater` : `screen.Enabled = near and not CombatPulse.active() and not HudCurtain.covered()`.
6. Bouton « Pêcher » : `UDim2.new(0.5, 0, 1, -78)` au lieu de `-110`.

`src/client/ui/CartePageMini.lua` (après un combat, arme rangée, la minicarte passait sous l'Ultime) : requérir `script.Parent.CombatPulse` et ajouter `or tactile and CombatPulse.active()` à `local cachee`.

## Trou dans le contrôle existant
`tools/interface/scenes.luau:424-427` pose `categories[1].id`, qui n'existe pas : `CombatHud` n'est **jamais** affiché par `InterfaceMobile`. Correction : `weapons[1].category`. Une fois corrigé, des fautes apparaissent avec la minicarte (640x360 : « Attaque » sur le nom du lieu ; 844x390 : compétences sur le rond).

## À regarder sur le téléphone
Annonce d'ultime en haut (lisible près des boutons de Roblox ?) ; guide avec un long objectif ; pêche et récolte après correctif (le reste de l'écran s'efface pendant le geste).

## Non testé
Rien dans Roblox. Barres vivantes, ruban d'expérience et repère de quête (3D) hors du contrôle. Gestes de forge et arbre : agents `forge` et `arbre`. Forge et mobilier en situation : non montés.
