# Rapport des biomes (étape 4)

Généré par `simulations/carte/biomes.py` (graine 20261216). Chaque biome de surface vient de la carte ; les biomes ponctuels (îles flottantes, archipel, souterrains) sont déclarés dans `docs/carte/biomes_points.json` et seront posés à l'étape 5 à 7.

- OK : 41 biomes présents sur 42 (minimum 35)

## Surface par biome (zone jouable : plus grand disque inscrit, minimum 4 minutes de marche)

| Biome | Surface (km² studs) | Plus grand disque (min de marche) | Statut |
|---|---|---|---|
| prairie_vallonnee | 545 | 6.5 | OK |
| bocage_agricole | 223 | 5.6 | OK |
| foret_feuillus | 722 | 7.4 | OK |
| foret_coniferes | 48 | 1.6 | petit (< 4 min) |
| vallee_fluviale | 345 | 6.6 | OK |
| marais_tempere | 344 | 7.9 | OK |
| lande_bruyere | 221 | 5.5 | OK |
| falaises_calcaires | 233 | 6.0 | OK |
| taiga | 292 | 5.9 | OK |
| toundra | 90 | 3.3 | petit (< 4 min) |
| glacier | 0 | - | ABSENT de la surface |
| hauts_pics_enneiges | 747 | 9.5 | OK |
| foret_givree | 49 | 3.8 | petit (< 4 min) |
| fjords | 163 | 5.1 | OK |
| desert_dunes | 370 | 8.9 | OK |
| desert_rocheux | 490 | 4.3 | OK |
| canyons_mesas | 491 | 3.4 | petit (< 4 min) |
| savane | 543 | 6.7 | OK |
| steppe | 64 | 2.4 | petit (< 4 min) |
| oasis | 60 | 3.2 | petit (< 4 min) |
| salines | 50 | 3.4 | petit (< 4 min) |
| jungle | 966 | 7.8 | OK |
| mangrove | 446 | 6.6 | OK |
| foret_bambous | 144 | 4.2 | OK |
| archipel_tropical | 0 | - | ponctuel (carte de points) |
| foret_nuages | 185 | 3.1 | petit (< 4 min) |
| volcan_actif | 6 | 1.0 | petit (< 4 min) |
| plaine_cendres | 227 | 5.8 | OK |
| champs_geothermiques | 185 | 3.1 | petit (< 4 min) |
| plateau_foudroye | 215 | 8.2 | OK |
| foret_petrifiee | 123 | 4.4 | OK |
| cote_rocheuse | 559 | 4.4 | OK |
| plages_dunes_cotieres | 472 | 2.4 | petit (< 4 min) |
| recifs | 1 | 0.3 | petit (< 4 min) |
| lacs_altitude | 10 | 2.3 | petit (< 4 min) |
| grottes_cristallines | 0 | - | ponctuel (carte de points) |
| gouffres_profonds | 0 | - | ponctuel (carte de points) |
| foret_champignons | 93 | 4.8 | OK |
| bois_feerique | 108 | 4.6 | OK |
| iles_flottantes | 0 | - | ponctuel (carte de points) |
| terres_corrompues | 755 | 7.8 | OK |
| champ_bataille_ancien | 66 | 2.7 | petit (< 4 min) |

## Biomes par région (minimum 3)

- OK : val_d_aube : 4 biomes à plus de 3 % (prairie_vallonnee, bocage_agricole, foret_feuillus, vallee_fluviale)
- OK : marches_sylvestres : 6 biomes à plus de 3 % (foret_feuillus, foret_coniferes, vallee_fluviale, marais_tempere, hauts_pics_enneiges, bois_feerique)
- OK : cote_des_brisants : 7 biomes à plus de 3 % (prairie_vallonnee, vallee_fluviale, lande_bruyere, falaises_calcaires, hauts_pics_enneiges, cote_rocheuse, plages_dunes_cotieres)
- OK : steppes_d_ocre : 6 biomes à plus de 3 % (vallee_fluviale, hauts_pics_enneiges, canyons_mesas, savane, steppe, salines)
- OK : mer_de_sable : 6 biomes à plus de 3 % (desert_dunes, desert_rocheux, canyons_mesas, oasis, cote_rocheuse, plages_dunes_cotieres)
- OK : basses_fanges : 8 biomes à plus de 3 % (foret_feuillus, vallee_fluviale, marais_tempere, hauts_pics_enneiges, mangrove, cote_rocheuse, plages_dunes_cotieres, foret_champignons)
- OK : terres_de_braise : 5 biomes à plus de 3 % (steppe, plaine_cendres, champs_geothermiques, plateau_foudroye, foret_petrifiee)
- OK : couronne_blanche : 6 biomes à plus de 3 % (taiga, toundra, hauts_pics_enneiges, foret_givree, fjords, plages_dunes_cotieres)
- OK : verte_demesure : 6 biomes à plus de 3 % (hauts_pics_enneiges, jungle, mangrove, foret_bambous, foret_nuages, plages_dunes_cotieres)
- OK : confins_brises : 5 biomes à plus de 3 % (hauts_pics_enneiges, foret_petrifiee, cote_rocheuse, terres_corrompues, champ_bataille_ancien)

## Mélange des transitions

- Part de cellules de transition (second biome > 20 %) : 27.3 %

## À surveiller

Zones de moins de 4 minutes de diamètre : foret_coniferes (1.6 min), toundra (3.3 min), foret_givree (3.8 min), canyons_mesas (3.4 min), steppe (2.4 min), oasis (3.2 min), salines (3.4 min), foret_nuages (3.1 min), volcan_actif (1.0 min), champs_geothermiques (3.1 min), plages_dunes_cotieres (2.4 min), recifs (0.3 min), lacs_altitude (2.3 min), champ_bataille_ancien (2.7 min). Elles restent des sous-zones de biome ou des biomes de décor ; le jeu les élargira par tampons à l'étape 5.
- **ÉCHEC** : biomes absents de la carte : glacier
