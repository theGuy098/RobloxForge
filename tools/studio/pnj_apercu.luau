-- Aperçu des PNJ du monde local, à lancer dans Studio en mode Edit (execute_luau). Reproduit ce que fait
-- NpcService au démarrage (corps R15, corpulence, tenue de NpcOutfit, pieds au sol, regard vers la face) pour
-- voir les PNJ sans lancer Play. Les objets d'essai vont dans Workspace._Test_pnj ; les PNJ statiques du monde
-- que NpcService remplace sont rangés dans ServerStorage._Test_pnj_statiques le temps de l'aperçu.
-- Relançable : `nettoyer` remet tout en place. Liste générée depuis NpcData (positions du monde local).
-- Usage : local aperçu = <ce script> ; aperçu.construire() ; ... ; aperçu.nettoyer()

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local NpcComposer = require(Shared.logic.NpcComposer)
local NpcData = require(Shared.data.NpcData)
local NpcLines = require(Shared.data.NpcLines)
local NpcModules = require(Shared.data.NpcModules)
local NpcRoster = require(Shared.logic.NpcRoster)
local NpcLook = require(Shared.logic.NpcLook)
local NpcOutfit = require(ServerScriptService.Server.services.NpcOutfit)

local FOLDER = "_Test_pnj"
local STASH = "_Test_pnj_statiques"
-- Hauteur du rayon de sol au-dessus du PNJ (studs) et profondeur : mêmes valeurs que NpcService.
local RAY_ABOVE, RAY_DEPTH, FEET_MARGIN = 2, 40, 0.3
-- Hauteur des lieux de départ (NpcData.startPlaces.y).
local HINT = { anse_aux_mouettes = 14.1, port_de_mareval = 7.1, brechemoulin_depart = 36 }
local SUPERSEDED = { npc_merchant = true, npc_smith = true, npc_guild_master = true }

