# Gestes de la vie

Récolte, pêche, cuisine, réparation, ramassage, coffre, repos, marque, travail des habitants : 40 gestes en code, sans
aucune animation envoyée à Roblox. **Rien n'a tourné dans Studio** : vérifié par `tests/AnimVie.spec.lua` et par les
planches `art/preview/animations/{recolte,maison,marque,habitants}.png` (corps en blocs, simulation).

## Où
| Quoi | Fichier |
|---|---|
| Poses | `src/shared/data/gestes/{Recolte,Maison,Marque,Habitants}.lua` |
| Outils tenus | `src/shared/data/gestes/Objets.lua` (`decor` : meubles de la planche, jamais en jeu) |
| Aides (paume calculée depuis l'outil, manche à deux mains) | `src/shared/data/gestes/Base.lua` |
| Liste, et quel geste pour quel gisement, métier, activité, phase de pêche | `src/shared/data/AnimVieData.lua` |
| Versions, nombre de tours, limites du corps | `src/shared/logic/AnimVie.lua` |
| Lecture sur un personnage | `src/client/controllers/GesteVieController.lua` (drapeau `gestesVie`) |

## Règles
- Format de `ForgeAnimData`, plus `depuis` et `vers` (gestes qui se suivent : pêche, éclat, mort et retour), `entier`
  (la version courte garde les jambes), `assise` (prévu pour un siège), `tenu` (couché).
- **Version longue** : anticipation, choc, rebond, retour au repos. **Version courte** : la pose utile en 0,2 s puis le
  retour en 0,2 s, bras seuls : on peut marcher. Choix par `GestureTimeline.choose` : courte en combat, en marche et en
  mouvements réduits.
- Un tour ne s'arrête jamais outil en l'air : `AnimVie.plan(id, durée)` donne des tours entiers et la vitesse.
- Limites (degrés) : coude 0 à 150, genou 0 à 152, poignet 105 au plus, taille 48 en avant et 25 en arrière, cou 45.

## Voir et régler
```
lune run tools/apercus/exporter_vie <fichier.json>
python3 tools/apercus/planche_vie.py <fichier.json> art/preview/animations
python3 tools/apercus/planche_vie.py <fichier.json> <dossier d'essai> miner couper   # deux vues, plus grand
```
L'exporteur signale aussi les mains hors de portée et les articulations hors limites, avec l'instant.

## Reste à faire
- À voir en Studio : contact du fer avec le vrai gisement, hauteur des tables et des bancs, vitesse, glissement des pieds.
- Un corps sur un vrai siège (`Humanoid.Sit`) : `AnimPlayer` ne joue rien dans cet état. `AnimVie.haut` prépare le clip.
- La mort : `AnimPlayer` s'arrête aussi quand la vie est à zéro, et Roblox défait les articulations.
- R15 n'a pas de doigts : « fermer la main » se lit au poignet, à la main droite qui couvre et au recul du corps.
