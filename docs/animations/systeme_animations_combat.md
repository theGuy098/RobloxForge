# Système d'animations, de combat et de VFX

> Document complémentaire à `02_plan_opus_etapes.md`. Il ne remplace aucune règle du plan : serveur autoritaire, données découplées du code, Luau strict, tests, points d'arrêt et `questions_ouvertes.md` s'appliquent ici aussi. Lis-le en entier avant de toucher aux animations.

---

## 1. Objectif

Produire les animations de personnage, les effets visuels (VFX) et le ressenti de combat de toutes les armes du jeu (324 armes réparties en 12 catégories, annexe A du plan), avec un niveau de qualité comparable aux deux vidéos de référence fournies par le créateur (section 3).

Contrainte centrale : il est impossible de faire une animation unique à la main pour chaque arme. Le système doit donc être **génératif et piloté par les données** :

1. **Une base par catégorie d'arme** : un moveset complet (posture, déplacements, auto-attaques, capacités communes) partagé par toutes les armes de la catégorie.
2. **Des variantes par arme** : couleur, traînée, effets de coup, sons, légère variation de vitesse et d'échelle, ultime propre. Ajouter une arme doit se résumer à ajouter une entrée de données.
3. **Des ultimes composés** à partir d'une bibliothèque de briques d'animation réutilisables, paramétrées par les données de l'arme.

---

## 2. Rappel de l'annexe A (ce que le système doit couvrir)

Pour chaque arme :

- **Auto-attaque** commune à toute la catégorie (combo M1).
- **2 capacités communes** à la catégorie.
- **1 ultime propre** à l'arme.
- **1 passif propre** (pas forcément animé, mais peut avoir un VFX).

Catégories : Épées, Haches, Lances, Dagues, Arcs, Arbalètes, Bâtons de feu, Bâtons de givre, Bâtons de lumière, Bâtons damnés, Masses, Fléaux.

Conséquence : on a **12 movesets de base**, **24 capacités communes**, et **324 ultimes**. Les 324 ultimes ne peuvent pas être 324 animations faites une par une : ils sont composés (section 7).

---

## 3. Vidéos de référence : ce qu'il faut viser

Le créateur fournit deux vidéos. Avant toute production, extrais-en les images (méthode en section 10) et rédige une fiche d'analyse dans `docs/animations/references.md`. Voici ce qui en a déjà été observé, à vérifier et compléter image par image.

### 3.1 Référence 1 : combo M1 à doubles épées

- Rig de test bloc (type R6, faces étiquetées FRONT/BACK), une épée dans chaque main.
- **Important** : les doubles épées ne sont qu'un exemple du **niveau de qualité** attendu (vrai mouvement du corps, combos lisibles, VFX en couches). Ce n'est pas une demande de doubles armes. Chaque catégorie garde son arme unique et sa propre chorégraphie (section 16).
- Postures **très basses et très larges** : genoux pliés, buste penché, appuis écartés. Rien n'est joué « debout droit ».
- **Rotation du buste** importante à chaque coup (souvent 60 à 90 degrés), et plusieurs coups en **rotation complète à 360 degrés**, au sol et en saut.
- Les deux lames **alternent** : un coup part de la gauche, le suivant de la droite, ce qui donne une lecture claire du rythme.
- Chaque coup produit un **arc de taille en croissant** (mesh ou texture) rose/blanc, lumineux, en mode additif, couvrant 180 à 270 degrés, qui apparaît au moment de l'impact et disparaît en 0,15 à 0,25 s.
- Des **traînées fines** suivent les lames entre les coups.
- La caméra tourne autour du personnage : les animations restent lisibles de tous les angles, il n'y a pas d'angle « truqué ».

### 3.2 Référence 2 : capacité de dash à l'épée

- Le personnage **fonce en ligne droite sur plusieurs mètres** en un instant, lame tendue, avec une traînée rouge sur la lame.
- À l'arrivée : **explosion d'impact** composée de plusieurs couches simultanées : éclair lumineux bref, étincelles orange, fumée et poussière blanches, **débris de roche** (blocs sombres) projetés en l'air, arcs de taille en croissant rouges.
- Des **traces de poussière** restent au sol le long du trajet et retombent lentement.
- La même capacité est rejouée avec une **autre palette** (bleu, violet, blanc) : c'est exactement le principe des variantes par arme. Même animation, même structure d'effet, seules les couleurs changent.

### 3.3 Ce qui fait la qualité de ces références

La qualité vient surtout de quatre choses, qu'il faut reproduire, pas des modèles (ce sont des rigs de test) :

1. **Des poses fortes et exagérées** aux moments clés (anticipation, impact).
2. **Un timing contrasté** : préparation lente, frappe très rapide, petite pause sur l'impact, retour plus lent.
3. **Des VFX en couches** synchronisés à l'image près avec l'animation.
4. **Du ressenti** : petit tremblement de caméra, pause d'impact (hitstop), débris, son.

