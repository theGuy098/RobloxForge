# Prochaine session : reprise

Mis à jour le 2026-12-13, après la session de nuit « animations, armes, nettoyage ».

## Reprise du 2026-12-13 (à lire d'abord)

- Minimap, téléportation admin (Rip_azeri098), moteur d'animation des monstres, marche des PNJ, arbres : écrits dans `src/` et testés hors Studio seulement (577 tests verts). **À valider en Play** avant tout commit.
- Minimap, MapMath et MapRender n'existent dans la place que dans l'ancienne version : les envoyer via Rojo en respectant `docs/sync_studio.md`.
- Détail et points à confirmer : fin de `docs/journal.md`.

## État de la place Studio

- **Place** : Orrevane (`placeId 137621574860810`). Sauvegardée sur Roblox, version 61 (`save_place`).
- **Studio ID** : change d'une session à l'autre (actuellement `2c4c0be4-…`). Passer par `list_roblox_studios` au début d'une session.
- **Continent** : déjà actif (`Workspace.World`, attribut `Continent` = true). Rien à activer.
- **Armes Blender** : 324 modèles dans `ReplicatedStorage.WeaponVisuals` (12 dossiers). **Branchées au joueur** par `LoadoutService` (voir plus bas).
- **Monstres Blender** : 66 modèles dans `ReplicatedStorage.MonsterVisuals`, nommés par identifiant d'espèce. Correspondance 1 pour 1 avec `Bestiary`.
- **Nettoyage fait** : `Workspace.Vitrine`, `ServerStorage.ImportTools`, `ServerStorage.MonsterImport` et les dossiers `Monstres_*` vidés sont supprimés. 7 variantes `orr_*` inutilisées supprimées. Aucune référence restante.
- **Non touchés** (pas créés par cette session) : `ServerStorage.AssistantWork.MonsterDataDraft`, `ServerStorage.Tests.*`. À vérifier avant release.

## Textures

