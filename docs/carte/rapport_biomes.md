# Rapport des biomes (étape 4)

Généré par `simulations/carte/biomes.py` (graine 20261216). Chaque biome de surface vient de la carte ; les biomes ponctuels (îles flottantes, archipel, souterrains) sont déclarés dans `docs/carte/biomes_points.json` et seront posés à l'étape 5 à 7.

- OK : 42 biomes présents sur 42 (minimum 35)

## Surface par biome (zone jouable : plus grand disque inscrit, minimum 4 minutes de marche)

| Biome | Surface (km² studs) | Plus grand disque (min de marche) | Statut |
|---|---|---|---|
| prairie_vallonnee | 560 | 6.6 | OK |
| bocage_agricole | 352 | 8.8 | OK |
| foret_feuillus | 714 | 8.2 | OK |
| foret_coniferes | 46 | 1.7 | petit (< 4 min) |
| vallee_fluviale | 352 | 6.6 | OK |
| marais_tempere | 367 | 9.4 | OK |
| lande_bruyere | 333 | 5.9 | OK |
| falaises_calcaires | 53 | 4.4 | OK |
| taiga | 341 | 7.8 | OK |
| toundra | 116 | 4.0 | petit (< 4 min) |
| glacier | 0 | 0.5 | petit (< 4 min) |
| hauts_pics_enneiges | 591 | 10.5 | OK |
| foret_givree | 83 | 3.8 | petit (< 4 min) |
| fjords | 58 | 3.8 | petit (< 4 min) |
| desert_dunes | 572 | 7.8 | OK |
| desert_rocheux | 361 | 4.3 | OK |
| canyons_mesas | 401 | 5.0 | OK |
| savane | 567 | 8.0 | OK |
| steppe | 54 | 3.0 | petit (< 4 min) |
| oasis | 60 | 3.2 | petit (< 4 min) |
| salines | 102 | 5.4 | OK |
| jungle | 870 | 9.8 | OK |
| mangrove | 465 | 7.1 | OK |
| foret_bambous | 313 | 4.7 | OK |
| archipel_tropical | 0 | - | ponctuel (carte de points) |
| foret_nuages | 154 | 3.3 | petit (< 4 min) |
| volcan_actif | 2 | 0.8 | petit (< 4 min) |
| plaine_cendres | 247 | 6.1 | OK |
| champs_geothermiques | 177 | 4.0 | petit (< 4 min) |
| plateau_foudroye | 197 | 8.3 | OK |
| foret_petrifiee | 143 | 4.6 | OK |
| cote_rocheuse | 240 | 4.4 | OK |
| plages_dunes_cotieres | 678 | 2.5 | petit (< 4 min) |
| recifs | 0 | 0.3 | petit (< 4 min) |
| lacs_altitude | 11 | 2.3 | petit (< 4 min) |
| grottes_cristallines | 0 | - | ponctuel (carte de points) |
| gouffres_profonds | 0 | - | ponctuel (carte de points) |
| foret_champignons | 92 | 4.4 | OK |
| bois_feerique | 112 | 8.0 | OK |
| iles_flottantes | 0 | - | ponctuel (carte de points) |
| terres_corrompues | 611 | 10.1 | OK |
| champ_bataille_ancien | 260 | 6.3 | OK |

## Biomes par région (minimum 3)

- OK : val_d_aube : 4 biomes à plus de 3 % (prairie_vallonnee, bocage_agricole, foret_feuillus, vallee_fluviale)
- OK : marches_sylvestres : 6 biomes à plus de 3 % (foret_feuillus, foret_coniferes, vallee_fluviale, marais_tempere, hauts_pics_enneiges, bois_feerique)
- OK : cote_des_brisants : 7 biomes à plus de 3 % (prairie_vallonnee, vallee_fluviale, lande_bruyere, falaises_calcaires, hauts_pics_enneiges, cote_rocheuse, plages_dunes_cotieres)
- OK : steppes_d_ocre : 5 biomes à plus de 3 % (vallee_fluviale, hauts_pics_enneiges, canyons_mesas, savane, salines)
- OK : mer_de_sable : 6 biomes à plus de 3 % (desert_dunes, desert_rocheux, canyons_mesas, oasis, cote_rocheuse, plages_dunes_cotieres)
- OK : basses_fanges : 7 biomes à plus de 3 % (foret_feuillus, vallee_fluviale, marais_tempere, hauts_pics_enneiges, mangrove, plages_dunes_cotieres, foret_champignons)
- OK : terres_de_braise : 5 biomes à plus de 3 % (steppe, plaine_cendres, champs_geothermiques, plateau_foudroye, foret_petrifiee)
- OK : couronne_blanche : 6 biomes à plus de 3 % (taiga, toundra, hauts_pics_enneiges, foret_givree, fjords, plages_dunes_cotieres)
- OK : verte_demesure : 6 biomes à plus de 3 % (hauts_pics_enneiges, jungle, mangrove, foret_bambous, foret_nuages, plages_dunes_cotieres)
- OK : confins_brises : 6 biomes à plus de 3 % (hauts_pics_enneiges, foret_petrifiee, cote_rocheuse, plages_dunes_cotieres, terres_corrompues, champ_bataille_ancien)

## Mélange des transitions

- Part de cellules de transition (second biome > 20 %) : 22.3 %

## À surveiller

Zones de moins de 4 minutes de diamètre : foret_coniferes (1.7 min), toundra (4.0 min), glacier (0.5 min), foret_givree (3.8 min), fjords (3.8 min), steppe (3.0 min), oasis (3.2 min), foret_nuages (3.3 min), volcan_actif (0.8 min), champs_geothermiques (4.0 min), plages_dunes_cotieres (2.5 min), recifs (0.3 min), lacs_altitude (2.3 min). Elles restent des sous-zones de biome ou des biomes de décor ; le jeu les élargira par tampons à l'étape 5.
