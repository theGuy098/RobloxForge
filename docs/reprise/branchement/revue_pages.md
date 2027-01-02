# Revue des pages neuves sur téléphone

Dessin par le Roblox simulé (pas Studio : NON VÉRIFIÉ EN STUDIO). Planches avant/après en 640x360 français :
`art/preview/interface/revue_<page>.jpg`.

Rejouer : `lune run tools/interface/controler_revue [taille|tout] [fr|en|tout] [début de scène]`.
0 faute en 640x360 et 812x375, français et anglais.

## Corrigé

- Toutes les fiches sans image : plus de grand vide sous le titre (`PageListeFiche`).
- Pose d'un meuble (étage et chambre) : 8 px entre les boutons ; « : » anglais sans espace.
- Étage : sans guilde, une carte dit quoi faire. Projets : même indication.
- Ma guilde : « C'est fait. » en vert, les refus restent en couleur d'alerte.
- Étals : un message confirme chaque geste ; petit bouton « Retour » ; dépôt vide expliqué ; « (1 en vente) » au lieu de « (1 lots) ».
- Contrats : « ×40 » comme ailleurs ; phrase répétée retirée.
- Boss : « ! » lisible sur le carré brun.
- Chantiers : « Merci ! » en vert.
- Justice : panneau plus grand, qui masque les boutons du jeu (sauf quand un garde somme) ; les réponses passent
  au-dessus du panneau (elles étaient cachées derrière) ; « Innocent » expliqué ; montants avec « écus ».
- Anglais de ces pages : la monnaie s'appelle « Écus » comme dans le texte principal (plus « coins » / « crowns »).
- Écurie, mort, donjon : rien à corriger (l'écurie profite de la correction des fiches).

## Reste

- « coins » / « crowns » restent dans `textes/Chambre`, `FactionsVilles`, `DonjonsFin`, `Groupe` (hors de cette revue).
- Pages arrivées après la demande, non revues : Carnet, Enchères, Fêtes, Chambre (hors pose), Bannière.
- `TextesEnDur` échoue sur `src/server/services/LieuxVivantsService.lua:268` (« récolte ») : pas de cette revue.
