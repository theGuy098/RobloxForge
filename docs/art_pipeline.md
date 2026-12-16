# Pipeline artistique (phase A) : outils, méthode, plan

Document de passation pour la phase A (prévue avec Opus 5.5). À relire avant toute production 3D, VFX ou animation.

## 1. État des outils (vérifié le 2026-12-09)

| Outil | État | Rôle |
|---|---|---|
| Blender 5.3 | installé, **testé** : s'exécute en ligne de commande (`blender --background --python script.py`) et exporte en glTF et FBX | Modélisation par script (bpy) de bâtiments phares, armes, armures, monstres |
| Krita | installé | Textures peintes, icônes, cartes |
| Rojo 7.7.1 + plugin Studio | installé | Synchronise le code et les modèles `.rbxm` / `.rbxmx` du dépôt |
| VFXEditor (plugin) | installé (`%LOCALAPPDATA%\Roblox\Plugins`) | Édition d'effets |
| Studio MCP officiel de Roblox | **connecté et testé le 2026-12-09** (outil `list_roblox_studios`, `execute_luau`, `screen_capture`, `start_stop_play`) | Voir section 2 : outil clé de la phase A |
| Effect Designer Suite | **action humaine** (Creator Store, connexion Studio requise) | Effets visuels |
| Serveurs MCP tiers (robloxstudio-mcp, etc.) | **volontairement non installés** : paquets externes non audités | Le MCP officiel couvre le besoin |

Aucun plugin « génère toute la carte » gratuit et fiable n'a été trouvé. Des plugins de terrain existent (TerrainSuite, Atlas Studio, listés sur le DevForum, qualité et licence non vérifiées) : ils servent de base, pas de solution complète.

## 2. Le Studio MCP officiel : ce qu'il permet

Page : `create.roblox.com/docs/studio/mcp`. À activer dans Studio : Assistant, « Manage MCP Servers », « Enable Studio as MCP server » (ou « Quick connect » vers Claude Code). Commande manuelle Windows : `cmd.exe /c %LOCALAPPDATA%\Roblox\mcp.bat`.

Outils utiles à la phase A :
- `execute_luau` : exécute du Luau dans Studio (Edit, Client, Server). C'est ainsi qu'on **construit** : terrain (`Terrain:FillBlock`, `WriteVoxels` avec du bruit), bâtiments assemblés par générateur, végétation, éclairage.
- `generate_procedural_model` : objet 3D en primitives, avec images de référence. `generate_mesh` : mesh texturé par IA à partir d'un texte. `generate_material` : variante de matériau. `generate_animation` : animation R15 à partir d'un texte (10 s max). `generate_avatar`.
- `screen_capture` : **boucle de revue visuelle** (caméra réglable, vidéo en playtest). Indispensable pour juger la qualité.
- `search_asset` / `insert_asset` : Creator Store (usage ponctuel, voir section 6).
- `get_console_output`, `start_stop_play`, `character_navigation` : tests en jeu.
- `save_place` : enregistre sans publier.

Limites à garder en tête : la qualité des générations IA n'est **pas vérifiée** ; les conditions d'usage et le coût éventuel sont à contrôler (question ouverte 26) ; les clients connectés peuvent modifier le lieu ouvert (ne connecter que Claude Code).