Note : le style du jeu est « semi-réaliste » (section 12 du plan) alors que les références sont de style anime. Garde la qualité de mouvement et de synchronisation des références, mais adapte l'intensité des VFX au style validé. À inscrire dans `questions_ouvertes.md` (section 13 de ce document).

---

## 4. Décision préalable : le rig

Toutes les animations dépendent du rig du personnage. Une animation faite pour R6 ne fonctionne pas sur R15 et inversement. Ce choix doit être **tranché par le créateur avant toute production**. Inscris-le dans `questions_ouvertes.md` avec cette proposition :

| Critère | R6 | R15 |
|---|---|---|
| Correspond aux vidéos de référence | Oui | Non, mais le rendu se transpose |
| Coudes et genoux | Non | Oui (coups plus naturels, postures plus fines) |
| Style « semi-réaliste » demandé | Moins adapté | Plus adapté |
| Armures visibles (casque, plastron, bottes, annexe B) | Possible | Plus propre (pièces par segment) |
| Coût d'animation | Plus faible | Plus élevé (plus d'articulations) |

Proposition à soumettre : **R15**, pour le style semi-réaliste et les armures, en reprenant le timing, les poses et les VFX des références. Ne commence aucune animation tant que la réponse n'est pas validée.

---

## 5. Architecture en trois couches

```
Couche 1 : Moveset de catégorie      (12)   ← animations publiées, partagées
Couche 2 : Profil visuel de l'arme   (324)  ← pure donnée, aucune animation nouvelle
Couche 3 : Ultime composé            (324)  ← enchaînement de briques + paramètres
```

### 5.1 Couche 1 : moveset de catégorie

Chaque catégorie possède un jeu d'animations complet :

| Animation | Mêlée | Distance | Bâtons |
|---|---|---|---|
| Idle armé | oui | oui | oui |
| Marche et course armées | oui | oui | oui |
| Dégainer / rengainer | oui | oui | oui |
| Combo auto-attaque (3 à 5 coups) | oui | tirs en chaîne | projectiles en chaîne |
| Coup final du combo (projection ou brise-garde) | oui | tir chargé | projectile chargé |
| Garde ou parade | oui | non (roulade) | barrière |
| Esquive (avant, arrière, côtés) | oui | oui | oui |
| Réaction aux coups (légère, lourde, projection) | commun à tous | | |
| Capacité commune 1 | oui | oui | oui |
| Capacité commune 2 | oui | oui | oui |

Estimation : environ 15 à 20 animations par catégorie, soit 180 à 240 animations au total, plus la bibliothèque de briques d'ultimes (section 7). C'est un volume publiable et maintenable.

### 5.2 Couche 2 : profil visuel de l'arme

Une arme ne crée **aucune nouvelle animation**. Elle modifie :

- la **palette** (couleur principale, secondaire, lueur) appliquée aux traînées, arcs de taille, étincelles, lumières ;
- le **preset de traînée** (fine, large, double, fumée, braise, givre…) ;
- le **preset d'arc de taille** (croissant net, croissant déchiré, onde, éclats) ;
- le **preset d'impact** (étincelles, éclats de glace, flammèches, ombres…) ;
- un **multiplicateur de vitesse** borné (par exemple 0,9 à 1,1) appliqué via `AnimationTrack:AdjustSpeed`, avec recalcul des fenêtres de coup ;
- une **échelle** de VFX bornée ;
- un **jeu de sons** ;
- son **ultime** (couche 3) et le VFX de son **passif**.

### 5.3 Couche 3 : ultime composé

Voir section 7.

---

## 6. Génération des animations par le code

### 6.1 Principe

Une animation Roblox est une `KeyframeSequence` : une suite de `Keyframe` (instants) contenant des `Pose` (une par articulation, avec un `CFrame`, un `EasingStyle` et une `EasingDirection`). Elle peut donc être **construite par un script** à partir de données.

Pipeline :

```
Données de poses (Luau)  →  Générateur (script Studio)  →  KeyframeSequence
     →  Aperçu dans Studio  →  Revue (checklist section 9)  →  Publication
     →  ID d'animation enregistré dans les données
```

### 6.2 Format des données de poses

Chaque animation est décrite par des **poses clés** et des **marqueurs**. Les angles sont en degrés, relatifs à la pose de repos du rig.

