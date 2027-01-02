# Branchement : marque sur l'avant-bras, carte du sac (`marqueAvantBras`)

Éteint : gestes d'aujourd'hui inchangés. Allumé, il lui faut aussi `interfaceGestures` (le geste) et `emotes` (les autres joueurs voient ; `GestureService` pose alors l'attribut `PalierMarque`).

## Lignes à ajouter (pilote)
- `ServerConfig.lua`, `features`, sous `interfaceGestures` : `marqueAvantBras = false, -- marque sur l'avant-bras, caméra aux yeux, carte sortie du sac ; demande interfaceGestures et emotes ; à voir en Studio`
- `tests/FeatureFlags.spec.lua` : `"marqueAvantBras"` partout où figure `"gestesVie"`.
- Rien dans `init.client.lua` ni `init.server.lua` : `InterfaceGestures.start` et `GestureService.start` lisent le drapeau. Aucun remote, aucun texte neuf.

## Qui fait quoi
| Fichier | Rôle |
|---|---|
| `logic/PossessionCamera` | à qui est la caméra (pur, 2 000 suites au hasard), cadrage |
| `controllers/CameraGeste` | seul endroit du geste qui touche la caméra ; corps vu de près, voile de 25 % |
| `logic/MarqueDessin`, `controllers/MarqueBras` | six dessins, soudés au bras ; soi et 6 voisins à 45 studs |
| `GestureData.marque` | poses `menu` (0,55 s) et `map` (0,9 s), sac, rouleau |

## Tests
`lune run tools/lune/run_tests MarqueAvantBras`, puis `GestureTimeline`, `RadialMenu`, `InterfaceMobile`.
Planches : `lune run tools/apercus/exporter_marque x.json`, puis `python3 tools/apercus/planche_marque.py x.json art/preview/animations`.

## Essais dans Studio, dans cet ordre
1. **Drapeau éteint, `interfaceGestures` allumé** : H, M. C'est la référence, jamais vue non plus.
2. **Drapeau allumé, H à l'arrêt, caméra derrière** : bras levé, vue des yeux, marque allumée, roue qui en sort. H encore : même caméra qu'avant, au degré près.
3. **Trois avatars** : fin, large, grand chapeau (cheveux longs et casque aussi). Rien devant les yeux ; bras visibles ; marque hors de la manche. Si un brassard d'armure la cache : augmenter `EPAISSEUR` dans `MarqueDessin`.
4. **Appuis pendant le geste** : toucher une future entrée ; sur téléphone, glisser depuis la marque et lâcher avant la roue.
5. **Rendre la caméra** : un coup reçu à 0,2 s, pendant la roue, pendant le retour ; mort ; réapparition ; dialogue ou cinématique lancé pendant la vue des yeux.
6. **Versions courtes** : en marchant, arme sortie, à cheval, mouvements réduits, troisième ouverture en 40 s. Vue de face : pas de caméra, c'est voulu.
7. **M** : main par-dessus l'épaule, rouleau, parchemin devenu page, puis fermeture.
8. **Deux joueurs** : l'autre voit le geste, le sac et la marque, jamais la caméra. Téléphone : fluidité avec 7 marques au palier 6 (environ 200 petites pièces).

## Choix à connaître
- Menu ouvert en plein combat : un coup ne le ferme pas (règle déjà testée de `GestureTimeline`, `braced`), et la caméra n'a pas bougé. Ouvert en paix : tout se referme.
- Un pas rend la caméra ; la roue reste ouverte.
- Assis : aucun geste possible (`AnimPlayer`), la roue s'ouvre tout de suite.
- Le sac n'existe que pendant le geste, en blocs. Pour un sac porté en permanence : modèle à demander.

## Non testé
Rien n'a tourné dans Roblox : caméra réelle, transparence du corps, soudures, attribut, fluidité.
