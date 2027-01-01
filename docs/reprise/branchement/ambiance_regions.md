# Branchement `ambiance_regions`

**Drapeau** : `ambianceRegions`. Éteint : identique à avant (même boucles, même lumière).

**Lignes à ajouter (réservées au pilote)**
- `ServerConfig.lua`, `features`, après `sonsActions` : `ambianceRegions = false, -- ambiance sonore et lumière par région et par ville`
- `ServerConfig.lua`, profil `tranche`, après essai dans Studio : `"ambianceRegions",`
- `FeatureFlags.spec.lua` : déclarer `ambianceRegions` comme les autres drapeaux, si la liste l'exige.
- Rien dans `init.client.lua` : les trois contrôleurs déjà démarrés lisent le drapeau.

**Fichiers**
- Neufs : `src/shared/data/AmbianceRegionsData.lua`, `src/shared/logic/AmbianceRegions.lua`, `src/client/controllers/AmbianceRegionsSense.lua`, `tests/AmbianceRegions.spec.lua`, cette note.
- Modifiés : `SfxController.lua` (ambiance seulement, musique intacte), `AudioBaladeController.lua`, `AtmosphereController.lua`.

**Ce que ça fait** : 10 régions, Cruxmont et 14 villes ont leurs couches de jour et de nuit ; pluie, orage, neige, sable, cendres ; ville ; toit ; donjon (son et lumière par thème) ; combat (ambiance à 40 %, faune et ville tues, 8 s). Plafond : 3 couches sur téléphone, 5 sur PC (plus 3 ou 5 boucles d'`audioBalade` quand ses fichiers seront envoyés). Volume : « VolumeEffets » du joueur. Lumière : sur la nouvelle carte (`Workspace.Carte`), la région vient enfin de la position (avant, tout prenait celle du Val d'Aube faute d'attribut `RegionLumiere`). Le combat ne change pas la lumière (lisibilité).

**Sons manquants** (remplacés aujourd'hui, ou muets)

| Manque | Remplaçant actuel |
|---|---|
| pluie | « drip » (eau de puits) accélérée |
| tonnerre | aucun (orage = pluie et vent) |
| vents propres : feuilles, montagne, sable, grave | le même souffle d'interface Roblox à 4 hauteurs |
| vagues, ressac | « water » et vent |
| mouettes, chouette, rapaces | corbeau « caw » à d'autres hauteurs |
| grillons, grenouilles, insectes de marais et de jungle | aucun (`amb_nuit_grillons` existe, à envoyer) |
| gouttes de grotte | « water » aiguë (`amb_goutte_1` à `4` et `amb_cave_air` existent, à envoyer) |
| lave, grondement de braise, craquement de glace | « snap » grave, vent grave |
| foule, marché, cloches des villes | porte, placard, pièces (`amb_cloche_*` à envoyer) |

Les fichiers à envoyer ne sont branchés que pour le Val d'Aube (`AudioBaladeController`) : après envoi, les ajouter aux couches de `AmbianceRegionsData`.

**Tests** : `lune run tools/lune/run_tests AmbianceRegions` (puis `AudioAmbiance`, `Sfx`, `SonsActions`, `LightingMoods`).

**Dans Studio** (drapeaux `ambianceRegions`, `dayNightWeather`, `Workspace.Carte`) : traverser une frontière et revenir ; entrer dans une ville ; attendre la nuit ; `EssaiMeteo` = `pluie` sur Lighting (lumière seulement : le son suit aussi) ; approcher un loup puis fuir ; entrer et sortir d'un donjon ; couper les effets dans les réglages.

**Pas testé** : rien n'a été entendu ni vu ; aucun essai Studio ; les contrôleurs et `AmbianceRegionsSense` sans test (Roblox) ; le repérage du donjon suppose `BASE` de `DungeonLocalHost` (-70000, -70000) ; l'intérieur d'une maison ne compte que si une zone `OrreLumiereZone` est posée.
