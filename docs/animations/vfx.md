# Effets visuels de combat : presets et budgets

Code : `src/client/controllers/combat/CombatFx.lua` (dessin),
`src/client/controllers/combat/FxParticles.lua` (particules et lumières),
`src/client/controllers/VfxPool.lua` (réserve de pièces), `src/shared/data/combat/Themes.lua`
(palettes et presets). Tout est joué côté client à partir d'objets réutilisés.

Construction : pièces générées par code (arcs, ondes, fissures, cercles) et `ParticleEmitter` avec les
seules textures livrées avec le moteur (`rbxasset://textures/particles/`), aucun envoi d'asset :
`explosion01_implosion_main` (éclat, halo), `explosion01_shockwave_main` (anneaux),
`explosion01_core_main` (flammes), `sparkles_main` (étincelles, scintillements), `smoke_main`
(poussière, fumée), `forcefield_vortex_main` (sceau au sol), `SquareParticle.png` (gravillons).
La spec (§12.2) prévoit des textures peintes : elles demandent un envoi d'images, à faire plus tard.

## Traînées (attachées à la lame)

| Preset | Durée de vie (s) | Transparence de départ | Émission lumineuse |
|---|---|---|---|
| fine | 0,11 | 0,35 | 1 |
| large | 0,22 | 0,30 | 0,9 |
| double | 0,16 | 0,25 | 1 |
| braise | 0,20 | 0,20 | 1 |
| givre | 0,18 | 0,30 | 0,9 |
| lumiere | 0,15 | 0,15 | 1 |
| fumee | 0,30 | 0,40 | 0,2 |

Toutes s'effilent jusqu'à zéro et passent de la lueur à la principale puis à la secondaire.

## Arcs de taille

Croissant pointu aux deux bouts, lissé par une courbe entre les poses de l'animation ; la queue se
dissout avant la tête ; gerbe d'étincelles au bout (détail 2 et plus). Segments par niveau : 5, 10, 16.

- `net` : croissant plein, bord lumineux.
- `onde` : croissant suivi d'une seconde vague plus pâle (détail 2 et plus).
- `eclats` : croissant ajouré, gerbe d'éclats plus large.
- `dechire` : bord irrégulier.

## Impacts en couches

1. Éclat blanc et cœur néon (0,12 s), halo teinté (détail 2 et plus).
2. Anneau d'air face à la caméra (détail 2 et plus).
3. Étincelles étirées dans le sens de leur course, plus quelques traits nets.
4. Coup lourd : bouffée légère (détail 2 et plus) et `PointLight` de 0,18 s (détail 3 seulement).
5. Matière du thème : `etincelles`, `flammeches`, `glace`, `ombres`, `foudre`, `feuilles`,
   `poussiere`. Les volutes restent petites et transparentes pour ne jamais masquer le personnage.

## Effets au sol

Onde de choc (anneaux au rayon exact, vague de lumière, couronne de poussière), débris qui
rebondissent (couleur et matériau du sol), traces au bord adouci, fissures dont la lueur refroidit,
cercles magiques à runes et sceau. Le sol est lu par lancer de rayon au point d'impact.

## Ultimes et distance

Projectiles à sillage continu, faisceau avec anneaux le long de l'axe, météore à traînée de flammes,
nova en champ de force et pointes effilées, onde rasante doublée d'un écho, charge qui aspire
l'énergie vers l'arme.

## Niveaux de qualité

| Réglage | Valeur |
|---|---|
| Niveau de départ | 3 sur PC, 2 sur appareil tactile |
| Baisse d'un cran | après 3 s sous 30 images/s |
| Remonte d'un cran | après 10 s au-dessus de 55 images/s |
| Menu « Qualité des effets : basse » | plafonne à 1 sur PC, 2 sur mobile |
| Forçage pour les tests | attribut joueur `VfxQuality` (1 à 3) |
| Effets des autres joueurs | au plus 2 au-delà de 50 studs, 1 au-delà de 90, rien au-delà de 220 |
| Animations des autres joueurs | une image sur deux au-delà de 90 studs, arrêt au-delà de 220 |
| Secousse de caméra | désactivable dans les options (« Secousse de caméra ») |
| Réserve d'objets | 160 pièces gardées au maximum par forme, rangées hors de vue sans reparentage |
| Émetteurs | 16 au maximum par style, repris seulement quand leurs particules sont mortes |
| Lumières | 4 au maximum, sans ombres |

## Mesures (13/12/2026, avant le polissage des effets : à refaire)

MicroProfiler dans Studio, une arme à l'épée, combo maintenu puis ultime, un monstre à portée.

| Mesure | Valeur |
|---|---|
| Image au repos | 25,7 ms en moyenne |
| Image en combat | 26,6 ms en moyenne (médiane 26,6 ; 95e centile 27,8) |
| Boucle d'animation au repos | 0,08 ms par image |
| Boucle d'animation en combat | 0,53 ms par image (pire appel 2,3 ms) |
| Arc de taille | 1,7 ms par arc (pire 2,0 ms) |
| Impact | 0,5 ms |
| Pièces dans la réserve après le combat | 84 |

La durée d'image vient de Studio sur cette machine : elle est la même au repos. Aucune mesure n'a
encore été faite sur un téléphone ni avec plusieurs joueurs.

## Palettes et presets par thème (R ; V ; B)

<!-- themes:debut -->
| Thème | Principale | Secondaire | Lueur | Traînée | Arc | Impact | Sons |
|---|---|---|---|---|---|---|---|
| acier | 226 ; 232 ; 240 | 148 ; 163 ; 184 | 255 ; 255 ; 255 | fine | net | etincelles | metal |
| braise | 255 ; 122 ; 38 | 214 ; 40 ; 40 | 255 ; 214 ; 110 | braise | dechire | flammeches | feu |
| foudre | 120 ; 176 ; 255 | 255 ; 236 ; 120 | 214 ; 236 ; 255 | double | eclats | foudre | foudre |
| givre | 165 ; 221 ; 255 | 90 ; 190 ; 230 | 240 ; 252 ; 255 | givre | eclats | glace | glace |
| lumiere | 255 ; 220 ; 120 | 255 ; 246 ; 214 | 255 ; 255 ; 236 | lumiere | onde | etincelles | sacre |
| nature | 122 ; 196 ; 90 | 66 ; 122 ; 58 | 214 ; 250 ; 160 | double | net | feuilles | bois |
| ombre | 140 ; 82 ; 214 | 38 ; 24 ; 56 | 150 ; 236 ; 170 | fumee | dechire | ombres | sombre |
| pierre | 178 ; 150 ; 118 | 110 ; 102 ; 98 | 236 ; 214 ; 178 | large | onde | poussiere | pierre |
| sang | 196 ; 30 ; 58 | 92 ; 8 ; 24 | 255 ; 120 ; 130 | double | dechire | etincelles | metal |
| vent | 178 ; 240 ; 236 | 220 ; 232 ; 240 | 240 ; 255 ; 255 | large | onde | poussiere | vent |
<!-- themes:fin -->

Chaque arme part de son thème puis varie la teinte, la traînée, l'arc, la vitesse et l'échelle de
façon déterministe (`shared/logic/combat/Profiles`) : deux armes n'ont pas le même rendu.
