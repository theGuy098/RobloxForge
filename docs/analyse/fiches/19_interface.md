# Lot 19 : interface (fiche du lecteur-19)

Lu : les 29 fichiers du lot (`registre.py lot 19`), en entier. Vérifié aussi : `src/client/init.client.lua` (lignes 33-54, 96-290), `src/shared/data/ServerConfig.lua` (lignes 61, 86, 91, 117, 206-260), `src/server/services/GestureService.lua` (lignes 30-73), `src/client/ui/PageManager.lua` (lignes 274-296).
Non lus, hors lot : `Demarrage` (ordre des dépendances), `PageManager` (reste), `Theme`, `MenuView`, `TouchMode`, `TouchButtons`, `TouchLayout`, `RadialMenu`, `RadialMenuView`, `GestureTimeline`, `GestureData`, `HeldObjects` dépendances `Rig`, `CombatPulse`, `AnimPlayer`, `Ik`, `AnimDef`, `Texte`, `Strings`, `ItemDetail`, `ItemIcon`, `ArmorBuilder`, `Minimap`, `DiagnosticController`, `CarteNoms`, `CarteVue`, `CarteImages`, `LieuxVisite`, `MapMath`, `Relief`, `ContinentData`, `WorldPlaces`, `MenuEntries`.

## 1. Une ligne par fichier

