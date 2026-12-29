--!strict
-- Pose les repères des postes du Val d'Aube : pièces invisibles, non solides, étiquetées pour ForgeService,
-- CraftingService, ClassService et DeathService, sous Workspace.PostesValDAube. Un vrai poste déjà là (ou arrivé plus
-- tard) remplace le repère. `stop` retire tout. Données : shared/data/PostesValDAubeData.
-- NON VÉRIFIÉ EN STUDIO.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarteRelief = require(Shared.logic.CarteRelief)
local PostesValDAubeData = require(Shared.data.PostesValDAubeData)
local NpcData = require(Shared.data.NpcData)
local PostesValDAube = require(Shared.logic.PostesValDAube)
local Strings = require(Shared.data.Strings)

local FOLDER = "PostesValDAube"
local MARK = "RepereValDAube"

local PostesValDAubeService = {}

local folder: Instance? = nil
local connections: { RBXScriptConnection } = {}

-- Bâtiment posé par l'outil de pose : « <modele>_<x>_<z> », la clé simple, ou l'attribut « Modele ».
local function findBuilding(village: Instance, modele: string): Instance?
	for _, child in village:GetChildren() do
		if
			child:GetAttribute("Modele") == modele
			or child.Name == modele
			or string.match(child.Name, "^" .. modele .. "_%-?%d+_%-?%d+$") ~= nil
		then
			return child
		end
	end
	return nil
end

local function builtPoses(): { [string]: PostesValDAube.Pose }
	local poses = {}
	local carte = Workspace:FindFirstChild("Carte")
	local region = carte and carte:FindFirstChild("ValDAube")
	local village = region and region:FindFirstChild("Village")
	if village == nil then
		return poses
	end
	for name, lot in PostesValDAubeData.lots do
		local building = findBuilding(village, lot.modele)
		if building ~= nil and building:IsA("PVInstance") then
			local pivot = building:GetPivot()
			local _, yaw = pivot:ToOrientation()
			local at = pivot.Position
			poses[name] = { x = at.X, y = at.Y, z = at.Z, lacet = math.deg(yaw) }
		end
	end
	return poses
end

-- Les vrais postes (tout ce qui porte l'étiquette sans être un de nos repères).
local function realStations(): { [string]: { PostesValDAube.Point } }
	local found: { [string]: { PostesValDAube.Point } } = {}
	for _, poste in PostesValDAubeData.postes do
		for _, tag in poste.etiquettes do
			local list = {}
			for _, item in CollectionService:GetTagged(tag) do
				if item:IsA("BasePart") and item:GetAttribute(MARK) ~= true then
					local at = item.Position
					table.insert(list, { x = at.X, y = at.Y, z = at.Z })
				end
			end
			found[tag] = list
		end
	end
	return found
end

local function makeMarker(repere: any, parent: Instance)
	local poste: any = repere.poste
	local part = Instance.new("Part")
	part.Name = "Poste_" .. poste.id
	part.Size = Vector3.new(1, 1, 1)
	part.Position = Vector3.new(repere.position.x, repere.position.y, repere.position.z)
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Transparency = 1
	part:SetAttribute(MARK, true)
	if poste.attribut ~= nil then
		part:SetAttribute(poste.attribut, true)
	end
	local invite = poste.invite
	if invite ~= nil then
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = invite.nom
		prompt.ObjectText = Strings.get(invite.objet)
		prompt.ActionText = Strings.get(invite.action)
		prompt.MaxActivationDistance = NpcData.promptDistance
		prompt.RequiresLineOfSight = false
		prompt.Parent = part
	end
	part.Parent = parent
	for _, tag in repere.etiquettes do
		CollectionService:AddTag(part, tag)
	end
end

-- Un vrai poste arrive après nous : le repère voisin de même étiquette s'efface.
local function yieldTo(tag: string, item: Instance)
	if folder == nil or not item:IsA("BasePart") or item:GetAttribute(MARK) == true then
		return
	end
	local at = item.Position
	for _, part in folder:GetChildren() do
		if part:IsA("BasePart") and CollectionService:HasTag(part, tag) then
			local here = part.Position
			if
				PostesValDAube.occupe(
					{ x = here.X, y = here.Y, z = here.Z },
					{ { x = at.X, y = at.Y, z = at.Z } },
					PostesValDAubeData.rayonDoublon
				)
			then
				part:Destroy()
			end
		end
	end
end

function PostesValDAubeService.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	if folder ~= nil then
		folder:Destroy()
		folder = nil
	end
end

function PostesValDAubeService.start()
	if folder ~= nil then
		return
	end
	local relief = CarteRelief.new((require :: any)(Shared.data.carte))
	local reperes =
		PostesValDAube.plan(PostesValDAubeData, relief.height, builtPoses(), realStations())
	local parent = Instance.new("Folder")
	parent.Name = FOLDER
	parent.Parent = Workspace
	folder = parent
	for _, repere in reperes do
		makeMarker(repere, parent)
	end
	local watched: { [string]: boolean } = {}
	for _, poste in PostesValDAubeData.postes do
		for _, tag in poste.etiquettes do
			if not watched[tag] then
				watched[tag] = true
				table.insert(
					connections,
					CollectionService:GetInstanceAddedSignal(tag):Connect(function(item: Instance)
						yieldTo(tag, item)
					end)
				)
			end
		end
	end
end

return PostesValDAubeService
