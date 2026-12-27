# Rapport anti-plaine (étape 3)

Généré par `simulations/carte/relief.py` (graine 20261215). Grille 1024 x 1024, cellule 129 studs. Pente = dz/dx, quasi plat si pente < 4,5 % (environ 2,6 degrés).

- OK : terrain quasi plat : 9.4 % de la terre (limite 30 %)
- **ÉCHEC** : plus grande zone plate continue : environ 4.0 min de marche (limite 3 min)
- OK : plage d'altitude utilisée : 100 % de 20 tranches de 0 à 4,040 studs (limite 70 %)
- OK : bordure côtière en montagne : 1 % (le continent est bordé de côtes)

## Régions (≥ 4 formes de relief à plus de 2 % de leur surface)

- OK : val_d_aube : 7 formes (crête, vallée, versant, falaise, colline, plaine, cuvette) ; altitude 85 à 1,609
- OK : marches_sylvestres : 7 formes (crête, vallée, versant, falaise, colline, plaine, cuvette) ; altitude 38 à 2,364
- OK : cote_des_brisants : 7 formes (crête, vallée, versant, falaise, colline, plaine, cuvette) ; altitude -60 à 2,249
- OK : steppes_d_ocre : 7 formes (crête, vallée, versant, falaise, colline, plaine, cuvette) ; altitude -60 à 2,182
- OK : mer_de_sable : 7 formes (crête, vallée, versant, falaise, colline, plaine, cuvette) ; altitude -60 à 1,821
- OK : basses_fanges : 7 formes (crête, vallée, versant, falaise, colline, plaine, cuvette) ; altitude -60 à 2,599
- OK : terres_de_braise : 7 formes (crête, vallée, versant, falaise, colline, plaine, cuvette) ; altitude 54 à 4,193
- OK : couronne_blanche : 8 formes (crête, vallée, plateau, versant, falaise, colline, plaine, cuvette) ; altitude -60 à 4,000
- OK : verte_demesure : 7 formes (crête, vallée, versant, falaise, colline, plaine, cuvette) ; altitude -60 à 2,530
- OK : confins_brises : 7 formes (crête, vallée, versant, falaise, colline, plaine, cuvette) ; altitude -60 à 2,810

## Rivières

- OK : fleuve_d_aube : lit strictement descendant (source 1,527 -> 74 studs)
- OK : riviere_de_braise : lit strictement descendant (source 1,329 -> 640 studs)
- **ÉCHEC** : riviere_de_la_sylve : lit strictement descendant (source 121 -> 88 studs)
- OK : fleuve_des_brisants : lit strictement descendant (source 164 -> 2 studs)
- OK : riviere_d_ocre : lit strictement descendant (source 61 -> 61 studs)
- OK : riviere_verte : lit strictement descendant (source 784 -> 2 studs)
- OK : fleuve_des_fanges : lit strictement descendant (source 597 -> 2 studs)
- OK : riviere_blanche : lit strictement descendant (source 2 -> 2 studs)
- OK : oued_des_dunes : lit strictement descendant (source 342 -> 74 studs)
- OK : ruisseau_des_titans : lit strictement descendant (source 1,236 -> 2 studs)
- OK : ruisseau_du_val : lit strictement descendant (source 180 -> 87 studs)
- Longueur cumulée des rivières : environ 277 km-studs

## Part des formes (terre)

- crête : 23.5 %
- vallée : 33.6 %
- plateau : 0.4 %
- versant : 33.5 %
- falaise : 14.8 %
- colline : 34.0 %
- plaine : 13.4 %
- cuvette : 17.3 %

Remarque : la hauteur de la carte est schématique-réelle (max 5,600 studs). L'import terrain Roblox est limité à ±32 000 studs de côté : chaque lieu (option A) est découpé à l'étape 5.
