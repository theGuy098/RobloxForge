--!strict
-- Lot 17 : correctifs de fin de cycle 2 relevés par le contrôle 12 (relançable : ne corrige que ce qui dépasse).
--  * LanterneCarte et pièces de RetouchesCarte/DecorReperes posées sur une pente (DecorPort exclu : quais, épaves et barques
--    reposent à dessein sur l'eau ou la plage, le contrôle 12 ne les mesure pas non plus) : enfoncées dans le sol de l'écart mesuré ;
--  * rocher ou arbre de DecorNature qui flotte au-delà de la tolérance : enfoncé s'il reste sous la limite
--    d'enterrement, sinon retiré (ce sont des modèles posés par ce lot, jamais l'existant du monde).
-- Prérequis : 00_lib_decor.luau installé, 09/10/11 lancés.
local Workspace = game:GetService("Workspace")

local FLOAT_NATURE = 1.0 -- tolérance de flottement de la nature (studs), comme le contrôle 12
local FLOAT_OTHER = 0.5 -- tolérance des autres lots (studs)
local SINK_MARGIN = 0.1 -- on enfonce de l'écart moins cette marge : le modèle ne flotte plus mais reste lisible
local BURY_ROCK = 0.45 -- enterrement maximal d'un rocher (part de sa hauteur)
local BURY_OTHER = 0.2
local FOOT_NATURE = 1.2 -- emprise testée pour la nature (demi-côté)

local world = Workspace:WaitForChild("World")
local terrainParams = RaycastParams.new()
terrainParams.FilterType = Enum.RaycastFilterType.Include
terrainParams.FilterDescendantsInstances = { Workspace.Terrain }
terrainParams.IgnoreWater = true
local function ground(x: number, z: number): number?
	local hit = Workspace:Raycast(Vector3.new(x, 600, z), Vector3.new(0, -800, 0), terrainParams)
	return if hit then hit.Position.Y else nil
end

local fixed, removed = 0, 0
local lines: { string } = {}
for _, lot in { "DecorNature", "DecorReperes", "RetouchesCarte" } do
	local folder = world:FindFirstChild(lot)
	if folder then
		for _, m in folder:GetChildren() do
			local c = m:GetAttribute("DecorCenter") :: Vector3?
			if m:IsA("Model") and c then
				local sz = m:GetAttribute("DecorSize") :: Vector3
				local yaw = (m:GetAttribute("DecorYaw") :: number?) or 0
				local nature = lot == "DecorNature"
				local fx = if nature or m:GetAttribute("DecorFoot")
					then (if nature then FOOT_NATURE else m:GetAttribute("DecorFoot") :: number)
					else sz.X / 2
				local fz = if nature or m:GetAttribute("DecorFoot") then fx else sz.Z / 2
				local cy, sy = math.cos(yaw), math.sin(yaw)
				local minG, maxG = math.huge, -math.huge
				for dx = -1, 1 do
					for dz = -1, 1 do
						local lx, lz = dx * fx, dz * fz
						local g = ground(c.X + cy * lx + sy * lz, c.Z - sy * lx + cy * lz)
						if g then
							minG, maxG = math.min(minG, g), math.max(maxG, g)
						end
					end
				end
				if minG < math.huge and m.Name ~= "lanterne_pierre" then -- les lanternes de pierre reposent sur les pavés de l'anneau (08), pas sur le terrain
					local cf, size = m:GetBoundingBox()
					local base = cf.Y - size.Y / 2
					local gap = base - minG
					local tolerance = if nature then FLOAT_NATURE else FLOAT_OTHER
					if gap > tolerance then
						local drop = gap - (tolerance - SINK_MARGIN)
						local nm = (m:GetAttribute("DecorName") :: string?) or m.Name
						local isRock = nm:find("^rocher") ~= nil or nm:find("^eboulis") ~= nil
						local bury = math.max(0, maxG - (base - drop)) / math.max(size.Y, 0.1)
						if bury <= (if isRock then BURY_ROCK else BURY_OTHER) then
							m:PivotTo(m:GetPivot() - Vector3.new(0, drop, 0))
							fixed += 1
							table.insert(
								lines,
								string.format(
									"  %s (%.0f, %.0f) écart %.2f -> enfoncé de %.2f",
									m.Name,
									c.X,
									c.Z,
									gap,
									drop
								)
							)
						else
							m:Destroy()
							removed += 1
							table.insert(
								lines,
								string.format(
									"  %s (%.0f, %.0f) écart %.2f -> retiré (enterrement %.0f %% trop fort)",
									m.Name,
									c.X,
									c.Z,
									gap,
									bury * 100
								)
							)
						end
					end
				end
			end
		end
	end
end
return string.format(
	"17 : %d modèles enfoncés, %d retirés\n%s",
	fixed,
	removed,
	table.concat(lines, "\n")
)
