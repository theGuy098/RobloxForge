# Tous les drapeaux allumés ensemble (essai hors Studio, 1er janvier 2027)

Tests : `tests/ToutEnsemble.spec.lua` (environ 1 min) et `tests/FichiersSuivis.spec.lua`.

## Ce qui tient
Les deux init démarrent ; aucun remote, entrée de menu, touche ou invite en double ; un joueur arrive, récolte,
tue un monstre et un boss, finit un donjon, vend au marché, fonde une guilde, meurt, part ; son profil se relit et
passe le schéma ; aucun magasin du vrai jeu n'est ouvert. Boss : `bossKilled` OU `monsterKilled`, jamais les deux.

## Corrigé
- `src/client/ui/Hud.lua` : les pages Compétences et Boss n'ont pas de `start` (erreur à l'arrivée).
- `src/client/ui/PageManager.lua` (`whenFree`) : cadeau du jour et notes de version se fermaient l'un l'autre.
- `tools/demarrage/essai.luau` : profil gardé entre deux sessions, magasins en mémoire, point de réapparition.

## À corriger (fichiers réservés ou choix à faire)
- `src/shared/data/StringsExtra.lua` (liste des paquets, vers la ligne 50) : `textes/Montures` n'est pas chargé ;
  l'entrée « Écurie » du menu n'a pas de texte. Ajouter `Montures = optional("Montures", "mounts"),` et retirer la
  ligne correspondante de `CONNUS` dans le test.
- `src/client/init.client.lua` lignes 314 et 333 : `TutorialHint` demandé par deux drapeaux ; un seul démarre
  (voulu), un avis reste dans la console.
- `src/server/services/RespawnService.lua` ligne 124 (`bringToLastPlace`) : un prisonnier qui revient est mis en
  cellule puis ramené en ville ; la laisse de `PrisonService` le remet en cellule au tour suivant.
- `src/client/ui/GoldWindow.lua` ligne 48 (`free`) : ne regarde pas les fenêtres déjà capturées ; un appel de quête
  rare peut fermer le cadeau du jour.

## Garde-fou git
`FichiersSuivis` échoue tant qu'un fichier suivi requiert un fichier pas encore `git add`. Rouge pendant que des
agents travaillent : normal. Il doit être vert juste avant chaque envoi.
