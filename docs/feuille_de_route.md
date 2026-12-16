# Orrevane : tout ce qui reste à faire (10/12/2026)

Document destiné à une session Claude Code qui reprend le projet. Répondre en français. L'utilisateur est débutant, dicte souvent ses messages.

## 0. À lire avant de toucher à quoi que ce soit

- **Jeu** : RPG Roblox premium 16+, PC + mobile, mécaniques inspirées d'Overgeared, monde original **Orrevane** (aucun nom d'Overgeared). Style anime paisible, esprit Sword Art Online.
- **Dépôt** : `C:\Users\Utilisateur\Documents\RobloxForge`, branche `phase-0/setup`, **rien n'est commité**.
- **Place en ligne** (privée) : universe `10783870364`, place `137621574860810`. L'ancien fichier `Orrevane.rbxl` a été mis à la corbeille.
- ⚠️ **Studio est en avance sur le dépôt.** L'Assistant Roblox et un agent Haiku ont modifié les scripts directement dans Studio. **Ne pas lancer ni connecter Rojo** avant d'avoir recopié ces scripts dans `src/` : Rojo effacerait leur travail.
- Journal des changements faits dans Studio : `ServerStorage.AssistantWork.Journal`.
- Documents de référence : `docs/bible_monde.md`, `design_systemes.md`, `economie.md`, `direction_artistique.md`, `art_pipeline.md`, `journal.md`, `point_assistant_roblox.md` (prompts détaillés pour la map et les interfaces).
- Vérifications (Bash) :
  `export PATH="$PATH:/c/Users/Utilisateur/.rokit/bin"; stylua src tests; selene src tests; rojo sourcemap default.project.json -o sourcemap.json; luau-lsp analyze --definitions=tools/luau/globalTypes.d.luau --sourcemap=sourcemap.json --base-luaurc=.luaurc src; lune run tools/lune/run_tests` (384 tests passaient avant les changements dans Studio).
- Performance de référence : 50 fps à Brèchemoulin sur un PC lent sans carte graphique. Ne pas descendre sous 40.

## État actuel

**Combat, animations et effets (13/12)** : refaits selon `docs/animations/systeme_animations_combat.md` (voir `docs/journal.md`). Code dans `src/` (`shared/data/combat`, `shared/logic/combat`, `client/controllers/combat`, `CombatActionService`), synchronisé par Rojo (`sync.project.json`). Touches PC : clic (combo), R et F (capacités), G (ultime), A en AZERTY (esquive), V (garde, roulade ou barrière), B (arsenal des 324 armes, réservé au créateur). Les retours de combat de l'étape 2 ci-dessous (cône devant, bouton mobile, dash) sont à re-tester sur ce nouveau système.
**Reste à faire sur le combat** : tester sur téléphone et à plusieurs ; valider les timings ; pièces mobiles des armes, textures d'effets et sons dédiés (questions 33 à 39) ; comparer aux vidéos de référence.

**En place** : menu d'arrivée, continent de 60 km, montagnes et 4 villages perchés, Brèchemoulin avec modèles 3D et boutiques, 762 PNJ et quêtes secondaires, monstres avec IA, progression, 136 compétences, classes, forge, artisanat, marché (partiel), VFX, 8 finitions, sons.

**Fait par l'Assistant Roblox** : lumière anime, reflets eau / vitres / métaux (+ `LightQualityController`), herbe stylisée via slots de matériau du terrain (nouveau `Shared.data.TerrainStyle`, `TerrainService` modifié).

**Fait par un agent Haiku** (enregistré dans Studio, version 19) : mouse lock avec viseur et contrôles mobiles (voir le journal). Testé selon l'agent : verrouillage, déverrouillage à l'ouverture de l'inventaire et pendant la cinématique. **Jamais testé** : toute la disposition tactile et la touche LeftAlt.

---

# Ordre de travail

Faire les étapes dans l'ordre. Faire valider chaque étape par l'utilisateur, avec une capture.

## Retours du test mobile (11/12/2026), à intégrer dans les étapes ci-dessous

Référence visuelle : capture fournie par l'utilisateur, une boîte de dialogue en parchemin clair, avec un onglet brun en haut à gauche qui porte le nom du PNJ (« Gelatin »), texte en police Fondamento, bordure brune. La bordure actuelle est trop plate : elle doit être en cuir et légèrement travaillée, sans excès. Le parchemin reste léger.

