--!strict
-- Ce qu'on voit d'une bannière de ville : la porte à la halle et l'étage, plus riche à chaque niveau. Aucune règle
-- ici. Tout en blocs simples (aucun modèle à importer). NON VÉRIFIÉ EN STUDIO.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared.data.FactionsVillesData)
local Textes = require(Shared.data.textes.FactionsVilles)

local WOOD = Color3.fromRGB(122, 86, 56)
local STONE = Color3.fromRGB(190, 184, 170)
local WALL = Color3.fromRGB(214, 198, 168)
local GOLD = Color3.fromRGB(214, 172, 60)
local DARK = Color3.fromRGB(86, 60, 42)

local Piece = {}

local function part(parent: Instance, name: string, size: Vector3, at: Vector3, color: Color3): Part
	local made = Instance.new("Part")
	made.Name = name
	made.Size = size
	made.Position = at
	made.Color = color
	made.Material = Enum.Material.SmoothPlastic
	made.Anchored = true
	made.Parent = parent
	return made
end

-- Une invite : « BanniereVille » à la porte et à l'étage, la page s'ouvre dessus.
function Piece.door(city: string, at: Vector3, parent: Instance?): Instance
	local mark = part(parent or Workspace, "PorteBanniere", Vector3.new(3, 1, 3), at, GOLD)
	mark.Transparency = 0.4
	mark.CanCollide = false
	mark:SetAttribute("Ville", city)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "BanniereVille"
	-- En français ici ; chaque client la remplace dans sa langue (BannierePage).
	prompt.ActionText = Textes.fr.banniere_invite
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = 10
	prompt.Parent = mark
	return mark
end

-- L'étage au niveau donné, sol à `corner.Y`. Chaque niveau garde le précédent et ajoute quelque chose.
function Piece.build(city: string, corner: Vector3, level: number): Model
	local side, height = Data.roomSize, Data.wallHeight
	local mid = side / 2
	local rgb = Data.byId[city].couleur
	local color = Color3.fromRGB(rgb[1], rgb[2], rgb[3])
	local room = Instance.new("Model")
	room.Name = "EtageBanniere_" .. city
	room.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local function block(
		name: string,
		size: Vector3,
		x: number,
		y: number,
		z: number,
		tint: Color3
	): Part
		return part(room, name, size, corner + Vector3.new(x, y, z), tint)
	end
	block("Sol", Vector3.new(side, 2, side), mid, -1, mid, if level >= 4 then STONE else WOOD)
	block("Plafond", Vector3.new(side, 2, side), mid, height + 1, mid, WALL)
	block("MurFond", Vector3.new(side + 4, height, 2), mid, height / 2, -1, WALL)
	block("MurPorte", Vector3.new(side + 4, height, 2), mid, height / 2, side + 1, WALL)
	block("MurGauche", Vector3.new(2, height, side), -1, height / 2, mid, WALL)
	block("MurDroit", Vector3.new(2, height, side), side + 1, height / 2, mid, WALL)
	-- Niveau 1 : la bannière au fond.
	block("Banniere", Vector3.new(10, 12, 0.4), mid, 9, 0.3, color)
	if level >= 2 then
		block("Tapis", Vector3.new(10, 0.2, side - 12), mid, 0.1, mid, color)
		block("TableCommune", Vector3.new(14, 1, 5), 12, 3, mid, DARK)
		for _, x in { 7, 17 } do
			block("Pied", Vector3.new(1, 2.5, 4), x, 1.25, mid, DARK)
		end
	end
	if level >= 3 then
		for _, x in { 8, side - 8 } do
			for _, z in { 14, side - 14 } do
				block("Pilier", Vector3.new(3, height, 3), x, height / 2, z, STONE)
			end
			block("BanniereCote", Vector3.new(6, 10, 0.4), x, 9, 0.3, color)
		end
	end
	if level >= 4 then
		block("Estrade", Vector3.new(22, 1, 9), mid, 0.5, 5, STONE)
		block("Siege", Vector3.new(4, 6, 2), mid, 4, 3, color)
		for _, z in { 18, 30, 42 } do
			block("Blason", Vector3.new(0.4, 6, 5), 0.3, 9, z, color)
			block("Blason", Vector3.new(0.4, 6, 5), side - 0.3, 9, z, color)
		end
	end
	if level >= 5 then
		block("Frise", Vector3.new(side, 1, 0.5), mid, height - 2, 0.3, GOLD)
		block("Frise", Vector3.new(0.5, 1, side), 0.3, height - 2, mid, GOLD)
		block("Frise", Vector3.new(0.5, 1, side), side - 0.3, height - 2, mid, GOLD)
		block("Socle", Vector3.new(6, 3, 6), side - 12, 1.5, mid, STONE)
		local flame = block("Embleme", Vector3.new(3, 5, 3), side - 12, 5.5, mid, GOLD)
		flame.Material = Enum.Material.Neon
	end
	for _, offset in { { 0.25, 0.25 }, { 0.75, 0.25 }, { 0.25, 0.75 }, { 0.75, 0.75 } } do
		local lamp =
			block("Lumiere", Vector3.one, side * offset[1], height - 1, side * offset[2], WALL)
		lamp.Transparency = 1
		lamp.CanCollide = false
		local light = Instance.new("PointLight")
		light.Range = 40
		light.Brightness = 0.6 + 0.1 * level
		light.Parent = lamp
	end
	Piece.door(city, corner + Vector3.new(mid, 0.5, side - 4), room)
	room.Parent = Workspace
	return room
end

return Piece
