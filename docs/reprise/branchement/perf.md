# Branchement `perf` : fluidité du profil `tranche`

Pas de drapeau, rien à brancher : même affichage, moins de travail. Rien n'a été mesuré (ni Studio ni téléphone).

## Avant et après (7 corrections)
| Fichier | Avant | Après |
|---|---|---|
| `NightLightsController` | toutes les pièces (600 au plus) relues 4 fois/s, même en plein jour | seulement pendant les fondus ou quand une pièce arrive (`NightLights.steady`, testé) |
| `BarresVivantesController` | à chaque image et par ruban : courbe recalculée, couleur relue (tableau neuf) | écrits seulement quand ils changent |
| `NpcMarcheController` | 2 chaînes assemblées par image et par PNJ (dont tout le texte de la ronde) | comparaison des valeurs |
| `StatusBar` | 3 à 5 textes recomposés à chaque image, vie cachée comprise | au changement de valeur ou de langue ; cachée = rien |
| `BossBar` | titre du boss recomposé à chaque image | au changement |
| `MonsterVisuals` | caméra et lot préparés même sans monstre | sortie immédiate |
| `ItemIcon` (armure) | 15 os invisibles gardés dans chaque aperçu 3D | retirés après la pose de la pièce |

Déjà réglés avant moi : recherche du boss à 4 Hz, dossier des modèles relu à la demande, effets non coupés à 2,5 s (`debrisLife`), lumières étalées.

## Boucles de `tranche` (ce qu'elles parcourent)
- Chaque image, liste courte : `MonsterVisuals` (monstres ; recherche 2/s), `BarresVivantes` (fiches ; passe 5/s), `NpcMarche` (PNJ proches ; dossier `Npcs` relu périodiquement), `VfxPool`, `VfxPlayer`, `AnimPlayer` (acteurs), `MapAnim` (décors choisis), `LightShafts`, `AmbientParticles` (source choisie 2/s).
- Chaque image, rien à parcourir : `BossBar`, `StatusBar`, `HudFade`, `CombatHud`, `SkillBar`, `ArmorSkillBar`, `GuideHud`, `Minimap`, `CombatController`, `CombatFx`, `TouchController`, `Movement`, `MouseLock`, `RetoursCombat` (6 vols au plus), `InterfaceGestures`, `Emote`, `PlayerMoments`, `QuestController`, `NightLights`.
- Cadencées : `Verrouillage`, `Atmosphere`, `NpcDetail` (0,5 s), `VfxController` (auras), `Sfx` (0,1 s), `AudioBalade`, `Footstep`, `Eau`, `Recolte`, `MarqueBras`, `ZoneTitle` (1 s), `TutorialHint`, `DialoguePanel`, `Forge` (écran ouvert).
- Serveur : aucun envoi répété sans changement trouvé (groupe : sur signature ; pêche : en combat seulement ; attributs identiques non répliqués). Lu : `PartyService`, `PecheService`, `RepasService`, `LoadoutService`, `GestureService`, `StoryService`, `QuestService`, `DeathService`.

## Hors territoire, à corriger si la mesure le demande
- `SfxController.lua:389-412` : `watchSheath` et `watchBeast` ajoutent une connexion à `connections` à chaque réapparition et chaque monstre, jamais retirée de la liste (la liste grossit). La garder par instance et la retirer sur `Destroying`.
- `SkillBar.lua:325` : `Strings.get("skill_energy")` et textes de recharge à chaque image ; écrire au changement, comme `StatusBar`.
- `GuideHud.lua:241-258` : meilleur passeur et texte recalculés à chaque image ; 5 fois/s suffisent.
- `InventoryPage.lua:110-128`, `WeaponPreview.lua:105` : un `ViewportFrame` et un clone par icône, toute la liste d'un coup, refaite à chaque `PageManager.refresh`. Mesurer avant de créer seulement les icônes visibles.

## Tests
`lune run tools/lune/run_tests --seulement NightLights`, `NightLightsController`, `BarresVivantes`.

## À regarder dans Studio
Fenêtres qui s'allument une à une au couchant et s'éteignent à l'aube, pièces arrivées en plein jour ; arcs de vie (dégâts, phase brisée, couleur) ; rondes des PNJ ; argent et niveau après un gain, puis en anglais ; icônes d'armure dans le sac (la pièce doit rester entière).

## À mesurer sur le téléphone (MicroProfiler, images/s, mémoire)
1. Val d'Aube de jour, immobile, puis au couchant. 2. Huit monstres et le boss à l'écran. 3. Place du village (43 habitants). 4. Sac plein : temps d'ouverture et mémoire, avant et après dix ouvertures. 5. Vingt minutes avec morts et changements de zone : la mémoire ne doit pas monter sans fin.
