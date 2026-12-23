# Performance mobile et profil de qualité

Ce document décrit les cibles de performance, les budgets par préréglage, la manière de mesurer
dans Roblox Studio, et ce qui reste à valider. Rien de ce qui suit n'a été mesuré dans Studio :
les valeurs sont des points de départ à confirmer.

## Cibles

- PC : 60 images par seconde.
- Mobile (téléphone et tablette) : 30 images par seconde.
- Un appareil qui tombe sous 24 i/s en moyenne (mobile) ou 40 i/s (PC) pendant 5 s descend d'un
  cran de qualité. Il remonte après 30 s stables au-dessus du seuil plus 12 i/s.

## Préréglages

Les valeurs viennent de `src/shared/data/QualityPresets.lua`. Les budgets de Parts du plateau
viennent de `PerfBudget.partBudget` (plafond du préréglage × part de la zone).

| Préréglage | Végétation | Portée | Particules | Ombres | Rayons | Bloom | PNJ animés | Effets simultanés | Cadence | Parts plateau |
|------------|-----------:|-------:|-----------:|:------:|:------:|------:|-----------:|------------------:|--------:|--------------:|
| tres_bas   | 0,25       | 0,5    | 0,3        | non    | non    | 0,3   | 4          | 6                 | 30      | 600           |
| bas        | 0,5        | 0,7    | 0,5        | non    | non    | 0,5   | 8          | 10                | 30      | 1200          |
| moyen      | 0,8        | 0,85   | 0,75       | oui    | non    | 0,8   | 12         | 16                | 60      | 2000          |
| haut       | 1          | 1      | 1          | oui    | oui    | 1     | 16         | 32                | aucune  | 3000          |

Budgets de Parts par zone du plateau (`PerfBudget.partBudget`) :

| Préréglage | Forêt dense | Forêt claire | Prairie | Champs | Capitale |
|------------|------------:|-------------:|--------:|-------:|---------:|
| tres_bas   | 240         | 150          | 120     | 60     | 120      |
| bas        | 480         | 300          | 240     | 120    | 240      |
| moyen      | 800         | 500          | 400     | 200    | 400      |
| haut       | 1200        | 750          | 600     | 300    | 600      |

Les zones inconnues reçoivent le budget « champs » par prudence.

## Fonctionnement

- `QualityProfile.detect` choisit le préréglage de départ : PC en « haut », tactile en « bas » ;
  une mémoire inférieure à 2 Go descend d'un cran ; un écran dont la plus petite dimension est
  sous 500 px et des FPS moyens sous 20 donnent « très bas ». Un choix explicite du joueur gagne
  toujours.
- `PerfMonitor` mesure les FPS sur les 90 dernières images, sans allocation par image. Une image
  plus longue que 0,5 s compte comme une image à 2 i/s, pour qu'une pause ne fausse pas la moyenne.
- `QualityController` relit ces FPS chaque seconde et appelle `QualityProfile.adapt`. Un seul cran
  peut changer à la fois, et deux changements sont espacés d'au moins 20 s. La zone morte entre le
  seuil et le seuil plus 12 i/s évite les allers-retours.
- Quand le joueur fixe un préréglage, l'adaptation automatique est désactivée.
- L'effet « rayons de soleil et bloom » passe par l'attribut `QualiteEffets` du joueur, que
  `LightQualityController` lit déjà : « haute » si le préréglage a des rayons, « basse » sinon.
  Le menu peut toujours changer cet attribut ; le contrôleur ne le réécrit qu'au prochain
  changement de préréglage.
- Le plafond d'images n'est pas imposé par Roblox : `QualityController.shouldSkipFrame()` indique
  si l'image doit être sautée, et l'appelant espace ses mises à jour en conséquence. Il doit être
  appelé une seule fois par image.

## Ce qui n'est pas fait, et pourquoi

- Le niveau de qualité des paramètres Roblox (`UserGameSettings.SavedQualityLevel`) n'est pas
  modifié. Cette valeur est enregistrée dans les réglages du joueur et n'est pas pilotée par le
  jeu ; la forcer changerait le réglage de l'utilisateur hors de son contrôle.
- La détection de la mémoire disponible n'a pas d'API sûre dans ce projet : `memoryMb` reste
  absent, et la règle correspondante ne s'applique pas tant qu'une mesure fiable n'existe pas.

## Pourquoi StreamingEnabled n'est pas activé automatiquement

`StreamingEnabled` retire du client les morceaux du monde éloignés de la caméra, ce qui réduit
fortement le nombre de Parts. Il n'est pas activé dans ce projet parce que le code existant
suppose que le client voit tous les morceaux du monde : les PNJ sont retrouvés dans `Workspace.Npcs`,
le décor du plateau et les ponts sont recherchés par nom ou par tag, et les contrôleurs de vie
ambiante supposent que leurs cibles sont présentes. Avec le streaming, ces éléments peuvent être
absents hors de la portée, et le monde peut se comporter différemment de ce qui a été vérifié. Un
essai non surveillé risque de casser le monde.

