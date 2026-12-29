# Relecture sécurité des objets, écus et profils

Commit relu : `fe03d62518d3e3914757068a871206d6ea404bc0` (diff `origin/phase-0/setup...HEAD -- src`). Lecture seule.
Aucun chemin trouvé qui duplique un objet ou crée des écus. Drapeaux concernés éteints par défaut.

## Défauts restants (du plus grave au moins grave)

1. **Moyen. Arme gagnée détruite avec `forgeGestes`** : `ForgeService.lua:293` refuse l'arme, puis `LootService.lua`
   annonce `full = true` (« sac plein ») alors que le sac ne l'est pas. Scénario : profil `tranche`, coffre ou boss
   qui tire une arme. Correction : ne pas tirer d'arme quand `forgeGestes` est allumé, ou la remplacer par une
   récompense et ne pas poser `full`.
2. **Moyen (rare : sac proche de 2 000). Forge en gestes sans compter les coffres** : `shared/logic/ForgeGestes.lua:488-494`
   ne compte que `data.items`. Scénario : 1 900 au sac, 100 au coffre, on forge : total 2 001, le schéma répond
   « too many items » et la sauvegarde immédiate est refusée jusqu'à réparation au chargement.
   Correction : `if DataSchema.bagCount(data) >= DataSchema.MAX_ITEMS`.
3. **Faible à moyen. Fin de pêche avalée** : `PecheService.lua`, remote `PecheTirer` : le résultat de `Peche.step` est
   jeté. Si la ligne casse (ou le poisson s'échappe) pendant cet appel, l'état passe à `idle`, `tick` l'ignore :
   aucun `PecheEtat`, écran bloqué en combat, canne gardée en main. Correction : traiter `casse` et `echappe` là
   aussi (`finishState`).
4. **Faible. Gel d'échange incomplet** : `ArbreService.reinitialiser` (écus), `ForgeSeance.finir` et
   `RepasService.finish` (matériaux) consomment ce qui est proposé dans un échange. Pas de double (la conclusion
   revérifie), mais l'échange échoue. Correction : refuser `in_trade` avec `TradeGel`, comme `ShopService`.
5. **Faible (choix à confirmer). Plats perdus sans avis** : `CuisineSession.lua:194` supprime le plus vieux plat au
   4e ; une déconnexion perd tous les plats prêts (`RepasService.forget`), ingrédients déjà débités.
   Correction : refuser de cuisiner quand trois plats attendent.

## Vus à HEAD, déjà en cours de correction dans le dossier (non commités, à revérifier)

- `LootService.holdDrop` : avec `forgeGestes` et `butinEnAttente`, l'arme refusée passait par l'attente et arrivait
  au sac au butin suivant (prouvé avec `DeathDrops.hold` puis `release`).
- `ForgeService.isInventoryFull` ignorait les coffres (même effet que le défaut 2).
- `DataHealth` : objet de lot ou d'attente accepté par la réparation puis refusé par le schéma (lu seulement).

## Vérifié sans défaut

Remotes forge et arbre (type, cadence, lieu) ; double envoi de la forge ; rien n'attend entre contrôle et écriture
(le filtre de nom relit tout) ; double achat et double réinitialisation de l'arbre ; récolte (jeton, distance,
plafonds) ; ordre des anciens meubles (33 identifiants) ; mort avec niveau perdu sur profil converti ;
profil `tranche` sur sa propre sauvegarde.

À savoir : la version 12 et le nouveau format des meubles s'écrivent sans drapeau. Revenir à l'ancienne version
du jeu après publication refuserait ces profils.

Non vérifié : Studio, échanges et mort à deux joueurs en direct, marché hors ligne.
