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

## Installer les modèles lointains (pas à pas, dans Studio)

Les fichiers sont prêts dans `art/export/envoi/loin/`. Commence par **Mareval : `loin_01`**, seul, puis regarde en jeu
avant de faire les autres. Aucun numéro d'envoi à noter.

1. Ouvre la place dans Studio, sans lancer le jeu (mode Edit).
2. Menu **Fichier > Importer en 3D** (File > Import 3D). Choisis `loin_01_maillages.glb`.
   Dans la fenêtre d'import : laisse « envoyer sur Roblox » coché, et **décoche** « importer comme un seul maillage ».
   Clique Importer. Un tas de morceaux apparaît : c'est normal, ne les déplace pas un par un.
3. Dans l'Explorateur, clic droit sur **Workspace > Insérer depuis un fichier** (Insert from File).
   Choisis `loin_01.rbxm`. Un objet `LotLointain_loin_01` apparaît.
4. Ouvre la barre de commande (menu Vue > Barre de commande). Copie tout le fichier
   `tools/studio/installer_lointains.luau`, colle-le dans la barre, appuie sur Entrée.
5. Regarde la sortie (menu Vue > Sortie) : « 115 rangés ... 0 restent ». S'il reste quelque chose, refais l'étape 4.
6. Enregistre. C'est fini : les morceaux importés ont été rangés dans `ServerStorage.ImportsLointains`.

**Annuler** : dans le script, mets `ANNULER = true` à la première ligne utile, et colle-le à nouveau.

Relancer ne fait pas de doublon. Un modèle que ce script n'a pas rangé n'est jamais remplacé.

| Lot | Villes | LOD1 | LOD2 | Taille du .glb |
|---|---|---|---|---|
| `loin_01` | Mareval (posée) | 66 | 49 | 7,9 Mo |
| `loin_02` | Anse, Brasillon, Brèchemoulin | 58 | 28 | 8,8 Mo |
| `loin_03` | Cantelame | 37 | 19 | 9,9 Mo |
| `loin_04` | Croquevase, Cruxmont, Dernier Feu | 78 | 43 | 14,1 Mo |
| `loin_05` | Feuillancre | 30 | 29 | 8,6 Mo |
| `loin_06` | Hautépine | 35 | 26 | 10,4 Mo |
| `loin_07` | Selvent, Vigile | 60 | 49 | 14,2 Mo |

Un modèle commun à plusieurs villes est dans le premier lot qui l'utilise : Mareval d'abord.

**8 versions très lointaines écartées** (elles ne ressemblaient plus à leur modèle : toit ou morceaux manquants) :
`barque_tableau`, `quai_coin`, `souche_brulee`, `croquevase_maison_anguilles`, `croquevase_maison_barque`,
`croquevase_maison_tourbier`, `feuillancre_maison_ruche`, `puits_a_sec`. Le jeu montre leur version lointaine simple.
À refaire côté 3D, puis relancer `python3 tools/carte/lots_lointains.py`.

Les noms de pièces et les repères des autres ont été comparés au modèle entier. La liste par ville est dans
`docs/plans_villes/villes_lointaines.md`. Sans LOD : surtout les maisons de Brèchemoulin, quelques meubles de l'Anse et
de Hautépine, et à Mareval `pile_de_sacs` et `quai_nu`.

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
- `installer_lointains.luau` a été essayé avec de faux objets sur le vrai lot de Mareval (115 rangés, relance sans
  doublon, annulation), pas dans Studio : l'importateur 3D (noms, orientation) reste à voir.
- Non prouvé : tout ce qui est Roblox (streaming, alignement des LOD importés, coût sur téléphone, éclairage de nuit à
  distance). À essayer dans Studio puis sur un téléphone.

**Dans GitHub** : seul le gros fichier de Mareval (`loin_01_maillages.glb`) y est. Les autres (67 Mo) se refont avec `python3 tools/carte/lots_lointains.py` et seront ajoutés quand leurs villes seront posées.
Les petits `.rbxm` ne sont jamais dans GitHub (règle du dépôt) : `python3 tools/carte/lots_lointains.py` les écrit sur le PC.
