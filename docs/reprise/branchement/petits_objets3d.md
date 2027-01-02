# Petits objets : outils de récolte, sac au dos, héron debout

Drapeaux déjà déclarés, éteints : `objets3D` (outils, sac), `fauneAmbiance` (héron). Modèle absent : comme aujourd'hui.

## 1. Hache, pioche, faucille, canne : les modèles existent déjà
`objets_tenus` (pioche, hache, faucille, canne_a_peche), rangés dans `ReplicatedStorage.ObjetsTenus` par la procédure de `objets3d.md`. Rien à modéliser. Seul l'outil soudé par le serveur reste en pièces. Dans `logic/GatherBuilder.lua`, `buildTool`, remplacer `local handle: Part` par le bloc ci-dessous, et le `if tool == "hache" then` qui suit par `if vrai ~= nil then handle = vrai elseif tool == "hache" then`. La boucle de soudure existante ne change pas.
```lua
	local handle: Part
	local vrai: Part? = nil
	if game ~= nil and require(script.Parent.Parent.data.ServerConfig).features.objets3D == true then
		local x, y, z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis
		-- modèle, images de ses axes X, Y, Z dans le repère de l'ancien manche, recul de la prise (studs)
		local fiche = ({
			hache = { "hache", y, z, x, 0 },
			pioche = { "pioche", y, -x, z, 0 },
			faucille = { "faucille", -z, x, -y, 0 },
			canne = { "canne_a_peche", y, -z, -x, -1.6 },
		} :: { [string]: { any } })[tool]
		local dossier = game:GetService("ReplicatedStorage"):FindFirstChild("ObjetsTenus")
		local source = if fiche and dossier then dossier:FindFirstChild(fiche[1]) else nil
		if fiche and source and source:IsA("Model") then
			local copie = source:Clone()
			copie:PivotTo(CFrame.fromMatrix(Vector3.new(0, fiche[5], 0), fiche[2], fiche[3], fiche[4]))
			local prise = piece(Vector3.new(0.2, 0.2, 0.2), CFrame.new(), wood, Enum.Material.Wood)
			prise.Transparency = 1
			for _, maille in copie:GetDescendants() do
				if maille:IsA("BasePart") then
					maille.Anchored, maille.Massless = false, true
					maille.CanCollide, maille.CanQuery, maille.CanTouch = false, false, false
					maille.Parent = model
				end
			end
			copie:Destroy()
			vrai = prise
		end
	end
```

## 2 et 3. Sac `sac_dos` (768 triangles) et héron `faune_heron_debout` (1 024)
Fichiers : `art/export/petits_objets/` (un GLB, manifeste, planche). **GLB à envoyer**, aucun identifiant pour l'instant. Puis noter son numéro dans `ASSET` en tête de `installer_petits_objets.luau` (ou importer le GLB dans Workspace) et le lancer en Edit. Il range le héron dans `MonsterVisuals` (squelette Bipede : cou, tête, hanches, genoux, pieds) et le sac dans `ObjetsTenus`.

**Sac**, côté serveur, à chaque `CharacterAdded`, si `features.objets3D` (origine du modèle = centre de `UpperTorso`, R15 seulement) :
```lua
local dossier = ReplicatedStorage:FindFirstChild("ObjetsTenus")
local source = dossier and dossier:FindFirstChild("sac_dos")
local torse = character:WaitForChild("UpperTorso", 10)
if source and source:IsA("Model") and torse then
	local sac = source:Clone()
	sac.Name = "SacDos"
	sac:ScaleTo(torse.Size.X / 2)
	sac:PivotTo(torse.CFrame)
	local racine = sac.PrimaryPart :: BasePart
	racine.Anchored = false
	local soudure = Instance.new("WeldConstraint")
	soudure.Part0, soudure.Part1, soudure.Parent = torse, racine, racine
	sac.Parent = character
end
```
Pendant les gestes `sac` et `carte_du_sac`, qui montrent leur propre sac : mettre les pièces de `SacDos` à `Transparency = 1` chez le client, puis rendre.

**Héron**, dans `client/controllers/FauneAmbianceController.lua` :
- `templateOf` : chercher d'abord `species.id .. "_debout"` quand `species.kind == "echassier"`, sinon le nom habituel.
- `spawnGroup` : `NO_STANDING[species.kind]` devient `(NO_STANDING[species.kind] and not (templates and templates:FindFirstChild(species.id .. "_debout")))`.
- `makeBody` : `morphotype = "Bipede"` si `template.Name` finit par `_debout` (le catalogue dit `Volant`).
- `place` : `local anim = if running and species.kind ~= "echassier" then "course" else "repos"` (il s'envole pattes pendantes, sans marcher en l'air).

## Tests et Studio
`lune run tools/lune/run_tests --seulement FauneClient`, `GesteVieClient`, `FauneAmbiance`.
À regarder : outils dans le poing et à l'endroit, sac (accessoires de dos, corps fins), héron posé au sol et bec vers l'avant.
**Non testé** : rien n'a tourné dans Roblox ; ni les extraits ci-dessus ni l'installateur (seulement compilé) ; la pose de repos Bipede sur le héron.

Refaire : `bash tools/verrou_blender.sh blender -b -t 2 -P art/blender/petits_objets/petits_objets.py` (puis `-- --planche`).
