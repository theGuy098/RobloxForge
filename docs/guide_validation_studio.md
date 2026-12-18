# Guide de validation dans Roblox Studio (pour le créateur)

Date : 2026-12-18. Ce guide sert à tester dans Roblox Studio ce qui n'a été vérifié que sous Lune
(tests de logique pure). Rien de ce qui suit n'a été vu dans Studio : c'est une checklist, pas un constat.
Index de la documentation : `docs/INDEX.md`.

Règle d'or : **ne jamais écraser la place Studio.** La place contient des éléments qui ne sont pas dans le dépôt
(voir `docs/sync_studio.md`). Toute synchronisation se fait d'abord sur une **copie** de la place.

---

## 1. Synchroniser les scripts avec Rojo, sans écraser le monde (option A)

Source : `docs/publication_mobile.md` (option A) et `docs/sync_studio.md`.

### 1.1 Avant tout, sauvegarder

1. Dans Studio, ouvre la place « Orrevane ».
2. **File → Save to File** (ou « Save as Copy ») : enregistre un `.rbxl` local. C'est ta copie de secours.
3. Pour les premiers essais, travaille sur une **place de test vide** (une copie), pas sur la place publiée.

### 1.2 Points de vigilance (lus dans `docs/sync_studio.md`)

- La minimap (`StarterPlayerScripts.Client.ui.Minimap`) existe dans Studio mais **pas** dans le dépôt :
  une synchronisation la supprimerait. La version de sauvegarde est dans
  `backups/studio_export/src/client/ui/Minimap.lua`. Il faut la remettre dans `src/` avant `rojo serve`.
- Des modèles n'ont **aucune source dans le dépôt** : `ReplicatedStorage.WeaponVisuals`,
  `ReplicatedStorage.MonsterVisuals`, `Workspace.World` (continent), `Workspace.ArsenalReserve`, le terrain.
  Ne jamais les effacer ni les recréer à la main sans sauvegarde.
- `MapTeleportService` et `MapAdmin` existent dans le dépôt mais pas dans Studio : synchroniser seulement une
  partie du code peut casser le remote `MapTeleport`.
- Le dossier `docs_studio/` est synchronisé vers `ServerStorage.Docs` : ces scripts sont inoffensifs mais polluent la place.

### 1.3 Procédure

1. Ouvre un terminal dans le dossier du dépôt (`RobloxForge`) et lance `rojo serve` (port 34872, voir `docs/installation.md`).
2. Dans Studio, ouvre le plugin **Rojo** puis clique **Connect**, sur la **copie de test uniquement**.
3. Vérifie la liste des changements proposés par Rojo **avant** de confirmer. Si une ligne concerne un objet
   absent du dépôt (liste ci-dessus), annule.
4. Quand le dépôt est à jour, Studio reflète les scripts. Pour tout changement de drapeau (section 2), modifie
   `src/shared/data/ServerConfig.lua` dans l'éditeur, enregistre, puis relance **Play** (F5).
5. Autre voie sans synchronisation permanente : `rojo build default.project.json -o RobloxForge.rbxlx`, puis
   **File → Open from File** dans Studio, sur une copie.

En cas de doute : ne connecte qu'une copie, ou utilise le mode « sync one-way depuis Studio » décrit dans `docs/sync_studio.md`.

### 1.4 Vérification de la place, sans rien modifier

Dans la barre de commande de Studio (View → Command Bar), en mode Édition :

1. Ouvre `tools/studio/smoke_test.luau`, copie tout le contenu, colle-le dans la barre de commande, valide.
2. Lis la sortie : une ligne `ÉCHEC` par problème, puis le bilan « X modules chargés, Y échecs ».
3. Un échec du type « le joueur local est nil » pour un module client, en mode Édition, est **normal** (cité dans le script lui-même).

---

## 2. Activer les drapeaux un par un

Les drapeaux sont dans `src/shared/data/ServerConfig.lua`, table `features`. Ils coupent une fonction
sans toucher au reste du code. Ils s'appliquent au serveur **et** au client.

### 2.0 Méthode commune (à suivre pour chaque drapeau)

1. **Changer un seul drapeau** à la fois, de `false` à `true` (ou inversement), dans `ServerConfig.lua`. Sauvegarder.
2. **Play** (F5) dans la copie de test. Noter dans un cahier : drapeau, heure, ce qu'on voit.
3. **Tester** le parcours indiqué ci-dessous, puis regarder l'overlay de diagnostic (section 3) et la fenêtre Output.
4. Si le test est mauvais : remettre `false`, relancer. Ne jamais garder deux drapeaux nouveaux en même temps sans les avoir testés séparément.

