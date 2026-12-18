# Intégration des phases et télégraphes de boss (W9_T4)

Ce document décrit le service serveur et le contrôleur client qui annoncent les phases des boss et les
zones au sol de leurs compétences nommées. Il est **désactivé par défaut** (drapeau `bossTelegraph`) et
n'est branché nulle part : les lignes à ajouter sont dans `docs/rapports_agents/W9_T4_boss.md`.
Aucune vérification en Studio.

## 1. Ce que fait le système

| Fichier | Rôle |
|---|---|
| `src/shared/logic/BossTelegraphPlan.lua` | Logique pure : transforme une compétence (formes relatives à une ancre) en zones du monde, avec un préavis affiché d'au moins 0,9 s. |
| `src/shared/data/remotes/BossPhases.lua` | Remotes serveur vers client `BossPhaseChanged` et `BossTelegraph`. |
| `src/server/services/BossPhaseService.lua` | Surveille les boss vivants, calcule la phase (`BossPhases`), publie l'état et envoie les annonces. |
| `src/client/controllers/BossTelegraphController.lua` | Dessine les zones (parts neutres, Neon ou ForceField, transparentes, sans collision). |

Le service **n'inflige aucun dégât**. Il ne touche ni à `MonsterService` ni à la logique de combat.

### Identification d'un boss

Un boss est un `BasePart` du dossier `Workspace.Greybox` dont l'attribut `Boss` vaut `true` (posé par
`WorldService`, comme le lit `BossBar`). Son identifiant est l'attribut `Species`, qui doit être une clé de
`BossPhaseData.bosses`. Un boss sans entrée dans les données est ignoré. Les PV viennent des attributs
`Health` et `MaxHealth` posés par `WorldService`.

### Cycle du service

Le service tourne toutes les 0,25 s (`TICK_SECONDS`) :

1. Il recherche les nouveaux boss dans `Greybox` et oublie ceux qui ont disparu.
2. Pour chaque boss, il envoie les PV à `BossPhases:onHealth` et appelle `onTick`.
3. Un changement de phase met à jour l'attribut `BossPhase`, annule l'annonce en cours et envoie
   `BossPhaseChanged` aux joueurs à moins de 150 studs. Un enrage pose `BossEnraged`.
4. Pendant la transition (boss invulnérable), aucune annonce n'est faite.
5. Sinon, à intervalle régulier (9 s divisées par la cadence de la phase), il annonce la compétence
   suivante de la phase courante. La rotation est déterministe : pas de tirage aléatoire. Les attaques
   génériques (`m1`, `charge`, `cone`) ne sont pas annoncées, car elles n'ont ni nom ni forme dans
   `BossPhaseData`.
6. L'annonce n'a lieu que s'il y a un joueur à moins de 150 studs. Ce joueur est la cible : le point visé
   est sa position à cet instant. Le « devant » du boss oriente les formes relatives.
7. La signature d'un boss est toujours annoncée en danger `rouge`. Les autres compétences prennent le
   danger de leur phase : jaune, orange, puis rouge.

### Invocations

`BossPhases` produit aussi des évènements `summon`. Ce service ne les traite pas : il ne fait qu'annoncer.
Les invocations d'adds restent à brancher dans `MonsterService`.

## 2. Remotes et attributs

Remotes (`ReplicatedStorage.Remotes`, déclarés dans `BossPhases.lua`, type `serverEvent`) :

- `BossPhaseChanged` : `{ boss, phase, text, endsAt }`.
- `BossTelegraph` : `{ boss, skill, name, danger, startedAt, endsAt, zones }`. Chaque zone contient `shape`
  (en coordonnées du monde), `startedAt`, `windup`, `danger`, `pattern` et `color`. Le client n'a aucun calcul
  de position à faire.

Attributs sur la partie du boss :

- `BossPhase` (nombre) : phase courante, 1 à 3.
- `BossEnraged` (booléen) : vrai une fois l'enrage déclenché.
- `BossTelegraph` (texte) : nom de la compétence annoncée, vide quand l'annonce est terminée.

## 3. Drapeau et branchements

Le drapeau `bossTelegraph` vaut `false` par défaut. Il sert à la fois côté serveur (`init.server.lua`) et
côté client (`init.client.lua`, via `startOptional`). Les lignes exactes sont dans le rapport de tâche.

## 4. Limites

- **Ne pas activer avant la logique de frappe.** Les compétences nommées (`claquement_de_pinces`, etc.)
  n'ont pas encore d'exécution côté serveur. Avec le drapeau actif, le joueur voit une zone qui ne frappe
  rien. Le drapeau doit rester `false` tant que `CombatService` ou `MonsterService` ne frappe pas ces zones.
- **Préavis.** Le plancher de 0,9 s est appliqué à l'affichage, sans modifier `BossPhaseData`. Les
  compétences lourdes ont 1,2 s, au-dessus du minimum tactile de `Telegraph.minWindup` (1,15 s). Les préavis
  inférieurs à 0,9 s, que signale la note de conception, concernent les attaques génériques, hors de ce
  service.
- **Diffusion.** Les annonces partent en `RemoteService.push` vers chaque joueur à portée. Le coût dépend du
  nombre de joueurs proches et non du nombre de joueurs du serveur.
- **Motifs.** Le danger se lit par le motif, et non par la seule couleur : plein (Neon), rayé (Neon plus
  transparent), pointillé (ForceField). Le rendu réel reste à valider en Studio.
- **Qualité.** `QualitySafe.densityScale()` réduit le nombre de tranches d'anneau et de cône, avec un plancher
  de 0,25 et un plafond de 90 parts par zone.
- **Non vérifié en Studio.** Hauteur du sol (rayon depuis 600 studs), lisibilité sur mobile, coût de rendu,
  précision des formes.
