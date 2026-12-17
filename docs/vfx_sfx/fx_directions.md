# Mises en scène de combat : méthode et directions par catégorie

Source : 8 vidéos de référence (Roblox, VFX en couches : Lightning Rupture, Crimson Rend, Phantom Rush,
Thunder Fang, Storm Reaver, Void Rend, Energy Sphere, Flash Godspeed). Analyse image par image.

## 1. Ce que les vidéos font (et que le jeu ne faisait pas)

1. **Toujours 3 tons** : un cœur blanc (`white`), la teinte de l'arme (`primary`), un accent de contraste
   (`secondary` ou `dark`). Les effets « cheap » n'ont qu'un ton et un seul calque.
2. **Anticipation → explosion → traîne** : 0,05 à 0,25 s de préparation (cercle, aspiration, vignette),
   puis un pic net (flash + trait + onde en moins de 0,1 s), puis 0,3 à 0,9 s de retombée (poussière,
   débris, étincelles qui tombent, fissure qui refroidit).
3. **Formes fines et dures** : traits de lame très allongés (rapport 20:1), aiguilles de vitesse, éclats
   effilés. Jamais de grosses boules molles. Un trait naît à pleine longueur en 0,05 s (ease-out) puis
   s'amincit.
4. **Le sol réagit** : onde de choc, fissures, débris qui rebondissent, poussière. Presque tout coup lourd
   touche le sol.
5. **L'écran réagit (joueur local)** : secousse, pause d'impact (`hitstop`), champ de vision qui pulse
   (`fov`), teinte brève (`tint`), vignette sombre (`vignette`) sur les ultimes.
6. **Contraste de grammaire** : coup léger = 3 à 5 couches, 0,12 à 0,25 s ; coup lourd/finisher = 8 à 12
   couches, 0,4 à 0,9 s. Un coup suivant n'est jamais la copie du précédent (angle, longueur, ancrage).
7. **Croix et rayons** : la croix (`cross`) signe les impacts forts d'une lame ; les éclats (`shards`) et
   les traits de vitesse (`streaks`) signent la vitesse.

## 2. Vocabulaire (voir `src/shared/data/combat/FxSpec.lua`)

Effets : flash, ring, shock, sparks, streaks, slash, cross, bolt, shards, dust, debris, fissure, scorch,
circle, afterimage, light, shake, hitstop, fov, tint, vignette, wave, beam, nova, meteor, rain, summon,
cone, projectile, charge. Ancrages : self, tip, target, front (+ `n` studs), ground_front, ground_target.
Couleurs : primary, secondary, glow, white, dark. Chaque paramètre a des bornes : le test les vérifie.

Phases : `swing` (l'élan, au moment où la lame part), `hit` (chaque impact reçu) pour les coups de
l'enchaînement `m1_1…m1_n` ; `cast` (préparation), `release` (déclenchement), `impact` (arrivée) pour les
briques (`dash_slash`, `wave`…), utilisées par les compétences ET les ultimes de la catégorie.

## 3. Règles de rédaction (strictes)

- Un fichier par catégorie : `src/shared/data/combat/fx/<catégorie>.lua`, même forme que `epees.lua`.
- Chaque phase : `P(arc, { couches })`. `arc` ∈ net | onde | eclats | dechire pour `swing` des
  catégories de mêlée ; `nil` partout ailleurs (et pour tous les `hit`, `cast`, `release`, `impact`).
- Couches par phase : `swing` 3 à 6, `hit` 4 à 8 (finisher 8 à 12), `cast` 3 à 5, `release` 4 à 8,
  `impact` 6 à 12. Maximum absolu 14 (au-delà le test échoue).
- Instants `t` en secondes, de 0 à 1,5. Les phases `hit`/`impact` partent à 0 ; la retombée (débris,
  poussière, étincelles) à 0,05–0,3.
- Les 3 tons obligatoires : chaque phase `hit`, `impact` et `release` contient au moins un `flash` ou
  `slash`/`cross` avec `c2 = "white"` ou `c = "white"`, et au moins une couche de couleur `primary` ou
  `secondary`.
- Écrans (`shake`, `hitstop`, `fov`, `tint`, `vignette`) : au plus 3 par phase. Légers : shake ≤ 0,15 ;
  moyens : ≤ 0,3 ; finishers et ultimes : jusqu'à 0,55. `hitstop` ≤ 0,12.
- Interdit : inventer un effet, un champ, un ancrage ou une couleur ; copier une phase d'une autre
  (le test le détecte) ; copier une phase d'`epees.lua` telle quelle.
- Chaque coup d'enchaînement d'une catégorie diffère du précédent par au moins deux de : `roll`,
  `length`, `at`, `lift`, `arc`, nombre de couches.
- Valeurs de force croissante dans l'enchaînement : coup 1 < coup 2 < … < finisher (longueur, nombre
  d'étincelles, puissance d'écran).

## 4. Identité par catégorie

