# Poser les villes sur ton PC

**Le plus simple** : ouvre Claude sur ton PC, dans le dossier du jeu, et écris : « Pose Anse avec docs/reprise/POSE_DES_VILLES.md ». Une seule ville à la fois.

**Rien n'a encore été essayé dans Studio.** Tout a été vérifié par calcul seulement. Il peut y avoir des surprises : c'est normal, prends des captures.

## Avant de commencer (à chaque ville)
1. Fais une copie de la place (Fichier, puis « Enregistrer sous »).
2. Regarde la ligne **Sol** de la ville. Je ne sais pas si son sol est déjà écrit dans la place. D'après les notes, seuls Val d'Aube et Mareval y sont sûrement.
3. Si le sol manque, **c'est à toi de dire oui** avant de l'écrire (cela change le terrain). La commande, avec les nombres de la ville :
   `return require(game.ServerStorage._Outils_carte.Monde.Ecrivain:Clone()).zone({ x0 = , x1 = , z0 = , z1 = , secondes = 100 })`
   Si la réponse dit « à suivre », relance en ajoutant `debut = ` le nombre donné.

## La marche à suivre (la même partout)
1. **Envoyer** chaque fichier `..._maillages.glb` à Roblox (dossier `art/export/envoi/pose`). Roblox donne un numéro. Dans le terminal, un par un : `python tools/carte/lots_village.py noter NOM_maillages NUMERO`
2. **Préparer** : la commande « Lots » de la ville. Elle crée des fichiers `.rbxm`.
3. **Envoyer** ces `.rbxm`, et noter chacun : `python tools/carte/lots_village.py noter NOM NUMERO`
4. **Fabriquer** : dans Studio, barre de commande, pour chaque numéro, jusqu'à « 0 restent » :
   `return require(game.ServerStorage._Outils_carte.Fabrique:Clone())(NUMERO, { secondes = 100, bib = "BIBLIOTHEQUE" })`
5. **Poser** : colle le contenu du fichier « Pose » dans la barre de commande. Si la réponse dit « à suivre », relance. Si Studio refuse un texte trop long, demande à Claude de le mettre dans un ModuleScript.
6. **Regarder** la ville à pied, sur téléphone aussi. Puis demande à Claude d'appliquer les « lignes pour le pilote » de la note de la ville.

**Annuler avec VIDER** : en haut du fichier « Pose », écris `local VIDER = true` et lance-le une fois. Remets `false` ensuite.

**Temps** : je n'ai mesuré aucune pose. Seule base : fabriquer un modèle prend 5 à 15 secondes. Les temps ci-dessous ne comptent que la fabrication.

## Ordre conseillé : des plus petites aux plus grosses

### 1. Anse-aux-Mouettes
- Envoyer : `anm_1`, `anm_2`
- Lots : `python tools/carte/anm_lots.py tous`
- Bibliothèque : `ModelesAnse`
- Pose : `docs/plans_villes/anse/poser.luau`
- Annuler : VIDER
- Sol : à vérifier. x0 -26496, x1 -24448, z0 11136, z1 12800
- Regarder : la jetée, les barques (on les traverse)
- Fabrication : environ 3 à 7 min
- Note : `docs/reprise/branchement/anse_pose.md`

### 2. Dernier-Feu
- Envoyer : `dnf_1` à `dnf_8`
- Lots : `python tools/carte/dnf_lots.py tous`
- Bibliothèque : `ModelesDernierFeu`
- Pose : `docs/plans_villes/dernier_feu/poser.luau`
- Annuler : VIDER
- Sol : à vérifier. x0 -10368, x1 -8960, z0 -9856, z1 -8448
- Regarder : l'échelle de la Tour de Guet, les pierres sous les abris
- Fabrication : environ 3 à 7 min
- Note : `docs/reprise/branchement/dernierfeu_pose.md`