- 36 matériaux de famille présents sur 36. Les 15 échecs précédents sont passés avec des descriptions courtes (la longueur de la description faisait échouer l'outil).
- Assignation : 3 348 pièces (1 990 de famille, 1 358 génériques, 398 néons `lueur`), 0 ignorée.
- Vérifié à l'œil : haches (variantes de matériau), épée Blender en main.

## Armes : branchées au joueur

- `LoadoutService` pose le modèle Blender de l'arme équipée. Correspondance : identifiant du catalogue en minuscules, tiret remplacé par underscore (`epe_14` ↔ `EPE-14`). Les 324 identifiants ont leur modèle.
- Le clone est désancré et soudé à la main. La plus grosse pièce est renommée `Core` (requis par `WeaponSwing` et par les traînées), avec ses points d'accroche `TrailTip` / `TrailBase`.
- Orientation : le centre des pièces de prise (`cuir`, `bois`) tombe dans la main, la lame part vers l'avant, la largeur reste verticale. Les arcs restent debout, centrés sur la main.
- Attribut `WeaponId` sur le personnage (sert de cache dans `refresh`). Repli : l'ancienne arme procédurale reste si aucun modèle n'existe.
- **Vérifié en Play (mesures)** : 10 familles sur 12 testées (épées, dagues, haches, lances, masses, fléaux, arcs, arbalètes, bâtons de feu, bâtons de givre) plus 2 armes du catalogue ; la pièce la plus proche de la main est à 0,1 à 0,4 stud ; la lame pointe vers l'avant. Non testées : bâtons damnés et bâtons de lumière (même code, à confirmer).
- **Vérifié à l'œil** : l'épée rare `EPE-14`, en main.
- **Non vérifié à l'œil** : bâton, fléau, arbalète, arc. La capture est arrivée après le `refresh` (toutes les 2 s), qui remet l'arme de départ.
- `WeaponSwing` vérifié sur l'arme branchée : la lame parcourt 5,85 studs, la main reste stable.

## Monstres

- **Serveur** (`MonsterService`) : `AnimState`, `StrikeKind`, `StrikeCount` sur le `Part`. `WorldService` pose `Species` sur les camps (`CAMP_VFX`) et sur les sauvages (`makeWild`).
- **Client** (`controllers.MonsterVisuals`) : clone du modèle de l'espèce, posé au sol, qui suit le `Part` (pivot aux pieds). Le `Part` reste la référence pour la position, la hitbox et les dégâts.
- **Flash de dégâts** : le serveur passe le `Part` en blanc pendant 0,08 s. Il est caché, donc invisible. Le client allume alors un `Highlight` blanc sur le visuel. **Vérifié** : 22 échantillons actifs pendant 10 coups.
- **Mort** : le visuel est retiré quand le `Part` devient transparent. **Vérifié** : gélatin tué en 7,2 s, visuels 28 → 27.
- **Vérifié en Play** :
  - 28 monstres des camps : visuels créés, chacun à moins de 0,4 stud de son `Part`.
  - 27 monstres sauvages du continent (téléport dans une zone de chasse) : chaque visuel est posé à 0,38 stud au plus d'un monstre de son espèce (en XZ).
  - Marche : 0,37 stud en 0,36 s. Coup : pic de 2,14 studs puis retour au repos (une mesure).
- **Non vérifié à l'œil** : aucun monstre n'a été capturé. La capture Play montre le menu d'arrivée.
- **Streaming** : `Workspace.StreamingEnabled` est actif. Loin du village, le client décharge les 28 monstres des camps. Au retour, ils reviennent et leurs visuels se recréent (28 visuels). Ce n'est pas une régression.

## Compétences et hitboxes (code vérifié, pas à l'œil)

- `VfxPose` : sur le rig R15 actuel, l'épaule est un `AnimationConstraint`. Le bras bouge (0,80 stud). Rendu à juger à l'œil.
- Hitboxes : `SkillTargeting.plan`, côté serveur. L'auto-attaque lit `CombatConfig.autoAttack` (épées : cône 5 studs / 90° ; lances : ligne 7 studs / 2 de large ; masses : cône 4 studs / 180°). Le client dessine l'arc avec la même valeur (`ctx.angle`).

## Système de combat et animations (document reçu le 2026-12-13)

Document complet : `docs/animations/systeme_animations_combat.md`. Écart avec le code, vérifié par recherche dans le dépôt et dans Studio :

- **Déjà en place** : secousse caméra (`VfxPlayer`, réglage `VfxShake`), traînée sur la lame (`TrailTip` / `TrailBase`), balayage du bras (`WeaponSwing`, 5 motifs), pose du bras (`VfxPose`), effets par arme en données (`WeaponVfx`), finishers (`FinisherEffects`), esquive (`MovementController`, touche A).
- **Absent** :
  - combo M1 de 3 à 5 coups : aujourd'hui un seul coup par cooldown (`CombatConfig.autoAttack`), sans fenêtre d'annulation ;
  - hitstop (pause à l'impact) : rien dans le code ;
  - temps d'impact (`Hit`) dans les données : les dégâts tombent au moment de l'attaque ;
  - `KeyframeSequence` / `AnimDef` : rien ; le mouvement est procédural (monstres `ModelPoses`, joueur `WeaponSwing`) ;
  - movesets par catégorie, ultimes en briques, arc de taille en croissant, débris : à vérifier, probablement absents.
- **Écart de chiffres corrigé le 2026-12-13** : le document dit désormais 324 armes (12 familles × 27).
- **Décisions à prendre** (`docs/questions_ouvertes.md`, questions 10 à 15) : rig (le joueur est déjà en R15, à confirmer), intensité des VFX, insertion d'une phase de combat dans le plan, effets des finishers, publication des animations.
- **Prochaine étape proposée** : tranche verticale Épées (document §11, étape A). Elle demande un accord avant de commencer.

## À faire, dans l'ordre

1. **Vérifier à l'œil** bâton, fléau, arbalète et arc en main, et le geste de compétence.
2. **Décider** : garder ou supprimer `ModelAnimator` (utilisé seulement pour l'aperçu statique) ; garder le `Highlight` de flash ou changer de style.
3. **Avant release** : vérifier `ServerStorage.AssistantWork` et `ServerStorage.Tests`.
4. **Polish** : erreurs `ContentId` (`203785492`, `77028082408668`) et `npc_mesh_missing` (`comptoir_h`, `noble_h`), déjà présentes avant ce travail.

## Contraintes connues

- **Captures Play** : la caméra scriptée n'est pas suivie. Au démarrage, le menu d'arrivée couvre la scène ; pour les tests, `PlayerGui.MainMenu.Enabled = false`.
- **`DebugEquipWeapon`** est une `RemoteFunction` : `RemoteClient.invoke`, pas `fire`. Le `refresh` (2 s) remet l'arme des données du joueur si elle diffère.
- `generate_animation` ne marche qu'avec un rig R15 : inutilisable pour les monstres.
- Erreurs `StudioAccessToApisNotAllowed` (DataStore) : normales en Studio.

## Décisions

- **Esquive (dash)** : touche **A**, disposition AZERTY (décidé par l'utilisateur le 2026-12-13). Déjà en place dans `MovementController` (`DASH_KEY = Enum.KeyCode.A`). Vérifié en Play : touche A, vitesse max 72,4 studs/s (impulsion prévue à 70). Le script n'existe que dans Studio, pas dans le dépôt : à exporter vers `src/client/controllers/` avant la release.
