# Territoires des agents (mis à jour le 26 décembre 2026, 20 h 10)

Le créateur a demandé beaucoup d'agents en même temps, **sans qu'ils se marchent dessus**. Ce tableau commande. Un fichier n'a qu'un seul propriétaire.

## Règles communes à tous
1. **Tu ne modifies que ton territoire.** Tout le reste se lit seulement. Besoin d'un changement ailleurs : écris-le, avec les lignes exactes, dans `.claude/branchement/<ton_nom>.md`.
2. **Fichiers de branchement, réservés à l'agent `demarrage`** : `src/server/init.server.lua`, `src/client/init.client.lua`, `src/shared/data/ServerConfig.lua`, `RemoteDefinitionsExtra.lua`, `StringsExtra.lua`, `Strings.lua`, `StringsEn.lua`, `tests/FeatureFlags.spec.lua`, `tests/WiringStatic*`, `DataSchema.lua`, `DataHealth.lua`, `GameEvents.lua`, `GameEventMap.lua`.
3. **Nouveau domaine = nouveaux fichiers** : `src/server/services/<Nom>Service.lua`, `src/shared/logic/<Nom>.lua`, `src/shared/data/<Nom>Data.lua`, `src/shared/data/remotes/<Nom>.lua`, `src/shared/data/textes/<Nom>.lua` (français et anglais ensemble), `src/client/controllers/<Nom>Controller.lua`, `tests/<Nom>.spec.lua`. Tout part derrière un drapeau éteint.
4. **Champ de sauvegarde nouveau** : d'abord un champ déjà prévu par le profil version 11 (`docs/profil_joueur.md`). Sinon, demande dans ton fichier de branchement, sans toucher au schéma.
5. **L'interface appartient à `interface_mobile`** (`src/client/ui`, `HudLayout`, `TouchLayout`, `HudVisibility`). Un nouvel écran est un nouveau fichier, fait avec `Theme` et `Palette`, qui déclare sa place dans ton fichier de branchement ; aucun élément permanent à l'écran.
6. **Studio** : un seul à la fois, sous verrou, 5 min au plus. Seuls les agents marqués « Studio » y ont droit. Essais dans `ServerStorage._Test_<nom>` à la fin.
7. **Blender** : `bash tools/verrou_blender.sh`, deux places pour tous.
8. **Coordonnées** : Val d'Aube réel, village (−250, 7150), sol vers y = 73, Colosse (−100, 7450), rivière au sud (−490, 6702). Relief exact : `CarteRelief`. Ne te sers pas de l'ancien monde local de 3 072 studs.
9. **Coupure possible à tout moment** (limite de la semaine, remise à zéro samedi 26 à 20 h) : fichiers valides après chaque étape, une ligne de journal par étape dans `.claude/agents_journal/<ton_nom>.md` avec la prochaine action exacte. Finis une chose avant d'en commencer une autre.
10. Tests Lune ciblés seulement (jamais la suite complète), stylua, selene, `bash tools/types_fichiers.sh <fichiers>`. Aucun git, Rojo, Play, enregistrement, publication, sous-agent, suppression de ce qui n'est pas à toi.
11. Secret d'auteur (plan §3) : rien côté client ou `shared` ne dévoile la suite. Aucune récompense décidée par le client.
12. Rapport final : 12 lignes au plus, ce qui est prouvé et ce qui ne l'est pas.

