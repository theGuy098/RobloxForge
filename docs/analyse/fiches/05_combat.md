# Fiche lot 05 : combat

Lecteur : lecteur-05 (Haiku 5.5). Date : 29 décembre 2026. Périmètre : 21 fichiers du lot 05 selon `docs/analyse/REGISTRE.csv` (lignes 106 à 126, lot `05 combat`). Lecture ci-dessous : fichier par fichier, avec marque « lu en entier » ou « partiel » à chaque ligne.

## 1. Une ligne par fichier

### Serveur (lu en entier sauf mention)
| Fichier | Ce qu'il fait (vu dans le code) | Appelé par / appelle | État |
|---|---|---|---|
| `src/server/services/CombatActionService.lua` (691 l., lu en entier) | Reçoit `CombatIntent` (`:574` `onIntent`), valide garde et étourdissement, programme les impacts (`attack` `:330`, `sequence` `:401` pour capacités et ultime, `dodge` `:507`, `guard` `:536`). Recalcule les dégâts (`apply` `:174`). Diffuse `CombatEvent` à 240 studs (`broadcast` `:129`). Rengaine après inactivité (`:683`). Journal `combat_displacement` (`:321`). | Remote `CombatIntent` (`:650`). Appelle `CombatService`, `LoadoutService`, `ProgressionService`, `Bricks`, `Hitbox`, `ComboMachine`, `Profiles`, `AuditLog` | EN LIGNE (`val_daube`) |
| `src/server/services/CombatService.lua` (278 l., lu en entier) | Point de rencontre : fournisseurs de monstres (`registerFoes` `:78`), cibles joueurs (`setPlayerFoes` `:83`), `foesNear` `:114`, `hitPlayer` `:216` (esquive, garde, armure, bouclier, plancher). Enregistre `lastBlows` pour la mort (`:157`). | Appelé par `CombatActionService`, `SkillService`, et les monstres. Appelle `Skills`, `SkillTargeting`, `ArmorDefense`, `VfxService`, `DataService` | EN LIGNE (`val_daube`) |
| `src/server/services/SkillService.lua` (256 l., lu en entier) | `UseSkill` (`:216`) et `UseArmorSkill` (`:226`). `use` `:44` : contrôle de la pièce portée, cibles, coût, effets, soins. Boucle `tick` toutes les 0,25 s (`:182`, `:247`). | Appelle `CombatService.skills`, `SkillTargeting`, `ProgressionService`, `VfxService` | EN LIGNE (`val_daube`) |
| `src/server/services/VfxService.lua` (38 l., lu en entier) | Diffuse `PlayVfx` aux joueurs dans 180 studs du lanceur (`broadcast` `:24`, `:20`). Le serveur ne dessine rien. | Appelé par `CombatService.armorVfx` (`:176`) et `SkillService.use` (`:161`) | EN LIGNE (appelé) |
| `src/server/services/FinisherService.lua` (157 l., lu en entier) | Finitions cosmétiques : choix par `SetFinisher` (`:136`), copie figée de la cible (`snapshot` `:32`), diffusion `PlayFinisher` (rayon de `FinisherData`). Appelé à la mort d'un monstre par `WorldService.lua:992` (`onMonsterKill` `:109`). `onPlayerKill` (`:123`) n'a aucun appelant dans `src/`. | `WorldService`, `RemoteService` | EN LIGNE pour les monstres ; PvP DORMANT |
| `src/server/services/TrainingDummyService.lua` (219 l., lu en entier) | Mannequin ancré près de la ville de départ (`start` `:173`), enregistré via `CombatService.registerFoes` (`:188`) : compte les coups, ne meurt pas, pas de butin. Un `TrainingDummy` par joueur. Démarrage seulement si `start()` est appelé ; aucun appelant trouvé dans `src/` hors de sa définition. | Aucun appelant trouvé | DORMANT (flag `training` cité en `:7`, non vérifié) |

