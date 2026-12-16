# Combat, animations et VFX — plan d'implémentation

**Objectif :** refaire et compléter le combat à la main selon `docs/animations/systeme_animations_combat.md` : 12 movesets, capacités, ultimes composés, profils des 324 armes, serveur autoritaire, VFX.

**Architecture :** données pures dans `src/shared/data/combat/` et logique pure dans `src/shared/logic/combat/` (testées avec Lune) ; `CombatActionService` côté serveur ; lecteur d'animations et VFX côté client (`src/client/controllers/combat/`). Synchronisation Studio par Rojo (`sync.project.json`).

**Spec :** `docs/animations/systeme_animations_combat.md`. Sauvegarde de l'état initial : `backups/2026-12-13_avant_refonte_combat/`.

## Contraintes globales

- Serveur autoritaire : le client envoie une intention ; le serveur valide cadence, arme et état, calcule les hitbox aux temps des données et applique les dégâts (§8.1).
- Données découplées du code, aucun nombre magique : dégâts, portées, recharges dans les modules d'équilibrage (§7.2).
- Luau `--!strict`, `selene` sans erreur, tests Lune (`lune run tools/lune/run_tests`).
- Personnage R15 à articulations `AnimationConstraint` : poses écrites dans `Transform` en `PreSimulation`.
- Aucun asset publié sur le compte sans accord : le mouvement est joué depuis les données ; le générateur de `KeyframeSequence` prépare la publication (§6.4).
- Multiplicateur de vitesse d'arme dans [0,9 ; 1,1], échelle de VFX bornée (§5.2).
- DPS moyen conservé : un combo complet inflige la même chose que les coups simples actuels sur la même durée.

## Écarts assumés par rapport au document

- Les poses sont des tableaux `{x, y, z}` (degrés) et non des `Vector3`, pour être testables hors Studio.
- Tests Lune (lanceur `testez_lite`) au lieu de TestEZ dans Studio.
- `assetId` reste vide tant que les séquences ne sont pas publiées ; le test vérifie qu'une `AnimDef` a soit un `assetId`, soit des poses jouables.

## Structure

| Fichier | Rôle |
|---|---|
| `shared/logic/combat/Vec.lua` | Vecteurs, rotations YXZ, cinématique directe (pure) |
| `shared/data/combat/Rig.lua` | Articulations R15 relevées en jeu, longueurs d'arme par catégorie |
| `shared/logic/combat/AnimDef.lua` | Types, construction, validation, échantillonnage, miroir |
| `shared/data/combat/moves/<cat>.lua` | Garde, combo §16, capacités, parade |
| `shared/data/combat/Shared.lua` | Esquives, réactions aux coups, dégainer, marche, course |
| `shared/data/combat/Categories.lua` | Registre des 12 catégories et de leurs movesets |
| `shared/data/combat/Balance.lua` | Poids des coups, recharges, multiplicateurs, hitbox |
| `shared/logic/combat/Hitbox.lua` | Boîte, sphère, cône, ligne |
| `shared/logic/combat/ComboMachine.lua` | État du combo, fenêtre d'annulation, retour en garde |
| `shared/data/combat/Bricks.lua` + `shared/logic/combat/Ultimate.lua` | Briques et ultimes composés |
| `shared/logic/combat/Profiles.lua` + `data/combat/Palettes.lua` | Profil visuel des 324 armes |
| `shared/data/combat/Feel.lua` | Hitstop, secousses, budgets par qualité |
| `server/services/CombatActionService.lua` | Intentions, validation, coups, diffusion |
| `server/tools/SequenceGenerator.lua` | `KeyframeSequence` depuis les `AnimDef` |
| `client/controllers/combat/AnimPlayer.lua` | Joue les `AnimDef` sur tous les personnages |
| `client/controllers/combat/CombatController.lua` | Entrées, prédiction, combo |
| `client/controllers/combat/fx/*` | Arcs, impacts, débris, projectiles, zones, secousse, réserve |
| `client/ui/CombatHud.lua` | Capacités, ultime, esquive, combo, mobile |
| `tests/Combat*.spec.lua` | Règles du document, chorégraphie, serveur pur |

## Tâches

### 1. Cinématique et AnimDef (pur)
- Produit : `Vec.fk(rig, pose) -> {[part]: {p, r}}`, `Vec.tip(rig, pose, length) -> p` ; `AnimDef.sample(anim, t) -> pose`, `AnimDef.validate(anim) -> {errors}`, `AnimDef.mirror(anim)`.
- Tests : bras levé à 90° amène la main devant et à hauteur d'épaule ; échantillonnage aux poses clés exact ; miroir symétrique ; marqueurs hors durée refusés.

### 2. Movesets des 12 catégories (données)
- Chaque fichier : `idle`, `walk`, `run`, `draw`, `combo` (nombre de coups, durées et impacts du §16), `skill1`, `skill2`, `guard`.
- Tests : durées et temps d'impact égaux au §16 ; trajectoire de la lame (cinématique) conforme (diagonales, sens alternés, 360°) ; fin du coup N = début du coup N+1 ; anticipation avant frappe ; phase rapide courte.

### 3. Équilibrage, hitbox, machine à combo (pur)
- Produit : `Balance.stepMultiplier(cat, i)`, `Hitbox.test(shape, origin, facing, point, radius) -> boolean`, `ComboMachine.new(steps, resetAfter)` avec `:press(now) -> stepIndex?`.
- Tests : DPS du combo = DPS actuel ; cône, ligne, sphère ; enchaînement dans la fenêtre, retour au coup 1 après 0,8 s.

### 4. Profils d'armes et ultimes (pur)
- Produit : `Profiles.of(weapon) -> Profile`, `Ultimate.of(weapon) -> UltimateDef`, `Ultimate.validate(def, category)`.
- Tests : 324 profils complets, bornes, ultimes valides et distincts, briques existantes.

### 5. Serveur
- `CombatActionService.start()` : remote `CombatIntent`, événement `CombatEvent` ; coups programmés aux temps des données ; garde/parade, esquive invincible, recharges. `WorldService` et `GreyboxService` n'enregistrent plus `Attack`.
- Tests : `RemoteGuard` valide la nouvelle définition ; la logique de cadence est pure et testée.

### 6. Client
- `AnimPlayer` (couches garde/action, hitstop, miroir), `CombatController` (entrées PC, manette, tactile), `fx/*` en réserve d'objets avec 3 niveaux de qualité, `CombatHud`.
- Remplace `WeaponSwing`, `VfxPose`, l'ancien `CombatController`.

### 7. Vérification en Play et captures
- Poses clés capturées en Edit sur un mannequin ; combo, capacités et ultime joués en Play avec mesures ; budgets mesurés.

### 8. Documentation
- `docs/animations/{references,bibliotheque_briques,vfx}.md`, `fiches_poses/`, journal, questions ouvertes, `save_place`.

## Points de vigilance

1. Le joueur spamme le clic : les coups refusés par la cadence ne doivent jamais faire de dégâts ni bloquer le combo.
2. Mort, changement d'arme ou ouverture d'une page pendant un coup : aucune pose ni effet ne doit rester collé.
3. Latence : l'animation locale part tout de suite ; le serveur accepte une tolérance de 0,1 s sur la fenêtre.
4. Personnages lointains ou trop d'effets : le budget coupe les VFX, pas le gameplay.
5. Arme sans moveset ou catégorie inconnue : repli sur les épées, jamais d'erreur.
