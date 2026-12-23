--!strict
-- Indicateur de zone au sol : contour net, remplissage qui progresse pendant la préparation,
-- puis éclair à l'impact. La géométrie vient de shared/logic/VfxZone.lua.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local VfxRules = require(Shared.logic.VfxRules)
local VfxZone = require(Shared.logic.VfxZone)
local CombatFx = require(script.Parent.combat.CombatFx)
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
-- Le contour sombre dépasse le trait clair de chaque côté, et reste visible sur sol clair ou foncé.
local RIM_WIDTH_SCALE = 2.3
local RIM_TRANSPARENCY = 0.2

local function toColor3(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

-- `frame` : repère au sol (position = origine de la zone, regard = avant).
-- `ground` : renvoie la position au sol sous un point.
function VfxIndicator.show(
	area: VfxZone.Zone,
	frame: CFrame,
	color: Color3,
	windup: number,
	ground: (position: Vector3) -> Vector3,
	density: number?
): Handle
	local group = VfxPool.group(windup + FLASH_SECONDS + 0.3, true)
	-- Couleurs adaptées au sol sous la zone : trait clair + contour sombre (lisible sur herbe, sable et
	-- neige), remplissage plus dense sur sol clair. Le motif du trait reste le même pour tous les dangers.
	local _, groundColor = CombatFx.ground(frame.Position)
	local tone = VfxRules.telegraphTone(
		{ color.R * 255, color.G * 255, color.B * 255 },
		{ groundColor.R * 255, groundColor.G * 255, groundColor.B * 255 }
	)
	local edgeColor = toColor3(tone.edge)
	local fillColor = toColor3(tone.fill)
	local rimColor = toColor3(tone.rim)
	local function world(x: number, z: number, lift: number): Vector3
		return frame:PointToWorldSpace(Vector3.new(x, lift, -z))
	end

	-- Contour : segments qui suivent le relief.
	local edges: { BasePart } = {}
	local rims: { BasePart } = {}
	-- Nombre de pièces borné par VfxZone.plan (contour, contour sombre, cône à moins de tranches).
	local plan = VfxZone.plan(area, density)
	local outline = VfxZone.outline(area, plan.spacing)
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
		local part = if length > 0.02 then group.part("Block", edgeColor, 0.05) else nil
		if part then
			part.Size = Vector3.new(width, 0.12, length + width * 0.5)
			part.CFrame = CFrame.lookAt((a + b) / 2, b)
			table.insert(edges, part)
			local rim = if plan.rim then group.part("Block", rimColor, RIM_TRANSPARENCY) else nil
			if rim then
				rim.Size = Vector3.new(width * RIM_WIDTH_SCALE, 0.08, length + width * 0.5)
				rim.CFrame = CFrame.lookAt(
					(a + b) / 2 - Vector3.new(0, 0.03, 0),
					b - Vector3.new(0, 0.03, 0)
				)
				table.insert(rims, rim)
			end
		end
	end

	-- Fond léger (zone entière) et remplissage qui grandit : même forme, deux échelles.
	local function surface(
		transparency: number,
		lift: number,
		tint: Color3
	): ((number) -> (), { BasePart })
		local parts: { BasePart } = {}
		if area.kind == "line" then
			local part = group.part("Block", tint, transparency)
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
			local slices = plan.slices
			local step = math.rad(area.angle) / slices
			local wedges: { { part: BasePart, angle: number, side: number } } = {}
			for i = 1, slices do
				local angle = -math.rad(area.angle / 2) + step * (i - 0.5)
				for _, side in { 1, -1 } do
					local part = group.part("Wedge", tint, transparency)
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
		local part = group.part("Cylinder", tint, transparency)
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

	local back, backParts = surface(tone.backTransparency, 0.08, fillColor)
	local fill, fillParts = surface(tone.fillTransparency, 0.14, fillColor)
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
				part.Color = white:Lerp(edgeColor, alpha)
				part.Transparency = alpha
			end
			for _, part in rims do
				part.Transparency = RIM_TRANSPARENCY + (1 - RIM_TRANSPARENCY) * alpha
			end
			for _, part in fillParts do
				part.Color = white:Lerp(fillColor, alpha)
				part.Transparency = 0.3 + 0.7 * alpha
			end
			for _, part in backParts do
				part.Transparency = tone.backTransparency + (1 - tone.backTransparency) * alpha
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
