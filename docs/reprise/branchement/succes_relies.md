# Branchement : les envois des succès (drapeau `rewards`, éteint ; aucun drapeau neuf)

**À commiter tout de suite** : `src/server/services/SuccesEnvois.lua` (neuf). Le commit 779eb6fe contient déjà
`NpcService.lua` qui le charge : sans ce fichier, le dépôt ne démarre pas. Avec lui : les services modifiés
(`git grep -l SuccesEnvois`), `GameEvents.lua`, `tests/SuccesRelies.spec.lua`, cette note.

Rien à ajouter dans les fichiers réservés ni dans Crime, Prison, Pvp, Mount, BossPhase, House, Guilde (`GuildeService`).

## Fait
- `GameEvents` : §4 de `fiche_succes.md`, plus la région déduite pour les faits comptés par région (`GameEvents.zoneDe`),
  sans la montrer aux quêtes. Les services de récolte et de coffre n'ont donc pas changé.
- `SuccesEnvois` : envois, lots de 2 s, anti-triche (groupe : un compagnon une fois, 10 min entre deux ; vente à
  soi-même, coups et morts entre joueurs, mannequin, transports et montures ne comptent pas).
- Phases de boss : lues sur l'attribut `BossPhase`, sans toucher à `BossPhaseService` ; la dernière compte à la victoire.
- La fiche se trompait : le butin de boss émettait déjà `lootCollected`. Il porte maintenant le nom du boss.

## Tests
`lune run tools/lune/run_tests --seulement SuccesRelies SuccesGagnables GuildeJoueurs GuildeService BoutiqueLouee ContratJoueur QueteRare`

## À voir dans Studio, drapeau `rewards` allumé
Tuer un boss, marcher, forger, rejoindre un groupe, vendre au marché : la page Succès avance.

## Limites, non testé
- Rien essayé dans Studio ; région sur le continent non testée.
- La mémoire des compagnons vit le temps d'un serveur. Deux comptes complices peuvent encore gonfler les ventes.
- Vendeur absent : sa vente ne compte pas. Les boss de donjon n'émettent pas `bossKilled`.
- Les écus offerts par les succès (et par l'admin) comptent dans « écus gagnés ».
- Reste sans fait : `carnet_du_chasseur` (espèces vues non gardées dans le profil).
