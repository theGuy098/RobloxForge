# Fiche lot 09 : combat (tests)

Lecteur : lecteur-09. Date : 29 décembre 2026. Périmètre : les 7 fichiers du lot 09 de `docs/analyse/REGISTRE.csv` (lignes « 09 combat »), tous des tests `tests/*.spec.lua`. Lot 09 ne contient aucune source : les sources combat sont dans les lots 04 à 08. Chaque test a été lu **en entier** (plus que `lecture = structure`). Aucun test lancé, aucune commande. Les sources citées ont été vérifiées seulement par `Grep` (présence d'un `require`), pas lues en entier.

## 1. Une ligne par fichier

| Fichier | Ce qu'il prouve | Module testé | Appelé en jeu par | État |
|---|---|---|---|---|
| `tests/StatusEffects.spec.lua` | Statuts : application, refus (inconnu, invalide, raté, boss), résistances plafonnées à 75 %, empilement (`stack`, `refresh`, `ignore`), étourdissements successifs (100/50/25 %, immunité 8 s), ticks, modificateurs, nettoyage, déterminisme | `src/shared/logic/StatusEffects.lua`, `src/shared/data/StatusData.lua` | **personne** : aucun `require` dans `src/` (grep `StatusEffects\|StatusData` : seulement `docs/`) | DORMANT, testé mais non branché |
| `tests/TrainingDummy.spec.lua` | Mannequin : coups, records, DPS 5 s / 15 s, réinitialisation après 8 s, barre de vie, rapport texte | `src/shared/logic/TrainingDummy.lua` | `src/server/services/TrainingDummyService.lua:15` | DORMANT : drapeau `training = false` (`src/shared/data/ServerConfig.lua:93`) |
| `tests/TrainingFlow.spec.lua` | Mode spectateur (`canSpectate`, `endReason`), relevé envoyé au client (`statsPayload`, `readPayload`), cadence (`shouldPush`), pose du mannequin (`dummyPosition`) | `src/shared/logic/TrainingFlow.lua` | `SpectateService.lua:12, 66, 98` ; `TrainingController.lua:10, 33` | DORMANT : même drapeau `training` |
| `tests/Vfx.spec.lua` | Chaque arme, armure, compétence, coup de monstre et boss a un effet valide (`Vfx.validate`), chaque compétence a une mise en scène différente, durée courte (0,8 s, ultime 1,5 s) | `src/shared/logic/Vfx.lua` (`validate`) + données `WeaponVfx`, `ArmorVfx`, `SkillVfx`, `MonsterVfx` | `Vfx.lua` : **aucun `require` trouvé dans `src/`** (grep `require(.*\.Vfx\)`). Les données sont lues par `VfxMotifs`, `VfxPlayer` (non vérifié ici) | Testé ; module de validation sans appelant en jeu |
| `tests/VfxRules.spec.lua` | Budget de particules (mobile réduit), durées, clés (`attack_<cat>`, `aura_<cat>_<rareté>`), choix de l'arme montrée, plafond de particules, signature couleur par catégorie, contraste des télégraphes (3:1) | `src/shared/logic/VfxRules.lua` | `VfxController.lua:15`, `VfxPlayer.lua:13`, `VfxPool.lua:11`, `VfxIndicator.lua:8`, `FinisherPlayer.lua:14`, `BossTelegraphController.lua:11`, `combat/CombatFx.lua:17` | EN LIGNE (client) |
| `tests/VfxTexture.spec.lua` | 31 textures : repli moteur, usage, identifiants `rbxassetid://` bien formés, planches 4×4 (feu, fumée seuls), rendu identique quand aucun identifiant n'est rempli | `src/shared/logic/VfxTexture.lua` + `src/shared/data/VfxTextures.lua` | `VfxPlayer.lua:14`, `FinisherEffects.lua:11`, `LightShaftsController.lua:38`, `combat/CombatFx.lua:18`, `combat/FxKit.lua:15` | EN LIGNE (client) |
| `tests/VfxZone.spec.lua` | Zone au sol : cône, ligne, cercle, contour, remplissage, bord ; nombre de pièces ≤ 40 (qualité basse) et ≤ 90 (normale) | `src/shared/logic/VfxZone.lua` | `VfxController.lua:16`, `VfxIndicator.lua:9`, `VfxMotifs.lua:8`, `MonsterService.lua:30` (serveur) | EN LIGNE |

## 2. Comment ça marche ensemble
- **Effets visuels (EN LIGNE)** : les données (`SkillVfx`, `WeaponVfx`, `VfxTextures`) passent par `VfxRules` (durées, plafonds, signature de couleur) et `VfxTexture` (identifiant ou repli) puis sont joués par `VfxPlayer`, `VfxMotifs`, `VfxController`, `combat/CombatFx`. Les zones au sol (`VfxZone`) servent aux indicateurs (`VfxIndicator`) et au serveur (`MonsterService`).
- **Mannequin et spectateur (DORMANT)** : `TrainingDummyService` ← `TrainingDummy` (calcul), `SpectateService` ← `TrainingFlow` (règles), `TrainingController` lit `TrainingFlow.readPayload`. Tout est coupé par `training = false`.
- **Statuts (DORMANT)** : `StatusEffects` + `StatusData` ne sont appelés nulle part dans le dépôt hors tests. Le système de combat n'applique aucun statut (à confirmer avec les lots 04 à 08).

## 3. État (un mot)
- `StatusEffects`, `StatusData` : **DORMANT** (écrit et testé, aucun appelant trouvé).
- `TrainingDummy`, `TrainingFlow` : **DORMANT** (flag `training` éteint, absent de tout profil trouvé par grep).
- `Vfx` (validation) : **DORMANT** côté jeu (aucun `require` trouvé ; sert aux tests).
- `VfxRules`, `VfxTexture`, `VfxZone` : **EN LIGNE**.

## 4. Pour brancher
- Statuts : il faut un appelant serveur (`CombatService` ou `CombatActionService`, lots 04 à 08, non vérifiés ici) et un champ de sortie vers le client. Aucun n'existe.
- Mannequin : drapeau `training` (`ServerConfig.lua:93`) à passer à `true` et à ajouter à un profil ; remotes dans `src/shared/data/remotes/Training.lua` (présent, non lu). Aucun objet de place requis (le mannequin est posé par `dummyPosition`).
- Textures : `VfxTextures.lua` a 31 entrées, toutes à `id = ""` au dépôt (confirmé par le test `laisse l'état livré`, `VfxTexture.spec.lua:200-206` ; valeurs non lues). Rien n'est envoyé tant que les identifiants ne sont pas remplis.

## 5. Pièges et bugs vus (tests)
1. **Tests qui passent sans rien vérifier hors Lune** : `VfxRules.spec.lua:126-130` (`readSkinAnimation` renvoie `nil` si `game ~= nil`), puis `if SKIN_ANIMATION == nil then return end` (`:153`, `:168`). Dans Studio, les deux tests de signature de couleur réussissent sans rien comparer.
2. **Même piège** : `VfxTexture.spec.lua:76-78` (`if fs == nil then return end`) et `:155-157` (`if source == nil then return end`). Dans Studio, la correspondance fichiers/données et la couverture de `FxParticles` ne sont pas testées.
3. **Lecture de fichier depuis les tests** : `VfxRules.spec.lua:132` et `VfxTexture.spec.lua:48-52` lisent `tools/gen_weapon_skins.py` et `src/client/controllers/combat/FxParticles.lua` par chemin relatif. Ça ne marche que si le lanceur Lune est lancé à la racine.
4. **Accès sans garde** : `Vfx.spec.lua:100`, `:159`, `:164` indexent `SkillVfx[...]` et `MonsterVfx[...]` sans vérifier l'entrée. Une donnée manquante fait une erreur, pas un échec propre (acceptable, mais le message sera peu clair).
5. **Compte en dur** : `VfxTexture.spec.lua:9` `COUNT = 31` ; `Vfx.spec.lua:88` `> 100`. À mettre à jour à chaque ajout de texture ou de compétence.
6. **Test lié à l'état des données** : `VfxTexture.spec.lua:200-206` accepte l'état vide ou valide. Il ne dit pas si les identifiants remplis sont réels (`rbxassetid` existants) : ce n'est pas testable hors Roblox.
7. **Doublon de constante** : `VfxZone.spec.lua:90-91` et `VfxRules.spec.lua:103-111` fixent les mêmes plafonds de particules (40/90 et 100/150/280/400) : un seul changement de `VfxRules.particleCap` casse deux tests, ce qui est voulu, mais les deux listes peuvent diverger sans alerte.

## 6. Écarts avec le plan et avec `GUIDE_INTERFACES_ET_JEU.md`
- Non vérifiés : `PLAN_DIRECTEUR.md` et `GUIDE_INTERFACES_ET_JEU.md` n'ont pas été lus dans ce lot. Les tests de `StatusEffects` supposent un système de statuts complet (brûlure, gel, poison, étourdissement, immunité) : à comparer avec le plan.
- Mannequin et spectateur : le drapeau est éteint et le système est dormant ; à décider avec le créateur (pas de changement fait ici).

## 7. Non lu ou non vérifié
- Lu en entier : les 7 tests du lot 09.
- Cité seulement, non lu : `tests/support/Loader.lua` (hors lot), `src/shared/data/StatusData.lua`, `src/shared/logic/StatusEffects.lua`, `src/shared/logic/TrainingDummy.lua`, `src/shared/logic/TrainingFlow.lua`, `src/shared/logic/Vfx.lua`, `src/shared/logic/VfxRules.lua`, `src/shared/logic/VfxTexture.lua`, `src/shared/logic/VfxZone.lua`, `src/shared/data/*Vfx*.lua`, `src/shared/data/combat/Themes.lua`, `src/server/services/TrainingDummyService.lua`, `SpectateService.lua`, `src/shared/data/ServerConfig.lua` (seule la ligne 93 vue par grep).
- Preuves par grep seulement : « aucun appelant » pour `StatusEffects`, `StatusData` et `Vfx.lua`. Un appelant dynamique (chaîne construite) n'est pas exclu.
- Aucun test lancé : les résultats (passe ou échoue) sont des suppositions.
