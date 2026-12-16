--!strict
-- Décor vivant des villes : réverbères, bannières, cheminées. Le serveur pose et étiquette
-- les pièces ; le client les anime (MapAnimController).

local CollectionService = game:GetService("CollectionService")

local IRON = Color3.fromRGB(46, 48, 52)
local FLAME = Color3.fromRGB(255, 186, 96)
local BRICK = Color3.fromRGB(128, 78, 62)
local CLOTHS = { Color3.fromRGB(150, 48, 42), Color3.fromRGB(46, 78, 122) }
local LAMP_SPACING = 56

local CityDecor = {}

local function block(parent: Instance, name: string, size: Vector3, cframe: CFrame): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = cframe
	part.Parent = parent
	return part
end

function CityDecor.lamp(parent: Instance, ground: CFrame)
	local post = block(parent, "Poteau", Vector3.new(0.7, 10, 0.7), ground * CFrame.new(0, 5, 0))
	post.Color = IRON
	post.Material = Enum.Material.Metal
	local lamp =
		block(parent, "Lanterne", Vector3.new(1.4, 1.8, 1.4), ground * CFrame.new(0, 10.9, 0))
	lamp.Color = FLAME
	lamp.Material = Enum.Material.Neon
	lamp.CanCollide = false
	lamp.CastShadow = false
	local light = Instance.new("PointLight")
	light.Color = FLAME
	light.Range = 24
	light.Brightness = 0.8
	light.Parent = lamp
	CollectionService:AddTag(lamp, "OrreLamp")
end

-- `top` : milieu du bord haut ; le tissu pend en dessous.
function CityDecor.banner(parent: Instance, top: CFrame, index: number)
	local cloth = block(parent, "Banniere", Vector3.new(5, 11, 0.2), top * CFrame.new(0, -5.5, 0))
	cloth.Color = CLOTHS[1 + index % #CLOTHS]
	cloth.Material = Enum.Material.Fabric
	cloth.CanCollide = false
	cloth.CastShadow = false
	CollectionService:AddTag(cloth, "OrreBanner")
end

function CityDecor.chimney(parent: Instance, ground: CFrame, width: number, roofBase: number)
	local offset = CFrame.new(width * 0.28, roofBase + 6, 0)
	local chimney = block(parent, "Cheminee", Vector3.new(2.6, 12, 2.6), ground * offset)
	chimney.Color = BRICK
	chimney.Material = Enum.Material.Brick
	chimney.CanCollide = false
	CollectionService:AddTag(chimney, "OrreChimney")
end

-- Réverbères de l'avenue centrale, mâts de la place et bannières des portes.
function CityDecor.decorate(
	parent: Instance,
	origin: CFrame,
	reach: number,
	plaza: number,
	gates: { { x: number, z: number, yaw: number } }
)
	local z = math.max(plaza, 24)
	while z < reach do
		for _, sz in { -1, 1 } do
			for _, sx in { -1, 1 } do
				CityDecor.lamp(parent, origin * CFrame.new(sx * 16, 0, sz * z))
			end
		end
		z += LAMP_SPACING
	end
	local corner = math.clamp(plaza * 0.55, 18, 30)
	local index = 0
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			index += 1
			local foot = origin * CFrame.new(sx * corner, 0, sz * corner)
			local mast =
				block(parent, "Mat", Vector3.new(0.8, 20, 0.8), foot * CFrame.new(0, 10, 0))
			mast.Color = IRON
			mast.Material = Enum.Material.Metal
			CityDecor.banner(parent, foot * CFrame.new(sx * 3, 19.5, 0), index)
			CityDecor.lamp(parent, foot * CFrame.new(-sx * 5, 0, -sz * 5))
		end
	end
	for i, gate in gates do
		local frame = origin * CFrame.new(gate.x, 0, gate.z) * CFrame.Angles(0, gate.yaw, 0)
		for _, side in { -1, 1 } do
			for _, face in { -1, 1 } do
				CityDecor.banner(parent, frame * CFrame.new(side * 15, 27, face * 5), i)
			end
		end
	end
end

return CityDecor