```lua
--!strict
export type EaseName = "Linear" | "Sine" | "Quad" | "Cubic" | "Back" | "Elastic" | "Constant"
export type EaseDir = "In" | "Out" | "InOut"

export type JointPose = {
	rot: Vector3,          -- degrés (X, Y, Z)
	pos: Vector3?,         -- studs, rarement utilisé hors racine
	ease: EaseName?,       -- easing vers CETTE pose
	dir: EaseDir?,
}

export type KeyPose = {
	t: number,                         -- secondes
	joints: { [string]: JointPose },   -- nom d'articulation du rig validé
}

export type MarkerName = "Hit" | "TrailOn" | "TrailOff" | "SlashVfx" | "ImpactVfx"
	| "Sfx" | "CameraShake" | "CancelWindowOpen" | "CancelWindowClose" | "RootMotion"

export type AnimMarker = {
	t: number,
	name: MarkerName,
	param: string?,        -- ex. "arc_gauche", "lourd", "dash_18"
}

export type AnimDef = {
	id: string,                        -- ex. "EPE.auto.1"
	duration: number,
	looped: boolean,
	priority: "Idle" | "Movement" | "Action" | "Action2" | "Action3" | "Action4",
	keyposes: { KeyPose },
	markers: { AnimMarker },
	assetId: string?,                  -- rempli après publication
}
```

### 6.3 Règles du générateur

- Le générateur lit les `AnimDef` et produit les `KeyframeSequence` avec les `KeyframeMarker` correspondants.
- Les marqueurs sont **générés depuis les données**, jamais placés à la main, pour qu'il n'existe qu'une seule source de vérité sur le timing.
- Il doit pouvoir produire une version **miroir** (gauche/droite) d'une animation, utile pour les combos alternés et les doubles armes.
- Il doit pouvoir **interpoler** entre deux poses clés pour créer des poses intermédiaires (étirement, dépassement) sans les saisir à la main.
- En Studio, `KeyframeSequenceProvider:RegisterKeyframeSequence` permet de prévisualiser sans publier. Ce n'est valable qu'en Studio.

### 6.4 Publication (action humaine probable)

Pour être jouées en jeu publié, les animations doivent être publiées sur le compte ou le groupe propriétaire du jeu. Vérifie si l'API Open Cloud de Roblox permet de publier des animations par script ; sinon, la publication passe par l'éditeur d'animation de Studio et c'est une **action humaine** à regrouper par lots. Après publication, les ID sont reportés dans les données (`assetId`). Un test vérifie qu'aucune `AnimDef` utilisée en jeu n'a d'`assetId` vide.

### 6.5 Option à évaluer : animation procédurale additive

Pour de petites variations par arme (balancement, inclinaison du buste, recul), on peut ajouter un léger décalage procédural sur les `Motor6D` côté client, par-dessus l'animation publiée. Avantage : aucune publication supplémentaire. Inconvénient : plus complexe, et non répliqué automatiquement. À proposer seulement après la tranche verticale (section 11), pas avant.

---

## 7. Ultimes : bibliothèque de briques

### 7.1 Principe

Chaque catégorie possède 6 à 10 **briques** d'animation courtes et publiées, chacune paramétrable. Un ultime est un **enchaînement de 1 à 4 briques**, avec ses paramètres et son thème de VFX.

Exemples de briques (à adapter par catégorie) :

| Brique | Paramètres |
|---|---|
| Dash-taille (référence 2) | distance, durée, nombre d'arcs, débris oui/non |
| Saut-frappe au sol | hauteur, rayon d'onde de choc, fissures |
| Tourbillon | nombre de tours, rayon, aspiration |
| Rafale de tailles | nombre de coups, cadence, cône |
| Projection d'onde | portée, largeur, vitesse |
| Canalisation | durée, forme de zone, tics de dégâts |
| Frappe chargée | temps de charge, multiplicateur |
| Bond arrière + tir | distance, nombre de projectiles |

### 7.2 Format

```lua
--!strict
export type UltimateStep = {
	brick: string,                          -- ex. "EPE.brick.dash_slash"
	params: { [string]: number | boolean },
	speedMult: number?,
}

export type UltimateDef = {
	id: string,                             -- ex. "EPE-07.ult"
	steps: { UltimateStep },
	vfxTheme: string,                       -- ex. "braise", "givre", "ombre"
	cooldownKey: string,                    -- renvoie au module de données d'équilibrage
}
```

Les dégâts, portées et cooldowns ne sont pas dans ces données visuelles : ils viennent des modules d'équilibrage (règle « pas de magic number »).

---

## 8. Combat : synchronisation serveur, client et VFX

### 8.1 Répartition

- **Client** : joue l'animation, les traînées, les arcs de taille, les impacts, les sons, le tremblement de caméra. Il envoie uniquement l'**intention** (« attaque », « capacité 1 »).
- **Serveur** : valide l'intention (cooldown, arme équipée, état du joueur), calcule les hitbox **à partir des temps stockés dans les données**, applique les dégâts, puis diffuse l'événement aux autres clients pour qu'ils jouent les effets.
- Le serveur **n'attend jamais** un marqueur venu du client pour infliger des dégâts. Les marqueurs servent au client pour les VFX ; le serveur utilise les mêmes temps, lus dans la même `AnimDef`.