### 3. Brèche-Moulin
- Envoyer : `brm_2`, `brm_3`, `brm_4`, `brm_6`, `brm_10` (`brm_1` est déjà envoyé)
- Lots : `python tools/carte/brm_lots.py tous` (`brm_5` à `brm_10`)
- Bibliothèque : `ModelesBrechemoulin`
- Pose : `docs/plans_villes/brechemoulin/brm_poser.luau` (**pas** `poser.luau`, qui aplanit le terrain)
- Annuler : VIDER
- Sol : à vérifier. x0 -4900, x1 -2252, z0 4300, z1 6100
- Regarder : l'entrée de la Cave, les ailes des moulins
- Fabrication : environ 3 à 7 min
- Note : `docs/reprise/branchement/brm_pose.md`

### 4. Vigile-sur-Neige
- Envoyer : `vgl_1`, `vgl_2`, `vgl_3` (`nord_1` et `nord_2` sont déjà en ligne). Pour les mâts : `python tools/carte/villes/nord_habiller.py nord_3`, envoyer `nord_3.rbxm`, le noter.
- Lots : `python tools/carte/vigile_lots.py tous`
- Bibliothèque : `ModelesVigile` (fabriquer `nord_1` à `nord_3` puis `vgl_1` à `vgl_3`)
- Pose : `docs/plans_villes/vigile/poser.luau`
- Annuler : VIDER
- Sol : à vérifier. x0 4096, x1 7680, z0 -23680, z1 -20096
- Regarder : les socles et marches, la couleur de la neige
- Fabrication : environ 3 à 8 min
- Note : `docs/reprise/branchement/vigile_pose.md`

### 5. Selvent
- Envoyer : `slv_1` à `slv_8`
- Lots : `python tools/carte/selvent_lots.py tous`
- Bibliothèque : `ModelesSelvent`
- Pose : `docs/plans_villes/selvent/poser.luau`
- Annuler : VIDER
- Sol : à vérifier. x0 -16640, x1 -13312, z0 10112, z1 13440
- Regarder : les portes des yourtes, la fluidité (grosse ville)
- Fabrication : environ 3 à 9 min
- Note : `docs/reprise/branchement/selvent_pose.md`

### 6. Brasillon
- Envoyer : `brs_1` à `brs_6`
- Lots : `python tools/carte/brs_lots.py tous`
- Bibliothèque : `ModelesBrasillon`
- Pose : `docs/plans_villes/brasillon/poser.luau`
- Annuler : VIDER
- Sol : à vérifier. x0 12160, x1 15232, z0 6784, z1 9984
- Regarder : les canaux de lave et les ponts, la muraille au nord
- Fabrication : environ 3 à 9 min
- Note : `docs/reprise/branchement/brasillon_pose.md`

### 7. Croquevase
- Envoyer : `crq_1` à `crq_7`
- Lots : `python tools/carte/crq_lots.py tous`
- Bibliothèque : `ModelesCroquevase`
- Pose : `docs/plans_villes/croquevase/poser.luau`
- Annuler : `workspace.Carte.Croquevase:Destroy()`
- Sol : à vérifier. x0 15360, x1 19200, z0 14720, z1 18432
- Regarder : la grande Souche, la fluidité. La ville est à sec (aucun canal creusé)
- Fabrication : environ 3 à 7 min
- Note : `docs/reprise/branchement/croquevase.md`

### 8. Cruxmont
- Envoyer : `crx_1` à `crx_6`
- Lots : `python tools/carte/cruxmont_lots.py`
- Bibliothèque : `ModelesCruxmont`
- Pose : `docs/plans_villes/cruxmont/poser.luau`
- Annuler : `workspace.Carte.Cruxmont:Destroy()`
- Sol : à vérifier. x0 15104, x1 18304, z0 -6400, z1 -3200
- Regarder : les maisons sur la pente. Des noms et des lieux inventés sont à valider par toi (voir la note)
- Fabrication : environ 2 à 7 min
- Note : `docs/reprise/branchement/cruxmont_pose.md`