| Catégorie | Identité visuelle | Motifs des vidéos | Particularités |
|---|---|---|---|
| epees | trait net blanc/teinte, croix | Phantom Rush, Void Rend | **déjà écrit : référence** |
| dagues | rapide, petit, contrasté, afterimages | Flash Godspeed, Void Rend | traits courts (4–8 studs), `afterimage` fréquent, `dark` en accent, 5 coups très vifs, pas de gros shake (≤ 0,12) hors finisher |
| lances | portée, ligne, estoc | Lightning Rupture (trait + anneau en tête), Phantom Rush | `roll = 0` dominant, `streaks` spread ≤ 12, `ring` au bout (`at = "front"`), `shards` à l'impact, `beam`/`wave` étroits |
| haches | lourd, large, rouge/terre | Crimson Rend | arcs `dechire`, `shards` + `dust` + `debris`, fissures, `roll` 60–90, hitstop 0,06–0,1 |
| masses | écrasement, onde de choc | Thunder Fang, Energy Sphere | `shock` rayon 8–14, `fissure`, `debris` 20+, `vignette`, `fov` négatif en préparation, shake fort, hitstop long (0,08–0,12) |
| fleaux | tournoi, chaînes, inertie | Storm Reaver (traits fins + poussière) | `roll` alternés, `streaks` spread large, `ring` verticaux (`flat = 0`), `debris`, rotations (whirlwind très riche) |
| arcs | tir, flèche, pluie | Lightning Rupture (traînée + anneau), Storm Reaver | `swing` au lâcher : `streaks` + `ring` à la corde (`at = "tip"`) ; `rain`, `circle`, `beam` pour les compétences ; peu de `shake` |
| arbaletes | sec, mécanique, recul | Flash Godspeed (éclat net) | `flash` au bout de l'arme, `sparks` serrés (spread ≤ 30), recul `fov` négatif −2, `shake` bref ; `shards` à l'impact |
| batons_feu | brasier, éruption | Energy Sphere (en rouge/orange) | `dust` chaud (`c = "secondary"`), `scorch`, `meteor`, `nova`, `light` fort, flammèches (`sparks` gravity négative) |
| batons_givre | cristaux, onde froide | Thunder Fang (bleu), Storm Reaver | `shards` nombreux, `ring` au sol, `nova`, `circle`, `tint` froid, `sparks` lents (speed ≤ 30) |
| batons_lumiere | rayons, colonnes, halo | Lightning Rupture (blanc/or) | `beam`, `meteor` (colonnes), `light` très fort, `flash` grands, `ring` multiples (3 à 0,08 s d'écart), `fov` + |
| batons_damnes | ombre, invocation, vide | Void Rend (noir/blanc/rouge), Crimson Rend | `dark` en couleur principale des `slash`/`shards`, `vignette` forte, `summon`, `bolt` sombres, `tint`, `circle` |

## 5. Correspondance briques ↔ vidéos (toutes les catégories)

Mêlée : `dash_slash` ← Phantom Rush / Flash Godspeed ; `leap_slam` ← Thunder Fang / Energy Sphere (saut
puis choc au sol) ; `whirlwind` ← Storm Reaver (cercle de traits) ; `flurry` ← Void Rend (rafale croisée) ;
`wave` ← Crimson Rend (onde projetée) ; `charged_strike` ← Energy Sphere (charge, éruption) ; `rising` ←
Lightning Rupture (trait ascendant) ; `pierce` ← Lightning Rupture (estoc, anneau en tête).
Tir (arcs, arbalètes) : `volley` salve, `charged_shot` tir chargé (flash + faisceau), `backflip_shot`
(saut arrière : traits de vitesse, afterimage), `rain` (pluie sur cercle au sol), `fan_shot` (éventail :
plusieurs `streaks` à angles), `kneel_shot` (tir lourd précis : `beam`/`projectile` lourd), `spin_shot`
(tir tournoyant : `ring` + `streaks` à 360°), `ground_shot` (tir au sol : `shock`, `debris`, `fissure`).
Bâtons : `bolt` éclairs/traits, `channel` canalisation (`charge`, `circle`, `beam`), `nova` onde, `meteor`
chute (météores/colonnes), `beam` faisceau, `whirl` tourbillon, `leap_cast` bond puis sort, `summon`
invocation. Teinte et motif viennent de l'élément (voir tableau §4).

## 6. Touches R, F, G et verrouillage automatique

- Chaque catégorie a trois signatures (`fx/slots/<cat>.lua`) : `slot_r` (capacité 1), `slot_f` (capacité 2),
  `slot_g` (ultime). `cast` joue avant la chaîne de briques, `impact` après la dernière. Les briques gardent
  leurs propres phases ; seule la palette de l'arme change.
- Une compétence dont l'action dure plus d'une seconde (`LOCK_ON_SECONDS` dans `CombatController`) se
  verrouille seule : cible la plus proche du viseur (écran), sinon la plus proche du joueur (70 studs),
  sinon un point à 14 studs devant lui. Les plus rapides gardent la visée manuelle. Les compétences de
  classe sont déjà visées par le serveur (`SkillTargeting` : ennemi le plus proche).
