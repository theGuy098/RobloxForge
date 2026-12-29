# Fiche lot 11 : monstres et boss

Lecteur : lecteur-11. Périmètre : les 31 fichiers du lot 11 de `docs/analyse/REGISTRE.csv` (lignes 248 à 278). Le motif demandé `^"?11"?,` ne trouve rien : la colonne lot vaut « 11 monstres et boss ». La liste a été prise avec `^11 monstres et boss,`.
Méthode : sources petites lues en entier ; grosses tables générées lues par `Grep` (structure) ; `apparences/*.lua` (8 sur 9) et `rigs_fiches_couleurs.lua` non lus au-delà de l'en-tête. Voir §7.

## 1. Une ligne par fichier

| Fichier | Ce qu'il fait | Appelé par | État |
|---|---|---|---|
| `src/shared/data/WildlifeData.lua` | Faune sauvage : 37 espèces `faune_*` (niveaux 10 à 25), générée par `tools/gen/gen_wildlife.py` (en-tête `:2-4`). | `catalogue_faune.lua:8`, `gestes_animaux.lua` (ids) | PRÊT (prepare val_daube, selon le registre) |
| `src/shared/data/monstres/apparence.lua` | Assemble les palettes des 9 régions (`apparences/*.lua`) en une table `id -> Apparence` (`:17-34`). | `src/shared/logic/monstres/Apparence.lua:6` (require, hors lot) | À CONFIRMER : le registre dit « charge par aucun profil », mais un module logique le requiert |
| `src/shared/data/monstres/apparences/*.lua` (9 régions) | Une palette par espèce : `dominante`, `secondaire`, `accent`, `roles` (`rgb`, `materiau`). 297 espèces (comptage `^\tid = {`). `rives.lua` lu sur 60 lignes ; les autres : structure seule. | `apparence.lua:17-27` | Donnée ; même usage que `apparence.lua` |
| `src/shared/data/monstres/camps_supplementaires.lua` | 7 camps supplémentaires du monde local (espèce, zone, niveau, nombre, rayon, distance), dont le boss `vieux_crabe_roi` niveau 30 (`:31-88`). Données seules. | `tools/monde_gen/20_camps_supplementaires.luau` et `tests/CampsSupplementaires.spec.lua` (existent) | PRÊT (prepare val_daube) ; dépend de WorldData côté serveur (non lu) |
| `src/shared/data/monstres/catalogue.lua` | Catalogue des monstres : table littérale générée (`:9-3574`), puis fusion de `catalogue_faune` (`:3576-3579`) et de `catalogue_rares` (`:3580-3583`). Générée par `tools/lune/generer_catalogue` (en-tête `:3`). | Consommateurs hors lot | PRÊT (prepare val_daube). La fusion écrase silencieusement une entrée de même id |
| `src/shared/data/monstres/catalogue_faune.lua` | Une `MonstreDef` par espèce de `WildlifeData.species` : morphotype (`Volant` si `flying` ou `silhouette == "volant"`), vitesses, `animParams`, `m1`, `charge`, `cone` (`:29-61`). `apparence = espece.id` (`:42`). | `catalogue.lua:3577` | PRÊT. Risque : `apparence` pointe sur `faune_*`, et ces ids n'existent dans aucun `apparences/*.lua` (grep : 0 occurrence) |
| `src/shared/data/monstres/catalogue_rares.lua` | Une `MonstreDef` par créature rare, à partir de `CreaturesRares.list` et de `RigsFiches[creature.id]` (`allure`, `style`, `morphotype`) (`:23-60`). | `catalogue.lua:3581` | PRÊT. Pas de garde : si un id manque dans `rigs_fiches.lua`, `rig.allure` lève une erreur (`:27-28`) |
| `src/shared/data/monstres/creatures_rares.lua` | 38 créatures rares (id, niveau, nombre, silhouette, couleur, taille, damageFactor) (`:49-94`). Constantes `REWARD_FACTOR = 2`, `HEALTH_FACTOR = 1.6`, `RESPAWN_SECONDS = 90`, `RADIUS = 26` (`:21-26`). Index `byKey` (`:102-105`). | `catalogue_rares.lua:6`, `ProgressionService.rewardKill` (commentaire `:5-6`) | PRÊT (prepare val_daube) |
| `src/shared/data/monstres/rigs_fiches.lua` | Rigs des 38 monstres des fiches : morphotype, articulations, `style`, `allure` (`:19-2153`, 38 entrées). Généré par `tools/monstres/gen_rigs_fiches.py`. | `catalogue_rares.lua:7` | PRÊT (prepare val_daube) |
| `src/shared/data/monstres/rigs_fiches_assets.lua` | Numéros d'asset (Model riggé) des 38 monstres des fiches (`:5-44`). Généré. Les 38 ids coïncident avec `creatures_rares.lua` (contrôle à l'œil). | non cherché | CHARGÉ PAR AUCUN PROFIL d'après le registre |
| `src/shared/data/monstres/rigs_fiches_attribution.lua` | Espèce du bestiaire -> créature rare qui l'habille à l'écran (`:10-45`, 36 lignes). Règle en commentaire (`:3-5`). `heron_de_sel` absent (`:6-7`). | commentaire de `creatures_rares.lua:4` | CHARGÉ PAR AUCUN PROFIL d'après le registre |
| `src/shared/data/monstres/rigs_fiches_couleurs.lua` | Couleurs par monstre et par rôle de pièce : `{ r, g, b, matériau, transparence }` (`:8-478`). Généré à partir de `art/export/rigs_fiches/couleurs.json`. Lu : en-tête seulement. | non cherché | CHARGÉ PAR AUCUN PROFIL d'après le registre |
| `src/shared/data/monstres/rigs.lua` | Rigs des quadrupèdes (85 entrées, `:17-8591`). Généré par `art/blender/monsters.py`. | non cherché | CHARGÉ PAR AUCUN PROFIL d'après le registre |
| `src/shared/data/monstres/squelettes.lua` | Squelette standard de 12 morphotypes (Quadrupede, Bipede, BipedeBestial, Hexapode, Octopode, Crustace, Serpentiforme, Amorphe, Volant, Flottant, Massif) : listes `{ nom, parent }` (`:34-95`). | non cherché (annoncé « §5.2 ») | CHARGÉ PAR AUCUN PROFIL d'après le registre |
| `src/shared/data/monstres/correctifs_couleurs.lua` | Palettes de correction de 9 créatures de pierre et du gabarit `loup_gris` (`:11-83`), plus une matière `Plastic` pour le loup (`:86-88`). Appliqué à la main par `tools/monstres/studio/corriger_couleurs.luau`. | script Studio manuel | Donnée seule, hors chargement |
| `src/shared/data/monstres/gestes_animaux.lua` | Gestes par espèce `faune_*` : `famille` (brouter, picorer), `fuite`, `envol`, `nage` (`:18-40`). Les 19 ids présents existent dans `WildlifeData.lua`. | `logic/monstres/Gestes.lua` (existe, non lu) | PRÊT (prepare val_daube) |
| `src/shared/data/monstres/performance.lua` | Réglages d'animation côté client : paliers de distance, `distanceCoupee = 200`, fondus, mort, galerie (`:5-48`). | `logic/monstres/Cadence.lua` (existe, non lu) | PRÊT (prepare val_daube) |
| `src/shared/data/monstres/remplacements.lua` | Table `modeles` : ancienne espèce -> nouveau modèle (`:9-232`, environ 220 paires, non comptées une à une). `ajouts` : 40 noms sans ancien équivalent (`:234-273`). `prets = {}` vide (`:274`). L'identifiant ne change pas. | non cherché ; doc citée `docs/monstres/remplacements.md` (existe, non lu) | CHARGÉ PAR AUCUN PROFIL. `prets` vide : aucune espèce n'est remplacée à l'écran aujourd'hui |
| `src/shared/data/monstres/styles/antique_couronne.lua` | Style par espèce : `m1`, `allure`, `cone`, `charge` (`:3-218`). Plusieurs espèces sans `cone` ni `charge` (ex. `scribe_mecanique` `:28`). Contient `statue_veilleuse` et `souvenir_du_premier_forgeron`, boss sans remplaçant (`:178-217`). | `logic/monstres/Styles.lua` (existe, non lu) | PRÊT (prepare val_daube) |
| `src/shared/data/monstres/styles/brume_noire.lua` | Même format (`:3-215`). Contient `mere_des_noyes`, boss à effets (`:194-214`). | idem | PRÊT |
| `src/shared/data/monstres/styles/cendres_vives.lua` | Même format (`:3-275`). Contient `cendrier_premier` et `wyrm_de_la_faille`, boss sans remplaçant (`:234-275`). | idem | PRÊT |
| `src/shared/data/monstres/styles/champs_de_sel.lua` | Même format (`:3-201`). Contient `heron_de_sel` (`:11-16`) et `loup_gris` (`:5-10`). | idem | PRÊT |
| `src/shared/data/monstres/styles/col_noir.lua` | Même format (`:3-239`). Contient `contremaitre_de_fer` et `matriarche_des_galeries`, sans remplaçant (`:199-238`). | idem | PRÊT |

