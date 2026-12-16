--!strict
-- Apparence « peinte » du terrain : chaque matériau du relief est assigné à un slot de matériau.
-- Les slots sont configurés par SceneryStyle ; TerrainService écrit les voxels par index de slot.
-- Les teintes reprennent la palette douce de ContinentData.style.materials.

local Data = require(script.Parent.ContinentData)

local TerrainStyle = {}

-- Matériaux du relief et leur slot (2-63 ; 0 et 1 sont réservés à l'air et à l'eau).
-- variant : nom d'un MaterialVariant de MaterialService ("" = rendu de base teinté).
TerrainStyle.slots = {
	{ slot = 2, material = "Grass", variant = "herbe_stylisee" },
	{ slot = 3, material = "LeafyGrass", variant = "" },
	{ slot = 4, material = "Ground", variant = "" },
	{ slot = 5, material = "Cobblestone", variant = "" },
	{ slot = 6, material = "Rock", variant = "" },
	{ slot = 7, material = "Slate", variant = "" },
	{ slot = 8, material = "Sandstone", variant = "" },
	{ slot = 9, material = "Sand", variant = "" },
	{ slot = 10, material = "Mud", variant = "" },
	{ slot = 11, material = "Snow", variant = "" },
	{ slot = 12, material = "Basalt", variant = "" },
	{ slot = 13, material = "CrackedLava", variant = "" },
	{ slot = 14, material = "Glacier", variant = "" },
}

-- Teinte douce d'un matériau : la palette de ContinentData, blanc (neutre) sinon.
function TerrainStyle.tint(material: string): Color3
	local color = (Data.style.materials :: any)[material]
	if color then
		return Color3.fromRGB(color[1], color[2], color[3])
	end
	return Color3.new(1, 1, 1)
end

-- Index de slot pour chaque nom de matériau (0 = air, 1 = eau).
TerrainStyle.slotByMaterial = {}
for _, entry in TerrainStyle.slots do
	TerrainStyle.slotByMaterial[entry.material] = entry.slot
end

return TerrainStyle
