# Rapport W12_T3_guide_studio : guide de validation Studio et index de la documentation

Date : 2026-12-18. Tâche documentaire : aucun fichier Lua modifié, aucun test Lune lancé (filtre sans objet).

## 1) Fichiers créés ou modifiés

Créés :
- `docs/guide_validation_studio.md` : guide de validation dans Roblox Studio (synchronisation Rojo sans écraser la place, drapeaux `features` un par un, checklist mobile, points à valider, décisions de design en attente).
- `docs/INDEX.md` : table des 75 fichiers `docs/*.md` d'origine, classés par thème (plus les deux nouveaux fichiers, soit 77 au total), avec une ligne de description chacun. Vérifié : aucun fichier omis.
- `docs/rapports_agents/W12_T3_guide_studio.md` : ce rapport.

Modifiés : aucun.

## 2) Résumé

- **Synchronisation** : option A (`rojo serve`, plugin Rojo, Connect) reprise de `docs/publication_mobile.md`, avec les garde-fous de `docs/sync_studio.md` : sauvegarde de la place, travail sur une copie de test, restauration de la minimap dans `src/` avant la synchronisation, objets Studio sans source dans le dépôt (WeaponVisuals, MonsterVisuals, Workspace.World, terrain) à ne jamais écraser.
- **Drapeaux** : les 14 entrées de `ServerConfig.features` sont décrites. Trois sont déjà à `true` (`cliffWalls`, `caveAmbience`, `music`). Pour chaque drapeau, le guide donne ce qu'il active (fichiers lus dans `src/`), un test en 3 étapes, ce qu'on doit voir, le signe d'échec et la façon de le désactiver. Points signalés :
  - `settingsScreen` n'est lu nulle part dans le code : l'activer ne change rien tant que le bouton « Réglages » de `Hud.lua` n'est pas posé.
  - `quests` : le commentaire de `ServerConfig.lua` dit que les appels `notify()` ne sont pas posés, alors que `docs/evenements_jeu.md` décrit le hub `GameEvents` déjà en place. À vérifier avant activation.
  - `monetisation` : à activer en dernier, uniquement après renseignement des `productId`, qui sont tous vides.
- **Mobile** : ouverture de l'overlay (4 appuis coin haut-gauche sur téléphone, F9 ou 5 clics sur PC), lecture de l'en-tête et des lignes, limites (erreurs serveur absentes de l'overlay).
- **Points à valider** : terrain et falaises, grottes, armures (chemin MeshPart), monstres et quadrupèdes, audio.
- **Décisions en attente** (chacune sourcée) : butin au-delà du niveau 150, rareté légendaire et pitié, puits d'économie marqués [À VALIDER], préavis des boss sous 0,9 s, trou de niveaux 24 vers 55, monétisation, conformité et mentions légales, seuils anti-triche.
- **Sécurité** : `docs/open_cloud.md` (section 12) indique qu'une clé a été collée dans le chat ; le guide recommande de la révoquer. Aucune clé n'est recopiée.

## 3) Lignes de branchement à faire par l'orchestrateur

Aucune. Ce lot ne touche à aucun fichier de code et n'a pas besoin d'être branché.

Action recommandée hors de ce lot : `docs/sync_studio.md` précise que la minimap doit être remise dans `src/` (fichier `backups/studio_export/src/client/ui/Minimap.lua`) avant toute synchronisation. Ce point est déjà traité dans le guide, mais il reste à faire dans le dépôt.

## 4) Résultats des commandes

- Vérification des liens : chaque `docs/*.md` (77 fichiers) est cité dans `docs/INDEX.md`. Aucun manquant.
- `lune`, `luau-lsp`, `stylua`, `selene` : non lancés, aucun fichier `.lua` modifié.
- Lecture du dépôt : `ServerConfig.features`, `src/server/init.server.lua`, `src/client/init.client.lua`, `tools/studio/smoke_test.luau`, `tools/studio/galerie_monstres.luau`, `tools/studio/installer_rigs.luau`, les `docs/*integration*.md`, `docs/diagnostic_mobile.md`, `docs/open_cloud.md` (sans les identifiants), `docs/conformite_roblox.md`, `docs/mentions_legales.md`, `docs/live_ops.md` et les sections « limites / à valider en Studio » des rapports d'agents.

## 5) Limites, points fragiles, à valider en Studio

- Tout le contenu du guide est une checklist. Aucun comportement n'a été vu dans Studio ni sur téléphone.
- Les descriptions de `INDEX.md` viennent des en-têtes et des premières lignes de chaque document, pas d'une lecture intégrale. Certaines formulations sont résumées.
- Le guide cite les noms d'API et chemins tels qu'ils figurent dans les documents et le code. Les noms d'API non vérifiés (`FilterStringAsync`, `GetChatForUserAsync`, `RobloxLocaleId`, `Sound.Looped`, `SoundGroup.Volume`) sont signalés comme tels.
- Le contenu du sous-dossier `docs/carte/`, `docs/monstres/`, `docs/audit/`, `docs/superpowers/`, `docs/vfx_sfx/` et `docs/captures/` n'est pas indexé, car la consigne couvre `docs/*.md` seulement.