Ordre proposé : du plus sûr au plus risqué. La monétisation vient en dernier, et seulement quand les identifiants de produits sont renseignés.

### 2.1 État au dépôt (à vérifier en premier)

| Drapeau | Valeur | Remarque |
|---|---|---|
| `cliffWalls` | `true` | Déjà actif. Parois de roche sur la pente du plateau. |
| `caveAmbience` | `true` | Déjà actif. Ambiance des grottes. |
| `music` | `true` | Déjà actif, mais silencieux tant qu'aucune piste n'est renseignée. |
| autres (11) | `false` | Voir les sections ci-dessous. |

### 2.2 Drapeaux déjà actifs : `cliffWalls`, `caveAmbience`, `music`

**`cliffWalls`** : active `CliffWallService` (serveur, `src/server/init.server.lua`, vers la ligne 234) ; parois de roche posées sur la pente du plateau central. Source : `docs/falaises_et_grottes.md`.
- Test : 1) Play, sans changer de drapeau. 2) Marcher jusqu'au bord du plateau central. 3) Regarder la pente et le pied, puis le dessus.
- On doit voir : des dalles de roche sur la pente, sans trou visible au raccord avec le terrain.
- Signe d'échec : parois flottantes, trous, ou un warn `CliffWallService` dans l'Output.
- Désactiver : `cliffWalls = false`.

**`caveAmbience`** : active `CaveAmbienceController` (client) ; lumière et particules près des grottes, avec sons à fournir. Source : `docs/falaises_et_grottes.md`.
- Test : 1) Play. 2) Entrer dans une grotte (bouche de la falaise). 3) Observer les cristaux et les particules.
- On doit voir : une teinte de grotte, des particules de poussière, des cristaux lumineux.
- Signe d'échec : un warn `CaveAmbienceController` dans l'Output, ou une grotte totalement noire.
- Désactiver : `caveAmbience = false`.

**`music`** : active `MusicController` (client), musique par région. Source : `docs/direction_audio.md`.
- Test : 1) Play. 2) Changer de région. 3) Écouter.
- On doit voir (entendre) : rien tant qu'aucune piste n'est renseignée, c'est normal.
- Signe d'échec : un warn `MusicController` ou deux musiques jouées en même temps (doublon avec `SfxData.music`, voir section 4).
- Désactiver : `music = false`.

### 2.3 Drapeaux à activer, dans cet ordre

**`loadingScreen`** (client, `LoadingScreenView`) : écran de chargement avec astuces, fermé au plus tard après 20 s. Source : `docs/ecrans_integration.md`.
- Test : 1) Play. 2) Observer le premier chargement. 3) Vérifier la fermeture (au plus 20 s).
- On doit voir : l'écran, puis le jeu. Il ne doit jamais rester bloqué.
- Signe d'échec : écran qui reste affiché, ou warn `LoadingScreenView` (la vue dépend de `PlayerGui` et de `Theme`, non testés).
- Désactiver : `loadingScreen = false`.

**`settingsScreen`** : **attention, ce drapeau n'est pas encore branché.** Le code ne le lit nulle part. Le bouton « Réglages » du menu
(`Hud.lua`, table `MENU`) reste à poser (voir `docs/ecrans_integration.md`, section 4). Activer le drapeau ne change rien pour l'instant.
- Test (après branchement uniquement) : 1) Play. 2) Ouvrir le menu, cliquer « Réglages ». 3) Changer un volume, une langue, puis fermer.
- On doit voir : un panneau en français (textes en dur) ; le choix `en` change seulement l'interface du jeu.
- Signe d'échec : panneau absent, ou erreur à l'import à cause du chemin `../data/AccessibilityData` (à vérifier).
- Désactiver : `settingsScreen = false`.

