# Fiche lot 21 : interface (logique pure, données de texte, outils d'audit)

Lecteur : lecteur-21. Lecture du 29 décembre 2026. Périmètre : les 36 fichiers du registre pour le lot 21 (`registre.py lot 21`). Les fichiers `src/client/ui/*` et `src/client/controllers/*` ne font pas partie de ce lot (lots voisins) ; ils ne sont cités ici que pour prouver un appel.

Profondeur : lus en entier, `shared/logic/*` (sauf npc/Gestures lu entier aussi), `tools/interface/*.luau` et `*.py` (sauf scenes.luau, hors lot). Partiels : `Strings.lua` (lu Localizer 1005-1084, compte des clés et diff FR/EN seulement, pas le contenu des 960 lignes), `StringsEn.lua` (compte et diff seulement). Non lu : `tools/interface/polices.json` (données de largeurs produites par extraire_polices.py, consommées par mise_en_page.luau:11).

## 1. Une ligne par fichier

| Fichier | Rôle réel | Appelé par / appelle |
|---|---|---|
| src/shared/data/MapLayout.lua | Relief et chemins du premier continent (massif, sommets, 4 chemins, 4 villages). En-tête l. 2 : remplacé par art/blender/world_map.py. | prepare (val_daube) |
| src/shared/data/PalettesArbres.lua | Couleurs des arbres par biome, saison, floraison (l. 17-126). En-tête l. 3 cite src/shared/logic/ColorationArbres.lua (présent sur le disque, non ouvert). | registre : « charge par aucun profil » |
| src/shared/data/Strings.lua | Table FR des textes (959 clés), Localizer l. 1013-1084. Fusionne StringsEn, MarketStringsEn, StringsExtra.fr (l. 1007). | presque toute l'interface |
| src/shared/data/StringsEn.lua | Table EN (958 entrées de clé comptées, 964 réelles après diff, voir pièges). | Strings.lua l. 7 |
| src/shared/data/StringsExtra.lua | Agrégateur des packs textes (Commun, Atelier, Monde, Interfaces, Crime, Histoire, Donjon). Cuisine absent (l. 21-27). | Strings.lua l. 9 |
| src/shared/data/textes/Carte.lua | Textes FR/EN de la carte. Lu directement par CarteTexte, pas par StringsExtra (commentaire l. 2 vrai). | src/client/ui/CarteTexte.lua l. 5 |
| src/shared/data/textes/Commun.lua | 4 mots partagés (fermer, accepter, refuser, retour). | StringsExtra l. 21 |
| src/shared/data/textes/Interfaces.lua | Textes menu en rond, gestes, phrases, combat, carte, sac. | StringsExtra l. 24 |
| src/shared/data/textes/Monde.lua | Textes du monde vivant (brume, marée, chantiers, refus, signes). Clés monde_*. | StringsExtra l. 23 |
| src/shared/logic/Accessibility.lua | Simulation daltonisme (Machado), ΔE CIE76, options validées, remappage « rebind » qui refuse les conflits (l. 213). | SettingsPage l. 87, 123 |
| src/shared/logic/GestureTimeline.lua | Gestes d'ouverture : version longue ou courte, révélation, interruption, rangement, compilation des poses, objet tenu, figure d'icône, relais. | InterfaceGestures, GestureService |
| src/shared/logic/HudLayout.lua | Table unique des positions des éléments permanents, bandeaux, styles, contraste WCAG. Test HudLayout.spec. | CombatHud, SkillBar, Minimap, GuideHud, LootToast, BossBar, ArmorSkillBar, StatusBar |
| src/shared/logic/HudVisibility.lua | Écran vide : alpha des groupes health, energy, progress, skills selon durées STAY et seuil LOW_HEALTH. | HudFade |
| src/shared/logic/KeyBindings.lua | Remappage des touches par fonctions pures, échange de touches (swap), format compact sauvegarde. | KeyBindController l. 18, 48, 125 |
| src/shared/logic/LoadingTips.lua | Choix de l'astuce d'écran de chargement sans répétition, filtre PC ou tactile. | LoadingScreen |
| src/shared/logic/Locale.lua | Choix de langue, lecture de gabarits, vérification de complétude FR/EN (missing, extra, formatMismatch). | Strings, SettingsModel |
| src/shared/logic/MapMath.lua | Conversions monde, carte, écran ; recherche du lieu sous un pixel ; ombrage ; couleurs du parchemin. | Minimap, MapRender, CartePage |
| src/shared/logic/RadialMenu.lua | Placement du menu en rond, visée souris, doigt, manette, clavier, déroulé d'ouverture et de fermeture. | MarkMenu, RadialMenuView |
| src/shared/logic/SettingsModel.lua | Modèle des réglages (accessibilité, volumes, qualité, langue), sérialisation version 1. | SettingsScreen, SettingsPage |
| src/shared/logic/TouchLayout.lua | Disposition des boutons tactiles (compute, arcs concentriques) et de la marque (mark). | TouchButtons via TouchController (voir pièges) |
| src/shared/logic/npc/Gestures.lua | Gestes de métier des PNJ au repos et regard vers le joueur. | PNJ (hors lot) |
| tools/interface/apercu_carte.luau | Exporte en JSON les objets d'une scène carte pour l'aperçu Python. | apercu_carte.py (via lune) |
| tools/interface/apercu_carte.py | Dessine une scène carte sur une capture de jeu avec Pillow. Lit art/export/carte_ui/ids.json (absent). | Usage manuel |
| tools/interface/audit.luau | Déroule les scènes sur les écrans demandés, ouvre les onglets, collecte les fautes. | controler.luau, controler_cuisine.luau |
| tools/interface/balade_carte.luau | Monde de la balade pour la carte (retouche ServerConfig et Strings, réponses serveur). | controler_carte.luau, apercu_carte.luau |
| tools/interface/controle.luau | Règles INTERFACE_MOBILE appliquées aux rectangles : débordement, texte trop petit, cibles 44 px, chevauchement, Roblox. | audit.luau |
| tools/interface/controler.luau | Point d'entrée du contrôle d'interface (taille, langue, scène). | Usage manuel |
| tools/interface/controler_carte.luau | Point d'entrée du contrôle de la carte. | Usage manuel |
| tools/interface/controler_cuisine.luau | Point d'entrée du contrôle de la cuisine, ajoute les textes Cuisine à la main (l. 9-19). | Usage manuel |
| tools/interface/extraire_polices.py | Mesure les largeurs des polices installées avec Studio, écrit polices.json. | Usage manuel |
| tools/interface/faux_roblox.luau | Faux Roblox pour Lune : instances, services, signaux, temps, modules Rojo. | tous les outils |
| tools/interface/mise_en_page.luau | Calcul des rectangles d'une interface (UDim2, listes, grilles, texte mesuré). | faux_roblox, controle |
| tools/interface/modules.luau | Liste les modules chargés par un point d'entrée client. | Usage manuel |
| tools/interface/polices.json | Largeurs de glyphes par police (non lu). | mise_en_page.luau l. 11 |
| tools/interface/scene_carte.luau | Scènes de la carte : marque, minicarte, grande carte, voyage, refus. | controler_carte, balade_carte, apercu_carte |
| tools/interface/scene_cuisine.luau | Scènes de l'écran de cuisine (foyer, table, repas, loin). | controler_cuisine |