### Données
| Fichier | Contenu | Consommateurs | État |
|---|---|---|---|
| `src/shared/data/SkillData.lua` (648 l., lu en entier) | 12 communes, 20 rares, 10 épiques (`class` `:261`). Gabarits `templates` `:92`, effets `:229-255`. Réserve : 100, régénération 6 par seconde (`:643`). Niveaux d'accès 1, 10, 25, 45 (`:60`). Marqué « chiffres provisoires » (`:6`). | `SkillService`, `CombatService` (via `Skills.new`) | EN LIGNE |
| `src/shared/data/CombatConfig.lua` (35 l., lu en entier) | Réglages partagés. Utilisés en vrai : `autoAttack` (`CombatActionService.lua:361`), `playerHealthInHits` (`CombatService.lua:164`), `killSecondsTarget` et `attackCooldown` (`WorldService.lua:289`, `GreyboxService.lua:46`, `DungeonLocalHost.lua:1020`). `criticalChance` et `criticalMultiplier` ne servent qu'à l'affichage de la fiche (`CharacterSheetPage.lua:127`) et à `BalanceSim.lua:291`. Pas de lecteur trouvé dans `src/` pour `attackRange`, `attackRangeTolerance`, `attackCooldownTolerance` (voir §5). | `CombatActionService`, `CombatService`, `WorldService`, `GreyboxService`, `DungeonLocalHost`, `CharacterSheetPage`, `BalanceSim` | EN LIGNE, en partie DÉPASSÉ |
| `src/shared/data/FinisherData.lua` (48 l., lu en entier) | Huit finitions (commune à légendaire), règles : 1 monstre sur 4, cooldown 6 s, rayon 150. Aucun effet sur le combat. | `FinisherService` | EN LIGNE (mises en scène : `client/controllers/FinisherEffects.lua`, hors lot) |
| `src/shared/data/HitFeelData.lua` (141 l., lu en entier) | Profils de coup : arrêt sur image (0,02 à 0,1 s), tremblement, flash, recul, son. Seuils 0,05 et 0,2 (`:47`). Données seules, aucune logique. Les sons sont des clés censées exister dans `SfxData.combat`, non vérifié. Aucun lecteur trouvé dans `src/` (grep `HitFeelData` : seulement ce fichier). | aucun lecteur trouvé | DORMANT (à brancher) |
| `src/shared/data/BalanceTuning.lua` (104 l., lu en entier) | Multiplicateurs de PV d'espèces, 1,00 à 1,25, généré (`:2`). Seul `speciesMultipliers` est rempli (une centaine d'espèces, `:8-98`), `bossMultipliers = {}` (`:100`) vide. Contredit le registre « ancien jeu seulement » : lu par `BalanceTuningApply.lua:8`, lui-même appelé par `WorldService`, `ReperesMonstresService`, `DungeonLocalHost`. | `BalanceTuningApply` | EN LIGNE (contredit le registre) |
| `src/shared/data/MonsterVfx.lua` (822 l., lecture `structure`) | NON LU. Effets visuels des monstres. Référencé par `client/controllers/VfxController.lua:48` (`load("MonsterVfx")`). | Client | à vérifier |

