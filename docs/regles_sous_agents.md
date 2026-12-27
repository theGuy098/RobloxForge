# Règles des sous-agents (à lire en entier avant toute action)

Huit agents travaillent en même temps dans ce dépôt, avec un pilote qui relit, teste, synchronise et sauvegarde.
Ces règles priment sur tes habitudes. Un rapport qui les ignore est refusé.

## 1. Le projet

- Jeu Roblox « Orrevane », MMO RPG médiéval-fantastique en français. Dépôt Rojo : `C:\Users\Utilisateur\Documents\RobloxForge`.
- Code : `src/client`, `src/server`, `src/shared`, en Luau `--!strict`. Logique pure dans `src/shared/logic`, contenu dans `src/shared/data`.
- Il n'existe **aucun commit Git** : rien ne peut être restauré par `git checkout`. Sauvegarde du départ : `.claude/sauvegardes/avant_boucle_2026-12-21_2105.tgz`.
- Le joueur principal teste sur **téléphone en paysage**. Un effet superbe qui rame sur mobile est un échec.
- Documents de référence à consulter selon ta zone : `docs/direction_artistique.md`, `docs/bible_monde.md`, `docs/bible_ui.md`, `docs/performance_mobile.md`, `docs/glossaire.md`.

## 2. Interdits absolus

1. Publier (`SavePlaceAsync`, Open Cloud sur la place, bouton Publier) ou sauvegarder la place (`save_place`).
2. Lancer Play (`start_stop_play`) : Studio est bloqué par une fenêtre d'avertissement, un appel le fige davantage.
3. Démarrer, arrêter ou configurer Rojo ; toucher à `default.project.json` ou `fusion.project.json`.
4. Commit, push, stash, reset ou toute commande Git qui écrit.
5. Modifier un fichier hors de ta liste. Si c'est nécessaire, décris le changement exact dans ton rapport (« Demandes au pilote »).
6. Supprimer un fichier, un dossier ou des modèles Studio que tu n'as pas créés pendant ta tâche. Sauf autorisation écrite dans ta consigne.
7. Écrire une clé d'API, un jeton ou une donnée personnelle dans un fichier. Lire `.env` ou un fichier d'identifiants.
8. Envoyer des assets à Roblox (Open Cloud, `upload_image`, `generate_*`) : ces envois sont permanents. Prépare les fichiers et demande au pilote.
9. Insérer des modèles de la Creator Store ou reprendre un nom, un lieu ou un personnage d'un autre jeu.
10. Lancer d'autres sous-agents, ou arrêter un processus que tu n'as pas démarré.
11. Affaiblir ou supprimer un test pour le faire passer. Un test devenu faux à cause d'un choix demandé se signale, avec la correction proposée.

## 3. Studio (partagé par tous)