**`dayNightWeather`** : cycle jour/nuit et météo par région (client, `AtmosphereController`). Constantes dans `DayNight.lua`. Source : `docs/monde_cycle_meteo.md`.
- Test : 1) Play. 2) Attendre une transition de jour (ou régler l'heure). 3) Regarder le ciel, la pluie ou la brume, les zones de danger.
- On doit voir : la lumière qui change, des particules de météo, sans chute de fréquence d'images.
- Signe d'échec : ciel trop sombre ou trop clair, particules sortant d'un point (forme `ParticleEmitter.Shape` à vérifier).
- Limite : la vitesse de déplacement n'est pas modifiée par la météo (le serveur pilote le déplacement).
- Désactiver : `dayNightWeather = false`.

**`audioMix`** (client, `AudioMixController`) : groupes de volumes (`SoundGroup`). `SfxController` gère déjà les volumes. Source : `docs/direction_audio.md`, `docs/rapports_agents/W2_T5_audio_ui.md`.
- Test : 1) Play. 2) Régler les volumes dans le panneau (ou jouer un bruit d'arme). 3) Vérifier que les volumes changent et qu'aucun son ne disparaît.
- On doit voir : une musique et des effets à des niveaux distincts.
- Signe d'échec : silence total, ou `SoundGroup.Volume` ignoré (non vérifié).
- Désactiver : `audioMix = false`.

**`bossTelegraph`** (serveur `BossPhaseService`, client `BossTelegraphController`) : annonces de phase et zones au sol des boss. Source : `docs/boss_integration.md`.
- **Ne pas activer** tant que les compétences nommées n'ont pas d'exécution côté serveur (`docs/boss_integration.md`, section 4) : le joueur verrait une zone qui ne frappe rien.
- Test : 1) Play, combattre un boss (zone de test). 2) Attendre une compétence avec préavis. 3) Regarder la zone et le préavis (au moins 0,9 s).
- On doit voir : une zone au sol bien posée, lisible sur mobile, visible avant le coup.
- Signe d'échec : zone décalée du sol ou trop haute (rayon depuis 600 studs à vérifier), zone sans dégât.
- Désactiver : `bossTelegraph = false`.

**`quests`** (serveur `QuestService`, client `QuestController`) : tutoriel et quête principale. Source : `docs/quetes_integration.md`, `docs/tutoriel_et_quete_principale.md`, `docs/evenements_jeu.md`.
- Point à vérifier avant : le commentaire de `ServerConfig.lua` dit que les appels `notify()` ne sont pas encore posés, alors que `docs/evenements_jeu.md` décrit le hub `GameEvents` déjà en place. Confirmer que les événements arrivent bien à `QuestService` (lire `src/server/services/GameEvents.lua`).
- Test : 1) Play sur un nouveau profil. 2) Suivre les premières étapes (la touche E interagit, supposée par défaut). 3) Ouvrir le journal de quêtes.
- On doit voir : l'étape suivante annoncée après chaque action, le journal à jour.
- Signe d'échec : étape bloquée, touche E sans effet, ou erreur d'événement dans l'Output.
- Désactiver : `quests = false`.

**`rewards`** (serveur `RewardService`, client `RewardController`) : récompense quotidienne, succès, réputation. Source : `docs/recompenses_integration.md`, `docs/succes_classements_reputation.md`.
- Test : 1) Play. 2) Réclamer la récompense quotidienne, puis déclencher un succès (par exemple un premier kill). 3) Vérifier la fenêtre de récompense et l'écu gagné.
- On doit voir : la fenêtre de récompense, le succès noté, le solde à jour après reconnexion.
- Signe d'échec : récompense comptée deux fois, ou profil non sauvegardé (vérifier après sortie et nouvelle entrée).
- Désactiver : `rewards = false`.

**`dialogue`** (serveur `DialogueService`, client `DialogueController`) : conversations à embranchements. Source : `docs/dialogues_integration.md`.
- Test : 1) Play. 2) Approcher un PNJ à dialogue (distance réelle à mesurer). 3) Choisir une réponse, puis une autre.
- On doit voir : le panneau de dialogue, les choix qui changent la suite.
- Signe d'échec : panneau absent (`DialoguePanel` non branché, voir `docs/rapports_agents/W11_T4_dialogue.md`), ou cadence de requêtes refusée.
- Désactiver : `dialogue = false`.

**`cinematics`** (serveur `CinematicService`, client `CinematicController`) : cinématiques de ville et de boss, caméra scriptée. Source : `docs/cinematiques.md`, `docs/cinematiques_integration.md`.
- Test : 1) Play. 2) Déclencher une cinématique de ville (une seule). 3) Attendre la fin, puis contrôler la caméra.
- On doit voir : la caméra qui suit le parcours, puis revient en mode normal.
- Signe d'échec : caméra bloquée, cadrage hors du décor. Une cinématique qui ne s'arrête pas est le cas à surveiller.
- Désactiver : `cinematics = false`.

**`social`** (serveur `PartyService` et `ChatService`, client `SocialController`) : groupe et chat filtré (`TextService`). Source : `docs/social_integration.md`, `docs/systeme_social.md`.
- Test : 1) Play avec deux comptes de test (ou un test en serveur privé). 2) Former un groupe, envoyer un message contenant un mot interdit. 3) Vérifier le filtrage.
- On doit voir : le message filtré (remplacé par des `#`), l'invitation reçue par le second compte.
- Signe d'échec : message non filtré (règle critique), nom d'API à vérifier (`FilterStringAsync`, `GetChatForUserAsync`).
- Désactiver : `social = false`.

