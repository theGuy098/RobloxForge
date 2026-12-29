# Barres vivantes : branchement

Drapeau `barresVivantes`, éteint.

**Lignes à ajouter**
- `ServerConfig.lua`, table `features` : `barresVivantes = false,`
- `init.client.lua`, à côté des autres `startOptional` :
```lua
	startOptional("barresVivantes", "BarresVivantesController", function()
		return require(script.controllers.BarresVivantesController)
	end)
```
- `FeatureFlags.spec.lua` : déclarer le drapeau comme les autres. Aucun texte ni remote.

**Tests** : `lune run tools/lune/run_tests --seulement BarresVivantes` (12 passés).

**Essai Studio, sur un seul mannequin** (drapeau allumé, Play, barre de commande côté serveur)
```lua
local g = workspace:FindFirstChild("Greybox") or Instance.new("Folder") g.Name = "Greybox" g.Parent = workspace
local p = Instance.new("Part") p.Name = "Mannequin" p.Size = Vector3.new(4, 5, 4) p.Anchored = true
p.Position = game.Players:GetPlayers()[1].Character:GetPivot().Position + Vector3.new(0, 0, -12)
p:SetAttribute("Health", 100) p:SetAttribute("MaxHealth", 100) p:SetAttribute("Level", 1) p:SetAttribute("Boss", false)
p.Parent = g
```
Puis `workspace.Greybox.Mannequin:SetAttribute("Health", 50)`, `20`, `0`. Boss à 3 arcs : `Species = "vieux_crabe_roi"` et `Boss = true`, avant le `Parent`.

**À regarder**
1. Sens des axes : la courbe doit partir de l'épaule, s'arrondir à gauche vers la caméra, et raccourcir par le bout caméra sans se déformer.
2. Largeur : le ruban doit être debout. S'il est à plat ou invisible, mettre `ROULIS = 90` en tête du contrôleur.
3. Ordre des couches (fond, trace, vie, contour) sans scintillement ; netteté ; ciel clair, nuit, neige, contre-jour ; qualité 1 à 3 sur téléphone.
4. Coût avec 12 cibles (MicroProfiler, moins de 1 ms).

**Choix et limites**
- Rien ne publie l'énergie des autres joueurs : seule la tienne est montrée. Aucun attribut de bouclier : pas de ruban ivoire.
- Couleur et signe suivent la part de l'arc en cours. Rare : 2 arcs. Faune paisible intacte : pas de ruban, sauf visée.
- Les rangs à 4 et 6 arcs demandent autant de phases dans les données (aucune aujourd'hui).
- Pas faits : repli MeshPart, réglage « toujours visible », nombre au bout du ruban.
- Les attributs `Health`, `MaxHealth`, `Boss` viennent de `WorldService`, `ReperesMonstresService` et `DungeonLocalHost` (pas de `MonsterService`). Les étiquettes texte de vie de `WorldService` restent affichées.
- `BossBar` : recherche du boss 4 fois par seconde (même drapeau éteint) ; allumé, rappel discret seulement hors écran.

**Non testé** : contrôleur, `StatusBar`, `BossBar` (aucun essai en jeu) ; seule la logique l'est.