Procédure de test recommandée, dans une copie du lieu :

1. Dupliquer le lieu et y activer `Workspace.StreamingEnabled`, sans toucher au lieu principal.
2. Ajuster la portée de streaming (`StreamingTargetRadius`, `StreamingMinRadius`) et noter les
   valeurs testées.
3. Parcourir le plateau, la capitale et les grottes. Vérifier que les PNJ apparaissent, que la
   ronde ne se fige pas, que le décor reste en place et que les effets ne tournent pas dans le vide.
4. Lire la Console de développement (menu Vue) : aucune erreur ne doit venir des contrôleurs.
5. Refaire le parcours sur un appareil mobile ou dans l'émulateur d'appareil de Studio, et
   comparer les FPS et le nombre de Parts.
6. Ne basculer la valeur dans le lieu principal que si toutes les étapes précédentes passent.

## Décision StreamingEnabled (technique, 2026-12-22)

État mesuré (`execute_luau`, Edit) : `StreamingEnabled = false`, `StreamingTargetRadius = 1024`, `StreamingMinRadius = 64`,
8 024 instances dans Workspace dont 832 Models, aucun Model de `World` en mode de streaming particulier (5 ailleurs).

**Décision : ne pas l'activer dans le lieu principal pour l'instant ; l'activer dans une copie après les correctifs
ci-dessous.** Raisons : (1) le monde local fait 3 072 studs de côté et 4 967 parts de décor : le client le porte déjà sans
streaming, le gain principal vient des triangles (arbres et maisons) et des ombres, traités par LOD et propriétés ;
(2) huit contrôleurs supposent un monde complet (liste ci-dessous) ; (3) SLIM, la voie recommandée pour garder le lointain
visible, exige un lieu publié avec Team Create, et ce que l'agent ne peut ni vérifier ni publier.