## 2. Comment ça marche ensemble

**Texte.** Une clé passe par `Localizer.get` (Strings.lua:1052). En anglais, la table EN est consultée d'abord (1020-1031) ; sinon la table FR. Une clé absente partout renvoie la clé elle-même (1072). Les packs de StringsExtra.lua sont ajoutés à la table FR sans écraser (Strings.lua:1007-1011).

**Position.** Deux systèmes disent placer les éléments à l'écran. (a) HudLayout.lua : liste `elements` (l. 178-275), posée par `HudLayout.rect` (l. 334). (b) TouchLayout.lua : `compute` (l. 189) place les boutons de combat en arcs ; TouchController l. 138 l'appelle. TouchController.lua l. 10 écrit lui-même « fait double emploi ». Voir pièges.

**Écran vide et gestes.** HudVisibility.update (l. 97) fait monter ou descendre l'alpha de chaque groupe. HudFade lit ces alphas. GestureTimeline.choose (l. 82) décide court, long ou nul ; begin (l. 98) calcule révélation et durée ; interrupt (l. 150) gère coup, mort, mouvement.

**Remappage.** Un chemin vivant sous drapeau : KeyBindController (drapeau keyBindings) passe par KeyBindings.assign (échange de touches, l. 159). Le second, Accessibility.rebind (refus de conflit, l. 213), est appelé seulement par SettingsPage (l. 87, 123), dormant.

**Réglages.** SettingsModel.deserialize (l. 94) valide chaque champ et renvoie toujours un modèle. Les sous-modèles sont Accessibility.sanitize (l. 89), AudioMix.sanitize (hors lot) et Locale.

