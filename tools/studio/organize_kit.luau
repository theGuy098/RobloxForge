-- À exécuter en mode Edit après avoir inséré sous Workspace les modèles kit_18/24/30/38 et
-- boutiques. Range les meshes dans ServerStorage.Assets.Kit.<module>.<couleur> et
-- ServerStorage.Assets.Boutiques.<metier_largeur>.<couleur>.
-- Assets importés : kit_18 111302584057753, kit_24 95578910313733, kit_30 89334324839142,
-- kit_38 118567142285610, boutiques 101104675845232.
local ServerStorage = game:GetService("ServerStorage")

local function child(parent: Instance, name: string): Instance
	local found = parent:FindFirstChild(name)
	if not found then
		found = Instance.new("Folder")
		found.Name = name
		found.Parent = parent
	end
	return found
end

local assets = child(ServerStorage, "Assets")
local count = { Kit = 0, Boutiques = 0 }
for _, model in workspace:GetChildren() do
	local kind = if string.match(model.Name, "^kit_%d+")
		then "Kit"
		elseif model.Name == "boutiques" then "Boutiques"
		else nil
	if kind then
		local target = child(assets, kind)
		for _, mesh in model:GetDescendants() do
			if mesh:IsA("MeshPart") then
				local group, slot
				if kind == "Kit" then
					group, slot = string.match(mesh.Name, "^(.-_%d%d)_([%a_]+)$")
				else
					group, slot = string.match(mesh.Name, "^boutique_(%a+_%d+)_([%a_]+)$")
				end
				if group and slot then
					local folder = child(target, group)
					if not folder:FindFirstChild(slot) then
						local copy = mesh:Clone()
						copy.Name = slot
						copy.Anchored = true
						copy.DoubleSided = true
						copy.Parent = folder
						count[kind] += 1
					end
				end
			end
		end
		model:Destroy()
	end
end
game:GetService("ChangeHistoryService"):SetWaypoint("Rangement des modèles du kit")
return string.format(
	"kit: %d meshes, %d modules ; boutiques: %d meshes, %d devantures",
	count.Kit,
	#child(assets, "Kit"):GetChildren(),
	count.Boutiques,
	#child(assets, "Boutiques"):GetChildren()
)