Réglages (cycle 2, d'après les guides Roblox `streaming.md` et `techniques.md`, qui remplacent mes valeurs du cycle 1) :
`StreamingEnabled = true`, `StreamingMinRadius = 64`, `StreamingTargetRadius = 1024`, `StreamOutBehavior = Opportunistic`,
`StreamingIntegrityMode = PauseOutsideLoadedArea`, `ModelStreamingBehavior = Improved`, `PredictiveStreamingMode = Enabled`,
`EnableSLIMAvatars = Enabled`. Models des PNJ en `Atomic` (déjà fait, `NpcService.lua:622`) ; coffres en `Atomic`.
Cinématiques : charger la zone avant d'envoyer l'ordre. Le détail et les correctifs prêts à coller sont dans
`docs/streaming_correctifs.md` ; le test `tests/StreamingAudit.spec.lua` échoue si un script client lit `Workspace.<Nom>`
sans tolérer l'absence.

Scripts clients qui supposent tout chargé, et correctif de chacun (propriétaire entre parenthèses ; la liste à jour et les
correctifs exacts sont dans `docs/streaming_correctifs.md`, ce tableau date du cycle 1) :

| Fichier:ligne | Hypothèse | Correctif |
|---|---|---|
| `NpcIdleController.lua:54`, `NpcMarcheController.lua:265`, `NpcVoiceController.lua:82` (pnj) | `Workspace.Npcs` complet, `PrimaryPart` et articulations présents | PNJ en `Persistent` côté serveur ; `WaitForChild` borné sur `HumanoidRootPart` ; abonnement à `Npcs.ChildAdded` |
| `CombatController.lua:157/211`, `CombatFx.lua:255`, `MonsterVisuals.lua:215/392` (monstres) | cible du combat toujours présente | monstres `Atomic` ; `nil` toléré quand la cible sort de la portée ; arrêt du suivi à `AncestryChanged` |
| `NightLightsController.lua:274-303` (lumière) | un seul balayage de `World:GetDescendants()` au démarrage, `known[]` qui grossit | `CollectionService:GetInstanceAddedSignal` sur un tag, `known` en table faible |
| `ChestController.lua:64-96` | `PrimaryPart:Wait()` sans fin sous streaming non atomique | `WaitForChild` avec délai, abandon silencieux ; `tweened` en table faible |
| `LocalTerrainSampler.lua:73/113` (hud) | relevé du relief par rayons sur tout le monde | relever au démarrage depuis les données (`LocalMapData`) plutôt que par rayons, ou après `RequestStreamAroundAsync` sur chaque case |
| `Cinematic.lua:85/194`, `CinematicPlayer` | caméra libre dans un monde chargé | `RequestStreamAroundAsync` sur le premier et le dernier point de chaque plan |
| `MapAnimController.lua:98`, `BridgeAnimator.lua:201` | balayage par tag | déjà compatible : les entrées d'un élément déchargé sont libérées au rafraîchissement suivant |
| `VegetationController.lua:409/427` | rayons et `GetPartBoundsInRadius` autour de la caméra | compatible (ne lit que le proche) |
| `SfxController.lua`, `MusicController.lua:114` | balayage initial puis `DescendantAdded` | compatible ; le dossier `Greybox` doit être `Persistent` |

Plan de test (copie du lieu, mode Test, PC puis émulateur mobile) : (1) apparition en ville de départ et dans les deux
autres, sans chute ; (2) traversée à pied Anse vers Mareval : PNJ, ponts, lanternes de nuit, coffres ; (3) combat contre un
monstre à la limite de portée ; (4) cinématique d'ouverture ; (5) carte : relief complet ; (6) Console : aucune erreur de
contrôleur ; (7) FPS et mémoire avant/après avec `tools/studio/audit_rendu.luau` relancé aux six points de vue.

## Audit du rendu : procédure rejouable

Tout chiffre de rendu vient de scripts de `tools/studio/` ; aucun ne modifie la scène sauf `audit_corriger.luau`.

1. `python tools/studio/audit_gen.py` assemble `audit_rendu.luau` (table de triangles issue de `art/export/carte/inventaire.json`
   et de `Lib.TRIS`, plus `audit_corps.luau`). L'exécuter avec `execute_luau` (Edit) : lecture seule.
   Le script mesure, depuis les trois villes et trois points de route (8 directions), les parts, triangles, ombres et
   modèles dans la portée de 450 studs et le champ de 100 degrés ; il liste les 20 entités les plus lourdes, les propriétés
   inutiles et les lumières à ombres. Les triangles sont ceux des manifestes, non ceux du moteur (l'API n'en donne pas).
2. `audit_corriger.luau` (`APPLY = false` pour simuler) pose `CastShadow`, `CanTouch`, `CanCollide`, `CanQuery` et la fidélité
   de collision aux valeurs minimales ; l'état d'origine est gardé dans les attributs `TechAvant*` ;
   `audit_annuler.luau` le restaure. Les modèles à `Humanoid` ne sont jamais touchés.
3. LOD : `lod_usage.luau` et `lod_usage_villes.luau` relèvent les exemplaires posés ; `python tools/studio/lod_plan.py --copier`
   produit `art/export/carte_lods/plan.json` (modèles, triangles, lots de moins de 14 Mo) et copie les GLB LOD1 ;
   `lod_compare_blender.py` et `lod_compare_planche.py` produisent la comparaison visuelle (`art/preview/carte_lods`).
   Rien n'est envoyé à Roblox : l'envoi et le contrôleur d'échange LOD sont à la charge du pilote.

## SLIM ou LOD1 (cycle 2)

SLIM (`Model.LevelOfDetail = SLIM`) fabrique dans le nuage des représentations légères à plusieurs niveaux de détail, que le
moteur affiche à la place des modèles sortis de la zone chargée, et à courte portée quand c'est moins coûteux. Conditions
(guide `slim.md`) : `StreamingEnabled` obligatoire (sans lui le rendu reste classique) ; lieu enregistré sur Roblox et Team
Create actif ; transcodage de 1 à 2 minutes à la première publication. Limites : modèles statiques, pièces ancrées, pas de
Humanoid, d'animation, de ParticleEmitter ni de modification à l'exécution ; à regrouper en modèles voisins (des milliers de
petits modèles SLIM nuisent) d'une emprise de quelques dizaines de studs. En Edit on ne peut que poser la propriété : l'effet
se juge en jeu publié (teinte de débogage `SlimTintMode`). Beta : peut être absente de ce lieu. Mesuré ici : l'énumération
`ModelLevelOfDetail.SLIM` existe, 1 022 modèles sont en `Automatic`, aucun en SLIM.
Contre LOD1 : pas d'envoi d'assets, pas de contrôleur d'échange, pas de défaut de toit ou de cheminée, mais dépendance au
streaming, à une publication et à une beta que l'agent ne peut pas vérifier hors ligne.

## Procédure de mesure dans Studio

Les mesures sont faites en mode Test, pour un PC puis pour un appareil mobile (ou son émulateur).

1. Ouvrir la Console de développement (menu Vue) pour lire les avertissements `[RobloxForge]`.
2. Ouvrir les statistiques (menu Vue) pour suivre les FPS, le temps d'image et le nombre de Parts.
3. Ouvrir le MicroProfiler (menu Vue) pour repérer les blocs les plus longs pendant une
   séquence chargée : végétation, PNJ, effets visuels, animation de la carte.
4. Pour relever le préréglage choisi, ajouter temporairement une ligne d'affichage dans une copie
   du lieu (`QualityController.current()` et `PerfMonitor.fps()`), sans la committer.
5. Relever pour chaque préréglage : FPS moyens sur 60 s, nombre de Parts du plateau, temps
   passé dans la végétation et les PNJ. Comparer aux cibles de la section « Cibles ».

## Ce qui reste à mesurer ou à valider

- Le coût réel de la végétation à 0,25, 0,5 et 0,8 de densité, sur le plateau et dans la
  capitale. Les budgets de Parts ci-dessus ne sont pas encore appliqués au générateur du plateau.
- Les seuils de 24 et 40 i/s, et la marge de 12 i/s : à confirmer sur un vrai téléphone.
- La présence de `UserInputService:GetPlatform()` et les valeurs de son énumération selon les
  plateformes. Le repli sur l'entrée tactile est utilisé quand l'API manque.
- Le conflit possible entre l'attribut `QualiteEffets` écrit par le contrôleur et le choix fait
  dans le menu : le menu gagne jusqu'au prochain changement de préréglage.
- L'effet réel des ombres coupées sur les téléphones d'entrée de gamme.
- `bloomScale` n'est pas encore lu par `LightQualityController`, qui garde ses valeurs fixes.
- Les effets de `VfxPlayer` ne lisent pas encore `maxVfxSimultaneous` ; l'équilibrage reste à
  faire.

## Budget des créatures sur téléphone (cycle 3, technique)

Plafonds à respecter par « population » (PNJ), « faune » (animaux) et « bestiaire »/« monstres » (monstres). Ils
s'ajoutent au budget de scène des villes (250 000 triangles, 200 ombres, pire des 8 directions) : les créatures
comptent dans ces totaux. Le palier « bas » est celui du téléphone d'entrée de gamme ; « haut » est le PC.

| Type | Mesuré | Plafond « bas » | Plafond « haut » |
|---|---|---|---|
| PNJ en corps modulaires (42) | Mesure de « population » : 6 594 triangles et 39 MeshParts en moyenne (mon estimation de 3 000 était fausse de moitié) | Par PNJ : 8 300 triangles et 48 pièces au plus. 8 assemblés à la fois dans 100 studs, soit environ 53 000 triangles et 312 pièces. Les autres restent en forme simple (`NpcOutfit`) | 20 assemblés (environ 132 000 triangles) |
| Animaux (37) | Manifeste faune, 12 espèces : 579 à 1 556 triangles, 17 à 37 pièces | Par animal : 1 800 triangles, 40 pièces. 12 vivants dans 150 studs (environ 21 600 triangles, 480 pièces), animation coupée au-delà de 80 studs, sans ombre | 30 animaux, ombre pour les 6 plus proches |
| Monstres | Manifeste monstres_v2 : 2 908 à 3 464 triangles et 24 à 38 pièces (hors boss) ; boss 3 979 et 4 582 | Par monstre : 6 000 triangles, 64 pièces ; boss 10 000. 6 monstres affichés plus 1 boss | 16 monstres, 2 boss |
| Total créatures visibles | Somme des lignes ci-dessus | 112 000 triangles, 1 200 pièces, 6 ombres portées par des créatures (hors boss) | 250 000 triangles |

Conséquence : sur le palier bas, les créatures prennent près de la moitié des 250 000 triangles de scène. Le décor en vue
doit donc tomber à 140 000 triangles environ, ce que seuls le LOD des arbres et SLIM permettent aux villes (Anse
mesurait 264 197 sans créature). Plafonds par modèle dans `PerfBudget.creatureLimits` ; les manifestes faune et
monstres_v2 sont vérifiés par `tests/BudgetCreatures.spec.lua` (le PNJ ne l'est pas : pas de manifeste de triangles).

Règles associées :
- Les pièces de moins de 1,2 stud (cheveux fins, accessoires, queues) ont `CastShadow = false` ; seuls corps et
  tenue portent l'ombre, et pas plus de 4 pièces par PNJ.
- Un PNJ ou un animal hors du rayon n'est pas animé (pas de `Heartbeat` par créature : une seule boucle partagée,
  qui traite au plus 150 pièces par image sur le palier bas).
- Au-delà du plafond, on garde le plus proche et on retire les autres (`Destroy` ou `Parent = nil`, jamais
  seulement invisibles) ; les 42 PNJ ne sont pas tous assemblés en même temps hors streaming.
- Une créature = au plus 1 `Humanoid` ; un PNJ de décor n'en a pas. Aucun `ParticleEmitter` par créature ordinaire.
- À mesurer avant de figer les plafonds PNJ : triangles par pièce de `ServerStorage.Assets.Pnj` (non fait, les
  assets ne sont pas dans le dépôt) et image CPU avec 14 PNJ + 12 animaux (nécessite un test en jeu).
