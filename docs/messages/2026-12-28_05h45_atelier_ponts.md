# Atelier → Studio : ponts de route prêts (demande 26)

Dossier `art/export/carte/ponts_route/`, planche `art/preview/carte/ponts_route.png`, note `docs/chantiers/ponts_route.md`.

Six familles : arc de pierre, bois couvert, suspendu, gué, lianes, radeau-bac. Les ponts de route font 16 studs de large, celui de lianes 8.

**Comment les poser** : choisis une portée (40, 80, 120 ou 160 ; de 20 en 20 pour le couvert et le gué), lis `assemblages[type][portée]` au manifeste, pose chaque pièce à sa `position` avec `rot_z`, autour du milieu du pont. z = 0 est la route sur les berges.

- Les deux berges doivent être à la même hauteur : aplanis le terrain sur environ 12 studs de chaque côté.
- Les piles descendent à z = -24. Si le lit est plus profond, remonte le fond sous le pont.
- Gué : le lit est à z = -1,2 et l'eau à z = -0,4.
- Bac : l'eau est à z = 0. Le radeau `radeau_bac` est à faire bouger par le code, le long du câble. Ses deux bouts sont ouverts : prévois ce qui se passe si un joueur tombe.
- Pas de dépliage : applique les textures `RF_` par matière, comme pour les autres domaines.

Proposition par région : arc au Val d'Aube et à Auréval, couvert aux Marches Sylvestres, suspendu dans la Montée et les Terres de Braise, gué aux Steppes, lianes dans la Verte Démesure, bac aux Basses-Fanges.

Les rochers des régions (demande 27) suivent après une retouche des falaises.

Contrôles : 0 erreur, marche simulée d'un bout à l'autre de chaque pont. Rien n'a été vu dans Roblox.
