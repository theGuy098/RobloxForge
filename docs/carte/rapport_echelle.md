# Refonte de la carte : rapport d'échelle (étape 1)

Mesuré le 2026-12-14 sur la place Orrevane (Studio) et dans `src/shared/data/ContinentData.lua`.

## Taille réelle actuelle

| Mesure | Valeur |
|---|---|
| Rayon du continent (`ContinentData.radius`) | **60 000 studs** (diamètre 120 000 studs) |
| Étendue de la carte affichée (`FULL_SPAN` de la minimap) | 132 000 studs |
| Limite du terrain Roblox (`Terrain.MaxExtents`) | ±32 000 studs par axe (64 000 de côté) |
| Distance nord-sud des villes | de z = -34 000 à z = +53 000 (87 000 studs) |
| Pièces dans le Workspace | 11 678 |
| StreamingEnabled | oui, rayon cible 1 024 studs |
| Lieux nommés | 12 (1 capitale, 7 villes, 4 relais) |

Le terrain est donc **déjà plus grand que ce que le moteur autorise pour le terrain voxel** (±32 000). Le continent actuel est généré par code (`Relief`, module partagé serveur et minimap), pas importé depuis une carte de hauteur.

## Ce que cela donne en distances

- Avatar à 16 studs/s en marche : traverser 120 000 studs prend **7 500 s, soit 2 h 05**. En sprint (26 studs/s) : 1 h 16.
- `ContinentData` annonce « 1 stud = 1 m » : le continent fait donc 120 km dans le lore. Avec l'échelle d'avatar Roblox habituelle (0,28 m par stud), il ferait 33,6 km. Les distances du jeu se jugent en temps de marche, pas en mètres.
- Précision numérique : le plan signale une déformation visible au-delà de ~100 000 studs de l'origine. On reste en dessous (maximum constaté : z = 58 033), mais sans marge pour un continent plus grand.

## Non mesuré (à faire avec le créateur dans Studio)

- Poids du fichier de la place et temps de chargement : la place est en ligne (version cloud) ; aucune mesure fiable depuis ici sans l'exporter.
- Images par seconde sur PC et sur mobile.

## Décision du créateur (2026-12-14) : option A (lieux séparés)

Taille réelle conservée, un lieu par région ou groupe de régions, passage par une frontière naturelle. Recommandation initiale (option C) non retenue.

## Recommandation initiale : option C (mixte)

Découper le continent en plusieurs lieux (un par région ou groupe de régions), chacun centré sur l'origine et à une échelle légèrement compressée. Raisons : le plafond du terrain voxel (±32 000) est déjà dépassé ; chaque lieu reste léger ; cohérent avec les serveurs par catégorie déjà en place.

Aucune génération finale ne commence avant la réponse du créateur (étape 1 du document 05).
