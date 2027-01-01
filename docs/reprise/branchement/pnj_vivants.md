# Habitants vivants : drapeau `pnjVivants` (éteint)

## Constat
`NpcIdleController` n'était bien jamais démarré. Les habitants n'étaient pourtant pas des statues : `NpcMarcheController`
les faisait déjà respirer, regarder le joueur et faire cinq familles de gestes. Démarrer les deux aurait fait écrire
deux boucles sur les mêmes articulations. `NpcIdleController` n'a donc plus de boucle : `NpcMarcheController` l'appelle
après avoir posé le corps.

## Lignes à ajouter
1. `ServerConfig.lua`, `features`, sous `gestesVie` :
```lua
		pnjVivants = false, -- habitants : gestes de métier complets, rien d'animé hors écran ; à voir en Studio
```
2. `tests/FeatureFlags.spec.lua` : `"pnjVivants",` aux deux listes où figure `"gestesVie"` (lignes 81 et 180).

Rien dans `init.client.lua` : le module est chargé par `NpcMarcheController` quand le drapeau est allumé.

## Avec le drapeau
- Jardiniers, fossoyeurs (bêche), ramoneurs, palefreniers (balai), aubergistes (plateau) : geste complet à 25 studs.
  Maçons, charpentiers, tonneliers, cordonniers, lavandiers, guérisseurs, lanterniers : famille d'un métier voisin.
  Lavoir, puits, tréteau, banc, hampe, canne : pas de geste complet (meuble absent ou objet déjà porté).
- Le geste s'efface en 0,25 s (marche, conversation, salut) et reprend en 0,8 s.
- Animés : à 40 studs au plus ET à l'écran, 12 au plus (moins selon la qualité), 3 porteurs d'outil.
- « Réduire les mouvements » : immobiles à l'arrêt ; la marche reste.

## Points 6 à 10 des gestes de la vie (sous `gestesVie`, déjà déclaré)
Faits dans le code : 6 atelier ; 7 coffres et ramassage de la Fêlure ; 8 ouverture ; 9 mort, retour, terre sauvage
(`AnimPlayer`, `GesteVieController`, `GestureService`, `PvpController`) ; 10 habitants (ci-dessus, sous `pnjVivants`).
Manque : le son de la marque à la mort (aucun son à envoyer n'est prévu) ; le geste de l'ouverture part à l'effet
`marque`, pas à l'appui. L'attribut `Activity` n'est posé par aucun service : seul le métier joue.

## Tests
`lune run tools/lune/run_tests --seulement PnjVivants NpcGestes NpcReactions` : 28 passés.
Coût mesuré (Lune, cette machine, services factices) : 2,3 ms par image pour 40 habitants tous au geste ; le plafond
de 12 en donne environ 0,7. Non mesuré sur téléphone : MicroProfiler avec 40 habitants.

## À voir dans Studio
Outils dans les mains, pieds au sol pendant les gestes, reprise après un dialogue, habitant au bord de l'écran,
corps tombé (le sien et celui d'un voisin), couvercle du coffre, coffre quand on marche avant le choc.