### Client (lu en entier sauf mention)
| Fichier | Ce qu'il fait (vu dans le code) | État |
|---|---|---|
| `src/client/ui/SkillBar.lua` (358 l., lu en entier) | Barre des 4 compétences. Clés 1 à 4 (`:302`), `use` (`:141`) appelle `UseSkill` (`:164`), copie locale de l'énergie et des recharges (`:150`). Verrouillage par niveau (`:329`). Écrit l'attribut `EnergyRatio` sur le joueur à chaque image (`:321`). | EN LIGNE (`val_daube`, lue par `CombatPulse`) |
| `src/client/ui/CombatHud.lua` (358 l., lu en entier) | Boutons de combat : attaque, esquive, garde, compétences, ultime. Sur PC, cinq cases en bas à droite (`:order` `:211`). Tactile : six boutons placés via `HudLayout` (`:182`). Compteur de coups (`:303`), bannières (`:309`), recharges (`:330`). Lit `CombatController.bindings` (`:57`). | EN LIGNE (`val_daube`) |
| `src/client/ui/CombatPulse.lua` (87 l., lu en entier) | « Est-on en combat ? » : coup reçu ou geste récent (`COMBAT_HOLD`, `:31`), arme en main, ou signal du contrôleur (`:78`). Chargement protégé par `pcall` (`:74`). | EN LIGNE (`val_daube`) |
| `src/client/ui/VfxPreview.lua` (159 l., lu en entier) | Outil de test : panneau pour rejouer les effets par famille (`FAMILIES` `:16`). Appelle `VfxController.effect` (`:39`) sans garde sur un résultat nil. | OUTIL DE TEST, ouvert par `TestPage.lua:135` |
| `src/client/controllers/combat/Performer.lua` (703 l., lu en entier) | Joue une action sur un personnage : animation (`AnimPlayer.play`), puis marqueurs (`handle` `:383`) qui déclenchent les effets (`EFFECTS` `:164`, 23 entrées) et les sons. Enchaînement avec jeton par personnage (`renew` `:52`). `Performer.pose` `:660` pour les compétences. | EN LIGNE (`val_daube`) |
| `src/client/controllers/combat/FxDirector.lua` (374 l., lu en entier) | Mises en scène par couches datées (`FxData.get` `:38`, `fire` `:321`, `run` `:357`). Remplace l'effet historique si une mise en scène existe. Les sons sont joués même sans mise en scène (`:322-324`). | EN LIGNE (`val_daube`) |
| `src/client/controllers/combat/CombatFx.lua` (2048 l., lu en entier) | Boîte à outils des effets : qualité 1 à 3 adaptée au framerate (`Heartbeat` `:45`, exécuté au chargement du module), `detail` par distance (`:61`), arc de lame (`arc` `:280`), traînée (`trail` `:484`), impacts (`impact` `:767`), sol (`ground` `:249`, recrée une liste d'exclusion à chaque appel `:250-261`), ondes, cercles, projectiles, nova, pluie, invocation, chiffres de dégâts (`damage` `:1990`, plafond `numbers`). Appelé par `Performer`, `FxDirector`, `FxKit`, `CombatController` (`:636`). | EN LIGNE |
| `src/client/controllers/combat/FxKit.lua` (423 l., lu en entier) | Primitives : lame (`slash` `:40`), croix, éclair (`bolt` `:117`, 3 niveaux de détail), traits (`streaks`), éclats (`shards`), retours d'écran : champ de vision (`fov` `:310`), teinte (`tint` `:335`), vignette (`:373`). Appelé par `FxDirector`. | EN LIGNE (appelé par `FxDirector.play`) |
| `src/client/controllers/combat/FxParticles.lua` (507 l., lu en entier) | Émetteurs recyclés par sorte (`acquire` `:288`, 16 par sorte, `MAX_HOSTS`), `burst` `:392`, `stream` `:411`, lumières (`light` `:450`, 4 max). Les sortes `custom` ne sortent rien sans texture dessinée (`acquire` `:290`). Appelé par `FxDirector`. | EN LIGNE (appelé) |
| `src/shared/data/MonsterVfx.lua` (822 l., lu en entier) | Table de plus de 600 entrées `attack_<id>` et `death_<id>`, plus `special_<id>` pour les boss, générées à partir de trois fonctions (`attaque` `:22`, `mort` `:59`, `speciale` `:95`). Bloc `GEN:BEGIN`/`GEN:END` (`:375`, `:820`) : partie générée. `--!nocheck` (`:1`). Ses clés de couche (`trail`, `burst`, `shockwave`…) ne correspondent pas aux noms de `FxParticles` : format à confirmer dans `shared/logic/Vfx.lua` (hors lot). Chargé par `VfxController.lua:48`. | EN LIGNE si `VfxController` le charge (à vérifier) |


## 2. Comment ça marche ensemble

1. Le joueur appuie sur une touche ou un bouton. `CombatHud` (`:220-226` PC, `:182-202` tactile) et `SkillBar` (`:302`, `:141`) appellent `CombatController` ou `RemoteClient.invoke("UseSkill")` (`SkillBar.lua:164`). Les gestes d'attaque passent par `CombatController` (hors lot).
2. Le client envoie `CombatIntent` (quoi, lacet, point visé). `CombatActionService.onIntent` (`:574`) valide : pas étourdi (`:591`), recharge et enchaînement (`ComboMachine.peek`, `:338`), arme (`attributes WeaponId`, `:84`).
3. Le serveur programme les impacts à partir des données (`task.delay`, `:373`, `:466`). À chaque impact, `resolve` (`:241`) cherche les monstres via `CombatService.foesNear` (`CombatService.lua:114`), puis `apply` (`:174`) calcule les dégâts (`ProgressionService.damageOf`, `destinyBonus`, `weaponFactor`) et appelle `foe.damage`.
4. Un coup reçu par un joueur passe par `CombatService.hitPlayer` (`:216`) : esquive (`defend` `CombatActionService.lua:611`), garde, armure, bouclier (`skills.mitigate`), puis `TakeDamage`. Le dernier coup est gardé dans `lastBlows` (`:257`) pour la mort.
5. Diffusion : `broadcast` (`CombatActionService.lua:129`) envoie `CombatEvent` aux joueurs à 240 studs. `VfxService.broadcast` (`:24`) envoie `PlayVfx` à 180 studs.
6. Chez les clients : `CombatController` appelle `Performer.combo` / `sequence` (`Performer.lua:554`, `:569`). `AnimPlayer` joue l'animation, les marqueurs déclenchent `handle` (`:383`), puis `EFFECTS` et `FxDirector.fire` (`:321`). Les chiffres sont posés par `CombatFx.damage` (`CombatFx.lua:1990`).
7. `CombatPulse` (`:21`, `:31`) décide si l'interface est en combat. Un coup reçu via `HealthChanged` est détecté par `GestureTimeline.isHit` (hors lot).
8. Compétences : `SkillService.use` (`SkillService.lua:44`) vérifie la classe et le niveau (`Skills.use`), choisit les cibles (`SkillTargeting.plan`), applique `skills.resolve`, `skills.mitigate` et `foe.damage`, puis `VfxService.broadcast`. Une boucle `tick` (`:182`, toutes les 0,25 s) gère saignements, brûlures et régénération.
9. Mort de monstre : `WorldService.lua:992` appelle `FinisherService.onMonsterKill` (`FinisherService.lua:109`), qui peut jouer une finition (`play` `:69`).
10. Rien de ce lot n'écrit la sauvegarde. Les dégâts et l'XP passent par `ProgressionService` (hors lot).



## 3. État de chaque système (un mot)

- Combat au corps à corps et à distance, combos : **EN LIGNE** (`CombatActionService.lua:330` `attack`, `:401` `sequence`).
- Capacités de classe et d'armure : **EN LIGNE** (`SkillService.lua:44` `use`, `SkillData.lua:287-647`, 12 communes, 20 rares, 10 épiques ; chacune 3 capacités, 4 pour certaines épiques).
- Esquive et ultime : **EN LIGNE** (`CombatActionService.lua:507` `dodge`, `:401`).
- Garde et parade : **EN LIGNE** (`CombatActionService.lua:611` `defend` ; parade `:634` ; `CombatService.lua:198` `setDefense`).
- Effets visuels de combat : **EN LIGNE** (`Performer`, `FxDirector`, `FxKit`, `FxParticles`, `CombatFx`).
- Effets de monstres (`MonsterVfx.lua`) : **À VÉRIFIER** (chargé par `VfxController.lua:48`, format à confirmer).
- Finitions : **EN LIGNE** pour les monstres (`WorldService.lua:992`). **PvP DORMANT** (`FinisherService.lua:123` sans appelant).
- Mannequin d'entraînement : **DORMANT** (aucun appel de `TrainingDummyService.start` dans `src/`).
- Retours d'écran de coup (`HitFeelData`) : **DORMANT** (aucun lecteur trouvé).
- Mises en scène par coup (`FxData`, `FxSpec`) : **EN LIGNE** via `FxDirector.phase` (`:38`), mais hors lot, non lus.
- Aperçu des effets (`VfxPreview`) : **OUTIL DE TEST**, ouvert par `TestPage.lua:135`.
- PvP entre joueurs : **DORMANT**. Aucun appel de `CombatService.setPlayerFoes` (`CombatService.lua:83`) dans `src/`.

## 4. Pour brancher

- Rien à allumer pour le combat de base : `CombatActionService`, `CombatService`, `SkillService` tournent dans le profil `val_daube` (registre, non vérifié dans `ServerConfig.lua`).
- Remotes du lot : `CombatIntent` (`CombatActionService.lua:650`), `CombatEvent` (`:134`, `:139`), `UseSkill` et `UseArmorSkill` (`SkillService.lua:216`, `:226`), `PlayVfx` (`VfxService.lua:32`), `PlayFinisher` (`FinisherService.lua:102`), `SetFinisher` (`FinisherService.lua:136`, déclarée `RemoteDefinitions.lua:375`), `TrainingStats` (`TrainingDummyService.lua:36`).
- Attributs de personnage lus côté client : `WeaponCategory`, `WeaponId`, `Sheathed` (`CombatPulse.lua:36-37`, `CombatHud.lua:256-257`). `Sheathed` est écrit par `CombatActionService.lua:104-108` ; `LoadoutService` (hors lot) écrit le reste.
- Attributs joueur : `EnergyRatio` écrit (`SkillBar.lua:321`), `Finisher` écrit (`FinisherData.lua:29`, `FinisherService.lua:28`), `VfxQuality` et `QualiteEffets` lus (`CombatFx.lua:63-66`).
- Objets attendus dans la place : aucun dans ce lot. Le mannequin est créé par le code (`TrainingDummyService.lua:134`) seulement si son service démarre.
- Textes : clés `skill_err_<raison>`, `skill_energy`, `skill_locked`, `vfx_*`, `interfaces_combat_*` (`Strings`, `Texte`, hors lot, présence non vérifiée).
- Sauvegarde : aucun champ. Le choix de finition n'est pas sauvegardé (`FinisherData.lua:28`, « non sauvegardée pour l'instant »).

