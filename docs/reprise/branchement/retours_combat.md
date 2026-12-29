# Retours de combat : branchement

Drapeau `retoursCombat` (éteint).

## Déjà là, non doublé
`CombatController` : réponse immédiate (animation, son, impact, arrêt sur image, secousse), chiffres, compteur de coups. `VfxPlayer` : secousse, éclat d'un gros coup. `MonsterVisuals` : la cible blanchit au coup. `HitFeelController` reste non branché (rien à reprendre de son halo : la cible blanchit déjà).

## Lignes à ajouter
- `ServerConfig.lua`, table `features` : `retoursCombat = false,`
- `init.client.lua`, après `controller("VfxController", …)` :
  `controller("RetoursCombatController", function() return require(script.controllers.RetoursCombatController) end)`
- `StringsExtra.lua` : charger `textes/RetoursCombat` comme les voisins (sans la ligne, les textes marchent quand même).
- `ServerConfig.lua` : ajouter `"retoursCombat"` au profil d'essai voulu.

## Sans drapeau (corrections)
- `VfxPlayer` : les effets ne sont plus détruits à 2,5 s (garde-fou à 8 s).
- `FinisherService` : on n'équipe que la finition par défaut ou gagnée (`grant`) ; Studio accepte tout (page Test, réservée à Studio). Rien ne donne ni ne sauvegarde encore de finition.

## Sons manquants (agent `sons`, `SfxData.combat`)
`xp` (expérience reçue ; remplacé par `charge`), `skillRefused` (remplacé par `reload`), `skillReady` (retour de compétence : muet pour l'instant).

## Tests
`RetoursCombat`, `FinisherPossession`, `Finisher`, `IntegrationCombat`, `HudLayout`.

## À regarder dans Studio (téléphone)
Ruban vers l'avant-bras gauche ; ligne « +N expérience » qui s'allonge (au doigt, elle occupe la bande du guide) ; éclat d'un critique fort (dosage) ; case sombre, secondes rouges, éclat au retour.

## Non testé
Tout l'affichage (vu nulle part). Les arcs de boss n'existent pas encore : l'éclat suit `BossPhaseChanged` ; l'agent des barres appellera `RetoursCombatController.arcBroken()` (retirer alors l'écoute, sinon rien de grave : 2 par seconde au plus).
