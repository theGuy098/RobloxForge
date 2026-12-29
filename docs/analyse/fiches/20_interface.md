# Lot 20 : interface (fiche de lecture)

Lot lu par `lecteur-20`. Registre : `docs/analyse/REGISTRE.csv` lignes 527 à 551 (25 fichiers). Tous lus en entier. `registre.py` n'a pas pu tourner (git introuvable dans le PATH de ce shell), donc la liste vient du registre CSV directement.

## 1. Une ligne par fichier

Préfixe commun : `src/client/ui/` sauf mention. État : voir §3.

| Fichier | Ce qu'il fait vraiment | Appelé par | Appelle |
|---|---|---|---|
| `MenuView.lua` | Écran titre : titre, Jouer, Personnalisation (inactif), Options (volumes, qualité, secousse), Crédits. Réglages écrits en attributs du joueur (`VolumeMusique`, `VolumeEffets`, `QualiteEffets`, `VfxShake`). | écran d'accueil (`prepare`) | `Theme`, `SafeInsets` |
| `Minimap.lua` | Minimap ronde et grande carte. Profil `oldWorld` : dessine l'ancien monde. Sinon délègue à `CarteController` et `CartePage`. Téléportation par clic (remote `MapTeleport`). | `ExplorationController`, HUD | `MapRender`, `LocalTerrainSampler`, `QuestMarker`, `PageManager`, `RemoteClient` |
| `Morph.lua` | Panneau qui grandit depuis la place de l'objet tenu. | `PageManager`, `Minimap` | `GestureTimeline.cover` |
| `PageManager.lua` | Pages plein écran partagées : une à la fois, ouverture avec portier optionnel (`setGate`), capture d'écran pour menu rond et carte, animation parchemin. | toutes les pages, `Minimap`, `SettingsScreen`, `StatusBar` | `PressFeedback`, `Theme`, `GestureTimeline`, `Strings` |
| `Palette.lua` | Triplets RVB de toute l'interface, paires de contraste testées (`MIN_CONTRAST` 4.5). Données pures. | `Theme` | aucun |
| `PressFeedback.lua` | Retour au toucher sur bouton : assombrissement, léger recul selon la taille, annulation au glissement. | `PageManager`, boutons | `Theme` |
| `RadialMenuView.lua` | Affichage du menu en rond (disques, pictogrammes, fêlure d'or qui court jusqu'à l'entrée visée). | menu en rond (`MarkMenu`) | `RadialMenu`, `Fissure`, `Glyphs`, `GlyphView`, `LivingGold` |
| `SettingsScreen.lua` | Panneau réglages, ScreenGui propre : accessibilité, volumes (6 groupes), qualité, langue. Passe par `SettingsModel` et les contrôleurs. Aucune écriture serveur. | `SettingsScreen.toggle()` (point d'entrée non trouvé dans ce lot) | `SettingsModel`, `AudioMixController`, `LanguageController`, `QualityController` |
| `StatusBar.lua` | Barre d'état en bas : niveau, classe, écus, XP, vie, énergie. Publie via `Heartbeat`. | `ExplorationController`, HUD | `State`, `HudFade`, `HudCurtain`, `HudLayout` |
| `Texte.lua` | Lecture des textes d'interface : `Strings` si la clé existe, sinon table `textes.Interfaces`. | cartes, `Minimap`, `ZoneTitle` | `Strings`, `textes/Interfaces` |
| `Theme.lua` | Couleurs, polices, boutons, cadres, listes, barres. Source unique : `Palette`. | toutes les interfaces | `Palette` |
| `TouchButtons.lua` | Boutons de combat tactiles (ScreenGui `TouchControls`). Ne déclenche rien : remonte les appuis à `TouchController`. | `TouchController` | `Theme` |
| `TouchMode.lua` | Détection tactile unique (`PreferredInput`), placement et taille d'après `HudLayout`, retour d'appui. | toutes les interfaces | `HudLayout`, `TouchLayout` |
| `WorldMode.lua` | Continent ou monde local, d'après l'attribut `Continent` de `Workspace.World`. | `Minimap`, `ZoneTitle` | `WorldPlaces` |
| `ZoneTitle.lua` | Nom du lieu sous la minimap et bandeau d'arrivée (ville, zone de chasse). | HUD | `Spawning`, `ContinentData`, `WorldPlaces`, `Bestiary` |
| `pages/CharacterPage.lua` | Page Statistiques : XP, points, jauges, saisie et bouton « Attribuer », bouton « Réattribuer tout ». | `PageManager` (id `character`) | remotes `AllocatePoint`, `RespecAll` |
| `pages/InventoryPage.lua` | Page Inventaire : poupée d'équipement, consommables, matériaux, livres (classes). | `PageManager` | `InventoryDoll`, `ItemDetail`, `ItemIcon`, remotes `UseConsumable`, `UseBook` |
| `pages/SettingsPage.lua` | Page Réglages dans `PageManager` (id `settings`) : volumes, accessibilité, touches clavier. Écrit en attributs `Acces_*` et `Touche_*`. | `PageManager` | `Accessibility`, `AccessibilityData`, `AudioMixController` |
| `pages/TestPage.lua` | Page de test Studio : variables du joueur, livres, finitions, cinématique, aperçu VFX. | `PageManager` | remotes `Debug*`, `SetFinisher`, `FinisherPlayer`, `VfxPreview`, `Cinematic` |
| `pages/WorkshopPage.lua` | Page Atelier : compétences de métier, recettes, consommables. | `PageManager` (`workshop`) | remotes `CraftRecipe`, `UseConsumable` |
| `src/server/services/MapTeleportService.lua` | Serveur : reçoit l'identifiant d'un lieu, revérifie le lieu, le personnage et le sol, puis déplace. Journal d'audit. | `RemoteService` (`MapTeleport`) | `SafeTeleport`, `AntiCheatService`, `AuditLog`, `WorldPlaces` |
| `src/shared/data/AccessibilityData.lua` | Modes daltoniens, matrices, palettes de remplacement, tailles de texte, valeurs et touches par défaut (16 actions). | `Accessibility` (logique), `SettingsPage`, `SettingsScreen` | aucun |
| `src/shared/data/GestureData.lua` | Gestes d'ouverture (menu, carte, sac, journal, personnage, grimoire, forge, étal, contrat) et objets tenus. Table `byPage` (page vers geste). | `GestureTimeline`, `InterfaceGestures` | aucun |
| `src/shared/data/KeyBindingData.lua` | Remappage : 23 actions (menus, combat, compétences, montures), touches fixes, touches interdites. | logique `KeyBindings` | aucun |
| `src/shared/data/LoadingTips.lua` | 36 astuces de chargement, par plateforme. | `LoadingTips` (logique) | aucun |

## 2. Comment ça marche ensemble

- **Geste → page.** Le joueur touche une entrée de la roue. `PageManager.open(id)` appelle `PageManager.request`, qui passe par le portier s'il existe (`setGate`). Le portier joue le geste `GestureData.forPage(id)`, puis appelle `proceed(origin)`. `show` ouvre la page avec `Morph`-like (`animateWindow` + `placeOver`) depuis `origin`. Sans portier, la page s'ouvre tout de suite (`PageManager.lua:505-517`).
- **Page → contenu.** `PageManager.register` crée la fenêtre et `build(content)`. `refresh()` détruit et reconstruit le contenu à chaque changement d'état (`PageManager.lua:463-479`). Les pages lisent `State` (`controllers/State`) et appellent `RemoteClient.invoke` (le serveur décide).
- **Réglages.** Deux chemins : `SettingsScreen` (modèle `SettingsModel`, panneau propre) et `SettingsPage` (page du gestionnaire). Les deux écrivent des attributs du joueur (`Acces_*`, `QualiteChoix`, `Language`). Aucun n'envoie au serveur.
- **Minimap.** `Minimap.start()` choisit entre l'ancien monde (dessiné ici) et le continent (`CarteController` et `CartePage`, hors lot). La grande carte s'ouvre par `PageManager.request(MAP)`. Une téléportation fait `RemoteClient.invoke("MapTeleport", id)` ; le serveur répond `{ok, message}` (`Minimap.lua:1013`, `MapTeleportService.lua:58-94`).
- **Tactile.** `TouchMode.isTouch()` décide partout. Les positions viennent de `HudLayout` (une seule source). `PageManager.touch` règle la taille des pages (plein écran).
- **Sauvegarde.** Aucun champ de sauvegarde n'est écrit par ce lot. Les réglages restent en attributs de session (`SettingsScreen.lua:10`).

## 3. État de chaque système

- `EN LIGNE` : `Palette`, `Theme`, `TouchMode`, `TouchButtons` (appelé par `TouchController`, hors lot), `PressFeedback`, `Morph`, `Texte`, `WorldMode`, `PageManager` (utilisé par toutes les pages), `StatusBar` (si `HudCurtain`/`HudFade` sont chargés), `MapTeleportService` (remote `MapTeleport` enregistré à `MapTeleportService.lua:98`), `GestureData` (lu par `GestureTimeline`).
- `PRÊT À BRANCHER` : `RadialMenuView` (le menu en rond est écrit ; l'appelant `MarkMenu` est hors lot), `ZoneTitle` (lancé par le HUD si l'appelant existe), `Minimap` (la voie continent dépend de `CarteController`).
- `INCOMPLET` :
  - `SettingsScreen` : pas d'écriture serveur (`SettingsScreen.lua:10`) ; point d'entrée non trouvé dans ce lot.
  - `WorkshopPage` : si `State.crafting` est nul, la page reste vide (`WorkshopPage.lua:76-80`), sans carte d'état.
  - `KeyBindingData` : 23 actions, mais la page Réglages n'en remappe que 16 (`AccessibilityData.lua:112-129`). Les actions de combat (`combatSkill1` à `combatDodge`) et montures ne sont pas remappables depuis l'interface.
  - `MenuView` : bouton « Personnalisation » inactif, « bientôt » (`MenuView.lua:312-325`).
  - `TestPage` : ouvre la page `arsenal` (`TestPage.lua:284`). Son id n'est pas dans ce lot.
- `DOUBLON` :
  - **Réglages** : `SettingsScreen.lua` et `pages/SettingsPage.lua` font le même travail (volumes, accessibilité, qualité ou touches) avec deux modèles différents (`SettingsModel` contre attributs `Acces_*`). Les deux s'inscrivent dans `PageManager` ou gèrent leur propre `CAPTURE` (`SettingsScreen.lua:33`, `SettingsPage.lua:22`). À trancher : garder un seul.
  - **Touches** : `AccessibilityData.defaultBindings` (16 actions, `AccessibilityData.lua:151-168`) et `KeyBindingData.actions` (23 actions, `KeyBindingData.lua:22`) décrivent les mêmes touches. Le commentaire de `KeyBindingData.lua:20-21` dit que `SettingsPage` doit s'appuyer sur `KeyBindingData`, ce qui n'est pas fait.
  - **Volumes** : `SettingsScreen` (6 groupes, `VOLUME_KEYS`) et `SettingsPage` (6 groupes, `VOLUME_LABELS`) ont chacun leur table.
- `DÉPASSÉ` : `CharacterPage.lua` (répartition des points à la main, `AllocatePoint`, `RespecAll`). Le guide §5 demande de les retirer. `LoadingTips.lua:15,19,23` parle encore de 3 points à répartir et d'une réattribution payante.

## 4. Pour brancher

- Drapeau et profil : `Minimap.lua:314` lit `ServerConfig.profiles[...].oldWorld` ; `TouchMode` et `WorldMode` ne lisent pas de drapeau.
- Lignes d'init : `StatusBar.start()` (`StatusBar.lua:64`), `ZoneTitle.start()` (`ZoneTitle.lua:67`), `Minimap.start()` (`Minimap.lua:312`), `TouchButtons.create(parent, onInput)` (`TouchButtons.lua:151`), `PageManager.register(gui, id, titleKey, build)` (`PageManager.lua:274`).
- Remotes : `MapTeleport` (serveur, `MapTeleportService.lua:98`). Côté client : `AllocatePoint`, `RespecAll`, `UseConsumable`, `UseBook`, `CraftRecipe`, `SetFinisher`, `Debug*`, `MapTeleport`.
- Attributs du joueur lus : `VolumeMusique`, `VolumeEffets`, `QualiteEffets`, `VfxShake`, `QualiteChoix`, `Language`, `Acces_*`, `Touche_*`, `EnergyRatio` (`StatusBar.lua:139`, publié par `SkillBar` hors lot), `DRAWER_ATTRIBUTE`.
- Textes : `Strings` (clés `ui_*`, `hud_*`, `stats_*`, `workshop_*`, `test_*`, `map_*`) et `textes/Interfaces` via `Texte.get`. Les clés `interfaces_carte_*` viennent de `textes/Interfaces` (hors lot).
- Objets attendus dans la place : `Workspace.World` (attribut `Continent`), `HumanoidRootPart`, un `Humanoid` pour la vie (`StatusBar.lua:133-137`).
- Champ de sauvegarde : aucun dans ce lot.

## 5. Pièges et bugs vus

Tous les numéros de ligne ont été relus dans les fichiers de ce lot.

- `ZoneTitle.lua:50` : `"Village {index}"`, `:62` (`"Niveaux …"`), `:64` (`"Haute mer"`, `"Terres inconnues"`) : textes français en dur, hors `Strings`. Les autres textes du même fichier passent par `Strings`/`Texte`.
- `ZoneTitle.lua:83` : `UDim2.new(1, -14, 0, 250)` en dur pour le bureau ; le tactile remplace par `HudLayout` (`:86`). Pas de bug, mais position à surveiller.
- `TouchButtons.lua:44-52` : libellés des boutons en français en dur (`"Attaque"`, `"Esquive"`, `"Ultime"`…). Pas de passage par `Strings`.
- `SettingsPage.lua:24-27,58-59,119,129,257-313` : titres, volumes, « Oui/Non », messages en français en dur. Le fichier l'annonce (`:6-7`), mais ça contredit `Strings`.
- `SettingsPage.lua:313` : « Touches rétablies. » en dur ; l'appel `Accessibility.defaultBindings()` (`:312`) est correct : la fonction existe dans `src/shared/logic/Accessibility.lua:205` et lit la table `AccessibilityData.lua:151` (vérifié par le pilote).
- `SettingsScreen.lua:173` et `PageManager.lua:332` : bouton de fermeture en dur `"X"`. Le commentaire `Minimap.lua:630` dit que « ✕ » n'existe pas dans la police, donc `X` est voulu, mais ça reste un libellé en dur.
- `StatusBar.lua:113` : `PageManager.current() == "menu"`. L'id `"menu"` doit exister côté menu en rond (`MarkMenu`, hors lot). Non vérifié.
- `WorkshopPage.lua:76-80` : si `State.crafting` est nul, `build` sort sans afficher d'état (les autres pages affichent `stateCard`).
- `CharacterPage.lua:198-213` : bouton « Réattribuer tout » (`RespecAll`) active le retour de coût. Le guide §5.3 demande de retirer ce mécanisme.
- `TestPage.lua:216-217` : `DebugGrantMaterials` appelé sans lire le résultat. `TestPage.lua:146` : `if not ok or not result.ok` ; si `ok` est vrai et `result` nul, ça plante. Pas de garde côté client : la garde doit être côté serveur (hors lot).
- `TestPage.lua:33-38` : `say()` ne rafraîchit que si `setRefresh` a été appelé. Aucun appel visible dans ce lot.
- `TestPage.lua:284` : `PageManager.open("arsenal")` : id non vérifié.
- `MapTeleportService.lua:58-94` : téléportation **gratuite**, sans coût ni monture. Le guide §4.4 et le plan §16.1 disent « payant ou à monture ». Écart à trancher.
- `MapTeleportService.lua:75` : `AntiCheatService.grantGrace(player, 3)` accorde une grâce à chaque appel, sans limite de fréquence visible dans ce fichier.
- `Minimap.lua:310` : `Minimap.open` remplacé à `:317` et `:1001` ; `Minimap.open = function() end` est un stub de sûreté. Pas de bug.
- `Theme.lua:180` : `TextSize = math.max(size, 15)` force 15 px minimum pour tout `Theme.label`. `StatusBar.lua:54` prévoit `9` px pour les barres fines (label masqué, donc sans effet). Mais des textes 12 px ou 13 px des pages sont relevés à 15.
- `KeyBindingData.lua:124` et `:116` : `F` (forge) et `F` (combat, `combatSkill2`) ; `M` (marché) et `M` (monture, `mountSummon` ligne 215) ; `G` (`combatUltimate` ligne 132) et `G` (`mountGlider` ligne 223). Mêmes touches, contextes différents : le commentaire `:9` le reconnaît pour `F` seulement.
- `LoadingTips.lua:174` : « la touche F ouvre la forge » est juste, mais la même touche sert à `combatSkill2`. À vérifier si la remap la change.
- `GestureData.lua:65-120` : le geste `map` tire le rouleau de la hanche (`R`, `:80`). Le guide §3.3 le veut dans le sac, avec un sac visible. Écart de design, pas un bug.
- `GestureData.lua:1061-1078` : `byPage` n'a ni `settings`, ni `test`, ni `arsenal`. Le commentaire `:1061` dit qu'une page absente s'ouvre sans geste. Cohérent.
- `Palette.lua:233-236` : `night.ink` sur les jauges. La paire est dans `Palette.pairs`. Contrastes non recalculés (`tests/Palette.spec.lua` hors lot).
- `AccessibilityData.lua:43-44` : le commentaire dit que `none` reprend les couleurs de `Theme.lua`. Les valeurs `rarity.commun` (`:48`) ne correspondent pas à `Palette.rarity.commun` (`Palette.lua:63`, `day` : 98,98,98). Divergence entre deux sources de couleur à vérifier.
- `MenuView.lua:376` : arrondi au 5 % ; `SettingsScreen.lua:246` et `SettingsPage.lua:163` : même arrondi, trois fois la même formule.
- `PressFeedback.lua:27` : `canAnimate` par défaut à `true`. `PageManager.lua:148` le remplace. Dans l'ordre de chargement, un bouton créé avant `PageManager` garde le défaut.

## 6. Écarts avec le plan et avec `GUIDE_INTERFACES_ET_JEU.md`

- **Stats (guide §5, plan)** : `CharacterPage.lua` répartit les points à la main (`AllocatePoint`, `RespecAll`, `:26, :204`). Le guide demande des stats automatiques et un point de compétence par niveau. Écart réel, à faire en même temps que `ProgressionData`.
- **Barres vivantes (guide §2)** : rien dans ce lot ne les dessine. `StatusBar.lua` ne montre que la vie et l'énergie du joueur, en bas. Le guide propose `BarresVivantes.lua`, absent.
- **Marque et roue (guide §3, §4.2)** : `RadialMenuView.lua` dessine la roue, mais les entrées (`MarkMenu`) sont hors lot. Pas de `CameraGeste.lua`. Le geste `menu` (`GestureData.lua:35`) n'est pas orienté vers l'avant-bras (guide §3.1 : proposition).
- **Page unique (guide §4.3)** : `PageListeFiche.lua` n'existe pas dans ce lot. Chaque page refait sa propre liste et sa fiche.
- **Onglet de lieu (guide §4.2)** : pas de neuvième entrée dans ce lot.
- **Compétences, Journal, Voyage, Compagnons (guide §4.4)** : pages absentes du lot 20 ou hors `pages/`. Non lues ici.
- **Voyage payant (guide §4.4, plan §16.1)** : `MapTeleportService` est gratuit (voir §5).
- **Sensations (guide §9)** : `HitFeelController`, `ZoneTitle` et la boussole existent ; le bandeau est là (`ZoneTitle.lua:112-150`). Pas de notes de musique par lieu.
- **Accessibilité** : les modes daltoniens, la taille du texte et le mouvement réduit sont en place (`AccessibilityData.lua`, `SettingsScreen.lua:227-241`). Le guide ne demande rien de plus.

## 7. Fichiers non lus ou hors lot cités

Tous les 25 fichiers du lot ont été lus en entier. Fichiers cités mais hors lot, non lus : `CartePage`, `CarteController`, `MarkMenu`, `RadialMenu`, `MenuEntries`, `State`, `RemoteClient`, `Accessibility` (logique), `SettingsModel`, `HudLayout`, `HudFade`, `HudCurtain`, `TouchLayout`, `GestureTimeline`, `PressFeedback` (fait partie du lot), `Strings`, `textes/Interfaces`, `InventoryDoll`, `ItemDetail`, `ItemIcon`, `VfxPreview`, `Cinematic`, `FinisherPlayer`, `ServerConfig`, `SafeTeleport`, `AntiCheatService`, `AuditLog`, `WorldPlaces`, `Spawning`, `Bestiary`, `ContinentData`, `NpcData`, `ProgressionData`, `SkillData`, `ClassData`, `FinisherData`.