**`monetisation`** (serveur, `PurchaseService`) : **dernier drapeau**, et seulement si `src/shared/data/MonetisationData.lua` contient des `productId` créés sur le Creator Hub.
- Aujourd'hui, tous les `productId` sont vides : rien n'est en vente.
- Test (à faire sur un compte de test, jamais sur un vrai achat) : 1) Play. 2) Acheter un produit de test. 3) Vérifier que le jeu livre le produit **après** la sauvegarde, et qu'un rejeu ne le donne pas deux fois. Source : `docs/monetisation_integration.md`, `docs/rapports_agents/W10_T3_monetisation.md`.
- Signe d'échec : livraison sans sauvegarde, double livraison, joueur hors serveur mal géré (`NotProcessedYet`).
- Désactiver : `monetisation = false`.

---

## 3. Checklist mobile : overlay de diagnostic

Source : `docs/diagnostic_mobile.md`, `docs/rapports_agents/W7_T1_diagnostic_mobile.md`.

- [ ] **Ouvrir** : sur téléphone, **4 appuis rapides** dans le coin haut-gauche (80 × 80 px), en moins de 2 s. Sur PC : **F9**, ou 5 clics dans le même coin.
- [ ] **Attention** : le bouton de menu est au même endroit ; chaque appui l'ouvre aussi. C'est normal.
- [ ] **En-tête** lisible : `31 fps · 412 Mo · bas · Aureval · 120,4,-310` (fps, mémoire, qualité, zone, position). Un `?` est une valeur pas encore connue, pas forcément une panne.
- [ ] **Lignes** : `[E]` rouge (erreur), `[W]` ambre (avertissement), `[I]` gris-bleu (message `[RobloxForge]`). `×N` = répété N fois.
- [ ] **Copier** fonctionne (zone de texte, appui long sur téléphone) ; **Effacer** ne touche pas au serveur ; **Fermer** masque l'overlay.
- [ ] Les erreurs **serveur** n'apparaissent pas dans l'overlay : elles vont dans le DataStore `ErrorLog_v1`. Pour les lire pendant un test sur PC, utiliser la fenêtre Output.
- [ ] Le chemin « Creator Hub → Analytics → Errors » n'est pas vérifié (voir la même doc).
- [ ] Rien de l'affichage n'a été testé sur un téléphone réel : vérifier positions, défilement et boutons sur appareil.

---

## 4. Points à valider (à voir en jeu, pas dans Lune)