local LISTE = {
	{
		id = "anse_aux_mouettes_marchand",
		role = "marchand",
		name = "Marchand Lisk",
		title = nil,
		place = "anse_aux_mouettes",
		x = 29.50,
		z = 244.00,
		fx = 21.50,
		fz = 244.00,
		forge = false,
	},
	{
		id = "anse_aux_mouettes_forgeron",
		role = "habitant",
		name = "Forgeron Dagur",
		title = "Forgeron",
		place = "anse_aux_mouettes",
		x = -22.00,
		z = 273.00,
		fx = -22.00,
		fz = 268.00,
		forge = true,
	},
	{
		id = "anse_aux_mouettes_maitre_guilde",
		role = "habitant",
		name = "Maître Halvard",
		title = "Maître de guilde",
		place = "anse_aux_mouettes",
		x = -34.00,
		z = 213.00,
		fx = -24.00,
		fz = 223.00,
		forge = false,
	},
	{
		id = "anse_aux_mouettes_artisan",
		role = "habitant",
		name = "Artisane Brann",
		title = "Artisane",
		place = "anse_aux_mouettes",
		x = 27.00,
		z = 272.00,
		fx = 22.00,
		fz = 272.00,
		forge = false,
	},
	{
		id = "anse_aux_mouettes_halles",
		role = "habitant",
		name = "Greffier Osmer",
		title = "Greffier des Halles",
		place = "anse_aux_mouettes",
		x = -10.00,
		z = 235.50,
		fx = -10.00,
		fz = 221.00,
		forge = false,
	},
	{
		id = "anse_aux_mouettes_pecheuse",
		role = "habitant",
		name = "Pêcheuse Wenna",
		title = "Pêcheuse",
		place = "anse_aux_mouettes",
		x = 20.00,
		z = 218.00,
		fx = 20.00,
		fz = 204.00,
		forge = false,
	},
	{
		id = "port_de_mareval_marchand",
		role = "marchand",
		name = "Marchande Oreline",
		title = nil,
		place = "port_de_mareval",
		x = -647.00,
		z = 630.00,
		fx = -644.00,
		fz = 628.00,
		forge = false,
	},
	{
		id = "port_de_mareval_capitaine",
		role = "habitant",
		name = "Capitaine Orsa Venn",
		title = "Capitaine des Passeurs",
		place = "port_de_mareval",
		x = -606.00,
		z = 846.00,
		fx = -596.00,
		fz = 846.00,
		forge = false,
	},
	{
		id = "port_de_mareval_pecheuse",
		role = "habitant",
		name = "Tilda la Pêcheuse",
		title = "Pêcheuse",
		place = "port_de_mareval",
		x = -655.00,
		z = 685.00,
		fx = -655.00,
		fz = 700.00,
		forge = false,
	},
	{
		id = "port_de_mareval_halles",
		role = "habitant",
		name = "Greffière Maëlle",
		title = "Greffière des Halles",
		place = "port_de_mareval",
		x = -575.00,
		z = 675.50,
		fx = -575.00,
		fz = 660.00,
		forge = false,
	},
	{
		id = "brechemoulin_depart_marchand",
		role = "marchand",
		name = "Marchand Corentin",
		title = nil,
		place = "brechemoulin_depart",
		x = 450.50,
		z = -691.50,
		fx = 448.00,
		fz = -694.00,
		forge = false,
	},
	{
		id = "brechemoulin_depart_forgeron",
		role = "habitant",
		name = "Forgeron Maël",
		title = "Forgeron",
		place = "brechemoulin_depart",
		x = 424.00,
		z = -702.00,
		fx = 424.00,
		fz = -708.00,
		forge = true,
	},
	{
		id = "brechemoulin_depart_artisan",
		role = "habitant",
		name = "Artisane Soline",
		title = "Artisane",
		place = "brechemoulin_depart",
		x = 456.00,
		z = -720.00,
		fx = 452.00,
		fz = -720.00,
		forge = false,
	},
	{
		id = "brechemoulin_depart_halles",
		role = "habitant",
		name = "Greffier Barthélemy",
		title = "Greffier des Halles",
		place = "brechemoulin_depart",
		x = 400.00,
		z = -674.50,
		fx = 400.00,
		fz = -689.50,
		forge = false,
	},
	{
		id = "brechemoulin_depart_garde",
		role = "habitant",
		name = "Veilleur Hadrien",
		title = "Veilleur d'Aube",
		place = "brechemoulin_depart",
		x = 360.00,
		z = -640.00,
		fx = 354.00,
		fz = -626.00,
		forge = false,
	},
	{
		id = "brechemoulin_depart_meuniere",
		role = "habitant",
		name = "Meunière Aude",
		title = "Meunière",
		place = "brechemoulin_depart",
		x = 436.00,
		z = -740.00,
		fx = 436.00,
		fz = -751.50,
		forge = false,
	},
}

local Apercu = {}

local function groundParams(): RaycastParams
	local solid = { Workspace.Terrain }
	local world = Workspace:FindFirstChild("World")
	if world then
		for _, child in world:GetChildren() do
			if
				child.Name ~= "Vegetation"
				and child.Name ~= "Ressources"
				and child.Name ~= "Camps"
				and not child:IsA("SpawnLocation")
			then
				table.insert(solid, child)
			end
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = solid
	params.IgnoreWater = true
	return params
end

local function template(build)
	local model = Players:CreateHumanoidModelFromDescription(
		Instance.new("HumanoidDescription"),
		Enum.HumanoidRigType.R15
	)
	for _, item in model:GetDescendants() do
		if item:IsA("BaseScript") or item:IsA("BodyColors") then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.CastShadow = false
			item.CanTouch = false
		end
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.EvaluateStateMachine = false
	humanoid.AutomaticScalingEnabled = false
	model.PrimaryPart.Anchored = true
	NpcOutfit.prepare(model)
	NpcOutfit.shape(model, build)
	return model
end