- `studio_id` : `127bcce1-4d94-4e11-b872-3c3b994a4767`, `datamodel_type` : `Edit`. Charge les outils avec ToolSearch.
- **Verrou obligatoire, avec file d'attente.** Onze agents partagent Studio ; n'utilise plus `mkdir` ni `rm` toi-même :
  - prépare d'abord TOUT ton script, dans un fichier ;
  - `bash tools/verrou_studio.sh prendre <ton nom>` (délai de l'appel : 600000 ms). La commande attend ton tour jusqu'à 9 minutes. Code 3 : ce n'est pas encore ton tour, relance la même commande, ta place est gardée ;
  - `bash tools/verrou_studio.sh rendre <ton nom>` dès la fin, 5 minutes au plus. À 6 minutes le verrou t'est retiré ;
  - ne fais pas de boucle d'attente avec de petits appels, cela gaspille le quota. S'il te reste du code à écrire, écris-le avant de prendre ton tour ;
  - une lecture seule rapide, sans caméra ni objet créé, peut se faire sans verrou.
- Studio suit les fichiers du dépôt en direct (Rojo), sauf coupure. Avant de conclure, compare la longueur de `.Source` à ton fichier ; si elle diffère, préviens le pilote dans ton rapport et essaie avec une copie. `require` garde l'ancien code en cache : clone le module avant de le charger.
- Objets d'essai dans un dossier `_Test_<ton nom>`, détruit avant de rendre le verrou. Aucun reste dans `Workspace`.
- Lots de 200 instances au plus par appel, avec `task.wait()`.
- `screen_capture` : `capture_id` de la forme `ScreenCapture_<numéro>`, dans la plage de ta consigne. Regarde vraiment l'image et décris ce que tu vois, défauts compris.
- Toute modification faite dans Studio doit être reproductible : un script `.luau` dans `tools/studio/` ou `tools/monde_gen/`, relançable sans doublon.

## 3 bis. Chercher avant de créer (demande de l'utilisateur)

Dès qu'il manque quelque chose au jeu (modèle, système, donnée, quête, texte), cherche d'abord s'il existe déjà :
1. le dépôt : `src/`, `art/export`, `art/blender`, `assets_src/`, `tools/`, `docs/` ;
2. la copie du GitHub lié : `C:/Users/Utilisateur/Documents/RobloxForge_git` (lecture seule) ;
3. l'ancienne version : `C:/Users/Utilisateur/Documents/RobloxForge_ancienne_version` (lecture seule) ;
4. la version 92 de la place : `.claude/sauvegardes/place_v92.rbxl`, lisible hors ligne avec `@lune/roblox`.
Reprends et améliore ce que tu trouves. Ne recrée que ce qui n'existe nulle part, et dis dans ton rapport où tu as cherché.

## 4. Qualité du code

- `--!strict`, types explicites aux frontières, pas de `any` ajouté pour faire taire une erreur.
- Aucun nombre magique isolé : une constante nommée, avec l'unité et la raison en commentaire court.
- Textes visibles par le joueur : clés dans `Strings.lua` **et** `StringsEn.lua`. Ces deux fichiers sont partagés : relis juste avant, une seule insertion avec Edit, jamais de réécriture complète.
- Toute connexion a sa déconnexion ; toute instance créée a sa destruction ; pas de boucle `while true` sans condition d'arrêt.
- Le serveur décide, le client affiche. Aucune règle de jeu ni récompense côté client.
- API Roblox : appelle `get_best_practices` et le skill Roblox adapté avant d'écrire. Aucune API dépréciée, aucune API inventée ; en cas de doute, cherche la documentation.
- Roblox n'accepte pas de shader personnalisé. « Shader » veut dire ici : Lighting, Atmosphere, effets d'écran, SurfaceAppearance, matériaux, Beam, dégradés d'interface.
- Changements ciblés. Ne reformate pas et ne renomme pas ce que tu ne corriges pas.

## 4 bis. Deux mondes, une seule source pour les villes

- La place contient un monde local de 3072 studs. `ContinentData` décrit un continent de 132 km qui n'y existe **pas** : ses coordonnées tombent dans le vide (seule exception de sol : `aureval`, par hasard).
- Le continent n'est chargé que si `Workspace.World` porte l'attribut `Continent`.
- Pour toute position de ville, passe par `src/shared/logic/WorldPlaces.lua` (`cities(isContinent)`, `byId`, `span`). N'utilise plus `ContinentData.cities` directement dans du code neuf.

## 5. Budget mobile

- Paliers de qualité existants (`QualityProfile`, `QualityPresets`, `QualitySafe`) : branche-toi dessus, n'en crée pas d'autres.
- Particules : 150 vivantes au plus à l'écran en qualité basse, 400 en haute ; `Rate` et `Lifetime` bornés ; réutilisation par pool.
- Lumières avec ombres : 2 au plus à proximité du joueur sur mobile.
- Modèles : moins de 10 000 triangles par modèle courant ; `RenderFidelity` Automatic ; collisions Box ou Hull ; `CastShadow` coupé sur les petites pièces.
- Aucun parcours de `GetDescendants()` à chaque image.
- Respecte `GuiService.ReducedMotionEnabled` pour secousses, flashs et animations d'interface.

## 6. Étapes à suivre, dans l'ordre

1. Lire ces règles, puis les documents de ta zone.
2. Lire le code existant de ta zone. Ne refais pas ce qui marche déjà.
3. Établir l'état des lieux : ce qui est branché, ce qui est mort, ce qui est laid ou cassé, avec `fichier:ligne`.
4. Choisir les 3 à 5 améliorations les plus **visibles pour le joueur**. Les finir vaut mieux que d'en commencer dix.
5. Réaliser par petites étapes, chacune laissant les fichiers valides : ta session peut être coupée à tout moment par la limite d'usage.
6. Après chaque étape, ajouter une ligne à ton journal `.claude/agents_journal/<ton nom>.md` : fait, en cours, reste. C'est ce qui permet de reprendre.
7. Vérifier (section 7), corriger, puis rédiger le rapport (section 8).

## 7. Contrôles avant de rendre

- `stylua <fichiers>` puis `selene <fichiers>` : 0 erreur, aucun avertissement nouveau.
- Tests : `lune run tools/lune/run_tests.luau <Nom>` sur ta zone et sur ce qui en dépend. **Ne lance plus la suite complète** : le pilote la lance pour tout le monde (elle sature le PC). Échecs connus au départ : Apparence, Bestiary x2, DataSchema.
- Types : `bash tools/types_fichiers.sh <fichiers>` sur tous tes fichiers `src/`. Aucune erreur nouvelle ; stylua et selene ne les voient pas.
- Logique pure nouvelle : au moins un test dans `tests/`.
- Cherche les appels de chaque fonction dont tu changes la signature ou le comportement.
- Vérifie que ton code est réellement appelé : un module que rien ne lance ne compte pas.
- Zone visuelle : captures avant et après, sous le même angle.

## 8. Rapport (60 lignes au plus)

1. **Résultat** en deux phrases : ce que le joueur verra de différent.
2. **Changements** : tableau `fichier:ligne`, avant, après, raison.
3. **Preuves** : sortie exacte de stylua, selene et des tests ; numéros des captures et ce qu'elles montrent.
4. **Non vérifié** : tout ce que tu supposes sans l'avoir vu. Ne présente jamais une supposition comme un fait.
5. **Demandes au pilote** : changements hors zone, synchronisation, scripts à lancer, envois d'assets.
6. **Suite proposée** : les 3 prochaines améliorations de ta zone, par ordre d'effet visible.

## 9. Ce qui fait refuser un rapport

- Une affirmation sans preuve, ou une capture citée mais non décrite.
- Un changement que le joueur ne peut pas remarquer, présenté comme une amélioration visuelle.
- Du code non branché, un fichier hors zone modifié, un test en échec passé sous silence.
- Une régression sur mobile ou sur ordinateur.

## 10. Exigences artistiques (demande de l'utilisateur, 22 décembre)

- But : une amélioration **perceptible** et cohérente, pas plus de détails. Trois choses excellentes valent mieux que dix passables.
- Matières : pas de grande surface uniforme, pas de texture étirée ou répétée à l'oeil nu, matière accordée au lieu.
- Lumière : une source principale claire, des lumières locales qui servent, contraste maîtrisé. Ni bloom excessif, ni surexposition, ni couleur criarde.
- Formes : silhouette reconnaissable de loin, proportions justes, détails à plusieurs échelles, un seul style dans tout le jeu.
- Décor : un point focal, des plans successifs, une densité qui varie, des objets qui racontent quelque chose.
- Performance : toute hausse de coût se mesure et se justifie dans le rapport (instances, triangles, particules, connexions).
- Ne supprime ni ne simplifie une fonctionnalité existante sans raison technique écrite.

## 11. Continuité

- Une coupure peut arriver à tout moment. Garde les fichiers valides et ton journal à jour après chaque étape.
- Le verrou Studio se rend dès que tu passes à du code (`tools/verrou_studio.sh`).
- Rapport court : le pilote relit le code lui-même. Dis surtout ce qui n'est pas prouvé.

## Rojo : pas de fichier temporaire dans les dossiers synchronisés (22 décembre)
Rojo 7.7.1 plante si un fichier apparaît puis disparaît dans `src/`, `tests/` ou `docs/` : Studio garde alors l'ancien code sans prévenir. N'utilise JAMAIS `sed -i`, `perl -i` ni de fichier temporaire dans ces dossiers. Passe par Edit, Write, ou un script Python qui réécrit le fichier directement. Avant toute mesure dans Studio, compare `#module.Source` à la taille du fichier (`wc -c`) ; en cas d'écart, préviens le pilote et arrête la mesure.

Depuis le 22 décembre, 19 h 10, Rojo sert une copie miroir (`tools/rojo_miroir.py`, dossier `.claude/rojo_miroir`) : les fichiers temporaires ne le font plus tomber. N'écris jamais dans le miroir. Un changement arrive dans Studio en 2 à 5 secondes ; vérifie toujours `#module.Source` avant de mesurer.

Fins de ligne : LF seulement (`.gitattributes`). En Python, ouvre en écriture avec `newline=""` ; sinon Windows écrit CRLF et la taille ne correspond plus à celle de Studio.

## Refonte (23 décembre) : règles ajoutées
- Lire d'abord `docs/refonte/TRI_ET_ORDRE.md`, puis seulement les sections de `PLAN_DIRECTEUR.md` et `REFONTE_CARTE.md` citées dans ta mission.
- Studio : la place de travail est Orrevane (137621574860810), vidée en version 252 ; l'ancien jeu est dans la version 251. Relire l'id avec `list_roblox_studios` avant chaque séance. Ne pas connecter Rojo. Toujours sous verrou (`tools/verrou_studio.sh`).
- Contrôle des faces obligatoire sur tout GLB : `python tools/verifier_faces.py`.
- Secret d'auteur (§3 du plan) : aucun nom de fichier client, d'instance, d'identifiant ou de texte ne révèle la voix, Ysaline, Séverin ou les Apaisés avant l'heure.
- Quota serré : pas de relecture inutile, rapport de 15 lignes au plus.
- Le créateur veut suivre l'avancée en images : garde tes meilleures captures (jpg, 1 600 pixels de large au plus) dans docs/captures/<ton_nom>/, avec un nom clair, au fur et à mesure et pas seulement à la fin.
- **Aucun modèle 3D fabriqué ici (créateur, 27 décembre, répété)** : on le prend sur le GitHub ; s'il n'existe pas, ligne dans `docs/chantiers/DEMANDES_3D.md` ET message à Atelier dans `docs/messages/`, emplacement libre, tâche suivante. Marche à suivre complète : `docs/refonte/TERRITOIRES.md`, « MODÈLES 3D ».