### 9. Cantelame
- Envoyer : `cnt_1` à `cnt_8`
- Lots : `python tools/carte/cantelame_lots.py`
- Bibliothèque : `ModelesCantelame`
- Pose : `docs/plans_villes/cantelame/poser.luau`
- Annuler : `workspace.Carte.Cantelame:Destroy()`
- Sol : à vérifier. x0 -3328, x1 384, z0 18432, z1 22144
- Regarder : **la fluidité sur téléphone** (le calcul dépasse la limite), la tour de Midi
- Fabrication : environ 3 à 10 min
- Note : `docs/reprise/branchement/cantelame_pose.md`

### 10. Feuillancre (étapes différentes)
- Envoyer : `flc_1` à `flc_8`
- Lots : `python tools/carte/flc_lots.py tous`
- Bibliothèque : `ModelesFeuillancre`
- Pose : `python tools/carte/feuillancre_ville.py` (doit finir par « 0 faute(s) »), envoyer `art/export/envoi/pose/flc_ville.rbxm`, puis dans Studio :
  `local d = game:GetService("InsertService"):LoadAsset(NUMERO):FindFirstChild("flc_pose", true); local M = require(d.poser); return M.poser({ debut = 1, secondes = 100 })`
  Relancer avec le `debut` donné tant que c'est « à suivre ».
- Annuler : même début de ligne, puis `return M.retirer()`
- Sol : à vérifier. x0 22912, x1 26496, z0 -9984, z1 -6528
- Regarder : monter à pied dans les arbres, les trous des passerelles
- Fabrication : environ 3 à 8 min
- Note : `docs/reprise/branchement/feuillancre_pose.md`

### 11. Hautépine (la dernière : elle réécrit le terrain)
- **Dis oui d'abord** : le sol entre x -2816 et 896, z -12672 et -8832 est réécrit. Copie de la place obligatoire.
- Envoyer : `hautepine_1` à `hautepine_7`, et `hautepine_arbres`
- Lots : `python tools/carte/hautepine_lots.py tous`
- Bibliothèque : `ModelesHautepine`
- Pose : `python tools/carte/hautepine_ville.py` (« 0 faute(s) »), envoyer `art/export/envoi/pose/hautepine_ville.rbxm`, puis suivre l’étape 5 de la note (terrain, bâtiments, gardes, arbres).
- Annuler : `M.vider()` retire les objets, **pas le terrain** : pour le retrouver, rouvre ta copie.
- Fabrication : environ 7 à 21 min
- Note : `docs/reprise/branchement/hautepine.md`

## Après les villes

### Port-de-Mareval (déjà posée, petite retouche)
- Rien à envoyer. Colle `docs/plans_villes/mareval/poser.luau`. Annuler : VIDER. Seule la couleur de quelques cases du sol change.
- Note : `docs/reprise/branchement/mareval_pose.md`

### Les routes
- Relance d'abord le calcul : `python tools/carte/routes.py tous`
- Envoyer : `rte_1`, `rte_2`. Lots : `python tools/carte/rte_lots.py tous`. Bibliothèque : `ModelesRoutes`.
- Pose : le fichier `poser.luau` du dossier de la route (dans `docs/plans_routes`), une route à la fois. Commence par `rte_route_du_festival`, `rte_route_de_la_farine`, `rte_porte_sud`, `rte_route_de_l_ouest`, `rte_corniche_des_brisants`.
- Annuler : VIDER (la végétation déplacée revient).
- Sol : le long de la route, il doit être écrit, sinon le script s'arrête. L'écrire = ton accord d'abord.
- Note : `docs/reprise/branchement/routes.md`

## Si quelque chose va mal
Ne répare pas à la main. Annule la ville, prends une capture, envoie-la à Claude.