function Apercu.nettoyer()
	local folder = Workspace:FindFirstChild(FOLDER)
	if folder then
		folder:Destroy()
	end
	local stash = ServerStorage:FindFirstChild(STASH)
	if stash then
		for _, entry in stash:GetChildren() do
			local home = entry:FindFirstChild("Home")
			if home and home:IsA("ObjectValue") and home.Value then
				home:Destroy()
				entry.Parent = home.Value :: any
			end
		end
		stash:Destroy()
	end
end

-- `masquerStatiques` : range les PNJ posés à la main que NpcService remplace.
function Apercu.construire(masquerStatiques: boolean?): { string }
	Apercu.nettoyer()
	local report = {}
	local folder = Instance.new("Folder")
	folder.Name = FOLDER
	folder.Parent = Workspace
	local world = Workspace:FindFirstChild("World")
	if masquerStatiques and world then
		local stash = Instance.new("Folder")
		stash.Name = STASH
		stash.Parent = ServerStorage
		for _, item in world:GetDescendants() do
			if
				item:IsA("Model")
				and SUPERSEDED[item.Name]
				and item:FindFirstChildOfClass("Humanoid")
			then
				local home = Instance.new("ObjectValue")
				home.Name = "Home"
				home.Value = item.Parent
				home.Parent = item
				item.Parent = stash
			end
		end
	end
	local params = groundParams()
	local compositions = {}
	local people = {}
	for _, row in LISTE do
		people[row.place] = people[row.place] or {}
		table.insert(people[row.place], {
			id = row.id,
			job = NpcLook.tradeOf(row :: any),
			sex = if NpcLook.isFemale(row :: any) then "femme" else "homme",
		})
	end
	for _, list in people do
		for id, composition in NpcComposer.composePlace(NpcModules, list) do
			compositions[id] = composition
		end
	end
	local templates = {}
	for i, row in LISTE do
		local composition = compositions[row.id]
		local build = if composition
			then composition.build
			else NpcComposer.buildFor(NpcModules.builds, row.id)
		templates[build.id] = templates[build.id] or template(build)
		local model = templates[build.id]:Clone()
		model.Name = row.id
		local npc = {
			id = row.id,
			role = row.role,
			name = row.name,
			title = row.title,
			place = row.place,
			look = NpcRoster.look(NpcLines, row.id, NpcData.outfits[row.role]),
		}
		local box, size = model:GetBoundingBox()
		local lift = model:GetPivot().Position.Y - (box.Position.Y - size.Y / 2)
		-- Même règle que NpcService.groundAt : rayon depuis la hauteur du lieu + RAY_ABOVE, sans les PNJ statiques.
		local origin = Vector3.new(row.x, HINT[row.place] + RAY_ABOVE, row.z)
		local hit = Workspace:Raycast(origin, Vector3.new(0, -RAY_DEPTH, 0), params)
		for _ = 1, 4 do
			if
				hit
				and hit.Instance:FindFirstAncestorOfClass("Model")
				and hit.Instance:FindFirstAncestorOfClass("Model"):FindFirstChildOfClass("Humanoid")
			then
				hit = Workspace:Raycast(
					hit.Position - Vector3.new(0, 0.05, 0),
					Vector3.new(0, -RAY_DEPTH, 0),
					params
				)
			end
		end
		local ground = if hit then hit.Position.Y else HINT[row.place]
		local yaw = math.atan2(-(row.fx - row.x), -(row.fz - row.z))
		model:PivotTo(
			CFrame.new(row.x, ground + FEET_MARGIN + lift, row.z) * CFrame.Angles(0, yaw, 0)
		)
		NpcOutfit.dress(model, npc)
		model:SetAttribute("Trade", NpcLook.tradeOf(npc))
		model.Parent = folder
		table.insert(
			report,
			string.format("%s sol=%.2f trade=%s", row.id, ground, NpcLook.tradeOf(npc))
		)
		if i % 6 == 0 then
			task.wait()
		end
	end
	return report
end

return Apercu
