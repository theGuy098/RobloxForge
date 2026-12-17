# Performance mobile et profil de qualité

Ce document décrit les cibles de performance, les budgets par préréglage, la manière de mesurer
dans Roblox Studio, et ce qui reste à valider. Rien de ce qui suit n'a été mesuré dans Studio :
les valeurs sont des points de départ à confirmer.

## Cibles

- PC : 60 images par seconde.
- Mobile (téléphone et tablette) : 30 images par seconde.
- Un appareil qui tombe sous 24 i/s en moyenne (mobile) ou 40 i/s (PC) pendant 5 s descend d'un
  cran de qualité. Il remonte après 30 s stables au-dessus du seuil plus 12 i/s.

## Préréglages

Les valeurs viennent de `src/shared/data/QualityPresets.lua`. Les budgets de Parts du plateau
viennent de `PerfBudget.partBudget` (plafond du préréglage × part de la zone).

| Préréglage | Végétation | Portée | Particules | Ombres | Rayons | Bloom | PNJ animés | Effets simultanés | Cadence | Parts plateau |
|------------|-----------:|-------:|-----------:|:------:|:------:|------:|-----------:|------------------:|--------:|--------------:|
| tres_bas   | 0,25       | 0,5    | 0,3        | non    | non    | 0,3   | 4          | 6                 | 30      | 600           |
| bas        | 0,5        | 0,7    | 0,5        | non    | non    | 0,5   | 8          | 10                | 30      | 1200          |
| moyen      | 0,8        | 0,85   | 0,75       | oui    | non    | 0,8   | 12         | 16                | 60      | 2000          |
| haut       | 1          | 1      | 1          | oui    | oui    | 1     | 16         | 32                | aucune  | 3000          |

Budgets de Parts par zone du plateau (`PerfBudget.partBudget`) :

| Préréglage | Forêt dense | Forêt claire | Prairie | Champs | Capitale |
|------------|------------:|-------------:|--------:|-------:|---------:|
| tres_bas   | 240         | 150          | 120     | 60     | 120      |
| bas        | 480         | 300          | 240     | 120    | 240      |
| moyen      | 800         | 500          | 400     | 200    | 400      |
| haut       | 1200        | 750          | 600     | 300    | 600      |

Les zones inconnues reçoivent le budget « champs » par prudence.

## Fonctionnement

- `QualityProfile.detect` choisit le préréglage de départ : PC en « haut », tactile en « bas » ;
  une mémoire inférieure à 2 Go descend d'un cran ; un écran dont la plus petite dimension est
  sous 500 px et des FPS moyens sous 20 donnent « très bas ». Un choix explicite du joueur gagne
  toujours.
- `PerfMonitor` mesure les FPS sur les 90 dernières images, sans allocation par image. Une image
  plus longue que 0,5 s compte comme une image à 2 i/s, pour qu'une pause ne fausse pas la moyenne.
- `QualityController` relit ces FPS chaque seconde et appelle `QualityProfile.adapt`. Un seul cran
  peut changer à la fois, et deux changements sont espacés d'au moins 20 s. La zone morte entre le
  seuil et le seuil plus 12 i/s évite les allers-retours.
- Quand le joueur fixe un préréglage, l'adaptation automatique est désactivée.
- L'effet « rayons de soleil et bloom » passe par l'attribut `QualiteEffets` du joueur, que
  `LightQualityController` lit déjà : « haute » si le préréglage a des rayons, « basse » sinon.
  Le menu peut toujours changer cet attribut ; le contrôleur ne le réécrit qu'au prochain
  changement de préréglage.
- Le plafond d'images n'est pas imposé par Roblox : `QualityController.shouldSkipFrame()` indique
  si l'image doit être sautée, et l'appelant espace ses mises à jour en conséquence. Il doit être
  appelé une seule fois par image.

## Ce qui n'est pas fait, et pourquoi