## 5. Pièges et bugs vus

Vérifié = lu dans le code. À vérifier = dépend d'un fichier hors lot.

1. **Finition sans contrôle de possession** : `FinisherService.lua:136-141` accepte tout identifiant existant (`rules.get(id) ~= nil`). Pas de test de possession ni de rareté. Vérifié. Cosmétique seulement, mais un joueur peut équiper une finition légendaire sans l'avoir gagnée.
2. **Trois rayons de diffusion** : `CombatActionService.lua:26` (`VIEW = 240`), `VfxService.lua:20` (`BROADCAST_RADIUS = 180`), `FinisherData.lua:35` (`broadcastRadius = 150`). Vérifié. Une finition peut être vue de moins loin que le coup qui la déclenche.
3. **Deux sources pour les coups critiques** : `CombatActionService.lua:178-189` lit `Balance.critical` (`data/combat/Balance.lua`, hors lot). `CombatConfig.lua:14-15` donne `criticalChance = 0.12` et `criticalMultiplier = 1.5`, lus seulement par la fiche (`CharacterSheetPage.lua:127-128`) et `BalanceSim.lua:291`. Si les valeurs diffèrent, la fiche affiche un chiffre faux. À vérifier.
4. **Champs de `CombatConfig` sans lecteur** : `attackCooldownTolerance` (`:7`), `attackRange` (`:9`), `attackRangeTolerance` (`:10`). Aucun lecteur trouvé dans `src/` par recherche (résultats limités à 80 lignes, à reconfirmer). Le commentaire `:5` (« le serveur tolère 20 % de moins ») ne correspond plus au code : `CombatActionService` lit `Balance.combo.tolerance` (`:333`, `:343`).
5. **Mannequin sans démarrage trouvé** : `TrainingDummyService.lua:173` `start()` n'a aucun appelant dans `src/`. Le commentaire `:7` cite `ServerConfig.features.training` ; non vérifié.
6. **Melée et compétences ne touchent pas les joueurs** : `CombatActionService.lua:252` et `SkillService.lua:78` appellent `foesNear` sans `attacker`. Donc aucune cible joueur, même si `setPlayerFoes` était branché. Vérifié. Cohérent avec un PvP pas encore branché (`FinisherService.lua:122` le dit), mais à savoir avant de l'ouvrir.
7. **Préfixe d'identifiant d'armure supposé** : `SkillService.lua:163` coupe l'identifiant avec `skillId:sub(8)`, ce qui suppose un préfixe de 7 caractères. Le format réel vient de `ArmorData.lua` (hors lot). À vérifier.
8. **Deux chemins pour les dégâts dans le temps** : `CombatService.lua:43-52` enveloppe `skills.tick` pour noter le type de coup ; `SkillService.lua:182-194` appelle aussi `skills.tick`. Pas de bug trouvé, mais un état partagé. Ne pas toucher sans test.
9. **Attribut écrit à chaque image** : `SkillBar.lua:321` écrit `EnergyRatio` dans `RenderStepped` (`:313`). Coût inutile, à surveiller si la fluidité baisse sur téléphone.
10. **Case de garde sans clic sur PC** : `CombatHud.lua:211` place `guard` dans les cases PC, mais `:223-224` ne traite que `dodge` et les autres actions hors `guard`. Cliquer sur la case ne fait rien ; la garde passe par la touche. Vérifié. Voulu ? À demander au créateur.
11. **Plafond silencieux des éclairs** : `FxDirector.lua:201-203` (`if i > 3 then break`) : au-delà de 4 éclairs, les autres sont ignorés sans avertir. Vérifié.
12. **Combo vide non protégé** : `Performer.lua:677-681` lit `set.combo[...]` puis `action.hits[1]` sans test de nil. Erreur à l'exécution si une catégorie n'a pas de combo. Vérifié en lecture, non testé.
13. **`CombatPulse.lua:78`** appelle `combat.onChange` ; le `pcall` (`:74`) ne protège que le `require`. Vérifié en lecture.
14. **Son joué avant le test de mise en scène** : `FxDirector.lua:322-324` joue le son avant de regarder `spec` (`:325`). Voulu d'après le commentaire `:320`, mais peut doubler un son générique. À vérifier à l'écoute.
15. **Vignette sans parent** : `FxKit.lua:400` range la vignette dans `PlayerGui` trouvé par `FindFirstChildOfClass`. S'il manque, `Parent` reste nil et l'effet ne s'affiche pas, sans erreur. Vérifié en lecture.
16. **Liste recréée à chaque appel** : `CombatFx.lua:250-261` reconstruit la liste d'exclusion du raycast à chaque appel de `ground`. Sans gravité aujourd'hui. Vérifié.
17. **Effet actif au chargement du module** : `CombatFx.lua:45-58` lance une connexion `Heartbeat` au `require`, et `detectBase` (`:46`) lit `UserInputService` à chaque image. Vérifié.
18. **Registre contredit** : `REGISTRE.csv` dit `MonsterVfx` « charge par aucun profil » et `BalanceTuning` « ancien jeu seulement ». Le code montre `VfxController.lua:48` et `BalanceTuningApply.lua:8` qui les lisent. Vérifié : le registre est faux sur ces deux points.
19. **Dépendances hors lot** : `CombatHud.lua:13-14`, `Performer.lua:9-13` et `SkillBar.lua:11` tirent leurs données de modules qui ne sont pas dans le lot 05 (voir §7). Le lot n'est pas lisible seul.

