# Wyrm de la Faille

**À VALIDER par le créateur avant implémentation.**

Zone : Coulées de Brasillon (`cendres_vives`, sol **Basalt**, fissures de **CrackedLava**). Boss serpent, longueur de corps 12 studs. Source : `Bestiary.lua`, zone `zone_cendres_vives`, boss `wyrm_de_la_faille`.

## Constantes utilisées

- Marche : 16 studs/s. Pendant un coup : 10. Sprint (Ctrl) : 26, voir section 6.
- Esquive : 70 studs/s pendant 0,2 s, soit **14 studs** (roulade : 13,7). Invulnérable 0,3 s, recharge 1,2 s.
- Arène proposée : **rayon 42 studs** (surface 5 542 studs², plafond 70 % = 3 879 studs²).
- Corps du boss : emprise de 5 studs de rayon (hypothèse).
- Règle de marche : I / 16 > durée + 0,06 s, où I est le rayon inscrit de la zone.
- Règle d'esquive : I < 13 studs.

## 1. Apparence et palette

Traits du Bestiaire : gueule, épines, cornes, nageoires. Serpent de faille : corps long à écailles de pierre, épines dorsales, gueule ouverte, faille lumineuse le long du dos.

| Rôle | Hex | RGB | Contraste sur Basalt | Note |
|---|---|---|---|---|
| Corps (écailles) | `#6F8C86` | 111, 140, 134 | 3,2 | Gris-vert, net sur le basalte |
| Secondaire (ventre, cornes) | `#C9B79C` | 201, 183, 156 | 5,9 | Os pâle |
| Détail (faille lumineuse, gueule) | `#FFD27A` | 255, 210, 122 | 8,2 | Jaune chaud, sans rouge |

Palette d'origine : (98, 36, 32) pour le corps, contraste 1,0 sur le basalte (quasi invisible), et un rouge sombre qui se confond avec le marqueur rouge. Le ventre d'origine (240, 130, 36) est remplacé par un os pâle pour éviter l'orange du marqueur. Contrastes sur une approximation RGB du matériau Basalt (58, 56, 58), à vérifier en Studio.

## 2. Attaques de base

- **M1** : non esquivable, morsure de la gueule, portée Allonge (12 studs). Préparation 0,35 s.
- **Charge** : marqueur rectangle 20 × 6 studs (corps de serpent). Préparation = durée du marqueur.
- **Cône** : 120°, portée 14 studs. Préparation : la tête recule et se tord.
- Point à trancher : charge (I = 3 studs, marche 0,19 s) et cône (I = 6,5 studs) hors règle de marche (voir section 6).

## 3. Attaque personnalisée : Sillage de braise

- Monstre le plus fort de la zone : **Élémentaire de lave** (healthFactor 1,6 × damageFactor 1,1 = **1,76**). Le serpent reprend la lave comme attaque, sous forme de sillage.
- Taille : 6,4 studs pour l'élémentaire, 12,0 pour le boss, facteur ×1,88. Dimensions fixées par la règle de marche et l'arène.
- **Forme** : cône de **100°**, longueur **27 studs**.
- **Marqueur** : **0,60 s**.
- **Animation** : préparation, le corps se dresse et la tête se tourne vers la cible (0,60 s). Impact : la tête balaie l'arc du cône, et la traînée de braise suit le corps. Récupération 1,0 s.
- **VFX** : sillon de braise qui reste au sol quelques instants, éclats de lave au passage de la tête.
- **Son** : glissement d'écailles, puis souffle de flamme.
- **Vérification** : D = 11,7 studs (27 × sin 50° / (1 + sin 50°)), marche 0,73 s contre 0,60 s (marge 0,13). Esquive 14 > 11,7 (marge 2,3). Surface 636 studs² (11,5 %).

## 4. Compétences

### C1 : série de trois cercles qui suivent le joueur

- **Forme** : 3 disques de **rayon 12** (Ø 24), placés chacun sur la position du joueur au début de son marqueur.
- **Marqueur** : **0,60 s** par disque. Espacement **1,3 s** entre deux disques (recharge d'esquive 1,2 s).
- **Animation** : préparation, la gueule s'ouvre et le corps se tend (0,60 s). Impact : la tête frappe le sol à chaque disque. Récupération 1,0 s après le troisième impact.
- **VFX** : anneau de lave au sol, jets de braises à chaque impact.
- **Son** : sifflement court à chaque marqueur, puis claquement sourd.
- **Vérification** : I = 12, marche 0,75 s contre 0,60 s (marge 0,15). Esquive 14 > 12 (marge 2). Surface 452 studs² par disque (8 %), un seul disque actif à la fois. Durée totale : 3,2 s.

### C2 : passe de la gueule (ligne)

- **Forme** : bande de **23 × 36 studs** partant du boss, en ligne droite.
- **Marqueur** : **0,60 s**.
- **Animation** : préparation, la gueule s'ouvre en grand, la tête à hauteur du sol (0,60 s). Impact : le serpent se détend et traverse la bande en une passe de la gueule. Récupération 1,2 s.
- **VFX** : traînée de lave sous le corps, éclats de gueule.
- **Son** : grondement qui monte, puis claquement de mâchoires.
- **Vérification** : I = 11,5, marche 0,72 s contre 0,60 s (marge 0,12). Esquive 14 > 11,5 (marge 2,5). Surface 828 studs² (15 %).

### C3 : cercle puis anneau (deux vagues)

- **Vague 1** : disque de rayon **11** (Ø 22) centré sur le joueur, marqueur 0,55 s, impact à T.
- **Vague 2** : anneau de rayon intérieur **16** et extérieur **36**, centré sur le boss, marqueur 0,55 s, impact à **T + 0,35 s**.
- **Issue** : à T + 0,35 s, être à moins de 16 studs du boss (esquive vers le boss) ou au-delà de 36. Piège : une esquive vers l'extérieur depuis un point à 2 à 22 studs du boss.
- **Animation** : préparation, le serpent s'enroule autour de sa position (0,55 s). Impact 1 : coup de tête au sol. Impact 2 : le corps claque sur le sol, onde de faille 0,35 s plus tard. Récupération 1,0 s.
- **VFX** : disque de lave à l'impact 1, anneau de faille à l'impact 2.
- **Son** : signal sourd au début de la vague 1, claquement à chaque impact.
- **Vérification** :
  - Vague 1 : I = 11, marche 0,69 s contre 0,55 s (marge 0,14). Esquive 14 > 11 (marge 3).
  - Vague 2 : I = 10, marche 0,625 s contre 0,55 s (marge 0,075).
  - Surfaces simultanées : 3 647 studs², soit 65,8 % de l'arène.

## 5. Rythme

- **Délai minimum** entre la fin d'une compétence et le début de la suivante : **3,0 s**.
- **Fenêtre de vulnérabilité** : 1,5 s après le dernier impact, dégâts reçus × 1,25 (valeur de départ à valider).
- Les M1 non esquivables restent soumis à la section 7.4.

## 6. Points à trancher

1. **Sprint** : à 26 studs/s, toutes les zones de cette fiche se franchissent à la course. Recommandation : plafonner à 16 studs/s pendant un marqueur de boss.
2. **Charge et cône de base** : hors règle de marche. À décider.
3. **Attaque personnalisée** : non définie dans les données. La forme ci-dessus est une proposition.
4. **Rayon d'arène** : 42 studs, imposé par la vague en anneau de C3.