| Fichier | Ce qu'il fait vraiment | Appelé par | État |
|---|---|---|---|
| `client/controllers/InterfaceGestures.lua` | Le corps fait le geste d'ouverture, l'objet tenu devient la page. Envoie `PlayGesture` au serveur. | init ligne 263, derrière le drapeau `interfaceGestures` | DORMANT (drapeau faux en balade, ServerConfig:86) |
| `client/controllers/KeyBindController.lua` | Registre des touches remappées, relu depuis les attributs `Touche_<action>`. | init ligne 272, drapeau `keyBindings` | DORMANT (drapeau faux, ServerConfig:91 ; aucun appelant, son propre en-tête le dit, ligne 4) |
| `client/controllers/MapAnimController.lua` | Boucle locale : moulin, bannières, lanternes, eau, faune. Faune seulement si `oldWorld`. | init ligne 175 (`controller`, profil balade) | EN LIGNE (balade). Faune inactive (profil balade `oldWorld = false`, ServerConfig:235) |
| `client/controllers/TouchController.lua` | Boutons tactiles de combat, double de CombatHud. | personne | DÉPASSÉ / ÉCARTÉ (en-tête lignes 8-11 : non branché, décision du 22 décembre) |
| `client/ui/CartePage.lua` | Grande carte : pastilles, repère, zoom, voyage. | CarteController (non lu) | EN LIGNE (carte) ; voyage INCOMPLET en balade (drapeau `voyageLibre` faux, ServerConfig:117) |
| `client/ui/CartePageMini.lua` | Minicarte ronde, points utiles, flèche du joueur. | CarteController (non lu) | EN LIGNE si chargée |
| `client/ui/CarteReglages.lua` | Réglages de la minicarte en attributs du joueur (rotation, portée). | CartePage, CartePageMini | EN LIGNE |
| `client/ui/CarteTexte.lua` | Textes FR/EN de la carte. | CartePage, CartePageMini, CarteVoyage | EN LIGNE |
| `client/ui/CarteVoyage.lua` | Voyage libre : demande lieux et arrivée au serveur, voile « En route ». | CartePage | EN LIGNE si `voyageLibre` ; sinon refus (`permis()` faux) |
| `client/ui/DiagnosticOverlay.lua` | Panneau de diagnostic (F9 ou 4 appuis en haut à gauche). | init ligne 99 (`launcher.run`) | EN LIGNE (toujours chargé) |
| `client/ui/Fissure.lua` | Calcul pur de la fêlure d'or (graine, segments). | GoldWindow, LivingGold, MarkMenu | EN LIGNE |
| `client/ui/GlyphView.lua` | Dessine un pictogramme avec des cadres. | Hud, CartePageMini (via Glyphs) | EN LIGNE |
| `client/ui/Glyphs.lua` | Données des 30 pictogrammes au trait. | GlyphView, Hud, tools | EN LIGNE |
| `client/ui/GoldWindow.lua` | Fenêtre d'or du message de la marque, file d'attente, rareté avertie après 3. | non lu, appelé par la logique de jeu | EN LIGNE (à vérifier son appelant) |
| `client/ui/HeldObjects.lua` | Pièces d'objet tenu pendant un geste, replacées chaque image. | InterfaceGestures | DORMANT (suit InterfaceGestures) |
| `client/ui/Hud.lua` | HUD, roue de la marque, menu de pages, raccourcis clavier, postes de forge. | init ligne 107, non chargé en balade (voir §3) | DORMANT en balade ; EN LIGNE dans val_daube |
| `client/ui/HudCurtain.lua` | Rideau : masque les barres quand une fenêtre est ouverte. | CartePageMini, GoldWindow, et autres | EN LIGNE |
| `client/ui/HudFade.lua` | Fondu des barres du bas, selon `HudVisibility`. | barres du HUD | EN LIGNE si la barre est chargée |
| `client/ui/InventoryDoll.lua` | Poupée d'équipement, sac, aperçu, bouton de test. | pages Inventaire (non lu) | EN LIGNE ; le bouton de test est réservé à `ArsenalAccess` |
| `client/ui/LivingGold.lua` | Reflet d'or animé, boucle partagée. | GoldWindow, MarkMenu, pages | EN LIGNE |
| `client/ui/LoadingScreen.lua` | Écran de chargement : titre, astuces, barre. | LoadingScreenView | EN LIGNE |
| `client/ui/LoadingScreenView.lua` | Ferme l'écran sur `MondePret` ou au plus tard après 20 s. | init ligne 236, drapeau `loadingScreen` | DORMANT si le drapeau est faux (non vérifié pour balade) |
| `client/ui/LocalTerrainSampler.lua` | Relevé du relief pour la carte (rayons, ou relevé cuit `MapRelief`). | non lu (carte) | EN LIGNE si appelé |
| `client/ui/MainMenu.lua` | Menu d'arrivée : cache l'interface, décor, caméra, entrée dans le jeu. | init ligne 112, seulement si `profile.menu` | DORMANT en balade (`menu = false`, ServerConfig:233) ; EN LIGNE en val_daube |
| `client/ui/MapRender.lua` | Dessin de la carte manuscrite (tampon RGBA par tranches). | non lu (carte) | EN LIGNE si appelé |
| `client/ui/MarkMenu.lua` | La marque : roue ouverte par H, manette, ou doigt sur la marque. | Hud (ligne 340-345) | DORMANT en balade (dépend de Hud) |
| `client/ui/MenuCharacter.lua` | Copie figée de l'avatar, pose assise. | MenuScene | DORMANT (suit MainMenu) |
| `client/ui/MenuLighting.lua` | Ambiance du menu, restauration de l'éclairage. | MainMenu | DORMANT (suit MainMenu) |
| `client/ui/MenuScene.lua` | Décor 3D du menu : arbre, falaise, cascade, feu, feuilles. | MainMenu | DORMANT (suit MainMenu) |

## 2. Comment ça marche ensemble

**Balade (profil actuel, ServerConfig:61).** `init.client.lua` ne charge que les contrôleurs listés dans `profile.controllers` (`controller()`, ligne 49-54) : ExplorationController, CarteController, MapAnimController, LightQualityController, MovementController (ServerConfig:221-227). Le DiagnosticOverlay part toujours (`launcher.run`, ligne 99). `MapAnimController.start` met en scène le décor local. La carte passe par CarteController puis CartePage/CartePageMini. La voyage libre reste fermée (`voyageLibre = false`, ServerConfig:117 ; `CarteVoyage.permis()` renvoie faux, CarteVoyage:34-36). La carte affiche alors les points fixes de `CarteNoms.points`.

