# Villes lointaines : échange proche / lointain (drapeau `villesLointaines`)

## Ce qui est fait

- `VilleLodController` (il dormait, personne ne l'appelait) suit maintenant aussi les villes posées : tout modèle de
  `Workspace.Carte` qui a un « Visuel », dans toutes les villes. Son ancien travail (îlots `VilleIlot`) est inchangé.
- Loin, il montre une copie locale prise dans `ReplicatedStorage.ModelesLointains.lod1` ou `.lod2`, et rend
  transparent le visuel proche et ses intérieurs. Les collisions, portes, points et repères ne sont jamais touchés ;
  la copie ne se touche pas (ni collision, ni rayon, ni contact).
- Deux distances : on passe au lointain à 170 studs et on revient à 150 (très lointain : 370 et 350), mesurées au bord
  du modèle. En qualité basse elles raccourcissent, jamais sous 110.
- Par image : 60 modèles regardés et 3 échangés au plus.
- Modèle lointain absent : le proche reste. Bibliothèque absente : rien n'est suivi, le jeu est identique.
- Fenêtres : si la version lointaine n'a pas de pièce `Glow`, les vitres proches restent.
- Choix et travail borné : `src/shared/logic/VillesLod.lua`, testé par `tests/VillesLod.spec.lua`.

## Lignes pour le pilote

`src/shared/data/ServerConfig.lua`, dans `features` :

```lua
villesLointaines = false, -- versions lointaines des villes : envoyer les LOD, puis essayer sur téléphone
```

`src/client/init.client.lua`, avec les autres `startOptional` :

```lua
startOptional("villesLointaines", "VilleLodController", function()
	return require(script.controllers.VilleLodController)
end)
```

`tests/FeatureFlags.spec.lua` : ajouter `"villesLointaines"` à `EXPECTED_FLAGS`.

## Envois

La liste par ville est dans `docs/plans_villes/villes_lointaines.md` (et `.json`) : 364 fichiers LOD1 et 251 fichiers
LOD2 sans doublon. Dans la place, ranger chaque version sous le nom du modèle proche, au même repère (origine et
orientation), avec les mêmes noms de pièces (les couleurs des maisons sont reprises par nom).

**L'outil qui envoie et range les LOD n'existe pas** : la chaîne actuelle (lots puis Fabrique) n'envoie que les modèles
entiers. C'est le travail qui reste avant d'allumer le drapeau.

Sans LOD : surtout les maisons de Brèchemoulin (21 modèles), quelques meubles de l'Anse et de Hautépine, et à Mareval
`pile_de_sacs` et `quai_nu`. Les arbres de Hautépine et de Feuillancre hors manifeste ne sont pas dans la liste.

## Gain à Port-de-Mareval (calcul, pire direction)

| Vue | Aujourd'hui | Qualité haute | Qualité basse (échelle 0,5) |
|---|---|---|---|
| quai devant la criée | 1 385 552 | 375 067 | 245 075 |
| arrivée par la route | 1 812 404 | 462 792 | 333 768 |
| quai sud | 1 877 319 | 412 983 | 306 576 |
| quai nord | 1 609 675 | 397 696 | 299 279 |
| rue haute | 1 613 006 | 442 149 | 306 441 |

Le plafond de 500 000 est tenu sur les cinq vues. « Aujourd'hui » est un calcul sans rien cacher (mesure Studio du
28 décembre : 846 837 depuis le quai) : le gain réel sera plus petit que l'écart du tableau.

## Prouvé / non prouvé

- Prouvé hors Studio : tests de la logique, essai du contrôleur avec de faux objets (copie intouchable, proche caché
  puis remis, collisions intactes, pièce arrivée en retard, arrêt), selene et types sans erreur.
- Non prouvé : tout ce qui est Roblox (streaming, alignement des LOD importés, coût sur téléphone, éclairage de nuit à
  distance). À essayer dans Studio puis sur un téléphone.
