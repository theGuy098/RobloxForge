# Branchement : atelier (réparer, fondre, améliorer, nommer) et récompenses

Drapeau : `atelier`, déjà déclaré, éteint. Services, page et remotes sont déjà branchés.

## Lignes à ajouter (pilote)
`src/shared/data/ServerConfig.lua`, profil `tranche`, `features`, après `"verrouillage",` :
```lua
			"atelier",
```
Rien d'autre.

## Corrigé
- Sur l'enclume, l'invite de la forge cachait celle de l'atelier : les deux sont visibles (celle de l'atelier 90 px au-dessus, touche P).
- Après une réparation, les écus à l'écran et les matières de l'établi n'étaient pas rafraîchis.
- Réparation plafonnée à 5 minutes de revenu (un objet brisé en coûtait 25 à 60).
- Usure visible dans la liste ; ce qui manque et comment l'obtenir ; réponse remontée en haut de page.
- Page renommée « Entretien » (l'établi s'appelle déjà « Atelier »).
- `RewardService` n'envoyait jamais l'état du jour (ni `pushInitial` ni `forget` appelés).
- `RepairService.spec` : objet de départ à 95 au lieu de 80 (sous le plafond, le prix monte encore) ; même attente.

## Peuvent-ils entrer dans `tranche` ?
- `characterSheet` : **non**. La fiche calcule l'arme d'après le catalogue (`ItemCompare.resolve`) : niveau forgé, qualité,
  +N et usure ignorés, donc chiffres faux ; elle double la page Personnage.
- `rewards` : **oui en français, pas encore en anglais** : noms et descriptions des succès (`AchievementData`)
  s'affichent en français. À équilibrer : 100 à 600 écus par jour pour ~300 par heure au niveau 1.

## Tests
`lune run tools/lune/run_tests Atelier`, `RepairService`, `RewardParcours`, `RewardFlow`.

## Dans Studio (téléphone, 667x375, français puis anglais)
Enclume : deux invites distinctes. Mourir (niveau 5+), Entretien : état 90 %, réparer (les écus baissent), +1, fondre.

## Non testé
Studio : invites, page à l'écran, clavier du téléphone sur le nom. Deux joueurs (réparer pour un autre).

## À régler hors de l'atelier
Au Val d'Aube, rien ne donne `fer_brut` ni `bois_cendre` à la récolte (`GatherRegions.lua`, `val_d_aube` : minerai et bois
d'autres noms). Lingots et planches de +1 viennent donc de la fonte (une lame des cinq gestes en rend 1 et 1),
des quêtes et des donjons.