**Val d'Aube (profil val_daube).** `menu = true` ouvre MainMenu (décor MenuScene, éclairage MenuLighting, personnage MenuCharacter), puis le HUD (`controller("Hud")`, ligne 107 : en balade, Hud ne figure pas dans `profile.controllers`, sauf si `Demarrage` ajoute des dépendances, à vérifier). Hud enregistre les pages (`PageManager.register`, ligne 249) et la roue de la marque (`MarkMenu.addWheel`, ligne 340). MarkMenu ouvre la roue sur H, ou au doigt sur la marque. Le geste d'ouverture passe par InterfaceGestures (`PageManager.setGate`, ligne 358 de InterfaceGestures), qui envoie `PlayGesture` ; GestureService relaie aux joueurs proches (GestureService:43-52, « stop » toujours relayé).

**Gestes du joueur, pas à pas.** Touche H (MarkMenu:475) ou doigt sur la marque (MarkMenu:372-378) → `MarkMenu.press` → `show` ouvre la capture `menu` → `PageManager.request` → `draw` pose la roue. Un choix passe par `apply` → `hide` → `chosen.choose()` (Hud:296-298), qui appelle `PageManager.open(id)`. Une page ouverte par `PageManager` passe par le portier de InterfaceGestures.open (ligne 193) : geste, puis `reveal` (ligne 151) lance la page à l'endroit de l'objet.

**Sauvegarde.** Aucun champ de sauvegarde n'est écrit dans ce lot. KeyBindController écrit des attributs de session (`Touche_<action>`, KeyBindController:70-83) : la sauvegarde serveur n'est pas branchée (en-tête lignes 6-7). CartePage et CarteReglages écrivent des attributs de session (`CarteTourne`, `CartePortee`, CarteReglages:8, 17-31).

## 3. État de chaque système

- **Dormant, à brancher :** InterfaceGestures (drapeau `interfaceGestures` faux en balade, ServerConfig:86 ; activé seulement en val_daube, ServerConfig:252). Ce qui est écrit dans le guide est vrai : « jamais vu dans Studio ». HeldObjects en dépend.
- **Dormant, à brancher :** KeyBindController (drapeau `keyBindings` faux, ServerConfig:91 ; aucun consommateur, KeyBindController:4).
- **Écarté :** TouchController (en-tête lignes 8-11). Ne jamais le charger : il recréerait une seconde série de boutons que CombatHud gère déjà (HudLayout).
- **Doublon :** TouchController fait double emploi avec CombatHud et HudLayout. Garder CombatHud.
- **Incomplet :** voyage libre (CarteVoyage) : fermé en balade. Le protocole `VoyageLieux` et `VoyageAller` est côté client seulement dans ce lot ; le serveur n'est pas lu.
- **En ligne :** MapAnimController (balade), DiagnosticOverlay, carte et minicarte (sans voyage), Fissure, Glyphs, GlyphView, HudCurtain, LivingGold, LoadingScreen.
- **Non démarré en balade :** Hud, MarkMenu, MainMenu, MenuScene, MenuCharacter, MenuLighting (leur démarrage vient de profils qui les listent, voir ci-dessus). La roue de la marque n'existe donc pas en balade.

## 4. Pour brancher

- Drapeau `interfaceGestures` : ServerConfig:86 (faux), `val_daube` l'a déjà (ServerConfig:252). Remote `PlayGesture` : déclaré côté serveur (GestureService:69) ; le client le trouve par `ReplicatedStorage.Remotes.PlayGesture` (InterfaceGestures:58-62). Vérifier que le dossier `Remotes` existe dans la place avant de tester.
- Drapeau `keyBindings` : ServerConfig:91. Lignes d'init : init.client.lua:272-274. Pas de texte d'interface pour le remappage encore.
- Drapeau `voyageLibre` : ServerConfig:117 (balade seulement ; commentaire ServerConfig:114 : « jamais dans le jeu »). Remotes `VoyageLieux` et `VoyageAller` : non vérifiés côté serveur (hors lot).
- Attributs du joueur : `CarteTourne`, `CartePortee` (CarteReglages), `Touche_*` (KeyBindController), `ArsenalAccess` (Hud:94, InventoryDoll:371), `EnergyRatio` (HudFade:42 : uniquement côté soi).
- Objets attendus dans la place : `ReplicatedStorage.MapRelief` (StringValue JSON, LocalTerrainSampler:44). Sans lui, le relevé se fait par rayons, lent.