## 6. Écarts avec le plan et avec `GUIDE_INTERFACES_ET_JEU.md`

Non vérifié : ce lot ne contient ni `PLAN_DIRECTEUR.md` ni le guide. Points à comparer ailleurs :
- `CombatConfig.lua:5` parle d'une tolérance de 20 % ; le code utilise `Balance.combo.tolerance` (voir §5.4).
- `SkillData.lua:6` dit « chiffres provisoires, à calibrer en jeu ». Aucun calibrage trouvé dans le lot.
- Quatrième capacité : seules certaines épiques en ont une (`SkillData.lua:287-647`). Le 4e niveau d'accès (45) ne concerne donc que ces épiques ; la 4e case de `SkillBar` reste vide pour les autres. Voulu ? À demander.
- Interface tactile : six boutons placés par `HudLayout` (`CombatHud.lua:182-202`), contrôlés par `HudLayout.spec` (hors lot).

## 7. Non lu ou non vérifié

Lus en entier (les 21 fichiers du registre) : `CombatActionService`, `CombatService`, `SkillService`, `VfxService`, `FinisherService`, `TrainingDummyService`, `SkillData`, `CombatConfig`, `FinisherData`, `HitFeelData`, `BalanceTuning`, `CombatPulse`, `SkillBar`, `CombatHud`, `VfxPreview`, `Performer`, `FxDirector`, `FxKit`, `FxParticles`, `CombatFx`, `MonsterVfx` (822 lignes).

Hors lot, appelés par le lot, non lus : `data/combat/Balance`, `Bricks`, `Categories`, `FxData`, `FxSpec` ; `logic/combat/ComboMachine`, `Hitbox`, `Profiles`, `Moveset`, `AnimDef`, `Ik`, `Vec` ; `logic/Skills`, `SkillTargeting`, `Finisher`, `VfxRules`, `VfxTexture`, `ArmorData`, `ArmorDefense` ; `AnimPlayer`, `CombatController`, `VfxPool`, `LoadoutService`, `ProgressionService`, `DataService`, `ServerConfig`, `Texte`, `Strings`, `HudLayout`, `PageManager`, `TouchMode`, `Theme`. Les mots « EN LIGNE » et « DORMANT » viennent de la recherche d'appelants, pas de la lecture de ces modules.

Pas de test lancé. Pas de commande exécutée (consigne PC faible). Rien écrit hors de cette fiche.