Les fichiers `styles/*.lua` sont en `--!nocheck` (`:1`) : aucun contrôle de type sur ces tables.

## 2. Comment ça marche ensemble
1. La faune vient de `WildlifeData.lua`. `catalogue_faune.construire()` en fait des `MonstreDef` (`catalogue_faune.lua:35`). Les gestes viennent de `gestes_animaux.lua`, par id.
2. Les créatures rares viennent de `creatures_rares.lua`. Leur allure et leur style viennent de `rigs_fiches.lua`. `catalogue_rares.construire()` en fait des `MonstreDef` (`catalogue_rares.lua:23`).
3. `catalogue.lua` fusionne les trois sources (`:3576-3583`) et produit la table de référence.
4. L'apparence (couleurs) passe par `apparence.lua`, puis par `apparences/*.lua`. Les rigs passent par `rigs.lua` ou `rigs_fiches.lua`. Les couleurs de fiche passent par `rigs_fiches_couleurs.lua`.
5. Les remplacements (`remplacements.lua`) et l'attribution (`rigs_fiches_attribution.lua`) décident quelle apparence s'affiche. Les deux sont hors profil d'après le registre, mais leur usage réel n'a pas été suivi (hors lot).

## 3. État de chaque système
- Faune et créatures rares dans le catalogue : **PRÊT À BRANCHER** (`val_daube`).
- Remplacements des 199 espèces : **INCOMPLET**. `prets` est vide (`remplacements.lua:274`), donc aucun nouveau modèle n'est inscrit.
- Rigs des 38 fiches : **PRÊT** dans le code, mais `rigs_fiches_assets` et `rigs_fiches_attribution` sont **CHARGÉS PAR AUCUN PROFIL** d'après le registre.
- Attribution : **INCOMPLET**. 36 espèces pour 38 fiches. `baleine_harpe` (`rigs_fiches.lua:678`) et `loup_cristal_violet` (`rigs_fiches.lua:977`) ne sont attribuées à personne. Les deux ont pourtant des couleurs (`rigs_fiches_couleurs.lua:9, 283`).
- Styles : **PRÊT** pour les 5 régions de `styles/` lues. Les 4 autres régions (`couronne_blanche`, `sablerune`, `sylve_grise`, `rives`) n'ont pas été vérifiées dans ce lot.
- Palettes de correction (`correctifs_couleurs.lua`) : **DONNÉE SEULE**, à appliquer à la main dans Studio.