## 5. Pièges et bugs vus

- `MainMenu.lua:114` : `Players.LocalPlayer.CharacterAdded:Wait()` sans délai. Si le personnage n'arrive jamais, `followCamera` bloque et `enterGame` (ligne 221-254) ne rend jamais `onPlay`. Le joueur resterait sous le voile noir. Cas rare mais sans garde.
- `MainMenu.lua:135` : `tween.Completed:Wait()` sans garde. Même risque si le tween est détruit.
- `MarkMenu.lua:367` : point-virgule isolé après `parent:GetPropertyChangedSignal(...)`. Sans effet, à retirer.
- `Hud.lua:228-236` : `(Enum.KeyCode :: any)[spec.shortcut]` avec `spec.shortcut` potentiellement absent. À vérifier dans `MenuEntries.optional`.
- `InventoryDoll.lua:182` et `:371-380` : textes en dur en français (« Inventaire de », « Se donner les 108 pièces d'essai »), hors `Texte`/`Strings`. Le bouton de test n'apparaît qu'avec `ArsenalAccess`, mais il ne doit pas sortir en production sans contrôle.
- `DiagnosticOverlay.lua:47` : texte d'attente en dur. `TouchController.lua:257` : `"Attaque"` en dur (fichier écarté).
- `InventoryDoll.lua:235` : capacité du sac fixée à 200 (`#list / 200`) sans donnée de jeu.
- `KeyBindController.lua:4` : en-tête dit qu'aucun fichier ne l'utilise encore. Vrai pour ce lot.
- `CarteVoyage.lua:138-181` : si `RemoteClient.invoke` ne répond jamais, la boucle d'attente se termine après 20 s (ligne 22), mais `enVoyage` reste vrai jusqu'à la fin de `fondre` (ligne 179). Pas de bug confirmé, à surveiller.
- `MapAnimController.lua:370` : `BulkMoveTo` appelé même quand les listes sont vides. Pas d'erreur vue, à vérifier.
- `Hud.lua:353-354` : `(gui :: any).PageBackdrop` lit un enfant par son nom. Fonctionne tant que `PageManager.register` a été appelé avant (Hud:249 avant Hud:347). Piège si l'ordre change.
- `GoldWindow.lua:192` : l'avertissement « trop de fenêtres d'or » ne se déclenche qu'une fois par partie (compteur `shown` jamais remis à zéro). Conforme au commentaire, mais un seul avertissement.

## 6. Écarts avec le plan et le guide

- **Guide §2.4 et §3.2 (InterfaceGestures) :** conforme. Le guide dit « drapeau éteint en balade, jamais vu dans Studio » : confirmé (ServerConfig:86, 252).
- **Guide §4.2 (roue) :** la roue existe (Hud:280-344) mais n'est pas chargée en balade. Le guide la décrit comme acquise : c'est une progression à faire pour l'étape B.
- **Guide §4.3 (page unique `PageListeFiche`) :** fichier absent du lot 19 (pas de `src/client/ui/PageListeFiche.lua`). À créer.
- **Guide §3.1 (marque sur l'avant-bras) :** non commencé dans ce lot. `MenuScene` et `GestureData` (hors lot) sont les points d'entrée.
- **Guide §2.2 (barres vivantes) :** `BarresVivantes.lua` et `BarresVivantesController.lua` n'existent pas dans ce lot : à créer. `HudFade.lua:42` lit `EnergyRatio` (côté soi), comme le guide le dit (§2.4).
- **Guide §9 (sensations) :** `HitFeelController`, `ZoneTitle` cités dans le guide sont hors lot (non lus).
- **Plan directeur §20.5 (la marque comme menu) :** MarkMenu est la seule implémentation. Elle dépend de Hud, donc elle n'existe pas en balade.
- **Plan :** `CartePage` et `CarteVoyage` correspondent à l'option de voyage libre, qui reste fermée tant que `voyageLibre` est faux. Le guide §4.4 (« Voyage ») demande l'indice de lieu : non trouvé dans ce lot.