### 8.2 Données d'un coup de combo

```lua
--!strict
export type HitboxShape = { kind: "Box" | "Sphere" | "Cone", size: Vector3, offset: CFrame }

export type ComboStep = {
	anim: string,              -- id d'AnimDef
	hitTimes: { number },      -- un ou plusieurs impacts ; égaux aux marqueurs "Hit" de l'animation (testé)
	hitbox: HitboxShape,
	damageKey: string,         -- module d'équilibrage
	cancelWindow: { open: number, close: number },
	resetAfter: number,        -- délai avant retour au coup 1
	isFinisher: boolean,
}
```

### 8.3 Ressenti (indispensable pour atteindre les références)

- **Hitstop** : très courte pause (environ 0,04 à 0,08 s) de l'animation de l'attaquant et de la cible à l'impact, réglée par donnée.
- **Tremblement de caméra** léger sur l'impact, plus fort sur les finishers et ultimes, désactivable dans les options.
- **Réaction de la cible** : animation de recul adaptée au poids du coup.
- **Mouvement de racine** (dash, bond) par `LinearVelocity` ou équivalent physique, déclenché au marqueur `RootMotion`, vérifié côté serveur (distance maximale).

---

## 9. Checklist de qualité d'une animation

Une animation n'est validée que si elle coche tout :

1. **Anticipation** visible avant chaque frappe (le corps se tord ou recule dans le sens opposé).
2. **Contraste de vitesse** : la frappe elle-même dure 2 à 4 images à 30 i/s ; la préparation et le retour sont plus lents.
3. **Dépassement** : le bras et la lame vont un peu au-delà de la pose finale avant de revenir.
4. **Rotation du buste** marquée, les hanches mènent le mouvement, les bras suivent.
5. **Appuis** : postures basses, pieds écartés, pas de glissement de pied non voulu.
6. **Lisible sous tous les angles**, y compris de dos et de côté.
7. **Arc de taille** dont la forme et le sens correspondent à la trajectoire réelle de la lame.
8. **Traînée** activée uniquement pendant la phase rapide.
9. **Enchaînement propre** : la fin du coup N se raccorde sans saut au début du coup N+1 (même pose de transition).
10. **Lecture des combos** : alternance gauche/droite ou haut/bas, le finisher est visiblement plus lourd.
11. Vérifiée en **vitesse réelle et au ralenti** (×0,25).

Les timings, le nombre de coups et la chorégraphie de chaque catégorie sont fixés dans la **section 16**.

---

## 10. Méthode de lecture des vidéos de référence

1. Extraire toutes les images de la séquence utile :
   `ffmpeg -i ref.mp4 -vf fps=30 frames/%04d.png`
2. Faire des planches pour une vue d'ensemble :
   `ffmpeg -i ref.mp4 -vf "fps=6,scale=360:-1,tile=4x4" planche_%02d.png`
3. Repérer pour chaque coup : image de début, pose d'anticipation, image d'impact, pose de fin. Noter les numéros d'images (temps = image / 30).
4. Décrire chaque pose clé articulation par articulation dans `docs/animations/fiches_poses/<categorie>.md` (angles approximatifs, direction du regard, position des pieds).
5. Ne **pas** recopier une référence coup pour coup : s'en servir pour le rythme, l'amplitude et la structure des VFX, puis adapter aux armes et au style du jeu.

---

## 11. Ordre de production

### Étape A : tranche verticale (une seule catégorie)

Catégorie conseillée : **Épées** (proche des deux références).

- Moveset complet de la catégorie (section 5.1), avec le combo M1 exactement tel que décrit en section 16.2.
- 2 capacités communes, dont une construite sur la brique dash-taille (référence 2).
- 3 armes de test avec 3 profils visuels différents (palettes et traînées distinctes), pour démontrer qu'une même animation donne trois rendus.
- 1 ultime composé de 2 briques.
- Système de combat de bout en bout : intention client, validation serveur, hitbox, dégâts, hitstop, VFX, sons, réplication aux autres joueurs.

**Point d'arrêt** : vidéo de démonstration au créateur, comparée côte à côte aux références. Ne passe pas aux autres catégories sans validation.

### Étape B : généralisation

- Les 11 autres catégories, une par une, chacune avec son point d'arrêt court.
- Bibliothèque de briques complète.
- Génération des 324 profils visuels et ultimes à partir des données de l'annexe A.

### Étape C : finition

- Budgets de performance (section 12), niveaux de qualité VFX, revue `roblox-dev:roblox-reviewer`.

### Placement dans le plan