## 4. Pour brancher
- Aucun drapeau trouvé dans ce lot. Le chargement réel passe par `prepare (val_daube)` (registre), donc `val_daube` seulement.
- Objets attendus dans la place : modèles des 38 fiches (ids `Monstre_<id>__<Articulation>__<rôle>`, `rigs_fiches.lua:3-4`), via les numéros de `rigs_fiches_assets.lua`.
- Remotes ou textes : `monster_<id>` pour chaque nom (`creatures_rares.lua:98-100`). Présence dans `Strings` non vérifiée (hors lot).
- Champ de sauvegarde : aucun dans ce lot (les quêtes et butins lisent les ids d'espèce, cf. `remplacements.lua:2-3`).

## 5. Pièges et bugs vus
1. **`catalogue_faune` pointe vers des apparences absentes** : `catalogue_faune.lua:42` met `apparence = espece.id` (`faune_*`). Le grep de `faune_` dans `src/shared/data/monstres/` ne trouve que `gestes_animaux.lua` (20 occurrences). Aucun `apparences/*.lua` ne contient `faune_*`. Pour la faune, l'apparence est donc sans doute vide ; à vérifier dans `logic/monstres/Apparence.lua` (hors lot).
2. **Deux fiches sans espèce** : `baleine_harpe` et `loup_cristal_violet` (`rigs_fiches_attribution.lua:10-45`). Attribution 36 / fiches 38 (`creatures_rares.lua:49-94`).
3. **Unités contradictoires** : `rigs.lua:6` dit « 1 unité = 1 stud », `rigs_fiches.lua:5` dit « 1 unité = 1 mètre du modèle ». Les deux donnent la même conversion `Vector3.new(-x, z, y)`. Un écart d'échelle est possible ; non prouvé.
4. **Référence morte** : `rigs_fiches.lua:7` cite `styles.lua`. Ce fichier n'existe pas : les données sont dans `styles/`, la logique dans `logic/monstres/Styles.lua`.
5. **Fusion silencieuse** : `catalogue.lua:3577-3583` écrase toute entrée de même id. Aucune alerte.
6. **Pas de garde** : `catalogue_rares.lua:26-28` lit `rig.allure` sans vérifier `rig`. Si un id de `creatures_rares` manque dans `rigs_fiches`, le chargement échoue.
7. **Doublons possibles** : `apparences/*.lua` (par espèce), `rigs_fiches_couleurs.lua` (par monstre) et `correctifs_couleurs.lua` (par gabarit) gèrent tous des couleurs. Pas de conflit prouvé, mais trois sources pour une même idée.
8. **Remplacements inertes** : `remplacements.lua:274` (`prets = {}`). Ce n'est pas un bug, c'est un état : 199 remplacements prévus, 0 actifs.

## 6. Écarts avec le plan et le guide
- Le seuil (`10_SEUIL_DE_QUALITE.md` §5) dit que les 127 nouveaux d'Atelier (`art/export/bestiaire`) ne se retouchent pas. Ce lot ne les touche pas, mais `catalogue.lua` est généré à partir de `Bestiary.lua`, hors lot : à vérifier.
- Le seuil dit 11 espèces sans remplaçant. `remplacements.lua` ne contient pas `cendrier_premier`, `wyrm_de_la_faille`, `statue_veilleuse`, `souvenir_du_premier_forgeron` : cohérent avec la liste (`:274`, `styles/`). Le reste de la liste (`araignee_de_bruine`, `cerf_spectre`, etc.) n'a pas été recoupé.
- Le plan dit que les 38 sont la référence. Les 38 existent (`rigs_fiches.lua`, 38 entrées). Leurs animations sont à refaire : hors lot.

## 7. Non lu ou non vérifié
- `apparences/` : `rives.lua` lu sur 60 lignes ; `brume_noire`, `champs_de_sel`, `cendres_vives`, `col_noir`, `couronne_blanche`, `sablerune`, `sylve_grise`, `antique_couronne` : structure seule (comptage).
- `catalogue.lua` (3585 lignes), `rigs.lua` (8593 lignes), `rigs_fiches.lua` (2155 lignes), `rigs_fiches_couleurs.lua` (480 lignes) : structure et en-têtes seulement. Non lus en entier.
- `WildlifeData.lua` : structure et ids seulement, pas en entier.
- Hors lot, cités seulement : `logic/monstres/Apparence.lua`, `Styles.lua`, `Gestes.lua`, `Cadence.lua`, `Bestiary.lua`, `ProgressionService.lua`, `docs/monstres/remplacements.md`.
- Aucun test lancé. Aucun script exécuté.
