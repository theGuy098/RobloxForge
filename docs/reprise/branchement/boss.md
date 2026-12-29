# Premier boss : la Cave qui respire

**Le pilote peut-il allumer dans `tranche` ?** Oui pour `dungeons` et `bossTelegraph`, **ensemble** (sans le second, le joueur ne voit pas les zones du Dormeur). `bossEchelle` : seul l'ancien monde le lit (`WorldService.lua:989`), l'allumer ici ne change rien (la montée à plusieurs est toujours active en donjon). Essai dans une copie de la place : rien n'a été vu dans Studio.

**Fait par le pilote** : `ServerConfig.profiles.tranche.features` : `"dungeons", "bossTelegraph",`. Pour jouer à plusieurs, ajouter aussi `"social"` : sans groupe, chacun descend dans sa propre Cave. Rien dans les `init`.
`dungeons` ouvre aussi les Souterrains de la Sylve et les Galeries du Phare, et fait compter le chapitre 2 sur le donjon.

**Corrigé**
- Les zones au sol étaient datées avec `os.clock` : le client les effaçait aussitôt. Horloge serveur partagée.
- Zones posées sur le dos du boss ou d'un joueur ; zones d'une phase finie encore dessinées.
- Barrière de niveau : ouvrir la Cave demande le niveau 8 (`def.levelMin`) ; rejoindre son groupe reste permis.
- Arcs : visibles dès le réveil, autour du corps entier, le 3e se vide quand il se rendort.
- Sans modèle installé, le boss est une masse ronde et non un bloc.
- Combat : `healthSeconds` 130 -> 60. Simulé à niveau égal : 121 s seul, 91 s à trois (Histoire), 126 / 94 s (Normale). La visite entière passe de 19 à 17 min.

**Tests** : `DungeonDormeur DungeonService DungeonRegles DungeonSimulation DungeonAbus DungeonGen BossPhases BossScaling BossTelegraphPlan Telegraph BarresVivantes BossMondeServeur`, tous verts. Après branchement : `FeatureFlags WiringStatic RemotesCroises DemarrageEssai`.

**À regarder dans Studio**
1. Les trois pierres sous le moulin (-2864, 4992) : au sol et accessibles (sinon elles vont à -600, 7055, ou attendent le terrain).
2. Le modèle `rongeur_gris_creme` dans `ReplicatedStorage.MonsterVisuals` (installateur des rigs de fiches), taille x9.
3. Les arcs : sens des rubans, lisibles sur téléphone ; les zones au sol, visibles et au bon endroit.
4. Mourir puis revenir ; couper la connexion puis revenir.

**Non testé** : `DungeonLocalHost` et les contrôleurs client (pas de Roblox ici). Les durées supposent les dégâts de référence : avec une bonne arme, le combat sera plus court.