## Qui possède quoi
| Agent | Étape | Territoire | Studio |
|---|---|---|---|
| `interface_mobile` | 1.11 | `src/client/ui`, `HudLayout`, `TouchLayout`, `HudVisibility`, `textes/Interfaces`, `tools/interface` | oui |
| `vegetation` | 1.13 | herbe, arbres, vent : `Wind`, `VentVegetation`, `PlanVegetation`, `ArbresLod*`, `VegetationController`, `art/blender/vegetation`, `planter_zone` | oui |
| `sols` | 1.14 | matières du terrain : `CarteSols`, `TerrainStyle`, `art/blender/sols`, `tools/studio/*sols*` | oui |
| `pose` | 2.2 à 2.6 | import et pose : `ModelesCarte`, `tools/carte/importer_modeles.py`, `plan_village.py`, `poser_modele.luau`, `verifier_collisions.luau`, `Workspace.Carte.ValDAube` (sauf arbres) | oui |
| `eau` | 1.7 | `tools/eau`, `art/eau`, `EauData`, `EauController`, réglages d'eau du terrain | oui |
| `lumiere_monde` | 1.7 | `Lighting*`, `DayNight`, `ForestGlows*`, `LightShafts*`, `NightLights*`, `AtmosphereController` | oui |
| `terrain_monde` | 1.5 | `simulations/carte`, `tools/carte/tracer_routes.py`, `exporter_grille.py`, `TerrainContinent*`, `HorizonController` | oui, hors du Val d'Aube |
| `donjons` | 2.16 | `Dungeon*`, `data/donjons`, `server/donjons`, `textes/Donjon`, `remotes/Donjon` | non |
| `demarrage` | 1.2 à 1.4 | fichiers de branchement (règle 2), `docs/refonte/TRI_CODE.md`, `tools/studio/envoyer_code*` | lecture seule |
| `habitants` | 2.8 | `Npc*` (services, données, logique `npc/`), `textes/Habitants` | non |
| `monstres_val` | 2.9 | `MonsterService`, `MonsterAI*`, `Spawning`, `ReperesMonstres*`, `textes/Monstres` | non |
| `recolte` | 2.10 | `GatherService`, `Gather*`, `Peche*`, `Faune*`, `WildlifeData`, `textes/Recolte` | non |
| `forge` | 2.11 | `ForgeService`, `Forge*`, `Smithing`, `Gesture*`, `textes/Forge`, animations de forge | non |
| `cuisine` | 2.12 | `Cooking*`, `Cuisine*`, `RepasService`, `textes/Cuisine` | non |
| `ouverture` | 2.13, 2.14 | `Cinematic*`, `Ouverture*`, `CielFendu*`, `IntroScript`, `textes/Ouverture` | non |
| `prologue` | 2.17 | `StoryService`, `Story*`, `data/histoire`, `server/histoire`, `QuestService`, `Quest*`, `textes/Histoire` | non |
| `crime` | 4.3 | `PvpService`, `CrimeService`, `PrisonService`, `Pvp`, `Crime`, `Prison`, `Bounty`, `CombatLogout`, `DeathService`, `CombatService` | non |
| `sons` | 2.18 | `Audio*`, `Music*`, `Sfx*`, `Footstep*`, `art/audio` | non |

| `guilde` | 3.3 | `GuildeService` (nouveau), `Contrats*`, `Rangs*`, `textes/Guilde` ; `Guild.lua` | non |
| `reputation` | 3.4 | `Reputation*`, `Factions*`, `Amitie*`, `textes/Reputation` | non |
| `marche` | 3.5 | `MarketService`, `Market*`, `Auction`, `Storage`, `Coffres*`, `Passeurs*`, `textes/Marche` | non |

## Précisions du 26 décembre
- **Identifiant de Studio changé** : toujours le relire avec `list_roblox_studios`.
- **Ne jamais relancer** `40_zone_terrain.luau`, `planter_zone.luau`, `installer_arbres.luau` ni `TerrainService.start` au Val d'Aube : ils effaceraient les sols, l'assise du village ou les nouveaux arbres.
- `ServerStorage` : `_Test_pose` (outil de `pose`), `Sauvegarde_Sols`, `_Anciens_arbres`, `ArbresPetitesFeuilles`, `ModelesVillage`, `ArbresDeplaces` se gardent.
- `demarrage` est terminé : le **pilote** garde les fichiers de branchement. Ce qu'il a demandé à chacun : `.claude/branchement/demarrage.md`.
- Profils : `balade` (défaut) et `val_daube` dans `ServerConfig.profiles`. `tests/DemarrageEssai.spec.lua` lance les vrais init : relance-le après ton travail.
- Atelier (3D) reprend ce soir à 21 h : les maisons, lieux et monstres sont à elle.

## En réserve, à lancer dès qu'une place se libère
`groupe` (3.6) · `textes` (1.10, après `demarrage` et `interface_mobile`).
