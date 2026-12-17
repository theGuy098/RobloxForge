# Tutoriel guidé, quête principale et journal de quêtes

Suggestions 22, 23 et 25 de `docs/suggestions_version_finale.md`. Logique pure et testée sous Lune
(`tools/lune/run_tests TutorialPlan|MainQuest|QuestJournal`). Rien n'est branché au jeu : le client et le
serveur doivent relayer les événements décrits ci-dessous (voir « Branchement »).

## 1. Fichiers

| Fichier | Rôle |
|---|---|
| `src/shared/data/TutorialData.lua` | 14 étapes du tutoriel (consignes PC et tactile, événement attendu, indice, récompense) |
| `src/shared/logic/TutorialPlan.lua` | Machine d'état : événements, indices, passage, sérialisation |
| `src/shared/data/MainQuestData.lua` | Prologue : 8 quêtes enchaînées, d'Anse-aux-Mouettes à Auréval |
| `src/shared/logic/MainQuest.lua` | Progression pure (`advance`), état courant, validation des données |
| `src/shared/logic/QuestJournal.lua` | Journal : tri, filtres, ligne de suivi, réinitialisations UTC |
| `tests/TutorialPlan.spec.lua`, `tests/MainQuest.spec.lua`, `tests/QuestJournal.spec.lua` | 32, 32 et 29 tests |

## 2. Déroulé du joueur

### 2.1 Tutoriel (les dix premières minutes)

Le tutoriel ne bloque jamais le joueur. Les étapes sont validées dans n'importe quel ordre : un événement
arrivé en avance valide l'étape correspondante. Les étapes `optional` ne conditionnent pas la fin du tutoriel.

| # | id | Consigne (résumé) | Événement | Remarque |
|---|---|---|---|---|
| 1 | `deplacement` | Se déplacer (Z Q S D, joystick) | `moved` | |
| 2 | `camera` | Regarder autour de soi | `cameraMoved` | Événement ajouté à la liste initiale (voir §5) |
| 3 | `attaque` | Frapper (clic gauche, bouton tactile) | `attacked` | |
| 4 | `esquive` | Esquiver (Q, soit A sur AZERTY) | `dodged` | |
| 5 | `competence` | Première compétence (R, F) | `skillUsed` | Optionnelle |
| 6 | `recolte` | Récolter une ressource | `gathered` | |
| 7 | `butin` | Ramasser un butin | `lootPicked` | |
| 8 | `inventaire` | Ouvrir l'inventaire (I) | `inventoryOpened` | |
| 9 | `equiper` | Équiper un objet | `itemEquipped` | Libellé « Équiper » existant |
| 10 | `pnj` | Parler au forgeron Dagur | `npcTalked`, cible `anse_aux_mouettes_forgeron` | Récompense : 2 potions de soin |
| 11 | `artisanat` | Forger un lingot à la fonderie | `crafted` | Optionnelle |
| 12 | `potion` | Boire une potion | `potionUsed` | |
| 13 | `carte` | Ouvrir la carte | `mapOpened` | Touche non vérifiée (voir §5) |
| 14 | `ville` | Entrer à Brèchemoulin | `zoneEntered:brechemoulin` | Récompense : 4 fers bruts |