**Déplacement et combat**
- Sprint et dash dès le début : dash avec cooldown de 0,7 s (valeur à ajuster selon l'usage). Le sprint est la vitesse de base élevée, le dash une impulsion courte. → Étape 2.
- Auto-attaque : la zone doit être un **cône devant le joueur**, pas un cercle autour. Il faut se tourner vers la cible. → Étape 2 (bug).
- Bouton d'attaque mobile : trop grand et rouge. Le remplacer par un petit bouton discret, placé à la manière d'Albion Online. → Étape 2.
- Bouton de touche clavier « I » (inventaire) qui ne répond pas sur PC. → Étape 2 (bug).

**Monstres**
- Tous les monstres sont des slimes et ont la même attaque (zone rouge autour d'eux).
- ✅ (2026-12-13) **Modèles 3D réels branchés** : 66 espèces (`ReplicatedStorage.MonsterVisuals`), chacune suivant son `Part` serveur. Animations procédurales : marche, course, préparation, attaques 1 à 3 (`ModelPoses`, `controllers.MonsterVisuals`). Vérifié en Play : 28 monstres des camps et 27 monstres sauvages du continent, chacun posé à moins de 0,4 stud de son `Part` et de son espèce. Flash de dégâts reporté sur le visuel (`Highlight`). Mort : le visuel est retiré (28 → 27 après un gélatin tué). Non vérifié à l'œil (pas de capture de monstre).
- Compétences communes pour les premières zones : frappe au sol (zone rouge circulaire autour du monstre), charge (rectangle rouge devant), attaque en cône devant. Les compétences plus techniques viendront plus tard. → Étape 6 (la modélisation passe avant, en étape 5).
- Temps de réapparition des monstres : à augmenter fortement. → Étape 6.
- Boss de zone : beaucoup trop forts (un boss niveau 50 a 26 000 PV, impossible à tuer au niveau 10). Revoir les buffs de boss et la règle « 20 niveaux au-dessus ». → Étape 6 (équilibrage, priorité haute).

**Progression**
- Les premiers niveaux sont trop durs. Les points de stats ont un effet trop faible : +4 dégâts entre 10 et 20 en attaque. Courbe demandée : **gain très fort au début, qui baisse un peu puis se stabilise**, de sorte que chaque point apporte le même gain **en pourcentage** que le précédent. → Étape 6 (équilibrage, priorité haute).

**Voyage et économie**
- Voyage gratuit (ou quasi) vers les premiers relais et la première ville depuis le départ.
- Prix du voyage selon le poids de l'inventaire de stockage uniquement. Ce qui est **équipé ne compte pas**. → Étape 7.
- **Banque propre à chaque ville** : ce qu'on dépose dans une ville n'apparaît pas dans les autres. → Étape 7.
- Un passeur dans la ville de départ permet d'aller à la deuxième ville directement. Les villes lointaines ne sont pas forcément débloquées au départ. La taille de la carte doit servir à avoir de grandes zones de farm, pas à ralentir le voyage. → Étape 7.

**Inventaire et interfaces**
- Nouvel inventaire inspiré d'Albion Online, en 4 zones : **équipé** (casque, plastron, jambières, arme principale, arme secondaire ; capes et sacs à dos plus tard), **consommables** (nourriture, potions), **stockage** (compte pour le voyage), et plus tard, capes et sacs. → Étape 3.
- Interface des stats : remplace la page « Personnage » actuelle. Page plein écran ou panneau qui s'ouvre à droite, à la manière d'Albion. → Étape 3.
- HUD : barre de nom, argent et XP sur un fond **invisible et opaque**, seules les valeurs sont écrites, en bas à gauche. Barre de vie personnalisée et stylée. → Étape 3.
- Boutons de menu (inventaire, personnage, classes, etc.) : rangés à droite derrière une **petite flèche**. Un clic ouvre un panneau transparent d'où les boutons glissent depuis le bord droit ; un nouveau clic le referme. → Étape 3.
- Boîtes de dialogue (PNJ, quêtes, discussions) : **même style** que le premier dialogue du slime. Quand il y a plusieurs réponses, page 1 = le texte du PNJ, page 2 = les boutons de réponse, sans défilement. Boutons dans le même thème. → Étape 3 (priorité haute).
- Toutes les interfaces suivent le thème parchemin / cuir. → Étape 3.

**Marchands, classes, bibliothécaire**
- Le premier marchand est différent des autres (c'est un reste de test). **Tous les marchands doivent être identiques** et fonctionner de la même façon. Le bibliothécaire aussi ne répond pas au clic. → Étape 7 (priorité haute).
- Les marchands des villes ouvrent la page Atelier sans permettre d'acheter ; l'Atelier, lui, permet d'acheter. Clarifier : un marchand ouvre son propre commerce. → Étape 7.
- Achat de classe sur mobile : clic sans effet alors que les 300 écus sont là. → Étape 7 (bug, priorité haute).

**Marché (refonte)**
- Retirer les boutons « Marché », « Atelier » et « Forge » du menu bas : ces lieux s'ouvrent depuis le bâtiment lui-même.
- Dans **chaque grande ville** (pas les relais), un bâtiment de marché reconnaissable, identique partout. Un clic ouvre une interface en parchemin à onglets :
  1. **Ordres de vente** (les plus récents en premier) ;
  2. **Ordres d'achat** ;
  3. **Vendre** : ce qui est dans l'inventaire, vendable aux joueurs.
- Barre de recherche en haut. Bouton de filtres à menu déroulant imbriqué : Équipement > Armes > Épée > (types) ; Consommables ; Livres ; Matériaux. Filtres supplémentaires : niveau, rareté.
- Tri : prix croissant (par défaut), prix décroissant, plus récent. → Étape 8 (marché entre joueurs), mais la refonte de l'interface passe avant l'étape 8 car elle est déjà visible. Placer la version « onglets + recherche + filtres » dans l'étape 3, la logique entre joueurs dans l'étape 8.

**Recherche visuelle à faire par l'assistant**
- Chercher sur internet des exemples d'interfaces Albion Online (inventaire, menu mobile, placement des compétences) pour s'en inspirer. Ne rien copier, seulement s'inspirer.

**Retirer**
- Bouton « Marché » du menu bas et bouton « Atelier » / « Forge » du menu bas (voir ci-dessus).

**Ordre de traitement recommandé pour ces retours**
1. Bugs bloquants : achat de classe, bibliothécaire, premier marchand, touche I, cône d'auto-attaque.
2. Équilibrage : boss, courbe des points, réapparition des monstres.
3. Interfaces : dialogues, inventaire 4 zones, HUD, menu à droite, stats, marché.
4. Voyage et banques par ville, passeurs.
5. Monstres 3D et compétences de base.
6. Bouton d'attaque mobile et sprint / dash.

## Décisions de conception (11/12/2026), valeurs choisies pour garder l'équilibre

Ces valeurs sont des points de départ. Elles se règlent ensuite dans `ShopfrontData`-style : une table de données (`Shared.data.CombatConfig` pour les armes, `Shared.data.MonsterAIData` pour les monstres), jamais en dur dans les scripts.

**Auto-attaques selon l'arme** (la cible est choisie par le serveur ; le client ne fait que l'effet visuel)

| Arme | Ciblage | Portée | Cooldown | Forme de dégâts |
|---|---|---|---|---|
| Épée | Cône devant le joueur | 5 m | 0,8 s | Cône 90°, dégâts de zone |
| Dague | Cône devant le joueur | 3 m | 0,5 s | Cône 70°, cible unique renforcée |
| Lance | Ligne droite | 7 m | 1,1 s | Rectangle 2 m de large |
| Marteau / hache | Zone au sol devant | 4 m | 1,4 s | Demi-cercle, impact au sol |
| Bâton magique | Cible la plus proche du curseur | 30 m | 1,0 s | Projectile guidé, dégâts simples |
| Arc | Cible la plus proche du curseur | 40 m | 1,2 s | Flèche, dégâts simples, portée longue |

- **Sur PC** : le curseur désigne la cible. **Sur mobile** : la cible la plus proche de la direction du personnage, dans la portée.
- **Effets par type d'arme** : épée = arc de lame qui balaie ; bâton = petite boule qui se déplace ; arc = flèche avec traînée ; marteau = onde au sol ; lance = trait qui file ; dague = éclat rapide.
- **Couleur de l'arme** : la traînée et l'arc prennent la couleur de l'arme (épée rouge → animation rouge). Si l'arme n'a pas de couleur, la couleur de sa rareté sert de repère (commune, rare, épique, légendaire).
- Le cône et la portée sont **vérifiés côté serveur** (position et direction du joueur) : un client ne peut pas toucher hors zone.
- Les zones touchées doivent être visibles avant le coup (surbrillance légère), pour que le joueur voie ce qu'il frappe.

**Compétences communes des monstres** (attaques télégraphiées en rouge avant le coup)

| Compétence | Forme | Délai avant le coup | Usage |
|---|---|---|---|
| Frappe au sol | Cercle de 4 m autour du monstre | 1,2 s | Zones 1 à 2 |
| Charge | Rectangle 3 m × 8 m devant | 1,0 s | Zones 1 à 3 |
| Cône | Cône 90° de 5 m devant | 0,8 s | Toutes zones |

- Les compétences plus techniques viendront avec les zones avancées (pas de liste figée maintenant).
- Chaque espèce a 1 à 2 compétences de ces trois là, plus une animation propre (mouvement, attaque, mort).

**Boss de zone** : 1,5× les PV d'un monstre normal de sa tranche, pas plus, et pas de buff caché. Un boss de niveau max+20 doit rester battable avec l'équipement de la zone : mesurer, puis ajuster en test.

**Points de stats** : gain en pourcentage constant à partir d'un certain niveau (courbe forte au début, qui se stabilise). Règle : chaque point apporte le même gain en % que le précédent, avec une baisse douce au-delà de 20 points.

**PNJ qui se déplacent dans la ville**
- Les PNJ de **discussion** et les **quêtes secondaires** se déplacent dans la ville, dans un rayon de 25 m autour de leur point d'origine, sur des chemins praticables.
- Les **quêtes principales** et les **marchands** restent sur place (leur point de travail).
- Animation de marche simple, arrêt aléatoire de 3 à 8 s, pas de collision avec les joueurs (ils se poussent légèrement).
- Limite de performance : au plus 40 PNJ mobiles par ville visibles ; les autres restent figés sans animation.

**Plus de PNJ**
- Objectif : au moins 3 fois plus de PNJ différents qu'aujourd'hui (762 PNJ actuels), en variant les tenues et les silhouettes à partir des modules existants (`NpcComposer`, `NpcLook`).

**Rotation des quêtes secondaires**
- Un PNJ qui termine une quête secondaire devient **PNJ de discussion** pendant une durée aléatoire de 5 à 20 minutes, puis reçoit une **nouvelle quête secondaire tirée au hasard** dans la base, filtrée sur le niveau de la zone (± 5 niveaux).
- Un PNJ de discussion de base propose une quête secondaire de temps en temps (environ 30 % des fois).
- Les quêtes principales ne tournent pas : elles restent fixes.

**Ordre d'implémentation proposé pour ces décisions**
1. Table de données des armes et des monstres (valeurs ci-dessus).
2. Auto-attaque serveur + effets client par type et par couleur d'arme.
3. Compétences communes des monstres avec télégraphe.
4. Déplacement des PNJ et rotation des quêtes secondaires.
5. Augmentation du nombre de PNJ.
6. Équilibrage : boss, points de stats, réapparition.

## Avancement des décisions de conception (11/12/2026)
- ✅ Table `CombatConfig.autoAttack` par catégorie d'arme (12 catégories) : fait dans Studio.
- ✅ Auto-attaque serveur par forme (cône, ligne, cible unique) avec cooldown par arme : fait dans `WorldService.onAttack`. Non testé en jeu, aucune erreur à la lecture de la console.
- ✅ Visée au curseur pour bâtons et arcs : `CombatController.aimPoint` (rayon souris, sur PC seulement) envoie la position via `Attack` ; le serveur vise la cible la plus proche de ce point (8 studs de tolérance). Sur mobile : cible la plus proche (repli). Vérifié : le point de visée est calculé sans erreur ; le ciblage réel en combat n'est pas encore testé.
- ✅ Couleur de l'arme : le serveur lit la couleur de la lame (`Core`) de l'arme équipée et l'envoie comme `tint` ; `VfxPlayer.run` l'applique à tous les calques de l'auto-attaque. Non vérifié à l'écran.
- ✅ Viseur fixe au centre sur mobile (ScreenGui `CombatCrosshair` dans StarterGui, caché quand la souris est active) ; sur mobile, la visée est le centre de l'écran.
- ✅ Couleur moyenne de l'arme : `ReplicatedStorage.Shared.logic.WeaponColor` fait une moyenne circulaire de la teinte (rouge + bleu = violet, pas de marron) avec repli sur la teinte dominante si les couleurs s'opposent. Testé : 90 % rouge / 10 % bleu donne un rouge. Non vérifié à l'écran.
- ✅ Effets propres à chaque type d'arme : déjà présents dans `WeaponVfx` (épée = traînée + éclat, lance = rayon, arc et arbalète = projectile, marteau = onde de choc + secousse, fléau = orbite, bâtons = flash / colonne / givre). Ils reçoivent maintenant la couleur moyenne de l'arme.
- 🟡 Corrections (2e passe) : pivot à l'épaule (rayon 3,6 à 4 studs au lieu de 0,5 à 1,7) ; sens du balayage aligné sur la traînée ; épée replacée exactement à sa position de repos avant de rattacher la soudure (écart mesuré 0,00). Le flottement signalé venait du rattachement à une position tournée. À confirmer à l'écran.
- 🟡 Mouvement de l'arme synchronisé (`controllers/WeaponSwing`, réécrit) : l'épée tourne autour de la main sur la même durée que le balayage (0,35 s). Mesuré en jeu : la lame s'écarte de 0,5 à 1,7 stud puis revient au repos. Vérifié en Play (2026-12-13) : la lame décrit bien son arc (5,85 studs), la main reste stable. Le bras bouge aussi via `VfxPose` (épaule `AnimationConstraint`, déplacement de 0,80 stud) ; le rendu reste à juger à l'œil.
- ❌ (ancienne version, remplacée) Animation d'arme synchronisée : bras droit animé par une KeyframeSequence créée en code (balayage pour épée / dague / fléau, frappe pour hache / masse, estocade pour lance, tir pour arc / arbalète, lever pour bâton). Déclenchée à chaque attaque dans `CombatController.attack`. Traînée rendue plus transparente (0,7) et durée du balayage passée à 0,35 s, comme l'animation. Code écrit ; le test de lancement a échoué (« Start play hasn't finished yet ») : à relancer et à vérifier.
- 🟡 Balayage de lame en cône (calque `sweep`, ajouté à `attack_epees`, `attack_dagues`, `attack_haches`, `attack_masses`, `attack_fleaux`) : code écrit, sans erreur au chargement. Lancé en test, mais je n'ai pas réussi à voir l'arc à l'écran : à vérifier en jeu réel, en coupant le menu et en frappant un monstre.
- ⬜ Compétences communes des monstres avec télégraphe rouge.
- ⬜ Déplacement des PNJ et rotation des quêtes secondaires.
- ⬜ Plus de PNJ.
- ⬜ Équilibrage boss, points de stats, réapparition.

## Suivi (11/12/2026, session « test menu »)
- ✅ Page Test, section « Armes et équipements » : catégorie → modèle → rareté → « Équiper ». Remote `DebugEquipWeapon` (serveur : `LoadoutService.start`). Vérifié : un modèle valide renvoie `ok`, un identifiant inconnu est refusé. **Limites** : aperçu = pastille colorée, pas encore d'image du modèle ; seules les armes du catalogue (12, une par catégorie) ; **armures absentes** car aucun catalogue d'armures n'existe dans les données.
- 🟡 Touche I : la barre de raccourcis ignorait la touche quand une autre action l'avait « consommée ». Correction : seule une zone de saisie bloque désormais les raccourcis (`Hud`). Non confirmé : le test en Studio a été fait sans passer par l'intro, donc les pages ne sont pas enregistrées. À tester après « Jouer ».
- ✅ Thème parchemin / cuir (`ui/Theme` : `Theme.parchment`, police Fondamento) : vérifié en jeu.
- 🟡 HUD : stats en bas à gauche sans fond, menu latéral à droite avec flèche (`ui/Hud`). Vérifié en capture (stats et flèche visibles). Ouverture du menu latéral non vérifiée. Forge, Atelier et Marché retirés de la barre : ils doivent s'ouvrir depuis leurs bâtiments (à vérifier). Tailles de texte des stats à augmenter (Fondamento est petit).
- 🟡 Dialogues PNJ : deux pages (texte, puis boutons de réponse), onglet de cuir avec le nom (`ui/DialoguePanel`). Page 1 vérifiée en capture ; page 2 non vérifiée (le clic sur « Suite » n'a pas été pris en compte en test).
- 🟡 Marché : bâtiment identique dans les 8 villes et capitale (`MarketService.placeBuildings`, bouton « Ouvrir le marché » ; posé à +24 studs du centre, au sol). Page refaite (`ui/pages/MarketPage`) : onglets Ventes (annonces, plus récentes en premier avec le tri « Récent »), Achats, Mon inventaire, Mes annonces, Dépôt ; recherche ; filtres imbriqués Équipement > Armes > 12 catégories, puis rareté et niveau ; tri prix ↑ / prix ↓ / récent. Serveur : `GetMarketState` renvoie désormais `listings` (annonces individuelles). **Non vérifié** : aucune ouverture de la page en jeu (le harnais Studio ne clique pas dans l'interface et ses appels de page n'atteignent pas la même instance du gestionnaire). À tester : ouvrir le marché en s'approchant du bâtiment, puis chaque onglet et filtre. Armures absentes (pas de catalogue).
- 🟡 Inventaire en 4 zones (`ui/pages/InventoryPage`) : équipement porté (5 emplacements : casque, plastron, jambes, principale, secondaire), consommables (bouton « Utiliser », remote existante), stockage (matériaux et armes forgées non équipées, avec mention « compte pour les trajets »), livres de classe (inchangé). Vérifié par rendu avec des données de test (aperçu fidèle). **Limites** : les armures et l'équipement changeable n'existent pas encore côté serveur (aucune remote « équiper » ; seule l'arme principale suit l'arme en main) ; le poids du stockage n'est pas encore affiché en chiffres.
- 🟡 Page Statistiques (`ui/pages/CharacterPage`, menu renommé « Statistiques », clé `menu_stats`) : niveau, barre d'XP, points disponibles, une carte par stat avec valeur, points investis, barre de répartition, réattribution totale. Les boutons +1 / +5 ont été remplacés par une saisie (voir ci-dessous). **Limite** : l'ouverture par le menu n'est pas testée (clics non reconnus par le harnais).
- 🟡 Bouton d'attaque mobile : 68×68, ancré en bas à droite, sous la colonne de menu. Vérifié dans le code seulement ; le tactile ne se simule pas dans le harnais.
- 🟡 Postes forge et atelier : prompts `ForgeOuvrir` (PosteForge) et `AtelierOuvrir` (PosteAtelier) ajoutés ; le Hud ouvre les pages `forge` et `workshop`. Prompts présents côté serveur ; **absents côté client dans le harnais**, comme les 8 prompts du marché (`MarcheVilles`). À trancher en test réel : si le joueur ne voit pas les prompts, c'est une vraie réplication à corriger, sinon une limite du harnais.
- 🟡 Marchands identiques : les `npc_merchant` statiques d'Anse-aux-Mouettes et de Port-de-Mareval (sans prompt ni tag) sont retirés. Remplacés par deux vrais PNJ marchands, `anse_aux_mouettes_marchand` et `port_de_mareval_marchand`, définis dans `NpcData.startPlaces` et enregistrés dans `NpcService` (hors `ContinentData` : pas de voyage ni de ville générée). Vérifié en Play : apparition près du joueur, prompt présent, tag `PotionShop` (boutique), parties visibles. **Non vérifié** : l'ouverture de la boutique par le prompt (le harnais ne peut pas déclencher un prompt) et le rendu visuel (la capture d'écran ne suit pas la caméra demandée). Piège trouvé : un point regardé égal à la position du PNJ fait partir le modèle à y = -1 000 000 (`faceX`/`faceZ` doivent différer de 0).
- 🟡 PNJ statiques des villes de départ : le forgeron (`anse_aux_mouettes_forgeron`) et le maître de guilde (`anse_aux_mouettes_maitre_guilde`) sont de vrais PNJ de dialogue (`NpcData.startNpcs`, rôle habitant, sans boutique ni quête). Les `npc_smith` et `npc_guild_master` statiques sont retirés. Vérifié en Play : apparition, prompt.
- 🟡 Bibliothécaire de Port-de-Mareval (`shop_npc_name`) : cliquable. `WorldService` lui pose le tag `ClassShop`, l'étiquette et le prompt (attributs `LabelKey` et `PromptKey`) ; le Hud ouvre alors la page des classes au déclenchement. Vérifié en Play côté serveur (tag, attribut, prompt). **Non vérifié** : l'ouverture de la page par le prompt (le harnais ne peut pas le déclencher).
- 🟡 Statistiques, saisie : chaque stat a une zone de saisie (défaut 1) et un bouton « Attribuer » à la place de +1 / +5. Le serveur est atomique : une demande refusée (points insuffisants, plafond de 60 %) n'attribue rien. Messages d'erreur ajoutés (`hud_error_*`, `stats_*`). Montant borné à 1 000 côté client, car la remote le refuse au-delà. **Vérifié** : rendu avec données de test (6 saisies, 7 boutons), appels serveur `AllocatePoint` testés. **Non vérifié** : le clic sur « Attribuer » en jeu.
- 🟡 Lisibilité des interfaces parchemin / cuir : encre plus foncée (38, 26, 16), police de texte `SourceSansSemibold` (Fondamento reste pour les titres), taille minimale des textes 15. **Non vérifié** visuellement en jeu.
- 🟡 Catalogue d'armes complet : 312 variantes (26 par catégorie, niveaux 1 à 26, rareté commun / rare / épique / légendaire) ajoutées dans `data.WeaponCatalog`, issues de `art/export/armes.json`. Plus les 12 armes de départ. Le `require` de Studio garde l'ancienne version en cache jusqu'à un nouveau Play : **à vérifier en Play** que le test affiche toutes les armes.
- 🟡 Équiper n'importe quelle arme : remote `EquipWeapon` (validation de propriété, `data.equippedWeaponId`), bouton « Équiper » dans l'inventaire, `LoadoutService` lit l'arme équipée. Vérifié en Play : `ok` sur un identifiant possédé. Reste à vérifier : affichage de l'arme en main.
- 🟡 Couleur de l'animation de lame selon la rareté (légendaire jaune, épique violet) : `VfxPlayer.RARITY_TRAIL` + `rarityBuild`. Non vérifié à l'écran.
- 🟡 Aperçu dans le test : `ViewportFrame` procédural (lame teintée selon la rareté). Les vrais modèles importés ne sont pas encore branchés sur cet aperçu.
- ✅ Import des modèles Blender : 12 fichiers d'armes (324 variantes) dans `Workspace.Armes_*` (+ `ArmesEpees_Blender`), 9 fichiers de monstres (66 monstres) dans `Workspace.Monstres_*`. Import local (« Importer sur Roblox » décochée à chaque fichier), couleurs appliquées depuis `armes.json` / `monstres.json`. Non vérifié à l'écran ; placés à Z ≈ 58 000.
- ✅ (2026-12-13) **Nettoyage avant release** : les armes sont dans `ReplicatedStorage.WeaponVisuals` (324), les monstres dans `ReplicatedStorage.MonsterVisuals` (66). Vitrine, `ServerStorage.ImportTools` et `ServerStorage.MonsterImport` supprimés. Textures : 36 matériaux de famille, 3 348 pièces assignées (voir `prochaine_session.md`). **Armes Blender branchées au joueur** (`LoadoutService`) : le modèle de l'arme équipée est cloné, désancré et soudé à la main (324 armes). Vérifié en Play par mesures sur 10 familles sur 12 (pièce la plus proche à 0,1–0,4 stud de la main) et à l'œil pour l'épée. Reste à vérifier à l'œil : bâton, fléau, arbalète, arc.
- ✅ Textures : les GLB n'en contiennent aucune. Sept `MaterialVariant` générés (`orrevane_acier_forge`, `_bois_manche`, `_cuir_brun`, `_gemme_cristal`, `_os_ivoire`, `_tissu_sombre`, `_or_grave`, `_monstre_peau`), assignés par rôle à 1 999 pièces ; les 199 parties lumineuses (`lueur`) restent en néon. **Assets permanents créés**, avec ton accord. Non vérifié à l'écran.
- 🟡 Forgeron : Dagur a `forge = true` (copié dans `startNpcs` → `NpcService.view`) ; le dialogue affiche « Ouvrir la forge » qui ouvre la page `forge`. L'achat d'armes simples (`BuyWeapon`, 3 par catégorie) est dans cette page. Vérifié : le drapeau est présent côté serveur ; le bouton n'a pas été cliqué en jeu (le harnais ne clique pas dans les dialogues).
- ⬜ Restent à faire : achat de classe sur mobile, trajets facturés au poids, banque par ville, délai de respawn, errance des PNJ, rotation des quêtes, monstres en 3D.

## Étape 1 : sécuriser (indispensable)
1. Recopier tous les scripts modifiés de Studio vers `src/` (comparer script par script, dont les nouveaux : `TerrainStyle`, `LightQualityController`, `MouseLockController`).
2. Relancer la chaîne de vérification, corriger les erreurs.
3. Réparer `Journal` : une accolade semble manquer entre ses entrées.
4. Proposer un premier commit à l'utilisateur.
5. Reconnecter Rojo seulement après.

## Étape 2 : jouable de bout en bout
1. Tester le mouse lock : caméra libre, déverrouillage sur chaque page, dialogue et menu.
2. Tester le mobile (simulateur d'appareils) : joystick, saut, attaque, compétences, pages, fermeture, aucun chevauchement.
3. Parcours d'un nouveau joueur : Jouer → intro du slime → premier combat → XP → première quête → premier achat → forge. Corriger chaque blocage.
4. Mort et réapparition, point de retour, impossible de rester coincé (monter à pied les chemins de montagne, ponts, gués).
5. Sauvegarde réelle : demander à l'utilisateur d'activer « API Services » dans les réglages de la place, puis tester quitter / revenir.
6. Écouter les sons (jamais vérifiés), régler les volumes.

## Étape 3 : interfaces premium (priorité de l'utilisateur)
Référence : la boîte de dialogue du premier slime (`ui/Cinematic`) : parchemin RGB(233,220,190), cuir RGB(110,72,44), encre RGB(70,48,30), police Fondamento.
1. Refaire `ui/Theme` dans ce style (mêmes fonctions), textures parchemin / cuir en 9-slice.
2. Module d'animations d'ouverture appelé par `PageManager` (≤ 0,6 s, interruptible).
3. Inventaire : un sac en cuir qui s'ouvre.
4. **Nouvelle carte du monde** : le personnage sort une carte de sa poche et la déplie ; position, lieux, zoom.
5. Personnage (carnet), Classes (grimoire), Forge (coup de marteau), Atelier (parchemin déroulé), Marché (volet d'étal).
6. HUD, barre de compétences, dialogues PNJ, notifications, boutons mobiles.
7. Options : secousses et flashs (attributs `VfxShake`, `VfxFlash`), volumes, qualité, sensibilité de la caméra.

## Étape 4 : textures et relief de la map
1. Demander l'accord de l'utilisateur sur l'herbe, puis faire : herbe fleurie, chemin de terre, pavés, roche, neige, sable.
2. Textures des bâtiments par nom de pièce dans `CityService` (mur, toit, pierre, bois).
3. Relief : crêtes, falaises, vallées, côtes, sans déplacer villes ni routes (`Relief`, `TerrainService.sample`).
4. Détails : rochers, souches, clôtures, lanternes, papillons, oiseaux, lucioles.

## Étape 5 : remplacer les formes provisoires
Modèles Blender prêts dans `art/export`, import via Open Cloud (skill `rbx-import-asset` ; les meshes arrivent tournés d'un demi-tour ; voir `tools/studio/organize_kit.luau`). Un lot à la fois :
1. Remparts, tours, portes, moulin.
2. Arbres et décors.
3. PNJ et modules (écrire le script de rangement vers `ServerStorage.Assets.Pnj` ; supprime les `npc_mesh_missing`).
4. Monstres (66).
5. Armes (324), tenues sur le personnage.
6. Identifier l'asset `203785492` qui échoue au chargement.

## Étape 6 : combat et sensations
1. Animations d'attaque, de touche et de mort (joueur et monstres).
2. Retour d'impact : chiffres de dégâts, recul, micro-arrêt, son.
3. Vérifier les zones au sol (vert allié, orange compétence, rouge monstre) et les 7 finitions non vues.
4. Boss de zone (20 niveaux au-dessus du maximum de la zone), 5 à 6 espèces par tranche de 30 niveaux.
5. Équilibrage à partir de `simulations/`.

## Étape 7 : contenu et boucle de jeu
1. Journal de quêtes, suivi à l'écran, repères sur la carte.
2. Tutoriel court intégré aux 10 premières minutes.
3. Voyage rapide entre villages par les passeurs, testé.
4. Validation des phases 6 (forge) et 7 (artisanat), catalogue d'armes complet.
5. Phase 8 : marché entre joueurs (vente et achat à 2 joueurs, taxes réduites et transport pour les classes de commerce).
6. Phase 9 : quêtes rares, épiques, légendaires.
7. Récompenses de découverte, coffres, lieux secrets.

## Étape 8 : social et multijoueur
Groupes (Party API), échanges sécurisés, guildes, chat de proximité, PvP en zones dédiées (point d'accroche `FinisherService.onPlayerKill`), classements.

## Étape 9 : performance et sécurité
1. Profiler à Brèchemoulin (≈ 8 800 meshes) : streaming, niveaux de détail, ombres coupées sur les petites pièces.
2. Mémoire sur mobile (3,5 Go mesurés dans Studio : à réduire).
3. Audit de tous les remotes : validation serveur, limites de fréquence, aucune confiance au client.
4. Sauvegardes : versions, perte impossible, test d'arrêt brutal du serveur.

## Étape 10 : sortie
1. Personnalisation du personnage (bouton « bientôt » du menu), crédits définitifs.
2. Icône, miniatures, description, âge et questionnaire de contenu.
3. Statistiques (`AnalyticsService`) : entonnoir du nouveau joueur, économie.
4. Monétisation cosmétique, sans avantage payant.
5. Test fermé avec quelques joueurs, corrections, puis publication publique (accord de l'utilisateur obligatoire).
6. Après la sortie : autres continents (serveurs par continent), événements.

---

## Questions à poser à l'utilisateur au bon moment
- Butin sur les monstres ordinaires ? (contredit la bible §3.8)
- Combien de compétences actives par rareté ?
- Chiffres du marché et du voyage.
- Taux de critique à 12 % ?

## Règles
- Jamais commiter `.env` ou des identifiants. Aucune clé d'API saisie à la main.
- Aucun modèle du Creator Store sans vérification (auteur, licence, scripts cachés).
- Ne pas utiliser d'Artifact.
- Pour économiser la limite : sous-agents Haiku pour le travail répétitif, avec des consignes très précises, sans qu'ils touchent les mêmes fichiers.
- Mettre à jour `docs/journal.md` après chaque lot.
