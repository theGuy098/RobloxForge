# Grands rôles, lot 1 (drapeau `grandsRoles`, éteint)

Deux rôles habillés avec le système des habitants (`NpcComposer`, `NpcAssembler`, mêmes pièces et mêmes couleurs par slot) : la Khane (`selvent_khane`) et le Primat (`cathedrale_primat`, et `visiteur` sans coiffe ni hampe). Noms de pièces neutres ; qui est qui reste côté serveur.

## Fichiers
- `art/blender/personnages/roles_01.py` (source), `art/export/pnj_roles/roles_01.glb` et `.json`
- `art/preview/personnages/role_*.png` : `role_feutre_rouge` et `role_laine_blanche` (face, trois quarts, profil, dos, habitant), leurs `_gros_plan`, et `role_laine_blanche_simple` (`visiteur`)
- `src/server/histoire/ApparencesRoles.lua`, `tests/ApparencesRoles.spec.lua`, `tools/studio/organiser_pnj_roles.luau`

## Envoi
1. Envoyer `roles_01.glb` (95 maillages, sans texture) : **à envoyer, aucun identifiant pour l'instant**. Ou l'importer dans Workspace, à l'origine, sous le nom `roles_01`.
2. Si `organiser_pnj.luau` a eu besoin d'une correction `fix`, mettre la même dans `organiser_pnj_roles.luau` ; y renseigner `modelId`.
3. Le lancer en Edit : neuf lignes « rangé ». Il n'écrase rien et refuse une pièce incomplète.
4. Ne pas relancer `organiser_pnj.luau` avec `reset = true` ensuite : il effacerait aussi ces pièces.

## Lignes à ajouter
1. `src/shared/data/ServerConfig.lua`, `features`, sous `pnjVivants` : `grandsRoles = false, -- corps et tenue fixes des grands rôles ; pièces à envoyer`
2. `tests/FeatureFlags.spec.lua` : `"grandsRoles",` aux deux listes où figure `"pnjVivants"`.
3. `NpcService.lua` (essayé sur une copie : types, selene et stylua sans erreur) :
```diff
@@ -44,6 +44,7 @@
 local CraftingService = require(script.Parent.CraftingService)
 local ForgeService = require(script.Parent.ForgeService)
 local NpcAssembler = require(script.Parent.NpcAssembler)
+local ApparencesRoles = require(script.Parent.Parent.histoire.ApparencesRoles)
 local NpcOutfit = require(script.Parent.NpcOutfit)
 local DestinyService = require(script.Parent.DestinyService)
 local ProgressionService = require(script.Parent.ProgressionService)
@@ -883,8 +884,21 @@
 	return if hit then hit.Position.Y else nil
 end
 
+-- Apparence imposée d'un grand rôle (drapeau grandsRoles), si toutes ses pièces sont rangées ; sinon nil.
+local function roleLook(npcId: string): NpcComposer.Composition?
+	if (ServerConfig.features :: any).grandsRoles ~= true then
+		return nil
+	end
+	local assets = game:GetService("ServerStorage"):FindFirstChild("Assets")
+	local root = assets and assets:FindFirstChild("Pnj")
+	return ApparencesRoles.pour(npcId, function(folderName: string, id: string): boolean
+		local group = root and root:FindFirstChild(folderName)
+		return group ~= nil and group:FindFirstChild(id) ~= nil
+	end) :: any
+end
+
 local function spawnNpc(npc: NpcData.Npc, folder: Folder)
-	local composition = compositions[npc.id]
+	local composition = roleLook(npc.id) or compositions[npc.id]
 	local build = if composition
 		then composition.build
 		else NpcComposer.buildFor(NpcModules.builds, npc.id)
```
Drapeau éteint, ou une pièce absente : l'habitant garde son apparence d'aujourd'hui.

## À savoir
- `cathedrale_primat` n'est qu'un point du chapitre 8, pas un personnage : sa tenue complète ne se verra que le jour où un personnage porte cet identifiant. `visiteur` (chapitre 7) et `selvent_khane` (chapitre 4) existent déjà.
- Triangles : 7 780 et 7 793 (limite du dépôt : 8 000).

## À regarder dans Studio
Tailles et sens après l'import, hampes dans la main pendant les gestes et la marche, nattes et anneau quand la tête tourne, jupes longues (attribut `LongSkirt`).

## Non testé
Rien n'a tourné dans Roblox : ni import, ni assemblage, ni animation.

## Lot 2 : quatre rôles de plus
NpcService est déjà branché : rien à ajouter au code, même drapeau `grandsRoles`.

| Habitant | Planches `art/preview/personnages/` | Ce qu'on voit de loin | Triangles |
|---|---|---|---|
| `selvent_enfant` (Temir) | `role_petit_manteau` | petit, grosse tête, une oreille de bonnet en l'air, seau | 7 646 |
| `selvent_conteuse` | `role_longue_nuit` | cheveux en ailes, pointe de calotte, vièle à tête de cheval | 7 624 |
| `selvent_dresseur` | `role_gilet_laine` | haute coiffe de feutre à revers, selle sur l'épaule | 7 552 |
| `dernier_feu_veuve` | `role_chale_cendre` | châle en pointe, chignon piqué d'aiguilles, lanterne | 6 971 |

- Source `art/blender/personnages/roles_02.py`, export `art/export/pnj_roles/roles_02.glb` et `.json` ; les quatre ensemble : `art/preview/personnages/roles_02_groupe.png`.
- Envoi : `roles_02.glb` (171 maillages, sans texture), **à envoyer, aucun identifiant**. Puis `organiser_pnj_roles.luau` avec `CONFIG.lot = "roles_02"` et le `modelId` : dix-huit lignes « rangé ».
- Le dresseur porte aussi deux pièces déjà en ligne : `cheveux_queue_basse` et `barbe_tombante`.
- `selvent_conteuse` n'existe dans aucun chapitre : son apparence attend qu'un habitant porte cet identifiant. Les trois autres existent.
- Temir mesure 0,62 fois un adulte. À regarder dans Studio : son étiquette de nom, ses gestes et le seau près du sol.

## Suite
Sans apparence propre : encrière de Feuillancre, sonneur, relieur et copiste d'Auréval.