- Le niveau de qualité des paramètres Roblox (`UserGameSettings.SavedQualityLevel`) n'est pas
  modifié. Cette valeur est enregistrée dans les réglages du joueur et n'est pas pilotée par le
  jeu ; la forcer changerait le réglage de l'utilisateur hors de son contrôle.
- La détection de la mémoire disponible n'a pas d'API sûre dans ce projet : `memoryMb` reste
  absent, et la règle correspondante ne s'applique pas tant qu'une mesure fiable n'existe pas.

## Pourquoi StreamingEnabled n'est pas activé automatiquement

`StreamingEnabled` retire du client les morceaux du monde éloignés de la caméra, ce qui réduit
fortement le nombre de Parts. Il n'est pas activé dans ce projet parce que le code existant
suppose que le client voit tous les morceaux du monde : les PNJ sont retrouvés dans `Workspace.Npcs`,
le décor du plateau et les ponts sont recherchés par nom ou par tag, et les contrôleurs de vie
ambiante supposent que leurs cibles sont présentes. Avec le streaming, ces éléments peuvent être
absents hors de la portée, et le monde peut se comporter différemment de ce qui a été vérifié. Un
essai non surveillé risque de casser le monde.

Procédure de test recommandée, dans une copie du lieu :

1. Dupliquer le lieu et y activer `Workspace.StreamingEnabled`, sans toucher au lieu principal.
2. Ajuster la portée de streaming (`StreamingTargetRadius`, `StreamingMinRadius`) et noter les
   valeurs testées.
3. Parcourir le plateau, la capitale et les grottes. Vérifier que les PNJ apparaissent, que la
   ronde ne se fige pas, que le décor reste en place et que les effets ne tournent pas dans le vide.
4. Lire la Console de développement (menu Vue) : aucune erreur ne doit venir des contrôleurs.
5. Refaire le parcours sur un appareil mobile ou dans l'émulateur d'appareil de Studio, et
   comparer les FPS et le nombre de Parts.
6. Ne basculer la valeur dans le lieu principal que si toutes les étapes précédentes passent.

## Procédure de mesure dans Studio

Les mesures sont faites en mode Test, pour un PC puis pour un appareil mobile (ou son émulateur).

1. Ouvrir la Console de développement (menu Vue) pour lire les avertissements `[RobloxForge]`.
2. Ouvrir les statistiques (menu Vue) pour suivre les FPS, le temps d'image et le nombre de Parts.
3. Ouvrir le MicroProfiler (menu Vue) pour repérer les blocs les plus longs pendant une
   séquence chargée : végétation, PNJ, effets visuels, animation de la carte.
4. Pour relever le préréglage choisi, ajouter temporairement une ligne d'affichage dans une copie
   du lieu (`QualityController.current()` et `PerfMonitor.fps()`), sans la committer.
5. Relever pour chaque préréglage : FPS moyens sur 60 s, nombre de Parts du plateau, temps
   passé dans la végétation et les PNJ. Comparer aux cibles de la section « Cibles ».

## Ce qui reste à mesurer ou à valider

- Le coût réel de la végétation à 0,25, 0,5 et 0,8 de densité, sur le plateau et dans la
  capitale. Les budgets de Parts ci-dessus ne sont pas encore appliqués au générateur du plateau.
- Les seuils de 24 et 40 i/s, et la marge de 12 i/s : à confirmer sur un vrai téléphone.
- La présence de `UserInputService:GetPlatform()` et les valeurs de son énumération selon les
  plateformes. Le repli sur l'entrée tactile est utilisé quand l'API manque.
- Le conflit possible entre l'attribut `QualiteEffets` écrit par le contrôleur et le choix fait
  dans le menu : le menu gagne jusqu'au prochain changement de préréglage.
- L'effet réel des ombres coupées sur les téléphones d'entrée de gamme.
- `bloomScale` n'est pas encore lu par `LightQualityController`, qui garde ses valeurs fixes.
- Les effets de `VfxPlayer` ne lisent pas encore `maxVfxSimultaneous` ; l'équilibrage reste à
  faire.