Le plan actuel n'a pas de phase dédiée au combat. Propose au créateur, via `questions_ouvertes.md`, d'insérer une phase « Combat, animations et VFX » (probablement après la phase 6, qui crée le catalogue d'armes), en respectant l'ordre de dépendance et la règle « pas de code avant validation de la phase 2 ».

---

## 12. VFX : construction et performance

### 12.1 Composants

- **Traînées** : `Trail` entre deux `Attachment` sur la lame, couleur et transparence en `ColorSequence` / `NumberSequence` issues de la palette.
- **Arcs de taille** : `MeshPart` en croissant (ou `Beam` courbé) avec texture en dégradé, en mode lumineux, animés en rotation, échelle et transparence sur 0,15 à 0,25 s.
- **Impacts** : `ParticleEmitter` en couches (éclair, étincelles, fumée, éclats), `PointLight` bref.
- **Débris** (référence 2) : petits blocs dont la couleur reprend le matériau du sol touché, projetés puis effacés.
- **Traces au sol** : poussière et fissures qui s'estompent.

### 12.2 Textures

Les textures de taille, d'étincelles et de fumée peuvent être générées par script (Python avec numpy et PIL, outils déjà dans l'annexe C), puis importées dans Roblox. L'import d'images est une action humaine si aucune clé Open Cloud n'est configurée.

### 12.3 Outils autorisés

Uniquement ceux de l'annexe C : éditeur d'animation intégré à Studio, VFX Editor (version GitHub gratuite), Effect Designer Suite, Blender. Moon Animator est exclu (payant).

### 12.4 Performance (PC et mobile)

- VFX **uniquement côté client**, avec **réserve d'objets** (pooling), jamais de création et destruction à chaque coup.
- **Budget** par effet (nombre de particules, durée de vie, nombre de débris) défini en données, avec 3 niveaux de qualité (bas, moyen, haut) choisis automatiquement sur mobile et réglables.
- Les VFX des autres joueurs éloignés sont simplifiés ou coupés au-delà d'une distance définie en données.
- Mesure en jeu avec le MicroProfiler et rapport de chiffres réels au point d'arrêt.

---

## 13. Questions à inscrire dans `questions_ouvertes.md`

1. **Rig** : R6 ou R15 (proposition : R15, section 4).
2. **Intensité des VFX** : niveau anime des références ou version atténuée pour le style semi-réaliste.
3. **Réglage fin des timings** de la section 16 après test en jeu (les valeurs de départ sont fixées, seuls les ajustements sont à valider).
4. **Insertion d'une phase de combat** dans le plan (section 11).
5. **Effets de gameplay des finishers** (ralentissement, projection, brûlure…) : les visuels sont décrits en section 16, les effets chiffrés viennent du module d'équilibrage.
6. **Publication des animations** : par lots manuels ou via Open Cloud si c'est possible.

---

## 14. Tests attendus (TestEZ)

- Chaque arme de l'annexe A référence une catégorie existante, un profil visuel complet et un ultime valide.
- Chaque valeur de `ComboStep.hitTimes` correspond à un marqueur `Hit` de son animation, dans le même ordre et en même nombre.
- Chaque catégorie respecte le nombre de coups et l'ordre des trajectoires de la section 16.
- Chaque `AnimDef` utilisée en jeu a un `assetId` non vide.
- Chaque brique citée par un ultime existe dans la bibliothèque de sa catégorie.
- Les multiplicateurs de vitesse et d'échelle restent dans leurs bornes.
- Les fenêtres d'annulation sont comprises dans la durée de l'animation.

---

## 15. Livrables de documentation

- `docs/animations/references.md` : analyse des vidéos de référence.
- `docs/animations/fiches_poses/` : une fiche de poses clés par catégorie.
- `docs/animations/bibliotheque_briques.md` : liste des briques et de leurs paramètres.
- `docs/animations/vfx.md` : presets de traînées, d'arcs, d'impacts et budgets.
- Entrées dans `docs/journal.md` à chaque étape, au format de la section 8 du plan.

---

## 16. Fiches de combo M1 par catégorie

Cette section fixe la chorégraphie de l'auto-attaque de chaque catégorie. Elle est à suivre telle quelle : ne réinvente pas les combos, transforme ces fiches en `AnimDef` et `ComboStep`. Les durées et temps d'impact sont des **valeurs de départ** stockées en données, ajustables après test sans toucher au code.

Lecture des tableaux : **Durée** = durée totale du coup ; **Impact** = temps du ou des marqueurs `Hit` depuis le début du coup. Directions données du point de vue du personnage (« droite » = sa droite).

### 16.1 Règles communes à toutes les catégories

