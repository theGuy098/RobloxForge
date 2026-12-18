# Bandeau d'indice du tutoriel (W15_T6)

Affiche à l'écran l'indice de l'étape en cours du tutoriel guidé (`docs/tutoriel_et_quete_principale.md`).
Le bandeau est non bloquant, fermable, et ne revient pas sans raison. Il reste désactivé tant que
`features.tutorialHints` n'est pas passé à `true` (voir « Branchement »). Rien n'est validé en Studio.

## 1. Fichiers

| Fichier | Rôle | Statut |
|---|---|---|
| `src/shared/logic/TutorialHintModel.lua` | Logique pure : décide si l'indice est affiché, plafonds, délai, sauvegarde | nouveau |
| `src/client/ui/TutorialHint.lua` | Bandeau : lit `QuestController.getState()`, affiche la décision, gère « Fermer » et « Passer l'étape » | nouveau |
| `tests/TutorialHintModel.spec.lua` | 34 tests Lune | nouveau |
| `docs/tuto_ui_integration.md` | Ce document | nouveau |
| `docs/rapports_agents/W15_T6_tuto_ui.md` | Rapport de l'agent, avec les lignes de branchement | nouveau |

## 2. Décision (`TutorialHintModel:decide`)

Ordre de priorité. Le premier motif qui s'applique gagne.

| Ordre | Motif (`reason`) | Effet |
|---|---|---|
| 1 | `tutorial_over` | Tutoriel fini ou passé : rien |
| 2 | `no_step` | Aucune étape en cours : rien |
| 3 | `no_hint_yet` | Palier 0 de `TutorialPlan` (délai de 90 s non écoulé) : rien |
| 4 | `dismissed` | Le joueur a fermé le bandeau pour cette étape : rien |
| 5 | `ui_busy` | Une page ou un dialogue est ouvert : le bandeau cède la place, sans rien compter |
| 6 | `showing` | Le bandeau est déjà affiché pour cette étape : il reste affiché, sans nouvelle apparition |
| 7 | `step_cap`, `total_cap`, `cooldown` | Nouvelle apparition refusée par un plafond ou le délai minimal |
| 7 | `appeared` | Nouvelle apparition permise, comptée |

Une apparition refusée ne consomme rien : elle se fait plus tard, quand la condition est levée.

Valeurs par défaut (`TutorialHintModel.DEFAULT_CONFIG`) :

| Paramètre | Valeur | Rôle |
|---|---|---|
| `maxShowsPerStep` | 2 | Apparitions maximales pour une même étape |
| `maxShowsTotal` | 10 | Apparitions maximales sur toute la partie |
| `minIntervalSeconds` | 30 | Délai minimal entre le début de deux apparitions |

Une horloge qui recule (remise à zéro de `os.clock`) ne bloque pas le bandeau. Une horloge non finie n'affiche rien (`bad_clock`).

## 3. Sauvegarde

`serialize()` renvoie `shownPerStep`, `totalShown` et `dismissed`. L'instant de la dernière apparition
n'est pas sauvegardé : il vient de `os.clock`, qui repart de zéro à chaque session.
Une sauvegarde abîmée est ignorée champ par champ. Le module ne persiste rien lui-même : la couche UI
crée un modèle neuf à chaque session (`TutorialHint.start`). Pour garder les fermetures d'une session à
l'autre, il faudrait un champ de profil dédié, ce qui n'est pas fait ici.

## 4. Interface (`TutorialHint.start`)

- Une vérification par seconde (`task.wait(1)`) : le délai d'indice et le refroidissement passent sans
  événement réseau.
- Lit `QuestController.getState()` ; si l'état est absent (`quests` désactivé), rien ne s'affiche.
- Texte : clé `ui_tuto_etape_<identifiant>` ; si la clé est absente, le texte français envoyé par le serveur
  (`tutorial.hint`) sert de repli. Les autres textes passent par `ui_tuto_titre`, `ui_tuto_fermer`,
  `ui_tuto_passer`, avec des replis français intégrés.
- « Passer l'étape » n'apparaît que si `canSkipStep` est vrai, et appelle `QuestController.skipTutorial("step")`.
  Le serveur refuse le passage avant le délai : le bouton n'est jamais une récompense.