**Connexion** : opérationnelle depuis une session démarrée après la mise à jour de l'app. La liste d'outils a grandi : `generate_scene`, `generate_texture`, `segment_mesh`, `video_capture`, `open_cloud_invoke` (import d'assets Blender via Open Cloud), `create_skill`, plus des skills Roblox (`list_roblox_skills` : `rbx-import-asset`, `rbx-generate-animation`, `rbx-perf-profiling`, `rbx-device-simulator-lua`…). **Premier acte de la phase A** : lister et lire ces skills, puis tester `generate_scene` et `generate_mesh` sur un asset d'essai avant de produire en masse. Les voies B et C restent le plan B.

**Constats de test** : `screen_capture` fonctionne aussi pendant une partie (viewport client) ; `execute_luau` agit sur Edit, Client ou Server ; le lieu ouvert doit être publié pour MemoryStore et l'accès aux API pour les DataStores.

## 3. Quatre voies de production

**Voie A : procédural dans Studio (via `execute_luau`).** Terrain, routes, rivières, végétation, villages, remparts, intérieurs simples. Bruit à graines fixes (reproductible), variations par paramètres (couleurs, volumes, jardins, arbres).

**Voie B : Blender par script, puis import.** Pour les bâtiments phares (cathédrales, forteresses, tours), les 312 armes, les 108 armures, les monstres. Scripts `bpy` versionnés dans `art/blender/`, export glTF/FBX dans `art/export/`. Import : 3D Importer de Studio (manuel, dépend de toi) ou API Open Cloud Assets (une requête HTTP, **clé d'API que tu crées toi-même** ; je ne saisis jamais de clé). Attention : l'API accepte surtout les FBX/glTF ; les fichiers de mesh bruts modifiés hors Studio peuvent échouer.

**Voie C : fichiers dans le dépôt via Rojo.** Les modèles assemblés en `.rbxmx` (XML) sont synchronisés sans passer par Studio : plan B si le MCP reste indisponible.

**Voie D : génération IA de Studio** (`generate_mesh`, `generate_procedural_model`) pour du décor secondaire ou des ébauches, jamais pour les pièces phares sans validation visuelle.

## 4. Méthode de production (qualité premium)

0. **Bible artistique d'abord** (sans elle, tout est incohérent) : palette par continent, langage de formes (proportions, silhouettes), matériaux, échelle (1 stud ≈ 0,28 m), règles d'éclairage et d'ambiance, références. Livrable validé par le créateur.
1. **Brief** par lot (ex. « Valdrenne, capitale ») : liste des bâtiments, rôles, taille, niveau de détail.
2. **Blocage** (volumes bruts), vérification de l'échelle et du parcours joueur dans le prototype gris.
3. **Détail** : toitures, balcons, enseignes, intérieurs, usure, éclairage local.
4. **Revue** : `screen_capture` à plusieurs heures du jour, comparaison à la bible, test sur mobile.
5. **Validation du créateur** par lot, puis intégration.

Règles : **chaque bâtiment principal est unique** ; les maisons de village partagent un kit modulaire (3 à 6 gabarits) avec variations de couleur, de toiture, de jardin, d'arbres ; pas de copier-coller visible à moins de 100 studs.

Rythme réaliste : plusieurs semaines, lots d'une quinzaine d'assets, un point de validation par lot.

## 5. Terrain et végétation animée

- Relief : bruit multi-octaves + masques de biome ; falaises, vallées, plateaux, cours d'eau. Matériaux de terrain mélangés, pas de sol uniforme.
- Herbe : décoration de terrain native de Roblox, vent global (`Workspace.GlobalWind`) à valider en prototype.
- Buissons et feuillages animés : petits mouvements de rotation pilotés **côté client**, par lots, désactivés au-delà d'une distance et en qualité basse. À mesurer sur mobile **avant** de généraliser (budget de coût par frame à fixer).
- Streaming activé sur toute la carte (voir bible du monde). Risque de précision au-delà de ~100 000 studs : prototype prévu en phase 10.

## 6. Creator Store

Pas de dépendance : tout doit pouvoir être produit sans lui. Usage ponctuel autorisé pour Claude (sons, petits props) **après** vérification de l'auteur, de la licence et de l'absence de scripts cachés (les modèles du Creator Store peuvent contenir du code malveillant : inspecter et supprimer tout script inséré).

## 7. Effets visuels (VFX)

- **Architecture** : un lecteur d'effets unique côté client, piloté par des **données** (une définition par compétence : émetteurs de particules, traînées, faisceaux, lumières, sons, durée). Aucune compétence ne contient son propre code d'effet.
- **Trois niveaux** : (1) attaques de base : traînée d'arme et petit impact ; (2) compétences : effet thématique court ; (3) **ultimes** : séquence poussée avec couleurs et symboles propres à l'élément et à l'arme.
- **Thèmes** : feu, glace, foudre, vent, eau, nature, ombre, lumière, etc. Une palette et un jeu de particules par thème, déclinés par arme.
- **Contraintes** : réutilisation d'objets (pool), plafond de particules par client, trois niveaux de qualité (mobile en basse), effets déclenchés par le serveur (événement léger) et rendus par le client.
- Outils : plugins VFXEditor et Effect Designer Suite pour concevoir, puis export vers les définitions de données.
- Volume : un effet de base par catégorie d'arme, un par compétence, un par ultime. Planifier par lots, comme les modèles.

## 8. Animations

- À produire : combat par catégorie d'arme, fabrication (forge, couture, alchimie, cuisine, soin), usage de consommables, **ouverture d'un livre de classe** (séquence complète : livre, lumière, symboles, transformation).
- Outils : éditeur d'animation intégré de Studio, `generate_animation` pour les bases R15, animation procédurale en Luau (mouvements d'articulations pilotés par code) pour les gestes simples. Moon Animator 2 est exclu (payant).
- Toute animation est déclenchée par un identifiant en données, jamais codée en dur.

## 9. Budgets (à fixer par prototype avant de produire en masse)

Nombre de pièces et de triangles par bâtiment phare et par maison, mémoire de textures, nombre d'émetteurs simultanés, coût de la végétation animée. Cible : jouable sur mobile milieu de gamme. Les chiffres seront mesurés en phase G puis figés dans ce document.

## 10. Recommandations

1. Réserver l'IA générative aux ébauches et au décor secondaire ; les bâtiments phares et les armes viennent de scripts Blender revus un par un.
2. Fixer la bible artistique et les budgets **avant** de produire.
3. Soigner l'éclairage, l'atmosphère, le ciel et le post-traitement : c'est ce qui rend « premium » à moindre coût.
4. Tester sur mobile dès le premier lot.
5. Envoyer la vidéo de référence des bâtiments avant la phase A.
6. Ne rien supposer de la qualité d'un outil : toujours une capture et une revue.