1. **Le corps entier bouge.** Un coup n'est jamais « le bras qui balance l'arme » : hanches, buste, épaules, tête et appuis participent. Les hanches lancent le mouvement, les bras suivent, l'arme arrive en dernier.
2. **Longueur et vitesse selon l'arme** : plus l'arme est légère, plus le combo est long et rapide (dagues), plus elle est lourde, plus il est court et lent avec des impacts puissants (masses, haches).
3. **Alternance** : deux coups consécutifs ne partent jamais du même côté, pour que le rythme se lise.
4. **Finisher** : le dernier coup est plus lent, plus ample, avec un hitstop plus long, un tremblement de caméra plus fort et un effet de projection ou de zone.
5. **Avancée** : chaque coup de mêlée fait avancer le personnage de 0,5 à 1,5 stud (marqueur `RootMotion`, distance en données), le finisher jusqu'à 4 studs.
6. **Orientation** : au début de chaque coup, le personnage pivote en 0,05 s vers la cible verrouillée, sinon vers la direction de la caméra.
7. **Enchaînement** : si l'entrée suivante arrive dans la fenêtre d'annulation (par défaut les 40 derniers pour cent du coup), le coup suivant démarre ; sinon le personnage revient en garde et le combo repart au coup 1 après `resetAfter` (0,8 s par défaut).
8. **Raccord** : la pose finale du coup N est la pose de départ du coup N+1, pour éviter tout saut.
9. **Pièces mobiles de l'arme** (corde d'arc, chaîne et boule du fléau, levier d'arbalète) : modélisées comme parties de l'arme reliées par `Motor6D` et **animées dans la même animation** que le corps, pour rester parfaitement synchronisées. La corde d'arc peut être faite de deux `Beam` reliés à un `Attachment` d'encoche animé.
10. Le multiplicateur de vitesse de chaque arme (section 5.2) s'applique à toutes les durées et à tous les temps d'impact du combo.

### 16.2 Épées : « Enchaînement de taille » (4 coups)

Garde : épée tenue main droite, pointe vers l'avant, appuis décalés, genoux fléchis.

| Coup | Durée | Impact | Corps | Trajectoire de l'arme | VFX |
|---|---|---|---|---|---|
| 1 | 0,36 s | 0,14 s | Buste vrillé vers la droite en anticipation, puis déroulé ; pas court du pied gauche | Diagonale **haut droite → bas gauche** | Arc de taille diagonal, traînée |
| 2 | 0,36 s | 0,13 s | Épaules tournent dans l'autre sens, pas du pied droit | Revers **haut gauche → bas droite** | Arc diagonal inverse |
| 3 | 0,40 s | 0,16 s | Pivot sur l'appui avant, hanches qui mènent, buste penché | Taille **horizontale large droite → gauche** à hauteur de poitrine | Arc horizontal large (environ 220 degrés) |
| 4 (finisher) | 0,62 s | 0,30 s | Tour complet sur soi avec petit saut, avancée de 3 studs, réception jambes fléchies | Taille **circulaire à 360 degrés** qui finit lame tendue sur le côté | Arc circulaire, étincelles, hitstop 0,08 s, projection de la cible |

### 16.3 Dagues : « Entailles rapides » (5 coups)

Garde : dague main droite, corps très bas et penché vers l'avant, poids sur l'avant des pieds, petits pas rapides.

| Coup | Durée | Impact | Corps | Trajectoire de l'arme | VFX |
|---|---|---|---|---|---|
| 1 | 0,24 s | 0,09 s | Petit pas avant, épaule droite qui part | Entaille **horizontale gauche → droite** courte | Arc fin et court |
| 2 | 0,24 s | 0,09 s | Rotation inverse du buste | Revers **droite → gauche** | Arc fin inverse |
| 3 | 0,26 s | 0,07 s et 0,15 s | Buste projeté vers l'avant deux fois | **Double estoc** rapide vers le torse | Deux éclairs de pointe |
| 4 | 0,28 s | 0,12 s | Le personnage s'accroupit presque au sol et tourne | Entaille **basse en rotation** aux jambes | Arc bas au ras du sol, poussière |
| 5 (finisher) | 0,48 s | 0,18 s et 0,26 s | Bond en avant de 4 studs, réception en appui fendu | Entaille **montante puis descendante** très rapide formant un **X** | Croix lumineuse en X, recul léger de la cible |

### 16.4 Lances : « Estoc répété » (4 coups)

Garde : deux mains sur la hampe, main arrière près de la hanche, pointe à hauteur de poitrine, appuis fendus.

