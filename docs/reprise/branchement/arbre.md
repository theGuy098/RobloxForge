# Branchement : arbre de la marque

**Drapeau** : `arbreMarque` (éteint). Tout est branché ; rien à ajouter dans les fichiers réservés. La conversion du
profil est **définitive** (voir `sauvegarde.md`). Chiffres : `ProgressionData.arbre`.

**Effets sans classe** (`logic/ArbreEffets`, seulement le surplus des nœuds ; 2 % par point, un petit nœud = 3 %) :
| Stat | Effet | Plafond | Lu par |
|---|---|---|---|
| Endurance | coups reçus en moins | 12 % | `CombatService.hitPlayer` |
| Agilité | recharge d'esquive en moins | 15 % | `CombatActionService.dodge` |
| Esprit | vie rendue / 10 s, 5 s après le dernier geste ou coup | 15 % | `CombatActionService` |

**Clefs à règle** : 1 (+10 % dégâts, garde -25), 3 (esquive 25 % plus vite, +10 % subis), 7 (garde +20, esquive 40 %
plus lente), 9 (moitié de la régénération en combat, +15 % subis). Les huit autres : stats seules, la fiche le dit.

**Montée de niveau** : trois lignes dans la file du butin (`LootToast`), pastille chiffrée et marque qui pulse sur
téléphone (`MarkMenu`), d'après `pointsArbre` envoyé par le serveur. Sur ordinateur : les trois lignes seulement.

**À savoir**
- Un joueur équilibré qui place ses points gagne aussi ces effets : au niveau 50 et plus, Endurance au plafond, soit
  12 % de dégâts en moins, en plus de son ancienne force. L'équilibrage des combats n'est inchangé que sans nœud.
- Force reste discrète au début : un nœud = +0,5 % de dégâts.
- Intelligence, Concentration : compétences et forge seulement. « Technique » ne donne pas encore de compétence.
- L'Endurance réduit aussi les coups entre joueurs.

**Simulation** (`ArbreEffets.spec`, niveaux 10 / 50 / 100, face à l'équilibré avec effets) : « tout techniques »
94,8 / 99,4 / 98,3 % ; spécialiste Force : dégâts 104 / 122 / 149 %.

**Tests** : ArbreEffets, ArbreService, ArbreMarque, InterfaceMobile, HudMenuEntries ;
`lune run tools/interface/controler_arbre tout`.

**Studio, à regarder** : glisser sans acheter ; appui maintenu ; son `arbre.noeud` ; la pastille et la pulsation ; les
trois lignes après un niveau ; esquive plus courte ; vie qui revient (s'ajoute à celle de Roblox).

**Non testé** : Studio, le son, la garde des clefs 1 et 7, `ProgressionService` (attributs et `pointsArbre`).
