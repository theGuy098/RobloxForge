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

<!-- SECTION_ETAT -->


## 3. État de chaque système (un mot)

<!-- SECTION_ETAT -->

## 4. Pour brancher

<!-- SECTION_BRANCHER -->

## 5. Pièges et bugs vus

<!-- SECTION_PIEGES -->

## 6. Écarts avec le plan et avec `GUIDE_INTERFACES_ET_JEU.md`

<!-- SECTION_ECARTS -->

## 7. Non lu ou non vérifié

<!-- SECTION_NONLU -->
