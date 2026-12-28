# À faire directement dans Roblox Studio

Demande du créateur (27 décembre) : ce qui va plus vite dans Studio s'y fait, avec toutes les mesures. L'Atelier garde ce qui demande de sculpter. Si une ligne te paraît meilleure en modèle, remets-la dans `DEMANDES_3D.md`.
Règles communes : pièces ancrées, `CastShadow` coupé sous 1 stud, variantes `RF_` permises sur les pièces (pas sur le terrain), un modèle répété = un seul gabarit cloné.

## 1. Monstres des fiches (le plus rentable)
`docs/monstres/INSTALLER_LES_MONSTRES.md` : installation, puis mort, serpents et parties souples, une fois pour les 127.

## 2. Pont en dos d'âne de Croquevase (demande 36) : modèle repris par Atelier
Les mesures restent valables ; Studio pose le modèle livré.
Entre deux îlots, longueur L (25 tracés dans `docs/plans_villes/croquevase/plan.json`, clé `rues`, genre `pont`), largeur 7, 7 studs libres au milieu.
- Tablier : `n = arrondi(L / 1,1)` planches `WoodPlanks` de 7 × 0,5 × 1,3. Pour `t` de 0 à 1 : hauteur = `h × 4t(1 − t)`, avec `h` = 7 studs au-dessus de l'eau moins la hauteur de la berge ; chaque planche est tournée selon la pente, avec un écart de couleur de 6 % et de 1° au hasard.
- Pente : 25° au plus. Si L est trop court, baisser `h`.
- Deux longerons dessous (`Wood`, 0,8 × 1), découpés en 8 segments. Garde-corps : poteaux ronds de 0,5 tous les 6 studs, hauts de 3,2, et une corde (`Beam` ou cylindre de 0,2) qui pend de 0,4 entre deux.
- Deux paires de pieux de 1,1, plantés à 4 studs sous l'eau. Collision : un seul bloc incliné par segment de longeron, planches sans collision.

## 3. Brise-vent de feutre de Selvent (demande 37) : modèle repris par Atelier
Les mesures restent valables ; Studio pose le modèle livré.
Arc de 60 studs, rayon 45, haut de 16 : 11 poteaux ronds (0,7, `Wood`, penchés de 6° vers l'intérieur) et 10 panneaux `Fabric` de 6,2 × 13 × 0,3. Une bande de couleur du clan en haut (2 studs), une corde tous les 4 studs de haut, un hauban à chaque bout. Cercles des 14 clans : `plan.json`, clé `places`. Une couleur par clan, au choix dans : rouge brique #A5432F, ocre #C98B4A, safran #D9A43B, indigo #35507A, vert olive #6F7A3A, turquoise #4C8C8A, prune #6E3F5C ; deux clans voisins jamais de la même couleur.

## 4. Escaliers et soutènements de Mareval (demande 18) : modèle repris par Atelier
Les mesures restent valables ; Studio pose le modèle livré.
Marche 0,75 de haut, 1,5 de profondeur, 10 de large (`Limestone`, nez clair de 0,15). Volées de 12 marches, palier de 8, muret de 1,2 × 3 avec couvertine débordant de 0,25. Mur : blocs de 4 à 7 × 3 × 2 en rangs décalés, fruit de 5 %, pilastre tous les 24 studs, barbacane tous les 16. Collision de la volée : une rampe invisible (26,6°), marches sans collision.

## 5. Petites pierres au sol (demande 13)
Pars de `rocher_petit_a`, `rocher_petit_b`, `rocher_moyen_a` et `eboulis_mousse` (`art/export/carte/rochers/`) : réduits à 0,5 à 2 studs, tournés au hasard, trois teintes, enfoncés d'un tiers. Semis : bord des chemins (tous les 5 à 9 studs), rives, pied des parois. Pas de collision sous 1 stud.

## 6. Meubler les maisons (demande 25)
Réutilise les intérieurs déjà livrés (Val d'Aube, Brèchemoulin, scierie, pavillon) comme gabarits : cuisine, chambre, atelier, boutique. Change trois couleurs, tourne ou retire un meuble sur cinq, montre-les seulement à moins de 60 studs. Écris-nous la liste des pièces qui manquent, nous les ferons en un lot.

## 7. Sols, canaux et eau
Creusement de Croquevase, cales sous les tentes de Selvent (cylindres de bois de 0,8, un par poteau), fumée des cheminées, lanternes et poussière : terrain, `ParticleEmitter` et `PointLight`, donc chez toi.