**Outils.** controler.luau lance audit.luau, qui ouvre chaque scène via faux_roblox (VRAIS modules de src/client, lus depuis le disque), calcule les rectangles avec mise_en_page, et applique controle.luau. Rien ne touche la place ni le serveur.

## 3. État de chaque système

| Système | État | Preuve |
|---|---|---|
| Texte FR/EN (Localizer) | EN LIGNE, avec un manque | Strings.lua:1013-1084 ; quests_none_side absent d'EN |
| Cuisine : textes | INCOMPLET | textes/Cuisine.lua existe, StringsExtra.lua l. 21-27 ne le charge pas ; controler_cuisine.luau l. 9 le dit |
| HudLayout (positions permanentes) | EN LIGNE (consommé par 8 modules) | grep HudLayout dans src/client/ui |
| HudVisibility | EN LIGNE (HudFade) | HudFade lit HudVisibility |
| TouchLayout.compute | DOUBLON, probablement dormant | TouchController.lua l. 10 ; TouchController est « personne » dans docs/analyse/SYSTEMES.csv (ligne 67), aucun require trouvé |
| KeyBindings (remappage) | EN LIGNE sous drapeau keyBindings | KeyBindController l. 18, 48, 125 |
| Accessibility.rebind et bindings | DOUBLON de KeyBindings, DORMANT (son seul appelant, SettingsPage, est « personne ») | SettingsPage.lua l. 87, 123, 312 ; docs/analyse/SYSTEMES.csv l. 161 |
| SettingsModel | EN LIGNE via SettingsScreen (module lu par Hud, ExplorationController) ; SettingsPage sert de doublon dormant | SYSTEMES.csv l. 137, 161 |
| GestureTimeline | EN LIGNE (InterfaceGestures, GestureService) | SYSTEMES.csv l. 34, 200 |
| RadialMenu | EN LIGNE (MarkMenu) | MarkMenu.lua l. 252 (press) |
| LoadingTips | EN LIGNE (LoadingScreen) | SYSTEMES.csv (LoadingScreen) |
| MapMath | EN LIGNE (carte) | Minimap, CartePage |
| Locale | EN LIGNE | Strings.lua l. 6 |
| npc/Gestures | EN LIGNE (PNJ, hors lot) | hors périmètre pour l'appelant |
| PalettesArbres | NON PROUVÉ | registre dit « charge par aucun profil » ; ColorationArbres.lua présent sur le disque, non ouvert |
| MapLayout | DÉPASSÉ | en-tête l. 2 : remplacé par art/blender/world_map.py |
| Outils tools/interface | PRÊT, outils manuels | aucun appel depuis src |
| apercu_carte.py : images | INCOMPLET | ids.json et vue_de_haut.py absents du dépôt |

## 4. Pour brancher

- Cuisine : ajouter `Cuisine` à la liste `packs` de StringsExtra.lua (l. 20-28), avec `optional` ou `require`. Ensuite retirer le bricolage de controler_cuisine.luau l. 9-19.
- Drapeau `keyBindings` : décider lequel des deux remappages reste (voir pièges), puis supprimer l'autre dans SettingsPage.
- Attributs lus : Acces_<option> (Accessibility.lua l. 22), Touche_<action> (KeyBindController), attributs de bandeau BossBarVisible, LootVisible, WorldEventVisible, TutorialHintVisible (HudLayout.lua l. 283-284), MenuDrawerOpen (HudLayout.lua l. 309).
- Sauvegarde : SettingsModel.serialize (version 1) ; KeyBindings.serialize (format clé=valeur ; l. 270).
- Objets attendus dans la place : aucun pour cette logique pure. Les écrans lisent HudLayout.get(id) (l. 316) ; tout id inconnu fait un assert.

## 5. Pièges et bugs vus

