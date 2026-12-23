# Rapport anti-plaine (étape 3)

Généré par `simulations/carte/relief.py` (graine 20261215). Grille 1024 x 1024, cellule 129 studs. Pente = dz/dx, quasi plat si pente < 4,5 % (environ 2,6 degrés).

- OK : terrain quasi plat : 5.3 % de la terre (limite 30 %)
- OK : plus grande zone plate continue : environ 2.4 min de marche (limite 3 min)
- OK : plage d'altitude utilisée : 85 % de 20 tranches de 0 à 3,285 studs (limite 70 %)
- OK : bordure côtière en montagne : 1 % (le continent est bordé de côtes)

## Régions (≥ 4 formes de relief à plus de 2 % de leur surface)

- OK : val_d_aube : 7 formes (crête, vallée, versant, falaise, colline, plaine, cuvette) ; altitude 77 à 1,469
- OK : marches_sylvestres : 7 formes (crête, vallée, versant, falaise, colline, plaine, cuvette) ; altitude 35 à 2,225
- OK : cote_des_brisants : 7 formes (crête, vallée, versant, falaise, colline, plaine, cuvette) ; altitude 1 à 1,965
- OK : steppes_d_ocre : 7 formes (crête, vallée, versant, falaise, colline, plaine, cuvette) ; altitude 1 à 2,053
- OK : mer_de_sable : 7 formes (crête, vallée, versant, falaise, colline, plaine, cuvette) ; altitude 1 à 1,750
- OK : basses_fanges : 7 formes (crête, vallée, versant, falaise, colline, plaine, cuvette) ; altitude 1 à 2,222
- OK : terres_de_braise : 6 formes (crête, vallée, versant, falaise, colline, cuvette) ; altitude 32 à 3,189
- OK : couronne_blanche : 7 formes (crête, vallée, versant, falaise, colline, plaine, cuvette) ; altitude 1 à 2,626
- OK : verte_demesure : 7 formes (crête, vallée, versant, falaise, colline, plaine, cuvette) ; altitude 1 à 2,242
- OK : confins_brises : 7 formes (crête, vallée, versant, falaise, colline, plaine, cuvette) ; altitude 1 à 2,398

## Rivières

- OK : fleuve_d_aube : lit strictement descendant (source 1,527 -> 74 studs)
- OK : riviere_de_braise : lit strictement descendant (source 1,470 -> 640 studs)
- OK : riviere_de_la_sylve : lit strictement descendant (source 460 -> 88 studs)
- OK : fleuve_des_brisants : lit strictement descendant (source 268 -> 2 studs)
- OK : riviere_d_ocre : lit strictement descendant (source 364 -> 61 studs)
- OK : riviere_verte : lit strictement descendant (source 281 -> 2 studs)
- OK : fleuve_des_fanges : lit strictement descendant (source 597 -> 2 studs)
- OK : riviere_blanche : lit strictement descendant (source 2 -> 2 studs)
- OK : oued_des_dunes : lit strictement descendant (source 725 -> 74 studs)
- OK : ruisseau_des_titans : lit strictement descendant (source 1,906 -> 2 studs)
- OK : ruisseau_du_val : lit strictement descendant (source 180 -> 87 studs)
- Longueur cumulée des rivières : environ 277 km-studs

## Part des formes (terre)

- crête : 32.8 %
- vallée : 45.1 %
- plateau : 0.0 %
- versant : 29.8 %
- falaise : 37.7 %
- colline : 23.3 %
- plaine : 6.6 %
- cuvette : 12.9 %

Remarque : la hauteur de la carte est schématique-réelle (max 4,308 studs). L'import terrain Roblox est limité à ±32 000 studs de côté : chaque lieu (option A) est découpé à l'étape 5.