- Position : centré, à 150 px du haut (sous le titre de zone et la ligne de minimap, dans le coin haut où se
  trouve le bouton tactile « menu »), largeur 92 % plafonnée à 420 px. Coins ni sur la barre de vie
  (`StatusBar`, en bas) ni sur les boutons tactiles (`TouchLayout`, en bas et à droite).
- Couleurs : `Theme.parchment` et `Theme.colors` uniquement (encre sur papier, crème sur cuir et sur échec).
- Cibles tactiles : « Fermer » et « Passer » font au moins 44 px (`Theme.touchSize`).

## 5. Clés de localisation à ajouter (non ajoutées par cet agent)

`Strings.lua` et `StringsEn.lua` appartiennent à un autre agent : aucune clé n'a été écrite. Sans ces clés,
le bandeau affiche les replis français ; le texte d'indice reste celui du serveur.

| Clé | FR | EN |
|---|---|---|
| `ui_tuto_titre` | Indice | Hint |
| `ui_tuto_fermer` | Fermer | Close |
| `ui_tuto_passer` | Passer l'étape | Skip step |
| `ui_tuto_etape_deplacement` | Le joystick, ou les touches de direction sur PC, font avancer ton personnage. | The thumbstick, or the arrow keys on PC, move your character. |
| `ui_tuto_etape_camera` | La caméra suit la souris, ou un glissement du doigt hors des boutons. | The camera follows the mouse, or a finger swipe away from the buttons. |
| `ui_tuto_etape_attaque` | Approche-toi d'une créature, puis frappe-la. | Get close to a creature, then strike it. |
| `ui_tuto_etape_esquive` | Esquive pendant que la créature lève son coup : le moment juste est court. | Dodge while the creature raises its attack: the right moment is brief. |
| `ui_tuto_etape_competence` | Les compétences se lancent avec R et F sur PC. | Skills are used with R and F on PC. |
| `ui_tuto_etape_recolte` | Reste près de la ressource et maintiens l'action environ une seconde. | Stay near the resource and hold the action for about a second. |
| `ui_tuto_etape_butin` | Le butin se trouve dans les coffres et après les boss ; approche-toi pour le prendre. | Loot is found in chests and after bosses; move close to pick it up. |
| `ui_tuto_etape_inventaire` | Sur PC, la touche I ouvre l'inventaire ; sur mobile, utilise le menu de l'écran. | On PC, the I key opens the inventory; on mobile, use the on-screen menu. |
| `ui_tuto_etape_equiper` | Un objet équipé améliore tes statistiques : ouvre-le puis choisis Équiper. | An equipped item improves your stats: open it, then choose Equip. |
| `ui_tuto_etape_pnj` | Le forgeron Dagur se tient près du poste de forge, au bord du port. | The blacksmith Dagur stands near the forge post, by the harbour. |
| `ui_tuto_etape_artisanat` | Deux morceaux de fer brut donnent un lingot ; la Forge se trouve chez le forgeron. | Two raw iron pieces make an ingot; the Forge is at the blacksmith's. |
| `ui_tuto_etape_potion` | Les potions se trouvent dans l'inventaire ; une potion de soin rend des points de vie. | Potions are in the inventory; a healing potion restores health points. |
| `ui_tuto_etape_carte` | La carte montre les villes et les relais ; elle se trouve dans l'interface. | The map shows towns and relays; it is in the interface. |
| `ui_tuto_etape_ville` | Suis la route qui part du port vers le nord ; la cité apparaît au bout du chemin. | Follow the road leading north from the harbour; the city appears at the end of the path. |

## 6. Branchement (à faire par l'orchestrateur, voir le rapport)

Le bandeau dépend de `features.quests` (il lit `QuestController`). Il ne doit jamais être activé seul.

## 7. Limites et points à valider en Studio

- Placement (y = 150 px, largeur) : à vérifier sur écran tactile étroit, avec l'encoche et le menu tactile.
  Le bandeau peut passer brièvement sous le titre de zone (3,2 s) à l'entrée d'une ville.
- Interaction avec `DialoguePanel` et `PageManager` : `ui_busy` les lit via `isOpen()` et `current()`.
  Un autre écran modal (cinématique, marché) n'est pas détecté ; il faudra l'ajouter si besoin.
- Les fermetures ne sont pas sauvegardées : une reconnexion réaffiche l'indice de l'étape en cours après le délai.
- Rien n'est testé en Studio : seule la logique pure est exécutée sous Lune (34 tests).