1. **Remappage en double.** KeyBindings.assign (KeyBindings.lua l. 159, avec échange) est branché par KeyBindController l. 125. Accessibility.rebind (Accessibility.lua l. 213, sans échange) n'a qu'un appelant, SettingsPage l. 123, qui est « personne » dans SYSTEMES.csv l. 161. Deux règles de conflit écrites, une seule vivante. Garder KeyBindings, supprimer ou fusionner le second après vérification.
2. **Deux sources de disposition.** HudLayout.lua l. 2-4 affirme « UNE seule source des positions », mais TouchLayout.lua l. 189-258 et l. 262 placent aussi les boutons de combat et la marque. JUMP_RESERVE est écrit deux fois : TouchLayout.lua l. 41 et HudLayout.lua l. 152, mêmes 130.
3. **Cuisine sans textes en jeu.** StringsExtra.lua l. 20-28 ne liste pas Cuisine. Localizer.get renvoie la clé brute (Strings.lua l. 1072). À vérifier en jeu avant de corriger.
4. **Anglais incomplet.** quests_none_side est en FR (Strings.lua) et absent d'EN (StringsEn.lua). Localizer.englishTemplate (l. 1023-1031) tombe alors sur le texte français : une phrase française en mode anglais. Comptes : FR 965, EN 964.
5. **Formatage FR non protégé.** Localizer.get l. 1077 : string.format sans pcall. EN l. 1062 est protégé. Un appel avec un mauvais argument fait planter l'affichage français. Locale.lua l. 17-21 signale le « % » de forge_failure_lose : Strings.lua l. 459 et StringsEn.lua l. 458 contiennent « 40 % » ; l'exception reste en place.
6. **Bug de contrôle : clip ignoré.** tools/interface/mise_en_page.luau l. 497-499 : les deux branches du ternaire donnent la même valeur. ClipToDeviceSafeArea n'est jamais pris en compte, donc controle.luau ne voit pas les débordements hors encoche.
7. **Risque d'erreur d'exécution.** GestureTimeline.lua l. 236 : `kept[#kept].t` sans garde si aucune pose n'est avant `from`. Probable seulement avec une animation vide ou un `from` négatif ; non provoqué ici.
8. **Images de l'aperçu carte.** apercu_carte.py l. 35 lit art/export/carte_ui/ids.json (absent) ; fichiers() renvoie alors {} (l. 32-33) et l'aperçu est dessiné sans image, sans avertissement. Le producteur vue_de_haut.py (cité l. 30) est absent.
9. **Textes carte en double.** Carte.lua l. 5 (titre « Carte ») et Interfaces.lua l. 50 (« Carte du Valdrenne »). Aucun lecteur des clés interfaces_carte_* trouvé dans ce lot : à vérifier.
10. **Paramètre qui ne sert plus.** Faux.TOPBAR_LEFT (faux_roblox.luau l. 13) est recopié dans les calculs de zone ; à garder synchrone avec HudLayout.TOP_BAR (l. 52).
11. **Menu : limite non appliquée.** RadialMenu.MAX_ITEMS = 16 (l. 45), alors que le guide demande 8 entrées au plus (GUIDE §4.2). Le code ne refuse pas 9 entrées.
12. **Test de cuisine non branché.** scene_cuisine.luau l. 1-4 demande d'ajouter son require à scenes.luau, puis controler.luau ne le charge pas : seul controler_cuisine lance les scènes cuisine.

## 6. Écarts avec le plan et le guide

- GUIDE §2.4 et §2.2 prévoient src/shared/logic/BarresVivantes.lua, src/client/controllers/BarresVivantesController.lua : absents du dépôt (vérifié). Normal, c'est une proposition.
- GUIDE §3.2 prévoit src/client/controllers/CameraGeste.lua : absent (vérifié). Normal, proposé.
- GUIDE §4.3 prévoit src/client/ui/PageListeFiche.lua : absent (vérifié). Normal, proposé.
- GUIDE §4.2 : huit entrées de roue au plus. RadialMenu.MAX_ITEMS = 16 : écart (pièges 11).
- GUIDE §2.2 : « HudVisibility.lua sait déjà quand montrer la vie : réutiliser ses durées ». Vrai : HudVisibility.STAY (l. 34), LOW_HEALTH (l. 36).
- GUIDE §3.2 : « GestureTimeline gère déjà la version courte ». Vrai : choose l. 86 et begin l. 105.
- GUIDE §4.3 : « Palette ivoire et or mat ». Le code de HudLayout.style (l. 394-417) utilise une palette nuit (28,23,19 ; texte 251,247,238). Conforme à la nuit, pas au plan ivoire : à vérifier avec le plan §20.2.
- GUIDE §5.3 : fichiers de niveaux non lus ici (hors lot).

## 7. Non lu ou partiel

- tools/interface/polices.json : non lu.
- src/shared/data/Strings.lua (sauf Localizer) et StringsEn.lua : non lus ligne à ligne, seulement compte et diff de clés.
- Hors lot, cités sans être ouverts : tools/interface/scenes.luau, src/shared/data/AudioMix (AudioMix.lua), src/shared/data/AccessibilityData.lua, src/shared/logic/ColorationArbres.lua, src/shared/data/textes/Cuisine.lua, src/shared/data/textes/Atelier.lua, src/client/ui/SettingsPage.lua, src/client/controllers/TouchController.lua, src/client/controllers/KeyBindController.lua (seulement ses requires et lignes 48, 125).