Chaque étape a un indice (`hint`). Au bout de 90 s sur la même étape, l'indice est proposé ; au bout de
180 s, le bouton « passer » apparaît (il passe l'étape sans récompense). Le joueur peut aussi quitter tout le
tutoriel (`plan:skip()`). L'état sérialisé (`plan:serialize()`) contient `index`, `done` et `skipped`.

### 2.2 Quête principale (prologue)

| # | id | Niveau | Donneur | Objectifs |
|---|---|---|---|---|
| 1 | `prologue_port` | 1 | Maître Halvard | Parler à Halvard ; parler au forgeron Dagur |
| 2 | `prologue_route` | 2 | Forgeron Dagur | Atteindre Brèchemoulin |
| 3 | `prologue_fer` | 4 | Sergent Ulric | Parler au sergent ; récolter 6 fer brut ; remettre 6 fer brut |
| 4 | `prologue_lingots` | 7 | Sergent Ulric | Fondre 2 lingots de fer ; abattre 8 créatures de `zone_rives` |
| 5 | `prologue_sylve` | 10 | Sergent Ulric | Atteindre Hautépine ; parler à la chasseuse Rédan |
| 6 | `prologue_sillons` | 20 | Chasseuse Rédan | Abattre 10 créatures de `zone_champs_de_sel` |
| 7 | `prologue_lac` | 22 | Batelière Isaure | Atteindre le Relais du Lac ; atteindre Auréval |
| 8 | `prologue_aureval` | 24 | Grande Archiviste Verane | Parler à Verane ; parler au Haut Enclumier Garrick Sol |

Récompense finale : 2 400 XP, 400 écus, 4 lingots de fer. Les 8 quêtes et leurs identifiants sont vérifiés
contre les données réelles (`MainQuest.validate(data, catalogue)`). Aucun identifiant n'est inventé.

### 2.3 Journal de quêtes

`QuestJournal` reçoit des enregistrements déjà résolus (intrigue, secondaires, périodiques) et renvoie :
la quête suivie en premier, puis l'intrigue, puis les autres quêtes par niveau croissant. Les quêtes
secondaires existantes (`SideQuestData`) se chargent sans modification. Les quêtes périodiques
(`period = "daily"` ou `"weekly"`) se réinitialisent à minuit UTC, ou au lundi minuit UTC pour les
hebdomadaires (`QuestJournal.resetDue`, `QuestJournal.nextReset`). `journal:dueResets(now)` liste celles à
réinitialiser.

## 3. Événements à émettre

Chaque événement est une transmission côté client ou serveur vers la machine concernée. Aucune nouvelle
télécommande n'est décrite ici : `RemoteDefinitions.lua` reste à modifier par l'orchestrateur.

### 3.1 Tutoriel : `TutorialPlan:onEvent(nom, charge)`

| Nom | Quand l'émettre | Charge utile |
|---|---|---|
| `moved` | Le personnage se déplace (le client peut n'émettre qu'au premier déplacement) | |
| `cameraMoved` | La caméra tourne par l'entrée de la souris ou du doigt | |
| `attacked` | Une attaque de base est déclenchée (M1 ou bouton tactile) | |
| `dodged` | Une esquive est exécutée | |
| `skillUsed` | Une compétence est lancée (R ou F, ou emplacement tactile) | |
| `gathered` | Une récolte de matériau est achevée | |
| `lootPicked` | Un objet de butin est ramassé | |
| `inventoryOpened` | L'inventaire est ouvert (I) | |
| `itemEquipped` | Un objet est équipé depuis l'inventaire | |
| `npcTalked` | Une conversation avec un PNJ est ouverte | `{ target = identifiant du PNJ }` |
| `crafted` | Un objet de fabrication est achevé | |
| `potionUsed` | Une potion est consommée | |
| `mapOpened` | La carte est ouverte | |
| `zoneEntered:<identifiant>` | Le joueur entre dans un lieu (ex. `zoneEntered:brechemoulin`) | |

### 3.2 Prologue : `MainQuest.advance(état, événement)`

Événements acceptés, avec la correspondance dans le jeu :

| `type` | `target` | `item` | `amount` | Émis quand |
|---|---|---|---|---|
| `talk` | id du PNJ | | | une conversation avec ce PNJ commence |
| `reach` | id du lieu (ville ou relais) | | | le joueur arrive dans le lieu |
| `kill` | id de la zone (`zone_rives`...) | | nombre de monstres tués | un monstre de la zone meurt (1 par défaut) |
| `gather` | id du matériau | | quantité récoltée | une récolte est achevée |
| `craft` | id de l'objet fabriqué | | quantité | une fabrication est achevée |
| `deliver` | id du PNJ destinataire | matériau remis | quantité remise | le joueur remet le matériau (l'inventaire est débité côté serveur) |
| `level` | | | | `level` porte le nouveau niveau, pas de cible |

`advance` ne modifie pas l'état reçu. Il renvoie `(nouvel état, changements)`. Les changements
(`progress`, `objectiveDone`, `questDone`, `questStarted`, `chapterDone`, `levelUp`, `locked`) servent à
afficher les notifications et à appliquer les récompenses (`questDone.reward`), côté serveur.

## 4. Branchement (à faire par l'orchestrateur)

1. `src/client/init.client.lua` et `src/server/init.server.lua` : charger les modules via `Loader.load("logic", ...)`
   ou `require` selon le style existant, puis créer une instance de `TutorialPlan.new(TutorialData, sauvegarde, os.clock)`.
2. Relier les événements du tableau §3.1 au plan. L'interface n'affiche que `plan:current()`, et `plan:status()`
   fournit l'indice et le bouton « passer ».
3. `MainQuest` : l'état du prologue est sauvegardé côté serveur ; les événements §3.2 viennent des services de
   combat, de récolte, de forge et de dialogue.
4. `QuestJournal` : construit à partir de `MainQuest.current(état)`, `SideQuests.forNpc` et des quêtes
   périodiques, puis `journal:trackedLine()` pour l'écran.

## 5. Points fragiles

- **Événement `cameraMoved` ajouté** : la liste initiale ne le prévoyait pas, mais l'étape « caméra » en a besoin.
  Le client doit l'émettre lorsque la caméra tourne (souris ou doigt).
- **Touche de la carte non vérifiée** : aucune touche n'est associée à la carte dans le code (la touche M ouvre le
  marché). Le libellé de l'étape `carte` reste générique jusqu'à confirmation de l'emplacement de la carte.
- **Touche E pour interagir** : elle suppose la touche par défaut des invites de proximité Roblox. À vérifier en Studio.
- **Libellés d'interface** : seul « Équiper » est repris d'une chaîne existante (`inv_equip`). Les consignes
  restent prudentes sur les emplacements d'écran.
- **Quêtes périodiques** : le module gère la logique mais aucune donnée de quête quotidienne n'existe encore.
- **Niveaux et zones** : les niveaux de l'intrigue (20 et 22) sont choisis pour s'accorder à
  `zone_champs_de_sel` (niveaux 21 à 50). Ils restent à équilibrer en jeu.
- **Événement de niveau** : un objectif tenté avant le niveau requis est ignoré (changement `locked`). Le joueur doit
  refaire l'action après sa montée de niveau.
- **Non testé en Studio** : tout est vérifié par les tests Lune ; l'interface et le réseau ne le sont pas.
