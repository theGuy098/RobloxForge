# Rapport des biomes (étape 4)

Généré par `simulations/carte/biomes.py` (graine 20261216). Chaque biome de surface vient de la carte ; les biomes ponctuels (îles flottantes, archipel, souterrains) sont déclarés dans `docs/carte/biomes_points.json` et seront posés à l'étape 5 à 7.

- OK : 41 biomes présents sur 42 (minimum 35)

## Surface par biome (zone jouable : plus grand disque inscrit, minimum 4 minutes de marche)

| Biome | Surface (km² studs) | Plus grand disque (min de marche) | Statut |
|---|---|---|---|
| prairie_vallonnee | 607 | 6.7 | OK |
| bocage_agricole | 145 | 3.8 | petit (< 4 min) |
| foret_feuillus | 747 | 7.4 | OK |
| foret_coniferes | 64 | 2.2 | petit (< 4 min) |
| vallee_fluviale | 346 | 6.6 | OK |
| marais_tempere | 321 | 7.9 | OK |
| lande_bruyere | 228 | 5.5 | OK |
| falaises_calcaires | 238 | 6.0 | OK |
| taiga | 357 | 6.3 | OK |
| toundra | 93 | 3.3 | petit (< 4 min) |
| glacier | 2 | 1.5 | petit (< 4 min) |
| hauts_pics_enneiges | 715 | 5.5 | OK |
| foret_givree | 41 | 3.8 | petit (< 4 min) |
| fjords | 164 | 5.1 | OK |
| desert_dunes | 26 | 1.8 | petit (< 4 min) |
| desert_rocheux | 733 | 5.9 | OK |
| canyons_mesas | 572 | 4.4 | OK |
| savane | 551 | 6.7 | OK |
| steppe | 40 | 2.4 | petit (< 4 min) |
| oasis | 60 | 3.2 | petit (< 4 min) |
| salines | 37 | 2.4 | petit (< 4 min) |
| jungle | 980 | 7.8 | OK |
| mangrove | 446 | 6.6 | OK |
| foret_bambous | 152 | 4.2 | OK |
| archipel_tropical | 0 | - | ponctuel (carte de points) |
| foret_nuages | 216 | 2.9 | petit (< 4 min) |
| volcan_actif | 14 | 2.5 | petit (< 4 min) |
| plaine_cendres | 283 | 6.0 | OK |
| champs_geothermiques | 195 | 3.0 | petit (< 4 min) |
| plateau_foudroye | 1 | 0.5 | petit (< 4 min) |
| foret_petrifiee | 136 | 4.4 | OK |
| cote_rocheuse | 616 | 4.4 | OK |
| plages_dunes_cotieres | 461 | 2.4 | petit (< 4 min) |
| recifs | 1 | 0.3 | petit (< 4 min) |
| lacs_altitude | 0 | - | ABSENT de la surface |
| grottes_cristallines | 0 | - | ponctuel (carte de points) |
| gouffres_profonds | 0 | - | ponctuel (carte de points) |
| foret_champignons | 98 | 5.5 | OK |
| bois_feerique | 108 | 4.6 | OK |
| iles_flottantes | 0 | - | ponctuel (carte de points) |
| terres_corrompues | 795 | 7.9 | OK |
| champ_bataille_ancien | 66 | 2.7 | petit (< 4 min) |

## Biomes par région (minimum 3)

- OK : val_d_aube : 4 biomes à plus de 3 % (prairie_vallonnee, bocage_agricole, foret_feuillus, vallee_fluviale)
- OK : marches_sylvestres : 5 biomes à plus de 3 % (foret_feuillus, foret_coniferes, vallee_fluviale, hauts_pics_enneiges, bois_feerique)
- OK : cote_des_brisants : 7 biomes à plus de 3 % (prairie_vallonnee, vallee_fluviale, lande_bruyere, falaises_calcaires, hauts_pics_enneiges, cote_rocheuse, plages_dunes_cotieres)
- OK : steppes_d_ocre : 5 biomes à plus de 3 % (vallee_fluviale, hauts_pics_enneiges, canyons_mesas, savane, steppe)
- OK : mer_de_sable : 5 biomes à plus de 3 % (desert_rocheux, canyons_mesas, oasis, cote_rocheuse, plages_dunes_cotieres)
- OK : basses_fanges : 8 biomes à plus de 3 % (foret_feuillus, vallee_fluviale, marais_tempere, hauts_pics_enneiges, mangrove, cote_rocheuse, plages_dunes_cotieres, foret_champignons)
- OK : terres_de_braise : 4 biomes à plus de 3 % (hauts_pics_enneiges, plaine_cendres, champs_geothermiques, foret_petrifiee)
- OK : couronne_blanche : 6 biomes à plus de 3 % (taiga, toundra, hauts_pics_enneiges, foret_givree, fjords, plages_dunes_cotieres)
- OK : verte_demesure : 6 biomes à plus de 3 % (hauts_pics_enneiges, jungle, mangrove, foret_bambous, foret_nuages, plages_dunes_cotieres)
- OK : confins_brises : 5 biomes à plus de 3 % (hauts_pics_enneiges, foret_petrifiee, cote_rocheuse, terres_corrompues, champ_bataille_ancien)

## Mélange des transitions

- Part de cellules de transition (second biome > 20 %) : 28.2 %

## À surveiller

Zones de moins de 4 minutes de diamètre : bocage_agricole (3.8 min), foret_coniferes (2.2 min), toundra (3.3 min), glacier (1.5 min), foret_givree (3.8 min), desert_dunes (1.8 min), steppe (2.4 min), oasis (3.2 min), salines (2.4 min), foret_nuages (2.9 min), volcan_actif (2.5 min), champs_geothermiques (3.0 min), plateau_foudroye (0.5 min), plages_dunes_cotieres (2.4 min), recifs (0.3 min), champ_bataille_ancien (2.7 min). Elles restent des sous-zones de biome ou des biomes de décor ; le jeu les élargira par tampons à l'étape 5.
- **ÉCHEC** : biomes absents de la carte : lacs_altitude