### 4.1 Terrain et plateau
- Parois de falaise (`cliffWalls`) : aspect des dalles (120 à 240 studs d'arc, peut-être trop régulières), raccord au terrain voxel au pied et au sommet. Source : `docs/falaises_et_grottes.md`, `docs/rapports_agents/W4_T3_falaises_grottes.md`.
- Coût en Parts et en mémoire sur mobile, pour choisir la qualité côté serveur.
- Performance mobile : cibles de 24 et 40 i/s, marge de 12, budgets de Parts (valeurs de départ). Source : `docs/performance_mobile.md`, `docs/rapports_agents/W1_T4_qualite_mobile.md`.

### 4.2 Grottes
- Passage des bouches : largeur libre de 80 studs (`ENTRANCE_HALF`) et hauteur, vus du dessus et du pied.
- Lisibilité des cristaux (portée 18, luminosité 0,7 posées par `CaveService`) avec la teinte de grotte.
- Compatibilité avec la météo et le jour/nuit une fois `dayNightWeather` activé.

### 4.3 Armures
- Chemin MeshPart : test `lune run tools/lune/run_tests ArmorMesh` (hors Studio), puis en Play : dossier `Armor_<emplacement>` contenant des `ArmorPart` soudés (`WeldConstraint`) à leur os, et aucune Part de primitive pour une pièce importée.
- Pivots des MeshPart et échelle du personnage (une pièce qui flotte = échelle changée entre pose et import).
- Limite connue : les 108 pièces ne passent pas encore par ce chemin. Source : `docs/armures_meshpart.md`.

### 4.4 Monstres et quadrupèdes
- Chargement réel par `InsertService:LoadAsset` (les assets doivent être accessibles), pour les 9 fichiers par zone. Source : `docs/monstres_modeles.md`, `docs/rapports_agents/W3_T1_monstres_modeles.md`.
- Quadrupèdes : noms de nœuds après import Roblox, script `tools/studio/installer_rigs.luau` (mode Édition, après import de `quadrupedes.glb`). Source : `docs/rapports_agents/W5_T5_quadrupedes.md`, `docs/quadrupedes_integration.md`.
- Seuil de 40 studs des monstres hostiles, peut-être trop large dans les camps. Source : `docs/direction_audio.md`, section 8.
- Galerie de contrôle : `tools/studio/galerie_monstres.luau` (mode Édition, jamais en Play), ne vérifie que `MonsterVisuals`.

### 4.5 Audio
- Volume final de la musique (mixage, `docs/direction_audio.md`).
- Doublon `SfxData.music` et `MusicController` : une fois les pistes fournies, en retirer une pour ne pas jouer deux musiques.
- Fondu croisé entre régions, à l'oreille, sur téléphone.
- Longueurs de pas (2,4 et 3,2 studs) : estimations, à comparer au déplacement réel.
- `SoundGroup.Volume` et `Sound.Looped` : non vérifiés dans Studio.
- Les pistes restent à fournir : `music` ne joue rien tant qu'elles ne sont pas renseignées.

### 4.6 Autres vérifications Studio
- Touche E (invites de proximité) : supposée par défaut, non vérifiée (`docs/tutoriel_et_quete_principale.md`).
- Message d'expulsion lisible (`ServerConfig.kickMessages`).
- Anti-triche : tous les seuils sont des estimations, `ENFORCE = false` (observation seulement). Source : `docs/anticheat_integration.md`.
- Localisation : propriété `LocalizationService.RobloxLocaleId` à vérifier (`docs/rapports_agents/W5_T4_localisation.md`).

---

## 5. Décisions de design en attente

Ces points ne sont pas des bugs. Ils attendent une décision du créateur (voir aussi `docs/questions_ouvertes.md`).

1. **Butin aux niveaux 150 et plus.** Les monstres normaux de niveau 150 donnent quasi aucun matériau (0,05 par tirage, contre 0,73 au niveau 120). Cause : la fourchette de `LootService.monsterDrop` dépasse le catalogue (niveau max 8). Source : `docs/audit_butin.md`, `docs/rapports_agents/W5_T2_butin.md`.
2. **Rareté légendaire et garantie.** La config d'exemple (légendaire, `hard` 150 par `LootPity`) est très en dessous des environ 14 000 kills actuels. Ne pas l'activer avant décision. Les classes légendaires (3 sur 63) ont un tirage de 0,1 %. Source : `docs/rapports_agents/W5_T2_butin.md`, `docs/classes.md`.
3. **Puits d'économie.** Plusieurs coûts sont marqués **[À VALIDER]** : billets de bateau (≈ 8 h de farm, phase 10), relais de caravane (≈ 10 min par trajet), anti-monopole à 20 annonces actives par joueur (phase 8). Source : `docs/economie.md`.
4. **Préavis des boss.** Plancher de 0,9 s appliqué à l'affichage, alors que le minimum tactile est de 1,15 s : les attaques génériques (`m1`, `charge`, `cone`) passent sous 0,9 s. À trancher. Source : `docs/rapports_agents/W9_T4_boss.md`, `docs/boss_integration.md`.
5. **Trou de niveaux après le prologue (le plus important).** Le prologue finit au niveau 24, le chapitre 1 commence au niveau 55 : 31 niveaux sans étape. Il faut un chapitre intermédiaire (par exemple Sylve Grise) ou des quêtes de transition. Source : `docs/rapports_agents/W8_T3_histoire.md`, `docs/histoire_principale.md`.
6. **Monétisation.** Prix et durées sont des exemples, à décider. Rien n'est en vente. Source : `docs/monetisation_ethique.md`.
7. **Conformité et mentions.** La checklist `docs/conformite_roblox.md` et `docs/mentions_legales.md` doit être vérifiée sur la documentation officielle Roblox, avec une date (encore vide).
8. **Seuils anti-triche.** Estimations à valider en Studio avant tout passage à `ENFORCE = true`. Source : `docs/rapports_agents/W11_T5_anticheat.md`.

---

## 6. Ne pas oublier

- Ne pas coller de clé d'API dans le dépôt ni dans le chat. `docs/open_cloud.md` (section 12) indique qu'une clé a été collée dans le chat : la révoquer et en recréer une si besoin.
- Les drapeaux désactivés ne coûtent rien ; un drapeau activé sans test est la première cause de surprise.
- En cas d'erreur, copier le texte de l'Output (ou de l'overlay) et le transmettre avec une phrase sur ce qu'on faisait.