| Coup | Durée | Impact | Corps | Trajectoire de l'arme | VFX |
|---|---|---|---|---|---|
| 1 | 0,40 s | 0,16 s | Fente avant, la main arrière pousse, la hampe glisse dans la main avant | **Estoc droit** vers le torse | Traînée fine en ligne, onde à la pointe |
| 2 | 0,38 s | 0,14 s | Rétraction puis buste qui se redresse | **Estoc haut** vers la tête | Traînée en ligne |
| 3 | 0,44 s | 0,20 s | Rotation des hanches d'environ 120 degrés | **Balayage horizontal** avec la hampe, la pointe trace un arc bas | Arc large au ras du sol |
| 4 (finisher) | 0,60 s | 0,30 s | Course courte de 3 studs, tout le corps aligné derrière la pointe | **Estoc perforant** qui traverse en ligne (touche plusieurs cibles) | Longue traînée, onde conique, hitbox en ligne |

### 16.5 Haches : « Taillade lourde » (3 coups)

Garde : hache à deux mains, armée derrière l'épaule droite, poids sur la jambe arrière.

| Coup | Durée | Impact | Corps | Trajectoire de l'arme | VFX |
|---|---|---|---|---|---|
| 1 | 0,52 s | 0,24 s | Transfert de tout le poids vers l'avant, pas lourd | Diagonale lourde **haut droite → bas gauche** | Arc épais, éclats |
| 2 | 0,56 s | 0,26 s | L'élan continue : rotation complète du buste, pivot du pied avant | Revers **horizontal gauche → droite** | Arc horizontal épais |
| 3 (finisher) | 0,80 s | 0,42 s | Hache levée au-dessus de la tête à deux mains, dos cambré, puis abattage | **Verticale descendante**, lame plantée dans le sol | Fissure linéaire devant, débris, tremblement de caméra fort |

### 16.6 Masses : « Martèlement » (3 coups)

Garde : masse à deux mains, tête de la masse basse, corps ancré, très lourd.

| Coup | Durée | Impact | Corps | Trajectoire de l'arme | VFX |
|---|---|---|---|---|---|
| 1 | 0,60 s | 0,28 s | Le corps est **entraîné par le poids de la masse** dans la direction de l'attaque, demi-pas emporté par l'inertie | Balancement **latéral droite → gauche** à hauteur de hanche | Arc lourd, onde d'air, éclats |
| 2 | 0,62 s | 0,30 s | Le corps se redresse en suivant la masse | Revers **montant bas gauche → haut droite** | Arc montant, cible légèrement soulevée |
| 3 (finisher) | 0,90 s | 0,50 s | Petit saut, masse levée au-dessus de la tête, réception en **fracassant le sol** | **Verticale descendante dans le sol** devant le personnage | **Attaque de zone** : onde de choc circulaire (rayon en données, environ 8 studs), fissures en étoile, débris de roche de la couleur du sol, poussière, éclair, hitstop 0,10 s, tremblement fort |

### 16.7 Fléaux : « Moulinet » (4 coups)

Garde : manche main droite, chaîne et boule qui pendent et oscillent légèrement (animées).

| Coup | Durée | Impact | Corps | Trajectoire de l'arme | VFX |
|---|---|---|---|---|---|
| 1 | 0,44 s | 0,22 s | Bras qui part de l'épaule gauche, buste qui se déroule | **Fouet horizontal**, la boule frappe à bout de chaîne (longue portée) | Traînée sur la boule |
| 2 | 0,46 s | 0,24 s | Un tour de moulinet au-dessus de la tête, puis frappe | **Diagonale descendante** après le moulinet | Traînée circulaire puis diagonale |
| 3 | 0,50 s | 0,18 s et 0,36 s | Poignet et avant-bras dessinent un huit devant le corps | **Moulinet en huit** devant soi (deux contacts) | Deux arcs entrelacés |
| 4 (finisher) | 0,70 s | 0,40 s | Le personnage pivote sur place, bras tendu | **Grand moulinet horizontal à 360 degrés** autour du corps | Anneau de traînée, **zone circulaire** autour du personnage |

### 16.8 Arcs : « Décoche continue » (4 tirs)

Garde : arc main gauche, bras à moitié tendu, buste de profil par rapport à la cible.

Chaque tir enchaîne, très vite : la main droite prend une flèche au carquois au-dessus de l'épaule, l'**encoche**, **bande la corde jusqu'à la joue** (ancrage près de la tête, arc à hauteur des yeux), **relâche**, et la main droite part vers l'arrière (accompagnement). La corde est animée avec la main.

| Tir | Durée | Lâcher | Corps | Particularité | VFX |
|---|---|---|---|---|---|
| 1 | 0,40 s | 0,26 s | Mouvement complet décrit ci-dessus | Flèche simple ciblée | Fine traînée de flèche, vibration de corde |
| 2 | 0,36 s | 0,23 s | Posture déjà en place, enchaînement plus court | Flèche simple ciblée | Idem |
| 3 | 0,36 s | 0,23 s | Petit pas latéral pendant l'encoche | Flèche simple ciblée | Idem |
| 4 (finisher) | 0,70 s | 0,52 s | Genou fléchi, corde bandée au maximum et **tenue 0,2 s**, recul d'un pas au lâcher | **Tir chargé** perforant | Lueur de charge sur la pointe, traînée épaisse, onde au lâcher |

