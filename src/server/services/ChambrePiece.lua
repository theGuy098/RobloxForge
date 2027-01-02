--!strict
-- La chambre visible : la pièce (EtagePiece.shell), les meubles du plan (EtagePiece.furnish), ce qui rend les
-- meubles utiles (étiquettes lues par les services et invites), les trophées et le bac à plantes. Aucune règle ici.
-- NON VÉRIFIÉ EN STUDIO.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ChambreData = require(Shared.data.ChambreData)
local CoffresData = require(Shared.data.CoffresData)
local CuisineData = require(Shared.data.CuisineData)
local HouseData = require(Shared.data.HouseData)
local Strings = require(Shared.data.Strings)
local Textes = require(Shared.data.textes.Chambre)
local HousePlan = require(Shared.logic.HousePlan)
local EtagePiece = require(script.Parent.EtagePiece)

export type View = {
	plan: string, -- HousePlan.encode
	style: number,
	trophies: number,
	garden: boolean,
}
export type Use = {
	rest: (player: Player) -> (),
	garden: (player: Player) -> (),
}

local ChambrePiece = {}

local function color(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

local function part(parent: Instance, name: string, size: Vector3, at: Vector3, tint: Color3): Part
	local made = Instance.new("Part")
	made.Name = name
	made.Size = size
	made.Position = at
	made.Color = tint
	made.Material = Enum.Material.SmoothPlastic
	made.Anchored = true
	made.CanCollide = false
	made.Parent = parent
	return made
end

local function prompt(mark: Instance, name: string, text: string): ProximityPrompt
	local made = Instance.new("ProximityPrompt")
	made.Name = name
	made.ActionText = text
	made.RequiresLineOfSight = false
	made.MaxActivationDistance = 8
	made.Parent = mark
	return made
end

-- Le repère invisible devant un meuble utile.
local function activity(room: Instance, at: Vector3, id: string, slot: number, use: Use)
	local function mark(): Part
		local made = part(room, "Usage_" .. id, Vector3.one, at, Color3.new())
		made.Transparency = 1
		made.CanQuery = false
		return made
	end
	if id == "lit" or id == "lit_baldaquin" then
		-- En français ici ; chaque client remplace le texte dans sa langue (ChambrePage).
		prompt(mark(), "ChambreRepos", Textes.fr.chambre_se_reposer).Triggered:Connect(use.rest)
	elseif id == "coffre" or id == "coffre_grand" then
		-- CoffrePage pose elle-même son invite sur cette étiquette.
		CollectionService:AddTag(mark(), CoffresData.tag)
	elseif id == "table" then
		local made = mark()
		made:SetAttribute("TableId", "chambre_" .. slot)
		made:SetAttribute("Village", false)
		CollectionService:AddTag(made, CuisineData.tableTag)
	elseif id == "forge_etabli" then
		local made = mark()
		CollectionService:AddTag(made, "Forge")
		prompt(made, "ForgeOuvrir", Strings.get("npc_open_forge"))
	elseif id == "atelier_alchimie" or id == "atelier_couture" or id == "atelier_tannerie" then
		local made = mark()
		CollectionService:AddTag(made, "Workstation")
		prompt(made, "AtelierOuvrir", Strings.get("npc_open_workshop"))
	end
end

function ChambrePiece.build(corner: Vector3, slot: number, view: View, use: Use): any
	local layout = HousePlan.decode(view.plan)
	if layout == nil then
		return nil
	end
	local tier = HouseData.tiers[layout.tier]
	local grid = HouseData.GRID
	local width, depth = tier.width * grid, tier.depth * grid
	local style = ChambreData.styles[view.style] or ChambreData.styles[1]
	local room = EtagePiece.shell(
		"Chambre_" .. slot,
		corner,
		width,
		depth,
		ChambreData.wallHeight,
		color(style.floor),
		color(style.wall)
	)
	EtagePiece.furnish(room, corner, view.plan)
	-- À l'intérieur de la porte : la page (meubler, sortir).
	local inside = part(
		room,
		"Sortie",
		Vector3.one,
		corner + Vector3.new(width / 2, 3, depth - 1.5),
		Color3.new()
	)
	inside.Transparency = 1
	inside.CanQuery = false
	prompt(inside, "ChambrePorte", Textes.fr.chambre_titre)
	for _, item in layout.items do
		local w, d = HousePlan.footprint(item.id, item.rot)
		if w ~= nil and d ~= nil then
			local at = corner + Vector3.new((item.x + w / 2) * grid, 3, (item.z + d / 2) * grid)
			activity(room, at, item.id, slot, use)
		end
	end
	-- Mur des trophées : une plaque par boss déjà vaincu, au-dessus des meubles du fond.
	local plaques = math.min(view.trophies, ChambreData.maxPlaques)
	for i = 1, plaques do
		local column, row = (i - 1) % 12, math.floor((i - 1) / 12)
		part(
			room,
			"Trophee",
			Vector3.new(1.4, 1.8, 0.3),
			corner + Vector3.new(width / 2 + (column - 5.5) * 2, 10 + row * 2.4, 0.2),
			Color3.fromRGB(196, 158, 78)
		)
	end
	if view.garden then
		-- Bac à plantes au mur de la porte : sans collision, il ne prend aucune case.
		local at = corner + Vector3.new(width / 2 + 10, 2.5, depth - 0.7)
		local bed = part(room, "Jardin", Vector3.new(8, 1.5, 1.2), at, Color3.fromRGB(110, 74, 46))
		part(
			room,
			"Plantes",
			Vector3.new(7.4, 1.2, 0.9),
			at + Vector3.new(0, 1.2, 0),
			Color3.fromRGB(86, 140, 72)
		)
		prompt(bed, "ChambreJardin", Textes.fr.chambre_cueillir).Triggered:Connect(use.garden)
	end
	room.Parent = Workspace
	return room
end

-- La porte posée en ville : la page s'ouvre dessus (ChambrePage).
function ChambrePiece.door(at: Vector3): Instance
	local mark =
		part(Workspace, "PorteChambre", Vector3.new(4, 7, 0.6), at, Color3.fromRGB(110, 74, 46))
	prompt(mark, "ChambrePorte", Textes.fr.chambre_porte)
	return mark
end

return ChambrePiece
