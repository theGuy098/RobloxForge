# Coût sur téléphone, tous drapeaux allumés (2 janvier 2027)

Mesure : `lune run tools/demarrage/mesurer_couts.luau 30 60 100` (faux Roblox, en jeu, joueur à l'arrêt).
Garde-fou : `tests/CoutTelephone.spec.lua` (budgets en nombres, environ 1 min).
**Limite** : ni carte, ni monstres, ni habitants. Le vrai coût d'une image se mesure au MicroProfiler sur téléphone.

## Du plus cher au moins cher, téléphone (par minute)
| Poste | Avant | Après |
|---|---|---|
| `HorizonController` : pièces reposées caméra immobile | 259 200 (216 × 20/s, calculé) | 0 |
| `MenuScene` : décor de l'écran titre (titre seulement) | 108 000 | inchangé, c'est visible |
| `MapAnimController` + `BridgeAnimator` : recherches d'objets à l'arrêt | 600 | environ 120 |
| `AtmosphereController:324` : recherche des intérieurs | 200 | inchangé (petite liste) |
| `VilleLodController:299` (drapeau villes allégées) : tous les îlots | 200 | **à revoir** |
| `AmbianceRegionsSense:71` | 100 | inchangé |
| Réveils de boucles (6 à 10 par seconde : 5 sons, `MarkMenu`) | 5 200 | inchangé (`MarkMenu` ralentit quand rien ne bat) |
| Abonnements à chaque image | 40 | inchangé |
| Objets créés | environ 20 | inchangé |

`VilleLodController` relit chaque îlot trois fois par seconde (attributs et `GetChildren` de chacun) : avec des
centaines d'îlots, c'est le premier suspect sur téléphone. Piste : ne repasser que si la caméra a bougé ou si un îlot
est arrivé (`GetInstanceAddedSignal`).

## Serveur
| Poste | 1 joueur | 30 joueurs |
|---|---|---|
| `DeathService` : recherches des feux par minute | 29 | 900 avant, **30 après** |
| `TerrainContinent` (fabrique le terrain, budget par image voulu) | 0,2 ms | 3,6 ms |
| `MountService`, chaque image | 0,05 ms | 1,1 ms (à revoir) |
| Réveils de boucles par minute | 4 000 | 4 000 (ne grossit pas) |

Les durées sont indicatives (machine partagée, monde vide).

## Réseau
À l'arrêt : moins d'un message par joueur et par minute. Pendant l'ouverture : `OuvertureGeste`, 20 par minute.
Combat et déplacements non mesurés.

## Magasins de données à 30 joueurs
Mesuré à l'arrêt, sans guilde : environ 5 à 10 requêtes par minute, plus deux lectures de guilde par arrivée.
Au pire, calculé d'après le code (30 joueurs actifs, 9 villes) :

| Service | Lectures/min | Écritures/min |
|---|---|---|
| Factions (envoi toutes les 60 s) | 39 | 39 |
| Projets de guilde (60 s) | 0 | 30 |
| Boutiques (chaque joueur, 300 s) | 0 | 54 |
| Contrats (60 s, copie gardée 30 s) | 18 | selon les sommes dues |
| Enchères (60 s, copie gardée 20 s) | 27 | selon les sommes dues |
| Monde | 5 | rare |
| Courrier | 0 | 0 |

Total environ 210 lectures (écritures comprises, `UpdateAsync` compte des deux côtés) et 125 écritures, pour une
limite d'environ 360 par minute chacune (60 + 10 × joueurs). Ça passe, avec de la marge. Classements
(`OrderedDataStore`) : limite propre, non mesurée ici. Limites à revérifier dans la documentation Roblox.
Boutiques : chaque balayage force aussi une sauvegarde du profil, même sans rien à toucher.