### 16.9 Arbalètes : « Tir de suppression » (4 tirs)

Garde : arbalète épaulée à deux mains, joue contre la crosse, buste de face.

| Tir | Durée | Lâcher | Corps | Particularité | VFX |
|---|---|---|---|---|---|
| 1 | 0,34 s | 0,10 s | Recul de l'arme et des épaules, retour en visée | Carreau ciblé | Traînée de carreau, petite fumée |
| 2 | 0,34 s | 0,10 s | Idem, léger déplacement du poids | Carreau ciblé | Idem |
| 3 | 0,50 s | 0,10 s | Tir puis **rechargement visible** : la main droite arme la corde ou tire le levier (de 0,15 à 0,45 s) | Carreau ciblé | Idem, déclic mécanique (son) |
| 4 (finisher) | 0,75 s | 0,45 s | Mise **genou à terre**, visée stable, puis recul fort qui fait glisser le personnage en arrière | **Carreau lourd** qui repousse la cible | Onde au départ, traînée épaisse, impact puissant |

### 16.10 Bâtons (feu, givre, lumière, damnés) : même corps, effets différents

Les quatre catégories de bâtons partagent **exactement la même animation de corps**. Seuls changent les projectiles, l'effet de zone et la palette. Combo de 4 attaques : **les 3 premières sont ciblées** sur un ennemi (cible verrouillée ou direction visée), **la 4e est une attaque de zone** placée sur la cible ou le point visé (portée maximale en données, validée par le serveur).

Animation de corps commune :

| Attaque | Durée | Lancement | Corps | Bâton |
|---|---|---|---|---|
| 1 | 0,42 s | 0,18 s | Poussée vers l'avant, main gauche paume ouverte qui suit, petit pas | Bâton tenu main droite, **pointe projetée vers la cible** |
| 2 | 0,42 s | 0,18 s | Mouvement en miroir, rotation du buste | **Balayage de gauche à droite**, la pointe finit vers la cible |
| 3 | 0,44 s | 0,20 s | Le bâton tourne dans la main (moulinet), buste qui se redresse | **Moulinet** puis pointe vers la cible |
| 4 (zone) | 0,85 s | 0,50 s | Bâton levé à deux mains au-dessus de la tête, **canalisation de 0,3 s**, puis le talon du bâton **frappe le sol** | Cercle magique qui apparaît au sol sous la zone ciblée pendant la canalisation |

Effets par élément :

| Catégorie | Attaques 1 à 3 (ciblées) | Attaque 4 (zone) | Palette de base |
|---|---|---|---|
| Bâtons de feu | **Boules de feu** légèrement à tête chercheuse, traînée de flammes et braises, petite explosion à l'impact | **Pilier de feu** qui jaillit du sol sous la cible, braises qui montent | Orange, rouge, jaune |
| Bâtons de givre | **Éclats de glace** en forme de javelot, cristaux qui se brisent à l'impact | **Anneau de pics de glace** qui sortent du sol, givre au sol qui persiste environ 2 s | Bleu pâle, blanc, cyan |
| Bâtons de lumière | **Rayons de lumière** rapides, presque instantanés, éclair doré à l'impact | **Colonne de lumière** qui tombe du ciel, anneau lumineux au sol | Doré, blanc |
| Bâtons damnés | **Projectiles d'ombre** à trajectoire ondulante, fumée sombre | **Cercle maudit** qui s'ouvre au sol, volutes d'ombre qui en jaillissent puis se referment | Violet, noir, vert pâle |

Les effets de gameplay éventuels (brûlure, ralentissement, aveuglement, drain) ne sont pas décidés ici : ils viennent du module d'équilibrage et passent par `questions_ouvertes.md`.

### 16.11 Récapitulatif

| Catégorie | Coups | Rythme | Finisher |
|---|---|---|---|
| Dagues | 5 | Très rapide | Bond et croix en X |
| Épées | 4 | Rapide | Tour complet à 360 degrés |
| Lances | 4 | Moyen | Estoc perforant en ligne |
| Fléaux | 4 | Moyen | Moulinet à 360 degrés, zone autour |
| Haches | 3 | Lent | Abattage vertical, fissure |
| Masses | 3 | Très lent | Fracas au sol, zone |
| Arcs | 4 | Rapide | Tir chargé perforant |
| Arbalètes | 4 | Rapide puis rechargement | Carreau lourd genou à terre |
| Bâtons (×4) | 4 | Moyen | Attaque de zone élémentaire |
