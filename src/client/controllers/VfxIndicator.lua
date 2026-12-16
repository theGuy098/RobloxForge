--!strict
-- Indicateur de zone au sol : contour net, remplissage qui progresse pendant la préparation,
-- puis éclair à l'impact. La géométrie vient de shared/logic/VfxZone.lua.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local VfxZone = require(ReplicatedStorage:WaitForChild("Shared").logic.VfxZone)
local VfxPool = require(script.Parent.VfxPool)

export type Handle = {
	-- Éclair d'impact puis disparition (appelé seul à la fin de la préparation).
	flash: () -> (),
	cancel: () -> (),
}

local VfxIndicator = {}

-- Couleurs : alliés (soin, bouclier), compétence offensive d'un joueur, attaque d'un monstre.
VfxIndicator.colors = {
	ally = Color3.fromRGB(70, 235, 150),
	offense = Color3.fromRGB(255, 165, 45),
	danger = Color3.fromRGB(255, 40, 40),
}

local FLASH_SECONDS = 0.22
local THICKNESS = 0.05

-- `frame` : repère au sol (position = origine de la zone, regard = avant).
-- `ground` : renvoie la position au sol sous un point.
function VfxIndicator.show(
	area: VfxZone.Zone,
	frame: CFrame,
	color: Color3,
	windup: number,
	ground: (position: Vector3) -> Vector3
): Handle
	local group = VfxPool.group(windup + FLASH_SECONDS + 0.3, true)
	local function world(x: number, z: number, lift: number): Vector3
		return frame:PointToWorldSpace(Vector3.new(x, lift, -z))
	end

	-- Contour : segments qui suivent le relief.
	local edges: { BasePart } = {}
	local outline = VfxZone.outline(area, 3)
	local corners: { Vector3 } = {}
	for _, point in outline do
		local flat = world(point.x, point.z, 0)
		local floor = ground(flat)
		-- Un trou ou un toit ne doit pas déformer le contour.
		local height = if math.abs(floor.Y - flat.Y) < 4 then floor.Y else flat.Y
		table.insert(corners, Vector3.new(flat.X, height + 0.2, flat.Z))
	end
	local width = math.clamp(VfxZone.extent(area) * 0.025, 0.22, 0.45)
	for i, a in corners do
		local b = corners[i % #corners + 1]
		local length = (b - a).Magnitude
		local part = if length > 0.02 then group.part("Block", color, 0.05) else nil
		if part then
			part.Size = Vector3.new(width, 0.12, length + width * 0.5)
			part.CFrame = CFrame.lookAt((a + b) / 2, b)
			table.insert(edges, part)
		end
	end

	-- Fond léger (zone entière) et remplissage qui grandit : même forme, deux échelles.
	local function surface(transparency: number, lift: number): ((number) -> (), { BasePart })
		local parts: { BasePart } = {}
		if area.kind == "line" then
			local part = group.part("Block", color, transparency)
			if part then
				table.insert(parts, part)
			end
			return function(progress: number)
				if part then
					local length = math.max(0.05, area.length * progress)
					part.Size = Vector3.new(area.width, THICKNESS, length)
					part.CFrame = frame * CFrame.new(0, lift, -length / 2)
				end
			end,
				parts
		elseif area.kind == "cone" then
			local slices = math.max(4, math.ceil(area.angle / 15))
			local step = math.rad(area.angle) / slices
			local wedges: { { part: BasePart, angle: number, side: number } } = {}
			for i = 1, slices do
				local angle = -math.rad(area.angle / 2) + step * (i - 0.5)
				for _, side in { 1, -1 } do
					local part = group.part("Wedge", color, transparency)
					if part then
						table.insert(parts, part)
						table.insert(wedges, { part = part, angle = angle, side = side })
					end
				end
			end
			return function(progress: number)
				local radius = math.max(0.1, area.radius * progress)
				local depth = radius * math.cos(step / 2)
				local half = math.max(0.05, radius * math.sin(step / 2))
				for _, wedge in wedges do
					-- Deux triangles rectangles accolés forment chaque part du cône.
					local forward = Vector3.new(math.sin(wedge.angle), 0, -math.cos(wedge.angle))
					local across = Vector3.new(math.cos(wedge.angle), 0, math.sin(wedge.angle))
						* wedge.side
					local middle = forward * depth + Vector3.new(0, lift, 0)
					local center = middle + across * (half / 2) - forward * (depth / 2)
					wedge.part.Size = Vector3.new(THICKNESS, half, depth)
					wedge.part.CFrame = frame
						* CFrame.fromMatrix(center, across:Cross(forward), across, forward)
				end
			end,
				parts
		end
		local part = group.part("Cylinder", color, transparency)
		if part then
			table.insert(parts, part)
		end
		return function(progress: number)
			if part then
				local size = math.max(0.1, area.radius * 2 * progress)
				part.Size = Vector3.new(THICKNESS, size, size)
				part.CFrame = frame * CFrame.new(0, lift, 0) * CFrame.Angles(0, 0, math.pi / 2)
			end
		end,
			parts
	end

	local back, backParts = surface(0.88, 0.08)
	local fill, fillParts = surface(0.62, 0.14)
	back(1)
	fill(0.02)

	local flashed = false
	local function flash()
		if flashed or group.dead then
			return
		end
		flashed = true
		fill(1)
		local white = color:Lerp(Color3.new(1, 1, 1), 0.65)
		group.expires = os.clock() + FLASH_SECONDS + 0.05
		group.tween(0, FLASH_SECONDS, function(alpha)
			for _, part in edges do
				part.Color = white:Lerp(color, alpha)
				part.Transparency = alpha
			end
			for _, part in fillParts do
				part.Color = white:Lerp(color, alpha)
				part.Transparency = 0.3 + 0.7 * alpha
			end
			for _, part in backParts do
				part.Transparency = 0.88 + 0.12 * alpha
			end
		end)
	end

	group.tween(0, windup, function(alpha)
		if flashed then
			return
		end
		fill(math.max(0.02, alpha))
		if alpha >= 1 then
			flash()
		end
	end)

	return { flash = flash, cancel = group.release }
end

return VfxIndicator
